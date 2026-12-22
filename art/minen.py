# Update 44 "Minen & Zwergen-Hoehlen": Mineneingang, Foerderturm, Lore, Schienen, Hoehlen-Kuppel, Erzadern,
# Zwergen-Schmiede (Amboss, kalte Esse, Statue, Saeulen, Gruft), Fledermaus, Skelett-Zwerg, Erz-Items + Icons.
# Blender: z oben, Gesicht +Y (= Godot -Z).  -> models/minen.glb
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
import bmesh, bpy
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
random.seed(44)

reset()
WOOD = mat("Wood", (0.5, 0.33, 0.18)); WOODD = mat("WoodDark", (0.3, 0.19, 0.1)); METAL = mat("Metal", (0.42, 0.42, 0.46), 0.8, 0.45)
RUST = mat("Rost", (0.5, 0.3, 0.2), 0.5, 0.7); DARK = mat("Dunkel", (0.02, 0.02, 0.03)); FELS = mat("Fels", (0.42, 0.4, 0.4))
FELSD = mat("FelsDunkel", (0.26, 0.24, 0.25)); ERDE = mat("Erde", (0.3, 0.24, 0.2)); GRAS = mat("Gras", (0.36, 0.55, 0.25))
COPPER = mat("Kupfer", (0.9, 0.5, 0.25), 0.7, 0.35); IRON = mat("Eisen", (0.6, 0.55, 0.55), 0.6, 0.4); IRONR = mat("EisenRot", (0.62, 0.3, 0.22))
GLUT = mat("Glut", (1.0, 0.36, 0.05), emit=(1.0, 0.35, 0.05)); KRIST = mat("Kristall", (0.45, 0.9, 1.0), 0.1, 0.1, emit=(0.2, 0.7, 0.9))
AMBER = mat("Bernstein", (1.0, 0.65, 0.15), 0.0, 0.15, emit=(0.4, 0.2, 0.0)); GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.9, 0.3)
LAMP = mat("Lamp", (1.0, 0.8, 0.4), emit=(1.0, 0.7, 0.3)); BONE = mat("Bone", (0.88, 0.84, 0.72)); BONED = mat("BoneDark", (0.15, 0.12, 0.12))
RUNE = mat("Rune", (0.1, 0.72, 0.85), emit=(0.2, 0.8, 1.0)); STATUE = mat("Statue", (0.55, 0.54, 0.5)); BEARD = mat("StatueBart", (0.5, 0.48, 0.44))
BAT = mat("Fledermaus", (0.18, 0.14, 0.16)); BATW = mat("Flughaut", (0.3, 0.22, 0.25)); EYER = mat("Augen", (1.0, 0.3, 0.2), emit=(1.0, 0.2, 0.1))
KOHLE = mat("Kohle", (0.12, 0.11, 0.11))
for nm, k in (("Glut", 0.22), ("Kristall", 0.08), ("Bernstein", 0.3), ("Lamp", 0.4), ("Rune", 0.2), ("Augen", 0.8)):  # Runde 149: vorher alles weiß überstrahlt
    MATS[nm].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = k
BARK = mat("Rinde", (0.42, 0.28, 0.17)); BARKH = mat("Stirnholz", (0.8, 0.6, 0.38)); SEIL = mat("Seil", (0.78, 0.66, 0.42)); GELB = mat("Schildgelb", (0.95, 0.74, 0.2))
FELSH = mat("FelsHell", (0.55, 0.52, 0.5)); MOOS = mat("Moos", (0.38, 0.55, 0.26)); KRISTL = mat("KristallLila", (0.72, 0.5, 1.0), emit=(0.4, 0.2, 0.7))
MATS["KristallLila"].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.3
rn = random.Random(149)
out = {}


def keep(o):
    out[o.name] = o
    return o


def ring_mesh(name, rings, verts, mat_of, jitter=0.0, cap=True, flip=False):
    me = bpy.data.meshes.new(name); o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); rows = []
    for k, (z, r) in enumerate(rings):
        row = []
        for i in range(verts):
            a = math.tau * i / verts + (0.5 * math.tau / verts if k % 2 else 0)
            inner = 0 < k < len(rings) - 1
            rr = r * (1.0 + (random.uniform(-jitter, jitter) if inner else 0))
            row.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, z + (random.uniform(-1, 1) * jitter * 6 if inner else 0))))
        rows.append(row)
    for k in range(len(rows) - 1):
        for i in range(verts):
            j = (i + 1) % verts
            f = bm.faces.new((rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]))
            f.material_index = mat_of((rings[k][0] + rings[k + 1][0]) / 2)
    if cap:
        top = bm.faces.new(rows[-1]); top.material_index = mat_of(rings[-1][0])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if flip:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    bpy.context.view_layer.objects.active = o
    return o


def lump(r, loc, m, sub=1, sq=(1, 1, 0.75)):
    o = ico(r, loc, m, sub, sq)
    bm = bmesh.new(); bm.from_mesh(o.data)
    for v in bm.verts:
        v.co *= random.uniform(0.85, 1.15)
    bm.to_mesh(o.data); bm.free()
    return o


def rund(a, b, r1, m, n=8, r2=None):
    """Rundholz von a nach b, Schnittflächen hell"""
    a, b = Vector(a), Vector(b); d = b - a
    o = cyl(r1, d.length, (0, 0, 0), m, n, r2=r2)
    if m is BARK:
        o.data.materials.append(BARKH)
        for p in o.data.polygons:
            if len(p.vertices) == n: p.material_index = 1
    o.data.transform(d.to_track_quat('Z', 'Y').to_matrix().to_4x4())
    o.location = (a + b) / 2
    return o


def fels(r, loc, m, sq=(1, 1, 0.8)):
    o = ico(r, (0, 0, 0), m, 1, sq)
    for v in o.data.vertices: v.co *= rn.uniform(0.85, 1.15)
    o.location = loc
    return o


def ampel(x, y, z):
    """Grubenlampe am Haken: Blechdach, Glas mit Licht, Bügel"""
    return [cyl(0.13, 0.26, (x, y, z), LAMP, 7), cyl(0.2, 0.12, (x, y, z + 0.19), METAL, 7, r2=0.06), cyl(0.17, 0.06, (x, y, z - 0.15), METAL, 7),
            box((0.03, 0.03, 0.3), (x, y, z + 0.36), METAL)] + [box((0.03, 0.03, 0.3), (x + a, y + b, z), METAL) for a, b in ((0.14, 0), (-0.14, 0), (0, 0.14), (0, -0.14))]


# Mineneingang: Felshuegel, Holzportal, dunkler Schacht, Schienen raus, Laternen
h = ring_mesh("Huegel", [(-0.5, 10.5), (2.0, 9.2), (4.5, 6.8), (6.5, 3.8), (7.4, 1.5)], 11, lambda z: 1 if z > 5.6 else 0, jitter=0.08)
h.data.materials.append(FELS); h.data.materials.append(GRAS)
for p in h.data.polygons: p.use_smooth = False
e = [h, box((3.4, 3.0, 3.6), (0, 8.4, 1.8), DARK), rund((-2.05, 10.0, -0.2), (-1.9, 9.85, 4.2), 0.3, BARK, 9), rund((2.05, 10.0, -0.2), (1.9, 9.85, 4.2), 0.3, BARK, 9),
     rund((-2.7, 9.95, 4.42), (2.7, 9.95, 4.42), 0.32, BARK, 9), cyl(0.36, 0.2, (-1.95, 9.9, 4.1), SEIL, 9), cyl(0.36, 0.2, (1.95, 9.9, 4.1), SEIL, 9), box((0.25, 0.25, 1.6), (-1.4, 9.95, 3.6), WOODD, 0.02, rot=(0, 0.8, 0)),
     box((0.25, 0.25, 1.6), (1.4, 9.95, 3.6), WOODD, 0.02, rot=(0, -0.8, 0)), box((2.3, 0.12, 0.8), (0, 10.25, 5.15), WOODD, 0.03), box((2.1, 0.1, 0.62), (0, 10.3, 5.15), GELB, 0.03),
     box((0.1, 0.06, 0.62), (-0.1, 10.37, 5.15), WOODD, rot=(0, 0.75, 0)), box((0.1, 0.06, 0.62), (0.1, 10.37, 5.15), WOODD, rot=(0, -0.75, 0)), box((0.42, 0.07, 0.09), (0.3, 10.38, 5.34), METAL, rot=(0, 0.75, 0)), box((0.42, 0.07, 0.09), (-0.3, 10.38, 5.34), METAL, rot=(0, -0.75, 0)),
     ] + ampel(-2.55, 10.2, 3.6) + ampel(2.55, 10.2, 3.6)
for x, z, rr in ((-3.3, 0.6, 1.1), (3.4, 0.7, 1.2), (-3.0, 2.3, 0.9), (3.1, 2.5, 0.95), (-2.6, 4.9, 0.8), (2.5, 5.0, 0.85), (-4.6, 0.4, 0.9), (4.8, 0.4, 0.8)):  # Felsen fassen das Portal ein
    e.append(fels(rr, (x, 9.2 - z * 0.25, z), FELSH if rr > 0.92 else FELS))
for x, y, z in ((-3.4, 10.0, 1.4), (3.6, 9.9, 1.7), (-2.4, 9.2, 5.6)):
    e.append(ico(0.55, (x, y - 0.3, z), GRAS, 1, (1.4, 1, 0.5)))
for y in range(9):
    e.append(box((1.8, 0.22, 0.12), (0, 9.0 + y * 0.6, 0.06), WOODD))
e += [box((0.08, 5.4, 0.12), (-0.55, 11.4, 0.16), METAL), box((0.08, 5.4, 0.12), (0.55, 11.4, 0.16), METAL)]
keep(join(e, "Mineneingang"))

# Foerderturm: A-Gestell aus Rundholz, Seilrad mit Speichen, Dach, Foerderkorb am Seil
f = [box((4.0, 2.9, 0.25), (0, 0, 0.1), FELSH, 0.05), box((1.9, 1.7, 0.2), (0, 0, 0.18), DARK)]
for s in (-1, 1):
    for t in (-1, 1):
        f.append(rund((s * 1.85, t * 1.25, 0), (s * 1.0, t * 0.6, 8.6), 0.2, BARK, 8, 0.15))
        f.append(cyl(0.32, 0.25, (s * 1.85, t * 1.25, 0.2), FELS, 8))
    for z0, z1 in ((1.0, 3.6), (4.0, 6.4)):
        w0, w1 = 1 - z0 / 8.6, 1 - z1 / 8.6
        y0, y1 = 0.6 + 0.65 * w0, 0.6 + 0.65 * w1; x0, x1 = 1.0 + 0.85 * w0, 1.0 + 0.85 * w1
        f += [rund((s * x0, -y0, z0), (s * x1, y1, z1), 0.08, WOODD, 6), rund((s * x0, y0, z0), (s * x1, -y1, z1), 0.08, WOODD, 6), rund((-s * x0, s * y0, z0), (s * x1, s * y1, z1), 0.08, WOODD, 6)]
for z in (3.8, 6.5):
    k = 1 - z / 8.6
    for s in (-1, 1):
        f += [rund((s * (1.0 + 0.85 * k), -(0.85 + 0.65 * k), z), (s * (1.0 + 0.85 * k), 0.85 + 0.65 * k, z), 0.11, BARK, 7), rund((-(1.25 + 0.85 * k), s * (0.6 + 0.65 * k), z), (1.25 + 0.85 * k, s * (0.6 + 0.65 * k), z), 0.11, BARK, 7)]
f += [box((2.9, 1.7, 0.18), (0, 0, 8.6), WOOD, 0.03), box((0.24, 0.24, 1.5), (-0.55, 0, 9.2), WOODD, 0.02), box((0.24, 0.24, 1.5), (0.55, 0, 9.2), WOODD, 0.02)]
for k in range(14):
    a = k * math.tau / 14
    f.append(box((0.24, 0.62, 0.16), (0, math.cos(a) * 1.35, 9.7 + math.sin(a) * 1.35), METAL, 0.02, rot=(a + math.pi / 2, 0, 0)))
f += [box((0.12, 0.12, 2.7), (0, 0, 9.7), RUST, rot=(k * math.pi / 3, 0, 0)) for k in range(3)] + [cyl(0.26, 1.35, (0, 0, 9.7), RUST, 8, rot=(0, math.pi / 2, 0))]
for s in (-1, 1):  # Schindeldach ueber dem Rad
    f += [box((3.1, 1.1, 0.12), (0, s * (1.45 - k * 0.72), 11.0 + k * 0.42), MATS.get("Dachrot") or mat("Dachrot", (0.72, 0.27, 0.18)), 0.03, rot=(s * -0.52, 0, 0)) for k in range(2)]
    f += [rund((s * 1.25, -0.7, 8.6), (s * 1.25, -1.5, 10.95), 0.09, WOODD, 6), rund((s * 1.25, 0.7, 8.6), (s * 1.25, 1.5, 10.95), 0.09, WOODD, 6)]
f += [box((3.2, 0.3, 0.16), (0, 0, 11.72), WOODD, 0.03), rund((0, 0.2, 9.0), (0, 0.2, 2.9), 0.04, SEIL, 5), box((1.2, 1.1, 0.12), (0, 0.2, 1.0), WOODD, 0.02), box((1.2, 1.1, 0.1), (0, 0.2, 2.8), RUST, 0.02)]
f += [box((0.08, 0.08, 1.8), (x, 0.2 + y, 1.9), METAL) for x in (-0.55, 0.55) for y in (-0.5, 0.5)]
f += ampel(1.35, 0.95, 3.2)
keep(join(f, "Foerderturm"))

# Lore mit Erz: Wanne aus Brettern mit Eisenbaendern, Speichenraeder, Kupplung
l = [box((1.15, 1.7, 0.16), (0, 0, 0.42), WOODD, 0.03), box((1.12, 1.65, 0.1), (0, 0, 1.1), DARK)]
for k in range(3):
    z = 0.62 + k * 0.23; w = 1.12 + k * 0.1; t = 1.68 + k * 0.1; m = (WOOD, BARK, WOOD)[k]
    l += [box((0.09, t, 0.22), (s * w / 2, 0, z), m, 0.02, rot=(0, s * 0.2, 0)) for s in (-1, 1)] + [box((w, 0.09, 0.22), (0, s * t / 2, z), m, 0.02, rot=(-s * 0.2, 0, 0)) for s in (-1, 1)]
l += [box((0.12, 2.0, 0.1), (s * 0.68, 0, 1.22), RUST, 0.02) for s in (-1, 1)] + [box((1.46, 0.12, 0.1), (0, s * 0.96, 1.22), RUST, 0.02) for s in (-1, 1)]
l += [box((0.07, 0.12, 0.82), (s * 0.67, y, 0.84), RUST, rot=(0, s * 0.2, 0)) for s in (-1, 1) for y in (-0.55, 0.55)]
for x in (-0.55, 0.55):
    for y in (-0.55, 0.55):
        l += [cyl(0.27, 0.1, (x, y, 0.29), METAL, 12, rot=(0, math.pi / 2, 0)), cyl(0.19, 0.13, (x, y, 0.29), RUST, 8, rot=(0, math.pi / 2, 0)), cyl(0.07, 0.17, (x, y, 0.29), METAL, 6, rot=(0, math.pi / 2, 0))]
l += [cyl(0.045, 1.2, (0, y, 0.29), METAL, 6, rot=(0, math.pi / 2, 0)) for y in (-0.55, 0.55)] + [box((0.12, 0.3, 0.08), (0, s * 1.0, 0.42), METAL, 0.02) for s in (-1, 1)]
for k in range(10):
    l.append(fels(rn.uniform(0.2, 0.32), (rn.uniform(-0.38, 0.38), rn.uniform(-0.65, 0.65), 1.2 + 0.12 * (k % 2)), (COPPER, FELS, FELSH)[k % 3]))
keep(join(l, "Lore"))

# Schiene 2 m
s = [box((0.08, 2.0, 0.12), (-0.55, 0, 0.16), METAL), box((0.08, 2.0, 0.12), (0.55, 0, 0.16), METAL)]
for y in (-0.7, 0.0, 0.7):
    s.append(box((1.6, 0.24, 0.12), (0, y, 0.06), WOODD))
keep(join(s, "Schiene"))

# Hoehlen-Kuppel (innen sichtbar) + Boden
dome = ring_mesh("Kuppel", [(-0.5, 27.0), (3.0, 26.5), (7.0, 24.0), (10.5, 19.0), (13.0, 12.0), (14.5, 5.0)], 20,
                 lambda z: 1 if z > 9 else 0, jitter=0.06, cap=True, flip=True)
dome.data.materials.append(FELS); dome.data.materials.append(FELSD)
for p in dome.data.polygons: p.use_smooth = False
keep(join([dome], "Hoehle"))
keep(join([cyl(27.5, 0.6, (0, 0, -0.3), ERDE, 20)], "Hoehlenboden"))
# Tropfsteine (Decke) + Stalagmiten (Boden)
ts = []
for x, y, h_, r_ in ((0, 0, 3.6, 0.6), (0.75, 0.25, 2.1, 0.36), (-0.55, 0.45, 1.5, 0.3), (0.1, -0.65, 1.2, 0.26)):
    ts += [cyl(r_, h_ * 0.35, (x, y, -h_ * 0.175), FELSD, 7, r2=r_ * 0.72, rot=(math.pi, 0, 0.4)), cyl(r_ * 0.8, h_ * 0.7, (x, y, -h_ * 0.62), FELS, 7, r2=0.03, rot=(math.pi, 0, 0))]
keep(join(ts, "Tropfstein"))
sm = []
for x, y, h_, r_ in ((0, 0, 2.7, 0.8), (0.85, 0.35, 1.7, 0.48), (-0.7, 0.4, 1.1, 0.42), (0.2, -0.8, 0.8, 0.36)):
    sm += [cyl(r_, h_ * 0.35, (x, y, h_ * 0.17), FELS, 7, r2=r_ * 0.7), cyl(r_ * 0.78, h_ * 0.4, (x, y, h_ * 0.48), FELSH, 7, r2=r_ * 0.36, rot=(0, 0, 0.4)), cyl(r_ * 0.42, h_ * 0.4, (x, y, h_ * 0.8), FELS, 7, r2=0.04)]
keep(join(sm + [fels(0.5, (-0.2, 0.7, 0.1), FELSD), ico(0.3, (0.6, -0.35, 0.3), MOOS, 1, (1.3, 1, 0.4))], "Stalagmit"))

# Erzadern: Felsbrocken mit Erz drin
for nm, ore, n in (("ErzKupfer", COPPER, 7), ("ErzEisen", IRONR, 7), ("ErzGlut", GLUT, 8)):
    b = [lump(1.0, (0, 0, 0.6), FELSD if nm == "ErzGlut" else FELS, 1), lump(0.7, (0.6, 0.3, 0.4), FELS, 1)]
    for k in range(n):
        a = random.uniform(0, math.tau)
        b.append(box((0.32, 0.32, 0.42), (math.cos(a) * 0.85, math.sin(a) * 0.85, random.uniform(0.3, 1.2)), ore, 0.03,
                     rot=(random.uniform(-0.6, 0.6), random.uniform(-0.6, 0.6), a), taper=(0.6, 0.6)))
    keep(join(b, nm))
kr = [lump(0.8, (0, 0, 0.4), FELSD, 1)]
for k in range(7):
    a = k * math.tau / 7 + random.uniform(-0.3, 0.3)
    hh = random.uniform(1.0, 2.4)
    d = Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 1.0)).normalized(); c = Vector((math.cos(a) * 0.4, math.sin(a) * 0.4, 0.25)); mm = KRISTL if k % 3 == 1 else KRIST
    kr += [rund(c, c + d * hh * 0.72, 0.17, mm, 6, 0.24), rund(c + d * hh * 0.72, c + d * hh, 0.24, mm, 6, 0.02)]  # Säule mit Spitze statt Kegel
    continue
    kr.append(cyl(0.22, hh, (math.cos(a) * 0.45, math.sin(a) * 0.45, hh / 2 + 0.3), KRIST, 6, r2=0.03, rot=(math.sin(a) * 0.4, -math.cos(a) * 0.4, 0)))
keep(join(kr, "Kristallader"))

# Stuetzbalken + Grubenlampe
keep(join([rund((-2.25, 0, -0.1), (-2.15, 0, 4.5), 0.24, BARK, 8, 0.2), rund((2.25, 0, -0.1), (2.15, 0, 4.5), 0.24, BARK, 8, 0.2), rund((-2.8, 0, 4.66), (2.8, 0, 4.66), 0.24, BARK, 8),
           rund((-2.15, 0, 3.4), (-1.15, 0, 4.55), 0.12, WOODD, 7), rund((2.15, 0, 3.4), (1.15, 0, 4.55), 0.12, WOODD, 7), cyl(0.28, 0.14, (-2.17, 0, 4.3), SEIL, 8), cyl(0.28, 0.14, (2.17, 0, 4.3), SEIL, 8),
           fels(0.34, (-2.3, 0.2, 0.1), FELS), fels(0.36, (2.35, -0.15, 0.1), FELS), fels(0.24, (2.0, 0.3, 0.08), FELSD), box((0.9, 0.08, 0.36), (1.2, -0.24, 4.62), WOODD, 0.02)] + ampel(0, -0.3, 3.95) + ampel(0, 0.3, 3.95), "Stuetze"))

# Zwergen-Schmiede (Runde 149: wieder angefeuert): Amboss, Esse, Statue, Saeule, Gruft-Tor
keep(join([box((1.8, 1.4, 1.0), (0, 0, 0.5), FELS, 0.06), box((0.6, 0.5, 0.6), (0, 0, 1.3), METAL, 0.04),
           box((1.6, 0.7, 0.4), (0, 0, 1.8), METAL, 0.05, taper=(1.0, 0.8)), box((0.7, 0.3, 0.25), (1.05, 0, 1.85), METAL, 0.03, taper=(0.3, 0.6)),
           box((0.5, 0.02, 0.3), (0, -0.71, 0.55), RUNE), box((0.08, 0.6, 0.08), (-0.4, 0.2, 2.1), WOODD, rot=(0.4, 0, 0.3)),
           box((0.3, 0.2, 0.2), (-0.4, 0.45, 2.35), METAL, 0.02)], "Zwergenamboss"))
es = [box((2.7, 2.1, 0.35), (0, 0, 0.18), FELSD, 0.06)]
for row in range(3):  # gemauerter Sockel, vorn (Blender -Y und +Y) Feuerloch mit Glut
    for k in range(4):
        x = -0.96 + k * 0.64 + (0.12 if row % 2 else -0.04)
        for s in (-1, 1):
            if row < 2 and k in (1, 2): continue
            es.append(box((0.6, 0.3, 0.3), (x, s * 0.88, 0.5 + row * 0.31), (FELS, FELSH, FELSD)[(k + row) % 3], 0.05))
    es += [box((0.3, 0.58, 0.3), (s * 1.16, y, 0.5 + row * 0.31), (FELS, FELSH)[(row + k) % 2], 0.05) for s in (-1, 1) for k, y in enumerate((-0.4, 0.25))]
es += [box((2.2, 1.6, 0.85), (0, 0, 0.75), FELSD), box((1.2, 1.9, 0.5), (0, 0, 0.62), GLUT), box((2.6, 2.0, 0.16), (0, 0, 1.3), FELSH, 0.05), box((1.9, 1.2, 0.2), (0, -0.2, 1.42), KOHLE, 0.03)]
es += [fels(rn.uniform(0.14, 0.22), (rn.uniform(-0.75, 0.75), rn.uniform(-0.65, 0.2), 1.54), GLUT if k % 2 else KOHLE) for k in range(16)]
es += [cyl(0.16, 0.6, (-0.25, -0.2, 1.8), GLUT, 6, r2=0.01), cyl(0.2, 0.85, (0.1, -0.15, 1.9), GLUT, 6, r2=0.01), cyl(0.13, 0.5, (0.4, -0.3, 1.75), MATS["Lamp"], 6, r2=0.01)]
es += [box((2.5, 1.5, 0.3), (0, 0.15, 2.75), COPPER, 0.04), cyl(1.35, 1.1, (0, 0.2, 3.4), COPPER, 4, r2=0.5, rot=(0, 0, math.pi / 4)), box((0.75, 0.75, 1.5), (0, 0.2, 4.5), FELS, 0.06), box((0.95, 0.95, 0.25), (0, 0.2, 5.2), FELSD, 0.05)]
es += [rund((s * 1.1, y, 1.35), (s * 1.1, y, 2.7), 0.09, METAL, 7) for s in (-1, 1) for y in (-0.45, 0.8)] + [box((0.3, 0.05, 0.3), (s * 0.8, -0.63, 2.76), RUNE, rot=(0, 0.78, 0)) for s in (-1, 1)]
es += [box((0.9, 0.5, 0.5), (1.85, 0.1, 0.55), WOODD, 0.05), prism([(-0.35, 0.8), (0.35, 0.8), (0.12, 1.25), (-0.12, 1.25)], 0.8, (1.9, 0.1, 0), RUST, plane='YZ'), rund((1.35, 0.1, 0.8), (0.9, 0.1, 0.75), 0.07, METAL, 6)]  # Blasebalg
keep(join(es, "Esse"))
st = [box((1.7, 1.7, 0.35), (0, 0, 0.18), FELSD, 0.06), box((1.4, 1.4, 0.3), (0, 0, 0.5), FELS, 0.06), box((0.7, 0.05, 0.2), (0, -0.71, 0.5), RUNE)]
st += [box((0.42, 0.62, 0.35), (s * 0.28, -0.05, 0.82), STATUE, 0.08) for s in (-1, 1)] + [cyl(0.24, 0.4, (s * 0.27, 0, 1.1), STATUE, 8, r2=0.27) for s in (-1, 1)]
st += [cyl(0.62, 0.9, (0, 0, 1.65), STATUE, 10, r2=0.52), cyl(0.65, 0.16, (0, 0, 1.4), BEARD, 10), box((0.3, 0.08, 0.24), (0, -0.62, 1.4), GOLD, 0.03), ico(0.36, (0, 0, 2.38), STATUE, 2)]
st += [rund((-0.3 + k * 0.1, -0.3 - 0.06 * math.sin(k * 0.52), 2.3), (-0.2 + k * 0.067, -0.52, 1.75 - 0.35 * math.sin(k * 0.52)), 0.13, BEARD, 6, 0.04) for k in range(7)]
st += [ico(0.09, (0, -0.38, 2.42), STATUE, 1), cyl(0.44, 0.14, (0, 0, 2.55), GOLD, 10), cyl(0.42, 0.38, (0, 0, 2.78), STATUE, 10, r2=0.18)]
st += [rund((s * 0.38, 0, 2.7), (s * 0.7, 0, 2.95), 0.1, BONE, 6, 0.07) for s in (-1, 1)] + [rund((s * 0.7, 0, 2.95), (s * 0.68, 0, 3.3), 0.07, BONE, 6, 0.01) for s in (-1, 1)]
st += [ico(0.27, (s * 0.6, 0, 1.98), STATUE, 1) for s in (-1, 1)] + [rund((s * 0.64, 0, 1.95), (s * 0.72, -0.45, 1.5), 0.17, STATUE, 7, 0.13) for s in (-1, 1)] + [ico(0.17, (s * 0.76, -0.55, 1.5), STATUE, 1) for s in (-1, 1)]
st += [rund((0.78, -0.6, 0.65), (0.78, -0.6, 1.95), 0.07, BEARD, 7), box((0.72, 0.3, 0.34), (0.78, -0.6, 2.0), FELSH, 0.05), box((0.1, 0.32, 0.36), (0.78, -0.6, 2.0), GOLD)]
keep(join(st, "Zwergenstatue"))
keep(join([cyl(0.95, 0.4, (0, 0, 0.2), FELSD, 8), cyl(0.85, 0.25, (0, 0, 0.5), FELSH, 8)] + [cyl(0.72, 0.72, (rn.uniform(-0.04, 0.04), 0, 0.98 + k * 0.72), (FELS, FELSH)[k % 2], 8, rot=(0, 0, 0.1 * k), r2=0.68) for k in range(4)] +
          [cyl(0.7, 0.3, (0, 0, 3.6), FELSD, 8, r2=0.95), cyl(0.95, 0.22, (0, 0, 3.86), GOLD, 8), cyl(0.7, 0.6, (0.08, 0, 4.1), FELS, 8, rot=(0.25, 0.2, 0)), fels(0.3, (1.05, 0.5, 0.15), FELS), ico(0.3, (-0.7, 0.5, 0.65), MOOS, 1, (1, 1, 0.4)),
           box((0.5, 0.02, 0.5), (0, -0.8, 1.8), RUNE)], "Saeule"))
g = [box((5.0, 1.0, 4.6), (0, 0.1, 2.3), FELSD, 0.1), box((2.9, 0.4, 3.6), (0, -0.55, 1.8), FELS, 0.05), box((0.1, 0.02, 3.4), (0, -0.78, 1.8), DARK),
     ico(0.45, (0, -0.8, 4.2), BONE, 1, (1, 0.7, 1)), box((0.14, 0.05, 0.14), (-0.16, -1.1, 4.25), BONED), box((0.14, 0.05, 0.14), (0.16, -1.1, 4.25), BONED)]
for s in (-1, 1):  # Säulen, Fackelschalen, Kettenring, Stufen
    g += [cyl(0.42, 0.35, (s * 2.05, -0.7, 0.18), FELSH, 8), cyl(0.3, 3.7, (s * 2.05, -0.7, 2.1), FELS, 8, r2=0.27), cyl(0.27, 0.35, (s * 2.05, -0.7, 4.1), FELSH, 8, r2=0.44)]
    g += [cyl(0.16, 0.2, (s * 2.05, -1.15, 2.7), METAL, 7, r2=0.26), cyl(0.18, 0.5, (s * 2.05, -1.15, 3.0), GLUT, 6, r2=0.01), box((0.08, 0.3, 0.08), (s * 2.05, -0.98, 2.6), METAL), cyl(0.2, 0.06, (s * 0.45, -0.79, 1.7), GOLD, 10, rot=(math.pi / 2, 0, 0))]
    g += [prism([(0.0, 4.45), (s * 2.7, 4.45), (0.0, 6.1)] if s > 0 else [(-2.7, 4.45), (0.0, 4.45), (0.0, 6.1)], 0.9, (0, -0.35, 0), FELS, plane='XZ')]
g += [cyl(0.5, 0.12, (0, -0.84, 5.1), GOLD, 8, rot=(math.pi / 2, 0, 0)), box((4.4, 0.9, 0.2), (0, -1.2, 0.1), FELSH, 0.04)] + [fels(0.35, (x, -1.2, 0.15), FELSD) for x in (-2.7, 2.75, 2.4)]
for k in range(4):
    g.append(box((0.3, 0.02, 0.3), (-1.0 + k * 0.66, -0.78, 3.7), RUNE))
keep(join(g, "Gruft"))

# Fledermaus: Koerper + zwei Fluegel (Ursprung an der Schulter)
keep(join([ico(0.12, (0, 0, 0), BAT, 1, (0.8, 1.2, 0.8)), ico(0.08, (0, 0.13, 0.04), BAT, 1), box((0.04, 0.02, 0.08), (-0.04, 0.16, 0.12), BAT),
           box((0.04, 0.02, 0.08), (0.04, 0.16, 0.12), BAT), ico(0.018, (-0.03, 0.2, 0.05), EYER, 1), ico(0.018, (0.03, 0.2, 0.05), EYER, 1)], "Fledermaus"))
for sgn, nm in ((-1, "FlugL"), (1, "FlugR")):
    keep(join([box((0.42, 0.2, 0.02), (0.22 * sgn, 0, 0), BATW, 0.0, taper=(0.5, 1.0)),
               box((0.03, 0.22, 0.03), (0.2 * sgn, 0.0, 0.01), BAT)], nm, origin=(0, 0, 0)))

# Skelett-Zwerg (untot, harmlos): Rippen, Schaedel, rostiger Helm, Knochenbart, kleine Axt
sk = [box((0.5, 0.3, 0.12), (0, 0, 0.55), BONE, 0.03), box((0.12, 0.12, 0.6), (0, 0, 0.9), BONE, 0.02)]
for k in range(4):
    sk.append(box((0.6 - k * 0.06, 0.34, 0.06), (0, 0, 0.75 + k * 0.12), BONE, 0.02, taper=(0.9, 1.0)))
sk += [ico(0.26, (0, 0, 1.4), BONE, 1, (1, 0.95, 0.9)), box((0.1, 0.05, 0.1), (-0.1, -0.24, 1.44), BONED), box((0.1, 0.05, 0.1), (0.1, -0.24, 1.44), BONED),
       cyl(0.3, 0.22, (0, 0, 1.6), RUST, 8, r2=0.22), box((0.08, 0.3, 0.06), (-0.27, 0, 1.75), BONE, 0.01, rot=(0, -0.7, 0)),
       box((0.08, 0.3, 0.06), (0.27, 0, 1.75), BONE, 0.01, rot=(0, 0.7, 0))]
for k in range(5):
    sk.append(box((0.06, 0.04, 0.3), (-0.12 + k * 0.06, -0.2, 1.12), BONE, 0.01))
for s in (-1, 1):
    sk += [box((0.08, 0.08, 0.5), (s * 0.13, 0, 0.25), BONE, 0.01), box((0.07, 0.07, 0.45), (s * 0.36, 0, 0.85), BONE, 0.01, rot=(0, s * 0.3, 0))]
sk += [box((0.06, 0.06, 0.7), (0.5, -0.1, 0.75), WOODD), box((0.3, 0.05, 0.25), (0.5, -0.1, 1.05), RUST, 0.01)]
keep(join(sk, "Skelettzwerg"))

# Items
keep(join([lump(0.2, (0, 0, 0.16), FELS, 1), box((0.14, 0.14, 0.2), (0.08, 0.05, 0.28), COPPER, 0.02, rot=(0.3, 0.2, 0.5)),
           box((0.12, 0.12, 0.16), (-0.1, -0.03, 0.24), COPPER, 0.02, rot=(-0.4, 0.3, 0.2))], "ItemKupfer"))
keep(join([lump(0.2, (0, 0, 0.16), FELSD, 1), box((0.16, 0.12, 0.14), (0.06, 0.04, 0.27), IRONR, 0.02, rot=(0.2, 0.3, 0.1)),
           box((0.1, 0.12, 0.12), (-0.1, -0.05, 0.24), IRON, 0.02)], "ItemEisen"))
keep(join([lump(0.2, (0, 0, 0.16), FELSD, 1), box((0.1, 0.24, 0.06), (0.02, 0, 0.3), GLUT, 0.01, rot=(0.2, 0.2, 0.6)),
           box((0.06, 0.2, 0.05), (-0.08, 0.04, 0.27), GLUT, 0.01, rot=(-0.3, 0.1, -0.4))], "ItemGlut"))
keep(join([cyl(0.08, 0.5, (0, 0, 0.25), KRIST, 6, r2=0.02), cyl(0.06, 0.35, (0.1, 0.03, 0.17), KRIST, 6, r2=0.02, rot=(0.3, 0.4, 0)),
           cyl(0.05, 0.3, (-0.09, 0.02, 0.15), KRIST, 6, r2=0.02, rot=(-0.3, -0.4, 0))], "ItemKristall"))
keep(join([lump(0.16, (0, 0, 0.14), AMBER, 1, (1, 0.8, 0.8)), ico(0.03, (0.02, -0.1, 0.15), BAT, 1)], "ItemBernstein"))
keep(join([cyl(0.18, 0.06, (0, 0, 0.2), GOLD, 10, rot=(math.pi / 2, 0, 0)), ico(0.06, (0, -0.04, 0.2), KRIST, 1), box((0.04, 0.02, 0.2), (0, 0, 0.38), GOLD),
           cyl(0.06, 0.02, (0, 0, 0.47), GOLD, 8, rot=(math.pi / 2, 0, 0))], "ItemRelikt"))
keep(join([cyl(0.32, 0.3, (0, 0, 0.15), mat("Helm", (0.95, 0.75, 0.15), 0.5, 0.4), 12, r2=0.28), ico(0.3, (0, 0, 0.28), MATS["Helm"], 2, (1, 1, 0.7)),
           cyl(0.1, 0.12, (0, -0.3, 0.35), LAMP, 10, rot=(math.pi / 2, 0, 0)), cyl(0.42, 0.05, (0, 0, 0.05), MATS["Helm"], 14)], "Grubenhelm"))

export(os.path.join(M, "minen.glb"))
for nm, f, cd in (("ItemKupfer", "item_kupfer", (1, -1.4, 0.9)), ("ItemEisen", "item_eisen", (1, -1.4, 0.9)), ("ItemGlut", "item_gluterz", (1, -1.4, 0.9)),
                  ("ItemKristall", "item_kristall", (1, -1.4, 0.7)), ("ItemBernstein", "item_bernstein", (1, -1.4, 0.9)), ("ItemRelikt", "item_relikt", (0.3, -1.6, 0.4)),
                  ("Mineneingang", "mine", (0.8, 1.8, 0.9)), ("Zwergenamboss", "zwerge", (1.2, -1.6, 1.0)), ("Grubenhelm", "helm", (0.8, -1.6, 0.9)),
                  ("Skelettzwerg", "skelettzwerg", (0.6, -1.6, 0.5))):
    render_icon(os.path.join(I, f + ".png"), [out[nm]], 128, cam_dir=cd)
print("OK")
