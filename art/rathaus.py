# Update 170 Rathaus im Baum: dicker hohler Baum mit runder Tür, Fenstern, Uhr, Balkon (Boden z 3.0, y 1.6..3.0), Glocke; dazu Wahltisch, Tafel, Hut, Kette, Geschenk, Fahne
from kit170 import *
WARM = mat("Lampe", (1.0, 0.85, 0.45), 0.0, 0.5, (1.0, 0.75, 0.35)); LT = mat("TuerRot", (0.75, 0.28, 0.24)); LAUB3 = mat("LeafTief", (0.27, 0.5, 0.22))
RI2 = mat("BarkHell", (0.55, 0.38, 0.24))
def rille(a, z):
    f = 1 + 0.045 * sin(a * 9 + z * 0.7) + 0.03 * sin(a * 4 + 1.3)
    if abs(a - pi / 2) < 0.42 and z < 2.5: return min(f, 1.86 / {0.0: 2.75, 0.35: 2.35, 1.0: 2.0}.get(z, 1.85))   # vor der Tür kein Wurzelfuß
    return f
k = [dreh([(2.75, 0.0), (2.35, 0.35), (2.0, 1.0), (1.85, 2.0), (1.8, 3.2), (1.85, 4.4), (2.1, 5.3), (2.3, 5.9), (0.0, 6.0)], RI, 28, wob=rille)]
for i in range(9):   # Wurzeln, vorn bleibt der Weg zur Tür frei
    a = pi / 2 + 0.62 + i * (tau - 1.24) / 8
    k.append(rohr([(1.7 * cos(a), 1.7 * sin(a), 1.1), (2.4 * cos(a), 2.4 * sin(a), 0.42), (3.1 * cos(a + 0.1), 3.1 * sin(a + 0.1), 0.14), (3.7 * cos(a + 0.16), 3.7 * sin(a + 0.16), 0.0)], [0.5, 0.42, 0.26, 0.08], RI if i % 2 else RI2, 8))
for i in range(6):   # Äste in die Krone
    a = i * tau / 6 + 0.5
    k.append(rohr([(0.9 * cos(a), 0.9 * sin(a), 5.2), (1.9 * cos(a), 1.9 * sin(a), 6.3), (2.7 * cos(a), 2.7 * sin(a), 7.3)], [0.55, 0.4, 0.22], RI, 8))
for i, (x, y, z, r) in enumerate([(0, 0, 8.6, 2.3)] + [(2.45 * cos(i * tau / 7), 2.45 * sin(i * tau / 7), 7.45 + 0.3 * (i % 2), 1.65) for i in range(7)] + [(1.3 * cos(i * tau / 4 + 0.4), 1.3 * sin(i * tau / 4 + 0.4), 9.6, 1.35) for i in range(4)]):
    k.append(dreh([(0, -r * 0.8), (r * 0.62, -r * 0.62), (r, -r * 0.05), (r * 0.78, r * 0.55), (r * 0.35, r * 0.86), (0, r * 0.9)], (LAUB, LAUB2, LAUB3)[i % 3], 14, loc=(x, y, z), wob=lambda a, zz, i=i: 1 + 0.08 * sin(a * 5 + i) + 0.05 * sin(a * 3 + zz * 2)))
# Tür mit Bogen, Bullauge, Stufe
V = 1.98
k += [box((1.16, 0.5, 1.5), (0, V - 0.15, 0.95), LT, 0.02), dreh([(0.58, -0.25), (0.58, 0.25), (0, 0.25)], LT, 20, loc=(0, V - 0.15, 1.7), rot=(-pi / 2, 0, 0)), kreis(0.2, 0.045, (0, V + 0.11, 1.62), GOLD, 16, 6), kugel((0, V + 0.09, 1.62), 0.19, WARM, 1, 0.2, 1), kugel((0.4, V + 0.17, 1.0), 0.06, GOLD), box((1.7, 0.75, 0.2), (0, V + 0.35, 0.1), STEIN, 0.04)]
k += [box((0.035, 0.04, 1.3), (x, V + 0.11, 0.88), WD) for x in (-0.29, 0.0, 0.29)] + [box((0.8, 0.05, 0.08), (-0.1, V + 0.12, z), GOLD, 0.01) for z in (0.5, 1.25)]
k += [rohr([(0.68, V + 0.06, 0.2), (0.68, V + 0.06, 1.7)] + [(0.68 * cos(a), V + 0.06, 1.7 + 0.68 * sin(a)) for a in [i / 10 * pi for i in range(1, 10)]] + [(-0.68, V + 0.06, 1.7), (-0.68, V + 0.06, 0.2)], 0.1, WL, 7)]
# Fenster rund um den Stamm, je mit Kreuz, Blumenkasten
def fenster(a, z, r):
    n = Vector((cos(a), sin(a), 0)); o = n * 1.9 + Vector((0, 0, z)); d = a - pi / 2
    q = [dreh([(r, -0.2), (r, 0.03), (0, 0.03)], WARM, 16, loc=tuple(o), rot=(-pi / 2, 0, d)), kreis(r + 0.03, 0.07, tuple(o + n * 0.06), WL, 18, 6, rot=(0, 0, d))]
    q += [box((2 * r, 0.05, 0.05), tuple(o + n * 0.07), WL, 0.01, rot=(0, 0, d)), box((0.05, 0.05, 2 * r), tuple(o + n * 0.07), WL, 0.01, rot=(0, 0, d))]
    t = Vector((-n.y, n.x, 0)); b = o + n * 0.16 - Vector((0, 0, r + 0.2)); q.append(box((2 * r + 0.1, 0.26, 0.2), tuple(b), WM, 0.02, rot=(0, 0, d)))
    for i in range(5): p = b + t * (i - 2) * r * 0.42; q += [kugel(tuple(p + n * 0.04 + Vector((0, 0, 0.17))), 0.09, F[("Rot", "Gelb", "Rosa")[i % 3]], 1, 1, 0.8), kugel(tuple(p + Vector((0, 0, 0.11))), 0.1, LAUB2, 1, 1, 0.6)]
    return q
for a, z, r in ((pi / 2 + 1.05, 1.75, 0.36), (pi / 2 - 1.05, 1.75, 0.36), (pi / 2 + 1.35, 3.9, 0.32), (pi / 2 - 1.35, 3.9, 0.32), (-pi / 2, 2.6, 0.4)): k += fenster(a, z, r)
# Balkon: Tür dahinter, Boden, Geländer mit Girlande
k += [dreh([(0.5, -0.4), (0.5, 0.05), (0, 0.05)], DUNKEL, 18, loc=(0, 1.86, 3.95), rot=(-pi / 2, 0, 0)), box((1.0, 0.45, 0.95), (0, 1.69, 3.5), DUNKEL), rohr([(0.56, 1.95, 3.05), (0.56, 1.95, 3.95)] + [(0.56 * cos(a), 1.95, 3.95 + 0.56 * sin(a)) for a in [i / 8 * pi for i in range(1, 8)]] + [(-0.56, 1.95, 3.95), (-0.56, 1.95, 3.05)], 0.08, WL, 7)]
k += [box((0.31, 1.75, 0.12), (-1.24 + i * 0.31, 2.2, 2.94), WL if i % 2 else WM, 0.015) for i in range(9)] + zwei(lambda s: [rohr([(s * 1.1, 1.75, 2.0), (s * 1.1, 2.85, 2.86)], 0.1, WD, 7)])
G = [(-1.32, 1.75), (-1.32, 3.0), (0.0, 3.0), (1.32, 3.0), (1.32, 1.75)]
k += [rohr([(x, y, 2.9), (x, y, 3.78)], 0.06, WD, 7) for x, y in G[1:4]] + [kugel((x, y, 3.84), 0.09, GOLD) for x, y in G[1:4]] + [rohr([(x, y, 3.7) for x, y in G], 0.055, WD, 7)]
k += [rohr([(x, 3.0, 3.0), (x, 3.0, 3.7)], 0.028, WL, 5) for x in [i * 0.22 - 1.1 for i in range(11)] if abs(x) > 0.1] + zwei(lambda s: [rohr([(s * 1.32, y, 3.0), (s * 1.32, y, 3.7)], 0.028, WL, 5) for y in (2.1, 2.4, 2.7)])
for s in (-1, 1):
    pts = [(s * (0.06 + 1.2 * t), 3.09, 3.62 - 0.26 * sin(pi * t)) for t in [i / 6 for i in range(7)]]; k.append(rohr(pts, 0.018, SEIL, 4))
    k += [prism([(-0.1, 0), (0.1, 0), (0, -0.2)], 0.02, (p[0], 3.1, p[2]), F[("Rot", "Gelb", "Blau", "Gruen", "Rosa")[i]], plane='XZ') for i, p in enumerate(pts[1:6])]
# Uhr über dem Balkon, Glocke am Ast
k += [dreh([(0.62, -0.3), (0.62, 0.08), (0.52, 0.12), (0, 0.12)], WL, 24, loc=(0, 1.95, 5.25), rot=(-pi / 2, 0, 0)), dreh([(0.5, 0), (0, 0.01)], F["Weiss"], 24, loc=(0, 2.08, 5.25), rot=(-pi / 2, 0, 0))] + [kugel((0.4 * sin(i * tau / 12), 2.1, 5.25 + 0.4 * cos(i * tau / 12)), 0.045 if i % 3 == 0 else 0.028, WD, 1, 0.4, 1) for i in range(12)]
P(k, "RathausBaum")
for n, l, r in (("ZeigerL", 0.36, 0.028), ("ZeigerK", 0.24, 0.04)): P([rohr([(0, 0, -0.06), (0, 0, l)], [r, r * 0.6], WD, 6), kugel((0, 0, 0), 0.05, GOLD, 1, 0.5, 1)], n)
# Fahnen (Ursprung am Mast) und Mast
P([rohr([(0, 0, 0), (0, 0, 3.2)], [0.06, 0.045], WL, 8), kugel((0, 0, 3.26), 0.09, GOLD), dreh([(0.3, 0), (0.3, 0.1), (0, 0.14)], STEIN, 12)], "RhMast")
P([box((1.1, 0.02, 0.22), (0.58, 0, z), F[c], 0.005) for z, c in ((0.33, "Gruen"), (0.11, "Weiss"), (-0.11, "Gelb"))] + [kugel((0.58, 0, 0.11), 0.14, F["Rot"], 1, 0.12, 1)], "RhFahne")
# Wahltisch mit Urne (Schlitz oben), Stift
P([box((1.5, 0.7, 0.07), (0, 0, 0.82), WL, 0.02)] + [rohr([(x, y, 0), (x * 0.95, y * 0.9, 0.8)], 0.05, WD, 6) for x in (-0.65, 0.65) for y in (-0.26, 0.26)] + [box((1.3, 0.02, 0.5), (0, 0.33, 0.56), F["Blau"], 0.01), box((0.5, 0.42, 0.45), (-0.2, 0, 1.08), WM, 0.03), box((0.54, 0.46, 0.06), (-0.2, 0, 1.32), WD, 0.02), box((0.28, 0.06, 0.02), (-0.2, 0, 1.355), DUNKEL), box((0.3, 0.02, 0.22), (-0.2, 0.215, 1.1), F["Weiss"], 0.005), kugel((-0.2, 0.22, 1.1), 0.06, F["Rot"], 1, 0.3, 1)] + [box((0.2, 0.27, 0.01), (0.4 + i * 0.02, 0.02 * i, 0.862 + i * 0.012), F["Weiss"], rot=(0, 0, i * 0.2)) for i in range(4)] + [rohr([(0.62, 0.15, 0.89), (0.52, -0.12, 0.89)], 0.015, F["Gelb"], 6)], "WahlTisch")
# Tafel mit drei Plakatrahmen, Dach
P(zwei(lambda s: pf(s * 1.35, 0, 2.0, 0.08)) + [box((2.75, 0.08, 1.25), (0, 0, 1.2), WM, 0.02)] + [box((0.8, 0.03, 1.0), (x, 0.05, 1.2), F[c], 0.01) for x, c in ((-0.87, "Gelb"), (0, "Tuerkis"), (0.87, "Rosa"))] + [box((0.66, 0.03, 0.62), (x, 0.065, 1.33), F["Weiss"], 0.01) for x in (-0.87, 0, 0.87)] + [box((3.1, 0.36, 0.06), (0, s * 0.15, 2.0), LT, 0.02, rot=(-s * 0.5, 0, 0)) for s in (-1, 1)], "WahlTafel")
# Hut und Kette des Bürgermeisters (Hut: Ursprung am Hutrand, Kette: Ring um den Hals, Ursprung Halsmitte, Radius 0.2)
P([dreh([(0.0, 0.0), (0.24, 0.0), (0.25, 0.025), (0.15, 0.04), (0.14, 0.1), (0.155, 0.3), (0, 0.31)], DUNKEL, 18), dreh([(0.146, 0.05), (0.15, 0.1), (0.14, 0.11)], F["Rot"], 18), kugel((0, 0.15, 0.09), 0.03, GOLD)], "BmHut")
P([kugel((0.2 * cos(a), 0.2 * sin(a), 0.05 - 0.1 * max(0, sin(a))), 0.032, GOLD, 1, 1, 1) for a in [i * tau / 16 for i in range(16)]] + [dreh([(0.075, -0.012), (0.075, 0.012), (0.05, 0.02), (0, 0.02)], GOLD, 14, loc=(0, 0.23, -0.12), rot=(-pi / 2, 0, 0)), kugel((0, 0.25, -0.12), 0.03, F["Rot"], 1, 0.5, 1)], "BmKette")
P([box((0.5, 0.5, 0.36), (0, 0, 0.18), F["Tuerkis"], 0.02), box((0.56, 0.56, 0.1), (0, 0, 0.4), F["Weiss"], 0.02), box((0.1, 0.52, 0.42), (0, 0, 0.21), F["Rot"]), box((0.1, 0.57, 0.012), (0, 0, 0.455), F["Rot"]), kugel((-0.09, 0, 0.5), 0.09, F["Rot"], 1.2, 0.5, 0.7), kugel((0.09, 0, 0.5), 0.09, F["Rot"], 1.2, 0.5, 0.7), kugel((0, 0, 0.49), 0.045, F["Gelb"])], "RhGeschenk")
fertig("rathaus", {"b": [("RathausBaum", 0, 0, 0), ("ZeigerL", 0, 2.12, 5.25), ("ZeigerK", 0, 2.12, 5.25, 0)], "t": [("WahlTisch", -1.3, 0, 0), ("WahlTafel", 1.6, 0, 0)], "k": [("BmHut", 0, 0, .5), ("BmKette", 0, 0, .1), ("RhGeschenk", 1, 0, 0)], "f": [("RhMast", 0, 0, 0), ("RhFahne", 0, 0, 2.8)]})
if "icon" in sys.argv:
    render_icon(os.path.join(M, "..", "icons", "rh_baum.png"), [o for o in parts if o.name == "RathausBaum"], 128, cam_dir=(0.5, 1.7, 0.35))
    vor = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(M, "campdeko.glb"))
    neu = {o.name.split(".")[0]: o for o in bpy.data.objects if o not in vor}
    neu["HuhnWeissKopf"].location = neu["HuhnWeissKopf"].location + Vector((0, 0.13, 0.38))
    bpy.context.view_layer.update(); render_icon(os.path.join(M, "..", "icons", "rh_huhn.png"), [neu["HuhnWeiss"], neu["HuhnWeissKopf"]], 128, cam_dir=(1.2, 1.4, 0.35))
