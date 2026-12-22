#!/usr/bin/env bash
# Konfigurasi android/ hasil `flutter create . --platforms android --org com.barz`
# - tulis gradle files (kts) dengan versi known-good
# - manifest lengkap: permissions, label VibeChat, FCM channel
# - copy google-services.json
# - minSdk 24, applicationId com.barz.vibechat, signing release via key.properties
set -euo pipefail

cd "$(dirname "$0")/.."   # root project

echo "== VibeChat android setup =="

# 0) hapus test bawaan flutter create (menyebut MyApp — tidak ada di app kita)
rm -f test/widget_test.dart

# 1) copy konfigurasi firebase
if [ -f firebase-config/google-services.json ]; then
  cp firebase-config/google-services.json android/app/google-services.json
  echo "google-services.json copied"
else
  echo "WARNING: firebase-config/google-services.json tidak ada" >&2
fi

# 2) settings.gradle(.kts) — tulis versi kts, hapus versi groovy bila ada
rm -f android/settings.gradle android/build.gradle
cat > android/settings.gradle.kts <<'KTS'
pluginManagement {
    val flutterSdkPath = run {
        val properties = java.util.Properties()
        file("local.properties").inputStream().use { properties.load(it) }
        val flutterSdkPath = properties.getProperty("flutter.sdk")
        require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
        flutterSdkPath
    }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.7.3" apply false
    id("org.jetbrains.kotlin.android") version "2.1.0" apply false
    id("com.google.gms.google-services") version "4.4.2" apply false
}

include(":app")
KTS

cat > android/build.gradle.kts <<'KTS'
// root build file VibeChat
KTS

# 3) gradle.properties
cat > android/gradle.properties <<'PROPS'
org.gradle.jvmargs=-Xmx4G -XX:MaxMetaspaceSize=2G --add-opens=java.base/java.lang=ALL-UNNAMED
android.useAndroidX=true
android.enableJetifier=true
PROPS

# 4) wrapper → gradle 8.10.2
mkdir -p android/gradle/wrapper
cat > android/gradle/wrapper/gradle-wrapper.properties <<'WRAP'
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
zipStoreBase=GRADLE_USER_HOME
zipStorePath=wrapper/dists
distributionUrl=https\://services.gradle.org/distributions/gradle-8.10.2-bin.zip
WRAP

# 5) app/build.gradle.kts
cat > android/app/build.gradle.kts <<'KTS'
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.barz.vibechat"
    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = "11"
    }

    defaultConfig {
        applicationId = "com.barz.vibechat"
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    val keystoreFile = file("vibechat-release.jks")
    val keyPropsFile = rootProject.file("key.properties")
    val keyProps = Properties()
    if (keyPropsFile.exists()) {
        keyPropsFile.inputStream().use { keyProps.load(it) }
    }

    signingConfigs {
        if (keystoreFile.exists() && keyPropsFile.exists()) {
            create("release") {
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
                storeFile = keystoreFile
                storePassword = keyProps.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystoreFile.exists() && keyPropsFile.exists())
                signingConfigs.getByName("release")
            else
                signingConfigs.getByName("debug")
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
KTS

# 6) AndroidManifest.xml
mkdir -p android/app/src/main
cat > android/app/src/main/AndroidManifest.xml <<'XML'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.CAMERA"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.READ_CONTACTS"/>
    <!-- Auto-update: cek rilis baru di latar belakang (kecualikan optimasi baterai) -->
    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS"/>
    <uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT"/>
    <uses-permission android:name="android.permission.WAKE_LOCK"/>
    <uses-permission android:name="android.permission.VIBRATE"/>
    <uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
    <uses-permission android:name="android.permission.READ_MEDIA_VIDEO"/>
    <uses-permission android:name="android.permission.READ_MEDIA_AUDIO"/>
    <uses-permission android:name="android.permission.BLUETOOTH_CONNECT"/>
    <!-- Auto-update: install APK hasil unduhan -->
    <uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES"/>
    <application
        android:label="VibeChat"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher"
        android:enableOnBackInvokedCallback="true">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:taskAffinity=""
            android:theme="@style/LaunchTheme"
            android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
            android:hardwareAccelerated="true"
            android:windowSoftInputMode="adjustResize">
            <meta-data
              android:name="io.flutter.embedding.android.NormalTheme"
              android:resource="@style/NormalTheme"/>
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
        <meta-data
            android:name="flutterEmbedding"
            android:value="2" />
        <meta-data
            android:name="com.google.firebase.messaging.default_notification_channel_id"
            android:value="vibechat_messages" />
    </application>
</manifest>
XML

# 7) MainActivity pastikan package benar
mkdir -p android/app/src/main/kotlin/com/barz/vibechat
cat > android/app/src/main/kotlin/com/barz/vibechat/MainActivity.kt <<'KT'
package com.barz.vibechat

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
}
KT

echo "== android setup selesai =="
