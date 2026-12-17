import 'package:flutter/material.dart';

import '../../app/adaptive_layout.dart';
import '../../app/dependencies.dart';
import '../../app/theme.dart';
import '../../app/widgets.dart';
import '../../data/local/drawings_repository.dart';
import '../../l10n/app_localizations.dart';
import '../adults/adults_screen.dart';
import '../editor/editor_screen.dart';
import '../gallery/drawing_preview.dart';
import '../gallery/gallery_view.dart';
import '../store/adventures_screen.dart';
import 'catalog.dart';
import 'cover_screen.dart';
import 'recommendation.dart';

/// Inicio: alterna entre Capítulos y Mis dibujos.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF4FCED), TukiColors.aqua],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: TukiLayout.contentWidth,
              ),
              child: LayoutBuilder(
                builder: (context, space) {
                  final topTabs =
                      TukiLayout.split(context, space) || space.maxWidth >= 700;
                  final short = space.maxHeight < 500;
                  final nav = _Destinations(
                    index: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  );
                  return Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: short ? 10 : 16,
                          vertical: short ? 4 : 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _Brand(
                                compact: short || space.maxWidth < 360,
                              ),
                            ),
                            if (topTabs) ...[
                              Flexible(flex: 2, child: nav),
                              const SizedBox(width: 12),
                            ],
                            TukiRoundButton(
                              key: const ValueKey('settings'),
                              icon: Icons.settings_rounded,
                              label: l.settings,
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const AdultsScreen(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        key: const ValueKey('home-body'),
                        child: DrawingsBuilder.withStatus(
                          withStatus: (context, drawings, retry) =>
                              IndexedStack(
                                index: _tab,
                                children: [
                                  _ChaptersView(
                                    split: TukiLayout.split(context, space),
                                    latest: drawings?.firstOrNull,
                                    retry: retry,
                                  ),
                                  GalleryView(
                                    drawings: drawings,
                                    retry: retry,
                                    onExploreChapters: () =>
                                        setState(() => _tab = 0),
                                  ),
                                ],
                              ),
                        ),
                      ),
                      if (!topTabs)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                          child: nav,
                        ),
                    ],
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

class _Brand extends StatelessWidget {
  const _Brand({required this.compact});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    // La marca es un logotipo de tamaño estable con nombre accesible completo.
    return Semantics(
      header: true,
      label: kBrandName,
      excludeSemantics: true,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: compact ? 20 : 25,
                backgroundColor: const Color(0xFFFFD467),
                child: Icon(
                  Icons.palette_rounded,
                  color: TukiColors.ink,
                  size: compact ? 26 : 32,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TUKI',
                    textScaler: TextScaler.noScaling,
                    style: tukiText(
                      compact ? 29 : 35,
                      weight: 700,
                      height: 1,
                      color: TukiColors.turquoise,
                    ),
                  ),
                  Text(
                    'Little Adventures',
                    textScaler: TextScaler.noScaling,
                    style: tukiText(
                      compact ? 13 : 15,
                      weight: 600,
                      height: 1.1,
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

class _Destinations extends StatelessWidget {
  const _Destinations({required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = [l.tabChapters, l.tabGallery];
    const icons = [Icons.menu_book_rounded, Icons.image_rounded];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Material(
          color: TukiColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(30)),
            side: BorderSide(color: TukiColors.divider),
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: LayoutBuilder(
              builder: (context, box) {
                final font = MediaQuery.textScalerOf(context).scale(17);
                final sideBySide = box.maxWidth / 2 >= 54 + font * 5.4;
                return Row(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Expanded(
                        child: Semantics(
                          button: true,
                          label: labels[i],
                          selected: index == i,
                          excludeSemantics: true,
                          onTap: () => onChanged(i),
                          child: Material(
                            color: index == i
                                ? TukiColors.turquoise
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(26),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              key: ValueKey('tab-$i'),
                              onTap: () => onChanged(i),
                              child: Container(
                                alignment: Alignment.center,
                                constraints: const BoxConstraints(
                                  minHeight: 52,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 5,
                                  ),
                                  child: Wrap(
                                    alignment: WrapAlignment.center,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 7,
                                    children: [
                                      if (sideBySide)
                                        Icon(
                                          icons[i],
                                          size: 24,
                                          color: index == i
                                              ? Colors.white
                                              : TukiColors.turquoise,
                                        ),
                                      Text(
                                        labels[i],
                                        textAlign: TextAlign.center,
                                        style: tukiText(
                                          17,
                                          weight: 600,
                                          height: 1.1,
                                          color: index == i
                                              ? Colors.white
                                              : TukiColors.turquoise,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ChaptersView extends StatelessWidget {
  const _ChaptersView({
    required this.split,
    required this.latest,
    required this.retry,
  });
  final StoredDrawing? latest;
  final VoidCallback? retry;
  final bool split;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final short = box.maxHeight < 440;
        final pad = short ? TukiLayout.smallGutter : TukiLayout.gutter;
        final height = (box.maxHeight - pad * 2).clamp(
          150.0,
          split ? 1050.0 : 1650.0,
        );
        final width = box.maxWidth - pad * 2;
        return ListenableBuilder(
          listenable: deps.entitlements,
          builder: (context, _) {
            final latest = this.latest;
            final resume = latest == null
                ? null
                : _ContinueCard(drawing: latest, compact: short);
            return SingleChildScrollView(
              key: const PageStorageKey('chapters-scroll'),
              padding: EdgeInsets.all(pad),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (box.maxHeight - pad * 2).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (retry != null) DrawingListError(onRetry: retry!),
                    if (!split && resume != null) ...[
                      resume,
                      const SizedBox(height: 12),
                    ],
                    for (final (i, chapter)
                        in deps.catalog.chapters.indexed) ...[
                      if (i > 0) const SizedBox(height: 20),
                      _ChapterCard(
                        chapter: chapter,
                        split: split,
                        resume: i == 0 && split ? resume : null,
                        height: height,
                        width: width,
                        short: short,
                        hasRecent: latest != null,
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ChapterCard extends StatelessWidget {
  const _ChapterCard({
    required this.chapter,
    required this.split,
    required this.resume,
    required this.height,
    required this.width,
    required this.short,
    required this.hasRecent,
  });

  final Chapter chapter;
  final bool split;
  final Widget? resume;
  final double height;
  final double width;
  final bool short;
  final bool hasRecent;

  void _open(BuildContext context) {
    // Un capítulo no incluido solo lleva al área protegida para adultos.
    if (!AppScope.of(context).entitlements.isUnlocked(chapter)) {
      openAdventures(context);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CoverScreen(chapterId: chapter.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final title = chapter.title.of(contentLanguage(context));
    final unlocked = AppScope.of(context).entitlements.isUnlocked(chapter);
    final broad = width >= 650;
    final titleStyle = tukiText(
      short ? 24 : (broad ? 36 : 27),
      color: TukiColors.ink,
      weight: 700,
      height: 1.08,
    );
    final actions = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (resume != null) ...[resume!, SizedBox(height: short ? 10 : 24)],
        Semantics(
          header: true,
          child: Text(title, style: titleStyle, textAlign: TextAlign.center),
        ),
        if (split && !short && !hasRecent)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              l.homeSubtitle,
              textAlign: TextAlign.center,
              style: tukiText(19, height: 1.3),
            ),
          ),
        SizedBox(height: short ? 8 : 16),
        TukiPrimaryButton(
          key: ValueKey('explore-${chapter.id}'),
          label: unlocked ? l.explore : l.adultsTitle,
          icon: unlocked ? Icons.explore_rounded : Icons.lock_rounded,
          compact: short,
          onPressed: () => _open(context),
        ),
        if (split &&
            unlocked &&
            width >= 900 &&
            height >= 520 &&
            chapter.pages.isNotEmpty)
          _QuickPages(chapter: chapter),
      ],
    );
    final image = ExcludeSemantics(
      child: GestureDetector(
        onTap: () => _open(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(TukiLayout.cardRadius - 6),
          child: Image.asset(
            chapter.coverAsset,
            key: ValueKey('art-${chapter.id}'),
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, _, _) => const ColoredBox(
              color: TukiColors.selectedTint,
              child: Center(
                child: Icon(
                  Icons.forest_rounded,
                  size: 54,
                  color: TukiColors.turquoise,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final maxImageHeight =
        height - (short ? 122 : 166) - (hasRecent ? (short ? 102 : 130) : 0);
    final artHeight = maxImageHeight.clamp(
      140.0,
      (width * 1.25 + 12).clamp(140.0, double.infinity),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TukiLayout.cardRadius),
        color: TukiColors.surface,
        boxShadow: const [
          BoxShadow(
            blurRadius: 22,
            offset: Offset(0, 6),
            color: Color(0x16153C33),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: split
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: (height * 0.8).clamp(width * 0.33, width * 0.52),
                    height: (height - 12).clamp(120.0, width * 0.65),
                    child: image,
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(short ? 10 : 28),
                      child: actions,
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: artHeight, child: image),
                  Padding(
                    padding: EdgeInsets.all(short ? 10 : 16),
                    child: actions,
                  ),
                ],
              ),
      ),
    );
  }
}

/// Atajos a láminas del nivel sugerido cuando hay espacio al lado del bosque.
class _QuickPages extends StatelessWidget {
  const _QuickPages({required this.chapter});
  final Chapter chapter;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final lang = contentLanguage(context);
    final recommender = PageRecommender(
      deps.catalog,
      ageRangeId: deps.preferences.ageRangeId,
    );
    final pages = recommender
        .pagesFor(chapter, levelId: recommender.initialFilter(chapter))
        .take(3);
    void open(CatalogPage page) {
      if (!deps.entitlements.isUnlocked(chapter)) {
        openAdventures(context);
        return;
      }
      Navigator.of(context).push(
        EditorScreen.route(
          chapterId: chapter.id,
          pageId: page.id,
          origin: EditorOrigin.home,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        children: [
          Semantics(
            header: true,
            child: Text(
              l.choosePage,
              style: tukiText(21, weight: 600),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final (index, page) in pages.indexed) ...[
                if (index > 0) const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: l.pageCardSemantics(
                      page.title.of(lang),
                      page.level.name.of(lang),
                    ),
                    onTap: () => open(page),
                    excludeSemantics: true,
                    child: TukiCard(
                      key: ValueKey('quick-${chapter.id}-${page.id}'),
                      padding: const EdgeInsets.all(8),
                      onTap: () => open(page),
                      child: SizedBox(
                        height: 104,
                        child: Center(child: DrawingPreview(page: page)),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.drawing, required this.compact});
  final StoredDrawing drawing;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final chapter = deps.catalog.chapterById(drawing.chapterId)!;
    final page = chapter.pageById(drawing.pageId)!;
    final title = page.title.of(contentLanguage(context));
    void open() {
      if (!deps.entitlements.isUnlocked(chapter)) {
        openAdventures(context);
        return;
      }
      Navigator.of(context).push(
        EditorScreen.route(
          chapterId: drawing.chapterId,
          pageId: drawing.pageId,
          origin: EditorOrigin.home,
        ),
      );
    }

    return Semantics(
      button: true,
      label: '${l.continueDrawing}. $title',
      onTap: open,
      excludeSemantics: true,
      child: TukiCard(
        key: const ValueKey('continue-drawing'),
        onTap: open,
        selected: true,
        padding: EdgeInsets.all(compact ? 6 : 10),
        child: Row(
          children: [
            SizedBox.square(
              dimension: compact ? 54 : 80,
              child: Center(
                child: DrawingPreview(page: page, drawing: drawing),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.continueDrawing,
                    style: tukiText(
                      compact ? 18 : 20,
                      weight: 700,
                      height: 1.1,
                      color: TukiColors.turquoise,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(title, style: tukiText(16, height: 1.15)),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: TukiColors.turquoise,
            ),
          ],
        ),
      ),
    );
  }
}
