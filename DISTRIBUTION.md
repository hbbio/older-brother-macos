# Building a distributable macOS installer

Run `./scripts/package.sh` on an Apple silicon Mac with Xcode/Command Line Tools,
CMake, and Python 3. This builds and tests the driver, packages it using Apple's
`pkgbuild` and `productbuild`, inspects the completed archive, and writes:

```text
dist/releases/1.0.0/
  Brother-HL-1210W-1.0.0-arm64.pkg
  Brother-HL-1210W-1.0.0-source.tar.gz
  INSTALL.txt
  BUILD-INFO.txt
  SHA256SUMS.txt
```

The package version comes from `VERSION`; bump it for subsequent public releases.
Use the stable receipt identifier `local.printer.brother-hl1210w` for upgrades.
Building a package does not install it, change queues, or print a page.

Publish the exact `.pkg` and its SHA-256 through a trusted release page. The other
files are ready to publish alongside it. Rebuilding can change the package hash,
so generate and publish checksums from the final release bytes. The build does
not require an Apple Developer membership or access to signing certificates.

## Installation behavior

- Standard macOS Installer interface, administrator authorization, startup disk only.
- Requires arm64 hardware and macOS 11.0 or newer; uses legacy payload compression
  so packaging on a newer Mac does not require a newer installer format.
- Installs the native filter under `/Library/Printers/BrotherHL1210W/` and the PPD
  in the standard system driver catalog for **Select Software**.
- Detects the destination Mac's USB serial number. Adds a queue only when exactly
  one HL-1210W is attached and no queue already targets that USB device.
- Preserves existing queues, their settings, and the default printer. No printer
  attached is a successful driver installation; a setup helper is installed.
- Prevents upgrades while outstanding jobs use the driver. No background service,
  restart, internet connection, Rosetta, or Homebrew runtime dependency is needed.

Users approve this individual unsigned installer through **Privacy & Security →
Open Anyway**, following [Apple's instructions](https://support.apple.com/102445).
The executable inside is ad-hoc signed, as required for native Apple silicon
execution; the `.pkg` has no Developer ID signature and is not notarized.

## Source distribution

The complete corresponding source, license, tests, and build/install scripts are
embedded as `source.tar.gz` inside the package and installed beside the filter.
The same source archive is available separately. This accompanies the binary
with source instead of relying on a future source offer or an upstream URL.
Keep the embedded source and license in redistributed copies; consult the
[GPLv2 source distribution terms](https://www.gnu.org/licenses/old-licenses/gpl-2.0.html).
The local packaging code is also released under GPL-2.0-or-later; see `LICENSE`.

## Validation scope

The pipeline tests USB selection, no-printer installation, multiple devices,
queue-name collisions, existing-queue preservation, and setup failures using
stubbed CUPS commands. It inspects the actual package's architecture, minimum OS,
system-only dynamic libraries, signature, PPD, ownership, scripts, and exact
correspondence of the source archive to the build inputs.

Native USB printing was physically verified on macOS 26.6.2. The executable
targets macOS 11.0, but other macOS versions and every M-series model have not
been individually tested. Future macOS must retain the CUPS raster-driver API.
The downloaded-package Gatekeeper approval flow needs a recipient Mac to verify
as a fresh download; a locally generated package is not automatically quarantined.
