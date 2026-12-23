# Update 163 "Die Tiefe": fünf ganz verschiedene Kammern unter der Mine, dazu Tor, Hebel, Weichen, Waage und die verlorenen Zwergensachen.
# Blender (x, y, z) -> Godot (x, z, -y). Tor steht bei +Y, der Förderkorb bei -Y. Mitte (Radius 9) bleibt frei für die Rätsel. -> models/tiefe.glb
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from mathutils import Vector
D = os.path.dirname(__file__); M = os.path.join(D, "..", "models")
reset()
rn = random.Random(163)
def leucht(n, rgb, e, k):
    m = mat(n, rgb, 0.0, 0.4, emit=e); m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = k; return m
WOOD = mat("Wood", (0.5, 0.33, 0.18)); WOODD = mat("WoodDark", (0.3, 0.19, 0.1)); METAL = mat("Metal", (0.45, 0.45, 0.5), 0.8, 0.45); GOLD = mat("Gold", (1.0, 0.76, 0.25), 0.9, 0.3)
KUPFER = mat("Kupfer", (0.82, 0.45, 0.24), 0.75, 0.4); FELS = mat("Fels", (0.42, 0.4, 0.42)); FELSD = mat("FelsDunkel", (0.24, 0.23, 0.26)); FELSH = mat("FelsHell", (0.6, 0.58, 0.56))
RINDE = mat("Rinde", (0.42, 0.28, 0.17)); DARK = mat("Ink", (0.015, 0.015, 0.02)); ROT = mat("TuchRot", (0.72, 0.15, 0.12)); LAMP = leucht("Lampe Licht", (1.0, 0.8, 0.4), (1.0, 0.7, 0.3), 0.7)
MOOS = mat("Moos", (0.3, 0.5, 0.27)); WEISS = mat("Bone", (0.9, 0.86, 0.74)); LEDER = mat("Leder", (0.4, 0.22, 0.1)); BLAU = mat("TuchBlau", (0.2, 0.4, 0.75)); GRUEN = mat("TuchGruen", (0.25, 0.58, 0.3)); GELB = mat("TuchGelb", (0.95, 0.72, 0.2))
aus = []
def keep(o): aus.append(o); return o

def fels(r, loc, m, sq=(1, 1, 0.8)):
    o = ico(r, (0, 0, 0), m, 1, sq)
    for v in o.data.vertices: v.co *= rn.uniform(0.82, 1.15)
    o.location = loc; return o

def schale(ringe, n, ms, zack=0.0, eck=0.0):
    """Halle von innen: ringe [(z, r)], Farbe je Ring-Band aus ms (Liste je Band)"""
    me = bpy.data.meshes.new("s"); o = bpy.data.objects.new("s", me); bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); rows = []
    for k, (z, r) in enumerate(ringe):
        row = []
        for i in range(n):
            a = math.tau * i / n + (math.tau / n / 2 if eck == 0 and k % 2 else 0) + eck
            j = 1 + (rn.uniform(-zack, zack) if 0 < k < len(ringe) - 1 else 0)
            row.append(bm.verts.new((math.cos(a) * r * j, math.sin(a) * r * j, z + (rn.uniform(-zack, zack) * 5 if 0 < k < len(ringe) - 1 else 0))))
        rows.append(row)
    for k in range(len(rows) - 1):
        for i in range(n):
            f = bm.faces.new((rows[k][i], rows[k + 1][i], rows[k + 1][(i + 1) % n], rows[k][(i + 1) % n])); f.material_index = min(k, len(ms) - 1)
    f = bm.faces.new(rows[-1][::-1]); f.material_index = len(ms) - 1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    for m in ms: o.data.materials.append(m)
    bpy.context.view_layer.objects.active = o
    return o

def ringort(n, r, w0=0.0, frei=0.36):
    """Plätze rundum, Tor (+Y) und Korb (-Y) bleiben frei"""
    p = []
    for k in range(n):
        w = w0 + math.tau * k / n
        if abs(math.cos(w)) < frei: continue
        rr = r + rn.uniform(-0.6, 0.6); p.append((math.cos(w) * rr, math.sin(w) * rr, w))
    return p

# ================= 0 Pilzgarten: niedrige runde Höhle, Moosboden, riesige leuchtende Pilze
LILA = mat("FelsLila", (0.3, 0.2, 0.34)); LILAD = mat("FelsLilaDunkel", (0.2, 0.14, 0.27)); ERDE = mat("Erde", (0.26, 0.24, 0.2))
HUTB = leucht("GlowBlau", (0.2, 0.75, 0.85), (0.1, 0.6, 0.8), 0.45); HUTO = leucht("GlowOrange", (1.0, 0.5, 0.2), (1.0, 0.35, 0.1), 0.4); HUTP = leucht("GlowPink", (0.95, 0.4, 0.75), (0.8, 0.2, 0.6), 0.35)
STIEL = mat("PilzHaut", (0.86, 0.8, 0.7)); PUNKT = leucht("Punkt", (0.95, 1.0, 0.9), (0.8, 1.0, 0.8), 0.5)
keep(join([schale([(-0.3, 14.6), (2.6, 15.2), (5.6, 13.0), (8.0, 8.8), (9.4, 3.0)], 15, [LILA, LILAD, LILA, LILAD], 0.05), cyl(15.6, 0.6, (0, 0, -0.3), MOOS, 20)], "Halle0"))
def pilz(x, y, h, r, m, kipp=0.0):
    o = [cyl(r * 0.24, h, (x, y, h / 2), STIEL, 8, r2=r * 0.16), cyl(r * 0.36, r * 0.1, (x, y, h * 0.72), STIEL, 9, r2=r * 0.2),
         cyl(r, r * 0.3, (x, y, h + r * 0.1), m, 10, r2=r * 0.82), cyl(r * 0.82, r * 0.34, (x, y, h + r * 0.42), m, 10, r2=r * 0.3), cyl(r * 0.92, 0.06, (x, y, h - r * 0.06), STIEL, 10)]
    for k in range(5):
        w = math.tau * k / 5 + x; o.append(ico(r * 0.13, (x + math.cos(w) * r * 0.66, y + math.sin(w) * r * 0.66, h + r * 0.36), PUNKT, 1, (1, 1, 0.5)))
    return o
d = []
for k, (x, y, w) in enumerate(ringort(15, 11.9, 0.1)):
    d += pilz(x, y, (4.6, 1.5, 3.2)[k % 3], (2.1, 0.8, 1.5)[k % 3], (HUTB, HUTO, HUTP)[k % 3])
    q = w + 0.17
    d += pilz(math.cos(q) * 10.7, math.sin(q) * 10.7, 0.5, 0.32, (HUTO, HUTB, HUTP)[k % 3]) + [ico(0.6, (math.cos(q) * 13, math.sin(q) * 13, 0.1), MOOS, 1, (1.5, 1.2, 0.5))]
keep(join(d, "Deko0"))

# ================= 1 Zahnrad-Halle: achteckig, gemauert, Kupferrohre, Uhrwerk
ZIEGEL = mat("Ziegel", (0.5, 0.29, 0.21)); ZIEGELD = mat("ZiegelDunkel", (0.33, 0.19, 0.15)); BLECH = mat("Blech", (0.36, 0.37, 0.4), 0.7, 0.5)
keep(join([schale([(-0.3, 15.0), (1.4, 15.0), (6.6, 15.0), (8.0, 14.2), (10.6, 9.0)], 8, [ZIEGELD, ZIEGEL, ZIEGELD, BLECH], 0, math.pi / 8), cyl(15.6, 0.6, (0, 0, -0.3), BLECH, 8, rot=(0, 0, math.pi / 8))]
     + [box((0.12, 26, 0.03), (x, 0, 0.012), METAL) for x in (-9, -6, -3, 0, 3, 6, 9)], "Halle1"))
d = []
for k in range(8):
    w = math.tau * k / 8 + math.pi / 8
    x, y = math.cos(w) * 14.2, math.sin(w) * 14.2
    d += [box((0.9, 0.9, 8), (x, y, 4), METAL, 0.06, rot=(0, 0, w)), box((1.2, 1.2, 0.5), (x, y, 0.25), KUPFER, 0.05, rot=(0, 0, w)), box((1.2, 1.2, 0.4), (x, y, 7.4), KUPFER, 0.05, rot=(0, 0, w))]
for s in (-1, 1):
    d += [cyl(0.34, 17, (s * 12.6, 0, 6.6), KUPFER, 9, rot=(math.pi / 2, 0, 0)), cyl(0.22, 14, (s * 13.0, 0, 5.7), METAL, 8, rot=(math.pi / 2, 0, 0))]
    for y in (-5.4, 0, 5.4): d += [cyl(0.44, 0.3, (s * 12.6, y, 6.6), GOLD, 9, rot=(math.pi / 2, 0, 0))]
    d += [cyl(1.3, 3.4, (s * 11.6, -5.6, 1.7), KUPFER, 12), cyl(1.3, 0.9, (s * 11.6, -5.6, 3.85), KUPFER, 12, r2=0.3), cyl(0.2, 3.0, (s * 11.6, -5.6, 5.4), KUPFER, 8), cyl(1.36, 0.16, (s * 11.6, -5.6, 1.0), GOLD, 12), cyl(1.36, 0.16, (s * 11.6, -5.6, 2.6), GOLD, 12),
          cyl(0.5, 0.2, (s * 10.3, -5.6, 2.0), WEISS, 12, rot=(0, math.pi / 2, 0)), box((0.05, 0.06, 0.4), (s * 10.17, -5.6, 2.12), ROT, rot=(0.6, 0, 0))]
    d += [box((1.6, 2.6, 0.9), (s * 11.4, 6.0, 0.45), WOOD, 0.04), cyl(0.5, 0.4, (s * 11.4, 5.6, 1.1), METAL, 8), cyl(0.3, 0.5, (s * 11.2, 6.6, 1.15), GOLD, 8)]
keep(join(d, "Deko1"))
def zahnrad(n, r, dick, z, m, nabe):
    o = [cyl(r * 0.88, dick, (0, 0, 0), m, 20), cyl(r * 0.62, dick * 1.12, (0, 0, 0), WOODD, 16), cyl(r * 0.2, dick * 1.7, (0, 0, 0), nabe, 10)]
    for k in range(4): o.append(box((r * 1.3, r * 0.14, dick * 1.3), (0, 0, 0), m, 0.02, rot=(0, 0, math.pi * k / 4)))
    for k in range(z):
        w = math.tau * k / z; o.append(box((r * 0.2, r * 0.17, dick), (math.cos(w) * r * 0.95, math.sin(w) * r * 0.95, 0), m, 0.03, rot=(0, 0, w)))
    return keep(join(o, n))
zahnrad("Zahnrad", 1.0, 0.16, 14, KUPFER, GOLD); zahnrad("ZahnradDunkel", 1.0, 0.16, 14, METAL, KUPFER)

# ================= 2 Eishöhle: hell, zackig, Zapfen, gefrorener Wasserfall, Fässer im Eisblock
EIS = mat("KristallEis", (0.62, 0.85, 0.95), 0.0, 0.15); EISH = mat("PunktEis", (0.86, 0.96, 1.0), 0.0, 0.2); EISW = mat("FelsEis", (0.48, 0.68, 0.82)); SCHNEE = mat("Papier", (0.92, 0.96, 1.0))
keep(join([schale([(-0.3, 14.2), (1.8, 15.6), (5.0, 14.6), (8.6, 10.6), (11.6, 3.4)], 13, [SCHNEE, EISW, EISH, EISW], 0.09), cyl(15.6, 0.6, (0, 0, -0.3), SCHNEE, 20), cyl(6.5, 0.05, (0, 0, 0.01), EISH, 11)], "Halle2"))
d = []
for k, (x, y, w) in enumerate(ringort(18, 12.6, 0.05)):
    h = rn.uniform(1.4, 4.2); d += [cyl(0.55, h, (x, y, h / 2), (EIS, EISH)[k % 2], 6, rot=(rn.uniform(-0.2, 0.2), rn.uniform(-0.2, 0.2), 0), r2=0.05), cyl(0.3, h * 0.6, (x + 0.5, y + 0.3, h * 0.3), EISH, 6, r2=0.03), fels(0.8, (x * 1.05, y * 1.05, 0.1), SCHNEE, (1.3, 1.2, 0.5))]
for k in range(30):
    w = rn.uniform(0, math.tau); r = rn.uniform(4.5, 12.5); h = rn.uniform(0.9, 2.6); top = 11.2 - 6.0 * (r / 14) ** 2
    d.append(cyl(0.05, h, (math.cos(w) * r, math.sin(w) * r, top - h / 2), (EIS, EISH)[k % 2], 6, r2=0.3))
for k in range(9):  # gefrorener Wasserfall links
    d.append(cyl(0.42, 7.5 - abs(k - 4) * 0.5, (-13.0 + abs(k - 4) * 0.12, -2.4 + k * 0.6, 3.6), (EIS, EISH, EIS)[k % 3], 7, rot=(0, 0.05, 0), r2=0.3))
for x, y, m in ((12.0, 2.6, ROT), (11.7, -3.4, GELB)):  # Eisblock mit gefrorenem Bierfass: man sieht es durch die Ecken schauen
    d += [box((2.0, 2.0, 1.9), (x, y, 0.95), EIS, 0.12, rot=(0, 0, 0.25)), cyl(0.7, 2.24, (x, y, 1.0), WOOD, 10, rot=(math.pi / 2, 0, 0.25)), cyl(0.73, 0.2, (x, y, 1.0), m, 10, rot=(math.pi / 2, 0, 0.25)), fels(0.5, (x, y, 1.95), SCHNEE, (1.8, 1.8, 0.4))]
keep(join(d, "Deko2"))

# ================= 3 Kristall-Dom: hoch und schmal, dunkler Fels, mannshohe bunte Kristalle
NACHT = mat("FelsNacht", (0.15, 0.13, 0.22)); NACHT2 = mat("FelsNacht2", (0.22, 0.17, 0.32))
KV = leucht("KristallViolett", (0.62, 0.35, 1.0), (0.4, 0.15, 0.9), 0.4); KP = leucht("KristallPink", (1.0, 0.45, 0.75), (0.9, 0.2, 0.5), 0.35); KC = leucht("KristallCyan", (0.35, 0.9, 1.0), (0.1, 0.7, 0.9), 0.35)
keep(join([schale([(-0.3, 14.4), (3.0, 14.8), (8.0, 12.4), (13.0, 8.4), (17.0, 2.4)], 11, [NACHT, NACHT2, NACHT, NACHT2], 0.07), cyl(15.6, 0.6, (0, 0, -0.3), NACHT2, 20)], "Halle3"))
d = []
for k, (x, y, w) in enumerate(ringort(13, 12.3, 0.2)):
    m = (KV, KC, KP)[k % 3]
    for q in range(5):
        h = (4.8, 3.0, 2.2, 1.6, 1.1)[q] * rn.uniform(0.8, 1.15) * (1.0 if k % 2 else 0.7); a, b = rn.uniform(-0.45, 0.45) * min(q, 1), rn.uniform(-0.45, 0.45) * min(q, 1)
        px, py = x + rn.uniform(-0.8, 0.8) * min(q, 1), y + rn.uniform(-0.8, 0.8) * min(q, 1); r = 0.16 + h * 0.09
        o = cyl(r, h * 0.76, (0, 0, h * 0.38), m, 6); s = cyl(r, h * 0.24, (0, 0, h * 0.88), m, 6, r2=0.02)
        for t in (o, s):
            t.data.transform(Matrix.Translation(t.location)); t.location = (px, py, 0); t.rotation_euler = (a, b, 0)
        d += [o, s]
    d.append(fels(1.1, (x * 1.04, y * 1.04, 0.0), NACHT, (1.4, 1.3, 0.5)))
for k in range(12):  # Kristalle hängen auch von der Decke
    w = math.tau * k / 12; r = rn.uniform(3.5, 8.0); h = rn.uniform(1.5, 3.0); d.append(cyl(0.04, h, (math.cos(w) * r, math.sin(w) * r, 14.8 - r * 0.62 - h / 2), (KC, KV, KP)[k % 3], 6, r2=0.42))
keep(join(d, "Deko3"))

# ================= 4 Festsaal der Zwerge: Säulen, lange Tische, Fässerwand, Banner, Thron
PLATTE = mat("SteinPlatte", (0.5, 0.45, 0.38)); PLATTED = mat("SteinPlatteDunkel", (0.36, 0.31, 0.27)); WAND = mat("SteinWand", (0.42, 0.35, 0.3))
bo = [cyl(15.6, 0.6, (0, 0, -0.3), PLATTE, 24)]
for x in range(-6, 7):
    for y in range(-6, 7):
        if (x + y) % 2 and (x * x + y * y) * 4 < 180: bo.append(box((1.92, 1.92, 0.03), (x * 2, y * 2, 0.005), PLATTED))
keep(join([schale([(-0.3, 15.0), (1.0, 15.0), (7.0, 15.0), (9.6, 11.6), (11.0, 5.0)], 12, [PLATTED, WAND, PLATTED, WOODD], 0, math.pi / 12)] + bo, "Halle4"))
d = []
for k in range(8):
    w = math.tau * k / 8 + math.pi / 8
    x, y = math.cos(w) * 11.6, math.sin(w) * 11.6
    d += [cyl(0.85, 0.5, (x, y, 0.25), PLATTED, 8), cyl(0.55, 7.6, (x, y, 4.2), WAND, 8), cyl(0.62, 0.25, (x, y, 1.6), GOLD, 8), cyl(0.62, 0.25, (x, y, 6.4), GOLD, 8), cyl(0.6, 0.7, (x, y, 8.0), PLATTED, 8, r2=1.1)]
    b = (x * 1.17, y * 1.17)
    if k % 2: d += [box((0.1, 1.5, 3.6), (b[0], b[1], 4.6), (ROT, BLAU)[k // 2 % 2], rot=(0, 0, w)), box((0.14, 1.7, 0.16), (b[0], b[1], 6.45), GOLD, rot=(0, 0, w))]
for s in (-1, 1):  # Tisch mit Bänken, Krügen und Tellern an beiden Seiten
    x = s * 11.7
    d += [box((1.5, 6.4, 0.16), (x, 0, 1.0), WOOD, 0.03)] + [box((1.1, 0.24, 0.94), (x, y, 0.47), WOODD, 0.03) for y in (-2.5, 2.5)] + [box((0.5, 6.0, 0.12), (x - s * 1.2, 0, 0.55), WOOD, 0.03)] + [box((0.4, 0.2, 0.5), (x - s * 1.2, y, 0.25), WOODD) for y in (-2.3, 2.3)]
    for y in (-2.5, -1.2, 0.2, 1.5, 2.6): d += [cyl(0.15, 0.32, (x - s * 0.3, y, 1.24), WOOD, 8), cyl(0.16, 0.05, (x - s * 0.3, y, 1.16), GOLD, 8), cyl(0.13, 0.08, (x - s * 0.3, y, 1.42), WEISS, 7), cyl(0.24, 0.04, (x + s * 0.25, y + 0.3, 1.1), METAL, 9)]
    for y, z in ((5.3, 0.8), (6.9, 0.8), (6.1, 2.15)): d += [cyl(0.78, 1.5, (s * 10.9, y, z), WOOD, 11, rot=(0, math.pi / 2, 0)), cyl(0.81, 0.12, (s * 10.6, y, z), METAL, 11, rot=(0, math.pi / 2, 0)), cyl(0.81, 0.12, (s * 11.2, y, z), METAL, 11, rot=(0, math.pi / 2, 0)), cyl(0.08, 0.3, (s * 10.05, y, z - 0.3), GOLD, 6, rot=(0, math.pi / 2, 0))]
kr = [box((0.3, 1.12, 0.16), (math.cos(math.tau * k / 14) * 2.3, math.sin(math.tau * k / 14) * 2.3, 8.0), WOODD, rot=(0, 0, math.tau * k / 14)) for k in range(14)] + [box((4.4, 0.14, 0.12), (0, 0, 8.0), WOODD, rot=(0, 0, q)) for q in (0, 1.571)] + [cyl(0.05, 2.6, (0, 0, 9.3), METAL, 6)]  # Kronleuchter-Rad
for k in range(8): kr += [cyl(0.1, 0.4, (math.cos(math.tau * k / 8) * 2.25, math.sin(math.tau * k / 8) * 2.25, 8.27), WEISS, 6), ico(0.12, (math.cos(math.tau * k / 8) * 2.25, math.sin(math.tau * k / 8) * 2.25, 8.58), LAMP, 1, (0.8, 0.8, 1.4))]
keep(join(d + kr, "Deko4"))

# ================= Tor: Portal mit dunklem Gang, Schiebetor aus Stein mit Goldbart-Gesicht
p = [box((5.6, 3.2, 0.2), (0, 1.4, 5.4), FELSD, 0.05), box((4.0, 0.1, 5.2), (0, 2.9, 2.6), DARK)]
for s in (-1, 1): p += [box((1.1, 3.4, 5.6), (s * 2.55, 1.3, 2.8), FELS, 0.08), box((1.3, 0.7, 0.6), (s * 2.55, -0.45, 0.3), FELSD, 0.05), box((0.3, 0.12, 4.0), (s * 2.55, -0.45, 2.7), GOLD, 0.02), cyl(0.16, 0.3, (s * 2.55, -0.6, 4.6), LAMP, 7), cyl(0.24, 0.14, (s * 2.55, -0.6, 4.83), METAL, 7, r2=0.08)]
p += [box((6.4, 1.3, 1.5), (0, 0.25, 6.0), FELS, 0.1), box((6.8, 1.5, 0.35), (0, 0.25, 6.9), FELSD, 0.06), box((6.1, 0.1, 1.15), (0, -0.43, 6.0), FELSD, 0.03)]
for y in range(6): p.append(box((1.8, 0.22, 0.1), (0, 2.6 - y * 0.62, 0.05), WOODD))
p += [box((0.08, 3.8, 0.12), (s * 0.55, 1.1, 0.14), METAL) for s in (-1, 1)]
keep(join(p, "TorRahmen"))
t = [box((4.1, 0.45, 5.3), (0, 0, 2.65), FELSH, 0.06), box((3.5, 0.1, 0.4), (0, -0.25, 0.5), GOLD, 0.03), box((3.5, 0.1, 0.4), (0, -0.25, 4.9), GOLD, 0.03)]
t += [box((0.5, 0.2, 0.7), (0, -0.32, 3.0), FELS, 0.08), box((1.9, 0.18, 0.28), (0, -0.28, 3.72), GOLD, 0.05)] + [ico(0.2, (s * 0.55, -0.24, 3.32), DARK, 1) for s in (-1, 1)] + [ico(0.09, (s * 0.55, -0.4, 3.32), LAMP, 1) for s in (-1, 1)]
for k in range(7): t.append(box((0.34, 0.16, 1.7 - abs(k - 3) * 0.26), ((k - 3) * 0.36, -0.28, 1.85 + abs(k - 3) * 0.12), GOLD, 0.05))
keep(join(t, "TorStein"))

# ================= Hebel, Tafel-Zeichen, Weiche, Prellbock, Platte, Kristallhaufen, Waage
keep(join([box((1.0, 0.9, 0.3), (0, 0, 0.15), FELS, 0.05), box((0.7, 0.5, 0.3), (0, 0, 0.42), METAL, 0.04), box((0.1, 0.44, 0.06), (0.14, 0, 0.6), GOLD), box((0.1, 0.44, 0.06), (-0.14, 0, 0.6), GOLD),
           box((0.14, 0.14, 1.5), (0, 0.42, 0.9), WOODD, 0.02), box((0.86, 0.1, 0.86), (0, 0.4, 1.95), WOOD, 0.04), box((0.94, 0.12, 0.08), (0, 0.4, 2.4), METAL)], "HebelFuss"))
keep(join([cyl(0.05, 1.05, (0, 0, 0.52), METAL, 7), ico(0.17, (0, 0, 1.1), ROT, 1), cyl(0.12, 0.2, (0, 0, 0), GOLD, 8, rot=(0, math.pi / 2, 0))], "HebelStange"))
def zeichen(n, m, teile):  # Schild 0,8 m, Vorderseite -Y (Godot +Z)
    keep(join([cyl(0.42, 0.1, (0, 0, 0), m, 8, rot=(math.pi / 2, 0, math.pi / 8 * 0)), cyl(0.36, 0.13, (0, 0, 0), WEISS, 8, rot=(math.pi / 2, 0, 0))] + teile, n))
zeichen("Zeichen0", ROT, [box((0.07, 0.1, 0.5), (-0.04, -0.06, 0), WOODD, rot=(0, 0.3, 0)), prism([(0.0, 0.2), (0.24, 0.26), (0.26, -0.02), (0.02, 0.04)], 0.1, (0, -0.06, 0), ROT, 0, 'XZ')])
zeichen("Zeichen1", GELB, [prism([(-0.24, -0.16), (0.24, -0.16), (0.27, 0.18), (0.12, 0.02), (0, 0.24), (-0.12, 0.02), (-0.27, 0.18)], 0.1, (0, -0.06, 0), GELB, 0, 'XZ')])
zeichen("Zeichen2", BLAU, [box((0.26, 0.1, 0.36), (-0.04, -0.06, -0.02), BLAU, 0.02), box((0.12, 0.1, 0.06), (0.14, -0.06, 0.08), BLAU), box((0.12, 0.1, 0.06), (0.14, -0.06, -0.1), BLAU), box((0.06, 0.1, 0.22), (0.2, -0.06, -0.01), BLAU), box((0.3, 0.11, 0.08), (-0.04, -0.06, 0.18), FELSH)])
zeichen("Zeichen3", GRUEN, [prism([(-0.05, 0.0), (0.08, 0.13), (0.22, 0.05), (0.27, -0.02), (0.18, -0.1), (0.06, -0.12), (-0.05, -0.03), (-0.25, -0.16), (-0.2, 0.0), (-0.25, 0.14)], 0.1, (0, -0.06, 0), GRUEN, 0, 'XZ')])
zeichen("ZeichenLos", METAL, [prism([(-0.24, 0.08), (0.0, 0.08), (0.0, 0.22), (0.27, 0.0), (0.0, -0.22), (0.0, -0.08), (-0.24, -0.08)], 0.1, (0, -0.06, 0), ROT, 0, 'XZ')])
keep(join([ico(0.17, (0, 0, 0), LAMP, 1), cyl(0.2, 0.08, (0, 0.06, 0), METAL, 8, rot=(math.pi / 2, 0, 0))], "LampeAn")); keep(join([ico(0.15, (0, 0, 0), FELSD, 1), cyl(0.2, 0.08, (0, 0.06, 0), METAL, 8, rot=(math.pi / 2, 0, 0))], "LampeAus"))
keep(join([prism([(-0.16, -0.7), (-0.16, 0.35), (-0.42, 0.35), (0, 1.0), (0.42, 0.35), (0.16, 0.35), (0.16, -0.7)], 0.1, (0, 0, 0.2), GELB, 0.02, 'XY'), cyl(0.3, 0.24, (0, 0, 0.1), METAL, 8)], "Weiche"))
keep(join([box((2.0, 0.3, 0.4), (0, 0, 0.8), ROT, 0.05)] + [box((0.24, 1.0, 0.24), (s * 0.7, 0.45, 0.45), WOODD, 0.03, rot=(0.7, 0, 0)) for s in (-1, 1)] + [box((0.24, 0.24, 1.1), (s * 0.7, 0, 0.55), WOODD, 0.03) for s in (-1, 1)] + [box((0.3, 0.32, 0.42), (x, 0, 0.8), WEISS, 0.03) for x in (-0.5, 0.5)], "Prellbock"))
keep(join([box((2.6, 2.6, 0.16), (0, 0, 0.08), FELSD, 0.03), box((2.2, 2.2, 0.1), (0, 0, 0.18), GOLD, 0.03), box((0.9, 0.14, 0.03), (0, 0, 0.24), FELSD, rot=(0, 0, 0.785)), box((0.9, 0.14, 0.03), (0, 0, 0.24), FELSD, rot=(0, 0, -0.785))], "Druckplatte"))
hk = [fels(0.8, (0, 0, 0.1), FELS, (1.2, 1.1, 0.5))]
for k in range(9):
    w = math.tau * k / 9; r = 0.45 if k else 0; o = cyl(0.17, rn.uniform(0.8, 1.5), (math.cos(w) * r, math.sin(w) * r, 0.55), (KC, KV)[k % 2], 6, rot=(-math.sin(w) * 0.35, math.cos(w) * 0.35, 0), r2=0.02); hk.append(o)
keep(join(hk, "KristallHaufen"))
keep(join([cyl(0.9, 0.3, (0, 0, 0.15), FELS, 9), box((0.4, 0.34, 4.6), (0, 0.2, 2.4), WOODD, 0.04), cyl(1.6, 0.18, (0, 0.02, 4.4), WEISS, 20, rot=(math.pi / 2, 0, 0)), cyl(1.74, 0.14, (0, 0.08, 4.4), KUPFER, 20, rot=(math.pi / 2, 0, 0)), box((3.4, 0.2, 0.3), (0, -0.12, 3.55), KUPFER, 0.04), cyl(0.2, 0.3, (0, -0.1, 4.4), GOLD, 9, rot=(math.pi / 2, 0, 0)),
           box((0.1, 0.1, 1.9), (0, -0.2, 2.6), METAL)]
     + [box((0.07, 0.06, 0.26), (math.sin(math.radians(-80 + 160 * k / 10)) * 1.32, -0.1, 4.4 + math.cos(math.radians(-80 + 160 * k / 10)) * 1.32), DARK, rot=(0, math.radians(-80 + 160 * k / 10), 0)) for k in range(11)], "WaageUhr"))
keep(join([box((0.09, 0.07, 1.25), (0, 0, 0.55), ROT, 0.01, taper=(0.3, 1)), cyl(0.12, 0.12, (0, 0, 0), ROT, 8, rot=(math.pi / 2, 0, 0))], "WaageZeiger"))
keep(join([prism([(0, 1.2), (-0.2, 1.62), (0.2, 1.62)], 0.16, (0, 0, 0), GRUEN, 0, 'XZ'), prism([(-0.05, 0.95), (0.05, 0.95), (0.05, 1.3), (-0.05, 1.3)], 0.1, (0, 0, 0), GRUEN, 0, 'XZ')], "WaageMarke"))
keep(join([cyl(1.0, 0.16, (0, 0, 0), KUPFER, 14, r2=1.15), cyl(0.95, 0.06, (0, 0, 0.09), METAL, 14)] + [cyl(0.03, 1.7, (math.cos(w) * 0.55, math.sin(w) * 0.55, 0.85), METAL, 5, rot=(-math.sin(w) * 0.62, math.cos(w) * -0.62 * -1 * -1, 0)) for w in (0.5, 2.6, 4.7)], "WaageSchale"))
keep(join([cyl(0.5, 0.5, (0, 0, 0.25), FELSH, 8, r2=0.42), cyl(0.44, 0.1, (0, 0, 0.52), FELS, 8), cyl(0.16, 0.05, (0, 0, 0.66), METAL, 8), cyl(0.2, 0.08, (0, 0, 0.6), METAL, 8)], "Gewicht"))
# Förderkorb-Käfig, Fundregal, Schutt
keep(join([box((3.0, 2.4, 0.16), (0, 0, 0.08), WOOD, 0.03), box((3.0, 2.4, 0.16), (0, 0, 3.4), WOODD, 0.03), cyl(0.08, 6, (0, 0, 6.4), METAL, 6)] + [box((0.16, 0.16, 3.3), (x, y, 1.7), METAL, 0.02) for x in (-1.4, 1.4) for y in (-1.1, 1.1)]
     + [box((0.06, 2.2, 0.08), (s * 1.4, 0, z), METAL) for s in (-1, 1) for z in (0.8, 1.5)] + [box((2.8, 0.06, 0.08), (0, -1.1, z), METAL) for z in (0.8, 1.5)] + [cyl(0.14, 0.3, (0.9, 0.9, 3.05), LAMP, 7)], "TiefKorb"))
r = [box((4.4, 0.7, 0.14), (0, 0, z), WOOD, 0.02) for z in (0.5, 1.5, 2.5)] + [box((0.16, 0.7, 2.9), (x, 0, 1.45), WOODD, 0.02) for x in (-2.2, 0, 2.2)] + [box((4.6, 0.1, 0.5), (0, -0.3, 2.95), WOODD, 0.03), box((4.4, 0.06, 2.4), (0, 0.33, 1.3), WOODD)]
r += [cyl(0.1, 0.12, (x, -0.38, 2.95), GOLD, 7, rot=(math.pi / 2, 0, 0)) for x in (-1.9, 1.9)]
keep(join(r, "FundRegal"))

# ================= Zehn verlorene Zwergensachen (0,5 bis 0,7 m, stehen auf z = 0)
KETTE = METAL; HAUT = mat("Haut", (0.93, 0.72, 0.58)); FELL = mat("Fell", (0.55, 0.36, 0.2))
keep(join([cyl(0.045, 0.5, (0, 0, 0.32), METAL, 7, rot=(0.25, 0, 0)), ico(0.17, (0, 0.1, 0.62), METAL, 1, (0.9, 0.45, 1.2)), fels(0.2, (0, 0, 0.03), FELS)], "Zfund_loeffel"))
keep(join([cyl(0.3, 0.12, (0, 0, 0.1), METAL, 9), ico(0.28, (0, 0, 0.16), METAL, 1, (1, 1, 0.9)), cyl(0.31, 0.05, (0, 0, 0.16), GOLD, 9)] + [cyl(0.07, 0.34, (s * 0.32, 0, 0.36), WEISS, 6, rot=(0, s * 0.5, 0), r2=0.01) for s in (-1, 1)], "Zfund_helm"))
keep(join([box((0.6, 0.08, 0.16), (0, 0, 0.45), GOLD, 0.03)] + [box((0.045, 0.06, 0.34), (-0.26 + k * 0.087, 0, 0.22), GOLD) for k in range(7)] + [ico(0.06, (0, -0.04, 0.46), ROT, 1)], "Zfund_kamm"))
keep(join([cyl(0.22, 0.44, (0, 0, 0.24), WOOD, 9), cyl(0.235, 0.05, (0, 0, 0.1), GOLD, 9), cyl(0.235, 0.05, (0, 0, 0.38), GOLD, 9), box((0.08, 0.08, 0.3), (0.34, 0, 0.26), WOODD, 0.02), box((0.14, 0.08, 0.07), (0.27, 0, 0.4), WOODD), box((0.14, 0.08, 0.07), (0.27, 0, 0.13), WOODD), ico(0.2, (0, 0, 0.47), WEISS, 1, (1, 1, 0.5))], "Zfund_krug"))
keep(join([box((0.24, 0.5, 0.16), (0, 0.06, 0.1), LEDER, 0.05), cyl(0.14, 0.4, (0, -0.1, 0.34), LEDER, 8), cyl(0.17, 0.09, (0, -0.1, 0.52), FELL, 8), box((0.28, 0.54, 0.05), (0, 0.06, 0.025), DARK), box((0.27, 0.06, 0.12), (0, 0.02, 0.17), GOLD)], "Zfund_stiefel"))
keep(join([cyl(0.24, 0.16, (0, 0, 0.32), GOLD, 12, rot=(math.pi / 2, 0, 0)), cyl(0.2, 0.18, (0, 0, 0.32), WEISS, 12, rot=(math.pi / 2, 0, 0)), box((0.03, 0.2, 0.15), (0, 0, 0.38), DARK), box((0.1, 0.2, 0.03), (0.04, 0, 0.32), DARK)] + [ico(0.1, (s * 0.15, 0, 0.58), METAL, 1, (1, 1, 0.7)) for s in (-1, 1)] + [cyl(0.03, 0.18, (s * 0.15, 0, 0.09), GOLD, 5) for s in (-1, 1)], "Zfund_wecker"))
keep(join([ico(0.2, (0, 0, 0.2), FELL, 1), ico(0.17, (0, -0.01, 0.46), FELL, 1), ico(0.08, (0, -0.15, 0.43), HAUT, 1), box((0.24, 0.1, 0.24), (0, -0.16, 0.24), ROT, 0.04)] + [ico(0.07, (s * 0.13, 0, 0.6), FELL, 1) for s in (-1, 1)] + [ico(0.09, (s * 0.18, -0.13, 0.09), FELL, 1) for s in (-1, 1)] + [ico(0.026, (s * 0.06, -0.16, 0.51), DARK, 1) for s in (-1, 1)], "Zfund_teddy"))
keep(join([cyl(0.26, 0.14, (0, 0, 0.13), GOLD, 10)] + [cyl(0.07, 0.22, (math.cos(math.tau * k / 6) * 0.22, math.sin(math.tau * k / 6) * 0.22, 0.28), GOLD, 5, r2=0.01) for k in range(6)] + [ico(0.05, (math.cos(math.tau * k / 6) * 0.26, math.sin(math.tau * k / 6) * 0.26, 0.13), (ROT, KC)[k % 2], 1) for k in range(6)], "Zfund_krone"))
keep(join([cyl(0.17, 0.3, (0, 0, 0.26), LAMP, 7), cyl(0.21, 0.07, (0, 0, 0.08), METAL, 7), cyl(0.21, 0.14, (0, 0, 0.47), METAL, 7, r2=0.08), box((0.24, 0.03, 0.03), (0, 0, 0.66), METAL)] + [box((0.03, 0.03, 0.16), (s * 0.11, 0, 0.6), METAL) for s in (-1, 1)] + [box((0.03, 0.03, 0.32), (x, y, 0.26), METAL) for x, y in ((0.17, 0), (-0.17, 0), (0, 0.17), (0, -0.17))], "Zfund_laterne"))
keep(join([box((0.2, 0.18, 0.4), (0, 0, 0.36), GRUEN, 0.05), box((0.2, 0.4, 0.17), (0, -0.12, 0.1), GRUEN, 0.05), box((0.22, 0.2, 0.08), (0, 0, 0.54), ROT, 0.03), box((0.21, 0.19, 0.06), (0, 0, 0.42), WEISS), box((0.21, 0.19, 0.06), (0, 0, 0.3), WEISS), ico(0.06, (0.05, -0.33, 0.12), HAUT, 1)], "Zfund_socke"))
export(os.path.join(M, "tiefe.glb"), aus)
print("ok tiefe", len(aus), sum(len(o.data.polygons) for o in aus))
if "--bild" in sys.argv:  # Kontrollbild: je Kammer ein Blick vom Korb zum Tor
    sc = bpy.context.scene; ziel = sys.argv[sys.argv.index("--bild") + 1]
    cam = bpy.data.objects.new("K", bpy.data.cameras.new("K")); sc.collection.objects.link(cam); cam.data.lens = 18; sc.camera = cam
    for i in range(5):
        li = bpy.data.lights.new("p%d" % i, "POINT"); li.energy = 900; li.shadow_soft_size = 1; lo = bpy.data.objects.new("p%d" % i, li); sc.collection.objects.link(lo); lo.location = (math.cos(i * 1.256) * 7, math.sin(i * 1.256) * 7, 5)
    na = {o.name: o for o in aus}; na["TorRahmen"].location = na["TorStein"].location = (0, 12.0, 0); na["TorStein"].location.y = 12.1
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.cycles.device = 'CPU'; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = 640, 360
    sc.world = bpy.data.worlds.new("W"); sc.world.use_nodes = True; sc.world.node_tree.nodes["Background"].inputs[1].default_value = 0.6
    for k in range(5):
        for o in aus: o.hide_render = o.name not in ("Halle%d" % k, "Deko%d" % k, "TorRahmen", "TorStein")
        cam.location = (2.5, -10.5, 3.0); cam.rotation_euler = (Vector((0, 8, 2.8)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = ziel + "/halle%d.png" % k; bpy.ops.render.render(write_still=True)
    for k, o in enumerate([q for q in aus if not q.name.startswith(("Halle", "Deko", "Tor"))]):
        o.hide_render = False; o.location = ((k % 9) * 3.6 - 14.4, 0, -(k // 9) * 4.0)
    for o in aus: o.hide_render = o.name.startswith(("Halle", "Deko", "Tor"))
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = 34; cam.location = (0, -40, -3); cam.rotation_euler = (math.pi / 2, 0, 0); sc.render.resolution_x, sc.render.resolution_y = 1500, 750
    sc.render.filepath = ziel + "/teile.png"; bpy.ops.render.render(write_still=True)
