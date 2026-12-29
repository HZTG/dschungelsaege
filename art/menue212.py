"""Startmenü (Runde 212): geschnitztes Namensschild, Holzbretter für die Knöpfe und kleine Zeichen, alles aus Blender mit der Pixel-Maserung des Spiels.
Aufruf: python art/menue212.py [schild brett zeichen] [--schnell] [--nur=haus,sichern]     (Blender-Python, Cycles)  ->  ui/menue_*.png"""
import bpy, math, os, random, sys
import numpy as np
from mathutils import Vector
from PIL import ImageFont

HIER = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUS = os.path.join(HIER, "ui")
WAS = [a for a in sys.argv[1:] if not a.startswith("--")] or ["schild", "brett", "zeichen"]
SCHNELL = "--schnell" in sys.argv
FONT = os.path.join(HIER, "fonts", "Fredoka-Bold.ttf")
NACHT, NUSS, HONIG, PAPIER, MOOS = (0.13, 0.07, 0.03), (0.43, 0.27, 0.145), (0.98, 0.72, 0.27), (0.98, 0.91, 0.74), (0.45, 0.66, 0.24)
EISEN, STAHL, SEIL, ROT = (0.27, 0.27, 0.30), (0.74, 0.79, 0.84), (0.80, 0.62, 0.36), (0.78, 0.2, 0.13)
sc = None


def lin(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def neu():
    global sc
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine, sc.cycles.device = "CYCLES", "CPU"
    sc.cycles.samples, sc.cycles.use_denoising = (12 if SCHNELL else 64), True
    sc.view_settings.view_transform = "Standard"
    sc.render.film_transparent = True
    sc.render.image_settings.file_format, sc.render.image_settings.color_mode = "PNG", "RGBA"
    sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.52, 0.6, 1)
    sc.world.node_tree.nodes["Background"].inputs[1].default_value = 0.55
    for dreh, kraft, farbe in (((0.75, -0.55, 0), 3.6, (1, 0.9, 0.74)), ((1.35, 0.9, 0), 0.9, (1, 0.55, 0.25))):  # Sonne links oben, Feuerschein von rechts
        s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
        s.data.energy, s.data.color, s.data.angle, s.rotation_euler = kraft, farbe, 0.06, dreh
        sc.collection.objects.link(s)


def maserung(name, farbe, laenge, hoehe, saat, knoten=2, dicht=9.0, teiler=14, kontrast=1.0):
    """Holz mit fließenden Linien in groben Punkten (teiler Punkte je Einheit)"""
    r = np.random.default_rng(saat)
    w, h = int(laenge * teiler), int(hoehe * teiler)
    x, y = np.meshgrid(np.arange(w) / teiler, np.arange(h) / teiler)
    f = y * dicht + 0.9 * np.sin(x * 0.8 + r.uniform(0, 6)) + 0.45 * np.sin(x * 2.1 + y * 2 + r.uniform(0, 6))
    for _ in range(knoten):
        kx, ky, g = r.uniform(0.12, 0.88) * laenge, r.uniform(0.25, 0.75) * hoehe, r.uniform(1.6, 2.6)
        d = np.sqrt(((x - kx) * 0.55) ** 2 + (y - ky) ** 2)
        f = f + np.sign(y - ky) * 3.2 * np.exp(-(d * g) ** 2) * dicht / 9.0
        f = np.where(d < 0.13, 0.0, f)
    s = np.sin(f)
    ton = np.where(s > 0.86, 0.6, np.where(s > 0.5, 0.82, np.where(s < -0.75, 1.15, 1.0)))
    ton = 1 + (ton - 1) * kontrast + r.choice([0, 0, 0, 0.05, -0.05], size=ton.shape)
    c = np.clip(np.array(lin(farbe))[None, None] * ton[..., None], 0, 1)
    im = bpy.data.images.new(name, w, h, float_buffer=True)
    im.pixels = np.dstack([c, np.ones((h, w))]).astype(np.float32).ravel()
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    b = t.nodes["Principled BSDF"]
    i, co, mp = t.nodes.new("ShaderNodeTexImage"), t.nodes.new("ShaderNodeTexCoord"), t.nodes.new("ShaderNodeMapping")
    i.image, i.interpolation = im, "Closest"
    mp.vector_type = "POINT"
    mp.inputs["Location"].default_value = (0.5, 0.5, 0)
    mp.inputs["Rotation"].default_value = (-math.pi / 2, 0, 0)
    mp.inputs["Scale"].default_value = (1 / laenge, 1, 1 / hoehe)
    t.links.new(co.outputs["Object"], mp.inputs[0])
    t.links.new(mp.outputs[0], i.inputs[0])
    t.links.new(i.outputs[0], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.85
    b.inputs["Specular IOR Level"].default_value = 0.15
    return m


def farbe(c, metall=0.0, rauh=0.8, glut=0.0):
    m = bpy.data.materials.new("f")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*lin(c), 1)
    b.inputs["Metallic"].default_value, b.inputs["Roughness"].default_value = metall, rauh
    b.inputs["Specular IOR Level"].default_value = 0.2
    if glut:
        b.inputs["Emission Color"].default_value = (*lin(c), 1)
        b.inputs["Emission Strength"].default_value = glut
    return m


def platte(punkte, dick, ort, mat, fase=0.06, dreh=0.0, vor=0.0):
    """Vieleck in der Bildebene (x, z), dick nach hinten"""
    me = bpy.data.meshes.new("p")
    n = len(punkte)
    v = [(x, -dick / 2, z) for x, z in punkte] + [(x, dick / 2, z) for x, z in punkte]
    me.from_pydata(v, [], [list(range(n)), list(range(2 * n - 1, n - 1, -1))] + [[i, i + n, (i + 1) % n + n, (i + 1) % n] for i in range(n)])
    me.materials.append(mat)
    o = bpy.data.objects.new("p", me)
    sc.collection.objects.link(o)
    o.location, o.rotation_euler = (ort[0], vor, ort[1]), (0, dreh, 0)
    if fase:
        b = o.modifiers.new("b", "BEVEL")
        b.width, b.segments, b.limit_method, b.angle_limit = fase, 1, "ANGLE", 0.6
    me.update()
    return o


def brettform(w, h, r, zacken=0.16):
    """Brett mit abgeschlagenen, leicht gesplitterten Enden"""
    e = lambda s: [(s * (w / 2 - r.uniform(0, zacken) - (0.12 * h if k in (0, 4) else 0)), s * h * (k / 4 - 0.5)) for k in range(5)]
    return [(x, z) for x, z in e(1)] + [(x, z) for x, z in e(-1)]


def nagel(x, z, vor, mat, gr=0.09):
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=gr, depth=0.1, location=(x, vor, z), rotation=(math.pi / 2, 0.3, 0))
    o = bpy.context.active_object
    o.data.materials.append(mat)
    b = o.modifiers.new("b", "BEVEL")
    b.width, b.segments = gr * 0.35, 1


def seil(x0, z0, x1, z1, vor, mat, dick=0.09):
    """Zwei umeinander gedrehte Stränge"""
    for k in range(2):
        c = bpy.data.curves.new("s", "CURVE")
        c.dimensions, c.bevel_depth, c.bevel_resolution = "3D", dick * 0.62, 1
        lang = math.hypot(x1 - x0, z1 - z0)
        n = max(8, int(lang * 14))
        s = c.splines.new("POLY")
        s.points.add(n)
        for i in range(n + 1):
            a, t = i * 0.55 + k * math.pi, i / n
            s.points[i].co = (x0 + (x1 - x0) * t + math.cos(a) * dick * 0.5, vor + math.sin(a) * dick * 0.5, z0 + (z1 - z0) * t, 1)
        o = bpy.data.objects.new("s", c)
        c.materials.append(mat)
        sc.collection.objects.link(o)


def wort(z, gr, dick, fase, breiter, mat, ort, vor, dreh=0.0):
    c = bpy.data.curves.new("t", "FONT")
    c.body, c.size, c.extrude, c.bevel_depth, c.bevel_resolution, c.offset, c.resolution_u = z, gr, dick, fase, 0, breiter, 5
    c.font = bpy.data.fonts.load(FONT, check_existing=True)
    c.align_x = "CENTER"
    o = bpy.data.objects.new("t", c)
    c.materials.append(mat)
    sc.collection.objects.link(o)
    o.rotation_euler, o.location = (math.pi / 2, dreh, 0), (ort[0], vor, ort[1])
    return o


def ringe(r0, ort, vor, dick=0.3, dreh=0.0, rinde=True):
    """Baumscheibe mit Jahresringen, leicht eckig"""
    r = random.Random(7)
    form = [r.uniform(0.95, 1.05) for _ in range(12)]
    vieleck = lambda k: [(math.cos(i / 12 * math.tau) * r0 * k * form[i], math.sin(i / 12 * math.tau) * r0 * k * form[i]) for i in range(12)]
    if rinde:
        platte(vieleck(1.0), dick, ort, farbe((0.36, 0.2, 0.09)), 0.04, dreh, vor)
    for i, k in enumerate((0.86, 0.72, 0.6, 0.46, 0.34, 0.2, 0.09)):
        platte(vieleck(k), dick, ort, farbe((0.98, 0.8, 0.46) if i % 2 == 0 else (0.80, 0.52, 0.22)), 0.0, dreh + i * 0.07, vor - 0.02 * (i + 1))


def axt(ort, vor, gr, dreh, gekippt=0.0):
    vorher = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HIER, "models", "werkzeug.glb"))
    for o in [o for o in bpy.data.objects if o not in vorher]:
        if o.type == "MESH" and o.name == "Tool1":
            for m in o.data.materials:
                b = m.node_tree.nodes["Principled BSDF"]
                b.inputs["Metallic"].default_value = 0.0
                b.inputs["Base Color"].default_value = (*lin({"Steel": STAHL, "Edge": (0.95, 0.97, 1), "Iron": EISEN, "RedPaint": ROT, "Gold": HONIG, "BlackPlastic": (0.16, 0.15, 0.17)}.get(m.name.split(".")[0], NUSS)), 1)
            o.rotation_mode = "XYZ"
            o.rotation_euler = (dreh, gekippt, math.pi / 2)  # Schneide in der Bildebene
            o.location, o.scale = (ort[0], vor, ort[1]), (gr,) * 3
            o.name = "Axt"
        else:
            bpy.data.objects.remove(o, do_unlink=True)


def bild(name, x0, x1, z0, z1, px, schraeg=0.0):
    c = bpy.data.objects.get("K")
    if c is None:
        c = bpy.data.objects.new("K", bpy.data.cameras.new("K"))
        sc.collection.objects.link(c)
    w, h = x1 - x0, z1 - z0
    c.data.type, c.data.ortho_scale = "ORTHO", max(w, h)
    c.location, c.rotation_euler = ((x0 + x1) / 2, -20, (z0 + z1) / 2 + math.tan(schraeg) * 20), (math.pi / 2 - schraeg, 0, 0)
    sc.camera = c
    sc.render.resolution_x, sc.render.resolution_y = px, round(px * h / w)
    sc.render.filepath = os.path.join(AUS, name + ".png")
    bpy.ops.render.render(write_still=True)


def schild():
    neu()
    r = random.Random(3)
    eisen, tau, dunkel = farbe(EISEN, 0.3, 0.5), farbe(SEIL), farbe(NACHT)
    # drei Bretter, zwei Querleisten dahinter, Seile nach oben
    for i, (w, z, d) in enumerate(((11.4, 4.35, 0.012), (12.1, 2.5, -0.01), (11.6, 0.66, 0.008))):
        platte(brettform(w, 1.8, r, 0.3), 0.5, (0.0, z), maserung("b%d" % i, NUSS, 13, 1.9, 11 + i, 3, 14.0, 17), 0.09, d)
        for x in (-4.9, 4.9):
            nagel(x, z + 0.45, -0.3, eisen, 0.12)
            nagel(x, z - 0.45, -0.3, eisen, 0.12)
    for x in (-4.4, 4.4):
        platte([(-0.35, -2.9), (0.35, -2.9), (0.35, 2.9), (-0.35, 2.9)], 0.3, (x, 2.5), farbe((0.25, 0.14, 0.07)), 0.05, 0, 0.42)
        seil(x, 5.0, x, 9.2, -0.02, tau, 0.13)
        platte([(-0.42, -0.2), (0.42, -0.2), (0.42, 0.2), (-0.42, 0.2)], 0.62, (x, 5.12), tau, 0.1, 0.06, -0.04)
    # Buchstaben einzeln aufgesetzt; das O ist eine Baumscheibe
    gold = maserung("gold", HONIG, 2.6, 3.0, 5, 0, 9.0, 12, 0.6)
    f = ImageFont.truetype(FONT, 1000)
    for zeile, gr, z0, xm in (("Tree\u2019s", 4.0, 2.78, -0.75), ("a Crowd", 3.95, 0.1, 0.0)):
        breit = f.getlength(zeile) / 1000 * gr * 0.83
        x = xm - breit / 2
        for k, b in enumerate(zeile):
            w = f.getlength(b) / 1000 * gr * 0.83
            d, h = r.uniform(-0.05, 0.05), r.uniform(-0.05, 0.07)
            if b == "o":
                platte([(math.cos(a) * 1.26, math.sin(a) * 1.26) for a in np.linspace(0, math.tau, 13)[:-1]], 0.2, (x + w / 2, z0 + 0.98 + h), dunkel, 0, 0, -0.32)
                ringe(1.12, (x + w / 2, z0 + 0.98 + h), -0.5, 0.42, 0.3)
            elif b == "\u2019":  # ein Blatt als Apostroph
                blatt = [(0, -0.75), (0.34, -0.35), (0.42, 0.1), (0.2, 0.55), (-0.06, 0.8), (-0.3, 0.45), (-0.36, 0.0), (-0.2, -0.45)]
                platte([(p * 1.18, q * 1.12) for p, q in blatt], 0.3, (x + w / 2 + 0.1, z0 + 2.3), dunkel, 0.0, 0.5, -0.4)
                platte(blatt, 0.34, (x + w / 2 + 0.1, z0 + 2.3), farbe(MOOS), 0.09, 0.5, -0.5)
                platte([(-0.05, -0.95), (0.05, -0.95), (0.03, 0.6), (-0.03, 0.6)], 0.1, (x + w / 2 + 0.1, z0 + 2.3), farbe((0.66, 0.84, 0.38)), 0, 0.5, -0.7)
            elif b != " ":
                wort(b, gr, 0.1, 0.0, 0.085 * gr / 3, dunkel, (x + w / 2, z0 + h), -0.32, d)
                wort(b, gr, 0.17, 0.055, -0.02, gold, (x + w / 2, z0 + h), -0.55, d)
            x += w
    axt((-1.75, 7.0), 0.0, 3.9, math.radians(117))
    bild("menue_schild", -7.0, 7.0, -0.7, 7.9, 1400)


def spruch():
    neu()
    r = random.Random(9)
    tau = farbe(SEIL)
    platte(brettform(10.4, 0.95, r, 0.2), 0.3, (0, 0), maserung("s", (0.93, 0.80, 0.56), 11, 1.0, 21, 2, 9.0, 14, 0.5), 0.05)
    for x in (-4.4, 4.4):
        seil(x, 0.3, x, 1.6, -0.05, tau, 0.1)
        platte([(-0.26, -0.13), (0.26, -0.13), (0.26, 0.13), (-0.26, 0.13)], 0.44, (x, 0.42), tau, 0.06, 0.08, -0.04)
    t = wort("Two\u2019s company, tree\u2019s a crowd, four\u2019s a forest.", 0.485, 0.02, 0.0, 0.0, farbe((0.2, 0.1, 0.04)), (0, -0.16), -0.17)
    t.data.space_character = 1.03
    bild("menue_spruch", -5.3, 5.3, -0.62, 0.86, 1060)


def brett():
    """Knopf-Bretter: links und rechts bleiben die Enden, die Mitte wird gestreckt (startmenu.gd brett_malen)"""
    for name, holz, saat, w, h in (("menue_brett_a", NUSS, 31, 8.0, 1.2), ("menue_brett_b", NUSS, 47, 8.0, 1.2), ("menue_brett_los", HONIG, 53, 6.4, 1.6)):
        neu()
        r = random.Random(saat)
        los = name.endswith("los")
        platte(brettform(w - 0.16, h - 0.14, r, 0.1), 0.6, (0, 0), maserung(name, holz, w + 0.4, h, saat, 2, 17.0, 20, 0.8 if los else 0.9), 0.085)
        eisen = farbe(EISEN, 0.3, 0.5)
        for s in (-1, 1):
            x = s * (w / 2 - (0.36 if los else 0.3))
            for z in ((h * 0.24, -h * 0.24) if los else (0.0,)):
                nagel(x, z, -0.33, eisen, 0.085)
        bild(name, -w / 2, w / 2, -h / 2, h / 2, int(w * 150))


def zeichen():
    def los():
        ringe(1.0, (0, 0), 0.0, 0.5)
        axt((-0.72, 0.78), -0.6, 1.9, math.radians(125))
    def welten():
        platte([(math.cos(a) * 1.0, math.sin(a) * 0.42 - 0.6) for a in np.linspace(0, math.tau, 13)[:-1]], 0.7, (0, 0), farbe((0.45, 0.28, 0.14)), 0.1)
        platte([(math.cos(a) * 1.02, math.sin(a) * 0.24 - 0.42) for a in np.linspace(0, math.tau, 13)[:-1]], 0.8, (0, 0), farbe(MOOS), 0.06)
        platte([(-0.13, -0.5), (0.13, -0.5), (0.1, 0.2), (-0.1, 0.2)], 0.3, (0, 0), farbe((0.55, 0.33, 0.16)), 0.03, 0, -0.35)
        for z, b in ((-0.05, 0.72), (0.4, 0.56), (0.78, 0.36)):
            platte([(-b, z - 0.22), (b, z - 0.22), (0, z + 0.42)], 0.4, (0, 0), farbe((0.36 + z * 0.1, 0.68 + z * 0.1, 0.24)), 0.07, 0, -0.4 - z * 0.2)
    def kopf(x, z, g, muetze, bart, vor):
        p = lambda q: [(a * g, b * g) for a, b in q]
        platte(p([(-0.5, -0.1), (0.5, -0.1), (0.5, 0.42), (-0.5, 0.42)]), 0.6, (x, z), farbe((0.98, 0.76, 0.58)), 0.06, 0, vor)
        platte(p([(-0.58, 0.05), (-0.3, 0.12), (0.3, 0.12), (0.58, 0.05), (0.5, -0.5), (0.2, -0.86), (-0.2, -0.86), (-0.5, -0.5)]), 0.72, (x, z), farbe(bart), 0.08, 0, vor - 0.05)
        platte(p([(-0.6, 0.34), (0.6, 0.34), (0.6, 0.56), (-0.6, 0.56)]), 0.8, (x, z), farbe(PAPIER), 0.06, 0, vor)
        platte(p([(-0.55, 0.52), (0.55, 0.52), (0.36, 0.95), (-0.36, 0.95)]), 0.7, (x, z), farbe(muetze), 0.08, 0, vor)
        platte(p([(math.cos(a) * 0.17, 1.06 + math.sin(a) * 0.17) for a in np.linspace(0, math.tau, 9)[:-1]]), 0.3, (x, z), farbe(PAPIER), 0.05, 0, vor)
        for s in (-0.2, 0.2):
            platte(p([(math.cos(a) * 0.085 + s, 0.23 + math.sin(a) * 0.11) for a in np.linspace(0, math.tau, 9)[:-1]]), 0.1, (x, z), farbe((0.1, 0.06, 0.04)), 0, 0, vor - 0.42)
        platte(p([(-0.11, 0.0), (0.11, 0.0), (0.0, 0.2)]), 0.2, (x, z), farbe((0.95, 0.62, 0.44)), 0.03, 0, vor - 0.45)
    def freunde():
        kopf(0.5, 0.12, 0.82, (0.24, 0.45, 0.62), (0.94, 0.72, 0.32), 0.6)
        kopf(-0.36, -0.1, 0.98, ROT, (0.7, 0.32, 0.12), -0.4)
    def tasten():
        for x, z in ((0, 0.52), (-0.72, -0.24), (0, -0.24), (0.72, -0.24)):
            platte([(-0.33, -0.4), (0.33, -0.4), (0.33, 0.33), (-0.33, 0.33)], 0.4, (x, z), farbe((0.72, 0.44, 0.12)), 0.07, 0, 0.1)
            platte([(-0.29, -0.24), (0.29, -0.24), (0.29, 0.31), (-0.29, 0.31)], 0.4, (x, z), farbe(HONIG if z > 0 else PAPIER), 0.05, 0, -0.1)
    def einst():
        z = []
        for i in range(12):
            for a, q in ((0.0, 0.74), (0.12, 1.0), (0.34, 1.0), (0.42, 0.74)):
                w = (i + a) / 12 * math.tau
                z.append((math.cos(w) * q, math.sin(w) * q))
        platte(z, 0.3, (0, 0), farbe(STAHL), 0.05)
        platte([(math.cos(a) * 0.56, math.sin(a) * 0.56) for a in np.linspace(0, math.tau, 17)[:-1]], 0.3, (0, 0), farbe((0.55, 0.6, 0.66)), 0.04, 0, -0.1)
        ringe(0.34, (0, 0), -0.3, 0.3)
    def update():
        platte([(-0.26, 0.95), (0.26, 0.95), (0.26, 0.2), (0.66, 0.2), (0, -0.5), (-0.66, 0.2), (-0.26, 0.2)], 0.4, (0, 0), farbe(MOOS), 0.08)
        platte([(-0.95, -0.35), (-0.7, -0.35), (-0.62, -0.68), (0.62, -0.68), (0.7, -0.35), (0.95, -0.35), (0.85, -0.95), (-0.85, -0.95)], 0.5, (0, 0), farbe(HONIG), 0.06)
    def ende():
        platte([(-0.62, -0.95), (0.62, -0.95), (0.62, 0.95), (-0.62, 0.95)], 0.3, (0.1, 0), farbe((0.3, 0.17, 0.08)), 0.06)
        platte([(-0.46, -0.93), (0.46, -0.93), (0.46, 0.8), (-0.46, 0.8)], 0.2, (0.1, 0), farbe((1, 0.8, 0.4), glut=0.6), 0, 0, -0.1)
        platte([(-0.46, -0.95), (0.16, -1.05), (0.16, 0.68), (-0.46, 0.8)], 0.2, (0.1, 0), farbe((0.72, 0.45, 0.2)), 0.05, 0, -0.35)
        nagel(0.1, -0.1, -0.5, farbe(EISEN), 0.09)
    def haus():
        platte([(-0.62, -0.9), (0.62, -0.9), (0.62, 0.1), (-0.62, 0.1)], 0.5, (0, 0), maserung("w", (0.62, 0.38, 0.19), 1.6, 1.2, 4, 0, 14.0, 12), 0.05)
        platte([(-0.98, 0.0), (0.98, 0.0), (0.9, 0.2), (0.0, 0.98), (-0.9, 0.2)], 0.7, (0, 0), farbe(MOOS), 0.08, 0, -0.15)
        platte([(-0.2, -0.9), (0.2, -0.9), (0.2, -0.28), (-0.2, -0.28)], 0.2, (-0.22, 0), farbe((0.3, 0.17, 0.08)), 0.03, 0, -0.3)
        platte([(-0.15, -0.16), (0.15, -0.16), (0.15, 0.16), (-0.15, 0.16)], 0.2, (0.3, -0.42), farbe((1, 0.8, 0.4), glut=0.6), 0.02, 0, -0.3)
    def sichern():  # eine Truhe mit Schloss
        platte([(-0.92, -0.8), (0.92, -0.8), (0.92, 0.12), (-0.92, 0.12)], 0.6, (0, 0), maserung("t", (0.62, 0.38, 0.19), 2.2, 1.2, 6, 1, 12.0, 12), 0.06)
        platte([(-0.96, 0.12), (0.96, 0.12), (0.9, 0.5), (0.62, 0.76), (-0.62, 0.76), (-0.9, 0.5)], 0.7, (0, 0), maserung("d", (0.72, 0.45, 0.22), 2.2, 1.2, 8, 1, 12.0, 12), 0.06)
        for x in (-0.6, 0.6):
            platte([(-0.1, -0.82), (0.1, -0.82), (0.1, 0.78), (-0.1, 0.78)], 0.3, (x, 0), farbe(EISEN), 0.03, 0, -0.3)
        platte([(-0.22, -0.26), (0.22, -0.26), (0.22, 0.2), (-0.22, 0.2)], 0.3, (0, 0.04), farbe(HONIG), 0.05, 0, -0.45)
        nagel(0, 0.04, -0.65, farbe((0.2, 0.12, 0.05)), 0.08)
    nur = [a for a in sys.argv[1:] if a.startswith("--nur=")]
    for n, f in (("los", los), ("welten", welten), ("freunde", freunde), ("tasten", tasten), ("einst", einst), ("update", update), ("ende", ende), ("haus", haus), ("sichern", sichern)):
        if nur and n not in nur[0][6:].split(","):
            continue
        neu()
        f()
        bild("menue_z_" + n, -1.12, 1.12, -1.12, 1.12, 192, 0.12)


if "schild" in WAS:
    schild()
    spruch()
if "brett" in WAS:
    brett()
if "zeichen" in WAS:
    zeichen()
