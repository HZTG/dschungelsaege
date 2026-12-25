# Acht Höhlenmalereien (geschichten.gd BILD_TEXT, Fund 195) -> icons/mal_0..7.png. Nur die Form, die Ocker-Farbe macht geschichten._ocker.
# Gemalt wie mit dem Finger: Strichmännchen, volle Flächen, rauer Rand. python art/hoehlenbilder.py
import os, math, random
from PIL import Image, ImageDraw, ImageFilter
AUS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "icons")
G = 512  # malt groß, speichert klein
d = None

def strich(*p, w=13):
    d.line(p, fill=255, width=w, joint="curve")
    for x, y in p: d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)
def punkt(x, y, r, r2=None): d.ellipse((x - r, y - (r2 or r), x + r, y + (r2 or r)), fill=255)
def ring(x, y, r, w=11): d.ellipse((x - r, y - r, x + r, y + r), outline=255, width=w)
def weg(x, y, r, r2=None): d.ellipse((x - r, y - (r2 or r), x + r, y + (r2 or r)), fill=0)

def mensch(x, y, g=1.0, arme=((-34, 20), (34, 20)), beine=((-22, 62), (22, 62))):
    """Füße etwa bei y, Größe g; arme/beine = Enden ab Schulter und Hüfte"""
    h = y - 62 * g
    s = h - 58 * g
    strich((x, h), (x, s), w=int(17 * g))
    punkt(x, s - 26 * g, 19 * g)
    for a in arme: strich((x, s + 6 * g), (x + a[0] * g, s + a[1] * g), w=int(11 * g))
    for b in beine: strich((x, h), (x + b[0] * g, h + b[1] * g), w=int(12 * g))
    return s
def affe(x, y, g=1.0, krone=None, arme=((-40, -20), (40, -20))):
    punkt(x, y - 42 * g, 27 * g, 36 * g); punkt(x, y - 98 * g, 27 * g)
    for s in (-1, 1):
        punkt(x + s * 29 * g, y - 102 * g, 11 * g); strich((x + s * 10 * g, y - 20 * g), (x + s * 26 * g, y), w=int(14 * g))
        a = arme[(s + 1) // 2]
        strich((x + s * 16 * g, y - 62 * g), (x + a[0] * g, y - 62 * g + a[1] * g), w=int(11 * g))
    strich((x + 18 * g, y - 16 * g), (x + 52 * g, y - 12 * g), (x + 62 * g, y - 40 * g), (x + 48 * g, y - 52 * g), w=int(8 * g))  # Schwanz
    weg(x - 9 * g, y - 100 * g, 5 * g); weg(x + 9 * g, y - 100 * g, 5 * g)
    if krone == "banane": strich((x - 30 * g, y - 142 * g), (x - 12 * g, y - 128 * g), (x + 12 * g, y - 128 * g), (x + 30 * g, y - 142 * g), w=int(15 * g))
    if krone == "krone":
        d.polygon([(x + a * g, y - b * g) for a, b in ((-30, 124), (-34, 164), (-14, 144), (0, 172), (14, 144), (34, 164), (30, 124))], fill=255)
def stamm(x, y, l=80, w=22): strich((x - l / 2, y), (x + l / 2, y), w=w); weg(x + l / 2, y, 5)
def banane(x, y, g=1.0, dr=1): strich((x - 20 * g, y - 10 * g * dr), (x, y + 6 * g * dr), (x + 20 * g, y - 10 * g * dr), w=int(13 * g))
def baum(x, y, h, b):
    d.polygon([(x - b * .3, y), (x - b * .17, y - h * .5), (x - b * .17, y - h), (x + b * .17, y - h), (x + b * .17, y - h * .5), (x + b * .3, y)], fill=255)
    for dx, dy, r in ((-.45, -.95, .4), (.45, -.95, .4), (0, -1.12, .5)): punkt(x + b * dx, y + h * dy, b * r)

def b0():  # ein Mensch mit Axt vor riesigen Bäumen, daneben Striche
    baum(330, 470, 330, 130); baum(200, 470, 260, 96); baum(452, 470, 230, 84)
    s = mensch(76, 470, 1.15, arme=((-30, 34), (44, -8)))
    strich((138, 420), (120, 300), w=11)
    d.polygon([(114, 296), (160, 280), (168, 334), (122, 326)], fill=255)
    for i in range(6): strich((26 + i * 24, 60), (30 + i * 24, 128), w=10)
    strich((18, 116), (172, 74), w=9)
def b1():  # Affen klauen Holz, einer trägt eine Banane als Krone
    affe(112, 470, 1.5, "banane", ((-52, 6), (46, -52)))
    affe(286, 470, 1.15, None, ((-32, -84), (32, -84))); stamm(286, 312, 150, 34)
    affe(436, 470, .9, None, ((-28, -88), (28, -88))); stamm(436, 344, 118, 28)
    for x, y in ((330, 236), (440, 236), (385, 200)): punkt(x, y, 30); weg(x, y, 17); punkt(x, y, 8)  # der Holzstapel, von vorn
def b2():  # Affe mit echter Krone auf einem Bananen-Berg, alle verbeugen sich
    for r in range(4):
        for i in range(r + 2): banane(256 + (i - (r + 1) / 2) * 52, 312 + r * 48, 1.15, 1)
    affe(256, 292, 1.45, "krone", ((-52, 24), (52, 24)))
    for s in (-1, 1):  # knien, Kopf am Boden, Arme nach vorn
        x = 256 + s * 186
        punkt(x - s * 46, 440, 21); strich((x - s * 20, 428), (x + s * 14, 392), (x + s * 44, 424), w=24)
        strich((x + s * 44, 424), (x + s * 8, 464), (x + s * 58, 466), w=13); strich((x - s * 16, 430), (x - s * 74, 470), w=11)
def b3():  # der Baum mit Gesicht läuft, die Menschen rennen weg
    punkt(320, 130, 120, 84); punkt(230, 170, 60); punkt(412, 168, 62)
    d.polygon([(268, 170), (372, 170), (384, 350), (256, 350)], fill=255)
    strich((276, 340), (232, 410), (196, 468), w=30); strich((362, 340), (404, 410), (440, 440), w=30)
    strich((268, 240), (196, 260), (168, 214), w=18); strich((374, 240), (444, 262), (470, 216), w=18)
    weg(298, 226, 13); weg(342, 226, 13); d.arc((286, 240, 354, 300), 10, 170, fill=0, width=12)
    for x, g in ((60, .95), (150, .8)): mensch(x, 474, g, arme=((-36, -30), (30, -38)), beine=((-40, 40), (30, 56)))
def b4():  # kleines Licht mit Flügeln zeigt den Weg
    baum(46, 470, 330, 92); baum(470, 470, 350, 92)
    punkt(256, 150, 24)
    for s in (-1, 1): d.polygon([(256 + s * 16, 150), (256 + s * 78, 92), (256 + s * 86, 146), (256 + s * 40, 168)], fill=255); d.polygon([(256 + s * 14, 160), (256 + s * 62, 214), (256 + s * 30, 200)], fill=255)
    for i in range(10):
        a = i * math.tau / 10 + .3
        if abs(math.sin(a)) > .5: strich((256 + math.cos(a) * 46, 150 + math.sin(a) * 46), (256 + math.cos(a) * 76, 150 + math.sin(a) * 76), w=8)
    for i in range(6): punkt(256 + math.sin(i * 1.3) * 34, 250 + i * 40, 7 + i * 1.5)
    mensch(170, 474, .85, arme=((-26, 30), (36, -40))); mensch(346, 474, .75, arme=((-34, -38), (26, 28)))
def b5():  # Kokosnüsse fallen, ein Mensch liegt platt, die anderen helfen
    strich((420, 470), (436, 300), (404, 130), w=26)
    for a in (-2.9, -2.3, -1.4, -.5, .1): strich((404, 126), (404 + math.cos(a) * 60, 126 + math.sin(a) * 46), (404 + math.cos(a) * 112, 126 + math.sin(a) * 46 + 44), w=18)
    for x, y in ((330, 176), (246, 244), (168, 160), (290, 330)): punkt(x, y, 21); strich((x - 6, y - 34), (x - 6, y - 58), w=6); strich((x + 10, y - 34), (x + 10, y - 50), w=6)
    punkt(150, 446, 21); strich((178, 452), (270, 456), w=20); strich((270, 456), (330, 440), w=12); strich((270, 458), (332, 468), w=12); strich((196, 452), (214, 420), w=11)
    mensch(74, 474, .95, arme=((38, 26), (30, 44))); mensch(362, 474, .85, arme=((-38, 26), (-30, 44)))
def b6():  # Steinkreis, in der Mitte schwebt das goldene Blatt
    for i in range(9):
        a = i * math.tau / 9 + .35
        x, y = 256 + math.cos(a) * 190, 380 + math.sin(a) * 74; h = 74 + 20 * math.sin(a)
        d.polygon([(x - 25, y), (x - 19, y - h), (x + 15, y - h - 8), (x + 25, y)], fill=255)
    d.polygon([(256, 60), (318, 130), (322, 196), (256, 258), (190, 196), (194, 130)], fill=255)
    d.line((256, 86, 256, 232), fill=0, width=9)
    for k in range(3):
        for s in (-1, 1): d.line((256, 214 - k * 40, 256 + s * 38, 180 - k * 38), fill=0, width=7)
    strich((256, 256), (262, 294), w=11)
    for i in range(12):
        a = i * math.tau / 12
        if math.sin(a) < .7: strich((256 + math.cos(a) * 104, 158 + math.sin(a) * 112), (256 + math.cos(a) * 134, 158 + math.sin(a) * 140), w=9)
def b7():  # das dicke gemütliche Tier trägt die schlafenden Menschen heim
    d.rounded_rectangle((60, 280, 390, 430), 74, fill=255); d.rounded_rectangle((346, 236, 492, 350), 40, fill=255)
    punkt(372, 230, 17); punkt(412, 226, 17); d.arc((404, 262, 444, 290), 0, 180, fill=0, width=9); d.line((450, 322, 492, 316), fill=0, width=8); weg(474, 280, 7)
    for x in (108, 172, 296, 354): strich((x, 410), (x, 468), w=36)
    for x in (92, 200):  # liegen auf dem Rücken, die Knie hoch
        punkt(x, 232, 20); strich((x + 30, 256), (x + 60, 254), w=22); strich((x + 60, 254), (x + 78, 216), (x + 92, 258), w=12)
    for x, y, g in ((250, 176, 1.1), (300, 120, 1.5), (362, 56, 1.9)): strich((x - 14 * g, y - 14 * g), (x + 14 * g, y - 14 * g), (x - 14 * g, y + 14 * g), (x + 14 * g, y + 14 * g), w=int(9 * g))

random.seed(196)
for k, f in enumerate((b0, b1, b2, b3, b4, b5, b6, b7)):
    im = Image.new("L", (G, G)); d = ImageDraw.Draw(im); f()
    korn = Image.effect_noise((G // 6, G // 6), 90).resize((G, G), Image.BICUBIC)  # rauer Fels: Rand franst, Farbe fleckig
    rauh = Image.effect_noise((G // 3, G // 3), 60).resize((G, G), Image.BICUBIC)
    weich = im.filter(ImageFilter.GaussianBlur(4))
    a = Image.new("L", (G, G))
    a.putdata([0 if w + (n - 128) * .5 < 112 else max(150, min(255, 225 + int((m - 128) * .4))) for w, n, m in zip(*(b.get_flattened_data() for b in (weich, rauh, korn)))])
    klein = a.resize((192, 192), Image.LANCZOS)
    aus = Image.new("RGBA", (192, 192), (40, 40, 40, 0)); aus.putalpha(klein)
    aus.save(os.path.join(AUS, "mal_%d.png" % k), optimize=True)
