#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST=/Library/Printers/BrotherHL1210W
PPD_CATALOG=/Library/Printers/PPDs/Contents/Resources
PPD_GZ="$PPD_CATALOG/Brother-HL-1210W-brlaser.ppd.gz"
QUEUE=Brother_HL_1210W
if [[ $EUID -ne 0 ]]; then
  echo 'Run: sudo ./scripts/install.sh [usb://... | dnssd://... | ipp://...]' >&2
  exit 1
fi
[[ -x "$ROOT/dist/rastertobrlaser" && -f "$ROOT/dist/Brother-HL-1210W.ppd" ]] || {
  echo 'Run ./scripts/build.sh first.' >&2; exit 1;
}
/usr/bin/codesign --verify --strict "$ROOT/dist/rastertobrlaser"
/usr/bin/cupstestppd -I filters -q "$ROOT/dist/Brother-HL-1210W.ppd"

URI="${1:-}"
if [[ -n "$URI" ]]; then
  if [[ ( "$URI" != usb://Brother/HL-1210W%20series\?serial=* && "$URI" != dnssd://* && "$URI" != ipp://* ) || "$URI" == *[[:space:]]* ]]; then
    echo 'Pass a valid usb://, dnssd://, or ipp:// URI (or omit URI to install the driver only).' >&2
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
fi

/usr/bin/install -d -o root -g wheel -m 755 "$DEST" "$DEST/filter" "$PPD_CATALOG"
/usr/bin/install -o root -g wheel -m 755 "$ROOT/dist/rastertobrlaser" "$DEST/filter/rastertobrlaser"
/usr/bin/install -o root -g wheel -m 644 "$ROOT/dist/Brother-HL-1210W.ppd" "$DEST/Brother-HL-1210W.ppd"
/usr/bin/install -o root -g wheel -m 644 "$ROOT/vendor/brlaser/COPYING" "$DEST/COPYING"
/usr/bin/install -o root -g wheel -m 644 "$ROOT/UPSTREAM.md" "$DEST/UPSTREAM.md"
/usr/bin/gzip -n -c "$DEST/Brother-HL-1210W.ppd" > "$PPD_GZ"
/usr/sbin/chown root:wheel "$PPD_GZ"
/bin/chmod 644 "$PPD_GZ"
/usr/bin/cupstestppd -q "$DEST/Brother-HL-1210W.ppd"

if [[ -n "$URI" ]]; then
  /usr/sbin/lpadmin -p "$QUEUE" -E -v "$URI" \
    -P "$DEST/Brother-HL-1210W.ppd" \
    -D 'Brother HL-1210W' -L 'Network/USB' \
    -o printer-is-shared=false -o printer-error-policy=stop-printer \
    -o PageSize=A4 -o Resolution=600dpi
  /usr/bin/lpstat -p "$QUEUE" -v "$QUEUE"
  echo 'Installed driver and configured queue. Select Brother HL-1210W in any macOS print dialog or Add Printer -> Select Software.'
else
  echo 'Installed driver only (no queue created). Add the printer in System Settings -> Printers & Scanners or pass a URI to install.sh.'
fi