# Update 168 "Neues im Wald": Trampolin-Baum, Sprungpilze, Zettelbaum, Mondblume, Glühwürmchen, Opas Fotorahmen -> models/waldneu.glb
# Baukasten (Farben, stamm, krone, pilz ...) ist der Kopf von art/ecken.py. Vorne = Blender +Y (Godot -Z). Maße der Äste stehen auch in trampolin.gd.
import os
D = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(D, "ecken.py")).read().split("# ================================================================ 1 Schatz")[0])

ASTE = [(20, 7.5), (150, 15.0), (275, 22.5)]   # Winkel, Höhe der Lauffläche
n = neu(1)                               # Trampolin-Baum: dicker Stamm, drei flache Riesenäste
stamm(n, 1.7, 27, 5, wurzeln=9, oben=.62)
krone(n, (0, 0, 29.5), 6.2, 26)
for w, h in ASTE:
    v = P(w, 1).normalized(); q = v.cross(HOCH)
    prof = [(1.0, 1.0, 1.5), (2.6, 1.5, 1.0), (5.0, 1.75, .8), (7.0, 1.55, .55), (7.7, .7, .3)]
    ringe = [[v * r + q * b + HOCH * h, v * r - q * b + HOCH * h, v * r - q * b * .62 + HOCH * (h - t), v * r + q * b * .62 + HOCH * (h - t)] for r, b, t in prof]
    n.loft(ringe, lambda p, hh=h: hell(MOOS if p.z > hh - .02 else RINDE2, random.uniform(.92, 1.1)))
    n.rohr([v * .8 + HOCH * (h - 3.0), v * 2.6 + HOCH * (h - 1.5), v * 4.4 + HOCH * (h - .6)], [.6, .42, .25], 7, bunt(RINDE))
    for sg in (-1, 1):
        n.rohr([v * 6.2 + q * sg * .9 + HOCH * (h - .4), v * 8.4 + q * sg * 1.9 + HOCH * (h + .3)], [.26, .1], 6, bunt(RINDE))
        krone(n, v * 8.9 + q * sg * 2.1 + HOCH * (h + .4), 1.25, 5)
        farn(n, v * 2.3 + q * sg * 1.15 + HOCH * h, .55)
    for i in range(3): pilz(n, v * (3 + i) + q * (1.45 if i % 2 else -1.45) + HOCH * (h - .02), .22, .16, ROSA)
for w in range(10, 360, 36): farn(n, P(w, 3.0), .8, MOOS2)
fertig(n, "TrampBaum")
n = neu(2); n.rohr([(0, 0, -.1), (0, 0, .35), (0, 0, .85)], [.62, .42, .5], 10, bunt(CREME)); n.loft([n.ring((0, 0, .5), .46, 10), n.ring((0, 0, .42), .72, 10)], hell(CREME, .85), False); fertig(n, "TrampStiel")
n = neu(3)                               # Kappe, Ursprung an der Unterkante
n.loft([n.ring((0, 0, .05), .45, 14), n.ring((0, 0, -.02), 1.5, 14)], hell(CREME, .8), False)
PK = lin('e8553f')
n.loft([n.ring((0, 0, -.02), 1.5, 14), n.ring((0, 0, .22), 1.62, 14), n.ring((0, 0, .55), 1.35, 14), n.ring((0, 0, .78), .8, 14), n.ring((0, 0, .85), .3, 14)], lambda p: hell(PK, .8 + .35 * max(0, p.z)))
for w, r, h, g in ((15, .95, .7, .26), (85, 1.1, .62, .2), (140, .7, .78, .24), (205, 1.15, .6, .27), (270, .8, .76, .19), (325, 1.2, .56, .17), (0, 0, .86, .24)): n.klump(P(w, r, h), g, lambda *_: hell(CREME, 1.08), .35, .05)
fertig(n, "TrampKappe")
n = neu(4)                               # Nest auf dem obersten Ast
for i in range(34): a = i * 2.4; r = .5 + .08 * (i % 3); n.rohr([P(math.degrees(a), r, .08 + .05 * (i % 4)), P(math.degrees(a) + 65, r, .13 + .05 * (i % 4))], [.045, .03], 4, bunt((HOLZ, HOLZ2, HELLH)[i % 3]))
n.loft([n.ring((0, 0, .02), .5, 10), n.ring((0, 0, .06), .1, 10)], HOLZ2)
for i in range(3): n.kugel(P(i * 120, .17, .2), .14, 8, 5, lin('bfe3ea'), 0, 1, 1.25)
fertig(n, "TrampNest")

n = neu(10)                              # Zettelbaum: kurzer dicker Stamm, sechs lange Äste, breiter Schirm
stamm(n, 1.15, 5.2, 11, lin('8a5a43'), lin('66402f'), wurzeln=8, oben=.8)
KR, KD = lin('86c04a'), lin('4f8f42')
for i in range(6):
    w = i * 60 + 12
    n.rohr([P(w, .5, 4.3), P(w, 2.4, 5.3), P(w + 6, 4.6, 5.55)], [.5, .3, .14], 7, bunt(lin('7a4e3a')))
    krone(n, P(w + 6, 4.1, 6.1), 1.75, 7, KR, KD, .62)
krone(n, (0, 0, 7.0), 3.1, 16, KR, KD, .7)
for w in range(0, 360, 30): farn(n, P(w + 7, 2.2 + (w % 4) * .2), .5)
fertig(n, "ZettelBaum")
n = neu(11)                              # Pult mit Tinte und leeren Zetteln
for x, y in ((-.42, -.25), (.42, -.25), (-.42, .25), (.42, .25)): stange(n, (x, y, 0), (x * .9, y * .9, .8), .05, HOLZ2)
brett(n, (0, 0, .84), X, (0, 1, -.18), HOCH, (1.1, .72, .07), HOLZ); brett(n, (-.2, .05, .9), (1, .1, 0), (0, 1, -.18), HOCH, (.34, .42, .03), CREME); brett(n, (-.17, .04, .93), (1, -.12, 0), (0, 1, -.18), HOCH, (.32, .4, .02), hell(CREME, 1.05))
n.loft([n.ring((.32, -.05, .87), .09, 8), n.ring((.32, -.05, .99), .08, 8), n.ring((.32, -.05, 1.03), .04, 8)], lin('2f4a7a')); n.blatt((.32, -.05, 1.0), (.25, -.1, 1), .42, .12, CREME, .2, .3, 2)
fertig(n, "ZettelPult")

n = neu(20)                              # Mondblume: Stiel und Kelch
for i in range(9): n.blatt((0, 0, 0), P(i * 40, 1, .35), 1.5, .45, bunt(lin('2f7f73'))(), .25, .9, 3)
n.rohr([(0, 0, 0), (.08, .02, .5), (0, 0, .95)], [.13, .1, .16], 8, lin('3f9a84'))
n.kugel((0, 0, 1.05), .24, 9, 5, glut(lin('fff0a8')), 0, 1, .8)
for i in range(7): stange(n, (0, 0, 1.1), P(i * 51, .24, 1.55), .02, glut(lin('ffe27a')), 4); n.klump(P(i * 51, .24, 1.57), .05, lambda *_: glut(lin('fff6c8')))
fertig(n, "MondHerz")
n = neu(21); C1 = lin('bfa4ff'); n.blatt((0, 0, 0), (0, 1, .35), 1.15, .62, glut(C1), .3, -.5, 4, .2); fertig(n, "MondBlatt")   # ein Blütenblatt, zeigt nach vorn
n = neu(22)                              # Leucht-Spur: drei kleine Pilze
for x, y, h, r in ((0, 0, .26, .13), (.17, .1, .16, .09), (-.12, .15, .19, .08)):
    stange(n, (x, y, 0), (x, y, h), r * .3, glut(lin('8fd8d0')), 5); n.kugel((x, y, h - .02), r, 8, 3, glut(lin('5ff0dc')), .5, 1, .8)
fertig(n, "SpurPilz")

n = neu(30)                              # Glühwürmchen: Kopf vorne, Bauch leuchtet (eigenes Teil)
n.kugel((0, .13, .02), .085, 8, 5, lin('4a3428')); n.kugel((0, 0, .01), .1, 8, 5, lin('6b4630'), 0, 1, .9)
for s in (-1, 1): n.kugel((s * .05, .19, .05), .035, 7, 4, CREME); n.kugel((s * .055, .215, .055), .018, 6, 3, DUNKEL); stange(n, (s * .03, .17, .09), (s * .08, .27, .2), .008, DUNKEL, 4); n.klump((s * .08, .27, .2), .02, lambda *_: WARM)
fertig(n, "WurmKopf")
n = neu(31); n.kugel((0, -.15, 0), .125, 9, 6, glut(lin('e6ff6a')), 0, 1, .95); fertig(n, "WurmBauch")
n = neu(32); n.blatt((0, 0, 0), (1, -.25, .15), .3, .15, lin('dff3ff'), .1, 0, 2, .1); fertig(n, "WurmFluegel")

n = neu(40)                              # Opas Rahmen an zwei Pfosten, Bild kommt im Spiel dazu (Mitte 1.45 hoch, 1.28 x 0.72)
for s in (-1, 1): stange(n, (s * .84, 0, -.1), (s * .84, 0, 2.05), .07, bunt(HOLZ2), 7, .06)
brett(n, (0, 0, 1.45), X, Y, HOCH, (1.6, .06, 1.0), HOLZ2)
for z in (.95, 1.95): brett(n, (0, .04, z), X, Y, HOCH, (1.62, .1, .11), GOLD)
for s in (-1, 1): brett(n, (s * .76, .04, 1.45), X, Y, HOCH, (.11, .1, 1.0), GOLD)
for s in (-1, 1): brett(n, (s * .46, 0, 2.16), (1, 0, -s * .5), Y, HOCH, (1.15, .46, .08), ROT)
fertig(n, "FotoRahmen")
n = neu(41); fels(n, (0, 0, .18), .42, platt=.7); fels(n, (.35, .12, .08), .2); farn(n, (-.35, .15, 0), .45); fertig(n, "FotoStein")

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "waldneu.glb"), list(out.values()))
# Kontrollbild: python art/waldneu.py Ordner
if len(sys.argv) > 1:
    for name in ("TrampBaum", "ZettelBaum", "MondHerz", "TrampKappe", "FotoRahmen"): render_icon(os.path.join(sys.argv[1], name + ".png"), [out[name]], 420, cam_dir=(.55, 1.6, .45))
