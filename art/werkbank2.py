# Update 103 "Werkbank neu" (Adrian 19:53: "die werkbank bischen anders gefällt mir noch nicht ... darf schon gui haben
# aber so die richtung"). Ursprung = Stationspunkt, Vorderseite = Blender +Y (Godot -Z). Godot (x,y,z) = Blender (x,-z,y).
# Teile: WbTisch (Bank), WbWand (Rückwand mit Werkzeug + Vordach), Bastel-Stücke auf der Bank (WbKeil, WbSandale, WbScheuche,
# WbMesser, WbKlompen, WbKiepe, WbHocker),
# Projekt-Teile WbP<n>_<i> die nacheinander erscheinen (Werkzeugwand, Schnitzbank, Holz-Kran).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
METAL = mat("Metal", (0.5, 0.52, 0.56), 0.7, 0.4); IRON = mat("IronDark", (0.3, 0.3, 0.33), 0.6, 0.5)
ROOF = mat("RoofRed", (0.78, 0.27, 0.2)); ROPE = mat("Rope", (0.8, 0.68, 0.45)); GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.8, 0.3)
LOG = mat("LogEnd", (0.85, 0.68, 0.42)); BARK = mat("Rinde", (0.33, 0.21, 0.12)); STRAW = mat("Thatch", (0.86, 0.7, 0.36))
CLOTHR = mat("ClothRed", (0.85, 0.3, 0.25)); LEAF = mat("Leaf", (0.3, 0.6, 0.25))
out = []

# ---- Bank: dicke Bohlen, kräftige Beine mit Streben, Ablage mit Brettern, Schraubstock, Hobel, Späne
b = []
for i in range(5):
    b.append(box((3.6, 0.24, 0.16), (0, -0.48 + i * 0.24, 1.0), WL if i % 2 else WM, 0.02))
for x in (-1.6, 1.6):
    for y in (-0.42, 0.42):
        b.append(box((0.2, 0.2, 0.95), (x, y, 0.47), WD, 0.02))
    b.append(box((0.14, 0.95, 0.14), (x, 0, 0.25), WD, 0.01))
    b.append(box((0.12, 0.12, 1.05), (x, 0, 0.55), WD, 0.01, rot=(0.75, 0, 0)))
b.append(box((3.3, 0.14, 0.14), (0, 0.42, 0.25), WD, 0.01))
b.append(box((3.3, 0.8, 0.06), (0, 0, 0.3), WM, 0.01))
for i in range(4):
    b.append(box((2.2 - i * 0.25, 0.22, 0.07), (0.3, -0.1 + (i % 2) * 0.08, 0.37 + i * 0.07), WL if i % 2 else LOG, 0.01))
# Schraubstock vorne links
b += [box((0.5, 0.18, 0.4), (-1.25, 0.62, 0.95), WD, 0.02), box((0.5, 0.12, 0.3), (-1.25, 0.82, 0.98), WM, 0.02),
      cyl(0.04, 0.5, (-1.25, 0.9, 0.95), METAL, 8, rot=(math.pi / 2, 0, 0)),
      cyl(0.025, 0.5, (-1.25, 1.12, 0.95), METAL, 6, rot=(0, math.pi / 2, 0)),
      ico(0.05, (-1.5, 1.12, 0.95), WD), ico(0.05, (-1.0, 1.12, 0.95), WD)]
# Hobel und Späne-Locken
b += [box((0.42, 0.14, 0.12), (0.55, 0.25, 1.14), WM, 0.03), box((0.1, 0.08, 0.14), (0.62, 0.25, 1.24), WD, 0.02),
      box((0.06, 0.1, 0.03), (0.45, 0.25, 1.21), METAL)]
for i in range(6):
    a = i * 1.1
    b.append(cyl(0.06, 0.03, (0.95 + math.cos(a) * 0.18, 0.3 + math.sin(a) * 0.12, 1.1), LOG, 8, rot=(math.pi / 2, 0, a)))
out.append(join(b, "WbTisch"))

# ---- Rückwand: zwei Pfosten, Lochwand mit Werkzeug-Umrissen, kleines Vordach mit Schindeln, Laternenhaken
w = [box((0.18, 0.18, 3.1), (x, -0.72, 1.55), WD, 0.02) for x in (-1.85, 1.85)]
w.append(box((3.6, 0.08, 1.5), (0, -0.74, 2.05), WM, 0.01))
for i in range(4):
    w.append(box((3.6, 0.1, 0.05), (0, -0.7, 1.4 + i * 0.43), WD))
# Bogensäge
w += [box((0.9, 0.03, 0.04), (-1.0, -0.66, 2.0), METAL), box((0.05, 0.05, 0.5), (-1.42, -0.66, 2.2), WL),
      box((0.05, 0.05, 0.5), (-0.58, -0.66, 2.2), WL), box((0.9, 0.04, 0.04), (-1.0, -0.66, 2.42), ROPE)]
# Hammer, Meißel, Winkel
w += [box((0.05, 0.05, 0.5), (-0.1, -0.66, 2.05), WL), box((0.26, 0.1, 0.1), (-0.1, -0.66, 2.32), IRON, 0.01)]
for i in range(3):
    w += [box((0.05, 0.05, 0.2), (0.3 + i * 0.16, -0.66, 2.25), WD), box((0.03, 0.03, 0.18), (0.3 + i * 0.16, -0.66, 2.06), METAL)]
w += [box((0.5, 0.03, 0.06), (1.25, -0.66, 2.3), METAL), box((0.06, 0.03, 0.4), (1.03, -0.66, 2.13), METAL)]
# Vordach
for s in (-1, 1):
    pass
w.append(box((4.2, 1.2, 0.08), (0, -0.3, 3.05), WD, 0.01, rot=(-0.28, 0, 0)))
for i in range(5):
    w.append(box((4.3, 0.28, 0.06), (0, -0.82 + i * 0.25, 3.18 - i * 0.07), ROOF if i % 2 else mat("RoofRedDark", (0.6, 0.18, 0.14)), 0.01, rot=(-0.28, 0, 0)))
w += [box((0.6, 0.06, 0.06), (1.85, -0.4, 2.85), IRON), cyl(0.012, 0.18, (2.12, -0.4, 2.75), IRON, 4)]
out.append(join(w, "WbWand"))

# ---- Bastel-Stücke (stehen auf der Bank, man schaut sie an und baut sie mit [E])
k = [prism([(0, 0), (0.42, 0), (0.42, 0.16)], 0.16, (0, 0, 0), WL, 0.01, plane='XZ')] if False else []
k = [box((0.42, 0.16, 0.06), (0, 0, 0.03), WL, 0.01), box((0.42, 0.16, 0.06), (0.02, 0, 0.09), WM, 0.01, taper=(0.15, 1)),
     box((0.08, 0.17, 0.14), (-0.18, 0, 0.08), IRON, 0.01)]
out.append(join(k, "WbKeil"))
s = [box((0.16, 0.36, 0.04), (0, 0, 0.02), WL, 0.02), box((0.17, 0.05, 0.08), (0, 0.06, 0.07), ROPE),
     box((0.17, 0.05, 0.08), (0, -0.08, 0.07), ROPE), box((0.16, 0.36, 0.04), (0.22, 0.03, 0.02), WM, 0.02),
     box((0.17, 0.05, 0.08), (0.22, 0.09, 0.07), ROPE)]
out.append(join(s, "WbSandale"))
v = [box((0.04, 0.04, 0.6), (0, 0, 0.3), WD), box((0.4, 0.04, 0.04), (0, 0, 0.42), WD), box((0.2, 0.12, 0.2), (0, 0, 0.32), CLOTHR, 0.02),
     ico(0.09, (0, 0, 0.53), STRAW), box((0.22, 0.22, 0.03), (0, 0, 0.62), STRAW, 0.01), box((0.12, 0.12, 0.07), (0, 0, 0.66), STRAW, 0.01),
     box((0.18, 0.18, 0.03), (0, 0, 0.01), WM)]
out.append(join(v, "WbScheuche"))

# ---- Projekt 0: Werkzeugwand (füllt die Rückwand nach und nach)
P = [
    [box((3.4, 0.22, 0.05), (0, -0.62, 1.55), WL, 0.01)] + [cyl(0.06, 0.14, (-1.4 + i * 0.4, -0.6, 1.65), mat("Glas", (0.6, 0.8, 0.75), 0.1, 0.2), 8) for i in range(8)],
    [box((0.06, 0.04, 1.0), (-1.55, -0.65, 2.3), WL, rot=(0, 0.6, 0)), box((0.3, 0.05, 0.22), (-1.27, -0.65, 2.65), METAL, 0.01, rot=(0, 0.6, 0)),
     box((0.06, 0.04, 1.0), (1.55, -0.65, 2.3), WL, rot=(0, -0.6, 0)), box((0.3, 0.05, 0.22), (1.27, -0.65, 2.65), METAL, 0.01, rot=(0, -0.6, 0))],
    [box((1.3, 0.05, 0.05), (0.1, -0.66, 2.72), WD), box((1.2, 0.02, 0.1), (0.1, -0.66, 2.62), METAL)] + [box((0.02, 0.04, 0.05), (-0.45 + i * 0.1, -0.64, 2.56), METAL) for i in range(12)],
    [box((3.7, 0.06, 0.08), (0, -0.68, 2.84), GOLD), box((0.08, 0.06, 1.5), (-1.78, -0.68, 2.05), GOLD), box((0.08, 0.06, 1.5), (1.78, -0.68, 2.05), GOLD)],
]
for i, p in enumerate(P):
    out.append(join(p, "WbP0_%d" % i))

# ---- Projekt 1: Schnitzbank (Ziehbank) rechts neben der Werkbank, x um 2.5
X = -2.6
P = [
    [box((0.26, 1.6, 0.18), (X, 0.1, 0.55), WM, 0.02), box((0.2, 0.2, 0.55), (X, 0.75, 0.27), WD), box((0.2, 0.2, 0.55), (X, -0.55, 0.27), WD)],
    [box((0.5, 0.5, 0.1), (X, 0.45, 0.7), WL, 0.03), box((0.24, 0.6, 0.1), (X, -0.2, 0.85), WL, 0.02, rot=(0.45, 0, 0))],
    [box((0.12, 0.12, 0.8), (X, -0.25, 0.95), WD, 0.01, rot=(0.25, 0, 0)), box((0.4, 0.14, 0.12), (X, -0.33, 1.32), WD, 0.02),
     box((0.6, 0.06, 0.06), (X, 0.25, 0.45), WD)],
    [cyl(0.09, 0.55, (X, -0.55, 1.1), LOG, 8, rot=(math.pi / 2, 0, 0)), ico(0.1, (X, -0.85, 1.12), WL),
     box((0.5, 0.04, 0.03), (X, -0.05, 1.05), METAL), box((0.08, 0.08, 0.08), (X - 0.27, -0.05, 1.05), WD), box((0.08, 0.08, 0.08), (X + 0.27, -0.05, 1.05), WD)],
]
for i, p in enumerate(P):
    out.append(join(p, "WbP1_%d" % i))

# ---- Projekt 2: Holz-Kran über der Bank (Pfosten links hinten, Ausleger, Seil, Haken mit Stamm)
P = [
    [box((0.24, 0.24, 3.8), (2.25, -0.75, 1.9), WD, 0.02), box((0.8, 0.8, 0.12), (2.25, -0.75, 0.06), WM, 0.02),
     box((0.1, 0.1, 1.4), (2.25, -0.25, 0.6), WD, rot=(0.6, 0, 0))],
    [box((3.2, 0.16, 0.18), (0.75, -0.75, 3.72), WM, 0.02), box((0.1, 0.1, 1.2), (1.85, -0.75, 3.3), WD, rot=(0, -0.75, 0))],
    [cyl(0.15, 0.3, (2.25, -0.4, 2.4), WL, 10, rot=(math.pi / 2, 0, 0)), box((0.4, 0.04, 0.04), (2.25, -0.25, 2.4), WD),
     cyl(0.012, 1.4, (-0.6, -0.75, 3.0), ROPE, 4), box((0.06, 0.06, 0.06), (-0.6, -0.75, 2.3), IRON)],
    [cyl(0.16, 1.2, (-0.6, -0.55, 2.05), BARK, 8, rot=(0, math.pi / 2, 0)), cyl(0.15, 0.02, (-1.21, -0.55, 2.05), LOG, 8, rot=(0, math.pi / 2, 0)),
     box((0.06, 0.4, 0.06), (-0.6, -0.65, 2.25), ROPE)],
]
for i, p in enumerate(P):
    out.append(join(p, "WbP2_%d" % i))

# ---- C-Liste Handwerk 2: weitere Bastel-Stücke (hintere Reihe der Bank). Ursprung Mitte unten.
m = [box((0.22, 0.16, 0.12), (0, 0, 0.06), WM, 0.02), box((0.04, 0.03, 0.2), (0.02, 0, 0.2), METAL, rot=(0, 0.35, 0), taper=(0.2, 1)),
     box((0.05, 0.05, 0.16), (0.07, 0, 0.36), WD, 0.01, rot=(0, 0.35, 0)), box((0.06, 0.06, 0.02), (0.05, 0, 0.29), METAL, rot=(0, 0.35, 0))]
for i in range(3):
    m.append(cyl(0.035, 0.02, (-0.06 + i * 0.05, 0.1, 0.01), LOG, 6, rot=(math.pi / 2, 0, i)))
out.append(join(m, "WbMesser"))
s2 = []
for x in (-0.08, 0.08):
    s2 += [box((0.13, 0.3, 0.1), (x, -0.02, 0.05), WL, 0.02), box((0.12, 0.12, 0.08), (x, 0.12, 0.06), WL, 0.02, taper=(0.6, 0.6)),
           box((0.09, 0.14, 0.03), (x, -0.06, 0.1), WD)]
out.append(join(s2, "WbKlompen"))
kp = [box((0.26, 0.2, 0.36), (0, 0, 0.18), STRAW, 0.01, taper=(1.25, 1.3))]
for i in range(4):
    kp.append(box((0.33, 0.27, 0.025), (0, 0, 0.05 + i * 0.09), WD))
kp += [box((0.03, 0.03, 0.32), (-0.08, -0.12, 0.2), ROPE), box((0.03, 0.03, 0.32), (0.08, -0.12, 0.2), ROPE),
       box((0.28, 0.2, 0.02), (0, 0, 0.36), WD)]
out.append(join(kp, "WbKiepe"))
hk = [cyl(0.15, 0.05, (0, 0, 0.3), WL, 8)]
for i in range(3):
    an = i * math.tau / 3 + 0.4
    hk.append(box((0.045, 0.045, 0.3), (math.cos(an) * 0.09, math.sin(an) * 0.09, 0.14), WD, rot=(-math.sin(an) * 0.22, math.cos(an) * 0.22, 0)))
hk.append(box((0.2, 0.03, 0.03), (0, 0, 0.12), WM))
out.append(join(hk, "WbHocker"))

export(os.path.join(M, "werkbank2.glb"), out)
print("OK werkbank2", [o.name for o in out])
