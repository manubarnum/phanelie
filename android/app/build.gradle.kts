import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Clé de publication : android/key.properties (ignoré par git) donne
// storeFile (chemin absolu du .jks), storePassword, keyAlias et keyPassword ;
// Gradle les lit seul. Sans ce fichier (autre poste, collaborateur), la
// version de publication garde la clé de débogage, avec un avertissement.
val fichierCle = rootProject.file("key.properties")
val avecCle = fichierCle.exists()
val proprietesCle =
    Properties().apply {
        if (avecCle) fichierCle.inputStream().use { load(it) }
    }

fun valeurCle(nom: String): String =
    proprietesCle.getProperty(nom)
        ?: throw GradleException("android/key.properties : la ligne « $nom » manque.")

// `quiet` et non `warn` : `flutter build` lance Gradle avec -q, qui masque
// les avertissements.
if (!avecCle && gradle.startParameter.taskNames.any { it.contains("Release") }) {
    logger.quiet(
        "\n⚠ android/key.properties absent : cette version de publication est " +
            "signée avec la clé de DÉBOGAGE.\n" +
            "  Elle sert aux essais, pas à la publication.\n",
    )
}

android {
    namespace = "fr.spiphoto.phanelie"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "fr.spiphoto.phanelie"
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
    }

    signingConfigs {
        if (avecCle) {
            create("release") {
                storeFile = file(valeurCle("storeFile"))
                storePassword = valeurCle("storePassword")
                keyAlias = valeurCle("keyAlias")
                keyPassword = valeurCle("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (avecCle) "release" else "debug")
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
