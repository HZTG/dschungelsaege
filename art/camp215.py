# Runde 215 Camp: vierzehn Schmuck-Dinge für die festen Plätze, Fest-Deko, Wäscheleine, Blumenkasten -> models/camp215.glb
# Blender: z oben, Vorderseite +Y (= Godot -Z). Aufruf: python art/camp215.py [Bilderordner]
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
from figur_kit import *
from wild_kit import dreh, rohr, blatt, kreis, stern
from mathutils import Vector
reset()
M = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models")
pi = math.pi
random.seed(215)
SKIN = pm("Skin"); GOLD = pm("Gold"); PUP = pm("Pupil"); AUGW = pm("EyeWhite"); MUND = pm("Mouth")
WL = mat("WoodLight", (0.76, 0.54, 0.32)); WD = mat("WoodDark", (0.46, 0.29, 0.16))
ROT = mat("StoffRot", (0.88, 0.24, 0.18)); GELB = mat("StoffGelb", (0.98, 0.78, 0.25)); GRUEN = mat("StoffGruen", (0.3, 0.62, 0.32)); BLAU = mat("StoffBlau", (0.24, 0.46, 0.82))
WEISS = mat("Weiss", (0.96, 0.95, 0.9)); ROSA = mat("Rosa", (0.98, 0.5, 0.62)); ROSAD = mat("RosaDunkel", (0.9, 0.32, 0.48)); LILA = mat("StoffLila", (0.58, 0.38, 0.78))
STEIN = mat("Stone", (0.66, 0.65, 0.6)); STEIN2 = mat("StoneHell", (0.8, 0.78, 0.72)); LAUB = mat("LeafGruen", (0.33, 0.62, 0.24)); LAUB2 = mat("LeafHell", (0.52, 0.76, 0.3))
SCHWARZ = mat("Schwarz", (0.12, 0.11, 0.14)); GLUT = mat("LichtWarm", (1.0, 0.72, 0.25), emit=(1.0, 0.55, 0.15)); BLECH = mat("TopfBlech", (0.66, 0.7, 0.74), 0.5, 0.4)
ORANGE = mat("Kuerbis", (0.98, 0.5, 0.1)); BRAUN = mat("FellBraun", (0.48, 0.3, 0.18)); HAUT = mat("FellHell", (0.9, 0.7, 0.5)); EIS = mat("Schnee", (0.94, 0.97, 1.0))
MEL = mat("Melone", (0.2, 0.55, 0.24)); MELH = mat("MeloneHell", (0.55, 0.8, 0.36)); FLEISCH = mat("MeloneRot", (0.96, 0.28, 0.3)); WASSER = mat("Badewasser", (0.4, 0.74, 0.92))
RINDE = mat("Bark", (0.45, 0.3, 0.18)); HOLZ = mat("Stirnholz", (0.85, 0.66, 0.42)); PAPIER = mat("Lampion", (1.0, 1.0, 1.0)); ERDE = mat("Erde", (0.36, 0.25, 0.16))
parts = []


def fertig(o, name): parts.append(join(o, name))
def guck(x, y, z, r, s=1.0): return [kugel((x, y, z), r, AUGW), kugel((x * 0.96, y + r * 0.62, z), r * 0.55, PUP)]
def bluete(x, y, z, m, r=0.09): return [cyl(r, 0.03, (x, y, z), m, 6), cyl(r * 0.42, 0.05, (x, y, z + 0.01), GELB if m != GELB else SCHWARZ, 5)]


# ---- 1 Gartenzwerg Günther: hackt auf einem winzigen Stumpf
o = [dreh([(0, 0), (0.24, 0), (0.3, 0.2), (0.27, 0.48), (0.16, 0.66), (0, 0.68)], BLAU, 10), dreh([(0.285, 0.26), (0.31, 0.26), (0.31, 0.34), (0.285, 0.34)], SCHWARZ, 10), box((0.1, 0.03, 0.09), (0, 0.3, 0.3), GOLD)]
o += [knolle((0, 0, 0.78), 0.19, 0.18, 0.17, SKIN, 10), kugel((0, 0.19, 0.77), 0.07, ROSA), dreh([(0.23, 0.84), (0.24, 0.9), (0.15, 1.12), (0.07, 1.36), (0, 1.46)], ROT, 9)]
o += [huelle([Vector((x, y, z)) for x, y, z in ((-0.17, 0.1, 0.74), (0.17, 0.1, 0.74), (-0.1, 0.2, 0.7), (0.1, 0.2, 0.7), (0, 0.22, 0.38), (-0.12, 0.17, 0.52), (0.12, 0.17, 0.52), (0, 0.1, 0.5))], WEISS)]
for s in (-1, 1): o += guck(s * 0.08, 0.14, 0.84, 0.045) + [keil((0.17, 0.3, 0.14), (s * 0.13, 0.08, 0.05), SCHWARZ, (0.9, 0.9)), glied([(s * 0.24, 0, 0.55), (s * 0.3, 0.12, 0.45), (s * 0.12, 0.3, 0.46)], [0.08, 0.07, 0.06], BLAU, 6)]
o += [cyl(0.17, 0.2, (0, 0.62, 0.1), RINDE, 8), cyl(0.15, 0.02, (0, 0.62, 0.205), HOLZ, 8)]
fertig(o, "DingZwerg")
fertig([rohr([(0, 0, 0), (0, 0.55, 0.0)], 0.022, WL, 6), huelle([Vector(p) for p in ((-0.02, 0.44, 0.05), (0.02, 0.44, 0.05), (-0.025, 0.58, 0.05), (0.025, 0.58, 0.05), (0, 0.38, -0.17), (0, 0.64, -0.17))], BLECH), kugel((0, 0, 0), 0.065, SKIN)], "DingZwergAxt")

# ---- 2 Flamingo Flora
o = [knolle((0, 0, 1.0), 0.23, 0.36, 0.24, ROSA, 10), rohr([(0, 0.28, 1.05), (0, 0.5, 1.22), (0, 0.42, 1.48), (0, 0.3, 1.7), (0, 0.42, 1.86)], [0.12, 0.085, 0.07, 0.065, 0.08], ROSA, 8), knolle((0, 0.46, 1.88), 0.11, 0.14, 0.11, ROSA, 9)]
o += [rohr([(0, 0.56, 1.88), (0, 0.72, 1.85), (0, 0.76, 1.72)], [0.06, 0.05, 0.015], SCHWARZ, 6), keil((0.16, 0.3, 0.2), (0, -0.4, 1.08), ROSAD, (0.6, 0.6), rot=(0.5, 0, 0))]
for s in (-1, 1): o += guck(s * 0.095, 0.5, 1.93, 0.04) + [knolle((s * 0.21, -0.05, 1.04), 0.05, 0.26, 0.15, ROSAD, 8)]
o += [rohr([(0.05, 0, 0.82), (0.05, 0.03, 0.42), (0.05, 0, 0.03)], [0.035, 0.045, 0.03], ROSAD, 6), box((0.16, 0.24, 0.03), (0.05, 0.05, 0.015), ROSAD), rohr([(-0.07, 0, 0.82), (-0.08, 0.16, 0.6), (-0.05, -0.12, 0.52)], [0.035, 0.04, 0.03], ROSAD, 6)]
o += [kreis(0.3, 0.09, (0, 0, 0.98), GELB, 14, 6, rot=(pi / 2, 0, 0))]
fertig(o, "DingFlamingo")

# ---- 3 Kaktus Carlos: Topf, Sonnenbrille, Schnurrbart, Rasseln
o = [dreh([(0, 0), (0.28, 0), (0.36, 0.36), (0.4, 0.36), (0.4, 0.46), (0, 0.46)], ROT, 10), dreh([(0.335, 0.18), (0.36, 0.18), (0.375, 0.26), (0.35, 0.26)], GELB, 10)]
fertig(o, "DingKaktusTopf")
o = [dreh([(0, 0), (0.24, 0), (0.28, 0.4), (0.27, 0.9), (0.17, 1.12), (0, 1.17)], LAUB, 12, wob=lambda a, z: 1 + 0.08 * math.cos(a * 6))]
for s in (-1, 1):
    o += [rohr([(s * 0.22, 0, 0.42), (s * 0.48, 0, 0.46), (s * 0.52, 0, 0.8)], [0.1, 0.1, 0.085], LAUB, 7), rohr([(s * 0.52, 0.04, 0.78), (s * 0.54, 0.1, 0.94)], 0.02, WL, 5), knolle((s * 0.55, 0.12, 1.03), 0.1, 0.1, 0.12, GELB if s > 0 else ROSA, 8)]
    o += [box((0.18, 0.03, 0.12), (s * 0.11, 0.28, 0.82), SCHWARZ, 0.02), rohr([(s * 0.01, 0.31, 0.64), (s * 0.1, 0.32, 0.62), (s * 0.19, 0.29, 0.68)], [0.035, 0.03, 0.008], SCHWARZ, 5)]
o += [box((0.08, 0.03, 0.03), (0, 0.285, 0.84), SCHWARZ)] + [dreh([(0, 1.1), (0.46, 1.12), (0.48, 1.17), (0.18, 1.16), (0.13, 1.36), (0, 1.38)], GELB, 12), dreh([(0.17, 1.17), (0.185, 1.17), (0.17, 1.24), (0.155, 1.24)], ROT, 12)]
fertig(o, "DingKaktus")

# ---- 4 Blumen-Klo Klodette
o = [dreh([(0, 0), (0.2, 0), (0.16, 0.18), (0.3, 0.42), (0.32, 0.5), (0.26, 0.5), (0.2, 0.4), (0, 0.38)], WEISS, 12, loc=(0, 0.12, 0)), box((0.56, 0.24, 0.5), (0, -0.28, 0.72), WEISS, 0.03), box((0.62, 0.3, 0.07), (0, -0.28, 1.0), WEISS, 0.02), box((0.3, 0.2, 0.44), (0, -0.2, 0.22), WEISS, 0.02), cyl(0.05, 0.03, (0, -0.28, 1.05), GOLD, 8), cyl(0.25, 0.04, (0, 0.12, 0.45), ERDE, 10)]
for i, m in enumerate((ROSA, GELB, ROT, LILA, WEISS, ROSA, GELB)):
    a = i * 2.4; r = 0.05 + 0.028 * i; h = 0.75 - 0.03 * i
    o += [rohr([(cos(a) * r * 0.4, 0.12 + sin(a) * r * 0.4, 0.46), (cos(a) * r, 0.12 + sin(a) * r, h)] if False else [(math.cos(a) * r * 0.4, 0.12 + math.sin(a) * r * 0.4, 0.46), (math.cos(a) * r, 0.12 + math.sin(a) * r, h)], 0.014, LAUB, 4)] + bluete(math.cos(a) * r, 0.12 + math.sin(a) * r, h, m) + [blatt((math.cos(a) * 0.1, 0.12 + math.sin(a) * 0.1, 0.46), (math.cos(a), math.sin(a), 0.7), 0.3, 0.1, LAUB2, teile=2)]
fertig(o, "DingKlo")
fertig([dreh([(0, 0), (0.3, 0), (0.3, 0.04), (0, 0.05)], ROSA, 12, loc=(0, 0.3, 0))] + [kugel((s * 0.1, 0.3, -0.02), 0.02, WEISS) for s in (-1, 1)], "DingKloDeckel")

# ---- 5 Pilz-Lampe Pilzbirne
o = [dreh([(0, 0), (0.2, 0), (0.16, 0.3), (0.13, 0.7), (0.15, 0.86), (0, 0.86)], WEISS, 9), dreh([(0, 0.78), (0.5, 0.74), (0.56, 0.84), (0.44, 1.1), (0.2, 1.26), (0, 1.3)], ROT, 12), dreh([(0.14, 0.77), (0.46, 0.75), (0.46, 0.72), (0.14, 0.7)], GLUT, 12)]
for i in range(7): a = i * 2.4; r = (0.12, 0.3, 0.34, 0.42, 0.24, 0.44, 0.4)[i]; o.append(kugel((math.cos(a) * r, math.sin(a) * r, 1.27 - r * r * 1.35), 0.085, GLUT, 1, 1, 0.5))
for s in (-1, 1): o += guck(s * 0.07, 0.13, 0.52, 0.04) + [kugel((s * 0.12, 0.12, 0.42), 0.03, ROSA)]
o += [kugel((0, 0.155, 0.42), 0.03, MUND)]
fertig(o, "DingPilz")

# ---- 6 Wackel-Opa: riesiger Kopf auf Feder
f = Figur(0.62)
beine(f, BLAU); rumpf(f, ROT, BLAU); arme(f, ROT, SKIN)
o = [t for k in list(f.t.keys()) for t in f.t[k]] if hasattr(f, "t") else []
if not o: o = [dreh([(0, 0.12), (0.2, 0.12), (0.24, 0.4), (0.17, 0.64), (0, 0.66)], ROT, 10), dreh([(0, 0.05), (0.22, 0.05), (0.22, 0.26), (0, 0.26)], BLAU, 10)] + [keil((0.16, 0.26, 0.12), (s * 0.12, 0.05, 0.06), SCHWARZ, (0.9, 0.9)) for s in (-1, 1)] + [glied([(s * 0.18, 0, 0.56), (s * 0.34, 0.03, 0.4), (s * 0.2, 0.12, 0.3)], [0.07, 0.065, 0.06], ROT, 6) for s in (-1, 1)] + [box((0.05, 0.02, 0.4), (s * 0.1, 0.2, 0.42), BLAU, rot=(0.12, 0, 0)) for s in (-1, 1)]
o += [cyl(0.42, 0.08, (0, 0, -0.02 + 0.04), WD, 12)] + [rohr([(math.cos(i * 1.2) * 0.06, math.sin(i * 1.2) * 0.06, 0.62 + i * 0.012) for i in range(16)], 0.014, BLECH, 4)]
fertig(o, "DingOpa")
o = [knolle((0, 0, 0.36), 0.36, 0.34, 0.38, SKIN, 12), kugel((0, 0.36, 0.34), 0.1, ROSA)] + [kugel((s * 0.36, 0, 0.36), 0.08, SKIN) for s in (-1, 1)]
o += [huelle([Vector((x, y, z)) for x, y, z in ((-0.33, 0.12, 0.34), (0.33, 0.12, 0.34), (-0.22, 0.34, 0.24), (0.22, 0.34, 0.24), (0, 0.32, -0.2), (-0.24, 0.24, 0.0), (0.24, 0.24, 0.0), (0, 0.12, 0.0))], WEISS)]
for s in (-1, 1): o += guck(s * 0.14, 0.29, 0.48, 0.075) + [rohr([(s * 0.05, 0.37, 0.58), (s * 0.14, 0.38, 0.63), (s * 0.25, 0.32, 0.58)], [0.03, 0.035, 0.02], WEISS, 5)]
o += [dreh([(0.38, 0.58), (0.39, 0.66), (0.33, 0.8), (0.16, 0.92), (0, 0.94)], ROT, 12), dreh([(0.36, 0.56), (0.42, 0.56), (0.42, 0.67), (0.36, 0.67)], WEISS, 12), kugel((0, 0, 0.98), 0.08, WEISS)]
fertig(o, "DingOpaKopf")

# ---- 7 Affen-Brunnen Spucki
o = [dreh([(0, 0), (0.62, 0), (0.66, 0.3), (0.56, 0.3), (0.52, 0.2), (0, 0.2)], STEIN, 14), cyl(0.54, 0.02, (0, 0, 0.23), WASSER, 14), dreh([(0, 0.2), (0.2, 0.2), (0.16, 0.5), (0.24, 0.56), (0, 0.58)], STEIN2, 9)]
o += [knolle((0, 0, 0.78), 0.2, 0.18, 0.24, BRAUN, 10), knolle((0, 0.1, 0.76), 0.13, 0.1, 0.17, HAUT, 9), knolle((0, 0.02, 1.16), 0.22, 0.2, 0.2, BRAUN, 11), knolle((0, 0.15, 1.12), 0.15, 0.1, 0.13, HAUT, 9), kugel((0, 0.26, 1.09), 0.05, MUND)]
for s in (-1, 1): o += guck(s * 0.075, 0.21, 1.2, 0.045) + [kugel((s * 0.23, 0.0, 1.17), 0.08, HAUT), glied([(s * 0.18, 0, 0.9), (s * 0.34, 0.08, 0.98), (s * 0.24, 0.2, 1.08)], [0.055, 0.05, 0.05], BRAUN, 6), glied([(s * 0.12, 0.05, 0.62), (s * 0.24, 0.24, 0.66), (s * 0.2, 0.26, 0.5)], [0.07, 0.06, 0.05], BRAUN, 6)]
fertig(o, "DingAffe")
fertig([rohr([(0, 0, 0), (0, 0.16, 0.05), (0, 0.32, -0.08), (0, 0.42, -0.4), (0, 0.46, -0.86)], [0.02, 0.03, 0.03, 0.035, 0.05], WASSER, 5)], "DingAffeWasser")

# ---- 8 Denkmal des unbekannten Stumpfs
o = [box((0.9, 0.9, 0.16), (0, 0, 0.08), STEIN, 0.03), box((0.66, 0.66, 0.44), (0, 0, 0.38), STEIN2, 0.03, taper=(0.9, 0.9)), box((0.42, 0.03, 0.2), (0, 0.335, 0.38), GOLD, 0.01, rot=(0.07, 0, 0))]
o += [dreh([(0, 0.6), (0.34, 0.6), (0.24, 0.72), (0.22, 1.0), (0, 1.0)], GOLD, 9, wob=lambda a, z: 1 + (0.18 * math.cos(a * 4) if z < 0.65 else 0.03 * math.cos(a * 5))), cyl(0.2, 0.02, (0, 0, 1.01), HOLZ, 9), cyl(0.1, 0.02, (0, 0, 1.018), WL, 9)]
for s in (-1, 1): o += guck(s * 0.08, 0.215, 0.86, 0.045)
o += [rohr([(-0.07, 0.235, 0.77), (0, 0.24, 0.75), (0.07, 0.235, 0.77)], 0.014, MUND, 4), dreh([(0, 1.02), (0.1, 1.02), (0.12, 1.12), (0.05, 1.06), (0, 1.06)], ROSA, 6, wob=lambda a, z: 1.0)]
fertig(o, "DingStumpf")

# ---- 9 Huhn-Windrad
o = [cyl(0.05, 1.5, (0, 0, 0.75), WD, 7), cyl(0.2, 0.1, (0, 0, 0.05), STEIN, 8), knolle((0, 0, 1.66), 0.2, 0.32, 0.22, WEISS, 10), kugel((0, 0.26, 1.92), 0.14, WEISS), keil((0.09, 0.14, 0.05), (0, 0.41, 1.9), GELB, (0.9, 0.9)), keil((0.06, 0.09, 0.09), (0, 0.36, 1.8), ROT, (0.7, 0.7))]
o += [kugel((0, 0.18 + 0.07 * i, 2.06 - 0.02 * abs(i - 1)), 0.055, ROT) for i in range(3)] + [huelle([Vector(p) for p in ((-0.04, -0.2, 1.7), (0.04, -0.2, 1.7), (-0.05, -0.5, 2.02), (0.05, -0.5, 2.02), (0, -0.56, 1.8))], WEISS)]
for s in (-1, 1): o += guck(s * 0.11, 0.31, 1.95, 0.035)
fertig(o, "DingHuhn")
o = [cyl(0.07, 0.1, (0, 0, 0), GOLD, 8, (0, pi / 2, 0))]
for k, m in enumerate((ROT, GELB, BLAU, GRUEN)):
    a = k * pi / 2; d = Vector((0, math.cos(a), math.sin(a))); q = Vector((0, -math.sin(a), math.cos(a)))
    o.append(huelle([d * 0.05 + Vector((-0.012, 0, 0)), d * 0.44 + q * 0.02 + Vector((-0.012, 0, 0)), d * 0.44 + q * 0.2 + Vector((0.05, 0, 0)), d * 0.14 + q * 0.14 + Vector((0.05, 0, 0)), d * 0.3 + Vector((0.012, 0, 0))], m))
fertig(o, "DingHuhnRad")

# ---- 10 Rock-Igel Ingo
o = [dreh([(0, 0), (0.5, 0), (0.5, 0.14), (0, 0.14)], SCHWARZ, 12), dreh([(0.46, 0.05), (0.515, 0.05), (0.515, 0.09), (0.46, 0.09)], GOLD, 12), knolle((0, 0, 0.5), 0.24, 0.2, 0.32, HAUT, 10)]
for i in range(16):
    a = pi + pi * ((i % 8) + 0.5) / 8; z = 0.4 + 0.24 * (i // 8); o.append(rohr([(math.cos(a) * 0.17, math.sin(a) * 0.13, z), (math.cos(a) * 0.42, math.sin(a) * 0.38, z + 0.12)], [0.07, 0.004], BRAUN, 4))
for s in (-1, 1): o += [keil((0.13, 0.22, 0.1), (s * 0.12, 0.08, 0.19), SCHWARZ, (0.9, 0.9)), glied([(s * 0.2, 0.05, 0.62), (s * 0.3, 0.2, 0.52), (s * 0.12, 0.28, 0.5 + s * 0.06)], [0.05, 0.045, 0.045], HAUT, 6)]
o += [huelle([Vector((x, y, z)) for x, z in ((-0.02, 0.6), (0.02, 0.48), q, w) for y in (0.27, 0.33)], ROT) for q, w in (((-0.42, 0.52), (-0.36, 0.66)), ((-0.2, 0.2), (-0.32, 0.28)))] + [rohr([(-0.12, 0.3, 0.48), (0.42, 0.3, 0.76)], 0.022, WL, 5), box((0.14, 0.04, 0.09), (0.46, 0.3, 0.78), SCHWARZ, rot=(0, -0.48, 0))]
fertig(o, "DingIgel")
o = [knolle((0, 0.03, 0.17), 0.2, 0.2, 0.18, HAUT, 10), rohr([(0, 0.16, 0.14), (0, 0.32, 0.12)], [0.09, 0.04], HAUT, 7), kugel((0, 0.35, 0.13), 0.045, SCHWARZ)]
for i in range(12): a = pi * 0.95 + pi * 1.1 * (i % 6) / 5; z = 0.14 + 0.14 * (i // 6); o.append(rohr([(math.cos(a) * 0.12, math.sin(a) * 0.1, z), (math.cos(a) * 0.38, math.sin(a) * 0.34, z + 0.1)], [0.07, 0.004], BRAUN, 4))
o += [rohr([(0, 0.1 - 0.12 * i, 0.3 - 0.015 * i * i), (0, 0.08 - 0.2 * i, 0.6 - 0.06 * i)], [0.055, 0.005], ROT, 4) for i in range(4)]
for s in (-1, 1): o += guck(s * 0.09, 0.18, 0.23, 0.05)
fertig(o, "DingIgelKopf")

# ---- 11 Melonen-Hai (Sommerfest)
o = [knolle((0, 0, 0.46), 0.36, 0.58, 0.38, MEL, 12, 6)] + [rohr([(math.cos(a) * 0.1, 0.5, 0.46 + math.sin(a) * 0.1), (math.cos(a) * 0.31, 0.3, 0.46 + math.sin(a) * 0.33), (math.cos(a) * 0.37, 0, 0.46 + math.sin(a) * 0.39), (math.cos(a) * 0.31, -0.3, 0.46 + math.sin(a) * 0.33), (math.cos(a) * 0.1, -0.54, 0.46 + math.sin(a) * 0.1)], [0.01, 0.035, 0.045, 0.035, 0.01], MELH, 4) for a in (0.4, 1.2, 1.95, 2.75)]
o += [huelle([Vector(p) for p in ((-0.03, 0.12, 0.8), (0.03, 0.12, 0.8), (-0.03, -0.24, 0.8), (0.03, -0.24, 0.8), (0, -0.26, 1.2))], MEL), huelle([Vector(p) for p in ((0, -0.5, 0.46), (-0.02, -0.85, 0.78), (0.02, -0.85, 0.78), (-0.02, -0.72, 0.2), (0.02, -0.72, 0.2), (0, -0.6, 0.5))], MEL)]
o += [huelle([Vector((x, y, z)) for x, y, z in ((-0.27, 0.42, 0.4), (0.27, 0.42, 0.4), (-0.2, 0.55, 0.36), (0.2, 0.55, 0.36), (0, 0.4, 0.2), (-0.16, 0.46, 0.24), (0.16, 0.46, 0.24))], FLEISCH)] + [keil((0.07, 0.04, 0.1), (-0.2 + 0.1 * i, 0.56 - 0.35 * (0.1 * i - 0.2) ** 2 * 8, 0.36), WEISS, (0.1, 0.4)) for i in range(5)]
for s in (-1, 1): o += guck(s * 0.2, 0.4, 0.62, 0.07) + [huelle([Vector(p) for p in ((s * 0.3, 0.12, 0.36), (s * 0.3, -0.12, 0.36), (s * 0.68, -0.18, 0.18), (s * 0.3, 0, 0.42))], MEL)]
fertig(o, "DingHai")

# ---- 12 Kürbis-König Karlheinz (Halloween)
def kuerbis(r, z, m=ORANGE): return dreh([(0, z), (r * 0.6, z), (r, z + r * 0.4), (r * 1.02, z + r * 0.85), (r * 0.62, z + r * 1.35), (0, z + r * 1.32)], m, 16, wob=lambda a, h: 1 + 0.07 * math.cos(a * 8))
def fratze(r, z, y, m): return [huelle([Vector((s * r * a, y, z + r * b)) + Vector((0, d, 0)) for a, b in ((0.18, 0.78), (0.52, 0.78), (0.36, 1.08)) for d in (-0.06, 0.06)], m) for s in (-1, 1)] + [huelle([Vector((r * a, y - abs(a) * r * 0.22, z + r * b)) + Vector((0, d, 0)) for a, b in ((-0.55, 0.58), (0.55, 0.58), (0.3, 0.3), (-0.3, 0.3)) for d in (-0.06, 0.06)], m)] + [box((r * 0.16, 0.1, r * 0.13), (r * a, y + 0.02, z + r * b), ORANGE) for a, b in ((-0.18, 0.53), (0.16, 0.35))]
o = [kuerbis(0.52, 0)] + fratze(0.52, 0, 0.49, GLUT) + [dreh([(0.24, 0.66), (0.28, 0.66), (0.31, 0.84), (0.27, 0.84)], GOLD, 10)] + [kugel((math.cos(k * pi / 3.5) * 0.29, math.sin(k * pi / 3.5) * 0.29, 0.92), 0.05, ROT if k % 2 else BLAU) for k in range(7)] + [huelle([Vector((math.cos(k * pi / 3.5 + e) * 0.29, math.sin(k * pi / 3.5 + e) * 0.29, 0.83 + h)) * 1.0 for e, h in ((-0.3, 0), (0.3, 0), (0, 0.09))] + [Vector((math.cos(k * pi / 3.5) * 0.25, math.sin(k * pi / 3.5) * 0.25, 0.83))], GOLD) for k in range(7)]
o += [rohr([(0, 0, 0.62), (0.03, 0, 0.8), (0.1, 0, 0.9)], [0.06, 0.045, 0.04], LAUB, 6)]
fertig(o, "DingKuerbis")

# ---- 13 Mond-Laterne Luna (Laternenfest): Sichelmond mit Schlafaugen an einem Galgen
o = [rohr([(-0.42, 0, 0), (-0.42, 0, 1.7), (-0.2, 0, 1.92), (0.1, 0, 1.9)], [0.05, 0.045, 0.04, 0.03], WD, 7), cyl(0.2, 0.1, (-0.42, 0, 0.05), STEIN, 8), rohr([(0.1, 0, 1.9), (0.1, 0, 1.76)], 0.01, SCHWARZ, 4)]
fertig(o, "DingMondMast")
GM = mat("LichtMond", (1.0, 0.86, 0.42), emit=(1.0, 0.72, 0.25))
bo = [(math.cos(a) * 0.42, 0, -0.44 + math.sin(a) * 0.42) for a in [pi * 0.42 + pi * 1.25 * i / 10 for i in range(11)]]
o = [rohr(bo, [0.01, 0.07, 0.12, 0.16, 0.185, 0.19, 0.185, 0.16, 0.12, 0.07, 0.01], GM, 8), rohr([(-0.34, 0.19, -0.4), (-0.28, 0.2, -0.43), (-0.22, 0.18, -0.4)], 0.014, SCHWARZ, 4), rohr([(-0.32, 0.17, -0.6), (-0.26, 0.17, -0.64), (-0.18, 0.15, -0.62)], 0.012, MUND, 4), rohr([(0.08, 0, -0.06), (0.14, 0.02, 0.0), (0, 0, 0)], 0.012, SCHWARZ, 4)]
o += [dreh([(0.0, 0.16), (0.03, 0.14), (0.12, 0), (0, 0)], BLAU, 7, loc=(0.05, 0, -0.06), rot=(0, 0.5, 0)), stern(0.1, 0.03, (0.16, 0, -0.42), GM), stern(0.07, 0.02, (0.02, 0, -0.62), GM)]
fertig(o, "DingMond")

# ---- 14 Schneekugel (Winter): Sockel mit winzigem Camp, die Kuppel macht camp-seitig Glas
o = [dreh([(0, 0), (0.5, 0), (0.46, 0.2), (0.4, 0.26), (0, 0.26)], ROT, 12), dreh([(0.45, 0.1), (0.49, 0.1), (0.48, 0.16), (0.44, 0.16)], GOLD, 12), dreh([(0, 0.26), (0.38, 0.26), (0.24, 0.34), (0, 0.36)], EIS, 12)]
o += [box((0.2, 0.18, 0.14), (0.1, 0, 0.42), WL, 0.01), huelle([Vector(p) for p in ((-0.03, 0.13, 0.48), (0.23, 0.13, 0.48), (-0.03, -0.13, 0.48), (0.23, -0.13, 0.48), (0.1, 0.13, 0.62), (0.1, -0.13, 0.62))], EIS), box((0.05, 0.02, 0.08), (0.1, 0.095, 0.39), GLUT), cyl(0.022, 0.1, (-0.17, 0, 0.38), RINDE, 5), cyl(0.11, 0.16, (-0.17, 0, 0.48), LAUB, 7, r2=0.05), cyl(0.08, 0.16, (-0.17, 0, 0.6), LAUB, 7, r2=0.0), kugel((-0.03, 0.17, 0.36), 0.05, EIS), kugel((-0.03, 0.17, 0.44), 0.035, EIS)]
fertig(o, "DingKugel")

# ---- Fester Platz: runde Steinplatte mit Blumenkranz
o = [dreh([(0, 0), (0.95, 0), (0.92, 0.12), (0.78, 0.15), (0, 0.15)], STEIN2, 14), dreh([(0.78, 0.14), (0.86, 0.14), (0.84, 0.17), (0.78, 0.17)], STEIN, 14)]
for i in range(9):
    a = -pi / 2 + (i - 4) * 0.42; x, y = math.cos(a) * 1.08, math.sin(a) * 1.08
    o += [blatt((x, y, 0), (math.cos(a + k), math.sin(a + k), 0.9), 0.3, 0.1, LAUB if k > 1 else LAUB2, teile=2) for k in (0, 2, 4)] + bluete(x, y, 0.26, (ROSA, GELB, WEISS, LILA)[i % 4], 0.085)
fertig(o, "Schmuckplatz")

# ---- Dorf: Wäscheleine, Blumenkasten, Gartenbank mit Kissen
o = []
for s in (-1, 1): o += [cyl(0.055, 1.9, (s * 1.5, 0, 0.95), WD, 6), box((0.08, 0.6, 0.08), (s * 1.5, 0, 1.8), WD)]
for y in (-0.22, 0.22): o.append(rohr([(-1.5, y, 1.84), (0, y, 1.72), (1.5, y, 1.84)], 0.012, WEISS, 3))
def laken(x, y, b, h, m, z=1.74): return [box((b, 0.03, h), (x, y, z - h / 2), m, rot=(0.05, 0, 0.04))]
o += laken(-1.05, 0.22, 0.5, 0.62, ROT) + laken(-0.42, 0.22, 0.36, 0.5, WEISS) + laken(0.2, 0.22, 0.6, 0.7, BLAU) + laken(0.9, 0.22, 0.4, 0.4, GELB) + laken(-0.7, -0.22, 0.8, 0.8, WEISS) + laken(0.5, -0.22, 0.45, 0.55, GRUEN)
o += [keil((0.16, 0.05, 0.36), (1.15 + 0.2 * i, -0.22, 1.6), (ROT, GELB)[i], (0.8, 1)) for i in range(2)]
o += [box((0.5, 0.36, 0.26), (0.9, 0.55, 0.13), WL, 0.02), kugel((0.8, 0.55, 0.3), 0.14, WEISS), kugel((1.0, 0.55, 0.28), 0.13, BLAU)]
fertig(o, "Waescheleine")
o = [box((1.7, 0.42, 0.34), (0, 0, 0.2), WL, 0.02), box((1.78, 0.5, 0.07), (0, 0, 0.36), WD, 0.01), box((1.6, 0.34, 0.03), (0, 0, 0.385), ERDE)]
for i in range(8):
    x = -0.7 + i * 0.2; y = 0.08 * (-1) ** i; h = 0.62 + 0.07 * math.sin(i * 2.2); o += bluete(x, y, h, (ROT, GELB, ROSA, WEISS)[i % 4], 0.1) + [rohr([(x, y, 0.38), (x, y, h)], 0.014, LAUB, 3), blatt((x, y, 0.4), (math.cos(i * 2), math.sin(i * 2), 0.8), 0.26, 0.12, LAUB2, teile=2)]
fertig(o, "Blumenkasten")
o = [box((1.7, 0.16, 0.07), (0, -0.06 + 0.19 * i, 0.46), WL, 0.012) for i in range(3)] + [box((1.7, 0.06, 0.17), (0, -0.2 - 0.03 * i, 0.68 + 0.21 * i), WL, 0.012, rot=(-0.15, 0, 0)) for i in range(2)]
for s in (-1, 1): o += [box((0.1, 0.5, 0.1), (s * 0.7, 0.1, 0.38), WD), box((0.1, 0.1, 0.42), (s * 0.7, 0.3, 0.21), WD), box((0.1, 0.1, 1.0), (s * 0.7, -0.19, 0.5), WD, rot=(-0.12 * -1, 0, 0)), box((0.1, 0.52, 0.07), (s * 0.82, 0.08, 0.7), WL, 0.01), box((0.08, 0.08, 0.3), (s * 0.82, 0.3, 0.55), WD)]
o += [box((0.42, 0.12, 0.38), (-0.5, -0.06, 0.68), ROT, 0.04, rot=(-0.25, 0, 0)), box((0.38, 0.12, 0.34), (0.48, -0.06, 0.66), GELB, 0.04, rot=(-0.25, 0.1, 0))]
fertig(o, "Gartenbank")

# ---- Fest-Deko für die Laternen (ein Modell je Fest, hängt oder steht am Mast) und Sachen zum Mitmachen
o = [kuerbis(0.3, 0)] + fratze(0.3, 0, 0.285, GLUT) + [rohr([(0, 0, 0.38), (0.03, 0, 0.48)], [0.04, 0.03], LAUB, 5)]
fertig(o, "FestKuerbis")
o = [dreh([(0, -0.62), (0.1, -0.62), (0.27, -0.42), (0.3, -0.28), (0.24, -0.12), (0.1, 0), (0, 0)], PAPIER, 10, wob=lambda a, z: 1.0), dreh([(0.09, -0.02), (0.11, -0.02), (0.11, 0.03), (0.09, 0.03)], WD, 8), dreh([(0.09, -0.66), (0.11, -0.66), (0.11, -0.61), (0.09, -0.61)], WD, 8), rohr([(0, 0, 0.02), (0, 0, 0.16)], 0.01, WD, 3)] + [rohr([(0.04 * k, 0, -0.65), (0.05 * k, 0, -0.85)], 0.012, GELB, 3) for k in (-1, 0, 1)]
fertig(o, "FestLampion")
o = [rohr([(0, 0, 0), (0.03, 0, 0.6), (0, 0.03, 1.15)], 0.028, LAUB, 5), cyl(0.13, 0.05, (0, 0.06, 1.2), WD, 9, (pi / 2 - 0.25, 0, 0))] + [blatt((math.cos(a) * 0.1, 0.07, 1.2 + math.sin(a) * 0.1), (math.cos(a), 0.12, math.sin(a)), 0.2, 0.11, GELB, 0.0, 2) for a in [k * pi / 5.5 for k in range(11)]] + [blatt((0, 0, 0.4 + 0.25 * k), (s, 0.1, 0.4), 0.3, 0.17, LAUB2, teile=2) for k, s in ((0, 1), (1, -1))]
fertig(o, "FestBlume")
o = [kreis(0.3, 0.06, (0, 0, 0), LAUB, 12, 5)] + [kugel((math.cos(a) * 0.3, 0.06, math.sin(a) * 0.3), 0.045, m) for a, m in [(k * pi / 4, (ROT, GLUT)[k % 2]) for k in range(8)]] + [keil((0.14, 0.05, 0.12), (s * 0.08, 0.08, -0.32), ROT, (0.5, 1), rot=(0, s * 0.9, 0)) for s in (-1, 1)]
fertig(o, "FestKranz")
o = [dreh([(0, 0), (0.4, 0), (0.48, 0.36), (0.44, 0.36), (0, 0.3)], WL, 12), dreh([(0.42, 0.08), (0.44, 0.08), (0.455, 0.14), (0.435, 0.14)], BLECH, 12), dreh([(0.45, 0.26), (0.47, 0.26), (0.485, 0.32), (0.465, 0.32)], BLECH, 12)] + [knolle((math.cos(k * 2.4) * 0.09 * math.sqrt(k), math.sin(k * 2.4) * 0.09 * math.sqrt(k), 0.45 - 0.014 * k), 0.12, 0.12, 0.13, (ROT, BLAU, GELB, ROSA)[k % 4], 8) for k in range(11)]
fertig(o, "BombenBottich")
fertig([knolle((0, 0, 0), 0.12, 0.12, 0.13, PAPIER, 8), keil((0.05, 0.05, 0.05), (0, 0, 0.14), PAPIER, (0.4, 0.4))], "Wasserbombe")
o = [knolle((0, 0, 0.4), 0.46, 0.44, 0.42, MEL, 12), knolle((0, 0, 1.02), 0.33, 0.32, 0.31, MEL, 11)] + [rohr([(math.cos(a) * 0.12, math.sin(a) * 0.12, 0.8), (math.cos(a) * 0.38, math.sin(a) * 0.37, 0.66), (math.cos(a) * 0.47, math.sin(a) * 0.45, 0.4), (math.cos(a) * 0.38, math.sin(a) * 0.37, 0.14), (math.cos(a) * 0.12, math.sin(a) * 0.12, 0.0)], [0.01, 0.035, 0.045, 0.035, 0.01], MELH, 4) for a in [k * pi / 4 + 0.2 for k in range(8)]]
o += [box((0.2, 0.05, 0.13), (s * 0.13, 0.3, 1.1), SCHWARZ, 0.02) for s in (-1, 1)] + [box((0.1, 0.04, 0.03), (0, 0.315, 1.12), SCHWARZ), huelle([Vector((x, y, z)) for x, y, z in ((-0.15, 0.28, 0.98), (0.15, 0.28, 0.98), (0, 0.3, 0.87), (-0.09, 0.33, 0.96), (0.09, 0.33, 0.96))], FLEISCH)] + [rohr([(s * 0.42, 0, 0.55), (s * 0.7, 0.05, 0.75), (s * 0.8, 0.05, 1.0)], [0.05, 0.03, 0.025], RINDE, 5) for s in (-1, 1)]
fertig(o, "MelonenMann")
o = [dreh([(0, 0), (0.5, 0.02), (0.52, 0.07), (0.2, 0.07), (0.17, 0.27), (0, 0.29)], GELB, 12), dreh([(0.19, 0.08), (0.215, 0.08), (0.2, 0.15), (0.18, 0.15)], ROT, 12)]
fertig(o, "MelonenHut")
o = [dreh([(0, 0), (0.24, 0), (0.24, 0.28), (0, 0.29)], SCHWARZ, 12), dreh([(0, -0.02), (0.38, -0.02), (0.38, 0.03), (0, 0.03)], SCHWARZ, 12), dreh([(0.235, 0.05), (0.25, 0.05), (0.25, 0.11), (0.235, 0.11)], ROT, 12)]
fertig(o, "SchneeHut")
o = [knolle((0, 0, 0), 0.09, 0.09, 0.09, ROSA, 8), rohr([(-0.09, 0, 0), (-0.2, 0, 0.02)], [0.02, 0.06], GELB, 5), rohr([(0.09, 0, 0), (0.2, 0, -0.02)], [0.02, 0.06], GELB, 5)]
fertig(o, "Bonbon")
o = [rohr([(0, -0.25, -0.1), (0, 0.65, 0.28)], 0.022, WD, 5), rohr([(0, 0.62, 0.27), (0, 0.62, 0.14)], 0.008, SCHWARZ, 3)]
fertig(o, "UmzugStock")

bpy.ops.object.select_all(action='DESELECT')
for p in parts:
    p.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(M, "camp215.glb"), export_format='GLB', use_selection=True, export_apply=True, export_yup=True, export_texcoords=False)  # ohne UV: die Muster kommen triplanar
print("Dreiecke", sum(len(p.data.polygons) for p in parts), "Bytes", os.path.getsize(os.path.join(M, "camp215.glb")))
if len(sys.argv) > 1 and sys.argv[1]:
    for p in parts:
        render_icon(os.path.join(sys.argv[1], p.name + ".png"), [p], 220, cam_dir=(0.8, 1.7, 0.6))
# Kleine Bilder fürs Aufstell-Fenster (schmuckplatz.gd): python camp215.py "" bilder
if "bilder" in sys.argv:
    PAAR = {"zwerg": ("DingZwergAxt", (0, 0.22, 0.5), 0.6), "kaktus": ("DingKaktusTopf", (0, 0, -0.42), 0), "klo": ("DingKloDeckel", (0, -0.16, 0.52), 1.4), "opa": ("DingOpaKopf", (0, 0, 1.42), 0), "igel": ("DingIgelKopf", (0, 0, 0.74), 0), "huhn": ("DingHuhnRad", (0.24, 0, 1.66), 0), "affe": ("DingAffeWasser", (0, 0.3, 1.09), 0), "mond": ("DingMond", (0.1, 0, 1.76), 0)}
    HAUPT = {"kaktus": "DingKaktus", "mond": "DingMondMast"}
    da = {p.name: p for p in parts}
    for k in ("zwerg", "flamingo", "kaktus", "klo", "pilz", "opa", "affe", "stumpf", "huhn", "igel", "hai", "kuerbis", "mond", "kugel"):
        os_ = [da[HAUPT.get(k, "Ding" + k.capitalize())]]
        if k in PAAR:
            n, wo, rx = PAAR[k]
            da[n].location = wo; da[n].rotation_euler = (rx, 0, 0); os_.append(da[n])
        bpy.context.view_layer.update()
        render_icon(os.path.join(os.path.dirname(__file__), "..", "icons", "sm_%s.png" % k), os_, 96, cam_dir=(0.8, 1.7, 0.6))
