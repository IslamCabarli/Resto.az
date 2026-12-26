import shutil
import tempfile
import unittest
from pathlib import Path

from check_release import ROOT, check, version


class ReleaseCheckTest(unittest.TestCase):
    def test_candidate_version_and_owner_floor(self):
        self.assertEqual('2.1.0+7', version('version: 2.1.0+7', 6))
        for candidate in ['1.0', '1.0.0+0', '1.0.0+01', '1.0.0+2100000001', '1.0.0+4\nversion: 1.0.0+5']:
            with self.assertRaises(ValueError):
                version('version: ' + candidate)
        for previous in (-1, 7, 8):
            with self.assertRaises(ValueError):
                version('version: 2.1.0+7', previous)

    def test_missing_or_invalid_release_inputs_are_rejected(self):
        # Copy only public fixture material, never a working Android/iOS build or signing file.
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            app = 'apps/customer/'
            ios = app + 'ios/Runner/'
            android = app + 'android/app/'
            for prefix in [app + 'pubspec.yaml', android + 'build.gradle.kts', android + 'src/main/AndroidManifest.xml',
                           app + 'ios/Runner.xcodeproj/project.pbxproj', ios + 'Info.plist', ios + '*.lproj/InfoPlist.strings',
                           ios + 'Assets.xcassets/AppIcon.appiconset/*', 'docs/release/listing.md', 'docs/release/icon-512.png',
                           'docs/release/screenshots/*.png']:
                for source in ROOT.glob(prefix):
                    if source.is_file():
                        target = root / source.relative_to(ROOT)
                        target.parent.mkdir(exist_ok=True, parents=True)
                        shutil.copyfile(source, target)
            check(root)
            for path, before, after in [
                (android + 'src/main/AndroidManifest.xml', b'allowBackup="false"', b'allowBackup="true"'),
                (app + 'ios/Runner.xcodeproj/project.pbxproj', b'az.resto.customer;', b'other;'),
                (ios + 'ru.lproj/InfoPlist.strings', b'NSCameraUsageDescription', b'Missing'),
                (ios + 'Assets.xcassets/AppIcon.appiconset/Contents.json', b'1024x1024', b'16x16'),
                ('docs/release/listing.md', b'/privacy', b'/other'),
                ('docs/release/screenshots/en-cart.png', b'PNG', b'BAD'),
            ]:
                with self.subTest(path=path):
                    target = root / path
                    original = target.read_bytes()
                    target.write_bytes(original.replace(before, after, 1))
                    try:
                        with self.assertRaises(ValueError):
                            check(root)
                    finally:
                        target.write_bytes(original)


if __name__ == '__main__':
    unittest.main()
