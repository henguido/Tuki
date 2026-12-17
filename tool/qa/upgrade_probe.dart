// Punto de entrada exclusivo del emulador. Nunca se empaqueta en QA estable.
import 'package:flutter/widgets.dart';
import 'package:tuki_little_adventures/app/app.dart';
import 'package:tuki_little_adventures/app/dependencies.dart';
import 'package:tuki_little_adventures/data/local/drawings_repository.dart';
import 'package:tuki_little_adventures/features/editor/drawing_document.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const phase = String.fromEnvironment('TUKI_UPGRADE_PHASE');
  if (phase != 'seed' && phase != 'verify') {
    throw StateError('Missing upgrade test phase.');
  }
  final deps = await AppDependencies.create();
  final chapter = deps.catalog.chapters.first;
  final page = chapter.pages.first;
  final template = await deps.catalogRepository.loadTemplate(page);
  final document = DrawingDocument(
    fills: {template.regions.first.id: 0x12AB79},
    ops: const [
      StrokeOp(
        kind: StrokeKind.brush,
        color: 0xEA5313,
        width: 5,
        points: [Offset(30, 40), Offset(75, 85)],
      ),
    ],
  );
  final prefs = deps.preferences;
  final drawings = deps.drawings;
  const drawingId = 'upgrade-fixture';
  final date = DateTime.utc(2026, 12, 17);
  if (phase == 'seed') {
    if ((await drawings.all()).isNotEmpty || prefs.ageSetupDone) {
      throw StateError('Test requires a clean emulator.');
    }
    await prefs.setLanguage('es');
    await prefs.setNarrationEnabled(false);
    await prefs.setAgeRange(deps.catalog.ageRanges.first.id);
    final result = await drawings.save(
      DrawingSnapshot(
        drawingId: drawingId,
        chapterId: chapter.id,
        pageId: page.id,
        templateRevision: template.revision,
        saveRevision: 7,
        document: document,
        updatedAt: date,
      ),
    );
    if (result != SaveOutcome.written) throw StateError('Save failed.');
  }
  // La segunda versión solo lee. Un borrado seguido de un reinicio no pasa.
  final saved = await drawings.find(chapter.id, page.id);
  if (saved == null ||
      saved.drawingId != drawingId ||
      saved.templateRevision != template.revision ||
      saved.saveRevision != 7 ||
      saved.updatedAt != date ||
      saved.document != document ||
      (await drawings.all()).length != 1 ||
      !prefs.ageSetupDone ||
      prefs.ageRangeId != deps.catalog.ageRanges.first.id ||
      prefs.languageCode != 'es' ||
      prefs.narrationEnabled) {
    throw StateError('Drawing or preferences mismatch after $phase.');
  }
  runApp(TukiApp(deps: deps));
  WidgetsBinding.instance.addPostFrameCallback((_) {
    debugPrint('TUKI_UPGRADE_OK_$phase');
  });
}
