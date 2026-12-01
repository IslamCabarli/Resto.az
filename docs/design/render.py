"""Reproducible review mockups, not production screens or real restaurant data.
Run from repo root: uv run --with pillow docs/design/render.py
Uses installed Segoe UI on Windows, or DejaVu Sans on Linux. No downloaded assets.
"""
from pathlib import Path
import math
from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parent
S = 2
W, H = 390, 844
FOREST = '#125C45'
CREAM = '#F7F8F2'
INK = '#18241F'
MUTED = '#607268'
MINT = '#E4EEE6'
LINE = '#D5DED5'
GOLD = '#F3B46B'
WHITE = '#FFFFFF'
FONT_DIR = Path('C:/Windows/Fonts')

def font(size, bold=False):
    if FONT_DIR.exists():
        path = FONT_DIR / ('seguisb.ttf' if bold else 'segoeui.ttf')
    else:
        path = Path('/usr/share/fonts/truetype/dejavu') / ('DejaVuSans-Bold.ttf' if bold else 'DejaVuSans.ttf')
    return ImageFont.truetype(str(path), round(size*S))

class Screen:
    def __init__(self, title, back=False):
        self.image = Image.new('RGB', (W*S, H*S), CREAM)
        self.d = ImageDraw.Draw(self.image)
        self.text(24, 17, '9:41', 12, True)
        self.text(316, 17, 'LTE', 11, True)
        self.round((344, 20, 363, 29), 2, INK)
        self.text(24, 60, '‹' if back else 'resto', 30 if back else 25, True, FOREST)
        self.text(62 if back else 24, 110 if not back else 67, title, 24 if not back else 20, True)
        self.text(24, 800, 'MAKET · Nümunə məlumatlar · Təsdiq gözləyir', 9, False, MUTED)
        self.round((145, 830, 245, 834), 2, INK)

    def text(self, x, y, value, size=14, bold=False, fill=INK, max_width=None):
        f = font(size, bold)
        if max_width:
            words = value.split()
            lines, current = [], ''
            for word in words:
                proposal = (current + ' ' + word).strip()
                if self.d.textlength(proposal, font=f) > max_width*S and current:
                    lines.append(current)
                    current = word
                else:
                    current = proposal
            lines.append(current)
            value = '\n'.join(lines)
        self.d.multiline_text((x*S, y*S), value, font=f, fill=fill, spacing=6*S)

    def round(self, bounds, radius=18, fill=WHITE, outline=None):
        self.d.rounded_rectangle(tuple(round(v*S) for v in bounds), round(radius*S), fill, outline, width=S)

    def line(self, points, fill=LINE, width=1):
        self.d.line([(round(x*S), round(y*S)) for x, y in points], fill=fill, width=width*S)

    def button(self, y, label, secondary=False):
        self.round((24, y, 366, y+54), 16, WHITE if secondary else FOREST, FOREST if secondary else None)
        f = font(15, True)
        x = (W - self.d.textlength(label, font=f)/S)/2
        self.text(x, y+16, label, 15, True, FOREST if secondary else WHITE)

    def chip(self, x, y, label, active=False, width=98):
        self.round((x,y,x+width,y+34), 17, FOREST if active else MINT)
        self.text(x+12,y+8,label,12,True,WHITE if active else FOREST)

    def food(self, x, y, w, h):
        self.round((x,y,x+w,y+h), 20, MINT)
        cx, cy, r = x+w/2, y+h/2, min(w,h)*.36
        self.d.ellipse(((cx-r)*S,(cy-r)*S,(cx+r)*S,(cy+r)*S), fill=WHITE)
        self.d.ellipse(((cx-r*.78)*S,(cy-r*.78)*S,(cx+r*.78)*S,(cy+r*.78)*S), fill='#EFF3E8')
        for i in range(6):
            a = i*math.pi/3
            px,py = cx+math.cos(a)*r*.42,cy+math.sin(a)*r*.42
            self.round((px-r*.22,py-r*.16,px+r*.22,py+r*.16), 8, FOREST if i%2 else '#91AE78')
        self.d.ellipse(((cx-r*.15)*S,(cy-r*.15)*S,(cx+r*.15)*S,(cy+r*.15)*S), fill=GOLD)

    def nav(self, active='Kəşf et'):
        self.round((12, 724, 378, 784), 22, WHITE, LINE)
        for i,label in enumerate(['Kəşf et','QR skan','Sifarişlər','Profil']):
            self.text(30+i*88, 746, label, 12, label==active, FOREST if label==active else MUTED)

    def save(self, name):
        self.image.save(OUT/name, optimize=True)
        return self.image

screens = []
s = Screen('Xoş gəlmisiniz')
s.food(24, 160, 342, 174)
s.text(24, 366, 'Bir masa. Bütün dadlar.', 26, True)
s.text(24, 410, 'Restoranları kəşf et. Sifariş üçün\ntelefon nömrənlə daxil ol.', 15, fill=MUTED)
s.text(24, 482, 'Telefon nömrəsi', 12, True, MUTED)
s.round((24, 507, 366, 564), 16, WHITE, LINE)
s.text(40, 524, '+994   50 123 45 67', 18)
s.button(590, 'Kod göndər')
s.button(658, 'Qonaq kimi davam et', True)
s.text(109, 746, 'AZ   /   EN   /   RU', 13, True, FOREST)
screens.append(('01-sign-in.png', s.save('01-sign-in.png')))

s = Screen('Bu gün nə dadmaq istərdin?')
s.text(24, 148, 'Bakı · Adambaşı büdcənə uyğun', 13, fill=MUTED)
s.round((24,184,366,238),16,WHITE,LINE)
s.text(42,201,'Restoran və ya yemək axtar…',14,fill=MUTED)
s.chip(24,254,'20–50 ₼',True)
s.chip(130,254,'Mətbəx',width=95)
s.chip(233,254,'Endirimli',width=105)
s.text(24,314,'Sənin üçün seçdiklərimiz',18,True)
s.food(24,353,342,158)
s.round((24,493,366,618),20,WHITE)
s.text(40,514,'Dolma House',21,True)
s.text(40,549,'4.6 / 5  ·  128 rəy  ·  Azərbaycan',13,fill=MUTED)
s.text(40,580,'Adambaşı ~35 ₼',14,True,FOREST)
s.chip(257,512,'−15%',True,width=88)
s.text(24,648,'Büdcə menyudan hesablanır.',12,fill=MUTED)
s.nav()
screens.append(('02-restaurants.png', s.save('02-restaurants.png')))

s = Screen('Restoran',True)
s.food(24,117,342,202)
s.chip(40,278,'Endirim var',True,width=119)
s.text(24,346,'Dolma House',28,True)
s.text(24,390,'4.6 / 5  ·  128 rəy',14,True,FOREST)
s.text(24,428,'Ənənəvi Azərbaycan mətbəxi',15)
s.text(24,465,'Nizami küç. 12, Bakı',14,fill=MUTED)
s.text(24,491,'+994 12 555 11 22',14,fill=MUTED)
s.chip(24,531,'Google Maps',width=151)
s.chip(189,531,'Waze',width=108)
s.round((24,590,366,671),18,WHITE)
s.text(40,606,'Qonaqlar nə deyir?',15,True)
s.text(40,635,'“Çox dadlı idi”  ·  Murad',13,fill=MUTED)
s.button(706,'Menyuya bax')
screens.append(('03-restaurant.png', s.save('03-restaurant.png')))

s = Screen('Menyu',True)
s.chip(24,117,'Masa 5',True,width=92)
s.text(130,126,'Dolma House',14,True)
s.chip(24,171,'Əsas yemək',True,width=130)
s.chip(162,171,'Başlanğıc',width=115)
s.text(24,234,'Əsas yeməklər',21,True)
s.food(24,278,342,181)
s.round((24,441,366,614),20,WHITE)
s.text(40,465,'Qurzə dolması',22,True)
s.text(40,502,'Mal əti, sarımsaqlı qatıqla',14,fill=MUTED)
s.text(40,546,'18.00 ₼',13,fill=MUTED)
s.line([(39,555),(93,555)],MUTED)
s.text(40,572,'15.30 ₼',20,True,FOREST)
s.round((249,550,349,596),15,MINT)
s.text(262,559,'−   2   +',19,True,FOREST)
s.text(24,646,'Qiymətlərə aktiv endirim daxildir.',12,fill=MUTED)
s.button(706,'Səbət (2)                 30.60 ₼')
screens.append(('04-menu.png', s.save('04-menu.png')))

s = Screen('Səbət',True)
s.round((24,116,366,190),18,MINT)
s.text(40,132,'Dolma House · Masa 5',17,True,FOREST)
s.text(40,160,'Masa QR kodu ilə müəyyən edilib',12,fill=MUTED)
s.food(24,217,84,88)
s.text(124,220,'Qurzə dolması',17,True)
s.text(124,250,'15.30 ₼ × 2',14,True,FOREST)
s.text(124,280,'−    2    +',17,True)
s.round((24,333,366,405),16,WHITE,LINE)
s.text(40,347,'Yemək üçün qeyd',12,True,MUTED)
s.text(40,374,'Məsələn: soğansız',14,fill=MUTED)
s.round((24,433,366,500),16,WHITE)
s.text(40,449,'Kupon seç',15,True)
s.text(40,477,'Aktiv kupon tətbiq edilməyib',12,fill=MUTED)
for y,label,value in [(538,'Ara cəm','36.00 ₼'),(573,'Endirim','−5.40 ₼'),(608,'Kupon','0.00 ₼')]:
    s.text(24,y,label,14,fill=MUTED);s.text(290,y,value,14,True)
s.line([(24,648),(366,648)])
s.text(24,666,'Yekun',19,True);s.text(276,664,'30.60 ₼',20,True,FOREST)
s.button(718,'Sifarişi təsdiqlə')
screens.append(('05-cart.png', s.save('05-cart.png')))

s = Screen('Ödəniş',True)
s.text(24,132,'Sifariş #101',14,True,FOREST)
s.round((24,177,366,355),24,MINT)
s.text(46,202,'Ödəniləcək məbləğ',14,fill=MUTED)
s.text(46,238,'30.60 ₼',46,True,FOREST)
s.text(46,311,'Dolma House · Masa 5',14)
s.text(24,394,'Ödəniş üsulu',20,True)
s.round((24,437,366,505),18,WHITE,FOREST)
s.text(42,459,'●   Google Pay',18,True)
s.text(24,536,'Kart məlumatları ödəniş provayderi\ntərəfindən emal olunur.',14,fill=MUTED)
s.text(24,604,'Sifariş yalnız server təsdiqindən\nsonra ödənilmiş sayılır.',13,fill=MUTED)
s.button(706,'Google Pay ilə ödə')
screens.append(('06-payment.png', s.save('06-payment.png')))

s = Screen('Sifarişin vəziyyəti',True)
s.text(24,132,'#101 · Dolma House · Masa 5',14,True,FOREST)
s.round((24,178,366,302),24,MINT)
s.text(44,201,'Mətbəx sifarişini hazırlayır',20,True,FOREST,max_width=295)
s.text(44,266,'Dəyişikliklər burada görünəcək.',13,fill=MUTED)
steps=[('Ödənildi',True),('Qəbul edildi',True),('Hazırlanır',True),('Hazırdır',False),('Təhvil verildi',False)]
for i,(label,done) in enumerate(steps):
    y=349+i*62
    if i<4:s.line([(38,y+23),(38,y+62)],FOREST if i<2 else LINE,3)
    s.d.ellipse((26*S,y*S,50*S,(y+24)*S),fill=FOREST if done else LINE)
    s.text(65,y-1,label,17,done,INK if done else MUTED)
s.round((24,683,366,751),18,WHITE)
s.text(42,699,'2 yemək · Ödənildi',13,fill=MUTED)
s.text(42,724,'30.60 ₼',17,True,FOREST)
screens.append(('07-order-status.png', s.save('07-order-status.png')))

s = Screen('Profil')
s.round((24,166,366,257),22,WHITE)
s.text(42,186,'Murad',24,True)
s.text(42,223,'+994 50 123 45 67',14,fill=MUTED)
s.round((24,283,366,454),22,FOREST)
s.text(43,303,'Növbəti kupona doğru',17,True,WHITE)
s.text(43,340,'7 / 10',34,True,WHITE)
s.round((44,391,344,399),4,'#4D8B73')
s.round((44,391,254,399),4,GOLD)
s.text(43,419,'30 ₼+ ödənişlər · 5 ₼ kupon',12,False,WHITE)
for y,label,value in [(485,'Sifarişlərim','›'),(544,'Kuponlarım','›'),(603,'Dil','Azərbaycan dili  ›')]:
    s.text(26,y,label,16,True)
    s.text(206 if y==603 else 345,y,value,13,fill=MUTED)
    s.line([(24,y+40),(366,y+40)])
s.text(26,670,'Çıxış',16,True,FOREST)
s.nav('Profil')
screens.append(('08-profile.png', s.save('08-profile.png')))

# Original monogram: R with three fork tines, no third-party logo assets.
logo = Image.new('RGB',(1024,1024),FOREST)
d = ImageDraw.Draw(logo)
d.rounded_rectangle((225,200,350,815),60,fill=WHITE)
d.rounded_rectangle((300,200,750,530),130,fill=WHITE)
d.rounded_rectangle((350,315,610,420),45,fill=FOREST)
d.polygon([(430,495),(575,495),(799,815),(632,815)],fill=WHITE)
for x in [225,270,315]:
    d.rectangle((x,152,x+24,260),fill=WHITE)
logo.save(OUT/'logo-proposal.png',optimize=True)

palette=Image.new('RGB',(1600,520),CREAM)
pd=ImageDraw.Draw(palette)
pd.text((44,28),'Resto · Rəng paleti / təklif',font=font(20,True),fill=INK)
for i,(label,color) in enumerate([('Forest',FOREST),('Cream',CREAM),('Mint',MINT),('Ink',INK),('Accent',GOLD)]):
    x=44+i*310
    pd.rounded_rectangle((x,120,x+270,340),24,fill=color,outline=LINE,width=2)
    pd.text((x,364),label,font=font(11,True),fill=INK)
    pd.text((x,402),color,font=font(10),fill=MUTED)
palette.save(OUT/'palette.png',optimize=True)

board=Image.new('RGB',(1800,2120),'#E8EDE5')
bd=ImageDraw.Draw(board)
bd.text((50,25),'RESTO / MOBİL TƏCRÜBƏ',font=font(22,True),fill=FOREST)
bd.text((50,90),'8 əsas ekran · 01 dekabr 2026 · Dizayn təklifi, canlı məhsul deyil',font=font(10),fill=MUTED)
for i,(name,image) in enumerate(screens):
    x=50+(i%4)*437; y=170+(i//4)*960
    thumb=image.resize((390,844),Image.Resampling.LANCZOS)
    board.paste(thumb,(x,y))
    bd.text((x,y+862),name.replace('.png',''),font=font(8,True),fill=FOREST)
board.save(OUT/'overview.png',optimize=True)
print('Rendered 8 mobile mockups, original logo, palette and overview.')
