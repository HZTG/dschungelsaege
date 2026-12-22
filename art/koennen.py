# Update 149: Fähigkeiten und neue Upgrades (faehig.gd): Modelle für die Effekte in der Welt und alle Symbole dazu.
# Blender: z oben, +Y = vorne. -> models/koennen.glb, icons/ab_*.png, icons/u_*.png
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(149)
D = os.path.dirname(__file__)
I = os.path.join(D, "..", "icons")

HOLZ = mat("AxtStiel", (0.6, 0.38, 0.2)); WICKEL = mat("LederBand", (0.75, 0.22, 0.16))
STAHL = mat("AxtMetall", (0.5, 0.56, 0.66), 0.5, 0.4); SCHNEIDE = mat("SchneideMetall", (0.88, 0.93, 0.98), 0.4, 0.25)
GOLD = mat("GoldMuenze", (1.0, 0.76, 0.2), 0.4, 0.35); GOLD2 = mat("GoldDunkel", (0.86, 0.55, 0.1), 0.4, 0.4)
HERZ = mat("HerzRot", (0.93, 0.2, 0.26)); GLUT = mat("GlowGlut", (1.0, 0.6, 0.15), emit=(1.0, 0.45, 0.1))
ERDE = mat("Erde", (0.5, 0.33, 0.2)); ERDE2 = mat("ErdeHell", (0.66, 0.46, 0.28)); GRAS = mat("Gras", (0.42, 0.72, 0.26)); STEIN = mat("Stein", (0.6, 0.6, 0.62))
WEISS = mat("Dampf", (0.96, 0.98, 1.0)); BLAU = mat("Wind", (0.6, 0.86, 1.0), emit=(0.25, 0.5, 0.7))
GRUEN = mat("BlattHell", (0.5, 0.82, 0.3)); GRUEN2 = mat("BlattDunkel", (0.3, 0.62, 0.24)); RINDE = mat("Rinde", (0.45, 0.3, 0.18)); KERN = mat("Stirnholz", (0.92, 0.74, 0.48))
ROT = mat("Rot", (0.9, 0.22, 0.18)); HAUT = mat("Haut", (0.96, 0.75, 0.58)); HAUTROT = mat("HautRot", (0.95, 0.48, 0.38)); BART = mat("Bart", (0.62, 0.28, 0.12)); DUNKEL = mat("Dunkel", (0.12, 0.1, 0.12))
GELB = mat("HelmGelb", (1.0, 0.78, 0.12)); LEDER = mat("Leder", (0.55, 0.33, 0.18)); SOHLE = mat("Sohle", (0.25, 0.17, 0.12))
CYAN = mat("GlowZiel", (0.3, 0.95, 1.0), emit=(0.2, 0.8, 0.9)); BIRNE = mat("GlowBirne", (1.0, 0.92, 0.45), emit=(1.0, 0.8, 0.25)); SILBER = mat("SilberMetall", (0.7, 0.72, 0.78), 0.4, 0.4)
WASSER = mat("Blau", (0.3, 0.62, 0.9)); SAND = mat("SandGelb", (0.95, 0.8, 0.45)); LILA = mat("Lila", (0.6, 0.4, 0.9), emit=(0.3, 0.15, 0.6))


def drehe(objs, rot, loc=(0, 0, 0), s=1.0):
    m = Matrix.Translation(loc) @ Matrix.Rotation(rot[2], 4, 'Z') @ Matrix.Rotation(rot[1], 4, 'Y') @ Matrix.Rotation(rot[0], 4, 'X') @ Matrix.Scale(s, 4)
    for o in objs:
        o.data.transform(o.matrix_world)
        o.matrix_world = Matrix.Identity(4)
        o.data.transform(m)
    return objs


def axt(schneide=SCHNEIDE, kopf=STAHL):
    """Dicke Axt: Stiel entlang z, Schneide nach +x, Kopfmitte bei z = 0"""
    o = [cyl(0.1, 1.1, (0, 0, -0.35), HOLZ, 8, r2=0.085), cyl(0.12, 1.0, (0.0, 0, -1.35), HOLZ, 8, r2=0.1), cyl(0.15, 0.16, (0, 0, -1.9), WICKEL, 8, bevel=0.03)]
    for z in (-1.0, -1.22, -1.44):
        o.append(cyl(0.125, 0.1, (0, 0, z), WICKEL, 8))
    o.append(box((0.42, 0.3, 0.5), (-0.02, 0, 0), kopf, 0.05))
    o.append(box((0.2, 0.36, 0.3), (-0.3, 0, 0), kopf, 0.06))
    o.append(prism([(0.17, -0.22), (0.62, -0.5), (0.66, 0.0), (0.62, 0.5), (0.17, 0.22)], 0.2, m=kopf, plane='XZ', bevel=0.02))
    o.append(prism([(0.6, -0.5), (0.74, -0.58), (0.88, -0.28), (0.92, 0.0), (0.88, 0.28), (0.74, 0.58), (0.6, 0.5)], 0.21, m=schneide, plane='XZ', sharp={1, 2, 3, 4, 5}))
    o.append(cyl(0.09, 0.34, (0.0, 0, 0.0), GOLD, 8, rot=(math.pi / 2, 0, 0)))
    return o


def herz(m, dicke, s=1.0, y=0.0):
    pts = []
    for i in range(18):
        t = i / 18 * math.tau
        pts.append((16 * math.sin(t) ** 3 / 17 * s, (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 17 * s))
    # zwei gewölbte Hälften, damit die Flächen stimmen
    re = [p for p in pts[:10]]; li = [pts[9]] + pts[10:] + [pts[0]]
    return [prism(re, dicke, (0, y, 0), m, plane='XZ'), prism(li, dicke, (0, y, 0), m, plane='XZ')]


def muenze(r=0.5, dicke=0.14, zeichen="herz"):
    o = [cyl(r, dicke, (0, 0, 0), GOLD, 14, rot=(math.pi / 2, 0, 0), bevel=0.02), cyl(r * 0.8, dicke + 0.03, (0, 0, 0), GOLD2, 14, rot=(math.pi / 2, 0, 0))]
    if zeichen == "herz":
        o += herz(HERZ, dicke + 0.1, r * 0.55)
    return o


def wolke(m=WEISS, s=1.0, loc=(0, 0, 0)):
    o = []
    for (x, y, z, r) in ((0, 0, 0, 0.5), (0.42, 0.05, -0.06, 0.36), (-0.42, 0, -0.05, 0.38), (0.12, 0.1, 0.34, 0.34), (-0.2, -0.08, 0.28, 0.28)):
        o.append(ico(r * s, (loc[0] + x * s, loc[1] + y * s, loc[2] + z * s), m, 2))
    return o


def scholle(hoch=1.0, gras=True):
    """Erdbrocken, der aus dem Boden bricht"""
    o = [box((0.95, 0.75, hoch), (0, 0, hoch * 0.5), ERDE, 0.05, rot=(0.08, 0.1, 0.2), taper=(0.55, 0.5)),
         box((0.5, 0.55, hoch * 0.65), (0.42, 0.1, hoch * 0.3), ERDE2, 0.04, rot=(0.0, 0.35, 0.6), taper=(0.5, 0.5)),
         box((0.45, 0.5, hoch * 0.55), (-0.42, -0.08, hoch * 0.25), ERDE2, 0.04, rot=(0.1, -0.4, 0.1), taper=(0.5, 0.5)),
         ico(0.17, (0.1, 0.36, hoch * 0.3), STEIN, 1)]
    if gras:
        o.append(box((0.6, 0.46, 0.13), (0.04, -0.02, hoch * 1.0), GRAS, 0.04, rot=(0.08, 0.1, 0.2)))
        for k in range(4):
            a = k * 1.6 + 0.4
            o.append(cyl(0.05, 0.3, (0.05 + math.cos(a) * 0.17, math.sin(a) * 0.13, hoch * 1.0 + 0.17), GRUEN, 4, r2=0.0, rot=(math.sin(a) * -0.4, math.cos(a) * 0.4, 0)))
    return o


def stumpf(r=0.42, h=0.35):
    return [cyl(r, h, (0, 0, h / 2), RINDE, 9, r2=r * 0.88), cyl(r * 0.8, 0.03, (0, 0, h + 0.01), KERN, 9), cyl(r * 0.45, 0.04, (0, 0, h + 0.015), HOLZ, 9), cyl(r * 0.33, 0.05, (0, 0, h + 0.018), KERN, 9)] \
        + [box((0.3, 0.2, 0.18), (math.cos(a) * r, math.sin(a) * r, 0.07), RINDE, 0.03, rot=(0, 0.3, a), taper=(0.6, 0.6)) for a in (0.4, 1.7, 2.9, 4.2, 5.4)]


def blatt(loc, rz, neig, s=1.0, m=GRUEN):
    o = [prism([(0, 0), (0.16, 0.18), (0.15, 0.36), (0, 0.6), (-0.15, 0.36), (-0.16, 0.18)], 0.05, m=m, plane='XZ')]
    return drehe(o, (neig, 0, rz), loc, s)


def spross():
    return [cyl(0.05, 0.6, (0, 0, 0.3), GRUEN2, 6, r2=0.035)] + blatt((0, 0, 0.45), 0.0, 1.05) + blatt((0, 0, 0.45), math.pi, 1.05, 1.0, GRUEN2) + blatt((0, 0, 0.55), math.pi / 2, 0.35, 0.8)


# ================================================================ Modelle für die Welt
teile = [join(axt(), "RiesenAxt", (0.9, 0, 0)), join(scholle(1.0), "Scholle"), join(scholle(0.8, False), "SchollePur"), join(wolke(), "DampfWolke"),
         join(muenze(), "HerzMuenze"), join(spross(), "Spross")]
teile.append(join([cyl(0.16, 0.05, (0, 0, 0), GOLD, 8)], "Taler"))
kr = []  # vier goldene Pfeile, die auf den Kombo-Punkt zeigen (liegt in der XZ-Ebene, Blick entlang Y)
for k in range(4):
    a = k * math.pi / 2 + math.pi / 4
    p = [prism([(-0.075, 0.42), (0.0, 0.27), (0.075, 0.42)], 0.05, m=GOLD, plane='XZ')]
    kr += drehe(p, (0, a, 0))
teile.append(join(kr, "Zielkranz"))
M = os.path.join(D, "..", "models", "koennen.glb")
export(M, teile)
for o in teile:
    print(o.name, len(o.data.polygons), [round(v, 2) for v in o.dimensions])


# ================================================================ Symbole
def symbol(name, objs, blick=(0.5, -1.7, 0.7), gr=160):
    o = join(objs, "i_" + name)
    if len(sys.argv) < 2 or name in sys.argv[1:]:
        render_icon(os.path.join(I, name + ".png"), [o], gr, cam_dir=blick)
    o.hide_render = True
    bpy.data.objects.remove(o)


for o in list(teile):
    bpy.data.objects.remove(o)
symbol("u_treue", muenze(0.5, 0.16) + drehe(muenze(0.3, 0.12, ""), (0, 0, 0.3), (0.52, 0.12, -0.36)) + drehe(muenze(0.24, 0.12, ""), (0, 0, -0.3), (-0.5, -0.12, -0.42)))
# Rinden-Presse: gebogenes Rindenstück, aus dem Taler springen
r = []
for k in range(7):
    a = math.pi * (0.05 + k / 6 * 0.9)
    r.append(box((0.36, 0.9, 0.16), (math.cos(a) * 0.55, 0, -math.sin(a) * 0.45 + 0.1), RINDE if k % 2 else HOLZ, 0.03, rot=(0, a + math.pi / 2, 0)))
for (x, y, z, ry) in ((-0.2, 0, 0.1, 0.3), (0.2, -0.1, 0.18, -0.3), (0.0, 0.0, 0.5, 0.2), (0.32, 0.05, 0.75, 0.6), (-0.3, 0, 0.82, -0.5)):
    r += drehe(muenze(0.2, 0.08, ""), (0, ry, ry), (x, y, z))
symbol("u_rinde", r, (0.7, -1.5, 0.9))
# Rückenwind: Stiefel mit Flügel
st = [box((0.42, 0.42, 0.75), (0, 0.18, 0.55), LEDER, 0.06), box((0.44, 0.95, 0.34), (0, -0.08, 0.22), LEDER, 0.08), box((0.48, 1.0, 0.1), (0, -0.08, 0.03), SOHLE, 0.02), box((0.5, 0.5, 0.14), (0, 0.18, 0.93), ROT, 0.04)]
for k in range(4):
    st.append(box((0.07, 0.62 - k * 0.1, 0.17), (0.27, 0.5 + 0.05 * k, 0.86 - k * 0.15), WEISS, 0.03, rot=(0.5 - k * 0.12, 0, 0)))
for (y, z, l) in ((0.95, 0.15, 0.4), (1.05, 0.4, 0.28)):
    st.append(box((0.07, l, 0.07), (0.1, y, z), BLAU, 0.02))
symbol("u_wind", st, (1.7, -0.45, 0.5))
# Langer Atem: pustende Wolke
w = wolke(WEISS, 1.0) + [ico(0.07, (-0.2, -0.47, 0.1), DUNKEL, 2, (1, 0.6, 1.4)), ico(0.07, (0.2, -0.47, 0.1), DUNKEL, 2, (1, 0.6, 1.4)), ico(0.1, (-0.36, -0.43, -0.08), HAUTROT, 1, (1, 0.5, 0.7)), ico(0.1, (0.36, -0.42, -0.08), HAUTROT, 1, (1, 0.5, 0.7)), cyl(0.09, 0.14, (0, -0.52, -0.12), DUNKEL, 8, rot=(math.pi / 2, 0, 0))]
for k in range(3):
    w.append(box((0.07, 0.42 - 0.08 * abs(k - 1), 0.07), (-0.16 + 0.16 * k, -0.95, -0.14 - 0.03 * abs(k - 1)), BLAU, 0.02, rot=(0, 0, 0.3 * (k - 1))))
symbol("u_atem", w, (0.9, -1.5, 0.35))
# Zielauge: Ring mit vier Pfeilen
bpy.ops.mesh.primitive_torus_add(major_radius=0.42, minor_radius=0.09, major_segments=20, minor_segments=6, rotation=(math.pi / 2, 0, 0))
z = [bpy.context.active_object]; z[0].data.materials.append(CYAN)
z.append(ico(0.15, (0, 0, 0), CYAN, 1))
for k in range(4):
    a = k * math.pi / 2 + math.pi / 4
    z += drehe([prism([(-0.2, 0.95), (0.0, 0.56), (0.2, 0.95)], 0.16, m=GOLD, plane='XZ', bevel=0.02)], (0, a, 0))
symbol("u_ziel", z, (0.35, -1.7, 0.25))
# Trupp-Kraft: Helm vor zwei gekreuzten Äxten
def helm(loc, s=1.0):
    return drehe([ico(0.5, (0, 0, 0), GELB, 2, (1, 1.1, 0.8)), cyl(0.62, 0.1, (0, -0.05, -0.08), GELB, 14), box((0.16, 1.05, 0.12), (0, 0, 0.36), GELB, 0.03), box((0.3, 0.1, 0.24), (0, -0.52, 0.14), ROT, 0.03)], (0, 0, 0), loc, s)
symbol("u_trupp", drehe(axt(), (0, 0.7, 0), (0.45, 0.3, 0.55), 0.75) + drehe(axt(), (0, 0.7, math.pi), (-0.45, 0.4, 0.55), 0.75) + helm((0, -0.3, -0.1), 0.95), (0.15, -1.7, 0.45))
# Trupp-Geduld: Sanduhr mit Helm
uhr = [cyl(0.5, 0.12, (0, 0, -0.62), HOLZ, 10, bevel=0.02), cyl(0.5, 0.12, (0, 0, 0.62), HOLZ, 10, bevel=0.02), cyl(0.36, 0.52, (0, 0, -0.29), WASSER, 10, r2=0.07), cyl(0.07, 0.52, (0, 0, 0.29), WASSER, 10, r2=0.36),
       cyl(0.38, 0.2, (0, 0, -0.46), SAND, 10, r2=0.27), cyl(0.21, 0.14, (0, 0, 0.36), SAND, 10, r2=0.3)]
for k in range(3):
    a = k * math.tau / 3 + 0.5
    uhr.append(cyl(0.05, 1.2, (math.cos(a) * 0.43, math.sin(a) * 0.43, 0), HOLZ, 6))
symbol("u_zeit", uhr + helm((0, 0, 0.85), 0.72), (0.4, -1.7, 0.45))
# Schneller Kopf: Glühbirne mit Blitz
b = [ico(0.5, (0, 0, 0.3), BIRNE, 2), cyl(0.24, 0.3, (0, 0, -0.2), BIRNE, 10, r2=0.4), cyl(0.25, 0.09, (0, 0, -0.4), SILBER, 10), cyl(0.23, 0.09, (0, 0, -0.51), SILBER, 10), cyl(0.2, 0.09, (0, 0, -0.62), SILBER, 10, r2=0.23), cyl(0.09, 0.08, (0, 0, -0.7), DUNKEL, 8)]
b += [prism([(0.1, 0.62), (-0.2, 0.24), (0.0, 0.24)], 0.12, (0, -0.52, 0), LILA, plane='XZ'), prism([(0.2, 0.36), (0.0, 0.36), (-0.1, -0.04)], 0.12, (0, -0.52, 0), LILA, plane='XZ')]
for k in range(5):
    a = math.pi * (k / 4)
    b.append(box((0.24, 0.09, 0.09), (math.cos(a) * 0.82, 0, 0.32 + math.sin(a) * 0.76), GOLD, 0.02, rot=(0, -a, 0)))
symbol("u_kopf", b, (0.25, -1.7, 0.25))
# Angel-Ruhe: Pose auf ruhigem Wasser
an = [cyl(0.85, 0.08, (0, 0, -0.2), WASSER, 16), ico(0.34, (0, 0, 0.1), ROT, 2), cyl(0.345, 0.12, (0, 0, 0.02), WEISS, 12), ico(0.32, (0, 0, -0.02), WEISS, 2), cyl(0.045, 0.45, (0, 0, 0.55), HOLZ, 6), ico(0.08, (0, 0, 0.8), GELB, 1)]
for rr in (0.55, 0.78):
    bpy.ops.mesh.primitive_torus_add(major_radius=rr, minor_radius=0.03, major_segments=20, minor_segments=4, location=(0, 0, -0.15))
    t = bpy.context.active_object; t.data.materials.append(WEISS); an.append(t)
symbol("u_angel", an, (0.5, -1.5, 0.8))
symbol("u_setzling", stumpf(0.5, 0.4) + drehe(spross(), (0, 0, math.pi / 2 + 0.2), (0, 0, 0.4), 1.45), (0.5, -1.6, 0.6))

# Fähigkeiten (dunkle Kachel): groß und klar
sp = []
for i in range(26):
    t = i / 25
    a = t * math.tau * 2.0
    rr = 0.35 + 0.6 * t
    sp.append(box((0.3, 0.1, 0.13), (math.cos(a) * rr, math.sin(a) * rr, -0.7 + t * 1.3), BLAU if i % 3 else WEISS, 0.03, rot=(0, 0, a + math.pi / 2)))
symbol("ab_wirbel", sp + drehe(axt(), (0, 0.25, 0.3), (0, 0, 0.35), 0.75), (0.5, -1.6, 0.8))
ap = drehe(axt(), (0, 0.6, 0), (0.1, 0, 0.75), 0.62)
for (x, y) in ((-0.95, 0.0), (0.0, 0.5), (0.95, 0.0)):
    ap += drehe(stumpf(0.3, 0.45), (0, 0, x), (x, y, -0.75))
for i in range(11):
    t = i / 10
    ap.append(ico(0.07, (-0.95 + 1.9 * t, -0.1, -0.12 + 0.5 * abs(math.sin(t * math.tau))), GLUT, 1))
symbol("ab_abprall", ap, (0.2, -1.7, 0.6))
so = [cyl(0.8, 0.1, (0, 0, 0), CYAN, 18), cyl(0.62, 0.12, (0, 0, 0.0), mat("Loch", (0.05, 0.1, 0.12)), 18)]
for k, (x, y, z, ry) in enumerate(((-0.55, 0, 0.7, 0.7), (0.5, 0.1, 0.55, -0.6), (0.0, 0.0, 0.35, 0.15), (0.1, 0.1, 1.0, 1.2))):
    so += drehe([cyl(0.15, 0.6, (0, 0, 0), RINDE, 9), cyl(0.12, 0.62, (0, 0, 0), KERN, 9)], (0, ry, 0), (x, y, z))
symbol("ab_sog", so, (0.3, -1.5, 0.8))
sf = drehe([box((0.42, 0.42, 0.75), (0, 0.18, 0.55), LEDER, 0.06), box((0.44, 0.95, 0.34), (0, -0.08, 0.22), LEDER, 0.08), box((0.48, 1.0, 0.1), (0, -0.08, 0.03), SOHLE, 0.02), box((0.5, 0.5, 0.14), (0, 0.18, 0.93), ROT, 0.04)], (0.0, 0, 0.9), (0, 0, 0.15), 1.0)
for (x, y, s, a) in ((-0.75, -0.2, 0.75, 0.5), (0.75, 0.05, 0.85, -0.5), (0.35, -0.75, 0.6, 0.2), (-0.4, 0.6, 0.6, 2)):
    sf += drehe(scholle(1.0), (0, 0.35 * (1 if x > 0 else -1), a), (x, y, -0.15), s)
symbol("ab_stampf", sf, (0.35, -1.6, 0.75))
wk = [box((0.8, 0.72, 0.78), (0, 0, 0), HAUTROT, 0.12), box((0.86, 0.5, 0.5), (0, -0.2, -0.38), BART, 0.12), box((0.36, 0.12, 0.1), (0, -0.46, -0.24), WEISS, 0.02), box((0.2, 0.2, 0.2), (0, -0.44, -0.02), HAUTROT, 0.05),
      box((0.34, 0.1, 0.12), (-0.21, -0.4, 0.24), BART, 0.02, rot=(0, 0.45, 0)), box((0.34, 0.1, 0.12), (0.21, -0.4, 0.24), BART, 0.02, rot=(0, -0.45, 0)), ico(0.075, (-0.2, -0.38, 0.1), DUNKEL, 1), ico(0.075, (0.2, -0.38, 0.1), DUNKEL, 1),
      box((0.86, 0.78, 0.2), (0, 0, 0.44), ROT, 0.05), box((0.7, 0.62, 0.22), (0, 0, 0.6), ROT, 0.08)]
for s in (-1, 1):
    wk += [box((0.14, 0.22, 0.24), (s * 0.44, 0, 0.0), HAUT, 0.04)] + wolke(WEISS, 0.32, (s * 0.78, 0, 0.12)) + wolke(WEISS, 0.42, (s * 1.02, 0, 0.42))
symbol("ab_wut", wk, (0.2, -1.7, 0.25))
symbol("ab_riese", drehe(axt(GLUT), (0, 1.25, 0), (0.0, 0, 0.7), 1.0) + drehe(scholle(0.7), (0, -0.4, 0.3), (-0.65, 0, -0.5), 0.8) + drehe(scholle(0.7), (0, 0.4, 0.3), (0.7, 0, -0.5), 0.8) + drehe(stumpf(0.55, 0.5), (0, 0, 0), (0, 0, -0.55)), (0.3, -1.7, 0.45))
print("OK koennen")
