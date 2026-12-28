extends Node
## Update 114 Abschied beim Neustart: erst wenn der Mega-Baum gefällt ist (main.won), stehen neben dem Ur-Altar
## eine Abschiedstafel (links grün BLEIBT, rechts rot GEHT WEG) und die offene Erinnerungs-Truhe.
## Bei der neuen Saison klappt die Truhe zu, fliegt zum Lagerfeuer und steht dort die ganze nächste Saison:
## "das kommt mit". Rein Anzeige, die Logik bleibt in main.req_prestige.

var main: Node
var cl: Node
var headless := DisplayServer.get_name() == "headless"
const TAFEL_BOX := AABB(Vector3(-1.8, 0.1, -0.5), Vector3(3.6, 2.6, 1.0))
const TRUHE_BOX := AABB(Vector3(-0.7, 0.05, -0.5), Vector3(1.4, 1.0, 1.0))
const BLEIBT := ["Goldene Sägeblätter (+10 % Geld je Blatt)", "Camp, Holzlager, Trophäen", "Talente", "Fabrik-Gelände", "Begleiter + Freundschaft", "Stammkunden-Freundschaft", "Nacht-Sammlung, Glühwürmchen", "Freie Lichtungen"]
const GEHT := ["Geld (Start-Geld bleibt)", "Werkzeug, Rucksack, Sägemühle", "Zonen: zurück auf Zone 1", "Upgrades + Kristalle", "Helfer-Crew", "Fabrik-Maschinen", "Holz auf dem Rücken"]

var tafel: Node3D
var truhe: Node3D
var deckel: Node3D
var licht: OmniLight3D
var saison := -1
var platziert := false
var fx_t := 0.0


func bauen() -> void:
	tafel = Node3D.new()
	tafel.name = "Abschiedstafel"
	main.add_child(tafel)
	var am := MeshInstance3D.new()
	am.mesh = main.glb_mesh("res://models/abenteuer.glb", "Abschiedstafel")  # Update 149: art/abenteuer.py
	tafel.add_child(am)
	_text("BLEIBT", Vector3(0.76, 2.38, -0.15), 30, Color(1, 1, 0.95))
	_text("GEHT WEG", Vector3(-0.76, 2.38, -0.15), 30, Color(1, 1, 0.95))
	_liste(BLEIBT, 0.76, Color(0.07, 0.25, 0.07))
	_liste(GEHT, -0.76, Color(0.4, 0.06, 0.04))
	_koerper(tafel, Vector3(3.3, 2.6, 0.3), Vector3(0, 1.3, 0))
	truhe = Node3D.new()
	truhe.name = "Erinnerungstruhe"
	main.add_child(truhe)
	cl.mi("Truhe", truhe, Vector3.ZERO, 0.0, cl.PLATZ)
	deckel = cl.mi("TruheDeckel", truhe, main.glb_pos(cl.PLATZ, "TruheDeckel"), 0.0, cl.PLATZ)
	_koerper(truhe, Vector3(1.2, 0.75, 0.8), Vector3(0, 0.38, 0))
	if not headless:
		licht = OmniLight3D.new()
		licht.light_color = Color(1, 0.8, 0.4)
		licht.omni_range = 3.5
		licht.position = Vector3(0, 0.9, 0)
		truhe.add_child(licht)
	tafel.visible = false
	truhe.visible = false


## Liste mitten auf dem Papier der Tafel (1,42 x 1,62 m), lange Zeilen brechen um statt alles klein zu machen
func _liste(zeilen: Array, x: float, c: Color) -> void:
	var l := _text("\n".join(zeilen), Vector3(x, 1.44, -0.14), 96, c)
	l.pixel_size = 0.00108
	l.width = 1230
	l.line_spacing = -6
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_meta("schrift_frei", true)


func _text(t: String, pos: Vector3, size: int, c: Color) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = t
	l.font_size = size
	l.pixel_size = 0.0045
	l.modulate = c
	l.outline_size = 0
	l.position = pos
	l.rotation.y = PI
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	tafel.add_child(l)
	return l


func _koerper(n: Node3D, size: Vector3, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.position = pos
	b.add_child(cs)
	n.add_child(b)


func _altar() -> Vector3:
	return main._flat(main.station_pos.get("altar", main.CENTER))


func platzieren() -> void:
	var a := _altar()
	tafel.visible = true
	cl.platz(tafel, TAFEL_BOX, a, [7.5, 8.5, 10.0, 11.5], main.CENTER)
	tafel.visible = bool(main.won)
	_truhe_hin()


## Truhe: offen neben der Tafel (vor dem Neustart) oder zu am Lagerfeuer (in der Saison danach)
func _truhe_hin() -> void:
	var war: bool = truhe.visible
	truhe.visible = true
	if bool(main.won):
		truhe.position = tafel.global_transform * Vector3(2.6, 0, -0.6)
		truhe.rotation.y = tafel.rotation.y
		var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
		if not main.stationen._treffer(truhe, alle, TRUHE_BOX).is_empty():
			truhe.position = tafel.global_transform * Vector3(-2.6, 0, -0.6)
	else:
		cl.platz(truhe, TRUHE_BOX, main._flat(main.FIRE_POS), [5.5, 6.3, 7.2, 8.0], main._flat(main.FIRE_POS))
	truhe.visible = war


func _process(delta: float) -> void:
	if main == null or not main.in_game or tafel == null:
		return
	var won: bool = bool(main.won)
	var zeigen_truhe: bool = won or int(main.season) > 1
	if saison < 0 or tafel.visible != won or truhe.visible != zeigen_truhe or (saison >= 0 and saison != int(main.season)):
		var neu: bool = saison >= 0 and int(main.season) > saison
		saison = int(main.season)
		tafel.visible = won
		for b in tafel.find_children("*", "StaticBody3D", true, false):
			b.process_mode = Node.PROCESS_MODE_INHERIT if won else Node.PROCESS_MODE_DISABLED
			(b as StaticBody3D).collision_layer = 1 if won else 0
		if neu and not headless:
			_mitnehmen()
		else:
			_truhe_hin()
			truhe.visible = zeigen_truhe
	if headless or not truhe.visible:
		return
	deckel.rotation.x = lerp_angle(deckel.rotation.x, -1.1 if won else 0.0, minf(1.0, delta * 3.0))  # offen = nach hinten aufgeklappt
	if licht:
		licht.light_energy = 1.4 if won else 0.0
	fx_t -= delta
	if won and fx_t <= 0.0:
		fx_t = 1.5
		main.chips(truhe.global_position + Vector3(0, 0.9, 0), Color(1, 0.85, 0.3), 5)
	if cl.schaut(tafel.global_position + Vector3(0, 1.6, 0), 9.0) and tafel.visible:
		main.stationen.fremd = [tafel.global_position + Vector3(0, 3.0, 0), main.icon_tex("x_altar"), "[b]Abschiedstafel[/b]  ·  vor der neuen Runde\nLinks (grün): das [b]bleibt[/b] und kommt in die Truhe.\nRechts (rot): das [b]geht weg[/b], ihr fangt neu an.\nNeue Runde: am Ur-Altar [E]."]
	elif cl.schaut(truhe.global_position + Vector3(0, 0.6, 0), 5.0):
		main.stationen.fremd = [truhe.global_position + Vector3(0, 1.6, 0), main.icon_tex("x_altar"), "[b]Erinnerungs-Truhe[/b]\n%s\n[color=#6b4a1e]%s[/color]" % ["Offen: alles, was beim Neustart bleibt, liegt schon drin." if won else "Kam aus Runde %d mit: %d goldene Sägeblätter, Talente, Camp und Freunde." % [int(main.season) - 1, int(main.blades)], ", ".join(BLEIBT.slice(0, 4))]]


## Neue Saison: Deckel klappt zu, Truhe hüpft hoch und fliegt zum Lagerfeuer
func _mitnehmen() -> void:
	truhe.visible = true
	var von: Vector3 = truhe.global_position
	main.chips(von + Vector3(0, 1.0, 0), Color(1, 0.85, 0.3), 30)
	main.play_sfx("kiste", von, -4.0, 1.1)
	_truhe_hin()
	var ziel: Vector3 = truhe.global_position
	truhe.global_position = von
	var tw := truhe.create_tween()
	tw.tween_property(deckel, "rotation:x", 0.0, 0.3)
	tw.tween_method(func(t: float):
		var mitte: Vector3 = (von + ziel) * 0.5 + Vector3(0, 14.0, 0)
		truhe.global_position = von.lerp(mitte, t).lerp(mitte.lerp(ziel, t), t)
		truhe.rotation.y += 0.05, 0.0, 1.0, 2.5)
	tw.tween_callback(func():
		main.chips(ziel + Vector3(0, 0.6, 0), Color(1, 0.85, 0.3), 20)
		main.play_sfx("kiste", ziel, -4.0, 0.9))


# ---------------------------------------------------------------- [E] (nichts: nur anschauen)

func target(_pos: Vector3) -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


func plaetze() -> Array:
	return [[tafel, TAFEL_BOX], [truhe, TRUHE_BOX]]


func selbsttest(fails: Array) -> void:
	if BLEIBT.size() < 5 or GEHT.size() < 5 or tafel == null or truhe == null:
		fails.append("abschied")
