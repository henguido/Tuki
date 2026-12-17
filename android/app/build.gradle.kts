import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val flutterTarget = providers.gradleProperty("target").orNull.orEmpty()
val isIntegrationTest =
    providers.gradleProperty("tukiIntegrationTest").orNull == "true" ||
        flutterTarget.replace('\\', '/').contains("integration_test/")
// Explicit, unsigned QA builds only. apksigner runs separately outside Gradle.
val qaTrack = providers.gradleProperty("tukiQaTrack").orNull
require(qaTrack == null || qaTrack == "stable" || qaTrack == "probe") {
    "Unknown TUKI QA track"
}
val isQaBuild = qaTrack != null
val targetPath = flutterTarget.replace('\\', '/')
val isProbe = targetPath.endsWith("tool/qa/upgrade_probe.dart")
require((qaTrack == "probe") == isProbe) {
    "The upgrade probe must use its own package"
}
if (qaTrack == "stable") {
    require(!isIntegrationTest && targetPath.endsWith("lib/main.dart")) {
        "Stable QA requires lib/main.dart"
    }
}
val allowUnsignedRelease =
    providers.gradleProperty("tukiAllowUnsignedRelease").orNull == "true"
val releasePropertiesFile = rootProject.file("key.properties")
val releaseProperties = Properties().apply {
    if (!isQaBuild && releasePropertiesFile.exists()) {
        releasePropertiesFile.inputStream().use(::load)
    }
}
val uploadStoreFile = releaseProperties.getProperty("storeFile")
val uploadKeyAlias = releaseProperties.getProperty("keyAlias")
val uploadStorePassword =
    if (isQaBuild) null else providers.environmentVariable("TUKI_UPLOAD_STORE_PASSWORD").orNull
val uploadKeyPassword =
    if (isQaBuild) null else providers.environmentVariable("TUKI_UPLOAD_KEY_PASSWORD").orNull
val hasReleaseSigning = listOf(
    uploadStoreFile,
    uploadKeyAlias,
    uploadStorePassword,
    uploadKeyPassword,
).all { !it.isNullOrBlank() }

if (
    gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) } &&
    !isQaBuild &&
    !hasReleaseSigning &&
    !allowUnsignedRelease
) {
    throw GradleException(
        "Release signing is not configured. Copy android/key.properties.example " +
            "to android/key.properties, provide an upload key outside Git, and expose " +
            "TUKI_UPLOAD_STORE_PASSWORD and TUKI_UPLOAD_KEY_PASSWORD from a secure " +
            "secret store; or use " +
            "-PtukiAllowUnsignedRelease=true only for a non-publishable validation build.",
    )
}

android {
    namespace = "dev.tukiapp.tuki_little_adventures"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Confirm this identifier with the Play Console owner before the first
        // upload: Play fixes the package name when the first artifact is added.
        applicationId = "dev.tukiapp.tuki_little_adventures"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["appLabel"] = "TUKI"
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = rootProject.file(uploadStoreFile!!)
                storePassword = uploadStorePassword
                keyAlias = uploadKeyAlias
                keyPassword = uploadKeyPassword
            }
        }
    }

    buildTypes {
        debug {
            // QA vive junto a la app normal. Las herramientas de integración
            // usan otro paquete porque Flutter puede retirarlo al terminar.
            applicationIdSuffix = if (isIntegrationTest) ".qa.integration" else ".qa"
            versionNameSuffix = if (isIntegrationTest) "-integration" else "-qa"
            manifestPlaceholders["appLabel"] =
                if (isIntegrationTest) "TUKI Test" else "TUKI QA"
        }
        getByName("profile") {
            applicationIdSuffix = if (isIntegrationTest) ".qa.integration" else ".qa"
            versionNameSuffix = if (isIntegrationTest) "-integration" else "-qa"
            manifestPlaceholders["appLabel"] =
                if (isIntegrationTest) "TUKI Test" else "TUKI QA"
        }
        release {
            if (isQaBuild) {
                applicationIdSuffix = ".qa.$qaTrack"
                versionNameSuffix = "-qa-$qaTrack"
                manifestPlaceholders["appLabel"] =
                    if (qaTrack == "stable") "TUKI QA" else "TUKI Upgrade Test"
                signingConfig = null
            } else {
                signingConfig = if (hasReleaseSigning) signingConfigs.getByName("release") else null
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
