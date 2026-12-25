# Update 185: der Mega-Baum von außen, 170 m hoch. -> models/mega.glb und models/mega_fern.glb (ein Netz, höchstens 3000 Dreiecke).
# Aufruf: python art/mega.py [Ordner für Vorschau-Bilder]
import mega_basis as B
from mega_basis import *
start("Mega")
RIPPEN = 11; SP = 4 * RIPPEN; DREH = 1.05            # so viel Grad je Meter verdreht
# Öffnungen in der Rinde: [Winkel, halbe Breite m, unten, oben]
TUEREN = [(0, 3.3, 0, 7.6), (KORB_W, 1.9, 26, 30.8), (KORB_W, 1.9, 52, 56.8), (200, 2.4, 52, 57.2)]
KERBE = (83, 5.6, 1.6, 5.2)                          # hier kommt am Ende der Fällkerb hinein


def rippe(w, h):
    """so weit außen (Faktor) liegt die Rinde: tiefe Spalten zwischen verdrehten Rippen"""
    a = math.radians(w - DREH * h)
    f = abs(math.cos(a * RIPPEN / 2)) ** .6
    fuss = max(0, 1 - h / 12) ** 2
    return 1 + (.15 + .1 * fuss) * (f - .55) + .035 * math.sin(3 * a + h * .05) + .03 * math.sin(h * .21 + 2 * a), f


def aussen(w, h, mehr=0.0):
    k, f = rippe(w, h); return P(w, R(h) * k + mehr, h)


def offen(w, h):
    for tw, b, u, o in TUEREN:
        if u - .8 <= h <= o and ab(w, tw) / 57.3 * R(h) < b: return True
    return ab(w, KERBE[0]) / 57.3 * R(h) < KERBE[1] and KERBE[2] <= h <= KERBE[3]


def stammnetz(n, sp, hoehen, loecher=True):
    g = []
    for h in hoehen:
        z = []
        for i in range(sp):
            w = i * 360 / sp + DREH * h * (1 if loecher else 0)
            z.append((aussen(w, h), w, rippe(w, h)[1]))
        g.append(z)
    for a in range(len(g) - 1):
        for i in range(sp):
            j = (i + 1) % sp; p = [g[a][i], g[a][j], g[a + 1][j], g[a + 1][i]]
            m = sum((q[0] for q in p), Vector()) / 4; w = math.degrees(math.atan2(m.x, m.y))
            if loecher and offen(w, m.z): continue
            f = sum(q[2] for q in p) / 4; c = mix(RINDE_T, mix(RINDE, RINDE_H, max(0, f - .6) * 2), min(1, f * 1.25))
            c = hell(c, (.8 + .35 * min(m.z / 110, 1)) * random.uniform(.88, 1.12))
            a_, b_, c_, d_ = [q[0] for q in p]; moos = 13 + 7 * math.sin(math.radians(w) * 2 + 1) + 4 * math.sin(math.radians(w) * 7)   # Moos kriecht verschieden hoch
            for t in ((a_, b_, c_), (a_, c_, d_)):
                z = max(q.z for q in t); n.tri(*t, hell(MOOS if random.random() < .3 else MOOS2, random.uniform(.75, 1.1)) if z < moos + random.uniform(-4, 3) and f > .25 else hell(c, random.uniform(.96, 1.05)))


HO = [-1.5, 0, 1.6, 3.4, 5.2, 7.6, 10, 13, 16, 19, 22.5, 26, 28.4, 30.8, 34, 38, 42, 46, 49.5, 52, 54.6, 57.2, 61, 65, 69, 73, 77, 81, 86, 91, 96, 102, 108, 114, 120, 126, 133, 141, 150, 158, 166]
n = neu(1850); stammnetz(n, SP, HO); fertig(n, "MTStamm")
for t_ in range(3):                                  # drei Stücke Rinde, wo der Fällkerb hinkommt (jedes geht einzeln ab)
    n = neu(1851 + 100 * t_); bw = 52 / 6
    for i in range(2 * t_, 2 * t_ + 2):
        for k in range(2):
            w = lambda a: KERBE[0] - 26 + bw * a
            h = lambda b: 1.0 + 2.5 * b
            n.viereck(aussen(w(i), h(k), .15), aussen(w(i + 1), h(k), .15), aussen(w(i + 1), h(k + 1), .15), aussen(w(i), h(k + 1), .15), hell(mix(RINDE_T, RINDE_H, random.uniform(.3, .8)), .9))
    fertig(n, "MTPflaster%d" % t_)
n = neu(1849)                                        # dahinter: der helle Keil im Holz
for i in range(12):
    w0, w1 = (KERBE[0] - 26 + 52 / 12 * a for a in (i, i + 1)); tief = 12.6
    for a, b, f in ((aussen(w0, 1.0), aussen(w1, 1.0), 1.0), (aussen(w1, 6.0), aussen(w0, 6.0), .86)): n.viereck(a, b, P(w1 if f == 1 else w0, tief, 2.4), P(w0 if f == 1 else w1, tief, 2.4), hell(HELLH if i % 2 else RING, f * random.uniform(.92, 1.06)))
fertig(n, "MTKerbe")

# ---------------------------------------------------------------- Wurzeln: Bögen zum Durchlaufen
BOGEN = [20, 68, 100, 163, 197, 238, 274, 326]       # Winkel der Füße. Frei: vorne das Tor, 40 der Korb, um 127 die Werft


def bogen(n, w, k=8, dick=1.0):
    s = -1 if w == 20 else 1; f = random.uniform(.92, 1.08)
    pf = [P(w - 16 * s, 11.5, 12.5 * f), P(w - 13 * s, 16.0, 11.6 * f), P(w - 8 * s, 20.6, 8.9 * f), P(w - 3 * s, 23.6, 4.6), P(w, 24.6, 1.0), P(w + 1 * s, 25.2, -1.6)]
    n.rohr(pf, [2.7 * dick, 2.25 * dick, 1.7 * dick, 1.45 * dick, 1.75 * dick, 2.4 * dick], k, lambda p: hell(mix(RINDE, RINDE_H, random.random() * .6) if random.random() > .35 * (p.z > 6) else MOOS2, random.uniform(.8, 1.1)))
    return pf


n = neu(1852)
for w in BOGEN: bogen(n, w)
for w in (57, 85, 147, 180, 218, 256, 286, 340):     # flache Schlangen am Boden
    L = random.uniform(21, 25); s = random.choice((-1, 1)); n.rohr([P(w, 13.5, 3.4), P(w + 2 * s, 16.5, 1.5), P(w - 3 * s, 19.5, .75), P(w + 2 * s, L, -.45)], [1.9, 1.25, .8, .3], 6, lambda p: hell(mix(RINDE_T, RINDE, random.random()), random.uniform(.85, 1.15)))
fertig(n, "MTWurzeln")

# ---------------------------------------------------------------- Türrahmen: dicke Wülste
n = neu(1853)
for tw, b, u, o in TUEREN:
    pf = []; q = quer(tw)
    for t in range(9):
        a = math.pi * t / 8; x = -math.cos(a) * (b + .35); z = u - .4 + (o - u + .7) * (math.sin(a) ** .55); wx = tw + math.degrees(x / R(z)); pf.append(P(wx, R(z) * 1.02 + .1, z))
    n.rohr(pf, [.95 if tw == 0 else .62] * 9, 6, lambda p: hell(RINDE_H, random.uniform(.75, 1.05)))
fertig(n, "MTRahmen")

# ---------------------------------------------------------------- Äste und Krone. Frei bleiben: Korb-Schacht, Wege, Blick nach vorne, Ast-Wald
AESTE = [  # [Winkel, Höhe, Länge, steigt um, Dicke, Büschel-Größe]
    (95, 76, 30, 7, 2.6, 6.2), (150, 82, 27, 6, 2.3, 5.6), (215, 91, 26, 6, 2.1, 5.4), (345, 80, 22, 8, 2.0, 4.8),
    (75, 98, 30, 9, 2.4, 6.6), (135, 104, 34, 8, 2.6, 7.6), (190, 108, 32, 9, 2.5, 7.4), (240, 112, 33, 8, 2.5, 7.6), (335, 111, 29, 9, 2.1, 6.4),
    (100, 127, 46, 13, 2.8, 11.5), (155, 131, 47, 14, 2.8, 12.0), (212, 128, 48, 14, 2.8, 12.0), (268, 126, 47, 14, 2.8, 11.5), (312, 131, 44, 15, 2.6, 11.0), (5, 139, 40, 16, 2.4, 10.5), (62, 137, 42, 15, 2.4, 10.5),
    (120, 147, 34, 14, 2.0, 11.5), (200, 149, 34, 14, 2.0, 11.5), (285, 148, 35, 14, 2.0, 11.0), (345, 151, 30, 13, 1.8, 10.5), (50, 150, 30, 13, 1.8, 10.5)]


def weg_h(pf, w):  # Höhen, in denen der Weg pf den Winkel w kreuzt
    h0, h1, w0, dr = pf; return [h0 + (h1 - h0) * ((w - w0) % 360 + 360 * k) / dr for k in range(2) if ((w - w0) % 360 + 360 * k) <= dr]


def ausweichen(w, h):  # kein Ast wächst durch einen Weg
    while any(-2.6 < h - hh < 4.6 for pf in (PFAD3, PFAD4) for hh in weg_h(pf, w)): h += .5
    return h


AESTE = [(w, ausweichen(w, h), *r_) for w, h, *r_ in AESTE]


def ast_pfad(w, h, L, st): r = R(h); return [P(w, r * .55, h - 1.0), P(w + 2, r + L * .3, h + st * .18), P(w - 2, r + L * .65, h + st * .5), P(w + 1, r + L, h + st)]


n = neu(1854)
for w, h, L, st, d, g in AESTE: n.rohr(ast_pfad(w, h, L, st), [d * 1.25, d, d * .7, d * .35], 7, lambda p: hell(mix(RINDE, RINDE_H, random.random() * .7), random.uniform(.8, 1.12)))
for w, h, L, st, d, g in AESTE[::2]: p = ast_pfad(w, h, L, st); n.rohr([p[1], p[1] + P(w + 45, 5, 2.4), p[1] + P(w + 38, 9, 6)], [d * .55, d * .4, d * .15], 5, bunt(RINDE))
fertig(n, "MTAeste")
kron = []                                            # [Mitte, Größe, Farbe]
random.seed(1855)
for w, h, L, st, d, g in AESTE:
    p = ast_pfad(w, h, L, st); obere = min(1, max(0, (h - 76) / 76))
    c0 = mix(LILA1, LILA3, min(1, .25 + obere * .7)); c1 = mix(LILA2, LILA4, min(1, .2 + obere)); c1 = mix(c1, lin('e08ad8'), random.uniform(0, .45))
    kron.append((p[3] + HOCH * g * .25, g, c1)); kron.append((p[2] + P(w + 60, g * .75, g * .3), g * .82, c0)); kron.append((p[2] + P(w - 60, g * .75, g * .2), g * .78, c0)); kron.append((p[3] + P(w + 95, g * .95, -g * .15), g * .68, c0)); kron.append((p[3] + P(w - 95, g * .95, g * .1), g * .7, c1))
for w, r, h, g in ((0, 0, 172, 11), (70, 12, 166, 10.5), (190, 12, 165, 10.8), (310, 12, 166, 10.2), (130, 17, 159, 10.4), (250, 17, 159, 10.4), (10, 17, 160, 9.8)): kron.append((P(w, r, h), g, mix(LILA4, lin('f0a6e0'), .35) if h > 160 else LILA4))


def frei(m, g):
    w = math.degrees(math.atan2(m.x, m.y)); r = math.hypot(m.x, m.y)
    if m.z < 122 + g and (m - P(KORB_W, KORB_R, m.z)).length < g + 3.4: return False           # Korb-Schacht
    if 84 < m.z < 128 and r - g * .9 < 19: return False                                         # Deck und Weg
    if 52 < m.z <= 84 + g and r - g < 20: return False
    if 112 < m.z - g * .8 < 127 and ab(w, 0) < 34: return False                                 # Blick zum Camp
    if ab(w, 285) < 24 and 80 < m.z + g and m.z - g < 103: return False                         # Ast-Wald
    return True


vor = len(kron); kron = [k for k in kron if frei(k[0], k[1])]; print("Büschel", vor, "->", len(kron))


def bueschel(n, m, g, c, zacken=9):
    n.klump(m, g, lambda nn, p: hell(c, random.uniform(.9, 1.12) * (1.22 if nn.z > .45 else .74 if nn.z < -.25 else 1)), .74, .13)
    for _ in range(zacken):                          # große Blätter machen den Rand knackig
        a = random.random() * TAU; e = random.uniform(-.35, .75); d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)))
        n.blatt(m + Vector((d.x, d.y, d.z * .74)) * g * .8, d + HOCH * .15, g * random.uniform(.5, .72), g * .42, hell(c, random.uniform(.95, 1.3)), .3, .8)


n = neu(1856)
for m, g, c in kron: bueschel(n, m, g, c)
fertig(n, "MTKrone")
n = neu(1857)                                        # Blüten: nur wenn er stehen bleibt
for m, g, c in kron:
    for _ in range(4):
        a = random.random() * TAU; e = random.uniform(-.2, 1.1); d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e))); p = m + Vector((d.x, d.y, d.z * .74)) * g * 1.02; q = d.to_track_quat('Z', 'Y'); s = random.uniform(1.1, 1.9)
        f = random.choice((ROSA, lin('ffd0e4'), lin('ffe9a8')))
        for k in range(5): b = k * TAU / 5; n.tri(p, p + q @ Vector((math.cos(b - .45) * s, math.sin(b - .45) * s, s * .35)), p + q @ Vector((math.cos(b + .45) * s, math.sin(b + .45) * s, s * .35)), hell(f, random.uniform(.92, 1.05)))
        n.blatt(p, d, s * .5, s * .3, HARZH, .1, 0)
fertig(n, "MTBlueten")

# ---------------------------------------------------------------- Ranken, Lianen, Pilze, Moos
n = neu(1858)
for w, h, L, st, d, g in AESTE[:13]:
    p = ast_pfad(w, h, L, st)
    for t in (.35, .75):
        a = p[1].lerp(p[2], t) + quer(w) * random.uniform(-1, 1); l = random.uniform(9, 24)
        if a.z - l < 90 and ab(w, 285) < 20: continue
        n.rohr([a, a - HOCH * l * .5 + P(w, random.uniform(-.8, .8)), a - HOCH * l], [.16, .13, .06], 4, bunt(LAUB2))
        for q in range(int(l / 2.6)): b = a - HOCH * (1.5 + q * 2.6); n.blatt(b, Vector((random.uniform(-1, 1), random.uniform(-1, 1), -.2)), 1.5, .8, hell(LAUB, random.uniform(.8, 1.15)), .2, .5)
for w, h, L, st, d, g in AESTE:                      # Moos oben auf den Ästen
    p = ast_pfad(w, h, L, st)
    for t in (.2, .55, .9): m = p[1].lerp(p[2], t); klumpen(n, m + HOCH * d * .62, d * random.uniform(.8, 1.05), MOOS if random.random() < .6 else MOOS2, .38)
for i in range(26):                                  # Baumpilze am Stamm
    w = random.uniform(0, 360); h = random.choice((random.uniform(8, 24), random.uniform(31, 50), random.uniform(60, 80)))
    if any(ab(w, tw) < 24 and u - 4 < h < o + 3 for tw, b, u, o in TUEREN) or ab(w, 0) < 34 and h > 12 or any(-1 < h - x < 6 for x in weg_h(PFAD3, w)): continue
    p = aussen(w, h); s = random.uniform(1.0, 2.1); ri = [p + quer(w) * math.cos(a) * s + P(w, 1) * (math.sin(a) * s * .9 - .3) for a in [k * math.pi / 6 for k in range(7)]]
    for a, b in zip(ri, ri[1:]): n.tri(p + HOCH * s * .5, a, b, hell(TUCH, random.uniform(.85, 1.1))); n.tri(p - HOCH * .12, b, a, CREME)
fertig(n, "MTRanken")

# ---------------------------------------------------------------- Harz-Adern in den Spalten
n = neu(1859)


def ader(n, k, von, bis, seg, breit, vor=0.0):
    alt = None
    for i in range(seg + 1):
        h = von + (bis - von) * i / seg; w = (k + .5) * 360 / RIPPEN + DREH * h + 1.6 * math.sin(h * .55 + k); b = breit * (.35 + .65 * math.sin(math.pi * min(1, (i + .6) / (seg + 1)))) * (1.25 if i % 2 else .8)
        m = P(w, R(h) * (1 - .55 * .15) + .78 + vor, h); a_ = (m - quer(w) * b, m + quer(w) * b)
        if alt and not offen(w, h) and not offen(w, h - 1.5): n.viereck(alt[0], alt[1], a_[1], a_[0], HARZ if i % 3 else HARZH)
        alt = a_


for k, von, bis in ((0, 6, 68), (2, 10, 100), (3, 3, 48), (5, 4, 92), (6, 14, 60), (8, 5, 80), (9, 8, 52), (10, 20, 104), (4, 60, 116), (1, 70, 118)): ader(n, k, von, bis, int((bis - von) / 3.4), .5)
fertig(n, "MTAdern")

# ---------------------------------------------------------------- Wasserfall aus dem Astloch (Winkel 300), Teich am Boden
WF, WH = 300.0, 45.0
n = neu(1860); m = P(WF, R(WH) + .4, WH); q = quer(WF)
n.rohr([m + q * math.cos(a) * 2.6 + HOCH * math.sin(a) * 2.2 for a in [k * TAU / 12 for k in range(13)]], [.8] * 13, 6, lambda p: hell(RINDE_H, random.uniform(.8, 1.05)), False)
ri = [m + q * math.cos(a) * 2.3 + HOCH * math.sin(a) * 1.9 - P(WF, .3) for a in [k * TAU / 12 for k in range(12)]]
for i in range(12): n.tri(m - P(WF, .5), ri[i], ri[(i + 1) % 12], DUNKEL)
for i in range(13): klumpen(n, P(WF, 20.4, .1) + Vector((math.cos(i / 13 * TAU) * 3.4, math.sin(i / 13 * TAU) * 3.4, 0)), random.uniform(.6, 1.0), STEIN if i % 3 else MOOS2, .75)
fertig(n, "MTAstloch")
n = neu(1861)                                        # Wasser: Farbe r = Bahn, das Spiel lässt es fließen
for s, (x, br, lang, vor) in enumerate(((-.75, .5, 1, .3), (0, .62, 1, .75), (.72, .46, 1, .4), (-1.25, .26, .62, .1), (1.2, .24, .5, .15), (-.35, .2, 1, 1.05), (.42, .16, .85, 1.1))):
    alt = None
    for i in range(15):
        t = i / 14 * lang; br_ = br * (.8 + .75 * t) * random.uniform(.85, 1.15) * (1 if i < 14 or lang == 1 else .15)
        p = P(WF, R(WH) + .3 + vor + 5.6 * t ** .5) + q * x * (.9 + .75 * t); p.z = WH - .9 - (WH - 1.0) * t ** 1.5; z = (p - q * br_, p + q * br_)
        if alt: n.viereck(alt[0], alt[1], z[1], z[0], hell(mix(lin('8fd0f0'), (1, 1, 1), .75 if s > 4 or i > 12 else random.uniform(0, .35)), random.uniform(.9, 1.1)))
        alt = z
for i in range(16): klumpen(n, P(WF, 20.2, .35) + Vector((math.cos(i / 16 * TAU) * random.uniform(.6, 2.2), math.sin(i / 16 * TAU) * random.uniform(.6, 2.2), 0)), random.uniform(.35, .75), (.95, .98, 1), .7, .1)
te = [P(WF, 20.4, .28) + Vector((math.cos(k / 13 * TAU) * 3.3, math.sin(k / 13 * TAU) * 3.3, 0)) for k in range(13)]
for i in range(13): n.tri(P(WF, 20.4, .3), te[i], te[(i + 1) % 13], hell(lin('5cb4dc'), random.uniform(.9, 1.1)))
fertig(n, "MTWasser")

# ---------------------------------------------------------------- Wolken um die Krone, Wolkenmeer für den Blick von oben
WOLKE = lin('e9e2f4'); WOLKE2 = lin('b9aed4')
n = neu(1862)
for i in range(15):
    w = i * 24 + random.uniform(-7, 7); r = random.uniform(31, 47); h = random.uniform(99, 109); g = random.uniform(4.5, 7.5)
    if ab(w, 285) < 26 or ab(w, 0) < 14: continue
    for k in range(5): klumpen(n, P(w, r, h) + quer(w) * (k - 2) * g * .85 + HOCH * random.uniform(-.6, 1.4), g * (1 - .16 * abs(k - 2)) * random.uniform(.85, 1.1), WOLKE if k % 2 else mix(WOLKE, WOLKE2, .4), .5, .1)
fertig(n, "MTWolken")
n = neu(1863)
for i in range(150):
    w = random.uniform(0, 360); r = 62 + 330 * math.sqrt(random.random()); g = 11 + r * .075
    if ab(w, 0) < 9 + 700 / r and r > 80: continue    # ein Loch in den Wolken: da unten liegt das Camp
    klumpen(n, P(w, r, 88 + random.uniform(-6, 5) - r * .02), g, mix(WOLKE, WOLKE2, random.random() * .7), .34, .1)
fertig(n, "MTWolkenmeer")

# ---------------------------------------------------------------- Riesenast: oben flach und moosig, darauf wachsen Bäume
n = neu(1864); st = [8, 14, 20, 26, 32, 38, 44, 50, 55]; QU = [(-1, -.35), (-.93, 0), (-.45, 0), (0, 0), (.45, 0), (.93, 0), (1, -.35), (.8, -1.05), (.3, -1.5), (-.3, -1.5), (-.8, -1.05)]
ri = [[P(AW, r) + quer(AW) * x * riesenast(r) * random.uniform(.95, 1.05) + HOCH * (84.0 + z * riesenast(r) * .9 * (1 if z > -.2 else random.uniform(.9, 1.12))) for x, z in QU] for r in st]
for a, b in zip(ri, ri[1:]):
    for i in range(len(QU)):
        j = (i + 1) % len(QU); oben = 1 <= i <= 4; c = mix(MOOS2, LAUB, random.uniform(.35, .65)) if oben else mix(RINDE_T, RINDE_H, random.uniform(.2, .8))
        n.tri(a[i], a[j], b[j], hell(c, random.uniform(.85, 1.1))); n.tri(a[i], b[j], b[i], hell(c, random.uniform(.85, 1.1)))
fertig(n, "MTAstboden")
n = neu(1865)
for x, z, g in ((0, 1.5, 6.5), (-6, -1, 5.2), (6, -1.5, 5.4), (0, -5, 5.6)): bueschel(n, P(AW, 60) + quer(AW) * x + HOCH * (83 + z), g, mix(LILA2, LILA4, random.random()))
for i in range(34):
    r = random.uniform(18, 53); x = random.uniform(-.85, .85) * riesenast(r); p = P(AW, r) + quer(AW) * x + HOCH * 84
    if any((P(AW, a) + quer(AW) * b - P(AW, r) - quer(AW) * x).length < 1.6 for a, b in ASTBAUM): continue
    if i % 4: [n.blatt(p, (random.uniform(-1, 1), random.uniform(-1, 1), 1.6), random.uniform(.5, .9), .22, hell(LAUB, random.uniform(.8, 1.2)), .2, .4) for _ in range(5)]
    else: stange(n, p, p + HOCH * .45, .1, CREME); n.kugel(p + HOCH * .42, .32, 7, 2, ROT if i % 8 else TUCH, .5, 1, .8)
fertig(n, "MTAstdeko")

# ---------------------------------------------------------------- Ende: Stumpf mit Rand und der liegende Riese
n = neu(1866); stammnetz(n, SP, [-1.5, 0, 1.6, 3.4, 4.6])
o_ = [aussen(i * 360 / SP + DREH * 4.6, 4.6) for i in range(SP)]; stufen = [1, .93, .84, RI(4.6) / R(4.6) * .97]
for i in range(SP):
    j = (i + 1) % SP
    if offen(i * 360 / SP + DREH * 4.6 + 4, 3.4) and ab(i * 360 / SP + 8, 0) < 40: continue
    for q in range(3):
        a, b = stufen[q], stufen[q + 1]; f = lambda p, k: Vector((p.x * k, p.y * k, 4.6 + .05 * q)); n.viereck(f(o_[i], a), f(o_[j], a), f(o_[j], b), f(o_[i], b), hell(HELLH if q % 2 else RING, random.uniform(.9, 1.1)))
for i in range(7): w = i * 51 + 20; brett(n, P(w, 13.6, 5.2), P(w, 1), quer(w), HOCH, (.5, .35, random.uniform(.8, 2.0)), HELLH, .2)
fertig(n, "MTStumpf")
LW, L0 = 83.0, 24.0                                   # Richtung und Anfang vom liegenden Stamm; Höhe h am Baum liegt bei L0 + h - 6


def achse(h): return R(h) * .62


def lieg(p, h):                                       # Punkt (x, y) im Querschnitt bei Höhe h -> liegend
    return P(LW, L0 + h - 6) + quer(LW) * p.x + HOCH * (achse(h) + min(p.y, R(h) * .93))


def liegstueck(name, hs, seed):
    n = neu(seed); g = [[(lieg(aussen(i * 360 / SP + DREH * h, h), h), rippe(i * 360 / SP + DREH * h, h)[1]) for i in range(SP)] for h in hs]
    for a, b in zip(g, g[1:]):
        for i in range(SP):
            j = (i + 1) % SP; p = [a[i], a[j], b[j], b[i]]; m = sum((q[0] for q in p), Vector()) / 4; f = sum(q[1] for q in p) / 4
            if max(q[0].z for q in p) < -.3: continue
            c = mix(RINDE_T, mix(RINDE, RINDE_H, max(0, f - .6) * 2), min(1, f * 1.25)); c = mix(MOOS2, MOOS, random.random() * .6) if m.z > R(20) * 1.35 and random.random() < .5 else c
            n.viereck(*[q[0] for q in p], hell(c, random.uniform(.88, 1.12)))
    for h, sg in ((hs[0], 1), (hs[-1], -1)):          # Schnittfläche: außen Holz, innen hohl und dunkel
        o = [lieg(aussen(i * 360 / SP + DREH * h, h), h) for i in range(SP)]; m = P(LW, L0 + h - 6) + HOCH * achse(h); k0 = .8 if h < 80 else .3
        for i in range(SP):
            j = (i + 1) % SP; f = lambda p, k: m + (p - m) * k
            for q, (x, y) in enumerate(((1, .93), (.93, .86), (.86, k0))): n.viereck(f(o[i], x), f(o[j], x), f(o[j], y), f(o[i], y), hell(HELLH if q % 2 else RING, random.uniform(.9, 1.08)))
            n.tri(f(o[i], k0), f(o[j], k0), m + P(LW, sg * 5), hell(DUNKEL, random.uniform(.8, 1.4)))
    fertig(n, name)


liegstueck("MTLieg0", [6, 9, 13, 18, 24, 30, 37, 44, 51, 57, 63, 69, 75, 82], 1867)
liegstueck("MTLieg1", [100, 106, 113, 120, 128, 138, 150], 1868)
n = neu(1869)                                        # abgebrochene Äste, Krone am Ende, Pilze
for h, x, l in ((20, 1, 9), (46, -1, 10), (70, 1, 11), (104, -1, 8), (112, 1, 9)): a = P(LW, L0 + h - 6) + quer(LW) * x * R(h) * .7 + HOCH * achse(h) * 1.3; stamm(n, a, a + quer(LW) * x * l * .55 + HOCH * l * .8 + P(LW, 2), 1.5, RINDE, 7, .8)
for i in range(16): w = i * 22.5; bueschel(n, P(LW, L0 + 148 + random.uniform(-14, 8)) + quer(LW) * math.sin(math.radians(w)) * random.uniform(8, 19) + HOCH * random.uniform(1, 7), random.uniform(5, 8.5), mix(LILA2, LILA4, random.random()), 6)
for i in range(14):
    h = random.uniform(10, 80); a = P(LW, L0 + h - 6) + quer(LW) * random.choice((-1, 1)) * R(h) * .45 + HOCH * (achse(h) + R(h) * .8); stange(n, a, a + HOCH * 1.1, .22, CREME); n.kugel(a + HOCH * 1.0, .8, 8, 2, ROT if i % 2 else TUCH, .5, 1, .7)
fertig(n, "MTLiegDeko")
for w in (LW,):                                      # Hängebrücke über den Waldweg
    n = neu(1871)
    za = achse(82) + R(82) * .93; zb = achse(100) + R(100) * .93; N_ = 24; pf = []
    for i in range(N_ + 1): t = i / N_; pf.append(P(LW, L0 + 76 - .6 + 19.2 * t) + HOCH * (za + (zb - za) * t - 1.0 * math.sin(math.pi * t) + .05))
    for a, b in zip(pf, pf[1:]): brett(n, (a + b) / 2, b - a, quer(LW), HOCH, (.68, 3.0, .12), hell(HOLZ, random.uniform(.85, 1.15)))
    for s in (-1.5, 1.5):
        n.rohr([p + quer(LW) * s + HOCH * 1.05 for p in pf], [.06] * len(pf), 4, SEIL, False)
        for p in pf[::4]: stange(n, p + quer(LW) * s, p + quer(LW) * s + HOCH * 1.1, .08, HOLZ2, 5)
    fertig(n, "MTHaengebruecke")

# ---------------------------------------------------------------- Blick von oben: das Camp ganz klein (Ursprung Camp-Mitte, 1:7 im Spiel 200 m entfernt)
n = neu(1872)
g = [[(P(w, r, .1 * (r > 10)), w, r) for w in range(0, 360, 20)] for r in (0, 9.6, 14, 21, 29)]
for a, b in zip(g, g[1:]):
    for i in range(18): j = (i + 1) % 18; n.viereck(a[i][0], a[j][0], b[j][0], b[i][0], hell(lin('a98a58') if a[i][2] < 9 else LAUB2, random.uniform(.8, 1.1)))
for i in range(210):
    w = random.uniform(0, 360); r = random.uniform(10.6, 28.5); p = P(w, r, .1); s = random.uniform(.8, 1.35)
    if ab(w, 180) < 4: continue
    n.loft([n.ring(p, s * .8, 5), n.ring(p + HOCH * s * 1.9, .05, 5)], bunt(LAUB if r < 20 else LAUB2, .75, 1.15), False)
for i in range(40): w = i * 9; kiste(n, P(w, 9.9, .4), (.22, .22, .9), HOLZ2)
for w, r, s, c in ((20, 5, 1.2, ROT), (75, 6.5, 1.0, TUERKIS), (130, 5.5, 1.3, TUCH), (180, 7, 1.0, ROT), (235, 6, 1.2, BLAU), (300, 6, 1.4, ROT), (335, 7.6, .9, TUCH)):
    p = P(w, r); kiste(n, p + HOCH * s * .5, (s * 1.5, s * 1.2, s), HOLZ, w); [kiste(n, p + HOCH * s * .5 + P(k * 90, s * .78), (.35, .35, .4), WARM) for k in range(4)]; n.loft([n.ring(p + HOCH * s, s * 1.25, 4, math.radians(45 - w)), n.ring(p + HOCH * s * 2, .05, 4)], bunt(c), False)
n.loft([n.ring((0, 0, .1), .9, 6), n.ring((0, 0, 1.6), .05, 6)], WARM, False)
stange(n, P(60, 8.6), P(60, 8.6, 4.4), .55, CREME, 8, .4); kiste(n, P(60, 8.6, 4.8), (.8, .8, .7), HARZH); n.loft([n.ring(P(60, 8.6, 5.15), .7, 8), n.ring(P(60, 8.6, 5.9), .03, 8)], ROT, False)
for i in range(22): w = i * 16.4; klumpen(n, P(w, 30.5, random.uniform(-1.5, 1.0)), random.uniform(3.6, 5.4), mix(WOLKE, WOLKE2, random.random() * .6), .45, .1)
fertig(n, "MTCampblick")

print("Dreiecke außen", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "mega.glb"), list(out.values()))

# ================================================================ Fernbild: ein Netz
n = neu(1870)
stammnetz(n, 22, [-1, 5, 12, 26, 42, 56, 66, 80, 100, 120, 140, 166], False)
for w in BOGEN: bogen(n, w, 5)
for w, h, L, st, d, g in AESTE: n.rohr(ast_pfad(w, h, L, st)[::1], [d * 1.25, d, d * .7, d * .35], 4, bunt(RINDE), False)
stamm(n, P(285, 9, 80), P(285, 50, 83), 4.6, RINDE, 7, 3.0)
for m, g, c in kron:
    if g > 7.3: n.klump(m, g * 1.12, lambda nn, p: hell(c, random.uniform(.9, 1.1) * (1.22 if nn.z > .45 else .74 if nn.z < -.25 else 1)), .76, .16)
for k, von, bis in ((0, 6, 68), (2, 10, 100), (3, 3, 48), (5, 4, 92), (6, 14, 60), (8, 5, 80), (10, 20, 104)): ader(n, k, von, bis, 9, 1.1, 1.3)
F = n.obj("MegaFern", B.M)
raus(os.path.join(D, "..", "models", "mega_fern.glb"), [F])

if len(sys.argv) > 1:
    O = sys.argv[1]; bpy.ops.mesh.primitive_plane_add(size=3000); bo = bpy.context.object
    bm = bpy.data.materials.new("Bo"); bm.use_nodes = True; bm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.07, .13, .05, 1); bo.data.materials.append(bm)
    alle = [o for k, o in out.items() if k not in ("MTBlueten", "MTWolkenmeer", "MTStumpf", "MTLieg0", "MTLieg1", "MTLiegDeko", "MTHaengebruecke", "MTCampblick")] + [bo]
    bild(os.path.join(O, "mega_weit.jpg"), alle, P(-14, 215, 24), (0, 0, 84), (900, 1100), 24)
    bild(os.path.join(O, "mega_nah.jpg"), alle, P(-10, 62, 3), (0, 0, 30), (1280, 800), 22)
    bild(os.path.join(O, "mega_fern.jpg"), [F, bo], P(-14, 215, 24), (0, 0, 84), (500, 620), 24)
    bild(os.path.join(O, "mega_lieg.jpg"), [out[k] for k in ("MTStumpf", "MTLieg0", "MTLieg1", "MTLiegDeko", "MTHaengebruecke")] + [bo], P(30, 110, 45), P(80, 85, 5), (1280, 720), 22)
    bild(os.path.join(O, "mega_ast.jpg"), alle, P(320, 60, 96), P(285, 30, 84), (1280, 720), 22)
    bild(os.path.join(O, "mega_camp.jpg"), [out["MTCampblick"]], (0, -60, 30), (0, 0, 0), (900, 600), 50)
