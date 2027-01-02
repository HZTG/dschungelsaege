extends Node3D
## Update 61 Grosses Finale: Der Mega-Baum wehrt sich (Wurzelwelle schubst, Mega-Nuesse machen platt, nie toedlich),
## Lebensleiste nur wenn man ihn anhaut, Endflug mit Abspann, Sterne pro Saison, Denkmal im Camp, Laternen-Pfad zum Mega-Baum.
## main.gd legt den Knoten als "Finale" auf jedem Rechner an.

var main: Node
var headless := false

const GLB := "res://models/finale.glb"  # art/finale.py
const LP := preload("res://lagerplan.gd")
const DENKMAL_POS := Vector3(LP.PLAN.Denkmal[0], 0, LP.PLAN.Denkmal[1])
const ATTACK_S := 9.0       # so oft wehrt er sich, solange jemand draufhaut
const WELLE_R := 26.0       # so weit laeuft die Wurzelwelle
const WELLE_S := 1.8
const NUSS_WARN := 1.3      # so lange sieht man den Schatten
const FLUG_S := 16.0
## Update 197: unter so vielen Stunden Spielzeit gibt es den dritten Stern, für Runde 1, 2 und alle danach. Der Prüf-Spieler, der nie trödelt,
## braucht etwa 25, 13 und 14 Stunden. Unter 5 Stunden, wie es vorher hieß, schaffte es niemand.
const STERN_STUNDEN := [30, 16, 17]

var atk_acc := 0.0
var atk_n := 0
var lanterns: Array = []    # [{z, node, light}]
var lit_zone := -1
var glas_an: StandardMaterial3D
var glas_aus: StandardMaterial3D
const MITGESPIELT := 600.0  # so viele Sekunden in dieser Runde, dann steht der Name auf dem Denkmal. Wer am Mega-Baum mitgehauen hat, steht immer drauf
var dabei_t := 0.0
var denkmal: Node3D
var denk_lbl: Label3D
var nuss_mesh: Mesh
var welle: Dictionary = {}  # t, r0, node, hit
var bar_box: PanelContainer
var bar: ProgressBar
var bar_lbl: Label
var bar_t := 0.0
var flug_cam: Camera3D
var credits: CanvasLayer
var flug_t := -1.0
var skip: Control             # Brett "halten: überspringen" (lesetor.gd)
var halten: RefCounted
var flug_tw: Tween


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"
	_collision()
	if headless:
		return
	glas_an = StandardMaterial3D.new()
	glas_an.albedo_color = Color(1.0, 0.7, 0.3)
	glas_an.emission_enabled = true
	glas_an.emission = Color(1.0, 0.42, 0.09)
	glas_an.emission_energy_multiplier = 1.4
	glas_aus = StandardMaterial3D.new()
	glas_aus.albedo_color = Color(0.25, 0.24, 0.22)
	glas_aus.roughness = 0.3
	nuss_mesh = main.glb_mesh(GLB, "MegaNuss")
	_build_denkmal()
	_build_lanterns()
	_build_bar()


# ---------------------------------------------------------------- Welt

func lantern_pos(z: int) -> Vector3:
	return main._at_q(-PI / 2.0, main.ZR[z - 1] + 5.0) + Vector3(3.5, 0, 0)


func clear_spots() -> Array:
	var a := [[DENKMAL_POS, 6.0]]
	for z in range(1, main.MAX_ZONE + 1):
		a.append([lantern_pos(z), 1.6])
	return a


func _collision() -> void:
	var sb := StaticBody3D.new()
	sb.position = DENKMAL_POS
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.4, 2.6, 3.4)
	cs.shape = bs
	cs.position.y = 1.3
	sb.add_child(cs)
	add_child(sb)


func _build_denkmal() -> void:
	denkmal = Node3D.new()
	denkmal.position = DENKMAL_POS
	denkmal.rotation.y = LP.dreh("Denkmal")  # Tafel (Blender-Front = lokal -Z) zeigt zur Nordstraße
	add_child(denkmal)
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh("res://models/abenteuer.glb", "Denkmal")  # Update 149: art/abenteuer.py
	denkmal.add_child(mi)
	denk_lbl = Label3D.new()
	denk_lbl.position = Vector3(0, 1.1, -1.4)
	denk_lbl.rotation.y = PI
	denk_lbl.font_size = 22  # passt so auf die Steintafel
	denk_lbl.pixel_size = 0.006
	denk_lbl.modulate = Color(1, 0.85, 0.4)
	denk_lbl.outline_size = 6
	denkmal.add_child(denk_lbl)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 4.2, 0)
	l.light_color = Color(1.0, 0.8, 0.4)
	l.omni_range = 7.0
	l.light_energy = 0.8
	l.distance_fade_enabled = true
	l.distance_fade_begin = 50.0
	denkmal.add_child(l)
	refresh()


func _build_lanterns() -> void:
	var m: Mesh = main.glb_mesh(GLB, "Laterne")
	var glas_i := -1
	for i in m.get_surface_count():
		var sm := m.surface_get_material(i)
		if sm and sm.resource_name == "LaternGlas":
			glas_i = i
	for z in range(1, main.MAX_ZONE + 1):
		var n := MeshInstance3D.new()
		n.mesh = m
		n.position = lantern_pos(z)
		if preload("res://zonentor.gd").ART.get(z) == "TorStamm":  # Update 224: der hohle Stamm ist länger, sie stand halb darin
			n.position.z -= 1.0
		n.rotation.y = PI  # Lampe haengt zum Weg hin
		n.set_meta("eigen", true)  # das Glas wechselt den Stoff: netze.gd fasst es nicht zusammen
		add_child(n)
		var li := OmniLight3D.new()
		li.position = Vector3(-0.58, 1.85, 0)
		li.light_color = Color(1.0, 0.7, 0.35)
		li.omni_range = 6.0
		li.light_energy = 1.2
		li.distance_fade_enabled = true
		li.distance_fade_begin = 45.0
		li.distance_fade_length = 15.0
		n.add_child(li)
		lanterns.append({"z": z, "node": n, "light": li, "glas": glas_i})


func _light_lanterns() -> void:
	lit_zone = main.unlocked_zone
	for L in lanterns:
		var on: bool = int(L.z) <= lit_zone
		L.light.visible = on
		if int(L.glas) >= 0:
			L.node.set_surface_override_material(int(L.glas), glas_an if on else glas_aus)


## sync_prog ruft das auf
func refresh() -> void:
	if denk_lbl == null:
		return
	var d: Array = main.prog.get("denkmal", [])
	denk_lbl.text = "DENKMAL\n%s" % ("Noch kein Mega-Baum geschafft" if d.is_empty() else "%d x Mega-Baum geschafft" % d.size())


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server() and not main.prog.is_empty():
		main.prog["saison_s"] = float(main.prog.get("saison_s", 0.0)) + delta
		dabei_t += delta
		if dabei_t >= 5.0:
			_dabei_zaehlen(dabei_t)
			dabei_t = 0.0
		_host_attack(delta)
	if headless:
		return
	if lit_zone != main.unlocked_zone:
		_light_lanterns()
	_welle_tick(delta)
	bar_t -= delta
	if bar_box:
		bar_box.visible = bar_t > 0.0 and flug_t < 0.0
	if flug_t >= 0.0:
		flug_t += delta
		skip.setze(halten.anteil())
		if halten.anteil() >= 1.0:
			_end_flight()


func _mega() -> Dictionary:
	return main.specials.get(0, {})


func _host_attack(delta: float) -> void:
	var s := _mega()
	if s.is_empty() or float(s.hp) <= 0.0 or main.unlocked_zone < main.MAX_ZONE:
		atk_acc = 0.0
		return
	if Time.get_ticks_msec() - int(s.get("last", 0)) > 4000:
		return
	atk_acc += delta
	if atk_acc < ATTACK_S:
		return
	atk_acc = 0.0
	atk_n += 1
	var womit: String = main.draussen.spaet.dinge[25].wehr.womit(atk_n)  # Update 185: jede Etage wehrt sich anders
	if womit == "":
		return
	if not womit in ["nuss", "harz"]:
		mega_attack.rpc(womit, [])
		return
	var spots := []
	for p in main.players_node.get_children():
		var fp: Vector3 = p.global_position
		if main._flat(fp).distance_to(main._flat(s.pos)) < float(s.r) + 42.0:
			for k in 3:
				spots.append(fp + Vector3(randf_range(-2, 2) * (k + 1), 0, randf_range(-2, 2) * (k + 1)))
	if womit == "harz":
		mega_attack.rpc("harz", spots)
		return
	mega_attack.rpc("nuss", spots)
	get_tree().create_timer(NUSS_WARN + 0.6).timeout.connect(func():
		for k in spots.size():
			if k % 2 == 0 and spots[k].y < 4.0:
				main._server_spawn_drop(spots[k], "kokos", 0))  # Mega-Nuesse lassen Kokosnuesse da


@rpc("authority", "call_local", "reliable")
func mega_attack(kind: String, spots: Array) -> void:
	if headless:
		return
	var s := _mega()
	if s.is_empty():
		return
	if not kind in ["welle", "nuss"]:
		main.draussen.spaet.dinge[25].wehr.los(kind, spots)
	elif kind == "welle":
		if main.local_player and main._flat(main.local_player.global_position).distance_to(main._flat(s.pos)) < 60.0:
			main.notify_local("Der MEGA-BAUM wehrt sich: WURZELWELLE! Spring drüber!")
		main.play_sfx("creak", s.pos + Vector3(0, 4, 0), 4.0, 0.4)
		main._shake_near(s.pos, 0.6, 60.0)
		_start_welle(s)
	else:
		main.notify_local("MEGA-NÜSSE fallen! Weg von den Schatten!")
		main.play_sfx("creak", s.pos + Vector3(0, 25, 0), 2.0, 0.7)
		for p in spots:
			_drop_nuss(p)


func _start_welle(s: Dictionary) -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	tm.rings = 48
	tm.ring_segments = 6
	ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.4, 1.0, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(0.6, 0.25, 1.0)
	m.emission_energy_multiplier = 2.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = m
	ring.set_meta("eigen", true)
	var wo: Array = main.draussen.spaet.dinge[25].wehr.welle_ort()  # Update 185: [Radius am Anfang, Höhe der Etage]
	ring.position = main._flat(s.pos) + Vector3(0, 0.35 + wo[1], 0)
	add_child(ring)
	if is_instance_valid(welle.get("node")):
		welle.node.queue_free()
	welle = {"t": 0.0, "r0": float(wo[0]), "y": float(wo[1]), "node": ring, "hit": false, "c": main._flat(s.pos)}


func _welle_tick(delta: float) -> void:
	if welle.is_empty():
		return
	welle.t += delta
	var k: float = welle.t / WELLE_S
	var r: float = welle.r0 + WELLE_R * k
	welle.node.scale = Vector3(r, 2.5, r)
	welle.node.material_override.albedo_color.a = 0.75 * (1.0 - k)
	if int(welle.t * 20.0) % 3 == 0:
		var a := randf() * TAU
		main.chips(welle.c + Vector3(cos(a) * r, 0.3 + welle.y, sin(a) * r), Color(0.45, 0.3, 0.2), 3)
	var lp: Node3D = main.local_player
	if not welle.hit and lp and lp.is_on_floor() and absf(lp.global_position.y - welle.y) < 4.0:  # nur auf dieser Etage
		var off: Vector3 = main._flat(lp.global_position) - welle.c
		if absf(off.length() - r) < 1.3:
			welle.hit = true
			lp.push = off.normalized() * 16.0
			lp.velocity.y = 5.0
			lp.shake(0.4)
			main.float_text(lp.global_position + Vector3(0, 2.5, 0), "Weggeschubst! (Springen hilft)", Color(1.0, 0.92, 0.5), 110)  # groß: man fliegt davon weg
	if k >= 1.0:
		welle.node.queue_free()
		welle = {}


func _drop_nuss(p: Vector3, statt := "") -> void:  # statt: ein anderes Ding aus waechterarten.glb
	var sh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.4
	cm.bottom_radius = 1.4
	cm.height = 0.04
	cm.radial_segments = 16
	sh.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.02, 0.08, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = m
	sh.position = Vector3(p.x, main._ground_y(p, p.y) + 0.06, p.z)
	sh.scale = Vector3(0.2, 1, 0.2)
	add_child(sh)
	var nu := MeshInstance3D.new()
	nu.mesh = nuss_mesh
	if statt != "":
		nu.mesh = main.glb_mesh("res://models/waechterarten.glb", statt)
		nu.material_override = main.zonen.blick_stoff
	nu.position = sh.position + Vector3(0, 30, 0)
	nu.rotation = Vector3(randf(), randf(), randf())
	nu.visible = false
	add_child(nu)
	var tw := create_tween()
	tw.tween_property(sh, "scale", Vector3.ONE, NUSS_WARN)
	tw.tween_callback(func(): nu.visible = true)
	tw.tween_property(nu, "position", sh.position + Vector3(0, 0.55, 0), 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func(): _nuss_land(sh.position))
	tw.tween_property(nu, "scale", Vector3(1.3, 0.6, 1.3), 0.08)
	tw.tween_property(nu, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC)
	tw.tween_interval(1.2)
	tw.tween_property(nu, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(func():
		nu.queue_free()
		sh.queue_free())


func _nuss_land(p: Vector3) -> void:
	main.chips(p + Vector3(0, 0.5, 0), Color(0.5, 0.3, 0.14), 14)
	main.play_sfx("bumm", p, -11.0, 1.2)
	var lp: Node3D = main.local_player
	if lp and main._flat(lp.global_position).distance_to(main._flat(p)) < 1.7 and lp.global_position.y < p.y + 2.0:
		lp.squash()
		main.float_text(lp.global_position + Vector3(0, 2.5, 0), "BONK! Mega-Nuss", Color(1, 0.7, 0.3), 56)


# ---------------------------------------------------------------- Lebensleiste

func _build_bar() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	bar_box = PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.12, 0.06, 0.16, 0.85)
	st.border_color = Color(0.75, 0.45, 1.0)
	st.set_border_width_all(3)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(8)
	bar_box.add_theme_stylebox_override("panel", st)
	bar_box.anchor_left = 0.5
	bar_box.anchor_right = 0.5
	bar_box.offset_left = -260
	bar_box.offset_right = 260
	bar_box.offset_top = 160
	bar_box.visible = false
	cl.add_child(bar_box)
	var v := VBoxContainer.new()
	bar_box.add_child(v)
	bar_lbl = Label.new()
	bar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if main.font_bold:
		bar_lbl.add_theme_font_override("font", main.font_bold)
	bar_lbl.add_theme_font_size_override("font_size", 18)
	bar_lbl.add_theme_color_override("font_color", Color(1, 0.88, 1))
	v.add_child(bar_lbl)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(500, 20)
	bar.show_percentage = false
	bar.max_value = 1.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.02, 0.06)
	bg.set_corner_radius_all(6)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.7, 0.3, 1.0)
	fg.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	v.add_child(bar)


## spaet_mega.gd: rest = ganze Geschichte (1..0), teil = 0..1 von dem, was gerade dran ist
func leiste(rest: float, was: String, teil: float) -> void:
	var s := _mega()
	var lp: Node3D = main.local_player
	if headless or s.is_empty() or lp == null or bar == null:
		return
	if main._flat(lp.global_position).distance_to(main._flat(s.pos)) > float(s.r) + 42.0:
		return
	bar_t = 5.0
	bar.value = 1.0 - teil
	bar_lbl.text = "%s   ·   %s" % [tr(was), tr("ganz geschafft: %d %%") % int((1.0 - rest) * 100.0)]


# ---------------------------------------------------------------- Sieg, Sterne, Denkmal

## Host: jeder Treffer am Mega-Baum merkt sich den Namen (fuer den Stern "alle haben mitgehauen")
func on_mega_hit(peer: int) -> void:
	var p: Node3D = main._player(peer)
	if p == null:
		return
	var hit: Array = main.prog.get("mega_hit", [])
	if not p.player_name in hit:
		hit.append(p.player_name)
		main.prog["mega_hit"] = hit


static func stern_stunden(runde: int) -> int:
	return STERN_STUNDEN[clampi(runde, 1, STERN_STUNDEN.size()) - 1]


func stars_for(names: Array, hit: Array, secs: float, runde: int) -> int:
	var all_hit := not names.is_empty()
	for n in names:
		if not n in hit:
			all_hit = false
	return 1 + (1 if all_hit else 0) + (1 if secs < stern_stunden(runde) * 3600.0 else 0)


## Host: wie lange spielt jeder in dieser Runde mit? main.prog.runde_zeit {Name: Sekunden}
func _dabei_zaehlen(sek: float) -> void:
	if not main.prog.get("runde_zeit") is Dictionary:
		main.prog["runde_zeit"] = _von_frueher()
	for p in main.players_node.get_children():
		if p.bekannt() and not p.schlaeft():
			main.prog.runde_zeit[p.player_name] = float(main.prog.runde_zeit.get(p.player_name, 0.0)) + sek


## Eine Runde, die schon vor Update 197 lief: Wer in ihr Bäume gefällt hat, war dabei (stat0: Zahlen vom Anfang der Runde)
func _von_frueher() -> Dictionary:
	var d := {}
	var r = main.prog.get("runde")
	var alt: Dictionary = r.get("stat0", {}) if r is Dictionary else {}
	if main.season == 1 or not alt.is_empty():
		for nm in main.stats:
			if not str(nm).begins_with("_") and float(main.stats[nm].get("baeume", 0)) - float(alt.get(nm, [0])[0]) >= 20.0:
				d[nm] = MITGESPIELT
	return d


## Alle, die in dieser Runde wirklich mitgespielt haben, die fleißigsten zuerst. Auch wer heute nicht da ist
func mitgespielt() -> Array:
	var z: Dictionary = main.prog.get("runde_zeit", {}) if main.prog.get("runde_zeit") is Dictionary else {}
	var hit: Array = main.prog.get("mega_hit", [])
	var l: Array = z.keys().filter(func(n): return float(z[n]) >= MITGESPIELT or n in hit)
	l.sort_custom(func(a, b): return float(z[a]) > float(z[b]))
	return l + hit.filter(func(n): return not n in l)


## Host: Mega-Baum gefallen -> Eintrag ins Denkmal
func on_win(who: String) -> void:
	var names := mitgespielt()
	var da: Array = main.players_node.get_children().map(func(p): return p.player_name)
	if names.is_empty():
		names = da
	var secs := float(main.prog.get("saison_s", 0.0))
	var st := stars_for(names.filter(func(n): return n in da), main.prog.get("mega_hit", []), secs, main.season)  # wer fehlt oder eben erst kam, kostet keinen Stern
	var d: Array = main.prog.get("denkmal", [])
	d.append({"s": main.season, "w": who, "n": ", ".join(names), "st": st, "h": snappedf(secs / 3600.0, 0.1), "e": main.draussen.spaet.dinge[25].ende()})
	if d.size() > 20:
		d.remove_at(0)
	main.prog["denkmal"] = d
	main.draussen.insel.runde.gewonnen()  # Update 166: Sonderregeln
	main.sync_prog.rpc(main.prog)


func on_season() -> void:
	main.prog["saison_s"] = 0.0
	main.prog["mega_hit"] = []
	main.prog["runde_zeit"] = {}


func last_entry() -> Dictionary:
	var d: Array = main.prog.get("denkmal", [])
	return d.back() if not d.is_empty() else {}


func star_text(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(3 - n)


# ---------------------------------------------------------------- Endflug und Abspann

func start_flight() -> void:
	if headless or main.local_player == null:
		main.open_overlay.call_deferred("ende")
		return
	await get_tree().create_timer(4.0 if main.draussen.spaet.dinge[25].friedlich() else 17.0).timeout  # erst sieht man ihn fallen (oder die Lichter angehen)
	while main.funktionen.im_lied():  # wer gerade in der Band spielt, darf das Lied noch zu Ende bringen
		await get_tree().create_timer(1.0).timeout
	if not main.won:  # die anderen haben schon die neue Runde angefangen
		return
	var s := _mega()
	var mp: Vector3 = main.mega_pos() if s.is_empty() else main._flat(s.pos)
	flug_cam = Camera3D.new()
	flug_cam.fov = 70.0
	flug_cam.far = 2000.0
	add_child(flug_cam)
	flug_cam.make_current()
	flug_t = 0.0
	main.eigenklang.abspann()
	main.ui_root.visible = false  # nur Bild und Abspann
	_build_credits()
	flug_tw = create_tween()
	flug_tw.tween_method(func(t: float):
		var a := 0.6 + t * TAU * 0.85
		var rad := lerpf(75.0, 185.0, t)
		flug_cam.global_position = mp + Vector3(cos(a) * rad, lerpf(18.0, 120.0, t), sin(a) * rad)
		flug_cam.look_at(mp + Vector3(0, lerpf(40.0, 70.0, t) if not s.is_empty() else 6.0, 0)), 0.0, 1.0, FLUG_S).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	flug_tw.tween_callback(_end_flight)


func _build_credits() -> void:
	credits = CanvasLayer.new()
	credits.layer = 60
	add_child(credits)
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credits.add_child(shade)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	v.position = Vector2(0, vs.y)
	v.size = Vector2(vs.x, 0)
	credits.add_child(v)
	var e := last_entry()
	var lines := [
		[54, Color(1, 0.85, 0.3), "TREE'S A CROWD"],
		[30, Color(1, 1, 1), "Runde %d geschafft!" % main.season],
		[40, Color(1, 0.9, 0.4), star_text(int(e.get("st", 1)))],
		[22, Color(0.85, 1, 0.8), "Letzter Schlag: %s" % (main.ende_who if main.ende_who != "" else "ihr alle")],
		[26, Color(1, 0.85, 0.3), "Die Holzfäller"],
		[22, Color(1, 1, 1), str(e.get("n", main.local_player.player_name))],
		[26, Color(1, 0.85, 0.3), "Was ihr geschafft habt"],
		[20, Color(1, 1, 1), "%s Geld verdient" % main.fmt(main.season_earned)],
		[20, Color(1, 1, 1), "%d Bosse besiegt  ·  %d Einträge im Sammelbuch" % [main.trophies.size(), main.prog.get("book", {}).size()]],
		[20, Color(1, 1, 1), "%d von %d Sammleräxten  ·  %.1f Stunden in dieser Runde" % [main.aexte.owned().size(), main.aexte.SAMMEL.size(), float(e.get("h", 0.0))]],
		[26, Color(1, 0.85, 0.3), "Mit dabei"],
		[20, Color(1, 1, 1), "Fritz und seine Band  ·  die Affen und ihr König  ·  Gnom Gustav\nLumi die Fee  ·  alle Helfer  ·  die Katzen  ·  10 Gummienten"],
		[26, Color(1, 0.85, 0.3), "Sterne"],
		[18, Color(0.9, 0.9, 0.9), "★ Mega-Baum geschafft   ★ alle haben mitgehauen   ★ schneller als %d Stunden" % stern_stunden(main.season)],
		[34, Color(1, 0.85, 0.3), "Danke fürs Spielen!"],
		[18, Color(0.8, 0.8, 0.8), "Euer Name steht jetzt auf dem Denkmal im Camp."],
	]
	for L in lines:
		var l := Label.new()
		l.text = L[2]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # viele Namen passen nicht in eine Zeile
		if main.font_bold:
			l.add_theme_font_override("font", main.font_bold)
		l.add_theme_font_size_override("font_size", L[0])
		l.add_theme_color_override("font_color", L[1])
		l.add_theme_constant_override("outline_size", 8)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		v.add_child(l)
	halten = main.tor.Halten.new()
	skip = main.tor.neues_brett("Halten: überspringen" if main.mobile else "[Leertaste] halten: überspringen", 16)
	skip.position = Vector2(vs.x - 24, vs.y - 48) - Vector2(skip.custom_minimum_size.x, 0)
	credits.add_child(skip)
	var tw := v.create_tween()
	tw.tween_interval(0.1)
	tw.tween_callback(func(): v.size.y = 0)
	tw.tween_property(v, "position:y", -900.0, FLUG_S - 0.3)


func _unhandled_key_input(event: InputEvent) -> void:
	if flug_t >= 0.0 and halten and halten.druck(event, false):
		get_viewport().set_input_as_handled()


func _end_flight() -> void:
	if flug_t < 0.0:
		return
	flug_t = -1.0
	if flug_tw and flug_tw.is_valid():
		flug_tw.kill()
	main.ui_root.visible = true
	if is_instance_valid(credits):
		credits.queue_free()
	if is_instance_valid(flug_cam):
		flug_cam.queue_free()
	if main.local_player and main.local_player.cam:
		main.local_player.cam.make_current()
	if main.won:
		main.open_overlay("ende")


# ---------------------------------------------------------------- Denkmal [E]

func target(pos: Vector3) -> Array:
	return ["denkmal"] if Vector2(pos.x, pos.z).distance_to(Vector2(DENKMAL_POS.x, DENKMAL_POS.z)) < 3.4 else []


func fill() -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "DENKMAL"
	var body: VBoxContainer = main.overlay_body
	var d: Array = main.prog.get("denkmal", [])
	if d.is_empty():
		var k: PanelContainer = g.kachel(body, "st_denkmal", main.guistil.GOLD, "Noch leer", "Geht den Waldweg bis zum Mega-Baum, dann steht euer Name hier.", [], "card_off")
		g.balken(g.spalte(k), mini(main.unlocked_zone, main.MAX_ZONE), main.MAX_ZONE, "Zone %d / %d" % [mini(main.unlocked_zone, main.MAX_ZONE), main.MAX_ZONE])
	for i in range(d.size() - 1, -1, -1):
		var e: Dictionary = d[i]
		g.kachel(body, "f_pokal", main.guistil.GOLD, "Runde %d   %s" % [int(e.get("s", 1)), star_text(int(e.get("st", 1)))],
			"[b]%s[/b]\n%s\nLetzter Schlag: %s\nGeschafft in %s Stunden" % [g.roh(str(e.get("n", ""))), tr("Der Mega-Baum steht noch. Oben wohnen die Tiere.") if e.get("e", "") == "stehen" else tr("Der Mega-Baum ist gefallen."), g.roh(str(e.get("w", ""))), main.SPRACHE.komma("%.1f" % float(e.get("h", 0.0)))], [], "card_max" if i == d.size() - 1 else "card")
	g.kachel(body, "f_stern", main.guistil.GOLD, "So gibt es Sterne", "1. Mega-Baum geschafft\n2. Alle haben mitgehauen\n3. Diese Runde in unter %d Stunden geschafft" % stern_stunden(main.season), [])


## Fuer die Karte [M]: wie weit bis zum Ende
func progress_text() -> String:
	var z: int = main.unlocked_zone
	if main.won:
		return "Mega-Baum geschafft! Neue Runde am Steinaltar."
	if z < main.MAX_ZONE:
		return "Noch %d Zonen bis zum Mega-Baum  (%d %%)" % [main.MAX_ZONE - z, int(100.0 * z / main.MAX_ZONE)]
	return "Der Mega-Baum wartet! Ihr habt %d %% geschafft." % int(100.0 - 100.0 * main.draussen.spaet.dinge[25]._rest())
