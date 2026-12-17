# TUKI · Una APK para celular y tablet

**QA-03 · 17 de diciembre de 2026** · [Plan maestro](PLAN_MAESTRO_TUKI.md) · [Validación automática](https://github.com/henguido/Tuki/actions/runs/50166687998)

## Estado de la entrega

La próxima entrega de pruebas usará **una APK universal** para los equipos compatibles. Falta crear y respaldar la identidad de firma permanente en el equipo del propietario. No hay una nueva descarga para instalar en este paso.

| Variante de dev.tukiapp.tuki_little_adventures | Uso |
| --- | --- |
| `.qa.editorv2` | Versión temporal anterior. Conservar instalada si contiene obras. |
| `.qa.stable` | Futuras pruebas del propietario con el mismo certificado y versiones crecientes. |
| `.qa.probe` | Solo emuladores aislados en CI. Las APK y la clave desechable de este ensayo no se distribuyen. |
| Sin sufijo | Producción. Se conserva su identificador y su configuración de firma. |

La variante estable puede convivir con Editor V2. Las dos tienen almacenamiento independiente. Exportar un PNG guarda una copia visual, pero no transfiere las regiones ni los trazos editables. No desinstalar la versión anterior ni borrar su almacenamiento para solucionar un fallo de instalación. Si contiene obras que se deban trasladar, se necesita una ruta de migración compatible con la versión de origen.

## Primera firma en el equipo del propietario

Usar una copia revisada de la rama `qa/adultos-adaptable-20261217`. Se necesitan Flutter 3.47.4, JDK con `keytool`, Android SDK y Build Tools 35 o superior. El script acepta `ANDROID_HOME` o `ANDROID_SDK_ROOT`. Busca las herramientas en `FLUTTER_ROOT`, `JAVA_HOME` o en el PATH.

En Windows, comprobar primero la ruta del proyecto y las dos rutas del SDK. Si el equipo ya tiene las variables configuradas, conservar los valores vigentes. El siguiente ejemplo supone que el directorio contiene la rama correcta y que no hay cambios locales inesperados.

```powershell
Set-Location F:\Tuki
git branch --show-current
git status --short
$env:FLUTTER_ROOT = 'F:\Desarrollo\SDK\flutter'
$env:ANDROID_HOME = 'F:\Desarrollo\SDK\Android'
.\tool\qa\Build-TukiQa.ps1 -BuildNumber 3 -Initialize
```

1. Usar `-Initialize` solo la primera vez, después de confirmar que no hay una clave QA previa que deba restaurarse. La contraseña se pide dos veces sin mostrarla. Usar una contraseña aleatoria larga y distinta de la de producción. No escribirla en comandos, Git, tickets o chat.
2. El script comprueba el paquete, la versión y las tres arquitecturas. Alinea la APK, firma fuera de Gradle y vuelve a comprobar alineación y huella SHA-256 del certificado. Solo guarda la nueva identidad después de esas verificaciones. Si el directorio de identidad ya existe, se detiene sin sobrescribirlo.
3. **Antes de distribuir**, crear un respaldo cifrado de `$HOME\.tuki-qa\stable` en una ubicación independiente. Conservar la contraseña en un gestor y comprobar que se puede abrir la copia del almacén y obtener la misma huella. La carpeta incluye `.p12`, `.sha256` y `.version`. Guardar también una copia independiente de la huella pública y el último código distribuido.
4. La salida prevista es `build\qa\TUKI-QA-stable-3.apk`. Registrar el SHA-256 del archivo y la huella del certificado por separado. Probar el archivo final en emulador y en ambos equipos físicos.

## Siguientes entregas

```powershell
.\tool\qa\Build-TukiQa.ps1 -BuildNumber 4
```

Elegir un código mayor al último generado y al último distribuido. Una restauración antigua puede traer un contador desactualizado. Si la huella cambia, detener la entrega y recuperar el respaldo correcto.

Guardar en la versión anterior de **la misma variante estable** una obra con relleno y trazo. Cambiar idioma y narración, cerrar e instalar la siguiente versión encima. Confirmar que se conserva la obra, que se puede editar, que la configuración permanece y que existe un solo icono de esa variante.

## Evidencia y límites

[Ejecución 50166687998](https://github.com/henguido/Tuki/actions/runs/50166687998) en [40522fe8](https://github.com/henguido/Tuki/commit/40522fe847e2ae1506c6860c9f150a3ed90189ed). Pasaron los dos trabajos de CI.

| Comprobación | Resultado |
| --- | --- |
| Windows PowerShell 5.1 | Sintaxis y rechazo de parámetros incompatibles correctos. La compilación completa se ejecutó en Linux con PowerShell. |
| Variante estable con lib/main.dart | Código 3, 71,9 MB según Flutter, API mínima 24 y objetivo 36. ARM64, ARM de 32 bits y x86_64 en un archivo. Se comprobó sin firmar y no se distribuyó. |
| Ensayo aislado con versiones 1 y 2 | Firmas v2 y v3 correctas, mismo certificado en ambas APK y alineación ZIP de 16 KB verificada. El script rechazó reutilizar un código anterior. |
| Android 17, API 37, perfil Pixel 7 | Instalación, arranque y actualización sobre la versión anterior correctos. Dibujo y preferencias conservados. |
| Android 13, API 33, perfil Pixel C | Instalación, arranque y actualización sobre la versión anterior correctos. Dibujo y preferencias conservados. |

En cada emulador se comprobó el código instalado con Android, el primer arranque de la versión 1 y la lectura en la versión 2 tras `adb install -r`. Ambos registraron `TUKI_UPGRADE_OK_seed` y `TUKI_UPGRADE_OK_verify`. Los emuladores usan x86_64. La presencia de las bibliotecas ARM en el paquete no acredita una prueba física en Samsung.

El ensayo utiliza el código de persistencia de la aplicación y un punto de entrada específico para emuladores. La primera versión escribe un relleno y un trazo, una revisión conocida, fecha, idioma, narración y rango de edad. La segunda abre la base y compara los datos sin volver a guardarlos. El flujo comprueba también el primer fotograma y el proceso en ejecución.

Queda pendiente la firma con la clave del propietario, su respaldo y la prueba de actualización real en celular y tablet. Si falla una instalación, registrar el mensaje exacto, versión de Android, código de APK y tamaño del archivo. Conservar los datos locales y las protecciones del sistema.

[Documentación de firma de Android](https://developer.android.com/studio/publish/app-signing) · [apksigner](https://developer.android.com/tools/apksigner) · [zipalign](https://developer.android.com/tools/zipalign).
