extends "res://campwesen.gd"
## Runde 224: gemeinsames Gerüst für alles aus art/bau224.py, das durchs Dorf läuft (Baumeister, Leute, Biber vom Bauamt).
## Läuft auf den Straßen (lagerplan.strassenweg) und um Häuser herum (lagerplan.geh). Jeder Rechner rechnet für sich, die Ziele sind überall gleich.

const BAU224 := "bau224"
const BAU_DATEI := "res://models/bau224.glb"


func stueck(nm: String, eltern: Node3D = null) -> MeshInstance3D:
	var mi: MeshInstance3D = fk.teil(eltern if eltern else w.k, BAU224, nm, main.glb_pos(BAU_DATEI, nm))
	mi.visibility_range_end = 75.0
	return mi


static var _hat_weg := 0


## Von a nach b: zurück auf die Straße, dort entlang, und zum Ziel
static func strecke(a: Vector3, b: Vector3) -> Array:
	if a.distance_to(b) < 14.0:
		return [b]
	if _hat_weg == 0:
		_hat_weg = 1 if (LP as Script).get_script_method_list().any(func(m): return m.name == "weg") else -1
	if _hat_weg > 0:   # der neue Lagerplan kennt den kürzesten Weg über die Straßen selbst
		return Array((LP as Script).call("weg", a, b)) + [b]
	var von: Array = LP.strassenweg(a)
	var nach: Array = LP.strassenweg(b)
	var gleich := 0
	while gleich < mini(von.size(), nach.size()) and (von[gleich] as Vector3).distance_to(nach[gleich]) < 0.5:
		gleich += 1
	var out := []
	for i in range(von.size() - 1, maxi(gleich - 1, 0) - 1, -1):
		out.append(von[i])
	out.append_array(nach.slice(gleich))
	out.append(b)
	return out


## Einen Schritt auf dem Weg weiter. true = angekommen. f: {n, pfad, ziel, lauf}
func gehen(f: Dictionary, ziel: Vector3, tempo: float, delta: float) -> bool:
	var n: Node3D = f.n
	var p: Vector3 = main._flat(n.position)
	ziel = main._flat(ziel)
	if p.distance_to(ziel) < 0.12:
		f["pfad"] = []
		return true
	if f.get("pfad", []).is_empty() or (f.get("ziel", Vector3.INF) as Vector3).distance_to(ziel) > 0.3:
		f["pfad"] = strecke(p, ziel)
		f["ziel"] = ziel
	var halt: Vector3 = f.pfad[0]
	var letzter: bool = f.pfad.size() == 1
	if p.distance_to(halt) < (0.1 if letzter else 1.6):
		f.pfad.pop_front()
		return letzter
	var q: Vector3 = main.lplan.geh(f.get_or_add("lauf", {}), p, halt, tempo * delta, delta, true)
	var d := q - p
	n.position = q
	if d.length() > 0.001:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z) + main.wende, minf(1.0, delta * 8.0))
	f["schritt"] = float(f.get("schritt", 0.0)) + d.length() * 4.6
	return false


## Nur für Bilder (posen): freie Kamera
var kamera: Camera3D


func _von_oben(von: Vector3, zu: Vector3) -> void:
	if kamera == null:
		kamera = Camera3D.new()
		kamera.fov = 60.0
		main.add_child(kamera)
	kamera.look_at_from_position(von, zu)
	kamera.current = true
