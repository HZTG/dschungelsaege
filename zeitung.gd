extends "res://ort7.gd"
## Dschungel-Zeitung (ab Zone 6): Tina druckt aus 3 Blatt Papier (papier.gd) eine Ausgabe mit ECHTEN Nachrichten.
## Quelle sind die Team-Meldungen aus main._send_team (Rekorde, Wächter, neue Zonen ...), dazu Zahlen seit der letzten
## Ausgabe, das Wetter der Wetterstation, das neueste Foto von der Foto-Wand und die offenen Karten-Marken.
## [E] an der Presse druckt, [E] an der Titelseite liest: einmal je Ausgabe 8 Minuten +5 % Schaden ("Gut informiert").
## Jeden Spieltag druckt Tina von selbst, wenn Papier da ist. Verkauf bringt nur beim eigenen Drucken ein kleines Taschengeld.
## Daten: main.prog.zeitung {neu: [[Gewicht, Text]], ausgabe: {...}, zahl: {...}}

const PAPIER := 3
const LESE_SEK := 480.0
const MAX_NEU := 14
const PLATTE := Vector3(1.35, 1.15, 0.45)
const SEITE := Vector3(-1.05, 1.75, 1.06)
## Wort in der Meldung -> [Gewicht, Schlagzeilen]
const REGELN := [
	["MEGA", 10, ["Der Riese ist gefallen!"]],
	["NEUE RUNDE", 10, ["Alles auf Anfang!"]],
	["REKORD", 8, ["Neuer Rekord im Dschungel!", "So gut war noch keiner!"]],
	["RUHMESHALLE", 8, ["Ein Name für die Ewigkeit!"]],
	["Wächter", 7, ["Der Wächter gibt den Weg frei!", "Kampf am Waldrand!"]],
	["Zone", 6, ["Das Team stößt weiter vor!", "Neues Land entdeckt!"]],
	["Boss", 6, ["Der große Baum liegt!"]],
	["MEISTERSCHLAG", 9, ["Ein Hieb, ein Baum!", "Der Schlag, den alle hörten!"]],
	["sture Baum", 7, ["Der sturste Baum ist beleidigt!"]],
	["MEISTERSCHAFT", 6, ["Ein Meister seines Fachs!"]],
	["Puzzle-Truhe", 6, ["Rätsel gelöst!"]],
	["Lichtung", 6, ["Geheime Lichtung entdeckt!"]],
	["ERFOLG", 6, ["Das gab es noch nie!"]],
	["Ente", 5, ["Es hat gequakt!"]],
	["Kuno hat", 5, ["Kartograf hat neue Karte fertig!"]],
	["ist jetzt", 4, ["Karriere im Camp!"]],
	["geschafft", 4, ["Aufgabe erledigt!"]],
	["fertig", 3, ["Die Bauleute feiern!"]],
	["Affe", 3, ["Schon wieder die Affen!"]],
]

var platte: Node3D
var pressrad: Node3D
var bogen: Node3D
var druck_t := 0.0
var l_kopf: Label3D
var l_titel: Label3D
var l_text: Label3D
var foto: MeshInstance3D
var foto_mat: StandardMaterial3D
var gezeigt := ""
var acc := 0.0
var tag := -1
var besetzt := 0.0


func _init() -> void:
	ab = 6
	titel = "Dschungel-Zeitung"
	neu_text = "Tina druckt, was ihr wirklich erlebt habt. Sie braucht Papier aus der Mühle."
	icon = "item_seite"
	PLATZ = AABB(Vector3(-2.8, 0.1, -2.5), Vector3(5.6, 3.6, 4.3))


func d() -> Dictionary:
	return main.prog.get("zeitung", {})


func ausgabe() -> Dictionary:
	return d().get("ausgabe", {})


func _ort() -> void:
	teil("ZeitungsHaus", Vector3.ZERO, 0.0, null, HANDEL)
	schild("DSCHUNGEL-ZEITUNG", Vector3(0, 3.2, -1.465), 44)
	for sx in [-2.3, 2.3]:  # ein Buchstabe je Setzkasten-Würfel (0.365 m hoch)
		var l := schild("Z\nE\nI\nT\nU\nN\nG", Vector3(sx, 1.417, -1.44), 62, Color(0.98, 0.95, 0.86))
		l.line_spacing = 0.365 / l.pixel_size - main.font_bold.get_height(62)
	laterne(Vector3(0, 2.6, -0.6))
	platte = teil("PressPlatte", PLATTE)
	pressrad = teil("PressRad", Vector3(1.35, 2.24, 0.2))
	bogen = teil("ZeitungBlatt", Vector3(1.35, 0.95, 0.45))
	mensch("Helfer6", Vector3(-1.3, 0.14, -0.05))
	var z := SEITE.z - 0.005
	l_kopf = schild("", Vector3(SEITE.x, 2.46, z), 21, Color(0.12, 0.1, 0.08))
	l_titel = schild("", Vector3(SEITE.x, 2.2, z), 26, Color(0.12, 0.1, 0.08))
	l_text = schild("", Vector3(SEITE.x - 0.45, 1.6, z), 13, Color(0.2, 0.17, 0.14))
	l_titel.width = 390
	l_titel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_text.width = 190
	l_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	foto = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.45)
	foto.mesh = q
	foto.position = Vector3(SEITE.x + 0.42, 1.6, z)
	foto.rotation.y = PI
	foto_mat = StandardMaterial3D.new()
	foto_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foto_mat.albedo_color = Color(0.75, 0.72, 0.64)
	foto.material_override = foto_mat
	node.add_child(foto)
	fk.kollision(node, [[Vector3(5.0, 0.14, 3.0), Vector3(0, 0.07, 0)], [Vector3(4.8, 2.8, 0.3), Vector3(0, 1.5, 1.35)], [Vector3(1.6, 2.2, 1.0), Vector3(1.35, 1.2, 0.45)], [Vector3(1.85, 1.1, 0.75), Vector3(-1.3, 0.65, -0.75)],
		[Vector3(0.26, 2.6, 0.26), Vector3(-2.3, 1.4, -1.25)], [Vector3(0.26, 2.6, 0.26), Vector3(2.3, 1.4, -1.25)]])


# ---------------------------------------------------------------- Host: Nachrichten

## aus main._send_team: jede Team-Meldung. Gewicht nach REGELN, Einkäufe und Kleinkram zählen nicht.
func ereignis(msg: String) -> void:
	if not multiplayer.is_server() or (node == null and not offen()):
		return
	var g := gewicht(msg)
	if g <= 0:
		return
	var z := daten("zeitung")
	var l: Array = z.get("neu", [])
	for e in l:
		if str(e[1]) == msg:
			return
	l.append([g, msg])
	if l.size() > MAX_NEU:  # das Unwichtigste fliegt raus
		var weg := 0
		for i in l.size():
			if int(l[i][0]) < int(l[weg][0]):
				weg = i
		l.remove_at(weg)
	z["neu"] = l


func gewicht(msg: String) -> int:
	for r in REGELN:
		if msg.contains(r[0]):
			return r[1]
	return 0


func schlagzeile(msg: String) -> String:
	for r in REGELN:
		if msg.contains(r[0]):
			return r[2][absi(hash(msg)) % r[2].size()]
	return "Neues aus dem Camp"


func _summe(k: String) -> int:
	var n := 0
	for nm in main.stats:
		if not str(nm).begins_with("_"):
			n += int(main.stats[nm].get(k, 0))
	return n


## neue Ausgabe zusammenstellen (Papier ist schon bezahlt)
func setzen() -> void:
	var z := daten("zeitung")
	var l: Array = z.get("neu", []).duplicate()
	l.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	var art := []
	for e in l.slice(0, 4):
		art.append([schlagzeile(str(e[1])), str(e[1])])
	var baeume := _summe("baeume")
	var holz := _summe("holz")
	var alt: Dictionary = z.get("zahl", {})
	var neue_b := maxi(0, baeume - int(alt.get("baeume", baeume)))
	if art.is_empty():
		art.append(["%d Bäume gefällt!" % neue_b if neue_b > 0 else "Ruhiger Tag im Camp", "Sonst war es friedlich. Die Kapibaras schlafen."])
	var bild := 0
	var von := ""
	var fl: Array = fk.fotos.liste() if fk.fotos else []
	if not fl.is_empty():
		bild = int(fl[-1].id)
		von = str(fl[-1].von)
	var tipps := []
	for m in fk.papier.marken().slice(0, 2):
		tipps.append("%s in Zone %d" % [m[1], main.zone_at(m[0])])
	z["ausgabe"] = {"nr": int(ausgabe().get("nr", 0)) + 1, "tag": main.draussen.klima.tage() + 1, "art": art, "baeume": neue_b, "holz": maxi(0, holz - int(alt.get("holz", holz))),
		"wetter": fk.wetterhaus.kurz(), "ereignis": fk.wetterhaus.ereignis_name() if fk.wetterhaus.node else "", "foto": bild, "von": von, "tipps": tipps, "gelesen": []}
	z["zahl"] = {"baeume": baeume, "holz": holz}
	z["neu"] = []


@rpc("any_peer", "call_local", "reliable")
func req_druck() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not da(s) or t() < besetzt:
		return
	if not fk.papier.nehmen(PAPIER):
		main._tell(s, "Tina: \"Mir fehlt Papier! %d Blatt brauche ich, in der Papiermühle liegen %d.\"" % [PAPIER, fk.papier.blatt()])
		return
	besetzt = t() + 6.0
	var neues: bool = not d().get("neu", []).is_empty()
	setzen()
	if neues:  # nur mit echten Nachrichten verkauft sie sich
		var geld: float = fk.preis(4.0)
		print("MP zeitung.gd:193 ", main.money)
		main.money += geld
		main._tell(s, "Tina verkauft eure Zeitung: +%s" % main.fmt(geld))
	main._send_team(0, "")
	druck_fx.rpc()


@rpc("authority", "call_local", "reliable")
func druck_fx() -> void:
	druck_t = 5.0
	if headless or node == null:
		return
	main.play_sfx("ratter", welt(PLATTE), -4.0)
	sagen("Extrablatt, Extrablatt! Nummer %d ist da!" % int(ausgabe().get("nr", 1)), 6.0)


@rpc("any_peer", "call_local", "reliable")
func req_lesen() -> void:
	if not multiplayer.is_server() or ausgabe().is_empty():
		return
	var s: int = main._sender()
	var nm: String = main._pname(s)
	var g: Array = ausgabe().get("gelesen", [])
	if not da(s) or nm in g:
		return
	g.append(nm)
	main.prog.zeitung.ausgabe["gelesen"] = g
	fk.buff(s, "zeitung", LESE_SEK)
	main._tell(s, "Gut informiert: +5 % Schaden für 8 Minuten.")
	main.sync_prog.rpc(main.prog)


func _host(_delta: float) -> void:
	var tg: int = main.draussen.klima.tage()
	if tag < 0:
		tag = tg
	elif tg != tag:  # neuer Spieltag: Morgenausgabe
		tag = tg
		if not d().get("neu", []).is_empty() and fk.papier.nehmen(PAPIER):
			setzen()
			main.sync_prog.rpc(main.prog)
			druck_fx.rpc()


# ---------------------------------------------------------------- Bewegung

func _nah(delta: float) -> void:
	if druck_t > 0.0:  # Rad dreht, Platte presst, Bogen fliegt auf die Theke
		druck_t -= delta
		var ph := fmod(5.0 - druck_t, 1.25) / 1.25
		platte.position.y = PLATTE.y - 0.17 * sin(clampf(ph / 0.5, 0.0, 1.0) * PI)
		pressrad.rotation.z += delta * (7.0 if ph < 0.25 else (-7.0 if ph < 0.5 else 0.0))
		var f := clampf((ph - 0.5) / 0.45, 0.0, 1.0)
		bogen.position = Vector3(1.35, 0.95, 0.45).lerp(Vector3(-1.85, 1.4, -0.72), f) + Vector3(0, sin(f * PI) * 0.7, -sin(f * PI) * 0.5)
		bogen.rotation.y = f * TAU
		if druck_t <= 0.0:
			platte.position.y = PLATTE.y
			bogen.position = Vector3(1.35, 0.95, 0.45)
	else:
		pressrad.rotation.z = lerp_angle(pressrad.rotation.z, 0.0, minf(1.0, delta * 2.0))
	(figur.k as Node3D).position.y = absf(sin(t() * (6.0 if ruf > 0.0 else 1.2))) * 0.04
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		_titelseite()
	var z := _ziel()
	if z == "druck":
		fk.karte(welt(Vector3(2.3, 2.4, -0.2)), icon, "[b]Druckerpresse[/b]\nNachrichten gesammelt: [b]%d[/b]  ·  Papier: [b]%d[/b] (braucht %d)\n[color=#6b4a1e]Tina druckt jeden Morgen selbst, wenn Papier da ist.[/color]" % [d().get("neu", []).size(), fk.papier.blatt(), PAPIER])
	elif z == "lesen" and not ausgabe().is_empty():
		var schon: bool = main._pname(main._my_id()) in ausgabe().get("gelesen", [])
		fk.karte(welt(Vector3(0.3, 2.6, 0.6)), icon, "[b]Dschungel-Zeitung Nr. %d[/b]\n%s" % [int(ausgabe().nr), "Schon gelesen." if schon else "Lesen: +5 % Schaden für 8 Minuten."])


func _bild(id: int) -> Texture2D:
	if id <= 0 or fk.fotos == null:
		return null
	if fk.fotos.bilder.has(id):
		return fk.fotos.bilder[id]
	if not fk.fotos.angefragt.has(id):
		fk.fotos.angefragt[id] = true
		fk.fotos.req_bild.rpc_id(1, id)
	return null


func _titelseite() -> void:
	var a := ausgabe()
	var tx := _bild(int(a.get("foto", 0)))
	var s := str(a.get("nr", 0)) + str(tx != null)
	if s == gezeigt:
		return
	gezeigt = s
	if a.is_empty():
		l_kopf.text = "DSCHUNGEL-ZEITUNG"
		l_titel.text = "Bald hier: eure erste Ausgabe!"
		l_text.text = "Tina braucht %d Blatt Papier aus der Papiermühle." % PAPIER
		return
	l_kopf.text = "DSCHUNGEL-ZEITUNG  Nr. %d" % int(a.nr)
	l_titel.text = str(a.art[0][0])
	l_text.text = str(a.art[0][1]).left(130)
	foto_mat.albedo_texture = tx
	foto_mat.albedo_color = Color.WHITE if tx else Color(0.75, 0.72, 0.64)


func _ziel() -> String:
	if node == null:
		return ""
	if fk.schaut(welt(PLATTE + Vector3(0, 0.2, -0.4)), 4.2, 0.88):
		return "druck"
	if fk.schaut(welt(SEITE + Vector3(0, 0.1, 0)), 5.5, 0.88):
		return "lesen"
	return ""


func target(_pos: Vector3) -> Array:
	var z := _ziel()
	return [] if z == "" or (z == "lesen" and ausgabe().is_empty()) else [z]


func prompt(tt: Array) -> String:
	return "[E] Zeitung drucken (%d Papier)" % PAPIER if tt[0] == "druck" else "[E] Zeitung lesen"


func use(tt: Array) -> void:
	if tt[0] == "druck":
		req_druck.rpc_id(1)
	else:
		main.play_sfx("raschel", null, -6.0)
		auf()
		req_lesen.rpc_id(1)


func fuellen() -> void:
	var a := ausgabe()
	if a.is_empty():
		return
	var g: Node = main.guistil
	kopf("DSCHUNGEL-ZEITUNG", "auftrag", "Ausgabe %d  ·  Spieltag %d" % [int(a.nr), int(a.tag)])
	absatz("[center][font_size=28][b]%s[/b][/font_size]\n%s[/center]" % [str(a.art[0][0]).replace("[", "("), str(a.art[0][1]).replace("[", "(")], 19)
	var tx := _bild(int(a.get("foto", 0)))
	if tx:
		var tr := TextureRect.new()
		tr.texture = tx
		tr.custom_minimum_size = Vector2(480, 270)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		main.overlay_body.add_child(tr)
		g.hinweis(main.overlay_body, "Foto des Tages: von %s" % str(a.von)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in range(1, a.art.size()):
		absatz("[b]%s[/b]\n%s" % [str(a.art[i][0]).replace("[", "("), str(a.art[i][1]).replace("[", "(")])
	var ra: GridContainer = g.raster(main.overlay_body)
	g.kachel(ra, "tool0", g.GOLD, "%s Bäume gefällt" % main.fmt(float(a.baeume)), "seit der letzten Ausgabe", [])
	g.kachel(ra, "st_holzlager", g.GOLD, "%s Stämme geliefert" % main.fmt(float(a.holz)), "seit der letzten Ausgabe", [])
	g.kachel(ra, "wetter_sonne", Color(0.5, 0.75, 1.0), "Wetter", str(a.wetter) + (" Danach erwartet: %s." % str(a.ereignis) if str(a.get("ereignis", "")) != "" else ""), [])
	if not a.get("tipps", []).is_empty():
		g.kachel(ra, "item_karte", g.GOLD, "Kunos Tipp", "Auf der Weltkarte markiert: %s." % ", ".join(a.tipps), [])


func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("zeitung", null)
	main.prog["zeitung"] = {}
	ereignis("Ein Freund hat Kokosnuss gekauft.")
	ereignis("NEUER REKORD!  Größte Domino-Kette: 9 von Test")
	ereignis("Test hat die Fäller-Aufgabe geschafft: Fälle 25 Bäume!")
	if d().get("neu", []).size() != 2:
		f.append("zeitung neu %s" % str(d()))
	setzen()
	var a := ausgabe()
	if int(a.nr) != 1 or a.art.size() != 2 or not str(a.art[0][1]).contains("REKORD") or not d().neu.is_empty():
		f.append("zeitung ausgabe %s" % str(a))
	for i in MAX_NEU + 6:
		ereignis("Zone %d" % i)
	if d().neu.size() != MAX_NEU:
		f.append("zeitung voll %d" % d().neu.size())
	if alt == null:
		main.prog.erase("zeitung")
	else:
		main.prog["zeitung"] = alt
	return f


func posen() -> void:
	pose("zeitung", Vector3(0, 0.5, -6.4), Vector3(0, 1.8, 0), 0.03, func():
		main.open_overlay("")
		main.prog["zeitung"] = {}
		ereignis("NEUER REKORD!  Größte Domino-Kette: 9 von Timo")
		ereignis("Timo hat die Fäller-Aufgabe geschafft: Fälle 25 Bäume!")
		ereignis("Lena hat eine Puzzle-Truhe geknackt: +240, 1 Juwel, 3 Harz! (2/8 Truhen)")
		setzen()
		druck_t = 60.0)
	pose("zeitung_seite", Vector3(-1.0, 0.5, -2.6), Vector3(-1.05, 1.75, 1.0), 0.05)
	main.shot_posen.append(["zeitung_fenster", func(): auf()])
