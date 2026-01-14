import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// تحميل إعدادات التوقيع من ملف key.properties
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.mubeen.mubeen"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.mubeen.mubeen"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // رفع minSdk إلى 26 (Android 8.0) للأمان الأفضل
        minSdk = 26
        // رفع targetSdk إلى 34 (Android 14) - أحدث إصدار
        targetSdk = 34
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // إعدادات التوقيع
    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String?
                keyPassword = keystoreProperties["keyPassword"] as String?
                storeFile = keystoreProperties["storeFile"]?.let { storeFilePath ->
                    val keystorePath = rootProject.file(storeFilePath as String)
                    if (keystorePath.exists()) keystorePath else null
                }
                storePassword = keystoreProperties["storePassword"] as String?
            }
        }
    }

    buildTypes {
        release {
            // استخدام شهادة الإنتاج للتوقيع
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                // Fallback إلى debug فقط إذا لم يكن key.properties موجوداً (للتطوير)
                signingConfigs.getByName("debug")
            }
            // تحسينات للأداء والأمان
            isMinifyEnabled = false
            isShrinkResources = false
            // إعدادات NDK لإزالة رموز التصحيح
            // SYMBOL_TABLE: يحتفظ بجدول الرموز فقط (أصغر حجماً)
            // FULL: يحتفظ بجميع رموز التصحيح (أكبر حجماً، مفيد للتصحيح)
            // NONE: لا يحتفظ بأي رموز (أصغر حجماً، لكن صعب التصحيح)
            ndk {
                debugSymbolLevel = "SYMBOL_TABLE"
            }
        }
    }
}

flutter {
    source = "../.."
}
