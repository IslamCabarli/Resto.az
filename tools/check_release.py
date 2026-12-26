"""Read-only customer release input checks. No credentials, network or SDK required."""
import argparse
import hashlib
import json
import plistlib
import re
import struct
import xml.etree.ElementTree as ET
from fractions import Fraction
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
APP_ID = 'az.resto.customer'
LOCALES = ('az', 'en', 'ru')
PERMISSIONS = ('NSCameraUsageDescription', 'NSLocationWhenInUseUsageDescription')


def require(ok, label):
    if not ok:
        raise ValueError(label)


def version(pubspec, previous=None):
    number = r'(?:0|[1-9][0-9]*)'
    matches = re.findall(rf'^version: ({number}\.{number}\.{number})\+([1-9][0-9]*)$', pubspec, re.M)
    require(len(matches) == 1 and len(re.findall(r'^version:', pubspec, re.M)) == 1, 'version format')
    name, code = matches[0]
    require(int(code) <= 2_100_000_000, 'versionCode exceeds Android limit')
    if previous is not None:
        require(0 <= previous < int(code), 'versionCode must exceed previous maximum')
    return f'{name}+{code}'


def png(path, width, height, rgb=False):
    data = path.read_bytes()
    require(data[:16] == b'\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR' and len(data) >= 33, 'PNG header')
    require(struct.unpack('>II', data[16:24]) == (width, height), 'PNG dimensions')
    index = 8
    chunks = []
    while index + 12 <= len(data):
        size = int.from_bytes(data[index:index+4], 'big')
        chunks.append(data[index+4:index+8])
        index += size + 12
    require(index == len(data) and b'IDAT' in chunks and chunks[-1] == b'IEND', 'PNG layout')
    if rgb:
        require(data[25] == 2 and b'tRNS' not in chunks, 'iOS icon must be opaque RGB')
    return hashlib.sha256(data).digest()


def icons(directory):
    entries = json.loads((directory / 'Contents.json').read_text(encoding='utf-8'))['images']
    sizes = {
        'iphone': {'20': '23', '29': '123', '40': '23', '60': '23'},
        'ipad': {'20': '12', '29': '12', '40': '12', '76': '12', '83.5': '2'},
        'ios-marketing': {'1024': '1'},
    }
    required = {(device, f'{size}x{size}', f'{scale}x') for device, slots in sizes.items()
                for size, scales in slots.items() for scale in scales}
    for entry in entries:
        key = (entry['idiom'], entry['size'], entry['scale'])
        require(key in required, 'unexpected or duplicate iOS icon slot')
        required.remove(key)
        name = entry['filename']
        require(Path(name).name == name and name.endswith('.png'), 'icon filename')
        dimension = int(Fraction(entry['size'].split('x')[0]) * int(entry['scale'][0]))
        png(directory / name, dimension, dimension, rgb=True)
    require(not required, 'missing iOS icon slot')
    return len(entries)


def check(root, previous=None):
    app = root / 'apps/customer'
    release = root / 'docs/release'
    ios = app / 'ios/Runner'
    android = app / 'android/app'
    build = version((app / 'pubspec.yaml').read_text(encoding='utf-8'), previous)
    gradle = (android / 'build.gradle.kts').read_text(encoding='utf-8')
    for line in (f'applicationId = "{APP_ID}"', 'versionCode = flutter.versionCode',
                 'versionName = flutter.versionName', 'signingConfig = upload'):
        require(line in gradle, 'Android identity or build metadata')
    attrs = ET.parse(android / 'src/main/AndroidManifest.xml').find('application').attrib
    prefix = '{http://schemas.android.com/apk/res/android}'
    require(attrs.get(prefix + 'label') == 'Resto' and attrs.get(prefix + 'allowBackup') == 'false', 'manifest')
    for flag in ('debuggable', 'usesCleartextTraffic'):
        require(attrs.get(prefix + flag, 'false') == 'false', 'unsafe main manifest')
    plist = plistlib.loads((ios / 'Info.plist').read_bytes())
    require(plist['CFBundleDisplayName'] == plist['CFBundleName'] == 'Resto', 'iOS name')
    require(plist['CFBundleIdentifier'] == '$(PRODUCT_BUNDLE_IDENTIFIER)' and
            plist['CFBundleVersion'] == '$(FLUTTER_BUILD_NUMBER)' and
            plist['CFBundleShortVersionString'] == '$(FLUTTER_BUILD_NAME)', 'iOS build variables')
    project = (app / 'ios/Runner.xcodeproj/project.pbxproj').read_text(encoding='utf-8')
    require(project.count(f'PRODUCT_BUNDLE_IDENTIFIER = {APP_ID};') == 3, 'Runner bundle ID')
    require(project.count('ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;') == 3, 'Runner icon reference')
    require('InfoPlist.strings in Resources' in project, 'usage text resource')
    translations = {key: set() for key in PERMISSIONS}
    for locale in LOCALES:
        target = f'{locale}.lproj/InfoPlist.strings'
        require(target in project, 'usage text project reference')
        strings = (ios / target).read_text(encoding='utf-8')
        for key in PERMISSIONS:
            require(plist[key].strip(), 'missing base usage text')
            values = re.findall(rf'^"{key}"\s*=\s*"([^"\n]+)";', strings, re.M)
            require(len(values) == 1 and values[0].strip(), 'missing localized usage text')
            translations[key].add(values[0])
    require(all(len(v) == len(LOCALES) for v in translations.values()), 'duplicate localized usage text')
    slots = icons(ios / 'Assets.xcassets/AppIcon.appiconset')
    listing = (release / 'listing.md').read_text(encoding='utf-8')
    require('https://<approved-host>/privacy' in listing, 'privacy URL placeholder')
    png(release / 'icon-512.png', 512, 512)
    screens = set()
    for locale in LOCALES:
        for screen in ('browse', 'menu', 'cart'):
            name = f'screenshots/{locale}-{screen}.png'
            require(f']({name})' in listing, 'missing screenshot link')
            screens.add(png(release / name, 1080, 2160))
    require(len(screens) == 9, 'duplicate listing screenshots')
    return f'{APP_ID} {build}; {slots} iOS icon slots, 6 localized usage texts, 9 store screenshots'


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--previous-code', type=int, help='Owner-verified highest used code, or zero before first release')
    args = parser.parse_args()
    try:
        print('PASS static inputs:', check(ROOT, args.previous_code))
    except (ValueError, OSError, KeyError, AttributeError, TypeError, ET.ParseError, plistlib.InvalidFileException) as error:
        parser.exit(1, f'FAIL static inputs: {error}\n')
    if args.previous_code is None:
        print('Version history NOT checked. Supply --previous-code after owner verification.')
    print('Not a signature check, Android runtime test, iOS build or store approval.')
