// Validación de las 60 láminas con el motor real del editor.
//
// Lee cada plantilla generada por tool/laminas/convertir.py y sus sondas
// (tool/laminas/validacion/<ID>.json) y ejecuta las comprobaciones. Solo
// reescribe la evidencia con TUKI_WRITE_APPROVAL_EVIDENCE=1, para que una
// prueba normal o CI nunca ensucie el checkout. Una lámina solo se aprueba si
// pasa todas; tool/laminas/manifiesto.py publica únicamente las aprobadas.
//
// Lo que este archivo NO puede comprobar (necesita un dispositivo) queda
// anotado como tal en la matriz: rendimiento en Android y tacto real.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tuki_little_adventures/data/local/database.dart';
import 'package:tuki_little_adventures/data/local/drawings_repository.dart';
import 'package:tuki_little_adventures/features/chapters/catalog.dart';
import 'package:tuki_little_adventures/features/editor/canvas_viewport.dart';
import 'package:tuki_little_adventures/features/editor/drawing_document.dart';
import 'package:tuki_little_adventures/features/editor/drawing_renderer.dart';
import 'package:tuki_little_adventures/features/editor/editor_controller.dart';
import 'package:tuki_little_adventures/features/editor/page_template.dart';

import 'support/assets.dart';

const _niveles = {'E': 'easy', 'M': 'medium', 'D': 'detailed', 'A': 'advanced'};

/// Color único por región, lejos del blanco del papel y del negro de la tinta.
int _color(int i) =>
    ((40 + (i * 53) % 180) << 16) |
    ((40 + (i * 97) % 180) << 8) |
    (40 + (i * 29) % 180);

/// Color de auditoría sin colisiones para identificar la región que realmente
/// produjo cada píxel. Se mantiene lejos del blanco y del color de la tinta.
int _auditColor(int i) => 0x400000 | (i + 1);

int _rgbAt(ByteData bytes, int width, int x, int y) {
  final o = (y * width + x) * 4;
  return (bytes.getUint8(o) << 16) |
      (bytes.getUint8(o + 1) << 8) |
      bytes.getUint8(o + 2);
}

/// Mismo color salvo el suavizado de un borde de tinta vecino (el centro de
/// una zona diminuta queda a un par de píxeles de la línea).
bool _parecido(int a, int b) {
  for (final shift in [16, 8, 0]) {
    if ((((a >> shift) & 0xFF) - ((b >> shift) & 0xFF)).abs() > 10) {
      return false;
    }
  }
  return true;
}

/// Lienzos de referencia: teléfono vertical, teléfono pequeño, teléfono
/// horizontal y tableta horizontal (área del lienzo, no de la pantalla).
const _lienzos = {
  'telefono_vertical': Size(366, 470),
  'telefono_pequeno': Size(296, 240),
  'telefono_horizontal': Size(540, 300),
  'tableta_horizontal': Size(820, 690),
};

void main() {
  final ids = [
    for (final letra in ['E', 'M', 'D', 'A'])
      for (var i = 1; i <= 15; i++) '$letra${i.toString().padLeft(2, '0')}',
  ];
  final matriz = <String, Map<String, Object?>>{};

  tearDownAll(() {
    if (Platform.environment['TUKI_WRITE_APPROVAL_EVIDENCE'] == '1') {
      File('tool/laminas/aprobacion.json').writeAsStringSync(
        '${const JsonEncoder.withIndent(' ').convert(matriz)}\n',
      );
    }
  });

  for (final id in ids) {
    test('lámina $id', () async {
      final medidas = jsonDecode(
        File('tool/laminas/validacion/$id.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final sondas = (medidas['sondas'] as List).cast<Map<String, dynamic>>();
      final pruebas = <String, Object?>{};
      final fallos = <String>[];
      void anota(String nombre, bool ok, [String detalle = '']) {
        pruebas[nombre] = ok
            ? 'ok'
            : 'FALLO${detalle.isEmpty ? '' : ': $detalle'}';
        if (!ok) fallos.add('$nombre $detalle');
      }

      // 1. Carga con el parser del editor.
      final reloj = Stopwatch()..start();
      final archivo = File(medidas['plantilla'] as String);
      final template = PageTemplate.fromJson(
        jsonDecode(archivo.readAsStringSync()) as Map<String, dynamic>,
      );
      final cargaMs = reloj.elapsedMilliseconds;
      anota(
        'carga',
        template.regions.isNotEmpty &&
            template.inks.isNotEmpty &&
            template.revision == medidas['revision'],
      );

      // 2. Cantidad de regiones: la que midió el conversor.
      anota(
        'regiones',
        template.regions.length == sondas.length &&
            template.regions.length == medidas['regiones'],
        '${template.regions.length}',
      );

      // 3. Relleno individual: el centro de cada parte de cada región
      // pertenece a esa región y a ninguna otra.
      final ajenos = <String>[];
      final reemplazadosPorTolerancia = <String>[];
      var sondasVisibles = 0;
      for (final s in sondas) {
        for (final p in (s['puntos'] as List).cast<List<dynamic>>()) {
          final punto = Offset((p[0] as num) + 0.5, (p[1] as num) + 0.5);
          if (template.inkAt(punto)) continue;
          sondasVisibles++;
          final hit = template.regionAt(punto);
          if (hit != s['id']) ajenos.add('${s['id']}→$hit');
          final cercano = template.regionNear(
            punto,
            template.viewBox.longestSide * 0.02,
          );
          if (cercano != s['id']) {
            reemplazadosPorTolerancia.add('${s['id']}→$cercano');
          }
        }
      }
      final controller = EditorController(template: template);
      final relojSeleccion = Stopwatch()..start();
      var rellenos = 0;
      for (var i = 0; i < sondas.length; i++) {
        final p = (sondas[i]['puntos'] as List).first as List<dynamic>;
        final punto = Offset((p[0] as num) + 0.5, (p[1] as num) + 0.5);
        if (template.inkAt(punto)) continue;
        controller.color = _color(i);
        final antes = controller.document.fills.length;
        if (controller.fillAt(punto) &&
            controller.document.fills.length == antes + 1 &&
            controller.document.fills[sondas[i]['id']] == _color(i)) {
          rellenos++;
        }
      }
      final seleccionMs = relojSeleccion.elapsedMilliseconds;
      anota(
        'relleno_individual',
        ajenos.isEmpty && rellenos == sondasVisibles,
        ajenos.take(3).join(' '),
      );
      anota(
        'tolerancia_conserva_acierto_exacto',
        reemplazadosPorTolerancia.isEmpty,
        reemplazadosPorTolerancia.take(3).join(' '),
      );
      final pintado = controller.document;

      // 4. Fugas: se pinta la lámina con un color por región y se lee el
      // píxel de cada sonda. Sin pintar, todas deben seguir en blanco.
      final box = template.viewBox;
      final lado = box.longestSide.round();
      Future<ByteData> pixeles(DrawingDocument doc) async {
        final image = await DrawingRenderer.toImage(
          template,
          doc,
          maxSide: lado,
        );
        final data = await image.toByteData();
        image.dispose();
        return data!;
      }

      reloj.reset();
      final lleno = await pixeles(pintado);
      final pintaMs = reloj.elapsedMilliseconds;
      if (Platform.environment['TUKI_PRINT_REGION_METRICS'] == '1') {
        // ignore: avoid_print
        print(
          'TUKI_REGION_METRIC $id regions=${template.regions.length} '
          'load_ms=$cargaMs select_all_ms=$seleccionMs paint_all_ms=$pintaMs '
          'kb=${archivo.lengthSync() ~/ 1024}',
        );
      }
      final vacio = await pixeles(DrawingDocument.empty);
      final ancho = DrawingRenderer.pixelSize(template, lado).width;
      final fugas = <String>[];
      for (var i = 0; i < sondas.length; i++) {
        for (final p in (sondas[i]['puntos'] as List).cast<List<dynamic>>()) {
          final x = p[0] as int, y = p[1] as int;
          if (template.inkAt(Offset(x + 0.5, y + 0.5))) continue;
          if (!_parecido(_rgbAt(lleno, ancho, x, y), _color(i))) {
            fugas.add('${sondas[i]['id']}@$x,$y');
          }
          if (!_parecido(_rgbAt(vacio, ancho, x, y), 0xFFFFFF)) {
            fugas.add('${sondas[i]['id']} no blanca');
          }
        }
      }
      anota(
        'sin_fugas',
        fugas.isEmpty &&
            (medidas['fuga'] as num) < 0.001 &&
            (medidas['solape_visible'] as num) < 0.001 &&
            (medidas['papel_sin_region'] as num) < 0.001,
        fugas.take(3).join(' '),
      );

      // 4b. Barrido de proximidad: las sondas centrales anteriores detectan
      // regiones equivocadas, pero no ejercitan los píxeles cercanos a un
      // divisor visible. Se vuelve a pintar con un color único por región y
      // se muestrean anillos alrededor de cada parte. Los puntos cubiertos por
      // tinta se omiten; en papel visible, el color rasterizado debe coincidir
      // con la misma región que seleccionaría un toque del motor.
      var auditado = DrawingDocument.empty;
      final indicePorId = <String, int>{};
      for (var i = 0; i < template.regions.length; i++) {
        indicePorId[template.regions[i].id] = i;
        auditado = auditado.withFill(template.regions[i].id, _auditColor(i));
      }
      final pixelesAuditados = await pixeles(auditado);
      final bordesFallidos = <String>[];
      var muestrasBorde = 0;
      const radios = [3.0, 7.0, 13.0];
      for (final s in sondas) {
        for (final p in (s['puntos'] as List).cast<List<dynamic>>()) {
          final centro = Offset(
            (p[0] as num).toDouble() + 0.5,
            (p[1] as num).toDouble() + 0.5,
          );
          for (final radio in radios) {
            for (var k = 0; k < 12; k++) {
              final angulo = k * math.pi / 6;
              final punto =
                  centro + Offset(math.cos(angulo), math.sin(angulo)) * radio;
              if (!box.contains(punto)) continue;
              final x = punto.dx.floor(), y = punto.dy.floor();
              // El último píxel toca el clip del lienzo y puede mezclar el
              // color con transparencia por antialias. No representa una
              // frontera entre dos zonas coloreables.
              if (x <= box.left ||
                  y <= box.top ||
                  x >= box.right - 1 ||
                  y >= box.bottom - 1) {
                continue;
              }
              // Una lectura no blanca en la obra vacía es tinta visible. La
              // línea debe permanecer encima del relleno y no es una muestra
              // válida del color interior.
              if (!_parecido(_rgbAt(vacio, ancho, x, y), 0xFFFFFF)) continue;
              // La geometría vectorial de la tinta incluye el centro exacto
              // del contorno aunque el píxel antialiasado quede casi blanco.
              // Tocar ahí debe ignorarse, no seleccionar la región oculta.
              if (template.inkAt(Offset(x + 0.5, y + 0.5))) continue;
              // El raster representa el centro del píxel leído, no la
              // coordenada fraccionaria original del anillo.
              final id = template.regionAt(Offset(x + 0.5, y + 0.5));
              final indice = id == null ? null : indicePorId[id];
              muestrasBorde++;
              if (indice == null ||
                  !_parecido(
                    _rgbAt(pixelesAuditados, ancho, x, y),
                    _auditColor(indice),
                  )) {
                bordesFallidos.add('${s['id']}@$x,$y→${id ?? 'ninguna'}');
              }
            }
          }
        }
      }
      anota(
        'coherencia_contorno_relleno',
        muestrasBorde > sondas.length * 3 &&
            bordesFallidos.length / muestrasBorde < 0.001,
        '${bordesFallidos.take(3).join(' ')} '
            '(${bordesFallidos.length}/$muestrasBorde muestras)',
      );

      // 5. Deshacer y rehacer: una secuencia representativa recorre ambas
      // pilas sin pérdida. El controlador conserva deliberadamente 200 pasos,
      // por lo que no se usa aquí el documento de auditoría completo.
      final historial = EditorController(template: template);
      final pasosHistorial = math.min(40, sondas.length);
      for (var i = 0; i < pasosHistorial; i++) {
        final p = (sondas[i]['puntos'] as List).first as List<dynamic>;
        historial.color = _color(i);
        expect(
          historial.fillAt(Offset((p[0] as num) + 0.5, (p[1] as num) + 0.5)),
          true,
          reason: '$id ${sondas[i]['id']}',
        );
      }
      final pintadoHistorial = historial.document;
      var pasos = 0;
      while (historial.undo()) {
        pasos++;
      }
      anota(
        'deshacer',
        pasos == pasosHistorial && historial.document.isEmpty,
        '$pasos pasos',
      );
      var rehechos = 0;
      while (historial.redo()) {
        rehechos++;
      }
      anota(
        'rehacer',
        rehechos == pasosHistorial && historial.document == pintadoHistorial,
        '$rehechos pasos',
      );

      // 6. Guardado y recuperación en SQLite (en memoria).
      final db = TukiDatabase(NativeDatabase.memory());
      final repo = DriftDrawingsRepository(db);
      final pagina = medidas['pagina'] as String;
      final conTrazo = pintado.withOp(
        StrokeOp(
          kind: StrokeKind.brush,
          color: 0x1E88E5,
          width: 20,
          points: [box.center, box.center + const Offset(40, 25)],
        ),
      );
      await repo.save(
        DrawingSnapshot(
          drawingId: 'd-$id',
          chapterId: 'bosque-nuboso',
          pageId: pagina,
          templateRevision: template.revision,
          saveRevision: 1,
          document: conTrazo,
          updatedAt: DateTime.utc(2026, 11, 13),
        ),
      );
      final leido = await repo.find('bosque-nuboso', pagina);
      await repo.close();
      anota(
        'guardado',
        leido != null &&
            leido.templateRevision == template.revision &&
            mapEquals(leido.document.fills, pintado.fills) &&
            leido.document.ops.length == 1 &&
            leido.document.fills.keys.every(template.hasRegion),
      );

      // 7 y 9. Encaje sin deformar, zoom y desplazamiento en cada lienzo.
      final encaje = <String>[];
      for (final e in _lienzos.entries) {
        final vp = CanvasViewport(size: e.value, viewBox: box);
        final papel = vp.paperRect;
        final dentro =
            papel.left >= -0.01 &&
            papel.top >= -0.01 &&
            papel.right <= e.value.width + 0.01 &&
            papel.bottom <= e.value.height + 0.01;
        final proporcion =
            (papel.width / papel.height - box.width / box.height).abs() < 1e-6;
        // Zoom máximo sobre la región más pequeña: el toque cae donde debe.
        final p = (sondas.last['puntos'] as List).first as List<dynamic>;
        final punto = Offset((p[0] as num) + 0.5, (p[1] as num) + 0.5);
        final local = vp.toLocal(punto);
        final cerca = vp.transformed(
          focalLocal: local,
          previousFocalLocal: local,
          newZoom: CanvasViewport.maxZoom,
        );
        final ida = cerca.toScene(cerca.toLocal(punto));
        final movido = cerca.transformed(
          focalLocal: local + const Offset(30, -20),
          previousFocalLocal: local,
          newZoom: CanvasViewport.maxZoom,
        );
        final ok =
            dentro &&
            proporcion &&
            (ida - punto).distance < 0.01 &&
            template.regionAt(cerca.toScene(cerca.toLocal(punto))) ==
                sondas.last['id'] &&
            movido.pan.dx <= 0 &&
            movido.pan.dy <= 0 &&
            (cerca.withSize(e.value.flipped).zoom - cerca.zoom).abs() < 1e-9;
        if (!ok) encaje.add(e.key);
      }
      anota('zoom_y_orientacion', encaje.isEmpty, encaje.join(' '));

      // 10. Independencia: la unidad de relleno es cada zona de papel
      // conectada. Los detalles pequeños se usan con zoom; nunca se fusionan
      // con otra zona solamente para alcanzar un diámetro o un tope global.
      final minimo = (medidas['diametro_min'] as num).toDouble();
      final brillos = sondas.where((s) => s['brillo'] == true).length;
      final diametrosTactiles = sondas
          .where((s) => s['brillo'] != true && s['detalle_fino'] != true)
          .map((s) => (s['diametro'] as num).toDouble());
      anota(
        'regiones_independientes',
        minimo == diametrosTactiles.reduce(math.min) &&
            medidas['modelo_regiones'] == 'visible-paper-v2' &&
            template.regions.length >= (medidas['zonas_detectadas'] as int) &&
            medidas['regiones_multiparte'] == 0 &&
            sondas.every((s) => s['partes'] == 1) &&
            medidas['nivel'] == _niveles[id[0]],
        '${template.regions.length} zonas; mínimo '
            '${(minimo * 100).toStringAsFixed(1)} %',
      );

      matriz[id] = {
        'pagina': pagina,
        'nivel': medidas['nivel'],
        'aprobada': fallos.isEmpty,
        'pruebas': pruebas,
        'regiones': template.regions.length,
        'regiones_multiparte': medidas['regiones_multiparte'],
        'partes_maximas_en_una_region': sondas
            .map((s) => s['partes'] as int)
            .reduce(math.max),
        'muestras_cercanas_a_contorno': muestrasBorde,
        'discrepancias_subpixel_contorno': bordesFallidos.length,
        'fidelidad_tinta': medidas['fidelidad_tinta'],
        'brillos_exentos': brillos,
        'diametro_min_dp_en_360dp': double.parse(
          (minimo *
                  (box.shortestSide /
                      box.longestSide *
                      (box.width >= box.height
                          ? 1
                          : box.longestSide / box.shortestSide)) *
                  360)
              .toStringAsFixed(1),
        ),
        'orientacion': medidas['orientacion'],
        'kb': archivo.lengthSync() ~/ 1024,
        'host_carga_ms': cargaMs,
        'host_pintado_ms': pintaMs,
        'host_seleccion_todas_ms': seleccionMs,
        'rehacer': pruebas['rehacer'],
        'rendimiento_android': 'pendiente de dispositivo',
        'tacto_real': 'pendiente de dispositivo',
      };
      expect(fallos, isEmpty, reason: id);
    });
  }

  test(
    'A10 reproduce y corrige el relleno de componentes desconectados',
    () async {
      final anterior = PageTemplate.fromJson(
        jsonDecode(
          File('assets/chapters/bosque-nuboso/pages/a10-helechos-v1.json')
              .readAsStringSync(),
        ) as Map<String, dynamic>,
      );
      final medidas = jsonDecode(
        File('tool/laminas/validacion/A10.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final corregida = PageTemplate.fromJson(
        jsonDecode(File(medidas['plantilla'] as String).readAsStringSync())
            as Map<String, dynamic>,
      );
      const puntoA = Offset(359.5, 169.5);
      const puntoB = Offset(47.5, 80.5);

      expect(anterior.regionAt(puntoA), 'r002');
      expect(anterior.regionAt(puntoB), 'r002');
      expect(corregida.regionAt(puntoA), isNot(corregida.regionAt(puntoB)));

      final viejo = EditorController(template: anterior)..color = 0xE53935;
      expect(viejo.fillAt(puntoA), true);
      final nuevo = EditorController(template: corregida)..color = 0xE53935;
      expect(nuevo.fillAt(puntoA), true);

      Future<ByteData> pixels(
        PageTemplate template,
        DrawingDocument document,
      ) async {
        final image = await DrawingRenderer.toImage(
          template,
          document,
          maxSide: template.viewBox.longestSide.round(),
        );
        final data = (await image.toByteData())!;
        image.dispose();
        return data;
      }

      final width = DrawingRenderer.pixelSize(
        corregida,
        corregida.viewBox.longestSide.round(),
      ).width;
      final antes = await pixels(anterior, viejo.document);
      final despues = await pixels(corregida, nuevo.document);
      expect(_parecido(_rgbAt(antes, width, 359, 169), 0xE53935), true);
      expect(_parecido(_rgbAt(antes, width, 47, 80), 0xE53935), true);
      expect(_parecido(_rgbAt(despues, width, 359, 169), 0xE53935), true);
      expect(_parecido(_rgbAt(despues, width, 47, 80), 0xFFFFFF), true);

      nuevo.color = 0x1E88E5;
      expect(nuevo.fillAt(puntoB), true);
      final separados = await pixels(corregida, nuevo.document);
      expect(_parecido(_rgbAt(separados, width, 359, 169), 0xE53935), true);
      expect(_parecido(_rgbAt(separados, width, 47, 80), 0x1E88E5), true);
      expect(nuevo.undo(), true);
      expect(nuevo.redo(), true);
    },
  );

  test('A10 separa las hojas contiguas reproducidas en Android', () async {
    final anterior = PageTemplate.fromJson(
      jsonDecode(
        File('assets/chapters/bosque-nuboso/pages/a10-helechos-v3.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>,
    );
    final medidas = jsonDecode(
      File('tool/laminas/validacion/A10.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final corregida = PageTemplate.fromJson(
      jsonDecode(File(medidas['plantilla'] as String).readAsStringSync())
          as Map<String, dynamic>,
    );
    const hojaTocada = Offset(365, 626);
    const hojaVecina = Offset(397, 626);

    expect(anterior.regionAt(hojaTocada), 'r090');
    expect(anterior.regionAt(hojaVecina), 'r090');
    expect(corregida.revision, 4);
    expect(corregida.regionAt(hojaTocada), 'r290');
    expect(corregida.regionAt(hojaVecina), 'r884');

    final controller = EditorController(template: corregida);
    controller.color = 0xE53935;
    expect(controller.fillAt(hojaTocada), true);
    expect(controller.document.fills.keys, contains('r290'));
    expect(controller.document.fills.keys, isNot(contains('r884')));
    controller.color = 0xFB8C00;
    expect(controller.fillAt(hojaVecina), true);
    expect(controller.document.fills['r290'], 0xE53935);
    expect(controller.document.fills['r884'], 0xFB8C00);
    expect(controller.undo(), true);
    expect(controller.redo(), true);
  });

  test('la caché raster conserva visualmente A10 y A13', () async {
    final repository = diskCatalog();
    final catalog = await repository.load();
    final chapter = catalog.chapterById('bosque-nuboso')!;

    for (final pageId in ['a10-helechos', 'a13-arbol-gigante']) {
      final page = chapter.pageById(pageId)!;
      final template = await repository.loadTemplate(page);
      var document = DrawingDocument.empty;
      for (var i = 0; i < template.regions.length; i += 9) {
        document = document.withFill(template.regions[i].id, _color(i));
      }
      final side = template.viewBox.longestSide.round();
      final vector = await DrawingRenderer.toImage(
        template,
        document,
        maxSide: side,
      );
      final background = await DrawingRenderer.rasterBackground(
        template,
        document,
      );
      final ink = await DrawingRenderer.rasterInk(template);
      final size = DrawingRenderer.pixelSize(template, side);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..scale(
          size.width / template.viewBox.width,
          size.height / template.viewBox.height,
        )
        ..translate(-template.viewBox.left, -template.viewBox.top);
      DrawingRenderer.paint(
        canvas,
        template,
        document,
        backgroundImage: background,
        inkImage: ink,
      );
      final picture = recorder.endRecording();
      final raster = await picture.toImage(size.width, size.height);
      final vectorBytes = (await vector.toByteData())!;
      final rasterBytes = (await raster.toByteData())!;
      var totalDifference = 0;
      var visiblyDifferent = 0;
      for (var i = 0; i < vectorBytes.lengthInBytes; i += 4) {
        var pixelDifference = 0;
        for (var channel = 0; channel < 3; channel++) {
          pixelDifference +=
              (vectorBytes.getUint8(i + channel) -
                      rasterBytes.getUint8(i + channel))
                  .abs();
        }
        totalDifference += pixelDifference;
        if (pixelDifference > 30) visiblyDifferent++;
      }
      final pixels = size.width * size.height;
      expect(totalDifference / (pixels * 3), lessThan(2), reason: pageId);
      expect(visiblyDifferent / pixels, lessThan(0.02), reason: pageId);
      vector.dispose();
      background.dispose();
      ink.dispose();
      raster.dispose();
      picture.dispose();
    }
  });

  test('el catálogo publica solo láminas aprobadas, con miniatura', () async {
    final aprobacion = File('tool/laminas/aprobacion.json');
    final repo = diskCatalog();
    final catalog = await repo.load();
    final capitulo = catalog.chapterById('bosque-nuboso')!;
    final todas = capitulo.pages.length + capitulo.plannedPages.length;
    expect(todas, 60);
    expect(
      {
        ...capitulo.pages.map((p) => p.id),
        ...capitulo.plannedPages.map((p) => p.id),
      }.length,
      60,
      reason: 'identificadores únicos',
    );
    // Todas las revisiones publicadas pueden abrir obras guardadas.
    for (final page in capitulo.pages) {
      final current = await repo.loadTemplate(page);
      final anteriores = [for (var rev = 1; rev < current.revision; rev++) rev];
      expect(
        page.previousTemplateAssets.keys,
        unorderedEquals(anteriores),
        reason: page.id,
      );
      for (final rev in anteriores) {
        expect((await repo.loadTemplate(page, revision: rev)).revision, rev);
      }
    }
    if (!aprobacion.existsSync()) return;
    final matrizGuardada =
        jsonDecode(aprobacion.readAsStringSync()) as Map<String, dynamic>;
    for (final page in capitulo.pages) {
      expect(matrizGuardada[page.artId]?['aprobada'], true, reason: page.id);
      expect(File(page.thumbnailAsset!).existsSync(), true, reason: page.id);
      expect(File(page.templateAsset).existsSync(), true, reason: page.id);
      for (final lang in kLanguages) {
        expect(page.funFact!.values[lang], isNotEmpty);
        expect(page.description!.values[lang], isNotEmpty);
      }
    }
    // Quince temas por nivel, en el mismo orden.
    for (final nivel in _niveles.values) {
      expect(
        [...capitulo.pages, ...capitulo.plannedPages.map((p) => p)]
            .where(
              (p) => p is CatalogPage
                  ? p.level.id == nivel
                  : (p as PlannedPage).level.id == nivel,
            )
            .length,
        15,
        reason: nivel,
      );
    }
  });
}

bool mapEquals(Map<String, int> a, Map<String, int> b) =>
    a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
