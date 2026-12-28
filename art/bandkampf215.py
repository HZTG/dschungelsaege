# Runde 215: die Abstimm-Kelle vom Publikum (bandkampf.gd) -> models/bandkampf215.glb
# Ursprung = unten am Griff, vorne = Blender +Y. Die Scheibe ist weiß und bekommt ihre Farbe aus dem MultiMesh, Rand und Griff bleiben dunkler.
from kit183 import *

W = (1.0, 1.0, 1.0)
n = neu(2151)
n.rohr([(0, 0, 0), (0, 0, .75)], [.05, .042], 7, (.42, .3, .2), True, True)
n.rohr([(0, -.035, 1.12), (0, .035, 1.12)], [.42, .42], 18, (.55, .42, .3), True, True)
n.rohr([(0, .03, 1.12), (0, .055, 1.12)], [.36, .36], 18, W, True, True)
# eine Note darauf
n.kugel((-.07, .07, 1.0), .085, 8, 6, (.3, .3, .3), platt=.8)
n.rohr([(.0, .07, 1.0), (.0, .07, 1.32)], [.024, .024], 5, (.3, .3, .3), True, True)
n.rohr([(.0, .07, 1.31), (.1, .07, 1.25), (.13, .07, 1.15)], [.03, .034, .02], 5, (.3, .3, .3), True, True)
fertig(n, "Kelle")
print("Dreiecke", len(n.f)); raus(os.path.join(D, "..", "models", "bandkampf215.glb"), list(out.values()))
if len(sys.argv) > 1: render_icon(os.path.join(sys.argv[1], "kelle.png"), list(out.values()), 400, cam_dir=(.3, 1.6, .2))
