# Inicio y navegación en celulares y tablets

17 de diciembre de 2026 · Rama `qa/inicio-adaptable-20261217`, derivada de `qa/editor-responsive-v2-20261217`.

## Recorridos

- La primera visita al bosque mantiene el camino **Explorar → Colorear → elegir una lámina**. Una familia que ya dibujó puede volver a la obra más reciente desde Inicio con un toque.
- Inicio conserva Capítulos y Mis dibujos al girar. Los destinos se sitúan abajo en un celular vertical y junto a la marca en pantallas amplias o apaisadas. El icono de ajustes lleva al área adulta.
- Con suficiente espacio horizontal, la ilustración ocupa el lado izquierdo y las acciones quedan a la derecha. Una tablet horizontal con espacio suficiente muestra hasta tres accesos directos según el nivel sugerido. Se consulta el derecho de acceso antes de abrir contenido. La portada sigue disponible para escuchar la introducción.
- La portada coloca el título fuera de la ilustración. Colorear precede a las opciones de narración y ambiente. Si el espacio o la escala del texto lo requieren, los botones de audio se apilan y la pantalla se desplaza.
- En la selección, los filtros se distribuyen en líneas. En una pantalla baja o con texto grande en un celular, forman una fila desplazable para dejar espacio a las láminas. **Todas** permite consultar el catálogo completo.
- La galería y el catálogo usan filas de altura variable, construidas a medida que se necesitan. Si falla la consulta en Inicio o Mis dibujos, se conserva la última lista válida y se ofrece **Reintentar**. Las obras que ya no corresponden al catálogo siguen filtradas sin modificar sus archivos.

## Decisiones de diseño

| Componente | Comportamiento y revisión |
|---|---|
| Navegación | Dos destinos con rótulos traducidos y un alto mínimo de 52 dp. Se comunica la selección al lector de pantalla. Con espacio reducido se prioriza el nombre sobre el icono. |
| Marca y ajustes | La marca incluye el nombre completo como etiqueta accesible. El engranaje abre ajustes y mantiene un objetivo de 52 dp. |
| Acciones | Se conserva el botón principal de TUKI. Los estados de pausa, audio deshabilitado y pista no disponible tienen icono y etiqueta. El usuario puede colorear sin reproducir audio. |
| Distribución | El límite de lectura es de 1160 dp. La vista dividida requiere al menos 520 dp útiles y una ventana apaisada. Las sugerencias requieren al menos 900 dp de ancho y 520 dp de alto en la tarjeta. |
| Catálogo y galería | La separación de las fichas es de 14 dp. Al aumentar el texto también crece el ancho mínimo de columna. Se evita imponer una altura fija a los títulos. |
| Accesibilidad | Se usan los estilos de texto y colores existentes. Las acciones de los botones redondos, rangos de edad, idiomas, filtros y audio también se exponen a los servicios de accesibilidad. |

En un celular horizontal de 568 × 320 se puede entrar directamente a colorear. El contenido de audio se alcanza desplazando la portada y los filtros se recorren lateralmente. En la tablet de 800 × 1280 se ven dos columnas de láminas. Al girarla a 1280 × 800 se ven tres. Estas observaciones corresponden a las capturas de prueba con texto al 100 %.

## Criterios y evidencia

| Caso | Comprobación |
|---|---|
| Celulares | 320 × 568, 390 × 844 y 430 × 932 dp, y sus giros |
| Tablets | 800 × 1280 y 1200 × 1920 dp, y sus giros |
| Lectura | Español e inglés, texto al 100 % y al 200 %. Se conserva el tamaño de la marca y su nombre accesible |
| Navegación | Abrir, retomar, cambiar de pestaña, rotar y volver sin crear una obra al visitar el editor |
| Catálogo real | Filtros, nivel avanzado, disposición de varias columnas, retorno, gesto de desplazamiento y carga por filas |
| Fallos | Lectura inicial fallida, fallo tras una lectura válida y recuperación. Ninguna escritura por reintentar |
| Área segura | Botón Colorear en 320 × 568 con franjas simuladas de 24 dp arriba y abajo |

El primer cambio a filtros multilínea impidió la localización de la primera lámina en el escenario A10 de 320 × 568 con texto al 200 %. Se ajustó la presentación de los filtros y se conservó intacta la prueba A10.

## Comprobaciones del 17 de diciembre

La [ejecución de GitHub Actions](https://github.com/henguido/Tuki/actions/runs/50157770640) corresponde a `5ec6669f`. Después se aplicó al repositorio el formato que empleó el trabajo de análisis. Se cotejaron los siete archivos reformateados con los identificadores de contenido de ese trabajo.

- Flutter analyze terminó sin incidencias.
- El [conjunto de pruebas completo](https://github.com/henguido/Tuki/actions/runs/50157770640/job/154672178034) terminó con **322 pruebas aprobadas, cero fallos y dos omitidas**. Se omitieron la comparación por SHA-256 y la comprobación de credenciales de procedencia de las ilustraciones originales, que se guardan fuera del repositorio. Los 85 casos nuevos y A10 ya están incluidos en ese total.
- Pasaron 85 casos de Inicio, galería, portada y selección de láminas. Ochenta corresponden a dos recorridos por diez tamaños, dos escalas y dos idiomas. Los otros cinco cubren los accesos rápidos, las áreas seguras, la navegación del editor, los fallos de lectura y las 60 obras.
- Pasaron las cinco pruebas originales de A10. Esas pruebas también forman parte del conjunto completo.
- Se revisaron [20 capturas de QA](https://github.com/henguido/Tuki/actions/runs/50157770640/artifacts/17163064395) en cuatro tamaños con datos simulados. El enlace de GitHub es temporal. Las instrucciones de reproducción siguen disponibles en este archivo.

## Cómo repetir las comprobaciones con Flutter 3.47.4

```sh
flutter pub get
flutter gen-l10n
flutter analyze
flutter test test/home_adaptive_test.dart --reporter expanded
flutter test test/app_flow_test.dart --plain-name 'A10:' --reporter expanded
flutter test --reporter expanded
flutter test test/support/home_preview.dart --reporter expanded
```

Las capturas se generan en `build/home-review/` con el arte del capítulo y datos de prueba. En cada tamaño se generan Inicio, Inicio con dibujo reciente, portada, catálogo y Mis dibujos. Las miniaturas de la galería de prueba corresponden a documentos de ejemplo sin rellenos. El flujo de GitHub Actions genera las imágenes y verifica cantidad, dimensiones registradas y contenido de color.

## Aceptación en dispositivos físicos

- [ ] Verificar las cuatro combinaciones de tipo de dispositivo y orientación con las áreas seguras y el tamaño de fuente reales.
- [ ] Completar el recorrido guiado y entrar también desde una sugerencia en la tablet. Probar rotación y desplazamiento al abrir una lámina.
- [ ] Activar TalkBack y comprobar foco, nombres y activación de ajustes, controles de audio, filtros, pestañas y accesos directos.
- [ ] Abrir una obra, guardar, cerrar, reiniciar y retomar. Verificar el comportamiento de la paleta del editor en pantalla completa.
- [ ] Validar audio real, lápiz compatible y rendimiento al desplazarse. Repetir en iPhone y iPad con VoiceOver.

Esta rama conserva la geometría de las láminas, el motor de dibujo y la base de datos. El paquete temporal Editor V2 permanece independiente. La distribución de una actualización requiere resolver la firma estable de QA y la continuidad de los dibujos.
