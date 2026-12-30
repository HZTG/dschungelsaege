extends "res://wald216.gd"
## Update 216: Schatzkarten führen jetzt zu einem richtigen Schatz. Wer eine im Rucksack aufmacht, sieht einen gemalten Plan mit Wegen und rotem Kreuz.
## Am Kreuz im Wald gräbt man dreimal, dann springt eine Kiste heraus (Update 222: mit der Axt aufschlagen oder [E], aufhieb.gd). Manchmal war der Maulwurf schneller, manchmal liegt die nächste Karte darin.
## Der Plan steht groß da, wenn man die Karte öffnet, und klein, sobald man kurz stehen bleibt. Das Kreuz ist auch auf der Weltkarte.
## Host: prog.wald216.schatz {x0, z0: Dezimeter, h0: Stiche + 1 (0 = leer, STICHE + 1 = die Kiste steht da), r0: Drehung in Grad für Platz 0 bis 3, n: gefunden}. Aufruf: main._use_map -> neu(peer)

const PLAETZE := 4
const STICHE := 3
const FUND := [["truhe", 5], ["maulwurf", 3], ["karte", 3], ["konfetti", 2], ["gold", 2]]
const WF := preload("res://wegfrei.gd")
const TIEFE := ["Hier riecht es nach Schatz. Oder nach Socke.", "Da ist etwas Hartes! Oder jemand mit einem harten Kopf.", ""]

var kreuz := {}                # Platz -> {n, o}
var plan: Control
var gross_bis := 0.0
var still := 0.0
var takt := 0.0
var wege: Array = []           # gemerkte Weg-Stücke für den Plan
var wege_um := Vector3.INF


func aktiv(k: int) -> bool:
	return int(stand("schatz").get("h%d" % k, 0)) > 0


func kiste_da(k: int) -> bool:
	return int(stand("schatz").get("h%d" % k, 0)) > STICHE


func kiste_dreh(k: int) -> float:
	return deg_to_rad(int(stand("schatz").get("r%d" % k, 0)))


func ort_k(k: int) -> Vector3:
	var d := stand("schatz")
	return Vector3(int(d.get("x%d" % k, 0)) / 10.0, 0, int(d.get("z%d" % k, 0)) / 10.0)


## Host: Spieler peer hat eine Schatzkarte geöffnet. false = kein Platz gefunden, dann gilt die alte Karte (main._use_map)
func neu(peer: int) -> bool:
	var p = main._player(peer)
	if p == null:
		return false
	for k in PLAETZE:
		if aktiv(k):
			continue
		var von: Vector3 = p.global_position
		if main.zone_at(von) < 1 or main.cave_of(von) >= 0 or main._dist_c(von) < main.ZR[0] + 8.0:   # im Camp geöffnet: irgendwo in einer offenen Zone
			var z := randi_range(1, int(main.unlocked_zone))
			von = WF.auf_pfad(main, randi() % main.TRAILS, lerpf(main.ZR[z - 1], main.ZR[z], 0.5))
		var o := buehne(von, 35.0, 80.0, 1.3)
		if o == Vector3.INF:
			o = buehne(von, 12.0, 45.0, 1.3)
		if o == Vector3.INF:
			return false
		merke("schatz", "x%d" % k, int(o.x * 10.0))
		merke("schatz", "z%d" % k, int(o.z * 10.0))
		merke("schatz", "h%d" % k, 1)
		karte_auf.rpc_id(peer, k)
		main._tell(peer, "Auf der Karte ist ein rotes Kreuz. Geh hin und grab dreimal!")
		return true
	main._tell(peer, "Es warten schon vier Schätze auf euch. Grabt erst einen davon aus!")
	main._give(peer, "karte", 1)
	return true


@rpc("authority", "call_local", "reliable")
func karte_auf(_k: int) -> void:
	gross_bis = uhr + 9.0
	main.play_sfx("papier", null, 0.0)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	uhr += delta
	takt -= delta
	if takt <= 0.0:
		takt = 0.4
		_abgleich()
	for k in kreuz:
		kreuz[k].n.rotation.y = 0.12 * sin(uhr * 1.3 + k)
	if headless:
		return
	var lp = main.local_player
	still = still + delta if Vector2(lp.velocity.x, lp.velocity.z).length() < 0.4 else 0.0
	var k := naechster_schatz()
	var an: bool = k >= 0 and main.overlay_kind == "" and not main.build_mode and (uhr < gross_bis or still > 1.6) and main.zone_at(lp.global_position) >= 1 and main.cave_of(lp.global_position) < 0 and lp.ride_t < 0.0
	if an and plan == null:
		plan = Control.new()
		plan.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plan.draw.connect(_malen)
		main.ui_root.add_child(plan)
	if plan:
		plan.modulate.a = move_toward(plan.modulate.a if plan.visible else 0.0, 1.0 if an else 0.0, delta * 4.0)
		plan.visible = plan.modulate.a > 0.01
		if plan.visible and Engine.get_process_frames() % 6 == 0:
			plan.queue_redraw()


func naechster_schatz() -> int:
	var best := -1
	for k in PLAETZE:
		if aktiv(k) and (best < 0 or ich_ab(ort_k(k)) < ich_ab(ort_k(best))):
			best = k
	return best


## Der gemalte Plan: Wege, Bäume, Kreuz und ich. Immer Norden oben, das Kreuz in der Mitte
func _malen() -> void:
	var k := naechster_schatz()
	if k < 0:
		return
	var g := 230.0 if uhr < gross_bis else 170.0
	var r: Rect2 = Rect2(Vector2(main.ui_root.size.x * 0.5 - g * 0.5, 120), Vector2(g, g)) if uhr < gross_bis else Rect2(Vector2(295 if main.mobile else 18, main.ui_root.size.y * 0.5 - (104.0 if main.mobile else 60.0)), Vector2(g, g))
	var o := ort_k(k)
	var ich_: Vector3 = main.local_player.global_position
	var weit := clampf(ich_ab(o) * 1.25, 48.0, 110.0)
	var mass := g * 0.44 / weit
	var m := r.get_center()
	plan.draw_rect(r.grow(5), Color(0.36, 0.23, 0.12, 0.9))
	plan.draw_rect(r, Color(0.94, 0.86, 0.66))
	for e in 3:
		plan.draw_line(r.position + Vector2(0, g * (0.28 + 0.24 * e)), r.position + Vector2(g, g * (0.26 + 0.24 * e)), Color(0.8, 0.7, 0.5, 0.5), 2.0)
	if wege_um != o:
		wege_um = o
		wege = []
		var q0: float = main._dist_c(o)
		for t in main.TRAILS:
			var zug := []
			for s in 45:
				zug.append(WF.auf_pfad(main, t, maxf(main.ZR[0], q0 - 110.0 + s * 5.0)))
			wege.append(zug)
	var innen_ := r.grow(-4)
	for zug in wege:
		for s in zug.size() - 1:
			var a := m + Vector2(zug[s].x - o.x, zug[s].z - o.z) * mass
			var b := m + Vector2(zug[s + 1].x - o.x, zug[s + 1].z - o.z) * mass
			if innen_.has_point(a) and innen_.has_point(b):
				plan.draw_line(a, b, Color(0.62, 0.44, 0.26), 5.0)
	for d in 9:
		var w := d * 2.4
		var bp := m + Vector2(cos(w), sin(w)) * g * (0.2 + 0.025 * d)
		plan.draw_circle(bp, 5.0, Color(0.36, 0.55, 0.3))
		plan.draw_line(bp + Vector2(0, 4), bp + Vector2(0, 9), Color(0.45, 0.3, 0.18), 2.0)
	for s in [1.0, -1.0]:
		plan.draw_line(m + Vector2(-9, -9 * s), m + Vector2(9, 9 * s), Color(0.8, 0.16, 0.1), 5.0)
	var ip := m + (Vector2(ich_.x - o.x, ich_.z - o.z) * mass).limit_length(g * 0.45)
	var yaw: float = main.local_player.yaw
	var v := Vector2(-sin(yaw), -cos(yaw))
	var qv := Vector2(-v.y, v.x)
	plan.draw_colored_polygon(PackedVector2Array([ip + v * 11.0, ip - v * 6.0 + qv * 7.0, ip - v * 6.0 - qv * 7.0]), Color(0.16, 0.42, 0.85))
	var schrift: Font = plan.get_theme_default_font()
	plan.draw_string(schrift, r.position + Vector2(10, g - 10), main.tr("Noch %d Schritte") % int(ich_ab(o) * 1.3), HORIZONTAL_ALIGNMENT_LEFT, g - 16, 15, Color(0.35, 0.2, 0.1))


func _abgleich() -> void:
	for k in PLAETZE:
		var da: bool = aktiv(k) and not kiste_da(k) and ich_ab(ort_k(k)) < 90.0
		if da and not kreuz.has(k):
			var n := Node3D.new()
			main.add_child(n)
			n.position = ort_k(k)
			ding("KreuzHolz", n, Vector3(0, 0.02, 0), 1.25)
			var huepf := ding("Erdklumpen", n, Vector3(0.9, 0.1, 0.5), 1.4)
			huepf.rotation.y = k
			kreuz[k] = {"n": n}
		elif not da and kreuz.has(k):
			kreuz[k].n.queue_free()
			kreuz.erase(k)


func target(_p: Vector3) -> Array:
	for k in PLAETZE:
		if aktiv(k) and fk.schaut(ort_k(k) + Vector3(0, 0.3, 0), 3.2, 0.6):
			return ["schatz", k]
	return []


func prompt(t: Array) -> String:
	return "[E] Schatzkiste aufmachen" if kiste_da(int(t[1])) else "[E] Nach dem Schatz graben"


func use(t: Array) -> void:
	req_grab.rpc_id(1, int(t[1]))


@rpc("any_peer", "call_local", "reliable")
func req_grab(k: int) -> void:
	var s: int = main._sender()
	if k < 0 or k >= PLAETZE or not aktiv(k) or not darf(s, ort_k(k), 5.0, 350):
		return
	var h := int(stand("schatz")["h%d" % k])
	if h > STICHE:
		oeffnen(k, s)
		return
	var o := ort_k(k)
	if h == STICHE:  # die Kiste kommt heraus, das Schloss schaut zum Gräber
		var zu: Vector3 = main._player(s).global_position - o
		merke("schatz", "r%d" % k, int(rad_to_deg(atan2(-zu.x, -zu.z))))
	merke("schatz", "h%d" % k, h + 1)
	grab_fx.rpc(k, o, h)


## Host: Spieler s macht die Kiste auf, mit [E] oder mit der Axt (aufhieb.gd)
func oeffnen(k: int, s: int) -> void:
	if not kiste_da(k):
		return
	var o := ort_k(k)
	merke("schatz", "n", int(stand("schatz").get("n", 0)) + 1)
	var topf := []
	for f in FUND:
		for i in f[1]:
			topf.append(f[0])
	var was: String = topf.pick_random()
	var gabe: Array = {"truhe": [16.0, "honig", 2, "Eine Schatzkiste! Mit Honig. Der Pirat war wohl ein Bär."], "maulwurf": [8.0, "banane", 2, "Der Maulwurf war zuerst da. Er teilt aber."],
		"karte": [6.0, "karte", 1, "In der Kiste lag noch eine Karte. Es geht weiter!"], "konfetti": [8.0, "ente", 1, "Die Kiste ist explodiert. Vor Freude."], "gold": [12.0, "gold", 1, "Eine goldene Frucht! Sie hat jemand sehr gut versteckt."]}[was]
	fk.aufhieb.auf("k%d" % k, [["taler", 7], [gabe[1], gabe[2]]], s)
	merke("schatz", "h%d" % k, 0)
	auf_fx.rpc(o, was)
	var g: float = fk.preis(gabe[0])
	main.money += g
	main._give(s, gabe[1], gabe[2])
	main._send_team(0, "%s hat einen Schatz ausgegraben. +%s Geld" % [main._pname(s), main.fmt(g)])
	main._tell(s, gabe[3])


@rpc("authority", "call_local", "reliable")
func grab_fx(k: int, o: Vector3, h: int) -> void:
	if headless or ich_ab(o) > 60.0:
		return
	main.play_sfx("erde", o, 2.0, 0.9 + 0.1 * h)
	main.chips(o + Vector3(0, 0.3, 0), Color(0.36, 0.25, 0.16), 18)
	if h < STICHE:
		main.float_text(o + Vector3(0, 1.6, 0), main.tr(TIEFE[clampi(h - 1, 0, 1)]), Color(1, 0.93, 0.7), 46)
		return
	var grube := ding("Grube", main, o, 0.8)
	fort(grube, 20.0)
	fk.aufhieb.springt("k%d" % k)


## Was außer Beute noch in der Kiste steckte
@rpc("authority", "call_local", "reliable")
func auf_fx(o: Vector3, was: String) -> void:
	if headless or ich_ab(o) > 60.0:
		return
	if was == "konfetti":
		main.play_sfx("bumm", o, 2.0)
		for i in 4:
			main.confetti_at(o + Vector3(randf_range(-1, 1), 1.0 + i * 0.6, randf_range(-1, 1)))
	elif was == "maulwurf":
		var m := ding("Maulwurf", main, o + Vector3(0, 0.35, 0), 0.9)
		m.rotation.y = atan2(o.x - main.local_player.global_position.x, o.z - main.local_player.global_position.z)
		ding("PostMuetze", m, Vector3(0, 0.93, -0.1))
		plopp(m, 0.9)
		fort(m, 9.0)
		main.play_sfx("quiek", o, 0.0)
		main.float_text(o + Vector3(0, 2.8, 0), main.tr("Besetzt! Ach so, dein Schatz? Na gut. Halbe, halbe."), Color(1, 0.93, 0.7), 46)
	else:
		main.confetti_at(o + Vector3(0, 1.6, 0))


func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("wald216", {}).duplicate(true), main.money, main.inv.duplicate(true), main.local_player.global_position, main.unlocked_zone]
	main.prog["wald216"] = {}
	main.unlocked_zone = maxi(3, main.unlocked_zone)
	main.local_player.global_position = wegstelle() + Vector3(0, 0.3, 0)
	var los_: Vector3 = main.local_player.global_position
	for k in PLAETZE:
		if not neu(main._my_id()) or not aktiv(k):
			f.append("schatzkarte: Schatz %d fehlt" % k)
			continue
		main.local_player.global_position = ort_k(k) + Vector3(0, 0.3, 1.0)
		_abgleich()
		if not kreuz.has(k):
			f.append("schatzkarte: kein Kreuz")
		main.local_player.global_position = los_
	for k in PLAETZE:
		main.local_player.global_position = ort_k(k) + Vector3(0, 0.3, 1.0)
		for i in STICHE + 1:  # dreimal graben, einmal aufmachen
			if kiste_da(k) != (i == STICHE):
				f.append("schatzkarte: Kiste nach %d Stichen" % i)
			ms.clear()
			req_grab(k)
		if aktiv(k):
			f.append("schatzkarte: Schatz %d bleibt liegen" % k)
	_abgleich()
	if int(stand("schatz").get("n", 0)) != PLAETZE or not kreuz.is_empty():
		f.append("schatzkarte: %s" % [stand("schatz")])
	main.prog["wald216"] = alt[0]
	main.money = alt[1]
	main.inv = alt[2]
	main.local_player.global_position = alt[3]
	main.unlocked_zone = alt[4]
	return f


func posen() -> void:
	var hin := func(ab_: float):
		main.unlocked_zone = maxi(3, main.unlocked_zone)
		main.day_time = 0.45
		main.draussen.klima.force = "trocken"
		if not aktiv(0):
			main.local_player.global_position = wegstelle() + Vector3(0, 0.3, 0)
			neu(main._my_id())
		var o := ort_k(0)
		main._pose(o + Vector3(0, 0, ab_), o, -0.1)
		_abgleich()
	main.shot_posen.append(["schatz_plan", func():
		hin.call(14.0)
		gross_bis = uhr + 30.0
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["schatz_kreuz", func():
		hin.call(4.0)
		gross_bis = 0.0
		still = 5.0
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["schatz_maulwurf", func():
		hin.call(4.2)
		merke("schatz", "h0", STICHE + 1)
		grab_fx(0, ort_k(0), 3)
		await get_tree().create_timer(1.0).timeout
		fk.aufhieb.bruch("k0", [["taler", 7], ["banane", 2]], 1)
		auf_fx(ort_k(0), "maulwurf")
		await get_tree().create_timer(1.2).timeout])
