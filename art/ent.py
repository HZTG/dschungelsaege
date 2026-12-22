# Update 39 "Affen-Koenig & Wald-Ent": der Wald-Ent (wandelnder Riesenbaum, Boss) + Affen-Koenig mit Thron.
# Blender: z oben, Gesicht +Y (= Godot -Z). Teile mit Ursprung am Gelenk zum Animieren.
# -> models/ent.glb (EntKoerper, EntArmL/R, EntBeinL/R) und models/koenig.glb (Thron, Koenig, Krone, Bananenberg)
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
random.seed(7)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")

# ------------------------------------------------------------------ Wald-Ent
reset()
BARK = mat("EntBark", (0.4, 0.28, 0.17)); BARKD = mat("EntBarkDark", (0.26, 0.17, 0.1)); BARKL = mat("EntBarkLight", (0.55, 0.4, 0.25))
MOSS = mat("Moss", (0.36, 0.52, 0.2)); LEAF = mat("EntLeaf", (0.3, 0.56, 0.2)); LEAF2 = mat("EntLeaf2", (0.45, 0.68, 0.22))
EYE = mat("EntEye", (1.0, 0.92, 0.45), emit=(1.0, 0.85, 0.3)); DARK = mat("Hollow", (0.07, 0.05, 0.04))
MUSH = mat("Mushroom", (0.85, 0.3, 0.2)); DOTS = mat("MushDot", (0.98, 0.95, 0.88)); FLOW = mat("EntFlower", (1.0, 0.55, 0.75))
NEST = mat("Nest", (0.6, 0.47, 0.28)); EGG = mat("Egg", (0.7, 0.85, 0.95))
parts = {}
# Koerper: knorriger Stamm (Huefte z 3.0 bis Schultern z 7.2), Rindenrippen, Gesicht, Moosbart, Krone oben
k = [cyl(1.35, 4.4, (0, 0, 5.1), BARK, 9, r2=1.05),
     cyl(1.42, 0.9, (0, 0, 3.2), BARKD, 9, r2=1.3),
     box((3.2, 1.6, 0.9), (0, 0, 7.3), BARK, 0.15, taper=(0.75, 0.8))]
for i in range(9):  # Rindenrippen rundum
    a = i / 9 * math.tau + 0.2
    k.append(box((0.22, 0.2, 3.6 + random.random() * 0.6), (math.sin(a) * 1.25, math.cos(a) * 1.25, 5.0), BARKD if i % 2 else BARKL, 0.04, rot=(0, 0, -a)))
# Gesicht vorne (+Y): tiefe Augenhoehlen mit Glimmen, Knubbelnase, Mund-Spalt, buschige Moos-Brauen
for s in (-1, 1):
    k += [box((0.5, 0.3, 0.36), (0.45 * s, 1.12, 6.2), DARK, 0.05),
          ico(0.15, (0.45 * s, 1.3, 6.2), EYE, 1),
          box((0.7, 0.35, 0.22), (0.48 * s, 1.2, 6.55), MOSS, 0.06, rot=(0, -0.25 * s, 0))]
k += [box((0.34, 0.6, 0.8), (0, 1.35, 5.75), BARKL, 0.1, taper=(0.6, 0.5)),
      box((1.0, 0.25, 0.16), (0, 1.15, 5.15), DARK, 0.04),
      box((0.14, 0.2, 0.14), (0.25, 1.2, 5.2), BARKL), box((0.14, 0.2, 0.14), (-0.3, 1.2, 5.2), BARKL)]
for i in range(7):  # Moos-Bart
    x = (i - 3) * 0.24
    k.append(box((0.22, 0.2, 0.9 + (3 - abs(i - 3)) * 0.35), (x, 1.12, 4.55 - (3 - abs(i - 3)) * 0.15), MOSS if i % 2 else LEAF, 0.05))
# Krone: dicke facettierte Laubbuschel auf Kopf und Schultern
for (x, y, z, r) in [(0, 0, 8.6, 1.6), (1.1, -0.3, 8.2, 1.2), (-1.2, 0.2, 8.3, 1.25), (0.2, -0.9, 9.3, 1.2), (-0.4, 0.5, 9.5, 1.0),
                     (1.7, 0.2, 7.7, 0.8), (-1.7, -0.1, 7.7, 0.85)]:
    k.append(ico(r, (x, y, z), LEAF if r > 1.1 else LEAF2, 1, (1, 1, 0.8)))
k += [cyl(0.12, 1.6, (0.6, 0.1, 9.6), BARK, 5, rot=(0, 0.5, 0), r2=0.04), cyl(0.1, 1.4, (-0.7, -0.2, 9.7), BARK, 5, rot=(0.2, -0.6, 0), r2=0.03)]
# Vogelnest mit Eiern oben drauf
k += [cyl(0.5, 0.25, (0.3, 0.3, 10.15), NEST, 8, r2=0.6), ico(0.12, (0.2, 0.3, 10.3), EGG, 1, (1, 1, 1.3)), ico(0.12, (0.42, 0.4, 10.3), EGG, 1, (1, 1, 1.3))]
# Pilze an der Seite, Blumen am Moos
for (x, y, z, s) in [(1.25, 0.4, 4.2, 1.0), (1.2, 0.0, 4.6, 0.7), (-1.2, -0.5, 5.6, 0.85)]:
    sd = 1 if x > 0 else -1
    k += [cyl(0.06 * s, 0.3 * s, (x, y, z), DOTS, 5, rot=(0, 1.57 * sd, 0)),
          cyl(0.28 * s, 0.14 * s, (x + 0.16 * sd, y, z + 0.05), MUSH, 7, rot=(0, 1.57 * sd, 0), r2=0.05)]
for (x, z) in [(-0.55, 6.85), (0.6, 6.8), (0.1, 4.0)]:
    k.append(ico(0.1, (x, 1.3, z), FLOW, 1))
parts["EntKoerper"] = join(k, "EntKoerper", origin=(0, 0, 3.0))
# Arme: Astarme (Schulter z 7.0), Ellbogen-Knubbel, Zweig-Finger, Blaetter
for s, nm in ((-1, "EntArmL"), (1, "EntArmR")):
    a = [cyl(0.42, 2.4, (1.95 * s, 0.1, 5.9), BARK, 7, rot=(0, 0.25 * s, 0), r2=0.34),
         ico(0.48, (2.25 * s, 0.15, 4.7), BARKD, 1),
         cyl(0.34, 2.2, (2.35 * s, 0.35, 3.6), BARK, 7, rot=(-0.2, -0.1 * s, 0), r2=0.26),
         ico(0.4, (2.4 * s, 0.55, 2.45), BARKL, 1, (1, 1, 0.8))]
    for f in range(4):  # Zweig-Finger
        fa = (f - 1.5) * 0.45
        a.append(cyl(0.09, 0.9, (2.4 * s + math.sin(fa) * 0.35, 0.7 + math.cos(fa) * 0.2, 2.0), BARKD, 5, rot=(0.4, fa * 0.6, 0), r2=0.03))
    a += [ico(0.55, (2.0 * s, -0.25, 6.6), LEAF2, 1), ico(0.35, (2.5 * s, 0.4, 4.5), LEAF, 1)]
    parts[nm] = join(a, nm, origin=(1.6 * s, 0, 7.0))
# Beine: Wurzel-Stumpen (Huefte z 3.0), Wurzel-Zehen
for s, nm in ((-1, "EntBeinL"), (1, "EntBeinR")):
    l = [cyl(0.62, 3.0, (0.75 * s, 0, 1.6), BARK, 8, r2=0.72), cyl(0.7, 0.4, (0.75 * s, 0.05, 0.25), BARKD, 8, r2=0.6)]
    for t in range(5):
        ta = (t - 2) * 0.55
        l.append(cyl(0.16, 1.1, (0.75 * s + math.sin(ta) * 0.75, math.cos(ta) * 0.75 + 0.1, 0.12), BARKD, 5, rot=(1.45, 0, -ta), r2=0.05))
    l.append(ico(0.3, (0.75 * s + 0.5 * s, 0.1, 2.2), MOSS, 1, (1, 1, 1.4)))
    parts[nm] = join(l, nm, origin=(0.75 * s, 0, 3.0))
export(os.path.join(M, "ent.glb"))
render_icon(os.path.join(I, "ent.png"), list(parts.values()), 128, cam_dir=(0.8, 1.8, 0.6))

# ------------------------------------------------------------------ Affen-Koenig
reset()
FUR = mat("Fur", (0.45, 0.28, 0.15)); FURD = mat("FurDark", (0.32, 0.19, 0.1)); SKIN = mat("MonkeySkin", (0.9, 0.72, 0.55))
GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.85, 0.3); RUBY = mat("Ruby", (0.9, 0.1, 0.2), 0.2, 0.2); CAPE = mat("Cape", (0.62, 0.1, 0.18))
ERM = mat("Ermine", (0.97, 0.95, 0.9)); ERMD = mat("ErmineDot", (0.1, 0.1, 0.1)); BAN = mat("Banana", (1.0, 0.86, 0.25)); BAND = mat("BananaTip", (0.35, 0.25, 0.1))
WOOD = mat("ThroneWood", (0.48, 0.3, 0.16)); WOODD = mat("ThroneWoodDark", (0.3, 0.18, 0.09)); LEAF = mat("Leaf", (0.3, 0.6, 0.22))
WHITE = mat("EyeWhite", (0.97, 0.97, 0.95)); BLACK = mat("Pupil", (0.05, 0.05, 0.06)); STONE = mat("Stone", (0.52, 0.5, 0.46))
out = []
# Thron: Holz-Thron auf Steinsockel, hohe Lehne mit Palmblaettern und goldener Bananen-Spitze
t = [box((3.2, 2.6, 0.5), (0, 0, 0.25), STONE, 0.08), box((2.6, 2.0, 0.4), (0, 0, 0.7), STONE, 0.06),
     box((1.8, 1.4, 0.3), (0, 0, 1.05), WOOD, 0.05), box((1.8, 0.25, 2.6), (0, -0.7, 2.3), WOOD, 0.05, taper=(0.8, 1))]
for x in (-0.9, 0.9):
    t += [cyl(0.12, 1.2, (x, 0.55, 0.9), WOODD, 6), cyl(0.12, 2.8, (x, -0.7, 2.1), WOODD, 6),
          box((0.2, 1.4, 0.15), (x, -0.05, 1.6), WOODD, 0.03), ico(0.16, (x, 0.6, 1.7), GOLD, 1)]
for i in range(5):
    a = (i - 2) * 0.45
    t.append(box((0.5, 0.06, 1.8), (math.sin(a) * 0.9, -0.82, 3.8 + math.cos(a) * 0.3), LEAF, 0.02, rot=(0, a, 0), taper=(0.3, 1)))
t += [cyl(0.12, 0.5, (0, -0.68, 3.75), GOLD, 6), box((0.18, 0.18, 0.6), (0, -0.62, 4.2), BAN, 0.05, rot=(0, 0.3, 0)),
      box((1.4, 0.1, 0.25), (0, -0.55, 3.25), GOLD, 0.03), ico(0.13, (0, -0.48, 3.25), RUBY, 1),
      box((1.6, 0.5, 0.25), (0, 1.25, 0.12), STONE, 0.04), box((1.0, 1.6, 0.04), (0, 1.0, 0.92), CAPE)]  # Stufe + Teppich
out.append(join(t, "Thron"))
# Koenig: dicker alter Affe, sitzend (Ursprung = Sitzflaeche), Umhang mit Hermelin, Bananen-Zepter, Goldzahn
from figur_kit import auf, glied, huelle, knolle, kugel, loft_z
from mathutils import Vector
# Figuren-Baukasten: facettierter dicker Bauch, Umhang als Schale, Kopf-Oberkante bleibt bei 1.75 (Krone in main.gd)
bauch = loft_z([(0.1, 0.36, 0.3, 0.3, 0.0), (0.35, 0.46, 0.42, 0.34, 0.02), (0.65, 0.47, 0.42, 0.34, 0.02), (0.9, 0.4, 0.33, 0.3, 0.0),
                (1.08, 0.26, 0.22, 0.22, 0.0)], FUR, 10)
kopf = knolle((0, 0.05, 1.45), 0.33, 0.31, 0.3, FUR, 10, 5)
gesicht = kugel((0, 0.27, 1.42), 0.22, SKIN, 1.2, 0.45, 0.85)
schnauze = kugel((0, 0.36, 1.25), 0.16, SKIN, 1.25, 0.65, 0.7)
kg = [bauch, kopf, gesicht, schnauze, kugel((0, 0.36, 0.48), 0.28, SKIN, 1.0, 0.3, 1.15),
      loft_z([(0.15, 0.53, 0.25, 0.42, -0.02), (0.6, 0.5, 0.2, 0.4, -0.02), (1.0, 0.45, 0.15, 0.36, -0.02)], CAPE, 10, bogen=(math.pi + 0.15, 2 * math.pi - 0.15)),
      loft_z([(0.92, 0.5, 0.43, 0.4, 0.0), (1.02, 0.52, 0.44, 0.42, 0.0), (1.12, 0.36, 0.3, 0.3, 0.0)], ERM, 10),
      huelle([Vector((a * 0.22, 0.32, 1.17)) for a in (-1, 1)] + [Vector((a * 0.14, 0.42, 1.08)) for a in (-1, 1)]
             + [Vector((0, 0.46, 0.96)), Vector((0, 0.3, 1.0))], ERM)]  # weißer Opa-Bart
erm = kg[6]
kg += [auf(erm, -0.42 + i * 0.17, 1.02, (0.05, 0.02, 0.07), ERMD) for i in range(6)]
kg += [auf(schnauze, 0, 1.22, (0.22, 0.02, 0.035), BLACK), auf(schnauze, 0.06, 1.205, (0.05, 0.025, 0.05), GOLD, tiefe=-0.004),
       kugel((0, 0.47, 1.3), 0.04, FURD, 1.4, 0.7, 0.8)]
for s in (-1, 1):
    kg += [auf(gesicht, 0.13 * s, 1.5, (0.12, 0.02, 0.09), WHITE), auf(gesicht, 0.12 * s, 1.49, (0.06, 0.026, 0.06), BLACK, tiefe=-0.002),
           auf(kopf, 0.14 * s, 1.6, (0.16, 0.035, 0.045), ERM, rot=-0.25 * s, tiefe=-0.004),  # buschige weiße Brauen
           kugel((0.34 * s, 0.05, 1.48), 0.11, SKIN, 0.45, 0.75, 1.0),
           glied([(0.42 * s, 0.05, 0.98), (0.55 * s, 0.15, 0.7), (0.55 * s, 0.38, 0.42)], [0.13, 0.11, 0.1], FUR), kugel((0.55 * s, 0.42, 0.36), 0.11, SKIN),
           glied([(0.25 * s, 0.1, 0.15), (0.25 * s, 0.5, 0.12), (0.25 * s, 0.62, -0.05)], [0.15, 0.12, 0.1], FURD),
           huelle([Vector((0.25 * s + a * 0.12, y, z)) for a in (-1, 1) for (y, z) in ((0.5, -0.08), (0.52, -0.16), (0.82, -0.16), (0.8, -0.1))], SKIN)]
kg += [cyl(0.05, 1.1, (0.62, 0.48, 0.75), GOLD, 6, rot=(0.15, 0.25, 0)), box((0.2, 0.2, 0.36), (0.66, 0.55, 1.35), BAN, 0.06, rot=(0, 0.35, 0)), ico(0.08, (0.6, 0.47, 1.12), RUBY, 1)]
out.append(join(kg, "Koenig"))
# Krone separat (wippt beim Lachen)
kr = [cyl(0.32, 0.18, (0, 0, 0.09), GOLD, 8)]
for i in range(8):
    a = i / 8 * math.tau
    kr.append(cyl(0.07, 0.22, (math.sin(a) * 0.29, math.cos(a) * 0.29, 0.28), GOLD, 4, r2=0.01))
kr += [ico(0.07, (0, 0.31, 0.1), RUBY, 1), ico(0.05, (0.3, 0, 0.1), RUBY, 1), ico(0.05, (-0.3, 0, 0.1), RUBY, 1)]
out.append(join(kr, "Krone"))
# Bananenberg (Tribut-Haufen)
bb = []
for i in range(26):
    a = random.random() * math.tau
    r = random.random() ** 0.7 * 0.9
    z = 0.1 + (0.9 - r) * 0.55 + random.random() * 0.1
    bb.append(box((0.12, 0.42, 0.12), (math.cos(a) * r, math.sin(a) * r, z), BAN, 0.04, rot=(random.random() * 0.6, 0.3, a)))
    if i % 3 == 0:
        bb.append(box((0.05, 0.05, 0.05), (math.cos(a) * r, math.sin(a) * r + 0.2, z), BAND))
out.append(join(bb, "Bananenberg"))
export(os.path.join(M, "koenig.glb"))
render_icon(os.path.join(I, "affenkoenig.png"), [out[1]], 128, cam_dir=(0.4, 1.8, 0.4))
print("OK")
