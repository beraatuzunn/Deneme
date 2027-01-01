#!/usr/bin/env bash
# Proje hazırlığı: paketler ve Android bildirim ayarları.
set -e
flutter create . --project-name evsepeti --org com.evsepeti --platforms android
rm -f README.md
# 23.x AGP 9 ve compileSdk 37 istiyor; 22'de kalındı.
flutter pub add flutter_riverpod image_picker google_mlkit_text_recognition \
  'flutter_local_notifications:^22.3.3' timezone shared_preferences \
  firebase_core firebase_auth cloud_firestore dev:flutter_lints

python3 - <<'PY'
from pathlib import Path
m = Path('android/app/src/main/AndroidManifest.xml')
s = m.read_text()
# Release derlemesinde Firebase için internet izni.
if 'android.permission.INTERNET' not in s:
    s = s.replace('<application', '<uses-permission android:name="android.permission.INTERNET" />\n    <application', 1)
    m.write_text(s)
if 'ScheduledNotificationReceiver' not in s:
    pkg = 'com.dexterous.flutterlocalnotifications.'
    receivers = f'''    <receiver android:exported="false" android:name="{pkg}ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="{pkg}ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
            </intent-filter>
        </receiver>
    '''
    s = s.replace('<application', '<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />\n    <application', 1)
    s = s.replace('</application>', receivers + '</application>', 1)
    m.write_text(s)

g = Path('android/app/build.gradle.kts')
s = g.read_text()
if 'desugar_jdk_libs' not in s:
    g.write_text(s + '''
android {
    compileOptions {
        isCoreLibraryDesugaringEnabled = true
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
''')
PY
