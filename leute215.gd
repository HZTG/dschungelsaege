extends "res://campwesen.gd"
## Gemeinsames für die lustigen Leute aus art/leute215.py (Flohzirkus, Fledermäuse, Chamäleon, Eichhörnchen Rudi):
## ganze Personen aus figurbau.gd mit Hut, Teile aus leute215.glb und ein paar kleine Bau-Helfer.

const GL := "leute215"
const BAU := preload("res://figurbau.gd")


## Eine ganze Person als Figur dieses Moduls. look = Schlüssel aus lookliste.gd, hut = Nummer in look.glb
static func anziehen(haupt: Node, look: Dictionary, skin := 0) -> Dictionary:
	var a: Dictionary = BAU.mit_skin(haupt, look, skin)
	var hut := int(look.get("hut", -2))
	a["hut"] = hut   # -2 = ohne Mütze
	if hut >= 0:
		var lk: Node = haupt.look
		var ort := Transform3D(Basis.from_scale(Vector3.ONE * lk.KOPF), Vector3(0, (0.2 + lk.KOPF_TIEF) * lk.KOPF - lk.KOPF_TIEF, 0))
		a["extra"] = [{"teil": "Head", "key": "hut%d" % hut, "datei": lk.GLB, "netz": "Hut%d" % hut, "ort": ort}]
	return a


func person(nm: String, look: Dictionary, skin := 0, hoch := 3.0) -> void:
	wesen(nm, hoch)
	var f: Dictionary = BAU.bauen(main, w.k, anziehen(main, look, skin))
	for x in ["kopf", "arm_l", "arm_r", "rumpf"]:
		w[x] = f[x]
	w["beine"] = [f.bein_l, f.bein_r]


func ding(nm: String, eltern: Node3D, pos := Vector3.ZERO, ry := 0.0, sk := 1.0) -> MeshInstance3D:
	var mi: MeshInstance3D = fk.teil(eltern, GL, nm, pos, ry, sk)
	mi.visibility_range_end = 60.0
	return mi


func leiser(mi: GeometryInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Bogen von a nach b, 0..1
static func bogen(a: Vector3, b: Vector3, t: float, hoch: float) -> Vector3:
	return a.lerp(b, t) + Vector3(0, sin(clampf(t, 0.0, 1.0) * PI) * hoch, 0)
