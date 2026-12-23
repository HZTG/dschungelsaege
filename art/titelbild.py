"""Titelbild und Steam-Bilder: Holzfäller vor dem riesigen Baum, nur aus Modellen und Texturen des Spiels.
Aufruf: python art/titelbild.py AUSGABEORDNER [FORMAT ...] [--schnell]     (Blender-Python, Cycles)
Formate stehen in FORMATE. Kleine Größen (460x215, 616x353) werden aus den großen verkleinert."""
import bpy, math, os, sys, random
from mathutils import Vector

HIER = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUS = sys.argv[1]
NUR = [a for a in sys.argv[2:] if not a.startswith("--")]
SCHNELL = "--schnell" in sys.argv
# Name: (Breite, Höhe, Kamera, Blickpunkt, Brennweite)
FORMATE = {
    "main_1232x706": (1232, 706, (0.55, 6.6, 0.7), (-0.15, 0, 2.0), 27),
    "spiel_1600x900": (1600, 900, (0.55, 7.4, 0.85), (-0.1, 0, 2.15), 27),
    "header_920x430": (920, 430, (0.7, 7.0, 0.8), (-0.35, 0, 1.75), 32),
    "library_600x900": (600, 900, (0.2, 8.6, 0.7), (0.55, 0, 2.9), 33),
    "hero_3840x1240": (3840, 1240, (-1.5, 9.4, 0.95), (-1.75, 0, 1.6), 30.5),
    "seite_1438x810": (1438, 810, (3.4, 9.6, 1.5), (-1.3, -4, 3.6), 25),
}
random.seed(5)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
TEX = {}
DETAIL = [(("Haut", "Skin"), "haut"), (("Beard", "Bart", "Haar"), "haar"), (("Stiel", "HEiche", "HDunkel"), "holz_glatt"), (("Rinde", "Bark"), "rinde"), (("Leaf", "Laub", "Moss", "Gras", "Blatt"), "blatt"),
          (("Fur", "Fell", "Wool"), "fell"), (("Leder", "Leather", "Boot", "Sole"), "leder"), (("Steel", "Iron", "Edge", "Gold", "Stahl", "Schneide", "Silver", "MEisen"), "metall"), (("Jeans", "Vest", "Hat", "Bandana", "Rope", "Sack", "Band"), "stoff"), (("Wood",), "planken"), (("Stone",), "stein")]


def lin(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def tex(name):
    if name not in TEX:
        TEX[name] = bpy.data.images.load(os.path.join(HIER, "textures", name + ".png"))
    return TEX[name]


def pixel(m, bild, farbe=None, gr=0.5, vertex=False, rauh=0.85, auf=1.6):
    """Farbe mal Pixel-Kachel (wie im Spiel: von drei Seiten, ohne Weichzeichnen)"""
    m.use_nodes = True
    t = m.node_tree
    b = t.nodes.get("Principled BSDF")
    farbe = farbe or tuple(b.inputs["Base Color"].default_value)[:3]
    im = t.nodes.new("ShaderNodeTexImage")
    im.image, im.interpolation, im.projection = tex(bild), "Closest", "BOX"
    co, mp = t.nodes.new("ShaderNodeTexCoord"), t.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (gr,) * 3
    t.links.new(co.outputs["Object"], mp.inputs[0])
    t.links.new(mp.outputs[0], im.inputs[0])
    mx = t.nodes.new("ShaderNodeMix")
    mx.data_type, mx.blend_type, mx.clamp_result = "RGBA", "MULTIPLY", False
    mx.inputs["Factor"].default_value = 1.0
    t.links.new(im.outputs[0], mx.inputs[6])
    mx.inputs[7].default_value = tuple(x * auf for x in farbe) + (1,)
    if vertex:
        at, m2 = t.nodes.new("ShaderNodeVertexColor"), t.nodes.new("ShaderNodeMix")
        m2.data_type, m2.blend_type = "RGBA", "MULTIPLY"
        m2.inputs["Factor"].default_value = 1.0
        t.links.new(at.outputs[0], m2.inputs[6])
        m2.inputs[7].default_value = tuple(x * auf for x in farbe) + (1,)
        t.links.new(m2.outputs[2], mx.inputs[7])
    t.links.new(mx.outputs[2], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rauh
    b.inputs["Specular IOR Level"].default_value = 0.15
    return m


def neu(name, bild, farbe, **k):
    return pixel(bpy.data.materials.new(name), bild, farbe, **k)


def laden(datei, namen):
    vor = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HIER, "models", datei + ".glb"))
    da = {}
    for o in [o for o in bpy.data.objects if o not in vor]:
        if o.type == "MESH" and (namen is None or o.name.split(".")[0] in namen):
            da[o.name.split(".")[0]] = o
            for m in o.data.materials:
                if m and not m.get("fertig"):
                    m["fertig"] = True
                    for keys, bild in DETAIL:
                        if any(k in m.name for k in keys):
                            pixel(m, "mix_" + bild)
                            break
        else:
            bpy.data.objects.remove(o, do_unlink=True)
    return da


def kopie(o, ort, dreh=0.0, gr=1.0, mat=None):
    n = o.copy()
    sc.collection.objects.link(n)
    n.location, n.rotation_mode, n.rotation_euler = ort, "XYZ", (0, 0, dreh)
    n.scale = (gr,) * 3 if not isinstance(gr, tuple) else gr
    n.hide_render = False
    if mat:
        n.data = o.data.copy()
        n.data.materials.clear()
        n.data.materials.append(mat)
    return n


def leer(name, ort=(0, 0, 0)):
    e = bpy.data.objects.new(name, None)
    sc.collection.objects.link(e)
    e.location = ort
    return e


# ---------------------------------------------------------------- Der Riese
s = laden("spezial", {"MegaStamm", "MegaKrone"})
RINDE = neu("RindeMega", "rinde_boss", lin((0.62, 0.42, 0.27)), gr=0.16, vertex=True, auf=2.1)
LAUB = neu("LaubMega", "laub", lin((0.38, 0.62, 0.22)), gr=0.12, vertex=True, auf=1.7)
BAUM = Vector((1.2, -11.5, 0))
for o, m in ((s["MegaStamm"], RINDE), (s["MegaKrone"], LAUB)):
    o.rotation_mode = "XYZ"
    o.data.materials.clear()
    o.data.materials.append(m)
    o.location, o.scale, o.rotation_euler = BAUM, (0.62, 0.62, 0.62), (0, 0, 0.7)
    for p in o.data.polygons:
        p.use_smooth = False

# ---------------------------------------------------------------- Holzfäller mit Axt auf der Schulter
h = laden("holzfaeller", None)
karo = bpy.data.images.new("karo", 4, 4)
A, B = (0.8, 0.09, 0.07), (0.2, 0.03, 0.04)
px = []
for y in range(4):
    for x in range(4):
        c = tuple(a + (1 - a) * 0.12 for a in A) if x == 0 and y == 0 else (B if x == 0 or y == 0 else A)
        px += list(c) + [1]
karo.pixels = px
held = leer("Held", (0.55, 1.7, 0.06))
held.rotation_euler = (0, 0, math.radians(-22))
for n, o in h.items():
    o.parent = held
    for m in o.data.materials:
        b = m.node_tree.nodes["Principled BSDF"]
        if m.name.startswith("Shirt") and "Cuff" not in m.name:
            im = m.node_tree.nodes.new("ShaderNodeTexImage")
            im.image, im.interpolation, im.projection = karo, "Closest", "BOX"
            co, mp = m.node_tree.nodes.new("ShaderNodeTexCoord"), m.node_tree.nodes.new("ShaderNodeMapping")
            mp.inputs["Scale"].default_value = (4.6,) * 3
            m.node_tree.links.new(co.outputs["Object"], mp.inputs[0])
            m.node_tree.links.new(mp.outputs[0], im.inputs[0])
            m.node_tree.links.new(im.outputs[0], b.inputs["Base Color"])
        elif m.name.startswith("BeardLight"):
            pixel(m, "mix_haar", lin((0.62, 0.32, 0.14)))
        elif m.name.startswith("Beard"):
            pixel(m, "mix_haar", lin((0.5, 0.22, 0.08)))
        elif m.name.startswith("Hat"):
            pixel(m, "mix_stoff", lin((0.25, 0.25, 0.3)))


def gelenk(o, x=0.0, y=0.0, z=0.0):
    o.rotation_mode = "XYZ"
    o.rotation_euler = (math.radians(x), math.radians(y), math.radians(z))


gelenk(h["ArmR"], 0, -142, 0)      # Axt hoch
gelenk(h["ArmL"], 18, 38, 0)
gelenk(h["Head"], 6, 0, 12)
gelenk(h["LegL"], 10, 4, 0)
gelenk(h["LegR"], -8, -5, 0)
axt = laden("werkzeug", {"Tool1"})["Tool1"]
axt.parent = held
axt.rotation_mode = "XYZ"
axt.location = (0.38 + 0.52 * math.sin(math.radians(142)), 0.03, 1.12 - 0.52 * math.cos(math.radians(142)))
gelenk(axt, 0, 14, 90)
axt.scale = (1.25,) * 3

# ---------------------------------------------------------------- Affe auf der Wurzel
aff = laden("affe", None)
affe = leer("Affe", (-2.75, 0.2, 0.46))
affe.rotation_euler = (0, 0, math.radians(-38))
affe.scale = (0.95,) * 3
for o in aff.values():
    o.parent = affe
# er sitzt auf einem Stumpf
roh = laden("baeume", {"StammWurzel"})["StammWurzel"]
roh.hide_render = True
stumpf = kopie(roh, (-2.75, 0.2, 0.25), 0.4, (0.62, 0.62, 0.62), neu("RindeStumpf", "mix_rinde", lin((0.5, 0.34, 0.2)), gr=0.8))
bpy.ops.mesh.primitive_cylinder_add(vertices=9, radius=0.55, depth=0.08, location=(-2.75, 0.2, 0.6))
bpy.context.object.data.materials.append(neu("Schnitt", "mix_holz_glatt", lin((0.93, 0.74, 0.45))))

# ---------------------------------------------------------------- Boden, Pflanzen, Wald
bpy.ops.mesh.primitive_grid_add(x_subdivisions=70, y_subdivisions=70, size=110, location=(0, -22, 0))
boden = bpy.context.object
for v in boden.data.vertices:
    w = v.co + boden.location
    weit = max(0.0, math.hypot(w.x - 0.4, w.y - 2.5) - 3.5)
    v.co.z = min(1.0, weit * 0.12) * (0.35 * math.sin(w.x * 0.9) * math.cos(w.y * 0.7) + random.uniform(-0.12, 0.16))
boden.data.materials.append(neu("Grund", "mix_grund", lin((0.33, 0.5, 0.2)), gr=0.35, auf=1.8))
u = laden("unterholz", {"Farn", "Gras", "Busch", "Pilz", "Breitblatt", "Fels", "Margerite", "Streu"})
gruen = [neu("Kraut%d" % i, "mix_blatt", lin(c), vertex=True, auf=1.7) for i, c in enumerate([(0.42, 0.68, 0.25), (0.3, 0.55, 0.24), (0.58, 0.72, 0.28)])]
bunt = neu("Bunt", "mix_papier", (1, 1, 1), vertex=True, auf=1.3)
fels = neu("Fels", "mix_stein", lin((0.6, 0.62, 0.6)), vertex=True)
for o in u.values():
    o.hide_render = True
for i in range(420):
    x, y = random.uniform(-17, 17), random.uniform(-14, 5.2)
    if math.hypot(x - 0.55, y - 1.7) < 1.1 or math.hypot(x + 2.75, y - 0.2) < 0.8 or (abs(x - 0.6) < 0.35 * (y + 1.0) and y > 2.2):
        continue
    art = random.choice(["Farn", "Gras", "Gras", "Gras", "Breitblatt", "Busch", "Margerite", "Pilz", "Fels", "Streu"])
    if y > 1.8 and art in ("Busch", "Fels"):
        art = "Gras"
    mat = fels if art == "Fels" else (bunt if art in ("Margerite", "Pilz") else random.choice(gruen))
    kopie(u[art], (x, y, 0), random.uniform(0, 6.3), random.uniform(0.75, 1.35), mat)
b = laden("baeume", {"StammWurzel", "StammKnorrig", "KroneBreit", "KroneMoos", "KroneLiane"})
rinde2 = neu("RindeWald", "mix_rinde", lin((0.36, 0.3, 0.27)), gr=1.0)
laub2 = neu("LaubWald", "mix_blatt", lin((0.2, 0.42, 0.22)), gr=0.9, auf=1.5)
for o in b.values():
    o.hide_render = True
for x, y, g in [(-9.5, -9, 1.3), (-13, -16, 1.7), (-7.5, -19, 1.5), (10.5, -7, 1.35), (14, -14, 1.7), (17, -22, 1.9), (-18, -24, 2.0), (-4, -30, 1.9), (9, -30, 2.0), (22, -30, 2.2), (-26, -34, 2.3), (-6.3, -4.2, 0.9), (8.2, -2.2, 0.95), (-12.5, -4.5, 1.1), (14.5, -5.0, 1.2),
                (-9, -24, 1.7), (-14, -30, 2.1), (-21, -15, 1.8), (-23, -25, 2.0), (-31, -28, 2.3), (-34, -18, 2.1), (-18, -38, 2.4), (-29, -42, 2.6), (-40, -36, 2.6), (-8, -40, 2.3), (4, -42, 2.4), (18, -40, 2.5), (31, -38, 2.4), (30, -20, 2.0)]:
    hh = 11.0 * g
    kopie(b[random.choice(["StammWurzel", "StammKnorrig"])], (x, y, hh / 2), random.uniform(0, 6), (0.55 * g, 0.55 * g, hh), rinde2)
    kopie(b[random.choice(["KroneBreit", "KroneMoos", "KroneLiane"])], (x, y, hh * 0.97), random.uniform(0, 6), (3.2 * g, 3.2 * g, 3.0 * g), laub2)


# ---------------------------------------------------------------- Licht
def lampe(art, ort, ziel, kraft, farbe, gr=1.0):
    l = bpy.data.lights.new(art, art)
    l.energy, l.color = kraft, farbe
    if art == "SUN":
        l.angle = math.radians(gr)
    else:
        l.size = gr
    o = bpy.data.objects.new(art, l)
    sc.collection.objects.link(o)
    o.location = ort
    o.rotation_euler = (Vector(ziel) - Vector(ort)).to_track_quat("-Z", "Y").to_euler()
    return o


lampe("SUN", (-9, 3.5, 9), (0, 0, 0), 6.2, (1.0, 0.72, 0.38), 0.8)             # tiefe Abendsonne von links
lampe("AREA", (5.5, -3.0, 6.5), (0.5, 1.7, 1.5), 900, (1.0, 0.62, 0.28), 2.0)   # goldene Kante um den Helden
lampe("AREA", (3.5, 7.5, 2.8), (0.5, 1.7, 1.4), 130, (0.62, 0.78, 1.0), 4.0)    # kühles Licht ins Gesicht
w = bpy.data.worlds.new("Himmel")
sc.world = w
w.use_nodes = True
t = w.node_tree
co, sep, ramp = t.nodes.new("ShaderNodeTexCoord"), t.nodes.new("ShaderNodeSeparateXYZ"), t.nodes.new("ShaderNodeValToRGB")
t.links.new(co.outputs["Generated"], sep.inputs[0])
t.links.new(sep.outputs[2], ramp.inputs[0])
for p, c in ((0.0, (0.75, 0.6, 0.3)), (0.3, (0.3, 0.5, 0.42)), (0.75, (0.1, 0.3, 0.36))):
    e = ramp.color_ramp.elements.new(p)
    e.color = c + (1,)
ramp.color_ramp.elements.remove(ramp.color_ramp.elements[-1])
t.links.new(ramp.outputs[0], t.nodes["Background"].inputs[0])
t.nodes["Background"].inputs[1].default_value = 0.75

# Lichtstrahlen: schräge Bänder, die nach unten verblassen
sm = bpy.data.materials.new("Strahl")
sm.use_nodes = True
n = sm.node_tree
n.nodes.clear()
aus, mix, em, tr = (n.nodes.new(x) for x in ("ShaderNodeOutputMaterial", "ShaderNodeMixShader", "ShaderNodeEmission", "ShaderNodeBsdfTransparent"))
em.inputs[0].default_value, em.inputs[1].default_value = (1.0, 0.8, 0.45, 1), 1.0
uv, sp = n.nodes.new("ShaderNodeTexCoord"), n.nodes.new("ShaderNodeSeparateXYZ")
n.links.new(uv.outputs["UV"], sp.inputs[0])
fo = n.nodes.new("ShaderNodeMath")          # 4x(1-x) y hoch 1.5
fo.operation = "MULTIPLY"
q = n.nodes.new("ShaderNodeMath"); q.operation = "PINGPONG"; q.inputs[1].default_value = 0.5
n.links.new(sp.outputs[0], q.inputs[0])
n.links.new(q.outputs[0], fo.inputs[0])
n.links.new(sp.outputs[1], fo.inputs[1])
st = n.nodes.new("ShaderNodeMath"); st.operation = "MULTIPLY"; st.inputs[1].default_value = 0.75
n.links.new(fo.outputs[0], st.inputs[0])
n.links.new(st.outputs[0], mix.inputs[0])
n.links.new(tr.outputs[0], mix.inputs[1])
n.links.new(em.outputs[0], mix.inputs[2])
n.links.new(mix.outputs[0], aus.inputs[0])
for x, y, br, dr in [(-7.5, -5.0, 2.6, 33), (-5.0, -7.0, 1.3, 31), (-10.5, -9.0, 3.4, 35), (-2.6, -4.6, 0.9, 30), (6.8, -6.0, 1.5, 28), (9.5, -9.0, 2.2, 30)]:
    bpy.ops.mesh.primitive_plane_add(size=1, location=(x, y, 6.5))
    o = bpy.context.object
    o.scale = (br, 17, 1)
    o.rotation_euler = (math.radians(90), math.radians(dr), 0)
    o.data.materials.append(sm)
    o.visible_shadow = o.visible_diffuse = o.visible_glossy = False
# Glühwürmchen und Blätter in der Luft
gm = bpy.data.materials.new("Funke")
gm.use_nodes = True
gm.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (1, 0.6, 0.15, 1)
gm.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 9
for i in range(60):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=random.uniform(0.012, 0.035), location=(random.uniform(-7, 7), random.uniform(-7, 3.5), random.uniform(0.3, 6)))
    bpy.context.object.data.materials.append(gm)

# ---------------------------------------------------------------- Kamera, Dunst, Rendern
kam = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
sc.collection.objects.link(kam)
sc.camera = kam
sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = 24 if SCHNELL else 80
sc.cycles.use_denoising = True
sc.cycles.max_bounces = 5
sc.cycles.transparent_max_bounces = 12
sc.render.threads_mode, sc.render.threads = "FIXED", 3
sc.view_settings.view_transform = "Khronos PBR Neutral"
sc.view_settings.exposure = 0.1
sc.view_layers[0].use_pass_mist = True
w.mist_settings.start, w.mist_settings.depth, w.mist_settings.falloff = 9.0, 60.0, "LINEAR"
c = bpy.data.node_groups.new("Comp", "CompositorNodeTree")
c.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
sc.compositing_node_group = c
rl, go = c.nodes.new("CompositorNodeRLayers"), c.nodes.new("NodeGroupOutput")
ma, mi = c.nodes.new("ShaderNodeMath"), c.nodes.new("ShaderNodeMix")
ma.operation, ma.inputs[1].default_value = "MULTIPLY", 0.72
mi.data_type = "RGBA"
c.links.new(rl.outputs["Mist"], ma.inputs[0])
c.links.new(ma.outputs[0], mi.inputs["Factor"])
c.links.new(rl.outputs["Image"], mi.inputs[6])
mi.inputs[7].default_value = (0.13, 0.27, 0.23, 1)
gl = c.nodes.new("CompositorNodeGlare")
gl.inputs["Type"].default_value = "Bloom"
gl.inputs["Threshold"].default_value, gl.inputs["Strength"].default_value, gl.inputs["Size"].default_value = 1.1, 0.35, 0.5
c.links.new(mi.outputs[2], gl.inputs["Image"])
c.links.new(gl.outputs["Image"], go.inputs[0])
for name, (br, ho, ort, ziel, mm) in FORMATE.items():
    if NUR and name.split("_")[0] not in NUR:
        continue
    kam.location = ort
    kam.rotation_euler = (Vector(ziel) - Vector(ort)).to_track_quat("-Z", "Y").to_euler()
    kam.data.lens = mm
    kam.data.sensor_fit = "HORIZONTAL" if br >= ho else "VERTICAL"
    f = 0.5 if SCHNELL and br < 2000 else (0.25 if SCHNELL else 1)
    sc.render.resolution_x, sc.render.resolution_y = int(br * f), int(ho * f)
    sc.render.filepath = os.path.join(AUS, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("BILD", name)
