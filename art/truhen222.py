# Update 222: Truhen zum Aufschlagen (aufhieb.gd). Kasten (U), Deckel (D, Ursprung Mitte unten) und Schloss (S, Ursprung Mitte) einzeln, innen hohl, dazu ein Haufen Gold.
# Vorne = +Y (Godot -Z). Alpha 0 = leuchtet. -> models/truhen222.glb. Vorschau: python art/truhen222.py Ordner
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *

X = Vector((1, 0, 0)); Y = Vector((0, 1, 0)); Z = Vector((0, 0, 1))
INNEN = lin('2a1810'); GOLD = lin('ffc93c'); GOLD2 = lin('d8962a'); EISEN = lin('7d868e'); EISEN2 = lin('565d66'); TINTE = lin('1b1620'); STEIN = lin('9aa09a'); STEIN2 = lin('7b827e')
RUNE = glut(lin('7fe6ff'))
## Name: Breite, Tiefe, Höhe, Deckelhöhe, Holz hell, Holz dunkel, Beschlag, Nieten
ARTEN = {"Schatz": (1.16, .8, .54, .34, lin('a8683a'), lin('8a5230'), EISEN, GOLD),
         "Puzzle": (1.2, .8, .64, .24, lin('b9814a'), lin('9a6537'), GOLD, GOLD2),
         "Nebel": (1.4, .92, .72, .36, lin('5b4a6e'), lin('46395a'), EISEN, RUNE)}


def niete(n, p, r, col): n.klump(p, r, col, 1.0, .05)


for nm, (b, t, h, dh, H1, H2, BES, NIET) in ARTEN.items():
    n = neu(len(nm) + int(b * 50)); w = .07; bh = (h - .06) / 3
    for i in range(3):                                                   # drei Bretter hoch, vorn, hinten und an den Seiten
        z = .06 + bh * (i + .5); c = H1 if i % 2 else H2
        for s in (-1, 1):
            brett(n, (0, s * (t / 2 - w / 2), z), X, Y, (b - .02, w, bh - .012), hell(c, random.uniform(.92, 1.1)))
            brett(n, (s * (b / 2 - w / 2), 0, z), X, Y, (w, t - w * 2, bh - .012), hell(c, random.uniform(.88, 1.02)))
            brett(n, (0, s * (t / 2 - w - .002), z), X, Y, (b - w * 2, .008, bh + .01), INNEN); brett(n, (s * (b / 2 - w - .002), 0, z), X, Y, (.008, t - w * 2, bh + .01), INNEN)
    brett(n, (0, 0, .05), X, Y, (b - .04, t - .04, .06), INNEN)
    for sx in (-1, 1):
        for sy in (-1, 1):                                               # Eckwinkel und Füße
            brett(n, (sx * (b / 2 - .05), sy * (t / 2 - .05), h / 2 + .02), X, Y, (.14, .14, h - .02), BES); n.klump((sx * (b / 2 - .06), sy * (t / 2 - .06), .04), .085, hell(BES, .8), .7)
            for zz in (.16, h - .12): niete(n, (sx * (b / 2 - .06), sy * (t / 2 + .025), zz), .028, NIET)
    if nm != "Puzzle":
        for sx in (-1, 1): brett(n, (sx * b * .24, t / 2, h / 2), X, Y, (.09, .03, h - .04), BES); niete(n, (sx * b * .24, t / 2 + .02, h * .3), .028, NIET)
    else:
        brett(n, (0, t / 2 + .015, .32), X, Y, (.94, .06, .34), STEIN); brett(n, (0, t / 2 + .04, .32), X, Y, (.84, .03, .25), STEIN2)
    for s in (-1, 1): brett(n, (0, s * (t / 2 - .01), h - .035), X, Y, (b - .06, .06, .07), BES); brett(n, (s * (b / 2 - .01), 0, h - .035), X, Y, (.06, t - .06, .07), BES)
    for s in (-1, 1):                                                    # Tragringe an den Seiten
        q = [Vector((s * (b / 2 + .03 + .05 * math.sin(k / 6 * math.pi)), (k / 6 - .5) * .26, h * .62 - .1 * math.sin(k / 6 * math.pi))) for k in range(7)]
        n.rohr(q, [.02] * 7, 5, hell(BES, .85))
    fertig(n, nm + "U")

    n = neu(5); K = 7                                                    # Deckel: gewölbt aus sieben Leisten, unten offen und dunkel
    def bogen(q, k, hh=0.0): a = k / K * math.pi; return Vector((0, -math.cos(a) * t / 2 * q, math.sin(a) * dh * q + .02 + hh))
    def leiste(x0, x1, q, qi, col, boden=True):
        for k in range(K):
            a, e = bogen(q, k), bogen(q, k + 1); ai, ei = bogen(qi, k), bogen(qi, k + 1); c = hell(col(k), random.uniform(.93, 1.08)) if callable(col) else hell(col, .9 + .05 * (k % 3))
            L, Rr = Vector((x0, 0, 0)), Vector((x1, 0, 0))
            n.viereck(a + L, a + Rr, e + Rr, e + L, c)
            if boden: n.viereck(ai + Rr, ai + L, ei + L, ei + Rr, INNEN)
            n.viereck(a + L, e + L, ei + L, ai + L, hell(c, .8)); n.viereck(e + Rr, a + Rr, ai + Rr, ei + Rr, hell(c, .8))
    leiste(-b / 2 + .02, b / 2 - .02, 1.0, .84, lambda k: H1 if k % 2 else H2)
    for s in (-1, 1):                                                    # Stirnseiten
        m = Vector((s * (b / 2 - .05), 0, .02))
        for k in range(K):
            a, e = bogen(.97, k) + Vector((s * (b / 2 - .05), 0, 0)), bogen(.97, k + 1) + Vector((s * (b / 2 - .05), 0, 0))
            n.tri(*((m, e, a) if s > 0 else (m, a, e)), H2); q = X * s * -.02; n.tri(*((m + q, a + q, e + q) if s > 0 else (m + q, e + q, a + q)), INNEN)
        leiste(s * (b / 2 - .06) - .06, s * (b / 2 - .06) + .06, 1.07, .9, BES, False)
        if nm != "Puzzle": leiste(s * b * .24 - .045, s * b * .24 + .045, 1.05, .9, BES, False)
        for k in (1, 3.5, 6): p = bogen(1.1, k); niete(n, (s * (b / 2 - .06), p.y, p.z), .03, NIET)
        brett(n, (0, s * (t / 2 - .02), .03), X, Y, (b - .02, .06, .06), BES)
    if nm == "Nebel": p = bogen(1.08, 3.5); n.klump((0, 0, p.z), .1, RUNE, .7)
    fertig(n, nm + "D")

    n = neu(8); g = 1.0 if nm != "Nebel" else 1.15                       # dickes Vorhängeschloss mit Bügel
    brett(n, (0, -.03, .17 * g), X, Y, (.2 * g, .03, .2 * g), hell(BES, .9))
    q = [Vector((-math.cos(k / 6 * math.pi) * .075 * g, .03, .05 * g + math.sin(k / 6 * math.pi) * .1 * g)) for k in range(7)]
    n.rohr([q[0] - Z * .05] + q + [q[-1] - Z * .05], [.02 * g] * 9, 5, EISEN if nm == "Puzzle" else hell(EISEN, 1.25))
    brett(n, (0, .03, -.06 * g), X, Y, (.24 * g, .1 * g, .2 * g), GOLD if nm != "Nebel" else EISEN2, .9); n.kugel((0, .03 + .052 * g, -.045 * g), .03 * g, 6, 3, TINTE if nm != "Nebel" else RUNE); brett(n, (0, .03 + .05 * g, -.09 * g), X, Y, (.024, .014, .07 * g), TINTE if nm != "Nebel" else RUNE)
    fertig(n, nm + "S")

n = neu(21)                                                              # Goldhaufen, 1 x 0.62 groß
n.loft([[Vector((math.cos(i / 12 * TAU) * .5 * q * random.uniform(.94, 1.04), math.sin(i / 12 * TAU) * .31 * q * random.uniform(.94, 1.04), z)) for i in range(12)] for q, z in ((1, 0), (.86, .09), (.55, .17), (.2, .21))], bunt(GOLD, GOLD2))
for i in range(26):
    a = random.random() * TAU; q = math.sqrt(random.random()) * .88; p = Vector((math.cos(a) * .5 * q, math.sin(a) * .31 * q, .05 + .19 * (1 - q * q))); d = Vector((random.uniform(-.7, .7), random.uniform(-.7, .7), 1)).normalized()
    n.rohr([p, p + d * .02], [.06, .06], 7, hell(GOLD, random.uniform(.9, 1.15)), True, True)
n.klump((.2, .08, .24), .07, glut(lin('ff5a6e')), 1.1); n.klump((-.24, -.05, .22), .06, glut(lin('6ee0ff')), 1.1); fertig(n, "Gold")
n = neu(22); n.rohr([(0, 0, -.02), (0, 0, .02)], [.1, .1], 9, GOLD, True, True); n.rohr([(0, 0, -.024), (0, 0, .024)], [.065, .065], 7, GOLD2, True, True); fertig(n, "Taler")

bild = []
for i, nm in enumerate(ARTEN):
    b, t, h, dh = ARTEN[nm][:4]; x = -2 + 2 * i
    bild += [(nm + "U", T((x, 0, 0))), (nm + "D", T((x, 0, h))), (nm + "S", T((x, t / 2 + .05, h - .08))), (nm + "U", T((x, 2.0, 0))), ("Gold", T((x, 2.0, .3)) @ Matrix.Diagonal((b * .8, t * 1.2, 1, 1))), (nm + "D", T((x, 1.1, .9)) @ R(1.0, 4, 'X')), ("Taler", T((x + .8, 2, .1)))]
ende("truhen222", 0, bild, (.35, 1.5, .8), [(.35, 1.5, .8), (.9, .9, 1.2)])
