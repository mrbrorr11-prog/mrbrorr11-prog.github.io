#!/usr/bin/env bash
# Usage: ./build.sh https://YOURNAME.github.io
set -euo pipefail
URL="${1:?give your site URL}"; URL="${URL%/}"
ROOT="$(cd "$(dirname "$0")" && pwd)"
curl -fsS "$URL/manifest.webmanifest" >/dev/null || { echo "Site is not live yet"; exit 1; }
mkdir -p "$ROOT/android-app"; cd "$ROOT/android-app"
[ -f twa-manifest.json ] || bubblewrap init --manifest="$URL/manifest.webmanifest" --metaquest
node -e 'const f="twa-manifest.json",fs=require("fs"),j=JSON.parse(fs.readFileSync(f));j.isMetaQuest=true;j.horizonOSAppMode="immersive";fs.writeFileSync(f,JSON.stringify(j,null,2))'
bubblewrap update
bubblewrap build
PKG=$(node -p 'require("./twa-manifest.json").packageId')
KS=$(node -p 'require("./twa-manifest.json").signingKey.path')
AL=$(node -p 'require("./twa-manifest.json").signingKey.alias')
KT=$(find ~/.bubblewrap/jdk -path '*/bin/keytool' 2>/dev/null | head -1); KT="${KT:-keytool}"
echo "Enter your keystore password once more:"
read -rs PW; export PW
FP=$("$KT" -list -v -keystore "$KS" -alias "$AL" -storepass:env PW | grep -oE 'SHA256: [0-9A-F:]+' | head -1 | cut -d' ' -f2)
cat > "$ROOT/site/.well-known/assetlinks.json" <<JSON
[{"relation":["delegate_permission/common.handle_all_urls"],
  "target":{"namespace":"android_app","package_name":"$PKG","sha256_cert_fingerprints":["$FP"]}}]
JSON
echo "Done: android-app/app-release-signed.apk. Now upload assetlinks.json (see README)."
