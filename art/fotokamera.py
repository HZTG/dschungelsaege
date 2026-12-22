# Alte Kamera zum Fotografieren (haende.gd in Ich-Sicht, fotos.gd in der Hand der Figur): Holzkasten mit Leder und Messing,
# Balgen, großes Objektiv, Blitz-Schale mit Birne, Aufzieh-Kurbel. Objektiv = Blender +Y (Godot -Z). Echte Größe, Mitte = Kasten.
# Teile: FotoKamera, FotoAusloeser (roter Knopf, drückt sich), FotoKurbel (dreht nach dem Bild), FotoBirne (blitzt).
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
P = math.pi
WD = mat("WoodDark", (0.42, 0.24, 0.13)); WL = mat("Wood", (0.6, 0.38, 0.2)); LE = mat("LederDunkel", (0.2, 0.13, 0.11))
MS = mat("Messing", (0.88, 0.66, 0.26), 0.7, 0.35); BA = mat("LederRot", (0.5, 0.14, 0.13)); BK = mat("IronDark", (0.13, 0.13, 0.15), 0.4, 0.5)
GL = mat("GlasLinse", (0.35, 0.62, 0.78), 0.2, 0.1); SI = mat("Silber", (0.82, 0.84, 0.86), 0.8, 0.25); MA = mat("GlasMatt", (0.72, 0.86, 0.84))
BU = mat("GlasBirne", (1.0, 0.95, 0.78), emit=(1.0, 0.88, 0.55)); RO = mat("LampRed", (0.9, 0.16, 0.12)); PA = mat("Papier", (0.95, 0.9, 0.78))
Y = (P / 2, 0, 0)
o = [box((0.27, 0.1, 0.185), (0, 0, 0), WD, 0.012), box((0.25, 0.104, 0.105), (0, 0, -0.012), LE, 0.006),
     box((0.274, 0.106, 0.012), (0, 0, 0.052), MS, 0.003), box((0.274, 0.106, 0.012), (0, 0, -0.076), MS, 0.003)]
for x in (-0.128, 0.128):  # Messing-Ecken
    for z in (-0.084, 0.084):
        o.append(box((0.026, 0.11, 0.026), (x, 0, z), MS, 0.004))
# Rückseite: Mattscheibe im Messing-Rahmen, Zählwerk, Schrauben
o += [box((0.13, 0.01, 0.092), (-0.03, -0.054, -0.012), MS, 0.004), box((0.108, 0.006, 0.07), (-0.03, -0.059, -0.012), MA),
      box((0.003, 0.003, 0.07), (-0.03, -0.063, -0.012), BK), box((0.108, 0.003, 0.003), (-0.03, -0.063, -0.012), BK),
      cyl(0.024, 0.01, (0.078, -0.055, 0.008), MS, 12, Y), cyl(0.019, 0.004, (0.078, -0.061, 0.008), PA, 12, Y),
      box((0.004, 0.003, 0.017), (0.081, -0.064, 0.014), RO, rot=(0, 0.5, 0)), box((0.036, 0.008, 0.012), (0.078, -0.054, -0.044), MS, 0.003)]
for x in (-0.088, 0.028):
    for z in (-0.05, 0.026):
        o.append(cyl(0.004, 0.006, (x, -0.06, z), BK, 6, Y))
# Laufbrett, Balgen (Falten), Objektiv
o += [box((0.12, 0.17, 0.012), (0, 0.12, -0.078), WL, 0.003), box((0.008, 0.17, 0.01), (-0.045, 0.12, -0.068), MS), box((0.008, 0.17, 0.01), (0.045, 0.12, -0.068), MS)]
for i in range(6):
    k = 1.0 - i * 0.07
    o.append(box((0.145 * k, 0.017, 0.125 * k), (0, 0.058 + i * 0.019, 0), BA if i % 2 == 0 else LE, 0.004))
o += [box((0.12, 0.018, 0.13), (0, 0.176, -0.008), WL, 0.005), cyl(0.05, 0.014, (0, 0.19, 0), MS, 14, Y), cyl(0.04, 0.05, (0, 0.215, 0), BK, 14, Y),
      cyl(0.046, 0.014, (0, 0.243, 0), MS, 14, Y), cyl(0.034, 0.004, (0, 0.251, 0), GL, 14, Y), box((0.012, 0.012, 0.03), (0.048, 0.2, 0.03), MS, 0.003, rot=(0, 0.6, 0))]
# Oben: Sucher-Kästchen, Leder-Griff, Blitz-Schale links
o += [box((0.062, 0.08, 0.044), (0.022, 0.0, 0.114), WL, 0.005), box((0.068, 0.01, 0.05), (0.022, -0.042, 0.114), MS, 0.003), box((0.042, 0.004, 0.026), (0.022, -0.049, 0.114), MA),
      box((0.05, 0.008, 0.034), (0.022, 0.042, 0.114), GL), cyl(0.026, 0.012, (0.092, 0, 0.098), MS, 10),
      cyl(0.011, 0.15, (-0.105, 0.012, 0.16), MS, 8), box((0.034, 0.034, 0.02), (-0.105, 0.012, 0.1), BK, 0.004),
      cyl(0.03, 0.045, (-0.105, 0.016, 0.235), BK, 10, Y),
      cyl(0.03, 0.05, (-0.105, 0.05, 0.235), SI, 12, (-P / 2, 0, 0), r2=0.082), cyl(0.087, 0.008, (-0.105, 0.074, 0.235), MS, 12, Y), cyl(0.077, 0.004, (-0.105, 0.079, 0.235), SI, 12, Y)]
kam = join(o, "FotoKamera")
aus = join([cyl(0.014, 0.018, (0, 0, 0), RO, 10, bevel=0.003)], "FotoAusloeser"); aus.location = (0.092, 0, 0.111)
kur = join([cyl(0.017, 0.016, (0.008, 0, 0), MS, 10, (0, P / 2, 0)), box((0.008, 0.012, 0.055), (0.018, 0, 0.024), MS, 0.002),
            cyl(0.008, 0.03, (0.034, 0, 0.048), WL, 8, (0, P / 2, 0))], "FotoKurbel"); kur.location = (0.135, 0.01, 0.005)
bir = join([ico(0.03, (0, 0, 0), BU, 1, (1, 1.15, 1))], "FotoBirne"); bir.location = (-0.105, 0.075, 0.235)
teile = [kam, aus, kur, bir]
export(os.path.join(os.path.dirname(__file__), "..", "models", "fotokamera.glb"), teile)
if len(sys.argv) > 1:
    render_icon(sys.argv[1] + "_h.png", teile, 512, (0.5, -1.6, 0.9)); render_icon(sys.argv[1] + "_v.png", teile, 512, (-0.9, 1.5, 0.6))
