# Runde 215: Sachen fürs eigene Haus, die Welt hinter dem Schrank (sockenland.gd), Hochzeit (hochzeit.gd) und Detektiv Dackel (dackel.gd).
# Vorderseite +Y (Godot -Z), z oben. Aufruf: haus215.py [/ordner für Probebilder | icons]
import sys, os, random
sys.path.insert(0, os.path.dirname(__file__))
import rund_kit
from spass_kit import *
from figur_kit import knolle, kugel, glied, huelle, keil
_alt = rund_kit._sorte
rund_kit._sorte = lambda m: None if m.name[:2] in ("F1", "F2") else _alt(m)   # wählbare Farben bleiben eigene Stoffe
reset(); random.seed(215)
D = os.path.dirname(os.path.abspath(__file__))
WD = mat("WoodDark", (0.46, 0.26, 0.15)); WM = mat("WoodMid", (0.72, 0.46, 0.26)); WL = mat("WoodLight", (0.92, 0.7, 0.42)); ST = mat("Stirnholz", (0.95, 0.77, 0.48))
EIS = mat("IronDunkel", (0.4, 0.4, 0.46), 0.4, 0.5); GOLD = mat("GoldHell", (1.0, 0.76, 0.24), 0.5, 0.35); SILB = mat("IronHell", (0.8, 0.83, 0.88), 0.5, 0.3)
ROT = mat("StoffRot", (0.85, 0.24, 0.2)); BLAU = mat("StoffBlau", (0.2, 0.46, 0.72)); CREME = mat("StoffCreme", (0.98, 0.9, 0.72)); GELB = mat("StoffGelb", (0.98, 0.76, 0.28)); ROSA = mat("StoffRosa", (1.0, 0.6, 0.72))
LILA = mat("StoffLila", (0.5, 0.3, 0.62)); GRUEN = mat("LeafGruen", (0.36, 0.66, 0.28)); LAUB2 = mat("LeafHell", (0.55, 0.78, 0.3)); SCHW = mat("GlattSchwarz", (0.12, 0.1, 0.12)); WEISS = mat("GlattWeiss", (0.96, 0.95, 0.92))
TON = mat("LehmTon", (0.8, 0.42, 0.26)); GLOW = mat("LampGlow", (1.0, 0.85, 0.45), emit=(1.0, 0.7, 0.3)); TUERK = mat("LampTuerkis", (0.4, 1.0, 0.85), emit=(0.3, 1.0, 0.8))
F1 = mat("F1Stoff", (0.9, 0.5, 0.2)); F2 = mat("F2Stoff", (1.0, 0.92, 0.75)); KAESE = mat("GlattKaese", (1.0, 0.8, 0.28)); KAESE2 = mat("GlattKaese2", (0.86, 0.6, 0.14)); TEIG = mat("GlattTeig", (0.9, 0.66, 0.36))
FELL = mat("GlattMaul", (0.44, 0.38, 0.5)); FELL2 = mat("GlattMaul2", (0.68, 0.6, 0.72)); NASE = mat("GlattNase", (1.0, 0.55, 0.62)); BRAUN = mat("GlattDackel", (0.5, 0.27, 0.13)); BRAUN2 = mat("GlattDackel2", (0.8, 0.5, 0.25))
ERDE = mat("LehmErde", (0.42, 0.29, 0.2)); GRAU = mat("StoneGrau", (0.6, 0.58, 0.6))
A, B = {}, {}
def neu(o, name, wo=A, origin=(0, 0, 0)): wo[name] = rund_kit.farben_in_ecken(join([x for x in o if x], name, origin))
def beine(b, t, h, r=0.045, m=WD, aus=0.05): return [rohr([(x * (b + aus), y * (t + aus), 0), (x * b, y * t, h)], [r * 0.8, r], m, 6) for x in (-1, 1) for y in (-1, 1)]
def brett(b, t, h, z, m=WL, rand=WM): return form(kreis(b / 2, t / 2, 16, 7.0, pi / 16), h, (0, 0, z), m, 'XY', rand)
def augen(x, y, z, r=0.05, d=(0, 1, 0)):
    o = []
    for s in (-1, 1): o += [fleck(r, (s * x, y, z), d, WEISS, 9), fleck(r * 0.5, (s * x - s * r * 0.2, y + 0.004, z), d, SCHW, 7)]
    return o
def kissen(b, t, h, z, m, y=0.0, x=0.0): return kasten([(0.05, 0), (0.0, h * 0.35), (0.01, h * 0.7), (0.07, h)], b, t, m, (x, y, z), 14, 5.0)

# ================================================================ Möbel mit Farbwahl (F1, F2)
# Bananenlampe: eine Banane steht krumm im Topf, die Spitze leuchtet
pf = [(sin(t) * 0.3 - 0.12, 0, 0.16 + t * 0.62) for t in [k * pi / 8 for k in range(8)]]
neu([dreh([(0.2, 0), (0.23, 0.1), (0.2, 0.2), (0.17, 0.2), (0.16, 0.14)], F2, 11), rohr(pf, [0.09, 0.12, 0.135, 0.14, 0.135, 0.12, 0.09, 0.05], F1, 6), dreh([(0.05, 0), (0.17, 0.05), (0.2, 0.16), (0.12, 0.27), (0.02, 0.3)], GLOW, 9, (pf[-1][0], 0, pf[-1][2] - 0.02)),
     *schieb(augen(0.055, 0, 0, 0.04), (pf[3][0], 0.13, 0.96)), *schieb([form([(cos(a) * 0.06, sin(a) * 0.045) for a in [pi + k * pi / 5 for k in range(6)]], 0.01, (0, 0, 0), SCHW)], (pf[3][0], 0.135, 0.89))], "Ein_bananenlampe")
# Käsetisch: ein dickes Stück Käse auf drei Beinen, in einem Loch wohnt eine Maus
k = [(-0.6, -0.36), (0.6, -0.36), (0.66, -0.1), (0.05, 0.42), (-0.05, 0.42), (-0.66, -0.1)]
o = [form(k, 0.26, (0, 0, 0.55), F1, 'XY', F1)] + [form([(x * 1.02, y * 1.02) for x, y in k], 0.04, (0, 0, 0.7), F2, 'XY', F2)] + [rohr([(x * 1.15, y * 1.15, 0), (x, y, 0.45)], [0.035, 0.05], WD, 6) for x, y in ((-0.45, -0.24), (0.45, -0.24), (0, 0.26))]
for x, y, z, r in ((0.3, 0.17, 0.57, 0.07), (0.45, 0.04, 0.5, 0.045), (-0.42, 0.075, 0.5, 0.05)): o.append(fleck(r, (x, y + 0.03, z), (0.75 if x > 0 else -0.75, 1, 0), SCHW, 9))
o += [fleck(0.085, (-0.27, 0.215, 0.56), (-0.8, 1, 0), SCHW, 9), knolle((-0.29, 0.22, 0.54), 0.05, 0.05, 0.045, GRAU, 8, 4), kugel((-0.315, 0.265, 0.54), 0.014, NASE), kugel((-0.33, 0.21, 0.6), 0.025, ROSA), kugel((-0.25, 0.24, 0.6), 0.025, ROSA)]
neu(o, "Ein_kaesetisch")
# Wolkensofa
o = [knolle((x, y, z), r, r * 0.85, r * 0.8, F1, 10, 5) for x, y, z, r in ((-0.42, 0.02, 0.24, 0.27), (0, 0.05, 0.24, 0.29), (0.42, 0.02, 0.24, 0.27), (-0.45, -0.24, 0.55, 0.24), (-0.05, -0.27, 0.66, 0.29), (0.38, -0.25, 0.57, 0.26))]
o += [kissen(1.02, 0.44, 0.1, 0.4, F2, 0.06)] + [rohr([(x, y, 0), (x * 0.9, y, 0.14)], 0.035, WD, 6) for x in (-0.45, 0.45) for y in (-0.16, 0.2)]
o += [form(z, 0.03, (x, 0.3, 0.1), GELB) for x, z in ((-0.2, [(-0.03, 0.08), (0.04, 0.08), (0.01, 0.0), (0.05, 0.0), (-0.03, -0.12), (-0.005, -0.02), (-0.05, -0.02)]),)]
neu(o, "Ein_wolkensofa")
# Kaktus mit Hut: Garderobe
o = [dreh([(0.17, 0), (0.22, 0.24), (0.24, 0.26), (0.24, 0.32), (0.18, 0.32)], F2, 11), dreh([(0.13, 0.28), (0.16, 0.6), (0.165, 1.1), (0.13, 1.4), (0.05, 1.5)], F1, 10), rohr([(0.1, 0, 0.8), (0.32, 0, 0.84), (0.36, 0, 1.0), (0.36, 0, 1.2)], [0.07, 0.075, 0.07, 0.05], F1, 7), rohr([(-0.1, 0, 1.0), (-0.3, 0, 1.03), (-0.34, 0, 1.2), (-0.34, 0, 1.36)], [0.065, 0.07, 0.065, 0.045], F1, 7)]
o += [dreh([(0.27, 0), (0.28, 0.03), (0.14, 0.045), (0.12, 0.17), (0.08, 0.2)], ROT, 12, (0, 0, 1.44)), dreh([(0.145, 0.05), (0.14, 0.08)], CREME, 12, (0, 0, 1.44))] + augen(0.06, 0.168, 1.2, 0.04) + [form([(-0.09, 0), (0, 0.03), (0.09, 0), (0.05, -0.03), (0, -0.01), (-0.05, -0.03)], 0.03, (0, 0.17, 1.11), SCHW)]
for i in range(22):
    a = i * 2.4; z = 0.42 + i * 0.045
    if abs(sin(a) - 1) > 0.25 or z < 1.0: o.append(rohr([(cos(a) * 0.15, sin(a) * 0.15, z), (cos(a) * 0.21, sin(a) * 0.21, z + 0.02)], [0.008, 0.002], CREME, 3))
o += [kugel((-0.34, 0, 1.39), 0.05, ROSA)]
neu(o, "Ein_kaktus")
# Donut-Sessel
o = []
rg = [[Vector((cos(a) * (0.27 + cos(b) * 0.17), sin(a) * (0.27 + cos(b) * 0.17), 0.24 + sin(b) * 0.17)) for a in [i * tau / 16 for i in range(16)]] for b in [j * tau / 8 for j in range(9)]]
o.append(loft(rg, TEIG, False, False))
rg = [[Vector((cos(a) * (0.27 + cos(b) * 0.185), sin(a) * (0.27 + cos(b) * 0.185), 0.245 + sin(b) * 0.185 - (0.05 if j in (0, 5) and i % 3 == 0 else 0))) for i, a in [(i, i * tau / 16) for i in range(16)]] for j, b in [(j, 0.15 + j * (pi - 0.3) / 5) for j in range(6)]]
o.append(loft(rg, F1, False, False))
for i in range(26):
    a = i * 2.4; r = 0.18 + 0.18 * ((i * 7) % 10) / 10; z = 0.245 + 0.19 * math.sqrt(max(0, 1 - ((r - 0.27) / 0.185) ** 2))
    o += schieb([box((0.05, 0.016, 0.016), (0, 0, 0), (F2, BLAU, GELB, GRUEN)[i % 4])], (cos(a) * r, sin(a) * r, z), (0, 0, a * 3))
o += [dreh([(0.13, 0.05), (0.13, 0.36), (0.0, 0.37)], CREME, 10)]
o += schieb([form(kreis(0.36, 0.2, 14), 0.12, (0, 0, 0), F1, 'XZ', TEIG)], (0, -0.42, 0.56), (0.18, 0, 0))
neu(o, "Ein_donut")
# Frosch-Hocker
o = [knolle((0, 0, 0.22), 0.27, 0.25, 0.23, F1, 12, 6), kissen(0.34, 0.32, 0.06, 0.41, F2)] + [knolle((s * 0.13, 0.17, 0.42), 0.075, 0.075, 0.075, F1, 8, 4) for s in (-1, 1)] + augen(0.13, 0.247, 0.43, 0.045)
o += [rohr([(cos(a) * 0.2, 0.25 - abs(cos(a)) * 0.055, 0.25 + sin(a) * 0.07) for a in [pi + k * pi / 7 for k in range(8)]], 0.013, SCHW, 4)] + [knolle((s * 0.27, 0.08, 0.1), 0.09, 0.17, 0.1, F1, 8, 4) for s in (-1, 1)] + [form([(0, -0.04), (0.08, 0.1), (0.03, 0.07), (0, 0.13), (-0.03, 0.07), (-0.08, 0.1)], 0.03, (s * 0.2, 0.24, 0.02), F1, 'XY') for s in (-1, 1)]
neu(o, "Ein_frosch")
# Spiegelei-Teppich
neu([form([(cos(k * tau / 18) * (0.72 + 0.1 * sin(k * 1.9)), sin(k * tau / 18) * (0.64 + 0.1 * cos(k * 1.3))) for k in range(18)], 0.016, (0, 0, 0.009), F2, 'XY'), dreh([(0.27, 0.014), (0.24, 0.045), (0.12, 0.06), (0, 0.062)], F1, 14, (0.08, 0.05, 0), boden=False), form(kreis(0.05, 0.03, 8), 0.004, (0.0, 0.16, 0.058), WEISS, 'XY')], "Ein_spiegelei")
# Pizza-Teppich, ein Stück fehlt
def torte(r, a0, a1, n=14): return [(0, 0)] + [(cos(a0 + (a1 - a0) * i / n) * r, sin(a0 + (a1 - a0) * i / n) * r) for i in range(n + 1)]
o = [form(torte(0.78, 1.95, 1.95 + tau - 0.62), 0.03, (0, 0, 0.016), TEIG, 'XY', mitte=(0, -0.05)), form(torte(0.7, 2.0, 1.95 + tau - 0.67), 0.02, (0, 0, 0.026), F2, 'XY', mitte=(0, -0.05))]
o += [form(kreis(0.1, n=9), 0.012, (cos(a) * r, sin(a) * r, 0.04), F1, 'XY') for a, r in ((2.5, 0.45), (3.4, 0.5), (4.3, 0.3), (4.6, 0.56), (5.5, 0.45), (0.3, 0.5), (0.9, 0.28))] + [form(kreis(0.05, 0.025, 6), 0.012, (cos(a) * 0.4, sin(a) * 0.4, 0.042), GRUEN, 'XY') for a in (2.9, 3.9, 5.0, 6.0, 0.7)]
neu(o, "Ein_pizza")
# Singender Fisch auf einem Brett (Wand)
o = [form(schildform(0.62, 0.34), 0.05, (0, 0.025, 1.55), WD, 'XZ', WM), knolle((0, 0.11, 1.56), 0.27, 0.085, 0.115, F1, 12, 5)] + [form([(0, 0), (0.13, 0.13), (0.1, 0), (0.13, -0.13)], 0.03, (-0.26, 0.09, 1.56), F2), form([(-0.1, 0), (0.08, 0), (0.0, 0.1)], 0.025, (0.0, 0.1, 1.66), F2)]
o += [fleck(0.036, (0.16, 0.176, 1.59), (0.25, 1, 0.1), WEISS, 9), fleck(0.018, (0.165, 0.181, 1.59), (0.25, 1, 0.1), SCHW, 7), rohr([(0.27, 0.12, 1.545), (0.295, 0.13, 1.56), (0.29, 0.12, 1.53)], 0.02, ROT, 6)] + [form(kreis(0.03, n=7), 0.02, (0.24, 0.05, 1.42), ROT)]
o += [form(schildform(0.2, 0.06), 0.02, (-0.05, 0.05, 1.42), GOLD)]
neu(o, "Ein_singfisch")
# Verstärker mit Hörnern und Gitarre
o = [box((0.62, 0.34, 0.62), (0, 0, 0.35), F1, 0.03), box((0.54, 0.02, 0.4), (0, 0.172, 0.29), SCHW), box((0.54, 0.02, 0.09), (0, 0.175, 0.57), GOLD)] + [form(kreis(0.12, n=12), 0.02, (s * 0.13, 0.182, 0.29), F2, 'XZ', EIS) for s in (-1, 1)] + [form(kreis(0.045, n=8), 0.03, (s * 0.13, 0.186, 0.29), SCHW) for s in (-1, 1)]
o += [dreh([(0.018, 0), (0.015, 0.03)], SCHW, 6, (0, 0, 0)) and schieb([dreh([(0.02, 0), (0.016, 0.03)], SCHW, 7)], (x, 0.185, 0.57), (-pi / 2, 0, 0))[0] for x in (-0.2, -0.1, 0.0, 0.1, 0.2)] + [rohr([(s * 0.2, 0, 0.64), (s * 0.31, 0, 0.72), (s * 0.29, 0, 0.88)], [0.05, 0.04, 0.008], CREME, 7) for s in (-1, 1)]
o += schieb([form([(-0.13, -0.17), (0.13, -0.17), (0.16, -0.02), (0.05, 0.02), (0.12, 0.17), (0.03, 0.13), (-0.03, 0.13), (-0.12, 0.17), (-0.05, 0.02), (-0.16, -0.02)], 0.06, (0, 0, 0), F2, 'XZ', SCHW), box((0.05, 0.03, 0.55), (0, 0.02, 0.36), WM), form([(-0.05, 0), (0.05, 0), (0.09, 0.14), (0, 0.1), (-0.09, 0.14)], 0.03, (0, 0.02, 0.62), SCHW)], (0.46, 0.05, 0.22), (0.1, -0.16, 0))
o += [box((0.05, 0.05, 0.05), (x, y, 0.02), EIS) for x in (-0.26, 0.26) for y in (-0.12, 0.12)]
neu(o, "Ein_verstaerker")
# Discokugel an einem krummen Ständer
o = [dreh([(0.2, 0), (0.18, 0.05), (0.05, 0.09)], F1, 11), rohr([(0, 0, 0.07), (0, -0.04, 0.9), (0, -0.08, 1.6), (0, 0.0, 1.78), (0, 0.08, 1.72), (0, 0.1, 1.62)], 0.026, F1, 6)]
neu(o, "Ein_discokugel")
f = lambda r, b: (SILB, WEISS, F2)[(r * 3 + b * 5) % 3]
neu([dreh([(cos(-pi / 2 + k * pi / 8) * 0.2 + 0.001, sin(-pi / 2 + k * pi / 8) * 0.2) for k in range(9)], f, 14)], "DiscoKugel")
# Waschbär-Kissen: Sitzkissen mit Gesicht und Ringelschwanz
o = [kasten([(0.08, 0), (0.0, 0.1), (0.0, 0.2), (0.1, 0.3)], 0.62, 0.56, F1, (0, 0, 0), 16, 3.5)] + schieb([form(kreis(0.13, 0.085, 10), 0.012, (s * 0.12, 0, 0.0), SCHW, 'XZ') for s in (-1, 1)] + [form(kreis(0.05, 0.05, 9), 0.02, (s * 0.115, 0.004, 0.005), WEISS) for s in (-1, 1)] + [form(kreis(0.024, n=7), 0.026, (s * 0.105, 0.006, 0.005), SCHW) for s in (-1, 1)] + [form(kreis(0.075, 0.05, 9), 0.03, (0, 0.004, -0.06), F2), form(kreis(0.03, 0.022, 7), 0.05, (0, 0.006, -0.045), SCHW)], (0, 0.285, 0.16))
o += [form([(-0.09, 0), (0.09, 0), (0.03, 0.12), (-0.03, 0.12)], 0.05, (s * 0.2, 0.2, 0.25), F1) for s in (-1, 1)] + [rohr([(0.26, -0.18, 0.1), (0.42, -0.2, 0.1), (0.5, -0.05, 0.12), (0.48, 0.12, 0.14)], [0.07, 0.09, 0.09, 0.03], lambda r, b: (F2, SCHW, F2)[r % 3], 8)]
neu(o, "Ein_waschbaer")

# ================================================================ Was im Haus arbeitet und wächst
o = beine(0.46, 0.18, 0.66, 0.04) + [brett(1.12, 0.52, 0.08, 0.7), box((0.9, 0.36, 0.04), (0, 0, 0.24), WM, 0.01)] + [box((0.14, 0.16, 0.12), (-0.44, 0.2, 0.8), EIS, 0.015), rohr([(-0.44, 0.27, 0.8), (-0.44, 0.38, 0.8)], 0.015, EIS, 6), rohr([(-0.52, 0.38, 0.8), (-0.36, 0.38, 0.8)], 0.012, WD, 5)]
o += [box((1.06, 0.03, 0.56), (0, -0.24, 1.04), WM, 0.01), box((1.06, 0.14, 0.03), (0, -0.17, 1.1), WL, 0.008)] + [rohr([(x, -0.2, 0.8), (x, -0.2, 1.0)], 0.012, WD, 5) for x in (-0.35, -0.2, 0.3)] + [box((0.1, 0.03, 0.05), (-0.35, -0.2, 1.0), EIS), box((0.03, 0.02, 0.14), (-0.2, -0.2, 0.93), SILB), form([(-0.16, 0), (0.16, 0.03), (0.16, 0.08), (-0.16, 0.05)], 0.01, (0.3, -0.2, 0.9), SILB)]
o += [dreh([(0.03, 0), (0.05, 0.02), (0.0, 0.05)], ST, 6, (x, y, 0.74)) for x, y in ((0.4, 0.15), (0.34, 0.05), (0.45, 0.02))] + [dreh([(0.07, 0), (0.08, 0.1), (0.06, 0.1)], ROT, 8, (0.42, -0.02, 0.26)), box((0.3, 0.12, 0.1), (-0.2, 0.0, 0.31), WL, 0.01)]
neu(o, "Ein_murkelbank")
neu([dreh([(0.17, 0), (0.24, 0.26), (0.27, 0.28), (0.27, 0.35), (0.21, 0.35), (0.2, 0.31)], TON, 12), dreh([(0.21, 0.3), (0, 0.33)], ERDE, 10, boden=False)] + augen(0.075, 0.262, 0.23, 0.045, (0, 1, -0.2)) + [rohr([(cos(a) * 0.07, 0.247 , 0.14 + sin(a) * 0.035) for a in [pi + k * pi / 6 for k in range(7)]], 0.01, SCHW, 4)], "Ein_zimmerbaum")
neu([rohr([(0, 0, 0), (0.03, 0, 0.3), (-0.02, 0.01, 0.62), (0, 0, 0.8)], [0.05, 0.042, 0.034, 0.02], WD, 7), rohr([(0.02, 0, 0.35), (0.17, 0.02, 0.55)], [0.022, 0.014], WD, 5), rohr([(0, 0, 0.5), (-0.17, 0.02, 0.68)], [0.022, 0.014], WD, 5)] +
    [knolle(p, r, r * 0.95, r * 0.8, m, 8, 4) for p, r, m in (((0, 0, 0.98), 0.25, GRUEN), ((0.2, 0.03, 0.68), 0.15, LAUB2), ((-0.2, 0.03, 0.8), 0.17, GRUEN), ((0.06, 0.12, 0.88), 0.14, LAUB2))], "ZbKrone")
neu([dreh([(0.0, -0.06), (0.05, -0.04), (0.055, 0.0), (0.03, 0.045), (0, 0.05)], GOLD, 8), rohr([(0, 0, 0.04), (0.01, 0, 0.09)], 0.008, WD, 4)], "ZbFrucht")
neu([rohr([(0, 0, 0), (0.01, 0, 0.12), (0, 0, 0.2)], [0.012, 0.01, 0.008], GRUEN, 5), blatt((0, 0, 0.18), (1, 0, 0.6), 0.14, 0.09, LAUB2, 0.4, 2), blatt((0, 0, 0.18), (-1, 0.2, 0.6), 0.14, 0.09, GRUEN, 0.4, 2)], "ZbKeim")
# Murkels Figuren, alle etwa 22 cm hoch
H1 = mat("WoodSchnitz", (0.86, 0.6, 0.34)); H2 = mat("WoodSchnitz2", (0.66, 0.42, 0.22))
fg = lambda o, i: neu([brett(0.2, 0.14, 0.02, 0.01, H2, WD)] + o, "Murks%d" % i)
fg([knolle((0, -0.01, 0.075), 0.055, 0.075, 0.05, H1, 8, 4), knolle((0, 0.05, 0.145), 0.038, 0.038, 0.036, H1, 7, 4), form([(-0.02, 0), (0.02, 0), (0.012, 0.05), (-0.012, 0.05)], 0.012, (0, 0.075, 0.14), GELB, 'XY')] + schieb(augen(0.018, 0, 0, 0.009), (0, 0.088, 0.155)), 0)          # Ente
fg([knolle((0, 0, 0.09), 0.075, 0.055, 0.07, H1, 7, 4)] + augen(0.025, 0.054, 0.1, 0.012) + [rohr([(0.05, 0, 0.15), (0.06, 0, 0.18)], 0.008, GRUEN, 4)], 1)                                                                                                          # Kartoffel
fg([rohr([(0, 0, 0.02), (0.02, 0, 0.09), (-0.015, 0, 0.14)], [0.012, 0.01, 0.012], H1, 5), knolle((-0.02, 0, 0.185), 0.036, 0.014, 0.05, H1, 8, 4)] + schieb(augen(0.014, 0, 0, 0.008), (-0.02, 0.015, 0.195)), 2)                                                      # Löffel
fg([knolle((0, 0, 0.075), 0.06, 0.08, 0.055, H2, 8, 4), kugel((0, 0.095, 0.07), 0.016, SCHW)] + [rohr([(cos(a) * 0.04, -0.01 + 0.05 * cos(a * 3), 0.1 + 0.02 * sin(a * 2)), (cos(a) * 0.09, -0.03 + 0.08 * cos(a * 3), 0.17 + 0.02 * sin(a * 5))], [0.006, 0.002], ST, 3) for a in [k * 0.45 for k in range(14)]] + schieb(augen(0.022, 0, 0, 0.01), (0, 0.078, 0.095)), 3)  # Igel
fg([dreh([(0.055, 0.02), (0.06, 0.09), (0.045, 0.13)], H1, 9), rohr([(0.05, 0, 0.06), (0.1, 0, 0.12), (0.12, 0, 0.17)], [0.016, 0.012, 0.018], H1, 6), rohr([(-0.05, 0, 0.11), (-0.095, 0, 0.09), (-0.05, 0, 0.05)], 0.008, H2, 5)] + augen(0.02, 0.056, 0.1, 0.01), 4)  # Elefant, der eine Gießkanne ist
fg(sum([[box((0.09 - i * 0.012, 0.08 - i * 0.01, 0.035), (0.012 * sin(i * 1.7), 0, 0.04 + i * 0.036), (H1, H2)[i % 2], 0.006)] for i in range(5)], []) + [form([(0, 0), (0.05, 0.015), (0, 0.03)], 0.006, (0.02, 0, 0.21), ROT)], 5)                                                         # Turm
fg([knolle((0, 0, 0.12), 0.085, 0.03, 0.045, H1, 9, 4), form([(0, 0), (0.05, 0.05), (0.05, -0.05)], 0.012, (-0.085, 0, 0.12), H2, mitte=(0.03, 0))] + [rohr([(x, 0, 0.09), (x, 0, 0.02), (x, 0.03, 0.022)], 0.008, H2, 4) for x in (-0.03, 0.03)] + [fleck(0.011, (0.05, 0.028, 0.13), (0, 1, 0), WEISS, 7), fleck(0.005, (0.05, 0.03, 0.13), (0, 1, 0), SCHW, 6)], 6)  # Fisch mit Beinen
fg([form([(cos(k * 0.5) * (0.055 - k * 0.0035), sin(k * 0.5) * (0.055 - k * 0.0035)) for k in range(13)], 0.03, (-0.02, 0, 0.085), H2, mitte=(0, 0)), rohr([(-0.08, 0, 0.03), (0.05, 0, 0.03), (0.075, 0, 0.09)], [0.014, 0.018, 0.018], H1, 6)] + [rohr([(0.075, s * 0.008, 0.1), (0.09, s * 0.02, 0.14)], 0.004, H1, 3) for s in (-1, 1)], 7)  # Schnecke
fg([rohr([(-0.06, 0, 0.02), (-0.03, 0, 0.1), (0.02, 0, 0.1), (0.07, 0, 0.04), (0.08, 0, 0.12)], [0.01, 0.014, 0.014, 0.012, 0.01], H1, 6), knolle((0.085, 0, 0.15), 0.028, 0.02, 0.026, H1, 7, 4)] + schieb(augen(0.012, 0, 0, 0.008), (0.085, 0.022, 0.155)), 8)              # Regenwurm mit Haltung
neu(beine(0.02, 0.02, 0.01, 0.001)[:1] + [rohr([(x, y, 0), (x * 0.8, y * 0.8, 0.44)], [0.03, 0.04], WD, 6) for x, y in ((-0.2, -0.17), (0.2, -0.17), (0.02, 0.2))] + [brett(0.5, 0.46, 0.07, 0.46), form(schildform(0.3, 0.26), 0.05, (0, -0.2, 0.86), WL, 'XZ', WM), form(herz(0.08), 0.06, (0, -0.2, 0.86), ROT)] + [rohr([(s * 0.18, -0.19, 0.47), (s * 0.16, -0.22, 0.8)], 0.03, WD, 6) for s in (-1, 1)] + [rohr([(-0.12, 0.05, 0.5), (0.1, 0.09, 0.5)], 0.02, GOLD, 5)], "Ein_murkelstuhl")

# ================================================================ Maulwürfe
neu([dreh([(0.2, 0.0), (0.3, 0.12), (0.33, 0.32), (0.29, 0.55), (0.2, 0.7), (0.1, 0.76)], FELL, 12, sy=0.92), knolle((0, 0.12, 0.34), 0.22, 0.17, 0.27, FELL2, 10, 5)] + [knolle((s * 0.14, 0.12, 0.03), 0.1, 0.17, 0.05, NASE, 8, 3) for s in (-1, 1)] + [rohr([(0, -0.27, 0.12), (0, -0.42, 0.1), (0, -0.5, 0.18)], [0.035, 0.025, 0.012], NASE, 5)], "MwKoerper")
kopf = [knolle((0, 0, 0.16), 0.23, 0.22, 0.21, FELL, 12, 6), rohr([(0, 0.12, 0.13), (0, 0.3, 0.1), (0, 0.38, 0.12)], [0.13, 0.085, 0.045], FELL2, 9)] + [form(stern(0.075, 7, 0.55), 0.04, (0, 0.4, 0.12), NASE)]
kopf += [form(kreis(0.075, n=12), 0.02, (s * 0.09, 0.215, 0.23), SCHW, 'XZ', GOLD) for s in (-1, 1)] + [form(kreis(0.06, n=12), 0.026, (s * 0.09, 0.217, 0.23), WEISS) for s in (-1, 1)] + [form(kreis(0.02, n=7), 0.03, (s * 0.08, 0.22, 0.225), SCHW) for s in (-1, 1)]
kopf += [rohr([(s * 0.06, 0.33, 0.09), (s * 0.22, 0.36, 0.09 + d)], [0.004, 0.002], CREME, 3) for s in (-1, 1) for d in (-0.03, 0.04)] + [box((0.05, 0.02, 0.05), (0, 0.33, 0.03), WEISS)]
neu(kopf, "MwKopf", origin=(0, 0, 0))
neu([rohr([(0, 0, 0), (0, 0.05, -0.18), (0, 0.12, -0.28)], [0.07, 0.065, 0.055], FELL, 7), knolle((0, 0.17, -0.33), 0.085, 0.1, 0.045, NASE, 8, 4)] + [rohr([(x, 0.24, -0.34), (x * 1.2, 0.31, -0.36)], [0.018, 0.006], WEISS, 4) for x in (-0.05, 0, 0.05)], "MwArm")
neu([dreh([(0.2, 0.0), (0.21, 0.1), (0.2, 0.1)], GOLD, 10, deckel=False)] + [form([(-0.05, 0), (0.05, 0), (0, 0.11)], 0.03, (cos(a) * 0.195, sin(a) * 0.195, 0.09), GOLD, 'XZ' if abs(sin(a)) > 0.7 else 'YZ') for a in [k * tau / 6 for k in range(6)]] + schieb([rohr([(0, 0, 0.12), (0, 0, -0.02), (0.08, 0, -0.04)], [0.035, 0.035, 0.03], ROT, 7)], (0, 0.2, 0.02)), "MwKrone")
neu([dreh([(0.24, 0), (0.25, 0.03), (0.21, 0.05), (0.18, 0.14), (0.08, 0.2), (0, 0.21)], GELB, 12), rohr([(0, 0.15, 0.14), (0, 0.16, 0.2)], 0.025, CREME, 6), dreh([(0.012, 0), (0.026, 0.03), (0.0, 0.08)], GLOW, 6, (0, 0.16, 0.2))], "MwHelm")
neu([dreh([(0.315, 0.1), (0.345, 0.32), (0.305, 0.53)], LILA, 12, sy=0.95, deckel=False, boden=False), box((0.18, 0.04, 0.12), (0, 0.31, 0.26), GELB, 0.01)], "MwSchuerze")
neu([dreh([(0.2, 0), (0.24, 0.06), (0.17, 0.12), (0.05, 0.16)], ROSA, 10)] + [kugel((cos(a) * 0.17, sin(a) * 0.17, 0.08), 0.05, (WEISS, GELB)[k % 2]) for k, a in enumerate([j * tau / 7 for j in range(7)])], "MwHaube")

# ================================================================ Unterland: Welt aus verlorenen Sachen
S1 = mat("F1Socke", (0.85, 0.3, 0.25)); S2 = mat("F2Socke", (0.98, 0.95, 0.88))
neu([rohr([(0, 0, 0), (0, 0, -0.16), (0, 0.02, -0.3), (0, 0.1, -0.37), (0, 0.22, -0.38)], [0.075, 0.075, 0.08, 0.085, 0.05], lambda r, b: (S2, S1, S1, S2)[r], 8), dreh([(0.082, -0.05), (0.082, 0.01)], S2, 8), dreh([(0.077, -0.13), (0.077, -0.09)], S2, 8, deckel=False, boden=False)], "Socke")
o = []; bunt = [ROT, BLAU, GELB, GRUEN, LILA, ROSA, CREME, TON]
for i in range(70):
    a = i * 2.4; r = 1.35 * math.sqrt(1 - i / 70); z = 1.15 * (i / 70) ** 0.8
    o += schieb([rohr([(0, 0, 0), (0, 0, -0.18), (0, 0.08, -0.27), (0, 0.2, -0.28)], [0.09, 0.09, 0.095, 0.05], bunt[i % 8], 6)], (cos(a) * r, sin(a) * r, z + 0.12), (1.2 + 0.7 * sin(i), 0.8 * cos(i * 1.7), a))
o.append(dreh([(1.4, 0), (1.15, 0.45), (0.6, 0.95), (0.1, 1.1)], LILA, 12))
neu(o, "Sockenberg")
loef = lambda h, m=SILB: [rohr([(0, 0, 0), (0.02, 0, h * 0.5), (0, 0, h * 0.8)], [0.06, 0.05, 0.05], m, 6), schieb([dreh([(0.02, -0.05), (0.2, 0.0), (0.26, 0.05), (0.22, 0.06), (0.05, 0.0)], m, 10, sy=1.5)], (0, 0.02, h * 0.9 + 0.12), (-pi / 2 + 0.15, 0, 0))[0]]
gab = lambda h, m=SILB: [rohr([(0, 0, 0), (-0.02, 0, h * 0.5), (0, 0, h * 0.75)], [0.06, 0.05, 0.05], m, 6), box((0.34, 0.06, 0.12), (0, 0, h * 0.78), m, 0.02)] + [rohr([(x, 0, h * 0.8), (x, 0.03, h)], [0.032, 0.018], m, 5) for x in (-0.14, -0.047, 0.047, 0.14)]
neu(loef(2.6) + schieb(loef(1.5, GOLD), (0.35, 0.1, 0), (0, 0.2, 0.5)) + [dreh([(0.34, 0), (0.2, 0.14), (0.05, 0.18)], ERDE, 9)], "Loeffelbaum")
neu(gab(2.4) + schieb(gab(1.4, GOLD), (-0.35, 0.12, 0), (0, -0.22, -0.4)) + [dreh([(0.34, 0), (0.2, 0.14), (0.05, 0.18)], ERDE, 9)], "Gabelbaum")
o = [rohr([(0, 0, 0), (0.1, 0.02, -0.5), (-0.06, 0, -1.1), (0.02, 0, -1.6)], [0.16, 0.11, 0.07, 0.035], WD, 8), rohr([(0.08, 0.02, -0.4), (0.3, 0.1, -0.8), (0.34, 0.1, -1.05)], [0.06, 0.04, 0.012], WD, 6), rohr([(-0.02, 0, -0.8), (-0.24, -0.05, -1.1), (-0.3, -0.05, -1.3)], [0.05, 0.03, 0.01], WD, 6)]
neu(o + [form(kreis(0.09, n=10), 0.03, (0.02, 0, -1.68), GOLD, 'XZ', ROT)], "Kitzelwurzel")
neu([dreh([(0.07, 0), (0.05, 0.16), (0.06, 0.24)], CREME, 7), dreh([(0.03, 0.2), (0.2, 0.22), (0.17, 0.32), (0.06, 0.4), (0, 0.41)], TUERK, 9), dreh([(0.04, 0), (0.03, 0.1), (0.035, 0.14)], CREME, 6, (0.2, 0.05, 0)), dreh([(0.02, 0.12), (0.11, 0.13), (0.09, 0.19), (0, 0.23)], TUERK, 8, (0.2, 0.05, 0))], "Leuchtpilz")
o = [box((0.95, 0.8, 0.5), (0, 0, 0.25), LILA, 0.06), kissen(0.7, 0.62, 0.12, 0.48, ROT, 0.08)] + schieb([form(schildform(0.6, 0.9), 0.14, (0, 0, 0), LILA, 'XZ', GOLD)], (0, -0.36, 1.05), (0.1, 0, 0)) + [rohr([(s * 0.48, -0.3, 0.72), (s * 0.5, 0.36, 0.7), (s * 0.5, 0.42, 0.58)], 0.08, GOLD, 7) for s in (-1, 1)]
for k in range(5): o += schieb([rohr([(0, 0, 0), (0, 0, 0.24), (0, 0.06, 0.33), (0, 0.16, 0.34)], [0.055, 0.055, 0.058, 0.03], bunt[k], 6)], ((k - 2) * 0.17, -0.42, 1.42 - abs(k - 2) * 0.07), (0, (k - 2) * 0.16, 0))
neu(o, "Ein_sockenthron")
neu([box((0.12, 0.12, 1.5), (0, 0, 0.75), WD, 0.02), form([(-0.5, -0.13), (0.42, -0.13), (0.58, 0), (0.42, 0.13), (-0.5, 0.13)], 0.06, (0.1, 0.09, 1.25), WL, 'XZ', WM)], "UWeiser")
o = [dreh([(0.35, 0), (0.42, 0.2), (0.42, 0.62), (0.36, 0.8)], WM, 12, deckel=False), dreh([(0.36, 0.72), (0, 0.74)], ERDE, 10, boden=False)] + [dreh([(0.425, z), (0.43, z + 0.06)], EIS, 12, deckel=False, boden=False) for z in (0.2, 0.55)] + [knolle((cos(a) * 0.18, sin(a) * 0.18, 0.77), 0.06, 0.06, 0.06, SCHW, 6, 3) for a in [k * tau / 6 for k in range(6)]]
neu(o, "Knopffass")
neu([box((0.5, 0.36, 0.05), (0, 0, 0.66), WL, 0.01), box((0.08, 0.08, 0.64), (0, 0, 0.32), WD)] + [dreh([(0.07, 0), (0.08, 0.09), (0.065, 0.09)], CREME, 9, (0.12, 0, 0.685)), dreh([(0.05, 0.08), (0, 0.082)], ERDE, 8, (0.12, 0, 0.685)), dreh([(0.09, 0), (0.1, 0.02), (0, 0.02)], BLAU, 9, (-0.12, 0, 0.685)), knolle((-0.12, 0, 0.73), 0.05, 0.05, 0.03, TEIG, 7, 3)], "UTisch")

# ================================================================ Hochzeit
W = B
neu([rohr([(cos(a) * 1.15, 0, 1.25 + sin(a) * 1.05) for a in [pi * k / 12 for k in range(13)]], 0.07, WD, 7)] + [rohr([(s * 1.15, 0, 0), (s * 1.15, 0, 1.3)], 0.075, WD, 7) for s in (-1, 1)] + [knolle((cos(a) * 1.16, 0.02, 1.25 + sin(a) * 1.06), 0.17, 0.14, 0.14, (GRUEN, LAUB2)[k % 2], 7, 4) for k, a in enumerate([pi * j / 14 for j in range(15)])]
    + [kugel((cos(a) * 1.15, 0.15, 1.26 + sin(a) * 1.05), 0.075, (WEISS, ROSA, GELB)[k % 3]) for k, a in enumerate([pi * (j + 0.5) / 12 for j in range(12)])] + [knolle((s * 1.15, 0, 0.12), 0.24, 0.22, 0.14, GRUEN, 8, 4) for s in (-1, 1)] + [form(herz(0.24), 0.1, (0, 0.05, 2.36), ROT)], "HzBogen", W)
o = [dreh([(0.5, 0), (0.5, 0.05)], WD, 14, (0, 0, 0.72)), rohr([(0, 0, 0), (0, 0, 0.72)], [0.2, 0.08], WD, 8)]
for i, (r, z) in enumerate(((0.4, 0.77), (0.29, 1.01), (0.18, 1.25))):
    o += [dreh([(r, z), (r, z + 0.24), (0, z + 0.24)], CREME, 16), dreh([(r + 0.012, z + 0.17), (r + 0.016, z + 0.245), (r * 0.9, z + 0.25)], WEISS, 16, deckel=False)] + [kugel((cos(a) * r, sin(a) * r, z + 0.02), 0.028, (ROSA, ROT, GELB)[i]) for a in [k * tau / 12 for k in range(12)]]
o += [knolle((s * 0.06, 0, 1.55), 0.04, 0.04, 0.06, m, 7, 4) for s, m in ((-1, H1), (1, H1))] + [kugel((s * 0.06, 0, 1.64), 0.034, H1) for s in (-1, 1)] + [dreh([(0.045, 0), (0.03, 0.01), (0.03, 0.05), (0, 0.05)], SCHW, 7, (-0.06, 0, 1.665)), dreh([(0.05, 0), (0.02, 0.05), (0, 0.06)], WEISS, 7, (0.06, 0, 1.66))]
neu(o, "HzTorte", W)
ring = lambda x: loft([[Vector((x + cos(a) * (0.07 + cos(b) * 0.018), sin(a) * (0.07 + cos(b) * 0.018), 0.1 + sin(b) * 0.018)) for a in [i * tau / 12 for i in range(12)]] for b in [j * tau / 5 for j in range(6)]], (H1, H2), False, False)
neu([kissen(0.36, 0.28, 0.1, 0.0, ROT), ring(-0.06), ring(0.07)], "HzRinge", W)
neu([rohr([(0, 0, -0.18), (0, 0, 0)], [0.03, 0.045], GRUEN, 6)] + [kugel((cos(a) * r, sin(a) * r, 0.06 + h), 0.06, m) for a, r, h, m in [(k * tau / 6, 0.08, 0.0, (WEISS, ROSA, ROT)[k % 3]) for k in range(6)] + [(0, 0, 0.05, GELB)]] + [form([(-0.05, 0), (0.05, 0), (0.02, -0.16), (-0.03, -0.13)], 0.01, (0, 0.05, -0.05), CREME)], "HzStrauss", W)
neu([dreh([(0.18, 0), (0.17, 0.04)], WEISS, 10, deckel=False, boden=False)] + [kugel((cos(a) * 0.18, sin(a) * 0.18, 0.03), 0.045, (WEISS, ROSA)[k % 2]) for k, a in enumerate([j * tau / 9 for j in range(9)])] + [netz([(-0.19, -0.1, 0.04), (0.19, -0.1, 0.04), (0.27, -0.24, -0.4), (0.1, -0.28, -0.62), (-0.1, -0.28, -0.62), (-0.27, -0.24, -0.4), (0, -0.19, 0.05), (0, -0.31, -0.45)], [(0, 6, 7, 5), (6, 1, 2, 7), (7, 2, 3), (7, 3, 4), (7, 4, 5)], [WEISS])], "HzSchleier", W)
neu(beine(0.5, 0.12, 0.4, 0.035) + [brett(1.3, 0.34, 0.06, 0.42)] + [form(herz(0.07), 0.02, (s * 0.5, 0.18, 0.42), WEISS) for s in (-1, 1)], "HzBank", W)
neu([form(kreis(0.42, 0.34, 16, 9.0, pi / 16), 0.05, (0, 0.025, 1.55), WL, 'XZ', GOLD)] + [form(herz(0.09), 0.05, (s * 0.38, 0.04, 1.86), ROT) for s in (-1, 1)] + [form(schildform(0.3, 0.09), 0.03, (0, 0.05, 1.17), GOLD)], "Ein_hochzeitsbild")

# ================================================================ Detektiv Dackel Watson-los: "Inspektor Wurst"
neu([rohr([(0, -0.42, 0.3), (0, -0.2, 0.31), (0, 0.15, 0.3), (0, 0.34, 0.33)], [0.115, 0.15, 0.15, 0.13], BRAUN, 10), knolle((0, 0.1, 0.24), 0.11, 0.24, 0.08, BRAUN2, 8, 4), dreh([(0.135, 0), (0.135, 0.05)], ROT, 10, (0, 0, 0)) and schieb([dreh([(0.13, -0.02), (0.135, 0.03)], ROT, 10)], (0, 0.36, 0.36), (-0.9, 0, 0))[0]], "DkKoerper", W)
o = [knolle((0, 0.02, 0.07), 0.13, 0.14, 0.12, BRAUN, 10, 5), rohr([(0, 0.08, 0.05), (0, 0.27, 0.01), (0, 0.36, 0.01)], [0.09, 0.065, 0.045], BRAUN2, 8), kugel((0, 0.39, 0.03), 0.036, SCHW)] + schieb(augen(0.055, 0, 0, 0.032), (0, 0.142, 0.115))
o += [form([(0, 0), (s * 0.05, -0.02), (s * 0.07, -0.2), (s * 0.02, -0.25), (-s * 0.02, -0.18)], 0.09, (s * 0.12, 0.0, 0.12), BRAUN, mitte=(s * 0.03, -0.12)) for s in (-1, 1)]
KARO = mat("StoffKaro", (0.72, 0.56, 0.36)); KARO2 = mat("StoffKaro2", (0.45, 0.32, 0.2))
o += [dreh([(0.15, 0), (0.15, 0.05), (0.12, 0.11), (0.04, 0.14)], [KARO, KARO2], 12, (0, 0, 0.14))] + [schieb([form(kreis(0.1, 0.07, 9), 0.02, (0, 0, 0), KARO2, 'XY')], (0, s * 0.17, 0.155), (-0.25 * s, 0, 0))[0] for s in (-1, 1)] + [kugel((0, 0, 0.29), 0.03, ROT)]
neu(o, "DkKopf", W)
neu([rohr([(0, 0, 0.02), (0, 0, -0.14), (0, 0.02, -0.19)], [0.055, 0.045, 0.05], BRAUN, 7), knolle((0, 0.05, -0.2), 0.05, 0.07, 0.03, BRAUN2, 7, 3)], "DkBein", W)
neu([rohr([(0, 0, 0), (0, -0.12, 0.06), (0, -0.2, 0.18)], [0.04, 0.028, 0.008], BRAUN, 6)], "DkSchwanz", W)
gl = mat("GlasLupe", (0.75, 0.92, 1.0), 0.0, 0.1)
neu([loft([[Vector((cos(a) * (0.13 + cos(b) * 0.02), sin(b) * 0.02, sin(a) * (0.13 + cos(b) * 0.02))) for a in [i * tau / 14 for i in range(14)]] for b in [j * tau / 5 for j in range(6)]], GOLD, False, False), rohr([(0, 0, -0.14), (0, 0, -0.38)], [0.022, 0.028], WD, 7), form(kreis(0.125, n=12), 0.008, (0, 0, 0), gl)], "DkLupe", W)
# Spuren
fu = lambda x, y, r, g=1.0: [form(kreis(0.045 * g, 0.06 * g, 8), 0.012, (x, y, 0.008), ERDE, 'XY')] + [form(kreis(0.016 * g, 0.022 * g, 6), 0.012, (x + dx * g, y + 0.085 * g, 0.008), ERDE, 'XY') for dx in (-0.04, 0, 0.04)]
neu(sum([fu(0.1 * (-1) ** i, -0.4 + i * 0.27, 0) for i in range(4)], []), "SpPfoten", W)
neu(sum([[form([(0.1 * (-1) ** i + x, -0.45 + i * 0.3 + y) for x, y in ((-0.05, -0.13), (0.05, -0.13), (0.06, 0.05), (0.03, 0.13), (-0.03, 0.13), (-0.06, 0.05))], 0.012, (0, 0, 0.008), ERDE, 'XY')] for i in range(4)], []), "SpStiefel", W)
neu(sum([[form([(0.09 * (-1) ** i + x, -0.4 + i * 0.27 + y) for x, y in ((-0.012, -0.08), (0.012, -0.08), (0.012, 0), (0.07, 0.08), (0.05, 0.09), (0.0, 0.03), (0, 0.1), (-0.05, 0.09), (-0.07, 0.08), (-0.012, 0))], 0.012, (0, 0, 0.008), ERDE, 'XY', mitte=(0.09 * (-1) ** i, -0.38 + i * 0.27))] for i in range(4)], []), "SpKrallen", W)
neu([form([(0, -0.2), (0.05, -0.05), (0.06, 0.08), (0, 0.22), (-0.06, 0.08), (-0.05, -0.05)], 0.015, (0, 0, 0.06), WEISS, 'XY', ROT), rohr([(0, -0.28, 0.05), (0, 0.18, 0.075)], 0.008, CREME, 4)], "SpFeder", W)
neu([knolle((cos(k * 2.4) * 0.04 * k ** 0.6, sin(k * 2.4) * 0.05 * k ** 0.6, 0.02), 0.035, 0.03, 0.022, (TEIG, KAESE)[k % 2], 6, 3) for k in range(11)], "SpKruemel", W)
neu([form(kreis(0.11, n=12), 0.035, (0, 0, 0.03), BLAU, 'XY', WEISS)] + [form(kreis(0.018, n=6), 0.05, (x, y, 0.03), SCHW, 'XY') for x in (-0.03, 0.03) for y in (-0.03, 0.03)], "SpKnopf", W)
neu([rohr([(cos(k * 1.1) * (0.06 + 0.012 * k), sin(k * 1.1) * (0.06 + 0.01 * k), 0.02 + 0.012 * (k % 3)) for k in range(16)], 0.012, ROT, 4)], "SpFaden", W)
neu([rohr([(cos(a) * 0.03, sin(a) * 0.03, 0.01), (cos(a) * 0.09, sin(a) * 0.09, 0.09 + 0.03 * (k % 2))], [0.022, 0.004], (GRAU, SCHW)[k % 2], 4) for k, a in enumerate([j * tau / 9 for j in range(9)])], "SpFell", W)
neu([knolle((cos(k * 2.2) * 0.06, sin(k * 2.2) * 0.07, 0.025), 0.06, 0.055, 0.02, GOLD, 8, 3) for k in range(5)], "SpHonig", W)

for d, nm in ((A, "haus215"), (B, "fest215")):
    export(os.path.join(D, "..", "models", nm + ".glb"), list(d.values()))
    print(nm, sum(dreiecke(o) for o in d.values()), "Dreiecke", len(d))
alle = {**A, **B}
if "icons" in sys.argv:
    import re   # Bilder in den Farben, in denen das Stück im Laden steht
    nur = sys.argv[sys.argv.index("icons") + 1:]
    farb = [tuple(map(float, c.split(","))) if c else (1, 1, 1) for c in re.findall(r'\["[^"]+", Color(?:\.WHITE|\(([^)]+)\))\]', re.search(r"FARBEN := (.+?)\n##", open(os.path.join(D, "..", "lookliste.gd"), encoding="utf-8").read(), re.S)[1])]
    kauf = {k: (int(a), int(b)) for k, a, b in re.findall(r'"(\w+)": \[\d+, (\d+), (\d+)\]', open(os.path.join(D, "..", "einrichten.gd"), encoding="utf-8").read())}
    grund = lambda m: next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Base Color"]
    def dazu(n):   # was im Spiel als eigenes Teil daran hängt
        t, p = {"Ein_discokugel": ("DiscoKugel", (0, 0.1, 1.4)), "Ein_zimmerbaum": ("ZbKrone", (0, 0, 0.3))}.get(n, (None, 0))
        if t is None: return []
        alle[t].location = p; bpy.context.view_layer.update(); return [alle[t]]
    for n, o in alle.items():
        for m, f in zip((F1, F2), kauf.get(n[4:], ())): grund(m).default_value = grund(mat("Muster%d" % f, farb[f])).default_value[:]
        if n.startswith("Ein_") and (not nur or n[4:] in nur): render_icon(os.path.join(D, "..", "icons", n.lower() + ".png"), [o] + dazu(n), 128, cam_dir=(0.8, 1.7, 0.6 if n not in ("Ein_pizza", "Ein_spiegelei") else 2.2))
elif sys.argv[-1].startswith("/"):
    for g, d in ((0, A), (1, B)):
        l = list(d.values()); 
        for q in range(0, len(l), 12):
            for i, o in enumerate(l[q:q + 12]):
                o.scale = [1.3 / max(o.dimensions)] * 3; o.location = ((i % 6) * -1.6, (i // 6) * -2.2, 0); 
            bpy.context.view_layer.update()
            render_icon(os.path.join(sys.argv[-1], "h%d_%d.png" % (g, q // 12)), l[q:q + 12], 1100, cam_dir=(0.3, 1.7, 0.75))
print("OK")
