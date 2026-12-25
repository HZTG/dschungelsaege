# Update 159: neue Dinge im Camp. Vorderseite +Y (Godot -Z), Ursprung = Mitte am Boden.
# Museum: FundSockel (Baumstumpf mit Schild), FundSockelGross, zwölf Funde Fund_<id> (museum.gd FUNDE).
# Haus: MoebelAndenken, MoebelZaehl, MoebelTisch, MoebelTeppich, Andenken0..4 (haus.gd).
# Hütten der Freunde: FreundHuette, FreundTuer, FreundLicht, FreundPlatz. Bilder-Wand: LeuteWand, LeuteRahmen, LeuteWimpel (leutewand.gd). Turm: ZonenMast, ZonenFahne (bauwerk.gd).
# Baustelle: Saegeplatz, Saege, Brettlast (baustellen.gd).
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from spass_kit import *
reset()
D = os.path.dirname(os.path.abspath(__file__))
WD = mat("WoodDark", (0.46, 0.26, 0.15)); WM = mat("WoodMid", (0.72, 0.46, 0.26)); WL = mat("WoodLight", (0.92, 0.7, 0.42))
RI = mat("Rinde", (0.45, 0.29, 0.17)); RID = mat("RindeDunkel", (0.33, 0.2, 0.12)); ST = mat("Stirnholz", (0.95, 0.77, 0.48)); STR = mat("StirnholzRing", (0.8, 0.56, 0.3))
EIS = mat("EisenDunkel", (0.33, 0.33, 0.38), 0.4, 0.5); STA = mat("Stahl", (0.74, 0.77, 0.82), 0.4, 0.4); ROST = mat("Rost", (0.7, 0.36, 0.17)); GOLD = mat("Gold", (1.0, 0.76, 0.24), 0.5, 0.35)
ROT = mat("TuchRot", (0.85, 0.24, 0.2)); BLAU = mat("TuchBlau", (0.2, 0.46, 0.72)); CREME = mat("TuchCreme", (0.98, 0.9, 0.72)); GRUEN = mat("Leaf", (0.36, 0.66, 0.28)); PAP = mat("PaperCream", (0.98, 0.93, 0.78))
GLAS = mat("GlasGruen", (0.3, 0.68, 0.46), 0.1, 0.2); HARZ = mat("HarzGelb", (1.0, 0.66, 0.12), 0.1, 0.2); SCHW = mat("LackSchwarz", (0.12, 0.1, 0.12)); GIPS = mat("SteinGips", (0.93, 0.9, 0.84)); GIPSD = mat("SteinGipsTief", (0.7, 0.65, 0.58))
ZAHN = mat("StirnholzHell", (1.0, 0.9, 0.7)); ROSA = mat("LackRosa", (0.86, 0.42, 0.42)); FED = mat("FederBlau", (0.18, 0.58, 0.82)); FEDG = mat("FederGelb", (1.0, 0.78, 0.2)); SEIL = mat("Seil", (0.85, 0.72, 0.48))
GLOW = mat("LampGlow", (1.0, 0.85, 0.45), emit=(1.0, 0.7, 0.3)); WEISS = mat("White", (1, 1, 1))
out = []; zeigen = {}
def neu(objs, name):
    o = join(objs, name); out.append(o); zeigen[name] = o; return o


def stumpf(r, h, n=11, saat=0):
    """Baumstumpf mit Wurzelfüßen, oben glatte helle Scheibe mit Ringen"""
    def ring(q, z, fuss=0.0):
        return [Vector((cos(k * tau / n) * q * (1 + (fuss if k % 3 == saat % 3 else 0) + 0.04 * ((k * 7 + saat) % 3 - 1)), sin(k * tau / n) * q * (1 + (fuss if k % 3 == saat % 3 else 0) + 0.04 * ((k * 7 + saat) % 3 - 1)), z)) for k in range(n)]
    o = [loft([ring(r * 1.18, 0, 0.28), ring(r * 1.05, h * 0.16, 0.12), ring(r * 0.95, h * 0.5), ring(r, h)], lambda a, b: RI if (b + a) % 2 else RID, True, False)]
    o += [form(kreis(r * 0.93, n=n), 0.03, (0, 0, h + 0.005), ST, 'XY'), form(kreis(r * 0.62, n=n), 0.012, (0, 0, h + 0.022), STR, 'XY'), form(kreis(r * 0.52, n=n), 0.012, (0, 0, h + 0.027), ST, 'XY'), form(kreis(r * 0.24, n=8), 0.012, (0, 0, h + 0.032), STR, 'XY'), form(kreis(r * 0.16, n=8), 0.012, (0, 0, h + 0.037), ST, 'XY')]
    return o


# ---------------------------------------------------------------- Museum: Sockel mit Schild (Schild-Fläche: Mitte y 0.47, z 0.46, 30 Grad nach hinten geneigt)
s = stumpf(0.38, 0.78)
s += schieb([form(schildform(0.72, 0.4, spitz=0), 0.05, (0, 0, 0), WL, 'XZ', WD)], (0, 0.5, 0.47), (0.35, 0, 0)) + [rohr([(x, 0.36, 0.4), (x, 0.47, 0.42)], 0.03, WD, 5) for x in (-0.22, 0.22)]
neu(s, "FundSockel")
s = stumpf(0.95, 0.5, 15, 1)
s += schieb([form(schildform(1.0, 0.46), 0.06, (0, 0, 0), WL, 'XZ', WD)], (0, 1.12, 0.3), (0.45, 0, 0))
neu(s, "FundSockelGross")

# ---------------------------------------------------------------- Zwölf Funde (alle klar an der Silhouette zu erkennen)
# Zugsäge: langes gebogenes Blatt, zwei Griffe, steht schräg
def bg(x): return -0.09 * (1 - (x / 0.44) ** 2)
xs = [-0.44 + k * 0.088 for k in range(11)]
sg = [netz([(x, y, h) for x in xs for y, h in ((-0.011, bg(x)), (0.011, bg(x)), (0.011, 0.15), (-0.011, 0.15))], [(k * 4 + i, k * 4 + (i + 1) % 4, k * 4 + 4 + (i + 1) % 4, k * 4 + 4 + i) for k in range(10) for i in range(4)] + [(0, 1, 2, 3), (40, 41, 42, 43)], [STA])]
sg += [form([(x - 0.04, bg(x) + 0.01), (x + 0.04, bg(x) + 0.01), (x, bg(x) - 0.06)], 0.02, (0, 0, 0), STA) for x in [-0.4 + 0.08 * k for k in range(11)]]
sg += [form([(-0.2, 0.04), (0.05, 0.03), (0.02, 0.1), (-0.17, 0.11)], 0.028, (0, 0, 0), ROST)]
for x in (-0.47, 0.47): sg += [dreh([(0.035, 0), (0.05, 0.05), (0.032, 0.16), (0.05, 0.27), (0.03, 0.31)], WM, 7, (x, 0, 0.02)), box((0.07, 0.05, 0.09), (x * 0.95, 0, 0.09), EIS)]
o = schieb(sg, (0, 0, 0.27), (0, -0.3, 0)) + [box((0.3, 0.16, 0.05), (0, 0, 0.025), WD, 0.01)] + [form([(-0.05, 0), (0.05, 0), (0.05, 0.24), (0.025, 0.17), (-0.025, 0.17), (-0.05, 0.24)], 0.05, (x, 0.0, 0.04), WD, 'YZ') for x in (-0.1, 0.1)]
neu(o, "Fund_saege")
# Riesen-Holzschuh
def rg(y, b, h, z0): return [Vector((cos(a) * b, y, z0 + (sin(a) + 1) * h * 0.5)) for a in (k * tau / 12 for k in range(12))]
o = [loft([rg(-0.62, 0.2, 0.35, 0.04), rg(-0.55, 0.3, 0.52, 0.0), rg(-0.25, 0.32, 0.5, 0.05), rg(0.0, 0.34, 0.52, 0.03), rg(0.3, 0.38, 0.5, 0.0), rg(0.55, 0.3, 0.42, 0.05), rg(0.72, 0.16, 0.26, 0.24), rg(0.78, 0.05, 0.1, 0.42)], lambda r, b: ROT if r >= 4 and 1 <= b <= 4 else GOLD)]
o += [schieb([dreh([(0.27, 0), (0.29, 0.05), (0.23, 0.07)], WL, 12, sy=1.35, deckel=False, boden=False), dreh([(0.24, 0.0), (0.235, 0.035)], SCHW, 12, sy=1.35)], (0, -0.24, 0.52), (0.04, 0, 0))[k] for k in range(2)]
o += [form(stern(0.13), 0.05, (0, 0.33, 0.52), CREME, 'XY'), box((0.5, 0.24, 0.07), (0, 0.22, 0.02), WD, 0.02), box((0.4, 0.2, 0.07), (0, -0.48, 0.02), WD, 0.02)]
neu(o, "Fund_schuh")
# Laterne: verbeult, rostig, krummer Bügel
o = [dreh([(0.19, 0), (0.2, 0.05), (0.13, 0.09)], ROST, 8), dreh([(0.11, 0.09), (0.15, 0.2), (0.12, 0.33)], GLAS, 8), dreh([(0.15, 0.33), (0.17, 0.36), (0.07, 0.46), (0.07, 0.5), (0.1, 0.52)], lambda r, b: EIS if r % 2 else ROST, 8)]
o += [rohr([(cos(a) * 0.165, sin(a) * 0.165, 0.06), (cos(a) * 0.185, sin(a) * 0.185, 0.2), (cos(a) * 0.15, sin(a) * 0.15, 0.35)], 0.014, EIS, 4) for a in (pi / 4, 3 * pi / 4, 5 * pi / 4, 7 * pi / 4)]
o += [rohr([(-0.17, 0, 0.35), (-0.24, 0, 0.5), (-0.12, 0, 0.68), (0.08, 0, 0.7), (0.21, 0, 0.55), (0.17, 0, 0.35)], 0.016, EIS, 5)]
neu(schieb(o, (0, 0, 0), (0, 0.06, 0.3)), "Fund_laterne")
# Riesenfeder in einem Holzklotz
kiel = [(0.02 * sin(t * 5) + 0.22 * t * t, 0, 0.08 + 0.72 * t) for t in (k / 8 for k in range(9))]
def fd(t, q): return (0.02 * sin(t * 5) + 0.22 * t * t + q, 0.08 + 0.72 * t)
o = []
for k in range(7):  # sieben Federäste je Seite, oben gelb
    t = 0.2 + 0.11 * k; br = (0.1, 0.15, 0.18, 0.18, 0.16, 0.12, 0.07)[k]
    for s_ in (-1, 1): o.append(form([fd(t, 0), fd(t + 0.02, s_ * br * 0.6), fd(t + 0.16, s_ * br), fd(t + 0.2, s_ * br * 0.45), fd(t + 0.14, 0)], 0.03 + 0.004 * (k % 2), (0, 0, 0), FEDG if k > 4 else (FED if k % 2 else BLAU)))
o += [rohr(kiel, [0.03 - 0.002 * k for k in range(9)], CREME, 5), dreh([(0.17, 0), (0.17, 0.08), (0.1, 0.13)], WD, 8)]
neu(o, "Fund_feder")
# Verbogener Löffel auf Kissen
o = [kasten([(0.03, 0), (0.0, 0.05), (0.04, 0.11)], 0.56, 0.36, ROT, n=16, eck=5)] + [ico(0.035, (x, y, 0.06), GOLD) for x in (-0.26, 0.26) for y in (-0.16, 0.16)]
o += [rohr([(0.2, 0, 0.14), (0.05, 0, 0.17), (-0.05, 0, 0.32), (0.05, 0, 0.44), (0.02, 0, 0.55)], [0.035, 0.024, 0.022, 0.024, 0.03], STA, 6), schieb([dreh([(0.02, -0.035), (0.11, 0.0), (0.12, 0.03), (0.09, 0.012), (0.02, -0.01)], STA, 12, sx=0.8, sy=1.2)], (0.0, 0.0, 0.67), (pi / 2 - 0.25, 0, 0))[0]]
neu(o, "Fund_loeffel")
# Mücke im Harz: großer Tropfen, innen eine dicke Mücke (dunkel, von allen Seiten vorne aufgesetzt sichtbar)
o = [dreh([(0.16, 0.02), (0.26, 0.12), (0.27, 0.26), (0.18, 0.42), (0.07, 0.54), (0.02, 0.62)], HARZ, 9), dreh([(0.24, 0), (0.24, 0.05)], WD, 9)]
for s in (-1, 1):
    y = s * 0.262
    o += [dreh([(0.03, -0.09), (0.05, 0), (0.02, 0.08)], SCHW, 6, (0, y, 0.24), sy=0.5), ico(0.045, (0, y, 0.36), SCHW), rohr([(0, y, 0.37), (0.03, y + s * 0.0, 0.45)], 0.01, SCHW, 4)]
    o += [form(kreis(0.075, 0.035, 8), 0.012, (t * 0.085, y, 0.3), CREME) for t in (-1, 1)] + [rohr([(t * 0.03, y, 0.24), (t * 0.11, y, 0.2), (t * 0.13, y, 0.13)], 0.009, SCHW, 4) for t in (-1, 1)]
neu(o, "Fund_muecke")
# Flaschenpost liegt schräg auf einem Ständer, Zettel guckt raus
f = [dreh([(0.1, 0), (0.13, 0.03), (0.13, 0.3), (0.05, 0.42), (0.05, 0.54), (0.065, 0.55), (0.065, 0.58)], GLAS, 9), form([(-0.03, 0), (0.09, 0), (0.09, 0.16), (-0.03, 0.16)], 0.02, (0, 0, 0.5), PAP), form(kreis(0.075, n=10), 0.02, (0, 0.13, 0.17), ROT), form(kreis(0.045, n=8), 0.03, (0, 0.13, 0.17), CREME)]
o = schieb(f, (-0.22, 0, 0.17), (0, 1.0, 0)) + [form([(-0.12, 0), (0.12, 0), (0.12, h), (0, h - 0.07), (-0.12, h)], 0.05, (x, 0, 0), WD, 'YZ') for x, h in ((-0.12, 0.17), (0.14, 0.3))]
neu(o, "Fund_flasche")
# Hölzernes Gebiss, offen
o = []
for t in (0, 1):
    teil = [form([(cos(a) * 0.24, sin(a) * 0.2) for a in (k * pi / 8 for k in range(9))] + [(cos(a) * 0.13, sin(a) * 0.09) for a in (k * pi / 8 for k in range(8, -1, -1))], 0.1, (0, 0, 0), ROSA, 'XY', mitte=(0, 0.15))]
    for k in range(7):
        a = pi * (0.06 + 0.88 * k / 6)
        teil.append(box((0.085, 0.06, 0.1 if k != 3 or t else 0.15), (cos(a) * 0.19, sin(a) * 0.155, 0.075), ZAHN, 0.012, rot=(0, 0, a - pi / 2)))
    o += schieb(teil, (0, -0.1, 0.06), (0, 0, 0)) if t == 0 else schieb(teil, (0, -0.1, 0.42), (pi - 0.4, 0, pi))
o += [rohr([(x, -0.1, 0.08), (x * 1.15, -0.16, 0.25), (x, -0.1, 0.42)], 0.02, GOLD, 5) for x in (-0.2, 0.2)]
neu(schieb(o, (0, -0.02, 0), (0, 0, 0)), "Fund_gebiss")
# Kompass: aufgeklappt, Nadel zeigt auf Messer und Gabel
o = [dreh([(0.24, 0), (0.27, 0.04), (0.27, 0.1), (0.24, 0.13)], GOLD, 14), form(kreis(0.225, n=14), 0.02, (0, 0, 0.13), PAP, 'XY')]
o += [form([(0, -0.02), (0.035, 0), (0, 0.17), (-0.035, 0)], 0.02, (0, 0, 0.155), ROT, 'XY', mitte=(0, 0.04)), form([(0, 0.02), (0.035, 0), (0, -0.15), (-0.035, 0)], 0.02, (0, 0, 0.155), EIS, 'XY', mitte=(0, -0.04)), ico(0.025, (0, 0, 0.17), GOLD)]
deck = [form(kreis(0.26, n=14), 0.04, (0, 0, 0.27), GOLD), form(kreis(0.21, n=14), 0.05, (0, 0, 0.27), BLAU), box((0.03, 0.06, 0.24), (-0.06, 0, 0.27), CREME), box((0.03, 0.06, 0.24), (0.06, 0, 0.23), CREME)] + [box((0.022, 0.06, 0.09), (0.025 + k * 0.035, 0, 0.37), CREME) for k in range(3)]
o += schieb(deck, (0, -0.24, 0.1), (0.25, 0, 0)) + [rohr([(cos(a) * 0.05, 0.31 + sin(a) * 0.05, 0.07) for a in (k * tau / 8 for k in range(9))], 0.014, GOLD, 4)]
neu(o, "Fund_kompass")
# Zwergen-Helm auf einem Ei-Becher mit Ei
o = [dreh([(0.13, 0), (0.12, 0.03), (0.05, 0.07), (0.05, 0.13), (0.13, 0.2), (0.14, 0.27)], WM, 10), dreh([(0.1, 0.2), (0.15, 0.3), (0.13, 0.42)], CREME, 10)]
o += schieb([dreh([(0.235, 0), (0.235, 0.05), (0.21, 0.07), (0.19, 0.17), (0.1, 0.27), (0.02, 0.31)], lambda r, b: GOLD if r < 2 else (STA if b % 4 else EIS), 12), dreh([(0.03, 0.3), (0.035, 0.34), (0.005, 0.42)], GOLD, 6)] + [rohr([(s * 0.2, 0, 0.12), (s * 0.32, 0, 0.16), (s * 0.36, 0, 0.29)], [0.05, 0.038, 0.008], CREME, 6) for s in (-1, 1)], (0, 0, 0.33), (0.0, 0.17, 0))
neu(o, "Fund_helm")
# Kuckucksuhr ohne Kuckuck
o = [box((0.36, 0.2, 0.34), (0, 0, 0.27), WM, 0.02), form([(-0.18, 0.44), (0.18, 0.44), (0, 0.64)], 0.2, (0, 0, 0), WM)]
o += [box((0.36, 0.28, 0.05), (s * 0.13, 0.01, 0.55), WD, rot=(0, s * 0.84, 0)) for s in (-1, 1)] + [form(kreis(0.12, n=12), 0.03, (0, 0.11, 0.25), CREME), box((0.018, 0.02, 0.09), (0, 0.13, 0.28), SCHW), box((0.07, 0.02, 0.018), (0.03, 0.13, 0.25), SCHW)]
o += [form([(-0.05, 0), (0.05, 0), (0.05, 0.08), (0, 0.12), (-0.05, 0.08)], 0.02, (0, 0.105, 0.42), SCHW), box((0.05, 0.02, 0.11), (-0.08, 0.13, 0.47), ROT, rot=(0, 0, 0.7)), box((0.05, 0.02, 0.11), (0.08, 0.13, 0.47), ROT, rot=(0, 0, -0.7))]
o += [rohr([(0, 0.12, 0.43), (0.03, 0.17, 0.46), (0, 0.22, 0.42), (-0.03, 0.26, 0.46), (0, 0.3, 0.42)], 0.012, STA, 4), form(schildform(0.12, 0.08), 0.015, (0, 0.31, 0.38), PAP)]
o += [box((0.3, 0.24, 0.05), (0, 0, 0.075), WD, 0.01), box((0.2, 0.18, 0.06), (0, 0, 0.03), WD)] + [form(blattform, 0.03, (s * 0.21, 0.05, 0.4), GRUEN) for s in (-1, 1) for blattform in [[(0, -0.08), (0.05 * s, 0), (0, 0.09), (-0.03 * s, 0)]]]
neu(o, "Fund_kuckuck")
# Riesiger Fußabdruck in Gips, steht schräg wie ein Bild
def fuss(k=1.0): return [(-0.07 * k, -0.24), (0.07 * k, -0.24), (0.1 * k, -0.12), (0.08 * k, 0.0), (0.13 * k, 0.12), (0.07 * k, 0.17), (-0.09 * k, 0.17), (-0.13 * k, 0.1), (-0.07 * k, -0.02), (-0.1 * k, -0.14)]
t = [form(kreis(0.27, 0.38, 14, 3.0), 0.09, (0, 0, 0), GIPS, mitte=(0, 0)), form(fuss(), 0.11, (0, 0, -0.03), GIPSD, mitte=(0, 0))]
t += [form(kreis(r, r * 1.15, 8), 0.11, (x, 0, z), GIPSD) for x, z, r in ((-0.115, 0.2, 0.045), (-0.045, 0.225, 0.034), (0.015, 0.225, 0.03), (0.07, 0.21, 0.027), (0.115, 0.175, 0.024))]
o = schieb(t, (0, 0, 0.38), (0.2, 0, 0)) + [box((0.36, 0.22, 0.05), (0, 0, 0.025), WD, 0.01), rohr([(0, -0.08, 0.5), (0, -0.2, 0.03)], 0.025, WD, 5)]
neu(o, "Fund_fuss")

# ---------------------------------------------------------------- Haus: Möbel, die zeigen, was man geschafft hat (Rückseite an der Wand = -Y)
o = []
for k, z in enumerate((0.62, 1.12, 1.62)):
    o += [box((1.5, 0.24, 0.05), (0, 0.12, z), WM, 0.01)] + [form([(0.02, z - 0.02), (0.2, z - 0.02), (0.02, z - 0.2)], 0.05, (x, 0, 0), WD, 'YZ') for x in (-0.6, 0.6)]
o += [box((0.07, 0.05, 1.5), (x, 0.0, 1.2), WD, 0.01) for x in (-0.6, 0.6)] + [form([(-0.75, 1.93), (0.75, 1.93), (0.6, 2.06), (0, 2.16), (-0.6, 2.06)], 0.05, (0, 0.0, 0), WD), form(stern(0.08), 0.03, (0, 0.035, 2.03), GOLD)]
neu(o, "MoebelAndenken")
# Kleine Schnitzereien: eine je zwei Zonen (Baum, Pilz, Berg, Kristall, Tukan)
A = [dreh([(0.05, 0), (0.035, 0.03)], WD, 6), dreh([(0.03, 0.02), (0.025, 0.1)], RI, 6)]
neu(A + [dreh([(0.1, 0.09), (0.05, 0.18), (0.075, 0.18), (0.005, 0.32)], GRUEN, 7)], "Andenken0")
neu([dreh([(0.06, 0), (0.035, 0.05), (0.035, 0.14)], CREME, 7), dreh([(0.12, 0.13), (0.1, 0.2), (0.04, 0.26), (0.005, 0.27)], ROT, 9)] + [fleck(0.022, (cos(a) * 0.085, sin(a) * 0.085, 0.22), (cos(a), sin(a), 0.9), CREME) for a in (0.6, 1.9, 3.2, 4.6)], "Andenken1")
neu([dreh([(0.13, 0), (0.07, 0.15), (0.045, 0.2)], GIPSD, 6, deckel=False), dreh([(0.05, 0.19), (0.005, 0.3)], CREME, 6), dreh([(0.06, 0), (0.005, 0.17)], GIPSD, 5, (0.09, 0.03, 0))], "Andenken2")
neu([dreh([(0.1, 0), (0.08, 0.04)], WD, 7)] + schieb([dreh([(0.04, 0), (0.055, 0.16), (0.004, 0.27)], BLAU, 5)], (0, 0, 0.03)) + schieb([dreh([(0.03, 0), (0.035, 0.1), (0.004, 0.17)], FED, 5)], (0.04, 0.02, 0.03), (0, 0.5, 0)), "Andenken3")
neu([dreh([(0.07, 0), (0.05, 0.03)], WD, 7), dreh([(0.03, 0.03), (0.07, 0.1), (0.06, 0.19), (0.065, 0.25), (0.01, 0.31)], SCHW, 8), dreh([(0.035, 0.0), (0.045, 0.05), (0.005, 0.1)], CREME, 7, (0, 0.04, 0.09))] + schieb([dreh([(0.035, 0), (0.03, 0.09), (0.004, 0.15)], FEDG, 6)], (0, 0.05, 0.25), (-1.75, 0, 0)), "Andenken4")
# Zähl-Brett: für je so viele Bäume eine Kerbe, Kreidefläche in der Mitte (Text aus dem Spiel)
o = [form(schildform(0.9, 0.72), 0.05, (0, 0.03, 1.45), WM, 'XZ', WD), form(schildform(0.78, 0.5), 0.07, (0, 0.03, 1.42), WD)] + schieb([form([(-0.02, -0.18), (0.02, -0.18), (0.025, 0.14), (-0.025, 0.14)], 0.03, (0, 0, 0), WL), form([(-0.03, 0.08), (0.13, 0.03), (0.15, 0.17), (-0.03, 0.15)], 0.03, (0, 0.01, 0), STA)], (0, 0.09, 1.86), (0, 0.5, 0))
neu(o, "MoebelZaehl")
o = [dreh([(0.33, 0.6), (0.35, 0.63), (0.33, 0.66)], WL, 11), dreh([(0.2, 0), (0.1, 0.06), (0.07, 0.3), (0.16, 0.6)], WD, 8, deckel=False)]
o += [dreh([(0.05, 0), (0.06, 0.02), (0.05, 0.13)], ROT, 8, (0.12, 0.1, 0.66)), rohr([(0.17, 0.1, 0.7), (0.21, 0.1, 0.72), (0.17, 0.1, 0.77)], 0.01, ROT, 4), dreh([(0.09, 0), (0.12, 0.05)], CREME, 9, (-0.1, 0.05, 0.66)), dreh([(0.055, 0.0), (0.07, 0.05), (0.03, 0.1)], WL, 7, (-0.1, 0.05, 0.69), sx=1.3)]
neu(o, "MoebelTisch")
o = [form(kreis(0.78, 0.6, 18), 0.018, (0, 0, 0.012), RI, 'XY'), form(kreis(0.62, 0.46, 18), 0.018, (0, 0, 0.018), ST, 'XY'), form(kreis(0.5, 0.36, 18), 0.018, (0, 0, 0.023), CREME, 'XY'), form([(-0.04, -0.27), (0.04, -0.27), (0.04, -0.17), (0.24, -0.17), (0.11, 0.0), (0.18, 0.0), (0.0, 0.27), (-0.18, 0.0), (-0.11, 0.0), (-0.24, -0.17), (-0.04, -0.17)], 0.018, (0, 0, 0.028), GRUEN, 'XY')]  # Baumscheibe mit Tanne
neu(o, "MoebelTeppich")
# ---------------------------------------------------------------- Bilder-Wand (5,2 x 1,2 m am Platz): Bretterwand mit Schindeldach, zwei Reihen zu je vier Bildern
o = []
for k in range(10): o.append(box((0.455, 0.09, 3.2), (-2.07 + k * 0.46, -0.3, 1.85), (WM, WL, WM)[k % 3], 0.02))
for x in (-2.35, 2.35): o += [rohr([(x, -0.3, 0), (x, -0.3, 3.7)], [0.15, 0.12], RI, 8), dreh([(0.26, 0), (0.23, 0.2), (0.15, 0.28)], GIPSD, 8, (x, -0.3, 0))]
for z in (0.36, 1.68, 3.02): o.append(box((4.7, 0.1, 0.11), (0, -0.23, z), WD, 0.02))
dachr = [mat("SchindelRot", (0.8, 0.33, 0.24)), mat("SchindelDunkel", (0.6, 0.23, 0.18))]
for s in (-1, 1):  # Schindeln, die Enden schwingen hoch
    for r in range(2):
        for k in range(9):
            x = -2.3 + 0.575 * k; h = 0.2 * (abs(x) / 2.3) ** 2
            o.append(box((0.56, 0.42, 0.08), (x, -0.05 + s * (0.36 - r * 0.24), 3.68 + r * 0.2 + h), dachr[(k * 5 + r * 3) % 4 == 0], 0.03, rot=(-s * 0.65, 0, 0)))
for k in range(6): x = -2.15 + 0.86 * k; o.append(box((0.88, 0.22, 0.13), (x, -0.05, 4.02 + 0.2 * (abs(x) / 2.3) ** 2), WD, 0.04))
o += [form(schildform(2.5, 0.46), 0.08, (0, -0.12, 3.32), WD), form(schildform(2.4, 0.36), 0.11, (0, -0.12, 3.32), WL)] + [form(herz(0.17), 0.14, (t * 1.65, -0.14, 3.34), ROT) for t in (-1, 1)]
neu(o, "LeuteWand")
# Kleine Hütte für einen Freund (3,3 x 3,2 m, Tür vorn). FreundTuer ist weiß: Farbe kommt aus dem Spiel.
o = []
for k in range(8):  # runde Stämme als Wände, vorn mit Türöffnung
    z = 0.32 + 0.27 * k; q = (RI, RID)[k % 2]
    for t in (-1, 1): o.append(rohr([(t * 1.3, -1.25 - 0.18, z), (t * 1.3, 1.25 + 0.18, z)], 0.15, q, 6))
    o.append(rohr([(-1.48, -1.2, z + 0.1), (1.48, -1.2, z + 0.1)], 0.15, q, 6))
    if k < 6:
        for t in (-1, 1): o.append(rohr([(t * 1.48, 1.2, z + 0.1), (t * 0.5, 1.2, z + 0.1)], 0.15, q, 6))
    else: o.append(rohr([(-1.48, 1.2, z + 0.1), (1.48, 1.2, z + 0.1)], 0.15, q, 6))
o += [box((2.7, 2.5, 0.2), (0, 0, 0.12), GIPSD, 0.05), box((1.1, 0.3, 0.16), (0, 1.42, 0.08), WL, 0.03), box((2.3, 2.2, 2.0), (0, 0, 1.25), WD)]
for t in (-1, 1): o += [form([(-1.2, 2.4), (1.2, 2.4), (0, 3.5)], 0.16, (0, t * 1.2, 0), WL), box((0.12, 0.2, 1.85), (t * 0.52, 1.3, 1.1), WL, 0.02)]
o += [box((1.2, 0.2, 0.14), (0, 1.32, 2.02), WL, 0.02), form(kreis(0.24, n=10), 0.2, (0, 1.22, 2.78), WL), form(kreis(0.17, n=10), 0.24, (0, 1.22, 2.78), mat("WindowGlow", (1.0, 0.85, 0.5), emit=(0.6, 0.4, 0.1)))]
dg = [mat("SchindelGruen", (0.36, 0.6, 0.32)), mat("SchindelGruenDunkel", (0.27, 0.46, 0.27))]
for t in (-1, 1):
    for r in range(4):
        for k in range(5):
            y = -1.4 + 0.7 * k; f = 0.1 * (abs(y) / 1.4) ** 2
            o.append(box((0.56, 0.68, 0.1), (t * (1.62 - r * 0.43), y, 2.22 + r * 0.4 + f), dg[(k * 3 + r) % 4 == 0], 0.03, rot=(0, t * 0.75, 0)))
    o.append(box((2.3, 3.4, 0.08), (t * 0.84, 0, 2.85), dg[1], rot=(0, t * 0.75, 0)))  # Platte unter den Schindeln: kein Himmel durch die Ritzen
o += [box((0.28, 0.72, 0.16), (0, -1.4 + 0.7 * k, 3.72 + 0.1 * (abs(k - 2) / 2) ** 2), WD, 0.04) for k in range(5)]
o += [box((0.46, 0.46, 1.5), (0.8, -0.6, 3.2), GIPSD, 0.06), box((0.58, 0.58, 0.16), (0.8, -0.6, 3.95), GIPS, 0.04)]
o += [rohr([(0.98, 1.3, 1.95), (0.98, 1.6, 2.0), (0.98, 1.62, 1.9)], 0.03, EIS, 5), dreh([(0.13, 1.8), (0.04, 1.92)], EIS, 6, (0.98, 1.62, 0)), dreh([(0.1, 1.5), (0.11, 1.54)], EIS, 6, (0.98, 1.62, 0))]
o += [form(schildform(0.95, 0.3), 0.07, (0, 1.42, 2.3), WL, 'XZ', WD)]
neu(o, "FreundHuette")
neu([box((0.92, 0.08, 1.75), (0.46, 0, 0.875), WEISS, 0.02)] + [box((0.8, 0.1, 0.1), (0.46, 0, z), WD, 0.01) for z in (0.35, 1.4)] + [ico(0.05, (0.82, 0.07, 0.85), GOLD)], "FreundTuer")
neu([dreh([(0.08, 1.54), (0.11, 1.67), (0.09, 1.8)], GLOW, 6, (0.98, 1.62, 0))], "FreundLicht")
o = [rohr([(0, 0, 0), (0.03, 0, 1.1)], 0.05, WD, 5), form(schildform(1.25, 0.56), 0.07, (0, 0.06, 1.05), WL, 'XZ', WD)]
o += [rohr([(x, y, 0), (x, y, 0.42)], [0.06, 0.05], RI, 5) for x in (-1.4, 1.4) for y in (-2.9, -0.3)] + [rohr([(-1.4, y, 0.34), (0, y, 0.24), (1.4, y, 0.34)], 0.018, SEIL, 4) for y in (-2.9,)] + [rohr([(x, -2.9, 0.34), (x, -1.6, 0.24), (x, -0.3, 0.34)], 0.018, SEIL, 4) for x in (-1.4, 1.4)]
neu(o, "FreundPlatz")
# Rahmen eines Bildes 0,96 x 1,16 (Mitte im Ursprung), Hintergrund weiß: Farbe kommt aus dem Spiel
o = [rohr([(-0.46, 0.04, -0.6), (-0.46, 0.04, 0.5)], 0.055, RI, 6), rohr([(0.46, 0.04, -0.6), (0.46, 0.04, 0.5)], 0.055, RI, 6), rohr([(-0.54, 0.04, 0.46), (0.54, 0.04, 0.46)], 0.055, RID, 6), rohr([(-0.54, 0.04, -0.3), (0.54, 0.04, -0.3)], 0.05, RID, 6)]
o += [form(schildform(0.84, 0.25), 0.07, (0, 0.04, -0.47), WL, 'XZ', WD), box((0.92, 0.03, 0.78), (0, 0.01, 0.08), ST), form(kreis(0.33, n=14), 0.03, (0, 0.03, 0.1), STR), form(kreis(0.29, n=14), 0.04, (0, 0.03, 0.1), ST)]
neu(o, "LeuteRahmen")
neu([rohr([(0, 0, 0), (0, 0.02, 0.0), (0, 0.02, -0.02)], 0.02, WD, 4), form([(-0.07, 0), (0.07, 0), (0.07, -0.2), (0, -0.14), (-0.07, -0.2)], 0.02, (0, 0.03, 0), GRUEN)], "LeuteWimpel")

# ---------------------------------------------------------------- Aussichtsturm: Masten der besuchten Zonen (Fahne weiß, Farbe aus dem Spiel)
o = [rohr([(0, 0, -30), (0, 0, 0), (0.1, 0, 14)], [0.7, 0.55, 0.4], RI, 6), ico(0.9, (0.1, 0, 14.5), GOLD), rohr([(0, 0, 12.8), (7.4, 0, 12.8)], 0.22, WD, 5)]
neu(o, "ZonenMast")
neu([form([(0, 0), (7.0, 0), (7.0, -4.6), (3.5, -6.0), (0, -4.6)], 0.3, (0, 0, 0), WEISS)], "ZonenFahne")

# ---------------------------------------------------------------- Baustelle: Sägeplatz, Säge, Brettlast
o = []
for x in (-0.6, 0.6): o += [rohr([(x, -0.42, 0), (x, 0.3, 0.98)], 0.055, WD, 5), rohr([(x, 0.42, 0), (x, -0.3, 0.98)], 0.055, WD, 5)]
o += [rohr([(-0.6, 0, 0.32), (0.6, 0, 0.32)], 0.045, WM, 5)] + [rohr([(-1.25, 0, 0.8), (0.42, 0, 0.8)], 0.16, RI, 8), form(kreis(0.135, n=8), 0.02, (0.42, 0, 0.8), ST, 'YZ'), form(kreis(0.135, n=8), 0.02, (-1.25, 0, 0.8), ST, 'YZ')]
o += [dreh([(0.5, 0), (0.28, 0.06), (0.05, 0.13)], WL, 9, (0.75, 0.1, 0), sy=0.7)] + [box((0.9, 0.16, 0.06), (1.35, -0.25 + 0.05 * k, 0.04 + 0.065 * k), (WL, WM)[k % 2], rot=(0, 0, 0.12 * k)) for k in range(4)]
neu(o, "Saegeplatz")
neu([box((0.84, 0.02, 0.15), (0, 0, 0.09), STA), form([(0.42, 0.0), (0.6, 0.02), (0.62, 0.2), (0.42, 0.16)], 0.05, (0, 0, 0), ROT)] + [form([(x - 0.03, 0.02), (x + 0.03, 0.02), (x, -0.04)], 0.02, (0, 0, 0), STA) for x in [-0.39 + 0.06 * k for k in range(14)]], "Saege")
neu([box((0.2, 1.9, 0.06), (0.12 * (k % 2) - 0.06, 0.05 * k, 0.03 + 0.065 * k), (WL, WM, WL)[k], 0.01) for k in range(3)], "Brettlast")

for o in out: print("%-18s %5d Dreiecke" % (o.name, dreiecke(o)))
export(os.path.join(D, "..", "models", "funde.glb"), out)
if os.environ.get("VORSCHAU"):
    x = 0; alle = [zeigen[n] for n in zeigen if n.startswith("Fund_")]
    for i, o in enumerate(alle): o.location = ((i % 6) * -1.1 + 2.75, 0, 1.05 if i >= 6 else 0) if o.name != "Fund_schuh" else (-4.0, 0, 0)
    bpy.context.view_layer.update(); vorschau("Funde", alle, ((0.15, 1.7, 0.35),), 1100)
    for o in alle: o.location = (0, 0, 0)
    reih = ["FundSockel", "FundSockelGross", "MoebelAndenken", "MoebelZaehl", "MoebelTisch", "MoebelTeppich", "Andenken0", "Andenken1", "Andenken2", "Andenken3", "Andenken4", "Saegeplatz", "Saege", "Brettlast", "LeuteRahmen"]
    for i, n in enumerate(reih): zeigen[n].location = ((i % 6) * -2.1 + 5, 0, (2 - i // 6) * 2.4)
    bpy.context.view_layer.update(); vorschau("Rest", [zeigen[n] for n in reih], ((0.3, 1.7, 0.5),), 1100)
    for n in reih: zeigen[n].location = (0, 0, 0)
    zeigen["FreundTuer"].location = (-0.46, 1.25, 0.2); zeigen["LeuteWand"].location = (4.6, 0, 0); zeigen["FreundPlatz"].location = (-3.6, 0, 0)
    bpy.context.view_layer.update(); vorschau("Wand", [zeigen[n] for n in ("LeuteWand", "FreundHuette", "FreundTuer", "FreundLicht", "FreundPlatz")], ((0.5, 1.7, 0.5),), 1000)
print("OK")
