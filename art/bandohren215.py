# Runde 215: ein rechter Arm, der sich das Ohr zuhält (banddschungel.gd) -> models/bandohren215.glb
# Ursprung = das Ohr, vorne = Blender +Y. Weiß: die Farbe kommt aus dem MultiMesh, der linke ist gespiegelt.
from kit183 import *

W = (1.0, 1.0, 1.0)
n = neu(2150)
n.rohr([(.0, .0, -.46), (.2, .06, -.4), (.34, .1, -.22), (.27, .08, -.06), (.12, .02, .0)], [.1, .1, .095, .08, .075], 8, lambda p: hell(W, random.uniform(.88, 1.0)), True, True)
n.kugel((.07, .02, .0), .15, 10, 7, lambda p: hell(W, .82), platt=1.15)
for k in (-1, 0, 1): n.rohr([(.06, .04 + .08 * k, .1), (.02, .04 + .09 * k, .22), (-.05, .04 + .08 * k, .27)], [.05, .045, .03], 6, hell(W, .74), True, True)
fertig(n, "Arm")
print("Dreiecke", len(n.f)); raus(os.path.join(D, "..", "models", "bandohren215.glb"), list(out.values()))
if len(sys.argv) > 1: render_icon(os.path.join(sys.argv[1], "arm.png"), list(out.values()), 500, cam_dir=(.3, 1.6, .2))
