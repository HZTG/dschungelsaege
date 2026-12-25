# Runde 196, Punkt 163: der Schnee-Berg. Ein Weg windet sich in anderthalb Runden vom Fuß (vorne, zum Dorf) bis zum Gipfel.
# Felsstufen mit Schnee auf jedem Absatz, Laternen am Weg, ein gefrorener Wasserfall, ein Mammut im Eis und eine Gipfelglocke.
# Weg-Formel (r, h je Runde u) steht genauso in schneeberg.gd. Aufruf: python art/berg198.py [Vorschau-Ordner] -> models/berg198.glb
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit183 import *
T, HB, R_OBEN, R_UNTEN, BREIT, FUSS = 1.6, 21.38, 6.6, 34.6, 1.9, 38.3
FELS = lin("7b8494"); FELSD = lin("59627a"); FELSW = lin("9a96a0"); SCHNEE = lin("f4f8ff"); SCHNEES = lin("d3e2f5"); WEG = lin("e3e9f0")
HOLZ = lin("7a4d2c"); HELL = lin("b98552"); EIS = lin("8fd6f2"); EISH = lin("d8f6ff"); GOLD = lin("f2b83e"); ROT = lin("d8432f"); WARM = lin("ffc65c")


def r_(u): return R_OBEN + (R_UNTEN - R_OBEN) * u / T
def h_(u): return HB * (1 - u / T) + .04
def w_(u): return (u - T) * 360
def weich(x): x = min(1, max(0, x)); return x * x * (3 - 2 * x)
def rand_(u): return r_(u) - BREIT + 2 * BREIT * weich(u / .14)  # Außenrand: oben läuft der Weg in die Kuppe aus


random.seed(198)
U_MAMMUT = 1.05  # wie in schneeberg.gd
SP = 84; N = int(round(T * SP)); STUFEN = ((.05, .2), (.2, .31), (.3, .55), (.52, .64), (.62, .86), (.84, .93))
rausch = [[(random.uniform(-.05, .05), random.uniform(-.06, .06)) for _ in STUFEN] for _ in range(N + 1)]
# große Felsrippen: weiche Wellen statt lauter Zufall
rippe = [math.sin(i / SP * TAU * 5.3) * .5 + math.sin(i / SP * TAU * 11.7 + 1) * .5 for i in range(N + 1)]
rippe2 = [math.sin(i / SP * TAU * 3.1 + 2) * .6 + math.sin(i / SP * TAU * 8.3) * .4 for i in range(N + 1)]


def profil(w, ro, ho, ru, hu, i):
    """Felsstufen von (ro, ho) außen hinunter bis (ru, hu); Zeile i bestimmt Rippen und Zufall"""
    k = min(1.0, max(0.0, ho - hu) / 7); pts = [P(w, ro, ho)]
    for n_, ((t, s_), (a, b)) in enumerate(zip(STUFEN, rausch[i])):
        x = t + (a + rippe[i] * .075 + (rippe2[i] * .05 if n_ > 2 else 0)) * k; y = s_ + (b + rippe2[i] * (.07 if n_ in (2, 3) else .03)) * k
        pts.append(P(w, ro + (ru - ro) * min(.97, max(.02, x)), ho + (hu - ho) * min(.98, max(0, y))))
    return pts + [P(w, ru, hu)]


def hang(i):
    """vom Außenrand des Wegs den Fels hinunter bis zum Weg eine Runde tiefer (oder bis zum Boden)"""
    u = i / SP; q = weich((u + 1 - T) / .4)
    ru, hu = (r_(u + 1) - BREIT, h_(u + 1)) if u + 1 <= T else (r_(T) - BREIT + (FUSS - r_(T) + BREIT) * q, .04 - .64 * q)
    if abs(u + 1 - U_MAMMUT) < 2.6 / SP:  # Platz für die Höhle: der Fels beginnt erst dahinter
        p = profil(w_(u), rand_(u), h_(u), ru - 5.4, hu, i); p.pop(5)
        return p + [P(w_(u), ru, hu)]
    return profil(w_(u), rand_(u), h_(u), ru, hu, i)


def fels(n, a, b, c, d):
    """Viereck in zwei Dreiecken: flach = Schnee, steil = Fels mit Bändern"""
    for t in ((a, b, c), (a, c, d)):
        m = (Vector(t[1]) - Vector(t[0])).cross(Vector(t[2]) - Vector(t[0]))
        if m.length < 1e-5: continue
        steil = abs(m.normalized().z); z = (t[0][2] + t[1][2] + t[2][2]) / 3
        c_ = random.choice((SCHNEE, SCHNEE, SCHNEES)) if steil > .66 else (FELS, FELSD, FELSW)[int(z * .9 + 40 + .4 * math.sin(t[0][0] * .3)) % 3]
        n.tri(*t, hell(c_, random.uniform(.92, 1.06)))


n = neu(5)
innen = [P(w_(i / SP), r_(i / SP) - BREIT, h_(i / SP)) for i in range(N + 1)]
aussen = [P(w_(i / SP), rand_(i / SP), h_(i / SP)) for i in range(N + 1)]
mitte = [P(w_(i / SP), (r_(i / SP) - BREIT + rand_(i / SP)) / 2 + random.uniform(-.2, .2) * min(1, i / 12), h_(i / SP) - .03) for i in range(N + 1)]
haenge = [hang(i) for i in range(N + 1)]
for i in range(N):
    j = i + 1
    n.viereck(innen[i], mitte[i], mitte[j], innen[j], hell(WEG, random.uniform(.94, 1.02))); n.viereck(mitte[i], aussen[i], aussen[j], mitte[j], hell(WEG, random.uniform(.9, 1.0)))
    for a, b in zip(range(len(haenge[i])), range(1, len(haenge[i]))): fels(n, haenge[i][a], haenge[i][b], haenge[j][b], haenge[j][a])
# Gipfel: vom Weg der ersten Runde hoch zur Kuppe
R_K = R_OBEN - BREIT
def kuppe(i): u = i / SP; return profil(w_(u), R_K, HB + .04, r_(u) - BREIT, h_(u), i % SP)[::-1]
ku = [kuppe(i) for i in range(SP + 1)]
for i in range(SP):
    for a in range(len(STUFEN) + 1): fels(n, ku[i + 1][a], ku[i][a], ku[i][a + 1], ku[i + 1][a + 1])
    n.tri((0, 0, HB + .04), ku[i + 1][-1], ku[i][-1], hell(SCHNEE, random.uniform(.95, 1.03)))
fertig(n, "SBerg")

# ---- Zubehör am Weg, ein Netz
n = neu(6)
for i in range(11, N - 2, 7):  # Laternenpfähle am Außenrand, dazwischen ein Seil
    u = i / SP; p = P(w_(u), r_(u) + BREIT - .22, h_(u) - .1); q = p + Vector((0, 0, 1.5 if (i // 7) % 2 else 1.05))
    stange(n, p, q, .07, HOLZ, 6); n.klump(q + Vector((0, 0, .05)), .13, SCHNEE, .5)
    if (i // 7) % 2:
        d = P(w_(u), 1); a = q - d * .36 + Vector((0, 0, -.12)); stange(n, q - Vector((0, 0, .12)), a, .035, HOLZ, 5)
        n.rohr([a - Vector((0, 0, .1)), a - Vector((0, 0, .2)), a - Vector((0, 0, .38))], [.05, .11, .08], 6, glut(WARM)); n.kugel(a - Vector((0, 0, .08)), .13, 6, 2, HOLZ, .5)
    if i + 7 < N - 2:
        v = (i + 7) / SP; b = P(w_(v), r_(v) + BREIT - .22, h_(v) - .1 + .85); a = p + Vector((0, 0, .85)); m = (a + b) / 2 - Vector((0, 0, .22)); n.rohr([a, m, b], [.03] * 3, 4, lin("c9a566"))
for f, (i0, i1) in enumerate(((22, 28), (96, 100))):  # gefrorene Wasserfälle über die Felsstufen
    for i in range(i0, i1):
        for a in range(len(haenge[i]) - 1):
            v = [haenge[i][a], haenge[i][a + 1], haenge[i + 1][a + 1], haenge[i + 1][a]]
            v = [q + P(w_(i / SP), .28) + Vector((0, 0, .22 + .1 * math.sin(i * 2.1 + a))) for q in v]
            c = random.choice((EIS, EISH, glut(EIS, .55)))
            n.viereck(v[0], v[1], v[2], v[3], c)
        for a in (2, 4, 6):
            q = haenge[i][min(a, len(haenge[i]) - 1)] + P(w_(i / SP), .35); l = random.uniform(.6, 1.6); n.rohr([q + Vector((0, 0, .3)), q - Vector((0, 0, l))], [.16, .01], 5, glut(EISH, .5) if a == 4 else EISH)
for _ in range(26):  # Felshörner mit Schneemütze brechen die Stufen auf
    i = random.randrange(12, N - 20); q = haenge[i][random.choice((3, 4, 5, 6))]; g = random.uniform(.7, 1.5); w = w_(i / SP)
    if q.z < 1.5: continue
    d = P(w + random.uniform(-25, 25), .35, 1).normalized(); q = q - P(w, .5) - Vector((0, 0, .5))
    pf = [q, q + d * 1.3 * g, q + d * 2.4 * g, q + d * 3.1 * g]; n.rohr(pf, [1.15 * g, .85 * g, .42 * g, .05], 6, bunt(FELS, FELSD, FELSW)); n.rohr([pf[2] - d * .1, pf[3] + d * .12], [.5 * g, .04], 6, SCHNEE)
for _ in range(16):  # Eiskristalle in den Felsstufen
    i = random.randrange(6, N - SP // 2); q = haenge[i][random.choice((2, 4, 6))]
    for k in range(4): kristall(n, q + Vector((random.uniform(-.3, .3), random.uniform(-.3, .3), -.1)), P(w_(i / SP) + random.uniform(-30, 30), .5, 1), random.uniform(.5, 1.5), random.uniform(.1, .2), glut(EIS, .7) if k % 2 else EISH, None, 6)
for u in (.28, .62, .97, 1.3):  # Steinmännchen am inneren Rand
    p = P(w_(u), r_(u) - BREIT + .5, h_(u))
    for k in range(4): n.klump(p + Vector((random.uniform(-.04, .04), 0, .12 + k * .24)), .3 - k * .055, hell(FELSW, random.uniform(.85, 1.15)), .6)
for s, u in enumerate((1.42, 1.435, 1.4475)):  # Schneemann-Familie
    g = (1.0, .8, .5)[s]; p = P(w_(u), r_(u) - BREIT + .75, h_(u)); d = P(w_(u), 1); q = d.cross(HOCH)
    n.kugel(p + Vector((0, 0, .4 * g)), .46 * g, 9, 5, SCHNEE); n.kugel(p + Vector((0, 0, 1.0 * g)), .34 * g, 9, 5, SCHNEE); n.kugel(p + Vector((0, 0, 1.48 * g)), .24 * g, 9, 5, SCHNEE)
    n.rohr([p + Vector((0, 0, 1.48 * g)) + d * .2 * g, p + Vector((0, 0, 1.45 * g)) + d * .55 * g], [.05 * g, .005], 5, lin("ff8a2a"))
    for v in (-.09, .09): n.kugel(p + Vector((0, 0, 1.55 * g)) + d * .21 * g + q * v * g, .035 * g, 5, 3, lin("1c1a22"))
    n.rohr([p + Vector((0, 0, 1.24 * g)), p + Vector((0, 0, 1.33 * g))], [.27 * g] * 2, 9, (ROT, lin("23a39a"), GOLD)[s])
    for v in (-1, 1): stange(n, p + Vector((0, 0, 1.05 * g)) + q * v * .3 * g, p + Vector((0, 0, (1.5 if v > 0 else .9) * g)) + q * v * .75 * g, .03 * g, HOLZ, 4)
# Gipfel: Bretterdeck
for i in range(9):
    x = -3.2 + i * .8; l = math.sqrt(max(.5, 3.75 ** 2 - x * x)); brett(n, (x, 0, HB - .02), (1, 0, 0), (0, 1, 0), (.74, l * 2, .16), hell(HELL if i % 2 else HOLZ, random.uniform(.95, 1.2)))
fertig(n, "SDeko")

# ---- Mammut-Dame hinter Eis: Felstor (vorne +Y), sie schläft im Stehen
n = neu(7)
for i in range(11):
    w = math.pi * i / 10; x = math.cos(w) * 3.0; z = math.sin(w) * 3.9; n.klump((x, .1, z + .1), random.uniform(.75, 1.05), hell(random.choice((FELS, FELSD, FELSW)), random.uniform(.9, 1.1)), .95)
    if z > 1.6: n.klump((x * 1.06, .1, z + .85), .72, SCHNEE, .5)
for i in range(9): x = -2.2 + i * .55; l = random.uniform(.3, .8) * (1 if abs(x) > .9 else .55); z = 3.75 * math.sqrt(max(0, 1 - (x / 3.0) ** 2)) ; n.rohr([(x, .75, z), (x, .78, z - l)], [.14, .01], 5, EISH)
ringe = [[Vector((math.cos(i / 14 * TAU) * 2.7 * f, y, max(-.05, 1.6 + math.sin(i / 14 * TAU) * 2.0 * f))) for i in range(14)] for f, y in ((1.1, .2), (1.15, -1.6), (1.0, -4.2))]
n.loft(ringe, bunt(FELSD, lin("4a6a94")), True)
fertig(n, "SHoehle")
n = neu(8); FL = lin("8a5638"); FD = lin("6b3f2a"); HA = lin("a8704a"); BE = lin("fff3d8")
n.kugel((0, -1.9, 1.75), 1.35, 12, 7, bunt(FL, FD), platt=.95); n.kugel((0, -.95, 2.2), .95, 11, 7, bunt(FL, HA), platt=1.05); n.klump((0, -.95, 3.12), .5, HA, .7)
for x in (-.75, .75):
    for y in (-1.2, -2.6): n.rohr([(x, y, 1.2), (x, y, .5), (x * 1.04, y, 0)], [.42, .38, .42], 8, bunt(FD, FL))
    n.rohr([(x * .62, -.25, 1.95), (x * .95, .25, 1.35), (x * 1.0, .62, 1.45), (x * .72, .78, 1.95)], [.15, .13, .09, .02], 7, BE)
    n.blatt((x * 1.05, -1.0, 2.65), (x, .1, -.5), .85, .75, HA, teile=2)
    for i in range(9): n.blatt((x * (1.3 + .15 * math.sin(i)), -1.1 - i * .22, 1.75), (x * .5, .1, -1), .95, .34, hell(FL, random.uniform(.85, 1.25)))
n.rohr([(0, -.1, 2.1), (0, .28, 1.6), (0, .4, 1.0), (.05, .62, .62), (.12, .92, .7)], [.36, .27, .2, .16, .12], 8, bunt(FL, HA))
for i in range(7): n.blatt((random.uniform(-.35, .35), -.25, 3.1), (random.uniform(-.5, .5), .8, -.7), .75, .26, hell(HA, random.uniform(.9, 1.2)))
n.rohr([Vector((math.sin(w) * 1.02, -1.15 + math.cos(w) * .88, 1.42 + .1 * math.cos(w))) for w in (i / 14 * TAU for i in range(15))], [.17] * 15, 6, lambda p: ROT if int((math.atan2(p[0], p[1] + 1.15) + 9) * 2.6) % 2 else BE)
n.blatt((.6, -.32, 1.4), (.2, .4, -1), 1.05, .4, ROT)
fertig(n, "SMammut")
for name, f in (("SAugenZu", 0), ("SAugenAuf", 1)):
    n = neu(9)
    for x in (-.4, .4):
        m = Vector((x, -.13, 2.42))
        if f: n.kugel(m, .13, 8, 5, BE); n.kugel(m + Vector((-x * .1, .1, 0)), .075, 7, 4, lin("231820")); n.kugel(m + Vector((x * .06, .165, .04)), .022, 5, 3, glut(BE))
        else: n.rohr([m + Vector((-.13, .06, .02)), m + Vector((0, .1, -.05)), m + Vector((.13, .06, .02))], [.03] * 3, 5, lin("231820"))
    fertig(n, name)
n = neu(10)  # Eisscheibe
e = [Vector((math.cos(w) * 2.55, .42 + random.uniform(-.06, .06), max(0, math.sin(w) * 3.55))) for w in (math.pi * i / 12 for i in range(13))]
m = Vector((0, .5, 1.4))
for a, b in zip(e, e[1:] + e[:1]): n.tri(m, b, a, hell(EIS, random.uniform(.85, 1.2)))
fertig(n, "SEis")

n = neu(11); W = lin("fbfdff"); RS = lin("ffb6c0")  # Schneehase, schaut nach vorn
n.kugel((0, -.1, .2), .2, 9, 5, bunt(W, SCHNEES), platt=.9); n.kugel((0, .12, .36), .14, 8, 5, W); n.klump((0, -.3, .22), .08, W)
for x in (-.06, .06): n.blatt((x, .06, .46), (x * 2, -.25, 1), .32, .1, W, teile=2); n.kugel((x * 1.6, .21, .39), .022, 5, 3, lin("1c1a22")); n.klump((x * 1.7, .1, .05), .08, W, .6)
n.kugel((0, .255, .35), .022, 5, 3, RS); fertig(n, "SHase")

n = neu(12)  # Glockengestell, die Glocke hängt an (0, 0, 1.95)
for x in (-.75, .75):
    stange(n, (x, .35, 0), (x * .9, 0, 2.2), .08, HOLZ, 6); stange(n, (x, -.35, 0), (x * .9, 0, 2.2), .08, HOLZ, 6)
stange(n, (-.95, 0, 2.15), (.95, 0, 2.15), .09, HOLZ, 7)
for s in (-1, 1): n.viereck((-1.05, s * .5, 2.2), (1.05, s * .5, 2.2), (1.05, 0, 2.62), (-1.05, 0, 2.62), hell(SCHNEE, 1.0 if s > 0 else .92))
fertig(n, "SGestell")
n = neu(13); n.loft([n.ring((0, 0, z), r, 14) for r, z in ((.42, -.95), (.35, -.82), (.28, -.45), (.22, -.2), (.05, -.08))], bunt(GOLD, hell(GOLD, .9)), True); n.kugel((0, 0, -.95), .09, 7, 4, FELSD); stange(n, (0, 0, -.98), (0, 0, -1.4), .02, ROT, 4); fertig(n, "SGlocke")
n = neu(14)
for i in range(6): a = i * .3; b = a + .3; ha = .3 * (1 - i / 7); hb = .3 * (1 - (i + 1) / 7); n.viereck((a, 0, -ha), (b, 0, -hb), (b, 0, hb), (a, 0, ha), (ROT, BE)[i % 2])
fertig(n, "SFahne")

print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "berg198.glb"), list(out.values()))
if len(sys.argv) > 1:
    render_icon(os.path.join(sys.argv[1], "S0.png"), [out["SBerg"], out["SDeko"]], 900, cam_dir=(.5, 1.6, .5))
    render_icon(os.path.join(sys.argv[1], "S1.png"), [out["SBerg"], out["SDeko"]], 900, cam_dir=(-1.2, -1.0, .6))
    render_icon(os.path.join(sys.argv[1], "S2.png"), [out["SHoehle"], out["SMammut"], out["SAugenZu"]], 900, cam_dir=(.4, 1.6, .2))
    render_icon(os.path.join(sys.argv[1], "S3.png"), [out["SGestell"], out["SHase"]], 900, cam_dir=(.6, 1.6, .5))
