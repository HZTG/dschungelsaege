extends "res://fern216.gd"
## Update 216: drei kleine Höhlen mit Gängen. Zone 8 die Socken-Höhle (hier leben alle verschwundenen Socken und fliegen herum: fang fünf), Zone 10 die
## Maulwurf-Disko (spring immer auf die Platte, die leuchtet, zehnmal), Zone 13 die Käse-Höhle (einer der Käse ist eine verkleidete Maus). Jede hat ein
## Loch im Wald und hinten einen Gang zur nächsten Höhle, so kommt man schnell weit herum. Der Raum entsteht erst, wenn man drin ist.
## Host: spiel, stand_. Stand: prog.fern.loch8 {n: wie oft geschafft, d: war schon jemand drin}

const PLATZ := AABB(Vector3(-1.9, 0, -1.2), Vector3(3.8, 2.4, 2.4))
const ARTEN := ["socken", "disko", "kaese"]
const ZONEN := [8, 10, 13]
const NAMEN := ["Sockenhöhle", "Maulwurf-Disko", "Käsehöhle"]
const UNTER := ["Hier wohnen alle Socken, die je verschwunden sind", "Tief unter der Erde wird getanzt", "Es riecht nach Käse. Und jemand piepst"]
const TIEF := -2700.0
const START := Vector3(0, 0.1, -6.6)
const RAUS := Vector3(0, 0, -8.1)
const GANG := Vector3(0, 0, 8.0)
const SOCKEN := 5
const TANZ := 10
const TAKT := 4.0
const KAESE := [Vector3(-3.6, 0, 1.5), Vector3(-1.3, 0, 3.6), Vector3(1.5, 0, 3.3), Vector3(3.7, 0, 1.2), Vector3(0.1, 0, 0.6)]
const PLATTEN := [Vector3(-2.2, 0, -1.4), Vector3(2.2, 0, -1.4), Vector3(-2.2, 0, 2.4), Vector3(2.2, 0, 2.4), Vector3(0, 0, 0.5)]
const KAPUTT := ["Ich bin ein Käse. Ein ganz normaler Käse. Piep.", "Löcher? Das sind Bauchnabel!", "Nicht drücken! Ich bin reif!"]

var i_ := 0
var raum: Node3D
var ziele: Array = []
var gast: Array = []
var kugel: Node3D
var stand_ := 0               # geschafft in diesem Spiel (Host sagt es allen)
var dran := 0                 # Platte oder Käse, um die es geht
var bis := 0.0                # Disko: so lange zählt die Platte
var ruhe := 0.0
var rede_: Label3D
var rede_t := 0.0
var alt_far := 0.0
var alt_oben := false
var tick := 0.0


func _init() -> void:
	_ort(0)


func _ort(i: int) -> void:
	i_ = i
	_neu("loch%d" % ZONEN[i], ZONEN[i], 3.2, NAMEN[i], ["Lumi: Aus dem Loch da vorne flattert eine Socke. Eine linke!", "Lumi: Der Boden wummert. Da unten läuft Musik!", "Lumi: Riecht ihr das? Aus dem Hügel da vorne kommt Käseluft."][i], "raum")


func mitte() -> Vector3:
	return Vector3(4000.0, 0, TIEF - 60.0 * i_)


func drinnen(p: Vector3) -> bool:
	return main._flat(p).distance_to(mitte()) < 15.0


func gaeste() -> Array:
	return main.players_node.get_children().filter(func(p): return drinnen(p.global_position))


## Der nächste Raum im Kreis, dessen Zone offen ist
func weiter() -> Node:
	var l := [fk.fern_loch, fk.fern_loch10, fk.fern_loch13]
	for k in [1, 2]:
		var m: Node = l[(i_ + k) % 3]
		if m.offen():
			return m
	return null


func aufbau() -> void:
	fern("Hoehlenloch")
	fk.schild(drin, ["SOCKENHÖHLE", "DISKO UNTEN", "HIER KEIN KÄSE"][i_], Vector3(0, 2.5, -0.75), 52, Color(1.0, 0.95, 0.8))
	for s in [-1.0, 1.0]:
		saeule(0.5, 2.0, Vector3(s * 1.2, 0, 0.2))
	if i_ == 0:
		for k in 3:
			fern("Socke", Vector3(-1.0 + k, 2.35, -0.55), null, 0.8)


func bild(_delta: float) -> void:
	if i_ == 1 and fposmod(uhr, 0.5) < 0.02:
		ton("bongo", Vector3.ZERO, -14.0, 0.6)


func _process(delta: float) -> void:
	super(delta)
	if main == null or not main.in_game or main.local_player == null:
		return
	if multiplayer.is_server():
		_host_raum(delta)
	var hier := drinnen(main.local_player.global_position)
	if hier and raum == null:
		_raum_bauen()
	elif not hier and raum:
		_raum_weg()
	if raum and not headless:
		var lp = main.local_player
		lp.cam.far = 60.0
		if lp.mob:
			alt_oben = true
			lp.sicht_oben(false)
		uhr += delta * float(node == null or not node.visible or not liegt_heute())   # durch den Gang kommt man auch, wenn das Loch heute nicht da ist
		rede_t -= delta
		rede_.visible = rede_t > 0.0
		_raum_bild(delta)


# ---------------------------------------------------------------- Raum

func rin(mesh: String, pos := Vector3.ZERO, gr := 1.0, datei := "", eltern: Node3D = null) -> MeshInstance3D:
	var m: MeshInstance3D = fk.stumpf.ding(mesh, eltern if eltern else raum, pos, gr, datei if datei != "" else glb)
	return m


func _raum_bauen() -> void:
	raum = Node3D.new()
	raum.name = "KleineHoehle%d" % i_
	main.add_child(raum)
	raum.global_position = mitte()
	alt_far = main.local_player.cam.far if main.local_player.cam else 0.0
	alt_oben = false
	var alt := drin
	drin = raum
	rin("RaumFels")
	rin("RaumBoden")
	planke(Vector3(20, 0.4, 20), Vector3(0, -0.2, 0))
	for k in 20:
		var w := k * TAU / 20.0
		var b := planke(Vector3(2.9, 6.0, 0.6), Vector3(sin(w) * 8.6, 3.0, cos(w) * 8.6))
		b.rotation.y = w
	drin = alt
	rin("Hoehlenloch", RAUS)
	rin("Hoehlenloch", GANG).rotation.y = PI
	fk.schild(raum, "HINAUS", RAUS + Vector3(0, 2.7, 0.9), 60, Color(1, 0.95, 0.8), 0.0).double_sided = false
	fk.schild(raum, "GANG", GANG + Vector3(0, 2.7, -0.9), 60, Color(1, 0.95, 0.8))
	rede_ = fk.blase(raum, 3.0)
	rede_.visible = false
	ziele = []
	gast = []
	match i_:
		0:
			for k in SOCKEN + 3:
				ziele.append(rin("Socke", Vector3.ZERO, 1.5))
			for k in 9:
				var a := k * TAU / 9.0 + 0.35
				rin("Socke", Vector3(sin(a) * 7.4, 0.95 + 0.2 * (k % 3), cos(a) * 7.4), 1.2).rotation.y = a
			gast.append(rin("WurmMama", Vector3(0, 0, 5.2), 2.4))
		1:
			kugel = rin("Glitzerkugel", Vector3(0, 3.7, 0.5), 1.0)
			for k in PLATTEN.size():
				ziele.append(rin("Tanzplatte", PLATTEN[k], 1.1))
			for k in 4:
				var a := 0.9 + k * 1.47
				var m := rin("Maulwurf", Vector3(sin(a) * 5.6, 0, cos(a) * 5.6), 1.0)
				m.rotation.y = a
				gast.append(m)
			if not main.mobile:
				var l := OmniLight3D.new()
				l.name = "Discolicht"
				l.position = Vector3(0, 3.2, 0.5)
				l.omni_range = 9.0
				l.light_energy = 2.0
				raum.add_child(l)
		2:
			for k in KAESE.size():
				ziele.append(rin("Kaese", KAESE[k], 1.0))
			gast.append(rin("HwMaus", Vector3(0, 0, 5.4), 2.4, GO))
			for k in 6:
				var a := k * TAU / 6.0 + 0.5
				rin("Kaese", Vector3(sin(a) * 7.0, 0, cos(a) * 7.0), 0.8).rotation.y = a * 2.0
	stand_wuensch.rpc_id(1)


func _raum_weg() -> void:
	raum.queue_free()
	raum = null
	if headless:
		return
	var lp = main.local_player
	if not [fk.fern_loch, fk.fern_loch10, fk.fern_loch13].any(func(m): return m.drinnen(lp.global_position)):
		lp.cam.far = alt_far
		if alt_oben:
			lp.sicht_oben(true)
	alt_oben = false


func rsagen(text: String, pos: Vector3, sek := 3.0) -> void:
	if raum == null or headless:
		return
	rede_.text = text
	rede_.position = pos
	rede_t = sek


func rton(nm: String, pos := Vector3.ZERO, laut := 0.0, hoch := 1.0) -> void:
	main.play_sfx(nm, mitte() + pos + Vector3(0, 1, 0), laut, hoch)


func socke_ort(k: int) -> Vector3:
	var t := uhr * (0.35 + 0.05 * k) + k * 2.1
	return Vector3(sin(t) * (2.0 + 0.55 * k), 1.5 + 0.55 * sin(uhr * 1.3 + k * 1.7), cos(t * 1.13) * (1.6 + 0.5 * k))


func _raum_bild(delta: float) -> void:
	tick += delta
	var l: Vector3 = main.local_player.global_position - mitte()
	match i_:
		0:
			for k in ziele.size():
				var z_: Node3D = ziele[k]
				z_.visible = not stand_ & (1 << k)
				var neu_ := socke_ort(k) + Vector3(0, 0.3, 0)
				var v := neu_ - z_.position
				z_.position = neu_
				z_.rotation = Vector3(0.6 * sin(uhr * 9.0 + k), atan2(-v.x, -v.z), 0.5 * sin(uhr * 7.0 + k))
				if z_.visible and tick > 0.4 and (l + Vector3(0, 1.0, 0)).distance_to(z_.position - Vector3(0, 0.6, 0)) < 1.25:
					tick = 0.0
					req_innen.rpc_id(1, k)
			gast[0].rotation.z = 0.15 * sin(uhr * 2.2)
		1:
			kugel.rotation.y += delta * 0.8
			var licht: OmniLight3D = raum.get_node_or_null("Discolicht")
			if licht:
				licht.light_color = Color.from_hsv(fposmod(uhr * 0.25, 1.0), 0.6, 1.0)
			for k in ziele.size():
				var an: bool = k == dran and stand_ < TANZ
				ziele[k].scale = Vector3.ONE * 1.1 * (1.0 + (0.12 * absf(sin(uhr * 8.0)) if an else 0.0))
				ziele[k].position.y = 0.1 + 0.05 * absf(sin(uhr * 8.0)) if an else -0.05
				if an and tick > 0.35 and Vector2(l.x - PLATTEN[k].x, l.z - PLATTEN[k].z).length() < 0.95:
					tick = 0.0
					req_innen.rpc_id(1, k)
			for k in gast.size():
				var b := uhr * TAU * 0.95 + k * 0.4
				gast[k].position.y = 0.28 * absf(sin(b * 0.5))
				gast[k].rotation.z = 0.22 * sin(b * 0.5)
			if fposmod(uhr, 0.526) < delta:
				rton("bumm", Vector3.ZERO, -12.0, 1.3)
				if int(uhr / 0.526) % 2:
					rton("rassel", Vector3.ZERO, -14.0)
		2:
			for k in ziele.size():
				var echt: bool = k == dran and stand_ < 3
				ziele[k].rotation.z = 0.10 * sin(uhr * 28.0) if echt and fposmod(uhr, 2.6) < 0.35 else 0.0
				ziele[k].position.y = 0.12 * absf(sin(uhr * 14.0)) if echt and fposmod(uhr + 1.0, 5.2) < 0.4 else 0.0
			gast[0].rotation.z = 0.08 * sin(uhr * 5.0)


# ---------------------------------------------------------------- Host

func _host_raum(delta: float) -> void:
	ruhe -= delta
	such_leer -= delta
	if such_leer > 0.0:
		return
	such_leer = 0.5
	if gaeste().is_empty():
		if stand_ != 0:
			_setz(0, randi() % 5)
		return
	if i_ == 1 and stand_ > 0 and stand_ < TANZ and bis > 0.0:
		bis -= 0.5
		if bis <= 0.0:         # zu langsam: von vorn, kein Drama
			_setz(0, randi() % 5)
			rfx.rpc("lahm", [])


var such_leer := 0.0


func _setz(s: int, d: int) -> void:
	stand_ = s
	dran = d
	stand_fx.rpc(s, d)


@rpc("any_peer", "call_local", "reliable")
func stand_wuensch() -> void:
	if multiplayer.is_server():
		stand_fx.rpc_id(main._sender(), stand_, dran)


@rpc("authority", "call_local", "reliable")
func stand_fx(s: int, d: int) -> void:
	stand_ = s
	dran = d


func geschafft() -> bool:
	return stand_ >= TANZ if i_ == 1 else stand_ >= 3 if i_ == 2 else _bits(stand_) >= SOCKEN


static func _bits(v: int) -> int:
	var n := 0
	while v > 0:
		n += v & 1
		v >>= 1
	return n


## Im Raum: Socke k gefangen, Platte k getroffen, auf Käse k gezeigt
@rpc("any_peer", "call_local", "reliable")
func req_innen(k: int) -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or not drinnen(p.global_position) or geschafft() or ruhe > 0.0 or k < 0 or k > 7:
		return
	match i_:
		0:
			if stand_ & (1 << k):
				return
			_setz(stand_ | (1 << k), 0)
			rfx.rpc("socke", [k, _bits(stand_)])
		1:
			if k != dran or main._flat(p.global_position).distance_to(mitte() + PLATTEN[k % 5]) > 2.6:
				return
			bis = TAKT
			_setz(stand_ + 1, (dran + 1 + randi() % 4) % 5)
			rfx.rpc("platte", [k, stand_])
		2:
			if k > 4:
				return
			ruhe = 1.4
			if k != dran:
				rfx.rpc("falsch", [k, randi() % 3])
				return
			_setz(stand_ + 1, (dran + 1 + randi() % 4) % 5)
			rfx.rpc("maus", [k, stand_])
	if geschafft():
		merke("n", x("n") + 1)
		rfx.rpc("fertig", [])
		lohn(gaeste(), ["honig", "goldpilz", "gold"][i_], 1, ["Die Socken bedanken sich fürs Mitspielen.", "Der Maulwurf-DJ schenkt dir seinen Gewinn.", "Der kleine Käsedieb gibt dir etwas ab. Den Käse behält er."][i_])
		get_tree().create_timer(20.0).timeout.connect(func():
			if geschafft():
				_setz(0, randi() % 5))


@rpc("authority", "call_local", "reliable")
func rfx(was: String, d: Array) -> void:
	if raum == null or headless:
		return
	match was:
		"socke":
			rton("pop", socke_ort(d[0]), 0.0, 0.9 + 0.1 * d[1])
			rton("kicher", socke_ort(d[0]), -4.0, 1.5)
			main.chips(mitte() + socke_ort(d[0]), Color(1, 0.5, 0.45), 12)
			main.float_text(mitte() + socke_ort(d[0]) + Vector3(0, 0.6, 0), "%d von %d" % [d[1], SOCKEN], Color(1, 0.9, 0.5), 60)
			rsagen(["Ha! Eine linke!", "Die da gehört Olaf!", "Vorsicht, die beißt! Nein, nur Spaß.", "Noch eine! Die riecht nach Sommer.", "Alle da!"][clampi(d[1] - 1, 0, 4)], Vector3(0, 3.2, 5.0), 2.4)
		"platte":
			rton("marimba", PLATTEN[d[0]], 2.0, pow(2.0, [0, 2, 4, 7, 9, 12, 14, 16, 19, 21][clampi(d[1] - 1, 0, 9)] / 12.0) * 0.6)
			main.chips(mitte() + PLATTEN[d[0]] + Vector3(0, 0.3, 0), Color.from_hsv(randf(), 0.6, 1.0), 14)
			main.float_text(mitte() + PLATTEN[d[0]] + Vector3(0, 2.4, 0), str(d[1]), Color.from_hsv(d[1] * 0.1, 0.5, 1.0), 80)
			if d[1] == 1:
				rsagen("Ein neuer Tänzer! Immer auf die Platte, die hüpft!", Vector3(0, 3.0, 4.6), 3.0)
			elif d[1] == 6:
				rsagen("Schaut euch diese Beine an! Zwei Stück!", Vector3(0, 3.0, 4.6), 2.5)
		"lahm":
			rsagen("Zu langsam! Macht nichts, wir sehen sowieso schlecht.", Vector3(0, 3.0, 4.6), 3.0)
			rton("quak", Vector3.ZERO, 0.0, 0.5)
		"falsch":
			pop(ziele[d[0]], 0.2)
			rton("platsch", KAESE[d[0]], -2.0, 0.8)
			rsagen(["Das ist nur Käse. Guter Käse.", "Autsch? Nein. Käse sagt nicht Autsch.", "Der Käse schweigt. Weil er Käse ist."][int(d[1]) % 3], KAESE[d[0]] + Vector3(0, 1.9, 0), 1.6)
		"maus":
			var o: Vector3 = KAESE[d[0]]
			pop(ziele[d[0]], 0.4)
			rton("quiek", o, 3.0)
			rsagen("PIEP! Wie hast du das gemerkt?" if d[1] < 3 else "Na gut! Ich bin KEIN Käse! Ich bin Kevin!", o + Vector3(0, 1.9, 0), 2.4)
			main.chips(mitte() + o + Vector3(0, 0.8, 0), Color(1, 0.85, 0.35), 18)
			var m := rin("HwMaus", o, 1.5, GO)
			var tw := m.create_tween()
			tw.tween_property(m, "position", o + Vector3(0, 1.6, 0), 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(m, "position", o, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(m, "position", Vector3(0, 0, 6.6), 0.8)
			tw.tween_callback(m.queue_free)
		"fertig":
			rton("fanfare", Vector3.ZERO, 0.0)
			rton("applaus", Vector3.ZERO, 0.0)
			main.confetti_at(mitte() + Vector3(0, 3.0, 0.5))
			for g in gast:
				pop(g, 0.4, 0.9)
			in_("s", 1.2, func(): rsagen(["Alle wieder in der Schublade! Bis sie morgen wieder ausreißen.", "WAHNSINN! Die Tanzfläche gehört dir!", "Ihr habt alle Mäuse erwischt. Der Rest ist wirklich Käse. Glaube ich."][i_], Vector3(0, 3.1, 4.8), 5.0))


func in_(_n: String, sek: float, f: Callable) -> void:
	get_tree().create_timer(sek).timeout.connect(func():
		if raum:
			f.call())


# ---------------------------------------------------------------- Hinein und hinaus

func tat(s: int, _i: int) -> void:
	if x("d") == 0:
		merke("d", 1)
	rein.rpc_id(s)


@rpc("authority", "call_local", "reliable")
func rein() -> void:
	main.play_sfx("huiii", null, -4.0)
	main._fade(func():
		main.teleport_to(mitte() + START)
		main.local_player.yaw = PI
		main.show_banner(tr(NAMEN[i_]).to_upper(), UNTER[i_]))


func raus() -> void:
	main._fade(func():
		main.teleport_to(wo(Vector3(0, 0.2, -2.8)) if node.visible else main.SPAWN)
		main.local_player.yaw = node.rotation.y)


func target(p: Vector3) -> Array:
	if raum:
		var l: Vector3 = p - mitte()
		if l.distance_to(RAUS) < 3.4 and fk.schaut(mitte() + RAUS + Vector3(0, 1.0, 0), 3.4, 0.6):
			return ["loch", 1]
		if l.distance_to(GANG) < 3.4 and fk.schaut(mitte() + GANG + Vector3(0, 1.0, 0), 3.4, 0.6):
			return ["loch", 2]
		if i_ == 2 and stand_ < 3:
			for k in KAESE.size():
				if fk.schaut(mitte() + KAESE[k] + Vector3(0, 0.4, 0), 2.6, 0.86):
					return ["loch", 10 + k]
		return []
	return ["loch", 0] if drin and fk.schaut(wo(Vector3(0, 1.0, -0.4)), 3.6, 0.7) else []


func prompt(t: Array) -> String:
	if t[1] >= 10:
		return "[E] Dieser Käse hat Ohren!"
	if t[1] == 2:
		var w := weiter()
		return tr("[E] Durch den Gang: %s") % tr(NAMEN[w.i_]) if w else "[E] Durch den Gang spähen"
	return ["[E] Hineinkriechen", "[E] Hinausklettern"][t[1]]


func use(t: Array) -> void:
	match int(t[1]):
		0:
			will(0)
		1:
			raus()
		2:
			var w := weiter()
			if w:
				w.rein()
			else:
				main.notify_local("Der Gang ist noch zugeschüttet. Er führt in eine Zone, die ihr noch nicht freigeschaltet habt.")
				main.play_sfx("stein", null, -2.0)
		_:
			req_innen.rpc_id(1, int(t[1]) - 10)


func probe() -> Array:
	var f := []
	var lp = main.local_player
	lp.global_position = mitte() + START
	if not drinnen(lp.global_position):
		f.append("%s: Start liegt nicht im Raum" % art)
	_raum_bauen()
	_setz(0, 2)
	for k in 14:
		ruhe = 0.0
		if geschafft():
			break
		if i_ == 1:
			lp.global_position = mitte() + PLATTEN[dran]
		req_innen(k if i_ == 0 else dran)
		_raum_bild(0.1)
	if not geschafft() or x("n") != 1 or fk.heute_n(1, "fern_" + art) != 1:
		f.append("%s: Spiel nicht geschafft (%d)" % [art, stand_])
	if weiter() == null:
		f.append("%s: der Gang führt nirgends hin" % art)
	raum.queue_free()
	raum = null
	stand_ = 0
	return f


func bilder() -> Array:
	return [["loch%d" % wild, Vector3(0.6, 0, -5.4), Vector3(0, 0, 0), 0.45, func(): pass, 0.0]]


func posen() -> void:
	super()
	main.shot_posen.append(["loch%d_innen" % wild, func():
		main.unlocked_zone = maxi(main.unlocked_zone, wild)
		main._pose(mitte() + Vector3(0, 0.1, -6.4), mitte(), -0.02)
		await get_tree().create_timer(1.5).timeout
		dran = 4
		rfx("platte" if i_ == 1 else "maus" if i_ == 2 else "socke", [4, 1])
		await get_tree().create_timer(0.4).timeout])
