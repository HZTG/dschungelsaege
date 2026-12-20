# Update 44 "Minen & Zwergen-Hoehlen": Mineneingang, Foerderturm, Lore, Schienen, Hoehlen-Kuppel, Erzadern,
# Zwergen-Schmiede (Amboss, kalte Esse, Statue, Saeulen, Gruft), Fledermaus, Skelett-Zwerg, Erz-Items + Icons.
# Blender: z oben, Gesicht +Y (= Godot -Z).  -> models/minen.glb
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
import bmesh, bpy
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
I = os.path.join(D, "..", "icons")
random.seed(44)

reset()
WOOD = mat("Wood", (0.5, 0.33, 0.18)); WOODD = mat("WoodDark", (0.3, 0.19, 0.1)); METAL = mat("Metal", (0.42, 0.42, 0.46), 0.8, 0.45)
RUST = mat("Rost", (0.5, 0.3, 0.2), 0.5, 0.7); DARK = mat("Dunkel", (0.02, 0.02, 0.03)); FELS = mat("Fels", (0.42, 0.4, 0.4))
FELSD = mat("FelsDunkel", (0.26, 0.24, 0.25)); ERDE = mat("Erde", (0.3, 0.24, 0.2)); GRAS = mat("Gras", (0.36, 0.55, 0.25))
COPPER = mat("Kupfer", (0.9, 0.5, 0.25), 0.7, 0.35); IRON = mat("Eisen", (0.6, 0.55, 0.55), 0.6, 0.4); IRONR = mat("EisenRot", (0.62, 0.3, 0.22))
GLUT = mat("Glut", (1.0, 0.45, 0.1), emit=(1.0, 0.35, 0.05)); KRIST = mat("Kristall", (0.45, 0.9, 1.0), 0.1, 0.1, emit=(0.2, 0.7, 0.9))
AMBER = mat("Bernstein", (1.0, 0.65, 0.15), 0.0, 0.15, emit=(0.4, 0.2, 0.0)); GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.9, 0.3)
LAMP = mat("Lamp", (1.0, 0.8, 0.4), emit=(1.0, 0.7, 0.3)); BONE = mat("Bone", (0.88, 0.84, 0.72)); BONED = mat("BoneDark", (0.15, 0.12, 0.12))
RUNE = mat("Rune", (0.4, 0.9, 1.0), emit=(0.2, 0.8, 1.0)); STATUE = mat("Statue", (0.55, 0.54, 0.5)); BEARD = mat("StatueBart", (0.5, 0.48, 0.44))
BAT = mat("Fledermaus", (0.18, 0.14, 0.16)); BATW = mat("Flughaut", (0.3, 0.22, 0.25)); EYER = mat("Augen", (1.0, 0.3, 0.2), emit=(1.0, 0.2, 0.1))
KOHLE = mat("Kohle", (0.12, 0.11, 0.11))
out = {}


def keep(o):
    out[o.name] = o
    return o


def ring_mesh(name, rings, verts, mat_of, jitter=0.0, cap=True, flip=False):
    me = bpy.data.meshes.new(name); o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); rows = []
    for k, (z, r) in enumerate(rings):
        row = []
        for i in range(verts):
            a = math.tau * i / verts + (0.5 * math.tau / verts if k % 2 else 0)
            inner = 0 < k < len(rings) - 1
            rr = r * (1.0 + (random.uniform(-jitter, jitter) if inner else 0))
            row.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, z + (random.uniform(-1, 1) * jitter * 6 if inner else 0))))
        rows.append(row)
    for k in range(len(rows) - 1):
        for i in range(verts):
            j = (i + 1) % verts
            f = bm.faces.new((rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]))
            f.material_index = mat_of((rings[k][0] + rings[k + 1][0]) / 2)
    if cap:
        top = bm.faces.new(rows[-1]); top.material_index = mat_of(rings[-1][0])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if flip:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    bpy.context.view_layer.objects.active = o
    return o


def lump(r, loc, m, sub=1, sq=(1, 1, 0.75)):
    o = ico(r, loc, m, sub, sq)
    bm = bmesh.new(); bm.from_mesh(o.data)
    for v in bm.verts:
        v.co *= random.uniform(0.85, 1.15)
    bm.to_mesh(o.data); bm.free()
    return o


# Mineneingang: Felshuegel, Holzportal, dunkler Schacht, Schienen raus, Laternen
h = ring_mesh("Huegel", [(-0.5, 10.5), (2.0, 9.2), (4.5, 6.8), (6.5, 3.8), (7.4, 1.5)], 11, lambda z: 1 if z > 5.6 else 0, jitter=0.08)
h.data.materials.append(FELS); h.data.materials.append(GRAS)
for p in h.data.polygons: p.use_smooth = False
e = [h, box((3.4, 3.0, 3.6), (0, 8.4, 1.8), DARK), box((0.45, 0.45, 4.2), (-1.95, 9.9, 2.1), WOOD, 0.04), box((0.45, 0.45, 4.2), (1.95, 9.9, 2.1), WOOD, 0.04),
     box((4.9, 0.5, 0.5), (0, 9.9, 4.3), WOOD, 0.04), box((0.25, 0.25, 1.6), (-1.4, 9.95, 3.6), WOODD, 0.02, rot=(0, 0.8, 0)),
     box((0.25, 0.25, 1.6), (1.4, 9.95, 3.6), WOODD, 0.02, rot=(0, -0.8, 0)), box((2.0, 0.12, 0.6), (0, 10.2, 4.95), WOODD, 0.02),
     box((0.3, 0.3, 0.4), (-2.5, 10.1, 3.4), LAMP, 0.03), box((0.3, 0.3, 0.4), (2.5, 10.1, 3.4), LAMP, 0.03)]
for y in range(9):
    e.append(box((1.8, 0.22, 0.12), (0, 9.0 + y * 0.6, 0.06), WOODD))
e += [box((0.08, 5.4, 0.12), (-0.55, 11.4, 0.16), METAL), box((0.08, 5.4, 0.12), (0.55, 11.4, 0.16), METAL)]
keep(join(e, "Mineneingang"))

# Foerderturm: A-Gestell mit grossem Seilrad
f = []
for s in (-1, 1):
    f += [box((0.3, 0.3, 9.0), (s * 1.6, -0.9, 4.3), WOOD, 0.03, rot=(0.12, s * -0.12, 0)), box((0.3, 0.3, 9.0), (s * 1.6, 0.9, 4.3), WOOD, 0.03, rot=(-0.12, s * -0.12, 0))]
    for zz in (2.5, 5.5):
        f.append(box((0.18, 2.2, 0.18), (s * 1.45, 0, zz), WOODD))
f += [box((3.6, 0.3, 0.3), (0, 0, 8.7), WOOD, 0.03), cyl(1.6, 0.18, (0, 0, 9.4), METAL, 18, rot=(0, math.pi / 2, 0)),
      cyl(1.3, 0.2, (0, 0, 9.4), DARK, 18, rot=(0, math.pi / 2, 0)), cyl(0.25, 0.4, (0, 0, 9.4), RUST, 8, rot=(0, math.pi / 2, 0))]
for k in range(6):
    a = k * math.pi / 3
    f.append(box((0.1, 0.1, 2.8), (0, 0, 9.4), METAL, rot=(a, 0, 0)))
keep(join(f, "Foerderturm"))

# Lore mit Erz
l = [box((1.3, 1.8, 0.8), (0, 0, 0.75), RUST, 0.06, taper=(1.15, 1.1)), box((1.15, 1.65, 0.1), (0, 0, 1.12), DARK)]
for x in (-0.55, 0.55):
    for y in (-0.6, 0.6):
        l.append(cyl(0.24, 0.12, (x, y, 0.28), METAL, 10, rot=(0, math.pi / 2, 0)))
for k in range(6):
    l.append(lump(0.28, (random.uniform(-0.35, 0.35), random.uniform(-0.55, 0.55), 1.2), COPPER if k % 2 else FELS))
keep(join(l, "Lore"))

# Schiene 2 m
s = [box((0.08, 2.0, 0.12), (-0.55, 0, 0.16), METAL), box((0.08, 2.0, 0.12), (0.55, 0, 0.16), METAL)]
for y in (-0.7, 0.0, 0.7):
    s.append(box((1.6, 0.24, 0.12), (0, y, 0.06), WOODD))
keep(join(s, "Schiene"))

# Hoehlen-Kuppel (innen sichtbar) + Boden
dome = ring_mesh("Kuppel", [(-0.5, 27.0), (3.0, 26.5), (7.0, 24.0), (10.5, 19.0), (13.0, 12.0), (14.5, 5.0)], 20,
                 lambda z: 1 if z > 9 else 0, jitter=0.06, cap=True, flip=True)
dome.data.materials.append(FELS); dome.data.materials.append(FELSD)
for p in dome.data.polygons: p.use_smooth = False
keep(join([dome], "Hoehle"))
keep(join([cyl(27.5, 0.6, (0, 0, -0.3), ERDE, 20)], "Hoehlenboden"))
# Tropfsteine (Decke) + Stalagmiten (Boden)
keep(join([cyl(0.7, 3.5, (0, 0, -1.75), FELSD, 6, r2=0.05, rot=(math.pi, 0, 0))], "Tropfstein"))
keep(join([cyl(0.9, 2.6, (0, 0, 1.3), FELS, 6, r2=0.08), cyl(0.5, 1.6, (0.8, 0.3, 0.8), FELS, 6, r2=0.05)], "Stalagmit"))

# Erzadern: Felsbrocken mit Erz drin
for nm, ore, n in (("ErzKupfer", COPPER, 7), ("ErzEisen", IRONR, 7), ("ErzGlut", GLUT, 8)):
    b = [lump(1.0, (0, 0, 0.6), FELSD if nm == "ErzGlut" else FELS, 1), lump(0.7, (0.6, 0.3, 0.4), FELS, 1)]
    for k in range(n):
        a = random.uniform(0, math.tau)
        b.append(box((0.32, 0.32, 0.42), (math.cos(a) * 0.85, math.sin(a) * 0.85, random.uniform(0.3, 1.2)), ore, 0.03,
                     rot=(random.uniform(-0.6, 0.6), random.uniform(-0.6, 0.6), a), taper=(0.6, 0.6)))
    keep(join(b, nm))
kr = [lump(0.8, (0, 0, 0.4), FELSD, 1)]
for k in range(7):
    a = k * math.tau / 7 + random.uniform(-0.3, 0.3)
    hh = random.uniform(1.0, 2.4)
    kr.append(cyl(0.22, hh, (math.cos(a) * 0.45, math.sin(a) * 0.45, hh / 2 + 0.3), KRIST, 6, r2=0.03, rot=(math.sin(a) * 0.4, -math.cos(a) * 0.4, 0)))
keep(join(kr, "Kristallader"))

# Stuetzbalken + Laterne
keep(join([box((0.35, 0.35, 4.5), (-2.2, 0, 2.25), WOOD, 0.04), box((0.35, 0.35, 4.5), (2.2, 0, 2.25), WOOD, 0.04),
           box((5.0, 0.4, 0.4), (0, 0, 4.6), WOOD, 0.04), box((0.25, 0.25, 1.2), (-1.8, 0, 4.0), WOODD, 0.02, rot=(0, 0.8, 0)),
           box((0.25, 0.25, 1.2), (1.8, 0, 4.0), WOODD, 0.02, rot=(0, -0.8, 0)), box((0.3, 0.3, 0.4), (0, -0.25, 4.1), LAMP, 0.03)], "Stuetze"))

# Zwergen-Schmiede (kalt, keine Flammen): Amboss, Esse, Statue, Saeule, Gruft-Tor
keep(join([box((1.8, 1.4, 1.0), (0, 0, 0.5), FELS, 0.06), box((0.6, 0.5, 0.6), (0, 0, 1.3), METAL, 0.04),
           box((1.6, 0.7, 0.4), (0, 0, 1.8), METAL, 0.05, taper=(1.0, 0.8)), box((0.7, 0.3, 0.25), (1.05, 0, 1.85), METAL, 0.03, taper=(0.3, 0.6)),
           box((0.5, 0.02, 0.3), (0, -0.71, 0.55), RUNE), box((0.08, 0.6, 0.08), (-0.4, 0.2, 2.1), WOODD, rot=(0.4, 0, 0.3)),
           box((0.3, 0.2, 0.2), (-0.4, 0.45, 2.35), METAL, 0.02)], "Zwergenamboss"))
keep(join([box((2.6, 2.0, 1.2), (0, 0, 0.6), FELS, 0.08), box((2.0, 1.4, 0.3), (0, 0, 1.3), KOHLE, 0.04), box((1.0, 1.0, 3.0), (0, 0.6, 2.8), FELS, 0.06, taper=(0.6, 0.6)),
           box((2.2, 0.1, 0.5), (0, -1.02, 0.7), FELSD), box((0.4, 0.02, 0.4), (-0.6, -1.08, 0.7), RUNE), box((0.4, 0.02, 0.4), (0.6, -1.08, 0.7), RUNE)], "Esse"))
st = [box((1.6, 1.6, 0.6), (0, 0, 0.3), FELS, 0.06), box((1.1, 0.8, 1.4), (0, 0, 1.3), STATUE, 0.08, taper=(0.85, 0.9)),
      ico(0.45, (0, 0, 2.35), STATUE, 1), box((0.9, 0.5, 1.2), (0, -0.25, 1.75), BEARD, 0.1, taper=(0.4, 0.6), rot=(0, 0, math.pi)),
      cyl(0.55, 0.35, (0, 0, 2.65), STATUE, 8, r2=0.4), box((0.12, 0.12, 0.6), (-0.35, 0, 3.0), STATUE, 0.02, rot=(0, -0.6, 0)),
      box((0.12, 0.12, 0.6), (0.35, 0, 3.0), STATUE, 0.02, rot=(0, 0.6, 0)), box((0.12, 0.12, 2.0), (0.7, -0.3, 1.6), STATUE, 0.02),
      box((0.6, 0.1, 0.5), (0.7, -0.3, 2.5), STATUE, 0.02)]
keep(join(st, "Zwergenstatue"))
keep(join([cyl(0.8, 3.4, (0, 0, 1.7), FELS, 8), cyl(1.0, 0.4, (0, 0, 0.2), FELS, 8), cyl(0.82, 0.9, (0.1, 0, 3.6), FELS, 8, rot=(0.3, 0.2, 0)),
           box((0.5, 0.02, 0.5), (0, -0.8, 1.8), RUNE)], "Saeule"))
g = [box((5.0, 1.2, 5.0), (0, 0, 2.5), FELSD, 0.1), box((3.0, 0.4, 3.6), (0, -0.55, 1.8), FELS, 0.05), box((0.1, 0.02, 3.4), (0, -0.78, 1.8), DARK),
     ico(0.45, (0, -0.8, 4.2), BONE, 1, (1, 0.7, 1)), box((0.14, 0.05, 0.14), (-0.16, -1.1, 4.25), BONED), box((0.14, 0.05, 0.14), (0.16, -1.1, 4.25), BONED)]
for k in range(4):
    g.append(box((0.3, 0.02, 0.3), (-1.0 + k * 0.66, -0.78, 3.7), RUNE))
keep(join(g, "Gruft"))

# Fledermaus: Koerper + zwei Fluegel (Ursprung an der Schulter)
keep(join([ico(0.12, (0, 0, 0), BAT, 1, (0.8, 1.2, 0.8)), ico(0.08, (0, 0.13, 0.04), BAT, 1), box((0.04, 0.02, 0.08), (-0.04, 0.16, 0.12), BAT),
           box((0.04, 0.02, 0.08), (0.04, 0.16, 0.12), BAT), ico(0.018, (-0.03, 0.2, 0.05), EYER, 1), ico(0.018, (0.03, 0.2, 0.05), EYER, 1)], "Fledermaus"))
for sgn, nm in ((-1, "FlugL"), (1, "FlugR")):
    keep(join([box((0.42, 0.2, 0.02), (0.22 * sgn, 0, 0), BATW, 0.0, taper=(0.5, 1.0)),
               box((0.03, 0.22, 0.03), (0.2 * sgn, 0.0, 0.01), BAT)], nm, origin=(0, 0, 0)))

# Skelett-Zwerg (untot, harmlos): Rippen, Schaedel, rostiger Helm, Knochenbart, kleine Axt
sk = [box((0.5, 0.3, 0.12), (0, 0, 0.55), BONE, 0.03), box((0.12, 0.12, 0.6), (0, 0, 0.9), BONE, 0.02)]
for k in range(4):
    sk.append(box((0.6 - k * 0.06, 0.34, 0.06), (0, 0, 0.75 + k * 0.12), BONE, 0.02, taper=(0.9, 1.0)))
sk += [ico(0.26, (0, 0, 1.4), BONE, 1, (1, 0.95, 0.9)), box((0.1, 0.05, 0.1), (-0.1, -0.24, 1.44), BONED), box((0.1, 0.05, 0.1), (0.1, -0.24, 1.44), BONED),
       cyl(0.3, 0.22, (0, 0, 1.6), RUST, 8, r2=0.22), box((0.08, 0.3, 0.06), (-0.27, 0, 1.75), BONE, 0.01, rot=(0, -0.7, 0)),
       box((0.08, 0.3, 0.06), (0.27, 0, 1.75), BONE, 0.01, rot=(0, 0.7, 0))]
for k in range(5):
    sk.append(box((0.06, 0.04, 0.3), (-0.12 + k * 0.06, -0.2, 1.12), BONE, 0.01))
for s in (-1, 1):
    sk += [box((0.08, 0.08, 0.5), (s * 0.13, 0, 0.25), BONE, 0.01), box((0.07, 0.07, 0.45), (s * 0.36, 0, 0.85), BONE, 0.01, rot=(0, s * 0.3, 0))]
sk += [box((0.06, 0.06, 0.7), (0.5, -0.1, 0.75), WOODD), box((0.3, 0.05, 0.25), (0.5, -0.1, 1.05), RUST, 0.01)]
keep(join(sk, "Skelettzwerg"))

# Items
keep(join([lump(0.2, (0, 0, 0.16), FELS, 1), box((0.14, 0.14, 0.2), (0.08, 0.05, 0.28), COPPER, 0.02, rot=(0.3, 0.2, 0.5)),
           box((0.12, 0.12, 0.16), (-0.1, -0.03, 0.24), COPPER, 0.02, rot=(-0.4, 0.3, 0.2))], "ItemKupfer"))
keep(join([lump(0.2, (0, 0, 0.16), FELSD, 1), box((0.16, 0.12, 0.14), (0.06, 0.04, 0.27), IRONR, 0.02, rot=(0.2, 0.3, 0.1)),
           box((0.1, 0.12, 0.12), (-0.1, -0.05, 0.24), IRON, 0.02)], "ItemEisen"))
keep(join([lump(0.2, (0, 0, 0.16), FELSD, 1), box((0.1, 0.24, 0.06), (0.02, 0, 0.3), GLUT, 0.01, rot=(0.2, 0.2, 0.6)),
           box((0.06, 0.2, 0.05), (-0.08, 0.04, 0.27), GLUT, 0.01, rot=(-0.3, 0.1, -0.4))], "ItemGlut"))
keep(join([cyl(0.08, 0.5, (0, 0, 0.25), KRIST, 6, r2=0.02), cyl(0.06, 0.35, (0.1, 0.03, 0.17), KRIST, 6, r2=0.02, rot=(0.3, 0.4, 0)),
           cyl(0.05, 0.3, (-0.09, 0.02, 0.15), KRIST, 6, r2=0.02, rot=(-0.3, -0.4, 0))], "ItemKristall"))
keep(join([lump(0.16, (0, 0, 0.14), AMBER, 1, (1, 0.8, 0.8)), ico(0.03, (0.02, -0.1, 0.15), BAT, 1)], "ItemBernstein"))
keep(join([cyl(0.18, 0.06, (0, 0, 0.2), GOLD, 10, rot=(math.pi / 2, 0, 0)), ico(0.06, (0, -0.04, 0.2), KRIST, 1), box((0.04, 0.02, 0.2), (0, 0, 0.38), GOLD),
           cyl(0.06, 0.02, (0, 0, 0.47), GOLD, 8, rot=(math.pi / 2, 0, 0))], "ItemRelikt"))
keep(join([cyl(0.32, 0.3, (0, 0, 0.15), mat("Helm", (0.95, 0.75, 0.15), 0.5, 0.4), 12, r2=0.28), ico(0.3, (0, 0, 0.28), MATS["Helm"], 2, (1, 1, 0.7)),
           cyl(0.1, 0.12, (0, -0.3, 0.35), LAMP, 10, rot=(math.pi / 2, 0, 0)), cyl(0.42, 0.05, (0, 0, 0.05), MATS["Helm"], 14)], "Grubenhelm"))

export(os.path.join(M, "minen.glb"))
for nm, f, cd in (("ItemKupfer", "item_kupfer", (1, -1.4, 0.9)), ("ItemEisen", "item_eisen", (1, -1.4, 0.9)), ("ItemGlut", "item_gluterz", (1, -1.4, 0.9)),
                  ("ItemKristall", "item_kristall", (1, -1.4, 0.7)), ("ItemBernstein", "item_bernstein", (1, -1.4, 0.9)), ("ItemRelikt", "item_relikt", (0.3, -1.6, 0.4)),
                  ("Mineneingang", "mine", (0.8, 1.8, 0.9)), ("Zwergenamboss", "zwerge", (1.2, -1.6, 1.0)), ("Grubenhelm", "helm", (0.8, -1.6, 0.9)),
                  ("Skelettzwerg", "skelettzwerg", (0.6, -1.6, 0.5))):
    render_icon(os.path.join(I, f + ".png"), [out[nm]], 128, cam_dir=cd)
print("OK")
