# A10 v4 y editor responsive — evidencia 2026-11-21

## Seguridad

- Trabajo realizado sobre `main`, sin crear ramas ni PR.
- TUKI QA se actualizó únicamente con `adb install -r` y firma compatible.
- `tuki.sqlite` conservó exactamente el SHA-256
  `c09f8f9dbdec4815c8c1c22d44bf48a7d1fad94038ff3feb09d2b0167e9593fd`
  antes y después de la instalación.
- La prueba física destructiva de A10 se hizo en el paquete aislado
  `dev.tukiapp.tuki_little_adventures.qa.integration`.

## Causa y corrección de A10

El toque físico `(330, 800)` del Samsung corresponde aproximadamente al punto
de lienzo `(365, 626)`. En A10 v3, ese punto y la hoja vecina `(397, 626)`
seleccionaban ambos `r090`: pequeños pasos de papel junto al nervio central
comunicaban hojas separadas por contornos visibles.

A10 v4 usa un umbral de cierre local para esta lámina. Los mismos puntos pasan
a `r290` y `r884`, respectivamente. La fuente y A10 v3 permanecen intactas.
La prueba automatizada demuestra que v3 reproduce el defecto y v4 permite
rellenar ambas hojas con colores distintos, además de Deshacer y Rehacer.

Evidencia gráfica:

- Antes: `docs/laminas/diagnostico_regiones/A10_r090_seleccion.png`.
- Después: `docs/laminas/diagnostico_regiones/A10_r290_seleccion.png` y
  `docs/laminas/diagnostico_regiones/A10_r884_seleccion.png`.
- Android final: `build/device-backups/2026-11-21-preinstall/ui-a10-v4-final-two-colors.png`.

## Editor responsive

La pantalla completa reserva el lienzo y el panel lateral según las
restricciones reales. En horizontal y en tabletas el panel ocupa entre 220 y
340 dp; al ocultarlo, el lienzo recupera toda la superficie. En teléfono
vertical se conserva el panel inferior. El selector de grosor y los nombres de
color se adaptan a paneles estrechos sin reducir los objetivos de 48 dp.

Pruebas de widget aprobadas sin overflow:

- 320×568 y 568×320.
- 430×932 y 932×430.
- 800×1280 y 1280×800.
- 1200×1920 y 1920×1200.
- Texto al 200 %.
- Editor normal en teléfono horizontal pequeño.
- Panel visible/oculto y conservación del estado.

La captura física horizontal del Samsung está en
`build/device-backups/2026-11-21-preinstall/ui-responsive-phone-horizontal.png`;
la versión con el panel oculto está en
`ui-responsive-phone-horizontal-hidden.png`. Las dimensiones de tableta fueron
validadas mediante pruebas de widget, no en una tableta física.

## Resultados

- `flutter analyze`: limpio.
- Regresión completa: 223/223 pruebas.
- Validación final A10: aprobada.
- Responsive final: 10/10 escenarios aprobados.
- Samsung SM-A325M: dos hojas contiguas con rojo y naranja independientes;
  rotación, panel lateral, ocultar/mostrar panel y salida del modo completo
  aprobados.
