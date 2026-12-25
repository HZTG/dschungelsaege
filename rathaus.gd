extends "res://neuort.gd"
## Update 170 Ein Baum als Rathaus: In jedem Kapitel wählt das Camp einen Bürgermeister, auch ein Huhn darf antreten.
## Der Gewählte steht mit Hut und Kette auf dem Balkon, hält kleine Reden und legt jeden Tag ein Geschenk vor die Tür.
## Daten: main.prog.rathaus {kap: Kapitel der Wahl, offen, tag: Camp-Tag der ersten Stimme, st: {Name: Kandidat}, bm: Kandidat, erg: {Kandidat: Punkte}}
## Kandidat: "huhn", "kasi", "affe" oder "p:Name" für einen Mitspieler.

const FIG2 := preload("res://figuren.gd")
const RG := "rathaus"
const BALKON := Vector3(0, 3.0, -2.5)
const TISCH := Vector3(-2.75, 0, -3.55)
const TAFEL := Vector3(2.9, 0, -3.6)
const TUER := Vector3(0, 1.2, -2.1)
const GESCHENK := Vector3(0.95, 0, -3.0)
const PUNKTE := 2            # eine Spielerstimme, die drei Leute aus dem Camp geben je eine
const TIERE := {
	"huhn": {"name": "Henriette das Huhn", "bild": "rh_huhn", "plakat": "Mehr Körner für alle!", "gabe": "honig",
		"rede": ["Gack! Gack gack gack! (Riesiger Applaus)", "Henriettes neues Gesetz: Um acht Uhr wird gegackert.", "Henriette hat ein Ei auf den Haushaltsplan gelegt.", "Henriette schaut euch sehr streng an. Oder sie schläft."]},
	"kasi": {"name": "Kasimir von Span", "bild": "ks_kopf", "plakat": "Der schönste Bart gewinnt!", "gabe": "kokos",
		"rede": ["Mein erstes Gesetz: Jeder darf meinen Bart bewundern.", "Ich habe das Rathaus fast selbst gebaut. Fast.", "Spiegel für alle! Den größten nehme ich.", "Ihr habt mich gewählt! Ich habe es ja gewusst."]},
	"affe": {"name": "Momo der Affe", "bild": "affe", "plakat": "Bananen statt Hausaufgaben!", "gabe": "banane",
		"rede": ["Neues Gesetz: Am Montag ist auch Sonntag.", "Die Steuer beträgt eine Banane. Ich nehme sie persönlich ab.", "Wer hat meine Rede gegessen? Ach so. Ich.", "Ab heute darf man im Rathaus schaukeln."]},
}
const REDE_P := ["%s regiert das Camp. Bitte einmal winken!", "%s hat ein Gesetz gemacht: Heute wird gelacht.", "%s verspricht: Niemand muss den Balkon putzen."]

var figuren_: Dictionary = {}   # Art -> {n, kopf}
var fahnen: Array = []
var zeiger: Array = []
var geschenk: Node3D
var name_l: Label3D
var gebaut := "?"
var rede_t := 6.0
var rede_n := 0
var jubel := 0.0


func _init() -> void:
	_init_ort(8)
	titel = "Rathaus"
	neu_text = "Wählt euren Bürgermeister. Auch ein Huhn darf antreten."
	icon = "rh_baum"
	PLATZ = AABB(Vector3(-4.5, 0.1, -4.5), Vector3(9, 6, 9))


func stand() -> Dictionary:
	var d: Dictionary = main.prog.get("rathaus", {})
	return d if d.has("kap") else {"kap": -1, "offen": false, "tag": -1, "st": {}, "bm": "", "erg": {}}


func spieler_namen() -> Array:
	var l := []
	for p in main.players_node.get_children():
		if not l.has(p.player_name):
			l.append(p.player_name)
	return l


func liste() -> Array:
	return TIERE.keys() + spieler_namen().map(func(n): return "p:" + n)


func kname(k: String) -> String:
	return tr(TIERE[k].name) if TIERE.has(k) else k.trim_prefix("p:")


func tag() -> int:
	return int(main.draussen.klima.tage())


# ---------------------------------------------------------------- Host

func _host(_delta: float) -> void:
	var d := stand()
	var kap: int = fk.kapitel.jetzt()
	if int(d.kap) != kap:
		main.prog["rathaus"] = {"kap": kap, "offen": true, "tag": -1, "st": {}, "bm": d.bm, "erg": {}}
		main.sync_prog.rpc(main.prog)
		if str(d.bm) != "":
			main._send_team(0, "Neues Kapitel, neue Wahl! Im Rathaus wird ein Bürgermeister gesucht.")
	elif d.offen and not d.st.is_empty():
		# Fertig, wenn alle gewählt haben, die da sind. Sonst am nächsten Camp-Tag.
		if spieler_namen().all(func(n): return d.st.has(n)) or tag() > int(d.tag):
			auszaehlen()


@rpc("any_peer", "call_local", "reliable")
func req_wahl(k: String) -> void:
	if multiplayer.is_server() and da(main._sender(), 14.0):
		waehlen(main._sender(), k)


func waehlen(s: int, k: String) -> void:
	var d := stand().duplicate(true)
	if not d.offen or not k in liste():
		return
	if d.st.is_empty():
		d.tag = tag()
	d.st[main._pname(s)] = k
	main.prog["rathaus"] = d
	main.sync_prog.rpc(main.prog)
	fx.rpc("stimme", "")


func auszaehlen(leute: Array = []) -> void:
	var d := stand().duplicate(true)
	var kand := liste()
	var erg := {}
	for w in d.st:
		if d.st[w] in kand:
			erg[d.st[w]] = int(erg.get(d.st[w], 0)) + PUNKTE
	for i in 3:
		var k: String = leute[i] if i < leute.size() else kand.pick_random()
		erg[k] = int(erg.get(k, 0)) + 1
	var viel: int = erg.values().max()
	var vorn := erg.keys().filter(func(k): return erg[k] == viel)
	d.bm = "huhn" if "huhn" in vorn else vorn.pick_random()   # Gleichstand: Das Huhn hat am lautesten gegackert
	d.erg = erg
	d.offen = false
	main.prog["rathaus"] = d
	main.sync_prog.rpc(main.prog)
	fx.rpc("gewaehlt", d.bm)


@rpc("any_peer", "call_local", "reliable")
func req_gabe() -> void:
	if multiplayer.is_server() and da(main._sender(), 9.0):
		gabe(main._sender())


func gabe(s: int) -> void:
	var bm := str(stand().bm)
	if bm == "" or not fk.heute_frei(s, "rathaus", 1):
		return
	fk.heute_plus(s, "rathaus")
	var it: String = TIERE[bm].gabe if TIERE.has(bm) else "melone"
	main._give(s, it, 2)
	main._tell(s, "Im Geschenk vom Rathaus war zweimal: %s." % main.ITEMS[it].name)
	main.sync_prog.rpc(main.prog)
	fx.rpc("gabe", "")


@rpc("authority", "call_local", "reliable")
func fx(was: String, k: String) -> void:
	if headless or node == null:
		return
	if fk.ort_auf == self and main.overlay_kind == "ort7":
		main.open_overlay("ort7" if was == "stimme" else "")
	match was:
		"stimme":
			melde(welt(TISCH + Vector3(0, 1.4, 0)), Color(1, 0.95, 0.7), "papier")
		"gabe":
			melde(welt(GESCHENK + Vector3(0, 0.6, 0)), Color(1, 0.6, 0.7), "funkeln")
		"gewaehlt":
			jubel = 8.0
			rede_t = 5.0
			main.confetti_at(welt(BALKON + Vector3(0, 2.0, -0.4)))
			main.play_sfx("glocke", welt(BALKON))
			main.show_banner("DAS CAMP HAT GEWÄHLT", tr("%s ist ab heute im Amt und winkt vom Balkon.") % kname(k))


# ---------------------------------------------------------------- Bauen und Bild

func _ort() -> void:
	var b: Node3D = fk.teil(node, RG, "RathausBaum", Vector3.ZERO)
	b.visibility_range_end = 220.0
	for z in ["ZeigerK", "ZeigerL"]:
		var n: Node3D = fk.teil(node, RG, z, Vector3(0, 5.25, -2.13 - 0.015 * zeiger.size()))
		zeiger.append(n)
	fk.teil(node, RG, "WahlTisch", TISCH, 0.35)
	var ta: Node3D = fk.teil(node, RG, "WahlTafel", TAFEL, -0.3)
	var i := 0
	for k in TIERE:   # Plakate; von vorn gesehen steht das erste links
		var x := 0.87 - 0.87 * i
		var q := Sprite3D.new()
		q.texture = main.icon_tex(TIERE[k].bild)
		if q.texture:
			q.pixel_size = 0.54 / q.texture.get_height()
		q.position = Vector3(x, 1.33, -0.095)
		q.rotation.y = PI
		q.shaded = true
		q.visibility_range_end = 40.0
		ta.add_child(q)
		var l: Label3D = fk.schild(ta, TIERE[k].plakat, Vector3(x, 0.86, -0.075), 17, Color(0.25, 0.14, 0.07))
		l.width = 165.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.line_spacing = -4.0
		l.visibility_range_end = 25.0
		i += 1
	for s in [-1.0, 1.0]:
		fk.teil(node, RG, "RhMast", Vector3(3.9 * s, 0, -1.9))
		fahnen.append(fk.teil(node, RG, "RhFahne", Vector3(3.9 * s, 2.8, -1.9), PI if s > 0.0 else 0.0))
	geschenk = fk.teil(node, RG, "RhGeschenk", GESCHENK, 0.3)
	name_l = schild("", Vector3(0, 2.94, -3.08), 24, Color(1, 0.96, 0.84))
	name_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # schon übersetzt, Namen bleiben
	name_l.outline_size = 8
	name_l.outline_modulate = Color(0.28, 0.16, 0.07)
	figur = {"n": node, "blase": fk.blase(node, 5.5)}
	figur.blase.position = Vector3(0, 5.75, -3.0)
	fk.kollision(node, [[Vector3(3.9, 6, 3.9), Vector3(0, 3, 0)], [Vector3(1.5, 0.9, 0.75), TISCH + Vector3(0, 0.45, 0)], [Vector3(2.8, 2, 0.3), TAFEL + Vector3(0, 1, 0)]])


## Kandidat als Figur mit Hut und Kette, erst wenn er gebraucht wird
func _figur(k: String) -> Dictionary:
	var art := k if TIERE.has(k) else "mensch"
	if figuren_.has(art):
		return figuren_[art]
	var f := {}
	var hut := []
	var kette := []
	var hoch := 0.0
	match art:
		"huhn":
			var po: Node3D = fk.teil(node, "rivale", "EitelPodest", BALKON, 0.0, 0.42)
			var n := Node3D.new()
			n.position = BALKON + Vector3(0, 0.22, 0)
			n.scale = Vector3.ONE * 1.7
			node.add_child(n)
			var ko: Node3D = fk.teil(n, "campdeko", "HuhnWeiss", Vector3.ZERO)
			f = {"n": n, "k": ko, "kopf": fk.teil(ko, "campdeko", "HuhnWeissKopf", Vector3(0, 0.38, -0.13)), "podest": po}
			hut = [Vector3(0, 0.24, -0.03), 0.42]
			kette = [Vector3(0, 0.40, -0.13), 0.5]
			hoch = 0.22
		"kasi":
			f = fk.rivale.figur_bauen(node, BALKON, 0.0)
			f.n.scale = Vector3.ONE * 0.85
			hut = [Vector3(0, 0.7, 0), 1.35]
			kette = [Vector3(0, 1.44, -0.02), 1.3]
		"affe":
			f = FIG2.bauen(main, node, "affe", BALKON)
			hut = [Vector3(0, 0.48, 0.02), 1.0]
			kette = [Vector3(0, 1.1, 0.02), 1.35]
		_:
			f = FIG2.bauen(main, node, "mensch", BALKON, 0.0, 2)
			f.n.scale = Vector3.ONE * 0.85
			hut = [Vector3(0, 0.58, 0.02), 1.6]
			kette = [Vector3(0, 1.28, -0.02), 1.5]
	fk.teil(f.kopf, RG, "BmHut", hut[0], 0.0, hut[1])
	fk.teil(f.k, RG, "BmKette", kette[0], 0.0, kette[1])
	f["hoch"] = hoch
	figuren_[art] = f
	return f


func _takt(_delta: float) -> void:
	if headless:
		return
	var bm := str(stand().bm)
	if bm != gebaut:
		gebaut = bm
		if bm != "":
			_figur(bm)
		for a in figuren_:
			var an: bool = bm != "" and a == (bm if TIERE.has(bm) else "mensch")
			figuren_[a].n.visible = an
			if figuren_[a].has("podest"):
				figuren_[a].podest.visible = an
		name_l.text = tr("Bürgermeister: %s") % main.SPRACHE.verdecken(kname(bm)) if bm != "" else tr("RATHAUS")
	geschenk.visible = bm != "" and fk.heute_frei(main._my_id(), "rathaus", 1)


func _nah(delta: float) -> void:
	var u := t()
	for i in 2:
		fahnen[i].rotation = Vector3(sin(u * 2.3 + i) * 0.05, (PI if i == 1 else 0.0) + sin(u * 1.4 + i * 2.0) * 0.28, 0)
	var uhr := Time.get_time_dict_from_system()   # die Rathausuhr zeigt die echte Uhrzeit
	var z: float = float(uhr.hour) + float(uhr.minute) / 60.0
	zeiger[0].rotation.z = z / 12.0 * TAU
	zeiger[1].rotation.z = fposmod(z, 1.0) * TAU
	jubel = maxf(0.0, jubel - delta)
	var bm := str(stand().bm)
	if bm == "" or not bm == gebaut:
		return
	var f := _figur(bm)
	var lp: Vector3 = main.local_player.global_position
	var bei: bool = lp.distance_to(node.global_position) < 16.0
	var y := clampf(wrapf(main._yaw_to(f.n.global_position, lp) - node.global_rotation.y, -PI, PI), -0.9, 0.9) if bei else sin(u * 0.4) * 0.5
	f.n.rotation.y = lerp_angle(f.n.rotation.y, y, minf(1.0, delta * 3.0))
	f.k.position.y = absf(sin(u * 7.0)) * 0.12 if jubel > 0.0 else 0.0
	if bm == "huhn":
		f.kopf.rotation = Vector3(sin(u * 6.0) * 0.12 if ruf > 0.0 else 0.0, snappedf(sin(u * 0.9) * 0.7, 0.35), 0)
	else:
		f.kopf.rotation = Vector3(sin(u * 9.0) * 0.05 if ruf > 0.0 else 0.0, sin(u * 0.8) * 0.2, 0)
		f.arm_r.rotation = Vector3(2.7, 0, -0.2 + sin(u * 6.0) * 0.3) if jubel > 0.0 or fmod(u, 7.0) < 2.5 else Vector3(0.1, 0, 0.1)
		f.arm_l.rotation = Vector3(0.9 + sin(u * 5.0) * 0.2, 0, 0) if ruf > 0.0 else Vector3(0.05, 0, -0.1)
	rede_t -= delta
	if rede_t < 0.0:
		rede_t = 13.0
		if bei:
			sagen(rede(bm), 6.0)
			if bm == "huhn":
				main.play_sfx("schnatter", f.n.global_position, -10.0, 1.4)


func rede(bm: String) -> String:
	rede_n += 1
	if TIERE.has(bm):
		return tr(TIERE[bm].rede[rede_n % TIERE[bm].rede.size()])
	return tr(REDE_P[rede_n % REDE_P.size()]) % kname(bm)


# ---------------------------------------------------------------- Ziel und Fenster

func target(_p: Vector3) -> Array:
	if headless or node == null or not fk.nah(node, 9.0):
		return []
	if geschenk.visible and fk.schaut(welt(GESCHENK + Vector3(0, 0.3, 0)), 3.0, 0.88):
		return ["gabe", 0]
	for o in [TISCH + Vector3(0, 1.0, 0), TUER, TAFEL + Vector3(0, 1.2, 0)]:
		if fk.schaut(welt(o), 3.6, 0.82):
			return ["wahl", 0]
	return []


func prompt(z: Array) -> String:
	if z[0] == "gabe":
		return "[E] Geschenk vom Bürgermeister öffnen"
	return "[E] Bürgermeister wählen" if stand().offen else "[E] Rathaus ansehen"


func use(z: Array) -> void:
	if z[0] == "gabe":
		req_gabe.rpc_id(1)
	else:
		auf()


func fuellen() -> void:
	var d := stand()
	var ich: String = main._pname(main._my_id())
	kopf("RATHAUS", "rh_baum", "Wer soll in diesem Kapitel Bürgermeister sein?" if d.offen else "Die nächste Wahl ist im nächsten Kapitel.")
	if d.offen:
		if d.st.has(ich):
			absatz("[center]%s[/center]" % (tr("Deine Stimme liegt in der Urne. Es fehlen noch %d Stimmen.") % spieler_namen().filter(func(n): return not d.st.has(n)).size()), 19)
	elif d.bm != "":
		absatz("[center][b]%s[/b]\n%s[/center]" % [tr("Bürgermeister: %s") % kname(d.bm), tr("Bei Gleichstand gewinnt immer das Huhn. So steht es im Gesetz.")], 19)
	for k in liste():
		var kn := []
		if d.offen:
			kn.append(["Deine Stimme" if d.st.get(ich, "") == k else "Wählen", d.st.get(ich, "") != k, func(): req_wahl.rpc_id(1, k)])
		var satz: String = tr(TIERE[k].plakat) if TIERE.has(k) else tr("Kommt aus eurer Runde.")
		if not d.offen:
			satz = tr("%d Punkte bei der Wahl") % int(d.erg.get(k, 0))
		main.guistil.kachel(main.overlay_body, TIERE[k].bild if TIERE.has(k) else "helfer0", main.guistil.GOLD, kname(k), satz, kn, "card_max" if k == d.bm else "card")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("rathaus")
	var war := [main.prog.get("tag_limit"), main.inv.get(1, {}).duplicate()]
	main.prog.erase("rathaus")
	_host(0.0)
	if not stand().offen or int(stand().kap) != fk.kapitel.jetzt():
		f.append("rathaus Wahl offen %s" % str(stand()))
	waehlen(1, "quatsch")
	gabe(1)
	if not stand().st.is_empty():
		f.append("rathaus falsche Stimme")
	waehlen(1, "affe")
	auszaehlen(["huhn", "huhn", "kasi"])   # 2 zu 2 zu 1: Gleichstand gewinnt das Huhn
	if stand().bm != "huhn" or stand().offen:
		f.append("rathaus Gleichstand %s" % str(stand()))
	waehlen(1, "kasi")
	main.prog.rathaus.kap = 99
	_host(0.0)
	waehlen(1, "p:" + main._pname(1))
	auszaehlen(["huhn", "affe", "kasi"])
	if stand().bm != "p:" + main._pname(1) or rede(stand().bm).contains("%s"):
		f.append("rathaus Spieler %s" % str(stand()))
	main.prog.erase("tag_limit")
	main.inv[1] = {}
	gabe(1)
	gabe(1)
	if main.inv[1].get("melone", 0) != 2:
		f.append("rathaus Geschenk %s" % str(main.inv[1]))
	main.inv[1] = war[1]
	for x in [["rathaus", alt], ["tag_limit", war[0]]]:
		if x[1] == null:
			main.prog.erase(x[0])
		else:
			main.prog[x[0]] = x[1]
	return f


func posen() -> void:
	foto("t170_rathaus", Vector3(-1.6, 0.0, -8.0), Vector3(0.2, 3.4, 0), func():
		main.prog["rathaus"] = {"kap": fk.kapitel.jetzt(), "offen": false, "tag": 0, "st": {}, "bm": "huhn", "erg": {"huhn": 3, "affe": 2}}
		rede_t = 0.0, 0.26)
	foto("t170_rathaus_wahl", Vector3(-0.6, 0.0, -7.2), Vector3(0, 1.6, 0), func():
		main.prog["rathaus"] = {"kap": fk.kapitel.jetzt(), "offen": true, "tag": 0, "st": {}, "bm": "kasi", "erg": {}}
		get_tree().create_timer(0.8).timeout.connect(auf), 0.1)
