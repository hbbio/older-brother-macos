#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Can be sourced by the tests without accessing CUPS or requiring root.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
export LC_ALL=C
DRIVER_DIR=/Library/Printers/BrotherHL1210W
QUEUE=Brother_HL_1210W

usb_devices() { /usr/libexec/cups/backend/usb; }
queue_devices() { /usr/bin/lpstat -v; }
scheduler_running() { [[ "$(/usr/bin/lpstat -r 2>/dev/null)" == 'scheduler is running' ]]; }
add_queue() {
  /usr/sbin/lpadmin -p "$QUEUE" -E -v "$1" \
    -P "$DRIVER_DIR/Brother-HL-1210W.ppd" \
    -D 'Brother HL-1210W' -L 'USB' \
    -o printer-is-shared=false -o printer-error-policy=stop-printer \
    -o PageSize=A4 -o Resolution=600dpi
}

setup_printer() {
  local automatic=false uri='' devices='' uris='' count=0 queues='' existing=''
  if [[ "${1:-}" == --auto ]]; then
    automatic=true
    shift
  fi
  if [[ $# -gt 1 ]]; then
    echo 'Usage: setup-printer.sh [--auto] [USB-URI]' >&2
    return 1
  fi
  uri="${1:-}"
  if [[ -z "$uri" ]]; then
    if ! devices="$(usb_devices)"; then
      echo 'USB discovery failed. Connect the printer and run setup-printer.sh again.' >&2
      return 1
    fi
    uris="$(printf '%s\n' "$devices" | /usr/bin/awk \
      '$1 == "direct" && $2 ~ /^usb:\/\/Brother\/HL-1210W%20series\?serial=/ {print $2}' \
      | /usr/bin/sort -u)"
    if [[ -n "$uris" ]]; then
      count="$(printf '%s\n' "$uris" | /usr/bin/awk 'END {print NR}')"
    fi
    if [[ "$count" -ne 1 ]]; then
      echo "Found $count HL-1210W printers. Connect exactly one and run:"
      echo "sudo $DRIVER_DIR/setup-printer.sh"
      if $automatic; then return 0; else return 1; fi
    fi
    uri="$uris"
  fi
  if [[ "$uri" != usb://Brother/HL-1210W%20series\?serial=?* || "$uri" == *[[:space:]]* ]]; then
    echo 'Expected an HL-1210W USB URI with a serial number.' >&2
    return 1
  fi
  # No queues is a normal first-install condition: lpstat can return 1 here.
  # Query the scheduler first so communication errors never look like an empty list.
  if ! scheduler_running; then
    echo 'The macOS print service is unavailable. Run setup-printer.sh again later.' >&2
    return 1
  fi
  queues="$(queue_devices 2>/dev/null)" || {
    if [[ -n "$queues" ]]; then
      echo 'Could not read existing printer queues.' >&2
      return 1
    fi
  }
  existing="$(printf '%s\n' "$queues" | /usr/bin/awk -v uri="$uri" \
    'index($0, ": ") {s = index($0, ": "); if (substr($0, s+2) == uri) print $3}' \
    | /usr/bin/sed 's/:$//')"
  if [[ -n "$existing" ]]; then
    echo "This USB printer already has a queue: $existing. Its settings are preserved."
    echo 'If that queue uses a different driver, select the brlaser HL-1210W driver in Printers & Scanners.'
    return 0
  fi
  if printf '%s\n' "$queues" | /usr/bin/grep -Fq "device for $QUEUE:"; then
    echo "Queue $QUEUE belongs to another device. It has not been changed." >&2
    echo 'Use Printers & Scanners to add this printer under a different name.' >&2
    if $automatic; then return 0; else return 1; fi
  fi
  add_queue "$uri" || return 1
  echo 'Ready. Select Brother HL-1210W in the macOS print dialog.'
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  [[ $EUID -eq 0 ]] || { echo "Run: sudo $0 [USB-URI]" >&2; exit 1; }
  [[ -x "$DRIVER_DIR/filter/rastertobrlaser" && -f "$DRIVER_DIR/Brother-HL-1210W.ppd" ]] || {
    echo 'Install the Brother HL-1210W package first.' >&2; exit 1;
  }
  setup_printer "$@"
fi
