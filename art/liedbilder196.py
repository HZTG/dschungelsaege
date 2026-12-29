# Update 196: ein eigenes Bild für jedes der 14 Lieder der Band, aus den fertigen Modellen gestellt (icons/lied_N.png, Reihenfolge wie bandheld.lieder())
# Aufruf: python art/liedbilder196.py [Nummer ...]
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
W = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
ALLE = []

def lade(datei, namen, hoch, ort=(0, 0, 0), dreh=(0, 0, 0)):
    """Teile aus einem Modell holen, auf diese Höhe bringen, mit der Unterkante auf ort stellen (dreh um die eigene Mitte)"""
    vorher = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(W, "models", datei + ".glb"))
    neu = [o for o in bpy.data.objects if o not in vorher]
    teile = [o for o in neu if o.type == 'MESH' and o.name.split(".")[0] in namen]
    bpy.context.view_layer.update()
    netz = []
    for o in teile:
        m = o.matrix_world.copy(); o.parent = None; o.matrix_world = m; netz.append(o)
    for o in neu:
        if o not in teile: bpy.data.objects.remove(o, do_unlink=True)
    bpy.context.view_layer.update()
    pk = [o.matrix_world @ Vector(c) for o in netz for c in o.bound_box]
    mn = Vector(map(min, *pk)); mx = Vector(map(max, *pk))
    s = hoch / (mx.z - mn.z); mi = (mn + mx) / 2
    r = Matrix.Rotation(dreh[2], 4, 'Z') @ Matrix.Rotation(dreh[1], 4, 'Y') @ Matrix.Rotation(dreh[0], 4, 'X')
    x = Matrix.Translation(Vector(ort) + Vector((0, 0, hoch / 2))) @ r @ Matrix.Scale(s, 4) @ Matrix.Translation(-mi)
    for o in netz: o.matrix_world = x @ o.matrix_world
    ALLE.extend(netz)
    return {o.name.split(".")[0]: o for o in netz}

def dazu(*o):
    ALLE.extend(o); return o[0]

def note(ort, gr=1.0, c=(0.98, 0.93, 0.8), doppelt=False):
    """Die Kamera schaut von +Y, rechts im Bild ist also -X"""
    m = mat("Note%s" % str(c), c)
    x, y, z = ort
    for k in (0, 1) if doppelt else (0,):
        q = x - k * 0.5 * gr
        dazu(ico(0.17 * gr, (q, y, z), m, 1, (1.25, 0.7, 1)), box((0.07 * gr, 0.08 * gr, 0.62 * gr), (q - 0.16 * gr, y, z + 0.3 * gr), m))
    if doppelt:
        dazu(box((0.57 * gr, 0.08 * gr, 0.15 * gr), (x - 0.41 * gr, y, z + 0.58 * gr), m))
    else:
        dazu(box((0.26 * gr, 0.08 * gr, 0.12 * gr), (x - 0.27 * gr, y, z + 0.52 * gr), m, rot=(0, -0.6, 0)))

def stumpf(r=0.6, h=0.6, ort=(0, 0, 0)):
    x, y, z = ort
    dazu(cyl(r, h, (x, y, z + h / 2), mat("Rinde", (0.42, 0.27, 0.15)), 9, r2=r * 0.9),
         cyl(r * 0.8, 0.05, (x, y, z + h + 0.01), mat("Schnitt", (0.93, 0.76, 0.5)), 9),
         cyl(r * 0.42, 0.06, (x, y, z + h + 0.015), mat("Ring", (0.78, 0.56, 0.32)), 9))

AFFE = ["AffeKoerper", "AffeBeinL", "AffeBeinR", "AffeSchwanz", "AffeKopf", "AffeArmL", "AffeArmR"]
FRITZ = ["FritzKoerper", "FritzKopf", "FritzRumpf"]

def arm(t, name, x, y=0.0):
    """Arm an der Schulter drehen (Ursprung des Teils)"""
    o = t[name]; m = o.matrix_world.copy(); p = m.translation.copy()
    o.matrix_world = Matrix.Translation(p) @ Matrix.Rotation(x, 4, 'X') @ Matrix.Rotation(y, 4, 'Y') @ Matrix.Translation(-p) @ m

def b0():  # Hin und her: Zugsäge im Stamm
    dazu(cyl(0.5, 2.0, (0, 0, 0.5), mat("Rinde", (0.42, 0.27, 0.15)), 9, rot=(0, math.pi / 2, 0)))
    for x in (-1.01, 1.01): dazu(cyl(0.42, 0.04, (x, 0, 0.5), mat("Schnitt", (0.93, 0.76, 0.5)), 9, rot=(0, math.pi / 2, 0)))
    st = mat("Stahl", (0.82, 0.86, 0.9)); gr = mat("Griff", (0.86, 0.36, 0.16))
    dazu(box((0.05, 2.5, 0.42), (0.1, 0, 0.98), st))
    for k in range(12): dazu(box((0.05, 0.15, 0.15), (0.1, -1.15 + k * 0.21, 0.77), st, rot=(math.pi / 4, 0, 0)))
    for y in (-1.2, 1.2): dazu(cyl(0.09, 0.75, (0.1, y, 1.25), gr, 7))
    return (1.5, 1.1, 0.8)

def b1():  # Kapi in der Badewanne
    lade("transport", ["Kapi"], 1.35, (0, 0, 0.25))
    h = mat("Bottich", (0.72, 0.48, 0.26)); e = mat("Reif", (0.35, 0.36, 0.4))
    dazu(cyl(1.0, 0.8, (0, 0, 0.35), h, 12, r2=1.12), cyl(1.09, 0.1, (0, 0, 0.2), e, 12), cyl(1.13, 0.1, (0, 0, 0.58), e, 12))
    dazu(cyl(1.0, 0.05, (0, 0, 0.75), mat("Wasser", (0.45, 0.78, 0.92)), 12))
    s = mat("Schaum", (0.97, 0.98, 1.0))
    for i in range(9):
        a = i * 0.7; dazu(ico(0.16 + 0.06 * (i % 3), (math.cos(a) * 0.82, math.sin(a) * 0.82, 0.82), s))
    dazu(ico(0.15, (0.05, 0.35, 1.72), s), ico(0.11, (-0.12, 0.3, 1.68), s), ico(0.13, (0.75, 0.6, 1.5), s), ico(0.08, (0.95, 0.5, 1.85), s))
    return (0.8, 1.7, 0.75)

def b2():  # Der Specht hat Schluckauf
    dazu(cyl(0.5, 2.7, (-0.75, 0, 1.0), mat("Rinde", (0.45, 0.3, 0.18)), 9), cyl(0.17, 0.08, (-0.3, 0.12, 1.62), mat("Loch", (0.14, 0.08, 0.05)), 8, rot=(0, math.pi / 2, 0)))
    s = mat("SFeder", (0.13, 0.14, 0.2)); w = mat("SWeiss", (0.97, 0.95, 0.9)); r = mat("SRot", (0.9, 0.16, 0.12)); g = mat("SSchnabel", (0.98, 0.75, 0.2))
    dazu(ico(0.42, (0.42, 0, 0.95), s, 2, (0.8, 0.85, 1.35)), ico(0.34, (0.31, 0.06, 0.93), w, 2, (0.8, 0.8, 1.35)), ico(0.31, (0.32, 0, 1.6), s, 2))
    dazu(ico(0.22, (0.2, 0.14, 1.56), w, 2), box((0.42, 0.16, 0.3), (0.42, 0, 1.92), r, 0.05, rot=(0, -0.5, 0), taper=(0.35, 0.6)))
    dazu(cyl(0.1, 0.55, (-0.12, 0.05, 1.6), g, 6, rot=(0, -math.pi / 2, 0), r2=0.01), box((0.16, 0.24, 0.75), (0.68, 0, 0.35), s, 0.03, rot=(0, 0.35, 0)))
    dazu(ico(0.085, (0.16, 0.27, 1.68), w, 2), ico(0.05, (0.13, 0.34, 1.68), s, 1))
    for i, h in enumerate((2.3, 2.62)): dazu(ico(0.1 + i * 0.05, (0.0 + i * 0.25, 0, h), w))
    return (0.35, 1.9, 0.35)

def b3():  # Mondlicht im Harzeimer
    m = mat("Eimer", (0.62, 0.42, 0.24)); e = mat("Reif", (0.35, 0.36, 0.4))
    dazu(cyl(0.72, 1.15, (0, 0, 0.58), m, 11, r2=0.95), cyl(0.8, 0.1, (0, 0, 0.3), e, 11), cyl(0.92, 0.1, (0, 0, 0.88), e, 11))
    dazu(cyl(0.84, 0.05, (0, 0, 1.14), mat("Harz", (0.95, 0.6, 0.12), emit=(0.5, 0.25, 0.02)), 11))
    bpy.ops.mesh.primitive_torus_add(major_radius=0.93, minor_radius=0.045, major_segments=14, minor_segments=5, location=(0, -0.05, 1.18), rotation=(math.pi / 2, 0, 0))
    o = bpy.context.active_object; o.data.materials.append(e); dazu(o)
    mo = mat("Mondsichel", (1.0, 0.93, 0.62), emit=(0.35, 0.3, 0.12))
    pts = [(math.cos(a) * 0.62, math.sin(a) * 0.62) for a in [math.radians(x) for x in range(60, 301, 20)]] + [(math.cos(a) * 0.52 + 0.26, math.sin(a) * 0.52) for a in [math.radians(x) for x in range(280, 79, -20)]]
    s = prism(pts, 0.2, (0.05, 0, 1.75), mo, plane='XZ'); dazu(s)
    for p in ((0.72, 0, 2.2, 0.09), (0.55, 0, 1.6, 0.07), (-0.85, 0, 2.3, 0.08)): dazu(ico(p[3], p[:3], mo))
    return (0.35, 1.8, 0.75)

def b4():  # Affen klauen keine Noten
    t = lade("affe", AFFE, 1.9)
    arm(t, "AffeArmL", 2.6, 0.25); arm(t, "AffeArmR", 2.6, -0.25)
    note((0.5, 0.25, 2.0), 1.25, (0.98, 0.93, 0.8), True)
    return (0.25, 1.9, 0.2)

def b5():  # Opas Stiefel tanzen allein
    lade("items", ["stiefel"], 1.3, (-0.55, 0, 0.0), (0.15, 0.0, 0.5))
    lade("items", ["stiefel"], 1.3, (0.6, 0, 0.55), (-0.35, 0.3, -0.4))
    note((-0.75, 0, 1.75), 0.9, (0.98, 0.93, 0.8))
    s = mat("Staub", (0.88, 0.8, 0.66))
    for x in (0.35, 0.65, 0.95): dazu(ico(0.12, (x, 0.1, 0.12), s))
    return (0.5, 1.8, 0.55)

def b6():  # Regen auf dem Bananenblatt
    g = mat("Blatt", (0.36, 0.68, 0.24)); d = mat("Rippe", (0.62, 0.85, 0.4)); w = mat("Tropfen", (0.45, 0.78, 0.98))
    n = 10
    for i in range(n):  # das Blatt hängt im Bogen, jedes Stück schließt ans nächste an
        a = (i + 0.5) / n; wi = 0.5 - 1.5 * a; b = 0.8 * math.sin(math.pi * (0.1 + 0.85 * a)) + 0.08
        y = -1.0 + sum(0.24 * math.cos(0.5 - 1.5 * (j + 0.5) / n) for j in range(i)); z = 0.55 + sum(0.24 * math.sin(0.5 - 1.5 * (j + 0.5) / n) for j in range(i))
        for q in (-1, 1): dazu(box((b, 0.29, 0.06), (q * b * 0.47, y, z - 0.04), g if i % 2 else mat("Blatt2", (0.3, 0.6, 0.2)), rot=(wi, q * 0.2, 0)))
        dazu(box((0.1, 0.28, 0.1), (0, y, z + 0.04), d, rot=(wi, 0, 0)))
    for p in ((-0.5, 0.3, 1.35), (0.15, -0.1, 1.65), (0.6, 0.4, 1.2), (-0.15, 0.7, 1.05), (0.75, -0.4, 1.75), (-0.8, -0.3, 1.8)):
        dazu(ico(0.13, p, w, 1), cyl(0.115, 0.26, (p[0], p[1], p[2] + 0.17), w, 6, r2=0.0))
    return (0.7, 1.5, 0.9)

def b7():  # Alle hüpfen, Baum fällt
    g = mat("Laub", (0.32, 0.64, 0.25)); g2 = mat("Laub2", (0.42, 0.74, 0.3))
    stumpf(0.42, 0.4, (-0.8, 0, 0))
    a = 0.85
    c, s = math.cos(a), math.sin(a)
    def p(h, q=0): return (-0.62 + s * h + c * q, 0, 0.5 + c * h - s * q)
    dazu(cyl(0.3, 1.2, p(0.6), mat("Rinde", (0.42, 0.27, 0.15)), 8, rot=(0, a, 0)))
    for h, r, m in ((1.45, 0.75, g), (1.9, 0.6, g2), (2.3, 0.4, g)): dazu(ico(r, p(h), m))
    t = mat("Stoss", (0.98, 0.86, 0.35))
    for i in range(3): dazu(box((0.09, 0.08, 0.4), (-1.3 + i * 0.32, 0, 1.15 + 0.16 * i), t, rot=(0, -0.5 + i * 0.3, 0)))
    return (0.1, 1.9, 0.35)

def b8():  # Tango mit dem Baumstumpf
    stumpf(0.72, 1.05)
    w = mat("AugeW", (0.98, 0.96, 0.9)); s = mat("AugeS", (0.12, 0.08, 0.06)); r = mat("Rose", (0.88, 0.12, 0.16)); g = mat("Stiel", (0.3, 0.6, 0.24))
    for x in (-0.24, 0.24): dazu(ico(0.15, (x, 0.62, 0.8), w, 2), ico(0.08, (x + 0.03, 0.74, 0.8), s, 1), box((0.3, 0.08, 0.08), (x, 0.72, 1.0), s, rot=(0, 0.35 if x > 0 else -0.35, 0)))
    dazu(box((0.55, 0.07, 0.09), (0, 0.7, 0.45), s), cyl(0.035, 1.1, (0, 0.78, 0.47), g, 6, rot=(0, math.pi / 2 + 0.12, 0)))
    for i in range(6): dazu(ico(0.15, (0.62 + 0.11 * math.cos(i), 0.78 + 0.05 * math.sin(i * 2), 0.42 + 0.11 * math.sin(i)), r))
    dazu(box((0.2, 0.05, 0.12), (-0.3, 0.8, 0.56), g, rot=(0, 0.5, 0)))
    hut = mat("Hut", (0.16, 0.13, 0.15)); dazu(cyl(0.72, 0.07, (0, -0.02, 1.16), hut, 12), cyl(0.42, 0.34, (0, -0.02, 1.36), hut, 10, r2=0.37), cyl(0.435, 0.09, (0, -0.02, 1.24), r, 10))
    return (0.45, 1.9, 0.45)

def b9():  # Dschungel-Blues: Fritz' Gitarre mit Hut
    lade("gitarre", ["Gitarre"], 2.5, (0, 0, 0), (0, 0.35, 0))
    b = mat("Blau", (0.24, 0.46, 0.85))
    dazu(cyl(0.6, 0.07, (0.5, 0.0, 2.32), b, 11, rot=(0, 0.35, 0)), cyl(0.36, 0.34, (0.56, 0.0, 2.5), b, 10, rot=(0, 0.35, 0), r2=0.3))
    note((-0.95, 0.1, 1.5), 1.0, (0.5, 0.75, 1.0)); note((-1.05, 0.1, 0.6), 0.7, (0.5, 0.75, 1.0))
    return (0.15, 1.9, 0.2)

def b10():  # Hau ruck, kleiner Baum
    g = mat("Laub", (0.4, 0.74, 0.3)); g2 = mat("Laub2", (0.32, 0.64, 0.25))
    dazu(cyl(0.22, 0.9, (0, 0, 0.45), mat("Rinde", (0.45, 0.3, 0.18)), 8), ico(0.6, (0, 0, 1.25), g), ico(0.42, (0.05, 0.05, 1.8), g2))
    lade("anfang", ["OpasAxt"], 1.5, (0.72, 0.15, 0.0), (0, -0.95, 0))
    return (0.3, 1.9, 0.4)

def b11():  # Der Affe hat mein Brot
    t = lade("affe", AFFE, 1.9)
    arm(t, "AffeArmL", 1.45, 0.15); arm(t, "AffeArmR", 1.45, -0.15)
    k = mat("Kruste", (0.8, 0.48, 0.2)); h = mat("Krume", (0.98, 0.84, 0.58))
    dazu(ico(0.45, (0, 0.72, 0.62), k, 2, (1.45, 0.8, 0.72)))
    for x in (-0.32, 0.0, 0.32): dazu(box((0.09, 0.36, 0.06), (x, 0.86, 0.9), h, rot=(0.5, 0, 0.35)))
    dazu(ico(0.2, (0.56, 0.95, 0.78), h, 2))
    return (0.35, 1.8, 0.35)

def b12():  # Gute Nacht, alter Baum: ein schlafender Baum
    r = mat("Rinde", (0.47, 0.32, 0.2)); d = mat("Dunkel", (0.2, 0.12, 0.07)); g = mat("Laub", (0.22, 0.45, 0.32)); g2 = mat("Laub2", (0.28, 0.54, 0.36))
    dazu(cyl(0.75, 1.3, (0, 0, 0.65), r, 10, r2=0.6))
    for p in ((-0.55, 0, 1.55, 0.62), (0.55, 0, 1.55, 0.62), (0, -0.1, 1.85, 0.75), (0, 0.25, 1.5, 0.5)): dazu(ico(p[3], p[:3], g if p[0] else g2))
    for x in (-0.28, 0.28):
        for i in range(5):
            a = math.pi + i * math.pi / 4
            dazu(box((0.13, 0.07, 0.06), (x + math.cos(a) * 0.15, 0.68, 0.85 + math.sin(a) * 0.1), d, rot=(0, -a - math.pi / 2, 0)))
    dazu(ico(0.14, (0, 0.72, 0.62), mat("Nase", (0.6, 0.42, 0.26))), ico(0.1, (0, 0.7, 0.38), d, 1, (1.1, 0.5, 0.9)))
    z = mat("Zzz", (0.98, 0.93, 0.8))
    for x, y, gr in ((0.95, 1.95, 0.75), (1.25, 2.45, 1.0)):
        for k, ro in ((1, 0), (-1, 0), (0, 0.85)): dazu(box((0.36 * gr, 0.08, 0.08 * gr), (x, 0.3, y + k * 0.17 * gr), z, rot=(0, -ro, 0)))
    return (0.2, 1.9, 0.25)

def b13():  # Quak-Rock
    lade("tiere", ["Frosch"], 1.5)
    lade("gitarre", ["Gitarre"], 1.35, (0.0, 0.8, -0.35), (0, 1.15, 0))
    r = mat("Blitz", (1.0, 0.82, 0.2))
    for x, q in ((-1.05, 1), (1.1, -1)): dazu(prism([(0, 0.55), (0.2 * q, 0.55), (0.08 * q, 0.2), (0.26 * q, 0.2), (-0.1 * q, -0.4), (0.0, 0.05), (-0.16 * q, 0.05)], 0.08, (x, 0, 1.35), r, plane='XZ'))
    return (0.25, 1.9, 0.45)

# Runde 215: zehn neue Lieder -> icons/lied_n0.png ... lied_n9.png. Aufruf mit 100 bis 109
def blitz(x, z, gr, c, y=0.0): dazu(prism([(-.1 * gr, .6 * gr), (.22 * gr, .6 * gr), (.06 * gr, .15 * gr), (.28 * gr, .15 * gr), (-.16 * gr, -.7 * gr), (.0, -.08 * gr), (-.24 * gr, -.08 * gr)], 0.14, (x, y, z), c, plane='XZ'))
def b100():  # Der Donner tanzt: Wolke mit Schuhen
    w = mat("Wolke", (0.36, 0.4, 0.55)); w2 = mat("Wolke2", (0.5, 0.55, 0.7))
    for x, z, r, m in ((-.7, 1.7, .5, w), (0, 1.95, .68, w2), (.7, 1.72, .52, w), (-.25, 1.5, .5, w), (.35, 1.5, .5, w2)): dazu(ico(r, (x, 0, z), m))
    s = mat("AugeS", (0.1, 0.08, 0.1)); g = mat("AugeW", (1, 1, .96))
    for x in (-.24, .24): dazu(ico(.15, (x, .62, 1.85), g, 2), ico(.08, (x, .75, 1.85), s, 1))
    dazu(box((.4, .06, .08), (0, .66, 1.55), s))
    for x in (-.45, .45): blitz(x, .6, .95, mat("Blitz", (1, .82, .2), emit=(.3, .22, .02)))
    return (.2, 1.9, .2)
def b101():  # Die Ameisen haben es eilig
    lade("tiere", ["Ameise"], 1.0, (.55, .1, 0), (0, 0, .9)); lade("tiere", ["Ameise"], .75, (-.6, -.1, 0), (0, 0, .9))
    g = mat("Blatt", (.4, .74, .28)); dazu(prism([(0, .5), (.4, .15), (.42, -.2), (0, -.55), (-.42, -.2), (-.4, .15)], .06, (.55, .1, 1.25), g, plane='XZ'))
    s = mat("Staub", (.9, .82, .66))
    for x, z in ((-1.15, .12), (-1.25, .35), (-1.05, .5)): dazu(ico(.13, (x, 0, z), s))
    return (.5, 1.8, .4)
def b102():  # Wasserrutsche
    r = mat("Rinne", (.95, .55, .2)); w = mat("Wasser", (.4, .76, .98)); h = mat("Holz", (.55, .36, .2))
    for i in range(9):
        a = i / 8; x = -1.0 + 2.0 * a; z = 2.0 - 1.75 * a ** .7
        d = -.85 * (1 - a * .6)
        dazu(box((.36, .8, .1), (x, 0, z), r, rot=(0, -d, 0)), box((.36, .5, .06), (x, 0, z + .08), w, rot=(0, -d, 0)))
        for y in (-.42, .42): dazu(box((.36, .08, .26), (x, y, z + .1), r, rot=(0, -d, 0)))
    for x, z in ((-.9, 1.9), (-.2, 1.1)): dazu(cyl(.07, z, (x, 0, z / 2), h, 6))
    for x, z, q in ((1.1, .5, .24), (1.35, .8, .16), (.95, .95, .14), (1.45, .35, .2), (1.2, 1.2, .1)): dazu(ico(q, (x, .1, z), w))
    return (-.3, 1.8, .7)
def b103():  # Der Elefant ist heiser: Schal um den Hals
    lade("banddschungel210", ["Tier3"], 2.5); r = mat("Schal", (.86, .18, .2)); w = mat("SchalW", (.98, .93, .82))
    for i in range(9):
        a = math.pi * (.02 + i / 8 * .96); dazu(box((.24, .16, .2), (math.cos(a) * .5, .1 + math.sin(a) * .42, 1.75), r if i % 2 else w, rot=(0, 0, a + math.pi / 2)))
    dazu(box((.2, .1, .6), (.34, .52, 1.42), r, rot=(.1, .1, 0)))
    return (.15, 1.9, .2)
def b104():  # Käse mit Loch, daraus schauen Augen
    k = mat("Kaese", (1, .8, .28)); k2 = mat("Kaese2", (.95, .66, .16)); l = mat("Loch", (.3, .18, .05)); g = mat("AugeW", (1, 1, .96), emit=(.3, .3, .25)); s = mat("AugeS", (.1, .08, .06))
    dazu(prism([(-1.2, 0), (1.2, 0), (1.2, .75), (-1.2, 1.5)], 1.0, (0, 0, .1), k, plane='XZ'))
    dazu(cyl(.34, .06, (.35, .52, .6), l, 12, rot=(math.pi / 2, 0, 0)), cyl(.16, .06, (-.75, .52, .9), k2, 10, rot=(math.pi / 2, 0, 0)), cyl(.2, .06, (-.35, .52, .35), k2, 10, rot=(math.pi / 2, 0, 0)), cyl(.12, .06, (.95, .52, .35), k2, 9, rot=(math.pi / 2, 0, 0)))
    for x in (.22, .48): dazu(ico(.1, (x, .56, .64), g, 2), ico(.05, (x + .02, .65, .64), s, 1))
    return (.3, 1.8, .45)
def b105():  # Das Huhn läuft rückwärts
    w = mat("Huhn", (.98, .95, .88)); r = mat("Kamm", (.9, .18, .16)); f = mat("Bein", (.98, .6, .15)); p = mat("Pfeil", (.95, .3, .2)); s = mat("AugeS", (.1, .08, .06))
    dazu(ico(.62, (0, 0, .95), w, 2, (1.2, .8, .95)), ico(.34, (.62, .05, 1.65), w, 2), cyl(.3, .7, (.48, .03, 1.3), w, 9, r2=.24))
    for k, z in ((-.55, .4), (-.3, .62), (0, .7)): dazu(box((.6, .16, .2), (-.72, 0, 1.1 + z * .5), w, .04, rot=(0, -k + .35, 0)))
    for k in range(3): dazu(ico(.12, (.46 + k * .15, .05, 1.97 - .04 * abs(k - 1)), r))
    dazu(cyl(.1, .3, (1.0, .08, 1.62), f, 6, rot=(0, math.pi / 2, 0), r2=.01), ico(.1, (.86, .1, 1.42), r), ico(.06, (.72, .34, 1.72), s, 1), box((.55, .1, .34), (-.05, .5, 1.0), mat("Fluegel", (.88, .84, .74)), .04))
    for x, q in ((-.2, .35), (.25, -.35)): dazu(box((.08, .08, .5), (x, .1, .28), f, rot=(0, q, 0)), box((.3, .2, .06), (x - q * .4, .14, .04), f))
    for i in range(2): dazu(prism([(-.24, 0), (.12, .26), (.12, -.26)], .1, (-1.15 - .35 * i, .1, .45), p, plane='XZ'))
    return (.1, 1.9, .25)
def b106():  # Das Faultier kommt gleich
    lade("banddschungel210", ["Tier1"], 2.5); w = mat("Uhr", (.98, .95, .86)); r = mat("UhrRand", (.75, .3, .16)); s = mat("Zeiger", (.12, .08, .06))
    dazu(cyl(.5, .14, (-.95, .5, .55), r, 14, rot=(math.pi / 2, 0, 0)), cyl(.41, .17, (-.95, .52, .55), w, 14, rot=(math.pi / 2, 0, 0)), box((.06, .05, .32), (-.95, .63, .68), s), box((.24, .05, .06), (-.85, .63, .55), s))
    return (.1, 1.9, .2)
def b107():  # Rosi zählt die Sterne
    g = mat("Stern", (1, .84, .3), emit=(.35, .26, .04)); n = mat("Nacht", (.16, .2, .45))
    dazu(cyl(1.35, .1, (0, -.3, 1.1), n, 20, rot=(math.pi / 2, 0, 0)))
    def st(x, z, r): dazu(prism([((r if k % 2 == 0 else r * .46) * math.cos(math.pi / 2 + k * math.pi / 5), (r if k % 2 == 0 else r * .46) * math.sin(math.pi / 2 + k * math.pi / 5)) for k in range(10)], .14, (x, 0, z), g, plane='XZ'))
    st(-.15, 1.15, .62); st(.75, 1.75, .3); st(-.85, 1.8, .26); st(.75, .55, .28); st(-.75, .4, .22)
    return (.12, 1.9, .1)
def b108():  # Nebel über dem See: Boot
    h = mat("Boot", (.6, .36, .18)); w = mat("Wasser", (.3, .56, .72)); d = mat("Nebel", (.88, .93, .98)); r = mat("Ruder", (.86, .68, .42))
    dazu(cyl(1.4, .1, (0, 0, 0), w, 18), prism([(-1.0, .55), (-.75, 0), (.75, 0), (1.0, .55)], .6, (0, 0, .08), h, plane='XZ'), box((1.6, .44, .06), (0, 0, .58), mat("Innen", (.35, .2, .1))))
    dazu(cyl(.05, 1.5, (.35, .5, .6), r, 6, rot=(.9, .35, 0)), box((.2, .06, .4), (.62, 1.02, .16), r, rot=(.9, .35, 0)))
    for x, z, q in ((-1.0, 1.0, .3), (-.6, 1.12, .36), (-.15, 1.02, .28), (.75, 1.45, .3), (1.1, 1.4, .22), (.4, 1.5, .24)): dazu(ico(q, (x, -.2, z), d, 1, (1.4, .7, .6)))
    return (.25, 1.8, .55)
def b109():  # Das letzte Licht im Lager: Laterne
    e = mat("Eisen", (.24, .22, .26)); l = mat("Licht", (1, .78, .3), emit=(.6, .38, .08)); f = mat("Flamme", (1, .55, .12), emit=(.6, .25, .03))
    dazu(cyl(.62, .16, (0, 0, .1), e, 8), cyl(.5, 1.1, (0, 0, .74), l, 8), cyl(.62, .12, (0, 0, 1.34), e, 8), cyl(.55, .45, (0, 0, 1.6), e, 8, r2=.12), ico(.24, (0, .42, .72), f, 1, (.7, .5, 1.3)))
    for k in range(8): a = k * math.pi / 4 + .39; dazu(box((.07, .07, 1.2), (math.cos(a) * .52, math.sin(a) * .52, .72), e))
    bpy.ops.mesh.primitive_torus_add(major_radius=.28, minor_radius=.05, major_segments=12, minor_segments=5, location=(0, 0, 2.05), rotation=(math.pi / 2, 0, 0)); o = bpy.context.active_object; o.data.materials.append(e); dazu(o)
    m = mat("Motte", (.98, .93, .8))
    for x, z in ((.95, 1.5), (-.95, 1.0)): dazu(ico(.06, (x, .2, z), m), box((.2, .03, .14), (x - .12, .2, z + .08), m, rot=(0, .6, 0)), box((.2, .03, .14), (x + .12, .2, z + .08), m, rot=(0, -.6, 0)))
    return (.25, 1.9, .3)

# Runde 216: die harten Lieder
def _blitz(x, z, g, w): return prism([(x - .05 * w, z + .5 * w), (x + .25 * w, z + .5 * w), (x + .08 * w, z + .1 * w), (x + .3 * w, z + .1 * w), (x - .2 * w, z - .55 * w), (x - .02 * w, z - .08 * w), (x - .25 * w, z - .08 * w)], .14, (0, -.1, 0), g, plane='XZ')
def b110():  # Stampf, bis der Stumpf wackelt: Stiefel auf dem Stumpf, Risse und Blitze
    h = mat("Stumpf", (.5, .3, .16)); s = mat("Schnitt", (.93, .76, .48)); r = mat("Ring", (.72, .5, .26)); b = mat("Stiefel", (.2, .2, .25)); o = mat("Sohle", (.86, .22, .16)); g = mat("Blitz", (1, .8, .2), emit=(.5, .33, .03))
    dazu(cyl(.95, .8, (0, 0, .4), h, 11, r2=.8), cyl(.8, .07, (0, 0, .82), s, 11), cyl(.5, .08, (0, 0, .83), r, 11), cyl(.4, .09, (0, 0, .83), s, 11))
    dazu(box((1.05, .5, .14), (.1, .05, .94), o, .03), box((1.0, .46, .34), (.12, .05, 1.16), b, .1), box((.5, .46, .8), (-.14, .05, 1.6), b, .08), box((.58, .54, .16), (-.14, .05, 2.02), o, .04))
    for z in (1.4, 1.6, 1.8): dazu(box((.05, .3, .06), (.13, .05, z), s))
    dazu(_blitz(-1.05, 1.5, g, .95), _blitz(1.15, 1.6, g, .8))
    return (.3, 1.9, .5)
def b111():  # Regen im Werkzeugkasten
    r = mat("Kasten", (.82, .17, .13)); d = mat("KastenD", (.52, .09, .08)); e = mat("Eisen", (.75, .78, .84), .4, .5); w = mat("Tropfen", (.35, .68, 1), emit=(.03, .1, .2)); h = mat("Holz", (.72, .45, .2)); n = mat("Wolke", (.62, .67, .78))
    dazu(box((1.9, .8, .62), (0, 0, .4), r, .05), box((1.96, .86, .1), (0, 0, .72), d, .03), box((.3, .06, .2), (0, .43, .58), e, .02))
    dazu(cyl(.06, .8, (-.5, 0, 1.0), h, 7, rot=(0, -.35, 0)), box((.5, .2, .2), (-.64, 0, 1.4), e, .03, rot=(0, -.35, 0)), cyl(.07, .5, (.4, 0, .95), mat("Griff", (1, .7, .15)), 7, rot=(0, .3, 0)), cyl(.03, .5, (.54, 0, 1.4), e, 6, rot=(0, .3, 0)))
    for x, z, q in ((-.5, 2.2, .3), (-.1, 2.35, .4), (.4, 2.2, .32)): dazu(ico(q, (x, -.1, z), n, 1, (1.2, .7, .8)))
    for x, z in ((-.95, 1.5), (-.15, 1.65), (.2, 1.3), (.95, 1.7), (1.05, 1.05), (-1.1, .95)): dazu(ico(.1, (x, .25, z), w, 1), cyl(.085, .2, (x, .25, z + .13), w, 7, r2=.005))
    return (.2, 1.9, .5)
def b112():  # Motoröl und Moos: Ölkanne, auf der Moos wächst
    k = mat("Kanne", (.93, .6, .12), .4, .5); d = mat("KanneD", (.25, .24, .28)); m = mat("Moos", (.35, .62, .2)); m2 = mat("Moos2", (.52, .78, .28)); o = mat("Oel", (.1, .08, .13), .2)
    dazu(cyl(.75, .95, (0, 0, .52), k, 14), cyl(.76, .1, (0, 0, .08), d, 14), cyl(.75, .4, (0, 0, 1.19), k, 14, r2=.2), cyl(.1, 1.25, (.72, 0, 1.5), d, 8, rot=(0, .8, 0), r2=.05), box((.12, .16, .8), (-.95, 0, .85), d, .04), box((.35, .16, .12), (-.8, 0, 1.22), d, .03), box((.35, .16, .12), (-.8, 0, .48), d, .03))
    for x, y, z, q in ((-.35, .3, 1.12, .26), (-.1, .42, 1.05, .2), (.15, .2, 1.32, .22), (-.6, .3, .95, .18), (.35, .5, .16, .24), (.6, .3, .1, .2), (-.45, .55, .12, .22)): dazu(ico(q, (x, y, z), m if q > .2 else m2, 1, (1.2, .9, .7)))
    dazu(ico(.13, (1.32, .05, 1.55), o, 1), cyl(.11, .24, (1.32, .05, 1.68), o, 7, r2=.005), cyl(.4, .05, (1.2, .1, .03), o, 12))
    return (.25, 1.9, .5)
def b113():  # Vollgas durchs Unterholz: Baumstamm auf Rädern mit Flammen
    h = mat("Stamm", (.58, .34, .17)); s = mat("Schnitt", (.95, .8, .52)); r = mat("Reifen", (.14, .13, .16)); n = mat("Nabe", (.85, .87, .92)); f = mat("Feuer", (1, .42, .08), emit=(.5, .17, .02)); g = mat("Glut", (1, .82, .25), emit=(.55, .38, .06)); b = mat("Blatt", (.35, .68, .22))
    dazu(cyl(.42, 1.9, (.1, 0, .85), h, 10, rot=(0, math.pi / 2, 0)), cyl(.36, .05, (1.07, 0, .85), s, 10, rot=(0, math.pi / 2, 0)), cyl(.16, .55, (.2, 0, 1.35), h, 7), cyl(.13, .05, (.2, 0, 1.64), s, 7))
    for x in (-.45, .7): dazu(cyl(.42, .24, (x, .45, .42), r, 14, rot=(math.pi / 2, 0, 0)), cyl(.2, .27, (x, .46, .42), n, 10, rot=(math.pi / 2, 0, 0)))
    for z, l, m_ in ((.72, .9, f), (1.0, .75, f), (.86, .55, g)): dazu(cyl(.17, l, (-.88 - l / 2, 0, z), m_, 7, rot=(0, -math.pi / 2, 0), r2=.01))
    for x, z, q in ((.95, 1.5, .7), (-.4, 1.6, -.5), (-1.2, 1.55, .3)): dazu(ico(.17, (x, .1, z), b, 1, (1.5, .3, .7)))
    return (.25, 1.9, .4)
def b114():  # Die Wurzel schläft nicht: Wurzel mit wachen Augen
    h = mat("Wurzel", (.45, .27, .16)); d = mat("WurzelD", (.32, .18, .1)); w = mat("AugeW", (1, .95, .6), emit=(.5, .42, .1)); s = mat("AugeS", (.08, .06, .06)); m = mat("Moos", (.38, .66, .24)); e = mat("Erde", (.26, .17, .12))
    dazu(cyl(1.25, .16, (0, 0, .08), e, 14), cyl(.62, 1.15, (0, 0, .7), h, 10, r2=.48), cyl(.5, .22, (0, 0, 1.35), m, 10, r2=.36))
    for a in (0.3, 1.2, 2.0, 2.9, 4.2, 5.4): dazu(cyl(.2, .95, (math.cos(a) * .75, math.sin(a) * .6, .3), h if a < 3 else d, 7, rot=(-math.sin(a) * 1.1, math.cos(a) * 1.1, 0), r2=.06))
    for x in (-.24, .24): dazu(ico(.21, (x, .5, .95), w, 2, (1, .6, 1.1)), ico(.09, (x * .85, .63, .93), s, 1), box((.4, .1, .09), (x, .58, 1.17), d, rot=(0, .3 if x > 0 else -.3, 0)))
    dazu(box((.42, .1, .07), (0, .58, .58), s, .02)); dazu(cyl(.05, .6, (.2, 0, 1.6), h, 6, rot=(0, .4, 0)), ico(.14, (.36, 0, 1.92), m, 1, (1.5, .5, .8)))
    return (.1, 1.9, .3)

if __name__ == "__main__":
    for i in [int(a) for a in sys.argv[1:]] or range(14):
        reset(); ALLE.clear()
        blick = globals()["b%d" % i]()
        bpy.context.view_layer.update()
        datei = os.path.join(W, "icons", ("lied_%d.png" % i) if i < 100 else "lied_n%d.png" % (i - 100))
        render_icon(datei, ALLE, 256, cam_dir=blick)
        from PIL import Image
        b = Image.open(datei).convert("RGBA"); b = b.crop(b.getbbox()); g = int(max(b.size) * 1.04)  # Ränder weg, damit man im kleinen Kreis etwas erkennt
        q = Image.new("RGBA", (g, g)); q.paste(b, ((g - b.size[0]) // 2, (g - b.size[1]) // 2)); q.resize((128, 128), Image.LANCZOS).save(datei)
