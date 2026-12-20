# Update 59 "Werkstatt & freies Bauen": Bau-Hammer, Treppe, Steg, Plattform, Gluehwuermchen-Laterne, Haengematte,
# Zelt, Vorratskeller, Fass, Kiste, Leiter, Deko-Shop (Gartenzwerg, Flamingo, Totem, Teppich, Staffelei, Blumenampel,
# Windspiel) und die Puzzle-Truhe. Blender: z oben, Front +Y (= Godot -Z). Ursprung unten in der Mitte.
# -> models/werkstatt.glb, icons/wk_<name>.png
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models"); I = os.path.join(D, "..", "icons")
WD = mat("WoodDark", (0.42, 0.26, 0.14)); WL = mat("WoodLight", (0.76, 0.54, 0.32)); WM = mat("WoodMid", (0.6, 0.4, 0.22))
MET = mat("Metal", (0.32, 0.32, 0.35), 0.8, 0.4); STEEL = mat("Steel", (0.75, 0.77, 0.8), 0.85, 0.3)
ROPE = mat("Rope", (0.78, 0.65, 0.42)); STONE = mat("Stone", (0.52, 0.52, 0.5)); STONE2 = mat("StoneDark", (0.38, 0.38, 0.37))
GLASS = mat("Glass", (0.75, 0.9, 0.85), 0.1, 0.1); GLOW = mat("Gluehwurm", (0.8, 1.0, 0.4), emit=(1.4, 2.0, 0.5))
TENT = mat("ZeltStoff", (0.85, 0.85, 0.85)); TENT2 = mat("ZeltRand", (0.95, 0.88, 0.65))
RED = mat("Red", (0.85, 0.18, 0.15)); BLUE = mat("Blue", (0.22, 0.42, 0.85)); GRN = mat("Green", (0.25, 0.62, 0.3))
YEL = mat("Yellow", (1.0, 0.82, 0.2)); PINK = mat("Pink", (1.0, 0.45, 0.62)); WHITE = mat("White", (0.96, 0.95, 0.92))
SKIN = mat("Skin", (1.0, 0.78, 0.62)); BLK = mat("Black", (0.08, 0.08, 0.09)); LEAF = mat("Leaf", (0.3, 0.62, 0.25))
GOLD = mat("Gold", (1.0, 0.76, 0.25), 0.9, 0.3); RUNE = mat("RuneGlow", (0.35, 0.85, 1.0), emit=(0.4, 1.0, 1.4))
CANVAS = mat("Canvas", (0.97, 0.94, 0.85)); SKY = mat("PaintSky", (0.45, 0.7, 0.95)); TEAL = mat("Teal", (0.15, 0.6, 0.6))
out = []

def post(x, y, h, m=WD, r=0.12, z0=0.0):
    return box((r * 2, r * 2, h), (x, y, z0 + h / 2), m, 0.02)

# Bau-Hammer: Griff am Ursprung, Stiel entlang +Z, Kopf quer (Schlagflaeche +Y, Klaue -Y) wie die Werkzeuge
h = [box((0.05, 0.055, 0.5), (0, 0, 0.2), WM, 0.012, taper=(0.9, 0.9)), box((0.065, 0.07, 0.14), (0, 0, -0.02), RED, 0.01),
     box((0.075, 0.2, 0.085), (0, 0.02, 0.47), STEEL, 0.012), cyl(0.05, 0.06, (0, 0.14, 0.47), STEEL, 8, rot=(math.pi / 2, 0, 0)),
     box((0.06, 0.14, 0.05), (0, -0.14, 0.5), STEEL, 0.01, rot=(-0.5, 0, 0)), box((0.085, 0.09, 0.1), (0, 0, 0.47), MET, 0.01)]
out.append(join(h, "Hammer"))

# Treppe: 1.8 breit, steigt nach hinten (-Y) auf 3.0 m (Wandhoehe), 10 Stufen auf 4 m
t = []
for i in range(10):
    z = 0.3 * (i + 1)
    t.append(box((1.8, 0.42, 0.12), (0, 1.8 - i * 0.4, z - 0.06), WL if i % 2 else WM, 0.02))
for x in (-0.95, 0.95):
    t.append(box((0.14, 4.6, 0.3), (x, 0.0, 1.55), WD, 0.02, rot=(-0.64, 0, 0)))
    t.append(post(x, -2.0, 3.0, WD, 0.1))
    t.append(box((0.08, 4.4, 0.08), (x, 0.0, 2.45), WD, 0.01, rot=(-0.64, 0, 0)))
out.append(join(t, "Treppe"))

# Steg: Bohlen-Steg 4 x 1.6 auf Pfaehlen, Oberkante 1.0, Seil-Gelaender
s = []
for i in range(9):
    s.append(box((0.42, 1.6, 0.1), (-1.8 + i * 0.45, 0, 0.95), WL if i % 2 else WM, 0.015))
for x in (-1.8, 0.0, 1.8):
    for y in (-0.75, 0.75):
        s.append(post(x, y, 1.9 if x != 0 else 0.9, WD, 0.09))
for y in (-0.75, 0.75):
    s.append(box((3.7, 0.04, 0.04), (0, y, 1.7), ROPE))
out.append(join(s, "Steg"))

# Plattform: 4 x 4 Deck auf 3.0 m (so hoch wie Waende), 4 Stuetzen, Leiter vorne, kleines Gelaender
p = []
for i in range(9):
    p.append(box((0.43, 4.0, 0.14), (-1.8 + i * 0.45, 0, 2.93), WL if i % 2 else WM, 0.015))
for x in (-1.85, 1.85):
    for y in (-1.85, 1.85):
        p.append(post(x, y, 2.86, WD, 0.14))
for x in (-0.3, 0.3):
    p.append(box((0.07, 0.07, 3.3), (x, 2.15, 1.55), WD, 0.01, rot=(-0.12, 0, 0)))
for k in range(8):
    p.append(box((0.6, 0.06, 0.06), (0, 2.08 - 0.04 * k, 0.35 + k * 0.38), WM, 0.01))
for y in (-1.95, 1.95):
    p.append(box((4.0, 0.08, 0.08), (0, y, 3.75), WD, 0.01))
    for x in (-1.9, -0.6, 0.6, 1.9):
        if not (y > 0 and abs(x) < 1):
            p.append(post(x, y, 0.8, WD, 0.05, 3.0))
out.append(join(p, "Plattform"))

# Gluehwuermchen-Laterne: Pfahl mit Galgen, Glas mit leuchtenden Punkten
g = [post(0, 0, 2.2, WD, 0.08), box((0.7, 0.08, 0.08), (0.3, 0, 2.15), WD, 0.01), box((0.02, 0.02, 0.25), (0.6, 0, 1.98), MET),
     cyl(0.16, 0.36, (0.6, 0, 1.68), GLASS, 10), cyl(0.18, 0.05, (0.6, 0, 1.88), WM, 10), cyl(0.18, 0.05, (0.6, 0, 1.48), WM, 10),
     box((0.3, 0.3, 0.3), (0, 0, 0.15), STONE, 0.05)]
for k in range(7):
    a = k * 2.4
    g.append(ico(0.035, (0.6 + math.cos(a) * 0.09, math.sin(a) * 0.09, 1.56 + (k * 0.037) % 0.24), GLOW, 0))
out.append(join(g, "GLaterne"))

# Haengematte zwischen zwei Pfosten (3.4 m), Netz haengt durch
hm = [post(-1.7, 0, 2.0, WD, 0.13), post(1.7, 0, 2.0, WD, 0.13)]
pts = [(-1.7 + i * 3.4 / 10, 1.6 - 0.75 * math.sin(math.pi * i / 10)) for i in range(11)]
for i in range(10):
    (x0, z0), (x1, z1) = pts[i], pts[i + 1]
    ln = math.hypot(x1 - x0, z1 - z0)
    ang = -math.atan2(z1 - z0, x1 - x0)
    for j, col in enumerate((RED, YEL, BLUE, WHITE)):
        if 1 <= i <= 8:
            hm.append(box((ln + 0.02, 0.22, 0.04), ((x0 + x1) / 2, -0.33 + j * 0.22, (z0 + z1) / 2), col, rot=(0, ang, 0)))
        elif j == 0:
            hm.append(box((ln, 0.04, 0.04), ((x0 + x1) / 2, 0, (z0 + z1) / 2), ROPE, rot=(0, ang, 0)))
hm.append(box((0.5, 0.35, 0.15), (-0.9, 0, 1.05), WHITE, 0.06))  # Kissen
out.append(join(hm, "Haengematte"))

# Zelt (Spitzzelt), Stoff wird in Godot je Spieler eingefaerbt (Material ZeltStoff). Firstlinie entlang Y.
z = [prism([(-1.3, 0.05), (1.3, 0.05), (0.0, 1.9)], 2.6, (0, 0, 0), TENT, 0.02, plane='XZ'),
     box((0.1, 2.7, 0.06), (0, 0, 1.92), WD), post(0, 1.38, 2.05, WD, 0.05), post(0, -1.38, 2.05, WD, 0.05),
     prism([(-0.55, 0.02), (0.55, 0.02), (0.0, 1.2)], 0.04, (0, 1.32, 0), BLK, plane='XZ'),
     box((2.7, 2.7, 0.04), (0, 0, 0.02), TENT2)]
for x, y in ((-1.4, 1.4), (1.4, 1.4), (-1.4, -1.4), (1.4, -1.4)):
    z.append(box((0.06, 0.06, 0.3), (x, y, 0.1), WD))
out.append(join(z, "Zelt"))

# Vorratskeller: Steinkranz, Holzluke mit Ring, Fass daneben
k = []
for i in range(10):
    a = i * math.tau / 10
    k.append(box((0.6, 0.45, 0.4), (math.cos(a) * 1.15, math.sin(a) * 1.15, 0.18), STONE if i % 2 else STONE2, 0.06, rot=(0, 0, a)))
k += [box((1.6, 1.6, 0.12), (0, 0, 0.36), WM, 0.02), box((1.62, 0.12, 0.14), (0, 0.4, 0.38), WD), box((1.62, 0.12, 0.14), (0, -0.4, 0.38), WD),
      cyl(0.12, 0.03, (0, 0.0, 0.44), MET, 10), cyl(0.35, 0.8, (1.7, 0.6, 0.4), WM, 10), cyl(0.37, 0.06, (1.7, 0.6, 0.55), MET, 10),
      cyl(0.37, 0.06, (1.7, 0.6, 0.25), MET, 10)]
out.append(join(k, "Keller"))

# Fass, Kiste, Leiter (Schreinerei-Rezepte und Deko)
out.append(join([cyl(0.38, 0.95, (0, 0, 0.48), WM, 12, r2=0.33), cyl(0.4, 0.06, (0, 0, 0.75), MET, 12), cyl(0.4, 0.06, (0, 0, 0.22), MET, 12),
                 cyl(0.33, 0.03, (0, 0, 0.96), WD, 12)], "Fass"))
kb = [box((0.8, 0.8, 0.7), (0, 0, 0.35), WL, 0.02)]
for zz in (0.12, 0.58):
    kb.append(box((0.84, 0.84, 0.1), (0, 0, zz), WD, 0.01))
kb.append(box((0.95, 0.06, 0.12), (0, 0.41, 0.35), WD, rot=(0, 0.66, 0)))
out.append(join(kb, "Kiste"))
le = [box((0.07, 0.07, 3.0), (-0.3, 0, 1.5), WD, 0.01), box((0.07, 0.07, 3.0), (0.3, 0, 1.5), WD, 0.01)]
for i in range(9):
    le.append(box((0.62, 0.06, 0.06), (0, 0, 0.3 + i * 0.32), WM, 0.01))
out.append(join(le, "Leiter"))

# Deko-Shop
gz = [cyl(0.2, 0.35, (0, 0, 0.22), BLUE, 8, r2=0.17), ico(0.15, (0, 0, 0.5), SKIN, 1), cyl(0.17, 0.35, (0, 0, 0.72), RED, 8, r2=0.0),
      ico(0.11, (0, 0.06, 0.4), WHITE, 1, scale=(1, 0.7, 1.4)), ico(0.04, (0, 0.15, 0.5), PINK, 0),
      box((0.12, 0.2, 0.08), (-0.08, 0.04, 0.04), BLK), box((0.12, 0.2, 0.08), (0.08, 0.04, 0.04), BLK), cyl(0.04, 0.3, (0.2, 0.05, 0.3), WD, 6)]
out.append(join(gz, "Gartenzwerg"))
fl = [cyl(0.015, 0.9, (0, 0, 0.45), PINK, 6), cyl(0.015, 0.5, (0.06, 0, 0.6), PINK, 6, rot=(0, 0.5, 0)),
      ico(0.2, (0, 0, 1.0), PINK, 1, scale=(1.4, 0.8, 0.8)), cyl(0.04, 0.5, (0, 0.18, 1.25), PINK, 6, rot=(-0.4, 0, 0)),
      ico(0.07, (0, 0.3, 1.47), PINK, 1), box((0.05, 0.12, 0.04), (0, 0.38, 1.42), BLK, rot=(0.6, 0, 0))]
out.append(join(fl, "Flamingo"))
to = [cyl(0.32, 0.2, (0, 0, 0.1), STONE, 8)]
for i, col in enumerate((GRN, RED, YEL)):
    zz = 0.2 + i * 0.75
    to += [box((0.6, 0.6, 0.72), (0, 0, zz + 0.36), WM, 0.04), box((0.62, 0.62, 0.1), (0, 0, zz + 0.05), col),
           box((0.14, 0.04, 0.12), (-0.14, 0.3, zz + 0.48), BLK), box((0.14, 0.04, 0.12), (0.14, 0.3, zz + 0.48), BLK),
           box((0.3, 0.05, 0.08), (0, 0.3, zz + 0.22), WHITE)]
to.append(box((1.4, 0.12, 0.3), (0, 0, 2.2), RED, 0.02, taper=(0.3, 1.0)))
out.append(join(to, "Totem"))
tp = [box((2.4, 1.6, 0.03), (0, 0, 0.015), RED)]
for i, col in enumerate((YEL, BLUE, YEL)):
    tp.append(box((2.0 - i * 0.5, 1.2 - i * 0.35, 0.035), (0, 0, 0.02 + i * 0.002), col))
for x in (-1.25, 1.25):
    for j in range(7):
        tp.append(box((0.1, 0.03, 0.02), (x, -0.7 + j * 0.23, 0.01), WHITE))
out.append(join(tp, "Teppich"))
sf = [box((0.06, 0.06, 1.9), (-0.4, 0.1, 0.9), WD, rot=(0.15, 0.18, 0)), box((0.06, 0.06, 1.9), (0.4, 0.1, 0.9), WD, rot=(0.15, -0.18, 0)),
      box((0.06, 0.06, 1.8), (0, -0.35, 0.85), WD, rot=(-0.35, 0, 0)), box((0.9, 0.05, 0.05), (0, 0.18, 0.75), WD),
      box((0.9, 0.04, 0.7), (0, 0.2, 1.15), CANVAS), box((0.84, 0.045, 0.35), (0, 0.2, 1.3), SKY),
      box((0.84, 0.045, 0.25), (0, 0.2, 0.96), GRN), cyl(0.09, 0.05, (0.25, 0.22, 1.35), YEL, 8, rot=(math.pi / 2, 0, 0)),
      box((0.25, 0.05, 0.25), (-0.18, 0.21, 1.08), mat("PaintTree", (0.15, 0.45, 0.2)), rot=(0, 0.785, 0))]
out.append(join(sf, "Staffelei"))
ba = [post(0, 0, 2.4, WD, 0.07), box((0.8, 0.08, 0.08), (0.35, 0, 2.35), WD), box((0.02, 0.02, 0.5), (0.7, 0, 2.08), ROPE),
      cyl(0.25, 0.25, (0.7, 0, 1.75), WM, 10, r2=0.18)]
for i in range(8):
    a = i * math.tau / 8
    ba.append(ico(0.13, (0.7 + math.cos(a) * 0.22, math.sin(a) * 0.22, 1.82 - 0.15 * (i % 3)), LEAF, 0))
    if i % 2 == 0:
        ba.append(ico(0.06, (0.7 + math.cos(a) * 0.3, math.sin(a) * 0.3, 1.75 - 0.2 * (i % 3)), PINK if i % 4 else YEL, 0))
out.append(join(ba, "Blumenampel"))
ws = [post(0, 0, 2.3, WD, 0.06), box((0.6, 0.05, 0.05), (0.25, 0, 2.25), WD), cyl(0.18, 0.04, (0.5, 0, 2.05), WM, 8)]
for i in range(6):
    a = i * math.tau / 6
    ws.append(cyl(0.025, 0.4 + 0.08 * (i % 3), (0.5 + math.cos(a) * 0.13, math.sin(a) * 0.13, 1.75 - 0.04 * (i % 3)), (TEAL, YEL, PINK)[i % 3], 6))
out.append(join(ws, "Windspiel"))

# Puzzle-Truhe: Truhe mit Goldbeschlag, vorne Steinplatte fuer drei Runen-Raeder (PuzzleRad, dreht sich in Godot)
pt = [box((1.2, 0.8, 0.6), (0, 0, 0.3), WM, 0.03), box((1.2, 0.8, 0.2), (0, 0, 0.7), WL, 0.05),
      box((1.26, 0.84, 0.08), (0, 0, 0.12), GOLD), box((1.26, 0.84, 0.08), (0, 0, 0.58), GOLD), box((0.08, 0.86, 0.85), (-0.45, 0, 0.42), GOLD),
      box((0.08, 0.86, 0.85), (0.45, 0, 0.42), GOLD), box((0.9, 0.06, 0.32), (0, 0.42, 0.32), STONE2, 0.02)]
out.append(join(pt, "PuzzleTruhe"))
pr = [cyl(0.11, 0.06, (0, 0, 0), STONE, 8, rot=(math.pi / 2, 0, 0)), box((0.05, 0.065, 0.09), (0, 0.0, 0.05), RUNE)]
out.append(join(pr, "PuzzleRad"))

export(os.path.join(M, "werkstatt.glb"), out)
byn = {o.name: o for o in out}
for nm in ("Hammer", "Treppe", "Steg", "Plattform", "GLaterne", "Haengematte", "Zelt", "Keller", "Fass", "Kiste", "Leiter",
           "Gartenzwerg", "Flamingo", "Totem", "Teppich", "Staffelei", "Blumenampel", "Windspiel", "PuzzleTruhe"):
    render_icon(os.path.join(I, "wk_%s.png" % nm.lower()), [byn[nm]], 128, cam_dir=(1.2, 1.6, 1.0) if nm != "Teppich" else (0.3, 0.6, 1.6))
print("ok werkstatt")
