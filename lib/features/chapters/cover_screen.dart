import 'package:flutter/material.dart';

import '../../app/adaptive_layout.dart';
import '../../app/dependencies.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../data/local/preferences.dart';
import '../../l10n/app_localizations.dart';
import 'audio/chapter_audio_controller.dart';
import 'catalog.dart';
import 'pages_screen.dart';

/// Portada del capítulo: ilustración, texto infantil y dos controles de
/// audio independientes. El texto vive fuera de la imagen para poder
/// cambiar de idioma.
class CoverScreen extends StatefulWidget {
  const CoverScreen({super.key, required this.chapterId});

  final String chapterId;

  @override
  State<CoverScreen> createState() => _CoverScreenState();
}

class _CoverScreenState extends State<CoverScreen> with WidgetsBindingObserver {
  ChapterAudioController? _audio;
  AppPreferences? _prefs;
  late Chapter _chapter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_audio != null) return;
    final deps = AppScope.of(context);
    _chapter = deps.catalog.chapterById(widget.chapterId)!;
    _prefs = deps.preferences..addListener(_onPreferences);
    _audio = ChapterAudioController(
      engine: deps.audio,
      narrationAsset: _chapter.narrationFor(deps.preferences.languageCode),
      ambienceAsset: _chapter.ambienceAsset,
    );
  }

  void _onPreferences() {
    final prefs = _prefs!;
    final audio = _audio!;
    // Cambio de idioma: se detiene la voz anterior y queda lista la nueva.
    audio.setNarrationAsset(_chapter.narrationFor(prefs.languageCode));
    if (!prefs.narrationEnabled &&
        audio.narrationStatus == TrackStatus.playing) {
      audio.toggleNarration();
    }
    if (!prefs.ambienceEnabled && audio.ambienceStatus == TrackStatus.playing) {
      audio.toggleAmbience();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Al salir a segundo plano se detienen ambas pistas.
    if (state != AppLifecycleState.resumed) _audio?.stopAll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _prefs?.removeListener(_onPreferences);
    _audio?.dispose();
    super.dispose();
  }

  Future<void> _openPages() async {
    // Salir de la portada detiene el audio.
    await _audio!.stopAll();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PagesScreen(chapterId: widget.chapterId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = contentLanguage(context);
    final title = _chapter.title.of(lang);

    final image = ClipRRect(
      borderRadius: BorderRadius.circular(TukiLayout.cardRadius),
      child: Image.asset(
        _chapter.coverAsset,
        key: const ValueKey('cover-art'),
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const ColoredBox(
          color: TukiColors.selectedTint,
          child: Center(
            child: Icon(
              Icons.forest_rounded,
              size: 64,
              color: TukiColors.turquoise,
            ),
          ),
        ),
      ),
    );
    final header = Row(
      children: [
        TukiRoundButton(
          icon: Icons.arrow_back_rounded,
          label: l.back,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              key: const ValueKey('cover-title'),
              style: tukiText(26, weight: 700, height: 1.1),
            ),
          ),
        ),
      ],
    );
    final panel = _Panel(
      intro: _chapter.intro.of(lang),
      audio: _audio!,
      prefs: _prefs!,
      onColor: _openPages,
    );
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _audio?.stopAll();
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: TukiLayout.contentWidth,
              ),
              child: LayoutBuilder(
                builder: (context, box) {
                  final split = TukiLayout.split(context, box);
                  final pad = box.maxHeight < 480 ? 10.0 : 16.0;
                  final height = (box.maxHeight - pad * 2).clamp(120.0, 1150.0);
                  final width = box.maxWidth - pad * 2;
                  final artHeight = (height - 335).clamp(
                    144.0,
                    (width * 1.25 + 1).clamp(144.0, double.infinity),
                  );
                  return SingleChildScrollView(
                    padding: EdgeInsets.all(pad),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (box.maxHeight - pad * 2).clamp(
                          0.0,
                          double.infinity,
                        ),
                      ),
                      child: split
                          ? Row(
                              children: [
                                SizedBox(
                                  height: height.clamp(120.0, width * 0.62),
                                  width: (height * 0.8).clamp(
                                    width * 0.35,
                                    width * 0.5,
                                  ),
                                  child: image,
                                ),
                                SizedBox(width: pad),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      header,
                                      const SizedBox(height: 12),
                                      panel,
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                header,
                                const SizedBox(height: 12),
                                SizedBox(height: artHeight, child: image),
                                const SizedBox(height: 12),
                                panel,
                              ],
                            ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.intro,
    required this.audio,
    required this.prefs,
    required this.onColor,
  });

  final String intro;
  final ChapterAudioController audio;
  final AppPreferences prefs;
  final VoidCallback onColor;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TukiColors.surface,
        border: Border.all(color: TukiColors.divider),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            intro,
            key: const ValueKey('cover-intro'),
            textAlign: TextAlign.center,
            style: tukiText(21, weight: 500, height: 1.25),
          ),
          const SizedBox(height: 12),
          TukiPrimaryButton(
            key: const ValueKey('cover-color'),
            label: l.colorIn,
            icon: Icons.brush_rounded,
            onPressed: onColor,
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: Listenable.merge([audio, prefs]),
            builder: (context, _) => LayoutBuilder(
              builder: (context, box) {
                final stack =
                    box.maxWidth <
                    190 + MediaQuery.textScalerOf(context).scale(19) * 7;
                final narration = _AudioButton(
                  key: const ValueKey('audio-narration'),
                  status: audio.narrationStatus,
                  enabled: prefs.narrationEnabled,
                  idleLabel: l.listen,
                  activeLabel: l.pauseNarration,
                  idleIcon: Icons.volume_up_rounded,
                  semantics: l.narrationSemantics,
                  onPressed: audio.toggleNarration,
                );
                final ambience = _AudioButton(
                  key: const ValueKey('audio-ambience'),
                  status: audio.ambienceStatus,
                  enabled: prefs.ambienceEnabled,
                  idleLabel: l.sounds,
                  activeLabel: l.pauseSounds,
                  idleIcon: Icons.music_note_rounded,
                  semantics: l.ambienceSemantics,
                  onPressed: audio.toggleAmbience,
                );
                if (stack) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [narration, const SizedBox(height: 8), ambience],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: narration),
                    const SizedBox(width: 10),
                    Expanded(child: ambience),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AudioButton extends StatelessWidget {
  const _AudioButton({
    super.key,
    required this.status,
    required this.enabled,
    required this.idleLabel,
    required this.activeLabel,
    required this.idleIcon,
    required this.semantics,
    required this.onPressed,
  });

  final TrackStatus status;

  /// Preferencia del área de adultos.
  final bool enabled;
  final String idleLabel;
  final String activeLabel;
  final IconData idleIcon;
  final String Function(String state) semantics;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final playing = enabled && status == TrackStatus.playing;
    final unavailable = status == TrackStatus.unavailable;
    final usable = enabled && !unavailable;

    final String label;
    final IconData icon;
    if (!enabled) {
      label = idleLabel;
      icon = Icons.volume_off_rounded;
    } else if (unavailable) {
      label = l.audioUnavailable;
      icon = Icons.error_outline_rounded;
    } else if (playing) {
      label = activeLabel;
      icon = Icons.pause_rounded;
    } else {
      label = idleLabel;
      icon = idleIcon;
    }
    final state = !enabled
        ? l.audioOff
        : unavailable
        ? l.audioUnavailable
        : label;
    final foreground = playing ? Colors.white : TukiColors.turquoise;

    return Semantics(
      button: true,
      enabled: usable,
      label: semantics(state),
      onTap: usable ? onPressed : null,
      excludeSemantics: true,
      child: Opacity(
        opacity: usable ? 1 : 0.6,
        child: Material(
          color: playing ? TukiColors.turquoise : TukiColors.surface,
          shape: const StadiumBorder(
            side: BorderSide(color: TukiColors.turquoise, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: usable ? onPressed : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: foreground, size: 26),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: tukiText(19, weight: 700, color: foreground),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
