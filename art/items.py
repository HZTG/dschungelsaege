# Alle Dinge als echtes Modell für die Welt (Drops, Karawane, Totem-Gaben, in der Hand) -> models/items.glb
# Die Modelle gibt es schon in den anderen Skripten, dort wurden daraus nur Bilder (icons/item_*.png). Dieses Skript lässt sie laufen,
# fängt jedes Bild "item_x" ab und legt das Modell dazu als Netz "x" ab: größte Kante 1 m, steht auf dem Boden, Mitte im Ursprung.
#   python art/items.py            alles neu        python art/items.py --eins skript.py ordner   (intern)
import sys, os, glob, subprocess, tempfile, runpy
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
BAUTEIL = {"kiste": "holzkiste", "leiter": "leiter", "fass": "fass", "glaterne": "glaterne", "haengematte": "haengematte"}
SKRIPTE = ["auftraege", "drehtisch", "fensterbilder", "fruechte", "fuehlen", "geheim", "inseln", "minen", "natur", "schreinerei", "teich", "traenke", "werkstatt", "vulkan", "welt"]


def normal(o):
    import bpy
    from mathutils import Vector
    bpy.context.view_layer.update()
    v = [o.matrix_world @ p.co for p in o.data.vertices]
    mn = Vector([min(p[i] for p in v) for i in range(3)]); mx = Vector([max(p[i] for p in v) for i in range(3)])
    s = 1.0 / max(mx - mn)
    m = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
    for p, w in zip(o.data.vertices, v):
        p.co = (w - m) * s
    o.matrix_world.identity()
    o.location = (0, 0, 0); o.rotation_euler = (0, 0, 0); o.scale = (1, 1, 1)


def eins(skript, ziel):
    import bpy, lib
    echt = lib.export
    def bild(path, objs, *a, **k):
        name = os.path.basename(path)[:-4]
        if name[3:] in BAUTEIL:  # Schreinerei-Sachen, die es auch als Bauteil gibt
            name = "item_" + BAUTEIL[name[3:]]
        if not name.startswith("item_"):
            return
        neu = []
        for o in objs:
            if o.type != 'MESH': continue
            c = o.copy(); c.data = o.data.copy(); c.parent = None; c.matrix_world = o.matrix_world.copy()
            bpy.context.scene.collection.objects.link(c); neu.append(c)
        j = lib.join(neu, name[5:] + "_x")
        normal(j)
        j.name = name[5:]; j.data.name = name[5:]
        echt(os.path.join(ziel, name[5:] + ".glb"), [j])
        bpy.data.objects.remove(j)
    lib.render_icon = bild
    lib.export = lambda *a, **k: None
    sys.argv = [skript, "--icon"]
    runpy.run_path(os.path.join(D, skript), run_name="__main__")


if "--eins" in sys.argv:
    eins(sys.argv[2], sys.argv[3])
    sys.exit()

tmp = tempfile.mkdtemp()
ps = [subprocess.Popen([sys.executable, __file__, "--eins", s + ".py", tmp], stdout=subprocess.DEVNULL, stderr=open(os.path.join(tmp, s + ".log"), "w")) for s in SKRIPTE]
for s, p in zip(SKRIPTE, ps):
    if p.wait() != 0:
        print("FEHLER", s, open(os.path.join(tmp, s + ".log")).read()[-600:])
from math import cos, sin, pi
from lib import *
reset()
for f in sorted(glob.glob(os.path.join(tmp, "*.glb"))):
    bpy.ops.import_scene.gltf(filepath=f)
STAHL = mat("SplitterStahl", (0.72, 0.76, 0.84), 0.5, 0.35); DUNKEL = mat("SplitterDunkel", (0.3, 0.33, 0.4), 0.4, 0.5)
sp = []
for x, y, h, r in ((-0.28, 0, 0.7, 0.35), (0.22, 0.12, 0.95, -0.25), (0.02, -0.25, 0.45, 1.2)):  # Splitter gab es nur als gemaltes Bild
    sp.append(prism([(-0.16, 0), (0.12, 0.04), (0.17, h * 0.6), (-0.02, h), (-0.12, h * 0.55)], 0.09, (x, y, 0), STAHL, 0.02, 'XZ'))
    sp.append(box((0.2, 0.12, 0.08), (x, y, 0.05), DUNKEL, 0.02, rot=(0, r * 0.3, 0)))
j = join(sp, "splitter"); normal(j)
CREME = mat("KartePapier", (0.96, 0.9, 0.74)); ROT = mat("KarteRot", (0.72, 0.16, 0.13)); KLEE = mat("KarteKlee", (0.24, 0.62, 0.2)); GOLD = mat("KarteGold", (0.98, 0.74, 0.2), 0.3, 0.4)
gk = []
for i, a in enumerate((-0.36, 0.0, 0.36)):  # Glückskarten: Fächer aus drei Karten, vorn ein Kleeblatt
    q = lambda x, z, y=0.0: (x * cos(a) + z * sin(a), 0.06 * i + y, -x * sin(a) + z * cos(a))
    gk += [box((0.56, 0.04, 0.8), q(0, 0.75), CREME, 0.03, rot=(0, a, 0)), box((0.46, 0.05, 0.7), q(0, 0.75, 0.006), ROT, 0.02, rot=(0, a, 0))]
    for w in range(4):
        b = pi / 4 + w * pi / 2
        gk.append(ico(0.085, q(cos(b) * 0.1, 0.77 + sin(b) * 0.1, 0.035), KLEE if i == 2 else GOLD, 1, (1, 0.35, 1)))
    gk.append(box((0.03, 0.03, 0.17), q(0.02, 0.62, 0.03), KLEE if i == 2 else GOLD, 0.0, rot=(0, a - 0.2, 0)))
j = join(gk, "glueck"); render_icon(os.path.join(D, "..", "icons", "item_glueck.png"), [j], 128, (0.35, 1.6, 0.4)); normal(j)
obs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
for i, o in enumerate(obs): o.name = o.name.split(".")[0]
export(os.path.join(D, "..", "models", "items.glb"), obs)
print(len(obs), sorted(o.name for o in obs))
