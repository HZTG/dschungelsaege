extends "res://wald216.gd"
## Update 216: Stümpfe lassen sich ausgraben. Dreimal [E], dann kippt er mit allen Wurzeln heraus, und darunter steckt etwas: eine Wurm-Familie,
## eine einzelne Socke, ein Maulwurf auf der falschen Etage, noch ein Stumpf ... Danach wächst dort ein neuer Baum.
## Auch von allein kommt der Wald zurück: der Host lässt neben den Wegen alte Stümpfe nachwachsen, und man sieht ihnen dabei zu.
## wachs {Baum: seit wann} verkleinert den Baum in main.tree_teile. Bäume auf Plätzen (Zustand 2) bleiben weg.

## Update 223: [E] halten = der Wurzelhaken. Unter der Erde hängen alle Wurzeln zusammen: ein Ruck, und ringsum springen alle Stümpfe aus dem Boden.
## Was an Stämmen herumliegt, hüpft in die Rucksäcke, der Rest als Bündel ins Holzlager. Wer daneben steht, zieht mit: dann reicht es weiter.

const B := preload("res://baukasten.gd")
const HALTEN_MS := 420
const ZUG_WEIT := 9.0
const ZUG_MEHR := 3.0          # je Helfer, der daneben steht
const ZUG_AB := 1.15           # s: so lange rammen und ziehen, dann springt der erste Stumpf
const ZUG_JE_M := 0.075        # s je Meter weiter weg
const ZUG_PAUSE := 4000
const HIEBE := 3
const WEIT := 2.6
const RUHE_S := 150.0          # so lange bleibt ein Stumpf mindestens stehen
const TAKT := 9.0              # so oft sucht der Host einen, der nachwächst
const NEU_S := 60.0            # nach dem Ausgraben
const WACHS_S := 34.0          # so lange dauert das Wachsen
const FUNDE := [["wurm", 5], ["socke", 6], ["maulwurf", 4], ["stumpf", 4], ["karte", 3], ["truhe", 4], ["echo", 3], ["kokos", 4]]
const WURM := [["Raus aus unserem Wohnzimmer!", "Aber schau mal, Schatz: ein Dachfenster!"], ["Endlich Sonne! Ich hatte schon fast keine Farbe mehr.", "Du bist ein Wurm, Bernd. Du hattest nie eine."], ["Wer hat das Dach abgemacht?", "Das war der mit dem Bart. Wink mal, Bernd!"]]
const MAULWURF := ["Zweiter Stock? Ich wollte in den Keller!", "Das hier ist kein Kartoffelsalat. Falsch abgebogen.", "Ist hier die Post? Nein? Dann grabe ich weiter."]
const ECHO := [["HALLO?", "Hier ist besetzt!"], ["IST DA JEMAND?", "Nein, wir sind alle weg!"], ["HUHU!", "Leise! Unten schlafen welche!"]]

var wachs := {}                # Baum -> [Startzeit in ms, Dauer in s]
var graben := {}               # Host: Baum -> Hiebe
var tief := {}                 # Host: Baum -> wie viele kleinere Stümpfe schon kamen
var gefallen := {}             # Host: Baum -> ms
var weg_ := {}                 # Host: Baum -> ms, wann er nachwächst
var takt := 5.0
var bild_t := 0.0
var ziel := -1
var ruhe := false              # Selbsttest
var e_i := -1                  # an diesem Stumpf halte ich gerade [E]
var e_ms := 0
var zieht := {}                # Spieler -> [Haken, Beginn in ms, Stumpf-Ort]: auf jedem Rechner
var netze := {}
var foto := -1.0               # nur für Bilder: hier bleibt der Haken stehen


# ---------------------------------------------------------------- Wachsen

## So groß ist Baum i gerade (main.tree_teile), 1 = ausgewachsen
func gross(i: int) -> float:
	var w: Array = wachs[i]
	var u := clampf((Time.get_ticks_msec() - int(w[0])) / (float(w[1]) * 1000.0), 0.0, 1.0)
	return lerpf(0.06, 1.0, smoothstep(0.0, 1.0, u) + 0.05 * sin(u * PI * 9.0) * (1.0 - u))


## main.regrow, auf jedem Rechner
func wachse(i: int, sek := WACHS_S) -> void:
	if headless or ich_ab(main.tree_pos(i)) > 90.0:
		return
	wachs[i] = [Time.get_ticks_msec(), sek]
	main._set_tree_visual(i)
	var o: Vector3 = main.tree_pos(i)
	main.play_sfx("pop", o + Vector3(0, 0.5, 0), -4.0, 0.7)
	main.chips(o + Vector3(0, 0.4, 0), Color(0.5, 0.8, 0.3), 14)


func _wachsen(delta: float) -> void:
	bild_t -= delta
	if bild_t > 0.0:
		return
	bild_t = 0.25 if main.mobile else 0.06
	for i in wachs.keys():
		var fertig: bool = main.t_state[i] != 0 or Time.get_ticks_msec() - int(wachs[i][0]) > float(wachs[i][1]) * 1000.0
		if fertig:
			wachs.erase(i)
			if main.t_state[i] == 0 and ich_ab(main.tree_pos(i)) < 45.0:
				main.play_sfx("pop", main.tree_pos(i) + Vector3(0, 3, 0), 0.0, 0.5)
				main.hg.laub(main.tree_pos(i) + Vector3(0, main.tree_h(i), 0), main._tree_colors(i)[1], main.tree_r(i) * 2.0)
		main._set_tree_visual(i)
		if fertig:
			main.hg.federn(i)


## Host: funktionen.on_fell
func gefaellt(_s: int, i: int) -> void:
	gefallen[i] = Time.get_ticks_msec()


func _darf_wachsen(i: int) -> bool:
	return main.t_zone[i] >= 1 and main.t_zone[i] <= mini(int(main.unlocked_zone), int(main.MAX_ZONE)) and i != main.draussen.spaet.nest.stumpf() and i != main.stur.baum \
		and not main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(main.tree_pos(i)) < main.tree_r(i) + 9.0)


func _host(delta: float) -> void:
	takt -= delta
	if takt > 0.0:
		return
	takt = TAKT
	var jetzt := Time.get_ticks_msec()
	for i in weg_.keys():
		if jetzt > int(weg_[i]) and main.t_state[i] == 3 and _darf_wachsen(i):
			weg_.erase(i)
			neu(i)
			return
	for p in im_wald():
		var l := baeume_um(p.global_position, 42.0, 1).filter(func(i): return jetzt - int(gefallen.get(i, -999999)) > RUHE_S * 1000.0 and _darf_wachsen(i))
		if l.size() > 3:  # ein paar Stümpfe bleiben zum Ausgraben
			neu(l.pick_random())
	if gefallen.size() > 600:
		gefallen.clear()


func neu(i: int) -> void:
	main.t_state[i] = 0
	main.t_hp[i] = main.tree_max_hp(i)
	graben.erase(i)
	tief.erase(i)
	main.regrow.rpc(i)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	if multiplayer.is_server() and not ruhe:
		_host(delta)
	if not wachs.is_empty():
		_wachsen(delta)
	if e_i >= 0:
		_halten()
	for s in zieht.keys():
		_haken_bild(s)


# ---------------------------------------------------------------- Ausgraben

func target(pos: Vector3) -> Array:
	if main.zone_at(pos) < 1 or main.cave_of(pos) >= 0 or fk.stumpfsitz.ich_sitze():
		return []
	var best := -1
	var bd := WEIT
	for i in baeume_um(pos, WEIT + 1.6, 1):
		var ab_: float = main._flat(pos).distance_to(main.tree_pos(i)) - main.tree_r(i)
		if ab_ < bd and _grabbar(i):
			bd = ab_
			best = i
	if best < 0 or not fk.schaut(main.tree_pos(best) + Vector3(0, 0.35, 0), WEIT + main.tree_r(best), 0.9):
		return []
	return ["stumpf", best]


func _grabbar(i: int) -> bool:
	return main.t_state[i] == 1 and main.t_zone[i] >= 1 and main.t_zone[i] <= int(main.unlocked_zone) and i != main.draussen.spaet.nest.stumpf()


func prompt(_t: Array) -> String:
	return "[E] Stumpf ausgraben   halten: alles wegräumen   [Strg] sitzen"


func use(t: Array) -> void:
	e_i = int(t[1])
	e_ms = Time.get_ticks_msec()


## Kurz gedrückt: graben. Gehalten: der Haken
func _halten() -> void:
	var lang := Time.get_ticks_msec() - e_ms >= HALTEN_MS
	if Input.is_action_pressed("interact") and not lang:
		return
	if lang:
		req_haken.rpc_id(1, e_i)
	else:
		req_graben.rpc_id(1, e_i)
	e_i = -1


# ---------------------------------------------------------------- Der Wurzelhaken

@rpc("any_peer", "call_local", "reliable")
func req_haken(i: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or i < 0 or i >= main.t_state.size() or not _grabbar(i) or zieht.has(s) or not darf(s, main.tree_pos(i), WEIT + main.tree_r(i) + 1.5, 350):
		return
	var o: Vector3 = main.tree_pos(i)
	var mit: int = main.players_node.get_children().filter(func(p): return p.peer_id != s and main._flat(p.global_position).distance_to(o) < 5.0).size()
	var weit := ZUG_WEIT + ZUG_MEHR * mit
	var l := baeume_um(o, weit, 1).filter(_grabbar)
	haken_fx.rpc(i, s, PackedInt32Array(l))
	for k in l:
		in_sek(_zug_zeit(o, main.tree_pos(k)), func():
			if main.t_state[k] == 1:
				main.t_state[k] = 3
				graben.erase(k)
				tief.erase(k)
				weg_[k] = Time.get_ticks_msec() + int(NEU_S * 1000.0))
	in_sek(ZUG_AB + weit * ZUG_JE_M, func(): _holz_weg(s, o, weit))


func _zug_zeit(o: Vector3, hin: Vector3) -> float:
	return ZUG_AB + main._flat(o).distance_to(main._flat(hin)) * ZUG_JE_M


## Host: liegende Stämme erst in den Rucksack vom Haken-Mann, dann in die der anderen ringsum, dann als Bündel ins Lager. Kein Geld, nur aufgehoben
func _holz_weg(s: int, o: Vector3, weit: float) -> void:
	var da: Array = main.drops.keys().filter(func(id): return main.drops[id].type == "holz" and main._flat(main.drops[id].node.global_position).distance_to(o) < weit)
	var wer: Array = main.players_node.get_children().filter(func(p): return main._flat(p.global_position).distance_to(o) < weit + 6.0).map(func(p): return p.peer_id)
	wer.sort_custom(func(a, _b): return a == s)
	for id in da.duplicate():
		for p in wer:
			if int(main.carry.get(p, 0)) < main.bag_cap(p):
				main._server_take(p, id)
				da.erase(id)
				break
	var lager: Array = da.slice(0, maxi(0, main.wood_cap() - main.wood_store))
	if not lager.is_empty():
		for id in lager:
			main.drop_val.erase(id)
			main.drop_zone.erase(id)
			main.guete.drop_q.erase(id)
		main.wood_store += lager.size()
		main._send_team(0, "")
		buendel_fx.rpc(o, PackedInt32Array(lager))
	if main._player(s) == null:   # mitten im Zug gegangen
		return
	if da.size() > lager.size():
		main._tell(s, "Rucksack und Holzlager sind voll. Der Rest bleibt liegen.")
	elif not lager.is_empty():  # alles andere sieht man
		main._tell(s, "Rucksack voll! Der Rest hüpft allein ins Holzlager.")


func _netz(nm: String) -> ArrayMesh:
	if netze.has(nm):
		return netze[nm]
	var b := B.new(7)
	match nm:
		"stiel":  # entlang +Z, 1 m, wird gestreckt
			b.rohr([Vector3.ZERO, Vector3(0, 0, 1)], [0.055, 0.045], 7, B.f("8a5a30"))
			b.rohr([Vector3(0, 0, 0.8), Vector3(0, 0, 0.97)], [0.065, 0.065], 7, B.f("c0392b"))
		"haken":
			var e := B.f("59626d")
			b.rohr([Vector3(0, 0, 0.25), Vector3(0, 0, 0)], [0.1, 0.09], 7, e)
			for x in [-1.0, 0.0, 1.0]:
				b.rohr([Vector3(x * 0.04, 0, 0.05), Vector3(x * 0.22, 0.1, -0.16), Vector3(x * 0.3, 0.0, -0.4), Vector3(x * 0.28, -0.3, -0.48), Vector3(x * 0.2, -0.5, -0.3)], [0.07, 0.07, 0.06, 0.045, 0.01], 6, [e, e, e, B.f("aab4bd"), B.f("d5dde3")])
		"strang":
			var p := []
			var r := []
			for k in 9:
				p.append(Vector3(0.28 * sin(k * 1.7) * sin(k / 8.0 * PI), 0.05 + 0.07 * sin(k * 2.3), k / 8.0))
				r.append(lerpf(0.15, 0.06, k / 8.0))
			b.rohr(p, r, 6, B.f("5f4126"))
		"seil":
			for z in [-0.35, 0.35]:
				for k in 10:
					var a := TAU * k / 10.0
					b.kiste(Vector3(cos(a) * 0.53, sin(a) * 0.53, z), Vector3(0.1, 0.36, 0.1), B.f("d9b877"), Vector3(0, 0, a))
	netze[nm] = b.mesh(nm)
	return netze[nm]


func _teil(nm: String, eltern: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _netz(nm)
	mi.set_meta("umriss", true)  # interact.gd: der Haken in der Hand bekommt keinen Rand
	mi.material_override = main.zonen.blick_stoff
	eltern.add_child(mi)
	return mi


@rpc("authority", "call_local", "reliable")
func haken_fx(i: int, s: int, l: PackedInt32Array) -> void:
	var o: Vector3 = main.tree_pos(i)
	var p = main._player(s)
	if not headless and p and ich_ab(o) < 70.0:
		var h := Node3D.new()
		main.add_child(h)
		_teil("stiel", h)
		_teil("haken", h)
		zieht[s] = [h, Time.get_ticks_msec(), o + Vector3(0, 0.45, 0)]
		_haken_bild(s)
		main.play_sfx("huiii", o, -8.0, 0.8)
		in_sek(0.34, func():
			main.play_sfx("knack", o, 4.0, 0.6)
			main.play_sfx("plumps", o, 2.0, 0.8)
			main._shake_near(o, 0.25, 9.0)
			main.chips(o + Vector3(0, 0.4, 0), Color(0.5, 0.34, 0.2), 20))
		in_sek(0.72, func(): main.play_sfx("erde", o, 3.0, 0.7))
	var nr := 0
	for k in l:
		var ort: Vector3 = main.tree_pos(k)
		var sek := _zug_zeit(o, ort)
		if k != i and not headless and ich_ab(ort) < 70.0 and nr < 16:
			_strang(o, ort, sek)
		in_sek(sek, _raus.bind(k, o, nr))
		nr += 1


## Die Wurzel hebt sich aus der Erde, vom Haken bis zum nächsten Stumpf
func _strang(o: Vector3, ort: Vector3, sek: float) -> void:
	var w := _teil("strang", main)
	w.position = o
	w.look_at_from_position(o, ort, Vector3.UP, true)
	w.scale = Vector3(1, 1, 0.01)
	var lang := o.distance_to(ort)
	var tw := w.create_tween()
	tw.tween_interval(0.36)
	tw.tween_property(w, "scale:z", lang, sek - 0.4).set_ease(Tween.EASE_IN)
	tw.tween_property(w, "position:y", 0.12, 0.08)
	tw.tween_property(w, "position:y", -0.5, 0.9).set_ease(Tween.EASE_IN)
	tw.tween_callback(w.queue_free)


## Ein Stumpf springt heraus, dreht sich in der Luft und plumpst hin
func _raus(k: int, o: Vector3, nr: int) -> void:
	if main.t_state[k] == 1 or main.t_state[k] == 3:  # beim Host steht er schon auf 3
		main.t_state[k] = 3
		main._set_tree_visual(k)
	else:
		return
	var ort: Vector3 = main.tree_pos(k)
	if headless or ich_ab(ort) > 70.0 or nr > 24:
		return
	var r: float = clampf(main.tree_r(k), 0.3, 1.4)
	var g := ding("Grube", main, ort, r * 1.5)
	_versinkt(g, 0.9)
	_erde_fliegt(ort, r, 3 if main.mobile or nr > 6 else 6)
	main.play_sfx("pop", ort, 2.0, 0.75 + 0.06 * (nr % 8))  # jeder ein bisschen höher
	main.play_sfx("plumps", ort, -3.0, 0.8)
	var st := ding("WurzelStumpf", main, ort, r * 1.7)
	var ich: Vector3 = main._flat(main.local_player.global_position)
	var weg: Vector3 = (ort - (o if ort.distance_to(o) > 0.5 else ich)).normalized()  # der am Haken fliegt von einem weg, nicht ins Gesicht
	var hin := ort + weg * (r + 0.9) + Vector3(0, r * 0.7, 0)
	bogen(st, ort + Vector3(0, 0.2, 0), hin, 2.4 + 0.3 * (nr % 3), 0.85, func(): main.play_sfx("plumps", hin, -4.0, 0.9))
	st.create_tween().tween_property(st, "rotation", Vector3(2.2 + TAU, 0.5 * nr, 1.1), 0.85)
	_versinkt(st, 1.7)


## Loch und Wurzeln nach dem Haken: weich in den Boden, nach gut 3 Sekunden ist die Wiese wieder glatt (Wunsch aus der Prüfung)
func _versinkt(n: Node3D, nach: float) -> void:
	if n == null:
		return
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "scale", n.scale * 0.3, 3.4 - nach).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN).set_delay(nach)
	tw.tween_property(n, "position:y", -1.2, 3.4 - nach).as_relative().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN).set_delay(nach)
	tw.chain().tween_callback(n.queue_free)


## Was nicht in die Rucksäcke passt: ein Bündel mit Seil, das allein Richtung Lager hüpft
@rpc("authority", "call_local", "reliable")
func buendel_fx(o: Vector3, ids: PackedInt32Array) -> void:
	var orte := []
	for id in ids:  # statt main.remove_drop: sie fliegen ins Bündel, nicht zum Spieler
		if main.drops.has(id):
			orte.append(main.drops[id].node.global_position)
			main.drops[id].node.queue_free()
			main.drops.erase(id)
	if headless or ich_ab(o) > 70.0:
		return
	var heim: Vector3 = (main._flat(main.FIRE_POS) - main._flat(o)).normalized()
	var mitte := o + heim * 1.8 + Vector3(0, 0.55, 0)
	var n := Node3D.new()
	main.add_child(n)
	n.look_at_from_position(mitte, mitte + heim.cross(Vector3.UP), Vector3.UP)
	for k in mini(orte.size(), 7):
		var st := MeshInstance3D.new()
		var z := CylinderMesh.new()
		z.top_radius = 0.17
		z.bottom_radius = 0.17
		z.height = 1.5
		z.radial_segments = 8
		st.mesh = z
		st.material_override = main.guete.mat(maxi(1, main.zone_at(o)), 1)
		n.add_child(st)
		st.rotation.x = PI / 2
		var a := TAU * k / 6.0
		var hin := n.to_global(Vector3(cos(a), sin(a), 0) * (0.0 if k == 6 else 0.33))
		bogen(st, orte[k], hin, 1.3, 0.5 + 0.04 * k)
	in_sek(0.85, func():
		if not is_instance_valid(n):
			return
		var se := _teil("seil", n)
		se.scale = Vector3(1.6, 1.6, 1)
		se.create_tween().tween_property(se, "scale", Vector3.ONE, 0.2)
		main.play_sfx("stoff", n.global_position, 2.0, 1.2)
		var tw := n.create_tween()
		tw.tween_interval(0.35)
		for h in 5:
			var von := mitte + heim * 2.4 * h
			tw.tween_callback(func(): main.play_sfx("pop", von, -3.0, 0.7 + 0.08 * h))
			tw.tween_method(func(t: float): n.position = von + heim * 2.4 * t + Vector3(0, sin(t * PI) * 0.9, 0), 0.0, 1.0, 0.42)
		tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(n.queue_free))


## Der Haken in der Hand: ausholen, rammen, drei Rucke, loslassen
func _haken_bild(s: int) -> void:
	var z: Array = zieht[s]
	var p = main._player(s)
	var t := _zeit(z)
	if p == null or t > 1.75:
		if is_instance_valid(z[0]):
			z[0].queue_free()
		zieht.erase(s)
		if p:  # die Axt kommt zurück in die Hand
			p.shown_tier = -1
			p.shown_sammel = -9
		return
	var h: Node3D = z[0]
	var vor: Vector3 = (main._flat(z[2]) - main._flat(p.global_position)).normalized()
	var griff: Vector3 = p.global_position + vor * (0.55 - 0.3 * _zug(t)) + Vector3(0, 1.0, 0)
	var spitze: Vector3 = z[2]
	if t < 0.34:  # von oben herunter
		var u := 1.0 - pow(t / 0.34, 3.0)
		spitze = griff + (z[2] - griff).rotated(vor.cross(Vector3.UP), 1.7 * u)
	elif t > 1.3:
		spitze += (griff - spitze) * 0.45 * smoothstep(1.3, 1.6, t) + Vector3(0, 0.5 * smoothstep(1.3, 1.6, t), 0)
	h.look_at_from_position(spitze, griff, Vector3.UP, true)
	h.get_child(0).scale.z = spitze.distance_to(griff) + 0.25
	h.scale = Vector3.ONE * (1.0 - smoothstep(1.6, 1.75, t) * 0.95)


func _zeit(z: Array) -> float:
	return foto if foto >= 0.0 else (Time.get_ticks_msec() - int(z[1])) / 1000.0


static func _zug(t: float) -> float:
	return 0.0 if t < 0.4 or t > 1.35 else absf(sin((t - 0.4) / 0.32 * PI)) * 0.6 + 0.4


## player._update_visuals: wer zieht, lehnt sich zurück und hat beide Hände am Stiel
func haltung(p: Node3D) -> void:
	if not zieht.has(p.peer_id) or not is_instance_valid(zieht[p.peer_id][0]):
		return
	var t := _zeit(zieht[p.peer_id])
	var h: Node3D = zieht[p.peer_id][0]
	p.model.rotation.x = -0.34 * _zug(t) if t > 0.34 else 0.22
	var lang: float = h.get_child(0).scale.z
	var inv: Transform3D = p.model.global_transform.affine_inverse()
	p.arm_zu(p.arm_r, inv * (h.global_transform * Vector3(0, 0, lang - 0.15)) - p.vorn)
	p.arm_zu(p.arm_l, inv * (h.global_transform * Vector3(0, 0, lang - 0.5)) - p.vorn)
	p.bew.elle = Vector2.ZERO


@rpc("any_peer", "call_local", "reliable")
func req_graben(i: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or i < 0 or i >= main.t_state.size() or not _grabbar(i) or not darf(s, main.tree_pos(i), WEIT + main.tree_r(i) + 1.5, 350):
		return
	graben[i] = int(graben.get(i, 0)) + 1
	if int(graben[i]) < HIEBE:
		grab_fx.rpc(i, int(graben[i]), s)
		return
	graben[i] = 0
	var was := wuerfeln(randf())
	if int(tief.get(i, 0)) > 0:  # unter dem Stumpf war noch ein Stumpf
		was = "stumpf" if int(tief[i]) < 2 else "gold"
	if was == "stumpf":
		tief[i] = int(tief.get(i, 0)) + 1
	else:
		main.t_state[i] = 3
		weg_[i] = Time.get_ticks_msec() + int(NEU_S * 1000.0)
	var n := int(stand("stumpf").get("n", 0)) + 1
	merke("stumpf", "n", n)
	fund_fx.rpc(i, was, s, int(tief.get(i, 0)), randi() % 3)
	_geben(s, was)
	if n % 25 == 0:
		main._send_team(0, "Ihr habt schon %d Stümpfe ausgegraben. Die Würmer reden über euch!" % n)


## Host: was der Finder bekommt. Geld nur dreimal am Tag, sonst wäre Graben besser als Hacken
func _geben(s: int, was: String) -> void:
	var g: float = 0.0
	match was:
		"karte":
			main._give(s, "karte", 1)
			main._tell(s, "Unter dem Stumpf lag eine Schatzkarte! Mach sie im Rucksack auf.")
		"socke":
			var n := int(stand("socken").get("n", 0)) + 1
			merke("socken", "n", n)
			main._tell(s, "Das ist Socke Nummer %d. Von der zweiten fehlt jede Spur." % n)
		"kokos":
			main._give(s, "kokos", 2)
			main._tell(s, "Ein Eichhörnchen hat hier zwei Kokosnüsse versteckt. Und dann vergessen, wo.")
		"truhe", "gold":
			g = fk.preis(8.0 if was == "gold" else 4.0) if fk.heute_frei(s, "stumpf", 3) else 0.0
			if g > 0.0:
				fk.heute_plus(s, "stumpf")
				main.money += g
				main._tell(s, main.tr("Unter dem Stumpf lag eine kleine Geldkiste!") + "  +%s Geld" % main.fmt(g))
			else:
				main._give(s, "melone", 1)
				main._tell(s, "Diesmal steckt nur eine Melone darin. Wer vergräbt denn so was?")


static func wuerfeln(z: float) -> String:
	var summe := 0
	for f in FUNDE:
		summe += int(f[1])
	z *= summe
	for f in FUNDE:
		z -= int(f[1])
		if z < 0.0:
			return f[0]
	return FUNDE[0][0]


@rpc("authority", "call_local", "reliable")
func grab_fx(i: int, n: int, s: int) -> void:
	if headless or ich_ab(main.tree_pos(i)) > 60.0:
		return
	var o: Vector3 = main.tree_pos(i)
	main.play_sfx("erde", o, 2.0, 0.9 + 0.12 * n)
	main.chips(o + Vector3(0, 0.3, 0), Color(0.36, 0.24, 0.14), 16)
	_erde_fliegt(o, main.tree_r(i), 5)
	if s == main._my_id():
		main.float_text(o + Vector3(0, 1.4, 0), ["Er wackelt!", "Gleich kommt er!"][clampi(n - 1, 0, 1)], Color(1, 0.9, 0.6), 50)


func _erde_fliegt(o: Vector3, r: float, n: int) -> void:
	for k in n:
		var e := ding("Erdklumpen", main, o, randf_range(0.6, 1.2))
		var w := randf() * TAU
		var hin := o + Vector3(cos(w), 0, sin(w)) * (r + randf_range(0.7, 1.7)) + Vector3(0, 0.05, 0)
		bogen(e, o + Vector3(0, 0.3, 0), hin, randf_range(0.9, 1.6), randf_range(0.45, 0.7))
		fort(e, 3.0 + randf())


@rpc("authority", "call_local", "reliable")
func fund_fx(i: int, was: String, s: int, t: int, spruch: int) -> void:
	if was != "stumpf":
		main.t_state[i] = 3
		main._set_tree_visual(i)
	if headless or ich_ab(main.tree_pos(i)) > 60.0:
		return
	var o: Vector3 = main.tree_pos(i)
	var r: float = clampf(main.tree_r(i), 0.3, 1.4)
	var n := Node3D.new()
	main.add_child(n)
	n.position = o
	var p = main._player(s)
	var zu: Vector3 = (main._flat(p.global_position) if p else o + Vector3(0, 0, 1)) - o
	n.rotation.y = atan2(-zu.x, -zu.z)
	main.play_sfx("plumps", o, 3.0, 0.7)
	main.play_sfx("knack", o, 2.0, 0.7)
	main._shake_near(o, 0.2, 9.0)
	_erde_fliegt(o, r, 6 if main.mobile else 11)
	if was != "stumpf":
		ding("Grube", n, Vector3.ZERO, r * 1.5)
	# der Stumpf fliegt mit allen Wurzeln nach hinten weg
	var st := ding("WurzelStumpf", main, o, r * 1.7 * pow(0.62, maxf(0.0, t - (1 if was == "stumpf" else 0))))
	var hin: Vector3 = o - zu.normalized() * (r * 2.0 + 1.6) + Vector3(0, r * 0.7, 0)
	bogen(st, o + Vector3(0, 0.2, 0), hin, 2.2, 0.8, func(): main.play_sfx("plumps", hin, 0.0, 0.8))
	st.create_tween().tween_property(st, "rotation", Vector3(2.2, 0.4, 1.1), 0.8)
	fort(st, 14.0)
	fort(n, 15.0)
	in_sek(0.75, func():
		if is_instance_valid(n):
			_zeig(n, was, t, spruch, o))


func _zeig(n: Node3D, was: String, t: int, spruch: int, o: Vector3) -> void:
	main.play_sfx("pop", o, 2.0)
	match was:
		"wurm":
			for k in 2:
				var w := ding("WurmPapa" if k == 0 else "WurmMama", n, Vector3(-0.3 + 0.6 * k, 0, 0))
				_auftauchen(w, 0.9)
				_wippen(w, 0.18, 0.9 + 0.2 * k)
				in_sek(0.4 + 2.8 * k, func():
					if is_instance_valid(w):
						sagt({"n": w}, 1.15, WURM[spruch][k], 2.7)
						main.play_sfx("quiek", o, -2.0, 1.4 - 0.5 * k))
		"socke":
			var so := ding("Socke", n, Vector3(0, 0.8, 0), 1.4)
			_auftauchen(so, 1.6)
			_wippen(so, 0.4, 0.5)
			main.play_sfx("huiii", o, -4.0, 1.3)
		"maulwurf":
			var m := ding("Maulwurf", n, Vector3.ZERO, 0.85)
			_auftauchen(m, 0.9)
			in_sek(0.5, func():
				if is_instance_valid(m):
					sagt({"n": m}, 1.5, MAULWURF[spruch], 3.6)
					main.play_sfx("grunz", o, 0.0, 1.4))
			in_sek(6.5, func():
				if is_instance_valid(m):
					main.play_sfx("erde", o, 0.0)
					m.create_tween().tween_property(m, "position:y", -1.6, 0.6))
		"stumpf":
			main.float_text(o + Vector3(0, 1.6, 0), "Darunter ist noch ein Stumpf!" if t < 2 else "Und NOCH einer!", Color(1, 0.9, 0.5), 56)
			main.play_sfx("kicher", o, 0.0)
		"karte":
			var ka := MeshInstance3D.new()
			main.item_modell(ka, "karte", 1.0)
			n.add_child(ka)
			_auftauchen(ka, 1.0)
			_drehen(ka)
			main.play_sfx("papier", o, 2.0)
			main.play_sfx("funkeln", o, 0.0)
		"truhe", "gold":
			var tr_: Node3D = fk.teil(n, "campleben", "Truhe", Vector3.ZERO, 0.0, 0.7 if was == "truhe" else 0.4)
			var g := float(tr_.scale.x)
			plopp(tr_, g)
			main.play_sfx("coin", o, 2.0)
			main.confetti_at(o + Vector3(0, 1.0, 0))
			if was == "gold":
				main.float_text(o + Vector3(0, 1.7, 0), "Der kleinste Stumpf der Welt sitzt auf Geld!", Color(1, 0.85, 0.3), 50)
		"echo":
			main.float_text(o + Vector3(0, 1.8, 0), ECHO[spruch][0], Color(1, 1, 1), 60)
			in_sek(1.5, func():
				main.play_sfx("huhu", o + Vector3(0, -1, 0), 2.0, 0.6)
				main.float_text(o + Vector3(0, 0.7, 0), ECHO[spruch][1], Color(0.7, 0.85, 1.0), 48))
		"kokos":
			for k in 2:
				var c := MeshInstance3D.new()
				main.item_modell(c, "kokos", 1.0)
				n.add_child(c)
				c.position = Vector3(-0.25 + 0.5 * k, 0.2, 0)
				_auftauchen(c, 0.35)


func _auftauchen(m: Node3D, hoch: float) -> void:
	var y := m.position.y
	m.position.y = -hoch
	m.create_tween().tween_property(m, "position:y", y, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _wippen(m: Node3D, weite: float, takt_: float) -> void:
	var tw := m.create_tween().set_loops(10)
	tw.tween_property(m, "rotation:z", weite, takt_ * 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(m, "rotation:z", -weite, takt_ * 0.5).set_trans(Tween.TRANS_SINE)


func _drehen(m: Node3D) -> void:
	m.create_tween().set_loops(6).tween_property(m, "rotation:y", TAU, 2.0).from(0.0)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var kam := {}
	for k in 200:
		kam[wuerfeln(k / 200.0)] = true
	if kam.size() != FUNDE.size():
		f.append("stumpf: nicht jeder Fund kommt vor %s" % [kam.keys()])
	var i := -1
	for k in main.t_state.size():
		if main.t_state[k] == 0 and main.t_zone[k] == 1 and main.t_size[k] == 1:
			i = k
			break
	if i < 0:
		return f
	ruhe = true
	var alt := [main.local_player.global_position, main.money, main.inv.duplicate(true), main.prog.get("wald216", {}).duplicate(true), main.t_hp[i], main.prog.get("tag_limit")]
	main.t_state[i] = 1
	main._set_tree_visual(i)
	main.local_player.global_position = main.tree_pos(i) + Vector3(main.tree_r(i) + 1.0, 0.2, 0)
	tief[i] = 2  # sicher kein Stumpf im Stumpf
	for k in HIEBE:
		ms.clear()
		req_graben(i)
	if main.t_state[i] != 3 or not main.tree_teile(i).is_empty() or not weg_.has(i):
		f.append("stumpf: nach drei Hieben noch da (Zustand %d)" % main.t_state[i])
	main.t_state[i] = 1  # Update 223: der Wurzelhaken räumt Stumpf und Stamm weg
	weg_.clear()
	main.spawn_drop(990001, main.tree_pos(i) + Vector3(2, 0.3, 0), "holz", 1, 1)
	var trug: Array = main.carry_list.get(1, []).duplicate()
	main._set_carry_list(1, [])
	main.drop_val[990001] = 10.0
	_holz_weg(1, main.tree_pos(i), 2.4)  # klein, sonst füllen andere Stämme den Rucksack
	if main.drops.has(990001) or int(main.carry.get(1, 0)) < 1:
		f.append("stumpf: Haken lässt Stämme liegen")
	main._set_carry_list(1, trug)
	main.local_player.global_position += Vector3(30, 0, 0)
	main.t_state[i] = 3
	weg_[i] = 0
	takt = 0.0
	_host(0.1)
	if main.t_state[i] != 0 or weg_.has(i):
		f.append("stumpf: nach dem Graben wächst nichts nach")
	wachs[i] = [Time.get_ticks_msec(), 10.0]
	var klein: float = (main.tree_teile(i)[0][1] as Transform3D).basis.y.length()
	wachs[i] = [Time.get_ticks_msec() - 10000, 10.0]
	var ganz: float = (main.tree_teile(i)[0][1] as Transform3D).basis.y.length()
	if klein > ganz * 0.2 or absf(ganz - main.tree_h(i)) > 0.05:
		f.append("stumpf: wächst nicht sichtbar (%.2f bis %.2f von %.2f)" % [klein, ganz, main.tree_h(i)])
	wachs.erase(i)
	main.t_state[i] = 0
	main.t_hp[i] = alt[4]
	main._set_tree_visual(i)
	main.local_player.global_position = alt[0]
	main.money = alt[1]
	main.inv = alt[2]
	main.prog.wald216 = alt[3]
	main.prog.erase("tag_limit")
	if alt[5] != null:
		main.prog["tag_limit"] = alt[5]
	ruhe = false
	return f


func posen() -> void:
	var l := ["wurm", "maulwurf", "socke"]
	for w in l:
		main.shot_posen.append(["stumpf_" + w, func():
			main.day_time = 0.45
			main.draussen.klima.force = "trocken"
			var o: Vector3 = main._at_q(main.trail_angle(1, lerpf(main.ZR[1], main.ZR[2], 0.4)), lerpf(main.ZR[1], main.ZR[2], 0.4))
			var b: Array = main._trees_near(o, 25.0).filter(func(i): return main.t_size[i] == 1)
			b.sort_custom(func(a, c): return main.tree_pos(a).distance_squared_to(o) < main.tree_pos(c).distance_squared_to(o))
			var i: int = b[l.find(w)]
			main.set_tree_states(PackedInt32Array([i]), 1)
			main._pose(main.tree_pos(i) + (o - main.tree_pos(i)).normalized() * 3.4, main.tree_pos(i), -0.25)
			fund_fx(i, w, main._my_id(), 0, 0)
			await get_tree().create_timer(2.2).timeout])
	for bild in [["ramm", 0.2], ["zug", 0.88], ["raus", 1.75], ["buendel", 2.9], ["glatt", 4.6]]:
		main.shot_posen.append(["stumpf_haken_" + bild[0], func():
			main.day_time = 0.45
			main.draussen.klima.force = "trocken"
			var o: Vector3 = main._at_q(main.trail_angle(1, lerpf(main.ZR[1], main.ZR[2], 0.4)), lerpf(main.ZR[1], main.ZR[2], 0.4))
			var b: Array = main._trees_near(o, 45.0)
			b.sort_custom(func(a, c): return main.tree_pos(a).distance_squared_to(o) < main.tree_pos(c).distance_squared_to(o))
			b = b.filter(func(k): return main.tree_pos(k).distance_to(main.tree_pos(b[0])) < 11.0)
			main.set_tree_states(PackedInt32Array(b), 1)
			main._pose(main.tree_pos(b[0]) + (o - main.tree_pos(b[0])).normalized() * 1.9, main.tree_pos(b[0]), -0.3)
			for k in 9:
				main.spawn_drop(980000 + k, main.tree_pos(b[k % b.size()]) + Vector3(1.2, 0.3, 0.6 * (k % 3)), "holz", 2, 1)
			main.wood_store = 0
			var hin: Vector3 = main.tree_pos(b[0])
			aussen(hin + (o - hin).normalized().rotated(Vector3.UP, 1.0) * (4.6 if bild[0] in ["ramm", "zug"] else 7.5) + Vector3(0, 2.0 if bild[0] in ["ramm", "zug"] else 3.4, 0), hin + Vector3(0, 0.6, 0))
			ms.clear()
			zieht.clear()
			if bild[1] < 1.2:  # anhalten, sonst ist er beim Foto schon fertig
				haken_fx(b[0], main._my_id(), PackedInt32Array())
				foto = bild[1]
				await get_tree().create_timer(1.0).timeout
				return
			foto = -1.0
			req_haken(b[0])
			await get_tree().create_timer(bild[1]).timeout])
	for bild in [["ich_ramm", 0.22], ["ich_zug", 0.56], ["ich_ruck", 0.88]]:  # mit eigenen Augen
		main.shot_posen.append(["stumpf_haken_" + bild[0], func():
			main.day_time = 0.45
			var o: Vector3 = main._at_q(main.trail_angle(1, lerpf(main.ZR[1], main.ZR[2], 0.4)), lerpf(main.ZR[1], main.ZR[2], 0.4))
			var b: Array = main._trees_near(o, 45.0)
			b.sort_custom(func(a, c): return main.tree_pos(a).distance_squared_to(o) < main.tree_pos(c).distance_squared_to(o))
			main.set_tree_states(PackedInt32Array([b[0]]), 1)
			main._pose(main.tree_pos(b[0]) + (o - main.tree_pos(b[0])).normalized() * (main.tree_r(b[0]) + 1.3), main.tree_pos(b[0]), -0.45)
			main.local_player.cam.current = true
			for z in zieht.values():
				z[0].queue_free()
			zieht.clear()
			haken_fx(b[0], main._my_id(), PackedInt32Array())
			foto = bild[1]
			await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["stumpf_wachsen", func():
		main.unlocked_zone = maxi(2, main.unlocked_zone)
		var o: Vector3 = main._at_q(main.trail_angle(1, lerpf(main.ZR[1], main.ZR[2], 0.4)), lerpf(main.ZR[1], main.ZR[2], 0.4))
		var b: Array = main._trees_near(o, 18.0)
		main._pose(o, main.tree_pos(b[0]), 0.1)
		for k in b.size():
			wachs[b[k]] = [Time.get_ticks_msec() - 60000 * (k % 9), 680.0]
		await get_tree().create_timer(1.0).timeout])
