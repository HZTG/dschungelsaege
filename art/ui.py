# UI-Grafiken als Pixel-Art (jedes Art-Pixel = 3 Bildschirm-Pixel): Holzschild mit Eisenbeschlaegen, Stoff-Banner,
# Brett-Knoepfe, Pergament-Karten, Leder-Reiter, Balken, HUD-Symbole. Ausgabe: res://ui/*.png (9-Slice-Texturen).
import os, random
from PIL import Image, ImageDraw
D = os.path.join(os.path.dirname(__file__), "..", "ui")
os.makedirs(D, exist_ok=True)
S = 3


def save(img, name):
    img.resize((img.width * S, img.height * S), Image.NEAREST).save(os.path.join(D, name + ".png"))


def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c[:3]) + ((c[3],) if len(c) > 3 else (255,))


def wood_fill(img, box, base, seed, plank=6, grain=True):
    r = random.Random(seed)
    x0, y0, x1, y1 = box
    for y in range(y0, y1):
        p = (y - y0) // plank
        b = shade(base, 1.0 if p % 2 == 0 else 0.9)
        for x in range(x0, x1):
            c = shade(b, 0.93 + r.random() * 0.1)
            if grain and (x * 3 + p * 11 + (y % plank) * 2) % 17 == 0:
                c = shade(b, 0.8)
            if (y - y0) % plank == 0:
                c = shade(base, 0.6)
            img.putpixel((x, y), c)


def rect(img, box, c):
    ImageDraw.Draw(img).rectangle(box, fill=c)


def rivet(img, x, y):
    for (dx, dy, c) in ((0, 0, (225, 225, 230)), (1, 0, (170, 170, 180)), (0, 1, (170, 170, 180)), (1, 1, (90, 90, 100))):
        img.putpixel((x + dx, y + dy), c + (255,))


# ---- Haupt-Panel: dunkles Brett, dicker heller Holzrahmen, Eisenecken mit Nieten (64x64, Rand 16)
W = 64
p = Image.new("RGBA", (W, W), (0, 0, 0, 0))
wood_fill(p, (0, 0, W, W), (122, 78, 42), 1, plank=8)          # Rahmenholz
rect(p, (0, 0, W - 1, W - 1), None)
d = ImageDraw.Draw(p)
d.rectangle((0, 0, W - 1, W - 1), outline=(40, 22, 10, 255))
d.rectangle((1, 1, W - 2, W - 2), outline=(168, 116, 64, 255))
wood_fill(p, (8, 8, W - 8, W - 8), (74, 45, 24), 2, plank=7)    # Innenbrett dunkel
d.rectangle((7, 7, W - 8, W - 8), outline=(40, 22, 10, 255))
d.line((8, W - 9, W - 9, W - 9), fill=(110, 72, 40, 255))
for (cx, cy) in ((0, 0), (W - 14, 0), (0, W - 14), (W - 14, W - 14)):   # Eisenecken
    rect(p, (cx, cy, cx + 13, cy + 13), (70, 72, 80, 255))
    rect(p, (cx + 1, cy + 1, cx + 12, cy + 12), (110, 112, 122, 255))
    rect(p, (cx + 3, cy + 3, cx + 10, cy + 10), (88, 90, 100, 255))
    d.rectangle((cx, cy, cx + 13, cy + 13), outline=(35, 35, 42, 255))
    rivet(p, cx + 3, cy + 3); rivet(p, cx + 9, cy + 9); rivet(p, cx + 9, cy + 3); rivet(p, cx + 3, cy + 9)
save(p, "panel")

# ---- kleines HUD-Panel (32x32, Rand 8): duenner Rahmen, halbtransparentes Brett
p = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
wood_fill(p, (0, 0, 32, 32), (122, 78, 42), 3, plank=8)
wood_fill(p, (4, 4, 28, 28), (70, 42, 22), 4, plank=6)
d = ImageDraw.Draw(p)
d.rectangle((0, 0, 31, 31), outline=(40, 22, 10, 255))
d.rectangle((3, 3, 28, 28), outline=(40, 22, 10, 255))
for (cx, cy) in ((1, 1), (28, 1), (1, 28), (28, 28)):
    rivet(p, min(cx, 29), min(cy, 29))
for y in range(4, 28):
    for x in range(4, 28):
        c = p.getpixel((x, y)); p.putpixel((x, y), c[:3] + (225,))
save(p, "hud")

# ---- Banner (Stoff mit gefalteten Enden), 9-Slice horizontal: 48x18, Rand 12
def banner(name, col):
    b = Image.new("RGBA", (48, 18), (0, 0, 0, 0))
    d = ImageDraw.Draw(b)
    dark = shade(col, 0.55)
    d.polygon([(0, 4), (10, 4), (10, 17), (0, 17), (4, 10)], fill=dark)       # Enden
    d.polygon([(47, 4), (37, 4), (37, 17), (47, 17), (43, 10)], fill=dark)
    rect(b, (6, 1, 41, 14), col)
    for x in range(6, 42):
        b.putpixel((x, 1), shade(col, 1.25)); b.putpixel((x, 14), shade(col, 0.7))
        if x % 3 == 0:
            b.putpixel((x, 3), shade(col, 1.12)); b.putpixel((x, 12), shade(col, 0.85))
    d.rectangle((6, 0, 41, 15), outline=(45, 15, 10, 255))
    d.polygon([(6, 15), (10, 15), (10, 17)], fill=shade(col, 0.35))
    d.polygon([(41, 15), (37, 15), (37, 17)], fill=shade(col, 0.35))
    save(b, name)
banner("banner", (196, 52, 40, 255))
banner("banner_green", (60, 140, 60, 255))
banner("banner_gold", (220, 160, 40, 255))

# ---- Knoepfe: dickes Brett mit Goldleiste und Bolzen, 3D-Kante unten (32x16, Rand 6)
def button(name, base, edge, trim, press=False):
    b = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    top = 2 if press else 0
    rect(b, (0, 3 + top, 31, 15), edge)                                 # Unterkante
    wood_fill(b, (1, top + 1, 31, 12 + top), base, 9, plank=5)
    d = ImageDraw.Draw(b)
    d.rectangle((0, top, 31, 12 + top), outline=(45, 22, 8, 255))
    d.line((1, top + 1, 30, top + 1), fill=trim)
    rivet(b, 2, top + 5); rivet(b, 28, top + 5)
    if press:
        rect(b, (0, 0, 31, 1), (0, 0, 0, 0))
    save(b, name)
button("btn", (232, 168, 60, 255), (128, 72, 20, 255), (255, 228, 140, 255))
button("btn_hover", (250, 196, 86, 255), (140, 82, 24, 255), (255, 244, 180, 255))
button("btn_press", (214, 148, 48, 255), (110, 60, 16, 255), (240, 200, 110, 255), True)
button("btn_off", (110, 106, 98, 255), (60, 58, 54, 255), (150, 146, 138, 255))
button("btn_green", (110, 190, 80, 255), (50, 100, 35, 255), (190, 240, 150, 255))

# ---- Reiter (Leder-Anhaenger mit Naht), 24x14, Rand 6
def tab(name, base):
    t = Image.new("RGBA", (24, 14), (0, 0, 0, 0))
    d = ImageDraw.Draw(t)
    d.polygon([(0, 0), (23, 0), (23, 10), (20, 13), (3, 13), (0, 10)], fill=base, outline=(40, 20, 10, 255))
    for x in range(3, 21, 2):
        t.putpixel((x, 2), shade(base, 1.35)); t.putpixel((x, 10), shade(base, 1.35))
    save(t, name)
tab("tab", (120, 72, 40, 255))
tab("tab_on", (196, 52, 40, 255))

# ---- Pergament-Karte mit Nagel oben (40x40, Rand 10) + dunkle (gesperrt)
def card(name, base, nail=True):
    r = random.Random(5)
    c = Image.new("RGBA", (40, 40), (0, 0, 0, 0))
    for y in range(2, 40):
        for x in range(1, 39):
            edge = min(x - 1, 38 - x, y - 2, 39 - y)
            if edge == 0 and r.random() < 0.35:
                continue  # ausgefranster Rand
            col = shade(base, 0.92 + r.random() * 0.1)
            if edge < 2:
                col = shade(base, 0.78)
            c.putpixel((x, y), col)
    for (x, y) in ((4, 30), (33, 8), (20, 33), (8, 12)):  # Flecken
        c.putpixel((x, y), shade(base, 0.8)); c.putpixel((x + 1, y), shade(base, 0.85))
    if nail:
        rect(c, (18, 0, 21, 3), (90, 90, 100, 255)); rect(c, (19, 0, 20, 2), (200, 200, 210, 255))
    save(c, name)
card("card", (238, 214, 164, 255))
card("card_off", (128, 116, 98, 255))
card("card_max", (196, 228, 150, 255))

# ---- Balken: Holzrahmen (24x10, Rand 4) und Fuellungen (8x6, glaenzend)
bf = Image.new("RGBA", (24, 10), (0, 0, 0, 0))
d = ImageDraw.Draw(bf)
rect(bf, (0, 0, 23, 9), (40, 22, 10, 255)); rect(bf, (1, 1, 22, 8), (122, 78, 42, 255)); rect(bf, (2, 2, 21, 7), (28, 18, 10, 255))
save(bf, "bar")
for name, col in (("fill_gold", (250, 190, 50, 255)), ("fill_blue", (80, 190, 255, 255)), ("fill_green", (110, 210, 80, 255)), ("fill_wood", (200, 130, 60, 255))):
    f = Image.new("RGBA", (8, 6), col)
    for x in range(8):
        f.putpixel((x, 0), shade(col, 1.3)); f.putpixel((x, 1), shade(col, 1.15)); f.putpixel((x, 5), shade(col, 0.7))
    save(f, name)

# ---- HUD-Symbole (16x16)
co = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
d = ImageDraw.Draw(co)
d.ellipse((1, 1, 14, 14), fill=(180, 110, 20, 255)); d.ellipse((1, 0, 14, 13), fill=(250, 196, 50, 255)); d.ellipse((3, 2, 12, 11), fill=(232, 168, 34, 255))
d.rectangle((7, 4, 8, 9), fill=(255, 236, 140, 255)); d.point([(4, 3), (5, 2)], fill=(255, 250, 220, 255))
d.ellipse((1, 0, 14, 13), outline=(110, 60, 10, 255))
save(co, "coin")
bag = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
d = ImageDraw.Draw(bag)
d.rectangle((5, 1, 10, 4), fill=(110, 70, 36, 255)); d.ellipse((1, 3, 14, 15), fill=(150, 96, 50, 255)); d.ellipse((3, 5, 12, 13), fill=(176, 116, 62, 255))
d.rectangle((4, 4, 11, 5), fill=(90, 56, 28, 255)); d.ellipse((1, 3, 14, 15), outline=(60, 34, 14, 255)); d.rectangle((7, 8, 8, 10), fill=(230, 190, 80, 255))
save(bag, "bag")
sh = Image.new("RGBA", (20, 22), (0, 0, 0, 0))  # Level-Schild
d = ImageDraw.Draw(sh)
d.polygon([(1, 1), (18, 1), (18, 12), (10, 20), (9, 20), (1, 12)], fill=(60, 120, 190, 255), outline=(20, 30, 60, 255))
d.polygon([(3, 3), (16, 3), (16, 11), (10, 17), (9, 17), (3, 11)], fill=(80, 160, 240, 255))
d.line((3, 3, 16, 3), fill=(170, 220, 255, 255))
save(sh, "shield")
x = Image.new("RGBA", (14, 14), (0, 0, 0, 0))  # Schliessen-Knopf (rotes Holzschild mit X)
d = ImageDraw.Draw(x)
d.rectangle((0, 0, 13, 13), fill=(160, 40, 30, 255), outline=(50, 12, 8, 255)); d.line((1, 1, 12, 1), fill=(220, 90, 70, 255))
d.line((4, 4, 9, 9), fill=(255, 235, 200, 255), width=2); d.line((9, 4, 4, 9), fill=(255, 235, 200, 255), width=2)
save(x, "close")
print("ok")
