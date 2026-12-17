// Ejecutar con flutter test test/support/adults_preview.dart.
// Solo datos de prueba y recursos del proyecto. Las capturas quedan en build/.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tuki_little_adventures/app/app.dart';
import 'package:tuki_little_adventures/data/local/drawings_repository.dart';
import 'package:tuki_little_adventures/features/editor/drawing_document.dart';

import '../app_flow_test.dart' show chapter, loadFonts;
import '../adults_adaptive_test.dart' show answer;
import 'fakes.dart';

void main() {
  setUpAll(() async {
    await loadFonts();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final (screen, size) in [
    ('phone', const Size(390, 844)),
    ('small', const Size(568, 320)),
    ('tablet', const Size(1280, 800)),
    ('portrait', const Size(800, 1280)),
  ]) {
    testWidgets('Visual review $screen', (tester) async {
      final h = await TestHarness.create(
        assets: preloadedAssets(realCatalog: true),
        instantExportRender: true,
      );
      final boundary = GlobalKey();
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: TukiApp(deps: h.deps),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> capture(String state) async {
        // El decodificador de imágenes del motor termina en tiempo real.
        await tester.runAsync(() async {
          final ctx = tester.element(find.byType(Scaffold).first);
          await Future.wait([
            for (final el in find.byType(Image).evaluate())
              precacheImage((el.widget as Image).image, ctx),
          ]);
        });
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          final view =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await view.toImage();
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          final dest = File('build/adults-review/$screen-$state.png');
          await dest.parent.create(recursive: true);
          await dest.writeAsBytes(data!.buffer.asUint8List());
        });
      }

      Future<void> tap(String value) async {
        final key = find.byKey(ValueKey(value));
        await tester.ensureVisible(key);
        await tester.pumpAndSettle();
        await tester.tap(key);
        await tester.pumpAndSettle();
      }

      final pages = h.deps.catalog.chapters.first.pages;
      for (final (i, page) in pages.take(4).indexed) {
        final template = await h.deps.catalogRepository.loadTemplate(page);
        await h.drawings.save(
          DrawingSnapshot(
            drawingId: page.id,
            chapterId: chapter,
            pageId: page.id,
            templateRevision: template.revision,
            saveRevision: 1,
            document: DrawingDocument.empty,
            updatedAt: DateTime.utc(2026, 12, 1, 10, i),
          ),
        );
      }
      await tester.pumpAndSettle();
      await tap('settings');
      await capture('settings');
      await tap('export-open');
      await capture('gate');
      await answer(tester);
      await tap('export-${pages[3].id}');
      await capture('picker');
      await tap('export-save');
      await capture('saved');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap('adventures-open');
      await answer(tester);
      await capture('adventures');
    });
  }
}
