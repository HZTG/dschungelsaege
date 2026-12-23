# Update 179 Bibersee: zehn eigene Fische (Kopf +Y, Ursprung Körpermitte), Fisch-Regal, Kescher, Steg, Hängematte, Rutsche
from kit170 import *
def fm(n, c, r=0.45): return mat("Fisch" + n, c, 0.0, r)
WEI = fm("Weiss", (0.97, 0.95, 0.88))
def auge(y, z, x, r=0.034, lid=None):
    return zwei(lambda s: [kugel((s * x, y, z), r, AUGW, 0.6, 1, 1.1), kugel((s * (x + r * 0.45), y + r * 0.2, z), r * 0.58, PUP, 0.6, 1, 1.1), kugel((s * (x + r * 0.75), y + r * 0.35, z + r * 0.35), r * 0.2, AUGW)] + ([knolle((s * (x + r * 0.15), y, z + r * 0.35), r * 0.8, r * 1.25, r * 0.95, lid, 9, 4)] if lid else []))
def mund(y, z, b=0.04, m=None): return [rohr([(-b, y - b * 0.6, z + 0.012), (0, y, z), (b, y - b * 0.6, z + 0.012)], 0.009, m or DUNKEL, 5)]
def flo(pts, m, d=0.02, x=0): return prism(pts, d, (x, 0, 0), m)
def strahl(m, von, bis, r=0.007): return rohr([von, bis], [r, r * 0.5], m, 4)
def schwanz(y, l, h, m, m2):
    k = [flo([(y + 0.03, 0.03), (y - l, h), (y - l * 0.72, h * 0.2), (y - l * 0.6, 0), (y - l * 0.72, -h * 0.2), (y - l, -h), (y + 0.03, -0.03)], m)]
    return k + [strahl(m2, (s * 0.012, y - 0.01, j * 0.008), (s * 0.011, y - l * 0.85, j * h * 0.42)) for s in (-1, 1) for j in (-1.7, -0.8, 0.8, 1.7)]
def brust(y, z, x, m, l=0.13): return zwei(lambda s: [knolle((s * (x + 0.03), y - l * 0.5, z - 0.01), 0.014, l * 0.55, l * 0.36, m, 9, 3)])
def leib(b, l, h, m, bauch, n=16): return [knolle((0, 0, 0), b, l, h, m, n, 8), knolle((0, l * 0.12, -h * 0.28), b * 0.9, l * 0.78, h * 0.76, bauch, n, 7)]
# 1 Klecks Müller: weißer Fisch, auf dem jemand Farben ausprobiert hat
k = leib(0.085, 0.2, 0.115, WEI, WEI) + schwanz(-0.18, 0.15, 0.12, F["Blau"], F["Rosa"]) + [flo([(0.1, 0.09), (0.02, 0.2), (-0.06, 0.17), (-0.13, 0.06)], F["Gelb"]), flo([(0.02, -0.09), (-0.07, -0.17), (-0.1, -0.06)], F["Gruen"])] + auge(0.13, 0.035, 0.062) + mund(0.2, -0.02) + brust(0.06, -0.03, 0.075, F["Rot"])
k += zwei(lambda s: [knolle((s * 0.072, y, z), 0.02, r, r * 0.9, F[c], 10, 4) for y, z, r, c in ((0.04, 0.045, 0.036, "Rot"), (-0.03, 0.0, 0.045, "Blau"), (-0.09, 0.045, 0.03, "Gelb"), (0.02, -0.055, 0.03, "Lila"), (-0.11, -0.025, 0.026, "Orange"), (0.085, -0.02, 0.018, "Tuerkis"))])
P(k, "SfKlecks")
# 2 Regenbert: runder blauer Fisch mit gelbem Regenhut
BL = fm("Regen", (0.28, 0.5, 0.75)); BL2 = fm("RegenHell", (0.62, 0.8, 0.92))
k = leib(0.105, 0.18, 0.125, BL, BL2) + schwanz(-0.16, 0.13, 0.11, BL, BL2) + auge(0.12, 0.025, 0.082) + mund(0.18, -0.03) + brust(0.03, -0.03, 0.095, BL2)
k += [dreh([(0.15, 0.0), (0.155, 0.014), (0.09, 0.035), (0.075, 0.09), (0.0, 0.115)], F["Gelb"], 16, loc=(0, 0.055, 0.092), rot=(-0.12, 0, 0)), kugel((0, 0.055, 0.21), 0.016, F["Orange"])] + zwei(lambda s: [kugel((s * 0.1, y, z), 0.014, BL2, 0.5, 1, 1.4) for y, z in ((-0.03, 0.03), (-0.08, -0.01), (-0.02, -0.06), (-0.1, 0.045))])
P(k, "SfRegen")
# 3 Schnarchbarsch: Schlafmütze mit Bommel, Augen fast zu
LI = fm("Schlaf", (0.45, 0.42, 0.68)); LI2 = fm("SchlafHell", (0.75, 0.72, 0.88))
k = leib(0.1, 0.22, 0.12, LI, LI2) + schwanz(-0.2, 0.14, 0.13, LI, LI2) + auge(0.14, 0.02, 0.075, 0.036, LI) + [kugel((0, 0.215, -0.03), 0.022, DUNKEL, 1.2, 0.6, 1.3)] + brust(0.05, -0.04, 0.09, LI2) + [flo([(-0.02, 0.1), (-0.08, 0.18), (-0.15, 0.13), (-0.17, 0.05)], LI2)]
k += [rohr([(0, 0.09, 0.08), (0, 0.07, 0.15), (0, 0.0, 0.21), (0, -0.07, 0.19), (0, -0.1, 0.13)], [0.085, 0.07, 0.045, 0.028, 0.015], F["Rot"], 10), kreis(0.082, 0.02, (0, 0.093, 0.092), F["Weiss"], 14, 6, rot=(pi / 2, 0, 0)), kugel((0, -0.105, 0.11), 0.032, F["Weiss"])]
P(k, "SfSchnarch")
# 4 Frau Laternchen: dunkler Tiefseefisch, der seine Lampe selbst mitbringt
NB = fm("Nacht", (0.16, 0.2, 0.32)); NB2 = fm("NachtHell", (0.3, 0.42, 0.56)); GLUEH = mat("Lampe", (1.0, 0.86, 0.4), 0.0, 0.5, (1.0, 0.75, 0.3))
k = leib(0.125, 0.17, 0.14, NB, NB2) + schwanz(-0.15, 0.12, 0.1, NB2, NB) + auge(0.105, 0.045, 0.092, 0.04) + brust(0.0, -0.05, 0.115, NB2) + [rohr([(-0.075, 0.125, -0.05), (0, 0.165, -0.035), (0.075, 0.125, -0.05)], 0.014, F["Rosa"], 6)] + [prism([(-0.012, 0), (0.012, 0), (0, 0.028)], 0.012, (x, 0.165 - abs(x) * 0.45, -0.036), WEI, plane='XZ') for x in (-0.04, 0, 0.04)]
k += [rohr([(0, 0.05, 0.13), (0, 0.09, 0.24), (0, 0.18, 0.27), (0, 0.24, 0.22)], [0.014, 0.011, 0.009, 0.007], NB2, 6), kugel((0, 0.245, 0.185), 0.042, GLUEH), dreh([(0.024, 0), (0.018, 0.02), (0, 0.022)], GOLD, 8, loc=(0, 0.245, 0.218))] + zwei(lambda s: [kugel((s * 0.108, y, z), 0.011, GLUEH, 0.5, 1, 1) for y, z in ((0.01, 0.01), (-0.04, 0.02), (-0.085, 0.015))])
P(k, "SfLaterne")
# 5 Gähnhecht: lang, dünn, Maul weit offen
HG = fm("Hecht", (0.42, 0.58, 0.32)); HG2 = fm("HechtHell", (0.86, 0.86, 0.6)); MAUL = fm("Maul", (0.78, 0.35, 0.36))
k = leib(0.06, 0.3, 0.075, HG, HG2) + schwanz(-0.28, 0.13, 0.1, HG, HG2) + [knolle((0, 0.31, 0.055), 0.042, 0.115, 0.024, HG, 11, 4), knolle((0, 0.285, -0.055), 0.038, 0.105, 0.022, HG2, 11, 4), knolle((0, 0.26, 0.0), 0.045, 0.05, 0.055, MAUL, 10, 5), knolle((0, 0.31, -0.03), 0.02, 0.06, 0.012, F["Rosa"], 8, 3)]
k[-4] = knolle((0, 0.32, 0.075), 0.042, 0.115, 0.024, HG, 11, 4)
k += auge(0.2, 0.05, 0.043, 0.03, HG) + brust(0.09, -0.03, 0.05, HG2, 0.11) + [flo([(-0.14, 0.05), (-0.17, 0.14), (-0.25, 0.12), (-0.25, 0.03)], HG2), flo([(-0.14, -0.05), (-0.18, -0.13), (-0.24, -0.1), (-0.24, -0.03)], HG2)] + zwei(lambda s: [knolle((s * 0.05, y, 0.015 + 0.02 * (i % 2)), 0.014, 0.014, 0.034, HG2, 7, 3) for i, y in enumerate((0.12, 0.06, 0.0, -0.06, -0.12, -0.18))])
P(k, "SfHecht")
# 6 Tulpine: rosa Frühlingsfisch, Schwanz und Rücken aus Blütenblättern
RO = fm("Tulpe", (0.97, 0.62, 0.74)); RO2 = fm("TulpeHell", (1.0, 0.86, 0.88))
k = leib(0.08, 0.175, 0.12, RO, RO2) + auge(0.115, 0.03, 0.06) + mund(0.175, -0.02, 0.03, F["Rot"]) + brust(0.04, -0.04, 0.07, F["Gelb"]) + zwei(lambda s: [kugel((s * 0.07, 0.095, -0.025), 0.02, F["Rot"], 0.35, 1, 0.8)])
k += [knolle((0, -0.17 - 0.075 * cos(a), 0.09 * sin(a)), 0.018, 0.09, 0.04, m, 10, 4, ) for a, m in ((0, F["Rot"]),)] + [blatt((0, -0.14, 0), (0.0, -cos(a), sin(a)), 0.2, 0.1, m, 0.1, 5) for a, m in ((-0.9, F["Rosa"]), (-0.45, F["Rot"]), (0, F["Rosa"]), (0.45, F["Rot"]), (0.9, F["Rosa"]))]
k += [rohr([(0, 0.01, 0.1), (0, -0.01, 0.19)], 0.01, LAUB, 5), kugel((0, -0.01, 0.2), 0.025, GOLD)] + [kugel((0.042 * cos(a), -0.01 + 0.042 * sin(a), 0.2), 0.026, F["Weiss"], 1, 1, 0.5) for a in [i * tau / 6 for i in range(6)]] + [blatt((0, 0.0, 0.12), (0, s, 0.7), 0.08, 0.04, LAUB2, 0.3, 3) for s in (-1, 1)]
P(k, "SfTulpe")
# 7 Sonnen-Siggi: orange, rund und mit Sonnenbrille
OR = fm("Sonne", (1.0, 0.66, 0.2)); OR2 = fm("SonneHell", (1.0, 0.87, 0.5))
k = leib(0.09, 0.19, 0.135, OR, OR2) + schwanz(-0.17, 0.14, 0.13, F["Rot"], OR2) + brust(0.03, -0.045, 0.082, F["Rot"]) + [flo([(0.085 - i * 0.055, 0.11 - 0.012 * abs(i - 1)), (0.05 - i * 0.055, 0.19 - 0.015 * abs(i - 1)), (0.02 - i * 0.055, 0.115 - 0.014 * abs(i - 1))], F["Rot"]) for i in range(4)]
k += zwei(lambda s: [knolle((s * 0.068, 0.12, 0.035), 0.022, 0.045, 0.036, DUNKEL, 12, 5), rohr([(s * 0.075, 0.085, 0.045), (s * 0.095, 0.0, 0.05)], 0.008, DUNKEL, 5), kugel((s * 0.088, 0.13, 0.05), 0.009, AUGW, 0.5, 1.6, 1)]) + [rohr([(-0.055, 0.155, 0.045), (0, 0.172, 0.045), (0.055, 0.155, 0.045)], 0.009, DUNKEL, 5), rohr([(-0.05, 0.155, -0.035), (0.0, 0.178, -0.055), (0.05, 0.155, -0.025)], 0.01, F["Rot"], 5)]
P(k, "SfSonne")
# 8 Laubert: sieht aus wie ein Herbstblatt und hofft, dass es keiner merkt
HB = fm("Laub", (0.82, 0.4, 0.16)); HB2 = fm("LaubGelb", (0.95, 0.7, 0.25)); HB3 = fm("LaubRot", (0.68, 0.22, 0.14))
z8 = [(0.2, 0.0), (0.15, 0.06), (0.13, 0.13), (0.07, 0.1), (0.02, 0.19), (-0.04, 0.12), (-0.11, 0.15), (-0.12, 0.07), (-0.2, 0.03), (-0.2, -0.03), (-0.12, -0.07), (-0.11, -0.15), (-0.04, -0.12), (0.02, -0.19), (0.07, -0.1), (0.13, -0.13), (0.15, -0.06)]
k = [flo(z8, HB, 0.05), flo([(y * 0.8 + 0.01, z * 0.78) for y, z in z8], HB2, 0.085), knolle((0, 0.05, 0), 0.062, 0.13, 0.07, HB, 12, 6), rohr([(0, -0.19, 0), (0, -0.27, 0.015), (0, -0.33, 0.05)], [0.018, 0.014, 0.012], HB3, 6)] + zwei(lambda s: [strahl(HB3, (s * 0.045, y0, 0), (s * 0.044, y1, z1), 0.008) for y0, y1, z1 in ((-0.02, 0.02, 0.13), (-0.02, 0.02, -0.13), (-0.08, -0.1, 0.1), (-0.08, -0.1, -0.1), (-0.18, 0.0, 0))]) + auge(0.115, 0.02, 0.052, 0.032) + mund(0.182, -0.015, 0.025)
P(k, "SfLaub")
# 9 Bibber-Barsch: hellblau, mit Schal und roter Nase
EI = fm("Eis", (0.66, 0.85, 0.95)); EI2 = fm("EisHell", (0.92, 0.97, 1.0))
k = leib(0.09, 0.19, 0.115, EI, EI2) + schwanz(-0.17, 0.13, 0.11, EI2, EI) + auge(0.13, 0.035, 0.067, 0.038) + [kugel((0, 0.195, 0.005), 0.024, F["Rot"]), rohr([(-0.04, 0.17, -0.04), (-0.02, 0.183, -0.03), (0, 0.187, -0.04), (0.02, 0.183, -0.03), (0.04, 0.17, -0.04)], 0.008, DUNKEL, 5)]
k += [rohr([(0.1 * sin(a), 0.055 + 0.012 * cos(a), 0.118 * cos(a)) for a in [i / 14 * tau for i in range(15)]], 0.026, F["Rot"], 7)] + [rohr([(0.09, 0.05, -0.05), (0.125, 0.0, -0.07), (0.13, -0.07, -0.1)], [0.026, 0.028, 0.03], F["Weiss"], 6)] + [flo([(0.0 - i * 0.05, 0.1 - 0.015 * i), (-0.03 - i * 0.05, 0.2 - 0.03 * i), (-0.045 - i * 0.05, 0.09 - 0.015 * i)], EI2) for i in range(3)] + brust(0.0, -0.05, 0.08, EI2, 0.1)
P(k, "SfEis")
# 10 Opa Moos: der Uralte mit Bart aus Moos und Brille
MO = fm("Moos", (0.36, 0.42, 0.28)); MO2 = fm("MoosHell", (0.6, 0.62, 0.42))
k = leib(0.13, 0.27, 0.165, MO, MO2, 18) + schwanz(-0.25, 0.17, 0.15, MO, MO2) + auge(0.19, 0.05, 0.085, 0.034) + zwei(lambda s: [kreis(0.045, 0.008, (s * 0.115, 0.195, 0.05), GOLD, 14, 5, rot=(0, 0, -s * 1.1)), rohr([(s * 0.04, 0.24, 0.1), (s * 0.085, 0.225, 0.125), (s * 0.12, 0.17, 0.115)], [0.012, 0.02, 0.008], F["Weiss"], 6)]) + [rohr([(-0.09, 0.235, 0.05), (0, 0.268, 0.06), (0.09, 0.235, 0.05)], 0.007, GOLD, 5)]
k += [rohr([(x, 0.235 - abs(x) * 0.5, -0.04), (x * 1.1, 0.26 - abs(x) * 0.5, -0.14), (x * 0.7, 0.22, -0.25 + abs(x) * 0.7)], [0.024, 0.026, 0.006], m, 6) for x, m in ((-0.08, LAUB), (-0.045, LAUB2), (0, LAUB), (0.045, LAUB2), (0.08, LAUB))] + [knolle((x, y, z), r, r * 1.3, r * 0.5, m, 9, 4) for x, y, z, r, m in ((0.02, 0.02, 0.155, 0.07, LAUB2), (-0.04, -0.09, 0.14, 0.06, LAUB), (0.05, -0.12, 0.125, 0.045, LAUB2))] + [flo([(-0.02, 0.15), (-0.08, 0.24), (-0.17, 0.2), (-0.21, 0.09)], MO2)] + brust(0.05, -0.07, 0.115, MO2, 0.16)
k += [rohr([(-0.03, -0.05, 0.16), (-0.03, -0.05, 0.22)], 0.012, F["Weiss"], 6), dreh([(0.036, 0.0), (0.03, 0.02), (0, 0.032)], F["Rot"], 10, loc=(-0.03, -0.05, 0.215))]
P(k, "SfOpa")
FI = ["SfKlecks", "SfRegen", "SfSchnarch", "SfLaterne", "SfHecht", "SfTulpe", "SfSonne", "SfLaub", "SfEis", "SfOpa"]
# Fisch-Regal: 5 x 2 Fächer, Fachmitten x -1.76..1.76 (Schritt 0.88), z 1.62 und 0.78, Vorderseite +Y
BLAU = mat("WandBlau", (0.36, 0.56, 0.62)); DA = mat("DachTuerkis", (0.28, 0.5, 0.52)); DA2 = mat("DachTuerkis2", (0.34, 0.58, 0.6))
k = [box((4.5, 0.08, 1.75), (0, -0.2, 1.2), BLAU, 0.01)] + [box((0.012, 0.012, 1.7), (-2.0 + i * 0.4, -0.155, 1.2), DA) for i in range(11)] + [box((4.6, 0.46, 0.08), (0, 0.02, z), WL, 0.015) for z in (0.34, 1.2, 2.06)] + [box((0.06, 0.42, 1.72), (-2.2 + i * 0.88, 0.02, 1.2), WM, 0.01) for i in range(6)]
k += zwei(lambda s: pf(s * 2.34, -0.02, 2.4, 0.09) + [rohr([(s * 2.34, 0.1, 2.0), (s * 2.0, 0.24, 2.3)], 0.045, WD, 6), kugel((s * 2.34, 0.08, 0.06), 0.16, STEIN, 1.2, 1, 0.6)]) + [rohr([(-2.6, 0, 2.62), (2.6, 0, 2.62)], 0.07, WD, 7)]
for s in (-1, 1):
    for r in range(3):
        for i in range(11): k.append(box((0.48, 0.3, 0.05), (-2.5 + i * 0.5 + (0.1 if r % 2 else -0.0), s * (0.6 - r * 0.21), 2.36 + r * 0.12), DA if (i + r) % 3 else DA2, 0.015, rot=(-s * 0.52, 0, 0)))
k += [box((2.6, 0.07, 0.25), (0, 0.42, 2.135), WL, 0.04)] + zwei(lambda s: [rohr([(s * 1.1, 0.42, 2.24), (s * 1.1, 0.42, 2.56)], 0.018, SEIL, 5)]) + [box((0.74, 0.03, 0.2), (-1.76 + i * 0.88, 0.262, z), F["Weiss"], 0.008) for i in range(5) for z in (0.33, 1.19)]
P(k, "FischRegal")
P([knolle((0, 0, 0), 0.31, 0.03, 0.24, WM, 16, 4), knolle((0, 0.012, 0), 0.275, 0.03, 0.205, WL, 16, 4)], "FischBrett")
# Kescher: Griff unten, Reif vorn (+Y)
P([rohr([(0, -0.9, 0), (0, 0.55, 0)], [0.028, 0.022], WL, 7), kreis(0.26, 0.02, (0, 0.8, 0), WD, 18, 6, rot=(pi / 2, 0, 0))] + [rohr([(0.25 * cos(a), 0.8 + 0.25 * sin(a), 0), (0.17 * cos(a), 0.8 + 0.17 * sin(a), -0.2), (0.0, 0.8, -0.32)], 0.007, SEIL, 3) for a in [i * tau / 10 for i in range(10)]] + [kreis(r, 0.007, (0, 0.8, z), SEIL, 14, 3, rot=(pi / 2, 0, 0)) for r, z in ((0.21, -0.11), (0.14, -0.23))], "Kescher")
# Steg: läuft nach +Y ins Wasser, 2.9 lang, Oberkante 0.34; erstes Brett ist eine Rampe
k = [box((1.15, 0.24, 0.07), (0.02 * (-1) ** i, 0.52 + i * 0.262, 0.31), (WL, WM, WL, ST)[i % 4], 0.012, rot=(0, 0, 0.02 * (-1) ** i)) for i in range(9)] + [box((1.1, 0.56, 0.07), (0, 0.14, 0.17), WM, 0.012, rot=(0.56, 0, 0))] + zwei(lambda s: [rohr([(s * 0.42, 0.3, 0.23), (s * 0.42, 2.75, 0.23)], 0.055, WD, 6)] + [rohr([(s * 0.6, y, -0.1), (s * 0.6, y, h)], 0.065, RI, 7) for y, h in ((0.55, 0.62), (1.6, 0.62), (2.68, 0.95))] + [kugel((s * 0.6, y, h), 0.066, ST, 1, 1, 0.5) for y, h in ((0.55, 0.62), (1.6, 0.62), (2.68, 0.95))] + [rohr([(s * 0.6, 0.55, 0.56), (s * 0.6, 1.08, 0.46), (s * 0.6, 1.6, 0.56), (s * 0.6, 2.15, 0.5), (s * 0.6, 2.68, 0.8)], 0.018, SEIL, 5)])
k += [dreh([(0.07, 0), (0.08, 0.02), (0.08, 0.15), (0.05, 0.18), (0, 0.2)], GLUEH, 10, loc=(0.6, 2.68, 0.98)), dreh([(0.1, 0), (0.0, 0.08)], F["Rot"], 10, loc=(0.6, 2.68, 1.16))]
P(k, "BiberSteg")
# Hängematte zwischen zwei angenagten Stämmen, 2.6 breit (x)
k = zwei(lambda s: ast_p(s)) if 0 else []
for s in (-1, 1): k += [rohr([(s * 1.35, 0, 0), (s * 1.3, 0, 0.7), (s * 1.38, 0, 1.55)], [0.13, 0.085, 0.1], RI, 8), rohr([(s * 1.38, 0, 1.52), (s * 1.39, 0, 1.75)], [0.1, 0.01], ST, 8), kreis(0.1, 0.025, (s * 1.35, 0, 1.18), SEIL, 12, 5, rot=(pi / 2, 0, 0)), rohr([(s * 1.4, 0, 1.4), (s * 1.6, 0.1, 1.6)], [0.04, 0.02], RI, 5), blatt((s * 1.6, 0.1, 1.6), (s, 0.3, 0.4), 0.22, 0.12, LAUB2, 0.2, 4)]
hz = lambda x: 0.42 + 0.42 * (abs(x) / 1.0) ** 2
for i in range(10):
    x0, x1 = -1.0 + i * 0.2, -0.8 + i * 0.2; xm = (x0 + x1) / 2; m = F[("Rot", "Weiss")[i % 2]]
    k += [box((0.215, 0.7, 0.035), (xm, 0, (hz(x0) + hz(x1)) / 2), m, 0.008, rot=(0, -math.atan2(hz(x1) - hz(x0), 0.2), 0))] + zwei(lambda s: [box((0.215, 0.04, 0.09), (xm, s * 0.35, (hz(x0) + hz(x1)) / 2 + 0.03), F["Tuerkis"], 0.008, rot=(0, -math.atan2(hz(x1) - hz(x0), 0.2), 0))])
k += [rohr([(s * 1.0, y, 0.85), (s * 1.33, 0, 1.18)], 0.013, SEIL, 4) for s in (-1, 1) for y in (-0.33, -0.12, 0.12, 0.33)] + [knolle((-0.72, 0, 0.72), 0.12, 0.26, 0.07, F["Gelb"], 10, 4)]
P(k, "BiberMatte")
# Rutsche: Leiter hinten (y -1.3), oben (0,-0.75,1.5), Auslauf vorn (y +1.5, z 0.2)
R = [(-0.95, 1.5), (-0.65, 1.48), (-0.2, 1.1), (0.35, 0.62), (0.9, 0.3), (1.5, 0.2)]
k = []
for (y0, z0), (y1, z1) in zip(R, R[1:]):
    l = math.hypot(y1 - y0, z1 - z0); a = math.atan2(z1 - z0, y1 - y0); c = (0, (y0 + y1) / 2, (z0 + z1) / 2)
    k += [box((0.62, l + 0.05, 0.05), c, F["Gelb"], 0.01, rot=(a, 0, 0))] + zwei(lambda s: [box((0.06, l + 0.05, 0.2), (s * 0.32, c[1], c[2] + 0.07), F["Orange"], 0.02, rot=(a, 0, 0))])
k += zwei(lambda s: [rohr([(s * 0.3, -1.45, 0), (s * 0.3, -0.98, 1.5), (s * 0.3, -0.95, 2.0)], 0.05, RI, 7), kugel((s * 0.3, -0.95, 2.02), 0.07, F["Rot"]), rohr([(s * 0.3, 0.3, 0), (s * 0.28, 0.28, 0.62)], 0.05, RI, 6), rohr([(s * 0.3, -0.4, 0), (s * 0.28, -0.42, 1.22)], 0.05, RI, 6), rohr([(s * 0.32, -0.95, 1.9), (s * 0.32, -0.6, 1.62)], 0.03, RI, 5)]) + [rohr([(-0.3, -1.45 + 0.47 * z / 1.5, z), (0.3, -1.45 + 0.47 * z / 1.5, z)], 0.035, WL, 6) for z in (0.25, 0.5, 0.75, 1.0, 1.25)] + [rohr([(-0.32, 0.3, 0.2), (0.32, -0.4, 0.75)], 0.03, WM, 5)]
P(k, "BiberRutsche")
if "icon" in sys.argv:
    for o in parts:
        if o.name in FI: render_icon(os.path.join(M, "..", "icons", "sf_%s.png" % o.name[2:].lower()), [o], 128, cam_dir=(1.7, 0.7, 0.35))
    sys.exit(export(os.path.join(M, "seefische.glb"), parts))
B = {"a%d" % j: [(n, 0, 0, 0)] for j, n in enumerate(FI)}
B.update({"regal": [("FischRegal", 0, 0, 0)] + [("FischBrett", -1.76 + i * .88, -.1, z) for i in range(5) for z in (.8, 1.65)] + [(n, 1.76 - i % 5 * .88, .06, 1.65 - .85 * (i // 5), pi / 2) for i, n in enumerate(FI)], "s1": [("BiberSteg", 0, 0, 0)], "s2": [("BiberMatte", 0, 0, 0)], "s3": [("BiberRutsche", 0, 0, 0)], "kes": [("Kescher", 0, 0, 0)]})
fertig("seefische", B)
