# Überarbeitung Zonen: ein Blickfang für jede Zone, die noch keinen hatte -> models/blickfang.glb
# Eine Fläche je Modell, Farben je Dreieck (art/netz.py). Platz je Modell: Kreis mit 2,6 m Radius (zonen.gd kreise "blick").
# Alpha: 1 = Farbe, 0 = leuchtet. Blender: z oben, Vorne +Y (Godot -Z). Aufruf: python art/blickfang.py
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
from netz import Netz, TAU, raus

bpy.ops.wm.read_factory_settings(use_empty=True)
M = bpy.data.materials.new("Blickfang")
out = []


def neu(seed):
    random.seed(seed)
    return Netz()


def hell(c, f): return tuple(min(1.0, x * f) for x in c[:3])
def lin(h):
    h = h.lstrip('#')
    return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def glut(c): return (*c, 0.0)
def fertig(n, name): out.append(n.obj(name, M))


GRAU = lin('8b8a82'); GRAU2 = lin('6d6c68'); MOOS = lin('6f9a3a'); MOOS2 = lin('4f7d33')
HOLZ = lin('9a6b3f'); HOLZ2 = lin('6e4728'); HELLH = lin('d8a868'); LAUB = lin('5fa03c'); LAUB2 = lin('3f7d3a')
BAMB = lin('a9b64a'); BAMB2 = lin('7f9638'); SEIL = lin('c9ad72'); WASSER = lin('62b7c6')


def stein(moos=MOOS, c=GRAU, c2=GRAU2, ab=0.55):
    return lambda n, p: moos if n.z > ab else (c if n.z > -0.1 else c2)


def fels(n, m, r, col=None, platt=0.8, zack=0.2):
    n.klump(m, r, col or stein(), platt, zack)


def kasten(n, m, g, col, dreh=0.0, oben=None, verj=1.0):
    """Quader; verj = Verjüngung oben"""
    x, y, z = g[0] / 2, g[1] / 2, g[2]
    c, s = math.cos(dreh), math.sin(dreh)
    def ec(h, f): return [Vector((m[0] + (a * c - b * s) * f, m[1] + (a * s + b * c) * f, m[2] + h)) for a, b in ((-x, -y), (x, -y), (x, y), (-x, y))]
    u, o = ec(0, 1.0), ec(z, verj)
    for i in range(4):
        j = (i + 1) % 4
        n.viereck(u[i], u[j], o[j], o[i], hell(col, 0.86 + 0.09 * i))
    n.viereck(o[0], o[1], o[2], o[3], oben or hell(col, 1.12))


def stange(n, a, b, r, col, k=6): n.rohr([a, b], [r, r], k, col)


def grashalme(n, m, zahl, h, col):
    for _ in range(zahl):
        a = random.random() * TAU
        n.blatt((m[0], m[1], m[2]), (math.cos(a) * 0.5, math.sin(a) * 0.5, 1), h * random.uniform(0.7, 1.1), 0.09, hell(col, random.uniform(0.85, 1.15)), 0.2, 0.5, 1)


# ---------------------------------------------------------------- 1 Bambus-Brunnen (Wippe extra, sie kippt im Spiel)
n = neu(1)
for i in range(11):
    a = i / 11 * TAU
    fels(n, (math.cos(a) * 1.05, math.sin(a) * 1.05 + 0.5, 0.16), random.uniform(0.27, 0.36))
n.loft([n.ring((0, 0.5, 0.2), 0.98, 11)], WASSER)
for x in (-0.42, 0.42):
    stange(n, (x, -0.75, 0), (x, -0.75, 1.62), 0.09, BAMB2)
stange(n, (-0.62, -0.75, 1.28), (0.62, -0.75, 1.28), 0.05, HOLZ)
for i in range(9):          # Zaun dahinter, Halme verschieden hoch
    x = -1.6 + i * 0.4
    y = -1.7 + abs(x) * 0.28
    h = 1.7 + 0.5 * math.sin(i * 1.9) + (0.5 if i in (2, 6) else 0)
    for k in range(4):
        stange(n, (x, y, h * k / 4), (x, y, h * (k + 1) / 4 - 0.03), 0.1 - 0.012 * (k % 2), BAMB if (i + k) % 2 else BAMB2)
    if i % 2 == 0:
        for d in (-1, 1):
            n.blatt((x, y, h), (d * 0.8, 0.4, 0.5), 0.75, 0.2, LAUB, 0.2, 0.7, 1)
for z in (0.55, 1.25):
    stange(n, (-1.75, -1.2, z), (0, -1.74, z), 0.045, SEIL, 5); stange(n, (0, -1.74, z), (1.75, -1.2, z), 0.045, SEIL, 5)
fertig(n, "Blick1")
n = neu(2)                  # Wippe: Drehpunkt im Ursprung, Öffnung nach +Y
for k, (a, b) in enumerate([(-0.75, -0.25), (-0.22, 0.3), (0.33, 0.85)]):
    stange(n, (0, a, 0), (0, b, 0), 0.13, BAMB if k % 2 else hell(BAMB, 1.15), 7)
n.loft([n.ring((0, 0.86, 0), 0.1, 7, 0, (0, 1, 0))], lin('4a4a22'))
fertig(n, "Wippe")

# ---------------------------------------------------------------- 2 Riesenzapfen
def zapfen(n, m, d, lang, r, reihen, pro, c1, c2):
    d = Vector(d).normalized(); q = d.to_track_quat('Z', 'Y'); m = Vector(m)
    n.rohr([m + d * lang * t for t in (0, 0.3, 0.7, 1)], [r * 0.45, r * 0.7, r * 0.5, 0.02], 8, lin('4a2c18'))
    for i in range(reihen):
        t = i / reihen
        rr = r * math.sin((0.16 + t * 0.8) * math.pi) ** 0.7
        for k in range(pro):
            a = (k + 0.5 * (i % 2)) / pro * TAU
            aus = Vector((math.cos(a), math.sin(a), 0)); quer = Vector((-aus.y, aus.x, 0))
            p = m + d * lang * t
            w = rr * TAU / pro * 0.56
            s = aus * rr * 0.45; e = aus * rr + Vector((0, 0, lang / reihen * 0.75)); sp = aus * rr * 0.96 + Vector((0, 0, lang / reihen * 1.3))
            P = [m + q @ (v + Vector((0, 0, lang * t))) for v in (s - quer * w * .7, s + quer * w * .7, e + quer * w, e - quer * w, sp, aus * rr * 0.6 + Vector((0, 0, lang / reihen * -0.1)))]
            f = random.uniform(0.88, 1.12)
            n.viereck(P[0], P[1], P[2], P[3], hell(c1, f)); n.tri(P[3], P[2], P[4], hell(c2, f)); n.tri(P[5], P[2], P[3], hell(c1, 0.55)); 
n = neu(3)
zapfen(n, (-0.9, -0.3, 0.75), (1, 0.25, 0.32), 2.5, 0.95, 9, 9, lin('8a5a34'), lin('d9a565'))
zapfen(n, (-1.2, 1.3, 0.05), (0.1, 0.1, 1), 0.95, 0.42, 6, 7, lin('8a5a34'), lin('d9a565'))
fels(n, (0.1, -0.2, 0.2), 0.62); fels(n, (1.3, 0.3, 0.12), 0.4)
for x, y, h in ((1.5, 1.2, 0.5), (1.15, 1.5, 0.34), (-1.7, 0.4, 0.42)):
    stange(n, (x, y, 0), (x, y, h), 0.07, lin('efe0c0'))
    n.kugel((x, y, h - 0.03), h * 0.55, 8, 3, lin('c23a22'), 0.5, 1.0, 0.75)
fertig(n, "Blick2")

# ---------------------------------------------------------------- 3 Farn-Spiralen
n = neu(4)
for (x, y, h, dr, r) in ((0, 0, 2.7, 0.3, 0.72), (-0.9, 0.5, 1.8, 2.4, 0.5), (0.8, 0.8, 1.35, -0.8, 0.4)):
    ax = Vector((math.cos(dr), math.sin(dr), 0)); pf = []; ra = []
    for i in range(7):
        t = i / 6
        pf.append(Vector((x, y, 0)) + ax * (-0.25 * math.sin(t * math.pi)) + Vector((0, 0, h * t))); ra.append(0.17 * (1 - 0.35 * t) * h / 2.2)
    mi = pf[-1] + ax * r
    for i in range(1, 17):
        a = math.pi - i / 16 * TAU * 1.6
        rr = r * (1 - i / 17.5)
        pf.append(mi + ax * math.cos(a) * rr + Vector((0, 0, math.sin(a) * rr))); ra.append(max(0.03, 0.11 * (1 - i / 20) * h / 2.2))
    n.rohr(pf, ra, 6, lambda p: lin('7fb53c') if p.z > 0.8 else lin('5b8a35'))
    for i in range(3, len(pf) - 5):   # kleine Fiedern außen
        d = (pf[i] - (mi if i > 6 else pf[i] + ax)).normalized()
        n.blatt(pf[i], d + Vector((0, 0, 0.2)), 0.34 * h / 2.2, 0.13, lin('9ccf4a'), 0.2, 0.2, 1)
for i in range(9):
    a = i / 9 * TAU
    n.blatt((math.cos(a) * 0.3, math.sin(a) * 0.3 + 0.2, 0.05), (math.cos(a), math.sin(a), 1.1), 1.7, 0.42, hell(LAUB, 0.85 + 0.04 * i), 0.25, 1.5, 3)
fels(n, (1.4, -0.6, 0.15), 0.45); fels(n, (-1.3, -0.7, 0.1), 0.35)
fertig(n, "Blick3")

# ---------------------------------------------------------------- 4 angezapfter Gummibaum
n = neu(5)
RI = lin('9c8b74')
def g4(h): return lambda i: (1.0 + 0.28 * math.cos(i / 12 * TAU * 5) * max(0, 1 - h / 1.2)) * (1.05 if h < 0.2 else 0.85 - 0.06 * h)
n.loft([n.ring((0, 0, h), g4(h), 12) for h in (0, 0.35, 0.9, 1.7, 2.5, 2.75)], lambda p: RI if (int(p.z * 3) % 2) else hell(RI, 0.88), False)
n.loft([n.ring((0, 0, 2.75), 0.68, 12), n.ring((0, 0, 2.62), 0.55, 12)], HELLH)
for s in range(3):          # Rille läuft schräg um den Stamm, unten hängt der Eimer
    a0 = s / 3 * TAU + 0.4
    for i in range(6):
        a, b = a0 + i * 0.2, a0 + (i + 1) * 0.2
        z0, z1 = 1.25 + i * 0.16, 1.25 + (i + 1) * 0.16
        R = 0.87
        P = [Vector((math.cos(w) * (R - 0.05 * z), math.sin(w) * (R - 0.05 * z), z)) for w, z in ((a, z0 - 0.05), (b, z1 - 0.05), (b, z1 + 0.05), (a, z0 + 0.05))]
        n.viereck(*[p * 1.0 + Vector((p.x, p.y, 0)).normalized() * 0.03 for p in P], lin('f4efe2'))
    x, y = math.cos(a0) * 1.12, math.sin(a0) * 1.12
    n.loft([n.ring((x, y, 0.72), 0.15, 9), n.ring((x, y, 1.08), 0.21, 9)], lin('7d8a94'), False, True)
    n.loft([n.ring((x, y, 1.02), 0.195, 9)], lin('f7f3e8'))
    kasten(n, (math.cos(a0) * 0.95, math.sin(a0) * 0.95, 1.08), (0.3, 0.05, 0.05), HOLZ2, a0)
n.kugel((1.7, -0.9, 0.35), 0.42, 9, 4, lin('f0ead8')); fels(n, (-1.6, 0.9, 0.12), 0.4)
grashalme(n, (-1.3, -1.0, 0), 8, 0.7, LAUB)
fertig(n, "Blick4")

# ---------------------------------------------------------------- 5 Riesen-Bananenstaude
n = neu(6)
GELB = lin('f2c630')
n.rohr([(0, 0, 0), (0.05, 0, 0.7), (0.0, 0.05, 1.5), (-0.1, 0.1, 2.2)], [0.42, 0.34, 0.28, 0.2], 9, lambda p: lin('a7a44a') if int(p.z * 4) % 2 else lin('8b9440'))
for i in range(9):
    a = i / 9 * TAU + 0.25 * (i % 2)
    n.blatt((-0.1, 0.1, 2.05), (math.cos(a), math.sin(a), 1.4 - 0.5 * (i % 2)), 2.5, 0.72, hell(lin('78b53a'), 0.85 + 0.06 * (i % 4)), 0.2, 1.7, 4, 0.2)
n.rohr([(-0.1, 0.1, 2.1), (0.25, 0.55, 2.35), (0.42, 0.95, 1.95), (0.42, 1.0, 1.1)], [0.08, 0.08, 0.07, 0.06], 6, lin('6f8a35'))
for r in range(4):
    for k in range(8):
        a = k / 8 * TAU + r * 0.4
        d = Vector((math.cos(a), math.sin(a), 0)); p = Vector((0.42, 1.0, 1.92 - r * 0.2))
        n.rohr([p + d * 0.05, p + d * 0.24 + Vector((0, 0, 0.02)), p + d * 0.3 + Vector((0, 0, 0.2))], [0.05, 0.07, 0.03], 5, hell(GELB, 0.9 + 0.12 * (k % 2)))
n.kugel((0.42, 1.0, 0.98), 0.2, 7, 4, lin('a8324a'), 0, 1, 1.5)
for k in range(3):
    n.blatt((0.42, 1.0, 1.08), (math.cos(k * 2.1), math.sin(k * 2.1), 0.3), 0.36, 0.26, lin('d04a5e'), 0.3, 0.8, 1)
for k in range(5):          # Bananen am Boden
    a = k * 1.25
    p = Vector((1.3 + math.cos(a) * 0.18, 0.9 + math.sin(a) * 0.18, 0.08)); d = Vector((math.cos(a), math.sin(a), 0))
    n.rohr([p, p + d * 0.2, p + d * 0.34 + Vector((0, 0, 0.12))], [0.05, 0.08, 0.03], 5, GELB)
fels(n, (-1.2, -0.6, 0.12), 0.42)
fertig(n, "Blick5")

# ---------------------------------------------------------------- 6 Termitenburg
n = neu(7)
def turm(x, y, h, r):
    ph = random.random() * 6
    ri = []
    for i in range(10):
        t = i / 9
        ri.append(n.ring((x + 0.12 * math.sin(t * 4 + ph), y + 0.1 * math.cos(t * 5 + ph), h * t), lambda k, t=t: r * (1 - 0.93 * t ** 1.8) * (1 + 0.1 * math.sin(t * 13 + ph)) * (1 + 0.2 * math.cos(k / 10 * TAU * 5 + ph + t * 1.5)) + 0.02, 10))
    n.loft(ri, lambda p: hell(lin('c9793f'), 0.8 + 0.34 * p.z / h + 0.07 * math.sin(p.z * 9)))
for a in ((0, 0, 3.7, 0.85), (0.95, 0.35, 2.3, 0.6), (-0.9, 0.4, 2.7, 0.62), (0.25, -0.95, 1.5, 0.5), (-0.6, -0.8, 1.0, 0.42)): turm(*a)
for x, y, z, r in ((0.05, 1.04, 0.35, 0.2), (0.95, 1.1, 0.3, 0.14), (-0.95, 1.16, 0.45, 0.13), (0.1, 0.98, 1.35, 0.11)):
    n.loft([n.ring((x, y, z), r, 7, 0, (0, 1, 0.12))], lin('4a2212'))
grashalme(n, (1.5, -0.8, 0), 10, 0.8, lin('c9b04e')); grashalme(n, (-1.6, -0.5, 0), 9, 0.9, lin('bda247'))
fertig(n, "Blick6")

# ---------------------------------------------------------------- 7 Runensteine im Halbkreis
def rune(n, m, nor, g, form, col):
    """leuchtende Striche auf einer senkrechten Fläche, nor = Blickrichtung"""
    nor = Vector(nor).normalized(); re = Vector((0, 0, 1)).cross(nor).normalized(); m = Vector(m) + nor * 0.02
    for (a, b), (c, d) in form:
        p, q = m + re * a * g + Vector((0, 0, b * g)), m + re * c * g + Vector((0, 0, d * g))
        w = (q - p).cross(nor).normalized() * g * 0.075
        n.viereck(p - w, q - w, q + w, p + w, glut(col)); 
RUNEN = [[((0, -.5), (0, .5)), ((0, .5), (.35, .15)), ((0, .1), (.35, -.25))], [((-.3, -.5), (-.3, .5)), ((-.3, .1), (.3, .1)), ((.3, .5), (.3, -.5))],
         [((-.3, -.5), (0, .5)), ((0, .5), (.3, -.5)), ((-.16, 0), (.16, 0))], [((0, -.5), (0, .5)), ((-.3, .2), (0, .5)), ((.3, .2), (0, .5)), ((-.25, -.2), (.25, -.2))], [((-.25, .5), (.25, 0)), ((.25, 0), (-.25, -.5))]]
def menhir(n, x, y, h, b, d, dreh, c, moos):
    ax = Vector((math.cos(dreh), math.sin(dreh), 0)); ay = Vector((-ax.y, ax.x, 0)); neig = random.uniform(-0.06, 0.06)
    ri = []
    for t, f in ((0, 1.0), (0.3, 1.04), (0.8, 0.86), (0.96, 0.6)):
        ri.append([Vector((x, y, h * t)) + ax * (px * b / 2 * f + neig * h * t) + ay * py * d / 2 * f for px, py in ((-1, -.6), (-.6, -1), (.6, -1), (1, -.6), (1, .6), (.6, 1), (-.6, 1), (-1, .6))])
    ri[-1] = [p + Vector((0, 0, (0.12 * h * 0.5) * ((p - Vector((x, y, 0))).dot(ax)))) for p in ri[-1]]
    n.loft(ri, lambda p: moos if p.z > h * 0.86 or p.z < h * 0.12 else hell(c, 0.86 + 0.25 * random.random()))
    return ay, neig, ax
n = neu(8)
for i in range(5):
    a = math.radians(-150 + i * 30) ; x, y = math.cos(a) * 1.95, math.sin(a) * 1.95 + 0.7
    h = [1.7, 2.4, 3.0, 2.2, 1.6][i]
    ay, ne, ax = menhir(n, x, y, h, 0.8, 0.42, a + math.pi / 2, lin('8d97a0'), MOOS2)
    nor = Vector((-math.cos(a), -math.sin(a), 0))
    rune(n, Vector((x, y, h * 0.56)) + ax * ne * h * 0.56 + nor * 0.215, nor, 0.62, RUNEN[i], (0.35, 0.95, 0.85))
n.loft([n.ring((0, 0.7, 0), 0.75, 9), n.ring((0, 0.7, 0.4), 0.66, 9)], lambda p: lin('98a2a8') if p.z > 0.38 else lin('77818a'))
n.loft([n.ring((0, 0.7, 0.42), 0.34, 9), n.ring((0, 0.7, 0.425), 0.24, 9)], glut((0.35, 0.95, 0.85)), False)
fertig(n, "Blick7")

# ---------------------------------------------------------------- 8 Riesen-Orchidee
n = neu(9)
n.rohr([(0, -0.6, 0), (-0.1, -0.7, 0.9), (0, -0.55, 1.8), (0.1, -0.1, 2.5), (0.12, 0.35, 2.65)], [0.16, 0.14, 0.12, 0.1, 0.07], 7, lin('5d8f3c'))
def bluete(n, m, f, g, c1, c2, c3):
    m = Vector(m); f = Vector(f).normalized(); re = Vector((0, 0, 1)).cross(f).normalized(); up = f.cross(re)
    for w, l, b, c in ((90, 1.0, 0.6, c2), (215, 0.95, 0.55, c2), (325, 0.95, 0.55, c2), (20, 1.05, 1.0, c1), (160, 1.05, 1.0, c1)):
        d = re * math.cos(math.radians(w)) + up * math.sin(math.radians(w)); q = f.cross(d)
        B = [m + d * l * g * t + q * s * b * g * 0.5 * br + f * (0.16 * g * math.sin(t * 3)) for t, br, s in ((0.02, 0.3, 1), (0.02, 0.3, -1), (0.5, 1, 1), (0.5, 1, -1), (0.85, 0.7, 1), (0.85, 0.7, -1))]
        mi = [m + d * l * g * t + f * (0.16 * g * math.sin(t * 3) - 0.07 * g) for t in (0.02, 0.5, 0.85)]; sp = m + d * l * g * 1.05 + f * -0.02
        for i in (0, 1):
            cc = hell(c, 1.0 + 0.12 * i)
            n.viereck(mi[i], mi[i + 1], B[i * 2 + 2], B[i * 2], cc); n.viereck(mi[i + 1], mi[i], B[i * 2 + 1], B[i * 2 + 3], hell(cc, 0.88))
        n.tri(mi[2], sp, B[4], c); n.tri(mi[2], B[5], sp, hell(c, 0.88))
    n.klump(m + f * 0.1 * g - up * 0.1 * g, 0.2 * g, c3, 0.8, 0.1)
    for s in (-1, 1):
        n.blatt(m + f * 0.08 * g - up * 0.15 * g, f * 0.9 + re * 0.55 * s - up * 0.6, 0.62 * g, 0.34 * g, c3, 0.4, -0.5, 1)
bluete(n, (0.13, 0.5, 2.55), (0.1, 1, 0.12), 1.25, lin('ee7fb8'), lin('f7b6d8'), lin('b3266e'))
bluete(n, (-0.42, -0.35, 1.55), (-0.7, 0.9, 0.2), 0.6, lin('ee7fb8'), lin('f7b6d8'), lin('b3266e'))
bluete(n, (0.5, -0.3, 1.2), (0.9, 0.7, 0.2), 0.5, lin('f3a4cd'), lin('fbd2e6'), lin('b3266e'))
for i in range(7):
    a = i / 7 * TAU
    n.blatt((0, -0.6, 0.03), (math.cos(a), math.sin(a), 0.75), 1.9, 0.6, hell(lin('4f8f4a'), 0.85 + 0.06 * (i % 3)), 0.3, 1.2, 3)
fels(n, (0.9, -1.3, 0.12), 0.45); fels(n, (-1.1, 0.7, 0.1), 0.35)
fertig(n, "Blick8")

# ---------------------------------------------------------------- 9 roter Felsbogen (man kann durchgehen)
n = neu(10)
ri = []
for i in range(13):
    t = i / 12; a = math.pi * (1 - t)
    m = Vector((math.cos(a) * 1.85, 0.1 * math.sin(i), max(0.0, math.sin(a)) ** 0.8 * 3.0))
    d = Vector((math.sin(a), 0, -math.cos(a)))
    r = 0.62 - 0.2 * math.sin(math.pi * t) + 0.1 * random.random()
    ri.append(n.ring(m, lambda k: r * random.uniform(0.88, 1.14), 8, 0, d))
SCHICHT = [lin('b5583a'), lin('d17a4e'), lin('9c4530'), lin('e29a68')]
n.loft(ri, lambda p: hell(Vector(SCHICHT[2]).lerp(Vector(SCHICHT[3]), 0.5 + 0.5 * math.sin(p.z * 3.2)), random.uniform(0.9, 1.1)), True, True)
for x, y, r in ((-2.1, 0.55, 0.42), (2.05, -0.5, 0.45), (-1.7, -0.75, 0.32), (1.5, 0.8, 0.28)):
    n.klump((x, y, r * 0.4), r, lambda nn, p: SCHICHT[1] if nn.z > 0.3 else SCHICHT[2], 0.8, 0.2)
for x in (-0.7, 0.1, 0.8):
    for k in range(3): n.blatt((x + k * 0.12, 0.35 - 0.3 * k, 3.05 - 0.25 * abs(x)), (0.3 * (k - 1), 0.8 * (1 - k), 0.1), 0.9, 0.18, LAUB, 0.2, 2.2, 2)
fertig(n, "Blick9")

# ---------------------------------------------------------------- 10 halb versunkenes Boot mit Laterne
n = neu(11)
BO = lin('7a5636'); neig = 0.2
def bo(p): # Boot kippt: Heck im Schlamm
    x, y, z = p
    return Vector((x + z * 0.18, y * math.cos(neig) - z * math.sin(neig), y * math.sin(neig) + z * math.cos(neig) - 0.05))
sp = []
for t, w, h in ((-2.2, 0.55, 0.85), (-1.3, 0.8, 0.72), (0, 0.9, 0.66), (1.2, 0.68, 0.74), (2.1, 0.12, 1.02)):
    sp.append([bo((-w, t, h)), bo((-w * 0.75, t, 0.25)), bo((0, t, 0.0)), bo((w * 0.75, t, 0.25)), bo((w, t, h))])
for i in range(4):
    for k in range(4):
        a, b, c, d = sp[i][k], sp[i + 1][k], sp[i + 1][k + 1], sp[i][k + 1]
        f = hell(BO, 0.85 + 0.2 * ((i + k) % 2)); g = MOOS2 if (i == 0 and k in (0, 3)) else f
        n.viereck(a, d, c, b, g); s = Vector((0, 0, 0.05)); n.viereck(a + s, b + s, c + s, d + s, hell(BO, 0.6))
for i in range(4):
    for k in (0, 4):
        stange(n, sp[i][k], sp[i + 1][k], 0.055, hell(HELLH, 0.75), 5)
n.viereck(sp[0][0], sp[0][2], sp[0][4], (sp[0][0] + sp[0][4]) / 2, BO); n.tri(sp[0][0], sp[0][1], sp[0][2], BO); n.tri(sp[0][2], sp[0][3], sp[0][4], BO)
for t in (-1.0, 0.6):
    kasten(n, bo((0, t, 0.5)), (1.45, 0.3, 0.06), HELLH)
stange(n, (0.75, 0.6, 0.0), (0.95, 0.75, 2.5), 0.06, HOLZ2); stange(n, (0.95, 0.75, 2.45), (0.4, 1.05, 2.55), 0.04, HOLZ2, 5)
kasten(n, (0.4, 1.05, 2.02), (0.3, 0.3, 0.05), lin('3b3330')); kasten(n, (0.4, 1.05, 2.07), (0.22, 0.22, 0.26), glut((1.0, 0.72, 0.3)) [:3]); kasten(n, (0.4, 1.05, 2.33), (0.32, 0.32, 0.12), lin('3b3330'), 0, None, 0.3)
for (x, y, z, w) in ((0.4, 1.165, 2.2, 0), (0.4, 0.935, 2.2, 2), (0.515, 1.05, 2.2, 1), (0.285, 1.05, 2.2, 3)):
    q = Vector((0.1, 0, 0)) if w % 2 == 0 else Vector((0, 0.1, 0)); u = Vector((0, 0, 0.11)); p = Vector((x, y, z))
    n.viereck(p - q - u, p + q - u, p + q + u, p - q + u, glut((1.0, 0.7, 0.28)))
for x, y in ((-1.4, -1.2), (1.5, -1.0), (-1.3, 1.5)):
    for k in range(6):
        a = random.random() * TAU; h = random.uniform(1.1, 1.7); p = Vector((x + math.cos(a) * 0.22, y + math.sin(a) * 0.22, 0))
        n.blatt(p, (math.cos(a) * 0.18, math.sin(a) * 0.18, 1), h, 0.09, lin('8fa04a'), 0.2, 0.15, 1)
        if k < 2: stange(n, p + Vector((0.05, 0, 0)), p + Vector((0.05, 0, h * 0.8)), 0.02, lin('8fa04a'), 4); stange(n, p + Vector((0.05, 0, h * 0.78)), p + Vector((0.05, 0, h * 0.78 + 0.3)), 0.055, lin('6b3f22'), 6)
fertig(n, "Blick10")

# ---------------------------------------------------------------- 11 Steingesicht, halb eingewachsen
n = neu(12)
SG = lin('7f8a78'); SG2 = lin('66705f')
ri = []
for h, b, t in ((0, 1.45, 1.05), (0.5, 1.5, 1.15), (1.2, 1.42, 1.12), (2.0, 1.45, 1.1), (2.7, 1.3, 0.98), (3.1, 0.9, 0.7)):
    ri.append([Vector((math.copysign(abs(math.cos(a)) ** 0.6, math.cos(a)) * b, math.copysign(abs(math.sin(a)) ** 0.6, math.sin(a)) * t * 0.9 - 0.3, h)) for a in [i / 12 * TAU + 0.26 for i in range(12)]])
n.loft(ri, lambda p: MOOS if p.z > 2.9 or (p.z > 2.2 and p.x < -0.6) else (MOOS2 if p.z < 0.3 else hell(SG, 0.88 + 0.2 * random.random())))
Y = 0.78
kasten(n, (0, Y - 0.05, 2.05), (2.3, 0.5, 0.34), SG)                       # Brauen
kasten(n, (0, Y + 0.02, 1.05), (0.52, 0.62, 1.05), hell(SG, 1.06), 0, None, 0.62)      # Nase
for x in (-0.68, 0.68):
    kasten(n, (x, Y - 0.1, 1.55), (0.62, 0.42, 0.46), lin('2f3a30')); kasten(n, (x, Y + 0.0, 1.62), (0.3, 0.3, 0.26), glut((0.7, 1.0, 0.4))[:3])
    p = Vector((x, Y + 0.155, 1.75)); n.viereck(p + Vector((0.14, 0, -0.12)), p + Vector((-0.14, 0, -0.12)), p + Vector((-0.14, 0, 0.12)), p + Vector((0.14, 0, 0.12)), glut((0.7, 1.0, 0.35)))
    kasten(n, (x * 2.18, 0.0, 1.0), (0.3, 0.6, 1.25), SG2)                  # Ohren
kasten(n, (0, Y - 0.05, 0.42), (1.35, 0.5, 0.2), SG2); kasten(n, (0, Y - 0.07, 0.62), (1.2, 0.42, 0.1), lin('2f3a30')); kasten(n, (0, Y - 0.05, 0.72), (1.3, 0.5, 0.18), SG2)
for x, l in ((-1.1, 1.9), (-0.55, 1.0), (0.95, 1.5), (1.3, 2.1), (0.2, 0.7)):   # Ranken
    p = Vector((x, 0.72 - 0.25 * abs(x), 3.0 - 0.25 * abs(x)))
    for k in range(int(l / 0.24)):
        q = p + Vector((0.06 * math.sin(k * 1.7), 0.16 + 0.05 * (k > 2), -0.24 * k)); n.blatt(q, (0.5 * (-1) ** k, 0.7, -0.5), 0.36, 0.22, hell(LAUB, 0.8 + 0.1 * (k % 3)), 0.2, 0.3, 1)
for i in range(8):
    n.blatt((-0.4 + 0.12 * i, -0.4, 2.95), (math.cos(i * 0.8), math.sin(i * 0.8), 1), 0.9, 0.24, LAUB2, 0.2, 1.4, 2)
fels(n, (1.75, 0.9, 0.12), 0.4); fels(n, (-1.8, 0.7, 0.1), 0.36)
fertig(n, "Blick11")

# ---------------------------------------------------------------- 12 Steinturm und schwarzer Baum
n = neu(13)
z = 0.0; FL = lin('a3a099')
for i, r in enumerate((1.05, 0.85, 0.72, 0.5, 0.38, 0.22)):
    z += r * 0.42
    n.klump((0.55 + 0.12 * math.sin(i * 2.2), 0.3 + 0.1 * math.cos(i * 1.7), z), r, stein(lin('8a9a6a') if i < 2 else hell(FL, 1.15), hell(FL, 0.94 + 0.04 * (i % 3)), hell(FL, 0.68)), 0.52, 0.09); z += r * 0.42
SW = lin('3a3238')
def ast(n, p, d, l, r, tiefe):
    p = Vector(p); d = Vector(d).normalized(); e = p + d * l
    n.rohr([p, p + d * l * 0.5 + Vector((0.06 * math.sin(l * 9), 0.05, 0)), e], [r, r * 0.8, r * 0.55], 6 if tiefe < 2 else 4, SW)
    if tiefe < 3:
        for s in range(3 if tiefe == 0 else 2):
            a = random.random() * TAU
            ast(n, e, d + Vector((math.cos(a) * 0.8, math.sin(a) * 0.8, 0.25)), l * 0.62, r * 0.55, tiefe + 1)
ast(n, (-1.0, -0.6, 0), (-0.05, 0, 1), 1.7, 0.24, 0)
for a in range(5): n.rohr([(-1, -0.6, 0.45), (-1 + 0.55 * math.cos(a * 1.26), -0.6 + 0.55 * math.sin(a * 1.26), 0.0)], [0.14, 0.05], 5, SW)
fertig(n, "Blick12")

# ---------------------------------------------------------------- 14 Laubhaufen mit Rechen und Schubkarre
n = neu(14)
H14 = [lin('d9591f'), lin('eb9a2c'), lin('b53a22'), lin('e8bf45'), lin('c8752a')]
n.loft([n.ring((-0.45, 0, h), lambda k: r * random.uniform(0.9, 1.1), 11) for h, r in ((0, 1.6), (0.35, 1.35), (0.75, 0.9), (1.05, 0.4))], lambda p: hell(H14[4], random.uniform(0.75, 1.1)))
for i in range(150):
    a = random.random() * TAU; t = random.random() ** 0.8; r = 1.75 * t; h = 1.12 * max(0, 1 - (r / 1.6) ** 1.6)
    p = Vector((-0.45 + math.cos(a) * r, math.sin(a) * r, h + 0.03)); b = random.random() * TAU
    n.blatt(p, (math.cos(b), math.sin(b), random.uniform(0.1, 0.8)), 0.3, 0.24, random.choice(H14), 0.3, 0.3, 1)
stange(n, (0.15, 1.35, 0.02), (-0.55, 0.1, 2.0), 0.035, HELLH, 5)
stange(n, (-0.15, 1.5, 0.05), (0.5, 1.25, 0.05), 0.035, HOLZ2, 5)
for i in range(6): stange(n, (-0.12 + i * 0.12, 1.49 - i * 0.045, 0.05), (-0.06 + i * 0.12, 1.66 - i * 0.045, 0.0), 0.015, lin('6b6f75'), 4)
KA = lin('4f7f8f')
u = [(1.35, -0.85, 0.42), (1.95, -0.85, 0.42), (1.95, 0.0, 0.42), (1.35, 0.0, 0.42)]; o = [(1.15, -1.1, 0.8), (2.15, -1.1, 0.8), (2.15, 0.25, 0.8), (1.15, 0.25, 0.8)]
n.loft([[Vector(p) for p in u], [Vector(p) for p in o]], KA, False, True); n.loft([[Vector(p) * 1 + Vector((0, 0, -0.06)) for p in o]], H14[1])
for i in range(16): n.blatt((1.3 + random.random() * 0.7, -0.9 + random.random(), 0.78), (random.random() - .5, random.random() - .5, 0.7), 0.3, 0.24, random.choice(H14), 0.3, 0.3, 1)
n.rohr([(1.57, -1.25, 0.26), (1.73, -1.25, 0.26)], [0.26, 0.26], 10, lin('3b3330')); n.loft([n.ring((1.57, -1.25, 0.26), 0.26, 10, 0, (-1, 0, 0))], lin('3b3330'))
for x in (1.4, 1.9): stange(n, (x, -1.25, 0.28), (x, 1.05, 0.62), 0.035, HOLZ, 5); stange(n, (x, 0.05, 0.45), (x, 0.15, 0.0), 0.03, HOLZ2, 5)
fertig(n, "Blick14")

# ---------------------------------------------------------------- 16 Basaltsäulen mit Glut
n = neu(15)
i = 0
for q in range(-3, 4):
    for r in range(-3, 4):
        x, y = q * 0.62 + r * 0.31, r * 0.54
        d = math.hypot(x, y)
        if d > 1.75: continue
        h = max(0.2, 3.0 - d * 1.35 + random.uniform(-0.35, 0.4)); i += 1
        kopf = random.random() < 0.3 and d > 0.4
        c = lin('716468')
        n.loft([n.ring((x, y, 0), 0.32, 6, math.pi / 6), n.ring((x, y, h), 0.305, 6, math.pi / 6)], lambda p, c=c, h=h: hell(c, 0.75 + 0.4 * random.random()) if p.z < h - 0.01 else hell(c, 1.7), not kopf)
        if kopf:
            n.loft([n.ring((x, y, h), 0.305, 6, math.pi / 6), n.ring((x, y, h - 0.08), 0.22, 6, math.pi / 6)], lambda p, h=h: glut((1.0, 0.36, 0.06)))
for k in range(10):         # Glutspalten am Fuß
    a = k / 10 * TAU + 0.2
    p, q = Vector((math.cos(a) * 1.75, math.sin(a) * 1.75, 0.03)), Vector((math.cos(a + 0.25) * 2.5, math.sin(a + 0.25) * 2.5, 0.03))
    w = Vector((-math.sin(a), math.cos(a), 0)) * 0.1
    n.tri(p - w, q, p + w, glut((1.0, 0.36, 0.06)))
fertig(n, "Blick16")

# ---------------------------------------------------------------- 17 verkohlter Stumpf mit frischem Trieb
n = neu(16)
KO = lin('45403f'); ASCHE = lin('a9a59e')
ob = [1.9 + 0.9 * abs(math.sin(i * 1.9)) * (1 if i % 2 else 0.45) for i in range(12)]
def r17(h): return lambda i: (0.95 + 0.4 * max(0, 1 - h / 0.7) * (1 if i % 3 == 0 else 0.4) - 0.06 * h)
ri = [n.ring((0, 0, h), r17(h), 12) for h in (0, 0.4, 1.0, 1.5)]
ri.append([Vector((p.x * 0.96, p.y * 0.96, ob[i])) for i, p in enumerate(ri[-1])])
n.loft(ri, lambda p: hell(KO, 0.8 + 0.5 * random.random()) if random.random() > 0.12 else ASCHE, False)
inn = [Vector((p.x * 0.78, p.y * 0.78, p.z - 0.05)) for p in ri[-1]]
n.loft([ri[-1], inn], hell(HOLZ2, 1.2), False); n.loft([inn, n.ring((0, 0, 1.15), 0.66, 12)], hell(KO, 0.6), False); n.loft([n.ring((0, 0, 1.15), 0.68, 12)], lin('5a4632'))
GR = lin('7ed143')
n.rohr([(0, 0, 1.1), (0.06, 0.05, 1.9), (-0.03, 0, 2.7), (0.04, 0.03, 3.3)], [0.09, 0.07, 0.055, 0.03], 6, lin('8fae4a'))
for i in range(13):
    a = i * 2.4; z = 1.7 + i * 0.13
    n.blatt((0, 0.02, z), (math.cos(a), math.sin(a), 0.8), 0.85 - 0.025 * i, 0.4, hell(GR, 0.85 + 0.08 * (i % 3)), 0.3, 0.8, 2)
for x, y in ((1.5, 0.7), (-1.4, 0.9), (0.6, -1.6)):
    for k in range(4): n.blatt((x, y, 0), (math.cos(k * 1.6), math.sin(k * 1.6), 1.1), 0.38, 0.17, GR, 0.3, 0.6, 1)
stange(n, (-1.9, -0.6, 0.18), (-0.5, -1.9, 0.18), 0.19, KO, 7)
fertig(n, "Blick17")

# ---------------------------------------------------------------- 18 aufgebrochene Geode
n = neu(17)
def halbe(n, m, r, offen, drehn):
    m = Vector(m); q = Vector(offen).normalized().to_track_quat('Z', 'Y')
    ri = []
    for h in (-1.0, -0.8, -0.45, 0.0, 0.22):
        rr = math.sqrt(max(0.02, 1 - h * h)) * r
        ri.append([m + q @ Vector((math.cos(i / 11 * TAU) * rr * (1 + 0.06 * math.sin(i * 2.7)), math.sin(i / 11 * TAU) * rr * (1 + 0.06 * math.cos(i * 1.9)), h * r)) for i in range(11)])
    n.loft(ri, lambda p: hell(lin('77808c'), 0.8 + 0.4 * random.random()), False, True)
    def innen(f, tief): return [m + q @ Vector((math.cos(i / 11 * TAU) * r * f, math.sin(i / 11 * TAU) * r * f, r * tief)) for i in range(11)]
    n.loft([ri[-1], innen(0.84, 0.18)], lin('e8f3fb'), False); n.loft([innen(0.84, 0.18), innen(0.7, -0.15), innen(0.35, -0.42)], lambda p: hell(lin('4f8fd6'), 0.8 + 0.5 * random.random()))
    for i in range(16):
        a = i * 2.4; f = 0.72 * math.sqrt((i + 0.5) / 16)
        fuss = m + q @ Vector((math.cos(a) * f * r, math.sin(a) * f * r, r * (-0.45 + 0.4 * f))); d = q @ Vector((-math.cos(a) * 0.35 * f, -math.sin(a) * 0.35 * f, 1)); l = r * random.uniform(0.35, 0.65)
        b = r * 0.1; c = [(0.45, 0.85, 1.0), (0.62, 0.6, 1.0), (0.75, 0.97, 1.0)][i % 3]
        n.rohr([fuss, fuss + d.normalized() * l * 0.7, fuss + d.normalized() * l], [b, b * 0.95, 0.01], 5, lambda p, c=c: glut(c) if random.random() < 0.45 else c, False)
halbe(n, (0, -0.25, 1.15), 1.5, (0.15, 1, 0.38), 0); halbe(n, (1.35, 1.15, 0.42), 0.72, (-0.55, 0.5, 0.9), 0)
for x, y, h in ((-1.6, 0.8, 0.9), (-1.9, 0.3, 0.55), (-1.25, 1.2, 0.5)):
    n.rohr([(x, y, 0), (x - 0.08, y + 0.05, h * 0.75), (x - 0.1, y + 0.06, h)], [0.16, 0.15, 0.01], 6, lambda p: (0.5, 0.85, 1.0) if random.random() < 0.6 else glut((0.5, 0.85, 1.0)))
fertig(n, "Blick18")

# ---------------------------------------------------------------- 21 rundes Mondtor
n = neu(18)
ROT = lin('b8433a')
ri0 = []
R0, R1 = 1.35, 1.72
def tor(f, y): return [Vector((math.cos(a) * f, y, 1.62 + math.sin(a) * f)) for a in [i / 24 * TAU for i in range(24)]]
a, b, c, d = tor(R0, 0.22), tor(R1, 0.22), tor(R1, -0.22), tor(R0, -0.22)
for (p, q, cc) in ((a, b, lin('efe6da')), (b, c, lin('cfc3b4')), (c, d, lin('efe6da')), (d, a, ROT)):
    for i in range(24):
        j = (i + 1) % 24
        n.viereck(p[i], q[i], q[j], p[j], hell(cc, 0.9 + 0.1 * (i % 2)))
for s in (-1, 1):           # Mauerflügel und Dachpfanne
    kasten(n, (s * 1.95, 0, 0), (0.75, 0.4, 1.55), lin('efe6da')); kasten(n, (s * 2.0, 0, 1.55), (0.95, 0.66, 0.16), ROT, 0, None, 0.8)
kasten(n, (0, 0, 0), (2.4, 0.62, 0.2), GRAU, 0, hell(GRAU, 1.15))
kasten(n, (0, 0, 3.3), (1.8, 0.8, 0.14), ROT); kasten(n, (0, 0, 3.44), (1.3, 0.6, 0.2), hell(ROT, 0.9), 0, None, 0.5)
RO = lin('f6b2c8')
n.rohr([(1.7, -0.5, 0), (1.75, -0.55, 1.4), (1.35, -0.5, 2.6), (0.7, -0.35, 3.3)], [0.17, 0.13, 0.1, 0.05], 6, lin('6b4038'))
for x, y, z, r in ((0.5, -0.4, 3.75, 0.5), (1.1, -0.55, 3.35, 0.55), (1.6, -0.5, 2.8, 0.42), (-0.05, -0.35, 3.85, 0.34)):
    n.klump((x, y, z), r, lambda nn, p: hell(RO, 1.0 + 0.2 * max(0, nn.z)) if random.random() > 0.2 else lin('fbe3ea'), 0.8, 0.16)
for i in range(26):
    n.blatt((random.uniform(-1.6, 1.6), random.uniform(-1.6, 1.6), 0.03), (random.random() - .5, random.random() - .5, 0.15), 0.16, 0.12, RO, 0.2, 0.2, 1)
for x in (-1.5, 1.45):      # Laternen
    kasten(n, (x, 1.1, 0), (0.42, 0.42, 0.5), GRAU, 0, None, 0.7); kasten(n, (x, 1.1, 0.5), (0.36, 0.36, 0.3), hell(GRAU, 1.1)); kasten(n, (x, 1.1, 0.8), (0.62, 0.62, 0.18), GRAU2, 0, None, 0.25)
    for w in range(4):
        dd = Vector((math.cos(w * math.pi / 2), math.sin(w * math.pi / 2), 0)); q = Vector((-dd.y, dd.x, 0)) * 0.11; p = Vector((x, 1.1, 0.65)) + dd * 0.185; u = Vector((0, 0, 0.1))
        n.viereck(p - q - u, p + q - u, p + q + u, p - q + u, glut((1.0, 0.72, 0.4)))
fertig(n, "Blick21")

# ---------------------------------------------------------------- 22 goldene Axt im Stumpf
n = neu(19)
GO = lin('f0b928'); GO2 = lin('fbe07a'); GO3 = lin('b97f18')
n.loft([n.ring((0, 0, h), lambda i, h=h: (0.92 + 0.5 * max(0, 1 - h / 0.5) * (i % 2)) , 12) for h in (0, 0.3, 0.85)], lambda p: hell(lin('8a5a2c'), 0.8 + 0.4 * random.random()), False)
for r0, r1, c in ((0.92, 0.8, lin('8a5a2c')), (0.8, 0.55, lin('e0b06a')), (0.55, 0.3, lin('c98f48')), (0.3, 0.02, lin('e8bd7a'))):
    n.loft([n.ring((0, 0, 0.85), r0, 12), n.ring((0, 0, 0.85), r1, 12)], c, False)
S = Vector((0.05, 0, 0.85)); ho = Vector((-0.42, 0, 1)).normalized(); vo = Vector((0, 0, 1)).cross(ho); quer = Vector((0, 1, 0)); sch = quer.cross(ho)
kopf = S + ho * 0.35
n.rohr([kopf - sch * 0.0 + ho * -0.05, kopf + ho * 1.0, kopf + ho * 1.8, kopf + ho * 2.25], [0.085, 0.07, 0.08, 0.1], 7, lambda p: lin('7c3f22') if int(p.z * 5) % 4 else GO)
def klinge(dy):
    u = kopf + quer * dy
    return [u + sch * -0.3 + ho * 0.2, u + sch * 0.28 + ho * 0.24, u + sch * 0.75 + ho * 0.5, u + sch * 0.9 + ho * 0.0, u + sch * 0.72 + ho * -0.55, u + sch * 0.25 + ho * -0.2, u + sch * -0.3 + ho * -0.18]
S1, S2 = klinge(0.13), klinge(-0.13)
for i in (2, 3, 4): S1[i] -= quer * 0.115; S2[i] += quer * 0.115
for P, cc in ((S1, GO), (S2, hell(GO, 0.92))):
    m = kopf + sch * 0.2 + quer * (0.13 if P is S1 else -0.13)
    for i in range(7):
        j = (i + 1) % 7; f = GO2 if i in (2, 3) else (GO3 if i in (6,) else cc)
        (n.tri(m, P[j], P[i], f) if P is S1 else n.tri(m, P[i], P[j], f))
for i in range(7): n.viereck(S1[i], S1[(i + 1) % 7], S2[(i + 1) % 7], S2[i], GO3)
for i in range(8):
    a = i / 8 * TAU + 0.3
    n.klump((math.cos(a) * 1.45, math.sin(a) * 1.45, 0.08), random.uniform(0.12, 0.24), lambda nn, p: GO2 if nn.z > 0.4 else GO, 0.8, 0.2)
grashalme(n, (1.2, 0.9, 0), 8, 0.7, lin('d9b23c')); grashalme(n, (-1.3, -0.8, 0), 8, 0.7, lin('d9b23c'))
fertig(n, "Blick22")

# ---------------------------------------------------------------- 23 gefallener Stern im Krater
n = neu(20)
KR = lin('46507a')
n.loft([n.ring((0, 0, h), lambda i, r=r: r * random.uniform(0.94, 1.08), 14) for h, r in ((0.0, 2.45), (0.42, 1.95), (0.4, 1.7), (0.06, 1.15), (0.05, 0.1))], lambda p: hell(KR, 0.75 + 0.45 * random.random()), False)
def stern(n, m, r, d1, d2, dick, c, cg):
    m = Vector(m); d1 = Vector(d1).normalized(); d2 = Vector(d2).normalized(); f = d1.cross(d2).normalized(); d2 = f.cross(d1)
    ps = [m + (d1 * math.sin(i / 10 * TAU) + d2 * math.cos(i / 10 * TAU)) * (r if i % 2 == 0 else r * 0.5) for i in range(10)]
    for s in (1, -1):
        for i in range(10):
            a, b = ps[i], ps[(i + 1) % 10]
            t = m + f * dick * s
            n.tri(*((t, b, a) if s > 0 else (t, a, b)), glut(c) if i % 2 else glut(cg))
stern(n, (0, 0, 1.15), 1.3, (1, 0.1, 0.25), (-0.2, -0.25, 1), 0.42, (1.0, 0.82, 0.36), (1.0, 0.93, 0.62))
for i in range(7):
    a = i / 7 * TAU; stern(n, (math.cos(a) * 2.0, math.sin(a) * 2.0, 0.55), 0.16, (math.cos(a), 0.3, 0.5), (0, 0.2, 1), 0.07, (0.7, 0.85, 1.0), (0.85, 0.93, 1.0))
fertig(n, "Blick23")

# ---------------------------------------------------------------- 25 Runen-Tor
n = neu(21)
VI = lin('6a5a78'); LI = (0.72, 0.32, 1.0)
for s in (-1, 1):
    menhir(n, s * 1.75, 0, 3.6, 0.95, 0.7, 0.0, VI, lin('54707a'))
    for k, z in enumerate((0.95, 1.75, 2.55)):
        for yy in (1, -1): rune(n, (s * 1.75, yy * 0.375, z), (0, yy, 0), 0.52, RUNEN[(k + (s > 0) * 2) % 5], LI)
kasten(n, (0.04, 0, 3.42), (4.5, 0.8, 0.62), VI, 0.03, lin('54707a'), 0.94)
for yy in (1, -1): rune(n, (0, yy * 0.42, 3.73), (0, yy, 0), 0.44, RUNEN[3], LI)
n.loft([n.ring((0, 0, 0.0), 1.15, 12), n.ring((0, 0, 0.1), 1.05, 12)], hell(VI, 0.9)); n.loft([n.ring((0, 0, 0.11), 0.85, 12), n.ring((0, 0, 0.11), 0.72, 12)], glut(LI), False)
for i in range(6):
    a = i / 6 * TAU; p, q = Vector((math.cos(a) * 0.62, math.sin(a) * 0.62, 0.11)), Vector((math.cos(a) * 0.2, math.sin(a) * 0.2, 0.11)); w = Vector((-math.sin(a), math.cos(a), 0)) * 0.05
    n.viereck(p - w, p + w, q + w, q - w, glut(LI))
for x, y, r in ((-2.2, 0.75, 0.3), (2.25, -0.7, 0.34), (-1.3, -0.85, 0.24)): fels(n, (x, y, r * 0.4), r, stein(lin('54707a'), VI, hell(VI, 0.7)))
fertig(n, "Blick25")

# ---------------------------------------------------------------- Holzlaster in jeder Zone (main._truck), vorne +Y, Maße wie die Kollision dort
n = neu(22)
OR = lin('d8702c'); OR2 = lin('b85620'); CR = lin('f1e3c2'); DU = lin('4a4a50'); GL = lin('9fd0dc'); RAD = lin('3a383c')
def prisma(n, prof, b, col, dach=None):
    """Seitenprofil (y, z) quer über die Breite b gezogen; dach = Farbe für Flächen, die nach oben zeigen"""
    l = [Vector((-b / 2, y, z)) for y, z in prof]; r = [Vector((b / 2, y, z)) for y, z in prof]; k = len(prof)
    for i in range(k):
        j = (i + 1) % k; hoch = (prof[j][0] - prof[i][0]) < -0.2 and abs(prof[j][1] - prof[i][1]) < 0.25
        n.viereck(l[i], r[i], r[j], l[j], dach if hoch and dach else col)
    for i in range(1, k - 1): n.tri(l[0], l[i], l[i + 1], hell(col, 0.9)); n.tri(r[0], r[i + 1], r[i], hell(col, 0.9))
prisma(n, [(-3.5, 0.75), (4.6, 0.75), (4.6, 1.05), (-3.5, 1.05)], 1.7, DU)                       # Rahmen
prisma(n, [(2.45, 0.85), (4.75, 0.85), (4.8, 1.75), (4.5, 1.95), (4.0, 2.95), (3.8, 3.1), (2.45, 3.1)], 2.7, OR, CR)  # Kabine
prisma(n, [(2.35, 3.08), (4.15, 3.08), (4.05, 3.28), (2.35, 3.28)], 2.85, CR, CR)                 # Dach
q = [Vector((-1.12, 4.49, 2.02)), Vector((1.12, 4.49, 2.02)), Vector((1.0, 4.08, 2.86)), Vector((-1.0, 4.08, 2.86))]; v = Vector((0, 0.05, 0.02))
n.viereck(*[a + v for a in q], GL); n.viereck(Vector((-0.75, 4.46, 2.16)) + v * 1.3, Vector((-0.45, 4.46, 2.16)) + v * 1.3, Vector((0.05, 4.13, 2.8)) + v * 1.3, Vector((-0.25, 4.13, 2.8)) + v * 1.3, lin('dff3f5'))
for s in (-1, 1):
    x = s * 1.365
    n.viereck((x, 2.75, 2.0), (x, 4.2, 2.0), (x, 3.85, 2.8), (x, 2.75, 2.8), GL); n.viereck((x, 2.7, 1.0), (x, 3.0, 1.0), (x, 3.0, 1.12), (x, 2.7, 1.12), OR2)
    kasten(n, (s * 1.38, 3.2, 1.72), (0.06, 0.3, 0.07), CR)
    stange(n, (s * 1.3, 4.35, 2.3), (s * 1.62, 4.45, 2.35), 0.03, DU, 4); kasten(n, (s * 1.66, 4.45, 2.1), (0.08, 0.26, 0.5), DU)
    n.rohr([(s * 0.95, 4.72, 1.42), (s * 0.95, 4.86, 1.42)], [0.23, 0.25], 8, CR); n.loft([n.ring((s * 0.95, 4.865, 1.42), 0.19, 8, 0, (0, 1, 0))], glut((1.0, 0.86, 0.5)))
    kasten(n, (s * 1.28, 3.75, 1.02), (0.5, 1.5, 0.16), OR2)                                      # Kotflügel
    stange(n, (s * 1.1, 2.3, 1.2), (s * 1.1, 2.3, 3.75), 0.08, lin('9aa0a6'), 7)                    # Auspuff
    for y in (3.7, -0.9, -2.35):
        a, b = sorted((s * 1.0, s * 1.5)); n.rohr([(a, y, 0.6), (b, y, 0.6)], [0.6, 0.6], 12, RAD); n.loft([n.ring((a, y, 0.6), 0.6, 12, 0, (-1, 0, 0))], RAD)
        n.loft([n.ring((s * 1.505, y, 0.6), 0.33, 8, 0, (s, 0, 0))], CR); n.loft([n.ring((s * 1.515, y, 0.6), 0.13, 8, 0, (s, 0, 0))], OR2)
    for y in (1.9, -0.4, -3.0):
        kasten(n, (s * 1.4, y, 1.2), (0.16, 0.18, 2.0), OR2)                                         # Rungen
    kasten(n, (s * 1.0, -3.52, 0.95), (0.3, 0.06, 0.16), lin('c22a20'))
for i in range(5): kasten(n, (0, 4.78, 1.08 + i * 0.13), (1.2, 0.08, 0.06), CR)                     # Kühlergrill
kasten(n, (0, 4.82, 0.72), (2.7, 0.22, 0.26), CR)
kasten(n, (0, -0.55, 1.05), (2.8, 5.9, 0.16), HOLZ2, 0, HOLZ); kasten(n, (0, 2.32, 1.2), (2.8, 0.14, 1.9), OR2)
for x, z in ((-0.95, 1.6), (-0.32, 1.6), (0.32, 1.6), (0.95, 1.6), (-0.64, 2.14), (0.0, 2.14), (0.64, 2.14), (-0.32, 2.68), (0.32, 2.68)):
    r = random.uniform(0.28, 0.32); a, b = -3.45 + random.uniform(-0.1, 0.15), 2.05; f = hell(lin('8a5a34'), random.uniform(0.85, 1.15))
    n.rohr([(x, a, z), (x, b, z)], [r, r], 9, f, False)
    for y, d in ((a, -1), (b, 1)): n.loft([n.ring((x, y, z), r, 9, 0, (0, d, 0)), n.ring((x, y, z), r * 0.8, 9, 0, (0, d, 0))], hell(f, 0.8), False); n.loft([n.ring((x, y, z), r * 0.8, 9, 0, (0, d, 0))], HELLH)
for y in (1.2, -1.9): n.rohr([(-1.32, y, 1.35), (-1.2, y, 2.2), (-0.55, y, 3.02), (0.55, y, 3.02), (1.2, y, 2.2), (1.32, y, 1.35)], [0.035] * 6, 4, SEIL)
fertig(n, "Holzlaster")

raus(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models", "blickfang.glb"), out)
