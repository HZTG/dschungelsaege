# Update 166 "Winterinsel": Schiff in fünf Teilen mit Bugfiguren, Pinguin, Delfin, Eisberg, Hütte und Opas Freund Fiete Frost,
# Feuerstelle, Schneetanne mit Schneehaube, Eisbaum mit Splittern, Riesentanne mit Lichtern, Wrack mit Fundstücken.
# Blender: z oben, Front +Y (= Godot -Z).  -> models/winter.glb und icons/w_*.png
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
import figur_kit as fk
import bmesh, bpy
D = os.path.dirname(os.path.abspath(__file__))
rn = random.Random(166)
reset()
W1 = mat("Wood", (0.6, 0.4, 0.22)); W2 = mat("WoodDark", (0.38, 0.23, 0.12)); W3 = mat("WoodHell", (0.76, 0.56, 0.33))
LACK = mat("WoodLack", (0.8, 0.8, 0.8))          # wird in der gewählten Farbe gestrichen
TUCH = mat("ClothSegel", (0.95, 0.91, 0.8)); TUCHF = mat("ClothFarbe", (0.8, 0.8, 0.8)); ROPE = mat("Strick", (0.78, 0.64, 0.4))
MET = mat("Metal", (0.42, 0.44, 0.5)); GOLD = mat("Gold", (0.95, 0.72, 0.25)); STEIN = mat("Stone", (0.5, 0.51, 0.55)); STEIN2 = mat("StoneHell", (0.63, 0.64, 0.68))
SCHNEE = mat("SchneePapier", (0.93, 0.96, 1.0)); SCHNEE2 = mat("SchneeBlauPapier", (0.78, 0.87, 0.97))
EIS = mat("KristallEis", (0.55, 0.83, 0.97)); EIS2 = mat("KristallTief", (0.36, 0.66, 0.9)); EIS3 = mat("KristallHell", (0.82, 0.95, 1.0))
RINDE = mat("Bark", (0.36, 0.24, 0.16)); HOLZI = mat("Stirnholz", (0.82, 0.62, 0.38))
TANNE = mat("Leaf", (0.13, 0.36, 0.27)); TANNE2 = mat("LeafHell", (0.19, 0.46, 0.33))
PS = mat("FederDunkel", (0.13, 0.16, 0.24)); PW = mat("FederWeiss", (0.95, 0.95, 0.92)); PO = mat("Schnabel", (0.98, 0.6, 0.15))
AW = mat("EyeWhite", (0.97, 0.97, 0.95)); AP = mat("Pupil", (0.05, 0.05, 0.07)); ROT = mat("Wolle", (0.82, 0.2, 0.17)); ROSA = mat("LipsWange", (0.95, 0.55, 0.5))
DEL = mat("DelfinHaut", (0.36, 0.55, 0.72)); DELB = mat("DelfinBauchHaut", (0.86, 0.92, 0.95))
LAMPE = mat("LichtGelb", (1.0, 0.8, 0.4), emit=(1.0, 0.68, 0.3))
FEUER = mat("Flamme", (1.0, 0.55, 0.15), emit=(1.0, 0.42, 0.08)); FEUERG = mat("FlammeHell", (1.0, 0.85, 0.35), emit=(1.0, 0.75, 0.25))
LR = mat("LichtRot", (1, 0.25, 0.2), emit=(1, 0.18, 0.12)); LB = mat("LichtBlau", (0.35, 0.65, 1), emit=(0.2, 0.5, 1)); LG = mat("LichtGruen", (0.4, 1, 0.45), emit=(0.25, 0.9, 0.3))
MOOS = mat("Moss", (0.25, 0.45, 0.3)); KOR = mat("Koralle", (0.95, 0.45, 0.42)); KOR2 = mat("KoralleGelb", (0.95, 0.75, 0.35)); SAND = mat("Sand", (0.8, 0.72, 0.52))
BRAUN = mat("FellAffe", (0.45, 0.28, 0.16)); BEIGE = mat("SkinAffe", (0.85, 0.65, 0.47)); GLAS = mat("Glas", (0.5, 0.8, 0.65)); PAP = mat("Papier", (0.93, 0.87, 0.7))
for m in (LAMPE, FEUER, FEUERG, LR, LB, LG):
    m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 1.3
out = []


def fertig(objs, name, origin=(0, 0, 0)):
    o = join(objs, name, origin); o.location = (0, 0, 0); out.append(o); return o


def stab(a, b, r, m, n=6, r2=None):
    a, b = Vector(a), Vector(b); d = b - a
    o = cyl(r, d.length, (0, 0, 0), m, n, r2=r2)
    o.data.transform(d.to_track_quat('Z', 'Y').to_matrix().to_4x4()); o.location = (a + b) / 2
    return o


def haut(rows, m, name="h", zu=True):
    """Reihen gleich langer Punktlisten zu Flächen verbinden"""
    me = bpy.data.meshes.new(name); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); v = [[bm.verts.new(p) for p in r] for r in rows]
    for i in range(len(v) - 1):
        for j in range(len(v[0]) - 1):
            f = [v[i][j], v[i][j + 1], v[i + 1][j + 1], v[i + 1][j]]
            f = [x for k, x in enumerate(f) if all((x.co - y.co).length > 1e-5 for y in f[:k])]
            if len(f) > 2: bm.faces.new(f)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free(); o.data.materials.append(m)
    return o


# ================================================================ Schiff: Länge 15 (y -7..8), Breite 5, Deck z = 1.5, Wasser z = 0
def halb(y):
    """halbe Breite am Deck"""
    t = (y + 7) / 15.0
    return 2.6 * (min(1.0, 0.72 + t * 1.4) if t < 0.2 else (1.0 if t < 0.55 else max(0.0, 1 - ((t - 0.55) / 0.45) ** 2.1)))


def spant(y, plus=0.0, oben=1.9):
    b = halb(y) + plus; hoch = oben + 1.1 * max(0, (y - 3) / 5) ** 2 + 0.7 * max(0, (-y - 3.5) / 3.5) ** 1.5
    kiel = -1.15 + 1.7 * max(0, (y - 4.2) / 3.8) ** 2 + 0.35 * max(0, (-y - 5) / 2)
    return [(-b, y, hoch), (-b * 0.99, y, 0.9), (-b * 0.86, y, 0.1), (-b * 0.55, y, kiel * 0.62), (0, y, kiel),
            (b * 0.55, y, kiel * 0.62), (b * 0.86, y, 0.1), (b * 0.99, y, 0.9), (b, y, hoch)]


YS = [-7, -6, -4.5, -2.5, 0, 2, 3.8, 5.2, 6.4, 7.3, 8]
kiel = [stab((0, a, spant(a)[4][2] - 0.12), (0, b, spant(b)[4][2] - 0.12), 0.17, W2, 6) for a, b in zip(YS, YS[1:])]
kiel.append(stab((0, 7.9, 0.5), (0, 8.2, 3.2), 0.16, W2, 6, 0.12))
for y in [-6.6, -5, -3.4, -1.8, -0.2, 1.4, 3, 4.6, 6]:
    p = spant(y, -0.3)
    kiel += [stab(p[i], p[i + 1], 0.1, W3, 5) for i in range(8)]
fertig(kiel, "SchiffKiel")

rumpf = []
def planke(i0, i1, m, plus=0.0):
    for s in (1, -1):
        rumpf.append(haut([[(p[0] * s, p[1], p[2]) for p in spant(y, plus)[i0:i1 + 1]] for y in YS], m))
planke(1, 4, W2); planke(0, 1, LACK, 0.02)
for y0 in (0.9, 1.5):   # Scheuerleisten
    for s in (1, -1):
        rumpf += [stab((s * (halb(a) + 0.03), a, y0 + 0.9 * max(0, (a - 3) / 5) ** 2), (s * (halb(b) + 0.03), b, y0 + 0.9 * max(0, (b - 3) / 5) ** 2), 0.07, GOLD if y0 > 1 else W3, 5) for a, b in zip(YS[:-1], YS[1:-1] + [7.95])]
hk = spant(-7)
rumpf.append(haut([[(x, -7, z) for x, y, z in hk[:5]], [(x, -7, z) for x, y, z in hk[:3:-1]]], W1))
rumpf += [box((3.0, 0.08, 0.9), (0, -7.05, 1.75), LACK, 0.03), box((0.5, 0.1, 0.5), (-0.9, -7.1, 1.75), LAMPE, 0.02), box((0.5, 0.1, 0.5), (0.9, -7.1, 1.75), LAMPE, 0.02)]
for i in range(26):      # Decksplanken quer
    y = -6.75 + i * 0.53
    b = halb(y) - 0.2
    if b > 0.25: rumpf.append(box((b * 2, 0.5, 0.1), (0, y, 1.45), W3 if i % 2 else W1))
for s in (1, -1):        # Reling
    pf = [(s * (halb(y) - 0.02), y, spant(y)[0][2]) for y in YS[:-1]]
    for p in pf: rumpf.append(box((0.12, 0.12, 0.62), (p[0], p[1], p[2] + 0.25), W2, 0.02))
    rumpf += [stab((a[0], a[1], a[2] + 0.55), (b[0], b[1], b[2] + 0.55), 0.07, W1, 5) for a, b in zip(pf, pf[1:])]
rumpf += [box((3.1, 2.2, 1.6), (0, -5.2, 2.3), W1, 0.05), box((3.5, 2.6, 0.18), (0, -5.2, 3.18), W2, 0.04), box((0.8, 0.08, 1.35), (0, -4.07, 2.2), W2, 0.02), cyl(0.05, 0.08, (0.25, -4.02, 2.2), GOLD, 6, rot=(math.pi / 2, 0, 0))]
for s in (1, -1):
    rumpf += [cyl(0.27, 0.1, (s * 1.0, -4.07, 2.45), GOLD, 10, rot=(math.pi / 2, 0, 0)), cyl(0.2, 0.14, (s * 1.0, -4.05, 2.45), LAMPE, 10, rot=(math.pi / 2, 0, 0))]
rumpf += [cyl(0.32, 0.7, (1.7, 0.6, 1.85), W1, 9), cyl(0.34, 0.07, (1.7, 0.6, 2.0), MET, 9), cyl(0.34, 0.07, (1.7, 0.6, 1.7), MET, 9), box((0.8, 0.8, 0.7), (-1.7, 0.2, 1.85), W3, 0.05), box((0.86, 0.86, 0.1), (-1.7, 0.2, 2.0), W2)]
rumpf += [cyl(0.4, 0.12, (0, 5.3, 1.56), ROPE, 10), cyl(0.3, 0.1, (0, 5.3, 1.66), ROPE, 10)]
fertig(rumpf, "SchiffRumpf")

mast = [stab((0, 0.6, 1.4), (0, 0.6, 11.2), 0.24, W1, 8, 0.13), stab((-3.0, 0.75, 9.3), (3.0, 0.75, 9.3), 0.11, W2, 6), stab((-3.3, 0.75, 3.7), (3.3, 0.75, 3.7), 0.11, W2, 6),
        cyl(0.62, 0.7, (0, 0.6, 10.1), W3, 8, r2=0.8), cyl(0.84, 0.1, (0, 0.6, 10.45), W2, 8), stab((0, 7.2, 2.7), (0, 10.2, 4.1), 0.13, W2, 6, 0.07),
        stab((0, 0.6, 9.9), (0, 10.0, 4.0), 0.035, ROPE, 4), stab((0, 0.6, 9.9), (0, -7, 3.0), 0.035, ROPE, 4)]
for s in (1, -1):
    for k in range(3): mast.append(stab((0, 0.6, 9.8), (s * 2.5, -1.0 + k * 0.9, 2.4), 0.03, ROPE, 4))
    for h in range(1, 6): mast.append(stab((s * 2.5 * (1 - h / 7), -1 + 1.6 * h / 7, 2.4 + 7.4 * h / 7), (s * 2.5 * (1 - h / 7), 0.8 - 0.2 * h / 7, 2.4 + 7.4 * h / 7), 0.022, ROPE, 4))
mast += [box((0.5, 0.35, 0.9), (0, -3.3, 1.95), W2, 0.04), box((0.16, 0.16, 1.5), (-1.5, 4.0, 2.2), W2, 0.02), box((0.16, 0.16, 1.5), (-0.7, 4.0, 2.2), W2, 0.02), box((1.1, 0.2, 0.14), (-1.1, 4.0, 2.95), W2, 0.02)]
fertig(mast, "SchiffMast")
rad = [cyl(0.62, 0.1, (0, 0, 0), W1, 12, rot=(math.pi / 2, 0, 0)), cyl(0.5, 0.12, (0, 0, 0), W2, 12, rot=(math.pi / 2, 0, 0)), cyl(0.14, 0.2, (0, 0, 0), GOLD, 8, rot=(math.pi / 2, 0, 0))]
for k in range(8):
    a = k * math.tau / 8; rad.append(stab((0, 0, 0), (math.cos(a) * 0.85, 0, math.sin(a) * 0.85), 0.04, W3, 5))
fertig(rad, "Steuerrad")
fertig([cyl(0.3, 0.42, (0, 0, -0.35), GOLD, 9, r2=0.14), cyl(0.33, 0.07, (0, 0, -0.55), GOLD, 9), ico(0.08, (0, 0, -0.64), W2)], "Glocke")

def segelflaeche(z0, z1, x0, x1, m, y0=0.95, bauch=1.1):
    rows = []
    for i in range(7):
        v = i / 6
        rows.append([(x0 + (x1 - x0) * u / 8, y0 + bauch * math.sin(math.pi * (z0 + (z1 - z0) * v - 3.8) / 5.4) * math.sin(math.pi * ((x0 + (x1 - x0) * u / 8) + 3) / 6), z0 + (z1 - z0) * v) for u in range(9)])
    o = haut(rows, m)
    md = o.modifiers.new("s", "SOLIDIFY"); md.thickness = 0.05; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="s")
    return o
seg = [segelflaeche(3.8 + 1.08 * k, 3.8 + 1.08 * (k + 1), -3, 3, TUCHF if k % 2 else TUCH) for k in range(5)]
fertig(seg + [haut([[(0, 9.8, 4.15), (0, 9.8, 4.15)], [(0, 6.6, 3.6), (0, 1.6, 8.8)]], TUCH), haut([[(0, 9.75, 4.2), (0.05, 9.75, 4.2)], [(0.05, 6.7, 3.65), (0.05, 1.7, 8.7)]], TUCH)], "SchiffSegel")
fertig([haut([[(0, -0.02, 0), (0, -0.02, 0.8)], [(0.07, -0.7, 0.05), (0.07, -0.7, 0.75)], [(-0.05, -1.5, 0.4), (-0.05, -1.5, 0.4)]], TUCHF), haut([[(0.02, -0.02, 0), (0.02, -0.02, 0.8)], [(0.09, -0.7, 0.05), (0.09, -0.7, 0.75)], [(-0.03, -1.5, 0.4), (-0.03, -1.5, 0.4)]], TUCHF)], "Wimpel")
hel = []
for y in (-5, -1.5, 2, 5):
    hel += [stab((-2.9, y, 0.25), (2.9, y, 0.25), 0.26, RINDE, 8)]
    for s in (1, -1): hel += [box((0.3, 0.3, 2.0), (s * 2.6, y, 1.15), W2, 0.03, rot=(0, -s * 0.18, 0)), cyl(0.25, 0.02, (s * 2.91, y, 0.25), HOLZI, 8, rot=(0, math.pi / 2, 0))]
for s in (1, -1): hel.append(box((0.4, 13.5, 0.2), (s * 1.2, 0, 0.6), W1, 0.03))
fertig(hel, "Helling")
trep = [box((1.1, 0.42, 0.1), (0, 0.42 * k, 0.32 + 0.32 * k), W3 if k % 2 else W1, 0.02) for k in range(9)]
for s in (1, -1): trep += [stab((s * 0.5, -0.1, 0.1), (s * 0.5, 3.5, 2.85), 0.07, W2, 5), stab((s * 0.55, 0, 1.2), (s * 0.55, 3.4, 3.8), 0.05, W1, 5), box((0.1, 0.1, 1.0), (s * 0.55, 0, 0.8), W2), box((0.1, 0.1, 1.0), (s * 0.55, 3.4, 3.3), W2)]
fertig(trep, "Laufsteg")

# ---- Bugfiguren: Ursprung = Bug (0,0,0), schauen nach +Y
def aug(x, y, z, r):
    return [ico(r, (x, y, z), AW, 1), ico(r * 0.55, (x, y + r * 0.72, z), AP, 1)]
fertig([ico(0.5, (0, 0.05, 0), BRAUN, 1, (1, 0.8, 1.25)), ico(0.46, (0, 0.35, 0.8), BRAUN, 1), ico(0.3, (0, 0.63, 0.7), BEIGE, 1, (1.15, 0.7, 0.85)), ico(0.16, (-0.47, 0.3, 0.85), BEIGE, 1), ico(0.16, (0.47, 0.3, 0.85), BEIGE, 1)]
       + aug(-0.16, 0.7, 0.95, 0.11) + aug(0.16, 0.7, 0.95, 0.11) + [stab((-0.4, 0.1, 0.3), (-0.55, 0.9, 0.35), 0.11, BRAUN, 6), stab((0.4, 0.1, 0.3), (0.6, 0.8, 0.9), 0.11, BRAUN, 6), cyl(0.36, 0.2, (0, 0.28, 1.27), GOLD, 7, r2=0.44)], "Bug0")
def pinguin(gross=1.0):
    k = [ico(0.36, (0, 0, 0.42), PS, 2, (1, 0.9, 1.15)), ico(0.31, (0, 0.09, 0.38), PW, 2, (0.95, 0.9, 1.1)), cyl(0.12, 0.25, (0, -0.32, 0.12), PS, 5, rot=(0.9, 0, 0), r2=0.02)]
    for s in (1, -1): k += [box((0.19, 0.3, 0.07), (s * 0.14, 0.12, 0.035), PO, 0.02, taper=(0.75, 0.8))]
    return k
def pingkopf(z=0.0):
    k = [ico(0.27, (0, 0, z + 0.16), PS, 2, (1.05, 1, 0.95)), ico(0.19, (-0.09, 0.09, z + 0.15), PW, 2, (0.8, 1, 0.95)), ico(0.19, (0.09, 0.09, z + 0.15), PW, 2, (0.8, 1, 0.95)), cyl(0.085, 0.2, (0, 0.33, z + 0.12), PO, 6, rot=(-math.pi / 2, 0, 0), r2=0.015)]
    for s in (1, -1): k += [ico(0.05, (s * 0.115, 0.265, z + 0.2), AP, 1), ico(0.018, (s * 0.1, 0.31, z + 0.225), AW, 1), ico(0.045, (s * 0.2, 0.2, z + 0.09), ROSA, 1, (1, 0.6, 0.7))]
    return k
bugp = pinguin() + pingkopf(0.78) + [stab((-0.33, 0, 0.6), (-0.75, 0.15, 0.85), 0.07, PS, 5), stab((0.33, 0, 0.6), (0.75, 0.15, 0.85), 0.07, PS, 5)]
for o in bugp: o.matrix_world = Matrix.Scale(1.5, 4) @ o.matrix_world
fertig(bugp, "Bug1")
fertig([stab((0, -0.2, -0.3), (0, 1.0, 1.2), 0.1, W3, 6), prism([(-0.15, -0.25), (0.75, -0.55), (0.95, 0), (0.75, 0.55), (-0.15, 0.25)], 0.16, (0, 0, 0), GOLD, 0.02, 'YZ', {1, 2, 3})], "Bug2")
bpy.data.objects["Bug2"].data.transform(Matrix.Translation((0, 0, 0)))
ente = mat("LackGelb", (1.0, 0.8, 0.18))
fertig([ico(0.55, (0, 0.1, 0.1), ente, 2, (1, 1.15, 0.8)), ico(0.42, (0, 0.5, 0.75), ente, 2), box((0.36, 0.34, 0.1), (0, 0.95, 0.68), PO, 0.03), ico(0.2, (0, -0.55, 0.35), ente, 1)] + aug(-0.18, 0.82, 0.88, 0.1) + aug(0.18, 0.82, 0.88, 0.1), "Bug3")

# ================================================================ Tiere
fertig(pinguin(), "PingKoerper")
fertig(pingkopf(), "PingKopf")
for s, n in ((-1, "L"), (1, "R")):
    f = prism([(-0.1, 0.05), (0.1, 0.05), (0.11, -0.25), (0.02, -0.46), (-0.09, -0.3)], 0.06, (0, 0, 0), PS, 0.02)
    fertig([f], "PingFluegel" + n)
fertig([cyl(0.27, 0.12, (0, -0.01, 0.31), ROT, 9), cyl(0.25, 0.22, (0, -0.01, 0.44), ROT, 9, r2=0.1), ico(0.08, (0, -0.01, 0.6), PW, 1), cyl(0.3, 0.09, (0, 0, -0.03), ROT, 9), box((0.1, 0.05, 0.3), (0.12, 0.28, -0.15), ROT, 0.01)], "PingMuetze")
def ell(y): return max(0.0, 1 - (y / 1.35) ** 2) ** 0.5
dl = [fk._loft([fk._ring(Vector((0, y, 0.12 * math.sin(y))), Vector((1, 0, 0)), Vector((0, 0, 1)), r, r * 1.1, r, 9) for y, r in ((-1.3, 0.04), (-0.9, 0.15), (-0.3, 0.33), (0.3, 0.36), (0.8, 0.27), (1.05, 0.13), (1.4, 0.05))], DEL),
      ico(0.3, (0, 0.25, -0.1), DELB, 2, (0.95, 2.3, 0.85)), prism([(-0.35, 0.25), (0.15, 0.28), (-0.4, 0.75)], 0.07, (0, 0, 0), DEL, 0.01), prism([(0, 0), (-0.55, -0.5), (-0.28, -0.05), (-0.55, 0.5)], 0.06, (0, -1.15, -0.1), DEL, 0.01, 'XY')]
dl[-1].data.transform(Matrix.Rotation(math.pi / 2, 4, 'Z')) if False else None
for s in (1, -1): dl += [prism([(0.45, 0), (0.05, 0), (-0.15, -0.45), (0.1, -0.4)], 0.05, (s * 0.32, 0.1, -0.12), DEL, 0.01), ico(0.045, (s * 0.24, 0.8, 0.13), AP, 1)]
fertig(dl, "Delfin")
def zacke(x, y, r, h, m, n=5, dr=0.0):
    ring = lambda z, q: [(x + math.cos(i * math.tau / n + dr) * q, y + math.sin(i * math.tau / n + dr) * q, z) for i in range(n)]
    return [fk.huelle(ring(-0.5, r) + ring(h * 0.62, r * 0.62), m), fk.huelle(ring(h * 0.6, r * 0.68) + ring(h, r * 0.4), SCHNEE)]
eb = zacke(0, 0, 3.6, 3.9, EIS3) + zacke(2.9, 0.9, 1.9, 2.3, EIS, 5, 0.6) + zacke(-2.7, 1.3, 2.1, 3.0, EIS, 5, 1.1) + zacke(-1.2, -2.6, 1.8, 1.5, EIS3, 5, 0.3)
fertig(eb, "Eisberg")

# ================================================================ Insel-Sachen
def schneedach(b, t, z, h=0.28):
    return box((b, t, h), (0, 0, z), SCHNEE, 0.1, 2)
hu = []
for k in range(7):       # Blockhütte 5 x 4
    for y in (-2, 2): hu.append(stab((-2.75, y, 0.3 + k * 0.4), (2.75, y, 0.3 + k * 0.4), 0.21, RINDE if k % 3 else W2, 7))
    for x in (-2.5, 2.5): hu.append(stab((x, -2.25, 0.3 + k * 0.4), (x, 2.25, 0.3 + k * 0.4), 0.2, RINDE, 7))
hu += [box((1.1, 0.2, 2.0), (-0.9, 2.2, 1.05), W3, 0.03), cyl(0.06, 0.1, (-0.5, 2.34, 1.0), GOLD, 6, rot=(math.pi / 2, 0, 0)), box((1.1, 0.16, 0.9), (1.2, 2.2, 1.6), LAMPE), box((1.3, 0.2, 0.1), (1.2, 2.24, 1.6), W2), box((0.1, 0.2, 1.0), (1.2, 2.24, 1.6), W2)]
hu.append(prism([(-2.0, 2.95), (2.0, 2.95), (0, 4.6)], 4.9, (0, 0, 0), W1))
for s in (1, -1):
    d1 = box((6.2, 3.1, 0.18), (0, s * 1.35, 3.75), W2, 0.03, rot=(-s * 0.69, 0, 0)); d2 = box((6.3, 3.05, 0.34), (0, s * 1.38, 3.98), SCHNEE, 0.13, 2, rot=(-s * 0.69, 0, 0)); hu += [d1, d2]
    for k in range(9): hu.append(cyl(0.07, rn.uniform(0.25, 0.6), (-2.7 + k * 0.67, s * 2.6, 2.6), EIS3, 5, rot=(math.pi, 0, 0), r2=0.01))
hu += [box((0.8, 0.8, 2.2), (1.7, -0.7, 4.6), STEIN, 0.06), box((1.0, 1.0, 0.2), (1.7, -0.7, 5.7), SCHNEE, 0.06)]
fertig(hu, "Huette")
f = fk.Figur(1.0, schulter=0.35, brust=0.38, taille=0.36, huefte=0.31, bauch=0.12, arm=1.15)
blau = fk.pm("ShirtNorden", (0.2, 0.36, 0.55)); weiss = fk.pm("FellWeiss", (0.93, 0.92, 0.88)); hose = fk.pm("Hose", (0.3, 0.26, 0.24))
fk.rumpf(f, blau, hose, guertel=fk.pm("Leather"), schnalle=fk.pm("Gold")); fk.beine(f, hose); fk.arme(f, blau, fk.pm("SkinHell"), handschuh=ROT)
for z0, z1 in ((0.52, 0.66), (1.12, 1.24)): f.add("Torso", *[x for x in [fk.schale(f, weiss, z0, z1, 0.05)] if x is not None])
fk.kopf(f, fk.pm("SkinHell"), haar=fk.pm("HairWeiss"), haarstil="kurz", bart=fk.pm("HairWeiss"), bartstil="voll", brauen=fk.pm("HairWeiss"), blick="freundlich", mund="laecheln")
f.add("Head", *fk.muetze(ROT, weiss, bommel=weiss))
fi = f.fertig({"Head": "FieteKopf", "ArmR": "FieteArm"}, None)
print("FIETE", {k: tuple(round(c, 2) for c in o.location) for k, o in fi.items()})
for k, o in fi.items():
    if k == "Torso": o.name = "FieteRumpf"
    out.append(o)

ring = []
for k in range(9):
    a = k * math.tau / 9; ring.append(ico(0.27, (math.cos(a) * 0.85, math.sin(a) * 0.85, 0.12), STEIN if k % 2 else STEIN2, 1, (1, 1, 0.8)))
fertig(ring + [cyl(0.75, 0.06, (0, 0, 0.04), mat("Asche", (0.2, 0.19, 0.2)), 10)], "FeuerRing")
fertig([stab((math.cos(a) * 0.62, math.sin(a) * 0.62, 0.1), (math.cos(a + 0.3) * 0.08, math.sin(a + 0.3) * 0.08, 0.95), 0.11, RINDE, 6) for a in [k * math.tau / 5 for k in range(5)]], "FeuerHolz")
fertig([cyl(0.42, 0.9, (0, 0, 0.65), FEUER, 6, r2=0.02), cyl(0.2, 0.55, (0.28, 0.1, 0.45), FEUER, 5, r2=0.01), cyl(0.2, 0.6, (-0.25, 0.16, 0.5), FEUER, 5, r2=0.01), cyl(0.18, 0.5, (0.02, -0.28, 0.45), FEUERG, 5, r2=0.01), cyl(0.25, 0.6, (0, 0.12, 0.5), FEUERG, 5, r2=0.01)], "Feuer")
fertig([stab((-0.9, 0, 0.28), (0.9, 0, 0.28), 0.28, RINDE, 8), cyl(0.27, 0.03, (0.9, 0, 0.28), HOLZI, 8, rot=(0, math.pi / 2, 0)), cyl(0.27, 0.03, (-0.9, 0, 0.28), HOLZI, 8, rot=(0, math.pi / 2, 0))], "Sitzstamm")
fertig([stab((0, -0.7 + 0, 0.14 + 0), (0, 0.7, 0.14), 0.15, RINDE, 7), cyl(0.14, 0.02, (0, 0.71, 0.14), HOLZI, 7, rot=(math.pi / 2, 0, 0))], "Scheit")

def tanne(h, b, lagen, m1, m2, schief=0.0):
    o = []
    for i in range(lagen):
        t = i / lagen; z = h * (0.16 + 0.84 * t); r = b * (1 - t * 0.82); hh = h * 0.84 / lagen * 1.55
        n = 9; oben = (0, 0, z + hh); rows = []
        me = bpy.data.meshes.new("t"); ob = bpy.data.objects.new("t", me); bpy.context.scene.collection.objects.link(ob); bm = bmesh.new()
        sp = bm.verts.new(oben); mi = bm.verts.new((0, 0, z + hh * 0.22)); v = []
        for k in range(n * 2):
            a = k * math.tau / (n * 2) + i * 0.5; rr = r * (1.0 if k % 2 == 0 else 0.7) * rn.uniform(0.93, 1.06)
            v.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, z - (0.12 * r if k % 2 == 0 else -0.05 * r))))
        for k in range(n * 2):
            bm.faces.new((v[k], v[(k + 1) % (n * 2)], sp)); bm.faces.new((v[(k + 1) % (n * 2)], v[k], mi))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); me.materials.append(m1 if i % 2 else m2); o.append(ob)
    return o
def haube(h, b, lagen, m, anteil=0.62):
    """Schnee auf den Lagen, etwas größer und kürzer als die Tanne darunter"""
    o = []
    for i in range(lagen):
        t = i / lagen; z = h * (0.16 + 0.84 * t); r = b * (1 - t * 0.82); hh = h * 0.84 / lagen * 1.55
        n = 9; z0 = z + hh * (1 - anteil); o.append(cyl(r * anteil * 1.04, hh * anteil + 0.12, (0, 0, z0 + hh * anteil / 2 + 0.05), m, 9, r2=0.02, rot=(0, 0, i * 0.7)))
    return o
fertig([stab((0, 0, -0.2), (0, 0, 2.4), 0.34, RINDE, 8, 0.22)] + tanne(6.4, 2.0, 5, TANNE, TANNE2), "Tanne")
fertig(haube(6.4, 2.0, 5, SCHNEE), "TanneSchnee")
fertig([cyl(0.36, 0.5, (0, 0, 0.15), RINDE, 8, r2=0.33), cyl(0.31, 0.04, (0, 0, 0.42), HOLZI, 8)], "Stumpf")
def kristall(a, b, r, m, n=5):
    a, b = Vector(a), Vector(b); return [stab(a, a.lerp(b, 0.75), r * 0.75, m, n, r), stab(a.lerp(b, 0.75), b, r, m, n, 0.01)]
ei = kristall((0, 0, -0.2), (0.1, 0, 4.9), 0.42, EIS)
for k in range(9):
    a = k * 2.4; z = 1.5 + k * 0.33; l = 1.7 - k * 0.12
    ei += kristall((0, 0, z), (math.cos(a) * l, math.sin(a) * l, z + 0.9), 0.17, EIS2 if k % 2 else EIS3)
fertig(ei, "Eisbaum")
fertig(kristall((0, 0, -0.35), (0, 0.05, 0.45), 0.16, EIS3), "EisSplitter")
fertig(kristall((0, 0, -0.1), (0.1, 0, 0.6), 0.36, EIS) + kristall((0.2, 0.1, -0.1), (0.5, 0.2, 0.4), 0.2, EIS2), "EisStumpf")
RH, RB, RL = 21.0, 6.0, 8
fertig([stab((0, 0, -0.5), (0, 0, 8), 1.05, RINDE, 10, 0.7)] + [stab((math.cos(k * 1.05) * 0.8, math.sin(k * 1.05) * 0.8, 1.2), (math.cos(k * 1.05) * 2.0, math.sin(k * 1.05) * 2.0, -0.2), 0.42, RINDE, 6, 0.15) for k in range(6)] + tanne(RH, RB, RL, TANNE, TANNE2), "Riesentanne")
fertig(haube(RH, RB, RL, SCHNEE, 0.4), "RiesenSchnee")
li = []; FARB = [LAMPE, LR, LB, LG]
for k in range(88):      # Lichterkette in Spiralen an den Astspitzen
    t = k / 88.0; lage = t * (RL - 0.4); i = int(lage); ti = lage / RL; z = RH * (0.16 + 0.84 * ti); r = RB * (1 - ti * 0.82) * 0.93
    a = k * 0.62; li.append(ico(0.2, (math.cos(a) * r * 0.98, math.sin(a) * r * 0.98, z + 0.15), FARB[k % 4], 1))
fertig(li, "RiesenLichter")
st = [prism([(math.cos(math.pi / 2 + k * math.pi / 5) * (1.1 if k % 2 == 0 else 0.48), math.sin(math.pi / 2 + k * math.pi / 5) * (1.1 if k % 2 == 0 else 0.48)) for k in range(10)], 0.35, (0, 0, 0), LAMPE, 0.04, 'XZ')]
fertig(st, "RiesenStern")
for n, g, s in (("Wehe1", 1.0, 1), ("Wehe2", 1.0, 2)):
    rr = random.Random(s); fertig([ico(1.0, (0, 0, 0), SCHNEE, 2, (2.6, 1.7, 0.75)), ico(1.0, (1.5, 0.6, -0.1), SCHNEE if s == 1 else SCHNEE2, 2, (1.5, 1.2, 0.55)), ico(1.0, (-1.4, -0.7, -0.1), SCHNEE, 2, (1.4, 1.3, 0.45))], n)
fertig([ico(1.0, (0, 0, 0.35), STEIN, 1, (1.3, 1.0, 0.9)), ico(0.6, (1.0, 0.4, 0.15), STEIN2, 1), ico(1.0, (0, 0, 0.72), SCHNEE, 1, (1.1, 0.85, 0.55))], "SchneeStein")
sm = [ico(0.75, (0, 0, 0.6), SCHNEE, 2), ico(0.52, (0, 0, 1.5), SCHNEE, 2), ico(0.38, (0, 0, 2.15), SCHNEE, 2), cyl(0.07, 0.45, (0, 0.55, 2.13), PO, 6, rot=(-math.pi / 2, 0, 0), r2=0.01), cyl(0.5, 0.06, (0, 0, 2.42), ROT, 10), cyl(0.33, 0.3, (0, 0, 2.58), ROT, 10, r2=0.28), stab((-0.4, 0, 1.6), (-1.1, 0.3, 2.1), 0.05, RINDE, 5), stab((0.4, 0, 1.6), (1.05, 0.4, 1.4), 0.05, RINDE, 5), cyl(0.42, 0.14, (0, 0, 1.86), ROT, 9)]
for s in (1, -1): sm.append(ico(0.055, (s * 0.14, 0.34, 2.25), AP, 1))
for z in (1.35, 1.55, 1.75): sm.append(ico(0.05, (0, 0.5, z), AP, 1))
fertig(sm, "Schneemann")
zs = [stab((-1.35, 0, -0.2), (-1.35, 0, 2.6), 0.13, RINDE, 7), stab((1.35, 0, -0.2), (1.35, 0, 2.6), 0.13, RINDE, 7), box((3.0, 0.14, 1.7), (0, 0.05, 1.65), W3, 0.04), box((3.2, 0.2, 0.14), (0, 0.05, 2.55), W2, 0.03), box((3.3, 0.36, 0.2), (0, 0.05, 2.7), SCHNEE, 0.08, 2)]
fertig(zs, "Zielschild")
fertig([box((0.12, 0.12, 1.4), (x, y, 0.7), W2) for x in (-1.9, 1.9) for y in (-0.35, 0.35)] + [box((4.0, 0.9, 0.12), (0, 0, z), W3, 0.03) for z in (0.55, 1.35)] + [box((4.2, 1.0, 0.16), (0, 0, 2.4), W2, 0.03), box((4.3, 1.1, 0.2), (0, 0, 2.55), SCHNEE, 0.08, 2)] + [box((0.1, 0.1, 1.1), (x, -0.35, 1.9), W2) for x in (-1.9, 1.9)], "Fundregal")

# ================================================================ Wrack (liegt schräg auf dem Grund, z = 0 Sandboden)
wr = []
for y in [-6.5, -5, -3.4, -1.8, -0.2, 1.4, 3.0, 4.6, 6]:
    p = spant(y, 0.0, 2.2); wr += [stab(p[i], p[i + 1], 0.13, W2, 5) for i in range(8) if not (i in (0, 1) and y > 1)]
def wp(i0, i1, y0, y1, m):
    ys = [y for y in YS if y0 <= y <= y1]; wr.append(haut([[p for p in spant(y, 0.05)[i0:i1 + 1]] for y in ys], m))
wp(3, 6, -7, 8, W2); wp(1, 3, -7, 0, W1); wp(6, 7, -7, 2, W1); wp(7, 8, -7, -2.5, MOOS); wp(2, 3, 2, 8, MOOS); wp(6, 7, 3.8, 8, W1)
for i in range(9): wr.append(box((halb(-6.4 + i * 0.6) * 1.9, 0.5, 0.1), (0, -6.4 + i * 0.6, 1.3), W1 if i % 2 else W2))
wr += [stab((0, 0.6, -0.6), (0, 0.6, 3.6), 0.26, W1, 7), stab((0.2, 0.7, 3.5), (3.6, 4.5, 0.6), 0.2, W1, 7, 0.12), box((3.0, 1.9, 1.5), (0, -5.4, 2.1), W1, 0.05)]
for o in wr: o.matrix_world = Matrix.Translation((0, 0, 1.1)) @ Matrix.Rotation(0.3, 4, 'Y') @ Matrix.Rotation(-0.08, 4, 'X') @ o.matrix_world
fertig(wr, "Wrack")
ko = []
for k in range(7):
    a = k * 0.9; ko.append(stab((0, 0, 0), (math.cos(a) * 0.6, math.sin(a) * 0.6, 0.9 + 0.12 * (k % 3)), 0.12, KOR, 5, 0.05))
fertig(ko, "Koralle1")
fertig([cyl(0.1, 0.5, (0, 0, 0.25), KOR2, 6), ico(0.55, (0, 0, 0.7), KOR2, 1, (1, 1, 0.45)), ico(0.32, (0.5, 0.3, 0.35), KOR2, 1, (1, 1, 0.5))], "Koralle2")
fertig([haut([[(-0.14, 0, 0), (0.14, 0, 0)]] + [[(-0.17 + 0.18 * math.sin(k * 1.3 + j), 0.12 * math.cos(k + j), 0.6 * k), (0.13 + 0.18 * math.sin(k * 1.3 + j), 0.12 * math.cos(k + j), 0.6 * k)] for k in range(1, 6)] + [[(0, 0, 3.5), (0.02, 0, 3.5)]], MOOS) for j in range(2)], "Seetang")
fertig([fk._loft([fk._ring(Vector((0, y, 0)), Vector((1, 0, 0)), Vector((0, 0, 1)), r * 0.45, r, r, 6) for y, r in ((-0.22, 0.03), (-0.05, 0.13), (0.1, 0.12), (0.24, 0.03))], KOR2), prism([(-0.4, 0.14), (-0.2, 0), (-0.4, -0.14)], 0.03, (0, 0, 0), KOR, 0)], "Fisch")
fertig([stab((x, -1.9, 0.0), (x, 1.9, 0.0), 0.27, RINDE, 8) for x in (-1.6, -1.07, -0.53, 0, 0.53, 1.07, 1.6)] + [box((3.9, 0.2, 0.12), (0, y, 0.28), W3) for y in (-1.3, 1.3)] + [stab((-1.5, -1.5, 0.2), (-1.5, -1.5, 2.6), 0.09, W2, 6), box((0.9, 0.06, 0.55), (-1.05, -1.5, 2.3), ROT, 0.01), box((0.95, 0.03, 0.1), (-1.05, -1.46, 2.3), PW)], "TauchFloss")
def truhe(m):
    return [box((0.9, 0.6, 0.45), (0, 0, 0.23), W1, 0.03), box((0.94, 0.64, 0.1), (0, 0, 0.42), m), prism([(-0.32, 0), (0.32, 0), (0.24, 0.2), (-0.24, 0.2)], 0.92, (0, 0, 0.46), W2, 0.02), box((0.16, 0.08, 0.2), (0, 0.32, 0.42), GOLD, 0.02), box((0.1, 0.66, 0.5), (0.33, 0, 0.25), m), box((0.1, 0.66, 0.5), (-0.33, 0, 0.25), m)]
FUND = [truhe(GOLD),
    [cyl(0.4, 0.09, (0, 0, 0.42), W1, 10, rot=(math.pi / 2, 0, 0)), cyl(0.27, 0.1, (0, 0, 0.42), W3, 10, rot=(math.pi / 2, 0, 0))] + [stab((0, 0, 0.42), (math.cos(k * math.pi / 3) * 0.55, 0, 0.42 + math.sin(k * math.pi / 3) * 0.55), 0.035, GOLD, 5) for k in range(6)],
    [cyl(0.15, 0.42, (0, 0, 0.21), GLAS, 8), cyl(0.14, 0.14, (0, 0, 0.48), GLAS, 8, r2=0.05), cyl(0.05, 0.16, (0, 0, 0.6), GLAS, 6), cyl(0.045, 0.08, (0, 0, 0.7), W3, 6), cyl(0.17, 0.2, (0, 0, 0.2), PAP, 8)],
    [prism([(-0.1, 0.28), (0.35, 0.05), (0.42, 0.34), (0.35, 0.62), (-0.1, 0.42)], 0.12, (0, 0, 0), MET, 0.01, 'YZ', {1, 2, 3}), stab((0, -0.03, 0), (0, -0.03, 0.75), 0.045, W2, 6)],
    [fk.huelle([(math.cos(k * 1.05) * r, math.sin(k * 1.05) * r, z) for r, z in ((0.32, 0.4), (0.2, 0.55)) for k in range(6)] + [(0, 0, 0)], mat("JuwelBlau", (0.25, 0.5, 1.0), emit=(0.05, 0.15, 0.5)))],
    [cyl(0.3, 0.14, (0, 0, 0.12), GOLD, 12), cyl(0.25, 0.02, (0, 0, 0.2), PAP, 12), prism([(-0.2, 0), (0, 0.05), (0.2, 0), (0, -0.05)], 0.03, (0, 0, 0.22), ROT, 0, 'XY')],
    [cyl(0.16, 0.3, (0, 0, 0.15), PW, 9, r2=0.2), cyl(0.21, 0.04, (0, 0, 0.3), LB, 9), box((0.05, 0.16, 0.16), (0, 0.24, 0.16), PW, 0.02)],
    [cyl(0.25, 0.09, (0, 0, 0.3), GOLD, 12, rot=(math.pi / 2, 0, 0)), cyl(0.2, 0.1, (0, 0.005, 0.3), PAP, 12, rot=(math.pi / 2, 0, 0)), box((0.03, 0.12, 0.14), (0, 0.01, 0.35), AP), box((0.1, 0.12, 0.03), (0.05, 0.01, 0.3), AP), cyl(0.07, 0.06, (0, 0, 0.58), GOLD, 8, rot=(math.pi / 2, 0, 0))]]
for i, t in enumerate(FUND): fertig(t, "Fund%d" % i)
fertig([ico(0.42, (0, 0, 1.15), ROT, 2, (1, 1, 1.15)), cyl(0.07, 0.09, (0, 0, 0.62), ROT, 6, r2=0.02), stab((0, 0, 0.6), (0, 0, 0), 0.015, ROPE, 4)], "Ballon")
export(os.path.join(D, "..", "models", "winter.glb"), out)
for ic, namen in (("w_schiff", ["SchiffRumpf", "SchiffMast", "SchiffSegel"]), ("w_pinguin", ["PingKoerper"]), ("w_tanne", ["Riesentanne", "RiesenLichter"]), ("w_truhe", ["Fund0"]), ("w_feuer", ["FeuerRing", "FeuerHolz", "Feuer"])):
    obs = [bpy.data.objects[n] for n in namen]
    if ic == "w_pinguin":
        kk = bpy.data.objects["PingKopf"]; kk.location = (0, 0, 0.78); mu = bpy.data.objects["PingMuetze"]; mu.location = (0, 0, 0.78); obs += [kk, mu]
        bpy.context.view_layer.update()
    render_icon(os.path.join(D, "..", "icons", ic + ".png"), obs, 128, cam_dir=(1.2, 1.6, 0.7))
print("OK", len(out), sum(len(o.data.polygons) for o in out))
