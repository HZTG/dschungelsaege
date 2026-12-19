# v17: Besondere Baeume (Gold, Boss, Juwel, Mega) als echte Modelle in Originalgroesse (Meter), Fuss bei z=0.
# Je Typ: <T>Stamm (Rinde, grau + Vertex-Schattierung, Farbe kommt im Spiel dazu), <T>Krone (Laub, ebenso),
# <T>Glanz (leuchtende Teile: Fruechte, Kristalle, Runen, fertig gefaerbt).
import sys, os, random, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
import bmesh
reset()
D = os.path.dirname(__file__)
W = mat("White", (1, 1, 1))


def shade(o, fn):
    me = o.data
    ca = me.color_attributes.new("Col", 'BYTE_COLOR', 'CORNER')
    for p in me.polygons:
        v = fn(p.center, p.normal)
        c = (v, v, v) if isinstance(v, float) else v
        for li in p.loop_indices:
            ca.data[li].color = (min(max(c[0], 0), 1), min(max(c[1], 0), 1), min(max(c[2], 0), 1), 1)
    me.color_attributes.active_color = ca


def jitter(o, amt):
    bm = bmesh.new(); bm.from_mesh(o.data)
    for v in bm.verts:
        v.co += Vector((random.uniform(-amt, amt), random.uniform(-amt, amt), random.uniform(-amt, amt)))
    bm.to_mesh(o.data); bm.free()


def mesh_obj(name):
    me = bpy.data.meshes.new(name); o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o, me


def trunk(r, h, sides=8, rings=7, twist=0.6, top=0.72, wobble=0.08, bulge=0.0):
    """Kantiger, leicht verdrehter Stamm aus Ringen mit zufaelligen Beulen."""
    o, me = mesh_obj("t")
    bm = bmesh.new(); rs = []
    for k in range(rings + 1):
        f = k / rings
        z = h * f
        rr = r * (1 - (1 - top) * f) * (1 + bulge * math.sin(f * math.pi * 1.5))
        ring = []
        for i in range(sides):
            a = i * math.tau / sides + twist * f
            w = 1 + random.uniform(-wobble, wobble)
            ring.append(bm.verts.new((math.cos(a) * rr * w, math.sin(a) * rr * w, z)))
        rs.append(ring)
    for k in range(rings):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((rs[k][i], rs[k][j], rs[k + 1][j], rs[k + 1][i]))
    bm.faces.new(rs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free(); me.materials.append(W)
    return o


def roots(r, n, length, height, seed_a=0.0):
    out = []
    for k in range(n):
        a = k * math.tau / n + seed_a + random.uniform(-0.2, 0.2)
        L = length * random.uniform(0.8, 1.2)
        out.append(box((L, r * 0.34, height), (math.cos(a) * (r * 0.75 + L * 0.35), math.sin(a) * (r * 0.75 + L * 0.35), height * 0.35),
                       W, rot=(0, 0, a), taper=(0.25, 0.5)))
    return out


def ridges(r, h, n, z0=0.1, z1=0.85):
    out = []
    for k in range(n):
        a = k * math.tau / n + random.uniform(-0.15, 0.15)
        zz = h * random.uniform(z0, z1)
        L = h * random.uniform(0.15, 0.3)
        rr = r * (1 - 0.25 * zz / h)
        out.append(box((r * 0.16, r * 0.13, L), (math.cos(a) * rr * 0.95, math.sin(a) * rr * 0.95, zz), W, rot=(0, 0, a), taper=(0.6, 0.6)))
    return out


def branches(r, h, n, reach, z0=0.62):
    out = []
    for k in range(n):
        a = k * math.tau / n + random.uniform(-0.3, 0.3)
        zz = h * random.uniform(z0, 0.92)
        L = reach * random.uniform(0.8, 1.15)
        out.append(box((L, r * 0.3, r * 0.3), (math.cos(a) * L * 0.5, math.sin(a) * L * 0.5, zz + L * 0.25), W,
                       rot=(0, -0.5, a), taper=(0.5, 0.5)))
    return out


def crown(cz, rad, n, flat=0.75, size=(0.35, 0.6), spread=1.0):
    out = [ico(rad * 0.62, (0, 0, cz), W, 1, (1, 1, flat))]
    for k in range(n):
        a = k * 2.399 + random.uniform(-0.2, 0.2)
        d = rad * spread * random.uniform(0.45, 0.85)
        z = cz + rad * flat * random.uniform(-0.35, 0.45)
        rr = rad * random.uniform(*size)
        o = ico(rr, (math.cos(a) * d, math.sin(a) * d, z), W, 1 if rr > 1.2 else 0, (1, 1, flat * 1.05))
        o.rotation_euler = (random.random() * 3, random.random() * 3, random.random() * 3)
        out.append(o)
    for o in out:
        jitter(o, rad * 0.04)
    return out


def bark_shade(h, root_tint=(0.82, 0.95, 0.7)):
    def fn(c, n):
        a = math.atan2(c.y, c.x)
        v = 0.55 + 0.38 * min(c.z / h, 1.0) * (0.8 + 0.2 * abs(math.sin(a * 3.0))) + random.uniform(-0.05, 0.05)
        if n.z < -0.3:
            v *= 0.7
        if c.z < h * 0.06:  # Moos/Erde am Fuss
            return (v * root_tint[0], v * root_tint[1], v * root_tint[2])
        return v
    return fn


def leaf_shade(cz, rad):
    def fn(c, n):
        v = 0.5 + 0.38 * min(max((c.z - (cz - rad)) / (rad * 1.6), 0), 1) + 0.14 * max(n.z, 0) + random.uniform(-0.07, 0.07)
        if n.z < -0.4:
            v *= 0.72
        return (v * 1.04, v, v * 0.88) if random.random() < 0.12 else v
    return fn


def flat_color(o, col):
    shade(o, lambda c, n: (lambda k: (col[0] * k, col[1] * k, col[2] * k))(0.75 + 0.25 * max(n.z, 0) + 0.1 * max(n.x, 0)))


def crystal(L, w, loc, rot, sides=6):
    return cyl(w, L, loc, W, sides, rot=rot, r2=0.0)


# ================= GOLDBAUM  (r 1, h 13): verdrehter Stamm, Kronen-Buesche, haengende Goldfruechte
random.seed(171)
r, h = 1.0, 13.0
p = [trunk(r, h, 8, 8, 1.2, 0.7, 0.07)] + roots(r, 5, 2.2, 0.7) + ridges(r, h, 12) + branches(r, h, 4, 3.0)
st = join(p, "GoldStamm"); shade(st, bark_shade(h, (1.0, 0.92, 0.7)))
cz, rad = h + 0.5, 5.2
kr = join(crown(cz, rad, 9, 0.7), "GoldKrone"); shade(kr, leaf_shade(cz, rad))
gl = []
for k in range(12):
    a = k * 2.399
    d = rad * random.uniform(0.4, 0.9)
    z = cz - rad * 0.55 + random.uniform(-0.3, 0.4)
    gl.append(ico(0.38, (math.cos(a) * d, math.sin(a) * d, z), W, 1, (0.9, 0.9, 1.15)))
    gl.append(box((0.06, 0.06, 0.4), (math.cos(a) * d, math.sin(a) * d, z + 0.45), W))
for k in range(8):  # Glitzer-Rauten in der Krone
    a = k * 0.785 + 0.3
    gl.append(ico(0.3, (math.cos(a) * rad * 0.95, math.sin(a) * rad * 0.95, cz + random.uniform(-0.5, 1.5)), W, 0, (0.5, 0.5, 1.4)))
g = join(gl, "GoldGlanz"); flat_color(g, (1.0, 0.82, 0.25))

# ================= BOSS (r 3.2, h 22): knorrig, Wurzeln, Knoten, dicke Aeste, Moos am Fuss, Leuchtpilze
random.seed(172)
r, h = 3.2, 22.0
p = [trunk(r, h, 10, 9, 0.5, 0.62, 0.12, 0.08)] + roots(r, 8, 6.0, 2.0) + ridges(r, h, 22) + branches(r, h, 6, 8.0, 0.55)
for k in range(6):  # Astknoten
    a = k * 1.9
    zz = h * random.uniform(0.25, 0.75)
    rr = r * (1 - 0.3 * zz / h)
    p.append(ico(r * 0.28, (math.cos(a) * rr, math.sin(a) * rr, zz), W, 1))
st = join(p, "BossStamm"); shade(st, bark_shade(h))
cz, rad = h + 1.0, 12.0
kr = join(crown(cz, rad, 12, 0.68), "BossKrone"); shade(kr, leaf_shade(cz, rad))
gl = []
for k in range(7):
    a = k * 0.9 + 0.4
    zz = random.uniform(0.6, 4.0)
    rr = r * 1.02
    gl.append(cyl(0.55, 0.18, (math.cos(a) * rr, math.sin(a) * rr, zz), W, 7))
    gl.append(cyl(0.12, 0.35, (math.cos(a) * (rr - 0.2), math.sin(a) * (rr - 0.2), zz - 0.2), W, 5))
g = join(gl, "BossGlanz"); flat_color(g, (0.75, 1.0, 0.55))

# ================= JUWELENBAUM (r 1.1, h 11): Stamm aus Kristall-Segmenten, Kristallkrone
random.seed(173)
r, h = 1.1, 11.0
p = []
z = 0.0
seg = 0
while z < h:
    L = min(random.uniform(1.4, 2.2), h - z + 0.3)
    p.append(cyl(r * (1 - 0.3 * z / h), L, (random.uniform(-0.1, 0.1), random.uniform(-0.1, 0.1), z + L / 2), W, 6,
                 rot=(0, 0, seg * 0.5), r2=r * (1 - 0.3 * (z + L) / h) * 0.92))
    z += L * 0.92
    seg += 1
p += roots(r, 4, 2.0, 0.6)
st = join(p, "JuwelStamm"); shade(st, lambda c, n: 0.7 + 0.3 * max(n.z, 0) + 0.15 * abs(math.sin(math.atan2(c.y, c.x) * 3)))
cz, rad = h + 0.6, 4.6
kr = join(crown(cz, rad, 6, 0.65, (0.3, 0.45)), "JuwelKrone"); shade(kr, leaf_shade(cz, rad))
gl = []
for k in range(16):
    a = k * 2.399
    d = rad * random.uniform(0.3, 1.0)
    z = cz + random.uniform(-1.0, 2.5)
    L = random.uniform(1.6, 3.2)
    tilt = 0.5 * d / rad
    gl.append(crystal(L, 0.35, (math.cos(a) * d, math.sin(a) * d, z), (math.sin(a) * -tilt, math.cos(a) * tilt, 0)))
for k in range(6):
    a = k * 1.05
    zz = random.uniform(1.0, h * 0.8)
    gl.append(crystal(1.3, 0.28, (math.cos(a) * r * 0.95, math.sin(a) * r * 0.95, zz), (math.sin(a) * -0.9, math.cos(a) * 0.9, 0)))
g = join(gl, "JuwelGlanz")
shade(g, lambda c, n: (0.45, 0.95, 1.0) if (int(c.x * 3 + c.y * 5) % 2) else (0.7, 0.45, 1.0))

# ================= MEGA-BAUM (r 5, h 55): Brettwurzeln, Lianen, Etagen-Krone, leuchtende Runen
random.seed(174)
r, h = 5.0, 55.0
p = [trunk(r, h, 12, 12, 0.9, 0.55, 0.08, 0.05)] + roots(r, 10, 13.0, 6.0) + ridges(r, h, 40, 0.05, 0.9) + branches(r, h, 8, 16.0, 0.5)
st = join(p, "MegaStamm"); shade(st, bark_shade(h))
cz, rad = h + 2.0, 17.0
cr = crown(cz, rad, 14, 0.6)
for (zz, rr) in [(h * 0.62, 11.0), (h * 0.78, 13.0)]:
    for k in range(5):
        a = k * 1.257 + zz
        cr.append(ico(rr * 0.42, (math.cos(a) * rr * 0.75, math.sin(a) * rr * 0.75, zz), W, 1, (1, 1, 0.55)))
for k in range(9):  # Lianen
    a = k * 0.7
    L = random.uniform(10, 22)
    rr = r * 1.05
    cr.append(box((0.35, 0.35, L), (math.cos(a) * rr, math.sin(a) * rr, h * 0.7 - L / 2), W))
kr = join(cr, "MegaKrone"); shade(kr, leaf_shade(cz, rad))
gl = []
for k in range(14):  # Runen
    a = k * 0.449
    zz = 3.0 + k * 2.6
    rr = r * (1 - 0.45 * zz / h) * 1.02
    gl.append(box((0.25, 1.1, 1.6), (math.cos(a) * rr, math.sin(a) * rr, zz), W, rot=(0, 0, a)))
g = join(gl, "MegaGlanz"); flat_color(g, (0.75, 0.45, 1.0))

bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(D, "..", "models", "spezial.glb"), export_format='GLB', use_selection=True,
                          export_apply=True, export_yup=True, export_vertex_color='ACTIVE')
print("OK")
