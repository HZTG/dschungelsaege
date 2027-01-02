extends "res://zielmodul.gd"
## Update 224: Die Gäste der Gästehütte hängen morgens eine freche Bewertung an die Tafel neben der Tür: Der Zettel fliegt an, die Sterne ploppen einzeln auf.
## [E] blättert die letzten Nächte durch. Wer was schreibt, folgt aus der Nummer der Nacht, alle sehen dasselbe.

const ORT := Vector3(-1.95, 0, -3.15)
const GR := 0.85
const ZURUECK := 5           # so viele Nächte kann man zurückblättern
## je Gast (Reihenfolge wie campleute.GAESTE): [Sterne, Text]
const SAGT := [
	[[2, "Das Bett schaukelt nicht. Ich musste selber wackeln."], [1, "Ein Stern, weil die Eule zu laut war. Sie hat auch noch gekichert."], [4, "Kein Leck im Dach! Ein Stern weg, weil ich es vermisst habe."], [3, "Meerblick versprochen. Es war eine Pfütze."]],
	[[1, "Das Frühstück war ein Blatt. Ich habe Nachschlag bestellt."], [5, "Herrliches Kissen! Mit etwas Salz noch besser."], [2, "Die Küche fehlt. Ich habe im Schuh gekocht."], [3, "Gut geschlafen. Schlecht geträumt. Von kalter Suppe."]],
	[[2, "Zu flach hier. Ich bin aus dem Bett aufs Dach gezogen."], [4, "Ruhige Lage. Bis ich gejodelt habe."], [1, "Ein Stern. Mehr passen nicht auf diesen winzigen Hügel."], [5, "Die Leiter zum Bett hat gefehlt. Hab meine eigene mitgebracht."]],
	[[5, "Elf Käfer im Zimmer! Fünf Sterne! Nein, elf!"], [3, "Die Spinne hat mehr Platz als ich. Zu Recht."], [2, "Das Kissen ist 4013 Federn schwer. Eine hat gepikst."], [1, "Kein einziger Käfer. Was ist das für ein Haus?"]],
	[[4, "Nett. Aber unter dem Bett hat lange keiner gefegt. Ich war so frei."], [1, "Die Eule trägt keine Mütze. Das geht so nicht."], [5, "So liebe Kinder! Nur viel zu dünn angezogen."], [2, "Früher haben wir auf Steinen geschlafen. Das war weicher."]],
]
const LEER := "Noch keine Bewertung. Bitte erst schlafen."

var n: Node3D
var text: Label3D
var wer: Label3D
var sterne: Array = []       # [[voll, leer], ...]
var zeigt := -999
var zurueck := 0
var ruhe_t := 0.0            # nach dem Blättern kommt von selbst wieder die neueste
var fl_t := -1.0
var zettel: Node3D
var acc := 0.0


func neueste() -> int:
	var nr: int = fk.campleute.nacht()
	if main.day_time < 0.5:
		var l: Array = fk.gasthuette.lage(main.day_time)
		if l[0] == "" or l[0] == "geht" and l[1] > 1.5:
			return nr
	return nr - 1


## [Name, Sterne, Text] der Bewertung nach der Nacht nr
static func bewertung(nr: int, gaeste: Array) -> Array:
	var g := posmod(nr * 2 + nr / 5, gaeste.size())
	return [gaeste[g][1]] + SAGT[g][posmod(nr / 5 + nr, SAGT[g].size())]


func _bauen() -> void:
	n = Node3D.new()
	n.name = "GastBewertung"
	fk.gasthuette.node.add_child(n)
	n.position = ORT
	n.scale = Vector3.ONE * GR
	fk.teil(n, "leben224", "GastTafel", Vector3.ZERO).visibility_range_end = 70.0
	for i in 5:
		var p := Vector3(0.46 - i * 0.23, 1.55, -0.056)
		var v: Node3D = fk.teil(n, "leben224", "SternVoll", p)
		var l: Node3D = fk.teil(n, "leben224", "SternLeer", p)
		for s in [v, l]:
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.visibility_range_end = 35.0
		sterne.append([v, l])
	text = fk.schild(n, "", Vector3(0, 1.2, -0.06), 27, Color(0.25, 0.15, 0.08))
	text.width = 275.0
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.visibility_range_end = 16.0
	wer = fk.schild(n, "", Vector3(0, 0.88, -0.06), 23, Color(0.55, 0.2, 0.12))
	wer.visibility_range_end = 16.0
	fk.kollision(n, [[Vector3(1.6, 1.8, 0.16), Vector3(0, 0.9, 0)]])
	zettel = fk.teil(n, "orte7", "PapierBlatt", Vector3.ZERO, 0.0, 0.8)
	zettel.visible = false


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game or main.local_player == null or not is_instance_valid(fk.gasthuette.node):
		return
	if not is_instance_valid(n):
		sterne = []
		zeigt = -999
		_bauen()
	if not fk.nah(n, 40.0):
		return
	ruhe_t -= delta
	if ruhe_t < 0.0:
		zurueck = 0
	acc -= delta
	if acc < 0.0 and fl_t < 0.0:
		acc = 0.5
		var nr := neueste() - zurueck
		if nr != zeigt:
			var neu := zeigt != -999 and zurueck == 0 and nr == neueste() and nr > zeigt
			zeigt = nr
			if neu:
				fl_t = 0.0
			else:
				_schreiben(1.0)
	if fl_t >= 0.0:
		_anflug(delta)


## Sterne und Text. wie_viel 0..1 = so weit ist es schon aufgedeckt
func _schreiben(wie_viel: float) -> void:
	var b := bewertung(zeigt, fk.campleute.GAESTE) if zeigt > 0 else ["", 0, LEER]
	for i in 5:
		var da := float(i) < wie_viel * 5.0
		sterne[i][0].visible = da and i < int(b[1])
		sterne[i][1].visible = not sterne[i][0].visible
	text.text = tr(b[2]) if wie_viel >= 1.0 else ""
	wer.text = tr(b[0]) if wie_viel >= 1.0 else ""


## Der Gast wirft im Weggehen seinen Zettel: Er segelt an die Tafel, dann ploppen die Sterne
func _anflug(delta: float) -> void:
	var vor := fl_t
	fl_t += delta
	var k := clampf(fl_t / 1.1, 0.0, 1.0)
	zettel.visible = k < 1.0
	var von := n.to_local(fk.gasthuette.node.to_global(Vector3(0.5, 1.2, -4.2)))
	zettel.position = von.lerp(Vector3(0, 1.25, -0.08), k) + Vector3(0, sin(k * PI) * 0.7, 0)
	zettel.rotation = Vector3(-PI / 2 * k + sin(fl_t * 9.0) * 0.5 * (1.0 - k), 0, sin(fl_t * 7.0) * 0.6 * (1.0 - k))
	if vor == 0.0:
		_schreiben(0.0)
	if vor < 1.1 and fl_t >= 1.1:
		main.play_sfx("papier", n.global_position, -4.0)
	var s := int((fl_t - 1.3) / 0.28)
	var b := bewertung(zeigt, fk.campleute.GAESTE)
	if s >= 0 and s < 5 and int((vor - 1.3) / 0.28 + 1.0) != int((fl_t - 1.3) / 0.28 + 1.0):
		_schreiben((s + 1) / 5.0 - 0.01)
		if s < int(b[1]):
			main.play_sfx("pling", n.global_position, -8.0, 0.9 + s * 0.12)
			var st: Node3D = sterne[s][0]
			st.scale = Vector3.ONE * 0.1
			st.create_tween().tween_property(st, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if fl_t > 2.9:
		fl_t = -1.0
		_schreiben(1.0)


func target(_p: Vector3) -> Array:
	return ["blatt"] if not headless and is_instance_valid(n) and fl_t < 0.0 and zeigt > 0 and fk.schaut(n.to_global(Vector3(0, 1.3, 0)), 3.6, 0.88) else []


func prompt(_t: Array) -> String:
	return "[E] Ältere Bewertung lesen" if zurueck < ZURUECK and zeigt > 1 else "[E] Neueste Bewertung lesen"


func use(_t: Array) -> void:
	zurueck = zurueck + 1 if zurueck < ZURUECK and zeigt > 1 else 0
	ruhe_t = 25.0
	acc = 0.0
	main.play_sfx("papier", n.global_position, -4.0, randf_range(0.95, 1.1))


func selbsttest() -> Array:
	var f := []
	if SAGT.size() != fk.campleute.GAESTE.size():
		f.append("gastbewertung Gäste")
	var gesehen := {}
	for nr in 100:
		var b := bewertung(nr, fk.campleute.GAESTE)
		gesehen[b[2]] = true
		if b[1] < 1 or b[1] > 5:
			f.append("gastbewertung Sterne")
	if gesehen.size() != 20:
		f.append("gastbewertung nur %d Sätze" % gesehen.size())
	var alt: float = main.day_time
	main.day_time = 0.45
	var mittag := neueste()
	main.day_time = 0.55
	var spaeter := neueste()
	main.day_time = alt
	if mittag != spaeter:
		f.append("gastbewertung springt mittags %d %d" % [mittag, spaeter])
	return f


func posen() -> void:
	var gh: Node = fk.gasthuette
	main.shot_posen.append(["bewertung_tafel", func():
		fk.orte_alle = true
		main.day_time = 0.45
		main.prog["klima"] = {"tage": 6}
		await get_tree().create_timer(1.5).timeout
		main._pose(gh.node.to_global(ORT + Vector3(0.4, 0.1, -2.3)), gh.node.to_global(ORT + Vector3(0, 1.1, 0)), -0.1)
		await get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["bewertung_neu", func():
		main._pose(gh.node.to_global(Vector3(-0.9, 0.1, -7.2)), gh.node.to_global(Vector3(-0.9, 1.2, -2)), -0.05)
		main.prog["klima"] = {"tage": 7}
		zeigt = 6
		main.day_time = gh.RAUS + 9.4 / 720.0
		acc = 0.0
		await get_tree().create_timer(1.9).timeout])
