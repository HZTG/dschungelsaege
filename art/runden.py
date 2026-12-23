# Update 181: Neue Runde nach dem Mega-Baum. Sechs große Dinge, drei kleine Geschichten und der Runden-Pfahl -> models/runden.glb, icons/eck_<art>.png
# Gleicher Netz-Baukasten wie art/ecken.py. Blender: vorne +Y (Godot -Z). Maße stehen auch in runde_gross.gd, runde_story.gd, runde_pfahl.gd.
# Aufruf: python art/runden.py [--nurmodell] [--vorschau Ordner]
import os
_kopf = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "ecken.py")).read().split("# ================================================================ 1 Schatz")[0]
exec(_kopf)
U = lambda *a: random.uniform(*a)
WEISS = lin('f2ede0'); SCHWARZ = lin('1f1a1c'); GWARM = glut(lin('ffd27a')); GTUERK = glut(lin('5ff0d0')); GROT = glut(lin('ff7a4a'))
FELL = lin('8a5a36'); FELL2 = lin('5f3b25'); HAUT = lin('e8b48a'); STROH = lin('d9b45e'); ORANGE = lin('e8893a'); GRAU = lin('9aa0a8')
def scheibe(n, m, r, k, col, achse=HOCH, r2=0):
    a = Vector(achse).normalized(); n.loft([n.ring(m, r, k, 0, a), n.ring(Vector(m) + a * .002, max(r2, .01), k, 0, a)], col, False)
def ringe(n, m, r, k, achse=HOCH):          # Baumscheibe mit Jahresringen
    a = Vector(achse).normalized()
    for x, y, c in ((1.0, .8, HELLH), (.8, .74, RING), (.74, .5, HELLH), (.5, .44, RING), (.44, .02, HELLH)): n.loft([n.ring(m, r * x, k, 0, a), n.ring(Vector(m) + a * .002, r * y, k, 0, a)], c, False)
def holz(n, a, b, r, col=RINDE, k=8, enden=True):   # Rundholz mit hellen Schnittflächen
    a = Vector(a); b = Vector(b); n.rohr([a, b], [r, r], k, bunt(col), False); d = (b - a).normalized()
    if enden: ringe(n, b, r, k, d); ringe(n, a, r, k, -d)
def auge(n, m, r, vor=Y):                    # großes Comic-Auge, schaut nach vor
    m = Vector(m); v = Vector(vor).normalized(); n.kugel(m, r, 9, 5, WEISS); n.kugel(m + v * r * .62, r * .55, 8, 4, SCHWARZ); n.kugel(m + v * r * 1.05 + HOCH * r * .22, r * .16, 5, 3, WEISS)
def reif(n, m, r, h, col, k=14): n.loft([n.ring(m, r, k), n.ring(Vector(m) + HOCH * h, r, k)], col, False)
def zapfen(n, m, r, h, c1=lin('9a6a3c'), c2=lin('6e4527')):   # Kiefernzapfen aus Schuppen-Reihen, Spitze unten
    m = Vector(m); rr = lambda t: r * (math.sin(min(1, t * 1.12) * math.pi * .86 + .18)) ** .8
    n.loft([n.ring(m + HOCH * h * t, max(.02, rr(t) * .8), 9) for t in (0, .15, .35, .55, .75, .92, 1.0)], c2)
    for j in range(7):
        t = .08 + j * .135
        for i in range(8):
            w = i * 45 + (22 if j % 2 else 0); p = m + P(w, rr(t) * .72, h * t); q = m + P(w, rr(t) * 1.12, h * (t + .1)); s = P(w + 90, rr(t) * .36)
            n.tri(p - s, p + s, q, hell(c1, U(.9, 1.15))); n.tri(q, p + s, m + P(w, rr(t) * .7, h * (t + .15)), hell(c1, .8)); n.tri(p - s, q, m + P(w, rr(t) * .7, h * (t + .15)), hell(c1, .92))
def eichel(n, m, r, h, kappe=.32):           # Eichel, Hut unten (Spitze oben) wenn h > 0
    m = Vector(m); n.loft([n.ring(m + HOCH * h * t, r * f, 12) for t, f in ((0, .9), (.2, 1.0), (.5, .95), (.75, .72), (.92, .35), (1.0, .06))], bunt(lin('c98a3e'), .94, 1.06))
    n.loft([n.ring(m + HOCH * h * t, r * f, 12) for t, f in ((-.2, .2), (-.12, .8), (0, 1.12), (.12, 1.1))], bunt(FELL2, .8, 1.2), False)


# ================================================================ 1 Riesen-Kuckucksuhr
n = neu(1); stamm(n, 1.75, 5.4, 11, wurzeln=9, seiten=16, oben=.86)
n.v = [v + Vector((0, -1.0, 0)) for v in n.v]
for i in range(9): z = 5.3 + i * .48; [brett(n, (sx * (2.42 + .03 * (i % 2)), -.1, z + .24), Y, X, HOCH, (3.5, .22, .46), hell(HOLZ if i % 2 else HOLZ2, U(.88, 1.1))) for sx in (-1, 1)]; brett(n, (0, -1.72, z + .24), X, Y, HOCH, (4.8, .2, .46), hell(HOLZ2, U(.85, 1.05)))
for i in range(12):                      # Vorderwand aus stehenden Brettern
    x = -2.2 + i * .4; brett(n, (x, 1.55, 7.35), X, Y, HOCH, (.385, .16, 4.2), hell(HOLZ if i % 3 else lin('b9854a'), U(.88, 1.1)))
brett(n, (0, -.1, 5.25), X, Y, HOCH, (5.3, 3.8, .22), HOLZ2)
for i in range(5): h = 1.9 - i * .4; brett(n, (0, 1.55, 9.6 + i * .4), X, Y, HOCH, (h * 2.45, .16, .39), hell(lin('b9854a') if i % 2 else HOLZ, U(.92, 1.06))); brett(n, (0, -1.7, 9.6 + i * .4), X, Y, HOCH, (h * 2.45, .16, .39), HOLZ2)
for sx in (-1, 1):                       # Dach aus Schindeln
    ab = Vector((sx * 2.55, 0, -2.0)).normalized(); no = Vector((sx * 2.0, 0, 2.55)).normalized()
    for j in range(7):
        for i in range(8): brett(n, Vector((0, 0, 12.0)) + ab * (.3 + j * .52) + Y * (-2.05 + i * .59) + no * (.04 * (j % 2)), ab, Y, no, (.6, .56, .14), hell(lin('a8483a') if (i * 3 + j) % 4 else lin('c45f44'), U(.86, 1.12)))
holz(n, (0, -2.45, 12.1), (0, 2.3, 12.1), .2, HOLZ2)
for sx in (-1, 1): brett(n, (sx * 1.38, 2.32, 11.0), (sx * 2.55, 0, -2.0), Y, (sx * 2.0, 0, 2.55), (3.6, .16, .42), HELLH)
for i in range(11):                      # geschnitztes Laub oben und an der Seite
    w = -75 + i * 15; n.blatt((0, 2.42, 11.6), (math.sin(math.radians(w)), .25, math.cos(math.radians(w))), 1.35 - abs(w) * .004, .5, hell(LAUB if i % 2 else LAUB2, U(.9, 1.15)), .3, .3, 2)
eichel(n, (0, 2.5, 11.45), .28, .7)
for sx in (-1, 1):
    for j in range(5): n.blatt((sx * 2.35, 1.75, 9.0 - j * .7), (sx * .5, .35, .9 if j % 2 else -.3), .9, .36, hell(LAUB if j % 2 else LAUB2, U(.9, 1.1)), .3, .5, 2)
scheibe(n, (0, 1.65, 7.0), 1.5, 24, HOLZ2, Y); n.loft([n.ring((0, 1.63, 7.0), 1.52, 24, 0, Y), n.ring((0, 1.86, 7.0), 1.5, 24, 0, Y), n.ring((0, 1.86, 7.0), 1.28, 24, 0, Y), n.ring((0, 1.72, 7.0), 1.27, 24, 0, Y), n.ring((0, 1.72, 7.0), .01, 24, 0, Y)], lambda p: HELLH if (Vector((p.x, 0, p.z - 7.0)).length > 1.24) else CREME, False)
for i in range(12): a = i * 30; q = Vector((math.sin(math.radians(a)) * 1.03, 1.77, 7.0 + math.cos(math.radians(a)) * 1.03)); brett(n, q, (math.cos(math.radians(a)), 0, -math.sin(math.radians(a))), Y, (math.sin(math.radians(a)), 0, math.cos(math.radians(a))), (.11 if i % 3 else .17, .08, .22 if i % 3 else .34), HOLZ2 if i % 3 else ROT)
brett(n, (0, 1.64, 9.45), X, Y, HOCH, (1.26, .06, 1.24), DUNKEL)             # Kuckucksloch
for sx in (-1, 1): brett(n, (sx * .72, 1.7, 9.45), X, Y, HOCH, (.14, .2, 1.4), HELLH)
brett(n, (0, 1.72, 10.16), X, Y, HOCH, (1.6, .24, .16), HELLH); brett(n, (0, 1.95, 8.76), X, Y, HOCH, (1.7, .8, .12), HELLH)
brett(n, (0, 2.1, 5.36), X, Y, HOCH, (4.9, 1.5, .16), HELLH)                  # Bühne für die beiden Holzfäller
for i in range(9): x = -2.3 + i * .575; stange(n, (x, 2.78, 5.4), (x, 2.78, 5.95), .05, HOLZ2, 5)
brett(n, (0, 2.78, 5.98), X, Y, HOCH, (4.9, .14, .1), HOLZ)
for w in range(0, 360, 26): m = P(w, 3.6 + .5 * math.sin(w)); m.y -= .7; (farn(n, m, .7) if w % 52 else fels(n, m, U(.3, .5)))
fertig(n, "UhrHaus")
n = neu(2); brett(n, (0, 0, -1.4), X, Y, HOCH, (.16, .1, 2.9), HELLH); n.loft([n.ring((0, -.1, -3.0), .6, 18, 0, Y), n.ring((0, .1, -3.0), .6, 18, 0, Y)], GOLD); ringe(n, (0, .105, -3.0), .5, 18, Y); scheibe(n, (0, -.1, -3.0), .6, 18, GOLD, -Y); fertig(n, "UhrPendel")
n = neu(3); zapfen(n, (0, 0, -.55), .46, 1.25); [n.kugel((0, 0, .8 + i * .22), .075, 6, 3, EISEN) for i in range(26)]; fertig(n, "UhrZapfen")
for nm, l, br in (("UhrZeigerS", .66, .2), ("UhrZeigerM", 1.0, .14)):
    n = neu(4); brett(n, (0, .03, l * .42), X, Y, HOCH, (br, .05, l * .84), HOLZ2); n.tri((-br * 1.1, .055, l * .72), (br * 1.1, .055, l * .72), (0, .055, l), ROT); n.tri((br * 1.1, .055, l * .72), (-br * 1.1, .055, l * .72), (0, .055, l), ROT); n.kugel((0, .06, 0), .1, 7, 4, GOLD); fertig(n, nm)
for sg, nm in ((1, "UhrTuerL"), (-1, "UhrTuerR")):
    n = neu(5); brett(n, (sg * .31, 0, 0), X, Y, HOCH, (.6, .08, 1.2), ROT); brett(n, (sg * .31, .05, 0), X, Y, HOCH, (.36, .05, .8), GOLD); n.kugel((sg * .5, .1, 0), .05, 6, 3, HOLZ2); fertig(n, nm)
n = neu(6); n.klump((0, 0, 0), .5, lambda nn, p: BLAU if nn.z > -.2 else CREME, .9, .03); n.klump((0, .3, .52), .38, bunt(BLAU), 1, .03)   # Kuckuck, schaut nach vorn
for sg in (-1, 1): auge(n, (sg * .17, .58, .64), .13); brett(n, (sg * .48, -.05, .05), (0, 1, -.3), HOCH, X, (.7, .36, .08), hell(BLAU, .8))
n.loft([n.ring((0, .6, .47), .12, 6, 0, Y), n.ring((0, .95, .45), .01, 6, 0, Y)], ORANGE); [n.blatt((0, .15, .85), (q * .4, -.4, 1), .4, .14, ROT, .3, .5, 2) for q in (-1, 0, 1)]
brett(n, (0, -.75, 0), X, Y, HOCH, (.5, .7, .07), hell(BLAU, .8)); brett(n, (0, -1.2, -.35), Y, X, HOCH, (2.2, .14, .14), HOLZ2); fertig(n, "UhrKuckuck")
def maennchen(n, x, sg, hemd):
    for q in (-1, 1): stange(n, (x + q * .11, 0, 0), (x + q * .11, 0, .42), .09, lin('3f5f9a'))
    n.loft([n.ring((x, 0, .4), .24, 8), n.ring((x, 0, .75), .26, 8), n.ring((x, 0, 1.0), .18, 8)], hemd); n.klump((x, 0, 1.2), .2, HAUT, 1, .02); n.klump((x + sg * .06, 0, 1.08), .17, bunt(FELL), .8, .1); n.loft([n.ring((x, 0, 1.28), .24, 8), n.ring((x, 0, 1.34), .22, 8), n.ring((x, 0, 1.52), .1, 8)], ROT)
    for q in (-1, 1): n.rohr([(x, q * .2, .92), (x + sg * .3, q * .16, .72), (x + sg * .52, q * .05, .74)], [.07, .06, .06], 5, hemd)
n = neu(7); maennchen(n, -1.05, 1, lin('c8503c')); maennchen(n, 1.05, -1, lin('4f8f4a')); fertig(n, "UhrPaar")
n = neu(8); brett(n, (0, 0, .76), X, Y, HOCH, (1.25, .03, .2), GRAU); [n.tri((-.6 + i * .1, .02, .66), (-.5 + i * .1, .02, .66), (-.55 + i * .1, .02, .56), GRAU) or n.tri((-.5 + i * .1, .02, .66), (-.6 + i * .1, .02, .66), (-.55 + i * .1, .02, .56), GRAU) for i in range(12)]; [stange(n, (q * .64, 0, .66), (q * .64, 0, .95), .05, HELLH, 5) for q in (-1, 1)]; fertig(n, "UhrSaege")
n = neu(9); holz(n, (0, -.7, .36), (0, .7, .36), .25); [stange(n, (q * .3, w, 0), (-q * .2, w, .3), .05, HOLZ2, 5) for q in (-1, 1) for w in (-.4, .4)]; fertig(n, "UhrStamm")

# ================================================================ 2 Riesenrad aus Rundholz: Achse 6.5 m, Rad 4.7 m, sechs Gondeln
RAD_H, RAD_R = 6.5, 4.7
n = neu(20)
for y in (-1.55, 1.55):
    for sx in (-1, 1): holz(n, (sx * 2.7, y * 1.15, 0), (sx * .18, y, RAD_H + .5), .22)
    holz(n, (-1.95, y * 1.1, 2.5), (1.95, y * 1.1, 2.5), .15, HOLZ2); reif(n, (0, y, RAD_H - .35), .42, .7, SEIL, 8)
holz(n, (0, -2.0, RAD_H), (0, 2.0, RAD_H), .24, HOLZ2)
for sx in (-1, 1): holz(n, (sx * 2.7, -1.8, .3), (sx * 2.7, 1.8, .3), .17, HOLZ2)
for i in range(9): brett(n, (-1.2 + i * .3, 2.05, .09), X, Y, HOCH, (.28, 1.1, .1), hell(HELLH, U(.85, 1.08)))   # Steg zum Einsteigen
kiste(n, (4.0, 2.6, .55), (.55, .55, 1.1), HOLZ2); holz(n, (4.0, 2.6, 1.0), (4.0, 2.6, 1.55), .16)
for w in (30, 75, 105, 160, 200, 250, 290, 330): farn(n, P(w, 6.2), .7)
fertig(n, "RadGestell")
n = neu(21)
for y in (-1.12, 1.12):
    pk = [Vector((math.sin(i * TAU / 12) * RAD_R, y, math.cos(i * TAU / 12) * RAD_R)) for i in range(12)]
    for i in range(12): stange(n, pk[i], pk[(i + 1) % 12], .11, hell(HOLZ if i % 2 else HELLH, 1.0), 6); stange(n, pk[i] * .55 + Y * y * .45, pk[(i + 1) % 12] * .55 + Y * y * .45, .06, SEIL, 5)
    for i in range(6): stange(n, (0, y, 0), pk[i * 2], .12, (RINDE, HOLZ2)[i % 2], 6)
    n.loft([n.ring((0, y - .1, 0), .62, 12, 0, Y), n.ring((0, y + .1, 0), .62, 12, 0, Y)], HOLZ); ringe(n, (0, y + .11 * (1 if y > 0 else -1), 0), .6, 12, Y if y > 0 else -Y)
for i in range(6): a = i * TAU / 6; q = Vector((math.sin(a) * RAD_R, 0, math.cos(a) * RAD_R)); [stange(n, q + Y * s * .76, q + Y * s * 1.25, .1, EISEN) for s in (-1, 1)]; [n.kugel(q * 1.03 + Y * s * 1.25, .16, 7, 4, (GWARM, GROT, GTUERK)[i % 3]) for s in (-1, 1)]
fertig(n, "RadRad")
for k, c in enumerate((ROT, BLAU, GOLD)):    # Gondel hängt an ihrem Ursprung, Boden bei -1.75
    n = neu(22 + k); r = .78
    n.loft([n.ring((0, 0, -1.75), r * .86, 12), n.ring((0, 0, -1.4), r, 12), n.ring((0, 0, -.95), r * .98, 12)], lambda p: c if int(math.atan2(p.x, p.y) / TAU * 12 + 12) % 2 else CREME, False, True)
    n.loft([n.ring((0, 0, -.95), r * .9, 12), n.ring((0, 0, -1.4), r * .92, 12), n.ring((0, 0, -1.7), r * .8, 12)], HOLZ2, False); scheibe(n, (0, 0, -1.7), r * .84, 12, HOLZ)
    for z in (-1.5, -1.02): reif(n, (0, 0, z), r * 1.02, .07, EISEN, 12)
    for w in (0, 180): stange(n, P(w, r * .94, -1.2), P(w, r * 1.0, .02), .05, HOLZ2, 5); stange(n, P(w, r * 1.0, 0), P(w, r * .7, .82), .05, HOLZ2, 5)
    n.loft([n.ring((0, 0, .72), 1.0, 12), n.ring((0, 0, .95), .55, 12), n.ring((0, 0, 1.15), .03, 12)], lambda p: c if int(math.atan2(p.x, p.y) / TAU * 12 + 12) % 2 else CREME); scheibe(n, (0, 0, .72), 1.0, 12, hell(c, .7), -HOCH); fertig(n, "RadGondel%d" % k)
n = neu(25); holz(n, (0, 0, 0), (0, .35, 0), .09, HOLZ2); brett(n, (.27, .38, 0), X, Y, HOCH, (.7, .08, .14), HOLZ); holz(n, (.56, .38, 0), (.56, .72, 0), .07, HELLH); fertig(n, "RadKurbel")

# ================================================================ 3 Baum-Rakete: Stamm mit Wurzelflossen, Eichel als Spitze
n = neu(30)
n.loft([n.ring((0, 0, 0), 2.5, 16), n.ring((0, 0, .42), 2.35, 16), n.ring((0, 0, .42), 1.0, 16), n.ring((0, 0, .1), .9, 16), n.ring((0, 0, .1), .01, 16)], lambda p: DUNKEL if p.length < 1.02 else (STEIN if int(math.atan2(p.x, p.y) * 5) % 2 else STEIN2), False)
for z in range(18): stange(n, (-2.9, -1.2, .45 * z), (-2.0, -1.2, .45 * z), .055, HELLH, 5)        # Leiter-Turm links hinten
for x, y in ((-2.95, -1.25), (-1.95, -1.25), (-2.95, -2.1), (-1.95, -2.1)): holz(n, (x, y, 0), (x, y, 8.2), .1, HOLZ2, 6)
for z in (2.6, 5.2, 7.9): brett(n, (-2.45, -1.68, z), X, Y, HOCH, (1.3, 1.1, .1), HELLH)
brett(n, (-1.9, -.95, 5.2), (1, .75, 0), (-.75, 1, 0), HOCH, (1.3, .5, .1), HELLH)
stange(n, (-2.45, -1.7, 8.2), (-2.45, -1.7, 9.3), .05, HOLZ2); n.tri((-2.45, -1.7, 9.3), (-2.45, -1.7, 8.8), (-1.7, -1.7, 9.05), ROT); n.tri((-2.45, -1.7, 8.8), (-2.45, -1.7, 9.3), (-1.7, -1.7, 9.05), ROT)
n.loft([n.ring((3.1, 1.9, 0), .75, 10), n.ring((3.1, 1.9, 1.0), .7, 10), n.ring((3.1, 1.9, 1.5), .38, 10), n.ring((3.1, 1.9, 2.3), .2, 10)], lambda p: STEIN if int(p.z * 3 + math.atan2(p.x - 3.1, p.y - 1.9) * 2) % 2 else STEIN2, False)   # Ofen
brett(n, (3.1, 2.62, .55), X, Y, HOCH, (.7, .1, .6), DUNKEL); [n.klump((3.1 + x, 2.6, .36), .13, GROT, .8) for x in (-.18, .02, .2)]; n.rohr([(2.5, 1.6, .5), (1.7, 1.1, .2), (.8, .5, .25)], [.17, .17, .17], 7, EISEN)
for i in range(3): holz(n, (4.2 + .0 * i, 1.4 + (i % 2) * .34, .17 + (i // 2) * .3), (5.2, 1.4 + (i % 2) * .34, .17 + (i // 2) * .3), .16)
for w in (60, 130, 175, 230, 300, 340): fels(n, P(w, 5.6), U(.35, .6)); farn(n, P(w + 14, 5.4), .65)
fertig(n, "RaketeRampe")
n = neu(31)                              # Ursprung unten an der Düse
rr = lambda t: 1.18 * (1 - .28 * t ** 2.2) * (.82 + .18 * min(1, t * 6))
n.loft([n.ring((0, 0, .5 + 6.4 * t), rr(t), 14, t) for t in (0, .08, .2, .35, .5, .65, .8, .92, 1.0)], lambda p: hell((RINDE, RINDE2, lin('8d6040'))[int(math.atan2(p.x, p.y) * 4 + p.z * 1.7) % 3], U(.92, 1.08)))
n.loft([n.ring((0, 0, .1), .95, 12), n.ring((0, 0, .55), .62, 12)], EISEN, False); scheibe(n, (0, 0, .3), .8, 12, GROT, -HOCH)
for w in (45, 135, 225, 315):            # Flossen aus Wurzeln
    for j in range(3): n.rohr([P(w + (j - 1) * 5, 1.0, 2.3 - j * .35), P(w + (j - 1) * 4, 1.75, 1.5 - j * .35), P(w, 2.1, .25 + .1 * j)], [.2, .2, .1], 6, bunt(ROT if j == 1 else FELL2))
for z in (2.3, 5.9): reif(n, (0, 0, z), rr((z - .5) / 6.4) * 1.04, .2, GOLD)
n.loft([n.ring((0, .95, 4.7), .62, 14, 0, Y), n.ring((0, 1.25, 4.7), .6, 14, 0, Y), n.ring((0, 1.25, 4.7), .45, 14, 0, Y), n.ring((0, 1.12, 4.7), .44, 14, 0, Y), n.ring((0, 1.12, 4.7), .01, 14, 0, Y)], lambda p: GOLD if Vector((p.x, 0, p.z - 4.7)).length > .47 else lin('27425a'), False)
brett(n, (.95, .55, 3.2), (.5, -.86, 0), (.86, .5, 0), HOCH, (.7, .1, 1.1), hell(HOLZ2, 1.1)); n.kugel((1.17, .38, 3.2), .07, 6, 3, GOLD)
eichel(n, (0, 0, 7.0), .98, 1.9); n.blatt((0, 0, 7.0), (1, .3, .6), 1.0, .4, LAUB, .3, .8, 2); n.blatt((0, 0, 7.0), (-1, .2, .5), .9, .4, LAUB2, .3, .8, 2); fertig(n, "RaketeKoerper")
n = neu(32); n.loft([n.ring((0, 0, 0), .62, 10), n.ring((0, 0, -.7), .8, 10), n.ring((0, 0, -1.6), .5, 10), n.ring((0, 0, -3.0), .02, 10)], GROT, False); n.loft([n.ring((0, 0, 0), .4, 8), n.ring((0, 0, -.6), .5, 8), n.ring((0, 0, -1.8), .02, 8)], GWARM, False); fertig(n, "RaketeFlamme")
n = neu(33)                              # Fallschirm aus Riesenblättern, Ursprung = Spitze der Rakete
for i in range(10): w = i * 36; n.blatt((0, 0, 3.4), P(w, 1, .15), 3.0, 1.9, hell(LAUB if i % 2 else MOOS, U(.92, 1.1)), .18, .9, 3, .15); stange(n, (0, 0, 0), P(w, 2.3, 2.3), .025, SEIL, 4)
fertig(n, "RaketeSchirm")

# ================================================================ 4 Riesen-Puppentheater
n = neu(40)
for i in range(15): brett(n, (-3.92 + i * .56, -2.1, .92), X, Y, HOCH, (.54, 3.6, .16), hell(HOLZ if i % 2 else HELLH, U(.86, 1.06)))
for i in range(14): brett(n, (-3.9 + i * .6, -.38, .42), X, Y, HOCH, (.57, .12, .84), hell(HOLZ2 if i % 2 else HOLZ, U(.88, 1.08)))
kiste(n, (0, -3.95, 3.3), (8.2, .16, 5.0), lin('9fd0e8'))                    # gemalte Kulisse
for x, h, r in ((-3.1, 2.2, .75), (-1.7, 3.0, .95), (2.0, 2.7, .9), (3.3, 2.1, .7)): brett(n, (x, -3.84, 1 + h * .3), X, Y, HOCH, (.3, .04, h * .7), HOLZ2); scheibe(n, (x, -3.82, 1 + h), r, 9, LAUB2, Y); scheibe(n, (x - .1, -3.8, 1.12 + h), r * .72, 8, LAUB, Y)
scheibe(n, (.3, -3.83, 4.7), .55, 14, GWARM, Y); [brett(n, (-3.9 + i * 1.3, -3.8, 1.3), X, Y, HOCH, (1.35, .05, .6 + .2 * (i % 2)), lin('6a9b45')) for i in range(7)]
for sx in (-1, 1):
    holz(n, (sx * 4.35, -.35, 0), (sx * 4.35, -.35, 6.0), .42); holz(n, (sx * 4.25, -3.9, 0), (sx * 4.25, -3.9, 5.9), .24, HOLZ2)
    for j in range(4): n.klump((sx * 4.35 + U(-.3, .3), -.1, 5.6 + j * .22), .34, bunt(LAUB if j % 2 else LAUB2), .8)
    brett(n, (sx * 4.2, -2.1, 3.2), Y, X, HOCH, (3.4, .1, 4.6), lin('8c2f35'))
brett(n, (0, -.3, 5.55), X, Y, HOCH, (8.9, .5, .95), lin('b0383a')); brett(n, (0, -.02, 5.55), X, Y, HOCH, (5.0, .06, .7), HELLH)
for i in range(12): x = -4.1 + i * .745; n.tri((x - .37, -.02, 5.1), (x + .37, -.02, 5.1), (x, -.02, 4.62), GOLD); n.tri((x + .37, -.02, 5.1), (x - .37, -.02, 5.1), (x, -.02, 4.62), GOLD)
for i in range(7):                       # Dach
    for sg in (-1, 1): brett(n, (-3.9 + i * 1.3, -2.1 + sg * 1.05, 6.5), X, (0, 1, -sg * .45), (0, sg * .45, 1), (1.28, 2.4, .14), hell(lin('3f7a68') if i % 2 else lin('4f9a80'), U(.92, 1.08)))
for sx in (-1, 1): n.klump((sx * .75, .0, 6.55), .62, WEISS if sx < 0 else GOLD, 1.0, .02); [auge(n, (sx * .75 + q * .22, .5, 6.72), .12) for q in (-1, 1)]; n.rohr([(sx * .75 - .28, .56, 6.42 + (.1 if sx < 0 else -.12)), (sx * .75, .6, 6.42 + (-.08 if sx < 0 else .1)), (sx * .75 + .28, .56, 6.42 + (.1 if sx < 0 else -.12))], [.045] * 3, 5, DUNKEL)
for i, (x, y) in enumerate(((-2.3, 3.0), (0.0, 3.2), (2.3, 3.0), (-2.7, 4.9), (2.7, 4.9))): holz(n, (x - .85, y, .36), (x + .85, y, .36), .26); [stange(n, (x + q * .55, y - .22, 0), (x + q * .55, y + .1, .2), .1, HOLZ2, 5) or stange(n, (x + q * .55, y + .24, 0), (x + q * .55, y - .05, .2), .1, HOLZ2, 5) for q in (-1, 1)]
for sx in (-1, 1): holz(n, (sx * 3.6, 1.0, 0), (sx * 3.6, 1.0, .9), .1, HOLZ2); n.loft([n.ring((sx * 3.6, 1.0, .9), .1, 8), n.ring((sx * 3.6, .85, 1.25), .32, 8)], EISEN, False); n.kugel((sx * 3.6, .88, 1.16), .16, 7, 4, GWARM)
fertig(n, "TheaterBuehne")
for sg, nm in ((-1, "TheaterVorhangL"), (1, "TheaterVorhangR")):   # Ursprung außen oben, 3.95 breit nach innen
    n = neu(42); k = 16
    for i in range(k):
        x0, x1 = -sg * i * 3.95 / k, -sg * (i + 1) * 3.95 / k; y0, y1 = (.12 if i % 2 else -.1), (-.1 if i % 2 else .12); c = hell(lin('b52f3a') if i % 2 else lin('8c2230'), U(.95, 1.05))
        a, b_, c_, d = (x0, y0, 0), (x1, y1, 0), (x1, y1, -4.05), (x0, y0, -4.05); n.viereck(a, b_, c_, d, c); n.viereck(d, c_, b_, a, c)
        n.viereck((x0, y0 + .02, -3.75), (x1, y1 + .02, -3.75), (x1, y1 + .02, -3.95), (x0, y0 + .02, -3.95), GOLD); n.viereck((x0, y0 + .02, -3.95), (x1, y1 + .02, -3.95), (x1, y1 + .02, -3.75), (x0, y0 + .02, -3.75), GOLD)
    fertig(n, nm)
def faeden(n, *ps): [stange(n, p, (p[0] * 1.1, p[1], 4.4), .014, CREME, 3) for p in ps]; brett(n, (0, 0, 4.4), X, Y, HOCH, (1.3, .1, .08), HOLZ2)
n = neu(44)                              # Puppe Opa (1.9 m)
for q in (-1, 1): stange(n, (q * .2, 0, .1), (q * .2, 0, .7), .13, lin('3f5f9a')); brett(n, (q * .2, .08, .07), X, Y, HOCH, (.24, .42, .15), HOLZ2); n.rohr([(q * .36, 0, 1.2), (q * .62, .12, .95), (q * .68, .3, 1.15)], [.11, .1, .09], 6, lin('4f8f4a')); n.kugel((q * .68, .32, 1.2), .1, 6, 4, HAUT)
n.loft([n.ring((0, 0, .65), .36, 10), n.ring((0, 0, .95), .42, 10), n.ring((0, 0, 1.3), .26, 10)], lin('4f8f4a')); n.kugel((0, 0, 1.6), .33, 10, 6, HAUT); n.klump((0, .14, 1.42), .33, bunt(WEISS), 1.0, .1); n.kugel((0, .34, 1.6), .1, 7, 4, lin('d98a6a')); [auge(n, (q * .13, .26, 1.72), .08) for q in (-1, 1)]
n.loft([n.ring((0, 0, 1.82), .52, 12), n.ring((0, 0, 1.86), .5, 12)], HOLZ2); n.loft([n.ring((0, 0, 1.86), .3, 10), n.ring((0, 0, 2.1), .25, 10)], HOLZ2); faeden(n, (.62, .3, 1.2), (-.62, .3, 1.2), (0, 0, 2.1)); fertig(n, "PuppeOpa")
n = neu(45)                              # Puppe Affe mit Krone
for q in (-1, 1): stange(n, (q * .18, 0, .05), (q * .18, 0, .5), .1, FELL); n.rohr([(q * .3, 0, .95), (q * .6, .1, .8), (q * .7, .25, 1.05)], [.09, .08, .08], 6, FELL); n.klump((q * .4, 0, 1.45), .15, HAUT, 1, .02)
n.klump((0, 0, .75), .38, lambda nn, p: HAUT if nn.y > .6 else FELL, 1.1, .03); n.klump((0, 0, 1.42), .38, bunt(FELL), .95, .03); n.klump((0, .22, 1.34), .27, HAUT, .85, .02); [auge(n, (q * .13, .36, 1.52), .1) for q in (-1, 1)]; n.rohr([(-.15, .46, 1.26), (0, .5, 1.2), (.15, .46, 1.26)], [.025] * 3, 4, DUNKEL)
reif(n, (0, 0, 1.72), .22, .12, GOLD, 8); [n.tri(P(i * 45 - 20, .22, 1.84), P(i * 45 + 20, .22, 1.84), P(i * 45, .25, 2.02), GOLD) or n.tri(P(i * 45 + 20, .22, 1.84), P(i * 45 - 20, .22, 1.84), P(i * 45, .25, 2.02), GOLD) for i in range(8)]; n.rohr([(0, -.3, .6), (0, -.6, .7), (.1, -.7, 1.1), (0, -.6, 1.3)], [.05] * 4, 5, FELL); faeden(n, (.65, .25, 1.05), (-.65, .25, 1.05), (0, 0, 2.0)); fertig(n, "PuppeAffe")
def baer(n, z=0.0, s=1.0, strick=True):
    k = Vector((0, 0, z)); q_ = lambda x, y, h: k + Vector((x, y, h)) * s
    for q in (-1, 1): stange(n, q_(q * .26, 0, 0), q_(q * .26, 0, .55), .2 * s, FELL2, 7); n.klump(q_(q * .3, 0, 2.02), .15 * s, bunt(FELL), 1, .02)
    n.klump(q_(0, 0, .95), .62 * s, lambda nn, p: lin('b98a5a') if nn.y > .6 else FELL, 1.05, .03); n.klump(q_(0, .02, 1.72), .43 * s, bunt(FELL), .95, .03); n.klump(q_(0, .36, 1.6), .22 * s, lin('d0a878'), .8, .02); n.kugel(q_(0, .56, 1.68), .08 * s, 7, 4, SCHWARZ); [auge(n, q_(q * .17, .36, 1.84), .08 * s) for q in (-1, 1)]
n = neu(46); baer(n); [n.rohr([(q * .5, 0, 1.25), (q * .85, .15, 1.0), (q * .9, .35, 1.25)], [.17, .15, .13], 6, FELL) for q in (-1, 1)]; faeden(n, (.85, .35, 1.3), (-.85, .35, 1.3), (0, 0, 2.1)); fertig(n, "PuppeBaer")
n = neu(47); n.loft([n.ring((0, 0, 0), .42, 9), n.ring((0, 0, .5), .3, 9), n.ring((0, 0, 1.5), .26, 9)], bunt(RINDE)); krone(n, (0, 0, 2.0), .85, 14); [auge(n, (q * .13, .28, 1.2), .09) for q in (-1, 1)]; n.rohr([(-.14, .3, .92), (0, .34, .85), (.14, .3, .92)], [.03] * 3, 4, DUNKEL); [n.rohr([(q * .25, 0, 1.0), (q * .6, .1, 1.15), (q * .75, .15, 1.5)], [.07, .06, .03], 5, RINDE) for q in (-1, 1)]; faeden(n, (.7, .15, 1.5), (-.7, .15, 1.5)); fertig(n, "PuppeBaum")

# ================================================================ 5 Klangtreppe: 32 Stufen, zwei Runden, 9 m
n = neu(50); stamm(n, 1.0, 9.0, 51, wurzeln=8, seiten=14, oben=.86)
for i in range(10): w = 22.5 + i * 22.5; brett(n, P(w, 1.5, 9.02), P(w, 1), P(w + 90, 1), HOCH, (2.3, .98 if i % 2 else .96, .16), hell(HELLH if i % 2 else HOLZ, U(.9, 1.06)), 1)
n.loft([n.ring((0, 0, 9.0), 1.6, 16), n.ring((0, 0, 9.12), 1.55, 16)], HELLH)
for i in range(9): w = 34 + i * 24; stange(n, P(w, 2.5, 9.1), P(w, 2.5, 10.0), .06, HOLZ2, 5)
for i in range(8): stange(n, P(34 + i * 24, 2.5, 9.95), P(58 + i * 24, 2.5, 9.95), .07, HOLZ, 5)
for sx in (-1, 1): holz(n, (sx * .85, -.6, 9.0), (sx * .85, -.6, 12.0), .13, HOLZ2)
holz(n, (-1.2, -.6, 12.0), (1.2, -.6, 12.0), .15); [n.blatt((sx * 1.2, -.6, 12.0), (sx, .2, .8), .9, .4, LAUB, .3, .7, 2) for sx in (-1, 1)]
for w in range(10, 360, 35): (pilz(n, P(w, 4.6 + .6 * math.sin(w)), .5 + .3 * (w % 3), .3, bunt((ROT, LILA, GOLD)[w % 3])) if w % 2 else farn(n, P(w, 5.0), .7))
fertig(n, "KlangStamm")
REGEN = ('e0483e', 'ee8a35', 'f2c53d', '7fbf4a', '45b39a', '4a90d9', '6a62c9', 'c25fb0')
for i, c in enumerate(REGEN): n = neu(52); brett(n, (0, 1.98, 0), X, Y, HOCH, (.8, 2.0, .16), lin(c)); [n.kugel((0, y, .09), .07, 6, 3, EISEN) for y in (1.25, 2.75)]; n.rohr([(0, .75, -.3), (0, 1.5, -.12), (0, 2.6, -.1)], [.1, .08, .05], 5, RINDE2); fertig(n, "KlangStufe%d" % i)
n = neu(61); stange(n, (0, 0, 0), (0, 0, -.5), .05, SEIL); n.loft([n.ring((0, 0, -.45), .15, 14), n.ring((0, 0, -.6), .48, 14), n.ring((0, 0, -1.1), .62, 14), n.ring((0, 0, -1.6), .86, 14), n.ring((0, 0, -1.7), .9, 14), n.ring((0, 0, -1.6), .76, 14), n.ring((0, 0, -.8), .4, 14)], lambda p: GOLD if int(p.z * 5) % 3 else hell(GOLD, .8), False); stange(n, (0, 0, -.7), (0, 0, -1.75), .05, HOLZ2); n.kugel((0, 0, -1.8), .17, 8, 5, HOLZ2); n.blatt((0, 0, -.5), (1, .4, .4), .7, .3, LAUB, .3, .8, 2); n.blatt((0, 0, -.5), (-1, .4, .4), .7, .3, LAUB2, .3, .8, 2); fertig(n, "KlangGlocke")

# ================================================================ 6 Nussknacker, 9.5 m
n = neu(70); JACKE = lin('c23b34'); HOSE = lin('2f5f8f')
n.loft([n.ring((0, -.3, 0), 2.5, 14), n.ring((0, -.3, .45), 2.35, 14)], bunt(RINDE), False); ringe(n, (0, -.3, .45), 2.35, 14)
for q in (-1, 1): brett(n, (q * .75, .1, .85), X, Y, HOCH, (1.15, 1.9, .8), SCHWARZ); n.loft([n.ring((q * .75, -.25, 1.2), .58, 10), n.ring((q * .75, -.25, 2.0), .5, 10)], SCHWARZ); n.loft([n.ring((q * .75, -.25, 2.0), .56, 10), n.ring((q * .75, -.25, 3.3), .62, 10)], WEISS)
brett(n, (0, -.2, 4.75), X, Y, HOCH, (2.7, 1.9, 3.0), JACKE, .92); brett(n, (0, -.2, 3.45), X, Y, HOCH, (2.95, 2.1, .6), HOSE); brett(n, (0, .72, 3.55), X, Y, HOCH, (.7, .2, .5), GOLD)
for z in (4.2, 4.8, 5.4): [n.kugel((q * .55, .82, z), .13, 7, 4, GOLD) for q in (-1, 1)]; brett(n, (0, .78, z), X, Y, HOCH, (1.1, .06, .1), GOLD)
for q in (-1, 1):
    n.rohr([(q * 1.55, -.2, 5.95), (q * 1.85, -.2, 4.8), (q * 1.75, .1, 3.6)], [.42, .38, .34], 9, JACKE); reif(n, (q * 1.76, .06, 3.6), .37, .35, GOLD, 9); n.kugel((q * 1.75, .15, 3.35), .36, 8, 5, HAUT); n.loft([n.ring((q * 1.45, -.2, 5.95), .66, 10), n.ring((q * 1.45, -.2, 6.25), .6, 10)], GOLD)
    for i in range(8): n.tri((q * 1.45 + math.cos(i * TAU / 8) * .62, -.2 + math.sin(i * TAU / 8) * .62, 5.98), (q * 1.45 + math.cos((i + .8) * TAU / 8) * .62, -.2 + math.sin((i + .8) * TAU / 8) * .62, 5.98), (q * 1.45 + math.cos((i + .4) * TAU / 8) * .7, -.2 + math.sin((i + .4) * TAU / 8) * .7, 5.6), STROH)
brett(n, (0, -.45, 6.8), X, Y, HOCH, (2.1, 1.4, 1.1), HAUT)                                          # Hinterkopf hinter dem Maul
brett(n, (0, -.2, 7.85), X, Y, HOCH, (2.1, 1.9, 1.1), HAUT); brett(n, (0, .55, 7.28), X, Y, HOCH, (1.75, .5, .14), WEISS); [brett(n, (-.7 + i * .28, .79, 7.18), X, Y, HOCH, (.25, .1, .2), WEISS) for i in range(6)]
for q in (-1, 1): n.kugel((q * .48, .72, 8.05), .27, 10, 6, WEISS); brett(n, (q * .48, .85, 8.42), (1, 0, q * -.25), Y, HOCH, (.62, .14, .13), SCHWARZ); n.rohr([(q * .1, .95, 7.52), (q * .55, .98, 7.4), (q * .95, .85, 7.68)], [.16, .13, .03], 6, SCHWARZ); [n.klump((q * 1.12, -.1 - .1 * (i % 2), 7.9 - i * .32), .3, bunt(WEISS), .8, .1) for i in range(5)]
n.kugel((0, 1.0, 7.78), .22, 9, 5, lin('e07a5a'))
n.loft([n.ring((0, -.25, 8.38), 1.32, 16), n.ring((0, -.25, 8.6), 1.3, 16)], GOLD); n.loft([n.ring((0, -.25, 8.6), 1.1, 16), n.ring((0, -.25, 9.9), 1.28, 16)], bunt(SCHWARZ, .95, 1.4)); n.loft([n.ring((0, -.25, 9.62), 1.27, 16), n.ring((0, -.25, 9.9), 1.32, 16)], GOLD, False); n.kugel((0, .92, 9.25), .28, 8, 5, GOLD); [n.blatt((0, .85, 9.4), (q * .35, .1, 1), 1.1, .4, ROT, .3, .5, 3) for q in (-1, 0, 1)]
holz(n, (2.75, .9, 0), (2.75, .9, 1.35), .2, HOLZ2); n.rohr([(2.75, .75, 1.2), (2.65, .2, 1.8), (2.2, -.8, 2.6), (1.2, -1.2, 5.8)], [.07] * 4, 6, EISEN)
for i in range(7): n.loft([n.ring(P(200 + i * 21, 4.6 + .4 * (i % 2), .12), .32, 7), n.ring(P(200 + i * 21, 4.6 + .4 * (i % 2), .2), .1, 7)], bunt(lin('b98a4e')))    # alte Schalen
for w in (50, 110, 170, 300, 335): farn(n, P(w, 5.6), .7)
fertig(n, "NussMann")
n = neu(71); brett(n, (0, .35, -.28), X, Y, HOCH, (1.7, 1.0, .5), HAUT); [brett(n, (-.6 + i * .24, .8, .04), X, Y, HOCH, (.21, .1, .2), WEISS) for i in range(6)]; brett(n, (0, .3, -.02), X, Y, HOCH, (1.5, .85, .05), lin('7a2f2f')); [n.klump((x, .62, -.75 - .25 * k), .36 - .05 * k, bunt(WEISS), 1.0, .1) for k in range(4) for x in ((-.45, 0, .45) if k < 2 else (-.2, .2) if k == 2 else (0,))]; fertig(n, "NussKiefer")
n = neu(72); [n.kugel((q * .48, 0, 0), .13, 8, 4, SCHWARZ) for q in (-1, 1)]; [n.kugel((q * .48 + .04, .1, .05), .035, 5, 3, WEISS) for q in (-1, 1)]; fertig(n, "NussAugen")
n = neu(73); holz(n, (0, 0, 0), (0, 0, 1.5), .09, HOLZ2); n.kugel((0, 0, 1.58), .2, 9, 5, ROT); fertig(n, "NussHebel")
def nuss(n, von, bis): n.loft([[Vector((math.cos(a) * .55 * f, math.sin(a) * .55 * f, z)) for a in [von + (bis - von) * i / 10 for i in range(11)]] for z, f in ((-.62, .05), (-.5, .55), (-.2, .95), (.1, 1.0), (.4, .7), (.62, .06))], bunt(lin('b98a4e'), .85, 1.12), False)
n = neu(74); nuss(n, 0, TAU); n.rohr([(0, .56 * math.cos(a), .62 * math.sin(a)) for a in [i / 16 * TAU for i in range(17)]], [.05] * 17, 5, lin('8a5f33')); fertig(n, "NussNuss")
n = neu(75); nuss(n, 0, math.pi); n.klump((0, .18, 0), .3, bunt(CREME), 1.1, .15); fertig(n, "NussHaelfte")

# ================================================================ Geschichte 1: Herr Zapf zieht um
def zapf(n, beine=True):
    zapfen(n, (0, 0, .22), .34, .85); [auge(n, (q * .13, .3, .75), .1) for q in (-1, 1)]; n.rohr([(-.1, .36, .53), (0, .38, .49), (.1, .36, .53)], [.022] * 3, 4, DUNKEL)
    n.loft([n.ring((0, 0, .98), .3, 10), n.ring((0, 0, 1.01), .29, 10)], SCHWARZ); n.loft([n.ring((0, 0, 1.0), .18, 10), n.ring((0, 0, 1.3), .19, 10)], SCHWARZ); reif(n, (0, 0, 1.03), .195, .07, ROT, 10)
    for q in (-1, 1): n.rohr([(q * .3, 0, .6), (q * .48, .1, .5), (q * .52, .22, .62)], [.035, .03, .03], 5, FELL2); stange(n, (q * .12, 0, .3), (q * .14, 0, .06), .04, FELL2, 5); brett(n, (q * .14, .07, .04), X, Y, HOCH, (.14, .28, .09), ROT)
n = neu(100); zapf(n); fertig(n, "Zapf")
def tuerchen(n, m, br, h, c=ROT): m = Vector(m); brett(n, m + HOCH * h / 2, X, Y, HOCH, (br, .1, h), c); brett(n, m + HOCH * (h + .04), X, Y, HOCH, (br * 1.25, .16, .1), HELLH); n.kugel(m + Vector((br * .3, .08, h * .5)), .035, 6, 3, GOLD)
n = neu(101)                             # winziges Haus im Baumstumpf
n.loft([n.ring((0, 0, 0), .95, 12), n.ring((0, 0, .3), .78, 12), n.ring((0, 0, 1.15), .72, 12)], bunt(RINDE), False); ringe(n, (0, 0, 1.15), .72, 12); [n.rohr([P(w, .7, .4), P(w + 5, 1.1, .15), P(w + 9, 1.6, 0)], [.18, .13, .04], 6, bunt(RINDE2)) for w in (40, 110, 160, 215, 260, 320)]
tuerchen(n, (0, .77, .02), .42, .7); [n.loft([n.ring((q * .45, .62, .75), .14, 8, 0, Y), n.ring((q * .45, .7, .75), .13, 8, 0, Y)], GWARM) or n.loft([n.ring((q * .45, .6, .75), .18, 8, 0, Y), n.ring((q * .45, .66, .75), .17, 8, 0, Y)], HELLH, False) for q in (-1, 1)]
holz(n, (1.35, 1.1, 0), (1.35, 1.1, 1.0), .06, HOLZ2, 6); brett(n, (1.35, 1.18, .95), X, Y, HOCH, (1.05, .06, .6), HELLH); [pilz(n, P(w, 1.9), .35, .18, bunt(ROT)) for w in (70, 200, 290)]; [farn(n, P(w, 2.3), .5) for w in (30, 130, 175, 240, 320)]
for i in range(6): brett(n, (-.15 + .3 * (i % 2), 1.3 + i * .55, .03), X, Y, HOCH, (.4, .35, .06), STEIN)
fertig(n, "Zapf1")
n = neu(102); n.loft([n.ring((0, 0, 0), 1.05, 10), n.ring((0, 0, .1), 1.0, 10), n.ring((0, 0, .55), .55, 10), n.ring((0, 0, .95), .04, 10)], lambda p: hell(ROT, U(.85, 1.15))); [n.klump(P(w, .72, .4), .11, WEISS, .5, .05) for w in (20, 95, 170, 245, 310)]; holz(n, (.4, -.2, .3), (.4, -.2, 1.05), .1, STEIN); fertig(n, "Zapf1Dach")
def koffer(n, m, g, c, dreh=0):
    m = Vector(m); x = Vector((math.cos(dreh), math.sin(dreh), 0)); y = Vector((-math.sin(dreh), math.cos(dreh), 0)); brett(n, m, x, y, HOCH, g, c); [brett(n, m + x * q * g[0] * .3, x, y, HOCH, (.09, g[1] + .03, g[2] + .03), HOLZ2) for q in (-1, 1)]; brett(n, m + y * (g[1] / 2 + .04), x, y, HOCH, (.26, .06, .08), GOLD)
n = neu(103); brett(n, (0, 0, .52), X, Y, HOCH, (1.7, 1.2, .14), HOLZ); [n.loft([n.ring((q * .6, y, .4), .4, 12, 0, Y), n.ring((q * .6, y + .12, .4), .4, 12, 0, Y)], HOLZ2, True, True) or ringe(n, (q * .6, y + (.125 if y > 0 else -.005), .4), .33, 12, Y if y > 0 else -Y) for q in (-1, 1) for y in (-.78, .66)]; holz(n, (.85, 0, .5), (1.9, 0, .3), .06, HOLZ2, 6)
n.rohr([(2.2, 0, .1), (2.6, 0, .18), (3.1, 0, .18), (3.35, 0, .6)], [.08, .24, .2, .15], 8, lin('d8c08a')); n.klump((2.55, 0, .62), .48, bunt(LILA), 1, .03); [stange(n, (3.35, q * .06, .65), (3.45, q * .13, .95), .025, lin('d8c08a'), 4) or n.kugel((3.45, q * .13, .97), .06, 6, 3, SCHWARZ) for q in (-1, 1)]
[farn(n, P(w, 3.0), .55) for w in (150, 180, 230, 290)]; koffer(n, (-2.0, .9, .22), (.7, .5, .4), TUERK, .4); koffer(n, (-2.4, -.2, .16), (.5, .4, .3), GOLD, -.6); fertig(n, "Zapf2")
n = neu(104); z = 0
for g, c, d in (((1.3, .9, .5), ROT, .1), ((1.1, .8, .42), BLAU, -.15), ((1.0, .7, .46), GOLD, .25), ((.85, .62, .36), LILA, -.1), ((.7, .55, .4), LAUB, .3), ((.55, .45, .3), ORANGE, -.2)): koffer(n, (0, 0, z + g[2] / 2), g, c, d); z += g[2] + .02
fertig(n, "Zapf2Turm")
n = neu(105)                             # Herr Zapf steckt im hohlen Stamm fest
n.loft([n.ring((0, 0, 0), .85, 12), n.ring((0, 0, .35), .68, 12), n.ring((0, 0, 1.25), .62, 12), n.ring((0, 0, 1.25), .42, 12), n.ring((0, 0, .7), .4, 12), n.ring((0, 0, .7), .01, 12)], lambda p: DUNKEL if p.length < .85 and p.z < 1.2 and Vector((p.x, p.y, 0)).length < .5 else hell(RINDE if int(math.atan2(p.x, p.y) * 5) % 2 else RINDE2, U(.92, 1.1)), False)
[n.rohr([P(w, .6, .4), P(w + 5, 1.0, .15), P(w + 9, 1.5, 0)], [.17, .12, .04], 6, bunt(RINDE2)) for w in (20, 80, 150, 200, 265, 330)]; [n.klump(P(w, .55, 1.28), .16, bunt(MOOS), .5) for w in (60, 190, 300)]; koffer(n, (1.5, .8, .2), (.6, .45, .38), ROT, .5); [farn(n, P(w, 2.2), .55) for w in (110, 170, 240, 300)]; [pilz(n, P(w, 1.8), .3, .16, bunt(GOLD)) for w in (140, 215)]; fertig(n, "Zapf3")
n = neu(106)                             # Traumhaus: alter Stiefel mit Pool
n.loft([n.ring((0, -.3, 0), lambda i: 1.0 + .1 * math.sin(i), 14), n.ring((0, -.3, .9), .92, 14), n.ring((0, -.35, 1.9), .8, 14), n.ring((0, -.35, 2.7), .92, 14)], bunt(FELL, .9, 1.08), False)
n.loft([n.ring((0, .3, .55), .72, 10, 0, Y), n.ring((0, 1.0, .5), .72, 10, 0, Y), n.ring((0, 1.5, .42), .55, 10, 0, Y), n.ring((0, 1.75, .36), .1, 10, 0, Y)], bunt(FELL, .85, 1.02)); brett(n, (0, .3, .06), X, Y, HOCH, (1.7, 3.0, .14), SCHWARZ)
for i in range(4): stange(n, (-.4, .52 - i * .03, 1.2 + i * .35), (.4, .52 - i * .03, 1.32 + i * .35), .05, CREME, 5); stange(n, (.4, .52 - i * .03, 1.2 + i * .35), (-.4, .52 - i * .03, 1.32 + i * .35), .05, CREME, 5)
n.loft([n.ring((0, -.35, 2.7), 1.2, 12), n.ring((0, -.35, 3.2), .8, 12), n.ring((0, -.35, 3.9), .05, 12)], lambda p: hell(ROT if int(p.z * 4) % 2 else lin('b83a30'), U(.92, 1.1))); holz(n, (.55, -.6, 3.0), (.55, -.6, 3.9), .13, STEIN)
n.rotz = 0; brett(n, (-.98, -.3, .55), Y, X, HOCH, (.6, .1, 1.05), BLAU); n.kugel((-1.06, -.12, .55), .05, 6, 3, GOLD); [n.loft([n.ring((x, y, 2.2), .22, 10, 0, a), n.ring(Vector((x, y, 2.2)) + Vector(a) * .06, .2, 10, 0, a)], GWARM) for x, y, a in ((0, .45, Y), (.82, -.35, X))]
n.loft([n.ring((2.3, .6, 0), 1.05, 14), n.ring((2.3, .6, .4), 1.0, 14), n.ring((2.3, .6, .4), .82, 14), n.ring((2.3, .6, .25), .8, 14)], bunt(HOLZ2), False); scheibe(n, (2.3, .6, .3), .84, 14, lin('4fc3e8')); n.kugel((2.0, .75, .36), .16, 8, 4, GOLD); n.kugel((2.0, .92, .5), .08, 6, 3, GOLD); brett(n, (2.3, -.7, .62), X, Y, HOCH, (.4, 1.0, .06), HELLH); [stange(n, (2.3 + q * .15, -1.1, 0), (2.3 + q * .15, -1.1, .6), .05, HOLZ2, 5) for q in (-1, 1)]
for i in range(7): w = -60 + i * 20; n.kugel((-2.3 + i * .72, 2.7, 2.25 - .28 * math.sin(i / 6 * math.pi)), .11, 7, 4, (GWARM, GROT, GTUERK)[i % 3])
n.rohr([(-2.3 + i * .72, 2.7, 2.38 - .28 * math.sin(i / 6 * math.pi)) for i in range(7)], [.02] * 7, 4, SEIL); [holz(n, (x, 2.7, 0), (x, 2.7, 2.45), .07, HOLZ2, 6) for x in (-2.35, 2.07)]; [farn(n, P(w, 3.2), .6) for w in (100, 140, 190, 250, 290)]; fertig(n, "Zapf4")

# ================================================================ Geschichte 2: Die Suppe vom Bären
n = neu(110); stamm(n, .75, 1.0, 111, wurzeln=6, seiten=12, oben=.95); scheibe(n, (0, 0, 1.01), .3, 8, DUNKEL); holz(n, (-1.7, .4, 0), (-1.7, .4, 1.9), .09, HOLZ2); brett(n, (-1.7, .52, 1.4), X, Y, HOCH, (1.35, .06, 1.15), CREME); [farn(n, P(w, 2.3), .6) for w in (60, 130, 200, 300)]; [n.klump(P(w, 1.7), .22, bunt(STEIN), .8) for w in (90, 160, 240)]
for i in range(5):
    for q in (0, 1): m = Vector((-.5 + q * .5 + .1 * (i % 2), 2.0 + i * .75, .03)); n.klump(m, .2, bunt(ERDE), .15, .05); [n.klump(m + Vector((-.14 + j * .14, .24, 0)), .07, bunt(ERDE), .2, .05) for j in range(3)]   # Bärentatzen
fertig(n, "Suppe1")
n = neu(111); stange(n, (0, 0, -.3), (0, 0, 2.2), .1, HELLH, 8); n.loft([n.ring((0, 0, 2.1), .12, 10), n.ring((0, 0, 2.3), .38, 10), n.ring((0, 0, 2.7), .5, 10), n.ring((0, 0, 3.05), .36, 10), n.ring((0, 0, 3.15), .05, 10)], bunt(HELLH)); n.kugel((0, .22, 2.68), .38, 9, 5, lin('b9854a')); fertig(n, "SuppeLoeffel")
n = neu(112); n.loft([n.ring((0, 0, 0), lambda i: 1.9 + .2 * math.sin(i * 2), 14), n.ring((0, 0, .28), 1.3, 14), n.ring((0, 0, .3), .85, 14), n.ring((0, 0, .1), .5, 14)], bunt(ERDE, .85, 1.15), False); [n.klump(P(w, 1.6, .15), .2, bunt(ERDE2), .8) for w in range(0, 360, 50)]; [farn(n, P(w, 2.7), .55) for w in (40, 110, 180, 250, 320)]; kiste(n, (-2.3, 1.2, .3), (.9, .6, .6), HOLZ); [n.klump((-2.5 + i * .22, 1.2, .68), .15, (ROT, GOLD, LAUB)[i], .95) for i in range(3)]; fertig(n, "SuppeBeet")
n = neu(113); n.loft([n.ring((0, 0, z), r, 14) for z, r in ((-.5, .1), (-.3, .6), (.1, .98), (.5, 1.0), (.85, .72), (1.15, .3), (1.4, .16))], lambda p: hell(lin('d9a24a') if int(math.atan2(p.x, p.y) / TAU * 14 + 14) % 2 else lin('e8bd6a'), U(.95, 1.05))); [n.blatt((0, 0, 1.3), P(w, 1, 2.2), 1.5, .28, hell(LAUB, U(.9, 1.15)), .4, .5, 4) for w in range(0, 360, 60)]; [auge(n, (q * .3, .9, .55), .17) for q in (-1, 1)]; n.rohr([(-.2, .98, .15), (0, 1.0, .22), (.2, .98, .15)], [.03] * 3, 4, DUNKEL); [n.rohr([P(w, .1, -.45), P(w, .4, -.7)], [.04, .01], 4, CREME) for w in range(0, 360, 60)]; fertig(n, "SuppeZwiebel")
n = neu(114); n.loft([n.ring((0, 0, z), r, 12, z) for z, r in ((-2.2, .03), (-1.6, .22), (-.9, .42), (-.2, .58), (.35, .66), (.6, .55), (.7, .2))], lambda p: hell(ORANGE if int(p.z * 5) % 3 else lin('d06f28'), U(.94, 1.08))); [n.blatt((0, 0, .65), P(w, .5, 1.6), 1.4, .3, hell(LAUB2 if w % 80 else LAUB, U(.9, 1.15)), .3, .6, 4) for w in range(0, 360, 40)]; [auge(n, (q * .22, .6, .22), .13) for q in (-1, 1)]; fertig(n, "SuppeRuebe")
n = neu(115)                             # Hase, zieht nach hinten (steht hinter der Rübe, schaut nach vorn)
n.klump((0, 0, .45), .34, bunt(GRAU), 1.15, .03); n.klump((0, .12, .95), .27, bunt(GRAU), .95, .03); n.klump((0, .32, .88), .13, WEISS, .8, .02); n.kugel((0, .43, .93), .04, 6, 3, ROSA); [auge(n, (q * .11, .33, 1.04), .06) for q in (-1, 1)]; [n.rohr([(q * .1, .02, 1.15), (q * .16, -.05, 1.5), (q * .22, -.08, 1.8)], [.08, .1, .03], 6, GRAU) or n.rohr([(q * .25, .1, .65), (q * .2, .5, .75)], [.08, .07], 6, GRAU) or n.klump((q * .2, .22, .1), .16, GRAU, .6, .03) for q in (-1, 1)]; n.klump((0, -.35, .35), .13, WEISS, 1, .1); fertig(n, "Hase")
n = neu(116); [holz(n, P(w, .9, .16), P(w + 180, .3, .3), .13) for w in range(0, 360, 60)]; [n.blatt(P(w, .35, .2), P(w, .2, 1), .75, .34, GROT if w % 80 else GWARM, .2, 0, 2) for w in range(0, 360, 40)]; [holz(n, P(w, 1.75), P(w, .15, 3.4), .1, HOLZ2) for w in (90, 210, 330)]
n.loft([n.ring((0, 0, .75), .7, 16), n.ring((0, 0, 1.0), 1.15, 16), n.ring((0, 0, 1.7), 1.25, 16), n.ring((0, 0, 1.75), 1.36, 16), n.ring((0, 0, 1.8), 1.36, 16), n.ring((0, 0, 1.8), 1.16, 16), n.ring((0, 0, 1.5), 1.12, 16)], bunt(EISEN, .75, 1.0), False, True); scheibe(n, (0, 0, 1.58), 1.18, 16, lin('d9823a')); [n.klump(P(w, .7, 1.6), .15, (ORANGE, LAUB, CREME)[w % 3], .6) for w in range(0, 360, 43)]
holz(n, (2.7, -1.0, 0), (2.7, -1.0, .8), .5); ringe(n, (2.7, -1.0, .81), .5, 10); [n.loft([n.ring((2.55 + i * .28, -1.0 + i * .1, .82), .1, 8), n.ring((2.55 + i * .28, -1.0 + i * .1, .95), .16, 8)], (BLAU, ROT)[i], False) for i in (0, 1)]; [farn(n, P(w, 3.6), .6) for w in (20, 70, 140, 220, 290)]; fertig(n, "SuppeTopf")
n = neu(117); baer(n, 0, 1.12); n.loft([n.ring((0, 0, 2.25), .3, 10), n.ring((0, 0, 2.5), .3, 10), n.ring((0, 0, 2.6), .45, 10), n.ring((0, 0, 2.85), .4, 10)], WEISS); brett(n, (0, .68, 1.0), X, Y, HOCH, (.8, .06, 1.0), CREME); fertig(n, "Baer")

# ================================================================ Geschichte 3: Das entlaufene Loch
n = neu(120)                             # das Loch: schwarze Scheibe mit Augen und Füßen, schaut nach vorn
n.loft([n.ring((0, 0, .85), .8, 20, 0, Y), n.ring((0, .05, .85), .78, 20, 0, Y), n.ring((0, .05, .85), .66, 20, 0, Y), n.ring((0, -.02, .85), .62, 20, 0, Y), n.ring((0, -.02, .85), .01, 20, 0, Y)], lambda p: lin('4a4458') if Vector((p.x, 0, p.z - .85)).length > .64 else lin('08070b'), False); scheibe(n, (0, 0, .85), .8, 20, lin('4a4458'), -Y)
[auge(n, (q * .24, .05, 1.05), .17) for q in (-1, 1)]; [n.rohr([(q * .25, 0, .2), (q * .3, .04, .06)], [.05, .05], 5, lin('4a4458')) or brett(n, (q * .3, .12, .05), X, Y, HOCH, (.18, .34, .1), GOLD) for q in (-1, 1)]; n.rohr([(-.18, .03, .66), (0, .05, .6), (.18, .03, .66)], [.03] * 3, 4, CREME); fertig(n, "Loch")
n = neu(121)                             # Zaun mit Lücke und Schild
for i in range(9):
    x = -2.6 + i * .65
    if i != 5: brett(n, (x, 0, .85 + U(-.08, .08)), X, Y, HOCH, (.52, .12, 1.7), hell(HOLZ if i % 2 else HOLZ2, U(.88, 1.1))); n.tri((x - .26, .06, 1.72), (x + .26, .06, 1.72), (x, .06, 2.0), HOLZ); n.tri((x + .26, -.06, 1.72), (x - .26, -.06, 1.72), (x, -.06, 2.0), HOLZ)
for z in (.5, 1.35): brett(n, (0, -.12, z), X, Y, HOCH, (5.9, .1, .18), HOLZ2)
holz(n, (-2.0, 1.4, 0), (-2.0, 1.4, 1.5), .09, HOLZ2); brett(n, (-2.0, 1.52, 1.35), X, Y, HOCH, (1.6, .07, .95), HELLH); n.loft([n.ring((1.5, 1.0, 0), .7, 12), n.ring((1.5, 1.0, .02), .66, 12)], ERDE2)
for i in range(7): brett(n, (.75 + .32 * (i % 2), .7 + i * .62, .025), X, Y, HOCH, (.16, .3, .03), lin('4a4458'))   # kleine Schuhabdrücke
[farn(n, P(w, 3.3), .6) for w in (120, 160, 200, 240)]; fertig(n, "Loch1")
n = neu(122); brett(n, (0, 0, -.75), X, Y, HOCH, (.52, .1, 1.6), hell(HELLH, .9)); n.tri((-.26, .05, .05), (.26, .05, .05), (0, .05, .32), HELLH); n.tri((.26, -.05, .05), (-.26, -.05, .05), (0, -.05, .32), HELLH); fertig(n, "Loch1Brett")
n = neu(123); stamm(n, 1.15, 3.4, 124, wurzeln=8, seiten=14, oben=.88); [n.klump(P(w, 1.0, 3.42), .3, bunt(MOOS), .45) for w in (40, 160, 280)]; n.rohr([(.9, 0, 2.5), (1.8, .1, 3.0), (2.1, .1, 3.6)], [.2, .14, .05], 7, bunt(RINDE)); krone(n, (2.1, .1, 3.8), .6, 8); [farn(n, P(w, 3.0), .6) for w in (90, 150, 220, 300)]; [pilz(n, P(w, 2.2), .4, .2, bunt(LILA)) for w in (120, 250)]; fertig(n, "Loch2")
n = neu(124); [brett(n, (-.9 + i * .36, 0, .8), X, Y, HOCH, (.34, 1.2, .1), hell(HELLH, U(.88, 1.06))) for i in range(6)]; [stange(n, (q * .75, y * .5, .0), (q * .75, y * .3, .78), .08, HOLZ2, 6) for q in (-1, 1) for y in (-1, 1)]; brett(n, (0, 0, .87), X, Y, HOCH, (1.5, 1.0, .03), ROT); n.loft([n.ring((-.4, .1, .88), .2, 10), n.ring((-.4, .1, .94), .28, 10)], WEISS, False); n.klump((-.4, .1, 1.0), .16, lin('d9a24a'), .8); n.loft([n.ring((.4, -.1, .88), .1, 8), n.ring((.4, -.1, 1.1), .12, 8)], BLAU, False); fertig(n, "Loch3Tisch")
n = neu(125); [holz(n, (q * 1.7 - .7, .9 * q, .2), (q * 1.7 + .7, 1.1 * q, .2), .2) for q in (-1, 1)]; brett(n, (2.3, -1.2, .22), (1, .4, 0), (-.4, 1, 0), HOCH, (.8, .5, .4), STROH); brett(n, (2.3, -1.2, .45), (1, .4, 0), (-.4, 1, 0), HOCH, (.84, .54, .06), HOLZ2); [farn(n, P(w, 3.0), .6) for w in (20, 70, 140, 200, 250, 330)]; fertig(n, "Loch3")
n = neu(126)                             # Bilderrahmen auf der Staffelei
for q in (-1, 1): stange(n, (q * 1.2, .3, 0), (q * .2, -.1, 3.3), .08, HOLZ2, 6); brett(n, (q * 1.15, .3, 1.75), X, Y, HOCH, (.3, .2, 2.6), GOLD)
stange(n, (0, -1.4, 0), (0, -.1, 3.2), .08, HOLZ2, 6); [brett(n, (0, .3, z), X, Y, HOCH, (2.6, .2, .3), hell(GOLD, 1.08)) for z in (.6, 2.9)]; brett(n, (0, .16, 1.75), X, Y, HOCH, (2.1, .05, 2.2), CREME); [n.klump((q * 1.15, .42, z), .2, hell(GOLD, .9), .7, .05) for q in (-1, 1) for z in (.6, 2.9)]; brett(n, (0, .45, .2), X, Y, HOCH, (1.4, .06, .34), HELLH)
[holz(n, (q * 1.9, 1.4, 0), (q * 1.9, 1.4, .9), .09, HOLZ2) for q in (-1, 1)]; n.rohr([(-1.9, 1.4, .85), (-.8, 1.5, .6), (0, 1.55, .55), (.8, 1.5, .6), (1.9, 1.4, .85)], [.05] * 5, 6, ROT); [farn(n, P(w, 3.2), .6) for w in (110, 150, 200, 250)]; fertig(n, "Loch4")

# ================================================================ Runden-Chor im Camp: Andenken-Haus, auf dem Dach sitzen die Köpfe als Pyramide. Ein Kopf ist 1.5 m hoch, Ursprung unten
n = neu(140)
for sx in (-1, 1): holz(n, (sx * 2.2, .3, 0), (sx * 2.2, .3, 2.3), .13); holz(n, (sx * 2.2, -.45, 0), (sx * 2.2, -.45, 2.3), .13, HOLZ2); [fels(n, (sx * 2.2, y, .02), .24) for y in (.3, -.45)]
for i in range(11): brett(n, (-2.1 + i * .42, -.45, 1.25), X, Y, HOCH, (.4, .08, 2.0), hell(HOLZ if i % 2 else HOLZ2, U(.9, 1.08)))
for z in (.5, 1.24): brett(n, (0, -.05, z), X, Y, HOCH, (4.3, .76, .08), HELLH); [stange(n, (x, .28, z - .3), (x, .28, z), .05, HOLZ2, 5) for x in (-1.05, 1.05)]
for i in range(9): brett(n, (-2.2 + i * .55, -.05, 2.36), X, Y, HOCH, (.53, 1.36, .13), hell(HOLZ if i % 2 else HELLH, U(.9, 1.06)))
brett(n, (0, .72, 2.36), X, Y, HOCH, (1.9, .1, .42), HELLH); [n.klump((sx * 2.35, .5, 2.5), .16, bunt(MOOS), .6) for sx in (-1, 1)]
fertig(n, "ChorHaus")
for i, c in enumerate((ROT, GOLD, TUERK, LILA, ORANGE, BLAU)):   # Borte unter dem Dach, jede Runde eine andere Farbe
    n = neu(150)
    for j in range(14): x = -2.31 + j * .3553; k = c if j % 2 else CREME; n.loft([n.ring((x, .64, 2.28), .16, 4, 45, HOCH), n.ring((x, .66, 2.05), .15, 4, 45, HOCH), n.ring((x, .66, 1.95), .02, 4, 45, HOCH)], k) if abs(x) > .95 else None
    for sx in (-1, 1): [n.loft([n.ring((sx * 2.46, y, 2.28), .16, 4, 45, HOCH), n.ring((sx * 2.48, y, 2.05), .15, 4, 45, HOCH), n.ring((sx * 2.48, y, 1.95), .02, 4, 45, HOCH)], c if j % 2 else CREME) for j, y in enumerate((-.5, -.15, .2, .52))]
    fertig(n, "ChorBorte%d" % i)
n = neu(141); n.loft([n.ring((0, 0, 0), .3, 10), n.ring((0, 0, .5), .3, 10)], bunt(RINDE)); [n.rohr([P(w + U(-20, 20), .5, .36 + .1 * j), P(w + 40, .56, .42 + .1 * j), P(w + 80, .5, .38 + .1 * j)], [.05] * 3, 4, bunt(STROH)) for j in range(3) for w in range(0, 360, 50)]; fertig(n, "ChorNest")
def block(n, c, c2, r=.66): n.loft([n.ring((0, 0, 0), r, 12), n.ring((0, 0, .1), r * 1.06, 12), n.ring((0, 0, 1.38), r * 1.0, 12), n.ring((0, 0, 1.5), r * .94, 12)], lambda p: hell(c if p.y > -.1 else c2, U(.94, 1.06)))
def ohr(n, x, z, c, spitz=False): (n.tri((x - .2, .05, z), (x + .2, .05, z), (x * 1.15, .0, z + .55), c), n.tri((x + .2, .04, z), (x - .2, .04, z), (x * 1.15, -.01, z + .55), c)) if spitz else n.klump((x, 0, z + .08), .22, c, 1, .03)
n = neu(141); block(n, FELL, FELL2); [auge(n, (q * .25, .58, 1.0), .16) for q in (-1, 1)]; n.klump((0, .66, .68), .2, lin('d0a878'), .8, .02); n.kugel((0, .86, .76), .09, 7, 4, SCHWARZ); [brett(n, (q * .085, .74, .38), X, Y, HOCH, (.15, .1, .34), WEISS) for q in (-1, 1)]; [ohr(n, q * .62, 1.22, FELL2) for q in (-1, 1)]; [brett(n, (q * .85, 0, .45), X, Y, HOCH, (.5, .16, .28), ERDE) for q in (-1, 1)]; fertig(n, "PfahlKopf0")   # Biber
n = neu(142); block(n, lin('5b4b42'), lin('41352f')); [auge(n, (q * .25, .58, 1.0), .15) for q in (-1, 1)]; n.klump((0, .7, .62), .3, lin('b99872'), .8, .02); n.kugel((0, .98, .74), .11, 7, 4, SCHWARZ); n.rohr([(-.22, .9, .42), (0, .95, .36), (.22, .9, .42)], [.035] * 3, 4, DUNKEL); [ohr(n, q * .62, 1.25, lin('41352f')) for q in (-1, 1)]; [n.rohr([(q * .6, .1, .7), (q * .95, .35, .5), (q * .7, .7, .3)], [.18, .17, .15], 7, lin('5b4b42')) for q in (-1, 1)]; fertig(n, "PfahlKopf1")   # Bär
n = neu(143); block(n, lin('8d7a9e'), lin('665779')); [n.loft([n.ring((q * .27, .56, .95), .3, 12, 0, Y), n.ring((q * .27, .68, .95), .27, 12, 0, Y)], CREME) or auge(n, (q * .27, .66, .95), .17) for q in (-1, 1)]; n.loft([n.ring((0, .64, .72), .12, 5, 0, (0, 1, -.6)), n.ring((0, .92, .5), .01, 5, 0, (0, 1, -.6))], ORANGE); [ohr(n, q * .45, 1.38, lin('665779'), True) for q in (-1, 1)]; [n.blatt((q * .6, -.05, 1.0 - .22 * j), (q * 1, -.1, -.1 - .15 * j), .95 - .1 * j, .36, hell(lin('8d7a9e'), .85 + .1 * j), .3, .4, 2) for q in (-1, 1) for j in range(3)]; [n.klump((-.3 + .3 * (i % 3), .66, .3 - .18 * (i // 3)), .1, CREME, .7, .05) for i in range(6)]; fertig(n, "PfahlKopf2")   # Eule
n = neu(144); block(n, ORANGE, lin('b8612a')); [auge(n, (q * .25, .58, 1.0), .14) for q in (-1, 1)]; [n.klump((q * .36, .5, .55), .28, WEISS, .9, .04) for q in (-1, 1)]; n.loft([n.ring((0, .55, .62), .24, 8, 0, Y), n.ring((0, 1.05, .56), .05, 8, 0, Y)], ORANGE); n.kugel((0, 1.08, .58), .08, 7, 4, SCHWARZ); [ohr(n, q * .42, 1.4, lin('b8612a'), True) for q in (-1, 1)]; n.rohr([(.5, -.4, .3), (1.0, -.5, .5), (1.1, -.4, 1.0)], [.16, .24, .05], 8, lambda p: WEISS if p.z > .72 else ORANGE); fertig(n, "PfahlKopf3")   # Fuchs
n = neu(145); block(n, FELL, FELL2); n.klump((0, .45, .72), .46, HAUT, .95, .02); [auge(n, (q * .22, .74, 1.0), .17) for q in (-1, 1)]; n.rohr([(-.28, .84, .55), (0, .92, .4), (.28, .84, .55)], [.045] * 3, 4, DUNKEL); [n.klump((q * .74, 0, .95), .26, HAUT, 1, .02) for q in (-1, 1)]; [n.rohr([(q * .55, .2, .3), (q * .95, .4, .2), (q * 1.0, .45, .75)], [.12, .11, .1], 6, FELL) for q in (-1, 1)]; fertig(n, "PfahlKopf4")   # Affe
n = neu(146); block(n, WEISS, CREME); [auge(n, (q * .25, .58, 1.0), .15) for q in (-1, 1)]; n.loft([n.ring((0, .6, .75), .16, 6, 0, Y), n.ring((0, 1.05, .68), .01, 6, 0, Y)], GOLD); [n.klump((q * .1, .72, .42), .14, ROT, 1.3, .04) for q in (-1, 1)]; [n.klump((0, .4 - i * .3, 1.62 + .06 * (i % 2)), .24, ROT, 1.1, .05) for i in range(3)]; [n.blatt((q * .6, -.1, .8), (q, -.2, .4 - .3 * j), .8, .4, (ROT, GOLD, BLAU)[j], .3, .4, 2) for q in (-1, 1) for j in range(3)]; fertig(n, "PfahlKopf5")   # Hahn

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()), {k: len(o.data.polygons) for k, o in out.items() if len(o.data.polygons) > 3000})
raus(os.path.join(D, "..", "models", "runden.glb"), list(out.values()))


def lage(*orte):
    a = []
    for o in orte:
        k = out[o[0]].copy(); bpy.context.scene.collection.objects.link(k); k.location = o[1:4]; k.rotation_euler = (math.radians(o[5]) if len(o) > 5 else 0, 0, math.radians(o[4]) if len(o) > 4 else 0); a.append(k)
    return a


gondeln = [("RadGondel%d" % (i % 3), math.sin(i * TAU / 6) * RAD_R, 0, RAD_H + math.cos(i * TAU / 6) * RAD_R) for i in range(6)]
stufen = [("KlangStufe%d" % (i % 8), 0, 0, .28 * (i + 1) - .09, -22.5 * (i + 1)) for i in range(32)]
KOPFE_ICON = [("PfahlKopf%d" % m, x, 0, 2.43 + z) for m, x, z in ((0, 1.47, 0), (1, 0, 0), (4, -1.47, 0), (2, .78, 1.2), (3, -.78, 1.2))]
GRUPPE = {
    "uhr": lage(("UhrHaus", 0, 0, 0), ("UhrPendel", 0, 1.3, 5.1), ("UhrZapfen", -2.1, 1.0, 1.6), ("UhrZapfen", 1.6, 1.0, 2.4), ("UhrZapfen", 2.3, 1.0, 1.4), ("UhrZeigerS", 0, 1.8, 7.0), ("UhrZeigerM", 0, 1.84, 7.0), ("UhrKuckuck", 0, 2.1, 9.35), ("UhrPaar", 0, 2.1, 5.44), ("UhrStamm", 0, 2.1, 5.44), ("UhrSaege", 0, 2.1, 5.44)),
    "rad": lage(("RadGestell", 0, 0, 0), ("RadRad", 0, 0, RAD_H), ("RadKurbel", 4.0, 2.9, 1.3), *gondeln),
    "rakete": lage(("RaketeRampe", 0, 0, 0), ("RaketeKoerper", 0, 0, .4)),
    "theater": lage(("TheaterBuehne", 0, 0, 0), ("PuppeOpa", -2.4, -1.6, 1), ("PuppeAffe", -.8, -1.4, 1), ("PuppeBaer", .9, -1.8, 1), ("PuppeBaum", 2.7, -1.6, 1)),
    "klang": lage(("KlangStamm", 0, 0, 0), ("KlangGlocke", 0, -.6, 11.9), *stufen),
    "nuss": lage(("NussMann", 0, 0, 0), ("NussKiefer", 0, 0, 7.0), ("NussAugen", 0, .95, 8.05), ("NussHebel", 2.75, .9, 1.2, 0, -25)),
    "zapf1": lage(("Zapf1", 0, 0, 0), ("Zapf1Dach", 0, 0, 1.15)), "zapf2": lage(("Zapf2", 0, 0, 0), ("Zapf2Turm", 0, 0, .6)), "zapf3": lage(("Zapf3", 0, 0, 0), ("Zapf", 0, 0, 1.95, 180, 180)), "zapf4": lage(("Zapf4", 0, 0, 0), ("Zapf", -1.2, 1.9, 0)),
    "suppe1": lage(("Suppe1", 0, 0, 0), ("SuppeLoeffel", 0, 0, 1)), "suppe2": lage(("SuppeBeet", 0, 0, 0), ("SuppeZwiebel", 0, 0, .3)), "suppe3": lage(("SuppeBeet", 0, 0, 0), ("SuppeRuebe", 0, 0, .3), ("Hase", 1.0, -.7, .1)), "suppe4": lage(("SuppeTopf", 0, 0, 0), ("Baer", -2.4, -.8, 0), ("SuppeLoeffel", 0, -.3, 3.9, 0, 180)),
    "loch1": lage(("Loch1", 0, 0, 0), ("Loch1Brett", .65, .02, 1.6)), "loch2": lage(("Loch2", 0, 0, 0), ("Loch", 0, 1.2, .9)), "loch3": lage(("Loch3", 0, 0, 0), ("Loch3Tisch", 0, 0, -.2)), "loch4": lage(("Loch4", 0, 0, 0), ("Loch", 0, .22, .95)),
    "chor": lage(("ChorHaus", 0, 0, 0), ("ChorBorte0", 0, 0, 0), *KOPFE_ICON),
}
for k in GRUPPE["chor"][2:]: k.scale = (.8, .8, .8)
bpy.context.view_layer.update()
if "--vorschau" in sys.argv:             # große Bilder zum Ansehen
    ziel = sys.argv[sys.argv.index("--vorschau") + 1]; nur = [a for a in sys.argv if a in GRUPPE]
    GRUPPE["koepfe"] = lage(*[("PfahlKopf%d" % i, i * 2.4, 0, 0) for i in range(6)]); GRUPPE["figuren"] = lage(("Zapf", 0, 0, 0), ("Hase", 1.5, 0, 0), ("Baer", 3.3, 0, 0), ("Loch", 5.2, 0, 0), ("PuppeOpa", 7, 0, 0), ("PuppeAffe", 8.8, 0, 0), ("PuppeBaer", 10.8, 0, 0), ("PuppeBaum", 12.9, 0, 0), ("NussNuss", 14.4, 0, .6), ("NussHaelfte", 15.8, 0, .6))
    for z in nur or GRUPPE: render_icon(os.path.join(ziel, z + ".png"), GRUPPE[z], 640, cam_dir=(.55, 1.6, .4))
    sys.exit()
if "--nurmodell" in sys.argv: sys.exit()
for z, objs in GRUPPE.items():
    ziel = os.path.join(D, "..", "icons", "eck_%s.png" % z)
    render_icon(ziel, objs, 420, cam_dir=(.45, 1.6, .5))
    subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", ziel], check=True)
