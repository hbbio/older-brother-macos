#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail
umask 022
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
VERSION="$(cat VERSION)"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo 'Invalid VERSION' >&2; exit 1; }
NAME="Brother-HL-1210W-$VERSION"
RELEASE="$ROOT/dist/releases/$VERSION"
mkdir -p build
STAGE="$(mktemp -d "$ROOT/build/package.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT

./scripts/build.sh
./scripts/verify.sh
python3 -m unittest discover -s tests -v
mkdir -p "$RELEASE" "$STAGE/root/Library/Printers/BrotherHL1210W/filter" \
  "$STAGE/root/Library/Printers/PPDs/Contents/Resources" "$STAGE/source/$NAME-source"
DEST="$STAGE/root/Library/Printers/BrotherHL1210W"
for ENTRY in VERSION LICENSE README.md UPSTREAM.md DISTRIBUTION.md .gitignore scripts packaging tests vendor; do
  COPYFILE_DISABLE=1 /bin/cp -R "$ROOT/$ENTRY" "$STAGE/source/$NAME-source/"
done
# Include all source and the scripts that control compilation and installation.
COPYFILE_DISABLE=1 /usr/bin/tar --no-xattrs --no-acls --no-fflags \
  --exclude='__pycache__' --exclude='*.pyc' --exclude='.DS_Store' \
  -czf "$RELEASE/$NAME-source.tar.gz" -C "$STAGE/source" "$NAME-source"
cp "$RELEASE/$NAME-source.tar.gz" "$DEST/source.tar.gz"
cp dist/rastertobrlaser "$DEST/filter/"
cp dist/Brother-HL-1210W.ppd "$DEST/"
cp vendor/brlaser/COPYING UPSTREAM.md "$DEST/"
cp packaging/setup-printer.sh "$DEST/"
cp scripts/uninstall.sh "$DEST/uninstall.sh"
sed "s/@VERSION@/$VERSION/g" packaging/INSTALL.txt > "$DEST/INSTALL.txt"
cp "$DEST/INSTALL.txt" "$RELEASE/INSTALL.txt"
/usr/bin/gzip -n -c dist/Brother-HL-1210W.ppd \
  > "$STAGE/root/Library/Printers/PPDs/Contents/Resources/Brother-HL-1210W-brlaser.ppd.gz"
# Explicit modes: no executable docs, no user-writable driver, no build dependencies.
find "$STAGE/root" -type d -exec chmod 755 {} +
find "$STAGE/root" -type f -exec chmod 644 {} +
chmod 755 "$DEST/filter/rastertobrlaser" "$DEST/setup-printer.sh" "$DEST/uninstall.sh"
mkdir -p "$STAGE/scripts"
cp packaging/scripts/preinstall packaging/scripts/postinstall "$STAGE/scripts/"
chmod 755 "$STAGE/scripts/preinstall" "$STAGE/scripts/postinstall"
sed "s/@VERSION@/$VERSION/g" packaging/Distribution.xml > "$STAGE/Distribution.xml"
/usr/bin/pkgbuild --root "$STAGE/root" --scripts "$STAGE/scripts" \
  --identifier local.printer.brother-hl1210w --version "$VERSION" \
  --install-location / --ownership recommended --compression legacy "$STAGE/driver.pkg"
/usr/bin/productbuild --distribution "$STAGE/Distribution.xml" \
  --resources packaging/resources --package-path "$STAGE" "$RELEASE/$NAME-arm64.pkg"
{
  echo "Package: $NAME-arm64.pkg"
  echo 'Package ID: local.printer.brother-hl1210w'
  echo 'Upstream: brlaser 6.2.8, dfca51041384471572212216b5d98b6aa8b0d61d'
  echo 'Target: arm64, macOS 11.0 minimum; package unsigned; filter ad-hoc signed'
  echo "Build OS: $(sw_vers -productVersion) ($(sw_vers -buildVersion))"
  xcrun clang++ --version | head -1
  cmake --version | head -1
} > "$RELEASE/BUILD-INFO.txt"
(
  cd "$RELEASE"
  /usr/bin/shasum -a 256 "$NAME-arm64.pkg" "$NAME-source.tar.gz" INSTALL.txt BUILD-INFO.txt > SHA256SUMS.txt
  /usr/bin/shasum -a 256 -c SHA256SUMS.txt
)
python3 tests/verify_package.py "$RELEASE/$NAME-arm64.pkg"
echo "Release files: $RELEASE"
