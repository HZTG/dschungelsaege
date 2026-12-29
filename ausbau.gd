extends Node
## Ausbau-Show (Adrian: "Upgrades mit Wow-Moment an der Station selbst"): wird etwas verbessert, fällt das neue Teil
## sichtbar an seinen Platz (Staub, Funken, Wumms, Konfetti), alle in der Nähe sehen es. Wer gekauft hat, bekommt
## einen kurzen Kamera-Blick darauf (unter 2 Sekunden, jede Taste oder jeder Klick bricht ab).
## Eine Show für alle Stationen, aber jede hat eigene Teile (art/ausbau.py -> models/ausbau.glb):
## - Stufe 2-5 einer Station: ihr eigenes Gerät neben der Station (stationen._deko), dahinter die Ausbau-Wand mit Sternen
## - kleine Stufen (Mühle, Rucksack, Magnet, Paco): Sägeblatt, Beutel, Magnet, Feder an der Wand
## - Erz-Bank: Werkzeuge am Brett, Ur-Altar: Talent-Steine im Ring, Ewiger Hain: Tor, Zone: die Hecke kippt um
## - mein Baum (Juwelen), Außenposten, Kapi-Stall und Helfer-Dorf rufen herein() mit ihren eigenen Teilen
## Kein eigenes Netz nötig: jeder Spieler sieht am ohnehin synchronen Stand, dass eine Stufe dazugekommen ist.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/ausbau.glb"
## Je Station die Teile für Stufe 2, 3, 4, 5: [Modell, Name im Fenster]
const TEILE := {
	"schmiede": [["Schmiede2", "Kohle-Kiste"], ["Schmiede3", "Zangen-Ständer"], ["Schmiede4", "Großer Blasebalg"], ["Schmiede5", "Goldener Amboss"]],
	"rucksack": [["Rucksack2", "Stoffballen-Regal"], ["Rucksack3", "Leder-Rahmen"], ["Rucksack4", "Nähmaschine"], ["Rucksack5", "Riesen-Rucksack"]],
	"muehle": [["Muehle2", "Späne-Karre"], ["Muehle3", "Bretter-Stapel"], ["Muehle4", "Stamm-Kran"], ["Muehle5", "Goldenes Sägeblatt"]],
	"garage": [["Garage2", "Reifen-Stapel"], ["Garage3", "Werkzeug-Wagen"], ["Garage4", "Zapfsäule"], ["Garage5", "Goldener Motor"]],
	"werkbank": [["Werkbank2", "Leim-Fass"], ["Werkbank3", "Sägebock"], ["Werkbank4", "Drechselbank"], ["Werkbank5", "Goldener Hammer"]],
	"huette": [["Huette2", "Stiefel-Regal"], ["Huette3", "Wasserpumpe"], ["Huette4", "Suppen-Kessel"], ["Huette5", "Goldene Glocke"]],
	"trophaeen": [["Trophaeen2", "Sieger-Banner"], ["Trophaeen3", "Siegerpodest"], ["Trophaeen4", "Pokal-Vitrine"], ["Trophaeen5", "Riesen-Pokal"]],
}
const PLATZ_X := [1.6, 0.45, -0.95, -2.55]  # Stufe 2-5 am Ausbau-Platz (stationen.DEKO_PLATZ)
const WAND_Z := 1.0
## Haken-Reihen: Schlüssel -> [Station, Modell, Anzahl Haken]; ist die Reihe voll, kommt die nächste Farbe
const REIHEN := {"mill": ["muehle", "Blatt", 10], "bag": ["rucksack", "Beutel", 10], "magnet": ["garage", "Magnet", 10], "papagei": ["garage", "Feder", 6]}
const HACKE := {"spitze": "HSpitze", "nase": "HNase", "funke": "HFunke", "spuerer": "HSpuerer"}
const RUNDE := [Color(0.72, 0.74, 0.78), Color(0.85, 0.5, 0.3), Color(0.95, 0.75, 0.25), Color(0.35, 0.72, 0.42), Color(0.35, 0.6, 0.95),
	Color(0.88, 0.3, 0.28), Color(0.68, 0.42, 0.9), Color(0.4, 0.88, 0.88)]
const SICHT := 90.0        # weiter weg: Teil steht einfach da
const KLICK_MS := 6000     # so lange gilt ein Kauf als "von mir"
const RUHE_MS := 20000     # kleine Stufen derselben Sache: nur alle 20 s ein Kamera-Blick
const FLUG := 0.35
const BLICK := 1.45        # bis hier schaut die Kamera hin (mit Anflug)
const ENDE := 1.8          # Rückflug fertig: nie länger als 2 s

var alt := {}              # letzter bekannter Stand {Schlüssel: Stufe}
var acc := 0.0
var warm := 0.0            # erst nach dem Laden zählt ein Anstieg als Kauf
var bestellt := {}         # Schlüssel -> ms: diesen Kauf habe ich selbst geklickt
var geschaut := {}         # Schlüssel -> ms des letzten Kamera-Blicks
var runde_mats := {}
var teile_mesh := {}       # "Modell|Runde" -> Mesh
var staub: Array = []
var funken: Array = []
var fx_i := 0
var kam: Camera3D
var kam_an := false
var kam_t := 0.0           # Sekunden seit Beginn des Blicks
var kam_von := Transform3D()
var kam_zu := Transform3D()
var kam_fov := 70.0
var kam_schnitt := false   # weit weg: harter Schnitt statt Flug


# ================================================================ Teile

func teil_name(st: String, stufe: int) -> String:
	return TEILE[st][stufe - 2][1] if TEILE.has(st) and stufe >= 2 and stufe <= 5 else ""


## Bild des Teils fürs Fenster
func icon(st: String, stufe: int) -> String:
	return "au_" + str(TEILE[st][clampi(stufe, 2, 5) - 2][0]).to_lower() if TEILE.has(st) else "st_" + st


func _mi(mesh: Mesh, parent: Node3D, pos: Vector3, ry := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = ry
	parent.add_child(mi)
	return mi


## Haken-Teil in der Farbe seiner Runde (Mesh und Material je Farbe nur einmal)
func _runden_mesh(modell: String, runde: int) -> Mesh:
	runde = mini(runde, RUNDE.size() - 1)
	var key := "%s|%d" % [modell, runde]
	if teile_mesh.has(key):
		return teile_mesh[key]
	var m: Mesh = main.glb_mesh(GLB, modell).duplicate()
	m.set_meta("quelle", main.glb_mesh(GLB, modell).resource_path)  # dieselben Ecken: netze.gd holt sie nicht noch einmal
	for si in m.get_surface_count():
		var sm := m.surface_get_material(si) as StandardMaterial3D
		if sm and sm.resource_name.begins_with("Stufe"):
			var mk := "%s|%d" % [sm.resource_name, runde]
			if not runde_mats.has(mk):
				var neu: StandardMaterial3D = sm.duplicate()
				neu.albedo_color = RUNDE[runde]
				runde_mats[mk] = neu
			m.surface_set_material(si, runde_mats[mk])
	teile_mesh[key] = m
	return m


## aus stationen._deko: Wand mit Sternen und alle Teile bis Stufe lv
func station_bauen(st: String, deko: Node3D, lv: int) -> void:
	var wand := deko.get_node_or_null("Wand") as Node3D
	if wand == null:
		wand = Node3D.new()
		wand.name = "Wand"
		deko.add_child(wand)
		_mi(main.glb_mesh(GLB, "Wand"), wand, Vector3(0, 0, WAND_Z))
		var l := Label3D.new()
		l.name = "Schild"
		l.font = main.font_bold
		l.font_size = 44
		l.pixel_size = 0.0048
		l.line_spacing = -10.0
		l.modulate = Color(0.28, 0.15, 0.05)
		l.outline_size = 0
		l.position = Vector3(-0.6, 2.62, WAND_Z - 0.09)
		l.rotation.y = PI
		wand.add_child(l)
	(wand.get_node("Schild") as Label3D).text = "%s\n%s" % [str(main.BUILDINGS[st].name).to_upper(), "★".repeat(lv) + "☆".repeat(5 - lv)]
	for i in 4:
		if lv >= i + 2:
			_mi(main.glb_mesh(GLB, TEILE[st][i][0]), deko, Vector3(PLATZ_X[i], 0, 0)).name = "Teil%d" % (i + 2)
			_mi(main.glb_mesh("res://models/baustelle.glb", "An_%s%d" % [st, i + 2]), deko, Vector3.ZERO).name = "Anbau%d" % (i + 2)  # Update 149: Dach, Stockwerk, Turm, Krone
	if lv >= 2 and not headless:
		var li := OmniLight3D.new()  # die Ecke leuchtet warm (wie vorher die Laterne)
		li.light_color = Color(1, 0.75, 0.4)
		li.omni_range = 5.0
		li.light_energy = 0.9
		li.position = Vector3(1.2, 2.3, -0.5)
		li.distance_fade_enabled = true
		li.distance_fade_begin = 45.0
		li.distance_fade_length = 15.0
		deko.add_child(li)


## aus stationen.ausbau_fx (bei allen): das frisch gebaute Teil fällt an seinen Platz
func station_show(st: String, lv: int) -> void:
	var t: Dictionary = main.stationen.tische.get(st, {})
	if t.is_empty():
		return
	var teil := (t.deko as Node3D).get_node_or_null("Teil%d" % lv) as Node3D
	if teil:
		herein([teil], "st_" + st, "%s  %s" % [teil_name(st, lv), "★".repeat(lv)])


# ================================================================ Kleine Stufen: Stand beobachten

func _stand() -> Dictionary:
	var d := {"mill": main.mill_level, "bag": main.bag_level, "magnet": main.magnet_level, "papagei": main.papagei_lvl(),
		"hain": 1 if main.hain_open else 0, "zone": main.unlocked_zone, "dorf": main.dorf_lvl()}
	if main.welt6:
		for k in HACKE:
			d["h_" + k] = main.welt6.hacke.upg(k)
	for k in main.TALENTS:
		d["t_" + k] = main.tal(k)
	return d


func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if kam_an:
		kam_t += delta
		_kam_tick()
	warm += delta
	acc -= delta
	if acc > 0.0:
		return
	acc = 0.15
	abgleich(warm > 2.0)


## Was ist dazugekommen? Genau eine Stufe mehr = gekauft (Show), alles andere (Laden, neue Saison) = still hinstellen
func abgleich(show: bool) -> void:
	var neu := _stand()
	for k in neu:
		var v := int(neu[k])
		if alt.has(k) and int(alt[k]) == v:
			continue
		if _aufstellen(k, v, show and alt.has(k) and v == int(alt[k]) + 1):
			alt[k] = v


## false = der Ort steht noch nicht, später nochmal
func _aufstellen(k: String, v: int, show: bool) -> bool:
	if k == "zone":
		if show:
			_hecke_kippt(v)
		return true
	if k == "dorf":
		if show:
			main._dorf_visual()
			herein(main.dorf_nodes, k)
		return true
	if k == "hain":
		var tor := main.get_node_or_null("HainTor") as Node3D
		if tor and v == 0:
			tor.queue_free()
		elif tor == null and v > 0:
			tor = _mi(main.glb_mesh(GLB, "HainTor"), main, main.HAIN_POS + Vector3(main.HAIN_HALF + 1.0, 0, 0), -PI / 2)
			tor.name = "HainTor"
			var l := Label3D.new()
			l.font = main.font_bold
			l.text = "EWIGER HAIN"
			l.font_size = 56
			l.pixel_size = 0.006
			l.modulate = Color(0.28, 0.15, 0.05)
			l.outline_size = 0
			l.position = Vector3(0, 2.95, -0.24)
			l.rotation.y = PI
			tor.add_child(l)
			if show:
				herein([tor], k, "Ewiger Hain offen!")
		return true
	var p := _ort(k)
	if p == null:
		return false
	var halter := p.get_node_or_null("Ausbau_" + k) as Node3D
	if halter == null:
		halter = Node3D.new()
		halter.name = "Ausbau_" + k
		p.add_child(halter)
	for c in halter.get_children():
		halter.remove_child(c)
		c.queue_free()
	var frisch: Node3D = null
	if REIHEN.has(k):
		var n: int = REIHEN[k][2]
		for i in mini(v, n):
			var mi := _mi(_runden_mesh(REIHEN[k][1], (v - 1 - i) / n), halter, _haken(k, i))
			if i == (v - 1) % n:
				frisch = mi
	elif v > 0 and k.begins_with("h_"):  # am Brett der Erz-Bank
		var i: int = HACKE.keys().find(k.substr(2))
		frisch = _mi(_runden_mesh(HACKE[k.substr(2)], v - 1), halter, Vector3(-1.05 + i * 0.45, 2.05, 0.53))
	elif v > 0:  # Talent-Stein im Ring um den Ur-Altar, die Treppe zum Camp (+Z) bleibt frei
		var i: int = main.TALENTS.keys().find(k.substr(2))
		var a := deg_to_rad(150.0 + i * 30.0)
		var voll := float(v) / float(main.TALENTS[k.substr(2)].max)
		frisch = _mi(_runden_mesh("TalentStein", int(voll * 7.0)), halter, Vector3(-cos(a) * 4.0, 0.3, sin(a) * 4.0), atan2(cos(a), -sin(a)))
		frisch.scale = Vector3.ONE * (0.8 + 0.5 * voll)
	if show and frisch:
		herein([frisch], k)
	return true


func _ort(k: String) -> Node3D:
	if REIHEN.has(k):
		var t: Dictionary = main.stationen.tische.get(REIHEN[k][0], {}) if main.stationen else {}
		return (t.deko as Node3D).get_node_or_null("Wand") as Node3D if not t.is_empty() else null
	if k.begins_with("h_"):
		return main.welt6.hacke.bank
	return main.station_nodes.get("altar")


func _haken(k: String, i: int) -> Vector3:
	if k == "papagei":  # Federn stecken links und rechts vom Schild auf der Wand
		return Vector3([1.75, 1.25, 0.75, -1.95, -2.45, -2.95][i], 2.18, WAND_Z)
	return Vector3(1.74 - i * 0.52, 2.12, WAND_Z - 0.06)


## Zone offen: wo man gerade an der Hecke steht, kippen drei Hecken-Stücke nach außen und versinken
func _hecke_kippt(z: int) -> void:
	var lp = main.local_player
	if headless or lp == null or z < 2:
		return
	var zu: Vector3 = main._flat(lp.global_position - main.CENTER)
	var a := atan2(zu.z, zu.x)
	var r: float = main.ZR[z - 1]
	var mitte: Vector3 = main.grenze(a, r)
	if mitte.distance_to(main._flat(lp.global_position)) > SICHT:
		return
	var aus := Vector3(cos(a), 0, sin(a))
	for i in 3:
		var mi := _mi(main.glb_mesh("res://models/hecke.glb", "Hecke%d" % i), main, main.grenze(a + (i - 1) * 6.0 / r, r) + Vector3(0, -0.25, 0), atan2(-aus.x, -aus.z))
		var tw := mi.create_tween()
		tw.tween_interval(0.12 * i)
		tw.tween_property(mi, "rotation:x", -PI * 0.5, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			_wumms(mi.global_position + aus * 3.0, 3.0)
			main.chips(mi.global_position + aus * 3.0 + Vector3(0, 0.8, 0), main.ZONES[z].leaf, 24))
		tw.tween_property(mi, "position:y", -3.0, 0.8).set_delay(0.5).set_ease(Tween.EASE_IN)
		tw.tween_callback(mi.queue_free)
	main.play_sfx("knack", mitte, 0.0, 0.8)


# ================================================================ Die Show

## Mein Klick: der Blick der Kamera gehört mir (upgfenster.gd, alte Blätter, Kapi-Stall)
func bestellen(key: String) -> void:
	bestellt[key] = Time.get_ticks_msec()


## Teile (stehen schon fertig an ihrem Platz) fallen von oben herein. Läuft auf jedem Rechner für sich.
## vorn: Richtung, aus der man am besten schaut (Standard: Vorderseite -Z des ersten Teils)
func herein(teile: Array, key: String, text := "", vorn := Vector3.ZERO) -> void:
	var da := teile.filter(func(t): return is_instance_valid(t) and t is Node3D and t.is_inside_tree() and not t.is_queued_for_deletion())
	var cam: Camera3D = main.get_viewport().get_camera_3d() if not headless else null
	if da.is_empty() or cam == null:
		return
	var box := _welt_box(da)
	var mitte := box.get_center()
	var ich: bool = Time.get_ticks_msec() - int(bestellt.get(key, -KLICK_MS)) < KLICK_MS
	bestellt.erase(key)
	if not ich and cam.global_position.distance_to(mitte) > SICHT:
		return
	var groesse := maxf(box.size.y, maxf(box.size.x, box.size.z))
	if vorn == Vector3.ZERO:
		vorn = -(da[0] as Node3D).global_basis.z
	if ich:
		_blick(key, mitte, groesse, main._flat(vorn).normalized(), text != "")
	for i in da.size():
		_fallen(da[i], (0.3 if kam_an else 0.05) + minf(i * 0.12, 0.6), text if i == 0 else "", box if i == 0 else AABB())


func _welt_box(teile: Array) -> AABB:
	var out := AABB()
	for t in teile:
		var mis: Array = t.find_children("*", "MeshInstance3D", true, false)
		if t is MeshInstance3D:
			mis.append(t)
		for mi in mis:
			if mi.mesh:
				var b: AABB = mi.global_transform * mi.get_aabb()
				out = b if out.size == Vector3.ZERO else out.merge(b)
	return out if out.size != Vector3.ZERO else AABB(teile[0].global_position - Vector3.ONE * 0.5, Vector3.ONE)


func _fallen(n: Node3D, warte: float, text: String, box: AABB) -> void:
	var ziel: Transform3D = n.get_meta("show_ziel", n.transform)  # fällt es gerade noch, zählt der echte Platz
	n.set_meta("show_ziel", ziel)
	if n.has_meta("show_tw"):
		(n.get_meta("show_tw") as Tween).kill()
	var b := box if box.size != Vector3.ZERO else _welt_box([n])
	var klein := b.size.length() < 1.2
	var hoch := 1.6 if klein else 4.5
	n.transform = Transform3D(ziel.basis.rotated(Vector3(1, 0, 0.4).normalized(), 0.35), ziel.origin + Vector3(0, hoch, 0))
	n.visible = false
	var tw := n.create_tween()
	n.set_meta("show_tw", tw)
	tw.tween_interval(warte)
	tw.tween_callback(func():
		n.visible = true
		main.play_sfx("schwung", b.get_center(), -7.0, 1.1))
	tw.tween_property(n, "transform", ziel, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		n.remove_meta("show_ziel")
		n.remove_meta("show_tw")
		_wumms(b.get_center() if klein else Vector3(b.get_center().x, b.position.y + 0.1, b.get_center().z), maxf(b.size.x, b.size.z), klein)
		if text != "":
			main.confetti_at(b.get_center() + Vector3(0, b.size.y * 0.5 + 0.3, 0))
			main.float_text(b.get_center() + Vector3(0, b.size.y * 0.5 + 0.5, 0), text, Color(1, 0.85, 0.3), 56)
			main.play_sfx("fanfare", b.get_center(), -4.0)
		else:
			main.play_sfx("pling", b.get_center(), -4.0, 1.2))
	tw.tween_property(n, "scale", ziel.basis.get_scale() * Vector3(1.14, 0.78, 1.14), 0.07)  # setzt sich
	tw.tween_property(n, "scale", ziel.basis.get_scale(), 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Aufschlag: Staubring, Funken, Rumms
func _wumms(pos: Vector3, breite: float, klein := false) -> void:
	if staub.is_empty():
		for i in 3:
			staub.append(_emitter(false))
			funken.append(_emitter(true))
	fx_i = (fx_i + 1) % staub.size()
	var s: CPUParticles3D = staub[fx_i]
	s.emission_ring_radius = clampf(breite * 0.5, 0.15, 2.5)
	s.emission_ring_inner_radius = s.emission_ring_radius * 0.7
	s.scale_amount_min = 0.35 if klein else 0.9
	s.scale_amount_max = 0.6 if klein else 1.7
	s.global_position = pos
	s.restart()
	var f: CPUParticles3D = funken[fx_i]
	f.global_position = pos + Vector3(0, 0.15, 0)
	f.restart()
	main.play_sfx("klopf" if klein else "bumm", pos, -2.0, 1.0 if klein else 1.25)
	main.play_sfx("amboss", pos, -8.0, 1.3)
	if not klein:
		main._shake_near(pos, 0.3, 16.0)


func _emitter(funke: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.95
	p.set_meta("perf", true)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bm := BoxMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var c := Curve.new()
	c.add_point(Vector2(0, 0.6))
	c.add_point(Vector2(0.25, 1.0))
	c.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = c
	p.angular_velocity_min = -200.0
	p.angular_velocity_max = 200.0
	if funke:
		bm.size = Vector3(0.05, 0.05, 0.16)
		m.albedo_color = Color(1.0, 0.8, 0.35)
		p.amount = 30
		p.lifetime = 0.75
		p.particle_flag_align_y = true
		p.direction = Vector3.UP
		p.spread = 75.0
		p.initial_velocity_min = 3.0
		p.initial_velocity_max = 6.5
		p.gravity = Vector3(0, -13, 0)
	else:
		bm.size = Vector3.ONE * 0.22
		m.albedo_color = Color(0.82, 0.72, 0.56, 0.75)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		p.amount = 34
		p.lifetime = 0.9
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_height = 0.1
		p.direction = Vector3.UP
		p.spread = 80.0
		p.initial_velocity_min = 0.6
		p.initial_velocity_max = 1.6
		p.radial_accel_min = 3.0
		p.radial_accel_max = 6.0
		p.damping_min = 2.0
		p.damping_max = 3.0
		p.gravity = Vector3(0, 0.5, 0)
	bm.material = m
	p.mesh = bm
	main.add_child(p)
	return p


# ================================================================ Kamera-Blick

func schaut_gerade() -> bool:
	return kam_an


func _blick(key: String, ziel: Vector3, groesse: float, vorn: Vector3, gross: bool) -> void:
	var lp = main.local_player
	var jetzt := Time.get_ticks_msec()
	if kam_an or lp == null or lp.cam == null or not lp.cam.current:
		return  # Amboss, Kleiderschrank, Zuschauen ...: eigene Kamera nicht stören
	if not gross and jetzt - int(geschaut.get(key, -RUHE_MS)) < RUHE_MS:
		return
	geschaut[key] = jetzt
	if kam == null:
		kam = Camera3D.new()
		kam.far = 400.0
		main.add_child(kam)
	kam_von = lp.cam.global_transform
	kam_fov = lp.cam.fov
	var ort := _kam_platz(ziel, groesse, vorn)
	kam_zu = Transform3D(Basis(), ort).looking_at(ziel, Vector3.UP)
	var frei: bool = main.get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(kam_von.origin, ort, 1)).is_empty()
	kam_schnitt = not frei or kam_von.origin.distance_to(ort) > 16.0
	kam_an = true
	kam_t = 0.0
	lp.cam.visible = false  # Axt und Hände hängen an der Kamera des Spielers
	if main.upgf:
		main.upgf.pause(true)
	_kam_tick()
	kam.current = true


## Freie Sicht aufs Teil: von vorn, sonst weiter zur Seite
func _kam_platz(ziel: Vector3, groesse: float, vorn: Vector3) -> Vector3:
	var abst := clampf(groesse * 1.3 + 1.8, 2.4, 9.0)
	var raum: PhysicsDirectSpaceState3D = main.get_viewport().world_3d.direct_space_state
	var erst := Vector3.INF
	for w in [0.35, -0.35, 0.0, 0.8, -0.8, 1.3, -1.3, 1.9, -1.9, 2.5, -2.5, PI]:
		var p: Vector3 = ziel + vorn.rotated(Vector3.UP, w) * abst + Vector3(0, abst * 0.32, 0)
		if erst == Vector3.INF:
			erst = p
		if raum.intersect_ray(PhysicsRayQueryParameters3D.create(p, ziel, 1)).is_empty() and not main._tree_near(p, 0.9):
			return p
	return erst


func _kam_tick() -> void:
	var lp = main.local_player
	var t := kam_t
	if t >= ENDE or lp == null or not is_instance_valid(lp) or lp.cam == null:
		blick_ende()
		return
	var f := 1.0  # 0 = Spieler-Kamera, 1 = am Teil
	if kam_schnitt:
		if t > BLICK:
			blick_ende()
			return
		kam.global_transform = kam_zu.translated(kam_zu.basis.z * (0.5 - 0.35 * t))  # ganz langsam heran
	else:
		f = smoothstep(0.0, FLUG, t) * (1.0 - smoothstep(BLICK, ENDE, t))
		var zurueck: Transform3D = lp.cam.global_transform if t > BLICK else kam_von
		kam.global_transform = zurueck.interpolate_with(kam_zu, f)
	kam.fov = lerpf(kam_fov, 55.0, f)


func blick_ende() -> void:
	if not kam_an:
		return
	kam_an = false
	var lp = main.local_player
	if lp and is_instance_valid(lp) and lp.cam:
		lp.cam.visible = true
		lp.cam.current = true
	if main.upgf:
		main.upgf.pause(false)


## Überspringen: jede Taste, jeder Klick. Laufen geht direkt weiter, alles andere löst nicht noch etwas aus.
func _input(event: InputEvent) -> void:
	if not kam_an or not event.is_pressed() or event.is_echo() or not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch):
		return
	blick_ende()
	for a in ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint"]:
		if InputMap.has_action(a) and event.is_action(a):
			return
	get_viewport().set_input_as_handled()


# ================================================================ Prüfung

func selbsttest() -> Array:
	var f := []
	for st in main.stationen.KAT_ST:
		if not TEILE.has(st) or TEILE[st].size() != 4:
			f.append("ausbau-teile " + st)
			continue
		for t in TEILE[st]:
			if main.glb_mesh(GLB, t[0]) == null:
				f.append("ausbau-modell " + str(t[0]))
	var war := [main.mill_level, main.prog.get("papagei", 0), main.talents.duplicate()]
	main.mill_level = 0
	abgleich(false)
	main.mill_level = 13
	main.prog.papagei = 2
	main.talents["axt"] = 3
	abgleich(false)
	var wand := _ort("mill")
	if wand == null or wand.get_node("Ausbau_mill").get_child_count() != 10 or _ort("papagei").get_node("Ausbau_papagei").get_child_count() != 2 \
			or _ort("t_axt").get_node("Ausbau_t_axt").get_child_count() != 1:
		f.append("ausbau-wand")
	elif (wand.get_node("Ausbau_mill").get_child(2) as MeshInstance3D).mesh != _runden_mesh("Blatt", 1) or (wand.get_node("Ausbau_mill").get_child(3) as MeshInstance3D).mesh != _runden_mesh("Blatt", 0):
		f.append("ausbau-farbe")
	main.mill_level = war[0]
	main.prog.papagei = war[1]
	main.talents = war[2]
	abgleich(false)
	if alt.mill != main.mill_level or ENDE > 2.0:
		f.append("ausbau-stand")
	return f


## Alles voll ausgebaut (Kontrollbilder und --u109check --ausbauvoll: steckt dann etwas ineinander?)
func voll() -> void:
	main.prog.st_lvl = {}
	for st in main.stationen.KAT_ST:
		main.prog.st_lvl[st] = 5
	main.unlocked_zone = maxi(main.unlocked_zone, 4)
	main.mill_level = 14
	main.bag_level = 26
	main.magnet_level = 10
	main.hain_open = true
	main.prog.papagei = 6
	for k in main.TALENTS:
		main.talents[k] = int(main.TALENTS[k].max)
	main.welt6.hacke.daten()["upg"] = {"spitze": 3, "nase": 1, "funke": 2, "spuerer": 4}
	main.prog["lager"] = {"st": 5}
	main.prog["hausst"] = {"taverne": 5, "badehaus": 4}  # Update 204
	main.stationen.auffrischen()
	abgleich(false)


## Kontrollbilder (--ausbaubild): jede Station voll ausgebaut, dann eine ganze Show als Bildfolge
func posen() -> void:
	main.shot_posen.append(["stand", func():
		voll()
		await main.get_tree().create_timer(1.0).timeout])
	for st in main.stationen.KAT_ST:
		main.shot_posen.append(["st_" + st, func():
			var dn: Node3D = main.stationen.tische[st].deko
			main._pose(dn.global_transform * Vector3(-0.6, 0.2, -5.2), dn.global_transform * Vector3(-0.6, 1.0, 0), -0.12)])
	main.shot_posen.append(["altar", func():
		var an: Node3D = main.station_nodes.altar
		main._pose(an.global_transform * Vector3(5.5, 1.0, -7.0), an.global_position, -0.25)])
	main.shot_posen.append(["bank", func():
		var bn: Node3D = main.welt6.hacke.bank
		main._pose(bn.global_transform * Vector3(0, 0.2, -3.2), bn.global_position, -0.12)])
	main.shot_posen.append(["serie", func():
		var dn: Node3D = main.stationen.tische.muehle.deko
		main.prog.st_lvl.muehle = 3
		main.stationen.auffrischen()
		main._pose(main.station_pos.muehle + (main._flat(main.CENTER - main.station_pos.muehle)).normalized() * 9.0 + Vector3(0, 0.5, 0), dn.global_position, 0.0)
		await main.get_tree().create_timer(1.0).timeout
		bestellen("st_muehle")
		main.stationen.ausbau_fx("muehle", 4)
		Engine.time_scale = 0.1  # Zeitlupe, damit auch ein langsamer Rechner jeden Moment erwischt
		var t := 0.0
		var ende := -1.0
		var i := 0
		while t < 2.4:
			await RenderingServer.frame_post_draw
			t += main.get_process_delta_time()
			if ende < 0.0 and not schaut_gerade():
				ende = t
			main.get_viewport().get_texture().get_image().save_png("user://snap_serie_%02d_%d.png" % [i, int(t * 1000.0)])
			i += 1
		Engine.time_scale = 1.0
		print("AUSBAUPOSE Kamera-Blick %.2f s" % ende)])
	main.shot_posen.append(["hain", func():
		var tor := main.get_node("HainTor") as Node3D
		main._pose(tor.global_transform * Vector3(1.0, 0.3, -7.0), tor.global_position, -0.02)])
