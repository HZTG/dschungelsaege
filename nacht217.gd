extends "res://wald216.gd"
## Runde 217: Grundlage für die Abenteuer der Nacht (schlafwandler, gespenst, polarlicht, nachtparty, mondleiter). nachtregie.gd sucht aus, was heute
## Nacht los ist, sagt Bescheid und zeigt die Richtung. Der Host spielt (host_takt, wunsch), der Stand st geht an alle.
## Gebaut wird erst, wenn jemand nah ist: weit weg ist nur der Lichtstrahl der Regie da, und nichts rechnet.

const N17 := "res://models/nacht217.glb"
const FERN := 95.0

var titel_n := ""            # Banner und Kompass
var satz_n := ""
var farbe := Color.WHITE
var ruf := ["pling", 1.0]    # Klang, der alle paar Sekunden aus der Richtung kommt
var radius_n := 2.5          # so viel freier Platz wird gesucht
var kleinster := 1.7         # enger geht es nicht
var platz_r := 0.0           # Host: so viel Platz war da
var strahl_an := true         # Kompass, Karte und Lichtstrahl zeigen dorthin
var eigen_strahl := false    # hat selbst etwas am Himmel, der Strahl der Regie bleibt aus

var st := {}                 # Stand auf allen Rechnern, leer = heute Nacht nicht hier
var bau := {}                # gebaute Sachen, bau.n = der Knoten am Ort
var t_ := 0.0                # Host: Zeit in diesem Abschnitt


func bauen() -> void:
	genau = true


## Kreise [Ort, Radius], in denen gerade kein Gras und kein Busch steht
func kahl() -> Array:
	return []


func laeuft() -> bool:
	return not st.is_empty()


func o_() -> Vector3:
	return st.get("o", Vector3.ZERO)


## Host: Stand für einen neuen Abend am Ort o. Leer = geht hier nicht
func anfang(o: Vector3) -> Dictionary:
	return {"o": o, "ph": "da"}


func host_takt(_delta: float) -> void:
	pass


func wunsch(_s: int, _was: String, _i: int) -> void:
	pass


func passiert(_was: String, _d: Array) -> void:
	pass


## alle: der Stand hat sich geändert
func neuer_stand(_d: Dictionary) -> void:
	pass


func aufbau() -> void:
	pass


## jedes Bild, nur wenn gebaut
func bewegen(_delta: float) -> void:
	pass


## Host: der Morgen kommt
func morgen() -> void:
	schluss()


# ---------------------------------------------------------------- Gemeinsames

func _process(delta: float) -> void:
	if st.is_empty() or main == null or not main.in_game or main.local_player == null:
		return
	uhr += delta
	if multiplayer.is_server():
		t_ += delta
		host_takt(delta)
		if st.is_empty():
			return
	if headless:
		return
	var nah := ich_ab(mitte()) < FERN
	if nah and bau.is_empty():
		bau = {"n": Node3D.new(), "f": {}, "gesagt": {}}
		bau.n.name = "Nacht_" + name
		main.add_child(bau.n)
		bau.n.position = o_()
		aufbau()
	elif not nah and not bau.is_empty() and ich_ab(mitte()) > FERN + 15.0:
		abbau()
	if not bau.is_empty():
		_maehen(delta)
		bewegen(delta)


## darum herum wird gebaut (der Schlafwandler läuft weg)
func mitte() -> Vector3:
	return o_()


## dorthin zeigen Lichtstrahl, Kompass und Vogel
func zeig_ort() -> Vector3:
	return mitte()


## Gras und Büsche in den Kreisen von kahl() werden winzig, je Bild ein Netz. Wächst ein Block erst später, ist er dann dran
func _maehen(delta: float) -> void:
	var m: Dictionary = bau.get_or_add("maehen", {"t": 0.0, "warten": [], "fertig": {}, "weg": []})
	m.t -= delta
	if m.warten.is_empty():
		if m.t > 0.0 or main.plants_root == null or not main.plants_root.visible:
			return
		m.t = 1.0
		for mi in main.plants_root.get_children():
			if mi is MultiMeshInstance3D and not m.fertig.has(mi.get_instance_id()):
				m.warten.append(mi)
	while not m.warten.is_empty():
		var mi = m.warten.pop_back()
		if not is_instance_valid(mi) or mi.multimesh == null:
			continue
		m.fertig[mi.get_instance_id()] = true
		var box: AABB = mi.global_transform * mi.get_aabb()
		var hier := kahl().filter(func(k): return box.grow(k[1]).has_point(Vector3(k[0].x, box.get_center().y, k[0].z)))
		if hier.is_empty():
			continue
		for i in mi.multimesh.instance_count:
			var t: Transform3D = mi.multimesh.get_instance_transform(i)
			var p: Vector3 = main._flat(mi.global_transform * t.origin)
			if hier.any(func(k): return p.distance_to(main._flat(k[0])) < k[1]):
				m.weg.append([mi, i, t])
				mi.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), t.origin))
		return


func _nachwachsen() -> void:
	for w in bau.get("maehen", {}).get("weg", []):
		if is_instance_valid(w[0]) and w[0].multimesh and w[1] < w[0].multimesh.instance_count:
			w[0].multimesh.set_instance_transform(w[1], w[2])


func abbau() -> void:
	_nachwachsen()
	if not bau.is_empty() and is_instance_valid(bau.n):
		bau.n.queue_free()
	bau = {}


## Host
func setze(d: Dictionary) -> void:
	if d.has("ph") and d.ph != st.get("ph", ""):
		t_ = 0.0
	_stand.rpc(d)


@rpc("authority", "call_local", "reliable")
func _stand(d: Dictionary) -> void:
	if st.is_empty():
		return
	st.merge(d, true)
	neuer_stand(d)


## nachtregie ruft es auf allen Rechnern
func los(d: Dictionary) -> void:
	abbau()
	st = d.duplicate(true)
	t_ = 0.0
	neuer_stand(d)


func aus() -> void:
	st = {}
	abbau()


## Host: für heute Nacht vorbei
func schluss() -> void:
	fk.nachtregie.vorbei(str(get_meta("wo")))


@rpc("any_peer", "call_local", "reliable")
func req(was: String, i: int) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and laeuft() and main._player(s) != null:
		wunsch(s, was, i)


@rpc("authority", "call_local", "reliable")
func fx(was: String, d: Array) -> void:
	if laeuft():
		passiert(was, d)


## Host: alle Spieler im Umkreis
func leute(o: Vector3, r: float) -> Array:
	return main.players_node.get_children().filter(func(p): return main._flat(p.global_position).distance_to(main._flat(o)) < r and p.global_position.y < o.y + 7.0)


func teil(mesh: String, eltern: Node3D, pos := Vector3.ZERO, ry := 0.0, gr := 1.0) -> MeshInstance3D:
	var mi := ding(mesh, eltern, pos, gr, N17)
	mi.rotation.y = ry
	return mi


## Satz über einer Figur: k = eigener Name der Blase, n = woran sie hängt
func spricht(k: String, n: Node3D, h: float, text: String, s := 3.4) -> void:
	if headless or bau.is_empty() or not is_instance_valid(n):
		return
	var f: Dictionary = bau.gesagt.get_or_add(k, {"n": n})
	sagt(f, h, main.tr(text), s)


func ton(nm: String, o: Vector3, laut := 0.0, hoch := 1.0) -> void:
	if not headless and ich_ab(o) < 80.0:
		main.play_sfx(nm, o, laut, hoch)


## Host: dieses Abenteuer ist geschafft. Alle, die mitgemacht haben, bekommen etwas
func geschafft(wer: Array, geld: float, item: String, n: int, satz: String) -> void:
	var w := str(get_meta("wo"))
	merke("nacht", w, int(stand("nacht").get(w, 0)) + 1)
	for p in wer:
		lohn(int(p), "nacht_" + w, 1, geld, item, n, satz)


## Dreht die Figur weich zum Punkt
func schau_zu(n: Node3D, ziel: Vector3, delta: float, wie := 6.0) -> void:
	var d := ziel - n.global_position
	if Vector2(d.x, d.z).length() > 0.05:
		n.global_rotation.y = lerp_angle(n.global_rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * wie))


## Nur für Prüfung und Bilder: jetzt hier beginnen
func probe_los(z := 2) -> bool:
	main.unlocked_zone = maxi(z, int(main.unlocked_zone))
	return fk.nachtregie.starte(str(get_meta("wo")), wegstelle(z, minf(radius_n, 2.5)))


## Kamera d Meter vor o, dort wo nichts im Weg steht. ri = von wo man am liebsten schaut
func blick(o: Vector3, d: float, neig: float, ri := Vector3.BACK) -> void:
	var raum: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var best := o + ri * d
	for i in 24:
		var q: Vector3 = o + ri.rotated(Vector3.UP, (i + 1) / 2 * (1.0 if i % 2 == 0 else -1.0) * TAU / 24.0) * d
		if main._trees_near(q, 1.0).is_empty() and main._trees_near(o.lerp(q, 0.6), 1.0).is_empty() and raum.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 1.6, 0), o + Vector3(0, 1.7, 0), 1)).is_empty() and raum.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 6.0, 0), q + Vector3(0, 0.4, 0), 1)).is_empty():
			best = q
			break
	main._pose(best, o, neig)


func bild_vor(nm: String, f: Callable, z := 2) -> void:
	main.shot_posen.append([nm, func():
		main.day_time = 0.95
		main.cfg.tut = 99
		main.draussen.klima.force = "trocken"
		if not laeuft():
			fk.nachtregie.beenden()
			probe_los(z)
			blick(o_(), 7.0, -0.05)
			await get_tree().create_timer(2.5).timeout
		await f.call()])
