"""Build a deterministic Azerbaijani review sheet from both Flutter ARB sets."""
import argparse
import html
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPORT = ROOT / 'docs/i18n/REVIEW.md'
LANGUAGES = ('az', 'en', 'ru')
# Compact control labels have less room than paragraphs. Update when adding buttons.
CONTROLS = set('''signIn verifyCode scanTable scanManual scanSubmit scanAgain cart cartCount
keepCart replaceCart payment simulatePayment profileEdit profileSave orderHistory pagePrevious
pageNext reviewWrite reviewSend reviewView checkout placeOrder cancelOrder keepOrder retryCheckout
cartBack sendCode continueGuest resendCode changePhone retry deleteAccount keepAccount logout
backHome filters close applyFilters resetFilters clearSearch nearMe resetSearch loadMore
callRestaurant directions viewMenu retryReviews send verify change resend signOut accept start
finish serve refresh dismiss menu ordersTab inStock soldOut newItem editItem archiveItem
menuCancel saveItem'''.split())


def unique(pairs):
    values = {}
    for key, value in pairs:
        if key in values:
            raise ValueError(f'Duplicate ARB key: {key}')
        values[key] = value
    return values


def read_arb(folder, language):
    data = json.loads((folder / f'app_{language}.arb').read_text(encoding='utf-8'),
                      object_pairs_hook=unique)
    if data.get('@@locale', language) != language:
        raise ValueError(f'Wrong locale in {folder.name}: {language}')
    return {k: v for k, v in data.items() if not k.startswith('@')}


def cell(value):
    return html.escape(value, quote=False).replace('|', '&#124;').replace('\n', '<br>')


def review(key, dictionaries):
    values = [d.get(key) for d in dictionaries]
    texts = [v if isinstance(v, str) and v.strip() else '' for v in values]
    missing, copies, long = [], [], []
    control = key in CONTROLS
    for lang, value in zip(LANGUAGES, texts, strict=True):
        label = lang.upper()
        if not value:
            missing.append(label)
            continue
        if lang != 'en' and value.strip().casefold() == texts[1].strip().casefold():
            copies.append(label)
        if len(value) > (22 if control else 72):
            long.append(f'{label} {len(value)}')
    flags = []
    if missing:
        flags.append('Çatışmır: ' + ', '.join(missing))
    if copies:
        flags.append('EN ilə eyni: ' + ', '.join(copies))
    if long:
        flags.append(('Düymə: ' if control else 'Uzun: ') + ', '.join(long))
    columns = [f'`{key}`', *(cell(t) if t else '**—**' for t in texts), '; '.join(flags) or '—']
    return '| ' + ' | '.join(columns) + ' |', (bool(missing), bool(copies), bool(long))


def generate(root=ROOT):
    lines = ['# Resto · AZ / EN / RU mətn yoxlaması', '',
             'Mənbə: hər iki tətbiqin `lib/core/l10n/arb/app_{az,en,ru}.arb` faylları. '
             'Yenilə: `python tools/review_i18n.py` · Yoxla: `python tools/review_i18n.py --check` (Python 3.10+).', '',
             'İslam üçün: qeyddə tətbiqi, açarı, dili və təklif olunan mətni göstərin. '
             'Bu sənəd avtomatik yaranır; dəyişikliklər rəy alındıqdan sonra ARB-də edilməlidir.', '',
             '- **Çatışmır**: açar yoxdur, mətn boşdur və ya sətir deyil. `@` metadatası sayılmır.',
             '- **EN ilə eyni**: AZ/RU mətni kənar boşluqlar və hərf registri nəzərə alınmadan ingiliscə ilə eynidir. '
             'Brend, dil adı və ölçü vahidi kimi uyğunluqlar səhv olmaya bilər.',
             '- **Düymə / Uzun**: yığcam idarəetmə mətnində 22, digər mətnlərdə 72 simvoldan çox. '
             'Dil və simvol sayı göstərilir. Dəyişənlər olduğu kimi sayılır; bu, daşma sübutu deyil. '
             '320 px və 200% mətn ölçüsündə yoxlayın. Saylar dil deyil, unikal açar sayıdır.']
    incomplete = 0
    for app, title in [('customer', 'Müştəri'), ('restaurant', 'Restoran')]:
        folder = root / 'apps' / app / 'lib/core/l10n/arb'
        dictionaries = [read_arb(folder, lang) for lang in LANGUAGES]
        keys = sorted(set().union(*dictionaries))
        if not keys:
            raise ValueError(f'Empty locale set: {app}')
        rows = [review(key, dictionaries) for key in keys]
        missing, same, long = (sum(x[i] for _, x in rows) for i in range(3))
        incomplete += missing
        lines.extend(['', f'## {title} · `{app}`', '',
                      f'**{len(rows)} açar** · çatışmır: {missing} · EN ilə eyni: {same} · uzunluq: {long}', '',
                      '| Açar | AZ | EN | RU | Yoxlama |', '|---|---|---|---|---|'])
        lines.extend(row for row, _ in rows)
    return '\n'.join(lines) + '\n', incomplete


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Fail if outdated or incomplete; never write')
    args = parser.parse_args()
    report, missing = generate()
    if args.check:
        if not REPORT.is_file() or REPORT.read_text(encoding='utf-8') != report:
            raise SystemExit('Stale report: run python tools/review_i18n.py')
        if missing:
            raise SystemExit(f'Incomplete translations: {missing} keys')
    else:
        REPORT.parent.mkdir(parents=True, exist_ok=True)
        REPORT.write_text(report, encoding='utf-8', newline='\n')
    print(f'{REPORT.name}: {missing} incomplete keys')


if __name__ == '__main__':
    main()
