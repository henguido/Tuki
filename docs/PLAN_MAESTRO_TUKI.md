# TUKI — Little Adventures | Plan maestro vivo
Actualizado: 2026-12-17 (Costa Rica) · Responsable de producto: Ema
Repositorio: henguido/Tuki · Rama de trabajo: qa/adultos-adaptable-20261217

[Ajustes y exportación](ADULTOS_QA.md) · [Firma de pruebas](FIRMA_QA_ANDROID.md) · [Seguimiento de Inicio y navegación](INICIO_ADAPTABLE_QA.md) · [Base del editor V2](EDITOR_REDESIGN_QA.md)

## 0. Objetivo y reglas
Crear una experiencia infantil bilingüe ES/EN para explorar, colorear y aprender sobre naturaleza costarricense, dirigida a familias locales e internacionales (incluido EE. UU.). Flutter Android/iOS, primero offline, sin cuentas obligatorias ni recopilación innecesaria. El niño elige y colorea; el adulto gestiona preferencias, exportación, enlaces y futuras compras. No copiar interfaces ni activos ajenos; TUKI tendrá identidad propia.

Este archivo es la fuente de seguimiento vivo: cada tarea conserva su ID, prioridad P0/P1/P2, estado, criterio de aceptación y evidencia. Marcar completado solo con prueba registrada; diferenciar validación automática, emulador y dispositivo físico. Antes de cada jornada leer el plan y último commit; después actualizar avance, bloqueos y próximo ID. Trabajar en ramas de QA, sin merge a main ni publicación automática. No regenerar plantillas publicadas sin revision/previousTemplates, borrar dibujos, cambiar identificadores de producción, exponer claves ni incorporar compras/ads/telemetría sin autorización. No generar APK por cada cambio pequeño: agrupar cambios comprobados y generar una única candidata por ciclo. Conservar última QA válida.

## 1. Punto de partida verificado
- QA Editor V2: rama y código c095b9caf32ac499ee1a108cfc562b86a83919cb. APK compilada desde 8db25fcb239728f0a1f6ff8daac7252676b64e24 (formato aplicado en CI). [Informe](EDITOR_REDESIGN_QA.md), [CI](https://github.com/henguido/Tuki/actions/runs/50134234420). 237 pruebas pasan, 2 omitidas, análisis limpio; 16 casos nuevos responsive. Firma APK verificada, instalación y lanzamiento en Android 17 AOSP x86_64. NO equivale a aceptación física.
- APK TUKI-QA-Editor-V2.apk: [artefacto temporal](https://github.com/henguido/Tuki/actions/runs/50134234420/artifacts/17154063623), 71,643,087 bytes, SHA256 7398fadbaff227f22ccfc7547f35378169647146fcda5ef5f5e0f090ada324b9. Caducidad prevista 31/12/2026. ID separado .qa.editorv2, firma temporal no conservada: no permite actualización sobre esta instalación con otra clave, ni migra dibujos de otras apps. NO desinstalar para probar una actualización.
- Catálogo actual: manifiesto assets/chapters/bosque-nuboso/chapter.json contiene 60 láminas, 60 registros funFact, 0 funFactAudio; cuatro niveles, 15 por nivel. Confirmar aprobación visual, educativa y de derechos de cada recurso. Referencias de README/ACEPTACION/RECURSOS a 3 o 15 láminas son históricas; no representan el catálogo actual.
- Existen editor (relleno, pincel, borrador, deshacer/rehacer, zoom, persistencia, pantalla completa), Inicio, edad opcional, portada con audio, filtro de láminas, galería, exportación PNG, preferencias ES/EN, control adulto para exportación, privacidad y aventuras. No compras reales, anuncios, cuentas ni analítica en QA según PRIVACIDAD.md; reevaluar artefacto final.
- No acceso al entorno local/USB en esta sesión; se inspecciona código mediante GitHub. Archivos originales de mockups y referencias visuales no disponibles. No hay aprobación de las capturas actuales en tablet física.

## 2. Roadmap y criterios
| ID | Prioridad | Tarea | Estado | Criterio de cierre / evidencia |
|---|---|---|---|---|
| QA-01 | P0 | Editor V2 responsive | Hecho (automático/emulador) | CI 50134234420 y 16 escenarios; no declarar aprobación humana |
| QA-02 | P0 | Instalar y probar QA V2 Samsung celular y tablet | Pendiente físico | Checklist sección 3, capturas portrait/landscape e informe por dispositivo |
| QA-03 | P0 | Firma QA estable, paquete único para futuras actualizaciones | Ensayo de actualización correcto en API 33 y 37. Pendiente clave del propietario y prueba de actualización real | Generar clave bajo control de dueño; custodiar respaldo y secreto fuera de Git; configurar CI, comprobar firma y actualizar vN sobre vN-1 manteniendo datos. La V2 temporal no es actualizable |
| QA-04 | P0 | Compatibilidad y recuperación de instalación | Automatización aprobada en API 33 y 37 con variante de ensayo. Pendiente Samsung | API 24+ según configuración QA, ARM64/ARM32/x86_64, zipalign y firma; probar al menos Android 13/17 y Samsung; diagnóstico de fallos sin borrar datos |
| UX-01 | P1 | Auditoría integral de código y recorrido | Iniciada | Sección 4: auditoría inicial por pantalla; completar capturas y prueba humana, severidad e hipótesis separadas |
| UX-02 | P1 | Sistema visual infantil | En curso. Medidas compartidas de navegación, listas y tarjetas | Tokens semánticos, componentes reutilizables, texto 200%, contrastes y tamaños táctiles; conservar Fredoka/marca hasta revisión |
| UX-03 | P1 | Inicio y navegación adaptables | Implementado en QA, pendiente revisión en dispositivos | Retomar dibujo visible primero si existe, explorar accesible, 2 destinos estables; aprovechar ancho tablet sin estirar tarjetas; sin desbordes ni pérdida de estado al girar; ES/EN |
| UX-04 | P1 | Portada de capítulo y selección de láminas | Implementado en QA, pendiente revisión en dispositivos | Cabecera no tapa ilustración, audio controlable, filtros descubribles, cuadrícula adaptable y virtualizada para 60, estados vacío y error, recordar selección |
| UX-05 | P1 | Galería y ajustes para adultos | Galería, ajustes, control de adultos y exportación en QA. 45 pruebas nuevas y 20 capturas. Pendiente revisión en dispositivos | Reabrir dibujo, miniaturas fluidas, manejo de obras incompatibles sin pérdida; acciones sensibles con control adulto; textos accesibles |
| ED-01 | P1 | Refinamiento táctil del editor V2 | Pendiente QA-02 | Dedo/lápiz, zoom, pan, gestos no accidentales, paleta accesible en todas orientaciones; volver/guardar confiables |
| ED-02 | P2 | Herramientas creativas | Propuesto | Prototipar texturas, patrones/degradados opcionales por edad; cada nueva operación compatible con renderer, undo/redo, exportación y datos previos; medir antes de añadir |
| CT-01 | P1 | Revisar 60 ilustraciones y curiosidades ES/EN | Pendiente | Matriz por ID, nivel, revisión, precisión de hechos, calidad táctil y licencia; preservar revisiones previas |
| CT-02 | P1 | Narraciones y paisaje sonoro | Pendiente | 120 pistas potenciales (60 × 2) con autoría/licencia y QA, sin autoplay obligatorio; control de volumen/interrupciones, offline y tamaño |
| CT-03 | P2 | Mapa de aventuras / exploración educativa | Propuesto | Mapa original navegable, acceso alternativo lista/lector, vinculado a especies y láminas; no bloquear coloreado |
| CT-04 | P2 | Pasaporte/colección y recompensas saludables | Propuesto | Progreso local voluntario, sin rachas obligatorias, presión ni economía manipuladora; criterio explícito de completado y corrección con deshacer |
| ART-01 | P1 | Mascota, logo, icono y guía gráfica original | Pendiente | Aprobar propuesta original y licencias de portada/icono/arte; iconos adaptables Android/iOS; movimiento reducido; recuperar referencias del usuario |
| ART-02 | P2 | Animaciones y celebraciones | Propuesto | Microinteracciones discretas, sin afectar lienzo, sonido ni frame time; opción reducir movimiento |
| TECH-01 | P0 | Seguridad de datos y migraciones | Continuo | Pruebas de cerrar/reabrir, errores de disco, actualización firmada, dibujos antiguos, versión de documento; prohibido reset destructivo |
| TECH-02 | P1 | Rendimiento y tamaño | Pendiente | Medir arranque, memoria, FPS/latencia táctil y APK en equipos reales; comparar antes/después; evitar thumbnails eager; medir compresión de recursos sin perder calidad |
| TECH-03 | P1 | iOS | Pendiente | Compilar simulador y dispositivo iOS/iPadOS con Mac/Xcode, verificar audio, orientaciones, persistencia, exportación, VoiceOver, firma |
| TECH-04 | P1 | CI, reproducibilidad y almacenamiento | Continuo | Formato/análisis/tests/artefacto firmado con SHA; controlar tamaño, expiración y cuota; limpieza solo de artefactos obsoletos con autorización |
| PRIV-01 | P0 publicación | Privacidad infantil y derechos | Pendiente | Revisar políticas vigentes de tiendas/COPPA y legislación aplicable con fuentes oficiales antes de publicar; inventario SDK/permisos/datos, política visible, aprobación de recursos; no afirmar cumplimiento por auditoría de código |
| BIZ-01 | P2 | Modelo comercial | Decisión pendiente | Comparar capítulo gratuito + packs pagados sin anuncios vs propuesta gratis con anuncios/pro sin anuncios; priorizar experiencia sin publicidad durante coloreado; nada se activa sin decisión y revisión |
| BIZ-02 | P2 | Compras y restauración | Bloqueado por BIZ-01/PRIV-01 | Control adulto, sandbox de tiendas, precios claros, restauración y gestión sin exponer al niño |
| REL-01 | P0 publicación | Preparar distribución | Pendiente | ID definitivo, firma de producción/Play App Signing, AAB, App Store, ficha ES/EN, privacidad, clasificación, screenshots y testing cerrado; no publicación sin visto bueno |
| REL-02 | P1 | Prueba con familias y feedback | Pendiente | Sesiones consentidas por adultos, sin datos personales de niños; observar onboarding, retomar, pintar, guardar; registrar fricción y mejorar |

## 3. Checklist física de la APK V2
Registrar modelo, versión Android, versión APK, instalación limpia vs actualización, captura y PASS/FAIL/NO PROBADO. Dispositivos disponibles del propietario: Samsung Galaxy A32 y tablet Samsung SM-X620 (confirmar versión instalada). No borrar dibujos existentes.
- [ ] Descargar APK, comprobar extensión y tamaño; instalar desde fuente autorizada y abrir.
- [ ] Abrir primera vez en modo avión; omitir edad, elegir edad, cambiar ES/EN.
- [ ] Entrar a una lámina fácil y una avanzada; elegir todos los colores, ampliar y desplazar paleta.
- [ ] Rellenar regiones vecinas, pincel, borrador, tamaños, deshacer/rehacer.
- [ ] Repetir vertical y horizontal; en pantalla completa mostrar/ocultar panel, girar y conservar selección/zoom/obra.
- [ ] Probar gestos simultáneos, regresar sin pérdida, cerrar/reabrir, editar de nuevo.
- [ ] Galería, retomar desde Inicio, exportar PNG, cancelar exportación, control adulto.
- [ ] Audio ES/EN, pausa, segundo plano, reiniciar; no superposición inesperada de audio.
- [ ] Texto sistema al 200%, TalkBack y objetivos táctiles; verificar que todo control se alcance.
- [ ] Captura de Inicio, portada, lista, galería, editor normal/pantalla completa en ambas orientaciones.
- [ ] Registrar bloqueos (cualquier pérdida de obra o instalación fallida = P0); no considerar emulador prueba de tacto.

## 4. Auditoría UX inicial anterior a la rama de Inicio
Skills: UX/UI Auditor, Design System & Accessibility, Mobile & PWA Design Expert. Contexto: uso infantil recurrente, móvil y tablet, offline; tareas principales elegir lámina, colorear, retomar. Fortaleza: navegación Inicio/Mis dibujos, edad opcional, filtros no restrictivos, guardado por revisión, semántica, componentes compartidos, tarjeta y CTA, lista de láminas perezosa. Mantener estas propiedades.
| Hallazgo | Evidencia (ruta/clase) | Severidad / esfuerzo | Impacto / cambio / aceptación |
|---|---|---|---|
| UX-A01 | home_shell.dart: _ChaptersView maxWidth 560 y columna; _ContinueCard después de todos capítulos | Alta / media | En tablet se desaprovecha ancho; al añadir capítulos retomar queda abajo. Priorizar obra existente y grid adaptable; probar ambas acciones visibles/alcanzables en 320, 390, 800, 1280 dp |
| UX-A02 | cover_screen.dart: header sobre imagen, reserva fija 62 dp, decisión solo por orientación, panel 42% limitado y FittedBox en etiquetas de audio | Alta / media | Puede tapar arte y reducir texto; separar header del arte, layout por espacio útil, botones que envuelvan texto; verificar ES/EN al 200% |
| UX-A03 | pages_screen.dart: maxWidth 640, SliverList de una columna, filtros horizontalmente desplazables | Media / media | 60 elementos requieren mucho scroll, opciones fuera de vista; grilla perezosa adaptativa y filtros alcanzables; preservar recomendación y estado al volver, ninguna lámina oculta |
| UX-A04 | gallery_view.dart: Wrap crea todas las tarjetas, cada preview 220 dp; lookup de catálogo con !; home_shell.dart también asume entradas válidas | Media (potencial alta si catálogo inconsistente) / media | Riesgo de rendimiento y fallo con contenido faltante; usar lista/grid perezosa y fallback que preserve datos; probar 60 dibujos y obra con capítulo/plantilla no disponible |
| UX-A05 | app/widgets.dart: TukiTitleBadge y TukiBackHeader limitan títulos a 2 líneas; theme.dart tokens sin escala de tamaños común | Media / baja-media | Texto largo o ampliado puede truncarse, estilos dispersos; documentar tokens y adaptar componentes sin romper API; comprobar tamaño/touch/foco/contraste |
| UX-A06 | adults_screen.dart: ajustes directos, control adulto explícito en enlaces/exportación/aventuras; age_setup.dart opcional y sin datos identificativos | Validación / baja | Conservar acceso fácil a idioma/sonido, auditar que acciones sensibles no se alcanzan por otras rutas; no imponer gate a todo sin necesidad |
| UX-A07 | QA Editor V2: pantalla responsive probada automáticamente, no capturas físicas | Alta / pendiente prueba | Recorrido de sección 3; ajustar solo si se reproduce problema y conservar motor/guardado |

Las severidades son juicio de producto basado en código, no métricas de abandono. Falta auditoría visual y evaluación con familia. No declarar cumplimiento de accesibilidad integral.

## 5. Reglas de diseño y matriz QA
- Móvil estrecho: una columna y acción primaria clara; tablet amplia: composición en dos zonas y navegación estable (no una interfaz de teléfono simplemente agrandada). Breakpoints por ancho disponible y texto, no modelo ni orientación exclusivamente.
- Priorizar 48 dp o más en controles activos, texto escalable 200%, nombres accesibles/selected/enabled, foco, orden semántico, contraste, no depender solo del color; soportar reducir movimiento; comprobar lectores reales.
- Mantener paleta TukiColors(aqua, ink, turquoise, orange, surface), Fredoka; documentar variantes/tokens de espaciado/radios/elevación/estados antes de introducir adornos. Cambios visuales sujetos a aprobación del propietario.
- Pruebas mínimas: 320×568, 568×320, 390×844, 844×390, 430×932, 932×430, 800×1280, 1280×800 dp; texto 100/200%; español/inglés; orientación/safe areas; estado vacío/con datos/error; regresar/rotar/reiniciar.
- Gate para compartir APK: formato, analyze cero problemas, suite sin regresiones, firma y alineación verificadas, instalación y arranque en emulador, checksum, versión, ruta, instrucciones y limitaciones. Gate producción adicional: pruebas físicas Android/iOS, licencias, seguridad infantil y autorización expresa.

## 6. Secuencia de trabajo
1. QA-02 en paralelo con UX-01/02: Ema prueba V2 en tablet/celular; obtener capturas. No bloquear auditoría de pantallas por falta de dispositivo.
2. UX-03. Revisar en equipos reales la visibilidad de Explorar y Continuar mi dibujo, los dos destinos y el regreso tras girar.
3. UX-04/05. Comprobar en equipos reales la portada, los filtros y el desplazamiento. Revisar el nuevo flujo de ajustes, exportación y control adulto con teclado real, texto al 200 % y lector de pantalla.
4. QA-03. En el equipo del propietario, preparar y respaldar una sola identidad de QA estable. Generar una candidata universal. Conservar V2 si contiene dibujos. Comprobar la actualización entre dos versiones de la variante estable y registrar si se mantienen los datos.
5. Generar siguiente candidata al cerrar bloque UX, validar físicamente y registrar resultados. Continuar contenido/arte y no activar funcionalidades comerciales hasta resolver decisiones.

## 7. Registro de decisiones y bloqueos
- 17 de diciembre de 2026. UX-05 implementada en la rama derivada de 06bb76a9. [CI de Flutter](https://github.com/henguido/Tuki/actions/runs/50164453039) con análisis limpio, 367 pruebas aprobadas y 2 omitidas por falta de originales de arte en Git. Se revisaron 20 capturas simuladas. Pendiente aceptación en equipos reales.
- 17 de diciembre de 2026. [QA-03 y TECH-01](https://github.com/henguido/Tuki/actions/runs/50166687998). Validación correcta con el paquete aislado .qa.probe en Pixel 7 con Android 17 y Pixel C con Android 13. La actualización 1 a 2 mantuvo obra y preferencias. Se compiló .qa.stable sin firma y se comprobaron las tres arquitecturas. No se distribuyó una nueva APK ni se generó una clave permanente.
- 2026-12-17. UX-03/04 y parte de UX-05 en rama derivada de 68acef6. Cualquier cambio debe cubrir celular vertical y horizontal, y tablet vertical y horizontal. La aceptación física se registra aparte.
- Corrección de UX-A04. DrawingsBuilder ya filtraba los identificadores ajenos al catálogo. El fallo de lectura global sí podía aparentar una galería vacía. Se añadió una acción para reintentar la consulta sin descartar la última lista válida.
- QA-03 permanece abierto. La firma temporal del editor no se puede recuperar desde el APK. Conservar las instalaciones existentes hasta disponer de una vía verificada para las obras del usuario.
- 2026-12-17: preservar main; mantener plan en rama QA, sin modificar ni publicar producción.
- 2026-12-17: editor V2 aprobado en automatización/emulador; pendiente aceptación física.
- 2026-12-17: auditoría de Inicio, portada, catálogo, galería, ajustes, onboarding y componentes por código; criterios UX-A01..07 arriba.
- Bloqueo: entorno de ejecución local no disponible, no USB ni pantallas físicas verificadas; GitHub disponible.
- Bloqueo: mockups_el_bosque_nuboso_v2.pdf; Cute Toucan Clipart Bundle _ Tropical Bird Nursery Art (digital Download) - Etsy Israel.jpg; Descubrimientos en el bosque nuboso.png; Pantallas de coloreado del bosque nuboso.png; Explora y colorea el bosque nuboso.png no disponibles. Solicitar reenvío; además acreditar licencias si se usan.
- Decisiones de Ema futuras: firma estable, arte final, monetización, precio, publicación y público/rangos definitivos. Sin activar anuncios/compras ni publicar automáticamente.
