extends Node
## Update 125 Gärtnerei & Baumhaus: ein Gewächshaus mit Hochbeeten und daneben ein Baumhaus auf Stelzen.
## Gärtnerei: 6 Hochbeete (Bananen, Kokos, Melonen). [E] pflanzen, [E] gießen (schneller), [E] ernten.
##   Die Pflanzen wachsen sichtbar: Keimling, Busch, Busch mit Früchten. Gärtnerin Rosi gießt mit ihrer Kanne.
## Baumhaus: [E] an der Leiter klettert hoch. Oben: Fernrohr ([E] Rundblick mit Zoom) und Hängematte
##   ([E] ausruhen: +10 % Schaden für 12 Minuten). Ein Rückzugsort mit Aussicht über das Camp.
## Daten: main.prog.garten {beete: [{start, gegossen}]} (start 0 = leer).

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const PLATZ := AABB(Vector3(-6.3, 0.1, -4.6), Vector3(13.2, 15.4, 9.2))
const BEETE := [Vector3(-4.4, 0, -2.2), Vector3(-1.6, 0, -2.2), Vector3(-4.4, 0, 0.0), Vector3(-1.6, 0, 0.0), Vector3(-4.4, 0, 2.2), Vector3(-1.6, 0, 2.2)]
const ARTEN := ["banane", "banane", "kokos", "kokos", "melone", "melone"]
const FRUCHT := {"banane": "Banane", "kokos": "Kokos", "melone": "Melone"}
const WACHS := 480.0
const WACHS_NASS := 320.0
const ERNTE := 3
const LEITER := Vector3(2.0, 0, -2.6)
const OBEN := Vector3(2.0, 6.7, -1.9)
const FERNROHR := Vector3(5.8, 6.625, -1.5)
const MATTE := Vector3(3.5, 6.625, -0.2)
const MATTE_SEK := 720.0
const STAMM := Vector3(3.5, 0, 3.4)
const GLB := "wohnen"  # art/wohnen.py
const LATERNEN := [Vector3(1.95, 8.6, 0.85), Vector3(5.3, 8.6, 0.85), Vector3(1.3, 6.36, -1.5), Vector3(5.7, 6.36, -1.5)]
const SCHAUKEL := Vector3(4.7, 6.36, -0.3)
const AUFZUG := Vector3(5.55, 8.74, -3.05)

var node: Node3D
var pflanzen: Array = []     # je Beet {n, busch, keim, fruechte: [], erde}
var rosi: Dictionary = {}
var rosi_ziel := 0
var rosi_warte := 2.0
var fernrohr_an := false
var fov_alt := 70.0
var klettern := false
var wippt: Array = []        # [Teil, Achse, Ausschlag, Tempo]: Laternen und Schaukel
var eimer: Node3D
var eimer_seil: Node3D
var platz_t := 0.0
var platziert := 0
var tick := 0.0


func beete() -> Array:
	var g: Dictionary = main.prog.get("garten", {})
	var b: Array = g.get("beete", [])
	while b.size() < BEETE.size():
		b.append({"start": 0.0, "gegossen": false})
	g["beete"] = b
	main.prog["garten"] = g
	return b


func jetzt() -> float:
	return main.zeit()


## 0 = leer, sonst 0..1 Wachstum (1 = reif)
func stand(i: int) -> float:
	var b: Dictionary = main.prog.get("garten", {}).get("beete", [])[i] if main.prog.get("garten", {}).get("beete", []).size() > i else {}
	if b.is_empty() or float(b.get("start", 0.0)) <= 0.0:
		return 0.0
	var dauer: float = WACHS_NASS if bool(b.get("gegossen", false)) else WACHS
	return clampf((jetzt() - float(b.start)) / dauer, 0.01, 1.0)


func gegossen(i: int) -> bool:
	var bb: Array = main.prog.get("garten", {}).get("beete", [])
	return bb.size() > i and bool(bb[i].get("gegossen", false))


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_beet(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= BEETE.size():
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, node.global_transform * BEETE[i] if node else Vector3.ZERO, 2.6):
		return
	var b: Array = beete()
	var st := stand(i)
	var was := ""
	if st <= 0.0:
		b[i] = {"start": jetzt(), "gegossen": false}
		was = "pflanzen"
	elif st < 1.0:
		if bool(b[i].gegossen):
			main._tell(s, "Rosi: \"Schon gegossen! Noch %d Sekunden.\"" % int((1.0 - st) * WACHS_NASS))
			return
		# gießen: der Rest wächst schneller, ohne dass schon Gewachsenes verloren geht
		var t0: float = jetzt() - st * WACHS_NASS
		b[i] = {"start": t0, "gegossen": true}
		was = "giessen"
	else:
		var n := ERNTE + (1 if bool(b[i].gegossen) else 0)
		main._give(s, ARTEN[i], n)
		b[i] = {"start": 0.0, "gegossen": false}
		main._tell(s, "Rosi: \"Was für eine Ernte!\"  +%d %s" % [n, str(main.ITEMS[ARTEN[i]].name)])
		fk.ereignis(s, "ernte")
		was = "ernten"
	main.sync_prog.rpc(main.prog)
	beet_fx.rpc(i, was)


@rpc("authority", "call_local", "reliable")
func beet_fx(i: int, was: String) -> void:
	if headless or node == null:
		return
	var p: Vector3 = node.global_transform * (BEETE[i] + Vector3(0, 0.6, 0))
	if was != "ernten":
		fk.gartenleben.wuchs(i)  # Update 224: man sieht es hochschießen
	match was:
		"pflanzen":
			main.chips(p, Color(0.45, 0.3, 0.15), 8)
			main.play_sfx("step_erde", p, -2.0)
		"giessen":
			main.chips(p + Vector3(0, 0.6, 0), Color(0.4, 0.65, 1.0), 14)
			main.play_sfx("platsch", p, -6.0, 1.4)
			rosi_ziel = i
		"ernten":
			main.chips(p, Color(1, 0.85, 0.3), 12)
			main.play_sfx("erde", p, 4.0)
	_sagen(rosi, {"pflanzen": "Schön tief rein damit!", "giessen": "Wasser marsch!", "ernten": "Lecker! Gleich neu pflanzen?"}[was])


@rpc("any_peer", "call_local", "reliable")
func req_matte() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or p.global_position.y < 5.0 or p.global_position.distance_to(node.global_transform * MATTE) > 6.0:
		return
	fk.buff(s, "baumhaus", MATTE_SEK)
	main._tell(s, "Ausgeschlafen im Baumhaus: +10 % Schaden für 12 Minuten.")
	matte_fx.rpc()


@rpc("authority", "call_local", "reliable")
func matte_fx() -> void:
	if headless or node == null:
		return
	var p: Vector3 = node.global_transform * (MATTE + Vector3(0, 1.0, 0))
	main.float_text(p + Vector3(0, 0.8, 0), "Zzz...", Color(0.8, 0.9, 1.0), 60)
	main.play_sfx("stoff", p, -6.0, 0.8)


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	node = Node3D.new()
	node.name = "Gaertnerei"
	node.set_meta("camp_ding", true)
	main.add_child(node)
	# Update 149: Gewächshaus mit Sonnenblume (art/wohnen.py), Mauer und Glas halten den Spieler auf, vorn die Tür
	fk.teil(node, GLB, "GwHaus", Vector3.ZERO)
	fk.teil(node, GLB, "GwGlas", Vector3.ZERO).material_override = fk.glas()
	fk.schild(node, "GÄRTNEREI", Vector3(-3.0, 2.78, -3.67), 78, Color(0.3, 0.18, 0.08))
	for i in BEETE.size():
		var bp: Vector3 = BEETE[i]
		fk.teil(node, GLB, "GwBeet", bp)
		var e = fk.teil(node, GLB, "GwErde", bp)
		fk.schild(node, str(main.ITEMS[ARTEN[i]].name).to_upper(), bp + Vector3(0, 0.34, -0.8), 38, Color(0.3, 0.18, 0.08))
		var pn := Node3D.new()
		pn.position = bp + Vector3(0, 0.32, 0)
		node.add_child(pn)
		var keim = fk.teil(pn, "pflanzen", "Farn", Vector3.ZERO, float(i), 0.5)
		var busch = fk.teil(pn, "pflanzen", "Busch", Vector3.ZERO, float(i) * 1.3, 0.6)
		var fr := []
		for k in 3:
			var w := float(k) * TAU / 3.0 + 0.5
			fr.append(fk.teil(pn, "fruechte", FRUCHT[ARTEN[i]], Vector3(cos(w) * 0.42, 0.55, sin(w) * 0.38), w, 0.3))
		pflanzen.append({"n": pn, "keim": keim, "busch": busch, "fruechte": fr, "erde": e})
	fk.kollision(node, [[Vector3(6.0, 2.4, 0.08), Vector3(-3.0, 1.2, 3.5)], [Vector3(0.08, 2.4, 6.92), Vector3(-5.96, 1.2, 0)], [Vector3(0.08, 2.4, 6.92), Vector3(-0.04, 1.2, 0)],
		[Vector3(2.4, 2.4, 0.08), Vector3(-4.8, 1.2, -3.5)], [Vector3(2.4, 2.4, 0.08), Vector3(-1.2, 1.2, -3.5)]])
	rosi = _figur("helfer", "Helfer7", Vector3(-3.0, 0, -1.1))
	main.laufregel.dazu(rosi.n, 1.3)
	fk.teil(rosi.n, "camp2", "Kanne", Vector3(0.42, 0.55, -0.1), 0.0, 0.6)
	_baumhaus()
	_platz()


## Update 149: echtes Baumhaus aus art/wohnen.py. Die Kollision passt zu Plattform, Seil-Geländer, Hütte, Stamm und Stelzen dort.
func _baumhaus() -> void:
	for k in ["BhStamm", "BhKrone", "BhHuette"]:
		fk.teil(node, GLB, k, Vector3.ZERO)
	fk.teil(node, GLB, "BhLeiter", LEITER)
	fk.teil(node, GLB, "BhFernrohr", FERNROHR)
	fk.teil(node, GLB, "BhMatte", MATTE)
	for p in LATERNEN:
		wippt.append([fk.teil(node, GLB, "BhLaterne", p), "z", 0.07, 1.3])
	wippt.append([fk.teil(node, GLB, "BhSchaukel", SCHAUKEL), "x", 0.13, 1.15])
	eimer = fk.teil(node, GLB, "BhEimer", AUFZUG)
	eimer_seil = fk.teil(node, GLB, "BhSeil", AUFZUG)
	_aufzug(0.0)
	fk.schild(node, "BAUMHAUS", Vector3(4.25, 6.18, -2.69), 80, Color(0.3, 0.18, 0.08))
	fk.kollision(node, [[Vector3(6.0, 0.25, 5.0), Vector3(3.5, 6.5, 0)], [Vector3(6.0, 0.25, 1.8), Vector3(3.5, 6.5, 3.4)], [Vector3(1.6, 10.0, 1.6), STAMM + Vector3(0, 5.0, 0)],
		[Vector3(3.3, 3.0, 2.2), Vector3(3.5, 8.1, 2.55)], [Vector3(2.2, 3.0, 3.3), Vector3(3.5, 8.1, 2.55)],
		[Vector3(1.0, 0.9, 0.08), Vector3(1.0, 7.075, -2.46)], [Vector3(4.0, 0.9, 0.08), Vector3(4.5, 7.075, -2.46)],
		[Vector3(0.08, 0.9, 6.7), Vector3(0.54, 7.075, 0.93)], [Vector3(0.08, 0.9, 6.7), Vector3(6.46, 7.075, 0.93)], [Vector3(6.0, 0.9, 0.08), Vector3(3.5, 7.075, 4.26)],
		[Vector3(0.3, 6.4, 0.3), Vector3(0.8, 3.2, -2.2)], [Vector3(0.3, 6.4, 0.3), Vector3(6.2, 3.2, -2.2)],
		[Vector3(0.3, 6.4, 0.3), Vector3(0.8, 3.2, 2.2)], [Vector3(0.3, 6.4, 0.3), Vector3(6.2, 3.2, 2.2)]])


## Der Eimer fährt langsam rauf und runter, oben und unten macht er kurz Pause
func _aufzug(t: float) -> void:
	eimer.position.y = lerpf(0.8, 7.7, smoothstep(-0.7, 0.7, sin(t * 0.4 - PI / 2)))
	eimer_seil.scale.y = AUFZUG.y - eimer.position.y


func _figur(glb: String, mesh: String, pos: Vector3) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	node.add_child(n)
	var k = fk.teil(n, glb, mesh, Vector3.ZERO)
	return {"n": n, "k": k, "blase": fk.blase(n, 2.0), "ruf": 0.0}


func _sagen(f: Dictionary, text: String) -> void:
	if f.is_empty() or headless:
		return
	(f.blase as Label3D).text = text
	f.ruf = 4.0


func _platz() -> void:
	fk.platz(node, PLATZ, [26.0, 30.0, 34.0, 38.0, 43.0, 48.0, 54.0], platziert >= 2)


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 11.0) or (platziert == 1 and platz_t > 13.5):
		platziert += 1
		_platz()
	if headless:
		return
	if fernrohr_an:
		_fernrohr_tick()
	if not fk.nah(node, 45.0):
		return
	tick -= delta
	if tick <= 0.0:  # Wachstum: 4x pro Sekunde reicht
		tick = 0.25
		_wachsen()
	_rosi(delta)
	var t := Time.get_ticks_msec() * 0.001
	for i in wippt.size():
		(wippt[i][0] as Node3D).rotation[wippt[i][1]] = sin(t * float(wippt[i][3]) + i) * float(wippt[i][2])
	_aufzug(t)
	var z := _ziel()
	if not z.is_empty():
		_karte(z)


func _wachsen() -> void:
	for i in pflanzen.size():
		var pf: Dictionary = pflanzen[i]
		var st := stand(i)
		var keim: Node3D = pf.keim
		var busch: Node3D = pf.busch
		keim.visible = st > 0.0 and st < 0.3
		keim.scale = Vector3.ONE * lerpf(0.25, 0.6, clampf(st / 0.3, 0.0, 1.0))
		busch.visible = st >= 0.3
		busch.scale = Vector3.ONE * lerpf(0.35, 0.75, clampf((st - 0.3) / 0.7, 0.0, 1.0))
		for k in 3:
			var fr: Node3D = pf.fruechte[k]
			fr.visible = st >= 0.65
			var reif: float = clampf((st - 0.65) / 0.35, 0.0, 1.0)
			fr.scale = Vector3.ONE * lerpf(0.1, 0.3, reif)
			fr.position.y = 0.55 * busch.scale.y / 0.75
		(pf.erde as MeshInstance3D).mesh = main.glb_mesh("res://models/%s.glb" % GLB, "GwErdeNass" if gegossen(i) and st < 1.0 else "GwErde")
		if st >= 1.0:  # reif: Früchte wippen
			busch.rotation.z = sin(Time.get_ticks_msec() * 0.003 + i) * 0.04


func _rosi(delta: float) -> void:
	if rosi.is_empty():
		return
	var n: Node3D = rosi.n
	var ziel: Vector3 = BEETE[rosi_ziel] + Vector3(0.0, 0, -1.05)
	if absf(ziel.z - n.position.z) > 0.2:  # erst in den Mittelgang, nie quer durch die Beete
		ziel = Vector3(-3.0, 0, n.position.z) if absf(n.position.x + 3.0) > 0.1 else Vector3(-3.0, 0, ziel.z)
	var d: Vector3 = ziel - n.position
	d.y = 0
	if d.length() > 0.08:
		n.position += d.normalized() * minf(d.length(), delta * 0.8)
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 6.0))
		(rosi.k as Node3D).position.y = absf(sin(Time.get_ticks_msec() * 0.008)) * 0.05
	else:
		n.rotation.y = lerp_angle(n.rotation.y, PI, minf(1.0, delta * 4.0))  # zum Beet (+Z) schauen
		rosi_warte -= delta
		if rosi_warte <= 0.0:
			rosi_warte = randf_range(5.0, 10.0)
			rosi_ziel = randi() % BEETE.size()
	rosi.ruf = maxf(0.0, float(rosi.ruf) - delta)
	(rosi.blase as Label3D).visible = float(rosi.ruf) > 0.0


## ["beet", i] / ["hoch"] / ["runter"] / ["fernrohr"] / ["matte"] / []
func _ziel() -> Array:
	var lp = main.local_player
	if node == null or lp == null or klettern:
		return []
	var oben: bool = lp.global_position.y > 5.0
	if oben:
		if main._flat(lp.global_position).distance_to(main._flat(node.global_transform * OBEN)) < 1.6:
			return ["runter"]
		if fk.schaut(node.global_transform * (FERNROHR + Vector3(0, 0.9, 0)), 2.6, 0.85):
			return ["fernrohr"]
		if fk.schaut(node.global_transform * (MATTE + Vector3(0, 0.9, 0)), 3.0, 0.8):
			return ["matte"]
		return []
	if fk.schaut(node.global_transform * (LEITER + Vector3(0, 1.5, 0)), 2.8, 0.75):
		return ["hoch"]
	var b: int = main.interact.bester(BEETE.map(func(p): return [node.global_transform * (p + Vector3(0, 0.4, 0)), 2.6, 0.93]))
	return ["beet", b] if b >= 0 else []


func target(_pos: Vector3) -> Array:
	return _ziel()


func prompt(t: Array) -> String:
	match str(t[0]):
		"hoch":
			return "[E] Ins Baumhaus klettern"
		"runter":
			return "[E] Runterklettern"
		"fernrohr":
			return "[E] Durchs Fernrohr schauen"
		"matte":
			return "[E] In der Hängematte ausruhen"
		"beet":
			var st := stand(int(t[1]))
			if st <= 0.0:
				return "[E] %s pflanzen" % str(main.ITEMS[ARTEN[int(t[1])]].name)
			if st >= 1.0:
				return "[E] Ernten"
			return "[E] Gießen" if not gegossen(int(t[1])) else "Wächst ... (%d %%)" % int(st * 100.0)
	return ""


func use(t: Array) -> void:
	match str(t[0]):
		"hoch":
			_klettern(node.global_transform * (LEITER + Vector3(0, 0.1, -0.6)), node.global_transform * OBEN)
		"runter":
			_klettern(node.global_transform * OBEN, node.global_transform * (LEITER + Vector3(0, 0.1, -0.7)))
		"fernrohr":
			_fernrohr(not fernrohr_an)
		"matte":
			req_matte.rpc_id(1)
		"beet":
			if stand(int(t[1])) > 0.0 and stand(int(t[1])) < 1.0 and gegossen(int(t[1])):
				return
			req_beet.rpc_id(1, int(t[1]))


## Leiter hoch/runter: kurze Kletter-Fahrt (nur der eigene Spieler)
func _klettern(von: Vector3, nach: Vector3) -> void:
	var lp = main.local_player
	if lp == null:
		return
	klettern = true
	var a: Vector3 = lp.global_position
	var unten: Vector3 = von
	var tw := create_tween()
	tw.tween_method(func(t: float):
		var p: Vector3 = a.lerp(unten, minf(1.0, t * 5.0)) if t < 0.2 else unten.lerp(nach, (t - 0.2) / 0.8)
		lp.global_position = p
		lp.velocity = Vector3.ZERO, 0.0, 1.0, 1.6)
	tw.tween_callback(func(): klettern = false)
	main.play_sfx("step_holz", von, -4.0)


func _fernrohr(an: bool) -> void:
	var lp = main.local_player
	if lp == null or lp.cam == null:
		return
	if an == fernrohr_an:
		return
	fernrohr_an = an
	if an:
		fov_alt = lp.cam.fov
		if not lp.first_person:
			lp.toggle_view()
		lp.cam.fov = 16.0
		main.notify_local("Fernrohr: Maus bewegen zum Umschauen. [E] oder weggehen beendet.")
	else:
		lp.cam.fov = fov_alt


func _fernrohr_tick() -> void:
	var lp = main.local_player
	if lp == null or main._flat(lp.global_position).distance_to(main._flat(node.global_transform * FERNROHR)) > 2.8 or main.overlay_kind != "":
		_fernrohr(false)


func _karte(z: Array) -> void:
	var s := ""
	var wp: Vector3
	match str(z[0]):
		"beet":
			var i := int(z[1])
			var st := stand(i)
			var nm := str(main.ITEMS[ARTEN[i]].name)
			s = "[b]Beet: %s[/b]\n" % nm
			if st <= 0.0:
				s += "Leer. [E] pflanzen. Wächst in %d Minuten." % int(WACHS / 60.0)
			elif st < 1.0:
				s += "Wächst: [b]%d %%[/b]%s" % [int(st * 100.0), "  ·  gegossen" if gegossen(i) else "\nGießen macht es schneller und gibt eine Frucht mehr."]
			else:
				s += "Reif! [E] ernten: %d %s" % [ERNTE + (1 if gegossen(i) else 0), nm]
			wp = node.global_transform * (BEETE[i] + Vector3(1.0, 1.4, 0))
		"hoch", "runter":
			s = "[b]Baumhaus[/b]\nOben: Fernrohr mit Zoom und Hängematte (+10 % Schaden, 12 Minuten)."
			wp = node.global_transform * (LEITER + Vector3(0, 2.5, 0))
		"fernrohr":
			s = "[b]Fernrohr[/b]\nRundblick über Camp und Dschungel."
			wp = node.global_transform * (FERNROHR + Vector3(0, 1.6, 0))
		"matte":
			s = "[b]Hängematte[/b]\nAusruhen: +10 % Schaden für 12 Minuten."
			wp = node.global_transform * (MATTE + Vector3(0, 2.0, 0))
	fk.karte(wp, "pc_beet" if str(z[0]) == "beet" else "wk_haengematte", s)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("garten", null)
	main.prog.erase("garten")
	var inv_alt: Dictionary = main.inv.get(1, {}).duplicate()
	main.inv[1] = {}
	req_beet(0)  # pflanzen
	if stand(0) <= 0.0 or stand(0) > 0.05:
		f.append("garten pflanzen %.2f" % stand(0))
	beete()[0].start = jetzt() - WACHS * 0.5
	req_beet(0)  # gießen: bleibt bei 50 %, Rest schneller
	if not gegossen(0) or absf(stand(0) - 0.5) > 0.02:
		f.append("garten giessen %.2f" % stand(0))
	beete()[0].start = jetzt() - WACHS_NASS - 1.0
	req_beet(0)  # ernten
	if main.hat(1, "banane") != ERNTE + 1 or stand(0) != 0.0:
		f.append("garten ernte %d" % main.hat(1, "banane"))
	main.inv[1] = inv_alt
	if alt == null:
		main.prog.erase("garten")
	else:
		main.prog["garten"] = alt
	return f


func innen_check() -> Array:
	return fk.innen(node)


func posen() -> void:
	var ma = main
	var n: Node3D = node
	ma.shot_posen.append(["gaertnerei", func():
		var b := beete()
		for i in b.size():  # alle Wachstums-Stufen nebeneinander
			b[i] = {"start": jetzt() - WACHS * [0.1, 0.45, 0.8, 1.0, 0.0, 0.6][i], "gegossen": i == 2}
		ma._pose(n.global_transform * Vector3(-3.0, 0.5, -3.0), n.global_transform * Vector3(-3.0, 0.3, 0.0), -0.3)])
	ma.shot_posen.append(["baumhaus", func(): ma._pose(n.global_transform * Vector3(3.5, 0.5, -11.0), n.global_transform * Vector3(3.5, 6.5, 0.0), 0.15)])
	ma.shot_posen.append(["baumhaus_oben", func(): ma._pose(n.global_transform * Vector3(1.6, 6.7, -1.9), n.global_transform * Vector3(5.0, 7.0, 0.5), -0.15)])
