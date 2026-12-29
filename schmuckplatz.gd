extends "res://zielmodul.gd"
## Runde 215: acht feste runde Steinplätze im Camp, auf die man eigene witzige Sachen stellt. [E] öffnet das Fenster mit allem, was ihr
## schon habt. Jede Sache gibt es einmal, sie wandert also von Platz zu Platz. Kommt jemand näher, macht sie ihren Trick.
## Freigespielt wird mit dem, was man sowieso tut (Zonen, Bäume, Band-Sterne, geheime Orte, Opas Fotos) und bei den Festen (dorffest.gd).
## Die Plätze stehen in lagerplan.gd (SCHMUCK), die Steine backt campschmuck.gd ins Viertel-Netz. Modelle: art/camp215.py.
## Host prüft. Daten: main.prog.schmuck {Platz: Ding}, main.prog.schmuck_da [Andenken von Festen]

const LP := preload("res://lagerplan.gd")
const SICHT := 48.0
const NAH := 7.0
const SOCKEL := 0.15
const START := {"SchmuckFeuerNord": "zwerg"}
## Ding: [Name, Modell, bewegtes Teil, wo es sitzt, Freischaltung [Art, Zahl], was man dafür tut, was es sagt]
const DINGE := {
	"zwerg": ["Gartenzwerg Günther", "DingZwerg", "DingZwergAxt", Vector3(0, 0.5, -0.22), ["zone", 1], "", ["Seit drei Jahren hacke ich an dem Stumpf. Bald ist er durch.", "Pscht. Ich bin in Wirklichkeit ein Meter neunzig."]],
	"flamingo": ["Flamingo Flora", "", "DingFlamingo", Vector3.ZERO, ["zone", 3], "Öffnet Zone 3.", ["Das zweite Bein? Das habe ich nur geliehen.", "Ich trage einen Schwimmring. Wasser ist mir zu nass."]],
	"klo": ["Blumen-Klo Klodette", "DingKlo", "DingKloDeckel", Vector3(0, 0.52, 0.16), ["zone", 5], "Öffnet Zone 5.", ["Bitte nur gießen. Bitte!", "Ich rieche besser als alle meine Schwestern."]],
	"pilz": ["Pilz-Lampe Pilzbirne", "", "DingPilz", Vector3.ZERO, ["ecken", 5], "Findet 5 geheime Orte im Wald.", ["Mir ist gerade ein Licht aufgegangen.", "Nicht essen. Ich habe Strom."]],
	"stumpf": ["Denkmal des unbekannten Stumpfs", "", "DingStumpf", Vector3.ZERO, ["baeume", 500], "Fällt zusammen 500 Bäume.", ["Ich war einmal ein Baum. Jetzt bin ich berühmt.", "Bitte eine Minute Stille. Danke, das reicht."]],
	"kaktus": ["Kaktus Carlos", "DingKaktusTopf", "DingKaktus", Vector3(0, 0.42, 0), ["zone", 8], "Öffnet Zone 8.", ["Umarmen? Lieber nicht. Tanzen? Immer!", "Die Rasseln sind echt. Der Bart ist angeklebt."]],
	"huhn": ["Wetterhuhn Wirbel", "DingHuhn", "DingHuhnRad", Vector3(0.24, 1.66, 0), ["zone", 11], "Öffnet Zone 11.", ["Heute wird es windig. Oder das bin ich.", "Ich fliege! Auf der Stelle, aber ich fliege!"]],
	"igel": ["Rock-Igel Ingo", "DingIgel", "DingIgelKopf", Vector3(0, 0.74, 0), ["sterne", 10], "Sammelt mit der Band 10 Sterne.", ["Meine Frisur ist ohne Gel. Schwöre.", "Noch lauter, und der Stumpf wackelt!"]],
	"affe": ["Affen-Brunnen Spucki", "DingAffe", "DingAffeWasser", Vector3(0, 1.09, -0.3), ["zone", 14], "Öffnet Zone 14.", ["Pffft! Das ist Kunst.", "Ich habe drei Eimer getrunken. Der Rest ist Geschichte."]],
	"opa": ["Wackel-Opa", "DingOpa", "DingOpaKopf", Vector3(0, 1.42, 0), ["fotos", 3], "Macht 3 von Opas alten Fotos nach.", ["Ja. Ja. Ja. Ja. Ja. Ja.", "So einen großen Kopf hatte ich nie. Aber der Bart stimmt."]],
	"kugel": ["Schneekugel mit Mini-Camp", "", "DingKugel", Vector3.ZERO, ["fest", 0], "Trefft im Winter im Camp mit Schneebällen.", ["Schüttel mich nicht. Da drin wohnt jemand."]],
	"hai": ["Melonen-Hai Hainz", "", "DingHai", Vector3.ZERO, ["fest", 0], "Macht beim Sommerfest mit.", ["Happs! Keine Angst, ich bin Vegetarier.", "Ich bin zu neunzig Prozent Wasser. Der Rest ist Biss."]],
	"kuerbis": ["Kürbis-König Karlheinz", "", "DingKuerbis", Vector3.ZERO, ["fest", 0], "Klopft an Halloween an die Türen im Camp.", ["Verbeugt euch! Oder bringt Suppe. Halt, keine Suppe!", "Buh! Na gut, das üben wir noch."]],
	"mond": ["Mond-Laterne Luna", "DingMondMast", "DingMond", Vector3(0.1, 1.76, 0), ["fest", 0], "Macht beim Laternenfest den Umzug mit.", ["Gähn. Ist es schon dunkel?", "Ich leuchte im Schlaf. Das ist mein Beruf."]],
}
const FEST_DINGE := ["kugel", "hai", "kuerbis", "mond"]

static var ORTE: Array = LP.SCHMUCK.keys()
var steht := {}                # Platz -> {n, teil, ding, ruhe, an}
var stand := "-"
var dran := ""                 # Platz, vor dem ich gerade stehe
var blase: Label3D
var blase_t := 0.0
var gesagt := {}               # Platz -> Zeitpunkt des letzten Spruchs
var bekannt := []              # diese Dinge hatte das Camp schon, als ich zuletzt nachgesehen habe
var acc := 0.0


func offen() -> bool:
	return true


static func ort(k: String) -> Vector3:
	return Vector3(LP.SCHMUCK[k][0], 0, LP.SCHMUCK[k][1])


static func dreh(k: String) -> float:
	return deg_to_rad(float(LP.SCHMUCK[k][2]))


func plaetze() -> Dictionary:
	var d = main.prog.get("schmuck")
	return d if d is Dictionary else START


func andenken() -> Array:
	var a = main.prog.get("schmuck_da", [])
	return a if a is Array else []


func _wert(art: String) -> int:
	match art:
		"zone":
			return int(main.unlocked_zone)
		"baeume":
			var n := 0
			for k in main.stats:
				n += int(main.stats[k].get("baeume", 0))
			return n
		"sterne":
			return fk.buehne.sterne()
		"ecken":
			return main.draussen.ecken.zahl_gefunden()
		"fotos":
			return fk.andenken._fotos_da().size()
	return 0


func hat(ding: String) -> bool:
	if not DINGE.has(ding):
		return false
	var frei: Array = DINGE[ding][4]
	return ding in andenken() if frei[0] == "fest" else _wert(frei[0]) >= int(frei[1])


## Host: ein Fest-Andenken fürs ganze Camp. true = war neu
func geben(ding: String) -> bool:
	if not host() or not ding in FEST_DINGE or ding in andenken():
		return false
	main.prog["schmuck_da"] = andenken() + [ding]
	main.sync_prog.rpc(main.prog)
	return true


func bauen() -> void:
	node = Node3D.new()
	node.name = "SchmuckPlaetze"
	main.add_child(node)
	fk.kollision(node, ORTE.map(func(k): return [Vector3(1.0, 1.4, 1.0), ort(k) + Vector3(0, 0.7, 0)]))
	if not headless:
		blase = fk.blase(node, 2.4)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or node == null:
		return
	acc -= delta
	if acc < 0.0:
		acc = 1.0
		_abgleich()
		_neues()
	if headless or main.local_player == null:
		return
	if blase_t > 0.0:
		blase_t -= delta
		blase.visible = blase_t > 0.0
	var ich: Vector3 = main.local_player.global_position
	var t := Time.get_ticks_msec() * 0.001
	for k in steht:
		var s: Dictionary = steht[k]
		var weit: float = main._flat(ich).distance_to(s.n.global_position)
		if weit > SICHT:
			continue
		s.an = move_toward(float(s.an), 1.0 if weit < NAH else 0.0, delta * 1.5)
		if float(s.an) > 0.0 or s.ding in ["huhn", "mond"]:
			_trick(s, t)
		if weit < 5.0 and blase_t <= 0.0 and t - float(gesagt.get(k, -99.0)) > 45.0 and main.overlay_kind == "":
			gesagt[k] = t
			var sagt: Array = DINGE[s.ding][6]
			_sag(k, sagt[int(t / 45.0) % sagt.size()])


func _sag(k: String, text: String) -> void:
	blase.position = ort(k) + Vector3(0, 2.55, 0)
	blase.text = tr(text)
	blase.visible = true
	blase_t = 4.5


## Jedes Ding bewegt nur sein eines Teil
func _trick(s: Dictionary, t: float) -> void:
	var m: MeshInstance3D = s.teil
	var a := float(s.an)
	var ruhe: Vector3 = s.ruhe
	match str(s.ding):
		"zwerg":
			var hieb := fposmod(t, 1.1) / 1.1
			m.rotation.x = lerpf(0.5, 1.15 - 1.5 * smoothstep(0.55, 0.7, hieb) + 1.5 * smoothstep(0.8, 1.0, hieb), a)
		"flamingo":
			m.rotation.z = sin(t * 2.2) * 0.13 * a
			m.position.y = ruhe.y + absf(sin(t * 4.4)) * 0.05 * a
		"klo":
			m.rotation.x = 1.4 - maxf(0.0, sin(t * 9.0)) * 0.7 * a * float(fmod(t, 3.0) < 1.6)
		"pilz":
			m.scale = Vector3(1.0 + sin(t * 3.0) * 0.05 * a, 1.0 - sin(t * 3.0) * 0.07 * a, 1.0 + sin(t * 3.0) * 0.05 * a)
		"stumpf":
			m.rotation.y = sin(t * 0.9) * 0.35 * a
		"kaktus":
			m.rotation = Vector3(0, sin(t * 3.4) * 0.5 * a, sin(t * 6.8) * 0.14 * a)
		"huhn":
			m.rotation.x = t * 3.0 if a <= 0.0 else t * 3.0 + a * sin(t * 2.0) * 2.0
		"igel":
			m.rotation.x = -absf(sin(t * 7.0)) * 0.55 * a
		"affe":
			m.scale = Vector3.ONE * maxf(0.02, a * (0.9 + 0.1 * sin(t * 12.0)) * float(fmod(t, 4.0) < 2.6))
		"opa":
			m.rotation = Vector3(sin(t * 6.0) * 0.16 * a, 0, sin(t * 4.3) * 0.12 * a)
		"kugel":
			m.rotation.y = t * 0.5
		"hai":
			m.rotation.x = maxf(0.0, sin(t * 5.0)) * 0.3 * a
			m.position.z = ruhe.z - maxf(0.0, sin(t * 5.0)) * 0.16 * a
		"kuerbis":
			m.position.y = ruhe.y + absf(sin(t * 4.0)) * 0.12 * a
			m.rotation.z = sin(t * 4.0) * 0.1 * a
		"mond":
			m.rotation.z = sin(t * 1.3) * (0.1 + 0.14 * a)


func _teil(n: Node3D, name_: String, wo: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = fk.dorffest.netz(name_)   # ein Zeichenaufruf je Teil
	m.position = wo
	m.visibility_range_end = SICHT
	n.add_child(m)
	return m


## Die Kuppel der Schneekugel: das einzige Teil mit durchsichtigem Stoff
func _glas() -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 0.44
	s.height = 0.88
	s.radial_segments = 14
	s.rings = 7
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.75, 0.9, 1.0, 0.28)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.1
	s.material = g
	var m := MeshInstance3D.new()
	m.mesh = s
	m.position.y = 0.58
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = SICHT
	return m


func _abgleich() -> void:
	var d := plaetze()
	var key := str(d)
	if headless or key == stand:
		return
	var erst := stand == "-"
	stand = key
	for k in steht.keys():
		if str(d.get(k, "")) != steht[k].ding:
			steht[k].n.queue_free()
			steht.erase(k)
	for k in ORTE:
		var ding := str(d.get(k, ""))
		if not DINGE.has(ding) or steht.has(k):
			continue
		var e: Array = DINGE[ding]
		var n := Node3D.new()
		n.name = k
		node.add_child(n)
		n.position = ort(k) + Vector3(0, SOCKEL, 0)
		n.rotation.y = dreh(k)
		if e[1] != "":
			_teil(n, e[1], Vector3.ZERO)
		var m := _teil(n, e[2], e[3])
		if ding == "kugel":
			n.add_child(_glas())
		steht[k] = {"n": n, "teil": m, "ding": ding, "ruhe": e[3], "an": 0.0}
		_trick(steht[k], 0.0)
		if not erst:
			n.scale = Vector3.ONE * 0.05
			n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			main.chips(n.position + Vector3(0, 0.4, 0), Color(0.98, 0.85, 0.4), 16)
			main.play_sfx("pop", n.position, -4.0, 0.9)


## Ist etwas dazugekommen? Dann sagt es das Spiel einmal
func _neues() -> void:
	if headless:
		return
	var da: Array = DINGE.keys().filter(hat)
	if not bekannt.is_empty():
		for ding in da:
			if not ding in bekannt:
				main.notify_local(tr("Neu für euer Camp: %s! Stell es auf einen der runden Steine mit Blumen.") % tr(DINGE[ding][0]))
	bekannt = da


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	for k in ORTE:
		if main._flat(main.local_player.global_position).distance_to(ort(k)) < 4.0 and fk.schaut(ort(k) + Vector3(0, 0.8, 0), 4.0, 0.84):
			return ["platz", k]
	return []


func prompt(t: Array) -> String:
	var ding := str(plaetze().get(t[1], ""))
	return tr("[E] %s: etwas anderes aufstellen") % tr(DINGE[ding][0]) if DINGE.has(ding) else "[E] Hier etwas Schönes aufstellen"


func use(t: Array) -> void:
	dran = t[1]
	fk.oeffnen(self, ort(dran) + Vector3(0, 0.8, 0))


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	var d := plaetze()
	kopf("EUER SCHMUCKPLATZ", "Sucht euch aus, was hier stehen soll. Kommt jemand näher, macht es seinen Trick.")
	var da: Array = DINGE.keys().filter(hat)
	g.balken(g.blatt(body), da.size(), DINGE.size(), tr("%d von %d Sachen gehören euch") % [da.size(), DINGE.size()])
	var r: GridContainer = g.raster(body)
	for ding in da:
		var wo = d.find_key(ding)
		var hier: bool = wo == dran
		var satz: String = tr("Steht genau hier.") if hier else (tr("Steht gerade auf einem anderen Platz.") if wo != null else tr("Wartet im Schuppen auf euch."))
		g.kachel(r, "sm_" + ding, g.GOLD, tr(DINGE[ding][0]), satz, [["Wegräumen" if hier else "Hierher", true, func():
			req_stell.rpc_id(1, dran, "" if hier else ding)
			main.open_overlay("")]], "card_max" if hier else "card")
	var fehlt: Array = DINGE.keys().filter(func(x): return not hat(x))
	if not fehlt.is_empty():
		g.leiste(body, "Das könnt ihr noch bekommen")
		var r2: GridContainer = g.raster(body)
		for ding in fehlt:
			var frei: Array = DINGE[ding][4]
			var satz := tr(DINGE[ding][5])
			if frei[0] != "fest" and frei[0] != "zone":
				satz += " (%d/%d)" % [_wert(frei[0]), frei[1]]
			var k: PanelContainer = g.kachel(r2, "sm_" + ding, g.GOLD, tr(DINGE[ding][0]), satz, [], "card_off")
			for t in k.find_children("*", "TextureRect", true, false):
				t.modulate = Color(0.1, 0.06, 0.04)


@rpc("any_peer", "call_local", "reliable")
func req_stell(platz: String, ding: String) -> void:
	if not host() or not platz in ORTE or (ding != "" and not hat(ding)):
		return
	var p: Node3D = main._player(main._sender())
	if p == null or main._flat(p.global_position).distance_to(ort(platz)) > 7.0:
		return
	main.prog["schmuck"] = gestellt(plaetze(), platz, ding)
	main.sync_prog.rpc(main.prog)


## Neue Verteilung: jedes Ding steht nur einmal
static func gestellt(d: Dictionary, platz: String, ding: String) -> Dictionary:
	var neu := {}
	for k in d:
		if k != platz and d[k] != ding:
			neu[k] = d[k]
	if ding != "":
		neu[platz] = ding
	return neu


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if gestellt({"a": "zwerg", "b": "klo"}, "b", "zwerg") != {"b": "zwerg"} or gestellt({"a": "zwerg"}, "a", "") != {}:
		f.append("schmuckplatz doppelt")
	for k in ORTE:
		if LP.auf_strasse(ort(k), 1.0) or main.lplan.flaeche(ort(k), k, 1.0) != "":
			f.append("schmuckplatz %s steht im Weg" % k)
	for ding in DINGE:
		if main.icon_tex("sm_" + ding) == null:
			f.append("schmuckplatz ohne Bild: " + ding)
	var alt = main.prog.get("schmuck")
	var alt_da = main.prog.get("schmuck_da")
	var lp = main.local_player
	var war: Vector3 = lp.global_position
	main.prog.erase("schmuck_da")
	main.prog["schmuck"] = {}
	lp.global_position = ort(ORTE[1])
	req_stell(ORTE[1], "hai")
	if not plaetze().is_empty():
		f.append("schmuckplatz stellt auf, was keiner hat")
	if not geben("hai") or geben("hai") or not hat("hai"):
		f.append("schmuckplatz Andenken")
	req_stell(ORTE[1], "hai")
	req_stell(ORTE[4], "hai")   # zu weit weg
	if plaetze() != {ORTE[1]: "hai"}:
		f.append("schmuckplatz aufstellen %s" % plaetze())
	lp.global_position = war
	for e in [["schmuck", alt], ["schmuck_da", alt_da]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	return f


func _alle_hin() -> void:
	main.day_time = 0.42
	main.prog["schmuck_da"] = FEST_DINGE.duplicate()
	stand = "-"


func posen() -> void:
	var dinge: Array = DINGE.keys()
	for runde in 2:
		for i in (ORTE.size() if runde == 0 else dinge.size() - ORTE.size()):
			main.shot_posen.append(["schmuck_" + dinge[runde * ORTE.size() + i], func():
				_alle_hin()
				var d := {}
				for q in ORTE.size():
					if runde * ORTE.size() + q < dinge.size():
						d[ORTE[q]] = dinge[runde * ORTE.size() + q]
				main.prog["schmuck"] = d
				var o := ort(ORTE[i])
				main._pose(o + Basis(Vector3.UP, dreh(ORTE[i])) * Vector3(0.8, 0.1, -3.4), o + Vector3(0, 1.0, 0), -0.08)
				await get_tree().create_timer(2.4).timeout])
	main.shot_posen.append(["schmuck_fenster", func():
		dran = ORTE[1]
		main._pose(ort(dran) + Vector3(2.0, 0.1, -2.4), ort(dran), -0.1)
		await fk.zeig_fenster(self, ort(dran) + Vector3(0, 0.8, 0))])
