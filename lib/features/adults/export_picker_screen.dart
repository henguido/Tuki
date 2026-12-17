import 'package:flutter/material.dart';

import '../../app/adaptive_layout.dart';
import '../../app/dependencies.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../data/local/drawings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../gallery/drawing_preview.dart';
import '../store/adult_gate.dart';
import 'adult_header.dart';
import 'export_service.dart';

/// El adulto elige una obra guardada y saca una copia PNG con un diálogo
/// del sistema. Cancelar no cambia nada.
class ExportPickerScreen extends StatefulWidget {
  const ExportPickerScreen({super.key});

  @override
  State<ExportPickerScreen> createState() => _ExportPickerScreenState();
}

class _ExportPickerScreenState extends State<ExportPickerScreen>
    with WidgetsBindingObserver {
  final _shareAnchor = GlobalKey();
  String? _selectedPageKey;
  bool _busy = false;
  bool _needsGate = false;
  int _session = 0;
  ExportResult? _result;

  static String _key(StoredDrawing d) => '${d.chapterId}/${d.pageId}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Una pausa real obliga a confirmar la siguiente salida. Nunca se
    // vuelve a lanzar un diálogo del sistema por el solo hecho de regresar.
    if (state == AppLifecycleState.paused) {
      _needsGate = true;
      _session++;
    }
  }

  Rect? _shareOrigin() {
    final anchor = _shareAnchor.currentContext?.findRenderObject();
    if (anchor is! RenderBox || !anchor.attached || !anchor.hasSize) {
      return null;
    }
    final rect = anchor.localToGlobal(Offset.zero) & anchor.size;
    final view = Offset.zero & MediaQuery.sizeOf(context);
    final visible = rect.intersect(view);
    return visible.isEmpty ? null : visible;
  }

  Future<void> _export(StoredDrawing drawing, ExportMode mode) async {
    if (_busy || _key(drawing) != _selectedPageKey) return;
    final exporter = AppScope.of(context).exporter;
    final route = ModalRoute.of(context);
    final session = _session;
    bool active() => mounted && route?.isCurrent == true && _session == session;
    setState(() {
      _busy = true;
      _result = null;
    });
    try {
      if (_needsGate) {
        if (!await showAdultGate(context) || !active()) return;
        _needsGate = false;
      }
      final result = await exporter.export(
        drawing.chapterId,
        drawing.pageId,
        mode,
        presentation: ExportPresentation(
          active: active,
          shareOrigin: _shareOrigin,
        ),
      );
      if (mounted && _key(drawing) == _selectedPageKey) _result = result;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: TukiLayout.contentWidth,
            ),
            child: Column(
              children: [
                AdultHeader(title: l.exportDrawing),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                    child: DrawingsBuilder.withStatus(
                      withStatus: (context, drawings, retry) {
                        if (retry != null) {
                          return Center(
                            child: SingleChildScrollView(
                              child: DrawingListError(onRetry: retry),
                            ),
                          );
                        }
                        if (drawings == null) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (drawings.isEmpty) {
                          return Center(
                            child: SingleChildScrollView(
                              child: Text(
                                l.exportEmpty,
                                key: const ValueKey('export-empty'),
                                textAlign: TextAlign.center,
                                style: tukiText(19),
                              ),
                            ),
                          );
                        }
                        final selected = drawings
                            .where((d) => _key(d) == _selectedPageKey)
                            .firstOrNull;
                        return LayoutBuilder(
                          builder: (context, box) {
                            final split =
                                box.maxWidth >= 710 ||
                                (box.maxWidth >= 480 && box.maxHeight < 420);
                            final list = _choices(drawings);
                            final actions = _actions(
                              selected,
                              preview:
                                  split &&
                                  box.maxHeight >= 430 &&
                                  box.maxWidth >= 710,
                            );
                            if (split) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(flex: 6, child: list),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 5,
                                    child: Center(child: actions),
                                  ),
                                ],
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: list),
                                const SizedBox(height: 8),
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxHeight: box.maxHeight * 0.44,
                                  ),
                                  child: actions,
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _choices(List<StoredDrawing> drawings) {
    final l = AppLocalizations.of(context);
    final lang = contentLanguage(context);
    final catalog = AppScope.of(context).catalog;
    return LayoutBuilder(
      builder: (context, box) => CustomScrollView(
        key: const PageStorageKey('export-list'),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
              child: Text(l.exportChoose, style: tukiText(18, weight: 600)),
            ),
          ),
          TukiCardRows(
            count: drawings.length,
            columns: TukiLayout.columns(context, box.maxWidth),
            itemBuilder: (context, i) {
              final d = drawings[i];
              final id = _key(d);
              return _Choice(
                key: ValueKey('export-${d.pageId}'),
                drawing: d,
                title: catalog
                    .chapterById(d.chapterId)!
                    .pageById(d.pageId)!
                    .title
                    .of(lang),
                selected: id == _selectedPageKey,
                onTap: _busy
                    ? null
                    : () {
                        if (_busy || id == _selectedPageKey) return;
                        setState(() {
                          _selectedPageKey = id;
                          _result = null;
                        });
                      },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _actions(StoredDrawing? selected, {required bool preview}) {
    final l = AppLocalizations.of(context);
    final page = selected == null
        ? null
        : AppScope.of(context).catalog
              .chapterById(selected.chapterId)
              ?.pageById(selected.pageId);
    final enabled = selected != null && !_busy;
    return Material(
      color: TukiColors.surface,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        key: const PageStorageKey('export-actions'),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (preview) ...[
              if (page == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Icon(
                    Icons.image_outlined,
                    size: 72,
                    color: TukiColors.turquoise,
                  ),
                )
              else ...[
                SizedBox(
                  height: 168,
                  child: Center(
                    child: DrawingPreview(page: page, drawing: selected),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  page.title.of(contentLanguage(context)),
                  textAlign: TextAlign.center,
                  style: tukiText(20, weight: 700),
                ),
              ],
              const SizedBox(height: 16),
            ],
            if (_busy && !_needsGate)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: LinearProgressIndicator(),
              ),
            if (_result != null && selected != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    switch (_result!) {
                      ExportResult.done => l.exportDone,
                      ExportResult.canceled => l.exportCanceled,
                      ExportResult.failed => l.exportFailed,
                      ExportResult.unconfirmed => l.shareUnconfirmed,
                    },
                    key: const ValueKey('export-result'),
                    textAlign: TextAlign.center,
                    style: tukiText(
                      17,
                      weight: 600,
                      color: _result == ExportResult.failed
                          ? TukiColors.error
                          : TukiColors.turquoise,
                    ),
                  ),
                ),
              ),
            TukiPrimaryButton(
              key: const ValueKey('export-save'),
              compact: true,
              icon: Icons.save_alt_rounded,
              label: l.exportSave,
              onPressed: enabled
                  ? () => _export(selected, ExportMode.save)
                  : null,
            ),
            const SizedBox(height: 8),
            SizedBox(
              key: _shareAnchor,
              child: OutlinedButton.icon(
                key: const ValueKey('export-share'),
                onPressed: enabled
                    ? () => _export(selected, ExportMode.share)
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(64, 52),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  foregroundColor: TukiColors.turquoise,
                  side: BorderSide(
                    color: enabled ? TukiColors.turquoise : TukiColors.divider,
                    width: 2,
                  ),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.ios_share_rounded),
                label: Text(
                  l.exportShare,
                  textAlign: TextAlign.center,
                  style: tukiText(
                    19,
                    weight: 600,
                    color: enabled ? TukiColors.turquoise : TukiColors.ink,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.drawing,
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final StoredDrawing drawing;
  final String title;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final page = AppScope.of(context).catalog
        .chapterById(drawing.chapterId)!
        .pageById(drawing.pageId)!;
    final compact =
        MediaQuery.sizeOf(context).height < 500 ||
        MediaQuery.textScalerOf(context).scale(18) > 24;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      onTap: onTap,
      label: title,
      excludeSemantics: true,
      child: TukiCard(
        selected: selected,
        onTap: onTap,
        child: Row(
          children: [
            SizedBox(
              width: compact ? 52 : 80,
              height: compact ? 52 : 80,
              child: Center(
                child: DrawingPreview(page: page, drawing: drawing),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(title, style: tukiText(18, weight: 600))),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: TukiColors.turquoise,
              size: 26,
            ),
          ],
        ),
      ),
    );
  }
}
