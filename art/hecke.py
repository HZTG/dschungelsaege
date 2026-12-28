# Update 88 (Adrian: "Die Hecke muss schöner sein"): die Zonen-Grenze ist eine echte, dichte Dschungel-Hecke statt
# einer glatten gruenen Wand: knubbelige Laubballen in drei Toenen, Staemmchen unten, Dornenranken, Bluetenpunkte,
# hier und da ein alter Holzpfahl. 3 Varianten (Hecke0..2), je 6 m lang entlang X, Mitte bei x=0, Boden z=0.
# Blender: z oben.
import sys, os, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
lib_box = box
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models")
L1 = mat("Hecke", (0.2, 0.42, 0.14)); L2 = mat("HeckeHell", (0.32, 0.56, 0.2)); L3 = mat("HeckeDunkel", (0.12, 0.28, 0.1))
WDD = mat("WoodDark", (0.33, 0.2, 0.1)); WOOD = mat("Wood", (0.55, 0.35, 0.18))
RED = mat("Bluete", (0.9, 0.2, 0.15)); YEL = mat("BlueteGelb", (1.0, 0.82, 0.2)); DORN = mat("Dorn", (0.25, 0.2, 0.12))
LEN, H, T = 6.0, 5.2, 2.2

def variante(seed, name, weit=False):
    # weit (Runde 212, Handy): dieselben Klötze ohne abgeschrägte Kanten und Dornen. In Zone 1 bis 5 war die Hecke ein Viertel aller Dreiecke im Camp
    random.seed(seed)
    def box(g, wo, m, kante=0.0, rot=(0, 0, 0)):
        return lib_box(g, wo, m, 0.0 if weit else kante, rot=rot)
    o = []
    # Staemmchen und Wurzeln
    for i in range(7):
        x = -LEN / 2 + 0.4 + i * (LEN - 0.8) / 6 + random.uniform(-0.2, 0.2)
        o.append(box((0.22, 0.22, 1.3), (x, random.uniform(-0.3, 0.3), 0.6), WDD, 0.03, rot=(random.uniform(-0.2, 0.2), random.uniform(-0.2, 0.2), 0)))
    # Laubballen: unten breit, oben knubbelig
    for i in range(46):
        z = random.uniform(0.9, H - 0.6)
        w = 1.7 - 0.5 * (z / H)
        s = random.uniform(0.9, 1.6)
        m = random.choice([L1, L1, L2, L3]) if z > 1.5 else random.choice([L1, L3, L3])
        o.append(box((s, w * random.uniform(0.8, 1.05), s * random.uniform(0.7, 1.0)),
                     (random.uniform(-LEN / 2 + 0.4, LEN / 2 - 0.4), random.uniform(-0.15, 0.15), z), m, 0.12,
                     rot=(random.uniform(-0.3, 0.3), random.uniform(-0.3, 0.3), random.uniform(-0.6, 0.6))))
    for i in range(9):  # Kuppen oben
        o.append(box((random.uniform(0.8, 1.3), 1.1, 0.8), (-LEN / 2 + 0.5 + i * 0.63, random.uniform(-0.2, 0.2), H - 0.2 + random.uniform(-0.25, 0.3)),
                     random.choice([L2, L1]), 0.15, rot=(0, 0, random.uniform(-0.7, 0.7))))
    # Blueten an beiden Seiten
    for i in range(14):
        sy = random.choice([-1, 1])
        o.append(box((0.16, 0.08, 0.16), (random.uniform(-LEN / 2, LEN / 2), sy * random.uniform(0.95, 1.05), random.uniform(1.2, H - 0.5)),
                     random.choice([RED, YEL]), 0.02, rot=(0, 0, 0.785)))
    # Dornenranke als Zickzack
    for sy in (-1, 1):
        x = -LEN / 2
        z = random.uniform(1.0, 2.0)
        while x < LEN / 2:
            dz = random.uniform(-0.4, 0.4)
            o.append(box((0.7, 0.06, 0.06), (x + 0.35, sy * 1.02, z + dz / 2), DORN, rot=(0, -dz, 0)))
            o.append(box((0.04, 0.12, 0.04), (x + 0.35, sy * 1.08, z + dz / 2), DORN))
            x += 0.6
            z = min(H - 0.8, max(0.8, z + dz))
    if seed % 3 == 1:  # alter Grenzpfahl
        o.append(box((0.28, 0.28, 3.2), (LEN / 4, -1.05, 1.5), WOOD, 0.03, rot=(0.06, 0, 0)))
        o.append(prism([(0, 0), (0.14, 0.3), (-0.14, 0.3)], 0.28, loc=(LEN / 4, -1.05, 3.1), m=WOOD, plane='XZ'))
    if weit:
        o = [x for x in o if x.data.materials[0] != DORN or bpy.data.objects.remove(x)]
    return join(o, name)

alle = [variante(k * 7 + 1, "Hecke%d" % k) for k in range(3)]
export(os.path.join(M, "hecke.glb"), alle)
export(os.path.join(M, "hecke_weit.glb"), [variante(k * 7 + 1, "HeckeWeit%d" % k, True) for k in range(3)])
print("ok")
