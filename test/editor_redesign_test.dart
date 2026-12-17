import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tuki_little_adventures/features/editor/drawing_canvas.dart';
import 'package:tuki_little_adventures/features/editor/editor_controller.dart';

import 'app_flow_test.dart' show loadFonts, openFrogFromHome, pumpApp;
import 'support/fakes.dart';

Finder key(String value) => find.byKey(ValueKey(value));

Future<void> tapReachable(WidgetTester tester, String value) async {
  final finder = key(value);
  expect(finder, findsOneWidget, reason: value);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  expect(finder.hitTestable(), findsOneWidget, reason: value);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadFonts);
  const sizes = <Size>[
    Size(320, 568),
    Size(390, 844),
    Size(568, 320),
    Size(932, 430),
    Size(800, 1280),
    Size(1280, 800),
    Size(1200, 1920),
    Size(1920, 1200),
  ];
  for (final size in sizes) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('redesigned dock ${size.width}x${size.height} scale $scale', (
        tester,
      ) async {
        final h = await TestHarness.create();
        await pumpApp(tester, h);
        await openFrogFromHome(tester);
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final canvas = key('drawing-canvas');
        expect(tester.getSize(canvas).width, greaterThan(180));
        expect(tester.getSize(canvas).height, greaterThan(130));
        expect(key('tool-fill').hitTestable(), findsOneWidget);

        await tapReachable(tester, 'palette-more');
        await tapReachable(tester, 'color-8e44ad');
        final controller = tester
            .widget<DrawingCanvas>(find.byType(DrawingCanvas))
            .controller;
        expect(controller.color, 0x8e44ad);

        // The final color remains reachable and the side tools stay pinned.
        await tester.ensureVisible(key('color-ffffff'));
        await tester.pumpAndSettle();
        expect(key('color-ffffff').hitTestable(), findsOneWidget);
        if (size.width >= 900 ||
            (size.width >= 520 && size.width > size.height)) {
          expect(key('tool-fill').hitTestable(), findsOneWidget);
        }
        await tapReachable(tester, 'tool-brush');
        expect(controller.tool, EditorTool.brush);
        await tapReachable(tester, 'size-large');
        expect(controller.strokeSize, StrokeSize.large);
        expect(tester.takeException(), isNull);

        await tapReachable(tester, 'editor-fullscreen');
        final canvasArea = tester.getRect(key('fullscreen-canvas-area'));
        final panel = tester.getRect(key('fullscreen-tool-panel'));
        expect(
          canvasArea.overlaps(panel),
          isFalse,
          reason: 'immersive tools must never cover the painting area',
        );
        expect(
          key('palette-more'),
          findsNothing,
          reason: 'expanded palette is retained when the layout changes',
        );
        expect(controller.color, 0x8e44ad);
        await tapReachable(tester, 'editor-toggle-tools');
        expect(key('fullscreen-tool-panel'), findsNothing);
        await tapReachable(tester, 'editor-toggle-tools');
        expect(key('palette-more'), findsNothing);
        await tapReachable(tester, 'color-ffffff');
        expect(controller.color, 0xffffff);
        await tapReachable(tester, 'editor-exit-fullscreen');
        expect(key('palette-more'), findsNothing);
        expect(controller.tool, EditorTool.brush);
        expect(controller.strokeSize, StrokeSize.large);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
