#!/usr/bin/env bash
# Checks the release signing secrets one by one and says which one is wrong.
# Prints no secret values. Usage: tools/check_upload_key.sh
#
# Reads KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_ALIAS and KEY_PASSWORD from the environment.
set -euo pipefail

# Certificate of the 1.0.0 APK. Only a build with this key updates that install.
FIRST_RELEASE_SHA256=2268d52b81ea621ded481047a625bcbf75ea0830a89813185d3d51520a7ad471

fail() {
  echo "::error::$1"
  exit 1
}

missing=()
for name in KEYSTORE_BASE64 KEYSTORE_PASSWORD KEY_ALIAS KEY_PASSWORD; do
  if [ -z "${!name:-}" ]; then missing+=("RELEASE_$name"); fi
done
if [ ${#missing[@]} -gt 0 ]; then fail "Missing secrets: ${missing[*]}"; fi
export KEYSTORE_PASSWORD KEY_PASSWORD

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ks="$tmp/key"
base64 -d <<< "$KEYSTORE_BASE64" > "$ks" 2> /dev/null \
  || fail "RELEASE_KEYSTORE_BASE64 is not valid base64 text"
case "$(head -c 4 "$ks" | od -An -tx1 | tr -d ' \n')" in
  feedfeed | 30*) ;;
  *) fail "RELEASE_KEYSTORE_BASE64 does not decode to a keystore file" ;;
esac
opens() {
  TRY=$1 keytool -list -keystore "$ks" -storepass:env TRY > /dev/null 2>&1
}
raw_password=$KEYSTORE_PASSWORD
# Carry on with the trimmed values, so one run also shows whether they are right.
padded=()
for name in KEYSTORE_PASSWORD KEY_ALIAS KEY_PASSWORD; do
  value=${!name}
  value=${value#"${value%%[![:space:]]*}"}
  value=${value%"${value##*[![:space:]]}"}
  if [ "$value" != "${!name}" ]; then
    padded+=("RELEASE_$name")
    printf -v "$name" '%s' "$value"
  fi
done
if [ ${#padded[@]} -gt 0 ]; then
  echo "::error::These secrets start or end with a space or line break: ${padded[*]}"
fi
if ! reason=$(keytool -list -keystore "$ks" -storepass:env KEYSTORE_PASSWORD 2>&1); then
  if grep -qi 'password was incorrect' <<< "$reason"; then
    if opens "$raw_password"; then
      fail "The keystore password really has a space at its start or end. The bundle build can't use it"
    fi
    if opens "$KEY_PASSWORD"; then
      fail "RELEASE_KEYSTORE_PASSWORD is wrong, but RELEASE_KEY_PASSWORD opens the keystore: use that value for both"
    fi
    fail "RELEASE_KEYSTORE_PASSWORD is wrong: the keystore file is readable, but this password does not open it"
  fi
  fail "RELEASE_KEYSTORE_BASE64 is damaged or cut off: the keystore file can't be read"
fi
keytool -list -keystore "$ks" -storepass:env KEYSTORE_PASSWORD -alias "$KEY_ALIAS" > /dev/null 2>&1 \
  || fail "RELEASE_KEY_ALIAS is not in the keystore"
# The bundle build has one password setting, so the key must open with the keystore password.
keytool -importkeystore -noprompt -srckeystore "$ks" -srcstorepass:env KEYSTORE_PASSWORD \
  -srcalias "$KEY_ALIAS" -srckeypass:env KEYSTORE_PASSWORD \
  -destkeystore "$tmp/copy" -deststoretype PKCS12 -deststorepass:env KEYSTORE_PASSWORD > /dev/null 2>&1 \
  || fail "The key has its own password. The bundle build needs the key and keystore passwords to be the same"
if [ "$KEY_PASSWORD" != "$KEYSTORE_PASSWORD" ]; then
  fail "RELEASE_KEY_PASSWORD is wrong: the key opens with the keystore password"
fi
if [ ${#padded[@]} -gt 0 ]; then
  echo "::error::Without the extra space or line break, all four signing secrets work."
else
  echo "All four signing secrets work."
fi

sha=$(keytool -exportcert -keystore "$ks" -storepass:env KEYSTORE_PASSWORD -alias "$KEY_ALIAS" 2> /dev/null | sha256sum | cut -d' ' -f1)
echo "Certificate SHA-256: $sha"
if [ "$sha" = "$FIRST_RELEASE_SHA256" ]; then
  echo "Same key as the 1.0.0 release."
else
  echo "::warning::This is not the key that signed 1.0.0, so installed 1.0.0 copies can't update to this build."
fi
if [ ${#padded[@]} -gt 0 ]; then exit 1; fi
