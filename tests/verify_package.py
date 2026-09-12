"""Inspect the distributable archive without installing it or executing its scripts."""
import gzip
import hashlib
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import xml.etree.ElementTree as ET


def run(*args):
    return subprocess.check_output(args, text=True, stderr=subprocess.STDOUT)


def main():
    package = Path(sys.argv[1]).resolve()
    with tempfile.TemporaryDirectory(prefix='brother-package-') as temp:
        expanded = Path(temp) / 'expanded'
        run('/usr/sbin/pkgutil', '--expand-full', str(package), str(expanded))
        distribution = ET.parse(expanded / 'Distribution').getroot()
        assert distribution.find('options').get('hostArchitectures') == 'arm64'
        assert distribution.find('domains').get('enable_anywhere') == 'false'
        assert distribution.find('volume-check/allowed-os-versions/os-version').get('min') == '11.0'
        component = expanded / 'driver.pkg'
        info = ET.parse(component / 'PackageInfo').getroot()
        assert info.get('identifier') == 'local.printer.brother-hl1210w'
        payload = component / 'Payload'
        driver = payload / 'Library/Printers/BrotherHL1210W'
        binary = driver / 'filter/rastertobrlaser'
        assert run('/usr/bin/lipo', '-archs', str(binary)).strip() == 'arm64'
        assert 'minos 11.0' in run('/usr/bin/xcrun', 'vtool', '-show-build', str(binary))
        run('/usr/bin/codesign', '--verify', '--strict', str(binary))
        assert 'Signature=adhoc' in run('/usr/bin/codesign', '-dvv', str(binary))
        for line in run('/usr/bin/otool', '-L', str(binary)).splitlines()[1:]:
            assert line.strip().startswith(('/usr/lib/', '/System/Library/')), line
        strings = run('/usr/bin/strings', str(binary))
        assert '/Users/' not in strings and '/opt/homebrew/' not in strings
        ppd = driver / 'Brother-HL-1210W.ppd'
        run('/usr/bin/cupstestppd', '-I', 'filters', str(ppd))
        discovery = payload / 'Library/Printers/PPDs/Contents/Resources/Brother-HL-1210W-brlaser.ppd.gz'
        assert gzip.decompress(discovery.read_bytes()) == ppd.read_bytes()
        assert b'/Library/Printers/BrotherHL1210W/filter/rastertobrlaser' in ppd.read_bytes()
        for name in ('setup-printer.sh', 'uninstall.sh', 'INSTALL.txt', 'COPYING', 'UPSTREAM.md', 'source.tar.gz'):
            assert (driver / name).is_file(), name
        for script in [driver / 'setup-printer.sh', driver / 'uninstall.sh',
                       component / 'Scripts/preinstall', component / 'Scripts/postinstall']:
            run('/bin/bash', '-n', str(script))
            assert script.stat().st_mode & 0o111, script
        # BOM retains the ownership that the installer will apply.
        bom = run('/usr/bin/lsbom', '-p', 'fmug', str(component / 'Bom'))
        for line in bom.splitlines():
            fields = line.split('\t')
            assert fields[-2:] == ['0', '0'], line
        with tarfile.open(driver / 'source.tar.gz') as source:
            names = source.getnames()
            for suffix in ['/vendor/brlaser/src/main.cc', '/vendor/brlaser/COPYING',
                           '/scripts/build.sh', '/scripts/package.sh', '/packaging/scripts/postinstall',
                           '/LICENSE', '/VERSION']:
                assert any(name.endswith(suffix) for name in names), suffix
            assert not any('/.git/' in name or '/dist/' in name or '/build/' in name
                           or '__pycache__' in name for name in names)
            # Archive matches the source currently used to build this release.
            root = Path(__file__).resolve().parents[1]
            for member in source.getmembers():
                if member.isfile():
                    relative = Path(*Path(member.name).parts[1:])
                    assert source.extractfile(member).read() == (root / relative).read_bytes(), relative
        standalone = next(package.parent.glob('*-source.tar.gz'))
        assert hashlib.sha256(standalone.read_bytes()).digest() == hashlib.sha256((driver / 'source.tar.gz').read_bytes()).digest()
        signature = subprocess.run(['/usr/sbin/pkgutil', '--check-signature', str(package)],
                                   text=True, capture_output=True)
        assert 'no signature' in (signature.stdout + signature.stderr).lower()
        print('PASS: unsigned package, arm64/macOS 11 target, system-only dependencies, valid filter and PPD,')
        print('      root-owned payload, executable scripts, discoverable driver, and matching complete source.')


if __name__ == '__main__':
    main()
