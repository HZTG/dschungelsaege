# Update 171: Opas zerrissene Schatzkarte -> icons/vb_s0..3.png (oben links, oben rechts, unten links, unten rechts)
# Echte Lage: Camp (0, 270), Waldwege wie main.trail_angle, der Stumpf aus verborgen.gd (Selbsttest druckt den Ort). Norden ist oben.
# Aufruf: python3 art/schatzkarte.py
import math, os, random
from PIL import Image, ImageDraw, ImageFilter
random.seed(171)
D = os.path.dirname(os.path.abspath(__file__))
B, H = 1200, 880                          # doppelt so groß gemalt, dann verkleinert
STUMPF = (28.2, 387.4); STUECK = (40.7, 418.5)
MX, MZ, S = 15, 352, 4.6                   # Mitte des Blatts, Pixel je Meter
def p(x, z): return (B / 2 + (x - MX) * S, H / 2 + (z - MZ) * S)
TINTE = (92, 56, 30); ROT = (190, 44, 30)
im = Image.new("RGB", (B, H), (232, 210, 160)); px = im.load()
fleck = Image.effect_noise((B // 16, H // 16), 60).resize((B, H), Image.BICUBIC); korn = Image.effect_noise((B // 4, H // 4), 40).resize((B, H), Image.NEAREST)
for y in range(H):
    for x in range(B):
        r = min(x, y, B - x, H - y); k = 1 + (fleck.getpixel((x, y)) - 128) / 900 + (korn.getpixel((x, y)) - 128) / 1500 - max(0, 60 - r) / 260
        px[x, y] = tuple(int(min(255, c * k)) for c in (232, 210, 160))
d = ImageDraw.Draw(im)
def strich(pts, f=TINTE, w=6, wackel=2.5):
    q = []
    for a, b in zip(pts, pts[1:]):
        n = max(2, int(math.dist(a, b) / 14))
        q += [(a[0] + (b[0] - a[0]) * i / n + random.uniform(-wackel, wackel), a[1] + (b[1] - a[1]) * i / n + random.uniform(-wackel, wackel)) for i in range(n)]
    q.append(pts[-1])
    for i, (a, b) in enumerate(zip(q, q[1:])): d.line([a, b], fill=f, width=w); d.ellipse([b[0] - w / 2 + .5, b[1] - w / 2 + .5, b[0] + w / 2 - .5, b[1] + w / 2 - .5], fill=f)
def weg(k):
    pts = []
    for r in range(50, 220, 6):
        a = k * math.tau / 7 + .3 + .22 * math.sin(r / 150 + k * 1.7) * min(1, r / 250); pts.append(p(math.cos(a) * r, 270 + math.sin(a) * r))
    return pts
wege = [weg(k) for k in range(7)]
def nah(q, dist): return any(math.dist(q, w) < dist for pts in wege for w in pts)
def baum(x, y, g):
    if random.random() < .55:
        for i in range(3): strich([(x - g * (.75 - .18 * i), y - g * .5 * i), (x, y - g * (.75 + .5 * i)), (x + g * (.75 - .18 * i), y - g * .5 * i)], w=5, wackel=1)
        strich([(x, y), (x, y + g * .4)], w=6, wackel=1)
    else:
        strich([(x + g * .62 * math.cos(a / 9 * math.tau), y - g * .7 + g * .55 * math.sin(a / 9 * math.tau)) for a in range(10)], w=5, wackel=2.5); strich([(x, y - g * .15), (x, y + g * .45)], w=7, wackel=1)
for pts in wege:                          # Wege gestrichelt
    for i in range(0, len(pts) - 1, 2): strich([pts[i], pts[i + 1]], (150, 104, 60), 9, 1.5)
SX, SY = p(*STUMPF); CX, CY = p(0, 270)
orte = []
for _ in range(900):
    q = (random.uniform(50, B - 50), random.uniform(90, H - 60))
    if nah(q, 48) or math.dist(q, (SX, SY)) < 135 or math.dist(q, (CX, CY)) < 250 or math.dist(q, (170, 740)) < 130 or math.dist(q, (B - 150, H - 130)) < 125 or any(math.dist(q, o) < 74 for o in orte): continue
    orte.append(q)
for q in sorted(orte, key=lambda q: q[1]): baum(q[0], q[1], random.uniform(26, 38))
strich([(CX + 212 * math.cos(a / 30 * math.tau), CY + 212 * math.sin(a / 30 * math.tau)) for a in range(31)], w=7)      # Zaun ums Camp
for a in range(24): x, y = CX + 212 * math.cos(a / 24 * math.tau), CY + 212 * math.sin(a / 24 * math.tau); strich([(x, y - 14), (x, y + 10)], w=6, wackel=1)
for dx, g in ((-90, 60), (70, 76)): x, y = CX + dx, CY + 120; strich([(x, y), (x, y - g * .7), (x + g / 2, y - g * 1.25), (x + g, y - g * .7), (x + g, y), (x, y)], w=6, wackel=1.5); strich([(x + g * .38, y), (x + g * .38, y - g * .4), (x + g * .62, y - g * .4), (x + g * .62, y)], w=5, wackel=1)
fx, fy = CX, CY + 62; strich([(fx - 34, fy + 18), (fx + 34, fy)], w=8); strich([(fx - 34, fy), (fx + 34, fy + 18)], w=8); strich([(fx - 20, fy), (fx - 8, fy - 48), (fx + 2, fy - 20), (fx + 14, fy - 40), (fx + 22, fy)], ROT, 7, 2)
x, y = SX, SY                              # Stumpf mit Schild und dem roten Kreuz
strich([(x - 46, y + 26), (x - 32, y - 18), (x + 32, y - 18), (x + 46, y + 26)], w=8); strich([(x + 32 * math.cos(a / 14 * math.tau), y - 18 + 11 * math.sin(a / 14 * math.tau)) for a in range(15)], w=6, wackel=1); strich([(x + 14 * math.cos(a / 10 * math.tau), y - 18 + 5 * math.sin(a / 10 * math.tau)) for a in range(11)], w=4, wackel=.6)
strich([(x + 86, y + 26), (x + 86, y - 24)], w=7, wackel=1); strich([(x + 56, y - 24), (x + 118, y - 24), (x + 118, y - 66), (x + 56, y - 66), (x + 56, y - 24)], w=6, wackel=1.2); [strich([(x + 66, y - 56 + i * 11), (x + 106, y - 56 + i * 11)], w=4, wackel=1) for i in range(3)]
for sg in (-1, 1): strich([(x - 62, y - 8 - 62 * sg), (x + 62, y - 8 + 62 * sg)], ROT, 17, 3)
gx, gy = 170, 740                          # Kompass
strich([(gx + 58 * math.cos(a / 24 * math.tau), gy + 58 * math.sin(a / 24 * math.tau)) for a in range(25)], w=5, wackel=1); d.polygon([(gx, gy - 78), (gx + 15, gy), (gx - 15, gy)], fill=ROT); d.polygon([(gx, gy + 78), (gx + 15, gy), (gx - 15, gy)], fill=TINTE); strich([(gx - 12, gy - 88), (gx - 12, gy - 116), (gx + 12, gy - 88), (gx + 12, gy - 116)], w=6, wackel=.8)
# Ein Affe aus Stoff winkt am Rand: Herr Klops
kx, ky = B - 150, H - 130; strich([(kx + 40 * math.cos(a / 14 * math.tau), ky + 36 * math.sin(a / 14 * math.tau)) for a in range(15)], w=6, wackel=1.4)
for sg in (-1, 1): strich([(kx + sg * 46 + 15 * math.cos(a / 9 * math.tau), ky - 4 + 15 * math.sin(a / 9 * math.tau)) for a in range(10)], w=5, wackel=1); d.ellipse([kx + sg * 15 - 5, ky - 13, kx + sg * 15 + 5, ky - 3], fill=TINTE)
strich([(kx - 18, ky + 13), (kx, ky + 22), (kx + 18, ky + 13)], w=5, wackel=1)
im = im.resize((B // 2, H // 2), Image.LANCZOS).convert("RGBA"); b, h = im.size
def riss(n, amp): v = 0; o = []; [o.append(v := max(-amp, min(amp, v + random.uniform(-3.2, 3.2)))) for _ in range(n)]; return o
rx, ry = riss(h, 13), riss(b, 13); ra = [riss(max(b, h), 5) for _ in range(4)]
rx = [r * min(1, abs(i - h / 2) / 30 + .1) for i, r in enumerate(rx)]
for i in range(4):
    t = Image.new("RGBA", (b, h)); q, o = im.load(), t.load()
    for y in range(h):
        for x in range(b):
            links = x < b / 2 + rx[y]; oben = y < h / 2 + ry[x]
            if (0 if links else 1) + (0 if oben else 2) != i: continue
            if x < 6 + ra[0][y] or x > b - 7 - ra[1][y] or y < 6 + ra[2][x] or y > h - 7 - ra[3][x]: continue
            rand_ = min(abs(x - b / 2 - rx[y]), abs(y - h / 2 - ry[x])); c = q[x, y]
            o[x, y] = c if rand_ > 2.5 else (*[min(255, int(v * 1.12 + 12)) for v in c[:3]], 255)
    # Alle Stücke bleiben in ihrem Viertel, der Riss ragt höchstens 14 Pixel hinüber: jedes Bild ist 320 x 240
    ox, oy = (0 if i % 2 == 0 else b // 2 - 20), (0 if i < 2 else h // 2 - 20)
    t.crop((ox, oy, ox + 320, oy + 240)).save(os.path.join(D, "..", "icons", "vb_s%d.png" % i))
im.convert("RGB").save("/tmp/claude-0/r168-suche171-tmp/karte.png")
