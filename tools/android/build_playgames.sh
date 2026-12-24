#!/usr/bin/env bash
# Builds addons/playgames.aar, the small Android library behind Google Play
# sign-in (docs/GOOGLE_SIGN_IN.md). Needs a JDK, Gradle and the internet.
#   tools/android/build_playgames.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
src=tools/android/playgames
# Google's project id is the number the client id starts with
client="$(sed -n 's/^const CLIENT_ID: String = "\(.*\)"$/\1/p' scripts/autoload/google_play.gd)"
project="${client%%-*}"
if [ -n "$client" ] && ! [[ "$client" =~ ^[0-9]+-[a-z0-9]+\.apps\.googleusercontent\.com$ ]]; then
  echo "GooglePlay.CLIENT_ID doesn't look like a Google client id: $client" >&2; exit 1
fi
gradle -p "$src" jar --console=plain -q
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
mkdir -p "$out/res/values" addons
cp "$src/build/libs/classes.jar" "$src/AndroidManifest.xml" "$src/proguard.txt" "$out/"
echo "<resources><string name=\"game_services_project_id\" translatable=\"false\">$project</string></resources>" > "$out/res/values/playgames.xml"
echo "int string game_services_project_id 0x0" > "$out/R.txt"
rm -f addons/playgames.aar
jar cMf addons/playgames.aar -C "$out" .
echo "built addons/playgames.aar (Google project: ${project:-not set yet, sign-in stays off})"
