extends "res://mitfahrt.gd"
## vv-kauf: Grundgerüst für die großen Spaß-Wünsche der Zonen 15 bis 25 (krabbe, blechdrache, schaukelstuhl, kettenflieger, sumo, riesenrad,
## sternrakete, holzriese). Jedes Ding steht in seiner Zone neben einem Waldweg. Vor dem Kauf liegt dort eine blaue Plane, daneben steht das
## Holzbrett (wuensche.gd). Der Platz hängt nur von der Karte ab (spaetzonen.wald_orte), dort wächst von Anfang an kein Baum.
## Gebaut wird nur in der Nähe, der Host rechnet mit, sobald irgendjemand dort ist.

const WALD := "res://models/waldwunsch.glb"
## Name des Moduls in funktionen.gd = Wunsch -> [Zone, Radius]. Neue Dinge nur hinten anhängen, sonst rücken die alten Plätze.
const PLAETZE := {"krabbe": [15, 8.5], "blechdrache": [16, 8.5], "schaukelstuhl": [17, 8.5], "kettenflieger": [19, 10.0], "sumo": [21, 8.0],
	"riesenrad": [22, 12.5], "sternrakete": [23, 7.5], "holzriese": [25, 8.0], "burg": [5, 13.0], "riesenei": [9, 9.0]}
const SICHT := 170.0
const NAHE_BEI := 110.0

var wer := ""                # Schlüssel in PLAETZE
var such_t := 0.0
var letzter := {}            # Host: Spieler -> wann zuletzt gedrückt (ms)


func ort() -> Dictionary:
	return sp().wald_orte().get(wer, {})


func xf() -> Transform3D:
	var o := ort()
	return Transform3D(Basis(Vector3.UP, float(o.ry)), o.p)


func radius() -> float:
	return PLAETZE[wer][1]


func gekauft() -> bool:
	return fk.wuensche.hat(wer) and int(main.unlocked_zone) >= ab


func steht() -> bool:
	return node != null and gekauft()


func hat(id: String) -> bool:
	return fk.wuensche.hat(id)


func da(s: int, _reich := 0.0) -> bool:
	return super(s, radius() + 5.0)


static func P(w: float, r: float, h := 0.0) -> Vector3:
	return Vector3(sin(deg_to_rad(w)) * r, h, -cos(deg_to_rad(w)) * r)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.draussen == null or main.local_player == null:
		return
	uhr += delta
	such_t -= delta
	if such_t <= 0.0:
		such_t = 0.6
		_strom()
	if node == null:
		return
	if multiplayer.is_server():
		_host(delta)
	_takt(delta)
	if not headless and fk.nah(node, NAHE_BEI):
		if laterne_n:
			laterne_n.visible = main.is_night()
		_nah(delta)


## bauen, wenn jemand kommt, abbauen, wenn alle weg sind
func _strom() -> void:
	if ort().is_empty():
		return
	var weit := INF
	for p in (main.players_node.get_children() if multiplayer.is_server() else [main.local_player]):
		weit = minf(weit, main._flat(p.global_position).distance_to(ort().p))
	if node == null and gekauft() and weit < SICHT:
		errichten(uhr > 20.0 and weit < 40.0)
	elif node and (weit > SICHT + 40.0 or not gekauft()) and sp().fahrt_z != z:
		abreissen()


func errichten(feiern := true) -> void:
	node = Node3D.new()
	node.name = str(name)
	main.add_child(node)
	node.global_transform = xf()
	main.unterholz.platz_da(ort().p, radius() + 0.5)
	fk.orte.append(node)
	_ort()
	if feiern and not headless:
		node.scale = Vector3.ONE * 0.05
		create_tween().tween_property(node, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func abreissen() -> void:
	fk.orte.erase(node)
	node.queue_free()
	node = null
	laterne_n = null
	_weg()


## Kinder: Verweise auf Zugaben vergessen, sie entstehen beim nächsten Bauen neu
func _weg() -> void:
	pass


func ding(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	var mi := teil(mesh, pos, ry, eltern, WALD)
	mi.material_override = main.zonen.blick_stoff
	if mi.visibility_range_end > 0.0:
		mi.visibility_range_end = 110.0
	return mi


func rohr(r: float, h: float, pos := Vector3.ZERO, eltern: Node3D = null) -> void:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	kiste(Vector3.ONE, pos + Vector3(0, h * 0.5, 0), eltern).shape = c


## Wer im Weg steht, wird sanft zur Seite geschoben (lokale Mitte, Radius, bis zu dieser Höhe)
func _schieben(m: Vector3, r: float, h := 3.0) -> void:
	var lp = main.local_player
	if lp == null or lp.ride_t >= 0.0:
		return
	var l: Vector3 = node.global_transform.affine_inverse() * lp.global_position - m
	if Vector2(l.x, l.z).length() < r and l.y < h:
		var zu := Vector3(l.x, 0, l.z)
		lp.push = node.global_basis.orthonormalized() * ((zu.normalized() if zu.length() > 0.05 else Vector3.FORWARD) * 7.0)


## Host: nicht öfter als alle ms
func frisch(s: int, ms: int) -> bool:
	var t0 := Time.get_ticks_msec()
	if t0 - int(letzter.get(s, -99999)) < ms:
		return false
	letzter[s] = t0
	return true


## Host: haben gerade alle, die mitfahren, gedrückt? Allein zählt dreimal schnell hintereinander.
var _druck := []
func zusammen(s: int) -> bool:
	_druck.append([s, uhr])
	_druck = _druck.filter(func(d): return uhr - d[1] < 2.0)
	var wer_alles := {}
	for d in _druck:
		wer_alles[d[0]] = true
	var ja: bool = _druck.size() >= 3 if gaeste.size() < 2 else gaeste.keys().all(func(k): return wer_alles.has(k))
	if ja:
		_druck.clear()
	return ja


func frei() -> int:
	for i in plaetze:
		if platz_da(i) and not i in gaeste.values():
			return i
	return -1


## Funken, Blüten, Rauch in Weltrichtung oben
func wolke(farbe: Color, menge: int, leben: float, tempo: Vector3, streu: float, gr: float, schwer := 0.0) -> CPUParticles3D:
	var q := partikel(Vector3.ZERO, farbe, menge, leben, tempo, streu, gr, schwer)
	q.visibility_range_end = 160.0
	return q


# ---------------------------------------------------------------- Prüfen

## Kinder: eigene Prüfung, das Ding steht
func _pruef() -> Array:
	return []


func selbsttest() -> Array:
	var f := []
	var o := ort()
	var r := radius()
	if o.is_empty() or float(o.frei) < 0.0:
		return ["%s hat keinen Platz %s" % [wer, o]]
	if main.zone_at(o.p) != ab or main._on_trail(o.p, r + 2.0) or not sp().eigen_frei_halten(o.p):
		f.append("%s steht falsch" % wer)
	for i in main.t_pos.size():
		if main.t_pos[i].distance_to(Vector2(o.p.x, o.p.z)) < r + 0.9:
			f.append("%s hat einen Baum im Platz" % wer)
			break
	for q in [fk.zonenleute.ort(ab).p, fk.musikanten.pos(ab)]:
		if q != Vector3.INF and o.p.distance_to(main._flat(q)) < r + 1.0:
			f.append("%s steht auf einer Figur" % wer)
	var alt := [int(main.unlocked_zone), main.prog.get("wuensche")]
	main.unlocked_zone = main.MAX_ZONE
	main.prog["wuensche"] = {}
	for id in fk.wuensche.LISTE:
		if fk.wuensche.LISTE[id][3] == wer:
			main.prog.wuensche[id] = true
	var wo_ich: Vector3 = main.local_player.global_position
	errichten(false)
	f.append_array(_sitz_test(wer))
	letzter.clear()
	main.local_player.global_position = welt(ausstieg(0))
	f.append_array(_pruef())
	main.local_player.global_position = wo_ich
	gaeste = {}
	if sp().fahrt_z == z:
		sp().fahrt_z = 0
		main.local_player.ride_t = -1.0
	abreissen()
	main.unlocked_zone = alt[0]
	main.prog.erase("wuensche")
	if alt[1] != null:
		main.prog["wuensche"] = alt[1]
	print("WALDWUNSCH %s Zone %d frei %.1f %s" % [wer, ab, o.frei, f])
	return f


## Host sitzt auf Platz 0 und drückt so oft [E]
func _druecken(was: String, wie_oft: int, dazwischen := 0.0) -> void:
	for i in wie_oft:
		letzter.clear()
		req(was, 0)
		for k in int(dazwischen * 30.0):
			uhr += 1.0 / 30.0
			lauf(1.0 / 30.0)


## springt ein Platz? Größter Weg in einem Dreißigstel
func _sprung(platz: int, sek: float) -> float:
	var alt := sitz(platz)
	var w := 0.0
	for i in int(sek * 30.0):
		lauf(1.0 / 30.0)
		w = maxf(w, sitz(platz).distance_to(alt))
		alt = sitz(platz)
	return w


func _hin() -> void:
	main.local_player.global_position = welt(ausstieg(0))
	req("rein", 0)


## Kontrollbild: alles gekauft, frisch gebaut
func bild(nm: String, von: Vector3, auf_: Vector3, neig := 0.0, tun := Callable(), stunde := 0.42) -> void:
	main.shot_posen.append([nm, func():
		main.unlocked_zone = main.MAX_ZONE
		main.day_time = stunde
		main.world_event = ""
		main.prog["kap"] = {"n": 5, "wahl": {"0": 0, "1": 0, "2": 0, "3": 0}}  # sonst läuft ein Kapitel-Film ins Bild
		main.draussen.klima.force = "trocken"
		if sp().fahrt_z != 0:
			sp()._wer(sp().fahrt_z).gaeste = {}
			sp().fahrt_z = 0
			main.local_player.ride_t = -1.0
		gaeste = {}
		var w: Dictionary = main.prog.get_or_add("wuensche", {})
		for id in fk.wuensche.LISTE:
			if fk.wuensche.LISTE[id][3] == wer:
				w[id] = true
		main._pose(xf() * von, xf() * auf_, neig)
		main.zonen.sofort(ort().p)
		if node == null:
			errichten(false)
		main.build_all_near(ort().p)
		await get_tree().create_timer(1.5).timeout
		main._pose(xf() * von, xf() * auf_, neig)
		var m := radius() * 0.75
		for t in main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), AABB(Vector3(-m, 0.3, -m), Vector3(m * 2.0, 4.0, m * 2.0))):
			var h: Vector3 = xf().affine_inverse() * (t as Node3D).global_position
			print("WALDCHECK %s %s %s %s %s" % [wer, t.get_path(), h, t.get_meta_list(), t.find_children("*", "", true, false).map(func(k): return k.name)])  # steckt etwas Fremdes im Platz?
		if tun.is_valid():
			await tun.call()])


## Kontrollbild: noch nicht gekauft, Plane und Holzbrett
func bild_plane(nm: String, bau := {}) -> void:
	main.shot_posen.append([nm, func():
		main.unlocked_zone = main.MAX_ZONE
		main.day_time = 0.42
		main.prog["kap"] = {"n": 5, "wahl": {"0": 0, "1": 0, "2": 0, "3": 0}}
		main.prog["wuensche"] = {}
		main.prog["wubau"] = bau.duplicate(true)
		if node:
			abreissen()
		fk.wuensche.takt = 0.0
		var von := Vector3(-1.0, 0.2, -radius() - 4.5)
		main._pose(xf() * von, xf() * Vector3(-1.5, 2.0, 0), 0.05)
		main.zonen.sofort(ort().p)
		main.build_all_near(ort().p)
		await get_tree().create_timer(1.5).timeout
		main._pose(xf() * von, xf() * Vector3(-1.5, 2.0, 0), 0.05)])


## der eigene Spieler sitzt auf Platz i (Kontrollbild)
func _setz_mich(i: int, neig := -0.1) -> void:
	gaeste = {main._my_id(): i}
	mein = i
	main.local_player.yaw = (node.global_basis * sitz_dreh(i)).get_euler().y
	main.local_player.pitch = neig
	sp().gaeste_dinge[z] = self
	sp().losfahren(z, LANGE)
