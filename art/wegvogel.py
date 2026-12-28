# Runde 210: der bunte Vogel, der den Weg zeigt (wegvogel.gd) -> models/wegvogel.glb. Blender: z oben, vorne +Y (Godot -Z).
# Farbe je Dreieck, Alpha 0 = leuchtet (Stoff: shaders/blickfang.gdshader). Er trägt eine kleine Laterne, so sieht man ihn auch nachts.
import os, sys, math, random
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
import bpy
from mathutils import Vector
from netz import Netz, raus

bpy.ops.wm.read_factory_settings(use_empty=True)
M = bpy.data.materials.new("WegVogel")
Y = Vector((0, 1, 0))
def lin(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def hell(c, f): return tuple(min(1.0, x * f) for x in c)
def glut(c): return (*c, 0.0)
ROT = lin('f2542d'); ORANGE = lin('ff9a2e'); GELB = lin('ffd34a'); TUERK = lin('1fb5ad'); BLAU = lin('2f6fd6'); LILA = lin('8a4fd0'); WEISS = lin('fff6e6'); DUNKEL = lin('241a26'); HOLZ = lin('6e4728')

random.seed(1)
n = Netz()
pf = [(-.22, .02, .03), (-.16, .01, .085), (-.05, 0, .13), (.07, 0, .135), (.16, .03, .1)]
n.loft([n.ring((0, y, z), r, 10, .3, Y) for y, z, r in pf], lambda p: GELB if p.z < -.04 and p.y > -.12 else hell(ROT, random.uniform(.92, 1.08)))
n.kugel((0, .21, .1), .115, 10, 5, lambda p: WEISS if p.y > .24 and p.z < .13 else hell(ROT, random.uniform(.98, 1.1)))
n.rohr([(0, .3, .085), (0, .37, .075), (0, .42, .04)], [.05, .035, .006], 6, lambda p: DUNKEL if p.y > .385 else ORANGE)
for sg in (-1, 1):
    n.kugel((sg * .07, .285, .135), .036, 8, 4, DUNKEL); n.klump((sg * .075, .318, .152), .012, glut((1, 1, 1)), 1, .02)
for i, c in enumerate((GELB, ORANGE, TUERK)):                     # Schopf
    n.blatt((0, .2 - i * .035, .19), (0, -.45 - i * .3, 1), .17 - i * .02, .05, c, .15, .6, 1)
for i, c in enumerate((LILA, BLAU, TUERK, BLAU, LILA)):          # Schwanz: fünf lange Federn
    x = (i - 2) * .3; v = Vector((x, -1, .05 + .05 * (i % 2))).normalized(); p = Vector(((i - 2) * .02, -.18, .02)); lang = .34 + .07 * (2 - abs(i - 2))
    n.blatt(p, v, lang, .075, c, .2, .25, 1)
for sg in (-1, 1): n.rohr([(sg * .035, -.02, -.11), (sg * .02, .0, -.2)], [.013, .011], 4, ORANGE)
n.rohr([(-.05, 0, -.2), (.05, 0, -.2)], [.012, .012], 4, HOLZ); n.rohr([(0, 0, -.2), (0, 0, -.25)], [.006, .006], 4, HOLZ)      # Laterne
n.rohr([(0, 0, -.24), (0, 0, -.27)], [.02, .055], 6, HOLZ, True, True); n.rohr([(0, 0, -.27), (0, 0, -.35)], [.042, .042], 6, glut(lin('ffc861'))); n.rohr([(0, 0, -.35), (0, 0, -.37)], [.055, .05], 6, HOLZ, True, True)
a = n.obj("Vogel", M)
n = Netz()                                                        # Flügel nach +X, Gelenk bei 0
for r, (lang, c, dz) in enumerate(((.46, LILA, 0), (.38, BLAU, .008), (.27, TUERK, .016), (.15, GELB, .024))):
    k = 6 - r
    for i in range(k):
        t = i / max(k - 1, 1); w = math.radians(12 - 62 * t)
        n.blatt((.02, .07 - .1 * t, dz), (math.cos(w), math.sin(w), .02), lang * (1 - .28 * t), .1, hell(c, 1.08 - .16 * (i % 2)), .12, .12, 1)
b = n.obj("Fluegel", M)
raus(os.path.join(D, "..", "models", "wegvogel.glb"), [a, b])
