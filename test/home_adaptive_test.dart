import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tuki_little_adventures/data/local/drawings_repository.dart';
import 'package:tuki_little_adventures/features/chapters/cover_screen.dart';
import 'package:tuki_little_adventures/features/chapters/pages_screen.dart';
import 'package:tuki_little_adventures/features/editor/drawing_document.dart';
import 'package:tuki_little_adventures/features/editor/editor_screen.dart';

import 'app_flow_test.dart' show chapter, goBack, loadFonts, pumpApp;
import 'support/fakes.dart';

Finder _key(String name) => find.byKey(ValueKey(name));

class _IntermittentRepository extends MemoryDrawingsRepository {
  bool offline = true;

  @override
  Future<List<StoredDrawing>> all() async {
    if (offline) throw DrawingReadException('Fallo de consulta simulado');
    return super.all();
  }
}

Future<void> _save(MemoryDrawingsRepository repo, {int revision = 1}) async {
  await repo.save(
    DrawingSnapshot(
      drawingId: 'frog',
      chapterId: chapter,
      pageId: 'rana-en-la-hoja',
      templateRevision: 1,
      saveRevision: revision,
      document: const DrawingDocument(
        fills: {'hoja': 0x7CB342, 'cuerpo': 0xFFC107},
      ),
      updatedAt: DateTime.utc(2026, 12, 17, 10, revision),
    ),
  );
}

Future<void> _reach(WidgetTester tester, String name) async {
  final target = _key(name);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget, reason: name);
}

void main() {
  setUpAll(loadFonts);
  const sizes = [
    Size(320, 568),
    Size(568, 320),
    Size(390, 844),
    Size(844, 390),
    Size(430, 932),
    Size(932, 430),
    Size(800, 1280),
    Size(1280, 800),
    Size(1200, 1920),
    Size(1920, 1200),
  ];
  for (final size in sizes) {
    for (final scale in [1.0, 2.0]) {
      for (final lang in ['es', 'en']) {
        testWidgets('Portada y catálogo $size, texto $scale, $lang', (
          tester,
        ) async {
          final h = await TestHarness.create(
            deviceLanguage: lang,
            assets: preloadedAssets(realCatalog: true),
          );
          await pumpApp(tester, h, size: size, textScale: scale);
          await _reach(tester, 'explore-$chapter');
          await tester.tap(_key('explore-$chapter'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (scale == 1) {
            expect(_key('cover-color').hitTestable(), findsOneWidget);
          }
          final art = tester.getRect(_key('cover-art'));
          expect(art.overlaps(tester.getRect(_key('cover-title'))), isFalse);
          expect(art.overlaps(tester.getRect(_key('cover-intro'))), isFalse);
          await _reach(tester, 'audio-narration');
          await tester.tap(_key('audio-narration'));
          await tester.pumpAndSettle();
          expect(h.audio.narration.playing, isTrue);
          await _reach(tester, 'audio-ambience');
          await _reach(tester, 'cover-color');
          await tester.tap(_key('cover-color'));
          await tester.pumpAndSettle();
          expect(find.byType(PagesScreen), findsOneWidget);
          expect(h.audio.narration.playing, isFalse);
          expect(tester.takeException(), isNull);
          await _reach(tester, 'filter-advanced');
          await tester.tap(_key('filter-advanced'));
          await tester.pumpAndSettle();
          final pages = h.deps.catalog.chapters.first.pages
              .where((p) => p.level.id == 'advanced')
              .toList();
          expect(pages, hasLength(15));
          final first = _key('page-${pages[0].id}');
          await tester.scrollUntilVisible(
            first,
            140,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          if (scale == 1 && size.width >= 800) {
            final second = _key('page-${pages[1].id}');
            expect(tester.getRect(first).top, tester.getRect(second).top);
            expect(
              tester.getRect(first).right,
              lessThan(tester.getRect(second).left),
            );
          }
          tester.view.physicalSize = Size(size.height, size.width);
          await tester.pumpAndSettle();
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, 1400),
          );
          await tester.pumpAndSettle();
          final filter = _key('filter-advanced');
          await _reach(tester, 'filter-advanced');
          expect(
            tester
                .widget<Semantics>(
                  find
                      .descendant(of: filter, matching: find.byType(Semantics))
                      .first,
                )
                .properties
                .selected,
            isTrue,
          );
          expect(h.drawings.rows, isEmpty);
          expect(tester.takeException(), isNull);
        });
        testWidgets('Inicio $size, texto $scale, $lang', (tester) async {
          final h = await TestHarness.create(deviceLanguage: lang);
          await pumpApp(tester, h, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          expect(_key('continue-drawing'), findsNothing);
          expect(_key('settings').hitTestable(), findsOneWidget);
          final explore = _key('explore-$chapter');
          if (scale == 1) {
            expect(explore.hitTestable(), findsOneWidget);
          }
          await _reach(tester, 'explore-$chapter');
          await _save(h.drawings);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final recent = _key('continue-drawing');
          if (scale == 1) {
            expect(recent.hitTestable(), findsOneWidget);
            expect(explore.hitTestable(), findsOneWidget);
          }
          expect(
            tester.getRect(recent).bottom,
            lessThan(tester.getRect(explore).top),
          );
          final art = tester.getRect(_key('art-$chapter'));
          if (size.width > size.height) {
            expect(art.right, lessThan(tester.getRect(explore).left));
          } else {
            expect(art.top, greaterThan(tester.getRect(recent).bottom));
          }
          await _reach(tester, 'continue-drawing');
          for (final tab in ['tab-0', 'tab-1']) {
            expect(_key(tab).hitTestable(), findsOneWidget);
            expect(tester.getSize(_key(tab)).height, greaterThanOrEqualTo(48));
          }
          await tester.tap(_key('tab-1'));
          await tester.pumpAndSettle();
          expect(_key('gallery-rana-en-la-hoja'), findsOneWidget);
          tester.view.physicalSize = Size(size.height, size.width);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(_key('gallery-rana-en-la-hoja'), findsOneWidget);
          await tester.tap(_key('tab-0'));
          await tester.pumpAndSettle();
          await _reach(tester, 'continue-drawing');
          await _reach(tester, 'explore-$chapter');
          expect(h.drawings.writeAttempts, 1);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('Atajos en tablet respetan el nivel elegido y vuelven a Inicio', (
    tester,
  ) async {
    final h = await TestHarness.create(
      assets: preloadedAssets(realCatalog: true),
      prefs: {'ageRange': '6-8'},
    );
    await pumpApp(tester, h, size: const Size(1280, 800));
    final pages = h.deps.catalog.chapters.first.pages;
    final suggested = pages.firstWhere((page) => page.level.id == 'detailed');
    final easy = pages.firstWhere((page) => page.level.id == 'easy');
    final shortcut = _key('quick-$chapter-${suggested.id}');
    expect(_key('quick-$chapter-${easy.id}'), findsNothing);
    expect(shortcut.hitTestable(), findsOneWidget);
    await tester.tap(shortcut);
    await tester.pumpAndSettle();
    expect(find.byType(EditorScreen), findsOneWidget);
    await goBack(tester);
    await tester.pumpAndSettle();
    expect(shortcut.hitTestable(), findsOneWidget);
    expect(h.drawings.rows, isEmpty);
  });

  testWidgets('Acciones visibles con barras de sistema en 320 x 568', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    final h = await TestHarness.create();
    await pumpApp(tester, h, size: const Size(320, 568));
    expect(_key('explore-$chapter').hitTestable(), findsOneWidget);
    await tester.tap(_key('explore-$chapter'));
    await tester.pumpAndSettle();
    expect(_key('cover-color').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('El dibujo más reciente vuelve al editor desde Inicio', (
    tester,
  ) async {
    final h = await TestHarness.create();
    await _save(h.drawings);
    await pumpApp(tester, h, size: const Size(1280, 800));
    await tester.tap(_key('continue-drawing'));
    await tester.pumpAndSettle();
    expect(find.byType(EditorScreen), findsOneWidget);
    await goBack(tester);
    await tester.pumpAndSettle();
    expect(_key('continue-drawing'), findsOneWidget);
    await tester.tap(_key('explore-$chapter'));
    await tester.pumpAndSettle();
    expect(find.byType(CoverScreen), findsOneWidget);
    expect(h.drawings.writeAttempts, 1);
  });

  testWidgets(
    'Una lectura fallida se puede reintentar y conserva el último resultado',
    (tester) async {
      final repo = _IntermittentRepository();
      await _save(repo);
      final h = await TestHarness.create(drawings: repo);
      await pumpApp(tester, h);
      expect(_key('retry-drawings'), findsOneWidget);
      expect(_key('explore-$chapter'), findsOneWidget);
      await tester.tap(_key('tab-1'));
      await tester.pumpAndSettle();
      expect(_key('gallery-empty'), findsNothing);
      expect(find.text('No pudimos cargar tus dibujos.'), findsOneWidget);
      repo.offline = false;
      await tester.tap(_key('retry-drawings'));
      await tester.pumpAndSettle();
      expect(_key('gallery-rana-en-la-hoja'), findsOneWidget);
      repo.offline = true;
      await _save(repo, revision: 2);
      await tester.pumpAndSettle();
      expect(_key('retry-drawings'), findsOneWidget);
      expect(_key('gallery-rana-en-la-hoja'), findsOneWidget);
      repo.offline = false;
      await tester.tap(_key('retry-drawings'));
      await tester.pumpAndSettle();
      expect(_key('retry-drawings'), findsNothing);
      expect(repo.writeAttempts, 2);
    },
  );

  testWidgets(
    'Mis dibujos monta filas a demanda y llega hasta la última obra',
    (tester) async {
      final h = await TestHarness.create(
        assets: preloadedAssets(realCatalog: true),
      );
      final pages = h.deps.catalog.chapters.first.pages;
      for (final (index, page) in pages.indexed) {
        await h.drawings.save(
          DrawingSnapshot(
            drawingId: page.id,
            chapterId: chapter,
            pageId: page.id,
            templateRevision: 1,
            saveRevision: 1,
            document: DrawingDocument.empty,
            updatedAt: DateTime.utc(
              2026,
              12,
              17,
            ).subtract(Duration(minutes: index)),
          ),
        );
      }
      await pumpApp(tester, h, size: const Size(1280, 800));
      await tester.tap(_key('tab-1'));
      await tester.pumpAndSettle();
      expect(_key('gallery-${pages.first.id}'), findsOneWidget);
      final last = _key('gallery-${pages.last.id}');
      expect(last, findsNothing);
      await tester.scrollUntilVisible(
        last,
        480,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(last.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
