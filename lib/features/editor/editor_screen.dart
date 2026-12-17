import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/dependencies.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../chapters/catalog.dart';
import '../chapters/pages_screen.dart';
import 'drawing_canvas.dart';
import 'drawing_document.dart';
import 'editor_controller.dart';
import 'editor_tools.dart';
import 'fun_fact.dart';
import 'save_coordinator.dart';

/// Pantalla desde la que se abrió el editor. Volver regresa a ella.
enum EditorOrigin { pages, home, gallery }

enum _LoadState { loading, ready, readError, templateMissing }

class EditorScreen extends StatefulWidget {
  const EditorScreen({
    super.key,
    required this.chapterId,
    required this.pageId,
    required this.origin,
  });

  final String chapterId;
  final String pageId;
  final EditorOrigin origin;

  static Route<void> route({
    required String chapterId,
    required String pageId,
    required EditorOrigin origin,
  }) {
    return MaterialPageRoute<void>(
      settings: RouteSettings(name: 'editor/$chapterId/$pageId'),
      builder: (_) =>
          EditorScreen(chapterId: chapterId, pageId: pageId, origin: origin),
    );
  }

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  _LoadState _state = _LoadState.loading;
  EditorController? _controller;
  SaveCoordinator? _saver;
  late Chapter _chapter;
  late CatalogPage _page;
  bool _started = false;

  // Conserva zoom y gesto al pasar de vertical a horizontal.
  final GlobalKey<DrawingCanvasState> _canvasKey = GlobalKey();
  bool _navigating = false;
  bool _fullscreen = false;
  bool _toolsVisible = true;
  bool _paletteExpanded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final deps = AppScope.of(context);
    _chapter = deps.catalog.chapterById(widget.chapterId)!;
    _page = _chapter.pageById(widget.pageId)!;
    _load();
  }

  Future<void> _load() async {
    final deps = AppScope.of(context);
    setState(() => _state = _LoadState.loading);
    try {
      // Un error de lectura nunca abre un lienzo en blanco: así no se puede
      // sobrescribir la obra guardada.
      final stored = await deps.drawings.find(widget.chapterId, widget.pageId);
      final template = await deps.catalogRepository.loadTemplate(
        _page,
        revision: stored?.templateRevision,
      );
      if (!mounted) return;
      final saver = SaveCoordinator(
        repository: deps.drawings,
        chapterId: widget.chapterId,
        pageId: widget.pageId,
        templateRevision: template.revision,
        existing: stored,
      );
      setState(() {
        _saver = saver;
        _controller = EditorController(
          template: template,
          initial: stored?.document ?? DrawingDocument.empty,
          onCommit: saver.submit,
          // El nivel es el de la lámina: no cambia mientras se colorea.
          touchTolerance: _page.level.touchTolerance,
        );
        _state = _LoadState.ready;
      });
    } on TemplateRevisionMissing {
      if (mounted) setState(() => _state = _LoadState.templateMissing);
    } catch (_) {
      if (mounted) setState(() => _state = _LoadState.readError);
    }
  }

  @override
  void dispose() {
    if (_fullscreen) {
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    }
    _controller?.dispose();
    _saver?.dispose();
    super.dispose();
  }

  /// Espera el guardado de la última acción. Si falla, ofrece Reintentar y
  /// mantiene la obra abierta.
  Future<bool> _ensureSaved() async {
    final saver = _saver;
    if (saver == null) return true;
    _controller?.cancelStroke();
    while (true) {
      if (await saver.flush()) return true;
      if (!mounted) return false;
      final l = AppLocalizations.of(context);
      final retry = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.saveErrorTitle),
          content: Text(l.saveErrorBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l.keepPainting, style: tukiText(17, weight: 600)),
            ),
            FilledButton(
              key: const ValueKey('dialog-retry'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                l.retry,
                style: tukiText(17, weight: 600, color: Colors.white),
              ),
            ),
          ],
        ),
      );
      if (retry != true) return false;
      await saver.retry();
    }
  }

  Future<void> _guarded(Future<void> Function(NavigatorState nav) go) async {
    if (_navigating) return;
    _navigating = true;
    try {
      final nav = Navigator.of(context);
      if (await _ensureSaved() && mounted) await go(nav);
    } finally {
      _navigating = false;
    }
  }

  Future<void> _back() => _guarded((nav) async => nav.pop());

  Future<void> _setFullscreen(bool value) async {
    if (_fullscreen == value) return;
    setState(() {
      _fullscreen = value;
      if (value) _toolsVisible = true;
    });
    await SystemChrome.setEnabledSystemUIMode(
      value ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
    if (mounted) setState(() {});
  }

  Future<void> _confirmReset() async {
    final controller = _controller;
    if (controller == null || controller.document.isEmpty) return;
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.resetDrawingTitle),
        content: Text(l.resetDrawingBody),
        actions: [
          TextButton(
            key: const ValueKey('reset-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            key: const ValueKey('reset-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.reset),
          ),
        ],
      ),
    );
    if (confirmed == true) controller.resetDrawing();
  }

  /// Siguiente lámina: guarda y avanza conservando el origen para Volver.
  /// En la última, vuelve a Láminas.
  Future<void> _next() => _guarded((nav) async {
    final next = _chapter.nextPage(widget.pageId);
    if (next != null) {
      await nav.pushReplacement(
        EditorScreen.route(
          chapterId: widget.chapterId,
          pageId: next.id,
          origin: widget.origin,
        ),
      );
    } else if (widget.origin == EditorOrigin.pages) {
      nav.pop();
    } else {
      await nav.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PagesScreen(chapterId: widget.chapterId),
        ),
      );
    }
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final title = _page.title.of(contentLanguage(context));

    if (_state != _LoadState.ready) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TukiBackHeader(backLabel: l.back, caption: title),
                Expanded(
                  child: Center(
                    child: _state == _LoadState.loading
                        ? const CircularProgressIndicator()
                        : _LoadProblem(
                            templateMissing:
                                _state == _LoadState.templateMissing,
                            onRetry: _load,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final controller = _controller!;
    final saver = _saver!;
    final isLast = _chapter.nextPage(widget.pageId) == null;

    // The canvas key is shared by all layouts: rotating or toggling the
    // immersive view keeps the same viewport, document and active tool.
    final canvas = Container(
      decoration: BoxDecoration(
        color: TukiColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TukiColors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(4),
      child: DrawingCanvas(
        key: _canvasKey,
        controller: controller,
        semanticLabel: l.canvasSemantics(title),
        resetZoomLabel: l.resetZoom,
      ),
    );
    final backButton = TukiRoundButton(
      key: const ValueKey('editor-back'),
      icon: Icons.arrow_back_rounded,
      label: l.back,
      onPressed: _back,
    );
    final undoButton = ListenableBuilder(
      listenable: controller,
      builder: (context, _) => TukiRoundButton(
        key: const ValueKey('editor-undo'),
        icon: Icons.undo_rounded,
        label: l.undo,
        onPressed: controller.canUndo ? controller.undo : null,
      ),
    );
    final redoButton = ListenableBuilder(
      listenable: controller,
      builder: (context, _) => TukiRoundButton(
        key: const ValueKey('editor-redo'),
        icon: Icons.redo_rounded,
        label: l.redo,
        onPressed: controller.canRedo ? controller.redo : null,
      ),
    );
    final nextLabel = isLast ? l.backToPages : l.nextPage;
    final nextButton = FilledButton(
      key: const ValueKey('editor-next'),
      onPressed: _next,
      style: FilledButton.styleFrom(
        backgroundColor: TukiColors.turquoise,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Text(
        nextLabel,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: tukiText(16, weight: 700, color: Colors.white),
      ),
    );
    final status = SaveStatusView(saver: saver, compact: true);
    final funFact = _page.funFact == null
        ? null
        : TukiRoundButton(
            key: const ValueKey('editor-fun-fact'),
            icon: Icons.lightbulb_rounded,
            label: l.funFactButton,
            onPressed: () => showFunFact(context, _page),
          );
    Widget resetButton({bool immersive = false}) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) => TukiRoundButton(
        key: ValueKey(
          immersive ? 'fullscreen-reset-drawing' : 'editor-reset-drawing',
        ),
        icon: Icons.restart_alt_rounded,
        label: l.resetDrawing,
        onPressed: controller.document.isEmpty ? null : _confirmReset,
      ),
    );
    final fullscreenButton = TukiRoundButton(
      key: const ValueKey('editor-fullscreen'),
      icon: Icons.fullscreen_rounded,
      label: l.fullscreen,
      onPressed: () => _setFullscreen(true),
    );
    final titleWidget = Semantics(
      header: true,
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: tukiText(20, weight: 700),
      ),
    );

    // Expanding the beginner palette is an editor preference, not a transient
    // property of a dock that disappears during rotation or immersive mode.
    Widget dock({required bool side, required bool compact, Key? key}) {
      final panel = EditorToolPanel(
        controller: controller,
        vertical: side,
        compact: compact,
        starterPalette: _page.level.starterPalette,
        paletteExpanded: _paletteExpanded,
        onExpandPalette: () => setState(() => _paletteExpanded = true),
      );
      return _EditorDock(
        key: key,
        child: side
            ? panel
            : SingleChildScrollView(
                key: const ValueKey('editor-dock-scroll'),
                child: panel,
              ),
      );
    }

    Row actions(List<Widget> children) => Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          children[i],
        ],
      ],
    );

    Widget immersiveHeader({required bool toolsShown}) => actions([
      TukiRoundButton(
        key: const ValueKey('editor-exit-fullscreen'),
        icon: Icons.fullscreen_exit_rounded,
        label: l.exitFullscreen,
        onPressed: () => _setFullscreen(false),
      ),
      undoButton,
      redoButton,
      if (toolsShown) resetButton(immersive: true),
      const Spacer(),
      TukiRoundButton(
        key: const ValueKey('editor-toggle-tools'),
        icon: _toolsVisible
            ? Icons.visibility_off_rounded
            : Icons.palette_rounded,
        label: _toolsVisible ? l.hideTools : l.showTools,
        onPressed: () => setState(() => _toolsVisible = !_toolsVisible),
      ),
    ]);

    if (_fullscreen) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _setFullscreen(false);
        },
        child: Scaffold(
          body: LayoutBuilder(
            builder: (context, constraints) {
              final side =
                  constraints.maxWidth >= 600 ||
                  (constraints.maxWidth >= 520 &&
                      constraints.maxWidth > constraints.maxHeight);
              final compact = constraints.maxHeight < 470;
              final panelWidth = (constraints.maxWidth * 0.28).clamp(
                204.0,
                312.0,
              );
              final canvasArea = SizedBox.expand(
                key: const ValueKey('fullscreen-canvas-area'),
                child: canvas,
              );
              if (!_toolsVisible) {
                // Only this deliberately unobstructed focus mode overlays a
                // small, always reachable exit bar on the full-size canvas.
                return Stack(
                  children: [
                    Positioned.fill(child: canvasArea),
                    Positioned(
                      top: 0,
                      left: 8,
                      right: 8,
                      child: SafeArea(
                        bottom: false,
                        child: immersiveHeader(toolsShown: false),
                      ),
                    ),
                  ],
                );
              }
              // The drawing and the tools have non-overlapping layout regions
              // in both orientations, including devices with system insets.
              return SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                      child: immersiveHeader(toolsShown: true),
                    ),
                    if (side)
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: canvasArea),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: panelWidth,
                              child: dock(
                                side: true,
                                compact: compact,
                                key: const ValueKey('fullscreen-tool-panel'),
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      Expanded(child: canvasArea),
                      const SizedBox(height: 4),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: constraints.maxHeight * 0.40,
                        ),
                        child: dock(
                          side: false,
                          compact: constraints.maxWidth < 360,
                          key: const ValueKey('fullscreen-tool-panel'),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide =
                  constraints.maxWidth >= 900 ||
                  (constraints.maxWidth >= 520 &&
                      constraints.maxWidth > constraints.maxHeight);
              final short = constraints.maxHeight < 470;
              if (wide) {
                final railWidth = (constraints.maxWidth * 0.28).clamp(
                  212.0,
                  312.0,
                );
                return Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      actions([
                        backButton,
                        Expanded(child: titleWidget),
                        ?funFact,
                        resetButton(),
                        fullscreenButton,
                        undoButton,
                        redoButton,
                        if (short)
                          TukiRoundButton(
                            key: const ValueKey('editor-next'),
                            icon: Icons.arrow_forward_rounded,
                            label: nextLabel,
                            onPressed: _next,
                          ),
                      ]),
                      const SizedBox(height: 6),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: canvas),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: railWidth,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: dock(side: true, compact: short),
                                  ),
                                  status,
                                  if (!short) ...[
                                    const SizedBox(height: 4),
                                    nextButton,
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    actions([
                      backButton,
                      Expanded(child: titleWidget),
                      undoButton,
                      redoButton,
                    ]),
                    const SizedBox(height: 6),
                    Expanded(child: canvas),
                    const SizedBox(height: 6),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight:
                            constraints.maxHeight *
                            (constraints.maxWidth < 360 ? 0.36 : 0.42),
                      ),
                      child: dock(
                        side: false,
                        compact: constraints.maxWidth < 360,
                      ),
                    ),
                    status,
                    const SizedBox(height: 4),
                    actions([
                      ?funFact,
                      resetButton(),
                      fullscreenButton,
                      Expanded(child: nextButton),
                    ]),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Shared semantic surface: the canvas stays white; the toolbar is visibly
/// separate and never floats over the drawing while it is open.
class _EditorDock extends StatelessWidget {
  const _EditorDock({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: TukiColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: TukiColors.divider),
    ),
    clipBehavior: Clip.antiAlias,
    padding: const EdgeInsets.all(6),
    child: child,
  );
}

class _LoadProblem extends StatelessWidget {
  const _LoadProblem({required this.templateMissing, required this.onRetry});

  final bool templateMissing;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.sentiment_dissatisfied_rounded,
            size: 64,
            color: TukiColors.turquoise,
          ),
          const SizedBox(height: 12),
          Text(
            l.loadErrorTitle,
            textAlign: TextAlign.center,
            style: tukiText(24, weight: 700),
          ),
          const SizedBox(height: 8),
          Text(
            templateMissing ? l.templateMissingBody : l.loadErrorBody,
            textAlign: TextAlign.center,
            style: tukiText(18),
          ),
          const SizedBox(height: 16),
          if (!templateMissing)
            TukiPrimaryButton(
              compact: true,
              label: l.retry,
              icon: Icons.refresh_rounded,
              onPressed: onRetry,
            ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
            label: Text(l.back, style: tukiText(18, weight: 600)),
          ),
        ],
      ),
    );
  }
}

class SaveStatusView extends StatelessWidget {
  const SaveStatusView({super.key, required this.saver, this.compact = false});

  final SaveCoordinator saver;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: saver,
      builder: (context, _) {
        final status = saver.status;
        if (status == SaveStatus.clean && !saver.exists) {
          return SizedBox(height: compact ? 0 : 48);
        }
        final (IconData icon, String text, Color color) = switch (status) {
          SaveStatus.saving => (
            Icons.sync_rounded,
            l.saveSaving,
            TukiColors.turquoise,
          ),
          SaveStatus.error => (
            Icons.error_outline_rounded,
            l.saveError,
            TukiColors.error,
          ),
          _ => (Icons.check_rounded, l.saveSaved, TukiColors.turquoise),
        };
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: compact ? 26 : 48),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              Semantics(
                liveRegion: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: color, size: compact ? 18 : 22),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        text,
                        key: const ValueKey('save-status'),
                        style: tukiText(
                          compact ? 14 : 17,
                          weight: 600,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (status == SaveStatus.error)
                TextButton(
                  key: const ValueKey('save-retry'),
                  onPressed: saver.retry,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: TukiColors.turquoise,
                  ),
                  child: Text(
                    l.retry,
                    style: tukiText(
                      17,
                      weight: 700,
                      color: TukiColors.turquoise,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
