# Werkzeuge pro Stufe + Waffen. Griffpunkt = Ursprung, Stiel entlang +Z, Schneide/Schiene nach +Y.
import sys, os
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

objs["Tool2"] = join(chainsaw(ORANGE, BLACK, STEEL, CHAIN, 0.75, []), "Tool2")
objs["Tool3"] = join(chainsaw(RED, YEL, STEEL, CHAIN, 0.9, [
    cyl(0.035, 0.18, (0.13, -0.12, 0.28), STEEL, 8, rot=(0.7, 0, 0)),          # Auspuffrohre
    cyl(0.035, 0.18, (-0.13, -0.12, 0.28), STEEL, 8, rot=(0.7, 0, 0)),
    box((0.232, 0.3, 0.035), (0, 0.0, 0.08), YEL)]), "Tool3")                     # Rennstreifen
objs["Tool4"] = join(chainsaw(WHITE, CYAN, WHITE, CYAN, 0.95, [
    box((0.232, 0.06, 0.2), (0, 0.1, 0.15), CYAN), box((0.232, 0.06, 0.2), (0, -0.1, 0.15), CYAN)]), "Tool4")
q = chainsaw(PURP, GOLD, BLACK, MAG, 1.05, [])
for i, y in enumerate((0.45, 0.75, 1.05)):                                       # schwebende Ringe
    r = cyl(0.13, 0.025, (0, y, 0.15), GOLD, 12, rot=(math.pi / 2, 0, 0))
    q.append(r)
q.append(ico(0.07, (0, -0.05, 0.42), MAG, 1))
objs["Tool5"] = join(q, "Tool5")

# Steinschleuder: Astgabel + Gummiband + Lederschlaufe
s = [box((0.05, 0.05, 0.24), (0, 0, 0.08), WOOD, 0.012),
     box((0.04, 0.04, 0.2), (-0.06, 0, 0.28), WOOD, 0.01, rot=(0, -0.45, 0)),
     box((0.04, 0.04, 0.2), (0.06, 0, 0.28), WOOD, 0.01, rot=(0, 0.45, 0)),
     box((0.06, 0.06, 0.08), (0, 0, 0.0), LEATHER, 0.01),
     box((0.012, 0.16, 0.012), (-0.1, -0.08, 0.37), RUBBER), box((0.012, 0.16, 0.012), (0.1, -0.08, 0.37), RUBBER),
     box((0.22, 0.02, 0.04), (0, -0.16, 0.37), LEATHER, 0.005)]
objs["Schleuder"] = join(s, "Schleuder")
# Speer: langer Schaft, Steinspitze, Federn
s = [cyl(0.025, 1.6, (0, 0, 0.3), WOOD, 6),
     prism([(-0.04, 1.1), (0.04, 1.1), (0.0, 1.38)], 0.04, m=STONE, sharp={2}, plane='XZ'),
     box((0.06, 0.06, 0.08), (0, 0, 1.08), LEATHER, 0.01),
     box((0.07, 0.07, 0.1), (0, 0, 0.0), LEATHER, 0.01)]
for k in range(3):
    f = box((0.08, 0.01, 0.12), (0, 0, -0.42), FEATHER, rot=(0, 0, k * math.pi / 3))
    s.append(f)
objs["Speer"] = join(s, "Speer")

# Weitere Saegen-Stufen
EL = mat("ElectricBlue", (0.3, 0.6, 1.0), emit=(0.3, 0.6, 1.0)); GREEN = mat("PlasmaGreen", (0.4, 1.0, 0.3), emit=(0.4, 1.0, 0.3))
STAR = mat("StarWhite", (1.0, 0.95, 0.7), emit=(1.0, 0.9, 0.5)); NIGHT = mat("NightBlue", (0.1, 0.12, 0.3), 0.4, 0.4)
UR = mat("UrViolet", (0.6, 0.2, 1.0), emit=(0.6, 0.2, 1.0)); BONE = mat("Bone", (0.92, 0.88, 0.78))
objs["Tool6"] = join(chainsaw(mat("DarkGreen", (0.15, 0.3, 0.15)), GREEN, BLACK, GREEN, 1.05, [
    cyl(0.07, 0.3, (0, -0.1, 0.5), GREEN, 8), cyl(0.1, 0.05, (0, -0.1, 0.66), STEEL, 8)]), "Tool6")       # Plasma-Saege
objs["Tool7"] = join(chainsaw(mat("Storm", (0.25, 0.27, 0.35)), YEL, STEEL, EL, 1.1, [
    prism([(-0.05, 0.45), (0.06, 0.45), (-0.02, 0.6), (0.08, 0.6), (-0.06, 0.85), (0.0, 0.66), (-0.08, 0.66)], 0.05, (0, -0.05, 0), YEL, plane='XZ')]), "Tool7")  # Donner-Saege
st = chainsaw(NIGHT, STAR, NIGHT, STAR, 1.15, [])
for k in range(5):
    st.append(ico(0.045, (0.13 if k % 2 else -0.13, -0.15 + k * 0.08, 0.12 + (k % 3) * 0.06), STAR, 0))
objs["Tool8"] = join(st, "Tool8")                                                                       # Sternen-Saege
ur = [box((0.07, 0.07, 0.5), (0, 0, 0.1), BONE, 0.015), box((0.3, 0.12, 0.08), (0, 0, 0.38), GOLD, 0.02),
      prism([(-0.09, 0.42), (0.09, 0.42), (0.11, 1.0), (0.0, 1.45), (-0.11, 1.0)], 0.06, m=UR, sharp={3}, plane='YZ'),
      ico(0.06, (0, 0, -0.18), UR, 1)]
objs["Tool9"] = join(ur, "Tool9")                                                                       # Ur-Klinge

# Weitere Waffen
objs["Bumerang"] = join([prism([(-0.02, 0.0), (0.06, 0.0), (0.42, 0.28), (0.36, 0.34), (0.02, 0.1), (-0.32, 0.36), (-0.4, 0.3)], 0.05, m=WOOD, plane='YZ'),
                         box((0.06, 0.08, 0.06), (0, 0.02, 0.04), RED)], "Bumerang")
objs["Blasrohr"] = join([cyl(0.035, 1.1, (0, 0, 0.35), mat("Bamboo", (0.62, 0.78, 0.35)), 8),
                         cyl(0.045, 0.04, (0, 0, 0.1), WOOD2, 8), cyl(0.045, 0.04, (0, 0, 0.6), WOOD2, 8), cyl(0.045, 0.04, (0, 0, 0.88), WOOD2, 8)], "Blasrohr")
objs["KokosKanone"] = join([cyl(0.13, 0.7, (0, 0, 0.35), mat("Bronze", (0.75, 0.5, 0.25), 0.8, 0.35), 10),
                            cyl(0.16, 0.08, (0, 0, 0.7), GOLD, 10), box((0.08, 0.2, 0.25), (0, -0.12, 0.05), WOOD2, 0.02),
                            ico(0.11, (0, 0, 0.74), mat("Coconut", (0.45, 0.3, 0.18)), 1)], "KokosKanone")
objs["BananenBlaster"] = join([box((0.14, 0.18, 0.5), (0, 0, 0.3), YEL, 0.04), cyl(0.07, 0.3, (0, 0, 0.65), STEEL, 8),
                               box((0.08, 0.16, 0.2), (0, -0.12, 0.0), BLACK, 0.02), ico(0.06, (0, 0.1, 0.45), mat("GreenGlow", (0.5, 1, 0.3), emit=(0.5, 1, 0.3)), 0)], "BananenBlaster")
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
