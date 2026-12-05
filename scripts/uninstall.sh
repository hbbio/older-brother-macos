#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
export LC_ALL=C
[[ $EUID -eq 0 ]] || { echo 'Run: sudo ./scripts/uninstall.sh [queue-name]' >&2; exit 1; }
QUEUE="${1:-Brother_HL_1210W}"
DEST=/Library/Printers/BrotherHL1210W
PPD_GZ=/Library/Printers/PPDs/Contents/Resources/Brother-HL-1210W-brlaser.ppd.gz
for PPD in /private/etc/cups/ppd/*.ppd; do
  [[ -f "$PPD" ]] || continue
  if /usr/bin/grep -Fq "$DEST/filter/rastertobrlaser" "$PPD" && [[ "${PPD##*/}" != "$QUEUE.ppd" ]]; then
    echo "Remove the additional queue ${PPD##*/} in Printers & Scanners before uninstalling." >&2
    exit 1
  fi
done
if /usr/bin/lpstat -p "$QUEUE" >/dev/null 2>&1; then
  [[ -f "/private/etc/cups/ppd/$QUEUE.ppd" ]] && /usr/bin/grep -Fq "$DEST/filter/rastertobrlaser" "/private/etc/cups/ppd/$QUEUE.ppd" || {
    echo "Queue $QUEUE does not use this driver; refusing to remove it." >&2; exit 1;
  }
  [[ -z "$(/usr/bin/lpstat -W not-completed -o "$QUEUE")" ]] || {
    echo 'Finish or cancel outstanding HL-1210W jobs before uninstalling.' >&2; exit 1;
  }
  /usr/sbin/lpadmin -x "$QUEUE"
fi
for FILE in filter/rastertobrlaser Brother-HL-1210W.ppd COPYING UPSTREAM.md \
  source.tar.gz INSTALL.txt setup-printer.sh uninstall.sh; do
  /bin/rm -f "$DEST/$FILE"
done
/bin/rm -f "$PPD_GZ"
/bin/rmdir "$DEST/filter" "$DEST" 2>/dev/null || true
if /usr/sbin/pkgutil --pkg-info local.printer.brother-hl1210w >/dev/null 2>&1; then
  /usr/sbin/pkgutil --forget local.printer.brother-hl1210w
fi
echo "Removed queue $QUEUE (if present) and this driver."