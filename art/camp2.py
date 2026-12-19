# Update 34 "Groesseres Camp": Tor, Waescheleine, Lichterkette, Werkzeugwand, Essensglocke, Briefkasten,
# Baumhaus-Etage, Zaehler-Schild, Kerbenpfosten, Katzenkorb + Katze, Kaffeekanne, Wegschild.
# Blender: z oben, Front +Y (= Godot -Z). Ursprung unten in der Mitte. -> models/camp2.glb
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models"); I = os.path.join(D, "..", "icons")
WD = mat("WoodDark", (0.42, 0.26, 0.14)); WL = mat("WoodLight", (0.76, 0.54, 0.32)); WM = mat("WoodMid", (0.6, 0.4, 0.22))
MET = mat("Metal", (0.3, 0.3, 0.32), 0.8, 0.4); BRASS = mat("Brass", (0.85, 0.65, 0.25), 0.9, 0.3)
ROPE = mat("Rope", (0.75, 0.62, 0.4)); RED = mat("Red", (0.85, 0.18, 0.15)); BLUE = mat("Blue", (0.2, 0.4, 0.8)); GRN = mat("Green", (0.25, 0.6, 0.3))
BLK = mat("Black", (0.08, 0.08, 0.09)); WHITE = mat("White", (0.95, 0.95, 0.92)); PAPER = mat("Paper", (0.95, 0.9, 0.75))
BULB = mat("Bulb", (1.0, 0.85, 0.45), emit=(1.2, 0.85, 0.35)); BULB2 = mat("BulbPink", (1.0, 0.5, 0.6), emit=(1.1, 0.4, 0.5)); BULB3 = mat("BulbBlue", (0.5, 0.8, 1.0), emit=(0.4, 0.7, 1.1))
PAINT = mat("Paint", (0.95, 0.9, 0.7)); MOSS = mat("Moss", (0.3, 0.55, 0.22)); STEEL = mat("Steel", (0.7, 0.72, 0.75), 0.8, 0.35)
FUR = mat("CatFur", (0.95, 0.6, 0.25)); FURD = mat("CatStripe", (0.7, 0.35, 0.1)); FURW = mat("CatWhite", (0.98, 0.95, 0.9)); PINK = mat("CatPink", (1.0, 0.6, 0.65)); EYE = mat("CatEye", (0.5, 0.85, 0.3))
CUSH = mat("Cushion", (0.75, 0.2, 0.25))
out = []

def post(x, y, h, m=WD, r=0.12):
    return box((r * 2, r * 2, h), (x, y, h / 2), m, 0.02)

# Tor: zwei dicke Pfosten mit Querbalken + Schild, zwei Fluegel (eigene Objekte, Gelenk am Pfosten)
t = [post(-2.0, 0, 3.4, WD, 0.2), post(2.0, 0, 3.4, WD, 0.2), box((4.8, 0.35, 0.35), (0, 0, 3.45), WD, 0.03),
     box((1.6, 0.08, 0.5), (0, 0.2, 3.0), PAINT, 0.02), cyl(0.06, 0.3, (-0.9, 0.2, 3.3), ROPE, 5), cyl(0.06, 0.3, (0.9, 0.2, 3.3), ROPE, 5)]
out.append(join(t, "Tor"))
for side, nm in ((-1, "TorL"), (1, "TorR")):
    f = []
    for i in range(4):
        f.append(box((0.36, 0.12, 2.2), (side * (0.25 + i * 0.44), 0, 1.25), WL if i % 2 else WM, 0.02))
    f += [box((1.8, 0.14, 0.18), (side * 0.9, 0.05, 0.6), WD), box((1.8, 0.14, 0.18), (side * 0.9, 0.05, 1.9), WD),
          box((2.1, 0.14, 0.16), (side * 0.9, 0.06, 1.25), WD, rot=(0, side * 0.62, 0)), box((0.1, 0.1, 0.1), (side * 1.6, 0.15, 1.25), MET)]
    out.append(join(f, nm, origin=(side * 1.85, 0, 0)))

# Waescheleine mit Karohemden, Socke und Hose
w = [post(-2.2, 0, 2.3), post(2.2, 0, 2.3), box((0.6, 0.1, 0.1), (-2.2, 0, 2.2), WD), box((0.6, 0.1, 0.1), (2.2, 0, 2.2), WD),
     box((4.4, 0.03, 0.03), (0, 0, 2.15), ROPE)]
out.append(join(w, "Leine"))
c = []
for k, (x, m) in enumerate(((-1.3, RED), (0.0, BLUE), (1.2, GRN))):
    c += [box((0.8, 0.06, 0.85), (x, 0, 1.7), m, 0.02), box((0.25, 0.05, 0.4), (x - 0.5, 0, 1.92), m, rot=(0, 0.5, 0)), box((0.25, 0.05, 0.4), (x + 0.5, 0, 1.92), m, rot=(0, -0.5, 0))]
    for j in range(3):  # Karo-Streifen
        c.append(box((0.82, 0.065, 0.05), (x, 0, 1.45 + j * 0.25), BLK))
        c.append(box((0.05, 0.065, 0.86), (x - 0.25 + j * 0.25, 0, 1.7), BLK))
    c.append(box((0.1, 0.08, 0.06), (x, 0, 2.15), WL))  # Klammer
c += [box((0.16, 0.06, 0.45), (0.65, 0, 1.9), WHITE), box((0.25, 0.06, 0.12), (0.7, 0, 1.68), WHITE)]
out.append(join(c, "Waesche"))

# Lichterkette zwischen zwei Pfosten, Birnen als eigenes Objekt (leuchten nachts)
l = [post(-2.5, 0, 3.0), post(2.5, 0, 3.0)]
pts = []
for i in range(13):
    x = -2.5 + i * 5.0 / 12
    z = 2.9 - 0.6 * math.sin(math.pi * i / 12)
    pts.append((x, z))
for i in range(12):
    (x0, z0), (x1, z1) = pts[i], pts[i + 1]
    ln = math.hypot(x1 - x0, z1 - z0)
    l.append(box((ln, 0.025, 0.025), ((x0 + x1) / 2, 0, (z0 + z1) / 2), BLK, rot=(0, -math.atan2(z1 - z0, x1 - x0), 0)))
out.append(join(l, "Kette"))
bb = []
for i in range(1, 12):
    x, z = pts[i]
    bb.append(ico(0.09, (x, 0, z - 0.12), (BULB, BULB2, BULB3)[i % 3], 1, scale=(1, 1, 1.3)))
out.append(join(bb, "Birnen"))

# Werkzeugwand: Brett an zwei Pfosten mit Saege, Aexten, Hammer, Seil
g = [post(-1.4, 0, 2.6), post(1.4, 0, 2.6), box((3.0, 0.12, 1.6), (0, 0.05, 1.6), WM, 0.03)]
for i in range(3):
    g.append(box((3.0, 0.13, 0.05), (0, 0.06, 1.0 + i * 0.6), WD))
g += [box((0.08, 0.05, 1.1), (-0.9, 0.16, 1.6), WD, rot=(0, 0.3, 0)), box((0.35, 0.06, 0.25), (-1.0, 0.17, 2.05), STEEL, rot=(0, 0.3, 0)),
      box((0.08, 0.05, 1.1), (-0.4, 0.16, 1.6), WD, rot=(0, -0.2, 0)), box((0.3, 0.06, 0.22), (-0.35, 0.17, 2.08), RED, rot=(0, -0.2, 0)),
      box((0.9, 0.04, 0.28), (0.45, 0.16, 1.85), STEEL), box((0.25, 0.06, 0.18), (0.0, 0.17, 1.85), WD),
      box((0.06, 0.05, 0.6), (1.05, 0.16, 1.4), WD), box((0.22, 0.08, 0.1), (1.05, 0.18, 1.72), MET),
      cyl(0.18, 0.08, (0.6, 0.17, 1.2), ROPE, 10, rot=(math.pi / 2, 0, 0))]
for i in range(6):
    g.append(box((0.05, 0.04, 0.07), (0.05 + i * 0.13, 0.17, 1.73), STEEL))  # Saegezaehne
out.append(join(g, "Werkzeugwand"))

# Essensglocke: Galgen mit Glocke (Glocke eigenes Objekt zum Schwingen), Zugseil
e = [post(-0.9, 0, 2.8), post(0.9, 0, 2.8), box((2.1, 0.22, 0.22), (0, 0, 2.85), WD, 0.02), box((0.5, 0.06, 0.6), (0, 0.15, 1.4), PAINT)]
out.append(join(e, "Glockengestell"))
gb = [cyl(0.32, 0.5, (0, 0, 2.3), BRASS, 10, r2=0.18), cyl(0.36, 0.06, (0, 0, 2.05), BRASS, 10), ico(0.08, (0, 0, 1.98), MET, 1),
      box((0.1, 0.1, 0.25), (0, 0, 2.6), MET), box((0.03, 0.03, 0.9), (0.1, 0, 1.55), ROPE)]
out.append(join(gb, "Glocke", origin=(0, 0, 2.72)))

# Briefkasten mit Fahne und Brief
bk = [post(0, 0, 1.1, WD, 0.08), box((0.5, 0.7, 0.42), (0, 0, 1.3), RED, 0.06), cyl(0.25, 0.7, (0, 0, 1.51), RED, 10, rot=(math.pi / 2, 0, 0)),
      box((0.04, 0.04, 0.45), (0.27, -0.1, 1.55), MET), box((0.04, 0.25, 0.16), (0.27, 0.0, 1.72), YEL := mat("Flag", (1.0, 0.8, 0.15))),
      box((0.3, 0.06, 0.22), (0, 0.36, 1.45), PAPER, rot=(0.3, 0, 0))]
out.append(join(bk, "Briefkasten"))

# Baumhaus-Etage: Plattform auf 3,2 m mit Gelaender und Treppe (Rampe) nach vorne
p = []
for x in (-1.9, 1.9):
    for y in (-1.9, 1.9):
        p.append(box((0.32, 0.32, 3.3), (x, y, 1.65), WD, 0.02))
p.append(box((4.3, 4.3, 0.3), (0, 0, 3.25), WL, 0.03))
for i in range(5):
    p.append(box((4.3, 0.04, 0.31), (0, -2.0 + i * 1.0, 3.26), WD))
for (sx, sy, rx, ry) in ((0, -2.1, 4.3, 0.1), (2.1, 0, 0.1, 4.3), (-2.1, 0, 0.1, 4.3)):
    p.append(box((rx, ry, 0.12), (sx, sy, 4.2), WM))
    for k in range(5):
        off = -1.9 + k * 0.95
        p.append(box((0.1, 0.1, 0.95), (sx + (off if rx > 1 else 0), sy + (off if ry > 1 else 0), 3.85), WD))
# Treppe vorne (+Y = Godot -Z), 7 Stufen von 0 bis 3,2 m
for i in range(8):
    p.append(box((1.4, 0.55, 0.2), (0, 2.4 + (7 - i) * 0.5, 0.2 + i * 0.43), WL if i % 2 else WM, 0.02))
p += [box((0.12, 4.4, 0.12), (0.75, 4.0, 1.9), WD, rot=(-0.72, 0, 0)), box((0.12, 4.4, 0.12), (-0.75, 4.0, 1.9), WD, rot=(-0.72, 0, 0))]
p += [ico(0.5, (1.8, -1.8, 4.5), MOSS, 1, scale=(1, 1, 0.6))]
out.append(join(p, "Etage"))

# Zaehler-Schild: grosses Brett auf zwei Pfosten (Text kommt aus Godot)
z = [post(-1.2, 0, 2.6), post(1.2, 0, 2.6), box((2.8, 0.14, 1.3), (0, 0.06, 1.85), WM, 0.04), box((2.6, 0.15, 1.1), (0, 0.07, 1.85), mat("Board", (0.3, 0.2, 0.12)), 0.02),
     box((3.0, 0.3, 0.3), (0, 0, 2.6), WD, 0.03, taper=(0.7, 1.0))]
out.append(join(z, "Zaehler"))

# Kerbenpfosten (dicker Pfahl, Kerben kommen aus Godot)
out.append(join([cyl(0.28, 2.6, (0, 0, 1.3), WM, 8), cyl(0.3, 0.15, (0, 0, 2.62), WD, 8), cyl(0.36, 0.2, (0, 0, 0.1), WD, 8)], "Pfosten"))

# Katzenkorb mit Kissen + Katze (liegt eingerollt, eigenes Objekt, kann auch laufen)
kk = [cyl(0.55, 0.3, (0, 0, 0.15), ROPE, 12, r2=0.65), cyl(0.5, 0.12, (0, 0, 0.27), CUSH, 12), box((0.4, 0.06, 0.2), (0, -0.62, 0.35), PAINT)]
out.append(join(kk, "Korb"))
cat = [box((0.32, 0.55, 0.3), (0, 0, 0.3), FUR, 0.06), box((0.22, 0.12, 0.12), (0, 0.28, 0.22), FURW, 0.03),
       box((0.3, 0.26, 0.26), (0, 0.36, 0.48), FUR, 0.05), box((0.18, 0.06, 0.12), (0, 0.5, 0.43), FURW, 0.03), box((0.05, 0.03, 0.035), (0, 0.53, 0.46), PINK),
       box((0.08, 0.07, 0.12), (0.09, 0.33, 0.66), FUR, taper=(0.2, 0.4)), box((0.08, 0.07, 0.12), (-0.09, 0.33, 0.66), FUR, taper=(0.2, 0.4)),
       box((0.06, 0.02, 0.06), (0.07, 0.49, 0.52), EYE), box((0.06, 0.02, 0.06), (-0.07, 0.49, 0.52), EYE),
       box((0.02, 0.025, 0.05), (0.07, 0.5, 0.52), BLK), box((0.02, 0.025, 0.05), (-0.07, 0.5, 0.52), BLK)]
for j in range(3):
    cat.append(box((0.34, 0.06, 0.31), (0, -0.15 + j * 0.15, 0.31), FURD, 0.02))
for x in (-0.11, 0.11):
    for y in (-0.2, 0.2):
        cat.append(box((0.09, 0.09, 0.18), (x, y, 0.09), FUR, 0.02))
for k in range(5):
    cat.append(box((0.09, 0.09, 0.17), (0, -0.3 - 0.05 * k + 0.012 * k * k, 0.36 + 0.11 * k), FUR if k % 2 == 0 else FURD, 0.02, rot=(0.5 - 0.25 * k, 0, 0)))
out.append(join(cat, "Katze"))

# Kaffeekanne (Emaille, blau mit weissen Punkten)
KAN = mat("Enamel", (0.2, 0.35, 0.65), 0.2, 0.35)
kf = [cyl(0.22, 0.45, (0, 0, 0.25), KAN, 10, r2=0.16), cyl(0.17, 0.08, (0, 0, 0.5), KAN, 10), ico(0.05, (0, 0, 0.57), BLK, 1),
      box((0.06, 0.25, 0.06), (0, 0.26, 0.35), KAN, rot=(0.7, 0, 0)), box((0.05, 0.05, 0.3), (0, -0.26, 0.3), BLK)]
for k in range(5):
    a = k * math.tau / 5
    kf.append(ico(0.03, (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.25 + 0.08 * (k % 2)), WHITE, 0))
out.append(join(kf, "Kanne"))

# Handgemaltes Wegschild (Brett schraeg auf Pfahl, Text kommt aus Godot)
ws = [post(0, 0, 2.2, WD, 0.09), box((1.9, 0.1, 0.6), (0, 0.12, 1.9), WL, 0.05, rot=(0, 0.05, 0)), box((0.5, 0.1, 0.5), (0.95, 0.12, 1.9), WL, 0.02, rot=(0, math.pi / 4, 0))]
out.append(join(ws, "Wegschild"))

export(os.path.join(M, "camp2.glb"), out)
for nm in ("Tor", "Etage", "Katze", "Werkzeugwand"):
    objs = [o for o in out if o.name.startswith(nm)] + ([o for o in out if o.name in ("TorL", "TorR")] if nm == "Tor" else [])
    render_icon("/tmp/claude-0/t43/c2_%s.png" % nm, objs, 256, cam_dir=(1.2, 1.6, 0.8))
render_icon("/tmp/claude-0/t43/c2_rest.png", [o for o in out if o.name in ("Leine", "Waesche", "Kette", "Birnen")], 256, cam_dir=(0.2, 1.6, 0.4))
print("ok camp2")
