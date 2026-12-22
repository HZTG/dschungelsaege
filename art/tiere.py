# Update 62 Begleiter & Tiere: Eule, Pfau (+ Rad), Frosch, Ameise mit Blatt, Gluehwuermchen-Glas am Pfahl, Tierhaus.
# Blender: z oben, Front +Y (Godot -Z). Ursprung jeweils am Boden.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
BRN = mat("EuleBraun", (0.5, 0.34, 0.2)); BRL = mat("EuleBauch", (0.86, 0.74, 0.55)); YEL = mat("Augengelb", (1.0, 0.8, 0.15), emit=(0.6, 0.45, 0.05))
BLK = mat("Schwarz", (0.05, 0.05, 0.06)); ORA = mat("Schnabel", (0.95, 0.55, 0.15)); WHT = mat("Weiss", (0.95, 0.95, 0.92))
PBL = mat("PfauBlau", (0.12, 0.35, 0.8)); PGR = mat("PfauGruen", (0.15, 0.55, 0.35)); PGO = mat("PfauGold", (0.85, 0.7, 0.2), 0.4, 0.4)
PEYE = mat("PfauAuge", (0.1, 0.2, 0.6)); LEG = mat("Beine", (0.55, 0.45, 0.35))
FGR = mat("FroschGruen", (0.35, 0.72, 0.22)); FBL = mat("FroschBauch", (0.85, 0.9, 0.55))
LEAF = mat("Blatt", (0.3, 0.65, 0.2)); WD = mat("WoodMid", (0.58, 0.37, 0.2)); WDD = mat("WoodDark", (0.36, 0.2, 0.11))
ROOF = mat("DachRot", (0.72, 0.28, 0.18)); GLAS = mat("GlasLicht", (0.85, 1.0, 0.5), emit=(0.7, 1.0, 0.25)); MET = mat("Metall", (0.4, 0.4, 0.42), 0.8, 0.4)
STR = mat("Stroh", (0.9, 0.78, 0.4))

# ---- Eule (sitzt, 0.6 m hoch)
e = [ico(0.24, (0, 0, 0.3), BRN, 2, (1.0, 0.9, 1.25)), ico(0.17, (0, 0.1, 0.27), BRL, 2, (1.0, 0.6, 1.2)),
     ico(0.19, (0, 0, 0.58), BRN, 2, (1.1, 1.0, 0.9))]
for sx in (-1, 1):
    e += [cyl(0.075, 0.03, (sx * 0.08, 0.17, 0.6), YEL, 12, rot=(math.pi / 2, 0, 0)),
          cyl(0.035, 0.03, (sx * 0.08, 0.185, 0.6), BLK, 8, rot=(math.pi / 2, 0, 0)),
          box((0.05, 0.05, 0.12), (sx * 0.13, 0.0, 0.75), BRN, rot=(0, sx * 0.4, 0), taper=(0.3, 0.3)),
          ico(0.14, (sx * 0.2, -0.02, 0.32), BRN, 1, (0.4, 0.8, 1.2)),
          box((0.04, 0.08, 0.03), (sx * 0.07, 0.08, 0.02), ORA)]
e.append(cyl(0.035, 0.07, (0, 0.2, 0.54), ORA, 4, r2=0.0, rot=(math.pi / 2 + 0.6, 0, 0)))
eule = join(e, "Eule")

# ---- Pfau (Koerper; Rad ist eigenes Objekt)
p = [ico(0.26, (0, 0, 0.62), PBL, 2, (0.8, 1.2, 0.85)), cyl(0.06, 0.5, (0, 0.2, 0.95), PBL, 8, rot=(-0.35, 0, 0)),
     ico(0.09, (0, 0.3, 1.22), PBL, 2), cyl(0.02, 0.1, (0, 0.4, 1.21), PGO, 4, r2=0.0, rot=(-math.pi / 2, 0, 0)),
     box((0.36, 0.9, 0.06), (0, -0.6, 0.55), PGR, rot=(0.25, 0, 0), taper=(1.6, 1.0))]
for sx in (-1, 1):
    p += [cyl(0.02, 0.42, (sx * 0.08, 0.0, 0.22), LEG, 6), box((0.05, 0.12, 0.02), (sx * 0.08, 0.05, 0.01), LEG),
          ico(0.022, (sx * 0.045, 0.37, 1.25), BLK, 1)]
for k in (-1, 0, 1):
    p += [cyl(0.008, 0.16, (k * 0.04, 0.27, 1.37), PGO, 4), ico(0.025, (k * 0.04, 0.27, 1.45), PBL, 1)]
pfau = join(p, "Pfau")
r = []
for k in range(13):
    a = (k / 12.0 - 0.5) * math.pi * 0.95
    dx, dz = math.sin(a), math.cos(a)
    r.append(box((0.14, 0.02, 1.3), (dx * 0.65, 0, dz * 0.65), PGR, rot=(0, a, 0), taper=(1.8, 1.0)))
    r.append(ico(0.075, (dx * 1.15, 0.015, dz * 1.15), PGO, 1, (1.0, 0.3, 1.2)))
    r.append(ico(0.045, (dx * 1.15, 0.03, dz * 1.15), PEYE, 1, (1.0, 0.3, 1.2)))
rad = join(r, "PfauRad")

# ---- Frosch (sitzt, 0.2 m)
f = [ico(0.12, (0, 0, 0.1), FGR, 2, (1.0, 1.2, 0.75)), ico(0.08, (0, 0.06, 0.08), FBL, 1, (1.0, 1.0, 0.6))]
for sx in (-1, 1):
    f += [ico(0.045, (sx * 0.06, 0.07, 0.18), FGR, 1), ico(0.025, (sx * 0.065, 0.1, 0.2), BLK, 1),
          ico(0.06, (sx * 0.1, -0.06, 0.05), FGR, 1, (0.8, 1.4, 0.6))]
frosch = join(f, "Frosch")

# ---- Ameise mit Blatt (0.08 m lang, wird in Godot vergroessert)
a = [ico(0.02, (0, -0.03, 0.02), BLK, 1, (1, 1.3, 1)), ico(0.014, (0, 0, 0.02), BLK, 1), ico(0.016, (0, 0.025, 0.025), BLK, 1),
     box((0.05, 0.06, 0.004), (0, -0.01, 0.06), LEAF, rot=(0.3, 0, 0.2), taper=(0.4, 1.0))]
ameise = join(a, "Ameise")

# ---- Gluehwuermchen-Glas am Pfahl
g = [box((0.1, 0.1, 1.5), (0, 0, 0.75), WD, 0.01), box((0.45, 0.06, 0.06), (0.2, 0, 1.45), WD),
     cyl(0.01, 0.12, (0.38, 0, 1.36), MET, 4), cyl(0.09, 0.2, (0.38, 0, 1.2), GLAS, 10),
     cyl(0.095, 0.04, (0.38, 0, 1.31), MET, 10)]
glas = join(g, "GlasPfahl")

# ---- Tierhaus: kleine Huette mit runder Tuer, Pfoten-Schild, Futternapf
t = [box((2.4, 2.0, 0.15), (0, 0, 0.075), WDD), box((2.2, 1.8, 1.5), (0, 0, 0.9), WD, 0.03)]
for k in range(5):
    t.append(box((2.22, 1.82, 0.04), (0, 0, 0.35 + k * 0.28), WDD))
t += [box((1.4, 2.6, 0.1), (-0.62, 0, 1.9), ROOF, rot=(0, -0.75, 0)), box((1.4, 2.6, 0.1), (0.62, 0, 1.9), ROOF, rot=(0, 0.75, 0)),
      cyl(0.42, 0.06, (0, 0.91, 0.62), BLK, 14, rot=(math.pi / 2, 0, 0)), cyl(0.48, 0.05, (0, 0.92, 0.62), WDD, 14, rot=(math.pi / 2, 0, 0)),
      box((0.7, 0.06, 0.45), (0.0, 0.93, 1.45), STR)]
for (x, z, rr) in ((0, 1.42, 0.09), (-0.12, 1.53, 0.045), (0, 1.57, 0.045), (0.12, 1.53, 0.045)):
    t.append(cyl(rr, 0.03, (x, 0.97, z), WDD, 8, rot=(math.pi / 2, 0, 0)))
t += [cyl(0.22, 0.1, (0.75, 1.3, 0.05), MET, 12, r2=0.17), ico(0.06, (0.72, 1.3, 0.12), ORA, 1), ico(0.05, (0.8, 1.25, 0.12), FGR, 1)]
tierhaus = join(t, "Tierhaus")

export(os.path.join(M, "tiere.glb"), [eule, pfau, rad, frosch, ameise, glas, tierhaus])
for x in (eule, pfau, rad, frosch, ameise, glas):
    x.hide_set(True); x.hide_render = True
render_icon(os.path.join(I, "st_tierhaus.png"), [tierhaus], 128, cam_dir=(1.0, 1.7, 0.8))
tierhaus.hide_set(True); tierhaus.hide_render = True
for x in (pfau, rad):
    x.hide_set(False); x.hide_render = False
render_icon(os.path.join(I, "tier_pfau.png"), [pfau, rad], 128, cam_dir=(1.6, 1.2, 0.5))
