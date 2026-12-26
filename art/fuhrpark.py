# Update 203: Schubkarre und Holzlaster wachsen in 4 Stufen (fuhrpark.gd). Karre: je Stufe ein ganzes Modell. Laster: je Stufe ein Teil, das dazukommt.
# Blender: z oben, vorne = +Y (im Spiel -z). Die Plätze der Stämme stehen in fuhrpark.gd (KARRE_LAGE, LASTER_LAGE).
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rund_kit import *
reset()
D = os.path.dirname(os.path.abspath(__file__))
IRON = mat("Iron", (0.28, 0.28, 0.31), 0.8, 0.4); GOLD = mat("GoldKnauf", (1.0, 0.76, 0.24), 0.4, 0.4); STEEL = mat("Stahl", (0.75, 0.77, 0.8), 0.9, 0.25)
WD = mat("WoodDark", (0.36, 0.22, 0.11)); WM = mat("WoodMid", (0.58, 0.38, 0.21)); WL = mat("WoodLight", (0.76, 0.54, 0.32))
RED = mat("Rot", (0.78, 0.22, 0.16)); BLUE = mat("StoffBlau", (0.2, 0.47, 0.8)); GREEN = mat("Gruen", (0.27, 0.52, 0.3)); RUB = mat("Gummi", (0.13, 0.12, 0.12))
LACK = mat("LackOrange", (0.95, 0.47, 0.13)); CREAM = mat("LackCreme", (0.99, 0.9, 0.68)); GLOW = mat("Scheinwerfer", (1.0, 0.95, 0.7), emit=(1.0, 0.9, 0.6))
P = math.pi
out = []

def rad(x, y, r):
    return [cyl(r, 0.1, (x, y, r), RUB, 14, rot=(0, P / 2, 0)), cyl(r * 0.45, 0.13, (x, y, r), IRON, 8, rot=(0, P / 2, 0))]

def karre(name, w, l, hoch, farbe, raeder, extra=()):
    """w = halbe Breite innen, l = Länge innen, hoch = Höhe der Wände. Boden oben bei 0.54, hinten innen bei y -0.42"""
    v = -0.42 + l; m = -0.42 + l / 2; z = 0.54 + hoch / 2
    k = [box((2 * w + 0.06, l + 0.02, 0.08), (0, m, 0.5), WM, 0.01)]
    n = 0.12  # die Wände lehnen etwas nach außen
    for s in (-1, 1):
        a = s * (w + 0.035 + math.tan(n) * hoch / 2)
        k.append(box((0.07, l + 0.06, hoch), (a, m, z), farbe, 0.01, rot=(0, s * n, 0)))
        for h in (0.25, 0.75):
            k.append(box((0.02, l + 0.08, 0.05), (s * (w + 0.075 + math.tan(n) * hoch * h), m, 0.54 + hoch * h), WL))
        k.append(box((0.07, 2.1, 0.07), (s * 0.3, -0.1, 0.42), WD, 0.01, rot=(-0.12, 0, 0)))
        k.append(cyl(0.045, 0.22, (s * 0.3, -1.2, 0.55), RUB, 8, rot=(P / 2, 0, 0)))
        k.append(box((0.05, 0.05, 0.42), (s * 0.3, -0.55, 0.2), WD, rot=(0.15, 0, 0)))
    b = 2 * (w + math.tan(n) * hoch) + 0.06
    k.append(box((b, 0.07, hoch), (0, v + 0.035 + math.tan(0.2) * hoch / 2, z), farbe, 0.01, rot=(-0.2, 0, 0)))
    k.append(box((b, 0.07, hoch * 0.9), (0, -0.455 - math.tan(0.12) * hoch / 2, 0.54 + hoch * 0.45), farbe, 0.01, rot=(0.12, 0, 0)))
    for x, y, r in raeder: k += rad(x, y, r)
    for y in sorted({(y, r) for _, y, r in raeder}):
        br = max(abs(x) for x, yy, _ in raeder if yy == y[0])
        k.append(box((max(0.62, 2 * br), 0.05, 0.05), (0, y[0], y[1]), IRON))
    k += list(extra)
    out.append(join(k, name))

def ecken(w, l, hoch, m, z, g=0.1):
    """Beschläge an den vier Ecken der Wanne"""
    return [box((g, g, 0.12), (s * (w + 0.05 + math.tan(0.12) * (z - 0.54)), y, z), m, 0.01) for s in (-1, 1) for y in (-0.47 - 0.1 * (z - 0.54), -0.42 + l + 0.06 + 0.2 * (z - 0.54))]

# 1: höhere Bretter und Eisenecken
karre("Karre1", 0.43, 1.04, 0.62, RED, [(0, 0.98, 0.28)], ecken(0.43, 1.04, 0.62, IRON, 0.66) + ecken(0.43, 1.04, 0.62, IRON, 1.08) + [box((1.0, 0.03, 0.1), (0, 0.75, 0.93), WL, rot=(-0.2, 0, 0))])
# 2: breite Wanne, zwei Räder vorn
karre("Karre2", 0.56, 1.04, 0.62, BLUE, [(s * 0.34, 0.98, 0.28) for s in (-1, 1)], ecken(0.56, 1.04, 0.62, IRON, 0.66) + ecken(0.56, 1.04, 0.62, IRON, 1.08) + [box((0.3, 0.1, 0.14), (0, 0.9, 0.42), IRON, 0.02)])
# 3: lange Wanne mit zwei Achsen, vorn eine Laterne
LANG = [(s * 0.46, y, 0.2) for s in (-1, 1) for y in (0.25, 1.0)]
lampe = [box((0.05, 0.16, 0.05), (0, 1.55, 1.12), IRON), box((0.2, 0.2, 0.04), (0, 1.64, 1.06), IRON, 0.01), box((0.14, 0.14, 0.18), (0, 1.64, 0.95), GLOW, 0.02), box((0.18, 0.18, 0.04), (0, 1.64, 0.85), IRON, 0.01)]
karre("Karre3", 0.56, 1.8, 0.62, GREEN, LANG, ecken(0.56, 1.8, 0.62, STEEL, 0.66) + ecken(0.56, 1.8, 0.62, STEEL, 1.08) + lampe)
# 4: noch höher, Gold an Ecken und Kanten, vorn ein goldenes Sägeblatt
g = ecken(0.56, 1.8, 0.8, GOLD, 0.66, 0.12) + ecken(0.56, 1.8, 0.8, GOLD, 1.0, 0.12) + ecken(0.56, 1.8, 0.8, GOLD, 1.3, 0.13)
g += [box((0.1, 1.95, 0.05), (s * 0.695, 0.49, 1.35), GOLD, 0.01) for s in (-1, 1)]
g += [cyl(0.24, 0.05, (0, 1.56, 0.97), GOLD, 14, rot=(P / 2 - 0.2, 0, 0)), cyl(0.08, 0.08, (0, 1.57, 0.97), RED, 8, rot=(P / 2 - 0.2, 0, 0))]
for i in range(10):
    a = i * P / 5
    g.append(box((0.09, 0.04, 0.09), (math.cos(a) * 0.245, 1.56 + math.sin(a) * 0.05, 0.97 + math.sin(a) * 0.24), GOLD, rot=(0, -a + 0.785, 0)))
karre("Karre4", 0.56, 1.8, 0.8, RED, LANG, g)

# ---- Laster (art/handel.py): Ladefläche oben z 1.08, Rungen bei x 1.3, y -3.6 -2.3 -1.0 0.3, bisher 2.5 hoch
RUNGEN = (-3.6, -2.3, -1.0, 0.3)
def teil(p, name): out.append(farben_in_ecken(join(p, name)))  # Farbe wie der Laster selbst
# 1: höhere Rungen mit Längsholz, höhere Stirnwand
p = [box((2.3, 0.1, 0.72), (0, 0.78, 3.0), LACK, 0.02)] + [box((0.1, 0.14, 0.8), (x, 0.78, 3.0), CREAM, 0.02) for x in (-0.9, 0, 0.9)]
for s in (-1, 1):
    for y in RUNGEN:
        p += [box((0.13, 0.13, 0.9), (s * 1.31, y, 2.88), WM, 0.02), box((0.24, 0.24, 0.32), (s * 1.31, y, 2.46), IRON, 0.02), box((0.16, 0.16, 0.08), (s * 1.31, y, 3.34), IRON, 0.02)]
    p.append(box((0.07, 4.2, 0.12), (s * 1.31, -1.65, 3.0), WD, 0.02))
teil(p, "LasterStufe1")
# 2: Bordwände außen, Werkzeugkästen unter der Ladefläche
p = []
for s in (-1, 1):
    for z, m in ((1.5, LACK), (1.78, CREAM), (2.06, LACK)):
        p.append(box((0.06, 4.2, 0.25), (s * 1.4, -1.65, z), m, 0.01))
    p += [box((0.05, 0.16, 0.95), (s * 1.44, y, 1.72), IRON, 0.01) for y in (-3.0, -1.65, -0.3)]
    p += [box((0.42, 0.75, 0.46), (s * 1.12, -0.52, 0.62), IRON, 0.03), box((0.04, 0.6, 0.06), (s * 1.34, -0.52, 0.7), STEEL, 0.01)]
teil(p, "LasterStufe2")
# 3: Bügel über der Ladung, Lampen an den Rungen, hinten rote Fähnchen
p = []
for y in RUNGEN:
    p.append(box((2.76, 0.12, 0.1), (0, y, 3.95), IRON, 0.02))
    for s in (-1, 1):
        p.append(box((0.12, 0.12, 0.62), (s * 1.31, y, 3.65), IRON, 0.02))
for s in (-1, 1):
    p.append(box((0.08, 4.1, 0.08), (s * 1.31, -1.65, 3.62), IRON, 0.02))
    for y in (-2.95, -0.35):
        p += [box((0.16, 0.2, 0.2), (s * 1.42, y, 3.42), GLOW, 0.02), box((0.2, 0.24, 0.05), (s * 1.42, y, 3.545), IRON, 0.01)]
    p += [box((0.03, 0.42, 0.26), (s * 1.31, -3.88, 3.74), RED)]
teil(p, "LasterStufe3")
# 4: Gold: Kappen, Bügel, Leisten und an jeder Seite ein Sägeblatt
p = []
for s in (-1, 1):
    p += [box((0.08, 4.6, 0.12), (s * 1.36, -1.55, 1.3), GOLD, 0.02), box((0.08, 4.2, 0.08), (s * 1.4, -1.65, 2.24), GOLD, 0.02)]
    for y in RUNGEN: p += [box((0.2, 0.2, 0.18), (s * 1.31, y, 3.93), GOLD, 0.03), box((0.27, 0.27, 0.1), (s * 1.31, y, 2.46), GOLD, 0.02)]
    p += [cyl(0.42, 0.05, (s * 1.47, -2.32, 1.75), GOLD, 16, rot=(0, P / 2, 0)), cyl(0.14, 0.08, (s * 1.48, -2.32, 1.75), RED, 8, rot=(0, P / 2, 0))]
    for i in range(12):
        a = i * P / 6
        p.append(box((0.045, 0.15, 0.15), (s * 1.47, -2.32 + math.cos(a) * 0.43, 1.75 + math.sin(a) * 0.43), GOLD, rot=(a + 0.785, 0, 0)))
p += [box((0.5, 0.2, 0.06), (x, y, 4.02), GOLD, 0.02) for x in (-0.7, 0.7) for y in RUNGEN]
teil(p, "LasterStufe4")

# ---- Trage-Kiste: darin tragen Helfer Rohstoffe zum Regal
p = [box((0.62, 0.42, 0.05), (0, 0, 0.025), WM, 0.01)]
for s in (-1, 1):
    p += [box((0.04, 0.42, 0.2), (s * 0.31, 0, 0.13), WL, 0.01), box((0.66, 0.04, 0.2), (0, s * 0.21, 0.13), WL, 0.01), box((0.06, 0.2, 0.04), (s * 0.35, 0, 0.18), WD, 0.01)]
teil(p, "TrageKiste")
export(os.path.join(D, "..", "models", "fuhrpark.glb"), out)
# Bilder für die Fenster
ic = os.path.join(D, "..", "icons")
render_icon(os.path.join(ic, "st_karre.png"), [out[1]], 192, cam_dir=(1.0, 1.2, 0.7))
bpy.ops.import_scene.gltf(filepath=os.path.join(D, "..", "models", "handel.glb"))
lw = bpy.data.objects["Laster"]; rd = bpy.data.objects["LasterRad"]
for o in (lw, rd): o.rotation_mode = 'XYZ'
wagen = [lw] + [o for o in out if o.name == "LasterStufe1"]
for x in (-1.3, 1.3):
    for y in (3.35, -1.8, -2.9):
        r = rd.copy(); bpy.context.scene.collection.objects.link(r); r.location = (x, y, 0.55); wagen.append(r)
bpy.context.view_layer.update()
render_icon(os.path.join(ic, "st_laster.png"), wagen, 192, cam_dir=(1.3, 1.2, 0.6))
if len(sys.argv) > 1:  # Vorschau
    for o in out: render_icon(os.path.join(sys.argv[1], o.name + ".png"), [o], 400, cam_dir=(0.9, 1.3, 0.7))
print("ok")
