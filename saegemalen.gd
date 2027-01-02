extends "res://talspiel.gd"
## Runde 215 (Idee 41): Malen und Raten mit Sägemehl. Auf dem Festplatz liegt eine große dunkle Holzplatte. Einer läuft mit dem Eimer darüber und streut buntes
## Sägemehl, die anderen tippen auf eines von sechs Wörtern. Jeder malt einmal, dann kommt Affe Picasso. Allein malt Picasso dreimal, danach malst du und die Tiere raten.
## Nur der Maler bekommt das Wort. Striche gehen gebündelt übers Netz (zehnmal je Sekunde). Stand: prog.kuller.bild = [Bild, Wort, Name], prog.kuller.gemalt

const N := Vector2i(48, 36)
const GROSS := Vector2(8.0, 6.0)
const MAL_S := 60.0
const AFFE_S := 32.0
const ZEIG_S := 5.0
const LEER := Color("4d3322")
const FARBEN := [Color("4d3322"), Color("ffe6a8"), Color("f0653f"), Color("ffc02e"), Color("7ec850"), Color("58a8e8"), Color("f59ac0")]  # 0 = Besen
const TIERE := ["Papagei Coco", "Kapi Klaus", "Oma Uhu"]
## Wort, Zeichnung von Affe Picasso: [Farbe, x, y, x, y ...] je Strich
const WORTE := [
	["Sonne", [[3, 18, 18, 20, 13, 25, 12, 29, 15, 30, 20, 27, 24, 22, 24, 18, 20, 18, 18], [3, 24, 8, 24, 4], [3, 33, 18, 39, 18], [3, 24, 28, 24, 32], [3, 14, 18, 8, 18], [3, 30, 11, 34, 7], [3, 30, 25, 34, 29], [3, 17, 25, 13, 29], [3, 17, 11, 13, 7]]],
	["Haus", [[1, 14, 30, 14, 17, 34, 17, 34, 30, 14, 30], [2, 11, 17, 24, 6, 37, 17], [5, 18, 21, 22, 21, 22, 25, 18, 25, 18, 21], [6, 27, 30, 27, 22, 31, 22, 31, 30]]],
	["Fisch", [[5, 10, 18, 17, 11, 26, 11, 33, 18, 26, 25, 17, 25, 10, 18], [5, 33, 18, 40, 11, 40, 25, 33, 18], [1, 16, 16, 17, 16], [5, 24, 14, 22, 18, 24, 22]]],
	["Herz", [[2, 24, 30, 12, 18, 11, 11, 16, 7, 21, 8, 24, 12, 27, 8, 32, 7, 37, 11, 36, 18, 24, 30]]],
	["Baum", [[1, 22, 32, 22, 20], [1, 26, 32, 26, 20], [4, 24, 21, 14, 20, 11, 14, 15, 8, 24, 5, 33, 8, 37, 14, 34, 20, 24, 21]]],
	["Schlange", [[4, 6, 26, 12, 20, 18, 26, 24, 20, 30, 26, 36, 18, 41, 13], [2, 41, 13, 45, 10], [2, 42, 14, 46, 15]]],
	["Banane", [[3, 12, 10, 14, 20, 21, 27, 32, 28, 37, 24, 28, 22, 21, 17, 17, 9, 12, 10], [1, 12, 10, 11, 6]]],
	["Leiter", [[1, 18, 32, 18, 4], [1, 30, 32, 30, 4], [1, 18, 28, 30, 28], [1, 18, 22, 30, 22], [1, 18, 16, 30, 16], [1, 18, 10, 30, 10]]],
	["Pilz", [[2, 10, 18, 14, 10, 24, 6, 34, 10, 38, 18, 10, 18], [1, 21, 19, 20, 31, 28, 31, 27, 19], [1, 17, 13, 18, 13], [1, 28, 11, 29, 11]]],
	["Boot", [[1, 9, 24, 14, 31, 34, 31, 39, 24, 9, 24], [1, 24, 24, 24, 5], [2, 26, 7, 35, 20, 26, 20], [5, 4, 34, 12, 33, 20, 34, 28, 33, 36, 34, 44, 33]]],
	["Eis", [[1, 18, 17, 24, 32, 30, 17], [6, 17, 16, 16, 10, 21, 6, 24, 9, 27, 6, 32, 10, 31, 16, 17, 16], [2, 24, 5, 24, 4]]],
	["Regenschirm", [[2, 8, 18, 12, 10, 24, 5, 36, 10, 40, 18, 32, 16, 24, 18, 16, 16, 8, 18], [1, 24, 18, 24, 31, 28, 31, 28, 28]]],
	["Affe", []], ["Schnecke", []], ["Säge", []], ["Kuh", []], ["Klo", []], ["Socke", []], ["Rakete", []], ["Gespenst", []], ["Huhn", []], ["Brille", []], ["Blume", []], ["Hut", []], ["Gitarre", []], ["Käse", []]]

var feld_ := PackedByteArray()
var bild_ := Image.create_empty(N.x, N.y, false, Image.FORMAT_RGB8)
var tex: ImageTexture
var platte: MeshInstance3D
var eimer: Node3D
var affe := {}
var tiere: Array = []
var titel_l: Label3D
# Host
var reihe: Array = []
var wort := -1
var punkte := {}
var gewusst: Array = []
var striche: Array = []        # was der Affe noch malt: [Farbe, x, y]
var strich_t := 0.0
var tier_t := 0.0
# ich
var mein_wort := -1
var pinsel := Vector2(24, 18)
var letzt := Vector2(-1, -1)
var farbe := 1
var drueckt := false
var paket := PackedByteArray()
var paket_t := 0.0
var sperre := 0.0
var getippt := -1              # richtig geraten
var weg_ziel := Vector2(24, 18)


func _init() -> void:
	ort = Vector3(24, 0, -8)
	ort_ry = -0.35
	weit = 9.0
	platz = 8
	titel = "Malen und Raten"
	feld_.resize(N.x * N.y)


func aufbau() -> void:
	tiere = []
	var stoff := StandardMaterial3D.new()
	bild_.fill(LEER)
	tex = ImageTexture.create_from_image(bild_)
	stoff.albedo_texture = tex
	stoff.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	stoff.roughness = 1.0
	var q := PlaneMesh.new()
	q.size = GROSS
	platte = MeshInstance3D.new()
	platte.mesh = q
	platte.material_override = stoff
	platte.position = Vector3(0, 0.09, 0)
	node.add_child(platte)
	for a in [[Vector3(8.6, 0.16, 0.3), Vector3(0, 0.08, 3.15)], [Vector3(8.6, 0.16, 0.3), Vector3(0, 0.08, -3.15)], [Vector3(0.3, 0.16, 6.0), Vector3(4.15, 0.08, 0)], [Vector3(0.3, 0.16, 6.0), Vector3(-4.15, 0.08, 0)]]:
		fk.kiste(node, a[0], a[1], Color(0.78, 0.56, 0.33))
	for i in 6:   # die Säcke mit Farbe
		fk.kiste(node, Vector3(0.7, 0.5, 0.55), Vector3(-3.0 + i * 1.2, 0.25, -3.9), Color(0.86, 0.76, 0.58))
		fk.kiste(node, Vector3(0.56, 0.12, 0.42), Vector3(-3.0 + i * 1.2, 0.52, -3.9), FARBEN[i + 1])
	var t := modell("PoSchild", Vector3(-5.6, 0, -1.6), node, 1.0, 0.7)
	titel_l = fk.schild(t, "", Vector3(0, 1.5, -0.08), 32, Color(0.24, 0.13, 0.05))
	titel_l.width = 520.0
	titel_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fk.kollision(node, [[Vector3(2.6, 2.2, 0.4), Vector3(-5.6, 1.1, -1.6)], [Vector3(7.0, 0.6, 0.7), Vector3(0, 0.3, -3.9)]])
	eimer = gelenk()
	modell("MaEimer", Vector3.ZERO, eimer)
	if not headless:
		affe = FIG.bauen(main, node, "affe", Vector3(-4.9, 0, 1.2), -1.4)
	_galerie()


## Sonst liegt da das letzte Bild
func _galerie() -> void:
	var b: Array = weiss("bild", [])
	_leeren()
	titel_l.text = tr("MALEN UND RATEN\nmit Sägemehl")
	if b.size() != 3 or not b[0] is String:
		return
	var roh := Marshalls.base64_to_raw(b[0]).decompress(N.x * N.y, FileAccess.COMPRESSION_DEFLATE)
	if roh.size() == N.x * N.y:
		feld_ = roh
		_neu_malen()
		titel_l.text = tr("„%s“") % tr(WORTE[clampi(int(b[1]), 0, WORTE.size() - 1)][0]) + "\n" + tr("von %s") % str(b[2])


func _leeren() -> void:
	feld_.fill(0)
	if tex:
		bild_.fill(LEER)
		tex.update(bild_)


func _neu_malen() -> void:
	for i in feld_.size():
		_zelle(i % N.x, i / N.x, mini(feld_[i], 6))
	tex.update(bild_)


func _zelle(x: int, y: int, c: int) -> void:
	feld_[y * N.x + x] = c
	var k := float((x * 7 + y * 13 + x * y) % 5) * 0.022
	bild_.set_pixel(x, y, FARBEN[c].darkened(k))


## Eine Linie streuen, überall gleich
func _linie(c: int, a: Vector2, b: Vector2) -> void:
	var r := 2 if c == 0 else 1
	for k in int(ceil(a.distance_to(b))) + 1:
		var p := a.move_toward(b, k)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var q := Vector2i(int(p.x) + x, int(p.y) + y)
				if absi(x) + absi(y) <= r and q.x >= 0 and q.y >= 0 and q.x < N.x and q.y < N.y:
					_zelle(q.x, q.y, c)


## zelle -> Ort auf der Platte und zurück
static func auf_platte(p: Vector2) -> Vector3:
	return Vector3((p.x + 0.5) / N.x * GROSS.x - GROSS.x * 0.5, 0.09, (p.y + 0.5) / N.y * GROSS.y - GROSS.y * 0.5)


static func zelle_bei(p: Vector3) -> Vector2:
	return Vector2((p.x / GROSS.x + 0.5) * N.x, (p.z / GROSS.y + 0.5) * N.y)


# ---------------------------------------------------------------- Host

func los() -> void:
	punkte = {}
	for s in spieler:
		punkte[s] = 0
	reihe = spieler.duplicate()
	reihe.shuffle()
	reihe = [-1, -1, -1] + reihe if reihe.size() == 1 else reihe + [-1]
	_naechstes()


func _naechstes() -> void:
	while not reihe.is_empty() and reihe[0] > 0 and not reihe[0] in spieler:
		reihe.pop_front()
	if reihe.is_empty():
		_ende()
		return
	var maler: int = reihe.pop_front()
	var alt := wort
	while wort == alt:
		wort = randi() % (WORTE.size() if maler > 0 else 12)
	var auswahl := range(WORTE.size())
	auswahl.erase(wort)
	auswahl.shuffle()
	auswahl = auswahl.slice(0, 5) + [wort]
	auswahl.shuffle()
	gewusst = []
	striche = []
	tier_t = 14.0
	if maler < 0:
		for z in WORTE[wort][1]:
			var p := Vector2(z[1], z[2])
			striche.append([z[0], p, p])
			for i in range(3, z.size(), 2):
				var bis := Vector2(z[i], z[i + 1])
				while p != bis:
					var n := p.move_toward(bis, 1.6)
					striche.append([z[0], p, n])
					p = n
	setze("malt", spieler, [maler, auswahl, [], _stand_liste(), -1])
	if maler > 0:
		dein_wort.rpc_id(maler, wort)


func _stand_liste() -> Array:
	var l := spieler.map(func(s): return [s, punkte.get(s, 0)])
	l.sort_custom(func(a, b): return a[1] > b[1])
	return l


func host(delta: float) -> void:
	match phase:
		"malt":
			if int(d[0]) < 0:
				strich_t -= delta
				if strich_t <= 0.0 and not striche.is_empty():
					strich_t = 0.14
					var c: int = striche[0][0]
					var b := PackedByteArray([c])
					while not striche.is_empty() and striche[0][0] == c and b.size() < 7:
						var z: Array = striche.pop_front()
						b.append_array([int(z[1].x), int(z[1].y), int(z[2].x), int(z[2].y)])
					strich.rpc(b)
			elif spieler.size() == 1:
				_tiere_raten(delta)
			var offen_: Array = spieler.filter(func(s): return s != int(d[0]) and not s in gewusst)
			if uhr > (MAL_S if int(d[0]) > 0 else AFFE_S) or offen_.is_empty() and spieler.size() > 1 or offen_.is_empty() and int(d[0]) < 0:
				_aufloesen()
		"zeigt":
			if uhr > ZEIG_S:
				_naechstes()
		"ende":
			if uhr > 8.0:
				setze("", [], [])


## Allein: Coco, Klaus und Oma Uhu raten wild durcheinander. Haben sie genug gesehen, trifft eines
func _tiere_raten(delta: float) -> void:
	tier_t -= delta
	if tier_t > 0.0:
		return
	tier_t = randf_range(3.5, 6.0)
	var voll := 0
	for x in feld_:
		voll += int(x > 0)
	var richtig := voll > 70 and uhr > 16.0 and randf() < 0.45
	tier_sagt.rpc(randi() % 3, wort if richtig else (d[1] as Array).filter(func(w): return w != wort).pick_random(), richtig)
	if richtig:
		punkte[d[0]] = int(punkte.get(d[0], 0)) + 2
		_aufloesen()


func _aufloesen() -> void:
	if int(d[0]) > 0:
		punkte[int(d[0])] = int(punkte.get(int(d[0]), 0)) + gewusst.size()
		var b := Marshalls.raw_to_base64(feld_.compress(FileAccess.COMPRESSION_DEFLATE))
		merken("bild", [b, wort, main._pname(int(d[0]))])
		merken("gemalt", int(weiss("gemalt", 0)) + 1)
	setze("zeigt", spieler, [d[0], d[1], gewusst.duplicate(), _stand_liste(), wort])


func _ende() -> void:
	var l := _stand_liste()
	for i in l.size():
		lohn(l[i][0], "saegemalen", 2.5 if i == 0 else 1.5, "Schön gemalt und gut geraten! Dein letztes Bild bleibt liegen.")
	setze("ende", spieler, [0, [], [], l, -1])


func gegangen(s: int) -> void:
	if phase == "malt" and int(d[0]) == s:
		(func(): if phase == "malt": _aufloesen()).call_deferred()


@rpc("any_peer", "call_local", "reliable")
func req_strich(b: PackedByteArray) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and phase == "malt" and s == int(d[0]) and b.size() >= 1 and b.size() <= 401 and b.size() % 4 == 1 and (b[0] <= 6 or b[0] == 9):
		strich.rpc(b)


@rpc("authority", "call_local", "reliable")
func strich(b: PackedByteArray) -> void:
	if d.is_empty() or int(d[0]) != ich_id():
		_streuen(b)


func _streuen(b: PackedByteArray) -> void:
	if b[0] == 9:
		_leeren()
		return
	for i in range(1, b.size() - 3, 4):
		_linie(b[0], Vector2(b[i], b[i + 1]), Vector2(b[i + 2], b[i + 3]))
		weg_ziel = Vector2(b[i + 2], b[i + 3])
	if tex and node:
		tex.update(bild_)
		if b[0] > 0 and randf() < 0.5:
			main.chips(node.to_global(auf_platte(weg_ziel)), FARBEN[b[0]], 3)


@rpc("any_peer", "call_local", "reliable")
func req_rat(w: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or phase != "malt" or not s in spieler or s == int(d[0]) or s in gewusst:
		return
	if w != wort:
		nein.rpc_id(s, w)
		return
	gewusst.append(s)
	punkte[s] = int(punkte.get(s, 0)) + maxi(4 - gewusst.size(), 1)
	ja.rpc(s)


@rpc("authority", "call_local", "reliable")
func nein(_w: int) -> void:
	sperre = 4.0
	main.play_sfx("quak", null, -4.0, 0.8)


@rpc("authority", "call_local", "reliable")
func ja(s: int) -> void:
	if s == ich_id():
		getippt = 1
	main.play_sfx("perfekt" if s == ich_id() else "pling", null, -4.0)
	var p = main._player(s)
	if p and node and not headless:
		main.float_text(p.global_position + Vector3(0, 2.4, 0), tr("Erraten!"), Color(1, 0.86, 0.35), 70)


@rpc("authority", "call_local", "reliable")
func tier_sagt(i: int, w: int, richtig: bool) -> void:
	if node == null or headless:
		return
	var o := node.to_global(Vector3(-2.6 + i * 2.6, 1.6, -2.6))
	main.float_text(o, "%s: %s%s" % [TIERE[i], tr(WORTE[w][0]), "!" if richtig else "?"], Color(1, 0.86, 0.35) if richtig else Color(1, 0.95, 0.84), 64)
	main.play_sfx("perfekt" if richtig else ["quak", "kapi", "huhu"][i], o, -3.0)


@rpc("authority", "call_local", "reliable")
func dein_wort(w: int) -> void:
	mein_wort = w


func fuer_neue(id: int) -> void:
	super(id)
	if phase in ["malt", "zeigt"]:
		ganz.rpc_id(id, feld_.compress(FileAccess.COMPRESSION_DEFLATE))


@rpc("authority", "reliable")
func ganz(b: PackedByteArray) -> void:
	var roh := b.decompress(N.x * N.y, FileAccess.COMPRESSION_DEFLATE)
	if roh.size() == feld_.size():
		feld_ = roh
		if tex:
			_neu_malen()


# ---------------------------------------------------------------- Alle

func ich_male() -> bool:
	return phase == "malt" and int(d[0]) == ich_id()


func neu(war: String) -> void:
	var lp = main.local_player
	if is_instance_valid(lp) and not headless:
		lp.model.visible = not lp.first_person
	if phase == "malt" and war != "malt":
		getippt = -1
		sperre = 0.0
		letzt = Vector2(-1, -1)
		drueckt = false
		paket = PackedByteArray()
		_leeren()
		if int(d[0]) != ich_id():
			mein_wort = -1
	if node == null or not bin_dabei():
		if phase == "" and node:
			_galerie()
		return
	if phase == "malt" and war != "malt":
		fk.feld.nimm(self, true)
		var i := spieler.find(ich_id())
		hinstellen(Vector3(-3.0 + (i % 5) * 1.5, 0, 4.4 + (i / 5) * 1.2), Vector3.ZERO)
		main.play_sfx("klingel", null, -6.0, 1.2)
	elif phase == "zeigt":
		main.play_sfx("fanfare" if not d[2].is_empty() else "schief", null, -8.0)
	elif phase == "ende":
		fk.feld.lass(self)
		_galerie()
		main.play_fanfare()
	elif phase == "":
		_galerie()


func raus() -> void:
	main.local_player.model.visible = true
	super()


func knopf(c: int, an: bool) -> bool:
	if c in [KEY_SPACE, KEY_E]:
		drueckt = an
		return true
	if c == KEY_BACKSPACE and an and ich_male():
		wegfegen()
		return true
	if c >= KEY_1 and c <= KEY_7:
		if an:
			if ich_male():
				farbe = (c - KEY_1 + 1) % 7
			elif c <= KEY_6:
				raten(c - KEY_1)
		return true
	return false


func maus(weg: Vector2) -> void:
	if ich_male():
		pinsel = (pinsel + weg * 0.055).clamp(Vector2.ZERO, Vector2(N) - Vector2.ONE)


func raten(i: int) -> void:
	if phase == "malt" and not ich_male() and sperre <= 0.0 and getippt < 0 and i < d[1].size():
		req_rat.rpc_id(1, int(d[1][i]))
		main.play_sfx("klack", null, -6.0)


func wegfegen() -> void:
	paket = PackedByteArray()
	_leeren()
	req_strich.rpc_id(1, PackedByteArray([9]))
	main.play_sfx("wusch", null, -4.0)


## Der Finger malt direkt auf der Platte
func _input(e: InputEvent) -> void:
	if not main or not main.mobile or fk.feld.wer != self or not ich_male() or fk.feld.kam == null or not (e is InputEventScreenTouch or e is InputEventScreenDrag):
		return
	if e is InputEventScreenTouch and not e.pressed:
		drueckt = false
		return
	var p := _unter(e.position)
	if p.x < -1.5 or p.y < -1.5 or p.x > N.x + 0.5 or p.y > N.y + 0.5 or not main.touch._knopf_bei(e.position - main.touch.position).is_empty():
		drueckt = false
		return
	pinsel = p.clamp(Vector2.ZERO, Vector2(N) - Vector2.ONE)
	if e is InputEventScreenTouch:
		letzt = pinsel
	drueckt = true
	get_viewport().set_input_as_handled()


func _unter(p: Vector2) -> Vector2:
	var k: Camera3D = fk.feld.kam
	var o := k.project_ray_origin(p)
	var r := k.project_ray_normal(p)
	var y: float = welt().y + 0.09
	return zelle_bei(node.to_local(o + r * ((y - o.y) / minf(r.y, -0.01))))


func finger(t: Control) -> Array:
	var l := []
	if ich_male():
		for i in 7:
			var c: int = (i + 1) % 7
			l.append(t._k("farbe%d" % i, "lu" if i < 4 else "ru", Vector2(70 if i < 4 else -70, -70 - (i % 4) * 116), 48, "Besen" if c == 0 else "", "", {"tu": func(): farbe = c, "farbe": FARBEN[c] if c > 0 else Color("8a6a4a"), "hell": farbe == c}))
		l.append(t._k("fegen", "ro", Vector2(-70, 66), 50, "Alles weg", "", {"tu": wegfegen}))
	elif phase == "malt" and getippt < 0 and sperre <= 0.0:
		for i in d[1].size():
			l.append(t._k("rat%d" % i, "lu" if i < 3 else "ru", Vector2(112 if i < 3 else -112, -70 - (i % 3) * 112), 50, WORTE[int(d[1][i])][0], "", {"tu": raten.bind(i), "kachel": Vector2(204, 96)}))
	return l


func bild(delta: float) -> void:
	sperre -= delta
	var t := Time.get_ticks_msec() * 0.001
	var malt := phase == "malt"
	if ich_male() and fk.feld.wer == self:
		var geh := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		pinsel = (pinsel + geh * delta * 22.0).clamp(Vector2.ZERO, Vector2(N) - Vector2.ONE)
		var z := Vector2(int(pinsel.x), int(pinsel.y))
		if drueckt:
			if letzt.x < 0.0:
				letzt = z
			if (z != letzt or paket.is_empty()) and paket.size() < 397:
				if not paket.is_empty() and paket[0] != farbe:
					_senden()
				if paket.is_empty():
					paket.append(farbe)
				paket.append_array([int(letzt.x), int(letzt.y), int(z.x), int(z.y)])
				_linie(farbe, letzt, z)
				tex.update(bild_)
				if fmod(t, 0.2) < delta:
					ton("raschel", auf_platte(z), -14.0, randf_range(0.9, 1.2))
			letzt = z
		else:
			letzt = Vector2(-1, -1)
		weg_ziel = z
		paket_t += delta
		if paket_t > 0.1 and paket.size() > 1:
			_senden()
		var lp = main.local_player
		lp.global_position = node.to_global(auf_platte(z) + Vector3(0, 0.05, 0.7))
		lp.velocity = Vector3.ZERO
		lp.model.visible = false
	if fk.feld.wer == self and fk.feld.kam:   # die Platte füllt das Bild, egal wie breit es ist
		var k: Camera3D = fk.feld.kam
		k.fov = 50.0
		var hoch: float = 8.2 if main.mobile else 9.4
		k.global_transform = k.global_transform.interpolate_with(Transform3D(Basis.IDENTITY, Vector3.ZERO).translated(welt(Vector3(0, hoch, 2.6 if main.mobile else 3.4))).looking_at(welt(Vector3(0, 0, -0.1 if main.mobile else 0.75)), Vector3.UP), minf(delta * 5.0, 1.0))
	eimer.visible = malt
	eimer.position = eimer.position.lerp(auf_platte(weg_ziel) + Vector3(0.25, 0.35 + 0.05 * sin(t * 9.0), 0.0), minf(delta * 14.0, 1.0))
	eimer.rotation = Vector3(0.35 * sin(t * 11.0), 0, -0.9) if malt else Vector3.ZERO
	var pic: bool = malt and int(d[0]) < 0
	var ziel := auf_platte(weg_ziel) + Vector3(0.2, 0, 0.65) if pic else Vector3(-4.9, 0, 1.2)
	affe.n.position = (affe.n.position as Vector3).move_toward(ziel, delta * 9.0)
	affe.n.rotation.y = 0.0 if pic else -1.4
	affe.arm_r.rotation.x = 1.5 + 0.3 * sin(t * 11.0) if pic else (2.7 + 0.3 * sin(t * 8.0) if phase in ["zeigt", "ende"] else 0.1)
	affe.k.position.y = 0.08 * absf(sin(t * 9.0)) if phase in ["zeigt", "ende"] or pic else 0.0
	tafel(bin_dabei() and phase != "", 1000.0 if not main.mobile else 620.0, 62.0 if main.mobile and malt else (152.0 if malt and not ich_male() else (64.0 + 32.0 * mini(5, d[3].size()) if phase == "ende" else 92.0)))


func _senden() -> void:
	req_strich.rpc_id(1, paket)
	paket = PackedByteArray()
	paket_t = 0.0


func malen(c: Control, g: Vector2) -> void:
	brett(c, Rect2(Vector2.ZERO, g))
	var m := HORIZONTAL_ALIGNMENT_CENTER
	var gold := Color(1, 0.84, 0.35)
	var creme := Color(1, 0.95, 0.84)
	var rest := maxi(0, int(ceil((MAL_S if phase == "malt" and int(d[0]) > 0 else AFFE_S) - uhr)))
	match phase:
		"warte":
			schrift(c, tr("Gleich wird gemalt. %d dabei") % spieler.size(), Vector2(0, 54), 27, gold, g.x, m)
		"malt":
			if ich_male():
				schrift(c, tr("Male: %s") % tr(WORTE[maxi(mein_wort, 0)][0]) + "   (%d)" % rest, Vector2(0, 42), 30, gold, g.x, m)
				if not main.mobile:
					for i in 7:
						var r := Rect2(g.x * 0.5 - 7 * 32 + i * 64, 54, 52, 28)
						c.draw_rect(r, FARBEN[(i + 1) % 7] if i < 6 else Color("8a6a4a"))
						c.draw_rect(r, gold if farbe == (i + 1) % 7 else Color(0, 0, 0, 0.5), false, 3.0)
						c.draw_string(main.font_bold, r.position + Vector2(0, 21), str(i + 1), m, 52, 18, Color(0.15, 0.08, 0.03) if i < 6 else creme)
				return
			var kopf_: String = tr("%s malt. Was ist das?") % (tr("Affe Picasso") if int(d[0]) < 0 else main._pname(int(d[0])))
			if getippt > 0:
				kopf_ = tr("Richtig! Die anderen grübeln noch.")
			elif sperre > 0.0:
				kopf_ = tr("Leider nein! Gleich darfst du wieder.")
			schrift(c, kopf_ + "   (%d)" % rest, Vector2(0, 42), 27, gold, g.x, m)
			if not main.mobile and getippt < 0:
				for i in d[1].size():
					var r := Rect2(16 + i * (g.x - 32) / 6.0, 66, (g.x - 32) / 6.0 - 8, 64)
					c.draw_style_box(main.guistil.taste_sb(), r)
					c.draw_string(main.font_bold, r.position + Vector2(4, 40), "%d  %s" % [i + 1, tr(WORTE[int(d[1][i])][0])], m, r.size.x - 8, 18, Color(0.18, 0.11, 0.05, 1.0 if sperre <= 0.0 else 0.35))
		"zeigt":
			schrift(c, tr("Es war: %s!") % tr(WORTE[int(d[4])][0]), Vector2(0, 46), 34, gold, g.x, m)
			schrift(c, tr("Erraten von %s") % namen(d[2]) if not d[2].is_empty() else (tr("Die Tiere sind begeistert.") if spieler.size() == 1 and int(d[0]) > 0 else tr("Das war wohl moderne Kunst.")), Vector2(0, 78), 21, creme, g.x, m)
		"ende":
			schrift(c, tr("Schöne Bilder!"), Vector2(0, 40), 27, gold, g.x, m)
			for i in mini(5, d[3].size()):
				schrift(c, "%d.  %s   %d" % [i + 1, main._pname(int(d[3][i][0])), int(d[3][i][1])], Vector2(0, 76 + i * 32), 23, creme, g.x, m)


# ---------------------------------------------------------------- Benutzen und Prüfen

func target(_p: Vector3) -> Array:
	return ["malen"] if node and phase in ["", "warte"] and not bin_dabei() and (fk.schaut(node.to_global(Vector3(0, 0.4, 0)), 7.5, 0.6) or fk.schaut(node.to_global(Vector3(-5.6, 1.4, -1.6)), 5.0, 0.7)) else []


func prompt(_t: Array) -> String:
	return "[E] Malen und Raten" if phase == "" else "[E] Mitmachen: Malen und Raten"


func use(_t: Array) -> void:
	req_dazu.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	for w in WORTE:
		for z in w[1]:
			if z.size() % 2 == 0 or z[0] > 6 or range(1, z.size()).any(func(i): return z[i] < 0 or z[i] >= (N.x if i % 2 == 1 else N.y)):
				f.append("saegemalen: Zeichnung %s" % w[0])
	for p in [Vector2(3, 5), Vector2(40, 30)]:
		if zelle_bei(auf_platte(p)).distance_to(p + Vector2(0.5, 0.5)) > 0.01:
			f.append("saegemalen: Finger trifft daneben")
	var alt := feld_.duplicate()
	feld_.fill(0)
	_streuen(PackedByteArray([2, 5, 5, 20, 5]))
	if feld_[5 * N.x + 12] != 2 or feld_[9 * N.x + 12] != 0:
		f.append("saegemalen: Strich fehlt")
	_streuen(PackedByteArray([0, 5, 5, 20, 5]))
	if feld_.count(2) != 0:
		f.append("saegemalen: Besen fegt nicht")
	feld_ = alt
	return f


func posen() -> void:
	bild_pose("malen_ruhe", Vector3(-1.0, 0, 8.4), Vector3(0, 0, 0), -0.1)
	bild_pose("malen_raten", Vector3(-1.0, 0, 7.4), Vector3(0, 0, 0), -0.1, func():
		main.ui_root.visible = true
		stand("malt", [1], [-1, [0, 2, 5, 8, 12, 19], [], [], -1], 0.0)
		for z in WORTE[8][1]:
			for i in range(3, z.size(), 2):
				_streuen(PackedByteArray([z[0], z[i - 2], z[i - 1], z[i], z[i + 1]])), 2.0)
	bild_pose("malen_malen", Vector3(-1.0, 0, 7.4), Vector3(0, 0, 0), -0.1, func():
		main.ui_root.visible = true
		stand("malt", [1], [1, [0, 2, 5, 8, 12, 19], [], [], -1], 0.0)
		mein_wort = 0
		for z in WORTE[0][1]:
			for i in range(3, z.size(), 2):
				_streuen(PackedByteArray([z[0], z[i - 2], z[i - 1], z[i], z[i + 1]])), 2.0)
