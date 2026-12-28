# Runde 215: "Die Goldschnäbel", die eingebildete Vogelband auf ihrer Lichtung (vogelband.gd) -> models/vogelband215.glb, icons/sz_fern7.png
# Pfau Prinz Pavo (Gesang), Flamingo Flora (Bass), Specht Tok (Trommel mit dem Schnabel). Vorne = +Y (Godot -Z). Vorschau: python art/vogelband215.py Ordner
from kit183 import *

Y = Vector((0, 1, 0))
DUNKEL, WEISS, CREME, GOLD, GOLD2 = lin('1b1620'), lin('fbfbf6'), lin('fbeccb'), lin('ffc93c'), lin('d9932a')
HO, HD, HL = lin('b87a45'), lin('6f4427'), lin('dba566')
ROT, ROT2, SAMT = lin('d2453a'), lin('a92f2c'), lin('6d2a5c')
BL1, BL2, TUERK, GRUEN = lin('2456b8'), lin('1c3f8f'), lin('19a79b'), lin('4fb04a')
RO1, RO2, RO3 = lin('ff8fa8'), lin('f56a8c'), lin('ffc0cc')
SW, GRAU = lin('2b2a33'), lin('d9d4c8')

def auge(n, m, r, vorn, lid=None):
    """Halb zugeklapptes Auge: so schaut man von oben herab"""
    vorn = Vector(vorn).normalized(); m = Vector(m)
    n.kugel(m, r, 9, 6, WEISS); q = m + vorn * r * .7; n.kugel(q, r * .55, 8, 5, DUNKEL); n.kugel(q + vorn * r * .36 + Vector((0, 0, r * .2)), r * .16, 5, 3, WEISS)
    if lid: n.loft([n.ring(m + Vector((0, 0, r * h)), r * f, 9) for h, f in ((.15, 1.1), (.55, .98), (.95, .5))], lid, True, True)

def fuss(n, x, col, z=.0, w=.16):
    for a in (-38, 0, 38): p = P(a, w); n.rohr([(x, 0, z + .03), (x + p.x, p.y, z + .02)], [.028, .016], 5, col, True, True)
    n.rohr([(x, 0, z + .03), (x, -.08, z + .02)], [.025, .014], 5, col, True, True)

def fluegel(name, seed, c1, c2, c3, lang=.62):
    """Flügel-Arm, Drehpunkt an der Schulter, hängt nach unten; drei Finger-Federn"""
    n = neu(seed)
    n.kugel((0, 0, 0), .1, 9, 6, c1)
    n.loft([n.ring((0, y, z), r, 9) for z, y, r in ((.02, 0, .09), (-.2, .02, .105), (-.38, .06, .085), (-.46, .09, .05))], bunt(c1, c2), True, True)
    for i, a in enumerate((-.5, 0, .5)): n.blatt((0, .07, -.36), (a * .4, .38 + a * .35, -1), lang * .52, .1, hell((c3, c2, c3)[i], 1), .1, .25, 2)
    for i in range(4): n.blatt((.05, -.05, -.08 - .08 * i), (.35, -.5, -1), .26, .11, hell((c2, c3)[i % 2], 1), .1, .2, 1)
    fertig(n, name)

# ---------------------------------------------------------------- Pfau Prinz Pavo: runde Brust, Fliege, Krone aus Federn
n = neu(2160)
for s in (-1, 1):
    stange(n, (s * .13, 0, .03), (s * .12, -.02, .42), .032, GOLD2, 6); fuss(n, s * .13, GOLD2)
n.loft([n.ring((0, y, z), r, 14) for z, y, r in ((.36, -.04, .12), (.46, -.03, .27), (.68, 0, .36), (.92, .03, .34), (1.12, .03, .24), (1.3, .04, .145), (1.42, .05, .125))], lambda p: hell(TUERK if p.y > .16 and p.z < 1.05 else BL1, random.uniform(.9, 1.1)), True, True)
for i in range(16):                                    # Schuppen auf der Brust
    a = (i % 4 - 1.5) * 22 + (i // 4 % 2) * 11; z = .62 + .14 * (i // 4); p = P(a, .36 - .07 * max(0, z - .85) * 4, z)
    n.blatt((p.x, p.y + .015, p.z + .07), (p.x * .2, .12, -1), .15, .12, hell((GRUEN, TUERK)[i % 2], random.uniform(1, 1.2)), .1, .1, 1)
for s in (-1, 1): n.tri((0, .2, 1.24), (s * .2, .21, 1.33), (s * .2, .21, 1.14), ROT); n.tri((0, .2, 1.24), (s * .2, .19, 1.14), (s * .2, .19, 1.33), ROT2)
n.kugel((0, .21, 1.24), .045, 7, 5, GOLD)
fertig(n, "PavoLeib")
n = neu(2161)                                          # Kopf, Drehpunkt oben am Hals
n.loft([n.ring((0, y, z), r, 12) for z, y, r in ((-.06, 0, .12), (.06, .02, .175), (.2, .04, .2), (.34, .03, .165), (.42, .0, .07))], bunt(BL1, BL2), True, True)
for s in (-1, 1):
    n.kugel((s * .1, .13, .2), .1, 9, 6, WEISS); auge(n, (s * .115, .19, .23), .07, (s * .3, 1, 0), hell(BL2, 1.2))
n.loft([n.ring((0, .2, .14), .075, 8, 0, Y), n.ring((0, .32, .14), .055, 8, 0, Y), n.ring((0, .43, .11), .02, 8, 0, Y)], lambda p: hell(GOLD, random.uniform(.9, 1.1)), True, True)
for i in range(5):                                     # Krone
    w = (i - 2) * 17; p = P(w, .3); a = Vector((math.sin(math.radians(w)) * .05, -.02, .4)); b = a + Vector((math.sin(math.radians(w)) * .26, -.06, math.cos(math.radians(w)) * .24))
    n.rohr([a, b], [.012, .01], 5, BL2); n.kugel(b, .042, 7, 5, (GOLD, TUERK)[i % 2])
fertig(n, "PavoKopf")
n = neu(2162)                                          # Schnabel unten, klappt auf
n.loft([n.ring((0, 0, 0), .058, 8, 0, Y), n.ring((0, .1, .0), .042, 8, 0, Y), n.ring((0, .19, .0), .012, 8, 0, Y)], hell(GOLD2, 1), True, True)
fertig(n, "Schnabel")
n = neu(2163)                                          # Rad: 15 Federn in zwei Reihen, Drehpunkt unten am Rücken, Vorderseite +Y
for reihe, (k, lang, y, br) in enumerate(((15, 1.62, 0, .34), (11, 1.12, .035, .27))):
    for i in range(k):
        w = math.radians((i / (k - 1) - .5) * 196); d = Vector((math.sin(w), 0, math.cos(w))); q = Vector((d.z, 0, -d.x)); o = Vector((0, y + .012 * (i % 2), 0))
        kant = [(.12, .02), (.45, .055), (.72, br * .36), (.9, br * .5), (1.0, br * .3), (1.05, 0)]
        li = [o + d * lang * t - q * b for t, b in kant]; re = [o + d * lang * t + q * b for t, b in kant]
        for j in range(5):
            c = hell((GRUEN, TUERK, GRUEN, TUERK, GOLD)[j] if reihe == 0 else (TUERK, GRUEN, TUERK, GRUEN, GOLD)[j], random.uniform(.88, 1.1))
            n.viereck(li[j], re[j], re[j + 1], li[j + 1], c); n.viereck(li[j] - Y * .02, li[j + 1] - Y * .02, re[j + 1] - Y * .02, re[j] - Y * .02, hell(HD, 1.1))
        m = o + d * lang * .86
        for r, c, yy in ((br * .34, GOLD, .012), (br * .25, BL1, .02), (br * .13, DUNKEL, .028)):
            kr = [m + Y * yy + (d * math.cos(t) * 1.25 + q * math.sin(t)) * r for t in (a * TAU / 9 for a in range(9))]
            for a in range(9): n.tri(m + Y * (yy + .004), kr[a], kr[(a + 1) % 9], c); 
fertig(n, "PavoRad")
fluegel("PavoFluegel", 2164, BL1, BL2, TUERK)

# ---------------------------------------------------------------- Flamingo Flora: lange Beine, langer Hals als S, Sonnenbrille
n = neu(2165)
for s in (-1, 1):
    n.rohr([(s * .1, .02, .03), (s * .11, .05, .42), (s * .09, -.03, .84)], [.026, .034, .03], 6, RO2, True, True); n.kugel((s * .11, .05, .42), .045, 7, 5, hell(RO2, .85)); fuss(n, s * .1, RO2, 0, .17)
n.loft([n.ring((0, y, z), r, 12, 0, (0, .55, .83)) for y, z, r in ((-.34, .74, .05), (-.22, .82, .2), (-.02, .93, .275), (.14, 1.04, .22), (.22, 1.14, .11))], bunt(RO1, RO2), True, True)
for i in range(7): n.blatt((-.12 + .04 * i, -.24, .84 - .01 * (i % 2)), ((i - 3) * .12, -1, -.15 + .3 * (i % 2)), .32, .13, hell((RO3, RO1, RO2)[i % 3], 1), .1, .3, 2)
n.rohr([(0, .16, 1.08), (0, .3, 1.24), (0, .3, 1.42), (0, .17, 1.55), (0, .12, 1.7)], [.1, .085, .075, .07, .065], 10, bunt(RO1, RO3))
n.rohr([(0, .1, 1.66), (0, .1, 1.71)], [.095, .09], 10, GOLD, True, True)
fertig(n, "FloraLeib")
n = neu(2166)
n.loft([n.ring((0, y, z), r, 11) for z, y, r in ((-.04, 0, .07), (.06, .02, .14), (.18, .03, .155), (.29, .01, .09))], bunt(RO1, RO3), True, True)
n.rohr([(0, .14, .13), (0, .27, .13), (0, .37, .06), (0, .38, -.05)], [.075, .066, .05, .012], 9, lambda p: DUNKEL if p.z < .055 else CREME)
for s in (-1, 1):                                      # große Sonnenbrille
    m = Vector((s * .085, .165, .19)); kr = [m + Vector((math.cos(a) * .088, -abs(math.cos(a)) * 0, math.sin(a) * .07)) for a in (i * TAU / 10 for i in range(10))]
    n.loft([[p - Y * .02 for p in kr], [p + Y * .02 for p in kr]], lambda p: SAMT, True, True)
    kr2 = [m + Y * .024 + (p - m) * .74 for p in kr]
    for i in range(10): n.tri(m + Y * .028, kr2[(i + 1) % 10], kr2[i], hell(SW, 1.3))
    n.tri(m + Vector((-.03, .032, .035)), m + Vector((-.005, .032, .035)), m + Vector((-.045, .032, -.0)), WEISS)
    n.rohr([m + Vector((s * .08, 0, .02)), (s * .15, -.02, .2)], [.012, .01], 4, SAMT)
for i in range(3): n.blatt((0, -.03 - .04 * i, .27), ((i - 1) * .25, -.6, 1), .24, .08, hell(RO2, 1.05), .1, .5, 2)
fertig(n, "FloraKopf")
fluegel("FloraFluegel", 2167, RO1, RO2, RO3, .7)
n = neu(2168)                                          # ihr Bass: Körper wie ein großes Herz, Wirbel als Schnecke; Ursprung am Stachel unten
def herz(f, y): return [Vector((.36 * f * math.sin(t) ** 3, y, .52 + .023 * f * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)))) for t in (i * TAU / 20 for i in range(20))]
n.loft([herz(.92, -.1), herz(1.04, -.07), herz(1.04, .06), herz(.92, .09)], lambda p: hell(CREME if abs(p.y) > .064 else ROT, random.uniform(.93, 1.06)) if p.y < 0 else hell(ROT if p.y > .064 else GOLD, random.uniform(.93, 1.06)), True, True)
stange(n, (0, 0, 0), (0, 0, .14), .018, GRAU, 6)
brett(n, (0, .1, 1.12), (1, 0, 0), (0, 1, 0), (.09, .06, 1.0), HD, .8)
brett(n, (0, .12, .42), (1, 0, 0), (0, 0, 1), (.2, .05, .05), HL)
for i in range(4):
    x = (i - 1.5) * .022; n.rohr([(x, .15, .43), (x * .8, .14, 1.6)], [.005, .005], 3, GRAU)
    n.kugel(((-1) ** i * .08, .1, 1.5 + .05 * i), .028, 6, 4, GOLD)
n.rohr([(0, .1, 1.6), (0, .12, 1.74), (0, .03, 1.8), (0, -.02, 1.72)], [.04, .045, .04, .025], 7, GOLD, True, True)
fertig(n, "FloraBass")

# ---------------------------------------------------------------- Specht Tok: klein, rund, Weste, langer Schnabel
n = neu(2170)
for s in (-1, 1): stange(n, (s * .1, 0, .03), (s * .1, -.01, .24), .032, GOLD2, 6); fuss(n, s * .1, GOLD2, 0, .13)
n.loft([n.ring((0, y, z), r, 13) for z, y, r in ((.18, -.03, .1), (.26, -.01, .24), (.46, .02, .3), (.68, .02, .26), (.86, .02, .16), (.92, .02, .12))], lambda p: hell(CREME if p.y > .14 else SW, random.uniform(.92, 1.08)), True, True)
for s in (-1, 1):                                      # goldene Weste, offen
    for z in (.4, .55, .7): n.blatt((s * .15, .235 - .06 * (z > .6), z + .09), (s * .06, .02, -1), .17, .15, hell(GOLD, random.uniform(.9, 1.1)), .05, .1, 1)
for i in range(5): n.blatt((0, -.2, .3), ((i - 2) * .2, -.8, -.45), .34, .1, hell((SW, WEISS)[i % 2], 1), .05, .1, 1)
fertig(n, "TokLeib")
n = neu(2171)
n.loft([n.ring((0, y, z), r, 12) for z, y, r in ((-.05, 0, .12), (.06, .02, .2), (.2, .03, .215), (.34, .0, .14), (.4, -.02, .05))], lambda p: hell(WEISS if p.y > .1 and p.z < .2 else SW, random.uniform(.95, 1.1)), True, True)
for i in range(6): n.blatt((0, .1 - .055 * i, .36 - .012 * i * i), (0, -.45 - .12 * i, 1), .27 - .015 * i, .12, hell((ROT, ROT2)[i % 2], 1.1), .1, .3, 2)
n.rohr([(0, .2, .14), (0, .4, .135), (0, .62, .12)], [.07, .045, .014], 8, lambda p: hell(GRAU, .9 if p.z < .13 else 1.05), True, True)
for s in (-1, 1): auge(n, (s * .12, .17, .23), .066, (s * .35, 1, 0), hell(SW, 1.4))
fertig(n, "TokKopf")
fluegel("TokFluegel", 2172, SW, WEISS, SW, .5)
n = neu(2173)                                          # Trommel: ausgehöhlter Stamm mit Goldrand auf Beinen, Oberkante .66
for i in range(3): p = P(i * 120, .3); stange(n, (p.x * 1.25, p.y * 1.25, 0), (p.x * .8, p.y * .8, .3), .04, HD, 6)
n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .03 * (i % 2)), 14) for z, r in ((.24, .3), (.3, .34), (.6, .34), (.63, .33))], lambda p: hell(HO, random.uniform(.85, 1.1)), True, False)
n.rohr([(0, 0, .57), (0, 0, .64)], [.365, .365], 14, GOLD, True, False); scheibe(n, .645, .33, 14, CREME)
for i in range(7): p = P(i * 360 / 7, .35, .44); n.kugel(p, .045, 6, 4, (ROT, GOLD)[i % 2])
fertig(n, "TokTrommel")

# ---------------------------------------------------------------- Bühne: runder Boden .4 hoch, Rückwand als Muschel aus Samt, goldene Kante. Dach frei
n = neu(2180)
n.loft([n.ring((0, 0, z), lambda i, r=r: r * (1 + .012 * (i % 2)), 26) for z, r in ((0, 2.75), (.3, 2.72), (.34, 2.82), (.42, 2.82))], lambda p: hell(GOLD if p.z > .3 else HO, random.uniform(.86, 1.08)), False)
scheibe(n, .415, 2.8, 26, HD)
for s in (-1, 1): n.rohr([(s * 1.15, -2.72, 0), (s * 1.15, -2.68, 3.3), (s * 1.15, -2.02, 3.6), (s * 1.15, -2.0, 3.95)], [.07] * 4, 6, HD)
for i in range(13):                                    # Dielen
    x0 = -2.76 + i * .4246; x1 = x0 + .41; l0 = lambda x: math.sqrt(max(0, 2.78 ** 2 - x * x)); c = hell((HL, HO, HL)[i % 3], random.uniform(.92, 1.08))
    n.viereck(Vector((x0, -l0(x0), .425)), Vector((x1, -l0(x1), .425)), Vector((x1, l0(x1), .425)), Vector((x0, l0(x0), .425)), c)
brett(n, (0, 2.98, .11), (1, 0, 0), (0, 1, 0), (1.5, .5, .22), HL)
K = 15                                                 # Muschel: Rippen im Fächer hinter der Band
for i in range(K):
    a0, a1 = [math.radians((j / K - .5) * 190) for j in (i, i + 1)]; am = (a0 + a1) / 2
    def q(a, r, y): return Vector((math.sin(a) * r, y, .42 + max(0, math.cos(a)) * r * 1.12))
    c = hell((CREME, GOLD)[i % 2], random.uniform(.95, 1.08))
    for (r0, y0), (r1, y1) in (((.05, -2.35), (1.2, -2.42)), ((1.2, -2.42), (2.1, -2.3)), ((2.1, -2.3), (2.62, -2.05))):
        m0, m1 = q(am, r0 * 1.0, y0 + .12), q(am, r1 * 1.03, y1 + .14)
        n.viereck(q(a0, r0, y0), q(a0, r1, y1), m1, m0, hell(c, .92)); n.viereck(m0, m1, q(a1, r1, y1), q(a1, r0, y0), c)
        n.viereck(q(a1, r0, y0 - .1), q(a1, r1, y1 - .1), q(a0, r1, y1 - .1), q(a0, r0, y0 - .1), hell(HD, .95))
    n.kugel(q(am, 2.72, -1.98), .13, 8, 6, hell(GOLD, random.uniform(.95, 1.08)))
fertig(n, "Buehne")
n = neu(2181)                                          # Schildbrett (Ursprung Mitte), Notenschlüssel links und rechts
brett(n, (0, 0, 0), (1, 0, 0), (0, 0, 1), (3.0, .56, .08), HD); brett(n, (0, .035, 0), (1, 0, 0), (0, 0, 1), (2.84, .42, .05), CREME)
for s in (-1, 1): n.kugel((s * 1.5, .03, 0), .16, 9, 6, GOLD); n.rohr([(s * 1.5, .05, -.1), (s * 1.5, .05, .34)], [.025, .02], 5, GOLD)
fertig(n, "Schild")
n = neu(2182)                                          # zweites Brett: hängt an zwei Seilen unter dem ersten, wenn alle Freunde sind
for s in (-1, 1): stange(n, (s * .7, 0, .22), (s * .7, 0, .5), .02, lin('d9bf86'), 5)
brett(n, (0, 0, 0), (1, 0, 0), (0, 0, 1), (2.0, .42, .07), HO); brett(n, (0, .03, 0), (1, 0, 0), (0, 0, 1), (1.86, .3, .05), GOLD)
fertig(n, "SchildFreunde")
n = neu(2183)                                          # Farblampe vorne am Rand: Fuß und Glocke; das Glas ist ein eigenes Stück, weiß zum Einfärben
n.rohr([(0, 0, 0), (0, 0, .05), (0, 0, .07), (0, 0, .24)], [.15, .14, .05, .045], 10, GOLD2, True, True); n.rohr([(0, 0, .22), (0, 0, .28)], [.1, .19], 10, HD, True, True)
fertig(n, "LampeFuss")
n = neu(2184); n.kugel((0, 0, .42), .19, 12, 8, (1, 1, 1)); fertig(n, "LampeGlas")
n = neu(2185)                                          # Standspiegel: daneben übt man das Gucken
for s in (-1, 1): stange(n, (s * .42, 0, 0), (s * .42, 0, 1.75), .05, GOLD2, 7); n.kugel((s * .42, 0, 1.8), .08, 8, 6, GOLD); stange(n, (s * .42, -.3, .03), (s * .42, .3, .03), .045, HD, 6)
kr = lambda f, y: [Vector((math.cos(a) * .38 * f, y, 1.0 + math.sin(a) * .72 * f)) for a in (i * TAU / 18 for i in range(18))]
n.loft([kr(1.0, -.04), kr(1.08, 0), kr(1.0, .04), kr(.86, .03)], lambda p: hell(GOLD, random.uniform(.9, 1.1)), True, False); n.loft([kr(.9, .045)[::-1]], lambda p: hell(lin('bfe6f2'), 1), True, False)
for d in (-.16, .02): n.viereck(Vector((-.2 + d, .055, .8)), Vector((-.13 + d, .055, .8)), Vector((.12 + d, .055, 1.35)), Vector((.05 + d, .055, 1.35)), WEISS)
fertig(n, "Spiegel")
n = neu(2186)                                          # Fanpost-Kiste: nur Briefe an sich selbst
brett(n, (0, 0, .2), (1, 0, 0), (0, 1, 0), (.7, .46, .4), HO); brett(n, (0, 0, .4), (1, 0, 0), (0, 1, 0), (.62, .38, .02), HD)
for i in range(9): brett(n, (random.uniform(-.22, .22), random.uniform(-.1, .1), .44 + .012 * i), (random.uniform(-1, 1), 1, random.uniform(-.2, .2)), (1, random.uniform(-.2, .2), .3), (.24, .16, .015), (CREME, RO3, WEISS)[i % 3])
fertig(n, "Fanpost")

print("Dreiecke", {k: len(o.data.polygons) for k, o in out.items()}); print("Dreiecke gesamt", sum(len(o.data.polygons) for o in out.values()))
raus(os.path.join(D, "..", "models", "vogelband215.glb"), list(out.values()))
def band(x, y=0.0, z=0.0, auf=1.0):
    S = lambda a, b, c: Matrix.Diagonal((a, b, c, 1))
    B = T((x, y, z)); r = [("PavoLeib", B), ("PavoKopf", B @ T((0, .05, 1.42))), ("Schnabel", B @ T((0, .25, 1.51)) @ R(-.25, 4, 'X')), ("PavoRad", B @ T((0, -.28, .62)) @ S(auf, 1, 1)), ("PavoFluegel", B @ T((.33, .02, 1.1)) @ R(-.6, 4, 'Y')), ("PavoFluegel", B @ T((-.33, .02, 1.1)) @ S(-1, 1, 1) @ R(-.6, 4, 'Y'))]
    F = T((x - 1.55, y + .3, z)); r += [("FloraLeib", F), ("FloraKopf", F @ T((0, .12, 1.7))), ("FloraFluegel", F @ T((.24, .02, 1.05)) @ R(.9, 4, 'X')), ("FloraFluegel", F @ T((-.24, .02, 1.05)) @ S(-1, 1, 1) @ R(1.5, 4, 'X')), ("FloraBass", F @ T((.12, .45, 0)))]
    K_ = T((x + 1.5, y + .25, z)); r += [("TokLeib", K_), ("TokKopf", K_ @ T((0, .02, .92)) @ R(-.2, 4, 'X')), ("TokFluegel", K_ @ T((.26, .02, .74)) @ R(.7, 4, 'X')), ("TokFluegel", K_ @ T((-.26, .02, .74)) @ S(-1, 1, 1) @ R(.7, 4, 'X')), ("TokTrommel", K_ @ T((0, .6, 0)))]
    return r
ALLES = [("Buehne", EINS), ("Schild", T((0, -1.95, 3.75))), ("SchildFreunde", T((0, -1.95, 3.1))), ("Spiegel", T((3.4, .6, 0))), ("Fanpost", T((-3.3, .8, 0)))] + band(0, -.4, .42) + [(m, T((-1.35 + .9 * i, 2.35, .42))) for i in range(4) for m in ("LampeFuss", "LampeGlas")]
def zeigen(teile):
    objs = []
    for name, xf in teile: k = out[name].copy(); bpy.context.scene.collection.objects.link(k); k.matrix_world = xf; objs.append(k)
    return objs
if len(sys.argv) > 1:
    a = zeigen(ALLES); render_icon(os.path.join(sys.argv[1], "vb0.png"), a, 900, cam_dir=(.35, 1.7, .4))
    for o in a: bpy.data.objects.remove(o)
    a = zeigen(band(0, 0, 0)); render_icon(os.path.join(sys.argv[1], "vb1.png"), a, 900, cam_dir=(-.5, 1.6, .25))
else:
    for name, k, cam, xs in (("vogel_pavo", 6, (.25, 1.7, .2), 0), ("vogel_flora", 11, (-.35, 1.7, .2), 6), ("vogel_tok", 16, (.4, 1.7, .4), 11)):
        a = zeigen(band(0, 0, 0)[xs:k]); q = os.path.join(D, "..", "icons", name + ".png"); render_icon(q, a, 400, cam_dir=cam)
        for o in a: bpy.data.objects.remove(o)
        subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", q])
    p = os.path.join(D, "..", "icons", "sz_fern7.png"); render_icon(p, zeigen(band(0, 0, 0)), 480, cam_dir=(.2, 1.7, .3))
    subprocess.run(["python3", "-c", "import sys; from PIL import Image; a = Image.open(sys.argv[1]); b = a.crop(a.getbbox()); g = max(b.size) + 8; c = Image.new('RGBA', (g, g)); c.paste(b, ((g - b.width) // 2, (g - b.height) // 2)); c.resize((128, 128), Image.LANCZOS).save(sys.argv[1])", p])
