# Baumteile für den MultiMesh-Wald. Farbe = Schattierung, die Zonenfarbe kommt pro Exemplar dazu (shaders/rinde + laub).
# Stämme: Höhe 1 (z -0.5..0.5), Radius 1 unten, 0.78 oben, Wurzeln höchstens bis 1.4. Der Treffer-Zylinder hat genau Radius 1.
# Kronen: Ursprung = Stammspitze, Radius ungefähr 1. Tannen-Formen: Höhe 1 (z -0.5..0.5), Radius 1.
# Je Baum höchstens etwa 470 Dreiecke (wie vorher). Welche Zone was bekommt: main.BAUM
# Update 210: von jeder Form gibt es "...Weit" für das Handy (handytempo.gd): gleicher Umriss, ein Drittel bis die Hälfte der Dreiecke.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
from netz import *
reset()
random.seed(15)
W = mat("White", (1, 1, 1))
D = os.path.dirname(os.path.abspath(__file__))
out = []


def fertig(name, z):
    """erst was innen steckt weglassen (sieht keiner), dann die genaue Form und die für die Ferne"""
    z.innen_weg()
    out.append(z.obj(name, W)); out.append(z.obj_weit(name + "Weit", W))


def hell(v, w=0.0): return (min(v * (1 + w), 1), v, max(v * (1 - w), 0), 1)
def rinde(p):  # Stamm: am Boden und unter der Krone etwas dunkler
    return hell(0.72 + 0.28 * min(1.0, (p.z + 0.5) * 9) - 0.12 * max(0.0, (p.z - 0.3) * 5))


def stamm(name, profil, n, wurzel=0, tief=0.0, dreh=0.0, unrund=0.03, extra=None):
    """profil: [(z, radius, wurzel_anteil)]. wurzel = jede k-te Kante läuft als Wurzel aus"""
    z = Netz(); ringe = []
    un = [random.uniform(1 - unrund, 1 + unrund) for _ in range(n)]
    for (h, r, w) in profil:
        ringe.append(z.ring((0, 0, h), lambda i: r * un[i] * (1 + (w if wurzel and i % wurzel == 0 else -tief * w)), n, dreh * (h + 0.5)))
    z.fein = True; z.loft(ringe, rinde); z.fein = False
    m = 6; fern = [profil[0], min(profil, key=lambda p: abs(p[0] + 0.36)), profil[-1]]  # Update 210: von weitem genügt ein Sechskant, unten so dick wie im Schnitt
    g = Netz(); g.loft([g.ring((0, 0, h), r * (1 + max(0.0, w) * 0.3), m, dreh * (h + 0.5)) for (h, r, w) in fern], rinde); z.weit += g.weit
    if extra: extra(z)
    fertig(name, z)


STD = [(-0.5, 1.0, 0.36), (-0.475, 0.98, 0.22), (-0.43, 0.95, 0.08), (-0.34, 0.93, 0.0), (0.1, 0.86, 0.0), (0.5, 0.78, 0.0)]
stamm("StammWurzel", STD, 10, 2, 0.35, 0.25)
stamm("StammBrett", [(-0.5, 1.0, 0.42), (-0.46, 0.96, 0.34), (-0.41, 0.93, 0.2), (-0.34, 0.9, 0.07), (-0.26, 0.88, 0.0), (0.5, 0.78, 0.0)], 12, 3, 0.4, 0.1)
# Bambus: Knoten als Wulst
p = []
for k in range(7):
    h = -0.5 + k / 7; r = 1.0 - 0.22 * k / 7
    p += [(h, r * 1.06, 0), (h + 0.012, r * 0.93, 0)]
stamm("StammBambus", p + [(0.5, 0.78, 0)], 7, unrund=0.0)
# Palme / Baumfarn: übereinander gesteckte Kragen
p = []
for k in range(6):
    h = -0.5 + (k / 6) ** 1.15; r = 1.0 - 0.22 * k / 6
    p += [(h, r * 0.84, 0), (h + 0.136 - 0.003 * k, r * 1.04, 0)]
stamm("StammPalme", p[:-1] + [(0.5, 0.78, 0)], 8, unrund=0.05)


def stelzen(z):
    """Stelzwurzeln: wachsen aus dem Stamm, biegen sich nach außen und stecken unter dem Boden (z < -0.5). Der Baum ist rund 17-mal so
    hoch wie sein Radius: in echten Maßen bauen und dann stauchen, sonst werden aus Wurzeln breite Platten."""
    F = 17.0; zufall = random.Random(4)
    for k in range(6):
        a = (k + zufall.uniform(-0.22, 0.22)) / 6 * TAU; g = zufall.uniform(1.16, 1.34); h = zufall.uniform(1.75, 2.3); d = zufall.uniform(0.9, 1.15)
        def P(r, y): return Vector((math.cos(a) * r, math.sin(a) * r, y))
        ringe = []
        for (p, r, achse) in ((P(0.58, h + 0.75), 0.24, P(0.5, -1.0)), (P(g * 0.78, h), 0.2, P(0.6, -1.0)), (P(g * 0.97, h * 0.5), 0.17, P(0.25, -1.0)), (P(g * 1.03, -0.75), 0.17, P(0.0, -1.0))):
            ringe.append([Vector((q.x, q.y, q.z / F - 0.5)) for q in z.ring(p, r * d, 3, a, achse)])
        farbe = lambda p: hell(0.74 + 0.26 * min(1.0, max(0.0, (p.z + 0.5) * 8)))
        g = Netz(); g.loft([ringe[3], ringe[1], ringe[0]], farbe, False); z.weit += g.weit
        z.fein = True; z.loft(ringe[::-1], farbe, False); z.fein = False
stamm("StammStelz", [(-0.545, 0.6, 0), (-0.4, 0.62, 0), (-0.27, 0.8, 0), (0.5, 0.78, 0)], 8, unrund=0.06, extra=stelzen)
for _ in range(24): random.random()  # die Wurzeln würfeln jetzt selbst: der Zufall aller Formen danach bleibt, wie er war


def liane(z):
    pts = []
    for i in range(12):
        t = i / 11; a = 0.6 + t * TAU * 1.35
        r = (1.12 - 0.2 * t) + 0.02
        pts.append((math.cos(a) * r, math.sin(a) * r, -0.5 + t * 0.98))
    for a, b in zip(pts, pts[1:]):
        a, b = Vector(a), Vector(b); o = Vector((0, 0, 0.011)); aus = Vector((a.x, a.y, 0)).normalized() * 0.09
        z.fein = True; z.viereck(a - o, b - o, b + aus, a + aus, (0.62, 0.8, 0.45, 1)); z.viereck(a + aus, b + aus, b + o, a + o, (0.8, 1.0, 0.55, 1)); z.fein = False
        g = Netz(); g.viereck(a - o + aus, b - o + aus, b + o + aus, a + o + aus, (0.71, 0.9, 0.5, 1)); z.weit += g.weit
stamm("StammKnorrig", [(-0.5, 1.0, 0.4), (-0.46, 0.97, 0.22), (-0.38, 0.9, 0.08), (-0.2, 0.98, -0.1), (0.05, 0.84, 0.1), (0.28, 0.92, -0.08), (0.5, 0.78, 0)], 10, 2, 0.4, 1.5, 0.08, liane)


def scherben(z):
    for k in range(5):
        a = k / 5 * TAU + 0.3; l = random.uniform(0.07, 0.17); r = random.uniform(0.24, 0.34)
        m = Vector((math.cos(a) * 0.95, math.sin(a) * 0.95, -0.5)); s = m + Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, l))
        z.fein = True; z.loft([z.ring(m, r, 5), z.ring(m.lerp(s, 0.72), r * 0.85, 5), z.ring(s, 0.03, 5)], lambda p: hell(random.uniform(0.75, 1.0), -0.05), False); z.fein = False
        g = Netz(); g.loft([g.ring(m, r, 4), g.ring(m.lerp(s, 0.8), r * 0.75, 4)], hell(0.88, -0.05)); z.weit += g.weit
stamm("StammKristall", [(-0.5, 1.0, 0), (-0.12, 0.95, 0), (-0.09, 0.84, 0), (0.24, 0.86, 0), (0.27, 0.74, 0), (0.5, 0.78, 0)], 6, unrund=0.05, extra=scherben)
stamm("StammPilz", [(-0.5, 1.12, 0), (-0.46, 1.22, 0), (-0.38, 1.04, 0), (-0.2, 0.84, 0), (0.18, 0.76, 0), (0.2, 1.05, 0), (0.235, 0.78, 0), (0.5, 0.78, 0)], 9, unrund=0.03)


def stummel(z):
    for (a, h, l, d) in [(0.5, -0.12, 1.1, 0.03), (2.7, 0.08, 1.4, 0.05), (4.6, 0.24, 1.2, 0.05), (5.6, -0.24, 0.6, 0.02)]:
        m = Vector((math.cos(a) * 0.7, math.sin(a) * 0.7, h)); s = m + Vector((math.cos(a) * l, math.sin(a) * l, d))
        z.loft([z.ring(m, 0.26, 4, achse=(math.cos(a), math.sin(a), 0.0)), z.ring(s, 0.1, 4, achse=(math.cos(a), math.sin(a), 0.0))], hell(0.8))
stamm("StammKahl", STD, 10, 2, 0.35, 0.5, 0.06, stummel)


# ---------------------------------------------------------------- Kronen
def laubfarbe(n, m):
    v = 0.5 + 0.3 * min(max((m.z + 0.5) / 1.1, 0), 1) + 0.2 * max(n.z, 0) - 0.08 * max(-n.z, 0) + random.uniform(-0.05, 0.05)
    return hell(min(v, 1.0), 0.04 if v > 0.7 else -0.04)


def rand_blaetter(z, klumpen, je, lang, breit, haengt=0.5, lo=0.55):
    """Blattspitzen stehen aus den Klumpen: der Umriss wird blättrig statt kugelig"""
    for (x, y, h, r) in klumpen:
        for _ in range(je):
            a = random.random() * TAU; e = random.uniform(-0.45, 0.6)
            d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)))
            p = Vector((x, y, h)) + Vector((d.x, d.y, d.z * 0.8)) * r * 0.86
            v = lo + 0.38 * min(max((p.z + 0.5) / 1.1, 0), 1) + random.uniform(-0.04, 0.08)
            z.blatt(p, d + Vector((0, 0, 0.1)), lang * random.uniform(0.7, 1.2), breit, hell(v, 0.05), 0.2, haengt, 0 if breit < 0.05 else 1)


def krone(name, klumpen, je=5, lang=0.3, breit=0.15, platt=0.82, haengt=0.5, extra=None):
    z = Netz()
    for (x, y, h, r) in klumpen: z.klump((x, y, h), r, laubfarbe, platt)
    rand_blaetter(z, klumpen, je, lang, breit, haengt)
    if extra: extra(z)
    fertig(name, z)


RUND = [(0, 0, 0.32, 0.62), (0.56, 0.1, 0.0, 0.46), (-0.5, 0.22, 0.05, 0.48), (0.05, 0.58, -0.02, 0.44), (-0.05, -0.56, 0.02, 0.48), (0.4, -0.36, 0.34, 0.36), (-0.34, -0.3, -0.26, 0.36)]
krone("KroneRund", RUND, 6)
BREIT = [(0, 0, 0.2, 0.5), (0.66, 0.12, 0.1, 0.4), (-0.6, 0.3, 0.14, 0.4), (0.12, 0.68, 0.04, 0.38), (-0.1, -0.66, 0.1, 0.42), (0.55, -0.5, 0.0, 0.34), (-0.62, -0.42, -0.02, 0.34)]


def aeste(z, ziele, col=(0.42, 0.34, 0.26, 1), dick=0.11):
    for (x, y, h) in ziele:
        z.rohr([(0, 0, -0.32), (x * 0.45, y * 0.45, h * 0.3 - 0.12), (x, y, h)], [dick * 1.4, dick, dick * 0.5], 4, col, False)
krone("KroneBreit", BREIT, 3, 0.3, 0.16, 0.42, 0.7, lambda z: aeste(z, [(k[0], k[1], k[2]) for k in BREIT[1:5]]))


def straehnen(n, lmin, lmax, breite, rmax=0.95):
    def f(z):
        for i in range(n):
            a = i * 2.399; r = rmax * math.sqrt((i + 0.5) / n); l = random.uniform(lmin, lmax)
            p = Vector((math.cos(a) * r, math.sin(a) * r, 0.05 - 0.15 * r)); q = Vector((-math.sin(a), math.cos(a), 0)) * breite
            m = p + Vector((random.uniform(-0.04, 0.04), random.uniform(-0.04, 0.04), -l * 0.6)); s = p + Vector((0, 0, -l))
            v = random.uniform(0.62, 0.86)
            z.fein = True; z.viereck(p - q, p + q, m + q * 0.8, m - q * 0.8, hell(v)); z.tri(m - q * 0.8, m + q * 0.8, s, hell(v * 0.86)); z.fein = False
            z.weit.append((p - q * 1.35, p + q * 1.35, s, hell(v * 0.95)))
    return f
krone("KroneMoos", RUND[:6], 3, 0.26, 0.14, 0.72, 0.8, straehnen(26, 0.5, 1.15, 0.055))
krone("KroneLiane", BREIT, 2, 0.3, 0.17, 0.42, 0.7, straehnen(18, 0.6, 1.5, 0.035))
krone("KroneWolke", [(0, 0, 0.3, 0.66), (0.6, 0.1, 0.05, 0.5), (-0.58, 0.16, 0.1, 0.5), (0.05, 0.6, 0.06, 0.46), (-0.02, -0.6, 0.06, 0.5), (0.36, -0.3, 0.52, 0.38), (-0.3, 0.26, 0.56, 0.36), (0.5, 0.55, -0.1, 0.3), (-0.55, -0.5, -0.08, 0.32), (0.55, -0.55, -0.06, 0.3)], 0, platt=0.72)
krone("KroneSaeule", [(0, 0, -0.42, 0.62), (0.22, 0.2, -0.1, 0.56), (-0.22, 0.02, 0.18, 0.54), (0.12, -0.16, 0.5, 0.48), (-0.05, 0.12, 0.82, 0.38), (0.02, 0, 1.12, 0.26)], 7, 0.26, 0.11, 1.15, -0.5)

# Bambus: die Spitze läuft dünn aus und hängt über, rundum Zweige bis weit am Rohr hinunter, daran Büschel aus langen, schmalen Blättern
z = Netz(); zufall = random.Random(9)


def halm(p, d, lang, breit, v):
    """ein langes, schmales Blatt, längs gefaltet: 2 Dreiecke"""
    d = d.normalized(); q = d.cross(Vector((0, 0, 1))).normalized() * breit * 0.5; m = p + d * lang * 0.36; s = p + d * lang
    z.fein = True; z.tri(p, s, m + q, hell(v, 0.05)); z.tri(p, m - q, s, hell(v * 0.8)); z.fein = False
    w = p.lerp(m, 0.6); z.weit.append((w - q, w + q, s, hell(v * 0.9, 0.03)))


def bueschel(p, a, n, lang, v):
    """Fächer: die mittleren Blätter hängen steil, die äußeren stehen zur Seite"""
    for j in range(n):
        t = (j / (n - 1) - 0.5) * 2; b = a + t * 1.75 + zufall.uniform(-0.12, 0.12)
        halm(p, Vector((math.cos(b), math.sin(b), -1.15 + 0.55 * abs(t) + zufall.uniform(-0.12, 0.12))), lang * zufall.uniform(0.85, 1.12), 0.125, v * zufall.uniform(0.88, 1.06))


GRUEN = (0.55, 0.68, 0.36, 1)
spitze = [Vector((0, 0, 0.0)), Vector((0.05, 0.02, 0.4)), Vector((0.22, 0.06, 0.74)), Vector((0.5, 0.12, 0.86))]
z.rohr(spitze, [0.15, 0.065, 0.035, 0.008], 3, GRUEN, False)
bueschel(spitze[3], 0.24, 7, 0.62, 0.98); bueschel(spitze[2], 2.6, 6, 0.6, 0.94)
for i in range(9):  # Zweige: oben steil und kurz, unten flacher
    a = 0.9 + i * 2.399; t = i / 8; l = 0.62 + 0.3 * math.sin(t * math.pi) + zufall.uniform(-0.05, 0.05)
    p0 = Vector((0, 0, 0.26 - 1.35 * t)); d = Vector((math.cos(a), math.sin(a), 0.85 - 0.3 * t)); p1 = p0 + d.normalized() * l; p2 = p1 + Vector((math.cos(a), math.sin(a), -0.25)) * 0.24
    q = Vector((-math.sin(a), math.cos(a), 0)) * 0.022
    z.tri(p0 - q, p0 + q, p1, GRUEN); z.tri(p1 - q * 0.7, p1 + q * 0.7, p2, GRUEN)
    bueschel(p2, a, 6, 0.62, 0.97 - 0.16 * t); bueschel(p0.lerp(p1, 0.66), a + (0.8 if i % 2 else -0.8), 5, 0.52, 0.88 - 0.16 * t)
fertig("KroneBambus", z)
for _ in range(510): random.random()  # wie oben: die Formen danach bleiben gleich


def wedel(z, a, steig, lang, breit, teile, haengt, col, zacken, z0=0.0):
    """gebogener Wedel; zacken = gefiederter Rand (Farn), sonst glattes breites Blatt (Banane)"""
    d = Vector((math.cos(a) * math.cos(steig), math.sin(a) * math.cos(steig), math.sin(steig))); quer = Vector((-math.sin(a), math.cos(a), 0))
    m = Vector((0, 0, z0)); alt = None
    for i in range(teile + 1):
        t = i / teile
        b = breit * (math.sin(min(1.0, t * 1.5 + 0.12) * math.pi / 2) if t < 0.6 else (1 - t) / 0.4 * 0.95)
        ab = Vector((0, 0, -b * (0.35 if zacken else 0.55)))
        l, r = m + quer * b + ab, m - quer * b + ab
        v = col * (0.72 + 0.28 * (1 - t)) + random.uniform(-0.04, 0.04)
        if alt:
            am, al, ar = alt
            if zacken: z.weit.append((am, m, al * 0.5 + l * 0.5, hell(v * 0.96, 0.04))); z.weit.append((am, ar * 0.5 + r * 0.5, m, hell(v * 0.8)))
            elif i % 2 == 0 or i == teile:  # je zwei Abschnitte zusammen
                bm, bl, br = weit_ab; g = Netz(); g.viereck(bm, m, l, bl, hell(v, 0.05)); g.viereck(bm, br, r, m, hell(v * 0.84, 0.02)); z.weit += g.weit; weit_ab = (m, l, r)
            z.fein = True
            if zacken:
                rueck = (am - m) * 0.55
                z.tri(am, m, l + rueck * 0.2, hell(v, 0.04)); z.tri(am, l + rueck * 0.2, al * 0.35 + am * 0.65, hell(v * 0.93, 0.04))
                z.tri(am, r + rueck * 0.2, m, hell(v * 0.84)); z.tri(am, ar * 0.35 + am * 0.65, r + rueck * 0.2, hell(v * 0.78))
            else:
                z.viereck(am, m, l, al, hell(v, 0.05)); z.viereck(am, ar, r, m, hell(v * 0.84, 0.02))
            z.fein = False
        else: weit_ab = (m, l, r)
        alt = (m, l, r)
        d = (d + Vector((0, 0, -haengt / teile))).normalized()
        m = m + d * lang / teile
z = Netz()
for i in range(12): wedel(z, i * 2.399, 1.0 - 0.75 * (i / 12), random.uniform(1.15, 1.4), 0.2, 5, 1.5, 0.95 - 0.25 * (i / 12), True)
for i in range(5): z.blatt((0, 0, -0.02), (math.cos(i * 1.26), math.sin(i * 1.26), 2.2), 0.4, 0.07, (0.75, 0.9, 0.4, 1), 0.2, -0.6, 1)
fertig("KroneFarn", z)
z = Netz()
for i in range(9): wedel(z, i * 2.399, 1.2 - 0.95 * (i / 9), random.uniform(1.15, 1.45), 0.27, 5, 1.25, 0.98 - 0.22 * (i / 9), False)
for k in range(7):  # Staude mit Bananen, unten die lila Blüte
    a = k * 1.8; z.klump((0.3 + math.cos(a) * 0.1, math.sin(a) * 0.1, -0.2 - k * 0.055), 0.085, (1.0, 0.95, 0.35, 1), 0.7) if k < 4 else None
z.klump((0.3, 0, -0.52), 0.09, (0.7, 0.18, 0.5, 1), 1.5)
fertig("KroneBanane", z)


def etagen(name, liste, n, spitze=None):
    z = Netz()
    for (z0, z1, r) in liste:
        dr = random.random() * TAU; dx, dy = random.uniform(-0.04, 0.04), random.uniform(-0.04, 0.04); g = [random.uniform(0.86, 1.08) for _ in range(n)]
        aussen = []; innen = []
        for i in range(n):
            a = i / n * TAU + dr
            aussen.append(Vector((math.cos(a) * r * g[i] + dx, math.sin(a) * r * g[i] + dy, z0 - 0.055 * g[i])))
            b = a + math.pi / n
            innen.append(Vector((math.cos(b) * r * 0.62 + dx, math.sin(b) * r * 0.62 + dy, z0 + 0.018)))
        top = Vector((dx * 0.5, dy * 0.5, z1)); unten = Vector((dx, dy, z0 + 0.05))
        for i in range(n):
            j = (i + 1) % n; v = 0.62 + 0.34 * (z0 + 0.5) + random.uniform(-0.05, 0.05)
            z.tri(aussen[i], innen[i], top, hell(v, 0.05)); z.tri(innen[i], aussen[j], top, hell(v * 0.88))
            z.fein = True; z.tri(innen[i], aussen[i], unten, hell(0.42)); z.tri(aussen[j], innen[i], unten, hell(0.38)); z.fein = False
            z.weit.append((innen[i], innen[i - 1], unten, hell(0.4)))
    if spitze: spitze(z)
    fertig(name, z)
etagen("KroneTanne", [(-0.5, -0.16, 1.0), (-0.32, 0.02, 0.86), (-0.14, 0.2, 0.7), (0.04, 0.36, 0.52), (0.22, 0.5, 0.34)], 9)


def stern_spitze(z):
    for i in range(5):
        a = i / 5 * TAU
        for s in (0.03, -0.03):
            z.tri((0, 0, 0.545), (math.cos(a) * 0.2, 0, 0.545 + math.sin(a) * 0.07), (math.cos(a + 0.63) * 0.08, s, 0.545 + math.sin(a + 0.63) * 0.028), (1, 0.95, 0.6, 0))
            z.tri((0, 0, 0.545), (math.cos(a) * 0.2, 0, 0.545 + math.sin(a) * 0.07), (math.cos(a - 0.63) * 0.08, s, 0.545 + math.sin(a - 0.63) * 0.028), (1, 0.95, 0.6, 0))
etagen("KroneStern", [(-0.5, -0.1, 0.8), (-0.26, 0.14, 0.66), (-0.02, 0.36, 0.5), (0.22, 0.52, 0.32)], 9, stern_spitze)

# Kahl: verkohlte Äste mit kleinen Büscheln an den Enden
z = Netz(); enden = []
for i in range(6):
    a = i * 2.399; h = 0.35 + 0.75 * (i % 3) / 2; r = random.uniform(0.65, 1.0)
    m = Vector((math.cos(a) * r * 0.5, math.sin(a) * r * 0.5, h * 0.45)); e = Vector((math.cos(a + 0.4) * r, math.sin(a + 0.4) * r, h))
    z.rohr([(0, 0, -0.3), m, e], [0.14, 0.09, 0.025], 3, (0.3, 0.24, 0.22, 1), False)
    s = m + Vector((math.cos(a - 0.9) * 0.4, math.sin(a - 0.9) * 0.4, 0.42)); z.rohr([m, s], [0.07, 0.02], 3, (0.3, 0.24, 0.22, 1), False)
    enden += [(e, 0.24), (s, 0.16)]
for (e, r) in enden[::2]: z.klump(e, r, laubfarbe, 0.6)
rand_blaetter(z, [(e.x, e.y, e.z, r) for e, r in enden[::2]], 3, 0.18, 0.08, 0.2)
fertig("KroneKahl", z)

# Kristall: Strahlen aus Prismen
z = Netz()
for i in range(12):
    a = i * 2.399; st = 1.45 - 1.25 * (i / 12); l = random.uniform(0.75, 1.15) * (1.25 if i < 3 else 1.0); r = 0.17 * l
    d = Vector((math.cos(a) * math.cos(st), math.sin(a) * math.cos(st), math.sin(st)))
    m = Vector((0, 0, -0.1))
    ab = len(z.c); z.fein = True
    z.loft([z.ring(m, r * 0.5, 5, achse=d), z.ring(m + d * l * 0.7, r, 5, achse=d), z.ring(m + d * l, 0.01, 5, achse=d)],
           lambda p: hell(random.uniform(0.62, 1.0), random.uniform(-0.1, 0.06)), False)
    z.fein = False; r0, r1 = z.ring(m, r * 0.5, 4, achse=d), z.ring(m + d * l * 0.7, r, 4, achse=d)
    for k in range(4):
        g = Netz(); g.viereck(r0[k], r0[k - 3], r1[k - 3], r1[k], z.c[ab + k * 2]); g.tri(r1[k], r1[k - 3], m + d * l, z.c[ab + 10 + k * 2]); z.weit += g.weit
fertig("KroneKristall", z)

# Pilz: Kuppel mit Tupfen, unten leuchtende Lamellen
z = Netz(); n = 11
prof = [(1.0, -0.12), (1.04, 0.02), (0.88, 0.24), (0.55, 0.42), (0.12, 0.5)]
z.loft([z.ring((0, 0, h), r, n) for r, h in prof], lambda p: hell(0.62 + 0.38 * (p.z + 0.12) / 0.6 + random.uniform(-0.03, 0.03)))
z.loft([z.ring((0, 0, h), r, n) for r, h in [(0.2, -0.02), (0.62, 0.02), (1.0, -0.12)]], lambda p: (0.75, 0.85, 1.0, 0) if random.random() < 0.5 else (0.45, 0.5, 0.7, 0), False)
for i in range(9):
    a = i * 2.399; r = 0.28 + 0.6 * (i / 9); h = 0.47 - 0.42 * r ** 2.4
    m = Vector((math.cos(a) * r, math.sin(a) * r, h + 0.03)); nn = Vector((math.cos(a) * r * 1.1, math.sin(a) * r * 1.1, 1.0 - r * 0.45))
    ri = z.ring(m, random.uniform(0.07, 0.13), 5, achse=nn)
    for k in range(1, 4): z.tri(ri[0], ri[k], ri[k + 1], (0.9, 1.0, 1.0, 0))
fertig("KronePilz", z)

raus(os.path.join(D, "..", "models", "baeume.glb"), out)
print("OK")
