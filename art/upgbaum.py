# Update 132 (Designer: "Die Upgrade-Bäume sind hässlich"): echter, magischer Upgrade-Baum statt Stock-Ästen.
# Dicker knorriger Stamm mit Wurzeln, geschwungene Äste, an denen die Upgrades als Knospe / Blüte / Leuchtfrucht hängen,
# Laubkrone mit Leuchtfunken. Ein Ast je Upgrade-Gruppe (meinbaum.gd) bzw. je Talent-Kette (talentbaum.gd).
# Blender: z oben, +Y = vorne (zum Schild / Betrachter). Godot-Koordinate = (x, z, -y).
# Druckt die Aufhänge-Punkte (ANKER) als GDScript-Konstanten; die stehen in meinbaum.gd / talentbaum.gd.
# -> models/upgbaum.glb
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from lib import _finish
import bmesh
import wohn_kit as wk
reset()
random.seed(131)
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
UP = Vector((0, 0, 1))

RINDE = mat("Rinde", (0.52, 0.36, 0.22)); RINDE2 = mat("RindeHell", (0.64, 0.47, 0.3))
WURZEL = mat("RindeWurzel", (0.46, 0.32, 0.2)); MOOS = mat("Moos", (0.34, 0.52, 0.2))
LAUB = mat("Blatt", (0.32, 0.62, 0.27)); LAUB2 = mat("BlattHell", (0.5, 0.76, 0.32)); LAUB3 = mat("BlattMagie", (0.32, 0.68, 0.54))
LTIEF = mat("BlattTief", (0.2, 0.46, 0.22)); LHELL = mat("BlattSonne", (0.62, 0.84, 0.38))
FUNKE = mat("GlowFunke", (1.0, 0.95, 0.6), emit=(1.0, 0.85, 0.35))
PILZ = mat("PilzGlow", (0.45, 0.95, 0.9), emit=(0.2, 0.8, 0.75)); PSTIEL = mat("PilzStiel", (0.9, 0.88, 0.78))


def link(me):
    o = bpy.data.objects.new(me.name, me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    return o


def tube(pts, radii, m, n=7, jit=0.0, phase=0.0):
    """Rohr entlang pts (Ringe senkrecht zur Richtung, ohne Verdrehen), Radien je Punkt, Enden geschlossen."""
    me = bpy.data.meshes.new("t")
    bm = bmesh.new()
    rings = []
    px = None
    for i, p in enumerate(pts):
        p = Vector(p)
        t = (Vector(pts[min(i + 1, len(pts) - 1)]) - Vector(pts[max(i - 1, 0)])).normalized()
        if px is None:
            ref = UP if abs(t.z) < 0.9 else Vector((1, 0, 0))
            x = t.cross(ref).normalized()
        else:
            x = (px - t * px.dot(t)).normalized()
        y = t.cross(x)
        px = x
        ring = []
        for k in range(n):
            a = k / n * math.tau + phase
            r = radii[i] * (1.0 + random.uniform(-jit, jit))
            ring.append(bm.verts.new(p + (x * math.cos(a) + y * math.sin(a)) * r))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(n):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % n], rings[i + 1][(k + 1) % n], rings[i + 1][k]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    return _finish(link(me), m)


def knubbel(r, loc, m, scale=(1, 1, 1), jit=0.05):
    """Laubbausch (Update 149): runder, unten dunkel und oben hell, mit einzelnen Blättern. Moos und kleine Büschel bleiben einfach"""
    for _ in range(12 if jit else 0): random.uniform(-jit, jit)  # Zufallsfolge wie früher: Äste und Anker bleiben, wo sie waren
    rk = random.Random(int(r * 971 + loc[0] * 77 + loc[2] * 13))
    if m not in (LAUB, LAUB2, LAUB3) or r < 0.3:
        return wk.busch(loc, r, m, scale, 1, 0.06, rk)
    o = wk.busch(loc, r, (LTIEF, m, LAUB2 if m is not LAUB2 else LHELL), scale, 2, 0.06, rk)
    b = wk.laubblaetter(loc, r * 0.98, m, 8, r * 0.42, scale, rk)
    return join([o, b], "k", loc)


def bez(p0, p1, p2, p3, t):
    u = 1 - t
    return p0 * u ** 3 + p1 * 3 * u * u * t + p2 * 3 * u * t * t + p3 * t ** 3


# ---- Stamm: leichte S-Kurve, nach hinten geneigt, unten dick
def spine(z):
    return Vector((0.09 * math.sin(z * 1.2), -0.06 * z, z))


def stamm_r(z):
    return 0.6 - 0.07 * min(z, 0.6) / 0.6 - 0.24 * max(0.0, z - 0.6) / 3.8


s = []
zs = [-0.3 + i * 0.35 for i in range(15)]  # bis 4.6
s.append(tube([spine(z) for z in zs], [stamm_r(z) for z in zs], RINDE, 10, 0.09))
for k in range(4):  # Rinden-Wülste, gedreht hochlaufend
    a0 = k * math.tau / 4 + 0.4
    pts = []; rr = []
    for i in range(9):
        z = 0.1 + i * 0.42
        a = a0 + z * 0.35
        pts.append(spine(z) + Vector((math.cos(a), math.sin(a), 0)) * (stamm_r(z) - 0.02))
        rr.append(0.09 - 0.05 * i / 8)
    s.append(tube(pts, rr, RINDE2, 5))
for k in range(7):  # Wurzeln: vom Stamm nach außen und in den Boden
    a = k * math.tau / 7 + 0.25 + random.uniform(-0.15, 0.15)
    d = Vector((math.cos(a), math.sin(a), 0))
    L = random.uniform(1.2, 1.55)
    p0 = spine(0.9) + d * 0.15; p1 = d * 0.55 + Vector((0, 0, 0.55)); p2 = d * (L * 0.75) + Vector((0, 0, 0.12)); p3 = d * L + Vector((0, 0, -0.25))
    pts = [bez(p0, p1, p2, p3, i / 7) for i in range(8)]
    s.append(tube(pts, [0.3 - 0.24 * i / 7 for i in range(8)], WURZEL, 6, 0.1))
s.append(knubbel(0.32, (0.42, 0.38, 0.5), MOOS, (1.1, 0.6, 0.5)))
s.append(knubbel(0.26, (-0.48, 0.1, 0.25), MOOS, (0.6, 1.1, 0.5)))
s.append(knubbel(0.22, (0.15, -0.5, 1.4), MOOS, (1.0, 0.6, 0.7)))
for (x, y, h) in ((1.05, 0.55, 0.32), (1.2, 0.3, 0.22), (-0.95, -0.7, 0.28), (-0.3, 1.25, 0.2)):  # Leuchtpilze zwischen den Wurzeln
    s.append(cyl(0.035, h, (x, y, h / 2), PSTIEL, 6))
    s.append(cyl(0.11 * (h / 0.3 + 0.3), 0.07, (x, y, h), PILZ, 8, r2=0.02))
# Kronen-Äste: oben vom Stamm nach hinten / oben, tragen das Laub
krone_enden = []
for (ex, ey, ez) in ((-1.25, -0.55, 6.15), (1.2, -0.45, 6.1), (0.05, -0.85, 6.6), (0.0, 0.2, 6.5)):
    p0 = spine(4.2); p3 = Vector((ex, ey, ez))
    p1 = p0 + Vector((0, 0, 0.5)); p2 = p3 - (p3 - p0) * 0.35 + Vector((0, 0, -0.2))
    pts = [bez(p0, p1, p2, p3, i / 6) for i in range(7)]
    s.append(tube(pts, [0.26 - 0.19 * i / 6 for i in range(7)], RINDE, 7, 0.08))
    krone_enden.append(p3)
STAMM = join(s, "UpgStamm")

# ---- Laubkrone (hinten / oben, verdeckt keine Äste) mit Leuchtfunken
k = []
for e in krone_enden:
    k.append(knubbel(random.uniform(0.95, 1.15), e + Vector((0, -0.1, 0.25)), random.choice((LAUB, LAUB2, LAUB3)), (1.15, 1.0, 0.72)))
for (x, y, z, r) in ((-0.6, -0.9, 6.9, 0.95), (0.7, -0.8, 6.8, 1.0), (0, -0.4, 7.2, 0.9), (-1.75, -0.7, 6.1, 0.75),
                     (1.75, -0.6, 6.05, 0.75), (0.0, -1.5, 5.9, 0.95), (-0.9, 0.1, 6.75, 0.7), (0.9, 0.1, 6.7, 0.7)):
    k.append(knubbel(r, (x, y, z), random.choice((LAUB, LAUB2, LAUB3)), (1.1, 1.0, 0.75)))
for i in range(16):
    a = random.uniform(0, math.tau)
    rr = random.uniform(1.4, 2.1)
    k.append(ico(0.045, (math.cos(a) * rr, -0.4 + math.sin(a) * rr * 0.8, random.uniform(5.0, 7.3)), FUNKE, 1))
KRONE = join(k, "UpgKrone")


# ---- Äste mit Aufhänge-Punkten
def ast(name, theta, h, L, n, steil=0.0):
    """theta: Richtung (90 = vorne). n Upgrades hängen unter dem Ast. Gibt (Objekt, [Anker in Godot-Koordinaten]) zurück."""
    d = Vector((math.cos(math.radians(theta)), math.sin(math.radians(theta)), 0))
    seite = d.cross(UP).normalized()
    b = spine(h)
    p0 = b - d * 0.1
    p1 = b + d * L * 0.3 + UP * (0.45 + steil * 0.5)
    p2 = b + d * L * 0.72 + UP * (0.3 + steil)
    p3 = b + d * L + UP * (0.85 + steil * 1.2)
    N = 14
    pts = [bez(p0, p1, p2, p3, i / (N - 1)) for i in range(N)]
    r0 = 0.2 + 0.025 * n
    rad = lambda t: r0 - (r0 - 0.05) * t ** 0.8
    o = [tube(pts, [rad(i / (N - 1)) for i in range(N)], RINDE, 7, 0.08, random.uniform(0, 1))]
    anker = []
    t0 = 0.55 if n < 3 else (0.36 if n < 5 else (0.46 if steil > 0.3 else 0.34))  # kurze Äste: nicht direkt am Stamm (Frucht stäke im Stamm)
    ts = [t0 + ((0.93 if n > 4 else 0.9) - t0) * (j / (n - 1) if n > 1 else 0.5) for j in range(n)]
    for j, t in enumerate(ts):
        p = bez(p0, p1, p2, p3, t)
        sd = 1 if j % 2 == 0 else -1
        a = p + seite * sd * (0.07 + 0.4 * steil + (0.07 if n > 4 else 0.0)) - UP * rad(t) * 0.85
        o.append(cyl(0.045, 0.12, a + UP * 0.03, RINDE2, 6))  # kleiner Knubbel, an dem der Stiel hängt
        anker.append((round(a.x, 3), round(a.z, 3), round(-a.y, 3)))
    for j in range(n + 1):  # Zweiglein mit Laub OBEN auf dem Ast, zwischen den Hänge-Punkten
        t = (ts[j - 1] + ts[j]) / 2 if 0 < j < n else (0.16 if j == 0 else 0.96)
        if 0 <= j < n and (j % 2 == 0 or j < 2):
            continue  # wenig Laub zwischen den Früchten, keins am Stamm (dort hängen die Früchte des Astes darüber)
        if j == n:
            q = p3 + UP * 0.1
        else:
            p = bez(p0, p1, p2, p3, t)
            sd = -1 if seite.y > 0 else 1  # Laub hinter den Ast, die Früchte bleiben vorne frei
            q = p + seite * sd * 0.22 + UP * (0.28 if n > 4 else 0.38)
            o.append(tube([p, (p + q) / 2 + UP * 0.05, q], [rad(t) * 0.45, 0.04, 0.025], RINDE2, 5))
        r = (0.31 if n > 4 else 0.45) if j == n else random.uniform(0.2, 0.25) * (0.85 if n > 4 else 1.0)
        o.append(knubbel(r, q + UP * r * 0.5, random.choice((LAUB, LAUB2, LAUB3)), (1.1, 1.1, 0.85)))
        if j == n or random.random() < 0.5:
            o.append(ico(0.04, q + UP * r * 0.2 + seite * r * 0.9, FUNKE, 1))
    return join(o, name), anker


out = [STAMM, KRONE]
# Upgrade-Baum: 7 Gruppen (main.UPG_CATS), Anzahl Upgrades je Gruppe wie main.UPGRADES. Unten lang zur Seite, oben kurz nach vorn.
# Update 149: jede Gruppe hat genau fünf Upgrades (Prüfung unten: Früchte berühren sich nicht)
UPG = [(172, 1.75, 2.5, 5, 0.0), (8, 1.75, 2.5, 5, 0.0), (156, 3.05, 2.35, 5, 0.12), (24, 3.05, 2.35, 5, 0.12),
       (138, 4.3, 2.3, 5, 0.2), (42, 4.3, 2.3, 5, 0.2), (90, 4.95, 2.2, 5, 0.32)]
anker_upg = []
for g, (th, h, L, n, st) in enumerate(UPG):
    o, a = ast("UpgAst%d" % g, th, h, L, n, st)
    out.append(o); anker_upg.append(a)
# Talent-Baum: drei Ketten (links Axt, Mitte Geld, rechts Rucksack), je drei Talente vom Stamm zur Spitze
TAL = [(165, 2.0, 2.3, 3, 0.15), (90, 3.6, 1.6, 3, 0.5), (15, 2.0, 2.3, 3, 0.15)]
anker_tal = []
for g, (th, h, L, n, st) in enumerate(TAL):
    o, a = ast("TbAst%d" % g, th, h, L, n, st)
    out.append(o); anker_tal.append(a)

# ---- Was am Ast hängt (Ursprung = Aufhänge-Punkt, hängt nach unten)
GRN = mat("StielGruen", (0.38, 0.5, 0.2))
out.append(join([cyl(0.022, 1.0, (0, 0, -0.5), GRN, 6)], "UpgStiel"))  # 1 m, wird gestreckt
KR = mat("Kristall", (0.95, 0.97, 1.0), 0.1, 0.15)  # Farbe setzt das Spiel (Gruppe)
fr = [ico(0.17, (0, 0, -0.2), KR, 1, (1, 1, 1.15)), cyl(0.12, 0.17, (0, 0, -0.4), KR, 6, r2=0.0, rot=(math.pi, 0, 0))]
out.append(join(fr, "UpgFrucht"))
GK = mat("GoldKappe", (1.0, 0.75, 0.25), 0.85, 0.3); GBL = mat("BlattGold", (0.55, 0.72, 0.25))
kp = [cyl(0.03, 0.06, (0, 0, -0.03), GK, 6), cyl(0.09, 0.05, (0, 0, -0.07), GK, 8, r2=0.05)]
for i in range(4):
    a = i * math.tau / 4 + 0.4
    kp.append(box((0.06, 0.13, 0.02), (math.cos(a) * 0.1, math.sin(a) * 0.1, -0.1), GK, rot=(-0.6, 0, a - math.pi / 2)))
kp.append(box((0.16, 0.06, 0.02), (0.11, 0, -0.02), GBL, rot=(0, -0.5, 0), taper=(0.2, 1)))
out.append(join(kp, "UpgKappe"))
# Blüte (kann man kaufen): Glocke aus fünf hellen Blättern, nach unten offen, leuchtender Kern
BL = mat("BlueteHell", (1.0, 0.92, 0.78)); BL2 = mat("BlueteRosa", (1.0, 0.7, 0.78))
bl = [cyl(0.05, 0.08, (0, 0, -0.04), GRN, 6, r2=0.04)]
for i in range(5):
    a = i * math.tau / 5
    bl.append(box((0.13, 0.025, 0.2), (math.cos(a) * 0.08, math.sin(a) * 0.08, -0.14), BL if i % 2 else BL2,
                  rot=(-0.7, 0, a + math.pi / 2), taper=(0.45, 1)))
out.append(join(bl, "UpgBluete"))
out.append(join([ico(0.075, (0, 0, -0.2), KR, 1), cyl(0.012, 0.1, (0, 0, -0.12), KR, 5)], "UpgKern"))
# Knospe (gesperrt): geschlossen, grün, Spitze in der Gruppenfarbe (matt)
KN = mat("BlattKnospe", (0.36, 0.48, 0.22))
kn = [cyl(0.03, 0.06, (0, 0, -0.03), GRN, 6)]
for i in range(4):
    a = i * math.tau / 4 + 0.3
    kn.append(box((0.08, 0.03, 0.2), (math.cos(a) * 0.04, math.sin(a) * 0.04, -0.15), KN, rot=(0.15, 0, a + math.pi / 2), taper=(1.0, 1.0)))
kn.append(ico(0.075, (0, 0, -0.14), KN, 1, (1, 1, 1.4)))
out.append(join(kn, "UpgKnospe"))
out.append(join([cyl(0.035, 0.07, (0, 0, -0.27), KR, 6, r2=0.0, rot=(math.pi, 0, 0))], "UpgKnospeKern"))

export(os.path.join(M, "upgbaum.glb"), out)
if "--vorschau" in sys.argv:
    vs = list(out[:2 + len(UPG)])
    for g, a in enumerate(anker_upg):  # nur Vorschau: Früchte an die Anker hängen
        for j, (x, y, z) in enumerate(a):
            vs.append(cyl(0.02, 0.3, (x, -z, y - 0.15), GRN, 5))
            vs.append(ico(0.17, (x, -z, y - 0.42), mat("V%d" % g, [(1, .3, .2), (.3, .9, .4), (1, .8, .2), (.3, .7, 1), (.8, .4, 1), (1, .5, .8), (1, 1, .9)][g], emit=(.5, .5, .2)) if j % 2 == 0 else KN, 1))
    render_icon(sys.argv[-1], vs, 512, cam_dir=(0.3, 1.6, 0.25), lens=45)
f = lambda v: "Vector3(%s, %s, %s)" % v
print("ANKER_UPG := [" + ", ".join("[" + ", ".join(f(v) for v in a) + "]" for a in anker_upg) + "]")
print("ANKER_TAL := [" + ", ".join("[" + ", ".join(f(v) for v in a) + "]" for a in anker_tal) + "]")
print("OK upgbaum", [o.name for o in out])
for gruppe in (out[:2 + len(UPG)], out[:2] + out[2 + len(UPG):5 + len(UPG)]):
    mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
    for o in gruppe:
        for v in o.data.vertices:
            w = o.matrix_world @ v.co; mn = Vector(map(min, mn, w)); mx = Vector(map(max, mx, w))
    print("GRENZEN Godot x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f" % (mn.x, mx.x, mn.z, mx.z, -mx.y, -mn.y))

# ---- Prüfung: steckt eine hängende Frucht (längster Stiel, größte Stufe wie in meinbaum.gd) in Holz oder Laub?
from mathutils.bvhtree import BVHTree
STIEL = (0.12, 0.34); GROSS = 1.3
def pruefen(holz, anker, wo):
    bvs = []
    for o in holz:
        bm = bmesh.new(); bm.from_mesh(o.data); bvs.append((o.name, BVHTree.FromBMesh(bm))); bm.free()
    for g, a in enumerate(anker):
        for j, (x, y, z) in enumerate(a):
            for q in (0.17, 0.3, 0.42):  # Punkte entlang der Frucht (Blender-Koordinaten)
                c = Vector((x, -z, y - STIEL[j % 2] - q * GROSS))
                r = 0.19 * GROSS if q < 0.4 else 0.08
                for nm, bv in bvs:
                    hit = bv.find_nearest(c)
                    if hit[0] is not None and hit[3] < r:
                        print("PRUEF %s Ast %d Nr %d q %.2f in %s: %.2f m" % (wo, g, j, q, nm, hit[3] - r))
pruefen(out[:2 + len(UPG)], anker_upg, "upg")
pruefen(out[:2] + out[2 + len(UPG):5 + len(UPG)], anker_tal, "tal")

def paare(anker, wo):  # zwei Früchte (größte Stufe) dürfen sich nicht berühren
    alle = [(g, j, Vector((x, -z, y - STIEL[j % 2] - 0.25 * GROSS))) for g, a in enumerate(anker) for j, (x, y, z) in enumerate(a)]
    for i, a in enumerate(alle):
        for b in alle[i + 1:]:
            if (a[2] - b[2]).length < 0.17 * GROSS * 2 + 0.03:
                print("PAAR %s %s %s %.2f m" % (wo, a[:2], b[:2], (a[2] - b[2]).length))
paare(anker_upg, "upg")
paare(anker_tal, "tal")
