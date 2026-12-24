# Update 170 Tierhof: Reittiere (Kapi rund, Strauß, Schildkröte), Tiere aus dem Ei (Pinguin, Schnabeltier, Riesen-Küken),
# Ei in drei Stufen, Nest, Tragetuch, Weide. Blender: z oben, Vorderseite +Y (= Godot -Z). Beweglicher Teil = Ursprung im Gelenk.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from figur_kit import *
from wild_kit import dreh, rohr, kreis, blatt
from mathutils import Vector
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
pi, sin, cos = math.pi, math.sin, math.cos
AUGW = pm("EyeWhite"); PUP = pm("Pupil"); GOLD = pm("Gold"); GLANZ = mat("PupilGlanz", (1, 1, 1))
WL = mat("WoodLight", (0.76, 0.54, 0.32)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23)); RI = mat("Bark", (0.45, 0.3, 0.18)); ST = mat("Stirnholz", (0.86, 0.68, 0.43))
STROH = mat("Stroh", (0.9, 0.76, 0.4)); STROH2 = mat("StrohDunkel", (0.76, 0.6, 0.28)); LEDER = mat("Leder", (0.42, 0.25, 0.14)); ROT = mat("StoffRot", (0.8, 0.24, 0.17)); BLAU = mat("StoffBlau", (0.2, 0.42, 0.68)); GELB = mat("StoffGelb", (0.95, 0.76, 0.26)); GRUEN = mat("StoffGruen", (0.3, 0.56, 0.32))
LAUB = mat("LeafGruen", (0.36, 0.62, 0.25)); STEIN = mat("Stone", (0.62, 0.62, 0.58)); WANGE = mat("WangenRosa", (0.95, 0.55, 0.5))
parts = []
def P(o, n): parts.append(join(o, n))


def auge(s, x, y, z, r=0.05, lid=None, aus=0.6, breit=0.75):
    """Kulleraug: weiß, große Pupille, Glanzpunkt (und schläfriges Lid)"""
    o = [kugel((s * x, y, z), r, AUGW, 0.7, 0.85, 1.1), kugel((s * (x + r * aus * 0.45), y + r * 0.42, z), r * 0.72, PUP, 0.6, 0.8, 1.1), kugel((s * (x + r * aus * 0.72), y + r * 0.95, z + r * 0.36), r * 0.22, GLANZ)]
    if lid: o.append(kugel((s * x, y - r * 0.05, z + r * 0.62), r * 1.12, lid, 0.8, 1.0, 0.5))
    return o


def sattel(z, br, la, m, rand=GOLD, y=0.0):
    """gebogener Sattel mit Decke darunter, Wulst vorn und hinten"""
    o = [knolle((0, y, z - 0.07), br * 1.28, la * 1.12, 0.13, rand, 12, 5), knolle((0, y, z - 0.04), br * 1.18, la * 1.04, 0.13, m, 12, 5), knolle((0, y, z), br * 0.72, la * 0.82, 0.12, LEDER, 12, 5)]
    o += [rohr([(-br * 0.62, y + la * 0.7, z + 0.02), (-br * 0.32, y + la * 0.76, z + 0.11), (0, y + la * 0.78, z + 0.14), (br * 0.32, y + la * 0.76, z + 0.11), (br * 0.62, y + la * 0.7, z + 0.02)], [0.04, 0.06, 0.07, 0.06, 0.04], LEDER, 8), rohr([(-br * 0.64, y - la * 0.7, z + 0.02), (-br * 0.34, y - la * 0.78, z + 0.13), (0, y - la * 0.8, z + 0.17), (br * 0.34, y - la * 0.78, z + 0.13), (br * 0.64, y - la * 0.7, z + 0.02)], [0.04, 0.065, 0.075, 0.065, 0.04], LEDER, 8)]
    return o


# ---------------------------------------------------------------- Kapi (Wasserschwein), rund und gemütlich
F = mat("FellKapi", (0.64, 0.42, 0.24)); FD = mat("FellKapiDunkel", (0.47, 0.3, 0.17)); FH = mat("FellKapiHell", (0.8, 0.6, 0.38)); NA = mat("NaseDunkel", (0.22, 0.14, 0.11))
k = [knolle((0, -0.05, 0.82), 0.5, 0.82, 0.45, F, 14, 7), knolle((0, -0.5, 0.8), 0.46, 0.45, 0.42, F, 12, 6), knolle((0, 0.02, 0.6), 0.4, 0.68, 0.26, FH, 12, 5), kugel((0, -0.93, 0.92), 0.07, FD)]
k += sattel(1.24, 0.34, 0.36, ROT, y=-0.05)
for s in (-1, 1):
    k += [rohr([(s * 0.42, -0.02, 1.14), (s * 0.53, -0.02, 0.92), (s * 0.54, 0.0, 0.72)], 0.022, LEDER, 6), kreis(0.07, 0.016, (s * 0.545, 0.0, 0.65), GOLD, 10, 5, rot=(0, 0, pi / 2)),
          knolle((s * 0.5, -0.5, 0.92), 0.11, 0.22, 0.2, LEDER, 9, 5), keil((0.05, 0.3, 0.13), (s * 0.59, -0.5, 1.0), WM, (1, 0.8)), kugel((s * 0.62, -0.5, 0.94), 0.03, GOLD),
          rohr([(s * 0.5, -0.78, 1.1), (s * 0.5, -0.22, 1.1)], 0.06, RI, 7)]
P(k, "KapiK")
k = [knolle((0, 0.16, 0.1), 0.33, 0.4, 0.3, F, 12, 6), knolle((0, 0.4, 0.05), 0.29, 0.36, 0.26, F, 14, 6), knolle((0, 0.5, -0.07), 0.25, 0.25, 0.15, FH, 12, 5), knolle((0, 0.73, 0.13), 0.13, 0.05, 0.07, NA, 10, 5)]
k += [rohr([(-0.12, 0.71, -0.06), (0, 0.77, -0.03), (0.12, 0.71, -0.06)], 0.013, NA, 5)]
for s in (-1, 1):
    k += auge(s, 0.27, 0.3, 0.25, 0.07, F) + [kugel((s * 0.225, 0.04, 0.38), 0.095, F, 0.8, 0.55, 1.0), kugel((s * 0.235, 0.075, 0.385), 0.06, WANGE, 0.7, 0.4, 1.0), kugel((s * 0.275, 0.46, 0.03), 0.05, WANGE, 0.5, 1, 0.7), kugel((s * 0.05, 0.775, 0.14), 0.02, PUP)]
k += [knolle((0, 0.1, 0.39), 0.13, 0.12, 0.05, FD, 8, 4)]
P(k, "KapiKKopf")
P([rohr([(0, 0, 0.06), (0, 0.0, -0.2), (0, 0.02, -0.4)], [0.17, 0.13, 0.11], FD, 9), knolle((0, 0.06, -0.41), 0.13, 0.17, 0.07, NA, 9, 4)] + [kugel((0.07 * i, 0.21, -0.43), 0.035, NA) for i in (-1, 0, 1)], "KapiKBein")

# ---------------------------------------------------------------- Strauß Struppi
FE = mat("FederDunkel", (0.27, 0.24, 0.3)); FW = mat("FederWeiss", (0.97, 0.95, 0.9)); HR = mat("HautRosa", (0.93, 0.66, 0.56)); HR2 = mat("HautRosaDunkel", (0.8, 0.5, 0.42)); SCHN = mat("SchnabelOrange", (0.96, 0.6, 0.2))
k = [knolle((0, 0, 1.18), 0.42, 0.56, 0.38, FE, 14, 7, 0.62)]
for i in range(22):  # Federschuppen an den Seiten
    a = i * 2.4; yy = -0.5 + (i / 21) * 0.85; s = -1 if i % 2 else 1; hh = 0.98 + 0.1 * (i % 4)
    rx = 0.43 * math.sqrt(max(0.05, 1 - (yy / 0.62) ** 2 - ((hh - 1.18) / 0.4) ** 2))
    k.append(knolle((s * rx, yy, hh), 0.05, 0.15, 0.09, FE if i % 3 else mat("FederMittel", (0.4, 0.36, 0.44)), 7, 4))
for i in range(9):  # Puschel-Schwanz
    a = (i - 4) / 4 * 1.1
    k.append(blatt((sin(a) * 0.1, -0.55, 1.3), (sin(a) * 0.9, -0.55, 0.85 - abs(a) * 0.35), 0.55 - 0.05 * abs(i - 4), 0.2, FW, 1.1, 4, 0.3))
k += [knolle((0, -0.58, 1.27), 0.2, 0.16, 0.18, FW, 9, 5), knolle((0, 0.46, 1.3), 0.2, 0.18, 0.2, FW, 10, 5)] + sattel(1.56, 0.29, 0.32, BLAU, y=-0.06)
for s in (-1, 1): k += [rohr([(s * 0.36, -0.03, 1.46), (s * 0.46, -0.03, 1.2), (s * 0.47, 0.0, 1.03)], 0.02, LEDER, 6), kreis(0.065, 0.015, (s * 0.475, 0.0, 0.96), GOLD, 10, 5, rot=(0, 0, pi / 2))]
P(k, "StraussK")
k = [rohr([(0, -0.02, -0.02), (0, 0.12, 0.2), (0, 0.1, 0.5), (0, 0.06, 0.78), (0, 0.1, 0.98)], [0.13, 0.09, 0.075, 0.075, 0.1], HR, 10), knolle((0, 0.02, 0.05), 0.17, 0.17, 0.12, FW, 10, 5), knolle((0, 0.16, 1.08), 0.165, 0.2, 0.155, HR, 12, 6),
     knolle((0, 0.37, 1.04), 0.13, 0.19, 0.055, SCHN, 10, 4), knolle((0, 0.35, 0.985), 0.11, 0.16, 0.04, HR2, 10, 4), loft_z([(0.3, 0.11, 0.11, 0.11, 0.11), (0.4, 0.105, 0.105, 0.105, 0.105)], ROT, 10), keil((0.12, 0.03, 0.16), (0.07, 0.21, 0.3), ROT, (0.4, 1), rot=(0.1, 0, 0.2))]
for s in (-1, 1):
    k += auge(s, 0.125, 0.24, 1.15, 0.085) + [rohr([(s * 0.13, 0.27, 1.23), (s * 0.19, 0.29, 1.29)], 0.012, PUP, 4), rohr([(s * 0.15, 0.23, 1.23), (s * 0.23, 0.22, 1.27)], 0.012, PUP, 4), kugel((s * 0.05, 0.51, 1.085), 0.014, PUP)]
for i in range(7):  # zerzauste Haare
    a = i * 0.9; k.append(rohr([(sin(a) * 0.04, 0.1 + cos(a) * 0.05, 1.2), (sin(a) * 0.1, 0.08 + cos(a) * 0.08, 1.34), (sin(a) * 0.18, 0.03 + cos(a) * 0.12, 1.4 + 0.03 * (i % 3))], [0.016, 0.012, 0.004], FE, 5))
P(k, "StraussKopf")
for s, n in ((-1, "L"), (1, "R")):
    k = [knolle((0.03 * s, -0.1, -0.1), 0.08, 0.32, 0.18, FE, 10, 5)] + [blatt((0.05 * s, -0.12 - 0.09 * i, -0.12), (0.25 * s, -0.75, -0.35 - 0.12 * i), 0.4, 0.15, FW, 0.8, 3, 0.3) for i in range(4)]
    P(k, "StraussFluegel" + n)
P([knolle((0, 0.0, -0.05), 0.16, 0.19, 0.2, FE, 9, 5), rohr([(0, 0, -0.12), (0, 0.07, -0.42), (0, -0.05, -0.72), (0, -0.01, -0.96)], [0.09, 0.055, 0.06, 0.05], HR, 8), knolle((0, 0.06, -0.42), 0.07, 0.07, 0.07, HR2, 8, 4), knolle((0.05, 0.12, -0.985), 0.055, 0.2, 0.045, HR2, 8, 4), knolle((-0.06, 0.08, -0.99), 0.04, 0.13, 0.04, HR2, 8, 4), kugel((0.05, 0.32, -0.985), 0.035, NA)], "StraussBein")

# ---------------------------------------------------------------- Schildkröte Trödel
SK = mat("HautGruen", (0.56, 0.7, 0.36)); SK2 = mat("HautGruenHell", (0.76, 0.84, 0.52)); PZ = mat("PanzerBraun", (0.52, 0.33, 0.18)); PZ2 = mat("PanzerHell", (0.8, 0.58, 0.28)); PZ3 = mat("PanzerRand", (0.4, 0.25, 0.15))
def pan(a, u): r = 0.74 * cos(u); return Vector((r * cos(a) * 0.98, r * sin(a) * 1.16, 0.4 + 0.6 * sin(u)))
k = [dreh([(0.0, 0.24), (0.62, 0.28), (0.76, 0.38), (0.8, 0.44)], SK2, 16), dreh([(0.8, 0.4), (0.84, 0.45), (0.76, 0.51)], PZ3, 16), dreh([(0.74, 0.44), (0.735, 0.55), (0.62, 0.74), (0.4, 0.91), (0.0, 1.0)], PZ, 16)]
for o in k: o.data.transform(Matrix.Diagonal((0.98, 1.16, 1, 1)))
for ring, n, r in ((0.36, 9, 0.17), (0.86, 6, 0.17)):
    for i in range(n):
        a = i / n * 2 * pi + (0.2 if n == 9 else 0.5); c = pan(a, ring); nrm = Vector((cos(a) * cos(ring), sin(a) * cos(ring), sin(ring) * 1.1)).normalized()
        o = cyl(r, 0.07, (0, 0, 0), PZ2, 6, r2=r * 0.72); o.data.transform(Matrix.Translation(c) @ nrm.to_track_quat('Z', 'Y').to_matrix().to_4x4()); k.append(o)
k += sattel(1.04, 0.3, 0.32, GELB, ROT) + [rohr([(0, -0.82, 0.4), (0, -1.02, 0.36), (0, -1.12, 0.41)], [0.09, 0.05, 0.02], SK, 7)]
for s in (-1, 1): k += [knolle((s * 0.76, -0.3, 0.72), 0.12, 0.24, 0.2, ROT, 9, 5), keil((0.05, 0.3, 0.12), (s * 0.86, -0.3, 0.8), GELB, (1, 0.8)), kugel((s * 0.89, -0.3, 0.75), 0.03, GOLD)]
P(k, "TroedelK")
k = [rohr([(0, -0.1, -0.02), (0, 0.16, 0.05), (0, 0.32, 0.2)], [0.17, 0.14, 0.15], SK, 10), knolle((0, 0.45, 0.32), 0.235, 0.27, 0.215, SK, 12, 7), knolle((0, 0.56, 0.22), 0.19, 0.18, 0.11, SK2, 10, 5), rohr([(-0.13, 0.67, 0.25), (0, 0.735, 0.215), (0.13, 0.67, 0.25)], 0.013, PUP, 5)]
for s in (-1, 1): k += auge(s, 0.16, 0.57, 0.41, 0.08, SK) + [kugel((s * 0.19, 0.6, 0.25), 0.042, WANGE, 0.6, 1, 0.7), kugel((s * 0.035, 0.73, 0.31), 0.014, PUP)]
k += [kreis(0.093, 0.014, (0.178, 0.66, 0.41), GOLD, 12, 5, rot=(0, 0, -0.35)), kreis(0.093, 0.014, (-0.178, 0.66, 0.41), GOLD, 12, 5, rot=(0, 0, 0.35)), rohr([(-0.09, 0.69, 0.43), (0, 0.71, 0.45), (0.09, 0.69, 0.43)], 0.012, GOLD, 5)]
P(k, "TroedelKopf")
P([rohr([(0, 0, 0.0), (0.05, 0.02, -0.14), (0.07, 0.04, -0.3)], [0.15, 0.13, 0.15], SK, 9)] + [kugel((0.0 + 0.07 * i, 0.18, -0.3), 0.036, SK2) for i in range(3)], "TroedelBein")

# ---------------------------------------------------------------- Pinguin, Schnabeltier, Riesen-Küken
PI = mat("FederNacht", (0.2, 0.25, 0.38))
k = [loft_z([(0.06, 0.2, 0.2, 0.19, 0), (0.18, 0.29, 0.29, 0.27, 0), (0.42, 0.29, 0.29, 0.27, 0), (0.6, 0.2, 0.2, 0.2, 0)], PI, 14), knolle((0, 0.07, 0.34), 0.225, 0.245, 0.29, FW, 12, 7), keil((0.16, 0.16, 0.06), (0, -0.28, 0.12), PI, (0.8, 1), rot=(0.5, 0, 0))]
k += [loft_z([(0.57, 0.2, 0.2, 0.2, 0), (0.65, 0.18, 0.18, 0.18, 0)], ROT, 12), keil((0.1, 0.04, 0.22), (0.1, 0.24, 0.5), ROT, (0.8, 1), rot=(-0.1, 0, 0.1))]
P(k, "PinguK")
k = [knolle((0, 0, 0.15), 0.215, 0.205, 0.19, PI, 12, 7), knolle((0.075, 0.075, 0.14), 0.1, 0.14, 0.12, FW, 10, 6), knolle((-0.075, 0.075, 0.14), 0.1, 0.14, 0.12, FW, 10, 6), knolle((0, 0.24, 0.1), 0.055, 0.1, 0.04, SCHN, 8, 4)]
for s in (-1, 1): k += auge(s, 0.08, 0.195, 0.18, 0.042, aus=0.1) + [kugel((s * 0.135, 0.18, 0.085), 0.032, WANGE, 0.8, 0.5, 0.7)]
k += [rohr([(0, 0.0, 0.33), (0.0, -0.04, 0.4), (0.03, -0.08, 0.43)], [0.022, 0.015, 0.004], PI, 5), rohr([(0.02, 0.0, 0.33), (0.05, -0.02, 0.39)], [0.018, 0.004], PI, 5)]
P(k, "PinguKopf")
for s, n in ((-1, "L"), (1, "R")): P([knolle((0.035 * s, 0, -0.16), 0.035, 0.09, 0.2, PI, 9, 5)], "PinguFluegel" + n)
P([knolle((0, 0.07, -0.02), 0.085, 0.14, 0.035, SCHN, 9, 4)] + [kugel((0.05 * i, 0.18, -0.025), 0.026, SCHN) for i in (-1, 0, 1)], "PinguBein")

BR = mat("FellSchnabi", (0.5, 0.33, 0.24)); BRH = mat("FellSchnabiHell", (0.82, 0.65, 0.46)); SB = mat("SchnabelGrau", (0.38, 0.42, 0.5))
P([knolle((0, 0, 0.29), 0.26, 0.44, 0.23, BR, 13, 7), knolle((0, 0.04, 0.2), 0.21, 0.36, 0.15, BRH, 11, 5)] + [kugel((0.05 * i, 0.32, 0.51 - 0.02 * abs(i)), 0.045, BR) for i in (-1, 0, 1)], "SchnabiK")
k = [knolle((0, 0.12, 0.05), 0.2, 0.22, 0.18, BR, 12, 6), knolle((0, 0.4, -0.02), 0.175, 0.2, 0.045, SB, 13, 4), knolle((0, 0.38, -0.055), 0.15, 0.17, 0.035, mat("SchnabelHell", (0.6, 0.5, 0.5)), 12, 4)]
for s in (-1, 1): k += auge(s, 0.12, 0.24, 0.14, 0.05) + [kugel((s * 0.05, 0.42, 0.025), 0.013, PUP), kugel((s * 0.165, 0.23, 0.04), 0.034, WANGE, 0.6, 1, 0.7)]
P(k, "SchnabiKopf")
k = [knolle((0, -0.26, 0), 0.15, 0.28, 0.05, mat("FellSchnabiDunkel", (0.38, 0.25, 0.18)), 12, 5)] + [rohr([(x, -0.06, 0.05), (x * 1.1, -0.26, 0.058), (x * 0.8, -0.44, 0.04)], 0.01, BRH, 4) for x in (-0.08, 0, 0.08)]
P(k, "SchnabiSchwanz")
P([rohr([(0, 0, 0.02), (0.03, 0.02, -0.12)], [0.08, 0.06], BR, 8), knolle((0.04, 0.07, -0.145), 0.1, 0.12, 0.028, SCHN, 9, 4)], "SchnabiBein")

KU = mat("FederGelb", (1.0, 0.84, 0.32)); KU2 = mat("FederGelbHell", (1.0, 0.93, 0.6))
k = [knolle((0, 0, 0.72), 0.52, 0.54, 0.48, KU, 14, 8), knolle((0, 0.14, 0.62), 0.4, 0.42, 0.36, KU2, 12, 6)] + [kugel((0.12 * i, -0.5, 0.86 + 0.05 * (1 - abs(i))), 0.12, KU, 0.8, 1.2, 0.9) for i in (-1, 0, 1)]
P(k, "KuekenK")
k = [knolle((0, 0.03, 0.26), 0.37, 0.35, 0.33, KU, 14, 8), keil((0.17, 0.2, 0.1), (0, 0.42, 0.23), SCHN, (0.7, 0.8), rot=(0.05, 0, 0), bevel=0.025), knolle((0, 0.4, 0.165), 0.065, 0.1, 0.03, HR2, 8, 4)]
for s in (-1, 1): k += auge(s, 0.185, 0.29, 0.34, 0.08, aus=0.3) + [kugel((s * 0.26, 0.26, 0.19), 0.06, WANGE, 0.6, 0.8, 0.7)]
k += [rohr([(0.02 * i, 0.0, 0.56), (0.07 * i, -0.02, 0.68), (0.15 * i, -0.06, 0.74 - 0.02 * abs(i))], [0.035, 0.028, 0.006], KU, 6) for i in (-1, 0, 1)]
k += [dreh([(0.17, 0.0), (0.2, 0.08), (0.15, 0.13), (0.0, 0.15)], FW, 9, loc=(0.06, -0.02, 0.6), rot=(-0.12, 0.15, 0), wob=lambda a, z: 1.0 + (0.12 if int(a * 9 / 6.29) % 2 and z < 0.03 else 0))]
P(k, "KuekenKopf")
for s, n in ((-1, "L"), (1, "R")): P([knolle((0.05 * s, -0.04, -0.12), 0.07, 0.22, 0.17, KU, 10, 5), knolle((0.06 * s, -0.2, -0.16), 0.045, 0.13, 0.09, KU2, 8, 4)], "KuekenFluegel" + n)
P([rohr([(0, 0, 0.05), (0, 0.01, -0.28)], [0.06, 0.05], SCHN, 7)] + [rohr([(0, 0.0, -0.29), (x, 0.13, -0.3), (x * 1.6, 0.24, -0.31)], [0.05, 0.045, 0.02], SCHN, 6) for x in (-0.09, 0, 0.09)] + [kugel((0, -0.08, -0.3), 0.04, SCHN)], "KuekenBein")

# ---------------------------------------------------------------- Ei
EI = mat("PapierEi", (0.97, 0.93, 0.82)); FL = [mat("Tupfen%d" % i, c) for i, c in enumerate(((0.45, 0.75, 0.72), (0.96, 0.62, 0.42), (0.7, 0.55, 0.86)))]; RISS = mat("PupilRiss", (0.25, 0.17, 0.12)); INNEN = mat("PapierInnen", (1.0, 0.98, 0.92))
PROF = [(0.0, 0.0), (0.12, 0.015), (0.2, 0.07), (0.25, 0.17), (0.255, 0.26), (0.225, 0.37), (0.165, 0.47), (0.09, 0.535), (0.0, 0.56)]
def r_ei(z):
    for (r0, z0), (r1, z1) in zip(PROF, PROF[1:]):
        if z0 <= z <= z1: return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
    return 0.0
def tupfen(von=0.0, bis=1.0):
    o = []
    for i in range(17):
        z = 0.06 + 0.44 * (i + 0.5) / 17; a = i * 2.4
        if not von <= z <= bis: continue
        g = 0.035 + 0.02 * (i % 3)
        o.append(flach(a, z, g, FL[i % 3]))
    return o
def flach(a, z, g, m):
    n = Vector((cos(a), sin(a), (z - 0.26) * 1.6)).normalized()
    o = cyl(g, 0.012, (0, 0, 0), m, 8); o.data.transform(Matrix.Translation(Vector((cos(a) * r_ei(z), sin(a) * r_ei(z), z)) + n * 0.002) @ n.to_track_quat('Z', 'Y').to_matrix().to_4x4()); return o
def riss(a0, z0, n, zack):
    pf = []
    for i in range(n):
        a = a0 + i * 0.17; z = z0 + (zack if i % 2 else -zack) * (0.7 + 0.3 * sin(i * 2.1)); r = r_ei(z) + 0.004; pf.append((cos(a) * r, sin(a) * r, z))
    return rohr(pf, 0.009, RISS, 5)
ei = lambda: dreh(PROF, EI, 16)
P([ei()] + tupfen(), "Ei0")
P([ei()] + tupfen() + [riss(1.1, 0.33, 7, 0.03)], "Ei1")
P([ei()] + tupfen() + [riss(0.0, 0.33, 38, 0.03), riss(1.3, 0.42, 5, 0.025), riss(3.0, 0.24, 6, 0.03), kugel((0.02, 0.24, 0.35), 0.055, RISS, 1, 0.4, 1)], "Ei2")
def halb(oben):
    n = 16; v = []
    pr = [p for p in PROF if (p[1] > 0.33) == oben]
    rand = [(cos(i / n * 2 * pi) * r_ei(0.33), sin(i / n * 2 * pi) * r_ei(0.33), 0.33 + (0.035 if i % 2 else -0.035)) for i in range(n)]
    bm = bmesh.new(); ringe = [[bm.verts.new((cos(i / n * 2 * pi) * r, sin(i / n * 2 * pi) * r, z)) for i in range(n)] for r, z in pr]
    ra = [bm.verts.new(p) for p in rand]; ringe = [ra] + ringe if oben else ringe + [ra]
    for a, b in zip(ringe, ringe[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    from wild_kit import aus
    o = aus(bm, EI); so = o.modifiers.new("s", "SOLIDIFY"); so.thickness = 0.014; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="s"); return o
P([halb(False)] + tupfen(0.0, 0.27), "SchaleU"); P([halb(True)] + tupfen(0.4, 1.0), "SchaleO")
k = [dreh([(0.3, 0.0), (0.62, 0.04), (0.66, 0.16), (0.56, 0.24), (0.42, 0.18), (0.34, 0.08), (0.0, 0.06)], STROH, 14)]
for i in range(34):
    a = i * 2.4; r = 0.5 + 0.1 * (i % 3); q = a + 1.5 + 0.4 * sin(i); d = Vector((cos(q), sin(q), 0.12 * sin(i * 1.7))) * 0.24; c = Vector((cos(a) * r, sin(a) * r, 0.1 + 0.05 * (i % 4)))
    k.append(rohr([c - d, c + Vector((0, 0, 0.02)), c + d], [0.012, 0.018, 0.008], (STROH2, RI, STROH)[i % 3], 5))
k += [blatt((cos(a) * 0.55, sin(a) * 0.55, 0.1), (cos(a), sin(a), 0.5), 0.45, 0.2, LAUB, 1.0) for a in (0.3, 1.9, 3.3, 4.8)]
P(k, "EiNest")
P([knolle((0, 0.02, 0.0), 0.3, 0.27, 0.2, BLAU, 13, 5), rohr([(-0.24, -0.02, 0.06), (-0.27, -0.2, 0.36), (-0.12, -0.42, 0.52)], 0.035, BLAU, 7), rohr([(0.24, -0.02, 0.06), (0.27, -0.2, 0.36), (0.12, -0.42, 0.52)], 0.035, BLAU, 7)] + [kugel((0.29 * cos(a), 0.02 + 0.26 * sin(a), 0.02), 0.035, GELB) for a in (0.5, 1.0, 1.57, 2.14, 2.64)], "Tragetuch")

# ---------------------------------------------------------------- Weide 10.4 x 9, vorn (+Y) ein Durchgang von 2.6
B, T = 5.0, 4.3
def pfosten(x, y, h=1.05): return [rohr([(x, y, 0), (x, y, h)], [0.11, 0.1], RI, 8), dreh([(0.1, 0), (0.1, 0.03), (0, 0.07)], ST, 8, loc=(x, y, h))]
def riegel(a, b):
    m = (Vector(a) + Vector(b)) / 2; return [rohr([(a[0], a[1], z), (m[0], m[1], z + (0.04 if z > 0.6 else -0.03)), (b[0], b[1], z)], [0.05, 0.06, 0.05], WL if z > 0.6 else WM, 7) for z in (0.42, 0.82)]
rand = [(-1.3, T), (-3.2, T), (-B, T - 0.5), (-B, 1.7), (-B, -1.2), (-B, -T + 0.4), (-3.2, -T), (-1.1, -T), (1.1, -T), (3.2, -T), (B, -T + 0.4), (B, -1.2), (B, 1.7), (B, T - 0.5), (3.2, T), (1.3, T)]
k = []
for x, y in rand: k += pfosten(x, y, 1.5 if abs(x) == 1.3 else 1.05)
for a, b in zip(rand, rand[1:]): k += riegel(a, b)
k += [rohr([(-1.3, T, 1.5), (-1.3, T, 2.35)], 0.09, RI, 8), rohr([(1.3, T, 1.5), (1.3, T, 2.35)], 0.09, RI, 8), rohr([(-1.6, T, 2.3), (0, T, 2.46), (1.6, T, 2.3)], [0.09, 0.1, 0.09], RI, 8), box((1.7, 0.08, 0.42), (0, T + 0.1, 2.04), WL, 0.03)]
k += [knolle((s * 1.3, T, 2.5), 0.12, 0.12, 0.16, EI, 10, 6) for s in (-1, 1)]
P(k, "WeideZaun")
k = []  # Unterstand mit Strohdach
for x in (-1.6, 1.6):
    for y in (-0.9, 0.9): k += [rohr([(x, y, 0), (x, y, 1.75 + (0.35 if y < 0 else 0))], 0.09, RI, 8)]
for i, (z, r) in enumerate(((1.86, 1.0), (2.06, 0.94), (2.26, 0.8), (2.44, 0.58), (2.58, 0.3))): k.append(knolle((0, 0, z), 2.05 * r, 1.4 * r, 0.2, STROH if i % 2 == 0 else STROH2, 16, 4))
k += [knolle((0.5, -0.2, 0.05), 0.85, 0.6, 0.16, STROH, 13, 4), knolle((-0.8, -0.1, 0.05), 0.6, 0.6, 0.14, STROH2, 12, 4), box((3.1, 0.07, 1.2), (0, -0.92, 0.72), WM, 0.02)]
P(k, "WeideStall")
k = [rohr([(-0.8, 0, 0.3), (0.8, 0, 0.3)], 0.3, RI, 10), box((1.45, 0.4, 0.06), (0, 0, 0.53), mat("WaterTrog", (0.35, 0.65, 0.85)), 0.0)] + [cyl(0.31, 0.03, (s * 0.81, 0, 0.3), ST, 10, rot=(0, pi / 2, 0)) for s in (-1, 1)]
P(k, "WeideTrog")
P([rohr([(0, 0, 0), (0, 0, 0.75)], 0.045, RI, 7), box((0.72, 0.06, 0.34), (0, 0.04, 0.82), WL, 0.03), box((0.8, 0.05, 0.05), (0, 0.04, 1.01), WD, 0.01)], "WeideTafel")

# Kapi in einem Stück: für Szenen, in denen es nur dasteht oder badet
D = {o.name: o for o in parts}; k = []
for m, x, y, z in (("KapiK", 0, 0, 0), ("KapiKKopf", 0, 0.66, 0.98), ("KapiKBein", -0.29, 0.42, 0.48), ("KapiKBein", 0.29, 0.42, 0.48), ("KapiKBein", -0.29, -0.58, 0.48), ("KapiKBein", 0.29, -0.58, 0.48)):
    o = D[m].copy(); o.data = o.data.copy(); bpy.context.scene.collection.objects.link(o); o.data.transform(Matrix.Translation((x, y, z))); k.append(o)
P(k, "KapiGanz")
export(os.path.join(M, "tierhof.glb"), parts)
if "icon" in sys.argv: render_icon(os.path.join(M, "..", "icons", "st_kapi.png"), [parts[-1]], 128, cam_dir=(1.6, 1.2, 0.8))
print("Dreiecke", {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in parts})
# Vorschau: Tiere zusammengesetzt (gleiche Maße wie tierfigur.gd, dort y = z hier, z = -y)
if len(sys.argv) > 1 and sys.argv[-1].startswith("/"):
    aus_ = sys.argv[-1]; D = {o.name: o for o in parts}
    TIERE = {"kapi": [("KapiK", 0, 0, 0), ("KapiKKopf", 0, 0.66, 0.98), ("KapiKBein", -0.29, 0.42, 0.48), ("KapiKBein", 0.29, 0.42, 0.48), ("KapiKBein", -0.29, -0.58, 0.48), ("KapiKBein", 0.29, -0.58, 0.48)],
        "strauss": [("StraussK", 0, 0, 0), ("StraussKopf", 0, 0.46, 1.36), ("StraussFluegelL", -0.38, 0.1, 1.3), ("StraussFluegelR", 0.38, 0.1, 1.3), ("StraussBein", -0.2, -0.05, 1.02), ("StraussBein", 0.2, -0.05, 1.02)],
        "troedel": [("TroedelK", 0, 0, 0), ("TroedelKopf", 0, 0.8, 0.44), ("TroedelBein", 0.55, 0.55, 0.36), ("TroedelBein", 0.55, -0.55, 0.36)],
        "pingu": [("PinguK", 0, 0, 0), ("PinguKopf", 0, 0, 0.62), ("PinguFluegelL", -0.27, 0, 0.52), ("PinguFluegelR", 0.27, 0, 0.52), ("PinguBein", -0.11, 0.05, 0.05), ("PinguBein", 0.11, 0.05, 0.05)],
        "schnabi": [("SchnabiK", 0, 0, 0), ("SchnabiKopf", 0, 0.34, 0.36), ("SchnabiSchwanz", 0, -0.38, 0.28), ("SchnabiBein", 0.17, 0.22, 0.18), ("SchnabiBein", 0.17, -0.24, 0.18)],
        "kueken": [("KuekenK", 0, 0, 0), ("KuekenKopf", 0, 0.12, 1.02), ("KuekenFluegelL", -0.47, 0, 0.86), ("KuekenFluegelR", 0.47, 0, 0.86), ("KuekenBein", -0.2, 0.02, 0.32), ("KuekenBein", 0.2, 0.02, 0.32)],
        "ei": [("Ei1", 0, 0, 0.08), ("EiNest", 0, 0, 0)], "ei2": [("Ei2", 0, 0, 0)], "schale": [("SchaleU", 0, 0, 0), ("SchaleO", 0.5, 0, 0)], "tuch": [("Tragetuch", 0, 0, 0), ("Ei0", 0, 0.02, -0.06)], "weide": [("WeideZaun", 0, 0, 0), ("WeideStall", -2.4, -2.6, 0), ("WeideTrog", 2.8, -3.2, 0), ("WeideTafel", 2, 3.6, 0)]}
    for n, l in TIERE.items():
        zeig = []
        for (m, x, y, z) in l:
            o = D[m].copy(); bpy.context.scene.collection.objects.link(o); o.location = (x, y, z); zeig.append(o)
        bpy.context.view_layer.update()
        render_icon(os.path.join(aus_, n + ".png"), zeig, 300, cam_dir=(0.95, 1.6, 0.65))
        for o in zeig: bpy.data.objects.remove(o)
