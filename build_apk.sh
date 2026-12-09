#!/usr/bin/env bash
# ================================================================
#  Maktab qo'ng'irog'i ilovasini (APK) yig'ish
#  Ishlatish:  bash build_apk.sh
#  Talab: Flutter SDK va Android SDK o'rnatilgan bo'lishi kerak
#         (tekshirish: flutter doctor)
# ================================================================
set -e
cd "$(dirname "$0")"
SRC="$(pwd)"
APP="$SRC/maktab_qongiroq"

if ! command -v flutter >/dev/null 2>&1; then
  echo "XATO: flutter topilmadi. Avval Flutter SDK ni o'rnating (QOLLANMA.md ga qarang)."
  exit 1
fi

# 1) Bo'sh Flutter loyiha (faqat birinchi marta)
if [ ! -d "$APP" ]; then
  flutter create --org uz.maktab --project-name maktab_qongiroq --platforms android "$APP"
fi

# 2) Bizning kod, shriftlar, ikonka va paketlar
rm -f "$APP/test/widget_test.dart"
cp -r "$SRC/lib/." "$APP/lib/"
cp "$SRC/pubspec.yaml" "$APP/pubspec.yaml"
if [ -d "$SRC/assets" ]; then mkdir -p "$APP/assets" && cp -r "$SRC/assets/." "$APP/assets/"; fi
if [ -d "$SRC/test" ]; then mkdir -p "$APP/test" && cp -r "$SRC/test/." "$APP/test/"; fi
if [ -d "$SRC/android_icons" ]; then cp -r "$SRC/android_icons/." "$APP/android/app/src/main/res/"; fi

# MainActivity: joylashuv holati va sozlamalarni ochish uchun kanal
MA="$(find "$APP/android/app/src/main" -name 'MainActivity.kt' | head -n 1)"
if [ -n "$MA" ] && [ -f "$SRC/android_src/MainActivity.kt" ]; then
  PKG="$(grep -m1 '^package ' "$MA")"
  { echo "$PKG"; echo; cat "$SRC/android_src/MainActivity.kt"; } > "$MA.new" && mv "$MA.new" "$MA"
  echo "MainActivity yangilandi ($PKG)"
fi

# 3) AndroidManifest: Bluetooth ruxsatlari va ilova nomi
MAN="$APP/android/app/src/main/AndroidManifest.xml"
python3 - "$MAN" <<'PYEOF'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
perms = (
    '    <uses-feature android:name="android.hardware.bluetooth_le" android:required="true" />\n'
    '    <uses-permission android:name="android.permission.BLUETOOTH_SCAN" android:usesPermissionFlags="neverForLocation" />\n'
    '    <uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />\n'
    '    <uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />\n'
    '    <uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />\n'
    '    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" android:maxSdkVersion="30" />\n'
    '    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" android:maxSdkVersion="28" />\n'
)
if "BLUETOOTH_CONNECT" not in s:
    s = re.sub(r'(<manifest[^>]*>\s*\n)', lambda m: m.group(1) + perms, s, count=1)
s = re.sub(r'android:label="[^"]*"', 'android:label="Maktab qo‘ng‘irog‘i"', s, count=1)
open(p, "w", encoding="utf-8").write(s)
print("AndroidManifest yangilandi")
PYEOF

# 4) Yig'ish
cd "$APP"
flutter pub get
if [ "${PREP_ONLY:-0}" = "1" ]; then
  echo "Loyiha tayyorlandi (PREP_ONLY=1, APK yig'ilmadi)"
  exit 0
fi
flutter build apk --release

echo ""
echo "================================================================"
echo " TAYYOR. APK fayl:"
echo "   $APP/build/app/outputs/flutter-apk/app-release.apk"
echo " Shu faylni telefonga o'tkazib o'rnating."
echo "================================================================"
