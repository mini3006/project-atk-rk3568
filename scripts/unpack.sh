#!/usr/bin/env bash
set -euo pipefail
: "${SDK_KEY:?Missing ATK_SDK_KEY}"
export -n SDK_KEY
cd /work
mkdir encrypted
cd encrypted
base="https://github.com/$GITHUB_REPOSITORY/releases/download/sdk-1.3.0-encrypted"
export base
curl -fsSL --retry 5 "$base/SDK.sha256" -o SDK.sha256
echo 'bc05d77493579071d6215511c7e8b9b6ccfa7847069389d82a683276f37cee10  SDK.sha256' | sha256sum -c -
awk '{print $2}' SDK.sha256 | xargs -P 5 -n 1 bash -ec 'curl -fsSL --retry 5 --retry-all-errors "$base/$1" -o "$1"' fetch
sha256sum -c SDK.sha256
cat atk-sdk.zst.gpg.??? | gpg --batch --no-symkey-cache --pinentry-mode loopback --passphrase-fd 3 --decrypt 3<<<"$SDK_KEY" | zstd -dc | tar -xf - -C /work
unset SDK_KEY
rm -f atk-sdk.zst.gpg.???
test -x /work/sdk/build.sh
