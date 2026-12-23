# Update 160 Wald: Eingänge der Zonen, Ausguck mit ausfahrbarem Fernrohr, Rastlager, Wolkenkranz um den Mega-Baum,
# Sachen der berühmten Riesen, Trieb auf dem Stumpf. Blender: z oben, vorne +Y (= Godot -Z, zum Camp). -> models/waldzonen.glb
# "BarkTor..." und "LeafTor" färbt waldzonen.gd in der Farbe der Zone um.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
from figur_kit import glied, huelle, knolle, kugel
random.seed(160)
D = os.path.dirname(os.path.abspath(__file__))
reset()
B = mat("BarkTor", (0.6, 0.6, 0.6)); BD = mat("BarkTorDunkel", (0.4, 0.4, 0.4)); L = mat("LeafTor", (0.62, 0.62, 0.62)); LD = mat("LeafTorDunkel", (0.45, 0.45, 0.45))
HIRN = mat("Stirnholz", (0.9, 0.72, 0.48)); PL = mat("WoodPlank", (0.62, 0.43, 0.25)); PD = mat("WoodDunkel", (0.42, 0.28, 0.16)); PH = mat("WoodHell", (0.76, 0.57, 0.35))
EIS = mat("EisenTor", (0.34, 0.36, 0.4)); STR = mat("Strick", (0.8, 0.66, 0.42)); FE = mat("Fels", (0.56, 0.55, 0.5)); FD = mat("FelsDunkel", (0.42, 0.42, 0.4)); FH = mat("FelsHell", (0.68, 0.66, 0.58))
MO = mat("Moss", (0.36, 0.56, 0.22)); W = mat("Water", (0.3, 0.6, 0.7)); HOHL = mat("BarkHohl", (0.24, 0.16, 0.1)); PILZ = mat("PilzHut", (0.86, 0.45, 0.22)); PILS = mat("PilzStiel", (0.92, 0.85, 0.7))
MES = mat("Messing", (0.86, 0.64, 0.26)); GLAS = mat("GlasLinse", (0.6, 0.85, 0.95), emit=(0.35, 0.6, 0.7)); TU = mat("TuchRot", (0.8, 0.22, 0.17)); TW = mat("TuchWeiss", (0.95, 0.9, 0.78)); TB = mat("TuchBlau", (0.25, 0.42, 0.72)); TR = mat("TuchRosa", (0.95, 0.5, 0.68))
LAMP = mat("LampenLicht", (1.0, 0.8, 0.4), emit=(1.0, 0.65, 0.2))
out = []
R = random.uniform


def laub(p, r, m=None, n=1):
    return [ico(r * R(0.85, 1.1), (p[0] + R(-.2, .2) * r * (k > 0) * 4, p[1] + R(-.2, .2) * r, p[2] + R(-.1, .1) * r), m or random.choice((L, LD)), 1, (1.15, 0.95, 0.75)) for k in range(n)]


def busch(x, y, r):
    """Übergang zur Hecke"""
    return laub((x, y, r * 0.55), r, L) + laub((x + 0.7 * r, y - 0.3, r * 0.4), r * 0.75, LD)


def balken(a, b, r, m=None, n=8, r2=None):
    a, b = Vector(a), Vector(b)
    t = glied([a, a.lerp(b, .5), b], [r, (r + (r2 or r)) / 2, r2 or r], m or B, n)
    d = (b - a).normalized()
    k = [cyl(r * 0.88 if i else r * 0.9, 0.05, p, HIRN, n, rot=d.to_track_quat('Z', 'Y').to_euler()) for i, p in enumerate((a - d * 0.02, b + d * 0.02))]
    return [t] + k


def wickel(p, r, n=3):
    return [cyl(r, 0.11, (p[0], p[1], p[2] + i * 0.13), STR, 8) for i in range(n)]


# ================================================================ 1 Tor aus dem eigenen Holz
t = []
for s in (-1, 1):
    t += balken((s * 2.95, 0, -0.2), (s * 2.7, 0, 6.3), 0.52, B, 9, 0.42)
    t += [glied([(s * 2.95, 0, 0.9), (s * (2.95 + 0.75 * math.cos(a)), 0.9 * math.sin(a), 0.0)], [0.3, 0.16], BD, 6) for a in (0.2, 1.7, -1.5)]
    t += balken((s * 3.0, 0.1, 3.4), (s * 1.2, 0.1, 5.1), 0.17, BD, 6)
    t += wickel((s * 2.74, 0, 4.95), 0.5)
    t += laub((s * 2.7, 0, 6.6), 0.75) + laub((s * 3.3, 0.1, 6.2), 0.5, LD)
    for i in range(3):  # Holzstapel neben dem Tor
        for k in range(3 - i):
            t += balken((s * (3.85 + k * 0.56 + i * 0.28), -0.9, 0.26 + i * 0.46), (s * (3.85 + k * 0.56 + i * 0.28), 0.95, 0.26 + i * 0.46), 0.27, B, 7)
    t += busch(s * 5.7, 0, 1.0)
t += balken((-4.1, 0, 5.15), (4.1, 0.05, 5.3), 0.36, B, 9)
t += balken((-3.6, 0, 6.0), (3.6, 0, 6.05), 0.2, BD, 7)
for x in (-1.8, -0.6, 0.6, 1.8):
    t += balken((x, 0, 5.4), (x + 0.1, 0, 6.05), 0.11, BD, 6)
out.append(join(t, "TorHolz"))

# ================================================================ 2 Schlucht: zwei Felswände, ein Klemmblock darüber
t = []
for s in (-1, 1):
    for i in range(6):
        h0 = i * 1.15
        for y in (-2.6, 0.0, 2.6):
            b = R(1.5, 2.2) * (1.0 - i * 0.05)
            t.append(box((b * 1.25, 2.9, 1.4), (s * (2.75 + b * 0.5 + R(0, .22) + 0.05 * i), y + R(-.2, .2), h0 + 0.5), random.choice((FE, FE, FD, FH)), 0.22, rot=(R(-.07, .07), R(-.06, .06), R(-.12, .12))))
    t += [knolle((s * R(3.4, 4.3), y, 7.05), 1.1, 1.4, 0.35, MO, 8, 4) for y in (-2.4, 0.2, 2.5)]
    t += [box((0.12, 0.12, R(1.2, 2.6)), (s * 2.62, y, 5.6), LD, 0.03) for y in (-3.1, -1.9, 1.4, 3.0)]
    t += laub((s * 3.6, 2.6, 7.5), 0.7) + busch(s * 5.6, 0.2, 1.3)
    t += [ico(R(.35, .6), (s * R(2.7, 3.4), 4.6 + k * .4, 0.2), FD, 1, (1.2, 1, .7)) for k in range(2)]
t.append(ico(1.0, (0.1, -0.4, 6.75), FE, 2, (3.1, 1.7, 1.15))); t += [knolle((0.2, -0.4, 7.75), 1.9, 1.1, 0.3, MO, 9, 4)]
t += laub((-0.8, -0.3, 8.1), 0.55)
out.append(join(t, "TorSchlucht"))

# ================================================================ 3 Brücke über den Bach, dahinter das Tor
t = []
zz = lambda y: 0.75 * math.cos((y - 4.2) / 3.4 * math.pi / 2) + 0.1  # Bogen über y 0.8..7.6
for i in range(17):
    y = 1.0 + i * 0.4
    t.append(box((3.9 + R(-.15, .15), 0.36, 0.13), (R(-.05, .05), y, zz(y)), random.choice((PL, PL, PH, PD)), 0.03, rot=((zz(y - .1) - zz(y + .1)) / -.2, 0, R(-.02, .02))))
for s in (-1, 1):
    t.append(glied([(s * 1.75, y, zz(y) - 0.2) for y in (0.8, 2.4, 4.2, 6.0, 7.6)], [0.17] * 5, BD, 6))
    for y in (1.2, 3.2, 5.2, 7.2):
        t += balken((s * 2.0, y, zz(y) - 0.3), (s * 2.02, y, zz(y) + 1.05), 0.13, B, 7)
    t.append(glied([(s * 2.02, y, zz(y) + 0.95) for y in (1.0, 2.4, 4.2, 6.0, 7.4)], [0.09] * 5, STR, 6))
    t += balken((s * 2.8, 0, -0.2), (s * 2.75, 0, 5.4), 0.36, B, 8, 0.3)
    t += wickel((s * 2.75, 0, 4.7), 0.36, 2)
    t += [box((0.42, 0.42, 0.55), (s * 2.75, 0.62, 3.6), LAMP, 0.05), box((0.55, 0.55, 0.1), (s * 2.75, 0.62, 3.95), EIS, 0.03), box((0.1, 0.5, 0.1), (s * 2.75, 0.35, 4.05), EIS)]
    t += busch(s * 4.2, 0, 1.15) + busch(s * 5.8, -.2, 1.0)
t += balken((-3.6, 0, 5.05), (3.6, 0, 5.05), 0.3, B, 8)
t += laub((-2.9, 0, 5.75), 0.6) + laub((2.9, 0, 5.75), 0.6)
t.append(box((21, 3.9, 0.1), (0, 4.2, 0.06), W))
for i in range(44):  # Steine am Ufer, nicht auf dem Weg
    x = -10.5 + (i // 2) * 1.0 + R(-.2, .2); s = 1 if i % 2 else -1
    if abs(x) > 2.3:
        t.append(ico(R(.42, .66), (x, 4.2 + s * (2.05 + R(-.1, .15)), 0.1), random.choice((FE, FD, FH, MO)), 1, (1.25, .9, .62)))
for s in (-1, 1):
    t += [ico(R(.7, .9), (s * 10.7, 4.2 + k, 0.2), random.choice((FE, FD)), 1, (1, 1.1, .8)) for k in (-1.4, 0, 1.4)]
    t += [box((0.07, 0.07, R(.7, 1.3)), (s * R(6, 9), 4.2 + R(-1.6, 1.6), 0.45), LD, 0.02, rot=(R(-.2, .2), R(-.2, .2), 0)) for k in range(5)]
out.append(join(t, "TorBruecke"))

# ================================================================ 4 Hohler Riesenstamm zum Durchgehen
N = 24; hz = [0.0, 0.7, 2.0, 3.6, 4.75, 6.4, 8.2]
rad = lambda a, h: (4.7 + 1.5 * math.exp(-h * 0.9) * (0.6 + 0.4 * math.cos(a * 5 + .6)) + 0.18 * math.sin(a * 7) - 0.06 * h)
rand_h = [R(-1.0, 1.3) for _ in range(N)]
bm = bmesh.new(); vs = []
for k, h in enumerate(hz):
    reihe = []
    for i in range(N):
        a = (i + .5) / N * math.tau
        hh = h + (rand_h[i] if k == len(hz) - 1 else 0)
        reihe.append(bm.verts.new((math.cos(a) * rad(a, h), math.sin(a) * rad(a, h) * 0.86, hh)))
    vs.append(reihe)
for k in range(len(hz) - 1):
    for i in range(N):
        j = (i + 1) % N
        am = (i + 1) / N * math.tau
        if abs(math.cos(am)) * 4.7 < 2.5 and hz[k] < 4.7:
            continue
        bm.faces.new((vs[k][i], vs[k][j], vs[k + 1][j], vs[k + 1][i]))
me = bpy.data.meshes.new("s"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("s", me); bpy.context.scene.collection.objects.link(o); o.data.materials.append(B)
bpy.context.view_layer.objects.active = o
t = [o]
bogen = [(-2.75, 0), (-2.7, 3.3), (-1.9, 4.4), (0, 4.95), (1.9, 4.4), (2.7, 3.3), (2.75, 0)]
bm = bmesh.new()  # Innenwand des Durchgangs, schaut nach innen
v0 = [bm.verts.new((x, -4.2, z)) for x, z in bogen]; v1 = [bm.verts.new((x, 4.2, z)) for x, z in bogen]
for i in range(len(bogen) - 1): bm.faces.new((v0[i], v1[i], v1[i + 1], v0[i + 1]))
me = bpy.data.meshes.new("i"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("i", me); bpy.context.scene.collection.objects.link(o); o.data.materials.append(HOHL)
bpy.context.view_layer.objects.active = o
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
mod = o.modifiers.new("d", "SOLIDIFY"); mod.thickness = 0.35; mod.offset = 0
bpy.ops.object.modifier_apply(modifier="d")
t.append(o)
for s in (-1, 1):  # Rindenwulst um beide Öffnungen
    t.append(glied([(x * 1.04, s * 4.05, z) for x, z in bogen], [0.5, 0.42, 0.4, 0.45, 0.4, 0.42, 0.5], BD, 7))
t.append(cyl(4.1, 0.3, (0, 0, 7.4), HOHL, 20))
for i in range(9):  # Wurzeln
    a = i / 9 * math.tau + .2
    if abs(math.cos(a)) * 5 > 3.1:
        t.append(glied([(math.cos(a) * 4.6, math.sin(a) * 4.0, 1.6), (math.cos(a) * 5.9, math.sin(a) * 5.0, 0.5), (math.cos(a) * 7.0, math.sin(a) * 6.0, -0.1)], [0.7, 0.5, 0.2], BD, 6))
t += [knolle((math.cos(a) * 4.2, math.sin(a) * 3.6, 8.0 + rand_h[int(a / math.tau * N)]), 1.0, 0.9, 0.4, MO, 8, 4) for a in (0.4, 1.9, 3.0, 4.4, 5.6)]
for x, z, r in ((3.3, 2.3, .55), (3.75, 3.1, .42), (-3.5, 3.6, .5), (-3.2, 1.7, .38)):
    t += [cyl(r, 0.16, (x, 3.95, z), PILZ, 9, r2=r * .55), cyl(r * .9, 0.07, (x, 3.95, z - .1), PILS, 9)]
t += balken((3.6, 0.5, 6.4), (6.6, 1.2, 8.2), 0.4, B, 7, 0.2)
t += laub((6.7, 1.2, 8.6), 0.95, L, 2) + laub((5.9, 1.4, 8.1), 0.6, LD) + laub((-3, 0, 9.6), 0.8) + busch(-6.9, 0, 1.1) + busch(6.6, 0, 1.0)
out.append(join(t, "TorStamm"))

# ================================================================ 5 Wurzelbogen der letzten Zonen
t = []
def spirale(s, ph, rr, dicke, m):
    p = []
    for i in range(13):
        u = i / 12; a = math.pi * (1 - u) if s > 0 else math.pi * u
        c = Vector((math.cos(a) * 3.55, 0, math.sin(a) * 7.0 if 0 < i < 12 else -0.2))
        w = ph + u * 9.0
        aus = Vector((math.cos(a), 0, math.sin(a) * 1.3)).normalized()
        p.append(c + aus * math.cos(w) * rr + Vector((0, math.sin(w) * rr, 0)))
    return glied(p, [dicke * (1.35 - 0.7 * math.sin(math.pi * i / 12)) for i in range(13)], m, 8)
t += [spirale(1, 0, 0.42, 0.5, B), spirale(1, 2.1, 0.45, 0.42, BD), spirale(1, 4.2, 0.45, 0.46, B), spirale(-1, 1.0, 0.72, 0.17, BD)]
for s in (-1, 1):
    for a in (0.3, 1.2, 2.1, -0.6, -1.5):
        t.append(glied([(s * 3.6, 0, 1.5), (s * (3.9 + .8 * math.cos(a)), 1.1 * math.sin(a), 0.45), (s * (4.1 + 1.7 * math.cos(a)), 2.0 * math.sin(a), -0.1)], [0.5, 0.36, 0.14], random.choice((B, BD)), 6))
    t += [knolle((s * 3.7, 0.5, 1.7), 0.6, 0.35, 0.3, MO, 7, 4), knolle((s * 2.4, 0.3, 6.3), 0.7, 0.4, 0.28, MO, 7, 4)] + busch(s * 5.9, 0, 1.0)
out.append(join(t, "TorWurzel"))
PUNKTE = [(math.cos(a) * 3.55, 0.75, math.sin(a) * 7.0) for a in (0.28, 0.55, 0.85, 1.15, 1.45, 1.7, 2.0, 2.3, 2.62, 2.9)]
BL1 = mat("Bluete", (1.0, 0.66, 0.8)); BL2 = mat("BlueteHell", (1.0, 0.86, 0.92)); GO = mat("GoldBlatt", (1.0, 0.78, 0.22), 0.6, 0.35); STE = mat("SternGlow", (1.0, 0.92, 0.55), emit=(1.0, 0.8, 0.3)); KR = mat("KristallTor", (0.6, 0.95, 1.0), emit=(0.25, 0.5, 0.65)); KR2 = mat("KristallTor2", (0.85, 0.65, 1.0), emit=(0.4, 0.25, 0.6)); RU = mat("RuneGlow", (0.75, 0.45, 1.0), emit=(0.6, 0.25, 1.0))
def schmuck(z):
    t = []
    for i, (x, y, h) in enumerate(PUNKTE):
        if z == 21:
            t += [ico(R(.5, .8), (x, y * .7, h), random.choice((BL1, BL2)), 1, (1.1, .8, .8))]
            t += [cyl(.2, .06, (x + R(-.5, .5), y + .35, h + R(-.4, .4)), BL2, 5, rot=(1.57, 0, R(0, 1)))]
        elif z == 22:
            t += [huelle([(x + dx * .55, y + .1, h + dz * .55), (x, y + .28, h), (x, y, h)] and [(x, y + .05, h + .6), (x + .34, y + .12, h), (x - .34, y + .12, h), (x, y + .05, h - .5), (x, y + .26, h)], GO) for dx, dz in ((0, 1),)]
            t += [huelle([(x + .5, y, h + .45), (x + .7, y + .05, h + .05), (x + .2, y + .05, h + .1), (x + .45, y + .15, h + .1), (x + .5, y, h - .3)], GO)]
        elif z == 23:
            r = R(.34, .6)
            t += [prism([(math.cos(math.pi / 2 + k * math.pi / 5) * r * (1 if k % 2 == 0 else .45), math.sin(math.pi / 2 + k * math.pi / 5) * r * (1 if k % 2 == 0 else .45)) for k in range(10)], .16, (x, y + .05, h), STE, plane='XZ')]
        elif z == 24:
            t += [cyl(R(.16, .28), R(.8, 1.5), (x * 1.06 + R(-.2, .2), y * .6 + R(-.2, .2), h * 1.05), random.choice((KR, KR2)), 6, rot=(R(-.5, .5), x * .12 + R(-.4, .4), 0), r2=0.02) for _ in range(3)]
        else:
            t += [box((.62, .3, .85), (x, y - .05, h), FD, .09, rot=(0, -x * .1, 0)), box((.09, .08, .5), (x - .1, y + .13, h), RU, rot=(0, .25, 0)), box((.09, .08, .34), (x + .1, y + .13, h - .08), RU, rot=(0, -.35, 0))]
    if z == 25:  # altes, freundliches Gesicht über dem Bogen
        t += [knolle((0, .7, 7.2), 1.5, .6, 1.1, B, 12, 7), knolle((0, 1.3, 7.0), .3, .35, .42, BD, 8, 5)]
        for s in (-1, 1):
            t += [knolle((s * .6, 1.2, 7.4), .24, .12, .2, RU, 8, 4), box((.62, .25, .2), (s * .6, 1.28, 7.78), MO, .05, rot=(0, s * -.25, 0))]
        t += [glied([(-.6, 1.2, 6.6), (0, 1.28, 6.42), (.6, 1.2, 6.6)], [.06, .1, .06], HOHL, 5)] + laub((0, .5, 8.5), .9, L, 3)
    return join(t, "TorSchmuck%d" % z)
for z in range(21, 26): out.append(schmuck(z))

# ================================================================ Torflügel (Angel bei x = 0), Schild, Regel-Tafel
t = []
for i in range(5):
    h = 4.15 + 0.12 * i
    t += [box((0.45, 0.16, h), (0.24 + i * 0.46, 0, h / 2 + 0.12), (PL, PD, PL, PH, PL)[i], 0.04)]
for z in (0.9, 3.4): t += [box((2.25, 0.12, 0.3), (1.15, 0.13, z), PD, 0.03), box((1.7, 0.05, 0.13), (0.9, 0.2, z), EIS, 0.02), cyl(0.12, 0.4, (0.02, 0.1, z), EIS, 7)]
t += [box((0.26, 0.11, 2.9), (1.15, 0.13, 2.15), PD, 0.03, rot=(0, 0.72, 0))]
t += [prism([(0.8, 1.6), (1.35, 1.6), (1.25, 2.1), (1.9, 2.1), (1.55, 2.6), (1.75, 2.6), (1.08, 3.35), (0.4, 2.6), (0.6, 2.6), (0.25, 2.1), (0.9, 2.1)], 0.1, (0, 0.21, 0), HIRN, .02, 'XZ')]
t += [cyl(0.16, 0.05, (2.05, 0.14, 2.1), EIS, 8, rot=(1.57, 0, 0))]
out.append(join(t, "TorFluegel"))
t = [box((4.5, 0.18, 1.25), (0, 0, 0), PL, 0.05), box((4.3, 0.06, 1.05), (0, 0.09, 0), PH, 0.02), box((4.3, 0.06, 1.05), (0, -0.09, 0), PH, 0.02)]
for s in (-1, 1): t += [cyl(0.05, 0.8, (s * 1.8, 0, 0.9), STR, 6), box((0.22, 0.3, 1.4), (s * 2.15, 0, 0), PD, 0.04)]
out.append(join(t, "TorSchild"))
t = balken((-0.75, 0, -.1), (-0.75, 0, 2.2), 0.1, PD, 6) + balken((0.75, 0, -.1), (0.75, 0, 2.2), 0.1, PD, 6)
t += [box((1.95, 0.12, 1.15), (0, 0.05, 1.45), PL, 0.04), box((1.75, 0.04, 0.95), (0, 0.12, 1.45), mat("Papier", (0.95, 0.88, 0.7)), 0.01), box((2.2, 0.5, 0.1), (0, 0.05, 2.2), PD, 0.04, rot=(-0.25, 0, 0))]
t += [ico(.22, (s * .8, .1, .1), MO, 1, (1.2, 1, .6)) for s in (-1, 1)]
out.append(join(t, "RegelTafel"))

# ================================================================ Ausguck: Felsen mit Treppe und Plattform, Fernrohr in Teilen
t = []
for i in range(11):
    a = math.pi / 2 + .5 + i / 10 * (math.tau - 1.0)
    for k in range(2):
        r = 2.7 - k * 0.35
        t.append(box((1.75, 1.3, 1.45), (math.cos(a) * r, math.sin(a) * r, 0.55 + k * 1.1), random.choice((FE, FD, FH, FE)), 0.22, rot=(R(-.08, .08), R(-.08, .08), a + math.pi / 2 + R(-.15, .15))))
t += [knolle((math.cos(a) * 3.1, math.sin(a) * 3.1, 1.95), .7, .6, .22, MO, 7, 4) for a in (2.6, 3.9, 5.0, 6.1)]
for i in range(9): t.append(box((0.6, 4.6 - 0.09 * (i - 4) ** 2, 0.16), (-2.4 + i * 0.6, 0, 2.38), random.choice((PL, PL, PH, PD)), 0.03))
for i in range(6): t.append(box((1.9, 0.62, 0.42 + 0.36 * i), (0, 4.75 - i * 0.5, (0.42 + 0.36 * i) / 2), FH if i % 2 else FE, 0.07))
for i in range(8):
    a = math.pi / 2 + .62 + i / 7 * (math.tau - 1.24)
    t += balken((math.cos(a) * 2.45, math.sin(a) * 2.2, 2.4), (math.cos(a) * 2.5, math.sin(a) * 2.25, 3.35), 0.09, B, 6)
g = [(math.cos(math.pi / 2 + .62 + i / 14 * (math.tau - 1.24)) * 2.5, math.sin(math.pi / 2 + .62 + i / 14 * (math.tau - 1.24)) * 2.25, 3.3) for i in range(15)]
t += [glied(g, [0.075] * 15, BD, 6)] + laub((3.2, -1.6, .5), .8, L) + laub((-3.3, -1.0, .45), .75, LD)
out.append(join(t, "Ausguck"))
t = [cyl(0.55, 0.22, (0, 0, 0.11), PD, 9), cyl(0.36, 1.5, (0, 0, 0.8), PL, 9), cyl(0.41, 0.12, (0, 0, 0.35), MES, 9), cyl(0.41, 0.12, (0, 0, 1.5), MES, 9)]
t += [cyl(0.11, 0.5, (0, 0.55, 1.35), MES, 8, rot=(1.57, 0, 0), r2=.15), cyl(0.17, 0.07, (0, 0.82, 1.35), mat("Leder", (.3, .18, .1)), 8, rot=(1.57, 0, 0))]
t += [cyl(0.24, 0.07, (0.42, 0, 0.85), EIS, 10, rot=(0, 1.57, 0)), box((.07, .07, .36), (0.5, 0, 1.0), EIS), kugel((0.62, 0, 1.18), .07, TU)]
out.append(join(t, "RohrFuss"))
for i, r in enumerate((0.29, 0.23, 0.17)): out.append(join([cyl(r, 2.0, (0, 0, -1.0), PH if i % 2 else PL, 9), cyl(r + .05, 0.14, (0, 0, -.07), MES, 9)], "Rohr%d" % (i + 1)))
t = [box((.46, .5, .5), (0, 0, .22), PL, .06), cyl(.22, .5, (0, .4, .24), MES, 9, rot=(-1.57, 0, 0), r2=.27), cyl(.22, .04, (0, .655, .24), GLAS, 9, rot=(1.57, 0, 0)), box((.56, .56, .09), (0, 0, .5), PD, .03)]
out.append(join(t, "RohrKopf"))

# ================================================================ Rastlager-Ecke: Bank, Fahnenmast, Laterne
t = balken((-1.0, 0, .42), (1.0, .1, .42), .26, B, 8) + [box((.3, .5, .3), (s * .7, 0, .12), PD, .04) for s in (-1, 1)]
t += balken((1.45, -.4, -.1), (1.45, -.4, 6.4), .11, PH, 7, .07) + [kugel((1.45, -.4, 6.5), .16, MES)]
t += [box((.5, .5, .08), (1.45, .02, 3.0), EIS, .02), box((.36, .36, .45), (1.45, .02, 2.7), LAMP, .04)]
out.append(join(t, "RastEcke"))
t = [prism([(0, .62), (1.9, .34), (1.45, 0), (1.9, -.34), (0, -.62)], .05, (0, 0, 0), TU, plane='XZ'), prism([(.35, .2), (.95, .2), (.95, -.2), (.35, -.2)], .07, (0, 0, 0), TW, plane='XZ')]
out.append(join(t, "RastFahne"))

# ================================================================ Mega-Baum aus der Ferne: Wolkenkranz (echte Größe)
WO = mat("WolkeFern", (.8, .8, .86)); t = []
for i in range(17):
    a = i / 17 * math.tau + R(-.1, .1); r = R(27, 33)
    t += [ico(R(6, 9.5), (math.cos(a) * r, math.sin(a) * r, 47 + R(-3, 3)), WO, 1, (1.5, 1.5, .55))]
out.append(join(t, "MegaWolken"))

# ================================================================ Berühmte Riesen: jeder trägt etwas (Einheiten vom Gesicht in sturbaum.py)
HA = mat("BartHaar", (.5, .3, .16)); BLU = mat("BlueteRiese", (1., .82, .9)); KRG = mat("KristallKrone", (.6, .95, 1.), emit=(.25, .5, .6)); GOL = mat("GoldRing", (.95, .72, .25), .7, .3)
out.append(join([glied([(0, .24, -.17), (s * .3, .27, -.24), (s * .62, .2, -.12), (s * .8, .14, .12)], [.12, .13, .08, .03], HA, 6) for s in (-1, 1)], "RsBart"))
t = [huelle([(0, .1, 1.05), (s * .55, .16, 1.36), (s * .6, .16, .78), (s * .5, .3, 1.05), (0, .24, 1.0)], TR) for s in (-1, 1)] + [knolle((0, .25, 1.03), .15, .13, .16, BLU, 7, 5)]
t += [huelle([(s * .08, .12, .98), (s * .36, .16, .55), (s * .14, .16, .5), (s * .02, .2, .9)], TR) for s in (-1, 1)]
out.append(join(t, "RsSchleife"))
t = []
for i in range(20):
    a, b = [(i + k) / 20 * math.tau for k in (0, 1)]
    t.append(glied([(math.cos(q) * 1.08, -.92 + math.sin(q) * 1.08, -.93 + .05 * math.sin(q * 3)) for q in (a, (a + b) / 2, b)], [.19] * 3, TU if i % 2 else TW, 7))
for i in range(5): t.append(box((.34, .1, .22), (.52, .2 - .012 * i, -1.1 - i * .21), TU if i % 2 else TW, .03))
out.append(join(t, "RsSchal"))
ring = lambda cx, cz, r, d, m, y=.17: glied([(cx + math.cos(i / 12 * math.tau) * r, y, cz + math.sin(i / 12 * math.tau) * r) for i in range(14)], [d] * 14, m, 5)
out.append(join([ring(-.3, .28, .29, .045, GOL)] + [kugel((-.6 - .02 * i, .13, .16 - i * .1), .035, GOL) for i in range(7)], "RsMonokel"))
t = [glied([(-.62, .05, .86), (0, .2, .96), (.62, .05, .86)], [.15, .17, .15], TW, 7), glied([(0, 0, 1.0), (.1, .05, 1.4), (.5, .12, 1.62), (.88, .2, 1.3), (.95, .24, .92)], [.52, .4, .25, .13, .05], TB, 9), kugel((.96, .25, .82), .15, TW)]
out.append(join(t, "RsMuetze"))
t = [glied([(-.68, .0, .92), (-.35, .15, .96), (0, .2, .98), (.35, .15, .96), (.68, .0, .92)], [.09] * 5, GOL, 6)]
t += [cyl(.13 - abs(k) * .015, .62 - abs(k) * .11, (k * .28, .13 - abs(k) * .05, 1.27 - abs(k) * .06), KRG, 6, rot=(0, k * .13, 0), r2=.01) for k in (-2, -1, 0, 1, 2)]
out.append(join(t, "RsKrone"))
t = balken((0, 0, -.1), (0, 0, 1.5), .09, PD, 6) + [box((2.3, .12, .95), (0, .08, 1.45), PL, .05), box((2.1, .04, .78), (0, .15, 1.45), PH, .01), box((.2, .2, .07), (1.0, .1, 1.98), MO, .03)]
out.append(join(t, "RiesenTafel"))

# ---- Trieb auf dem Stumpf (Farbe je Exemplar) und Lichtstrahl
G1 = mat("LeafTrieb", (.75, .75, .75)); G2 = mat("LeafTriebD", (.55, .55, .55)); t = [glied([(0, 0, -.05), (.03, .02, .3), (-.02, .03, .62)], [.045, .035, .02], G2, 5)]
for i in range(5):
    a = i * 2.4; h = .2 + i * .1; c, s = math.cos(a), math.sin(a); q = .34 - i * .035
    t.append(huelle([(0, 0, h), (c * q * .6 - s * .1, s * q * .6 + c * .1, h + .15), (c * q * .6 + s * .1, s * q * .6 - c * .1, h + .15), (c * q, s * q, h + .1), (c * q * .5, s * q * .5, h + .05)], G1 if i % 2 else G2))
out.append(join(t, "Trieb"))
export(os.path.join(D, "..", "models", "waldzonen.glb"), out)
print("TRIS", {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in out})
# Kontrollbild
if "--bild" in sys.argv:
    sc = bpy.context.scene
    x = 0
    for o in out:
        b = max(o.dimensions.x, 2)
        if o.name == "MegaWolken": o.hide_render = True; continue
        x += b / 2 + .8; o.location.x += x; x += b / 2
    bpy.ops.object.light_add(type='SUN', rotation=(-.7, .4, .5)); bpy.context.object.data.energy = 3
    sc.world = bpy.data.worlds.new("w"); sc.world.use_nodes = True; sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.5, .6, .7, 1); sc.world.node_tree.nodes["Background"].inputs[1].default_value = .8
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 8; sc.render.resolution_x = 1800; sc.render.resolution_y = 520
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 40
    for n, (xa, xb) in enumerate(((0, x * .36), (x * .36, x * .72), (x * .72, x))):
        m = (xa + xb) / 2; d = (xb - xa) * 1.15
        cam.location = (m, d, d * .28 + 2); cam.rotation_euler = (Vector((m, 0, 3)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = "/tmp/claude-0/r159-wald1-tmp/art%d.png" % n; bpy.ops.render.render(write_still=True)
