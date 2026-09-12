#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]] || {
  echo 'This build targets Apple silicon Macs.' >&2; exit 1;
}
cmake -S vendor/brlaser -B build/brlaser \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=11.0 \
  -DCUPS_SERVER_BIN=/Library/Printers/BrotherHL1210W \
  -DCUPS_DATA_DIR=/Library/Printers/BrotherHL1210W
cmake --build build/brlaser --parallel 4
ctest --test-dir build/brlaser --output-on-failure
mkdir -p dist build/ppd
/usr/bin/ppdc -l en -d build/ppd build/brlaser/brlaser.drv
sed 's@33 rastertobrlaser@33 /Library/Printers/BrotherHL1210W/filter/rastertobrlaser@' \
  build/ppd/br1210.ppd > dist/Brother-HL-1210W.ppd
cp build/brlaser/rastertobrlaser dist/rastertobrlaser
chmod 755 dist/rastertobrlaser
/usr/bin/codesign --force --sign - --identifier local.printer.brlaser dist/rastertobrlaser
/usr/bin/codesign --verify --strict dist/rastertobrlaser
/usr/bin/cupstestppd -I filters dist/Brother-HL-1210W.ppd
/usr/bin/otool -L dist/rastertobrlaser
echo 'Built dist/rastertobrlaser and dist/Brother-HL-1210W.ppd.'
