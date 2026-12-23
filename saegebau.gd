extends Node
## Update 88 (Adrian: "die Kettensäge ... als großer Moment", Idee 1): die erste Kettensaege kauft man nicht,
## man baut sie selbst an der Saege-Werkbank in der Handwerker-Gasse zusammen. Vier Teile (Motor, Schwert,
## Kette, Harz-Sprit) mit Erz, Harz und Geld, fehlende Teile stehen als blauer Bauplan-Geist auf der Bank.
## Danach: [E] am Seilzug, dreimal ziehen. Zweimal stottert der Motor, beim dritten Mal heult er auf,
## die Saege springt in die Hand (Werkzeug-Stufe 36 = Kettensaege).

var main: Node
var headless := false

const Rauch := preload("res://rauch.gd")
const GLB := "res://models/saegebau.glb"  # art/saegebau.py
const LP := preload("res://lagerplan.gd")
const POS := Vector3(LP.PLAN.SaegeBank[0], 0, LP.PLAN.SaegeBank[1])
const REICH := 2.8
const STUFE := 35       # erste tool_level der Kettensaege (tool_tier 7 = 35 / 5)
const AB := 30          # Teile gibt es ab der Mond-Sichelaxt
const ZUEGE := 3
const TEILE := [
	{"k": "motor", "n": "Motor", "cost": {"eisen": 8, "kupfer": 4}},
	{"k": "schwert", "n": "Schwert", "cost": {"eisen": 10}},
	{"k": "kette", "n": "Kette", "cost": {"kupfer": 14, "bernstein": 1}},
	{"k": "sprit", "n": "Harz-Sprit", "cost": {"harz": 25, "bernstein": 1}},
]

var root: Node3D
var teile := {}          # k -> MeshInstance3D
var griff: Node3D
var seil: Node3D
var griff_0 := Vector3.ZERO
var geist: StandardMaterial3D
var zug := 0.0            # 0..1 Seilzug-Auslenkung (lokal fuer die Animation)
var laeuft := 0.0         # Sekunden, die der Motor noch heult
var motor_0 := Vector3.ZERO
var rauch: CPUParticles3D
var spaene: CPUParticles3D
var t := 0.0


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


func stand() -> Dictionary:
	return main.prog.get("saege", {})


func hat(k: String) -> bool:
	return (stand().get("teile", []) as Array).has(k)


func fertig() -> bool:
	return bool(stand().get("an", false)) or int(main.tool_level) >= STUFE


func naechstes() -> Dictionary:
	for d in TEILE:
		if not hat(d.k):
			return d
	return {}


func preis() -> float:
	return 90.0 * pow(1.62, STUFE - 1) * 0.3 * main.geld_s()  # vier Teile ~ 1,2 x eine normale Stufe, dazu Material


func kosten_text(cost: Dictionary) -> String:
	var t2 := []
	for k in cost:
		t2.append("%d %s" % [int(cost[k]), main.sache(k, int(cost[k]))])
	return ", ".join(t2)


# ---------------------------------------------------------------- Aufbau

func bauen() -> void:
	if headless:
		return
	root = Node3D.new()
	root.name = "SaegeBank"
	main.add_child(root)
	root.position = Vector3(POS.x, main._ground_y(POS, 0.0), POS.z)
	root.rotation.y = LP.dreh("SaegeBank")
	var bank := MeshInstance3D.new()
	bank.mesh = main.glb_mesh(GLB, "Bank")
	root.add_child(bank)
	main._box(Vector3(2.7, 1.0, 1.1), Vector3(0, 0.5, 0.05), Color.WHITE, root).get_child(1).visible = false
	geist = StandardMaterial3D.new()
	geist.albedo_color = Color(0.45, 0.78, 1.0, 0.3)
	geist.emission_enabled = true
	geist.emission = Color(0.25, 0.5, 0.9)
	geist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	geist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for d in TEILE:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, {"motor": "Motor", "schwert": "Schwert", "kette": "Kette", "sprit": "Sprit"}[d.k])
		root.add_child(mi)
		teile[d.k] = mi
	motor_0 = teile.motor.position
	griff = Node3D.new()
	griff.position = main.glb_pos(GLB, "Griff")
	griff_0 = griff.position
	root.add_child(griff)
	var gm := MeshInstance3D.new()
	gm.mesh = main.glb_mesh(GLB, "Griff")
	griff.add_child(gm)
	seil = Node3D.new()
	seil.position = main.glb_pos(GLB, "Seil")
	root.add_child(seil)
	var sm := MeshInstance3D.new()
	sm.mesh = main.glb_mesh(GLB, "Seil")
	seil.add_child(sm)
	seil.scale = Vector3(1, 1, 0.01)
	rauch = Rauch.neu(Color(0.55, 0.55, 0.58, 0.7), 18, 1.4, 0.8, 1.0, 0.08)
	rauch.position = Vector3(-0.7, 1.3, 0)
	rauch.emitting = false
	root.add_child(rauch)
	spaene = main._fire_emitter(Color(0.85, 0.65, 0.35, 0.9), 24, 0.6, 0.08, 1.5, 40.0)
	spaene.position = Vector3(0.85, 1.2, 0)
	spaene.emitting = false
	root.add_child(spaene)
	main._label("SÄGE-WERKBANK", Vector3(0, 3.3, 0.55), root, 44)
	zeigen()


## Teile: eingebaut = echt, fehlend = Bauplan-Geist
func zeigen() -> void:
	if root == null:
		return
	for d in TEILE:
		var mi: MeshInstance3D = teile[d.k]
		mi.material_override = null if (hat(d.k) or fertig()) else geist
	var alle := naechstes().is_empty() or fertig()
	griff.visible = alle
	seil.visible = alle


func _process(delta: float) -> void:
	if root == null or not main.in_game:
		return
	t += delta
	geist.albedo_color.a = 0.22 + 0.12 * sin(t * 3.0)
	zug = move_toward(zug, 0.0, delta * 2.4)
	var weg := ease(zug, 0.6) * 0.95
	griff.position = griff_0 + Vector3(0, -0.05 * weg, -weg)  # Griff kommt nach vorn (zum Spieler)
	seil.scale.z = maxf(0.01, weg)
	if laeuft > 0.0:
		laeuft -= delta
		var r := 0.012 if laeuft > 0.0 else 0.0
		var wack := Vector3(randf_range(-r, r), randf_range(-r, r), randf_range(-r, r))
		for k in ["motor", "schwert", "kette"]:
			teile[k].position = wack
		if laeuft <= 0.0:
			rauch.emitting = false
			spaene.emitting = false


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	if root and main._flat(pos).distance_to(main._flat(POS)) < REICH:
		return ["sbau"]
	return []


func prompt(_t: Array) -> String:
	if fertig():
		return "Säge-Werkbank: deine Kettensäge läuft!"
	if int(main.tool_level) < AB:
		return "Säge-Werkbank: Teile gibt es ab der Mond-Sichelaxt"
	var d := naechstes()
	if d.is_empty():
		if main.tool_ziel(int(main.tool_level)) < STUFE:  # erst Schleifen und Veredeln der Mond-Sichelaxt
			return "Alle Teile drin! Anwerfen geht, wenn die Mond-Sichelaxt veredelt ist"
		return "[E] Am Seil ziehen und anwerfen! (%d / %d)" % [int(stand().get("zug", 0)), ZUEGE]
	return "[E] %s einbauen: %s, %s Geld" % [d.n, kosten_text(d.cost), main.fmt(preis())]


func use(_t: Array) -> void:
	if fertig():
		return
	if naechstes().is_empty():
		req_zug.rpc_id(1)
	else:
		req_teil.rpc_id(1)


func _nah(s: int) -> bool:
	var p = main._player(s)
	return p != null and main._flat(p.global_position).distance_to(main._flat(POS)) <= REICH + 2.0


@rpc("any_peer", "call_local", "reliable")
func req_teil() -> void:
	if not multiplayer.is_server() or fertig():
		return
	var s: int = main._sender()
	var d := naechstes()
	if d.is_empty() or not _nah(s):
		return
	if int(main.tool_level) < AB:
		main._tell(s, "Erst die Mond-Sichelaxt in der Schmiede holen.")
		return
	var inv: Dictionary = main.inv.get(s, {})
	for k in d.cost:
		if int(inv.get(k, 0)) < int(d.cost[k]):
			main._tell(s, "Für den %s fehlt Material: %s" % [d.n, kosten_text(d.cost)])
			return
	if main.money < preis():
		main._tell(s, "Für den %s fehlen noch %s Geld." % [d.n, main.fmt(preis() - main.money)])
		return
	for k in d.cost:
		inv[k] = int(inv[k]) - int(d.cost[k])
	main._send_inv(s)
	main.money -= preis()
	var st := stand()
	var tl: Array = st.get("teile", [])
	tl.append(d.k)
	st["teile"] = tl
	main.prog["saege"] = st
	main._send_team(0, "%s hat den %s in die Kettensäge eingebaut! (%d / 4)" % [main._pname(s), d.n, tl.size()])
	teil_fx.rpc(d.k)


@rpc("authority", "call_local", "reliable")
func teil_fx(k: String) -> void:
	if root == null:
		return
	zeigen()
	var mi: MeshInstance3D = teile[k]
	mi.scale = Vector3.ONE * 1.25
	mi.create_tween().tween_property(mi, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK)
	main.play_sfx("klack", root.global_position, 0.0, 0.8)
	main.play_sfx("buy", null)
	main.chips(root.to_global(Vector3(0, 1.3, 0)), Color(0.9, 0.7, 0.3), 10)
	if naechstes().is_empty():
		main.notify_local("Die Kettensäge ist zusammengebaut! Jetzt am Seil ziehen: [E] an der Werkbank.")


@rpc("any_peer", "call_local", "reliable")
func req_zug() -> void:
	if not multiplayer.is_server() or fertig() or not naechstes().is_empty():
		return
	var s: int = main._sender()
	if not _nah(s):
		return
	if main.tool_ziel(int(main.tool_level)) < STUFE:
		main._tell(s, "Anwerfen geht erst, wenn die Mond-Sichelaxt am Amboss veredelt ist.")
		return
	if STUFE > main.up_cap():
		main._tell(s, "Das Werkzeug ist für diese Zone voll. In der nächsten Zone springt die Säge an!")
		return
	var st := stand()
	var n := int(st.get("zug", 0)) + 1
	st["zug"] = n
	main.prog["saege"] = st
	if n < ZUEGE:
		zug_fx.rpc(n, false, s)
		return
	var alt: float = main.tool_dmg()
	st["an"] = true
	main.tool_level = STUFE
	main._send_team(0, "%s hat die erste KETTENSÄGE angeworfen!" % main._pname(s))
	zug_fx.rpc(n, true, s)
	main.gh.probe.rpc_id(s, alt, str(main.TOOL_TIERS[main.tool_tier()].name), main.tool_level + 1)


@rpc("authority", "call_local", "reliable")
func zug_fx(n: int, an: bool, wer := 0) -> void:
	if root == null:
		return
	zug = 1.0
	main.play_sfx("saege_zug", root.global_position, 0.0, 1.0 + n * 0.05)
	if not an:
		main.play_sfx("saege_stotter", root.global_position, 0.0, 1.0)
		rauch.one_shot = true
		rauch.emitting = true
		rauch.restart()
		main.float_text(root.to_global(Vector3(-0.35, 1.6, 0)), "*putt ... putt*" if n == 1 else "*PUTT-PUTT ... pff*", Color(0.85, 0.85, 0.85), 56)
		return
	await get_tree().create_timer(0.25).timeout
	main.play_sfx("saege_heult", root.global_position, 3.0, 1.0)
	laeuft = 3.2
	rauch.one_shot = false
	rauch.emitting = true
	spaene.emitting = true
	main.float_text(root.to_global(Vector3(0, 1.9, 0)), "WRRRRRAAAAAM!", Color(1.0, 0.6, 0.15), 110)
	main._shake_near(root.global_position, 0.5, 25.0)
	if wer == main._my_id() and main.anfang.saege(root):  # Update 158: für den, der gezogen hat, die große Szene
		zeigen()
		return
	await get_tree().create_timer(1.6).timeout
	main.play_sfx("fanfare", null)
	main.confetti_at(root.to_global(Vector3(0, 2.0, 0)))
	main.show_banner("DIE KETTENSÄGE LÄUFT!", "Selbst gebaut. Ab jetzt wird gesägt statt gehackt.")
	zeigen()


# ---------------------------------------------------------------- Klaenge (aus main._build_sfx)

func klaenge(rate: int) -> void:
	var a := PackedFloat32Array()  # Seilzug: kurzes Ratschen
	a.resize(int(rate * 0.32))
	for i in a.size():
		var tt := float(i) / rate
		var tick := 1.0 if fmod(tt, 0.022) < 0.004 else 0.0
		a[i] = (randf() * 2.0 - 1.0) * tick * 0.6 * (1.0 - tt / 0.32)
	main.sfx["saege_zug"] = main._wav(a, rate)
	var b := PackedFloat32Array()  # Stottern: drei Zuendungen, die absterben
	b.resize(int(rate * 0.9))
	for i in b.size():
		var tt := float(i) / rate
		var v := 0.0
		for z in [0.05, 0.3, 0.62]:
			var d: float = tt - z
			if d >= 0.0 and d < 0.12:
				v += (sin(TAU * 62.0 * d) * 0.6 + (randf() * 2.0 - 1.0) * 0.5) * exp(-d * 28.0)
		b[i] = v * 0.7
	main.sfx["saege_stotter"] = main._wav(b, rate)
	var c := PackedFloat32Array()  # Aufheulen: Motor dreht hoch, Kette rasselt
	c.resize(int(rate * 3.2))
	var ph := 0.0
	for i in c.size():
		var tt := float(i) / rate
		var f := 55.0 + 95.0 * minf(1.0, tt / 0.5) + 18.0 * sin(tt * 7.0) - 40.0 * maxf(0.0, tt - 2.6) / 0.6
		ph += TAU * f / rate
		var sz := fmod(ph, TAU) / TAU * 2.0 - 1.0
		var env := minf(1.0, tt * 10.0) * minf(1.0, (3.2 - tt) * 2.5)
		c[i] = (sz * 0.45 + sin(ph * 2.0) * 0.2 + (randf() * 2.0 - 1.0) * 0.12) * env * 0.8
	main.sfx["saege_heult"] = main._wav(c, rate)
