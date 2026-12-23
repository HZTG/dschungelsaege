# Update 179 Kasimirs Herausforderung: Anzeigetafel, Stufenregal, fünf Andenken und der alberne Hut (ein Nest mit Huhn)
from kit170 import *
HAAR = mat("HaarGoldblond", (0.93, 0.68, 0.26)); BART = mat("BartKasi", (0.7, 0.42, 0.14)); LILA = mat("UmhangLila", (0.42, 0.25, 0.6)); SP = mat("Spiegel", (0.75, 0.9, 0.97), 0.3, 0.08); TAF = mat("TafelGruen", (0.17, 0.27, 0.22)); FED = mat("FederWeiss", (0.97, 0.94, 0.86)); FED2 = mat("FederHell", (0.9, 0.82, 0.68)); HAUT = mat("SkinKasi", (0.95, 0.74, 0.6))
def bart(x, y, z, g, m): return zwei(lambda s: [rohr([(x + s * 0.01 * g, y, z), (x + s * 0.13 * g, y + 0.02 * g, z - 0.05 * g), (x + s * 0.27 * g, y, z - 0.01 * g), (x + s * 0.36 * g, y - 0.01 * g, z + 0.1 * g), (x + s * 0.29 * g, y - 0.01 * g, z + 0.17 * g)], [0.05 * g, 0.065 * g, 0.045 * g, 0.03 * g, 0.012 * g], m, 8)])
def huhn(z, g):
    k = [knolle((0, -0.01 * g, z + 0.13 * g), 0.15 * g, 0.2 * g, 0.14 * g, FED, 12, 7), rohr([(0, 0.1 * g, z + 0.17 * g), (0, 0.17 * g, z + 0.27 * g), (0, 0.18 * g, z + 0.36 * g)], [0.1 * g, 0.075 * g, 0.07 * g], FED, 9), knolle((0, 0.185 * g, z + 0.37 * g), 0.078 * g, 0.085 * g, 0.08 * g, FED, 10, 6)]
    k += [rohr([(0, 0.25 * g, z + 0.365 * g), (0, 0.33 * g, z + 0.35 * g)], [0.032 * g, 0.004], F["Orange"], 7), knolle((0, 0.25 * g, z + 0.31 * g), 0.018 * g, 0.018 * g, 0.035 * g, F["Rot"], 7, 4)] + [knolle((0, (0.21 - 0.055 * i) * g, z + (0.455 - 0.01 * i * i) * g), 0.018 * g, 0.034 * g, 0.045 * g, F["Rot"], 7, 4) for i in range(3)]
    k += zwei(lambda s: [kugel((s * 0.058 * g, 0.235 * g, z + 0.395 * g), 0.026 * g, AUGW), kugel((s * 0.068 * g, 0.252 * g, z + 0.396 * g), 0.014 * g, PUP), knolle((s * 0.15 * g, -0.02 * g, z + 0.15 * g), 0.035 * g, 0.13 * g, 0.085 * g, FED2, 9, 5)])
    return k + [rohr([(x * g, -0.16 * g, z + 0.17 * g), (x * 1.6 * g, -0.27 * g, z + 0.27 * g), (x * 2.0 * g, -0.3 * g, z + 0.4 * g)], [0.05 * g, 0.045 * g, 0.012 * g], FED2 if x else FED, 6) for x in (-0.05, 0, 0.05)]
# Der Hut: Strohnest mit Schleife, obendrauf ein sehr zufriedenes Huhn, daneben ein Ei
k = [dreh([(0.0, 0.0), (0.3, -0.03), (0.36, 0.05), (0.35, 0.13), (0.24, 0.12), (0.0, 0.07)], STROH, 16)]
for i in range(26):
    a = i / 26 * tau + random.uniform(-0.1, 0.1); r = random.uniform(0.31, 0.37); z = random.uniform(-0.02, 0.13); l = random.uniform(0.25, 0.5)
    k.append(rohr([(r * cos(a), r * sin(a), z), ((r + 0.04) * cos(a + l / 2), (r + 0.04) * sin(a + l / 2), z + 0.03), ((r + 0.05) * cos(a + l), (r + 0.05) * sin(a + l), z + random.uniform(-0.05, 0.05))], [0.014, 0.018, 0.006], STROH if i % 3 else HAAR, 5))
k += [kreis(0.35, 0.022, (0, 0, 0.03), F["Rosa"], 20, 6, rot=(pi / 2, 0, 0)), knolle((0.23, 0.13, 0.15), 0.055, 0.055, 0.072, FED, 9, 6)] + zwei(lambda s: [knolle((s * 0.07, 0.37, 0.03), 0.07, 0.03, 0.05, F["Rosa"], 9, 4)]) + [kugel((0, 0.39, 0.03), 0.028, F["Lila"])]
P(k + huhn(0.07, 1.0), "NarrenHut")
# Tafel: zwei Pfosten, dunkles Brett, geteilt in zwei Seiten, oben ein Dach mit goldenem Schnurrbart
k = pf(-1.35, 0, 2.75, 0.1) + pf(1.35, 0, 2.75, 0.1) + [box((2.6, 0.09, 1.72), (0, 0.0, 1.56), WM, 0.02), box((2.44, 0.05, 1.56), (0, 0.045, 1.56), TAF, 0.0)]
k += [box((2.7, 0.14, 0.1), (0, 0.02, z), WL, 0.02) for z in (0.7, 2.42)] + [box((0.05, 0.03, 0.72), (0, 0.075, 1.62), WL, 0.005), box((2.44, 0.03, 0.04), (0, 0.075, 2.0), WL, 0.005), box((2.44, 0.03, 0.04), (0, 0.075, 1.24), WL, 0.005)]
for s in (-1, 1): k += [box((3.2, 0.42, 0.07), (0, s * 0.17, 2.8), F["Rot"] if s > 0 else LILA, 0.015, rot=(-s * 0.55, 0, 0))]
k += [box((3.24, 0.09, 0.09), (0, 0, 2.93), WL, 0.02)] + bart(0, 0.2, 3.17, 1.25, GOLD) + [rohr([(0, 0, 2.92), (0, 0.14, 3.14)], 0.03, WD, 6)]
k += [knolle((s * 1.35, 0, 0.05), 0.24, 0.2, 0.12, STEIN, 9, 4) for s in (-1, 1)]
P(k, "KasiTafel")
# Regal: unten drei Plätze, oben zwei
k = [box((2.5, 0.46, 0.08), (0, 0.26, 0.42), WL, 0.015), box((2.5, 0.46, 0.08), (0, -0.24, 0.98), WL, 0.015)] + [box((0.1, 0.42, 0.4), (x, 0.26, 0.19), WD, 0.01) for x in (-1.1, 0, 1.1)] + [box((0.1, 0.42, 0.95), (x, -0.24, 0.47), WD, 0.01) for x in (-1.1, 1.1)]
k += [box((2.3, 0.05, 0.42), (0, -0.05, 0.72), WM, 0.01)] + [box((0.42, 0.02, 0.1), (x, 0.49, 0.42), GOLD, 0.005) for x in (-0.82, 0, 0.82)] + [box((0.42, 0.02, 0.1), (x, -0.01, 0.98), GOLD, 0.005) for x in (-0.55, 0.55)]
P(k, "KasiRegal")
fuss = lambda m=WD: [dreh([(0, 0), (0.2, 0), (0.2, 0.05), (0.14, 0.09), (0, 0.09)], m, 14), kreis(0.17, 0.014, (0, 0, 0.075), GOLD, 14, 5)]
P(fuss() + [rohr([(0, 0, 0.08), (0, 0, 0.4)], 0.025, GOLD, 7)] + bart(0, 0.02, 0.42, 0.85, GOLD), "Andenken0")
P(fuss() + [box((0.62, 0.05, 0.13), (0, 0, 0.52), F["Tuerkis"], 0.03, rot=(0, 0.35, 0))] + [box((0.026, 0.035, 0.24), (cos(0.35) * (x) - sin(0.35) * 0.15, 0, 0.52 - sin(0.35) * x - cos(0.35) * 0.15), F["Tuerkis"], 0.008, rot=(0, 0.35, 0)) for x in [-0.28 + i * 0.07 for i in range(9)] if x != 5] + [rohr([(0, -0.03, 0.08), (0, -0.04, 0.5)], 0.025, GOLD, 6)], "Andenken1")
P(fuss() + [knolle((0, 0, 0.42), 0.2, 0.02, 0.28, SP, 18, 5), rohr([(0.23 * cos(a), 0, 0.42 + 0.31 * sin(a)) for a in [i / 20 * tau for i in range(21)]], 0.035, GOLD, 6), rohr([(-0.09, 0.025, 0.37), (0, 0.025, 0.31), (0.09, 0.025, 0.37)], 0.014, DUNKEL, 5), rohr([(-0.12, 0.02, 0.62), (-0.03, 0.025, 0.55), (-0.09, 0.025, 0.5), (0.0, 0.02, 0.45)], 0.007, DUNKEL, 4)] + zwei(lambda s: [kugel((s * 0.07, 0.022, 0.47), 0.02, DUNKEL, 1, 0.5, 1)]), "Andenken2")
P(fuss() + [rohr([(-0.03, 0, 0.1), (-0.13, 0.02, 0.22), (0.0, 0.04, 0.36), (0.13, 0.02, 0.3), (0.08, 0, 0.2)], [0.05, 0.07, 0.07, 0.05, 0.015], HAAR, 8)] + zwei(lambda s: [knolle((s * 0.05, 0.05, 0.15), 0.05, 0.02, 0.035, F["Rosa"], 8, 4)]), "Andenken3")
P(fuss(GOLD) + [knolle((0, 0, 0.22), 0.16, 0.13, 0.16, GOLD, 12, 6), knolle((0, 0.05, 0.44), 0.11, 0.11, 0.125, GOLD, 12, 7), knolle((0, 0.16, 0.44), 0.03, 0.035, 0.03, GOLD, 8, 4), dreh([(0, 0.0), (0.14, 0.0), (0.16, 0.04), (0, 0.05)], STROH, 12, loc=(0, 0.04, 0.53))] + bart(0, 0.155, 0.4, 0.42, BART) + huhn(0.56, 0.5), "Andenken4")
fertig("kasduell", {"hut": [("NarrenHut", 0, 0, 0)], "ort": [("KasiTafel", -1.3, 0, 0), ("KasiRegal", 1.45, 0, 0), ("Andenken0", 0.63, .26, .46), ("Andenken1", 1.45, .26, .46), ("Andenken2", 2.27, .26, .46), ("Andenken3", .9, -.24, 1.02), ("Andenken4", 2.0, -.24, 1.02)], "a4": [("Andenken4", 0, 0, 0)]})
