#!/bin/bash
# Exercise the actual macOS PDF renderer and the Brother encoder without printing.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
mkdir -p build/swift-cache
xcrun swiftc -module-cache-path build/swift-cache scripts/test-page.swift -o build/test-page
build/test-page dist/test-page.pdf
for RESOLUTION in 600dpi 1200x600dpi; do
  PREFIX="build/test-$RESOLUTION"
  /usr/sbin/cupsfilter -p dist/Brother-HL-1210W.ppd \
    -i application/pdf -m application/vnd.cups-raster \
    -o PageSize=A4 -o "Resolution=$RESOLUTION" dist/test-page.pdf \
    > "$PREFIX.raster" 2> "$PREFIX-render.log"
  dist/rastertobrlaser 1 test 'Native driver verification' 1 '' "$PREFIX.raster" \
    > "$PREFIX.prn" 2> "$PREFIX-driver.log"
  [[ -s "$PREFIX.prn" ]]
  /usr/bin/grep -q '^PAGE: 1 1$' "$PREFIX-driver.log"
  /usr/bin/grep -a -q '@PJL EOJ' "$PREFIX.prn"
  echo "PASS: PDF → macOS raster → Brother print data ($RESOLUTION)"
done
