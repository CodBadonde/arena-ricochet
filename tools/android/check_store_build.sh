#!/usr/bin/env bash
# Checks that an app bundle is fit for Google Play (D-090):
#   check_store_build.sh FILE.aab VERSION_CODE
set -euo pipefail
aab="$1"; code="$2"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
fail() { echo "::error::Store build: $1"; exit 1; }

curl -sSLf -o "$work/bundletool.jar" https://github.com/google/bundletool/releases/download/1.18.1/bundletool-all-1.18.1.jar
echo "675786493983787ffa11550bdb7c0715679a44e1643f3ff980a529e9c822595c  $work/bundletool.jar" | sha256sum -c --quiet
java -jar "$work/bundletool.jar" validate --bundle "$aab" > "$work/validate.txt" || fail "not a valid app bundle"
java -jar "$work/bundletool.jar" dump manifest --bundle "$aab" > "$work/manifest.xml"

grep -E '<manifest|<uses-sdk|<uses-permission' "$work/manifest.xml"
grep -q 'package="com.codbadonde.slamstones"' "$work/manifest.xml" || fail "wrong app ID"
grep -q "android:versionCode=\"$code\"" "$work/manifest.xml" || fail "wrong version code"
! grep -q 'android:debuggable="true"' "$work/manifest.xml" || fail "it is a debug build"
target="$(grep -o 'targetSdkVersion="[0-9]*"' "$work/manifest.xml" | grep -o '[0-9]*')"
[ "$target" -ge 36 ] || fail "Google wants Android 16 (API 36), this is $target"
# The data safety answers and the policy say what the app may do (docs/store)
allowed='INTERNET|VIBRATE|POST_NOTIFICATIONS|RECEIVE_BOOT_COMPLETED|ACCESS_NETWORK_STATE|ACCESS_WIFI_STATE'
extra="$(grep '<uses-permission' "$work/manifest.xml" | grep -vE "\"android\.permission\.($allowed)\"" || true)"
[ -z "$extra" ] || fail "new permission, update docs/store first: $extra"

# Switched off for the store: test tools and dollar prices (BuildInfo.is_store)
mkdir "$work/files"
unzip -q "$aab" '*project.binary' -d "$work/files"
settings="$(find "$work/files" -name project.binary)"
[ -n "$settings" ] || fail "no project settings inside"
python3 -c 'import re, sys; sys.exit(not re.search(rb"_custom_features.{0,24}store", open(sys.argv[1], "rb").read(), re.S))' "$settings" || fail "the store feature is missing"
! unzip -l "$aab" | grep -E 'ui_tour|\.keystore|\.jks|server\.key|google_client' || fail "a file that must not ship"

jarsigner -verify "$aab" > "$work/signed.txt" || fail "not signed"
grep -q 'jar verified' "$work/signed.txt" || fail "not signed"
ls -la "$aab"
echo "Store build is fine"
