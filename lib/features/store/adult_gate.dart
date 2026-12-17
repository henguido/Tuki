import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';

/// Pregunta del control de adultos: una multiplicación de dos cifras
/// sencillas, fuera del alcance de un niño pequeño.
class AdultChallenge {
  AdultChallenge(Random random)
    : a = 6 + random.nextInt(4),
      b = 6 + random.nextInt(4);

  final int a;
  final int b;
  int get answer => a * b;
}

/// Muestra el control de adultos. Devuelve `true` solo con la respuesta
/// correcta. Toda pantalla comercial, compra o enlace externo debe pasar por
/// aquí antes de abrirse.
Future<bool> showAdultGate(BuildContext context, {Random? random}) async {
  // El teclado, el idioma o un giro pueden reconstruir el diálogo.
  final challenge = AdultChallenge(random ?? Random());
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => _AdultGateDialog(challenge),
  );
  return ok == true;
}

class _AdultGateDialog extends StatefulWidget {
  const _AdultGateDialog(this.challenge);
  final AdultChallenge challenge;

  @override
  State<_AdultGateDialog> createState() => _AdultGateDialogState();
}

class _AdultGateDialogState extends State<_AdultGateDialog> {
  final _input = TextEditingController();
  bool _wrong = false;
  bool _closed = false;

  void _close(bool allowed) {
    if (_closed || ModalRoute.of(context)?.isCurrent != true) return;
    _closed = true;
    Navigator.of(context).pop(allowed);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _submit() {
    if (int.tryParse(_input.text.trim()) == widget.challenge.answer) {
      _close(true);
    } else {
      setState(() => _wrong = true);
      _input.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = widget.challenge;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      backgroundColor: TukiColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    color: TukiColors.turquoise,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      namesRoute: true,
                      header: true,
                      child: Text(
                        l.adultGateTitle,
                        style: tukiText(22, weight: 700),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                l.adultGateQuestion(c.a, c.b),
                key: const ValueKey('adult-gate-question'),
                style: tukiText(19),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('adult-gate-input'),
                controller: _input,
                autofocus: true,
                textInputAction: TextInputAction.done,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                style: tukiText(22, weight: 600),
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: l.adultGateAnswer,
                  errorMaxLines: 5,
                  errorText: _wrong ? l.adultGateWrong : null,
                ),
                onChanged: (_) {
                  if (_wrong) setState(() => _wrong = false);
                },
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 6,
                children: [
                  TextButton(
                    key: const ValueKey('adult-gate-cancel'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 50),
                    ),
                    onPressed: () => _close(false),
                    child: Text(l.cancel, style: tukiText(17, weight: 600)),
                  ),
                  FilledButton(
                    key: const ValueKey('adult-gate-ok'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(64, 50),
                    ),
                    onPressed: _submit,
                    child: Text(
                      l.continueLabel,
                      textAlign: TextAlign.center,
                      style: tukiText(17, weight: 600, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
