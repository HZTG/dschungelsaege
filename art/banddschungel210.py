# Runde 210: Dschungel-Publikum (banddschungel.gd) -> models/banddschungel210.glb und icons/bd_<Nr>.png
# Zwölf scheue Tiere auf ihrem Baumstumpf am Rand vom Konzertsaal, jedes ein Netz mit einem Material. Dazu die Augen im Dunkeln und das Nordlicht.
# Ursprung = Boden unter dem Stumpf, vorne = Blender +Y (Godot -Z). Aufruf: python art/banddschungel210.py [Ordner für Vorschau-Bilder]
from kit183 import *

X, Y = Vector((1, 0, 0)), Vector((0, 1, 0))
WEISS = lin('fff8ea'); DUNKEL = lin('241a1c'); HOLZ = lin('8a5a34'); HOLZ2 = lin('6b4226'); RING = lin('e2b27a'); MOOS = lin('5fae4c')
ROSA = lin('f08aa4'); GOLD = lin('f3bd3c'); ROT = lin('d8463c'); CREME = lin('f6e2bd')
H = 1.0   # Höhe vom Stumpf


def z_(p, *a): return Vector((p[0], p[1], p[2] + H))
def flach(n, r, d, m, achse, col, k=12): n.loft([n.ring(z_(m) - Vector(achse) * d / 2, r, k, 0, achse), n.ring(z_(m) + Vector(achse) * d / 2, r, k, 0, achse)], col, True, True)
def R_(n, pfad, radien, col, k=9): n.rohr([z_(p) for p in pfad], radien, k, col, True, True)
def K(n, m, r, col, platt=1.0, k=12, s=8): n.kugel(z_(m), r, k, s, col, platt=platt)
def kl(n, m, r, col, platt=1.0): n.klump(z_(m), r, col, platt, .03)
def B(n, m, x, y, g, col, v=1.0): brett(n, z_(m), x, y, g, col, v)
def bl(n, p, d, l, b, col, kn=.25): n.blatt(z_(p), d, l, b, col, kn)


def stumpf(n):
    n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .1 * (i % 3 == 0) * (z < .2)), 12) for z, r in ((-.1, .72), (.12, .58), (H - .05, .52), (H, .5))], bunt(HOLZ, HOLZ2), False)
    n.loft([n.ring((0, 0, H), r, 12) for r in (.5, .36, .22, .02)], lambda p: hell(RING, .86 if .22 < math.hypot(p.x, p.y) < .36 else 1.05), False)
    for a in (.6, 2.3, 4.4): n.klump((math.cos(a) * .52, math.sin(a) * .52, random.uniform(.2, .8)), .12, MOOS, .7, .1)


def augen(n, x, y, z, r, weiss=WEISS):
    for s in (-1, 1): kl(n, (s * x, y, z), r, weiss); kl(n, (s * x * .93, y + r * .72, z), r * .56, DUNKEL); kl(n, (s * x * .93 + r * .2, y + r * 1.16, z + r * .22), r * .16, WEISS)
def mund(n, y, z, b=.1): R_(n, [(-b, y - .02, z + .03), (0, y, z - .02), (b, y - .02, z + .03)], [.014, .02, .014], DUNKEL, 5)
def arm_ab(n, k):   # Runde 215: Alpha .75 = Arm. Hält sich das Tier die Ohren zu, versteckt der Shader ihn, und die Arme aus art/bandohren215.py kommen
    for i in range(k, len(n.c)): n.c[i] = (*n.c[i][:3], .75)
def arme(n, col, x=.3, z=.62, hand=None, hoch=.25, r=.09):
    k = len(n.c)
    for s in (-1, 1): R_(n, [(s * x, .05, z), (s * (x + .2), .16, z + .03), (s * (x + .26), .24, z + hoch)], [r, r * .9, r * .8], col, 7); kl(n, (s * (x + .27), .25, z + hoch + .05), r * 1.15, hand or DUNKEL)
    arm_ab(n, k)
def fuesse(n, col, x=.17, y=.26, r=.12):
    for s in (-1, 1): R_(n, [(s * x, 0, .09), (s * x, y, .07)], [r, r * .8], col, 8)


def igel(n):
    BR, BR2, G = lin('6f4a35'), lin('4d3226'), lin('f0cfa2')
    R_(n, [(0, 0, 0), (0, 0, .2), (0, 0, .55), (0, .02, .78)], [.3, .4, .38, .24], lambda p: hell(G if p.y > .16 else BR, random.uniform(.92, 1.08)), 12)
    K(n, (0, .08, .86), .3, lambda p: hell(G if p.y > .2 and p.z < H + 1.02 else BR, random.uniform(.95, 1.06)))
    R_(n, [(0, .3, .84), (0, .46, .82)], [.13, .05], G); kl(n, (0, .5, .83), .07, DUNKEL)
    for i in range(110):   # Stacheln hinten und oben
        a, h = random.uniform(math.pi * .93, math.pi * 2.07), random.uniform(.08, 1.18); r = .36 if h < .7 else .26 * max(.35, 1.25 - h)
        p = Vector((math.cos(a) * r, math.sin(a) * r + .02, h)); d = Vector((math.cos(a), math.sin(a), .45 + max(0, h - .7) * 2)).normalized()
        R_(n, [p, p + d * .24], [.05, .004], hell(random.choice((BR, BR2, CREME)), random.uniform(.8, 1.1)), 4)
    augen(n, .12, .33, .95, .065); arme(n, bunt(G), .32, .5, G, .2, .07); fuesse(n, bunt(G))


def faultier(n):
    F, F2, G = lin('9c8468'), lin('7d6750'), lin('ecd7b0'); M_ = lin('5a4334')
    R_(n, [(0, 0, 0), (0, 0, .25), (0, 0, .65), (0, .02, .85)], [.34, .4, .32, .2], lambda p: hell(G if p.y > .2 else random.choice((F, F2)), random.uniform(.92, 1.08)), 12)
    K(n, (0, .06, 1.02), .33, lambda p: hell(G if p.y > .16 else F, random.uniform(.94, 1.06)), .88)
    for s in (-1, 1): R_(n, [(s * .06, .34, 1.06), (s * .15, .34, 1.04), (s * .27, .24, .97)], [.05, .09, .04], M_, 7)
    augen(n, .13, .38, 1.05, .055); kl(n, (0, .4, .98), .07, DUNKEL, .7); mund(n, .37, .87, .13)
    ab = len(n.c)
    for s in (-1, 1):   # lange Arme hängen am Ast über dem Kopf
        R_(n, [(s * .26, .02, .72), (s * .5, .06, .95), (s * .42, .1, 1.36), (s * .34, .1, 1.62)], [.12, .1, .09, .08], bunt(F, F2), 8)
        for k in (-1, 0, 1): R_(n, [(s * .34 + k * .05, .14, 1.62), (s * .34 + k * .05, .2, 1.76), (s * .34 + k * .05, .06, 1.84)], [.025, .022, .008], CREME, 4)
    R_(n, [(-.72, .08, 1.74), (.75, .08, 1.68)], [.06, .05], HOLZ2, 7); bl(n, (.72, .08, 1.7), (.6, .2, .7), .34, .2, MOOS); bl(n, (-.7, .08, 1.74), (-.7, .1, .5), .3, .18, MOOS); arm_ab(n, ab); fuesse(n, bunt(F2), .2)


def fuchs(n):
    O, O2 = lin('e8762c'), lin('c95a1c')
    R_(n, [(0, 0, 0), (0, 0, .2), (0, 0, .55), (0, .02, .74)], [.27, .32, .25, .14], lambda p: hell(WEISS if p.y > .16 else random.choice((O, O2)), random.uniform(.93, 1.06)), 11)
    K(n, (0, .06, .92), .28, lambda p: hell(WEISS if p.y > .12 and p.z < H + .88 else O, random.uniform(.94, 1.07)), .9)
    R_(n, [(0, .26, .87), (0, .5, .82)], [.13, .045], lambda p: WEISS if p.z < H + .84 else O); kl(n, (0, .53, .84), .055, DUNKEL)
    for s in (-1, 1):
        R_(n, [(s * .17, .02, 1.08), (s * .23, .0, 1.38)], [.13, .012], lambda p: DUNKEL if p.z > H + 1.27 else O, 5); R_(n, [(s * .17, .07, 1.1), (s * .22, .05, 1.28)], [.07, .01], ROSA, 4)
    augen(n, .11, .29, .98, .06); arme(n, bunt(O), .25, .56, DUNKEL, .3, .075); fuesse(n, DUNKEL, .15, .22, .1)
    R_(n, [(.1, -.2, .12), (.42, -.42, .3), (.6, -.4, .7), (.52, -.32, 1.08), (.46, -.3, 1.24)], [.09, .19, .23, .15, .01], lambda p: hell(WEISS if p.z > H + .95 else O, random.uniform(.92, 1.08)), 9)


def elefant(n):
    G, G2 = lin('8fa6bd'), lin('7890aa')
    R_(n, [(0, -.03, 0), (0, -.03, .25), (0, -.02, .62), (0, 0, .82)], [.38, .46, .38, .22], bunt(G, G2, a=.94, b=1.06), 13)
    K(n, (0, .08, 1.02), .36, bunt(G, a=.95, b=1.06))
    R_(n, [(0, .38, .98), (0, .58, .86), (0, .68, 1.02), (0, .66, 1.28), (0, .78, 1.42)], [.13, .11, .09, .08, .095], bunt(G, G2), 9)
    for s in (-1, 1):
        n.loft([[z_(((s * (.3 + .27 * (1 - math.cos(a))) * 1.0), -.02 + .1 * k * f + .06 * math.sin(a), 1.05 + .4 * f * math.sin(a))) for a in [TAU * i / 10 for i in range(10)]] for k, f in ((0, .8), (1, 1.0), (1.5, .75), (1.7, .05))], lambda p: hell(ROSA if p.y > .1 else G, random.uniform(.93, 1.05)), True, True)
        R_(n, [(s * .15, .34, .84), (s * .2, .52, .8), (s * .2, .6, .88)], [.045, .035, .01], WEISS, 6)
    augen(n, .17, .36, 1.12, .062); arme(n, bunt(G), .36, .55, G2, .15, .12); fuesse(n, bunt(G2), .22, .24, .16)


def gorilla(n):
    S, S2, H_ = lin('4a4658'), lin('393546'), lin('8f7f86')
    R_(n, [(0, 0, 0), (0, 0, .2), (0, .02, .65), (0, .02, .88)], [.36, .44, .5, .26], lambda p: hell(H_ if p.y > .28 and p.z > H + .32 else random.choice((S, S2)), random.uniform(.9, 1.12)), 12)
    K(n, (0, .1, 1.08), .3, lambda p: hell(H_ if p.y > .24 and p.z < H + 1.2 else S, random.uniform(.94, 1.06)), 1.05); K(n, (0, .3, .98), .17, bunt(H_, a=.96, b=1.04), .8, 9, 6)
    R_(n, [(-.2, .34, 1.19), (0, .39, 1.21), (.2, .34, 1.19)], [.05, .07, .05], S2, 7); augen(n, .1, .36, 1.11, .052); mund(n, .47, .95, .1)
    for s in (-1, 1): kl(n, (s * .05, .47, 1.02), .025, DUNKEL); kl(n, (s * .3, .06, 1.1), .08, H_)
    ab = len(n.c)
    for s in (-1, 1): R_(n, [(s * .42, .02, .74), (s * .68, .14, .55), (s * .42, .44, .5 + .12 * s)], [.16, .15, .11], bunt(S, S2), 9); K(n, (s * .33, .5, .54 + .12 * s), .13, bunt(H_), 1.0, 8, 5)
    arm_ab(n, ab); fuesse(n, bunt(S2), .22, .28, .15)


def schlange(n):
    G, G2 = lin('58b84e'), lin('f0d24a')
    def f(p): return hell(G2 if int(math.atan2(p.y, p.x) * 3 + p.z * 9 + 20) % 3 == 0 else G, random.uniform(.93, 1.07))
    for k in range(3): R_(n, [(math.cos(a) * (.4 - .07 * k), math.sin(a) * (.4 - .07 * k), .13 + .2 * k + .2 * a / TAU) for a in [TAU * i / 14 for i in range(15)]], [.13 - .012 * k] * 15, f, 8)
    R_(n, [(.26, 0, .7), (.1, -.12, .85), (-.12, -.06, 1.05), (-.06, .06, 1.28), (0, .12, 1.42)], [.11, .11, .11, .12, .13], f, 9)
    K(n, (0, .2, 1.48), .22, bunt(G), .75); R_(n, [(0, .34, 1.45), (0, .52, 1.43)], [.16, .1], bunt(G), 9); augen(n, .13, .32, 1.6, .075, lin('fff2a0')); mund(n, .6, 1.42, .1)
    R_(n, [(0, .6, 1.4), (0, .76, 1.36)], [.014, .014], ROT, 4)
    for s in (-1, 1): R_(n, [(0, .76, 1.36), (s * .06, .86, 1.38)], [.013, .004], ROT, 4)
    R_(n, [(-.2, .2, 1.68), (0, .14, 1.72), (.2, .2, 1.68)], [.05, .06, .05], ROT, 6)


def pfau(n):
    BL, T, G = lin('2f6fd0'), lin('1fa99a'), lin('3f9a4a')
    for r, z0, brei, cs in ((1.02, .5, 13, (G, T)), (.76, .5, 9, (T, G))):
        for i in range(brei):
            a = math.radians(-14 + 208 * i / (brei - 1)); d = Vector((math.cos(a), 0, math.sin(a))); p = Vector((0, -.2 + (.06 if r < 1 else 0), z0)); q = Vector((-d.z, 0, d.x)); y = .02 * (i % 2)
            ps = [p + d * r * t + q * b * r * s + Vector((0, y, 0)) for t, b, s in ((.1, .02, 1), (.8, .15, 1), (.98, .1, 1), (1.05, .0, 1), (.98, .1, -1), (.8, .15, -1), (.1, .02, -1))]
            m = z_(p + d * r * .7)
            for u, v in zip(ps, ps[1:] + ps[:1]): n.tri(m, z_(u), z_(v), hell(cs[i % 2], random.uniform(.92, 1.1)))
            for k, (rr, c) in enumerate(((.105, GOLD), (.07, BL), (.035, lin('152a66')))): flach(n, rr * r ** .5, .02, p + d * r * .86 + Vector((0, y + .02 + .015 * k, 0)), Y, c, 8)
    R_(n, [(0, -.05, .12), (0, 0, .34), (0, .06, .62), (0, .1, .9), (0, .14, 1.12)], [.15, .27, .2, .11, .1], bunt(BL, T, a=.95, b=1.08), 11); K(n, (0, .16, 1.2), .16, bunt(BL))
    R_(n, [(0, .28, 1.18), (0, .42, 1.14)], [.055, .008], GOLD, 6); augen(n, .09, .27, 1.25, .042)
    for k in (-1, 0, 1): R_(n, [(k * .03, .12, 1.34), (k * .1, .08, 1.5)], [.01, .01], BL, 4); kl(n, (k * .1, .08, 1.53), .035, GOLD)
    for s in (-1, 1): R_(n, [(s * .09, .02, .2), (s * .09, .04, .0)], [.03, .03], GOLD, 5); B(n, (s * .09, .12, .02), X, Y, (.12, .2, .03), GOLD, .7)


def fledermaus(n):
    V, V2, R0 = lin('7a5aa8'), lin('5a4084'), lin('c58fd0')
    R_(n, [(0, 0, .02), (0, 0, .25), (0, 0, .62), (0, .02, .8)], [.2, .28, .25, .15], lambda p: hell(R0 if p.y > .15 else random.choice((V, V2)), random.uniform(.93, 1.08)), 11)
    K(n, (0, .05, .98), .28, bunt(V, a=.94, b=1.08), .95)
    for s in (-1, 1):
        R_(n, [(s * .15, .0, 1.14), (s * .3, -.02, 1.58)], [.15, .02], bunt(V), 6); R_(n, [(s * .16, .07, 1.17), (s * .28, .05, 1.48)], [.08, .01], R0, 5)
        p = [(s * .22, -.04, .74), (s * .62, -.08, 1.16), (s * 1.12, -.04, 1.02), (s * 1.02, .02, .62), (s * .78, .0, .74), (s * .66, .0, .44), (s * .46, -.02, .56), (s * .24, -.03, .3)]
        for q in range(1, 7): n.tri(z_(p[0]), z_(p[q]), z_(p[q + 1]), hell(R0 if q % 2 else V, .95)); n.tri(z_(Vector(p[0]) - Y * .02), z_(Vector(p[q + 1]) - Y * .02), z_(Vector(p[q]) - Y * .02), V2)
        for a, b in ((0, 1), (1, 2), (1, 3), (1, 5)): R_(n, [p[a], p[b]], [.03, .018], V2, 5)
        R_(n, [(s * .06, .29, .86), (s * .06, .32, .78)], [.025, .004], WEISS, 4)
    augen(n, .12, .27, 1.02, .08, lin('fff2a0')); kl(n, (0, .33, .94), .045, ROSA); fuesse(n, bunt(V2), .1, .16, .08)


def krokodil(n):
    G, G2, C = lin('4f9a48'), lin('3b7a3a'), lin('e6e09a')
    R_(n, [(0, -.02, 0), (0, 0, .25), (0, .02, .7), (0, .04, .95)], [.33, .38, .3, .22], lambda p: hell(C if p.y > .16 else random.choice((G, G2)), random.uniform(.93, 1.07)), 12)
    K(n, (0, .08, 1.08), .27, bunt(G), .85); R_(n, [(0, .22, 1.12), (0, .5, 1.16), (0, .84, 1.18)], [.21, .17, .13], bunt(G), 9); R_(n, [(0, .2, .98), (0, .5, .92), (0, .78, .9)], [.17, .13, .1], lambda p: hell(C if p.z < H + .9 else ROSA, 1), 9)
    for s in (-1, 1):
        kl(n, (s * .07, .92, 1.28), .045, G2)
        for k in range(5): R_(n, [(s * (.14 - .012 * k), .42 + .1 * k, 1.06), (s * (.14 - .012 * k), .42 + .1 * k, .97)], [.03, .003], WEISS, 4)
    augen(n, .13, .2, 1.32, .085); arme(n, bunt(G), .3, .62, G2, .28, .09); fuesse(n, bunt(G2), .19, .28, .13)
    for k in range(6): R_(n, [(0, -.28 + .02 * k, .3 + .16 * k), (0, -.44 + .03 * k, .36 + .16 * k)], [.09, .005], G2, 4)
    R_(n, [(0, -.25, .15), (.35, -.45, .12), (.75, -.3, .2), (.85, -.1, .42)], [.22, .16, .09, .01], bunt(G, G2), 8)


def tiger(n):
    O, S = lin('f0952e'), lin('3a2420')
    def f(p): return hell(WEISS if p.y > .2 and p.z < H + .7 else S if int(p.z * 11 + abs(p.x) * 5) % 3 == 0 else O, random.uniform(.94, 1.07))
    R_(n, [(0, 0, 0), (0, 0, .1), (0, 0, .2), (0, 0, .3), (0, 0, .4), (0, 0, .5), (0, .01, .6), (0, .02, .7), (0, .02, .8)], [.3, .36, .39, .39, .37, .35, .32, .27, .2], f, 13)
    K(n, (0, .08, 1.02), .35, lambda p: hell(S if abs(p.x) > .17 and int(p.z * 13) % 3 == 0 or abs(p.x) < .06 and p.z > H + 1.2 else O, random.uniform(.95, 1.05)), .9, 14, 10)
    for s in (-1, 1): K(n, (s * .09, .38, .94), .115, WEISS, .8, 9, 6); K(n, (s * .26, .02, 1.28), .12, bunt(O), 1.0, 8, 6); kl(n, (s * .26, .1, 1.28), .065, WEISS)
    kl(n, (0, .49, 1.0), .055, ROSA, .8); augen(n, .14, .35, 1.12, .068); arme(n, bunt(O), .32, .58, WEISS, .3, .1); fuesse(n, bunt(O), .19, .28, .13)
    R_(n, [(-.1, -.25, .12), (-.5, -.4, .2), (-.66, -.35, .6), (-.56, -.3, .95)], [.07, .07, .065, .05], lambda p: S if int(p.z * 9 + 20) % 2 else O, 7)


def flamingo(n):
    P_, P2 = lin('f77f9f'), lin('e85f86')
    R_(n, [(.04, 0, 0), (.04, 0, .62)], [.03, .035], P2, 6); B(n, (.04, .06, .02), X, Y, (.16, .24, .03), P2, .8)
    R_(n, [(-.08, 0, .66), (-.16, .2, .46), (-.02, .02, .36)], [.035, .035, .03], P2, 6)
    R_(n, [(0, -.42, .84), (0, -.2, .78), (0, .06, .78), (0, .22, .86)], [.05, .23, .25, .12], bunt(P_, P2), 11)
    R_(n, [(0, .2, .86), (0, .4, 1.0), (0, .36, 1.22), (0, .2, 1.4), (0, .22, 1.62), (0, .36, 1.7)], [.1, .075, .065, .06, .07, .09], bunt(P_, a=.95, b=1.06), 9)
    K(n, (0, .38, 1.7), .13, bunt(P_)); R_(n, [(0, .48, 1.7), (0, .64, 1.66), (0, .7, 1.52)], [.07, .055, .012], lambda p: DUNKEL if p.z < H + 1.62 else CREME, 7); augen(n, .1, .43, 1.75, .042)
    for s in (-1, 1):
        for k in range(4): bl(n, (s * .2, .08 - .1 * k, .86), (s * 1.0, -.35 - .1 * k, .75 - .25 * k), .5, .2, P2 if k % 2 else P_)
    for k in range(3): bl(n, (0, -.38, .86), (.3 * (k - 1), -1, .5), .34, .16, P2)
    for k in range(5): n.blatt(z_((0, .36, 1.8)), (math.cos(k * 1.26) * .6, math.sin(k * 1.26) * .6, 1), .2, .1, GOLD if k % 2 else ROT)


def schildkroete(n):
    G, P1, P2, C = lin('86b65a'), lin('8a5a34'), lin('5f7d3a'), lin('f0e0a4')
    K(n, (0, -.12, .5), .5, lambda p: hell(random.choice((P1, P2)), random.uniform(.85, 1.15)), 1.02, 8, 6)
    R_(n, [(0, .02, .05), (0, .16, .2), (0, .2, .5), (0, .14, .84)], [.2, .33, .35, .2], bunt(C, a=.9, b=1.05), 10)
    R_(n, [(0, .1, .84), (0, .14, 1.04)], [.13, .12], bunt(G)); K(n, (0, .2, 1.2), .25, bunt(G, a=.95, b=1.06), .9); augen(n, .12, .38, 1.27, .07); mund(n, .44, 1.12, .12)
    for s in (-1, 1): R_(n, [(s * .11 - .05, .47, 1.27), (s * .11 + .05, .47, 1.27)], [.012, .012], DUNKEL, 4); [R_(n, [(s * .115 + math.cos(a) * .1, .46, 1.27 + math.sin(a) * .1), (s * .115 + math.cos(a + .79) * .1, .46, 1.27 + math.sin(a + .79) * .1)], [.014, .014], ROT, 4) for a in [TAU * i / 8 for i in range(8)]]
    arme(n, bunt(G), .32, .6, G, .22, .1); fuesse(n, bunt(G), .22, .3, .14); R_(n, [(0, -.5, .18), (0, -.72, .1)], [.07, .01], G, 5)


TIERE = [igel, faultier, fuchs, elefant, gorilla, schlange, pfau, fledermaus, krokodil, tiger, flamingo, schildkroete]
for i, f in enumerate(TIERE):
    n = neu(210 + i); stumpf(n); f(n); fertig(n, "Tier%d" % i)
n = neu(230)   # zwei Augen im Dunkeln, Ursprung in der Mitte
for s in (-1, 1): n.kugel((s * .17, 0, 0), .1, 8, 5, glut(lin('ffe36e')), platt=1.15); n.klump((s * .17, .09, 0), .05, DUNKEL, 1.5, .02)
fertig(n, "Augen")
print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "banddschungel210.glb"), list(out.values()))
if len(sys.argv) > 1:
    objs = []
    for i in range(12):
        k = out["Tier%d" % i].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = T(((i % 6) * 2.3, 0, -(i // 6) * 3.0)); objs.append(k)
    render_icon(os.path.join(sys.argv[1], "tiere.png"), objs, 1400, cam_dir=(.12, 1.6, .18))
    sys.exit()
for i in range(12):
    p = os.path.join(D, "..", "icons", "bd_%d.png" % i); render_icon(p, [out["Tier%d" % i]], 480, cam_dir=(.25, 1.6, .2))
    subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); b = b.crop((0, 0, b.width, int(b.height * .72))); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", p])
