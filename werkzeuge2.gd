extends Node
## Update 84 "Werkzeuge 2": Werkzeug-Wand an der Schmiede (Spitzhacke + Zwei-Mann-Saege in der Welt kaufen),
## Versteinerter Wald (Steinbaeume auf den Lichtungen, nur mit Spitzhacke, geben Erz und manchmal Juwelen),
## Spitzhacke wechselt von allein in die Hand (Steinbaum, Erzader: +50 % Schaden auf Erz),
## Zwei-Mann-Saege an dicken Baeumen: im Takt ziehen, ein Freund oder ein Crew-Helfer packt am anderen Ende an.

var main: Node
var headless := false

const GLB := "res://models/werkzeuge2.glb"  # art/werkzeuge2.py
const STEIN_ZONES := [3, 5, 7, 9, 11, 13, 15, 17, 19, 21, 23]
const STEIN_N := 3
const STEIN_R := 0.6
const STEIN_H := 3.4
const STEIN_RESPAWN := 600.0
const ZMS_MULT_FREUND := 2.0     # Update 113: zu zweit abwechselnd (je Zug)
const ZMS_MULT_HELFER := 1.3
const ZMS_MULT_ALLEIN := 0.8     # Update 113: allein geht es auch, aber zäh
const ZMS_TAKT_BONUS := 1.15     # Zug kam schön im Takt nach dem Partner
const ZMS_GUT := [250, 1400]     # ms nach dem Partner-Zug = im Takt
const ZMS_PARTNER_MS := 2500
const ZMS_TAKT := 0.55        # Sekunden pro Zug bei Kombo 0
const ZMS_FENSTER := 0.72     # |sin| ab dem ein Zug zaehlt (Rand der Leiste)

var gebaut := false
var steine: Array = []        # [{node, body, z, pos}]
var s_hp: Array = []          # Host: Rest-HP je Stein
var s_tot: Array = []         # alle: true = zerbrochen
var wand: Node3D
var wand_at := Vector3.INF
var wand_lbl: Array = []      # [Label3D spitz, Label3D zms]
var acc := 0.0
var modi := {}                # Spieler-Node -> "spitz" / "zms" / ""
var last_hit := {}            # Host: peer -> ms
# Zwei-Mann-Saege
var saegt := -1               # lokaler Baum-Index, -1 = aus
var phase := 0.0
var seite := 0                # an welchem Rand zuletzt gezogen
var kombo := 0
var hakt := 0.0
var bar: Control
var bar_txt := ""
var bar_flash := 0.0
var saegen := {}              # Update 113: Baum -> {node, t, h, a, b, dir, pos, ziel, last, ms} (EINE Säge je Baum)
var zuege := {}               # alle: Baum -> {peer: ms} (wer zuletzt gezogen hat)
var srv_zug := {}             # Host: peer -> [idx, ms]
var srv_baum := {}            # Host: Baum -> [letzter Zieher, ms]


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	process_priority = 60  # Update 113: Säge-Arme nach den Spieler-Animationen setzen


func hat(k: String) -> bool:
	return bool((main.prog.get("wz", {}) as Dictionary).get(k, false))


func preis(k: String) -> float:
	return main.zone_preis_fest(3 if k == "spitz" else 5) * 0.4


func ab_zone(k: String) -> int:
	return 3 if k == "spitz" else 5


# ---------------------------------------------------------------- Positionen

func hain(z: int) -> Vector3:
	var a := 2.1 * z + 2.4  # neben der Felsspalte, nicht drauf
	return main._flat(main.lichtung_pos(z)) + Vector3(sin(a), 0, cos(a)) * 13.0


func stein_pos(i: int) -> Vector3:
	var z: int = STEIN_ZONES[i / STEIN_N]
	var a := (i % STEIN_N) * TAU / STEIN_N + z
	return hain(z) + Vector3(sin(a), 0, cos(a)) * 2.6


func clear_spots() -> Array:
	var a := []
	for z in STEIN_ZONES:
		a.append([hain(z), 5.5])
	return a


func stein_zone(i: int) -> int:
	return STEIN_ZONES[i / STEIN_N]


func s_max(i: int) -> float:
	return main.zone_hp(stein_zone(i)) * 3.0


## main.boni_frisch: die Härte hat sich geändert (Laden, neue Runde)
func frisch() -> void:
	for i in s_hp.size():
		if not s_tot[i]:
			s_hp[i] = s_max(i)
			steine[i]["hp"] = s_hp[i]


func info(i: int) -> Dictionary:
	if i < 0 or i >= s_tot.size():
		return {}
	var z := stein_zone(i)
	var locked: bool = main.unlocked_zone < z
	var hp: float = s_hp[i] if main.multiplayer.is_server() and i < s_hp.size() else float(steine[i].get("hp", s_max(i)))
	return {"name": "Steinbaum", "pos": stein_pos(i), "r": STEIN_R, "h": STEIN_H, "hp": hp, "max": s_max(i), "alive": not s_tot[i],
		"locked": locked, "msg": "Diese Zone ist noch gesperrt." if locked else "",
		"hard": "" if hat("spitz") else "Zu hart für die Axt! Spitzhacke gibt es an der Werkzeug-Wand bei der Schmiede.",
		"color": Color(0.6, 0.62, 0.66)}


# ---------------------------------------------------------------- Aufbau

func _bau() -> void:
	gebaut = true
	var m: Mesh = main.glb_mesh(GLB, "Steinbaum")
	for i in STEIN_ZONES.size() * STEIN_N:
		var p := stein_pos(i)
		var n := MeshInstance3D.new()
		n.mesh = m
		var sc := 0.85 + 0.3 * fmod(i * 0.618, 1.0)
		n.transform = Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * sc), p)
		main.add_child(n)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = STEIN_R
		sh.height = STEIN_H
		cs.shape = sh
		cs.position.y = STEIN_H / 2.0
		body.add_child(cs)
		body.set_meta("stein_id", i)
		body.position = p
		main.add_child(body)
		steine.append({"node": n, "body": body, "hp": s_max(i)})
		s_hp.append(s_max(i))
		s_tot.append(false)
	for z in STEIN_ZONES:
		var lb: Label3D = main._label("Versteinerter Wald\nnur mit Spitzhacke", hain(z) + Vector3(0, 5.2, 0), main, 34)
		lb.visibility_range_end = 30.0
	wand = Node3D.new()
	main.add_child(wand)
	var wm := MeshInstance3D.new()
	wm.mesh = main.glb_mesh(GLB, "WerkzeugWand")
	wand.add_child(wm)
	for k in ["spitz", "zms"]:
		var t := MeshInstance3D.new()
		t.mesh = main.glb_mesh(GLB, "Spitzhacke" if k == "spitz" else "ZweiMannSaege")
		if k == "spitz":
			t.transform = Transform3D(Basis(Vector3.FORWARD, 0.25), Vector3(-0.85, 0.75, 0.12))
		else:
			t.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.55), Vector3(0.75, 1.55, 0.12))
		wand.add_child(t)
		var lb: Label3D = main._label("", Vector3(-0.85 if k == "spitz" else 0.75, 2.75 if k == "spitz" else 2.05, 0.3), wand, 30)
		lb.visibility_range_end = 16.0
		wand_lbl.append(lb)
	main._label("WERKZEUG-WAND", Vector3(0, 2.6, 0.25), wand, 40).visibility_range_end = 30.0
	_wand_platz()
	if headless:
		return
	bar = Control.new()
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.custom_minimum_size = Vector2(460, 90)
	bar.size = Vector2(460, 90)
	bar.position = Vector2(-230, -200)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.visible = false
	bar.draw.connect(_bar_draw)
	if main.get("ui_root"):
		main.ui_root.add_child(bar)
	else:
		main.add_child(bar)


func wand_pos() -> Vector3:
	if not main.station_pos.has("schmiede"):
		return Vector3.INF
	if main.lplan.am_platz("schmiede"):
		return main.LP.ort("WerkzeugWand")
	var sp: Vector3 = main._flat(main.station_pos["schmiede"])
	var zum: Vector3 = (main._flat(main.SPAWN) - sp).normalized()
	return sp + zum.rotated(Vector3.UP, -PI / 2) * 5.8 + zum * 1.5  # Update 109: Südseite, vorher stand sie mitten vor dem Westtor


func _wand_platz() -> void:
	var p := wand_pos()
	if p == Vector3.INF or p == wand_at:
		return
	wand_at = p
	wand.global_position = p
	wand.rotation.y = main.LP.dreh("WerkzeugWand") if main.lplan.am_platz("schmiede") else main._yaw_to(p, main._flat(main.SPAWN)) + PI


# ---------------------------------------------------------------- Takt

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if not gebaut:
		_bau()
	acc += delta
	if acc > 0.25:
		acc = 0.0
		_wand_platz()
		_labels()
		_modi()
	_saegen_anim(delta)
	if saegt >= 0:
		_saeg_tick(delta)


func _labels() -> void:
	for j in 2:
		var k: String = ["spitz", "zms"][j]
		var nm: String = "Spitzhacke" if k == "spitz" else "Zwei-Mann-Säge"
		var t: String
		if hat(k):
			t = "%s ✓" % nm
		elif main.unlocked_zone < ab_zone(k):
			t = "%s\nab Zone %d" % [nm, ab_zone(k)]
		else:
			t = "%s\n[E] %s" % [nm, main.fmt(preis(k))]
		(wand_lbl[j] as Label3D).text = t
		var c: Color = Color(0.6, 1, 0.6) if hat(k) else (Color(1, 0.85, 0.3) if main.money >= preis(k) else Color(1, 1, 1))
		c.a = (wand_lbl[j] as Label3D).modulate.a  # Alpha gehoert hud2._blick_namen
		(wand_lbl[j] as Label3D).modulate = c


## Wer gerade was in der Hand hat: Spitzhacke nahe Steinbaum oder Erzader, nichts beim Saegen (die Saege haengt am Baum)
func _modi() -> void:
	if main.players_node == null:
		return
	for pl in main.players_node.get_children():
		var m := ""
		if saegt_peer(pl.peer_id):
			m = "zms"
		elif hat("spitz"):
			var pp: Vector3 = main._flat(pl.global_position)
			for i in s_tot.size():
				if not s_tot[i] and pp.distance_to(stein_pos(i)) < 3.6:
					m = "spitz"
					break
			if m == "" and main.welt6 and main.welt6.hacke.nah(pp):  # Update 115: Erzfelsen im Wald
				m = "spitz"
			if m == "":
				for op in main.ore_pos:
					if pp.distance_to(main._flat(op)) < 4.2:
						m = "spitz"
						break
		modi[pl] = m


func modus(p: Node) -> String:
	return str(modi.get(p, ""))


func hand_mesh(k: String) -> Mesh:
	return main.glb_mesh(GLB, "Spitzhacke") if k == "spitz" else null


# ---------------------------------------------------------------- Werkzeug-Wand

func target(pos: Vector3) -> Array:
	if wand_at == Vector3.INF:
		return []
	var lp: Vector3 = main._flat(pos)
	var basis := Basis(Vector3.UP, wand.rotation.y)
	for j in 2:
		var hp: Vector3 = wand_at + basis * Vector3(-0.85 if j == 0 else 0.75, 0, 1.0)
		if lp.distance_to(hp) < 1.6:
			return ["wz2", ["spitz", "zms"][j]]
	var lpl = main.local_player
	if saegt < 0 and hat("zms") and lpl and str(lpl.get("weak_key")).begins_with("t"):
		var idx := int(str(lpl.weak_key).substr(1))
		if _dick(idx) and main._flat(lpl.global_position).distance_to(main.tree_pos(idx)) < main.tree_r(idx) + 2.6:
			return ["wz2", "saege", idx]
	return []


func _dick(idx: int) -> bool:
	return idx >= 0 and idx < main.t_size.size() and main.t_size[idx] == 2 and main.t_state[idx] == 0 and not main._tz_locked(idx)


func prompt(t: Array) -> String:
	if t[1] == "saege":
		return "[E] Zwei-Mann-Säge ansetzen"
	var k: String = t[1]
	var nm: String = "Spitzhacke (Steinbäume, Erz +50 %)" if k == "spitz" else "Zwei-Mann-Säge (dicke Bäume, zu zweit)"
	if hat(k):
		return "%s hängt schon bei euch im Werkzeug." % nm
	if main.unlocked_zone < ab_zone(k):
		return "%s gibt es ab Zone %d" % [nm, ab_zone(k)]
	return "[E] %s kaufen: %s" % [nm, main.fmt(preis(k))]


func use(t: Array) -> void:
	if t[1] == "saege":
		starte(int(t[2]))
	elif not hat(t[1]):
		req_kauf.rpc_id(1, str(t[1]))


@rpc("any_peer", "call_local", "reliable")
func req_kauf(k: String) -> void:
	if not multiplayer.is_server() or not k in ["spitz", "zms"] or hat(k):
		return
	var s: int = main._sender()
	if main.unlocked_zone < ab_zone(k):
		main._tell(s, "Das gibt es erst ab Zone %d." % ab_zone(k))
		return
	var p := preis(k)
	if main.money < p:
		main._tell(s, main.geld_fehlt(p))
		return
	main.money -= p
	var wz: Dictionary = main.prog.get("wz", {})
	wz[k] = true
	main.prog["wz"] = wz
	main._send_team(0, "Neues Werkzeug: %s!" % ("Spitzhacke. Ab in den Versteinerten Wald!" if k == "spitz" else "Zwei-Mann-Säge. Dicke Bäume, [E] und im Takt ziehen!"))
	main.buy_fx.rpc("schmiede")
	kauf_fx.rpc(k)


@rpc("authority", "call_local", "reliable")
func kauf_fx(k: String) -> void:
	if main.gh:
		main.gh.banner("NEUES WERKZEUG", "Spitzhacke" if k == "spitz" else "Zwei-Mann-Säge",
			"Steinbäume knacken, Erz +50 %" if k == "spitz" else "An dicken Bäumen [E], dann im Takt klicken", Color(0.75, 0.85, 1.0), "wz_spitzhacke" if k == "spitz" else "wz_zms", "fanfare")


# ---------------------------------------------------------------- Steinbaeume

@rpc("any_peer", "call_local", "reliable")
func req_hack(i: int, crit: bool) -> void:
	if not multiplayer.is_server() or i < 0 or i >= s_tot.size() or s_tot[i] or not hat("spitz"):
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or main.unlocked_zone < stein_zone(i) or main._flat(p.global_position).distance_to(stein_pos(i)) > 5.0:
		return
	var now := Time.get_ticks_msec()
	if now - int(last_hit.get(s, 0)) < main.tool_cd() * 700.0:
		return
	last_hit[s] = now
	var dmg: float = main.tool_dmg_fuer(s) * (2.0 if main._srv_buff(s, "power") else 1.0) * (main.crit_mult() if crit else 1.0)
	s_hp[i] = maxf(0.0, s_hp[i] - dmg)
	if main.welt6:
		main.welt6.hacke.xp_dazu(s, 1.0)  # Update 115: Steinbäume zählen für die Hacken-Stufe
	if s_hp[i] > 0.0:
		stein_fx.rpc(i, s_hp[i], false)
		return
	s_tot[i] = true
	stein_fx.rpc(i, 0.0, true)
	var z := stein_zone(i)
	var erz: String = "kupfer" if z < 7 else ("eisen" if z < 13 else ("gluterz" if z < 19 else "kristall"))
	for k in 2:
		main._server_spawn_drop(main._around(stein_pos(i), 1.2), erz, 0)
	if randf() < (0.12 if z < 11 else 0.25):
		main._server_spawn_drop(main._around(stein_pos(i), 1.2), "juwel", 0)
		main._send_team(0, "%s hat ein Juwel aus einem Steinbaum geschlagen!" % main._pname(s))
	main.prog_event("erz", 1.0)
	await get_tree().create_timer(STEIN_RESPAWN).timeout
	if main.in_game and i < s_tot.size():
		s_hp[i] = s_max(i)
		s_tot[i] = false
		stein_fx.rpc(i, s_hp[i], false)


@rpc("authority", "call_local", "reliable")
func stein_fx(i: int, hp: float, broke: bool) -> void:
	if i < 0 or i >= steine.size():
		return
	var st: Dictionary = steine[i]
	st.hp = hp
	var n: MeshInstance3D = st.node
	var body: StaticBody3D = st.body
	if broke:
		main.hit_fx(stein_pos(i) + Vector3(0, 1.5, 0), true, 0.0, Color(0.45, 0.95, 1.0))
		main.float_text(stein_pos(i) + Vector3(0, 3.0, 0), "KRACH!", Color(0.6, 0.95, 1.0), 80)
		main.play_sfx("stein", null, -6.0)
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3(n.scale.x * 1.2, 0.05, n.scale.z * 1.2), 0.25)
		tw.tween_callback(func(): n.visible = false)
		_stein_aus(i)
	elif s_tot[i] or not n.visible:
		s_tot[i] = false
		n.visible = true
		n.scale = Vector3.ONE
		body.position.y = 0.0
		body.process_mode = Node.PROCESS_MODE_INHERIT


func _stein_aus(i: int) -> void:
	s_tot[i] = true
	(steine[i].body as StaticBody3D).process_mode = Node.PROCESS_MODE_DISABLED
	(steine[i].body as StaticBody3D).position.y = -50.0


## Host: wer dazukommt, sieht, welche Steinbäume schon zerbrochen oder angeschlagen sind
func fuer_neue(id: int) -> void:
	steine_stand.rpc_id(id, s_tot, s_hp)


@rpc("authority", "reliable")
func steine_stand(tot: Array, hp: Array) -> void:
	for i in mini(mini(tot.size(), hp.size()), steine.size()):
		steine[i].hp = float(hp[i])
		if tot[i]:
			steine[i].node.visible = false
			_stein_aus(i)


## Klick ohne Spitzhacke: die Axt prallt ab
func klonk(pos: Vector3) -> void:
	main.hit_fx(pos, false, 0.0, Color(0.7, 0.7, 0.72))
	main.float_text(pos + Vector3(0, 0.8, 0), "*KLONK*", Color(0.8, 0.8, 0.85), 60)
	main.play_sfx("stein", null, -5.0)


# ---------------------------------------------------------------- Zwei-Mann-Saege
# Update 113 "richtig": EINE lange Zugsäge pro Baum, zwei Spieler an den Enden ziehen ABWECHSELND (Klick, wenn du
# dran bist). Zu zweit ~2,5x so schnell wie allein. Allein geht es auch (langsam, Takt-Leiste). Beide Figuren ziehen sichtbar.

func starte(idx: int) -> void:
	if not _dick(idx):
		return
	saegt = idx
	phase = 0.0
	seite = 0
	kombo = 0
	hakt = 0.0
	bar_txt = "Zieh! Zu zweit abwechselnd ist es viel schneller."
	if bar:
		bar.visible = true
	main.play_sfx("klack")


func stop() -> void:
	saegt = -1
	if bar:
		bar.visible = false


func takt() -> float:
	return maxf(0.38, ZMS_TAKT - 0.015 * kombo)


## Alle: wer zieht gerade mit mir an diesem Baum? (-1 = keiner)
func partner(idx: int, ich: int) -> int:
	var z: Dictionary = zuege.get(idx, {})
	var now := Time.get_ticks_msec()
	for p in z:
		if int(p) != ich and now - int(z[p]) < ZMS_PARTNER_MS and main._player(int(p)) != null:
			return int(p)
	return -1


func _saeg_tick(delta: float) -> void:
	var lp = main.local_player
	if lp == null or not _dick(saegt) or main._flat(lp.global_position).distance_to(main.tree_pos(saegt)) > main.tree_r(saegt) + 3.2:
		if saegt >= 0 and main.t_state[saegt] != 0:
			main.notify_local("Baum gefällt! Ratsch-ratsch, Teamwork.")
		stop()
		return
	hakt = maxf(0.0, hakt - delta)
	if hakt <= 0.0:
		phase += delta * PI / takt()  # ein Rand pro Takt
	bar_flash = maxf(0.0, bar_flash - delta)
	if bar:
		bar.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if saegt < 0:
		return
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("interact") and phase > 1.0:
		get_viewport().set_input_as_handled()  # sonst setzt [E] die Säge gleich wieder an, und Esc macht noch die Pause auf
		stop()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		_zug()


func _zug() -> void:
	if hakt > 0.0:
		return
	var me: int = main._my_id()
	var pa := partner(saegt, me)
	if pa >= 0:  # zu zweit: abwechselnd ziehen
		var sg: Dictionary = saegen.get(saegt, {})
		if int(sg.get("last", -1)) == me:
			bar_txt = "Warte! %s zieht jetzt." % main._pname(pa)
			hakt = 0.25
			main.play_sfx("klack", null, -6.0, 0.7)
			return
		var seit := Time.get_ticks_msec() - int(sg.get("ms", 0))
		kombo = kombo + 1 if seit >= ZMS_GUT[0] and seit <= ZMS_GUT[1] else 0
		bar_txt = ["Ratsch!", "Ritsch!", "Schön im Takt!", "Hin und her!"][kombo % 4] if kombo < 10 else "Säge-Duo! x%d" % kombo
		bar_flash = 0.3
		req_zug.rpc_id(1, saegt, kombo)
		return
	var s := sin(phase)  # allein: am Rand der Leiste ziehen
	var rand := 1 if s > 0 else -1
	if absf(s) >= ZMS_FENSTER and rand != seite:
		seite = rand
		kombo += 1
		bar_txt = ["Ratsch!", "Ritsch!", "Allein ist es zäh...", "Hol jemanden dazu!"][kombo % 4]
		bar_flash = 0.3
		req_zug.rpc_id(1, saegt, kombo)
	else:
		kombo = 0
		hakt = 0.6
		bar_txt = "Hakt! Kurz warten..." if rand != seite else "Erst zur anderen Seite ziehen!"
		main.play_sfx("klack")


func _bar_draw() -> void:
	var w := bar.size.x
	var h := 34.0
	var y0 := 30.0
	var f := ThemeDB.fallback_font
	var me: int = main._my_id()
	var pa := partner(saegt, me)
	bar.draw_rect(Rect2(0, y0, w, h), Color(0.12, 0.08, 0.05, 0.85))
	if pa >= 0:  # Duo: Säge zwischen DIR (links) und dem Partner (rechts)
		var sg: Dictionary = saegen.get(saegt, {})
		var dran: bool = int(sg.get("last", -1)) != me
		var pos: float = float(sg.get("pos", 0.0)) * (1.0 if int(sg.get("a", me)) == me else -1.0)  # +1 = bei mir
		bar.draw_rect(Rect2(0, y0, w * 0.2, h), Color(0.35, 0.85, 0.35, 0.8) if dran else Color(0.4, 0.4, 0.4, 0.5))
		bar.draw_rect(Rect2(w * 0.8, y0, w * 0.2, h), Color(0.4, 0.4, 0.4, 0.5) if dran else Color(0.95, 0.7, 0.3, 0.8))
		var x := w * 0.5 - pos * (w * 0.5 - 30.0)
		bar.draw_rect(Rect2(x - 26, y0 + 10, 52, h - 20), Color(0.85, 0.87, 0.9) if bar_flash <= 0.0 else Color(1, 1, 0.6))
		bar.draw_string(f, Vector2(6, y0 + 23), tr("DU"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1))
		bar.draw_string(f, Vector2(w * 0.8, y0 + 23), main.SPRACHE.verdecken(main._pname(pa)), HORIZONTAL_ALIGNMENT_CENTER, w * 0.2, 14, Color(1, 1, 1))
		bar.draw_string(f, Vector2(0, 20), tr("ZWEI-MANN-SÄGE   " + ("Du bist dran: ZIEH!" if dran else bar_txt)), HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(1, 0.9, 0.6))
		bar.draw_string(f, Vector2(0, y0 + h + 22), tr("Abwechselnd [Sägen] drücken" if main.mobile else "Abwechselnd klicken  ·  [E] oder Esc: loslassen"), HORIZONTAL_ALIGNMENT_CENTER, w, 15, Color(0.9, 0.9, 0.9, 0.8))
		return
	var zw := w * (1.0 - ZMS_FENSTER) * 0.5 + 6.0
	var gr := Color(0.35, 0.85, 0.35, 0.75)
	bar.draw_rect(Rect2(0, y0, zw, h), gr if seite != -1 else Color(0.4, 0.4, 0.4, 0.5))
	bar.draw_rect(Rect2(w - zw, y0, zw, h), gr if seite != 1 else Color(0.4, 0.4, 0.4, 0.5))
	var x := w * 0.5 + sin(phase) * (w * 0.5 - 6.0)
	var c := Color(1, 0.45, 0.3) if hakt > 0.0 else (Color(1, 1, 0.6) if bar_flash > 0.0 else Color(1, 0.95, 0.9))
	bar.draw_rect(Rect2(x - 5, y0 - 6, 10, h + 12), c)
	bar.draw_string(f, Vector2(0, 20), tr("ZWEI-MANN-SÄGE (allein)   " + bar_txt), HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(1, 0.9, 0.6))
	bar.draw_string(f, Vector2(0, y0 + h + 22), tr("[Sägen] am grünen Rand  ·  zu zweit viel schneller" if main.mobile else "Linksklick am grünen Rand  ·  zu zweit viel schneller  ·  [E]: loslassen"), HORIZONTAL_ALIGNMENT_CENTER, w, 15, Color(0.9, 0.9, 0.9, 0.8))


@rpc("any_peer", "call_local", "reliable")
func req_zug(idx: int, k: int) -> void:
	if not multiplayer.is_server() or not hat("zms") or not _dick(idx):
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or main._flat(p.global_position).distance_to(main.tree_pos(idx)) > main.tree_r(idx) + 3.5:
		return
	var now := Time.get_ticks_msec()
	if now - int(srv_zug.get(s, [0, 0])[1]) < 330:
		return
	var freund := -1
	for o in srv_zug:
		if o != s and int(srv_zug[o][0]) == idx and now - int(srv_zug[o][1]) < ZMS_PARTNER_MS and main._player(o) != null:
			freund = o
	var crew: Array = main.prog.get("hw", [])
	var helfer := -1 if freund >= 0 or crew.is_empty() else int(crew[0].get("k", 0))
	var mult := zug_mult(idx, s, freund, helfer >= 0, now)
	if mult <= 0.0:
		return  # zweimal hintereinander ziehen geht nicht, der andere ist dran
	srv_zug[s] = [idx, now]
	srv_baum[idx] = [s, now]
	var t: float = takt_srv(k)
	var dmg: float = main.tool_dmg_fuer(s) * (t / main.tool_cd()) * mult * main.hard_mult(main.tree_zone(idx))
	zug_fx.rpc(s, idx, helfer, freund, dmg)
	main._damage_tree(s, idx, dmg, p.global_position)


## Host: Faktor eines Zuges. Zu zweit nur abwechselnd (sonst 0), im Takt nach dem Partner etwas mehr.
func zug_mult(idx: int, s: int, freund: int, helfer: bool, now: int) -> float:
	var st: Array = srv_baum.get(idx, [-1, 0])
	if freund >= 0:
		if int(st[0]) == s:
			return 0.0
		var seit: int = now - int(st[1])
		return ZMS_MULT_FREUND * (ZMS_TAKT_BONUS if int(st[0]) == freund and seit >= ZMS_GUT[0] and seit <= ZMS_GUT[1] else 1.0)
	return ZMS_MULT_HELFER if helfer else ZMS_MULT_ALLEIN


func takt_srv(k: int) -> float:
	return maxf(0.38, ZMS_TAKT - 0.015 * clampi(k, 0, 20))


@rpc("authority", "call_local", "reliable")
func zug_fx(peer: int, idx: int, helfer: int, freund: int, dmg: float) -> void:
	var z: Dictionary = zuege.get(idx, {})
	z[peer] = Time.get_ticks_msec()
	zuege[idx] = z
	var sg: Dictionary = saegen.get(idx, {})
	if sg.is_empty():
		var pl0 = main._player(peer)
		var dir0 := Vector3.FORWARD
		if pl0:
			dir0 = main._flat(pl0.global_position) - main.tree_pos(idx)
			dir0 = dir0.normalized() if dir0.length() > 0.1 else Vector3.FORWARD
		sg = {"node": null, "t": 0.0, "h": null, "a": peer, "b": -1, "dir": dir0, "pos": 0.0, "ziel": 0.0, "last": -1, "ms": 0}
		saegen[idx] = sg
		if not headless:
			var n := MeshInstance3D.new()
			n.mesh = main.glb_mesh(GLB, "ZweiMannSaege")
			main.add_child(n)
			sg.node = n
	sg.t = 0.0
	if peer != int(sg.a):
		sg.b = peer
	if freund >= 0 and freund != int(sg.a):
		sg.b = freund
	# die Säge rutscht zu dem, der zieht (allein: hin und her)
	sg.ziel = (1.0 if peer == int(sg.a) else -1.0) if freund >= 0 or peer != int(sg.a) else (-1.0 if float(sg.ziel) > 0.0 else 1.0)
	sg.last = peer
	sg.ms = Time.get_ticks_msec()
	if headless:
		return
	var tp: Vector3 = main.tree_pos(idx)
	var dir: Vector3 = sg.dir
	var hit_p: Vector3 = tp + dir * main.tree_r(idx) + Vector3(0, 0.9, 0)
	main.hit_fx(hit_p, freund >= 0, dmg, Color(0.85, 0.68, 0.42))
	main.play_sfx("chop", hit_p, 0.0, 0.85 if float(sg.ziel) > 0.0 else 1.05)
	main.chips(tp + Vector3(0, 0.85, 0) - dir * float(sg.ziel) * (main.tree_r(idx) + 0.2), Color(0.9, 0.75, 0.5), 5)  # Sägemehl fällt auf der anderen Seite raus
	if helfer >= 0 and sg.h == null:
		var hf: Node3D = main._make_helper(helfer)
		main.add_child(hf)
		sg.h = hf
	if sg.h:
		var hp: Vector3 = tp - dir * (main.tree_r(idx) + 1.5)
		(sg.h as Node3D).global_position = hp
		(sg.h as Node3D).rotation.y = main._yaw_to(hp, tp)
	if freund >= 0 and randf() < 0.2:
		main.float_text(hit_p + Vector3(0, 1.2, 0), "ZU ZWEIT!", Color(1, 0.85, 0.3), 70)


## Wer gerade an einer Säge zieht (für die Hand: dann hängt die Axt nicht in der Hand)
func saegt_peer(peer: int) -> bool:
	for idx in saegen:
		if int(saegen[idx].a) == peer or int(saegen[idx].b) == peer:
			return true
	return false


func _saegen_anim(delta: float) -> void:
	for idx in saegen.keys():
		var sg: Dictionary = saegen[idx]
		sg.t += delta
		if sg.t > 2.5 or idx >= main.t_state.size() or main.t_state[idx] != 0:
			_saege_weg(idx)
			continue
		sg.pos = move_toward(float(sg.pos), float(sg.ziel), delta * 4.5)
		if headless or sg.node == null:
			continue
		var dir: Vector3 = sg.get("dir", Vector3.FORWARD)
		var n: MeshInstance3D = sg.node
		var tp: Vector3 = main.tree_pos(idx)
		var lang: float = (main.tree_r(idx) * 2.0 + 1.6) / 2.6
		# Sägeblatt quer durch den Stamm, Griffe zu den beiden Sägern; es fährt zu dem, der zieht
		n.global_transform = Transform3D(Basis(Vector3.UP, atan2(-dir.z, dir.x)).scaled(Vector3(maxf(1.0, lang), 1, 1)), tp + Vector3(0, 0.85, 0) + dir * float(sg.pos) * 0.5)
		for j in 2:  # beide Figuren ziehen: Arme lang, wenn die Säge weg ist, angewinkelt, wenn sie kommt
			var pid: int = int(sg.a) if j == 0 else int(sg.b)
			var pl = main._player(pid) if pid > 0 else null
			if pl == null or main._flat(pl.global_position).distance_to(tp) > main.tree_r(idx) + 3.5:
				continue
			var nah: float = (float(sg.pos) + 1.0) * 0.5 if j == 0 else (1.0 - float(sg.pos)) * 0.5
			pl.arm_r.rotation.x = 1.6 - nah * 0.65
			pl.arm_l.rotation.x = 1.6 - nah * 0.65
			for t in pl.tools:
				(t as Node3D).visible = false
			if pl.is_local() and pl.view_pivot:
				pl.view_pivot.position.z = pl.vm_ort.z - (1.0 - nah) * 0.22
				pl.view_pivot.rotation.x = 0.15 + nah * 0.25
				for t in pl.view_tools:
					(t as Node3D).visible = false
		if sg.h:
			var nah_h: float = (1.0 - float(sg.pos)) * 0.5
			(sg.h as Node3D).rotation.x = -0.12 + nah_h * 0.2  # Helfer lehnt sich rein


func _saege_weg(idx: int) -> void:
	var sg: Dictionary = saegen.get(idx, {})
	if sg.is_empty():
		return
	if sg.node and is_instance_valid(sg.node):
		sg.node.queue_free()
	if sg.h and is_instance_valid(sg.h):
		sg.h.queue_free()
	for j in 2:  # Werkzeug wieder in die Hand
		var pid: int = int(sg.a) if j == 0 else int(sg.b)
		var pl = main._player(pid) if pid > 0 else null
		if pl:
			pl.shown_tier = -1
	saegen.erase(idx)
	zuege.erase(idx)


## Selbsttest (Host, aus handwerk.selftest): allein langsam, zu zweit abwechselnd schneller, doppelt ziehen geht nicht
func selbsttest() -> String:
	for t in range(1, main.TOOL_TIERS.size()):  # Runde 210: jede Stufe hat ihre Zier für die Axt in der Hand (player.gd stufen_zier)
		if main.glb_mesh("res://models/werkzeug.glb", "Stufe%d" % t) == null:
			return "Zier für Stufe %d fehlt" % t
	var wz: Dictionary = main.prog.get("wz", {})
	var hatte := hat("zms")
	wz["zms"] = true
	main.prog["wz"] = wz
	var hw_alt: Array = main.prog.get("hw", []).duplicate()
	main.prog.hw = []
	var idx := -1
	for i in main.t_pos.size():
		if main.t_size[i] == 2 and main.t_zone[i] == 1 and main.t_state[i] == 0:
			idx = i
			break
	var out := ""
	if idx >= 0:
		var me = main._player(1)
		me.position = main.tree_pos(idx) + Vector3(main.tree_r(idx) + 1.0, 0.5, 0)
		await get_tree().create_timer(0.2).timeout
		main.t_hp[idx] = main.tree_max_hp(idx) * 1000.0
		var hp0: float = main.t_hp[idx]
		srv_zug.clear()
		srv_baum.erase(idx)
		req_zug(idx, 0)
		if main.t_hp[idx] >= hp0:
			out = "zms-allein"
		var now := Time.get_ticks_msec()
		srv_baum[idx] = [7, now - 500]  # Partner 7 hat eben gezogen
		var duo := zug_mult(idx, 1, 7, false, now)
		srv_baum[idx] = [1, now - 500]  # ich hab eben gezogen: nochmal geht nicht
		var doppelt := zug_mult(idx, 1, 7, false, now)
		if absf(duo / ZMS_MULT_ALLEIN - 2.5 * ZMS_TAKT_BONUS) > 0.01 or doppelt != 0.0:
			out = "zms-duo %.2f %.2f" % [duo, doppelt]
		srv_zug.erase(7)
		srv_baum.erase(idx)
		main.t_hp[idx] = main.tree_max_hp(idx)
		main.set_tree_hp.rpc(idx, main.t_hp[idx])
	if not hatte:
		wz.erase("zms")
	main.prog.hw = hw_alt
	return out


## Kontrollbild: zwei Figuren an einer Säge (der zweite ist ein Helfer-Modell als Stellvertreter)
func pose_bild() -> void:
	var lp = main.local_player
	var idx := -1
	for i in main._trees_near(lp.global_position, 40.0):
		if main.t_size[i] == 2:
			idx = i
			break
	if idx < 0:
		return
	var tp: Vector3 = main.tree_pos(idx)
	var dir: Vector3 = (main._flat(lp.global_position) - tp).normalized()
	lp.position = tp + dir * (main.tree_r(idx) + 1.0) + Vector3(0, 0.5, 0)
	if lp.first_person:
		lp.toggle_view()
	lp.spring.spring_length = 4.5
	lp.yaw = atan2(dir.x, dir.z) + 1.2
	lp.pitch = -0.25
	await get_tree().create_timer(0.4).timeout
	for k in 3:
		zug_fx(lp.peer_id, idx, 0, -1, 1.0)
		await get_tree().create_timer(0.3).timeout
