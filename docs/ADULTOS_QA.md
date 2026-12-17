# TUKI · Ajustes y exportación en celulares y tablets

**UX-05 · 17 de diciembre de 2026.** La rama de QA parte de `06bb76a9`. [Plan maestro](PLAN_MAESTRO_TUKI.md) · [Inicio, catálogo y galería](INICIO_ADAPTABLE_QA.md).

## Qué cambió

- **Para adultos** muestra preferencias y controles en una columna al disponer de poco ancho. En pantallas amplias los agrupa en dos columnas si el texto cabe. Volver permanece visible. Edad, idioma y audio siguen disponibles sin pasar por la pregunta.
- **Control de adultos** conserva la misma operación al girar o abrir el teclado. El formulario se puede desplazar y los botones se acomodan al ancho disponible. Exportar, ver Aventuras y abrir la política de privacidad requieren una respuesta correcta. Es una barrera sencilla para niños pequeños, no una comprobación fiable de edad o identidad.
- **Exportar un dibujo** mantiene la selección durante el giro. En pantallas cortas apaisadas separa la lista de las acciones. En tablets con espacio muestra una vista previa de la obra seleccionada. La lista y los controles se desplazan por separado.
- **Guardar PNG y compartir** bloquean un segundo envío mientras se genera la imagen. Si se abandona la pantalla durante la generación, se cancela la apertura del menú. Después de una pausa se vuelve a pedir confirmación antes de la siguiente acción. Cada resultado corresponde al dibujo seleccionado. El mensaje reconoce cuando el sistema no confirma el envío. Se calcula el ancla del menú al compartir en tablet.
- **Aventuras** adapta la portada al espacio disponible y respeta las condiciones del catálogo. La tienda permanece deshabilitada.

## Resultados automáticos

[Validación de Flutter en GitHub](https://github.com/henguido/Tuki/actions/runs/50164453039) sobre [c4d1697f](https://github.com/henguido/Tuki/commit/c4d1697fcbcde5ee8fd48a7d3bc317bf6b3f6ca7).

| Verificación | Resultado |
| --- | --- |
| Formato y traducciones generadas | 10 archivos de Dart, sin diferencias |
| Análisis de Flutter | Sin incidencias |
| Pruebas nuevas | 40 combinaciones de tamaño, idioma y escala, más 5 recorridos específicos |
| Pruebas previas del flujo y niveles | 65 correctas |
| Suite completa | 367 correctas, 2 omitidas por falta de los archivos originales de arte en Git. Las cifras parciales están incluidas en la suite. |
| Revisión visual | [20 PNG de prueba](https://github.com/henguido/Tuki/actions/runs/50164453039/artifacts/17165849930) en un artefacto temporal de 7 días. Se requiere acceso al repositorio. |

Los tamaños lógicos fueron 320 × 568, 390 × 844, 430 × 932, 800 × 1280 y 1200 × 1920, cada uno en ambas orientaciones. Se probaron español e inglés con texto al 100 % y al 200 %. La simulación incluye teclado, respuesta incorrecta, giro, selección, guardar y cancelar. Los casos adicionales cubren cancelación del control de adultos, pausa, resultados de compartir, doble toque, salida durante la generación y galería vacía.

Las imágenes se generaron con Flutter en español con recursos del catálogo y obras de prueba. Muestran ajustes, pregunta, selección, confirmación y Aventuras en cuatro configuraciones. Se simuló la respuesta del sistema para guardar o compartir. Para regenerarlas se usa `flutter test test/support/adults_preview.dart`. Se guardan en `build/adults-review/`.

## Validación en dispositivos pendiente

Probar en el Galaxy A32 y la tablet Samsung SM-X620, en vertical y horizontal. Registrar versión de Android, código de APK y un resultado por equipo. Repetir con TalkBack y letra grande.

1. Cambiar idioma y sonido, girar, cerrar y volver a abrir. Comprobar que la elección permanece.
2. Entrar a Exportar, mostrar el teclado y girar. Responder mal y luego bien. Confirmar que el teclado permite alcanzar Cancelar y Continuar.
3. Elegir una obra y girar. Guardar en Archivos, abrir el PNG y comprobar que conserva trazos, colores y contornos. El original debe seguir editable.
4. Abrir Compartir, cancelar y volver. Comprobar que no se abre de nuevo por sí solo. Probar la siguiente acción protegida.
5. Salir durante la generación de una copia. Verificar que no se abre un diálogo en otra pantalla. Comprobar también la galería sin obras.
6. En iPad comprobar el ancla y el cierre del menú de compartir. Falta validar con UIKit y VoiceOver.

No se probaron un teclado físico, los selectores nativos ni los lectores de pantalla en esta validación automática. Las capturas tampoco acreditan que la APK esté instalada en un Samsung.
