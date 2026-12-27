# Runde 209: der Konzertsaal im Dschungel (bandsaal.gd). Wer in der Band mitspielt, sieht statt der Stadt nur noch das hier.
# Ursprung = Mitte der Holzbühne am Boden, Band bei Godot +X. Blender: z oben, y = Godot -Z.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
from rund_kit import rohr, blatt, netz, kreis, schale
M = os.path.join(os.path.dirname(__file__), "..", "models")
pi, tau, cos, sin = math.pi, math.tau, math.cos, math.sin
random.seed(209)
H1, H2, HR = mat("WoodSaal", (0.62, 0.42, 0.26)), mat("WoodSaalZwei", (0.54, 0.35, 0.21)), mat("WoodSaalRand", (0.34, 0.2, 0.13))
GOLD = mat("GoldSaal", (0.9, 0.66, 0.24), 0.4, 0.45)
FERN = [mat("SaalFern%d" % k, c) for k, c in enumerate(((0.07, 0.17, 0.25), (0.06, 0.24, 0.24), (0.08, 0.32, 0.24)))]
STAMM = [mat("SaalStamm%d" % k, c) for k, c in enumerate(((0.09, 0.12, 0.22), (0.13, 0.13, 0.2), (0.2, 0.15, 0.17)))]
WARM = mat("GlowSaalWarm", (1.0, 0.78, 0.4), emit=(1.0, 0.62, 0.22))
BUNT = [mat("GlowSaal%d" % k, c, emit=tuple(v * 0.9 for v in c)) for k, c in enumerate(((1.0, 0.36, 0.3), (0.3, 0.85, 0.8), (1.0, 0.82, 0.3)))]
STERN, MOND = mat("GlowSaalStern", (1.0, 0.95, 0.8), emit=(1.0, 0.95, 0.8)), mat("GlowSaalMond", (1.0, 0.93, 0.72), emit=(0.95, 0.82, 0.55))
R = 10.6
out = []
def N(s, name): out.append(join(s, name))
def rund(w, r, z=0.0): return (cos(w) * r, sin(w) * r, z)

# Boden: runde Bühne aus Bohlen mit Rand und Goldleiste
s, b = [], 0.55
k = -R
while k < R:
    a, e = k + 0.015, min(k + b - 0.015, R)
    w = lambda x: math.sqrt(max(0.0, R * R - x * x))
    s.append(prism([(a, -w(a)), (e, -w(e)), (e, w(e)), (a, w(a))], 0.08, (0, 0, 0.03), random.choice((H1, H1, H2)), plane='XY'))
    k += b
s.append(cyl(R + 0.02, 0.04, (0, 0, -0.02), HR, 40))
s.append(schale([kreis(0, 0, z, r, r, 40) for r, z in ((R + 0.32, -0.6), (R + 0.32, 0.1), (R + 0.02, 0.14), (R - 0.02, 0.06))], lambda r, i: HR))
s.append(schale([kreis(0, 0, z, R + 0.35, R + 0.35, 40) for z in (-0.02, 0.05)], lambda r, i: GOLD))
s.append(cyl(30, 0.05, (0, 0, -0.62), mat("SaalGras", (0.05, 0.15, 0.15)), 32))
N(s, "Boden")

# Wald: drei Reihen, hinten dunkler, vorn grüner
s = []
for reihe, (r, n, h0, h1) in enumerate(((21.0, 26, 8.0, 11.0), (17.0, 22, 5.5, 8.5), (13.6, 24, 1.2, 2.2))):
    for i in range(n):
        w = (i + random.uniform(-0.3, 0.3)) / n * tau
        x, y, _ = rund(w, r + random.uniform(-0.7, 0.7)); h = random.uniform(h0, h1); g = FERN[reihe]
        if reihe == 2:   # Farne und große Blätter am Bühnenrand
            for q in range(7):
                v = q / 7 * tau + random.random()
                s.append(blatt((x, y, -0.6), (cos(v), sin(v), 1.1), h * 1.3, h * 0.42, g, 0.5, 3))
            continue
        kr = random.uniform(-1.0, 1.0)
        s.append(rohr([(x, y, -0.6), (x + kr * 0.4, y, h * 0.5), (x + kr, y + kr * 0.3, h)], [0.42, 0.3, 0.2], STAMM[reihe], 6))
        if i % 2:      # Palme
            for q in range(8):
                v = q / 8 * tau + kr
                s.append(blatt((x + kr, y + kr * 0.3, h), (cos(v), sin(v), 0.45), 3.4, 1.1, g, 0.55, 3))
        else:          # Laubkrone
            for q in range(3):
                s.append(ico(random.uniform(1.5, 2.2), (x + kr + (q - 1) * 1.3, y + random.uniform(-0.6, 0.6), h + 0.3 + 0.7 * (q == 1)), g, 1, (1, 1, 0.72)))
N(s, "Wald")

# Lampen: Pfosten am Rand, dazwischen bunte Lichterketten. Vorn beim Spieler (Godot -X) keine, da steht die Kamera
s, spitz = [], []
for i in range(11):
    w = -pi * 0.8 + i / 10 * pi * 1.6
    x, y, _ = rund(w, R + 0.05); hoch = 3.6
    s += [cyl(0.11, hoch, (x, y, hoch / 2), HR, 7), cyl(0.17, 0.12, (x, y, 0.12), GOLD, 8), cyl(0.2, 0.34, (x, y, hoch + 0.1), WARM, 8, r2=0.15), cyl(0.27, 0.12, (x, y, hoch + 0.33), HR, 8, r2=0.04)]
    spitz.append((x, y, hoch - 0.15))
nr = 0
for a, e in zip(spitz, spitz[1:]):
    pf = [(a[0] + (e[0] - a[0]) * t / 8, a[1] + (e[1] - a[1]) * t / 8, a[2] - 0.75 * 4 * (t / 8) * (1 - t / 8)) for t in range(9)]
    s.append(rohr(pf, 0.018, HR, 4))
    for p in pf[1:-1]:
        s.append(ico(0.085, (p[0], p[1], p[2] - 0.09), BUNT[nr % 3], 1)); nr += 1
N(s, "Lampen")

# Himmel: Sterne und ein großer Mond
s = []
for i in range(130):
    w, h = random.random() * tau, random.uniform(0.18, 1.35)
    d = 27.0
    s.append(ico(random.choice((0.05, 0.07, 0.07, 0.12)), (cos(w) * cos(h) * d, sin(w) * cos(h) * d, sin(h) * d), STERN, 1))
m = ico(1.9, (24.0, 9.0, 12.0), MOND, 3)
s.append(m)
N(s, "Sterne")
export(os.path.join(M, "konzertsaal209.glb"), out)
print({o.name: len(o.data.polygons) for o in out})
