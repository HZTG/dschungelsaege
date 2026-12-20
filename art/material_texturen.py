# Update 39 (Adrian: "die ganzen Texturen bearbeiten ... alle Huetten"): Detail-Texturen nach Material-Namen.
# Graustufen 32x32, werden in main.gd (glb_mesh -> _detail_tex) mit der Materialfarbe multipliziert, Pixel scharf (nearest).
import os, random
from PIL import Image
D = os.path.join(os.path.dirname(__file__), "..", "textures")
random.seed(39)
S = 32
def save(img, n): img.save(os.path.join(D, n + ".png"))
def clamp(v): return max(0, min(255, int(v * 255)))

# Bretter: 4 waagerechte Bretter, dunkle Fugen, Maserung, versetzte Stoesse, Naegel
img = Image.new("L", (S, S))
for b in range(4):
    base = random.uniform(0.82, 1.0); cut = random.randrange(S)
    for y in range(b * 8, b * 8 + 8):
        for x in range(S):
            v = base * random.uniform(0.93, 1.0)
            if (x * 3 + y * 7 + b * 5) % 13 == 0: v *= 0.86              # Maserung
            if y == b * 8 + 7: v = 0.5                                    # Fuge
            if y == b * 8: v *= 1.06
            if x == cut and y != b * 8 + 7: v = 0.56                      # Brett-Stoss
            if (x == (cut + 2) % S or x == (cut - 2) % S) and y in (b * 8 + 1, b * 8 + 5): v = 0.38  # Naegel
            img.putpixel((x, y), clamp(v))
save(img, "planken")
# Schindeln (Daecher): versetzte Reihen, unten dunkler Schatten
img = Image.new("L", (S, S))
for row in range(4):
    off = 4 if row % 2 else 0
    for y in range(row * 8, row * 8 + 8):
        for x in range(S):
            tile = (x + off) // 8
            v = (0.84 + 0.14 * ((tile * 7 + row * 3) % 5) / 4) * random.uniform(0.94, 1.0)
            if (x + off) % 8 == 0: v *= 0.62
            v *= 1.0 - 0.35 * ((y - row * 8) / 7.0) ** 2                  # Schatten unter der naechsten Reihe
            img.putpixel((x, y), clamp(v))
save(img, "schindeln")
# Stroh / Reet: senkrechte Halme, Buendel-Kanten
img = Image.new("L", (S, S))
halm = [random.uniform(0.78, 1.0) for _ in range(S)]
for x in range(S):
    for y in range(S):
        v = halm[x] * random.uniform(0.9, 1.0)
        if y % 11 == (x * 5) % 3: v *= 0.75
        if y % 16 == 15: v *= 0.65
        img.putpixel((x, y), clamp(v))
save(img, "stroh")
# Stein: unregelmaessige Bruchsteine mit Moertel
img = Image.new("L", (S, S), clamp(0.55))
for row in range(5):
    y0 = row * 7; x = (row * 5) % 9 - 6
    while x < S:
        w = random.randint(7, 12); v0 = random.uniform(0.8, 1.0)
        for yy in range(y0 + 1, min(y0 + 7, S)):
            for xx in range(x + 1, x + w):
                v = v0 * random.uniform(0.9, 1.0)
                if yy == y0 + 1 or xx == x + 1: v *= 1.08
                if yy == y0 + 6 or xx == x + w - 1: v *= 0.82
                img.putpixel((xx % S, yy), clamp(v))
        x += w
save(img, "stein")
# Blatt: kleine Blaetter mit Mittelrippe
img = Image.new("L", (S, S), clamp(0.7))
for _ in range(36):
    cx, cy = random.randrange(S), random.randrange(S); l = random.randint(3, 5); v0 = random.uniform(0.85, 1.0)
    for t in range(-l, l + 1):
        w = int((l - abs(t)) * 0.6) + 1
        for s in range(-w, w + 1):
            v = v0 * (0.78 if s == 0 else 1.0) * (0.86 if abs(s) == w else 1.0)
            img.putpixel(((cx + s) % S, (cy + t) % S), clamp(v))
save(img, "blatt")
# Fell: kurze schraege Strähnen
img = Image.new("L", (S, S), clamp(0.88))
for _ in range(120):
    x, y = random.randrange(S), random.randrange(S); v = random.uniform(0.7, 1.0)
    for k in range(4):
        img.putpixel(((x + k // 2) % S, (y + k) % S), clamp(v * (1.0 - 0.06 * k)))
save(img, "fell")
# Gras-Boden-Busch: Halme fuer Grasbueschel
img = Image.new("L", (S, S))
for x in range(S):
    h = random.uniform(0.75, 1.0)
    for y in range(S):
        img.putpixel((x, y), clamp(h * (0.7 + 0.3 * y / S) * random.uniform(0.95, 1.0)))
save(img, "halme")
print("ok")
