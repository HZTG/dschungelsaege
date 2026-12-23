# zonen183, Zone 18: Funkel-Grotte (spaet_grotte.gd) -> models/grotte.glb, icons/sz_18.png. Hülle mit Tor, Blüte aus sechs Blättern, Prismen, Herz, Lichtstrahlen.
from kit183 import *

EIS = lin('8fd6f2'); EIS2 = lin('5aa9dc'); EIS3 = lin('c9f3ff'); LILA = lin('a58af0'); ROSA = lin('ff9fd8'); TUERKIS = lin('4fe0cf'); FELS = lin('5b7f9c'); FELS2 = lin('466782'); GRUND = lin('7fb2c8'); GOLD = lin('ffd76a'); WEISS = lin('f4fdff'); HOLZ = lin('8b6a4c')
BUNT = (EIS, EIS2, LILA, TUERKIS, ROSA)
KR = 24                       # Ecken der Hülle
PROFIL = ((0, 10.6), (2.4, 11.0), (5.4, 10.2), (8.2, 8.4), (10.0, 6.2))      # Höhe, Radius außen
TOR = (KR - 1, 0, 1)          # diese Felder sind offen (vorne), bis Höhe 5.4


def punkt(i, h, r, dick):
    rr = random.Random(i % KR * 7 + int(h * 10)).uniform(-.35, .45)
    return P(i * 360 / KR - 7.5, r - dick + rr, h)


# ---- Hülle: außen Fels mit Kristallen, innen Eisfarben
n = neu(1)
for dick, cs in ((0, (FELS, FELS2)), (1.3, (EIS2, FELS, LILA))):
    for (h0, r0), (h1, r1) in zip(PROFIL, PROFIL[1:]):
        for i in range(KR):
            if i in TOR and h1 <= 5.5: continue
            a, b, c, d = punkt(i, h0, r0, dick), punkt(i + 1, h0, r0, dick), punkt(i + 1, h1, r1, dick), punkt(i, h1, r1, dick)
            if dick: a, b, c, d = b, a, d, c
            f = random.choice(cs)
            n.tri(a, b, c, hell(f, random.uniform(.85, 1.15))); n.tri(a, c, d, hell(f, random.uniform(.85, 1.15)))
for i in range(KR):           # Kranz oben, unter der Blüte
    a, b = punkt(i, 10.0, 6.2, 0), punkt(i + 1, 10.0, 6.2, 0); c, d = punkt(i + 1, 10.0, 6.2, 1.3), punkt(i, 10.0, 6.2, 1.3)
    n.viereck(a, b, c, d, hell(EIS3, random.uniform(.85, 1.05)))
for s, i in ((-1, KR - 1), (1, 2)):   # Laibung vom Tor
    for (h0, r0), (h1, r1) in list(zip(PROFIL, PROFIL[1:]))[:2]:
        n.viereck(punkt(i, h0, r0, 0), punkt(i, h0, r0, 1.3), punkt(i, h1, r1, 1.3), punkt(i, h1, r1, 0), hell(EIS2, .95))
for i in TOR: n.viereck(punkt(i, 5.4, 10.2, 0), punkt(i, 5.4, 10.2, 1.3), punkt(i + 1, 5.4, 10.2, 1.3), punkt(i + 1, 5.4, 10.2, 0), hell(EIS2, .8))
for i in range(34):           # große Kristalle außen: die Silhouette
    w = random.uniform(32, 328); h = random.choice((0, 0, 2.2, 4.5, 6.5)); r = 10.2 - max(0, h - 3) * .5
    n_ = P(w, 1.0, random.uniform(.5, 1.5) if h else random.uniform(.8, 1.8)); kristall(n, P(w, r, h - .3), n_, random.uniform(2.0, 5.2), random.uniform(.4, .95), random.choice((EIS, EIS2, EIS2, LILA)), EIS3)
for s in (-1, 1):             # Tor: zwei große schiefe Säulen und Leuchtsteine
    kristall(n, P(s * 27, 10.4, -.3), (s * .1, .12, 1), 8.4, 1.15, EIS2, EIS3); kristall(n, P(s * 33, 11.0, -.3), (s * .5, .3, 1), 5.2, .8, LILA, ROSA)
    kristall(n, P(s * 21.5, 11.0, -.2), (s * .2, .5, 1), 1.3, .3, glut(TUERKIS), glut(TUERKIS))
for i in range(30):           # innen: kleine leuchtende und bunte Kristalle an der Wand
    w = random.uniform(38, 322); h = random.uniform(.0, 8.2); r = next(r0 + (r1 - r0) * (h - h0) / (h1 - h0) for (h0, r0), (h1, r1) in zip(PROFIL, PROFIL[1:]) if h <= h1) - .85
    c = random.choice(BUNT); nach = -P(w, 1.0, random.uniform(-.5, .3)) if h > 1 else -P(w, .5, -1)
    n.klump(P(w, r - .3, h), random.uniform(.55, .85), hell(FELS2, random.uniform(.9, 1.3)), .9)
    kristall(n, P(w, r, h), nach, random.uniform(1.8, 3.0), random.uniform(.2, .4), c, glut(c, .8) if i % 3 == 0 else hell(c, 1.2), 5)
fertig(n, "Huelle")

# ---- Boden: Eisplatten, Muster zur Mitte, Sockel fürs Herz
n = neu(2)
for ring, (r0, r1, k) in enumerate(((1.9, 4.2, 10), (4.25, 6.7, 16), (6.75, 9.5, 22))):
    for i in range(k):
        w0, w1 = (i + .04) * 360 / k, (i + .96) * 360 / k; z = random.uniform(.05, .1)
        c = hell(random.choice((GRUND, EIS, GRUND)), random.uniform(.72, .95)) if (i + ring) % 5 else hell(LILA, .8)
        n.viereck(P(w1, r0, z), P(w0, r0, z), P(w0, r1, z), P(w1, r1, z), c)
for i in range(5):            # Trittsteine zum Weg
    n.klump(P(0, 10.6 + i * 1.15, -.02) + Vector((random.uniform(-.4, .4), 0, 0)), random.uniform(.6, .75), hell(EIS2, random.uniform(.85, 1.1)), .2, .1)
n.loft([n.ring((0, 0, z), r, 8, .4) for z, r in ((0, 1.9), (.5, 1.75), (.55, 1.35), (1.1, 1.2))], bunt(FELS, FELS2), True)
for i in range(8): kristall(n, P(i * 45, 1.15, .7), P(i * 45, .7, 1), random.uniform(.6, 1.0), .18, random.choice(BUNT), WEISS, 5)
fertig(n, "Boden")

# ---- ein Blütenblatt: Gelenk am Kranz (0, 6.0 vorne, 10). Ursprung = Gelenk, zu = zur Mitte geneigt, hier senkrecht gebaut
n = neu(3)
for seite, cs in ((.0, (EIS2, LILA)), (-.35, (ROSA, EIS3))):
    form = ((-3.0, 0), (-3.1, 2.4), (-1.9, 5.4), (0, 8.2), (1.9, 5.4), (3.1, 2.4), (3.0, 0))
    m = Vector((0, .5 + seite, 2.8))
    pk = [Vector((x, .35 * (1 - abs(x) / 3.1) + seite, z)) for x, z in form]
    for i in range(7):
        a, b = pk[i], pk[(i + 1) % 7]
        if seite: a, b = b, a
        n.tri(a, b, m, hell(cs[i % 2], random.uniform(.92, 1.15)))
form = ((-3.0, 0), (-3.1, 2.4), (-1.9, 5.4), (0, 8.2), (1.9, 5.4), (3.1, 2.4), (3.0, 0))
for (x0, z0), (x1, z1) in zip(form, form[1:]):
    y0, y1 = .35 * (1 - abs(x0) / 3.1), .35 * (1 - abs(x1) / 3.1)
    n.viereck((x0, y0, z0), (x1, y1, z1), (x1, y1 - .35, z1), (x0, y0 - .35, z0), glut(EIS3, .9))
kristall(n, (0, .3, .2), (0, .45, 1), 4.2, .55, EIS, WEISS)
fertig(n, "Blatt")

# ---- Prisma: Drehteller mit Griffen und Kristall-Dreieck, zeigt nach vorne (+Y)
n = neu(4)
n.loft([n.ring((0, 0, z), r, 12) for z, r in ((0, 1.0), (.28, .95), (.3, .75), (.62, .7))], bunt(HOLZ), True)
for i in range(4): stange(n, P(i * 90 + 45, .7, .45), P(i * 90 + 45, 1.35, .62), .07, GOLD, 5)
v = [Vector(p) for p in ((-.75, -.55, .7), (.75, -.55, .7), (0, .8, .7))]; o = [Vector((p.x * .82, p.y * .82, 2.9)) for p in v]; sp = Vector((0, 0, 3.4))
for i, c in enumerate((EIS, ROSA, TUERKIS)):
    j = (i + 1) % 3; n.viereck(v[i], v[j], o[j], o[i], hell(c, 1.05)); n.tri(o[i], o[j], sp, hell(c, 1.25))
n.klump((0, .78, 1.75), .2, glut(GOLD), 1, .04)          # Mund des Strahls
for z in (.72, 2.86): n.loft([[Vector((p.x * f, p.y * f, z + dz)) for p in v] for f, dz in ((1.08 if z < 1 else .9, 0), (1.08 if z < 1 else .9, .12))], GOLD, True, True)
fertig(n, "Prisma")

n = neu(5)                    # Mondstein an der Wand: hier kommt das Licht her, schaut nach +Y
n.loft([n.ring((0, y, 1.8), r, 9, 0, (0, 1, 0)) for y, r in ((-.6, 1.2), (.1, 1.1), (.15, .8))], bunt(FELS, FELS2), True)
n.kugel((0, .15, 1.8), .72, 10, 6, glut(lin('fff0b8')))
kristall(n, (-.9, -.2, .2), (-.3, .3, 1), 1.7, .3, LILA, ROSA); kristall(n, (.9, -.2, .1), (.3, .3, 1), 1.4, .3, EIS2, EIS3)
stange(n, (0, -.3, 0), (0, -.3, .9), .55, FELS, 7, .4)
fertig(n, "Quelle")

n = neu(6)                    # das Herz: schwebt über dem Sockel und dreht sich. Ursprung Mitte
k = 8
r = [n.ring((0, 0, z), rr, k, .2) for z, rr in ((-1.7, .02), (-.5, 1.0), (.4, 1.12), (1.9, .02))]
for q, (a, b) in enumerate(zip(r, r[1:])):
    for i in range(k):
        j = (i + 1) % k; n.viereck(a[i], a[j], b[j], b[i], hell((EIS3, ROSA, EIS, LILA)[(i + q) % 4], 1.0 + .1 * q))
fertig(n, "Herz")
n = neu(6)
for q, (a, b) in enumerate(zip(r, r[1:])):
    for i in range(k):
        j = (i + 1) % k; n.viereck(a[i], a[j], b[j], b[i], glut((EIS3, ROSA, EIS, GOLD)[(i + q) % 4], .95))
fertig(n, "HerzAn")

n = neu(7)                    # bunte Strahlen nach oben hinaus, schräg im Kreis (durchsichtiger Stoff im Spiel). Ursprung Herz
for i, c in enumerate((ROSA, GOLD, TUERKIS, EIS2, LILA, lin('9dff8a'))):
    d = P(i * 60, .42, 1).normalized(); q = d.to_track_quat('Z', 'Y')
    a = [q @ Vector((math.cos(k / 6 * TAU) * .25, math.sin(k / 6 * TAU) * .25, 1.2)) for k in range(6)]; b = [q @ Vector((math.cos(k / 6 * TAU) * 2.1, math.sin(k / 6 * TAU) * 2.1, 46)) for k in range(6)]
    for k in range(6):
        j = (k + 1) % 6
        n.v += [a[k], a[j], b[j], a[k], b[j], b[k]]; s = len(n.v) - 6; n.f += [(s, s + 1, s + 2), (s + 3, s + 4, s + 5)]
        n.c += [(*c, 1.0)] * 2
fertig(n, "Strahlen")

n = neu(8)                    # Säge-Tisch: Rinne, in der der Stamm durch das Licht wandert (x = -2.6 bis 2.6)
for x in (-2.3, 0, 2.3):
    for y in (-.45, .45): stange(n, (x, y * 1.2, 0), (x, y, .8), .12, HOLZ, 6)
    brett(n, (x, 0, .8), (0, 1, 0), (1, 0, 0), (1.3, .25, .18), hell(HOLZ, 1.1))
for y in (-.42, .42): stange(n, (-2.7, y, .98), (2.7, y, .98), .12, hell(HOLZ, 1.25), 7)
for x in (-1, 1): stange(n, (x * .35, -.75, 0), (x * .35, -.75, 2.6), .09, GOLD, 6); stange(n, (x * .35, -.75, 2.6), (0, 0, 3.1), .09, GOLD, 6)
n.kugel((0, 0, 3.1), .34, 8, 5, EIS3)
fertig(n, "Tisch")
n = neu(9)                    # Stamm aus Kristallholz (Länge 1 entlang x) und eine leuchtende Scheibe
n.loft([n.ring((x, 0, 0), .34, 9, 0, (1, 0, 0)) for x in (-1.1, 0, 1.1)], bunt(EIS2, FELS), True, True)
fertig(n, "Stamm")
n = neu(10)
n.loft([n.ring((x, 0, 0), r, 9, 0, (1, 0, 0)) for x, r in ((-.09, .34), (.09, .34))], hell(EIS2, .9), True, True)
for x in (-.1, .1): n.loft([n.ring((x, 0, 0), r, 9, 0, (1, 0, 0)) for r in (.28, .16)], glut(EIS3), True); n.loft([n.ring((x * 1.05, 0, 0), .1, 9, 0, (1, 0, 0))], glut(ROSA), True)
fertig(n, "Scheibe")

auf = lambda w: [("Blatt", R(math.radians(-i * 60), 4, 'Z') @ T((0, 5.6, 9.9)) @ R(math.radians(w), 4, 'X')) for i in range(6)]
MIT = lambda w: [("Huelle", EINS), ("Boden", EINS), ("Herz", T((0, 0, 4.2)))] + auf(w)
ende("grotte", 18, MIT(-22), (.35, 1.6, .45), [(.25, 1.6, .35), (.1, 1.6, .02), (.5, .9, 1.4)])
