extends "res://zielmodul.gd"
## Pizza aus dem Köhlerofen, sobald die Köhlerei steht: Auf dem Tisch in der Köhlerei belegt man eine Pizza mit bis zu fünf Sachen, auch mit solchen, die nicht
## daraufgehören (Stiefel, Kohle, Gummi-Ente aus dem eigenen Rucksack). Sie fliegt in den Ofen, backt BACK_S Sekunden und liegt dann in acht
## Stücken auf dem Tisch. Jeder darf bis zu drei Stücke essen. Je nach Belag gibt es Kraft oder Bauchgrummeln, immer einen Namen und einen Spruch.
## Jeden Camp-Tag wünscht sich jemand zwei bestimmte Sachen, dafür gibt es ein kleines Trinkgeld. Die Affen holen, was übrig bleibt.
## Gespeichert: prog.pizza = {tag, ok: Wunsch von heute erfüllt, b: [schon benutzte Beläge], n: gebackene Pizzen}

const GL := "leute215"
const AB_ZONE := 2
const TISCH := Vector3(-3.1, 0.0, -2.65)
const MITTE := Vector3(-3.32, 0.855, -2.67)
const BACK_S := 25.0
const LIEGT_S := 180.0
const MAX := 5
const STUECKE := 3            # je Spieler und Pizza
## Schlüssel: [Name, Bild, Farbe, Geschmack -3..3, Name-Teil, Spruch, "" oder Sache aus dem Rucksack]
const BELAG := {
	"tomate": ["Tomate", "t_zone", Color(0.85, 0.2, 0.13), 2, "Sonnenschein", "Ganz normal. Beinahe verdächtig.", ""],
	"kaese": ["Noch mehr Käse", "fab_m4", Color(1.0, 0.82, 0.3), 3, "Käseberg", "Der Käse zieht Fäden bis zum Lagerfeuer.", ""],
	"ananas": ["Ananas", "u_treue", Color(1.0, 0.86, 0.2), 1, "Streitfall", "Ananas! Jetzt redet eine Weile keiner mit dem anderen.", ""],
	"moos": ["Moos", "ur_blatt", Color(0.36, 0.6, 0.22), -1, "Waldboden", "Schmeckt grün. Und ein bisschen nach Käfer.", ""],
	"spaene": ["Sägespäne", "fab_trichter", Color(0.87, 0.68, 0.42), -2, "Sägewerk", "Knusprig. Sehr, sehr knusprig.", ""],
	"kiesel": ["Kieselsteine", "hi_stein", Color(0.6, 0.62, 0.64), -3, "Steinbruch", "Knack. War das der Kiesel oder mein Zahn?", ""],
	"pilz": ["Dschungel-Pilz", "item_pilz", Color(0.85, 0.15, 0.12), 2, "Pilzwald", "Der Pilz hat gezwinkert. Bestimmt.", "pilz"],
	"banane": ["Banane", "item_banane", Color(1.0, 0.88, 0.2), 1, "Affenkönig", "Die Affen hinter dem Ofen klatschen.", "banane"],
	"kokos": ["Kokosnuss", "item_kokos", Color(0.98, 0.95, 0.88), 1, "Palmenstrand", "Urlaub im Mund. Mit Schale.", "kokos"],
	"grillfisch": ["Grillfisch", "item_grillfisch", Color(0.75, 0.48, 0.22), 2, "Hafen", "Der Fisch schaut dich an. Iss schneller.", "grillfisch"],
	"harz": ["Harz", "item_harz", Color(0.85, 0.45, 0.06), -1, "Klebefest", "Mmmpf! Mmmpf mmmpf! (Der Mund klebt.)", "harz"],
	"stiefel": ["Alter Stiefel", "item_stiefel", Color(0.4, 0.26, 0.15), -3, "Wanderer", "Zäh, aber mit viel Lebenserfahrung.", "stiefel"],
	"ente": ["Gummi-Ente", "item_ente", Color(1.0, 0.85, 0.15), -2, "Badewanne", "Quietsch! Bei jedem Bissen: Quietsch!", "ente"],
	"kohle": ["Holzkohle", "item_kohle", Color(0.15, 0.15, 0.15), -2, "Vulkan", "Gut durchgebacken. Seit letztem Jahr.", "kohle"],
}
const WER := ["Berta", "Alwin", "Direktor Zick", "Kasimir", "Das Huhn mit dem Helm"]

var lage := {"s": "frei"}     # {s: frei|ofen|fertig, b: Belag, seit: ms, weg: [gegessene Stücke], wer: {Spieler: Stücke}, koch}
var wahl_: Array = []         # meine Auswahl im Fenster
var auf_tisch: Node3D         # Pizza, die gerade zu sehen ist
var stueck_n: Array = []
var schild_n: Label3D
var gebaut := ""


func offen() -> bool:
	return int(main.unlocked_zone) >= AB_ZONE and not main.baustellen.zu("Koehlerplatz")   # die Köhlerei kann noch eine Baustelle sein


func tag() -> int:
	return int(main.draussen.klima.tage())


func st() -> Dictionary:
	var d := daten("pizza")
	return d


## Backt gerade eine? (koehlerei.gd: Glut, Rauch und offene Tür)
func backt() -> bool:
	return lage.s == "ofen"


## Heute gewünscht: [Wer, Belag, Belag]
func wunsch() -> Array:
	var k := BELAG.keys()
	var a := posmod(tag() * 5 + 2, k.size())
	return [WER[posmod(tag(), WER.size())], k[a], k[posmod(a + 3 + tag() % 4, k.size())]]


func wunsch_frei() -> bool:
	return int(main.prog.get("pizza", {}).get("tag", -1)) != tag() or not bool(main.prog.pizza.get("ok", 0))


func geschmack(b: Array) -> int:
	return b.reduce(func(s, x): return s + int(BELAG[x][3]), 0)


## "Pizza Wanderer mit extra Käseberg"
func taufe(b: Array) -> String:
	var teile: Array = []
	for x in b:
		if not BELAG[x][4] in teile:
			teile.append(BELAG[x][4])
	if teile.size() == 1:
		return tr("Pizza %s") % tr(teile[0])
	return tr("Pizza %s mit extra %s") % [tr(teile[0]), tr(teile[-1])]


func bauen() -> void:
	pass


func _errichten() -> void:
	node = Node3D.new()
	node.name = "PizzaTischOrt"
	main.koehlerei.node.add_child(node)
	fk.teil(node, GL, "PizzaTisch", TISCH)
	fk.kollision(node, [[Vector3(2.1, 0.9, 0.85), TISCH + Vector3(0, 0.45, 0)]])
	schild_n = fk.schild(node, "", MITTE + Vector3(0, 0.95, 0), 26, Color(1.0, 0.93, 0.75))
	schild_n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	schild_n.outline_size = 8
	schild_n.outline_modulate = Color(0.25, 0.12, 0.05)
	schild_n.visibility_range_end = 14.0


func welt(p: Vector3) -> Vector3:
	return main.koehlerei.node.global_transform * p


func _process(_delta: float) -> void:
	if not main.in_game or main.koehlerei == null or main.koehlerei.node == null:
		return
	if node == null:
		if offen():
			_errichten()
		return
	var seit := (Time.get_ticks_msec() - int(lage.get("seit", 0))) * 0.001
	if host():
		if lage.s == "ofen" and seit > BACK_S:
			_fertig()
		elif lage.s == "fertig" and seit > LIEGT_S:
			_leer(true)
	if headless:
		return
	if fk.nah(node, 40.0):
		_bild(seit)


# ---------------------------------------------------------------- Bild

func _bild(seit: float) -> void:
	var im_fenster: bool = main.overlay_kind == "fk_" + str(name)
	var soll := "wahl%s" % [wahl_] if lage.s == "frei" and im_fenster else ("%s%s%s" % [lage.s, lage.get("b"), lage.get("weg")] if lage.s != "frei" else "")
	if soll != gebaut:
		gebaut = soll
		if auf_tisch:
			auf_tisch.queue_free()
			auf_tisch = null
		if soll != "":
			auf_tisch = pizza_bauen(wahl_ if lage.s == "frei" else lage.b, [] if lage.s != "fertig" else lage.weg)
			auf_tisch.position = main.koehlerei.OFEN + Vector3(0, -0.06, 0.1) if lage.s == "ofen" else MITTE
	schild_n.visible = lage.s == "fertig" or lage.s == "ofen"
	if lage.s == "ofen":
		schild_n.text = tr("Die Pizza backt noch %d Sekunden") % maxi(0, ceili(BACK_S - seit))
		auf_tisch.visible = seit > 0.8
	elif lage.s == "fertig":
		schild_n.text = taufe(lage.b) + "\n" + tr("%d Stücke übrig") % (8 - (lage.weg as Array).size())


## Acht Stücke, auf jedem liegt etwas vom Belag
func pizza_bauen(b: Array, weg: Array) -> Node3D:
	var n := Node3D.new()
	node.add_child(n)
	for i in 8:
		if i in weg:
			continue
		var s := _stueck(b, i)
		s.rotation.y = -i * TAU / 8.0
		n.add_child(s)
	return n


func _stueck(b: Array, i: int) -> Node3D:
	var s := Node3D.new()
	fk.teil(s, GL, "PizzaStueck", Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in mini(2, b.size()):
		var x: String = b[(i * 2 + j) % b.size()]
		var p := Vector3(-0.03 + j * 0.06, 0.05, -0.15 - j * 0.1)
		var m: MeshInstance3D
		if BELAG[x][6] != "":
			m = fk.teil(s, "items", x, p, i * 1.9 + j, 1.0)
			var g := m.mesh.get_aabb()
			m.scale = Vector3.ONE * (0.13 / maxf(g.size.x, maxf(g.size.y, g.size.z)))
			m.position.y = 0.045 - g.position.y * m.scale.y
		elif x in ["spaene", "moos"]:
			m = fk.kiste(s, Vector3(0.09, 0.02, 0.03) if x == "spaene" else Vector3(0.09, 0.035, 0.08), p + Vector3(0, 0.012, 0), BELAG[x][2], Vector3(0, i + j, 0.1))
		else:
			m = fk.rolle(s, 0.035 if x == "kiesel" else 0.05, 0.045 if x == "kiesel" else 0.018, p + Vector3(0, 0.008, 0), BELAG[x][2], 8)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s


# ---------------------------------------------------------------- Bedienen

func target(_pos: Vector3) -> Array:
	if node == null or not fk.schaut(welt(MITTE + Vector3(0.2, 0, 0)), 3.2, 0.82):
		return []
	return [lage.s]


func prompt(_t: Array) -> String:
	match str(lage.s):
		"ofen":
			return "Die Pizza ist noch im Ofen. Es riecht schon komisch."
		"fertig":
			return "[E] Ein Stück Pizza essen" if int(lage.wer.get(main._my_id(), 0)) < STUECKE else "Du hattest schon drei Stücke. Lass den anderen auch etwas."
	return "[E] Pizza belegen"


func use(_t: Array) -> void:
	match str(lage.s):
		"frei":
			wahl_ = []
			fk.oeffnen(self, welt(MITTE))
		"fertig":
			req_essen.rpc_id(1)


func _habe(x: String) -> bool:
	var it: String = BELAG[x][6]
	return it == "" or int(main.my_inv.get(it, 0)) > wahl_.count(x)


func fill() -> void:
	main.overlay_icon.texture = main.icon_tex("ein_ofen")
	main.overlay_icon.visible = true
	kopf("PIZZA AUS DEM KÖHLEROFEN", "Such dir bis zu fünf Sachen aus. Auf dem Tisch siehst du, was daraus wird.")
	var g: Node = main.guistil
	var w := wunsch()
	var text: String = tr("Belegt mit: %s") % ", ".join(wahl_.map(func(x): return tr(BELAG[x][0]))) if not wahl_.is_empty() else tr("Noch liegt nur Käse darauf.")
	g.kachel(main.overlay_body, "torte", Color(0.95, 0.5, 0.25), taufe(wahl_) if not wahl_.is_empty() else tr("Deine Pizza"), text, [["Alles herunter", not wahl_.is_empty(), func():
		wahl_ = []
		main._fill_overlay()], ["Ab in den Ofen!", not wahl_.is_empty() and lage.s == "frei", func():
			req_backen.rpc_id(1, wahl_)
			main.open_overlay("")]])
	if wunsch_frei():
		g.kachel(main.overlay_body, "f_sprechen", g.GOLD, "Wunsch von heute", tr("%s möchte heute eine Pizza mit %s und %s. Dafür gibt es Trinkgeld.") % [tr(w[0]), tr(BELAG[w[1]][0]), tr(BELAG[w[2]][0])], [])
	var ra: GridContainer = g.raster(main.overlay_body)
	for x in BELAG:
		var d: Array = BELAG[x]
		var aus: String = "Steht auf dem Tisch" if d[6] == "" else tr("Aus deinem Rucksack: %d") % int(main.my_inv.get(d[6], 0))
		g.kachel(ra, d[1], d[2], d[0], aus, [["Drauf damit", wahl_.size() < MAX and _habe(x), func():
			wahl_.append(x)
			main.play_sfx("slap", welt(MITTE), -8.0, 1.2)
			main._fill_overlay()]], "card" if _habe(x) else "card_off")


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_backen(b: Array) -> void:
	var id: int = main._sender()
	if not host() or lage.s != "frei" or not _bei(id) or b.is_empty() or b.size() > MAX or not b.all(func(x): return x is String and BELAG.has(x)):
		return
	var sack: Dictionary = main.inv.get(id, {})
	for x in b:
		var it: String = BELAG[x][6]
		if it != "" and int(sack.get(it, 0)) < b.count(x):
			main._tell(id, "Dafür fehlt dir etwas im Rucksack.")
			return
	for x in b:
		if BELAG[x][6] != "":
			nehmen(id, BELAG[x][6])
	_setzen({"s": "ofen", "b": b, "weg": [], "wer": {}, "koch": main._pname(id)})
	fx.rpc("ofen", id, 0)


func _bei(id: int) -> bool:
	var p: Node3D = main._player(id)
	return p != null and node != null and p.global_position.distance_to(welt(MITTE)) < 6.0


func _setzen(d: Dictionary) -> void:
	lage_fx.rpc(d, 0)


@rpc("authority", "call_local", "reliable")
func lage_fx(d: Dictionary, alt_ms: int) -> void:
	lage = d
	lage["seit"] = Time.get_ticks_msec() - alt_ms


func fuer_neue(id: int) -> void:
	if lage.s != "frei":
		var d := lage.duplicate(true)
		d.erase("seit")
		lage_fx.rpc_id(id, d, Time.get_ticks_msec() - int(lage.seit))


func _fertig() -> void:
	var d := lage.duplicate(true)
	d.s = "fertig"
	_setzen(d)
	fx.rpc("fertig", 0, 0)
	var s := st()
	s["n"] = int(s.get("n", 0)) + 1
	var alle: Array = s.get_or_add("b", [])
	var war := alle.size()
	for x in d.b:
		if not x in alle:
			alle.append(x)
	var w := wunsch()
	if wunsch_frei() and w[1] in d.b and w[2] in d.b:
		s["tag"] = tag()
		s["ok"] = 1
		var geld: float = fk.preis(4.0)
		main.money += geld
		main._send_team(0, tr("%s ist begeistert von eurer Pizza und gibt %s Trinkgeld!") % [tr(w[0]), main.fmt(geld)])
	else:
		main._send_team(0, tr("Frisch aus dem Ofen: %s! Gebacken von %s. Der Tisch steht in der Köhlerei.") % [taufe(d.b), d.koch])
	if war < BELAG.size() and alle.size() == BELAG.size():
		main._send_team(0, "Ihr habt wirklich alles auf eine Pizza gelegt, was es gibt. Ihr seid jetzt Pizza-Meister, und die Affen schicken Raketen!")
		for p in main.players_node.get_children():
			main._give(p.peer_id, "feuerwerk", 2)
	main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_essen() -> void:
	var id: int = main._sender()
	if not host() or lage.s != "fertig" or not _bei(id) or int(lage.wer.get(id, 0)) >= STUECKE or (Time.get_ticks_msec() - int(lage.get("biss", 0))) < 350:
		return
	var i := range(8).filter(func(k): return not k in lage.weg)[0] as int
	var d := lage.duplicate(true)
	d.weg.append(i)
	d.wer[id] = int(d.wer.get(id, 0)) + 1
	d["biss"] = Time.get_ticks_msec()
	var alt := Time.get_ticks_msec() - int(lage.seit)
	d.erase("seit")
	lage_fx.rpc(d, alt)
	var g := geschmack(d.b)
	if g >= 3:
		fk.buff(id, "power", 45.0)
		fk.buff(id, "speed", 45.0)
	elif g >= 0:
		fk.buff(id, "speed", 45.0)
	fx.rpc("essen", id, i)
	if d.weg.size() >= 8:
		_leer(false)


func _leer(affen: bool) -> void:
	if affen and lage.weg.size() < 8:
		fx.rpc("affen", 0, 0)
	_setzen({"s": "frei"})


# ---------------------------------------------------------------- Überall

@rpc("authority", "call_local", "reliable")
func fx(was: String, id: int, i: int) -> void:
	if headless or node == null:
		return
	var tisch := welt(MITTE)
	match was:
		"ofen":
			_flieg(lage.b, tisch, welt(main.koehlerei.OFEN), 0.8)
			main.play_sfx("wusch", tisch, -6.0)
			main.play_sfx("tuer", welt(main.koehlerei.OFEN), -9.0, 0.9)
		"fertig":
			_flieg(lage.b, welt(main.koehlerei.OFEN), tisch, 0.7)
			main.play_sfx("klingel", tisch, -4.0)
			main.chips(tisch + Vector3(0, 0.4, 0), Color(1, 1, 1), 10)
		"affen":
			main.play_sfx("kicher", tisch, -4.0, 1.4)
			main.float_text(tisch + Vector3(0, 1.0, 0), tr("Die Affen haben den Rest geholt."), Color(1, 0.92, 0.6), 44)
		"essen":
			_essen(id, i)


func _flieg(b: Array, von: Vector3, nach: Vector3, sek: float) -> void:
	var n := pizza_bauen(b, [])
	n.top_level = true
	n.global_position = von
	var tw := n.create_tween()
	tw.tween_method(func(t: float):
		n.global_position = von.lerp(nach, t) + Vector3(0, sin(t * PI) * 1.4, 0)
		n.rotation.y = t * TAU, 0.0, 1.0, sek)
	tw.tween_callback(n.queue_free)


func _essen(id: int, i: int) -> void:
	var p: Node3D = main._player(id)
	if p == null:
		return
	var b: Array = lage.get("b", ["kaese"])
	var s := _stueck(b, i)
	node.add_child(s)
	s.top_level = true
	var von := welt(MITTE + Vector3(0, 0.05, 0))
	var tw := s.create_tween()
	tw.tween_method(func(t: float):
		if is_instance_valid(p):
			s.global_position = von.lerp(p.global_position + Vector3(0, 1.75, 0), t) + Vector3(0, sin(t * PI) * 0.4, 0)
			s.scale = Vector3.ONE * (1.0 - 0.7 * t), 0.0, 1.0, 0.55)
	tw.tween_callback(s.queue_free)
	p.set_meta("eat_t", 0.9)
	var x: String = b[i % b.size()]
	var hier := p.global_position + Vector3(0, 2.6, 0)
	main.play_sfx("biss", hier, -4.0, 1.1)
	var g := geschmack(b)
	get_tree().create_timer(0.7).timeout.connect(func():
		if not is_instance_valid(p):
			return
		main.play_sfx({"ente": "quak", "kiesel": "knack", "spaene": "knack", "stiefel": "ei_wehwah"}.get(x, "blubber" if g < 0 else "pling"), hier, -5.0)
		if id == main._my_id():
			main.notify_local(tr(BELAG[x][5]))
		if g <= -3:   # Bauchgrummeln
			main.chips(hier, Color(0.5, 0.75, 0.3), 14)
			main.float_text(hier, tr("Börps!"), Color(0.7, 0.95, 0.4), 60)
			main.play_sfx("br_tief", hier, -4.0, 0.6)
			if p == main.local_player and p.is_on_floor():
				p.velocity.y = 4.5
		elif g >= 3:
			main.chips(hier, Color(1.0, 0.85, 0.35), 10))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if node == null:
		_errichten()
	var alt: Dictionary = main.prog.get("pizza", {}).duplicate(true)
	var inv: Dictionary = main.inv.get(1, {}).duplicate()
	var bu: Dictionary = main.buffs.get(1, {}).duplicate()
	var geld: float = main.money
	var p: Node3D = main.local_player
	var wo: Vector3 = p.global_position
	p.global_position = welt(MITTE + Vector3(0, 0, -1.3))
	main.prog["pizza"] = {}
	main.inv[1] = {"stiefel": 1}
	req_backen(["stiefel", "stiefel"])
	if lage.s != "frei":
		f.append("pizza zwei Stiefel aus einem")
	req_backen(["kaese", "stiefel", "tomate", "kaese"])
	if lage.s != "ofen" or int(main.inv[1].stiefel) != 0 or not backt():
		f.append("pizza backt nicht %s" % [lage])
	_fertig()
	for i in 5:
		lage["biss"] = 0
		req_essen()
	if lage.weg.size() != STUECKE or not main._srv_buff(1, "power"):
		f.append("pizza essen %s" % [lage.weg])
	_leer(false)
	var w := wunsch()
	lage = {"s": "ofen", "b": [w[1], w[2]], "weg": [], "wer": {}, "koch": "Test", "seit": 0}
	var vor: float = main.money
	_fertig()
	if main.money <= vor or wunsch_frei() or w[1] == w[2]:
		f.append("pizza wunsch %s" % [w])
	_leer(false)
	for x in BELAG:
		if BELAG[x][6] != "" and not main.ITEMS.has(BELAG[x][6]) or not ResourceLoader.exists("res://icons/%s.png" % BELAG[x][1]):
			f.append("pizza belag %s" % x)
	p.global_position = wo
	main.prog["pizza"] = alt
	main.inv[1] = inv
	main._send_inv(1)
	main.buffs[1] = bu
	main.money = geld
	return f


func posen() -> void:
	var hin := func():
		if node == null:
			_errichten()
		main._pose(welt(MITTE + Vector3(0.5, -0.8, -2.0)), welt(MITTE + Vector3(0.2, 0, 0)), -0.35)
	main.shot_posen.append(["pizza_fenster", func():
		hin.call()
		lage = {"s": "frei"}
		wahl_ = ["tomate", "stiefel", "ente", "ananas"]
		await fk.zeig_fenster(self, welt(MITTE))])
	main.shot_posen.append(["pizza_fertig", func():
		hin.call()
		lage = {"s": "fertig", "b": ["tomate", "stiefel", "ente", "moos", "pilz"], "weg": [2], "wer": {}, "koch": "Adrian", "seit": Time.get_ticks_msec()}
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["pizza_ofen", func():
		main._pose(welt(Vector3(0.6, 0.1, -6.0)), welt(Vector3(0.0, 1.2, 0)), -0.05)
		lage = {"s": "ofen", "b": ["tomate"], "weg": [], "wer": {}, "koch": "Adrian", "seit": Time.get_ticks_msec()}
		await get_tree().create_timer(1.8).timeout])
