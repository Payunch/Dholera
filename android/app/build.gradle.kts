import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // Firebase is initialized in Dart via lib/firebase_options.dart so both
    // com.dholeraplatform.app and com.dholeraplatform.admin flavors build cleanly.
    // id("com.google.gms.google-services")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.example.dholera_admin_flutter"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.dholeraplatform.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += listOf("app", "environment")
    productFlavors {
        create("user") {
            dimension = "app"
            applicationId = "com.dholeraplatform.app"
            manifestPlaceholders["appLabel"] = "Dholera Smart City"
        }
        create("admin") {
            dimension = "app"
            applicationId = "com.dholeraplatform.admin"
            manifestPlaceholders["appLabel"] = "Dholera Admin"
        }
        create("dev") {
            dimension = "environment"
            manifestPlaceholders["com.google.android.gms.ads.APPLICATION_ID"] =
                (project.findProperty("ADMOB_APP_ID_DEV") as String?)
                    ?: "ca-app-pub-3940256099942544~3347511713"
        }
        create("staging") {
            dimension = "environment"
            manifestPlaceholders["com.google.android.gms.ads.APPLICATION_ID"] =
                (project.findProperty("ADMOB_APP_ID_STAGING") as String?)
                    ?: "ca-app-pub-3940256099942544~3347511713"
        }
        create("prod") {
            dimension = "environment"
            manifestPlaceholders["com.google.android.gms.ads.APPLICATION_ID"] =
                (project.findProperty("ADMOB_APP_ID_PROD") as String?)
                    ?: "ca-app-pub-3940256099942544~3347511713"
        }
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String? ?: ""
            keyPassword = keystoreProperties["keyPassword"] as String? ?: ""
            storeFile = keystoreProperties["storeFile"]?.let { file(it as String) }
            storePassword = keystoreProperties["storePassword"] as String? ?: ""
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
