extends Node
## Update 160 Berühmte Riesen: alle paar Zonen schläft ein riesiger Baum mit Namen, Gesicht und etwas zum Anziehen neben dem Weg.
## Wer ihn anhaut, weckt ihn. Dann wehrt er sich wie der sture Baum (sturbaum.gd), nur länger und jeder auf seine Art.
## Jeder fällt einmal. Danach steht auf seiner Tafel, wer ihn geschafft hat. Daten: main.prog.wald.r {"<Zone>": Name}

## Zone -> [Name, trägt, Tafel-Spruch, Hiebe, Streiche in dieser Reihenfolge (alle drei Hiebe einer)]
const LEUTE := {
	4: ["DICKER DETLEF", "RsBart", "Bitte nicht am Bart ziehen", 12, ["flext", "faengt", "flext"]],
	8: ["KIRSCH-KARLA", "RsSchleife", "Mich trifft keiner", 12, ["weicht", "weicht", "weicht"]],
	12: ["MAMMUT-MANNI", "RsSchal", "Schläft seit 300 Jahren", 14, ["gaehnt", "gaehnt", "faengt", "gaehnt"]],
	16: ["GLUT-GUSTAV", "RsMonokel", "Zutritt nur mit guten Manieren", 14, ["faengt", "weicht", "faengt", "flext"]],
	20: ["NEBEL-NORBERT", "RsMuetze", "Pssst! Nicht wecken", 15, ["gaehnt", "weicht", "gaehnt", "weicht"]],
	24: ["KRISTALL-KLARA", "RsKrone", "Die Königin vom Kristallhain", 16, ["flext", "weicht", "faengt", "flext"]],
}
const GROSS := 1.45
const VORN := {24: 1.3}       # das Gesicht sitzt vor den Kristallen am Fuß
const LOHN := 25.0           # x Holzwert der Zone
const SICHT := 95.0

var main: Node
var w: Node
var headless := DisplayServer.get_name() == "headless"
var baum := {}               # Zone -> Baum-Nummer
var node: Node3D             # Schlaf-Gesicht und Tafel des nächsten
var node_z := 0
var gesicht: Node3D
var schmuck: MeshInstance3D  # am wachen Gesicht
var takt := 0.0
var such_t := 0.0
var gesucht := false
var uhr := 0.0


func besiegt(z: int) -> bool:
	return main.prog.get("wald", {}).get("r", {}).has(str(z))


func zone_von(idx: int) -> int:
	for z in baum:
		if baum[z] == idx:
			return z
	return 0


func ist(idx: int) -> bool:
	return main.gross_f.has(idx) and zone_von(idx) > 0 and not besiegt(zone_von(idx))


func ort(z: int) -> Vector3:
	return main.tree_pos(baum[z]) if baum.has(z) else Vector3.INF


## Host, einmal je geladene Welt: ein dicker Baum neben dem Weg, vom Weg aus gut zu sehen. Das Ergebnis geht über prog an alle.
func suchen() -> Dictionary:
	var beste := {}
	for i in main.t_pos.size():
		var z: int = main.t_zone[i]
		if not LEUTE.has(z) or main.t_size[i] != 2 or main.t_state[i] != 0:
			continue
		var p: Vector3 = main.tree_pos(i)
		var q: float = (main._dist_c(p) - main.ZR[z - 1]) / (main.ZR[z] - main.ZR[z - 1])
		var r: float = main._base_r(z) * main.SIZE_R[2] * GROSS
		if q < 0.2 or q > 0.8 or not main._on_trail(p, 13.0 + r) or main._on_trail(p, 5.0 + r):
			continue
		var platz := 5.0
		var weg := _zum_weg(p) * 14.0
		var steht := 0
		for j in main._trees_near(p, 16.0):
			if j != i:
				var t: Vector3 = main.tree_pos(j)
				platz = minf(platz, t.distance_to(p) - main.tree_r(j) - r)
				if t.distance_to(Geometry3D.get_closest_point_to_segment(t, p + weg * 0.2, p + weg)) < main.tree_r(j) + 1.3:
					steht += 1
		var gut := platz - 3.0 * steht
		if platz > 0.2 and gut > float(beste.get(z, [-99.0, -1])[0]) and not main.draussen.frei_halten(p) and not main.draussen.spaet.frei_halten(p + weg, 5.0):
			beste[z] = [gut, i]
	var b := {}
	for z in beste:
		b[str(z)] = beste[z][1]
	return b


## Host: die Bäume zwischen Riese und Weg verschwinden, sonst sieht ihn keiner (wie erkundung.gd)
func schneise() -> void:
	var ids := PackedInt32Array()
	for z in baum:
		var p: Vector3 = ort(z)
		var weg := _zum_weg(p) * 14.0
		for j in main._trees_near(p + weg * 0.5, 14.0):
			var t: Vector3 = main.tree_pos(j)
			if j != baum[z] and main.t_state[j] == 0 and t.distance_to(Geometry3D.get_closest_point_to_segment(t, p + weg * 0.2, p + weg)) < main.tree_r(j) + 3.6:  # breit genug, dass auch seine Tafel daneben frei steht
				ids.append(j)
	if not ids.is_empty():
		main.set_tree_states.rpc(ids, 2)


## Alle: Auswahl aus prog übernehmen, die Bäume werden groß
func setzen() -> void:
	var b: Dictionary = main.prog.get("wald", {}).get("b", {})
	var neu := {}
	for k in b:
		if LEUTE.has(int(k)) and int(b[k]) >= 0 and int(b[k]) < main.t_pos.size():
			neu[int(k)] = int(b[k])
	var gross := {}
	for z in neu:
		if not besiegt(z) or main.t_state[neu[z]] == 0 and main.stur.baum == neu[z]:
			gross[neu[z]] = GROSS
	if neu == baum and gross == main.gross_f:
		return
	var alle: Array = main.gross_f.keys() + gross.keys()
	baum = neu
	main.gross_f = gross
	for i in alle:
		main._remove_body(i)
		main._set_tree_visual(i)


# ---------------------------------------------------------------- Host

## aus sturbaum.stoppt: der erste Hieb weckt ihn. [Hiebe, Streich-Plan] oder []
func plan(idx: int) -> Array:
	var z := zone_von(idx)
	if z == 0 or besiegt(z):
		return []
	var l: Array = LEUTE[z]
	var p := {}
	for i in l[4].size():
		p[2 + i * 3] = l[4][i]
	return [l[3], p]


## Host, aus sturbaum.faellt
func gefallen(idx: int) -> void:
	var z := zone_von(idx)
	if z == 0 or besiegt(z):
		return
	var wer := ""
	var bd := 1e9
	for p in main.players_node.get_children():
		var ab: float = p.global_position.distance_to(main.tree_pos(idx))
		if ab < bd:
			bd = ab
			wer = p.player_name
	var d: Dictionary = main.prog.get("wald", {})
	var r: Dictionary = d.get("r", {})
	r[str(z)] = wer
	d["r"] = r
	main.prog["wald"] = d
	main.sync_prog.rpc(main.prog)
	var m: float = LOHN * main.zone_value(int(main.unlocked_zone)) * main.lohn_mult()
	main.money += m
	main._send_team(0, "%s hat %s zu Fall gebracht! +%s Geld" % [wer, LEUTE[z][0], main.fmt(m)])


# ---------------------------------------------------------------- Zeigen

func _process(delta: float) -> void:
	if not main.in_game:
		gesucht = false
		return
	such_t -= delta
	if such_t <= 0.0:
		such_t = 1.0
		if multiplayer.is_server() and not gesucht and not main.t_pos.is_empty():
			gesucht = true
			var d: Dictionary = main.prog.get("wald", {})
			d["b"] = suchen()
			main.prog["wald"] = d
			main.sync_prog.rpc(main.prog)
			setzen()
			schneise()
		setzen()
	if headless or not main.in_game or main.local_player == null or not is_instance_valid(main.local_player):
		return
	uhr += delta
	takt -= delta
	if takt <= 0.0:
		takt = 0.5
		_strom(main.local_player.global_position)
	if node and gesicht.visible:  # er schläft: Brust hebt sich, ab und zu schnarcht er
		var a := sin(uhr * 1.3)
		gesicht.scale = Vector3.ONE * float(gesicht.get_meta("g")) * (1.0 + 0.02 * a)
		if fmod(uhr, 4.8) < delta and node.global_position.distance_to(main.local_player.global_position) < 30.0:
			main.play_sfx("sz_schnarch", gesicht.global_position, -4.0, 0.8)


func _strom(pp: Vector3) -> void:
	var z: int = 0
	for k in baum:
		if k <= int(main.unlocked_zone) and ort(k).distance_to(pp) < SICHT:
			z = k
	if z != node_z:
		if node:
			node.queue_free()
		node = null
		node_z = z
		if z > 0:
			_bauen(z)
	if node:
		gesicht.visible = ist(baum[z]) and main.t_state[baum[z]] == 0 and main.stur.baum != baum[z]
	_anziehen()


func _bauen(z: int) -> void:
	var i: int = baum[z]
	node = Node3D.new()
	main.add_child(node)
	var p: Vector3 = main.tree_pos(i)
	node.global_position = p
	var weg := _zum_weg(p)
	node.rotation.y = atan2(-weg.x, -weg.z)
	var r: float = main._base_r(z) * main.SIZE_R[2] * GROSS
	var g := groesse(r)
	gesicht = Node3D.new()
	node.add_child(gesicht)
	gesicht.set_meta("g", g)
	gesicht.position = Vector3(0, 1.45 + g * 0.85, -r * float(VORN.get(z, 0.97)))
	var c: Color = main.ZONES[z].bark
	for t in [["StGesicht", Vector3.ZERO], ["StNase", Vector3(0, 0.02, 0)], ["StMundAuf", Vector3(0, -0.33, 0)], ["StAuge", Vector3(-0.3, 0.28, -0.02)], ["StAuge", Vector3(0.3, 0.28, -0.02)],
			["StLid", Vector3(-0.3, 0.28, -0.02)], ["StLid", Vector3(0.3, 0.28, -0.02)], ["StBraue", Vector3(-0.3, 0.6, -0.13)], ["StBraue", Vector3(0.3, 0.6, -0.13)]]:
		var mi: MeshInstance3D = w.teil(t[0], gesicht, z, t[1], 0.0, "res://models/sturbaum.glb")
		if t[0] == "StLid":
			mi.rotation.x = -1.2
		if t[0] == "StMundAuf":
			mi.scale = Vector3(0.6, 0.45, 1)
	w.teil(LEUTE[z][1], gesicht, z)
	# Tafel zwischen Baum und Weg
	var tp := Vector3(r + 1.7, 0, -r - 1.6)
	for k in [tp, tp * Vector3(-1, 1, 1), tp * Vector3(0.5, 1, 1.15), tp * Vector3(-0.5, 1, 1.15), tp * Vector3(1.7, 1, 1), tp * Vector3(-1.7, 1, 1), tp * Vector3(1, 1, 1.7), tp * Vector3(-1, 1, 1.7)]:  # Update 224: nicht im Nachbarbaum
		if not main.draussen.spaet.stamm_da(node.to_global(k), 1.3):
			tp = k
			break
	var ta: MeshInstance3D = w.teil("RiesenTafel", node, z, tp, 0.0)
	w.schrift(ta, LEUTE[z][0], Vector3(0, 1.62, -0.18), 40, false, 2.0)
	var wer: String = str(main.prog.get("wald", {}).get("r", {}).get(str(z), ""))
	w.schrift(ta, tr(LEUTE[z][2]) if wer == "" else tr("Gefällt von %s") % wer, Vector3(0, 1.28, -0.18), 26, false, 2.0)
	w.fest(node, [[Vector3(0.3, 1.9, 0.3), ta.position + Vector3(0, 0.95, 0), 0]])


## aus sturbaum: so groß ist sein Gesicht
func groesse(r: float) -> float:
	return clampf(r * 1.0, 0.8, 2.6)


func _zum_weg(p: Vector3) -> Vector3:
	var best := Vector3.FORWARD
	var bd := 1e9
	for k in main.TRAILS:
		var q: Vector3 = main.zonen._weg_punkt(k, main._eucl_c(p))
		if q.distance_to(p) < bd:
			bd = q.distance_to(p)
			best = main._flat(q - p).normalized()
	return best


## Ist gerade ein Riese wach, trägt das wache Gesicht seine Sachen
func _anziehen() -> void:
	var z := zone_von(main.stur.baum) if main.stur.baum >= 0 and main.gross_f.has(main.stur.baum) else 0
	if z == 0:
		if schmuck:
			schmuck.queue_free()
			schmuck = null
	elif schmuck == null and main.stur.kopf:
		schmuck = w.teil(LEUTE[z][1], main.stur.kopf, z)
