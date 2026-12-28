extends Node
## Update 185: der Mega-Baum fällt. Er knarrt, neigt sich lange, kippt quer durch die Zone, und danach liegt der Stamm da und man kann auf ihm laufen.
## Modelle MTStumpf, MTLieg0, MTLieg1, MTLiegDeko, MTHaengebruecke aus art/mega.py. Die Bäume auf dem Streifen räumt der Host weg.

const M := preload("res://mega_masse.gd")
const KIPP := 7.4            # ab hier fällt er richtig
const SCHNITT := 9.6         # Kamera springt nach hinten, sonst fällt er vorne aus dem Bild
const BUMS := 10.2           # hier schlägt er auf
const ENDE := 14.5
const LANG := 175.0
const BREIT := 13.0

var main: Node
var g: Node
var t := -1.0                # Sekunden seit dem letzten Schlag, -1 = nichts
var baum: Node3D
var pivot: Node3D
var geknackt := 0


## alle Rechner, aus main.fell_special. s = der besondere Baum (schon aus der Liste genommen)
func los(s: Dictionary) -> void:
	baum = s.node
	pivot = s.pivot
	t = 0.0
	geknackt = 0
	for c in baum.get_children():
		if c != pivot:
			c.queue_free()
	if g.headless:
		_weg()
		return
	for n in ["MTWurzeln", "MTWasser", "MTPflaster0", "MTPflaster1", "MTPflaster2"]:
		pivot.get_node(n).visible = false
	pivot.get_node("MTKerbe").visible = true
	if g.node:  # Stumpf und liegender Stamm, der Stamm kommt erst beim Aufschlag
		g.sp.abreissen(g.z)
		g.sp.errichten(g.z)
		g.bau.liegt(false)
	var lp = main.local_player
	var l: Vector3 = g.hier(lp.global_position)
	if Vector2(l.x, l.z).length() > 330.0:
		return
	if _im_weg(l):  # niemand steht darunter
		lp.ride_t = -1.0
		g.sp.fahrt_z = 0
		lp.velocity = Vector3.ZERO
		lp.global_position = g.welt(M.P(314.0 + 4.0 * main.players_node.get_children().filter(func(p): return p.peer_id < lp.peer_id).size(), 40.0, 0.3))  # nebeneinander, nicht ineinander
	if main.funktionen:
		main.funktionen.team.quatsch.freude(lp.global_position)
	if main.film.kann():
		main.film.szene(ENDE - 0.6, _kamera, "", "", 99.0, _film_takt, func(): main.film.kam.far = 400.0)


func _im_weg(l: Vector3) -> bool:
	var q := M.P(M.LIEG_W, 1.0)
	var s := l.x * q.x + l.z * q.z
	return Vector2(l.x, l.z).length() < 34.0 or s > -20.0 and s < LANG + 12.0 and absf(l.x * -q.z + l.z * q.x) < 32.0


## erst unten am Stamm, dann weit weg: da sieht man, wie groß er wirklich ist
func _kamera(z: float) -> Array:
	if main.film.kam:  # nicht im Kontrollbild
		main.film.kam.far = 900.0
	if z < 3.2:
		var k := z / 3.2
		return [g.welt(M.P(lerpf(30.0, 22.0, k), 34.0, lerpf(3.0, 5.0, k))), g.welt(M.P(M.LIEG_W, 8.0, lerpf(6.0, 34.0, k * k)))]
	if z > SCHNITT:  # von hinten über den Stumpf: so sieht man ihn aufschlagen und liegen
		var k3 := (z - SCHNITT) / (ENDE - BUMS)
		return [g.welt(M.P(255.0, lerpf(30.0, 46.0, k3), lerpf(50.0, 66.0, k3))), g.welt(M.P(M.LIEG_W, 75.0))]
	var k2 := smoothstep(3.2, ENDE - 1.0, z)
	var weit := M.P(M.LIEG_W, 62.0)
	return [g.welt(Vector3(weit.x - 14.0 + 30.0 * k2, lerpf(58.0, 66.0, k2), -172.0 + 34.0 * k2)), g.welt(Vector3(weit.x, lerpf(66.0, 20.0, smoothstep(KIPP, BUMS, z)), 0))]


func _film_takt(z: float) -> void:
	main.env_res.fog_density = 0.0009  # klare Luft fürs Bild, welt2 holt den Dunst zurück
	main.film.sagen(tr("Er knarrt.") if z < 3.2 else (tr("Er kippt!") if z < KIPP else (tr("BAUM FÄLLT!") if z < BUMS else "")))


## Neigung in Grad zur Zeit z
func neigung(z: float) -> float:
	if z < KIPP:
		return 5.0 * pow(z / KIPP, 2.0) + 0.25 * sin(z * 5.0) * minf(1.0, z)
	return lerpf(5.0, 90.0, pow(clampf((z - KIPP) / (BUMS - KIPP), 0.0, 1.0), 2.3))


func _process(delta: float) -> void:
	if t < 0.0:
		return
	t += delta
	if not g.headless and is_instance_valid(pivot):
		var hin := M.P(M.LIEG_W, 1.0)
		var angel := M.P(M.LIEG_W, 13.0, 3.0)
		var b := Basis(Vector3.UP.cross(hin).normalized(), deg_to_rad(neigung(t)))
		pivot.transform = Transform3D(b, angel - b * angel)
		var knacks: int = 0 if t < 0.4 else (1 if t < 2.6 else (2 if t < 5.0 else (3 if t < KIPP else 4)))
		if knacks > geknackt:
			geknackt = knacks
			main.play_sfx("creak", g.mitte() + Vector3(0, 6, 0), 8.0, 0.55 - 0.06 * knacks)
			main.play_sfx("hk_krach_0", g.mitte(), 6.0, 0.6, false, "Hacken")
			main._shake_near(g.mitte(), 0.4 + 0.2 * knacks, 200.0)
			for k in 6:
				main.chips(g.welt(M.P(M.LIEG_W + randf_range(-40, 40), 16.0, randf_range(1, 6))), Color(0.95, 0.78, 0.5), 22)
		if t > BUMS:
			_bums()
	if t > ENDE:
		t = -1.0
		_weg()


func _weg() -> void:
	if is_instance_valid(baum):
		baum.queue_free()
	baum = null


func _bums() -> void:
	if not pivot.visible:
		return
	pivot.visible = false
	main.play_fanfare()
	if g.node:
		g.bau.liegt(true)
	for k in 14:  # Staub den ganzen Stamm entlang
		var m: Vector3 = g.welt(M.P(M.LIEG_W, 18.0 + 12.0 * k, 1.5))
		for s in [-1, 1]:
			main.chips(m + g.xf().basis * M.quer(M.LIEG_W) * 11.0 * s, Color(0.62, 0.5, 0.38), 26)
	main.play_sfx("fall", g.mitte(), 10.0, 0.4)
	main.play_sfx("z_grollen", g.mitte(), 10.0, 0.6)
	main.hg.aufprall(g.mitte(), g.xf().basis * M.P(M.LIEG_W, 1.0), LANG * 0.9, 9.0, 2, Color(0.49, 0.25, 0.72))
	main._shake_near(main.local_player.global_position, 1.8, 40.0)
	var lp = main.local_player
	var l: Vector3 = g.hier(lp.global_position)
	if Vector2(l.x, l.z).length() < 220.0:  # die Druckwelle
		lp.push = g.xf().basis * Vector3(l.x, 0, l.z).normalized() * 14.0
		lp.velocity.y = 6.0


# ---------------------------------------------------------------- Host: der Streifen, auf dem er liegt

func _streifen() -> PackedInt32Array:
	var ids := PackedInt32Array()
	var q := M.P(M.LIEG_W, 1.0)
	for i in main.t_pos.size():
		if main.t_zone[i] != main.MAX_ZONE:
			continue
		var l: Vector3 = g.hier(Vector3(main.t_pos[i].x, 0, main.t_pos[i].y))
		if absf(l.x * -q.z + l.z * q.x) < BREIT + main.tree_r(i) and l.x * q.x + l.z * q.z > 0.0 and l.x * q.x + l.z * q.z < LANG:
			ids.append(i)
	return ids


## Host: nach dem Fall und nach jedem Laden
func roden() -> void:
	if not multiplayer.is_server() or g.s() != 8 or g.ende() != "faellen":
		return
	var ids := _streifen()
	for i in ids:
		main.t_state[i] = 2
	main.set_tree_states.rpc(ids, 2)


## Host: neue Runde, der Wald wächst wieder
func waldrueck() -> void:
	var ids := _streifen()
	for i in ids:
		main.t_state[i] = 0
	main.set_tree_states.rpc(ids, 0)
	main.draussen.insel.roden()


func hier_(p: Vector3) -> Vector3:
	return g.hier(p).snapped(Vector3.ONE)


func selbsttest() -> Array:
	var f := []
	if neigung(0.0) > 0.1 or absf(neigung(BUMS) - 90.0) > 0.1 or neigung(3.0) > 3.0:
		f.append("mega fall neigung")
	if not _im_weg(M.P(M.LIEG_W, 100.0)) or range(5).any(func(k): return _im_weg(M.P(314.0 + 4.0 * k, 40.0))):
		f.append("mega fall platz")
	var w: Vector3 = main.draussen.insel.WERFT
	var l: Vector3 = g.hier(w)
	var q := M.P(M.LIEG_W, 1.0)
	if absf(l.x * -q.z + l.z * q.x) < BREIT + 8.0:
		f.append("mega fällt auf die Werft %.1f" % absf(l.x * -q.z + l.z * q.x))
	# nichts Festes steht im Baum oder dort, wo er hinfällt
	var fest := []
	for p in main._truck_spots(main.MAX_ZONE):
		fest.append(["Laster", p, 5.0])
	for p in main.TEMPLES:
		fest.append(["Tempel", p, 8.0])
	fest.append_array([["Lichtung", main.lichtung_pos(main.MAX_ZONE), 9.0], ["Posten", main.draussen.posten.spot(main.MAX_ZONE).pos, 7.0], ["Wächter", main.waechter.waechter_pos(main.MAX_ZONE), 8.0], ["Floß", main.FLOSS_POS, 4.0],
		["Zonenfigur", main._flat(main.funktionen.zonenleute.ort(main.MAX_ZONE).p), 2.0]])
	for mo in [main.finale, main.tiere, main.freunde, main.geschichten, main.minen2, main.feste, main.waechter, main.wz2, main.totems]:
		for c in mo.clear_spots():
			fest.append([mo.name, main._flat(c[0]), 1.5])
	for c in main.draussen.wald.kreise() + main.draussen.spaet.opa.kreise() + main.draussen.ecken.kreise() + main.draussen.verborgen.kreise():
		fest.append(["Ort", main._flat(c[0]), float(c[1])])
	for e in fest:
		var ab: float = M.streifen_ab(e[1], main.mega_pos())
		if main._flat(e[1]).distance_to(main._flat(main.mega_pos())) < 26.0 + e[2] or ab < BREIT + e[2]:
			f.append("mega: %s steht im Weg, %s, Abstand %.1f" % [e[0], hier_(e[1]), ab])
	return f
