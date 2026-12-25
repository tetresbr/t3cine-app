import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    // Applied only for a normal build. google-services.json lists clients for
    // the real application ids, so a test build under MOONFIN_TEST_ID_SUFFIX
    // (see productFlavors) would fail with "No matching client found". Skipping
    // it there is safe because the initializeApp call is try/caught, so a test
    // build just runs without push.
    // t3cine: sem Firebase (o projeto Firebase do Moonfin só conhece o pacote dele), logo sem push.
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// t3cine: a chave de assinatura vive fora do repositório (público), em ~/.config/t3cine-app
// (ou em T3CINE_KEYS): keystore.properties + t3cine.jks. Sem ela não há build de release.
val t3cineKeys = File(System.getenv("T3CINE_KEYS") ?: "${System.getProperty("user.home")}/.config/t3cine-app")
val keystoreProperties = Properties().apply {
    val file = File(t3cineKeys, "keystore.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val keystoreStoreType = keystoreProperties
    .getProperty("storeType")
    ?.trim()
    ?.takeIf { it.isNotEmpty() }

val t3cineKeystore = File(t3cineKeys, "t3cine.jks")
val hasReleaseKeystore = t3cineKeystore.exists() &&
    (keystoreProperties.getProperty("keyAlias")?.isNotBlank() == true)

android {
    namespace = "org.moonfin.androidtv"
    compileSdk = 36
    ndkVersion = "28.2.13676358"

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    defaultConfig {
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "device"
    productFlavors {
        // t3cine: pacote próprio, instala-se ao lado do Moonfin.
        val baseAppId = "pt.t3cine.app"
        val baseAppName = "t3cine"
        // Optional application-id suffix for on-device testing, set through the
        // environment so an unset build is byte-identical to before:
        //   MOONFIN_TEST_ID_SUFFIX=.hwtest flutter build apk --flavor mobile --debug
        //
        // Why this exists: a debug-signed test build cannot install over a
        // release-signed build of the same flavor, and uninstalling to make room
        // deletes that package's data directory - which holds the cartridge
        // saves (SRAM/EEPROM). Those are stored locally and are NOT backed up to
        // the server, so an uninstall can lose real game progress. A distinct id
        // installs alongside instead and touches nothing.
        val testIdSuffix = System.getenv("MOONFIN_TEST_ID_SUFFIX").orEmpty()
        val abis = listOf("arm64-v8a", "armeabi-v7a") // t3cine: sem x86_64 (só emuladores), 41 MB a menos
        // Phones, tablets and TVs share this package, and the app picks the TV
        // UI and the renderer at runtime.
        create("mobile") {
            dimension = "device"
            applicationId = baseAppId + testIdSuffix
            versionCode = flutter.versionCode
            versionName = flutter.versionName
            ndk { abiFilters += abis }
            manifestPlaceholders["appName"] =
                if (testIdSuffix.isEmpty()) baseAppName else "$baseAppName Test"
        }
        create("mobile-beta") {
            dimension = "device"
            applicationId = "$baseAppId.beta"
            versionCode = flutter.versionCode
            versionName = flutter.versionName
            ndk { abiFilters += abis }
            manifestPlaceholders["appName"] = "$baseAppName Beta"
        }
    }

    signingConfigs {
        create("release") {
            if (hasReleaseKeystore) {
                storeFile = t3cineKeystore
                storeType = keystoreStoreType
                storePassword = keystoreProperties["storePassword"] as String?
                keyAlias = keystoreProperties["keyAlias"] as String?
                keyPassword = keystoreProperties["keyPassword"] as String?
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    packaging {
        jniLibs {
            useLegacyPackaging = true
            excludes += setOf("**/x86/**", "**/x86_64/**") // t3cine
            pickFirsts += setOf("**/libc++_shared.so")
        }
    }

    externalNativeBuild {
        cmake {
            path = file("src/main/cpp/CMakeLists.txt")
            version = "3.22.1"
        }
    }

}

// t3cine: nunca assinar uma release com a chave de debug (os amigos teriam de desinstalar para atualizar).
tasks.matching { it.name.startsWith("assemble") && it.name.endsWith("Release") }.configureEach {
    doFirst {
        if (!hasReleaseKeystore) {
            throw GradleException("t3cine: falta a chave em $t3cineKeys (keystore.properties + t3cine.jks)")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = JvmTarget.JVM_11
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
    implementation("com.google.android.gms:play-services-cast-framework:22.3.1")
    implementation("eu.simonbinder:sqlite3-native-library:3.52.0")
    implementation("androidx.tvprovider:tvprovider:1.1.0")
    implementation("androidx.work:work-runtime-ktx:2.12.0")
}

val flutterApkOutputDir = layout.buildDirectory.dir("app/outputs/flutter-apk")

tasks.register<Copy>("copyMobileDebugApkForFlutter") {
    from(flutterApkOutputDir.map { it.file("app-mobile-debug.apk") })
    into(flutterApkOutputDir)
    rename { "app-debug.apk" }
}

tasks.matching { it.name == "assembleDebug" }.configureEach {
    finalizedBy("copyMobileDebugApkForFlutter")
}
