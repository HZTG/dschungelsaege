# Update 170 Biber: Figuren (Körper, Kopf, Schwanz, Bein), Damm in drei Stufen, Burg, Ufer, Holzplatz, Seerosen, Fisch
from kit170 import *
BR = mat("FellBiber", (0.5, 0.31, 0.18)); BRH = mat("FellBiberHell", (0.68, 0.47, 0.3)); SW = mat("SchwanzBiber", (0.26, 0.2, 0.18)); NA = mat("NaseBiber", (0.16, 0.1, 0.09)); ZAHN = mat("Zahn", (1.0, 0.93, 0.75)); MATSCH = mat("Matsch", (0.4, 0.28, 0.17), 0.0, 0.5); GRAS = mat("UferGras", (0.4, 0.62, 0.28)); ROHRK = mat("Rohrkolben", (0.42, 0.25, 0.14))
# Biber, 0.8 lang, Ursprung am Boden
k = [knolle((0, -0.04, 0.27), 0.24, 0.34, 0.25, BR, 14, 7), knolle((0, 0.1, 0.24), 0.18, 0.22, 0.2, BRH, 12, 5), knolle((0, -0.22, 0.2), 0.2, 0.18, 0.18, BR, 11, 5)] + [rohr([(x, -0.1 - 0.07 * i, 0.5 - 0.03 * i), (x * 1.1, -0.18 - 0.07 * i, 0.5 - 0.05 * i)], [0.022, 0.004], BRH, 4) for x in (-0.07, 0, 0.07) for i in range(3)]
P(k, "BiberK")
k = [knolle((0, 0.05, 0.05), 0.185, 0.19, 0.165, BR, 13, 7), knolle((0, 0.2, 0.0), 0.125, 0.1, 0.09, BRH, 11, 5), knolle((0, 0.285, 0.045), 0.05, 0.03, 0.035, NA, 9, 4), box((0.036, 0.018, 0.075), (-0.02, 0.27, -0.095), ZAHN, 0.005), box((0.036, 0.018, 0.075), (0.02, 0.27, -0.095), ZAHN, 0.005)]
k += zwei(lambda s: [knolle((s * 0.135, -0.02, 0.185), 0.05, 0.03, 0.05, BR, 9, 4), knolle((s * 0.135, 0.0, 0.185), 0.03, 0.022, 0.03, BRH, 7, 3), kugel((s * 0.085, 0.175, 0.105), 0.04, AUGW, 1, 0.6, 1.1), kugel((s * 0.08, 0.196, 0.103), 0.024, PUP, 1, 0.6, 1.1), kugel((s * 0.073, 0.212, 0.114), 0.008, AUGW), rohr([(s * 0.045, 0.195, 0.155), (s * 0.09, 0.185, 0.17), (s * 0.13, 0.15, 0.155)], 0.012, BR, 4)] + [rohr([(s * 0.09, 0.24, 0.01 - 0.02 * i), (s * 0.24, 0.23, 0.03 - 0.035 * i)], 0.004, SW, 3) for i in range(2)])
P(k, "BiberKopf")
P([knolle((0, -0.24, 0.0), 0.14, 0.25, 0.028, SW, 14, 4), rohr([(0, 0.04, 0.03), (0, -0.08, 0.01)], [0.09, 0.07], BR, 8)] + [rohr([(-0.11 + 0.02 * abs(i), -0.24 + 0.075 * i, 0.027), (0.11 - 0.02 * abs(i), -0.24 + 0.075 * i, 0.027)], 0.006, BRH, 3) for i in range(-2, 3)] + [rohr([(x, -0.06, 0.028), (x * 1.2, -0.42, 0.024)], 0.005, BRH, 3) for x in (-0.05, 0.0, 0.05)], "BiberSchwanz")
P([rohr([(0, 0, 0.03), (0, 0.02, -0.09)], [0.065, 0.045], BR, 8), knolle((0, 0.06, -0.115), 0.055, 0.085, 0.025, NA, 9, 3)], "BiberBein")
# Damm: Äste kreuz und quer, unten Matsch und Steine. Länge 9 (x), Stufe 1 bis 3
def ast(p, q, r, m):
    p, q = Vector(p), Vector(q); d = (q - p); o = [rohr([p, p + d * 0.5 + Vector((0, 0, 0.05)), q], [r, r * 0.95, r * 0.85], m, 7)]
    for e, s in ((p, -1), (q, 1)):
        n = d.normalized() * s; o.append(rohr([e, e + n * r * 0.9], [r * 0.86, 0.012], ST, 7))   # angenagte Spitze
    return o
for st in (1, 2, 3):
    random.seed(5); k = []; b = (2.2, 3.6, 4.7)[st - 1]; h = (0.35, 0.65, 1.0)[st - 1]
    bogen = lambda x: 0.045 * x * x
    for i in range(int(b * 4)): x = -b + (i + 0.5) / 4 * 2 * (b / b) * 0.5 if 0 else -b + 2 * b * (i + 0.5) / int(b * 4); k.append(knolle((x, bogen(x), 0.05), 0.42, 0.5 + 0.12 * st, 0.12 + h * 0.42, MATSCH, 9, 4))
    for i in range(int(b * 5)):
        x = -b + 2 * b * random.random(); z = 0.12 + h * random.random() * (1 - (abs(x) / (b + 0.8)) ** 2); y = bogen(x) + (random.random() - 0.3) * 0.7 * (1.1 - z / (h + 0.4)); a = random.uniform(-0.5, 0.5); l = random.uniform(0.5, 0.95)
        k += ast((x - l * cos(a), y - l * sin(a) * 0.6, z - 0.08), (x + l * cos(a), y + l * sin(a) * 0.6, z + random.uniform(-0.05, 0.18)), random.uniform(0.05, 0.1), random.choice((RI, WM, RID, WL)))
    for i in range(int(b * 2)):
        x = -b + 2 * b * (i + 0.5) / int(b * 2); k += ast((x, bogen(x) + 0.95 + 0.1 * st, 0.02), (x + random.uniform(-0.2, 0.2), bogen(x) - 0.1, h * (1 - (abs(x) / (b + 0.8)) ** 2) + 0.25), 0.06, random.choice((RI, WM)))
    for i in range(int(b * 2.4)): x = -b + 2 * b * random.random(); k.append(kugel((x, bogen(x) + 0.75 + random.random() * 0.4, 0.06), random.uniform(0.1, 0.2), random.choice((STEIN, STEIN2)), 1.2, 1, 0.75))
    P(k, "Damm%d" % st)
random.seed(8); k = [knolle((0, 0, 0.1), 1.35, 1.25, 0.85, MATSCH, 14, 6)]
for i in range(46):
    a = random.random() * tau; r = random.uniform(0.35, 1.3); z = 0.95 * (1 - (r / 1.55) ** 2) + 0.08; w = a + pi / 2 + random.uniform(-0.6, 0.6); l = random.uniform(0.35, 0.6)
    k += ast((r * cos(a) - l * cos(w), r * sin(a) - l * sin(w), z - 0.06), (r * cos(a) + l * cos(w), r * sin(a) + l * sin(w), z + 0.06), random.uniform(0.04, 0.08), random.choice((RI, WM, RID, WL)))
k += [rohr([(0.32 * cos(q), 1.28 - 0.1 * sin(q), 0.02 + 0.42 * sin(q)) for q in [i / 8 * pi for i in range(9)]], 0.07, WL, 6), knolle((0, 1.2, 0.12), 0.27, 0.12, 0.28, DUNKEL, 10, 4), rohr([(0.1, -0.1, 0.9), (0.12, -0.12, 1.35)], 0.03, WM, 5), prism([(0, 0), (0.35, -0.1), (0, -0.2)], 0.02, (0.12, -0.12, 1.34), F["Rot"], plane='XZ')]
P(k, "BiberBurg")
# Ufer: Ring mit Radius 1 innen, wird mitskaliert; darauf Gras und Steine. Schilf einzeln
N = 40; k = [dreh([(0.97, -0.05), (0.99, 0.05), (1.07, 0.11), (1.2, 0.05), (1.26, -0.02)], MATSCH, N, luecke=lambda a, z: False, wob=lambda a, z: 1 + 0.02 * sin(a * 5) + 0.015 * sin(a * 9 + 1)), dreh([(1.09, 0.085), (1.13, 0.12), (1.24, 0.045), (1.29, -0.03)], GRAS, N, luecke=lambda a, z: False, wob=lambda a, z: 1 + 0.03 * sin(a * 7) + 0.02 * sin(a * 11 + 2))]
P(k, "SeeUfer")
random.seed(3); k = []
for i in range(9):
    x, y = random.uniform(-0.28, 0.28), random.uniform(-0.2, 0.2); h = random.uniform(0.7, 1.15); n = random.uniform(-0.1, 0.1)
    k += [rohr([(x, y, 0), (x + n * 0.4, y, h * 0.6), (x + n, y, h)], 0.014, LAUB, 4)] + ([rohr([(x + n, y, h - 0.02), (x + n, y, h + 0.2)], 0.038, ROHRK, 7)] if i % 2 == 0 else []) + [blatt((x, y, 0.02), (cos(i * 2.1) * 0.4, sin(i * 2.1) * 0.4, 1), h * 0.95, 0.05, LAUB2, 0.35, 4)]
P(k, "Schilf")
k = [dreh([(0.0, 0.0), (0.3, 0.0), (0.33, 0.02), (0.0, 0.012)], LAUB, 14, luecke=lambda a, z: 0.0 < a < 0.4)] + [blatt((0.05, 0, 0.03), (cos(a), sin(a), 0.9 if j else 0.4), 0.16, 0.09, F["Rosa"] if j else F["Weiss"], 0.1, 2) for j in (0, 1) for a in [i / 6 * tau + j * 0.5 for i in range(6)]] + [kugel((0.05, 0, 0.06), 0.035, GOLD)]
P(k, "Seerose")
P([knolle((0, 0, 0), 0.055, 0.17, 0.085, F["Orange"], 11, 5), prism([(0, 0), (-0.13, 0.08), (-0.1, 0), (-0.13, -0.08)], 0.015, (0, -0.15, 0), F["Rot"]), prism([(0.05, 0.07), (-0.07, 0.15), (-0.08, 0.06)], 0.012, (0, 0, 0), F["Rot"])] + zwei(lambda s: [kugel((s * 0.045, 0.1, 0.025), 0.02, AUGW), kugel((s * 0.055, 0.107, 0.025), 0.011, PUP)]), "SeeFisch")
k = [box((2.1, 0.1, 0.12), (0, y, 0.06), RI, 0.03) for y in (-0.35, 0.35)] + pf(-1.1, 0.0, 0.95) + pf(1.1, 0.0, 0.95)
P(k, "BiberStapel")
k = pf(0, 0, 1.0, 0.055) + [box((1.0, 0.07, 0.5), (0, 0.04, 1.12), WL, 0.05)]
P(k, "BiberTafel")
fertig("biberdamm", {"biber": [("BiberK", 0, 0, 0), ("BiberKopf", 0, .24, .42), ("BiberSchwanz", 0, -.3, .12)] + [("BiberBein", x, y, .12) for x in (-.16, .16) for y in (-.18, .18)], "d1": [("Damm1", 0, 0, 0)], "d3": [("Damm3", 0, 0, 0)], "burg": [("BiberBurg", 0, 0, 0)], "schilf": [("Schilf", 0, 0, 0), ("Seerose", .8, 0, 0), ("SeeFisch", 1.4, 0, .2)], "ufer": [("SeeUfer", 0, 0, 0)], "platz": [("BiberStapel", 0, 0, 0), ("BiberTafel", 1.8, 0, 0)]})
