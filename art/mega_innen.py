# Update 185: der Mega-Baum innen: Höhle, Böden, Wege, Aufzug und alles zum Anpacken -> models/mega_innen.glb
# Ohne "lokal" im Kommentar: Ursprung Stamm-Mitte am Boden. Aufruf: python art/mega_innen.py [Ordner für Vorschau-Bilder]
import mega_basis as B
from mega_basis import *
start("MegaInnen")
SPI = 36
TUEREN = [(0, 3.3, 0, 7.6), (KORB_W, 1.9, 26, 30.8), (KORB_W, 1.9, 52, 56.8), (200, 2.4, 52, 57.2)]


def in_tuer(w, h): return any(u - .1 <= h <= o and ab(w, tw) / 57.3 * RI(h) < b + .5 for tw, b, u, o in TUEREN)


# ---------------------------------------------------------------- Innenwand mit Rillen, Türgänge
n = neu(1900); HI = [0, 2.5, 5, 7.6, 10.5, 14, 18, 22, 26, 28.4, 30.8, 35, 40, 46, 52, 54.6, 57.2, 61, 65, 69, 72, 75, 77.5, 79.3]
g = [[P(i * 360 / SPI + h * .8 * 0, RI(h) * (1 + (.03 if i % 2 else -.025)) + random.uniform(-.15, .15), h) for i in range(SPI)] for h in HI]
for a, b in zip(g, g[1:]):
    for i in range(SPI):
        j = (i + 1) % SPI; m = (a[i] + a[j] + b[i] + b[j]) / 4; w = math.degrees(math.atan2(m.x, m.y))
        if in_tuer(w, m.z): continue
        c = mix(INNENT, INNENH, (.75 if i % 2 else .3) + random.uniform(-.15, .2)); c = mix(c, lin('c9823c'), .4) if 26 < m.z < 52 else c   # Harzkammer: honiggelb
        n.viereck(a[j], a[i], b[i], b[j], hell(c, random.uniform(.88, 1.1)))
fertig(n, "MIWand")
n = neu(1901)
for tw, bb, u, o in TUEREN:
    def bogen_(r): return [P(tw, r) + quer(tw) * (-math.cos(math.pi * t / 8) * (bb + .3)) + HOCH * (u - .05 + (o - u + .1) * math.sin(math.pi * t / 8) ** .55) for t in range(9)]
    a = bogen_(RI(u + 2) - .5); b = bogen_(R(u + 2) * 1.04 + (1.2 if u == 0 else .4))
    for i in range(8): n.viereck(a[i], a[i + 1], b[i + 1], b[i], hell(INNENT, random.uniform(.8, 1.1)))
    if u > 0:
        for k in range(9): t = (k + .5) / 9; r = RI(u) - .4 + (R(u) * 1.1 + 1.0 - RI(u)) * t; brett(n, P(tw, r, u - .1), P(tw, 1), quer(tw), HOCH, ((R(u) * 1.1 + 1.4 - RI(u)) / 9, bb * 2 + .2, .2), hell(HOLZ, random.uniform(.85, 1.1)))
fertig(n, "MIGang")

# ---------------------------------------------------------------- Böden
def boden(name, h, r1, luecke, col, dicke, seed, loch=1.7):
    """Scheibe mit Loch in der Mitte; luecke = (von, bis, ab r): hier kommt die Rampe hoch"""
    n = neu(seed); S = 40; rr = [loch, 4.2, 6.6] + ([luecke[2]] if luecke else [8.8]) + [r1]; rr = sorted(set(rr))
    def weg(w, r): return luecke and r > luecke[2] - .05 and (w - luecke[0]) % 360 < (luecke[1] - luecke[0])
    for k in range(S):
        w0, w1 = k * 360 / S, (k + 1) * 360 / S
        for a, b in zip(rr, rr[1:]):
            if weg((w0 + w1) / 2, (a + b) / 2): continue
            c = hell(col, random.uniform(.82, 1.12)); n.viereck(P(w0, a, h), P(w1, a, h), P(w1, b, h), P(w0, b, h), c)
            if dicke: n.viereck(P(w1, a, h - dicke), P(w0, a, h - dicke), P(w0, b, h - dicke), P(w1, b, h - dicke), hell(col, .55))
        if dicke: n.viereck(P(w0, loch, h - dicke), P(w1, loch, h - dicke), P(w1, loch, h), P(w0, loch, h), hell(col, .7))
        if dicke and luecke and weg((w0 + w1) / 2, r1): n.viereck(P(w1, luecke[2], h - dicke), P(w0, luecke[2], h - dicke), P(w0, luecke[2], h), P(w1, luecke[2], h), hell(col, .7))
    if dicke:
        for i in range(12): stange(n, P(i * 30, loch + .25, h), P(i * 30, loch + .25, h + .5), .12, HOLZ2, 5)
        n.rohr([P(i * 30, loch + .25, h + .5) for i in range(13)], [.09] * 13, 5, SEIL, False)
    if luecke:                                        # Geländer um die Öffnung
        lu = luecke[1] - luecke[0]; k = max(2, int(lu / 9)); pf = [P(luecke[0] + lu * i / k, luecke[2] - .15, h) for i in range(k + 1)]; pf.append(P(luecke[0] - .3, r1 - .4, h))
        pf = [pf[-1]] + pf[:-1]
        for p in pf: stange(n, p, p + HOCH * 1.15, .1, HOLZ2, 5)
        for z in (.6, 1.1): n.rohr([p + HOCH * z for p in pf], [.05] * len(pf), 4, SEIL, False)
    return n


ERDE = lin('7a5a3a')
n = boden("", .06, 13.0, None, ERDE, 0, 1902, .01)
for i in range(46): w = random.uniform(0, 360); r = random.uniform(2.6, 8.2); p = P(w, r, .07); s = random.uniform(.4, .85); n.kugel(p - HOCH * .1, s, 7, 1, hell(STEIN if i % 3 else STEIN2, random.uniform(.85, 1.1)), .5, 1, .25)
for i in range(22): w = random.uniform(20, 340); klumpen(n, P(w, random.uniform(10.8, 12), .1), random.uniform(.3, .7), random.choice((MOOS, MOOS2, STEIN)), .5)
for i in range(12):                                   # Leuchtpilze machen die Höhle hell
    w = 24 + i * 28.5; p = P(w, 11.4 if i % 2 else 10.9, 0); s = random.uniform(.7, 1.3)
    if 145 < w < 215: continue
    stange(n, p, p + HOCH * s, .13 * s, CREME, 6); n.kugel(p + HOCH * s * .95, .55 * s, 8, 2, glut(lin('8fe8d0') if i % 2 else lin('ffb0e0')), .5, 1, .75)
fertig(n, "MIBoden0")
n = boden("", 26, 10.9, (178, 240, 7.0), mix(HOLZ, HARZD, .25), .7, 1903); fertig(n, "MIBoden1")
n = boden("", 52, 12.6, (278, 340, 8.4), HOLZ, .7, 1904); fertig(n, "MIBoden2")


def rampe(n, weg, ri, ro, von=0.0, bis=1.0, rail=None, schritt=.95):
    h0, h1, w0, dr = weg; L = math.radians(dr) * (ri(h0) + ro(h0)) / 2; N_ = int(L * (bis - von) / schritt)
    for i in range(N_):
        t = von + (bis - von) * (i + .5) / N_; h = h0 + (h1 - h0) * t; w = w0 + dr * t; a, b = ri(h), ro(h); m = (a + b) / 2
        brett(n, P(w, m, h - .09), quer(w) + HOCH * ((h1 - h0) / L), P(w, 1), HOCH, (L * (bis - von) / N_ * 1.1, b - a + random.uniform(-.1, .2), .18), hell(HOLZ, random.uniform(.8, 1.15)))
        if i % 5 == 0:
            if rail is not None: r = b - .12 if rail else a + .12; stange(n, P(w, r, h), P(w, r, h + 1.15), .08, HOLZ2, 5)
            c = P(w, a if rail else b, h - 2.2); stange(n, c + (P(w, -.4) if rail else P(w, .4)), P(w, b - .4 if rail else a + .4, h - .2), .16, HOLZ2, 5)
    if rail is not None:
        k = max(4, N_ // 3)
        for z in (.6, 1.1):
            pf = []
            for i in range(k + 1): t = von + (bis - von) * i / k; h = h0 + (h1 - h0) * t; pf.append(P(w0 + dr * t, (ro(h) - .12) if rail else (ri(h) + .12), h + z))
            n.rohr(pf, [.045] * len(pf), 4, SEIL, False)


wi = lambda h: RI(h) - RB; wo = lambda h: RI(h) - .1
n = neu(1905); rampe(n, RAMPE1, wi, wo, rail=False); fertig(n, "MIRampe1")
n = neu(1906); rampe(n, RAMPE2, wi, wo, rail=False); fertig(n, "MIRampe2")
F = 1 / 360
n = neu(1907); rampe(n, PFAD3, ra, rb, 0, 10 * F, True); rampe(n, PFAD3, ra, rb, 58 * F, 1, True); fertig(n, "MAPfad3")
for i in range(4): n = neu(1908 + i); rampe(n, PFAD3, ra, rb, (10 + 12 * i) * F, (22 + 12 * i) * F, True, .7); fertig(n, "MABruecke%d" % i)
for i in range(4): n = neu(1912 + i); rampe(n, PFAD4, ra, rb, i / 4, (i + 1) / 4, True); fertig(n, "MAStufe%d" % i)


n = neu(1919)                                         # Laterne am Weg (lokal, der Stamm liegt bei -Y): Pfosten, Arm nach innen, Licht
stange(n, (0, 0, -.3), (0, 0, 2.5), .1, HOLZ2, 6); stange(n, (0, .1, 2.4), (0, -.75, 2.4), .07, HOLZ2, 5); kiste(n, (0, -.62, 2.0), (.42, .42, .5), glut(HARZ if 'HARZ' in globals() else lin('ffb648'))); kiste(n, (0, -.62, 2.31), (.56, .56, .12), HOLZ2); kiste(n, (0, -.62, 1.71), (.5, .5, .08), HOLZ2)
fertig(n, "MALaterne")


def plattform(n, h, w0, w1, r0, r1, gelaender):
    k = int((w1 - w0) / 5.0)
    for i in range(k):
        a, b = w0 + (w1 - w0) * i / k, w0 + (w1 - w0) * (i + 1) / k; c = hell(HOLZ, random.uniform(.82, 1.14)); ri, ro = r0((a + b) / 2), r1((a + b) / 2)
        n.viereck(P(a, ri, h), P(b, ri, h), P(b, ro, h), P(a, ro, h), c); n.viereck(P(b, ri, h - .3), P(a, ri, h - .3), P(a, ro, h - .3), P(b, ro, h - .3), hell(c, .6)); n.viereck(P(a, ro, h - .3), P(b, ro, h - .3), P(b, ro, h), P(a, ro, h), hell(c, .75))
        if i % 3 == 0: stange(n, P(a, ri - .5, h - 3.4), P(a, ro - .8, h - .3), .24, HOLZ2, 6)
        if gelaender((a + b) / 2):
            stange(n, P(a, ro - .15, h), P(a, ro - .15, h + 1.15), .1, HOLZ2, 5)
            for z in (.6, 1.1): stange(n, P(a, ro - .15, h + z), P(b, ro - .15, h + z), .05, SEIL, 4)


n = neu(1920); plattform(n, 84, 200, 420, lambda w: 11.2, lambda w: 17.0, lambda w: ab(w, AW) > 24 and ab(w, KORB_W) > 7 and ab(w, 203) > 5); fertig(n, "MARing3")
n = neu(1921); plattform(n, 118, 100, 419, lambda w: 8.6, lambda w: 16.6, lambda w: ab(w, KORB_W) > 8 and ab(w, 0) > 7); plattform(n, 118, 59, 100, lambda w: 13.9, lambda w: 16.6, lambda w: True)
for i in range(5): brett(n, P(0, 17.1 + i * .8, 117.9), P(0, 1), quer(0), HOCH, (.78, 3.6, .2), hell(HOLZ, random.uniform(.85, 1.15)))   # Ausguck zum Camp
for s in (-1.7, 1.7): stange(n, P(0, 16.8, 118) + quer(0) * s, P(0, 20.8, 118) + quer(0) * s, .09, HOLZ2, 5); [stange(n, P(0, r, 117.9) + quer(0) * s, P(0, r, 119.1) + quer(0) * s, .09, HOLZ2, 5) for r in (17, 19, 20.8)]; stange(n, P(0, 16.8, 119.05) + quer(0) * s, P(0, 20.8, 119.05) + quer(0) * s, .06, SEIL, 4)
stange(n, P(0, 20.8, 119.05) - quer(0) * 1.7, P(0, 20.8, 119.05) + quer(0) * 1.7, .06, SEIL, 4); stange(n, P(0, 11, 112.5), P(0, 20, 117.7), .3, HOLZ2)
stange(n, P(0, 20.1, 118), P(0, 20.1, 119.2), .1, HOLZ2); stange(n, P(0, 19.7, 119.35), P(0, 20.8, 119.2), .16, GOLD, 8, .22)                                              # Fernrohr
fertig(n, "MADeck4")

# ---------------------------------------------------------------- Korb-Aufzug
KM = P(KORB_W, KORB_R)
for e in range(1, 5):                                 # Steg zum Korb je Etage
    h = ETAGE[e]; n = neu(1925 + e); r0 = R(h) * 1.1 + .9 if e < 3 else 16.4; q = quer(KORB_W); N_ = int((20.6 - r0) / .75)
    for i in range(N_): r = r0 + (20.6 - r0) * (i + .5) / N_; brett(n, P(KORB_W, r, h - .1), P(KORB_W, 1), q, HOCH, ((20.6 - r0) / N_ * 1.04, 3.6, .2), hell(HOLZ, random.uniform(.84, 1.15)))
    for s in (-1.75, 1.75):
        for r in (r0 + .2, (r0 + 20.5) / 2, 20.45): stange(n, P(KORB_W, r, h) + q * s, P(KORB_W, r, h + (1.15 if r < 20 else 4.4)) + q * s, .11 if r < 20 else .17, HOLZ2, 6)
        stange(n, P(KORB_W, r0, h + 1.1) + q * s, P(KORB_W, 20.4, h + 1.1) + q * s, .05, SEIL, 4); stange(n, P(KORB_W, r0 - 2.0, h - 4.2) + q * s * .8, P(KORB_W, 19.6, h - .2) + q * s * .8, .24, HOLZ2)
        stange(n, P(KORB_W, 19.4, h + 4.3) + q * s, P(KORB_W, 23.3, h + 4.6) + q * s, .17, HOLZ2)
    stange(n, P(KORB_W, 20.45, h + 4.4) - q * 1.9, P(KORB_W, 20.45, h + 4.4) + q * 1.9, .15, HOLZ2)
    for s, c in ((-1.45, TUERKIS), (1.45, ROT)): p = P(KORB_W, 20.3, h) + q * s; stange(n, p + HOCH * 1.35, p + HOCH * 4.2, .05, SEIL, 4); n.loft([n.ring(p + HOCH * 1.7, .24, 7), n.ring(p + HOCH * 2.05, .1, 7)], bunt(c)); klumpen(n, p + HOCH * 1.35, .11, GOLD)   # zwei Glocken: hoch und runter
    fertig(n, "MASteg%d" % e)
n = neu(1930)                                         # unten: Sockel mit Winde
n.kugel(KM - HOCH * .25, 2.3, 12, 1, STEIN, .5, 1, .17)
for i in range(6): a = -1.5 + i * .6; brett(n, KM + quer(KORB_W) * a + HOCH * .2, P(KORB_W, 1), quer(KORB_W), HOCH, (2.9, .56, .12), hell(HOLZ, random.uniform(.85, 1.15)))
wm = KM + quer(KORB_W) * 3.3; [stange(n, wm + P(KORB_W, s * .8), wm + P(KORB_W, s * .8, 1.7), .15, HOLZ2) for s in (-1, 1)]; stamm(n, wm + P(KORB_W, -.75, 1.45), wm + P(KORB_W, .75, 1.45), .42, RINDE, 9)
for i in range(6): a = i * math.pi / 3; stange(n, wm + P(KORB_W, 1.05, 1.45), wm + P(KORB_W, 1.05, 1.45) + quer(KORB_W) * math.cos(a) * .95 + HOCH * math.sin(a) * .95, .06, HOLZ)
p = P(KORB_W, 19.6) - quer(KORB_W) * 2.1; stange(n, p, p + HOCH * 2.6, .12, HOLZ2); n.loft([n.ring(p + HOCH * 1.75 + P(KORB_W, -.25), .24, 7), n.ring(p + HOCH * 2.1 + P(KORB_W, -.25), .1, 7)], bunt(TUERKIS)); stange(n, p + HOCH * 2.4, p + HOCH * 2.4 + P(KORB_W, -.35), .06, HOLZ)
fertig(n, "MAWinde")
n = neu(1931)                                         # Korb, lokal: Ursprung Boden-Mitte
n.loft([n.ring((0, 0, -.05), 1.05, 12), n.ring((0, 0, .5), 1.25, 12), n.ring((0, 0, 1.05), 1.3, 12)], lambda p: hell(lin('c99a55'), .8 + .3 * (int(p.z * 9 + math.atan2(p.x, p.y) * 4) % 2)), False); n.loft([n.ring((0, 0, .02), 1.06, 12), n.ring((0, 0, .03), .01, 12)], bunt(HOLZ), False)
n.rohr([P(i * 30, 1.32, 1.08) for i in range(13)], [.1] * 13, 5, HOLZ2, False)
for i in range(4): stange(n, P(45 + i * 90, 1.25, 1.05), P(45 + i * 90, .1, 3.3), .05, SEIL, 4)
klumpen(n, (0, 0, 3.35), .2, EISEN); fertig(n, "MAKorb")
n = neu(1932); n.rohr([(0, 0, 0), (0, 0, 1)], [.05, .05], 5, SEIL, False); fertig(n, "MASeil")          # lokal, 1 m lang, wird gestreckt
n = neu(1933)                                         # Riesenblatt als Fallschirm (lokal, über dem Kopf)
for s in (-1, 1): n.blatt((0, -2.1, 3.1), (0, 1, .1), 4.4, 3.4, LAUB, .5 * s, .25, 3)
for a, b in ((-1, -1), (1, -1), (-1, 1), (1, 1)): stange(n, (a * .3, 0, 1.6), (a * 1.2, b * .9, 3.0), .03, SEIL, 4)
fertig(n, "MABlatt")

# ---------------------------------------------------------------- Etage 1: Tor, Wurzelkäfig, Herz
n = neu(1940)
for i in range(5):                                    # fünf Fassungen für die Herzsplitter am Torbogen
    a = math.radians(26 + 32 * i); p = P(0, 17.9) + quer(0) * (-math.cos(a) * 4.2) + HOCH * (1.6 + 7.2 * math.sin(a) ** .8); n.kugel(p - P(0, .25), .95, 8, 3, bunt(STEIN2), 0, 1, 1); ri = [p + P(0, .55) + quer(0) * math.cos(b) * .75 + HOCH * math.sin(b) * .75 for b in [k * TAU / 8 for k in range(9)]]; n.rohr(ri, [.13] * 9, 5, GOLD, False)
fertig(n, "MFassung")
n = neu(1941); n.rohr([(0, 0, -.6), (.12, 0, 2.2), (-.12, .1, 4.6), (.05, 0, 7.9)], [.62, .5, .55, .4], 8, lambda p: hell(mix(RINDE_T, RINDE_H, random.random()), random.uniform(.85, 1.15)))
for i in range(5): n.blatt((0, .4, 1 + i * 1.2), (random.uniform(-1, 1), .6, .3), .8, .45, LAUB, .2, .3)
fertig(n, "MRiegel")                                  # lokal: eine Wurzel im Tor
n = neu(1942); pf = [(0, 7.6, -.4), (0, 7.5, 1.4), (0, 7.3, 3.4), (.3, 6.2, 7.5), (-.2, 3.6, 11.0), (0, 1.4, 12.6), (0, .7, 15)]
n.rohr(pf[2:], [.95, .9, .8, .65, .4], 8, lambda p: hell(mix(RINDE, RINDE_H, random.random()), random.uniform(.85, 1.15))); fertig(n, "MKaefigOben")   # w = 0, wird gedreht
n = neu(1943); n.rohr(pf[:3], [1.5, 1.05, .95], 8, lambda p: hell(mix(RINDE_T, RINDE_H, random.random()), random.uniform(.85, 1.15))); fertig(n, "MKaefigMitte")
n = neu(1944); stamm(n, (0, 7.6, -.4), (0, 7.55, .75), 1.35, RINDE, 9, 1.1); fertig(n, "MKaefigStumpf")
n = neu(1945)                                         # Harz-Herz, lokal
n.loft([n.ring((0, 0, -1.7), .05, 7)] + [n.ring((0, 0, z), r, 7, i * .22) for i, (z, r) in enumerate(((-1.0, .75), (-.1, 1.25), (.7, 1.15), (1.25, .7)))] + [n.ring((0, 0, 1.45), .05, 7)], lambda p: HARZH if random.random() < .35 else HARZ, False)
for i in range(5): n.rohr([P(i * 72, .3, 1.5), P(i * 72 + 20, 1.35, .7), P(i * 72 + 40, 1.3, -.5), P(i * 72 + 60, .4, -1.6)], [.16, .13, .11, .03], 5, RINDE_H, False)
fertig(n, "MHerz")

# ---------------------------------------------------------------- Etage 2: Harzkammer
SPALT = [75.0, 110.0, 145.0, 257.0]; FASS = (5, 5.0)
n = neu(1950); pf = [(0, .2, .2), (.25, .25, 1.2), (-.2, .25, 2.2), (.18, .2, 3.2), (-.05, .1, 4.3)]   # lokal: Riss in der Wand, schaut nach +Y
for a, b, w1, w2 in zip(pf, pf[1:], (.15, .42, .5, .3), (.42, .5, .3, .03)):
    n.viereck((a[0] - w1, a[1], a[2]), (b[0] - w2, b[1], b[2]), (b[0] + w2, b[1], b[2]), (a[0] + w1, a[1], a[2]), HARZ)
    for sg in (-1, 1): stange(n, (a[0] + sg * (w1 + .12), a[1] - .05, a[2]), (b[0] + sg * (w2 + .12), b[1] - .05, b[2]), .2, INNENT, 5)
fertig(n, "MRiss")
for i, w in enumerate(SPALT):                         # Harz fließt in Holzrinnen zum Fass
    n = neu(1951 + i); r1 = RI(26) - .5; a = P(w, r1, 26); b = P(w, 6.0, 26); pf = [a, b]; zw = w
    dd = ((FASS[0] - w + 180) % 360) - 180; dd = dd if w != 257 else 108
    for k in range(1, 7): pf.append(P(w + dd * k / 6, 6.0 + (FASS[1] - .2 - 6.0) * k / 6, 26))
    n.rohr([p + HOCH * .16 for p in pf], [.24] * len(pf), 6, HARZ); n.rohr([p + HOCH * .1 for p in pf], [.34] * len(pf), 4, HOLZ2); klumpen(n, a + HOCH * .3, .55, HARZ[:3], .6); n.kugel(P(w, r1 + .2, 26.2), .8, 8, 2, HARZ, .5, 1, .7); fertig(n, "MRinne%d" % i)
n = neu(1956)
def tropfen(p, l, r): n.loft([n.ring(p, r * .5, 6), n.ring(p - HOCH * l * .45, r * .55, 6), n.ring(p - HOCH * l * .8, r, 6), n.ring(p - HOCH * l, .04, 6)], lambda q: HARZH if random.random() < .25 else HARZ, False)
for i in range(34): w = random.uniform(0, 360); h = random.uniform(33, 49); tropfen(P(w, RI(h) - random.uniform(.2, .9), h), random.uniform(1.4, 4.2), random.uniform(.3, .75))
for i in range(26):
    w = random.uniform(0, 360); h = random.uniform(30, 49)
    if any(abs(h - (26 + 26 * x)) < 3.4 for x in [((w - 280) % 360 + 360 * k) / 420 for k in range(2)]): continue
    n.kugel(P(w, RI(h) + .1, h), random.uniform(.5, 1.2), 7, 4, lambda q: HARZH if random.random() < .2 else HARZ, 0, 1, 1.15)
for w, r, s in ((60, 9.6, 1.1), (92, 9.4, 1.5), (127, 9.5, 1.2), (160, 9.2, 1.3), (265, 9.3, .8), (12, 9.4, 1.2)):   # Harz-Kristalle am Boden
    for k in range(4): p = P(w, r, 25.9) + Vector((random.uniform(-.6, .6), random.uniform(-.6, .6), 0)) * s; t = HOCH + Vector((random.uniform(-.35, .35), random.uniform(-.35, .35), 0)); l = s * random.uniform(.9, 2.1); n.loft([n.ring(p, .34 * s, 5, 0, t), n.ring(p + t * l * .75, .38 * s, 5, 0, t), n.ring(p + t * l, .03, 5, 0, t)], lambda q: HARZH if random.random() < .3 else HARZ, False)
fp = P(FASS[0], FASS[1] - 1.7, 26)                    # großes Fass, in das alles läuft
n.loft([n.ring(P(FASS[0], 5.0 - .0, 26), 0.01, 10)] * 2, HOLZ, False)
fertig(n, "MHarzdeko")
n = neu(1957)
def fass(m, r, h): n.loft([n.ring(m, r * .85, 14), n.ring(m + HOCH * h * .5, r, 14), n.ring(m + HOCH * h, r * .88, 14)], lambda p: hell(HOLZ, random.uniform(.8, 1.15)), False); [n.rohr([m + HOCH * h * z + P(k * 30, r * f) for k in range(13)], [.07] * 13, 4, EISEN, False) for z, f in ((.2, .95), (.8, .97))]
fass(P(5, 5.6, 26), 1.35, 1.7); fertig(n, "MFass")
n = neu(1958); n.loft([n.ring((0, 0, 0), 1.18, 14), n.ring((0, 0, .02), .01, 14)], lambda p: HARZ, False); fertig(n, "MFassHarz")      # lokal, steigt im Fass
for i in range(3):                                    # Bernstein-Brocken auf der Rampe, lokal: Ursprung unten Mitte, quer = x
    n = neu(1960 + i); st_ = [n.ring((0, 0, -.6), lambda k: random.uniform(1.6, 1.85), 9), n.ring((0, 0, .9), lambda k: random.uniform(1.75, 2.0), 9), n.ring((0, 0, 2.2), lambda k: random.uniform(1.4, 1.75), 9), n.ring((0, 0, 3.1), lambda k: random.uniform(.5, .9), 9)]
    st_ = [[Vector((p.x, p.y * .62, p.z)) for p in r] for r in st_]; n.loft(st_, lambda p: glut(hell(HARZ, random.uniform(.55, 1.0))))
    y = 1.18
    if i == 0: n.kugel((0, y - .1, 1.5), .42, 9, 3, ROT, .5, 1, .8); n.rohr([P(k * 45, .5) + Vector((0, y - .1, 1.48)) for k in range(9)], [.07] * 9, 4, CREME, False); klumpen(n, (0, y - .1, 1.9), .14, CREME)                 # Opas alte Mütze
    if i == 1: kiste(n, (0, y, 1.35), (.8, .3, .3), HOLZ); [n.kugel((x, y + .1, 1.15), .15, 7, 3, BLAU, 0, 1, 1) for x in (-.28, .28)]; stange(n, (.3, y, 1.4), (.3, y, 1.8), .06, ROT); kiste(n, (-.2, y, 1.6), (.35, .25, .25), GOLD)      # Holz-Lok
    if i == 2: stange(n, (-.5, y, .9), (.35, y, 1.9), .07, HOLZ); brett(n, (.42, y, 1.85), (.7, 0, .7), (0, 1, 0), (-.7, 0, .7), (.3, .12, .55), EISEN)                                                                      # kleine Kinder-Axt
    fertig(n, "MBernstein%d" % i)

# ---------------------------------------------------------------- Etage 3: Stadt der Tiere
HEIME = [72, 98, 124, 150, 228, 252, 6, 174]
n = neu(1970); fa = [ROT, TUERKIS, TUCH, BLAU, lin('8fbf4a'), lin('d6558f')]


def fenster(n, p, w, s): d = -P(w, 1); q = quer(w); a = [p + d * .06 + q * x * s + HOCH * z * s for x, z in ((-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5))]; n.viereck(*a, WARM); brett(n, p + d * .08, q, d, HOCH, (s * 1.2, .05, .08), HOLZ2); brett(n, p + d * .08, q, d, HOCH, (.08, .05, s * 1.2), HOLZ2)


for i, w in enumerate(HEIME):                         # Pilzhäuser am Rand
    m = P(w, 10.9, 52); s = 1.0 + .12 * (i % 3); f = fa[i % 6]
    n.loft([n.ring(m, 1.5 * s, 10), n.ring(m + HOCH * 1.2 * s, 1.25 * s, 10), n.ring(m + HOCH * 2.3 * s, 1.35 * s, 10)], bunt(CREME, .9, 1.02), False)
    n.kugel(m + HOCH * 1.9 * s, 2.1 * s, 11, 4, lambda p: hell(f, random.uniform(.86, 1.12)), .5, 1, .85); [n.kugel(m + HOCH * 1.9 * s + Vector((math.cos(a) * 1.75 * s, math.sin(a) * 1.75 * s, .95 * s)), .24, 6, 3, CREME, 0, 1, 1) for a in [k * 1.26 for k in range(5)]]
    t = m - P(w, 1.36 * s); q = quer(w); pf = [t + q * (-math.cos(math.pi * k / 6) * .55) + HOCH * (.1 + 1.45 * math.sin(math.pi * k / 6) ** .6) for k in range(7)]; [n.tri(t + HOCH * .6 - P(w, .06), a - P(w, .06), b - P(w, .06), HOLZ2) for a, b in zip(pf, pf[1:])]; n.rohr(pf, [.1] * 7, 5, HOLZ); klumpen(n, t + q * .3 + HOCH * .7 - P(w, .1), .07, GOLD)
    fenster(n, m + HOCH * 1.55 * s + quer(w) * 1.0 * s - P(w, .95 * s), w + 25, .5)
random.seed(1971); belegt = []
for i in range(60):                                   # kleine Häuschen an den Wänden hinauf
    w = random.uniform(0, 360); h = random.uniform(58.5, 71); rw = RI(h)
    if any(ab(w, a) * rw / 57.3 < 3.0 and abs(h - b) < 3.6 for a, b in belegt) or len(belegt) > 21: continue
    belegt.append((w, h)); d = P(w, 1); q = quer(w); f = fa[len(belegt) % 6]; b = random.uniform(1.5, 2.1); m = P(w, rw - .6, h)
    brett(n, m + HOCH * .85, q, d, HOCH, (b, 1.5, 1.7), hell(random.choice((HOLZ, CREME, lin('d79a55'))), 1)); fenster(n, m + HOCH * .95 - d * .75 + q * b * .15, w, .55)
    for sg in (-1, 1): brett(n, m + q * sg * b * .28 + HOCH * (1.75 + b * .2), q - HOCH * sg * .75, d, HOCH + q * sg * .75, (b * .8, 2.0, .14), hell(f, 1 if sg > 0 else .85))
    brett(n, m - d * 1.2 - HOCH * .05, q, d, HOCH, (b * 1.15, 1.1, .12), HOLZ); stange(n, m - d * 1.5 - HOCH * .1, m + d * .4 - HOCH * 1.3, .1, HOLZ2, 5)
for h, w in ((62.5, 20), (66.5, 100), (70, 60)):      # Hängebrücken quer durch
    a = P(w, RI(h) - 1.2, h); b = P(w + 165, RI(h) - 1.2, h); k = 22; pf = [a.lerp(b, i / k) - HOCH * 1.5 * math.sin(math.pi * i / k) for i in range(k + 1)]; q = (b - a).normalized().cross(HOCH)
    for u, v in zip(pf, pf[1:]): brett(n, (u + v) / 2, v - u, q, HOCH, ((v - u).length * .8, 1.1, .1), hell(HOLZ, random.uniform(.85, 1.15)))
    for s in (-.6, .6): n.rohr([p + q * s + HOCH * .8 for p in pf], [.035] * len(pf), 4, SEIL, False)
for k in range(5):                                    # Lichterketten
    w = k * 72 + 30; a = P(w, RI(59) - .5, 59.5); b = P(w + 130, RI(59) - .5, 58.8); pf = [a.lerp(b, i / 14) - HOCH * 1.9 * math.sin(math.pi * i / 14) for i in range(15)]; n.rohr(pf, [.025] * 15, 4, SEIL, False)
    for i, p in enumerate(pf[1:-1]): kiste(n, p - HOCH * .2, (.22, .22, .3), [WARM, glut(lin('ff8ab0')), glut(lin('8fe8d0'))][i % 3])
for w, c in ((85, ROT), (138, BLAU)):                  # zwei Marktstände auf dem Platz
    m = P(w, 6.6, 52); d = P(w, 1); q = quer(w); brett(n, m + HOCH * .5, q, d, HOCH, (2.0, .8, 1.0), HOLZ); [stange(n, m + q * x + d * .35, m + q * x + d * .35 + HOCH * 2.3, .07, HOLZ2, 5) for x in (-1, 1)]
    for i in range(6): brett(n, m + q * (-.95 + i * .38) + HOCH * 2.3, q, d - HOCH * .35, HOCH, (.38, 1.6, .06), c if i % 2 else CREME)
    for i in range(7): klumpen(n, m + q * (-.75 + i * .25) + HOCH * 1.1, .15, [GOLD, ROT, LAUB][i % 3], 1)
fertig(n, "MStadt")
n = neu(1972); m = P(225, 5.2, 52)
for i in range(6): brett(n, m + quer(225) * (-.6 + .4 * (i % 4)) + HOCH * (.12 + .22 * (i // 4)), P(225, 1), quer(225), HOCH, (2.6, .36, .18), hell(HOLZ, random.uniform(.85, 1.15)))
fertig(n, "MBalkenlager")
n = neu(1973); brett(n, (0, 0, 0), (0, 1, 0), (1, 0, 0), HOCH, (2.6, .42, .22), HOLZ); stange(n, (0, -1.2, .12), (0, 1.2, .12), .03, HELLH, 4); fertig(n, "MBalken")   # lokal, auf der Schulter
n = neu(1974)                                         # lokal: hier fehlt ein Stück, Pfosten mit roter Schleife
for x in (-1.5, 1.5): stange(n, (x, 0, 0), (x, 0, 1.3), .12, HOLZ2); n.tri((x, .1, 1.2), (x + .4, .1, 1.0), (x, .1, .8), ROT); n.tri((x, .1, .8), (x + .4, .1, 1.0), (x, .1, 1.2), ROT)
fertig(n, "MLoch")

# ---------------------------------------------------------------- Etage 4: normale Bäume auf dem Riesenast (lokal, Ursprung Fuß)
for v, (H, c1, c2) in enumerate(((11.5, LAUB2, LAUB), (9.5, MOOS2, MOOS), (10.5, lin('2f7a5a'), lin('56b07a')))):
    n = neu(1980 + v); n.rohr([(0, 0, -.3), (.05, 0, 1.0), (-.1, .05, H * .5), (.05, 0, H * .85)], [.8, .55, .42, .15], 8, lambda p: hell(HOLZ2 if v != 1 else CREME, random.uniform(.85, 1.15)))
    for k in range(4 if v == 0 else 5):
        if v == 0: z = H * (.32 + .19 * k); r = 2.5 - .5 * k; n.loft([n.ring((0, 0, z), lambda i: r * (1.08 if i % 2 else .82), 12), n.ring((0, 0, z + 2.6), .15, 12)], lambda p: hell(mix(c1, c2, random.random()), random.uniform(.9, 1.1)))
        else: klumpen(n, P(k * 72 + v * 20, 1.0 if k < 4 else 0, H * (.62 + .09 * k)), 1.75 - .12 * k, mix(c1, c2, k / 4), .85)
    fertig(n, "MBaum%d" % v)
n = neu(1983); stamm(n, (0, 0, -.2), (0, 0, .7), .72, HOLZ2, 9, .56); fertig(n, "MBaumStumpf")
n = neu(1984)                                         # Stapel aus den gefällten Stämmen, wächst (lokal, ein Stamm)
stamm(n, (-1.9, 0, .36), (1.9, 0, .36), .36, HOLZ2, 8); fertig(n, "MRundholz")
n = neu(1985); m = P(66, 14.2, 84); d = quer(66)      # Werkbank am Anfang der Stufen
kiste(n, P(56, 15.6, 84.9), (1.8, .8, .14), HOLZ); [kiste(n, P(56, 15.6, 84.4) + Vector((x, y, 0)), (.14, .14, .9), HOLZ2) for x in (-.7, .7) for y in (-.25, .25)]; kiste(n, P(56, 15.6, 85.05), (.5, .16, .12), EISEN)
fertig(n, "MStufenbank")

# ---------------------------------------------------------------- Fällen: Riesensäge und Keile
n = neu(1990)                                         # lokal: Blatt entlang x, Zähne nach +Y (in den Stamm)
L = 19.0; N_ = 38
for i in range(N_):
    x0 = -L + 2 * L * i / N_; x1 = x0 + 2 * L / N_; c = hell(lin('b9c2cc'), random.uniform(.92, 1.06)); n.viereck((x0, -.95, .03), (x1, -.95, .03), (x1, .55, .03), (x0, .55, .03), c); n.viereck((x1, -.95, -.03), (x0, -.95, -.03), (x0, .55, -.03), (x1, .55, -.03), hell(c, .8)); n.tri((x0, .55, 0), (x1, .55, 0), ((x0 + x1) / 2, 1.05, 0), hell(c, 1.1))
for s in (-1, 1): stange(n, (s * (L + .1), -.25, -1.1), (s * (L + .1), -.25, 1.1), .16, ROT, 8); kiste(n, (s * (L - .6), -.2, 0), (1.4, 1.0, .16), EISEN)
fertig(n, "MRiesensaege")

# ---------------------------------------------------------------- Stehen lassen: jede Etage wird ein Zuhause
def laterne(n, p, c=WARM): stange(n, p, p + HOCH * 2.0, .08, HOLZ2, 5); kiste(n, p + HOCH * 2.15, (.34, .34, .42), c); kiste(n, p + HOCH * 2.42, (.46, .46, .08), HOLZ2)
def wimpel(n, a, b, k=12):
    pf = [Vector(a).lerp(Vector(b), i / k) - HOCH * .9 * math.sin(math.pi * i / k) for i in range(k + 1)]; n.rohr(pf, [.025] * len(pf), 4, SEIL, False)
    for i, (u, v) in enumerate(zip(pf, pf[1:])): n.tri(u, v, (u + v) / 2 - HOCH * .6, [ROT, GOLD, TUERKIS, ROSA][i % 4]); n.tri(v, u, (u + v) / 2 - HOCH * .6, hell([ROT, GOLD, TUERKIS, ROSA][i % 4], .85))
def tisch(n, m, r, c=HOLZ): stamm(n, m, m + HOCH * .75, r, HOLZ2, 12); [stamm(n, m + P(k * 60, r + .8), m + P(k * 60, r + .8, .42), .32, HOLZ2, 7) for k in range(6)]


n = neu(2000)                                         # 0 Wurzelhöhle: großer Tisch, Feuerstelle, Kissen
tisch(n, P(60, 5.6), 1.1); tisch(n, P(250, 5.6), 1.1)
for i in range(8): laterne(n, P(22 + i * 45, 8.3))
for i in range(5): wimpel(n, P(i * 72, 8.6, 6.4), P(i * 72 + 72, 8.6, 6.4))
for i in range(9): n.kugel(P(i * 40, 3.4, .1), .55, 8, 2, [ROT, GOLD, TUERKIS][i % 3], .5, 1, .45)
fertig(n, "MHeim0")
n = neu(2001)                                         # 1 Harzkammer: warmes Harzbad mit Liegen
n.kugel(P(125, 5.4, 25.95), 2.6, 14, 2, STEIN, .5, 1, .28); n.loft([n.ring(P(125, 5.4, 26.75), 1.9, 14), n.ring(P(125, 5.4, 26.76), .01, 14)], HARZH, False)
for w in (80, 165): m = P(w, 7.2, 26); brett(n, m + HOCH * .45, quer(w), P(w, 1), HOCH, (.9, 2.0, .14), HOLZ); brett(n, m + HOCH * .75 + P(w, .9), quer(w), P(w, 1) + HOCH, HOCH, (.9, .9, .14), ROT)
for w in (60, 100, 150, 262, 15): laterne(n, P(w, 8.2, 26), HARZH)
fertig(n, "MHeim1")
n = neu(2002)                                         # 2 Stadt: Brunnen-Kranz, Bühne, Wimpel
for i in range(6): wimpel(n, P(i * 60, 11.4, 58.6), P(i * 60 + 60, 11.4, 58.6))
m = P(20, 7.0, 52); stamm(n, m, m + HOCH * .35, 1.7, HOLZ2, 12); [laterne(n, P(w, 7.6, 52), c) for w, c in ((60, WARM), (112, glut(lin('ff8ab0'))), (160, WARM), (245, glut(lin('8fe8d0'))))]
fertig(n, "MHeim2")
n = neu(2003)                                         # 3 Ast-Wald: Schaukel-Wiese, Hütte, neue Bäumchen
m = P(AW, 44, 84) + quer(AW) * 1.2; kiste(n, m + HOCH * 1.1, (3.0, 2.6, 2.2), HOLZ, .26); n.loft([n.ring(m + HOCH * 2.2, 2.5, 4, .26 + math.pi / 4), n.ring(m + HOCH * 3.9, .1, 4)], bunt(ROT), False); fenster(n, m + HOCH * 1.3 + P(AW, -1.75), AW, .8)
for r, x in ((22, -3), (27, 3), (33, -3.2), (38, 3.2)): laterne(n, P(AW, r, 84) + quer(AW) * x)
for r, x in ((30, 1), (36, -1.5)): m = P(AW, r, 84) + quer(AW) * x; [klumpen(n, m + P(k * 60, .7, .15), .3, [ROSA, GOLD, ROT][k % 3], .8) for k in range(6)]; klumpen(n, m + HOCH * .1, .6, MOOS, .4)
wimpel(n, P(AW, 22, 87) - quer(AW) * 3, P(AW, 33, 87) - quer(AW) * 3.2)
fertig(n, "MHeim3")
n = neu(2004)                                         # 4 Krone: der Platz fürs Team: runder Tisch, Bänke, Fahne, Laternen, Sofa
tisch(n, P(215, 13.0, 118), 1.0); tisch(n, P(150, 13.0, 118), 1.0)
for w in (335, 20): m = P(w, 13.6, 118); q = quer(w); brett(n, m + HOCH * .4, q, P(w, 1), HOCH, (2.6, 1.0, .5), ROT); brett(n, m + HOCH * .95 - P(w, .45), q, P(w, 1), HOCH, (2.6, .25, .8), hell(ROT, .9)); [n.kugel(m + q * x + HOCH * .75, .3, 7, 3, c, 0, 1, .7) for x, c in ((-.8, GOLD), (.8, TUERKIS))]
for w in (110, 135, 170, 195, 235, 260, 310): laterne(n, P(w, 15.9, 118))
for a, b in ((110, 135), (170, 195), (195, 235), (235, 260)): wimpel(n, P(a, 15.9, 120.2), P(b, 15.9, 120.2), 8)
stange(n, P(280, 14.6, 118), P(280, 14.6, 128), .14, HOLZ); m = P(280, 14.6, 127.6); n.viereck(m, m - HOCH * 2.2, m - HOCH * 1.9 + quer(280) * 3.6, m - HOCH * .3 + quer(280) * 3.6, LILA3); n.kugel(P(280, 14.6, 128.1), .28, 7, 4, GOLD)
fertig(n, "MHeim4")

print("Dreiecke innen", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "mega_innen.glb"), list(out.values()))

if len(sys.argv) > 1:
    O = sys.argv[1]; bo = bpy.data.objects.new
    def setz(name, m, dreh=0.0, gr=1.0): k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.location = m; k.rotation_euler = (0, 0, -math.radians(dreh)); k.scale = (gr,) * 3; return k
    li = bpy.data.lights.new("P", 'POINT'); li.energy = 9000; li.color = (1, .85, .65); lo = bpy.data.objects.new("P", li); bpy.context.scene.collection.objects.link(lo)
    e0 = [out[k] for k in ("MIWand", "MIGang", "MIBoden0", "MIBoden1", "MIRampe1", "MFassung")] + [setz(k, (0, 0, 0), 36 + 72 * i) for i in range(5) for k in ("MKaefigOben", "MKaefigMitte")] + [setz("MHerz", (0, 0, 5.4), 0, 1.4)] + [setz("MRiegel", P(0, 15) + quer(0) * x) for x in (-2.4, -1.2, 0, 1.2, 2.4)]
    lo.location = (0, 0, 14); bild(os.path.join(O, "i0.jpg"), e0, P(20, 9.5, 2.6), P(200, 5, 5.5), (960, 640), 17)
    e1 = [out[k] for k in ("MIWand", "MIGang", "MIBoden1", "MIBoden2", "MIRampe1", "MIRampe2", "MHarzdeko", "MFass", "MRinne0", "MRinne3")] + [setz("MRiss", P(w, RI(27) - .35, 26), w + 180) for w in SPALT]
    lo.location = (0, 0, 37); bild(os.path.join(O, "i1.jpg"), e1, P(330, 7.0, 28.6), P(140, 8, 30), (960, 640), 17)
    e2 = [out[k] for k in ("MIWand", "MIGang", "MIBoden2", "MIRampe2", "MStadt", "MBalkenlager", "MHeim2")]
    lo.location = (0, 0, 61); bild(os.path.join(O, "i2.jpg"), e2, P(340, 7.5, 54.6), P(130, 9, 58), (960, 640), 17)
    e4 = [out[k] for k in ("MADeck4", "MHeim4", "MASteg4", "MAStufe3")] + [setz("MAKorb", KM + HOCH * 118)]
    bild(os.path.join(O, "i4.jpg"), e4, P(25, 34, 128), P(0, 3, 118), (960, 640), 22)
