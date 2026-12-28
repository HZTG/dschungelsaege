# Update 198: Wander-Stempel an den geheimen Orten (wanderstempel.gd): Stempel-Pult mit offenem Buch, Maus Mila, Wanderstab in drei Stufen.
# Blender: z oben, Vorderseite +Y (= Godot -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
from figur_kit import glied, kugel
M = os.path.join(os.path.dirname(__file__), "..", "models")
VOR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ""
pi = math.pi
WL = mat("WoodLight", (0.8, 0.58, 0.35)); WM = mat("WoodMid", (0.64, 0.43, 0.25)); WD = mat("WoodDark", (0.42, 0.27, 0.15)); RINDE = mat("Bark", (0.43, 0.29, 0.18)); STIRN = mat("Stirnholz", (0.87, 0.67, 0.42))
PAP = mat("Papier", (0.96, 0.9, 0.74)); ROT = mat("LackRot", (0.83, 0.24, 0.18)); GOLD = mat("Gold", (0.95, 0.74, 0.25), 0.4, 0.4); SILBER = mat("SilberHell", (0.82, 0.85, 0.9), 0.4, 0.35); MOOS = mat("Moos", (0.36, 0.55, 0.2)); SCHW = mat("TuerDunkel", (0.13, 0.08, 0.05)); LICHT = mat("LampeGlow", (1.0, 0.86, 0.5), emit=(1.0, 0.72, 0.3))
MG = mat("FellMaus", (0.7, 0.56, 0.45)); MH = mat("FellHell", (0.95, 0.86, 0.74)); OHR = mat("OhrRosa", (0.95, 0.66, 0.64)); BLAU = mat("WesteBlau", (0.25, 0.45, 0.72)); AUGE = mat("Pupil", (0.04, 0.03, 0.04)); AW = mat("EyeWhite", (0.97, 0.96, 0.93)); STROH = mat("Stroh", (0.92, 0.76, 0.38))
out = []
def N(s, name, origin=(0, 0, 0)): out.append(join(s, name, origin=origin))
# Stumpf mit Wurzeln, Pult, Buch, kleinem Pilz-Dach und Laterne
s = [cyl(0.44, 0.72, (0, 0, 0.36), RINDE, 11, r2=0.36), cyl(0.35, 0.03, (0, 0, 0.73), STIRN, 11), cyl(0.2, 0.012, (0, 0, 0.748), WL, 11)]
for k in range(6):
    a = k * pi / 3 + 0.3
    s.append(glied([(0.34 * math.cos(a), 0.34 * math.sin(a), 0.3), (0.5 * math.cos(a), 0.5 * math.sin(a), 0.08), (0.68 * math.cos(a), 0.68 * math.sin(a), 0.0)], [0.12, 0.09, 0.03], RINDE, 6))
s += [box((0.74, 0.5, 0.05), (0, 0.12, 0.83), WM, 0.015, rot=(-0.28, 0, 0)), box((0.64, 0.4, 0.05), (0, 0.12, 0.875), ROT, 0.01, rot=(-0.28, 0, 0))]
s += [box((0.29, 0.35, 0.03), (q * 0.15, 0.12, 0.905), PAP, 0.01, rot=(-0.28, q * 0.06, 0)) for q in (-1, 1)]
s += [box((0.09, 0.09, 1.5), (q * 0.62, -0.32, 0.75), WD, 0.02) for q in (-1, 1)] + [box((0.92, 0.95, 0.05), (q * 0.36, -0.12, 1.66), WL, 0.015, rot=(0, q * 0.38, 0)) for q in (-1, 1)] + [box((0.1, 1.0, 0.08), (0, -0.12, 1.84), WD, 0.02)]
s += [ico(0.09, (0.3, -0.5, 1.72), MOOS, 1, (1.4, 1, 0.4)), ico(0.11, (-0.4, 0.05, 1.7), MOOS, 1, (1.4, 1, 0.4)), cyl(0.012, 0.16, (0.62, 0.0, 1.5), WD, 5), box((0.07, 0.32, 0.05), (0.62, -0.16, 1.45), WD, 0.01), ico(0.075, (0.62, 0.0, 1.38), LICHT, 1)]
s += [prism([(0.3 * math.cos(pi * k / 8), 0.32 * math.sin(pi * k / 8)) for k in range(9)], 0.06, (0, 0.4, 0.06), SCHW, 0, plane='XZ'), ico(0.03, (0.14, 0.45, 0.2), GOLD, 1)]
N(s, "StempelPult")
# Maus Mila: Körper mit blauer Weste, Kopf mit Strohhut, zwei Arme (rechts der große Stempel)
s = [kugel((0, 0, 0.24), 0.17, MG, 1, 0.92, 1.25), kugel((0, 0.05, 0.23), 0.145, MH, 0.85, 0.92, 1.1), cyl(0.176, 0.2, (0, -0.01, 0.27), BLAU, 12, r2=0.14), ico(0.02, (0, 0.17, 0.27), GOLD, 1), ico(0.02, (0, 0.165, 0.21), GOLD, 1)]
s += [kugel((q * 0.09, 0.07, 0.035), 0.06, MH, 0.85, 1.5, 0.6) for q in (-1, 1)] + [glied([(0, -0.15, 0.12), (0.06, -0.34, 0.08), (0.2, -0.42, 0.2), (0.26, -0.36, 0.36)], [0.03, 0.026, 0.02, 0.012], OHR, 6)]
N(s, "MilaKoerper")
s = [kugel((0, 0.02, 0.56), 0.17, MG, 1.02, 0.98, 0.92), kugel((0, 0.15, 0.51), 0.08, MH, 0.95, 1.2, 0.8), ico(0.03, (0, 0.255, 0.53), OHR, 2)]
for q in (-1, 1):
    s += [kugel((q * 0.17, -0.02, 0.7), 0.11, MG, 1, 0.35, 1.05), kugel((q * 0.17, 0.012, 0.7), 0.08, OHR, 1, 0.3, 1.05), ico(0.045, (q * 0.075, 0.145, 0.59), AW, 2, (1, 0.7, 1.15)), ico(0.034, (q * 0.073, 0.172, 0.59), AUGE, 2, (0.9, 0.55, 1.05)), ico(0.012, (q * 0.073 + 0.012, 0.19, 0.605), AW, 1), ico(0.03, (q * 0.125, 0.14, 0.515), OHR, 1, (1, 0.5, 0.7))]
    s += [glied([(q * 0.04, 0.21, 0.51), (q * 0.17, 0.21, 0.52 + 0.02)], [0.004, 0.002], AW, 4)]
s += [cyl(0.19, 0.02, (0, 0.0, 0.715), STROH, 14), cyl(0.11, 0.09, (0, 0.0, 0.76), STROH, 12, r2=0.09), cyl(0.112, 0.03, (0, 0.0, 0.735), ROT, 12)]
N(s, "MilaKopf", (0, 0, 0.42))
N([glied([(-0.13, 0.0, 0.36), (-0.2, 0.1, 0.27), (-0.15, 0.18, 0.24)], [0.045, 0.04, 0.03], MG, 7), kugel((-0.145, 0.19, 0.24), 0.035, MH)], "MilaArmL", (-0.13, 0, 0.36))
N([glied([(0.13, 0.0, 0.36), (0.2, 0.1, 0.3), (0.17, 0.2, 0.3)], [0.045, 0.04, 0.03], MG, 7), kugel((0.17, 0.21, 0.3), 0.035, MH), cyl(0.03, 0.2, (0.17, 0.22, 0.31), WL, 8), ico(0.045, (0.17, 0.22, 0.42), ROT, 2), box((0.13, 0.13, 0.07), (0.17, 0.22, 0.19), WM, 0.015), box((0.115, 0.115, 0.02), (0.17, 0.22, 0.147), ROT, 0.005)], "MilaArmR", (0.13, 0, 0.36))
# Wanderstab am Rucksack: Stufe 1 mit Glöckchen, 2 mit Plaketten und Band, 3 mit goldener Spitze und Stern
def stab(n):
    s = [glied([(0, 0, 0), (0.015, 0, 0.5), (-0.01, 0, 1.0), (0.01, 0, 1.34), (-0.05, 0, 1.44), (-0.11, 0, 1.38)], [0.026, 0.03, 0.03, 0.028, 0.026, 0.02], WL if n < 3 else GOLD, 8), cyl(0.03, 0.07, (0, 0, 0.03), EIS, 8), cyl(0.037, 0.12, (-0.002, 0, 0.92), ROT, 9), cyl(0.045, 0.05, (-0.11, 0, 1.3), GOLD, 9, r2=0.02), ico(0.016, (-0.11, 0, 1.26), GOLD, 1)]
    if n >= 2:
        for k, (z, m) in enumerate(((0.35, SILBER), (0.52, ROT), (0.7, MOOS), (1.12, BLAU))):
            s.append(box((0.05, 0.05, 0.1), (0.012 - z * 0.01, 0.018, z), m, 0.012))
        s += [prism([(0, 0), (0.05, 0.02), (0.06, -0.2), (0.02, -0.16)], 0.012, (0.01, 0.02, 1.2), BLAU, 0, plane='XZ')]
    if n >= 3:
        p = []
        for k in range(10):
            a = pi / 2 + k * pi / 5; q = 0.1 if k % 2 == 0 else 0.045
            p.append((q * math.cos(a), q * math.sin(a)))
        s += [prism(p, 0.04, (0.02, 0, 1.52), LICHT, 0.006, plane='XZ')]
    return s
EIS = mat("Eisen", (0.35, 0.34, 0.36), 0.5, 0.5)
for n in (1, 2, 3): N(stab(n), "Wanderstab%d" % n)
export(os.path.join(M, "stempel.glb"), out)
if VOR:
    os.makedirs(VOR, exist_ok=True)
    d = {o.name: o for o in out}
    render_icon(os.path.join(VOR, "Mila.png"), [d[x] for x in ("MilaKoerper", "MilaKopf", "MilaArmL", "MilaArmR")], 300, (0.6, 1.6, 0.4))
    for x in ("StempelPult", "Wanderstab1", "Wanderstab2", "Wanderstab3"): render_icon(os.path.join(VOR, x + ".png"), [d[x]], 300, (0.6, 1.6, 0.6))
