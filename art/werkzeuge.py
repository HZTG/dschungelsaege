# Werkzeuge pro Stufe + Waffen. Griffpunkt = Ursprung, Stiel entlang +Z, Schneide/Schiene nach +Y.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
WOOD = mat("Wood", (0.62, 0.4, 0.22)); WOOD2 = mat("WoodDark", (0.4, 0.24, 0.12))
IRON = mat("Iron", (0.45, 0.46, 0.5), 0.7, 0.45); STEEL = mat("Steel", (0.82, 0.84, 0.9), 0.9, 0.25)
EDGE = mat("Edge", (0.97, 0.97, 1.0), 1.0, 0.15); LEATHER = mat("Leather", (0.38, 0.2, 0.08))
RED = mat("RedPaint", (0.75, 0.1, 0.08)); ORANGE = mat("Orange", (1.0, 0.45, 0.05))
BLACK = mat("BlackPlastic", (0.08, 0.08, 0.09), 0, 0.5); CHAIN = mat("Chain", (0.3, 0.3, 0.33), 0.9, 0.4)
YEL = mat("Yellow", (1.0, 0.8, 0.1)); WHITE = mat("WhitePlastic", (0.92, 0.93, 0.95), 0, 0.35)
CYAN = mat("LaserCyan", (0.2, 0.9, 1.0), emit=(0.2, 0.9, 1.0)); PURP = mat("Purple", (0.35, 0.12, 0.55), 0.3, 0.4)
MAG = mat("QuantMagenta", (1.0, 0.25, 0.9), emit=(1.0, 0.25, 0.9)); GOLD = mat("Gold", (1.0, 0.75, 0.2), 0.9, 0.3)
STONE = mat("Stone", (0.5, 0.5, 0.48)); FEATHER = mat("Feather", (0.9, 0.2, 0.15)); RUBBER = mat("Rubber", (0.55, 0.2, 0.12))

objs = {}

def axe_head(z, big, steelm, edgem):
    s = 1.35 if big else 1.0
    pts = [(-0.05, z + 0.07 * s), (0.08 * s, z + 0.06 * s), (0.25 * s, z + 0.15 * s), (0.27 * s, z - 0.15 * s), (0.08 * s, z - 0.06 * s), (-0.05, z - 0.07 * s)]
    head = prism(pts, 0.09, m=steelm, sharp={2, 3})
    edge = prism([(0.22 * s, z + 0.14 * s), (0.255 * s, z + 0.155 * s), (0.275 * s, z - 0.155 * s), (0.24 * s, z - 0.14 * s)], 0.05, m=edgem, sharp={1, 2})
    return [head, edge]

# Stufe 0: Holzaxt (einfach, Eisenkopf, Lederwicklung)
a = [box((0.055, 0.06, 0.82), (0, 0, 0.3), WOOD, 0.015, taper=(0.9, 0.9)),
     box((0.07, 0.075, 0.16), (0, 0, -0.02), LEATHER, 0.01)]
a += axe_head(0.64, False, IRON, STEEL)
a.append(box((0.1, 0.12, 0.1), (0, -0.04, 0.64), IRON, 0.01))
objs["Tool0"] = join(a, "Tool0")
# Stufe 1: Stahlaxt (gross, rot lackierter Stiel, Doppelklinge)
a = [box((0.06, 0.065, 0.9), (0, 0, 0.33), RED, 0.015, taper=(0.85, 0.85)),
     box((0.075, 0.08, 0.2), (0, 0, -0.03), BLACK, 0.012),
     box((0.07, 0.07, 0.04), (0, 0, 0.12), GOLD, 0.005)]
a += axe_head(0.68, True, STEEL, EDGE)
back = axe_head(0.68, False, STEEL, EDGE)
for o in back:
    o.rotation_euler = (0, 0, math.pi); bpy.context.view_layer.objects.active = o
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.object.transform_apply(rotation=True)
a += back
a.append(box((0.11, 0.14, 0.14), (0, 0, 0.68), IRON, 0.015))
objs["Tool1"] = join(a, "Tool1")

def chainsaw(body, accent, bar_m, chain_m, length, extra):
    s = [box((0.22, 0.42, 0.26), (0, 0, 0.15), body, 0.04, 2),
         box((0.24, 0.2, 0.12), (0, -0.05, 0.32), accent, 0.03),                 # Motorhaube
         box((0.05, 0.3, 0.05), (0, -0.02, 0.38), BLACK, 0.015),                 # oberer Griff
         box((0.05, 0.05, 0.1), (0, -0.16, 0.34), BLACK), box((0.05, 0.05, 0.1), (0, 0.12, 0.34), BLACK),
         box((0.06, 0.14, 0.05), (0, -0.25, 0.1), BLACK, 0.015),                 # hinterer Griff
         box((0.04, length, 0.1), (0, 0.2 + length / 2, 0.15), bar_m, 0.02),     # Schwert
         cyl(0.05, 0.04, (0, 0.2 + length, 0.15), bar_m, 10, rot=(0, math.pi / 2, 0)),
         box((0.025, length + 0.04, 0.13), (0, 0.2 + length / 2, 0.15), chain_m)]
    for i in range(int(length / 0.07)):                                          # Zaehne
        y = 0.24 + i * 0.07
        s.append(box((0.03, 0.03, 0.03), (0, y, 0.225), chain_m))
        s.append(box((0.03, 0.03, 0.03), (0, y, 0.075), chain_m))
    s += [box((0.23, 0.08, 0.08), (0, 0.22, 0.32), BLACK, 0.01)]                 # Handschutz
    return s + extra

# Update 39 (Adrian: "geile Waffenmodelle und mehr Aexte"): 15 Werkzeug-Stufen, 5 neue Aexte, alle Waffen neu.
EL = mat("ElectricBlue", (0.3, 0.6, 1.0), emit=(0.3, 0.6, 1.0)); GREEN = mat("PlasmaGreen", (0.4, 1.0, 0.3), emit=(0.4, 1.0, 0.3))
STAR = mat("StarWhite", (1.0, 0.95, 0.7), emit=(1.0, 0.9, 0.5)); NIGHT = mat("NightBlue", (0.1, 0.12, 0.3), 0.4, 0.4)
UR = mat("UrViolet", (0.6, 0.2, 1.0), emit=(0.6, 0.2, 1.0)); BONE = mat("Bone", (0.92, 0.88, 0.78))
CRYS = mat("Crystal", (0.55, 0.9, 1.0), 0.1, 0.05, emit=(0.15, 0.4, 0.5)); SILVER = mat("Silver", (0.85, 0.87, 0.92), 1.0, 0.2)
OBS = mat("Obsidian", (0.1, 0.08, 0.12), 0.3, 0.15); LAVA = mat("LavaGlow", (1.0, 0.45, 0.1), emit=(1.0, 0.4, 0.05))
FUR = mat("FurWrap", (0.5, 0.38, 0.26)); RUNE = mat("RuneBlue", (0.3, 0.75, 1.0), emit=(0.3, 0.7, 1.0)); MOON = mat("MoonStone", (0.85, 0.9, 1.0), emit=(0.5, 0.6, 0.9))
COPPER = mat("Copper", (0.85, 0.45, 0.25), 0.9, 0.3); BAMBOO = mat("Bamboo", (0.62, 0.78, 0.35)); BAMBOOD = mat("BambooDark", (0.42, 0.55, 0.2))
BRONZE = mat("Bronze", (0.75, 0.5, 0.25), 0.8, 0.35); COCO = mat("Coconut", (0.45, 0.3, 0.18)); TEAL = mat("Teal", (0.15, 0.6, 0.6))
PAINT = mat("PaintWhite", (0.95, 0.92, 0.85)); BEAD = mat("Bead", (0.2, 0.55, 0.9)); GLOWG = mat("GreenGlow", (0.5, 1, 0.3), emit=(0.5, 1, 0.3))

def handle(length, m, wraps, wm, rings=None, rm=None):
    h = [box((0.055, 0.06, length), (0, 0, length / 2 - 0.12), m, 0.015, taper=(0.9, 0.9))]
    for z in wraps:
        h.append(box((0.07, 0.075, 0.05), (0, 0, z), wm, 0.01))
    for z in (rings or []):
        h.append(box((0.068, 0.072, 0.018), (0, 0, z), rm, 0.004))
    return h

def blade(pts, edge, z, m, em, thick=0.09):
    pts = [(a, b + z) for a, b in pts]; edge = [(a, b + z) for a, b in edge]
    n = len(edge)
    return [prism(pts, thick, m=m), prism(edge, thick * 0.55, m=em, sharp=set(range(1, n - 1)) if n > 2 else None)]

def mirror(objs):
    out = []
    for o in objs:
        c = o.copy(); c.data = o.data.copy(); bpy.context.scene.collection.objects.link(c)
        c.scale = (1, -1, 1); bpy.ops.object.select_all(action='DESELECT'); c.select_set(True)
        bpy.context.view_layer.objects.active = c; bpy.ops.object.transform_apply(scale=True)
        c.data.flip_normals(); out.append(c)
    return out

# Stufe 2: Bartaxt (Wikinger-Bart haengt nach unten, geschnitzter Stiel mit Ringen)
a = handle(0.95, WOOD2, [0.0, 0.05], LEATHER, [0.2, 0.4, 0.55], IRON)
a += blade([(-0.05, 0.07), (0.1, 0.06), (0.2, 0.1), (0.3, 0.12), (0.3, -0.12), (0.24, -0.26), (0.16, -0.28), (0.12, -0.12), (0.06, -0.06), (-0.05, -0.07)],
           [(0.27, 0.12), (0.31, 0.13), (0.31, -0.13), (0.25, -0.28), (0.22, -0.26), (0.27, -0.12)], 0.7, IRON, STEEL)
a += [box((0.11, 0.13, 0.15), (0, -0.02, 0.7), IRON, 0.015), ico(0.025, (0.06, 0.06, 0.74), BRONZE, 0), ico(0.025, (-0.06, 0.06, 0.74), BRONZE, 0)]
objs["Tool2"] = join(a, "Tool2")
objs["Tool3"] = join(chainsaw(ORANGE, BLACK, STEEL, CHAIN, 0.75, []), "Tool3")                       # Kettensaege
objs["Tool4"] = join(chainsaw(RED, YEL, STEEL, CHAIN, 0.9, [                                           # Turbo-Saege
    cyl(0.035, 0.18, (0.13, -0.12, 0.28), STEEL, 8, rot=(0.7, 0, 0)), cyl(0.035, 0.18, (-0.13, -0.12, 0.28), STEEL, 8, rot=(0.7, 0, 0)),
    box((0.232, 0.3, 0.035), (0, 0.0, 0.08), YEL)]), "Tool4")
# Stufe 5: Kristallaxt (Kristallklinge, Silberstiel, Kristallsplitter am Knauf)
a = handle(0.9, SILVER, [0.0], TEAL, [0.25, 0.45], CRYS)
a += blade([(-0.04, 0.06), (0.12, 0.12), (0.24, 0.22), (0.34, 0.05), (0.32, -0.16), (0.2, -0.2), (0.1, -0.06), (-0.04, -0.06)],
           [(0.3, 0.13), (0.355, 0.05), (0.335, -0.17), (0.29, -0.12)], 0.66, CRYS, CRYS)
a += [cyl(0.05, 0.12, (0, 0, -0.2), CRYS, 5, r2=0.0, rot=(math.pi, 0, 0)), box((0.1, 0.12, 0.12), (0, -0.02, 0.66), SILVER, 0.015),
      cyl(0.03, 0.14, (0, -0.1, 0.82), CRYS, 5, r2=0.0, rot=(0.4, 0, 0))]
objs["Tool5"] = join(a, "Tool5")
objs["Tool6"] = join(chainsaw(WHITE, CYAN, WHITE, CYAN, 0.95, [                                        # Laser-Saege
    box((0.232, 0.06, 0.2), (0, 0.1, 0.15), CYAN), box((0.232, 0.06, 0.2), (0, -0.1, 0.15), CYAN)]), "Tool6")
# Stufe 7: Lava-Axt (Obsidian mit gluehenden Rissen, schwarzer Stiel, Glut-Knauf)
a = handle(0.95, OBS, [0.0, 0.06], LEATHER, [0.3], LAVA)
a += blade([(-0.05, 0.08), (0.14, 0.1), (0.3, 0.2), (0.36, 0.0), (0.3, -0.2), (0.14, -0.1), (-0.05, -0.08)],
           [(0.33, 0.18), (0.38, 0.0), (0.33, -0.18), (0.31, 0.0)], 0.7, OBS, LAVA, 0.1)
for (y, z, r) in ((0.14, 0.72, 0.3), (0.22, 0.66, -0.4), (0.24, 0.78, 0.9)):
    a.append(box((0.105, 0.1, 0.018), (0, y, z), LAVA, rot=(r, 0, 0)))
a += [box((0.12, 0.14, 0.16), (0, -0.03, 0.7), OBS, 0.02), ico(0.05, (0, 0, -0.15), LAVA, 1)]
objs["Tool7"] = join(a, "Tool7")
q = chainsaw(PURP, GOLD, BLACK, MAG, 1.05, [])                                                         # Quanten-Saege
for y in (0.45, 0.75, 1.05):
    q.append(cyl(0.13, 0.025, (0, y, 0.15), GOLD, 12, rot=(math.pi / 2, 0, 0)))
q.append(ico(0.07, (0, -0.05, 0.42), MAG, 1))
objs["Tool8"] = join(q, "Tool8")
# Stufe 9: Wikinger-Donneraxt (Doppelklinge, leuchtende Runen, Fellwicklung)
a = handle(1.0, WOOD2, [0.0, 0.07], FUR, [0.25, 0.5], SILVER)
half = blade([(-0.05, 0.07), (0.12, 0.08), (0.3, 0.24), (0.33, 0.0), (0.3, -0.24), (0.12, -0.08), (-0.05, -0.07)],
             [(0.29, 0.24), (0.34, 0.25), (0.37, 0.0), (0.34, -0.25), (0.29, -0.24), (0.32, 0.0)], 0.72, STEEL, EDGE)
half += [box((0.1, 0.03, 0.03), (0, 0.18, 0.76), RUNE), box((0.1, 0.03, 0.03), (0, 0.2, 0.68), RUNE, rot=(0.6, 0, 0))]
a += half + mirror(half)
a += [box((0.13, 0.15, 0.2), (0, 0, 0.72), IRON, 0.02), cyl(0.04, 0.12, (0, 0, 0.88), SILVER, 6, r2=0.0)]
objs["Tool9"] = join(a, "Tool9")
objs["Tool10"] = join(chainsaw(mat("DarkGreen", (0.15, 0.3, 0.15)), GREEN, BLACK, GREEN, 1.05, [          # Plasma-Saege
    cyl(0.07, 0.3, (0, -0.1, 0.5), GREEN, 8), cyl(0.1, 0.05, (0, -0.1, 0.66), STEEL, 8)]), "Tool10")
objs["Tool11"] = join(chainsaw(mat("Storm", (0.25, 0.27, 0.35)), YEL, STEEL, EL, 1.1, [                   # Donner-Saege
    prism([(-0.05, 0.45), (0.06, 0.45), (-0.02, 0.6), (0.08, 0.6), (-0.06, 0.85), (0.0, 0.66), (-0.08, 0.66)], 0.05, (0, -0.05, 0), YEL, plane='XZ')]), "Tool11")
# Stufe 12: Mond-Sichelaxt (Sichel-Klinge aus Silber, Mondstein, Sternen-Stiel)
a = handle(1.0, NIGHT, [0.0], SILVER, [0.2, 0.35, 0.5], STAR)
arc = [(0.06 + 0.3 * math.sin(t), 0.33 * math.cos(t)) for t in [i * math.pi / 8 for i in range(0, 9)]]
inner = [(0.06 + 0.2 * math.sin(t) + 0.04, 0.22 * math.cos(t)) for t in [i * math.pi / 8 for i in range(8, -1, -1)]]
a += [prism([(x, z + 0.74) for x, z in arc + inner], 0.06, m=SILVER, sharp=set(range(2, 7))),
      box((0.12, 0.14, 0.14), (0, 0.0, 0.74), SILVER, 0.02), ico(0.06, (0, 0.1, 0.74), MOON, 1), ico(0.04, (0, 0, -0.16), MOON, 1)]
objs["Tool12"] = join(a, "Tool12")
st = chainsaw(NIGHT, STAR, NIGHT, STAR, 1.15, [])                                                      # Sternen-Saege
for k in range(5):
    st.append(ico(0.045, (0.13 if k % 2 else -0.13, -0.15 + k * 0.08, 0.12 + (k % 3) * 0.06), STAR, 0))
objs["Tool13"] = join(st, "Tool13")
ur = [box((0.07, 0.07, 0.5), (0, 0, 0.1), BONE, 0.015), box((0.3, 0.12, 0.08), (0, 0, 0.38), GOLD, 0.02),
      prism([(-0.09, 0.42), (0.09, 0.42), (0.11, 1.0), (0.0, 1.45), (-0.11, 1.0)], 0.06, m=UR, sharp={3}, plane='YZ'),
      ico(0.06, (0, 0, -0.18), UR, 1)]
objs["Tool14"] = join(ur, "Tool14")                                                                    # Ur-Klinge

# Steinschleuder: geschnitzte Astgabel, Lederwicklung, Gummiband mit Lederschlaufe und Stein, Perlen
s = [box((0.055, 0.055, 0.26), (0, 0, 0.08), WOOD, 0.014), box((0.065, 0.065, 0.14), (0, 0, 0.02), LEATHER, 0.01)]
for sd in (-1, 1):
    s += [box((0.045, 0.045, 0.22), (0.065 * sd, 0, 0.29), WOOD, 0.012, rot=(0, 0.42 * sd, 0)),
          box((0.05, 0.05, 0.05), (0.11 * sd, 0, 0.39), WOOD2, 0.01),
          box((0.014, 0.17, 0.014), (0.11 * sd, -0.09, 0.39), RUBBER),
          ico(0.018, (0.03 * sd, 0.035, 0.0), BEAD, 0)]
s += [box((0.12, 0.03, 0.05), (0, -0.18, 0.39), LEATHER, 0.008), ico(0.035, (0, -0.19, 0.39), STONE, 0),
      cyl(0.006, 0.12, (0, 0.03, -0.08), LEATHER, 4), box((0.03, 0.01, 0.06), (0, 0.03, -0.15), FEATHER)]
objs["Schleuder"] = join(s, "Schleuder")
# Bumerang: gebogen, bemalt mit Streifen und Punkten
bm = [prism([(-0.02, 0.0), (0.06, 0.0), (0.42, 0.28), (0.36, 0.34), (0.02, 0.1), (-0.32, 0.36), (-0.4, 0.3)], 0.05, m=WOOD, plane='YZ')]
for (y, z) in ((0.2, 0.15), (0.3, 0.22), (-0.2, 0.2), (-0.3, 0.28)):
    bm.append(box((0.055, 0.03, 0.06), (0, y, z), PAINT, rot=(0.6 if y > 0 else -0.6, 0, 0)))
for (y, z) in ((0.12, 0.1), (-0.12, 0.14), (0.38, 0.3), (-0.36, 0.33)):
    bm.append(ico(0.018, (0.03, y, z), RED, 0))
objs["Bumerang"] = join(bm, "Bumerang")
# Speer: Schaft mit Wicklungen, Knochen-Spitze mit Widerhaken, Perlen und Federn
s = [cyl(0.025, 1.6, (0, 0, 0.3), WOOD, 6),
     prism([(-0.05, 1.08), (0.05, 1.08), (0.065, 1.2), (0.0, 1.45), (-0.065, 1.2)], 0.045, m=BONE, sharp={3}, plane='XZ'),
     prism([(0.03, 1.12), (0.09, 1.08), (0.05, 1.16)], 0.03, m=BONE, plane='XZ'), prism([(-0.03, 1.12), (-0.09, 1.08), (-0.05, 1.16)], 0.03, m=BONE, plane='XZ'),
     box((0.06, 0.06, 0.1), (0, 0, 1.05), LEATHER, 0.01), box((0.07, 0.07, 0.14), (0, 0, 0.0), LEATHER, 0.01)]
for z in (0.98, 0.94, 0.9):
    s.append(ico(0.022, (0.035, 0, z), BEAD if z != 0.94 else RED, 0))
for k in range(3):
    s.append(box((0.08, 0.01, 0.14), (0, 0, -0.42), FEATHER, rot=(0, 0, k * math.pi / 3)))
objs["Speer"] = join(s, "Speer")
# Blasrohr: Bambus mit Knoten, geschnitztes Mundstueck, Pfeil-Koecher
s = [cyl(0.035, 1.1, (0, 0, 0.35), BAMBOO, 8), cyl(0.05, 0.08, (0, 0, -0.2), WOOD2, 8, r2=0.035)]
for z in (0.05, 0.4, 0.75):
    s.append(cyl(0.043, 0.03, (0, 0, z), BAMBOOD, 8))
s += [cyl(0.04, 0.03, (0, 0, 0.9), GOLD, 8), box((0.05, 0.08, 0.22), (0, -0.07, 0.25), LEATHER, 0.01)]
for k in range(3):
    s += [cyl(0.006, 0.1, (0.012 * (k - 1), -0.07, 0.4), WOOD, 4), box((0.02, 0.005, 0.03), (0.012 * (k - 1), -0.07, 0.45), FEATHER)]
objs["Blasrohr"] = join(s, "Blasrohr")
# Kokos-Kanone: Bronzerohr mit Baendern, Holzschaft, Lunte, Kokosnuss im Lauf
s = [cyl(0.13, 0.7, (0, 0, 0.35), BRONZE, 10), cyl(0.16, 0.08, (0, 0, 0.7), GOLD, 10), cyl(0.15, 0.05, (0, 0, 0.12), GOLD, 10),
     cyl(0.145, 0.04, (0, 0, 0.42), COPPER, 10), box((0.09, 0.22, 0.3), (0, -0.13, 0.05), WOOD2, 0.02),
     box((0.06, 0.1, 0.12), (0, -0.12, -0.15), LEATHER, 0.01), ico(0.11, (0, 0, 0.74), COCO, 1),
     cyl(0.012, 0.12, (0.08, -0.1, 0.2), ROPE if "ROPE" in globals() else LEATHER, 4, rot=(0.6, 0, 0)), ico(0.02, (0.09, -0.15, 0.25), LAVA, 0)]
objs["KokosKanone"] = join(s, "KokosKanone")
# Bananen-Blaster: Science-Fiction-Gehaeuse, Bananen-Magazin, drei Laeufe, Leucht-Anzeige
s = [box((0.14, 0.2, 0.5), (0, 0, 0.3), YEL, 0.04), box((0.15, 0.1, 0.35), (0, 0.06, 0.32), BLACK, 0.02),
     box((0.08, 0.16, 0.2), (0, -0.12, 0.0), BLACK, 0.02), ico(0.06, (0, 0.1, 0.45), GLOWG, 0),
     box((0.04, 0.12, 0.3), (0.09, 0.02, 0.3), GLOWG)]
for (x, y) in ((0.03, 0.0), (-0.03, 0.0), (0.0, 0.05)):
    s.append(cyl(0.028, 0.3, (x, y, 0.68), STEEL, 8))
for k in range(3):  # Bananen-Magazin
    s.append(box((0.05, 0.05, 0.2), (0.0, 0.14 + k * 0.03, 0.16 + k * 0.02), YEL, 0.02, rot=(0.4 + k * 0.1, 0, 0)))
objs["BananenBlaster"] = join(s, "BananenBlaster")
# Schmiede-Hammer fuer die Ego-Hand-Animation (craft3d.gd): Griff am Ursprung, Kopf oben quer
objs["Hammer"] = join([box((0.05, 0.05, 0.5), (0, 0, 0.17), WOOD, 0.012, taper=(0.85, 0.85)), box((0.065, 0.065, 0.12), (0, 0, -0.03), LEATHER, 0.01),
                       box((0.11, 0.24, 0.11), (0, 0.02, 0.44), IRON, 0.015), box((0.12, 0.05, 0.12), (0, 0.15, 0.44), STEEL, 0.01),
                       box((0.09, 0.06, 0.09), (0, -0.12, 0.44), IRON, 0.01, taper=(0.6, 0.6))], "Hammer")
# Geschosse (fliegen im Spiel nach vorne = +Y)
objs["ProjStein"] = join([ico(0.12, (0, 0, 0), STONE, 0)], "ProjStein")
objs["ProjPfeil"] = join([cyl(0.015, 0.4, (0, 0, 0), WOOD, 4, rot=(math.pi / 2, 0, 0)), cyl(0.03, 0.08, (0, 0.22, 0), STEEL, 4, r2=0.0, rot=(-math.pi / 2, 0, 0)),
                          box((0.06, 0.08, 0.01), (0, -0.18, 0), FEATHER)], "ProjPfeil")
objs["ProjKokos"] = join([ico(0.22, (0, 0, 0), mat("Coconut", (0.45, 0.3, 0.18)), 1)], "ProjKokos")
objs["ProjBanane"] = join([box((0.08, 0.3, 0.08), (0, 0, 0), YEL, 0.02, rot=(0, 0, 0)), box((0.05, 0.06, 0.05), (0, 0.17, 0.03), WOOD2)], "ProjBanane")

export(os.path.join(D, "..", "models", "werkzeug.glb"))
os.makedirs(os.path.join(D, "..", "icons"), exist_ok=True)
for k, o in objs.items():
    render_icon(os.path.join(D, "..", "icons", k.lower() + ".png"), [o], 128, cam_dir=(1.6, 0.4, 0.5), lens=60)
print("OK")
