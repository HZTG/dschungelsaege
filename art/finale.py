# Update 61 Grosses Finale: Denkmal im Camp (Saison-Sieger), Pfad-Laterne zum Mega-Baum, Mega-Nuss (faellt beim Wehren).
# Blender: z oben, Front +Y (Godot -Z). Objekte: Denkmal, Laterne (Glas-Material "LaternGlas"), MegaNuss.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
STONE = mat("Stein", (0.58, 0.56, 0.52)); STONE2 = mat("SteinDunkel", (0.4, 0.4, 0.38)); MOSS = mat("Moos", (0.32, 0.52, 0.2))
BARK = mat("Rinde", (0.42, 0.27, 0.15)); RING = mat("Jahresringe", (0.86, 0.66, 0.4)); GOLD = mat("Gold", (1.0, 0.77, 0.24), 0.9, 0.3)
WD = mat("WoodDark", (0.3, 0.18, 0.1)); MET = mat("Metall", (0.32, 0.32, 0.35), 0.8, 0.4)
GLAS = mat("LaternGlas", (1.0, 0.82, 0.45), emit=(1.0, 0.62, 0.2)); NUSS = mat("Nuss", (0.5, 0.3, 0.14)); NUSS2 = mat("NussKappe", (0.33, 0.2, 0.09))

# ---- Denkmal: Steinsockel mit Stufen, Baumstumpf, goldene Riesen-Axt im Stumpf, Tafel vorne
o = [box((4.2, 4.2, 0.3), (0, 0, 0.15), STONE2, 0.04),
     box((3.4, 3.4, 0.35), (0, 0, 0.47), STONE, 0.05),
     box((2.6, 2.6, 0.9), (0, 0, 1.09), STONE, 0.06, taper=(0.92, 0.92))]
for a in range(6):  # Moosflecken an den Kanten
    ang = a * 1.05 + 0.4
    o.append(ico(0.22, (math.cos(ang) * 1.55, math.sin(ang) * 1.55, 0.62), MOSS, 1, (1.4, 1.0, 0.45)))
o += [cyl(0.95, 1.0, (0, 0, 2.04), BARK, 10, r2=0.82), cyl(0.8, 0.04, (0, 0, 2.55), RING, 10)]
for k in range(5):  # Wurzeln
    ang = k * math.tau / 5 + 0.3
    o.append(box((0.5, 0.32, 0.5), (math.cos(ang) * 0.95, math.sin(ang) * 0.95, 1.72), BARK, 0.04, rot=(0, 0.5, ang), taper=(0.5, 0.7)))
denkmal_parts = o
# Axt: Stiel schraeg, Kopf steckt im Stumpf
axe = [cyl(0.09, 2.2, (0.45, 0, 3.9), WD, 8, rot=(0, 0.45, 0)),
       box((1.0, 0.14, 0.75), (-0.3, 0, 2.85), GOLD, 0.02, rot=(0, 0.45, 0), taper=(1.0, 0.5)),
       box((0.2, 0.18, 0.5), (0.1, 0, 3.05), GOLD, 0.02, rot=(0, 0.45, 0)),
       cyl(0.13, 0.22, (0.93, 0, 4.88), GOLD, 8, rot=(0, 0.45, 0))]
o += axe
# Tafel vorne (Text kommt in Godot als Label3D)
o += [box((1.9, 0.08, 0.7), (0, 1.25, 1.1), WD, 0.03), box((2.0, 0.06, 0.08), (0, 1.29, 1.48), GOLD), box((2.0, 0.06, 0.08), (0, 1.29, 0.72), GOLD)]
denkmal = join(o, "Denkmal")

# ---- Laterne am Pfad
l = [box((0.5, 0.5, 0.2), (0, 0, 0.1), STONE, 0.03), box((0.16, 0.16, 2.3), (0, 0, 1.35), WD, 0.02),
     box((0.7, 0.1, 0.1), (0.3, 0, 2.4), WD), box((0.04, 0.04, 0.3), (0.58, 0, 2.25), MET),
     box((0.34, 0.34, 0.06), (0.58, 0, 2.08), MET), box((0.26, 0.26, 0.36), (0.58, 0, 1.87), GLAS),
     box((0.38, 0.38, 0.06), (0.58, 0, 1.66), MET), cyl(0.24, 0.16, (0.58, 0, 2.17), MET, 4, r2=0.02, rot=(0, 0, math.pi / 4))]
for sx in (-1, 1):
    for sy in (-1, 1):
        l.append(box((0.03, 0.03, 0.36), (0.58 + sx * 0.14, sy * 0.14, 1.87), MET))
laterne = join(l, "Laterne")

# ---- Mega-Nuss (Durchmesser ~1.1 m)
nuss = join([ico(0.55, (0, 0, 0), NUSS, 2, (1.0, 1.0, 1.15)), cyl(0.48, 0.3, (0, 0, 0.5), NUSS2, 10, r2=0.3),
             cyl(0.05, 0.3, (0, 0, 0.75), WD, 6)], "MegaNuss")

export(os.path.join(M, "finale.glb"), [denkmal, laterne, nuss])
for x in (laterne, nuss):
    x.hide_set(True); x.hide_render = True
render_icon(os.path.join(I, "st_denkmal.png"), [denkmal], 128, cam_dir=(1.0, 1.7, 0.7))
