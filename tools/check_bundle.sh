#!/usr/bin/env bash
# Checks a built Play bundle against the project: signature, package, version, target SDK,
# permissions and 16 KB alignment. Usage: tools/check_bundle.sh <file.aab>
# Needs BUNDLETOOL=/path/to/bundletool.jar, java, jarsigner, unzip and readelf.
set -euo pipefail
aab=$(realpath "$1")
cd "$(dirname "$0")/.."
bad=0

expect() {
  if [ "$2" = "$3" ]; then
    echo "ok    $1: $2"
  else
    echo "WRONG $1: got '$2', expected '$3'"
    bad=1
  fi
}

manifest() {
  java -jar "$BUNDLETOOL" dump manifest --bundle "$aab" "$@"
}

preset() {
  awk -v key="$1=" '/^name="Android Play"$/ { on = 1 } on && index($0, key) == 1 { sub(/^[^=]*=/, ""); gsub(/"/, ""); print; exit }' export_presets.cfg
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

verdict=unsigned
if jarsigner -verify "$aab" | grep -q '^jar verified'; then verdict=signed; fi
expect signature "$verdict" signed
echo "      certificate $(keytool -printcert -jarfile "$aab" | sed -n 's/^.*SHA256: //p' | head -1)"

expect package "$(manifest --xpath /manifest/@package)" "$(preset package/unique_name)"
expect "version name" "$(manifest --xpath /manifest/@android:versionName)" "$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)"
expect "version code" "$(manifest --xpath /manifest/@android:versionCode)" "$(preset version/code)"
expect "target SDK" "$(manifest --xpath /manifest/uses-sdk/@android:targetSdkVersion)" "$(preset gradle_build/target_sdk)"
echo "      min SDK $(manifest --xpath /manifest/uses-sdk/@android:minSdkVersion)"

manifest > "$tmp/manifest.xml"
if grep -q 'android:debuggable="true"' "$tmp/manifest.xml"; then debuggable=true; else debuggable=false; fi
expect debuggable "$debuggable" false
# AndroidX adds a private permission named after the package. It guards the app's own
# broadcasts and asks the player for nothing.
permissions=$(grep -o '<uses-permission[^>]*' "$tmp/manifest.xml" | sed 's/.*android:name="\([^"]*\)".*/\1/' \
  | grep -v "^$(preset package/unique_name)\.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION$" | sort -u | paste -sd' ' || true)
expect permissions "$permissions" android.permission.VIBRATE

unzip -q "$aab" 'base/lib/*' -d "$tmp"
libs=$(find "$tmp/base/lib" -path '*64*' -name '*.so' | sort)
expect "64-bit libraries present" "$([ -n "$libs" ] && echo yes || echo no)" yes
for lib in $libs; do
  small=$(readelf -lW "$lib" | awk '$1 == "LOAD" { print $NF }' | while read -r align; do
    if [ $((align)) -lt 16384 ]; then echo "$align"; fi
  done | paste -sd' ')
  expect "16 KB alignment ${lib#"$tmp"/base/lib/}" "${small:-16 KB}" "16 KB"
done

if [ "$bad" != 0 ]; then
  echo "Bundle check failed." >&2
  exit 1
fi
echo "Bundle check passed."
