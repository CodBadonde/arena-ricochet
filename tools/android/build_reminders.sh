#!/usr/bin/env bash
# Builds addons/reminders.aar, the small Android library behind the phone
# notifications (docs/ANDROID_BUILD.md). Godot's Gradle build picks up every .aar
# in addons/. Needs a JDK and android.jar:
#   tools/android/build_reminders.sh [path/to/android.jar]
# Without a path it uses the newest platform in $ANDROID_HOME.
set -euo pipefail
cd "$(dirname "$0")/../.."
src=tools/android/reminders
jar_path="${1:-$(ls -d "${ANDROID_HOME:?set ANDROID_HOME or pass android.jar}"/platforms/android-[0-9]*/android.jar | sort -V | tail -1)}"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
mkdir -p "$out/classes" "$out/aar" addons
javac -nowarn -source 8 -target 8 -Xlint:-options -cp "$jar_path" -d "$out/classes" $(find "$src/java" -name '*.java')
jar cf "$out/aar/classes.jar" -C "$out/classes" .
cp -r "$src/AndroidManifest.xml" "$src/proguard.txt" "$src/res" "$out/aar/"
echo "int drawable ic_reminder 0x0" > "$out/aar/R.txt"
rm -f addons/reminders.aar
jar cMf addons/reminders.aar -C "$out/aar" .
echo "built addons/reminders.aar"
