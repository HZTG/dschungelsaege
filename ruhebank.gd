extends "res://einfallort.gd"
## Update 168 (w_24) Ruhe-Bank am Angelteich: drei Sachen zum Abschalten, immer eine Taste, ohne Punkte, ohne Zeit, ohne Belohnung.
## - Steine flitschen: halten, loslassen. - Boote falten: viermal, dann schwimmt es mit Kerze auf dem Teich. - Schnitzen: acht Schnitte, die Figur
##   kommt aufs Brett über der Bank und bleibt da. Daten: prog.ruhe {fig: [Nummer der Figur]}

const PLATZ := AABB(Vector3(-1.8, 0, -0.75), Vector3(3.6, 1.9, 1.25))
const RINGE := [40.0]
const TEICH_R := 3.4
const BOOTE_MAX := 8
const FIG_MAX := 6
const SCHNITTE := 8
const FIGUREN := ["einen Bären", "eine Ente", "einen Affen", "einen Zwerg", "einen Fisch"]
const TISCH := Vector3(-0.55, 0.62, -0.05)

var tut := ""                    # "", "stein", "boot", "schnitz"
var halt_an := false
var kraft := 0.0
var schritt := 0
var figur := 0
var start := Vector3.ZERO
var ding: Node3D
var boote: Array = []            # [{n, w, r, v}]
var regal: Array = []
var regal_key := ""
var pruef := 0.0
var sperre := {}


func _init() -> void:
	_init_name("ruhebank")


func bauen() -> void:
	node = Node3D.new()
	node.name = "RuheBank"
	main.add_child(node)
	modell("RuheBank")
	fk.kollision(node, [[Vector3(2.4, 0.6, 0.6), Vector3(0, 0.3, 0)], [Vector3(2.4, 1.5, 0.12), Vector3(0, 0.75, 0.3)]])
	fk.verstecken(self)


func teich() -> Vector3:
	return main._flat(main.station_pos.get("teich", LP.ort("teich")))


func _process(delta: float) -> void:
	if not ort_da() or headless or main.local_player == null:
		return
	if tut != "" and main.local_player.global_position.distance_to(start) > 2.2:
		_schluss()
	if main._flat(main.local_player.global_position).distance_to(node.position) > 45.0:
		return
	pruef -= delta
	if pruef <= 0.0:
		pruef = 1.0
		_regal()
	var u := Time.get_ticks_msec() * 0.001
	var m := teich()
	for b in boote:
		b.w += delta * b.v
		b.n.position = m + Vector3(cos(b.w) * b.r, 0.2 + sin(u * 1.7 + b.r * 5.0) * 0.02, sin(b.w) * b.r)
		b.n.rotation = Vector3(sin(u * 1.3 + b.r) * 0.06, -b.w, sin(u * 1.9 + b.r) * 0.08)
	if tut == "":
		return
	if halt_an and tut == "stein":
		kraft = pingpong(kraft + delta * 0.9, 1.0) if kraft < 0.99 else 1.0
	var p = main.local_player
	if tut == "schnitz" and ding:
		p.arm_r.rotation.x = 1.2 + sin(u * 3.0) * 0.1
	schau_zeigen(true, 620.0, 96.0)


func _regal() -> void:
	var l: Array = main.prog.get("ruhe", {}).get("fig", [])
	if str(l) == regal_key:
		return
	regal_key = str(l)
	for n in regal:
		n.queue_free()
	regal.clear()
	for i in l.size():
		var n := modell("Schnitz%d" % clampi(int(l[i]), 0, 4), Vector3(-0.95 + i * 0.38, 1.485, 0.33))
		n.rotation.y = (i % 3 - 1) * 0.3
		regal.append(n)


# ---------------------------------------------------------------- Eine Taste

func taste() -> String:
	return {"stein": "Werfen (halten)", "boot": "Falten", "schnitz": "Schnitzen"}.get(tut, "")


func druck(an: bool) -> void:
	match tut:
		"stein":
			if an:
				kraft = 0.0
				halt_an = true
			elif halt_an:
				halt_an = false
				var p = main.local_player
				req_stein.rpc_id(1, p.global_position + Vector3(0, 1.0, 0), kraft)
				p.swing = 1.0
		"boot", "schnitz":
			if an:
				_arbeit()


func _arbeit() -> void:
	if ding and ding.has_meta("zu"):
		return
	schritt += 1
	var w := wo(TISCH)
	if tut == "boot":
		main.play_sfx("raschel", w, -4.0, 0.9 + schritt * 0.12)
		if schritt < 4:
			_ding("Falt%d" % schritt, 1.6)
			return
		_ding("PapierBoot", 1.5)
		ding.set_meta("zu", true)
		await get_tree().create_timer(0.9).timeout
		if tut == "boot":
			req_boot.rpc_id(1)
			_neu()
		return
	main.play_sfx("ritsch" if schritt % 2 else "holzblock", w, -9.0, 1.2 + randf() * 0.4)
	main.chips(w + Vector3(0, 0.25, 0), Color(0.9, 0.74, 0.5), 5)
	if schritt < SCHNITTE:
		var k: float = float(schritt) / SCHNITTE
		if schritt == SCHNITTE / 2:
			_ding("Schnitz%d" % figur, 1.7)
		ding.scale = Vector3.ONE * (1.6 - 0.25 * k)
		ding.rotation.y += 0.7
		return
	ding.set_meta("zu", true)
	main.play_sfx("perfekt", w, -8.0)
	main.notify_local(tr("Du hast %s geschnitzt. Die Figur steht jetzt auf dem Brett über der Bank.") % tr(FIGUREN[figur]))
	req_figur.rpc_id(1, figur)
	await get_tree().create_timer(1.6).timeout
	if tut == "schnitz":
		_neu()


func _ding(nm: String, gr: float) -> void:
	if ding:
		ding.queue_free()
	ding = null
	if nm != "":
		ding = modell(nm, TISCH, node, gr)


func _neu() -> void:
	schritt = 0
	figur = randi() % FIGUREN.size()
	_ding({"boot": "Falt0", "schnitz": "SchnitzRoh"}.get(tut, ""), 1.6)


func _schluss() -> void:
	tut = ""
	halt_an = false
	_ding("", 1.0)
	schau_zeigen(false)


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var t: String = {"stein": "Halten, dann loslassen. Der Stein hüpft übers Wasser.", "boot": "Falte das Papier. Viermal, ganz in Ruhe.", "schnitz": "Schnitz Stück für Stück. Es eilt nicht."}[tut]
	schrift(c, tr(t), Vector2(0, 34), 20, Color(1, 0.95, 0.84), g.x, HORIZONTAL_ALIGNMENT_CENTER)
	if tut == "stein":
		var r := Rect2(g.x * 0.25, 52, g.x * 0.5, 16)
		c.draw_rect(r, Color(0, 0, 0, 0.4))
		c.draw_rect(Rect2(r.position, Vector2(r.size.x * kraft, r.size.y)), Color(0.55, 0.8, 0.95))
	else:
		var n: int = 4 if tut == "boot" else SCHNITTE
		for i in n:
			c.draw_circle(Vector2(g.x * 0.5 + (i - (n - 1) * 0.5) * 26.0, 60), 8.0, Color(1, 0.84, 0.35) if i < schritt else Color(0, 0, 0, 0.4))
	schrift(c, tr("Weggehen: aufhören"), Vector2(0, 88), 14, Color(1, 0.95, 0.84, 0.7), g.x, HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- Netz

## Host: darf dieser Spieler gerade? (nah dran, nicht im Dauerfeuer)
func _darf(s: int, ms: int) -> bool:
	if not multiplayer.is_server() or not offen() or not spieler_nah(s, 7.0) or Time.get_ticks_msec() < int(sperre.get(s, 0)):
		return false
	sperre[s] = Time.get_ticks_msec() + ms
	return true


@rpc("any_peer", "call_local", "reliable")
func req_stein(von: Vector3, k: float) -> void:
	var s: int = main._sender()
	if von.is_finite() and is_finite(k) and _darf(s, 350) and main._player(s).global_position.distance_to(von) < 4.0:
		stein_fx.rpc(von, huepfer(clampf(k, 0.0, 1.0)), randf_range(-0.35, 0.35))


## Je besser der Schwung, desto öfter hüpft er. Manchmal platscht er einfach
static func huepfer(k: float) -> int:
	return clampi(roundi(k * 7.0 + randf_range(-1.0, 1.4)), 0, 8)


@rpc("authority", "call_local", "reliable")
func stein_fx(von: Vector3, n: int, quer: float) -> void:
	if headless:
		return
	var st := modell("FlachStein", Vector3.ZERO, main)
	var m := teich()
	var d := main._flat(m - von).normalized().rotated(Vector3.UP, quer) as Vector3
	var a: Vector3 = main._flat(von) + d * maxf(0.5, main._flat(von).distance_to(m) - TEICH_R + 0.5) + Vector3(0, 0.18, 0)
	st.create_tween().tween_property(st, "rotation:y", 40.0, 4.0)
	main.play_sfx("wusch", von, -14.0, 1.5)
	_hopp(st, von, a, 0, n, d)


func _hopp(st: Node3D, von: Vector3, nach: Vector3, i: int, n: int, d: Vector3) -> void:
	bogen(st, von, nach, 0.15 if i == 0 else maxf(0.12, 0.5 - i * 0.05), 0.32 if i == 0 else maxf(0.13, 0.3 - i * 0.02), func():
		main.chips(nach + Vector3(0, 0.1, 0), Color(0.75, 0.92, 0.98), 6)
		if i < n:
			main.play_sfx("spritz", nach, -8.0, 1.1 + i * 0.09)
			var w: Vector3 = nach + d * maxf(0.35, 1.0 - i * 0.09)
			_hopp(st, nach, w if main._flat(w).distance_to(teich()) < TEICH_R else nach + d * 0.12, i + 1, n, d)
		else:
			main.play_sfx("plumps", nach, -8.0, 1.2)
			if n >= 3:
				var b := fk.blase(main, 0.0) as Label3D
				b.position = nach + Vector3(0, 0.9, 0)
				b.text = tr("%d Hüpfer!") % n
				b.visible = true
				wegwerfen(b, 1.8)
			st.queue_free())


@rpc("any_peer", "call_local", "reliable")
func req_boot() -> void:
	if _darf(main._sender(), 1500):
		boot_fx.rpc(randf() * TAU, randf_range(1.0, 2.7))


@rpc("authority", "call_local", "reliable")
func boot_fx(w: float, r: float) -> void:
	if headless:
		return
	if boote.size() >= BOOTE_MAX:
		boote.pop_front().n.queue_free()
	var n := modell("PapierBoot", Vector3.ZERO, main, 1.7)
	boote.append({"n": n, "w": w, "r": r, "v": randf_range(0.03, 0.08) * (1.0 if randf() < 0.5 else -1.0)})
	main.play_sfx("spritz", teich(), -10.0, 0.9)


@rpc("any_peer", "call_local", "reliable")
func req_figur(i: int) -> void:
	if i < 0 or i >= FIGUREN.size() or not _darf(main._sender(), 1500):
		return
	var d: Dictionary = main.prog.get_or_add("ruhe", {"fig": []})
	var l: Array = d.get_or_add("fig", [])
	l.append(i)
	if l.size() > FIG_MAX:
		l.pop_front()
	main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Ziel und Fenster

func target(_p: Vector3) -> Array:
	return ["bank"] if node and node.visible and tut == "" and fk.schaut(wo(Vector3(0, 0.8, 0)), 3.4, 0.72) else []


func prompt(_t: Array) -> String:
	return "[E] Etwas in Ruhe machen"


func use(_t: Array) -> void:
	fk.oeffnen(self, wo(Vector3(0, 0.8, 0)))


func anfangen(was: String) -> void:
	main.open_overlay("")
	tut = was
	kraft = 0.0
	start = main.local_player.global_position
	var z: Vector3 = teich() if was == "stein" else node.position  # Blick aufs Wasser oder aufs Papier
	var d: Vector3 = z - start
	main.local_player.yaw = atan2(-d.x, -d.z)
	_neu()


func fill() -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "RUHE-BANK"
	var body: VBoxContainer = main.overlay_body
	g.hinweis(body, "Hier gibt es nichts zu gewinnen. Nur Wasser, Holz und Papier.")
	for a in [["stein", "Steine flitschen", "Lass flache Steine übers Wasser hüpfen."], ["boot", "Boote falten", "Falte ein Boot aus Papier und setz es mit einer Kerze auf den Teich."], ["schnitz", "Holz schnitzen", "Schnitz eine kleine Figur für das Brett über der Bank."]]:
		g.kachel(body, {"stein": "st_teich", "boot": "item_seite", "schnitz": "t_krit"}[a[0]], g.GOLD, a[1], a[2], [["Los", true, anfangen.bind(a[0])]], "card", -1, true)


func selbsttest() -> Array:
	var f := []
	var n := 0
	for i in 200:
		n += int(huepfer(1.0) > huepfer(0.1))
	if n < 190:
		f.append("ruhebank Hüpfer")
	var alt = main.prog.get("ruhe")
	main.prog.erase("ruhe")
	var p = main.local_player
	if p and node and node.visible:
		var o: Vector3 = p.global_position
		p.global_position = node.position + Vector3(0, 0, 1)
		for i in 8:
			sperre.clear()
			req_figur(i % 5)
		if main.prog.get("ruhe", {}).get("fig", []).size() != FIG_MAX:
			f.append("ruhebank Regal")
		p.global_position = o
	if alt == null:
		main.prog.erase("ruhe")
	else:
		main.prog["ruhe"] = alt
	return f


func posen() -> void:
	main.shot_posen.append(["ruhebank", func():
		main.day_time = 0.72
		main.prog["ruhe"] = {"fig": [0, 1, 2, 3, 4]}
		regal_key = ""
		for i in 4:
			boot_fx(i * 1.6 + 2.6, 1.2 + i * 0.4)
		main._pose(wo(Vector3(2.2, 0, 2.9)), wo(Vector3(-0.6, 0.6, 0)), -0.2)
		tut = "schnitz"
		start = main.local_player.global_position
		_ding("Schnitz2", 1.5)
		schritt = 5
		await get_tree().create_timer(1.3).timeout
		_schluss()])
