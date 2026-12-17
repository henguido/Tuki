import 'package:flutter/material.dart';

import '../../app/adaptive_layout.dart';
import '../../app/dependencies.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../store/adventures_screen.dart';
import '../store/adult_gate.dart';
import 'adult_header.dart';
import 'age_setup.dart';
import 'export_picker_screen.dart';
import 'privacy_service.dart';

/// Área de adultos: idioma, edad sugerida, sonido, exportación y aventuras.
class AdultsScreen extends StatelessWidget {
  const AdultsScreen({super.key});

  Future<void> _openExport(BuildContext context) async {
    if (!await showAdultGate(context) || !context.mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ExportPickerScreen()));
  }

  Future<void> _openPrivacy(BuildContext context) async {
    if (!await showAdultGate(context) || !context.mounted) return;
    final opened = await const PrivacyService().openPolicy();
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).privacyOpenError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final prefs = AppScope.of(context).preferences;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: TukiLayout.contentWidth,
            ),
            child: Column(
              children: [
                AdultHeader(title: l.adultsTitle),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final wide =
                          box.maxWidth >= 740 &&
                          box.maxWidth >=
                              MediaQuery.textScalerOf(context).scale(18) * 28;
                      return SingleChildScrollView(
                        key: const PageStorageKey('adult-settings'),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        child: ListenableBuilder(
                          listenable: prefs,
                          builder: (context, _) {
                            final profile = Column(
                              key: const ValueKey('adult-preferences'),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _SectionTitle(
                                  l.language,
                                  Icons.translate_rounded,
                                ),
                                LayoutBuilder(
                                  builder: (context, inner) {
                                    final buttons = [
                                      for (final (code, name) in const [
                                        ('es', 'Español'),
                                        ('en', 'English'),
                                      ])
                                        _LanguageButton(
                                          key: ValueKey('language-$code'),
                                          name: name,
                                          selected: prefs.languageCode == code,
                                          onTap: () => prefs.setLanguage(code),
                                        ),
                                    ];
                                    if (inner.maxWidth <
                                        100 +
                                            MediaQuery.textScalerOf(context)
                                                    .scale(19) *
                                                9) {
                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          buttons.first,
                                          const SizedBox(height: 8),
                                          buttons.last,
                                        ],
                                      );
                                    }
                                    return Row(
                                      children: [
                                        Expanded(child: buttons.first),
                                        const SizedBox(width: 10),
                                        Expanded(child: buttons.last),
                                      ],
                                    );
                                  },
                                ),
                                const SizedBox(height: 22),
                                _SectionTitle(
                                  l.suggestedAge,
                                  Icons.eco_rounded,
                                ),
                                Text(l.suggestedAgeHint, style: tukiText(16)),
                                const SizedBox(height: 10),
                                AgeRangeOptions(
                                  selected:
                                      prefs.ageRangeId ??
                                      AgeRangeOptions.noAnswer,
                                  onSelected: (id) => prefs.setAgeRange(
                                    id == AgeRangeOptions.noAnswer ? null : id,
                                  ),
                                ),
                              ],
                            );
                            final controls = Column(
                              key: const ValueKey('adult-controls'),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _SectionTitle(l.sound, Icons.volume_up_rounded),
                                TukiCard(
                                  padding: const EdgeInsets.all(4),
                                  child: Column(
                                    children: [
                                      SwitchListTile(
                                        key: const ValueKey('switch-narration'),
                                        title: Text(
                                          l.narration,
                                          style: tukiText(18, weight: 600),
                                        ),
                                        subtitle: Text(
                                          l.narrationHint,
                                          style: tukiText(15),
                                        ),
                                        value: prefs.narrationEnabled,
                                        onChanged: prefs.setNarrationEnabled,
                                      ),
                                      const Divider(
                                        color: TukiColors.divider,
                                        height: 1,
                                        indent: 16,
                                        endIndent: 16,
                                      ),
                                      SwitchListTile(
                                        key: const ValueKey('switch-ambience'),
                                        title: Text(
                                          l.forestSounds,
                                          style: tukiText(18, weight: 600),
                                        ),
                                        subtitle: Text(
                                          l.forestSoundsHint,
                                          style: tukiText(15),
                                        ),
                                        value: prefs.ambienceEnabled,
                                        onChanged: prefs.setAmbienceEnabled,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 22),
                                _SectionTitle(
                                  l.protectedActions,
                                  Icons.lock_outline_rounded,
                                ),
                                _GuardedLink(
                                  key: const ValueKey('export-open'),
                                  icon: Icons.ios_share_rounded,
                                  label: l.exportDrawing,
                                  onTap: () => _openExport(context),
                                ),
                                const SizedBox(height: 10),
                                _GuardedLink(
                                  key: const ValueKey('privacy-policy-open'),
                                  icon: Icons.privacy_tip_outlined,
                                  label: l.privacyPolicy,
                                  onTap: () => _openPrivacy(context),
                                ),
                                const SizedBox(height: 10),
                                _GuardedLink(
                                  key: const ValueKey('adventures-open'),
                                  icon: Icons.menu_book_rounded,
                                  label: l.adventuresOpen,
                                  onTap: () => openAdventures(context),
                                ),
                              ],
                            );
                            if (wide) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: profile),
                                  const SizedBox(width: 28),
                                  Expanded(child: controls),
                                ],
                              );
                            }
                            return Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 600,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    profile,
                                    const SizedBox(height: 22),
                                    controls,
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, this.icon);
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Icon(icon, color: TukiColors.turquoise, size: 23),
        const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: tukiText(20, weight: 700)),
          ),
        ),
      ],
    ),
  );
}

class _GuardedLink extends StatelessWidget {
  const _GuardedLink({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    hint: AppLocalizations.of(context).adultGateTitle,
    excludeSemantics: true,
    onTap: onTap,
    child: TukiCard(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          children: [
            Icon(icon, color: TukiColors.turquoise),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: tukiText(18, weight: 600))),
            const Icon(
              Icons.chevron_right_rounded,
              color: TukiColors.turquoise,
            ),
          ],
        ),
      ),
    ),
  );
}

class _LanguageButton extends StatelessWidget {
  const _LanguageButton({
    super.key,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      onTap: onTap,
      label: name,
      excludeSemantics: true,
      child: Material(
        color: selected ? TukiColors.selectedTint : TukiColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? TukiColors.turquoise : TukiColors.divider,
            width: selected ? 3 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  const Icon(Icons.check_rounded, color: TukiColors.ink),
                  const SizedBox(width: 6),
                ],
                Flexible(child: Text(name, style: tukiText(19, weight: 700))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
