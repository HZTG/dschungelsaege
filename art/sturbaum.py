# Update 158 Hacken: der sture Baum (Gesicht, Ast-Arme), Funde im Stamm, weiche Stelle in der Rinde, Knubbelnase.
# Blender: z oben, Gesicht +Y (= Godot -Z). 1 Einheit = Gesichtsgröße (sturbaum.gd streckt auf die Stammdicke).
# Rinde-Teile heißen "Bark...": sturbaum.gd färbt sie in der Farbe des Baums. -> models/sturbaum.glb
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
from figur_kit import glied, huelle, knolle, kugel
random.seed(158)
D = os.path.dirname(os.path.abspath(__file__))
reset()
B = mat("BarkStur", (0.62, 0.62, 0.62)); BD = mat("BarkSturDunkel", (0.42, 0.42, 0.42)); BL = mat("BarkSturHell", (0.8, 0.8, 0.8))
WEISS = mat("EyeWhite", (0.98, 0.97, 0.92)); SCHW = mat("Pupil", (0.07, 0.05, 0.05)); GLANZ = mat("EyeGlanz", (1, 1, 1))
HOHL = mat("MundHohl", (0.16, 0.06, 0.05)); ZAHN = mat("Tooth", (0.98, 0.93, 0.78)); ZUNGE = mat("Zunge", (0.9, 0.38, 0.38))
MOOS = mat("Moss", (0.36, 0.55, 0.2)); LAUB = mat("LeafStur", (0.42, 0.7, 0.24)); LAUBD = mat("LeafSturD", (0.28, 0.54, 0.2))
NASE = mat("Knubbel", (0.86, 0.5, 0.36)); NASED = mat("KnubbelD", (0.7, 0.36, 0.27))
SPAN = mat("Stirnholz", (0.96, 0.8, 0.55)); SPAND = mat("StirnholzD", (0.78, 0.55, 0.3)); HARZ = mat("HarzGlut", (1.0, 0.62, 0.12))
ROST = mat("RostEisen", (0.62, 0.36, 0.22)); EISEN = mat("EisenAlt", (0.55, 0.57, 0.6)); STIEL = mat("StielAlt", (0.6, 0.42, 0.24))
LEDER = mat("Leder", (0.45, 0.26, 0.13)); LEDERD = mat("LederD", (0.28, 0.16, 0.09)); GLAS = mat("Flasche", (0.35, 0.7, 0.5)); PAPIER = mat("Papier", (0.95, 0.9, 0.74))
KORK = mat("Kork", (0.75, 0.55, 0.35)); BERN = mat("Bernstein", (1.0, 0.62, 0.12)); BERND = mat("BernsteinD", (0.85, 0.42, 0.06)); BLAU = mat("Tuch", (0.8, 0.2, 0.18))
WHOLZ = mat("WeichHolz", (1.0, 0.33, 0.08)); WSPLIT = mat("WeichSplitter", (1.0, 0.72, 0.3))  # rotoranges Harz: nie mit der hellen Kerbe zu verwechseln
out = []
V = Vector


def ringwulst(cx, cz, rx, rz, dick, m, n=10, y=0.0, tief=0.12):
    """Rindenwulst um ein Loch (Auge, Mund)"""
    t = []
    for i in range(n):
        a = i / n * math.tau
        t.append((cx + math.cos(a) * rx, y, cz + math.sin(a) * rz))
    t.append(t[0]); t.append(t[1])
    return glied(t, [dick] * len(t), m, 5)


# ---- Gesicht: Wülste um die Augenhöhlen, Backen, Kinn. Sitzt halb im Stamm (y = 0 ist die Rinde)
g = [ringwulst(s * 0.3, 0.28, 0.235, 0.25, 0.085, B, 10, 0.03) for s in (-1, 1)]
g += [knolle((s * 0.43, -0.02, -0.12), 0.2, 0.15, 0.17, B, 8, 4) for s in (-1, 1)]          # Backen
g += [knolle((0, -0.03, -0.62), 0.3, 0.15, 0.16, B, 8, 4)]                                 # Kinn
g += [box((0.13, 0.12, 0.5), (s * 0.66, -0.06, 0.05 + 0.1 * s), BD, 0.03, rot=(0, 0.1 * s, 0)) for s in (-1, 1)]  # Rindenrippen außen
g += [box((0.1, 0.1, 0.34), (x, -0.02, 0.74 + abs(x) * 0.2), BD, 0.03, rot=(0, x * 0.8, 0)) for x in (-0.24, 0.02, 0.27)]  # Stirnfalten
out.append(join(g, "StGesicht"))
# ---- Augen einzeln (Ursprung Augenmitte), Lid als Halbschale dreht um x
out.append(join([knolle((0, 0, 0), 0.215, 0.155, 0.225, WEISS, 10, 6)], "StAuge"))
out.append(join([knolle((0, 0, 0), 0.105, 0.05, 0.115, SCHW, 9, 4), kugel((-0.035, 0.035, 0.045), 0.034, GLANZ, 1, 0.7, 1)], "StPupille"))
bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=8, radius=0.245)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.02], context='VERTS')
kante = [e for e in bm.edges if e.is_boundary]; bmesh.ops.contextual_create(bm, geom=kante)
for v in bm.verts: v.co.y *= 0.86
me = bpy.data.meshes.new("lid"); bm.to_mesh(me); bm.free(); lo = bpy.data.objects.new("lid", me); bpy.context.scene.collection.objects.link(lo); lo.data.materials.append(BL)
out.append(join([lo], "StLid"))
br = [box((0.2, 0.17, 0.13), (x, 0.02, 0.05 * math.cos(x * 5)), MOOS if i % 2 else LAUBD, 0.035, rot=(0.2, 0.1 - x, 0.1 * i)) for i, x in enumerate((-0.22, -0.08, 0.07, 0.21))]
br += [box((0.07, 0.1, 0.16), (x, 0.03, 0.1), MOOS, 0.02, rot=(0.1, x * 2, 0)) for x in (-0.15, 0.13)]
out.append(join(br, "StBraue"))
nase = lambda: [knolle((0, 0.13, -0.03), 0.17, 0.19, 0.17, NASE, 9, 5), knolle((-0.11, 0.08, -0.09), 0.09, 0.1, 0.08, NASED, 7, 4), knolle((0.11, 0.08, -0.09), 0.09, 0.1, 0.08, NASED, 7, 4),
                kugel((0.07, 0.29, 0.05), 0.035, NASED)]
out.append(join(nase(), "StNase"))
# ---- drei Münder (Ursprung Mundmitte)
def mund(pts_oben, pts_unten, m=HOHL, y=0.07):
    p = pts_oben + pts_unten[::-1]
    return prism([(x, z) for (x, z) in p], 0.1, (0, y, 0), m, plane='XZ')
bogen = lambda b, h, z, n=7: [(-b + 2 * b * i / (n - 1), z + h * (1 - ((2 * i / (n - 1)) - 1) ** 2)) for i in range(n)]
gr = [mund(bogen(0.36, -0.07, 0.07), bogen(0.36, -0.27, 0.06)), glied([(x, 0.1, z) for (x, z) in bogen(0.4, -0.31, 0.09)], [0.035, 0.05, 0.06, 0.065, 0.06, 0.05, 0.035], B, 5)]
gr += [box((0.11, 0.07, 0.1), (x, 0.13, 0.0 - (0.36 - abs(x)) * 0.12), ZAHN, 0.015) for x in (-0.2, -0.07, 0.19)]  # eine Lücke
gr += [kugel((s * 0.41, 0.09, 0.1), 0.06, BL) for s in (-1, 1)]
out.append(join(gr, "StMundGrins"))
kreis = [(0.24 * math.cos(i / 10 * math.tau), 0.27 * math.sin(i / 10 * math.tau) - 0.02) for i in range(10)]
au = [prism(kreis, 0.1, (0, 0.06, 0), HOHL, plane='XZ'), ringwulst(0, -0.02, 0.27, 0.3, 0.055, B, 10, 0.09), kugel((0, 0.09, -0.17), 0.13, ZUNGE, 1.1, 0.5, 0.6),
      box((0.12, 0.07, 0.1), (-0.07, 0.13, 0.19), ZAHN, 0.015), box((0.1, 0.07, 0.08), (0.08, 0.13, 0.19), ZAHN, 0.015)]
out.append(join(au, "StMundAuf"))
sm = [glied([(x, 0.08, z) for (x, z) in bogen(0.26, 0.13, -0.04)], [0.04, 0.05, 0.055, 0.055, 0.055, 0.05, 0.04], HOHL, 5), knolle((0, 0.11, -0.1), 0.2, 0.13, 0.085, NASED, 8, 4)]
out.append(join(sm, "StMundSchmoll"))
out.append(join([prism([(-0.1, 0.0), (0.1, 0.0), (0.12, -0.2), (0.06, -0.3), (-0.06, -0.3), (-0.12, -0.2)], 0.06, (0, 0.17, 0), ZUNGE, plane='XZ'),
                 box((0.02, 0.02, 0.2), (0, 0.205, -0.12), NASED)], "StZunge"))
# ---- Arme: Schulter im Ursprung, zeigen nach +X. Links wird gespiegelt.
oa = [glied([(-0.12, 0, 0), (0.12, 0, 0.02), (0.42, 0, 0.03), (0.78, 0, 0)], [0.19, 0.17, 0.135, 0.125], B, 7), kugel((0.8, 0, 0), 0.15, BD),
      glied([(0.3, -0.05, 0.1), (0.36, -0.12, 0.3)], [0.045, 0.015], BD, 5), kugel((0.37, -0.13, 0.34), 0.1, LAUB, 1.2, 1, 0.8)]
out.append(join(oa, "StOberarm"))
out.append(join([knolle((0, 0, 0.0), 0.22, 0.17, 0.17, BL, 9, 5), glied([(-0.16, 0.06, 0.05), (0, 0.13, 0.12), (0.14, 0.07, 0.07)], [0.014, 0.022, 0.012], BD, 4)], "StBizeps"))
ua = [glied([(0, 0, 0), (0.25, 0, 0.0), (0.62, 0, 0)], [0.12, 0.145, 0.095], B, 7), knolle((0.2, 0, 0.02), 0.17, 0.15, 0.14, B, 8, 4)]
ua += [kugel((0.55, 0.09 * math.cos(a), 0.09 * math.sin(a)), 0.1, LAUB if i % 2 else LAUBD, 1, 1, 0.9) for i, a in enumerate((0.3, 1.9, 3.6, 5.0))]  # Blatt-Manschette
out.append(join(ua, "StUnterarm"))
ha = [kugel((0.1, 0, 0), 0.13, B, 1.1, 0.8, 1)]
for k in range(3):
    z = (k - 1) * 0.09
    ha.append(glied([(0.16, 0, z), (0.3, 0.02, z * 1.5), (0.4, 0.06, z * 1.7)], [0.055, 0.048, 0.03], BD, 5))
ha.append(glied([(0.08, 0.06, 0.06), (0.14, 0.17, 0.12), (0.22, 0.2, 0.16)], [0.055, 0.045, 0.028], BD, 5))
out.append(join(ha, "StHand"))
# ---- Knubbelnase zum Mitnehmen (steht am Boden)
kn = nase(); 
for o in kn: o.location.y -= 0.08; o.location.z += 0.2
kn += [glied([(0, -0.02, 0.33), (0.03, -0.02, 0.43)], [0.03, 0.02], STIEL, 5), box((0.17, 0.09, 0.025), (0.12, -0.02, 0.44), LAUB, 0.008, rot=(0.2, 0.35, 0.3))]
out.append(join(kn, "Knubbelnase"))
# ---- Funde: stecken im Stamm, Ursprung an der Rinde, ragen nach +Y heraus. 1 Einheit = 1 Meter
def riss(b=0.16): return [ringwulst(0, 0, b, b * 0.8, 0.035, SPAN, 8, 0.0)]
out.append(join(riss(0.13) + [box((0.05, 0.3, 0.3), (0, 0.06, 0.0), ROST, 0.012, taper=(1, 0.8)), box((0.09, 0.14, 0.16), (0, 0.2, 0.0), ROST, 0.02),
    glied([(0, 0.2, 0.08), (0, 0.24, -0.3), (0.02, 0.33, -0.62)], [0.03, 0.033, 0.04], STIEL, 6), box((0.09, 0.09, 0.07), (0, 0.24, -0.25), BLAU, 0.015)], "FundAxt"))
out.append(join(riss(0.17) + [glied([(0, -0.05, 0.0), (0, 0.16, 0.0), (0, 0.3, -0.02)], [0.11, 0.115, 0.12], LEDER, 8), knolle((0, 0.33, 0.11), 0.105, 0.11, 0.18, LEDER, 8, 4),
    box((0.2, 0.06, 0.42), (0, 0.44, 0.09), LEDERD, 0.03), box((0.24, 0.05, 0.24), (0, 0.04, 0), LEDERD, 0.02), box((0.05, 0.03, 0.05), (0, 0.33, 0.29), EISEN)], "FundStiefel"))
out.append(join(riss(0.12) + [glied([(0, -0.02, 0), (0, 0.16, 0), (0, 0.26, 0), (0, 0.33, 0), (0, 0.44, 0)], [0.1, 0.1, 0.09, 0.045, 0.045], GLAS, 8),
    cyl(0.04, 0.09, (0, 0.47, 0), KORK, 7, rot=(math.pi / 2, 0, 0)), box((0.215, 0.14, 0.09), (0, 0.1, 0), PAPIER, 0.01)], "FundFlasche"))
hu = [(0.15 * math.cos(a), 0.09 + 0.05 * math.sin(a), 0.17 * math.sin(a)) for a in [math.radians(x) for x in range(-50, 231, 28)]]
out.append(join([glied(hu, [0.03] + [0.042] * (len(hu) - 2) + [0.03], EISEN, 5)] + [kugel((p[0], p[1] + 0.04, p[2]), 0.015, SCHW) for p in hu[1:-1:2]] + [box((0.03, 0.09, 0.03), (0, 0.06, 0.17), ROST)], "FundHufeisen"))
out.append(join(riss(0.17) + [knolle((0, 0.05, 0.0), 0.15, 0.14, 0.17, BERN, 7, 4), knolle((0.03, 0.07, -0.19), 0.06, 0.07, 0.1, BERND, 6, 4), box((0.05, 0.02, 0.03), (0.0, 0.18, 0.03), SCHW, 0.008, rot=(0, 0.5, 0))], "FundBernstein"))
# ---- weiche Stelle: aufgeplatzte Rinde (helles Holz, Risse, Harzrand). Radius etwa 0.2, schaut nach +Y (look_at dreht -Z = +Y hin)
stern = [(x * 1.3, z * 0.72) for (x, z) in [(0.01, 0.33), (0.05, 0.24), (0.1, 0.25), (0.115, 0.13), (0.16, 0.08), (0.12, 0.0), (0.15, -0.1), (0.09, -0.15), (0.085, -0.25), (0.03, -0.21),
         (-0.02, -0.32), (-0.055, -0.2), (-0.11, -0.19), (-0.1, -0.08), (-0.16, -0.02), (-0.115, 0.07), (-0.13, 0.18), (-0.06, 0.19), (-0.045, 0.27)]]  # Update 179: fast rund, vorher sah es in die Länge gezogen aus (Adrian)
out.append(join([prism([(x * 1.14, z * 1.08) for (x, z) in stern], 0.02, (0, 0.0, 0), HARZ, plane='XZ')], "WeichRand"))
w = [prism(stern, 0.03, (0, 0.008, 0), WHOLZ, plane='XZ')]
for (x, z, h, b) in [(-0.075, 0.02, 0.15, 0.02), (0.015, -0.02, 0.25, 0.028), (0.085, 0.035, 0.12, 0.018)]:  # dunkle Faser-Risse
    w.append(prism([(x, z + h / 2), (x + b / 2, z + h * 0.15), (x + b * 0.35, z - h * 0.2), (x - b * 0.1, z - h / 2), (x - b / 2, z - h * 0.1), (x - b * 0.3, z + h * 0.2)], 0.034, (0, 0.014, 0), LEDERD, plane='XZ'))
for (x, z, h) in [(-0.13, -0.04, 0.09), (0.06, 0.09, 0.1), (0.14, -0.04, 0.08)]:  # aufstehende Splitter
    w.append(prism([(x, z + h / 2), (x + 0.018, z - h / 2), (x - 0.018, z - h / 2)], 0.034, (0, 0.014, 0), WSPLIT, plane='XZ'))
out.append(join(w, "Weich"))
export(os.path.join(D, "..", "models", "sturbaum.glb"))
if "--bild" in sys.argv:
    render_icon(os.path.join(D, "..", "icons", "item_knubbel.png"), [o for o in out if o.name == "Knubbelnase"], 128, cam_dir=(0.5, 1.6, 0.5))
    z = sys.argv[sys.argv.index("--bild") + 1]
    x = 0
    for i, o in enumerate(out):
        o.location = ((i % 7) * 1.5, 0, -(i // 7) * 1.5)
    bpy.context.view_layer.update()
    render_icon(z, out, 1100, cam_dir=(0.12, 1.6, 0.25))
print("OK", {o.name: len(o.data.polygons) for o in out})
