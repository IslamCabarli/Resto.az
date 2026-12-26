import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Only a path may be supplied to the build. No credentials in Gradle arguments.
val checkout = rootProject.projectDir.resolve("../../..").canonicalFile.toPath()
fun externalFile(value: String): File {
    val input = File(value)
    val resolved = input.canonicalFile
    require(input.isAbsolute && resolved.isFile && !resolved.toPath().startsWith(checkout)) {
        "Signing inputs must be existing absolute files outside the repository."
    }
    return resolved
}
val uploadSettings = providers.environmentVariable("RESTO_UPLOAD_PROPERTIES").orNull
    ?.takeIf { it.isNotBlank() }?.let { path ->
        Properties().apply { externalFile(path).inputStream().use { load(it) } }
    }
fun Properties.signingValue(name: String): String = getProperty(name)?.takeIf { it.isNotBlank() }
    ?: throw GradleException("Incomplete upload signing configuration.")

// pay_android contributes wallet.api.enabled=true. Override it in the app
// manifest so native registration is opt-in just like the Flutter preview.
val publicDefines = providers.gradleProperty("dart-defines").orNull.orEmpty()
    .split(',').mapNotNull { encoded ->
        runCatching { String(Base64.getDecoder().decode(encoded), Charsets.UTF_8) }.getOrNull()
    }.filter { it.substringBefore('=') in setOf("WALLET_PAY_ENABLED", "GOOGLE_PAY_MERCHANT_ID", "QR_HOST") }
val walletEnabled = publicDefines.singleOrNull { it.startsWith("WALLET_PAY_ENABLED=") } == "WALLET_PAY_ENABLED=true" &&
    publicDefines.singleOrNull { it.startsWith("GOOGLE_PAY_MERCHANT_ID=") }
        ?.substringAfter('=')?.matches(Regex("[a-zA-Z0-9_.-]+")) == true

// Never register a wildcard or a default origin. Empty QR_HOST disables VIEW.
val qrHost = publicDefines.singleOrNull { it.startsWith("QR_HOST=") }
    ?.substringAfter('=')?.lowercase().orEmpty()
require(qrHost.isEmpty() || (qrHost.length <= 253 && qrHost.split('.').all {
    it.matches(Regex("[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?"))
})) { "QR_HOST must be a bare hostname or IPv4 address." }

android {
    namespace = "az.resto.customer"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "az.resto.customer"
        manifestPlaceholders["restoWalletEnabled"] = walletEnabled.toString()
        manifestPlaceholders["restoQrHost"] = qrHost
        manifestPlaceholders["restoQrVerify"] = qrHost.isNotEmpty().toString()
        manifestPlaceholders["restoQrAction"] = if (qrHost.isNotEmpty()) "android.intent.action.VIEW" else "az.resto.customer.DISABLED"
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
    }

    val upload = uploadSettings?.let { values ->
        signingConfigs.create("upload") {
            val keyFile = externalFile(values.signingValue("storeFile"))
            val alias = values.signingValue("keyAlias")
            require(!keyFile.name.equals("debug.keystore", true) && !alias.equals("androiddebugkey", true)) {
                "Do not use Android debug signing for release."
            }
            storeFile = keyFile
            storePassword = values.signingValue("storePassword")
            keyAlias = alias
            keyPassword = values.signingValue("keyPassword")
        }
    }
    buildTypes {
        release {
            signingConfig = upload
        }
    }
}

// The Flutter plugin contributes optimized Android and embedding rules. Verify
// the configured release DSL rather than shipping a second blanket keep file.
val verifyReleasePolicy = tasks.register("verifyReleasePolicy") {
    group = "verification"
    description = "Inspect release shrinker settings without compiling or signing."
}
androidComponents.finalizeDsl { extension ->
    val release = extension.buildTypes.getByName("release")
    // AGP suffixes its generated file with its version. Resolve the same file
    // through the DSL instead of comparing a hard-coded filename or version.
    val optimizedRules = extension.getDefaultProguardFile("proguard-android-optimize.txt")
    val optimized = release.isMinifyEnabled && release.isShrinkResources && !release.isDebuggable &&
        optimizedRules in release.proguardFiles &&
        release.proguardFiles.any { it.name == "flutter_proguard_rules.pro" && it.isFile }
    verifyReleasePolicy.configure {
        doLast {
            check(optimized) { "Release requires R8, resource shrinking and optimized Android/Flutter rules." }
            logger.lifecycle("Resto release policy: R8, resource shrinking, optimized Android/Flutter rules; non-debuggable.")
        }
    }
}
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    dependsOn(verifyReleasePolicy)
}

if (uploadSettings == null) {
    tasks.matching { it.name == "preReleaseBuild" }.configureEach {
        doFirst { throw GradleException("Release requires approved external RESTO_UPLOAD_PROPERTIES.") }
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
