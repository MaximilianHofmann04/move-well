#!/usr/bin/env bash
# Lädt MediaPipe tasks-vision und das Pose-Modell nach app/web/mediapipe/vendor/ (specs/08-bewegungsfeedback.md, Abschnitt 3).
# Feste Versionen, Prüfsummen werden geprüft. Die Dateien stehen wegen ihrer Größe nicht im Repo (.gitignore).
# Aufruf aus dem Repo-Wurzelverzeichnis: tools/fetch_mediapipe.sh
set -euo pipefail

VERSION=1.1.1
PKG="https://registry.npmjs.org/@mediapipe/tasks-vision/-/tasks-vision-${VERSION}.tgz"
MODEL="https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_lite/float16/1/pose_landmarker_lite.task"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/app/web/mediapipe/vendor"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

curl -fsSL -o "$TMP/pkg.tgz" "$PKG"
tar xzf "$TMP/pkg.tgz" -C "$TMP"
curl -fsSL -o "$TMP/pose_landmarker_lite.task" "$MODEL"

mkdir -p "$OUT/wasm"
cp "$TMP/package/vision_bundle.mjs" "$OUT/"
cp "$TMP/package/wasm/vision_wasm_internal.js" "$TMP/package/wasm/vision_wasm_internal.wasm" \
   "$TMP/package/wasm/vision_wasm_nosimd_internal.js" "$TMP/package/wasm/vision_wasm_nosimd_internal.wasm" "$OUT/wasm/"
cp "$TMP/pose_landmarker_lite.task" "$OUT/"

cd "$OUT"
shasum -a 256 -c <<'SUMS'
a84921e02321e582484c1f8126d344b5f33b791fa09c640a52e20ee8632068f1  vision_bundle.mjs
6522286aa32dd93eff17c3da002b0649516f87abfec7a80b5bfe5c9625caa5f8  wasm/vision_wasm_internal.js
0e101a010e262ef8e78f22e3c95b60a9705fd06962753c9acd6356d9fb56b7bd  wasm/vision_wasm_internal.wasm
942654dbdcebce08ea039af23d18e58bebf23c8607d74023d2df7071c8a7b638  wasm/vision_wasm_nosimd_internal.js
c9b1b69bb87baf9e529254d8559dcbcf4c5a9c0eda84f56a12f17d675335ec9c  wasm/vision_wasm_nosimd_internal.wasm
59929e1d1ee95287735ddd833b19cf4ac46d29bc7afddbbf6753c459690d574a  pose_landmarker_lite.task
SUMS
echo "MediaPipe ${VERSION} und Modell liegen in $OUT"
