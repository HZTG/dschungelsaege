extends "res://bauwesen.gd"
## Runde 224 (Adrian: "Vielleicht ein gui um ihm zu sagen was er machen soll", "Er kann vielleicht so seine eigene kleine Hütte haben. Oder
## seine kleine Baustelle"): Meister Balduin, der Baumeister. Die Hütte mit den Modelltischen ist weg. Auf seinem Platz (Plan "erfinder")
## steht eine Flickenbude mit Werkbank, Hängematte und Plantisch (darauf das Modell von dem, was als Nächstes kommt), davor ein Sägebock
## und sein eigenes Häuschen, das seit Tagen nicht fertig wird. Dort sägt, hämmert und grübelt er, nachts schläft er.
## Wird irgendwo gebaut, rennt er hin und hämmert mit. [E] bei ihm, egal wo er steht, öffnet das Fenster: neu bauen und Stationen ausbauen.
## Bezahlen und Bauen macht wie immer der Gastgeber (baustellen.req_bauen, stationen.req_ausbau).

const TEMPO := 2.3
const RENNT := 5.2
const SICHT := 75.0
const WOHNT := Vector3(-4.9, 0, -7.0)      # vom Lagerfeuer aus, solange seine Bude noch fehlt (neben dem kleinen Zelt, anfang.gd)
const WECHSEL := 22.0
const BUDE_Z := 0.75                       # die Bude steht hinten auf dem Platz, davor ist sein Hof
## Was er auf seinem Platz macht: [Ort, Blickrichtung, was]
const PLAETZE := [[Vector3(-1.55, 0, -0.72), PI, "saege"], [Vector3(0.9, 0, -0.62), PI, "plan"], [Vector3(0.62, 0, -1.5), -PI / 2, "haemmert"], [Vector3(-0.9, 0, 0.85), PI, "bank"]]
const MATTE := Vector3(1.12, 0.0, 1.62)
const SPRUECH := {
	"saege": ["Zweimal gemessen. Trotzdem krumm.", "Die Säge singt heute. Leider falsch.", "Ich säge nur kurz. Seit Dienstag."],
	"plan": ["Auf dem Plan ist es ganz einfach.", "Oben ist da, wo der Fleck ist. Glaube ich.", "Das wird groß. Oder es wird ein Regal."],
	"haemmert": ["Mein eigenes Haus. Morgen ist es fertig. Ganz bestimmt!", "Nicht anlehnen. Bitte nicht anlehnen!", "Für euch baue ich gerade. Für mich eher schief."],
	"kaputt": ["Das war Absicht!", "So ist es viel luftiger.", "Ich wollte sowieso neu anfangen."],
	"bank": ["Wo ist mein Bleistift? Ach, hinterm Ohr.", "Kaffee ist auch ein Werkzeug.", "Wer hat schon wieder den kleinen Hammer?"],
	"feuer": ["Bau mir eine Bude, dann baue ich dir ein Dorf!", "Ein Dorf fängt immer mit einem Zelt an.", "Sag mir, was ich bauen soll. Ich bin bereit!"],
	"baut": ["Hämmer mit, dann sind wir schneller!", "Das hält. Ich habe es gestreichelt.", "Der letzte Nagel ist immer der krumme.", "Nicht hochschauen. Da fällt manchmal was."],
}

var hof: Node3D
var saege: Node3D
var tisch: Node3D
var werk: MeshInstance3D
var hammer: MeshInstance3D
var mini_key := ""
var tut := ""               # was er gerade macht
var da_ist := false         # steht an seinem Platz
var t := 0.0
var spruch_t := 8.0
var acc := 0.0
var baute := {}             # Baustellen, von denen er schon weiß


func _init() -> void:
	PLATZ = AABB(Vector3(-2.6, 0, -2.2), Vector3(5.2, 3.0, 4.3))


func bauen() -> void:
	node = main.stationen.hut
	if node == null:
		return
	hof = Node3D.new()
	hof.name = "BaumeisterBude"
	node.add_child(hof)
	fk.kollision(hof, [[Vector3(4.3, 2.2, 0.2), Vector3(0, 1.1, 1.3 + BUDE_Z)], [Vector3(0.2, 1.3, 2.6), Vector3(-2.05, 0.65, 0.05 + BUDE_Z)], [Vector3(0.2, 1.3, 2.6), Vector3(2.05, 0.65, 0.05 + BUDE_Z)],
		[Vector3(1.9, 1.0, 0.6), Vector3(-0.9, 0.5, 0.95 + BUDE_Z)], [Vector3(1.8, 1.1, 0.5), Vector3(1.1, 0.55, 0.9 + BUDE_Z)], [Vector3(1.5, 1.0, 0.9), Vector3(0.95, 0.5, 0.12)],
		[Vector3(1.9, 1.0, 0.7), Vector3(-1.55, 0.5, -1.45)], [Vector3(1.4, 1.7, 1.25), Vector3(1.72, 0.85, -1.5)]])
	if headless:
		return
	fk.teil(hof, BAU224, "BudeHaus", Vector3(0, 0, BUDE_Z)).visibility_range_end = 130.0
	fk.schild(hof, "BAUMEISTER", Vector3(0, 2.72, BUDE_Z - 1.585), 62, Color(0.3, 0.16, 0.06)).rotation.x = 0.06
	tisch = Node3D.new()
	tisch.position = Vector3(0.95, 0, 0.12)
	hof.add_child(tisch)
	fk.teil(tisch, BAU224, "BudeTisch", Vector3.ZERO)
	var mini := Node3D.new()
	mini.name = "Modell"
	mini.position = Vector3(0.05, 0.92, 0)
	tisch.add_child(mini)
	fk.teil(hof, BAU224, "BudeBock", Vector3(-1.55, 0, -1.45))
	saege = fk.teil(hof, BAU224, "BudeSaege", Vector3(-1.47, 0.9, -1.45))
	werk = fk.teil(hof, BAU224, "BudeWerk0", Vector3(1.72, 0, -1.5), 0.0, 0.72)
	mensch("Bm", 2.95)
	w.n.set_meta("baustelle", true)      # baustellen.gd versteckt ihn nie
	hammer = _hammer(w.arm_r)
	w.n.position = main._flat(main.FIRE_POS) + WOHNT
	main.laufregel.dazu(w.n, 1.5, {"aus": func(): return da_ist})


func _hammer(arm: Node3D) -> MeshInstance3D:
	var h: MeshInstance3D = fk.teil(arm, BAU224, "BmHammer", Vector3(0.02, -0.55, -0.06))
	h.rotation.x = -1.45
	return h


## Zweite Figur für den kurzen Film am Ende (baustellen.zeigen): gleiche Felder wie figuren.gd
func figur(eltern: Node3D, pos: Vector3, ry: float) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	eltern.add_child(n)
	var k := Node3D.new()
	n.add_child(k)
	stueck("Bm", k)
	var f := {"art": "bm", "n": n, "k": k, "kopf": stueck("BmKopf", k), "arm_l": stueck("BmArmL", k), "arm_r": stueck("BmArmR", k), "bein_l": stueck("BmBeinL", k), "bein_r": stueck("BmBeinR", k), "phase": randf() * TAU, "y": 0.0}
	_hammer(f.arm_r)
	return f


# ---------------------------------------------------------------- Wo ist er, was macht er?

func steht_bude() -> bool:
	return main.baustellen.steht("erfinder")


func schlaeft() -> bool:
	return main.day_time > 0.86 or main.day_time < 0.2


## {p: Ort, ry: Blick, was}. Hängt nur an Uhr und Spielstand, also überall gleich
func lage() -> Dictionary:
	var b: Node = main.baustellen
	if fk.richtfest and fk.richtfest.laeuft():
		return {"p": fk.richtfest.chef_ort(), "ry": fk.richtfest.chef_blick(), "was": "richtfest", "k": ""}
	var offen: Array = b.offen().keys()
	if not offen.is_empty():
		var k: String = offen[int(main.day_time * TAG_S / 40.0) % offen.size()]
		var g: Array = b._grund(k)
		var tl: Vector3 = b._tafel_lokal(g)
		var xf: Transform3D = g[0]
		return {"p": xf * Vector3(minf(tl.x + 2.1, g[1] * 0.5 - 0.4), 0, -g[2] * 0.5 - 0.35), "ry": xf.basis.get_euler().y + PI, "was": "baut", "k": k}
	if not steht_bude():
		var o: Vector3 = main._flat(main.FIRE_POS) + WOHNT
		return {"p": o, "ry": atan2(WOHNT.x, WOHNT.z), "was": "feuer", "k": ""}
	var xh: Transform3D = node.global_transform
	if schlaeft():
		return {"p": xh * MATTE, "ry": xh.basis.get_euler().y - PI / 2, "was": "schlaeft", "k": ""}
	var i := int(main.day_time * TAG_S / WECHSEL) % PLAETZE.size()
	return {"p": xh * (PLAETZE[i][0] as Vector3), "ry": xh.basis.get_euler().y + float(PLAETZE[i][1]), "was": PLAETZE[i][2], "k": ""}


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or w.is_empty() or main.local_player == null:
		return
	t += delta
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		_abgleich()
	var l := lage()
	var film: bool = main.baustellen.film_k != ""
	if film and l.was == "baut":
		film = false
	da_ist = _hin(l, delta)
	w.n.visible = not film and not main.anfang.gang.get("film", false) and fk.nah(w.n, SICHT)
	tut = l.was if da_ist else "laeuft"
	if w.n.visible:
		_bewegen(l, delta)
		_reden(l, delta)
	rede_tick(delta)


func _hin(l: Dictionary, delta: float) -> bool:
	if da_ist and main._flat(w.n.position).distance_to(main._flat(l.p)) < 0.2:
		w.n.rotation.y = lerp_angle(w.n.rotation.y, l.ry, minf(1.0, delta * 8.0))
		return true
	if gehen(w, l.p, RENNT if l.was in ["baut", "richtfest"] else TEMPO, delta):
		w.n.position = main._flat(l.p)
		return true
	return false


func _bewegen(l: Dictionary, delta: float) -> void:
	var k: Node3D = w.k
	var liegt: bool = da_ist and l.was == "schlaeft"
	hammer.visible = tut in ["baut", "haemmert", "feuer", "laeuft"]
	saege.position.z = -1.45 + (sin(t * 5.0) * 0.16 if tut == "saege" else 0.0)
	var ziel_k := Vector3(1.38, 0, 0) if liegt else Vector3.ZERO
	k.rotation = k.rotation.lerp(ziel_k, minf(1.0, delta * 6.0))
	k.position = k.position.lerp(Vector3(0, 0.8 + sin(t * 1.2) * 0.02, -1.0) if liegt else Vector3.ZERO, minf(1.0, delta * 6.0))
	w.kopf.rotation = Vector3.ZERO
	match tut:
		"laeuft":
			schritt_t = float(w.get("schritt", 0.0))
			var rennt: bool = l.was in ["baut", "richtfest"]
			FIGUREN.schritt(w.beine, schritt_t, 0.9 if rennt else 0.55)
			w.arm_l.rotation.x = -sin(schritt_t) * 0.8
			w.arm_r.rotation.x = 2.6 if rennt else sin(schritt_t) * 0.6   # mit erhobenem Hammer
			k.position.y = absf(sin(schritt_t)) * 0.07
			return
		"baut", "haemmert":
			var vor := t - delta
			var schwung := sin(t * 7.5)
			w.arm_r.rotation.x = 1.35 + schwung * 0.85
			w.arm_l.rotation.x = 0.7
			k.rotation.x = -0.06 + schwung * 0.05
			if int(vor * 7.5 / TAU) != int(t * 7.5 / TAU) and fk.nah(w.n, 30.0):
				var hp: Vector3 = w.n.global_transform * Vector3(0.25, 1.0, -0.75)
				main.play_sfx("hammer", hp, -17.0 if tut == "baut" else -22.0, randf_range(0.9, 1.2))
				if fk.nah(w.n, 18.0):
					main.chips(hp, Color(0.85, 0.68, 0.42), 3)
		"saege":
			var zug := sin(t * 5.0)
			w.arm_r.rotation.x = 1.0 + zug * 0.35
			w.arm_l.rotation.x = 0.85
			k.rotation.x = -0.1 + zug * 0.05
			if int((t - delta) * 5.0 / TAU) != int(t * 5.0 / TAU) and fk.nah(w.n, 20.0):
				main.chips(hof.global_transform * Vector3(-1.47, 0.85, -1.45), Color(0.95, 0.8, 0.5), 3)
				main.play_sfx("ratter", w.n.position, -24.0, 0.7)
		"plan":
			w.arm_l.rotation.x = 0.9
			w.arm_r.rotation.x = 2.5 + sin(t * 9.0) * 0.12 * float(fmod(t, 6.0) < 2.5)   # kratzt sich am Helm
			w.kopf.rotation = Vector3(0.22, sin(t * 0.8) * 0.3, 0)
		"richtfest":
			var rt: float = fk.richtfest.t
			w.arm_r.rotation.x = 2.7 if rt > fk.richtfest.PROST and rt < fk.richtfest.PROST + 1.4 else (2.0 if rt < fk.richtfest.WURF and rt > fk.richtfest.PROST else 1.1 + sin(t * 2.4) * 0.2)
			w.arm_l.rotation.x = 1.2 + sin(t * 3.1) * 0.5
			if rt > fk.richtfest.WURF:   # er tanzt mit
				w.arm_r.rotation.x = 2.6 + sin(t * 12.0) * 0.3
				k.position.y = absf(sin(t * 6.28)) * 0.2
				k.rotation.z = sin(t * 3.14) * 0.14
		"schlaeft":
			w.arm_l.rotation.x = 0.45 + sin(t * 1.2) * 0.05
			w.arm_r.rotation.x = 0.45 + sin(t * 1.2) * 0.05
			w.kopf.rotation.z = 0.15
		_:
			w.arm_r.rotation.x = 1.0 + sin(t * 2.0) * 0.18
			w.arm_l.rotation.x = 0.1
			w.kopf.rotation.y = sin(t * 0.7) * 0.45
	FIGUREN.schritt(w.beine, 0.0, 0.0)


func _reden(l: Dictionary, delta: float) -> void:
	if redet() or not fk.nah(w.n, 9.0) or main.overlay_kind != "" or not main.tutor.fertig():
		return
	spruch_t -= delta
	if spruch_t > 0.0:
		return
	spruch_t = randf_range(28.0, 50.0)
	if tut == "schlaeft":
		sag(tr("Chrrr... noch ein Brett... chrrr..."))
	elif SPRUECH.has(tut):
		sag(tr((SPRUECH["kaputt"] if tut == "haemmert" and stand_werk() == 4 else SPRUECH[tut]).pick_random()))


## Sein eigenes Häuschen: jeden Tag ein Stück weiter, am fünften Tag fällt es um
func stand_werk() -> int:
	return posmod(tag(), 5)


func _abgleich() -> void:
	var offen: Dictionary = main.baustellen.offen()
	for k in offen:
		if not baute.has(k):
			baute[k] = true
			if t > 3.0 and w.n.visible:
				sag(tr(["Wird gemacht! Aus dem Weg, ich renne!", "Endlich! Mir war schon ganz langweilig.", "Das baue ich dir. Mit Liebe und zu vielen Nägeln."].pick_random()))
	for k in baute.keys():
		if not offen.has(k):
			baute.erase(k)
			if w.n.visible and not offen.is_empty():
				sag(tr("Fertig! Und gleich weiter zur nächsten."))
	if not fk.nah(node, SICHT):
		return
	var m: Mesh = main.glb_mesh(BAU_DATEI, "BudeWerk%d" % stand_werk())
	if werk.mesh != m:
		werk.mesh = m
	_modell()


## Auf dem Plantisch: das Haus, das er gerade baut, sonst die Station, die er empfiehlt
func _modell() -> void:
	var b: Node = main.baustellen
	var k := ""
	for s in b.stellen:
		if b.stellen[s].has("modell"):
			k = s
	if k == "":
		k = "st:" + vorschlag_station()
	if k == mini_key:
		return
	var mini: Node3D = tisch.get_node("Modell")
	if k.begins_with("st:"):
		if k == "st:":
			return
		mini_key = k + str(main.stationen.stufe(k.substr(3)))
		if mini.get_meta("k", "") == mini_key:
			mini_key = k
			return
		mini.set_meta("k", mini_key)
		mini_key = k
		main.stationen.mini_bauen(k.substr(3), mini)
		return
	mini_key = k
	mini.set_meta("k", k)
	for c in mini.get_children():
		c.queue_free()
	var vor: Node3D = b.stellen[k].modell
	for c in vor.get_children():
		if c is MeshInstance3D and c.mesh is ArrayMesh:
			var mi: MeshInstance3D = c.duplicate()
			mini.add_child(mi)
			mi.scale *= 0.6
			mi.position *= 0.6


## Die Station, die am meisten hinterherhinkt
func vorschlag_station() -> String:
	var best := ""
	var s := 9
	for st in main.stationen.KAT_ST:
		if not main.baustellen.zu(st) and main.stationen.stufe(st) < mini(s, main.stationen.MAX_STUFE):
			s = main.stationen.stufe(st)
			best = st
	return best


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if w.is_empty() or not w.n.visible or not fk.nah(w.n, 4.0):
		return []
	return ["bm"] if fk.schaut(w.n.global_position + Vector3(0, 1.1, 0), 3.6, 0.88) else []


func prompt(_tg: Array) -> String:
	return "[E] Baumeister wecken" if tut == "schlaeft" else "[E] Dem Baumeister sagen, was er bauen soll"


func use(_tg: Array) -> void:
	rest_saetze = []
	rede_t = 0.01
	main.play_sfx("holzblock", w.n.position, -8.0)
	fk.oeffnen(self, w.n.global_position)


## Der eine Satz oben im Fenster
func rat() -> String:
	var b: Node = main.baustellen
	var dran: Array = b.dran()
	for k in dran:
		if main.money >= b.preis(k) and not k in b.SPASS:
			return tr("Ich würde das hier zuerst bauen: %s.") % tr(b.titel(k))
	if steht_bude():
		for st in main.stationen.KAT_ST:
			if main.stationen.ausbau_lock(st) == "" and main.money >= main.stationen.ausbau_preis(st) and main.wood_store >= main.stationen.ST_HOLZ[main.stationen.stufe(st) + 1]:
				return tr("Hol dir mehr Sterne! Diese Station ist viel zu klein: %s.") % tr(b.titel("st:" + st))
	if not dran.is_empty():
		return tr("Spar für das hier: %s. Ich spitze schon den Bleistift.") % tr(b.titel(dran[0]))
	return tr("Gerade ist alles gebaut. Ich bin fast ein bisschen traurig.")


func fill() -> void:
	var g: Node = main.guistil
	var body: Node = main.overlay_body
	var b: Node = main.baustellen
	kopf("BAUMEISTER", "Was soll er als Nächstes bauen?")
	g.hinweis(body, rat())
	if not b.offen().is_empty():
		g.leiste(body, "Hier baut er gerade")
		var ra: GridContainer = g.raster(body)
		for k in b.offen():
			var e: Array = b.offen()[k]
			var ka: PanelContainer = g.kachel(ra, _icon(k), g.GOLD, tr(b.titel(k)), "Hämmer dort mit [E] mit, dann geht es schneller.", [], "card_max")
			g.balken(g.spalte(ka), float(e[1]) - float(e[0]), maxf(float(e[1]), 1.0), tr("noch %d s") % ceili(maxf(float(e[0]), 0.0)))
	var dran: Array = b.dran()
	g.leiste(body, "Neu bauen")
	if dran.is_empty():
		g.hinweis(body, "Hier ist gerade nichts zu tun. In der nächsten Zone kommen neue Plätze dazu.")
	else:
		var rn: GridContainer = g.raster(body)
		for k in dran:
			g.kachel(rn, _icon(k), g.GOLD, tr(b.titel(k)), tr(str(b.BAU[k][4])), [["Bauen", true, func(): b.req_bauen.rpc_id(1, k, true), b.preis(k)]])
	g.leiste(body, "Stationen größer machen")
	if not steht_bude():
		g.hinweis(body, "Dafür braucht er seine Werkbank. Bau ihm erst seine Bude! An der Station selbst geht es mit [E] auch.")
		return
	var rs: GridContainer = g.raster(body)
	for st in main.stationen.KAT_ST:
		if not b.zu(st):
			main.stationen.kachel(rs, st)


func _icon(k: String) -> String:
	var st := k.trim_prefix("st:")
	return preload("res://campmitte.gd").BILD.get(st if k.begins_with("st:") else main.baustellen.BAU[k][3][0], "st_erfinder")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for k in main.baustellen.BAU:
		if main.icon_tex(_icon(k)) == null:
			f.append("bauchef bild %s" % k)
	var war := [main.baustellen.alle, main.prog.get("gebaut"), main.prog.get("baustelle"), main.money, main.local_player.global_position, main.day_time]
	main.baustellen.alle = false
	main.prog["gebaut"] = {}
	main.prog["baustelle"] = {}
	if lage().was != "feuer" or (lage().p as Vector3).distance_to(main._flat(main.FIRE_POS)) > 12.0:
		f.append("bauchef wohnt nicht am Feuer")
	main.local_player.global_position = LP.MITTE + Vector3(3, 0.5, 0)
	main.money = 1.0e9
	var k0: String = main.baustellen.dran()[0]
	main.baustellen.req_bauen("altar", true)   # noch lange nicht dran
	main.baustellen.req_bauen(k0, true)
	if main.baustellen.offen().keys() != [k0] or lage().was != "baut" or lage().k != k0:
		f.append("bauchef Auftrag %s" % [main.baustellen.offen().keys()])
	main.prog["baustelle"] = {}
	main.prog["gebaut"] = {"erfinder": true}
	main.day_time = 0.95
	if lage().was != "schlaeft":
		f.append("bauchef schläft nicht")
	main.day_time = 0.4
	if not lage().was in ["saege", "plan", "haemmert", "bank"] or (lage().p as Vector3).distance_to(node.global_position) > 3.0:
		f.append("bauchef arbeitet nicht %s" % [lage()])
	for a in ["schmiede", "teich", "rad", "hafen"]:   # der Weg endet immer am Ziel und springt nicht quer durchs Dorf
		var s: Array = strecke(node.global_position, LP.ort(a))
		if (s[-1] as Vector3).distance_to(LP.ort(a)) > 0.1 or s.size() > 40:
			f.append("bauchef Weg nach %s %s" % [a, s])
	main.baustellen.alle = war[0]
	for i in [[1, "gebaut"], [2, "baustelle"]]:
		if war[i[0]] == null:
			main.prog.erase(i[1])
		else:
			main.prog[i[1]] = war[i[0]]
	main.money = war[3]
	main.local_player.global_position = war[4]
	main.day_time = war[5]
	return f


func posen() -> void:
	var hin := func(i: int):
		main.day_time = (floorf(0.4 * TAG_S / WECHSEL / PLAETZE.size()) * PLAETZE.size() + i + 0.2) * WECHSEL / TAG_S
		w.n.position = main._flat(lage().p)
		acc = 0.0
	main.shot_posen.append(["bm_bude", func():
		hin.call(0)
		main._pose(node.global_transform * Vector3(1.0, 0.1, -7.2), node.global_transform * Vector3(0, 1.3, 0), 0.0)
		await get_tree().create_timer(1.5).timeout])
	for i in 4:
		main.shot_posen.append(["bm_macht%d" % i, func():
			hin.call(i)
			var o: Vector3 = PLAETZE[i][0]
			main._pose(node.global_transform * Vector3(o.x + (1.6 if o.x < 0.5 else -2.4), 0.1, -4.3), node.global_transform * (o + Vector3(0, 1.1, 0)), 0.0)
			await get_tree().create_timer(1.2).timeout])
	main.shot_posen.append(["bm_schlaeft", func():
		main.day_time = 0.93
		w.n.position = main._flat(lage().p)
		main._pose(node.global_transform * Vector3(0.0, 0.1, -0.6), node.global_transform * (MATTE + Vector3(0, 0.9, 0)), 0.0)
		await get_tree().create_timer(2.0).timeout])
	for i in 5:
		main.shot_posen.append(["bm_werk%d" % i, func():
			hin.call(2)
			main._pose(node.global_transform * Vector3(0.2, 0.1, -5.0), node.global_transform * Vector3(1.6, 0.8, -1.5), 0.0)
			await get_tree().create_timer(0.8).timeout
			acc = 6.0
			werk.mesh = main.glb_mesh(BAU_DATEI, "BudeWerk%d" % i)
			await get_tree().create_timer(0.3).timeout])
	main.shot_posen.append(["bm_rennt", func():
		main.day_time = 0.4
		main.baustellen.beginnen("st:schmiede", 90.0, "Adrian")
		await get_tree().create_timer(1.6).timeout
		main._pose(w.n.position + w.n.basis * Vector3(3.0, 0.1, -3.6), w.n.position + Vector3(0, 1.2, 0), 0.0)
		await get_tree().create_timer(0.25).timeout])
	main.shot_posen.append(["bm_baustelle", func():
		await get_tree().create_timer(2.0).timeout
		w.n.position = main._flat(lage().p)
		await get_tree().create_timer(0.6).timeout
		main._pose(w.n.global_transform * Vector3(-3.4, 0.1, 5.5), w.n.position + Vector3(0, 1.4, 0), 0.0)
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["bm_fenster", func():
		main.money = 1.0e7
		main.wood_store = 500
		await fk.zeig_fenster(self, w.n.global_position)])
