# Update 149: Helfer-Hof: Helfer-Markt unter einer riesigen Zipfelmütze, Sonnensegel mit Riesen-Säge über dem Helfer-Werkplatz,
# Baumschule mit Riesen-Keimling und Gießkanne, Zunft-Tafel in Königsblau mit Wappen. Kleinkram (Sägebock, Embleme, Setzlinge)
# kommt weiter aus den alten glb-Dateien. Ursprung am Boden, Vorderseite = Blender +Y. -> models/helferhof.glb
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from werk_kit import *

D = os.path.dirname(os.path.abspath(__file__)); M = os.path.join(D, "..", "models")
VORSCHAU = sys.argv[1] if len(sys.argv) > 1 else ""
reset()
WL = mat("WoodLight", (0.9, 0.68, 0.42)); WM = mat("WoodMid", (0.72, 0.5, 0.3)); BARK = mat("BarkLog", (0.58, 0.38, 0.22)); STIRN = mat("StirnholzEnd", (0.96, 0.78, 0.48)); STEIN = mat("SteinHell", (0.66, 0.65, 0.64))
ROT = mat("LackRot", (0.92, 0.25, 0.17)); GELB = mat("LackGelb", (1.0, 0.8, 0.2)); BLAU = mat("LackBlau", (0.22, 0.45, 0.9)); GRUEN = mat("LackGruen", (0.4, 0.75, 0.3)); WEISS = mat("LackWeiss", (0.98, 0.97, 0.92)); STAHL = mat("StahlHell", (0.8, 0.84, 0.88), 0.4, 0.4); IRON = mat("IronDark", (0.32, 0.32, 0.36), 0.5, 0.5)
GOLD = mat("GoldGelb", (1.0, 0.78, 0.25), 0.3, 0.4); PAPER = mat("Papier", (0.97, 0.92, 0.77)); LICHT = mat("LampGlow", (1.0, 0.85, 0.5), emit=(1.0, 0.7, 0.3))
out = []


def N(o, name, origin=(0, 0, 0)):
    out.append(join(o, name, origin))


# ================================================================ Helfer-Markt: Tresen, vier Pfosten, das Dach ist eine Strickmütze mit Bommel
MU = mat("WolleGruen", (0.5, 0.85, 0.25)); MU2 = mat("WolleGruenTief", (0.36, 0.7, 0.2)); BUND = mat("WolleWeiss", (0.98, 0.95, 0.86)); BOM = mat("WolleRot", (0.95, 0.3, 0.22))
s = [schale([rund(1.75, 0, 18, 0.62, 2), rund(1.7, 0.1, 18, 0.62, 2)], STEIN)]
s += [schale([rund(1.42, 0.1, 16, 0.42, 3), rund(1.46, 1.05, 16, 0.42, 3)], WL), schale([rund(1.6, 1.02, 16, 0.46, 3), rund(1.6, 1.16, 16, 0.46, 3)], WM)]
for i in range(7):  # bunte Bretter vorn am Tresen
    s.append(box((0.34, 0.08, 0.74), (-1.05 + i * 0.35, 0.61, 0.56), (ROT, GELB, BLAU, WEISS)[i % 4], 0.03))
for x in (-1.45, 1.45):
    for y in (-0.75, 0.75):
        s += [cyl(0.1, 2.5, (x, y, 1.3), BARK, 7), cyl(0.15, 0.12, (x, y, 2.35), GELB, 7)]
s += [schale([rund(1.78, 2.42, 18, 0.66, 1), rund(1.92, 2.56, 18, 0.66, 1), rund(1.92, 2.82, 18, 0.66, 1), rund(1.76, 2.96, 18, 0.66, 1)], BUND)]
for i in range(18):  # Rippen im Bund
    a = i * tau / 18 + 0.17; q = rund(1.9, 2.69, 18, 0.66, 1, 0, 0, 0.17)[i]
    s.append(box((0.1, 0.12, 0.42), q, BUND, 0.03, rot=(0, 0, a)))
MZ = [(1.72, 2.92, 0.0, 0.66), (1.6, 3.3, 0.02, 0.68), (1.32, 3.7, 0.1, 0.74), (0.95, 4.05, 0.28, 0.85), (0.6, 4.3, 0.58, 1.0), (0.34, 4.42, 0.95, 1.0)]
for k, (a, b) in enumerate(zip(MZ, MZ[1:])):  # Mütze kippt zur Seite
    s.append(schale([rund(a[0], a[1], 18, a[3], 0, a[2]), rund(b[0], b[1], 18, b[3], 0, b[2])], MU2 if k % 2 else MU))
s.append(ico(0.42, (1.3, 0, 4.35), BOM, 2))
for i in range(9):  # Wimpel
    x = -1.3 + i * 0.325
    s.append(prism([(-0.14, 0), (0.14, 0), (0, -0.28)], 0.03, (x, 1.2, 2.4 - 0.0), (ROT, GELB, BLAU, GRUEN)[i % 4], plane="XZ"))
for i, f in enumerate((GELB, ROT, BLAU)):  # Helme für neue Helfer, dazu eine Glocke
    x = -1.05 + i * 0.52
    s += [cyl(0.24, 0.04, (x, 0.05, 1.18), f, 10), schale([rund(0.18, 1.18, 10, 1, 0, x, 0.05), rund(0.17, 1.28, 10, 1, 0, x, 0.05), rund(0.03, 1.4, 10, 1, 0, x, 0.05)], f)]
s += [cyl(0.17, 0.2, (0.95, 0.1, 1.28), GOLD, 10, r2=0.07), ico(0.06, (0.95, 0.1, 1.42), GOLD), cyl(0.2, 0.03, (0.95, 0.1, 1.18), WM, 10)]
s += [cyl(0.015, 0.35, (0, 0, 2.35), IRON, 4), ico(0.16, (0, 0, 2.12), LICHT)]
N(s, "HelferMarkt")

# ================================================================ Helfer-Werkplatz: gespanntes Segel hinten hoch, vorn tief; hinten hängt eine Riesen-Bügelsäge. Sägebock (0, 0) und Stapel (2.3, 0) bleiben frei
SG = mat("StoffOrange", (1.0, 0.58, 0.16)); SG2 = mat("StoffCreme", (1.0, 0.94, 0.78))
A = [(-1.05, -1.4, 3.3), (3.65, -1.4, 3.5)]
s = [cyl(0.1, 3.5, (-1.05, -1.4, 1.75), BARK, 7), cyl(0.1, 3.7, (3.65, -1.4, 1.85), BARK, 7), ico(0.15, (-1.05, -1.4, 3.55), GELB), ico(0.15, (3.65, -1.4, 3.75), GELB), cyl(0.07, 4.7, (1.3, -1.4, 2.9), WM, 7, (0, pi / 2, 0))]
n = 8
def segel(u, v):  # Punkt im Tuch: u quer, v von hinten nach vorn, hängt in der Mitte durch
    x = -1.05 + 4.7 * u; sch = 1 - 0.3 * v
    return (1.3 + (x - 1.3) * sch, -1.4 + 2.1 * v, 3.35 + 0.15 * u - 0.55 * v - 0.35 * sin(pi * u) * (1 - 0.3 * v) + 0.12 * v * v)
for i in range(n):
    for k in range(3):
        e = [segel(i / n, k / 3), segel((i + 1) / n, k / 3), segel((i + 1) / n, (k + 1) / 3), segel(i / n, (k + 1) / 3)]
        s.append(koerper(e + [(x, y, z + 0.05) for x, y, z in e], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], SG2 if i % 2 else SG))
for u in (0.0, 1.0):
    p = segel(u, 1.0); g = (p[0] + (0.25 if u else -0.25), p[1] + 0.55, 0.0)
    l = math.dist(p, g)
    v = Vector(p) - Vector(g); o_ = cyl(0.025, l, (0, 0, 0), WM, 5); o_.matrix_world = Matrix.Translation((Vector(p) + Vector(g)) / 2) @ v.to_track_quat("Z", "Y").to_matrix().to_4x4(); s.append(o_)
    s.append(cyl(0.05, 0.3, (g[0], g[1], 0.12), WM, 5))
# Riesen-Bügelsäge am Querbalken
bo = [(cos(a) * 1.15, sin(a) * 0.75) for a in [pi * i / 8 for i in range(9)]]
s += [prism([(x0, z0), (x1, z1), (x1 * 0.88, z1 * 0.82), (x0 * 0.88, z0 * 0.82)], 0.1, (1.3, -1.4, 1.85), ROT, plane="XZ") for (x0, z0), (x1, z1) in zip(bo, bo[1:])]
s.append(prism([(-1.12, 0.05), (1.12, 0.05)][::-1] + [q for i in range(12) for q in ((-1.12 + i * 0.187, -0.05), (-1.03 + i * 0.187, -0.17))] + [(1.12, -0.05)], 0.05, (1.3, -1.4, 1.85), STAHL, plane="XZ"))
s += [cyl(0.03, 0.5, (0.6, -1.4, 2.68), IRON, 5), cyl(0.03, 0.5, (2.0, -1.4, 2.68), IRON, 5)]
N(s, "WerkplatzSegel")

# ================================================================ Baumschule: Beet aus bunten Pfählen (6 Pflanzlöcher wie bisher), Riesen-Keimling im Topf, Riesen-Gießkanne statt Regentonne
ERD = mat("ErdeBeet", (0.5, 0.34, 0.22)); ERD2 = mat("ErdeLoch", (0.34, 0.22, 0.14)); BL = mat("BlattHell", (0.5, 0.85, 0.3)); BL2 = mat("BlattTief", (0.34, 0.7, 0.26)); TON = mat("TonTopf", (0.95, 0.5, 0.3)); TUE = mat("EmailTuerkis", (0.2, 0.75, 0.75)); TUE2 = mat("EmailTuerkisHell", (0.5, 0.9, 0.88))
s = [schale([rund(1.72, 0.02, 20, 0.47, 6), rund(1.68, 0.36, 20, 0.47, 6)], ERD)]
pf = [(-1.7 + i * 0.283, y) for i in range(13) for y in (-0.76, 0.76)] + [(x, -0.5 + i * 0.25) for i in range(5) for x in (-1.75, 1.75)]
for i, (x, y) in enumerate(pf):
    h = 0.46 + 0.05 * (i * 7 % 3)
    s += [cyl(0.135, h, (x, y, h / 2), WL if i % 3 else WM, 7), cyl(0.137, 0.09, (x, y, h - 0.03), (BL, GELB, TUE, ROT)[i % 4], 7, r2=0.1)]
for x in (-1.1, 0, 1.1):
    for y in (-0.36, 0.36):
        s.append(cyl(0.21, 0.04, (x, y, 0.37), ERD2, 9))
# Gießkanne (Kollision wie die alte Tonne bei (2.2, 0.3))
gx, gy = 2.2, 0.3
s += [schale([rund(0.36, 0.0, 12, 1, 0, gx, gy), rund(0.4, 0.1, 12, 1, 0, gx, gy), rund(0.33, 0.8, 12, 1, 0, gx, gy)], TUE), cyl(0.42, 0.08, (gx, gy, 0.12), TUE2, 12), cyl(0.36, 0.08, (gx, gy, 0.72), TUE2, 12), cyl(0.29, 0.03, (gx, gy, 0.8), mat("LackWasser", (0.35, 0.7, 0.95)), 10)]
s += [cyl(0.08, 0.85, (gx, gy + 0.62, 0.66), TUE, 8, (-0.75, 0, 0), r2=0.055), cyl(0.09, 0.14, (gx, gy + 0.95, 1.01), TUE2, 9, (-0.75, 0, 0), r2=0.17)]
hb = [(gy - 0.3 + cos(a) * 0.05 - 0.32 * sin(a), 0.5 + 0.42 * cos(a)) for a in [pi * i / 6 for i in range(7)]]
for (y0, z0), (y1, z1) in zip(hb, hb[1:]):
    s.append(box((0.08, 0.08, hypot(y1 - y0, z1 - z0) + 0.05), (gx, (y0 + y1) / 2, (z0 + z1) / 2), GELB, rot=(atan2(-(y1 - y0), z1 - z0), 0, 0)))
# Riesen-Keimling
kx, ky = -0.6, -1.25
s += [cyl(0.32, 0.55, (kx, ky, 0.28), TON, 10, r2=0.42), cyl(0.48, 0.14, (kx, ky, 0.58), TON, 10), cyl(0.38, 0.04, (kx, ky, 0.65), ERD2, 10)]
st = [(0, 0.6), (0.08, 1.1), (0.0, 1.6), (0.06, 2.05)]
for (x0, z0), (x1, z1) in zip(st, st[1:]):
    s.append(cyl(0.085, hypot(x1 - x0, z1 - z0) + 0.05, (kx + (x0 + x1) / 2, ky, (z0 + z1) / 2), BL2, 7, (0, atan2(x1 - x0, z1 - z0), 0)))
for q in (-1, 1):  # zwei dicke Keimblätter, geknickt
    r0 = (0, 0.0); pts = [(0, 0), (0.35, 0.42), (0.85, 0.6), (1.3, 0.42), (1.05, 0.12), (0.5, -0.06)]
    mi = [(0, 0.0), (0.45, 0.2), (0.9, 0.32), (1.3, 0.42)]
    def P(p, y, dz=0.0):
        return (kx + 0.06 + q * p[0], ky + y, 2.02 + p[1] + dz)
    for y, m in ((0.34, BL), (-0.34, BL2)):
        for (a, b), w0, w1 in (((mi[0], mi[1]), 0.02, 1.0), ((mi[1], mi[2]), 1.0, 0.95), ((mi[2], mi[3]), 0.95, 0.05)):
            e = [P(a, 0), P(b, 0), P(b, y * w1, 0.16 * w1), P(a, y * w0, 0.16 * w0)]
            s.append(koerper(e + [(x, y_, z + 0.05) for x, y_, z in e], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m))
s += [cyl(0.05, 1.5, (-2.15, -0.3, 0.75), BARK, 6), prism([(-0.5, 0), (-0.3, -0.24), (0.15, -0.28), (0.55, 0.0), (0.15, 0.28), (-0.3, 0.24)], 0.07, (-2.15, -0.24, 1.35), BL, plane="XZ"), box((0.85, 0.09, 0.05), (-2.1, -0.24, 1.35), BL2)]
N(s, "Baumschule")

# ================================================================ Zunft-Tafel: Maße der Schrift und Embleme wie bisher (zunft.gd), Rahmen in Königsblau und Gold
KB = mat("WoodKoenigsblau", (0.25, 0.42, 0.9)); KB2 = mat("RoofKoenigsblau", (0.22, 0.36, 0.85)); KB3 = mat("RoofKoenigsblauHell", (0.38, 0.54, 0.98)); SAMT = mat("StoffRot", (0.92, 0.2, 0.2))
z = []
for x in (-1.36, 1.36):
    z += [cyl(0.15, 2.9, (x, 0, 1.45), KB, 8), cyl(0.26, 0.3, (x, 0, 0.15), STEIN, 8, r2=0.2)] + [cyl(0.19, 0.1, (x, 0, h), GOLD, 8) for h in (0.6, 2.2, 2.7)]
z += [box((2.7, 0.12, 1.7), (0, 0, 1.75), KB, 0.02), box((2.6, 0.04, 1.5), (0, 0.07, 1.75), PAPER, 0.01), box((2.4, 0.08, 0.34), (0, 0.1, 2.38), KB, 0.02)]
for i in range(4):
    x = -0.95 + i * 0.633; f = (ROT, GRUEN, BLAU, GELB)[i]
    z += [prism([(-0.27, 0.27), (0.27, 0.27), (0.27, -0.08), (0, -0.32), (-0.27, -0.08)], 0.04, (x, 0.1, 1.95), GOLD, plane="XZ"), prism([(-0.21, 0.22), (0.21, 0.22), (0.21, -0.06), (0, -0.25), (-0.21, -0.06)], 0.05, (x, 0.12, 1.95), WEISS if f is not GELB else PAPER, plane="XZ"), box((0.4, 0.06, 0.07), (x, 0.12, 2.2), f)]
DA = [(-1.95, 2.75), (-1.45, 2.95), (-0.8, 3.2), (0, 3.36), (0.8, 3.2), (1.45, 2.95), (1.95, 2.75)]
z += bahnen(DA, -0.42, 0.42, [KB2, KB3], 3, 0.1, "y", 0.05) + [haut(DA, 0.42, 0.52, GOLD, 0.18, "y", -0.03)] + [ico(0.13, (q * 1.95, 0, 2.86), GOLD) for q in (-1, 1)]
z += [prism([(-0.5, 0.5), (0, 0.62), (0.5, 0.5), (0.5, -0.1), (0, -0.62), (-0.5, -0.1)], 0.14, (0, 0.3, 3.75), GOLD, plane="XZ"), prism([(-0.4, 0.4), (0, 0.5), (0.4, 0.4), (0.4, -0.07), (0, -0.48), (-0.4, -0.07)], 0.2, (0, 0.3, 3.75), SAMT, plane="XZ")]
z += axt(1.5, (0, 0.44, 3.72), WL, STAHL, WEISS, GOLD, 0.7) + axt(1.5, (0, 0.5, 3.72), WL, STAHL, WEISS, GOLD, -0.7)
for q in (-1, 1):  # Banner an den Seiten
    z += [box((0.5, 0.06, 0.08), (q * 1.7, 0.0, 2.62), GOLD, 0.02), prism([(-0.2, 0), (0.2, 0), (0.2, -1.3), (0, -1.08), (-0.2, -1.3)], 0.05, (q * 1.74, 0, 2.6), SAMT if q > 0 else KB3, plane="XZ"), prism([(-0.1, -0.35), (0, -0.2), (0.1, -0.35), (0, -0.52)], 0.08, (q * 1.74, 0, 2.6), GOLD, plane="XZ")]
z += [box((1.6, 0.6, 0.08), (0, 0.35, 0.85), WL, 0.03)] + [prism([(0.05, 0.83), (0.6, 0.83), (0.05, 0.5)], 0.08, (x, 0, 0), KB) for x in (-0.6, 0.6)]
N(z, "ZunftTafel")

for o in out:
    print(o.name, dreiecke(o), "Dreiecke", len(o.data.materials), "Stoffe")
if VORSCHAU:
    for o in out:
        render_icon(VORSCHAU + "/h_%s.png" % o.name.lower(), [o], 460, (0.7, 1.6, 0.6))
    render_icon(os.path.join(D, "..", "icons", "st_huette.png"), [out[0]], 128, (0.8, 1.6, 0.6))
export(os.path.join(M, "helferhof.glb"), out)
