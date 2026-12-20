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
const ZMS_MULT_FREUND := 1.6
const ZMS_MULT_HELFER := 1.3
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
var saegen := {}              # peer -> {node, idx, t, helfer}
var srv_zug := {}             # Host: peer -> [idx, ms]


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


func hat(k: String) -> bool:
	return bool((main.prog.get("wz", {}) as Dictionary).get(k, false))


func preis(k: String) -> float:
	return main.zone_price(3) * 0.4 if k == "spitz" else main.zone_price(5) * 0.4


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
	var sp: Vector3 = main._flat(main.station_pos["schmiede"])
	var zum: Vector3 = (main._flat(main.SPAWN) - sp).normalized()
	return sp + zum.rotated(Vector3.UP, PI / 2) * 5.8 + zum * 1.5


func _wand_platz() -> void:
	var p := wand_pos()
	if p == Vector3.INF or p == wand_at:
		return
	wand_at = p
	wand.global_position = p
	wand.rotation.y = main._yaw_to(p, main._flat(main.SPAWN)) + PI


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
		if saegen.has(pl.peer_id):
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
		main._tell(s, "Dafür fehlen noch %s." % main.fmt(p - main.money))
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
	var dmg: float = main.tool_dmg() * (1.0 + 0.05 * main.ps(s, "kraft")) * (2.0 if main._srv_buff(s, "power") else 1.0) * (main.crit_mult() if crit else 1.0)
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
		s_tot[i] = true
		main.hit_fx(stein_pos(i) + Vector3(0, 1.5, 0), true, 0.0, Color(0.45, 0.95, 1.0))
		main.float_text(stein_pos(i) + Vector3(0, 3.0, 0), "KRACH!", Color(0.6, 0.95, 1.0), 80)
		main.play_sfx("crit")
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3(n.scale.x * 1.2, 0.05, n.scale.z * 1.2), 0.25)
		tw.tween_callback(func(): n.visible = false)
		body.process_mode = Node.PROCESS_MODE_DISABLED
		body.position.y = -50.0
	elif s_tot[i] or not n.visible:
		s_tot[i] = false
		n.visible = true
		n.scale = Vector3.ONE
		body.position.y = 0.0
		body.process_mode = Node.PROCESS_MODE_INHERIT


## Klick ohne Spitzhacke: die Axt prallt ab
func klonk(pos: Vector3) -> void:
	main.hit_fx(pos, false, 0.0, Color(0.7, 0.7, 0.72))
	main.float_text(pos + Vector3(0, 0.8, 0), "*KLONK*", Color(0.8, 0.8, 0.85), 60)
	main.play_sfx("klack")


# ---------------------------------------------------------------- Zwei-Mann-Saege

func starte(idx: int) -> void:
	if not _dick(idx):
		return
	if main.players_node.get_child_count() < 2 and (main.prog.get("hw", []) as Array).is_empty():
		main.notify_local("Allein bekommst du die Säge nicht bewegt. Hol einen Freund dazu oder stell am Helfer-Markt jemanden ein!")
		return
	saegt = idx
	phase = 0.0
	seite = 0
	kombo = 0
	hakt = 0.0
	bar_txt = "Im Takt klicken, wenn der Strich am Rand ist!"
	if bar:
		bar.visible = true
	main.play_sfx("klack")


func stop() -> void:
	saegt = -1
	if bar:
		bar.visible = false


func takt() -> float:
	return maxf(0.38, ZMS_TAKT - 0.015 * kombo)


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
	if e.is_action_pressed("ui_cancel") or (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E and hakt <= 0.0 and phase > 1.0):
		stop()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		_zug()


func _zug() -> void:
	if hakt > 0.0:
		return
	var s := sin(phase)
	var rand := 1 if s > 0 else -1
	if absf(s) >= ZMS_FENSTER and rand != seite:
		seite = rand
		kombo += 1
		bar_txt = ["Ratsch!", "Ritsch!", "Schön im Takt!", "Weiter so!"][kombo % 4] if kombo < 12 else "Säge-Meister! x%d" % kombo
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
	bar.draw_rect(Rect2(0, y0, w, h), Color(0.12, 0.08, 0.05, 0.85))
	var zw := w * (1.0 - ZMS_FENSTER) * 0.5 + 6.0
	var gr := Color(0.35, 0.85, 0.35, 0.75)
	bar.draw_rect(Rect2(0, y0, zw, h), gr if seite != -1 else Color(0.4, 0.4, 0.4, 0.5))
	bar.draw_rect(Rect2(w - zw, y0, zw, h), gr if seite != 1 else Color(0.4, 0.4, 0.4, 0.5))
	var x := w * 0.5 + sin(phase) * (w * 0.5 - 6.0)
	var c := Color(1, 0.45, 0.3) if hakt > 0.0 else (Color(1, 1, 0.6) if bar_flash > 0.0 else Color(1, 0.95, 0.9))
	bar.draw_rect(Rect2(x - 5, y0 - 6, 10, h + 12), c)
	var f := ThemeDB.fallback_font
	bar.draw_string(f, Vector2(0, 20), "ZWEI-MANN-SÄGE   " + bar_txt, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(1, 0.9, 0.6))
	bar.draw_string(f, Vector2(0, y0 + h + 22), "Linksklick am grünen Rand  ·  [E] oder Esc: loslassen", HORIZONTAL_ALIGNMENT_CENTER, w, 15, Color(0.9, 0.9, 0.9, 0.8))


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
	srv_zug[s] = [idx, now]
	var freund := -1
	for o in srv_zug:
		if o != s and int(srv_zug[o][0]) == idx and now - int(srv_zug[o][1]) < 2000 and main._player(o) != null:
			freund = o
	var crew: Array = main.prog.get("hw", [])
	var helfer := -1
	var mult := 1.0
	if freund >= 0:
		mult = ZMS_MULT_FREUND
	elif not crew.is_empty():
		helfer = int(crew[0].get("k", 0))
		mult = ZMS_MULT_HELFER
	else:
		return  # allein geht es nicht
	var t: float = takt_srv(k)
	var dmg: float = main.tool_dmg() * (t / main.tool_cd()) * mult * main.hard_mult(main.tree_zone(idx)) * (1.0 + 0.05 * main.ps(s, "kraft")) * main.aexte.dmg_mult(s) * main.dorf.dmg_mult(s)
	zug_fx.rpc(s, idx, helfer, freund >= 0, dmg)
	main._damage_tree(s, idx, dmg, p.global_position)


func takt_srv(k: int) -> float:
	return maxf(0.38, ZMS_TAKT - 0.015 * clampi(k, 0, 20))


@rpc("authority", "call_local", "reliable")
func zug_fx(peer: int, idx: int, helfer: int, zu_zweit: bool, dmg: float) -> void:
	if headless:
		return
	var sg: Dictionary = saegen.get(peer, {})
	if sg.is_empty() or int(sg.idx) != idx:
		_saege_weg(peer)
		var n := MeshInstance3D.new()
		n.mesh = main.glb_mesh(GLB, "ZweiMannSaege")
		main.add_child(n)
		sg = {"node": n, "idx": idx, "t": 0.0, "h": null, "ph": 0.0}
		if helfer >= 0:
			var hf: Node3D = main._make_helper(helfer)
			main.add_child(hf)
			sg.h = hf
		saegen[peer] = sg
	sg.t = 0.0
	var pl = main._player(peer)
	var tp: Vector3 = main.tree_pos(idx)
	var dir := Vector3.FORWARD
	if pl:
		dir = main._flat(pl.global_position) - tp
		dir = dir.normalized() if dir.length() > 0.1 else Vector3.FORWARD
	sg.dir = dir
	var hit_p: Vector3 = tp + dir * main.tree_r(idx) + Vector3(0, 0.9, 0)
	main.hit_fx(hit_p, zu_zweit, dmg, Color(0.85, 0.68, 0.42))
	main.play_sfx("chop")
	if sg.h:
		var hp: Vector3 = tp - dir * (main.tree_r(idx) + 1.5)
		(sg.h as Node3D).global_position = hp
		(sg.h as Node3D).rotation.y = main._yaw_to(hp, tp)
	if zu_zweit and randf() < 0.25:
		main.float_text(hit_p + Vector3(0, 1.2, 0), "ZU ZWEIT!", Color(1, 0.85, 0.3), 70)


func _saegen_anim(delta: float) -> void:
	for peer in saegen.keys():
		var sg: Dictionary = saegen[peer]
		sg.t += delta
		var idx := int(sg.idx)
		if sg.t > 2.5 or idx >= main.t_state.size() or main.t_state[idx] != 0:
			_saege_weg(peer)
			continue
		sg.ph += delta * PI / ZMS_TAKT
		var dir: Vector3 = sg.get("dir", Vector3.FORWARD)
		var quer := dir.rotated(Vector3.UP, PI / 2)
		var n: MeshInstance3D = sg.node
		var tp: Vector3 = main.tree_pos(idx)
		var lang: float = (main.tree_r(idx) * 2.0 + 0.6) / 2.6
		# Saegeblatt quer durch den Stamm, Griffe zeigen zu den beiden Saegern; es schwingt hin und her
		n.global_transform = Transform3D(Basis(Vector3.UP, atan2(-dir.z, dir.x)).scaled(Vector3(maxf(1.0, lang), 1, 1)), tp + Vector3(0, 0.85, 0) + dir * sin(sg.ph) * 0.45)
		n.global_position += quer * 0.0


func _saege_weg(peer: int) -> void:
	var sg: Dictionary = saegen.get(peer, {})
	if sg.is_empty():
		return
	if is_instance_valid(sg.node):
		sg.node.queue_free()
	if sg.h and is_instance_valid(sg.h):
		sg.h.queue_free()
	saegen.erase(peer)
