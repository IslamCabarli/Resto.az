"""Review report regression checks. Run with unittest from tools/."""
import json
import tempfile
import unittest
from pathlib import Path

import review_i18n as review


class ReviewTest(unittest.TestCase):
    def test_current_and_complete(self):
        report, missing = review.generate()
        self.assertEqual(0, missing)
        self.assertEqual(review.REPORT.read_text(encoding='utf-8'), report)

    def test_union_and_missing_locale_only_entries(self):
        with tempfile.TemporaryDirectory() as tmp:
            for app in ('customer', 'restaurant'):
                directory = Path(tmp) / 'apps' / app / 'lib/core/l10n/arb'
                directory.mkdir(parents=True)
                for lang in review.LANGUAGES:
                    data = {'@@locale': lang, '@onlyRu': {}, 'blank': ' '}
                    if lang == 'ru':
                        data['onlyRu'] = 'Привет'
                    (directory / f'app_{lang}.arb').write_text(json.dumps(data), encoding='utf-8')
            report, missing = review.generate(Path(tmp))
            self.assertEqual(4, missing)
            self.assertEqual(2, report.count('Çatışmır: AZ, EN |'))
            self.assertNotIn('@onlyRu', report)

    def test_escaping_copy_and_control_length(self):
        row, flags = review.review('signIn', [
            {'signIn': ' Test '}, {'signIn': 'test'}, {'signIn': '<x>|\n' + 'я' * 23}])
        self.assertEqual((False, True, True), flags)
        self.assertIn('EN ilə eyni: AZ', row)
        self.assertIn('Düymə: RU', row)
        self.assertIn('&lt;x&gt;&#124;<br>', row)
        self.assertEqual(6, row.count('|'))

    def test_duplicate_keys_are_not_silently_lost(self):
        with self.assertRaises(ValueError):
            review.unique([('title', 'one'), ('title', 'two')])
