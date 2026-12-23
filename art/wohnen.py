# Update 149 Wohn-Viertel (Adrian: "baumhaus anschauen und alles was so kantig und einfach nur boxen sind, mach's schön"):
# Baumhaus (Bh*), Gewächshaus der Gärtnerei (Gw*), Kapi-Stall in 4 Stufen (Ks*), Tierhaus, Mondtor-Laube der Natur-Ecke,
# Geschenke-Baum. -> models/wohnen.glb. Blender: z oben, vorne +Y (im Spiel -Z), Koordinaten wie im Spiel, nur y = -z.
# Aufruf: python art/wohnen.py [Vorschau-Ordner]
import os, sys
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
from wohn_kit import *
reset()
R = random.Random(149)
sin, cos, pi, tau = math.sin, math.cos, math.pi, math.tau
RINDE = mat("Rinde", (0.5, 0.34, 0.21)); RINDE2 = mat("RindeHell", (0.62, 0.45, 0.28)); WURZEL = mat("RindeWurzel", (0.42, 0.28, 0.17))
WL = mat("StielHell", (0.8, 0.58, 0.34)); WM = mat("StielMittel", (0.62, 0.42, 0.24)); WD = mat("StielDunkel", (0.4, 0.25, 0.14))
SEIL = mat("Rope", (0.84, 0.71, 0.48)); EISEN = mat("Eisen", (0.27, 0.28, 0.31), 0.6, 0.45); MESSING = mat("Messing", (0.9, 0.66, 0.26), 0.8, 0.3)
L1 = mat("LaubTief", (0.24, 0.53, 0.25)); L2 = mat("Laub", (0.38, 0.74, 0.3)); L3 = mat("LaubHell", (0.66, 0.9, 0.36))
MOOS = mat("Moos", (0.42, 0.6, 0.22)); LICHT = mat("Window", (1.0, 0.78, 0.36), 0, 0.5, emit=(1.0, 0.62, 0.2)); GLUT = mat("LampGlow", (1.0, 0.82, 0.42), 0, 0.5, emit=(1.0, 0.65, 0.2))
STEIN = mat("Stein", (0.62, 0.61, 0.57)); STEIN2 = mat("SteinDunkel", (0.47, 0.47, 0.47)); WEISS = mat("BlueteWeiss", (0.98, 0.95, 0.86))
ROSA = mat("BlueteRosa", (0.96, 0.46, 0.58)); GELB = mat("BlueteGelb", (1.0, 0.78, 0.2)); BLAU = mat("StoffBlau", (0.2, 0.47, 0.72)); ROT = mat("StoffRot", (0.84, 0.25, 0.2))
ORANGE = mat("StoffOrange", (0.95, 0.55, 0.18)); CREME = mat("StoffCreme", (0.96, 0.88, 0.7)); STROH = mat("Stroh", (0.93, 0.74, 0.34)); STROH2 = mat("StrohDunkel", (0.76, 0.55, 0.22))
SCHWARZ = mat("Schwarz", (0.08, 0.07, 0.07))
out = {}


def laterne(x, y, z, m=EISEN):  # hängt an ihrem Ursprung
    return [cyl(0.015, 0.2, (x, y, z - 0.1), m, 4), rahmen(0.06, 0.06, 0.015, (x, y, z - 0.03), m, 6), dreh([(0.23, 0), (0.17, 0.08), (0.05, 0.17), (0.01, 0.2)], 6, m, (x, y, z - 0.36)),
            dreh([(0.1, 0), (0.15, 0.1), (0.15, 0.2), (0.12, 0.28)], 6, GLUT, (x, y, z - 0.64)), cyl(0.15, 0.05, (x, y, z - 0.66), m, 6)] + \
           [rohr([(x + cos(a) * 0.16, y + sin(a) * 0.16, z - 0.36), (x + cos(a) * 0.14, y + sin(a) * 0.14, z - 0.66)], 0.014, m, 4) for a in (0.5, 2.07, 3.64, 5.21)]


# ================================================================ Baumhaus (garten.gd): Stamm (3.5, 3.4), Plattform oben 6.625
SX, SY, DECK, TOP = 3.5, -3.4, 6.375, 6.625


def mitte(z):  # Stamm windet sich leicht, bleibt aber in seiner Kollision (1.6 breit)
    return Vector((SX + 0.13 * sin(z * 0.75), SY + 0.1 * sin(z * 0.6 + 1.0), z))


def dicke(z):
    return 0.62 + 0.62 * max(0.0, 1 - z / 2.2) ** 2 + 0.05 * sin(z * 2.3)


b = []
zs = [-0.2, 0.25, 0.7, 1.3, 2.1, 3.0, 4.0, 5.0, 6.0, 7.2, 8.4, 9.6, 10.6]
ringe = [[mitte(z) + Vector((cos(k / 12 * tau + z * 0.12), sin(k / 12 * tau + z * 0.12), 0)) * dicke(z) * (1.12 if k % 3 == 0 else 0.94) * R.uniform(0.95, 1.05) for k in range(12)] for z in zs]
b.append(loft(ringe, RINDE))
for k in range(5):  # gedrehte Rindenwülste
    pts = []
    for i in range(9):
        z = 0.2 + i * 1.15; a = k * tau / 5 + z * 0.22
        pts.append(mitte(z) + Vector((cos(a), sin(a), 0)) * (dicke(z) - 0.02))
    b.append(rohr(pts, [0.17 - 0.012 * i for i in range(9)], RINDE2, 5, 0.12, R))
for k in range(8):  # Wurzeln, krallen sich in den Boden (hinten kürzer: Platz bis 4.6)
    a = k * tau / 8 + 0.2 + R.uniform(-0.12, 0.12); d = Vector((cos(a), sin(a), 0))
    L = 1.15 if d.y < -0.2 else R.uniform(1.7, 2.2)
    s = d.cross(UP) * R.uniform(-0.5, 0.5)
    b.append(rohr(bez(mitte(1.3) + d * 0.3, mitte(0) + d * 0.95 + UP * 0.6, mitte(0) + d * L * 0.75 + UP * 0.2 + s, mitte(0) + d * L + s - UP * 0.25), [0.36 - 0.042 * i for i in range(8)], WURZEL, 6, 0.1, R))
for x, y, z, r in ((0.7, 0.55, 0.65, 0.34), (-0.75, 0.4, 0.4, 0.3), (0.1, 0.62, 2.3, 0.24), (-0.5, 0.35, 3.6, 0.22), (0.55, 0.2, 5.1, 0.25)):
    b.append(busch((SX + x, SY + y, z), r, MOOS, (1, 0.6, 0.6), 1, 0.12, R))
PILZ = mat("PilzHut", (0.88, 0.3, 0.2)); PST = mat("PilzStiel", (0.95, 0.88, 0.74))
for x, y, h in ((1.55, 1.0, 0.42), (1.85, 0.6, 0.28), (-1.35, 1.3, 0.36), (-1.65, 0.9, 0.22)):  # Fliegenpilze
    b += [cyl(0.07, h, (SX + x, SY + y, h / 2), PST, 6, r2=0.05), dreh([(0.24, 0), (0.2, 0.1), (0.1, 0.17), (0.02, 0.19)], 8, PILZ, (SX + x, SY + y, h - 0.04))]
    b += [ico(0.035, (SX + x + cos(q) * 0.14, SY + y + sin(q) * 0.14, h + 0.1), WEISS, 1, (1, 1, 0.5)) for q in (0.4, 2.2, 4.1)]
# krumme Tragäste unter die Plattform, dann die vier knorrigen Stelzen
for x, y, z0 in ((0.95, 1.4, 3.6), (6.05, 1.3, 3.9), (1.1, -1.6, 4.4), (5.95, -1.7, 4.2), (3.6, 1.9, 4.6)):
    b.append(rohr(bez(mitte(z0), mitte(z0 + 0.2) + Vector(((x - SX) * 0.6, (y - SY) * 0.45, 0.1)), (x + (SX - x) * 0.12, y - (y - SY) * 0.12, z0 + 0.9), (x, y, DECK + 0.03)), [0.33, 0.3, 0.27, 0.23, 0.2, 0.17, 0.15, 0.13], RINDE, 6, 0.1, R))
for x, y in ((0.8, 2.2), (6.2, 2.2), (0.8, -2.2), (6.2, -2.2)):
    q = R.uniform(0, 6)
    b.append(rohr([(x + 0.07 * sin(q + i * 1.3), y + 0.07 * cos(q + i * 1.7), i * 6.4 / 7) for i in range(8)], [0.27, 0.19, 0.17, 0.16, 0.18, 0.15, 0.16, 0.2], RINDE2, 6, 0.1, R))
    b += [stein((x + cos(a) * 0.3, y + sin(a) * 0.3, 0.08), 0.17, STEIN, R) for a in (0.3 + q, 2.1 + q, 4.0 + q)]
    b.append(rohr([(x, y, 5.6), (x + (0.75 if x < 3 else -0.75), y, DECK)], 0.09, RINDE, 5))
b.append(rohr([(5.55, 0.9, DECK - 0.14), (5.55, 1.5, DECK - 0.14)], 0.05, WD, 5))
out["BhStamm"] = join(b, "BhStamm")

# Krone: großer runder Schirm aus Laubballen, unten dunkel, oben hell, mit echten Blättern am Rand
k = []
KR = [(-2.1, 1.0, 11.35, 1.65), (0.1, 2.0, 11.55, 1.7), (2.1, 1.0, 11.4, 1.65), (2.4, -0.7, 11.7, 1.5), (1.1, -1.35, 12.0, 1.35), (-0.9, -1.4, 12.0, 1.35), (-2.4, -0.7, 11.75, 1.5),
      (-1.25, 1.1, 12.85, 1.7), (1.35, 1.0, 12.9, 1.75), (0.0, -0.4, 13.6, 1.8), (-1.5, -0.5, 13.0, 1.4), (1.6, -0.5, 13.1, 1.45), (0.1, 0.6, 14.3, 1.35)]
for x, y, z, r in KR:
    if z < 12.1 or z > 14:
        k.append(rohr(bez(mitte(10.0), mitte(10.6) + Vector((x * 0.2, y * 0.2, 0.2)), (SX + x * 0.6, SY + 0.7 + y * 0.6, z - 0.9), (SX + x * 0.9, SY + 0.7 + y * 0.9, z - 0.2), 6), [0.34, 0.28, 0.23, 0.18, 0.14, 0.09], RINDE, 6, 0.08, R))
    k.append(busch((SX + x, SY + 0.7 + y, z), r, (L1, L2, L3), (1, 1, 0.74), 2, 0.07, R))
    k += [laubblaetter((SX + x, SY + 0.7 + y, z), r, m_, 9, 0.55, (1, 1, 0.74), R) for m_ in (L2, L3)]
for x, y, z, l in ((-2.6, 1.7, 11.1, 1.7), (-1.2, 2.9, 11.0, 1.2), (2.9, 1.6, 11.1, 2.0), (1.4, 2.8, 11.0, 1.4), (3.1, -0.5, 11.2, 1.6), (-3.0, -0.6, 11.2, 1.9)):  # Lianen hängen am Rand
    k.append(rohr([(SX + x + 0.08 * sin(i * 1.5), SY + 0.7 + y, z - l * i / 5) for i in range(6)], 0.03, L1, 4))
    k += [laubblaetter((SX + x, SY + 0.7 + y, z - l * i / 5), 0.06, L3, 3, 0.26, (1, 1, 1), R, -0.8) for i in range(1, 6)]
# Update 159 (Adrian: "Baumhaus-Krone schöner"): oben goldgrüne Kuppen, Blüten-Tuffs und kleine Laternen am Rand (eigener Zufall, der Rest bleibt gleich)
R9 = random.Random(9); LG = mat("LaubGold", (0.86, 0.92, 0.36)); LF = mat("LaubFrisch", (0.5, 0.82, 0.34))
for x, y, z, r in ((-0.7, 0.2, 14.6, 1.0), (0.9, -0.3, 14.2, 1.05), (2.5, 0.4, 12.75, 1.15), (-2.6, 0.5, 12.6, 1.1), (0.2, 2.1, 12.6, 1.2), (3.3, 0.2, 11.6, 0.95), (-3.2, 0.3, 11.5, 0.95)):
    k += [busch((SX + x, SY + 0.7 + y, z), r, (L2, LF, LG), (1, 1, 0.66), 2, 0.09, R9), laubblaetter((SX + x, SY + 0.7 + y, z), r, LG, 12, 0.5, (1, 1, 0.66), R9)]
for i in range(16):
    a = i * 2.4; q = 1.6 + 1.7 * R9.random(); z = 14.9 - q * q * 0.27
    d_ = Vector((cos(a), sin(a) * 0.75, 0.55)); p_ = (SX + cos(a) * q, SY + 0.7 + sin(a) * q * 0.75, z)
    k += bluete(p_, 0.34, WEISS if i % 3 else ROSA, GELB, 5, d_)
for x, y, z in ((-2.3, 2.0, 11.0), (2.4, 2.1, 11.0), (0.3, 3.0, 11.0), (3.4, 0.2, 11.1), (-3.3, 0.3, 11.1)):
    k += [cyl(0.02, 0.8, (SX + x, SY + 0.7 + y, z - 0.3), SEIL, 4)] + laterne(SX + x, SY + 0.7 + y, z - 0.65)
out["BhKrone"] = join(k, "BhKrone")

# Plattform mit runden Ecken, Hütte krumm um den Stamm, Seil-Geländer
def rand(x):  # halbe Länge der Diele bei x (Superellipse)
    return 3.42 * (1 - min(1.0, abs(x - SX) / 3.12) ** 7) ** (1 / 7)
p = []
for i in range(15):
    x = 0.7 + i * 0.4; l = rand(x); u = R.uniform(-0.07, 0.07)
    p.append(box((0.385, 2 * l, 0.12), (x, -0.92 + u, TOP - 0.06 - 0.012 * (i % 2)), (WL, WM, WL, WM, WL)[i % 5], 0.015))
for y in (1.9, 0.1, -1.7, -3.6):
    p.append(rohr([(0.75, y, DECK + 0.05), (3.5, y, DECK + 0.02), (6.25, y, DECK + 0.05)], 0.1, WD, 6))
HX, HY = 3.5, -2.55  # Hütte
W0 = [1.62, 1.72, 1.7, 1.55]
def schief(z): return (0.06 * (z - TOP), 0.05 * (z - TOP))
HWAND = mat("StielTuerkis", (0.25, 0.62, 0.6)); HWAND2 = mat("StielTuerkisHell", (0.36, 0.72, 0.68)); DA = mat("DachKupferrot", (0.86, 0.36, 0.17)); DA2 = mat("DachRotDunkel", (0.7, 0.24, 0.13)); DA3 = mat("DachOrange", (0.95, 0.52, 0.22))
for i in range(22):  # senkrechte krumme Bretter rundum
    a0, a1 = i / 22 * tau + 0.01, (i + 1) / 22 * tau - 0.01
    ringe = []
    for j, z in enumerate((TOP, TOP + 0.7, TOP + 1.4, TOP + 2.3)):
        dx, dy = schief(z); r_ = W0[j] + (0.03 if i % 2 else 0)
        ringe.append([(HX + dx + cos(a) * rr, HY + dy + sin(a) * rr, z) for a, rr in ((a0, r_), (a1, r_), (a1, r_ - 0.12), (a0, r_ - 0.12))])
    p.append(loft(ringe, HWAND2 if i % 3 == 0 else HWAND))
for z, r_ in ((TOP + 0.06, 1.72), (TOP + 1.95, 1.72)):
    dx, dy = schief(z)
    p.append(dreh([(r_, 0), (r_ + 0.03, 0.09), (r_, 0.17)], 18, WD, (HX + dx, HY + dy, z)))
ZD = 8.75
prof = [(2.35, ZD), (2.0, ZD + 0.27), (1.62, ZD + 0.62), (1.25, ZD + 1.0), (0.95, ZD + 1.4), (0.78, ZD + 1.75)]
def kipp(z):  # Dach wandert zum Stamm hin, der oben herausschaut
    t = min(1.0, max(0.0, (z - ZD) / 1.35)); q = mitte(z)
    return (0.13 * (1 - t) + (q.x - HX) * t, 0.1 * (1 - t) + (q.y - HY) * t)
p += runddach(prof, (DA, DA3, DA2), (HX, HY, 0), versatz=kipp, breit=0.52, dick=0.1, rnd=R)
q = mitte(ZD + 1.75); p.append(dreh([(0.86, 0), (0.92, 0.1), (0.78, 0.22)], 12, WD, (q.x, q.y, ZD + 1.68)))
# runde Tür mit Bogen und zwei runde Fenster, warmes Licht
FY = HY + 1.76
TX = 3.15
p += [oval(0.5, 0.95, 0.1, (TX, FY - 0.02, TOP + 0.95), WL, 16, 2.6), rahmen(0.52, 0.97, 0.075, (TX, FY + 0.03, TOP + 0.95), WD, 16), oval(0.2, 0.2, 0.05, (TX, FY + 0.05, TOP + 1.4), LICHT, 10),
      rahmen(0.2, 0.2, 0.035, (TX, FY + 0.07, TOP + 1.4), WD, 10), ico(0.055, (TX + 0.32, FY + 0.08, TOP + 0.9), MESSING, 1)]
def rundfenster(w, z, r):  # w = Winkel an der runden Wand
    dx, dy = schief(z); d = Vector((cos(w), sin(w), 0)); c = Vector((HX + dx, HY + dy, z)) + d * 1.74
    g = [oval(r, r, 0.08, (0, 0, 0), LICHT, 14), rahmen(r, r, 0.07, (0, 0.05, 0), WL, 14), box((r * 2, 0.06, 0.05), (0, 0.05, 0), WL), box((0.05, 0.06, r * 2), (0, 0.05, 0), WL),
         box((r * 2.3, 0.22, 0.16), (0, 0.14, -r - 0.12), WD, 0.02)] + [busch((x_, 0.18, -r + 0.02), 0.13, L3, (1, 1, 0.8), 1, 0.1, R) for x_ in (-r * 0.75, 0, r * 0.75)]
    for x_ in (-r * 0.6, r * 0.1, r * 0.8): g += bluete((x_, 0.32, -r + 0.06), 0.1, ROSA, GELB, 5)
    m_ = Matrix.Translation(c) @ Matrix.Rotation(w - pi / 2, 4, "Z")
    for o in g: o.matrix_world = m_ @ o.matrix_basis
    return g
p += rundfenster(pi / 2 - 0.78, TOP + 1.25, 0.42) + rundfenster(pi + 0.05, TOP + 1.25, 0.36) + rundfenster(-0.05, TOP + 1.25, 0.36)
# Ofenrohr mit Hut, Spitzdach-Fähnchen
p += [rohr([(4.95, -2.9, 9.0), (5.25, -2.9, 9.5), (5.3, -2.9, 10.4)], 0.12, EISEN, 7), dreh([(0.24, 0), (0.14, 0.12), (0.02, 0.2)], 7, EISEN, (5.3, -2.9, 10.5)), rohr([(5.3, -2.9, 10.35), (5.3, -2.9, 10.55)], 0.05, EISEN, 5)]
# Geländer: knorrige Pfosten, drei durchhängende Seile; vorn Lücke für die Leiter (x 1.5 bis 2.5)
gel = [[(1.5, 2.42), (0.62, 2.32), (0.5, 0.9), (0.5, -0.6), (0.5, -2.1), (0.68, -3.95), (2.0, -4.27)], [(2.5, 2.42), (3.9, 2.42), (5.3, 2.42), (6.4, 2.32), (6.5, 0.9), (6.5, -0.6), (6.5, -2.1), (6.32, -3.95), (5.0, -4.27)]]
for g in gel:
    for i, (x, y) in enumerate(g):
        h = 1.15 if i else 1.45
        p.append(rohr([(x, y, DECK - 0.1), (x + R.uniform(-0.04, 0.04), y, TOP + h * 0.5), (x + R.uniform(-0.06, 0.06), y, TOP + h)], [0.1, 0.075, 0.09], RINDE2, 6, 0.1, R))
        p.append(ico(0.11, (x, y, TOP + h), WM, 1))
    for (a_, c_) in zip(g, g[1:]):
        for z, h in ((0.95, 0.12), (0.62, 0.1), (0.3, 0.07)):
            p.append(seil((*a_, TOP + z), (*c_, TOP + z), h, SEIL, 0.032, 6))
for x, y in ((0.5, 0.15), (6.5, 0.15), (6.5, -1.4), (4.6, 2.42)):  # Blumenampeln und Efeu am Geländer
    s = 1 if x > 3.5 else -1; oy = 0.16 if y > 2 else 0; ox = 0 if y > 2 else 0.12 * s
    p += [dreh([(0.13, 0), (0.2, 0.12), (0.22, 0.24)], 7, mat("Ton", (0.82, 0.42, 0.25)), (x + ox, y + oy, TOP + 0.35)), busch((x + ox, y + oy, TOP + 0.7), 0.24, (L2, L3), (1, 1, 0.8), 1, 0.12, R)]
    for w in (0.3, 1.8, 3.2, 4.8): p += bluete((x + ox + cos(w) * 0.2, y + oy + sin(w) * 0.2, TOP + 0.82), 0.1, GELB if x > 5 else ROSA, WEISS if x > 5 else GELB, 5, (cos(w), sin(w), 0.7))
# Schild an der Vorderkante, hängt an zwei Seilen
p.append(oval(1.45, 0.31, 0.09, (4.25, 2.62, 6.18), WL, 16, 5)); p.append(oval(1.53, 0.38, 0.06, (4.25, 2.585, 6.18), WD, 16, 5))
p += [seil((x, 2.6, 6.45), (x, 2.5, TOP + 0.05), 0, SEIL, 0.03, 2) for x in (3.2, 5.3)]
# Wimpelkette vom Dach zum Geländer
for i in range(9):
    t = (i + 0.5) / 9; c = Vector((1.7, -1.1, 8.65)).lerp(Vector((0.62, 2.32, 7.72)), t) - UP * 0.35 * sin(pi * t)
    p.append(flaeche([c + Vector((-0.06, 0.12, 0)), c + Vector((0.06, -0.12, 0)), c - UP * 0.26], [(0, 1, 2)], (ROT, CREME, BLAU, GELB)[i % 4], True))
p.append(seil((1.7, -1.1, 8.65), (0.62, 2.32, 7.72), 0.35, SEIL, 0.015, 9))
# Aufzug-Galgen (der Eimer hängt im Spiel daran)
p += [rohr([(5.55, 1.6, TOP), (5.55, 1.7, 8.0), (5.55, 2.1, 8.75), (5.55, 3.2, 9.0)], [0.12, 0.1, 0.09, 0.08], RINDE2, 6, 0.06, R), rohr([(5.55, 1.7, 7.9), (5.55, 2.6, 8.8)], 0.06, WM, 5),
      cyl(0.17, 0.09, (5.55, 3.05, 8.83), WL, 10, rot=(0, pi / 2, 0)), cyl(0.05, 0.16, (5.55, 3.05, 8.83), EISEN, 6, rot=(0, pi / 2, 0))]
out["BhHuette"] = join(p, "BhHuette")

# Strickleiter mit krummen Sprossen (Ursprung unten, garten.gd LEITER)
s = [rohr([(x, 0.02 * sin(i * 1.2), i * 6.62 / 8) for i in range(9)], 0.035, SEIL, 5) for x in (-0.36, 0.36)]
for i in range(17):
    z = 0.3 + i * 0.38
    s.append(rohr([(-0.46, 0, z + R.uniform(-0.03, 0.03)), (0, 0.02, z - 0.02), (0.46, 0, z + R.uniform(-0.03, 0.03))], [0.05, 0.055, 0.045], (WL, WM, RINDE2)[i % 3], 6))
    s += [ico(0.055, (x, 0, z), SEIL, 1) for x in (-0.36, 0.36)]
s += [rohr([(x, 0, -0.1), (x * 1.05, 0, 0.35)], [0.07, 0.05], WD, 5) for x in (-0.36, 0.36)]
out["BhLeiter"] = join(s, "BhLeiter")
# Hängematte: durchhängendes Tuch mit Fransen, bunte Streifen, Kissen
h = [rohr([(x * 1.04, 0, 0), (x, 0.04, 1.0), (x * 0.97, 0, 2.0)], [0.12, 0.09, 0.1], RINDE2, 6, 0.08, R) for x in (-1.7, 1.7)] + [ico(0.13, (x, 0, 2.0), WM, 1) for x in (-1.65, 1.65)]
def tuch(u, v):  # u -1..1 längs, v -1..1 quer
    b_ = 0.62 * (1 - abs(u) ** 3 * 0.55)
    return Vector((u * 1.25, v * b_, 0.72 + 0.72 * u * u + 0.3 * (1 - u * u) * v * v + 0.02))
F_ = (ROT, ORANGE, CREME, mat("StoffTuerkis", (0.2, 0.62, 0.62)), CREME, ORANGE, ROT)
for j in range(7):
    v0, v1 = -1 + j * 2 / 7, -1 + (j + 1) * 2 / 7
    ringe = [[tuch(-1 + i / 5, v0), tuch(-1 + i / 5, v1), tuch(-1 + i / 5, v1) - UP * 0.035, tuch(-1 + i / 5, v0) - UP * 0.035] for i in range(11)]
    h.append(loft(ringe, F_[j]))
for s_ in (-1, 1):
    h += [seil(tuch(s_, v), (s_ * 1.66, 0, 1.78), 0.02, SEIL, 0.014, 3) for v in (-0.9, -0.45, 0, 0.45, 0.9)] + [rohr([tuch(s_, -1), tuch(s_, 0), tuch(s_, 1)], 0.035, WL, 5)]
h.append(busch((-0.72, 0, 1.16), 0.3, CREME, (0.8, 1.15, 0.42), 2, 0.03, R))
out["BhMatte"] = join(h, "BhMatte")
# Fernrohr aus Messing auf dem Dreibein
f = [rohr([(cos(a) * 0.42, sin(a) * 0.42, 0), (cos(a) * 0.05, sin(a) * 0.05, 1.0)], 0.035, WM, 5) for a in (0.5, 2.6, 4.7)] + [ico(0.1, (0, 0, 1.03), EISEN, 1)]
A = Vector((0, -0.55, 0.98)); B = Vector((0, 0.85, 1.42))
for t0, t1, r_, m_ in ((0, 0.38, 0.085, WD), (0.34, 0.7, 0.115, MESSING), (0.66, 1.0, 0.15, WD), (0.95, 1.03, 0.18, MESSING), (-0.05, 0.03, 0.1, MESSING), (0.33, 0.38, 0.13, MESSING), (0.65, 0.7, 0.165, MESSING)):
    f.append(rohr([A.lerp(B, t0), A.lerp(B, t1)], r_, m_, 9))
out["BhFernrohr"] = join(f, "BhFernrohr")
out["BhLaterne"] = join(laterne(0, 0, 0), "BhLaterne")
e = [dreh([(0.2, 0), (0.24, 0.18), (0.27, 0.4)], 9, WL, (0, 0, -0.75)), dreh([(0.255, 0), (0.262, 0.06)], 9, EISEN, (0, 0, -0.6)), dreh([(0.28, 0), (0.285, 0.06)], 9, EISEN, (0, 0, -0.41)),
     rohr([(-0.27, 0, -0.38), (-0.16, 0, -0.08), (0, 0, 0), (0.16, 0, -0.08), (0.27, 0, -0.38)], 0.018, EISEN, 5)]
e += [ico(0.11, (cos(a) * 0.12, sin(a) * 0.12, -0.36), m_, 1) for a, m_ in ((0.2, ROT), (2.2, ORANGE), (4.3, ROT))]
out["BhEimer"] = join(e, "BhEimer")
out["BhSeil"] = join([cyl(0.022, 1.0, (0, 0, -0.5), SEIL, 5)], "BhSeil")  # 1 m, das Spiel streckt es
# Schaukel unter der Plattform (Ursprung oben)
s = [rohr([(x, 0, 0), (x, 0, -5.55)], 0.028, SEIL, 5) for x in (-0.42, 0.42)] + [oval(0.6, 0.2, 0.09, (0, 0, 0), WL, 12, 4)]
s[-1].rotation_euler = (pi / 2, 0, 0); s[-1].location = (0, 0, -5.58)
s += [ico(0.06, (x, 0, -5.66), SEIL, 1) for x in (-0.42, 0.42)]
out["BhSchaukel"] = join(s, "BhSchaukel")

# ================================================================ Gewächshaus der Gärtnerei: x -5.96..-0.04, y -3.5..3.5
GR = mat("StielMint", (0.55, 0.85, 0.72)); GR2 = mat("StielWeiss", (0.93, 0.95, 0.88)); SOCK = mat("Ziegelrot", (0.8, 0.43, 0.3)); SOCK2 = mat("ZiegelHell", (0.9, 0.56, 0.4))
GX, GB, GY = -3.0, 2.92, 3.44
PR = [(1.0, 0.6), (1.0, 1.75), (0.95, 2.35), (0.8, 2.95), (0.55, 3.4), (0.26, 3.7), (0.0, 4.15)]  # Zwiebel-Giebel
punkt = lambda i, s, y: Vector((GX + s * PR[i][0] * GB, y, PR[i][1]))
g = []
def mauer(a, c):  # niedrige Ziegelmauer, einzelne Steine
    a, c = Vector((*a, 0)), Vector((*c, 0)); L = (c - a).length; w = math.atan2(c.y - a.y, c.x - a.x)
    for r_ in range(3):
        n = max(2, round(L / 0.62)); ver = 0.5 * (r_ % 2)
        for i in range(n + (1 if ver else 0)):
            t0, t1 = max(0, (i - ver) / n), min(1, (i + 1 - ver) / n); m_ = a.lerp(c, (t0 + t1) / 2)
            g.append(box(((t1 - t0) * L - 0.025, 0.17 + R.uniform(0, 0.03), 0.18), (m_.x, m_.y, 0.1 + r_ * 0.19), R.choice((SOCK, SOCK, SOCK2)), 0, rot=(0, 0, w)))
    m_ = (a + c) / 2
    g.append(box((L + 0.1, 0.24, 0.07), (m_.x, m_.y, 0.61), GR2, 0.015, rot=(0, 0, w)))
mauer((GX - GB, -GY), (GX + GB, -GY)); mauer((GX - GB, -GY), (GX - GB, GY)); mauer((GX + GB, -GY), (GX + GB, GY)); mauer((GX - GB, GY), (GX - 0.66, GY)); mauer((GX + 0.66, GY), (GX + GB, GY))
for i in range(5):  # geschwungene Rippen
    y = -GY + i * GY / 2
    g += [rohr([punkt(j, s, y) for j in range(7)], 0.075 if i in (0, 4) else 0.05, GR, 5) for s in (-1, 1)]
for j in range(1, 6):
    g += [rohr([punkt(j, s, -GY), punkt(j, s, GY)], 0.04, GR2 if j % 2 else GR, 5) for s in (-1, 1)]
g.append(rohr([punkt(6, 0, -GY - 0.15), punkt(6, 0, GY + 0.15)], 0.08, GR, 6))
for y0 in [-GY + 0.4 + i * 0.62 for i in range(12)]:  # Krönchen am First
    g.append(dreh([(0.05, 0), (0.09, 0.08), (0.01, 0.24)], 5, GR2, (GX, y0, 4.2)))
def hoch(x):  # Dachhöhe über x
    u = abs(x - GX) / GB
    for (a_, za), (c_, zc) in zip(PR[1:], PR[2:]):
        if c_ <= u <= a_: return za + (zc - za) * (a_ - u) / (a_ - c_)
    return 1.75
for s in (-1, 1):  # Giebel: Sprossen, vorn mit Türbogen
    for x in (-2.2, -1.45, 1.45, 2.2) if s > 0 else (-2.2, -1.45, -0.7, 0, 0.7, 1.45, 2.2):
        g.append(rohr([(GX + x, s * GY, 0.62), (GX + x, s * GY, hoch(GX + x))], 0.035, GR2, 5))
    g.append(rohr([(GX - GB, s * GY, 1.75), (GX - 0.7 if s > 0 else GX, s * GY, 1.75)], 0.04, GR, 5)); g.append(rohr([(GX + (0.7 if s > 0 else 0), s * GY, 1.75), (GX + GB, s * GY, 1.75)], 0.04, GR, 5))
bo = [(GX + cos(a) * 0.7, GY, 1.75 + sin(a) * 0.62) for a in (i / 8 * pi for i in range(9))]
g += [rohr([(GX + 0.7, GY, 0)] + bo + [(GX - 0.7, GY, 0)], 0.09, GR, 6)]
for a in (0.35, 0.95, 2.19, 2.79): g.append(rohr([(GX + cos(a) * 0.72, GY, 1.77 + sin(a) * 0.66), (GX + cos(a) * 1.7, GY, min(hoch(GX + cos(a) * 1.7), 1.77 + sin(a) * 1.7))], 0.03, GR2, 5))
# Schild und Sonnenblume: das Wahrzeichen am Giebel
g += [oval(1.35, 0.31, 0.1, (GX, GY + 0.16, 2.78), WL, 16, 5), oval(1.43, 0.38, 0.06, (GX, GY + 0.12, 2.78), GR2, 16, 5)]
SB = mat("BlueteSonne", (1.0, 0.72, 0.1)); KERN = mat("Korbbraun", (0.42, 0.24, 0.12))
SBZ = 4.25
g += bluete((GX, GY + 0.2, SBZ), 0.85, SB, KERN, 13) + bluete((GX, GY + 0.24, SBZ), 0.62, GELB, KERN, 11) + [dreh([(0.3, 0), (0.27, 0.07), (0.1, 0.1)], 12, KERN, (0, 0, 0))]
g[-1].rotation_euler = (-pi / 2, 0, 0); g[-1].location = (GX, GY + 0.25, SBZ)
# Ranken und Rosen über der Tür, Tontöpfe an der Mauer
for s in (-1, 1):
    pts = [(GX + s * 0.86, GY + 0.1, 0.05), (GX + s * 0.92, GY + 0.14, 0.7), (GX + s * 0.82, GY + 0.12, 1.4), (GX + s * 0.86, GY + 0.12, 2.0), (GX + s * 0.55, GY + 0.12, 2.42)]
    g.append(rohr(pts, [0.05, 0.045, 0.04, 0.035, 0.02], RINDE, 5))
    for i in range(7):
        t = i / 6 * 3.99; q = Vector(pts[int(t)]).lerp(Vector(pts[int(t) + 1]), t % 1)
        g.append(busch(q + Vector((R.uniform(-0.08, 0.08), 0.03, 0)), 0.17, (L2, L3), (1, 0.7, 1), 1, 0.15, R))
        if i % 2: g += bluete(q + Vector((0, 0.17, 0.05)), 0.13, ROSA, GELB, 6)
TON = mat("Ton", (0.82, 0.42, 0.25))
for x, y, h_ in ((-5.2, 3.0, 0.5), (-0.6, 3.0, 0.42), (-5.5, -3.05, 0.45), (-3.0, -3.0, 0.55), (-0.6, -3.05, 0.4)):
    g += [dreh([(h_ * 0.32, 0), (h_ * 0.46, h_ * 0.8), (h_ * 0.52, h_ * 0.82), (h_ * 0.52, h_)], 8, TON, (x, y, 0)), busch((x, y, h_ * 1.35), h_ * 0.62, (L1, L2, L3), (1, 1, 1.1), 1, 0.12, R)]
    for w in (0.5, 2.6, 4.7): g += bluete((x + cos(w) * h_ * 0.5, y + sin(w) * h_ * 0.5, h_ * 1.6), 0.12, (ROSA, GELB, WEISS)[int(w) % 3], GELB, 6, (cos(w), sin(w), 0.8))
out["GwHaus"] = join(g, "GwHaus")
# Glas (Material setzt das Spiel): Dachstreifen und Giebel mit Türlücke
v, fc = [], []
def quad(*q): fc.append(tuple(range(len(v), len(v) + len(q)))); v.extend(q)
for j in range(6):
    for s in (-1, 1): quad(punkt(j, s, -GY + 0.04), punkt(j, s, GY - 0.04), punkt(j + 1, s, GY - 0.04), punkt(j + 1, s, -GY + 0.04))
for s in (-1, 1):
    xs = [GX - GB, -5.6, -5.0, -4.4, -3.7, GX - 0.01, GX + 0.01, -2.3, -1.6, -1.0, -0.4, GX + GB]
    for a_, c_ in zip(xs, xs[1:]):
        u = 2.35 if s > 0 and abs((a_ + c_) / 2 - GX) < 0.69 else 0.64
        quad(Vector((a_, s * GY, u)), Vector((c_, s * GY, u)), Vector((c_, s * GY, hoch(c_))), Vector((a_, s * GY, hoch(a_))))
out["GwGlas"] = join([flaeche(v, fc, mat("Glas", (0.75, 0.92, 1.0)), True)], "GwGlas")
# Hochbeet aus runden Pfählen, vorn ein Namensbrett; Erde trocken und nass
be = []
for i in range(26):
    t = i / 26 * tau; ex = lambda c: math.copysign(abs(c) ** 0.45, c)
    be.append(cyl(0.105, 0.34 + R.uniform(-0.05, 0.05), (ex(cos(t)) * 0.8, ex(sin(t)) * 0.6, 0.16), (WL, WM, RINDE2)[i % 3], 6))
be += [oval(0.52, 0.17, 0.05, (0, 0.76, 0.34), WL, 14, 5), oval(0.56, 0.21, 0.04, (0, 0.735, 0.34), WD, 14, 5)] + [rohr([(x, 0.72, 0), (x, 0.72, 0.3)], 0.035, WD, 5) for x in (-0.35, 0.35)]
out["GwBeet"] = join(be, "GwBeet")
for nm, m_ in (("GwErde", mat("Erde", (0.42, 0.27, 0.16))), ("GwErdeNass", mat("ErdeNass", (0.25, 0.15, 0.09)))):
    er = [prism([(math.copysign(abs(cos(k_ / 18 * tau)) ** 0.5, cos(k_ / 18 * tau)) * 0.73, math.copysign(abs(sin(k_ / 18 * tau)) ** 0.5, sin(k_ / 18 * tau)) * 0.53) for k_ in range(18)], 0.2, (0, 0, 0.19), m_, plane="XY")]
    er += [stein((-0.5 + 0.25 * i, 0.26 * (1 if i % 2 else -1), 0.29), 0.13, m_, R, 0.5) for i in range(5)]
    out[nm] = join(er, nm)

# ================================================================ Kapi-Stall (kapistall.gd): Gehege 8 x 6, Tor x -1..1
FELL = mat("Fell", (0.68, 0.45, 0.26)); FELL2 = mat("FellHell", (0.84, 0.63, 0.4)); NASE = mat("FellNase", (0.36, 0.22, 0.14)); KO = mat("StielKoralle", (0.9, 0.44, 0.33)); KO2 = mat("StielKoralleHell", (0.96, 0.58, 0.44))
def oval_ring(x, y, z, rx, rz, n=14, e=3.0):
    f_ = lambda c: math.copysign(abs(c) ** (2 / e), c)
    return [(x + f_(cos(k_ / n * tau)) * rx, y, z + f_(sin(k_ / n * tau)) * rz) for k_ in range(n)]
def kapi_kopf(x, y, z, r):  # großes Relief: Kapi-Gesicht, schaut nach vorn (+Y)
    q = [oval(r * 1.28, r * 1.28, 0.12, (x, y, z), KO, 18), rahmen(r * 1.28, r * 1.28, 0.09, (x, y + 0.04, z), WL, 18)]
    q.append(loft([oval_ring(x, y + 0.08 + r * d, z + r * h, r * rx, r * rz, 16, 3.4) for d, h, rx, rz in ((0.0, 0.1, 0.8, 0.92), (0.3, 0.08, 0.76, 0.86), (0.5, -0.12, 0.72, 0.64))], FELL))
    q.append(loft([oval_ring(x, y + 0.08 + r * d, z + r * h, r * rx, r * rz, 16, 3.4) for d, h, rx, rz in ((0.4, -0.3, 0.74, 0.52), (0.85, -0.33, 0.68, 0.48), (1.0, -0.35, 0.54, 0.38))], FELL2))
    q.append(loft([oval_ring(x, y + 0.08 + r * d, z - r * 0.06, r * rx, r * rz, 12, 2.6) for d, rx, rz in ((0.8, 0.6, 0.2), (1.03, 0.52, 0.16))], NASE))
    for s in (-1, 1):  # kleine Ohren an den Ecken, schmale Augen weit oben, Nasenlöcher weit auseinander: Wasserschwein, kein Bär
        q += [busch((x + s * r * 0.66, y + 0.16, z + r * 0.98), r * 0.17, NASE, (1, 0.6, 1.2), 1, 0.05, R), box((r * 0.2, 0.06, r * 0.1), (x + s * r * 0.5, y + 0.08 + r * 0.42, z + r * 0.52), SCHWARZ, 0.01, rot=(0, s * 0.2, 0)),
              ico(r * 0.085, (x + s * r * 0.33, y + 0.08 + r * 1.04, z - r * 0.04), SCHWARZ, 1)]
    q += [rohr([(x, y + 0.08 + r * 1.0, z - r * 0.24), (x, y + 0.08 + r * 1.0, z - r * 0.46)], r * 0.03, NASE, 4), rohr([(x - r * 0.38, y + 0.08 + r * 0.95, z - r * 0.5), (x, y + 0.08 + r * 1.0, z - r * 0.46), (x + r * 0.38, y + 0.08 + r * 0.95, z - r * 0.5)], r * 0.035, NASE, 4)]
    q += [busch((x, y + 0.2, z + r * 1.2), r * 0.3, ORANGE, (1, 1, 0.85), 2, 0.02, R)] + [flaeche([(x, y + 0.2, z + r * 1.44), (x + a_ * r * 0.18, y + 0.32, z + r * 1.56), (x + a_ * r * 0.42, y + 0.2, z + r * 1.52), (x + a_ * r * 0.18, y + 0.08, z + r * 1.5)], [(0, 1, 2, 3)], L3, True) for a_ in (-1, 1)]  # Mandarine auf dem Kopf
    return q
def rundzaun(a, c):  # Pfosten mit Kuppe, zwei krumme Rundhölzer
    a, c = Vector((*a, 0)), Vector((*c, 0)); n = max(1, round((c - a).length / 1.25)); q = []
    for i in range(n + 1):
        u = a.lerp(c, i / n); q += [rohr([u - UP * 0.1, u + UP * 0.92], [0.13, 0.11], RINDE2, 7, 0.06, R), dreh([(0.12, 0), (0.07, 0.06), (0.01, 0.08)], 7, WL, (u.x, u.y, 0.92))]
        if i < n:
            w = a.lerp(c, (i + 1) / n)
            for z in (0.36, 0.7): q.append(rohr([u + UP * (z + R.uniform(-0.04, 0.04)), (u + w) / 2 + UP * (z + R.uniform(-0.05, 0.05)), w + UP * (z + R.uniform(-0.04, 0.04))], [0.07, 0.06, 0.07], WL if z > 0.5 else WM, 6, 0.06, R))
    return q
s = rundzaun((-3.92, -2.95), (3.92, -2.95)) + rundzaun((-3.92, -2.95), (-3.92, 2.95)) + rundzaun((3.92, -2.95), (3.92, 2.95)) + rundzaun((-3.92, 2.95), (-1.05, 2.95)) + rundzaun((1.05, 2.95), (3.92, 2.95))
s += [rohr(bez((x * 1.0, 2.95, 0), (x * 1.12, 2.95, 1.2), (x * 1.05, 2.95, 2.0), (x * 0.72, 2.95, 2.72), 7), [0.2, 0.17, 0.16, 0.15, 0.15, 0.14, 0.13], RINDE, 7, 0.08, R) for x in (-1.15, 1.15)]
s += [rohr([(-1.5, 2.95, 2.5), (-0.7, 2.95, 2.68), (0, 2.95, 2.74), (0.7, 2.95, 2.68), (1.5, 2.95, 2.5)], [0.1, 0.14, 0.15, 0.14, 0.1], RINDE2, 7, 0.06, R)]
s += [oval(1.25, 0.27, 0.09, (0, 3.14, 2.42), WL, 16, 5), oval(1.32, 0.33, 0.05, (0, 3.1, 2.42), KO, 16, 5)] + kapi_kopf(0, 3.0, 3.35, 0.62)
s += [busch((x, 2.98, 2.62), 0.26, (L2, L3), (1.2, 0.8, 0.8), 1, 0.12, R) for x in (-1.35, 1.35)]
s += [flaeche([Vector((-3.6 + i * 0.83, -2.4 + (i * 1.7) % 4.3, 0.03)) + Vector((cos(a), sin(a), 0)) * 0.3 for a in (0, 2.1, 4.2)], [(0, 1, 2)], STROH, True) for i in range(9)]
out["KsGehege"] = join(s, "KsGehege")
tr = [loft([[(x, y * 0.16, 0.12), (x, y * 0.3, 0.42), (x, y * 0.24, 0.42), (x, y * 0.12, 0.2)] for x in (-0.78, 0.78)], WM) for y in (-1, 1)]
tr += [box((1.56, 0.34, 0.08), (0, 0, 0.14), WM), rohr([(-0.85, 0, 0.4), (-0.85, 0, 0.14)], 0.05, WD, 5)]
tr += [prism([(-0.18, 0.06), (0.18, 0.06), (0.34, 0.46), (-0.34, 0.46)], 0.08, (x, 0, 0), WD, plane="YZ") for x in (-0.8, 0.8)]
tr += [cyl(0.06, 0.16, (x, y, 0.06), WD, 6) for x in (-0.65, 0.65) for y in (-0.13, 0.13)] + [busch((x, 0, 0.36), 0.26, STROH, (1.2, 0.75, 0.5), 1, 0.15, R) for x in (-0.45, 0, 0.45)]
tr += [ico(0.09, (-0.3, 0.05, 0.5), ORANGE, 1), ico(0.08, (0.25, -0.05, 0.5), L3, 1)]
out["KsTrog"] = join(tr, "KsTrog")
sc = [rohr([(x, -0.06, -0.1), (x, -0.05, 0.9), (x * 0.96, -0.05, 1.85)], [0.1, 0.08, 0.09], RINDE2, 6, 0.08, R) for x in (-0.8, 0.8)] + [oval(0.92, 0.52, 0.09, (0, 0.03, 1.22), WL, 16, 5), oval(1.0, 0.6, 0.05, (0, 0.0, 1.22), KO, 16, 5)]
sc += [box((1.0, 0.44, 0.08), (x_ * 0.46, 0, 1.94), (KO2, KO)[x_ > 0], 0.02, rot=(0, x_ * 0.28, 0)) for x_ in (-1, 1)]
out["KsSchild"] = join(sc, "KsSchild")
# Stufe 2: dickes rundes Strohdach auf krummen Pfosten, dahinter die korallenrote Bretterwand
d_ = [rohr([(x, y, 0), (x * 0.99, y, 1.2), (x * 0.95, y * 0.98 - 0.02, 2.55)], [0.16, 0.13, 0.15], RINDE, 6, 0.08, R) for x, y in ((-3.7, -0.6), (3.7, -0.6), (-3.7, -2.72), (3.7, -2.72))]
for i in range(23):
    x = -3.52 + i * 0.32
    d_.append(box((0.3, 0.07, 1.6), (x, -2.79, 1.72), KO2 if i % 3 == 0 else KO, 0.01))
d_ += [rahmen(0.32, 0.32, 0.06, (x, -2.73, 1.75), WEISS, 12) for x in (-1.9, 1.9)] + [oval(0.32, 0.32, 0.1, (x, -2.79, 1.75), LICHT, 12) for x in (-1.9, 1.9)]
se = lambda c: math.copysign(abs(c) ** 0.62, c)
def stroh(rx, ry, z, n=26, w=0.0): return [(se(cos(a)) * rx, -1.65 + se(sin(a)) * ry + w * 0, z + 0.05 * sin(a * 9 + z * 3)) for a in (k_ / n * tau for k_ in range(n))]
for i, (rx, ry, z, h_) in enumerate(((4.25, 1.8, 2.42, 0.62), (3.85, 1.52, 2.86, 0.55), (3.3, 1.15, 3.28, 0.45), (2.5, 0.72, 3.62, 0.34))):  # Lage über Lage
    d_.append(loft([stroh(rx * 0.93, ry * 0.9, z + 0.02), stroh(rx, ry, z), stroh(rx * 0.99, ry * 0.97, z + 0.16), stroh(rx * 0.84, ry * 0.66, z + h_)], STROH if i % 2 == 0 else STROH2))
d_.append(rohr([(-2.3, -1.65, 3.9), (-1.1, -1.65, 4.03), (0, -1.65, 4.08), (1.1, -1.65, 4.03), (2.3, -1.65, 3.9)], [0.14, 0.19, 0.2, 0.19, 0.14], STROH2, 7, 0.1, R))
for x in (-1.8, -0.9, 0, 0.9, 1.8): d_.append(rahmen(0.2, 0.2, 0.035, (0, 0, 0), WD, 8)); d_[-1].rotation_euler = (0, 0, pi / 2); d_[-1].location = (x, -1.65, 4.0)
for s_ in (-1, 1): d_ += [o_ for o_ in laterne(s_ * 3.45, -0.2, 2.46)]
out["KsDach"] = join(d_, "KsDach")
# Stufe 3: Heuboden: runde Ballen und ein loser Haufen
he = []
for x, z in ((-0.5, 0.36), (0.72, 0.36), (0.1, 0.96)):
    he += [cyl(0.37, 0.74, (x, -2.35, z), STROH, 12, rot=(pi / 2, 0, 0)), cyl(0.3, 0.76, (x, -2.35, z), STROH2, 10, rot=(pi / 2, 0, 0)), cyl(0.18, 0.78, (x, -2.35, z), STROH, 9, rot=(pi / 2, 0, 0))]
he += [busch((1.42, -2.45, 0.1), 0.42, STROH, (1, 0.7, 0.8), 1, 0.16, R), rohr([(1.35, -2.2, 0.0), (1.1, -2.62, 1.5)], 0.03, WL, 5), rohr([(1.12, -2.6, 1.35), (1.0, -2.62, 1.55), (1.0, -2.7, 1.85)], 0.02, EISEN, 4), rohr([(1.12, -2.6, 1.35), (1.2, -2.62, 1.55), (1.2, -2.7, 1.85)], 0.02, EISEN, 4)]
out["KsHeu"] = join(he, "KsHeu")
# Stufe 4: runder Badeteich mit Feldsteinen, Seerosen, Schilf
te = [prism([(cos(a) * 1.02 * (1 + 0.05 * sin(a * 3)), sin(a) * 0.7 * (1 + 0.05 * cos(a * 4))) for a in (k_ / 18 * tau for k_ in range(18))], 0.1, (0, 0, 0.09), mat("Water", (0.24, 0.6, 0.78)), plane="XY")]
for i in range(17):
    a = i / 17 * tau; te.append(stein((cos(a) * 1.08, sin(a) * 0.76, 0.1), 0.17 + 0.05 * (i % 3 == 0), STEIN if i % 2 else STEIN2, R))
for x, y in ((-0.6, 0.3), (0.55, -0.42)):
    te.append(cyl(0.16, 0.02, (x, y, 0.155), L2, 9))
te += bluete((-0.6, 0.3, 0.19), 0.13, ROSA, GELB, 7, (0, 0.2, 1))
for x, y, h_ in ((-1.02, -0.55, 0.9), (-0.92, -0.66, 1.15), (-1.1, -0.42, 0.75)): te += [rohr([(x, y, 0), (x + 0.04, y, h_)], 0.018, L2, 4), rohr([(x + 0.04, y, h_ - 0.22), (x + 0.045, y, h_)], 0.045, NASE, 6)]
out["KsTeich"] = join(te, "KsTeich")

# ================================================================ Tierhaus: rundes Fass-Haus mit Katzenohren und großer Pfote
V1 = mat("DachLila", (0.5, 0.33, 0.7)); V2 = mat("DachLilaHell", (0.62, 0.45, 0.82)); V3 = mat("DachLilaTief", (0.4, 0.25, 0.58)); PU = mat("StielCreme", (0.96, 0.84, 0.62)); PU2 = mat("StielCremeDunkel", (0.87, 0.7, 0.46))
t = [dreh([(1.35, 0), (1.35, 0.1), (1.25, 0.16)], 14, STEIN, (0, 0, 0), 1, 1)]
for i in range(20):
    a0, a1 = i / 20 * tau + 0.012, (i + 1) / 20 * tau - 0.012
    t.append(loft([[(cos(a) * rr, sin(a) * rr, z) for a, rr in ((a0, r_), (a1, r_), (a1, r_ - 0.1), (a0, r_ - 0.1))] for z, r_ in ((0.14, 1.0), (0.75, 1.13), (1.35, 1.1), (1.8, 0.98))], PU if i % 2 else PU2))
for z, r_ in ((0.42, 1.09), (1.42, 1.1)): t.append(dreh([(r_, 0), (r_ + 0.02, 0.05), (r_, 0.1)], 18, V3, (0, 0, z)))
t += runddach([(1.5, 1.68), (1.28, 1.95), (0.98, 2.22), (0.62, 2.48), (0.26, 2.68), (0.06, 2.95)], (V1, V2, V1, V3), breit=0.42, dick=0.08, rnd=R)
for s_ in (-1, 1):  # Ohren
    t += [prism([(-0.36, 0), (0.36, 0), (0.08 * s_, 0.72)], 0.2, (0, 0, 0), V1, 0.03, plane="XZ"), prism([(-0.2, 0), (0.2, 0), (0.05 * s_, 0.42)], 0.05, (0, 0, 0), ROSA, plane="XZ")]
    for o_, y_ in ((t[-2], 0.62), (t[-1], 0.75)): o_.rotation_euler = (-0.12, s_ * 0.22, 0); o_.location = (s_ * 0.72, y_, 2.18)
t += [oval(0.44, 0.44, 0.08, (0, 1.1, 0.72), SCHWARZ, 16), rahmen(0.47, 0.47, 0.085, (0, 1.12, 0.72), V1, 16)]
t += [busch((s_ * 0.2, 1.14, 0.66), 0.045, GLUT, (1, 0.5, 1.3), 1, 0, R) for s_ in (-1, 1)]  # zwei Augen im Dunkeln
ps = [oval(0.46, 0.46, 0.1, (0, 0, 0), PU, 18), rahmen(0.46, 0.46, 0.06, (0, 0.02, 0), WL, 18)] + pfote(0, 0.08, -0.03, 0.34, V3)  # Pfoten-Scheibe auf dem Dach
for o_ in ps: o_.matrix_world = Matrix.Translation((0, 1.32, 2.06)) @ Matrix.Rotation(0.42, 4, "X") @ o_.matrix_basis
t += ps
KISS = ROT
t += [dreh([(0.2, 0), (0.26, 0.05), (0.2, 0.13), (0.16, 0.08)], 10, BLAU, (0.85, 1.35, 0)), ico(0.07, (0.82, 1.36, 0.12), ORANGE, 1), ico(0.06, (0.9, 1.3, 0.12), WM, 1),
      busch((-0.85, 1.35, 0.1), 0.3, KISS, (1.15, 0.9, 0.4), 2, 0.03, R), ico(0.1, (-0.4, 1.55, 0.1), L3, 1)]
out["Tierhaus"] = join(t, "Tierhaus")

# ================================================================ Natur-Ecke: Mondtor-Laube mit geschwungenem Dach über der Bonsai-Bank
JA = mat("StielZinnober", (0.84, 0.3, 0.17)); JA2 = mat("StielZinnoberTief", (0.62, 0.19, 0.12)); T1 = mat("DachTuerkis", (0.18, 0.52, 0.5)); T2 = mat("DachTuerkisHell", (0.28, 0.64, 0.58)); T3 = mat("DachTuerkisTief", (0.12, 0.4, 0.42)); WAND = mat("Putz", (0.95, 0.88, 0.7))
n = [oval(2.68, 0.55, 0.1, (0, 0, 0), WL, 20, 6)]
n[-1].rotation_euler = (pi / 2, 0, 0); n[-1].location = (0, 0, 0.77)  # Bank, Oberkante 0.82 wie bisher
n += [prism([(-2.6, 0.55), (2.6, 0.55), (2.5, 0.72), (-2.5, 0.72)], 0.07, (0, 0.42, 0), JA, plane="XZ"), box((5.0, 0.7, 0.06), (0, -0.02, 0.24), WM, 0.02)]
for x in (-2.3, 0, 2.3): n += [rohr([(x * 1.03, y * 1.15, 0), (x, y, 0.3), (x * 0.98, y, 0.73)], [0.11, 0.08, 0.1], JA2, 6) for y in (-0.36, 0.36)]
# Wand mit großem rundem Mondfenster in der Mitte und zwei kleinen Gittern
ro = 0.92; WZ = 1.77
aussen = lambda a: (max(-2.7, min(2.7, cos(a) / max(abs(cos(a)) / 2.7, abs(sin(a)) / (1.14 if sin(a) > 0 else 0.98)))), WZ + max(-0.98, min(1.14, sin(a) / max(abs(cos(a)) / 2.7, abs(sin(a)) / (1.14 if sin(a) > 0 else 0.98)))))
wi = sorted(set([i / 24 * tau for i in range(24)] + [math.atan2(sy_, sx_ * 2.7) % tau for sx_ in (-1, 1) for sy_ in (1.14, -0.98)]))
for a0, a1 in zip(wi, wi[1:] + [wi[0] + tau]):
    if a1 - a0 < 1e-4: continue
    n.append(prism([(cos(a0) * ro, WZ + sin(a0) * ro * 0.97), aussen(a0), aussen(a1), (cos(a1) * ro, WZ + sin(a1) * ro * 0.97)], 0.1, (0, -0.76, 0), WAND, plane="XZ"))
n.append(rahmen(ro, ro * 0.97, 0.085, (0, -0.74, WZ), JA, 24))
n += [rohr([(-0.95, -0.76, WZ - 0.2), (-0.3, -0.74, WZ + 0.05), (0.25, -0.76, WZ + 0.02), (0.85, -0.76, WZ + 0.35)], [0.06, 0.05, 0.04, 0.025], RINDE, 5), rohr([(-0.3, -0.75, WZ + 0.05), (0.0, -0.75, WZ + 0.55)], [0.04, 0.02], RINDE, 5)]
for x, z in ((-0.62, 0.05), (-0.2, 0.2), (0.0, 0.58), (0.25, 0.1), (0.62, 0.3), (0.85, 0.42), (-0.05, 0.38)): n += bluete((x, -0.68, WZ + z), 0.15, ROSA, WEISS, 5)
for sx_ in (-1, 1):
    n += [rahmen(0.36, 0.5, 0.05, (sx_ * 1.85, -0.72, WZ + 0.1), JA, 12), oval(0.36, 0.5, 0.05, (sx_ * 1.85, -0.72, WZ + 0.1), T2, 12)] + [rohr([(sx_ * 1.85 + q_, -0.68, WZ - 0.32), (sx_ * 1.85 + q_, -0.68, WZ + 0.52)], 0.022, JA2, 4) for q_ in (-0.16, 0, 0.16)]
    n += [rohr([(sx_ * 2.75, -0.76, 0), (sx_ * 2.75, -0.76, 2.95)], 0.12, JA, 8), stein((sx_ * 2.75, -0.76, 0.05), 0.24, STEIN, R), rohr(bez((sx_ * 2.75, -0.7, 2.2), (sx_ * 2.75, -0.1, 2.3), (sx_ * 2.75, 0.2, 2.5), (sx_ * 2.75, 0.35, 2.98), 6), 0.06, JA2, 5)]
# Dach: Pagoden-Schwung, die Ecken ziehen hoch
def dachz(x, t_):  # t_ 0 Traufe .. 1 First
    return 2.86 + 0.6 * t_ ** 1.5 + 0.28 * (abs(x) / 3.1) ** 3 * (1 - t_ * 0.35)
for s_ in (-1, 1):
    for i in range(16):
        x0, x1 = -3.0 + i * 0.375, -3.0 + (i + 1) * 0.375 - 0.03
        for j in range(3):
            t0, t1 = j / 3 - 0.05, (j + 1) / 3
            yy = lambda t_: -0.2 + s_ * 1.0 * (1 - t_)
            hh = 0.075 + 0.02 * (i % 2)
            v_ = [(x_, yy(t_), dachz(x_, max(0, t_)) + (0.03 if t_ == t0 else 0) + h_) for t_ in (t0, t1) for x_ in (x0, x1) for h_ in (0, hh)]
            n.append(flaeche(v_, [(0, 2, 3, 1), (4, 5, 7, 6), (1, 3, 7, 5), (0, 4, 6, 2), (0, 1, 5, 4), (2, 6, 7, 3)], (T1, T2, T1, T3)[(i + j) % 4]))
n.append(rohr([(x, -0.2, dachz(x, 1) + 0.1 + (0.14 if abs(x) > 3 else 0)) for x in (-3.25, -2.6, -1.5, 0, 1.5, 2.6, 3.25)], [0.07, 0.12, 0.12, 0.12, 0.12, 0.12, 0.07], JA, 7))
for sx_ in (-1, 1): n += [o_ for o_ in laterne(sx_ * 2.9, 0.62, 3.0, JA2)]
out["NaturLaube"] = join(n, "NaturLaube")
# Buchpult: Baumstumpf mit Wurzeln, schräge Platte wie bisher (das Buch liegt darauf)
pu = [loft([[(cos(a) * r_ * (1.15 if k_ % 2 else 0.95), sin(a) * r_ * 0.85 * (1.15 if k_ % 2 else 0.95), z) for k_, a in enumerate(i / 10 * tau for i in range(10))] for z, r_ in ((0, 0.36), (0.18, 0.25), (0.55, 0.2), (0.92, 0.27))], RINDE2),
      busch((0.22, 0.12, 0.12), 0.13, MOOS, (1, 1, 0.6), 1, 0.1, R)]
pu += [oval(0.55, 0.38, 0.07, (0, 0, 0), WL, 16, 5)]; pu[-1].rotation_euler = (pi / 2 - 0.35, 0, 0); pu[-1].location = (0, 0.02, 1.02)
pu += [rohr([(-0.45, 0.375, 0.93), (0.45, 0.375, 0.93)], 0.04, WD, 5)]
pu += [oval(0.4, 0.13, 0.05, (0, 0.24, 0.58), WL, 14, 5)]
out["NaturPult"] = join(pu, "NaturPult")

# ================================================================ Geschenke-Baum: geschwungene Äste-Röcke, rote Schleifen, dicke Kugeln
TA = (mat("TanneTief", (0.08, 0.33, 0.24)), mat("Tanne", (0.14, 0.47, 0.29)), mat("TanneHell", (0.3, 0.62, 0.34)))
GO = mat("Gold", (1.0, 0.78, 0.25), 0.8, 0.3); KU = (mat("KugelRot", (0.92, 0.2, 0.2)), GO, mat("KugelBlau", (0.25, 0.55, 0.98)), mat("KugelRosa", (0.98, 0.5, 0.76)), mat("KugelWeiss", (0.97, 0.95, 0.9)))
KETTE = mat("Lichterkette", (1.0, 0.85, 0.5), emit=(1.0, 0.7, 0.3)); STERN = mat("Stern", (1.0, 0.85, 0.3), emit=(1.0, 0.75, 0.2))
w = [dreh([(1.8, 0), (1.8, 0.12), (1.68, 0.2)], 16, mat("DeckeRot", (0.8, 0.2, 0.18))), dreh([(1.86, 0), (1.9, 0.07), (1.84, 0.13)], 16, WEISS), cyl(0.3, 1.5, (0, 0, 0.8), RINDE, 8, r2=0.24)]
ET = [(2.02, 0.95, 1.5), (1.72, 1.85, 1.4), (1.38, 2.7, 1.3), (1.02, 3.5, 1.15), (0.66, 4.2, 0.95)]
for e_, (r_, z0, h_) in enumerate(ET):
    z_n = 22 - e_ * 3
    if z_n % 2: z_n += 1
    def rock(f_, z_, zack, hoch_=0.0): return [(cos(k_ / z_n * tau + e_) * r_ * f_ * (1 + zack * (1 if k_ % 2 else -1)), sin(k_ / z_n * tau + e_) * r_ * f_ * (1 + zack * (1 if k_ % 2 else -1)), z_ + (hoch_ if k_ % 2 else 0)) for k_ in range(z_n)]
    w.append(loft([rock(0.3, z0 + 0.3, 0), rock(0.96, z0 + 0.02, 0.1, 0.1)], TA[0], False, False))
    w.append(loft([rock(0.96, z0 + 0.02, 0.1, 0.1), rock(0.74, z0 + 0.3, 0.08), rock(0.46, z0 + 0.68, 0.05)], TA[1], False, False))
    w.append(loft([rock(0.46, z0 + 0.68, 0.05), rock(0.08, z0 + h_, 0)], TA[2], True, False))
    for j in range(8 - e_):
        a = j * tau / (8 - e_) + e_ * 0.7; w.append(ico(0.17 - 0.013 * e_, (cos(a) * r_ * 0.97, sin(a) * r_ * 0.97, z0 - 0.06), KU[(j + e_ * 2) % 5], 2 if e_ < 2 else 1))
    for j in range(16 - e_ * 2):
        a = j * tau / (16 - e_ * 2); w.append(ico(0.055, (cos(a) * r_ * 0.75, sin(a) * r_ * 0.75, z0 + 0.36 + 0.07 * sin(j * 2.2)), KETTE, 1))
star = [(sin(i / 10 * tau) * (0.48 if i % 2 == 0 else 0.21), cos(i / 10 * tau) * (0.48 if i % 2 == 0 else 0.21)) for i in range(10)]
w += [flaeche([(x, 0, 5.42 + z) for x, z in star] + [(0, 0.16, 5.42), (0, -0.16, 5.42)], [(i, (i + 1) % 10, 10) for i in range(10)] + [((i + 1) % 10, i, 11) for i in range(10)], STERN)]
for s_ in (-1, 1):  # große Schleife vorn
    w += [busch((s_ * 0.24, 1.72, 1.98), 0.23, KU[0], (1.15, 0.5, 0.75), 1, 0.03, R), rohr([(s_ * 0.05, 1.78, 1.95), (s_ * 0.2, 1.95, 1.6), (s_ * 0.3, 1.98, 1.42)], [0.05, 0.07, 0.09], KU[0], 5)]
w.append(ico(0.11, (0, 1.8, 1.97), GO, 1))
out["GBaum"] = join(w, "GBaum")

export(os.path.join(D, "..", "models", "wohnen.glb"), list(out.values()))
for nm, o in out.items(): print("%-12s %5d Dreiecke  %s" % (nm, tri([o]), [round(x, 2) for x in o.dimensions]))
render_icon(os.path.join(D, "..", "icons", "st_tierhaus.png"), [out["Tierhaus"]], 128, cam_dir=(1.0, 1.7, 0.8))
render_icon(os.path.join(D, "..", "icons", "st_gbaum.png"), [out["GBaum"]], 128, cam_dir=(1.0, 1.7, 0.6))
if len(sys.argv) > 1:
    V = sys.argv[1]; G_ = out["GwGlas"]
    for nm, pos in (("BhLeiter", (2.0, 2.6, 0)), ("BhMatte", (3.5, 0.2, TOP)), ("BhFernrohr", (5.8, 1.5, TOP)), ("BhEimer", (5.55, 3.05, 5.0)), ("BhSchaukel", (4.6, 0.4, DECK))): out[nm].location = pos
    bh = [out[x] for x in out if x.startswith("Bh") and x not in ("BhSeil", "BhLaterne")]
    ks = [out[x] for x in ("KsGehege", "KsDach", "KsHeu", "KsSchild", "KsTrog", "KsTeich")]
    out["KsTrog"].location = (-2.6, -2.2, 0); out["KsTeich"].location = (2.4, -1.7, 0); out["KsSchild"].location = (2.4, 3.3, 0)
    for nm, l, c in (("baumhaus", bh, (-0.5, 1.6, 0.25)), ("baumhaus2", [x for x in bh if x.name != "BhKrone"], (0.6, 1.4, 0.75)), ("gewaechshaus", [out["GwHaus"]], (-0.7, 1.5, 0.5)), ("beet", [out["GwBeet"], out["GwErde"]], (0.5, 1.5, 0.9)),
                     ("kapi", ks, (-0.6, 1.5, 0.45)), ("tierhaus", [out["Tierhaus"]], (0.5, 1.6, 0.4)), ("natur", [out["NaturLaube"]], (0.4, 1.6, 0.3)), ("gbaum", [out["GBaum"]], (0.4, 1.6, 0.4))):
        render_icon(os.path.join(V, nm + ".png"), l, 560, cam_dir=c)
