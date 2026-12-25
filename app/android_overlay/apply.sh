#!/usr/bin/env bash
# Run inside app/ after `flutter create . --platforms=android`.
# Adds what the generated Android project needs: the message permission, the bank-message
# reader, the app name, and no cloud backup of the phone's app data.
set -euo pipefail
MANIFEST=android/app/src/main/AndroidManifest.xml
python3 - "$MANIFEST" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
s = re.sub(r'android:label="[^"]*"', 'android:label="Finance Manager"', s, count=1)
if "READ_SMS" not in s:
    s = s.replace("<application", '<uses-permission android:name="android.permission.READ_SMS"/>\n    <application', 1)
if "allowBackup" not in s:
    s = s.replace("<application", '<application android:allowBackup="false"', 1)
open(p, "w", encoding="utf-8").write(s)
PY
KT=$(find android/app/src/main/kotlin -name MainActivity.kt | head -n 1)
PKG=$(grep -m1 '^package ' "$KT" | sed 's/^package //')
sed "s/__PACKAGE__/${PKG}/" android_overlay/MainActivity.kt > "$KT"
echo "patched $MANIFEST and $KT (package $PKG)"
