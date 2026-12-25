extends Node
## Update 101 (Adrian: "juwelen auf der axt selbst verschiebbar"): [K] hebt die Axt vor die Augen,
## Runen-Steine anklicken und in eine andere Fassung ziehen. Reihenfolge liegt in cfg "rune_ord".
## Jeder schickt seine Reihenfolge den anderen (reihe), dann sitzen die Steine auf seiner Axt überall gleich.

var main: Node
var aktiv := false
var halter: Node3D
var axt: MeshInstance3D
var gezogen := -1
var hinweis: Label
var reihen := {}             # Spieler-Nummer -> Reihenfolge der Mitspieler
var layer: CanvasLayer

const ABST := 0.62
const GREIF_PX := 46.0


func _ready() -> void:
	multiplayer.peer_connected.connect(func(id): reihe.rpc_id(id, main.rune_reihe()))
	multiplayer.peer_disconnected.connect(func(id): reihen.erase(id))


@rpc("any_peer", "reliable")
func reihe(r: Array) -> void:
	var s := multiplayer.get_remote_sender_id()
	reihen[s] = r.slice(0, main.RUNES.size())
	var p = main._player(s)
	if p:
		p.shown_rune = "-"  # nächster Frame setzt die Steine neu


func umschalten() -> void:
	if aktiv:
		main.open_overlay("")
		return
	if main.overlay_kind != "" or main.local_player == null:
		return
	if main.rune_glow() == "":
		main.notify_local("Noch keine Runen. Die gibt es am Runen-Amboss in der Schmiede.")
		return
	aktiv = true
	main.open_overlay("juwel")
	_bauen()
	main.play_sfx("pop", null, -6.0, 1.2)


func _werkzeug() -> MeshInstance3D:
	var p = main.local_player
	var t: int = clampi(main.tool_tier(), 0, p.tools.size() - 1)
	if main.rune_spots(p.tools[t].mesh).size() >= main.RUNES.size():
		return p.tools[t]
	for w in p.tools:
		if main.rune_spots(w.mesh).size() >= main.RUNES.size():
			return w
	return p.tools[0]


func _bauen() -> void:
	_weg()
	var p = main.local_player
	var w := _werkzeug()
	p.model.visible = false  # eigene Figur und Hand-Axt nicht im Bild
	p.view_pivot.visible = false
	halter = Node3D.new()
	p.cam.add_child(halter)
	halter.position = Vector3(0, 0, -ABST)
	axt = MeshInstance3D.new()
	axt.mesh = w.mesh
	axt.material_override = w.material_override
	halter.add_child(axt)
	axt.rotation.y = -PI * 0.5  # flache Seite (+X) zur Kamera, Klinge nach rechts
	var spots: Array = main.rune_spots(w.mesh)
	var mitte := Vector3.ZERO
	for s in spots:
		mitte += s[0]
	if not spots.is_empty():
		mitte /= spots.size()
	axt.position = -(axt.basis * mitte)  # Steine in die Bildmitte
	halter.scale = Vector3.ONE * 1.6
	halter.rotation = Vector3(0.08, 0, 0)
	main.rune_sockel(axt, main.rune_glow(), p.rune_mats)
	if layer == null:
		layer = CanvasLayer.new()
		layer.layer = 20
		main.add_child(layer)
		hinweis = Label.new()
		hinweis.add_theme_font_override("font", main.font_bold)  # hier gilt das Theme der Oberfläche nicht
		hinweis.add_theme_font_size_override("font_size", 22 if main.mobile else 18)  # am Rechner passt er so zwischen Geld und Ziel-Karte
		hinweis.add_theme_stylebox_override("normal", main.hud_sb(14))
		layer.add_child(hinweis)
	hinweis.text = "Stein anklicken und in eine andere Fassung ziehen   ·   [K] / [Esc] fertig"
	hinweis.reset_size()
	var bild: Vector2 = main.get_viewport().get_visible_rect().size
	hinweis.position = Vector2((bild.x - hinweis.size.x) * 0.5, bild.y * 0.13)  # oben, unten liegt der Axtstiel
	layer.visible = true
	# kleiner Schwung nach oben, als ob man die Axt hochhebt
	halter.position.y = -0.35
	halter.create_tween().tween_property(halter, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _weg() -> void:
	if halter:
		halter.queue_free()
	halter = null
	axt = null
	gezogen = -1


func zu() -> void:
	aktiv = false
	_weg()
	var p = main.local_player
	if p:
		p.model.visible = not p.first_person
		p.view_pivot.visible = p.first_person
	if layer:
		layer.visible = false


func _process(_d: float) -> void:
	if aktiv and main.overlay_kind != "juwel":
		zu()
	elif aktiv and axt and gezogen >= 0:
		var n := _fassung(gezogen)
		if n:
			var cam: Camera3D = main.local_player.cam
			n.global_position = cam.project_position(main.get_viewport().get_mouse_position(), ABST - 0.05)


## vordere Fassung i (rune_sockel legt je Platz zwei Knoten an: vorne, hinten)
func _fassung(i: int) -> Node3D:
	var g := axt.get_node_or_null("Runen") if axt else null
	if g == null or i * 2 >= g.get_child_count():
		return null
	return g.get_child(i * 2)


func _naechste(mp: Vector2, nur_voll: bool) -> int:
	var cam: Camera3D = main.local_player.cam
	var best := -1
	var bd: float = GREIF_PX * main.menu_s()
	for i in main.RUNES.size():
		if i == gezogen:
			continue
		var n := _fassung(i)
		if n == null or (nur_voll and n.get_child_count() < 2):
			continue
		var d := cam.unproject_position(n.global_position).distance_to(mp)
		if d < bd:
			bd = d
			best = i
	return best


func _input(event: InputEvent) -> void:
	if not aktiv or axt == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			gezogen = _naechste(event.position, true)
			if gezogen >= 0:
				main.play_sfx("stein", null, -13.0, 1.5)
		elif gezogen >= 0:
			var von := gezogen
			gezogen = -1
			var nach := _naechste(event.position, false)
			if nach >= 0:
				tauschen(von, nach)
				main.play_sfx("pop", null, -4.0, 1.4)
			_bauen_neu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("juwelen"):
		main.open_overlay("")
		get_viewport().set_input_as_handled()


## Steine an Platz a und b tauschen, speichern, alle Äxte neu bestücken
func tauschen(a: int, b: int) -> void:
	var r: Array = main.rune_reihe()
	var x = r[a]
	r[a] = r[b]
	r[b] = x
	main.cfg["rune_ord"] = r
	main._save_settings()
	reihe.rpc(r)
	for p in main.players_node.get_children():
		if "shown_rune" in p:
			p.shown_rune = "-"  # nächster Frame setzt die Steine neu


func _bauen_neu() -> void:
	if axt:
		main.rune_sockel(axt, main.rune_glow(), main.local_player.rune_mats)
