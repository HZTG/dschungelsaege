# Update 149 Aussichtsturm (bauwerk.gd): Rundholz statt Balkenkisten, jedes Stockwerk hat seine eigene Farbe und sein Zeichen,
# oben ein geschwungenes Sonnendach mit Holz-Adler. Maße wie vorher: Ecken +-2.8, Stock 3.2 hoch, Plattform 8.4, Dach-Pfosten +-3.6.
# Kran, Gerüst, Arbeiter und Bauhof bleiben in art/bauwerk.py. Front = Blender +Y, Ursprung am Boden des Teils.
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from wild_kit import *
reset()
random.seed(8)
M = os.path.join(os.path.dirname(__file__), "..", "models")
RI = mat("Rinde", (0.47, 0.30, 0.18)); WL = mat("WoodHell", (0.82, 0.60, 0.35)); WM = mat("WoodMid", (0.62, 0.40, 0.22)); WD = mat("WoodDark", (0.40, 0.25, 0.14)); RING = mat("Jahresringe", (0.90, 0.70, 0.42))
ST = mat("Stein", (0.62, 0.59, 0.55)); STD = mat("SteinDunkel", (0.42, 0.41, 0.42)); SEIL = mat("Strick", (0.85, 0.73, 0.48)); MOOS = mat("Moos", (0.36, 0.60, 0.24))
DA = mat("SonnenHaube", (1.0, 0.74, 0.18)); DA2 = mat("SonnenHaubeD", (0.92, 0.50, 0.12)); GOLD = mat("Gold", (1.0, 0.78, 0.25), 0.25, 0.45); WEISS = mat("Weiss", (0.96, 0.94, 0.88))
STAHL = mat("Stahl", (0.70, 0.74, 0.80), 0.7, 0.35); BLAU = mat("FahneTuch", (0.16, 0.45, 0.86)); EISEN = mat("Eisen", (0.28, 0.28, 0.32), 0.5, 0.5); PAP = mat("Papier", (0.95, 0.88, 0.70)); LICHT = mat("Window", (1.0, 0.8, 0.36), 0, 0.5, emit=(0.38, 0.23, 0.07))
FARBE = [mat("StoffRot", (0.86, 0.25, 0.20)), mat("StoffOrange", (0.96, 0.52, 0.14)), mat("StoffGruen", (0.36, 0.70, 0.26)), mat("StoffTuerkis", (0.14, 0.64, 0.64)), mat("StoffLila", (0.54, 0.34, 0.78))]
E4 = [(x, y) for x in (-2.8, 2.8) for y in (-2.8, 2.8)]
objs = []


def seite(s, teile):
    """Gruppe, die für +Y gebaut ist, auf Seite s drehen"""
    return setze(teile, (0, 0, 0), (0, 0, s * pi / 2))


# ---- Fundament (0.8 hoch): runde Findlinge, Bohlenkranz
r = [box((6.6, 6.6, 0.56), (0, 0, 0.28), STD)]
for s in range(4):
    for i in range(7):
        x = -3.0 + i; o = ico(0.56, (x, 3.12, 0.3), ST if (i + s) % 3 else STD, 1, (1.05, 0.72, 0.62)); r += seite(s, [o])
    r += seite(s, [rohr([(-3.7, 3.35, 0.7), (3.7, 3.35, 0.7)], 0.15, RI, 7), cyl(0.13, 0.04, (3.72, 3.35, 0.7), RING, 7, rot=(0, pi / 2, 0)), cyl(0.13, 0.04, (-3.72, 3.35, 0.7), RING, 7, rot=(0, pi / 2, 0)), ico(0.35, (1.7 - s, 3.5, 0.12), MOOS, 1, (1.5, 0.7, 0.6))])
for i in range(12):
    r.append(box((0.58, 6.9, 0.12), (-3.19 + i * 0.58, 0, 0.74), WL if i % 2 else WM))
for x, y in E4:
    r.append(dreh([(0.52, 0.78), (0.46, 0.98), (0.3, 1.12)], ST, 9, (x, y, 0)))
objs.append(join(r, "Fundament"))


# ---- fünf Stockwerke: gleiche Balken, eigene Farbe, eigenes Zeichen auf dem runden Schild
def zeichen(i):
    if i == 0:  # Axt
        return [rohr([(-0.22, 0, -0.42), (0.16, 0, 0.4)], 0.05, WM, 6), prism([(-0.02, 0.38), (0.3, 0.2), (0.5, 0.28), (0.42, -0.12), (0.12, 0.02), (-0.1, 0.18)][::-1], 0.1, m=STAHL, plane='XZ')]
    if i == 1:  # Lagerfeuer
        return [rohr([(-0.36, 0, -0.34), (0.36, 0, -0.18)], 0.07, WM, 6), rohr([(0.36, 0.02, -0.34), (-0.36, 0.02, -0.18)], 0.07, WM, 6), prism([(-0.28, -0.18), (0.28, -0.18), (0.24, 0.12), (0.02, 0.48), (-0.24, 0.1)], 0.1, m=FARBE[0], plane='XZ'), prism([(-0.14, -0.16), (0.14, -0.16), (0.0, 0.2)], 0.14, m=GOLD, plane='XZ')]
    if i == 2:  # Baum
        return [box((0.12, 0.1, 0.36), (0, 0, -0.32), WM)] + [prism([(-w, z), (w, z), (0, z + 0.36)], 0.1, m=FARBE[2], plane='XZ') for w, z in ((0.4, -0.2), (0.31, 0.02), (0.2, 0.22))]
    if i == 3:  # Vogel
        return [ico(0.2, (0, 0, -0.05), WEISS, 1, (1.5, 0.4, 0.8)), blatt((0.02, 0.04, 0), (0.5, 0, 1), 0.6, 0.32, WEISS, 0.7, 3, 0.1, (1, 0, -0.4)), blatt((-0.06, 0.04, 0), (-0.8, 0, 0.8), 0.55, 0.32, WEISS, 0.7, 3, 0.1, (1, 0, 0.6)), dreh([(0.06, 0), (0.0, 0.18)], GOLD, 5, (-0.27, 0, -0.03), rot=(0, -pi / 2, 0))]
    return [stern(0.46, 0.08, (0, 0, 0), GOLD)]


def stock(i):
    H = 3.2; f = FARBE[i]; r = []
    for x, y in E4:
        r.append(rohr([(x, y, 0), (x * 1.0, y * 1.0, H / 2), (x, y, H)], [0.25, 0.2, 0.22], RI, 8))
        for z in (0.38, H - 0.42):
            r.append(dreh([(0.24, z - 0.1), (0.275, z), (0.24, z + 0.1)], SEIL, 8, (x, y, 0)))
    for s in range(4):
        t = [rohr([(-2.9, 2.86, 0.42), (0, 2.92, 0.5), (2.9, 2.86, 0.42)], 0.11, WL, 6), rohr([(-2.9, 2.86, H - 0.24), (2.9, 2.86, H - 0.24)], 0.13, WD, 6)]
        for k in (-1, 1):  # geschwungene Kopfbänder statt gerader Kreuze
            t.append(rohr([(k * 2.7, 2.86, 0.7), (k * 2.35, 2.9, 1.7), (k * 1.55, 2.92, 2.45), (k * 0.55, 2.88, 2.86)], [0.1, 0.12, 0.12, 0.08], WM, 6))
        for j in range(9):  # bunte Wimpel an der Oberkante
            x = -2.2 + j * 0.55
            t.append(prism([(x - 0.24, 2.84), (x, 2.4), (x + 0.24, 2.84)], 0.03, (0, 3.03, 0), f if j % 2 == 0 else WEISS, plane='XZ'))
        if s % 2 == 0:  # großes rundes Wappen vorn und hinten
            t += [cyl(0.78, 0.12, (0, 2.98, 1.42), f, 18, rot=(pi / 2, 0, 0)), kreis(0.78, 0.08, (0, 3.0, 1.42), WL, 18, 5)] + setze(zeichen(i), (0, 3.08, 1.42))
            t += [rohr([(-0.4, 2.96, 2.9), (-0.4, 2.98, 2.1)], 0.03, SEIL, 4), rohr([(0.4, 2.96, 2.9), (0.4, 2.98, 2.1)], 0.03, SEIL, 4), rohr([(-0.1, 2.9, 0.5), (0, 2.95, 0.68)], 0.05, SEIL, 4)]
        else:  # an den Seiten Geländer mit Tuch
            t += [rohr([(-2.6, 2.88, 1.3), (0, 2.9, 1.24), (2.6, 2.88, 1.3)], 0.06, WL, 5), box((2.4, 0.05, 0.62), (0, 2.9, 0.9), f), box((2.4, 0.06, 0.1), (0, 2.91, 0.68), WEISS)]
        r += seite(s, t)
    for k in range(10):
        r.append(box((0.58, 6.0, 0.14), (-2.7 + k * 0.6, 0, H - 0.07), WL if k % 2 else WM))
    for k in range(9):
        r.append(rohr([(-0.45, -2.5, 0.3 + k * 0.35), (0.45, -2.5, 0.3 + k * 0.35)], 0.045, WL, 5))
    for x in (-0.45, 0.45):
        r.append(rohr([(x, -2.5, 0), (x, -2.5, H)], 0.06, WD, 6))
    return join(r, "Stock%d" % (i + 1))


for i in range(5):
    objs.append(stock(i))

# ---- Plattform (8.4): runde Pfosten, Korbgeländer, vier Laternen, geschwungene Stützen
r = [box((8.4, 8.4, 0.16), (0, 0, 0.08), WM)]
for i in range(14):
    r.append(box((0.56, 8.3, 0.06), (-3.9 + i * 0.6, 0, 0.19), WL if i % 2 else WM))
for s in range(4):
    t = [rohr([(-4.2, 4.1, 1.18), (4.2, 4.1, 1.18)], 0.1, WL, 6), rohr([(-4.1, 4.1, 0.62), (4.1, 4.1, 0.62)], 0.05, SEIL, 5), rohr([(-4.25, 4.16, 0.05), (4.25, 4.16, 0.05)], 0.13, RI, 6)]
    for k in range(8):
        t.append(rohr([(-3.85 + k * 1.1, 4.1, 0.2), (-3.85 + k * 1.1, 4.1, 1.14)], 0.075, RI, 6))
    for k in range(7):  # Rautenseile
        x = -3.85 + k * 1.1
        t += [rohr([(x, 4.12, 0.25), (x + 1.1, 4.12, 1.08)], 0.025, SEIL, 3), rohr([(x + 1.1, 4.12, 0.25), (x, 4.12, 1.08)], 0.025, SEIL, 3)]
    t += [rohr([(4.1, 4.1, 0), (4.1, 4.1, 1.5)], 0.13, RI, 7), dreh([(0.17, 1.86), (0.03, 2.02)], EISEN, 7, (4.1, 4.1, 0)), cyl(0.12, 0.3, (4.1, 4.1, 1.7), LICHT, 7), cyl(0.16, 0.05, (4.1, 4.1, 1.53), EISEN, 7)]
    for k in range(4):
        t.append(rohr([(-3.0 + k * 2.0, 2.9, -1.1), (-3.0 + k * 2.0, 3.5, -0.75), (-3.0 + k * 2.0, 4.0, -0.02)], [0.08, 0.13, 0.1], WD, 5))
    r += seite(s, t)
objs.append(join(r, "Plattform"))

# ---- Dach: geschwungene Sonnen-Pagode in Schindelreihen, Fernrohr-Wappen, Adler auf der Spitze
r = []
for x in (-3.6, 3.6):
    for y in (-3.6, 3.6):
        r.append(rohr([(x, y, 0.22), (x, y, 3.0)], [0.2, 0.16], RI, 7))
prof = [(6.35, 3.0), (4.9, 3.42), (3.5, 4.05), (2.3, 4.9), (1.35, 5.85), (0.75, 6.6)]
for k, (a, b) in enumerate(zip(prof, prof[1:])):
    r.append(dreh([(a[0] + 0.12, a[1] - 0.14), (a[0] + 0.1, a[1] + 0.06), (b[0], b[1] + 0.05)], DA if k % 2 == 0 else DA2, 4, start=pi / 4))
r += [dreh([(5.9, 2.95), (0.5, 3.1)], WM, 4, start=pi / 4)]
for i in range(4):  # Grate mit goldenen hochgezogenen Enden
    a = pi / 4 + i * pi / 2
    r.append(rohr([pol(6.85, a, 3.42), pol(6.45, a, 3.12), pol(4.95, a, 3.52), pol(3.55, a, 4.15), pol(2.35, a, 5.0), pol(1.4, a, 5.95), pol(0.75, a, 6.7)], [0.05, 0.12, 0.13, 0.13, 0.12, 0.11, 0.1], WD, 5)); r.append(ico(0.17, pol(6.9, a, 3.5), GOLD, 1))
for s in range(4):  # rundes Auge des Turms: Messing-Fernrohr-Wappen in jeder Dachseite
    r += seite(s, [rohr([(-3.7, 3.6, 2.9), (3.7, 3.6, 2.9)], 0.14, WM, 6), cyl(0.72, 0.5, (0, 3.1, 4.0), WD, 16, rot=(pi / 2, 0, 0)), kreis(0.72, 0.1, (0, 3.36, 4.0), GOLD, 18, 5), cyl(0.62, 0.06, (0, 3.34, 4.0), WEISS, 16, rot=(pi / 2, 0, 0)), cyl(0.36, 0.08, (0, 3.36, 4.0), BLAU, 14, rot=(pi / 2, 0, 0)), cyl(0.17, 0.1, (0, 3.38, 4.0), EISEN, 10, rot=(pi / 2, 0, 0)), ico(0.07, (0.12, 3.44, 4.14), WEISS, 1)])
r += [rohr([(0, 0, 6.5), (0, 0, 8.4)], [0.12, 0.09], WD, 7), dreh([(0.8, 6.6), (0.85, 6.72), (0.3, 6.95)], GOLD, 8), ico(0.2, (0, 0, 8.42), GOLD, 1)]
AD = mat("AdlerHolz", (0.55, 0.32, 0.16)); ADH = mat("AdlerHolzHell", (0.76, 0.50, 0.25))
r += [ico(0.42, (0, 0, 8.95), AD, 1, (0.85, 1.0, 1.2)), ico(0.27, (0, 0.28, 9.5), WEISS, 1), dreh([(0.12, 0), (0.0, 0.3)], GOLD, 5, (0, 0.5, 9.48), rot=(-pi / 2 - 0.4, 0, 0)), blatt((0, -0.3, 8.75), (0, -1, -0.3), 0.8, 0.55, ADH, 0.1, 2, 0.1)]
for s in (-1, 1):
    for k in range(4):
        r.append(blatt((s * 0.25, 0.05 - k * 0.12, 9.12 - k * 0.05), (s, -0.12 * k, 0.62 - k * 0.26), 1.75 - k * 0.22, 0.46, AD if k % 2 else ADH, 0.45, 3, 0.15, (0, 1, 0.2)))
    r.append(ico(0.05, (s * 0.16, 0.5, 9.56), EISEN, 1))
objs.append(join(r, "Dach"))
bm = bmesh.new(); g = []
for i in range(8):  # wehende Fahne mit Schwalbenschwanz
    u = i / 7; g.append([bm.verts.new((u * 1.7 - (0.3 if j == 1 and i == 7 else 0), sin(u * 5.5) * 0.12 * u, z - u * 0.1)) for j, z in enumerate((-0.45, 0.0, 0.45))])
for p, q in zip(g, g[1:]):
    for j in (0, 1):
        bm.faces.new((p[j], q[j], q[j + 1], p[j + 1]))
objs.append(join([aus(bm, BLAU), stern(0.26, 0.1, (0.62, 0.0, -0.04), GOLD)], "Fahne"))

# ---- Fernrohr auf Dreibein
q = (-pi / 2, 0, 0)
objs.append(join([dreh([(0.075, -0.4), (0.085, 0.05)], GOLD, 10, rot=q), dreh([(0.11, 0.0), (0.12, 0.5), (0.15, 0.58), (0.15, 0.66)], BLAU, 10, rot=q), dreh([(0.16, 0.5), (0.16, 0.56)], GOLD, 10, rot=q), dreh([(0.05, -0.5), (0.08, -0.4)], EISEN, 8, rot=q)], "Fernrohr"))
r = [rohr([(cos(a) * 0.45, sin(a) * 0.45, 0), (cos(a) * 0.06, sin(a) * 0.06, 1.2)], [0.035, 0.045], WL, 6) for a in (k * tau / 3 for k in range(3))] + [dreh([(0.12, 1.1), (0.1, 1.24)], EISEN, 8)]
objs.append(join(r, "FernrohrBein"))

# ---- Bautafel: Schriftfläche wie vorher (2.8 x 1.65, Mitte z=1.7), Rundholz, Wellendach, Bauhelm und Kelle als Zeichen
r = []
for x in (-1.45, 1.45):
    r += [rohr([(x, 0, 0), (x, 0, 3.0)], [0.14, 0.1], RI, 8), cyl(0.1, 0.04, (x, 0, 3.01), RING, 8), ico(0.24, (x, 0, 0.08), ST, 1, (1.2, 1, 0.6))]
r += [box((3.0, 0.12, 1.85), (0, 0, 1.7), WM, 0.02), box((2.8, 0.03, 1.65), (0, 0.07, 1.7), PAP), box((2.6, 0.12, 0.42), (0, 0.1, 2.66), WL, 0.04)]
bm = bmesh.new(); g = []
for i in range(11):
    u = -1 + i / 5; g.append([bm.verts.new((u * 1.85, y, 3.34 - u * u * 0.34 - abs(y) * 0.3)) for y in (0.42, 0, -0.42)])
for p, q in zip(g, g[1:]):
    for j in (0, 1):
        bm.faces.new((p[j], q[j], q[j + 1], p[j + 1]))
r += [aus(bm, DA), dreh([(0.42, 3.34), (0.4, 3.42), (0.32, 3.46), (0.27, 3.66), (0.12, 3.78)], FARBE[1], 12), box((0.1, 0.62, 0.05), (0, 0, 3.76), WEISS, 0.02)]
objs.append(join(r, "Bautafel"))
for o in objs:
    dreiecke(o)
export(os.path.join(M, "turm.glb"), objs)
if len(sys.argv) > 2 and sys.argv[1] == "bild":
    d = {o.name: o for o in objs}
    for i in range(5): d["Stock%d" % (i + 1)].location = (0, 0, 0.8 + 3.2 * i)
    d["Plattform"].location = (0, 0, 16.8); d["Dach"].location = (0, 0, 17.02); d["Fahne"].location = (0.09, 0, 17.02 + 7.6); d["FernrohrBein"].location = (2.9, 2.9, 17.02); d["Fernrohr"].location = (2.9, 2.9, 18.32); d["Bautafel"].location = (-6.3, 6.0, 0)
    bpy.context.view_layer.update()
    render_icon(os.path.join(sys.argv[2], "turm.png"), objs, 900, cam_dir=(0.6, 1.7, 0.25))
    render_icon(os.path.join(sys.argv[2], "stock.png"), [d["Stock1"]], 500, cam_dir=(0.6, 1.7, 0.35))
    render_icon(os.path.join(sys.argv[2], "tafel.png"), [d["Bautafel"]], 400, cam_dir=(0.6, 1.7, 0.35))
print("OK turm")
