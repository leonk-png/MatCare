import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase Console configuration is intentionally supplied by each developer.
// Applying the plugin only when the file exists keeps unconfigured builds usable.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

val releaseSigningFile = rootProject.file("key.properties")
val releaseTaskRequested = gradle.startParameter.taskNames.any {
    it.contains("release", ignoreCase = true)
}
val aggregateBuildRequested = gradle.startParameter.taskNames.any {
    it.substringAfterLast(':').lowercase() in setOf("build", "assemble")
}
if (releaseTaskRequested || aggregateBuildRequested) {
    require(releaseSigningFile.isFile) {
        "A release build requires android/key.properties with publisher-owned signing credentials."
    }
}
val releaseSigning = Properties().apply {
    if (releaseSigningFile.exists()) {
        FileInputStream(releaseSigningFile).use { load(it) }
        listOf("keyAlias", "keyPassword", "storeFile", "storePassword").forEach { key ->
            require(getProperty(key)?.isNotBlank() == true) {
                "android/key.properties must define $key before building a signed release."
            }
        }
    }
}
val releaseStoreFile = releaseSigning.getProperty("storeFile")?.let { rootProject.file(it) }
if (releaseSigningFile.isFile) {
    require(releaseStoreFile?.isFile == true) {
        "The keystore configured by android/key.properties does not exist."
    }
}

// Aggregate tasks such as `build` and `assemble` do not name the release
// variant on the command line. Inspect the resolved task graph as well so they
// cannot produce an unsigned release artifact by bypassing the early guard.
gradle.taskGraph.addTaskExecutionGraphListener { graph ->
    val releasePackagingRequested = graph.allTasks.any { task ->
        task.name.startsWith("assembleRelease") ||
            task.name.startsWith("bundleRelease") ||
            task.name.startsWith("packageRelease")
    }
    if (releasePackagingRequested) {
        require(releaseSigningFile.isFile) {
            "A release build requires android/key.properties with publisher-owned signing credentials."
        }
        require(releaseStoreFile?.isFile == true) {
            "The keystore configured by android/key.properties does not exist."
        }
    }
}

android {
    namespace = "com.example.flutter_application_2"
    // Google Play requires API 36 for new apps and updates submitted since
    // August 31, 2026. Keep this explicit so SDK upgrades cannot lower target.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    if (releaseSigningFile.exists()) {
        signingConfigs {
            create("release") {
                keyAlias = releaseSigning.getProperty("keyAlias")
                keyPassword = releaseSigning.getProperty("keyPassword")
                storeFile = rootProject.file(releaseSigning.getProperty("storeFile"))
                storePassword = releaseSigning.getProperty("storePassword")
            }
        }
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.flutter_application_2"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            if (releaseSigningFile.exists()) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
