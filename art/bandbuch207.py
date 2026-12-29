# Runde 207 Band-Buch (bandbuch.gd): aufgeschlagenes Buch auf einem Pult aus einem Stumpf, eine Seite zum Umblättern und zehn Schmuckstücke
# fürs Instrument (Ursprung oben an der Öse, icons/bb_0.png ... bb_9.png). Dazu das Bild vom Holzfäller-Shanty (icons/lied_w0.png).
# Blender: z oben, Vorderseite +Y (= Godot -Z). Aufruf: python art/bandbuch207.py
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from liedbilder196 import *
from figur_kit import glied
import liedbilder196 as LB
from PIL import Image
pi = math.pi
def m(n, *c, **k): return mat(n, c, **k)

def quadrat(datei):
    b = Image.open(datei).convert("RGBA"); b = b.crop(b.getbbox()); g = int(max(b.size) * 1.04)
    q = Image.new("RGBA", (g, g)); q.paste(b, ((g - b.size[0]) // 2, (g - b.size[1]) // 2)); q.resize((128, 128), Image.LANCZOS).save(datei)

# Holzfäller-Shanty: Axt im Stumpf, davor eine Welle, dazu eine Note
reset(); LB.ALLE.clear()
stumpf(0.75, 0.75, (0.1, 0, 0))
st = m("Stahl", 0.82, 0.86, 0.9); gr = m("Griff", 0.86, 0.36, 0.16)
dazu(cyl(0.075, 1.75, (-0.32, 0, 1.45), gr, 8, rot=(0, -0.75, 0)), box((0.62, 0.16, 0.42), (0.2, 0, 0.98), st, rot=(0, -0.75, 0), taper=(0.75, 0.5)))
w = m("Welle", 0.35, 0.68, 0.95); w2 = m("Welle2", 0.75, 0.9, 1.0)
for k in range(5): dazu(ico(0.3, (-1.0 + k * 0.5, 0.6, 0.12), w, 2, (1.1, 0.7, 0.8)), ico(0.12, (-1.0 + k * 0.5, 0.82, 0.3), w2, 2))
note((1.0, 0.1, 1.6), 1.25, (0.98, 0.93, 0.8))
bpy.context.view_layer.update()
p = os.path.join(W, "icons", "lied_w0.png"); render_icon(p, LB.ALLE, 256, cam_dir=(0.3, 1.9, 0.5)); quadrat(p)

reset(); out = []
def N(s, name, origin=(0, 0, 0)): out.append(join(s, name, origin=origin))
PA = m("Papier", 0.97, 0.92, 0.78); PD = m("PapierDunkel", 0.86, 0.76, 0.56); ROT = m("StoffSamt", 0.72, 0.12, 0.16); GOLD = mat("Gold", (0.95, 0.74, 0.25), 0.4, 0.4)
RI = m("Bark", 0.43, 0.29, 0.18); SCH = m("WoodLight", 0.8, 0.58, 0.35); WM = m("WoodMid", 0.64, 0.43, 0.25); WD = m("WoodDark", 0.42, 0.27, 0.15); TI = m("Tinte", 0.13, 0.1, 0.12); GR = m("Laub", 0.36, 0.68, 0.26)

# Pult: Stumpf mit Wurzeln, darauf ein schräges Brett mit Leiste
s = [cyl(0.36, 0.86, (0, 0, 0.43), RI, 10, r2=0.28), cyl(0.27, 0.05, (0, 0, 0.87), SCH, 10)]
for k in range(5):
    a = k * 2 * pi / 5 + 0.3; s.append(glied([(math.cos(a) * 0.24, math.sin(a) * 0.24, 0.26), (math.cos(a) * 0.42, math.sin(a) * 0.42, 0.09), (math.cos(a) * 0.6, math.sin(a) * 0.6, 0.0)], [0.12, 0.1, 0.03], RI, 6))
s += [ico(0.09, (0.3, 0.2, 0.3), GR, 1, (1.3, 0.8, 0.5)), ico(0.07, (-0.3, 0.16, 0.5), GR, 1, (0.8, 0.8, 0.6))]
KIPP = 0.42                                  # Neigung zum Leser (+Y)
from mathutils import Matrix, Vector
R = Matrix.Translation((0, 0.0, 1.0)) @ Matrix.Rotation(-KIPP, 4, 'X')
def schraeg(l):
    for o in l: o.matrix_world = R @ o.matrix_world
    return l
s += schraeg([box((1.36, 0.92, 0.07), (0, 0, 0), WM, 0.02), box((1.36, 0.07, 0.13), (0, 0.45, 0.05), WD, 0.015), box((0.07, 0.86, 0.09), (-0.68, 0, 0.01), WD, 0.01), box((0.07, 0.86, 0.09), (0.68, 0, 0.01), WD, 0.01)])
N(s, "BuchPult")
# Buch: roter Einband, zwei gewölbte Seitenblöcke, Rücken, Goldecken, Lesezeichen
s = [box((1.2, 0.78, 0.03), (0, -0.01, 0.05), ROT, 0.01)]
for q in (-1, 1):
    prof = [(0.0, 0.0), (0.0, 0.045), (0.06, 0.1), (0.2, 0.115), (0.4, 0.085), (0.55, 0.05), (0.55, 0.0)]
    pr = prism([(q * a, b) for a, b in (prof if q > 0 else prof[::-1])], 0.7, (0, -0.01, 0.065), PA, plane='XZ'); s.append(pr)
    s += [box((0.03, 0.7, 0.03), (q * 0.555, -0.01, 0.08), PD), box((0.12, 0.12, 0.036), (q * 0.55, -0.35, 0.05), GOLD), box((0.12, 0.12, 0.036), (q * 0.55, 0.33, 0.05), GOLD)]
s += [box((0.05, 0.3, 0.008), (0.1, 0.45, 0.13), GOLD, rot=(-0.5, 0, 0))]
N(schraeg(s), "Buch")
# Seite zum Umblättern: Ursprung am Buchrücken, liegt nach rechts (+X), 5 Notenzeilen
s = [box((0.52, 0.66, 0.006), (0.27, 0, 0), PA)]
for q in (-1, 1): s += [box((0.4, 0.012, 0.002), (0.28, -0.22 + 0.1 * k, q * 0.004), PD) for k in range(5)]
N(s, "BuchSeite")

# Schmuck: hängt an einer Öse, etwa 13 cm groß, von vorn und hinten gleich
def oese(): return [cyl(0.022, 0.012, (0, 0, -0.018), GOLD, 8, rot=(pi / 2, 0, 0)), cyl(0.008, 0.03, (0, 0, -0.04), GOLD, 6)]
def flach(pts, mt, d=0.03, z=-0.115): return prism(pts, d, (0, 0, z), mt, plane='XZ')
def st_(r, n=5, i=0.46): return [((r if k % 2 == 0 else r * i) * math.cos(pi / 2 + k * pi / n), (r if k % 2 == 0 else r * i) * math.sin(pi / 2 + k * pi / n)) for k in range(2 * n)]
def sch0():  # goldene Note
    return [ico(0.036, (0.02, 0, -0.165), GOLD, 2, (1.25, 0.7, 1)), box((0.016, 0.016, 0.12), (-0.018, 0, -0.11), GOLD), box((0.06, 0.016, 0.03), (0.0, 0, -0.06), GOLD, rot=(0, 0.4, 0))]
def sch1():  # rotes Herz
    r = m("SchmuckRot", 0.93, 0.18, 0.25, emit=(0.2, 0.02, 0.03)); h = [(0.0, -0.07), (0.075, 0.01), (0.07, 0.05), (0.04, 0.065), (0.0, 0.035), (-0.04, 0.065), (-0.07, 0.05), (-0.075, 0.01)]
    return [flach(h, r, 0.035)]
def sch2():  # Flamme
    o = m("SchmuckOrange", 1.0, 0.45, 0.1, emit=(0.4, 0.13, 0.0)); g = m("SchmuckGelb", 1.0, 0.85, 0.25, emit=(0.4, 0.3, 0.05))
    return [flach([(0.0, 0.08), (0.03, 0.03), (0.055, 0.03), (0.06, -0.03), (0.03, -0.07), (-0.03, -0.07), (-0.06, -0.03), (-0.045, 0.02), (-0.02, 0.01)], o), flach([(0.0, 0.02), (0.03, -0.03), (0.0, -0.062), (-0.03, -0.03)], g, 0.045)]
def sch3():  # grünes Blatt
    g = m("SchmuckGruen", 0.35, 0.82, 0.3); d = m("SchmuckGruenD", 0.18, 0.52, 0.22)
    return [flach([(0, 0.07), (0.045, 0.03), (0.05, -0.02), (0, -0.085), (-0.05, -0.02), (-0.045, 0.03)], g), box((0.01, 0.036, 0.13), (0, 0, -0.12), d)]
def sch4():  # Orchidee
    l = m("SchmuckLila", 0.82, 0.38, 0.92); return [ico(0.036, (0.045 * math.cos(pi / 2 + k * 2 * pi / 5), 0, -0.115 + 0.045 * math.sin(pi / 2 + k * 2 * pi / 5)), l, 2, (1, 0.45, 1)) for k in range(5)] + [ico(0.024, (0, 0, -0.115), GOLD, 2, (1, 1, 1))]
def sch5():  # blauer Tropfen
    b = m("SchmuckBlau", 0.25, 0.62, 1.0, emit=(0.02, 0.08, 0.2)); return [ico(0.055, (0, 0, -0.13), b, 2), cyl(0.045, 0.09, (0, 0, -0.077), b, 10, r2=0.006), ico(0.014, (0.02, 0.045, -0.115), PA, 1), ico(0.014, (0.02, -0.045, -0.115), PA, 1)]
def sch6():  # Kristall
    c = m("SchmuckTuerkis", 0.35, 0.95, 0.9, emit=(0.05, 0.3, 0.28)); return [cyl(0.045, 0.06, (0, 0, -0.08), c, 6, r2=0.012), cyl(0.012, 0.09, (0, 0, -0.155), c, 6, r2=0.045)]
def sch7():  # großer Stern
    return [flach(st_(0.085), mat("Gold2", (1.0, 0.8, 0.22), 0.4, 0.35, emit=(0.3, 0.2, 0.02)), 0.035), flach(st_(0.045), m("SchmuckWeiss", 1.0, 0.97, 0.85), 0.05)]
def sch8():  # Runde 215: Blitz
    return [flach([(-0.012, 0.08), (0.04, 0.08), (0.014, 0.018), (0.048, 0.018), (-0.03, -0.09), (-0.006, -0.012), (-0.042, -0.012)], m("SchmuckBlitz", 1.0, 0.82, 0.15, emit=(0.4, 0.28, 0.02)), 0.035)]
def sch9():  # Mond
    return [flach([(math.cos(a) * 0.075, math.sin(a) * 0.075) for a in [math.radians(x) for x in range(60, 301, 24)]] + [(math.cos(a) * 0.062 + 0.032, math.sin(a) * 0.062) for a in [math.radians(x) for x in range(284, 75, -26)]], m("SchmuckMond", 0.86, 0.9, 1.0, emit=(0.16, 0.2, 0.34)), 0.035)]
def sch10():  # Runde 216: kleine E-Gitarre für die harten Lieder
    r = m("SchmuckGitarre", 0.86, 0.1, 0.14, emit=(0.2, 0.01, 0.02)); h = m("SchmuckHals", 0.24, 0.15, 0.1)
    return [flach([(x, z + 0.05) for x, z in ((-0.055, -0.12), (0.0, -0.135), (0.06, -0.115), (0.056, -0.07), (0.04, -0.055), (0.06, -0.01), (0.036, 0.0), (0.012, -0.035), (-0.02, -0.03), (-0.045, 0.015), (-0.064, -0.005), (-0.042, -0.06))], r, 0.03), box((0.018, 0.036, 0.12), (0.0, 0, -0.07), h), box((0.036, 0.036, 0.03), (0.004, 0, -0.012), h), box((0.05, 0.038, 0.01), (0.0, 0, -0.15), GOLD)]
for k, f in enumerate((sch0, sch1, sch2, sch3, sch4, sch5, sch6, sch7, sch8, sch9, sch10)): N(oese() + f(), "Schmuck%d" % k)
export(os.path.join(W, "models", "bandbuch207.glb"), out)
d = {o.name: o for o in out}
for k in ([int(a) for a in sys.argv[1:]] or range(11)):
    p = os.path.join(W, "icons", "bb_%d.png" % k); render_icon(p, [d["Schmuck%d" % k]], 256, cam_dir=(0.25, 1.9, 0.2)); quadrat(p)
