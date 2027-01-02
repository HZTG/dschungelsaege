extends "res://dorf_zweit.gd"
## Prüfung zu zweit (Update 200): --host --port=7000 --waechterzwei startet selbst zwei Gäste. Mia löst jeden Trick der Wächter allein mit echter
## Bewegung (laufen, springen, stillstehen, hacken), der Gastgeber steht weit weg und merkt es. Ben kommt mitten in einem Trick dazu, und Mia geht
## pitschnass mitten im nächsten. Vorher drücken beide an allen sieben späten Gebäuden wirklich [E] (WAECHTERZWEI ...).

const BAUTEN := ["kugelbahn", "wolkenmaschine", "nussknacker", "seifenblasen", "spiegelhaus", "minicamp", "spieluhr"]

var tk: Node                   # waechter_trick.gd
var halte := false             # Host: der Trick wird nicht alt, bis Ben da ist
var tippen := 0                # Host: so oft hat ein Häuschen gehüpft
var gesehen := []              # Host: laufende Tricks seit dem letzten Mal


func _init() -> void:
	lauf = "waechterzwei"


func _process(_delta: float) -> void:
	if fk == null or not multiplayer.is_server():
		return
	main.day_time = tag
	main.waechter.atk_acc = 0.0   # die Wellen und Nüsse prüft der Selbsttest
	if tk.art != "" and not tk.art in gesehen:
		gesehen.append(tk.art)
	if fk.minicamp.pause > 0.0:
		tippen += 1
	if halte:
		tk.t = minf(tk.t, 5.0)


func _bereit() -> void:
	fk = main.funktionen
	tk = main.waechter.trick
	fk.orte_alle = true
	main.cfg.tut = 99
	for b in BAUTEN:
		fk.get(b).headless = false
	main.local_player.set_meta("reel", true)
	if not main.local_player.first_person:
		main.local_player.toggle_view()


# ---------------------------------------------------------------- Host

func _host() -> void:
	_bereit()
	main.unlocked_zone = main.MAX_ZONE
	main.tool_level = 12
	main.waechter.spawn_acc = 1e9   # sonst stellt das Spiel selbst einen dazu
	for b in BAUTEN:
		main.prog.get_or_add("gebaut", {})[main.baustellen.name_zu[str(fk.get(b).name)]] = true
	main.sync_prog.rpc(main.prog)
	await _bis("alle sieben Gebäude stehen", func(): return BAUTEN.all(func(b): return fk.get(b).steht()), 30.0)
	var mia: int = await _dazu("a", "Mia", 1)
	if mia == 0:
		return
	var nur := ""   # --nur=sterne,wolke: nur diese Tricks, ohne Gebäude
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--nur="):
			nur = arg.trim_prefix("--nur=")
	if nur == "":
		await _bauten(mia)
	main.unlocked_zone = 2
	await _setzen(main._flat(main.CENTER) + Vector3(0, 0.3, 6))
	for a in tk.ARTEN:
		if nur == "" or a in nur.split(","):
			await _art(a, mia)
	# Ben kommt dazu, während die Trommeln wackeln und eine schon geschafft ist
	var sid: int = await _waechter("trommel")
	halte = true
	tk.start(sid)
	weiter.rpc_id(mia, "eine:%d" % sid)
	await _bis("Mia schafft eine Trommel", func(): return tk.x.size() == 1, 25.0)
	var ben: int = await _dazu("b", "Ben", 2)
	if ben == 0:
		return
	await _dann(ben, "stand:%s" % JSON.stringify([tk.art, tk.n, tk.x.size(), tk.orte.size()]))
	halte = false
	await _dann(ben, "loes:trommel:%d" % sid, 40.0)
	_pruef(tk.art == "" and tk.verdutzt > 0.0, "Ben macht die Trommeln fertig, die Mia angefangen hat")
	# Mia ist nass und geht. Ben muss es allein schaffen
	sid = await _waechter("hitzkopf")
	halte = true
	tk.start(sid)
	weiter.rpc_id(mia, "nass:%d" % sid)
	await _bis("Mia ist pitschnass", func(): return mia in tk.x, 25.0)
	weiter.rpc_id(mia, "weg")
	await _bis("Mia ist weg", func(): return main._player(mia) == null, 40.0)
	halte = false
	await _dann(ben, "loes:hitzkopf:%d" % sid, 40.0)
	_pruef(tk.art == "" and tk.verdutzt > 0.0, "der Hitzkopf wartet nicht auf Mia, Ben löscht ihn allein")
	# Keiner tut etwas: der Trick hört von allein auf
	await _dann(ben, "still")
	sid = await _waechter("lichter")
	tk.start(sid)
	await _bis("ohne Hilfe hört der Trick von allein auf", func(): return tk.art == "" and not main.waechter.schild_an, 32.0)
	await _dann(ben, "aus")
	weiter.rpc_id(ben, "weg")
	await _bis("beide Gäste sind durch", func(): return fertig == 2, 30.0)


func _waechter(a: String) -> int:
	for id in main.specials.keys():
		if main.specials[id].type in ["waechter", "knoten"]:
			main.fell_special.rpc(id, Vector3.FORWARD)
	tk.ende()
	tk.verdutzt = 0.0
	tk.erzwungen = [a]
	await _warte(0.5)
	return main._spawn_random_special("waechter", main.waechter.waechter_pos(3))


## Mia hackt, der Trick geht von selbst los wie im Spiel, sie löst ihn
func _art(a: String, gast: int) -> void:
	var sid: int = await _waechter(a)
	var s: Dictionary = main.specials[sid]
	s.max = 1e15
	s.hp = 1e15
	gesehen = []
	main.waechter.schild_acc = main.waechter.SCHILD_S - 1.0
	weiter.rpc_id(gast, "kampf:%s:%d" % [a, sid])
	await _bis("%s: der Trick geht beim Hacken los" % a, func(): return a in gesehen or a == "wurzel" and main.waechter.schild_an, 15.0)
	var t0 := Time.get_ticks_msec()
	await _bis("%s: Mia löst ihn allein" % a, func(): return getan.get(gast, "") == "kampf:%s:%d" % [a, sid], 45.0)
	var sek := (Time.get_ticks_msec() - t0) / 1000.0
	_pruef(tk.art == "" and not main.waechter.schild_an and (a == "wurzel" or tk.verdutzt > 0.0) and main.waechter.schild_mult("waechter", gast) >= 1.0,
		"%s: der Gastgeber merkt es nach %.1f s (noch %d)" % [a, sek, tk.n])


# ---------------------------------------------------------------- Gebäude

func _bauten(gast: int) -> void:
	for b in BAUTEN:
		await _benutzen(b)
		await _ruhe(b)
		await _dann(gast, "bau:" + b, 60.0)
		_pruef(_wirkt(b, gast), "%s: Mia drückt [E], beim Gastgeber passiert es" % b)
		await _ruhe(b)
		if b == "spieluhr":
			_pruef(fk.spieluhr.gaeste.is_empty() and fk.spieluhr.lz < 0.0, "spieluhr: am Ende steigt jeder ab %s" % [fk.spieluhr.gaeste])


## Vorspulen, damit der Nächste davor alles neu anfangen kann. Der Gast bekommt den Stand alle zwei Sekunden
func _ruhe(b: String) -> void:
	await _warte(0.5)
	await _setzen(fk.get(b).welt(Vector3(0, 0.3, -9)))
	for i in 800:
		fk.get(b).lauf(0.1)
	tippen = 0
	await _warte(2.5)


## Hat b das getan, was der letzte [E] von wer sollte?
func _wirkt(b: String, wer: int) -> bool:
	var m: Node = fk.get(b)
	match b:
		"kugelbahn": return m.zeile > 0
		"wolkenmaschine": return m.wolken.size() > 0
		"nussknacker": return m.hatten().size() > 0
		"seifenblasen": return m.blasen.has(wer)
		"spiegelhaus": return m.formen.has(wer) and main._player(wer).form != Vector3.ONE
		"minicamp": return m.pause > 0.0 or not m.hopser.is_empty() or tippen > 0
		"spieluhr": return m.lz >= 0.0
	return false


func _am(m: Node, stand: Vector3, blick: Vector3, soll: String) -> bool:
	return await _druecke(m.welt(stand), m.welt(blick), "\"%s\"" % soll)


## Wie ein Spieler davor stehen und [E] drücken, bis etwas passiert
func _benutzen(b: String) -> void:
	var m: Node = fk.get(b)
	var ich: int = main._my_id()
	match b:
		"kugelbahn":
			var z0: int = m.zeile
			await _am(m, Vector3(-0.6, 0.3, -5.6), m.KORB + Vector3(0, 0.6, 0), "kugel")
			await _bis("kugelbahn: die Kugel rollt", func(): return m.zeile != z0 and m.kugeln.size() > 0, 4.0)
		"wolkenmaschine":
			var n0: int = m.wolken.size()
			for i in m.PUMPEN:
				await _am(m, Vector3(2.1, 0.3, -3.6), m.BALG + Vector3(0, 1.0, 0), "pumpen")
				await _warte(0.6)
			await _bis("wolkenmaschine: nach fünf Stößen fliegt eine Wolke", func(): return m.wolken.size() > n0, 4.0)
		"nussknacker":
			await _am(m, Vector3(1.9, 0.3, -4.2), m.KORB + Vector3(0, 0.8, 0), "nuss")
			await _bis("nussknacker: die Nuss steckt im Maul", func(): return m.voll_, 4.0)
			await _warte(1.0)
			await _am(m, Vector3(-2.4, 0.3, -3.2), m.HEBEL + Vector3(-0.3, 1.2, 0), "hebel")
			await _bis("nussknacker: er knackt sie", func(): return m.knack_t > m.T_RAUS, 6.0)
		"seifenblasen":
			await _am(m, Vector3(0, 0.3, -4.4), Vector3(0, 1.0, -1.2), "blase")
			await _bis("seifenblasen: in der Blase", func(): return m.blasen.has(ich), 4.0)
			await _bis("seifenblasen: das Bild der Blase ist da", func(): return m.kugeln.has(ich), 2.0)
		"spiegelhaus":
			await _am(m, Vector3(m.spiegel_x(1), 0.3, -2.9), Vector3(m.spiegel_x(1), 1.7, m.GLAS), "form")
			await _bis("spiegelhaus: jetzt bin ich dick", func(): return main.local_player.form == m.FORMEN[1][1], 4.0)
		"minicamp":
			await _bis("minicamp: Häuser stehen auf dem Tisch", func(): return m.haeuser.size() > 20, 5.0)
			var h: Array = m.haeuser[0]
			for k in m.haeuser:
				if k[2].z < h[2].z:
					h = k
			await _am(m, Vector3(h[2].x, 0.3, -3.9), h[2] + Vector3(0, 0.1, 0), "tippen")
			await _bis("minicamp: das Häuschen hüpft", func(): return not m.hopser.is_empty(), 4.0)
		"spieluhr":
			var vorn: Array = range(m.plaetze).map(func(i): return m.sitz(i))   # die Scheibe hat sich gedreht
			vorn.sort_custom(func(p, q): return p.z < q.z)
			await _am(m, Vector3(vorn[0].x, 0.3, -4.4), vorn[0] + Vector3(0, 0.6, 0), "rein")
			await _bis("spieluhr: sitzt", func(): return m.gaeste.has(ich), 4.0)
			for i in m.KURBELN:
				await _warte(0.6)
				main.interact.suche()
				main._interact()
			await _bis("spieluhr: vom Sitz aus gekurbelt, sie spielt", func(): return m.lz >= 0.0, 4.0)


# ---------------------------------------------------------------- Gäste

func _gast() -> void:
	multiplayer.server_disconnected.connect(get_tree().quit)
	_bereit()
	main.waechter.trick.w.headless = false
	var fertige := ""
	while schritt != "weg":
		if schritt == fertige or schritt == "":
			await _warte(0.1)
			continue
		fertige = schritt
		var d := fertige.split(":", true, 1)
		var e := (d[1] if d.size() > 1 else "").split(":")
		match d[0]:
			"bau":
				await _benutzen(e[0])
			"kampf":
				await _hacken(int(e[1]))
				await _loesen(e[0], int(e[1]))
			"loes":
				await _loesen(e[0], int(e[1]))
			"eine", "nass":
				await _zum_ring(int(e[0]))
				await _schritt_loesen(int(e[0]))
			"stand":
				var soll: Array = JSON.parse_string(d[1])
				await _bis("Ben sieht den laufenden Trick %s" % [soll], func(): return tk.art == soll[0] and tk.n == int(soll[1]) and tk.x.size() == int(soll[2]) and tk.orte.size() == int(soll[3]) and tk.teile.size() == int(soll[3]) and main.waechter.schild_an, 5.0)
			"still":
				await _setzen(main._flat(main.CENTER) + Vector3(3, 0.3, 6))
			"aus":
				_pruef(tk.art == "" and tk.teile.is_empty() and not main.waechter.schild_an, "beim Gast ist auch alles weggeräumt")
		fertig_mit.rpc_id(1, fertige)


## Am Stamm hacken, bis er sich etwas einfallen lässt
func _hacken(sid: int) -> void:
	await _bis("der Wächter steht", func(): return main.specials.has(sid), 5.0)
	var s: Dictionary = main.specials[sid]
	await _setzen(s.pos + (main._flat(main.CENTER) - main._flat(s.pos)).normalized() * (float(s.r) + 2.8) + Vector3(0, 0.3, 0))
	var t := 15.0
	while tk.art == "" and not main.waechter.schild_an and t > 0.0:
		main.req_chop_special.rpc_id(1, sid, false)
		await _warte(0.3)
		t -= 0.3


## Nur zum Anfangen: gleich in die Nähe
func _zum_ring(sid: int) -> void:
	await _bis("der Trick läuft auch hier", func(): return tk.art != "" and main.specials.has(sid), 5.0)
	var s: Dictionary = main.specials[sid]
	await _setzen(s.pos + (main._flat(main.CENTER) - main._flat(s.pos)).normalized() * 8.0 + Vector3(0, 0.3, 0))


func _loesen(a: String, sid: int) -> void:
	var s: Dictionary = main.specials[sid]
	if main._flat(main.local_player.global_position).distance_to(main._flat(s.pos)) > 25.0:
		await _zum_ring(sid)
	var t0 := Time.get_ticks_msec()
	while (tk.art != "" or main.waechter.schild_an) and Time.get_ticks_msec() - t0 < 40000:
		await _schritt_loesen(sid)
		await get_tree().physics_frame   # wer schon richtig steht, wartet
	_pruef(tk.art == "" and (a == "wurzel" or tk.verdutzt > 0.0), "%s ist gelöst, nach %.1f s" % [a, (Time.get_ticks_msec() - t0) / 1000.0])


## Das Nächste, was ein Mensch jetzt täte
func _schritt_loesen(sid: int) -> void:
	var s: Dictionary = main.specials[sid]
	var lp: Node3D = main.local_player
	var ich: int = main._my_id()
	var n0: int = tk.n
	match tk.art:
		"", "versteck":  # Wurzel-Knoten, oder die Knospe, die kichert
			var kn: Array = main.waechter.knoten_ids()
			if kn.is_empty():
				await _warte(0.1)
				return
			var kid: int = int(tk.x[0]) if tk.art == "versteck" else kn[0]
			if not main.specials.has(kid):
				await _warte(0.1)
				return
			await _gehen(main.specials[kid].pos, 2.2)
			for i in 40:
				if not main.specials.has(kid):
					return
				main.req_chop_special.rpc_id(1, kid, false)
				await _warte(0.3)
		"trommel":
			for i in tk.orte.size():
				if not i in tk.x:
					await _gehen(tk.orte[i], 2.6)
					Input.action_press("jump")
					await _gehen(tk.orte[i], 0.4, 1.0)
					Input.action_release("jump")
					await _warte(0.4)
					return
		"eicheln":
			for i in tk.orte.size():
				if not i in tk.x:
					await _gehen(tk.eichel(s, i), 0.4, 0.15)
					return
		"panzer":
			var hin: float = tk._winkel(s, lp)
			print("DBG %.2f r=%.2f hin=%.0f schild=%.0f n=%d v=%.1f" % [tk.t, main._flat(lp.global_position).distance_to(main._flat(s.pos)), rad_to_deg(hin), rad_to_deg(float(tk.x[0])), tk.n, lp.velocity.length()])
			if absf(angle_difference(float(tk.x[0]), hin)) > deg_to_rad(140.0) or lp.global_position.distance_to(s.pos) < float(s.r) + 3.4 and tk.hinten(s, lp):   # erst ganz herum, dann hin
				await _gehen(s.pos, float(s.r) + 2.8, 1.0)
				if tk.hinten(s, lp):
					main.req_chop_special.rpc_id(1, sid, false)
					await _warte(0.15)
			else:
				var w: float = hin - 0.5 * signf(angle_difference(hin, float(tk.x[0])))
				await _gehen(s.pos + Vector3(sin(w), 0, cos(w)) * (float(s.r) + 2.9), 0.5, 0.2)
		"wolke":
			var w: float = tk._winkel(s, lp) + 0.5
			await _gehen(s.pos + Vector3(sin(w), 0, cos(w)) * (float(s.r) + 5.0), 0.5, 0.2)
		"starr":
			await _warte(0.2)
		"hitzkopf":
			if ich in tk.x:
				await _gehen(s.pos, float(s.r) + 3.0, 4.0)
			else:
				var o: Array = tk.orte.duplicate()
				o.sort_custom(func(p, q): return p.distance_to(main._flat(lp.global_position)) < q.distance_to(main._flat(lp.global_position)))
				await _gehen(o[0], 1.0)
			await _warte(0.2)
		"lichter":
			await _gehen(tk.orte[int(tk.x[0])], 0.8)
			await _warte(0.2)
		"sterne":
			if tk.orte.is_empty():
				await _warte(0.1)
			else:
				await _gehen(tk.orte[0], 0.6, 0.5)
	if tk.n < n0 and tk.n > 0:
		print("WAECHTERZWEI %s noch %d" % [tk.art, tk.n])


## Hingehen bis auf nah Meter, um den Stamm in der Mitte und um Hindernisse herum
func _gehen(p: Vector3, nah: float, sek := 6.0) -> void:
	var lp: Node3D = main.local_player
	var war: Vector3 = lp.global_position
	var seit := 0.0
	var seite := 0.0
	Input.action_press("move_forward")
	while sek > 0.0 and main._flat(p - lp.global_position).length() > nah:
		var d: Vector3 = main._flat(p - lp.global_position)
		var sid: int = main.waechter._waechter_id()
		if sid >= 0:   # der Stamm steht im Weg
			var m: Vector3 = main._flat(main.specials[sid].pos - lp.global_position)
			var r: float = float(main.specials[sid].r) + 2.6
			if m.length() < d.length() and m.length() < r + 3.0 and m.normalized().dot(d.normalized()) > 0.3:
				d = m.rotated(Vector3.UP, (1.0 if m.cross(d).y > 0.0 else -1.0) * asin(minf(1.0, r / m.length())))
		if seit > 0.35:   # hängt an einem Baum: ein Stück zur Seite
			seit = 0.0
			seite = 0.5
			war = lp.global_position
		if seite > 0.0:
			d = d.rotated(Vector3.UP, 1.2)
		lp.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		sek -= dt
		seite -= dt
		seit = seit + dt if lp.global_position.distance_to(war) < 0.5 else 0.0
		if seit == 0.0:
			war = lp.global_position
	Input.action_release("move_forward")
