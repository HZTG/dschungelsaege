# Glücks-Halle: buntes Fest-Zelt (Update 149): gestreiftes Zirkusdach auf runden Türmen, vorne Schild mit riesigem
# Glücksklee und Würfeln, ringsum bemalte Bogenfelder. Blender: z oben, Front (offene Seite) +Y.
# Objekte: Halle, Automat0-3 (Holz-Bandit, Ursprung am Boden), Hebel (Drehpunkt), Spieltisch, Schale, HaengeSchild, Spielkarte, Fliege.
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from spass_kit import *
reset()
from bau_kit import bogen, stell
D = os.path.dirname(os.path.abspath(__file__))
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
WD = mat("WoodDark", (0.42, 0.22, 0.14)); WM = mat("WoodMid", (0.66, 0.42, 0.24))
TEPP = mat("TuchTeppich", (0.62, 0.12, 0.24)); TEPPG = mat("TuchTeppichGold", (0.98, 0.72, 0.26)); ROT = mat("LackRot", (0.92, 0.2, 0.2))
WAND = mat("PutzPink", (0.93, 0.36, 0.6)); CREME = mat("PutzCreme", (1.0, 0.92, 0.74)); TUERK = mat("PutzTuerkis", (0.14, 0.72, 0.72)); GRUEN = mat("LackGruen", (0.24, 0.72, 0.26)); GRUEND = mat("LackGruenDunkel", (0.12, 0.5, 0.22))
TAPETE = mat("PutzTapete", (0.12, 0.42, 0.42)); GOLD = mat("PutzGold", (1.0, 0.76, 0.2)); DUNKEL = mat("SignDark", (0.2, 0.08, 0.24)); STEIN = mat("Stone", (0.74, 0.66, 0.74))
TUCHA = mat("TuchMagenta", (0.98, 0.3, 0.6)); TUCHB = mat("TuchCreme", (1.0, 0.95, 0.8)); BLAU = mat("LackBlau", (0.26, 0.46, 0.92)); LILA = mat("LackLila", (0.6, 0.34, 0.86))
SCHWARZ = mat("LackSchwarz", (0.07, 0.06, 0.09)); MET = mat("Metal", (0.8, 0.82, 0.86), 0.5, 0.35); FILZ = mat("Felt", (0.14, 0.58, 0.3)); LAUB = mat("Leaf", (0.28, 0.7, 0.26)); TOPF = mat("PutzTopf", (0.2, 0.66, 0.72))
KOKOS = mat("Kokos", (0.46, 0.28, 0.15)); KOKOSIN = mat("KokosInnen", (0.95, 0.92, 0.85))
NEONP = mat("NeonPink", (1.0, 0.4, 0.85), emit=(1.0, 0.25, 0.8)); NEONB = mat("NeonBlau", (0.4, 0.85, 1.0), emit=(0.2, 0.7, 1.0)); LICHT = mat("Lichterkette", (1.0, 0.85, 0.5), emit=(1.0, 0.7, 0.3))

# HARMLOS=1 python art/halle.py: die Fassung für Steam (plattform.gd ERSATZ), ohne Würfel, Filz, Karten und Neon -> models/harmlos_halle.glb
HARMLOS = bool(os.environ.get("HARMLOS"))
if HARMLOS:
    FILZ = mat("TuchTisch", (0.98, 0.74, 0.36)); DUNKEL = mat("SignHolz", (0.36, 0.2, 0.12)); TAPETE = mat("PutzWand", (0.5, 0.72, 0.42))
    TEPP = mat("TuchMatte", (0.93, 0.78, 0.5)); TEPPG = mat("TuchMatteHell", (1.0, 0.9, 0.66)); NEONP = NEONB = LICHT

W, Dp, H = 16.0, 12.0, 5.0


def klee(r, dick, loc, blatt_m, rand_m, blaetter=4):
    """Glücksklee aus Herzen, dicker Goldrand dahinter"""
    o = []
    for k in range(blaetter):
        w = pi / blaetter + k * tau / blaetter
        for gr, d, m in ((r * 0.6, dick * 0.7, rand_m), (r * 0.5, dick, blatt_m)) if r > 0.9 else ((r * 0.56, dick, blatt_m),):
            pts = [(x * cos(w) - (z + r * 0.62) * sin(w), x * sin(w) + (z + r * 0.62) * cos(w)) for x, z in herz(gr)]
            o.append(form(pts, d, loc, m))
    return o


def wuerfel(g, loc, rot, m, punkt):
    """Spielwürfel mit runden Kanten und Augen vorne, oben und an der Seite"""
    if HARMLOS:  # Kokosnuss mit Gesicht
        return schieb([ico(g * 0.62, (0, 0, 0), KOKOS, 2)] + [fleck(g * 0.12, (x, g * 0.6, z), (0, 1, 0), SCHWARZ) for x, z in ((-0.2 * g, 0.12 * g), (0.2 * g, 0.12 * g), (0, -0.18 * g))], loc, rot)
    o = [box((g, g, g), (0, 0, 0), m, g * 0.12, 1)]
    h = g / 2 + 0.005; a = g * 0.25
    for (x, z) in ((-a, -a), (a, a), (0, 0), (-a, a), (a, -a)):
        o.append(fleck(g * 0.1, (x, h, z), (0, 1, 0), punkt))
    for (x, y) in ((-a, -a), (a, a), (0, 0)):
        o.append(fleck(g * 0.1, (x, y, h), (0, 0, 1), punkt))
    for s in (-1, 1):
        for (y, z) in ((-a, -a), (a, a)):
            o.append(fleck(g * 0.1, (s * h, y, z), (s, 0, 0), punkt))
    return schieb(o, loc, rot)


# ---------------------------------------------------------------- Boden und Wände (innen Tapete, begehbar)
o = [box((W + 0.6, Dp + 0.6, 0.12), (0, 0, 0.06), STEIN, 0.03), box((W - 0.8, Dp - 1.0, 0.03), (0, -0.2, 0.13), TEPP)]
for r, m, z in ((3.1, TEPPG, 0.148), (2.75, ROT, 0.152), (1.1, TEPPG, 0.156)):  # runder Teppich in der Mitte
    o.append(form(kreis(r, r * 0.9, 20), 0.012, (0, 0.4, z), m, 'XY'))
o.append(box((1.7, 3.0, 0.012), (0, 4.1, 0.15), ROT))
o += [box((W, 0.4, H), (0, -Dp / 2, H / 2), WD), box((W - 0.8, 0.05, H - 0.4), (0, -Dp / 2 + 0.23, H / 2), TAPETE)]
o.append(box((W - 0.8, 0.1, 0.9), (0, -Dp / 2 + 0.27, 0.6), WM)); o.append(box((W - 0.8, 0.14, 0.1), (0, -Dp / 2 + 0.28, 1.08), GOLD))
for x in (-6.3, -4.9, -3.5, -2.1, -0.7, 0.7, 2.1, 3.5, 4.9, 6.3):
    o.append(box((0.08, 0.04, 3.4), (x, -Dp / 2 + 0.27, 2.85), GOLD))
for s in (-1, 1):
    o += [box((0.4, Dp, H), (s * W / 2, 0, H / 2), WD), box((0.05, Dp - 0.8, H - 0.4), (s * (W / 2 - 0.23), 0, H / 2), TAPETE),
          box((0.1, Dp - 0.8, 0.9), (s * (W / 2 - 0.27), 0, 0.6), WM), box((0.14, Dp - 0.8, 0.1), (s * (W / 2 - 0.28), 0, 1.08), GOLD)]
    for y in (-4.2, -2.8, -1.4, 0.0, 1.4, 2.8, 4.2):
        o.append(box((0.04, 0.08, 3.4), (s * (W / 2 - 0.27), y, 2.85), GOLD))
    # Brüstung vorne: gebauchte Säulchen mit Handlauf
    o += [box((4.5, 0.34, 0.2), (s * 5.35, Dp / 2, 0.2), GOLD, 0.03), box((4.5, 0.12, 0.95), (s * 5.35, Dp / 2, 0.72), WAND), box((4.5, 0.44, 0.14), (s * 5.35, Dp / 2, 1.24), GOLD, 0.05)]
    for k in range(7):
        o.append(dreh([(0.08, 0.3), (0.19, 0.6), (0.1, 1.17)], CREME if k % 2 else TUERK, 5, (s * (3.5 + k * 0.6), Dp / 2 + 0.08, 0), deckel=False, boden=False))
    # Topfpalmen am Eingang
    o.append(dreh([(0.3, 0.0), (0.5, 0.3), (0.42, 0.62), (0.5, 0.7), (0.4, 0.72)], TOPF, 10, (s * 4.2, Dp / 2 + 1.0, 0)))
    o.append(rohr([(s * 4.2, Dp / 2 + 1.0, 0.6), (s * 4.25, Dp / 2 + 0.98, 1.1), (s * 4.2, Dp / 2 + 0.95, 1.6)], [0.11, 0.08, 0.07], WM, 6))
    for k in range(7):
        a = k * tau / 7 + s
        o.append(blatt((s * 4.2, Dp / 2 + 0.95, 1.6), (cos(a), sin(a) * 0.55, 0.75), 0.95, 0.34, LAUB, 1.5))
# Dach-Rand und Decke: Tuch hängt von der Mitte zum Rand
o += [box((W + 0.6, Dp + 0.6, 0.3), (0, 0, H + 0.16), WAND, 0.06), box((W + 0.9, Dp + 0.9, 0.12), (0, 0, H + 0.36), GOLD, 0.05)]
o.append(dreh([(1.0, 4.62), (0.72, 4.5), (0.4, 4.62), (0.1, 4.86)], [TUCHA, TUCHB], 20, (0, 0, 0), 7.7, 5.7, 7.0, boden=False))
o.append(dreh([(0.05, 4.8), (0.05, 4.2), (0.9, 4.02), (0.95, 3.9), (0.12, 3.75)], GOLD, 10, (0, 0, 0)))  # Kronleuchter
o += birnen([(cos(k * tau / 10) * 0.85, sin(k * tau / 10) * 0.85, 4.14) for k in range(10)], LICHT, 0.12)

# ---------------------------------------------------------------- Zirkuszelt oben drauf (gestreift, geschwungen, Fähnchen)
def zelt(z):
    return [(1.0, z), (1.01, z + 0.55), (0.84, z + 0.95), (0.6, z + 1.75), (0.36, z + 3.1), (0.17, z + 4.7), (0.06, z + 6.0)]
o.append(dreh(zelt(H + 0.4), [TUCHA, TUCHA, TUCHB, TUCHB], 32, (0, -0.1, 0), 7.7, 5.6, 4.0, tau / 64))
ring = kreis(7.86, 5.76, 32, 4.0, tau / 64)
for k in range(32):  # Zacken-Kante rund ums Zelt
    a, b = ring[k], ring[(k + 1) % 32]
    mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - 0.1
    o.append(netz([(a[0], a[1] - 0.1, H + 1.05), (b[0], b[1] - 0.1, H + 1.05), (mx, my, H + 0.52), (a[0] * 0.98, a[1] * 0.98 - 0.1, H + 1.12), (b[0] * 0.98, b[1] * 0.98 - 0.1, H + 1.12)],
                  [(0, 1, 2), (0, 3, 4, 1)], [GOLD if k % 2 else TUERK]))
o += [dreh([(0.62, 0.0), (0.72, 0.18), (0.5, 0.4), (0.16, 0.7), (0.07, 1.6)], GOLD, 10, (0, -0.1, H + 6.3)), form([(0, 0), (1.5, 0.28), (1.0, 0.5), (1.5, 0.78), (0, 0.95)], 0.06, (0.05, -0.1, H + 6.95), TUERK)]

# ---------------------------------------------------------------- Türme: vorne groß mit Zwiebelhaube, hinten klein
def turm(x, y, r, h, haube, wand, wand2):
    u = [dreh([(r * 1.2, 0), (r * 1.2, 0.4), (r, 0.55), (r, h), (r * 1.18, h + 0.12), (r * 1.18, h + 0.34), (r, h + 0.36)], lambda q, b: STEIN if q < 2 else GOLD if q > 3 else (wand if b % 2 else wand2), 12, (x, y, 0), boden=False),
         dreh([(r * 0.95, 0), (r * 1.32, 0.5), (r * 1.3, 1.0), (r * 0.8, 1.75), (r * 0.3, 2.3), (r * 0.12, 2.9), (0.02, 3.35)], haube, 12, (x, y, h + 0.36), boden=False)]
    return u + birnen([(x + cos(k * tau / 12) * r * 1.27, y + sin(k * tau / 12) * r * 1.27, h + 0.24) for k in range(0, 12, 2)], LICHT, 0.12) + birnen([(x, y, h + 3.8)], LICHT, 0.17)
for s in (-1, 1):
    o += turm(s * (W / 2 - 0.25), Dp / 2 - 0.1, 0.94, H + 2.1, [TUERK, GOLD], WAND, CREME)
    o += turm(s * (W / 2 - 0.35), -Dp / 2 + 0.35, 0.8, H + 0.7, [TUERK, TUERK, GOLD], WAND, CREME)

# ---------------------------------------------------------------- Bemalte Bogenfelder außen: hinten fünf, an den Seiten je drei
def feld(b, nr):
    """Rosa Feld mit cremefarbenem Bogen und großem Zeichen, Mitte unten im Ursprung, Blick +Y"""
    bo = [(-b * 0.36, 0.95), (b * 0.36, 0.95), (b * 0.36, 3.0)] + [(cos(pi * k / 8) * b * 0.36, 3.0 + sin(pi * k / 8) * b * 0.36) for k in range(1, 8)] + [(-b * 0.36, 3.0)]
    gr = [(x * 1.16, 2.5 + (z - 2.5) * 1.09) for x, z in bo]
    u = [box((b, 0.1, 4.7), (0, 0.05, 2.5), WAND), form(gr, 0.1, (0, 0.13, 0), GOLD), form(bo, 0.12, (0, 0.17, 0), CREME)]
    c = (0, 0.26, 2.5)
    if nr == 0: u += klee(0.78, 0.14, c, GRUEN, GRUEND)
    elif nr == 1: u += [form(herz(0.72), 0.14, c, ROT)]
    elif nr == 2: u += [form(stern(0.85), 0.14, c, GOLD), form(stern(0.45), 0.18, c, TUCHA)]
    elif nr == 3: u += wuerfel(0.95, (0, 0.1, 2.5), (0, 0.4, 0), BLAU, CREME)
    else: u += [form([(0, 0.85), (0.52, 0), (0, -0.85), (-0.52, 0)], 0.14, c, TUERK)]
    for s in (-1, 1):  # halbe Säulen zwischen den Feldern
        if s < 0 or nr >= 0: u.append(dreh([(0.21, 0.15), (0.13, 0.7), (0.13, 4.3), (0.22, 4.85)], TUERK, 6, (s * b / 2, 0.08, 0), deckel=False, boden=False))
    return u
for k in range(5):
    o += schieb(feld(2.78, [3, 1, 0, 2, 4][k]), (-5.56 + k * 2.78, -Dp / 2 - 0.2, 0), (0, 0, pi))
for s in (-1, 1):
    for k in range(3):
        o += schieb(feld(3.1, [[2, 0, 1], [4, 3, 0]][s > 0][k]), (s * (W / 2 + 0.2), -3.15 + k * 3.1, 0), (0, 0, -s * pi / 2))

# ---------------------------------------------------------------- Schauseite: geschwungene Tafel, Schild, Klee und Würfel
schau = [(-6.5, 0), (6.5, 0), (6.6, 1.5), (6.1, 2.75), (5.0, 3.1), (3.9, 3.35), (2.9, 4.2), (1.6, 4.75), (0, 4.9), (-1.6, 4.75), (-2.9, 4.2), (-3.9, 3.35), (-5.0, 3.1), (-6.1, 2.75), (-6.6, 1.5)]
o += [form([(x * 1.035, z * 1.05 - 0.06) for x, z in schau], 0.2, (0, Dp / 2 + 0.18, H), GOLD), form(schau, 0.36, (0, Dp / 2 + 0.2, H), TUERK)]
rnd = [(x * 1.017, z * 1.02) for x, z in schau[2:]]
o += birnen([(x, Dp / 2 + 0.44, H + z) for a, b in zip(rnd, rnd[1:]) for x, z in ((a[0], a[1]),)], LICHT, 0.11)
o += [form(schildform(11.0, 2.5), 0.3, (0, Dp / 2 + 0.53, H + 2.0), GOLD), form(schildform(10.8, 2.16), 0.35, (0, Dp / 2 + 0.6, H + 2.0), DUNKEL)]  # Text + Lampen kommen aus halle.gd
o += [form(kreis(1.32, n=18), 0.3, (0, Dp / 2 + 0.36, H + 4.95), GOLD), form(kreis(1.17, n=18), 0.36, (0, Dp / 2 + 0.38, H + 4.95), CREME)] + klee(1.02, 0.24, (0, Dp / 2 + 0.6, H + 4.95), GRUEN, GRUEND)
o.append(rohr([(0, Dp / 2 + 0.6, H + 4.5), (0.12, Dp / 2 + 0.62, H + 4.1), (0.34, Dp / 2 + 0.6, H + 3.86)], 0.08, GRUEND, 5))
for s in (-1, 1):
    o += wuerfel(1.15, (s * 4.75, Dp / 2 + 0.3, H + 3.72), (0.1, s * 0.3, s * 0.35), ROT if s < 0 else BLAU, CREME)
# Eingang: runder Bogen mit Lampenkranz, Markisen mit runden Zacken
o += [box((0.45, 0.4, 1.95), (s * 2.975, Dp / 2 + 0.15, 0.97), GOLD, 0.05) for s in (-1, 1)]
o += [box((W - 1.2, 0.3, 0.9), (0, Dp / 2 + 0.02, H - 0.36), WAND), bogen(2.75, 3.2, 0.4, (0, Dp / 2 + 0.15, 1.9), GOLD, 12)]
o += birnen([(cos(pi * k / 12) * 2.97, Dp / 2 + 0.4, 1.9 + sin(pi * k / 12) * 2.97) for k in range(13)], LICHT, 0.11)
for s in (-1, 1):
    for k in range(6):
        x = s * (3.72 + k * 0.6); m = TUCHB if k % 2 else TUCHA
        o.append(netz([(x + a, Dp / 2 + b, c) for a in (-0.3, 0.3) for b, c in ((0.16, 4.3), (0.75, 4.05), (1.2, 3.55), (1.2, 3.3), (1.1, 3.55), (0.7, 3.95), (0.16, 4.18))],
                      [(q, q + 1, q + 8, q + 7) for q in range(6)] + [(6, 0, 7, 13), (0, 1, 2, 4, 5, 6), (2, 3, 4), (7, 8, 9, 11, 12, 13), (9, 10, 11)], [m]))
# Neon innen, Jackpot-Tafel hinten (Zahl kommt aus halle.gd)
o += [box((W - 1.4, 0.08, 0.08), (0, -Dp / 2 + 0.36, 4.35), NEONP)] + [box((0.08, Dp - 1.4, 0.08), (s * (W / 2 - 0.36), 0, 4.35), NEONB) for s in (-1, 1)]
o += [form(schildform(4.0, 1.5), 0.14, (-3.2, -Dp / 2 + 0.33, 3.75), GOLD), form(schildform(3.9, 1.3), 0.2, (-3.2, -Dp / 2 + 0.35, 3.75), DUNKEL)]
halle = join(o, "Halle")

# ---------------------------------------------------------------- Holz-Bandit: runder Musikbox-Kasten, jeder in seiner Farbe
def automat(nr, m):
    def umriss(b, h):  # unten gerade, oben Halbkreis
        return [(-b, 0), (b, 0), (b, h - b)] + [(cos(pi * k / 8) * b, h - b + sin(pi * k / 8) * b) for k in range(1, 8)] + [(-b, h - b)]
    a = [form(umriss(0.63, 2.62), 0.8, (0, -0.05, 0), GOLD), form(umriss(0.55, 2.52), 0.84, (0, -0.05, 0), m),
         dreh([(0.72, 0), (0.72, 0.16), (0.6, 0.24), (0.6, 0.95), (0.74, 1.05), (0.7, 1.16)], lambda q, b: GOLD if q in (0, 4) else m, 12, (0, 0, 0), 0.94, 0.7, 5.0),
         box((1.0, 0.06, 0.62), (0, 0.36, 1.55), SCHWARZ), box((1.1, 0.09, 0.09), (0, 0.37, 1.9), GOLD, 0.02), box((1.1, 0.09, 0.09), (0, 0.37, 1.2), GOLD, 0.02),
         form(schildform(0.72, 0.3), 0.09, (0, 0.38, 2.18), SCHWARZ),
         form(schildform(1.12, 0.34), 0.1, (0, 0.58, 1.04), GOLD, 'XY'), form(schildform(1.04, 0.27), 0.12, (0, 0.585, 1.045), MET, 'XY'),  # Ablage mit den drei Einsatz-Knöpfen (eigene Teile, halle.gd)
         form(schildform(1.0, 0.36), 0.1, (0, 0.46, 0.76), GOLD), form(schildform(0.92, 0.29), 0.14, (0, 0.46, 0.76), SCHWARZ),  # Anzeige: Einsatz
         form(schildform(0.62, 0.2), 0.36, (0, 0.52, 0.24), GOLD, 'XY'), form(schildform(0.5, 0.12), 0.38, (0, 0.52, 0.255), SCHWARZ, 'XY'),  # Münzschale
         cyl(0.15, 0.1, (-0.62, 0, 1.15), GOLD, 10, rot=(0, pi / 2, 0)),
         form(stern(0.24), 0.12, (0, -0.05, 2.82), GOLD)]
    a += birnen([(cos(pi * k / 6) * 0.59, 0.36, 1.99 + sin(pi * k / 6) * 0.57) for k in range(7)], LICHT, 0.06)
    return join(a, "Automat%d" % nr)
automaten = [automat(i, m) for i, m in enumerate((ROT, BLAU, GRUEND, LILA))]
hebel = join([cyl(0.045, 0.72, (0, 0, 0.36), MET, 8), dreh([(0.05, 0), (0.14, 0.06), (0.17, 0.17), (0.13, 0.28), (0.04, 0.33)], ROT, 10, (0, 0, 0.66)), cyl(0.075, 0.05, (0, 0, 0.65), GOLD, 10), cyl(0.13, 0.12, (0, 0, 0.0), GOLD, 10, rot=(0, pi / 2, 0))], "Hebel")

# ---------------------------------------------------------------- Zum Anfassen: Knöpfe, Chips, Pfeile, Stapel, Tafeln
GRAU = mat("KnopfGrau", (0.95, 0.9, 0.8))
extra = []
for i, m in enumerate((GRUEN, GOLD, ROT)):
    k = [dreh([(0.115, 0), (0.115, 0.05), (0.09, 0.085), (0.0, 0.09)], m, 12, deckel=False)]
    k += [cyl(0.03, 0.03, ((j - i / 2) * 0.062, 0, 0.09), GRAU, 10) for j in range(i + 1)]  # ein, zwei, drei Punkte
    extra.append(join(k, "Knopf%d" % i))
    c = []
    for j in range([2, 4, 7][i]):
        x, y = 0.006 * sin(j * 2.3), 0.006 * cos(j * 3.1)
        c += [cyl(0.105, 0.032, (x, y, 0.018 + j * 0.036), m, 12), cyl(0.085, 0.036, (x, y, 0.018 + j * 0.036), GRAU, 12), cyl(0.06, 0.039, (x, y, 0.018 + j * 0.036), m, 12)]
    extra.append(join(c, "Chips%d" % i))
def pfeil(hoch, m, name):
    q = 1 if hoch else -1
    f = [(0, 0.24), (0.24, -0.01), (0.1, -0.01), (0.1, -0.22), (-0.1, -0.22), (-0.1, -0.01), (-0.24, -0.01)]
    g = [(0, 0.31), (0.33, -0.05), (0.15, -0.05), (0.15, -0.27), (-0.15, -0.27), (-0.15, -0.05), (-0.33, -0.05)]
    u = [form([(x, z * q) for x, z in g][::q], 0.07, (0, 0, 0.45), GOLD, mitte=(0, 0.02 * q)), form([(x, z * q) for x, z in f][::q], 0.12, (0, 0, 0.45), m, mitte=(0, 0.02 * q)), cyl(0.035, 0.24, (0, 0, 0.12), GOLD, 8), dreh([(0.15, 0), (0.14, 0.03), (0.05, 0.05)], GOLD, 10)]
    return join(u, name)
extra += [pfeil(True, GRUEN, "PfeilHoch"), pfeil(False, ROT, "PfeilTief")]
def lagekarte(z, w, m):
    pts = [(x * cos(w) - y * sin(w), x * sin(w) + y * cos(w)) for x, y in [(sx * (0.17 - 0.04) + cos(a) * 0.04, sy * (0.24 - 0.04) + sin(a) * 0.04) for sx, sy, a0 in ((1, 1, 0), (-1, 1, 1), (-1, -1, 2), (1, -1, 3)) for a in (a0 * pi / 2, a0 * pi / 2 + pi / 4, a0 * pi / 2 + pi / 2)]]
    return form(pts, 0.022, (0, 0, z), m, 'XY')
extra.append(join([lagekarte(0.012 + k * 0.024, 0.05 * sin(k * 2.1), KOKOSIN if k % 2 else ROT) for k in range(9)] + [form(stern(0.1), 0.01, (0, 0, 0.222), GOLD, 'XY')], "KartenStapel"))
# kleine Tafel auf dem Tisch, nach hinten gelehnt; Schrift kommt aus halle.gd
extra.append(join([form(schildform(1.0, 0.42), 0.05, (0, 0, 0.25), GOLD), form(schildform(0.92, 0.34), 0.08, (0, 0, 0.25), DUNKEL)] + [box((0.07, 0.2, 0.07), (s * 0.3, 0, 0.03), GOLD, 0.02) for s in (-1, 1)], "TischTafel"))
# Gewinn-Tafel an der Rückwand: sechs Felder, Bilder und Zahlen kommen aus halle.gd
gt = [form(schildform(1.0, 2.7), 0.1, (0, 0, 0), GOLD), form(schildform(0.94, 2.56), 0.14, (0, 0, 0), DUNKEL)]
gt += [form(schildform(1.25, 0.31), 0.17, (0, 0, 0.76 - k * 0.345), CREME if k else GOLD) for k in range(6)]
extra.append(join(gt, "GewinnTafel"))
extra.append(join([cyl(0.075, 0.025, (0, 0, 0), GOLD, 10), cyl(0.05, 0.032, (0, 0, 0), LICHT, 10)], "HallenMuenze"))

# ---------------------------------------------------------------- Runder Spieltisch: Filz, Goldrand, gedrehte Beine (2.6 x 1.5)
def oval(b, t):
    return kreis(b / 2, t / 2, 18, 3.2)
t = [form(oval(2.6, 1.5), 0.13, (0, 0, 1.0), WD, 'XY'), form(oval(2.36, 1.28), 0.04, (0, 0, 1.075), FILZ, 'XY'), form(oval(2.68, 1.58), 0.06, (0, 0, 0.95), GOLD, 'XY'), form(oval(2.3, 1.2), 0.26, (0, 0, 0.8), TUCHA, 'XY')]
for sx in (-1, 1):
    for sy in (-1, 1):
        t.append(dreh([(0.12, 0), (0.07, 0.14), (0.14, 0.4), (0.06, 0.62), (0.12, 0.72)], WM, 7, (sx * 0.86, sy * 0.36, 0), deckel=False))
tisch = join(t, "Spieltisch")
schale = join([dreh([(0.24, 0), (0.23, 0.12), (0.16, 0.21), (0.05, 0.245)], KOKOS, 10), cyl(0.235, 0.02, (0, 0, 0.005), KOKOSIN, 10)], "Schale")
# Hängendes Schild: Brett mit runden Enden an zwei Seilen, Schrift vorne bei y = 0.08
haenge = join([form(schildform(2.2, 0.56), 0.05, (0, 0, 0), GOLD), form(schildform(2.15, 0.46), 0.08, (0, 0.01, 0), DUNKEL)] + [rohr([(s * 0.9, 0, 0.26), (s * 0.9, 0, 2.05)], 0.03, GOLD, 5) for s in (-1, 1)], "HaengeSchild")
def karte_form(b, h, r=0.07):
    return [(sx * (b / 2 - r) + cos(w) * r, sz * (h / 2 - r) + sin(w) * r) for sx, sz, a in ((1, 1, 0), (-1, 1, 1), (-1, -1, 2), (1, -1, 3)) for w in (a * pi / 2, a * pi / 2 + pi / 4, a * pi / 2 + pi / 2)]
karte = join([form(karte_form(0.6, 0.85), 0.03, (0, 0, 0), KOKOSIN), form(karte_form(0.64, 0.89), 0.02, (0, 0, 0), ROT)], "Spielkarte")
fliege = join([form([(0, 0.02), (s * 0.2, 0.1), (s * 0.23, 0), (s * 0.2, -0.1), (0, -0.02)], 0.07, (0, 0, 0), ROT) for s in (-1, 1)] + [ico(0.05, (0, 0.02, 0), GOLD)], "Fliege")

if HARMLOS:
    zahl = join([form(kreis(0.42, n=20), 0.05, (0, 0, 0), GOLD), form(kreis(0.37, n=20), 0.08, (0, 0, 0), KOKOSIN)], "Zahl")  # runde Holzscheibe für die Zahl
    stapel = join([box((0.34, 0.26, 0.03), (0.02 * sin(k * 2.1), 0.02 * cos(k * 3.1), 0.02 + k * 0.034), GOLD if k % 2 else WM, 0.008) for k in range(6)], "Stapel")  # Holzbrettchen, keine runden Scheiben: die sähen aus wie Jetons
    regeln = join([form(schildform(1.3, 2.5), 0.1, (0, 0, 0), GOLD), form(schildform(1.2, 2.36), 0.14, (0, 0, 0), DUNKEL)], "Regeln")
    alle = [halle, tisch, zahl, stapel, regeln]
    weg = {"Zahl": "Spielkarte", "Stapel": "KartenStapel", "Regeln": "GewinnTafel"}
    for x in [karte] + extra: x.name = x.name + "Alt"
    for x in alle: x.name = weg.get(x.name, x.name)
    print([x.name for x in alle])
    export(os.path.join(M, "harmlos_halle.glb"), alle)
    os.makedirs(os.path.join(I, "harmlos"), exist_ok=True)
    render_icon(os.path.join(I, "harmlos", "st_halle.png"), [halle], 128, cam_dir=(1.0, 1.7, 0.9))
    sys.exit()

alle = [halle] + automaten + [hebel, tisch, schale, haenge, karte, fliege] + extra
for x in alle: print("%-14s %5d Dreiecke" % (x.name, dreiecke(x)))
export(os.path.join(M, "halle.glb"), alle)
vorschau("Halle", [halle], ((0.5, 1.7, 0.45), (-1.1, -1.5, 0.5)), 600)
vorschau("HalleInnen", automaten[:1] + [tisch], ((0.6, 1.7, 0.6),))
for e in extra: vorschau(e.name, [e], ((0.5, 1.7, 0.8),))
if os.environ.get("ICONS"):
    render_icon(os.path.join(I, "st_halle.png"), [halle], 128, cam_dir=(1.0, 1.7, 0.9))
    render_icon(os.path.join(I, "automat.png"), automaten[:1], 128, cam_dir=(1.0, 1.6, 0.7))
