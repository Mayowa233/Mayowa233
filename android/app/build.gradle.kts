import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The private signing key, when there is one. See "Updating the app" in README.md.
val key = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

android {
    namespace = "com.maletemarketplace.malete_marketplace"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.maletemarketplace.malete_marketplace"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // The same for every build, on purpose: Android refuses a file with a lower number than the app on the phone,
        // and people install files they downloaded days ago. Which build it is, is BUILD. A store wants this to go up.
        versionCode = 34
        buildConfigField("int", "BUILD", "${flutter.versionCode}")
        versionName = flutter.versionName
        // For testing with a server on this computer: SITE=http://10.0.2.2:8000
        buildConfigField("String", "SITE", "\"${System.getenv("SITE") ?: "https://maletemarketplace.tech"}\"")
    }

    buildFeatures {
        buildConfig = true
    }

    // Squeezed in the file, which halves the download. It takes no more room once it's installed.
    packaging {
        jniLibs { useLegacyPackaging = true }
    }

    signingConfigs {
        if (key.isNotEmpty()) {
            create("release") {
                // All of them, because some phones' own installers only know the old one.
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
                storeFile = rootProject.file(key.getProperty("storeFile"))
                storePassword = key.getProperty("password")
                keyAlias = key.getProperty("alias")
                keyPassword = key.getProperty("password")
            }
        }
    }

    buildTypes {
        release {
            // Without a private key the app still installs, but each build is signed differently.
            signingConfig = signingConfigs.getByName(if (key.isNotEmpty()) "release" else "debug")
        }
    }
}

// Plugins bring x86 libraries even when Flutter itself is only built for ARM. With those alone,
// the app would install on an x86 device and then fail to open.
val platforms = project.findProperty("target-platform")?.toString()
if (platforms != null && "android-x64" !in platforms) {
    androidComponents {
        onVariants { it.packaging.jniLibs.excludes.add("lib/x86*/**") }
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

// Takes the website's pages another way when a network can't get to them. See Roads.kt.
dependencies {
    implementation("androidx.webkit:webkit:1.14.0")
}

// Google's sign in for the website's pages inside the app. The same versions as the google_sign_in plugin.
dependencies {
    implementation("androidx.credentials:credentials:1.6.0")
    implementation("androidx.credentials:credentials-play-services-auth:1.6.0")
    implementation("com.google.android.libraries.identity.googleid:googleid:1.2.0")
}
