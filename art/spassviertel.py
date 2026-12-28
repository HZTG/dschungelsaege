# Spaß-Viertel (Update 149): Taverne, Ruhmeshalle, Glücksrad, Trophäen, Wettbewerb, Rangliste, Skulpturen-Park, Foto-Wand,
# Holzfäller-Duell, Wetter-Wette, Wunschbrunnen und Bühnen-Podeste. Jeder Ort mit eigener Form, eigener Farbe, großem Zeichen.
# -> models/spassviertel.glb. Blender: z oben, Vorderseite +Y (Godot -Z). Maße und Drehpunkte wie in den .gd-Modulen.
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from spass_kit import *
reset()
from bau_kit import bogen, laterne
D = os.path.dirname(os.path.abspath(__file__))
WD = mat("WoodDark", (0.44, 0.26, 0.15)); WM = mat("WoodMid", (0.72, 0.47, 0.27)); WL = mat("WoodLight", (0.95, 0.7, 0.42)); GLATT = mat("StielHolz", (0.6, 0.36, 0.2))
CREME = mat("PutzCreme", (1.0, 0.92, 0.74)); STEIN = mat("StoneHell", (0.86, 0.82, 0.76)); STEIND = mat("StoneDark", (0.62, 0.6, 0.62)); EISEN = mat("MetalEisen", (0.36, 0.36, 0.42), 0.3, 0.5)
GOLD = mat("PutzGold", (1.0, 0.76, 0.2)); SILBER = mat("PutzSilber", (0.86, 0.89, 0.95)); BRONZE = mat("PutzBronze", (0.86, 0.5, 0.26)); ROT = mat("LackRot", (0.93, 0.22, 0.2)); BLAU = mat("LackBlau", (0.22, 0.46, 0.92)); GRUEN = mat("LackGruen", (0.26, 0.7, 0.3))
WEISS = mat("LackWeiss", (1.0, 0.97, 0.9)); SCHWARZ = mat("LackSchwarz", (0.1, 0.08, 0.1)); LAUB = mat("Leaf", (0.36, 0.74, 0.28)); PAP = mat("PaperCream", (0.98, 0.92, 0.76))
LICHT = mat("Lichterkette", (1.0, 0.85, 0.5), emit=(1.0, 0.7, 0.3)); FEN = mat("WindowGlow", (1.0, 0.85, 0.5), emit=(0.7, 0.45, 0.12)); GLUT = mat("Glut", (1.0, 0.38, 0.06), emit=(0.42, 0.11, 0.01)); SEIL = mat("Strick", (0.86, 0.72, 0.48))
teile = []


def fertig(objs, name, dirs=None):
    o = join(objs, name); teile.append(o)
    print("%-16s %5d Dreiecke" % (name, dreiecke(o)))
    for x in teile: x.hide_render = x is not o
    vorschau(name, [o], *([dirs] if dirs else [])); return o


# ================================================================ Taverne "Zum Dicken Stamm": krummes Fachwerkhaus mit Riesen-Bierkrug als Eckturm
BIER = mat("BierLicht", (1.0, 0.62, 0.08), emit=(0.45, 0.2, 0.0)); BIERH = mat("BierLichtHell", (1.0, 0.76, 0.22), emit=(0.5, 0.28, 0.02)); SCHAUM = mat("PutzSchaum", (1.0, 0.98, 0.92)); KRUG = mat("PutzKrug", (1.0, 0.86, 0.5))
HARMLOS = bool(os.environ.get("HARMLOS"))  # HARMLOS=1 ICONS=1 python art/spassviertel.py: nur das Taverne-Bild für Steam mit Himbeer-Limo (im Spiel färbt plattform.stoff())
if HARMLOS: BIER = mat("LimoLicht", (0.95, 0.16, 0.3), emit=(0.3, 0.04, 0.08)); BIERH = mat("LimoLichtHell", (1.0, 0.36, 0.46), emit=(0.3, 0.08, 0.12)); SCHAUM = mat("PutzLimo", (1.0, 0.5, 0.58))
MOOSD = mat("RoofMoos", (0.4, 0.72, 0.3)); MOOSH = mat("RoofMoosHell", (0.62, 0.86, 0.36))
t = [kasten([(0, 0), (0, 0.3), (0.1, 0.42)], 7.7, 5.9, STEIND, n=20, eck=12), kasten([(0, 0.4), (0.12, 2.85)], 7.0, 5.0, STEIN, n=20, eck=14)]
import random
rnd = random.Random(4)
for k in range(18):  # einzelne vorstehende Feldsteine
    if k % 3 == 0: p = (rnd.choice((-1, 1)) * 3.45, rnd.uniform(-1.9, 1.9)); g = (0.16, rnd.uniform(0.45, 0.75))
    else: p = (rnd.uniform(1.6, 3.0) * (1 if k % 2 else -1), 2.45 if k % 3 == 1 else -2.45); g = (rnd.uniform(0.45, 0.75), 0.16)
    t.append(box((*g, rnd.uniform(0.26, 0.4)), (*p, rnd.uniform(0.7, 2.4)), STEIND if k % 2 else STEIN, taper=(0.85, 0.85)))
for x in (-3.4, -1.7, 0.0, 1.7, 3.4):
    t.append(box((0.3, 6.1, 0.3), (x, 0, 2.95), WD))
t.append(kasten([(0.05, 3.05), (0, 5.05)], 7.6, 5.7, CREME, n=20, eck=16))
PROF = [(4.45, 4.35), (3.25, 5.55), (1.7, 7.3), (0.0, 9.2)]
STAT = [(-3.55, 1.06, 0.35), (-2.0, 1.0, 0.0), (0.0, 0.98, -0.12), (2.0, 1.0, 0.0), (3.55, 1.06, 0.35)]
dach = kurvdach(PROF, STAT, MOOSD, MOOSH, WD, 2, 0.2, 5)
t += schieb(dach, (0, 0, 0), (0, 0, pi / 2))
for s in (-1, 1):  # Giebel und Fachwerk vorn und hinten
    y = s * 2.85
    t.append(form([(-3.5, 4.95), (3.5, 4.95), (3.25, 5.4), (1.65, 7.2), (0, 9.05), (-1.65, 7.2), (-3.25, 5.4)], 0.2, (0, s * 2.72, 0), CREME))
    t += [box((7.7, 0.16, 0.3), (0, y, 3.1), WD), box((7.4, 0.16, 0.28), (0, y, 5.05), WD), box((3.9, 0.14, 0.2), (0, y, 6.9), WD), box((0.24, 0.14, 1.6), (0, y, 7.8), WD)]
    for x in (-3.6, -2.1, 2.1, 3.6, -0.75, 0.75):
        t.append(box((0.24, 0.16, 1.9), (x, y, 4.05), WD))
    for q in (-1, 1):
        t += [box((0.2, 0.13, 1.95), (q * 2.85, y, 4.05), WD, rot=(0, q * 0.7, 0)), box((0.2, 0.13, 2.0), (q * 1.85, y, 6.0), WD, rot=(0, -q * 0.62, 0))]
        t.append(box((0.16, 0.24, 1.9), (s * 3.82, q * 1.5, 4.05), WD))
    t += [box((0.16, 5.6, 0.28), (s * 3.82, 0, 3.1), WD), box((0.14, 0.2, 2.0), (s * 3.82, 2.1, 4.05), WD, rot=(0.65, 0, 0)), box((0.14, 0.2, 2.0), (s * 3.82, -2.1, 4.05), WD, rot=(-0.65, 0, 0))]
    t += bogenfenster(0.9, 1.15, WD, FEN, (s * 3.86, 0, 4.1), -s * pi / 2)
t += bogenfenster(0.95, 1.25, WD, FEN, (1.4, 2.88, 4.1)) + bogenfenster(0.95, 1.25, WD, FEN, (-1.4, 2.88, 4.1)) + bogenfenster(1.2, 1.3, WD, FEN, (-2.4, 2.5, 1.7)) + bogenfenster(0.95, 1.25, WD, FEN, (0, 2.86, 6.05)) + bogenfenster(1.2, 1.3, WD, FEN, (2.5, 2.5, 1.7)) + bogenfenster(1.0, 1.25, WD, FEN, (0, -2.9, 4.1), pi)
for x in (1.4, -1.4, 0.0):  # Blumenkästen
    z = 3.3 if x else 5.25
    t += [box((1.3, 0.3, 0.24), (x, 3.08, z), WM, taper=(1.1, 1.2))] + [ico(0.17, (x - 0.48 + k * 0.24, 3.1, z + 0.18), (ROT, LAUB)[k % 2]) for k in range(5)]
# Tür ist der Deckel von einem Riesenfass
t += [form(kreis(1.3, n=16), 0.34, (0.0, 2.5, 1.42), STEIND), form(kreis(1.08, n=16), 0.42, (0.0, 2.52, 1.42), WM), box((2.5, 0.8, 0.26), (0, 2.95, 0.42), STEIN, taper=(0.92, 0.9))]
t += [box((0.06, 0.03, 2.0), (x, 2.74, 1.42), WD) for x in (-0.36, 0, 0.36)] + [box((2.02 - abs(z) * 0.5, 0.05, 0.16), (0, 2.75, 1.42 + z), EISEN) for z in (-0.55, 0.55)] + [ico(0.12, (0.62, 2.8, 1.4), GOLD)]
t += laterne(1.45, 2.5, 2.1, EISEN, FEN, 0.4)
# krummer Schornstein
t.append(rohr([(3.6, -1.4, 0.0), (3.75, -1.4, 3.0), (3.95, -1.4, 5.0), (3.6, -1.4, 7.2), (3.75, -1.4, 9.5)], [0.95, 0.72, 0.62, 0.6, 0.55], STEIN, 7))
t += [dreh([(0.6, 0), (0.78, 0.15), (0.78, 0.4), (0.62, 0.5)], STEIND, 8, (3.75, -1.4, 9.4)), dreh([(0.34, 0), (0.26, 0.55)], BRONZE, 7, (3.75, -1.4, 9.85))]
def krumm(p):  # das ganze Haus lehnt sich gemütlich zur Seite
    k = max(0.0, p.z - 2.6)
    return Vector((p.x + 0.012 * k * k + 0.05 * sin(p.z * 1.3) - 0.03 * k, p.y + 0.02 * k, p.z + 0.02 * p.x * min(k, 1.0)))
verbiege(t, krumm)
# Riesen-Bierkrug vor dem Haus: Glas mit Rillen, Schaumkrone, die überläuft
def riesenkrug(kx, ky, k):
    u = [dreh([(1.75, 0.0), (1.7, 0.22), (1.4, 0.3)], STEIND, 14, boden=False), dreh([(1.5, 0.25), (1.55, 0.55), (1.45, 0.75)], KRUG, 16), dreh([(1.4, 0.7), (1.34, 2.6), (1.4, 4.7)], [BIER, BIERH], 16, deckel=False, boden=False),
         dreh([(1.43, 4.6), (1.58, 4.72), (1.58, 5.0), (1.45, 5.12)], KRUG, 16)]
    for i in range(8):  # Glas-Rippen
        a = (i + 0.5) * tau / 8
        u.append(rohr([(cos(a) * r, sin(a) * r, z) for r, z in ((1.44, 0.7), (1.38, 2.6), (1.45, 4.7))], 0.12, KRUG, 5))
    u.append(rohr([(-1.35, 0.1, 4.2), (-1.95, 0.12, 4.15), (-2.15, 0.13, 2.9), (-1.95, 0.12, 1.65), (-1.35, 0.1, 1.5)], [0.25, 0.23, 0.2, 0.23, 0.25], KRUG, 7))
    for x, y, z, r in ((0, 0, 5.45, 1.05), (0.85, 0.45, 5.35, 0.72), (-0.8, 0.55, 5.35, 0.75), (0.1, 0.95, 5.3, 0.72), (-0.5, -0.8, 5.35, 0.7), (0.7, -0.7, 5.35, 0.66), (0.95, 1.12, 4.7, 0.42), (-0.25, 1.48, 4.75, 0.45), (-0.2, 1.5, 4.2, 0.3), (-1.2, 0.85, 4.8, 0.36)):
        u.append(ico(r, (x, y, z), SCHAUM, 2 if r > 0.8 else 1, (1, 1, 0.75)))
    u += [ico(r, (cos(a) * 1.38, sin(a) * 1.38, z), SCHAUM, 1) for a, z, r in ((1.2, 1.5, 0.12), (1.9, 2.3, 0.1), (0.9, 3.0, 0.13), (2.3, 3.5, 0.1), (1.5, 3.9, 0.12))]
    return schieb(u, (kx, ky, 0), (0, 0, 0), k)
fertig(t, "Taverne")
fertig(riesenkrug(0, 0, 0.86), "TavRiesenkrug")

# Biergarten
rnd = random.Random(2)
b = [box((10.0 - rnd.choice((0, 0.12, 0.25)), 0.46, 0.06), (0, -4.0 + k * 0.471, 0.03), (WM, WL, WM, GLATT)[k % 4]) for k in range(18)]
fertig(b, "TavBoden")
b = [kasten([(0.06, 0), (0.06, 0.12), (0.12, 0.16), (0.02, 0.6), (0.1, 1.04), (0.0, 1.08), (0.0, 1.18)], 3.8, 0.94, lambda r, k: WD if r in (0, 1) else WL if r > 3 else (WM if k % 2 else GLATT), n=28, eck=7)]
b += [form(schildform(0.92, 0.26), 0.08, (-1.2 + i * 1.2, 0.41, 0.7), WD) for i in range(3)]
b += [rohr([(1.55, 0.05, 1.15), (1.55, 0.05, 1.5), (1.55, 0.3, 1.55), (1.55, 0.32, 1.42)], 0.06, GOLD, 6), rohr([(1.45, 0.05, 1.5), (1.65, 0.05, 1.72)], 0.04, WD, 5)]
fertig(b, "TavTheke")
def krug(x, y, z, g=1.0):
    return [dreh([(0.07 * g, 0), (0.085 * g, 0.16 * g)], BIER, 7, (x, y, z)), ico(0.085 * g, (x, y, z + 0.175 * g), SCHAUM, 1, (1, 1, 0.7)), rohr([(x + 0.07 * g, y, z + 0.14 * g), (x + 0.15 * g, y, z + 0.12 * g), (x + 0.14 * g, y, z + 0.05 * g), (x + 0.07 * g, y, z + 0.03 * g)], 0.018 * g, KRUG, 4)]
b = [dreh([(0.3, 0), (0.42, 0.3), (0.42, 0.72), (0.32, 1.04)], [WM, GLATT], 12), dreh([(0.4, 0.2), (0.435, 0.3)], EISEN, 12, deckel=False, boden=False), dreh([(0.435, 0.72), (0.4, 0.84)], EISEN, 12, deckel=False, boden=False), dreh([(0.6, 1.04), (0.62, 1.11)], WL, 12)]
b += krug(0.2, 0.1, 1.11) + krug(-0.22, 0.16, 1.11) + krug(-0.02, -0.26, 1.11)
fertig(b, "TavTisch")
fertig(krug(0, 0, 0), "TavKrug")
b = [kasten([(0.0, 0), (0.0, 0.14), (0.06, 0.16), (0.0, 0.24)], 2.0, 1.6, lambda r, k: ROT if r == 0 and k % 2 else WL if r > 1 else GOLD, n=20, eck=3.5)] + birnen([(x * 1.0, y * 1.0, 0.2) for x, y in kreis(0.99, 0.79, 10, 3.5, 0.3)], LICHT, 0.07)
fertig(b, "TavBuehne")
b = [rohr([(0, 0, 0), (0.02, 0, 1.4), (-0.02, 0, 2.55)], [0.13, 0.09, 0.08], GLATT, 6), dreh([(0.2, 0), (0.24, 0.05), (0.14, 0.12)], EISEN, 6, (0, 0, 2.52)), dreh([(0.12, 0), (0.19, 0.2), (0.15, 0.36)], FEN, 6, (0, 0, 2.62)), dreh([(0.26, 0), (0.1, 0.2), (0.03, 0.34)], EISEN, 6, (0, 0, 2.96))]
fertig(b, "TavLampe")
b = []
for s in (-1, 1):  # Tor zum Biergarten: Fässer, geschwungene Pfosten, Schild
    b += [dreh([(0.3, 0), (0.4, 0.3), (0.4, 0.55), (0.3, 0.85)], [WM, GLATT], 10, (s * 2.45, 0, 0)), dreh([(0.405, 0.24), (0.42, 0.34)], EISEN, 10, (s * 2.45, 0, 0), deckel=False, boden=False), rohr([(s * 2.45, 0, 0.8), (s * 2.52, 0, 1.8), (s * 2.35, 0, 2.7), (s * 2.0, 0, 3.05)], [0.13, 0.11, 0.1, 0.09], WD, 6)]
b += [form([(-2.35, 2.42), (2.35, 2.42), (2.5, 2.72), (2.35, 3.02), (1.2, 3.12), (0, 3.18), (-1.2, 3.12), (-2.35, 3.02), (-2.5, 2.72)], 0.1, (0, 0, 0), WD), box((4.5, 0.05, 0.5), (0, 0.06, 2.74), WL, 0.02)]
b += krug(-0.45, 0, 3.1, 2.6) + krug(0.45, 0, 3.1, 2.6)
fertig(b, "TavTor")

# ================================================================ gemeinsame Kleinteile
def bonbon(x, y, z0, z1, m1, m2, r=0.13, kugel=GOLD):
    """Gestreifter Pfosten mit Goldkugel"""
    n = max(3, round((z1 - z0) / 0.4))
    return [dreh([(r, i * (z1 - z0) / n) for i in range(n + 1)], lambda q, k: m1 if q % 2 else m2, 8, (x, y, z0)), dreh([(r * 1.7, 0), (r * 1.5, 0.14), (r, 0.2)], EISEN, 8, (x, y, z0), boden=False), ico(r * 1.6, (x, y, z1 + r), kugel, 1)]
def punkte(rx, rz, n, y, m, r, mitte):
    return birnen([(mitte[0] + a, y, mitte[1] + b) for a, b in kreis(rx, rz, n)], m, r)
def lorbeer(r, loc, m):
    o = []
    for s in (-1, 1):
        for k in range(7):
            w = -pi / 2 + s * (0.3 + k * 0.38)
            p = (loc[0] + cos(w) * r, loc[1], loc[2] + sin(w) * r)
            o += schieb([form([(0, -0.3 * r), (0.11 * r, 0), (0, 0.32 * r), (-0.11 * r, 0)], 0.08, (0, 0, 0), m)], p, (0, -(w + s * pi / 2 - pi / 2) + s * 0.45 * (1 if k % 2 else -1), 0))
    return o
def cup(k, loc, m, m2):
    """Pokal mit zwei Henkeln, etwa 1.35 hoch bei k = 1"""
    o = [dreh([(0.36, 0), (0.36, 0.14), (0.12, 0.24), (0.1, 0.42), (0.34, 0.56), (0.5, 0.85), (0.55, 1.25), (0.62, 1.32), (0.5, 1.3), (0.3, 1.0)], lambda q, b: m2 if q == 0 else m, 12)]
    for s in (-1, 1): o.append(rohr([(s * 0.5, 0, 1.18), (s * 0.82, 0, 1.2), (s * 0.86, 0, 0.92), (s * 0.62, 0, 0.72), (s * 0.42, 0, 0.7)], 0.06, m, 5))
    return schieb(o, loc, (0, 0, 0), k)
def axt(lang, stiel, blatt_m, schneide=SILBER):
    """Holzfäller-Axt, Mitte im Ursprung, Klinge oben nach +x"""
    h = lang / 2
    return [rohr([(0.05, 0, -h), (-0.02, 0, -h * 0.3), (0, 0, h)], [lang * 0.035, lang * 0.028, lang * 0.028], stiel, 6), form([(-0.08 * lang, h * 0.98), (-0.08 * lang, h * 0.68), (0.1 * lang, h * 0.7), (0.25 * lang, h * 0.5), (0.25 * lang, h * 1.16), (0.1 * lang, h * 0.96)], lang * 0.07, (0, 0, 0), blatt_m),
            form([(0.24 * lang, h * 0.5), (0.31 * lang, h * 0.66), (0.33 * lang, h * 0.83), (0.31 * lang, h * 1.0), (0.24 * lang, h * 1.16)], lang * 0.04, (0, 0, 0), schneide)]

# ================================================================ Glücksrad: Jahrmarkt-Gestell mit Lichterkranz und Hufeisen (Rad selbst: spiel.glb)
LILA = mat("LackLila", (0.56, 0.32, 0.86)); PINK = mat("LackPink", (0.98, 0.36, 0.62)); TUERK = mat("LackTuerkis", (0.16, 0.74, 0.74)); ORANGE = mat("LackOrange", (1.0, 0.54, 0.14))
t = [kasten([(0, 0), (0, 0.14), (0.12, 0.18), (0.12, 0.34), (0.02, 0.4)], 2.9, 1.9, lambda q, k: GOLD if q in (0, 3, 4) else (PINK if k % 2 else WEISS), n=20, eck=3.2)]
for s in (-1, 1):
    n = 9; a, b = Vector((s * 1.15, 0.05, 0.36)), Vector((s * 0.16, 0.3, 3.7))
    t += [rohr([a.lerp(b, i / n), a.lerp(b, (i + 1) / n)], 0.13, WEISS if i % 2 else PINK, 7, deckel=False) for i in range(n)]
t += [cyl(0.2, 0.75, (0, 0.45, 3.6), GOLD, 10, rot=(pi / 2, 0, 0)), form(kreis(1.86, n=20), 0.12, (0, 0.46, 3.6), GOLD), form(kreis(1.74, n=20), 0.2, (0, 0.48, 3.6), LILA)]
t += punkte(1.6, 1.6, 14, 0.62, LICHT, 0.09, (0, 3.6))
for k in range(10):  # Strahlen ringsum
    w = k * tau / 10 + pi / 10; c, s = cos(w), sin(w)
    if s < 0.93: t.append(form([(c * 1.8 - s * 0.26, 3.6 + s * 1.8 + c * 0.26), (c * 1.8 + s * 0.26, 3.6 + s * 1.8 - c * 0.26), (c * 2.3, 3.6 + s * 2.3)], 0.1, (0, 0.44, 0), (TUERK, ORANGE)[k % 2]))
hu = [(cos(w) * 0.5, 0.48, 6.0 + sin(w) * 0.55) for w in [pi / 2 + pi * (0.2 + 1.6 * k / 9) for k in range(10)]]
t += [rohr(hu, 0.15, GOLD, 6)] + [ico(0.06, (x, 0.64, z), EISEN) for x, y, z in hu[1:-1:2]]
fertig(t, "RadGestell")

# ================================================================ Trophäen: runde Bühne mit rotem Samtvorhang und Riesen-Pokal
SAMT = mat("TuchSamt", (0.9, 0.14, 0.26)); SAMTD = mat("TuchSamtDunkel", (0.62, 0.08, 0.2))
t = [kasten([(0, 0), (0, 0.16), (0.14, 0.22), (0.14, 0.8), (0, 0.88), (0, 1.045)], 6.2, 2.4, lambda q, k: GOLD if q in (0, 1, 3, 4) else (SAMT if k % 2 else SAMTD), n=28, eck=6)]
n = 24; v = []; f = []; w = []
for i in range(n + 1):  # Vorhang in Falten, oben rund
    x = -2.8 + 5.6 * i / n; y = -1.0 + (0.08 if i % 2 else -0.06); z = 3.15 + 0.75 * math.sqrt(max(0, 1 - (x / 2.85) ** 2))
    v += [(x, y, 1.0), (x, y, z), (x, y - 0.1, 1.0), (x, y - 0.1, z)]
for i in range(n):
    a = i * 4; f += [(a, a + 4, a + 5, a + 1), (a + 2, a + 3, a + 7, a + 6), (a + 1, a + 5, a + 7, a + 3)]; w += [i % 2] * 3
t.append(netz(v, f, [SAMT, SAMTD], w))
t.append(rohr([(-2.85, -1.0, 3.1)] + [(-cos(pi * k / 10) * 2.87, -1.0, 3.15 + sin(pi * k / 10) * 0.8) for k in range(11)] + [(2.85, -1.0, 3.1)], 0.13, GOLD, 6))
for k in range(5):  # Volant mit Quasten
    x = -2.2 + k * 1.1
    t += [form([(x - 0.52, 0.42), (x + 0.52, 0.42), (x + 0.36, 0.05), (x, -0.1), (x - 0.36, 0.05)], 0.08, (0, -0.86, 3.0 + 0.55 * (1 - abs(k - 2) / 2.6)), GOLD if k % 2 else SAMT)]
for s in (-1, 1):
    t += [dreh([(0.24, 0), (0.24, 0.2), (0.14, 0.3), (0.16, 1.2), (0.12, 2.1), (0.24, 2.3)], lambda q, k: GOLD if q in (0, 1, 4) or k % 2 else WEISS, 10, (s * 2.88, -1.0, 1.0), boden=False), ico(0.2, (s * 2.88, -1.0, 3.45), GOLD)]
t += cup(1.15, (0, -1.0, 3.95), GOLD, SAMTD) + [form(stern(0.27), 0.1, (0, -0.44, 5.05), ROT)]
fertig(t, "Trophaeen")

# ================================================================ Ruhmeshalle: weiß-goldener Tempel mit blauem Tonnendach, Sonnenkranz und Lorbeer
MARMOR = mat("PutzMarmor", (1.0, 0.98, 0.92)); MARMD = mat("StoneBlau", (0.62, 0.7, 0.9)); NACHT = mat("LackKoenigsblau", (0.2, 0.34, 0.86)); NACHTD = mat("LackKoenigsblauD", (0.14, 0.24, 0.66)); LAEUFER = mat("TuchLaeufer", (0.86, 0.18, 0.24))
t = [box((8.4, 5.2, 0.16), (0, 0, 0.08), MARMD, 0.03), box((8.0, 4.8, 0.16), (0, 0, 0.24), MARMOR, 0.03), box((3.0, 0.5, 0.16), (0, 2.72, 0.08), MARMOR, 0.03)]
t += [box((7.6, 0.3, 3.4), (0, -2.2, 2.0), MARMOR), box((7.7, 0.38, 0.4), (0, -2.2, 0.52), NACHT, 0.04), box((7.7, 0.4, 0.14), (0, -2.2, 3.62), GOLD, 0.03)]
for s in (-1, 1):
    t += [box((0.3, 1.8, 3.4), (s * 3.8, -1.3, 2.0), MARMOR), box((0.38, 1.86, 0.4), (s * 3.8, -1.3, 0.52), NACHT, 0.04), box((0.4, 1.86, 0.14), (s * 3.8, -1.3, 3.62), GOLD, 0.03), form(stern(0.48), 0.1, (s * 3.97, -1.3, 2.1), GOLD, 'YZ')]
for k in range(3):  # Rückseite: drei blaue Bogenfelder mit Lorbeer
    x = -2.4 + k * 2.4; u = [(-0.85, 1.0), (0.85, 1.0), (0.85, 2.4)] + [(cos(pi * i / 6) * 0.85, 2.4 + sin(pi * i / 6) * 0.85) for i in range(1, 6)] + [(-0.85, 2.4)]
    t += [form(u, 0.08, (x, -2.38, 0), NACHT)] + lorbeer(0.52, (x, -2.44, 2.1), GOLD) + [form(stern(0.28), 0.1, (x, -2.44, 2.1), GOLD)]
for x in (-3.75, -1.9, 1.9, 3.75):  # geriefelte Säulen
    t.append(dreh([(0.38, 0.32), (0.38, 0.5), (0.27, 0.6), (0.29, 1.6), (0.22, 3.2), (0.38, 3.45), (0.38, 3.68)], lambda q, k: GOLD if q in (0, 1, 4, 5) else (MARMOR if k % 2 else MARMD), 12, (x, 2.0, 0), deckel=False, boden=False))
t += [box((8.3, 0.42, 0.36), (0, 2.0, 3.84), MARMOR, 0.03), box((0.36, 4.2, 0.36), (-3.95, -0.1, 3.84), MARMOR), box((0.36, 4.2, 0.36), (3.95, -0.1, 3.84), MARMOR), box((8.1, 0.36, 0.36), (0, -2.2, 3.84), MARMOR), form(schildform(3.6, 0.42), 0.06, (0, 2.19, 3.84), NACHTD)]
def tonne(a, h, y): return [Vector((-cos(pi * k / 12) * a, y, 4.0 + sin(pi * k / 12) * h)) for k in range(13)]
aus, inn = [], []
stat = (-2.6, -1.3, 0.0, 1.3, 2.6); v = []; f = []; w = []
for y in stat: v += tonne(4.45, 2.35, y) + tonne(4.28, 2.18, y)
for q in range(4):
    for k in range(12):
        a, b = q * 26 + k, (q + 1) * 26 + k
        f += [(a, a + 1, b + 1, b), (a + 13, b + 13, b + 14, a + 14)]; w += [(q + k) % 2, 2]
t.append(netz(v, f, [NACHT, NACHTD, MARMOR], w))
for y in (-2.6, 0.0, 2.6): t.append(rohr(tonne(4.4, 2.3, y), 0.15 if y else 0.12, GOLD, 5))
for s in (-1, 1): t.append(rohr([(s * 4.4, -2.7, 4.0), (s * 4.4, 2.7, 4.0)], 0.14, GOLD, 5))
for y in (-2.2, 2.0):  # Giebelfelder mit Sonnenstrahlen
    s = 1 if y > 0 else -1
    t.append(form([(p.x * 0.97, p.z) for p in tonne(4.28, 2.18, 0)], 0.16, (0, y, 0), MARMOR))
    for k in range(9):
        a = pi * (k + 0.5) / 9; r = 1 / math.sqrt((cos(a) / 3.95) ** 2 + (sin(a) / 1.95) ** 2)
        t.append(form([(cos(a - 0.07) * 0.8, 4.05 + sin(a - 0.07) * 0.8), (cos(a - 0.05) * r, 4.05 + sin(a - 0.05) * r), (cos(a + 0.05) * r, 4.05 + sin(a + 0.05) * r), (cos(a + 0.07) * 0.8, 4.05 + sin(a + 0.07) * 0.8)], 0.06, (0, y + s * 0.1, 0), GOLD))
t += [form(kreis(1.0, n=16), 0.1, (0, 2.2, 5.05), GOLD), form(kreis(0.92, n=16), 0.14, (0, 2.22, 5.05), NACHT)] + lorbeer(0.68, (0, 2.33, 5.05), GOLD) + [form(stern(0.42), 0.12, (0, 2.33, 5.05), GOLD)]
t += [dreh([(0.3, 0), (0.12, 0.2), (0.24, 0.45), (0.04, 0.95)], GOLD, 8, (0, y, 6.4)) for y in (-2.5, 2.5)]
for x in (-2.83, 2.83):  # Banner zwischen den Säulen
    t += [rohr([(x - 0.55, 2.12, 3.5), (x + 0.55, 2.12, 3.5)], 0.045, GOLD, 5), form([(-0.42, 0), (0.42, 0), (0.42, -1.2), (0, -1.5), (-0.42, -1.2)], 0.05, (x, 2.12, 3.47), LAEUFER), form(stern(0.24), 0.08, (x, 2.14, 2.9), GOLD)]
for s in (-1, 1):  # Leuchtschalen neben der Treppe
    t += [dreh([(0.24, 0), (0.12, 0.2), (0.1, 0.6), (0.34, 0.85), (0.36, 0.92)], GOLD, 8, (s * 1.8, 2.72, 0)), ico(0.3, (s * 1.8, 2.72, 0.86), GLUT, 1, (1, 1, 0.45))]  # die Flammen sind Teilchen (ruhm.gd)
for i in range(6):  # Sockel der Rekorde
    x = 3.0 - i * 1.2
    t += [dreh([(0.44, 0.32), (0.44, 0.42), (0.32, 0.5), (0.3, 1.1), (0.44, 1.24), (0.44, 1.34)], lambda q, k: GOLD if q in (0, 3, 4) else MARMD, 10, (x, -1.45, 0)), box((0.62, 0.12, 0.4), (x, -1.165, 0.86), GOLD, 0.02), box((1.06, 0.05, 0.74), (x, -1.99, 2.62), NACHT, 0.02), box((0.98, 0.04, 0.66), (x, -1.95, 2.62), PAP)]
t += [dreh([(0.98, 0.32), (0.98, 0.5), (0.78, 0.56), (0.7, 0.92), (0.84, 0.96), (0.84, 1.05)], lambda q, k: GOLD if q in (0, 3, 4) else (NACHT if k % 2 else MARMD), 14, (0, 0.55, 0)), box((1.0, 0.1, 0.32), (0, 1.31, 0.74), NACHTD, 0.02), form(kreis(0.65, 0.5, 8), 0.02, (0, 1.95, 0.332), LAEUFER, 'XY')]
fertig(t, "Ruhmeshalle")

# ================================================================ Rangliste: blaue Tafel mit großer Krone, Pokal-Schrank mit Bogen
HIMMEL = mat("LackHimmel", (0.14, 0.5, 0.88)); HIMMELD = mat("LackHimmelDunkel", (0.08, 0.3, 0.62))
MED = (mat("MedailleGold", (1.0, 0.72, 0.12)), mat("MedailleSilber", (0.78, 0.81, 0.86)), mat("MedailleBronze", (0.78, 0.43, 0.2)))
bo = [(-2.6, 0.55), (2.6, 0.55), (2.6, 3.4), (1.9, 3.55), (1.1, 3.95), (0, 4.15), (-1.1, 3.95), (-1.9, 3.55), (-2.6, 3.4)]
t = [form(bo, 0.05, (0, -0.105, 0), HIMMELD), form(stern(0.8), 0.06, (0, -0.13, 2.3), GOLD), form([(x * 1.03, (z - 2) * 1.05 + 2) for x, z in bo], 0.1, (0, -0.05, 0), GOLD), form(bo, 0.14, (0, -0.02, 0), HIMMEL), box((4.9, 0.1, 2.45), (0, 0.02, 1.98), HIMMELD), box((4.96, 0.08, 0.42), (0, 0.06, 3.06), HIMMELD, 0.02)]
for s in (-1, 1): t += bonbon(s * 2.68, 0, 0, 3.65, HIMMEL, WEISS, 0.15)
for i, m in enumerate(MED): t.append(cyl(0.115, 0.06, (2.22, 0.1, 2.43 - i * 0.28), m, 10, rot=(pi / 2, 0, 0)))
kr = [(-0.75, 0), (0.75, 0), (0.95, 0.85), (0.48, 0.55), (0, 1.05), (-0.48, 0.55), (-0.95, 0.85)]
t += [form(kr, 0.3, (0, 0.05, 3.95), GOLD, mitte=(0, 0.05)), box((1.56, 0.36, 0.2), (0, 0.05, 4.0), HIMMELD, 0.04)] + [ico(0.13, (x, 0.05, 3.98 + z), ROT) for x, z in ((0.95, 0.9), (0, 1.12), (-0.95, 0.9))] + [form(stern(0.2), 0.36, (0, 0.05, 4.32), ROT)]
for s in (-1, 1): t.append(form([(0, 0), (0.85, 0.12), (0.7, -0.08), (0.9, -0.3), (0.05, -0.36)], 0.06, (s * 0, 0.12, 3.86), ROT) if s > 0 else form([(0, 0), (-0.85, 0.12), (-0.7, -0.08), (-0.9, -0.3), (-0.05, -0.36)], 0.06, (0, 0.12, 3.86), ROT))
fertig(t, "RangTafel")
def schrank(b, fach, h, hinten, m, md, tiefe=0.5):
    """offenes Pokal-Regal mit rundem Bogen oben"""
    u = [(-b / 2, 0.1), (b / 2, 0.1), (b / 2, h)] + [(cos(pi * k / 8) * b / 2, h + sin(pi * k / 8) * 0.62) for k in range(1, 8)] + [(-b / 2, h)]
    o = [form(u, 0.06, (0, hinten, 0), md), rohr([(x, hinten + 0.05, z) for x, z in u[2:]], 0.09, GOLD, 5)]
    for z in fach: o.append(box((b + 0.1, tiefe, 0.07), (0, 0, z), m))
    for s in (-1, 1):
        o += [rohr([(s * b / 2, y, 0), (s * b / 2, y, h)], 0.07, m, 6) for y in (hinten + 0.03, tiefe / 2 - 0.08)] + [ico(0.12, (s * b / 2, tiefe / 2 - 0.08, h + 0.06), GOLD)]
    return o
t = schrank(3.0, (0.08, 0.78, 1.48, 2.18), 2.3, -0.22, HIMMEL, HIMMELD, 0.52)
t += [form(schildform(1.8, 0.38), 0.1, (0, 0.3, 2.34), HIMMELD)] + cup(0.42, (0, -0.1, 2.88), GOLD, HIMMELD)
fertig(t, "RangRegal")

# ================================================================ Wochen-Wettbewerb: orange Tafel mit großer Stoppuhr, rundes Siegertreppchen, Pokal-Schrank
OD = mat("LackOrangeDunkel", (0.78, 0.32, 0.08))
bo = [(-1.62, 0.6), (1.62, 0.6), (1.75, 1.75), (1.62, 2.95), (0.9, 3.3), (0, 3.42), (-0.9, 3.3), (-1.62, 2.95), (-1.75, 1.75)]
t = [form([(x * 1.04, (z - 2) * 1.05 + 2) for x, z in bo], 0.12, (0, -0.04, 0), WEISS), form(bo, 0.2, (0, -0.02, 0), ORANGE), box((2.4, 0.06, 0.45), (0, 0.1, 3.0), WL, 0.02)]
for s in (-1, 1): t += bonbon(s * 1.7, 0, 0, 3.3, ORANGE, WEISS, 0.13)
t += [form(kreis(0.68, n=16), 0.3, (0, 0, 4.0), OD), form(kreis(0.55, n=16), 0.36, (0, 0, 4.0), WEISS), box((0.07, 0.04, 0.42), (0, 0.2, 4.18), SCHWARZ), box((0.3, 0.04, 0.07), (-0.13, 0.2, 4.0), ROT), cyl(0.12, 0.24, (0, 0, 4.76), OD, 8), cyl(0.2, 0.1, (0, 0, 4.9), GOLD, 8)]
t += [ico(0.05, (cos(k * pi / 2) * 0.46, 0.19, 4.0 + sin(k * pi / 2) * 0.46), SCHWARZ) for k in range(4)]
t += wimpel((-1.7, 0.16, 3.3), (0, 0.16, 3.62), (ORANGE, WEISS, TUERK), 5, 0.06, 0.24, SEIL)[:0]
fertig(t, "WettBrett")
t = [kasten([(0, 0), (0.03, 0.05)], 4.0, 1.7, SAMT, n=20, eck=5)]
for x, h, m in ((0, 1.0, GOLD), (-1.22, 0.7, SILBER), (1.22, 0.45, BRONZE)):
    t += [kasten([(0.0, 0.03), (0.0, 0.1), (0.07, 0.14), (0.07, h - 0.1), (0, h - 0.05), (0, h + 0.035)], 1.2, 1.2, lambda q, k, m=m: m if q != 2 else (ORANGE if k % 2 else WEISS), (x, 0, 0), 16, 6), box((0.86, 0.05, 0.22), (x, 0.585, h * 0.5), OD, 0.02)]
fertig(t, "Podest")
t = schrank(2.5, (0.08, 0.63, 1.18, 1.73, 2.28), 2.35, -0.21, ORANGE, OD, 0.5) + [form(schildform(1.5, 0.34), 0.1, (0, 0.03, 2.5), WL)] + [form(stern(0.24), 0.1, (0, -0.1, 3.12), GOLD)]
fertig(t, "PokalRegal")

# ================================================================ Skulpturen-Park: mintgrüne Sockel, geschnitzte Totem-Tore, runde Schnitzbank
MINT = mat("PutzMint", (0.5, 0.9, 0.72)); MINTD = mat("PutzMintDunkel", (0.22, 0.62, 0.54)); SCHNITZ = mat("StielSchnitz", (1.0, 0.74, 0.42)); SCHNITZD = mat("StielSchnitzD", (0.72, 0.42, 0.22)); SPAN = mat("StielSpan", (1.0, 0.84, 0.56))
t = [dreh([(0.56, 0), (0.56, 0.13), (0.4, 0.22), (0.37, 0.52), (0.5, 0.64), (0.5, 0.75)], lambda q, k: MINTD if q in (0, 3, 4) else (MINT if k % 2 else WEISS), 12), box((0.5, 0.12, 0.2), (0, 0.41, 0.42), GOLD, 0.02)]
fertig(t, "Sockel")
def totem(x, bemalt, ohr):
    o = [dreh([(0.3, 0), (0.24, 0.2), (0.2, 0.5), (0.3, 0.8), (0.26, 1.3), (0.2, 1.45), (0.33, 1.75), (0.31, 2.25), (0.2, 2.4), (0.24, 2.6), (0.22, 3.1), (0.1, 3.35)], lambda q, k: bemalt if q in (1, 5, 9) else SCHNITZ, 9, (x, 0, 0), phase=pi / 2)]
    for z, r in ((1.95, 0.32), (1.05, 0.29)):  # zwei Gesichter übereinander
        for s in (-1, 1):
            o += [cyl(0.105, 0.08, (x + s * 0.13, r - 0.03, z + 0.1), WEISS, 8, rot=(pi / 2, 0, 0)), cyl(0.05, 0.1, (x + s * 0.12, r - 0.02, z + 0.1), SCHWARZ, 6, rot=(pi / 2, 0, 0)), form(ohr, 0.1, (x + s * r * 0.8, 0, z + 0.32), bemalt)]
        o.append(form([(-0.09, 0.05), (0.09, 0.05), (0, -0.16)], 0.16, (x, r, z - 0.02), ORANGE if ohr[0][1] else SCHNITZD))
    return o
t = totem(-1.6, MINTD, [(-0.09, 0.001), (0.09, 0), (0.05, 0.26), (-0.05, 0.26)]) + totem(1.6, ROT, kreis(0.13, n=7))
t += [form([(-1.95, 2.52), (1.95, 2.52), (2.1, 2.85), (1.95, 3.18), (1.0, 3.34), (0, 3.4), (-1.0, 3.34), (-1.95, 3.18), (-2.1, 2.85)], 0.14, (0, 0.0, 0), SCHNITZD), box((3.3, 0.05, 0.46), (0, 0.08, 2.85), SPAN, 0.01)]
t += schieb([rohr([(0, 0, -0.5), (0, 0, 0.35)], 0.06, SCHNITZD, 6), kasten([(0, 0.25), (0, 0.65)], 0.75, 0.32, SCHNITZ, n=10, eck=4)], (0.1, 0, 3.75), (0, 0.6, 0)) + schieb([rohr([(0, 0, -0.1), (0, 0, 0.35)], 0.07, MINTD, 6), box((0.12, 0.05, 0.5), (0, 0, -0.33), SILBER, taper=(0.8, 1))], (-0.25, 0.12, 3.85), (0, -0.7, 0))
fertig(t, "ParkSchild")
t = [form(kreis(1.1, 0.5, 18, 4), 0.14, (0, 0, 0.85), SPAN, 'XY', SCHNITZD), form(kreis(0.9, 0.36, 12, 4), 0.06, (0, 0, 0.26), SCHNITZ, 'XY')]
for x in (-0.85, 0.85):
    for y in (-0.3, 0.3): t.append(dreh([(0.13, 0), (0.07, 0.12), (0.12, 0.4), (0.07, 0.6), (0.12, 0.79)], SCHNITZD, 6, (x, y, 0), deckel=False))
for i, x in enumerate((-0.7, -0.35, 0.0)): t += schieb([rohr([(0, -0.16, 0), (0, 0.02, 0)], 0.04, (ROT, BLAU, MINTD)[i], 6), box((0.05, 0.24, 0.03), (0, 0.13, 0), SILBER, taper=(1, 1))], (x, 0, 0.95), (0, 0, 0.2 * i))
t += [dreh([(0.55, 0), (0.55, 0.12), (0.42, 0.18), (0.5, 0.3), (0.5, 0.36)], lambda q, k: MINTD if q < 2 else SCHNITZD, 12, (1.6, 0, 0))]
for k in range(9):  # gerollte Hobelspäne
    a = k * 2.4; t.append(rohr([(0.75 + cos(a) * 0.5 + cos(w) * 0.07, 0.75 + sin(a) * 0.25, 0.06 + sin(w) * 0.05) for w in (0, 1.6, 3.2, 4.8)], 0.02, SPAN, 3))
fertig(t, "Schnitzbock")
t = [box((3.2, 0.45, 0.08), (0, 0, 1.0), SCHNITZ, 0.03), form(schildform(2.6, 0.36), 0.06, (0, -0.2, 1.75), SPAN)]
for x in (-1.5, 1.5): t += [dreh([(0.18, 0), (0.1, 0.15), (0.14, 0.6), (0.1, 0.96)], MINTD, 7, (x, 0, 0), deckel=False), rohr([(x, -0.2, 1.0), (x, -0.22, 2.1)], 0.06, SCHNITZD, 6)]
t += schieb(kurvdach([(0.42, 2.0), (0.22, 2.14), (0, 2.38)], [(-1.85, 1.1, 0.14), (0, 1, 0), (1.85, 1.1, 0.14)], MINT, MINTD, SCHNITZD, 1, 0.06), (0, -0.2, 0))
fertig(t, "Vorlagen")
t = [form(kreis(1.0, 0.25, 14, 5), 0.1, (0, 0, 0.48), SCHNITZ, 'XY', SCHNITZD), form(schildform(1.75, 0.42), 0.08, (0, -0.25, 0.82), MINT, rand=MINTD)]
for x in (-0.75, 0.75): t += [rohr([(x, 0.18, 0), (x, 0.1, 0.45)], 0.06, SCHNITZD, 6), rohr([(x, -0.14, 0), (x, -0.2, 0.45), (x, -0.27, 1.0)], 0.06, SCHNITZD, 6)]
fertig(t, "Parkbank")

# ================================================================ Foto-Wand: Kork zwischen Filmstreifen, oben eine riesige gelbe Kamera
GELB = mat("LackGelb", (1.0, 0.8, 0.14)); GELBD = mat("LackGelbDunkel", (0.88, 0.56, 0.08)); KORK = mat("Kork", (0.95, 0.7, 0.44)); LINSE = mat("LichtLinse", (0.3, 0.6, 0.9))
t = [box((4.6, 0.12, 2.4), (0, 0, 1.75), KORK), box((4.7, 0.16, 0.12), (0, 0, 0.5), GELBD, 0.02)]
for s in (-1, 1):
    x = s * 2.45
    t += [box((0.36, 0.14, 3.0), (x, -0.02, 1.5), SCHWARZ, 0.02), dreh([(0.3, 0), (0.26, 0.12), (0.18, 0.2)], GELB, 8, (x, -0.02, 0))] + [box((0.09, 0.17, 0.12), (x + q * 0.11, -0.02, 0.4 + k * 0.29), WEISS) for k in range(9) for q in (-1, 1)]
t += [form([(-2.75, 2.98), (2.75, 2.98), (2.9, 3.24), (2.75, 3.5), (0, 3.58), (-2.75, 3.5), (-2.9, 3.24)], 0.16, (0, -0.02, 0), GELBD), box((3.0, 0.05, 0.44), (0, 0.08, 3.24), WEISS, 0.02), rohr([(-2.4, 0.32, 3.02), (2.4, 0.32, 3.02)], 0.025, EISEN, 4)] + [rohr([(x, 0.0, 3.04), (x, 0.32, 3.02)], 0.025, EISEN, 4) for x in (-2.4, 2.4)]
t += schieb([kasten([(0.0, 0.0), (0, 0.22)], 1.9, 0.62, GELBD, n=16, eck=5), kasten([(0.0, 0.22), (0, 0.85)], 1.9, 0.62, SCHWARZ, n=16, eck=5), kasten([(0.0, 0.85), (0.0, 1.08), (0.08, 1.16)], 1.9, 0.62, GELB, n=16, eck=5), kasten([(0, 1.1), (0.04, 1.4)], 0.62, 0.5, GELB, n=10, eck=4), box((0.44, 0.06, 0.16), (0, 0.26, 1.26), LICHT, 0.02),
              cyl(0.44, 0.36, (0, 0.42, 0.55), GELB, 14, rot=(pi / 2, 0, 0)), cyl(0.36, 0.4, (0, 0.44, 0.55), SCHWARZ, 14, rot=(pi / 2, 0, 0)), cyl(0.25, 0.43, (0, 0.45, 0.55), LINSE, 12, rot=(pi / 2, 0, 0)), ico(0.06, (0.09, 0.66, 0.65), WEISS), cyl(0.14, 0.14, (-0.68, 0, 1.2), ROT, 8), cyl(0.18, 0.1, (0.62, 0, 1.2), EISEN, 8)], (0, -0.02, 3.52))
fertig(t, "FotoWand")

# ================================================================ Holzfäller-Duell: rote gegen blaue Seite, riesige gekreuzte Äxte über dem Tor
t = []
for s, m, md in ((-1, ROT, SAMTD), (1, BLAU, HIMMELD)):
    t += bonbon(s * 1.15, 0, 0, 3.3, m, WEISS, 0.12)
    x = s * 1.62
    t += [form([(-0.21, 0.32), (0.21, 0.32), (0.21, 2.72), (0.12, 2.86), (-0.12, 2.86), (-0.21, 2.72)], 0.08, (x, 0, 0), m), box((0.1, 0.02, 2.2), (x, 0.045, 1.55), WEISS), dreh([(0.3, 0), (0.24, 0.2), (0.16, 0.34)], md, 8, (x, 0, 0)), box((0.6, 0.1, 0.3), (x, -0.02, 3.08), md, 0.03)]
    t += [box((0.3, 0.02, 0.03), (x, 0.05, 0.45 + i * 0.22), md) for i in range(11)]
t += [form([(-1.5, 3.06), (1.5, 3.06), (1.62, 3.32), (1.5, 3.58), (0, 3.7), (-1.5, 3.58), (-1.62, 3.32)], 0.18, (0, 0, 0), WD), box((2.7, 0.08, 0.42), (0, 0.11, 3.3), WL, 0.02)]
t += [cyl(0.62, 0.24, (0, -0.02, 4.25), GLATT, 14, rot=(pi / 2, 0, 0)), cyl(0.54, 0.28, (0, -0.02, 4.25), SPAN, 14, rot=(pi / 2, 0, 0)), cyl(0.33, 0.3, (0, -0.02, 4.25), SCHNITZ, 12, rot=(pi / 2, 0, 0)), cyl(0.12, 0.32, (0, -0.02, 4.25), SCHNITZD, 8, rot=(pi / 2, 0, 0))]
t += schieb(axt(2.3, ROT, EISEN), (0, 0.2, 4.35), (0, 0.72, 0)) + schieb(schieb(axt(2.3, BLAU, EISEN), (0, 0, 0), (0, 0, pi)), (0, 0.36, 4.35), (0, -0.72, 0))
fertig(t, "DuellTor", ((0.5, 1.7, 0.2),))
t = [form(kreis(0.34, 0.13, 12), 1.0, (0, 0, 0), WM)][:0]
for x in (-0.55, 0.32):
    for s in (-1, 1): t.append(rohr([(x, s * 0.36, 0.02), (x, -s * 0.33, 0.98)], 0.06, WM if s > 0 else GLATT, 6))
    t.append(dreh([(0.09, -0.05), (0.09, 0.05)], EISEN, 6, (x, 0.0, 0.5)))
t += [rohr([(-0.62, s * 0.24, 0.2), (0.39, s * 0.24, 0.2)], 0.05, WL, 6) for s in (-1, 1)]
fertig(t, "DuellBock")

# ================================================================ Wetter-Wette: himmelblaues Wetterhäuschen, das Dach ist eine dicke Wolke mit Sonne dahinter
WOLKE = mat("PutzWolke", (1.0, 1.0, 1.0)); WOLKD = mat("PutzWolkeBlau", (0.78, 0.88, 1.0)); HELLB = mat("LackHellblau", (0.4, 0.76, 0.98)); SONNE = mat("LackSonne", (1.0, 0.82, 0.16)); PERG = mat("PaperBeige", (0.98, 0.88, 0.64)); TROPF = mat("LackTropfen", (0.25, 0.55, 0.95))
t = [form([(-1.5, 0.85), (1.5, 0.85), (1.6, 1.6), (1.5, 2.6), (-1.5, 2.6), (-1.6, 1.6)], 0.09, (0, 0, 0), HELLB), box((0.09, 0.13, 1.3), (0, 0.01, 1.56), WEISS)]
for s in (-1, 1):
    t += bonbon(s * 1.5, 0, 0, 2.5, HELLB, WEISS, 0.11)[:2] + [box((1.08, 0.03, 1.0), (s * 0.67, 0.055, 1.52), PERG)] + [box((1.18, 0.05, 0.06), (s * 0.67, 0.07, 1.52 + q * 0.52), WEISS) for q in (-1, 1)] + [box((0.06, 0.05, 1.08), (s * 0.67 + q * 0.56, 0.07, 1.52), WEISS) for q in (-1, 1)]
    x = s * 2.15
    t += [dreh([(0.36, 0), (0.28, 0.14), (0.26, 0.62), (0.36, 0.74), (0.36, 0.83)], lambda q, k: HELLB if q in (0, 3) else (WEISS if k % 2 else HELLB), 10, (x, 0.05, 0))]
t += [box((2.3, 0.06, 0.28), (0, 0.1, 2.2), HIMMELD, 0.03), cyl(0.44, 0.1, (2.15, 0.02, 1.36), GOLD, 14, rot=(pi / 2, 0, 0)), cyl(0.36, 0.03, (2.15, 0.08, 1.36), WEISS, 12, rot=(pi / 2, 0, 0)), box((0.16, 0.12, 0.2), (2.15, 0.02, 0.9), GOLD, 0.02), form(stern(0.09, 6), 0.02, (2.38, 0.1, 1.5), SONNE), box((0.05, 0.02, 0.1), (1.92, 0.1, 1.48), TROPF)]
for x, y, z, r in ((0, 0, 2.95, 0.62), (-0.8, 0.02, 2.85, 0.52), (0.82, 0, 2.86, 0.54), (-1.45, 0, 2.72, 0.36), (1.48, 0, 2.72, 0.38), (0.35, 0.25, 2.72, 0.42), (-0.4, 0.24, 2.74, 0.42), (-0.3, -0.2, 3.05, 0.5), (0.42, -0.2, 3.02, 0.46)):
    t.append(ico(r, (x, y, z), WOLKE if z > 2.8 else WOLKD, 2 if r > 0.5 else 1, (1, 0.82, 0.8)))
t += [form(stern(0.95, 12, 0.72), 0.1, (-1.0, -0.42, 3.4), ORANGE), form(kreis(0.62, n=14), 0.18, (-1.0, -0.4, 3.4), SONNE), rohr([(0, 0, 3.1), (0, 0, 3.52)], 0.03, EISEN, 5)]
t += [box((0.05, 0.05, 0.14), (x, 0.44, z), TROPF, taper=(0.2, 0.2)) for x, z in ((1.25, 2.33), (1.5, 2.2))]
fertig(t, "WetterTafel")

# ================================================================ Wunschbrunnen: Zauberhut-Dach in Nachtblau mit Sternen und Mond
ZAUB = mat("LackZauber", (0.46, 0.28, 0.86)); ZAUBD = mat("LackZauberDunkel", (0.3, 0.18, 0.64)); WASSER = mat("WaterDeep", (0.15, 0.45, 0.6)); FLIEDER = mat("StoneFlieder", (0.86, 0.76, 1.0)); FLIEDD = mat("StoneFliederD", (0.62, 0.52, 0.86))
t = []
for ring in range(3):
    for i in range(10):
        a = (i + (ring % 2) * 0.5) * tau / 10
        t.append(box((0.64, 0.3, 0.27), (cos(a) * (1.06 - ring * 0.02), sin(a) * (1.06 - ring * 0.02), 0.14 + ring * 0.27), FLIEDER if (i + ring) % 3 else FLIEDD, 0.05, rot=(0, 0, a + pi / 2)))
t += [dreh([(1.24, 0.8), (1.26, 0.9), (0.84, 0.92), (0.84, 0.5)], GOLD, 20, deckel=False, boden=False), cyl(0.88, 0.02, (0, 0, 0.55), WASSER, 14)]
for s in (-1, 1): t += [rohr([(s * 1.06, 0, 0.8), (s * 1.12, 0, 1.6), (s * 1.06, 0, 2.8)], 0.12, ZAUBD, 7), box((0.1, 0.5, 0.1), (s * 0.96, 0.22, 1.72), GOLD, 0.02), box((0.1, 0.5, 0.1), (s * 0.96, 0.22, 2.52), GOLD, 0.02)]
hut = [(1.72, 2.66), (1.62, 2.8), (1.12, 3.12), (0.68, 3.65), (0.4, 4.3), (0.13, 5.0)]
t += [dreh(hut, [ZAUB, ZAUBD], 14, boden=True), rohr([(cos(k * tau / 14) * 1.7, sin(k * tau / 14) * 1.7, 2.7) for k in range(15)], 0.09, GOLD, 5), rohr([(-1.15, 0, 2.12), (1.15, 0, 2.12)], 0.06, EISEN, 8)]
for k in range(9):  # Sterne auf dem Hut
    a = k // 3 * tau / 3 + k % 3 * 0.75 + pi / 2; z, r = ((2.98, 1.38), (3.45, 0.86), (4.0, 0.55))[k % 3]
    t += schieb([form(stern((0.24, 0.2, 0.14)[k % 3]), 0.07, (0, 0, 0), GOLD)], (cos(a) * r, sin(a) * r, z), ((0.95, 0.72, 0.42)[k % 3], 0, a - pi / 2))
t.append(rohr([(cos(w) * 0.42 + 0.08, 0, 5.42 + sin(w) * 0.42) for w in [0.75 + k * (tau - 1.9) / 8 + 0.2 for k in range(9)]], [0.02, 0.09, 0.14, 0.17, 0.18, 0.17, 0.14, 0.09, 0.02], GOLD, 6))
t += [box((1.96, 0.1, 0.1), (0, 0.46, z), GOLD, 0.02) for z in (1.72, 2.52)] + [form(schildform(1.9, 0.34), 0.08, (0, 0.52, 2.62), WL)]
t += [form([(0, -0.1), (0, 0.1), (-s * 0.17, 0)], 0.08, (s * 0.92, 0.46, 2.12), ROT) for s in (-1, 1)]
fertig(t, "Brunnen")

# ================================================================ Band am Feuer: runde Podeste (Radius 1, wird passend vergrößert) und Konzert-Bogen mit Riesen-Gitarre
t = [form(kreis(1.0, n=20), 0.03, (0, 0, 0), GLATT, 'XY'), form(kreis(0.92, n=20), 0.034, (0, 0, 0.001), WM, 'XY'), form(stern(0.7), 0.04, (0, 0, 0.002), GOLD, 'XY')]
fertig(t, "BandPodest")
t = []
for s in (-1, 1): t += bonbon(s * 3.7, 0, 0, 3.0, PINK, TUERK, 0.17) + [dreh([(0.42, 0), (0.42, 0.7), (0.36, 0.78)], SCHWARZ, 10, (s * 3.7, 0, 0))] + [form(kreis(0.24, n=8), 0.05, (s * 3.7, 0.41, 0.4), GOLD)]
bo = [(-3.8, 3.05), (3.8, 3.05), (4.0, 3.45), (3.6, 3.9), (2.2, 4.1), (0, 4.3), (-2.2, 4.1), (-3.6, 3.9), (-4.0, 3.45)]
t += [form([(x * 1.03, (z - 3.6) * 1.14 + 3.6) for x, z in bo], 0.12, (0, -0.04, 0), GOLD), form(bo, 0.18, (0, 0, 0), LILA), box((4.8, 0.06, 0.62), (0, 0.1, 3.5), WEISS, 0.03)] + birnen([(-3.6 + k * 0.72, 0.14, 3.02) for k in range(11)], LICHT, 0.09)
git = [rohr([(0, 0, 0.7), (0, 0.02, 2.2)], 0.09, WD, 5), form([(-0.14, 2.2), (0.14, 2.2), (0.19, 2.62), (-0.19, 2.62)], 0.12, (0, 0, 0), WD), form([(0, -0.02)] + [(x, z) for x, z in ((0.45, 0.04), (0.66, 0.36), (0.44, 0.68), (0.5, 0.98), (0.28, 1.2), (-0.28, 1.2), (-0.5, 0.98), (-0.44, 0.68), (-0.66, 0.36), (-0.45, 0.04))], 0.24, (0, 0, 0), ORANGE, rand=WD), cyl(0.19, 0.27, (0, 0, 0.76), SCHWARZ, 10, rot=(pi / 2, 0, 0)), box((0.4, 0.29, 0.07), (0, 0, 0.32), WD)]
t += schieb(git, (-0.75, 0.05, 4.05), (0, 0.6, 0), 0.95)
for x, z in ((-2.5, 4.35), (1.9, 4.45)):  # Noten
    t += [ico(0.17, (x, 0, z), TUERK, 1, (1.2, 0.6, 0.9)), rohr([(x + 0.16, 0, z), (x + 0.16, 0, z + 0.7), (x + 0.42, 0, z + 0.5)], 0.045, TUERK, 5)]
fertig(t, "BandBogen")

if not HARMLOS: export(os.path.join(D, "..", "models", "spassviertel.glb"), teile)
print("Summe", sum(dreiecke(o) for o in teile))
if os.environ.get("ICONS"):  # Karten-Bilder der Gebäude
    n = {o.name: o for o in teile}; I = os.path.join(D, "..", "icons")
    for o in teile: o.hide_render = False
    n["Taverne"].location = (0, -4, 0); n["TavRiesenkrug"].location = (3.0, 1.05, 0)
    render_icon(os.path.join(I, "harmlos" if HARMLOS else "", "pc_taverne.png"), [n["Taverne"], n["TavRiesenkrug"]], 128, cam_dir=(0.8, 1.7, 0.5))
    if HARMLOS: sys.exit()
    render_icon(os.path.join(I, "st_trophaeen.png"), [n["Trophaeen"]], 128, cam_dir=(0.6, 1.7, 0.5))
