extends "res://spassort.gd"
## Update 170 "Instrumente aus eigenem Holz": In der Klangwerkstatt an der Nordstraße wird aus jedem Holz ein Instrument.
## - Jede offene Zone gibt ein Holz, jedes Holz hat sein Instrument (FORM) und seinen eigenen Klang (_werte): Nebelholz wird eine Flöte, Ebenholz ein Klavier.
## - Anklopfen lässt das Holz hören, Bauen kostet Holz aus dem Lager. Gebautes gehört allen und liegt im Regal.
## - Gespielt wird wie am Instrumenten-Ständer (campmusik.gd): Instrument-Nummer AB + Zone. Aufnehmen und "Band, spiel das!" gehen auch.
## Daten: main.prog.klangholz [Zonen]

const PLATZ := AABB(Vector3(-1.6, 0, -1.0), Vector3(3.2, 2.9, 2.0))
const RINGE := [28.0]
const AB := 10                 # Instrument-Nummern unter 10 gehören campmusik.INSTR
const N := 25
const HOLZ := [30, 220]        # Preis für das erste und das letzte Holz
const NAME := ["Flöte aus %s", "Klavier aus %s", "Harfe aus %s", "Klangstäbe aus %s", "Horn aus %s"]
const TEIL := ["", "KlangKlavier", "KlangHarfe", "KlangStaebe", "KlangHorn"]
const BILD := ["mu_floete", "mu_akkordeon", "mu_geige", "mu_trommel", "mu_trichter"]
## static var statt const, was Hintergrund-Aufgaben lesen: feste Listen sind in Godot 4.4 nicht fadensicher (falsche Werte, Absturz)
static var FORM := [3, 2, 0, 4, 3, 2, 0, 2, 1, 4, 2, 1, 0, 3, 4, 4, 3, 3, 2, 0, 1, 4, 3, 2, 1]   # je Zone: 0 Flöte, 1 Klavier, 2 Harfe, 3 Klangstäbe, 4 Horn
const WIE := ["Klingt hohl und fröhlich.", "Riecht nach Harz und klingt nach Wald.", "Leise, wie Wind im Farn.", "Ein bisschen quietschig, aber lieb.", "Weich und rund, fast zum Essen.",
	"Warm wie ein Nachmittag am Fluss.", "Klingt, als käme sie aus dem Nebel.", "Zart. Bienen hören zu.", "Voll und dunkel, wie im Konzertsaal.", "Blubbert ein wenig.",
	"Schwingt lange nach.", "Tief, klar und sehr vornehm.", "Hell und schnell.", "Knackig wie Herbstlaub.", "Klingt nach Abend am Wasser.",
	"Faucht erst, dann glüht es.", "Trocken und ein bisschen traurig.", "Klingelt wie Eis im Glas.", "Leuchtet beim Spielen fast.", "So leicht, dass es beinahe schwebt.",
	"Süß wie Kirschkuchen.", "Glänzt und klingt auch so.", "Funkelt noch lange nach.", "Jeder Ton hat viele Farben.", "Uralt, tief und weise."]

var klaenge := {}              # Zone -> AudioStreamWAV
var arbeit := {}               # Zone -> Aufgabe im Hintergrund
var _neu := {}
var regal := ""
var regal_n: Node3D
var probe := []                # [Zone, noch zu spielende Töne, Zeit]


func offen() -> bool:
	return band_offen(2)


func habe() -> Array:
	return main.prog.get("klangholz", []).map(func(z): return int(z))


static func form(z: int) -> int:
	return FORM[clampi(z, 1, N) - 1]


static func preis_holz(z: int) -> int:
	return roundi(lerpf(HOLZ[0], HOLZ[1], (z - 1) / float(N - 1)) / 5.0) * 5


## Name eines Instruments (Nummer wie in campmusik), schon übersetzt
func titel(i: int) -> String:
	var z := i - AB
	return tr(NAME[form(z)] % tr(main.ZONES[z].wood))


static func bild(i: int) -> String:
	return BILD[form(i - AB)]


# ---------------------------------------------------------------- Klang

## So klingt dieses Holz: hell (Obertöne), lang (s), schweb (zweite Stimme daneben), glas (Metall und Kristall statt Holz)
static func _werte(z: int) -> Dictionary:
	var r := fposmod(z * 0.618, 1.0)
	var glas: bool = z in [18, 19, 23, 24]
	return {"hell": 0.25 + 0.6 * r, "lang": (1.6 if glas else 0.55 + 0.7 * fposmod(z * 0.37, 1.0)), "schweb": 0.8 + 0.25 * (z - 16) if z > 16 else 0.0, "glas": glas, "hauch": 0.02 + 0.08 * fposmod(z * 0.29, 1.0)}


static func welle(z: int) -> AudioStreamWAV:
	var rate := 22050
	var f := roundf(440.0 * pow(2.0, (67 - 69) / 12.0))
	var w := _werte(z)
	var fo := form(z)
	var halten := fo in [0, 4]
	var n := int(rate * (1.5 if halten else clampf(float(w.lang) * 1.6, 0.8, 2.0)))
	var b := PackedByteArray()
	b.resize(n * 2)
	# Obertöne als Liste [Verhältnis, Stärke, Abkling]
	var o := []
	match fo:
		0:
			o = [[1.0, 1.0, 0.0], [2.0, 0.1 + 0.35 * w.hell, 0.0], [3.0, 0.16 * w.hell, 0.0]]
		1:
			for k in range(1, 9):
				o.append([k * (1.0 + 0.0004 * k * k), pow(k, -1.9 + 1.1 * w.hell), (1.6 + 0.9 * k) / w.lang])
		2:
			for k in range(1, 7):
				o.append([float(k), pow(k, -1.6 + 0.8 * w.hell) * (0.6 if k % 2 == 0 else 1.0), (1.9 + 1.3 * k) / w.lang])
		3:
			o = [[1.0, 1.0, 1.6 / w.lang], [2.76, 0.5 * w.hell, 3.0 / w.lang], [5.4, 0.3 * w.hell, 5.0 / w.lang]] if w.glas else [[1.0, 1.0, 3.2 / w.lang], [3.93, 0.45 * w.hell, 9.0 / w.lang], [9.2, 0.2 * w.hell, 22.0]]
		4:
			for k in range(1, 9):
				o.append([float(k), pow(k, -1.5 + 0.9 * w.hell), 0.0])
	var summe := 0.0
	for e in o:
		summe += float(e[1])
	var schweb := roundf(w.schweb)
	var rng := RandomNumberGenerator.new()
	rng.seed = z
	var hauch := 0.0
	for s in n:
		var t := float(s) / rate
		var x := 0.0
		for e in o:
			var h: float = e[1]
			if e[2] > 0.0:
				h *= exp(-t * float(e[2]))
			x += sin(TAU * f * float(e[0]) * t) * h
			if schweb > 0.0:
				x += 0.5 * sin(TAU * (f + schweb) * float(e[0]) * t) * h
		x /= summe * (1.5 if schweb > 0.0 else 1.0)
		if fo == 0:
			hauch = lerpf(hauch, rng.randf_range(-1.0, 1.0), 0.35)
			x = (x + hauch * float(w.hauch)) * minf(1.0, t / 0.05) * (1.0 + 0.08 * sin(TAU * 5.0 * t))
		elif fo == 4:
			x *= minf(1.0, t / 0.08) * (1.0 + 0.05 * sin(TAU * 4.0 * t))
		else:
			x = (x + rng.randf_range(-0.3, 0.3) * exp(-t * 180.0)) * minf(1.0, (float(n) / rate - t) * 12.0)
		b.encode_s16(s * 2, int(clampf(x * 0.8, -1.0, 1.0) * 29000.0))
	var a := AudioStreamWAV.new()
	a.format = AudioStreamWAV.FORMAT_16_BITS
	a.mix_rate = rate
	a.data = b
	if halten:  # ganze Schwingungen und ganzes Zittern: die Schleife knackt nicht
		a.loop_mode = AudioStreamWAV.LOOP_FORWARD
		a.loop_begin = int(rate * 0.5)
		a.loop_end = n - 1 if fo == 4 and n < rate * 1.5 else int(rate * 1.5) - 1
	return a


func _rechne(z: int, hin: Array) -> void:
	hin.append(welle(z))


func vorbereiten(i: int) -> void:
	var z := i - AB
	if headless or z < 1 or z > N or klaenge.has(z) or arbeit.has(z):
		return
	_neu[z] = []  # für jede Aufgabe eine eigene Liste: zwei zugleich in dieselbe zu schreiben, ließ Godot abstürzen
	arbeit[z] = WorkerThreadPool.add_task(_rechne.bind(z, _neu[z]))


## Der Klang für campmusik.klinge oder null, solange noch gerechnet wird
func klang(i: int) -> AudioStream:
	vorbereiten(i)
	return klaenge.get(i - AB)


func _exit_tree() -> void:
	for z in arbeit:
		WorkerThreadPool.wait_for_task_completion(arbeit[z])


# ---------------------------------------------------------------- Bauen (Host)

@rpc("any_peer", "call_local", "reliable")
func req_bauen(z: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or z < 1 or z > N or not offen() or z in habe() or z > int(main.unlocked_zone) or not spieler_nah(s, 9.0):
		return
	var kostet := preis_holz(z)
	if main.wood_store < kostet:
		main._tell(s, "Dafür fehlt Holz im Holzlager: %d von %d." % [main.wood_store, kostet])
		return
	main.wood_store -= kostet
	main.prog["klangholz"] = habe() + [z]
	main._send_team(0, "%s hat ein neues Instrument gebaut: %s. Es liegt für alle im Regal." % [main._pname(s), NAME[form(z)] % main.ZONES[z].wood])
	main.sync_prog.rpc(main.prog)
	gebaut.rpc(z)


@rpc("authority", "call_local", "reliable")
func gebaut(z: int) -> void:
	if headless:
		return
	main.chips(node.global_position + Vector3(0, 1.1, 0), main.ZONES[z].bark, 16)
	hoeren(z)
	main.overlay_auffrischen()


## Drei Töne aus diesem Holz
func hoeren(z: int) -> void:
	vorbereiten(AB + z)
	probe = [z, [60, 64, 67], 0.0]


# ---------------------------------------------------------------- Figur und Regal

func _farben(n: Node3D, z: int) -> void:
	var c: Color = main.ZONES[z].bark
	for mi in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.mesh.surface_get_material(i)
			var nm: String = m.resource_name if m else ""
			if nm == "Klangholz" or form(z) == 0:
				mi.set_surface_override_material(i, fk.mat(c.lightened(0.12)))
			elif nm == "KlangholzDunkel":
				mi.set_surface_override_material(i, fk.mat(c.darkened(0.28)))


func _instrument(parent: Node3D, z: int, pos: Vector3, sk: float) -> Node3D:
	var fo := form(z)
	var t: Node3D = fk.teil(parent, "spass", "IFloete", pos, 0.0, sk) if fo == 0 else fk.teil(parent, "band7", TEIL[fo], pos, 0.0, sk)
	_farben(t, z)
	return t


## Für campmusik._bild: das Instrument vor der Brust (n steht auf 1.0 Höhe, 0.42 vor dem Bauch)
func modell(n: Node3D, i: int) -> void:
	var z := i - AB
	match form(z):
		0:
			_instrument(n, z, Vector3(0, 0.34, 0.05), 1.0).rotation.x = -0.55
		1:
			_instrument(n, z, Vector3(0, -0.52, -0.2), 0.62).rotation.y = PI  # Tasten zum Spieler, am Gurt umgehängt
		2:
			_instrument(n, z, Vector3(0.05, 0.05, -0.06), 0.85)
		3:
			_instrument(n, z, Vector3(0, -0.04, -0.12), 0.85).rotation.y = PI
		4:
			_instrument(n, z, Vector3(0.05, 0.1, -0.02), 0.8)


## Hände für campmusik.arme: [links, rechts] im Raum der Figur
func haende(i: int, k: int, stoss: float) -> Array:
	var c := Vector3(0, 1.0, -0.42)
	match form(i - AB):
		0:
			return [c + Vector3(-0.03, 0.22, -0.1), c + Vector3(0.03, 0.08 + 0.01 * k, -0.2)]
		2:
			return [c + Vector3(-0.2 + 0.02 * k, 0.1, -0.1), c + Vector3(0.2, 0.08 + 0.12 * stoss, -0.05)]
		4:
			return [c + Vector3(-0.12, 0.05, -0.05), c + Vector3(0.14, 0.12 + 0.05 * stoss, 0.0)]
	var x := -0.28 + 0.08 * k
	return [c + Vector3(minf(x, -0.06), 0.02 + (0.14 * (1.0 - stoss) if k < 4 else 0.12), -0.02), c + Vector3(maxf(x, 0.06), 0.02 + (0.14 * (1.0 - stoss) if k >= 4 else 0.12), -0.02)]


func _regal() -> void:
	var h := habe()
	if str(h) == regal:
		return
	regal = str(h)
	if regal_n:
		regal_n.queue_free()
	regal_n = Node3D.new()
	node.add_child(regal_n)
	h = h.slice(-8)
	for i in h.size():
		var fo := form(h[i])
		var y: float = [1.36, 1.9][i / 4]
		var pos := Vector3(-1.02 + (i % 4) * 0.68, y + [0.03, 0.0, 0.17, 0.06, 0.15][fo], 0.4)
		var t := _instrument(regal_n, h[i], pos, [0.8, 0.32, 0.38, 0.55, 0.38][fo])
		if fo == 0:
			t.rotation.z = PI / 2
		elif fo == 3:
			t.rotation.x = -0.35


func bauen() -> void:
	node = Node3D.new()
	node.name = "Klangwerkstatt"
	main.add_child(node)
	fk.teil(node, "band7", "Klangwerkstatt", Vector3.ZERO)
	fk.kollision(node, [[Vector3(2.8, 0.95, 0.8), Vector3(0, 0.47, -0.42)], [Vector3(2.8, 2.2, 0.55), Vector3(0, 1.1, 0.45)]])
	fk.schild(node, "Klangwerkstatt", Vector3(0, 2.42, -0.99), 44, Color(0.3, 0.17, 0.07)).visibility_range_end = 40.0
	fk.verstecken(self)


func _process(delta: float) -> void:
	if node == null or main == null or not main.in_game or main.prog.is_empty():
		return
	for z in arbeit.keys():
		if WorkerThreadPool.is_task_completed(arbeit[z]):
			WorkerThreadPool.wait_for_task_completion(arbeit[z])
			arbeit.erase(z)
			klaenge[z] = _neu[z][0]
			_neu.erase(z)
	if not ort_da() or headless:
		return
	_regal()
	if not probe.is_empty() and klaenge.has(probe[0]):
		probe[2] -= delta
		if probe[2] <= 0.0:
			probe[2] = 0.32
			fk.campmusik.klinge(AB + int(probe[0]), probe[1].pop_front(), node.global_position + Vector3(0, 1.2, 0), -3.0, 700)
			if probe[1].is_empty():
				probe = []


# ---------------------------------------------------------------- Ziel, Fenster

func target(_p: Vector3) -> Array:
	if node == null or not node.visible or fk.campmusik.ich >= 0:
		return []
	return ["bank"] if fk.schaut(node.global_position + Vector3(0, 1.1, 0), 4.4, 0.86) else []


func prompt(_t: Array) -> String:
	return "[E] Instrumente aus Holz bauen"


func use(_t: Array) -> void:
	fk.oeffnen(self)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "KLANGWERKSTATT"
	g.hinweis(body, "Jedes Holz klingt anders. Klopf an und hör zu. Was ihr baut, gehört allen und liegt im Regal.")
	var h := habe()
	if not h.is_empty():
		g.leiste(body, "Im Regal")
		var ra: GridContainer = g.raster(body)
		for z in h:
			g.kachel(ra, bild(AB + z), main.ZONES[z].bark.lightened(0.25), titel(AB + z), WIE[z - 1], [["Nehmen", true, fk.campmusik.nehmen.bind(AB + z)]], "card_max")
	g.leiste(body, "Neues Holz  ·  %d Holz im Holzlager" % main.wood_store)
	var ra2: GridContainer = g.raster(body)
	for z in range(1, mini(int(main.unlocked_zone), N) + 1):
		if z in h:
			continue
		var nr_: int = z
		g.kachel(ra2, bild(AB + z), main.ZONES[z].bark.lightened(0.25), titel(AB + z), WIE[z - 1], [["Anklopfen", true, hoeren.bind(nr_)], ["Bauen: %d Holz" % preis_holz(z), main.wood_store >= preis_holz(z), func(): req_bauen.rpc_id(1, nr_)]])
	if int(main.unlocked_zone) < N:
		g.hinweis(body, "In der nächsten Zone wartet ein neues Holz mit einem neuen Klang.")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if FORM.size() != N or WIE.size() != N or main.ZONES[7].wood != "Nebelholz" or form(7) != 0 or main.ZONES[12].wood != "Ebenholz" or form(12) != 1:
		f.append("klangholz Tabelle")
	var bytes := {}
	for z in [7, 12, 18]:
		var w := welle(z)
		var laut := 0
		for i in range(4000, 12000, 7):
			laut = maxi(laut, absi(w.data.decode_s16(i * 2)))
		if laut < 1500 or bytes.has(hash(w.data)):
			f.append("klangholz Klang %d: %d" % [z, laut])
		bytes[hash(w.data)] = true
	var alt = main.prog.get("klangholz")
	var holz: int = main.wood_store
	var uz: int = main.unlocked_zone
	var war := node.position
	var da: bool = alle or band_offen(2)
	var sp = main.prog.get("spass169")
	main.prog["spass169"] = {"da": ["konzert", "bandsuche", "klangholz", "bandtour"], "t": 0.0}
	main.prog["klangholz"] = []
	main.unlocked_zone = 7
	main.wood_store = preis_holz(7)
	if main.local_player:
		node.position = main._flat(main.local_player.global_position)
		req_bauen(7)
		req_bauen(8)
		if habe() != [7] or main.wood_store != 0:
			f.append("klangholz bauen %s %d" % [str(habe()), main.wood_store])
	node.position = war
	main.wood_store = holz
	main.unlocked_zone = uz
	main.prog["spass169"] = sp
	if sp == null:
		main.prog.erase("spass169")
	if alt == null:
		main.prog.erase("klangholz")
	else:
		main.prog["klangholz"] = alt
	if not da and node.visible:
		f.append("klangholz steht zu früh")
	return f


func posen() -> void:
	var ma = main
	ma.shot_posen.append(["kh_bank", func():
		ma.day_time = 0.45
		ma.prog["klangholz"] = [1, 7, 12, 4, 18, 9, 22, 20]
		ma.unlocked_zone = 14
		ma.wood_store = 300
		await get_tree().create_timer(1.5).timeout
		var p: Vector3 = node.global_position
		var v := -node.global_basis.z
		ma._pose(p + v * 3.6, p + Vector3(0, 1.2, 0), 0.0)
		await get_tree().create_timer(1.5).timeout])
	ma.shot_posen.append(["kh_fenster", func():
		fk.zeig_fenster(self, node.global_position)
		await get_tree().create_timer(1.2).timeout])
	for z in [12, 7, 11, 1, 22]:
		ma.shot_posen.append(["kh_spielt%d" % z, func():
			ma.open_overlay("")
			ma._pose(ma.FIRE_POS + Vector3(-4, 0, 6), ma.FIRE_POS + Vector3(-9, 0, 12), -0.1)
			fk.campmusik.nehmen(AB + z)
			var lp = ma.local_player
			if lp.first_person:
				lp.toggle_view()
			var c: Camera3D = ma.get_node_or_null("KhKamera")
			if c == null:
				c = Camera3D.new()
				c.name = "KhKamera"
				ma.add_child(c)
			c.global_position = lp.global_position + lp.model.global_basis * Vector3(0.9, 1.5, -2.6)
			c.look_at(lp.global_position + Vector3(0, 1.0, 0))
			c.make_current()
			ma.ui_root.visible = true
			await get_tree().create_timer(1.6).timeout
			fk.campmusik._druck(4, true)
			fk.campmusik._druck(4, false)])
	ma.shot_posen.append(["kh_ende", func():
		fk.campmusik.weglegen()
		await get_tree().create_timer(0.2).timeout])
