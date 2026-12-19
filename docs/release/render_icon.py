# Render the original Resto fork monogram at native asset sizes. Dev-only Pillow.
import json
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
APP = ROOT / 'apps/customer'
ANDROID = APP / 'android/app/src/main/res'
IOS = APP / 'ios/Runner/Assets.xcassets'
FOREST = '#125C45'
CREAM = '#F7F8F2'
APRICOT = '#FFB45A'


def mark(size, scale=1, solid=True):
    # A fork and the bowl of an R share one stem. The small leaf is saffron.
    canvas = 2048
    image = Image.new('RGBA', (canvas, canvas), FOREST if solid else (0, 0, 0, 0))
    pen = ImageDraw.Draw(image)

    def xy(x, y):
        return tuple(round(canvas * (.5 + (v - 50) * scale / 100)) for v in (x, y))

    def box(x, y, w, h, radius, color=CREAM):
        pen.rounded_rectangle((xy(x, y), xy(x+w, y+h)), radius=round(radius * scale * canvas / 100), fill=color)

    def bezier(a, b, c, d):
        return [xy(*(s**3*w + 3*s*s*t*x + 3*s*t*t*y + t**3*z for w, x, y, z in zip(a,b,c,d)))
                for i in range(81) for t in [i/80] for s in [1-t]]

    # Open contour (no background eraser) keeps the transparent version identical.
    pen.polygon([xy(41,20), xy(54,20)] + bezier((54,20),(84,20),(84,60),(54,60)) +
                [xy(33,60),xy(33,49),xy(54,49)] + bezier((54,49),(68,49),(68,32),(54,32)) +
                [xy(41,32)], fill=CREAM)
    box(27,39,12,41,6)
    for x in (22,30,38):
        box(x,20,6,18,3)
    box(22,32,22,14,7)
    box(22,32,22,7,0)
    pen.line((xy(51,55),xy(69,74)),fill=CREAM,width=round(canvas*scale*.12))
    box(63,68,12,12,6)
    pen.polygon(bezier((71,22),(71,13),(79,10),(86,10)) +
                bezier((86,10),(85,18),(80,23),(71,22)),fill=APRICOT)
    if solid:
        image = image.convert('RGB')
    return image.resize((size, size), Image.Resampling.LANCZOS)


def write(image, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)


if __name__ == '__main__':
    for density, px in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
        write(mark(px), ANDROID / ('mipmap-'+density) / 'ic_launcher.png')
    write(mark(432, .55, False), ANDROID / 'drawable-xxxhdpi' / 'resto_foreground.png')
    write(mark(1152, .59, False), ANDROID / 'drawable-xxxhdpi' / 'resto_splash.png')
    for folder in ['AppIcon.appiconset', 'LaunchImage.imageset']:
        for asset in json.loads((IOS / folder / 'Contents.json').read_text())['images']:
            scale = int(asset['scale'][0])
            side = float(asset.get('size','192x192').split('x')[0])
            write(mark(int(side*scale), 1, folder.startswith('AppIcon')), IOS / folder / asset['filename'])
    write(mark(512), ROOT / 'docs/release/icon-512.png')
