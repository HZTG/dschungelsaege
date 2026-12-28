extends Node
## Update 69: Haende & Look. Huete-Sammlung, Handschuhe, Tattoos, Guertel-Farbe, Gangarten, Jubel-Pose,
## Bart waechst mit der Spielzeit, Essen mit den Haenden, Karte als Papier in der Hand, Muenzen zaehlen.

var main: Node
var headless := false

const GLB := "res://models/look.glb"  # art/look.py
const EINFALL := "res://models/einfall168.glb"
const KAPITEL := ["Rotes Halstuch", "Affen-Orden", "Moos-Schultern", "Goldenes Blatt", "Rinden-Umhang"]  # Update 168: nach Kapitel 1 bis 5
const KOPF := 1.28  # wie KOPF in art/figur_kit.py: Hüte und Bärte wachsen mit dem Kopf
const KOPF_TIEF := 0.21  # Hals unter dem Kopf-Gelenk (H - KOPF_AN)
const HUETE := ["Zylinder", "Cowboyhut", "Piratenhut", "Kochmütze", "Bananenhut", "Pilzhut", "Wikingerhelm", "Strohhut", "Propellermütze", "Partyhut", "Blumenkranz"]
const HAND := [["Lederhandschuhe", Color(0.55, 0.35, 0.18), 1], ["Arbeitshandschuhe", Color(0.95, 0.8, 0.2), 5], ["Fäustlinge", Color(0.85, 0.2, 0.2), 9], ["Goldhandschuhe", Color(1.0, 0.78, 0.25), 18]]
const GURT := [["Braun", Color(0.38, 0.2, 0.08)], ["Rot", Color(0.75, 0.15, 0.12)], ["Blau", Color(0.2, 0.35, 0.75)], ["Grün", Color(0.2, 0.55, 0.25)], ["Schwarz", Color(0.08, 0.08, 0.1)]]
const GANG := ["Normal", "Stolz", "Hüpfend", "Schleichend", "Watschelnd"]
const BART_MIN := [60, 180, 360]  # Minuten Spielzeit bis Bartstufe 1/2/3
const TATTOOS := {
	"Herz": ["..........", ".XX...XX..", "XXXX.XXXX.", "XXXXXXXXX.", "XXXXXXXXX.", ".XXXXXXX..", "..XXXXX...", "...XXX....", "....X.....", ".........."],
	"Anker": ["....X.....", "...X.X....", "....X.....", "..XXXXX...", "....X.....", "....X.....", "X...X...X.", "XX..X..XX.", ".XXXXXXX..", "...XXX...."],
	"Stern": ["....X.....", "....X.....", "...XXX....", "XXXXXXXXX.", ".XXXXXXX..", "..XXXXX...", "..XX.XX...", ".XX...XX..", ".X.....X..", ".........."],
	"Axt": ["..XXX.....", ".XXXXX....", "XXXXXXX...", ".XXXXXX...", "..XXXX....", "....XX....", ".....XX...", "......XX..", ".......XX.", "........X."],
	"Blatt": [".....XX...", "...XXXX...", "..XXXXXX..", ".XXX.XXX..", ".XX.XXXX..", ".X.XXXXX..", "..XXXXX...", ".XXXXX....", "X.........", ".........."],
}
const TAT_FARBE := {"Herz": Color(0.8, 0.15, 0.2), "Anker": Color(0.15, 0.25, 0.55), "Stern": Color(0.2, 0.2, 0.45), "Axt": Color(0.15, 0.15, 0.2), "Blatt": Color(0.15, 0.45, 0.2)}

var tat_tex := {}
var acc := 0.0
var srv_acc := 0.0
var tab := 0
var tick_t := 0.0
var last_shown := 0.0
var bite: MeshInstance3D  # Essen vor der Kamera (Ego-Ansicht)
var karte: MeshInstance3D


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


func data(who: String) -> Dictionary:
	return main.prog.get("look", {}).get(who, {})


func bart_stufe(who: String) -> int:
	var m := int(main.prog.get("bart", {}).get(who, 0))
	var s := 0
	for b in BART_MIN:
		if m >= b:
			s += 1
	return s


## Welche Kapitel-Stücke dieser Spieler gerade trägt. look.kap = Bits der ausgezogenen
func kapitel_teile(who: String) -> Array:
	var aus := int(data(who).get("kap", 0))
	return range(mini(main.funktionen.kapitel.fertig(), KAPITEL.size())).filter(func(i): return not aus & (1 << i))


func hut_frei(i: int) -> bool:
	return main.unlocked_zone >= 1 + 2 * i or main.season >= 2


func hand_frei(i: int) -> bool:
	return main.unlocked_zone >= int(HAND[i][2]) or main.season >= 2


# ---------------------------------------------------------------- Anwenden auf alle Figuren

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if multiplayer.is_server():
		srv_acc += delta
		if srv_acc >= 60.0:  # Bart waechst mit jeder Minute Spielzeit
			srv_acc = 0.0
			var b: Dictionary = main.prog.get("bart", {})
			var grew := false
			for p in main.players_node.get_children():
				var who: String = p.player_name
				var before := bart_stufe(who)
				b[who] = int(b.get(who, 0)) + 1
				main.prog["bart"] = b
				if bart_stufe(who) > before:
					grew = true
					main._send_team(0, "%s hat jetzt einen längeren Bart! (Stufe %d)" % [who, bart_stufe(who)])
			if grew:
				main.sync_prog.rpc(main.prog)
	if headless:
		return
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		for p in main.players_node.get_children():
			_apply(p)
	_ego(delta)
	_muenzen(delta)


func _apply(p: Node) -> void:
	if p.model == null or p.head == null:
		return
	var who: String = p.player_name
	var d := data(who)
	var tm: Node = main.funktionen.team
	var bl: Array = tm.bart(who, bart_stufe(who))  # Update 161: der Barbier hält ihn kürzer, in Form
	var kap := kapitel_teile(who)
	var mond: bool = main.prog.get("mond168", {}).has(who)
	var huhn: bool = main.funktionen.kasduell.wir_tragen()  # Update 179: gegen Kasimir verloren
	var key: String = str(huhn) + str(d) + str(bl) + tm.quatsch.hut_key(p.peer_id) + str(kap) + str(mond) + str(p.skin)
	if p.has_meta("look_key") and str(p.get_meta("look_key")) == key:
		return
	p.set_meta("look_key", key)
	for n in p.get_meta("look_nodes", []):
		if is_instance_valid(n):
			n.queue_free()
	var nodes: Array = []
	var hut := int(d.get("hut", -1))
	var hut_weg: bool = tm.quatsch.geklaut.has(p.peer_id)  # Update 161: den trägt gerade ein Freund
	for h in tm.quatsch.beute(p.peer_id):
		p.head.add_child(h)
		nodes.append(h)
	_beanie(p, hut < 0 and not hut_weg and not huhn)
	if not hut_weg and (huhn or hut >= 0 and hut < HUETE.size()):
		var h := MeshInstance3D.new()
		h.mesh = main.glb_mesh("res://models/kasduell.glb", "NarrenHut") if huhn else main.glb_mesh(GLB, "Hut%d" % hut)
		h.position = Vector3(0, (0.2 + KOPF_TIEF) * KOPF - KOPF_TIEF, 0)
		h.scale = Vector3.ONE * KOPF
		p.head.add_child(h)
		nodes.append(h)
	var bs: int = bl[0]
	if bs > 0:
		var bm := MeshInstance3D.new()
		bm.mesh = main.glb_mesh(GLB, "Bart%d" % bs)
		for si in bm.mesh.get_surface_count():
			if (bm.mesh.surface_get_material(si) as Material).resource_name == "Beard":
				bm.set_surface_override_material(si, p.beard_mat)
		bm.position = Vector3(0, -0.1, -0.03)  # ab der Bartspitze, reicht höchstens bis zum Knie
		bm.scale = Vector3(1.1, 0.62, 1.1) * (bl[1] as Vector3)
		p.head.add_child(bm)
		nodes.append(bm)
	var hd := int(d.get("hand", -1))
	if hd >= 0 and hd < HAND.size():
		var gm := StandardMaterial3D.new()
		gm.albedo_color = HAND[hd][1]
		gm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		if hd == 3:
			gm.metallic = 0.7
			gm.roughness = 0.35
		for arm in [p.arm_l, p.arm_r]:
			var g := MeshInstance3D.new()
			g.mesh = main.glb_mesh(GLB, "Handschuh")
			g.material_override = gm
			g.position = Vector3(0, -0.52, -0.01)
			g.scale = Vector3.ONE * 1.17  # Hände sind seit Update 146 kräftiger
			arm.add_child(g)
			nodes.append(g)
	var tat := str(d.get("tat", ""))
	if TATTOOS.has(tat):
		for side in [-1, 1]:
			var arm: Node3D = p.arm_l if side < 0 else p.arm_r
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.13, 0.13)
			q.mesh = qm
			var m := StandardMaterial3D.new()
			m.albedo_texture = _tat_tex(tat)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			q.material_override = m
			q.position = Vector3(side * 0.095, -0.4, 0)
			q.rotation.y = side * PI / 2
			arm.add_child(q)
			nodes.append(q)
	var rumpf: Vector3 = main.glb_pos("res://models/holzfaeller.glb", "Torso")
	for i in kap:  # Update 168: das eigene Stück aus jedem Kapitel
		var km := MeshInstance3D.new()
		km.mesh = main.glb_mesh(EINFALL, "Kapitel%d" % i)
		km.position = rumpf
		p.model.add_child(km)
		nodes.append(km)
	if mond:  # der Mond war da (mond.gd): ein kleiner Krümel am Gürtel
		var mk := MeshInstance3D.new()
		mk.mesh = main.glb_mesh(EINFALL, "Mond")
		mk.position = Vector3(0.24, 0.86, -0.24)
		mk.scale = Vector3.ONE * 0.075
		p.model.add_child(mk)
		nodes.append(mk)
	var gu := int(d.get("gurt", 0))
	_gurt(p, GURT[clampi(gu, 0, GURT.size() - 1)][1])
	p.set_meta("look_nodes", nodes)


## Die Wollmuetze (Material Hat + Wool) verschwindet unter einem Hut
func _beanie(p: Node, zeigen: bool) -> void:
	var mi: MeshInstance3D = p.head.get_child(0) if p.head.get_child_count() > 0 else null
	if mi == null or not mi.mesh:
		return
	if not p.has_meta("leer_mat"):
		var lm := StandardMaterial3D.new()
		lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		lm.albedo_color = Color(1, 1, 1, 0)
		p.set_meta("leer_mat", lm)
	for si in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(si)
		if sm == null:
			continue
		if sm.resource_name == "Hat":
			mi.set_surface_override_material(si, p.hat_mat if zeigen else p.get_meta("leer_mat"))
		elif sm.resource_name == "Wool":
			mi.set_surface_override_material(si, null if zeigen else p.get_meta("leer_mat"))


func _gurt(p: Node, c: Color) -> void:
	for mi in p.model.get_children():
		if not mi is MeshInstance3D or (mi as MeshInstance3D).mesh == null or mi.name != "Torso":
			continue
		for si in mi.mesh.get_surface_count():
			var sm: Material = mi.mesh.surface_get_material(si)
			if sm and sm.resource_name == "Leather":
				var m := StandardMaterial3D.new()
				m.albedo_color = c
				m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				mi.set_surface_override_material(si, m)


func _tat_tex(k: String) -> ImageTexture:
	if tat_tex.has(k):
		return tat_tex[k]
	var rows: Array = TATTOOS[k]
	var img := Image.create(10, 10, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 10:
		for x in 10:
			if str(rows[y])[x] == "X":
				img.set_pixel(x, y, TAT_FARBE[k])
	tat_tex[k] = ImageTexture.create_from_image(img)
	return tat_tex[k]


# ---------------------------------------------------------------- Gangarten, Jubel, Essen, Karte (player.gd ruft das nach der Laufanimation)

func gang(p: Node, moved: float, delta: float) -> void:
	var d := data(p.player_name)
	var g := int(d.get("gang", 0))
	var ry: float = p.ritt_y() if p.riding else 0.0
	var wt: float = p.walk_t
	var lauf: bool = moved > 0.5 and not p.riding
	match g if lauf else 0:
		1:  # stolz: Brust raus, Arm schwingt weit
			p.model.rotation.x = 0.1
			p.arm_l.rotation.x *= 1.5
		2:  # huepfend
			p.model.position.y = ry + absf(sin(wt)) * 0.3
		3:  # schleichend
			p.model.rotation.x = -0.22  # vorgebeugt, minus ist nach vorn
			p.model.position.y = ry - 0.1
			p.leg_l.rotation.x *= 0.6
			p.leg_r.rotation.x *= 0.6
		4:  # watschelnd
			p.model.rotation.z = sin(wt) * 0.16
		_:
			p.model.rotation.x = lerpf(p.model.rotation.x, 0.0, minf(1.0, delta * 10.0))
			p.model.rotation.z = lerpf(p.model.rotation.z, 0.0, minf(1.0, delta * 10.0))
	if p.emote_t > 0.0 and p.emote_kind == "jubel":  # Jubel-Pose: Arme zum V, Sprung mit halber Drehung
		var t: float = p.emote_t
		p.arm_l.rotation = Vector3(PI, 0, -0.5)
		p.arm_r.rotation = Vector3(PI, 0, 0.5)
		p.model.position.y = ry + maxf(0.0, sin(t * 5.0)) * 0.5
		p.model.rotation.y = p.yaw + sin(t * 3.0) * 0.6
	else:
		p.arm_l.rotation.z = -0.15
		p.arm_r.rotation.z = 0.15
	var eat: float = p.get_meta("eat_t", 0.0)
	if eat > 0.0:
		p.set_meta("eat_t", eat - delta)
		p.arm_r.rotation.x = 2.4 + sin(eat * 25.0) * 0.12  # Hand zum Mund, mampf
		p.head.rotation.x = sin(eat * 25.0) * 0.06
	if p.has_meta("karte"):  # Papier-Karte mit beiden Haenden vor der Brust
		p.arm_l.rotation.x = 1.2
		p.arm_r.rotation.x = 1.2
		p.head.rotation.x = -0.35  # schaut auf die Karte


## hotbar.nutzen: lokaler Spieler isst
func essen(item: String) -> void:
	var p: Node = main.local_player
	if p == null or headless:
		return
	p.set_meta("eat_t", 0.9)
	if main.haende and p.first_person:  # Update 106: in Ich-Sicht führt die Hand die Frucht zum Mund (haende.gd)
		main.haende.essen(item)
		return
	main.play_sfx("biss", null, -8.0, 1.3)
	get_tree().create_timer(0.35).timeout.connect(func(): main.play_sfx("biss", null, -10.0, 1.5))
	if p.cam == null:
		return
	if bite == null:
		bite = MeshInstance3D.new()
		bite.mesh = main._sphere(0.07)
		p.cam.add_child(bite)
	bite.material_override = main._mat(main.ITEMS[item].color)
	bite.visible = true
	bite.position = Vector3(0.25, -0.35, -0.5)
	bite.scale = Vector3.ONE
	var tw := bite.create_tween()
	tw.tween_property(bite, "position", Vector3(0.02, -0.12, -0.32), 0.3)
	tw.tween_property(bite, "scale", Vector3.ONE * 0.6, 0.15)
	tw.tween_property(bite, "scale", Vector3.ONE * 0.3, 0.15)
	tw.tween_callback(func(): bite.visible = false)


func _ego(delta: float) -> void:
	var p: Node = main.local_player
	if p == null or not is_instance_valid(p):
		return
	var on: bool = main.overlay_kind == "weltkarte"
	if on != p.has_meta("karte"):
		if on:
			p.set_meta("karte", true)
			if karte == null:
				karte = MeshInstance3D.new()
				karte.mesh = main.glb_mesh(GLB, "Karte")
				karte.position = Vector3(0, 1.15, -0.42)
				karte.rotation.x = -0.9
			if karte.get_parent() == null:
				p.model.add_child(karte)
			karte.visible = true
			main.play_sfx("papier", null, -14.0, 1.0)  # Papier raschelt
		else:
			p.remove_meta("karte")
			if karte:
				karte.visible = false


# ---------------------------------------------------------------- Muenzen zaehlen: feines Klimpern, solange der Zaehler hochrollt

func _muenzen(delta: float) -> void:
	var sm: float = main.shown_money
	tick_t -= delta
	if sm > last_shown + maxf(1.0, absf(main.money) * 0.002) and tick_t <= 0.0 and main.money - sm > 1.0:
		tick_t = 0.07
		var f := clampf((sm - last_shown) / maxf(1.0, main.money), 0.0, 1.0)
		main.play_sfx("coin", null, -22.0, 1.4 + f)
	last_shown = sm


# ---------------------------------------------------------------- Fenster "Mein Look"

func fill() -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "MEIN LOOK"
	var body: VBoxContainer = main.overlay_body
	var me: String = main._pname(multiplayer.get_unique_id())
	var d := data(me)
	g.reiter(main.overlay_kopf if g.breitbild() else body, ["Hüte", "Handschuhe", "Tattoo & Gürtel", "Gangart", "Bart", "Kapitel"], tab, func(i: int):
		tab = i
		main._fill_overlay())
	if main.menues and not (main.schrank and main.schrank.aktiv):  # am Kleiderschrank sieht man die echte Figur
		var teile: Array = g.zwei_spalten(body, 290.0)
		main.menues.figur(g.blatt(teile[0]), 4.0, 1.0, Vector2(260, 180) if teile[0] == body else Vector2(260, 370))
		body = teile[1]
	var reihe := 3 if g.breitbild() else 4
	match tab:
		0:
			var n := 0
			for i in HUETE.size():
				n += 1 if hut_frei(i) else 0
			var ra: GridContainer = g.raster(body, reihe)
			_wahl(ra, "Wollmütze", true, int(d.get("hut", -1)) == -1, func(): req_look.rpc_id(1, "hut", -1))
			for i in HUETE.size():
				_wahl(ra, HUETE[i] if hut_frei(i) else "Ab Zone %d" % (1 + 2 * i), hut_frei(i), int(d.get("hut", -1)) == i, func(): req_look.rpc_id(1, "hut", i), "hut_%d" % i)
			if n < HUETE.size():
				g.hinweis(body, "%d von %d Hüten. Alle 2 Zonen gibt es einen neuen." % [n, HUETE.size()])
		1:
			var ra: GridContainer = g.raster(body, reihe)
			_wahl(ra, "Keine", true, int(d.get("hand", -1)) == -1, func(): req_look.rpc_id(1, "hand", -1))
			for i in HAND.size():
				_wahl(ra, HAND[i][0] if hand_frei(i) else "Ab Zone %d" % int(HAND[i][2]), hand_frei(i), int(d.get("hand", -1)) == i, func(): req_look.rpc_id(1, "hand", i))
		2:
			g.leiste(body, "Tattoo")
			var ra: GridContainer = g.raster(body, reihe)
			_wahl(ra, "Kein Tattoo", true, str(d.get("tat", "")) == "", func(): req_look.rpc_id(1, "tat", ""))
			for k in TATTOOS:
				_wahl(ra, k, true, str(d.get("tat", "")) == k, func(): req_look.rpc_id(1, "tat", k))
			g.leiste(body, "Gürtel und Hosenträger")
			var rg: GridContainer = g.raster(body, reihe)
			for i in GURT.size():
				_wahl(rg, GURT[i][0], true, int(d.get("gurt", 0)) == i, func(): req_look.rpc_id(1, "gurt", i))
		3:
			var ra: GridContainer = g.raster(body, reihe)
			for i in GANG.size():
				_wahl(ra, GANG[i], true, int(d.get("gang", 0)) == i, func(): req_look.rpc_id(1, "gang", i))
			g.hinweis(body, "So läuft deine Figur.")
		4:
			var m := int(main.prog.get("bart", {}).get(me, 0))
			var s := bart_stufe(me)
			g.kachel(body, "opa", main.guistil.GOLD, "Bart: Stufe %d von 3" % s, "Voll ausgewachsen!" if s >= BART_MIN.size() else "Er wächst beim Spielen. Nächste Stufe in %d Minuten." % (BART_MIN[s] - m), [["Rasieren", m > 0, func(): req_look.rpc_id(1, "rasur", 0)]], "card", -1, true)
		5:
			var n: int = main.funktionen.kapitel.fertig()
			var aus := int(d.get("kap", 0))
			var ra: GridContainer = g.raster(body, 3)
			for i in KAPITEL.size():
				_wahl(ra, KAPITEL[i] if i < n else "Nach Kapitel %d" % (i + 1), i < n, i < n and not aus & (1 << i), func(): req_look.rpc_id(1, "kap", aus ^ (1 << i)))
			g.hinweis(body, "Nach jedem Kapitel bekommst du ein eigenes Stück für deine Kleidung. Drück darauf, dann ziehst du es an oder aus.")


## Ein Kleidungsstück zum Anklicken; was du anhast, leuchtet golden


func _wahl(parent: Node, text: String, frei: bool, an: bool, cb: Callable, bild := "") -> void:
	var b: Button = main._btn(parent, ("✓ " if an else "") + tr(text), frei, cb)
	b.theme_type_variation = "AnKnopf" if an else ""
	b.custom_minimum_size = Vector2(168, 104 if bild != "" else 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 17)
	if bild != "" and frei:
		b.icon = main.icon_tex(bild)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP


## --spass=mond: Kontrollbild aller fünf Kapitel-Stücke von vorn und hinten
func posen() -> void:
	for d in [["kapitel_vorn", 0.0], ["kapitel_hinten", PI]]:
		main.shot_posen.append([d[0], func():
			main.prog["kap"] = {"n": 5}
			main.day_time = 0.45
			var o: Vector3 = main._flat(main.CENTER) + Vector3(0, 0, 14)
			for alt in main.find_children("KapitelProbe", "Node3D", false, false):
				alt.free()
			var f: Dictionary = preload("res://figuren.gd").bauen(main, main, "holz", o + Vector3(0, 0, -2.4), PI + float(d[1]))
			f.n.name = "KapitelProbe"
			for i in KAPITEL.size():
				var km := MeshInstance3D.new()
				km.mesh = main.glb_mesh(EINFALL, "Kapitel%d" % i)
				km.position = main.glb_pos("res://models/holzfaeller.glb", "Torso")
				f.k.add_child(km)
			main._pose(o, o + Vector3(0, 0, -5), -0.12)
			await main.get_tree().create_timer(0.8).timeout])


@rpc("any_peer", "call_local", "reliable")
func req_look(k: String, v: Variant) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var who: String = main._pname(s)
	var all: Dictionary = main.prog.get("look", {})
	var d: Dictionary = all.get(who, {})
	match k:
		"hut":
			if typeof(v) != TYPE_INT or v < -1 or v >= HUETE.size() or (v >= 0 and not hut_frei(v)):
				return
		"hand":
			if typeof(v) != TYPE_INT or v < -1 or v >= HAND.size() or (v >= 0 and not hand_frei(v)):
				return
		"tat":
			if typeof(v) != TYPE_STRING or (v != "" and not TATTOOS.has(v)):
				return
		"gurt":
			if typeof(v) != TYPE_INT or v < 0 or v >= GURT.size():
				return
		"kap":
			if typeof(v) != TYPE_INT or v < 0 or v >= 1 << KAPITEL.size():
				return
		"gang":
			if typeof(v) != TYPE_INT or v < 0 or v >= GANG.size():
				return
		"rasur":
			var b: Dictionary = main.prog.get("bart", {})
			b[who] = 0
			main.prog["bart"] = b
			main._tell(s, "Frisch rasiert! Der Bart wächst wieder nach.")
			main.sync_prog.rpc(main.prog)
			return
		_:
			return
	d[k] = v
	all[who] = d
	main.prog["look"] = all
	main.sync_prog.rpc(main.prog)
