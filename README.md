# Brother HL-1210W on Apple silicon macOS

A native printer driver built from the maintained **brlaser 6.2.8** sources for the **Brother HL-1210W** on Apple silicon macOS. It appears as **Brother HL-1210W** in standard macOS print dialogs and supports both **Bonjour / network (`dnssd://` and `ipp://`)** and **USB (`usb://`)** queues. The driver supports A4/Letter and other paper sizes, 600 dpi, HQ1200, toner saving, and toner density adjustment. The printer does not have automatic duplex hardware.

Verified on this Apple silicon Mac running macOS 26.6.2 on 2026-09-11: all four upstream test suites passed, PDF conversion passed at 600 dpi and HQ1200, and a 600 dpi test page printed successfully through the installed macOS queue. The user confirmed the physical output works. HQ1200 has been validated through software conversion but has not yet been checked on paper.

```mermaid
flowchart LR
    A[macOS app / PDF] --> B[macOS print queue]
    B --> C[Apple PDF rasterizer]
    C --> D[Native arm64 brlaser filter]
    D --> E[Apple USB or network backend]
    E --> F[Brother HL-1210W]
```

The upstream C++ encoder compiles directly against Apple's CUPS libraries. Apple Container, Linux, Rosetta, Homebrew runtime libraries, and a background bridge are unnecessary. Reusing the upstream encoder preserves its tested compression and printer protocol. This is a native build, not a Swift rewrite.

## Distributable installer

An unsigned installer for other Apple silicon Macs can be built with:

```sh
./scripts/package.sh
```

Release files, including the `.pkg`, complete source, installation instructions, and SHA-256 checksums, are written to `dist/releases/1.0.0/`. The package includes the source archive and needs no developer tools on the destination Mac. See [distribution details](DISTRIBUTION.md) for build requirements and validation.

The package can be installed before connecting the printer and includes a driver entry for **Printers & Scanners → Add Printer → Select Software**.

## Build and install from source

Build prerequisites: Apple silicon macOS, Xcode or Command Line Tools, and CMake. There are no downloads during the build; the pinned source is in `vendor/brlaser`.

```sh
./scripts/build.sh
./scripts/verify.sh
sudo ./scripts/install.sh
```

The build runs the four upstream test suites, validates the generated PPD, and ad-hoc signs the arm64 executable. Verification renders a generated PDF through Apple's actual print rasterizer and the driver at both supported resolutions. It does not print anything.

Running `sudo ./scripts/install.sh` with no URI argument installs the driver files and PPD catalog entry (`/Library/Printers/PPDs/Contents/Resources/Brother-HL-1210W-brlaser.ppd.gz`) without creating a queue, so you can add the printer in **Printers & Scanners → Add Printer → Select Software**. Passing a `dnssd://`, `ipp://`, or `usb://` URI installs the driver and creates or updates the `Brother_HL_1210W` queue:

```sh
sudo ./scripts/install.sh "dnssd://Brother%20HL-1210W%20series._pdl-datastream._tcp.local./?uuid=e3248000-80ce-11db-8000-08f97e461bf1"
```

Installation needs administrator privileges because CUPS requires the executable to be installed securely in `/Library/Printers`. The installer does not change the default printer, other queues, or network printer sharing. Its default paper is A4 and resolution is 600 dpi.

The source installer places files in `/Library/Printers/BrotherHL1210W/` and `/Library/Printers/PPDs/Contents/Resources/` plus the queue configuration that macOS manages. Printing continues to work after reboot and after closing this project; no login item or background process is installed.

## Print and inspect

Choose **Brother HL-1210W** in an application's print dialog, or:

```sh
lp -d Brother_HL_1210W dist/test-page.pdf
lpstat -p Brother_HL_1210W -v Brother_HL_1210W
lpstat -W not-completed -o Brother_HL_1210W
lpoptions -p Brother_HL_1210W -l
```

Print a document in HQ1200 mode:

```sh
lp -d Brother_HL_1210W -o Resolution=1200x600dpi document.pdf
```

If a USB, network, or printer error pauses the queue, check the connection, power, or paper condition and resume it in Print Center, or run `cupsenable Brother_HL_1210W`. macOS's CUPS error log is `/var/log/cups/error_log`.

## Remove

```sh
sudo ./scripts/uninstall.sh
```

Finish or cancel outstanding jobs before uninstalling. This removes the queue (if present), driver files in `/Library/Printers/BrotherHL1210W/`, and the catalog entry in `/Library/Printers/PPDs/Contents/Resources/`.

## Sources and scope

- [Maintained brlaser source and supported printers](https://github.com/Owl-Maintain/brlaser)
- [Apple's CUPS raster API](https://apple.github.io/cups/doc/api-raster.html)
- [CUPS raster driver integration](https://www.cups.org/doc/raster-driver.html)
- [Exact source revision and license](UPSTREAM.md)

The implementation uses the CUPS raster-driver interface available on this Mac (macOS 26.6.2). CUPS labels legacy printer drivers deprecated, so a future macOS that removes that interface would require an IPP printer application or the original Linux-container bridge approach.