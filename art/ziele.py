# Update 162: der Kapitel-Pfahl und die acht Dinge, zwischen denen das Camp wählt (kapitel.gd). Vorderseite +Y (Godot -Z), Ursprung = Mitte am Boden.
# Pfahl: PfahlFuss, PfahlTeil0..4 (je 0.85 hoch, werden gestapelt), PfahlSpitze, Medaille, WahlSockel, WahlSchild.
# Wahl: Windmuehle + WindmuehleRad, Glockenturm + Glocke, AffenSchaukel + SchaukelSitz, AffenSchreck + SchreckArme,
#       LaternenBaum, Sternrohr + SternrohrRohr, RiesenSaege, HolzEule + EuleLid
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from spass_kit import *
reset()
D = os.path.dirname(os.path.abspath(__file__))
WD = mat("WoodDark", (0.46, 0.26, 0.15)); WM = mat("WoodMid", (0.72, 0.46, 0.26)); WL = mat("WoodLight", (0.92, 0.7, 0.42))
RI = mat("Rinde", (0.45, 0.29, 0.17)); RID = mat("RindeDunkel", (0.33, 0.2, 0.12)); ST = mat("Stirnholz", (0.95, 0.77, 0.48)); STR = mat("StirnholzRing", (0.8, 0.56, 0.3))
EIS = mat("EisenDunkel", (0.33, 0.33, 0.38), 0.4, 0.5); STA = mat("Stahl", (0.74, 0.77, 0.82), 0.4, 0.4); GOLD = mat("Gold", (1.0, 0.76, 0.24), 0.5, 0.35)
ROT = mat("TuchRot", (0.85, 0.24, 0.2)); BLAU = mat("TuchBlau", (0.2, 0.46, 0.72)); CREME = mat("TuchCreme", (0.98, 0.9, 0.72)); GRUEN = mat("Leaf", (0.36, 0.66, 0.28)); GRUEND = mat("LeafDunkel", (0.22, 0.48, 0.24))
LROT = mat("HolzRot", (0.84, 0.3, 0.2)); LBL = mat("HolzBlau", (0.22, 0.52, 0.72)); LGE = mat("HolzGelb", (0.98, 0.74, 0.22)); LGR = mat("HolzGruen", (0.38, 0.64, 0.3)); LVI = mat("HolzLila", (0.52, 0.36, 0.7)); LWE = mat("HolzWeiss", (0.97, 0.92, 0.8))
STEIN = mat("Stein", (0.62, 0.61, 0.6)); STEIND = mat("SteinDunkel", (0.46, 0.45, 0.47)); AUG = mat("Eye", (0.08, 0.06, 0.07)); DACH = mat("Dach", (0.78, 0.3, 0.2)); SEIL = mat("Seil", (0.85, 0.72, 0.48)); STROH = mat("Stroh", (0.95, 0.78, 0.38))
GLOW = mat("LampGlow", (1.0, 0.85, 0.45), emit=(1.0, 0.7, 0.3)); WEISS = mat("White", (1, 1, 1)); BAN = mat("StirnholzBanane", (1.0, 0.85, 0.2))
out = []; zeigen = {}
def neu(objs, name):
    o = join(objs, name); out.append(o); zeigen[name] = o; return o
def augen(x, y, z, r=0.13, weiss=LWE):
    o = []
    for s in (-1, 1):
        o += [form(kreis(r, n=9), 0.06, (s * x, y, z), weiss), form(kreis(r * 0.52, n=7), 0.05, (s * x * 0.92, y + 0.04, z - r * 0.1), AUG), form(kreis(r * 0.17, n=5), 0.03, (s * x * 0.92 + 0.03, y + 0.065, z + r * 0.12), WEISS)]
    return o
def stumpf(r, h, n=11, saat=0):
    def ring(q, z, fuss=0.0):
        return [Vector((cos(k * tau / n) * q * (1 + (fuss if k % 3 == saat % 3 else 0) + 0.04 * ((k * 7 + saat) % 3 - 1)), sin(k * tau / n) * q * (1 + (fuss if k % 3 == saat % 3 else 0) + 0.04 * ((k * 7 + saat) % 3 - 1)), z)) for k in range(n)]
    o = [loft([ring(r * 1.18, 0, 0.28), ring(r * 1.05, h * 0.16, 0.12), ring(r * 0.95, h * 0.5), ring(r, h)], lambda a, b: RI if (b + a) % 2 else RID, True, False)]
    return o + [form(kreis(r * 0.93, n=n), 0.03, (0, 0, h + 0.005), ST, 'XY'), form(kreis(r * 0.6, n=n), 0.012, (0, 0, h + 0.022), STR, 'XY'), form(kreis(r * 0.5, n=n), 0.012, (0, 0, h + 0.027), ST, 'XY')]
def bein(a, b, r, m, n=6): return rohr([a, b], r, m, n)

# ---------------------------------------------------------------- Pfahl
o = stumpf(0.85, 0.5, 13)
o += [ico(0.2, (cos(a) * 1.12, sin(a) * 1.12, 0.08), (STEIN, STEIND)[k % 2], 1, (1.2, 1, 0.8)) for k, a in enumerate(tau * i / 9 + 0.2 for i in range(9)) if not 0.9 < a % tau < 2.2]
neu(o, "PfahlFuss")
def block(m, m2, r=0.5):  # eine Trommel des Pfahls, unten und oben ein dunkler Kragen
    return [dreh([(r * 0.93, 0), (r * 1.04, 0.05), (r, 0.12), (r * 1.02, 0.45), (r, 0.74), (r * 1.04, 0.8), (r * 0.93, 0.85)], lambda a, b: m2 if a in (0, 5) else m, 12)]
# 0 Affe: große runde Ohren, helles Gesicht
o = block(WM, WD) + [form(kreis(0.4, 0.33, 12), 0.12, (0, 0.47, 0.42), WL)] + augen(0.15, 0.55, 0.52, 0.12) + [form(kreis(0.2, 0.12, 9), 0.1, (0, 0.55, 0.28), ST), form([(-0.13, 0.03), (0.13, 0.03), (0.07, -0.05), (-0.07, -0.05)], 0.03, (0, 0.62, 0.27), AUG)]
for s in (-1, 1): o += [form(kreis(0.24, n=10), 0.14, (s * 0.66, 0.05, 0.5), WM), form(kreis(0.14, n=8), 0.06, (s * 0.66, 0.14, 0.5), WL)]
neu(o, "PfahlTeil0")
# 1 Tukan: riesiger Schnabel, Flügel
o = block(LBL, WD) + augen(0.24, 0.47, 0.58, 0.13) + [loft([[Vector((cos(a) * b, y, z + sin(a) * h)) for a in (k * tau / 8 for k in range(8))] for y, b, h, z in ((0.4, 0.17, 0.16, 0.4), (0.75, 0.15, 0.15, 0.42), (1.02, 0.1, 0.11, 0.36), (1.18, 0.03, 0.05, 0.25))], lambda a, b: LROT if a == 2 else LGE)]
for s in (-1, 1): o += [form([(0, 0.7), (s * 0.55, 0.85), (s * 0.95, 0.7), (s * 0.78, 0.5), (s * 0.85, 0.38), (s * 0.6, 0.28), (s * 0.62, 0.14), (0, 0.1)], 0.1, (s * 0.38, -0.05, 0), (LBL, LGE)[0], rand=LGE, mitte=(s * 0.4, 0.5))]
neu(o, "PfahlTeil1")
# 2 Ent: Rinden-Gesicht mit Blätter-Brauen und Ast-Bart
o = block(LGR, WD) + augen(0.19, 0.48, 0.5, 0.12, LGE) + [form([(-0.09, 0.12), (0.09, 0.12), (0.14, -0.14), (-0.14, -0.14)], 0.2, (0, 0.52, 0.36), WD)]
for s in (-1, 1): o += [form([(0, 0), (0.2, 0.12), (0.42, 0.06), (0.3, -0.05)], 0.12, (s * 0.02 if s > 0 else -0.44, 0.5, 0.64), GRUEND), rohr([(s * 0.45, 0, 0.5), (s * 0.8, 0.05, 0.62), (s * 0.95, 0.1, 0.9)], [0.1, 0.07, 0.03], WD, 6), ico(0.2, (s * 0.97, 0.1, 0.93), GRUEN, 1, (1, 1, 0.8))]
o += [form([(x - 0.06, 0), (x + 0.06, 0), (x, -0.2 - 0.05 * (k % 2))], 0.08, (0, 0.5, 0.24), GRUEND) for k, x in enumerate((-0.24, -0.12, 0, 0.12, 0.24))]
neu(o, "PfahlTeil2")
# 3 Glut-Echse: Zähne, Hörner, Zacken
o = block(LROT, WD) + augen(0.23, 0.47, 0.58, 0.12, LGE) + [form([(-0.36, 0.1), (0.36, 0.1), (0.3, -0.12), (-0.3, -0.12)], 0.1, (0, 0.5, 0.27), AUG)]
o += [form([(x - 0.05, 0.1), (x + 0.05, 0.1), (x, -0.03)], 0.05, (0, 0.57, 0.27), WEISS) for x in (-0.28, -0.14, 0, 0.14, 0.28)] + [form([(x - 0.05, -0.12), (x + 0.05, -0.12), (x, 0.0)], 0.05, (0, 0.57, 0.27), WEISS) for x in (-0.21, -0.07, 0.07, 0.21)]
for s in (-1, 1): o += [rohr([(s * 0.42, 0.1, 0.62), (s * 0.7, 0.12, 0.7), (s * 0.82, 0.14, 0.98)], [0.13, 0.09, 0.015], LGE, 6), form([(0, 0.62), (s * 0.24, 0.5), (0, 0.42), (s * 0.24, 0.3), (0, 0.2)], 0.1, (s * 0.47, 0, 0), LGE, mitte=(s * 0.08, 0.4))]
neu(o, "PfahlTeil3")
# 4 Der alte Holzfäller: Bart, Mütze, zwei gekreuzte Äxte dahinter
o = block(ST, WD) + augen(0.17, 0.48, 0.52, 0.1) + [ico(0.1, (0, 0.6, 0.42), LROT), dreh([(0.53, 0.62), (0.56, 0.68), (0.54, 0.84), (0.42, 0.98), (0.12, 1.06)], LVI, 12)]
o += [form([(-0.42, 0.42), (-0.2, 0.36), (0, 0.4), (0.2, 0.36), (0.42, 0.42), (0.4, 0.12), (0.2, 0.14), (0.0, -0.1), (-0.2, 0.14), (-0.4, 0.12)], 0.14, (0, 0.5, 0), LWE, mitte=(0, 0.24))]
for s in (-1, 1): o += [rohr([(-s * 0.55, -0.42, 0.05), (s * 0.72, -0.42, 1.0)], 0.05, WD, 6), form([(0, 0), (s * 0.12, 0.3), (s * 0.4, 0.3), (s * 0.46, 0.02), (s * 0.3, -0.18)], 0.09, (s * 0.58, -0.42, 0.86), STA, mitte=(s * 0.24, 0.08))]
neu(o, "PfahlTeil4")
# Spitze: goldenes Sägeblatt
z = 14; pts = []
for k in range(z): pts += [(cos(k * tau / z) * 0.36, sin(k * tau / z) * 0.36), (cos((k + 0.7) * tau / z) * 0.48, sin((k + 0.7) * tau / z) * 0.48)]
neu([dreh([(0.3, 0), (0.2, 0.08), (0.1, 0.2), (0.07, 0.3)], WD, 9), form(pts, 0.07, (0, 0, 0.72), GOLD), form(kreis(0.17, n=10), 0.12, (0, 0, 0.72), LROT), form(stern(0.12), 0.16, (0, 0, 0.72), CREME)], "PfahlSpitze")
neu([form(kreis(0.075, n=8), 0.03, (0, 0, 0), GOLD), form(stern(0.045), 0.045, (0, 0, 0), WEISS)], "Medaille")
# Bogen-Brett für die Medaillen, steht hinter dem Pfahl
o = [form(schildform(2.5, 1.15, spitz=0), 0.09, (0, 0, 1.35), WM, rand=WD)] + [box((2.5, 0.05, 0.03), (0, 0.06, 1.35 + 0.23 * k), WD) for k in (-1.5, -0.5, 0.5, 1.5)]
for s in (-1, 1): o += [dreh([(0.13, 0), (0.1, 0.1), (0.09, 2.1), (0.12, 2.15), (0.04, 2.3)], WD, 7, (s * 1.35, -0.03, 0))]
neu(o, "MedaillenBrett")
neu([dreh([(0.13, 0), (0.05, 0.12), (0.04, 2.15)], WD, 6), ico(0.09, (0, 0, 2.2), GOLD), form([(0, 0), (0.62, -0.06), (0.5, -0.27), (0.62, -0.5), (0, -0.52)], 0.04, (0.03, 0, 2.1), ROT, rand=GOLD, mitte=(0.24, -0.27)), form(stern(0.13), 0.07, (0.26, 0, 1.83), GOLD)], "RuhmFahne")
neu(stumpf(0.62, 0.42, 11, 1), "WahlSockel")
neu([dreh([(0.06, 0), (0.05, 1.2)], WD, 6), form(schildform(0.62, 0.42, spitz=0), 0.07, (0, 0.06, 1.05), WL, rand=WD)], "WahlSchild")

# ---------------------------------------------------------------- Wahl 1: Windmühle oder Glockenturm
def turmform(z0, z1, r0, r1, n=8, wm=(WL, WM)): return dreh([(r0, z0), (r0 * 0.5 + r1 * 0.5, (z0 + z1) * 0.5), (r1, z1)], lambda a, b: wm[b % 2], n, phase=pi / 8)
o = [dreh([(1.0, 0), (1.05, 0.2), (0.92, 0.35)], lambda a, b: (STEIN, STEIND)[(a + b) % 2], 8, phase=pi / 8), turmform(0.3, 2.5, 0.84, 0.6), dreh([(0.68, 2.45), (0.7, 2.55), (0.5, 2.9), (0.06, 3.35), (0.02, 3.4)], DACH, 8, phase=pi / 8)]
o += [form([(-0.24, 0), (0.24, 0), (0.24, 0.62), (0.12, 0.8), (-0.12, 0.8), (-0.24, 0.62)], 0.12, (0, 0.74, 0.3), WD), ico(0.035, (0.13, 0.82, 0.68), GOLD), form(kreis(0.17, n=8), 0.1, (0, 0.64, 1.45), WD), form(kreis(0.12, n=8), 0.12, (0, 0.65, 1.45), GLOW), rohr([(0, 0.3, 2.2), (0, 0.98, 2.24)], 0.07, WD, 7), bein((-0.5, -0.3, 2.62), (-0.72, -0.75, 0.32), 0.05, WD), dreh([(0.3, 0), (0.34, 0.2), (0.22, 0.42), (0.26, 0.48)], CREME, 8, (0.86, 0.72, 0))]
neu(o, "Windmuehle")
o = [form(kreis(0.13, n=8), 0.16, (0, 0, 0), WD), ico(0.08, (0, 0.1, 0), GOLD)]
for k in range(4):
    a = k * pi / 2 + 0.3; c, s = cos(a), sin(a)
    p = lambda u, v: (c * u - s * v, s * u + c * v)
    o += [form([p(0, -0.035), p(1.35, -0.035), p(1.35, 0.035), p(0, 0.035)], 0.06, (0, 0.0, 0), WD), form([p(0.28, 0.035), p(1.33, 0.035), p(1.33, 0.36), p(0.28, 0.27)], 0.03, (0, 0.0, 0), (CREME, ROT)[k % 2], rand=CREME)]
    o += [form([p(u, 0.03), p(u + 0.04, 0.03), p(u + 0.04, 0.33), p(u, 0.33)], 0.05, (0, 0, 0), WD) for u in (0.45, 0.78, 1.11)]
neu(o, "WindmuehleRad")
o = [dreh([(0.95, 0), (1.0, 0.15), (0.85, 0.28)], lambda a, b: (STEIN, STEIND)[(a + b) % 2], 8, phase=pi / 8)]
for x in (-1, 1):
    for y in (-1, 1): o += [bein((x * 0.62, y * 0.62, 0.2), (x * 0.42, y * 0.42, 3.05), 0.085, WD, 6)]
for z_, w in ((0.95, 0.57), (1.75, 0.51)):
    for s in (-1, 1): o += [box((w * 2.1, 0.09, 0.12), (0, s * w, z_), WM, 0.01), box((0.09, w * 2.1, 0.12), (s * w, 0, z_ + 0.13), WM, 0.01)]
for s in (-1, 1): o += [bein((-s * 0.55, 0.57, 0.95), (s * 0.5, 0.53, 1.75), 0.045, WL, 5), bein((-s * 0.55, -0.57, 0.95), (s * 0.5, -0.53, 1.75), 0.045, WL, 5)]
o += [box((1.05, 0.1, 0.12), (0, 0, 2.86), WD, 0.01), dreh([(0.82, 3.0), (0.84, 3.08), (0.5, 3.4), (0.14, 3.95), (0.03, 4.05)], DACH, 8, phase=pi / 8), rohr([(0, 0, 4.0), (0, 0, 4.4)], 0.02, GOLD, 5), form([(0, 0), (0.34, 0.1), (0, 0.2)], 0.03, (0.01, 0, 4.18), ROT), rohr([(0.2, 0.0, 2.3), (0.2, 0.0, 0.75)], 0.022, SEIL, 5), ico(0.07, (0.2, 0, 0.72), LROT)]
neu(o, "Glockenturm")
neu([dreh([(0.36, -0.56), (0.33, -0.5), (0.24, -0.3), (0.2, -0.12), (0.1, -0.03), (0.05, 0.03)], GOLD, 10), ico(0.08, (0, 0, -0.58), EIS), dreh([(0.345, -0.46), (0.33, -0.41)], EIS, 10, deckel=False, boden=False)], "Glocke")

# ---------------------------------------------------------------- Wahl 2: Affen-Schaukel oder Affen-Schreck
o = []
for x in (-1.0, 1.0): o += [bein((x * 1.08, -0.7, 0), (x * 0.92, 0, 2.5), 0.09, RI, 7), bein((x * 1.08, 0.7, 0), (x * 0.92, 0, 2.5), 0.09, RI, 7), box((0.1, 0.95, 0.1), (x * 1.03, 0, 0.75), WM, 0.01)]
o += [rohr([(-1.15, 0, 2.48), (1.15, 0, 2.48)], 0.1, RI, 7)] + [blatt((x, 0, 2.52), (sin(x * 9), cos(x * 7), 0.25), 0.62, 0.3, (GRUEN, GRUEND)[k % 2]) for k, x in enumerate((-1.05, -0.8, -0.5, 0.45, 0.8, 1.08))]
for k in range(5): o += [rohr([(0.72 + 0.05 * (k - 2), 0.02, 2.38), (0.7 + 0.11 * (k - 2), 0.05, 2.18), (0.71 + 0.09 * (k - 2), 0.12, 1.98)], [0.03, 0.05, 0.02], BAN, 5)]
o += [dreh([(0.26, 0), (0.36, 0.12), (0.38, 0.3), (0.32, 0.32)], lambda a, b: (WL, WM)[b % 2], 10, (-0.62, 0.62, 0))] + [rohr([(-0.62 + 0.09 * (k - 2) - 0.1, 0.62, 0.3), (-0.62 + 0.09 * (k - 2), 0.62 + 0.05 * (k % 2), 0.42), (-0.62 + 0.09 * (k - 2) + 0.1, 0.62, 0.38)], [0.03, 0.055, 0.02], BAN, 5) for k in range(5)]
neu(o, "AffenSchaukel")
neu([rohr([(x, 0, 0), (x, 0, -1.62)], 0.022, SEIL, 5) for x in (-0.33, 0.33)] + [box((0.82, 0.32, 0.07), (0, 0, -1.63), LROT, 0.01)], "SchaukelSitz")
o = [dreh([(0.09, 0), (0.08, 2.0)], WD, 7), dreh([(0.26, 0.8), (0.44, 0.95), (0.4, 1.4), (0.3, 1.72), (0.12, 1.8)], lambda a, b: (BLAU, CREME)[(a + b) % 2], 10), dreh([(0.46, 0.55), (0.42, 0.7), (0.3, 0.95)], STROH, 10)]
o += [dreh([(0.1, 1.78), (0.3, 1.88), (0.35, 2.1), (0.27, 2.32), (0.1, 2.4)], CREME, 10), dreh([(0.6, 2.28), (0.58, 2.33), (0.3, 2.36), (0.24, 2.6), (0.1, 2.85), (0.03, 2.95)], WD, 10, (0, -0.02, 0)), dreh([(0.31, 2.34), (0.3, 2.42)], ROT, 10, (0, -0.02, 0), deckel=False, boden=False)]
o += augen(0.13, 0.32, 2.14, 0.09) + [form([(-0.18, 0.05), (-0.09, -0.02), (0, 0.04), (0.09, -0.02), (0.18, 0.05), (0.1, -0.08), (-0.1, -0.08)], 0.04, (0, 0.34, 1.96), AUG), form([(-0.03, 0.05), (0.03, 0.05), (0, -0.2)], 0.12, (0, 0.38, 2.08), LROT)]
o += [form([(-0.08, -0.12), (0.08, -0.12), (0.08, 0.1), (-0.08, 0.1)], 0.04, (0.16, 0.4, 1.25), ROT)] + stumpf(0.42, 0.16, 9)
neu(o, "AffenSchreck")
o = [rohr([(-1.05, 0, 0), (1.05, 0, 0)], 0.05, WD, 6)]
for s in (-1, 1): o += [rohr([(s * 0.25, 0, 0), (s * 0.82, 0, 0)], [0.19, 0.16], BLAU, 8), form([(0, 0), (s * 0.3, 0.14), (s * 0.18, 0.02), (s * 0.34, 0), (s * 0.18, -0.04), (s * 0.28, -0.16), (0, -0.06)], 0.1, (s * 0.8, 0, 0), STROH), rohr([(s * 0.7, 0.02, -0.1), (s * 0.7, 0.02, -0.4)], 0.015, SEIL, 4), dreh([(0.13, -0.68), (0.14, -0.64), (0.13, -0.42), (0.1, -0.4)], STA, 8, (s * 0.7, 0.02, 0))]
neu(o, "SchreckArme")

# ---------------------------------------------------------------- Wahl 3: Laternen-Baum oder Sternrohr
o = [rohr([(0, 0, 0), (0.1, 0, 0.9), (-0.08, 0.05, 1.8), (0.05, 0, 2.7)], [0.36, 0.24, 0.2, 0.12], RI, 8)] + [rohr([(cos(a) * 0.2, sin(a) * 0.2, 0.3), (cos(a) * 0.65, sin(a) * 0.65, 0.02)], [0.14, 0.03], RID, 5) for a in (0.3, 1.5, 2.8, 4.0, 5.2)]
la = []
for k, (a, z_, l) in enumerate(((0.2, 1.7, 0.95), (1.4, 2.0, 1.0), (2.5, 1.65, 0.9), (3.7, 2.1, 1.05), (4.9, 1.8, 0.95), (5.7, 2.45, 0.8))):
    e = (cos(a) * l, sin(a) * l, z_ + 0.45); o += [rohr([(0, 0, z_), (cos(a) * l * 0.6, sin(a) * l * 0.6, z_ + 0.32), e], [0.11, 0.07, 0.03], RI, 6), ico(0.36, (e[0], e[1], e[2] + 0.14), (GRUEN, GRUEND)[k % 2], 1, (1, 1, 0.7))]; la.append(e)
o += [ico(0.62, (0, 0, 2.95), GRUEN, 1, (1.1, 1.1, 0.75))]
for x, y, z_ in la: o += [rohr([(x, y, z_), (x, y, z_ - 0.28)], 0.013, SEIL, 4), dreh([(0.09, -0.02), (0.15, 0.1), (0.12, 0.26), (0.05, 0.3)], GLOW, 7, (x, y, z_ - 0.58)), dreh([(0.1, 0.25), (0.12, 0.29), (0.03, 0.35)], EIS, 7, (x, y, z_ - 0.58))]
neu(o, "LaternenBaum")
o = [dreh([(1.05, 0), (1.05, 0.16), (0.95, 0.2)], lambda a, b: (WM, WL)[b % 2], 12), form(stern(0.7, 8, 0.4), 0.02, (0, 0, 0.205), LBL, 'XY')] + [bein((cos(a) * 0.72, sin(a) * 0.72, 0.18), (cos(a) * 0.1, sin(a) * 0.1, 1.5), 0.06, WD) for a in (pi / 2, pi / 2 + tau / 3, pi / 2 - tau / 3)] + [ico(0.15, (0, 0, 1.55), GOLD), box((0.5, 0.36, 0.3), (-0.62, -0.42, 0.34), LROT, 0.02), box((0.42, 0.3, 0.05), (-0.62, -0.42, 0.51), CREME, 0.0)]
neu(o, "Sternrohr")
neu(schieb([dreh([(0.13, -0.95), (0.15, -0.9), (0.14, -0.3)], WD, 9), dreh([(0.17, -0.34), (0.18, -0.26), (0.18, 0.35), (0.2, 0.4)], LBL, 9), dreh([(0.21, 0.36), (0.22, 0.44), (0.23, 1.1), (0.29, 1.2), (0.27, 1.24)], GOLD, 9), form(kreis(0.23, n=9), 0.03, (0, 0, 1.22), GLOW, 'XY')], (0, 0, 0), (-pi / 2 + 0.55, 0, 0)), "SternrohrRohr")

# ---------------------------------------------------------------- Wahl 4: Riesen-Säge oder Holz-Eule
o = stumpf(0.95, 0.75, 13, 1)
zaehne = [form([(0.2, 0.2 + 0.3 * k), (0.42, 0.42 + 0.3 * k), (0.2, 0.5 + 0.3 * k)], 0.09, (0, 0, 0), STA) for k in range(9)]
o += schieb(zaehne + [form([(-0.24, 0.0), (0.24, 0.0), (0.24, 2.95), (-0.1, 3.05), (-0.24, 2.9)], 0.1, (0, 0, 0), GOLD), form([(-0.3, 2.95), (0.3, 3.0), (0.42, 3.3), (0.3, 3.75), (-0.25, 3.8), (-0.42, 3.4)], 0.22, (0, 0, 0), LROT, rand=WD), form(kreis(0.17, 0.2, 8), 0.24, (0, 0, 3.4), WD), form(stern(0.16), 0.14, (0, 0, 1.6), CREME)], (0.1, 0, 0.55), (0, 0.13, 0))
o += [dreh([(0.32, 0), (0.18, 0.08), (0.03, 0.14)], ST, 8, (0.62, 0.86, 0)), dreh([(0.25, 0), (0.15, 0.07), (0.03, 0.12)], ST, 8, (-0.75, 0.75, 0))]
neu(o, "RiesenSaege")
o = stumpf(0.8, 0.42, 13, 2) + [dreh([(0.55, 0.4), (0.78, 0.75), (0.82, 1.4), (0.72, 1.95), (0.78, 2.35), (0.6, 2.75), (0.2, 2.88)], WM, 12, sy=0.88)]
o += [form(kreis(0.52, 0.72, 12), 0.12, (0, 0.68, 1.2), WL)] + [form([(-0.09, 0.05), (0.09, 0.05), (0, -0.12)], 0.05, (x, 0.76, z_), WD) for z_, xs in ((1.6, (-0.22, 0, 0.22)), (1.32, (-0.33, -0.11, 0.11, 0.33)), (1.04, (-0.22, 0, 0.22))) for x in xs]
for s in (-1, 1): o += [form(kreis(0.36, n=12), 0.12, (s * 0.33, 0.6, 2.3), WL, rand=WD), form(kreis(0.25, n=10), 0.08, (s * 0.33, 0.68, 2.3), LGE), form(kreis(0.13, n=8), 0.06, (s * 0.32, 0.72, 2.3), AUG), form([(0, 0), (s * 0.4, 0.05), (s * 0.5, 0.5)], 0.16, (s * 0.22, 0.2, 2.62), WD), form([(0, 0.6), (s * 0.28, 0.2), (s * 0.24, -0.5), (0, -0.75)], 0.55, (s * 0.76, 0, 1.4), WD), form([(-0.17, 0), (0.17, 0), (0.2, 0.09), (0, 0.17), (-0.2, 0.09)], 0.35, (s * 0.28, 0.6, 0.42), LGE)]
o += [form([(-0.11, 0.08), (0.11, 0.08), (0, -0.24)], 0.26, (0, 0.76, 2.17), LGE)]
neu(o, "HolzEule")
neu([form(kreis(0.29, n=12), 0.05, (s * 0.33, 0.77, 2.3), WM, rand=WD) for s in (-1, 1)], "EuleLid")

for o in out: print("%-16s %5d Dreiecke" % (o.name, dreiecke(o)))
export(os.path.join(D, "..", "models", "ziele.glb"), out)
if os.environ.get("VORSCHAU"):
    z = zeigen
    z["PfahlFuss"].location = (0, 0, 0)
    for k in range(5): z["PfahlTeil%d" % k].location = (0, 0, 0.5 + 0.85 * k)
    z["PfahlSpitze"].location = (0, 0, 0.7 + 0.85 * 5); z["MedaillenBrett"].location = (3.2, 0, 0); z["WahlSockel"].location = (-2, 0, 0); z["WahlSchild"].location = (-3.2, 0, 0)
    a = [n for n in z if n.startswith("Pfahl")] + ["MedaillenBrett", "WahlSockel", "WahlSchild"]
    bpy.context.view_layer.update(); vorschau("Pfahl", [z[n] for n in a], ((0.35, 1.7, 0.35),), 900)
    for i, (n, t, p) in enumerate((("Windmuehle", "WindmuehleRad", (0, 0.98, 2.24)), ("Glockenturm", "Glocke", (0, 0, 2.78)), ("AffenSchaukel", "SchaukelSitz", (0, 0, 2.42)), ("AffenSchreck", "SchreckArme", (0, 0, 1.62)), ("LaternenBaum", "", None), ("Sternrohr", "SternrohrRohr", (0, 0, 1.62)), ("RiesenSaege", "", None), ("HolzEule", "", None))):
        x = Vector((4.6 - 3.0 * (i % 4), 0, 0 if i > 3 else 4.6)); z[n].location = x
        if t: z[t].location = x + Vector(p)
    a = ["Windmuehle", "WindmuehleRad", "Glockenturm", "Glocke", "AffenSchaukel", "SchaukelSitz", "AffenSchreck", "SchreckArme", "LaternenBaum", "Sternrohr", "SternrohrRohr", "RiesenSaege", "HolzEule"]
    bpy.context.view_layer.update(); vorschau("Wahl", [z[n] for n in a], ((0.35, 1.7, 0.35),), 1200)
print("OK")
