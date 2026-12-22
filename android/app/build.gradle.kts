import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Clé de publication : android/key.properties (ignoré par git) donne
// storeFile (chemin absolu du .jks), storePassword, keyAlias et keyPassword ;
// Gradle les lit seul. Sans ce fichier (autre poste, collaborateur), la
// version de publication ne se compile pas : jamais de repli sur la clé de
// débogage. La version de débogage (flutter run, flutter build apk --debug)
// n'en a pas besoin.
val fichierCle = rootProject.file("key.properties")
val avecCle = fichierCle.exists()
val proprietesCle =
    Properties().apply {
        if (avecCle) fichierCle.inputStream().use { load(it) }
    }

fun valeurCle(nom: String): String =
    proprietesCle.getProperty(nom)
        ?: throw GradleException("android/key.properties : la ligne « $nom » manque.")

// Arrêt dès la configuration, avant toute compilation : le message est
// affiché même avec -q (que `flutter build` passe à Gradle).
if (!avecCle && gradle.startParameter.taskNames.any { it.contains("Release") }) {
    throw GradleException(
        "android/key.properties est absent : la version de publication ne peut " +
            "pas être signée. Ajoutez ce fichier (README, « Compiler une version " +
            "signée ») ou compilez en débogage : flutter run, flutter build apk --debug.",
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
        create("release") {
            if (avecCle) {
                storeFile = file(valeurCle("storeFile"))
                storePassword = valeurCle("storePassword")
                keyAlias = valeurCle("keyAlias")
                keyPassword = valeurCle("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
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
