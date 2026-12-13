plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "me.kevinlot.podkast"
    // At least 37: required by permission_handler_android (compile-time only;
    // targetSdk, which affects devices, is unchanged).
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "me.kevinlot.podkast"
        // Android 15 and later only: design/podkast/decision/0005-android-15-minimum.md.
        minSdk = 35
        targetSdk = flutter.targetSdkVersion
        // The mise tasks give the version and the build number from git (design/releases.md of the root).
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Two apps on the phone: design/decision/0005-dev-and-official-apps.md.
    flavorDimensions += "app"
    productFlavors {
        create("dev") {
            applicationIdSuffix = ".dev"
            dimension = "app"
            manifestPlaceholders["appLabel"] = "Podkast Dev"
        }
        create("prod") {
            dimension = "app"
            manifestPlaceholders["appLabel"] = "Podkast"
        }
    }

    buildTypes {
        release {
            // The debug key of the computer that builds. GitHub signs the APK of a release again (design/releases.md).
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

// Makes the layers of the launcher icon from assets/icon/.
apply(from = "../../../../packages/shared_ui/gradle/logo.gradle.kts")

flutter {
    source = "../.."
}
