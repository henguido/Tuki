# QA Editor V2 — rediseño responsive
## Alcance y evidencia
Base: main e3831fdd921736992724e506da8e50705fead933; reporte del propietario sobre colores en horizontal y pantalla completa. Auditoría del código existente, no inspección visual de una tablet física. Se aplicaron UX/UI Auditor, Design System & Accessibility y Mobile & PWA Design Expert (Flutter nativo).
## Hallazgos y criterios
| Severidad | Hallazgo | Solución | Aceptación |
|---|---|---|---|
| Alta | Panel lateral con tres herramientas apiladas, tamaño de trazo reservado y paleta desplazada | Herramientas compactas fijas y cuadrícula con desplazamiento independiente | Selección de todos los colores en 568×320, 932×430, tablet y texto al 200% |
| Alta | Panel inmersivo inferior superpuesto al lienzo | Separación geométrica de lienzo y panel; modo sin herramientas ampliable | Rectángulos de lienzo y dock no se intersecan cuando el panel está abierto |
| Alta | Expansión de la paleta se podía perder al cambiar el árbol de widgets | Estado conservado en EditorScreen | Expandir, girar, entrar en pantalla completa, ocultar/mostrar: conserva colores y herramienta |
| Media | Cabecera y acciones estrechaban el lienzo o lo cubrían | Cabecera común, acciones compactas fuera del dibujo, botón siguiente accesible | Lienzo útil y todos los controles al alcance; giro y toque conservan transformación |
| Media | Texto ampliado restringido por tope de escala | Sin tope global; etiquetas compactas accesibles en tamaños estrechos | Pruebas de objetivos táctiles, semántica y escalas 1/2 |
## Sistema visual
Mantiene los tokens TukiColors (aqua, surface, ink, turquoise, divider, error) y Fredoka. Separación 4/6/8 dp; dock con superficie blanca y radio 18; acciones 52 dp y colores 48 dp; selección mediante borde, marca y semántica, con contraste negro/blanco calculado para la muestra. No se modifica la geometría ni la persistencia de las 60 láminas.
## Validación y distribución
La suite incluye 16 pruebas nuevas (8 dimensiones x 2 escalas) y las pruebas existentes de editor, almacenamiento y catálogo. La APK QA se firma con clave temporal y usa un identificador distinto (.qa.editorv2), sin migrar ni eliminar los dibujos de otras instalaciones. No es una actualización de producción. Pendiente de inspección visual y prueba táctil en celular y tablet reales; no se declara conformidad integral con accesibilidad ni aprobación artística.
