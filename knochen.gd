extends "res://waldklein.gd"
## Runde 216: zwölf Riesenknochen, einer in jeder Zone aus fern_skelett.gd ZONEN. Sie stecken neben einem Weg in einem Erdhaufen und klappern leise.
## Wer einen herauszieht, findet ihn fürs ganze Team. Zusammengesetzt wird in Zone 17. Stand: main.prog.knochen.z [Zonen]

const M := preload("res://modelle216.gd")
const ZONEN := preload("res://fern_skelett.gd").ZONEN


func _init() -> void:
	arten = ["knochen"]


func da_zonen() -> Array:
	return main.prog.get("knochen", {}).get("z", []).map(func(z): return int(z))


func weg_da(k: Vector2i) -> bool:
	var z: int = main.zone_at(Vector3(k.x, 0, k.y))
	return z in da_zonen() or not z in ZONEN


func aufbau(_k: Vector2i, d: Dictionary) -> void:
	d.t = randf() * 6.0
	d.g = gelenk(Vector3.ZERO, d.n)
	var mi := MeshInstance3D.new()
	mi.mesh = M.netz("kn_12")
	mi.material_override = main.zonen.blick_stoff
	mi.visibility_range_end = SICHT
	d.g.add_child(mi)
	saeule(d.n, 0.35, 0.8)


## Alle sechs Sekunden rappelt er kurz: so findet man ihn auch mit den Ohren
func bewegen(_k: Vector2i, d: Dictionary, delta: float) -> void:
	d.t += delta
	var t: float = fposmod(d.t, 6.0)
	d.g.rotation.z = 0.09 * sin(t * 40.0) if t < 0.7 else 0.0
	if t < delta:
		ton("holzblock", d, -3.0, 0.7)
		ton("rassel", d, -8.0, 0.8)


func target(p: Vector3) -> Array:
	for k in da:
		if main._flat(p).distance_squared_to(da[k].o[0]) < 14.0 and fk.schaut(da[k].o[0] + Vector3(0, 0.6, 0), 3.4, 0.82):
			return ["knochen", k]
	return []


func prompt(_t: Array) -> String:
	return "[E] Den Riesenknochen herausziehen"


func use(t: Array) -> void:
	will(t[1])


func tat(s: int, k: Vector2i, _i: int) -> void:
	var z: int = main.zone_at(Vector3(k.x, 0, k.y))
	if weg_da(k):
		return
	var d: Dictionary = main.prog.get("knochen", {})
	d["z"] = da_zonen() + [z]
	main.prog["knochen"] = d
	gefunden.rpc(d, k, s)
	fk.erfahrung.geben(s, "fund")
	var n: int = d.z.size()
	main._send_team(0, "%s hat einen Riesenknochen gefunden! %d von 12. Im Gestell in Zone 17 passt er bestimmt." % [main._pname(s), n] if n < 12 else "Das war der letzte Riesenknochen! Alle zwölf sind da. Auf zum Gestell in Zone 17!")


@rpc("authority", "call_local", "reliable")
func gefunden(d: Dictionary, k: Vector2i, s: int) -> void:
	main.prog["knochen"] = d
	if headless or not da.has(k):
		return
	var g: Node3D = da[k].g
	var p = main._player(s)
	g.reparent(main)
	var von := g.global_position
	var tw := g.create_tween()
	tw.tween_method(func(t: float):
		var nach: Vector3 = p.global_position + Vector3(0, 0.8, 0) if is_instance_valid(p) else von
		g.global_position = von.lerp(nach, t) + Vector3(0, sin(t * PI) * 1.8, 0)
		g.rotation = Vector3(t * 9.0, t * 4.0, 0)
		g.scale = Vector3.ONE * (1.0 - 0.7 * t), 0.0, 1.0, 0.8)
	tw.tween_callback(g.queue_free)
	main.play_sfx("plumps", von, 2.0, 1.5)
	main.play_sfx("erde", von, 2.0)
	main.play_sfx("funkeln", von, -2.0)
	main.chips(von + Vector3(0, 0.4, 0), Color(0.45, 0.32, 0.2), 20)
	abbau(k)


func selbsttest() -> Array:
	var f := []
	var hatte = main.prog.get("knochen")
	main.prog["knochen"] = {}
	for z in ZONEN:
		var l: Dictionary = fk.waldplatz.liste(z, "knochen")
		if l.size() != 1:
			f.append("knochen: Zone %d hat %d" % [z, l.size()])
			continue
		var k: Vector2i = l.keys()[0]
		bewegen(k, probe_an(k, z, "knochen"), 0.1)
		tat(1, k, 0)
		tat(1, k, 0)
	if da_zonen() != ZONEN:
		f.append("knochen: gefunden %s" % [da_zonen()])
	aufraeumen()
	main.prog.erase("knochen")
	if hatte != null:
		main.prog["knochen"] = hatte
	return f


func posen() -> void:
	for k in fk.waldplatz.liste(5, "knochen"):
		pose("knochen", k, 5, "knochen", 0.45, func(_k, d):
			main.prog.erase("knochen")
			d.t = 0.0, 0.2, 2.8)
