extends Node
## Update 104 Inventar wie The Forest (Frage 4: B Blick in den Rucksack, C am Körper hängend).
## [Tab]: die Kamera schaut in deinen offenen Rucksack. Jede Sache steckt in einem Fach (4x3), echte kleine Modelle
## oder ihr Bild, mit Anzahl. Maus drüber = Karte, Linksklick = benutzen/essen, Rechtsklick = 1 verkaufen,
## Mausrad = nächste Seite. Unten: Werte, Aufgaben, Sammelbuch, Rangliste, Liste (das alte Fenster).
## Am Körper: was du zum Essen/Benutzen dabei hast, hängt sichtbar am Gürtel, auch bei den Freunden (guertel).

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/rucksack3d.glb"
const FAECHER := 12
const ABST := 1.0
const MODELLE := {"kokos": ["res://models/fruechte.glb", "Kokos", 0.7], "melone": ["res://models/fruechte.glb", "Melone", 0.55],
	"banane": ["res://models/fruechte.glb", "Banane", 0.7], "gold": ["res://models/fruechte.glb", "GoldFrucht", 0.7],
	"juwel": ["res://models/fruechte.glb", "Juwel", 0.7], "grillfisch": ["res://models/fruechte.glb", "Grillfisch", 0.5],
	"keil": ["res://models/werkbank2.glb", "WbKeil", 0.55], "sandale": ["res://models/werkbank2.glb", "WbSandale", 0.55],
	"scheuche": ["res://models/werkbank2.glb", "WbScheuche", 0.4]}
const KNOEPFE := [["Werte", 1], ["Aufgaben", 2], ["Sammelbuch", 3], ["Rangliste", 4], ["Liste & Verkauf", 0]]

var aktiv := false
var halter: Node3D
var sack: Node3D
var plaetze: Array = []   # [{key, node: Node3D}]
var seite := 0
var hover := -1
var layer: CanvasLayer
var leiste: HBoxContainer
var hinweis: Label
var sig := ""
var am_guertel := {}       # Spieler-Nummer -> Sachen am Gürtel


func _ready() -> void:
	multiplayer.peer_connected.connect(func(id): guertel.rpc_id(id, am_guertel.get(main._my_id(), [])))
	multiplayer.peer_disconnected.connect(func(id): am_guertel.erase(id))


func umschalten() -> void:
	if aktiv:
		main.open_overlay("")
		return
	if main.overlay_kind != "" or main.local_player == null:
		if main.overlay_kind == "inventar":
			main.open_overlay("")
		return
	aktiv = true
	seite = 0
	main.open_overlay("rucksack3d")
	_bauen()
	main.play_sfx("stoff", null, -2.0, 1.0)


func _bauen() -> void:
	_weg()
	var p = main.local_player
	p.model.visible = false
	p.view_pivot.visible = false
	halter = Node3D.new()
	p.cam.add_child(halter)
	halter.position = Vector3(0, -0.02, -ABST)
	sack = Node3D.new()
	halter.add_child(sack)
	sack.rotation.x = deg_to_rad(68)  # Öffnung schaut zur Kamera
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(GLB, "RucksackOffen")
	sack.add_child(m)
	_fuellen()
	if layer == null:
		_ui_bauen()
	layer.visible = true
	halter.position.y = -0.5
	halter.create_tween().tween_property(halter, "position:y", -0.02, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _sachen() -> Array:
	var out := []
	for k in main.ITEMS:
		if int(main.my_inv.get(k, 0)) > 0:
			out.append(k)
	return out


func _fuellen() -> void:
	for pl in plaetze:
		(pl.node as Node3D).queue_free()
	plaetze.clear()
	hover = -1
	if sack == null:
		return
	var alle := _sachen()
	seite = clampi(seite, 0, maxi(0, (alle.size() - 1) / FAECHER))
	sig = _sig()
	_staemme()
	for i in FAECHER:
		var idx := seite * FAECHER + i
		if idx >= alle.size():
			break
		var k: String = alle[idx]
		var n := Node3D.new()
		n.position = Vector3(-0.36 + (i % 4) * 0.24, 0.16, -0.25 + (i / 4) * 0.25)
		sack.add_child(n)
		if MODELLE.has(k):
			var mi := MeshInstance3D.new()
			mi.mesh = main.glb_mesh(MODELLE[k][0], MODELLE[k][1])
			mi.scale = Vector3.ONE * float(MODELLE[k][2]) * 0.3
			mi.rotation = Vector3(-0.6, 0.4, 0)
			n.add_child(mi)
		else:
			var sp := Sprite3D.new()
			sp.texture = main.icon_tex("item_" + k)
			if sp.texture == null:
				sp.texture = main.icon_tex("st_truhe")
			sp.pixel_size = 0.17 / maxf(1.0, float(sp.texture.get_width())) if sp.texture else 0.0015
			sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sp.shaded = false
			sp.position.y = 0.04
			n.add_child(sp)
		var l := Label3D.new()
		l.text = "x%d" % int(main.my_inv.get(k, 0))
		l.font = main.font_bold
		l.font_size = 30
		l.pixel_size = 0.0016
		l.outline_size = 8
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = Vector3(0.07, 0.03, 0.08)
		l.no_depth_test = true
		n.add_child(l)
		plaetze.append({"key": k, "node": n})
	if hinweis:
		var seiten := maxi(1, (alle.size() + FAECHER - 1) / FAECHER)
		hinweis.text = ("Linksklick: benutzen   ·   Rechtsklick: 1 verkaufen   ·   [Tab] zu" + ("   ·   Mausrad: Seite %d/%d" % [seite + 1, seiten] if seiten > 1 else "")) if not alle.is_empty() else "Dein Rucksack ist leer.   [Tab] zu"


## Update 121: Stämme auf dem Rücken liegen quer über dem Rucksack, jeder in seiner Güte (Maserung, Farbe, Glanz)
const STAMM_MAX := 8


func _sig() -> String:
	var lp = main.local_player
	return str(main.my_inv) + (str(main.guete.carry_q.get(lp.peer_id, [])) + str(main.carry.get(lp.peer_id, 0)) if lp and main.guete else "")


func _staemme() -> void:
	var lp = main.local_player
	if lp == null or main.guete == null:
		return
	var n: int = mini(int(main.carry.get(lp.peer_id, 0)), STAMM_MAX)
	var zs: PackedByteArray = main.carry_z.get(lp.peer_id, PackedByteArray())
	var order := range(n)
	order.sort_custom(func(a, b): return main.guete.q_von(lp.peer_id, a) > main.guete.q_von(lp.peer_id, b))  # die besten vorn
	for j in n:
		var i: int = order[j]
		var nd := Node3D.new()
		nd.position = Vector3(-0.35 + (j % 4) * 0.233, 0.3 + (j / 4) * 0.07, 0.42 - (j / 4) * 0.05)
		sack.add_child(nd)
		var mi := MeshInstance3D.new()
		mi.mesh = main.log_mesh
		mi.material_override = main.guete.mat(zs[i] if i < zs.size() and zs[i] > 0 else main.unlocked_zone, main.guete.q_von(lp.peer_id, i))
		mi.rotation = Vector3(0, 0.15 * (j % 2), PI / 2)
		mi.scale = Vector3.ONE * 0.12
		nd.add_child(mi)
		plaetze.append({"key": "#stamm", "q": main.guete.q_von(lp.peer_id, i), "node": nd})


func _ui_bauen() -> void:
	layer = CanvasLayer.new()
	layer.layer = 20
	main.add_child(layer)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.position.y -= 92  # über der Leiste (hotbar.gd)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	main.im_rand(layer).add_child(box)
	hinweis = Label.new()
	hinweis.add_theme_font_size_override("font_size", 22)
	hinweis.add_theme_constant_override("outline_size", 8)
	hinweis.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
	hinweis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hinweis)
	leiste = HBoxContainer.new()
	leiste.alignment = BoxContainer.ALIGNMENT_CENTER
	leiste.add_theme_constant_override("separation", 10)
	box.add_child(leiste)
	for kn in KNOEPFE:
		var tab: int = kn[1]
		var b: Button = main._btn(leiste, kn[0], true, func():
			main.inv_tab = tab
			main.open_overlay("inventar"))
		b.custom_minimum_size = Vector2(150, 46)
	var ba: Button = main._btn(leiste, "Beute-Äxte", true, func(): main.open_overlay("beute"))  # Update 115
	ba.custom_minimum_size = Vector2(150, 46)
	_fuellen()


func _weg() -> void:
	if halter:
		halter.queue_free()
	halter = null
	sack = null
	plaetze.clear()
	hover = -1


func zu() -> void:
	aktiv = false
	_weg()
	if layer:
		layer.visible = false
	var p = main.local_player
	if p:
		p.model.visible = not p.first_person
		p.view_pivot.visible = p.first_person


func _process(delta: float) -> void:
	_koerper_tick()
	if not aktiv:
		return
	if main.overlay_kind != "rucksack3d":
		zu()
		return
	if _sig() != sig:
		_fuellen()
	var cam: Camera3D = main.local_player.cam
	var mp := main.get_viewport().get_mouse_position()
	var neu := -1
	var bd: float = 60.0 * main.menu_s()
	for i in plaetze.size():
		var d := cam.unproject_position((plaetze[i].node as Node3D).global_position).distance_to(mp)
		if d < bd:
			bd = d
			neu = i
	hover = neu
	var t := Time.get_ticks_msec() / 1000.0
	for i in plaetze.size():
		var n: Node3D = plaetze[i].node
		var ziel_s := 1.25 if i == hover else 1.0
		n.scale = n.scale.lerp(Vector3.ONE * ziel_s, minf(1.0, delta * 12.0))
		n.position.y = 0.16 + (0.03 + 0.01 * sin(t * 6.0) if i == hover else 0.0)
	_karte()


func _karte() -> void:
	var st = main.stationen
	if st == null or hover < 0:
		return
	var k: String = plaetze[hover].key
	if k == "#stamm":
		var q: int = plaetze[hover].q
		var je: Array = main.guete.zaehlen(main.local_player.peer_id)
		var g: Color = main.guete.FARBE[q]
		st.fremd = [(plaetze[hover].node as Node3D).global_position + main.local_player.cam.global_transform.basis.x * 0.12, main.icon_tex("st_truhe"),
			"[b]Stamm: [color=#%s]%s[/color][/b]  Preis x%.1f\n%s\nAuf dem Rücken: %d prächtig, %d schön, %d normal, %d rissig\n[color=#6b4a1e]Besser: scharfe Axt, im Takt hauen, alte Bäume.[/color]" % [g.darkened(0.35).to_html(false), main.guete.TITEL[q], main.guete.MULT[q], main.guete.TEXT[q], je[3], je[2], je[1], je[0]]]
		return
	var d: Dictionary = main.ITEMS[k]
	var s := "[b]%s[/b]  x%d" % [d.name, int(main.my_inv.get(k, 0))]
	if str(d.use) != "":
		s += "\n%s\n[color=#2f7a1f]Linksklick: benutzen   ·   Zahl 3 bis 9: in die Leiste[/color]" % d.use
	s += "\nWert: [b]%s[/b]  [color=#6b4a1e](Rechtsklick: 1 verkaufen)[/color]" % main.fmt(main.item_value(k))
	st.fremd = [(plaetze[hover].node as Node3D).global_position + main.local_player.cam.global_transform.basis.x * 0.12, main.icon_tex("item_" + k), s]


func _input(event: InputEvent) -> void:
	if not aktiv or sack == null:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			seite += 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
			_fuellen()
			get_viewport().set_input_as_handled()
			return
		if hover < 0 or event.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			return
		var k: String = plaetze[hover].key
		var n: Node3D = plaetze[hover].node
		if k == "#stamm":  # Update 121: Stämme verkauft man im Holzhof
			main.notify_local("Stämme verkaufst du im Holzhof oder am Laster.")
			get_viewport().set_input_as_handled()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			if str(main.ITEMS[k].use) == "":
				main.play_sfx("klack", null, -10.0, 0.7)
				main.notify_local("%s kann man nicht benutzen, nur verkaufen." % main.ITEMS[k].name)
			else:
				main.hotbar.nutzen(k)
		else:
			main.uiw.req_verkauf.rpc_id(1, k, 1)
			main.play_sfx("coin", null, -6.0, 1.1)
		n.scale = Vector3.ONE * 0.7
		get_viewport().set_input_as_handled()
	elif hover >= 0 and event is InputEventKey and event.pressed and main.ITEMS.has(plaetze[hover].key):  # Zahl: in die Leiste legen
		for i in range(main.hotbar.ERSTE, main.hotbar.FELDER):
			if event.is_action_pressed("item%d" % (i + 1)) and str(main.ITEMS[plaetze[hover].key].use) != "":
				main.hotbar.legen(plaetze[hover].key, i)
				main.play_sfx("klack", null, -8.0, 1.4)
				get_viewport().set_input_as_handled()
				return
	elif event.is_action_pressed("inventory"):
		main.open_overlay("")
		get_viewport().set_input_as_handled()


# ================================================================ Am Körper (Frage 4 C)

## Benutzbare Sachen hängen am Gürtel: links und rechts an der Hüfte und hinten am Rucksack-Netz
const HAKEN := [Vector3(-0.34, 0.86, -0.02), Vector3(0.34, 0.86, -0.02), Vector3(-0.22, 0.84, 0.22),
	Vector3(0.22, 0.84, 0.22), Vector3(0.0, 0.84, 0.3), Vector3(-0.3, 0.88, 0.14)]


func _koerper_tick() -> void:
	if main.local_player == null:
		return
	var ks := MODELLE.keys().filter(func(k): return int(main.my_inv.get(k, 0)) > 0).slice(0, HAKEN.size())
	var ich: int = main._my_id()
	if ks != am_guertel.get(ich, []):
		guertel.rpc(ks)
	if headless:
		return
	for p in main.players_node.get_children():
		if p.model:
			_guertel_bild(p, am_guertel.get(p.peer_id, []))


## Was ein Spieler am Gürtel hat, sagt er den anderen selbst
@rpc("any_peer", "call_local", "reliable")
func guertel(ks: Array) -> void:
	am_guertel[main._sender()] = ks.filter(func(k): return k is String and MODELLE.has(k)).slice(0, HAKEN.size())


func _guertel_bild(p: Node3D, ks: Array) -> void:
	var koerper: Node3D = p.model.get_node_or_null("AmKoerper")
	if koerper == null:
		koerper = Node3D.new()
		koerper.name = "AmKoerper"
		koerper.set_meta("ks", [])
		p.model.add_child(koerper)
	if koerper.get_meta("ks") == ks:
		return
	koerper.set_meta("ks", ks)
	for c in koerper.get_children():
		c.queue_free()
	for i in ks.size():
		var k: String = ks[i]
		var h := Node3D.new()
		p.am_rumpf(h, HAKEN[i])
		koerper.add_child(h)
		var schnur := MeshInstance3D.new()  # kleine Schlaufe
		var cm := CylinderMesh.new()
		cm.top_radius = 0.008
		cm.bottom_radius = 0.008
		cm.height = 0.1
		schnur.mesh = cm
		schnur.position.y = 0.04
		h.add_child(schnur)
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(MODELLE[k][0], MODELLE[k][1])
		mi.scale = Vector3.ONE * float(MODELLE[k][2]) * 0.6
		mi.position.y = -0.06
		h.add_child(mi)
