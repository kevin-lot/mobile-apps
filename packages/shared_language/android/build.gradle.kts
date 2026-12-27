// The Android library of the plugin. The app gives the Gradle plugins.
plugins { id("com.android.library") }

android {
    namespace = "me.kevinlot.shared.language"
    // The one of Meteok, or lower: an app cannot use a library made for a later Android.
    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Android 15 and later only, as the two apps.
        minSdk = 35
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}
