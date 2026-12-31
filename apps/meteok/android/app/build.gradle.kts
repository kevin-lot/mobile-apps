plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "me.kevinlot.meteok"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "me.kevinlot.meteok"
        // Android 15 and later only, as Podkast (design/decision/0001-monorepo.md).
        minSdk = 35
        targetSdk = flutter.targetSdkVersion
        // The mise tasks give the version and the build number (design/releases.md at the root).
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Two apps on the phone: design/decision/0005-dev-and-official-apps.md.
    flavorDimensions += "app"
    productFlavors {
        create(
            "dev",
        ) {
            applicationIdSuffix = ".dev"
            dimension = "app"
            manifestPlaceholders["appLabel"] = "Meteok Dev"
            // The debug key of the computer that builds.
            signingConfig = signingConfigs.getByName("debug")
        }
        create(
            "prod",
        ) {
            dimension = "app"
            manifestPlaceholders["appLabel"] = "Meteok"
        }
    }

    buildTypes {
        release {
            // Each flavor has its key. prod has none: the CI signs its bundle (design/releases.md).
            signingConfig = null
        }
    }
}

kotlin { compilerOptions { jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17 } }

// Makes the layers of the launcher icon from assets/icon/.
apply(from = "../../../../packages/shared_ui/gradle/logo.gradle.kts")

flutter { source = "../.." }
