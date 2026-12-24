# Update 184 Mitspielen in der Band -> models/bandheld.glb. Blender: z oben, Vorderseite +Y (= Godot -Z).
# Die Notenbahn ist ein langes Griffbrett auf zwei Böcken: vorn (y = 0) steht der Spieler, hinten sitzt der Kopf mit vier Wirbeln.
# Noten sind Baumscheiben mit einem Zeichen je Saite, dazu Knöpfe, Bundstäbe, Harz-Glas und die Tafel für die Bestenliste.
# Aufruf: python art/bandheld184.py [-- Ordner für Vorschau-Bilder]
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
from figur_kit import glied, kugel
M = os.path.join(os.path.dirname(__file__), "..", "models")
VOR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ""
pi = math.pi
random.seed(184)
WL = mat("WoodLight", (0.8, 0.58, 0.35)); WM = mat("WoodMid", (0.5, 0.32, 0.19)); WD = mat("WoodDark", (0.33, 0.2, 0.12)); RINDE = mat("Rinde", (0.36, 0.23, 0.14)); PERL = mat("Perlmutt", (0.93, 0.88, 0.76))
GOLD = mat("Gold", (0.95, 0.74, 0.25), 0.4, 0.4); LICHTH = mat("HolzHell", (0.93, 0.78, 0.55)); LAUB = mat("Laub", (0.38, 0.62, 0.25))
FARBEN = [mat("BahnLila", (0.62, 0.4, 0.88)), mat("BahnTuerkis", (0.16, 0.74, 0.72)), mat("BahnKoralle", (0.98, 0.48, 0.4)), mat("BahnLimette", (0.68, 0.84, 0.24))]
GLUT = mat("GoldNote", (1.0, 0.6, 0.06), emit=(0.22, 0.11, 0.0)); HARZ = mat("HarzGlow", (0.95, 0.42, 0.04), emit=(0.35, 0.12, 0.0)); GLASM = mat("GlasRand", (0.75, 0.9, 0.88), 0.1, 0.2)
X = [-0.57, -0.19, 0.19, 0.57]
L = 4.6
out = []
def N(s, name, origin=(0, 0, 0)): out.append(join(s, name, origin=origin))

# ---------------------------------------------------------------- Hals: Bretter, Rinde an den Seiten, Einlagen, Kopf mit Wirbeln
s = [box((1.62, L, 0.09), (0, L / 2, -0.045), WM, 0.01)]
for q in (-1, 1):
    pts = [(q * (0.82 + random.uniform(-0.02, 0.03)), y * L / 9, -0.02 + random.uniform(-0.015, 0.02)) for y in range(10)]
    s.append(glied(pts, [0.075 + random.uniform(-0.012, 0.012) for _ in pts], RINDE, 6))
    for y in (0.9, 2.3, 3.6): s.append(ico(0.1, (q * 0.86, y + q * 0.25, 0.03), LAUB, 1, (0.7, 1.2, 0.5)))
for x in X: s.append(box((0.025, L, 0.012), (x, L / 2, 0.005), PERL))
s.append(box((1.5, 0.03, 0.012), (0, 0.3, 0.004), WD))
kopf = [(-0.8, L - 0.02), (0.8, L - 0.02), (0.98, L + 0.25), (0.86, L + 0.62), (0.45, L + 0.78), (0, L + 0.7), (-0.45, L + 0.78), (-0.86, L + 0.62), (-0.98, L + 0.25)]
s.append(prism(kopf, 0.1, (0, 0, -0.05), WD, 0.0, plane='XY'))
for k, (x, y) in enumerate(((-0.72, 0.2), (-0.66, 0.5), (0.66, 0.5), (0.72, 0.2))):
    s += [cyl(0.06, 0.16, (x, L + y, 0.08), WL, 8), ico(0.085, (x, L + y, 0.2), FARBEN[k], 1, (1.3, 0.8, 0.8))]
s += [cyl(0.24, 0.05, (0, L + 0.38, 0.03), RINDE, 14), cyl(0.21, 0.06, (0, L + 0.38, 0.035), LICHTH, 14), cyl(0.12, 0.065, (0, L + 0.38, 0.036), WL, 12), cyl(0.05, 0.07, (0, L + 0.38, 0.037), WM, 8)]
N(s, "Hals")
# zwei Böcke aus Ästen, oben passend zur Schräge (6 Grad), die Bahn liegt vorn auf 0,72 m
s = []
for y in (0.45, 3.9):
    h = 0.72 + y * math.tan(math.radians(6)) - 0.13
    s.append(glied([(-0.7, y, h), (0.7, y, h)], [0.06, 0.06], WD, 6))
    for q in (-1, 1):
        for v in (-1, 1): s.append(glied([(q * 0.56, y, h), (q * 0.72, y + v * 0.26, 0)], [0.05, 0.045], WL, 6))
N(s, "Boecke")
# Bundstäbe, kommen mit den Schlägen angelaufen
N([box((1.46, 0.03, 0.012), (0, 0, 0.006), PERL)], "Bund")
N([box((1.5, 0.06, 0.02), (0, 0, 0.01), GOLD)], "BundEins")

# ---------------------------------------------------------------- Baumscheiben: Rinde, helles Holz, farbiger Deckel mit Zeichen
def zeichen(k, z, m, r=0.075):
    if k == 0: return [cyl(r, 0.012, (0, 0, z), m, 14), ]
    if k == 1: return [prism([(0, r * 1.25), (-r * 1.1, -r * 0.8), (r * 1.1, -r * 0.8)], 0.012, (0, 0, z), m, plane='XY')]
    if k == 2: return [box((r * 1.7, r * 1.7, 0.012), (0, 0, z), m)]
    return [prism([(math.sin(i * pi / 5) * (r * 1.35 if i % 2 == 0 else r * 0.6), math.cos(i * pi / 5) * (r * 1.35 if i % 2 == 0 else r * 0.6)) for i in range(10)], 0.012, (0, 0, z), m, plane='XY')]
def scheibe(m, k):
    return [cyl(0.168, 0.075, (0, 0, 0.038), RINDE, 11), cyl(0.15, 0.09, (0, 0, 0.045), LICHTH, 14), cyl(0.132, 0.1, (0, 0, 0.05), m, 14)] + zeichen(k, 0.104, LICHTH if m is not GLUT else WD)
for k in range(4):
    N(scheibe(FARBEN[k], k), "Scheibe%d" % k)
    N(scheibe(GLUT, k) + [ico(0.03, (0.16 * math.cos(a), 0.16 * math.sin(a), 0.09), GOLD, 1) for a in (i * pi / 3 for i in range(6))], "Gold%d" % k)
    # Knopf: Ring bleibt, Kappe gibt nach
    N([cyl(0.185, 0.05, (0, 0, 0.02), WD, 16), cyl(0.17, 0.06, (0, 0, 0.022), FARBEN[k], 16)], "Fassung%d" % k)
    N([cyl(0.14, 0.08, (0, 0, 0.055), LICHTH, 16, r2=0.12)], "Knopf%d" % k)

# ---------------------------------------------------------------- Harz-Glas an der Bahn (Boden bei 0), Harz extra
s = [cyl(0.15, 0.03, (0, 0, 0.015), GLASM, 12), cyl(0.12, 0.05, (0, 0, 0.5), WL, 10), cyl(0.155, 0.03, (0, 0, 0.465), GLASM, 12)]
s += [box((0.02, 0.02, 0.44), (0.142 * math.cos(a), 0.142 * math.sin(a), 0.24), GLASM) for a in (i * pi / 3 for i in range(6))]
s.append(glied([(0, 0, 0), (0, 0, -0.5)], [0.05, 0.06], WD, 6)); s.append(cyl(0.18, 0.04, (0, 0, -0.02), WM, 10))
N(s, "Glas")
N([cyl(0.125, 0.42, (0, 0, 0.21), HARZ, 12)], "Harz")

# ---------------------------------------------------------------- Holztafel neben der Bühne (Pfosten baut bandheld.gd): Bestenliste, Mitte bei 0, 1,2 x 1,6
s = [box((1.2, 0.07, 1.6), (0, 0, 0), WD, 0.02), box((1.04, 0.09, 1.42), (0, 0.005, -0.02), LICHTH, 0.01), box((1.36, 0.12, 0.12), (0, 0, 0.84), WL, 0.03)]
for q in (-1, 1): s.append(glied([(q * 0.6, 0, -0.82), (q * 0.63, 0, 0.0), (q * 0.6, 0, 0.86)], [0.05, 0.045, 0.05], RINDE, 6))
s += [cyl(0.17, 0.06, (0, 0.03, 0.98), RINDE, 12, rot=(pi / 2, 0, 0)), cyl(0.145, 0.08, (0, 0.03, 0.98), GOLD, 12, rot=(pi / 2, 0, 0))]
N(s, "Tafel")
export(os.path.join(M, "bandheld.glb"), out)
if VOR:
    os.makedirs(VOR, exist_ok=True)
    n = {o.name: o for o in out}
    render_icon(os.path.join(VOR, "bahn.png"), [n["Hals"], n["Boecke"]], 640, (0.9, -1.6, 1.3))
    for x in ["Scheibe0", "Scheibe1", "Scheibe2", "Scheibe3", "Gold3", "Glas", "Tafel"]: render_icon(os.path.join(VOR, x + ".png"), [n[x]], 240, (0.5, 1.0, 1.3) if x != "Tafel" else (0.5, 1.6, 0.4))
