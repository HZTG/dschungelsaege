# Update 169 Spaß zusammen: Mikrofon-Podest, Noten-Kelle der Frösche, Bowlingbahn mit Fass und Stamm, Anzeigetafel,
# zwei Stapel-Gestelle, Kasten für geheime Aufträge, Umschlag, Tau-Pfosten und Tau-Schleife.
# Blender: z oben, Vorderseite +Y (= Godot -Z).
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
VOR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ""
rnd = random.Random(169)
pi = math.pi
WL = mat("WoodLight", (0.8, 0.58, 0.35)); WM = mat("WoodMid", (0.64, 0.43, 0.25)); WD = mat("WoodDark", (0.42, 0.27, 0.15))
RINDE = mat("Bark", (0.43, 0.29, 0.18)); STIRN = mat("Stirnholz", (0.87, 0.67, 0.42)); RING = mat("StirnholzDunkel", (0.68, 0.46, 0.26))
ROT = mat("StoffRot", (0.83, 0.24, 0.18)); BLAU = mat("StoffBlau", (0.2, 0.42, 0.78)); WEISS = mat("LackWeiss", (0.95, 0.92, 0.84)); LROT = mat("LackRot", (0.83, 0.24, 0.18))
EISEN = mat("Eisen", (0.35, 0.34, 0.36), 0.5, 0.5); GOLD = mat("Gold", (0.95, 0.74, 0.25), 0.4, 0.4); LAMPE = mat("LampeGlow", (1.0, 0.86, 0.5), emit=(1.0, 0.75, 0.35))
TAU = mat("Strick", (0.8, 0.66, 0.42)); PAP = mat("Papier", (0.95, 0.88, 0.7)); HEU = mat("Stroh", (0.88, 0.72, 0.34)); TAFEL = mat("TafelDunkel", (0.2, 0.26, 0.22)); DACH = mat("Dach", (0.7, 0.32, 0.22))
out = []
def N(s, name): out.append(join(s, name))
def pfosten(x, y, h, r=0.09, m=WD): return [cyl(r, h, (x, y, h / 2), m, 7, r2=r * 0.85), cyl(r * 1.25, 0.06, (x, y, h + 0.02), WM, 7)]

# Mikrofon-Podest mit Lämpchen
s = [cyl(0.8, 0.14, (0, 0, 0.07), WD, 12), cyl(0.74, 0.05, (0, 0, 0.155), WL, 12)]
for i in range(-3, 4): s.append(box((0.012, 1.42 * math.cos(i * 0.21 / 0.74), 0.012), (i * 0.21, 0, 0.18), WD))
for i in range(9): s.append(ico(0.045, (0.8 * math.cos(i * 2 * pi / 9), 0.8 * math.sin(i * 2 * pi / 9), 0.1), LAMPE))
N(s, "MikroPodest")
# Kelle für die Froschnoten: rundes Brett, Zahl kommt im Spiel davor (y 0,05)
s = [cyl(0.3, 0.05, (0, 0, 0.72), LROT, 10, (pi / 2, 0, 0)), cyl(0.25, 0.065, (0, 0, 0.72), WEISS, 10, (pi / 2, 0, 0)), cyl(0.028, 0.5, (0, 0, 0.22), WM, 6)]
N(s, "NotenKelle")
# Bowlingbahn: Laufbahn 2,6 breit, Rinnen, runde Banden, Strohballen hinten. Wurfstelle +Y
s = [box((3.7, 16.4, 0.08), (0, 0, 0.04), WD)]
for i in range(8): s.append(box((0.315, 16.2, 0.06), (-1.1375 + i * 0.325, 0, 0.1), (WL, WM)[i % 2], 0.012))
for q in (-1, 1):
    for k in range(4):
        s.append(cyl(0.17, 4.05, (q * 1.76, -6.1 + k * 4.08, 0.2), RINDE, 8, (pi / 2, 0, 0)))
        s.append(cyl(0.15, 4.1, (q * 1.76, -6.1 + k * 4.08, 0.2), STIRN, 8, (pi / 2, 0, 0)))
    s += pfosten(q * 1.78, -8.05, 1.5)
s += [box((2.6, 0.1, 0.07), (0, 5.6, 0.105), LROT)]
for i in range(5): s.append(prism([(-0.09, 0), (0.09, 0), (0, 0.3)], 0.01, (-0.9 + i * 0.45, 2.4 - abs(i - 2) * -0.35, 0.136), LROT, plane='XY') if False else box((0.09, 0.3, 0.012), (-0.9 + i * 0.45, 2.6 + 0.35 * (2 - abs(i - 2)), 0.132), LROT, taper=(0.2, 1)))
for i in range(3):
    s.append(box((1.12, 0.6, 0.62), (-1.17 + i * 1.17, -7.86, 0.4), HEU, 0.06))
    for d in (-0.25, 0.25): s.append(box((0.05, 0.63, 0.65), (-1.17 + i * 1.17 + d, -7.86, 0.4), TAU))
for i in range(2): s.append(box((1.12, 0.55, 0.55), (-0.6 + i * 1.2, -7.88, 0.98), HEU, 0.06))
N(s, "Bowlingbahn")
# Fass als Kegel
s = []
prof = [(0.2, 0), (0.255, 0.2), (0.275, 0.42), (0.255, 0.64), (0.2, 0.84)]
for i in range(4):
    a, b = prof[i], prof[i + 1]
    s.append(cyl(a[0], b[1] - a[1], (0, 0, (a[1] + b[1]) / 2), (WM, WL, WL, WM)[i], 10, r2=b[0]))
for z, r in ((0.1, 0.24), (0.74, 0.24)): s.append(cyl(r, 0.055, (0, 0, z), EISEN, 10))
s += [cyl(0.284, 0.12, (0, 0, 0.42), LROT, 10), cyl(0.282, 0.2, (0, 0, 0.42), WEISS, 10), cyl(0.17, 0.02, (0, 0, 0.84), WD, 10)]
N(s, "BowlingFass")
# Der runde Stamm, Achse quer (X)
s = [cyl(0.36, 0.94, (0, 0, 0), RINDE, 11, (0, pi / 2, 0))]
for q in (-1, 1):
    s += [cyl(0.335, 0.03, (q * 0.475, 0, 0), STIRN, 11, (0, pi / 2, 0)), cyl(0.22, 0.012, (q * 0.49, 0, 0), RING, 11, (0, pi / 2, 0)), cyl(0.18, 0.014, (q * 0.4905, 0, 0), STIRN, 11, (0, pi / 2, 0)), cyl(0.06, 0.016, (q * 0.491, 0, 0), RING, 8, (0, pi / 2, 0))]
    s.append(cyl(0.372, 0.09, (q * 0.3, 0, 0), LROT, 11, (0, pi / 2, 0)))
N(s, "BowlingStamm")
# Anzeigetafel: Schrift auf z 1,15 bis 2,15, y 0,07
s = pfosten(-1.2, 0, 2.35) + pfosten(1.2, 0, 2.35)
s += [box((2.3, 0.07, 1.15), (0, 0, 1.65), WM, 0.02), box((2.14, 0.08, 1.0), (0, 0.01, 1.65), TAFEL)]
for q in (-1, 1): s.append(box((2.9, 0.42, 0.07), (0, q * 0.17, 2.5), DACH, 0.02, rot=(-q * 0.5, 0, 0)))
N(s, "SpassTafel")
# Stapel-Gestelle mit Fahne
for name, st in (("StapelBlau", BLAU), ("StapelRot", ROT)):
    s = []
    for q in (-1, 1):
        for y in (-0.42, 0.42): s += [cyl(0.075, 1.9, (q * 1.42, y, 0.95), WD, 7), cyl(0.09, 0.08, (q * 1.42, y, 1.92), st, 7)]
        s += [box((0.1, 0.95, 0.12), (q * 1.42, 0, 1.45), WM, 0.015), box((0.12, 1.0, 0.12), (q * 0.8, 0, 0.06), WD, 0.015)]
    s += [cyl(0.05, 3.3, (-1.42, -0.62, 1.65), WM, 7), ico(0.09, (-1.42, -0.62, 3.34), GOLD), box((1.0, 0.03, 0.62), (-0.9, -0.62, 2.9), st), box((0.98, 0.034, 0.1), (-0.9, -0.62, 2.9), WEISS)]
    N(s, name)
# Kasten für geheime Aufträge
s = [cyl(0.14, 0.75, (0, 0, 0.37), RINDE, 8), box((0.86, 0.6, 0.62), (0, 0, 1.03), WM, 0.03), box((0.5, 0.03, 0.06), (0, 0.3, 1.2), WD), box((0.9, 0.64, 0.06), (0, 0, 0.75), WD, 0.02)]
for q in (-1, 1):
    s.append(box((1.0, 0.44, 0.07), (0, q * 0.17, 1.47), LROT, 0.02, rot=(-q * 0.52, 0, 0)))
    s.append(box((0.06, 0.63, 0.64), (q * 0.36, 0, 1.03), EISEN, 0.01))
s += [box((0.16, 0.08, 0.15), (0, 0.33, 0.9), GOLD, 0.02), cyl(0.055, 0.04, (0, 0.33, 0.99), EISEN, 8, (pi / 2, 0, 0)), box((0.3, 0.02, 0.2), (0.08, 0.32, 1.28), PAP, rot=(0, 0.2, 0))]
N(s, "GeheimKasten")
s = [box((0.44, 0.03, 0.3), (0, 0, 0), PAP, 0.01), box((0.24, 0.012, 0.012), (-0.1, 0.018, 0.06), WM, rot=(0, 0.6, 0)), box((0.24, 0.012, 0.012), (0.1, 0.018, 0.06), WM, rot=(0, -0.6, 0)), cyl(0.05, 0.03, (0, 0.02, -0.01), LROT, 9, (pi / 2, 0, 0))]
N(s, "Umschlag")
# Tauziehen
for name, st in (("TauPfostenRot", ROT), ("TauPfostenBlau", BLAU)):
    s = [cyl(0.13, 1.1, (0, 0, 0.55), RINDE, 8), cyl(0.14, 0.05, (0, 0, 1.12), STIRN, 8), cyl(0.15, 0.1, (0, 0, 0.8), TAU, 8), cyl(0.03, 1.0, (0, 0, 1.6), WM, 6), box((0.52, 0.025, 0.32), (0.27, 0, 1.9), st)]
    N(s, name)
s = [cyl(0.075, 0.16, (0, 0, 0), ROT, 8, (pi / 2, 0, 0)), box((0.36, 0.03, 0.16), (0.2, 0, 0.05), ROT, rot=(0, 0.25, 0), taper=(1, 1)), box((0.36, 0.03, 0.16), (-0.2, 0, 0.05), ROT, rot=(0, -0.25, 0)), box((0.09, 0.03, 0.42), (0.07, 0, -0.24), ROT, rot=(0, 0.15, 0)), box((0.09, 0.03, 0.42), (-0.07, 0, -0.24), ROT, rot=(0, -0.15, 0))]
N(s, "TauSchleife")
s = [cyl(0.045, 1.0, (0, 0, 0), TAU, 6, (pi / 2, 0, 0))]
for i in range(5): s.append(cyl(0.052, 0.05, (0, -0.4 + i * 0.2, 0), mat("StrickDunkel", (0.64, 0.5, 0.3)), 6, (pi / 2 - 0.35, 0, 0)))
N(s, "TauStueck")
export(os.path.join(M, "spass169.glb"), out)
if VOR:
    os.makedirs(VOR, exist_ok=True)
    for o in out: render_icon(os.path.join(VOR, o.name + ".png"), [o], 300, (0.9, 1.6, 0.7))
