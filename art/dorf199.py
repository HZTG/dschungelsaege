# Update 199: Entdecker-Wand im Camp, Kullers Turm (Zone 11: Gürteltier Kuller rollt sich zusammen und saust hinunter), drei begehbare Häuser und vier Bewohner im Dschungel-Dorf,
# Kleinkram für Radio Wald. Dazu kugelweg.gd: der Weg der Kugel, genau wie die Rinnen hier gebaut sind.
# Blender: z oben, Vorderseite +Y (Godot -Z).  -> models/dorf199.glb   VORSCHAU=/ordner rendert Probebilder
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from spass_kit import *
from figur_kit import *
import figur_kit as fk
from spass_kit import dreh, form, rohr, blatt, loft
from figur_kit import hut
import random
D = os.path.dirname(os.path.abspath(__file__)); M = os.path.join(D, "..", "models")
reset()
rn = random.Random(199)
teile = {}
WL = mat("WoodLight", (0.86, 0.64, 0.38)); WM = mat("WoodMid", (0.66, 0.43, 0.24)); WD = mat("WoodDark", (0.4, 0.25, 0.14)); LOG = mat("LogBark", (0.46, 0.33, 0.2))
STR = mat("Thatch", (0.86, 0.7, 0.36)); STR2 = mat("Stroh2", (0.72, 0.56, 0.27)); SEIL = mat("Rope", (0.8, 0.68, 0.44)); MOOS = mat("Moos", (0.36, 0.58, 0.24)); LEAF = mat("Leaf", (0.24, 0.62, 0.3)); LEAF2 = mat("Blatt2", (0.42, 0.74, 0.28))
ROT = mat("StoffRot", (0.86, 0.27, 0.2)); GELB = mat("StoffGelb", (0.98, 0.78, 0.26)); TUERK = mat("StoffTuerkis", (0.18, 0.68, 0.66)); LILA = mat("StoffLila", (0.6, 0.38, 0.72)); CREME = mat("StoffCreme", (0.97, 0.91, 0.76)); BLAU = mat("StoffBlau", (0.25, 0.45, 0.78)); ORA = mat("StoffOrange", (0.95, 0.52, 0.18))
STEIN = mat("Stein", (0.62, 0.6, 0.56)); STEIN2 = mat("SteinDunkel", (0.46, 0.45, 0.44)); EISEN = mat("EisenDunkel", (0.28, 0.28, 0.32), 0.4, 0.5); GOLD = mat("Gold", (1.0, 0.76, 0.24), 0.5, 0.35); KUPF = mat("Kupfer", (0.85, 0.5, 0.28), 0.5, 0.4)
GLAS = mat("Glas", (0.75, 0.9, 0.98)); BLK = mat("SchwarzMatt", (0.1, 0.09, 0.1)); FELLT = mat("Trommelfell", (0.96, 0.88, 0.7)); LAMP = mat("Lampenglas", (1.0, 0.85, 0.45)); PAPIER = mat("Papier", (0.95, 0.88, 0.7)); TON = mat("SteinTon", (0.8, 0.43, 0.27)); HELL = mat("AstHolz", (0.93, 0.79, 0.55))


def neu(objs, name, origin=(0, 0, 0)):
    teile[name] = join([o for o in objs if o], name, origin); return teile[name]


def balken(a, b, r, m, n=7, r2=None):
    return rohr([a, b], [r, r if r2 is None else r2], m, n)


def P(w, r, h=0.0):
    """wie spaet_ding.P: 0 Grad = vorn, dann nach +X"""
    return Vector((sin(math.radians(w)) * r, cos(math.radians(w)) * r, h))


def lampe(p):
    x, y, z = p
    return [dreh([(0.1, 0), (0.14, 0.1), (0.1, 0.24)], LAMP, 8, (x, y, z)), dreh([(0.17, 0.24), (0.05, 0.36)], EISEN, 8, (x, y, z)), balken((x, y, z + 0.34), (x, y, z + 0.62), 0.015, EISEN, 4)]


# ================================================================ Entdecker-Wand: drei Felder, geschwungenes Dach mit Moos
w = []
for x in (-2.75, 2.75):
    w += [rohr([(x * 1.03, 0, 0), (x, 0.02, 1.6), (x * 0.985, 0, 3.25)], [0.17, 0.13, 0.14], LOG, 8), dreh([(0.3, 0), (0.28, 0.16), (0.16, 0.24)], STEIN, 9, (x * 1.03, 0, 0)), rohr([(x, 0, 0.62 + 0.03 * k) for k in range(3)], 0.165, SEIL, 8)]
w += [box((5.4, 0.1, 2.3), (0, -0.04, 1.85), WM, 0.02)]
for k in range(5): w.append(box((5.36, 0.03, 0.02), (0, -0.095, 0.95 + k * 0.45), WD))
w += [box((5.5, 0.16, 0.13), (0, 0, z), WD, 0.03) for z in (0.7, 3.02)] + [box((0.1, 0.14, 2.25), (x, 0.01, 1.86), WD, 0.02) for x in (-0.92, 0.92)]
rin = []  # Dach
for i, x in enumerate([-3.15, -1.6, 0, 1.6, 3.15]):
    h = 3.42 + 0.16 * (abs(x) / 3.15) ** 2
    rin.append([Vector((x, 0.62, h - 0.2)), Vector((x, 0.0, h + 0.26)), Vector((x, -0.5, h - 0.14)), Vector((x, -0.5, h - 0.22)), Vector((x, 0.0, h + 0.14)), Vector((x, 0.62, h - 0.3))])
w.append(loft(rin, WD))
for r in range(3):
    for k in range(13):
        x = -3.05 + k * 0.51 + (0.25 if r % 2 else 0); t = r / 3
        if x > 3.2: continue
        h = 3.44 + 0.16 * (abs(x) / 3.15) ** 2
        w.append(box((0.47, 0.32, 0.05), (x, 0.52 - 0.42 * t * 1.1, h - 0.13 + 0.31 * t), (MOOS if (k * 5 + r * 3) % 7 == 0 else WM if (k + r) % 2 else WL), 0.012, rot=(-0.62, 0, rn.uniform(-0.03, 0.03))))
w += lampe((-2.45, 0.42, 2.72)) + lampe((2.45, 0.42, 2.72))
w += [box((5.0, 0.34, 0.06), (0, 0.2, 0.62), WL, 0.015)] + [box((0.08, 0.28, 0.2), (x, 0.16, 0.5), WD, 0.01) for x in (-2.1, 0, 2.1)]
# Kleinkram auf dem Brett: Fernglas, Buch, Kompass
w += [cyl(0.05, 0.2, (x, 0.22, 0.71), EISEN, 8, rot=(pi / 2, 0, 0.2), r2=0.07) for x in (1.55, 1.68)] + [box((0.26, 0.2, 0.06), (-1.5, 0.22, 0.68), ROT, 0.01, rot=(0, 0, 0.3)), box((0.24, 0.18, 0.05), (-1.48, 0.22, 0.735), TUERK, 0.01, rot=(0, 0, -0.1))] + [dreh([(0.09, 0), (0.09, 0.04)], GOLD, 10, (0.6, 0.24, 0.65)), dreh([(0.07, 0.041), (0.0, 0.045)], CREME, 10, (0.6, 0.24, 0.65))]
neu(w, "WandGestell")
lu = [rohr([(cos(a) * 0.2, 0, sin(a) * 0.2) for a in [k * tau / 14 for k in range(15)]], 0.028, GOLD, 6, False), rohr([(0.15, 0, -0.15), (0.34, 0, -0.34)], [0.035, 0.05], WD, 7)]
lu += [balken((0.13 * cos(a), 0, 0.13 * sin(a)), (0.13 * cos(a) + 0.03, 0, 0.13 * sin(a) + 0.03), 0.012, GLAS, 4) for a in (1.9, 2.4)]
neu(lu, "Lupe")

# ================================================================ Kullers Turm: der alte Riesenstumpf im Lianen-Dickicht
# Teilstücke: [Punkte]. S0 vom Korb oben bis Weiche 1, A0 Klangstufen innen, A1 große Schleife außen, B0 zur Glocke, B1 zum Blütenkelch, je Ziel
HOCH_ = 12.4
def spir(w0, w1, r0, r1, z0, z1, n):
    return [P(w0 + (w1 - w0) * i / n, r0 + (r1 - r0) * i / n, z0 + (z1 - z0) * i / n) for i in range(n + 1)]
def glatt(p):
    """Ecken der Rinne abrunden (einmal Chaikin)"""
    o = [p[0]]
    for a, b in zip(p, p[1:]): o += [a.lerp(b, 0.25), a.lerp(b, 0.75)]
    return o + [p[-1]]
S0 = spir(12, 600, 3.0, 3.35, 12.0, 7.6, 60)
A0 = []   # Stufen: flach, dann ein Hopser, fünf Klangplatten
for k in range(5):
    A0 += spir(600 + k * 48, 640 + k * 48, 3.35, 3.35, 7.6 - k * 0.7, 7.52 - k * 0.7, 4)
    A0.append(P(644 + k * 48, 3.35, 7.6 - k * 0.7 + 0.12))
A0 += [P(840, 3.35, 4.1)]
A1 = glatt([P(600, 3.35, 7.6), P(622, 4.0, 7.2), P(650, 5.4, 6.2), P(685, 6.4, 5.0), P(720, 6.5, 4.5), P(752, 6.1, 4.9), P(782, 5.0, 5.1), P(812, 3.9, 4.6), P(840, 3.35, 4.1)])
B0 = spir(840, 1000, 3.35, 4.2, 4.1, 2.35, 20) + [P(1012, 4.4, 1.9)]     # -> Glocke bei 292 Grad
B1 = spir(840, 1100, 3.35, 3.9, 4.1, 1.75, 30) + [P(1116, 4.1, 1.3)]     # -> Kelch bei 36 Grad
WEGE = {"S0": S0, "A0": A0, "A1": A1, "B0": B0, "B1": B1}


def rinne(pf, m, r=0.37, dick=0.05, n=6):
    """halbes Rohr, oben offen, die Kugel (r 0.34) rollt mittig: Weg = Mitte der Kugel"""
    ringe = []
    for i, p in enumerate(pf):
        d = (pf[min(i + 1, len(pf) - 1)] - pf[max(i - 1, 0)]); d.z *= 0.3; d.normalize()
        q = d.cross(Vector((0, 0, 1))).normalized(); o = q.cross(d).normalized()
        auss = [p - Vector((0, 0, -0.03)) + q * cos(a) * (r + dick) + o * sin(a) * (r + dick) for a in [pi + pi * k / n for k in range(n + 1)]]
        inn = [p - Vector((0, 0, -0.03)) + q * cos(a) * r + o * sin(a) * r for a in [tau - pi * k / n for k in range(n + 1)]]
        ringe.append(auss + inn)
    return loft(ringe, m)


def stuetzen(pf, alle, r=2.2):
    o = []
    for i in range(alle // 2, len(pf), alle):
        p = pf[i]; a = Vector((p.x, p.y, 0)).normalized()
        o.append(rohr([a * r * 0.8 + Vector((0, 0, p.z - 0.75)), p + Vector((0, 0, -0.42))], [0.11, 0.07], WD, 6))
        o.append(rohr([p + a * 0.42 + Vector((0, 0, 0.05)), p + Vector((0, 0, -0.45)), p - a * 0.42 + Vector((0, 0, 0.05))], 0.045, SEIL, 5))
    return o


ST = [(2.75, 0), (2.35, 0.5), (2.05, 1.6), (1.95, 4), (1.85, 7), (1.75, 9.5), (1.9, 11.2), (2.05, 12.0)]
def stamm(p):  # Rillen und Wurzeln
    a = atan2(p.y, p.x); r = hypot(p.x, p.y)
    k = 1 + 0.07 * sin(a * 7) + 0.04 * sin(a * 11 + p.z) + max(0, 1 - p.z / 1.4) * 0.28 * max(0, sin(a * 5 + 0.6))
    return Vector((p.x * k + 0.18 * sin(p.z * 0.35), p.y * k, p.z))
t = verbiege([dreh(ST, LOG, 36, deckel=False, boden=False)], stamm)
t += [dreh([(1.86, 11.95), (1.6, 11.8), (0.4, 11.75), (0, 11.75)], HELL, 20, deckel=False, boden=False), dreh([(1.2, 11.77), (0.95, 11.775)], WM, 20, deckel=False, boden=False), dreh([(0.6, 11.782), (0.4, 11.785)], WM, 20, deckel=False, boden=False)]
for k in range(7):  # Wurzelfüße
    a = k * tau / 7 + 0.3
    t.append(rohr([(cos(a) * 2.0, sin(a) * 2.0, 1.1), (cos(a) * 2.8, sin(a) * 2.8, 0.4), (cos(a + 0.12) * 3.7, sin(a + 0.12) * 3.7, -0.1)], [0.42, 0.34, 0.12], LOG, 7))
for k in range(6):  # Lianen schlängeln sich herum
    a0 = k * tau / 6
    t.append(rohr([P(math.degrees(a0) + i * 24 * (1 if k % 2 else -1), 2.08 - 0.0 * i + (0.35 if i == 0 else 0) + 0.08 * sin(i * 1.7), i * 1.02) for i in range(12)], [0.1 - 0.004 * i for i in range(12)], MOOS if k % 2 else LEAF, 6))
neu(t, "KbStamm")
b = rinne(S0, WL), rinne(A1, KUPF, dick=0.045)
neu([b[0]] + stuetzen(S0, 7), "KbBahnOben")
aus = [b[1]] + [rohr([Vector((p.x, p.y, 0)), p + Vector((0, 0, -0.42))], [0.16, 0.1], LOG, 7) for p in (P(650, 5.4, 6.2), P(686, 6.4, 5.0), P(722, 6.5, 4.5), P(755, 6.1, 4.85), P(785, 4.9, 5.05))]
for q, h in ((P(686, 6.4), 5.0), (P(722, 6.5), 4.5)):
    aus.append(rohr([q + Vector((0, 0, h * 0.55)), P(704, 6.45, h * 0.55)], 0.05, SEIL, 5))
neu(aus, "KbBahnAussen")
o = []
for k in range(5):
    o.append(rinne(spir(600 + k * 48, 640 + k * 48, 3.35, 3.35, 7.6 - k * 0.7, 7.52 - k * 0.7, 4), WM))
    o += stuetzen(spir(600 + k * 48, 640 + k * 48, 3.35, 3.35, 7.6 - k * 0.7, 7.52 - k * 0.7, 4), 5)
neu(o, "KbStufen")
neu([rinne(B0, WM)] + stuetzen(B0, 6), "KbBahnGlocke")
neu([rinne(B1, WL)] + stuetzen(B1, 6), "KbBahnKelch")
FARB = [ROT, ORA, GELB, LEAF2, TUERK]
for k in range(5):  # Klangplatte, Ursprung Mitte
    neu([box((0.5, 0.62, 0.06), (0, 0, 0), FARB[k], 0.02), box((0.54, 0.08, 0.1), (0, 0.18, -0.06), WD), box((0.54, 0.08, 0.1), (0, -0.18, -0.06), WD)], "KbPlatte%d" % k)
PAN = mat("Panzer", (0.86, 0.6, 0.36)); PAN2 = mat("PanzerDunkel", (0.66, 0.42, 0.24)); BAUCH = mat("Fellbauch", (0.98, 0.84, 0.66)); ROSA = mat("Nase", (0.95, 0.5, 0.5))
def bande(r, n=9, k=12):  # Kugel aus Panzer-Ringen, Rollachse X
    pr = []
    for i in range(n + 1):
        a = -pi / 2 + pi * i / n
        pr.append((max(0.02, cos(a) * r * (1.0 if i % 2 else 0.95)), sin(a) * r))
    o = dreh(pr, lambda rr, b: PAN if rr % 2 else PAN2, k); o.data.transform(Matrix.Rotation(pi / 2, 4, 'Y')); return o
neu([bande(0.33), kugel((0.0, 0.25, 0.2), 0.09, BAUCH, 1.6, 1, 1), kugel((0, 0.33, 0.1), 0.05, ROSA)] + [keil((0.09, 0.05, 0.12), (s * 0.13, 0.17, 0.27), PAN2, (0.5, 0.5)) for s in (-1, 1)], "KullerBall")
kb = [dreh([(0.2, 0.12), (0.3, 0.25), (0.33, 0.45), (0.27, 0.65), (0.15, 0.76)], BAUCH, 12, sy=0.85)]
for i in range(5):  # Rückenpanzer in Bändern
    z = 0.2 + i * 0.12; rr = (0.31, 0.36, 0.37, 0.34, 0.27)[i]
    kb.append(loft_z([(z, rr, 0.02, rr * 1.02, -0.02), (z + 0.15, rr * 0.97, 0.02, rr * 0.98, -0.02)], PAN if i % 2 else PAN2, 12))
kb += [rohr([(0, -0.3, 0.25), (0.05, -0.5, 0.12), (0.16, -0.62, 0.1)], [0.11, 0.07, 0.02], PAN2, 7)]
kb += [huelle([Vector((s * 0.13 + a * 0.09, y, z)) for a in (-1, 1) for y, z in ((-0.1, 0.0), (0.2, 0.0), (0.16, 0.08), (-0.08, 0.16))], PAN2) for s in (-1, 1)]
neu(kb, "KullerRumpf")
kk = knolle((0, 0.04, 0.16), 0.22, 0.22, 0.19, BAUCH, 12, 6)
sch = rohr([(0, 0.18, 0.1), (0, 0.36, 0.05), (0, 0.44, 0.05)], [0.12, 0.075, 0.06], BAUCH, 9)
ks = [kk, sch, kugel((0, 0.46, 0.06), 0.055, ROSA)] + augen(kk, 0, 0.105, 0.2, 0.1, 0.12) + [loft_z([(0.2, 0.235, 0.16, 0.24, 0.0), (0.33, 0.17, 0.14, 0.19, 0.0), (0.38, 0.05, 0.04, 0.06, 0.0)], PAN, 12)]
ks += [huelle([Vector((s * 0.15, 0, 0.27)), Vector((s * 0.25, 0.02, 0.3)), Vector((s * 0.27, 0, 0.46)), Vector((s * 0.2, 0.03, 0.44)), Vector((s * 0.2, -0.04, 0.33))], PAN2) for s in (-1, 1)] + [fleck(0.035, (s * 0.17, 0.215, 0.1), (s * 0.6, 1, 0), pm("LipsWange")) for s in (-1, 1)]
neu(ks, "KullerKopf")
for s, n_ in ((-1, "KullerArmL"), (1, "KullerArmR")):
    neu([rohr([(0, 0, 0), (s * 0.03, 0.03, -0.14), (0, 0.06, -0.24)], [0.07, 0.065, 0.075], BAUCH, 7)], n_)
neu([loft_z([(0.17, 0.27, 0.27, 0.27, 0.0), (0.3, 0.255, 0.25, 0.26, 0.0), (0.4, 0.15, 0.15, 0.15, 0.0), (0.42, 0.02, 0.02, 0.02, 0.0)], GOLD, 12), loft_z([(0.15, 0.31, 0.33, 0.3, 0.0), (0.19, 0.3, 0.32, 0.29, 0.0)], GOLD, 12), form(stern(0.09), 0.05, (0, 0.27, 0.29), CREME)], "KullerHelm")
# Korb-Aufzug vorn, Seil hängt am Ausleger
neu([dreh([(0.32, 0), (0.46, 0.12), (0.52, 0.42), (0.5, 0.45)], STR2, 10, deckel=False), rohr([(cos(a) * 0.52, sin(a) * 0.52, 0.44) for a in [k * tau / 10 for k in range(11)]], 0.045, WD, 5, False)] + [balken((cos(a) * 0.5, sin(a) * 0.5, 0.45), (0, 0, 1.7), 0.02, SEIL, 4) for a in (0.5, 2.6, 4.7)], "KbKorb")
neu([rohr([P(0, 1.6, 12.3), P(0, 3.0, 14.0), P(0, 5.15, 14.4)], [0.24, 0.18, 0.11], LOG, 7), dreh([(0.22, -0.05), (0.16, 0), (0.22, 0.05)], WD, 10, (0, 0, 0))] , "KbAusleger")
teile["KbAusleger"].data.transform(Matrix.Identity(4))
# Pult vorn: Schale für die Kugel, zwei Hebel mit Bildern, Tafel mit vier Feldern
p = [box((2.7, 0.5, 0.12), (0, 0, 0.95), WM, 0.03), box((2.5, 0.12, 0.7), (0, 0.0, 0.55), WD, 0.02)] + [rohr([(x, 0, 0), (x * 0.97, 0, 0.95)], [0.12, 0.09], LOG, 7) for x in (-1.15, 1.15)]
p += [dreh([(0.24, 0), (0.3, 0.1), (0.26, 0.12), (0.18, 0.05), (0, 0.04)], WL, 12, (0, 0, 1.0), deckel=False)]
p += [box((0.44, 0.44, 0.08), (x, 0, 1.03), WD, 0.02) for x in (-0.85, 0.85)]
neu(p, "KbPult")
neu([rohr([(0, 0, 0), (0, 0, 0.5)], [0.045, 0.035], EISEN, 7), kugel((0, 0, 0.56), 0.1, ROT)], "KbHebel")
ta = [box((2.3, 0.1, 0.72), (0, 0, 2.15), WM, 0.03)] + [rohr([(x, 0, 1.0), (x, 0, 2.6)], 0.07, LOG, 6) for x in (-1.12, 1.12)] + [dreh([(0.24, 0), (0.24, 0.05)], WD, 14, (0, 0, 0))]
neu(ta[:-1], "KbTafel")
neu([form(kreis(0.24, n=14), 0.05, (0, 0, 0), HELL, rand=WD)], "KbFeld")
neu([form(kreis(0.24, n=14), 0.06, (0, 0, 0), GOLD, rand=WD), form(stern(0.17), 0.03, (0, 0.045, 0), CREME)], "KbFeldGold")
gl = [rohr([(-0.95, 0, 0), (-0.85, 0, 2.8)], [0.15, 0.12], LOG, 7), rohr([(0.95, 0, 0), (0.85, 0, 2.8)], [0.15, 0.12], LOG, 7), rohr([(-1.15, 0, 2.75), (0, 0, 2.95), (1.15, 0, 2.75)], 0.13, WD, 7)]
neu(gl, "KbGlockenBock")
neu([dreh([(0.62, -1.15), (0.55, -1.05), (0.42, -0.7), (0.36, -0.3), (0.2, -0.08), (0, 0)], KUPF, 14, boden=False), dreh([(0.6, -1.12), (0.64, -1.1), (0.6, -1.04)], GOLD, 14, deckel=False, boden=False), balken((0, 0, -0.2), (0, 0, -1.1), 0.03, EISEN, 5), kugel((0, 0, -1.15), 0.12, EISEN)], "KbGlocke")
ke = [rohr([(0, 0, 0), (0.1, 0, 0.5), (0, 0, 1.0)], [0.2, 0.13, 0.16], LEAF, 8)] + [blatt((0, 0, 0.15), (cos(a), sin(a), 0.5), 1.3, 0.6, LEAF2) for a in (0.4, 2.3, 4.0, 5.4)]
neu(ke, "KbKelchStiel")
neu([dreh([(0.16, 0), (0.42, 0.14), (0.52, 0.34), (0.46, 0.36), (0.1, 0.12)], LILA, 12, deckel=False)] + [kugel((cos(a) * 0.1, sin(a) * 0.1, 0.2), 0.06, GELB) for a in (0, 2.1, 4.2)], "KbKelch")
neu([blatt((0, 0.1, 0), (0, 1, 0.55), 1.15, 0.8, ROT, 0.5)], "KbBluetenblatt")
neu([dreh([(0.5, 0), (0.5, 0.06)], WD, 14, (0, 0, -0.03)), balken((0.42, 0, 0.06), (0.36, 0, 0.12), 0.05, GOLD, 5)], "KbKlappe")
fa = [rohr([(0, 0, 0), (0.05, 0, 3.2)], [0.09, 0.05], LOG, 6)]
neu(fa + [form([(0.1, 3.1), (1.7, 2.75), (1.25, 2.45), (1.65, 2.05), (0.1, 2.0)], 0.05, (0, 0, 0), ORA), form(kreis(0.24, n=12), 0.09, (0.6, 0, 2.55), CREME)], "KbFahne")
kr = []
for k in range(9):
    a = k * tau / 9
    kr.append(blatt((cos(a) * 1.5, sin(a) * 1.5, 11.95), (cos(a), sin(a), 0.75), 3.3 + 0.5 * (k % 3), 1.3, LEAF if k % 2 else LEAF2, 0.9, 5))
neu(kr, "KbKrone")

# ================================================================ Dschungel-Dorf
def strohdach(rx, ry, z0, z1, n=12, reihen=5, phase=0.0, eck=2.0):
    o = []; h = (z1 - z0) / reihen
    for i in range(reihen):
        a, b_ = 1 - i / reihen, 1 - (i + 1) / reihen
        o.append(dreh([(a + 0.05, z0 + h * i - 0.06), (a + 0.045, z0 + h * i + 0.04), (max(0.07, b_ + 0.01), z0 + h * (i + 1))], STR2 if i % 2 else STR, n, sx=rx, sy=ry, phase=phase, eck=eck, boden=i == 0))
    for k in range(30):
        a = k * tau / 30; f = 1.0 if eck == 2.0 else (abs(cos(a)) ** eck + abs(sin(a)) ** eck) ** (-1.0 / eck)
        o.append(box((0.3, 0.05, rn.uniform(0.24, 0.44)), (cos(a) * rx * f * 1.03, sin(a) * ry * f * 1.03, z0 - 0.12), STR2 if k % 2 else STR, rot=(0, 0, a + pi / 2)))
    return o + [dreh([(0.2, 0), (0.3, 0.25), (0.12, 0.6)], STR2, 8, (0, 0, z1 - 0.12)), dreh([(0.27, 0), (0.27, 0.09)], SEIL, 8, (0, 0, z1 + 0.05))]


BODEN = 0.7
def treppe(b, y0, m=WL):
    o = [box((b, 0.36, 0.12), (0, y0 + 0.2 + k * 0.36, BODEN - 0.12 - k * 0.2), m, 0.02) for k in range(3)]
    return o + [balken((s * b * 0.46, y0, BODEN - 0.2), (s * b * 0.46, y0 + 1.15, 0.0), 0.07, WD, 6) for s in (-1, 1)]


# ---- Suppenhaus: rund, Schornstein, Blumen am Fenster
R = 3.1
h = [dreh([(R + 0.25, BODEN - 0.18), (R + 0.25, BODEN)], WM, 12, phase=pi / 12)]
for k in range(8): a = k * tau / 8 + pi / 8; h.append(rohr([(cos(a) * 2.9, sin(a) * 2.9, -0.3), (cos(a) * 2.8, sin(a) * 2.8, BODEN - 0.1)], 0.16, LOG, 7))
for k in range(36):
    g = k * 10.0
    d = min(g, 360 - g)
    if d < 17: continue
    p_ = P(g, R); breit = 0.54
    zu = (WM, WL, WM)[k % 3]
    if 80 <= d <= 100:  # Fenster links und rechts
        h += [box((breit, 0.12, 0.95), (p_.x, p_.y, BODEN + 0.47), zu, 0.015, rot=(0, 0, -math.radians(g))), box((breit, 0.12, 0.62), (p_.x, p_.y, BODEN + 2.3), zu, 0.015, rot=(0, 0, -math.radians(g)))]
    else:
        h.append(box((breit, 0.12, 2.62), (p_.x, p_.y, BODEN + 1.3), zu, 0.015, rot=(0, 0, -math.radians(g))))
for z in (BODEN + 0.3, BODEN + 2.45):
    h.append(rohr([P(20 + 320 * k / 20, R + 0.07, z) for k in range(21)], 0.05, SEIL, 5))
h += [balken(P(s * 15.5, R, BODEN), P(s * 15.5, R, BODEN + 2.6), 0.11, WD, 7) for s in (-1, 1)] + [balken(P(-17, R + 0.05, BODEN + 2.35), P(17, R + 0.05, BODEN + 2.35), 0.1, WD, 7)]
for s in (-1, 1):  # Fensterbank mit Blumen
    h += [box((0.34, 1.5, 0.08), (s * (R + 0.15), 0, BODEN + 0.96), WD, 0.02), box((0.22, 1.2, 0.2), (s * (R + 0.2), 0, BODEN + 1.08), TON, 0.03)]
    h += [kugel((s * (R + 0.2), -0.45 + 0.225 * k, BODEN + 1.28), 0.1, (ROT, GELB, CREME)[k % 3], 1, 1, 0.8) for k in range(5)]
h += strohdach(3.95, 3.95, BODEN + 2.62, BODEN + 5.0, 14)
h += [rohr([(1.5, -1.7, BODEN + 3.2), (1.55, -1.75, BODEN + 5.1)], [0.32, 0.26], STEIN, 8), dreh([(0.42, 0), (0.42, 0.12), (0.2, 0.34)], STEIN2, 8, (1.55, -1.75, BODEN + 5.1))]
h += treppe(1.5, R - 0.05) + lampe((1.25, R + 0.3, BODEN + 1.75))
h += [form([(-0.7, -0.24), (0.7, -0.24), (0.8, 0.0), (0.7, 0.24), (-0.7, 0.24), (-0.8, 0.0)], 0.07, (0, R + 0.62, BODEN + 2.82), WL, rand=WD)] + [balken((s * 0.5, R + 0.62, BODEN + 3.05), (s * 0.5, R + 0.5, BODEN + 3.4), 0.02, SEIL, 4) for s in (-1, 1)]
neu(h, "HausSuppe")
i_ = [dreh([(0.85, 0), (0.95, 0.16), (0.7, 0.24)], STEIN2, 10, (0, -0.9, BODEN)), dreh([(0.35, 0), (0.6, 0.18), (0.66, 0.5), (0.56, 0.72), (0.62, 0.78), (0.55, 0.78), (0.5, 0.6)], EISEN, 14, (0, -0.9, BODEN + 0.28), deckel=False)]
i_ += [balken((cos(a) * 1.0, -0.9 + sin(a) * 1.0, BODEN), (0, -0.9, BODEN + 2.45), 0.06, WD, 6) for a in (0.5, 2.6, 4.7)] + [kugel((0.3 * cos(a), -0.9 + 0.3 * sin(a), BODEN + 0.24), 0.13, ORA if k % 2 else ROT, 1, 1, 0.8) for k, a in enumerate((0, 1.3, 2.5, 3.8, 5.0))]
i_ += [box((0.42, 2.7, 0.07), (-2.42, -0.1, BODEN + z), WL, 0.02) for z in (0.85, )] + [box((0.36, 0.09, 0.85), (-2.42, y, BODEN + 0.42), WD, 0.01) for y in (-1.3, 1.1)]  # Regal links: vier Körbe stehen darauf
i_ += [dreh([(0.62, 0.62), (0.66, 0.7)], WL, 12, (2.0, 0.5, BODEN)), rohr([(2.0, 0.5, BODEN), (2.0, 0.5, BODEN + 0.65)], [0.22, 0.14], WD, 7)]
i_ += [dreh([(0.07, 0), (0.14, 0.05), (0.16, 0.12)], c, 10, (2.0 + x, 0.5 + y, BODEN + 0.7)) for x, y, c in ((-0.25, 0.15, ROT), (0.2, 0.2, TUERK), (0.05, -0.25, GELB))] + [dreh([(0.26, 0), (0.24, 0.36), (0.28, 0.4)], LOG, 9, (1.2, 1.35, BODEN)), dreh([(0.26, 0), (0.24, 0.36), (0.28, 0.4)], LOG, 9, (2.35, -0.6, BODEN))]
for k in range(7): i_ += [balken((-1.5 + k * 0.5, 0.55, BODEN + 2.45), (-1.5 + k * 0.5, 0.55, BODEN + 2.2), 0.012, SEIL, 3), (kugel((-1.5 + k * 0.5, 0.55, BODEN + 2.05), 0.1, CREME, 0.8, 0.8, 1.2) if k % 3 == 0 else blatt((-1.5 + k * 0.5, 0.55, BODEN + 2.22), (0.2, 0.1, -1), 0.4, 0.2, LEAF if k % 2 else LEAF2) if k % 3 == 1 else keil((0.1, 0.1, 0.32), (-1.5 + k * 0.5, 0.55, BODEN + 2.05), ROT))]
i_ += [balken((-1.8, 0.55, BODEN + 2.46), (1.8, 0.55, BODEN + 2.46), 0.04, WD, 6), box((2.5, 0.08, 1.1), (0, -2.72, BODEN + 1.75), WD, 0.02), box((2.36, 0.1, 0.98), (0, -2.70, BODEN + 1.75), PAPIER, 0.0)]
i_ += [dreh([(1.35, 0.005), (1.4, 0.02), (0, 0.022)], ORA, 16, (0.4, 0.9, BODEN)), dreh([(1.0, 0.023), (0, 0.026)], CREME, 16, (0.4, 0.9, BODEN)), dreh([(0.6, 0.027), (0, 0.03)], TUERK, 16, (0.4, 0.9, BODEN))]
neu(i_, "InnenSuppe")
neu([dreh([(0.54, 0), (0, 0.03)], mat("SuppeHell", (0.95, 0.85, 0.6)), 14, boden=False)], "Suppe")
neu([rohr([(0, 0, 0), (0.05, 0, 0.9), (0.02, 0, 1.25)], [0.035, 0.03, 0.045], WL, 6), dreh([(0.05, 0), (0.12, 0.05), (0.13, 0.1)], WL, 9, (0, 0, -0.06))], "Loeffel")
neu([dreh([(0.18, 0), (0.25, 0.08), (0.27, 0.24), (0.29, 0.26), (0.22, 0.2)], STR2, 10, deckel=False)], "Korb")

# ---- Trommelhaus: offen, geschwungenes Dach, Wimpel
h = [box((6.6, 5.6, 0.18), (0, 0, BODEN - 0.09), WM, 0.02)] + [box((6.5, 0.02, 0.012), (0, y, BODEN + 0.002), WD) for y in (-2.1, -1.4, -0.7, 0, 0.7, 1.4, 2.1)]
for x in (-3.0, 3.0):
    for y in (-2.5, 2.5):
        h += [rohr([(x, y, -0.3), (x, y, BODEN), (x * 0.99, y, BODEN + 2.75)], [0.2, 0.17, 0.13], LOG, 8), rohr([(x, y, BODEN + 1.0 + 0.06 * k) for k in range(5)], 0.17, (ROT, GELB, TUERK, CREME, ROT)[int(x > 0) + 2 * int(y > 0)], 8)]
for k in range(13):  # hüfthohe Wand aus runden Stäben, hinten hoch
    h.append(balken((-2.85 + k * 0.475, -2.5, BODEN), (-2.85 + k * 0.475, -2.5, BODEN + 2.6), 0.13, WL if k % 2 else WM, 6))
for s in (-1, 1):
    h += [balken((s * 3.0, -2.3 + k * 0.46, BODEN), (s * 3.0, -2.3 + k * 0.46, BODEN + 0.85), 0.11, WM if k % 2 else WL, 6) for k in range(11)] + [balken((s * 3.0, -2.5, BODEN + 0.9), (s * 3.0, 2.5, BODEN + 0.9), 0.09, WD, 6)]
    h += [balken((s * 1.1 + s * k * 0.47, 2.5, BODEN), (s * 1.1 + s * k * 0.47, 2.5, BODEN + 0.85), 0.11, WL if k % 2 else WM, 6) for k in range(4)] + [balken((s * 1.0, 2.5, BODEN + 0.9), (s * 3.0, 2.5, BODEN + 0.9), 0.09, WD, 6)]
h += strohdach(3.75, 3.2, BODEN + 2.7, BODEN + 4.7, 16, 5, pi / 16, 5.0)
h += wimpel((-3.2, 3.0, BODEN + 2.5), (3.2, 3.0, BODEN + 2.5), [ROT, GELB, TUERK, LILA], 12, 0.35, 0.3, SEIL)
h += treppe(1.9, 2.75) + lampe((-1.4, 2.7, BODEN + 1.75)) + lampe((1.4, 2.7, BODEN + 1.75))
neu(h, "HausTrommel")
i_ = [dreh([(2.0, 0.004), (0, 0.012)], ROT, 20, (0, 0.3, BODEN)), dreh([(1.6, 0.014), (0, 0.016)], GELB, 20, (0, 0.3, BODEN)), dreh([(1.2, 0.018), (0, 0.02)], ROT, 20, (0, 0.3, BODEN))]
i_ += [dreh([(0.3, 0), (0.26, 0.3), (0.31, 0.36)], LOG, 9, (x, -1.7, BODEN)) for x in (-2.2, 2.2)] + [form(kreis(0.5, n=16), 0.08, (x, -2.32, BODEN + 1.75), FELLT, rand=ROT) for x in (-1.9, 1.9)] + [form(stern(0.3, 8, 0.5), 0.05, (x, -2.25, BODEN + 1.75), TUERK) for x in (-1.9, 1.9)]
neu(i_, "InnenTrommel")
for k, (r_, hh, c) in enumerate(((0.26, 0.5, ROT), (0.34, 0.65, GELB), (0.44, 0.8, TUERK), (0.58, 0.95, LILA))):
    o = [dreh([(r_ * 0.7, 0), (r_ * 0.78, hh * 0.3), (r_, hh * 0.85), (r_, hh)], WM, 12), dreh([(r_ * 1.04, hh * 0.78), (r_ * 1.05, hh * 0.92), (r_ * 1.02, hh)], c, 12, deckel=False, boden=False), dreh([(r_ * 0.98, hh + 0.005), (0, hh + 0.02)], FELLT, 12, boden=False)]
    o += [balken((cos(a) * r_ * 1.03, sin(a) * r_ * 1.03, hh * 0.8), (cos(a + 0.3) * r_ * 0.82, sin(a + 0.3) * r_ * 0.82, hh * 0.3), 0.014, SEIL, 4) for a in [j * tau / 8 for j in range(8)]]
    neu(o, "DorfTrommel%d" % k)

# ---- Maskenhaus: ein altes Boot liegt als Dach auf bunten Brettern
h = [box((5.6, 5.8, 0.18), (0, 0, BODEN - 0.09), WM, 0.02)] + [rohr([(x, y, -0.3), (x, y, BODEN)], 0.17, LOG, 7) for x in (-2.5, 2.5) for y in (-2.5, 0, 2.5)]
BUNT = [CREME, TUERK, CREME, ORA, CREME, GELB]
for k in range(11):
    y = -2.5 + k * 0.5
    for s in (-1, 1):
        c = mat("WoodBunt%d" % (k % 3), ((0.86, 0.64, 0.38), (0.3, 0.66, 0.62), (0.9, 0.55, 0.3))[k % 3])
        if k in (4, 5, 6): h += [box((0.12, 0.49, 1.0), (s * 2.6, y, BODEN + 0.5), c, 0.015), box((0.12, 0.49, 0.45), (s * 2.6, y, BODEN + 2.2), c, 0.015)]
        else: h.append(box((0.12, 0.49, 2.42), (s * 2.6, y, BODEN + 1.21), c, 0.015))
for k in range(11):
    x = -2.45 + k * 0.49; c = mat("WoodBunt%d" % (k % 3), (1, 1, 1))
    h.append(box((0.48, 0.12, 2.9), (x, -2.75, BODEN + 1.45), c, 0.015))
    if abs(x) > 0.75: h.append(box((0.48, 0.12, 2.9), (x, 2.75, BODEN + 1.45), c, 0.015))
h += [balken((s * 0.78, 2.78, BODEN), (s * 0.78, 2.78, BODEN + 2.75), 0.11, WD, 7) for s in (-1, 1)] + [balken((-0.95, 2.8, BODEN + 2.4), (0.95, 2.8, BODEN + 2.4), 0.1, WD, 7)]
ringe = []
for i in range(11):  # Rumpf kopfüber
    t_ = -1 + i * 0.2; bb = (1 - abs(t_) ** 2.6) * 3.05 + 0.12; hh = 1.75 * (1 - abs(t_) ** 3) + 0.35; y = t_ * 4.3; hoch = 0.65 * abs(t_) ** 3
    ringe.append([Vector((cos(a) * bb, y, BODEN + 2.4 + hoch + sin(a) * hh)) for a in [pi * k / 10 for k in range(11)]])
h.append(loft(ringe, lambda r, b_: (BLAU, CREME, ROT, WM, WL, WL, WM, ROT, CREME, BLAU, WD)[b_]))
h += [rohr([(0, -4.35, BODEN + 3.2), (0, -3.6, BODEN + 4.1), (0, 0, BODEN + 4.6), (0, 3.6, BODEN + 4.1), (0, 4.4, BODEN + 3.2)], 0.12, WD, 6)]
h += treppe(1.5, 2.9) + lampe((-1.3, 3.2, BODEN + 1.6))
h += [form(kreis(0.36, 0.46, 14), 0.1, (0, 4.05, BODEN + 2.95), GELB, rand=ORA), form(kreis(0.07, n=8), 0.05, (-0.13, 4.11, BODEN + 3.05), BLK), form(kreis(0.07, n=8), 0.05, (0.13, 4.11, BODEN + 3.05), BLK), form([(-0.16, 0.05), (0.16, 0.05), (0.08, -0.08), (-0.08, -0.08)], 0.05, (0, 4.11, BODEN + 2.8), ROT)]
neu(h, "HausMasken")
i_ = [box((4.7, 0.1, 1.5), (0, -2.62, BODEN + 1.65), WD, 0.02)] + [balken((-2.2 + k * 0.88, -2.55, BODEN + 1.85), (-2.2 + k * 0.88, -2.36, BODEN + 1.92), 0.025, GOLD, 5) for k in range(6)]
i_ += [box((1.7, 0.75, 0.1), (-1.6, 0.3, BODEN + 0.8), WL, 0.02)] + [box((0.1, 0.6, 0.78), (-1.6 + s * 0.7, 0.3, BODEN + 0.39), WD, 0.01) for s in (-1, 1)] + [dreh([(0.06, 0), (0.08, 0.14)], c, 8, (-2.2 + 0.22 * k, 0.5, BODEN + 0.85)) for k, c in enumerate((ROT, GELB, TUERK, LILA))]
i_ += [rohr([(2.3, 0.5, BODEN), (2.3, 0.5, BODEN + 0.9)], [0.2, 0.06], WD, 7), form(kreis(0.42, 0.6, 16), 0.07, (0, 0, 0), GLAS, plane='YZ', rand=GOLD)]
i_[-1].data.transform(Matrix.Translation((2.3, 0.5, BODEN + 1.5)))
i_ += [dreh([(1.2, 0.004), (0, 0.012)], LILA, 18, (0.4, 0.9, BODEN)), dreh([(0.85, 0.014), (0, 0.018)], CREME, 18, (0.4, 0.9, BODEN)), dreh([(0.45, 0.02), (0, 0.022)], LILA, 18, (0.4, 0.9, BODEN)), dreh([(0.25, 0), (0.22, 0.42), (0.27, 0.46)], LOG, 9, (-1.4, 1.15, BODEN))]
neu(i_, "InnenMasken")


def maske(name, grund, rand, extra, form_=None):
    """Ursprung = Mitte vom Gesicht, 0.62 breit, schaut nach +Y"""
    pts = form_ or kreis(0.3, 0.37, 16)
    o = [form(pts, 0.1, (0, 0, 0), grund, rand=rand)] + extra
    neu(o, "Maske" + name)
def aug(x, z, r=0.07, c=CREME): return [form(kreis(r, n=10), 0.05, (x, 0.05, z), c), form(kreis(r * 0.5, n=8), 0.07, (x, 0.05, z), BLK)]
maske("Tukan", BLK, TUERK, aug(-0.13, 0.12) + aug(0.13, 0.12) + [loft_pfad([((0, 0.03, -0.02), 0.13, 0.12), ((0, 0.25, 0.0), 0.11, 0.1), ((0, 0.42, -0.07), 0.05, 0.05)], ORA, 8), keil((0.2, 0.05, 0.25), (0, -0.02, 0.45), ROT, (0.4, 1))])
maske("Frosch", LEAF2, LEAF, [kugel((s * 0.17, 0.02, 0.33), 0.12, LEAF2) for s in (-1, 1)] + [form(kreis(r, n=10), 0.05, (s * 0.17, y, 0.34), c) for s in (-1, 1) for r, y, c in ((0.08, 0.12, CREME), (0.042, 0.14, BLK))] + [rohr([(-0.2, 0.07, -0.08), (0, 0.08, -0.17), (0.2, 0.07, -0.08)], 0.025, ROT, 5)] + [form(kreis(0.05, n=8), 0.04, (s * 0.21, 0.05, -0.02), LIPS) for s in (-1, 1) for LIPS in (ORA,)])
maske("Sonne", GELB, ORA, aug(-0.11, 0.07) + aug(0.11, 0.07) + [rohr([(-0.13, 0.07, -0.1), (0, 0.08, -0.17), (0.13, 0.07, -0.1)], 0.022, ROT, 5)], stern(0.46, 11, 0.66))
maske("Melone", mat("StoffMelone", (0.95, 0.36, 0.38)), LEAF, aug(-0.12, 0.09) + aug(0.12, 0.09) + [rohr([(-0.13, 0.07, -0.1), (0, 0.08, -0.17), (0.13, 0.07, -0.1)], 0.022, BLK, 5)] + [form([(0, 0.05), (0.022, 0), (0, -0.03), (-0.022, 0)], 0.04, (x, 0.05, z), BLK) for x, z in ((0, 0.24), (-0.2, -0.05), (0.2, -0.05), (-0.09, -0.25), (0.09, -0.25))] + [blatt((0, 0, 0.35), (0.5, 0.1, 1), 0.3, 0.16, LEAF2)])
maske("Fisch", BLAU, TUERK, aug(-0.14, 0.1, 0.08) + aug(0.14, 0.1, 0.08) + [kugel((0, 0.1, -0.12), 0.08, ROT, 1.3, 0.8, 0.9), form([(-0.08, 0), (0.08, 0), (0.16, 0.26), (0, 0.16), (-0.16, 0.26)], 0.06, (0, 0, 0.32), ORA)] + [form([(0, -0.1), (s * 0.2, 0.05), (s * 0.24, -0.2)], 0.05, (s * 0.26, 0, 0), ORA) for s in (-1, 1)])
maske("Blume", GELB, ORA, aug(-0.09, 0.05, 0.055) + aug(0.09, 0.05, 0.055) + [rohr([(-0.08, 0.07, -0.08), (0, 0.08, -0.12), (0.08, 0.07, -0.08)], 0.02, ROT, 5)] + [form(kreis(0.13, n=10), 0.06, (cos(a) * 0.32, -0.03, sin(a) * 0.32), LILA if k % 2 else CREME) for k, a in enumerate([j * tau / 8 for j in range(8)])], kreis(0.24, n=14))

# ---- Dorfplatz: Feuerschale, Sitzstämme, Fackel, Wäscheleine, Bananenstapel
f_ = [dreh([(1.0, 0), (1.15, 0.2), (0.95, 0.3), (0.85, 0.12), (0, 0.1)], STEIN, 12)] + [rohr([(cos(a) * 0.6, sin(a) * 0.6, 0.18), (-cos(a) * 0.12, -sin(a) * 0.12, 0.55)], 0.1, LOG, 7) for a in (0.3, 1.6, 2.9, 4.2, 5.5)]
neu(f_, "DorfFeuer")
neu([rohr([(-1.0, 0, 0.26), (1.0, 0, 0.26)], 0.26, LOG, 9), dreh([(0.24, 0), (0, 0.01)], HELL, 9)], "DorfBank")
neu([rohr([(0, 0, 0), (0.04, 0, 1.0), (0, 0, 1.9)], [0.08, 0.06, 0.07], WD, 7), dreh([(0.1, 0), (0.2, 0.2), (0.17, 0.24)], EISEN, 9, (0, 0, 1.86), deckel=False), kugel((0, 0, 2.12), 0.13, LAMP, 1, 1, 1.3)], "DorfFackel")
neu([dreh([(0.32, 0), (0.42, 0.14), (0.36, 0.5), (0.4, 0.56)], TON, 12), dreh([(0.37, 0.28), (0.42, 0.33), (0.375, 0.38)], GELB, 12, deckel=False, boden=False)], "DorfKrug")
wa = [rohr([(x, 0, -0.1), (x, 0, 2.1)], 0.07, LOG, 6) for x in (-1.6, 1.6)] + [rohr([(-1.6, 0, 2.05), (0, 0, 1.85), (1.6, 0, 2.05)], 0.018, SEIL, 4)]
neu(wa, "DorfLeine")
neu([box((0.6, 0.03, 0.75), (-0.75, 0, -0.42), ROT, 0.01), box((0.5, 0.03, 0.6), (0.05, 0, -0.42), TUERK, 0.01), box((0.55, 0.03, 0.7), (0.8, 0, -0.4), GELB, 0.01)], "DorfWaesche")

# ================================================================ Vier Bewohner, zerlegt wie in hausgast.py
TEIL = {"Torso": "Rumpf", "Head": "Kopf", "ArmL": "ArmL", "ArmR": "ArmR", "LegL": "BeinL", "LegR": "BeinR"}
HAUTB = mat("HautBraun", (0.62, 0.42, 0.28)); HAUTD = mat("HautDunkel", (0.48, 0.31, 0.2)); HAUTM = mat("HautMittel", (0.78, 0.55, 0.37)); HOSE = mat("HoseSand", (0.8, 0.66, 0.42)); SAND = mat("StiefelBast", (0.6, 0.42, 0.24))
SW = pm("HairSchwarz")


def person(name, g, haut, hemd, hose, extra, form_, rock=None, aermel="kurz", **k):
    f = Figur(g, **form_)
    beine(f, hose, schuh=SAND, kurz=haut if rock else None); rumpf(f, hemd, hose, rock=rock); arme(f, hemd, haut, aermel); kopf(f, haut, **k); extra(f)
    for o in f.fertig({a: name + b for a, b in TEIL.items()}).values(): teile[o.name] = o


def palma(f):
    f.add("Torso", schale(f, CREME, 0.5, 1.1, 0.025, bogen=VORN, n=6))
    f.add("Head", loft_z([(H + 0.1, 0.262, 0.25, 0.262, 0), (H + 0.24, 0.25, 0.24, 0.25, 0), (H + 0.34, 0.13, 0.13, 0.13, 0)], GELB, 12), kugel((0.1, 0.05, H + 0.4), 0.11, ROT), kugel((-0.07, 0.02, H + 0.39), 0.1, LEAF2), kugel((0.02, -0.08, H + 0.42), 0.09, ORA))
def beni(f):
    f.add("Torso", rohr([(-0.2, 0.21, 1.2), (0, 0.27, 1.02), (0.2, 0.21, 1.2)], 0.035, GELB, 5)); f.add("Head", *hut(0.36, 0.2, 0.16, STR, band=ROT, oben=0.85))
def mika(f):
    f.add("Torso", schale(f, BLAU, 0.5, 1.12, 0.025, bogen=VORN, n=6)); f.add("Head", kugel((0.14, 0.0, H + 0.3), 0.1, SW), kugel((-0.14, 0.0, H + 0.3), 0.1, SW), rohr([(0.16, 0.12, H + 0.22), (0.26, 0.2, H + 0.42)], 0.02, GELB, 5), kugel((0.275, 0.21, H + 0.45), 0.035, ROT))
def pepe(f):
    f.add("Head", blatt((0, -0.05, H + 0.22), (0.2, -0.3, 1), 0.42, 0.24, LEAF2, 0.5), blatt((0, 0.0, H + 0.22), (-0.4, 0.3, 1), 0.36, 0.2, LEAF, 0.5))
person("Palma", 0.82, HAUTB, ORA, ORA, palma, dict(schulter=0.31, brust=0.34, taille=0.33, huefte=0.35, bauch=0.09, busen=0.06, arm=1.05), rock=ORA, haar=pm("HairGrau"), haarstil="muetze", blick="freundlich", mund="grinsen", frau=True, alt=True, wangen=True)
person("Beni", 0.94, HAUTM, TUERK, HOSE, beni, dict(schulter=0.36, brust=0.36, arm=1.1), haar=SW, haarstil="muetze", bart=SW, bartstil="kinn", blick="freundlich", mund="grinsen", wangen=True)
person("Mika", 0.8, pm("Skin"), LILA, HOSE, mika, dict(schulter=0.27, brust=0.28, taille=0.24, busen=0.03), aermel="gekrempelt", haar=SW, haarstil="kurz", blick="freundlich", mund="laecheln", frau=True, wangen=True)
person("Pepe", 0.58, HAUTB, GELB, BLAU, pepe, dict(schulter=0.3, brust=0.31, taille=0.29, arm=1.05), haar=SW, haarstil="strubbel", blick="freundlich", mund="grinsen", wangen=True, jung=0.6, augen=1.15)

# ================================================================ Radio Wald: was an den alten Orten bleibt
neu([dreh([(0.0, 0), (0.17, 0.06), (0.22, 0.2), (0.16, 0.36), (0.0, 0.44)], CREME, 12), fleck(0.045, (0.13, 0.12, 0.28), (0.6, 0.6, 0.35), LEAF2), fleck(0.05, (-0.1, 0.17, 0.2), (-0.4, 0.9, 0.1), LEAF2), fleck(0.04, (0.05, 0.2, 0.12), (0.2, 1, -0.2), LEAF2)], "TrudeEi")
neu([dreh([(0.5, 0), (0.62, 0.1), (0.66, 0.2), (0.5, 0.16), (0.2, 0.08), (0, 0.07)], STR2, 14)] + [balken((cos(a) * 0.55, sin(a) * 0.55, 0.12), (cos(a + 0.5) * 0.7, sin(a + 0.5) * 0.7, 0.2), 0.02, STR if k % 2 else WD, 4) for k, a in enumerate([j * tau / 12 for j in range(12)])], "GrossNest")
neu([dreh([(0.3, 0), (0.3, 0.12)], GOLD, 12, (0, 0, -0.06))] + [box((0.13, 0.13, 0.11), (cos(a) * 0.32, sin(a) * 0.32, 0), GOLD, 0.01, rot=(0, 0, a)) for a in [k * tau / 8 for k in range(8)]] + [dreh([(0.11, 0), (0.11, 0.15)], WD, 8, (0, 0, -0.075))], "ZahnRad")
kl = [box((0.62, 0.3, 0.7), (0, 0, 0.55), WL, 0.03), form([(-0.46, 0.0), (0.46, 0.0), (0, 0.42)], 0.44, (0, 0, 0.88), ROT, rand=WD), dreh([(0.2, 0), (0.2, 0.03)], CREME, 12, (0, 0, 0)), rohr([(0, 0, -0.1), (0, 0, 0.25)], 0.09, LOG, 7)]
kl[2].data.transform(Matrix.Translation((0, 0.17, 0.52)) @ Matrix.Rotation(-pi / 2, 4, 'X'))
kl += [balken((0, 0.21, 0.52), (0.09, 0.21, 0.62), 0.014, BLK, 4), balken((0, 0.21, 0.52), (-0.05, 0.21, 0.4), 0.014, BLK, 4)]
neu(kl, "KleineUhr")
neu([rohr([(0, 0, 0), (0, 0, 2.4)], [0.07, 0.05], LOG, 6), form([(0.06, 2.35), (1.0, 2.05), (0.06, 1.75)], 0.04, (0, 0, 0), ROT), form(kreis(0.1, n=10), 0.07, (0.32, 0, 2.05), CREME)], "RadioFahne")
tz = [box((1.7, 1.1, 0.12), (0, 0, 0.28), WM, 0.03), box((1.5, 0.9, 0.04), (0, 0, 0.35), ROT, 0.0)] + [rohr([(x, y, 0), (x, y, 0.25)], 0.08, LOG, 6) for x in (-0.7, 0.7) for y in (-0.4, 0.4)] + birnen([(-0.8 + 0.2 * k, 0.57, 0.3) for k in range(9)], LAMP, 0.045)
neu(tz, "TanzBoden")

export(os.path.join(M, "dorf199.glb"), list(teile.values()))
# ---- Weg der Kugel für Godot (x, z, -y)
with open(os.path.join(D, "..", "kugelweg.gd"), "w") as g:
    g.write("extends RefCounted\n## Automatisch aus art/dorf199.py: die Mitte der Kugel auf jedem Teilstück von Kullers Turm (spaet_kuller.gd). Nicht von Hand ändern.\n\n")
    for n_, pf in WEGE.items():
        g.write("const %s := [%s]\n" % (n_, ", ".join("Vector3(%.2f, %.2f, %.2f)" % (p.x, p.z, -p.y) for p in pf)))
if os.environ.get("VORSCHAU"):
    for nm, ns in {"Wand": ["WandGestell"], "Lupe": ["Lupe"], "Bahn": [k for k in teile if k.startswith("Kb") and k in ("KbStamm", "KbBahnOben", "KbBahnAussen", "KbStufen", "KbBahnGlocke", "KbBahnKelch", "KbKrone")], "Kuller": ["KullerRumpf"], "KullerK": ["KullerKopf", "KullerHelm"], "KullerB": ["KullerBall"], "HSuppe": ["HausSuppe"], "ISuppe": ["InnenSuppe"], "HTrommel": ["HausTrommel", "InnenTrommel"], "HMasken": ["HausMasken"], "IMasken": ["InnenMasken"]}.items():
        vorschau(nm, [teile[n] for n in ns])
    render_icon(os.path.join(D, "..", "icons", "sz_111.png"), [teile[n] for n in ("KbStamm", "KbBahnOben", "KbBahnAussen", "KbStufen", "KbBahnGlocke", "KbBahnKelch", "KbKrone")], 128, cam_dir=(0.8, 1.7, 0.5))
    for nm in ("Palma", "Beni", "Mika", "Pepe"): vorschau(nm, [o for k, o in teile.items() if k.startswith(nm)], ((0.5, 1.7, 0.4),))
    for nm in ("MaskeTukan", "MaskeFrosch", "MaskeSonne", "MaskeMelone", "MaskeFisch", "MaskeBlume", "KleineUhr", "GrossNest", "TrudeEi", "ZahnRad", "TanzBoden", "KbPult", "KbGlocke", "DorfTrommel2"): vorschau(nm, [teile[nm]], ((0.5, 1.7, 0.6),), 220)
print("OK", len(teile), {k: dreiecke(o) for k, o in teile.items()})
