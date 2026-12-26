// The Android library of the plugin. The app gives the Gradle plugins.
plugins { id("com.android.library") }

android {
    namespace = "me.kevinlot.podkast.folder"
    compileSdk = 37

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Android 15 and later only: design/podkast/decision/0005-android-15-minimum.md.
        minSdk = 35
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
