extends "res://zielmodul.gd"
## Update 213: die Vogelscheuche am Helfer-Hof. Wer ihr mit [E] seinen Hut aufsetzt, dem sieht sie jeden Camp-Tag ein bisschen ähnlicher:
## erst der Hut, dann Hemd, Arme, Beine, Bart und zuletzt das Gesicht. Ganz am Ende winkt sie, wenn man vorbeikommt.
## Setzt jemand anderes seinen Hut auf, fängt sie von vorn an. Der Host zählt: main.prog.scheuche {wer, sk, hut, n: Teile, tag}

const GLB := "camp213"
const DATEI := "res://models/camp213.glb"
const LP := preload("res://lagerplan.gd")
const FIGUREN := preload("res://figuren.gd")
const BAU := preload("res://figurbau.gd")
const SICHT := 60.0
## Teile in dieser Reihenfolge: [Stroh, echt, was sie dazu sagt]
const TEILE := [
	["", "hut", "Knister. Mit Hut denkt es sich viel besser."],
	["VsTorso", "Torso", "Knister. Das Hemd kratzt. Schön!"],
	["VsArmR", "ArmR", "Knister. Mit dieser Hand kann man etwas fällen."],
	["VsArmL", "ArmL", "Knister. Zwei Hände! Jetzt kann ich klatschen."],
	["VsBeinL", "LegL", "Knister. Ich habe heute Nacht einen Schritt geübt."],
	["VsBeinR", "LegR", "Knister. Tanzen wir später?"],
	["", "bart", "Knister. Kitzelt dich deiner auch so?"],
	["VsKopf", "Head", "Hallo! Ich bin du. Oder bist du ich?"],
]

var teile := {}                 # Stroh-Name -> [Stroh, echt]
var hut: Node3D
var bart: MeshInstance3D
var kraehe: Node3D
var blase: Label3D
var blase_t := 0.0
var stand := ""
var acc := 0.0
var neu_t := 0.0                # gerade ist ein Teil dazugekommen: kurz wackeln


func st() -> Dictionary:
	var d = main.prog.get("scheuche", {})
	return d if d is Dictionary else {}


func tag() -> int:
	return int(main.draussen.klima.tage())


func offen() -> bool:
	return node != null


func bauen() -> void:
	PLATZ = AABB(Vector3(-0.9, 0, -0.9), Vector3(1.8, 2.5, 1.8))
	node = Node3D.new()
	node.name = "Vogelscheuche"
	main.add_child(node)
	main.lager_platz(node, PLATZ)
	fk.kollision(node, [[Vector3(0.7, 2.0, 0.7), Vector3(0, 1.0, 0)]])
	fk.teil(node, GLB, "VsPfahl", Vector3.ZERO)
	if headless:
		return
	blase = fk.blase(node, 2.75)
	kraehe = fk.teil(node, GLB, "VsKraehe", Vector3(0.72, 1.18, 0.24), -0.5)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null:
		return
	acc -= delta
	if acc < 0.0:
		acc = 1.0
		if host():
			_host()
		_abgleich()
	if headless or main.local_player == null or not fk.nah(node, SICHT):
		return
	_leben(delta)


## Host: an jedem neuen Camp-Tag ein Teil mehr
func _host() -> void:
	var d := st()
	if d.is_empty() or int(d.get("tag", 0)) == tag() or int(d.get("n", 0)) >= TEILE.size():
		return
	var neu := d.duplicate()
	neu["n"] = int(d.n) + 1
	neu["tag"] = tag()
	main.prog["scheuche"] = neu
	main.sync_prog.rpc(main.prog)


func _abgleich() -> void:
	var d := st()
	if headless:
		return
	var look: Dictionary = main.look.aussehen(str(d.get("wer", "")), int(d.get("sk", 0)))
	var key := "%s%d%d%d%d" % [d.get("wer", ""), int(d.get("sk", 0)), int(d.get("hut", -1)), int(d.get("n", 0)), hash(look)]
	if key == stand:
		return
	if stand != "":
		neu_t = 1.0
	stand = key
	var n := int(d.get("n", 0))
	var sk := int(d.get("sk", 0))
	for i in TEILE.size():
		var t: Array = TEILE[i]
		if t[0] != "":
			_tausch(t[0], t[1], n > i, look)
	if hut:
		hut.queue_free()
		hut = null
	if n > 0 and n < TEILE.size():  # das ganze Gesicht bringt den Hut schon mit
		hut = _hut(int(d.get("hut", -1)), sk)
	if bart == null:
		bart = _auszug(["Beard", "BeardLight"])
	FIGUREN._faerben(main, bart, sk)
	bart.visible = n > 6 and n < TEILE.size()


## Stroh oder das echte Teil vom Holzfäller, beide am selben Gelenk
func _tausch(stroh: String, echt: String, ist_echt: bool, look: Dictionary) -> void:
	if not teile.has(stroh):
		var m := MeshInstance3D.new()
		node.add_child(m)
		teile[stroh] = [fk.teil(node, GLB, stroh, main.glb_pos(FIGUREN.HOLZ, echt)), m]
		for mi in teile[stroh]:
			mi.visibility_range_end = SICHT + 10.0
	teile[stroh][0].visible = not ist_echt
	teile[stroh][1].visible = ist_echt
	if ist_echt:   # genau die Kleidung und der Körper von dem, der ihr den Hut gegeben hat
		teile[stroh][1].mesh = BAU.netze(main, look)[echt]
		teile[stroh][1].position = BAU.gelenke(BAU.koerper(look))[echt]


## Nur einzelne Flächen aus dem Kopf (Mütze oder Bart)
func _auszug(namen: Array) -> MeshInstance3D:
	var me: Mesh = main.glb_mesh(FIGUREN.HOLZ, "Head")
	var am := ArrayMesh.new()
	for si in me.get_surface_count():
		var m := me.surface_get_material(si)
		if m and m.resource_name in namen:
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, me.surface_get_arrays(si))
			am.surface_set_material(am.get_surface_count() - 1, m)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.position = main.glb_pos(FIGUREN.HOLZ, "Head")
	node.add_child(mi)
	return mi


func _hut(nr: int, sk: int) -> Node3D:
	if nr < 0:
		var mi := _auszug(["Hat", "Wool"])
		FIGUREN._faerben(main, mi, sk)
		return mi
	var l: Node = main.look
	var h: MeshInstance3D = fk.teil(node, "look", "Hut%d" % nr, main.glb_pos(FIGUREN.HOLZ, "Head") + Vector3(0, (0.2 + l.KOPF_TIEF) * l.KOPF - l.KOPF_TIEF, 0), 0.0, l.KOPF)
	return h


func _leben(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	neu_t = maxf(0.0, neu_t - delta)
	var n := int(st().get("n", 0))
	var wind := sin(t * 1.1) * 0.02 + sin(t * 23.0) * 0.07 * neu_t
	node.rotation.z = wind
	var nah: bool = fk.nah(node, 7.0)
	for i in 2:
		var arm: String = ["VsArmL", "VsArmR"][i]
		if not teile.has(arm):
			continue
		var s := -1.0 if i == 0 else 1.0
		for mi in teile[arm]:   # Arme auf dem Querholz. Ist sie fertig, winkt sie mit rechts
			var winkt: bool = i == 1 and n >= TEILE.size() and nah
			mi.rotation = Vector3(0, 0, s * (2.5 + sin(t * 7.0) * 0.35 if winkt else 1.45 + sin(t * 1.3 + i) * 0.05))
	for k in ["VsKopf"]:
		if teile.has(k):
			for mi in teile[k]:
				mi.rotation.z = sin(t * 0.7) * 0.05
	if n >= TEILE.size() and nah and teile.has("VsKopf"):   # das fertige Gesicht schaut dir nach
		var l: Vector3 = node.to_local(main.local_player.global_position)
		teile["VsKopf"][1].rotation.y = lerp_angle(teile["VsKopf"][1].rotation.y, clampf(atan2(-l.x, -l.z), -0.9, 0.9), minf(1.0, delta * 3.0))
	kraehe.position.y = 1.18 + absf(sin(t * 3.0)) * 0.05 * float(int(t) % 5 == 0)
	kraehe.rotation.y = -0.5 + sin(t * 0.6) * 0.5
	if blase_t > 0.0:
		blase_t -= delta
		blase.visible = blase_t > 0.0


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if node == null or blase_t > 0.0 or not fk.nah(node, 3.6):
		return []
	return ["scheuche"] if fk.schaut(node.global_position + Vector3(0, 1.3, 0), 3.4, 0.86) else []


func meine() -> bool:
	return str(st().get("wer", "")) == fk.ich()


func prompt(_t: Array) -> String:
	return "[E] Der Vogelscheuche zuhören" if meine() else "[E] Ihr deinen Hut aufsetzen"


func use(_t: Array) -> void:
	if meine():
		_sag(tr(TEILE[clampi(int(st().n), 1, TEILE.size()) - 1][2]))
	else:
		req_hut.rpc_id(1)


func _sag(s: String) -> void:
	if blase:
		blase.text = s
		blase.visible = true
		blase_t = 4.5
		main.play_sfx("creak", node.global_position, -12.0, 1.4)


@rpc("any_peer", "call_local", "reliable")
func req_hut() -> void:
	if not host():
		return
	var id: int = main._sender()
	var p: Node3D = main._player(id)
	if p == null or not fk.steht_bei(id, node, 5.0) or str(st().get("wer", "")) == main._pname(id):
		return
	main.prog["scheuche"] = {"wer": main._pname(id), "sk": int(p.skin), "hut": int(main.look.data(main._pname(id)).get("hut", -1)), "n": 1, "tag": tag()}
	main.sync_prog.rpc(main.prog)
	aufgesetzt.rpc(main._pname(id))


@rpc("authority", "call_local", "reliable")
func aufgesetzt(wer: String) -> void:
	_abgleich()
	neu_t = 1.0
	if headless:
		return
	main.chips(node.global_position + Vector3(0, 1.8, 0), Color(0.93, 0.76, 0.36), 16)
	_sag(tr("Knister! Ein Hut wie der von %s! Morgen übe ich weiter.") % wer)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("scheuche")
	var kl = main.prog.get("klima", {}).duplicate()
	var lp = main.local_player
	var war: Vector3 = lp.global_position
	main.prog.erase("scheuche")
	main.prog["klima"] = {"tage": 50}
	lp.global_position = node.global_position + Vector3(0, 0, -2)
	req_hut()
	if int(st().get("n", 0)) != 1 or not meine():
		f.append("vogelscheuche hut %s" % st())
	_host()
	if int(st().get("n", 0)) != 1:
		f.append("vogelscheuche wächst am selben Tag")
	for i in 12:
		main.prog["klima"] = {"tage": 51 + i}
		_host()
	if int(st().get("n", 0)) != TEILE.size():
		f.append("vogelscheuche wird nicht fertig %s" % st())
	lp.global_position = war
	main.prog["klima"] = kl
	if alt == null:
		main.prog.erase("scheuche")
	else:
		main.prog["scheuche"] = alt
	return f


func posen() -> void:
	for n in [0, 3, 8]:
		main.shot_posen.append(["vogelscheuche_%d" % n, func():
			main.day_time = 0.45
			main.prog["scheuche"] = {"wer": fk.ich(), "sk": 1, "hut": -1, "n": n, "tag": tag()} if n > 0 else {}
			_abgleich()
			main._pose(node.global_transform * Vector3(0.8, 0.1, -3.2), node.global_position + Vector3(0, 1.2, 0), -0.03)
			await get_tree().create_timer(0.6).timeout])
