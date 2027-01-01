extends "res://zielmodul.gd"
## Update 224: Hinter jedem Auftrag der Schreinerei steckt jemand mit einem Grund. Den sagt der Kunde, wenn man zu ihm kommt (kunden.gd), und er
## steht auf der Auftragskarte. Ist der Auftrag fertig, steht das Ding am nächsten Camp-Tag irgendwo im Dorf an der Straße, und jemand benutzt es.
## Jeder Kunde hat einen festen Platz mit seinem letzten Ding. Nur zum Ansehen, es gibt nichts extra.
## Daten: main.prog.auftragwelt {Kunde: {i: Ding, das steht, n: Ding, das morgen kommt, t: Camp-Tag der Lieferung, x, z, r}}. Nur der Host schreibt.

const FIGUREN := preload("res://figuren.gd")
const PERSON := preload("res://person224.gd")
const RAUCH := preload("res://rauch.gd")
const SICHT := 75.0
const ABSTAND := 11.0
const FLAMME := Color(1.0, 0.55, 0.15)
const WASSER := Color(0.25, 0.55, 0.75)

## Kunde_Ding -> [Grund, was später davor gesagt wird]
const GESCHICHTEN := {
	"0_stuhl": ["Auf meinem Stuhl brütet die Henne. Ich stehe seit Montag.", "Gack! Der hier ist auch besetzt."],
	"0_tisch": ["Am Sonntag kommen alle Enkel. Ich hab nur ein Bügelbrett.", "Oma sagt, ich darf ein Stück. Das hier ist mein viertes."],
	"0_pferd": ["Mein Enkel reitet immer auf dem Hund. Der Hund will nicht mehr.", "Hüa! Schneller! Gleich sind wir am Meer!"],
	"0_haengematte": ["Ich will einmal liegen, ohne dass einer Oma ruft.", "Quak. Ich war zuerst da."],
	"1_boot": ["In meinem Boot ist ein Loch. Da wohnt jetzt ein Fisch.", "Nak! Volle Kraft voraus!"],
	"1_kohle": ["Mein Dampfer fährt gerade mit alten Socken. Das riecht man.", "Der Fisch ist gleich fertig. Oder schon lange."],
	"1_leiter": ["Mein Matrose sitzt oben im Ausguck. Seit drei Tagen.", "Land in Sicht! Nein. Doch nur ein Zaun."],
	"1_fass": ["Mein Papagei badet immer in meiner Suppe. Er braucht was Eigenes.", "Krah! Tür zu, ich bade!"],
	"2_thron": ["Mein Frosch ist ein Prinz. Der kann nicht auf dem Boden sitzen.", "Quak. Ihr dürft euch verbeugen."],
	"2_schrank": ["Ich habe vierzig Hüte und nur einen Kopf.", "Keine Sorge. Das hält. Bestimmt."],
	"2_tisch": ["Mein Kartenhaus fällt immer um. Der Tisch ist schuld.", "Nicht niesen ... nicht niesen ... Ha ... haaa ..."],
	"3_stuhl": ["Einer aus meiner Klasse sitzt auf dem Papierkorb. Er findet das gut.", "Ich kippel gar nicht. Der Stuhl kippelt."],
	"3_tisch": ["Die Kinder malen mir alles auf den Boden. Bis raus in den Flur.", "Das ist Frau Agathe. Nein, das andere ist der Drache."],
	"3_holzkiste": ["Ich sammle Spickzettel. Meine Schublade geht nicht mehr zu.", "Der ist von mir. Der auch. Und der auch."],
	"4_pferd": ["Mein echtes Pferd hat gekündigt. Ihm war das zu albern.", "Uh uh! Guckt mal, freihändig!"],
	"4_boot": ["Wir spielen Piraten. Nur der Kapitän wird immer seekrank.", "Uh ... mir ist schlecht. Und wir stehen noch."],
	"4_kohle": ["Mein Feuerspucker hat gerade nur Schluckauf.", "Heiß! Heiß! Heiß! Heiß!"],
	"4_glaterne": ["Unser Scheinwerfer ist ein einziges Glühwürmchen. Es ist müde.", "Licht auf mich! Mehr! Noch mehr!"],
	"4_leiter": ["Unsere Hochseilnummer geht gerade nur bis zum Knie.", "Tadaa! Und wie komme ich jetzt runter?"],
	"5_kohle": ["Meine Glut ist so schwach, ich puste schon seit gestern.", "Gack. Hier ist es schön warm. Bisschen zu warm."],
	"5_schrank": ["Mein Werkzeug liegt bei mir im Bett. Der Amboss schnarcht.", "Gack. Das Werkzeug ist drin. Ich bin oben."],
	"5_stuhl": ["Ich will einmal im Sitzen hämmern.", "Ich teste den nur. Seit zwei Stunden."],
	"5_holzkiste": ["Meine Nägel wohnen in meinem Stiefel. Das merke ich jeden Morgen.", "Quak. Keine Nägel hier. Ich hab gesucht."],
}

var szenen := {}             # Kunde -> {key, n, blase, sag_t, wart, d: Ding, art, t, figur ...}
var acc := 0.0
var geprueft := false
var t0 := 0.0


func offen() -> bool:
	return not main.baustellen.zu("schreinerei")


static func grund(k: int, ding: String) -> String:
	return str(GESCHICHTEN.get("%d_%s" % [k, ding], ["", ""])[0])


func welt() -> Dictionary:
	var d = main.prog.get("auftragwelt", {})
	return d if d is Dictionary else {}


# ---------------------------------------------------------------- Host

## main.req_deliver ruft das, wenn ein Auftrag fertig ist (sync_prog kommt dort gleich danach)
func fertig(k: int, ding: String) -> void:
	if not GESCHICHTEN.has("%d_%s" % [k, ding]):
		return
	var d := daten("auftragwelt")
	var e: Dictionary = d.get(str(k), {"i": "", "x": 0.0, "z": 0.0, "r": 0.0})
	e["n"] = ding
	e["t"] = main.draussen.klima.tage()
	d[str(k)] = e


func _host() -> void:
	var tag: int = main.draussen.klima.tage()
	var neu := ""
	for s in welt():
		var e: Dictionary = welt()[s]
		if not geprueft and str(e.get("i", "")) != "" and not main.lplan.gruen(_ort(e)):
			if not _platz(e):   # Das Dorf wurde umgebaut: neuer Platz
				continue
			neu = " "
		if str(e.get("n", "")) == "" or int(e.get("t", tag)) >= tag:
			continue
		if str(e.get("i", "")) == "" and not _platz(e):
			continue
		e["i"] = e.n
		e["n"] = ""
		neu = s
	geprueft = true
	if neu == " ":
		main.sync_prog.rpc(main.prog)
	elif neu != "":
		main._send_team(0, "Im Dorf steht jetzt etwas aus eurem Holz. Es war für %s." % main.KUNDEN[int(neu)].n)
		main.sync_prog.rpc(main.prog)


## Freie Wiese an einer Straße, nicht neben einer anderen Geschichte
func _platz(e: Dictionary) -> bool:
	for i in 12:
		var p: Vector3 = fk.tagesding.platz_suchen()
		if p == Vector3.INF:
			return false
		if welt().values().any(func(a): return a != e and str(a.get("i", "")) != "" and _ort(a).distance_to(p) < ABSTAND):
			continue
		e["x"] = snappedf(p.x, 0.01)
		e["z"] = snappedf(p.z, 0.01)
		e["r"] = snappedf(fk.tagesding._zur_strasse(p), 0.01)
		return true
	return false


func _ort(e: Dictionary) -> Vector3:
	return Vector3(float(e.get("x", 0.0)), 0, float(e.get("z", 0.0)))


## Kein Gras durch die Sachen (funktionen.frei_halten)
func frei(p: Vector3) -> bool:
	return szenen.values().any(func(s): return Vector2(p.x - s.n.position.x, p.z - s.n.position.z).length() < 1.5)


# ---------------------------------------------------------------- Bild

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		return
	t0 += delta
	acc += delta
	if acc > 1.0:
		acc = 0.0
		if host() and t0 > 10.0:
			_host()
		if not headless:
			_abgleich()
	if headless or main.local_player == null:
		return
	for k in szenen:
		var s: Dictionary = szenen[k]
		if s.n.visible and fk.nah(s.n, 45.0):
			_bewegen(s, delta)


func _abgleich() -> void:
	for k in main.KUNDEN.size():
		var e: Dictionary = welt().get(str(k), {})
		var ding := str(e.get("i", ""))
		var soll := "%d_%s %s %s" % [k, ding, e.get("x"), e.get("z")] if GESCHICHTEN.has("%d_%s" % [k, ding]) else ""
		if szenen.has(k) and szenen[k].key != soll:
			szenen[k].n.queue_free()
			szenen.erase(k)
		if soll != "" and not szenen.has(k):
			_bauen(k, ding, e, soll)
		if szenen.has(k):
			szenen[k].n.visible = fk.nah(szenen[k].n, SICHT)


func _ding(s: Dictionary, name_: String, gr: float, pos := Vector3.ZERO) -> Node3D:
	return fk.teil(s.d, "kunden", "M_" + name_, pos, 0.0, gr)


func _mensch(s: Dictionary, nm: String, eltern: Node3D, pos: Vector3, ry := 0.0) -> void:
	var p: Node = PERSON.new()
	p.aufstellen(self, nm, eltern, pos, ry)
	s["p"] = p
	s.n.tree_exiting.connect(p.queue_free)


## Sitzt auf einer Fläche in Höhe y. breit = rittlings
func _sitzt(s: Dictionary, nm: String, eltern: Node3D, pos: Vector3, ry := 0.0, breit := false) -> void:
	_mensch(s, nm, eltern, pos - Vector3(0, 0.33 if nm == "Mia" else 0.35, 0), ry)
	for i in 2:
		var b: Node3D = s.p.w.beine[i]
		b.rotation = Vector3(0.5, 0, [-0.75, 0.75][i]) if breit else Vector3(1.35, 0, 0)


func _affe(s: Dictionary, eltern: Node3D, pos: Vector3, ry := 0.0, sitzt := false) -> void:
	s["f"] = FIGUREN.bauen(main, eltern, "affe", pos - Vector3(0, 0.47 if sitzt else 0.0, 0), ry)
	if sitzt:
		s.f.bein_l.rotation = Vector3(0.9, 0, -0.6)
		s.f.bein_r.rotation = Vector3(0.9, 0, 0.6)


func _tier(s: Dictionary, glb: String, nm: String, eltern: Node3D, pos: Vector3, ry := 0.0, gr := 1.0) -> Node3D:
	var m: Node3D = fk.teil(eltern, glb, nm, pos, ry, gr)
	if nm.begins_with("Huhn"):
		s["kopf"] = fk.teil(m, glb, nm + "Kopf", main.glb_pos("res://models/campdeko.glb", nm + "Kopf"))
	s["tier"] = m
	s["tier_y"] = pos.y
	return m


func _bauen(k: int, ding: String, e: Dictionary, key: String) -> void:
	var n := Node3D.new()
	n.name = "Auftragswelt%d" % k
	main.add_child(n)
	n.position = _ort(e)
	n.rotation.y = float(e.get("r", 0.0))
	var d := Node3D.new()   # bewegt sich als Ganzes: Ding und wer darauf sitzt
	n.add_child(d)
	var s := {"key": key, "art": "%d_%s" % [k, ding], "n": n, "d": d, "sag_t": 0.0, "wart": 0.5, "t": randf() * 10.0, "teile": []}
	var hoch := 1.9
	match s.art:
		"0_stuhl":
			_ding(s, "stuhl", 1.1)
			_tier(s, "campdeko", "HuhnWeiss", d, Vector3(0, 0.5, -0.02), 0.3, 1.25)
			hoch = 1.75
		"0_tisch":
			_ding(s, "tisch", 1.1)
			fk.teil(d, "leben224", "Torte", Vector3(0.1, 0.83, -0.05), 0.4, 1.3)
			_mensch(s, "Mia", n, Vector3(-0.05, 0, 0.62))
			hoch = 2.2
		"0_pferd":
			_ding(s, "pferd", 1.3, Vector3(0, -0.1, 0))
			_sitzt(s, "Tom", d, Vector3(-0.12, 0.72, 0), -PI / 2, true)
			hoch = 2.5
		"0_haengematte":
			fk.teil(n, "werkstatt", "Haengematte", Vector3.ZERO, 0.0, 0.75)
			_tier(s, "tiere", "Frosch", d, Vector3(0, 0.66, -0.02), 0.5, 2.0)
			hoch = 1.8
		"1_boot":
			_wasser(n, 1.25)
			_ding(s, "boot", 1.5, Vector3(0, -0.12, 0))
			_tier(s, "orte7", "BadEnte", d, Vector3(-0.52, 0.31, 0), -PI / 2, 2.0)
			hoch = 2.0
		"1_kohle":
			_ding(s, "kohle", 1.2, Vector3(0.85, 0, 0.1))
			_feuer(n)
			var g: Node3D = fk.teil(n, "fruechte", "Grillfisch", Vector3(-0.06, 0.45, 0), 0.0, 1.3)
			s.teile.append(g)
			_mensch(s, "Mia", n, Vector3(0, 0, 0.78))
			hoch = 2.2
		"1_leiter":
			fk.rolle(n, 0.09, 3.0, Vector3(0, 1.5, 0.12), Color(0.42, 0.28, 0.15))
			fk.rolle(n, 0.5, 0.1, Vector3(0, 2.62, 0.12), Color(0.55, 0.38, 0.2), 10)
			_ding(s, "leiter", 1.6, Vector3(0, 0, -0.1))
			_mensch(s, "Tom", n, Vector3(0, 0, -0.38), PI)
			hoch = 3.9
		"1_fass":
			_ding(s, "fass", 1.5)
			_wasser(n, 0.37, 0.91)
			_tier(s, "papagei", "Papagei", d, Vector3(0, 1.0, 0), 0.0, 1.5)
			hoch = 2.5
		"2_thron":
			_ding(s, "thron", 1.3)
			_tier(s, "tiere", "Frosch", d, Vector3(0, 0.6, -0.05), 0.0, 2.6)
			fk.teil(s.tier, "leben224", "Krone", Vector3(0, 0.205, 0.0), 0.0, 0.85)
			hoch = 2.9
		"2_schrank":
			_ding(s, "schrank", 1.1)
			var y := 1.68
			for h in [["Hut7", 0.14], ["Hut1", 0.2], ["Hut3", 0.3], ["Hut2", 0.22], ["Hut9", 0.3]]:
				s.teile.append(fk.teil(d, "look", h[0], Vector3(0, y + 0.04, 0), randf() * 0.6))
				y += h[1]
			_affe(s, n, Vector3(1.0, 0, 0.0), 0.3)
			hoch = 3.2
		"2_tisch":
			_ding(s, "tisch", 1.1)
			for st in 3:
				for i in (3 - st) * 2:
					var x := (floorf(i / 2.0) - (2 - st) * 0.5) * 0.17
					var ka: Node3D = fk.teil(d, "look", "Karte", Vector3(x + (0.04 if i % 2 else -0.04), 0.905 + st * 0.15, -0.05), PI / 2, 0.42)
					ka.rotation.z = 0.0
					ka.rotation.x = 0.0
					ka.basis = Basis(Vector3.BACK, 0.45 if i % 2 else -0.45) * ka.basis
					s.teile.append(ka)
			_mensch(s, "Tom", n, Vector3(0, 0, 0.68))
			hoch = 2.3
		"3_stuhl":
			d.position.z = 0.27
			_ding(s, "stuhl", 1.1, Vector3(0, 0, -0.27))
			_sitzt(s, "Tom", d, Vector3(0, 0.53, -0.27))
			hoch = 2.2
		"3_tisch":
			_ding(s, "tisch", 1.1)
			for i in 3:
				fk.teil(d, "orte7", "PapierBlatt", Vector3([0.05, -0.32, 0.38][i], 0.84 + i * 0.004, [0.1, -0.12, -0.16][i]), i * 0.5, 0.6)
			s["stift"] = fk.rolle(d, 0.018, 0.2, Vector3(0.1, 0.95, 0.12), Color(0.85, 0.2, 0.2), 6, Vector3(0.3, 0, 0.4))
			_mensch(s, "Mia", n, Vector3(0, 0, 0.62))
			hoch = 2.2
		"3_holzkiste":
			_ding(s, "holzkiste", 1.3)
			for i in 9:
				fk.teil(d, "orte7", "PapierBlatt", Vector3(randf_range(-0.28, 0.28), 0.6 + i * 0.012, randf_range(-0.22, 0.22)), randf() * 3.0, 0.5)
			s.teile.append(fk.teil(n, "orte7", "PapierBlatt", Vector3(0, 0.7, 0), 0.0, 0.5))
			_mensch(s, "Tom", n, Vector3(0, 0, 0.62))
			hoch = 2.3
		"4_pferd":
			_ding(s, "pferd", 1.3, Vector3(0, -0.1, 0))
			_affe(s, d, Vector3(-0.12, 0.74, 0), -PI / 2, true)
			hoch = 2.7
		"4_boot":
			_wasser(n, 1.25)
			_ding(s, "boot", 1.6, Vector3(0, -0.12, 0))
			_affe(s, d, Vector3(-0.55, 0.42, 0), -PI / 2, true)
			fk.teil(s.f.kopf, "look", "Hut2", Vector3(0, 0.47, 0))
			hoch = 2.5
		"4_kohle":
			_ding(s, "kohle", 1.2, Vector3(0.9, 0, 0.1))
			for i in 3:
				var b: Node3D = fk.teil(n, "festwiese", "JonglierBall", Vector3.ZERO)
				(b as MeshInstance3D).material_override = fk.mat(FLAMME)
				s.teile.append(b)
			_affe(s, n, Vector3.ZERO)
			hoch = 3.0
		"4_glaterne":
			_ding(s, "glaterne", 1.7, Vector3(-0.95, 0, -0.2))
			_ding(s, "glaterne", 1.7, Vector3(0.95, 0, -0.2))
			fk.rolle(n, 0.6, 0.16, Vector3(0, 0.08, 0.1), Color(0.7, 0.2, 0.18), 12)
			_affe(s, n, Vector3(0, 0.16, 0.1))
			hoch = 2.5
		"4_leiter":
			_ding(s, "leiter", 1.3)
			_affe(s, d, Vector3(0, 2.1, 0), 0.0, true)
			hoch = 4.0
		"5_kohle":
			_ding(s, "kohle", 1.2, Vector3(-0.8, 0, 0.3))
			_feuer(n)
			_tier(s, "campdeko", "Huhn", n, Vector3(0.75, 0, -0.1), PI / 2, 1.25)
			hoch = 1.4
		"5_schrank":
			_ding(s, "schrank", 1.1)
			_tier(s, "campdeko", "Huhn", d, Vector3(0, 1.65, 0), 0.4, 1.25)
			hoch = 2.8
		"5_stuhl":
			_ding(s, "stuhl", 1.1)
			_sitzt(s, "Mia", d, Vector3(0, 0.53, -0.02))
			hoch = 2.2
		"5_holzkiste":
			_ding(s, "holzkiste", 1.3)
			_tier(s, "tiere", "Frosch", d, Vector3(0, 0.58, 0), 0.3, 2.2)
			hoch = 1.7
	s["blase"] = fk.blase(n, hoch)
	# Ein kleines Schild an der Seite, damit man weiß, von wem das ist
	var sch := Node3D.new()
	n.add_child(sch)
	sch.position = Vector3(-1.15, 0, -0.75)
	sch.rotation.y = -0.25
	fk.rolle(sch, 0.035, 0.6, Vector3(0, 0.3, 0.03), Color(0.42, 0.28, 0.15), 6)
	fk.kiste(sch, Vector3(0.95, 0.26, 0.05), Vector3(0, 0.58, 0), Color(0.72, 0.52, 0.3))
	fk.schild(sch, main.tr("Für %s") % main.tr(main.KUNDEN[k].n), Vector3(0, 0.58, -0.03), 30, Color(0.2, 0.12, 0.06))
	fk.kollision(n, [[Vector3(1.0, 1.0, 0.7), Vector3(0, 0.5, 0)]])
	szenen[k] = s
	fk.pflanzen_neu(n.position)


func _wasser(n: Node3D, r: float, y := 0.015) -> void:
	fk.rolle(n, r, 0.03, Vector3(0, y, 0), WASSER, 16)


func _feuer(n: Node3D) -> void:
	fk.rolle(n, 0.36, 0.22, Vector3(0, 0.11, 0), Color(0.16, 0.15, 0.16), 10)
	var f: Node3D = RAUCH.flammen(8, 0.45, 0.16)
	n.add_child(f)
	f.position = Vector3(0, 0.22, 0)


# ---------------------------------------------------------------- Bewegung

func _bewegen(s: Dictionary, delta: float) -> void:
	s.t += delta
	var t: float = s.t
	var d: Node3D = s.d
	var ich: Vector3 = main.local_player.global_position
	var nah: bool = fk.nah(s.n, 7.0)
	s.wart -= delta
	if s.sag_t > 0.0:
		s.sag_t -= delta
		s.blase.visible = s.sag_t > 0.0
	elif nah and s.wart < 0.0:
		s.wart = randf_range(18.0, 28.0)
		s.sag_t = 4.5
		s.blase.text = tr(GESCHICHTEN[s.art][1])
		s.blase.visible = true
	if s.has("p"):
		if s.sag_t > 0.0:
			s.p.rede_t = 0.2   # der Kopf geht beim Reden mit
		s.p.takt(delta, ich + Vector3(0, 1.0, 0) if nah else Vector3.INF)
	if s.has("kopf"):
		s.kopf.rotation.y = 0.5 * signf(sin(t * 0.9)) * smoothstep(0.2, 0.5, absf(sin(t * 0.9)))
		s.kopf.rotation.x = 0.2 * sin(t * 9.0) if s.sag_t > 0.0 else 0.0
	if s.has("f"):
		s.f.kopf.rotation.y = 0.25 * sin(t * 1.3)
	match s.art:
		"0_pferd", "4_pferd":
			d.rotation.z = 0.16 * sin(t * 5.0)
			d.position.y = 0.1 + 0.03 * absf(sin(t * 5.0))
			if s.has("p"):
				s.p.w.arm_r.rotation = Vector3(0.9, 0, 2.2 + 0.4 * sin(t * 10.0))  # Hüa!
				s.p.w.arm_l.rotation = Vector3(1.1, 0, 0)
			else:
				_arme(s, Vector3(0, 0, 2.3 + 0.3 * sin(t * 7.0)), Vector3(0, 0, -2.3 - 0.3 * sin(t * 7.0)))
		"0_haengematte":
			d.position = Vector3(0, 0, 0.0)
			s.tier.rotation.z = 0.12 * sin(t * 1.4)
			s.tier.scale = Vector3(1.0, 1.0 + 0.05 * sin(t * 2.0), 1.0) * 2.0
		"1_boot", "4_boot":
			d.rotation = Vector3(0.12 * sin(t * 1.7), 0, 0.1 * sin(t * 1.2))
			d.position.y = 0.03 * sin(t * 2.1)
			if s.has("f"):
				s.f.kopf.rotation.x = 0.35 + 0.1 * sin(t * 1.2)   # ganz schlecht
				_arme(s, Vector3(0.9, 0, -0.7), Vector3(0.9, 0, 0.7))
		"1_kohle":
			s.teile[0].rotation.x = t * 1.2
			s.p.w.arm_r.rotation = Vector3(1.1 + 0.1 * sin(t * 2.4), 0, 0)
		"5_kohle":
			var h := absf(sin(t * 6.0)) * (1.0 if fmod(t, 5.0) < 1.2 else 0.0)
			s.tier.position.y = h * 0.18
			s.tier.rotation.z = h * 0.15
		"1_leiter":
			var u := pingpong(t * 0.22, 1.35)
			var steigt := u > 0.02 and u < 1.0
			s.p.w.n.position.y = minf(u, 1.0) * 2.0
			var takt := sin(t * 7.0) if steigt else 0.0
			s.p.w.arm_l.rotation = Vector3(2.2 + 0.4 * takt, 0, 0)
			s.p.w.arm_r.rotation = Vector3(2.2 - 0.4 * takt, 0, 0) if u < 1.0 else Vector3(2.6, 0, 0.5)
			s.p.w.beine[0].rotation.x = 0.35 - 0.35 * takt
			s.p.w.beine[1].rotation.x = 0.35 + 0.35 * takt
		"1_fass":
			var tief := smoothstep(0.55, 0.95, sin(t * 1.1))
			s.tier.position.y = s.tier_y + 0.02 * sin(t * 3.0) - 0.22 * tief
			s.tier.rotation.z = 0.2 * sin(t * 13.0) * (1.0 - tief) * smoothstep(0.0, 0.4, -sin(t * 1.1))
			var platsch := tief > 0.5
			if platsch and not s.get("platsch", false) and nah:
				main.chips(s.n.global_position + Vector3(0, 1.0, 0), Color(0.6, 0.85, 1.0), 8)
				main.play_sfx("pop", s.n.global_position, -14.0, 0.7)
			s["platsch"] = platsch
		"2_thron":
			s.tier.rotation.x = 0.12 * maxf(0.0, sin(t * 0.8))   # nickt gnädig
			s.tier.scale = Vector3(1.0, 1.0 + 0.03 * sin(t * 2.5), 1.0) * 2.6
		"2_schrank":
			for i in s.teile.size():
				s.teile[i].position.x = sin(t * 1.9) * 0.018 * (i + 1) * (i + 1) * 0.6
				s.teile[i].rotation.z = -sin(t * 1.9 - 0.3) * 0.03 * (i + 1)
			_arme(s, Vector3(0, 0, -2.5 + 0.2 * sin(t * 1.9)), Vector3(0, 0, 2.5 + 0.2 * sin(t * 1.9)))
		"2_tisch":
			var z := smoothstep(0.3, 1.0, sin(t * 0.9))    # holt Luft zum Niesen
			for i in s.teile.size():
				s.teile[i].position.z = -0.05 + 0.008 * sin(t * 38.0 + i) * z
			s.p.w.kopf.rotation.x = 0.4 * z
			s.p.w.arm_r.rotation = Vector3(2.2 * z, 0, -0.5 * z)
		"3_stuhl":
			d.rotation.x = 0.16 + 0.14 * sin(t * 1.8)
			s.p.w.arm_l.rotation = Vector3(0.6, 0, -0.5 - 0.3 * sin(t * 1.8))
			s.p.w.arm_r.rotation = Vector3(0.6, 0, 0.5 + 0.3 * sin(t * 1.8))
		"3_tisch":
			s.p.w.kopf.rotation.x = -0.35
			s.p.w.arm_r.rotation = Vector3(1.15 + 0.06 * sin(t * 9.0), 0, -0.25 + 0.14 * sin(t * 5.0))
			s.stift.position = Vector3(0.1 + 0.07 * sin(t * 5.0), 0.95, 0.12 + 0.03 * sin(t * 9.0))
		"3_holzkiste":
			var takt3 := sin(t * 8.0)
			s.p.w.kopf.rotation.x = -0.4
			s.p.w.arm_l.rotation = Vector3(0.9 + 0.3 * takt3, 0, 0.1)
			s.p.w.arm_r.rotation = Vector3(0.9 - 0.3 * takt3, 0, -0.1)
			var w := fmod(t, 1.6) / 1.6     # ein Zettel nach dem anderen fliegt heraus
			s.teile[0].position = Vector3((0.95 if int(t / 1.6) % 2 else -0.95) * w, 0.65 + sin(w * PI) * 0.75 - w * 0.6, -0.5 * w)
			s.teile[0].rotation = Vector3(w * 7.0, w * 3.0, 0)
		"4_kohle":
			for i in 3:
				var w2 := fmod(t * 0.9 + i / 3.0, 1.0)
				var hin := w2 * 2.0 if w2 < 0.5 else 2.0 - w2 * 2.0
				var bogen := sin(fmod(w2 * 2.0, 1.0) * PI)
				s.teile[i].position = Vector3(lerpf(-0.32, 0.32, hin), 1.0 + bogen * (1.25 if w2 < 0.5 else 0.5), -0.5)
			_arme(s, Vector3(1.2 + 0.3 * sin(t * 11.0), 0, 0), Vector3(1.2 - 0.3 * sin(t * 11.0), 0, 0))
			s.f.k.position.y = 0.06 * absf(sin(t * 11.0))
		"4_glaterne":
			s.f.n.rotation.y = 0.7 * sin(t * 1.6) + (TAU * smoothstep(0.0, 1.0, fmod(t, 6.0)) if fmod(t, 6.0) < 1.0 else 0.0)
			s.f.k.position.y = 0.14 * absf(sin(t * 5.0))
			s.f.k.rotation.z = 0.14 * sin(t * 5.0)
			_arme(s, Vector3(0, 0, -1.6 - 0.9 * sin(t * 5.0)), Vector3(0, 0, 1.6 - 0.9 * sin(t * 5.0)))
			FIGUREN.schritt([s.f.bein_l, s.f.bein_r], t * 5.0, 0.4)
		"4_leiter":
			d.rotation.z = 0.07 * sin(t * 2.3) + 0.03 * sin(t * 5.1)
			d.rotation.x = 0.03 * sin(t * 1.7)
			_arme(s, Vector3(0, 0, -1.6 - 0.6 * sin(t * 4.6)), Vector3(0, 0, 1.6 - 0.6 * sin(t * 4.6)))
		"5_stuhl":
			var nick := fmod(t, 4.0) / 4.0    # nickt ein und schreckt hoch
			s.p.w.kopf.rotation = Vector3(-0.55 * nick if nick < 0.92 else 0.1, 0, 0.18 * nick)
		"5_holzkiste":
			var hu := maxf(0.0, sin(t * 4.0)) if fmod(t, 4.7) < 0.8 else 0.0
			s.tier.position.y = s.tier_y + hu * 0.45


func _arme(s: Dictionary, l: Vector3, r: Vector3) -> void:
	s.f.arm_l.rotation = l
	s.f.arm_r.rotation = r


# ---------------------------------------------------------------- Test

func selbsttest() -> Array:
	var f := []
	for k in main.KUNDEN.size():
		for ding in main.KUNDEN[k].like:
			if grund(k, ding) == "":
				f.append("kundengeschichten ohne Geschichte: %d_%s" % [k, ding])
	var alt = main.prog.get("auftragwelt")
	main.prog["auftragwelt"] = {}
	fertig(0, "stuhl")
	_host()
	if str(welt()["0"].get("i", "")) != "":
		f.append("kundengeschichten steht schon am selben Tag")
	welt()["0"].t = int(welt()["0"].t) - 1
	_host()
	if str(welt()["0"].i) != "stuhl" or not main.lplan.gruen(_ort(welt()["0"])):
		f.append("kundengeschichten kein Platz: %s" % welt())
	main.prog["auftragwelt"] = alt if alt is Dictionary else {}
	return f


func posen() -> void:
	var l := GESCHICHTEN.keys()
	for i in l.size():
		var art: String = l[i]
		main.shot_posen.append(["auftrag_" + art, func():
			main.day_time = 0.45
			var p: Vector3 = fk.tagesding.platz_suchen() if i == 0 or szenen.is_empty() else szenen.values()[0].n.position
			for k in szenen:
				szenen[k].n.free()
			szenen = {}
			main.prog["auftragwelt"] = {art[0]: {"i": art.substr(2), "n": "", "t": 0, "x": p.x, "z": p.z, "r": fk.tagesding._zur_strasse(p)}}
			_abgleich()
			var n: Node3D = szenen.values()[0].n
			main._pose(n.to_global(Vector3(-0.9, 0.1, -3.6)), n.to_global(Vector3(0, 1.0, 0)), -0.08)
			await get_tree().create_timer(1.6).timeout])
