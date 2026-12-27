extends Node
## Update 106 "Amboss mit den Händen" (Adrian: "Waffen upgraden mit den Händen", "Waffen-Upgrades sollen sich
## besonderer anfühlen"). Kein Fenster: an der Schmiede in Ich-Sicht den ganzen Schmiede-Weg selbst machen:
##   1 Esse: Werkzeug in die Glut, mit dem Hand-Blasebalg anfachen (Klick), bis es glüht
##   2 Amboss: Axt auf den Amboss legen, mit dem Hammer im Takt schlagen (Klick, wenn der Glut-Ring klein ist)
##   3 Wassereimer: abschrecken, Dampf zischt
##   4 Schleifstein: Schneide schärfen, Funken
##   5 Hochhalten: neue Stufe sichtbar (Messing-Ringe am Stiel, eine pro Stufe in dieser Werkzeug-Art)
## Bezahlt wird erst beim Abschrecken (Esc vorher = abbrechen, nichts weg). Gut im Takt = Geld zurück (5 / 10 %).
## Hinschauen auf Amboss (Axt) oder Esse (neue Waffe) zeigt eine kleine Karte mit Kosten (stationen.fremd).
## Modell: art/stationen2.py (Amboss frei hinter der Esse, Schmiede-Hammer und Schleifstein-Scheibe als eigene Teile).

var main: Node
var headless := DisplayServer.get_name() == "headless"
const Rauch := preload("res://rauch.gd")
const GLB := "res://models/stationen2.glb"
const SCHLAEGE := 6
const TAKT := 0.62
const ERSTER := 0.9           # erster Schlag nach Beginn der Amboss-Phase
const FENSTER := 0.3          # so weit daneben zählt ein Klick noch zum Schlag
const PERFEKT := 0.07
const GUT := 0.16
const REICH := 3.6
const BLICK := 0.9
const REICH_ZU := 2.0       # "Wurfbeil ab Zone 4" nur direkt davor
# Station-lokale Punkte (Godot), passend zu art/stationen2.py (Blender (x, y, z) = Godot (x, z, -y))
const P_GLUT := Vector3(2.85, 1.33, -0.3)
const P_AMBOSS := Vector3(2.45, 1.49, 2.85)   # Oberseite Amboss
const P_WASSER := Vector3(3.9, 1.18, 2.4)
const P_STEIN := Vector3(-4.55, 1.0, 1.0)
const STEIN_R := 0.4
const KAM := {
	"esse": [Vector3(4.2, 2.0, -0.35), Vector3(2.95, 1.3, -0.3)],
	"amboss": [Vector3(2.6, 2.2, 3.8), Vector3(2.45, 1.4, 2.75)],
	"eimer": [Vector3(4.55, 2.15, 3.2), Vector3(3.85, 1.25, 2.35)],
	"stein": [Vector3(-5.85, 1.9, 1.2), Vector3(-4.6, 1.25, 1.0)],
	"zeigen": [Vector3(-5.85, 1.9, 1.2), Vector3(-4.6, 1.6, 1.0)],
}
const DAUER := {"eimer": 2.0, "stein": 2.2, "zeigen": 2.6}
const Q_TEXT := ["", "Gut geschmiedet!", "Meisterhaft!"]
const R_REL := Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1))   # rechte Faust um einen Stiel (+Y), Daumen zum Kopf
const L_REL := Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1))   # linke Faust (gespiegelt)

var st: Node3D                # Station "schmiede"
var szene: Node3D             # nur für den eigenen Ablauf sichtbar
var cam: Camera3D
var item: Node3D
var item_mi: MeshInstance3D
var glow: StandardMaterial3D
var hammer: Node3D
var h_r: MeshInstance3D
var h_l: MeshInstance3D
var balg: Node3D              # Hand-Blasebalg
var balg_deckel: Node3D
var ring: MeshInstance3D      # Glut-Ring zeigt den Takt
var ring_mat: StandardMaterial3D
var licht: OmniLight3D
var tipp: Label
var welt_hammer: MeshInstance3D
var stein_mi: MeshInstance3D
var funken: CPUParticles3D
var glut_funken: CPUParticles3D
var dampf: CPUParticles3D
var flammen: Array = []
var stufen: Node3D            # Messing-Ringe am Stiel (eigene Sicht)

var phase := ""
var pt := 0.0
var art := ""                 # "tool" / "weapon"
var hitze := 0.0
var pump_t := 9.0
var schlag_t := 9.0           # seit dem letzten Hammerschlag
var treffer: Array = []       # je Schlag 0 / 0.2 / 0.6 / 1.0
var beat := 0                 # nächster Schlag
var gesendet := false
var ergebnis := {}            # vom Host: {ok, text}
var frei := false             # Kontrollbilder: Zeit steht
var stein_dreh := 0.0         # Schleifstein dreht (auch bei anderen)
var karte_acc := 0.0
var ringe_sig := ""
var ziel := ""                # angeschaut: "tool" / "weapon" / ""
var still := false            # Host: Kauf kommt vom Amboss, keine alte Ego-Szene
var alt_pos := Vector3.ZERO
var voll := 0.0               # so lange glüht es schon ganz
var kurz_t := 0.0             # Schleifen / Veredeln: so lange läuft die kleine Szene am Stein noch
var kurz_axt: MeshInstance3D
var kurz_text := ""
const KURZ := 2.6


func aktiv() -> bool:
	return phase != ""


# ================================================================ Aufbau

func bauen() -> void:
	st = main.station_nodes.get("schmiede")
	if st == null:
		return
	welt_hammer = MeshInstance3D.new()
	welt_hammer.mesh = main.glb_mesh(GLB, "SchmiedeHammer")
	st.add_child(welt_hammer)
	stein_mi = MeshInstance3D.new()
	stein_mi.mesh = main.glb_mesh(GLB, "SchmiedeStein")
	stein_mi.position = main.glb_pos(GLB, "SchmiedeStein")
	st.add_child(stein_mi)
	funken = _partikel(Color(1.0, 0.75, 0.3), 0.018, 40, 0.55, Vector3(0, -9, 0), 2.0, 4.5)
	glut_funken = _partikel(Color(1.0, 0.5, 0.15), 0.025, 24, 1.1, Vector3(0, 1.5, 0), 0.6, 1.6)
	dampf = _partikel(Color(0.92, 0.94, 0.96, 0.6), 0.09, 50, 1.6, Vector3(0, 1.2, 0), 0.6, 1.8)
	dampf.explosiveness = 0.3
	dampf.mesh = null
	Rauch.rauchen(dampf, Color(0.92, 0.94, 0.96, 0.6), 0.45)
	if headless:
		return
	var feuer: CPUParticles3D = main.Rauch.flammen(9, 1.25, 0.1)  # Runde 210: im Tor lodert es (vorher weiße Zacken)
	feuer.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	feuer.emission_box_extents = Vector3(0.8, 0.04, 0.08)
	feuer.position = Vector3(-1.2, 0.95, -1.95)
	feuer.visibility_range_end = 90.0
	st.add_child(feuer)
	szene = Node3D.new()
	szene.name = "AmbossSzene"
	szene.visible = false
	st.add_child(szene)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.03
	szene.add_child(cam)
	item = Node3D.new()
	szene.add_child(item)
	item_mi = MeshInstance3D.new()
	item.add_child(item_mi)
	glow = StandardMaterial3D.new()
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color.BLACK
	item_mi.material_overlay = glow
	stufen = Node3D.new()
	item.add_child(stufen)
	hammer = Node3D.new()
	szene.add_child(hammer)
	var hm := MeshInstance3D.new()
	hm.mesh = main.glb_mesh("res://models/werkzeug.glb", "Hammer")
	hammer.add_child(hm)
	h_r = main.haende.neue_hand(true, szene)
	h_l = main.haende.neue_hand(true, szene)
	_balg_bauen()
	_kohlen_bauen()
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	tm.rings = 24
	tm.ring_segments = 4
	ring.mesh = tm
	ring_mat = StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(1.0, 0.6, 0.15, 0.8)
	ring_mat.no_depth_test = true
	ring.material_override = ring_mat
	szene.add_child(ring)
	licht = OmniLight3D.new()
	licht.light_color = Color(1.0, 0.5, 0.18)
	licht.omni_range = 2.2
	licht.light_energy = 0.0
	szene.add_child(licht)


func _partikel(c: Color, r: float, n: int, life: float, grav: Vector3, v0: float, v1: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.9  # 1.0 zeigt in Godot 4.4 gar nichts
	p.amount = n
	p.lifetime = life
	p.direction = Vector3(0, 1, 0)
	p.spread = 60.0
	p.initial_velocity_min = v0
	p.initial_velocity_max = v1
	p.gravity = grav
	var pm := SphereMesh.new()
	pm.radius = r
	pm.height = r * 2.0
	pm.radial_segments = 4
	pm.rings = 2
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.material = m
	p.mesh = pm
	st.add_child(p)
	return p


## Punkt 155: Kohlen auf der Glut (immer da) und Flammen (nur beim Schmieden). In der Mitte bleibt eine Mulde für die Axt
func _kohlen_bauen() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 155
	for glueht in [false, true]:
		var stueck := SphereMesh.new()
		stueck.radius = 0.075
		stueck.height = 0.12
		stueck.radial_segments = 6
		stueck.rings = 2
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.36, 0.06) if glueht else Color(0.13, 0.1, 0.1)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glueht else BaseMaterial3D.SHADING_MODE_PER_PIXEL
		stueck.material = m
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = stueck
		mm.instance_count = 44 if glueht else 100
		for i in mm.instance_count:
			var p := Vector2(rng.randf_range(-0.55, 0.62), rng.randf_range(-0.45, 0.45))
			var rand := clampf(p.length() / 0.5, 0.0, 1.0)
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.7, 1.25)),
				Vector3(P_GLUT.x - 0.05 + p.x, P_GLUT.y - 0.03 + rand * (0.03 if glueht else 0.06), P_GLUT.z + p.y)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 25.0
		st.add_child(mi)
	for i in 9:
		var kegel := CylinderMesh.new()
		kegel.top_radius = 0.0
		kegel.bottom_radius = 0.075
		kegel.height = 0.34
		kegel.radial_segments = 5
		kegel.rings = 1
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.albedo_color = Color(1.0, 0.78, 0.25) if i % 3 == 0 else Color(1.0, 0.45, 0.08)
		kegel.material = fm
		var fl := MeshInstance3D.new()
		fl.mesh = kegel
		var w := PI * 0.5 + (i / 8.0) * PI  # hinten und an den Seiten, vorn bleibt der Blick auf die Axt frei
		fl.position = P_GLUT + Vector3(cos(w) * 0.42 - 0.05, 0.12, sin(w) * 0.4)
		szene.add_child(fl)
		flammen.append(fl)


func _balg_bauen() -> void:
	balg = Node3D.new()
	szene.add_child(balg)
	var holz: StandardMaterial3D = main._mat(Color(0.55, 0.36, 0.2))
	main.pixelize_mat(holz, 0.6)
	var leder: StandardMaterial3D = main._mat(Color(0.42, 0.24, 0.12))
	var eisen: StandardMaterial3D = main._mat(Color(0.3, 0.3, 0.33))
	_teil(balg, Vector3(0.16, 0.02, 0.26), Vector3(0, -0.035, -0.13), holz)     # Unterbrett, Düse zeigt nach -Z
	_teil(balg, Vector3(0.14, 0.05, 0.2), Vector3(0, 0.0, -0.12), leder)        # Leder dazwischen
	_teil(balg, Vector3(0.03, 0.03, 0.12), Vector3(0, -0.01, -0.31), eisen)     # Düse
	balg_deckel = Node3D.new()                                                  # Oberbrett klappt an der Düse
	balg_deckel.position = Vector3(0, 0.0, -0.24)
	balg.add_child(balg_deckel)
	_teil(balg_deckel, Vector3(0.16, 0.02, 0.26), Vector3(0, 0.035, 0.11), holz)
	_teil(balg_deckel, Vector3(0.05, 0.05, 0.08), Vector3(0, 0.055, 0.25), holz)  # Griff


func _teil(p: Node3D, size: Vector3, pos: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	p.add_child(mi)


# ================================================================ Preise, Sperren, Hinschauen

func preis(k: String) -> float:
	if k == "weapon":
		return main.preis_heute(main.WEAPONS[mini(main.weapon_level, main.WEAPONS.size() - 1)].price)
	return main.tool_price()


func sperre(k: String) -> String:
	if k == "weapon":
		if main.weapon_level >= main.WEAPONS.size():
			return "Alle Waffen sind geschmiedet."
		if main.unlocked_zone < int(main.WEAPONS[main.weapon_level].zone):
			return "%s ab Zone %d." % [main.WEAPONS[main.weapon_level].name, int(main.WEAPONS[main.weapon_level].zone)]
		if main.weapon_level == 0 and main.baustellen.zonen_teil(int(main.WEAPONS[0].zone)) < main.baustellen.WAFFE_AB:
			return "Das kommt bald. Fällt erst noch ein paar Bäume."
		return ""
	if main.tool_ziel(main.tool_level) > main.up_cap():
		return "Für diese Zone fertig. In der nächsten Zone geht es weiter."
	if main.tool_ziel(main.tool_level) >= main.sbau.STUFE and not main.sbau.fertig():
		return "Die Kettensäge baust du an der Kettensägen-Bank im Viertel Handwerk."
	return ""


func name_von(k: String) -> String:
	if k == "weapon":
		return str(main.WEAPONS[mini(main.weapon_level, main.WEAPONS.size() - 1)].name)
	return main.tool_kauf_name()


func target(_pos: Vector3) -> Array:
	return ["amboss", ziel] if ziel != "" and phase == "" else []


func grund(t: Array) -> String:
	return sperre(t[1])


func prompt(t: Array) -> String:
	if sperre(t[1]) != "":
		return ""
	return {"Schleifen": "[E] Axt schleifen", "Veredeln": "[E] Axt veredeln"}.get(main.tool_schritt(main.tool_level), "[E] Neue Axt schmieden") if t[1] == "tool" else "[E] %s schmieden" % name_von("weapon")


func use(t: Array) -> void:
	starten(t[1])


func _karte() -> void:
	var s = main.stationen
	if s == null:
		return
	var k := ziel
	var p := preis(k)
	var lock := sperre(k)
	var txt := ""
	if k == "tool":
		var neu: bool = main.tool_schritt(main.tool_level) == "Neue Axt"
		txt = "[b]Amboss[/b]  ·  %s\n%s  →  [b]%s[/b]\nSchaden %s → %s%s" % ["Neue Axt schmieden" if neu else "Axt verbessern", main.tool_name().get_slice("\"", 0).strip_edges(), main.tool_kauf_name(),
			main.fmt(main.tool_dmg()), main.fmt(main.tool_dmg_naechst()), "  und schneller!" if neu else ""]
	else:
		var w: Dictionary = main.WEAPONS[mini(main.weapon_level, main.WEAPONS.size() - 1)]
		txt = "[b]Esse[/b]  ·  neue Waffe schmieden\n[b]%s[/b]: gegen Affen, %d m, Rechtsklick" % [w.name, int(w.range)]
	if lock != "":
		txt += "\n[color=#9a3b1e]%s[/color]" % lock
	else:
		txt += "\n[b][color=%s]%s Geld[/color][/b]" % ["#2f7a1f" if main.money >= p else "#9a3b1e", main.fmt(p)]
		if k == "weapon" or main.tool_schritt(main.tool_level) == "Neue Axt":
			txt += "\n[color=#6b4a1e]Glut → Amboss im Takt → Wasser → Schleifstein[/color]"
		else:
			txt += "\n[color=#6b4a1e]Kurz am Schleifstein. Danach: %s[/color]" % ("Veredeln" if main.tool_schritt(main.tool_level) == "Schleifen" else "neue Axt")
	var wo := P_AMBOSS + Vector3(-0.9, 0.6, 0) if k == "tool" else P_GLUT + Vector3(0, 0.8, 0.9)
	s.fremd = [st.global_transform * wo, main.icon_tex(main._shop_icon(k)), txt]


# ================================================================ Start / Ende (lokal)

func starten(k: String) -> void:
	if st == null or main.local_player == null:
		return
	var lock := sperre(k)
	if lock != "":
		main.notify_local(lock)
		main.play_sfx("klack", null, -10.0, 0.7)
		return
	if main.money < preis(k):
		main.notify_local(main.geld_fehlt(preis(k)))
		main.play_sfx("klack", null, -10.0, 0.7)
		return
	if main.upgf:
		main.upgf.schliessen()
	if main.overlay_kind != "":
		main.open_overlay("")
	var nah: bool = main._flat(main.local_player.global_position).distance_to(main._flat(st.global_position)) < 14.0
	if headless or main.von_oben() or not nah or not main.cfg.get("hand_anim", true) or (k == "tool" and main.tool_schritt(main.tool_level) != "Neue Axt"):
		main.req_buy.rpc_id(1, k)  # ohne Szene (Handy, Fenster von weit weg, Hand-Animation aus); Schleifen/Veredeln nur kurz am Stein
		return
	art = k
	treffer = []
	beat = 0
	hitze = 0.15
	voll = 0.0
	pump_t = 9.0
	schlag_t = 9.0
	gesendet = false
	ergebnis = {}
	frei = false
	alt_pos = main.local_player.global_position
	item_mi.mesh = main.glb_mesh("res://models/werkzeug.glb", "Tool%d" % main.tool_m(main.tool_tier()) if k == "tool" else str(main.WEAPONS[main.weapon_level].model))
	_ringe(stufen, _ring_zahl() if k == "tool" else 0)
	szene.visible = true
	welt_hammer.visible = false
	cam.current = true
	main.local_player.model.visible = false
	if not main.mobile:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if tipp == null:
		tipp = Label.new()
		tipp.add_theme_font_size_override("font_size", 22)
		tipp.add_theme_constant_override("outline_size", 10)
		tipp.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.03))
		tipp.add_theme_color_override("font_color", Color(1.0, 0.88, 0.6))
		tipp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tipp.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		tipp.offset_left = -400
		tipp.offset_right = 400
		tipp.offset_top = -110
		tipp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		main.ui_root.add_child(tipp)
	tipp.visible = true
	_phase("esse")


func _phase(p: String) -> void:
	phase = p
	pt = 0.0
	if p == "" or headless:
		return
	var kp: Array = KAM[p]
	cam.position = kp[0]
	cam.look_at(st.global_transform * kp[1], Vector3.UP)
	var lp = main.local_player
	if lp:  # die Figur steht für die anderen sichtbar an der Stelle
		var fuss: Vector3 = st.global_transform * Vector3(kp[0].x, 0.0, kp[0].z)
		lp.global_position = Vector3(fuss.x, lp.global_position.y, fuss.z)
		lp.velocity = Vector3.ZERO
		var d: Vector3 = st.global_transform * kp[1] - fuss
		lp.yaw = atan2(-d.x, -d.z)
	if tipp == null:
		return
	tipp.text = {"esse": "Klick: Blasebalg drücken, bis es glüht", "amboss": "Klick, wenn der Glut-Ring ganz klein ist!", "eimer": "Abschrecken ...",
		"stein": "Schleifen ...", "zeigen": ""}.get(p, "")
	if main.mobile and p in ["esse", "amboss"]:
		tipp.text = "Tipp schnell, bis es glüht" if p == "esse" else "Tipp, wenn der Glut-Ring ganz klein ist!"
	balg.visible = p == "esse"
	for fl in flammen:
		fl.visible = p == "esse"
	ring.visible = p == "amboss"
	hammer.visible = p == "amboss"
	h_l.visible = p in ["esse", "amboss"]


func _ende() -> void:
	phase = ""
	if headless:
		return
	szene.visible = false
	welt_hammer.visible = true
	licht.light_energy = 0.0
	if tipp:
		tipp.visible = false
	var lp = main.local_player
	if lp and is_instance_valid(lp):
		lp.cam.current = true
		lp.model.visible = not lp.first_person
	ringe_sig = ""


func abbrechen() -> void:
	if gesendet:
		return  # schon bezahlt: fertig machen
	_ende()
	main.notify_local("Schmieden abgebrochen, nichts bezahlt.")


# ================================================================ Eingabe

func _input(event: InputEvent) -> void:
	if phase == "" or frei:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		klick()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			abbrechen()
		elif event.physical_keycode == KEY_SPACE or event.is_action("interact"):
			klick()  # Taste geht auch
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()


func klick() -> void:
	match phase:
		"esse":
			if pump_t < 0.18:
				return
			pump_t = 0.0
			hitze = minf(1.0, hitze + 0.22)
			_fx_lokal("balg")
			req_fx.rpc_id(1, "balg")
		"amboss":
			if schlag_t < 0.12:
				return
			schlag_t = 0.0
			var dt := pt - (ERSTER + beat * TAKT)
			var q := 0.0
			if beat < SCHLAEGE and absf(dt) <= FENSTER:
				q = 1.0 if absf(dt) <= PERFEKT else (0.6 if absf(dt) <= GUT else 0.2)
				treffer.append(q)
				beat += 1
				hitze = maxf(0.25, hitze - 0.11)
			_schlag(q)


func _schlag(q: float) -> void:
	_fx_lokal("schlag", q)
	req_fx.rpc_id(1, "schlag")
	if q > 0.0 and not headless:
		var w: Vector3 = st.global_transform * (P_AMBOSS + Vector3(0, 0.35, 0))
		var t: String = "PERFEKT!" if q >= 1.0 else ("GUT" if q >= 0.6 else "knapp")
		main.float_text(w, t, Color(1, 0.85, 0.3) if q >= 1.0 else Color(1, 0.95, 0.8), 34 if q >= 1.0 else 26)


func wertung() -> float:
	var s := 0.0
	for q in treffer:
		s += float(q)
	return s / SCHLAEGE


static func guete(w: float) -> int:
	return 2 if w >= 0.85 else (1 if w >= 0.6 else 0)


# ================================================================ Ablauf (lokal)

func _process(delta: float) -> void:
	if main == null or not main.in_game or st == null:
		return
	if stein_dreh > 0.0:
		stein_dreh -= delta
		stein_mi.rotation.x -= delta * 14.0
	if kurz_t > 0.0:
		_kurz_tick(delta)
	if phase != "":
		if not frei:
			_tick(delta)
		if not headless and phase != "":
			_zeichnen()
		return
	_ringe_pruefen(delta)
	ziel = ""
	if headless or main.local_player == null:
		return
	var b: int = main.interact.bester([[st.global_transform * P_AMBOSS, REICH, BLICK], [st.global_transform * P_GLUT, REICH if sperre("weapon") == "" else REICH_ZU, BLICK]], self)
	if b >= 0:
		ziel = ["tool", "weapon"][b]
	if ziel != "":
		_karte()


## Logik ohne Bild (läuft auch im Selbsttest)
func _tick(delta: float) -> void:
	pt += delta
	pump_t += delta
	schlag_t += delta
	match phase:
		"esse":
			hitze = maxf(0.15, hitze - delta * 0.05) if hitze < 1.0 else 1.0
			voll = voll + delta if hitze >= 1.0 else 0.0
			if voll > 0.5:
				_phase("amboss")
		"amboss":
			while beat < SCHLAEGE and pt > ERSTER + beat * TAKT + FENSTER:
				treffer.append(0.0)  # verpasst
				beat += 1
			if beat >= SCHLAEGE and schlag_t > 0.35 and pt > ERSTER + (SCHLAEGE - 1) * TAKT + 0.3:
				_phase("eimer")
		"eimer":
			if gesendet and pt > 0.45:
				hitze = maxf(0.0, hitze - delta * 2.0)  # im Wasser kühlt die Klinge schnell ab
			if not gesendet and pt > 0.45:
				gesendet = true
				req_fertig.rpc_id(1, art, wertung())
				_fx_lokal("zisch")
				req_fx.rpc_id(1, "zisch")
			if pt >= DAUER.eimer:
				_phase("stein")
		"stein":
			if pt >= DAUER.stein:
				_phase("zeigen")
		"zeigen":
			if pt >= DAUER.zeigen:
				_ende()


## Klicks im Selbsttest: genau im Takt (gibt die Zeit bis zum nächsten Schlag)
func bis_schlag() -> float:
	return ERSTER + beat * TAKT - pt


# ================================================================ Bild (lokal)

func _basis_aus(y: Vector3, arm: Vector3) -> Basis:
	y = y.normalized()
	var z := (arm - y * arm.dot(y)).normalized()
	return Basis(y.cross(z), y, z)


func _halte(hand: MeshInstance3D, links: bool, xf: Transform3D) -> void:
	hand.visible = true
	var rel := Transform3D(L_REL if links else R_REL, Vector3(-0.034 if links else 0.034, 0.03, 0.068))
	var t := xf * rel
	hand.transform = Transform3D(main.haende.hand_basis(t.basis.orthonormalized(), links), t.origin)


func _zeichnen() -> void:
	var cb := cam.transform.basis
	var r := cb.x
	var u := Vector3.UP
	var f := -cb.z
	var gk := clampf(hitze, 0.0, 1.0)
	var gl := gk * 0.85
	glow.albedo_color = Color(1.0 * gl, 0.42 * gl, 0.08 * gl)  # ADD-Modus: Helligkeit statt Alpha
	match phase:
		"esse":
			var h := P_GLUT + Vector3(0, 0.08, 0)
			var y := (f * 0.75 - r * 0.45 - u * 0.4).normalized()
			var b := _basis_aus(y, r * 0.7 - u * 0.5 - f * 0.6).rotated(y, sin(pt * 1.7) * 0.35)  # in der Glut drehen
			item.transform = Transform3D(b, h - y * 0.62)
			_halte(h_r, false, item.transform)
			var drueck := sin(clampf(pump_t / 0.4, 0.0, 1.0) * PI)
			var bp := P_GLUT + r * -0.42 + u * 0.22 + f * -0.38
			balg.transform = Transform3D(Basis.looking_at((P_GLUT + u * 0.05 - bp).normalized(), u), bp)
			balg_deckel.rotation.x = 0.32 - drueck * 0.3
			var gp: Vector3 = balg.transform * (balg_deckel.position + Basis(Vector3.RIGHT, balg_deckel.rotation.x) * Vector3(0, 0.08, 0.25))
			h_l.visible = true
			h_l.transform = Transform3D(main.haende.hand_basis(balg.transform.basis * Basis.from_euler(Vector3(0.2 - drueck * 0.3, 0, 0)), true), gp + u * 0.02)
			for i in flammen.size():  # je heißer, desto höher, und jeder Zug am Blasebalg faucht
				var hoch := (0.35 + gk * 0.65 + drueck * 0.5) * (1.0 + 0.22 * sin(pt * 9.0 + i * 2.1))
				flammen[i].scale = Vector3(1.0, hoch, 1.0)
				flammen[i].position.y = P_GLUT.y - 0.03 + 0.17 * hoch
			licht.position = P_GLUT + u * 0.3
			licht.light_energy = 0.6 + gk * 1.6 + drueck * 0.8
		"amboss":
			var s := P_AMBOSS + u * 0.015
			# Axt liegt flach: Kopf auf dem Amboss, Stiel nach links, Schneide nach vorn; links hält den Griff
			var yl := (r * 0.95 + f * 0.15).normalized()
			var bl := Basis(-u, yl, (-u).cross(yl))
			item.transform = Transform3D(bl, s - yl * 0.6)
			_halte(h_l, true, item.transform)
			# Hammer: Griff oben-hinten-rechts, im Takt ausholen, bei Klick runter
			var d := (u * 0.62 - f * 0.55 + r * 0.32).normalized()
			var w := s + u * 0.06 + d * 0.44
			var yh := (s + u * 0.06 - w).normalized()
			var b0 := _basis_aus(yh, u)
			var bis := bis_schlag()
			var auf := 0.5
			if beat < SCHLAEGE and bis > 0.0 and bis < TAKT:  # holt im Takt aus
				auf = 0.4 + 0.6 * (1.0 - bis / TAKT)
			if schlag_t < 0.07:  # Schlag runter
				auf = lerpf(1.0, 0.0, schlag_t / 0.07)
			elif schlag_t < 0.3:  # zurückfedern
				auf *= smoothstep(0.07, 0.3, schlag_t)
			hammer.transform = Transform3D(Basis(b0.x, auf * 1.1) * b0, w + u * auf * 0.05)
			_halte(h_r, false, hammer.transform)
			# Glut-Ring: schrumpft bis zum Schlag
			var rr := 0.06 + clampf(bis / TAKT, 0.0, 1.0) * 0.3
			ring.visible = beat < SCHLAEGE
			ring.transform = Transform3D(Basis.from_scale(Vector3(rr, rr * 0.5, rr)), s + u * 0.03)
			ring_mat.albedo_color = Color(1.0, 0.85, 0.3, 0.95) if absf(bis) < PERFEKT else Color(1.0, 0.5, 0.15, 0.7)
			licht.position = s + u * 0.25
			licht.light_energy = 0.4 + gk * 1.2 + (2.0 if schlag_t < 0.08 else 0.0)
		"eimer":
			var tauch := smoothstep(0.0, 0.45, pt) - smoothstep(1.35, 1.9, pt)
			var head := P_WASSER + u * (0.55 - tauch * 0.75)
			var yv := (-u + f * 0.12).normalized()
			item.transform = Transform3D(_basis_aus(yv, r * 0.7 - f * 0.6), head - yv * 0.62)
			_halte(h_r, false, item.transform)
			licht.position = P_WASSER + u * 0.3
			licht.light_energy = gk
		"stein":
			stein_dreh = 0.3
			var k := P_STEIN + Vector3(0, STEIN_R + 0.02, 0)
			var ys := (f * 0.35 - r * 0.9).normalized()
			var bs := _basis_aus(ys, u)  # Schneide (-Z) nach unten auf den Stein
			var sl := sin(pt * 5.0) * 0.12
			item.transform = Transform3D(bs, k - ys * (0.6 + sl) + u * 0.25)
			_halte(h_r, false, item.transform)
			if fposmod(pt, 0.18) < get_process_delta_time():
				_fx_lokal("schleif")
			licht.light_energy = 0.0
		"zeigen":
			var hoch := smoothstep(0.0, 0.6, pt)
			var p := cam.position + f * 0.7 + u * (-0.45 + hoch * 0.35) + r * 0.08
			var bz := Basis(u, pt * 1.3) * _basis_aus(u, r - f)
			item.transform = Transform3D(bz, p - u * 0.25)
			_halte(h_r, false, item.transform)
			if pt - get_process_delta_time() <= 0.6 and pt > 0.6:
				_fertig_text()


func _fertig_text() -> void:
	var w: Vector3 = st.global_transform * (item.position + Vector3(0, 0.75, 0))
	if ergebnis.is_empty() or bool(ergebnis.ok):
		var g := guete(wertung())
		var neu: String = "NEU: %s" % main.TOOL_TIERS[main.tool_tier()].name if art == "tool" else str(main.WEAPONS[maxi(0, main.weapon_level - 1)].name)
		main.float_text(w, neu + (("\n" + Q_TEXT[g]) if g > 0 else ""), Color(1, 0.85, 0.3), 56)
		main.play_sfx("perfekt", null, -2.0, 1.0)
		main.confetti_at(w)
		_ringe(stufen, _ring_zahl() if art == "tool" else 0)
	else:
		main.float_text(w, str(ergebnis.get("text", "Hat nicht geklappt")), Color(1, 0.6, 0.5), 40)


func _fx_lokal(was: String, q := 1.0) -> void:
	if headless or st == null:
		return
	var gt := st.global_transform
	match was:
		"balg":
			glut_funken.position = P_GLUT
			glut_funken.restart()
			main.play_sfx("balg", gt * P_GLUT, -4.0, randf_range(0.85, 1.05))
		"schlag":
			funken.position = P_AMBOSS + Vector3(0, 0.05, 0)
			funken.amount = 40 if q >= 1.0 else (24 if q > 0.0 else 10)
			funken.restart()
			main.play_sfx("amboss", gt * P_AMBOSS, 0.0 if q > 0.0 else -8.0, 1.0 + q * 0.12 + randf_range(-0.03, 0.03))
			if q >= 1.0:
				main.play_sfx("crit", gt * P_AMBOSS, -8.0, 1.5)
		"zisch":
			dampf.position = P_WASSER + Vector3(0, 0.05, 0)
			dampf.restart()
			main.play_sfx("dampf", gt * P_WASSER, 0.0, 1.0)
		"schleif":
			funken.position = P_STEIN + Vector3(0, STEIN_R, 0)
			funken.amount = 12
			funken.restart()
			main.play_sfx("stein", gt * P_STEIN, -17.0, randf_range(1.9, 2.3))
			stein_dreh = 0.4


# ================================================================ Schleifen / Veredeln: kurz am Schleifstein

## Host -> alle: die Axt fährt ein paar Sekunden über den Schleifstein, Funken sprühen, dann steht der neue Schaden darüber.
## Die grosse Schmiede-Szene (Esse, Amboss, Wasser) gibt es nur für eine neue Axt.
@rpc("authority", "call_local", "reliable")
func kurz(von: int, text: String, alt: float, neu: float) -> void:
	if von == main._my_id():
		main.notify_local("%s  Schaden %s → %s" % [text, main.fmt(alt), main.fmt(neu)])
	if headless or st == null:
		return
	if kurz_axt == null:
		kurz_axt = MeshInstance3D.new()
		st.add_child(kurz_axt)
	kurz_axt.mesh = main.glb_mesh("res://models/werkzeug.glb", "Tool%d" % main.tool_m(main.tool_tier()))
	kurz_axt.visible = true
	kurz_t = KURZ
	kurz_text = "%s\nSchaden %s → %s" % [text, main.fmt(alt), main.fmt(neu)]
	main.play_sfx("buy", st.global_transform * P_STEIN, -4.0, 1.2)


func _kurz_tick(delta: float) -> void:
	var t := KURZ - kurz_t
	kurz_t -= delta
	stein_dreh = 0.3
	var k := P_STEIN + Vector3(0, STEIN_R + 0.02, 0)
	var ys := Vector3(1.0, 0.3, 0.2).normalized()  # Stiel schräg nach oben, Schneide unten auf dem Stein
	var sl := sin(t * 6.0) * 0.12
	kurz_axt.transform = Transform3D(_basis_aus(ys, Vector3.UP), k - ys * (0.6 + sl) + Vector3(0, 0.25, 0))
	if fposmod(t, 0.15) < delta and kurz_t > 0.6:
		_fx_lokal("schleif")
	if t < 1.7 and t + delta >= 1.7:  # zum Schluss glänzt sie
		var w: Vector3 = st.global_transform * (P_STEIN + Vector3(0, 1.3, 0))
		main.float_text(w, kurz_text, Color(1, 0.88, 0.4), 44)
		main.play_sfx("perfekt", w, -6.0, 1.2)
		main.confetti_at(w)
	if kurz_t <= 0.0:
		kurz_axt.visible = false


# ================================================================ Netzwerk

@rpc("any_peer", "call_local", "unreliable")
func req_fx(was: String) -> void:
	if multiplayer.is_server():
		fx.rpc(main._sender(), was)


@rpc("authority", "call_local", "unreliable")
func fx(von: int, was: String) -> void:
	if von == main._my_id():
		return  # der Schmied hat es schon selbst gesehen
	_fx_lokal(was)
	if was == "schleif":
		stein_dreh = 1.8


## Host: bezahlen und eine Stufe höher (über main.req_buy, damit alle Regeln gleich bleiben), Takt gibt Geld zurück
@rpc("any_peer", "call_local", "reliable")
func req_fertig(k: String, w: float) -> void:
	if not multiplayer.is_server() or not is_finite(w) or (k != "tool" and k != "weapon"):
		return
	var sender: int = main._sender()
	var p = main._player(sender)
	if p == null or st == null or main._flat(p.global_position).distance_to(main._flat(st.global_position)) > 16.0:
		return
	w = clampf(w, 0.0, 1.0)
	var vorher: int = main.tool_level if k == "tool" else main.weapon_level
	var pr := preis(k)
	still = true
	main.req_buy(k)
	still = false
	var nachher: int = main.tool_level if k == "tool" else main.weapon_level
	if nachher <= vorher:
		ergebnis_an.rpc_id(sender, false, "Nicht geklappt: zu wenig Geld?")
		return
	var g := guete(w)
	if g > 0:
		var zurueck := pr * (0.1 if g == 2 else 0.05)
		main.money += zurueck
		main._send_team(0, "%s hat im Takt geschmiedet: %s  (+%s zurück)" % [main._pname(sender), Q_TEXT[g], main.fmt(zurueck)])
	ergebnis_an.rpc_id(sender, true, "")


@rpc("authority", "call_local", "reliable")
func ergebnis_an(ok: bool, text: String) -> void:
	ergebnis = {"ok": ok, "text": text}


# ================================================================ Stufen-Ringe am Stiel (alle Figuren)

## Messing-Ringe am Axt-Stiel: neu 1, geschliffen 2, veredelt 3. Sägen und Waffen haben keine.
func _ringe(n: Node3D, zahl: int) -> void:
	for c in n.get_children():
		c.queue_free()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.72, 0.25)
	m.metallic = 0.8
	m.roughness = 0.35
	for i in zahl:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.042
		cm.bottom_radius = 0.042
		cm.height = 0.022
		cm.radial_segments = 6
		mi.mesh = cm
		mi.material_override = m
		mi.position = Vector3(0, 0.16 + i * 0.045, 0)
		n.add_child(mi)


func _ring_zahl() -> int:
	var td: Dictionary = main.TOOL_TIERS[main.tool_tier()]
	return 0 if td.get("saw", false) or td.get("blade", false) else (main.tool_level % 5 + 1) / 2 + 1


func _ringe_pruefen(delta: float) -> void:
	karte_acc -= delta
	if karte_acc > 0.0 or headless:
		return
	karte_acc = 1.0
	var tier: int = main.tool_tier()
	var sig := "%d/%d/%d" % [main.tool_level, main.players_node.get_child_count() if main.players_node else 0, int(main.local_player.first_person) if main.local_player else 0]
	if sig == ringe_sig:
		return
	ringe_sig = sig
	var zahl := _ring_zahl()
	for p in main.players_node.get_children():
		var ziele: Array = []
		if p.get("tools") and tier < p.tools.size():
			ziele.append(p.tools[tier])
		if p.get("view_tools") and tier < p.view_tools.size():
			ziele.append(p.view_tools[tier])
		for t in ziele:
			var mk := "stufen_" + str(ziele.find(t))
			if p.has_meta(mk) and is_instance_valid(p.get_meta(mk)):
				(p.get_meta(mk) as Node).queue_free()
			var n := Node3D.new()
			(t as Node3D).add_child(n)
			p.set_meta("stufen_" + str(ziele.find(t)), n)
			_ringe(n, zahl)


# ================================================================ Kontrollbilder / Prüfen

## Selbsttest (Host, headless): ganzer Ablauf mit Klicks genau im Takt, bezahlt beim Abschrecken. "" = ok
func selbsttest() -> String:
	if st == null:
		return "keine Schmiede"
	if sperre("tool") != "":
		return "gesperrt"
	art = "tool"
	treffer = []
	beat = 0
	hitze = 0.15
	voll = 0.0
	gesendet = false
	ergebnis = {}
	frei = false
	_phase("esse")
	var dt := 1.0 / 60.0
	var n := 0
	var gesehen := {}
	while phase != "" and n < 4000:
		n += 1
		gesehen[phase] = true
		if phase == "esse" and pump_t >= 0.2:
			klick()
		elif phase == "amboss" and beat < SCHLAEGE and bis_schlag() <= 0.0:
			klick()
		_tick(dt)
	if phase != "":
		_ende()
		return "haengt in " + phase
	if gesehen.size() != 5:
		return "phasen " + str(gesehen.keys())
	if wertung() < 0.99:
		return "takt %.2f" % wertung()
	if ergebnis.is_empty() or not bool(ergebnis.ok):
		return "kein kauf " + str(ergebnis)
	treffer = [1.0, 0.6, 0.2, 0.0, 1.0, 1.0]
	if guete(wertung()) != 1 or guete(0.3) != 0 or guete(0.9) != 2:
		return "guete"
	return ""


## --u111: Szene in einer Phase anhalten (ohne Kauf)
func pose(p: String, t: float, k := "tool") -> void:
	if headless:
		return  # ohne Bild gäbe es nur den Kauf ohne Szene
	if phase == "":
		var m: float = main.money
		main.money = maxf(main.money, preis(k) + 1.0)
		starten(k)
		main.money = m
	if phase == "":
		return
	gesendet = true  # Kontrollbild: nichts kaufen
	frei = true
	if p == "amboss":
		treffer = [1.0, 0.6]
		beat = 2
		hitze = 0.8
	elif p == "esse":
		hitze = 0.7
	else:
		hitze = 0.9 if p == "eimer" else 0.0
	_phase(p)
	pt = t
	if p == "amboss":
		schlag_t = t - (ERSTER + TAKT)  # gerade getroffen, wenn t knapp nach dem Schlag liegt
	pump_t = 0.15
	if p == "eimer" and t > 0.45:
		_fx_lokal("zisch")
	if p == "amboss" and schlag_t < 0.1:
		_fx_lokal("schlag", 1.0)
	_zeichnen()


## --u111check: steckt der Amboss (neuer Platz) oder eine Kamera in fremden Modellen?
func pruef() -> Array:
	var out := []
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var boxen := {"amboss": [Vector3(2.5, 0.75, 2.85), Vector3(0.85, 1.4, 0.8)]}
	for k in KAM:
		boxen["kam_" + k] = [KAM[k][0], Vector3(0.4, 0.4, 0.4)]
		boxen["fuss_" + k] = [Vector3(KAM[k][0].x, 0.9, KAM[k][0].z), Vector3(0.6, 1.6, 0.6)]
	var eigen: Vector3 = st.global_transform * Vector3(2.45, 0.5, 2.85)  # Kollision des Ambosses selbst
	for k in boxen:
		var n := Node3D.new()
		st.add_child(n)
		n.position = boxen[k][0]
		var gr: Vector3 = boxen[k][1]
		for mi in main.stationen._treffer(n, alle, AABB(-gr * 0.5, gr)):
			if mi == welt_hammer or mi == stein_mi or (szene and szene.is_ancestor_of(mi)):
				continue
			if mi is Node3D and (mi as Node3D).global_position.distance_to(eigen) < 0.05:
				continue
			out.append("%s <- %s %s" % [k, str(mi.get_path()).right(70), str((mi as Node3D).global_position) if mi is Node3D else ""])
		n.queue_free()
	for k in KAM:  # freie Sicht: Strahlen von der Kamera zum Ding, gegen alle Modelle (_treffer lässt große und die Spielfigur aus)
		var auge: Vector3 = st.global_transform * KAM[k][0]
		var hin: Vector3 = st.global_transform * KAM[k][1]
		var quer: Vector3 = (hin - auge).cross(Vector3.UP).normalized() * 0.3
		for mi in alle:
			if not mi.is_visible_in_tree() or mi.mesh == null or (szene and szene.is_ancestor_of(mi)):
				continue
			var inv: Transform3D = mi.global_transform.affine_inverse()
			if not mi.get_aabb().intersects_segment(inv * auge, inv * hin):
				continue
			var ecken: PackedVector3Array = mi.mesh.get_faces()
			for q in [-1.0, 0.0, 1.0]:
				var nah := INF
				var ende: Vector3 = inv * auge.lerp(hin + quer * q, 0.75)
				for e in range(0, ecken.size(), 3):
					var tr_p = Geometry3D.segment_intersects_triangle(inv * auge, ende, ecken[e], ecken[e + 1], ecken[e + 2])
					if tr_p != null:
						nah = minf(nah, auge.distance_to(mi.global_transform * tr_p))
				if nah < INF:
					out.append("sicht_%s verdeckt nach %.2f m <- %s" % [k, nah, str(mi.get_path()).right(60)])
					break
	var d: Node3D = st.get_node_or_null("StDeko")
	if d:
		out.append("info deko lokal %s dreh %.2f" % [d.position, d.rotation.y])
	return out
