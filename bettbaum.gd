extends "res://zielmodul.gd"
## Update 213: Der Baum im Bett. Manchmal wacht man auf, und in der eigenen Hütte ist über Nacht ein Baum gewachsen: mitten durch die Matratze,
## oben in der Krone hängen Kissen und Decke. Drei Hiebe mit [E], dann liegt er flach und das Holz wandert auf den Stapel vom Haus.
## Er bleibt stehen, bis ihn jemand fällt, und stört niemanden. Der Host lässt ihn wachsen: main.prog.bettbaum {Name: {tag: gewachsen oder zuletzt weg, n: Hiebe übrig}}

const GLB := "camp213"
const ABSTAND := 4              # so viele Nächte schläft man danach ruhig
const CHANCE := 0.22
const HIEBE := 3
const HOLZ := 5.0
const HOCH := 2.55              # Baum samt Krone und Kissen in voller Größe
const SPRUCH := ["Das Kissen war noch drin.", "Er hat nicht einmal geschnarcht.", "Morgen wächst hoffentlich ein Frühstück."]

var baeume := {}                # Name -> {n, stamm, krone, fall, ruck, wuchs}
var acc := 0.0


func st() -> Dictionary:
	var d = main.prog.get("bettbaum", {})
	return d if d is Dictionary else {}


func tag() -> int:
	return int(main.draussen.klima.tage())


func steht(nm: String) -> bool:
	return int(st().get(nm, {}).get("n", 0)) > 0


func offen() -> bool:
	return hat_bett(fk.ich())


func hat_bett(nm: String) -> bool:
	return main.haus != null and main.haus.stufe(nm) >= 2 and (main.haus.daten(nm).get("m", {}) as Dictionary).has("bett")


# ---------------------------------------------------------------- Host

func _host() -> void:
	for p in main.players_node.get_children():
		var nm := str(p.player_name)
		if not hat_bett(nm):
			continue
		var d: Dictionary = st().get(nm, {})
		if d.is_empty():     # die erste Nacht im neuen Bett ist ruhig
			_setze(nm, {"tag": tag(), "n": 0, "w": tag()})
		elif int(d.get("w", -1)) != tag():
			var neu := d.duplicate()
			neu["w"] = tag()
			if int(d.n) == 0 and waechst(tag() - int(d.tag), 0.0 if not main.ereignisse.frei else randf()):
				if not main.ereignisse.darf("bettbaum"):
					if main.day_time > 0.45:   # heute nicht mehr
						_setze(nm, neu, false)
					continue
				neu["n"] = HIEBE
				neu["tag"] = tag()
				_setze(nm, neu)
				main._tell(int(p.peer_id), "Guten Morgen! In deinem Haus ist über Nacht ein Baum gewachsen. Mitten im Bett!")
			else:
				_setze(nm, neu, false)


static func waechst(her: int, zufall: float) -> bool:
	return her >= ABSTAND and zufall < CHANCE


func _setze(nm: String, d: Dictionary, zeigen := true) -> void:
	var alle := st().duplicate()
	alle[nm] = d
	main.prog["bettbaum"] = alle
	if zeigen:
		main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_hieb(nm: String) -> void:
	if not host() or not steht(nm):
		return
	var i: int = main.haus.index_von(nm)
	if i < 0 or not fk.steht_bei(main._sender(), main.haus.grund[i].node, 9.0):
		return
	var d: Dictionary = (st()[nm] as Dictionary).duplicate()
	d["n"] = int(d.n) - 1
	if int(d.n) <= 0:
		d["tag"] = tag()
		var h: Dictionary = main.haus.daten(nm).duplicate(true)
		h["holz"] = float(h.get("holz", 0.0)) + HOLZ
		main.haus._setzen(nm, h)
	_setze(nm, d)
	hieb.rpc(nm, int(d.n))


@rpc("authority", "call_local", "reliable")
func hieb(nm: String, rest: int) -> void:
	if headless or not baeume.has(nm):
		return
	var b: Dictionary = baeume[nm]
	b.ruck = 1.0
	var p: Vector3 = b.n.global_position
	main.play_sfx("chop", p, -2.0)
	main.chips(p + Vector3(0, 0.5, 0), Color(0.6, 0.42, 0.25), 12)
	if rest <= 0:
		b.fall = 0.01
		main.play_sfx("pop", p, -4.0, 0.8)
		main.chips(p + Vector3(0, 1.5, 0), Color(0.35, 0.62, 0.26), 26)
		if nm == fk.ich():
			main.notify_local(tr("Bett frei! Das Holz liegt auf deinem Stapel.") + " " + tr(SPRUCH[tag() % SPRUCH.size()]))


# ---------------------------------------------------------------- Zeigen

func _bett(nm: String) -> Node3D:
	var i: int = main.haus.index_von(nm)
	if i < 0:
		return null
	var b = main.haus.grund[i].moebel.get("bett")
	return b if b != null and is_instance_valid(b) and str(b.get_meta("art", "")) != "u" else null


func _abgleich() -> void:
	for nm in baeume.keys():
		if not is_instance_valid(baeume[nm].n) or (not steht(nm) and baeume[nm].fall <= 0.0):
			if is_instance_valid(baeume[nm].n):
				baeume[nm].n.queue_free()
			baeume.erase(nm)
	for nm in st():
		if not steht(nm) or baeume.has(nm):
			continue
		var bett := _bett(nm)
		if bett:
			_wachsen(nm, bett)


func _wachsen(nm: String, bett: Node3D) -> void:
	var mi: MeshInstance3D = bett.get_child(0)
	var bb := mi.transform * mi.get_aabb()
	var n := Node3D.new()
	n.set_meta("darf_rein", true)
	bett.add_child(n)
	n.position = Vector3(bb.get_center().x, minf(bb.end.y, 0.42), bb.get_center().z)
	var platz := _luft(n.global_position) - 0.08
	var g := clampf(platz / HOCH, 0.45, 1.0)
	var k := Node3D.new()
	n.add_child(k)
	k.scale = Vector3.ONE * g
	var stamm: MeshInstance3D = fk.teil(k, GLB, "BettBaum", Vector3.ZERO)
	var krone: MeshInstance3D = fk.teil(k, GLB, "BettKrone", Vector3(0, 1.45, 0))
	for m in [stamm, krone]:
		m.visibility_range_end = 40.0
	baeume[nm] = {"n": n, "k": k, "stamm": stamm, "krone": krone, "fall": 0.0, "ruck": 0.0, "wuchs": 0.0, "g": g}


## Freie Höhe über einem Punkt im Haus: Strahl gegen das Dach (Haus-Netz, einmal beim Wachsen)
func _luft(p: Vector3) -> float:
	var frei := 3.0
	for g in main.haus.grund:
		var h: Node3D = g.node
		if h.global_position.distance_to(p) > 12.0:
			continue
		for mi in h.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or mi.get_aabb().size.y < 2.5:
				continue
			var inv: Transform3D = mi.global_transform.affine_inverse()
			for off in [Vector3.ZERO, Vector3(0.4, 0, 0), Vector3(-0.4, 0, 0), Vector3(0, 0, 0.4), Vector3(0, 0, -0.4)]:
				var a: Vector3 = inv * (p + off + Vector3(0, 0.3, 0))
				var b: Vector3 = inv * (p + off + Vector3(0, 3.3, 0))
				var f: PackedVector3Array = mi.mesh.get_faces()
				for i in range(0, f.size(), 3):
					var t = Geometry3D.segment_intersects_triangle(a, b, f[i], f[i + 1], f[i + 2])
					if t != null:
						frei = minf(frei, (mi.global_transform * (t as Vector3)).y - p.y)
	return frei


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.haus == null or main.haus.grund.is_empty():
		return
	acc -= delta
	if acc < 0.0:
		acc = 1.0
		if host():
			_host()
		if not headless:
			_abgleich()
	if baeume.is_empty():
		return
	var t := Time.get_ticks_msec() * 0.001
	for nm in baeume:
		var b: Dictionary = baeume[nm]
		if not is_instance_valid(b.n) or not fk.nah(b.n, 40.0):
			continue
		b.wuchs = minf(1.0, b.wuchs + delta * 0.7)
		b.ruck = maxf(0.0, b.ruck - delta * 2.5)
		var w: float = 1.0 - pow(1.0 - b.wuchs, 3.0)
		b.k.scale = Vector3.ONE * maxf(0.02, float(b.g) * w)
		b.k.rotation = Vector3(0, 0, sin(t * 40.0) * 0.06 * b.ruck)
		b.krone.rotation = Vector3(sin(t * 0.9) * 0.03, 0, sin(t * 1.3) * 0.04)
		if b.fall > 0.0:  # ploppt in sich zusammen, damit nichts durch die Wand fällt
			b.fall += delta * 1.5
			var f: float = clampf(b.fall, 0.0, 1.0)
			b.krone.position.y = lerpf(1.45, 0.2, f * f)
			b.stamm.scale = Vector3(1.0 - f * 0.4, maxf(0.02, 1.0 - f), 1.0 - f * 0.4)
			b.k.scale *= 1.0 if f < 0.75 else maxf(0.02, (1.0 - f) * 4.0)
			if b.fall > 1.05:
				b.n.queue_free()


func target(_pos: Vector3) -> Array:
	for nm in baeume:
		var b: Dictionary = baeume[nm]
		if is_instance_valid(b.n) and b.fall <= 0.0 and steht(nm) and fk.nah(b.n, 4.0) and fk.schaut(b.n.global_position + Vector3(0, 0.8, 0), 3.2, 0.8):
			return ["baum", nm]
	return []


func prompt(t: Array) -> String:
	return tr("[E] Den Baum im Bett fällen (noch %d Hiebe)") % int(st().get(t[1], {}).get("n", 0))


func use(t: Array) -> void:
	req_hieb.rpc_id(1, str(t[1]))


func selbsttest() -> Array:
	var f := []
	if waechst(ABSTAND - 1, 0.0) or not waechst(ABSTAND, 0.0) or waechst(9, 0.9):
		f.append("bettbaum würfel")
	var ich: String = fk.ich()
	var alt = main.prog.get("bettbaum")
	var hs = main.prog.get("haus", {}).duplicate(true)
	var hp = main.prog.get("hausplatz", []).duplicate()
	main.prog["haus"] = {ich: {"st": 2, "holz": 1.0, "m": {"bett": 1}}}
	main.prog["hausplatz"] = [ich]
	main.haus.auffrischen()
	main.prog["bettbaum"] = {ich: {"tag": tag() - 9, "n": HIEBE, "w": tag()}}
	var i: int = main.haus.index_von(ich)
	if i < 0:
		f.append("bettbaum: kein Grundstück")
	else:
		var lp = main.local_player
		var war: Vector3 = lp.global_position
		lp.global_position = main.haus.grund[i].node.global_position
		for k in HIEBE + 1:
			req_hieb(ich)
		if steht(ich) or absf(main.haus.holz(ich) - 1.0 - HOLZ) > 0.01:
			f.append("bettbaum gefällt, Holz %.1f" % main.haus.holz(ich))
		var bett := _bett(ich)
		if bett == null:
			f.append("bettbaum: kein Bett")
		else:
			var luft := _luft(bett.global_position + Vector3(0, 0.42, 0))
			if luft < 1.1 or luft > 3.0:
				f.append("bettbaum Dach %.2f" % luft)
		lp.global_position = war
	main.prog["haus"] = hs
	main.prog["hausplatz"] = hp
	main.haus.auffrischen()
	if alt == null:
		main.prog.erase("bettbaum")
	else:
		main.prog["bettbaum"] = alt
	return f


func posen() -> void:
	main.shot_posen.append(["bettbaum", func():
		var nm: String = fk.ich()
		main.day_time = 0.4
		main.prog["haus"] = {nm: {"st": 3, "holz": 44.0, "m": {"bett": 1, "ofen": 1}}}
		main.prog["hausplatz"] = [nm]
		main.haus.auffrischen()
		main.prog["bettbaum"] = {nm: {"tag": tag(), "n": HIEBE, "w": tag()}}
		await get_tree().create_timer(1.5).timeout
		_abgleich()
		await get_tree().process_frame
		var b: Vector3 = baeume[nm].n.global_position
		var h: Node3D = main.haus.grund[0].node
		main._pose(h.global_transform * (main.haus.HAUS_POS + Vector3(0.3, 0.2, -1.6)), b + Vector3(0, 0.9, 0), 0.02)
		await get_tree().create_timer(2.0).timeout])
