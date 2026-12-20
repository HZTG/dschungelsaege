# Update 56 Fenster mit Seele: haengende Ranke mit Blaettern und Bluete (oben an den Fensterecken), Blatt und Gluehwuermchen
# fuer die Teilchen hinter dem Fenster. Pixel-Art wie art/ui.py (1 Art-Pixel = 3 Bildschirm-Pixel).
import os, math, random
from PIL import Image
D = os.path.join(os.path.dirname(__file__), "..", "ui")
S = 3


def save(img, name):
    img.resize((img.width * S, img.height * S), Image.NEAREST).save(os.path.join(D, name + ".png"))


def leaf(img, cx, cy, ang, ln, col):
    dx, dy = math.cos(ang), math.sin(ang)
    for t in range(ln):
        w = int(round(math.sin(math.pi * (t + 0.5) / ln) * 2.2))
        for o in range(-w, w + 1):
            x, y = int(round(cx + dx * t - dy * o)), int(round(cy + dy * t + dx * o))
            if 0 <= x < img.width and 0 <= y < img.height:
                c = col if o <= 0 else tuple(int(v * 0.78) for v in col[:3]) + (255,)
                if o == 0 and t > 0:
                    c = tuple(int(v * 0.65) for v in col[:3]) + (255,)
                img.putpixel((x, y), c)


r = random.Random(7)
W, H = 46, 120
img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
STEM = (60, 95, 40, 255); STEM2 = (40, 70, 30, 255)
LEAVES = [(90, 160, 60, 255), (70, 140, 55, 255), (110, 175, 70, 255)]
# zwei Hauptstraenge haengen von oben links herab und schwingen leicht
for strand, (x0, ln, ph) in enumerate([(8, 112, 0.0), (22, 78, 1.7), (34, 50, 3.1)]):
    pts = []
    for y in range(ln):
        x = x0 + math.sin(y / 13.0 + ph) * 3.5
        pts.append((x, y))
        for w in (0, 1):
            xi = int(round(x)) + w
            if 0 <= xi < W:
                img.putpixel((xi, y), STEM if w == 0 else STEM2)
    for k, (x, y) in enumerate(pts[4::7]):
        side = 1 if k % 2 == 0 else -1
        leaf(img, x + side, y, math.pi / 2 + side * 0.9 + r.uniform(-0.2, 0.2), r.randint(6, 9), r.choice(LEAVES))
    bx, by = pts[-1]
    for dx, dy, c in [(0, 0, (255, 210, 90, 255)), (-2, 0, (240, 110, 150, 255)), (2, 0, (240, 110, 150, 255)), (0, -2, (240, 110, 150, 255)), (0, 2, (240, 110, 150, 255))]:
        for ox in (0, 1):
            for oy in (0, 1):
                xx, yy = int(bx) + dx + ox - 1, int(by) + dy + oy
                if 0 <= xx < W and 0 <= yy < H:
                    img.putpixel((xx, yy), c)
# dichtes Blattpolster oben (liegt auf dem Rahmen)
for k in range(16):
    leaf(img, r.uniform(0, 40), r.uniform(0, 6), r.uniform(0, math.tau), r.randint(6, 10), r.choice(LEAVES))
save(img, "ranke")

b = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
leaf(b, 1, 5, -0.3, 9, (110, 170, 60, 255))
save(b, "blatt")
g = Image.new("RGBA", (5, 5), (0, 0, 0, 0))
for x in range(5):
    for y in range(5):
        d = abs(x - 2) + abs(y - 2)
        if d <= 2:
            g.putpixel((x, y), (255, 240, 140, 255 if d == 0 else (170 if d == 1 else 70)))
save(g, "gluehwurm")
