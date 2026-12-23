# Update 163: Opas Axt, Stufe 2 bis 5 (Stufe 1 steht in art/anfang.py), dazu der Übungsstamm an der Schmiede. -> models/opasaxt.glb, icons/sa_21..24.png
# Griffpunkt = Ursprung, Stiel entlang +Z, Schneide nach +Y (wie art/aexte.py). Jede Stufe hat eine ganz andere Silhouette.
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
D = os.path.dirname(__file__)
M = os.path.join(D, "..", "models"); I = os.path.join(D, "..", "icons")
STAHL = mat("MStahl", (0.62, 0.65, 0.7), 0.9, 0.35); BLANK = mat("Schneide", (0.88, 0.9, 0.94), 1.0, 0.2); DUNKEL = mat("MDunkel", (0.2, 0.21, 0.25), 0.8, 0.45)
RINDE = mat("Rinde", (0.42, 0.28, 0.17)); KERN = mat("Stiel", (0.68, 0.48, 0.28)); KERBE = mat("HDunkel", (0.24, 0.15, 0.09)); LEDER = mat("Leder", (0.38, 0.2, 0.08))
TUCH = mat("TuchRot", (0.75, 0.16, 0.12)); BLATT = mat("Blatt", (0.36, 0.66, 0.22)); BLATTH = mat("BlattHell", (0.6, 0.82, 0.3)); BLUETE = mat("Teig", (0.98, 0.93, 0.8))
GOLD = mat("Gold", (0.95, 0.72, 0.22), 0.85, 0.35); STEIN = mat("Fels", (0.4, 0.4, 0.44)); STEINH = mat("FelsHell", (0.56, 0.56, 0.6))
def leucht(n, rgb, e, k):
    m = mat(n, rgb, 0.0, 0.3, emit=e); m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = k; return m
RUNE = leucht("Rune", (0.15, 0.8, 0.95), (0.1, 0.7, 1.0), 0.6); BLITZ = leucht("RuneBlitz", (1.0, 0.92, 0.45), (1.0, 0.8, 0.2), 0.7)
HERZ = leucht("GlutHerz", (1.0, 0.42, 0.12), (1.0, 0.3, 0.05), 0.8); AST = mat("RindeAlt", (0.3, 0.2, 0.13))

def lappen(z):  # der rote Lappen von Stufe 1 bleibt immer dran: es ist dieselbe Axt
    return [cyl(0.056, 0.075, (0, 0, z), TUCH, 7), box((0.02, 0.05, 0.13), (0.05, -0.035, z - 0.07), TUCH, 0.004, rot=(0.25, 0, 0.3)), box((0.02, 0.045, 0.1), (0.05, 0.03, z - 0.07), TUCH, 0.004, rot=(-0.3, 0, -0.2))]
def kerben(z0, d=0.066):
    return [box((d, 0.02, 0.011), (0, 0.035, z0 + k * 0.032), KERBE) for k in range(7)]
def _blatt(p, r, m, s):
    o = ico(0.1 * s, (0, 0, 0), m, 1, (0.16, 0.55, 1.0)); o.rotation_euler = r; o.location = p; return o

# Stufe 2 "Die Lebendige": der Stiel hat ausgeschlagen, Äste umarmen den Kopf, Blätter und eine Blüte
z = 0.78
a = [cyl(0.036, 0.36, (0, 0.012, 0.06), KERN, 7, rot=(-0.07, 0, 0)), cyl(0.037, 0.36, (0, 0.016, 0.4), RINDE, 7, rot=(0.05, 0, 0)), cyl(0.045, 0.42, (0, 0, 0.74), RINDE, 7, rot=(-0.03, 0, 0), r2=0.032),
     prism([(-0.02, z + 0.1), (0.12, z + 0.09), (0.26, z + 0.24), (0.36, z + 0.25), (0.4, z), (0.33, z - 0.27), (0.22, z - 0.25), (0.12, z - 0.1), (-0.02, z - 0.1)], 0.075, m=STAHL),
     prism([(0.36, z + 0.25), (0.41, z), (0.33, z - 0.27), (0.37, z - 0.24), (0.445, z), (0.4, z + 0.23)], 0.03, m=BLANK)]
for s in (-1, 1):  # Äste um den Kopf
    a += [cyl(0.018, 0.3, (s * 0.055, 0.09, z + 0.02), RINDE, 5, rot=(1.15, 0, 0)), cyl(0.016, 0.26, (s * 0.055, 0.1, z - 0.02), RINDE, 5, rot=(-1.1, 0, 0))]
a += [cyl(0.026, 0.24, (0, -0.1, z + 0.12), RINDE, 5, rot=(0.9, 0, 0), r2=0.012), cyl(0.02, 0.2, (0, -0.06, z + 0.24), RINDE, 5, rot=(0.3, 0, 0), r2=0.01)]
for p, r, m, s in (((0, -0.2, z + 0.22), (0.9, 0, 0), BLATT, 1.3), ((0.05, -0.13, z + 0.3), (0.3, 0.5, 0), BLATTH, 1.1), ((-0.05, -0.1, z + 0.34), (0.2, -0.5, 0), BLATT, 1.2), ((0.02, -0.22, z + 0.1), (1.6, 0.3, 0), BLATTH, 1.0),
                   ((0.06, 0.02, 0.3), (0.3, 1.0, 0), BLATT, 0.9), ((-0.06, 0.02, 0.52), (0.2, -1.0, 0), BLATTH, 0.9)):
    a.append(_blatt(p, r, m, s))
a += [ico(0.035, (0, -0.07, z + 0.37), BLUETE, 1), ico(0.02, (0, -0.07, z + 0.405), GOLD, 1)] + lappen(0.6) + kerben(0.1, 0.075) + [cyl(0.044, 0.16, (0, 0.012, -0.05), LEDER, 7)]
ax2 = join(a, "OpasAxt2")

# Stufe 3 "Zwergenstahl": schwerer eckiger Doppelkopf aus Fels und Stahl, Runen, dicke Goldringe
z = 0.8
a = [box((0.066, 0.07, 1.02), (0, 0, 0.36), DUNKEL, 0.016), box((0.16, 0.2, 0.3), (0, 0.0, z), DUNKEL, 0.03),
     prism([(0.1, z + 0.12), (0.22, z + 0.3), (0.4, z + 0.3), (0.4, z - 0.3), (0.22, z - 0.3), (0.1, z - 0.12)], 0.12, m=STAHL),
     prism([(0.4, z + 0.3), (0.47, z + 0.2), (0.47, z - 0.2), (0.4, z - 0.3)], 0.045, m=BLANK),
     box((0.26, 0.2, 0.3), (0, -0.21, z), STEIN, 0.03), box((0.29, 0.07, 0.34), (0, -0.31, z), STEINH, 0.02), box((0.18, 0.12, 0.05), (0, 0, z + 0.17), GOLD, 0.012)]
for s in (-1, 1):  # Rune auf jeder Seite
    a += [box((0.012, 0.03, 0.26), (s * 0.063, 0.28, z), RUNE), box((0.012, 0.03, 0.14), (s * 0.063, 0.32, z + 0.06), RUNE, rot=(0.8, 0, 0)), box((0.012, 0.03, 0.14), (s * 0.063, 0.32, z - 0.03), RUNE, rot=(0.8, 0, 0))]
a += [box((0.09, 0.095, 0.04), (0, 0, q), GOLD, 0.01) for q in (-0.13, 0.16, 0.6)] + [box((0.08, 0.085, 0.24), (0, 0, 0.015), LEDER, 0.012), box((0.1, 0.1, 0.07), (0, 0, -0.18), GOLD, 0.02)]
a += lappen(0.5) + kerben(0.21, 0.074)
ax3 = join(a, "OpasAxt3")

# Stufe 4 "Donner": gezackte Blitz-Schneide, offener Kopf, Kupferspulen
z = 0.82
KUPFER = mat("Kupfer", (0.88, 0.5, 0.26), 0.8, 0.35)
a = [cyl(0.034, 1.1, (0, 0, 0.4), DUNKEL, 8), box((0.1, 0.14, 0.2), (0, 0.0, z), DUNKEL, 0.02),
     prism([(0.05, z + 0.06), (0.2, z + 0.16), (0.16, z + 0.24), (0.36, z + 0.42), (0.5, z + 0.34), (0.38, z + 0.2), (0.47, z + 0.14), (0.4, z + 0.02), (0.46, z - 0.06), (0.26, z - 0.34), (0.3, z - 0.18), (0.18, z - 0.2), (0.2, z - 0.08), (0.05, z - 0.06)], 0.05, m=STAHL),
     prism([(0.1, z + 0.02), (0.26, z + 0.12), (0.23, z + 0.17), (0.4, z + 0.32), (0.3, z + 0.16), (0.34, z + 0.1), (0.22, z)], 0.07, m=BLITZ),
     prism([(-0.05, z + 0.05), (-0.16, z + 0.06), (-0.15, z + 0.12), (-0.36, z + 0.02), (-0.18, z - 0.02), (-0.19, z - 0.06), (-0.05, z - 0.05)], 0.045, m=BLANK),
     cyl(0.03, 0.2, (0, 0, z + 0.2), KUPFER, 6, r2=0.006), ico(0.045, (0, 0, z + 0.32), BLITZ, 1)]
a += [cyl(0.052, 0.022, (0, 0, 0.56 + k * 0.034), KUPFER, 8) for k in range(4)] + [cyl(0.045, 0.24, (0, 0, 0), LEDER, 8), cyl(0.05, 0.05, (0, 0, -0.15), KUPFER, 8)] + lappen(0.46) + kerben(0.18, 0.07)
ax4 = join(a, "OpasAxt4")

# Stufe 5 "Herz vom Mega-Baum": ein Stück alter Riese, Mond-Schneide um ein glühendes Herz, goldene Wurzeln
z = 0.86
def bogen(r0, r1, w0, w1, n=9, cy=0.12):
    p = [(cy + math.cos(w0 + (w1 - w0) * i / n) * r1, z + math.sin(w0 + (w1 - w0) * i / n) * r1) for i in range(n + 1)]
    return p + [(cy + 0.05 + math.cos(w0 + (w1 - w0) * i / n) * r0, z + math.sin(w0 + (w1 - w0) * i / n) * r0) for i in range(n, -1, -1)]
a = [cyl(0.05, 0.62, (0, 0.015, 0.06), AST, 7, rot=(-0.05, 0, 0), r2=0.038), cyl(0.04, 0.5, (0, 0.0, 0.56), AST, 7, rot=(0.05, 0, 0), r2=0.055),
     prism(bogen(0.2, 0.36, -1.9, 1.9), 0.06, m=GOLD), prism(bogen(0.35, 0.41, -1.7, 1.7), 0.03, m=BLANK, ),
     ico(0.115, (0, 0.13, z), HERZ, 1, (0.8, 1, 1.15))]
for w in range(6):  # Wurzeln halten das Herz
    q = math.tau * w / 6 + 0.3
    a.append(cyl(0.02, 0.26, (0, 0.13 + math.cos(q) * 0.17, z + math.sin(q) * 0.17), AST, 5, rot=(math.pi / 2 - q, 0, 0), r2=0.012))
for y, q, w, l in ((-0.1, z + 0.14, 0.8, 0.34), (-0.12, z + 0.0, 1.3, 0.3), (-0.08, z + 0.26, 0.35, 0.3)):  # Krone aus Ästen hinten
    a.append(cyl(0.026, l, (0, y, q), AST, 5, rot=(w, 0, 0), r2=0.008))
for p, r, m in (((0, -0.24, z + 0.24), (0.8, 0, 0), BLATT), ((0, -0.27, z + 0.06), (1.4, 0, 0), BLATTH), ((0, -0.15, z + 0.4), (0.3, 0, 0), BLATT), ((0.04, -0.17, z + 0.3), (0.6, 0.6, 0), GOLD), ((-0.04, -0.2, z + 0.14), (1.0, -0.5, 0), GOLD)):
    a.append(_blatt(p, r, m, 1.1))
a += [box((0.012, 0.014, 0.4), (s * 0.043, 0.0, 0.5), HERZ, rot=(0.05, 0, 0)) for s in (-1, 1)]
a += [cyl(0.058, 0.03, (0, 0.01, q), GOLD, 8) for q in (0.2, -0.16)] + [cyl(0.056, 0.2, (0, 0.02, 0.0), LEDER, 8)] + lappen(0.4) + kerben(0.24, 0.09)
ax5 = join(a, "OpasAxt5")

# Übungsstamm: Bohlen-Bock mit zwei Pfosten, je zehn Holzscheiben liegen im Spiel darauf
HOLZ = mat("Wood", (0.55, 0.37, 0.2)); HOLZD = mat("WoodDark", (0.33, 0.21, 0.11)); STIRN = mat("Stirnholz", (0.85, 0.66, 0.42)); EISEN = mat("Metal", (0.42, 0.42, 0.46), 0.8, 0.45)
b = [box((3.4, 0.36, 0.2), (0, y, 0.1), HOLZD, 0.03) for y in (-0.4, 0.4)] + [box((0.62, 1.3, 0.12), (-1.36 + 0.68 * k, 0, 0.26), HOLZ, 0.025) for k in range(5)]
b += [cyl(0.05, 2.0, (x, 0, 1.3), EISEN, 8) for x in (-1.55, 1.55)] + [cyl(0.11, 0.08, (x, 0, 2.3), HOLZD, 8) for x in (-1.55, 1.55)]
b += [box((0.14, 0.14, 1.5), (0, 0.45, 1.0), HOLZD, 0.02), box((0.9, 0.1, 0.5), (0, 0.5, 1.75), HOLZ, 0.03), prism([(0.3, 1.6), (-0.02, 1.6), (-0.02, 1.52), (-0.3, 1.72), (-0.02, 1.93), (-0.02, 1.84), (0.3, 1.84)], 0.06, (0, 0.57, 0), STIRN, 0, 'XZ')]
b += [cyl(0.44, 0.1, (x, 0, 0.36), EISEN, 10) for x in (-0.75, 0.75)]
bock = join(b, "UebungsBock")
sch = join([cyl(0.36, 0.13, (0, 0, 0), RINDE, 9), cyl(0.32, 0.136, (0, 0, 0), STIRN, 9)], "UebungsScheibe")
export(os.path.join(M, "opasaxt.glb"), [ax2, ax3, ax4, ax5, bock, sch])
for i, o in enumerate((ax2, ax3, ax4, ax5)):
    render_icon(os.path.join(I, "sa_%d.png" % (21 + i)), [o], 128, cam_dir=(1.6, 0.2, 0.15))
print("ok opasaxt")
