"""Bilder der 59 Erfolge für Steam, nur aus Modellen des Spiels.
Aufruf: python art/erfolgsbilder.py AUSGABEORDNER [KÜRZEL ...]      (Blender-Python, Cycles)
Schreibt durchsichtige Bilder KÜRZEL.png (512). Rahmen, Farbe und die graue Fassung macht art/erfolgsrahmen.py.
Blender: x zeigt im Bild nach links, y zur Kamera, z nach oben."""
import ast, math, os, sys

HIER = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUS, NUR = sys.argv[1], sys.argv[2:]
# Laden, Pixel-Kacheln, Hemden, Mützen und Arme kommen aus dem Titelbild, ohne dessen Szene zu bauen
baum = ast.parse(open(os.path.join(HIER, "art", "titelbild.py"), encoding="utf-8").read())
baum.body = [n for n in baum.body if isinstance(n, (ast.Import, ast.ImportFrom, ast.FunctionDef)) or isinstance(n, ast.Assign) and getattr(n.targets[0], "id", "") in ("TEX", "DETAIL")]
import bpy
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
exec(compile(baum, "titelbild.py", "exec"))


def D(datei, namen, ort=(0, 0, 0), dreh=(0, 0, 0), gr=1.0, eltern=None):
    """Teile eines Modells, gemeinsam gestellt"""
    namen = [namen] if isinstance(namen, str) else namen
    da = laden(datei, set(namen))
    assert set(namen) == set(da), (datei, set(namen) - set(da))
    e = leer(namen[0], ort)
    gelenk(e, *dreh)
    e.scale, e.parent = (gr if isinstance(gr, tuple) else (gr,) * 3), eltern
    for o in da.values():
        o.parent = e
        for m in o.data.materials:   # weiße Stoffe bekommen ihre Farbe im Spiel aus den Ecken des Netzes
            b = m and m.use_nodes and m.node_tree.nodes.get("Principled BSDF")
            if b and o.data.color_attributes and not b.inputs["Base Color"].is_linked and min(b.inputs["Base Color"].default_value[:3]) > 0.7:
                pixel(m, "mix_papier", (1, 1, 1), vertex=True, auf=1.25)
    return e


HEMD = {"rot": ((0.9, 0.16, 0.14), (0.24, 0.05, 0.05)), "blau": ((0.2, 0.42, 0.9), (0.05, 0.06, 0.24)), "gruen": ((0.24, 0.66, 0.28), (0.05, 0.2, 0.06)), "gelb": ((1.0, 0.8, 0.15), (0.12, 0.1, 0.1))}
KOPF = {"rot": ((0.25, 0.25, 0.3), (0.55, 0.24, 0.08)), "blau": ((0.92, 0.2, 0.15), (0.95, 0.76, 0.36)), "gruen": ((1.0, 0.62, 0.1), (0.16, 0.1, 0.08)), "gelb": ((0.2, 0.75, 0.75), (0.8, 0.8, 0.78))}


def mann(farbe="rot", ort=(0, 0, 0), dreh=0, r=(0, -10, 0), l=(0, 10, 0), kopf=(0, 0, 0), br=(-6, -4, 0), bl=(6, 4, 0), gr=1.0, kippen=(0, 0), hut=None):
    t = laden("holzfaeller", None)
    e = leer("Mann", ort)
    gelenk(e, kippen[0], kippen[1], dreh)
    e.scale = gr if isinstance(gr, tuple) else (gr,) * 3
    mu, ba = KOPF[farbe]
    anziehen(t, e, karohemd(*[tuple(lin(x)) for x in HEMD[farbe]]), lin(hut or mu), lin(ba), lin(tuple(min(1, x * 1.25 + 0.04) for x in ba)))
    for n, g in (("ArmR", r), ("ArmL", l), ("Head", kopf), ("LegR", br), ("LegL", bl)):
        gelenk(t[n], *g)
    e["t"] = 0
    TEILE[e.name] = t
    return e


def affe(ort=(0, 0, 0), dreh=0, gr=1.0, r=(0, -30, 0), l=(0, 30, 0), kopf=(0, 0, 0), kippen=(0, 0)):
    t, e = affe_neu(ort, dreh, gr)
    gelenk(e, kippen[0], kippen[1], dreh)
    for n, g in (("AffeArmR", r), ("AffeArmL", l), ("AffeKopf", kopf)):
        gelenk(t[n], *g)
    TEILE[e.name] = t
    return e


def hut_auf(eltern, farbe, z=0.2, gr=1.04, kipp=0, y=0.0):
    t = laden("holzfaeller", {"Head"})
    o = muetze_ab(t["Head"])
    bpy.data.objects.remove(t["Head"], do_unlink=True)
    for m in o.data.materials:
        if m.name.startswith("Hat"):
            pixel(m, "mix_stoff", lin(farbe))
    o.parent, o.location, o.scale = eltern, (0, y, z), (gr,) * 3
    gelenk(o, 0, kipp, 0)
    return o


def zahl(text, ort, gr, farbe=(1.0, 0.72, 0.12)):
    k = bpy.data.curves.new(text, "FONT")
    k.body, k.size, k.extrude, k.bevel_depth, k.align_x, k.align_y = text, gr, gr * 0.12, gr * 0.025, "CENTER", "CENTER"
    k.font = bpy.data.fonts.load(os.path.join(HIER, "fonts", "Fredoka-Bold.ttf"))
    o = bpy.data.objects.new(text, k)
    sc.collection.objects.link(o)
    o.location = ort
    gelenk(o, 90, 0, 180)
    k.materials.append(neu("Zahl", "mix_metall", lin(farbe), rauh=0.4, gr=1.0))
    return o


def rollen(reihen, r=0.3, l=1.5, ort=(0, 0, 0)):
    """Holzstapel, Schnittflächen zur Kamera"""
    for k in range(reihen):
        for i in range(reihen - k):
            stamm((ort[0] + (i - (reihen - k - 1) / 2) * r * 2.05, ort[1] + (i * 7 + k * 5) % 3 * 0.06, ort[2] + r + k * r * 1.78), (90, 0, (i * 40 + k * 70) % 360 * 0), l, r)


def tanz(ort=(0, 0, 0), farbe="rot", dreh=0):
    return mann(farbe, ort, dreh, r=(0, -150, 0), l=(0, 75, 0), kopf=(0, 12, 0), br=(0, -38, 0), bl=(0, 6, 0), kippen=(0, 8))


exec(open(os.path.join(HIER, "art", "erfolgsszenen.py"), encoding="utf-8").read()) if os.path.exists(os.path.join(HIER, "art", "erfolgsszenen.py")) else None
