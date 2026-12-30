extends "res://spassort.gd"
## Runde 215 (Idee 48): ein Ufo holt die Affen ab. Einmal am Camp-Tag, bei Helligkeit, neben einem Spieler im Wald: Lichtstrahl an, fünf Affen mit Koffer
## schweben hinein, weg sind sie. Fünf Minuten lang klaut im ganzen Wald niemand Holz. Dann bringt es sie zurück, mit Haarreif und sehr schlechter Laune.
## Wer sich in den Strahl stellt, fliegt auch ("Falscher Affe!"). Wer alle fünf tröstet, bekommt vom Ufo ein Andenken, es steht beim Post-Schild im Camp.
## Der Host sagt nur, wann und wo (lage), der Rest läuft bei allen gleich nach uhr ab. prog.ufo = {t: Camp-Tag, n: Andenken}

const PLATZ := AABB(Vector3.ZERO, Vector3.ZERO)   # fliegt, belegt keinen Platz
const GL := "res://models/kuller216.glb"
const HOLT_S := 21.0
const WEG_S := 300.0
const BRINGT_S := 75.0
const HOCH := 13.0
const ANDENKEN := ["ein Stein vom Mars", "eine Schneekugel mit Weltall drin", "ein Wackel-Alien"]
const LOS := ["Urlaub! Tschüss, Holzfäller!", "Platz da, ich will ans Fenster!", "Hat jemand die Zahnbürste?", "Das ist bestimmt der Bus.", "Fünf Sterne! Ich sehe sie schon!"]
const MECKER := ["Fünf Minuten! Ich habe für zwei Wochen gepackt!", "Im Weltall gibt es KEINE Bananen. Nur graue Klötze.", "Und dann haben sie mir den Bauch vermessen. Dreimal!", "Ich saß neben Bobo. Die GANZE Zeit.", "Null Sterne. Null! Und draußen waren tausende."]
const TROST := ["Hmpf. Na gut. Du riechst wenigstens nach Wald.", "Danke. Drück mich noch mal.", "Hast du eine Banane? Egal. Danke.", "Ich fahre nie wieder weg. Bis morgen.", "Den Haarreif behalte ich aber."]

var phase := ""                # "", "holt", "weg", "bringt"
var uhr := 0.0
var pos := Vector3.ZERO
var gut: Array = []            # getröstete Affen
var ab_t := 420.0              # Host: so lange am Tag schon warten
var affen: Array = []
var schiff: Node3D
var strahl: MeshInstance3D
var alien: Node3D
var alien_l: Label3D
var versteckt := false
var gemeckert := 0
var flug := false              # ich war schon im Strahl


func offen() -> bool:
	return alle or main.unlocked_zone >= 2


## Runde 215, main._monkey_step: solange sie weg sind, tut kein Affe etwas
func alle_fort() -> bool:
	return phase == "weg" or phase == "holt" and uhr > 5.0 or phase == "bringt" and uhr < 6.0


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	uhr += delta
	if multiplayer.is_server():
		_host(delta)
	if alle_fort() != versteckt:
		versteckt = alle_fort()
		for m in main.monkeys:
			m.node.visible = not versteckt
			m.node.collision_layer = 0 if versteckt else 2
	if headless:
		return
	var nah: bool = phase in ["holt", "bringt"] and main.local_player.global_position.distance_to(pos) < 170.0
	if nah and node == null:
		_bauen()
	elif not nah and node:
		_abbauen()
	if node:
		_bild(delta)


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	match phase:
		"":
			if not offen() or int(main.prog.get("ufo", {}).get("t", -1)) == main.draussen.klima.tage() or main.is_night() or main.world_event != "":
				return
			ab_t -= delta
			if ab_t <= 0.0:
				ab_t = 10.0
				start()
		"holt":
			if uhr > HOLT_S:
				lage.rpc("weg", pos, [], 0.0)
				main._send_team(0, "Alle Affen sind weg! Fünf Minuten lang klaut euch niemand Holz.")
		"weg":
			if uhr > WEG_S:
				var o := _platz()
				if o == Vector3.INF and uhr < WEG_S + 240.0:
					return
				lage.rpc("bringt", o if o != Vector3.INF else pos, [], 0.0)
				main._send_team(0, "Das Ufo bringt die Affen zurück. Sie sehen nicht erholt aus.")
		"bringt":
			if uhr > BRINGT_S or gut.size() == 5 and uhr > 14.0 and uhr < BRINGT_S - 8.0:
				if uhr < BRINGT_S - 8.0:
					lage.rpc("bringt", pos, gut, BRINGT_S - 8.0)
				else:
					lage.rpc("", pos, [], 0.0)


func start() -> bool:
	print("VORHER ", snappedf(float(main.prog.get("spielzeit", 0.0)) / 60.0, 0.1), " ufo ", 0)
	var o := _platz()
	if phase != "" or o == Vector3.INF:
		return false
	ab_t = 420.0
	main.prog["ufo"] = {"t": main.draussen.klima.tage(), "n": int(main.prog.get("ufo", {}).get("n", 0))}
	main.sync_prog.rpc(main.prog)
	lage.rpc("holt", o, [], 0.0)
	main._send_team(0, "Was ist das für ein Licht am Himmel?")
	return true


## Neben irgendwem im Wald, dort wo am wenigsten Bäume stehen
func _platz() -> Vector3:
	var best := Vector3.INF
	var wenig := 999
	for p in main.players_node.get_children():
		var q: Vector3 = main._flat(p.global_position)
		if main.cave_of(p.global_position) >= 0 or absf(p.global_position.y) > 6.0 or main._dist_c(q) > main.ZR[main.ZR.size() - 1] or fk.kullertal.innen(p.global_position) or fk.wintertal.innen(p.global_position):
			continue
		for i in 20:
			var o := q + Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (11.0 + i * 0.4)
			if main._dist_c(o) < main.ZR[0] + 4.0 or main.draussen.frei_halten(o):
				continue
			var n: int = Array(main._trees_near(o, 5.5)).size()
			if n < wenig:
				wenig = n
				best = o
	return best


@rpc("authority", "call_local", "reliable")
func lage(ph: String, o: Vector3, g: Array, seit: float) -> void:
	if ph != phase:
		gemeckert = 0
		flug = false
		if node:
			_abbauen()
	phase = ph
	pos = o
	gut = g
	uhr = seit


func fuer_neue(id: int) -> void:
	if phase != "":
		lage.rpc_id(id, phase, pos, gut, uhr)


@rpc("any_peer", "call_local", "reliable")
func req_trost(i: int) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or phase != "bringt" or uhr < 8.0 or i < 0 or i > 4 or i in gut or p == null or p.global_position.distance_to(pos) > 12.0:
		return
	gut = gut + [i]
	trost_fx.rpc(i, gut)
	if gut.size() == 5:
		var n: int = int(main.prog.get("ufo", {}).get("n", 0))
		main.prog["ufo"]["n"] = n + 1
		main.sync_prog.rpc(main.prog)
		var g: float = fk.preis(4.0)
		main.money += g
		main._send_team(0, tr("Alle Affen sind getröstet! Das Ufo schenkt euch %s.") % tr(ANDENKEN[n % 3]) + "  +" + main.fmt(g))


@rpc("authority", "call_local", "reliable")
func trost_fx(i: int, g: Array) -> void:
	gut = g
	if node and i < affen.size():
		sagt(affen[i], 1.7, tr(TROST[i]), 5.0)
		main.play_sfx("herz", affen[i].n.global_position, -3.0)
		main.play_sfx("br_affe", affen[i].n.global_position, -6.0, 1.3)


# ---------------------------------------------------------------- Bild

func _teil(n: String, p: Vector3, e: Node3D, gr := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GL, n)
	mi.material_override = main.zonen.blick_stoff
	mi.position = p
	mi.scale = Vector3.ONE * gr
	e.add_child(mi)
	return mi


func _bauen() -> void:
	node = Node3D.new()
	main.add_child(node)
	node.global_position = pos
	schiff = Node3D.new()
	node.add_child(schiff)
	_teil("UfRumpf", Vector3.ZERO, schiff, 1.5)
	_teil("UfLichter", Vector3.ZERO, schiff, 1.5).name = "Lichter"
	alien = Node3D.new()
	schiff.add_child(alien)
	_teil("UfAlien", Vector3(0, 1.2, 0), alien, 1.5)
	var c := CylinderMesh.new()
	c.top_radius = 1.6
	c.bottom_radius = 3.4
	c.height = 1.0
	c.radial_segments = 20
	c.cap_top = false
	c.cap_bottom = false
	strahl = MeshInstance3D.new()
	strahl.mesh = c
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.albedo_color = Color(0.6, 1.0, 0.75, 0.24)
	strahl.material_override = s
	strahl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(strahl)
	alien_l = fk.blase(schiff, 4.6)
	affen = []
	for i in 5:
		var f: Dictionary = FIG.bauen(main, node, "affe", Vector3.ZERO, 0.0)
		if phase == "holt":
			_teil("UfKoffer", Vector3(0.45, 0.0, -0.1), f.n)
		else:
			_teil("UfHaarreif", Vector3(0, 0.12, 0), f.kopf, 1.2)
		affen.append(f)


func _abbauen() -> void:
	node.queue_free()
	node = null
	affen = []


func _bild(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var holt := phase == "holt"
	# Flug: von schräg oben herein, am Ende zack weg
	var an := smoothstep(0.0, 4.0, uhr)
	var fort := smoothstep(HOLT_S - 2.6, HOLT_S - 0.4, uhr) if holt else smoothstep(9.0, 11.5, uhr)
	schiff.position = Vector3(60.0 * (1.0 - an) - 90.0 * fort * fort, HOCH + 45.0 * (1.0 - an) + 60.0 * fort * fort + 0.35 * sin(t * 1.9), 30.0 * (1.0 - an))
	schiff.rotation = Vector3(0.06 * sin(t * 1.3), 0, 0.25 * (1.0 - an) - 0.4 * fort)
	schiff.get_node("Lichter").rotation.y = t * 2.5
	schiff.visible = fort < 1.0
	if uhr < 4.0 and fmod(uhr, 0.9) < delta:
		main.play_sfx("ei_mond", node.to_global(schiff.position), -4.0, 1.0 + uhr * 0.1)
	var strahl_an := smoothstep(4.0, 5.0, uhr) * (1.0 - smoothstep(HOLT_S - 4.0, HOLT_S - 3.2, uhr) if holt else 1.0 - smoothstep(8.0, 8.8, uhr))
	strahl.visible = strahl_an > 0.01
	strahl.scale = Vector3(strahl_an, HOCH, strahl_an)
	strahl.position = Vector3(0, HOCH * 0.5, 0)
	strahl.rotation.y = t
	alien.rotation.y = 0.6 * sin(t * 1.1) + 0.6
	var satz := ""
	if holt:
		satz = tr("Taxi für alle Affen?") if uhr < 11.0 else tr("Bitte anschnallen!")
	elif uhr < 9.0:
		satz = tr("Nehmt sie zurück. BITTE.")
	alien_l.text = satz
	alien_l.visible = satz != "" and uhr > 3.0 and fort < 0.1
	for i in 5:
		_affe(i, t)
	# Wer im Strahl steht, fliegt mit
	var ich: Vector3 = node.to_local(main.local_player.global_position)
	if strahl_an > 0.6 and Vector2(ich.x, ich.z).length() < 2.8 and ich.y < 3.0 and not flug and main.local_player.ride_t < 0.0 and main.local_player._playing():
		flug = true
		main.local_player.velocity.y = 19.0
		main.play_sfx("huiii", null, -3.0)
		alien_l.text = tr("Falscher Affe!")
		main.float_text(node.to_global(Vector3(0, 9.0, 0)), tr("Falscher Affe!"), Color(0.7, 1.0, 0.8), 90)


func _affe(i: int, t: float) -> void:
	var f: Dictionary = affen[i]
	var w := i * TAU / 5.0
	var lauf := 0.0
	if phase == "holt":
		var los_ := 4.6 + i * 2.3
		var u := clampf((uhr - los_ + 3.4) / 3.4, 0.0, 1.0)
		var r := lerpf(11.0, 0.6, u)
		var hoch := smoothstep(0.0, 1.0, (uhr - los_) / 2.0)
		f.n.position = Vector3(cos(w) * r, hoch * (HOCH - 0.5), sin(w) * r)
		f.n.rotation = Vector3(0, atan2(-cos(w), -sin(w)) + hoch * 7.0, 0)
		f.n.scale = Vector3.ONE * (1.0 - 0.6 * hoch)
		f.n.visible = uhr > 1.5 and hoch < 1.0
		lauf = sin(t * 16.0 + i) * (1.0 - hoch)
		f.arm_l.rotation.x = 2.8 if hoch > 0.0 else -lauf
		if uhr > los_ - 0.4 and gemeckert <= i:
			gemeckert = i + 1
			sagt(f, 1.8, tr(LOS[i]), 2.4)
			main.play_sfx("wusch", f.n.global_position, -4.0, 1.4)
	else:
		var los_ := 4.8 + i * 0.6
		var fall := clampf((uhr - los_) / 0.8, 0.0, 1.0)
		var heim := smoothstep(BRINGT_S - 6.0, BRINGT_S, uhr)
		var r := 3.2 + heim * 16.0
		f.n.visible = uhr > los_ and heim < 1.0
		f.n.position = Vector3(cos(w) * r, (HOCH - 1.0) * (1.0 - fall * fall), sin(w) * r)
		f.n.rotation = Vector3(0, atan2(cos(w), sin(w)) + PI, 0)
		if fall >= 1.0 and gemeckert <= i:
			gemeckert = i + 1
			main.play_sfx("boing", f.n.global_position, -3.0, 0.8 + i * 0.1)
			main.chips(f.n.global_position, Color(0.55, 0.45, 0.3), 8)
			sagt(f, 1.8, tr(MECKER[i]), 9.0)
		var froh := i in gut
		var stampf := maxf(0.0, sin(t * 7.0 + i * 1.7)) if not froh and fmod(t + i, 4.0) < 1.4 else 0.0
		f.k.position.y = 0.12 * absf(sin(t * 6.0 + i)) if froh else 0.05 * stampf
		f.kopf.rotation.y = 0.0 if froh else 0.4 * sin(t * 6.0 + i) * float(fmod(t + i * 1.3, 5.0) < 1.6)
		f.arm_l.rotation.x = 2.6 if froh else 0.9
		f.arm_r.rotation.x = 2.6 if froh else 0.9
		if uhr > 16.0 and not froh and fmod(uhr + i * 3.0, 15.0) < get_process_delta_time():
			sagt(f, 1.8, tr(MECKER[i]), 5.0)
		lauf = sin(t * 16.0 + i) * float(heim > 0.0)
	f.bein_l.rotation.x = lauf * 0.8
	f.bein_r.rotation.x = -lauf * 0.8


# ---------------------------------------------------------------- Benutzen und Prüfen

func target(_p: Vector3) -> Array:
	if node == null or phase != "bringt" or uhr < 8.0 or uhr > BRINGT_S - 7.0:
		return []
	for i in affen.size():
		if not i in gut and fk.schaut(affen[i].n.global_position + Vector3(0, 0.9, 0), 3.6, 0.8):
			return ["trost", i]
	return []


func prompt(_t: Array) -> String:
	return "[E] Den genervten Affen trösten (%d von 5)" % gut.size()


func use(t: Array) -> void:
	req_trost.rpc_id(1, t[1])


func selbsttest() -> Array:
	var f := []
	var alt := [phase, uhr, pos, gut, main.local_player.global_position, main.prog.get("ufo"), main.money]
	main.local_player.global_position = main._at_q(0.7, main.ZR[1] * 0.8) + Vector3(0, 0.3, 0)
	var o := _platz()
	if o == Vector3.INF:
		f.append("ufo: findet keinen Platz")
	phase = "weg"
	_process(0.0)
	if main.monkeys.any(func(m): return m.node.visible):
		f.append("ufo: Affen sind noch da")
	main.prog["ufo"] = {"t": 0, "n": 0}
	phase = "bringt"
	uhr = 9.0
	pos = main._flat(main.local_player.global_position)
	gut = []
	for i in 5:
		req_trost(i)
	if int(main.prog.ufo.n) != 1:
		f.append("ufo: kein Andenken")
	_process(0.0)
	if not main.monkeys.any(func(m): return m.node.visible):
		f.append("ufo: Affen kommen nicht zurück")
	phase = alt[0]
	uhr = alt[1]
	pos = alt[2]
	gut = alt[3]
	main.local_player.global_position = alt[4]
	main.prog.erase("ufo")
	if alt[5] != null:
		main.prog["ufo"] = alt[5]
	main.money = alt[6]
	if node:
		_abbauen()
	return f


func posen() -> void:
	for b in [["ufo_holt", "holt", 8.6], ["ufo_bringt", "bringt", 7.4], ["ufo_mecker", "bringt", 30.0]]:
		main.shot_posen.append([b[0], func():
			main.unlocked_zone = maxi(main.unlocked_zone, 3)
			main.day_time = 0.42
			main.world_event = ""
			main.draussen.klima.force = "trocken"
			var q: Vector3 = main._flat(main._at_q(main.trail_angle(1, main.ZR[1] * 0.7), main.ZR[1] * 0.7))
			main._pose(q, q + Vector3(0, 0, -9), 0.0)
			await get_tree().create_timer(1.0).timeout
			lage(b[1], main._flat(_platz()), [], b[2])
			var r: Vector3 = (main._flat(q) - pos).normalized()
			main._pose(pos + r * (14.0 if b[1] == "holt" else 9.0), pos, 0.22 if b[2] < 20.0 else 0.0)
			await get_tree().create_timer(0.7).timeout])
