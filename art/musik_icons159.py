# Update 159: Bildchen der sechs Instrumente und des Trichters, aus den fertigen Modellen
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib import *
W = os.path.join(os.path.dirname(__file__), "..")
for datei, liste in [("spass", {"IBanjo": "banjo", "IGeige": "geige", "IAkkoSeite": "akkordeon", "IAkkoBalg": "", "IFloete": "floete", "Trommel": "trommel"}), ("tiere", {"Frosch": "frosch"}), ("campleben159", {"Trichter": "trichter"})]:
    reset(); bpy.ops.import_scene.gltf(filepath=os.path.join(W, "models", datei + ".glb"))
    for n, aus in liste.items():
        if not aus: continue
        o = bpy.data.objects[n]; zeig = [o]
        if n == "IAkkoSeite":
            zwei = o.copy(); bpy.context.scene.collection.objects.link(zwei); o.location = (0.24, 0, 0)
            zwei.rotation_mode = o.rotation_mode = 'XYZ'; zwei.location = (-0.24, 0, 0); zwei.rotation_euler = (0, 0, math.pi)
            b = bpy.data.objects["IAkkoBalg"]; b.location = (0, 0, 0); zeig += [zwei, b]
        bpy.context.view_layer.update()
        render_icon(os.path.join(W, "icons", "mu_%s.png" % aus), zeig, 128, cam_dir=(0.6, 1.7, 0.6))
