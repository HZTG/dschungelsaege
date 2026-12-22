# Figuren-Aufstellung: alle Baukasten-Figuren nebeneinander in ihrer Spielgröße (Skalen wie im GDScript-Code),
# mit 1-m-Raster. Prüfbild nach jeder Figuren-Änderung (Figuren-Kritik, Abschnitt F).
# Aufruf: python art/figuren_lineup.py [ausgabe.png]  -> druckt Höhe je Figur.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
import bpy
from mathutils import Vector, Euler
from lib import reset, box, mat

D = os.path.dirname(os.path.abspath(__file__))
M = os.environ.get("LINEUP_MODELS", os.path.join(D, "..", "models"))
OUT = sys.argv[-1] if sys.argv[-1].endswith(".png") else os.path.join(D, "figuren_lineup.png")

# (Name, glb, Objekte, Spiel-Skala, Zusatz: Objekt -> (Ort, Drehung, Skala) relativ zur Figur)
FIG = [
    ("Spieler", "holzfaeller", ["LegL", "LegR", "Torso", "ArmL", "ArmR", "Head"], 1.0, {}),
    ("Lehrling", "tutorial", ["LehrBeinL", "LehrBeinR", "LehrRumpf", "LehrArmL", "LehrArmR", "LehrKopf"], 1.0, {}),
    ("Erna", "kunden", ["Kunde0"], 1.0, {}),
    ("Krumm", "kunden", ["Kunde1"], 1.0, {}),
    ("Baron", "kunden", ["Kunde2"], 1.0, {}),
    ("Lotte", "kunden", ["Kunde3"], 1.0, {}),
    ("Zappo", "kunden", ["Kunde4"], 1.0, {}),
    ("Schmied", "kunden", ["Kunde5"], 1.0, {}),
    ("Berta", "dorf", ["Baeckerin"], 1.0, {}),
    ("Lampenopa", "dorf", ["Lampenopa"], 1.0, {}),
    ("Mara", "campleben", ["SkMara", "SkMaraArm"], 1.0, {}),
    ("Imker", "campleben", ["SkBruno", "SkBrunoArm"], 1.0, {}),
    ("SkLotte", "campleben", ["SkLotte", "SkLotteArm"], 1.0, {}),
    ("Ronny", "dorf", ["Waschbaer", "WArm"], 1.0, {"Kontrabass": ((0.3, 0.44, 0.0), (0.1, -0.32, 0.0), 1.0)}),
    ("Lumi", "fee", ["Fee", "FeeFluegelL", "FeeFluegelR"], 1.0, {}),
    ("Paco", "papagei", ["Papagei", "PWingL", "PWingR"], 0.65, {}),
    ("H0", "helfer", ["Helfer0", "Arm0", "Gesicht0_froh"], 1.0, {}),
    ("H1", "helfer", ["Helfer1", "Arm1", "Gesicht1_froh"], 1.0, {}),
    ("H2", "helfer", ["Helfer2", "Arm2", "Gesicht2_froh"], 1.0, {}),
    ("H3", "helfer", ["Helfer3", "Arm3", "Gesicht3_froh"], 1.0, {}),
    ("H4", "helfer", ["Helfer4", "Arm4", "Gesicht4_froh"], 1.0, {}),
    ("H5", "helfer", ["Helfer5", "Arm5", "Gesicht5_froh"], 1.0, {}),
    ("H6", "helfer", ["Helfer6", "Arm6", "Gesicht6_froh"], 1.0, {}),
    ("H7", "helfer", ["Helfer7", "Arm7"], 1.0, {}),
    ("Dieb", "helfer", ["DiebAffe"], 1.0, {}),
    ("Bruno", "affe", ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"], 1.0, {}),
    ("Koenig", "koenig", ["Koenig"], 1.0, {}),
    ("Fritz", "faultier", ["FritzKoerper", "FritzKopf", "FritzArm"], 1.0, {}),
    ("Fine", "faultier", ["FineKoerper", "FineKopf", "FineArmL", "FineArmR"], 1.0, {}),
    ("Opa", "geschichten", ["Opa"], 1.0, {}),
    ("Haendler", "feste", ["Haendler"], 1.0, {}),
    ("Bruni", "minen2", ["Bruni"], 1.15, {}),
    ("Fiete", "minen2", ["Fiete"], 1.0, {}),
    ("Arbeiter", "bauwerk", ["Arbeiter", "ArbeiterArm"], 1.0, {}),
    ("Besucher", "bauwerk", ["Besucher"], 1.0, {}),
    ("Ausrufer", "affenabwehr", ["Ausrufer", "AusruferArm"], 1.0, {}),
    ("Z1", "natur", ["Zone1", "Zone1Arm"], 1.0, {}),
    ("Z2", "natur", ["Zone2", "Zone2Arm"], 1.0, {}),
    ("Z3", "natur", ["Zone3", "Zone3Arm"], 1.0, {}),
    ("Z4", "natur", ["Zone4", "Zone4Arm"], 1.0, {}),
    ("Z5", "natur", ["Zone5", "Zone5Arm"], 1.0, {}),
    ("Z6", "natur", ["Zone6", "Zone6Arm"], 1.0, {}),
    ("Z7", "natur", ["Zone7", "Zone7Arm"], 1.0, {}),
    ("Z8", "natur", ["Zone8", "Zone8Arm"], 1.0, {}),
    ("Z9", "natur", ["Zone9", "Zone9Arm"], 1.0, {}),
    ("Z10", "natur", ["Zone10", "Zone10Arm"], 1.0, {}),
    ("Z11", "natur", ["Zone11", "Zone11Arm"], 1.0, {}),
    ("Z12", "natur", ["Zone12", "Zone12Arm"], 1.0, {}),
    ("Z13", "natur", ["Zone13", "Zone13Arm"], 1.0, {}),
    ("Z14", "natur", ["Zone14", "Zone14Arm"], 1.0, {}),
    ("Z15", "natur", ["Zone15", "Zone15Arm"], 1.0, {}),
    ("Z16", "natur", ["Zone16", "Zone16Arm"], 1.0, {}),
    ("Z17", "natur", ["Zone17", "Zone17Arm"], 1.0, {}),
    ("Z18", "natur", ["Zone18", "Zone18Arm"], 1.0, {}),
    ("Z19", "natur", ["Zone19", "Zone19Arm"], 1.0, {}),
    ("Z20", "natur", ["Zone20", "Zone20Arm"], 1.0, {}),
    ("Z21", "natur", ["Zone21", "Zone21Arm"], 1.0, {}),
    ("Z22", "natur", ["Zone22", "Zone22Arm"], 1.0, {}),
    ("Z23", "natur", ["Zone23", "Zone23Arm"], 1.0, {}),
    ("Z24", "natur", ["Zone24", "Zone24Arm"], 1.0, {}),
    ("Z25", "natur", ["Zone25", "Zone25Arm"], 1.0, {}),
]


def lade(glb, namen):
    vorher = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(M, glb + ".glb"))
    neu = [o for o in bpy.data.objects if o not in vorher]
    behalte, weg = {}, []
    for o in neu:
        basis = o.name.split(".")[0]
        if basis in namen and basis not in behalte:
            behalte[basis] = o
        else:
            weg.append(o)
    for o in weg:
        bpy.data.objects.remove(o, do_unlink=True)
    return behalte


NUR = [n for n in os.environ.get("LINEUP_NUR", "").split(",") if n]
PPM = int(os.environ.get("LINEUP_PPM", "140"))  # Pixel pro Meter
reset()
x = 0.0
alle = []
for name, glb, teile, sk, extra in FIG:
    if NUR and name not in NUR:
        continue
    objs = lade(glb, teile + list(extra.keys()))
    wurzel = bpy.data.objects.new("W_" + name, None)
    bpy.context.scene.collection.objects.link(wurzel)
    for nm, o in objs.items():
        if nm in extra:
            ort, rot, s = extra[nm]
            o.location = Vector(ort); o.rotation_mode = 'XYZ'; o.rotation_euler = Euler(rot); o.scale = (s, s, s)
        o.parent = wurzel
    wurzel.scale = (sk, sk, sk)
    bpy.context.view_layer.update()
    mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
    for o in objs.values():
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            mn = Vector(map(min, mn, w)); mx = Vector(map(max, mx, w))
    breite = mx.x - mn.x
    wurzel.location.x = -(x + mx.x + 0.15)  # Kamera schaut von vorn (+Y): links im Bild = +X, also rückwärts aufreihen
    print("HOEHE %-10s %.2f m  (Breite %.2f)" % (name, mx.z - mn.z, breite))
    x += breite + 0.3
    alle += list(objs.values())

# Boden + 1-m-Linien
gm = mat("LineupBoden", (0.82, 0.8, 0.74)); lm = mat("LineupLinie", (0.35, 0.35, 0.4))
box((x + 1, 3, 0.02), (-x / 2, 0, -0.01), gm)
for hz in (1.0, 2.0):
    box((x + 1, 0.01, 0.01), (-x / 2, -0.6, hz), lm)

sc = bpy.context.scene
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam)
cam.data.type = 'ORTHO'
cam.data.ortho_scale = x + 0.6
cam.location = (-x / 2, 14.0, 2.6)
cam.rotation_euler = (math.radians(84), 0, math.radians(180))
if os.environ.get("LINEUP_SCHRAEG"):  # 3/4-Ansicht von vorn rechts
    cam.rotation_euler = (math.radians(82), 0, math.radians(180 - 30))
    cam.location = (-x / 2 + 14 * math.sin(math.radians(30)), 14 * math.cos(math.radians(30)), 3.0)
    cam.data.ortho_scale = (x + 0.6) * 0.92 + 0.8
sc.camera = cam
for e, r in ((3.5, (0.8, 0.3, 2.6)), (1.2, (1.2, 0, -0.6))):
    l = bpy.data.objects.new("L", bpy.data.lights.new("L", 'SUN')); sc.collection.objects.link(l)
    l.data.energy = e; l.rotation_euler = r
sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.device = 'CPU'
sc.view_settings.view_transform = 'Standard'
sc.world = bpy.data.worlds.new("W"); sc.world.use_nodes = True
sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.68, 0.74, 1)
sc.render.resolution_x = int((x + 0.6) * PPM); sc.render.resolution_y = int(2.9 * PPM)
sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print("BILD", OUT)
