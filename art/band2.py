# Update 45 "Fritz' Band": Tukan mit Bambusfloete, Frosch mit Rasseln auf einem Pilz, Papageien-Saengerin
# mit Kokos-Mikrofon auf einer Sitzstange. Blender: z oben, Gesicht +Y (= Godot -Z).
# -> models/band2.glb (BTukan, BTukanFluegelL/R, Floete, Kiste, Frosch, FroschArmL/R, Pilzhocker, Stange, Mikro)
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")

reset()
from figur_kit import glied, kugel
from mathutils import Vector
BLACK = mat("TukanBlack", (0.07, 0.07, 0.09)); WHITE = mat("TukanWhite", (0.96, 0.93, 0.82)); BEAK = mat("TukanBeak", (1.0, 0.55, 0.1))
BEAKT = mat("TukanTip", (0.85, 0.15, 0.1)); BLUE = mat("EyeRing", (0.25, 0.55, 0.95)); EYE = mat("Pupil", (0.03, 0.03, 0.04))
BAMBOO = mat("Bamboo", (0.78, 0.7, 0.36)); BAMBOOD = mat("BambooRing", (0.52, 0.45, 0.2)); WOOD = mat("Wood", (0.55, 0.36, 0.2))
WOODD = mat("WoodDark", (0.33, 0.2, 0.1)); FROG = mat("FrogGreen", (0.35, 0.68, 0.22)); FROGD = mat("FrogDark", (0.2, 0.45, 0.14))
BELLY = mat("FrogBelly", (0.88, 0.86, 0.55)); MOUTH = mat("FrogMouth", (0.55, 0.12, 0.12)); EYEW = mat("EyeWhite", (0.97, 0.97, 0.95))
SHROOM = mat("ShroomCap", (0.82, 0.18, 0.12)); DOTS = mat("ShroomDots", (0.98, 0.95, 0.88)); STEM = mat("ShroomStem", (0.92, 0.86, 0.72))
COCO = mat("Coconut", (0.42, 0.27, 0.14)); MESH = mat("MicMesh", (0.6, 0.6, 0.62), 0.7, 0.4); ROPE = mat("Rope", (0.75, 0.62, 0.4))
RED = mat("MaracaRed", (0.9, 0.3, 0.15)); YEL = mat("MaracaYellow", (1.0, 0.8, 0.2))
out = []

# Tukan, sitzt aufrecht und blaest seitlich in die Floete
t = [ico(0.28, (0, 0, 0.45), BLACK, 1, (0.85, 0.95, 1.2)), ico(0.2, (0, 0.18, 0.45), WHITE, 1, (0.85, 0.6, 0.9)),
     ico(0.2, (0, 0.06, 0.82), BLACK, 1),
     box((0.14, 0.5, 0.16), (0, 0.42, 0.82), BEAK, 0.05, taper=(0.6, 1.0)), box((0.12, 0.12, 0.13), (0, 0.66, 0.8), BEAKT, 0.04),
     box((0.18, 0.06, 0.06), (0, 0.2, 0.89), EYE),
     box((0.26, 0.12, 0.42), (0, -0.26, 0.2), BLACK, 0.02, rot=(-0.35, 0, 0))]
for s in (-1, 1):
    t += [ico(0.06, (0.13 * s, 0.14, 0.9), BLUE, 1), ico(0.03, (0.16 * s, 0.16, 0.91), EYE, 1),
          box((0.05, 0.14, 0.05), (0.09 * s, 0.08, 0.04), BEAK, 0.01)]
out.append(join(t, "BTukan"))
for s, nm in ((-1, "BTukanFluegelL"), (1, "BTukanFluegelR")):
    # Update 149: Flügel in Spielhaltung, die Spitzen halten die Flöte (dreht bandspiel.gd um die Schulter, dreht sich die Flöte mit)
    p = [(0.2 * s, 0, 0.62), (0.31 * s, 0.12, 0.5), (0.36, 0.3, 0.66)] if s > 0 else [(-0.2, 0, 0.62), (-0.29, 0.2, 0.52), (-0.04, 0.3, 0.655)]
    o = [glied(p, [0.085, 0.1, 0.045], BLACK, 7), kugel(p[2], 0.05, WHITE, 1.2, 0.9, 0.8)]
    o += [glied([Vector(p[1]) + Vector((0.03 * s, -0.02, 0)), Vector(p[1]) + Vector((0.06 * s, -0.16 - 0.03 * i, 0.03 - 0.07 * i))], [0.05, 0.012], BLACK, 4) for i in range(3)]  # Schwungfedern
    out.append(join(o, nm, origin=(0.22 * s, 0, 0.62)))
# Bambusfloete (quer vor dem Schnabel, Ursprung = Mitte)
f = [cyl(0.035, 0.7, (0, 0, 0), BAMBOO, 8, rot=(0, 1.5708, 0))]
for x in (-0.3, -0.05, 0.22):
    f.append(cyl(0.039, 0.03, (x, 0, 0), BAMBOOD, 8, rot=(0, 1.5708, 0)))
for x in (-0.18, -0.1, -0.02, 0.06, 0.14):
    f.append(cyl(0.012, 0.02, (x, 0, 0.034), EYE, 6))
out.append(join(f, "Floete"))
# Kiste als Sitz
k = [box((0.7, 0.6, 0.5), (0, 0, 0.25), WOOD, 0.03)]
for z in (0.08, 0.42):
    k.append(box((0.72, 0.62, 0.06), (0, 0, z), WOODD, 0.01))
k.append(box((0.04, 0.62, 0.5), (0.0, 0.0, 0.25), WOODD))
out.append(join(k, "Kiste"))

# Frosch: dicker Koerper, riesige Augen, breites Maul, sitzt im Schneidersitz
fr = [ico(0.42, (0, 0, 0.42), FROG, 2, (1.1, 0.9, 0.85)), ico(0.32, (0, 0.16, 0.36), BELLY, 2, (1.0, 0.7, 0.8)),
      ico(0.36, (0, 0.04, 0.86), FROG, 2, (1.2, 0.95, 0.75)),
      box((0.5, 0.05, 0.05), (0, 0.36, 0.78), MOUTH, 0.02)]
for s in (-1, 1):
    fr += [ico(0.15, (0.22 * s, 0.08, 1.1), FROG, 1), ico(0.12, (0.24 * s, 0.14, 1.13), EYEW, 1), ico(0.06, (0.25 * s, 0.24, 1.14), EYE, 1),
           ico(0.18, (0.36 * s, 0.1, 0.12), FROGD, 1, (1.4, 1.0, 0.5)),
           box((0.08, 0.18, 0.04), (0.42 * s, 0.32, 0.03), FROGD, 0.02)]
for i in range(6):
    a = i / 6 * math.tau
    fr.append(ico(0.04, (math.cos(a) * 0.3, -0.25 + math.sin(a) * 0.08, 0.6 + i % 2 * 0.15), FROGD, 0))
out.append(join(fr, "Frosch"))
# Arme mit Rasseln (Ursprung = Schulter, schwingen im Takt)
for s, nm, col in ((-1, "FroschArmL", RED), (1, "FroschArmR", YEL)):
    a = [glied([(0.35 * s, 0.02, 0.63), (0.53 * s, 0.14, 0.5), (0.47 * s, 0.34, 0.6)], [0.09, 0.075, 0.06], FROG, 7),
         kugel((0.47 * s, 0.35, 0.61), 0.075, FROGD, 1.0, 1.0, 0.85),
         cyl(0.025, 0.24, (0.47 * s, 0.39, 0.7), WOODD, 6, rot=(-0.4, 0, 0)),
         ico(0.11, (0.47 * s, 0.445, 0.86), col, 1, (1.0, 1.0, 1.25)),
         box((0.2, 0.02, 0.02), (0.47 * s, 0.445, 0.88), DOTS)]
    out.append(join(a, nm, origin=(0.36 * s, 0, 0.62)))
# Pilz-Hocker fuer den Frosch
p = [cyl(0.22, 0.4, (0, 0, 0.2), STEM, 10, r2=0.18), cyl(0.55, 0.18, (0, 0, 0.47), SHROOM, 12, r2=0.38)]
for i in range(7):
    a = i / 7 * math.tau
    p.append(ico(0.06, (math.cos(a) * 0.4, math.sin(a) * 0.4, 0.55), DOTS, 0))
out.append(join(p, "Pilzhocker"))

# Sitzstange fuer die Saengerin + Kokos-Mikrofon an einem Bambus-Staender
st = [cyl(0.05, 1.4, (0, 0, 0.7), BAMBOO, 8), cyl(0.04, 0.7, (0, 0, 1.4), BAMBOO, 8, rot=(0, 1.5708, 0)),
      cyl(0.3, 0.08, (0, 0, 0.04), WOODD, 10)]
for z in (0.35, 0.9):
    st.append(cyl(0.055, 0.03, (0, 0, z), BAMBOOD, 8))
st.append(cyl(0.012, 0.5, (0.3, 0, 1.15), ROPE, 4))
out.append(join(st, "Stange"))
mi = [cyl(0.025, 1.25, (0, 0, 0.62), BAMBOO, 6), cyl(0.18, 0.05, (0, 0, 0.025), WOODD, 8),
      ico(0.11, (0, 0, 1.32), COCO, 1, (1.0, 1.0, 1.15)), cyl(0.09, 0.07, (0, 0.06, 1.33), MESH, 8, rot=(1.2, 0, 0))]
out.append(join(mi, "Mikro"))

export(os.path.join(M, "band2.glb"))
render_icon(os.path.join(I, "band.png"), [out[0], out[1], out[2], out[3], out[5], out[6], out[7]], 128, cam_dir=(1.2, 1.6, 0.8))
print("OK")
