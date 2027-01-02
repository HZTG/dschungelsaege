extends "res://freunde217.gd"
## Runde 217: der Schlafbaum mit vier Hängematten. [E] = hineinlegen, loslaufen = aufstehen. Schlafen nachts alle, die im Spiel sind, rauscht die Nacht
## vorbei und es wird hell. Allein geht das sofort. Ist noch jemand wach, holt ihn eine Eule ins Bett: Sie steht mit ihrem Schild vor ihm auf dem Boden und meckert. Sie fliegt nicht und läuft nicht hinterher.
## Der Host vergibt die Plätze (liege = {Spieler: Platz}) und zählt. Belohnung gibt es keine, nur einen Traum.
## Update 224: im eigenen Bett schläft und erwacht man genauso. Platz ZUHAUSE + Nummer des Grundstücks (haus.gd)

const PLATZ := AABB(Vector3(-2.7, 0.1, -2.7), Vector3(5.4, 5.0, 5.4))
const RINGE := []
const HOCH := 1.45
const AB := 1.58              # Mitte der Matte bis zum Stamm
const VON := 0.8              # Nacht wie main.is_night, aber ohne Sonnenfinsternis
const MORGEN := 0.262
const RAUSCH_S := 5.0
const ZUHAUSE := 100
const TRAUM := ["Du hast geträumt, du wärst ein Brett. Alle haben dich gut behandelt.", "Du hast geträumt, die Affen räumen auf. Dann bist du lieber aufgewacht.",
	"Du hast von einem Baum geträumt. Er hat von dir geträumt. Peinlich.", "Du hast im Traum Bäume gefällt. Zählt leider nicht.", "Du hast geschnarcht. Zwei Bäume sind umgefallen."]
const RUF := ["Schuhu! %s, ab ins Bett!", "Schuhu! Alle schlafen, nur %s nicht!", "%s! Deine Hängematte weint schon!", "Ich bin die Eule. ICH darf wach sein. Du nicht, %s!"]
const GAEHN := ["Endlich Ruhe. Ich fange dann mal an zu singen.", "Vier Matten. Und keiner fragt, ob ich eine will.", "Pst! Hier wird geschlafen. Meistens von mir."]

var liege := {}               # alle Rechner: Spieler -> Platz
var matten: Array = []
var eule: Node3D              # wohnt im Baum
var tafel: Label3D
var muetzen := {}             # Spieler -> Mütze
var rufer := {}               # Spieler, die noch wach sind -> {n: Eule vor ihm, t, nr}
var ruhig_s := 0.0            # Host: so lange schlafen schon alle
var rausch := {}              # {von, weit, t}
var kam: Camera3D
var war_ich := false
var mein_platz := 0
var rede_s := 6.0
var rausch_ms := -99999
var tafel_t := 0.0
var affe_ms := 0              # so lange zeigt die Kamera noch: ich bin ein Affe


func _init() -> void:
	titel = "Schlafbaum"


func nacht() -> bool:
	return main.day_time > VON or main.day_time < 0.25


func bauen() -> void:
	node = Node3D.new()
	node.name = "SchlafBaum"
	main.add_child(node)
	ding("SchlafBaum", node)
	var boxen := [[Vector3(1.0, 3.6, 1.0), Vector3(0, 1.8, 0)]]
	for k in 4:
		var d := richtung(k)
		var m := ding("MatteRot", node, d * AB + Vector3(0, HOCH, 0))
		m.rotation.y = atan2(-d.x, -d.z)
		matten.append(m)
		boxen.append([Vector3(0.24, 1.9, 0.24), d * 2.55 + Vector3(0, 0.95, 0)])
	fk.kollision(node, boxen)
	if not headless:
		eule = fk.teil(node, "tiere", "Eule", Vector3(0.75, 2.62, -0.75), 0.0, 0.9)
		eule.rotation.y = 0.3
		var ast: MeshInstance3D = fk.rolle(node, 0.06, 1.1, Vector3(0.52, 2.6, -0.52), Color(0.43, 0.27, 0.15), 6)
		ast.rotation = Vector3(0, PI / 4, PI / 2)
	tafel = fk.schild(node, "", Vector3(0, 2.15, -0.72), 40, Color(1, 0.95, 0.8))
	tafel.outline_size = 8
	tafel.width = 420.0
	tafel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fk.verstecken(self)


func richtung(k: int) -> Vector3:
	var w := PI / 4.0 + k * PI / 2.0
	return Vector3(cos(w), 0, -sin(w))


## Host: wer ist noch wach?
func wache() -> Array:
	return alle_spieler().keys().filter(func(i): return not liege.has(i))


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null or main.draussen == null:
		return
	uhr += delta
	var da := (laeuft() or not liege.is_empty()) and ort_da()   # liegt schon jemand, hält ein offener Tipp von Lumi die Nacht nicht an
	var spieler := alle_spieler()
	for i in liege.keys():
		if not spieler.has(i) and i > 0:   # unter 0 nur in der Prüfung
			liege.erase(i)
			_muetze(i, false)
	if multiplayer.is_server() and da:
		_host(delta)
	if not rausch.is_empty():
		_rauschen(delta)
	if war_ich != liege.has(ich_id()) and Time.get_ticks_msec() > affe_ms:
		war_ich = not war_ich
		_kamera(war_ich)
	if headless:
		return
	_eulen(delta, spieler)
	if liege.get(ich_id(), 0) >= ZUHAUSE:
		schau_zeigen(true, 620.0, 96.0)
	if not da or not hier(40.0):
		return
	for k in 4:
		var voll: bool = k in liege.values()
		matten[k].rotation.z = (0.09 if voll else 0.03) * sin(uhr * 1.3 + k)
	eule.rotation.y = 0.3 + 0.7 * sin(uhr * 0.5) if liege.is_empty() else 0.3
	eule.scale.y = 0.9 * (1.0 + 0.02 * sin(uhr * 2.0))
	tafel_t -= delta
	if tafel_t < 0.0:
		tafel_t = 0.5
		var w := wache()
		tafel.text = "" if liege.is_empty() else (tr("Gute Nacht!") if w.is_empty() else tr("Noch wach: %s") % ", ".join(w.map(func(i): return main._pname(i)))) if nacht() else tr("Mittagsschlaf")
	rede_s -= delta
	if rede_s < 0.0:
		rede_s = randf_range(14.0, 26.0)
		if not liege.is_empty():
			ton("sz_schnarch", wo(Vector3(0, 1.5, 0)), -6.0, randf_range(0.8, 1.3))
		elif fk.nah(node, 9.0):
			sagt({"n": node, "blase": _eulenblase()}, 3.6, tr(GAEHN.pick_random()), 3.6)
	if liege.get(ich_id(), 0) < ZUHAUSE:
		schau_zeigen(liege.has(ich_id()), 620.0, 96.0)


var _ebl: Label3D
func _eulenblase() -> Label3D:
	if _ebl == null:
		_ebl = fk.blase(eule, 1.25)
	return _ebl


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var w := wache()
	var t := tr("Du schläfst. Lauf los, dann stehst du auf.")
	if nacht() and not w.is_empty():
		t = tr("%d von %d schlafen. Noch wach: %s") % [liege.size(), liege.size() + w.size(), ", ".join(w.map(func(i): return main._pname(i)))]
	schrift(c, t, Vector2(16, 40), 22, Color(1, 0.95, 0.82), g.x - 32.0, HORIZONTAL_ALIGNMENT_CENTER)
	schrift(c, tr("Schlafen alle, wird es sofort Morgen.") if nacht() else tr("Es ist noch hell. Ein Nickerchen geht immer."), Vector2(16, 74), 17, Color(0.85, 0.9, 1.0), g.x - 32.0, HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	if not rausch.is_empty():
		return
	ruhig_s = ruhig_s + delta if nacht() and not liege.is_empty() and wache().is_empty() else 0.0
	if ruhig_s > 2.2:
		ruhig_s = 0.0
		nacht_fx.rpc(main.day_time, fposmod(MORGEN - main.day_time, 1.0), -1 if liege.values().all(func(k): return k < ZUHAUSE) and main.grossmomente.affenmorgen() else randi() % TRAUM.size())


@rpc("any_peer", "call_local", "reliable")
func req_liegen(an: bool) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server():
		return
	if not an:
		if liege.has(s):
			liege.erase(s)
			stand_fx.rpc(liege, s)
		return
	if liege.has(s) or not node.visible or not darf(s, node.global_position, 7.0, 500):
		return
	for k in 4:
		if not k in liege.values():
			liege[s] = k
			stand_fx.rpc(liege, s)
			var w := wache()
			if nacht() and not w.is_empty():
				main._send_team(0, "%s liegt im Schlafbaum. Noch wach: %s." % [main._pname(s), ", ".join(w.map(func(i): return main._pname(i)))])
			return
	main._tell(s, "Alle Hängematten sind voll. Die Eule bietet dir einen Ast an.")


## Host: ins eigene Bett. heim = gerade erst ins Spiel gekommen, dann darf er von überall dort aufwachen (einmal)
@rpc("any_peer", "call_local", "reliable")
func req_bett(heim: bool) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or liege.has(s):
		return
	var i: int = main.haus.index_von(main._pname(s))
	var p = main._player(s)
	if i < 0 or p == null or bett(i) == null or fk.bettbaum.steht(main._pname(s)):
		return
	if heim and not p.has_meta("heim"):
		p.set_meta("heim", true)
	elif not darf(s, bett(i).global_position, 4.5, 500):
		return
	liege[s] = ZUHAUSE + i
	stand_fx.rpc(liege, s)
	var w := wache()
	if nacht() and not w.is_empty():
		main._send_team(0, "%s liegt zu Hause im Bett. Noch wach: %s." % [main._pname(s), ", ".join(w.map(func(k): return main._pname(k)))])


## Das Bett im Haus auf Grundstück i, null = keins
func bett(i: int) -> Node3D:
	if main.haus == null or i < 0 or i >= main.haus.grund.size():
		return null
	var n = main.haus.grund[i].moebel.get("bett")
	return n if is_instance_valid(n) and not str(n.get_meta("art", "u")).begins_with("u") else null


func fuer_neue(id: int) -> void:
	if not liege.is_empty():
		stand_fx.rpc_id(id, liege, 0)


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func stand_fx(d: Dictionary, wer: int) -> void:
	liege = d.duplicate()
	for i in alle_spieler():
		_muetze(i, liege.has(i))
	if headless or wer == 0:
		return
	var pw = main._player(wer)
	ton("creak" if liege.has(wer) else "boing", pw.global_position if pw else wo(Vector3(0, 1.4, 0)), -6.0, 1.2)


func _muetze(i: int, an: bool) -> void:
	if an == muetzen.has(i):
		return
	var p = main._player(i)
	if an:
		muetzen[i] = null
		if p == null:
			return
		if not headless:
			muetzen[i] = ding("Nachtmuetze", p.head, Vector3(0, 0.24, 0.02), 1.25)
			if liege[i] >= ZUHAUSE and bett(liege[i] - ZUHAUSE):  # unter der eigenen Decke
				var b := bett(liege[i] - ZUHAUSE)
				var de: Node3D = fk.teil(b, "leben224", "Bettdecke", Vector3(0, 0.55, 0))
				de.material_override = fk.mat(main.haus.DECKE[(liege[i] - ZUHAUSE) % 4])
				muetzen[i].tree_exiting.connect(func(): if is_instance_valid(de): de.queue_free())
		fk.team.quatsch.tun[i] = {"art": "fn", "t": 0.0, "dauer": 1e9, "f": _liegt}
		return
	var m = muetzen[i]
	muetzen.erase(i)
	if is_instance_valid(m):       # die Mütze hüpft vom Kopf und segelt davon
		var o: Vector3 = m.global_position
		m.reparent(main)
		bogen(m, o, main._flat(o) + Vector3(randf_range(-1.5, 1.5), 0.1, randf_range(-1.5, 1.5)), 0.9, 0.7)
		fort(m, 2.5)
	if p:
		if fk.team.quatsch.tun.get(i, {}).get("dauer", 0.0) == 1e9:
			fk.team.quatsch.tun.erase(i)
		if i == ich_id() and main._flat(p.global_position).distance_to(main._flat(liegt_wo(mein_platz))) < 0.5:
			p.global_position = neben(mein_platz)
		p.model.rotation = Vector3.ZERO
		p.model.position = Vector3.ZERO


## Auf dem Rücken in der Matte, der Kopf liegt außen auf dem Kissen
func _liegt(p: Node3D, t: float) -> void:
	if not liege.has(p.peer_id):
		return
	var daheim: bool = liege[p.peer_id] >= ZUHAUSE
	var d := kopf_zu(liege[p.peer_id])
	var hoch := Vector3.UP if daheim else Vector3.UP.rotated(d, 0.09 * sin(uhr * 1.3 + liege[p.peer_id]))
	var s: Vector3 = p.model.scale
	p.model.global_basis = Basis(d.cross(-hoch) * s.x, d * s.y, -hoch * s.z)
	p.model.global_position = liegt_wo(liege[p.peer_id]) + Vector3(0, 0.76 if daheim else HOCH - 0.2, 0)
	p.leg_l.rotation = Vector3(0.22, 0, -0.08)
	p.leg_r.rotation = Vector3(0.12, 0, 0.08)
	p.arm_l.rotation = Vector3(0.75 + 0.05 * sin(t * 1.6), 0, 0.42)
	p.arm_r.rotation = Vector3(0.75 + 0.05 * sin(t * 1.6), 0, -0.42)
	p.head.rotation = Vector3(-0.3, 0.25 * sin(t * 0.4), 0)


## player.gd: die Figur bleibt liegen, bis sie loslaufen oder springen will
func haelt(p: CharacterBody3D) -> bool:
	if not liege.has(p.peer_id):
		return false
	if p.riding or rausch.is_empty() and p._playing() and (Input.is_action_just_pressed("jump") or Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5):
		aufstehen()
		return false
	mein_platz = liege[p.peer_id]
	p.global_position = liegt_wo(mein_platz)   # die ganze Figur, denn player.weich() setzt das Bild jedes Mal wieder über den Körper
	p.velocity = Vector3.ZERO
	return true


## Dahin zeigt der Kopf
func kopf_zu(k: int) -> Vector3:
	if k >= ZUHAUSE and bett(k - ZUHAUSE):
		return bett(k - ZUHAUSE).global_basis.z.normalized()
	return (node.global_basis * richtung(k % ZUHAUSE)).normalized()


func liegt_wo(k: int) -> Vector3:
	if k >= ZUHAUSE and bett(k - ZUHAUSE):
		return bett(k - ZUHAUSE).global_position - kopf_zu(k) * 0.98
	return node.global_position + (node.global_basis * richtung(k)).normalized() * (AB - 0.92)


## Boden neben der Matte: hier steigt man aus
func neben(k: int) -> Vector3:
	if k >= ZUHAUSE and bett(k - ZUHAUSE):  # auf der Seite, auf der mehr Stube ist
		var b := bett(k - ZUHAUSE)
		return b.global_transform * Vector3(0.85 if (b.transform * Vector3(1, 0, 0)).length() < (b.transform * Vector3(-1, 0, 0)).length() else -0.85, 0.05, -0.2)
	return node.global_position + (node.global_basis * richtung(k).rotated(Vector3.UP, 0.62)).normalized() * 2.0 + Vector3(0, 0.1, 0)


func aufstehen() -> void:
	liege.erase(ich_id())
	_muetze(ich_id(), false)
	req_liegen.rpc_id(1, false)


## Blick von vorn auf den ganzen Baum, so sieht man, wer schon liegt
func _kamera(an: bool) -> void:
	if headless:
		return
	var lp = main.local_player
	if an:
		set_meta("ego", lp.first_person)
		if lp.first_person:
			lp.toggle_view()
		kam = Camera3D.new()
		kam.fov = 58.0
		main.add_child(kam)
		kam.look_at_from_position(wo(Vector3(1.6, 4.0, -5.4)), wo(Vector3(0, 0.9, 0)))
		if mein_platz >= ZUHAUSE and bett(mein_platz - ZUHAUSE):
			_stubenblick(mein_platz - ZUHAUSE)
		kam.make_current()
	elif is_instance_valid(kam):
		kam.queue_free()
		lp.cam.make_current()
		if get_meta("ego", false) and not lp.first_person:
			lp.toggle_view()
	if not an:
		schau_zeigen(false)


## Im Haus: aus der Ecke gegenüber auf das Kopfkissen, im Zelt durch den Eingang
func _stubenblick(i: int) -> void:
	var b := bett(i)
	var st := int(main.haus.grund[i].st)
	var g: float = main.haus.INNEN[st] - 0.25
	var von: Vector3 = b.position - b.basis.z * 2.6
	von.x = -signf(b.position.x) * 0.9
	von = Vector3(0.35, 1.25, -2.7) if st < 2 else Vector3(clampf(von.x, -g, g), 2.05, clampf(von.z, -g, g))
	var h: Transform3D = main.haus.grund[i].haus.global_transform
	kam.fov = 66.0
	kam.look_at_from_position(h * von, b.global_transform * Vector3(0, 0.75, 0.25))


## Die Nacht rauscht vorbei: jeder Rechner dreht selbst an der Uhr, am Ende sagt der Host die genaue Zeit
@rpc("authority", "call_local", "reliable")
func nacht_fx(von: float, weit: float, z: int) -> void:
	rausch = {"von": von, "weit": weit, "t": 0.0, "z": z, "wer": liege.duplicate(), "nr": fk.stimmung.wach.morgen_nr()}
	ton("huhu", wo(Vector3(0, 2.6, 0)) if node else null, 0.0, 0.9)


func _rauschen(delta: float) -> void:
	rausch.t += delta / RAUSCH_S
	var k := smoothstep(0.0, 1.0, minf(1.0, rausch.t))
	main.day_time = fposmod(float(rausch.von) + float(rausch.weit) * k, 1.0)
	if rausch.t < 1.0:
		return
	var z: int = rausch.z
	var schlief: Dictionary = rausch.get("wer", {})
	var nr: int = rausch.get("nr", 0)
	rausch = {}
	if multiplayer.is_server():
		main.sync_time.rpc(main.day_time, main.zeit())
		var wer: Array = liege.keys()
		liege = {}
		stand_fx.rpc(liege, 0)
		if z < 0:
			main.grossmomente.affentag(wer)
	if z < 0:
		_affenmorgen()
		return
	if headless:
		return
	ton("huhn", wo(Vector3(0, 2.0, 0)), 0.0, 1.0)
	_aufwachen(schlief, nr, z)


## Update 223: jeder steigt auf seine eigene Art aus der Matte (aufwachen.gd). Den Traum gibt es jeden dritten Morgen dazu
func _aufwachen(schlief: Dictionary, nr: int, z: int) -> void:
	var w: Node = fk.stimmung.wach
	var ich := schlief.has(ich_id())
	for i in schlief:
		var p = main._player(i)
		if p == null:
			continue
		liege.erase(i)   # der Host sagt es gleich auch, bis dahin läge man sonst wieder drin
		_muetze(i, false)
		if i == ich_id():
			_kamera(false)
			war_ich = false
			p.global_position = neben(schlief[i])
			var ab: Vector3 = p.global_position - node.global_position
			p.yaw = atan2(-ab.x, -ab.z)
		w.los(p, w.art_von(p, nr))
	if ich:
		await get_tree().create_timer(w.DAUER).timeout
	main.show_banner("GUTEN MORGEN!", w.SAGT[w.art_von(main.local_player, nr)] if ich and nr % 3 != 0 else TRAUM[(z + ich_id()) % TRAUM.size()])


## Update 220: wer geschlafen hat, steht als Affe vor dem Baum und sieht sich kurz von vorn
func _affenmorgen() -> void:
	if not war_ich:
		return
	var lp = main.local_player
	_muetze(ich_id(), false)
	lp.global_position = wo(Vector3((mein_platz - 1.5) * 1.1, 0.1, -3.0))
	lp.yaw = node.global_rotation.y
	if is_instance_valid(kam):
		affe_ms = Time.get_ticks_msec() + 3600
		kam.fov = 56.0
		kam.look_at_from_position(wo(Vector3(0.5, 1.7, -7.0)), wo(Vector3(0, 0.8, -3.0)))


# ---------------------------------------------------------------- Die Eule holt alle, die noch wach sind

const EULE_S := 14.0          # so lange bleibt sie stehen
const EULE_PAUSE := 26.0

func _eulen(delta: float, spieler: Dictionary) -> void:
	var soll: Array = [] if liege.is_empty() or not nacht() or not rausch.is_empty() else spieler.keys().filter(func(i): return not liege.has(i))
	for i in rufer.keys():
		if not i in soll:
			if rufer[i].n:
				fort(rufer[i].n)
			rufer.erase(i)
	for i in soll:
		var p: Node3D = spieler[i]
		if i == ich_id() and (not main.tutor.fertig() or fk.im_lied() or main.film.an) or not rufer.has(i) and ich_ab(p.global_position) > 50.0:
			continue
		var r: Dictionary = rufer.get_or_add(i, {"n": null, "t": 1.0, "nr": 0})
		r.t -= delta
		if r.n:
			r.n.rotation.z = 0.05 * sin(uhr * 4.0)
			if r.t < EULE_PAUSE or main._flat(r.n.global_position).distance_to(main._flat(p.global_position)) > 9.0:
				r.t = minf(r.t, EULE_PAUSE)
				r.erase("blase")
				fort(r.n)
				r.n = null
		elif r.t < 0.0 and p.is_on_floor():
			r.t = EULE_PAUSE + EULE_S
			r.nr += 1
			var vorn: Vector3 = -main._flat(Vector3(sin(p.yaw), 0, cos(p.yaw))).normalized()
			var n := Node3D.new()
			main.add_child(n)
			n.set_meta("darf_rein", true)
			fk.teil(n, "tiere", "Eule", Vector3.ZERO, 0.0, 1.1)
			ding("EulenSchild", n, Vector3(0.62, 0.86, 0.0))
			fk.schild(n, "INS BETT!", Vector3(0.62, 0.86, -0.07), 25, Color(0.35, 0.16, 0.08))
			n.global_position = main._flat(p.global_position) + vorn * 2.6 + Vector3(0, p.global_position.y, 0)
			n.rotation.y = atan2(vorn.x, vorn.z)
			plopp(n)
			r.n = n
			sagt(r, 1.7, tr(RUF[(r.nr + i) % RUF.size()]) % main._pname(i), 5.0)
			ton("huhu", n.global_position, -2.0, 1.1)


# ---------------------------------------------------------------- [E]

func target(p: Vector3) -> Array:
	if not node.visible or liege.has(ich_id()) or main._flat(p).distance_to(main._flat(node.global_position)) > 4.6 or not fk.schaut(wo(Vector3(0, 1.4, 0)), 4.6, 0.55):
		return []
	return ["rein"]


func prompt(t: Array) -> String:
	if t[0] == "bett" and not nacht():
		return "[E] Ins Bett legen"
	return "[E] Schlafen, bis es hell wird" if nacht() else "[E] In die Hängematte legen"


func use(t: Array) -> void:
	if t[0] == "bett":
		req_bett.rpc_id(1, false)
	else:
		req_liegen.rpc_id(1, true)


func selbsttest() -> Array:
	var f := []
	var alt := [node.visible, main.local_player.global_position, main.day_time, liege.duplicate()]
	node.visible = true
	liege = {}
	main.local_player.global_position = node.global_position + Vector3(0, 0, 3)
	main.day_time = 0.9
	ms.clear()
	req_liegen(true)
	if not liege.has(ich_id()):
		f.append("schlafplatz: legt sich nicht hin")
	liege[-7] = 1
	var h: int = wache().size()
	liege.erase(-7)
	var n := 0
	while rausch.is_empty() and n < 60:
		n += 1
		_host(0.1)
	if h != 0 or rausch.is_empty():
		f.append("schlafplatz: Nacht geht allein nicht vorbei (%d wach)" % h)
	var klima: Node = main.draussen.klima
	var t0: int = klima.tage()
	klima.letzt_t = main.day_time
	for i in 60:
		if not rausch.is_empty():
			_rauschen(0.1)
			klima._process(0.0)
	if absf(main.day_time - MORGEN) > 0.01 or klima.tage() != t0 + 1 or not liege.is_empty():
		f.append("schlafplatz: Morgen %.3f, Tage +%d, liegt %s" % [main.day_time, klima.tage() - t0, liege])
	main.prog.klima["tage"] = t0
	main.local_player.global_position += Vector3(40, 0, 0)
	ms.clear()
	req_liegen(true)
	if not liege.is_empty():
		f.append("schlafplatz: geht von weit weg")
	liege = {ich_id(): 0}
	war_ich = true
	rausch = {"von": 0.9, "weit": 0.1, "t": 0.99, "z": -1}
	_rauschen(1.0)
	if main.grossmomente.form(ich_id()) != "affe":
		f.append("schlafplatz: wacht nicht als Affe auf")
	main.grossmomente.beenden()
	war_ich = false
	node.visible = alt[0]
	main.local_player.global_position = alt[1]
	main.day_time = alt[2]
	klima.letzt_t = alt[2]
	liege = alt[3]
	return f


func posen() -> void:
	main.shot_posen.append(["schlaf_tag", func():
		main.day_time = 0.45
		await get_tree().create_timer(3.5).timeout
		main._pose(wo(Vector3(2.0, 0.1, -6.0)), wo(Vector3(0, 1.6, 0)), 0.0)
		await get_tree().create_timer(1.2).timeout])
	main.shot_posen.append(["schlaf_nacht", func():
		main.day_time = 0.85
		main._pose(wo(Vector3(0, 0.1, -4.0)), wo(Vector3(0, 1.6, 0)), 0.0)
		ruhig_s = -30.0
		req_liegen(true)
		await get_tree().create_timer(2.0).timeout])
	main.shot_posen.append(["schlaf_eule", func():
		aufstehen()
		main._pose(wo(Vector3(-1.0, 0.1, -9.0)), wo(Vector3(0, 1.6, 0)), 0.0)
		liege = {-5: 0}
		await get_tree().create_timer(2.4).timeout
		liege = {-5: 0}])
	main.shot_posen.append(["schlaf_affe", func():
		main.unlocked_zone = maxi(2, main.unlocked_zone)
		main.day_time = 0.3
		liege = {ich_id(): 1}
		_kamera(true)
		war_ich = true
		mein_platz = 1
		rausch = {"von": 0.29, "weit": 0.01, "t": 0.99, "z": -1}
		_rauschen(1.0)
		affe_ms = Time.get_ticks_msec() + 900000
		await get_tree().create_timer(3.0).timeout])
