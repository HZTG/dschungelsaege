# v23 Transport: Reittier Kapi (Riesen-Wasserschwein mit Sattel), Blaetter-Gleiter, Enterhaken.
# Blender: z oben, Front +Y (= Godot -Z, Blickrichtung des Spielers). Icons st_kapi/st_gleiter/st_haken.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
FUR = mat("KapiFur", (0.55, 0.36, 0.2)); FURD = mat("KapiDark", (0.42, 0.27, 0.15)); NOSE = mat("KapiNose", (0.15, 0.1, 0.08))
EYE = mat("Eye", (0.05, 0.05, 0.05)); SHINE = mat("Shine", (1, 1, 1)); SAD = mat("Saddle", (0.7, 0.15, 0.12)); GOLD = mat("Gold", (1.0, 0.78, 0.2), 0.9, 0.3)
LEATHER = mat("Leather", (0.35, 0.2, 0.1)); BAMBUS = mat("Bambus", (0.75, 0.7, 0.35)); LEAF = mat("BigLeaf", (0.3, 0.7, 0.25)); LEAFD = mat("BigLeafDark", (0.2, 0.5, 0.18))
IRON = mat("Iron", (0.45, 0.47, 0.5), 0.8, 0.4); ROPE = mat("Rope", (0.78, 0.66, 0.42))

# ---------------------------------------------------------------- Kapi
k = [box((0.95, 1.55, 0.78), (0, 0, 0.78), FUR, 0.18),                 # Koerper (eckig, wie ein Ziegel mit Fell)
     box((0.85, 0.5, 0.6), (0, -0.75, 0.82), FURD, 0.15),              # Po
     box((0.62, 0.72, 0.56), (0, 0.98, 1.0), FUR, 0.14),               # Kopf
     box((0.56, 0.38, 0.42), (0, 1.42, 0.92), FUR, 0.12),              # Schnauze (Kapibara: lang und stumpf)
     box((0.4, 0.06, 0.16), (0, 1.62, 1.0), NOSE, 0.02),
     box((0.24, 0.05, 0.03), (0, 1.62, 0.8), NOSE)]                    # Mund
for sx in (-1, 1):
    k += [box((0.1, 0.1, 0.1), (sx * 0.3, 1.18, 1.14), EYE, 0.02), box((0.04, 0.03, 0.04), (sx * 0.31, 1.235, 1.17), SHINE),
          box((0.14, 0.1, 0.12), (sx * 0.24, 0.75, 1.34), FURD, 0.03),  # Ohren
          box((0.16, 0.08, 0.05), (sx * 0.29, 1.18, 1.22), FURD)]       # schlaefrige Lider
for (x, y) in ((-0.32, 0.5), (0.32, 0.5), (-0.32, -0.55), (0.32, -0.55)):
    k += [cyl(0.13, 0.5, (x, y, 0.25), FURD, 8), box((0.24, 0.3, 0.08), (x, y + 0.06, 0.04), NOSE, 0.02)]
# Sattel mit Goldrand, Gurt, Steigbuegel, Zuegel
k += [box((0.8, 0.7, 0.12), (0, -0.05, 1.22), SAD, 0.04), box((0.84, 0.74, 0.04), (0, -0.05, 1.17), GOLD),
      box((0.5, 0.12, 0.2), (0, 0.27, 1.32), SAD, 0.04), box((1.0, 0.12, 0.05), (0, -0.05, 0.85), LEATHER)]
for sx in (-1, 1):
    k += [box((0.03, 0.04, 0.5), (sx * 0.5, -0.05, 0.92), LEATHER), box((0.14, 0.1, 0.03), (sx * 0.5, -0.05, 0.66), GOLD),
          box((0.03, 0.8, 0.03), (sx * 0.3, 0.75, 1.2), LEATHER, rot=(0.25, 0, 0))]
# Satteltaschen mit Stamm drin
for sx in (-1, 1):
    k += [box((0.12, 0.45, 0.4), (sx * 0.55, -0.45, 0.95), LEATHER, 0.04), cyl(0.09, 0.5, (sx * 0.55, -0.45, 1.2), FURD, 8, rot=(math.pi / 2, 0, 0))]
kapi = join(k, "Kapi")

# ---------------------------------------------------------------- Gleiter (Riesenblatt auf Bambusrahmen)
g = [cyl(0.03, 2.6, (0, 0, 0), BAMBUS, 6, rot=(0, math.pi / 2, 0)), cyl(0.03, 1.2, (0, 0, -0.1), BAMBUS, 6, rot=(math.pi / 2, 0, 0))]
for sx in (-1, 1):
    pts = [(0, 0)]
    for t in range(1, 12):
        u = t / 12
        pts.append((sx * 1.35 * u, 0.55 * math.sin(u * math.pi) + 0.1))
    pts.append((sx * 1.35, 0.0))
    for t in range(11, 0, -1):
        u = t / 12
        pts.append((sx * 1.35 * u, -0.45 * math.sin(u * math.pi)))
    leaf = prism(pts, 0.02, (0, 0, 0.02), LEAF if sx > 0 else LEAFD, plane='XY')
    g.append(leaf)
    for r in range(4):  # Blattadern
        x = sx * (0.25 + r * 0.28)
        g.append(box((0.02, 0.6 - r * 0.1, 0.01), (x, 0.0, 0.04), LEAFD if sx > 0 else LEAF, rot=(0, 0, sx * 0.4)))
g += [cyl(0.015, 0.8, (sx * 0.4, 0, -0.4), ROPE, 4, rot=(0, sx * 0.5, 0)) for sx in (-1, 1)]
gleiter = join(g, "Gleiter")

# ---------------------------------------------------------------- Enterhaken
h = [cyl(0.05, 0.5, (0, 0, 0.25), IRON, 8), cyl(0.09, 0.08, (0, 0, 0.02), IRON, 8)]
for a in range(3):
    ang = a * math.tau / 3
    c, s = math.cos(ang), math.sin(ang)
    h.append(box((0.06, 0.3, 0.06), (c * 0.15, s * 0.15, 0.55), IRON, 0.01, rot=(0, 0, ang + math.pi / 2)))
    h.append(box((0.06, 0.06, 0.22), (c * 0.29, s * 0.29, 0.44), IRON, 0.01))
    h.append(box((0.05, 0.05, 0.08), (c * 0.25, s * 0.25, 0.33), IRON, 0.01))
for r in range(5):  # Seil-Rolle unten
    h.append(cyl(0.18 - r * 0.005, 0.04, (0, 0, -0.06 - r * 0.045), ROPE, 10))
haken = join(h, "Haken")

export(os.path.join(M, "transport.glb"), [kapi, gleiter, haken])
for o in (kapi, gleiter, haken):
    o.hide_render = True
for o, n, cam in ((kapi, "st_kapi", (1.6, 1.2, 0.8)), (gleiter, "st_gleiter", (0.3, -1.0, 1.6)), (haken, "st_haken", (1.2, -1.4, 0.7))):
    o.hide_render = False
    render_icon(os.path.join(I, n + ".png"), [o], 128, cam_dir=cam)
    o.hide_render = True
