# Update 84 Werkzeuge 2: Spitzhacke (Griffpunkt = Ursprung, Stiel +Z, Spitzen nach +-Y wie die Aexte),
# Zwei-Mann-Saege (Blatt entlang X, Ursprung Mitte), Steinbaum (versteinerter Baum mit Kristallen),
# Werkzeug-Wand (Brett mit Haken, Front +Y). Blender: z oben.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
WOOD = mat("Wood", (0.62, 0.4, 0.22)); WDD = mat("WoodDark", (0.4, 0.24, 0.12)); LEATHER = mat("Leather", (0.38, 0.2, 0.08))
IRON = mat("Iron", (0.45, 0.46, 0.5), 0.7, 0.45); STEEL = mat("Steel", (0.82, 0.84, 0.9), 0.9, 0.25)
STONE = mat("Stein", (0.55, 0.55, 0.53)); STD = mat("SteinDunkel", (0.36, 0.37, 0.4)); MOSS = mat("Moos", (0.3, 0.5, 0.24))
GEM = mat("Kristall", (0.45, 0.95, 1.0), emit=(0.3, 0.85, 1.0)); GEM2 = mat("KristallLila", (0.85, 0.45, 1.0), emit=(0.7, 0.3, 1.0))
GOLD = mat("Gold", (1.0, 0.75, 0.2), 0.9, 0.3); RED = mat("RedPaint", (0.75, 0.12, 0.08))

# ---- Spitzhacke
p = [box((0.055, 0.06, 0.86), (0, 0, 0.33), WOOD, 0.015, taper=(0.9, 0.9)),
     box((0.07, 0.075, 0.18), (0, 0, -0.02), LEATHER, 0.01),
     box((0.1, 0.12, 0.12), (0, 0, 0.72), IRON, 0.015)]
for sy in (-1, 1):
    pts = [(0.0, 0.76), (0.0, 0.68), (0.2 * sy, 0.66), (0.42 * sy, 0.6), (0.24 * sy, 0.73)]
    pts = [(a, b) for a, b in pts]
    p.append(prism([(a, b) for a, b in pts], 0.07, m=STEEL, sharp={3}))
spitz = join(p, "Spitzhacke")

# ---- Zwei-Mann-Saege: langes Blatt mit Zaehnen, zwei Holzgriffe senkrecht an den Enden
L = 2.6
s = [box((L, 0.02, 0.26), (0, 0, 0.0), STEEL, 0.004, taper=(1.0, 1.0)),
     box((L, 0.024, 0.04), (0, 0, 0.13), IRON)]
n = 30
for k in range(n):
    x = -L / 2 + 0.05 + k * (L - 0.1) / (n - 1)
    s.append(prism([(x - 0.04, -0.12), (x + 0.04, -0.12), (x, -0.2)], 0.02, m=STEEL, plane='XZ'))
for sx in (-1, 1):
    s += [cyl(0.045, 0.55, (sx * (L / 2 + 0.03), 0, 0.12), WOOD, 8),
          box((0.12, 0.05, 0.08), (sx * (L / 2 - 0.02), 0, 0.0), IRON, 0.01),
          box((0.1, 0.1, 0.06), (sx * (L / 2 + 0.03), 0, 0.42), RED, 0.01)]
saege = join(s, "ZweiMannSaege")

# ---- Steinbaum: versteinerter Stamm mit Rissen, Steinkrone, Kristalle stecken drin
t = [cyl(0.72, 0.5, (0, 0, 0.25), STD, 9, r2=0.58),
     cyl(0.55, 3.0, (0, 0, 1.9), STONE, 9, r2=0.4)]
for k in range(5):
    a = k * math.tau / 5 + 0.3
    t.append(box((0.9, 0.28, 0.4), (math.cos(a) * 0.62, math.sin(a) * 0.62, 0.18), STD, 0.06, rot=(0, 0, a)))
t += [ico(1.5, (0, 0, 3.9), STONE, 1, (1.0, 1.0, 0.75)), ico(1.0, (0.9, 0.3, 4.4), STD, 1, (1, 1, 0.8)),
      ico(0.9, (-0.8, -0.4, 4.2), STONE, 1, (1, 1, 0.8)), ico(0.75, (0.1, 0.7, 4.8), STD, 1),
      box((0.6, 0.6, 0.12), (0.35, -0.3, 0.55), MOSS, 0.03)]
for (x, y, z, r, m) in [(0.5, -0.25, 1.4, 0.22, GEM), (-0.42, 0.3, 2.2, 0.18, GEM2), (0.15, 0.48, 0.9, 0.16, GEM),
                        (-0.3, -0.45, 2.9, 0.2, GEM2), (1.0, -0.8, 3.7, 0.25, GEM), (-1.1, 0.6, 4.0, 0.22, GEM2)]:
    t.append(ico(r, (x, y, z), m, 0, (0.8, 0.8, 1.6)))
stein = join(t, "Steinbaum")
# Kristall-Brocken (Drop-Optik beim Zerbrechen)
brocken = join([ico(0.35, (0, 0, 0.25), STONE, 0, (1, 1, 0.8)), ico(0.15, (0.15, 0.1, 0.4), GEM, 0, (0.8, 0.8, 1.5))], "SteinBrocken")

# ---- Werkzeug-Wand: zwei Pfosten, Brett, Dach, Haken, Schild
w = [box((0.16, 0.16, 2.6), (-1.6, 0, 1.3), WDD, 0.02), box((0.16, 0.16, 2.6), (1.6, 0, 1.3), WDD, 0.02),
     box((3.4, 0.1, 1.9), (0, 0, 1.45), WOOD, 0.02), box((3.8, 0.9, 0.1), (0, 0.25, 2.65), WDD, 0.03, rot=(0.25, 0, 0)),
     box((1.4, 0.06, 0.34), (0, 0.06, 2.25), GOLD, 0.02)]
for x in (-0.8, 0.8, -1.1, 1.1, 0.5, -0.5):
    w.append(box((0.04, 0.12, 0.04), (x, 0.1, 1.7), IRON))
wand = join(w, "WerkzeugWand")

export(os.path.join(M, "werkzeuge2.glb"), [spitz, saege, stein, brocken, wand])
render_icon(os.path.join(I, "wz_spitzhacke.png"), [spitz], cam_dir=(1.0, -0.6, 0.4))
render_icon(os.path.join(I, "wz_zms.png"), [saege], cam_dir=(0.3, -1.6, 0.6))
render_icon(os.path.join(I, "wz_steinbaum.png"), [stein])
