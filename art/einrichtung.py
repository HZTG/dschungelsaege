# Haus einrichten (einrichten.gd): 28 Möbel "Ein_<key>", das Brett für Funde aus dem Museum, Möbelkiste, Haustür und Klingel.
# Vorderseite +Y (Godot -Z), Ursprung = Mitte am Boden. An der Wand: Rücken bei y 0 (kleinstes y), Höhe wie im Haus.
# Aufruf: einrichtung.py [/ordner für Probebilder]; mit "icons" als letztem Wort entstehen icons/ein_<key>.png.
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from spass_kit import *
reset()
D = os.path.dirname(os.path.abspath(__file__))
WD = mat("WoodDark", (0.46, 0.26, 0.15)); WM = mat("WoodMid", (0.72, 0.46, 0.26)); WL = mat("WoodLight", (0.92, 0.7, 0.42))
RI = mat("Rinde", (0.45, 0.29, 0.17)); RID = mat("RindeDunkel", (0.33, 0.2, 0.12)); ST = mat("Stirnholz", (0.95, 0.77, 0.48)); STR = mat("StirnholzRing", (0.8, 0.56, 0.3))
EIS = mat("EisenDunkel", (0.33, 0.33, 0.38), 0.4, 0.5); GOLD = mat("Gold", (1.0, 0.76, 0.24), 0.5, 0.35); KUP = mat("Kupfer", (0.85, 0.45, 0.25), 0.5, 0.35)
ROT = mat("TuchRot", (0.85, 0.24, 0.2)); BLAU = mat("TuchBlau", (0.2, 0.46, 0.72)); CREME = mat("TuchCreme", (0.98, 0.9, 0.72)); GELB = mat("TuchGelb", (0.98, 0.76, 0.28)); LILA = mat("TuchLila", (0.56, 0.36, 0.66))
GRUEN = mat("Leaf", (0.36, 0.66, 0.28)); LEAF2 = mat("LeafHell", (0.55, 0.78, 0.3)); PAP = mat("PaperCream", (0.98, 0.93, 0.78)); SPIEG = mat("GlasSpiegel", (0.72, 0.88, 0.95), 0.2, 0.1)
WAS = mat("GlasBlau", (0.4, 0.72, 0.86), 0.0, 0.2); SCHW = mat("LackSchwarz", (0.12, 0.1, 0.12)); TON = mat("SteinTon", (0.8, 0.42, 0.26)); GLOW = mat("LampGlow", (1.0, 0.85, 0.45), emit=(1.0, 0.7, 0.3)); SEIL = mat("Seil", (0.85, 0.72, 0.48))
teile = {}
def neu(o, name): teile[name] = join(o, name)
def beine(b, t, h, r=0.045, m=WD, aus=0.05): return [rohr([(x * (b + aus), y * (t + aus), 0), (x * b, y * t, h)], [r * 0.8, r], m, 6) for x in (-1, 1) for y in (-1, 1)]
def brett(b, t, h, z, m=WL, rand=WM): return form(kreis(b / 2, t / 2, 16, 7.0, pi / 16), h, (0, 0, z), m, 'XY', rand)
def kissen(b, t, h, z, m, y=0.0, x=0.0): return kasten([(0.05, 0), (0.0, h * 0.35), (0.01, h * 0.7), (0.07, h)], b, t, m, (x, y, z), 14, 5.0)
def knauf(x, y, z, r=0.03, m=GOLD): return schieb([dreh([(r * 0.5, 0), (r, r * 0.8), (r * 0.6, r * 1.6)], m, 7)], (x, y, z), (-pi / 2, 0, 0))
def stumpf(r, h, n=11):
    def ring(q, z, f=0.0): return [Vector((cos(k * tau / n) * q * (1 + (f if k % 3 == 0 else 0)), sin(k * tau / n) * q * (1 + (f if k % 3 == 0 else 0)), z)) for k in range(n)]
    return [loft([ring(r * 1.05, 0, 0.12), ring(r, h * 0.3), ring(r, h)], lambda a, b: RI if (a + b) % 2 else RID, True, False)] + [form(kreis(r * q, n=n), 0.012, (0, 0, h + 0.004 + i * 0.005), (ST, STR)[i % 2], 'XY') for i, q in enumerate((0.93, 0.62, 0.52, 0.24, 0.15))]

# ---------------------------------------------------------------- Zum Sitzen (Sitzhöhe steht in einrichten.gd SITZ)
neu(stumpf(0.24, 0.44) + [kissen(0.4, 0.4, 0.08, 0.45, ROT)], "Ein_hocker")
o = beine(0.17, 0.17, 0.46) + [brett(0.46, 0.44, 0.07, 0.47)] + [rohr([(s * 0.18, -0.18, 0.46), (s * 0.19, -0.24, 1.0)], 0.035, WD, 6) for s in (-1, 1)]
o += schieb([form(schildform(0.3, 0.2), 0.05, (0, 0, 0), WL, 'XZ', WM), form(herz(0.06), 0.07, (0, 0, 0), ROT)], (0, -0.235, 0.92), (0.1, 0, 0)) + [rohr([(-0.18, -0.21, 0.68), (0.18, -0.21, 0.68)], 0.025, WM, 5)]
neu(o, "Ein_stuhl")
o = [rohr([(s * 0.27, cos(a) * -0.62, 0.62 - sin(a) * 0.58) for a in [0.9 + k * 0.17 for k in range(9)]], 0.035, WD, 6) for s in (-1, 1)]
o += [rohr([(s * 0.25, y, 0.06), (s * 0.24, y, 0.44)], 0.035, WD, 6) for s in (-1, 1) for y in (-0.2, 0.22)] + [brett(0.56, 0.52, 0.06, 0.45), kissen(0.48, 0.44, 0.08, 0.48, BLAU)]
o += schieb([rohr([(x, 0, 0), (x, 0, 0.72)], 0.03 if abs(x) > 0.2 else 0.02, WD if abs(x) > 0.2 else WM, 6) for x in (-0.24, -0.12, 0, 0.12, 0.24)] + [form(schildform(0.42, 0.16), 0.06, (0, 0, 0.72), WL, 'XZ', WM), kissen(0.4, 0.06, 0.34, 0.24, BLAU, 0.05)], (0, -0.22, 0.46), (0.22, 0, 0))
o += [rohr([(s * 0.27, -0.3, 0.72), (s * 0.29, 0.22, 0.7)], 0.035, WL, 6) for s in (-1, 1)] + [rohr([(s * 0.27, 0.18, 0.45), (s * 0.29, 0.18, 0.7)], 0.028, WD, 6) for s in (-1, 1)]
neu(o, "Ein_schaukelstuhl")
o = [schieb([rohr([(-0.62, 0, 0), (0.62, 0, 0)], 0.19, RI, 9)], (0, 0, 0.3))[0], brett(1.24, 0.4, 0.08, 0.45)] + [rohr([(s * 0.42, y, 0), (s * 0.4, y * 0.6, 0.3)], [0.05, 0.06], RID, 6) for s in (-1, 1) for y in (-0.17, 0.17)]
o += [form(kreis(0.17, n=9), 0.02, (s * 0.625, 0, 0.3), ST, 'YZ') for s in (-1, 1)]
neu(o, "Ein_bank")
o = [kasten([(0.02, 0.1), (0.0, 0.2), (0.0, 0.34)], 1.5, 0.72, ROT, (0, 0, 0), 16, 7.0)] + [dreh([(0.05, 0), (0.06, 0.1)], WD, 7, (x, y, 0)) for x in (-0.62, 0.62) for y in (-0.26, 0.26)]
o += [kissen(0.58, 0.54, 0.14, 0.33, GELB, 0.07, s * 0.3) for s in (-1, 1)] + schieb([kissen(1.3, 0.2, 0.56, 0.0, ROT)], (0, -0.27, 0.32), (0.12, 0, 0))
o += [kasten([(0.03, 0.12), (0.0, 0.2), (0.0, 0.52), (0.05, 0.62)], 0.2, 0.7, ROT, (s * 0.67, 0, 0), 14, 4.0) for s in (-1, 1)] + schieb([kissen(0.3, 0.1, 0.3, 0, BLAU)], (-0.36, -0.08, 0.47), (0.35, 0.2, 0.2))
neu(o, "Ein_sofa")
o = stumpf(0.36, 0.36) + [kissen(0.5, 0.48, 0.1, 0.38, GRUEN)] + [loft([[Vector((cos(a) * (0.37 + 0.02 * (k % 2)), sin(a) * (0.37 + 0.02 * (k % 2)), z)) for k, a in enumerate([pi + 0.0 + j * pi / 8 for j in range(9)])] + [Vector((cos(a) * 0.27, sin(a) * 0.27, z)) for a in [tau - j * pi / 8 for j in range(9)]] for z in (0.3, 0.75, 1.02)], lambda r, b: RI if b < 8 and b % 2 else RID if b < 8 else ST)]
neu(o, "Ein_sessel")
o = [rohr([(s * 0.17, cos(a) * -0.6, 0.62 - sin(a) * 0.58) for a in [0.75 + k * 0.205 for k in range(9)]], 0.035, ROT, 6) for s in (-1, 1)] + [rohr([(-0.17, y, 0.1), (0.17, y, 0.1)], 0.03, WD, 5) for y in (-0.26, 0.26)]
o += [rohr([(s * 0.16, y * 1.25, 0.08), (s * 0.1, y, 0.42)], [0.035, 0.05], WL, 6) for s in (-1, 1) for y in (-0.24, 0.24)] + [rohr([(0, -0.36, 0.5), (0, -0.25, 0.5), (0, 0.25, 0.5), (0, 0.34, 0.54)], [0.1, 0.16, 0.16, 0.1], WL, 9)]
o += [rohr([(0, 0.24, 0.55), (0, 0.4, 0.86)], [0.13, 0.09], WL, 8), rohr([(0, 0.36, 0.9), (0, 0.6, 0.8)], [0.1, 0.07], WL, 8), rohr([(-0.17, 0.42, 0.84), (0.17, 0.42, 0.84)], 0.022, WD, 6), kissen(0.3, 0.34, 0.06, 0.62, ROT, -0.02)]
o += [form([(-0.05, 0), (0.05, 0), (0, 0.13)], 0.03, (s * 0.06, 0.35, 0.96), WL, 'XZ') for s in (-1, 1)] + [fleck(0.022, (s * 0.092, 0.45, 0.89), (s, 0.1, 0.1), SCHW) for s in (-1, 1)] + [form([(0.16, 0.6), (0.42, 0.96), (0.35, 1.03), (0.12, 0.75)], 0.05, (0, 0, 0), SEIL, 'YZ'), rohr([(0, -0.34, 0.55), (0, -0.48, 0.5), (0, -0.5, 0.3)], [0.04, 0.06, 0.02], SEIL, 6)]
neu(o, "Ein_pferd")

# ---------------------------------------------------------------- Tische, Schränke, Kleines
o = [brett(1.3, 0.78, 0.08, 0.74)] + [form(kreis(0.5, 0.05, 12, 6.0), 0.01, (0, y, 0.785), WM, 'XY') for y in (-0.2, 0.2)] + [rohr([(s * 0.42, y * 0.3, 0), (s * 0.42, -y * 0.16, 0.7)], 0.05, WD, 6) for s in (-1, 1) for y in (-1, 1)] + [rohr([(-0.42, 0, 0.34), (0.42, 0, 0.34)], 0.04, WM, 6)]
o += [dreh([(0.13, 0), (0.18, 0.09), (0.16, 0.09), (0.11, 0.03)], TON, 10, (0.1, 0, 0.785), deckel=False)] + [dreh([(0.03, 0), (0.055, 0.05), (0.03, 0.1)], c, 7, (0.1 + x, y, 0.82)) for x, y, c in ((-0.05, 0.02, ROT), (0.05, 0.04, GRUEN), (0.0, -0.05, GELB))]
neu(o, "Ein_esstisch")
o = [brett(1.1, 0.6, 0.07, 0.74)] + beine(0.46, 0.22, 0.72, 0.04) + [box((0.34, 0.5, 0.3), (0.32, -0.01, 0.56), WM, 0.02), form(schildform(0.2, 0.1), 0.02, (0.32, 0.245, 0.56), WL)] + knauf(0.32, 0.255, 0.56)
o += schieb([form([(-0.13, -0.17), (0.13, -0.17), (0.13, 0.17), (-0.13, 0.17)], 0.008, (0, 0, 0), PAP, 'XY')], (-0.08, 0.06, 0.782), (0, 0, 0.25)) + [dreh([(0.05, 0), (0.05, 0.07), (0.03, 0.08)], SCHW, 7, (0.2, -0.1, 0.775)), rohr([(0.2, -0.1, 0.84), (0.27, -0.13, 1.1)], [0.006, 0.03], CREME, 5), dreh([(0.04, 0), (0.035, 0.12)], CREME, 7, (-0.42, -0.12, 0.775)), dreh([(0.012, 0), (0.025, 0.03), (0.0, 0.08)], GLOW, 6, (-0.42, -0.12, 0.9))]
neu(o, "Ein_schreibtisch")
o = [kasten([(0.02, 0.06), (0.0, 0.12), (0.0, 1.78), (0.03, 1.84)], 1.06, 0.52, WM, (0, 0, 0), 16, 9.0), box((1.12, 0.56, 0.07), (0, 0, 0.09), WD, 0.02), form([(-0.6, 0), (0.6, 0), (0.5, 0.12), (0.2, 0.16), (0, 0.26), (-0.2, 0.16), (-0.5, 0.12)], 0.56, (0, 0, 1.82), WD, 'XZ')]
o += [form(kreis(0.22, 0.76, 14, 6.0), 0.03, (s * 0.25, 0.262, 0.98), WL, 'XZ', WD) for s in (-1, 1)] + [form(herz(0.09), 0.02, (s * 0.25, 0.285, 1.42), ROT) for s in (-1, 1)] + knauf(-0.06, 0.28, 0.95) + knauf(0.06, 0.28, 0.95)
neu(o, "Ein_schrank")
o = [box((0.06, 0.32, 1.9), (s * 0.5, 0, 0.95), WD, 0.02) for s in (-1, 1)] + [box((1.0, 0.3, 0.05), (0, 0, z), WM, 0.01) for z in (0.1, 0.55, 1.0, 1.45, 1.86)] + [box((1.0, 0.03, 1.8), (0, -0.14, 0.97), RID, 0.0)]
farb = [ROT, BLAU, GRUEN, GELB, LILA, CREME]
for r in range(4):
    x = -0.45
    for k in range(9):
        b = 0.055 + 0.02 * ((k * 5 + r * 3) % 3); h = 0.26 + 0.035 * ((k * 7 + r) % 4)
        if x + b > 0.44 or (r == 2 and k == 5): break
        o += schieb([box((b * 0.92, 0.2, h), (0, 0, h / 2), farb[(k * 5 + r * 2) % 6], 0.008)], (x + b / 2, 0.0, 0.13 + r * 0.45), (0, 0.16 if (k + r) % 5 == 4 else 0, 0)); x += b + (0.05 if (k + r) % 5 == 4 else 0.0)
o += [dreh([(0.07, 0), (0.09, 0.08), (0.04, 0.16), (0.06, 0.22)], TON, 8, (0.28, 0, 1.03))]
neu(o, "Ein_buecher")
o = [kasten([(0.02, 0.05), (0.0, 0.1), (0.0, 0.8)], 0.96, 0.46, WM, (0, 0, 0), 16, 9.0), brett(1.04, 0.52, 0.06, 0.83)] + [dreh([(0.05, 0), (0.04, 0.06)], WD, 6, (x, y, 0)) for x in (-0.38, 0.38) for y in (-0.15, 0.15)]
for r in range(3): o += [form(kreis(0.42, 0.105, 12, 7.0), 0.03, (0, 0.232, 0.2 + r * 0.235), WL, 'XZ', WD)] + knauf(-0.2, 0.25, 0.2 + r * 0.235) + knauf(0.2, 0.25, 0.2 + r * 0.235)
neu(o, "Ein_kommode")
o = [kasten([(0.02, 0.0), (0.0, 0.05), (0.0, 0.34)], 0.86, 0.5, WM, (0, 0, 0), 16, 9.0), loft([[Vector((x, cos(a) * 0.26, 0.35 + sin(a) * 0.2)) for a in [k * pi / 7 for k in range(8)]] for x in (-0.44, 0.44)], WL)]
o += [loft([[Vector((x + d, cos(a) * 0.275, 0.345 + sin(a) * 0.215)) for a in [k * pi / 7 for k in range(8)]] for d in (-0.04, 0.04)], EIS) for x in (-0.28, 0.28)] + [box((0.08, 0.52, 0.34), (x, 0, 0.17), EIS, 0.01) for x in (-0.28, 0.28)] + [form(schildform(0.08, 0.14), 0.04, (0, 0.262, 0.32), GOLD), form(kreis(0.02, n=6), 0.05, (0, 0.265, 0.32), SCHW)]
neu(o, "Ein_truhe")
o = [brett(0.46, 0.42, 0.05, 0.5), box((0.38, 0.34, 0.2), (0, 0, 0.38), WM, 0.02), form(kreis(0.15, 0.07, 12, 7.0), 0.03, (0, 0.172, 0.38), WL, 'XZ', WD)] + beine(0.15, 0.13, 0.3, 0.03) + knauf(0, 0.19, 0.38)
o += [dreh([(0.07, 0), (0.05, 0.02), (0.035, 0.05), (0.035, 0.13)], CREME, 8, (-0.08, -0.04, 0.525)), dreh([(0.012, 0), (0.026, 0.03), (0.0, 0.09)], GLOW, 6, (-0.08, -0.04, 0.66))] + schieb([box((0.14, 0.19, 0.05), (0, 0, 0.025), BLAU, 0.01), box((0.13, 0.18, 0.03), (0.004, 0, 0.025), PAP)], (0.1, 0.02, 0.525), (0, 0, 0.3))
neu(o, "Ein_nachttisch")
o = [dreh([(0.2, 0), (0.18, 0.05), (0.06, 0.09)], WD, 10), rohr([(0, 0, 0.06), (0.05, 0, 0.5), (-0.03, 0, 1.0), (0, 0, 1.42)], 0.035, RI, 7), rohr([(0.03, 0, 0.75), (0.14, 0, 0.9)], [0.025, 0.012], RI, 5), blatt((0.13, 0, 0.88), (1, 0.3, 0.5), 0.12, 0.08, GRUEN), dreh([(0.27, 1.36), (0.25, 1.4), (0.13, 1.72), (0.02, 1.74)], [CREME, GELB], 12, boden=False), dreh([(0.24, 1.4), (0.2, 1.41)], GLOW, 10)]
neu(o, "Ein_lampe")
o = [dreh([(0.14, 0), (0.2, 0.22), (0.22, 0.24), (0.22, 0.29), (0.17, 0.29), (0.16, 0.26)], TON, 10), dreh([(0.17, 0.25), (0.0, 0.29)], RID, 9, boden=False)] + [blatt((cos(a) * 0.04, sin(a) * 0.04, 0.27), (cos(a), sin(a), 1.5 if k % 2 else 0.8), 0.52 if k % 2 else 0.42, 0.13, (GRUEN, LEAF2)[k % 2], 0.9, 4) for k, a in enumerate([j * tau / 10 for j in range(10)])]
neu(o, "Ein_farn")
o = [dreh([(0.2, 0), (0.18, 0.05), (0.05, 0.1), (0.045, 0.34), (0.08, 0.38)], WD, 9), rohr([(sin(a) * 0.3, 0, 0.72 - cos(a) * 0.3) for a in [k * pi / 8 - 0.1 for k in range(9)]], 0.022, GOLD, 6)]
o += schieb([dreh([(0.02, -0.25), (0.13, -0.215), (0.215, -0.13), (0.25, 0), (0.215, 0.13), (0.13, 0.215), (0.02, 0.25)], WAS, 12)] + [form(kreis(rx, ry, 7), 0.03, (0, 0, 0), GRUEN, 'XY') for rx, ry in ()], (0, 0, 0.7), (0, 0.35, 0))
for a, h, r in ((1.3, 0.25, 0.11), (2.1, -0.25, 0.1), (0.4, -0.1, 0.09), (3.6, 0.2, 0.12), (4.9, -0.1, 0.1), (5.6, 0.45, 0.08)):
    v = Vector((cos(a) * cos(h), sin(a) * cos(h), sin(h))); o.append(fleck(r, Vector((0, 0, 0.7)) + v * 0.246, v, LEAF2 if r > 0.1 else GRUEN, 7))
neu(o, "Ein_globus")
o = [kasten([(0.0, 0.0), (0.0, 0.3), (0.05, 0.36), (0.05, 1.4), (0.0, 1.46), (0.0, 1.95), (0.04, 2.0)], 0.52, 0.36, WD, (0, 0, 0), 16, 8.0), form([(-0.28, 0), (0.28, 0), (0.16, 0.08), (0, 0.2), (-0.16, 0.08)], 0.36, (0, 0, 1.98), WM, 'XZ'), form(kreis(0.19, n=16), 0.03, (0, 0.185, 1.7), PAP, 'XZ', GOLD), form(kreis(0.13, 0.42, 14, 5.0), 0.02, (0, 0.14, 0.88), RID, 'XZ', GOLD)]
o += [rohr([(0, 0.155, 1.25), (0, 0.155, 0.72)], 0.012, GOLD, 5), form(kreis(0.07, n=10), 0.03, (0, 0.16, 0.68), GOLD, 'XZ')] + [fleck(0.014, (sin(a) * 0.155, 0.202, 1.7 + cos(a) * 0.155), (0, 1, 0), SCHW) for a in [k * tau / 12 for k in range(12)]]
neu(o, "Ein_standuhr")
o = beine(0.2, 0.18, 0.5, 0.035) + [brett(0.54, 0.5, 0.05, 0.5), box((0.42, 0.4, 0.18), (0, 0, 0.61), WM, 0.02), dreh([(0.17, 0), (0.17, 0.02)], SCHW, 14, (0, 0.02, 0.705)), dreh([(0.05, 0), (0.05, 0.025)], ROT, 9, (0, 0.02, 0.705)), rohr([(0.21, 0, 0.6), (0.27, 0, 0.6), (0.27, 0.05, 0.54)], 0.014, EIS, 5)]
o += [rohr([(-0.14, -0.14, 0.7), (-0.16, -0.18, 0.9), (-0.08, -0.12, 1.02)], 0.028, GOLD, 7)] + schieb([dreh([(0.03, 0), (0.06, 0.12), (0.14, 0.24), (0.27, 0.32), (0.25, 0.32), (0.12, 0.23), (0.03, 0.1)], [GOLD, KUP], 12, deckel=False)], (-0.09, -0.13, 1.0), (-0.75, 0.25, 0)) + [rohr([(0.12, 0.12, 0.72), (0.06, 0.06, 0.735)], 0.012, EIS, 5)]
neu(o, "Ein_grammophon")
o = [dreh([(0.42, 0), (0.48, 0.5), (0.43, 0.5), (0.4, 0.36)], [WL, WM], 14, sy=0.8, deckel=False), dreh([(0.42, 0.4), (0.0, 0.41)], WAS, 14, sy=0.8, boden=False)] + [dreh([(0.44 + z * 0.12, z), (0.45 + z * 0.12, z + 0.05)], EIS, 14, sy=0.8, deckel=False, boden=False) for z in (0.09, 0.38)]
o += [dreh([(0.0, -r), (r, 0), (0.0, r)], mat("White", (1, 1, 1)), 7, (x, y, 0.43)) for x, y, r in ((0.1, 0.1, 0.08), (0.2, 0.0, 0.06), (0.02, 0.18, 0.05), (-0.22, -0.1, 0.07), (0.17, 0.14, 0.05))] + [dreh([(0.05, 0), (0.07, 0.05), (0.03, 0.09)], GELB, 8, (-0.1, 0.02, 0.41)), dreh([(0.03, 0), (0.035, 0.03), (0.0, 0.06)], GELB, 7, (-0.06, 0.05, 0.49)), form([(0, 0), (0.05, 0.01), (0, 0.02)], 0.03, (-0.03, 0.06, 0.51), ROT, 'XZ')]
neu(o, "Ein_zuber")
o = [dreh([(0.24, 0), (0.31, 0.3), (0.28, 0.6), (0.24, 0.6), (0.24, 0.5)], [WM, WL], 12, deckel=False)] + [dreh([(q, z), (q + 0.008, z + 0.05)], EIS, 12, deckel=False, boden=False) for q, z in ((0.272, 0.1), (0.297, 0.44))]
o += [dreh([(0.03, 0), (0.075, 0.05), (0.07, 0.1), (0.02, 0.12)], (ROT, ROT, LEAF2)[k % 3], 8, (cos(a) * q, sin(a) * q, 0.5 + h)) for k, (a, q, h) in enumerate([(j * tau / 6, 0.15, 0.0) for j in range(6)] + [(0.5, 0.07, 0.09), (2.7, 0.08, 0.09), (4.8, 0.07, 0.1)])]
neu(o, "Ein_fass")

# ---------------------------------------------------------------- Teppiche
o = [form(kreis(0.34, 0.95, 16, 9.0, pi / 16), 0.014, (0, 0, 0.008), ROT, 'XY'), form(kreis(0.28, 0.86, 16, 9.0, pi / 16), 0.014, (0, 0, 0.012), CREME, 'XY')] + [form([(0, -0.14), (0.2, 0), (0, 0.14), (-0.2, 0)], 0.014, (0, y, 0.016), (BLAU, ROT, GELB)[k % 3], 'XY') for k, y in enumerate((-0.6, -0.3, 0, 0.3, 0.6))] + [box((0.03, 0.09, 0.012), (x, s * 0.98, 0.007), CREME) for s in (-1, 1) for x in [-0.27 + 0.09 * k for k in range(7)]]
neu(o, "Ein_laeufer")
o = [form([(cos(k * pi / 8) * (0.82 if k % 2 else 0.7), sin(k * pi / 8) * (0.82 if k % 2 else 0.7)) for k in range(16)], 0.014, (0, 0, 0.008), GRUEN, 'XY'), form(kreis(0.6, n=16), 0.014, (0, 0, 0.012), CREME, 'XY')] + [form(kreis(0.17, 0.13, 9), 0.014, (cos(a) * 0.31, sin(a) * 0.31, 0.016), (ROT, GELB)[k % 2], 'XY') for k, a in enumerate([j * tau / 8 for j in range(8)])] + [form(kreis(0.19, n=12), 0.014, (0, 0, 0.022), BLAU, 'XY')]
neu(o, "Ein_blumen")

# ---------------------------------------------------------------- An der Wand (y 0 = Wand)
neu([form(kreis(0.27, 0.4, 18), 0.06, (0, 0.03, 1.5), WD, 'XZ', GOLD), form(kreis(0.21, 0.34, 18), 0.03, (0, 0.06, 1.5), SPIEG, 'XZ')] + schieb([form([(-0.02, -0.2), (0.02, -0.2), (0.05, 0.2), (0.01, 0.2)], 0.008, (0, 0, 0), PAP)], (-0.07, 0.077, 1.52), (0, 0.4, 0)) + [form(blume, 0.05, (0, 0.06, 1.93), ROT, 'XZ') for blume in [[(cos(k * pi / 5) * (0.08 if k % 2 else 0.05), sin(k * pi / 5) * (0.08 if k % 2 else 0.05)) for k in range(10)]]], "Ein_spiegel")
o = [form(schildform(0.1, 0.3), 0.04, (0, 0.02, 1.6), WD), rohr([(0, 0.03, 1.72), (0, 0.17, 1.76), (0, 0.18, 1.68)], 0.016, EIS, 6)] + [dreh(p, m, 8, (0, 0.18, 1.38)) for p, m in (([(0.08, 0), (0.09, 0.03), (0.06, 0.05)], EIS), ([(0.055, 0.05), (0.075, 0.13), (0.06, 0.21)], GLOW), ([(0.09, 0.21), (0.08, 0.24), (0.02, 0.3)], EIS))]
neu(o, "Ein_laterne")
o = [form(kreis(0.42, 0.32, 16, 9.0, pi / 16), 0.05, (0, 0.025, 1.55), WD, 'XZ', GOLD), form(kreis(0.35, 0.25, 16, 9.0, pi / 16), 0.02, (0, 0.052, 1.55), WAS, 'XZ')]
o += [form([(-0.33, -0.22), (0.33, -0.22), (0.33, -0.1), (0.1, -0.04), (-0.12, -0.1), (-0.33, -0.05)], 0.02, (0, 0.056, 1.55), LEAF2, 'XZ'), form(kreis(0.06, n=10), 0.02, (0.2, 0.056, 1.68), GELB, 'XZ')] + [form([(-0.1 * q, 0), (0.1 * q, 0), (0, 0.27 * q)], 0.02, (x, 0.061 + 0.002 * q, z), GRUEN, 'XZ') for x, z, q in ((-0.2, 1.42, 1.0), (-0.09, 1.38, 1.2), (0.12, 1.45, 0.8))]
neu(o, "Ein_bild")
o = [form(schildform(0.9, 0.2), 0.05, (0, 0.025, 1.66), WL, 'XZ', WD)] + [rohr([(x, 0.04, 1.64), (x, 0.13, 1.62), (x, 0.15, 1.7)], [0.025, 0.022, 0.03], RI, 6) for x in (-0.38, -0.13, 0.13, 0.38)]
o += [loft([[Vector((-0.38 + cos(a) * r, 0.13 + sin(a) * r * 0.6, z)) for a in [k * tau / 9 for k in range(9)]] for r, z in ((0.05, 1.66), (0.14, 1.4), (0.17, 1.0))], [ROT, ROT, SCHW]), dreh([(0.17, 0), (0.17, 0.02), (0.1, 0.03), (0.085, 0.14), (0.02, 0.15)], GELB, 10, (0.13, 0.17, 1.68)), rohr([(0.38, 0.14, 1.66), (0.36, 0.16, 1.3), (0.4, 0.14, 1.12)], [0.03, 0.05, 0.045], BLAU, 6)]
neu(o, "Ein_garderobe")
o = [form(kreis(0.24, n=18), 0.07, (0, 0.035, 1.62), WD, 'XZ', GOLD), form(kreis(0.19, n=18), 0.02, (0, 0.075, 1.62), PAP, 'XZ'), form([(-0.22, 0), (0.22, 0), (0, 0.2)], 0.09, (0, 0.045, 1.83), ROT, 'XZ')] + [fleck(0.014, (sin(a) * 0.155, 0.087, 1.62 + cos(a) * 0.155), (0, 1, 0), SCHW) for a in [k * tau / 12 for k in range(12)]] + [rohr([(s * 0.07, 0.05, 1.4), (s * 0.07, 0.05, z)], 0.006, EIS, 4) for s, z in ((-1, 1.18), (1, 1.05))] + [dreh([(0.005, 0), (0.035, 0.04), (0.02, 0.15), (0.0, 0.16)], RI, 7, (s * 0.07, 0.05, z - 0.1)) for s, z in ((-1, 1.14), (1, 1.01))]
neu(o, "Ein_wanduhr")
# Runde 215: Plattenwand (goldplatten.gd). Die Platten hängen einzeln davor (y 0.07), unten auf der Konsole steht der Spieler: Teller auf (0.2, 0.2, 0.995)
SAMT = mat("StoffNacht", (0.17, 0.2, 0.36))
o = [form(kreis(0.56, 0.53, 20, 9.0, pi / 20), 0.05, (0, 0.025, 1.62), WD, 'XZ', GOLD), form(kreis(0.52, 0.49, 20, 9.0, pi / 20), 0.02, (0, 0.05, 1.62), SAMT, 'XZ')]
o += [box((1.04, 0.36, 0.05), (0, 0.18, 0.9), WM, 0.02)] + [form([(0, 0), (0.28, 0), (0, -0.26)], 0.05, (s * 0.38, 0.03, 0.88), WD, 'YZ') for s in (-1, 1)]
o += [box((0.36, 0.3, 0.06), (0.2, 0.19, 0.955), WD, 0.015), dreh([(0.125, 0), (0.125, 0.012)], EIS, 16, (0.2, 0.2, 0.985)), rohr([(0.35, 0.1, 0.985), (0.35, 0.1, 1.02), (0.27, 0.19, 1.015)], 0.009, EIS, 5)]
o += [dreh([(0.06, 0), (0.05, 0.03), (0.025, 0.06)], GOLD, 9, (-0.27, 0.15, 0.925)), rohr([(-0.27, 0.15, 0.97), (-0.3, 0.13, 1.06), (-0.27, 0.16, 1.13)], 0.02, GOLD, 7)] + schieb([dreh([(0.02, 0), (0.035, 0.08), (0.08, 0.16), (0.15, 0.21), (0.14, 0.21), (0.07, 0.15), (0.02, 0.07)], [GOLD, KUP], 12, deckel=False)], (-0.27, 0.15, 1.12), (-1.0, -0.25, 0))
neu(o, "Ein_goldwand")
# Brett für einen Fund aus dem Museum: der Fund steht auf y 0.17, z 1.32
o = [form(schildform(0.5, 0.62), 0.04, (0, 0.02, 1.55), WM, 'XZ', WD), box((0.62, 0.3, 0.05), (0, 0.17, 1.295), WL, 0.02), form(schildform(0.24, 0.09), 0.03, (0, 0.32, 1.27), GOLD)] + [form([(0, 0), (0.22, 0), (0, -0.2)], 0.04, (s * 0.2, 0.03, 1.28), WD, 'YZ') for s in (-1, 1)]
neu(o, "FundBrett")

# ---------------------------------------------------------------- Fest im Haus: Möbelkiste, Tür (Angel bei x 0, geht nach +x), Klingel
o = [box((0.74, 0.44, 0.4), (0, 0, 0.24), WL, 0.02)] + [box((0.78, 0.48, 0.06), (0, 0, z), WD, 0.02) for z in (0.05, 0.44)] + [box((0.07, 0.48, 0.4), (x, 0, 0.24), WD, 0.015) for x in (-0.36, 0.36)] + [form(schildform(0.3, 0.2), 0.03, (0, 0.235, 0.25), CREME, 'XZ', WD)]
o += schieb([rohr([(0, 0, -0.07), (0, 0, 0.05)], 0.018, WM, 5), box((0.12, 0.03, 0.05), (0, 0, 0.06), EIS, 0.01)], (0.03, 0.255, 0.25), (0, 0.6, 0)) + schieb([rohr([(0.0, 0, 0.0), (0.3, 0, 0.35)], 0.03, WM, 6), dreh([(0.03, 0), (0.0, 0.1)], ROT, 6)], (-0.2, 0, 0.42)) + [rohr([(0.1, -0.05, 0.45), (0.2, -0.08, 0.72)], 0.05, CREME, 8), dreh([(0.09, 0), (0.12, 0.09)], BLAU, 9, (-0.12, 0.08, 0.46))]
neu(o, "MoebelKiste")
o = [box((0.225, 0.07, 2.02 - 0.03 * abs(k - 2)), (0.12 + k * 0.228, 0, 1.05), (WM, WL)[k % 2], 0.015) for k in range(5)] + [box((1.08, 0.03, 0.12), (0.575, -0.045, z), WD, 0.015) for z in (0.35, 1.7)] + [box((1.08, 0.03, 0.1), (0.575, 0.045, z), EIS, 0.015) for z in (0.35, 1.72)]
o += [form(herz(0.16), 0.1, (0.575, 0, 1.45), ROT)] + knauf(1.0, 0.05, 1.0, 0.045) + schieb(knauf(0, 0, 0, 0.045), (1.0, -0.05, 1.0), (0, 0, pi))
neu(o, "HausTuer")
o = [form(schildform(0.13, 0.3), 0.04, (0, 0.02, 0), WD), rohr([(0, 0.03, 0.1), (0, 0.15, 0.12)], 0.014, EIS, 5), dreh([(0.09, -0.1), (0.075, -0.05), (0.05, 0.03), (0.02, 0.06)], GOLD, 9, (0, 0.15, 0.05)), dreh([(0.0, -0.14), (0.025, -0.11), (0.0, -0.08)], EIS, 6, (0, 0.15, 0.05)), rohr([(0, 0.15, -0.08), (0, 0.15, -0.26)], 0.01, SEIL, 5), dreh([(0.0, 0), (0.03, 0.03), (0.0, 0.07)], ROT, 6, (0, 0.15, -0.32))]
neu(o, "Klingel")

# Eine Goldene Schallplatte, Mitte im Ursprung, Etikett weiß (goldplatten.gd färbt es je Lied)
RILLE = mat("GoldRille", (0.86, 0.6, 0.14), 0.5, 0.35)
neu([form(kreis(0.1, n=18), 0.008, (0, 0, 0), GOLD, 'XZ')] + [form(kreis(r, n=18), 0.0082 + k * 0.0006, (0, 0, 0), (RILLE, GOLD)[k % 2], 'XZ') for k, r in enumerate((0.09, 0.076, 0.066, 0.052))], "GoldPlatte")
neu([form(kreis(0.036, n=12), 0.014, (0, 0, 0), mat("EtikettWeiss", (1, 1, 1)), 'XZ')], "GoldEtikett")

print("Dreiecke", {n: dreiecke(o) for n, o in teile.items()})
export(os.path.join(D, "..", "models", "einrichtung.glb"), list(teile.values()))
if "icons" in sys.argv:
    for n, o in teile.items():
        if n.startswith("Ein_"): render_icon(os.path.join(D, "..", "icons", n.lower() + ".png"), [o], 128, cam_dir=(0.8, 1.7, 0.6))
    alt = {"haus.glb": ["MoebelBett", "MoebelOfen", "MoebelAxtwand", "MoebelTrophaeen"], "funde.glb": ["MoebelAndenken", "MoebelZaehl", "MoebelTisch", "MoebelTeppich"] + ["Fund_" + n for n in "schuh saege loeffel laterne kuckuck feder muecke flasche gebiss kompass helm fuss".split()]}
    for d, l in alt.items():
        bpy.ops.import_scene.gltf(filepath=os.path.join(D, "..", "models", d))
        for n in l:
            o = bpy.data.objects[n]; bpy.context.view_layer.update()
            render_icon(os.path.join(D, "..", "icons", ("ein_" + n[6:] if n[0] == "M" else "f" + n[1:]).lower() + ".png"), [o], 128, cam_dir=(0.8, 1.7, 0.6))
elif sys.argv[-1] in teile:  # nur ein Bild neu
    render_icon(os.path.join(D, "..", "icons", sys.argv[-1].lower() + ".png"), [teile[sys.argv[-1]]], 128, cam_dir=(0.8, 1.7, 0.6))
elif sys.argv[-1].startswith("/"):
    for i, o in enumerate(teile.values()): o.location = ((i % 9) * -1.7 + 7, (i // 9) * 3.0, 0)
    bpy.context.view_layer.update()
    for i in range(4):
        render_icon(os.path.join(sys.argv[-1], "reihe%d.png" % i), [o for k, o in enumerate(teile.values()) if k // 9 == i], 1500, cam_dir=(0.25, 1.7, 0.5))
print("OK")
