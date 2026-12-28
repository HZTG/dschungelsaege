# Update 207: jede Holzart bekommt im Sammelbuch ihr eigenes Bild (icons/ha_N.png): Stammscheibe mit Rinde und Blatt in den Farben der Zone (main.ZONES)
# Aufruf: python art/holzarten207.py [Nummer ...]
import sys, os, re, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
from PIL import Image
W = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
quelle = open(os.path.join(W, "main.gd"), encoding="utf-8").read().split("const ZONES := [")[1].split("\n]")[0]
ZONEN = [None] + [tuple(tuple(map(float, c.split(","))) for c in m) for m in re.findall(r'"bark": Color\(([^)]*)\), "leaf": Color\(([^)]*)\)', quelle)]
TAU = math.tau
ALLE = []

def lin(c): return tuple(((x + .055) / 1.055) ** 2.4 if x > .04 else x / 12.92 for x in c)
def mix(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a, b))
def farbe(c, glut=None): return mat("m%d" % len(bpy.data.materials), c, emit=glut)

def form(pk, c, y=-.5, dick=.12, mitte=(0, 0), gr=1.0, dreh=0.0, glut=None):
    """Umriss (x, z) von vorn, mit Dicke. Größer und dunkler dahinter: der Rand, damit man es auch winzig erkennt"""
    k, s = math.cos(dreh), math.sin(dreh)
    pk = [((x * k - z * s) * gr + mitte[0], (x * s + z * k) * gr + mitte[1]) for x, z in pk]
    ALLE.append(prism(pk, dick, (0, y, 0), farbe(c, glut), plane='XZ'))
    return pk

def blatt(c, a, b, breit, spitz=.45, y=-.5, ader=True, n=7):
    """Blatt von a nach b. spitz: wo es am breitesten ist (0 = am Stiel, 1 = an der Spitze)"""
    dx, dz = b[0] - a[0], b[1] - a[1]; l = math.hypot(dx, dz); nx, nz = -dz / l, dx / l
    def w(t): return breit * math.sin(math.pi * t ** (math.log(.5) / math.log(spitz))) ** .8
    r = [(a[0] + dx * t + nx * w(t), a[1] + dz * t + nz * w(t)) for t in [i / n for i in range(n + 1)]]
    l_ = [(a[0] + dx * t - nx * w(t), a[1] + dz * t - nz * w(t)) for t in [i / n for i in range(n - 1, 0, -1)]]
    form(r + l_, c, y)
    if ader: strich(mix(c, (1, 1, .8), .45), a, (a[0] + dx * .86, a[1] + dz * .86), .035, y - .08)

def strich(c, a, b, breit, y=-.45, glut=None):
    dx, dz = b[0] - a[0], b[1] - a[1]; l = math.hypot(dx, dz) or 1; nx, nz = -dz / l * breit, dx / l * breit
    form([(a[0] + nx, a[1] + nz), (b[0] + nx * .6, b[1] + nz * .6), (b[0] - nx * .6, b[1] - nz * .6), (a[0] - nx, a[1] - nz)], c, y, .08, glut=glut)

def polar(radien, start=TAU / 4): return [(math.cos(start + TAU * i / len(radien)) * r, math.sin(start + TAU * i / len(radien)) * r) for i, r in enumerate(radien)]

def scheibe(z, rinde, hohl=False, glut=None):
    """Stammscheibe: Rinde, helles Holz, Jahresringe"""
    holz = mix(rinde, (1.0, .9, .68), .55 if sum(rinde) > .9 else .34)
    def ring(r, c, y, dick, g=None, k=14):
        ALLE.append(cyl(r, dick, (0, y, 0), farbe(c, g), k, (math.pi / 2, 0, 0)))
    form(polar([1.0 + .05 * math.sin(i * 2.4 + z) for i in range(16)]), rinde, 0, .5)
    ring(.86, holz, -.26, .06)
    if hohl:
        ring(.56, mix(rinde, (0, 0, 0), .55), -.3, .03); return
    for i, r in enumerate((.66, .44, .22)):
        ring(r, glut or mix(holz, rinde, .5), -.3 - i * .04, .03, glut); ring(r - .06, holz, -.32 - i * .04, .03)

def bild(z):
    ALLE.clear(); reset()
    rinde, laub = ZONEN[z][0], ZONEN[z][1]
    hell, dunkel = mix(laub, (1, 1, 1), .28), mix(laub, (0, 0, 0), .3)
    scheibe(z, rinde, z in (1, 13), (1.0, .42, .08) if z == 16 else None)
    if z == 1:                                    # Bambus: hohles Rohr, drei schmale Blätter
        for b, c in (((-.75, -.1), dunkel), ((.95, .0), laub), ((.35, .75), hell)): blatt(c, (.05, -.95), b, .16)
    elif z == 2:                                  # Kiefer: Nadelbüschel
        for i in range(11):
            a = math.radians(15 + 15 * i); strich((dunkel, laub, hell)[i % 3], (.1, -.85), (.1 + math.cos(a) * 1.15, -.85 + math.sin(a) * 1.35), .06, -.45 - i % 3 * .05)
        form(polar([.17] * 8), (.45, .27, .13), -.66, mitte=(.1, -.8))
    elif z == 3:                                  # Baumfarn: gefiederter Wedel
        for i in range(7):
            t = i / 6; p = (-.75 + 1.35 * t, -.85 + 1.35 * t); w = .62 * (1 - t * .75)
            blatt((laub, hell)[i % 2], p, (p[0] - w * .95, p[1] + w * .35), .1, ader=False); blatt((laub, hell)[i % 2], p, (p[0] + w * .35, p[1] - w * .95 + .3 * w), .1, ader=False)
        strich(dunkel, (-.95, -1.0), (.72, .65), .05, -.62)
    elif z == 4: blatt(laub, (-.55, -.95), (.55, .8), .5, .5)            # Gummibaum: ein dickes, rundes Blatt
    elif z == 5:                                  # Banane: langes Blatt mit Schlitzen
        links = []; rechts = []
        for i in range(6):
            t = i / 5; w = .42 * math.sin(math.pi * (t * .86 + .1)); q = -1.0 + 2.0 * t
            links += [(-w, q), (-w * .95, q + .3), (-w * .35, q + .26)]; rechts += [(w, q), (w * .95, q + .3), (w * .35, q + .26)]
        form(links + [(0, 1.35)] + rechts[::-1], laub, dreh=-.75, gr=.85); strich(hell, (-.75, -.85), (.72, .62), .06, -.6)
    elif z == 6:                                  # Teak: zwei breite Blätter
        blatt(dunkel, (0, -.9), (-.8, .5), .36, .55); blatt(laub, (0, -.9), (.75, .55), .4, .55, -.6)
    elif z == 7:                                  # Nebelholz: hängende Bartflechten
        strich(dunkel, (-1.0, .55), (1.0, .7), .09)
        for i in range(6): blatt((laub, hell)[i % 2], (-.8 + .32 * i, .62), (-.86 + .34 * i, -.35 - .45 * (i % 3) / 2), .12, .35, -.52, False)
    elif z == 8:                                  # Orchidee: Blüte mit Lippe
        for a, w in ((90, .24), (215, .22), (325, .22), (10, .36), (170, .36)):
            k = math.radians(a); blatt((hell, laub)[w > .3], (0, 0), (math.cos(k) * .95, math.sin(k) * .95), w, .6, -.5 - (.08 if w > .3 else 0), False)
        form(polar([.3, .24, .3, .24, .3, .24]), (.75, .12, .5), -.7, mitte=(0, -.12)); form(polar([.12] * 6), (1, .85, .25), -.8, mitte=(0, -.02))
    elif z == 9:                                  # Mahagoni: Blattpaare an einem Stiel
        strich(dunkel, (-.1, -1.05), (.1, .5), .05)
        for i, q in enumerate((-.6, -.12, .34)):
            for s in (-1, 1): blatt((laub, hell)[s > 0], (0, q), (s * .8, q + .36), .17, ader=False)
        blatt(laub, (.08, .4), (.16, 1.05), .17, ader=False)
    elif z == 10:                                 # Mangrove: Blattfächer über Stelzwurzeln
        for x in (-.7, -.25, .25, .7): strich(mix(rinde, (0, 0, 0), .35), (x, -1.05), (x * .15, -.15), .08)
        for a, c in ((150, dunkel), (30, dunkel), (90, laub)):
            k = math.radians(a); blatt(c, (0, -.15), (math.cos(k) * .85, -.1 + math.sin(k) * .95), .24, .6)
    elif z == 11:                                 # Liane: Herzblatt an einer Ranke
        form([(0, -.95), (.62, -.2), (.68, .28), (.38, .55), (.08, .42), (0, .2), (-.08, .42), (-.38, .55), (-.68, .28), (-.62, -.2)], laub, gr=1.0)
        for a, b in (((0, .3), (0, -.7)), ((0, .05), (.42, .25)), ((0, .05), (-.42, .25))): strich(hell, a, b, .035, -.6)
        pk = [(-1.0, .95), (-.5, .75), (-.15, .9), (0, .3)]
        for a, b in zip(pk, pk[1:]): strich(dunkel, a, b, .07, -.55)
    elif z == 12:                                 # Ebenholz: gekreuzte Lanzen, dazu fast schwarzes Holz
        blatt(laub, (-.7, -.85), (.7, .85), .22); blatt(hell, (.7, -.85), (-.7, .85), .22, y=-.6)
    elif z == 13:                                 # Schluchtbambus: Halm mit Knoten
        for q in (-.95, -.3, .35): form([(-.2, q), (.2, q), (.17, q + .6), (-.17, q + .6)], laub, -.55, .2); strich(dunkel, (-.24, q + .62), (.24, q + .62), .05, -.7)
        blatt(dunkel, (.15, .3), (.95, .75), .14); blatt(dunkel, (-.15, -.3), (-.95, .15), .14)
    elif z == 14:                                 # Ahorn
        h = [(0, -.55), (.12, -.5), (.62, -.62), (.52, -.35), (.98, .05), (.72, .12), (.78, .38), (.42, .2), (.36, .3), (.42, .72), (.2, .6), (0, 1.0)]
        form(h + [(-x, y) for x, y in h[1:-1]][::-1], laub); strich(dunkel, (0, -1.0), (0, .55), .05, -.6)
        for s in (-1, 1): strich(dunkel, (0, -.35), (s * .6, .1), .035, -.6)
    elif z == 15:                                 # Ufermangrove: Blätter und hängende Keimlinge
        blatt(laub, (0, .1), (-.9, .5), .24); blatt(laub, (0, .1), (.9, .5), .24); blatt(hell, (0, .1), (0, 1.0), .22)
        for x, l in ((-.35, .75), (0, 1.1), (.35, .85)): blatt((.75, .35, .2), (x, .1), (x, .1 - l), .1, .7, -.6, False)
    elif z == 16:                                 # Glutholz: Flamme
        form([(-.5, -.8), (-.68, -.2), (-.45, .15), (-.35, -.1), (-.15, .45), (.05, 1.0), (.3, .4), (.42, .05), (.55, .3), (.7, -.25), (.5, -.8), (0, -1.0)], laub, glut=lin((.9, .22, .03)))
        form([(-.25, -.75), (-.32, -.3), (0, .3), (.18, -.15), (.33, -.35), (.25, -.75), (0, -.88)], (1, .85, .3), -.62, glut=lin((1, .7, .15)))
    elif z == 17:                                 # Aschholz: kahler Zweig mit Ascheflocken
        for a, b, w in (((-.1, -1.05), (0, .9), .09), ((-.05, -.3), (.65, .3), .06), ((0, 0), (-.65, .55), .06), ((.3, 0), (.75, -.1), .05), ((-.35, .3), (-.75, .15), .05)): strich((.16, .14, .14), a, b, w, -.5)
        for i, p in enumerate(((.75, .55), (-.8, .8), (.3, .85), (-.6, -.35), (.7, -.55))): form(polar([.15, .1, .14, .09, .13]), hell, -.6, mitte=p, dreh=i)
    elif z == 18:                                 # Kristallholz: Kristall-Spitzen
        for x, h, d, w in ((-.42, 1.0, .45, .2), (.42, 1.1, -.42, .2), (0, 1.75, 0, .27)):
            form([(-w, 0), (-w, h * .75), (0, h), (0, 0)], hell, -.5 - (d == 0) * .1, .2, (x * .6, -.85), 1, d); form([(0, 0), (0, h), (w, h * .75), (w, 0)], dunkel, -.5 - (d == 0) * .1, .2, (x * .6, -.85), 1, d)
    elif z == 19:                                 # Mondholz: Leuchtpilz
        form([(-.17, -1.0), (.17, -1.0), (.12, .1), (-.12, .1)], (.85, .88, 1), -.5); form([(-.85, 0), (-.7, .45), (-.3, .78), (.3, .78), (.7, .45), (.85, 0), (.4, -.12), (-.4, -.12)], laub, -.6, glut=lin((.12, .2, .6)))
        for x, q, r in ((-.4, .25, .13), (.1, .5, .15), (.48, .2, .11)): form(polar([r] * 7), (.85, .95, 1), -.7, mitte=(x, q), glut=lin((.5, .7, 1)))
    elif z == 20:                                 # Wolkenholz: Wolke
        for x, q, r in ((-.5, -.1, .38), (.5, -.12, .4), (0, .15, .52), (-.15, -.2, .38), (.2, -.2, .38)): ALLE.append(ico(r, (x, -.55, q), farbe(mix(laub, (1, 1, 1), .55)), 2, (1, .5, 1)))
        for x in (-.5, 0, .5): strich((.45, .7, .85), (x, -.6), (x - .1, -.92), .06, -.55)
    elif z == 21:                                 # Kirsche: Blüte mit eingekerbten Blättern
        for i in range(5):
            form([(0, .05), (.3, .4), (.34, .75), (.14, .92), (0, .78), (-.14, .92), (-.34, .75), (-.3, .4)], (laub, hell)[i % 2], -.5 - i % 2 * .04, dreh=TAU * i / 5)
        form(polar([.24, .14] * 5), (.85, .25, .42), -.65); form(polar([.1] * 6), (1, .85, .3), -.75)
    elif z == 22:                                 # Goldholz: Ginkgo-Fächer
        f = [(0, -.45)] + [(math.cos(math.radians(a)) * r, -.45 + math.sin(math.radians(a)) * r) for a, r in ((15, .95), (28, 1.12), (42, 1.15), (56, 1.22), (70, 1.25), (84, 1.2), (90, .7), (96, 1.2), (110, 1.25), (124, 1.22), (138, 1.15), (152, 1.12), (165, .95))]
        form(f, laub); strich(dunkel, (0, -1.05), (0, -.4), .06, -.55)
        for a in (35, 65, 115, 145): strich(dunkel, (0, -.4), (math.cos(math.radians(a)) * .85, -.45 + math.sin(math.radians(a)) * .9), .03, -.6)
    elif z == 23:                                 # Sternholz
        form(polar([1.02, .44] * 5), (1.0, .88, .4), glut=lin((.5, .36, .06))); form(polar([.62, .27] * 5), laub, -.62)
    elif z == 24:                                 # Prismenholz: geschliffener Stein in Regenbogenfarben
        r = polar([.95] * 8, TAU / 16)
        for i, c in enumerate(((1, .45, .45), (1, .75, .35), (1, .95, .45), (.5, .9, .5), (.4, .9, .9), (.45, .6, 1), (.7, .5, 1), (1, .55, .85))): form([(0, 0), r[i], r[(i + 1) % 8]], c)
        form(polar([.45] * 8, TAU / 16), (1, 1, 1), -.6)
    elif z == 25:                                 # Uraltholz: Eichenblatt
        h = [(0, -.75), (.12, -.6), (.42, -.55), (.3, -.32), (.62, -.12), (.42, .08), (.62, .38), (.34, .48), (.3, .8), (0, .98)]
        form(h + [(-x, y) for x, y in h[1:-1]][::-1], laub); strich(hell, (0, -1.05), (0, .75), .05, -.6)
        for q in (-.3, .12, .5):
            for s in (-1, 1): strich(hell, (0, q - .15), (s * .36, q + .08), .03, -.6)
    elif z == 27:                                 # Steinholz: versteinerte Schnecke
        pk = [(math.cos(a) * (.12 + .1 * a), math.sin(a) * (.12 + .1 * a)) for a in [i * TAU / 10 for i in range(14)]]
        for i, (a, b) in enumerate(zip(pk, pk[1:])): strich((.42, .39, .34), a, b, .09 + i * .008, -.5)
    elif z == 28:                                 # Schneetanne
        form([(-.12, -1.0), (.12, -1.0), (.12, -.6), (-.12, -.6)], (.35, .22, .14))
        for q, w, y in ((-.7, .78, -.5), (-.2, .6, -.56), (.28, .42, -.62)): form([(-w, q), (w, q), (0, q + .75)], laub, y); form([(-w * .45, q + .42), (-.12, q + .3), (.1, q + .4), (w * .45, q + .42), (0, q + .77)], (1, 1, 1), y - .05)
    pfad = os.path.join(W, "icons", "ha_%d.png" % z)
    render_icon(pfad, list(ALLE), 200, (.12, -1.6, .1), 70)
    im = Image.open(pfad); x0, y0, x1, y1 = im.getbbox(); r = max(x1 - x0, y1 - y0) / 2 + 2; x, y = (x0 + x1) / 2, (y0 + y1) / 2  # ohne leeren Rand, damit es auch winzig zu erkennen ist
    im.crop((round(x - r), round(y - r), round(x + r), round(y + r))).resize((128, 128), Image.LANCZOS).save(pfad)

for z in [int(a) for a in sys.argv[1:]] or [z for z in range(1, 29) if z != 26]: bild(z)
