# Update 127 "Spaete Zonen mit eigenem Gesicht": Landschafts-Modelle fuer die spaeten Zonen.
# Bambus-Schlucht: SchluchtFels (Fels-Plateau mit Treppe), Haengebruecke, Bach.
# Wolkenwald (Nebelwald): Moosstamm (liegender Riesenstamm), Lianenbogen.
# Mangroven-Ufer: Stelzwurzel (Mangroven-Busch), Tuempel (Wasser mit Schlammrand), Treibstamm, UferFrosch.
# Leuchtpilz-Wald: Riesenpilz, Sprungpilz (Kappe einzeln: SprungKappe), PilzGruppe.
# Kristall-Hain: KristallGruppe, KristallSplitter.
# ZonenTor: zwei Pfosten, Querbalken, Schild (Name kommt als Label im Spiel drauf).
# Blender: z oben, Front +Y (Godot -Z). Ursprung unten Mitte. -> models/zonen.glb
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(127)
M = os.path.join(os.path.dirname(__file__), "..", "models")

ROCK = mat("StoneCliff", (0.52, 0.5, 0.46)); ROCKD = mat("StoneCliffDark", (0.38, 0.36, 0.34)); MOSS = mat("MossCliff", (0.34, 0.5, 0.22))
WL = mat("WoodLight", (0.72, 0.52, 0.32)); WD = mat("WoodDark", (0.44, 0.28, 0.16)); ROPE = mat("Seil", (0.78, 0.68, 0.45))
SIGN = mat("WoodSign", (0.8, 0.62, 0.38)); WATER = mat("WaterBach", (0.3, 0.55, 0.7))
BARK = mat("MoosRinde", (0.36, 0.3, 0.24)); BARKD = mat("MoosRindeDunkel", (0.26, 0.21, 0.17)); MOSS2 = mat("MossDeep", (0.3, 0.52, 0.24))
VINE = mat("LeafVine", (0.3, 0.55, 0.22)); SHELF = mat("Baumpilz", (0.85, 0.7, 0.45))
ROOT = mat("MangroveWood", (0.45, 0.36, 0.25)); MLEAF = mat("LeafMangrove", (0.28, 0.5, 0.26)); MUD = mat("Schlamm", (0.36, 0.28, 0.18))
POND = mat("WaterTuempel", (0.25, 0.45, 0.4)); LILY = mat("LeafLily", (0.35, 0.65, 0.3)); FROG = mat("FroschGruen", (0.4, 0.72, 0.25))
EYE = mat("Schwarz", (0.05, 0.05, 0.06)); BELLY = mat("FroschBauch", (0.9, 0.86, 0.6))
STEM = mat("PilzStiel", (0.9, 0.86, 0.76)); CAP = mat("PilzKappe", (0.42, 0.32, 0.72)); CAPB = mat("SprungKappeMat", (0.25, 0.55, 0.85))
GLOW = mat("PilzGlow", (0.55, 0.95, 1.0), emit=(0.4, 0.9, 1.0)); GILL = mat("PilzLamelle", (0.7, 0.62, 0.8))
KR1 = mat("KristallHell", (0.7, 0.92, 1.0), 0.3, 0.1, emit=(0.25, 0.45, 0.6)); KR2 = mat("KristallRosa", (1.0, 0.72, 0.92), 0.3, 0.1, emit=(0.5, 0.25, 0.45))
KR3 = mat("KristallLila", (0.72, 0.6, 1.0), 0.3, 0.1, emit=(0.35, 0.25, 0.6)); KSTONE = mat("StoneKristall", (0.45, 0.45, 0.52))
out = []


def rock_block(sx, sy, sz, loc, m, rot=0.0):
    """facettierter Fels: Box mit schraegen Seiten und gezackter Oberkante"""
    o = box((sx, sy, sz), loc, m, 0.12, rot=(0, 0, rot), taper=(0.82, 0.85))
    return o


# ---- SchluchtFels: Plateau 6 x 6 m, 4 m hoch, Treppe an der -X Seite (6.5 m lang, 2 m breit)
H = 4.0
f = [rock_block(6.2, 6.4, H, (0, 0, H / 2), ROCK)]
for (x, y, s) in [(2.6, 2.7, 1.6), (-2.4, 2.8, 1.3), (2.8, -2.5, 1.4), (0.5, -3.0, 1.2), (1.0, 3.0, 1.1)]:
    f.append(rock_block(s, s * 0.9, H * random.uniform(0.55, 0.9), (x, y, H * 0.3), ROCKD, random.uniform(0, 1)))
f.append(box((6.0, 6.2, 0.18), (0, 0, H + 0.02), MOSS, 0.05))
for i in range(8):  # Stufen
    t = (i + 0.5) / 8
    hh = H * (i + 1) / 8
    f.append(box((6.5 / 8 + 0.02, 2.0, hh), (-3.0 - 6.5 * (1 - t), 0, hh / 2), ROCK if i % 2 else ROCKD, 0.03))
for sy in (-1, 1):  # Wangen an der Treppe
    f.append(box((6.5, 0.4, 0.9), (-6.25, sy * 1.2, 0.45), ROCKD, 0.08, taper=(0.3, 1.0)))
out.append(join(f, "SchluchtFels"))

# ---- Haengebruecke: 10 m von x=-5 bis 5, Bretter, zwei Seile, vier Pfosten. Ursprung in der Mitte auf Brett-Hoehe.
b = []
n = 16
for i in range(n):
    x = -5 + (i + 0.5) * 10 / n
    sag = -0.12 * (1 - (x / 5) ** 2)
    b.append(box((10 / n - 0.08, 1.5, 0.08), (x, 0, sag - 0.04), WL if i % 2 else WD, 0.01, rot=(random.uniform(-0.04, 0.04), 0, 0)))
for sy in (-1, 1):
    for k in range(10):
        x0 = -5 + k; x1 = x0 + 1
        z0 = 1.0 - 0.3 * (1 - (x0 / 5) ** 2); z1 = 1.0 - 0.3 * (1 - (x1 / 5) ** 2)
        ang = math.atan2(z1 - z0, 1.0)
        b.append(box((1.04, 0.05, 0.05), ((x0 + x1) / 2, sy * 0.78, (z0 + z1) / 2), ROPE, rot=(0, -ang, 0)))
        b.append(box((0.03, 0.03, (z0 + z1) / 2), ((x0 + x1) / 2, sy * 0.78, (z0 + z1) / 4 - 0.05), ROPE))
    for x in (-5.1, 5.1):
        b.append(box((0.22, 0.22, 1.4), (x, sy * 0.8, 0.6), WD, 0.03))
out.append(join(b, "Haengebruecke"))

# ---- Bach: flaches Wasserband 9 x 2.4 m (Godot legt es zwischen die Felsen)
out.append(join([box((9.0, 2.4, 0.06), (0, 0, 0.03), WATER)] + [box((0.6, 0.5, 0.25), (random.uniform(-4, 4), sy * 1.3, 0.12), ROCKD, 0.06) for sy in (-1, 1) for _ in range(4)], "Bach"))

# ---- Moosstamm: liegender Riesenstamm 9 m, Radius 1, Moos oben, Baumpilze, Wurzelteller an einem Ende
m = [cyl(1.0, 9.0, (0, 0, 1.0), BARK, 9, rot=(0, math.pi / 2, 0))]
m.append(cyl(1.02, 7.5, (0.4, 0, 1.25), MOSS2, 9, rot=(0, math.pi / 2, 0)))  # Moos-Haube, leicht hoeher
m.append(box((7.8, 1.6, 0.2), (0.4, 0, 1.98), MOSS2, 0.05))
for a in range(7):  # Wurzelteller
    ang = a / 7 * math.tau
    m.append(box((0.4, 0.4, 2.2), (-4.6, math.cos(ang) * 1.2, 1.0 + math.sin(ang) * 1.2), BARKD, 0.05, rot=(ang, 0, 0), taper=(0.4, 0.4)))
m.append(cyl(0.98, 0.3, (4.55, 0, 1.0), WL, 9, rot=(0, math.pi / 2, 0)))  # Schnittflaeche
for (x, sy, z) in [(-1.5, 1, 1.2), (0.8, 1, 0.9), (2.2, -1, 1.3), (-0.4, -1, 0.8)]:
    m.append(cyl(0.35, 0.08, (x, sy * 1.02, z), SHELF, 7, rot=(math.pi / 2, 0, 0)))
out.append(join(m, "Moosstamm"))

# ---- Lianenbogen: zwei bemooste Wurzel-Beine, Bogen oben (5 m hoch, 6 m breit), Lianen haengen runter
lb = []
for sx in (-1, 1):
    lb.append(box((0.8, 0.9, 4.6), (sx * 3.0, 0, 2.3), BARK, 0.08, rot=(0, -sx * 0.12, 0), taper=(0.75, 0.75)))
    lb.append(box((1.6, 1.4, 0.6), (sx * 3.1, 0, 0.3), BARKD, 0.08, taper=(0.6, 0.6)))
for k in range(9):
    a = math.pi * (k + 0.5) / 9
    lb.append(box((1.0, 0.8, 0.7), (-math.cos(a) * 2.7, 0, 4.2 + math.sin(a) * 1.0), BARK if k % 2 else MOSS2, 0.06, rot=(0, math.cos(a) * 0.6, 0)))
for k in range(11):
    x = -2.2 + k * 0.44
    l = random.uniform(1.2, 3.0)
    top = 4.6 + math.sin(math.acos(max(-1, min(1, x / 2.7)))) * 0.8
    lb.append(box((0.06, 0.06, l), (x, random.uniform(-0.3, 0.3), top - l / 2), VINE))
    lb.append(box((0.22, 0.04, 0.14), (x, 0, top - l + 0.1), VINE, rot=(0, 0, random.uniform(0, 3))))
out.append(join(lb, "Lianenbogen"))

# ---- Stelzwurzel: Mangroven-Busch auf 8 gebogenen Stelzwurzeln, Krone 2.8 m
s = [cyl(0.18, 1.4, (0, 0, 1.9), ROOT, 6, r2=0.12)]
for k in range(8):
    a = k / 8 * math.tau + random.uniform(-0.2, 0.2)
    for seg in range(3):
        t0, t1 = seg / 3, (seg + 1) / 3
        def P(t):
            return (math.cos(a) * 1.3 * t, math.sin(a) * 1.3 * t, 1.4 * (1 - t) ** 1.2 + 0.02)
        p0, p1 = P(t0), P(t1)
        mid = tuple((p0[i] + p1[i]) / 2 for i in range(3))
        ln = math.dist(p0, p1)
        tilt = math.atan2(math.hypot(p1[0] - p0[0], p1[1] - p0[1]), p1[2] - p0[2])
        s.append(box((0.1, 0.1, ln + 0.06), mid, ROOT, rot=(0, tilt, a)))
for (x, y, z, r) in [(0, 0, 2.9, 1.1), (0.7, 0.3, 2.6, 0.8), (-0.6, -0.4, 2.65, 0.85), (0.1, -0.7, 2.7, 0.7), (-0.3, 0.7, 2.75, 0.7)]:
    s.append(ico(r, (x, y, z), MLEAF, 1, (1, 1, 0.6)))
out.append(join(s, "Stelzwurzel"))

# ---- Tuempel: Wasser (Radius 4.5) mit flachem Schlammrand und Seerosen
tp = []
pts = []
for k in range(14):
    a = k / 14 * math.tau
    rr = 4.5 * random.uniform(0.88, 1.08)
    pts.append((math.cos(a) * rr, math.sin(a) * rr))
for k in range(14):
    a0 = k / 14 * math.tau; a1 = (k + 1) / 14 * math.tau
    x0, y0 = pts[k]; x1, y1 = pts[(k + 1) % 14]
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    ln = math.dist((x0, y0), (x1, y1))
    tp.append(box((ln + 0.5, 0.9, 0.16), (mx * 1.06, my * 1.06, 0.06), MUD, 0.04, rot=(0, 0, math.atan2(y1 - y0, x1 - x0))))
me = bpy.data.meshes.new("w"); o = bpy.data.objects.new("w", me); bpy.context.scene.collection.objects.link(o)
bm = bmesh.new(); c = bm.verts.new((0, 0, 0.09)); vs = [bm.verts.new((x, y, 0.09)) for (x, y) in pts]
for k in range(14):
    bm.faces.new((c, vs[k], vs[(k + 1) % 14]))
bm.to_mesh(me); bm.free(); o.data.materials.append(POND); tp.append(o)
for _ in range(6):
    a = random.random() * math.tau; r = random.uniform(1.0, 3.4)
    tp.append(cyl(random.uniform(0.25, 0.4), 0.03, (math.cos(a) * r, math.sin(a) * r, 0.11), LILY, 7))
out.append(join(tp, "Tuempel"))

# ---- Treibstamm: Stamm 2.4 m mit Aststummel, schwimmt (Ursprung in der Mitte auf Wasserhoehe)
out.append(join([cyl(0.24, 2.4, (0, 0, 0), BARK, 7, rot=(0, math.pi / 2, 0)), cyl(0.23, 0.05, (1.2, 0, 0), WL, 7, rot=(0, math.pi / 2, 0)),
                 cyl(0.06, 0.5, (0.3, 0, 0.32), BARKD, 5, rot=(0.4, 0, 0)), box((0.8, 0.4, 0.06), (-0.4, 0, 0.22), MOSS2)], "Treibstamm"))

# ---- UferFrosch: kleiner Frosch (sitzt auf Treibstamm oder Seerose)
fr = [ico(0.16, (0, 0, 0.12), FROG, 1, (1, 1.2, 0.7)), ico(0.1, (0, 0.1, 0.06), BELLY, 1, (1, 1, 0.5))]
for sx in (-1, 1):
    fr += [ico(0.06, (sx * 0.08, 0.1, 0.24), FROG, 1), ico(0.03, (sx * 0.09, 0.14, 0.26), EYE, 1),
           box((0.08, 0.2, 0.06), (sx * 0.15, -0.06, 0.04), FROG, rot=(0, 0, sx * 0.3))]
out.append(join(fr, "UferFrosch"))

# ---- Riesenpilz: Stiel 4.6 m, Kappe Radius 2.6 (flach oben = begehbar), leuchtende Punkte
rp = [cyl(0.55, 4.6, (0, 0, 2.3), STEM, 8, r2=0.4), cyl(0.75, 0.5, (0, 0, 0.25), STEM, 8, r2=0.55),
      cyl(2.6, 0.35, (0, 0, 4.65), GILL, 10), cyl(2.7, 0.7, (0, 0, 5.15), CAP, 10, r2=2.1)]
for k in range(9):
    a = k / 9 * math.tau + 0.2
    rp.append(cyl(0.22, 0.06, (math.cos(a) * 2.2, math.sin(a) * 2.2, 5.2), GLOW, 6, rot=(math.sin(a) * 0.5, -math.cos(a) * 0.5, 0)))
rp.append(cyl(0.3, 0.06, (0.6, 0.3, 5.52), GLOW, 6))
out.append(join(rp, "Riesenpilz"))

# ---- Sprungpilz: kurzer Stiel; die Kappe ist ein eigenes Teil (federt im Spiel), Kappen-Oberseite auf 0.9 m
out.append(join([cyl(0.32, 0.6, (0, 0, 0.3), STEM, 8, r2=0.26)], "SprungStiel"))
sk = [cyl(1.25, 0.18, (0, 0, -0.18), GILL, 10), cyl(1.3, 0.32, (0, 0, 0.0), CAPB, 10, r2=1.0)]
for k in range(6):
    a = k / 6 * math.tau
    sk.append(cyl(0.16, 0.05, (math.cos(a) * 0.95, math.sin(a) * 0.95, 0.12), GLOW, 6))
out.append(join(sk, "SprungKappe", (0, 0, 0)))

# ---- PilzGruppe: kleine leuchtende Pilze (Masse, MultiMesh)
pg = []
for (x, y, h, r) in [(0, 0, 0.7, 0.32), (0.4, 0.2, 0.45, 0.22), (-0.3, 0.3, 0.35, 0.18), (0.15, -0.38, 0.5, 0.2)]:
    pg += [cyl(r * 0.25, h, (x, y, h / 2), STEM, 6), cyl(r, r * 0.6, (x, y, h + r * 0.2), CAP, 7, r2=r * 0.45), cyl(r * 0.3, 0.03, (x, y, h + r * 0.52), GLOW, 5)]
out.append(join(pg, "PilzGruppe"))

# ---- KristallGruppe: grosse Kristall-Spitzen auf einem Felssockel (bis 3.2 m)
kg = [rock_block(2.6, 2.4, 0.6, (0, 0, 0.3), KSTONE)]
for (x, y, h, r, tx, ty, mm) in [(0, 0, 3.2, 0.45, 0, 0, KR1), (0.7, 0.3, 2.0, 0.32, 0.3, 0.1, KR2), (-0.6, 0.4, 2.3, 0.35, -0.25, 0.15, KR3),
                                 (0.2, -0.7, 1.6, 0.28, 0.1, -0.35, KR1), (-0.5, -0.5, 1.2, 0.22, -0.2, -0.3, KR2)]:
    kg.append(cyl(r, h * 0.8, (x, y, 0.5 + h * 0.4), mm, 6, rot=(ty, tx, 0)))
    kg.append(cyl(r, h * 0.25, (x + math.sin(tx) * h * 0.45, y - math.sin(ty) * h * 0.45, 0.5 + h * 0.9), mm, 6, rot=(ty, tx, 0), r2=0.02))
out.append(join(kg, "KristallGruppe"))

# ---- KristallSplitter: kleine Kristalle am Boden (Masse, MultiMesh)
ks = []
for (x, y, h, mm) in [(0, 0, 0.6, KR1), (0.18, 0.1, 0.4, KR2), (-0.15, 0.12, 0.35, KR3)]:
    ks.append(cyl(0.08, h, (x, y, h / 2), mm, 6, r2=0.01))
out.append(join(ks, "KristallSplitter"))

# ---- ZonenTor: Pfosten bei x = +-2.9, 4.2 m hoch, Querbalken, Schild 3 x 0.8 m mittig auf 3.55 m (Front +Y)
zt = []
for sx in (-1, 1):
    zt += [box((0.34, 0.34, 4.2), (sx * 2.9, 0, 2.1), WD, 0.04, taper=(0.85, 0.85)), box((0.6, 0.6, 0.3), (sx * 2.9, 0, 0.15), ROCKD, 0.05),
           box((0.14, 0.14, 1.1), (sx * 2.45, 0, 3.75), WD, 0.02, rot=(0, sx * 0.8, 0))]
zt += [box((6.6, 0.3, 0.3), (0, 0, 4.3), WD, 0.04), box((6.9, 0.36, 0.12), (0, 0, 4.5), WL, 0.02),
       box((3.0, 0.1, 0.8), (0, 0, 3.55), SIGN, 0.03)]
for sx in (-1, 1):
    zt.append(box((0.03, 0.03, 0.4), (sx * 1.2, 0, 4.0), ROPE))
for k in range(5):  # Blaetter-Girlande
    zt.append(box((0.4, 0.06, 0.18), (-2.0 + k, 0.2, 4.1), VINE, rot=(0, random.uniform(-0.5, 0.5), 0)))
out.append(join(zt, "ZonenTor"))

export(os.path.join(M, "zonen.glb"), out)
print("OK zonen.glb", [o.name for o in out])
