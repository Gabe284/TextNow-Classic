#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
docker build -t textnow-classic-build -f docker/Dockerfile .
docker run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp/textnow-classic-home \
  -v "$ROOT:/work" -w /work/packages/textnowclassic \
  textnow-classic-build bash -lc 'mkdir -p "$HOME/.cache/clang/ModuleCache" && make clean package FINALPACKAGE=1'
mkdir -p "$ROOT/dist/ipa/Payload"
APP="$ROOT/packages/textnowclassic/.theos/_/Applications/TextNowClassic.app"
test -d "$APP"
cp -a "$APP" "$ROOT/dist/ipa/Payload/"
(cd "$ROOT/dist/ipa" && zip -qry "$ROOT/dist/TextNowClassic-armv7-unsigned.ipa" Payload)
echo "Created $ROOT/dist/TextNowClassic-armv7-unsigned.ipa"
