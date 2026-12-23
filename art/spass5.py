# Update 168 Spaß zusammen, Teil 2: Kürbis-Fußball (Ball, Tor, Platz, Tafel, Karte), großer Fotorahmen, Malsachen an der Fahne,
# Schlitten, Rodelglocke, Rodeltor, Liftmast, Schneeblock, Burgfahnen und Schneebälle für die Winterinsel.
# Blender: z oben, Vorderseite +Y (= Godot -Z).
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
VOR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ""
rnd = random.Random(168)
pi = math.pi
WL = mat("WoodLight", (0.8, 0.58, 0.35)); WM = mat("WoodMid", (0.64, 0.43, 0.25)); WD = mat("WoodDark", (0.42, 0.27, 0.15))
ROT = mat("StoffRot", (0.83, 0.24, 0.18)); BLAU = mat("StoffBlau", (0.2, 0.42, 0.78)); WEISS = mat("LackWeiss", (0.95, 0.92, 0.84)); GELB = mat("LackGelb", (0.98, 0.8, 0.2))
EISEN = mat("Eisen", (0.35, 0.34, 0.36), 0.5, 0.5); GOLD = mat("Gold", (0.95, 0.74, 0.25), 0.4, 0.4)
TAU = mat("Strick", (0.8, 0.66, 0.42)); PAP = mat("Papier", (0.95, 0.88, 0.7)); TAFEL = mat("TafelDunkel", (0.2, 0.26, 0.22)); DACH = mat("Dach", (0.7, 0.32, 0.22))
KU = mat("Kuerbis", (0.95, 0.5, 0.12)); KD = mat("KuerbisDunkel", (0.84, 0.38, 0.08)); STIEL = mat("Stiel", (0.34, 0.5, 0.18)); SCHW = mat("Russ", (0.16, 0.1, 0.08))
RA = mat("RasenHell", (0.45, 0.68, 0.26)); RB = mat("RasenDunkel", (0.38, 0.6, 0.22)); NETZ = mat("Netz", (0.9, 0.88, 0.8))
SITZ = mat("SchlittenFarbe", (0.85, 0.25, 0.2)); SCHNEE = mat("SchneeWeiss", (0.88, 0.94, 1.0)); SCHATT = mat("SchneeBlau", (0.7, 0.82, 0.96)); LILA = mat("StoffLila", (0.55, 0.32, 0.7)); GRUEN = mat("StoffGruen", (0.3, 0.62, 0.3))
out = []
def N(s, name): out.append(join(s, name))
def pfosten(x, y, h, r=0.09, m=WD): return [cyl(r, h, (x, y, h / 2), m, 7, r2=r * 0.85), cyl(r * 1.25, 0.06, (x, y, h + 0.02), WM, 7)]

# Der Ball: dicker Kürbis mit Rippen und verdutztem Gesicht, Mitte im Ursprung
s = []
for i in range(9):
    a = i * 2 * pi / 9
    s.append(ico(0.27, (0.2 * math.cos(a), 0.2 * math.sin(a), 0), (KU, KD, KU)[i % 3], 2, (0.86, 0.86, 1.34)))
s += [cyl(0.07, 0.2, (0, 0, 0.4), STIEL, 6, (0.2, 0, 0), r2=0.045), cyl(0.15, 0.04, (0, 0, 0.345), STIEL, 7)]
for q in (-1, 1): s.append(cyl(0.075, 0.05, (q * 0.15, 0.415, 0.09), SCHW, 7, (pi / 2, 0, 0))); s.append(cyl(0.026, 0.06, (q * 0.15 + 0.02, 0.42, 0.115), WEISS, 6, (pi / 2, 0, 0)))
s.append(cyl(0.085, 0.05, (0, 0.44, -0.12), SCHW, 8, (pi / 2, 0, 0)))
N(s, "KuerbisBall")
# Tor: Öffnung nach +Y, 2,8 breit, 1,75 hoch
s = []
for q in (-1, 1):
    s += pfosten(q * 1.4, 0, 1.75, 0.09, WEISS)
    s.append(box((0.07, 0.07, 1.95), (q * 1.4, -0.42, 0.86), WM, rot=(-0.48, 0, 0)))
    s.append(box((0.07, 0.95, 0.07), (q * 1.4, -0.45, 0.05), WM))
s.append(cyl(0.085, 2.96, (0, 0, 1.75), WEISS, 7, (0, pi / 2, 0)))
s.append(box((2.86, 0.07, 0.07), (0, -0.9, 0.05), WM))
for i in range(13): s.append(box((0.02, 0.02, 1.9), (-1.3 + i * 2.6 / 12, -0.45, 0.88), NETZ, rot=(-0.48, 0, 0)))
for k in range(7): s.append(box((2.8, 0.02, 0.02), (0, -0.84 + k * 0.13, 0.14 + k * 0.252), NETZ))
N(s, "KuerbisTor")
# Platz 12 lang (X), 7,4 breit: Rasenstreifen, Linien, Mittelkreis
s = [box((12.5, 7.9, 0.04), (0, 0, 0.0), WM)]
for i in range(10): s.append(box((1.2, 7.4, 0.04), (-5.4 + i * 1.2, 0, 0.012), (RA, RB)[i % 2]))
for y in (-3.6, 3.6): s.append(box((11.8, 0.09, 0.02), (0, y, 0.032), WEISS))
for x in (-5.85, 0, 5.85): s.append(box((0.09, 7.2, 0.02), (x, 0, 0.032), WEISS))
for i in range(20):
    a = i * 2 * pi / 20
    s.append(box((0.09, 0.4, 0.02), (1.25 * math.cos(a), 1.25 * math.sin(a), 0.033), WEISS, rot=(0, 0, a)))
for q in (-1, 1):
    s += [box((0.09, 4.0, 0.02), (q * 4.5, 0, 0.032), WEISS)] + [box((1.35, 0.09, 0.02), (q * 5.17, y, 0.032), WEISS) for y in (-2, 2)]
for q in (-1, 1):
    for p in (-1, 1):
        s += [cyl(0.035, 1.0, (q * 6.05, p * 3.78, 0.5), WL, 6), prism([(0, 0.98), (0, 0.66), (0.36 * -q, 0.82)], 0.03, (q * 6.05, p * 3.78, 0), (BLAU if q < 0 else ROT), plane='XZ')]
N(s, "KuerbisPlatz")
# Tafel mit Dach, Schrift auf z 1,1 bis 2,0 bei y 0,08
s = pfosten(-0.95, 0, 2.2) + pfosten(0.95, 0, 2.2)
s += [box((1.8, 0.08, 1.1), (0, 0, 1.55), TAFEL), box((2.0, 0.12, 0.09), (0, 0, 2.12), WM), box((2.0, 0.12, 0.09), (0, 0, 0.98), WM)]
for q in (-1, 1): s.append(box((2.3, 0.42, 0.06), (0, q * 0.17, 2.36), DACH, rot=(-q * 0.5, 0, 0)))
N(s, "KuerbisTafel")
N([box((0.2, 0.02, 0.28), (0, 0, 0.14), GELB)], "KarteGelb")
# Großer Rahmen fürs beste Bild: Bild 3,2 x 1,8 vor z 2,5 bei y 0,1, Tafel darunter z 1,25
s = pfosten(-2.0, 0, 3.7, 0.13) + pfosten(2.0, 0, 3.7, 0.13)
s += [box((3.7, 0.1, 2.2), (0, 0, 2.55), WD), box((3.3, 0.04, 1.9), (0, 0.055, 2.55), PAP)]
for z in (1.55, 3.55): s.append(box((3.75, 0.2, 0.17), (0, 0.04, z), GOLD, 0.03))
for x in (-1.78, 1.78): s.append(box((0.17, 0.2, 2.17), (x, 0.04, 2.55), GOLD, 0.03))
for q in (-1, 1):
    for z in (1.55, 3.55): s.append(ico(0.17, (q * 1.78, 0.08, z), GOLD))
s += [box((3.3, 0.09, 0.62), (0, 0.02, 1.12), WL, 0.02), box((3.42, 0.07, 0.72), (0, -0.01, 1.12), WD, 0.02)]
for q in (-1, 1): s.append(box((4.6, 0.62, 0.08), (0, q * 0.26, 3.94), DACH, rot=(-q * 0.5, 0, 0)))
s.append(box((4.7, 0.14, 0.1), (0, 0, 4.12), WM))
for i in range(5):
    a = pi / 2 + i * 2 * pi / 5
    s.append(prism([(0.34 * math.cos(a), 0.34 * math.sin(a)), (0.13 * math.cos(a + pi / 5), 0.13 * math.sin(a + pi / 5)), (0, 0), (0.13 * math.cos(a - pi / 5), 0.13 * math.sin(a - pi / 5))], 0.1, (0, 0.5, 4.05), GOLD, plane='XZ'))
N(s, "FotoRahmen")
# Eimer, Pinsel und ein Lappen, stehen am Fuß vom Fahnenmast
s = []
for i, (x, y, m) in enumerate(((-0.35, 0.05, ROT), (0.02, 0.3, BLAU), (0.36, 0.0, GELB))):
    s += [cyl(0.15, 0.28, (x, y, 0.14), EISEN, 9, r2=0.18), cyl(0.165, 0.03, (x, y, 0.27), m, 9), cyl(0.188, 0.03, (x, y, 0.2), m, 9)]
s += [cyl(0.025, 0.62, (0.4, 0.02, 0.5), WL, 6, (0.25, 0.3, 0)), box((0.13, 0.05, 0.16), (0.31, 0.1, 0.2), WM, rot=(0.25, 0.3, 0)), box((0.5, 0.4, 0.015), (-0.05, -0.35, 0.012), PAP, rot=(0, 0, 0.3))]
for x, y, m in ((-0.15, -0.3, ROT), (0.05, -0.4, BLAU), (0.0, -0.25, GELB)): s.append(cyl(0.05, 0.02, (x, y, 0.02), m, 7))
N(s, "MalSachen")
# Schlitten, 1,5 lang, fährt nach +Y; Sitz in eigener Farbe (SchlittenFarbe wird im Spiel gefärbt)
s = []
for q in (-1, 1):
    s.append(box((0.07, 1.35, 0.06), (q * 0.27, -0.06, 0.04), EISEN))
    s.append(box((0.07, 0.34, 0.06), (q * 0.27, 0.72, 0.15), EISEN, rot=(0.72, 0, 0)))
    s.append(box((0.07, 0.07, 0.3), (q * 0.27, 0.8, 0.4), WD, rot=(0.25, 0, 0)))
    for y in (-0.5, 0.0, 0.45): s.append(box((0.07, 0.09, 0.24), (q * 0.27, y, 0.18), WD))
for i in range(4): s.append(box((0.155, 1.3, 0.05), (-0.255 + i * 0.17, -0.05, 0.32), (WL, SITZ)[i % 2], 0.01))
s += [box((0.7, 0.08, 0.07), (0, 0.76, 0.53), SITZ, 0.02), box((0.64, 0.08, 0.2), (0, -0.66, 0.42), SITZ, 0.02)]
for q in (-1, 1): s.append(box((0.025, 0.7, 0.025), (q * 0.22, 0.5, 0.47), TAU, rot=(0.18, 0, 0)))
N(s, "Schlitten")
s = [cyl(0.32, 0.4, (0, 0, 0.05), GOLD, 9, r2=0.16), cyl(0.37, 0.07, (0, 0, -0.15), GOLD, 9), ico(0.1, (0, 0, -0.22), EISEN), cyl(0.05, 0.12, (0, 0, 0.3), GOLD, 6)]
for q in (-1, 1): s.append(prism([(0, 0), (q * 0.32, 0.2), (q * 0.32, -0.12)], 0.09, (0, 0, 0.36), ROT, plane='XZ'))
N(s, "RodelGlocke")
# Tor über der Rodelbahn, innen 6,4 breit, Schild bei z 4,1, Schrift y 0,12
s = []
for q in (-1, 1):
    s += pfosten(q * 3.4, 0, 4.7, 0.19)
    for z in (0.7, 1.4, 2.1, 2.8, 3.5): s.append(cyl(0.2, 0.2, (q * 3.4, 0, z), ROT, 8))
    s.append(ico(0.34, (q * 3.4, 0, 4.85), SCHNEE, 1, (1, 1, 0.6)))
s += [box((6.9, 0.16, 0.95), (0, 0, 4.1), WL, 0.03), box((7.1, 0.12, 0.12), (0, 0, 4.62), WD), box((7.1, 0.12, 0.12), (0, 0, 3.58), WD), box((6.8, 0.3, 0.12), (0, 0, 4.74), SCHNEE, 0.05)]
for i in range(12): s.append(prism([(-0.22, 0), (0.22, 0), (0, -0.42)], 0.03, (-3.05 + i * 0.555, 0, 3.52), (ROT, GELB, BLAU, GRUEN)[i % 4], plane='XZ'))
N(s, "RodelTor")
s = pfosten(0, 0, 3.4, 0.14) + [box((1.5, 0.14, 0.14), (0, 0, 3.3), WD), cyl(0.26, 0.09, (-0.62, 0, 3.06), EISEN, 10, (pi / 2, 0, 0)), cyl(0.26, 0.09, (0.62, 0, 3.06), EISEN, 10, (pi / 2, 0, 0)), box((1.5, 0.3, 0.1), (0, 0, 3.42), SCHNEE, 0.04)]
N(s, "LiftMast")
# Schneeblock 1,2 x 0,6 x 0,5, unten auf z 0
N([box((1.18, 0.58, 0.49), (0, 0, 0.245), SCHNEE, 0.07), box((1.0, 0.6, 0.12), (0, 0, 0.12), SCHATT, 0.03)], "SchneeBlock")
for nm, m in (("BurgBlau", BLAU), ("BurgRot", ROT)):
    s = [cyl(0.75, 1.5, (0, 0, 0.75), SCHNEE, 10, r2=0.66), cyl(0.8, 0.25, (0, 0, 0.12), SCHATT, 10), cyl(0.78, 0.2, (0, 0, 1.5), SCHNEE, 10)]
    for i in range(6): s.append(box((0.3, 0.3, 0.3), (0.62 * math.cos(i * pi / 3), 0.62 * math.sin(i * pi / 3), 1.72), SCHNEE, 0.04, rot=(0, 0, i * pi / 3)))
    s += [cyl(0.05, 2.4, (0, 0, 2.7), WD, 6), ico(0.09, (0, 0, 3.95), GOLD), prism([(0.04, 3.8), (0.04, 2.95), (1.25, 3.05), (0.95, 3.38), (1.25, 3.72)], 0.05, (0, 0, 0), m, plane='XZ')]
    N(s, nm)
s = []
for r, n, z in ((0.34, 6, 0.13), (0.16, 3, 0.33), (0, 1, 0.52)):
    for i in range(n): s.append(ico(0.16, (r * math.cos(i * 2 * pi / n), r * math.sin(i * 2 * pi / n), z), (SCHNEE, SCHATT)[(i + n) % 3 == 0], 1))
N(s, "SchneeballHaufen")
N([ico(0.17, (0, 0, 0), SCHNEE, 1)], "Schneeball")
export(os.path.join(M, "spass5.glb"), out)
