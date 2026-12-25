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

if __name__ == "__main__":
    for i in [int(a) for a in sys.argv[1:]] or range(14):
        reset(); ALLE.clear()
        blick = globals()["b%d" % i]()
        bpy.context.view_layer.update()
        datei = os.path.join(W, "icons", "lied_%d.png" % i)
        render_icon(datei, ALLE, 256, cam_dir=blick)
        from PIL import Image
        b = Image.open(datei).convert("RGBA"); b = b.crop(b.getbbox()); g = int(max(b.size) * 1.04)  # Ränder weg, damit man im kleinen Kreis etwas erkennt
        q = Image.new("RGBA", (g, g)); q.paste(b, ((g - b.size[0]) // 2, (g - b.size[1]) // 2)); q.resize((128, 128), Image.LANCZOS).save(datei)
