#!/usr/bin/env bash
# Checks the release signing secrets one by one and says which one is wrong.
# Prints no secret values. Usage: tools/check_upload_key.sh [copy.p12]
#
# Reads KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_ALIAS and KEY_PASSWORD from the environment.
# Each password and the alias is tried as saved, then without spaces or line breaks around it.
# With a file name, it also writes a copy of the key there for the build tools: alias
# "upload", password from COPY_PASSWORD. The build can then sign whatever the original
# passwords look like. The key and certificate stay the same.
set -euo pipefail

# Certificate of the 1.0.0 APK. Only a build with this key updates that install.
FIRST_RELEASE_SHA256=2268d52b81ea621ded481047a625bcbf75ea0830a89813185d3d51520a7ad471

copy=${1:-}

fail() {
  echo "::error::$1"
  exit 1
}

trim() {
  local v=${1#"${1%%[![:space:]]*}"}
  printf '%s' "${v%"${v##*[![:space:]]}"}"
}

missing=()
for name in KEYSTORE_BASE64 KEYSTORE_PASSWORD KEY_ALIAS KEY_PASSWORD; do
  if [ -z "${!name:-}" ]; then missing+=("RELEASE_$name"); fi
done
if [ ${#missing[@]} -gt 0 ]; then fail "Missing secrets: ${missing[*]}"; fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ks="$tmp/key"
base64 -d <<< "$KEYSTORE_BASE64" > "$ks" 2> /dev/null \
  || fail "RELEASE_KEYSTORE_BASE64 is not valid base64 text"
case "$(head -c 4 "$ks" | od -An -tx1 | tr -d ' \n')" in
  feedfeed | 30*) ;;
  *) fail "RELEASE_KEYSTORE_BASE64 does not decode to a keystore file" ;;
esac

export STORE_PASS=
found=
for value in "$KEYSTORE_PASSWORD" "$(trim "$KEYSTORE_PASSWORD")"; do
  STORE_PASS=$value
  if reason=$(keytool -list -keystore "$ks" -storepass:env STORE_PASS 2>&1); then
    found=1
    break
  fi
done
if [ -z "$found" ]; then
  if grep -qi 'password was incorrect' <<< "$reason"; then
    fail "RELEASE_KEYSTORE_PASSWORD is wrong: the keystore file is readable, but this password does not open it"
  fi
  fail "RELEASE_KEYSTORE_BASE64 is damaged or cut off: the keystore file can't be read"
fi

alias=
for value in "$KEY_ALIAS" "$(trim "$KEY_ALIAS")"; do
  if keytool -list -keystore "$ks" -storepass:env STORE_PASS -alias "$value" > /dev/null 2>&1; then
    alias=$value
    break
  fi
done
if [ -z "$alias" ]; then fail "RELEASE_KEY_ALIAS is not in the keystore"; fi

export KEY_PASS= COPY_PASSWORD=${COPY_PASSWORD:-not-kept}
found=
for value in "$KEY_PASSWORD" "$(trim "$KEY_PASSWORD")"; do
  KEY_PASS=$value
  rm -f "$tmp/copy"
  if keytool -importkeystore -noprompt -srckeystore "$ks" -srcstorepass:env STORE_PASS \
    -srcalias "$alias" -srckeypass:env KEY_PASS -destkeystore "$tmp/copy" -deststoretype PKCS12 \
    -deststorepass:env COPY_PASSWORD -destkeypass:env COPY_PASSWORD -destalias upload > /dev/null 2>&1; then
    found=1
    break
  fi
done
if [ -z "$found" ]; then fail "RELEASE_KEY_PASSWORD does not open the key"; fi
echo "All four signing secrets work."

sha=$(keytool -exportcert -keystore "$tmp/copy" -storepass:env COPY_PASSWORD -alias upload 2> /dev/null | sha256sum | cut -d' ' -f1)
echo "Certificate SHA-256: $sha"
if [ "$sha" = "$FIRST_RELEASE_SHA256" ]; then
  echo "Same key as the 1.0.0 release."
else
  echo "::warning::This is not the key that signed 1.0.0, so installed 1.0.0 copies can't update to this build."
fi

if [ -n "$copy" ]; then
  install -m 600 "$tmp/copy" "$copy"
fi
