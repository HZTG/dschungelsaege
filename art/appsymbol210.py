"""App-Symbol für Handy und PC: der Holzfäller mit Axt, gerendert aus den Modellen des Spiels.
Aufruf (Blender-Python): python art/appsymbol210.py ZWISCHENORDNER [--nurbild]
Schreibt icon.png (512, PC mit Holzrahmen), appsymbol/vorn.png + hinten.png (432, Android-Ebenen), appsymbol/handy.png (192) und appsymbol/pc.ico."""
import os, sys
HIER = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ZW = sys.argv[1]
os.makedirs(ZW, exist_ok=True)
if "--nurbild" not in sys.argv:
    # Helfer von titelbild.py benutzen, ohne dessen Wald: die Teile zwischen den Überschriften sind reine Funktionen
    roh = open(os.path.join(HIER, "art", "titelbild.py"), encoding="utf-8").read()
    def teil(von, bis):
        a = roh.index(von) if von else 0
        return roh[a:roh.index(bis, a)]
    exec(teil("", "# ---------------------------------------------------------------- Der Riese").replace("sys.argv[1]", repr(ZW)).replace("sys.argv[2:]", "[]"))
    exec(teil("def gelenk(", "def muetze_ab("))
    exec(teil("def lampe(", 'lampe("SUN"'))
    h = laden("holzfaeller", None)
    held = leer("Held")
    held.rotation_euler = (0, 0, math.radians(-9))
    anziehen(h, held, karohemd((0.8, 0.09, 0.07), (0.2, 0.03, 0.04)), lin((0.16, 0.34, 0.72)), lin((0.78, 0.33, 0.08)), lin((0.95, 0.5, 0.16)))
    gelenk(h["ArmR"], 0, -138, 0)
    gelenk(h["ArmL"], 10, 14, 0)
    gelenk(h["Head"], 4, -5, 4)
    axt = laden("werkzeug", {"Tool1"})["Tool1"]
    in_die_hand(axt, held, 1, -138, (0, 9, -90), 1.2)
    axt.location.z -= 0.36  # weit oben gefasst: die Klinge steht neben der Mütze, nicht darüber
    axt.location.x -= 0.05
    lampe("SUN", (-5, 7, 7), (0, 0, 1.4), 3.6, (1.0, 0.9, 0.74), 3)
    lampe("AREA", (3.2, -2.6, 3.4), (0, 0, 1.5), 420, (1.0, 0.78, 0.4), 1.5)
    lampe("AREA", (-3.2, -2.4, 2.6), (0, 0, 1.4), 260, (0.6, 0.95, 0.75), 1.5)
    lampe("AREA", (2.5, 5.5, 1.2), (0, 0, 1.4), 130, (0.85, 0.92, 1.0), 4)
    w = bpy.data.worlds.new("Himmel")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.85, 0.8, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.55
    kam = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
    sc.collection.objects.link(kam)
    sc.camera = kam
    kam.data.lens = 100
    kam.location = (0.3, 6.4, 1.7)
    ziel = Vector((0.24, 0, 1.62))
    kam.rotation_euler = (ziel - kam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.engine, sc.cycles.device, sc.cycles.samples, sc.cycles.use_denoising = "CYCLES", "CPU", 64, True
    sc.view_settings.view_transform = "Khronos PBR Neutral"
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = 1024
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.filepath = os.path.join(ZW, "held.png")
    bpy.ops.render.render(write_still=True)

# ---------------------------------------------------------------- Zusammensetzen
from PIL import Image, ImageFilter
import types
rq = types.ModuleType("rahmen")  # Holzrahmen aus erfolgsrahmen.py, ohne dessen Aufrufzeile
rt = open(os.path.join(HIER, "art", "erfolgsrahmen.py"), encoding="utf-8").read().replace("REIN, AUS = sys.argv[1:3]", "REIN = AUS = ''")
rq.__file__ = os.path.join(HIER, "art", "erfolgsrahmen.py")
exec(rt, rq.__dict__)
AUS_ = os.path.join(HIER, "appsymbol")
os.makedirs(AUS_, exist_ok=True)
held_ = Image.open(os.path.join(ZW, "held.png")).convert("RGBA")
HELL, DUNKEL = (176, 226, 92), (34, 118, 62)


def figur(ausschnitt, groesse, rand):
    """Ausschnitt (links, oben, Seite) der gerenderten Figur auf groesse, mit dunklem Umriss"""
    l, o, s = ausschnitt
    b = held_.crop((l, o, l + s, o + s)).resize((groesse, groesse), Image.LANCZOS)
    a = b.getchannel("A")
    um = Image.new("RGBA", b.size, (40, 20, 12, 0))
    um.putalpha(a.filter(ImageFilter.MaxFilter(rand * 2 + 1)).filter(ImageFilter.GaussianBlur(0.8)))
    return Image.alpha_composite(um, b)


def pc(ausschnitt, rand=5):
    b = rq.rahmen()
    innen = rq.rund(52, 46)
    b.paste(rq.grund(HELL, DUNKEL), (0, 0), innen)
    f = Image.new("RGBA", (512, 512))
    f.paste(figur(ausschnitt, 408, rand), (52, 52))
    f.putalpha(rq.ImageChops.multiply(f.getchannel("A"), innen))
    return Image.alpha_composite(b, f)


GANZ, KOPF = (122, 176, 710), (432, 318, 390)   # im 1024er Bild
gross, klein = pc(GANZ), pc(KOPF, 8)
gross.save(os.path.join(HIER, "icon.png"))
# Kleine Größen nur mit dem Gesicht, sonst erkennt man nichts
bilder = [(klein if x <= 40 else gross).resize((x, x), Image.LANCZOS) for x in (16, 24, 32, 40, 48, 64, 128, 256)]
bilder[-1].save(os.path.join(AUS_, "pc.ico"), sizes=[b.size for b in bilder], append_images=bilder[:-1])
# Android: 432 Punkte, sichtbar ist je nach Handy nur ein Kreis von 264 bis 288 in der Mitte
V = 432
rq.grund(HELL, DUNKEL).resize((V, V), Image.LANCZOS).save(os.path.join(AUS_, "hinten.png"))
f = figur((0, 0, 1024), round(1024 * 250 / 710), 3)
v = Image.new("RGBA", (V, V))
v.paste(f, (V // 2 + 5 - round((GANZ[0] + GANZ[2] / 2) * 250 / 710), V // 2 + 8 - round((GANZ[1] + GANZ[2] / 2) * 250 / 710)))
v.save(os.path.join(AUS_, "vorn.png"))
gross.resize((192, 192), Image.LANCZOS).save(os.path.join(AUS_, "handy.png"))
