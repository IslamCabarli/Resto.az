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
