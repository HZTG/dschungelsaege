extends "res://zielmodul.gd"
## Runde 215: Schneeballschlacht im Camp (Winter) und Wasserbomben (Sommerfest, dorffest.gd). An zwei Haufen am Platz nimmt man sich acht
## Stück, dann wirft [E] oder Linksklick. Ziele sind die Schneemänner oder Melonenmänner und alle Freunde. Keiner nimmt Schaden,
## es macht nur Flatsch. Wen man trifft, der wirft manchmal zurück, auch der Schneemann.
## Der Host rechnet die Bälle. Fürs ganze Camp zählt er die Treffer, dann gibt es ein Andenken (schmuckplatz.gd). Kein Spielstand.

const LP := preload("res://lagerplan.gd")
const SB := preload("res://schneeball.gd")
const VORRAT := 8
const WEIT := 34.0
const SOLL := 15
const RUHE_S := 25.0
## Art: [Ball, Haufen, Farbe, Klang, Andenken, Ansage]
const ARTEN := {
	"schnee": [["spass5", "Schneeball"], ["spass5", "SchneeballHaufen"], Color(0.95, 0.98, 1.0), "schnee", "kugel"],
	"wasser": [["camp215", "Wasserbombe"], ["camp215", "BombenBottich"], Color(0.45, 0.8, 1.0), "platsch", "hai"],
}

var art := ""
var haufen: Array = []         # [Ort, Knoten]
var ziele: Array = []          # {o: Ort, n: Knoten, hut: Knoten, liegt: Sekunden}
var vorrat := {}               # Host: Nummer -> wie viele Bälle noch
var meine := 0
var ruhe := 0.0
var wurf_t := {}
var baelle: Array = []         # Host: {id, p, v, von, t}
var nr := 0
var fliegt := {}               # Ball-Nummer -> {n, v}
var ruhend: Array = []
var treffer := 0
var rache: Array = []          # Host: [Sekunden, Ziel-Nummer, Spieler]
var acc := 0.0


func offen() -> bool:
	return soll() != ""


func soll() -> String:
	if main.feste.feiertag() == "sommerfest":
		return "wasser"
	return "schnee" if fk.campjahr.jahreszeit() == 3 else ""


func bauen() -> void:
	node = Node3D.new()
	node.name = "CampWurf"
	main.add_child(node)
	node.position = LP.MITTE


## Zwei freie Stellen für die Haufen, die sich am Platz gegenüberliegen. Gleich auf jedem Rechner
func _haufen_orte() -> Array:
	var da: Array = fk.campjahr.orte + main.dorf.LAMPEN.map(func(l): return main._flat(l))
	var out := []
	for start in [100.0, 280.0]:
		for i in 240:
			var w := deg_to_rad(start + (i % 40) * 4.0 * (1.0 if i % 2 else -1.0))
			var p := LP.MITTE + Vector3(cos(w), 0, sin(w)) * (LP.PLATZ_R - 1.2 + (i / 40) * 0.8)
			if absf(p.x) > 3.6 and absf(p.z - LP.MITTE.z) > 3.6 and main.lplan.flaeche(p, "", 1.0) == "" and not main.lplan.deko_nah(p, 0.9) \
					and da.all(func(q): return q.distance_to(p) > 1.8) and out.all(func(q): return q.distance_to(p) > 12.0):
				out.append(p)
				break
	return out


func _umbau() -> void:
	for h in haufen:
		if h[1]:
			h[1].queue_free()
	for z in ziele:
		if z.n and art == "wasser":
			z.n.queue_free()
	for f in fliegt.values() + ruhend.map(func(n): return {"n": n}):
		f.n.queue_free()
	for l in [haufen, ziele, ruhend, baelle, rache]:
		l.clear()
	fliegt.clear()
	vorrat.clear()
	meine = 0
	treffer = 0
	art = soll()
	var cj: Node = fk.campjahr
	_blumen()
	if art == "":
		return
	if cj.orte.is_empty():
		cj.orte = cj.plaetze()
	for p in _haufen_orte():
		haufen.append([p, null if headless else fk.teil(main, ARTEN[art][1][0], ARTEN[art][1][1], p)])
	for i in range(0, cj.orte.size(), 3):
		var z := {"o": cj.orte[i], "n": null, "hut": null, "liegt": 0.0}
		if not headless and art == "wasser":
			var zu: Vector3 = LP.MITTE - z.o
			z.n = fk.teil(main, "camp215", "MelonenMann", z.o, atan2(-zu.x, -zu.z))
			z.hut = fk.teil(z.n, "camp215", "MelonenHut", Vector3(0, 1.2, 0))
			z.n.mesh = fk.dorffest.netz("MelonenMann")
			z.hut.mesh = fk.dorffest.netz("MelonenHut")
		elif not headless and i < cj.schmuck.size():
			z.n = cj.schmuck[i]
		ziele.append(z)
	for h in haufen:
		if h[1]:
			h[1].visibility_range_end = 60.0


## Wo Melonenmänner stehen, machen die Sommerblumen Platz (campjahr.gd baut sie manchmal später)
func _blumen() -> void:
	var l: Array = fk.campjahr.schmuck
	for i in range(0, l.size(), 3):
		l[i].visible = art != "wasser"


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null:
		return
	acc -= delta
	if acc < 0.0:
		acc = 1.0
		if soll() != art and (headless or soll() != "schnee" or fk.campjahr.zeit == 3):   # erst wenn die Schneemänner stehen
			_umbau()
		elif art == "wasser":
			_blumen()
	if art == "":
		return
	if host():
		_host(delta)
	if headless or main.local_player == null:
		return
	if meine > 0:
		ruhe -= delta
		if ruhe <= 0.0 or main._flat(main.local_player.global_position).distance_to(LP.MITTE) > WEIT:
			meine = 0
	for id in fliegt:
		var b: Dictionary = fliegt[id]
		b.v.y -= SB.FALLEN * delta
		b.n.position += b.v * delta
	for z in ziele:
		if float(z.liegt) > 0.0 and is_instance_valid(z.n):
			z.liegt = maxf(0.0, float(z.liegt) - delta)
			z.n.rotation.x = sin(float(z.liegt) * 16.0) * 0.16 * float(z.liegt)


# ---------------------------------------------------------------- Host

func _host(d: float) -> void:
	for i in range(baelle.size() - 1, -1, -1):
		var b: Dictionary = baelle[i]
		var alt: Vector3 = b.p
		b.v.y -= SB.FALLEN * d
		b.p += b.v * d
		b.t += d
		var wen := _getroffen(b, alt)
		if not wen.is_empty():
			_treffer(b, wen)
		if not wen.is_empty() or b.p.y < 0.0 or float(b.t) > 3.0:
			platz_fx.rpc(b.id, b.p, wen, treffer)
			baelle.remove_at(i)
	for i in range(rache.size() - 1, -1, -1):
		rache[i][0] -= d
		if rache[i][0] <= 0.0:
			var p = main._player(rache[i][2])
			if p and rache[i][1] < ziele.size():
				var ab: Vector3 = ziele[rache[i][1]].o + Vector3(0, 1.5, 0)
				_werfen(ab, SB.bogen(p.global_position + Vector3(randf_range(-0.7, 0.7), 1.1, 0) - ab), -1 - int(rache[i][1]))
			rache.remove_at(i)


## Alles, was man treffen kann: [Art, Nummer, Mitte]. Sich selbst trifft keiner
func _alle_ziele(von: int) -> Array:
	var l := []
	for i in ziele.size():
		if von != -1 - i:
			l.append(["z", i, ziele[i].o + Vector3(0, 0.9, 0)])
	for p in main.players_node.get_children():
		if int(p.peer_id) != von:
			l.append(["p", int(p.peer_id), p.global_position + Vector3(0, 1.0, 0)])
	return l


func _getroffen(b: Dictionary, alt: Vector3) -> Array:
	for z in _alle_ziele(b.von):
		if Geometry3D.get_closest_point_to_segment(z[2], alt, b.p).distance_to(z[2]) < 0.75:
			return [z[0], z[1]]
	return []


func _treffer(b: Dictionary, wen: Array) -> void:
	if int(b.von) < 0:
		return
	treffer += 1
	if wen[0] == "z" and randf() < 0.45:
		rache.append([1.3, int(wen[1]), int(b.von)])
	if treffer == SOLL:
		main.money += fk.preis(4.0) * fk.tageslohn("campwurf")
		if fk.schmuckplatz.geben(ARTEN[art][4]):
			main._send_team(0, "Fünfzehn Treffer! Dafür gibt es ein neues Schmuckstück für euer Camp.")
		else:
			main._send_team(0, "Fünfzehn Treffer! Der ganze Platz ist nass, und alle lachen.")


func _werfen(p: Vector3, v: Vector3, von: int) -> void:
	nr += 1
	baelle.append({"id": nr, "p": p, "v": v, "von": von, "t": 0.0})
	ball_fx.rpc(nr, p, v)


@rpc("any_peer", "call_local", "reliable")
func req_nehmen() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not host() or art == "" or p == null or haufen.all(func(h): return main._flat(p.global_position).distance_to(h[0]) > 5.0):
		return
	vorrat[s] = VORRAT
	hast.rpc_id(s, VORRAT)


@rpc("any_peer", "call_local", "reliable")
func req_wurf(yaw: float, pitch: float, helfen: bool) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	var jetzt := Time.get_ticks_msec()
	if not host() or p == null or int(vorrat.get(s, 0)) <= 0 or not is_finite(yaw) or not is_finite(pitch) or jetzt - int(wurf_t.get(s, -999)) < 350 or main._flat(p.global_position).distance_to(LP.MITTE) > WEIT + 3.0:
		return
	wurf_t[s] = jetzt
	vorrat[s] = int(vorrat[s]) - 1
	var ab: Vector3 = p.global_position + Vector3(0, 1.45, 0)
	var ri := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clampf(pitch, -1.2, 1.2)) * Vector3(0, 0, -1)
	_werfen(ab + ri * 0.5, zielen(ab, ri, _alle_ziele(s), helfen), s)


## Fast getroffen gilt, am Handy ist der Winkel größer (wie schneeball.gd)
static func zielen(ab: Vector3, ri: Vector3, l: Array, helfen: bool) -> Vector3:
	var flach := Vector3(1, 0, 1) if helfen else Vector3.ONE
	var best := cos(0.5 if helfen else 0.13)
	var v := (ri + Vector3(0, 0.12, 0)).normalized() * SB.WURF
	for z in l:
		var d: Vector3 = z[2] - ab
		var c := (d * flach).normalized().dot((ri * flach).normalized())
		if c > best and d.length() < 22.0:
			best = c
			v = SB.bogen(d)
	return v


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func hast(n: int) -> void:
	meine = n
	ruhe = RUHE_S
	if not headless and main.local_player:
		main.play_sfx("pop", null, -6.0, 0.8)


@rpc("authority", "call_local", "reliable")
func ball_fx(id: int, p: Vector3, v: Vector3) -> void:
	if headless or not ARTEN.has(art):
		return
	var n: Node3D = ruhend.pop_back() if not ruhend.is_empty() else fk.teil(main, ARTEN[art][0][0], ARTEN[art][0][1], Vector3.ZERO)
	n.visible = true
	n.position = p
	fliegt[id] = {"n": n, "v": v}
	main.play_sfx("wusch", p, -9.0, 1.5)


@rpc("authority", "call_local", "reliable")
func platz_fx(id: int, p: Vector3, wen: Array, stand: int) -> void:
	treffer = stand
	if headless or not ARTEN.has(art):
		return
	if fliegt.has(id):
		fliegt[id].n.visible = false
		ruhend.append(fliegt[id].n)
		fliegt.erase(id)
	main.chips(p, ARTEN[art][2], 16)
	main.play_sfx(ARTEN[art][3], p, -4.0, 1.2)
	if wen.is_empty():
		return
	main.float_text(p + Vector3(0, 1.0, 0), tr("Flatsch!") + (" %d/%d" % [stand, SOLL] if stand <= SOLL else ""), Color(0.85, 0.95, 1.0), 60)
	if wen[0] == "z" and int(wen[1]) < ziele.size():
		var z: Dictionary = ziele[wen[1]]
		z.liegt = 1.2
		main.play_sfx("boing", p, -8.0, 1.2)
		if is_instance_valid(z.hut):   # der Hut fliegt hoch und fällt wieder auf den Kopf
			var tw: Tween = z.hut.create_tween()
			tw.tween_property(z.hut, "position:y", 2.6, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tw.parallel().tween_property(z.hut, "rotation:y", z.hut.rotation.y + TAU, 0.8)
			tw.tween_property(z.hut, "position:y", 1.2, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
	elif wen[0] == "p" and main.local_player and int(wen[1]) == int(main.local_player.peer_id):
		main.local_player.shake(0.25)


func taste() -> String:
	return "Werfen" if meine > 0 and art != "" and main.overlay_kind == "" else ""


func druck(an: bool) -> void:
	var lp = main.local_player
	if not an or lp == null or meine <= 0:
		return
	meine -= 1
	ruhe = RUHE_S
	req_wurf.rpc_id(1, lp.yaw, 0.0 if lp.mob else lp.pitch, main.mobile)
	lp.emote_kind = "zeig"
	lp.emote_t = 0.35


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	for h in haufen:
		if fk.schaut(h[0] + Vector3(0, 0.4, 0), 3.6, 0.82):
			return ["haufen"]
	return []


func prompt(_t: Array) -> String:
	return "[E] Acht Schneebälle nehmen" if art == "schnee" else "[E] Acht Wasserbomben nehmen"


func use(t: Array) -> void:
	if t[0] == "haufen":
		req_nehmen.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var war: Array = [main.get_meta("fest_test") if main.has_meta("fest_test") else null, main.local_player.global_position, main.prog.get("schmuck_da")]
	main.set_meta("fest_test", "sommerfest")
	_umbau()
	if art != "wasser" or haufen.size() != 2 or ziele.size() < 2:
		f.append("campwurf Aufbau %s %d Haufen %d Ziele" % [art, haufen.size(), ziele.size()])
	else:
		req_wurf(0.0, 0.0, false)
		if not baelle.is_empty():
			f.append("campwurf wirft ohne Vorrat")
		main.local_player.global_position = haufen[0][0]
		req_nehmen()
		main.local_player.global_position = ziele[0].o + Vector3(0, 0, 4.0)
		req_wurf(0.0, 0.0, true)
		for i in 60:
			_host(0.03)
		if treffer < 1 or not baelle.is_empty():
			f.append("campwurf trifft nicht %d, %d Bälle in der Luft" % [treffer, baelle.size()])
		if meine != VORRAT:
			f.append("campwurf Vorrat %d" % meine)
	main.local_player.global_position = war[1]
	if war[0] == null:
		main.remove_meta("fest_test")
	else:
		main.set_meta("fest_test", war[0])
	if war[2] == null:
		main.prog.erase("schmuck_da")
	else:
		main.prog["schmuck_da"] = war[2]
	_umbau()
	return f


func _bild(fest: String, tage: int) -> void:
	main.day_time = 0.42
	main.set_meta("fest_test", fest)
	main.prog["klima"] = {"tage": tage}
	main._pose(LP.MITTE + Vector3(3, 0.1, 9), LP.MITTE, 0.0)
	await get_tree().create_timer(3.0).timeout


func posen() -> void:
	for a in [["schnee", "", 10], ["wasser", "sommerfest", 4]]:
		main.shot_posen.append(["campwurf_" + a[0], func():
			await _bild(a[1], a[2])
			if ziele.is_empty() or haufen.is_empty():
				return
			var o: Vector3 = ziele[0].o
			var zu: Vector3 = (LP.MITTE - o).normalized()
			main._pose(o + zu.rotated(Vector3.UP, 0.5) * 4.0 + Vector3(0, 0.1, 0), o + Vector3(0, 0.9, 0), 0.0)
			vorrat[1] = 3
			req_wurf(main.local_player.yaw, 0.0, true)
			await get_tree().create_timer(0.22).timeout])
		main.shot_posen.append(["campwurf_haufen_" + a[0], func():
			await _bild(a[1], a[2])
			if not haufen.is_empty():
				var o: Vector3 = haufen[0][0]
				main._pose(o + (LP.MITTE - o).normalized() * 3.2 + Vector3(0, 0.1, 0), o + Vector3(0, 0.6, 0), -0.12)
			await get_tree().create_timer(0.8).timeout])
