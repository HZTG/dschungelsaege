# Update 85 Holzfaeller-Waffen (Adrian: "die Waffen sind kacke ... das ist ein Holzfaeller-Spiel").
# Griffpunkt = Ursprung, Stiel entlang +Z, Klinge/Spitze nach +Y (wie art/werkzeuge.py). Geschosse fliegen nach +Y.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
WOOD = mat("Wood", (0.62, 0.4, 0.22)); WDD = mat("WoodDark", (0.4, 0.24, 0.12)); LEATHER = mat("Leather", (0.38, 0.2, 0.08))
IRON = mat("Iron", (0.45, 0.46, 0.5), 0.7, 0.45); STEEL = mat("Steel", (0.82, 0.84, 0.9), 0.9, 0.25); EDGE = mat("Edge", (0.97, 0.97, 1.0), 1.0, 0.15)
RED = mat("RedPaint", (0.75, 0.12, 0.08)); HARZ = mat("Harz", (1.0, 0.62, 0.12), emit=(0.6, 0.3, 0.0)); ROPE = mat("Rope", (0.78, 0.66, 0.42))
BARK = mat("Bark", (0.42, 0.28, 0.16)); RING = mat("Ringe", (0.9, 0.74, 0.5)); BRASS = mat("Messing", (0.9, 0.7, 0.3), 0.8, 0.35)
objs = {}

def beil(s=1.0, z0=0.0):
    pts = [(-0.04 * s, z0 + 0.34 * s), (0.06 * s, z0 + 0.33 * s), (0.2 * s, z0 + 0.42 * s), (0.22 * s, z0 + 0.22 * s), (0.06 * s, z0 + 0.27 * s), (-0.04 * s, z0 + 0.26 * s)]
    return [box((0.04 * s, 0.045 * s, 0.42 * s), (0, 0, z0 + 0.14 * s), WOOD, 0.01, taper=(0.9, 0.9)),
            box((0.05 * s, 0.055 * s, 0.1 * s), (0, 0, z0 - 0.02 * s), LEATHER, 0.008),
            prism(pts, 0.06 * s, m=STEEL, sharp={2, 3}),
            prism([(0.18 * s, z0 + 0.41 * s), (0.215 * s, z0 + 0.425 * s), (0.225 * s, z0 + 0.215 * s), (0.19 * s, z0 + 0.235 * s)], 0.035 * s, m=EDGE, sharp={1, 2}),
            box((0.07 * s, 0.08 * s, 0.07 * s), (0, -0.02 * s, z0 + 0.3 * s), IRON, 0.008)]

# 1 Wurfbeil: kleines Beil mit rotem Band
objs["Wurfbeil"] = join(beil() + [box((0.05, 0.06, 0.03), (0, 0, 0.1), RED)], "Wurfbeil")
objs["ProjBeil"] = join(beil(1.0, -0.2), "ProjBeil")

# 2 Floesserhaken: langer Stiel, Stahlspitze, gebogener Haken
h = [cyl(0.028, 1.3, (0, 0, 0.45), WOOD, 8), box((0.07, 0.07, 0.16), (0, 0, 0.0), LEATHER, 0.01),
     cyl(0.04, 0.12, (0, 0, 1.1), IRON, 8), cyl(0.035, 0.22, (0, 0, 1.27), STEEL, 6, r2=0.0)]
for k in range(5):
    a = k * 0.35
    h.append(box((0.03, 0.05, 0.09), (0, 0.06 + math.sin(a) * 0.14, 1.12 - (1 - math.cos(a)) * 0.14), STEEL, 0.005, rot=(a, 0, 0)))
objs["Floesserhaken"] = join(h, "Floesserhaken")
objs["ProjHaken"] = join([cyl(0.022, 0.8, (0, 0, 0), WOOD, 6, rot=(math.pi / 2, 0, 0)), cyl(0.03, 0.18, (0, 0.48, 0), STEEL, 6, r2=0.0, rot=(-math.pi / 2, 0, 0)),
                          box((0.03, 0.05, 0.12), (0, 0.32, 0.08), STEEL)], "ProjHaken")

# 3 Keil-Armbrust: Holzschaft, Bogen aus Federstahl, Seil, Eisenkeil eingelegt
k = [box((0.07, 0.06, 0.6), (0, 0, 0.25), WDD, 0.015), box((0.06, 0.12, 0.14), (0, -0.07, 0.0), WOOD, 0.015),
     box((0.6, 0.04, 0.04), (0, 0, 0.5), STEEL, 0.01, taper=(0.4, 1.0)), box((0.56, 0.01, 0.01), (0, -0.04, 0.47), ROPE),
     prism([(-0.03, 0.5), (0.03, 0.5), (0.0, 0.6)], 0.04, m=IRON, plane='XZ')]
objs["KeilArmbrust"] = join(k, "KeilArmbrust")
objs["ProjKeil"] = join([prism([(-0.06, -0.08), (0.06, -0.08), (0.0, 0.1)], 0.06, m=IRON, plane='XY', sharp={2})], "ProjKeil")

# 4 Harz-Spritze: Holzpumpe mit leuchtendem Harz-Tank
z = [cyl(0.05, 0.5, (0, 0, 0.3), WOOD, 8), cyl(0.07, 0.2, (0, 0, 0.32), HARZ, 8), cyl(0.075, 0.03, (0, 0, 0.22), BRASS, 8),
     cyl(0.075, 0.03, (0, 0, 0.42), BRASS, 8), cyl(0.02, 0.15, (0, 0, 0.62), BRASS, 6, r2=0.012), box((0.05, 0.1, 0.14), (0, -0.07, 0.05), WDD, 0.01),
     cyl(0.012, 0.22, (0, 0, -0.08), WOOD, 6), box((0.12, 0.03, 0.03), (0, 0, -0.2), WOOD, 0.005)]
objs["HarzSpritze"] = join(z, "HarzSpritze")
objs["ProjHarz"] = join([ico(0.1, (0, 0, 0), HARZ, 1, (1.0, 1.4, 1.0))], "ProjHarz")

# 5 Stamm-Kanone: hohler Baumstamm mit Eisenringen auf Schulterstuetze
c = [cyl(0.15, 0.8, (0, 0, 0.35), BARK, 10), cyl(0.11, 0.02, (0, 0, 0.76), RING, 10), cyl(0.07, 0.03, (0, 0, 0.765), WDD, 10)]
for zz in (0.1, 0.4, 0.68):
    c.append(cyl(0.16, 0.04, (0, 0, zz), IRON, 10))
c += [box((0.08, 0.2, 0.08), (0, -0.16, 0.2), WOOD, 0.015), box((0.06, 0.06, 0.14), (0, -0.25, 0.14), LEATHER, 0.01),
      cyl(0.012, 0.1, (0.1, 0.05, 0.15), ROPE, 4, rot=(0.5, 0, 0))]
objs["StammKanone"] = join(c, "StammKanone")
objs["ProjStamm"] = join([cyl(0.1, 0.35, (0, 0, 0), BARK, 8, rot=(math.pi / 2, 0, 0)), cyl(0.085, 0.36, (0, 0, 0), RING, 8, rot=(math.pi / 2, 0, 0))], "ProjStamm")

# 6 Saegenwerfer: Motor-Gehaeuse, Magazin mit Kreissaegeblaettern
def blatt(r, loc, rot=(0, 0, 0)):
    o = [cyl(r, 0.02, loc, STEEL, 16, rot=rot), cyl(r * 0.25, 0.03, loc, IRON, 8, rot=rot)]
    for k in range(12):
        a = k * math.tau / 12
        p = (loc[0] + math.cos(a) * r * 1.02, loc[1] + math.sin(a) * r * 1.02, loc[2]) if rot == (0, 0, 0) else None
        if p:
            o.append(box((0.03, 0.03, 0.02), p, EDGE, rot=(0, 0, a + 0.6)))
    return o
w = [box((0.16, 0.2, 0.36), (0, 0, 0.25), RED, 0.03), box((0.17, 0.12, 0.12), (0, 0.04, 0.46), IRON, 0.02),
     box((0.06, 0.1, 0.14), (0, -0.12, 0.02), WDD, 0.01), cyl(0.03, 0.14, (0, 0, 0.58), IRON, 8)]
for k in range(3):
    w += [cyl(0.12, 0.012, (0, 0.18, 0.18 + k * 0.05), STEEL, 16)]
objs["SaegenWerfer"] = join(w, "SaegenWerfer")
objs["ProjSaege"] = join(blatt(0.18, (0, 0, 0)), "ProjSaege")

export(os.path.join(M, "waffen2.glb"), list(objs.values()))
for n in ["Wurfbeil", "Floesserhaken", "KeilArmbrust", "HarzSpritze", "StammKanone", "SaegenWerfer"]:
    render_icon(os.path.join(I, n.lower() + ".png"), [objs[n]], cam_dir=(1.2, -0.8, 0.5))
