extends "res://bauwesen.gd"
## Runde 224 Richtfest: Steht ein neues Haus, zieht der Baumeister einen Richtkranz aufs Dach. Die Leute aus dem Dorf kommen an den Tisch,
## er hält eine gereimte Rede, alle stoßen an, werfen die Krüge auf den Boden und tanzen. Wer mit [E] anstößt, bekommt vom Gastgeber
## einmal je Haus eine Münze in die Hand. Das Fest läuft auf jedem Rechner nach dem kleinen Film (baustellen.zeigen) von selbst los.

const DAUER := 46.0
const REDE := 5.0
const PROST := 17.0
const WURF := 20.0
const LOHN := 0.05
const LOHN_S := 1200.0         # so lange nach dem Fertigbauen zählt das Anstoßen noch
const KRANZ_TAGE := 1          # so lange hängt der Kranz
const REIME := [
	["Der Nagel sitzt, der Balken hält.", "Das schönste Haus der ganzen Welt!"],
	["Das Dach ist dicht, die Wand ist grade.", "Nur meine Hose passt nicht. Schade!"],
	["Ich hab gesägt, ich hab geklopft.", "Und hoffentlich kein Rohr verstopft!"],
	["Ein Brett blieb übrig, das ist fein.", "Es sollte wohl die Haustür sein!"],
]

var warten: Array = []         # fertige Gebäude, die noch kein Fest hatten
var k := ""                    # hier wird gefeiert
var t := 0.0
var tisch: Node3D
var kraenze := {}              # Gebäude -> [Knoten, Camp-Tag]
var kruege: Array = []
var neu := {}                  # Host: Gebäude -> [Zeit, {Spieler: true}]
var schon := false             # ich habe hier schon angestoßen
var getan := {}
var acc := 0.0


func bauen() -> void:
	node = Node3D.new()
	node.name = "RichtFest"
	node.set_meta("baustelle", true)
	main.add_child(node)


## aus baustellen.fertig_fx, auf jedem Rechner
func fertig(was: String) -> void:
	if not main.baustellen.BAU.has(was):
		return
	warten.append(was)
	if host():
		neu[was] = [Time.get_ticks_msec(), {}]


func laeuft() -> bool:
	return k != ""


func xf() -> Transform3D:
	return main.baustellen._grund(k)[0]


## Vor dem Haus: z = Abstand von der Hauswand
func vorn(x: float, z: float) -> Vector3:
	return vorn_von(k, z) + xf().basis * Vector3(x, 0, 0)


func vorn_von(was: String, z: float) -> Vector3:
	var g: Array = main.baustellen._grund(was)
	return main._flat(g[0] * Vector3(0, 0, -float(g[2]) * 0.5 - z))


func chef_ort() -> Vector3:
	return vorn(0.0, 0.9)


func chef_blick() -> float:
	return xf().basis.get_euler().y


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		for o in kraenze.keys():
			if tag() - int(kraenze[o][1]) > KRANZ_TAGE or not main.baustellen.steht(o):
				kraenze[o][0].queue_free()
				kraenze.erase(o)
		if k == "" and not warten.is_empty() and main.baustellen.film_k == "" and not main.film.an:
			_naechstes()
	if k == "":
		return
	var vor := t
	t += delta
	_ablauf(vor)
	if t >= DAUER:
		ende()


## Der Film kommt erst, wenn man in der Nähe ist: das Fest auch
func _naechstes() -> void:
	var offen: Array = main.baustellen.filme.map(func(f): return f[0])
	for was in warten:
		if not was in offen and main._flat(main.local_player.global_position).distance_to(main._flat(main.baustellen._grund(was)[0].origin)) < 60.0:
			warten.erase(was)
			los(was)
			return


func los(was: String) -> void:
	if k != "":
		ende()
	k = was
	t = 0.0
	schon = false
	getan = {}
	_kranz(was)
	tisch = Node3D.new()
	tisch.name = "RichtTisch"
	tisch.set_meta("darf_rein", true)
	node.add_child(tisch)
	tisch.position = vorn(0.0, 2.3)
	tisch.rotation.y = xf().basis.get_euler().y
	fk.teil(tisch, BAU224, "RichtTisch", Vector3.ZERO)
	if not headless:
		tisch.scale = Vector3.ONE * 0.05
		tisch.create_tween().tween_property(tisch, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var leute: Array = fk.dorfwuchs.leute
	for i in leute.size():
		var f: Dictionary = leute[i]
		var w_: float = lerpf(-1.15, 1.15, (i + 0.5) / leute.size())
		f["gast"] = vorn(sin(w_) * 3.0, 2.3 + cos(w_) * 2.3)
		var zu: Vector3 = tisch.position - f.gast
		f["blick"] = atan2(-zu.x, -zu.z)
		f["pfad"] = []
		f["arm"] = 0.9
		kruege.append([fk.teil(f.arm_r, BAU224, "RichtKrug", Vector3(0, -0.52, -0.08)), f])
		if (f.n as Node3D).position.distance_to(f.gast) > 22.0:
			f.n.position = f.gast + (f.gast - chef_ort()).normalized() * 9.0
	var chef: Dictionary = fk.bauchef.w
	if not chef.is_empty():
		kruege.append([fk.teil(chef.arm_r, BAU224, "RichtKrug", Vector3(0, -0.52, -0.08)), chef])
		if (chef.n as Node3D).position.distance_to(chef_ort()) > 16.0:
			chef.n.position = vorn(4.0, 2.0)


## Der höchste Punkt vom Haus: dort steht der Kranz
func dach(was: String) -> Vector3:
	var g: Array = main.baustellen._grund(was)
	var mitte: Vector3 = g[0].origin
	var best: MeshInstance3D
	var hoch := 0.0
	var teile: Array = main.baustellen.s_wurzeln.get(was, []).filter(func(x): return is_instance_valid(x))
	if main.baustellen.klein_stand(was):
		teile = [main.baustellen.klein_stand(was)]
	for c in teile if not teile.is_empty() else _haus(was):
		if not is_instance_valid(c):
			continue
		for mi in [c] + c.find_children("*", "MeshInstance3D", true, false):
			if not mi is MeshInstance3D or mi.mesh == null or not main.baustellen._an(mi, c):
				continue
			var b: AABB = mi.global_transform * mi.get_aabb()
			if b.end.y > hoch and b.end.y < 30.0 and main.LP._drin([g[0].origin.x, g[0].origin.z, rad_to_deg(g[0].basis.get_euler().y), g[1], g[2]], b.get_center(), 0.5):
				hoch = b.end.y
				best = mi
	if best == null:
		return Vector3(mitte.x, 0, mitte.z)
	var summe := Vector3.ZERO
	var n := 0
	for v in best.mesh.get_faces():
		var p: Vector3 = best.global_transform * v
		if p.y > hoch - 0.25:
			summe += p
			n += 1
	return Vector3(summe.x / maxi(n, 1), hoch, summe.z / maxi(n, 1)) if n > 0 else Vector3(mitte.x, hoch, mitte.z)


## Steht das Haus schon länger (Bilder und Prüfung): alles, was auf seinem Platz steht
func _haus(was: String) -> Array:
	var g: Array = main.baustellen._grund(was)
	var fl := [g[0].origin.x, g[0].origin.z, rad_to_deg(g[0].basis.get_euler().y), g[1], g[2]]
	var aus := []
	var stapel: Array = main.get_children().map(func(c): return [c, 0])
	while not stapel.is_empty():   # Runde 225: viele Häuser hängen zwei, drei Knoten tief (Badehaus, Taverne)
		var e: Array = stapel.pop_back()
		var c: Node = e[0]
		if c == node or c == main.players_node or c is CanvasLayer or c is Control or c is Camera3D or c is MultiMeshInstance3D:
			continue
		if c is Node3D and c.global_position != Vector3.ZERO and main.LP._drin(fl, c.global_position, 0.0):
			aus.append(c)
		elif int(e[1]) < 4:
			stapel.append_array(c.get_children().map(func(x): return [x, int(e[1]) + 1]))
	return aus


func _kranz(was: String) -> void:
	if kraenze.has(was):
		kraenze[was][0].queue_free()
	var n := Node3D.new()
	n.name = "RichtKranz"
	n.set_meta("darf_rein", true)
	node.add_child(n)
	fk.teil(n, BAU224, "RichtKranz", Vector3.ZERO).visibility_range_end = 160.0
	kraenze[was] = [n, tag()]
	var oben := dach(was) - Vector3(0, 0.25, 0)
	n.position = oben
	if headless:
		return
	n.position = vorn(1.2, 0.8)
	var tw := n.create_tween()
	tw.tween_property(n, "position", Vector3(n.position.x, oben.y + 0.8, n.position.z), 3.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "position", oben + Vector3(0, 0.8, 0), 1.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "position", oben, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		main.play_sfx("holzblock", oben, 0.0, 0.8)
		main.confetti_at(oben + Vector3(0, 1.6, 0)))


func _ablauf(vor: float) -> void:
	var chef: Node = fk.bauchef
	var bei := func(s: float) -> bool: return vor < s and t >= s
	if bei.call(REDE):
		var r: Array = REIME[absi(hash([k, tag()])) % REIME.size()]
		chef.sag([tr(r[0]), tr(r[1]), tr("Jetzt alle: Krug hoch, Krug leer, Krug weg!")])
	if bei.call(PROST):
		main.play_sfx("prost", tisch.position, 0.0)
		for kr in kruege:
			if kr[1].has("i"):
				kr[1]["arm"] = 2.6
				if kr[1].i % 2 == 0:
					fk.dorfwuchs.sagt(kr[1], tr("Prost!"), 2.0)
	if bei.call(PROST + 1.4):
		main.play_sfx("schluck", tisch.position, -2.0)
		for kr in kruege:
			if kr[1].has("i"):
				kr[1]["arm"] = 2.0
	if bei.call(WURF):
		for kr in kruege:
			_wurf(kr[0])
		kruege.clear()
		for f in fk.dorfwuchs.leute:
			f.erase("arm")
			f.jubel = DAUER - WURF - 1.0
		main.play_sfx("applaus", tisch.position, -3.0)
	if t > WURF + 1.0 and int(vor * 2.0) != int(t * 2.0) and not headless and fk.nah(tisch, 45.0):  # Takt zum Tanzen
		var schlag := int(t * 2.0) % 4
		main.play_sfx("bongo" if schlag != 0 else "bumm", tisch.position, -8.0, [0.8, 1.0, 1.25, 1.0][schlag])
		if int(t * 2.0) % 8 == 0:
			main.play_sfx("marimba", tisch.position, -8.0, [1.0, 1.125, 1.25, 1.5].pick_random())


func _wurf(kr: Node3D) -> void:
	if not is_instance_valid(kr):
		return
	var von := kr.global_position
	kr.get_parent().remove_child(kr)
	if headless:
		kr.queue_free()
		return
	node.add_child(kr)
	kr.global_position = von
	kr.rotation = Vector3.ZERO
	var ziel: Vector3 = main._flat(von + (von - tisch.position).normalized() * 0.9 * randf_range(0.7, 1.2))
	var tw := kr.create_tween()
	tw.tween_property(kr, "position", von.lerp(ziel, 0.4) + Vector3(0, 0.9, 0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(kr, "rotation:x", 5.0, 0.55)
	tw.tween_property(kr, "position", ziel, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		main.play_sfx("scheppern", ziel, -7.0, randf_range(1.2, 1.7))
		main.chips(ziel + Vector3(0, 0.1, 0), Color(0.8, 0.55, 0.3), 6)
		var s: MeshInstance3D = fk.teil(node, BAU224, "RichtScherben", ziel, randf() * TAU)
		s.create_tween().tween_callback(s.queue_free).set_delay(25.0)
		kr.queue_free())


func ende() -> void:
	for kr in kruege:
		if is_instance_valid(kr[0]):
			kr[0].queue_free()
	kruege.clear()
	for f in fk.dorfwuchs.leute:
		for a in ["gast", "blick", "arm"]:
			f.erase(a)
		f.jubel = 0.0
	if tisch:
		var alt := tisch
		tisch = null
		if headless:
			alt.queue_free()
		else:
			main.play_sfx("schwung", alt.position, -8.0)
			var tw := alt.create_tween()
			tw.tween_property(alt, "scale", Vector3.ONE * 0.05, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(alt.queue_free)
	k = ""


# ---------------------------------------------------------------- [E] Anstoßen

func target(_pos: Vector3) -> Array:
	if k == "" or tisch == null or schon or t < 1.0 or not fk.nah(tisch, 4.0):
		return []
	return ["rf"] if fk.schaut(tisch.global_position + Vector3(0, 1.0, 0), 3.8, 0.8) else []


func prompt(_tg: Array) -> String:
	return "[E] Anstoßen"


func use(_tg: Array) -> void:
	schon = true
	req_anstossen.rpc_id(1, k)


@rpc("any_peer", "call_local", "reliable")
func req_anstossen(was: String) -> void:
	if not multiplayer.is_server() or not neu.has(was):
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null or neu[was][1].has(s) or Time.get_ticks_msec() - int(neu[was][0]) > LOHN_S * 1000.0 \
			or main._flat(p.global_position).distance_to(main._flat(main.baustellen._grund(was)[0].origin)) > 25.0:
		return
	neu[was][1][s] = true
	var m: float = fk.preis(LOHN)
	main.money += m
	main._send_team(0, "")
	prost_fx.rpc(was, main._pname(s), m, s)


@rpc("authority", "call_local", "reliable")
func prost_fx(was: String, wer: String, m: float, peer: int) -> void:
	var p = main._player(peer)
	if headless or was != k or p == null or tisch == null:
		return
	main.play_sfx("prost", tisch.position, -2.0, 1.1)
	main.play_sfx("coin", tisch.position, -6.0)
	var kr: MeshInstance3D = fk.teil(node, BAU224, "RichtKrug", tisch.position + Vector3(0, 1.1, 0))
	var mund: Vector3 = tisch.position.lerp(main._flat(p.global_position), 0.55) + Vector3(0, 1.5, 0)
	var tw := kr.create_tween()
	tw.tween_property(kr, "position", mund, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(kr, "rotation:x", -1.3, 0.35)
	tw.tween_callback(func(): main.play_sfx("schluck", mund, -2.0))
	tw.tween_interval(0.5)
	tw.tween_callback(_wurf.bind(kr))
	if peer == main._my_id():
		main.notify_local(tr("Prost! Der Baumeister steckt dir %s zu.") % main.fmt(m))
	fk.bauchef.sag(tr("Prost, %s!") % wer)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var was := "taverne"
	if dach(was).y < 2.0:
		f.append("richtfest Dach %s" % [dach(was)])
	var flach: Array = main.baustellen.BAU.keys().filter(func(x):   # Runde 225: an jedem Haus hängt der Kranz oben (ohne Bild haben zwei keins)
		return dach(x).y < 0.5 and _haus(x).any(func(c): return not c.find_children("*", "MeshInstance3D", true, false).is_empty()))
	if not flach.is_empty():
		f.append("richtfest ohne Dach %s" % [flach])
	fertig(was)
	warten.clear()
	los(was)
	if fk.bauchef.lage().was != "richtfest" or fk.dorfwuchs.leute.any(func(g): return not g.has("gast")):
		f.append("richtfest Gäste")
	var war: Vector3 = main.local_player.global_position
	var geld: float = main.money
	main.local_player.global_position = vorn(0, 4.0)
	req_anstossen(was)
	var einmal: float = main.money
	req_anstossen(was)
	if einmal <= geld or main.money != einmal:
		f.append("richtfest Lohn %.1f" % (main.money - geld))
	main.money = geld
	for s in [REDE, PROST, PROST + 1.4, WURF, WURF + 2.0]:
		t = s + 0.01
		_ablauf(s - 0.01)
	ende()
	if k != "" or fk.dorfwuchs.leute.any(func(g): return g.has("gast")) or not kruege.is_empty():
		f.append("richtfest Ende")
	kraenze[was][0].queue_free()
	kraenze.erase(was)
	neu.erase(was)
	main.local_player.global_position = war
	return f


func posen() -> void:
	if "--camp0" in OS.get_cmdline_user_args():   # der echte Ablauf: fertig, Film, Fest
		main.shot_posen.append(["rf_echt", func():
			main._pose(vorn_von("schmiede", 9.0) + Vector3(0, 0.1, 0), main.baustellen._grund("schmiede")[0].origin, 0.0)
			main.baustellen.fertig_fx("schmiede", 0)
			for i in 60:
				await get_tree().create_timer(0.5).timeout
				if laeuft() and t > 8.0:
					break
			print("RICHTFEST echt ", k, " ", t)
			_von_oben(vorn(-6.0, 9.0) + Vector3(0, 4.0, 0), vorn(0, 0) + Vector3(0, 1.5, 0))
			await get_tree().create_timer(0.3).timeout])
		return
	for e in [["rf_kranz", "taverne", 2.5], ["rf_rede", "", 9.0], ["rf_prost", "", 17.6], ["rf_wurf", "", 20.35], ["rf_tanz", "", 24.0]]:
		main.shot_posen.append([e[0], func():
			if e[1] != "":
				main.day_time = 0.4
				los(e[1])
				for f in fk.dorfwuchs.leute:
					f.n.position = f.gast
				fk.bauchef.w.n.position = chef_ort()
			main._pose(vorn(-8.0, 6.0) + Vector3(0, 0.1, 0), chef_ort(), 0.0)
			_von_oben(vorn(-4.5, 6.5) + Vector3(0, 3.0, 0), vorn(0.3, 2.0) + Vector3(0, 1.0, 0))
			while t < float(e[2]):
				await get_tree().process_frame])
	main.funktionen.orte_alle = true   # sonst fehlt das Haus, auf das der Kranz soll
	main.unlocked_zone = main.MAX_ZONE
	for was in ["taverne", "schmiede", "badehaus", "museum", "lager", "brunnen", "muehle", "halle"]:
		main.shot_posen.append(["rf_dach_" + was, func():
			los(was)
			await get_tree().create_timer(5.0).timeout
			_von_oben(vorn(-6.0, 9.0) + Vector3(0, dach(was).y + 3.0, 0), dach(was))
			await get_tree().create_timer(1.0).timeout])
