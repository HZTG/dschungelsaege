# Baumteile fuer den MultiMesh-Wald. Gleiche Normmasse wie vorher:
# Trunk: Hoehe 1 (z -0.5..0.5), unten r=1, oben r=0.78. Ball: ~r 1 um 0. Cone: r 1 unten, Hoehe 1 (z -0.5..0.5).
import sys, os, random
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
reset()
random.seed(3)
W = mat("White", (1, 1, 1))
D = os.path.dirname(__file__)

t = [cyl(1.0, 1.0, (0, 0, 0), W, 7, r2=0.78)]
for k in range(5):  # Wurzelanlaeufe
    a = k * math.tau / 5 + 0.3
    t.append(box((0.5, 0.35, 0.09), (math.cos(a) * 0.85, math.sin(a) * 0.85, -0.47), W, rot=(0, 0, a), taper=(0.4, 0.6)))
trunk = join(t, "Trunk")

b = []
for (x, y, z, r) in [(0, 0, 0, 0.72), (0.5, 0.05, -0.05, 0.52), (-0.48, 0.1, 0.0, 0.55), (0.05, 0.5, 0.05, 0.5),
                     (0.0, -0.5, -0.05, 0.52), (0.1, 0.0, 0.48, 0.5), (0.35, -0.3, 0.3, 0.38), (-0.3, 0.35, 0.3, 0.4),
                     (-0.35, -0.35, -0.3, 0.4)]:
    o = ico(r, (x, y, z), W, 1, (1, 1, 0.85))
    o.rotation_euler = (random.random() * 3, random.random() * 3, random.random() * 3)
    b.append(o)
ball = join(b, "Ball")

c = []
for (z0, z1, r) in [(-0.5, 0.05, 1.0), (-0.18, 0.3, 0.74), (0.12, 0.5, 0.48)]:
    c.append(cyl(r, z1 - z0, (0, 0, (z0 + z1) / 2), W, 8, r2=0.02))
cone = join(c, "Cone")

export(os.path.join(D, "..", "models", "baeume.glb"))
print("OK")
