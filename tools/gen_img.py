# Generates the demo images of PRTAFPTST: b/w TIFF logo, color JPEG logo, color test chart.
import math, os, sys
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
FB = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
FR = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
FS = '/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'

def font(p, s):
    return ImageFont.truetype(p, s)

def emblem(d, cx, cy, r, color):
    """Original emblem: printer-registration target with a stylised page."""
    ink, c1, c2, c3 = color
    # concentric rings
    for k, w in ((1.00, 16), (0.80, 10), (0.60, 6)):
        rr = r * k
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], outline=ink, width=w)
    # crosshair
    d.line([cx - r * 1.12, cy, cx + r * 1.12, cy], fill=ink, width=6)
    d.line([cx, cy - r * 1.12, cx, cy + r * 1.12], fill=ink, width=6)
    # three overlapping "ink drops" (CMY in colour version)
    rr = r * 0.32
    for (dx, dy, col) in ((-0.17, -0.12, c1), (0.17, -0.12, c2), (0.0, 0.17, c3)):
        x, y = cx + dx * r, cy + dy * r
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=col, outline=ink, width=4)

def logo(mode):
    W, H = 1200, 600                       # 300 dpi -> 4.0 x 2.0 in
    if mode == 'bw':
        im = Image.new('L', (W, H), 255)
        col = (0, 0, 0, 0)
        ink, accent, sub = 0, 0, 0
    else:
        im = Image.new('RGB', (W, H), (255, 255, 255))
        col = ((20, 30, 60), (0, 174, 239), (236, 0, 140), (255, 221, 0))
        ink, accent, sub = (20, 30, 60), (0, 92, 170), (200, 30, 40)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([8, 8, W - 9, H - 9], radius=40,
                        outline=ink, width=8)
    if mode == 'bw':
        emblem(d, 270, 300, 200, (0, 255, 128, 0))
    else:
        emblem(d, 270, 300, 200, col)
    d.text((505, 140), 'PRTAFPTST', font=font(FB, 98), fill=accent)
    d.text((525, 300), 'PRINT QUALITY', font=font(FB, 62), fill=ink)
    d.text((525, 380), 'DEMO LOGO', font=font(FR, 62), fill=sub)
    # fine detail: 1-px and 2-px line pairs (resolution check)
    y0 = 490
    for i in range(0, 600, 4):
        d.line([520 + i, y0, 520 + i, y0 + 40], fill=ink, width=1)
    d.text((525, 540), '1 px lines @ 300 dpi', font=font(FR, 30), fill=ink)
    return im

bw = logo('bw').point(lambda v: 255 if v > 127 else 0)
bw.save(os.path.join(OUT, '_bw.png'), dpi=(300, 300))
# bilevel G4, PhotometricInterpretation = MinIsWhite (0): standard fax/AFP
os.system('convert %s -threshold 50%% -type bilevel -compress Group4 '
          '-define quantum:polarity=min-is-white -units PixelsPerInch -density 300 %s'
          % (os.path.join(OUT, '_bw.png'), os.path.join(OUT, 'prtafptst_logo_bw.tif')))
os.remove(os.path.join(OUT, '_bw.png'))
logo('color').save(os.path.join(OUT, 'prtafptst_logo_color.jpg'), quality=92,
                   dpi=(300, 300), subsampling=2, progressive=False)

# ---------------- colour test chart --------------------------------------
W, H = 2400, 1056      # 300 dpi -> 8.0 x 3.52 in (multiples of 16)
im = Image.new('RGB', (W, H), (255, 255, 255))
d = ImageDraw.Draw(im)
f = font(FR, 30); fb = font(FB, 34)
d.text((20, 10), 'PRTAFPTST colour test chart - 300 dpi - JPEG (JFIF) via AFPRSC',
       font=fb, fill=(0, 0, 0))
# colour bars
bars = [('W', (255, 255, 255)), ('Y', (255, 255, 0)), ('C', (0, 255, 255)),
        ('G', (0, 255, 0)), ('M', (255, 0, 255)), ('R', (255, 0, 0)),
        ('B', (0, 0, 255)), ('K', (0, 0, 0))]
bw_ = 140
for i, (n, c) in enumerate(bars):
    x = 20 + i * bw_
    d.rectangle([x, 70, x + bw_ - 1, 330], fill=c, outline=(0, 0, 0))
    d.text((x + 55, 335), n, font=f, fill=(0, 0, 0))
# hue rainbow
for x in range(1180, 2380):
    h = (x - 1180) / 1200
    i = int(h * 6); fr = h * 6 - i
    q = 1 - fr
    r, g, b = [(1, fr, 0), (q, 1, 0), (0, 1, fr), (0, q, 1), (fr, 0, 1), (1, 0, q)][i % 6]
    d.line([x, 70, x, 200], fill=(int(r * 255), int(g * 255), int(b * 255)))
# continuous grey ramp + 11 steps
for x in range(1180, 2380):
    v = int(255 * (x - 1180) / 1199)
    d.line([x, 215, x, 270], fill=(v, v, v))
for i in range(11):
    v = int(255 * i / 10)
    x = 1180 + i * 109
    d.rectangle([x, 280, x + 108, 330], fill=(v, v, v), outline=(0, 0, 0))
d.text((1180, 335), 'hue ramp / grey ramp / 11 grey steps 0-100%', font=f, fill=(0, 0, 0))
# skin / memory colours
mem = [((255, 224, 189), 'skin 1'), ((224, 172, 105), 'skin 2'),
       ((141, 85, 36), 'skin 3'), ((135, 206, 235), 'sky'),
       ((34, 139, 34), 'grass'), ((255, 165, 0), 'orange'),
       ((128, 0, 32), 'burgundy'), ((0, 51, 102), 'navy')]
for i, (c, n) in enumerate(mem):
    x = 20 + i * 140
    d.rectangle([x, 400, x + 139, 560], fill=c, outline=(0, 0, 0))
    d.text((x + 8, 565), n, font=font(FR, 24), fill=(0, 0, 0))
# Siemens star (resolution)
cx, cy, R = 1340, 760, 230
for k in range(72):
    if k % 2 == 0:
        a0 = 2 * math.pi * k / 72; a1 = 2 * math.pi * (k + 1) / 72
        d.polygon([(cx, cy), (cx + R * math.cos(a0), cy + R * math.sin(a0)),
                   (cx + R * math.cos(a1), cy + R * math.sin(a1))], fill=(0, 0, 0))
d.ellipse([cx - R, cy - R, cx + R, cy + R], outline=(0, 0, 0), width=3)
# CMY overlap circles
for (dx, dy, c) in ((-70, -40, (0, 255, 255)), (70, -40, (255, 0, 255)), (0, 70, (255, 255, 0))):
    layer = Image.new('RGB', (W, H), (255, 255, 255))
    ld = ImageDraw.Draw(layer)
    ld.ellipse([1900 + dx - 140, 760 + dy - 140, 1900 + dx + 140, 760 + dy + 140], fill=c)
    im = Image.fromarray(__import__('numpy').minimum(__import__('numpy').array(im),
                                                       __import__('numpy').array(layer)))
d = ImageDraw.Draw(im)
# text sizes
y = 640
for pt in (4, 5, 6, 8, 10, 12):
    px = int(pt * 300 / 72)
    d.text((20, y), f'{pt} pt  Quick brown fox 0123456789', font=font(FR, px), fill=(0, 0, 0))
    y += px + 14
d.text((20, 1005), 'Siemens star: 36 cycles - CMY subtractive overlap - text 4..12 pt',
       font=f, fill=(0, 0, 0))
im = im.convert('RGB')
im.save(os.path.join(OUT, 'prtafptst_chart.jpg'), quality=90, dpi=(300, 300), subsampling=2, progressive=False)
for n in sorted(os.listdir(OUT)):
    print(n, os.path.getsize(os.path.join(OUT, n)))

# ---------------- grey step strip (same geometry as LINE wedge) ----------
dpc = 300 / 2.54
GW, GH = round(17.5 * dpc), round(0.45 * dpc)
g = Image.new('RGB', (GW, GH), (255, 255, 255)); gd = ImageDraw.Draw(g)
for i in range(11):
    v = round(255 * (100 - i * 10) / 100)
    gd.rectangle([round(i * 1.6 * dpc), 0, round((i * 1.6 + 1.5) * dpc) - 1, GH - 1], fill=(v, v, v))
g.save(os.path.join(OUT, 'prtafptst_gray.jpg'), quality=95, dpi=(300, 300), subsampling=2)
