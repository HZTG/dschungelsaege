# Update 43 "Neue Inseln": Floss, Steg, Pfahlhaus, Aussichtsturm, Haengebruecke (Planke/Pfosten),
# Riesenpilze, Fossil, versteinerte Stuempfe, Schnee-Berg, Seilbahn, Insel-Scheibe, Insel-Items + Icons.
# Blender: z oben, Gesicht +Y (= Godot -Z).  -> models/inseln.glb
import sys, os, math, random

sys.path.insert(0, os.path.dirname(__file__))
from lib import *
import bmesh, bpy
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
random.seed(43)

reset()
WOOD = mat("Wood", (0.55, 0.36, 0.2)); WOODD = mat("WoodDark", (0.34, 0.21, 0.11)); LOG = mat("LogBark", (0.42, 0.28, 0.16))
ROPE = mat("Rope", (0.78, 0.66, 0.42)); THATCH = mat("Thatch", (0.82, 0.68, 0.36)); CLOTH = mat("Cloth", (0.95, 0.9, 0.78))
STRIPE = mat("ClothRed", (0.78, 0.2, 0.14)); METAL = mat("Metal", (0.45, 0.45, 0.5), 0.8, 0.4)
LAMP = mat("Lamp", (1.0, 0.8, 0.4), emit=(1.0, 0.7, 0.3))
STEM = mat("PilzStiel", (0.93, 0.88, 0.76)); CAP = mat("PilzHut", (0.85, 0.18, 0.14)); CAP2 = mat("PilzHutLila", (0.85, 0.4, 0.75))
GILL = mat("Lamellen", (0.95, 0.75, 0.7)); DOT = mat("PilzPunkt", (0.75, 1.0, 0.95), emit=(0.4, 1.0, 0.85))
BONE = mat("Bone", (0.9, 0.85, 0.7)); BONED = mat("BoneDark", (0.3, 0.26, 0.22)); STONE = mat("Versteinert", (0.62, 0.58, 0.52))
STONE2 = mat("VersteinertRing", (0.46, 0.43, 0.4)); SNOW = mat("Snow", (0.95, 0.97, 1.0)); ROCK = mat("Fels", (0.52, 0.52, 0.58))
TOP = mat("InselTop", (0.45, 0.7, 0.3)); SAND = mat("Sand", (0.9, 0.8, 0.55)); CLIFF = mat("Klippe", (0.55, 0.5, 0.44))
SPORE = mat("Sporen", (0.55, 0.3, 0.75)); SPOREG = mat("SporenGlow", (0.7, 1.0, 0.6), emit=(0.5, 1.0, 0.4))
AMMO = mat("Ammonit", (0.72, 0.6, 0.42)); ICE = mat("Eis", (0.65, 0.88, 1.0), 0.1, 0.15, emit=(0.15, 0.35, 0.5))
for nm, k in (("Lamp", 0.4), ("PilzPunkt", 0.35), ("SporenGlow", 0.4), ("Eis", 0.35)):  # Runde 149: vorher weiß überstrahlt
    MATS[nm].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = k
THATCH2 = mat("Stroh2", (0.7, 0.55, 0.27)); BLATT = mat("Palmblatt", (0.32, 0.62, 0.26)); TUCH = mat("StoffTuerkis", (0.2, 0.68, 0.64)); STEIN = mat("Stein", (0.6, 0.58, 0.55))
rn = random.Random(149)
out = {}


def rund(a, b, r1, m, n=8, r2=None):
    a, b = Vector(a), Vector(b); d = b - a
    o = cyl(r1, d.length, (0, 0, 0), m, n, r2=r2)
    o.data.transform(d.to_track_quat('Z', 'Y').to_matrix().to_4x4()); o.location = (a + b) / 2
    return o


def strohdach(b, z0, z1, reihen=5):
    """Strohdach aus Lagen, jede steht unten über, Büschel oben"""
    o = []
    for i in range(reihen):
        t0, t1 = i / reihen, (i + 1) / reihen
        o.append(cyl(b * (1 - t0) + 0.14, (z1 - z0) / reihen + 0.1, (0, 0, z0 + (z1 - z0) * (t0 + t1) / 2), THATCH2 if i % 2 else THATCH, 8, rot=(0, 0, math.pi / 8), r2=max(0.12, b * (1 - t1))))
    for k in range(26):  # Halme hängen über den Rand
        a = k * math.tau / 26
        o.append(box((0.16, 0.05, rn.uniform(0.25, 0.45)), (math.cos(a) * (b + 0.06), math.sin(a) * (b + 0.06), z0 - 0.08), THATCH2 if k % 2 else THATCH, rot=(0, 0, a + math.pi / 2)))
    return o + [cyl(0.2, 0.4, (0, 0, z1 + 0.12), THATCH2, 7, r2=0.32), cyl(0.24, 0.08, (0, 0, z1 + 0.05), ROPE, 7)]


def lampe(x, y, z):
    return [cyl(0.12, 0.24, (x, y, z), LAMP, 7), cyl(0.18, 0.1, (x, y, z + 0.17), METAL, 7, r2=0.05), cyl(0.15, 0.05, (x, y, z - 0.14), METAL, 7), box((0.02, 0.02, 0.24), (x, y, z + 0.3), METAL)]




def keep(o):
    out[o.name] = o
    return o


def ring_mesh(name, rings, verts, mat_of, jitter=0.0):
    """rings: [(z, r)] von unten nach oben; mat_of(z_mitte) -> Material-Index. Facettiert, mit Zacken."""
    me = bpy.data.meshes.new(name); o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); rows = []
    for k, (z, r) in enumerate(rings):
        row = []
        for i in range(verts):
            a = math.tau * i / verts + (0.5 * math.tau / verts if k % 2 else 0)
            rr = r * (1.0 + (random.uniform(-jitter, jitter) if 0 < k < len(rings) - 1 else 0))
            row.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, z + (random.uniform(-0.4, 0.4) * jitter * 4 if 0 < k < len(rings) - 1 else 0))))
        rows.append(row)
    for k in range(len(rows) - 1):
        for i in range(verts):
            j = (i + 1) % verts
            f = bm.faces.new((rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]))
            f.material_index = mat_of((rings[k][0] + rings[k + 1][0]) / 2 + random.uniform(-0.8, 0.8))
    top = bm.faces.new(rows[-1]); top.material_index = mat_of(rings[-1][0])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    bpy.context.view_layer.objects.active = o
    return o


# Floss: sechs Staemme, Querlatten, Seile, Mast mit Segel, Laterne, Paddel
f = []
for i in range(6):
    x = -1.05 + i * 0.42
    f.append(cyl(0.22, 4.2 + random.uniform(-0.3, 0.3), (x, random.uniform(-0.15, 0.15), 0.0), LOG, 7, rot=(math.pi / 2, 0, 0)))
    f.append(cyl(0.18, 0.05, (x, 2.15, 0.0), WOOD, 7, rot=(math.pi / 2, 0, 0)))
for y in (-1.4, 0, 1.4):
    f.append(box((2.7, 0.18, 0.1), (0, y, 0.24), WOODD, 0.02))
    for i in range(6):
        f.append(box((0.08, 0.24, 0.3), (-1.05 + i * 0.42, y, 0.05), ROPE))
f += [cyl(0.07, 2.8, (0, 0.6, 1.6), WOODD, 6), box((1.6, 0.04, 1.3), (0, 0.66, 2.05), CLOTH, 0.02),
      box((1.6, 0.045, 0.22), (0, 0.66, 2.05), STRIPE), box((1.8, 0.08, 0.08), (0, 0.62, 2.75), WOODD),
      box((0.25, 0.25, 0.3), (0.95, -1.6, 0.45), LAMP, 0.03), box((0.3, 0.3, 0.05), (0.95, -1.6, 0.62), METAL),
      box((0.1, 2.2, 0.06), (-0.9, -0.5, 0.34), WOOD, 0.02, rot=(0, 0, 0.3)), box((0.32, 0.5, 0.05), (-1.2, -1.55, 0.34), WOOD, 0.02, rot=(0, 0, 0.3))]
keep(join(f, "Floss"))

# Steg: Bretter quer, Pfosten links/rechts bis ins Wasser, Poller
s = []
y = 0.0
while y < 12.0:
    s.append(box((2.6, 0.3, 0.08), (random.uniform(-0.05, 0.05), y, 0.0), WOOD, 0.015, rot=(0, 0, random.uniform(-0.04, 0.04))))
    y += 0.34
for y in (0.3, 4.0, 8.0, 11.7):
    for x in (-1.35, 1.35):
        s.append(cyl(0.14, 3.2, (x, y, -1.3), LOG, 7))
        s.append(box((0.32, 0.32, 0.1), (x, y, 0.32), ROPE))
s += [box((0.18, 11.6, 0.14), (-1.3, 6.0, 0.12), WOODD), box((0.18, 11.6, 0.14), (1.3, 6.0, 0.12), WOODD),
      cyl(0.2, 0.7, (1.0, 11.4, 0.35), WOODD, 8), cyl(0.24, 0.1, (1.0, 11.4, 0.72), WOODD, 8)]
keep(join(s, "Steg"))

# Pfahlhaus: Stelzen, Boden, Plankenwaende mit Tuer + Fenster, Strohdach-Pyramide, Leiter, Laterne
h = []
for x in (-1.8, 1.8):
    for y in (-1.8, 1.8):
        h += [rund((x * 1.12, y * 1.12, -0.6), (x, y, 2.1), 0.17, LOG, 8, 0.14), rund((x, y, 2.1), (x, y, 4.5), 0.13, LOG, 8), cyl(0.2, 0.1, (x, y, 1.95), ROPE, 8)]
h.append(box((4.4, 4.4, 0.22), (0, 0, 2.1), WOOD, 0.03))
for side in range(4):
    for k in range(9):
        t = -1.8 + k * 0.45
        door = side == 0 and abs(t) < 0.5
        win = side == 2 and abs(t) < 0.5
        hh = 0.0 if door else 2.2
        if door:
            h.append(box((0.42, 0.12, 0.5), (t, 1.95, 4.0), WOODD, 0.02))
            continue
        if side == 0:
            h.append(box((0.42, 0.12, hh), (t, 1.95, 2.2 + hh / 2), WOOD if k % 2 else WOODD, 0.02))
        elif side == 1:
            h.append(box((0.12, 0.42, hh), (1.95, t, 2.2 + hh / 2), WOOD if k % 2 else WOODD, 0.02))
        elif side == 2:
            if win:
                h += [box((0.42, 0.12, 0.8), (t, -1.95, 2.6), WOOD, 0.02), box((0.42, 0.12, 0.5), (t, -1.95, 4.0), WOOD, 0.02)]
            else:
                h.append(box((0.42, 0.12, hh), (t, -1.95, 2.2 + hh / 2), WOOD if k % 2 else WOODD, 0.02))
        else:
            h.append(box((0.12, 0.42, hh), (-1.95, t, 2.2 + hh / 2), WOOD if k % 2 else WOODD, 0.02))
h += strohdach(3.35, 4.25, 6.7)
h += [rund((-2.0, s * 1.8, 0.4), (2.0, s * 1.8, 1.9), 0.07, WOODD, 6) for s in (-1, 1)] + [rund((s * 1.8, 2.0, 0.4), (s * 1.8, -2.0, 1.9), 0.07, WOODD, 6) for s in (-1, 1)]
h += [box((0.5, 0.06, 1.7), (-0.25, 2.06, 3.05), STRIPE, 0.0, rot=(0, 0.04, 0)), box((0.36, 0.06, 1.65), (0.28, 2.06, 3.08), CLOTH, 0.0)]  # Türvorhang
h += [box((0.09, 1.2, 0.8), (s * 2.03, 0, 3.4), TUCH, 0.02) for s in (-1, 1)] + [box((0.13, 1.4, 0.1), (s * 2.05, 0, z), WOOD, 0.02) for s in (-1, 1) for z in (2.95, 3.85)]
h += [box((1.0, 0.1, 0.12), (0, -2.02, z), WOODD, 0.02) for z in (3.05, 3.75)]
for k in range(5):  # Bündel und Muschelkette unter dem Dach
    h.append(ico(0.09, (-1.0 + k * 0.5, 2.35, 4.15 - 0.12 * math.sin(k * math.pi / 4)), (STRIPE, CLOTH, TUCH)[k % 3], 1))
for k in range(6):
    h.append(box((0.9, 0.08, 0.08), (0, 2.6 + k * 0.05, 0.3 + k * 0.36), WOODD))
h += [box((0.08, 0.1, 2.3), (-0.45, 2.75, 1.1), WOOD, 0.0, rot=(-0.25, 0, 0)), box((0.08, 0.1, 2.3), (0.45, 2.75, 1.1), WOOD, 0.0, rot=(-0.25, 0, 0)),
      ] + lampe(1.2, 2.25, 3.6)
keep(join(h, "Pfahlhaus"))

# Aussichtsturm: vier Pfosten, Kreuzstreben, Plattform mit Gelaender, Dach, Leiter, Fahne
t = []
for x in (-1.6, 1.6):
    for y in (-1.6, 1.6):
        t += [rund((x * 1.25, y * 1.25, -0.2), (x, y, 10.0), 0.22, LOG, 8, 0.17), rund((x, y, 10.0), (x, y, 12.3), 0.15, LOG, 8), cyl(0.4, 0.3, (x * 1.24, y * 1.24, 0.1), STEIN, 8), cyl(0.24, 0.12, (x * 1.12, y * 1.12, 5.0), ROPE, 8)]
for zz in (2.5, 6.0):
    for (a, b, rx, ry) in ((0, -1.6, 0, 0), (0, 1.6, 0, 0)):
        t.append(box((4.4, 0.14, 0.16), (a, b, zz), WOODD, 0.0, rot=(0, 0.75, 0)))
    for (a, b) in ((-1.6, 0), (1.6, 0)):
        t.append(box((0.14, 4.4, 0.16), (a, b, zz), WOODD, 0.0, rot=(0.75, 0, 0)))
t.append(box((4.6, 4.6, 0.25), (0, 0, 10.0), WOOD, 0.03))
for (sx, sy, w, d) in ((0, 2.2, 4.6, 0.1), (0, -2.2, 4.6, 0.1), (2.2, 0, 0.1, 4.6), (-2.2, 0, 0.1, 4.6)):
    t.append(box((w, d, 0.12), (sx, sy, 11.0), WOODD))
    for k in range(5):
        if abs(sx) > 0:
            t.append(box((0.1, 0.1, 1.0), (sx, -2.0 + k, 10.6), WOOD))
        else:
            t.append(box((0.1, 0.1, 1.0), (-2.0 + k, sy, 10.6), WOOD))
t += strohdach(3.0, 12.1, 14.2) + lampe(0.0, 0.0, 12.0)
for k in range(26):
    t.append(box((0.9, 0.08, 0.08), (0, 1.95, 0.4 + k * 0.38), WOODD))
t += [box((0.1, 0.1, 10.2), (-0.45, 1.95, 5.1), WOOD), box((0.1, 0.1, 10.2), (0.45, 1.95, 5.1), WOOD),
      cyl(0.06, 2.2, (0, 0, 15.2), WOODD, 6), ico(0.12, (0, 0, 16.35), ROPE, 1)] + [box((0.26, 0.04, 0.62 - k * 0.12), (0.17 + k * 0.25, 0.05 * math.sin(k * 1.5), 15.95), STRIPE if k % 2 == 0 else CLOTH, rot=(0, 0, 0.12 * math.cos(k * 1.5))) for k in range(5)]
keep(join(t, "Turm"))

# Haengebruecke: eine Planke und ein Pfosten (werden in Godot im Bogen gereiht)
keep(join([box((1.8, 0.36, 0.08), (0, 0, 0), WOOD, 0.015), box((0.06, 0.38, 0.1), (-0.8, 0, 0.0), ROPE), box((0.06, 0.38, 0.1), (0.8, 0, 0.0), ROPE)], "Planke"))
keep(join([box((0.26, 0.26, 2.0), (0, 0, 0.6), LOG, 0.03), ico(0.18, (0, 0, 1.45), ROPE, 1, (1, 1, 0.7)), box((0.3, 0.3, 0.12), (0, 0, 1.2), ROPE)], "Pfosten"))

# Riesenpilze (rot + lila) mit leuchtenden Punkten
for nm, cap in (("Riesenpilz", CAP), ("Riesenpilz2", CAP2)):
    p = [cyl(1.0, 7.2, (0, 0, 3.6), STEM, 9, r2=0.7), cyl(1.25, 0.5, (0, 0, 5.2), STEM, 9, r2=1.0),
         cyl(1.25, 0.8, (0, 0, 0.3), STEM, 9, r2=1.0), ico(4.6, (0, 0, 7.6), cap, 2, (1, 1, 0.5)),
         cyl(4.3, 0.35, (0, 0, 7.15), GILL, 18)]
    for k in range(11):
        a = random.uniform(0, math.tau); r = random.uniform(0.8, 3.6)
        z = 7.6 + 2.3 * math.sqrt(max(0.0, 1 - (r / 4.6) ** 2)) - 0.05
        p.append(ico(random.uniform(0.28, 0.5), (math.cos(a) * r, math.sin(a) * r, z), DOT, 1, (1, 1, 0.45)))
    keep(join(p, nm))

# Fossil: halb im Boden, Wirbelsaeule, Rippenboegen, Schaedel mit Augenhoehlen
fo = []
for k in range(14):
    y = -5.0 + k * 0.72
    fo.append(box((0.5, 0.45, 0.45), (0, y, 0.6 + math.sin(k / 13 * math.pi) * 1.4), BONE, 0.06))
    if 2 <= k <= 10:
        for sgn in (-1, 1):
            for j in range(7):
                a = j / 6 * 2.2
                r = 1.4 + 0.9 * math.sin(k / 13 * math.pi)
                fo.append(box((0.22, 0.2, 0.5), (sgn * math.sin(a) * r, y, 0.6 + math.sin(k / 13 * math.pi) * 1.4 + math.cos(a) * r - r * 0.9), BONE, 0.04, rot=(0, -sgn * a, 0)))
fo += [box((1.4, 2.2, 1.2), (0, 6.0, 0.9), BONE, 0.15, taper=(0.8, 0.8)), box((1.1, 1.4, 0.4), (0, 6.7, 0.2), BONE, 0.1),
       box((0.38, 0.3, 0.34), (-0.48, 5.9, 1.2), BONED, 0.05), box((0.38, 0.3, 0.34), (0.48, 5.9, 1.2), BONED, 0.05)]
for k in range(5):
    fo.append(box((0.14, 0.14, 0.32), (-0.5 + k * 0.25, 7.3, 0.45), BONE, 0.03, taper=(0.4, 0.4)))
keep(join(fo, "Fossil"))

# versteinerter Stumpf: facettiert, abgebrochen, mit Ringen
for nm, hgt in (("Steinstumpf", 2.4), ("Steinstumpf2", 4.2)):
    st = [cyl(1.1, hgt, (0, 0, hgt / 2), STONE, 9, r2=0.95), cyl(0.95, 0.7, (0.1, 0.05, hgt + 0.2), STONE, 9, r2=0.7, rot=(0.25, 0.15, 0)), box((0.6, 0.5, 0.9), (-0.3, 0.2, hgt + 0.5), STONE2, 0.05, rot=(0.2, -0.3, 0.4), taper=(0.3, 0.4)),
          cyl(1.18, 0.14, (0, 0, hgt * 0.35), STONE2, 9), cyl(1.12, 0.12, (0, 0, hgt * 0.7), STONE2, 9)]
    for k in range(4):
        a = k * math.tau / 4 + 0.4
        st.append(box((0.5, 1.4, 0.4), (math.cos(a) * 1.3, math.sin(a) * 1.3, 0.15), STONE, 0.05, rot=(0, 0, a + math.pi / 2), taper=(0.5, 0.6)))
    keep(join(st, nm))

# Schnee-Berg: facettierter Kegel mit Zacken, oben Schnee, Gipfel-Plattform fuer die Seilbahn
berg = ring_mesh("Berg", [(-1.0, 24.0), (3.0, 20.5), (6.5, 15.5), (9.5, 10.5), (12.0, 5.5), (13.2, 3.2)], 12,
                 lambda z: 1 if z > 8.0 else 0, jitter=0.07)
berg.data.materials.append(ROCK); berg.data.materials.append(SNOW)
for p in berg.data.polygons: p.use_smooth = False
keep(join([berg, box((5.0, 5.0, 0.3), (0, 0, 13.25), WOOD, 0.03)], "Berg"))

# Seilbahn: Station (zwei Pfosten, Querbalken, Rad) + Rolle mit Griff
ss = [box((3.4, 3.0, 0.16), (0, 0.2, 0.04), WOOD, 0.02)] + [box((0.4, 2.9, 0.05), (-1.45 + k * 0.48, 0.2, 0.13), WOODD if k % 2 else WOOD, 0.01) for k in range(7)]
for x in (-1.2, 1.2):  # A-Böcke, Umlenkrad mit Speichen, kleines Strohdach, Kisten
    ss += [rund((x * 1.1, -0.9, 0), (x, 0, 4.4), 0.16, LOG, 8, 0.13), rund((x * 1.1, 0.9, 0), (x, 0, 4.4), 0.16, LOG, 8, 0.13), rund((x * 1.07, -0.6, 1.4), (x * 1.07, 0.6, 1.4), 0.08, WOODD, 6), cyl(0.2, 0.16, (x, 0, 4.2), ROPE, 8)]
ss += [rund((-1.75, 0, 4.4), (1.75, 0, 4.4), 0.17, LOG, 8)]
for k in range(12):
    a = k * math.pi / 6
    ss.append(box((0.36, 0.14, 0.12), (math.cos(a) * 0.62, 0.3, 4.3 + math.sin(a) * 0.62), METAL, 0.02, rot=(0, -a + math.pi / 2, 0)))
ss += [box((1.2, 0.08, 0.08), (0, 0.3, 4.3), STRIPE, rot=(0, k * math.pi / 3, 0)) for k in range(3)] + [cyl(0.14, 0.5, (0, 0.2, 4.3), WOODD, 8, rot=(math.pi / 2, 0, 0))]
for s_ in (-1, 1):
    ss += [box((3.9, 0.95, 0.12), (0, s_ * 0.42, 5.12), THATCH if s_ > 0 else THATCH2, 0.03, rot=(-s_ * 0.6, 0, 0)), rund((s_ * 1.3, 0, 4.4), (s_ * 1.3, 0, 5.3), 0.09, LOG, 6)]
ss += [box((4.0, 0.24, 0.14), (0, 0, 5.42), THATCH2, 0.03), box((0.62, 0.62, 0.55), (1.95, -0.5, 0.35), WOODD, 0.04), box((0.68, 0.68, 0.08), (1.95, -0.5, 0.62), WOOD, 0.02), cyl(0.26, 0.55, (1.9, 0.5, 0.35), LOG, 9)] + lampe(-1.75, 0.05, 3.95)
keep(join(ss, "Seilstation"))
keep(join([cyl(0.22, 0.12, (0, 0, 0), METAL, 10, rot=(math.pi / 2, 0, 0)), box((0.08, 0.08, 0.9), (0, 0, -0.5), METAL),
           box((0.7, 0.1, 0.1), (0, 0, -0.95), WOODD, 0.02)], "Rolle", origin=(0, 0, 0)))

# Insel-Scheibe (Radius 1, oben z=0): Grasdeckel, Sandstrand, Klippe ins Wasser
isl = ring_mesh("InselRand", [(-3.0, 1.22), (-1.0, 1.16), (-0.35, 1.1), (-0.06, 1.03)], 36, lambda z: 1 if z > -0.5 else 0, jitter=0.012)
isl.data.materials.append(CLIFF); isl.data.materials.append(SAND)
keep(join([isl, cyl(1.0, 0.06, (0, 0, -0.03), TOP, 36)], "Insel"))

# Items: Leuchtsporen, Ammonit-Fossil, Eiskristall
sp = [ico(0.22, (0, 0, 0.22), SPORE, 1, (1, 1, 1.2)), ico(0.15, (0.2, 0.08, 0.14), SPORE, 1), ico(0.13, (-0.16, 0.12, 0.12), SPORE, 1)]
for k in range(7):
    a = k * 0.9
    sp.append(ico(0.05, (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.18 + (k % 3) * 0.08), SPOREG, 1))
keep(join(sp, "Sporen"))
am = [cyl(0.36, 0.1, (0, 0, 0.05), STONE, 9)]
for k in range(22):
    q = k / 21; a = k * 0.62; r = 0.02 + 0.27 * q
    am.append(ico(0.035 + 0.075 * q, (math.cos(a) * r, math.sin(a) * r, 0.16), BONE if k % 2 else AMMO, 1, (1, 1, 0.6)))
keep(join(am, "FossilItem"))
ic = [cyl(0.1, 0.55, (0, 0, 0.27), ICE, 6, r2=0.02), cyl(0.08, 0.4, (0.13, 0.05, 0.18), ICE, 6, r2=0.02, rot=(0.3, 0.35, 0)),
      cyl(0.07, 0.35, (-0.12, 0.04, 0.16), ICE, 6, r2=0.02, rot=(-0.2, -0.4, 0)), cyl(0.06, 0.28, (0.0, -0.13, 0.13), ICE, 6, r2=0.02, rot=(0.45, 0, 0))]
keep(join(ic, "Eiskristall"))

export(os.path.join(M, "inseln.glb"))
render_icon(os.path.join(I, "item_sporen.png"), [out["Sporen"]], 128, cam_dir=(1.0, -1.4, 0.9))
render_icon(os.path.join(I, "item_fossil.png"), [out["FossilItem"]], 128, cam_dir=(0.6, -0.8, 1.4))
render_icon(os.path.join(I, "item_eiskristall.png"), [out["Eiskristall"]], 128, cam_dir=(1.0, -1.4, 0.7))
render_icon(os.path.join(I, "floss.png"), [out["Floss"]], 128, cam_dir=(1.3, -1.0, 1.0))
render_icon(os.path.join(I, "insel.png"), [out["Pfahlhaus"]], 128, cam_dir=(1.2, 1.6, 0.8))
render_icon(os.path.join(I, "riesenpilz.png"), [out["Riesenpilz"]], 128, cam_dir=(1.2, -1.4, 0.7))
print("OK")
