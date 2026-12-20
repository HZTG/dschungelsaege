# C7 Funktions-Check: Störenfriede (stoerer.glb), Totems (totems.glb), Glück & Spiel (spiel.glb).
# Blender: z oben, Vorderseite +Y (Godot -Z). Ursprung jedes Teils = Gelenk bzw. Boden-Mitte.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
WL = mat("WoodLight", (0.74, 0.52, 0.31)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23))
BARK = mat("Bark", (0.36, 0.24, 0.14)); STONE = mat("Stein", (0.55, 0.55, 0.52)); STONED = mat("SteinDunkel", (0.4, 0.4, 0.38))
GOLD = mat("Messing", (0.95, 0.75, 0.25), 0.8, 0.35); WHITE = mat("EyeWhite", (0.97, 0.97, 0.95)); BLACK = mat("Pupil", (0.06, 0.06, 0.07))
RED = mat("Rot", (0.82, 0.2, 0.16)); GREEN = mat("Gruen", (0.3, 0.62, 0.25)); YEL = mat("Gelb", (0.98, 0.8, 0.2)); BLUE = mat("Blau", (0.25, 0.45, 0.85))
VIO = mat("Lila", (0.6, 0.3, 0.75)); ORA = mat("Orange", (0.98, 0.55, 0.15)); FELT = mat("Filz", (0.18, 0.45, 0.25)); EARTH = mat("Erde", (0.38, 0.27, 0.17))
GLOW = mat("Glut", (1.0, 0.9, 0.5), emit=(1.0, 0.8, 0.3))
stoerer, totems, spiel = [], [], []

# ================================================================ Störenfriede
TBLK = mat("TukanSchwarz", (0.1, 0.1, 0.12)); TWHT = mat("TukanBrust", (0.98, 0.92, 0.6)); TBEAK = mat("TukanSchnabel", (1.0, 0.6, 0.12))
TBEAK2 = mat("TukanSpitze", (0.85, 0.2, 0.15)); TEYE = mat("TukanAuge", (0.35, 0.75, 0.95)); TFOOT = mat("TukanFuss", (0.4, 0.5, 0.7))
r = [box((0.24, 0.42, 0.26), (0, 0, 0.32), TBLK, 0.04, taper=(0.85, 0.9)),
     box((0.2, 0.06, 0.18), (0, 0.19, 0.36), TWHT, 0.02),
     box((0.22, 0.22, 0.2), (0, 0.17, 0.52), TBLK, 0.04),
     box((0.16, 0.05, 0.14), (0, 0.27, 0.5), TWHT, 0.02),
     box((0.12, 0.34, 0.14), (0, 0.44, 0.5), TBEAK, 0.03, taper=(0.6, 0.5)),
     box((0.07, 0.1, 0.08), (0, 0.62, 0.47), TBEAK2, 0.02),
     box((0.13, 0.03, 0.02), (0, 0.44, 0.44), BLACK),
     box((0.16, 0.26, 0.05), (0, -0.3, 0.3), TBLK, 0.02, rot=(-0.3, 0, 0))]
for s in (-1, 1):
    r += [box((0.03, 0.06, 0.06), (s * 0.11, 0.2, 0.55), TEYE), box((0.02, 0.03, 0.03), (s * 0.125, 0.21, 0.56), BLACK),
          box((0.04, 0.04, 0.14), (s * 0.06, 0.02, 0.12), TFOOT), box((0.05, 0.1, 0.03), (s * 0.06, 0.05, 0.04), TFOOT)]
stoerer.append(join(r, "Tukan"))
for s, nm in ((1, "TukanFluegelL"), (-1, "TukanFluegelR")):
    w = [box((0.32, 0.26, 0.04), (s * 0.27, -0.02, 0.42), TBLK, 0.01, taper=(1, 0.7)),
         box((0.12, 0.2, 0.045), (s * 0.4, -0.04, 0.42), mat("TukanFeder", (0.2, 0.2, 0.24)), 0.01)]
    stoerer.append(join(w, nm, origin=(s * 0.11, 0, 0.42)))

FB = mat("FerkelBraun", (0.5, 0.34, 0.2)); FS = mat("FerkelStreifen", (0.85, 0.72, 0.5)); FN = mat("FerkelRuessel", (0.85, 0.55, 0.5)); FH = mat("Huf", (0.2, 0.15, 0.12))
r = [box((0.36, 0.6, 0.32), (0, 0, 0.4), FB, 0.06, taper=(0.9, 0.92))]
for x in (-0.19, 0.19):
    for z in (0.34, 0.46):
        r.append(box((0.02, 0.5, 0.04), (x, 0, z), FS))
r.append(box((0.04, 0.5, 0.02), (0.07, 0, 0.565), FS)); r.append(box((0.04, 0.5, 0.02), (-0.07, 0, 0.565), FS))
stoerer.append(join(r, "Ferkel", origin=(0, 0, 0)))
r = [box((0.3, 0.26, 0.28), (0, 0.42, 0.44), FB, 0.05, taper=(0.9, 0.9)),
     cyl(0.08, 0.1, (0, 0.58, 0.4), FN, 8, rot=(math.pi / 2, 0, 0)),
     box((0.03, 0.01, 0.03), (0.03, 0.635, 0.4), BLACK), box((0.03, 0.01, 0.03), (-0.03, 0.635, 0.4), BLACK),
     box((0.05, 0.03, 0.03), (0.07, 0.55, 0.5), BLACK), box((0.05, 0.03, 0.03), (-0.07, 0.55, 0.5), BLACK)]
for s in (-1, 1):
    r.append(prism([(0.0, 0.0), (0.12, 0.0), (0.04, 0.12)], 0.03, (s * 0.12, 0.38, 0.55), FB, plane='XZ'))
    r.append(box((0.02, 0.2, 0.03), (s * 0.155, 0.42, 0.44), FS))
stoerer.append(join(r, "FerkelKopf", origin=(0, 0.3, 0.42)))
stoerer.append(join([box((0.09, 0.09, 0.2), (0, 0, 0.14), FB, 0.02), box((0.1, 0.1, 0.05), (0, 0.01, 0.025), FH, 0.01)], "FerkelBein", origin=(0, 0, 0.25)))
stoerer.append(join([box((0.03, 0.03, 0.08), (0, -0.33, 0.5), FN, rot=(0.6, 0, 0)), box((0.03, 0.06, 0.03), (0, -0.37, 0.55), FN),
                     box((0.03, 0.03, 0.06), (0, -0.4, 0.52), FN)], "FerkelSchwanz", origin=(0, -0.3, 0.48)))
r = [cyl(0.15, 0.08, (0, 0, 0.04), GOLD, 8)]
for k in range(5):
    a = k * math.tau / 5
    r.append(prism([(0, 0), (0.08, 0), (0.04, 0.12)], 0.025, (math.cos(a) * 0.13 - 0.04, math.sin(a) * 0.13, 0.08), GOLD, plane='XZ'))
r.append(box((0.05, 0.05, 0.05), (0, 0.15, 0.05), RED, 0.01))
stoerer.append(join(r, "BandenKrone"))
stoerer.append(join([box((0.14, 0.07, 0.02), (0, 0, 0), WL, rot=(0.3, 0.2, 0))], "Span"))

# ================================================================ Totems
r = [cyl(1.5, 0.04, (0, 0, 0.02), EARTH, 10)]
for k in range(9):
    a = k * math.tau / 9
    r.append(box((0.42, 0.34, 0.26), (math.cos(a) * 1.75, math.sin(a) * 1.75, 0.12), STONE if k % 2 else STONED, 0.05, rot=(0, 0, a)))
totems.append(join(r, "TotemPlatz"))
r = [cyl(0.36, 1.2, (0, 0, 0.6), BARK, 8), cyl(0.32, 0.03, (0, 0, 1.215), WL, 8),
     box((0.05, 0.4, 0.05), (0.1, 0.1, 1.35), WD, rot=(0.5, 0, 0)), box((0.04, 0.2, 0.14), (0.1, 0.25, 1.5), mat("Eisen", (0.5, 0.5, 0.55), 0.7, 0.4), rot=(0.5, 0, 0))]
totems.append(join(r, "SchnitzStamm"))
r = [box((0.9, 0.9, 0.18), (0, 0, 0.09), STONED, 0.04), cyl(0.36, 0.34, (0, 0, 0.35), WD, 8)]
totems.append(join(r, "TotemSockel"))


def kopf(farbe, extra):
    r = [box((0.72, 0.62, 0.96), (0, 0, 0.48), WM, 0.05),
         box((0.74, 0.5, 0.12), (0, 0, 0.9), farbe, 0.02), box((0.74, 0.5, 0.08), (0, 0, 0.06), farbe, 0.02),
         box((0.5, 0.06, 0.08), (0, 0.32, 0.72), WD, 0.01),            # Stirnwulst
         box((0.12, 0.14, 0.18), (0, 0.36, 0.5), WL, 0.02, taper=(1.2, 1)),  # Nase
         box((0.18, 0.04, 0.12), (0.17, 0.315, 0.6), BLACK), box((0.18, 0.04, 0.12), (-0.17, 0.315, 0.6), BLACK)]  # Augenhöhlen
    return r + extra


r = kopf(GREEN, [box((0.34, 0.05, 0.06), (0, 0.32, 0.3), BLACK), box((0.06, 0.05, 0.08), (0.17, 0.32, 0.34), BLACK), box((0.06, 0.05, 0.08), (-0.17, 0.32, 0.34), BLACK)])
for s in (-1, 1):
    r.append(prism([(0, 0), (0.42, 0.18), (0.3, 0.42), (0.05, 0.3)], 0.06, (s * 0.36, 0, 0.42), GREEN, plane='XZ') if s > 0 else
             prism([(0, 0), (-0.42, 0.18), (-0.3, 0.42), (-0.05, 0.3)], 0.06, (s * 0.36, 0, 0.42), GREEN, plane='XZ'))
totems.append(join(r, "KopfWachstum"))
r = kopf(YEL, [box((0.36, 0.05, 0.08), (0, 0.32, 0.28), BLACK), box((0.3, 0.05, 0.05), (0, 0.325, 0.22), WHITE),
              cyl(0.11, 0.04, (0, 0.32, 0.84), GOLD, 10, rot=(math.pi / 2, 0, 0))])
for s in (-1, 1):
    r.append(cyl(0.12, 0.06, (s * 0.4, 0, 0.55), GOLD, 8, rot=(0, math.pi / 2, 0)))
totems.append(join(r, "KopfGlueck"))
r = kopf(RED, [box((0.38, 0.05, 0.22), (0, 0.32, 0.27), BLACK)])
for x in (-0.12, -0.04, 0.04, 0.12):
    r.append(box((0.06, 0.05, 0.07), (x, 0.335, 0.35), WHITE))
for s in (-1, 1):
    r.append(box((0.2, 0.05, 0.05), (s * 0.17, 0.33, 0.73), WD, rot=(0, s * 0.4, 0)))
    r.append(prism([(0, 0), (s * 0.26, 0.1), (0, 0.3)], 0.08, (s * 0.36, 0, 0.45), RED, plane='XZ'))
totems.append(join(r, "KopfAbwehr"))
totems.append(join([box((0.14, 0.03, 0.08), (0.17, 0.0, 0.0), GLOW), box((0.14, 0.03, 0.08), (-0.17, 0.0, 0.0), GLOW)], "TotemAugen"))
r = [box((0.5, 0.5, 0.3), (0, 0, 0.15), WM, 0.04), prism([(0, 0.25), (0, -0.25), (0.25, 0.0)], 0.14, (0, 0.25, 0.2), ORA, plane='YZ')]
for s in (-1, 1):
    r.append(prism([(0, 0), (s * 0.9, 0.35), (s * 0.85, 0.7), (s * 0.2, 0.35)], 0.08, (s * 0.2, 0, 0.05), BLUE, plane='XZ'))
    r.append(prism([(0, 0), (s * 0.6, 0.25), (s * 0.55, 0.45)], 0.09, (s * 0.2, 0, 0.05), YEL, plane='XZ'))
totems.append(join(r, "TotemFluegel"))
r = [cyl(0.16, 0.5, (0, 0, 0.25), BARK, 7), cyl(0.36, 0.16, (0, 0, 0.56), STONE, 8, r2=0.26), cyl(0.28, 0.02, (0, 0, 0.645), STONED, 8)]
totems.append(join(r, "Opferschale"))

# ================================================================ Glück & Spiel
# Glücksrad: Gestell (ohne Zeiger), Scheibe mit 8 Feldern (Feld k Mitte bei Winkel k*45 Grad ab oben, im Uhrzeigersinn von vorn), Zeiger-Klappe
r = [box((2.2, 1.4, 0.3), (0, 0.4, 0.15), WD, 0.04)]
for x in (-0.95, 0.95):
    r.append(box((0.22, 0.22, 3.7), (x, 0.55, 1.95), WM, 0.03, taper=(0.8, 0.8)))
r.append(box((2.1, 0.2, 0.2), (0, 0.55, 3.6), WD, 0.03))
r.append(box((0.3, 0.5, 0.2), (0, 0.3, 3.6), WD, 0.02))  # Achslager
r.append(box((0.5, 0.18, 0.5), (0, 0.55, 5.15), WD, 0.03))  # Zeiger-Halter
r.append(box((0.08, 0.2, 0.3), (0, 0.55, 4.9), WM, 0.01))
spiel.append(join(r, "RadGestell"))
FARBE = [RED, YEL, GREEN, BLUE, VIO, ORA, mat("Tuerkis", (0.2, 0.75, 0.7)), mat("Pink", (0.95, 0.45, 0.65))]
r = []
R = 1.3
for k in range(8):
    a0 = math.radians(k * 45 - 22.5); a1 = math.radians(k * 45 + 22.5)
    pts = [(0, 0)]
    for j in range(4):
        a = a0 + (a1 - a0) * j / 3
        pts.append((math.sin(a) * R, math.cos(a) * R))
    r.append(prism(pts, 0.12, (0, 0, 0), FARBE[k], plane='XZ'))
for k in range(16):
    a = math.radians(k * 22.5 + 11.25)
    r.append(cyl(0.035, 0.22, (math.sin(a) * 1.22, 0.1, math.cos(a) * 1.22), GOLD, 6, rot=(math.pi / 2, 0, 0)))
r.append(cyl(1.36, 0.1, (0, 0.0, 0), WD, 16, rot=(math.pi / 2, 0, 0)))
r.append(cyl(0.2, 0.2, (0, 0.06, 0), GOLD, 8, rot=(math.pi / 2, 0, 0)))
spiel.append(join(r, "RadScheibe"))
spiel.append(join([box((0.06, 0.06, 0.12), (0, 0, -0.06), WD), prism([(-0.1, 0), (0.1, 0), (0, -0.42)], 0.05, (0, 0, -0.08), RED, plane='XZ')], "RadZeiger"))
# Würfeltisch: Baumscheibe auf Stumpf, Filz-Mitte, Hocker, Würfel, Becher
r = [cyl(0.32, 0.8, (0, 0, 0.4), BARK, 8), cyl(0.85, 0.12, (0, 0, 0.86), WL, 12), cyl(0.87, 0.06, (0, 0, 0.83), BARK, 12),
     cyl(0.62, 0.02, (0, 0, 0.93), FELT, 12)]
for k in range(12):
    a = k * math.tau / 12
    r.append(box((0.08, 0.04, 0.06), (math.cos(a) * 0.74, math.sin(a) * 0.74, 0.95), WD, rot=(0, 0, a)))
spiel.append(join(r, "WuerfelTisch"))
spiel.append(join([cyl(0.26, 0.46, (0, 0, 0.23), BARK, 8), cyl(0.24, 0.02, (0, 0, 0.465), WL, 8)], "Hocker"))
DIE = mat("Wuerfel", (0.95, 0.88, 0.72)); PIP = mat("Auge", (0.15, 0.1, 0.08))
s = 0.16; h = s / 2 + 0.004
r = [box((s, s, s), (0, 0, 0), DIE, 0.02)]
P = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, 1), (-1, 1), (1, -1)],
     5: [(-1, -1), (1, 1), (-1, 1), (1, -1), (0, 0)], 6: [(-1, -1), (-1, 0), (-1, 1), (1, -1), (1, 0), (1, 1)]}
q = 0.042
for v, (ax, sg) in {1: ('z', 1), 6: ('z', -1), 2: ('y', 1), 5: ('y', -1), 3: ('x', 1), 4: ('x', -1)}.items():
    for (u, w) in P[v]:
        if ax == 'z': loc, sz = (u * q, w * q, sg * h), (0.03, 0.03, 0.012)
        elif ax == 'y': loc, sz = (u * q, sg * h, w * q), (0.03, 0.012, 0.03)
        else: loc, sz = (sg * h, u * q, w * q), (0.012, 0.03, 0.03)
        r.append(box(sz, loc, PIP))
spiel.append(join(r, "Wuerfel"))
spiel.append(join([cyl(0.13, 0.26, (0, 0, 0.13), mat("Leder", (0.45, 0.22, 0.12)), 10, r2=0.11), cyl(0.135, 0.03, (0, 0, 0.255), GOLD, 10)], "Becher"))
# Auktion: Bieterbank, Bieterschild (Ursprung am Griff), Hammer (Ursprung am Griff-Ende)
r = [box((2.6, 0.45, 0.08), (0, 0, 0.5), WL, 0.02), box((2.6, 0.08, 0.4), (0, -0.2, 0.75), WM, 0.02)]
for x in (-1.1, 1.1):
    r.append(box((0.1, 0.4, 0.46), (x, 0, 0.23), WD, 0.01))
    r.append(box((0.08, 0.08, 0.5), (x, -0.2, 0.55), WD, 0.01))
spiel.append(join(r, "Bieterbank"))
spiel.append(join([box((0.04, 0.04, 0.4), (0, 0, 0.2), WD), box((0.34, 0.03, 0.28), (0, 0, 0.52), WHITE, 0.01), box((0.36, 0.025, 0.3), (0, -0.003, 0.52), RED, 0.01)], "Bieterschild"))
spiel.append(join([box((0.05, 0.05, 0.45), (0, 0, 0.22), WD, 0.01), cyl(0.08, 0.26, (0, 0, 0.47), WM, 8, rot=(0, math.pi / 2, 0)),
                   cyl(0.085, 0.03, (0.1, 0, 0.47), GOLD, 8, rot=(0, math.pi / 2, 0)), cyl(0.085, 0.03, (-0.1, 0, 0.47), GOLD, 8, rot=(0, math.pi / 2, 0))], "Hammer"))
spiel.append(join([box((0.3, 0.3, 0.08), (0, 0, 0.04), WD, 0.02)], "HammerBlock"))

export(os.path.join(M, "stoerer.glb"), stoerer)
export(os.path.join(M, "totems.glb"), totems)
export(os.path.join(M, "spiel.glb"), spiel)
print("OK c7")
