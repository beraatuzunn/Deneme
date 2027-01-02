#!/usr/bin/env bash
# Proje hazırlığı: paketler ve Android bildirim ayarları.
# `bash tool/prepare.sh` (Android) ya da `bash tool/prepare.sh web`.
set -e
target=${1:-android}
case "$target" in android|web) ;; *) echo "Bilinmeyen hedef: $target"; exit 1 ;; esac
flutter create . --project-name evsepeti --org com.evsepeti --platforms "$target"
rm -f README.md
# 23.x AGP 9 ve compileSdk 37 istiyor; 22'de kalındı.
flutter pub add flutter_riverpod image_picker google_mlkit_text_recognition \
  'flutter_local_notifications:^22.3.3' timezone shared_preferences \
  firebase_core firebase_auth cloud_firestore dev:flutter_lints

# Web OCR paketi yalnız web'de eklenir: eklentinin Android/iOS kodu (ONNX
# Runtime, OpenCV) APK'ya girmesin. Yayıncısı doğrulanmamış, sürüm sabit.
if [ "$target" = web ]; then
  flutter pub add flutter_paddle_ocr_v5:0.0.3
elif grep -q flutter_paddle_ocr_v5 pubspec.yaml; then
  flutter pub remove flutter_paddle_ocr_v5
fi

python3 - "$target" <<'PY'
import sys
from pathlib import Path

# Android'de web paketi olmadığı için web OCR dosyası analiz dışı kalır.
a = Path('analysis_options.yaml')
block = '\nanalyzer:\n  exclude:\n    - lib/ocr/ocr_service_web.dart\n'
s = a.read_text().replace(block, '')
a.write_text(s if sys.argv[1] == 'web' else s + block)
if sys.argv[1] == 'web':
    sys.exit()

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

if [ "$target" = web ] && [ ! -f web/paddleocr_bundle.js ]; then
  bash tool/web_ocr/prepare_web.sh
fi
