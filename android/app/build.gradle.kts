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
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // For testing with a server on this computer: SITE=http://10.0.2.2:8000
        buildConfigField("String", "SITE", "\"${System.getenv("SITE") ?: "https://maletemarketplace.tech"}\"")
    }

    buildFeatures {
        buildConfig = true
    }

    signingConfigs {
        if (key.isNotEmpty()) {
            create("release") {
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
