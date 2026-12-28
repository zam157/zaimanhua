#!/usr/bin/env bash
set -euo pipefail
umask 077
: "${ZAI_KEYSTORE_BASE64:?Missing ZAI_KEYSTORE_BASE64}"
: "${ZAI_STORE_PASSWORD:?Missing ZAI_STORE_PASSWORD}"
: "${ZAI_KEY_ALIAS:?Missing ZAI_KEY_ALIAS}"
: "${ZAI_KEY_PASSWORD:?Missing ZAI_KEY_PASSWORD}"

tools=$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)
store=$(mktemp "$RUNNER_TEMP/zaix.XXXXXX")
trap 'rm -f -- "$store"' EXIT
printf '%s' "$ZAI_KEYSTORE_BASE64" | tr -d '\r\n' | base64 --decode > "$store"
unset ZAI_KEYSTORE_BASE64
apk=ZAI-X-android.apk
"$tools/apksigner" sign --ks "$store" --ks-type PKCS12 --ks-key-alias "$ZAI_KEY_ALIAS" \
  --ks-pass env:ZAI_STORE_PASSWORD --key-pass env:ZAI_KEY_PASSWORD \
  --v4-signing-enabled false --out "$apk" build/app/outputs/flutter-apk/app-release.apk
# Build Tools 37 labels the signing scheme (e.g. "V3.0 Signer:") instead
# of numbering signers. Require one unambiguous signing certificate.
cert=$("$tools/apksigner" verify --print-certs "$apk" |
  sed -En 's/^(Signer #[0-9]+|V[0-9]+(\.[0-9]+)? Signer:) certificate SHA-256 digest: ([[:xdigit:]]{64})\r?$/\3/p')
[[ -n "$cert" ]] ||
  { echo "Cannot parse signing certificate SHA-256 with $tools/apksigner" >&2; exit 1; }
[[ "$cert" == '41978be3aad47d729332caa7116804d1b7f068e13ff7d349a21bd470eae2c609' ]] ||
  { echo 'Unexpected Android signing certificate' >&2; exit 1; }
info=$("$tools/aapt" dump badging "$apk")
abis=$(jar tf "$apk" | awk -F/ '$1 == "lib" && $3 ~ /\.so\r?$/ {print $2}' | sort -u)
[[ "$abis" == 'arm64-v8a' ]] ||
  { echo 'Expected an arm64-v8a-only APK' >&2; exit 1; }
[[ "$info" == "package: name='io.github.zam157.zaix' versionCode='$VERSION_CODE' versionName='$VERSION_NAME' "* &&
   "$info" != *application-debuggable* ]] ||
  { echo 'Unexpected Android application ID, version or debug flag' >&2; exit 1; }
