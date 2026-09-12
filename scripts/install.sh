#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST=/Library/Printers/BrotherHL1210W
QUEUE=Brother_HL_1210W
if [[ $EUID -ne 0 ]]; then
  echo 'Run: sudo ./scripts/install.sh [usb://Brother/HL-1210W%20series?serial=...]' >&2
  exit 1
fi
[[ -x "$ROOT/dist/rastertobrlaser" && -f "$ROOT/dist/Brother-HL-1210W.ppd" ]] || {
  echo 'Run ./scripts/build.sh first.' >&2; exit 1;
}
/usr/bin/codesign --verify --strict "$ROOT/dist/rastertobrlaser"
/usr/bin/cupstestppd -I filters -q "$ROOT/dist/Brother-HL-1210W.ppd"
URI="${1:-}"
if [[ -z "$URI" ]]; then
  URI="$(/usr/libexec/cups/backend/usb | /usr/bin/awk '$2 ~ /^usb:\/\/Brother\/HL-1210W%20series\?/ {print $2}')"
fi
if [[ "$URI" != usb://Brother/HL-1210W%20series\?serial=* || "$URI" == *$'\n'* ]]; then
  echo 'Connect and power on exactly one HL-1210W, or pass its USB URI explicitly.' >&2
  exit 1
fi
if /usr/bin/lpstat -p "$QUEUE" >/dev/null 2>&1; then
  EXISTING="$(/usr/bin/lpstat -v "$QUEUE")"
  [[ "$EXISTING" == *": $URI" ]] || {
    echo "Queue $QUEUE already exists with another device; refusing to overwrite it." >&2; exit 1;
  }
  [[ -z "$(/usr/bin/lpstat -W not-completed -o "$QUEUE")" ]] || {
    echo 'Finish or cancel outstanding HL-1210W jobs before reinstalling.' >&2; exit 1;
  }
fi
/usr/bin/install -d -o root -g wheel -m 755 "$DEST" "$DEST/filter"
/usr/bin/install -o root -g wheel -m 755 "$ROOT/dist/rastertobrlaser" "$DEST/filter/rastertobrlaser"
/usr/bin/install -o root -g wheel -m 644 "$ROOT/dist/Brother-HL-1210W.ppd" "$DEST/Brother-HL-1210W.ppd"
/usr/bin/install -o root -g wheel -m 644 "$ROOT/vendor/brlaser/COPYING" "$DEST/COPYING"
/usr/bin/install -o root -g wheel -m 644 "$ROOT/UPSTREAM.md" "$DEST/UPSTREAM.md"
/usr/bin/cupstestppd -q "$DEST/Brother-HL-1210W.ppd"
/usr/sbin/lpadmin -p "$QUEUE" -E -v "$URI" \
  -P "$DEST/Brother-HL-1210W.ppd" \
  -D 'Brother HL-1210W' -L 'USB' \
  -o printer-is-shared=false -o printer-error-policy=stop-printer \
  -o PageSize=A4 -o Resolution=600dpi
/usr/bin/lpstat -p "$QUEUE" -v "$QUEUE"
echo 'Installed. Choose Brother HL-1210W in any macOS print dialog.'
