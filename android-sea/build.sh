#!/bin/bash
# 生成 dist/TimeAtmosphere-android.apk。只用 Android SDK（ANDROID_HOME）和 JDK，不用 Gradle，不联网
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -n "${GX_ENV:-}" ]; then . "$GX_ENV"; fi   # 可选：先加载一个设置工具路径的脚本
: "${ANDROID_HOME:?请先设置 ANDROID_HOME}"
bt=$ANDROID_HOME/build-tools/34.0.0 jar=$ANDROID_HOME/platforms/android-34/android.jar
keys=${TA_KEYS:-$HOME/.android/timeatmosphere-sea}   # 签名密钥，放在项目外面
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir -p dist "$work/assets" "$work/classes" "$work/gen"
cp -R windows/web "$work/assets/web"

"$bt/aapt2" compile --dir android-sea/res -o "$work/res.zip"
"$bt/aapt2" link -I "$jar" --manifest android-sea/AndroidManifest.xml -A "$work/assets" --java "$work/gen" -o "$work/a.apk" "$work/res.zip"
find android-sea/src "$work/gen" -name '*.java' > "$work/sources"
javac --release 11 -encoding UTF-8 -Xlint:-options -cp "$jar" -d "$work/classes" "@$work/sources"
find "$work/classes" -name '*.class' -print0 | xargs -0 "$bt/d8" --release --min-api 26 --lib "$jar" --output "$work"
(cd "$work" && zip -q a.apk classes.dex)
"$bt/zipalign" -f -p 4 "$work/a.apk" "$work/b.apk"

if [ ! -f "$keys/release.p12" ]; then
  mkdir -p "$keys"; chmod 700 "$keys"
  (umask 077; openssl rand -hex 24 > "$keys/password")
  keytool -genkeypair -storetype PKCS12 -keystore "$keys/release.p12" -storepass:file "$keys/password" \
    -alias sea -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=TimeAtmosphere"
  chmod 600 "$keys/release.p12"
fi
"$bt/apksigner" sign --ks "$keys/release.p12" --ks-key-alias sea --ks-pass "file:$keys/password" --out dist/TimeAtmosphere-android.apk "$work/b.apk"
rm -f dist/TimeAtmosphere-android.apk.idsig
