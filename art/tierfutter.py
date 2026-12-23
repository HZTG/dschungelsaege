# Tierweide, zweiter Teil: Gesichter (müde und satt) für die fünf Tiere, Näpfe, Struppis Karre, Bälle für die Kunststücke.
# Blender: z oben, Vorderseite +Y (= Godot -Z). Die Gesichter haben denselben Ursprung wie die Köpfe aus tierhof.py.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
from figur_kit import *
from wild_kit import dreh, rohr, kreis
from mathutils import Vector
reset()
M = os.path.join(os.path.dirname(__file__), "..", "models")
pi, sin, cos = math.pi, math.sin, math.cos
PUP = pm("Pupil"); WANGE = mat("WangenRosa", (0.95, 0.55, 0.5)); ZU = mat("LipsZunge", (0.95, 0.45, 0.5)); KRU = mat("Kruemel", (0.98, 0.9, 0.62))
WL = mat("WoodLight", (0.76, 0.54, 0.32)); WD = mat("WoodDark", (0.46, 0.29, 0.16)); WM = mat("WoodMid", (0.6, 0.4, 0.23)); RI = mat("Bark", (0.45, 0.3, 0.18)); ST = mat("Stirnholz", (0.86, 0.68, 0.43)); EIS = mat("Metal", (0.45, 0.47, 0.52)); ROT = mat("StoffRot", (0.8, 0.24, 0.17)); GELB = mat("StoffGelb", (0.95, 0.76, 0.26)); LEDER = mat("Leder", (0.42, 0.25, 0.14))
parts = []
def P(o, n): parts.append(join(o, n))


def lid(s, x, y, z, r, haut, zu):
    """Augenlid über dem Kullerauge: halb (müde) oder ganz zu mit frohem Bogen"""
    c = Vector((s * (x + r * 0.12), y + r * 0.1, z)); rx, ry, rz = r * 1.02, r * 1.22, r * 1.24
    o = kugel(tuple(c), r, haut, rx / r, ry / r, rz / r)
    if not zu:
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, z + r * 0.05), plane_no=(0, 0.25, -1), clear_outer=True)
        k = [e for e in bm.edges if e.is_boundary]
        if k: bmesh.ops.holes_fill(bm, edges=k)
        bm.to_mesh(o.data); bm.free()
        u = [(c.x + dx * rx, c.y + math.sqrt(max(0.0, 1 - dx * dx)) * ry * 1.02, z + r * (0.05 + 0.25 * math.sqrt(max(0.0, 1 - dx * dx)))) for dx in (-0.8, -0.4, 0, 0.4, 0.8)]
        return [o, rohr(u, r * 0.1, PUP, 5)]
    b = []
    for dx, dz in ((-0.72, -0.28), (-0.42, 0.12), (0, 0.3), (0.42, 0.12), (0.72, -0.28)):
        b.append((c.x + dx * rx, c.y + math.sqrt(max(0.0, 1 - dx * dx - dz * dz)) * ry * 1.04, z + dz * rz))
    return [o, rohr(b, r * 0.13, PUP, 5)]


HR = mat("HautRosa", (0.93, 0.66, 0.56)); SK = mat("HautGruen", (0.56, 0.7, 0.36)); FW = mat("FederWeiss", (0.97, 0.95, 0.9)); PI = mat("FederNacht", (0.2, 0.25, 0.38)); BR = mat("FellSchnabi", (0.5, 0.33, 0.24)); KU = mat("FederGelb", (1.0, 0.84, 0.32))
# Name: Auge x, y, z, r, Lidfarbe, Mund (y, z), Wange (x, y, z, r)
T = {"Strauss": (0.125, 0.24, 1.15, 0.085, HR, (0.5, 0.985), (0.125, 0.27, 1.02, 0.045)), "Troedel": (0.16, 0.57, 0.41, 0.08, SK, (0.7, 0.2), (0.2, 0.6, 0.24, 0.055)),
     "Pingu": (0.08, 0.195, 0.18, 0.042, PI, (0.3, 0.075), (0.14, 0.18, 0.08, 0.042)), "Schnabi": (0.12, 0.24, 0.14, 0.05, BR, (0.54, -0.055), (0.165, 0.24, 0.035, 0.045)), "Kueken": (0.185, 0.29, 0.34, 0.08, KU, (0.46, 0.155), (0.27, 0.26, 0.18, 0.08))}
for n, (x, y, z, r, haut, (my, mz), (wx, wy, wz, wr)) in T.items():
    g = r / 0.08
    k = [knolle((0.03 * g, my, mz - 0.045 * g), 0.04 * g, 0.022 * g, 0.075 * g, ZU, 8, 5), knolle((0.03 * g, my - 0.03 * g, mz), 0.04 * g, 0.05 * g, 0.022 * g, ZU, 8, 4)]
    for s in (-1, 1): k += lid(s, x, y, z, r, haut, False)
    P(k, "Muede" + n)
    k = [kugel((dx * g, my + dy * g, mz + dz * g), 0.02 * g, KRU, 1.2, 0.8, 0.8) for dx, dy, dz in ((-0.06, -0.03, 0.03), (0.05, -0.01, 0.045), (0.09, -0.06, 0.01), (-0.1, -0.08, 0.0))]
    for s in (-1, 1): k += [kugel((s * wx, wy, wz), wr, WANGE, 0.75, 0.9, 0.8)]
    P(k, "Satt" + n)
    k = []
    for s in (-1, 1): k += lid(s, x, y, z, r, haut, True)
    P(k, "Froh" + n)

# ---------------------------------------------------------------- Napf mit kleinem Holzbrett für den Namen
for i, f in enumerate(((0.8, 0.3, 0.22), (0.45, 0.68, 0.32), (0.3, 0.5, 0.8), (0.95, 0.6, 0.25), (0.96, 0.8, 0.3))):
    R = mat("StoffNapf%d" % i, f)
    k = [dreh([(0.0, 0.03), (0.16, 0.0), (0.27, 0.06), (0.34, 0.19), (0.31, 0.2), (0.24, 0.1), (0.0, 0.07)], WM, 12), kreis(0.325, 0.028, (0, 0, 0.19), R, 14, 6, rot=(pi / 2, 0, 0))]
    k += [rohr([(-0.28, 0.42, 0), (-0.28, 0.42, 0.62)], 0.035, RI, 6), rohr([(0.28, 0.42, 0), (0.28, 0.42, 0.62)], 0.035, RI, 6), box((0.78, 0.05, 0.22), (0, 0.45, 0.61), WL, 0.02), box((0.78, 0.055, 0.035), (0, 0.45, 0.735), R, 0.01)]
    P(k, "Napf%d" % i)

# ---------------------------------------------------------------- Struppis Karre: Ursprung zwischen den Rädern, Zugstangen nach vorn
k = [box((0.86, 1.4, 0.07), (0, 0, 0.5), WM, 0.015), box((0.1, 0.1, 0.12), (-0.3, 0, 0.42), WD, 0.01), box((0.1, 0.1, 0.12), (0.3, 0, 0.42), WD, 0.01), rohr([(-0.56, 0, 0.34), (0.56, 0, 0.34)], 0.04, EIS, 7)]
for s in (-1, 1):
    k += [box((0.05, 1.4, 0.1), (s * 0.42, 0, z), WL, 0.01) for z in (0.62, 0.78)] + [rohr([(s * 0.42, y, 0.5), (s * 0.44, y, 0.9)], 0.035, RI, 6) for y in (-0.62, 0, 0.62)]
    k += [rohr([(s * 0.36, 0.6, 0.5), (s * 0.5, 1.1, 0.68), (s * 0.54, 1.75, 0.98), (s * 0.5, 2.25, 1.04)], [0.045, 0.04, 0.04, 0.045], RI, 7), rohr([(s * 0.36, 0.72, 0.5), (s * 0.36, 0.74, 0.02)], 0.035, WD, 6)]
k += [box((0.86, 0.05, 0.1), (0, y, z), WL, 0.01) for y in (-0.69, 0.69) for z in (0.62, 0.78)]
k += [rohr([(-0.5, 2.25, 1.04), (-0.25, 2.36, 1.1), (0, 2.4, 1.1), (0.25, 2.36, 1.1), (0.5, 2.25, 1.04)], 0.06, LEDER, 8), box((0.5, 0.04, 0.16), (0, -0.73, 0.7), GELB, 0.01), kugel((0, 2.46, 1.04), 0.06, mat("Gold", (1.0, 0.72, 0.15)))]
P(k, "TierKarre")
k = [kreis(0.31, 0.045, (0, 0, 0), WD, 16, 6, rot=(0, 0, pi / 2)), cyl(0.09, 0.14, (0, 0, 0), RI, 8, rot=(0, pi / 2, 0))]
k += [rohr([(0, cos(a) * 0.05, sin(a) * 0.05), (0, cos(a) * 0.29, sin(a) * 0.29)], 0.026, WL, 5) for a in [i * pi / 3 for i in range(6)]]
P(k, "KarrenRad")
P([rohr([(0, -0.6, 0), (0, 0.6, 0)], 0.15, RI, 9)] + [cyl(0.135, 0.02, (0, s * 0.605, 0), ST, 9, rot=(pi / 2, 0, 0)) for s in (-1, 1)] + [rohr([(0.1, 0.2, 0.08), (0.2, 0.26, 0.16)], [0.04, 0.03], RI, 5)], "KarrenStamm")

# ---------------------------------------------------------------- Kunststücke: Ball und Reifen, dazu ein Erdhaufen für das Küken
k = [kugel((0, 0, 0), 0.24, ROT)] + [kreis(0.243, 0.022, (0, 0, 0), GELB, 16, 5, rot=(a, b, 0)) for a, b in ((0, 0), (pi / 2, 0), (0, pi / 2))]
P(k, "KunstBall")
k = [kreis(0.62, 0.04, (0, 0, 0.78), ROT, 20, 7)] + [kugel((cos(a) * 0.62, 0, 0.78 + sin(a) * 0.62), 0.06, GELB) for a in [i * pi / 4 for i in range(8)]] + [box((0.5, 0.3, 0.09), (0, 0, 0.05), WM, 0.02), rohr([(0, 0, 0.06), (0, 0, 0.18)], 0.05, RI, 7)]
P(k, "KunstReif")
P([knolle((0, 0, 0.02), 0.42, 0.36, 0.17, mat("Erde", (0.42, 0.28, 0.17)), 11, 5), knolle((0.2, 0.12, 0.05), 0.16, 0.14, 0.12, mat("ErdeHell", (0.55, 0.38, 0.23)), 8, 4), knolle((-0.2, -0.1, 0.06), 0.13, 0.15, 0.1, mat("ErdeHell", (0.55, 0.38, 0.23)), 8, 4)], "Buddelhaufen")
export(os.path.join(M, "tierfutter.glb"), parts)
