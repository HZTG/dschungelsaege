"""Runde 204: die Holzburg für Runde 2 (burg.gd). Sechs Abschnitte, dazu Ritter, Zapfen und Zelte für die Zapfenschlacht.
B(x, y, z) nimmt Godot-Maße (y oben, vorne ist -z). /tmp/claude-0/bvenv/bin/python art/burg.py"""
import math, os, random, sys
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
from lib import *
reset()
random.seed(204)
RINDE = mat("BurgRinde", (0.42, 0.28, 0.17)); HOLZ = mat("BurgHolz", (0.72, 0.51, 0.30)); HELL = mat("BurgHell", (0.86, 0.68, 0.43))
DUNKEL = mat("BurgDunkel", (0.27, 0.18, 0.12)); ROT = mat("BurgRot", (0.78, 0.20, 0.16)); BLAU = mat("BurgBlau", (0.20, 0.42, 0.72)); GELB = mat("BurgGelb", (0.96, 0.75, 0.22))
GRUEN = mat("BurgGruen", (0.30, 0.62, 0.34)); GRUEN2 = mat("BurgGruen2", (0.18, 0.45, 0.30)); BAUCH = mat("BurgBauch", (0.92, 0.82, 0.50)); STAHL = mat("BurgStahl", (0.55, 0.58, 0.62), 0.5, 0.4)
KUERBIS = mat("BurgKuerbis", (0.93, 0.49, 0.13)); RUEBE = mat("BurgRuebe", (0.80, 0.42, 0.62)); WEISS = mat("BurgWeiss", (0.97, 0.95, 0.88)); LICHT = mat("BurgLicht", (1.0, 0.75, 0.3), emit=(1.0, 0.65, 0.2))
B = lambda x, y, z: (x, -z, y)
X90 = (0, math.pi / 2, 0); Y90 = (math.pi / 2, 0, 0)
out = []
def N(o, name): out.append(join(o, name))
def klotz(gx, gy, gz, x, y, z, m, bv=0.02, rot=(0, 0, 0)): return box((gx, gz, gy), B(x, y, z), m, bv, rot=rot)
def pfahl(x, z, h, r=0.27, m=RINDE):
    h += random.uniform(-0.12, 0.12)
    return [cyl(r, h, B(x, h / 2, z), m, 7), cyl(r, 0.42, B(x, h + 0.21, z), HELL, 7, r2=0.02)]
def balken(a, b, r, m, n=7):
    a, b = Vector(B(*a)), Vector(B(*b)); d = b - a
    return cyl(r, d.length, tuple((a + b) / 2), m, n, rot=tuple(d.to_track_quat('Z', 'Y').to_euler()))
def schildchen(x, y, z, c1, c2): return [cyl(0.42, 0.1, B(x, y, z), c1, 8, rot=Y90), cyl(0.2, 0.16, B(x, y, z), c2, 8, rot=Y90)]
def fahne(x, y, z, c): return [cyl(0.05, 1.6, B(x, y + 0.8, z), HOLZ, 6), klotz(0.95, 0.55, 0.04, x + 0.5, y + 1.3, z, c, 0.0), klotz(0.4, 0.2, 0.05, x + 0.4, y + 1.3, z, GELB, 0.0)]

# 1 ---------------------------------------------------------------- Tor und Palisaden
o = []
for s in (-1, 1):
    for i in range(11): o += pfahl(s * (2.55 + i * 0.52), 1.0, 3.0)
    for i in range(17): o += pfahl(s * 8.0, 1.25 + i * 0.52, 3.0)
    o += [balken((s * 2.3, y, 0.68), (s * 8.0, y, 0.68), 0.09, HOLZ) for y in (0.9, 2.3)] + [balken((s * 8.33, y, 1.0), (s * 8.33, y, 9.6), 0.09, HOLZ) for y in (0.9, 2.3)]
    o += [cyl(0.42, 4.6, B(s * 2.1, 2.3, 1.0), RINDE, 9), cyl(0.46, 0.2, B(s * 2.1, 4.65, 1.0), HELL, 9), cyl(0.3, 0.5, B(s * 2.1, 5.0, 1.0), HELL, 9, r2=0.05)]
    o += [klotz(1.5, 2.6, 0.14, s * 2.45, 1.45, -0.35, HOLZ, 0.03, rot=(0, 0, s * math.radians(78)))]  # Torflügel stehen offen nach vorn
    o += [klotz(1.4, 0.16, 0.2, s * 2.45, y, -0.35, STAHL, 0.01, rot=(0, 0, s * math.radians(78))) for y in (0.7, 2.2)]
    o += schildchen(s * 5.2, 1.7, 0.6, ROT if s > 0 else BLAU, GELB)
for i in range(31): o += pfahl(-7.8 + i * 0.52, 9.6, 3.0)
o += [balken((-8, y, 9.92), (8, y, 9.92), 0.09, HOLZ) for y in (0.9, 2.3)]
o += [balken((-2.7, 4.15, 1.0), (2.7, 4.15, 1.0), 0.3, HOLZ, 9), klotz(2.6, 0.85, 0.12, 0, 4.15, 0.66, ROT, 0.04), klotz(2.3, 0.55, 0.16, 0, 4.15, 0.65, GELB, 0.04)]
o += [cyl(0.2, 0.2, B(0, 4.15, 0.6), HELL, 9, rot=Y90), cyl(0.13, 0.22, B(0, 4.15, 0.59), RINDE, 9, rot=Y90)]
N(o, "BurgMauer")

# 2 ---------------------------------------------------------------- Wachturm (Mitte unten)
o = []
for i in range(11):  # Blockhaus aus liegenden Stämmen
    y = 0.24 + i * 0.47
    for s in (-1, 1):
        o += [balken((-1.42, y, s * 1.12), (1.42, y, s * 1.12), 0.24, RINDE if i % 2 else HOLZ), balken((s * 1.12, y + 0.2, -1.42), (s * 1.12, y + 0.2, 1.42), 0.24, HOLZ if i % 2 else RINDE)]
o += [klotz(2.2, 5.2, 2.2, 0, 2.6, 0, DUNKEL, 0.0), klotz(3.3, 0.2, 3.3, 0, 5.35, 0, HELL, 0.04)]
for s in (-1, 1):
    for t in (-1.35, -0.45, 0.45, 1.35): o += [klotz(0.55, 0.75, 0.16, t, 5.8, s * 1.55, HOLZ, 0.03), klotz(0.16, 0.75, 0.55, s * 1.55, 5.8, t, HOLZ, 0.03)]
    for t in (-1, 1): o += [cyl(0.13, 2.1, B(s * 1.35, 6.5, t * 1.35), RINDE, 7)]
    o += [klotz(0.7, 0.9, 0.12, 0, 3.4, s * 1.36, DUNKEL, 0.0), klotz(0.12, 0.9, 0.16, 0, 3.4, s * 1.37, HELL, 0.0), klotz(0.95, 0.12, 0.2, 0, 2.9, s * 1.4, HELL, 0.01)]
o += [cyl(2.75, 2.2, B(0, 8.6, 0), ROT, 4, r2=0.06, rot=(0, 0, math.pi / 4)), cyl(2.85, 0.16, B(0, 7.5, 0), HELL, 4, rot=(0, 0, math.pi / 4))]
o += fahne(0, 9.5, 0, BLAU) + [cyl(0.16, 0.3, B(0, 6.9, 0), LICHT, 7), cyl(0.03, 0.4, B(0, 7.2, 0), DUNKEL, 5)]
N(o, "BurgTurm")

# 3 ---------------------------------------------------------------- Wehrgang mit Treppe
o = [klotz(0.32, 0.14, 2.7, -6.5 + i * 0.342, 2.93, 2.65, HELL if i % 2 else HOLZ, 0.01) for i in range(39)]
o += [balken((-6.6, 2.72, z), (6.6, 2.72, z), 0.14, RINDE) for z in (1.6, 3.75)]
o += [cyl(0.17, 2.6, B(x, 1.3, z), RINDE, 7) for x in (-6.3, -2.6, 2.6, 6.3) for z in (1.75, 3.75)]
for i in range(13):  # Zinnen, vor den Schleudern niedriger
    x = -6.24 + i * 1.04; tief = min(abs(abs(x) - 5.3), abs(abs(x) - 3.4)) < 0.75
    o += [klotz(0.92, 0.5 if tief else 1.1, 0.2, x, 3.25 if tief else 3.55, 1.32, HOLZ, 0.04)]
o += [balken((-5.3, 3.95, 3.95), (6.6, 3.95, 3.95), 0.07, HOLZ), balken((-5.3, 3.5, 3.95), (6.6, 3.5, 3.95), 0.05, HOLZ)] + [cyl(0.08, 1.0, B(-5.3 + i * 1.7, 3.5, 3.95), RINDE, 6) for i in range(8)]
o += [klotz(1.3, 0.14, 1.4, -5.95, 2.93, 4.7, HOLZ, 0.02)] + [cyl(0.14, 2.86, B(x, 1.43, 5.25), RINDE, 7) for x in (-6.45, -5.45)]
o += [klotz(0.46, 0.12, 1.3, -5.1 + i * 0.4, 2.7 - i * 0.255, 4.7, HELL if i % 2 else HOLZ, 0.02) for i in range(11)]
o += [balken((-5.4, 2.75, z), (-0.95, 0.05, z), 0.11, RINDE) for z in (4.12, 5.28)] + [balken((-5.4, 3.85, 5.33), (-1.2, 1.1, 5.33), 0.06, HOLZ), cyl(0.08, 1.1, B(-1.2, 0.55, 5.33), RINDE, 6), balken((-6.55, 3.85, 5.33), (-5.4, 3.85, 5.33), 0.06, HOLZ), balken((-6.55, 3.85, 4.0), (-6.55, 3.85, 5.33), 0.06, HOLZ), cyl(0.08, 1.0, B(-6.55, 3.4, 5.33), RINDE, 6), cyl(0.08, 1.0, B(-5.4, 3.4, 5.33), RINDE, 6)]
N(o, "BurgGang")

# 4 ---------------------------------------------------------------- Rittersaal (offen nach vorn) mit zwei Thronen
o = [klotz(6.6, 0.16, 3.0, 0, 0.08, 7.9, HOLZ, 0.03), klotz(1.3, 0.05, 2.0, 0, 0.18, 7.3, ROT, 0.0)]
o += [cyl(0.2, 3.3, B(x, 1.65, z), RINDE, 8) for x in (-3.1, 3.1) for z in (6.55, 9.15)]
o += [klotz(0.5, 2.9, 0.12, -2.85 + i * 0.518, 1.6, 9.2, HELL if i % 2 else HOLZ, 0.02) for i in range(12)]
o += [klotz(7.3, 0.18, 2.45, 0, 4.05, 7.9 - s * 0.95, ROT, 0.03, rot=(s * -0.72, 0, 0)) for s in (-1, 1)] + [balken((-3.75, 4.92, 7.9), (3.75, 4.92, 7.9), 0.17, HOLZ)]
o += [balken((-3.3, 3.25, z), (3.3, 3.25, z), 0.15, HOLZ) for z in (6.55, 9.15)]
for x in (-0.95, 0.95):
    o += [klotz(1.0, 0.45, 0.8, x, 0.39, 8.55, HOLZ, 0.04), klotz(0.85, 0.1, 0.7, x, 0.66, 8.5, ROT if x < 0 else BLAU, 0.04), klotz(1.05, 1.9, 0.16, x, 1.2, 8.95, HOLZ, 0.05), klotz(0.75, 1.1, 0.1, x, 1.35, 8.85, ROT if x < 0 else BLAU, 0.04)]
    o += [klotz(0.14, 0.35, 0.8, x + s * 0.5, 0.8, 8.55, HELL, 0.03) for s in (-1, 1)] + [cyl(0.13, 0.3, B(x + s * 0.4, 2.3, 8.95), GELB, 5, r2=0.02) for s in (-1, 0, 1)]
o += schildchen(-2.2, 2.2, 9.08, BLAU, GELB) + schildchen(2.2, 2.2, 9.08, ROT, GELB)
for x in (-3.1, 3.1): o += [cyl(0.06, 0.6, B(x, 2.0, 6.28), DUNKEL, 6), cyl(0.12, 0.3, B(x, 2.4, 6.28), LICHT, 6, r2=0.03)]
o += [balken((2.55, 0.16, 7.0), (2.55, 1.0, 7.0), 0.36, HOLZ, 9), cyl(0.12, 0.25, B(2.5, 1.12, 7.0), GELB, 7)]
N(o, "BurgSaal")

# 5 ---------------------------------------------------------------- Riesen-Schleuder (Füße auf dem Wehrgang), Hocker dahinter, Zapfenkorb, Zelt der Ritter
o = [cyl(0.16, 1.0, B(0, 0.5, 0), RINDE, 8), klotz(0.7, 0.14, 0.6, 0, 0.07, 0, HOLZ, 0.03)]
for s in (-1, 1): o += [balken((0, 0.9, 0), (s * 0.55, 1.65, 0), 0.12, RINDE), cyl(0.14, 0.1, B(s * 0.55, 1.62, 0), HELL, 8), balken((s * 0.55, 1.55, 0), (s * 0.12, 1.25, 0.5), 0.035, ROT, 5)]
o += [klotz(0.3, 0.22, 0.08, 0, 1.25, 0.52, DUNKEL, 0.03), cyl(0.27, 0.5, B(0, 0.25, 1.0), HOLZ, 9), cyl(0.29, 0.06, B(0, 0.52, 1.0), HELL, 9)]
o += [cyl(0.22, 0.34, B(0.75, 0.17, 0.75), HOLZ, 8, r2=0.27)] + [ico(0.1, B(0.75 + dx, 0.38, 0.75 + dz), DUNKEL) for dx, dz in ((0, 0), (0.12, 0.05), (-0.1, 0.08), (0.03, -0.12))]
N(o, "BurgSchleuder")
o = [cyl(1.05, 2.1, B(0, 1.05, 0), ROT, 8, r2=0.08), cyl(1.12, 0.14, B(0, 0.07, 0), HELL, 8), ico(0.13, B(0, 2.2, 0), GELB)]
o += [cyl(0.62, 1.5, B(s * 0.45, 0.76, 0), DUNKEL, 6, r2=0.05) for s in (-1, 1)]
N(o, "BurgZelt")
N([klotz(0.9, 0.12, 0.75, 0, 0.2, 0, HOLZ, 0.03)] + [cyl(0.17, 0.1, B(x, 0.17, z), RINDE, 8, rot=Y90) for x in (-0.3, 0.3) for z in (-0.42, 0.42)] + [cyl(0.32, 0.85, B(0, 0.68, 0), HOLZ, 9, r2=0.38), cyl(0.39, 0.07, B(0, 0.9, 0), STAHL, 9), cyl(0.35, 0.07, B(0, 0.5, 0), STAHL, 9),
    balken((0.36, 0.85, 0), (0.62, 0.75, -0.2), 0.07, RINDE), klotz(0.1, 0.95, 0.06, 0.62, 1.2, -0.2, HELL, 0.01), klotz(0.34, 0.08, 0.1, 0.62, 0.86, -0.2, DUNKEL, 0.01)] + schildchen(-0.28, 0.75, -0.42, BLAU, GELB), "RitterLeib")
def gesicht(y, r):
    g = [cyl(0.075, 0.08, B(s * 0.14, y + 0.06, -r), DUNKEL, 3, rot=Y90) for s in (-1, 1)] + [klotz(0.3, 0.07, 0.08, 0, y - 0.12, -r + 0.01, DUNKEL, 0.0)]
    return g + [klotz(0.06, 0.05, 0.1, s * 0.07, y - 0.1, -r, WEISS, 0.0) for s in (-1, 1)]
N([ico(0.4, B(0, 0.34, 0), KUERBIS, 2, (1, 1, 0.82))] + [ico(0.2, B(0.27 * math.cos(a), 0.34, 0.27 * math.sin(a)), KUERBIS, 1, (1, 1, 1.5)) for a in [i * math.pi / 4 for i in range(8)]] + [cyl(0.06, 0.2, B(0, 0.72, 0), GRUEN2, 6)] + gesicht(0.36, 0.47) + [cyl(0.34, 0.12, B(0, 0.66, 0), STAHL, 9, r2=0.25)], "RitterKuerbis")
N([ico(0.36, B(0, 0.36, 0), RUEBE, 2, (1, 1, 1.05)), ico(0.33, B(0, 0.28, 0), WEISS, 2, (1, 1, 0.9))] + [balken((0, 0.66, 0), (0.22 * math.cos(a), 1.05, 0.22 * math.sin(a)), 0.05, GRUEN, 5) for a in (0, 1.6, 3.1, 4.7)] + gesicht(0.36, 0.35), "RitterRuebe")
N([ico(0.17, (0, 0, 0), RINDE, 1, (0.85, 0.85, 1.3)), ico(0.12, (0, 0, 0.12), DUNKEL, 1, (0.9, 0.9, 1.0))], "BurgZapfen")

# 6 ---------------------------------------------------------------- Holzdrache auf dem Dach (Körper), Kopf und Flügel einzeln, Glocke
weg = [(3.75, 4.35, 9.0), (3.5, 4.95, 8.5), (2.9, 5.4, 8.1), (2.1, 5.75, 7.9), (1.1, 6.1, 7.9), (0, 6.5, 7.7), (0, 7.3, 6.9), (0, 8.35, 6.4), (0, 9.35, 6.2), (0, 10.2, 5.8)]
dick = [0.14, 0.3, 0.52, 0.8, 1.08, 1.28, 1.05, 0.76, 0.6, 0.56]
o = []
for i, ((x, y, z), r) in enumerate(zip(weg, dick)):
    o += [ico(r, B(x, y, z), GRUEN if i % 2 else GRUEN2, 2 if r > 0.4 else 1)]
    if i: o += [balken(weg[i - 1], weg[i], min(r, dick[i - 1]) * 0.93, GRUEN, 9)]
    if i > 1: o += [cyl(0.17, 0.5, B(x, y + r * 0.95, z + (0.35 if i > 6 else 0.05)), GELB, 4, r2=0.02, rot=(-0.5 if i > 6 else 0, 0, 0))]
o += [ico(0.86, B(0, 6.8, 6.75), BAUCH, 2, (0.95, 0.9, 1.15)), cyl(0.3, 0.5, B(3.82, 4.1, 9.15), ROT, 4, r2=0.02, rot=(math.pi, 0, 0))]
for s in (-1, 1): o += [ico(0.56, B(s * 1.1, 5.7, 7.2), GRUEN2, 1, (0.8, 1.2, 1.1)), balken((s * 1.1, 5.6, 7.1), (s * 1.2, 4.2, 6.5), 0.27, GRUEN2), ico(0.36, B(s * 1.2, 3.95, 6.4), GRUEN, 1, (1, 1.4, 0.7))]
N(o, "BurgDrache")
o = [ico(0.55, B(0, 0.1, -0.1), GRUEN, 2, (0.95, 1.1, 0.9)), klotz(0.66, 0.36, 0.95, 0, 0.06, -0.8, GRUEN, 0.12), klotz(0.56, 0.14, 0.85, 0, -0.32, -0.72, GRUEN2, 0.05, rot=(-0.22, 0, 0)), klotz(0.46, 0.06, 0.7, 0, -0.18, -0.72, ROT, 0.0, rot=(-0.12, 0, 0))]
for s in (-1, 1):
    o += [ico(0.17, B(s * 0.3, 0.42, -0.4), WEISS, 2), ico(0.09, B(s * 0.33, 0.45, -0.53), DUNKEL, 1), klotz(0.32, 0.09, 0.3, s * 0.3, 0.6, -0.4, GRUEN2, 0.02, rot=(0, s * 0.25, 0)), ico(0.09, B(s * 0.17, 0.26, -1.22), GRUEN2)]
    o += [balken((s * 0.28, 0.5, 0.05), (s * 0.45, 0.95, 0.45), 0.11, GELB, 6), balken((s * 0.45, 0.95, 0.45), (s * 0.4, 1.3, 0.5), 0.07, GELB, 6)] + [cyl(0.06, 0.18, B(s * 0.24, -0.18, z), WEISS, 4, r2=0.01, rot=(math.pi, 0, 0)) for z in (-0.65, -0.9, -1.15)]
k = join(o, "DracheKopf"); k.scale = (1.35, 1.35, 1.35); N([k], "DracheKopf")
for name, s in (("DracheFluegelR", 1), ("DracheFluegelL", -1)):
    f = [(0, 0), (1.5, 1.35), (3.4, 1.5)]
    o = [balken((s * f[i][0], f[i][1], 0), (s * f[i + 1][0], f[i + 1][1], 0), 0.12, GRUEN2) for i in (0, 1)]
    for ex, ez in ((3.3, 1.9), (2.3, 2.2), (1.2, 2.0)): o += [balken((s * 1.5, 1.35, 0), (s * ex, 0.75, ez), 0.06, GRUEN2, 5)]
    pts = [(0, 0, 0), (1.5, 1.35, 0), (3.4, 1.5, 0), (3.3, 0.75, 1.9), (2.75, 0.95, 1.7), (2.3, 0.75, 2.2), (1.7, 0.95, 1.7), (1.2, 0.75, 2.0), (0.3, 0.1, 1.2)]
    for dy in (0.0, 0.05):
        me = bpy.data.meshes.new("haut"); fl = [(1, i, i + 1) for i in range(2, 8)] + [(1, 8, 0)]
        me.from_pydata([B(s * x, y + dy, z) for x, y, z in pts], [], [f if (dy == 0.0) == (s > 0) else f[::-1] for f in fl]); me.update()
        q = bpy.data.objects.new("haut", me); bpy.context.collection.objects.link(q); me.materials.append(BAUCH); o.append(q)
    k = join(o, name); k.scale = (1.3, 1.3, 1.3); N([k], name)
N([cyl(0.09, 1.9, B(x, 0.95, 0), RINDE, 7) for x in (-0.55, 0.55)] + [balken((-0.7, 1.85, 0), (0.7, 1.85, 0), 0.1, HOLZ)] + [klotz(0.24, 0.12, 0.6, x, 0.06, 0, HOLZ, 0.02) for x in (-0.55, 0.55)], "BurgGlockenbock")
N([cyl(0.36, 0.5, B(0, -0.45, 0), GELB, 10, r2=0.18), cyl(0.42, 0.1, B(0, -0.7, 0), GELB, 10), ico(0.18, B(0, -0.2, 0), GELB), ico(0.1, B(0, -0.8, 0), DUNKEL), cyl(0.03, 0.2, B(0, -0.05, 0), DUNKEL, 5)], "BurgGlocke")

export(os.path.join(D, "..", "models", "burg.glb"))
print("Dreiecke", {k.name: sum(len(p.vertices) - 2 for p in k.data.polygons) for k in out})
def setz(name, x=0, y=0, z=0, ry=0.0):
    k = next(q for q in out if q.name == name).copy(); bpy.context.scene.collection.objects.link(k)
    k.matrix_world = Matrix.Translation(B(x, y, z)) @ Matrix.Rotation(ry, 4, 'Z'); return k
alles = [setz(n) for n in ("BurgMauer", "BurgGang", "BurgSaal", "BurgDrache")] + [setz("BurgTurm", s * 8.0, 0, 1.0) for s in (-1, 1)] + [setz("BurgSchleuder", x, 3.0, 1.75) for x in (-5.3, -3.4, 3.4, 5.3)]
alles += [setz("DracheKopf", 0, 10.4, 5.55), setz("DracheFluegelR", 0.7, 7.3, 7.8), setz("DracheFluegelL", -0.7, 7.3, 7.8), setz("BurgGlockenbock", 0, 3, 1.9), setz("BurgGlocke", 0, 4.75, 1.9)]
ziel = sys.argv[1] if len(sys.argv) > 1 else None
if ziel:
    render_icon(os.path.join(ziel, "burg_vorn.png"), alles, 900, cam_dir=(.7, 1.5, .7))
    render_icon(os.path.join(ziel, "burg_hinten.png"), alles, 900, cam_dir=(-.6, -1.0, 1.1))
    r = [setz("RitterLeib"), setz("RitterKuerbis", 0, 1.1, 0), setz("RitterLeib", 2), setz("RitterRuebe", 2, 1.1, 0), setz("BurgZelt", -2.5), setz("BurgZapfen", 1, .5, -.5), setz("BurgSchleuder", 4.2)]
    render_icon(os.path.join(ziel, "ritter.png"), r, 900, cam_dir=(.4, 1.6, .4))
else:
    render_icon(os.path.join(D, "..", "icons", "ww_burg.png"), alles, 480, cam_dir=(.5, 1.5, .45))
