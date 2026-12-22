# Update 149 "Späte Zonen": sechs große Entdeckungen für die Zonen 8, 11, 14, 17, 20 und 23 -> models/spaetzonen.glb, icons/sz_<Zone>.png
# Netz-Baukasten wie art/blickfang.py (gleicher Shader): Farbe je Dreieck, Alpha 0 = leuchtet. Blender: vorne +Y (Godot -Z).
# Winkel wie in den spaet_*.gd: 0 = vorne, dann nach +X. Aufruf: python art/spaetzonen.py [Ordner für Vorschau-Bilder]
import os, sys, math, random, subprocess
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
import bpy
from mathutils import Vector, Matrix
from netz import Netz, TAU, raus
from lib import render_icon

bpy.ops.wm.read_factory_settings(use_empty=True)
M = bpy.data.materials.new("Spaet")
M.use_nodes = True
farbe = M.node_tree.nodes.new("ShaderNodeVertexColor"); farbe.layer_name = "Col"
M.node_tree.links.new(farbe.outputs[0], M.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
out = {}


def neu(seed):
    random.seed(seed)
    return Netz()


def hell(c, f): return tuple(min(1.0, x * f) for x in c[:3])
def lin(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def glut(c): return (*c, 0.0)
def fertig(n, name): out[name] = n.obj(name, M)
def bunt(c, a=0.86, b=1.12): return lambda *_: hell(c, random.uniform(a, b))
def P(w, r, h=0.0): return Vector((math.sin(math.radians(w)) * r, math.cos(math.radians(w)) * r, h))
def stange(n, a, b, r, col, k=6, r2=None): n.rohr([a, b], [r, r if r2 is None else r2], k, col)
def weich(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def brett(n, m, x, y, z, g, col, verj=1.0):
    """Balken: Mitte m, Achsen x y z (Vektoren), Größe g; Enden etwas schmaler"""
    m = Vector(m); x = Vector(x).normalized() * g[0] / 2; y = Vector(y).normalized() * g[1] / 2; z = Vector(z).normalized() * g[2] / 2
    u = [m - z + a * x + b * y for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    o = [m + z + a * x * verj + b * y * verj for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(4):
        j = (i + 1) % 4
        n.viereck(u[i], u[j], o[j], o[i], hell(col, 0.84 + 0.07 * i))
    n.viereck(o[0], o[1], o[2], o[3], hell(col, 1.12)); n.viereck(u[3], u[2], u[1], u[0], hell(col, 0.7))


HOCH = Vector((0, 0, 1))
RINDE = lin('7b5136'); RINDE2 = lin('56362a'); HOLZ = lin('a8743f'); HOLZ2 = lin('77492a'); HELLH = lin('e0b272'); RING = lin('c08a4e')
MOOS = lin('7fa83c'); MOOS2 = lin('4f8336'); LAUB = lin('5aa644'); LAUB2 = lin('3b7f3c'); STEIN = lin('9a978c'); STEIN2 = lin('74726c')
SEIL = lin('d3b577'); EISEN = lin('5d636e'); GOLD = lin('e8b23c'); ROSA = lin('e65fa6'); ROSA2 = lin('b83a86'); CREME = lin('f4e3c0')
SCHILD = lin('e2bd82'); DUNKEL = lin('2b1c16'); WARM = glut(lin('ffc861'))


def wendel(n, r0, r1, h, w0, dreh, stufen, col, gel=None, dicke=0.16):
    """Wendeltreppe aus halben Stämmen; gel = Radius fürs Seil-Geländer"""
    oben = []
    for i in range(stufen):
        w = w0 + dreh * (i + 0.5) / stufen
        z = h * (i + 1) / stufen
        a, b = P(w, r0, z - dicke / 2), P(w, r1, z - dicke / 2)
        breit = math.radians(abs(dreh) / stufen) * r1 * 1.12
        quer = P(w + 90, 1.0)
        c = hell(col, random.uniform(0.85, 1.15))
        brett(n, (a + b) / 2, b - a, quer, HOCH, ((b - a).length, breit, dicke), c)
        n.rohr([P(w, r0 + 0.1, z - dicke), P(w, r1 + 0.05, z - dicke)], [breit * 0.34, breit * 0.4], 5, hell(RINDE, random.uniform(0.8, 1.1)))
        if gel and i % 3 == 1:
            s = P(w, gel, z - 0.1); stange(n, s, s + HOCH * 1.0, 0.07, HOLZ2, 5); oben.append(s + HOCH * 0.95)
    for a, b in zip(oben, oben[1:]):
        n.rohr([a, (a + b) / 2 - HOCH * 0.09, b], [0.04, 0.04, 0.04], 4, SEIL, False)


def rinde_r(r, tief, k, seed, unten=0.5, hoch=1.4):
    ph = [random.Random(seed + i).random() * TAU for i in range(3)]
    def f(i, n, h):
        a = i / n * TAU
        w = max(0.0, 1 - h / hoch) ** 2 * unten
        return r * (1 + tief * math.sin(a * k + ph[0]) + tief * 0.6 * math.sin(a * (k * 2 + 1) + ph[1])) + w * (0.55 + 0.45 * math.sin(a * 6 + ph[2]))
    return f


def pilz(n, m, h, r, kappe, stiel=CREME, punkte=None):
    m = Vector(m); stange(n, m, m + HOCH * h, r * 0.26, stiel, 6, r * 0.2)
    n.kugel(m + HOCH * (h - r * 0.12), r, 9, 3, kappe, 0.5, 1.0, 0.72)
    n.loft([n.ring(m + HOCH * (h - r * 0.12), r * 0.2, 9), n.ring(m + HOCH * (h - r * 0.1), r, 9)], hell(stiel, 0.8), False)
    if punkte:
        for i in range(5):
            a = i / 5 * TAU; q = m + HOCH * (h + r * 0.38) + Vector((math.cos(a), math.sin(a), 0)) * r * 0.62
            n.klump(q, r * 0.13, punkte, 0.6, 0.05)


def orchidee(n, m, d, r, c1, c2):
    """große Blüte, schaut nach d"""
    m = Vector(m); q = Vector(d).normalized().to_track_quat('Z', 'Y')
    for i, (w, l, b) in enumerate([(90, 1.0, .62), (18, 1.05, .8), (162, 1.05, .8), (235, .95, .6), (305, .95, .6)]):
        a = math.radians(w)
        aus = Vector((math.cos(a), math.sin(a), 0.25)); quer = Vector((-math.sin(a), math.cos(a), 0))
        pk = [Vector((0, 0, 0)), aus * l * 0.55 + quer * b * 0.5 + Vector((0, 0, .12)), aus * l * 0.95 + quer * b * 0.28, aus * l * 1.08 - Vector((0, 0, .14)), aus * l * 0.95 - quer * b * 0.28, aus * l * 0.55 - quer * b * 0.5 + Vector((0, 0, .12))]
        mi = aus * l * 0.6 - Vector((0, 0, 0.03))
        pw = [m + q @ (p * r) for p in pk]; mw = m + q @ (mi * r)
        for k in range(6):
            n.tri(pw[k], pw[(k + 1) % 6], mw, hell(c1, (1.12, 0.94, 1.03)[k % 3]))
    lippe = [m + q @ (Vector(p) * r) for p in ((0, 0.05, 0.12), (0.3, -0.12, 0.42), (0.16, -0.5, 0.5), (-0.16, -0.5, 0.5), (-0.3, -0.12, 0.42))]
    s = m + q @ (Vector((0, -0.2, 0.22)) * r)
    for k in range(5): n.tri(lippe[k], lippe[(k + 1) % 5], s, c2)
    n.klump(m + q @ (Vector((0, 0.06, 0.24)) * r), r * 0.15, GOLD, 1.0, 0.08)


# ================================================================ Schild am Weg (alle Zonen): krummer Pfosten, Pfeil-Brett
n = neu(1)
n.rohr([(0, 0, 0), (0.06, 0, 0.8), (-0.04, 0, 1.7), (0.03, 0, 2.35)], [0.17, 0.12, 0.11, 0.08], 7, bunt(HOLZ2))
for a in range(5): n.klump((math.cos(a * 1.26) * 0.22, math.sin(a * 1.26) * 0.22, 0.05), 0.14, lambda nn, p: MOOS if nn.z > 0.5 else STEIN, 0.8)
v = [(-1.05, 1.28), (0.75, 1.22), (1.3, 1.62), (0.78, 2.04), (-1.0, 1.98), (-0.9, 1.64)]
for y, c, um in ((0.2, SCHILD, 1), (0.08, HOLZ2, 0)):
    mi = Vector((0, y, 1.63))
    for i in range(6):
        a, b = v[i], v[(i + 1) % 6]; n.tri((a[0], y, a[1]), (b[0], y, b[1]), mi, hell(c, 1.0 + 0.04 * (i % 2)))
for i in range(6):
    a, b = v[i], v[(i + 1) % 6]; n.viereck((a[0], .08, a[1]), (b[0], .08, b[1]), (b[0], .2, b[1]), (a[0], .2, a[1]), HOLZ2)
for x in (-0.45, 0.35): n.klump((x, 0.21, 1.9), 0.05, EISEN, 1, 0.05)
n.klump((0.03, 0, 2.42), 0.2, MOOS, 0.7)
fertig(n, "Schild")

# ================================================================ Zone 8: Wilde Stammrutsche (spaet_rutsche.gd, gleiche Formeln)
STUMPF_H = 9.5


def rinne(u):
    """Bahn-Mitte (Wasserhöhe) bei u 0..1, gleich spaet_rutsche.gd bahn()"""
    w = 105.0 + 525.0 * u
    r = 1.9 + 4.3 * weich(0.0, 0.13, u) + 3.8 * u
    z = 9.95 - 8.75 * (0.75 * u + 0.25 * u * u) + 0.42 * math.sin(u * 30.0) * weich(0.1, 0.25, u) * (1 - weich(0.82, 0.95, u))
    return P(w, r, z)


n = neu(8)
R8 = rinde_r(3.1, 0.035, 9, 8, 0.35, 0.9)
K = 26
n.loft([[Vector((math.cos(i / K * TAU) * R8(i, K, h) * f, math.sin(i / K * TAU) * R8(i, K, h) * f, h)) for i in range(K)] for h, f in ((0, 1.02), (0.4, 1), (1.1, 0.98), (3, 0.95), (5, 0.93), (7, 0.94), (8.6, 0.98), (9.3, 1.03))],
       lambda p: hell(MOOS2, random.uniform(.9, 1.2)) if p.z < 1.0 and random.random() < 0.5 else hell(RINDE if int(math.atan2(p.y, p.x) * 6) % 2 else RINDE2, random.uniform(.9, 1.15)), False)
for rr, c, z in ((3.18, RINDE2, 9.3), (3.0, HELLH, 9.5), (2.3, RING, 9.505), (2.05, HELLH, 9.51), (1.3, RING, 9.515), (1.1, HELLH, 9.52), (0.4, RING, 9.525)):
    if rr > 3.1: n.loft([n.ring((0, 0, 9.3), 3.19, 26), n.ring((0, 0, 9.5), 3.0, 26)], c, False)
    else: n.loft([n.ring((0, 0, z), 0.05, 26), n.ring((0, 0, z), rr, 26)], lambda p, c=c: hell(c, random.uniform(.96, 1.04)), False)
wendel(n, 3.05, 4.7, STUMPF_H, 0.0, 440.0, 42, HOLZ, 4.62)
for w in (-22, -64, -104, 170, 215):   # Geländer oben, frei bleiben Treppe (80 Grad) und Start der Rinne (105 bis 150)
    stange(n, P(w, 2.85, 9.4), P(w, 2.85, 10.5), 0.09, HOLZ2, 6)
for a, b in ((170, 215), (215, 256), (256, 296), (296, 338)):
    n.rohr([P(a, 2.85, 10.4), P((a + b) / 2, 2.8, 10.28), P(b, 2.85, 10.4)], [0.05] * 3, 5, SEIL, False)
# Orchidee als Dach über dem Einstieg
st = [P(-90, 2.5, 9.3), P(-90, 2.9, 10.8), P(-80, 2.3, 12.6), P(-40, 0.9, 13.7), P(60, 0.5, 13.5)]
n.rohr(st, [0.26, 0.2, 0.17, 0.14, 0.1], 7, bunt(LAUB2))
for w in (-130, -95, -50): n.blatt(P(-90, 2.5, 9.5), P(w, 1.0, 0.75), 2.6, 0.8, hell(LAUB, 1.0 + 0.002 * w), 0.25, 0.9, 3)
orchidee(n, P(60, 0.5, 13.45), P(20, 1.0, -0.35), 2.1, ROSA, ROSA2)
orchidee(n, st[2] + Vector((-0.2, 0.3, 0.1)), P(-60, 1.0, 0.3), 1.0, lin('f6a3cf'), ROSA)
for i, (w, h, r) in enumerate([(30, 3.6, .55), (150, 6.0, .7), (205, 3.0, .6), (250, 7.4, .5), (300, 5.2, .62)]):
    q = P(w, 3.0, h); n.kugel(q, r, 8, 2, hell(lin('d98a4a'), 1 - 0.05 * i), 0.5, 1.0, 0.45)
# Rinne: halber Stamm, außen Rinde, innen helles Holz; Stützen als Astgabeln
N = 120
prof_a = [(math.cos(a) * 0.98, math.sin(a) * 0.98) for a in [math.pi + math.pi * k / 6 for k in range(7)]]
prof_i = [(math.cos(a) * 0.8, math.sin(a) * 0.8 + 0.02) for a in [math.pi + math.pi * k / 5 for k in range(6)]]
def rahmen(u):
    p = rinne(u); t = (rinne(min(1, u + 0.004)) - rinne(max(0, u - 0.004))).normalized()
    s = t.cross(HOCH).normalized(); o = s.cross(t).normalized()
    k = 0.28 * weich(0.12, 0.3, u) * (1 - weich(0.9, 1.0, u))   # Kurvenneigung: außen höher
    return p, t, s * math.cos(k) + o * math.sin(k) * (1 if s.dot(Vector((p.x, p.y, 0))) > 0 else -1), None
fr = []
for i in range(N + 1):
    p, t, s, _ = rahmen(i / N); o = s.cross(t).normalized(); fr.append((p + o * 0.42, s, o, t))
def q(i, pr): m, s, o, _ = fr[i]; return m + s * pr[0] + o * pr[1]
for i in range(N):
    c = 1.0 if (i // 5) % 2 else 0.9
    for k in range(6): n.viereck(q(i, prof_a[k]), q(i, prof_a[k + 1]), q(i + 1, prof_a[k + 1]), q(i + 1, prof_a[k]), hell(RINDE if (k + i // 5) % 2 else RINDE2, random.uniform(.92, 1.1)))
    for k in range(5): n.viereck(q(i + 1, prof_i[k]), q(i + 1, prof_i[k + 1]), q(i, prof_i[k + 1]), q(i, prof_i[k]), hell(HELLH, c * random.uniform(.92, 1.04)))
    for a, b in ((0, 0), (6, 5)): n.viereck(q(i, prof_a[a]), q(i + 1, prof_a[a]), q(i + 1, prof_i[b]), q(i, prof_i[b]), hell(RING, c))
for i in range(6, N - 4, 9):
    m, s, o, t = fr[i]; u = m + o * -0.98
    if u.z < 0.7 or Vector((u.x, u.y)).length < 5.2: continue
    fu = Vector((u.x, u.y, 0)); g = Vector((u.x, u.y, max(0.3, u.z - 1.1)))
    stange(n, fu, g, 0.24, bunt(HOLZ2), 7, 0.18)
    for sg in (-1, 1): stange(n, g, m + s * 1.0 * sg + o * -0.25, 0.14, hell(HOLZ, .9), 5, 0.1)
    n.klump(fu, 0.42, lambda nn, p: MOOS if nn.z > 0.5 else STEIN2, 0.6)
    n.rohr([m + s * 1.02 + o * -.1, m - o * 1.03, m - s * 1.02 + o * -.1], [0.05] * 3, 4, SEIL, False)
# hohler Stamm über der zweiten Kurve: Tunnel
for lage, rr in ((RINDE, 1.75), (HOLZ2, 1.5)):
    ri = []
    for i in range(70, 87):
        m, s, o, t = fr[i]; j = 1 + 0.03 * math.sin(i * 2.1)
        ri.append([m + (s * math.cos(a) + o * math.sin(a)) * rr * j for a in [k / 12 * math.pi * 1.24 - 0.38 for k in range(13)]])
    for a, b in zip(ri, ri[1:]):
        for k in range(12): n.viereck(a[k], a[k + 1], b[k + 1], b[k], hell(MOOS, random.uniform(.85, 1.1)) if lage is RINDE and 4 <= k <= 7 else hell(lage if k % 2 else RINDE2, random.uniform(.9, 1.1)))
    if lage is RINDE: aussen = ri
for e in (0, -1):
    for k in range(12): n.viereck(aussen[e][k], aussen[e][k + 1], ri[e][k + 1], ri[e][k], HELLH)
m, s, o, t = fr[78]; pilz(n, m + o * 1.65 + s * .3, .8, .55, lin('d9492f'), CREME, CREME); pilz(n, m + o * 1.6 - s * .5, .5, .34, lin('d9492f'), CREME, CREME)
# Teich am Ende
TEICH = P(270, 10.0) + Vector((0, 4.4, 0))
for i in range(17):
    a = i / 17 * TAU; rr = 3.35 + 0.25 * math.sin(i * 2.4)
    d = Vector((math.cos(a) * rr, math.sin(a) * rr, 0))
    if d.y > 2.6: continue                                           # vorne offen: hinauswaten
    if d.y < -2.4 and abs(d.x) < 1.6: continue                       # hier kommt die Rinne an
    n.klump(TEICH + d + HOCH * 0.14, random.uniform(.36, .58), lambda nn, p: MOOS if nn.z > .55 else hell(STEIN, random.uniform(.85, 1.1)), .8)
n.loft([n.ring(TEICH + HOCH * 0.03, 3.5, 17), n.ring(TEICH + HOCH * 0.06, 3.3, 17)], hell(lin('c9ab74'), 1), False)
for a, l in ((2.4, 1.6), (3.4, 1.3), (0.2, 1.5), (5.6, 1.2)):
    b = TEICH + Vector((math.cos(a) * 3.6, math.sin(a) * 3.6, 0))
    for k in range(4): n.blatt(b, (math.cos(k * 1.7) * .4, math.sin(k * 1.7) * .4, 1), l, .22, hell(LAUB, .9 + .08 * k), .2, .5, 2)
fertig(n, "Rutsche")
n = neu(9)                               # Wasser in der Rinne: UV gibt es nicht, Streifen als Farbe (der Fluss kommt als Partikel)
for i in range(N):
    a, b = fr[i], fr[i + 1]; w = 0.7
    f = 1.0 if i % 4 < 2 else 1.18
    n.viereck(a[0] - a[1] * w - a[2] * .42, a[0] + a[1] * w - a[2] * .42, b[0] + b[1] * w - b[2] * .42, b[0] - b[1] * w - b[2] * .42, hell(lin('58bfe0'), f))
n.loft([n.ring(TEICH + HOCH * 0.12, 0.1, 16), n.ring(TEICH + HOCH * 0.12, 3.35, 16)], lambda p: hell(lin('4db4d8'), random.uniform(.95, 1.1)), False)
fertig(n, "RutscheWasser")
n = neu(10)                              # Boot: ausgehöhlter Stamm, Bug vorne (+Y), mit Blumen-Bug
L = 1.25
for r_, c_, z_ in ((0.62, RINDE, 0.0), (0.48, HELLH, 0.05)):
    ri = []
    for y, f in ((-L, .8), (-L * .8, 1), (0, 1), (L * .6, .95), (L, .55)):
        if r_ < .6: y *= .86
        ri.append([Vector((math.cos(a) * r_ * f, y, .42 + z_ + math.sin(a) * (.42 if r_ > .6 else .3))) for a in [math.pi + math.pi * k / 6 for k in range(7)]])
    for a, b in zip(ri, ri[1:]):
        for k in range(6): n.viereck(a[k], a[k + 1], b[k + 1], b[k], hell(c_, random.uniform(.9, 1.1)))
    for e, y in ((ri[0], -1), (ri[-1], 1)):
        mi = sum(e, Vector()) / 7
        for k in range(6): n.tri(e[k], e[k + 1], mi, hell(c_, .95))
    if r_ > .6: au = ri
for a, b, c, d in zip(au, au[1:], ri, ri[1:]):
    for k in (0, 6): n.viereck(a[k], b[k], d[k], c[k], RING)
brett(n, (0, -.35, .5), (1, 0, 0), (0, 1, 0), HOCH, (.9, .32, .08), HOLZ)
stange(n, (0, .95, .3), (0, 1.25, 1.0), .06, LAUB2, 5); orchidee(n, (0, 1.3, 1.05), (0, 1, .3), .42, ROSA, ROSA2)
fertig(n, "Boot")

# ================================================================ Zone 11: Schildkröte Trude (spaet_trude.gd)
PANZ = lin('5d8f3a'); PANZ2 = lin('8dbb48'); HAUT = lin('b9a65a'); HAUT2 = lin('93803f'); BAUCH = lin('e6d08c')
n = neu(11)
def pan(i, k, f, z): a = i / k * TAU; return Vector((math.cos(a) * 1.72 * f, math.sin(a) * 2.45 * f, z))
ringe = [(1.0, 1.05), (1.08, 1.2), (1.02, 1.45), (.86, 1.95), (.6, 2.3), (.3, 2.45)]
n.loft([[pan(i, 18, f, z) for i in range(18)] for f, z in ringe], lambda p: hell(PANZ if (int(math.atan2(p.y / 1.4, p.x) / TAU * 9 + 9) + int(p.z * 2.2)) % 2 else PANZ2, random.uniform(.92, 1.08)), True, False)
n.loft([[pan(i, 18, f, z) for i in range(18)] for f, z in ((.55, .72), (.9, .82), (1.0, 1.05))], hell(BAUCH, .95), False, True)
for i in range(18):                      # Rand-Schuppen
    a = pan(i + .5, 18, 1.1, 1.14); n.klump(a, .27, hell(lin('c98f3a'), random.uniform(.9, 1.1)), .55, .1)
for i in range(8):                       # Moos-Kissen und kleine Pilze auf dem Panzer
    a = pan(i * 2.25 + .6, 18, .9, 1.72); n.klump(a, random.uniform(.24, .4), hell(MOOS, random.uniform(.9, 1.15)), .5)
pilz(n, pan(5, 18, .88, 1.8), .4, .26, lin('d9492f'), CREME, CREME); pilz(n, pan(6, 18, .93, 1.6), .28, .18, lin('d9492f'), CREME)
# Holz-Sattel: Plattform 2,4 x 3 m, Oberkante 2,75 (spaet_trude.gd SATTEL), Geländer, Laterne
for y in (-1.15, 1.15): stange(n, (-1.3, y, 2.5), (1.3, y, 2.5), .13, HOLZ2, 6)
for i in range(8):
    y = -1.4 + i * .4; brett(n, (random.uniform(-.04, .04), y, 2.69), (1, 0, 0), (0, 1, 0), HOCH, (2.6, .37, .12), hell(HOLZ, random.uniform(.85, 1.2)))
for x in (-1.2, 1.2):
    for y in (-1.45, 0, 1.45): stange(n, (x, y, 2.6), (x, y, 3.5), .075, HOLZ2, 6); n.klump((x, y, 3.55), .11, HELLH, 1, .06)
    n.rohr([(x, -1.45, 3.4), (x, -.7, 3.28), (x, 0, 3.4), (x, .7, 3.28), (x, 1.45, 3.4)], [.045] * 5, 5, SEIL, False)
    n.rohr([(x, 1.0, 2.6), (x * 1.38, 1.0, 1.6), (x * 1.25, 1.0, .95), (0, 1.0, .74)], [.06] * 4, 4, lin('b5432e'), False)
    n.rohr([(x, -1.0, 2.6), (x * 1.38, -1.0, 1.6), (x * 1.25, -1.0, .95), (0, -1.0, .74)], [.06] * 4, 4, lin('b5432e'), False)
n.rohr([(-1.2, 1.45, 3.4), (0, 1.5, 3.25), (1.2, 1.45, 3.4)], [.045] * 3, 5, SEIL, False)
for k in range(3): stange(n, (-.62 + .42 * k, -1.18, 2.92), (-.62 + .42 * k, -.2, 2.92), .19, bunt((lin('b06a3a'), lin('8a4a32'), lin('c48a52'))[k]), 8)
stange(n, (1.2, 1.45, 3.5), (1.2, 1.45, 4.5), .06, HOLZ2, 5); stange(n, (1.2, 1.45, 4.5), (1.2, 1.95, 4.45), .045, HOLZ2, 5)
n.kugel((1.2, 1.95, 4.12), .19, 7, 4, WARM); n.kugel((1.2, 1.95, 4.24), .24, 7, 2, EISEN, .5, 1, .7)
for i in range(6):                       # Leiter hinten
    z = .35 + i * .42; y = -2.75 + i * .14; stange(n, (-.4, y, z), (.4, y, z), .055, HELLH, 5)
for x in (-.42, .42): stange(n, (x, -2.85, .1), (x, -1.62, 3.1), .065, HOLZ2, 5)
fertig(n, "TrudePanzer")
n = neu(12)                              # Kopf: Ursprung am Halsansatz (0, 2,2, 1,15)
n.rohr([(0, -.5, -.12), (0, .25, .02), (0, .75, .3)], [.5, .42, .38], 10, bunt(HAUT, .92, 1.08))
n.loft([[Vector((math.cos(a) * w, 1.18 + (y), .52 + math.sin(a) * h)) for a in [k / 10 * TAU for k in range(10)]] for y, w, h in ((-.62, .3, .28), (-.35, .55, .46), (0, .6, .5), (.35, .52, .42), (.6, .3, .24))], lambda p: BAUCH if p.z < .32 else hell(HAUT, random.uniform(.92, 1.1)), True, True)
n.rohr([(-.42, 1.55, .36), (0, 1.84, .33), (.42, 1.55, .36)], [.035] * 3, 4, HAUT2, False)
for x in (-1, 1):
    n.kugel((x * .44, 1.42, .8), .23, 9, 5, CREME); n.klump((x * .5, 1.6, .82), .12, DUNKEL, 1, .04); n.klump((x * .47, 1.69, .89), .035, glut((1, 1, 1)), 1, .02)
    n.klump((x * .12, 1.77, .6), .035, HAUT2, 1, .02)
    n.klump((x * .52, 1.5, .5), .11, lin('ef8f7a'), .7, .04)
for k in range(5): n.klump((random.uniform(-.25, .25), 1.0 + k * .08, 1.0), .15, lin('9bc04b'), .5)
n.blatt((0, 1.05, 1.02), (.3, -.2, 1), .55, .24, LAUB, .2, .6, 1); n.blatt((0, 1.05, 1.02), (-.5, 0, 1), .45, .2, LAUB, .2, .6, 1)
fertig(n, "TrudeKopf")
n = neu(13)                              # Lider zu: über dem Auge, werden ein- und ausgeblendet
for x in (-1, 1): n.kugel((x * .445, 1.43, .8), .25, 9, 5, hell(HAUT, .93)); n.rohr([(x * .3, 1.66, .74), (x * .47, 1.7, .7), (x * .62, 1.6, .74)], [.025] * 3, 4, HAUT2, False)
fertig(n, "TrudeLider")
n = neu(14)                              # Bein: Ursprung an der Hüfte
n.rohr([(0, 0, .1), (0, .03, -.35), (0, .06, -.72), (0, .1, -.92)], [.38, .36, .34, .42], 9, bunt(HAUT, .88, 1.08))
for x in (-.22, 0, .22): n.klump((x, .46, -.86), .11, BAUCH, .8, .05)
fertig(n, "TrudeBein")
n = neu(15); n.rohr([(0, 0, 0), (0, -.35, -.08), (.05, -.7, .05)], [.2, .13, .03], 7, bunt(HAUT)); fertig(n, "TrudeSchwanz")
n = neu(16)                              # Tarnung: sieht aus wie ein bemooster Hügel (vor dem Wecken über dem Panzer)
for i in range(26):
    a = random.random() * TAU; f = random.random() ** .5
    m = Vector((math.cos(a) * 1.9 * f, math.sin(a) * 2.7 * f, 2.75 * (1 - f * f * .8) - .35))
    n.klump(m, random.uniform(.55, .85), lambda nn, p: hell(MOOS, random.uniform(.85, 1.1)) if nn.z > .25 else hell(STEIN2, random.uniform(.85, 1.1)), .8)
for i in range(16):
    a = i / 16 * TAU; m = Vector((math.cos(a) * 2.0, math.sin(a) * 2.8, .4)); n.klump(m, random.uniform(.5, .75), lambda nn, p: MOOS2 if nn.z > .35 else hell(STEIN, random.uniform(.85, 1.1)), .85)
for i in range(9):
    a = i / 9 * TAU; b = Vector((math.cos(a) * 1.1, math.sin(a) * 1.6, 2.1)); n.blatt(b, (math.cos(a), math.sin(a), 1.3), 1.3, .3, hell(LAUB, .85 + .04 * i), .2, 1.1, 3)
pilz(n, (.9, 1.5, 1.8), .5, .32, lin('d9492f'), CREME, CREME)
fertig(n, "TrudeTarnung")
n = neu(17)                              # Nest: Laub-Kuhle mit Steinen und Wassernapf
n.loft([n.ring((0, 0, .02), 4.0, 16), n.ring((0, 0, .12), 3.7, 16)], bunt(lin('9c7a42')), True)
for i in range(40):
    a = random.random() * TAU; f = random.uniform(1.6, 3.7); b = Vector((math.cos(a) * f, math.sin(a) * f, .13))
    n.blatt(b, (random.uniform(-1, 1), random.uniform(-1, 1), .25), random.uniform(.5, .9), .3, random.choice((LAUB, MOOS, lin('c9a23c'), lin('a87a35'))), .2, .3, 1)
for i in range(15):
    a = i / 15 * TAU
    if math.sin(a) > .72: continue
    n.klump((math.cos(a) * 3.95, math.sin(a) * 3.95, .2), random.uniform(.34, .55), lambda nn, p: MOOS if nn.z > .55 else hell(STEIN, random.uniform(.85, 1.1)), .8)
fertig(n, "TrudeNest")

# ================================================================ Zone 14: Vergessenes Sägewerk (spaet_saege.gd)
ROT = lin('c8462c'); ROT2 = lin('9c3324'); AHORN = [lin('e2572a'), lin('f08a2c'), lin('f3b43a'), lin('c93a2c')]
def ahorn(n, m, x, y, r, col, dick=0.06):
    """Ahornblatt in der Ebene x/y, Stiel nach -y"""
    m = Vector(m); x = Vector(x).normalized(); y = Vector(y).normalized(); z = x.cross(y)
    pk = [(0, -.42), (.18, -.4), (.52, -.62), (.5, -.36), (.95, -.2), (.78, .02), (1.0, .34), (.6, .3), (.62, .62), (.3, .46), (.2, .72), (0, 1.12)]
    pk = pk + [(-a, b) for a, b in reversed(pk[1:-1])]
    for sg in (1, -1):
        for i in range(len(pk)):
            a, b = pk[i], pk[(i + 1) % len(pk)]
            n.tri(m + (x * a[0] + y * a[1]) * r + z * dick * sg * .3, m + (x * b[0] + y * b[1]) * r + z * dick * sg * .3, m + z * dick * sg * 1.6, hell(col, 1.1 if i % 2 else .92))
    n.rohr([m - y * r * .4, m - y * r * .95], [r * .05, r * .04], 5, HOLZ2)


n = neu(140)                             # Turm bei (-3, -1): achteckig, schief, geschindelt
TX, TY = -3.0, -1.0
def turm(h): return Vector((TX + .05 * h, TY, h))
for (h0, r0), (h1, r1) in zip([(.5, 2.3), (1.4, 2.2), (2.3, 2.08), (3.2, 1.98), (4.1, 1.88), (5.0, 1.78), (5.9, 1.68), (6.8, 1.6)], [(1.5, 2.12), (2.4, 2.0), (3.3, 1.9), (4.2, 1.8), (5.1, 1.7), (6.0, 1.6), (6.9, 1.52), (7.2, 1.5)]):
    n.loft([n.ring(turm(h0), r0 + .1, 8, math.pi / 8), n.ring(turm(h1), r1, 8, math.pi / 8)], lambda p: hell(random.choice((HOLZ, lin('b9834a'), lin('94603a'))), random.uniform(.85, 1.1)), False)
n.loft([n.ring(turm(-.1), 2.65, 10), n.ring(turm(.35), 2.6, 10), n.ring(turm(.75), 2.3, 10)], lambda p: MOOS if random.random() < .25 else hell(STEIN, random.uniform(.8, 1.1)))
n.loft([n.ring(turm(h), r, 10) for h, r in ((6.9, 2.25), (7.05, 2.3), (7.7, 1.75), (8.4, 1.3), (9.1, .8), (9.9, .34), (10.6, .06))], lambda p: hell(ROT if int(p.z * 3.2 + math.atan2(p.y - TY, p.x - TX) * 1.6) % 2 else ROT2, random.uniform(.9, 1.12)), False, True)
n.klump(turm(10.6), .2, GOLD, 1.2, .05)
b = turm(1.3) + Vector((0, 2.12, 0))      # Tür und Fenster
for r_, c_, y_ in ((.78, HOLZ2, .0), (.62, lin('3f6d62'), .06)):
    pt = [Vector((math.cos(a) * r_, y_, .35 + math.sin(a) * r_ * 1.15)) for a in [k / 8 * math.pi for k in range(9)]] + [Vector((-r_, y_, -.85)), Vector((r_, y_, -.85))]
    for i in range(len(pt)): n.tri(b + pt[i], b + pt[(i + 1) % len(pt)], b + Vector((0, y_ + .02, 0)), hell(c_, 1.05 if i % 2 else .95))
for h, w in ((5.6, -90), (4.0, 150)):
    q_ = turm(h) + P(w, 1.72); n.kugel(q_, .42, 8, 4, HOLZ2, 0, 1, 1)
stange(n, turm(7.75) + Vector((0, 1.2, 0)), turm(7.75) + Vector((0, 2.75, 0)), .16, EISEN, 7)
# Werkbühne x -0,4 .. 7,6, y -2,6 .. 1,6, Oberkante 0,5, Schnittspalt bei y = 0,2
for i in range(13):
    x = -.1 + i * .62
    if i == 6: continue
    brett(n, (x, -.5 + random.uniform(-.1, .1), .42), (0, 1, 0), (1, 0, 0), HOCH, (4.2 + random.uniform(-.2, .3), .58, .14), hell(HOLZ, random.uniform(.8, 1.15)))
for x in (0, 3.6, 7.2):
    for y in (-2.2, 1.2): n.klump((x, y, .15), .42, lambda nn, p: hell(STEIN, random.uniform(.8, 1.1)), .8)
for y in (-.25, .65): brett(n, (3.7, y, .66), (1, 0, 0), (0, 1, 0), HOCH, (7.2, .12, .14), EISEN)       # Schienen
for x, y, h in ((.1, -2.3, 3.4), (3.7, -2.3, 3.7), (7.3, -2.3, 3.0), (7.3, 1.25, 2.2)): n.rohr([(x, y, .4), (x + .06, y, h * .5), (x, y, h)], [.17, .14, .13], 7, bunt(HOLZ2))
def dachz(x): return 3.75 + .75 * math.sin((x + .4) / 8.2 * math.pi)     # geschwungenes Dach, vorn abgebrochen
for i in range(14):
    x0, x1 = -.5 + i * .6, -.5 + (i + 1) * .6 + .06
    if i in (8, 9): continue             # Loch im Dach
    vorn = .3 + .5 * math.sin(i * 1.7) + (-.9 if i > 9 else .3)
    for (y0, a0), (y1, a1) in (((-3.0, -.55), (-1.7, 0)), ((-1.75, .05), (-.55, .12)), ((-.6, .17), (vorn, -.1))):
        c = hell(ROT if (i + int(y0 * 2)) % 2 else ROT2, random.uniform(.88, 1.12)); k = random.uniform(-.04, .06)
        n.viereck((x0, y0, dachz(x0) + a0 + k), (x1, y0, dachz(x1) + a0 + k), (x1, y1, dachz(x1) + a1 + k), (x0, y1, dachz(x0) + a1 + k), c)
n.rohr([(-.4, -2.2, 3.5), (2, -2.25, 4.2), (3.7, -2.25, 4.35), (5.6, -2.25, 4.1), (7.7, -2.25, 3.4)], [.11] * 5, 6, HOLZ2)
for x in (.1, 3.7): n.rohr([(x, -2.3, dachz(x) - .1), (x, -.6, dachz(x) + .02), (x, .3, dachz(x) - .1)], [.09] * 3, 5, HOLZ2)
brett(n, (7.6, -.7, .55), (0, 1, 0), (1, 0, .4), (-.4, 0, 1), (1.6, 1.4, .1), hell(ROT2, .9))
stange(n, (5.9, 1.9, .25), (7.9, 2.9, .3), .24, bunt(lin('b0744a')), 8); stange(n, (5.8, 2.6, .25), (7.8, 3.6, .3), .25, bunt(lin('94603a')), 8); stange(n, (6.2, 2.35, .66), (7.7, 3.15, .68), .22, bunt(lin('c48a52')), 8)
stange(n, (-1.2, -.1, 3.0), (-1.2, 1.4, 3.0), .11, EISEN, 6); stange(n, (3.6, .1, 1.25), (3.6, 1.42, 1.25), .08, EISEN, 6)   # Achsen für Zahnrad und Sägeblatt
stange(n, (3.6, 1.0, .4), (3.6, 1.0, 1.3), .13, HOLZ2, 6)
for i in range(60):                      # Laub-Teppich, Ranken
    a = random.random() * TAU; f = random.uniform(2.5, 8.5); p = Vector((1.5 + math.cos(a) * f, .3 + math.sin(a) * f * .75, .05))
    if -.6 < p.x < 7.8 and -2.7 < p.y < 1.7: p.z = .52
    if (p - Vector((TX, TY, 0))).length < 2.8: continue
    ahorn(n, p, (math.cos(i), math.sin(i), .1), (-math.sin(i), math.cos(i), .08), random.uniform(.16, .3), random.choice(AHORN), .02)
for w0 in (40, 100, 200):
    pf = [turm(h) + P(w0 + h * 9, 2.32 - .1 * h) for h in (0, 1.2, 2.4, 3.6, 4.8)]
    n.rohr(pf, [.08, .07, .06, .05, .03], 5, MOOS2, False)
    for p in pf[1:]:
        for d in range(3): n.blatt(p, (math.cos(d * 2 + w0), math.sin(d * 2 + w0), .3), .5, .3, hell(random.choice(AHORN), 1), .2, .4, 1)
fertig(n, "Saegewerk")
n = neu(141)                             # Flügel: vier Ahornblätter, Ursprung Nabe, Achse Y
n.rohr([(0, -.3, 0), (0, .22, 0), (0, .4, 0)], [.42, .4, .16], 8, GOLD)
for k in range(4):
    a = k / 4 * TAU; y = Vector((math.cos(a), 0, math.sin(a))); x = Vector((-math.sin(a), .22, math.cos(a)))
    stange(n, y * .2, y * 1.6, .1, HOLZ2, 6); ahorn(n, y * 2.55, x, y, 1.75, AHORN[k], .07)
fertig(n, "SaegeFluegel")
n = neu(142)                             # Zahnrad aus Holz, Achse Y
for r_, c_ in ((.78, HOLZ),):
    v = [n.ring((0, y, 0), .78, 20, 0, (0, 1, 0)) for y in (-.13, .13)]; w = [n.ring((0, y, 0), .52, 20, 0, (0, 1, 0)) for y in (-.13, .13)]
    for i in range(20):
        j = (i + 1) % 20; c = hell(c_, 1.1 if i % 2 else .92)
        n.viereck(v[0][i], v[0][j], v[1][j], v[1][i], c); n.viereck(w[0][i], w[0][j], w[1][j], w[1][i], hell(c, .7)); n.viereck(v[1][i], v[1][j], w[1][j], w[1][i], c); n.viereck(v[0][i], v[0][j], w[0][j], w[0][i], c)
for k in range(10):
    a = k / 10 * TAU; d = Vector((math.cos(a), 0, math.sin(a))); brett(n, d * .9, (-d.z, 0, d.x), (0, 1, 0), d, (.22, .24, .28), HELLH, .75)
for k in range(4):
    a = k / 4 * TAU + .4; d = Vector((math.cos(a), 0, math.sin(a))); stange(n, d * .1, d * .6, .08, HOLZ2, 5)
n.rohr([(0, -.2, 0), (0, .2, 0)], [.18, .18], 8, EISEN)
fertig(n, "SaegeRad")
n = neu(143)                             # Sägeblatt, Achse Y, Radius 0,85
v = []
for i in range(48):
    a = i / 48 * TAU; r_ = .85 if i % 3 == 0 else (.74 if i % 3 == 1 else .72); v.append(Vector((math.cos(a) * r_, 0, math.sin(a) * r_)))
for sg in (-1, 1):
    for i in range(48): n.tri(v[i], v[(i + 1) % 48], (0, .035 * sg, 0), hell(lin('c5ccd6'), 1.08 if (i // 6) % 2 else .92))
n.rohr([(0, -.09, 0), (0, .09, 0)], [.2, .2], 8, GOLD)
fertig(n, "SaegeBlatt")
n = neu(144)                             # Riemen: flaches Band als Ring um zwei Räder (von (0,0,0) nach (4.8,0,-1.75)), Ebene X/Z
A, B, ra, rb = Vector((0, 0, 0)), Vector((4.8, 0, -1.75)), .36, .26
d = (B - A).normalized(); w0 = math.atan2(d.z, d.x)
lin_ = [A + Vector((math.cos(a), 0, math.sin(a))) * ra for a in [w0 + math.pi / 2 + math.pi * k / 8 for k in range(9)]] + [B + Vector((math.cos(a), 0, math.sin(a))) * rb for a in [w0 - math.pi / 2 + math.pi * k / 8 for k in range(9)]]
for i in range(18):
    a, b = lin_[i], lin_[(i + 1) % 18]; te = max(1, int((b - a).length / .4))
    for k in range(te):
        p0, p1 = a.lerp(b, k / te), a.lerp(b, (k + 1) / te); n.viereck(p0 - Vector((0, .11, 0)), p1 - Vector((0, .11, 0)), p1 + Vector((0, .11, 0)), p0 + Vector((0, .11, 0)), hell(lin('8a4a2c'), 1.12 if k % 2 else .85))
fertig(n, "SaegeRiemen")
n = neu(145)                             # Riemen aufgerollt (liegt im Laub)
n.rohr([Vector((math.cos(a) * (.3 + a * .028), math.sin(a) * (.3 + a * .028), .1 + .02 * a)) for a in [k * .5 for k in range(28)]], [.08] * 28, 5, bunt(lin('9a5432')))
fertig(n, "SaegeRolle")
n = neu(146)                             # Wagen mit Stamm
brett(n, (0, 0, .1), (1, 0, 0), (0, 1, 0), HOCH, (1.7, 1.1, .12), HOLZ2)
for x in (-.6, .6): n.rohr([(x, -.5, 0), (x, .5, 0)], [.13, .13], 7, EISEN)
fertig(n, "SaegeWagen")
n = neu(147); n.rohr([(-1.3, 0, 0), (1.3, 0, 0)], [.36, .34], 9, lambda p: hell(lin('b0643c'), random.uniform(.85, 1.1)) if abs(p.x) < 1.25 else HELLH); fertig(n, "SaegeStamm")
n = neu(148)                             # Bretter-Stapel
for k in range(4): brett(n, (random.uniform(-.05, .05), 0, .08 + k * .15), (1, 0, 0), (0, 1, 0), HOCH, (2.5, .9 - .06 * k, .11), hell(lin('eab06a'), random.uniform(.9, 1.12)))
fertig(n, "SaegeBretter")
n = neu(149)                             # Hebel, Ursprung am Drehpunkt
stange(n, (0, 0, 0), (0, 0, 1.15), .06, HOLZ, 6); n.kugel((0, 0, 1.2), .15, 8, 4, lin('d9492f'))
fertig(n, "SaegeHebel")
n = neu(150); n.rohr([(0, 0, 0), (0, 0, .75)], [.28, .2], 7, bunt(HOLZ2)); n.klump((0, 0, .02), .4, STEIN2, .5); fertig(n, "SaegeSockel")

# ================================================================ Zone 17: Flüster-Baum (spaet_baum.gd)
GRAU = lin('a39c92'); GRAU2 = lin('7d766f'); GRAU3 = lin('5b5552'); INNEN = lin('9a7048'); INNEN2 = lin('75512f'); GRUEN = glut(lin('9dff7a')); TUERK = glut(lin('6ff0d0'))
n = neu(17)
S = 24
R17 = rinde_r(4.12, .05, 5, 17, 1.5, 1.7)
def ra17(i, h):
    w = (i % S) / S * 360 - 15            # Ring-Punkte bei Winkeln (0 = vorne), Türsegmente 0 und 1 = -15 .. 15 Grad
    f = 1 - .012 * h
    if h > 11: f += .02 * (h - 11) ** 1.5
    vor = max(0, 1 - abs(((w + 180) % 360) - 180) / 40) * .35 * weich(6.8, 5.8, h) if h < 6.8 else 0
    r_ = R17(i % S, S, h) * f
    if h < 2.7 and (i % S) in (0, 1, 2): r_ = 4.15
    return w, r_ + vor
HS = [0, .5, 1.3, 2.6, 3.5, 4.6, 5.8, 7.0, 8.0, 9.4, 10.8, 12.0, 13.2]
aus = [[P(ra17(i, h)[0], ra17(i, h)[1], h + (random.uniform(-.7, .9) if h > 13 else 0)) for i in range(S)] for h in HS]
inn = [[P(i / S * 360 - 15, 3.35 + .05 * math.sin(i * 2.6 + h) - .1 * max(0, h - 8.2), min(h, 12.6)) for i in range(S)] for h in HS]
def offen(i, k): return (i % S in (0, 1) and k < 3) or (i % S in (6, 7, 8) and 8 <= k <= 9)       # Mund-Tür vorne, Balkon rechts (75 bis 120 Grad)
for k in range(len(HS) - 1):
    for i in range(S):
        j = (i + 1) % S
        if not offen(i, k):
            n.viereck(aus[k][i], aus[k][j], aus[k + 1][j], aus[k + 1][i], hell((GRAU, GRAU2, hell(GRAU, 1.15))[i % 3], 1.0 + .07 * math.sin(k * 1.9 + i)))
            n.viereck(inn[k][j], inn[k][i], inn[k + 1][i], inn[k + 1][j], hell(INNEN if i % 3 else INNEN2, random.uniform(.94, 1.06) * (1 + .05 * math.sin(k * 2.3 + i))))
            for (e, m_) in ((i, i - 1), (j, j)):
                if offen(m_, k): n.viereck(aus[k][e], inn[k][e], inn[k + 1][e], aus[k + 1][e], HELLH)
        else:
            if not offen(i, k + 1): n.viereck(aus[k + 1][i], aus[k + 1][j], inn[k + 1][j], inn[k + 1][i], HELLH)
            if k > 0 and not offen(i, k - 1): n.viereck(aus[k][i], aus[k][j], inn[k][j], inn[k][i], HELLH)
for i in range(S): n.viereck(aus[-1][i], aus[-1][(i + 1) % S], inn[-1][(i + 1) % S], inn[-1][i], hell(HELLH, .9))
WURZELN = []
for w, l in ((40, 2.6), (78, 2.2), (120, 3.0), (165, 2.4), (208, 2.9), (250, 2.4), (300, 2.7), (330, 2.0)):       # Wurzeln
    WURZELN.append(([P(w, 3.6, 1.0), P(w + 4, 4.6, .55), P(w + 9, 4.4 + l * .6, .2), P(w + 6, 4.4 + l, -.1)], [.55, .42, .28, .1])); n.rohr(*WURZELN[-1], 7, bunt(GRAU2))
for w, h, l, st_ in ((-55, 10.2, 4.2, .75), (150, 9.8, 4.6, .6), (205, 11.2, 4.0, .9), (285, 12.0, 3.2, 1.2), (20, 12.2, 3.0, 1.3)):   # kahle Äste
    a = P(w, 3.6, h); b_ = P(w + 6, 3.6 + l * .5, h + l * st_ * .4); c_ = P(w - 4, 3.6 + l, h + l * st_)
    n.rohr([a, b_, c_], [.55, .34, .1], 7, bunt(GRAU2)); n.rohr([b_, P(w + 24, 3.6 + l * .85, h + l * st_ * .55 + .6)], [.24, .05], 5, bunt(GRAU2))
# Gesicht: Brauen, Nase, Augenhöhlen (Augen und Lider extra)
for sg in (-1, 1):
    n.rohr([P(sg * 7, 4.6, 6.75), P(sg * 18, 4.8, 6.85), P(sg * 32, 4.4, 6.15)], [.2, .32, .12], 7, bunt(GRAU3, .95, 1.2))
    q_ = P(sg * 17, 4.12, 5.55); n.kugel(q_, .72, 10, 5, GRAU3, 0, 1, .85)
n.rohr([P(0, 4.2, 5.8), P(0, 4.7, 5.0), P(0, 5.05, 4.2), P(0, 4.5, 3.9)], [.2, .36, .5, .3], 8, bunt(GRAU))
n.rohr([P(-20, 4.35, 3.35), P(-9, 4.6, 3.02), P(0, 4.65, 2.98), P(9, 4.6, 3.02), P(20, 4.35, 3.35)], [.12, .26, .28, .26, .12], 7, bunt(GRAU2))   # Oberlippe
# innen: Wendelstufen 40 bis 360 Grad auf 8 m, oberer Boden mit Loch 268 bis 360 Grad
wendel(n, 1.95, 3.4, 8.0, 40.0, 320.0, 34, HOLZ, 1.98, .14)
for i in range(24):
    w0, w1 = i * 15 - 15, i * 15
    r0 = 1.9 if (w0 % 360) >= 268 and (w0 % 360) < 359 else .0
    if r0 > 0: n.viereck(P(w0, 0, 8), P(w1, 0, 8), P(w1, r0, 8), P(w0, r0, 8), hell(HELLH, 1.0)); continue
    for a, b_, c in ((0, 1.2, HELLH), (1.2, 2.3, RING), (2.3, 3.4, HELLH)): n.viereck(P(w0, a, 8), P(w1, a, 8), P(w1, b_, 8), P(w0, b_, 8), hell(c, random.uniform(.92, 1.08)))
for i in range(5): stange(n, P(270 + i * 21, 1.95, 7.9), P(270 + i * 21, 1.95, 8.95), .07, HOLZ2, 5)
n.rohr([P(270 + i * 10.5, 1.95, 8.9) for i in range(9)], [.045] * 9, 5, SEIL, False)
for i in range(7): brett(n, P(97, 3.55 + i * .42, 7.97), P(187, 1), P(97, 1), HOCH, (2.5 - .12 * i, .38, .12), hell(HOLZ, random.uniform(.85, 1.15)))      # Balkon
for sg in (-1, 1):
    m_ = P(97, 1); q_ = P(187, 1)
    a = m_ * 3.9 + q_ * 1.12 * sg; b_ = m_ * 6.1 + q_ * .85 * sg
    for p in (a, b_): stange(n, p + HOCH * 7.95, p + HOCH * 9.0, .08, HOLZ2, 5)
    n.rohr([a + HOCH * 8.95, (a + b_) / 2 + HOCH * 8.82, b_ + HOCH * 8.95], [.045] * 3, 5, SEIL, False); stange(n, m_ * 3.7 + q_ * .8 * sg + HOCH * 6.4, m_ * 5.7 + q_ * .7 * sg + HOCH * 7.85, .13, HOLZ2, 6)
for i in range(26):                      # Garten innen: Moos und Leuchtpilze, auch an der Wand
    a, f = random.uniform(0, 360), random.uniform(.9, 1.7)
    n.klump(P(a, f, .03), random.uniform(.2, .4), hell(MOOS, random.uniform(.85, 1.2)), .4)
for w, r_, h, g in ((200, 1.3, .7, .34), (235, 1.0, .45, .22), (150, 1.4, .55, .26), (95, 1.0, .35, .18), (290, 1.4, .5, .24)): pilz(n, P(w, r_, 0), h, g, TUERK, CREME)
for i in range(16):
    w = i * 47 % 360; h = .9 + (i * 1.37) % 6.2
    if abs(((w + 180) % 360) - 180) < 22 and h < 3: continue
    n.kugel(P(w, 3.32, h), .2 + .06 * (i % 3), 7, 2, (TUERK, GRUEN)[i % 2], .5, 1, .55)
for w in (60, 130, 175, 220, 255): n.blatt(P(w, 1.5, 0), P(w + 180, .5, 1), 1.1, .32, hell(LAUB, .9 + .001 * w), .2, 1.0, 2)
fertig(n, "Fluester")
n = neu(170)                             # unsichtbar: Kollision (Wände mit Tür und Balkon, oberer Boden, Balkon, Wurzeln)
for k in range(len(HS) - 1):
    for i in range(S):
        if not offen(i, k): j = (i + 1) % S; n.viereck(aus[k][i], aus[k][j], aus[k + 1][j], aus[k + 1][i], GRAU); n.viereck(inn[k][j], inn[k][i], inn[k + 1][i], inn[k + 1][j], GRAU)
for i in range(S):
    w0, w1 = i * 15 - 15, i * 15
    n.viereck(P(w0, .01, 8), P(w1, .01, 8), P(w1, 1.9 if 268 <= w0 % 360 < 359 else 3.45, 8), P(w0, 1.9 if 268 <= w0 % 360 < 359 else 3.45, 8), GRAU)
q_ = P(187, 1); m_ = P(97, 1)
# Balkon-Boden und Geländer
n.viereck(m_ * 3.2 + q_ * -1.25 + HOCH * 8.02, m_ * 3.2 + q_ * 1.25 + HOCH * 8.02, m_ * 6.25 + q_ * .9 + HOCH * 8.02, m_ * 6.25 + q_ * -.9 + HOCH * 8.02, GRAU)
for sg in (-1, 1): a, b_ = m_ * 3.9 + q_ * 1.12 * sg, m_ * 6.1 + q_ * .85 * sg; n.viereck(a + HOCH * 8, b_ + HOCH * 8, b_ + HOCH * 9, a + HOCH * 9, GRAU)
for pf, ra in WURZELN: n.rohr(pf, ra, 5, GRAU)
fertig(n, "FluesterStoss")
def lippe(name, unten, seed):
    n = neu(seed)
    k = 8
    for i in range(k):
        w0, w1 = -17 + 34 * i / k, -17 + 34 * (i + 1) / k
        def naht(w): return 1.35 + .22 * math.cos(math.radians(w * 5.2)) + (.12 if int((w + 17) / 4.25 + .01) % 2 else -.05)
        for (z0, z1) in (((0, naht(w0) * .5), (naht(w0) * .5, naht(w0))) if unten else ((naht(w0), (naht(w0) + 2.75) / 2), ((naht(w0) + 2.75) / 2, 2.75))):
            f0 = (naht(w1) / naht(w0)) if unten else 1
            a0, a1 = z0, z1; b0, b1 = (z0 * f0, z1 * f0) if unten else (naht(w1) if z0 == naht(w0) else (naht(w1) + 2.75) / 2, 2.75 if z1 == 2.75 else (naht(w1) + 2.75) / 2)
            wu = 4.32 + .16 * math.sin((z0 + z1) * 1.4)
            n.viereck(P(w0, wu, a0), P(w1, wu, b0), P(w1, wu + .05, b1), P(w0, wu + .05, a1), hell(GRAU if i % 2 else GRAU2, random.uniform(.9, 1.12)))
            n.viereck(P(w1, 4.08, b0), P(w0, 4.08, a0), P(w0, 4.08, a1), P(w1, 4.08, b1), INNEN2)
        z = naht(w0), naht(w1)
        n.viereck(P(w0, 4.35, z[0]), P(w1, 4.35, z[1]), P(w1, 4.08, z[1]), P(w0, 4.08, z[0]), HELLH)
    fertig(n, name)
lippe("FluesterUnten", True, 171); lippe("FluesterOben", False, 172)
n = neu(173); n.kugel((0, 0, 0), .56, 12, 7, glut(lin('ffc04a'))); n.klump((0, .47, 0), .25, DUNKEL, 1, .03); n.klump((.1, .68, .1), .06, glut((1, 1, .9)), 1, .03); fertig(n, "FluesterAuge")
n = neu(174); n.kugel((0, .04, 0), .66, 11, 6, bunt(GRAU2, .95, 1.15)); n.rohr([(-.5, .5, -.12), (0, .72, -.24), (.5, .5, -.12)], [.05] * 3, 5, GRAU3, False); fertig(n, "FluesterLid")
n = neu(175)                             # Blattherz: leuchtender Keim (schwebt in der oberen Stube)
for sg in (-1, 1):
    pk = [(0, -.75), (.42, -.3), (.62, .15), (.45, .5), (.2, .5), (0, .3)]
    for a, b_ in zip(pk, pk[1:]):
        for y in (-.24, .24): n.tri((a[0] * sg, 0, a[1]), (b_[0] * sg, 0, b_[1]), (.24 * sg, y, .05), glut(hell(lin('9dff7a'), .75 if y > 0 else .55)))
n.blatt((0, 0, .3), (.5, 0, 1), .5, .24, GRUEN, .2, .3, 1); n.blatt((0, 0, .3), (-.6, 0, 1), .42, .2, GRUEN, .2, .3, 1)
fertig(n, "FluesterHerz")
n = neu(176)                             # Krone nach dem Wecken: leuchtend grüne Laubkissen
for w, r_, h, g in ((-59, 7.6, 13.6, 1.9), (146, 8.0, 12.9, 2.0), (201, 7.5, 15.0, 1.9), (281, 6.7, 16.0, 1.7), (16, 6.5, 16.3, 1.7), (80, 3.6, 14.6, 1.8), (230, 3.0, 14.8, 1.8), (-20, 3.2, 15.2, 1.7), (150, 4.0, 14.8, 1.7), (-31, 6.4, 13.2, 1.1), (174, 6.6, 12.6, 1.2)):
    n.klump(P(w, r_, h), g, lambda nn, p: hell(lin('a6e04e'), random.uniform(.9, 1.1)) if nn.z > .3 else hell(lin('5fae3e'), random.uniform(.85, 1.1)), .68)
    for k in range(3): n.klump(P(w + k * 7 - 7, r_ + .4 * k, h + g * .55), .16, GRUEN, 1, .05)
fertig(n, "FluesterKrone")
n = neu(177)                             # Keimling (Masse)
for d in (-1, 1): n.blatt((0, 0, .18), (d, .2, .8), .34, .2, LAUB, .2, .5, 1)
stange(n, (0, 0, 0), (0, 0, .22), .025, MOOS, 4); n.klump((0, 0, .3), .06, GRUEN, 1, .04)
fertig(n, "FluesterKeim")

# ================================================================ Zone 20: Holzwal (spaet_wal.gd). Nase +Y, Länge 13
WAL = lin('5f7f8c'); WAL2 = lin('476470'); WALH = lin('e9d3a2'); BIOL = glut(lin('7fe8ff'))
n = neu(20)
prof = [(6.3, .5, .4, .1), (5.9, 1.35, 1.05, .05), (4.9, 2.0, 1.65, 0), (3.2, 2.35, 1.95, 0), (1.0, 2.35, 1.95, 0), (-1.2, 2.0, 1.7, .05), (-3.2, 1.4, 1.25, .2), (-4.9, .8, .75, .45), (-6.0, .45, .42, .65)]
WS = 16
ri = [[Vector((math.cos(k / WS * TAU) * w, y, z + math.sin(k / WS * TAU) * (h if math.sin(k / WS * TAU) > 0 else h * 1.1))) for k in range(WS)] for y, w, h, z in prof]
for e, (a, b_) in enumerate(zip(ri, ri[1:])):
    for k in range(WS):
        j = (k + 1) % WS; mi = (a[k] + b_[j]) / 2; un = math.sin((k + .5) / WS * TAU)
        c = hell(WALH, .84 if k % 2 else 1.05) if un < -.3 else hell(WAL if (k + e) % 2 else WAL2, random.uniform(.92, 1.1))
        n.viereck(a[k], a[j], b_[j], b_[k], c)
mi = Vector((0, 6.55, .08))
for k in range(WS): n.tri(ri[0][k], ri[0][(k + 1) % WS], mi, WALH if math.sin((k + .5) / WS * TAU) < -.3 else WAL)
for sg in (-1, 1):
    n.rohr([(sg * .5, 6.32, -.18), (sg * 1.35, 5.75, -.3), (sg * 2.05, 4.6, -.35), (sg * 2.3, 3.7, -.05)], [.06] * 4, 5, WAL2, False)       # Lächeln
    n.kugel((sg * 2.0, 4.35, .45), .3, 9, 5, CREME); n.klump((sg * 2.2, 4.45, .47), .17, DUNKEL, 1, .04); n.klump((sg * 2.33, 4.52, .55), .05, glut((1, 1, 1)), 1, .02)
    n.rohr([(sg * 1.85, 4.8, .98), (sg * 1.98, 4.35, 1.06), (sg * 2.05, 3.85, .86)], [.07, .1, .05], 5, WAL2)
    for k in range(5): n.klump((sg * (2.33 - .05 * k), 2.6 - k * 1.05, -.15 + .08 * k), .13, BIOL, 1, .05)         # Lichtpunkte
for sg in (-1, 1):                       # eingeritzte Jahresringe an den Flanken
    for r_ in (.35, .62, .9): n.rohr([Vector((sg * 2.37, 1.6 + math.cos(a) * r_, .35 + math.sin(a) * r_ * .8)) for a in [k / 10 * TAU for k in range(11)]], [.035] * 11, 4, WALH, False)
def ruecken(y): 
    for a, b_ in zip(prof, prof[1:]):
        if b_[0] <= y <= a[0]:
            t = (a[0] - y) / (a[0] - b_[0]); return a[3] + a[2] + (b_[3] + b_[2] - a[3] - a[2]) * t
    return 1.0
for i in range(30):                      # Moos-Rücken
    y = 4.3 - i * .24; x = random.uniform(-.95, .95) * (1 if y > -2 else .5); n.klump((x, y, ruecken(y) - .12 - abs(x) * .12), random.uniform(.36, .6), hell(random.choice((MOOS, MOOS2, lin('9cc04a'))), random.uniform(.9, 1.1)), .45)
for x, y, h, g in ((-.65, -2.3, 1.5, .75), (.5, -3.0, 1.2, .6), (.75, -1.5, 1.0, .5), (-.3, -3.9, .8, .45), (.95, 3.7, .7, .38)):      # Wäldchen
    b_ = Vector((x, y, ruecken(y) - .15)); n.rohr([b_, b_ + Vector((.08, 0, h * .5)), b_ + HOCH * h], [.13, .1, .07], 6, bunt(HOLZ2))
    for k in range(3): n.klump(b_ + HOCH * (h + k * .35 * g) + Vector((random.uniform(-.2, .2), random.uniform(-.2, .2), 0)), g * (1 - .22 * k), lambda nn, p: hell(lin('cfe3d2') if nn.z > .4 else lin('8fbf9c'), random.uniform(.92, 1.08)), .75)
# Sitzbank-Reihe (spaet_wal.gd SITZ): y 2.6, 1.5, 0.4, -0.7, Oberkante ~2.25
for y in (2.45, 1.35, .25, -.85):
    z = ruecken(y); brett(n, (0, y, z + .2), (1, 0, 0), (0, 1, 0), HOCH, (1.5, .5, .14), hell(HOLZ, 1.05)); brett(n, (0, y - .3, z + .55), (1, 0, 0), (0, 0, 1), (0, 1, 0), (1.5, .55, .1), hell(HOLZ, .9))
    for sg in (-1, 1): stange(n, (sg * .72, y - .3, z - .1), (sg * .72, y - .3, z + 1.0), .07, HOLZ2, 5); n.klump((sg * .72, y - .3, z + 1.05), .1, GOLD, 1, .05)
for sg in (-1, 1): n.rohr([(sg * 1.0, 3.2, 1.9), (sg * 1.05, 1.2, 1.88), (sg * .95, -1.3, 1.7)], [.07] * 3, 5, SEIL, False)
stange(n, (0, 5.0, 1.45), (0, 5.4, 2.7), .06, HOLZ2, 5); n.kugel((0, 5.45, 2.65), .22, 7, 4, WARM); n.kugel((0, 5.45, 2.8), .27, 7, 2, EISEN, .5, 1, .6)
n.rohr([(0, 3.62, ruecken(3.6) - .1), (0, 3.62, ruecken(3.6) + .16)], [.36, .27], 8, WAL2)        # Atemloch
fertig(n, "Wal")
def flosse(name, sg):                    # Ursprung am Ansatz, zeigt nach außen; geschnitztes Blatt
    n = neu(201)
    pk = [(0, .75), (1.2, 1.0), (2.5, .5), (3.5, -.7), (2.4, -.75), (1.1, -.75), (0, -.55)]
    mi = [(0, .1), (1.2, .15), (2.4, -.1), (3.5, -.7)]
    for z, c in ((.1, WAL), (-.1, WALH)):
        def V(p, m=0): return Vector((p[0] * sg, p[1], z * (1 if not m else 1.9) - .06 * p[0] ** 1.5))
        for a, b_ in ((0, 1), (1, 2), (2, 3)): n.viereck(V(pk[a]), V(pk[b_]), V(mi[b_], 1), V(mi[a], 1), hell(c, 1.05 if a % 2 else .93))
        for (a, b_), (c0, d_) in (((6, 5), (0, 1)), ((5, 4), (1, 2)), ((4, 3), (2, 3))): n.viereck(V(pk[a]), V(pk[b_]), V(mi[d_], 1), V(mi[c0], 1), hell(c, .9 if a % 2 else 1.02))
    fertig(n, name)
flosse("WalFlosseL", -1); flosse("WalFlosseR", 1)
n = neu(202)                             # Schwanz: zwei Blätter, Ursprung am Ansatz
n.rohr([(0, .3, 0), (0, -.5, .1)], [.42, .3], 9, bunt(WAL))
for sg in (-1, 1):
    pk = [(0, -.3), (.9, -.35), (2.1, -1.0), (2.6, -1.9), (1.5, -1.65), (.5, -1.3), (0, -1.0)]
    for z, c in ((.09, WAL), (-.07, WALH)):
        m_ = Vector((1.1 * sg, -.95, z * 2 + .1))
        for a, b_ in zip(pk, pk[1:] + pk[:1]): n.tri((a[0] * sg, a[1], z + .1), (b_[0] * sg, b_[1], z + .1), m_, hell(c, random.uniform(.9, 1.1)))
fertig(n, "WalSchwanz")
n = neu(203)                             # Rufplatz: Baumscheiben-Podest (Radius 4,4, Höhe 0,45) mit Riesenhorn
n.loft([n.ring((0, 0, 0), 4.55, 22), n.ring((0, 0, .38), 4.45, 22), n.ring((0, 0, .45), 4.3, 22)], lambda p: hell(RINDE if random.random() < .6 else RINDE2, random.uniform(.9, 1.1)), False)
for a, b_, c in ((0, 1.0, RING), (1.0, 1.2, HOLZ2), (1.2, 2.3, HELLH), (2.3, 2.5, RING), (2.5, 3.7, HELLH), (3.7, 4.3, RING)): n.loft([n.ring((0, 0, .45), max(a, .01), 22), n.ring((0, 0, .45), b_, 22)], lambda p, c=c: hell(c, random.uniform(.94, 1.06)), False)
for w in (-28, 28): brett(n, P(w, 4.75, .12), P(w + 90, 1), P(w, 1), HOCH, (1.7, .6, .24), HOLZ)
for sg in (-1, 1): stange(n, (sg * .55, -2.3, .4), (sg * .12, -2.6, 2.1), .12, HOLZ2, 6)
hp = [(-1.1, -2.6, 1.35), (-.6, -2.6, 1.5), (0, -2.6, 2.05), (.75, -2.6, 2.55), (1.55, -2.6, 2.75), (2.3, -2.5, 3.2), (2.85, -2.3, 4.0)]
n.rohr(hp, [.07, .12, .2, .3, .42, .62, 1.0], 11, lambda p: hell(GOLD, 1) if int(p.x * 2.4 + 9) % 4 == 0 else hell(lin('b0643c'), random.uniform(.9, 1.1)), False)
d = (Vector(hp[-1]) - Vector(hp[-2])).normalized(); n.loft([n.ring(Vector(hp[-1]) - d * .6, .45, 11, 0, d), n.ring(Vector(hp[-1]), .96, 11, 0, d)], hell(DUNKEL, 1.6), False)
for w in (120, 150, 210, 240, 75, 285):  # Laternen-Pfosten am Rand
    a = P(w, 4.1, .4); stange(n, a, a + HOCH * 1.2, .08, HOLZ2, 5); n.kugel(a + HOCH * 1.35, .2, 7, 4, BIOL); n.kugel(a + HOCH * 1.45, .25, 7, 2, WALH, .5, 1, .6)
for i in range(18): 
    w = i * 20 + 7
    if abs(((w + 180) % 360) - 180) < 45: continue
    n.klump(P(w, 4.6, .1), random.uniform(.25, .45), hell(MOOS, random.uniform(.8, 1.1)), .6)
fertig(n, "WalPlatz")

# ================================================================ Zone 23: Schlafende Inseln (spaet_inseln.gd). Ursprung = Gras-Oberkante
NACHT = lin('4fc4a4'); NACHT2 = lin('8bf0bf'); FELS = lin('a79bea'); FELS2 = lin('8478cf'); STERN = glut(lin('ffe38a')); BLAU = glut(lin('8fb8ff'))
for v, (r_, tief) in enumerate(((1.9, 1.5), (1.55, 1.25), (2.5, 1.9))):
    n = neu(230 + v)
    k = 11; f = [random.uniform(.88, 1.1) for _ in range(k)]; f[2] = f[3] = 1.0   # vorn glatt: da sitzt das Gesicht
    def rg(z, m): return [Vector((math.cos(i / k * TAU) * r_ * m * f[i], math.sin(i / k * TAU) * r_ * m * f[i], z)) for i in range(k)]
    n.loft([rg(-tief, .12), rg(-tief * .82, .45), rg(-tief * .6, .82), rg(-.22, .98)], lambda p: hell(FELS if random.random() > .4 else FELS2, random.uniform(.88, 1.12)), False, True)
    n.loft([rg(-.24, 1.03), rg(-.08, 1.06), rg(0, .97)], lambda p: hell(NACHT if random.random() > .4 else NACHT2, random.uniform(.9, 1.1)))
    n.rohr(rg(-.2, 1.05) + [rg(-.2, 1.05)[0]], [.045] * (k + 1), 4, BLAU, False)      # leuchtender Rand: nachts sieht man jede Stufe
    for i in range(7):
        a = random.random() * TAU; n.blatt((math.cos(a) * r_ * .85, math.sin(a) * r_ * .85, 0), (math.cos(a), math.sin(a), .9), .5, .13, NACHT2, .2, .7, 1)
    for i in range(4 + v): a = random.random() * TAU; g = random.uniform(.2, .8) * r_; n.klump((math.cos(a) * r_ * .8, math.sin(a) * r_ * .8, -tief * random.uniform(.25, .5)), .1, BLAU, 1.5, .1)
    a = 2.2 + v; pilz(n, (math.cos(a) * r_ * .7, math.sin(a) * r_ * .7, 0), .4, .24, lin('7d6be0'), CREME, STERN)
    fertig(n, "Insel%d" % v)
n = neu(235)                             # Sprungblatt: federt (Ursprung unten Mitte)
stange(n, (0, 0, 0), (0, 0, .28), .16, NACHT, 6)
for i in range(6):
    a = i / 6 * TAU; b_ = (i + 1) / 6 * TAU; mi = Vector((0, 0, .3))
    p0, p1 = Vector((math.cos(a) * .55, math.sin(a) * .55, .36)), Vector((math.cos(b_) * .55, math.sin(b_) * .55, .36)); sp = Vector((math.cos((a + b_) / 2) * 1.0, math.sin((a + b_) / 2) * 1.0, .52))
    n.tri(mi, p0, p1, STERN if i % 2 else glut(lin('ffc861'))); n.tri(p0, sp, p1, hell(lin('8f7df0'), 1.1 if i % 2 else .9))
fertig(n, "InselBlatt")
n = neu(236)                             # Sternbaum auf der obersten Insel, Laterne extra
n.rohr([(0, 0, -.1), (.12, 0, .8), (-.1, 0, 1.7), (.1, 0, 2.5), (.75, 0, 2.95), (1.15, 0, 2.7)], [.26, .18, .15, .12, .08, .05], 7, bunt(lin('8f86c8')))
for m_, g in (((-.2, 0, 2.7), .8), ((.3, .3, 3.1), .7), ((-.5, -.3, 2.4), .55), ((.4, -.4, 2.8), .55)): n.klump(m_, g, lambda nn, p: hell(lin('5b74e0') if nn.z > .1 else lin('3f4fb4'), random.uniform(.9, 1.15)), .7)
for i in range(12): a = random.random() * TAU; n.klump((math.cos(a) * .8, math.sin(a) * .7, 2.75 + random.uniform(-.35, .5)), .07, STERN, 1, .05)
fertig(n, "SternBaum")
def stern(n, m, r_, d, col):
    m = Vector(m); v_ = [m + Vector((math.sin(i / 10 * TAU) * (r_ if i % 2 == 0 else r_ * .46), 0, math.cos(i / 10 * TAU) * (r_ if i % 2 == 0 else r_ * .46))) for i in range(10)]
    for y in (-d, d):
        for i in range(10): n.tri(v_[i], v_[(i + 1) % 10], m + Vector((0, y, 0)), glut(hell(col, 1.0 if i % 2 else .78)))
n = neu(237); stern(n, (0, 0, 0), .5, .2, lin('ffd96a')); n.rohr([(0, 0, .5), (0, 0, .8)], [.02, .02], 4, SEIL); fertig(n, "Stern")
n = neu(238)                             # Schlafplatz: Kreis aus Steinen mit Pflöcken, die Inseln liegen darin
for i in range(20): n.klump(P(i * 18, 12.6 + .5 * math.sin(i * 2.1), .1), random.uniform(.28, .5), lambda nn, p: hell(NACHT2, 1) if nn.z > .5 else hell(FELS, random.uniform(.85, 1.1)), .7) if abs(((i * 18 + 180) % 360) - 180) > 20 else None
for i in range(8): a = P(i * 45 + 20, 12.0); n.klump(a + HOCH * .1, .1, BLAU, 1.6, .1); n.blatt(a, (.3, .2, 1), .7, .16, NACHT2, .2, .5, 1); n.blatt(a, (-.4, .1, 1), .6, .16, NACHT, .2, .5, 1)
fertig(n, "InselPlatz")
n = neu(239)                             # Schlafgesicht vorn an jeder Insel (nachts wach): zwei Lider, Mund
for sg in (-1, 1): n.rohr([(sg * .5, 0, .03), (sg * .43, .04, -.03), (sg * .33, .06, -.055), (sg * .23, .04, -.03), (sg * .16, 0, .03)], [.045] * 5, 4, DUNKEL, False)
n.kugel((0, -.02, -.2), .08, 7, 3, DUNKEL)
ROT = lin('e0483c'); n.rohr([(-.42, -.1, .3), (.42, -.1, .3)], [.1, .1], 6, CREME)                       # Zipfelmütze
for i, (a, b_, r1, r2) in enumerate((((0, -.12, .3), (.02, -.14, .6), .4, .3), ((.02, -.14, .6), (.18, -.12, .85), .3, .19), ((.18, -.12, .85), (.48, -.05, .82), .19, .08))): stange(n, a, b_, r1, ROT if i % 2 == 0 else CREME, 8, r2)
n.kugel((.55, -.03, .74), .12, 7, 4, CREME)
fertig(n, "InselSchlaf")
n = neu(240)
for sg in (-1, 1): n.kugel((sg * .33, 0, .02), .13, 8, 4, CREME); n.klump((sg * .33, .11, .02), .07, DUNKEL, 1, .03)
n.rohr([(-.14, .02, -.18), (0, .06, -.26), (.14, .02, -.18)], [.035] * 3, 4, DUNKEL, False)
fertig(n, "InselWach")

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "spaetzonen.glb"), list(out.values()))


# ---------------------------------------------------------------- Bilder: Karten-Symbole (und Vorschau, wenn ein Ordner angegeben ist)
def lage(name, *orte):
    """Kopien an Ort und Stelle: (x, y, z, drehung um y in Grad)"""
    a = []
    for o in orte:
        k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.location = o[:3]; k.rotation_euler = (0, math.radians(o[3]) if len(o) > 3 else 0, 0); a.append(k)
    return a


GRUPPE = {
    8: lage("Rutsche", (0, 0, 0)) + lage("RutscheWasser", (0, 0, 0)),
    11: lage("TrudePanzer", (0, 0, 0)) + lage("TrudeKopf", (0, 2.2, 1.15)) + lage("TrudeBein", (-1.15, 1.45, .95), (1.15, 1.45, .95), (-1.15, -1.45, .95), (1.15, -1.45, .95)) + lage("TrudeSchwanz", (0, -2.4, 1.0)),
    14: lage("Saegewerk", (0, 0, 0)) + lage("SaegeFluegel", (-2.61, 1.85, 7.75, 20)) + lage("SaegeRad", (-1.2, 1.05, 3.0)) + lage("SaegeRiemen", (-1.2, 1.32, 3.0)) + lage("SaegeBlatt", (3.6, .2, 1.25)) + lage("SaegeWagen", (1.5, .2, .8)) + lage("SaegeStamm", (1.5, .2, 1.3)),
    17: lage("Fluester", (0, 0, 0)) + lage("FluesterAuge", tuple(P(-17, 4.45, 5.55)), tuple(P(17, 4.45, 5.55))) + lage("FluesterKrone", (0, 0, 0)) + lage("FluesterUnten", (0, 0, -1.1)) + lage("FluesterOben", (0, .25, 1.15)),
    20: lage("Wal", (0, 0, 0)) + lage("WalFlosseL", (-2.1, 2.2, -.7)) + lage("WalFlosseR", (2.1, 2.2, -.7)) + lage("WalSchwanz", (0, -6.0, .65)),
    23: lage("Insel0", (0, 0, 0), (-3.2, 1, 2.2)) + lage("Insel1", (3.0, -1, 3.4)) + lage("Insel2", (0, -2, 6.2)) + lage("SternBaum", (0, -2, 6.2)) + lage("Stern", (1.15, -2, 8.2)) + lage("InselBlatt", (0, 0, 0), (-3.2, 1, 2.2), (3.0, -1, 3.4)),
}
BLICKE = {8: (-.9, 1.5, .8), 11: (1.0, 1.5, .7), 14: (.45, 1.6, .45), 17: (.35, 1.6, .25), 20: (1.3, 1.1, .35), 23: (.4, 1.6, .35)}
for z, objs in GRUPPE.items():
    ziel = os.path.join(D, "..", "icons", "sz_%d.png" % z)
    render_icon(ziel, objs, 620, cam_dir=BLICKE[z])
    subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1]); len(sys.argv) > 2 and c.save(sys.argv[2])", ziel] + ([os.path.join(sys.argv[1], "sz_%d.png" % z)] if len(sys.argv) > 1 else []), check=True)
if len(sys.argv) > 1:
    for nm in ("Fluester", "Schild", "Boot", "TrudeTarnung", "WalPlatz", "TrudeNest", "FluesterUnten"): render_icon(os.path.join(sys.argv[1], nm + ".png"), [out[nm]], 420, cam_dir=(.35, 1.6, .55))
