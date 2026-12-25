# zonen183: gemeinsame Helfer für art/grotte.py, kuckuck.py, geysir.py, mondtheater.py (Netz-Baukasten wie art/riese.py).
# Vorne = Blender +Y (Godot -Z). Winkel P(w, r): 0 = vorne, dann nach +X. Alpha 0 = leuchtet.
import os, sys, math, random, subprocess
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
import bpy
from mathutils import Vector, Matrix
from netz import Netz, TAU, raus
from lib import render_icon

bpy.ops.wm.read_factory_settings(use_empty=True)
M = bpy.data.materials.new("Zonen183"); M.use_nodes = True
fa = M.node_tree.nodes.new("ShaderNodeVertexColor"); fa.layer_name = "Col"
M.node_tree.links.new(fa.outputs[0], M.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
out = {}
HOCH = Vector((0, 0, 1))


def neu(seed): random.seed(seed); return Netz()
def hell(c, f): return tuple(min(1.0, x * f) for x in c[:3])
def lin(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def glut(c, f=1.0): return (*hell(c, f), 0.0)
def fertig(n, name): out[name] = n.obj(name, M)
def bunt(*cs, a=.88, b=1.12): return lambda *_: hell(random.choice(cs), random.uniform(a, b))
def P(w, r, h=0.0): return Vector((math.sin(math.radians(w)) * r, math.cos(math.radians(w)) * r, h))
def stange(n, a, b, r, col, k=6, r2=None): n.rohr([a, b], [r, r if r2 is None else r2], k, col)


def brett(n, m, x, y, g, col, verj=1.0):
    """Balken: Mitte m, Achsen x und y (z ergibt sich), Größe g; das obere Ende schmaler mit verj"""
    m = Vector(m); x = Vector(x).normalized(); y = Vector(y).normalized(); z = x.cross(y)
    x = x * g[0] / 2; y = y * g[1] / 2; z = z * g[2] / 2
    u = [m - z + a * x + b * y for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    o = [m + z + (a * x + b * y) * verj for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(4):
        j = (i + 1) % 4
        n.viereck(u[i], u[j], o[j], o[i], hell(col, .86 + .07 * i))
    n.viereck(o[0], o[1], o[2], o[3], hell(col, 1.12)); n.viereck(u[3], u[2], u[1], u[0], hell(col, .7))


def kristall(n, fuss, d, lang, r, col, spitze=None, k=6):
    """Kristall-Säule mit Spitze ab fuss in Richtung d"""
    fuss = Vector(fuss); d = Vector(d).normalized(); dreh = random.random()
    q = [n.ring(fuss + d * lang * t, r * f, k, dreh, d) for t, f in ((0, .8), (.62, 1.0), (.8, .72), (1.0, .02))]
    hs = [random.uniform(.8, 1.2) for _ in range(k)]
    for a, b, s in zip(q, q[1:], (1.0, 1.12, 1.25)):
        for i in range(k):
            j = (i + 1) % k; c = hell(spitze if spitze and s > 1.0 else col, hs[i] * s)
            n.viereck(a[i], a[j], b[j], b[i], c)


def scheibe(n, z, r, k, col, m=(0, 0)):
    n.loft([[Vector((m[0] + math.cos(i / k * TAU) * r, m[1] + math.sin(i / k * TAU) * r, z)) for i in range(k)]], col, True)


def ende(datei, zone, bild, richtung=(.6, 1.6, .5), vorschau=None):
    """GLB, Karten-Bild sz_<Zone>.png und (mit Ordner als Aufruf-Wert) Vorschau-Bilder"""
    print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
    raus(os.path.join(D, "..", "models", datei + ".glb"), list(out.values()))
    objs = []
    for name, xf in bild:
        k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
    if len(sys.argv) > 1:
        for i, r in enumerate(vorschau or [richtung]):
            render_icon(os.path.join(sys.argv[1], "%s%d.png" % (datei, i)), objs, 640, cam_dir=r)
        return
    p = os.path.join(D, "..", "icons", "sz_%d.png" % zone)
    render_icon(p, objs, 480, cam_dir=richtung)
    subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", p])


T = Matrix.Translation; R = Matrix.Rotation; EINS = Matrix.Identity(4)
