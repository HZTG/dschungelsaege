# Update 198: die 25 Waldlieder bei der Band (waldlieder.gd): Notenrolle auf dem Rücken, Pfosten, Leine und Notenblatt für den Konzert-Bogen,
# dazu für jedes Lied ein eigenes Bild (icons/lied_w1.png ... lied_w25.png). Blender: z oben, Vorderseite +Y (= Godot -Z).
# Aufruf: python art/waldlieder.py [Nummer ...]   (ohne Nummer: Modell und alle Bilder)
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from liedbilder196 import *
from figur_kit import glied
import liedbilder196 as LB
pi = math.pi
def m(n, *c, **k): return mat(n, c, **k)
RI = lambda: m("Rinde", 0.42, 0.27, 0.15)
GR = lambda: m("Laub", 0.36, 0.68, 0.26)
GD = lambda: m("LaubD", 0.2, 0.5, 0.3)
GO = lambda: m("Gelb", 1.0, 0.8, 0.22)
WE = lambda: m("Weiss", 0.98, 0.96, 0.92)
def rohr(p, r, mt, n=7): return dazu(glied(p, r if isinstance(r, list) else [r] * len(p), mt, n))
def stern(x, z, r, mt, y=0.0):
    return dazu(prism([((r if k % 2 == 0 else r * 0.46) * math.cos(pi / 2 + k * pi / 5), (r if k % 2 == 0 else r * 0.46) * math.sin(pi / 2 + k * pi / 5)) for k in range(10)], 0.14, (x, y, z), mt, plane='XZ'))
def bluete(x, z, r, mt, mitte, y=0.0, n=5):
    for k in range(n):
        a = pi / 2 + k * 2 * pi / n; dazu(ico(r * 0.55, (x + math.cos(a) * r * 0.62, y, z + math.sin(a) * r * 0.62), mt, 2, (1, 0.45, 1)))
    dazu(ico(r * 0.35, (x, y + 0.1 * r, z), mitte, 2))
def tanne(x, h, mt, y=0.0):
    dazu(cyl(0.1 * h, 0.35 * h, (x, y, 0.17 * h), RI(), 7))
    for k in range(3): dazu(cyl((0.42 - 0.1 * k) * h, 0.42 * h, (x, y, (0.45 + 0.24 * k) * h), mt, 8, r2=0.03))
def pilz(x, h, kappe, y=0.0):
    dazu(cyl(0.13 * h, 0.7 * h, (x, y, 0.35 * h), WE(), 8), ico(0.42 * h, (x, y, 0.72 * h), kappe, 2, (1, 1, 0.65)))
def wolke(x, z, r, mt=None, y=0.0):
    for q, h, s in ((-0.8, 0, 0.7), (0, 0.18, 1.0), (0.8, 0, 0.75), (0.3, -0.15, 0.8), (-0.35, -0.12, 0.8)): dazu(ico(r * s, (x + q * r, y, z + h * r), mt or WE(), 2, (1, 0.7, 0.8)))
def berg(x, h, b, mt, y=0.0): return dazu(cyl(b, h, (x, y, h / 2), mt, 6, r2=0.02))

def w1():  # Der Bambus-Hüpfer
    g = m("Bambus", 0.62, 0.8, 0.32); r = m("BambusR", 0.42, 0.62, 0.22)
    for x, h in ((-0.6, 2.4), (0.0, 1.9), (0.6, 2.7)):
        dazu(cyl(0.17, h, (x, 0, h / 2), g, 9)); [dazu(cyl(0.2, 0.07, (x, 0, z), r, 9)) for z in (0.5, 1.05, 1.6, 2.15) if z < h]
        dazu(box((0.5, 0.05, 0.16), (x + 0.3, 0, h - 0.3), GR(), rot=(0, -0.5, 0)))
def w2():  # Wiegenlied der Kiefer
    tanne(0.15, 2.3, GD()); g = GO(); dazu(cyl(0.35, 0.12, (-0.85, 0.1, 2.0), g, 14, rot=(pi / 2, 0, 0))); tanne(-0.75, 0.9, GR())
def w3():  # Farn-Tanz
    for k in range(5):
        a = -1.0 + k * 0.5; g = GR() if k % 2 else GD()
        rohr([(0, 0, 0), (math.sin(a) * 1.0, 0, math.cos(a) * 1.1 + 0.1), (math.sin(a) * 1.75, 0, math.cos(a) * 1.55)], [0.08, 0.05, 0.02], g)
        for j in range(5):
            t = 0.45 + j * 0.27; dazu(box((0.62 - j * 0.1, 0.07, 0.17), (math.sin(a) * t, 0, math.cos(a) * t * 1.05 + 0.08), g, rot=(0, a, 0)))
def w4():  # Gummiband-Blues
    b = m("Gummi", 0.25, 0.5, 0.9)
    for r in (0.9, 0.62): rohr([(r * math.cos(t * pi / 8) * (1.15 + 0.2 * math.sin(t)), 0, 1 + r * math.sin(t * pi / 8)) for t in range(17)], 0.1, b if r > 0.7 else m("Gummi2", 0.95, 0.35, 0.3))
def w5():  # Bananen-Galopp
    g = GO()
    for d in (-0.35, 0.1, 0.55): rohr([(-0.9 + 0.3 * k, d * 0.5, 1.5 + d - 0.32 * math.sin(k * pi / 6) * 2.2) for k in range(7)], [0.06, 0.17, 0.22, 0.24, 0.22, 0.17, 0.06], g, 6)
    dazu(ico(0.18, (0.95, 0, 1.7), RI()))
def w6():  # Walzer im Teak-Tal
    berg(-0.7, 2.0, 1.0, GD(), -0.4); berg(0.75, 1.7, 0.95, GR(), -0.4); rohr([(0.0, 0.2, 1.0), (0.15, 0.5, 0.6), (-0.15, 0.8, 0.3), (0.2, 1.1, 0.05)], [0.05, 0.12, 0.18, 0.26], m("Bach", 0.4, 0.75, 0.98)); note((0.25, 0.3, 1.9), 0.9, (0.98, 0.93, 0.8))
def w7():  # Ruf durch den Nebel
    wolke(-0.35, 0.5, 0.5); wolke(0.6, 0.95, 0.42, m("Nebel", 0.8, 0.85, 0.92)); g = GO(); rohr([(-0.9, 0.3, 1.3), (-0.3, 0.3, 1.45), (0.35, 0.3, 1.9)], [0.07, 0.13, 0.22], g); dazu(cyl(0.2, 0.5, (0.65, 0.3, 2.1), g, 10, rot=(0, 1.0, 0), r2=0.55))
def w8():  # Orchideen-Walzer
    p = m("Orchidee", 0.85, 0.4, 0.85); rohr([(-0.6, 0, 0), (-0.3, 0, 1.0), (0.3, 0, 1.9)], 0.06, GR()); bluete(-0.35, 1.0, 0.45, p, GO(), 0.15); bluete(0.35, 1.85, 0.6, p, GO(), 0.15); bluete(0.4, 0.55, 0.35, m("Orchidee2", 0.98, 0.7, 0.9), GO(), 0.15)
def w9():  # Schluchten-Klopfer
    f = m("Fels", 0.72, 0.42, 0.28); [dazu(box((0.7, 0.7, 2.2), (q * 0.95, 0, 1.1), f, taper=(0.75, 0.8))) for q in (-1, 1)]; dazu(cyl(0.45, 0.6, (0, 0.2, 0.6), m("Trommel", 0.85, 0.25, 0.2), 12), cyl(0.47, 0.08, (0, 0.2, 0.92), WE(), 12)); [dazu(cyl(0.05, 0.8, (q * 0.25, 0.2, 1.35), m("Stock", 0.9, 0.7, 0.4), 6, rot=(0, q * 0.5, 0))) for q in (-1, 1)]
def w10():  # Mitternacht im Sumpf
    dazu(cyl(1.0, 0.12, (0, 0, 0.06), m("Sumpf", 0.25, 0.42, 0.3), 14)); g = GO(); dazu(cyl(0.5, 0.12, (0.35, -0.2, 1.9), g, 16, rot=(pi / 2, 0, 0)))
    for x, h in ((-0.65, 1.7), (-0.4, 1.3), (-0.85, 1.1)): dazu(cyl(0.035, h, (x, 0.1, h / 2), GR(), 6), cyl(0.1, 0.4, (x, 0.1, h), RI(), 8))
    lade("tiere", ["Frosch"], 0.75, (0.35, 0.3, 0.1))
def w11():  # Lianen-Schwung
    g = GR(); rohr([(-1.0, 0, 2.4), (-0.7, 0, 1.3), (0, 0, 0.8), (0.7, 0, 1.3), (1.0, 0, 2.4)], 0.09, g); [dazu(box((0.34, 0.05, 0.2), (x, 0.1, z), GD(), rot=(0, r, 0))) for x, z, r in ((-0.95, 1.8, 0.6), (-0.5, 0.95, -0.4), (0.5, 0.95, 0.4), (0.95, 1.8, -0.6))]; lade("affe", AFFE, 1.0, (0, 0.15, 0.85))
def w12():  # Gruß vom Gipfel
    f = m("Fels", 0.55, 0.55, 0.62); berg(0, 2.0, 1.2, f); dazu(cyl(0.5, 0.82, (0, 0, 1.62), WE(), 6, r2=0.03)); rohr([(0, 0, 1.9), (0, 0, 2.7)], 0.04, RI()); dazu(box((0.55, 0.05, 0.34), (-0.3, 0, 2.5), m("Fahne", 0.9, 0.25, 0.2)))
def w13():  # Wasser und Bambus
    g = m("Bambus", 0.62, 0.8, 0.32); dazu(cyl(0.16, 1.7, (-0.2, 0, 1.5), g, 9, rot=(0, 1.15, 0)), cyl(0.14, 1.4, (-0.75, 0, 0.7), g, 9)); b = m("Wasser", 0.4, 0.75, 0.98); [dazu(ico(0.13, (0.68, 0, z), b, 2, (0.8, 0.8, 1.3))) for z in (1.0, 0.65)]; dazu(cyl(0.55, 0.3, (0.65, 0, 0.15), m("Stein", 0.6, 0.6, 0.62), 10), cyl(0.45, 0.06, (0.65, 0, 0.3), b, 10))
def blatt(x, z, r, mt, d, y=0.0):
    p = [(0, 1.0), (0.18, 0.55), (0.42, 0.72), (0.4, 0.4), (0.95, 0.42), (0.6, 0.08), (0.72, -0.3), (0.2, -0.22), (0, -0.4)]
    o = prism([(a * r, b * r) for a, b in p] + [(-a * r, b * r) for a, b in p[-2:0:-1]], 0.08, (0, 0, 0), mt, plane='XZ'); o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(d, 4, 'Y'); dazu(o)
def w14():  # Der fliegende Ahorn
    blatt(0.1, 1.2, 1.1, m("AhornR", 0.9, 0.3, 0.12), 0.4); blatt(-0.95, 0.55, 0.5, m("AhornO", 0.98, 0.62, 0.15), -0.5, 0.2); [dazu(cyl(0.03, 0.8, (-0.7, 0.1, 1.9 + q * 0.25), WE(), 6, rot=(0, pi / 2, 0))) for q in (0, 1)]
def w15():  # Tango der Krabben
    r = m("Krabbe", 0.92, 0.35, 0.2); s = m("AugeS", 0.1, 0.08, 0.08); dazu(ico(0.62, (0, 0, 0.75), r, 2, (1.25, 0.8, 0.75)))
    for q in (-1, 1):
        dazu(ico(0.14, (q * 0.25, 0.35, 1.3), WE(), 2), ico(0.07, (q * 0.25, 0.47, 1.3), s, 2)); rohr([(q * 0.65, 0, 0.85), (q * 1.0, 0, 1.2), (q * 0.9, 0, 1.5)], 0.09, r); dazu(ico(0.27, (q * 0.85, 0, 1.75), r, 2, (0.8, 0.6, 1.1)), box((0.1, 0.4, 0.35), (q * 0.85, 0, 1.98), s))
        for k in range(3): rohr([(q * 0.6, 0.1 * k, 0.6), (q * (0.95 + 0.08 * k), 0.15 * k, 0.45), (q * (1.0 + 0.1 * k), 0.2 * k, 0.02)], 0.06, r)
def w16():  # Heiße Füße
    lade("items", ["stiefel"], 1.2, (0, 0, 0.75)); 
    for x, h in ((-0.6, 0.9), (0.0, 0.6), (0.6, 1.0), (-0.25, 0.75), (0.3, 0.8)): dazu(ico(0.3, (x, 0.2, 0.25), m("Feuer", 1.0, 0.5, 0.1), 2), cyl(0.27, h, (x, 0.2, 0.3 + h / 2), m("Feuer2", 1.0, 0.68, 0.15), 7, r2=0.02))
def w17():  # Langsam wie Asche: eine Schnecke
    a = m("Asche", 0.5, 0.48, 0.5); h = m("Haus", 0.72, 0.42, 0.3); rohr([(-1.0, 0, 0.18), (0, 0, 0.2), (0.75, 0, 0.3), (0.95, 0, 0.8)], [0.06, 0.24, 0.24, 0.22], a); dazu(cyl(0.65, 0.4, (-0.15, 0, 0.95), h, 14, rot=(pi / 2, 0, 0)), cyl(0.42, 0.46, (-0.15, 0, 0.95), m("Haus2", 0.92, 0.65, 0.42), 14, rot=(pi / 2, 0, 0)), cyl(0.2, 0.52, (-0.15, 0, 0.95), h, 12, rot=(pi / 2, 0, 0))); [(rohr([(0.95, q * 0.1, 0.95), (1.05, q * 0.15, 1.35)], 0.04, a), dazu(ico(0.09, (1.05, q * 0.15, 1.4), WE(), 2))) for q in (-1, 1)]
def w18():  # Glitzer-Regen
    for k, (x, z, r) in enumerate(((-0.55, 0.6, 0.42), (0.45, 0.8, 0.55), (-0.1, 1.7, 0.36), (0.75, 1.95, 0.26), (-0.85, 1.75, 0.24))):
        c = m("Kristall%d" % (k % 3), *((0.45, 0.85, 0.98), (0.8, 0.6, 0.98), (0.98, 0.7, 0.88))[k % 3]); dazu(cyl(r * 0.55, r * 1.2, (x, 0, z + r * 0.6), c, 6, r2=0.01), cyl(0.01, r * 0.9, (x, 0, z - r * 0.45), c, 6, r2=r * 0.55))
def w19():  # Pilz-Laternen
    k = m("PilzLicht", 0.4, 0.9, 0.95, emit=(0.1, 0.4, 0.45)); pilz(0, 2.2, k); pilz(-0.85, 1.2, k, 0.3); pilz(0.8, 1.4, m("PilzLicht2", 0.75, 0.5, 1.0, emit=(0.25, 0.1, 0.45)), 0.3)
def w20():  # Über den Wolken
    wolke(-0.1, 0.5, 0.65); wolke(0.7, 1.0, 0.35); r = m("Vogel", 0.95, 0.4, 0.3); dazu(ico(0.28, (0, 0.2, 1.75), r, 2, (1.5, 0.8, 0.9)), ico(0.2, (-0.45, 0.2, 1.95), r, 2), cyl(0.07, 0.25, (-0.7, 0.2, 1.93), GO(), 6, rot=(0, -pi / 2, 0), r2=0.01), box((0.4, 0.05, 0.85), (0.12, 0.2, 2.2), m("Fluegel", 0.98, 0.7, 0.3), rot=(0, 0.35, 0), taper=(0.4, 1)))
def w21():  # Blütenfall
    r = m("Bluete", 1.0, 0.68, 0.8); rohr([(-1.1, 0, 1.9), (-0.2, 0, 2.05), (0.9, 0, 2.4)], [0.13, 0.1, 0.05], RI()); [bluete(x, z, s, r, GO(), 0.15) for x, z, s in ((-0.7, 1.9, 0.38), (0.0, 2.2, 0.45), (0.65, 2.15, 0.36), (-0.3, 1.0, 0.3), (0.5, 0.55, 0.26))]
def w22():  # Goldener Reigen
    g = m("Gold", 1.0, 0.76, 0.18); [dazu(ico(0.24, (0.95 * math.cos(k * pi / 4), 0, 1.15 + 0.95 * math.sin(k * pi / 4)), g, 2)) for k in range(8)]; note((0.25, 0.1, 0.95), 1.3, (0.98, 0.8, 0.3), True)
def w23():  # Sternschnuppen-Walzer
    g = GO(); stern(0.45, 0.75, 0.62, g); [rohr([(0.1 - k * 0.1, -0.1, 1.1 + 0.22 * k - 0.1), (-0.9 - k * 0.05, -0.1, 2.0 + 0.2 * k)], [0.12, 0.02], (g, m("Schweif", 0.55, 0.75, 1.0), m("Schweif2", 0.85, 0.6, 1.0))[k]) for k in range(3)]; stern(-0.75, 0.6, 0.22, WE()); stern(0.75, 2.1, 0.25, WE())
def w24():  # Regenbogen-Treppe
    for k, c in enumerate(((0.92, 0.25, 0.2), (1.0, 0.58, 0.15), (1.0, 0.85, 0.25), (0.35, 0.75, 0.35), (0.3, 0.55, 0.95), (0.6, 0.35, 0.85))): dazu(box((0.4, 0.7, 0.35 * (k + 1)), (1.0 - 0.4 * k, 0, 0.175 * (k + 1)), m("Farbe%d" % k, *c)))
def w25():  # Lied der Uralten
    r = m("Uralt", 0.45, 0.32, 0.22); dazu(cyl(0.75, 1.4, (0, 0, 0.7), r, 10, r2=0.5)); [rohr([(q * 0.4, 0, 0.3), (q * 1.0, 0.1, 0.05)], [0.22, 0.08], r) for q in (-1, 1)]; g = GD(); [dazu(ico(s, (x, 0, z), g if k % 2 else GR(), 2)) for k, (x, z, s) in enumerate(((-0.7, 1.7, 0.55), (0.7, 1.7, 0.55), (0, 2.1, 0.75), (-0.35, 2.4, 0.45), (0.4, 2.4, 0.45)))]
    s = m("AugeS", 0.12, 0.08, 0.06); [dazu(ico(0.1, (q * 0.24, 0.62, 1.0), GO(), 2), box((0.32, 0.12, 0.1), (q * 0.24, 0.64, 1.18), s, rot=(0, q * 0.3, 0))) for q in (-1, 1)]; dazu(ico(0.17, (0, 0.72, 0.8), r, 2), ico(0.35, (0, 0.62, 0.42), WE(), 2, (1, 0.6, 1.2)))

def modell():
    reset(); out = []
    def N(s, name): out.append(join(s, name))
    PA = mat("Papier", (0.97, 0.92, 0.78)); PD = mat("PapierDunkel", (0.86, 0.76, 0.56)); SW = mat("Tinte", (0.13, 0.1, 0.12)); WM = mat("WoodMid", (0.64, 0.43, 0.25)); GOLD = mat("Gold", (0.95, 0.74, 0.25), 0.4, 0.4); ROT = mat("StoffSamt", (0.72, 0.12, 0.16)); LE = mat("Leather", (0.42, 0.24, 0.1)); SEIL = mat("SeilDunkel", (0.25, 0.18, 0.12))
    # Köcher mit gerollten Noten, hängt am Rücken. Ursprung unten in der Mitte
    N([cyl(0.13, 0.62, (0, 0, 0.31), LE, 10), cyl(0.145, 0.06, (0, 0, 0.6), GOLD, 10), cyl(0.145, 0.06, (0, 0, 0.05), GOLD, 10), cyl(0.115, 0.01, (0, 0, 0.632), SW, 10), cyl(0.05, 0.5, (0.03, -0.03, 0.72), PA, 8, rot=(0.08, 0.1, 0)), cyl(0.045, 0.44, (-0.05, 0.03, 0.7), PD, 8, rot=(-0.05, -0.14, 0)), cyl(0.056, 0.05, (0.045, -0.043, 0.8), ROT, 8, rot=(0.08, 0.1, 0)), box((0.02, 0.03, 0.2), (0.0, 0.135, 0.36), SW), box((0.09, 0.03, 0.05), (0.035, 0.135, 0.44), SW), ico(0.045, (-0.02, 0.14, 0.27), SW, 1, (1.2, 0.5, 1))], "Notenkoecher")
    N([cyl(0.055, 2.3, (0, 0, 1.15), WM, 8), ico(0.1, (0, 0, 2.34), GOLD, 2), cyl(0.075, 0.05, (0, 0, 1.45), GOLD, 8), cyl(0.075, 0.05, (0, 0, 2.15), GOLD, 8)], "NotenPfosten")
    N([glied([(-1.5 + 0.3 * k, 0, -0.32 * (k / 10) * (1 - k / 10)) for k in range(11)], [0.016] * 11, SEIL, 5)], "NotenLeine")
    # Blatt: Ursprung oben an der Klammer, Vorderseite trägt später das Bild vom Lied
    s = [box((0.4, 0.02, 0.5), (0, 0, -0.27), PA), box((0.34, 0.03, 0.03), (0, 0, -0.03), PD), box((0.05, 0.06, 0.12), (0, 0, 0.0), ROT, 0.01)]
    for q in (1, -1):
        s += [box((0.34, 0.004, 0.008), (0, q * 0.012, -0.4 - 0.022 * k), SW) for k in range(5)] + [ico(0.022, (x, q * 0.014, z), SW, 1, (1.3, 0.4, 1)) for x, z in ((-0.12, -0.45), (-0.04, -0.43), (0.05, -0.41), (0.13, -0.44))] + [box((0.008, 0.006, 0.07), (x + 0.02, q * 0.014, z + 0.035), SW) for x, z in ((-0.12, -0.45), (-0.04, -0.43), (0.05, -0.41), (0.13, -0.44))]
    N(s, "NotenBlatt")
    export(os.path.join(W, "models", "waldlieder.glb"), out)

if __name__ == "__main__":
    nr = [int(a) for a in sys.argv[1:] if a.isdigit()]
    if not nr: modell()
    from PIL import Image
    for i in nr or range(1, 26):
        reset(); LB.ALLE.clear(); globals()["w%d" % i](); bpy.context.view_layer.update()
        datei = os.path.join(W, "icons", "lied_w%d.png" % i)
        render_icon(datei, LB.ALLE, 256, cam_dir=(0.3, 1.9, 0.5))
        b = Image.open(datei).convert("RGBA"); b = b.crop(b.getbbox()); g = int(max(b.size) * 1.04)
        q = Image.new("RGBA", (g, g)); q.paste(b, ((g - b.size[0]) // 2, (g - b.size[1]) // 2)); q.resize((128, 128), Image.LANCZOS).save(datei)
