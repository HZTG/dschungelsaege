# Gemeinsame Maße und Bausteine für den Mega-Baum (mega.py = außen, mega_innen.py = innen und alles zum Anpacken).
# Winkel w: 0 = vorne (Blender +Y, im Spiel zum Camp), dann nach +X. Gleiche Zahlen stehen in mega_masse.gd.
import os, sys, math, random
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
import bpy
from mathutils import Vector
from netz import Netz, TAU, raus

HOCH = Vector((0, 0, 1))
ETAGE = [0.0, 26.0, 52.0, 84.0, 118.0]
PROFIL = [(0, 16.5), (4, 14.8), (10, 13.7), (20, 13.0), (30, 12.9), (42, 13.3), (52, 14.9), (62, 15.5), (72, 14.2), (82, 12.3), (96, 11.0), (110, 10.0), (120, 9.2), (130, 7.6), (145, 5.0), (158, 2.6), (166, .7)]
INNEN = [(0, 12.3), (10, 11.4), (26, 10.6), (46, 10.9), (54, 12.4), (62, 12.7), (71, 11.4), (76, 8.0), (79.5, .4)]
# begehbare Wege: [Höhe unten, Höhe oben, Startwinkel, Drehung, r innen, r außen]
RAMPE1 = (0.0, 26.0, 150.0, 450.0)       # an der Innenwand
RAMPE2 = (26.0, 52.0, 280.0, 420.0)
PFAD3 = (52.0, 84.0, 200.0, 360.0)       # außen am Stamm
PFAD4 = (84.0, 118.0, 60.0, 400.0)
RB = 3.3                                 # Breite der Rampen innen
KORB_W, KORB_R = 40.0, 22.0              # Schacht vom Korb-Aufzug


def lese(kurve, h):
    if h <= kurve[0][0]: return kurve[0][1]
    for (a, ra), (b, rb) in zip(kurve, kurve[1:]):
        if h <= b: return ra + (rb - ra) * (h - a) / (b - a)
    return kurve[-1][1]


def R(h): return lese(PROFIL, h)
def RI(h): return lese(INNEN, h)
def ra(h): return R(h) * 1.02              # Außenweg: innerer und äußerer Rand
def rb(h): return R(h) * 1.1 + 3.3
AW = 285.0                               # Richtung vom Riesenast
ASTBAUM = [(21, -2.6), (24, 2.7), (28, -1.2), (31, 3.0), (33.5, -3.0), (37, 1.0), (40, -2.6), (42, 2.8), (46, -.4), (50, -2.0)]   # [Abstand, seitlich]


def riesenast(r):
    t = (r - 8) / 46; return 7.0 - 2.4 * t   # halbe Breite, Oberseite überall auf 84 m


def P(w, r, h=0.0): return Vector((math.sin(math.radians(w)) * r, math.cos(math.radians(w)) * r, h))
def quer(w): d = P(w, 1); return Vector((d.y, -d.x, 0))
def hell(c, f): return tuple(min(1.0, x * f) for x in c[:3]) + tuple(c[3:])
def lin(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def mix(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a[:3], b[:3]))
def glut(c): return (*c[:3], 0.0)
def bunt(c, a=0.86, b=1.12): return lambda *_: hell(c, random.uniform(a, b))
def ab(a, b): return abs((a - b + 180) % 360 - 180)


RINDE = lin('6b4668'); RINDE_T = lin('3a2440'); RINDE_H = lin('936a86'); INNENH = lin('a86f46'); INNENT = lin('6e4430'); HOLZ = lin('a8743f'); HOLZ2 = lin('77492a')
HELLH = lin('e0b272'); RING = lin('c08a4e'); MOOS = lin('7fa83c'); MOOS2 = lin('4f8336'); LAUB = lin('5aa644'); LAUB2 = lin('3b7f3c'); STEIN = lin('9a978c'); STEIN2 = lin('74726c')
SEIL = lin('d3b577'); EISEN = lin('5d636e'); GOLD = lin('f0b429'); ROSA = lin('f48cb8'); CREME = lin('fbeed0'); DUNKEL = lin('2b1c16'); WARM = glut(lin('ffc861')); BLAU = lin('5b74e0'); ROT = lin('d8433a')
TUCH = lin('e0a03c'); TUERKIS = lin('3f8f8a'); HARZ = glut(lin('ffb53c')); HARZD = lin('c96f14'); HARZH = glut(lin('ffd98a')); LILA1 = lin('5b2c96'); LILA2 = lin('7c3fb8'); LILA3 = lin('a463e0'); LILA4 = lin('c98bf0')

M = None
out = {}


def start(name):
    global M
    bpy.ops.wm.read_factory_settings(use_empty=True)
    M = bpy.data.materials.new(name); M.use_nodes = True; M.use_backface_culling = False
    f = M.node_tree.nodes.new("ShaderNodeVertexColor"); f.layer_name = "Col"
    M.node_tree.links.new(f.outputs[0], M.node_tree.nodes["Principled BSDF"].inputs["Base Color"])


def neu(seed): random.seed(seed); return Netz()
def fertig(n, name): out[name] = n.obj(name, M)
def stange(n, a, b, r, col, k=6, r2=None): n.rohr([a, b], [r, r if r2 is None else r2], k, col)


def brett(n, m, x, y, z, g, col, verj=1.0):
    m = Vector(m); x = Vector(x).normalized() * g[0] / 2; y = Vector(y).normalized() * g[1] / 2; z = Vector(z).normalized() * g[2] / 2
    u = [m - z + a * x + b * y for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    o = [m + z + a * x * verj + b * y * verj for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(4):
        j = (i + 1) % 4; n.viereck(u[i], u[j], o[j], o[i], hell(col, 0.84 + 0.07 * i))
    n.viereck(o[0], o[1], o[2], o[3], hell(col, 1.12)); n.viereck(u[3], u[2], u[1], u[0], hell(col, 0.7))


def kiste(n, m, g, col, dreh=0.0, verj=1.0):
    c, s = math.cos(dreh), math.sin(dreh); brett(n, m, (c, s, 0), (-s, c, 0), HOCH, g, col, verj)


def stamm(n, a, b, r, rinde, k=8, r2=None):
    a = Vector(a); b = Vector(b); d = b - a; r2 = r * .93 if r2 is None else r2
    n.loft([n.ring(a, r, k, 0, d), n.ring(b, r2, k, 0, d)], bunt(rinde), False)
    for p, rr, sg in ((a, r, -1), (b, r2, 1)):
        ri = n.ring(p, rr * 1.0, k, 0, d); ii = n.ring(p + d.normalized() * 0.01 * sg, rr * 0.45, k, 0, d); mi = p + d.normalized() * 0.02 * sg
        for i in range(k):
            j = (i + 1) % k; q = (ri[i], ri[j], ii[j], ii[i]) if sg > 0 else (ri[j], ri[i], ii[i], ii[j])
            n.viereck(*q, HELLH if i % 2 else hell(HELLH, .92)); n.tri(*((ii[i], ii[j], mi) if sg > 0 else (ii[j], ii[i], mi)), RING)


def klumpen(n, m, r, c, platt=.85, zack=.14): n.klump(m, r, lambda nn, p: hell(c, random.uniform(.92, 1.12) * (1.12 if nn.z > .4 else .82 if nn.z < -.2 else 1)), platt, zack)


def bild(pfad, objs, cam, ziel, gr=(1280, 720), lens=35, sonne=(.75, .15, -.6)):
    """Vorschau-Bild mit Himmel"""
    sc = bpy.context.scene
    for o in sc.objects: o.hide_render = o.type == 'MESH' and o not in objs
    c = bpy.data.objects.get("Kam")
    if c is None:
        c = bpy.data.objects.new("Kam", bpy.data.cameras.new("Kam")); sc.collection.objects.link(c); c.data.clip_end = 5000
        s = bpy.data.objects.new("So", bpy.data.lights.new("So", 'SUN')); sc.collection.objects.link(s); s.data.energy = 3.6; s.data.color = (1, .93, .8)
        s2 = bpy.data.objects.new("So2", bpy.data.lights.new("So2", 'SUN')); sc.collection.objects.link(s2); s2.data.energy = .9; s2.rotation_euler = (1.1, 0, 2.6); s2.data.color = (.7, .75, 1)
    bpy.data.objects["So"].rotation_euler = sonne
    c.data.lens = lens; c.location = cam; c.rotation_euler = (Vector(ziel) - Vector(cam)).to_track_quat('-Z', 'Y').to_euler()
    sc.camera = c; sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.cycles.device = 'CPU'; sc.cycles.use_denoising = False
    sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = gr
    if sc.world is None: sc.world = bpy.data.worlds.new("W")
    sc.world.use_nodes = True; b = sc.world.node_tree.nodes["Background"]; b.inputs[0].default_value = (.55, .68, .85, 1); b.inputs[1].default_value = .75
    sc.render.threads_mode = 'FIXED'; sc.render.threads = 2
    sc.render.image_settings.file_format = 'JPEG'; sc.render.filepath = pfad; bpy.ops.render.render(write_still=True)
