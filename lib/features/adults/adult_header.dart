import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../l10n/app_localizations.dart';

/// La salida permanece accesible mientras se recorre la lista.
class AdultHeader extends StatelessWidget {
  const AdultHeader({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final compact =
        MediaQuery.sizeOf(context).height < 500 ||
        MediaQuery.textScalerOf(context).scale(20) > 26;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 4 : 12),
      child: Row(
        children: [
          TukiRoundButton(
            icon: Icons.arrow_back_rounded,
            label: AppLocalizations.of(context).back,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: tukiText(compact ? 20 : 28, weight: 700, height: 1.1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
