# Update 198: jedes Kapitel hat sein eigenes Konzert (konzertschau.gd). Schmuck für die Säulen vom Bogen (SchmuckK, Ursprung hinten in der Mitte)
# und was die Leute in der Hand halten (HandK, Ursprung am Griff unten). Blender: z oben, Vorderseite +Y (= Godot -Z).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
from figur_kit import glied, kugel
M = os.path.join(os.path.dirname(__file__), "..", "models")
VOR = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ""
pi = math.pi
def m(n, c, *a, **k): return mat(n, c, *a, **k)
WL = m("WoodLight", (0.8, 0.58, 0.35)); WD = m("WoodDark", (0.42, 0.27, 0.15)); GOLD = m("Gold", (0.95, 0.74, 0.25), 0.4, 0.4); GR = m("Laub", (0.36, 0.62, 0.26)); GD = m("LaubDunkel", (0.22, 0.46, 0.24)); ROT = m("LackRot", (0.86, 0.24, 0.18)); GELB = m("LackGelb", (0.98, 0.8, 0.25)); BLAU = m("LackBlau", (0.25, 0.5, 0.9)); WEISS = m("LackWeiss", (0.97, 0.95, 0.9)); ROSA = m("BlueteRosa", (0.98, 0.5, 0.66)); LILA = m("LackLila", (0.55, 0.35, 0.8)); EISEN = m("Eisen", (0.4, 0.4, 0.44), 0.5, 0.4)
PILZ = m("GlowPilz", (0.4, 0.95, 0.85), emit=(0.08, 0.5, 0.42)); STERN = m("GlowStern", (1.0, 0.88, 0.45), emit=(0.6, 0.42, 0.1)); BLASE = m("GlowBlase", (0.65, 0.88, 1.0), emit=(0.1, 0.18, 0.25))
out = []
def N(s, name): out.append(join(s, name))
def stern(r, mt, d, x=0, y=0, z=0): return prism([((r if k % 2 == 0 else r * 0.46) * math.cos(pi / 2 + k * pi / 5), (r if k % 2 == 0 else r * 0.46) * math.sin(pi / 2 + k * pi / 5)) for k in range(10)], d, (x, y, z), mt, 0.0, plane='XZ')
def bluete(x, y, z, r, mt): return [kugel((x + r * 0.7 * math.cos(k * 2 * pi / 5), y, z + r * 0.7 * math.sin(k * 2 * pi / 5)), r * 0.5, mt, 1, 0.6, 1) for k in range(5)] + [ico(r * 0.32, (x, y + r * 0.25, z), GELB, 1)]
# 0 Dorffest: Wimpelfächer und Trommel
s = [cyl(0.2, 0.1, (0, 0.06, 0), ROT, 14, rot=(pi / 2, 0, 0)), cyl(0.15, 0.13, (0, 0.06, 0), WEISS, 14, rot=(pi / 2, 0, 0)), stern(0.11, GOLD, 0.04, 0, 0.14, 0)]
for k in range(5):
    a = pi * (0.1 + 0.2 * k); s.append(box((0.13, 0.03, 0.24), (0.29 * math.cos(a), 0.03, 0.29 * math.sin(a)), (ROT, GELB, BLAU, GELB, ROT)[k], 0.0, rot=(0, pi / 2 - a, 0), taper=(1.5, 1)))
N(s, "Schmuck0")
# 1 Affenkönig: Bananen und Blüten
s = [kugel((q * 0.2, 0.05, 0.02 + 0.05 * abs(q)), 0.2, GD if q else GR, 1.1, 0.5, 0.8) for q in (-1, 0, 1)] + bluete(-0.2, 0.17, 0.1, 0.14, ROSA) + bluete(0.22, 0.17, 0.06, 0.12, WEISS)
for k in range(3): s.append(glied([(-0.06 + 0.07 * k, 0.16, 0.02), (-0.09 + 0.09 * k, 0.22, -0.12), (-0.07 + 0.08 * k, 0.2, -0.27)], [0.045, 0.055, 0.02], GELB, 6))
N(s, "Schmuck1")
# 2 Wandernder Baum: Kupferkessel mit Seifenblasen
s = [cyl(0.24, 0.24, (0, 0.12, -0.12), GOLD, 12, r2=0.3), cyl(0.31, 0.04, (0, 0.12, 0.01), WD, 12)] + [ico(r, (x, 0.12 + y, z), BLASE, 2) for x, y, z, r in ((-0.15, 0, 0.06, 0.12), (0.08, 0.05, 0.1, 0.16), (0.2, -0.02, 0.05, 0.09), (-0.05, 0.0, 0.25, 0.08), (0.17, 0.02, 0.3, 0.06))]
N(s, "Schmuck2")
# 3 Goldenes Blatt: Leuchtpilze auf einem Aststück
s = [glied([(-0.4, 0.06, -0.14), (0, 0.1, -0.1), (0.4, 0.06, -0.16)], [0.07, 0.09, 0.05], WD, 7)]
for x, h, r in ((-0.24, 0.2, 0.13), (0.02, 0.34, 0.19), (0.25, 0.16, 0.12)): s += [cyl(0.045, h, (x, 0.1, -0.1 + h / 2), WEISS, 7), kugel((x, 0.1, -0.08 + h), r, PILZ, 1, 0.8, 0.62)]
N(s, "Schmuck3")
# 4 Mega-Baum: großer Stern im Blätterkranz
s = [stern(0.3, STERN, 0.1, 0, 0.1, 0.02)] + [kugel((0.33 * math.cos(k * pi / 4), 0.03, 0.02 + 0.3 * math.sin(k * pi / 4)), 0.1, GR if k % 2 else GD, 1.2, 0.6, 1.0) for k in range(8)]
N(s, "Schmuck4")
stab = lambda h: cyl(0.018, h, (0, 0, h / 2 - 0.08), WL, 6)
N([stab(0.55)] + [box((0.02, 0.26, 0.17), (0, 0.13, 0.36), ROT, 0.0), box((0.026, 0.09, 0.09), (0, 0.13, 0.36), GELB, 0.0)], "Hand0")
s = [cyl(0.014, 0.44, (0, 0, 0.12), GR, 6)]
for o in bluete(0, 0.0, 0.4, 0.13, ROSA): s.append(o)
N(s, "Hand1")
bpy.ops.mesh.primitive_torus_add(major_radius=0.11, minor_radius=0.018, major_segments=12, minor_segments=5, location=(0, 0, 0.42), rotation=(pi / 2, 0, 0)); o = bpy.context.active_object; o.data.materials.append(LILA)
N([stab(0.4), o, cyl(0.1, 0.008, (0, 0, 0.42), BLASE, 12, rot=(pi / 2, 0, 0)), ico(0.08, (0.12, 0.05, 0.62), BLASE, 2)], "Hand2")
N([cyl(0.028, 0.16, (0, 0, 0.0), WD, 7), cyl(0.032, 0.28, (0, 0, 0.22), PILZ, 8), ico(0.034, (0, 0, 0.36), PILZ, 1)], "Hand3")
N([stab(0.42), stern(0.14, STERN, 0.05, 0, 0, 0.44)], "Hand4")
export(os.path.join(M, "konzert198.glb"), out)
if VOR:
    for o in out: render_icon(os.path.join(VOR, o.name + ".png"), [o], 300, (0.7, 1.6, 0.4))
