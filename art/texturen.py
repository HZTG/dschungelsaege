# Pixel-Texturen (32x32, grau, wird mit Vertex-/Instanzfarbe multipliziert): Rinde und Laub.
import os, random
from PIL import Image
D = os.path.join(os.path.dirname(__file__), "..", "textures")
random.seed(15)
S = 32
rinde = Image.new("L", (S, S))
cols = [random.uniform(0.75, 1.0) for _ in range(S)]
for x in range(S):
    for y in range(S):
        v = cols[x] * (0.72 if (x % 6 == 0) else 1.0) * random.uniform(0.9, 1.0)   # senkrechte Furchen
        if (y + x * 3) % 11 == 0 and x % 6: v *= 0.8                                  # Querrisse
        rinde.putpixel((x, y), int(v * 255))
rinde.save(os.path.join(D, "rinde.png"))
laub = Image.new("L", (S, S), 200)
for _ in range(70):  # Blatt-Kleckse: heller Kern, dunkler Rand
    cx, cy, r = random.randrange(S), random.randrange(S), random.choice((2, 2, 3))
    for dx in range(-r, r + 1):
        for dy in range(-r, r + 1):
            if dx * dx + dy * dy <= r * r:
                v = 255 if dx * dx + dy * dy < (r - 1) ** 2 + 1 else 160
                laub.putpixel(((cx + dx) % S, (cy + dy) % S), int(v * random.uniform(0.85, 1.0)))
laub.save(os.path.join(D, "laub.png"))
# v17: Texturen der besonderen Baeume
gold = Image.new("L", (S, S))  # Goldrinde: versetzte Schuppen-Platten mit hellem Rand oben
for y in range(S):
    for x in range(S):
        row = y // 6
        px = (x + (row % 2) * 4) % 8
        v = 0.8 + 0.2 * (1 - (y % 6) / 6)
        if px == 0 or y % 6 == 5: v = 0.55
        if y % 6 == 0 and px: v = 1.0
        gold.putpixel((x, y), int(v * random.uniform(0.92, 1.0) * 255))
gold.save(os.path.join(D, "rinde_gold.png"))
boss = Image.new("L", (S, S))  # Uralte Rinde: tiefe, wellige Furchen und Flechten
for x in range(S):
    for y in range(S):
        w = (x + int(2.5 * __import__("math").sin(y * 0.45))) % 8
        v = 0.45 if w < 2 else (0.75 + 0.25 * random.random())
        boss.putpixel((x, y), int(v * 255))
for _ in range(14):
    cx, cy = random.randrange(S), random.randrange(S)
    for dx in range(-1, 2):
        for dy in range(-1, 2):
            boss.putpixel(((cx + dx) % S, (cy + dy) % S), 235)
boss.save(os.path.join(D, "rinde_boss.png"))
kris = Image.new("L", (S, S))  # Kristall: grosse Facetten mit hellen Kanten
for x in range(S):
    for y in range(S):
        f = ((x // 8) + (y // 8) * 3) % 5
        v = 0.7 + f * 0.07
        if x % 8 == 0 or y % 8 == 0 or (x + y) % 16 == 0: v = 1.0
        kris.putpixel((x, y), int(v * 255))
kris.save(os.path.join(D, "kristall.png"))
print("OK")
