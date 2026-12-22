# Saegewerk (ersetzt die alte Muehle). Blender: z oben, Godot z = -Blender y.
# Halle 10x6 hinten (Blender y -7..-1), vorne Foerderband entlang x (y -0.6, Hoehe 1.0), Kreissaege in der Mitte,
# Wasserrad rechts. Eigene Teile zum Animieren: Saegeblatt (dreht um Blender-Y), Wasserrad (dreht um Blender-X).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
WOOD = mat("SawWood", (0.62, 0.42, 0.24)); DARK = mat("SawDark", (0.38, 0.24, 0.13)); PLANK = mat("Plank", (0.85, 0.66, 0.42))
ROOF = mat("SawRoof", (0.78, 0.24, 0.18)); ROOFD = mat("SawRoofDark", (0.55, 0.16, 0.12)); STONE = mat("Stone", (0.55, 0.55, 0.58))
IRON = mat("Iron", (0.35, 0.36, 0.4), 0.7, 0.45); STEEL = mat("Steel", (0.82, 0.84, 0.9), 0.9, 0.25); YEL = mat("Warn", (1.0, 0.78, 0.15))
WATER = mat("Water", (0.3, 0.6, 0.85), 0.0, 0.1); ROPE = mat("Rope", (0.78, 0.66, 0.42))
from bau_kit import laterne
from werk_kit import *
# Update 149: sonnengelbe Mühle mit bauchigem Ockerdach, runder Gaube und einem Riesen-Sägeblatt, das sich über dem Eingang dreht
GELB = mat("WoodSonne", (1.0, 0.8, 0.3)); GELB2 = mat("WoodSonneTief", (0.95, 0.68, 0.2)); WEISS = mat("WoodWhite", (0.98, 0.94, 0.82))
OCKER = mat("RoofOcker", (1.0, 0.72, 0.2)); OCKER2 = mat("RoofOckerHell", (1.0, 0.83, 0.36)); OCKER3 = mat("RoofOckerTief", (0.88, 0.55, 0.14))
BARKL = mat("BarkLog", (0.5, 0.32, 0.19)); STIRN = mat("StirnholzEnd", (0.94, 0.76, 0.47)); BRAUN = mat("WoodNuss", (0.55, 0.32, 0.18)); ROT = mat("NabeRot", (0.92, 0.24, 0.16))
GLUT = mat("LampGlow", (1.0, 0.8, 0.4), emit=(1.0, 0.7, 0.3)); FEN = mat("Window", (1.0, 0.9, 0.6), emit=(0.45, 0.33, 0.12)); TAFEL = mat("Schiefertafel", (0.13, 0.2, 0.19))
p = [box((10.4, 6.4, 0.4), (0, -4, 0.2), STONE, 0.05), box((10.0, 6.0, 0.15), (0, -4, 0.47), PLANK)]
for x in (-4.8, -2.4, 2.4, 4.8):
    p += [cyl(0.24, 4.4, (x, -1.2, 2.6), BRAUN, 8), cyl(0.38, 0.4, (x, -1.2, 0.6), STONE, 8, r2=0.28), cyl(0.3, 0.2, (x, -1.2, 4.5), WEISS, 8)]
p += [box((10.2, 0.4, 0.36), (0, -1.2, 4.75), WEISS, 0.05)]
for i in range(3):  # drei runde Torbögen vorn
    for s in (-1, 1):
        x = (-3.6, 0, 3.6)[i] + s * (2.4 if i == 1 else 1.2)
        p.append(prism([(0, 4.6), (-s * 1.0, 4.6), (-s * 0.35, 4.15), (0, 3.3)], 0.2, (x, -1.2, 0), GELB2, plane="XZ"))
p += bretter(-5, 5, -6.85, 0.5, 4.9, [GELB, GELB, GELB2], 0.7, dick=0.18)
for s in (-1, 1):
    p += bretter(-6.8, -3.9, s * 4.95, 0.5, 4.9, [GELB2, GELB], 0.72, True, 0.18) + bretter(-3.9, -1.2, s * 4.95, 0.5, 2.4, [GELB, GELB2], 0.68, True, 0.18)
    p += [box((0.28, 2.9, 0.18), (s * 4.95, -2.6, 2.45), WEISS, 0.03), box((0.28, 0.2, 4.4), (s * 4.95, -3.95, 2.7), WEISS, 0.03), box((0.28, 5.6, 0.2), (s * 4.95, -4, 4.9), WEISS, 0.03),
          cyl(0.24, 4.4, (s * 4.85, -6.75, 2.7), BRAUN, 8)]
PROF = [(-3.8, 4.5), (-3.35, 5.5), (-2.4, 6.7), (-1.2, 7.55), (0, 7.95), (1.2, 7.55), (2.4, 6.7), (3.0, 5.95)]
q = schindeln(PROF, -5.5, 5.5, [OCKER, OCKER2, OCKER3], 0.72, 0.15, "x", 4, 1.5)
q += schindeln([(3.0, 5.95), (3.35, 5.5), (3.7, 4.6)], -5.5, 5.5, [OCKER, OCKER2, OCKER3], 0.72, 0.15, "x", 9, 1.5)
voll = PROF + [(3.35, 5.5), (3.7, 4.6)]
for s in (-1, 1):
    q += giebelwand(voll, s * 4.95, [GELB, GELB2], 4.9, n=9, dick=0.18) + [haut(voll, s * 5.5 - 0.12, s * 5.5 + 0.12, WEISS, 0.3, "x", -0.08)]
    q += [cyl(0.62, 0.26, (s * 4.97, 0, 6.3), WEISS, 12, (0, pi / 2, 0)), cyl(0.46, 0.32, (s * 4.97, 0, 6.3), FEN, 12, (0, pi / 2, 0)),
          box((0.36, 0.08, 0.95), (s * 4.97, 0, 6.3), WEISS), box((0.36, 0.95, 0.08), (s * 4.97, 0, 6.3), WEISS)]
for i in range(11):
    q.append(cyl(0.2, 0.96, (-5 + i, 0, 8.1), OCKER3 if i % 2 else OCKER, 7, (0, pi / 2, 0)))
p += dreh(q, 0, (0, 0, 0))
for o_ in q:
    o_.location.y -= 4
# runde Gaube, davor dreht sich das Riesenblatt
GA = rundbogen(1.9, 5.0, 3.0, 8, 0.85)
p += bahnen(GA, -3.6, -0.75, [OCKER2, OCKER], 4, 0.16, "y") + giebelwand(GA, -1.0, [BRAUN], 4.95, "y", n=6) + [haut(GA, -0.8, -0.62, WEISS, 0.26, "y", -0.06)]
p += [cyl(0.2, 1.6, (0, -1.1, 7.0), IRON, 8, (pi / 2, 0, 0)), box((0.5, 0.4, 2.6), (0, -0.95, 6.2), WEISS, 0.05)]
# runder Dachreiter mit Zipfelhut
p += [cyl(0.85, 1.5, (-3.3, -4, 8.1), GELB, 8), cyl(1.0, 0.16, (-3.3, -4, 7.75), WEISS, 8), cyl(1.0, 0.16, (-3.3, -4, 8.85), WEISS, 8), cyl(1.3, 1.5, (-3.3, -4, 9.6), OCKER3, 8, r2=0.05), ico(0.17, (-3.3, -4, 10.35), YEL)]
for k in range(4):
    p.append(box((0.3, 0.3, 0.75), (-3.3 + cos(k * pi / 2 + pi / 4) * 0.72, -4 + sin(k * pi / 2 + pi / 4) * 0.72, 8.3), FEN, 0.02, rot=(0, 0, k * pi / 2 + pi / 4)))
p += laterne(-2.4, -1.0, 3.1, IRON, GLUT, 0.4) + laterne(2.4, -1.0, 3.1, IRON, GLUT, 0.4)
for (y, z) in ((-6.2, 0.9), (-5.45, 0.9), (-5.82, 1.5)):  # Rundholz in der Halle
    p += stamm(4.2, 0.36, (-2.4, y, z), BARKL, STIRN)
# Foerderband vorne: Gestell, Rollen, Bandflaeche, Warnstreifen
p += [box((12.4, 1.3, 0.12), (0, -0.6, 1.0), DARK, 0.02)]
for x in [-5.8 + i * 1.45 for i in range(9)]:
    p += [box((0.18, 0.18, 1.0), (x, -0.05, 0.5), DARK), box((0.18, 0.18, 1.0), (x, -1.15, 0.5), DARK)]
for i in range(20):
    p.append(cyl(0.09, 1.2, (-5.9 + i * 0.62, -0.6, 1.1), IRON, 8, rot=(math.pi / 2, 0, 0)))
for s in (-1, 1):
    p.append(box((12.4, 0.08, 0.2), (0, -0.6 + s * 0.68, 1.12), YEL))
# Saegebock + Schutzhaube ueber dem Blatt
p += [box((1.4, 1.6, 0.9), (0, -0.6, 0.45), IRON, 0.05), box((0.5, 0.5, 1.6), (0, -0.6, 2.5), IRON, 0.05),
      box((1.8, 0.4, 0.6), (0, -0.6, 3.0), YEL, 0.08)]
# Bretterstapel rechts, Holzhaufen links
for k in range(4):
    for i in range(3):
        p.append(box((2.0, 0.42, 0.1), (5.9, -2.6 + i * 0.45, 0.6 + k * 0.12), PLANK if (i + k) % 2 else WOOD, 0.01))
# Wasserrad-Lager + Rinne
p += [box((0.4, 0.4, 3.0), (6.0, -4.9, 1.5), DARK), box((0.4, 0.4, 3.0), (6.0, -3.1, 1.5), DARK),
      box((2.8, 1.2, 0.3), (7.2, -4.0, 4.25), WOOD), box((2.8, 1.0, 0.08), (7.2, -4.0, 4.42), WATER),
      box((4.5, 2.2, 0.06), (7.0, -4.0, 0.05), WATER)]
hall = join(p, "Saegewerk")
riese = join(saegeblatt(2.15, (0, -0.42, 7.0), STEEL, ROT, IRON, 16, 0.14), "Riesenblatt", (0, -0.42, 7.0))
# Preistafel (Schrift kommt aus main._build_price_board, Vorderseite y = 0.09)
t = [box((7.2, 0.18, 4.3), (0, 0, 3.25), TAFEL), box((7.4, 0.1, 4.5), (0, -0.08, 3.25), GELB2)]
for s in (-1, 1):
    t += [cyl(0.22, 5.7, (s * 3.7, 0, 2.85), BARKL, 8), cyl(0.36, 0.4, (s * 3.7, 0, 0.2), STONE, 8, r2=0.26), box((0.14, 0.24, 4.3), (s * 3.55, 0, 3.25), WEISS)]
t += [cyl(0.15, 7.6, (0, 0, 1.0), BARKL, 7, (0, pi / 2, 0)), cyl(0.15, 7.6, (0, 0, 5.5), BARKL, 7, (0, pi / 2, 0))]
t += bahnen([(-4.2, 5.45), (-2.2, 5.85), (0, 6.0), (2.2, 5.85), (4.2, 5.45)], -0.5, 0.5, [OCKER2, OCKER], 3, 0.14, "y")
tafel = join(t, "PreisTafel")
# Saegeblatt mit Zaehnen (Flaeche in XZ, dreht um Y), Wasserrad (dreht um X)
blade = join(saegeblatt(1.28, (0, -0.6, 1.9), STEEL, YEL, IRON, 18, 0.05), "Saegeblatt", (0, -0.6, 1.9))
WX, WY, WZ = 6.0, -4.0, 2.2
w = [cyl(0.32, 2.0, (WX, WY, WZ), DARK, 8, rot=(0, pi / 2, 0))]
def quer(pts, dick, x):  # Fläche in der YZ-Ebene
    return prism([(WY + a, WZ + b_) for a, b_ in pts], dick, (WX + x, 0, 0), RADM, plane="YZ")
for s in (-0.72, 0.72):
    for i in range(12):
        a, b_ = i * tau / 12, (i + 1) * tau / 12
        RADM = GELB2 if i % 2 else WEISS
        w.append(quer([(cos(a) * 2.05, sin(a) * 2.05), (cos(b_) * 2.05, sin(b_) * 2.05), (cos(b_) * 1.72, sin(b_) * 1.72), (cos(a) * 1.72, sin(a) * 1.72)], 0.14, s))
    for i in range(6):
        w.append(box((0.12, 0.16, 1.75), (WX + s, WY + cos(i * tau / 6) * 0.9, WZ + sin(i * tau / 6) * 0.9), WOOD, rot=(i * tau / 6 + pi / 2, 0, 0)))
for i in range(12):
    a = (i + 0.5) * tau / 12
    w.append(box((1.5, 0.09, 0.46), (WX, WY + cos(a) * 1.86, WZ + sin(a) * 1.86), PLANK, rot=(a + pi / 2 + 0.25, 0, 0)))
wheel = join(w, "Wasserrad", origin=(WX, WY, WZ))
for o in (hall, riese, tafel, blade, wheel):
    print(o.name, dreiecke(o), "Dreiecke", len(o.data.materials), "Stoffe")
if len(sys.argv) > 1:
    for o in (riese, tafel):
        o.hide_set(False)
    render_icon(sys.argv[1] + "/muehle.png", [hall, blade, wheel, riese], 700, (0.6, 1.6, 0.6)); render_icon(sys.argv[1] + "/preistafel.png", [tafel], 400, (0.6, 1.6, 0.4))
export(os.path.join(D, "..", "models", "saegewerk.glb"))
render_icon(os.path.join(D, "..", "icons", "st_muehle.png"), [hall, blade, wheel, riese], 128, cam_dir=(1.0, 1.6, 0.9))
print("OK")
