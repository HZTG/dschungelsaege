# v20 Basis-Bauteile: Laterne, Gemuesebeet, Ausguck, Aquarium, Bruecke, Riesenbaum-Lager, Taverne.
# Blender: z oben, Front +Y (= Godot -Z). Ursprung jeweils unten in der Mitte.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
WD = mat("WoodDark", (0.42, 0.26, 0.14)); WL = mat("WoodLight", (0.76, 0.54, 0.32)); WM = mat("WoodMid", (0.6, 0.4, 0.22))
BARK = mat("Bark", (0.38, 0.25, 0.14)); RING = mat("Rings", (0.82, 0.64, 0.4)); MOSS = mat("Moss", (0.3, 0.55, 0.22))
ROOF = mat("RoofRed", (0.72, 0.24, 0.17)); ROOFG = mat("RoofGreen", (0.25, 0.5, 0.25)); ST = mat("Stone", (0.55, 0.55, 0.52))
MET = mat("Metal", (0.3, 0.3, 0.32), 0.8, 0.4); GLOW = mat("LampGlow", (1.0, 0.8, 0.4), emit=(1.0, 0.7, 0.3))
SOIL = mat("Soil", (0.32, 0.2, 0.12)); LEAF = mat("Leaf", (0.3, 0.65, 0.25)); LEAF2 = mat("Leaf2", (0.45, 0.75, 0.3))
RED = mat("Red", (0.9, 0.2, 0.15)); YEL = mat("Yellow", (1.0, 0.85, 0.2)); ORA = mat("Orange", (1.0, 0.5, 0.1))
WATER = mat("Water", (0.35, 0.7, 0.9), emit=(0.05, 0.25, 0.35)); SAND = mat("Sand", (0.9, 0.82, 0.6)); WHITE = mat("White", (0.95, 0.95, 0.92))
ROPE = mat("Rope", (0.75, 0.62, 0.4)); BEER = mat("Beer", (1.0, 0.7, 0.15), emit=(0.2, 0.12, 0.0)); FOAM = mat("Foam", (1, 1, 0.95))
out = {}

# Laterne
out["Laterne"] = join([cyl(0.12, 2.4, (0, 0, 1.2), WD, 6), box((0.7, 0.12, 0.12), (0.3, 0, 2.35), WD),
                       box((0.36, 0.36, 0.06), (0.55, 0, 2.08), MET), box((0.3, 0.3, 0.42), (0.55, 0, 1.84), GLOW),
                       cyl(0.24, 0.2, (0.55, 0, 1.55), MET, 4, r2=0.05), cyl(0.3, 0.05, (0, 0, 0.03), ST, 8)], "Laterne")

# Gemuesebeet (Hochbeet mit Melonen, Bananenstaude, Kokos-Setzling)
b = [box((3.0, 1.9, 0.5), (0, 0, 0.25), WM, 0.03), box((2.8, 1.7, 0.1), (0, 0, 0.5), SOIL)]
for x in (-1.5, 1.5):
    for y in (-0.95, 0.95):
        b.append(box((0.16, 0.16, 0.65), (x, y, 0.32), WD))
for k in range(3):
    b += [ico(0.24, (-0.9 + k * 0.45, -0.35, 0.72), LEAF2, 1, scale=(1.2, 1, 0.8)), ico(0.18, (-0.9 + k * 0.45, -0.35, 0.66), mat("Melon", (0.3, 0.6, 0.25)), 1)]
b += [cyl(0.07, 1.0, (0.8, 0.3, 1.0), LEAF, 6)]
for a in range(5):
    ang = a * math.tau / 5
    b.append(box((0.6, 0.18, 0.04), (0.8 + math.cos(ang) * 0.3, 0.3 + math.sin(ang) * 0.3, 1.45), LEAF, rot=(0.5, 0, ang)))
b += [ico(0.1, (0.9, 0.3, 1.3), YEL, 1, scale=(0.6, 0.6, 1.6)), ico(0.1, (0.7, 0.35, 1.28), YEL, 1, scale=(0.6, 0.6, 1.6))]
b += [box((0.08, 0.04, 0.6), (-1.2, 0.75, 0.85), WD), box((0.4, 0.04, 0.25), (-1.2, 0.77, 1.1), WHITE)]
out["Beet"] = join(b, "Beet")

# Ausguck: hoher Turm mit Plattform (8 m), Leiter vorne, Fernrohr, Fahne
a = []
for x in (-1.3, 1.3):
    for y in (-1.3, 1.3):
        a.append(box((0.3, 0.3, 8.0), (x, y, 4.0), WD, 0.02))
for z in (2.5, 5.0):
    a += [box((2.9, 0.12, 0.12), (0, -1.3, z), WM, rot=(0, 0.6, 0)), box((2.9, 0.12, 0.12), (0, 1.3, z), WM, rot=(0, -0.6, 0)),
          box((0.12, 2.9, 0.12), (-1.3, 0, z), WM, rot=(0.6, 0, 0)), box((0.12, 2.9, 0.12), (1.3, 0, z), WM, rot=(-0.6, 0, 0))]
a += [box((3.4, 3.4, 0.25), (0, 0, 8.0), WL, 0.03)]
for (sx, sy, rx, ry) in ((0, 1.65, 3.4, 0.1), (0, -1.65, 3.4, 0.1), (1.65, 0, 0.1, 3.4), (-1.65, 0, 0.1, 3.4)):
    a.append(box((rx, ry, 0.9), (sx, sy, 8.55), WM, 0.02))
for x in (-1.5, 1.5):
    for y in (-1.5, 1.5):
        a.append(box((0.16, 0.16, 2.0), (x, y, 9.1), WD))
a += [box((3.8, 3.8, 1.3), (0, 0, 10.6), ROOFG, 0.04, taper=(0.1, 0.1))]
for i in range(11):  # Leiter
    a.append(box((0.8, 0.07, 0.07), (0, 1.75, 0.5 + i * 0.7), WD))
a += [box((0.07, 0.07, 8.0), (-0.42, 1.75, 4.0), WD), box((0.07, 0.07, 8.0), (0.42, 1.75, 4.0), WD)]
a += [cyl(0.09, 0.9, (1.0, 1.0, 9.0), MET, 8, rot=(1.1, 0, 0.8)), cyl(0.06, 0.6, (1.0, 1.0, 8.7), WD, 5)]
a += [cyl(0.04, 2.0, (-1.5, -1.5, 12.0), WD, 5), box((0.9, 0.04, 0.55), (-1.05, -1.5, 12.6), RED)]
out["Ausguck"] = join(a, "Ausguck")

# Aquarium auf Holzgestell
q = [box((2.4, 1.2, 0.9), (0, 0, 0.45), WD, 0.03), box((2.5, 1.3, 0.1), (0, 0, 0.95), WM, 0.02),
     box((2.3, 1.1, 1.1), (0, 0, 1.55), WATER), box((2.3, 1.1, 0.12), (0, 0, 1.06), SAND)]
for x in (-1.15, 1.15):
    for y in (-0.55, 0.55):
        q.append(box((0.06, 0.06, 1.2), (x, y, 1.55), MET))
q += [box((2.4, 1.2, 0.08), (0, 0, 2.15), MET)]
for (x, z, c, s) in ((-0.5, 1.6, ORA, 0.16), (0.4, 1.4, YEL, 0.13), (0.2, 1.85, mat("Blau", (0.3, 0.5, 1.0)), 0.12), (-0.7, 1.3, RED, 0.1)):
    q += [ico(s, (x, 0.56, z), c, 1, scale=(1.6, 0.6, 1.0)), prism([(0, 0), (0.22, 0.12), (0.22, -0.12)], 0.04, (x + s * 1.4, 0.56, z), c, plane='XZ')]
for k in range(4):
    q.append(cyl(0.04, 0.5 + k * 0.1, (0.8 - k * 0.15, 0.1, 1.35), LEAF, 5))
q += [ico(0.18, (-0.9, 0.0, 1.2), ST, 1)]
out["Aquarium"] = join(q, "Aquarium")

# Bruecke: Bogen aus Planken mit Seil-Gelaender, 6 m lang (x)
br = []
for i in range(13):
    x = -3.0 + i * 0.5
    z = 0.25 + 0.9 * math.cos(x / 3.0 * math.pi / 2)
    br.append(box((0.45, 2.0, 0.12), (x, 0, z), WL if i % 2 else WM, 0.02, rot=(0, -math.sin(x / 3.0 * math.pi / 2) * 0.45, 0)))
for y in (-1.0, 1.0):
    for x in (-3.0, -1.0, 1.0, 3.0):
        z = 0.25 + 0.9 * math.cos(x / 3.0 * math.pi / 2)
        br.append(cyl(0.07, 1.0, (x, y, z + 0.5), WD, 6))
    for i in range(3):
        x0 = -3.0 + i * 2.0
        zm = 0.25 + 0.9 * math.cos((x0 + 1.0) / 3.0 * math.pi / 2)
        br.append(box((2.05, 0.05, 0.05), (x0 + 1.0, y, zm + 0.95), ROPE, rot=(0, -math.sin((x0 + 1.0) / 3.0 * math.pi / 2) * 0.45, 0)))
out["Bruecke"] = join(br, "Bruecke")

# Riesenbaum-Lager: hohler Riesenstumpf mit Tor, Staemme innen sichtbar, Moos und Pilze
rl = [cyl(3.6, 6.0, (0, 0, 3.0), BARK, 14, r2=3.2), cyl(3.25, 0.2, (0, 0, 6.0), RING, 14)]
for k in range(14):
    ang = k * math.tau / 14
    rl.append(box((0.5, 1.2, 1.4), (math.cos(ang) * 3.7, math.sin(ang) * 3.7, 0.6), BARK, 0.05, rot=(0, 0, ang)))
rl += [box((2.4, 0.4, 3.2), (0, 3.55, 1.6), mat("DoorDark", (0.12, 0.08, 0.05))), box((2.8, 0.3, 0.35), (0, 3.7, 3.35), WD, 0.03)]
for k in range(6):  # Staemme im Tor
    rl.append(cyl(0.3, 2.0, (-0.8 + (k % 3) * 0.8, 3.2, 0.35 + (k // 3) * 0.6), RING, 8, rot=(math.pi / 2, 0, 0)))
for ang in (0.6, 2.2, 4.0):
    rl += [ico(0.9, (math.cos(ang) * 3.3, math.sin(ang) * 3.3, 5.6), MOSS, 1, scale=(1.4, 1.4, 0.4))]
for (ang, z) in ((1.3, 2.4), (1.5, 1.9), (5.2, 3.1)):
    rl += [cyl(0.35, 0.15, (math.cos(ang) * 3.65, math.sin(ang) * 3.65, z), RED, 8), cyl(0.08, 0.3, (math.cos(ang) * 3.55, math.sin(ang) * 3.55, z - 0.15), WHITE, 6)]
rl += [box((1.8, 0.1, 0.6), (0, 3.75, 4.1), WL, 0.02)]
out["Riesenlager"] = join(rl, "Riesenlager")

# Taverne: schmales Wirtshaus mit Steinsockel, vorkragendem Fachwerk-Stock, hohem Strohdach (Giebel nach vorn),
# dickem Schornstein, Gaube und großem Krug am Ausleger. Grundfläche wie bisher 8 x 6.
from bau_kit import *
PUTZ = mat("Putz", (1.0, 0.93, 0.77)); STROH = mat("Thatch", (1.0, 0.8, 0.42)); STROHD = mat("ThatchDark", (0.84, 0.6, 0.28))
FEN = mat("Window", (1.0, 0.85, 0.5), emit=(0.6, 0.4, 0.1)); LADEN = mat("WoodGreen", (0.2, 0.45, 0.36)); STD = mat("StoneDark", (0.58, 0.55, 0.52)); STH = mat("StoneHell", (0.78, 0.74, 0.68))
t = [box((8.0, 6.0, 0.4), (0, 0, 0.2), STD, 0.06), box((7.0, 5.0, 2.5), (0, 0, 1.6), STH, 0.06)]
rnd = random.Random(4)
for k in range(26):  # einzelne vorstehende Feldsteine
    x = rnd.uniform(-3.3, 3.3); z = rnd.uniform(0.7, 2.5)
    if abs(x) > 1.0:
        t.append(box((rnd.uniform(0.4, 0.75), 0.16, rnd.uniform(0.25, 0.38)), (x, 2.5, z), STD if k % 3 else STH, 0.05))
    y = rnd.uniform(-2.2, 2.2)
    t.append(box((0.16, rnd.uniform(0.4, 0.75), rnd.uniform(0.25, 0.38)), ((-1) ** k * 3.5, y, rnd.uniform(0.7, 2.5)), STD if k % 3 else STH, 0.05))
for x in (-3.4, -1.7, 0.0, 1.7, 3.4):  # Balkenköpfe tragen den Stock
    t.append(box((0.28, 6.0, 0.28), (x, 0, 2.85), WD, 0.04))
t += [box((7.6, 5.6, 2.1), (0, 0, 4.0), PUTZ, 0.03)]
PROF = [(4.3, 4.5), (3.0, 5.95), (1.35, 7.9), (0.0, 9.1)]
t += stell(dach(6.7, PROF, STROH, STROHD, WD, 0.34, 0.8, 5), (0, 0, 0), pi / 2)
for y in (-1, 1):
    t += stell([giebel(PROF, 0, PUTZ, 0.2, 4.9, 0.4)], (0, y * 2.66, 0), pi / 2)
for s in (-1, 1):  # Fachwerk vorn und hinten
    y = s * 2.84
    t += [box((7.7, 0.16, 0.26), (0, y, 3.05), WD, 0.02), box((7.0, 0.16, 0.26), (0, y, 5.0), WD, 0.02), box((4.2, 0.16, 0.2), (0, y, 6.4), WD, 0.02), box((0.22, 0.16, 3.4), (0, y, 6.8), WD, 0.02)]
    for x in (-3.7, -2.0, 2.0, 3.7, -0.9, 0.9):
        t.append(box((0.24, 0.16, 2.0), (x, y, 4.0), WD, 0.02))
    for q in (-1, 1):
        t += [box((0.18, 0.14, 1.9), (q * 2.85, y, 4.0), WD, rot=(0, q * 0.7, 0)), box((0.18, 0.14, 1.7), (q * 1.1, y, 5.7), WD, rot=(0, -q * 0.6, 0))]
    for yy in (-2.7, -0.9, 0.9, 2.7):
        t.append(box((0.16, 0.24, 2.0), (s * 3.84, yy, 4.0), WD, 0.02))
    t += [box((0.16, 5.7, 0.24), (s * 3.84, 0, 3.05), WD, 0.02), box((0.14, 0.18, 2.2), (s * 3.84, 1.8, 4.0), WD, rot=(0.7, 0, 0))]
    t += stell(fenster(0.9, 1.0, WD, FEN), (s * 3.86, 0, 4.05), -s * pi / 2)
for x in (-1.45, 1.45):
    t += stell(fenster(0.78, 1.1, WD, FEN, None, LEAF, RED), (x, 2.84, 4.1))
t += stell(fenster(0.9, 0.9, WD, FEN), (0, 2.88, 5.75))
for x in (-2.3, 2.3):  # unten breite Schankfenster mit Läden
    t += stell(fenster(1.1, 1.05, WD, FEN, LADEN), (x, 2.56, 1.75))
# Tür mit Rundbogen und Vordach
t += [box((1.5, 0.16, 1.9), (0, 2.55, 1.3), WD, 0.03), bogen(0.0, 0.75, 0.16, (0, 2.55, 2.2), WD), bogen(0.74, 1.05, 0.3, (0, 2.56, 2.2), STD),
      box((0.3, 0.3, 1.9), (-0.9, 2.56, 1.3), STD, 0.04), box((0.3, 0.3, 1.9), (0.9, 2.56, 1.3), STD, 0.04), ico(0.08, (0.45, 2.68, 1.35), GLOW),
      box((2.2, 0.9, 0.2), (0, 3.0, 0.3), STH, 0.05)]
for x in (-0.35, 0.0, 0.35):
    t.append(box((0.05, 0.03, 2.4), (x, 2.64, 1.5), WM))
t += laterne(-1.35, 2.6, 2.05, MET, GLOW, 0.4) + laterne(1.35, 2.6, 2.05, MET, GLOW, 0.4)
# Schornstein außen an der Seite, von unten bis über den First
t += schornstein(3.55, -1.4, 0.3, 9.6, 1.05, STH, STD)
# Krug am Ausleger
t += [box((0.16, 1.7, 0.16), (2.9, 3.5, 4.75), WD, 0.02), box((0.12, 1.1, 0.12), (2.9, 3.25, 4.35), WD, rot=(0.75, 0, 0)),
      cyl(0.03, 0.4, (2.9, 4.0, 4.5), MET, 4), cyl(0.42, 0.85, (2.9, 4.0, 3.85), BEER, 10, r2=0.36), cyl(0.44, 0.1, (2.9, 4.0, 3.55), WD, 10), cyl(0.41, 0.1, (2.9, 4.0, 4.1), WD, 10),
      ico(0.24, (2.75, 4.0, 4.36), FOAM), ico(0.26, (3.05, 4.05, 4.36), FOAM), ico(0.2, (2.9, 3.85, 4.42), FOAM),
      box((0.1, 0.1, 0.5), (3.52, 4.0, 3.85), WD, 0.02), box((0.24, 0.1, 0.1), (3.4, 4.0, 4.07), WD), box((0.24, 0.1, 0.1), (3.4, 4.0, 3.62), WD)]
for (x, y, z) in ((-3.6, 3.35, 0.0), (-2.75, 3.5, 0.0), (-3.2, 3.4, 0.86)):  # Fässer gestapelt
    t += [cyl(0.4, 0.42, (x, y, z + 0.21), WM, 10, r2=0.45), cyl(0.45, 0.42, (x, y, z + 0.63), WM, 10, r2=0.4), cyl(0.445, 0.07, (x, y, z + 0.2), MET, 10), cyl(0.445, 0.07, (x, y, z + 0.66), MET, 10)]
t += [box((1.7, 0.45, 0.1), (2.7, 3.5, 0.6), WL, 0.02), box((0.12, 0.4, 0.55), (2.05, 3.5, 0.3), WD), box((0.12, 0.4, 0.55), (3.35, 3.5, 0.3), WD), box((1.7, 0.08, 0.4), (2.7, 3.28, 0.95), WL, 0.02, rot=(0.12, 0, 0))]
out["Taverne"] = join(t, "Taverne")

export(os.path.join(M, "basis.glb"), list(out.values()))
for k, ob in out.items():
    for o2 in out.values():
        o2.hide_render = o2 is not ob
    render_icon(os.path.join(I, "pc_%s.png" % k.lower()), [ob], 128, cam_dir=(1.2, 1.6, 0.9))
