plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.mounibdev.alkahf"
    // permission_handler 13 (permission_handler_android 14) يُبنى بـ compileSdk 37
    // ويشترط أن يكون compileSdk التطبيق 37 أو أعلى، وإلا فشل فحص AAR metadata
    // في CI (run 50864733950) رغم نجاح analyze والاختبارات.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // إصلاح CI v3.0.0: flutter_local_notifications يستعمل واجهات
        // Java 8+ (java.time) غير المتوفرة على minSdk 24، ويشترط
        // core library desugaring وإلا فشل checkReleaseAarMetadata.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.mounibdev.alkahf"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        System.getenv("CAVE_KEYSTORE_PATH")?.takeIf { it.isNotBlank() }?.let { path ->
            create("cave") {
                storeFile = file(path)
                storePassword = System.getenv("CAVE_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("CAVE_KEY_ALIAS")
                keyPassword = System.getenv("CAVE_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // مفتاح ثابت من متغيرات البيئة (أسرار GitHub)، وإلا مفتاح debug.
            // لا يوضع ملف المفتاح ولا كلمة مروره في المستودع أبدًا.
            signingConfig = signingConfigs.findByName("cave")
                ?: signingConfigs.getByName("debug")
        }
    }

    // إصلاح CI run 50867011938 (v1.1.1): بعد رفع compileSdk إلى 37 صارت
    // مهمة lintVitalRelease — التي يشغّلها assembleRelease تلقائيًا كبوابة
    // قبل تغليف APK — تنهار داخل كاشفات Lint نفسها
    // (LintDriver.handleDetectorError / RuntimeException أثناء visitUast)،
    // لا بسبب خطأ في كود التطبيق: flutter analyze والاختبارات نجحا قبلها.
    // كاشفات Lint المدمجة في AGP الحالي لا تتحمّل واجهات compileSdk 37 بعد.
    // إيقاف فحص Lint لبناءات release يتجاوز هذه البوابة المنهارة فقط؛
    // لا يغيّر كود التطبيق ولا سلوكه وقت التشغيل، وتبقى بوابتا
    // flutter analyze و flutter test في CI كما هما.
    // يُعاد تفعيله عند ترقية AGP لإصدار يدعم compileSdk 37 في Lint.
    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }
}

// حزام إضافي ضروري مع AGP 9: ‏checkReleaseBuilds وحده لا يمنع مهام
// lintVital من العمل، والانهيار يحدث داخل lintVitalAnalyzeRelease
// (AndroidLintWorkAction). نعطّل كل مهام lintVital*:
// lintVitalAnalyzeRelease و lintVitalReportRelease و lintVitalRelease.
tasks.matching { it.name.startsWith("lintVital") }.configureEach {
    enabled = false
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
