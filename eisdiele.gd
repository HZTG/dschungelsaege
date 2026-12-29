extends "res://ort7.gd"
## Eisdiele, ab Zone 2: Pinguin Frosti verkauft Eis mit Harz, Moos und Affe. Bis zu drei Kugeln auf eine Waffel, jede wirkt ein bisschen anders.
## Die Waffel wächst auf der Theke, während man auswählt. Danach hält man sie wirklich in der Hand, alle sehen sie, und beim Schlecken wird sie kleiner.
## Jeden Camp-Tag gibt es eine Sorte des Tages mit einer kleinen Nebenwirkung für 45 Sekunden (Wölkchen, Gackern, Niesen ...).
## Wer alles probiert hat, ist Eis-Kenner und zahlt nie wieder. Host: prog.eis = {Name: [Schlüssel der probierten Sorten]}

const GL := "res://models/leute215.glb"
const TIER := preload("res://tierfigur.gd")
const PREIS := 0.6            # Stämme je Kugel
const ESS_S := 40.0
const GAG_S := 45.0
## Schlüssel: [Name, Bild, Farbe, wirkt, Sekunden, Text]
const SORTEN := {
	"harz": ["Harz", "item_harz", Color(0.95, 0.6, 0.14), "griff", 240.0, "Deine Hände kleben an der Axt. Du hackst stärker."],
	"moos": ["Moos", "ur_blatt", Color(0.42, 0.68, 0.25), "hopser", 180.0, "Weich und federnd. Du springst höher."],
	"affe": ["Affe", "affe", Color(0.62, 0.4, 0.24), "monkey", 180.0, "Schmeckt nach Banane und nach Fell. Affen halten dich für einen von ihnen."],
	"gluh": ["Glühwürmchen", "item_glaterne", Color(0.85, 1.0, 0.4), "leucht", 240.0, "Kitzelt im Bauch. Du leuchtest im Dunkeln."],
	"kokos": ["Kokos", "item_kokos", Color(0.98, 0.95, 0.88), "speed", 90.0, "Du läufst schneller. Vor allem dem nächsten Eis entgegen."],
	"kiesel": ["Kiesel und Melone", "item_melone", Color(0.55, 0.6, 0.62), "power", 60.0, "Es knirscht. Danach haust du doppelt so stark zu."],
}
## Sorte des Tages, reihum
const TAGES := {
	"wolke": ["Regenwolke", "wetter_regen", Color(0.6, 0.72, 0.88), "Bekommst du eine eigene kleine Wolke? Vielleicht."],
	"huhn": ["Huhn, aber ohne Huhn", "rh_huhn", Color(1.0, 0.92, 0.7), "Garantiert ohne Huhn. Du gackerst nur ein wenig."],
	"montag": ["Montag", "u_zeit", Color(0.62, 0.62, 0.68), "Schmeckt nach Aufstehen. Nebenwirkung: Gähnen."],
	"pfeffer": ["Pfeffer und Pusteblume", "wetter_wind", Color(0.98, 0.98, 0.94), "Bitte beim Niesen festhalten. Man hebt ab."],
	"geheim": ["Geheim", "st_geheim", Color(0.72, 0.4, 0.85), "Frosti verrät nicht, was darin ist. Er weiß es selbst nicht."],
}
const SPRUECHE := ["Endlich Arbeit, bei der ich nicht schmelze.", "Mir ist warm. Mir ist immer warm. Warum bin ich hier?", "Bitte nicht atmen! Das Eis merkt das.", "Früher hatte ich eine Scholle. Jetzt habe ich eine Theke.", "Die Affen-Sorte ist ohne Affen. Fips hat nur umgerührt."]
const GEHEIM := ["Es war Fisch. Es ist immer Fisch.", "Es war Spinat! Du hast freiwillig Spinat gegessen!", "Es war Luft. Sehr gute Luft."]

var kugeln: Array = []       # meine Auswahl im Fenster
var vorschau: Node3D
var frosti: Node3D
var eis := {}                # Spieler -> {n, k: [Kugeln], t}
var gags := {}               # Spieler -> {art, t, takt, n}
var takt_t := 5.0


func _init() -> void:
	ab = 2
	titel = "Eisdiele"
	neu_text = "Pinguin Frosti hat Harz, Moos und Affe. Als Eis!"
	icon = "torte"
	PLATZ = AABB(Vector3(-1.25, 0.1, -0.78), Vector3(2.5, 2.7, 2.0))


func tag() -> int:
	return int(main.draussen.klima.tage())


func tages() -> String:
	return TAGES.keys()[posmod(tag(), TAGES.size())]


func probiert(wer: String) -> Array:
	return main.prog.get("eis", {}).get(wer, [])


func kenner(wer: String) -> bool:
	return probiert(wer).size() >= SORTEN.size() + TAGES.size()


func _ort() -> void:
	teil("EisWagen", Vector3.ZERO, 0.0, null, GL)
	var kiste_: MeshInstance3D = fk.kiste(node, Vector3(0.7, 0.62, 0.42), Vector3(0, 0.31, 0.98), Color(0.55, 0.36, 0.2))
	kiste_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frosti = Node3D.new()
	frosti.position = Vector3(0, 0.62, 0.94)
	node.add_child(frosti)
	if not headless:
		TIER.neu(main, "pingu", frosti)
	figur = {"n": frosti, "k": frosti, "blase": fk.blase(node, 3.05)}
	fk.kollision(node, [[Vector3(2.3, 1.3, 1.1), Vector3(0, 0.65, 0)], [Vector3(0.8, 1.3, 0.5), Vector3(0, 0.65, 0.95)]])
	schild("EISDIELE", Vector3(0, 1.02, -0.53), 30, Color(0.62, 0.22, 0.36))
	vorschau = Node3D.new()
	vorschau.position = Vector3(0.55, 1.4, -0.42)
	node.add_child(vorschau)


## Waffel mit Kugeln. klein = Größe
func _waffel(eltern: Node3D, sorten: Array) -> Array:
	teil("EisTuete", Vector3.ZERO, 0.0, eltern, GL)
	var out := []
	for i in sorten.size():
		var k := teil("EisKugel", Vector3(0, 0.105 + i * 0.105, 0), i * 1.3, eltern, GL)
		k.material_override = fk.mat(farbe(sorten[i]))
		out.append(k)
	return out


func farbe(s: String) -> Color:
	return SORTEN[s][2] if SORTEN.has(s) else TAGES[s][2]


func _nah(delta: float) -> void:
	var t := t()
	var lp = main.local_player
	var p: Node3D = frosti.get_child(0) if frosti.get_child_count() > 0 else null
	if p:
		p.bewegen(delta, 0.0, "freude" if ruf > 0.0 else "")
		var zu: Vector3 = node.to_local(lp.global_position)
		frosti.rotation.y = lerp_angle(frosti.rotation.y, clampf(atan2(-zu.x, -(zu.z - 0.94)), -0.9, 0.9) if fk.nah(node, 12.0) else 0.0, minf(1.0, delta * 3.0))
	vorschau.rotation.y = t * 0.8
	vorschau.visible = fk.ort_auf == self and main.overlay_kind == "ort7"
	takt_t -= delta
	if takt_t < 0.0:
		takt_t = randf_range(14.0, 24.0)
		if ruf <= 0.0 and fk.nah(node, 9.0):
			sagen(tr(SPRUECHE.pick_random()), 4.5)


# ---------------------------------------------------------------- Fenster

func target(_pos: Vector3) -> Array:
	return ["eis"] if node and fk.schaut(welt(Vector3(0, 1.3, -0.3)), 4.0, 0.8) else []


func prompt(_t: Array) -> String:
	return "[E] Eis aussuchen"


func use(_t: Array) -> void:
	kugeln = []
	_zeigen()
	auf()
	sagen(tr("Was darf es sein? Harz? Moos? Affe?"), 4.0)


func _zeigen() -> void:
	for c in vorschau.get_children():
		c.queue_free()
	if not headless:
		_waffel(vorschau, kugeln)


func fuellen() -> void:
	var frei_ := kenner(fk.ich())
	kopf("EISDIELE", icon, "Such dir bis zu drei Kugeln aus. Deine Waffel steht auf der Theke.")
	var g: Node = main.guistil
	if fk.wintertal.offen():   # Runde 217
		g.kachel(main.overlay_body, "sz_wintertal", Color(0.6, 0.85, 1.0), "Frostis Hintertür", "Dahinter liegt das Wintertal: Bob, Eishockey, Iglu, und immer Schnee.", [["Hindurch!", true, func():
			main.open_overlay("")
			fk.wintertal.rein()]])
	var preis: float = 0.0 if frei_ else fk.preis(PREIS) * kugeln.size()
	var oben: Array = [["Alles weg", not kugeln.is_empty(), _leeren], ["Nehmen!", not kugeln.is_empty(), _bestellen] + ([] if frei_ else [preis])]
	g.kachel(main.overlay_body, icon, Color(1.0, 0.62, 0.77), tr("%d von 3 Kugeln") % kugeln.size(), tr("Für Eis-Kenner kostet es nichts mehr.") if frei_ else tr("Probiert: %d von %d Sorten") % [probiert(fk.ich()).size(), SORTEN.size() + TAGES.size()], oben)
	var ra: GridContainer = g.raster(main.overlay_body)
	var ta: String = tages()
	g.kachel(ra, TAGES[ta][1], g.GOLD, tr("Heute: %s") % tr(TAGES[ta][0]), TAGES[ta][3], [["Eine Kugel", kugeln.size() < 3 and not ta in kugeln, _dazu.bind(ta)]])
	for s in SORTEN:
		var d: Array = SORTEN[s]
		g.kachel(ra, d[1], d[2], d[0], d[5], [["Eine Kugel", kugeln.size() < 3, _dazu.bind(s)]])


func _leeren() -> void:
	kugeln = []
	_zeigen()
	main._fill_overlay()


func _dazu(s: String) -> void:
	if kugeln.size() < 3:
		kugeln.append(s)
		_zeigen()
		main.play_sfx("slap", welt(vorschau.position), -10.0, 1.4 + kugeln.size() * 0.15)
		main._fill_overlay()


func _bestellen() -> void:
	req_eis.rpc_id(1, kugeln)
	main.open_overlay("")


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_eis(liste: Array) -> void:
	var id: int = main._sender()
	if not host() or not da(id) or liste.is_empty() or liste.size() > 3 or not liste.all(func(s): return s is String and (SORTEN.has(s) or s == tages())):
		return
	if eis.has(id):
		main._tell(id, "Iss erst einmal das Eis in deiner Hand. Es schaut schon ganz traurig.")
		return
	var wer: String = main._pname(id)
	var preis: float = 0.0 if kenner(wer) else fk.preis(PREIS) * liste.size()
	if main.money < preis:
		main._tell(id, "Dafür reicht euer Geld gerade nicht.")
		return
	main.money -= preis
	var war := kenner(wer)
	var d: Array = daten("eis").get_or_add(wer, [])
	for s in liste:
		if SORTEN.has(s):
			fk.buff(id, SORTEN[s][3], float(SORTEN[s][4]))
		if not s in d:
			d.append(s)
	main.sync_prog.rpc(main.prog)
	eis_fx.rpc(id, liste)
	if kenner(wer) and not war:
		main._send_team(0, tr("%s hat jede Eissorte probiert und ist jetzt Eis-Kenner! Frosti verlangt nie wieder Geld.") % wer)


func host() -> bool:
	return multiplayer.multiplayer_peer != null and multiplayer.is_server()


@rpc("authority", "call_local", "reliable")
func eis_fx(id: int, liste: Array) -> void:
	_weg(id)
	eis[id] = {"n": null, "k": [], "t": 0.0, "leck": 2.0, "s": liste}
	for s in liste:
		if TAGES.has(s) or s == "affe":
			gags[id] = {"art": s, "t": 0.0, "takt": 3.0, "n": null}
	var p: Node3D = main._player(id)
	if headless or p == null:
		return
	var n := Node3D.new()
	var vorn: bool = p == main.local_player and p.first_person
	(p.cam if vorn else p.arm_r).add_child(n)
	n.position = Vector3(0.3, -0.3, -0.72) if vorn else Vector3(0, -0.5, -0.14)
	if not vorn:
		n.rotation.x = -0.5
		n.scale = Vector3.ONE * 1.5
	eis[id].n = n
	eis[id].k = _waffel(n, liste)
	main.play_sfx("klingel", welt(Vector3(0, 1.2, 0)), -10.0, 1.3)
	if node:
		sagen(tr(["Bitte sehr! Schnell essen, sonst ist es Suppe.", "Eine Waffel für %s. Mit Liebe. Und Moos vielleicht.", "Guten Appetit! Die Waffel ist auch essbar. Meistens."].pick_random()).replace("%s", main._pname(id)), 4.5)
	if id == main._my_id():
		for s in liste:
			main.notify_local(tr(SORTEN[s][5]) if SORTEN.has(s) else tr(GEHEIM.pick_random()) if s == "geheim" else tr(TAGES[s][3]))


func _weg(id: int) -> void:
	if eis.has(id) and eis[id].n != null and is_instance_valid(eis[id].n):
		eis[id].n.queue_free()
	eis.erase(id)


# ---------------------------------------------------------------- Schlecken und Nebenwirkungen (alle Rechner)

func _takt(delta: float) -> void:
	for id in eis.keys():
		var e: Dictionary = eis[id]
		e.t += delta
		var p: Node3D = main._player(id)
		if e.t > ESS_S or p == null:
			_weg(id)
			continue
		if headless or e.n == null or not is_instance_valid(e.n):
			continue
		e.leck -= delta
		if e.leck <= 0.0:
			e.leck = 4.5
			p.set_meta("eat_t", 0.9)
			if p == main.local_player:
				main.play_sfx("schluck", null, -14.0, 1.5)
		var n: int = e.k.size()
		for i in n:   # die oberste zuerst
			var bis: float = ESS_S * float(n - i) / n
			e.k[i].scale = Vector3.ONE * clampf((bis - e.t) / (ESS_S / n), 0.02, 1.0)
	for id in gags.keys():
		_gag(id, gags[id], delta)


func _gag(id: int, g: Dictionary, delta: float) -> void:
	g.t += delta
	g.takt -= delta
	var p: Node3D = main._player(id)
	if g.t > GAG_S or p == null:
		if g.n != null and is_instance_valid(g.n):
			g.n.queue_free()
		gags.erase(id)
		return
	if headless or not fk.nah(p, 40.0):
		return
	var kopf_: Vector3 = p.global_position + Vector3(0, 0.1 if g.art == "wolke" else 2.4, 0)  # die Wolke klebt unter den Füßen
	if g.art == "wolke":
		if g.n == null:
			g.n = Node3D.new()
			main.add_child(g.n)
			fk.teil(g.n, "camp213", "MarWolke", Vector3.ZERO, 0.0, 1.4)
			g.n.position = kopf_
		g.n.position = g.n.position.lerp(kopf_ + Vector3(0, sin(t() * 2.0) * 0.04, 0), minf(1.0, delta * 14.0))
	if g.takt > 0.0:
		return
	g.takt = randf_range(4.0, 6.5)
	match g.art:
		"wolke":
			main.chips(kopf_, Color(0.55, 0.75, 1.0), 8)
			main.play_sfx("z_tropf", kopf_, -8.0)
		"huhn":
			main.play_sfx("huhn", kopf_, -4.0, 1.3)
			main.float_text(kopf_, tr("Gack!"), Color(1, 0.95, 0.75), 60)
		"montag":
			main.play_sfx("st_gaehn", kopf_, -8.0)
			main.float_text(kopf_, tr("Uaaah ... ist schon Freitag?"), Color(0.8, 0.85, 1.0), 46)
		"affe":
			main.play_sfx("br_affe", kopf_, -6.0)
			main.float_text(kopf_, tr("Uh uh ah ah!"), Color(1.0, 0.85, 0.5), 56)
		"pfeffer":
			main.play_sfx("pusten", kopf_, -2.0, 1.5)
			main.float_text(kopf_, tr("Hatschi!"), Color(1, 1, 1), 60)
			main.chips(p.global_position + Vector3(0, 1.6, 0), Color(1, 1, 1), 8)
			if p == main.local_player and p.is_on_floor():
				p.velocity.y = 6.5
		"geheim":
			main.chips(kopf_, Color.from_hsv(randf(), 0.6, 1.0), 6)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt: Dictionary = main.prog.get("eis", {}).duplicate(true)
	var bu: Dictionary = main.buffs.get(1, {}).duplicate()
	var geld: float = main.money
	var p: Node3D = main.local_player
	var wo: Vector3 = p.global_position
	p.global_position = node.global_position + Vector3(0, 0.2, 0) + node.global_basis * Vector3(0, 0, -2.0)
	main.prog["eis"] = {}
	main.money = maxf(geld, fk.preis(50.0))
	var vor: float = main.money
	req_eis(["harz", "moos", "gibtesnicht"])
	if eis.has(1):
		f.append("eisdiele nimmt falsche Sorte")
	req_eis(["harz", "moos", "affe"])
	if not eis.has(1) or not main._srv_buff(1, "griff") or not main._srv_buff(1, "hopser") or absf(vor - main.money - fk.preis(PREIS) * 3.0) > 1.0:
		f.append("eisdiele verkauf")
	req_eis([tages()])
	if probiert(main._pname(1)).size() != 3:
		f.append("eisdiele zwei auf einmal")
	_weg(1)
	main.prog["eis"] = {main._pname(1): SORTEN.keys() + TAGES.keys()}
	vor = main.money
	req_eis([tages()])
	if main.money != vor or gags.get(1, {}).get("art", "") != tages():
		f.append("eisdiele kenner")
	_weg(1)
	gags = {}
	for s in SORTEN.values() + TAGES.values():
		if not ResourceLoader.exists("res://icons/%s.png" % s[1]):
			f.append("eisdiele bild %s" % s[1])
	p.global_position = wo
	main.prog["eis"] = alt
	main.buffs[1] = bu
	main.money = geld
	return f


func posen() -> void:
	if node == null:
		errichten(false)
	pose("eisdiele", Vector3(-1.4, 0.2, -4.0), Vector3(0, 1.4, 0), 0.0, func(): main.day_time = 0.45)
	main.shot_posen.append(["eisdiele_fenster", func():
		main._pose(welt(Vector3(-0.3, 0.2, -3.4)), welt(Vector3(0, 1.4, 0)), 0.0)
		kugeln = ["harz", "moos", "affe"]
		_zeigen()
		auf()
		main.overlay_layer.visible = true
		main.overlay.visible = true
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["eisdiele_hand", func():
		main._pose(welt(Vector3(-0.6, 0.2, -3.4)), welt(Vector3(0, 1.4, 0)), 0.0)
		await get_tree().create_timer(0.4).timeout
		eis_fx(1, ["harz", "moos", "wolke"])
		await get_tree().create_timer(2.0).timeout])
