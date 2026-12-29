# Update 217: Ronny der Waschbär als Figur zum Anziehen (Kopf, Ohren, Augen, Schwanz passen auf figur218.glb und damit auf alle Kleider),
# seine Taschen, sein Haus mit acht Stufen Diebesgut, Waschzuber und Leine, die Raub-Tafel, Kuchen, Mantel für zwei und Verkleidungen.
# Blender: z oben, Gesicht +Y (= Godot -Z). -> models/wasch217.glb
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from figur_kit import *
reset()
pi = math.pi
D0 = os.path.dirname(__file__)
FUR = mat("Fur", (0.68, 0.63, 0.61)); FURD = mat("FurDark", (0.3, 0.25, 0.25)); FURL = mat("FurLight", (0.98, 0.95, 0.9)); BACKE = mat("BackeRosa", (0.98, 0.62, 0.6))
NOSE = mat("PupilNase", (0.06, 0.05, 0.05)); LED = mat("TascheLeder", (0.5, 0.28, 0.12)); LEDD = mat("RiemenLeder", (0.3, 0.16, 0.07)); GOLD = mat("Gold", (1.0, 0.76, 0.25), 0.6, 0.4)
SACK = mat("SackCloth", (0.72, 0.58, 0.36)); ROT = mat("RotCloth", (0.85, 0.2, 0.18)); BLAU = mat("BlauCloth", (0.22, 0.42, 0.8)); GRUEN = mat("GruenCloth", (0.3, 0.6, 0.28))
GELB = mat("GelbCloth", (1.0, 0.8, 0.2)); ROSA = mat("RosaCloth", (0.98, 0.55, 0.7)); WEISS = mat("WeissCloth", (0.96, 0.94, 0.88)); LILA = mat("LilaCloth", (0.55, 0.32, 0.75))
WD = mat("WoodMid", (0.58, 0.37, 0.2)); WDD = mat("WoodDark", (0.36, 0.2, 0.11)); WDL = mat("WoodLight", (0.8, 0.62, 0.4)); BLECH = mat("MetalBlech", (0.56, 0.6, 0.64), 0.2, 0.6); ROST = mat("MetalRost", (0.66, 0.36, 0.18))
STEIN = mat("Stone", (0.55, 0.54, 0.52)); SCHWARZ = mat("Schwarz", (0.07, 0.07, 0.09)); PAPIER = mat("Papier", (0.95, 0.9, 0.76)); GLAS = mat("GlasFenster", (0.55, 0.8, 0.92)); WASSER = mat("Seifenwasser", (0.55, 0.8, 0.95))
SCHAUM = mat("Schaum", (0.97, 0.98, 1.0)); KEKS = mat("KeksTeig", (0.82, 0.56, 0.28)); SCHOKO = mat("Schoko", (0.26, 0.13, 0.07)); BLATT = mat("LeafBusch", (0.28, 0.52, 0.2)); BLATT2 = mat("LeafHell", (0.45, 0.68, 0.28))
SAHNE = mat("Sahne", (1.0, 0.95, 0.88)); FLAMME = mat("Flamme", (1.0, 0.75, 0.2), emit=(1.0, 0.6, 0.15)); KREIDE = mat("Kreide", (0.93, 0.93, 0.9)); TAFEL = mat("Schiefer", (0.16, 0.24, 0.2)); GELD = mat("PapierGeld", (0.5, 0.75, 0.42))
MANTEL = mat("MantelCloth", (0.45, 0.36, 0.26)); MANTELD = mat("MantelDunkelCloth", (0.3, 0.23, 0.16))
alle = []
KM = Matrix.Translation(Vector((0, 0, KOPF_AN))) @ Matrix.Scale(KOPF, 4) @ Matrix.Translation(Vector((0, 0, -KOPF_AN)))


def fertig(name, objs, origin=(0, 0, 0), kopf=False):
    objs = [o for o in objs if o]
    if kopf:
        for o in objs:
            o.matrix_world = KM @ o.matrix_world
    alle.append(join(objs, name, origin))


# ================================================================ Kopf (Update 219, "Ronny muss süßer sein": rund, große Augen, kurze Schnauze, Plüschohren)
k = loft_z([(H - 0.2, 0.12, 0.1, 0.08, 0.02), (H - 0.15, 0.25, 0.18, 0.15, 0.02), (H - 0.07, 0.315, 0.225, 0.2, 0.01),
            (H + 0.03, 0.325, 0.235, 0.225, 0.0), (H + 0.12, 0.29, 0.215, 0.215, 0.0), (H + 0.2, 0.215, 0.16, 0.17, -0.01), (H + 0.25, 0.1, 0.075, 0.09, -0.01)], FUR, 16)
sn = loft_z([(H - 0.155, 0.05, 0.25, 0.0, 0.0), (H - 0.135, 0.1, 0.3, 0.0, 0.0), (H - 0.085, 0.13, 0.325, 0.0, 0.0), (H - 0.035, 0.105, 0.3, 0.0, 0.0), (H - 0.005, 0.05, 0.25, 0.0, 0.0)], FURL, 12)
h = [k, sn, loft_pfad([(Vector((0, -0.01, H - 0.36)), 0.13, 0.12), (Vector((0, 0, H - 0.18)), 0.12, 0.11)], FUR, 8),
     kugel((0, 0.325, H - 0.035), 0.05, NOSE, 1.25, 0.8, 0.85), kugel((-0.016, 0.362, H - 0.018), 0.012, pm("EyeWhite")), auf(sn, 0, H - 0.082, (0.012, 0.014, 0.045), pm("Mouth"))]
augen_, ohr1, ohr2 = [], [], []
for s in (-1, 1):
    h += [auf(sn, s * 0.024, H - 0.108, (0.05, 0.014, 0.013), pm("Mouth"), rot=-0.45 * s), auf(sn, s * 0.055, H - 0.099, (0.03, 0.014, 0.013), pm("Mouth"), rot=-0.95 * s)]
    # heller Fleck über und neben der dunklen Maske, die nach außen spitz zuläuft: so gehen die Augen nicht unter
    h.append(scheibe(k, s * 0.15, H + 0.09, 0.26, 0.2, FURL, rot=0.45 * s))
    maske = scheibe(k, s * 0.135, H + 0.03, 0.27, 0.2, FURD, 0.022, -0.004, rot=0.4 * s)
    h += [maske, scheibe(k, s * 0.235, H - 0.025, 0.13, 0.11, FURD, 0.022, -0.002, rot=0.6 * s), scheibe(k, s * 0.2, H - 0.098, 0.08, 0.05, BACKE, 0.024, -0.004)]
    augen_ += auge(maske, s * 0.118, H + 0.042, 0.13, 0.165, -0.012 * s, pupille=NOSE)
    augen_.append(scheibe(maske, s * 0.118 + 0.012, H + 0.0, 0.024, 0.026, pm("EyeWhite"), 0.03, -0.008))
    h.append(huelle([Vector((s * x, y, H + z)) for x, y, z in ((0.27, 0.06, 0.0), (0.27, -0.07, 0.0), (0.24, 0.08, -0.13), (0.25, -0.06, -0.14), (0.385, 0.0, -0.09), (0.35, 0.03, -0.05))], FURL))
    for ziel, ex, ez, kipp in ((ohr1, s * 0.235, H + 0.245, 0.45), (ohr2, s * 0.345, H + 0.1, 1.1)):   # ohr2: mit Hut klappen sie zur Seite
        ohr = [Vector((ex + 0.125 * math.cos(w), -0.03 + d, ez + 0.12 * math.sin(w))) for w in [i * pi / 5 for i in range(10)] for d in (-0.045, 0.035) if math.sin(w) > -0.8]
        innen = [Vector((ex + 0.08 * math.cos(w), 0.012, ez + 0.005 + 0.078 * math.sin(w))) for w in [i * pi / 5 for i in range(10)]]
        ziel += drehe([huelle(ohr, FURD), huelle(innen + [Vector((ex, -0.01, ez))], BACKE)], (ex, 0, ez - 0.08), (0, -kipp * s, 0))
h.append(huelle([Vector((x, y, H + z)) for x, y, z in ((-0.05, 0.02, 0.23), (0.05, 0.02, 0.23), (0, -0.05, 0.23), (0.03, 0.03, 0.29), (0.045, 0.0, 0.28))], FUR))   # Haarbüschel
fertig("WbKopf", h, (0, 0, 1.5), True)
fertig("AugeWb", augen_, (0, 0, 1.5), True)
fertig("WbOhr1", ohr1, (0, 0, 1.5), True)
fertig("WbOhr2", ohr2, (0, 0, 1.5), True)

# geringelter Schwanz, Ursprung am Po: er hängt einzeln, damit er wedeln kann
pf, r, o = [], [], []
for i in range(7):
    t = i / 6
    pf.append(Vector((0.02 * i, -0.2 - 0.62 * t, 0.62 - 0.45 * t + 0.3 * t * t)))
    r.append(0.09 + 0.12 * math.sin(pi * min(1, t * 1.15)) if i < 6 else 0.04)
for i in range(6):
    o.append(loft_pfad([(pf[i], r[i], r[i]), (pf[i + 1], r[i + 1], r[i + 1])], FURD if i % 2 else FUR, 10))
fertig("WbSchwanz", o, (0, -0.2, 0.62))

# ================================================================ Taschen im Rumpf-Raum
riemen = lambda m: [glied([(-0.2, 0.05, 1.27), (-0.1, 0.27, 1.12), (0.12, 0.3, 0.88), (0.32, 0.16, 0.66)], 0.022, m, 5), glied([(-0.2, 0.05, 1.27), (-0.1, -0.27, 1.1), (0.14, -0.27, 0.86), (0.32, -0.06, 0.66)], 0.022, m, 5)]
fertig("WbTa1", riemen(LEDD) + [box((0.16, 0.3, 0.26), (0.41, 0.05, 0.55), LED, 0.03), box((0.18, 0.32, 0.13), (0.415, 0.05, 0.63), LEDD, 0.03), kugel((0.51, 0.05, 0.58), 0.03, GOLD)])
fertig("WbTa2", [glied([(s * 0.23, 0.1, 1.24), (s * 0.24, 0.27, 1.1), (s * 0.25, 0.1, 0.78), (s * 0.2, -0.24, 0.72)], 0.03, LEDD, 5) for s in (-1, 1)]
       + [box((0.44, 0.22, 0.5), (0, -0.38, 0.98), GRUEN, 0.05), box((0.3, 0.1, 0.2), (0, -0.52, 0.86), LED, 0.03), box((0.46, 0.25, 0.1), (0, -0.385, 1.2), LEDD, 0.03), cyl(0.09, 0.56, (0, -0.38, 1.32), ROT, 8, (0, pi / 2, 0))])
fertig("WbTa3", [glied([(-0.16, 0.12, 1.28), (0.02, 0.27, 1.16), (0.2, 0.2, 1.1)], 0.025, WDD, 5), loft_z([(0.62, 0.16, 0.14, 0.14, -0.42), (0.72, 0.3, 0.2, 0.26, -0.44), (0.95, 0.33, 0.2, 0.3, -0.44), (1.15, 0.22, 0.16, 0.2, -0.4), (1.24, 0.07, 0.06, 0.06, -0.34), (1.32, 0.12, 0.1, 0.1, -0.34)], SACK, 9),
       box((0.17, 0.02, 0.17), (0.02, -0.74, 0.92), ROT, rot=(0, 0.2, 0)), glied([(-0.16, 0.12, 1.28), (-0.1, -0.18, 1.27), (0, -0.34, 1.25)], 0.025, WDD, 5)])
fertig("WbTa4", riemen(ROSA) + [box((0.13, 0.26, 0.2), (0.4, 0.05, 0.58), ROSA, 0.05), box((0.15, 0.1, 0.03), (0.4, 0.05, 0.69), GOLD), kugel((0.48, 0.05, 0.57), 0.035, WEISS), kugel((0.4, 0.05, 0.71), 0.03, GOLD)])

# ================================================================ Das Haus: aus allem, was herumlag
def brett(x0, z0, x1, z1, y, dick, breit, m):
    v = Vector((x1 - x0, 0, z1 - z0)); l = v.length
    return box((l, dick, breit), ((x0 + x1) / 2, y, (z0 + z1) / 2), m, rot=(0, -math.atan2(v.z, v.x), 0))


o = [box((3.2, 2.7, 0.14), (-1.5, -0.65, 0.07), WD)]
farben = [WD, WDL, WDD, BLAU, WD, WDL, ROST, WD, WDD, WDL]
for i in range(8):   # Rückwand aus lauter verschiedenen Brettern
    o.append(box((0.37, 0.1, 2.05 + 0.18 * math.sin(i * 2.1)), (-2.87 + i * 0.39, -1.85, 1.14), farben[i % 10], rot=(0, 0.02 * math.sin(i * 3.0), 0)))
for sx, n0 in ((-3.0, 0), (0.0, 3)):
    for i in range(6):
        if sx < 0 and i in (2, 3):   # rundes Fenster links
            o.append(box((0.1, 0.42, 0.62), (sx, -1.65 + i * 0.43, 0.45), farben[(i + n0) % 10])); o.append(box((0.1, 0.42, 0.5), (sx, -1.65 + i * 0.43, 1.88), farben[(i + n0) % 10])); continue
        o.append(box((0.1, 0.42, 1.98 + 0.14 * math.sin(i * 1.7 + sx)), (sx, -1.65 + i * 0.43, 1.12), farben[(i + n0) % 10], rot=(0.02 * math.sin(i), 0, 0)))
o.append(cyl(0.42, 0.06, (-2.98, -0.57, 1.2), GLAS, 10, (0, pi / 2, 0)))
ringp = [(-3.02, -0.57 + 0.44 * math.cos(2 * pi * i / 10), 1.2 + 0.44 * math.sin(2 * pi * i / 10)) for i in range(11)]
o += [glied(ringp[i:i + 2], 0.05, GOLD, 5) for i in range(10)]
for x, m in ((-2.95, WDD), (-0.05, WDD)):   # Pfosten vorn, einer ist ein Paddel
    o.append(cyl(0.09, 2.35, (x, 0.62, 1.2), m, 7))
o.append(box((3.25, 0.16, 0.2), (-1.5, 0.64, 2.32), WDL, rot=(0, 0.035, 0)))
for i, (z, y, m) in enumerate(((2.36, 0.72, BLECH), (2.6, 0.12, ROT), (2.84, -0.5, ROST), (3.08, -1.12, BLECH))):   # Dach: Blech, eine Tür, noch mehr Blech
    o.append(box((3.75, 0.86, 0.07), (-1.5, y - 0.2, z + 0.02), m, rot=(-0.38, 0.03 * (-1) ** i, 0.0)))
for i in range(5):
    o.append(box((0.05, 0.84, 0.05), (-3.1 + i * 0.8, 0.52, 2.44), BLECH, rot=(-0.38, 0, 0)))
o.append(box((0.8, 0.1, 0.55), (-1.5, -1.62, 2.55), WDL)); o.append(box((3.0, 0.1, 0.6), (-1.5, -1.87, 2.4), WD)); o.append(box((1.9, 0.1, 0.5), (-1.5, -1.87, 2.86), WDL))
for s in (-1, 1):   # Giebel an den Seiten
    x = -1.5 + s * 1.5
    o.append(huelle([Vector((x + d, y, z)) for d in (-0.05, 0.05) for y, z in ((-1.85, 2.05), (0.6, 2.05), (0.6, 2.32), (-1.85, 3.2))], WD))
o += [cyl(0.24, 0.5, (-2.45, -0.95, 3.35), ROST, 8), cyl(0.2, 0.42, (-2.4, -0.93, 3.75), BLECH, 8, (0.12, 0.1, 0)), cyl(0.3, 0.07, (-2.37, -0.95, 4.0), LED, 8, (0.12, 0.1, 0))]   # Schornstein aus Eimern
o += [cyl(0.05, 1.5, (-0.7, -1.0, 3.7), WDL, 6, (0, 0.06, 0)), huelle([Vector((x, y, z)) for y in (-1.02, -0.98) for x, z in ((-0.64, 4.42), (-0.64, 4.05), (0.02, 4.32), (0.1, 4.02), (-0.2, 3.86), (0.12, 3.8))], ROT)]   # Fahne = eine Socke
o += [box((2.1, 0.1, 0.52), (-1.5, 0.93, 2.72), WDD, 0.02, rot=(0.0, -0.03, 0)), box((1.98, 0.04, 0.42), (-1.5, 0.99, 2.72), WDL, rot=(0.0, -0.03, 0))]   # Namensschild
o += [box((0.62, 0.05, 0.34), (-1.5, 1.35, 0.03), LILA), box((1.2, 0.5, 0.1), (-1.5, 0.95, 0.05), WDL)]   # Fußmatte, Stufe
fertig("WbHaus", o)

# Diebesgut, acht Stufen. Jede Stufe liegt woanders, nichts steckt in der anderen
def stiefel(p, m, w=0.0, gr=1.0):
    return drehe([box((0.16 * gr, 0.18 * gr, 0.34 * gr), Vector(p) + Vector((0, 0, 0.2 * gr)), m, 0.03), box((0.17 * gr, 0.34 * gr, 0.14 * gr), Vector(p) + Vector((0, 0.09 * gr, 0.07 * gr)), m, 0.03)], p, (0, 0, w))


def uhr(p, r, m):
    p = Vector(p)
    return [cyl(r, 0.08, p, m, 12, (pi / 2, 0, 0)), cyl(r * 0.82, 0.03, p + Vector((0, 0.045, 0)), WEISS, 12, (pi / 2, 0, 0)), box((0.03, 0.02, r * 0.7), p + Vector((0, 0.07, r * 0.25)), SCHWARZ), box((r * 0.5, 0.02, 0.03), p + Vector((r * 0.2, 0.07, 0)), SCHWARZ)]


F = [
    # 1 Regal mit Tassen und Dosen
    [box((2.6, 0.32, 0.06), (-1.5, -1.6, 0.95), WDL), box((2.6, 0.32, 0.06), (-1.5, -1.6, 1.55), WDL)] + [box((0.07, 0.3, 1.5), (x, -1.62, 0.9), WDD) for x in (-2.75, -0.25)]
    + [cyl(0.09, 0.2, (-2.5 + i * 0.32, -1.58, 1.08), (ROT, BLAU, GELB, WEISS, GRUEN, ROSA)[i % 6], 8) for i in range(7)],
    # 2 Uhren und ein Bild an der Wand über dem Regal, Schirm
    uhr((-2.2, -1.72, 1.85), 0.2, GOLD) + uhr((-1.6, -1.72, 1.9), 0.15, ROT) + [box((0.5, 0.05, 0.4), (-0.9, -1.74, 1.88), GOLD), box((0.4, 0.05, 0.3), (-0.9, -1.72, 1.88), BLAU)]
    + [loft_z([(0.24, 0.03, 0.03, 0.03, -1.1), (0.9, 0.12, 0.12, 0.12, -1.1), (1.0, 0.03, 0.03, 0.03, -1.1)], LILA, 8, x=-0.42)],
    # 3 Stiefel-Haufen drinnen rechts
    stiefel((-0.55, -0.35, 0.14), ROT, 0.4) + stiefel((-0.85, -0.55, 0.14), GELB, -0.5) + stiefel((-0.5, 0.05, 0.14), GRUEN, 1.4) + stiefel((-0.9, -0.1, 0.14), LED, 2.4) + stiefel((-0.68, -0.28, 0.42), BLAU, 0.9),
    # 4 Kiste voller Zeug drinnen links
    [box((0.9, 0.62, 0.5), (-2.35, -0.95, 0.4), WD, 0.02), box((0.96, 0.68, 0.08), (-2.35, -0.95, 0.62), WDD), kugel((-2.6, -0.95, 0.74), 0.15, ROT), kugel((-2.3, -1.05, 0.76), 0.17, GELB), kugel((-2.1, -0.85, 0.72), 0.13, BLAU), cyl(0.03, 0.9, (-2.42, -0.8, 1.0), WDL, 6, (0.2, 0.3, 0)), box((0.2, 0.06, 0.26), (-2.55, -0.72, 1.42), ROSA, 0.02, rot=(0.2, 0.3, 0))],
    # 5 vor dem Haus links: Fässer, Teppich, Lampe
    [cyl(0.3, 0.66, (-2.7, 1.25, 0.33), WD, 10), cyl(0.315, 0.06, (-2.7, 1.25, 0.18), BLECH, 10), cyl(0.315, 0.06, (-2.7, 1.25, 0.5), BLECH, 10), cyl(0.05, 0.5, (-2.7, 1.25, 0.9), GOLD, 6), loft_z([(1.05, 0.28, 0.28, 0.28, 1.25), (1.35, 0.15, 0.15, 0.15, 1.25)], ROSA, 9, x=-2.7), cyl(0.13, 0.95, (-2.2, 1.5, 0.13), ROT, 9, (0, pi / 2, 0.9))],
    # 6 auf dem Dach: Badewanne-Ente, Gartenstuhl, Hupe
    [kugel((-1.7, -0.25, 3.05), 0.3, GELB, 1.1, 1.3, 0.85), kugel((-1.7, 0.03, 3.36), 0.18, GELB), huelle([Vector((-1.7 + a * 0.06, 0.18, 3.34)) for a in (-1, 1)] + [Vector((-1.7, 0.32, 3.31)), Vector((-1.7, 0.18, 3.39))], ROST), kugel((-1.62, 0.17, 3.42), 0.025, SCHWARZ), kugel((-1.78, 0.17, 3.42), 0.025, SCHWARZ)],
    # 7 rechts am Haus: Turm aus Koffern
    [box((0.7, 0.42, 0.34), (0.46, -0.5, 0.17), LED, 0.03), box((0.6, 0.4, 0.3), (0.48, -0.48, 0.49), BLAU, 0.03, rot=(0, 0, 0.15)), box((0.5, 0.36, 0.26), (0.44, -0.5, 0.77), ROT, 0.03, rot=(0, 0, -0.2)), box((0.4, 0.3, 0.22), (0.47, -0.5, 1.01), GELB, 0.03, rot=(0, 0, 0.3)), box((0.14, 0.04, 0.06), (0.47, -0.5, 1.15), LEDD)] + uhr((0.46, -0.44, 1.32), 0.14, GOLD),
    # 8 eine Statue von ihm selbst, golden, auf dem Dach vorn
    [cyl(0.3, 0.12, (-0.95, 0.1, 2.86), WDD, 8, (-0.2, 0, 0)), kugel((-0.95, 0.08, 3.12), 0.2, GOLD, 1, 0.8, 1.15), kugel((-0.95, 0.12, 3.44), 0.17, GOLD), kugel((-1.07, 0.1, 3.6), 0.06, GOLD), kugel((-0.83, 0.1, 3.6), 0.06, GOLD), glied([(-0.8, 0.1, 3.2), (-0.62, 0.14, 3.4), (-0.6, 0.14, 3.62)], 0.05, GOLD, 6), glied([(-1.1, 0.1, 3.2), (-1.24, 0.2, 3.05)], 0.05, GOLD, 6), kugel((-0.6, 0.14, 3.72), 0.09, KEKS, 1, 0.5, 1)],
]
for i, l in enumerate(F):
    fertig("WbFund%d" % (i + 1), l)

# ================================================================ Waschsalon
fertig("WbZuber", [loft_z([(0.0, 0.42, 0.42, 0.42, 0), (0.42, 0.52, 0.52, 0.52, 0)], WDL, 12), loft_z([(0.1, 0.46, 0.46, 0.46, 0), (0.15, 0.47, 0.47, 0.47, 0)], BLECH, 12), loft_z([(0.33, 0.51, 0.51, 0.51, 0), (0.38, 0.52, 0.52, 0.52, 0)], BLECH, 12), cyl(0.46, 0.03, (0, 0, 0.42), WASSER, 12)]
       + [kugel((0.3 * math.cos(i * 1.1), 0.3 * math.sin(i * 1.1), 0.46), 0.12 + 0.04 * (i % 3), SCHAUM) for i in range(6)] + [box((0.34, 0.05, 0.6), (0, -0.36, 0.62), WD, rot=(0.25, 0, 0))] + [box((0.28, 0.04, 0.03), (0, -0.31 - 0.02 * i, 0.48 + 0.08 * i), BLECH, rot=(0.25, 0, 0)) for i in range(5)])
seil = [(0.0 + 2.8 * t, -1.6, 2.0 - 0.22 * math.sin(pi * t)) for t in [i / 8 for i in range(9)]]
fertig("WbLeine", [glied(seil[i:i + 2], 0.018, WEISS, 5) for i in range(8)] + [cyl(0.07, 2.2, (2.8, -1.6, 1.1), WDD, 7), box((0.6, 0.08, 0.08), (2.8, -1.6, 1.95), WDD)])
def klammern(x0, x1, z):
    return [box((0.04, 0.06, 0.12), (x, 0, z), GELB) for x in (x0, x1)]
fertig("WbScheine", sum([[box((0.24, 0.015, 0.13), (-0.42 + i * 0.28, 0, -0.1), GELD, rot=(0, 0.08 * (-1) ** i, 0)), box((0.07, 0.02, 0.07), (-0.42 + i * 0.28, 0, -0.1), WEISS)] + klammern(-0.42 + i * 0.28, -0.42 + i * 0.28, -0.02) for i in range(4)], []))
fertig("WbSocken", sum([[huelle([Vector((x + a, y, z)) for y in (-0.02, 0.02) for a, z in ((-0.06, 0), (0.06, 0), (-0.06, -0.26), (0.18, -0.2), (0.18, -0.3), (-0.02, -0.33))], m)] + klammern(x, x, 0.02) for x, m in ((-0.3, ROT), (0.05, BLAU), (0.4, ROSA))], []))

# ================================================================ Raub-Tafel, Kuchen, Kekse
o = [box((1.7, 0.08, 1.1), (0, 0, 1.35), TAFEL), box((1.84, 0.1, 0.1), (0, 0, 1.92), WD), box((1.84, 0.1, 0.1), (0, 0, 0.78), WD)] + [box((0.1, 0.1, 1.24), (s * 0.88, 0, 1.35), WD) for s in (-1, 1)] + [box((0.09, 0.09, 1.0), (s * 0.7, -0.08, 0.45), WDD, rot=(0.16, 0, 0)) for s in (-1, 1)]
o += [box((0.34, 0.02, 0.26), (-0.55, 0.05, 1.62), PAPIER, rot=(0, 0.1, 0)), box((0.3, 0.02, 0.22), (0.55, 0.05, 1.66), PAPIER, rot=(0, -0.12, 0)), box((0.26, 0.02, 0.3), (0.58, 0.05, 1.12), PAPIER, rot=(0, 0.08, 0)), cyl(0.12, 0.03, (-0.55, 0.055, 1.08), KEKS, 9, (pi / 2, 0, 0))]
o += [glied([a, b], 0.009, ROT, 4) for a, b in (((-0.55, 0.075, 1.62), (0.55, 0.075, 1.66)), ((0.55, 0.075, 1.66), (-0.55, 0.08, 1.08)), ((-0.55, 0.08, 1.08), (0.58, 0.075, 1.12)))]
o += [box((0.16, 0.012, 0.012), (-0.12 + 0.1 * i, 0.048, 1.2 + 0.06 * (i % 2)), KREIDE, rot=(0, 0.6 * (-1) ** i, 0)) for i in range(4)] + [box((0.14, 0.012, 0.02), (0.1, 0.048, 1.45), KREIDE, rot=(0, a, 0)) for a in (0.8, -0.8)]
fertig("WbTafel", o)
fertig("WbTorte", [cyl(0.5, 0.06, (0, 0, 0.72), WDL, 12), cyl(0.09, 0.7, (0, 0, 0.35), WDD, 8), cyl(0.3, 0.05, (0, 0, 0.03), WDD, 8), cyl(0.36, 0.24, (0, 0, 0.87), ROSA, 14), cyl(0.37, 0.05, (0, 0, 0.99), SAHNE, 14), cyl(0.25, 0.2, (0, 0, 1.11), KEKS, 12), cyl(0.26, 0.05, (0, 0, 1.22), SAHNE, 12)]
       + [kugel((0.33 * math.cos(i * pi / 4), 0.33 * math.sin(i * pi / 4), 1.03), 0.045, ROT) for i in range(8)] + [cyl(0.018, 0.16, (0.16 * math.cos(i * 2 * pi / 5), 0.16 * math.sin(i * 2 * pi / 5), 1.32), (BLAU, GELB, GRUEN, LILA, WEISS)[i], 6) for i in range(5)])
fertig("WbKerzen", [kugel((0.16 * math.cos(i * 2 * pi / 5), 0.16 * math.sin(i * 2 * pi / 5), 1.43), 0.035, FLAMME, 0.8, 0.8, 1.5) for i in range(5)])
def keks(p, r, d, rot=(pi / 2, 0, 0), n=11):
    o = [cyl(r, d, p, KEKS, 11, rot, r2=r * 0.92)]
    for i in range(n):
        a, q = i * 2.4, r * 0.8 * math.sqrt((i + 0.5) / n)
        for s in (-1, 1):
            v = Euler(rot).to_matrix() @ Vector((q * math.cos(a), q * math.sin(a), s * d * 0.5))
            o.append(kugel(Vector(p) + v, r * 0.1, SCHOKO))
    return o
fertig("WbKeks", keks((0, 0, 0), 0.16, 0.05))
fertig("WbRiesenkeks", keks((0, 0, 0.8), 0.8, 0.2, n=16))
fertig("WbDose", [loft_z([(0.0, 0.3, 0.3, 0.3, 0), (0.08, 0.36, 0.36, 0.36, 0), (0.62, 0.38, 0.38, 0.38, 0), (0.74, 0.28, 0.28, 0.28, 0)], BLAU, 12), loft_z([(0.24, 0.385, 0.385, 0.385, 0), (0.5, 0.39, 0.39, 0.39, 0)], WEISS, 12)] + keks((0, 0.38, 0.37), 0.1, 0.04, n=5))
fertig("WbDeckel", [cyl(0.32, 0.08, (0, 0, 0.04), ROT, 12), kugel((0, 0, 0.13), 0.07, GOLD)])

# ================================================================ Verkleidungen für den Raub (über der ganzen Figur) und der Mantel für zwei
o = []
for i in range(26):
    a, z = i * 2.4, 0.25 + 1.75 * (i / 25)
    r = 0.62 * math.sqrt(max(0.1, 1 - ((z - 0.9) / 1.3) ** 2))
    if math.sin(a) > 0.75 and 1.35 < z < 1.75:
        continue   # Sehschlitz
    o.append(knolle((r * math.cos(a), r * math.sin(a), z), 0.3, 0.3, 0.26, BLATT if i % 3 else BLATT2, 7, 3))
o += [kugel((0.4, 0.62, 1.1), 0.07, ROT), kugel((-0.35, 0.6, 0.7), 0.07, ROT), kugel((-0.5, 0.3, 1.7), 0.07, ROT)]
fertig("WbKoBusch", o)
fass = [(0.15, 0.5), (0.45, 0.6), (0.85, 0.64), (1.25, 0.6), (1.5, 0.52)]
fertig("WbKoFass", [loft_z([(z, r, r, r, 0) for z, r in fass], WD, 12)] + [loft_z([(z, r + 0.02, r + 0.02, r + 0.02, 0), (z + 0.07, r + 0.025, r + 0.025, r + 0.025, 0)], BLECH, 12) for z, r in ((0.3, 0.555), (0.85, 0.64), (1.3, 0.585))] + [glied([(s * 0.3, 0.2, 1.48), (s * 0.24, 0.1, 1.66), (s * 0.24, -0.1, 1.66), (s * 0.3, -0.2, 1.48)], 0.04, LEDD, 5) for s in (-1, 1)])
fertig("WbKoKeks", keks((0, 0.36, 0.95), 0.62, 0.12, n=14) + keks((0, -0.36, 0.95), 0.62, 0.12, n=14) + [box((0.09, 0.74, 0.04), (s * 0.24, 0, 1.38), LEDD) for s in (-1, 1)])
# Mantel: unten kurz, oben weit, zwei Köpfe hoch. Knöpfe fast alle falsch
o = [loft_z([(0.28, 0.5, 0.42, 0.42, 0), (0.9, 0.44, 0.4, 0.4, 0), (1.7, 0.42, 0.38, 0.36, 0), (2.25, 0.46, 0.34, 0.34, 0), (2.42, 0.36, 0.26, 0.26, 0), (2.5, 0.2, 0.18, 0.18, 0)], MANTEL, 12)]
ko = o[0]
o += [auf(ko, 0.05, z, (0.05, 0.03, 0.34), MANTELD) for z in (0.6, 0.95, 1.3, 1.65, 2.0)] + [kugel((0.13 + 0.03 * (-1) ** i, 0.4, 0.62 + 0.3 * i), 0.045, GOLD, 1, 0.5, 1) for i in range(5)]
o += [loft_z([(1.28, 0.45, 0.41, 0.4, 0), (1.38, 0.45, 0.41, 0.4, 0)], LEDD, 12), box((0.14, 0.05, 0.14), (0, 0.41, 1.33), GOLD)] + [huelle([Vector((s * x, y, z)) for x, z in ((0.08, 2.44), (0.34, 2.36), (0.2, 2.1)) for y in (0.26, 0.36)], MANTELD) for s in (-1, 1)]
for s in (-1, 1):   # leere Ärmel, die Hände sind Handschuhe an Stöcken
    o += [loft_pfad([(Vector((s * 0.42, 0, 2.25)), 0.13, 0.15), (Vector((s * 0.58, 0.05, 1.8)), 0.11, 0.12), (Vector((s * 0.56, 0.16, 1.4)), 0.12, 0.12)], MANTEL, 8), kugel((s * 0.56, 0.2, 1.3), 0.1, WEISS)]
fertig("WbMantel", o)
fertig("WbFalscherBart", [huelle([Vector((s * x, y, z)) for x, z in ((0.0, 0.03), (0.02, -0.05), (0.2, 0.07), (0.12, -0.05)) for y in (0.0, 0.05)], SCHWARZ) for s in (-1, 1)])

for q in list(bpy.context.scene.objects):
    if q not in alle:
        bpy.data.objects.remove(q, do_unlink=True)
out = os.path.join(D0, "..", "models", "wasch217.glb")
# Ohne Normalen und UV: Godot rechnet flache Normalen beim Import selbst, die Datei bleibt so ein Viertel so groß.
bpy.ops.object.select_all(action='DESELECT')
for q in alle:
    q.select_set(True)
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=True, export_apply=True, export_yup=True, export_normals=False, export_texcoords=False)
n = {q.name: sum(len(p.vertices) - 2 for p in q.data.polygons) for q in alle}
print("OK", len(alle), "Teile", sum(n.values()), "Dreiecke", os.path.getsize(out) // 1024, "KB"); print(n)
if "bild" in sys.argv:
    ziel = sys.argv[sys.argv.index("bild") + 1]
    def b(name, teile, dir_=(0.7, 1.7, 0.6)):
        render_icon(os.path.join(ziel, name + ".png"), [q for q in alle if q.name in teile], 420, cam_dir=dir_)
    b("haus", ["WbHaus", "WbLeine"] + ["WbFund%d" % i for i in range(1, 9)], (0.5, 1.7, 0.5))
    b("kopf", ["WbKopf", "AugeWb", "WbOhr1", "WbSchwanz", "WbTa1"]); b("tafel", ["WbTafel"]); b("mantel", ["WbMantel"]); b("torte", ["WbTorte", "WbKerzen"]); b("zuber", ["WbZuber"])
    b("busch", ["WbKoBusch"]); b("fass", ["WbKoFass"]); b("kekse", ["WbKoKeks"]); b("dose", ["WbDose"])
if "icons" in sys.argv:
    render_icon(os.path.join(D0, "..", "icons", "wb_keks.png"), [q for q in alle if q.name == "WbKeks"], 128, cam_dir=(0.3, 1.7, 0.4))
    render_icon(os.path.join(D0, "..", "icons", "wb_haus.png"), [q for q in alle if q.name == "WbHaus"], 128, cam_dir=(0.8, 1.7, 0.5))
    render_icon(os.path.join(D0, "..", "icons", "wb_zuber.png"), [q for q in alle if q.name == "WbZuber"], 128, cam_dir=(0.6, 1.5, 0.9))
