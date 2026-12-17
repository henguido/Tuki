import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tuki_little_adventures/data/local/drawings_repository.dart';
import 'package:tuki_little_adventures/features/adults/export_picker_screen.dart';
import 'package:tuki_little_adventures/features/adults/export_service.dart';
import 'package:tuki_little_adventures/features/editor/drawing_document.dart';
import 'package:tuki_little_adventures/features/store/adventures_screen.dart';

import 'app_flow_test.dart' show chapter, loadFonts, pumpApp;
import 'support/fakes.dart';

Finder byId(String id) => find.byKey(ValueKey(id));
Future<void> reach(WidgetTester tester, String id) async {
  final target = byId(id);
  expect(target, findsOneWidget, reason: id);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget, reason: id);
}

Future<void> press(WidgetTester tester, String id) async {
  await reach(tester, id);
  await tester.tap(byId(id));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull, reason: id);
}

Future<void> addDrawing(TestHarness h, String page) async {
  await h.drawings.save(
    DrawingSnapshot(
      drawingId: page,
      chapterId: chapter,
      pageId: page,
      templateRevision: 1,
      saveRevision: 7,
      document: const DrawingDocument(fills: {'pico': 0xFDD835}),
      updatedAt: DateTime.utc(2026, 12, 17, page == 'quetzal' ? 9 : 8),
    ),
  );
}

String question(WidgetTester tester) =>
    tester.widget<Text>(byId('adult-gate-question')).data!;

Future<void> answer(WidgetTester tester) async {
  final m = RegExp(r'(\d+) × (\d+)').firstMatch(question(tester))!;
  final value = int.parse(m[1]!) * int.parse(m[2]!);
  await tester.enterText(byId('adult-gate-input'), '$value');
  await tester.pumpAndSettle();
  await press(tester, 'adult-gate-ok');
}

Future<void> openPicker(WidgetTester tester, TestHarness h) async {
  await addDrawing(h, 'quetzal');
  await addDrawing(h, 'sendero');
  await pumpApp(tester, h);
  await press(tester, 'settings');
  await press(tester, 'export-open');
  await answer(tester);
  await press(tester, 'export-quetzal');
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
        testWidgets('Adultos $size, escala $scale, $lang', (tester) async {
          final h = await TestHarness.create(
            deviceLanguage: lang,
            instantExportRender: true,
          );
          await addDrawing(h, 'quetzal');
          await pumpApp(tester, h, size: size, textScale: scale);
          await press(tester, 'settings');
          final profile = tester.getRect(byId('adult-preferences'));
          final controls = tester.getRect(byId('adult-controls'));
          expect(profile.overlaps(controls), isFalse);
          if (size.width >= 1100 || (size.width >= 800 && scale == 1)) {
            expect(profile.right, lessThan(controls.left));
          }
          if (size.width <= 430) {
            expect(profile.bottom, lessThan(controls.top));
          }
          await press(tester, 'age-6-8');
          expect(h.deps.preferences.ageRangeId, '6-8');
          await press(tester, 'switch-ambience');
          expect(h.deps.preferences.ambienceEnabled, isFalse);
          await press(tester, 'switch-narration');
          expect(h.deps.preferences.narrationEnabled, isFalse);
          await press(tester, 'export-open');
          final challenge = question(tester);
          await tester.enterText(byId('adult-gate-input'), '1');
          tester.view.viewInsets = FakeViewPadding(
            bottom: size.height > 500 ? 220 : 110,
          );
          await tester.pumpAndSettle();
          expect(question(tester), challenge);
          expect(tester.takeException(), isNull);
          await press(tester, 'adult-gate-ok');
          expect(find.byType(ExportPickerScreen), findsNothing);
          expect(h.gateway.calls, 0);
          tester.view.viewInsets = const FakeViewPadding();
          tester.view.physicalSize = Size(size.height, size.width);
          await tester.pumpAndSettle();
          expect(question(tester), challenge);
          await answer(tester);
          expect(find.byType(ExportPickerScreen), findsOneWidget);
          await press(tester, 'export-quetzal');
          tester.view.physicalSize = size;
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await press(tester, 'export-save');
          expect(h.gateway.saved.single.$1, 'tuki-quetzal.png');
          expect(byId('export-result'), findsOneWidget);
          h.gateway.next = ExportResult.canceled;
          await press(tester, 'export-share');
          expect(h.gateway.shared, isEmpty);
          expect(h.gateway.calls, 2);
          expect(h.drawings.writeAttempts, 1);
          expect(h.drawings.rows.values.single.saveRevision, 7);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('Cancelar las tres acciones protegidas no navega ni exporta', (
    tester,
  ) async {
    final h = await TestHarness.create();
    await pumpApp(tester, h);
    await press(tester, 'settings');
    for (final entry in [
      'export-open',
      'adventures-open',
      'privacy-policy-open',
    ]) {
      await press(tester, entry);
      await press(tester, 'adult-gate-cancel');
      expect(find.byType(ExportPickerScreen), findsNothing);
      expect(find.byType(AdventuresScreen), findsNothing);
      expect(byId('adult-gate-input'), findsNothing);
      expect(h.gateway.calls, 0);
    }
  });

  testWidgets('Tras una pausa solo una nueva acción pide otra confirmación', (
    tester,
  ) async {
    final h = await TestHarness.create(instantExportRender: true);
    await openPicker(tester, h);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(h.gateway.calls, 0);
    expect(byId('adult-gate-input'), findsNothing);
    await press(tester, 'export-share');
    await press(tester, 'adult-gate-cancel');
    expect(h.gateway.calls, 0);
    await press(tester, 'export-save');
    await answer(tester);
    expect(h.gateway.saved.single.$1, 'tuki-quetzal.png');
  });

  testWidgets(
    'El resultado corresponde a la obra elegida y el menú tiene ancla',
    (tester) async {
      final h = await TestHarness.create(instantExportRender: true);
      await openPicker(tester, h);
      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpAndSettle();
      h.gateway.next = ExportResult.unconfirmed;
      await press(tester, 'export-share');
      expect(h.gateway.receivedShareOrigin, isTrue);
      expect(find.textContaining('No se pudo confirmar'), findsOneWidget);
      await press(tester, 'export-sendero');
      expect(byId('export-result'), findsNothing);
      h.gateway.next = ExportResult.failed;
      await press(tester, 'export-save');
      expect(find.textContaining('No se pudo exportar'), findsOneWidget);
      expect(h.drawings.writeAttempts, 2);
    },
  );

  testWidgets(
    'Dos toques y salir durante la generación no abren el diálogo del sistema',
    (tester) async {
      final pending = Completer<Uint8List>();
      var renders = 0;
      final h = await TestHarness.create(
        exportRenderer: (_, _) {
          renders++;
          return pending.future;
        },
      );
      await openPicker(tester, h);
      await tester.tap(byId('export-save'));
      await tester.tap(byId('export-save'));
      await tester.pump();
      expect(renders, 1);
      await tester.tap(byId('export-sendero'));
      await tester.pump();
      expect(
        tester
            .widget<Semantics>(
              find
                  .descendant(
                    of: byId('export-quetzal'),
                    matching: find.byType(Semantics),
                  )
                  .first,
            )
            .properties
            .selected,
        isTrue,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      pending.complete(Uint8List.fromList([137, 80, 78, 71]));
      await tester.pumpAndSettle();
      expect(h.gateway.calls, 0);
      expect(h.drawings.writeAttempts, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('No hay obras para exportar y se puede volver en horizontal', (
    tester,
  ) async {
    final h = await TestHarness.create();
    await pumpApp(tester, h, size: const Size(568, 320), textScale: 2);
    await press(tester, 'settings');
    await press(tester, 'export-open');
    await answer(tester);
    expect(byId('export-empty'), findsOneWidget);
    expect(byId('export-save'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(byId('adult-preferences'), findsOneWidget);
  });
}
