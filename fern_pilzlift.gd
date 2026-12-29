extends "res://fern216.gd"
## Update 216, Zone 3: der Pilz-Aufzug. An einem hohen Pilz sitzt ein kleiner. Wer sich daraufstellt, mit dem wächst er elf Meter nach oben bis zum Balkon.
## Er sagt die Stockwerke an. Oben liegt jeden Tag etwas anderes, und mit einem großen Blatt segelt man wieder hinunter.
## Stand: prog.fern.pilzlift {n: Fahrten}

const PLATZ := AABB(Vector3(-2.2, 0, -4.6), Vector3(4.4, 1.0, 6.6))
const LIFT := Vector3(0, 0.55, -2.75)
const HOCH := 11.0
const FAHRT := 9.0
const OBEN_S := 7.0
const BALKON := Vector3(2.35, 11.55, -1.3)
const STOCK := ["Türen schließen! Ach, ich habe gar keine.", "Zweiter Stock: Käfer, Moos und Damenhüte.", "Fünfter Stock: Vogelnester. Bitte leise sein.", "Achter Stock: Wolken und kalte Füße.", "Elfter Stock: Aussicht! Bitte rechts aussteigen."]

var platte: AnimatableBody3D
var stiel: Node3D
var kopf_: Node3D
var hut: Node3D
var f_t := -1.0               # Sekunden seit Abfahrt, -1 = steht unten
var gesagt := 0
var such := 0.0
var schatz: Node3D
var steht_t := 0.0


func _init() -> void:
	_neu("pilzlift", 3, 3.7, "Pilz-Aufzug", "Lumi: Da steht ein Pilz, der ist höher als ein Haus. Und an der Seite steht: Bitte einsteigen!", "lift")


func aufbau() -> void:
	fern("LiftStamm")
	saeule(1.15, 13.0)
	hut = fern("LiftHut")
	platte = AnimatableBody3D.new()
	platte.sync_to_physics = false
	drin.add_child(platte)
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 1.05
	c.height = 0.3
	cs.shape = c
	cs.position.y = -0.15
	platte.add_child(cs)
	kopf_ = fern("LiftPlatte", Vector3.ZERO, platte)
	platte.position = LIFT
	stiel = gelenk(Vector3(LIFT.x, 0, LIFT.z))
	fk.rolle(stiel, 0.3, 1.0, Vector3(0, 0.5, 0), Color(0.93, 0.87, 0.74))
	fern("LiftBalkon", BALKON)
	planke(Vector3(2.7, 0.3, 2.7), BALKON - Vector3(0, 0.15, 0))
	fk.schild(drin, "BITTE EINSTEIGEN", Vector3(0, 2.4, -1.35), 54, Color(0.98, 0.95, 0.85))
	schatz = aus(GW, "Kiste", BALKON + Vector3(0.6, 0, 0.5), null, 0.7)
	f_t = -1.0
	_stellen()


func hoehe() -> float:
	if f_t < 0.0:
		return 0.0
	var a := clampf((f_t - 0.8) / FAHRT, 0.0, 1.0)
	var b := clampf((f_t - 0.8 - FAHRT - OBEN_S) / (FAHRT * 0.6), 0.0, 1.0)
	return HOCH * (smoothstep(0.0, 1.0, a) - smoothstep(0.0, 1.0, b))


func _stellen() -> void:
	platte.position.y = LIFT.y + hoehe()
	stiel.scale.y = platte.position.y - 0.2


func host(delta: float) -> void:
	such -= delta
	if such > 0.0:
		return
	such = 0.3
	if f_t < 0.0:
		var drauf: bool = main.players_node.get_children().any(func(p): return bei(p.peer_id, LIFT, 1.0, 1.2) and p.global_position.y > 0.4)
		steht_t = steht_t + 0.3 if drauf else 0.0
		if steht_t > 0.5:
			steht_t = 0.0
			los.rpc()
			merke("n", x("n") + 1)


func tat(s: int, i: int) -> void:
	if i == 1 and f_t < 0.0:      # rufen, wenn jemand unten steht und nicht hinaufspringen mag
		los.rpc()
	elif i == 2 and bei(s, BALKON, 3.0, 4.0):
		var p = main._player(s)
		lohn([p], ["goldpilz", "honig", "karte", "gold"][tag() % 4], 1, "Fundsachen aus dem elften Stock. Das hat jemand oben vergessen.")
		melde("kiste")


@rpc("authority", "call_local", "reliable")
func los() -> void:
	f_t = 0.0
	gesagt = 0


## Bewegt wird im Physik-Takt, sonst rutscht man beim Hochfahren durch
func _physics_process(delta: float) -> void:
	super(delta)
	if drin == null or f_t < 0.0:
		return
	f_t += delta
	if f_t > 0.8 + FAHRT * 1.6 + OBEN_S + 0.2:
		f_t = -1.0
	_stellen()
	var lp = main.local_player
	var l := ich_hier()
	if Vector2(l.x - LIFT.x, l.z - LIFT.z).length() < 1.1 and l.y < platte.position.y and l.y > platte.position.y - 1.0:
		lp.global_position.y = wo(platte.position).y + 0.02


func bild(_delta: float) -> void:
	hut.rotation.z = 0.02 * sin(uhr * 0.8)
	kopf_.scale.y = 1.0 + 0.06 * sin(uhr * 2.2)
	if f_t < 0.0:
		return
	var marken := [0.0, 0.25, 0.5, 0.75, 0.97]
	if gesagt < 5 and f_t < 0.8 + FAHRT + 1.0 and hoehe() / HOCH >= marken[gesagt]:
		sagen(STOCK[gesagt], platte.position + Vector3(0, 2.9, 1.2), 2.4)
		ton("pling", platte.position, -2.0, 0.8 + 0.1 * gesagt)
		if gesagt == 0:
			ton("boing", platte.position, 0.0, 0.7)
		gesagt += 1


func fx(was: String, _d: Array) -> void:
	if was == "kiste":
		pop(schatz, 0.3)
		ton("kiste", schatz.position, 0.0)
		spritz(schatz.position + Vector3(0, 0.8, 0), Color(1, 0.85, 0.3), 16)


func target(_p: Vector3) -> Array:
	if drin == null:
		return []
	var l := ich_hier()
	if l.y > 9.0 and Vector2(l.x - BALKON.x, l.z - BALKON.z).length() < 3.2:
		if fk.schaut(wo(schatz.position + Vector3(0, 0.4, 0)), 2.6, 0.85) and fk.heute_frei(main._my_id(), "fern_pilzlift", 1):
			return ["lift", 2]
		return ["lift", 3] if blatt_t <= 0.0 else []
	return ["lift", 1] if f_t < 0.0 and l.y < 0.4 and fk.schaut(wo(LIFT + Vector3(0, 0.4, 0)), 3.6, 0.8) else []


func prompt(t: Array) -> String:
	return ["", "[E] Auf den Pilz steigen", "[E] In die Fundkiste greifen", "[E] Mit dem großen Blatt hinuntersegeln"][t[1]]


func use(t: Array) -> void:
	match int(t[1]):
		1:
			main.local_player.global_position = wo(platte.position + Vector3(0, 0.05, 0))
			main.play_sfx("boing", null, -4.0)
		2:
			will(2)
		3:
			blatt_nehmen()
			hopp(6.0, Vector3(6, 0, -9))


func probe() -> Array:
	var f := []
	main.local_player.global_position = wo(LIFT + Vector3(0, 0.1, 0))
	for i in 4:
		host(0.31)
	if f_t < 0.0 or x("n") != 1:
		f.append("pilzlift: fährt nicht los")
	f_t = 0.8 + FAHRT + 1.0
	_stellen()
	if absf(platte.position.y - BALKON.y) > 0.1:
		f.append("pilzlift: Balkon %.2f, Platte %.2f" % [BALKON.y, platte.position.y])
	main.local_player.global_position = wo(BALKON + Vector3(0, 0.1, 0))
	tat(1, 2)
	if fk.heute_n(1, "fern_pilzlift") != 1:
		f.append("pilzlift: Fundkiste leer")
	f_t = -1.0
	return f


func bilder() -> Array:
	return [["pilzlift", Vector3(4.0, 0, -13.0), Vector3(0, 0, 0), 0.45, func():
			f_t = 5.5
			gesagt = 2
			await get_tree().create_timer(0.8).timeout, 0.42],
		["pilzlift_oben", Vector3(0, 11.7, -4.4), BALKON, 0.45, func():
			f_t = 0.8 + FAHRT
			await get_tree().create_timer(0.8).timeout, -0.1]]
