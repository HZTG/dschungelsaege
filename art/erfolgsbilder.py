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


TEILE = {}
HOLZ_RINDE = HOLZ_SCHNITT = None


def D(datei, namen, ort=(0, 0, 0), dreh=(0, 0, 0), gr=1.0, eltern=None, farbe=(1, 1, 1)):
    """Teile eines Modells, gemeinsam gestellt. farbe: für Stoffe, die das Spiel erst einfärbt"""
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
            if b and (farbe != (1, 1, 1) or o.data.color_attributes and not b.inputs["Base Color"].is_linked) and min(b.inputs["Base Color"].default_value[:3]) > 0.7:
                pixel(m, "mix_papier", lin(farbe), vertex=bool(o.data.color_attributes), auf=1.25)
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
            stamm((ort[0] + (i - (reihen - k - 1) / 2) * r * 2.05, ort[1] + (i * 7 + k * 5) % 3 * 0.06, ort[2] + r + k * r * 1.78), (90, 0, 0), l, r)


def tanz(ort=(0, 0, 0), farbe="rot", dreh=0):
    return mann(farbe, ort, dreh, r=(0, -150, 0), l=(0, 75, 0), kopf=(0, 12, 0), br=(0, -38, 0), bl=(0, 6, 0), kippen=(0, 8))



def felsen(ort=(0, 0, 0), gr=1.0):
    return D("unterholz", "Fels", ort, (0, 0, 20), gr, farbe=(0.6, 0.64, 0.68))


# ---------------------------------------------------------------- Eine Szene je Erfolg, heißt wie sein Kürzel (nur "leer" nicht, das ist oben schon eine Hilfe)
def baum1():
    stamm((0, 0, 0.3), (0, 0, 0), 0.6, 0.5)
    D("werkzeug", "Tool1", (-0.62, 0.1, 1.1), (0, 128, 0), 1.25)


def baum1k():
    rollen(4)


def baum10k():
    rollen(3)
    for x, w in ((0.7, -35), (-0.7, 35)):
        D("werkzeug", "Tool9", (x, 1.0, 0.35), (0, w, 0), 2.1)


def boss1():
    D("spezial", "BossStamm", (0, 0, 0), (0, 0, 180), 0.16, farbe=(0.5, 0.33, 0.24))
    D("welt149", "Boss0", (0, 0.25, -0.35), (0, 0, 0), 0.22)
    mann("rot", (0.95, 2.3, 0), 160, l=(0, 150, 0), gr=0.8)


def zone3():
    for x, g, n in ((1.4, 1.0, "KroneTanne"), (-1.5, 1.2, "KroneRund"), (-0.1, 1.5, "KroneMoos")):
        D("baeume", "StammWurzel", (x, -1.6, 1.3 * g), (0, 0, 40), (0.32 * g, 0.32 * g, 2.6 * g), farbe=(0.5, 0.33, 0.2))
        D("baeume", n, (x, -1.6, 2.5 * g), (0, 0, 0), 1.05 * g, farbe=(0.3, 0.62, 0.22))
    mann("rot", (0.45, 0, 0), 170, l=(0, 60, 0))
    mann("blau", (-0.55, 0.1, 0), 190, l=(0, 150, 0))


def zone6():
    D("zonen", "Riesenpilz", (0, 0, 0), (0, 0, 0), 0.62, farbe=(0.95, 0.9, 0.8))
    mann("rot", (1.05, 1.1, 0), 150, r=(0, -140, 0), gr=0.8)


def zone10():
    D("zonen", "KristallGruppe", (0, 0, 0), (0, 0, 0), 0.75, farbe=(0.45, 0.7, 1.0))
    mann("blau", (1.0, 1.0, 0), 150, r=(0, -140, 0), gr=0.8)


def mio():
    D("affendorf", "GeldSack", (0.15, 0, 0), (0, 0, 0), 3.0)
    for x, y, z, w in ((-0.95, 0.5, 0.35, 12), (-0.45, 0.95, 0.35, -8), (0.85, 0.85, 0.35, 20)):
        D("koennen", "Taler", (x, y, z), (75, w, 0), 2.0)


def mrd():
    t = mann("rot", (0, 0, 0.35), 0, r=(0, -65, 0), l=(0, 65, 0), kopf=(-8, 0, 0))
    D("look", "Hut6", (0, 0, 1.75), (0, 0, 0), 1.0, t)
    for i in range(16):
        w = i * 2.4
        D("koennen", "Taler", (math.sin(w) * (0.5 + i % 4 * 0.22), 0.25 + math.cos(w) * 0.5, 0.05 + (i % 5) * 0.09), (20 * math.sin(i), 25 * math.cos(i * 3), 0), 1.7)


def blatt():
    D("altar", "UrBlatt")


def buch10():
    D("tutorial", "TbBuch", (0, 0, 0), (-52, 0, 14), 3.2)


def licht5():
    D("welt149", "Steinkreis", (0, 0, 0), (0, 0, 0), 0.3)
    mann("gelb", (0, 0.4, 0), 0, r=(0, -150, 0), l=(0, 150, 0), gr=0.95)


def seiten():
    for i, w in enumerate((-26, 0, 26)):
        D("items", "seite", (-w * 0.021, i * 0.12 - abs(w) * 0.004, -abs(w) * 0.006), (-74, -w, 0), 1.25)


def helfer20():
    for i, (x, y, d) in enumerate(((0.75, -0.3, -12), (-0.8, -0.5, 12), (0, 0.35, 0))):
        n = (1, 3, 0)[i]
        D("helfer", ["Helfer%d" % n, "Gesicht%d_froh" % n], (x, y, 0), (0, 0, d))


def basis3():
    D("baustelle", "Bauhelm", (0, 0.5, 0.55), (-6, 0, 0), 1.7)
    for x, w in ((0.7, -42), (-0.7, 42)):
        D("baustelle", "Hammer", (x, 0.1, -0.2), (0, w, 90), 2.2)


def team():
    mann("rot", (0.62, 0, 0), -14, r=(0, -20, 0), l=(0, 142, 0))
    mann("blau", (-0.62, 0, 0), 14, r=(0, -142, 0), l=(0, 20, 0))
    D("mondtheater", "Stern", (0, 0.2, 1.95), gr=0.5)


def kapi():
    D("tierhof", "KapiGanz", (0, 0, 0), (0, 0, -38))
    D("welt6", "Herz", (-0.85, 0.7, 1.75), (0, 0, 0), 0.9)


def mega():
    D("mega_fern", "MegaFern", (0, 0, 0), (0, 0, 30), 0.02)


def huepf():
    mann("rot", (0, 0, 0.75), 0, r=(0, -140, 0), l=(0, 140, 0), br=(0, -48, 0), bl=(0, 48, 0), kopf=(-10, 0, 0))
    D("zonen", "SprungKappe", (0, 0, 0.25), gr=0.55, farbe=(0.95, 0.35, 0.3))


def hoch():
    D("baeume", "StammWurzel", (0, 0, 0.2), (0, 0, 0), (0.36, 0.36, 2.0), farbe=(0.5, 0.33, 0.2))
    D("baeume", "KroneRund", (0, 0, 1.2), gr=1.25, farbe=(0.3, 0.62, 0.22))
    mann("rot", (0, 0.1, 1.9), 8, r=(0, -70, 0), l=(0, 60, 0), kopf=(8, 0, 6), gr=0.85)
    D("mondtheater", "Wolke", (1.35, 0.6, 1.2), gr=0.42)
    D("mondtheater", "Wolke", (-1.3, 0.7, 0.55), gr=0.36)


def still():
    e = mann("gruen", (0, 0, 0.55), 0, r=(0, -8, 0), l=(0, 8, 0))
    for n in ("LegR", "LegL"):
        TEILE[e.name][n].hide_render = True
    D("baeume", "StammWurzel", (0, 0, 0.62), (0, 0, 20), (0.55, 0.5, 1.25), farbe=(0.5, 0.33, 0.2))
    D("fuehlen", "Vogel", (-0.1, 0, 2.62), (0, 0, -35), 2.0)
    D("baeume", "KroneFarn", (0, 0.35, 0.1), gr=0.3, farbe=(0.3, 0.62, 0.22))


def feuer():
    for gr, z, f in ((0.95, 0, (1.0, 0.36, 0.05)), (0.62, 0.02, (1.0, 0.75, 0.1))):
        e = D("winter", "Feuer", (-0.75, 0.3 + (0.95 - gr) * 1.2, z), gr=gr)
        e.children[0].data.materials.clear()
        e.children[0].data.materials.append(neu("Flamme", "mix_papier", lin(f)))
    stamm((-0.75, 0.4, 0.1), (90, 0, 60), 1.1, 0.13)
    stamm((-0.75, 0.4, 0.1), (90, 0, -60), 1.1, 0.13)
    tanz((0.6, 0, 0))


def nachttanz():
    tanz((0, 0, 0), "blau")
    D("mondtheater", "Sichel", (-1.05, -0.4, 0.6), gr=0.2)
    for x, y, g in ((0.95, 0.3, 1.9), (-0.8, 0.5, 1.4)):
        D("campleben", "Leuchtpilz", (x, y, 0), gr=g)


def gitarre():
    felsen((0, 0, 0), 1.25)
    e = mann("rot", (0, 0.1, 0.8), 0, r=(38, -8, 0), l=(65, 52, 0), kopf=(-14, 10, 0), br=(0, -24, 0), bl=(0, 24, 0))
    g = D("gitarre", "Gitarre", (0.05, 0.42, 0.88), (0, -62, 0), 0.95, e)
    for o in g.children:   # Luftgitarre: man sieht sie nur ein bisschen
        for m in o.data.materials:
            m.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.38


def bauch():
    mann("blau", (0.62, 0.2, 0.22), -48, r=(0, -120, 0), l=(0, 120, 0), kopf=(45, 0, 0), bl=(-35, 0, 0), br=(-60, 0, 0), kippen=(-84, 0))
    for x, z in ((1.0, 0.95), (0.45, 1.2), (-0.1, 0.95)):
        D("mondtheater", "Stern", (x, 0.6, z), gr=0.3)


def platt():
    mann("rot", (0, 0.2, 0), 0, r=(0, -75, 0), l=(0, 75, 0), br=(0, -40, 0), bl=(0, 40, 0), gr=(1.35, 1.35, 0.42))
    stamm((0, 0.0, 1.12), (0, 90, 0), 3.0, 0.36)


def marke():
    papier = neu("Papier", "mix_papier", lin((0.98, 0.94, 0.82)))
    blau = neu("Feld", "mix_papier", lin((0.42, 0.7, 0.85)))
    def feld(gr, y, m):
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, y, 1.0))
        bpy.context.object.scale = gr
        bpy.context.object.data.materials.append(m)
    feld((2.2, 0.06, 2.7), -0.2, papier)
    feld((1.85, 0.06, 2.35), -0.16, blau)
    for i in range(-5, 6):
        for x, z in ((i * 0.22, 2.35), (i * 0.22, -0.35)) if abs(i) < 6 else ():
            bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.075, depth=0.061, location=(x, -0.2, z), rotation=(math.pi / 2, 0, 0))
            bpy.context.object.data.materials.append(papier)
    for i in range(-6, 7):
        for x in (1.1, -1.1):
            bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.075, depth=0.061, location=(x, -0.2, 1.0 + i * 0.21), rotation=(math.pi / 2, 0, 0))
            bpy.context.object.data.materials.append(papier)
    mann("rot", (0, -0.05, 0.12), 0, r=(0, -70, 0), l=(0, 70, 0), br=(0, -25, 0), bl=(0, 25, 0), gr=(1, 0.18, 1))


def leise():
    mann("gruen", (0.45, 0, 0), -28, r=(75, -10, 0), l=(75, 10, 0), kopf=(0, 0, 14), bl=(50, 0, 0), br=(-25, 0, 0), kippen=(-16, 0))
    D("camp2", "Katze", (-0.75, 0.5, 0), (0, 0, -28), 1.1)


def ritt():
    e = D("tierhof", "KapiGanz", (0, 0, 0), (0, 0, -42))
    mann("rot", (0, -0.12, 0.72), 0, r=(70, -10, 0), l=(0, 150, 0), br=(70, -28, 0), bl=(70, 28, 0), gr=0.9).parent = e


def segel():
    mann("rot", (0, 0, 0), -10, r=(0, -176, 0), l=(0, 176, 0), br=(-22, 0, 0), bl=(-34, 0, 0), kopf=(-12, 0, 0))
    D("transport", "Gleiter", (0, 0.05, 2.35), (12, 0, -10), 1.05)
    D("mondtheater", "Wolke", (-1.1, -0.6, 0.2), gr=0.35)


def dusche():
    mann("blau", (0, 0, 0), 0, r=(0, -165, 0), l=(0, 120, 0), kopf=(-12, 0, 0))
    D("spass", "Regenwolke", (0, 0, 2.55), gr=1.2, farbe=(0.75, 0.82, 0.92))
    t = neu("Tropfen", "mix_papier", lin((0.35, 0.7, 1.0)))
    for i in range(16):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.05, location=(math.sin(i * 2.4) * 0.8, 0.5 * math.cos(i * 1.7), 0.35 + i * 0.12))
        bpy.context.object.scale = (0.8, 0.8, 2.0)
        bpy.context.object.data.materials.append(t)


def gefuehle():
    mann("gelb", (0, 0, 0), 0, r=(0, -95, 0), l=(0, 95, 0), kopf=(-6, 10, 0))
    D("welt6", "Herz", (0.8, 0.2, 1.95), (0, -14, 0), 0.95)
    D("mondtheater", "Stern", (-0.8, 0.2, 1.75), (0, 12, 0), 0.5)


def fenster():
    rahmen = neu("Rahmen", "mix_planken", lin((0.6, 0.36, 0.18)))
    glas = neu("Glas", "mix_papier", lin((0.5, 0.82, 0.98)), rauh=0.15)
    def leiste(g, o, m):
        bpy.ops.mesh.primitive_cube_add(size=1, location=o)
        bpy.context.object.scale = g
        bpy.context.object.data.materials.append(m)
    leiste((1.9, 0.05, 2.1), (0, 0, 1.2), glas)
    for x in (0.95, 0, -0.95):
        leiste((0.17, 0.16, 2.3), (x, 0, 1.2), rahmen)
    for z in (0.12, 1.2, 2.28):
        leiste((2.07, 0.17, 0.17), (0, 0, z), rahmen)
    D("spass", "Eimer", (-0.85, 0.7, 0), (0, 0, 20), 1.7)
    mann("rot", (0.5, 0.55, 0), 170, r=(20, -120, 0), l=(0, 30, 0), gr=0.95)


def verlaufen():
    mann("gelb", (0, 0, 0), 0, r=(70, 12, 0), l=(70, -12, 0), kopf=(12, 14, 0))
    D("look", "Karte", (0, 0.62, 1.12), (-38, 0, 180), 1.9)


def theater():
    affe((0.95, 0, 0), -14, r=(0, -150, 0))
    affe((-0.95, 0, 0), 14, l=(0, 150, 0))
    affe((0, 0.4, 0), 0, 1.05, r=(0, -140, 0), l=(0, 140, 0), kopf=(-8, 0, 0))


def packesel():
    e = mann("rot", (0, 0, 0), -52, r=(35, -8, 0), l=(35, 8, 0), kopf=(8, 0, 18), kippen=(-12, 0), bl=(25, 0, 0), br=(-25, 0, 0))
    D("items", "kiepe", (0, -0.62, 0.62), (8, 0, 0), 1.25, e)
    for i, (x, z) in enumerate(((0.2, 1.95), (-0.22, 1.95), (0.0, 2.3))):
        stamm((x, -0.62, z), (0, 90, 90), 1.15, 0.2, e)


def pleite():
    D("affendorf", "GeldSack", (0.1, 0, 0), (0, 0, 0), (3.4, 3.0, 1.5))
    D("stoerer", ["Tukan"], (0.1, 0.0, 0.82), (0, 0, -40), 1.3)
    D("koennen", "Taler", (-0.95, 0.8, 0.3), (75, 14, 0), 1.7)


def schnaps():
    for i in range(4):
        zahl("7", (0.5 - (i % 2) * 1.0, 0.0, 0.7 + (i // 2) * 1.25), 1.7)


def sitz():
    e = mann("rot", (0, 0.05, 0.02), -48, r=(20, 6, 0), l=(20, -6, 0), br=(82, -8, 0), bl=(82, 8, 0), kopf=(16, 0, 0))
    D("items", "stuhl", (0, -0.12, -0.62), (0, 0, 180), 1.35, e)


def nachteule():
    D("tiere", "Eule", (0.25, 0, 0.18), gr=1.9)
    stamm((0, 0.05, 0.05), (0, 90, 0), 2.4, 0.15)
    D("mondtheater", "Sichel", (-0.95, -0.3, 0.65), gr=0.16)


def frueh():
    D("spass", "WSonne", (-0.35, -0.6, 1.05), gr=2.4)
    D("fuehlen", "Vogel", (0.3, 0.3, 0.35), (0, 0, -48), 3.4)
    stamm((0, 0.2, 0.0), (0, 90, 0), 2.4, 0.16)


def stiefel():
    for x, y, d in ((0.72, 0, 25), (-0.72, 0, -25), (0, 0.5, 0)):
        D("items", "stiefel", (x, y, 0), (0, 0, d + 60), 1.15)


def enten():
    for x, y, g in ((0.75, -0.2, 1.5), (-0.4, 0.2, 1.1), (-1.15, 0.55, 0.75)):
        D("items", "ente", (x, y, 0), (0, 0, -32), g)


def bananen():
    D("grossmomente", "BananenBund", (0, 0, 1.0), gr=1.9)


def obst():
    D("items", "melone", (0.55, 0, 0), (0, 0, 20), 1.35)
    D("items", "kokos", (-0.6, 0.25, 0), (0, 0, -20), 0.95)
    D("items", "banane", (0.0, 0.95, 0), (0, 0, 20), 1.05)


def knall():
    for x, w in ((0.9, 30), (0.45, 15), (0, 0), (-0.45, -15), (-0.9, -30)):
        D("feuerwerk", "Rakete", (x, -abs(x) * 0.2, 0.8 - abs(x) * 0.18), (0, w, 0), 1.0)


def rausch():
    for n, x, y in (("trank_flink", 1.05, 0.2), ("trank_kraft", 0.35, 0), ("trank_glueck", -0.4, 0.05)):
        D("items", n, (x, y, 0), gr=1.25)
    D("items", "banane", (-1.15, 0.4, 0), gr=0.95)


def hut1():
    e = affe((0, 0, 0), 0, r=(0, -135, 0), l=(0, 40, 0), kopf=(0, 8, 0))
    hut_auf(TEILE[e.name]["AffeKopf"], (1.0, 0.62, 0.1), kipp=8)


def hut10():
    e = affe((0, 0, 0), 0, r=(0, -110, 0), l=(0, 110, 0))
    for i, f in enumerate(((0.92, 0.2, 0.15), (0.2, 0.42, 0.9), (1.0, 0.62, 0.1), (0.24, 0.66, 0.28), (0.7, 0.3, 0.8))):
        hut_auf(TEILE[e.name]["AffeKopf"], f, z=0.2 + i * 0.27, kipp=(-7, 6)[i % 2])


def selfie():
    mann("rot", (0.42, 0, 0), -14, r=(0, -20, 0), l=(0, 40, 0), kopf=(0, -8, 0))
    e = mann("rot", (-0.45, 0.2, 0), 12, r=(0, -30, 0), l=(75, 38, 0), kopf=(0, 8, 0))
    D("fotokamera", "FotoKamera", (-0.8, 0.95, 1.25), (0, 0, 200), 1.5)


def affenfoto():
    affe((-0.35, -0.3, 0.1), 8, 1.15, r=(0, -140, 0), l=(0, 60, 0), kopf=(0, 10, 0))
    D("fotokamera", "FotoKamera", (0.75, 0.9, 0.35), (0, 0, 28), 2.4)


def paparazzi():
    D("fotokamera", "FotoKamera", (0, 0.6, 0.0), (0, 0, 0), 4.6)
    weiss = neu("Foto", "mix_papier", lin((0.97, 0.95, 0.9)))
    for i, (x, w, f) in enumerate(((0.8, 18, (0.95, 0.55, 0.3)), (-0.9, -18, (0.4, 0.75, 0.45)), (0.75, 6, (0.4, 0.65, 0.95)))[:2]):
        for g, y, m in (((0.95, 0.03, 1.15), -0.25 - i * 0.1, weiss), ((0.75, 0.03, 0.75), -0.22 - i * 0.1, neu("Bild%d" % i, "mix_papier", lin(f)))):
            bpy.ops.mesh.primitive_cube_add(size=1, location=(x + (0.03 if m != weiss else 0), y, 1.35 + (0.1 if m != weiss else 0)), rotation=(0, math.radians(w), 0))
            bpy.context.object.scale = g
            bpy.context.object.data.materials.append(m)


def marathon():
    mann("gelb", (0, 0, 0), -42, r=(70, 0, 0), l=(-50, 0, 0), br=(-48, 0, 0), bl=(52, 0, 0), kopf=(6, 0, 20), kippen=(-12, 0))
    D("natur", "Rennfahne", (0.85, -0.5, 0), (0, 0, -90), 1.25)


def rempler():
    mann("rot", (0.52, 0, 0), -80, r=(80, 0, 0), l=(80, 0, 0), bl=(35, 0, 0), br=(-30, 0, 0), kopf=(0, 0, 30), kippen=(-14, 0))
    mann("blau", (-0.75, 0, 0.1), 62, r=(0, -120, 0), l=(0, 120, 0), bl=(50, 0, 0), br=(20, 0, 0), kopf=(0, 0, -24), kippen=(26, 0))


def schenker():
    mann("rot", (0, 0, 0), 0, r=(62, 14, 0), l=(62, -14, 0), hut=(0.92, 0.15, 0.12))
    D("rathaus", "RhGeschenk", (0, 0.68, 0.72), gr=1.15)
    D("freunde", "Paket", (0.85, 0.35, 0), (0, 0, 20), 1.0)


def sorge():
    D("spass", "FlohStand")
    for i, (n, x) in enumerate((("fass", 1.05), ("holzkiste", 0.35), ("kokos", -0.35), ("glaterne", -1.05))):
        D("items", n, (x, 0.75, 1.0), gr=0.6)


def antwort():
    zahl("42", (0, 0, 0.8), 1.9)
    D("mondtheater", "Stern", (0, -0.3, 1.75), gr=0.55)


def wankel():
    D("team", "WippeBock", gr=1.0)
    D("team", "Wippe", (0, 0, 0.0), (0, 0, 0), (0.7, 1, 1))
    mann("rot", (0, 0, 0.75), 0, gr=1.4, r=(0, -80, 0), l=(0, 100, 0), bl=(0, 25, 0), br=(0, -25, 0), kippen=(0, 12))


LISTE = dict(baum1=baum1, baum100=lambda: rollen(2, 0.4, 1.3), baum1k=baum1k, baum10k=baum10k, boss1=boss1, zone3=zone3, zone6=zone6, zone10=zone10, mio=mio, mrd=mrd, blatt=blatt, buch10=buch10,
             licht5=licht5, seiten=seiten, helfer20=helfer20, basis3=basis3, team=team, kapi=kapi, mega=mega,
             huepf=huepf, hoch=hoch, still=still, feuer=feuer, nachttanz=nachttanz, gitarre=gitarre, bauch=bauch, platt=platt, marke=marke, leise=leise, ritt=ritt, segel=segel, dusche=dusche,
             gefuehle=gefuehle, fenster=fenster, verlaufen=verlaufen, theater=theater, packesel=packesel, leer=pleite, schnaps=schnaps, sitz=sitz, nachteule=nachteule, frueh=frueh, stiefel=stiefel,
             enten=enten, bananen=bananen, obst=obst, knall=knall, rausch=rausch, hut1=hut1, hut10=hut10, selfie=selfie, affenfoto=affenfoto, paparazzi=paparazzi, marathon=marathon, rempler=rempler,
             schenker=schenker, sorge=sorge, antwort=antwort, wankel=wankel)
assert len(LISTE) == 59


def symbol():
    """Symbol des Spiels: nur der Kopf, das liest man auch winzig"""
    e = mann("rot", (0, 0, 0), 14, kopf=(0, -6, 0))
    for n, o in TEILE[e.name].items():
        o.hide_render = n != "Head"




def lampe(ort, kraft, farbe, winkel):
    l = bpy.data.lights.new("Sonne", "SUN")
    l.energy, l.color, l.angle = kraft, farbe, math.radians(winkel)
    o = bpy.data.objects.new("Sonne", l)
    sc.collection.objects.link(o)
    o.rotation_euler = Vector((-ort[0], -ort[1], -ort[2])).to_track_quat("-Z", "Y").to_euler()


def einpassen(kam, ri):
    """Alles, was zu sehen ist, genau ins Bild"""
    bpy.context.view_layer.update()
    kam.rotation_euler = (-ri).to_track_quat("-Z", "Y").to_euler()
    m = kam.rotation_euler.to_matrix()
    re, ho = m @ Vector((1, 0, 0)), m @ Vector((0, 1, 0))
    dg = bpy.context.evaluated_depsgraph_get()
    p = []
    for o in sc.objects:
        if o.type in ("MESH", "FONT") and not o.hide_render:
            e = o.evaluated_get(dg)
            n = e.to_mesh()
            p += [e.matrix_world @ v.co for v in n.vertices]
            e.to_mesh_clear()
    u, v = [q.dot(re) for q in p], [q.dot(ho) for q in p]
    kam.location = re * (max(u) + min(u)) / 2 + ho * (max(v) + min(v)) / 2 + ri * 40
    kam.data.ortho_scale = max(max(u) - min(u), max(v) - min(v)) * 1.04


os.makedirs(AUS, exist_ok=True)
sc.render.engine, sc.cycles.samples, sc.cycles.use_denoising = "CYCLES", 32, True
sc.render.film_transparent = True
sc.render.resolution_x = sc.render.resolution_y = 512
sc.render.threads_mode, sc.render.threads = "FIXED", 3
sc.view_settings.view_transform = "Khronos PBR Neutral"
w = bpy.data.worlds.new("Licht")
sc.world, w.use_nodes = w, True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.88, 1.0, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 0.65
for name, bau in (LISTE | {"symbol": symbol}).items():
    if NUR and name not in NUR:
        continue
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.orphans_purge(do_recursive=True)
    TEX.clear()
    TEILE.clear()
    HOLZ_RINDE = neu("RindeRolle", "mix_rinde", lin((0.52, 0.34, 0.2)), gr=0.9)
    HOLZ_SCHNITT = neu("Schnitt", "mix_holz_glatt", lin((0.95, 0.76, 0.46)))
    bau()
    lampe((6, 5, 8), 3.6, (1.0, 0.86, 0.66), 3)
    lampe((-7, -4, 5), 2.2, (1.0, 0.75, 0.45), 3)
    k = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
    sc.collection.objects.link(k)
    sc.camera, k.data.type = k, "ORTHO"
    einpassen(k, Vector((0.12, 1.0, 0.24)).normalized())
    sc.render.filepath = os.path.join(AUS, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("BILD", name, flush=True)
