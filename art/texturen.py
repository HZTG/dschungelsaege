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
print("OK")
