# Update 170 Festwiese: Zirkuszelt mit Manege (offen nach vorn, +Y) und die drei Stationen vom Holzfäller-Wettkampf
from kit170 import *
R, W = F["Rot"], F["Weiss"]; RB, WB = mat("ZeltRotInnen", (0.7, 0.22, 0.2)), mat("ZeltWeissInnen", (0.86, 0.82, 0.74)); SAND = mat("Sand", (0.93, 0.8, 0.55)); WARM = mat("Lampe", (1.0, 0.85, 0.45), 0.0, 0.5, (1.0, 0.75, 0.35)); MATSCH = mat("Matsch", (0.36, 0.25, 0.15), 0.0, 0.35)
ZR, ZH = 5.7, 3.0; N = 24
def zp(i, r, z): a = i / N * tau; return Vector((r * cos(a), r * sin(a), z))
def bahn(i, prof, m, dick=0.05):   # ein Stoffstreifen, von außen gesehen, leicht durchhängend
    k = []
    for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
        bm = bmesh.new(); v = [bm.verts.new(p) for p in (zp(i, r0, z0), zp(i + 1, r0, z0), zp(i + 1, r1, z1), zp(i, r1, z1))]; bm.faces.new(v)
        n = (v[1].co - v[0].co).cross(v[3].co - v[0].co).normalized() * dick
        u = [bm.verts.new(p.co - n) for p in v]; bm.faces.new(u[::-1])
        for a in range(4): bm.faces.new((v[a], u[a], u[(a + 1) % 4], v[(a + 1) % 4]))
        k.append(aus_(bm, m))
    return k
from wild_kit import aus as aus_
DP = [(ZR + 0.25, ZH), (4.3, 3.75), (2.9, 4.6), (1.6, 5.6), (0.75, 6.6), (0.1, 7.1)]
k = []
for i in range(N):
    m = R if (i // 2) % 2 else W
    k += bahn(i, DP, m)
    a = (i + 0.5) / N * 360
    if not (48 < a < 132): k += bahn(i, [(ZR + 0.05, 0.02), (ZR, 1.5), (ZR + 0.02, ZH + 0.05)], m)
    c = zp(i + 0.5, ZR + 0.27, ZH - 0.1); k.append(knolle(c, 0.4, 0.4, 0.32, m, 8, 3) if 0 else kugel(c, 0.36, m, 1, 1, 1))
k += [rohr([zp(i, ZR + 0.27, ZH + 0.12) for i in range(N + 1)], 0.07, GOLD, 5)]
P(k, "ZirkusDach")
k = []
for i in (3, 9): k += [rohr([zp(i, ZR + 0.15, 0), zp(i, ZR + 0.15, ZH + 0.4)], 0.12, W, 9)] + [rohr([zp(i, ZR + 0.15, z) + Vector((0.13 * cos(q), 0.13 * sin(q), q * 0.06)) for q in [j / 6 * tau for j in range(7)]], 0.035, R, 4) for z in (0.3, 1.0, 1.7, 2.4)] + [kugel(zp(i, ZR + 0.15, ZH + 0.5), 0.17, GOLD)]
k += [rohr([(x, 0, 0), (x, 0, 5.1)], 0.1, WL, 8) for x in (-3.0, 3.0)] + [dreh([(0.24, 0), (0.24, 0.12), (0.1, 0.2)], WM, 10, loc=(x, 0, 0)) for x in (-3.0, 3.0)]
k += [rohr([(0, 0, 6.9), (0, 0, 8.0)], 0.05, WL, 6), prism([(0, 0), (0.95, -0.22), (0, -0.44)], 0.03, (0, 0.02, 7.95), GOLD, plane='XZ'), kugel((0, 0, 8.05), 0.09, GOLD)]
for (ax, bx) in ((-3.0, 3.0),):
    pts = [Vector((ax + (bx - ax) * j / 14, 0.0, 4.6 - 0.7 * sin(pi * j / 14))) for j in range(15)]
    k += [rohr(pts, 0.018, DUNKEL, 4)] + [kugel(p - Vector((0, 0, 0.1)), 0.085, WARM) for p in pts[1:-1:2]] + [prism([(-0.13, 0), (0.13, 0), (0, -0.26)], 0.015, tuple(p), F[("Gelb", "Blau", "Tuerkis")[j % 3]], plane='XZ') for j, p in enumerate(pts[2:-1:2])]
P(k, "ZirkusMast")
k = [box((4.4, 0.1, 0.85), (0, 0, 0), R, 0.05), box((4.6, 0.07, 1.0), (0, -0.03, 0), GOLD, 0.06)] + [kugel((x, 0.07, s * 0.46), 0.05, WARM) for x in [-2.1 + i * 0.35 for i in range(13)] for s in (-1, 1)] + zwei(lambda s: [stern(0.2, 0.08, (s * 1.9, 0.06, 0), GOLD, (0, 0, 0))])
P(k, "ZirkusSchild")
k = [dreh([(0, 0.05), (2.35, 0.05), (2.4, 0.0)], SAND, 28)]
for i in range(16): k.append(ringstueck(2.35, 2.7, i / 16 * tau, (i + 1) / 16 * tau, 0.0, 0.34, R if i % 2 else W, 2))
k += [kreis(2.52, 0.09, (0, 0, 0.35), GOLD, 32, 5, rot=(pi / 2, 0, 0)), stern(0.95, 0.02, (0, 0, 0.055), F["Rot"], (pi / 2, 0, 0))]
P(k, "Manege")
k = []
for r, z in ((3.45, 0.4), (4.35, 0.78)):
    k += [ringstueck(r - 0.2, r + 0.22, pi * 1.06, pi * 1.94, z - 0.07, z, WL if z < 0.5 else WM, 14)] + [box((0.12, 0.3, z - 0.05), (r * cos(a), r * sin(a), z / 2 - 0.03), WD, 0.01, rot=(0, 0, a + pi / 2)) for a in [pi * (1.08 + 0.84 * i / 6) for i in range(7)]]
P(k, "ZirkusBank")
k = [box((1.3, 0.75, 1.0), (0, 0, 0.5), R, 0.03), box((1.5, 0.95, 0.09), (0, 0.02, 1.04), WL, 0.02)] + [box((0.16, 0.03, 0.9), (x, 0.385, 0.5), W) for x in (-0.48, -0.16, 0.16, 0.48)] + zwei(lambda s: [rohr([(s * 0.62, -0.28, 1.0), (s * 0.62, -0.28, 2.35)], 0.045, W, 7)]) + [box((1.6, 0.16, 0.42), (0, -0.22, 2.3), GOLD, 0.05), box((1.42, 0.05, 0.3), (0, -0.13, 2.3), R, 0.04), box((0.5, 0.35, 0.02), (0.3, 0.2, 1.1), F["Gelb"]), dreh([(0.12, 0), (0.12, 0.2), (0.1, 0.2)], F["Blau"], 10, loc=(-0.4, 0.15, 1.08))]
P(k, "ZirkusKasse")
# Seil: Gestell mit zwei Plattformen, Seil auf 1.7
k = []
for s in (-1, 1):
    x = s * 1.9; k += [rohr([(x, y, 0), (x, y * 0.5, 1.62)], 0.06, WL, 7) for y in (-0.35, 0.35)] + [box((0.75, 0.6, 0.08), (x + s * 0.12, 0, 1.64), WM, 0.02)] + [rohr([(x, -0.3 + 0.05 * i, 0.3 + i * 0.3), (x, 0.3 - 0.05 * i, 0.3 + i * 0.3)], 0.03, W, 5) for i in range(5)] + [kugel((x + s * 0.45, y, 1.72), 0.05, GOLD) for y in (-0.25, 0.25)]
k += [rohr([(-1.9, 0, 1.68), (0, 0, 1.64), (1.9, 0, 1.68)], 0.028, SEIL, 6)]
P(k, "ZirkusSeil")
P([rohr([(-1.1, 0, 0), (1.1, 0, 0)], 0.025, W, 6)] + zwei(lambda s: [kugel((s * 1.1, 0, 0), 0.07, R)]), "ZirkusStange")
k = [dreh([(0.42, 0), (0.42, 0.05), (0.06, 0.1), (0.06, 0.72), (0.44, 0.76), (0.46, 0.82), (0, 0.82)], F["Lila"], 16), kreis(0.46, 0.03, (0, 0, 0.8), GOLD, 18, 5, rot=(pi / 2, 0, 0))] + [stern(0.06, 0.02, (0.44 * cos(a), 0.44 * sin(a), 0.62), GOLD, (0, 0, a - pi / 2)) for a in [i / 6 * tau for i in range(6)]] + [prism([(-0.2, 0), (0.2, 0), (0, -0.32)], 0.02, (0.42 * cos(a), 0.42 * sin(a), 0.78), F["Blau"], plane='XZ') for a in (pi / 2,)]
k += [dreh([(0.42, 0.0), (0.42, 0.03), (0.26, 0.04), (0.29, 0.42), (0.25, 0.42), (0.23, 0.08), (0, 0.08)], DUNKEL, 18, loc=(0, 0, 0.83)), dreh([(0.272, 0.05), (0.276, 0.13)], F["Rot"], 18, loc=(0, 0, 0.83))]
P(k, "ZauberHut")
P([kugel((0, 0, 0), 0.11, R)] + [kreis(0.112, 0.012, (0, 0, 0), W, 14, 4)], "JonglierBall")
P([dreh([(0.0, 0.0), (0.028, 0.0), (0.025, 0.16), (0.07, 0.34), (0.045, 0.46), (0, 0.48)], W, 10), dreh([(0.06, 0.27), (0.072, 0.34), (0.062, 0.38)], R, 10), kugel((0, 0, 0), 0.035, R)], "JonglierKeule")
k = [knolle((0, 0, 0.12), 0.09, 0.15, 0.1, W, 9, 5), kugel((0, 0.13, 0.22), 0.06, W), rohr([(0, 0.18, 0.22), (0, 0.23, 0.21)], [0.02, 0.004], F["Orange"], 5), blatt((0, -0.12, 0.13), (0, -1, 0.2), 0.16, 0.12, W, 0.1, 2)] + zwei(lambda s: [kugel((s * 0.035, 0.17, 0.24), 0.012, PUP), blatt((s * 0.07, 0.02, 0.16), (s, -0.1, 0.4), 0.3, 0.16, W, 0.3, 3)])
P(k, "Taube")
P([rohr([(0, 0, 0), (0, 0, 0.3)], 0.012, LAUB, 5)] + [knolle((0.07 * cos(a), 0.07 * sin(a), 0.32), 0.05, 0.05, 0.03, F[c], 7, 3) for a, c in zip([i / 6 * tau for i in range(6)], ("Rot", "Gelb", "Blau", "Rosa", "Orange", "Lila"))] + [kugel((0, 0, 0.33), 0.04, GOLD)], "ZauberBlume")

# ---------------------------------------------------------------- Wettkampf: Sägebock, Kletterstamm, Balancierstamm über dem Matsch
k = []
for y in (-0.55, 0.55): k += [rohr([(-0.42, y, 0), (0.32, y, 1.05)], 0.06, WL, 7), rohr([(0.42, y, 0), (-0.32, y, 1.05)], 0.06, WL, 7)]
k += [rohr([(0, -0.55, 0.45), (0, 0.55, 0.45)], 0.045, WM, 6), rohr([(0, -0.95, 0.92), (0, 1.25, 0.92)], 0.29, RI, 14), dreh([(0.27, 0), (0, 0.004)], ST, 16, loc=(0, 1.25, 0.92), rot=(-pi / 2, 0, 0)), dreh([(0.27, 0), (0, 0.004)], ST, 16, loc=(0, -0.95, 0.92), rot=(pi / 2, 0, 0))] + [kreis(r, 0.008, (0, 1.256, 0.92), WM, 16, 4) for r in (0.08, 0.15, 0.22)] + [rohr([(0.29 * cos(a), -0.94, 0.92 + 0.29 * sin(a)), (0.3 * cos(a + 0.05), 0.2, 0.92 + 0.3 * sin(a + 0.05)), (0.29 * cos(a), 1.24, 0.92 + 0.29 * sin(a))], 0.022, RID, 4) for a in [i / 9 * tau for i in range(9)]]
k += [knolle((x, y, 0.03), 0.16, 0.2, 0.06, ST, 8, 3) for x, y in ((-0.3, 0.8), (0.25, 1.0), (0.05, 0.6))]
P(k, "WettBock")
k = [box((1.9, 0.02, 0.17), (0, 0, 0), STEIN, 0.0)] + [prism([(-0.05, 0), (0.05, 0), (0, -0.07)], 0.018, (-0.9 + i * 0.1, 0, -0.08), STEIN2, plane='XZ') for i in range(19)] + zwei(lambda s: [rohr([(s * 0.95, 0, -0.05), (s * 0.97, 0, 0.32)], 0.04, F["Rot"], 7)])
P(k, "WettSaege")
P([dreh([(0.29, 0.0), (0.29, 0.13)], RI, 14, rot=(pi / 2, 0, 0)), dreh([(0.27, 0), (0, 0.004)], ST, 14, loc=(0, 0.0, 0), rot=(-pi / 2, 0, 0)), dreh([(0.27, 0), (0, 0.004)], ST, 14, loc=(0, -0.13, 0), rot=(pi / 2, 0, 0))], "WettScheibe")
k = [rohr([(0, 0, -0.1), (0.05, 0, 2.5), (-0.03, 0.02, 5.0), (0, 0, 6.6)], [0.4, 0.32, 0.27, 0.23], RI, 12), dreh([(0.23, 0), (0, 0.02)], ST, 12, loc=(0, 0, 6.6))] + [rohr([(0.39 * cos(a), 0.39 * sin(a), 0.0), (0.05 + 0.31 * cos(a + 0.1), 0.31 * sin(a + 0.1), 2.5), (-0.03 + 0.26 * cos(a), 0.02 + 0.26 * sin(a), 5.0), (0.23 * cos(a), 0.23 * sin(a), 6.5)], 0.03, RID, 4) for a in [i / 8 * tau for i in range(8)]]
k += [dreh([(0.4 - z * 0.025, 0), (0.42 - z * 0.025, 0.06), (0.4 - z * 0.025, 0.12)], F[c], 14, loc=(0.0, 0, z)) for z, c in ((1.5, "Gelb"), (3.0, "Orange"), (4.5, "Rot"))] + [rohr([(0, 0.0, 6.55), (0, 0.55, 6.75), (0, 0.6, 6.55)], 0.035, STEIN2, 6)] + [knolle((0.45 * cos(a), 0.45 * sin(a), 0.02), 0.3, 0.3, 0.12, ERDE, 8, 3) for a in (0.3, 1.8, 3.4, 5.0)]
P(k, "WettMast")
P([dreh([(0.17, 0.0), (0.15, 0.05), (0.1, 0.18), (0.05, 0.25), (0, 0.26)], GOLD, 14), kugel((0, 0, 0.0), 0.04, STEIN2)], "WettGlocke")
k = [knolle((0, 0, 0.0), 1.25, 2.1, 0.07, MATSCH, 18, 3)] + [kugel((1.2 * cos(a), 2.05 * sin(a), 0.03), 0.16, STEIN if i % 2 else STEIN2, 1.2, 1, 0.7) for i, a in enumerate([j / 20 * tau for j in range(20)]) if abs(sin(a)) < 0.97]
k += [rohr([(0, -2.5, 0.72), (0.04, 0, 0.7), (0, 2.5, 0.72)], 0.24, RI, 13), dreh([(0.23, 0), (0, 0.004)], ST, 13, loc=(0, 2.5, 0.72), rot=(-pi / 2, 0, 0)), dreh([(0.23, 0), (0, 0.004)], ST, 13, loc=(0, -2.5, 0.72), rot=(pi / 2, 0, 0))] + [rohr([(0.24 * cos(a), -2.48, 0.72 + 0.24 * sin(a)), (0.04 + 0.245 * cos(a), 0, 0.7 + 0.245 * sin(a)), (0.24 * cos(a), 2.48, 0.72 + 0.24 * sin(a))], 0.02, RID, 4) for a in [j / 8 * tau for j in range(8)]]
for y in (-2.15, 2.15): k += [rohr([(-0.45, y, 0), (0.25, y, 0.62)], 0.07, WL, 7), rohr([(0.45, y, 0), (-0.25, y, 0.62)], 0.07, WL, 7)]
k += [kugel((x, y, 0.07), r, MATSCH) for x, y, r in ((0.6, 0.8, 0.09), (-0.7, -0.5, 0.12), (0.5, -1.1, 0.07), (-0.55, 1.1, 0.08))]
P(k, "WettBalance")
k = zwei(lambda s: pf(s * 1.15, 0, 2.3, 0.08)) + [box((2.2, 0.08, 1.45), (0, 0, 1.4), WL, 0.03), box((2.5, 0.35, 0.1), (0, 0.05, 2.3), WD, 0.03), box((2.36, 0.1, 0.08), (0, 0.03, 2.14), WD, 0.02), box((2.36, 0.1, 0.08), (0, 0.03, 0.66), WD, 0.02)]
P(k, "FestTafel")
fertig("festwiese", {"zelt": [("ZirkusDach", 0, 0, 0), ("ZirkusMast", 0, 0, 0), ("ZirkusSchild", 0, 5.8, 3.6), ("Manege", 0, 0, 0), ("ZirkusBank", 0, 0, 0), ("ZirkusKasse", -3.8, 7, 0), ("ZirkusSeil", 0, -1.4, 0), ("ZauberHut", 1.2, 1, 0.05)],
    "innen": [("Manege", 0, 0, 0), ("ZirkusBank", 0, 0, 0), ("ZirkusSeil", 0, -1.4, 0), ("ZauberHut", 1.2, 1, 0.05), ("ZirkusMast", 0, 0, 0)],
    "klein": [("JonglierBall", 0, 0, .1), ("JonglierKeule", .3, 0, 0), ("Taube", .6, 0, 0), ("ZauberBlume", .9, 0, 0), ("WettGlocke", 1.2, 0, 0)],
    "wett": [("WettBock", -2, 0, 0), ("WettSaege", -2, .85, 1.2), ("WettMast", 0, -1, 0), ("WettGlocke", 0, -.4, 6.3), ("WettBalance", 2.6, 0, 0)], "tafel": [("FestTafel", 0, 0, 0)]})
if "icon" in sys.argv:
    D = {o.name: o for o in parts}; I = os.path.join(M, "..", "icons")
    def ic(n, l):
        z = []
        for t in l:
            o = D[t[0]].copy(); bpy.context.scene.collection.objects.link(o); o.location = t[1:4]; o.rotation_euler = t[4] if len(t) > 4 else (0, 0, 0); z.append(o)
        bpy.context.view_layer.update(); render_icon(os.path.join(I, n + ".png"), z, 128, cam_dir=(0.6, 1.7, 0.5))
        for o in z: bpy.data.objects.remove(o)
    ic("zk_ball", [("JonglierBall", 0, 0, .55), ("JonglierBall", -.3, 0, .25), ("JonglierBall", .3, 0, .25), ("JonglierKeule", 0, 0, -.1, (0, .3, 0))])
    ic("zk_seil", [("ZirkusSeil", 0, 0, 0)]); ic("zk_hut", [("ZauberHut", 0, 0, 0), ("Taube", 0, 0.1, 1.35), ("ZauberBlume", .2, 0, 1.15)])
