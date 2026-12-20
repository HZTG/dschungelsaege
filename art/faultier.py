# Faultier "Fritz" (v15, detaillierter): sitzt auf einem Baumstamm am Lagerfeuer und spielt Gitarre.
# Blender: z oben, Gesicht +Y (Godot -Z). Teile: FritzKoerper (mit Stamm, Beinen, Gitarre, linkem Arm), FritzKopf (Hals), FritzArm (Schlagarm, Schulter).
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(11)
D = os.path.dirname(__file__)
FUR = mat("SlothFur", (0.56, 0.45, 0.33)); FURD = mat("SlothFurDark", (0.4, 0.31, 0.22)); FURL = mat("SlothFurLight", (0.7, 0.6, 0.45))
FACE = mat("SlothFace", (0.9, 0.82, 0.66)); EYE = mat("SlothEyeStripe", (0.24, 0.16, 0.1)); WHITE = mat("EyeWhite", (0.97, 0.97, 0.95))
BLACK = mat("Pupil", (0.06, 0.05, 0.05)); NOSE = mat("SlothNose", (0.18, 0.12, 0.1)); MOUTH = mat("Mouth", (0.45, 0.2, 0.18))
CLAW = mat("Claw", (0.93, 0.89, 0.76)); STRAW = mat("Straw", (0.92, 0.77, 0.4)); STRAWD = mat("StrawDark", (0.75, 0.6, 0.28)); RIB = mat("HatBand", (0.75, 0.18, 0.15))
GUIT = mat("GuitarBody", (0.88, 0.5, 0.18)); GUITD = mat("GuitarDark", (0.33, 0.19, 0.09)); HOLE = mat("SoundHole", (0.12, 0.07, 0.04)); STR = mat("String", (0.92, 0.92, 0.85), 0.8, 0.3)
SHIRT = mat("HawaiiShirt", (0.14, 0.58, 0.62)); FLOWER = mat("Flower", (0.98, 0.86, 0.35)); FLOWR = mat("FlowerRed", (0.95, 0.35, 0.3))
BARK = mat("LogBark", (0.42, 0.28, 0.16)); RING = mat("LogRing", (0.85, 0.68, 0.45))
parts = {}

def tufts(cx, cy, cz, rx, ry, rz, n, m):
    out = []
    for i in range(n):
        a = random.uniform(0, math.tau); b = random.uniform(-0.9, 0.9)
        x = cx + math.cos(a) * math.cos(b) * rx; y = cy + math.sin(a) * math.cos(b) * ry; z = cz + math.sin(b) * rz
        out.append(box((0.1, 0.1, 0.07), (x, y, z), m, rot=(random.random(), random.random(), a)))
    return out

# Sitzstamm quer
k = [cyl(0.26, 1.5, (0, 0.05, 0.26), BARK, 9, rot=(0, math.pi / 2, 0)), cyl(0.22, 0.02, (0.76, 0.05, 0.26), RING, 9, rot=(0, math.pi / 2, 0)),
     cyl(0.22, 0.02, (-0.76, 0.05, 0.26), RING, 9, rot=(0, math.pi / 2, 0))]
# Rumpf: birnenfoermig, offenes Hawaiihemd mit Blumen, Fellbauch, Fellbueschel
k += [box((0.68, 0.52, 0.62), (0, 0, 0.88), FUR, 0.14, taper=(0.8, 0.8)),
      box((0.36, 0.06, 0.48), (0, 0.26, 0.85), FURL, 0.06),
      box((0.72, 0.48, 0.46), (0, -0.03, 0.96), SHIRT, 0.08, taper=(0.86, 0.9)),
      box((0.28, 0.5, 0.48), (0, 0.0, 0.95), FUR, 0.06)]
for p in ((0.3, 0.12, 1.02), (-0.33, -0.08, 0.86), (0.26, -0.26, 0.82), (-0.22, -0.26, 1.08), (0.34, -0.12, 0.78), (-0.3, 0.1, 1.1)):
    k += [box((0.09, 0.09, 0.09), p, FLOWER if p[0] > 0 else FLOWR, 0.02), box((0.04, 0.04, 0.04), (p[0], p[1] + (0.05 if p[1] > 0 else -0.05), p[2]), FLOWER, 0.0)]
k += tufts(0, 0, 0.95, 0.36, 0.28, 0.32, 14, FURD)
# Beine haengen ueber den Stamm, lange Krallenfuesse
for s in (-1, 1):
    k += [box((0.2, 0.36, 0.2), (0.2 * s, 0.22, 0.5), FURD, 0.06), box((0.18, 0.18, 0.34), (0.22 * s, 0.4, 0.25), FURD, 0.05),
          box((0.2, 0.24, 0.1), (0.22 * s, 0.48, 0.07), FUR, 0.04)]
    for c in (-1, 0, 1):
        k.append(box((0.035, 0.16, 0.035), (0.22 * s + c * 0.055, 0.62, 0.05), CLAW, rot=(0.35, 0, 0), taper=(0.4, 0.4)))
# Gitarre schraeg vor dem Bauch, Hals nach links oben
g = [box((0.46, 0.12, 0.4), (0.12, 0.4, 0.78), GUIT, 0.1), box((0.36, 0.12, 0.32), (-0.18, 0.4, 0.84), GUIT, 0.09),
     box((0.5, 0.02, 0.44), (0.0, 0.335, 0.8), GUITD, 0.08),
     cyl(0.085, 0.02, (0.0, 0.47, 0.8), HOLE, 12, rot=(math.pi / 2, 0, 0)), cyl(0.1, 0.012, (0.0, 0.468, 0.8), GUITD, 12, rot=(math.pi / 2, 0, 0)),
     box((0.04, 0.03, 0.16), (0.2, 0.47, 0.77), GUITD)]
# Update 39 (Adrian: Gitarre buggt): Hals, Saiten und Kopf liegen jetzt auf einer Linie (vorher Kopf abgerissen, Saiten quer)
ang = 0.32
C = (0.05, 0.4, 0.8)
dv = (-math.cos(ang), 0.0, math.sin(ang))
def along(t, dy=0.0):
    return (C[0] + dv[0] * t, C[1] + dy, C[2] + dv[2] * t)
g += [box((0.75, 0.07, 0.08), along(0.68, 0.02), GUITD, 0.01, rot=(0, ang, 0)),          # Hals
      box((0.22, 0.08, 0.13), along(1.15, 0.02), GUITD, 0.02, rot=(0, ang, 0)),          # Kopf
      box((0.02, 0.075, 0.09), along(1.04, 0.025), CLAW, rot=(0, ang, 0))]                 # Sattel
for i in range(4):  # Buende
    g.append(box((0.012, 0.075, 0.085), along(0.45 + i * 0.13, 0.025), STR, rot=(0, ang, 0)))
for i in range(6):  # Saiten vom Steg bis zum Sattel
    off = (i - 2.5) * 0.012
    c = along(0.43, 0.065)
    g.append(box((1.24, 0.006, 0.006), (c[0] + dv[2] * off, c[1], c[2] - dv[0] * off), STR, rot=(0, ang, 0)))
for i in range(3):  # Stimmwirbel
    for sd in (-1, 1):
        c = along(1.09 + i * 0.05, 0.02)
        g.append(box((0.03, 0.03, 0.06), (c[0] + dv[2] * sd * 0.08, c[1], c[2] - dv[0] * sd * 0.08), CLAW, rot=(0, ang, 0)))
# linker Arm greift den Hals (lange Krallen)
g += [box((0.15, 0.15, 0.48), (-0.48, 0.18, 1.05), FUR, 0.05, rot=(0.3, 0, -1.05)), box((0.14, 0.14, 0.36), (-0.72, 0.33, 1.04), FUR, 0.05, rot=(1.2, 0, -0.3)),
      box((0.15, 0.13, 0.14), (-0.76, 0.45, 1.05), FURL, 0.05)]
for c in (-1, 0, 1):
    g.append(box((0.03, 0.03, 0.14), (-0.74 + c * 0.04, 0.5, 1.12), CLAW, rot=(-0.4, 0, 0), taper=(0.4, 0.4)))
parts["FritzKoerper"] = join(k + g, "FritzKoerper", origin=(0, 0, 0))
# Kopf: Fellkranz, helle Gesichtsmaske, schraege dunkle Augenstreifen, muede Lider, breites Grinsen, Strohhut
h = [box((0.56, 0.48, 0.46), (0, 0, 1.43), FUR, 0.14), box((0.46, 0.1, 0.36), (0, 0.21, 1.41), FACE, 0.1),
     box((0.3, 0.08, 0.14), (0, 0.27, 1.3), FACE, 0.05),
     box((0.12, 0.07, 0.08), (0, 0.3, 1.37), NOSE, 0.03),
     box((0.2, 0.03, 0.04), (0, 0.29, 1.27), MOUTH, 0.01), box((0.05, 0.03, 0.04), (0.11, 0.29, 1.29), MOUTH, rot=(0, -0.6, 0)),
     box((0.05, 0.03, 0.04), (-0.11, 0.29, 1.29), MOUTH, rot=(0, 0.6, 0))]
for s in (-1, 1):
    h += [box((0.2, 0.04, 0.09), (0.13 * s, 0.26, 1.46), EYE, 0.02, rot=(0, -0.38 * s, 0)),
          box((0.07, 0.03, 0.07), (0.11 * s, 0.28, 1.47), WHITE), box((0.04, 0.03, 0.04), (0.11 * s, 0.295, 1.465), BLACK),
          box((0.09, 0.035, 0.035), (0.11 * s, 0.29, 1.5), FURD),
          box((0.1, 0.12, 0.1), (0.3 * s, 0.0, 1.45), FURD, 0.03)]
h += tufts(0, -0.02, 1.43, 0.3, 0.26, 0.24, 12, FURL)
h += [cyl(0.48, 0.03, (0, 0, 1.7), STRAW, 14), cyl(0.27, 0.2, (0, 0, 1.8), STRAW, 12), cyl(0.275, 0.05, (0, 0, 1.73), RIB, 12),
      box((0.1, 0.06, 0.1), (0.22, 0.14, 1.76), FLOWR, 0.03), box((0.05, 0.05, 0.05), (0.22, 0.17, 1.77), FLOWER)]
for i in range(10):  # ausgefranster Hutrand
    a = i * math.tau / 10 + 0.15
    h.append(box((0.08, 0.03, 0.02), (math.cos(a) * 0.48, math.sin(a) * 0.48, 1.69), STRAWD, rot=(0, 0, a)))
parts["FritzKopf"] = join(h, "FritzKopf", origin=(0, 0, 1.2))
# Schlagarm rechts mit langen Krallen ueber dem Schallloch
a = [box((0.16, 0.16, 0.4), (0.42, 0.12, 1.04), FUR, 0.05, rot=(0.7, 0, 0.45)), box((0.15, 0.14, 0.15), (0.22, 0.44, 0.86), FURL, 0.05)]
for c in (-1, 0, 1):
    a.append(box((0.03, 0.18, 0.03), (0.2 + c * 0.045, 0.55, 0.8), CLAW, rot=(0.9, 0, 0), taper=(0.4, 0.4)))
parts["FritzArm"] = join(a, "FritzArm", origin=(0.38, 0, 1.18))
export(os.path.join(D, "..", "models", "faultier.glb"))
render_icon(os.path.join(D, "..", "icons", "faultier.png"), list(parts.values()), 128, cam_dir=(0.5, 1.6, 0.5))
print("OK")
