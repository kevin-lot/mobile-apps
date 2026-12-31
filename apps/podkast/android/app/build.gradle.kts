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
        // The mise tasks give the version and the build number (design/releases.md of the root).
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // All the languages on each phone: the user can choose one that the phone does not have
    // (design/decision/0014-languages.md).
    bundle { language { enableSplit = false } }

    // Two apps on the phone: design/decision/0005-dev-and-official-apps.md.
    flavorDimensions += "app"
    productFlavors {
        create(
            "dev",
        ) {
            applicationIdSuffix = ".dev"
            dimension = "app"
            manifestPlaceholders["appLabel"] = "Podkast Dev"
            manifestPlaceholders["linkScheme"] = "podkast-dev"
            // The debug key of the computer that builds.
            signingConfig = signingConfigs.getByName("debug")
        }
        create(
            "prod",
        ) {
            dimension = "app"
            manifestPlaceholders["appLabel"] = "Podkast"
            manifestPlaceholders["linkScheme"] = "podkast"
        }
    }

    buildTypes {
        release {
            // Each flavor has its key. prod has none: the CI signs its bundle (design/releases.md).
            signingConfig = null
        }
    }
}

kotlin {
    compilerOptions {
        // An Outcome that nobody reads is an error.
        freeCompilerArgs.addAll(
            "-Xreturn-value-checker=full",
            "-Xwarning-level=RETURN_VALUE_NOT_USED:error",
            "-Xwarning-level=RETURN_VALUE_NOT_USED_COERCION:error",
        )
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

// Makes the layers of the launcher icon from assets/icon/.
apply(from = "../../../../packages/shared_ui/gradle/logo.gradle.kts")

flutter { source = "../.." }
