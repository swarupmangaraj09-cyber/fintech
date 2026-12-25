"""Adds release signing to the generated Android project.

Reads the upload key from environment variables (GitHub secrets). The key itself is never
in the repository. Run inside app/ after `flutter create`.
"""
import base64
import os
import pathlib
import re
import sys

need = ["ANDROID_KEYSTORE_BASE64", "ANDROID_KEYSTORE_PASSWORD", "ANDROID_KEY_ALIAS", "ANDROID_KEY_PASSWORD"]
missing = [n for n in need if not os.environ.get(n)]
if missing:
    sys.exit("Missing GitHub secrets: " + ", ".join(missing) + ". Add them under Settings > Secrets and variables > Actions.")

android = pathlib.Path("android")
(android / "app" / "upload-keystore.jks").write_bytes(base64.b64decode(os.environ["ANDROID_KEYSTORE_BASE64"]))
(android / "key.properties").write_text(
    "storeFile=upload-keystore.jks\n"
    f"storePassword={os.environ['ANDROID_KEYSTORE_PASSWORD']}\n"
    f"keyAlias={os.environ['ANDROID_KEY_ALIAS']}\n"
    f"keyPassword={os.environ['ANDROID_KEY_PASSWORD']}\n"
)

kts = android / "app" / "build.gradle.kts"
groovy = android / "app" / "build.gradle"
if kts.exists():
    s = kts.read_text()
    if "keystoreProperties" not in s:
        s = ("import java.util.Properties\nimport java.io.FileInputStream\n\n"
             "val keystoreProperties = Properties().apply {\n"
             "    val f = rootProject.file(\"key.properties\")\n"
             "    if (f.exists()) load(FileInputStream(f))\n}\n\n") + s
        s = re.sub(r"(android\s*\{)", r"""\1
    signingConfigs {
        create("release") {
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
        }
    }""", s, count=1)
        s = s.replace('signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.getByName("release")')
    kts.write_text(s)
elif groovy.exists():
    s = groovy.read_text()
    if "keystoreProperties" not in s:
        s = ("def keystoreProperties = new Properties()\n"
             "def kf = rootProject.file('key.properties')\n"
             "if (kf.exists()) { keystoreProperties.load(new FileInputStream(kf)) }\n\n") + s
        s = re.sub(r"(android\s*\{)", r"""\1
    signingConfigs {
        release {
            storeFile file(keystoreProperties['storeFile'])
            storePassword keystoreProperties['storePassword']
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
        }
    }""", s, count=1)
        s = s.replace("signingConfig signingConfigs.debug", "signingConfig signingConfigs.release")
    groovy.write_text(s)
else:
    sys.exit("No app/build.gradle(.kts) found")
s = (kts if kts.exists() else groovy).read_text()
if "signingConfigs.getByName(\"release\")" not in s and "signingConfigs.release" not in s:
    sys.exit("Could not switch the release build to the upload key")
print("release signing added")
