#!/usr/bin/env bash
# Builds addons/exitinfo.aar, the small Android library that tells crash reports why
# the game closed last time (docs/INSIGHTS.md). Godot's Gradle build picks up every
# .aar in addons/. Needs a JDK and android.jar (Android 11 or newer):
#   tools/android/build_exitinfo.sh [path/to/android.jar]
# Without a path it uses the newest platform in $ANDROID_HOME.
set -euo pipefail
cd "$(dirname "$0")/../.."
src=tools/android/exitinfo
jar_path="${1:-$(ls -d "${ANDROID_HOME:?set ANDROID_HOME or pass android.jar}"/platforms/android-[0-9]*/android.jar | sort -V | tail -1)}"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
mkdir -p "$out/classes" "$out/aar" addons
javac -nowarn -source 8 -target 8 -Xlint:-options -cp "$jar_path" -d "$out/classes" $(find "$src/java" -name '*.java')
jar cf "$out/aar/classes.jar" -C "$out/classes" .
cp "$src/AndroidManifest.xml" "$src/proguard.txt" "$out/aar/"
touch "$out/aar/R.txt"
rm -f addons/exitinfo.aar
jar cMf addons/exitinfo.aar -C "$out/aar" .
echo "built addons/exitinfo.aar"
