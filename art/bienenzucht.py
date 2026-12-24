# Update 170 Bienenwiese (Kästen, Blumen, Biene, Honig) und Zuchtgarten (Pflanztisch, Samen, sechs neue Baumsorten).
# Blender: z oben, Vorderseite +Y (= Godot -Z).
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from figur_kit import *
from wild_kit import dreh, rohr, kreis, blatt, stern
from mathutils import Vector
reset(); random.seed(170)
M = os.path.join(os.path.dirname(__file__), "..", "models")
pi, sin, cos, tau = math.pi, math.sin, math.cos, math.tau
AUGW = pm("EyeWhite"); PUP = pm("Pupil"); GOLD = pm("Gold")
WL = mat("WoodLight", (0.76, 0.54, 0.32)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23)); RI = mat("Bark", (0.45, 0.3, 0.18)); ST = mat("Stirnholz", (0.86, 0.68, 0.43))
STROH = mat("Stroh", (0.93, 0.76, 0.38)); STROH2 = mat("StrohDunkel", (0.8, 0.6, 0.27)); ERDE = mat("Erde", (0.36, 0.24, 0.14)); STEIN = mat("Stone", (0.62, 0.62, 0.58)); LAUB = mat("LeafGruen", (0.36, 0.62, 0.25)); LAUB2 = mat("LeafHell", (0.52, 0.74, 0.3))
HON = mat("HonigGold", (1.0, 0.66, 0.12), 0.0, 0.3); GLAS = mat("Glas", (0.86, 0.93, 0.95)); WACHS = mat("WabeGelb", (0.98, 0.8, 0.35))
F = {n: mat("Lack" + n, c) for n, c in (("Rot", (0.88, 0.32, 0.27)), ("Blau", (0.3, 0.58, 0.82)), ("Gelb", (0.98, 0.8, 0.3)), ("Weiss", (0.97, 0.95, 0.88)), ("Rosa", (0.97, 0.6, 0.72)), ("Lila", (0.68, 0.5, 0.88)), ("Tuerkis", (0.4, 0.78, 0.74)), ("Orange", (0.98, 0.6, 0.25)))}
DUNKEL = mat("PupilDunkel", (0.14, 0.09, 0.06))
parts = []
def P(o, n): parts.append(join(o, n))

# ---------------------------------------------------------------- Bienenkasten: bunter Kasten auf Beinen mit Strohkuppel
def kasten(n, a, b):
    k = [rohr([(x, y, 0), (x * 0.92, y * 0.92, 0.42)], 0.045, RI, 7) for x in (-0.34, 0.34) for y in (-0.28, 0.28)]
    k += [box((0.92, 0.8, 0.07), (0, 0, 0.44), WM, 0.02), box((0.78, 0.66, 0.36), (0, 0, 0.66), a, 0.03), box((0.84, 0.72, 0.06), (0, 0, 0.87), b, 0.02), box((0.78, 0.66, 0.3), (0, 0, 1.05), F["Weiss"], 0.03)]
    k += [box((0.4, 0.14, 0.03), (0, 0.4, 0.52), WL, 0.01), box((0.3, 0.02, 0.05), (0, 0.335, 0.56), DUNKEL)]
    k += [cyl(0.1, 0.02, (0, 0.335, 1.06), a, 6, rot=(pi / 2, 0, 0)), cyl(0.055, 0.03, (0, 0.335, 1.06), b, 6, rot=(pi / 2, 0, 0))]
    for s in (-1, 1): k += [box((0.05, 0.2, 0.05), (s * 0.41, 0, 1.08), WD, 0.01), cyl(0.05, 0.02, (s * 0.2, 0.335, 0.72), b, 6, rot=(pi / 2, 0, 0))]
    P(k, "Kasten%d" % n)
for i, (a, b) in enumerate((("Tuerkis", "Gelb"), ("Rot", "Weiss"), ("Blau", "Orange"), ("Lila", "Gelb"))): kasten(i, F[a], F[b])
k = []   # Deckel = Strohkuppel (hebt sich beim Ernten)
for i in range(6):
    z = i * 0.095; r = 0.47 * cos(i / 6.6 * pi / 2)
    k.append(dreh([(r * 0.9, z), (r, z + 0.05), (r * 0.88, z + 0.1)], STROH if i % 2 == 0 else STROH2, 14))
k += [kugel((0, 0, 0.6), 0.07, STROH), kreis(0.07, 0.02, (0, 0, 0.68), WD, 10, 5)]
P(k, "KastenDeckel")
P([rohr([(0, 0, 0), (0, 0, 0.5)], 0.05, RI, 7), box((0.5, 0.05, 0.3), (0, 0.05, 0.5), WL, 0.02), rohr([(-0.42, -0.3, 0), (-0.42, -0.3, 0.2)], 0.035, ST, 6), rohr([(0.42, -0.3, 0), (0.42, -0.3, 0.2)], 0.035, ST, 6), box((0.9, 0.7, 0.03), (0, -0.1, 0.02), ERDE, 0.01)], "KastenPflock")
P([box((0.34, 0.05, 0.05), (0, 0, 0.27), WL, 0.01), box((0.04, 0.05, 0.27), (-0.15, 0, 0.13), WL, 0.01), box((0.04, 0.05, 0.27), (0.15, 0, 0.13), WL, 0.01), box((0.27, 0.035, 0.22), (0, 0, 0.13), WACHS, 0.01)] + [cyl(0.03, 0.05, (-0.09 + 0.06 * i + (0.03 if j % 2 else 0), 0, 0.05 + 0.052 * j), HON, 6, rot=(pi / 2, 0, 0)) for i in range(3) for j in range(4)], "Wabe")
P([dreh([(0.0, 0.0), (0.09, 0.0), (0.115, 0.03), (0.115, 0.15), (0.08, 0.18)], HON, 12), dreh([(0.075, 0.175), (0.09, 0.18), (0.09, 0.215), (0.0, 0.22)], F["Rot"], 12), box((0.13, 0.01, 0.07), (0, 0.112, 0.09), F["Weiss"], 0.005)], "Honigglas")

# Biene, fliegt mit +Y voraus
PELZ = mat("FellBiene", (1.0, 0.78, 0.2)); STR = mat("FellStreif", (0.24, 0.15, 0.1))
k = [knolle((0, 0, 0), 0.075, 0.1, 0.075, PELZ, 10, 6), knolle((0, 0.105, 0.012), 0.058, 0.055, 0.056, PELZ, 9, 5), kugel((0, -0.115, 0), 0.02, STR)]
for y, r in ((-0.06, 0.066), (0.0, 0.078)): k.append(kreis(r, 0.009, (0, y, 0), STR, 12, 5))
for s in (-1, 1): k += [kugel((s * 0.032, 0.14, 0.03), 0.021, AUGW), kugel((s * 0.036, 0.155, 0.031), 0.014, PUP), rohr([(s * 0.015, 0.13, 0.06), (s * 0.035, 0.17, 0.1)], 0.006, STR, 4), kugel((s * 0.036, 0.172, 0.103), 0.012, STR)]
P(k, "Biene")
P([knolle((s * 0.085, -0.015, 0), 0.075, 0.042, 0.008, GLAS, 9, 3) for s in (-1, 1)], "BienenFluegel")
# Imkerhut mit Netz-Rand (passt auf einen Kopf mit Radius 0.25)
P([dreh([(0.44, 0.0), (0.45, 0.03), (0.27, 0.06), (0.25, 0.2), (0.0, 0.23)], STROH, 16), dreh([(0.275, 0.055), (0.268, 0.11)], F["Weiss"], 16)] + [rohr([(0.42 * cos(a), 0.42 * sin(a), 0.01), (0.38 * cos(a), 0.38 * sin(a), -0.38)], 0.006, F["Weiss"], 4) for a in [i / 16 * tau for i in range(16)]] + [rohr([((0.44 - 0.013 * j) * cos(i / 16 * tau), (0.44 - 0.013 * j) * sin(i / 16 * tau), -0.09 * j) for i in range(17)], 0.006, F["Weiss"], 4) for j in range(1, 5)], "Imkerhut")
k = [box((1.5, 0.7, 0.08), (0, 0, 0.78), WL, 0.02), box((1.3, 0.5, 0.05), (0, 0, 0.3), WM, 0.02)] + [rohr([(x, y, 0), (x, y, 0.76)], 0.05, RI, 7) for x in (-0.65, 0.65) for y in (-0.25, 0.25)]
k += [dreh([(0.0, 0.0), (0.2, 0.0), (0.23, 0.06), (0.21, 0.4), (0.24, 0.44), (0.18, 0.44), (0.16, 0.36), (0.0, 0.35)], WM, 14, loc=(0.45, 0, 0.82)), kreis(0.222, 0.018, (0.45, 0, 0.92), pm("Gold"), 14, 5, rot=(pi / 2, 0, 0)), knolle((0.45, 0, 1.18), 0.17, 0.17, 0.03, HON, 12, 4), rohr([(0.5, 0.05, 1.15), (0.62, 0.12, 1.5)], 0.02, ST, 6), dreh([(0.13, 0), (0.15, 0.1), (0.13, 0.13), (0, 0.13)], F["Rot"], 10, loc=(-0.45, 0.05, 0.82)), rohr([(-0.45, 0.17, 0.9), (-0.45, 0.32, 1.02)], [0.03, 0.02], pm("Gold"), 6)]
P(k, "HonigTisch")
# Blumenbeet in drei Größen und vier Farben: Beet 1.5 x 1.2
def blume(x, y, h, m, r, kern=GOLD):
    o = [rohr([(x, y, 0.05), (x + 0.03 * sin(x * 9), y, h)], 0.014, LAUB, 5), kugel((x + 0.03 * sin(x * 9), y, h + 0.02), r * 0.42, kern, 1, 1, 0.8)]
    for i in range(6):
        a = i / 6 * tau; o.append(knolle((x + 0.03 * sin(x * 9) + cos(a) * r * 0.75, y + sin(a) * r * 0.75, h), r * 0.42, r * 0.42, r * 0.17, m, 7, 3))
    if h > 0.25: o += [blatt((x, y, h * 0.35), (cos(x * 40), sin(x * 40), 0.8), 0.18, 0.07, LAUB2, 1.0, 3)]
    return o
P([dreh([(0.0, 0.05), (0.62, 0.07), (0.72, 0.03), (0.75, 0.0)], ERDE, 14)] + [kugel((0.73 * cos(a), 0.73 * sin(a), 0.03), 0.09, STEIN, 1, 1, 0.7) for a in [i / 13 * tau for i in range(13)]], "BlumenBeet")
for f, (m1, m2) in enumerate((("Rot", "Weiss"), ("Blau", "Gelb"), ("Lila", "Rosa"), ("Orange", "Weiss"))):
    for s in (1, 2, 3):
        o = []
        for i in range((5, 8, 12)[s - 1]):
            a = i * 2.4; r = 0.58 * math.sqrt((i + 0.4) / (5, 8, 12)[s - 1]); x, y = r * cos(a), r * sin(a)
            if s == 1: o += [blatt((x, y, 0.06), (cos(a + k * 2.1), sin(a + k * 2.1), 1.6), 0.14, 0.07, LAUB2 if k % 2 else LAUB, 0.7, 3) for k in range(3)]
            else: o += blume(x, y, (0.26, 0.42)[s - 2] + 0.07 * (i % 3), F[m1] if i % 3 else F[m2], (0.075, 0.115)[s - 2])
        P(o, "Blumen%d_%d" % (f, s))

# ---------------------------------------------------------------- Zuchtgarten
k = [box((2.2, 0.8, 0.09), (0, 0, 0.82), WL, 0.02), box((2.0, 0.6, 0.05), (0, 0, 0.3), WM, 0.02), box((2.2, 0.06, 0.5), (0, -0.38, 1.1), WM, 0.02)] + [rohr([(x, y, 0), (x, y, 0.8)], 0.055, RI, 7) for x in (-0.95, 0.95) for y in (-0.3, 0.3)]
TON = mat("ZiegelTon", (0.8, 0.45, 0.3))
for x in (-0.55, 0.55): k += [dreh([(0.0, 0.0), (0.13, 0.0), (0.19, 0.24), (0.21, 0.25), (0.21, 0.3), (0.17, 0.3), (0.16, 0.24), (0.0, 0.23)], TON, 12, loc=(x, 0.05, 0.87)), knolle((x, 0.05, 1.11), 0.15, 0.15, 0.03, ERDE, 10, 3)]
k += [rohr([(-0.12, 0.08, 0.87), (0.12, -0.02, 0.87)], 0.02, ST, 6), keil((0.1, 0.15, 0.03), (0.17, -0.04, 0.88), mat("Metall", (0.6, 0.63, 0.66), 0.6, 0.4), (0.6, 1), rot=(0, 0, 1.1)), dreh([(0.11, 0), (0.13, 0.17), (0.11, 0.2)], F["Tuerkis"], 10, loc=(0.0, -0.18, 0.87))]
P(k, "PflanzTisch")
def gesicht(z, y, m=PUP, br=0.05, r=0.02): return [kugel((s * br, y, z), r, m, 0.8, 0.5, 1.2) for s in (-1, 1)]
P([knolle((0, 0, 0.12), 0.1, 0.09, 0.12, F["Gelb"], 10, 6), rohr([(-0.045, 0.085, 0.09), (0, 0.1, 0.07), (0.045, 0.085, 0.09)], 0.009, PUP, 4), rohr([(0, 0, 0.23), (0.02, 0, 0.3)], [0.014, 0.006], LAUB, 5)] + gesicht(0.14, 0.083, br=0.04), "Samen0")   # Kichersamen
LEU = mat("GlowSamen", (0.55, 1.0, 0.85), emit=(0.3, 0.9, 0.7)); P([knolle((0, 0, 0.13), 0.085, 0.085, 0.13, LEU, 8, 5), dreh([(0.09, 0.0), (0.1, 0.03), (0.08, 0.06)], F["Blau"], 8), rohr([(0, 0, 0.25), (-0.02, 0, 0.31)], [0.012, 0.005], LAUB, 5)], "Samen1")
P([kugel((0.06 * cos(a) * cos(b), 0.06 * sin(a) * cos(b), 0.12 + 0.06 * sin(b)), 0.065, F["Rosa"] if (i + j) % 2 else F["Weiss"]) for i, b in enumerate((-0.8, 0.0, 0.8)) for j, a in enumerate([q / 5 * tau for q in range(5)])] + [rohr([(0, 0, 0.2), (0.02, 0, 0.3)], [0.012, 0.005], LAUB, 5)], "Samen2")   # Flauschsamen
P([dreh([(0.1, 0.02), (0.105, 0.05), (0.075, 0.1), (0.07, 0.17), (0.04, 0.21), (0, 0.22)], GOLD, 12), kugel((0, 0, 0.025), 0.03, PUP), rohr([(0, 0, 0.21), (0.02, 0, 0.29)], [0.014, 0.006], LAUB, 5), kreis(0.103, 0.01, (0, 0, 0.05), F["Rot"], 12, 4, rot=(pi / 2, 0, 0))], "Samen3")   # Klingelsamen
P([dreh([(0.0, 0.09), (0.75, 0.12), (0.88, 0.07), (0.92, 0.0)], ERDE, 16)] + [rohr([(0.9 * cos(a), 0.9 * sin(a), 0), (0.9 * cos(a), 0.9 * sin(a), 0.2 + 0.05 * (i % 2))], 0.07, RI if i % 2 else WM, 7) for i, a in enumerate([i / 20 * tau for i in range(20)])], "ZuchtBeet")
P([rohr([(0, 0, 0.05), (0.02, 0, 0.3)], [0.03, 0.02], LAUB2, 6), blatt((0.02, 0, 0.28), (1, 0.2, 0.9), 0.3, 0.16, LAUB2, 0.8), blatt((0.02, 0, 0.28), (-1, 0.1, 0.9), 0.3, 0.16, LAUB, 0.8)], "ZKeim")
def stamm(h, r0, r1, m=RI, bieg=0.08): return rohr([(0, 0, 0.0), (bieg, 0, h * 0.35), (-bieg * 0.6, 0.02, h * 0.7), (0, 0, h)], [r0, r0 * 0.75, r1 * 1.1, r1], m, 9)
def wurzeln(r, m=RI): return [rohr([(0, 0, 0.18), (cos(a) * r, sin(a) * r, 0.1), (cos(a) * r * 1.7, sin(a) * r * 1.7, 0.04)], [r * 0.55, r * 0.4, 0.02], m, 6) for a in (0.4, 1.7, 2.9, 4.1, 5.4)]
JU = [stamm(1.0, 0.09, 0.05)] + [knolle((0.22 * cos(a), 0.22 * sin(a), 1.05 + 0.1 * sin(a * 2)), 0.24, 0.24, 0.2, LAUB if i % 2 else LAUB2, 9, 5) for i, a in enumerate((0, 1.6, 3.1, 4.7))] + [knolle((0, 0, 1.27), 0.23, 0.23, 0.19, LAUB2, 9, 5)]
P(JU, "ZJung")
fib = lambda n, r, z, pl=0.8: [Vector((r * cos(i * 2.4) * math.sqrt(1 - (1 - 2 * (i + 0.5) / n) ** 2), r * sin(i * 2.4) * math.sqrt(1 - (1 - 2 * (i + 0.5) / n) ** 2), z + r * pl * (1 - 2 * (i + 0.5) / n))) for i in range(n)]
# 0+2 Popcornbaum
POP = mat("PapierPopcorn", (1.0, 0.96, 0.82)); POPG = mat("PapierMais", (1.0, 0.82, 0.35))
k = [stamm(1.8, 0.2, 0.12)] + wurzeln(0.2)
for i, p in enumerate(fib(34, 0.72, 2.25)):
    k += [kugel(p + Vector((0.09 * cos(i + q * 2.1), 0.09 * sin(i * 2 + q * 2.1), 0.07 * cos(q * 2 + i))), 0.155, POP if (i + q) % 5 else POPG) for q in range(3)]
k += [dreh([(0.32, 1.42), (0.5, 1.75), (0.54, 1.75)], F["Rot"], 14, luecke=lambda a, z: False)] + [box((0.09, 0.02, 0.34), (0.43 * cos(a), 0.43 * sin(a), 1.6), F["Weiss"], rot=(-0.48, 0, a - pi / 2)) for a in [i / 7 * tau for i in range(7)]]
P(k, "ZPopcorn")
# 1+3 Laternenbaum
ORA = [mat("GlowLaterne%d" % i, c, emit=e) for i, (c, e) in enumerate((((1.0, 0.72, 0.3), (1.0, 0.55, 0.15)), ((1.0, 0.5, 0.42), (0.95, 0.3, 0.2)), ((0.6, 0.95, 0.9), (0.25, 0.8, 0.7))))]
k = [stamm(1.9, 0.19, 0.1, WD)] + wurzeln(0.19, WD); NACHT = mat("LeafNacht", (0.22, 0.42, 0.42))
for i in range(7):
    a = i / 7 * tau; e = Vector((cos(a) * (0.85 + 0.12 * (i % 2)), sin(a) * (0.85 + 0.12 * (i % 2)), 2.2 - 0.18 * (i % 2)))
    k += [rohr([(0, 0, 1.75), e * 0.55 + Vector((0, 0, 1.12)), e], [0.07, 0.05, 0.025], WD, 6), rohr([e, e - Vector((0, 0, 0.18))], 0.01, PUP, 4)]
    l = e - Vector((0, 0, 0.36)); k += [dreh([(0.07, -0.17), (0.14, -0.1), (0.16, 0.0), (0.14, 0.1), (0.07, 0.17)], ORA[i % 3], 10, loc=l), dreh([(0.075, 0.16), (0.08, 0.2), (0, 0.2)], GOLD, 10, loc=l), dreh([(0.0, -0.2), (0.08, -0.2), (0.075, -0.16)], GOLD, 10, loc=l)]
k += [knolle(p, 0.36, 0.36, 0.25, NACHT if i % 3 else mat("LeafNacht2", (0.32, 0.55, 0.5)), 9, 5) for i, p in enumerate(fib(9, 0.42, 2.42, 0.45))]
P(k, "ZLaterne")
# 1+2 Zuckerwattebaum: Spirale
k = [rohr([(0, 0, 0), (0.05, 0, 0.7), (-0.03, 0, 1.4), (0, 0, 1.9)], [0.15, 0.1, 0.09, 0.08], F["Weiss"], 9)] + [rohr([(0.135 * cos(t) * (1 - t / 40), 0.135 * sin(t) * (1 - t / 40), 0.1 + t * 0.075) for t in [i * 0.5 for i in range(44)]], 0.028, F["Rot"], 5)]
WA = [mat("StoffWatte%d" % i, c) for i, c in enumerate(((1.0, 0.7, 0.82), (0.98, 0.82, 0.9), (0.7, 0.86, 0.98)))]
for i in range(30):
    u = i / 29; a = i * 0.95; r = 0.62 * sin(pi * (0.16 + 0.78 * u)) ; k.append(knolle((cos(a) * r, sin(a) * r, 1.5 + u * 1.5), 0.33 - 0.1 * u, 0.33 - 0.1 * u, 0.22, WA[(i // 4) % 3], 9, 5))
k += [knolle((0, 0, 2.15), 0.55, 0.55, 0.7, WA[0], 10, 6), rohr([(0, 0, 2.95), (0.05, 0, 3.2), (0.16, 0, 3.26)], [0.12, 0.06, 0.01], WA[1], 7)]
P(k, "ZWatte")
# 0+3 Glockenbaum: Äste mit großen Glocken, eine lacht
k = [stamm(2.0, 0.2, 0.12, RI, 0.12)] + wurzeln(0.2) + [knolle(p, 0.4, 0.4, 0.3, LAUB2 if i % 2 else mat("LeafGold", (0.85, 0.75, 0.3)), 9, 5) for i, p in enumerate(fib(11, 0.55, 2.45, 0.55))]
for i in range(6):
    a = i / 6 * tau + 0.3; r = 0.72; g = 1.0 + 0.35 * (i % 3 == 0); z = 1.95 - 0.12 * (i % 2); p = Vector((cos(a) * r, sin(a) * r, z))
    k += [rohr([p + Vector((0, 0, 0.35)), p], 0.012, PUP, 4), dreh([(0.17 * g, -0.26 * g), (0.175 * g, -0.22 * g), (0.12 * g, -0.13 * g), (0.105 * g, -0.03 * g), (0.05 * g, 0.03 * g), (0, 0.035 * g)], GOLD if i % 2 == 0 else F["Tuerkis"], 12, loc=p), kugel(p - Vector((0, 0, 0.28 * g)), 0.05 * g, PUP)]
P(k, "ZGlocke")
# 0+1 Regenbogenbaum: Bögen als Krone, dazwischen Wölkchen
k = [stamm(1.5, 0.18, 0.13, mat("BarkHell", (0.85, 0.82, 0.76)))] + wurzeln(0.18, mat("BarkHell", (0.85, 0.82, 0.76)))
for j, n in enumerate(("Rot", "Orange", "Gelb", "Tuerkis", "Blau", "Lila")):
    r = 1.02 - 0.115 * j; k += [kreis(r, 0.062, (0, 0, 1.75), F[n], 28, 8, von=0.0, bis=pi, rot=(0, 0, q)) for q in (0, pi / 2)]
k += [knolle((s * 0.74 * c, s * 0.74 * d, 1.72 + 0.05 * q), 0.27 - 0.05 * q, 0.27 - 0.05 * q, 0.2, F["Weiss"], 9, 5) for s in (-1, 1) for c, d in ((1, 0), (0, 1)) for q in (0,)] + [knolle((s * (0.74 * c + 0.2 * q * d), s * (0.74 * d + 0.2 * q * c), 1.82), 0.19, 0.19, 0.15, F["Weiss"], 8, 5) for s in (-1, 1) for c, d in ((1, 0), (0, 1)) for q in (-1, 1)] + [knolle((0, 0, 1.62), 0.42, 0.42, 0.2, F["Weiss"], 11, 5)]
P(k, "ZBogen")
# 2+3 Kissenbaum
KI = [mat("Stoff" + n, c) for n, c in (("KRot", (0.88, 0.4, 0.36)), ("KBlau", (0.42, 0.6, 0.85)), ("KGelb", (0.98, 0.83, 0.42)), ("KGruen", (0.52, 0.74, 0.45)), ("KLila", (0.72, 0.56, 0.86)))]
def kissen(p, n, m, g=0.3):
    q = Vector(n).to_track_quat('Z', 'Y').to_matrix().to_4x4(); bm = bmesh.new(); N = 5; v = {}
    for s in (0, 1):
        for i in range(N + 1):
            for j in range(N + 1):
                x, y = 2 * i / N - 1, 2 * j / N - 1; rnd = 0 if max(abs(x), abs(y)) > 0.99 else 1
                if s and not rnd: v[s, i, j] = v[0, i, j]; continue
                v[s, i, j] = bm.verts.new((x * g * (1 - 0.12 * (1 - y * y)), y * g * (1 - 0.12 * (1 - x * x)), (1 if s else -1) * rnd * g * 0.5 * ((1 - x ** 4) * (1 - y ** 4)) ** 0.5))
    for s in (0, 1):
        for i in range(N):
            for j in range(N):
                f = [v[s, i, j], v[s, i + 1, j], v[s, i + 1, j + 1], v[s, i, j + 1]]; bm.faces.new(f if s else f[::-1])
    from wild_kit import aus
    o = aus(bm, m); o.data.transform(Matrix.Translation(Vector(p)) @ q); return [o] + [kugel(Matrix.Translation(Vector(p)) @ q @ Vector((a * g, b * g, 0)), 0.045, GOLD) for a in (-1, 1) for b in (-1, 1)]
k = [stamm(1.7, 0.2, 0.13)] + wurzeln(0.2) + [knolle((0, 0, 2.15), 0.62, 0.62, 0.5, KI[3], 12, 6)]
for i, p in enumerate(fib(15, 0.66, 2.2, 0.8)): k += kissen(p, p - Vector((0, 0, 2.2)), KI[i % 5])
P(k, "ZKissen")
P([rohr([(0, 0, 0), (0, 0, 0.55)], 0.035, RI, 6), box((0.56, 0.04, 0.24), (0, 0.035, 0.58), WL, 0.02)], "ZTafel")
def pf(x, y, h): return [rohr([(x, y, 0), (x, y, h)], [0.08, 0.07], RI, 8), dreh([(0.075, 0), (0.0, 0.08)], ST, 8, loc=(x, y, h))]
def zaun(bx, by, tor, n):   # niedriger Flechtzaun, vorn offen
    ra = [(-tor, by), (-bx, by), (-bx, 0), (-bx, -by), (-bx / 3, -by), (bx / 3, -by), (bx, -by), (bx, 0), (bx, by), (tor, by)]; o = []
    for x, y in ra: o += pf(x, y, 0.75)
    for a, b in zip(ra, ra[1:]):
        for z, m in ((0.22, WM), (0.42, WL), (0.6, WM)):
            c = [Vector((*a, z)).lerp(Vector((*b, z)), i / 6) for i in range(7)]; nr = Vector((-(b[1] - a[1]), b[0] - a[0], 0)).normalized() * 0.035
            o.append(rohr([q + nr * (1 if i % 2 else -1) for i, q in enumerate(c)], 0.035, m, 5))
    P(o, n)
zaun(4.4, 3.1, 1.2, "BienenZaun"); zaun(3.8, 3.1, 1.1, "ZuchtZaun")
P([rohr([(s * 1.2, 0, 0), (s * 1.2, 0, 2.15)], 0.08, RI, 8) for s in (-1, 1)] + [rohr([(-1.45, 0, 2.12), (0, 0, 2.26), (1.45, 0, 2.12)], 0.08, RI, 8), box((1.8, 0.07, 0.4), (0, 0.07, 1.86), WL, 0.03)] + [kugel((1.32 * cos(a), 0, 2.2 + 0.1 * sin(a * 3)), 0.12, LAUB if i % 2 else LAUB2) for i, a in enumerate([j / 9 * pi for j in range(10)])], "GartenTor")

export(os.path.join(M, "bienenzucht.glb"), parts)
if "icon" in sys.argv: render_icon(os.path.join(M, "..", "icons", "item_honig.png"), [o for o in parts if o.name == "Honigglas"], 128, cam_dir=(0.5, 1.6, 0.6))
print("Dreiecke", {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in parts})
if len(sys.argv) > 1 and sys.argv[-1].startswith("/"):
    D = {o.name: o for o in parts}
    B = {"kasten": [("Kasten0", 0, 0, 0), ("KastenDeckel", 0, 0, 1.18)], "wabe": [("Wabe", 0, 0, 0), ("Honigglas", 0.4, 0, 0)], "biene": [("Biene", 0, 0, 0), ("BienenFluegel", 0, 0, 0.07)], "hut": [("Imkerhut", 0, 0, 0)], "tisch": [("HonigTisch", 0, 0, 0)], "beet": [("BlumenBeet", 0, 0, 0), ("Blumen0_3", 0, 0, 0)], "beet2": [("BlumenBeet", 0, 0, 0), ("Blumen2_2", 0, 0, 0)],
         "samen": [("Samen%d" % i, i * 0.3, 0, 0) for i in range(4)], "ptisch": [("PflanzTisch", 0, 0, 0)], **{n: [("ZuchtBeet", 0, 0, 0), (n, 0, 0, 0.1)] for n in ("ZJung", "ZPopcorn", "ZLaterne", "ZWatte", "ZGlocke", "ZBogen", "ZKissen")}}
    B["zaun"] = [("BienenZaun", 0, 0, 0), ("GartenTor", 0, 3.1, 0)]
    for n, l in B.items():
        zeig = []
        for (m, x, y, z) in l:
            o = D[m].copy(); bpy.context.scene.collection.objects.link(o); o.location = (x, y, z); zeig.append(o)
        bpy.context.view_layer.update(); render_icon(os.path.join(sys.argv[-1], n + ".png"), zeig, 300, cam_dir=(0.95, 1.6, 0.65))
        for o in zeig: bpy.data.objects.remove(o)
