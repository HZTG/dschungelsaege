extends "res://tier216.gd"
## Update 216 Zeigen und kurze Sprüche: tippen (Mausrad oder Handy-Knopf) zeigt auf etwas, dann leuchtet es bei allen zehn Sekunden lang.
## Halten (Mausrad oder [T]) öffnet ein Rad mit acht Sprüchen: Maus in die Richtung, loslassen. Am Handy sind es große Kacheln (touch.gd _mehr).
## Die Sprüche sind main.EMOTES, dieselben wie im Team-Fenster. Wer weiter weg ist, liest sie oben mit, bei einem Hilferuf zeigt ein Pfeil hin.

const RAD := ["Hierher!", "Hilfe!", "Achtung!", "Nein!", "Ab ins Camp!", "Wartet auf mich!", "Super gemacht!", "Ja!"]  # oben beginnend, im Uhrzeigersinn
const PFEIL := ["Hierher!", "Hilfe!", "Achtung!", "Wartet auf mich!"]
const BILD := {"Hierher!": "f_sprechen", "Hilfe!": "helfer0", "Achtung!": "affe", "Nein!": "kn_weg", "Ab ins Camp!": "ht_karte", "Wartet auf mich!": "u_zeit", "Super gemacht!": "f_stern", "Ja!": "kn_fertig", "Danke!": "f_brief"}
const HALTEN_S := 0.28
const LEUCHT_S := 10.0
const WEIT := 18.0

var taste_ := ""                  # "ping" oder "team", solange gedrückt
var seit := 0.0
var auf := false
var zug := Vector2.ZERO           # so weit ist die Maus gewandert
var rad: Control
var scheine: Array = []           # [Node3D, Restzeit, Material]
static var glas: ShaderMaterial


func offen() -> bool:
	return true


static func nummer(main_: Node, text: String) -> int:
	for i in main_.EMOTES.size():
		if main_.EMOTES[i][0] == text:
			return i
	return -1


# ---------------------------------------------------------------- Taste und Rad (PC)

func an(welche: String) -> void:
	taste_ = welche
	seit = 0.0
	auf = false
	zug = Vector2.ZERO


func gewaehlt() -> int:
	if zug.length() < 26.0:
		return -1
	return wrapi(roundi((zug.angle() + PI / 2) / (TAU / RAD.size())), 0, RAD.size())


func _process(delta: float) -> void:
	for s in scheine.duplicate():
		s[1] -= delta
		s[2].set_shader_parameter("kraft", clampf(float(s[1]), 0.0, 1.0) * (0.75 + 0.25 * sin(float(s[1]) * 6.0)))
		if float(s[1]) <= 0.0:
			s[0].queue_free()
			scheine.erase(s)
	if taste_ == "":
		return
	seit += delta
	if not main.local_player or not main.local_player._playing() or main.overlay_kind != "":
		_zu()
		return
	if Input.is_action_pressed(taste_):
		if seit > HALTEN_S and not auf:
			auf = true
			_rad_bauen()
			ton("pop", main.local_player.global_position, -10.0, 1.4)
		if auf and rad:
			rad.queue_redraw()
		return
	var w := gewaehlt() if auf else -1
	var welche := taste_
	var war := auf
	_zu()
	if w >= 0:
		main.req_emote.rpc_id(1, nummer(main, RAD[w]))
	elif not war:
		if welche == "ping":
			main.local_player._ping()
		else:
			main.open_overlay("team")


func _zu() -> void:
	taste_ = ""
	auf = false
	if rad:
		rad.visible = false


func _input(ev: InputEvent) -> void:
	if auf and ev is InputEventMouseMotion:
		zug = (zug + ev.relative).limit_length(120.0)
		get_viewport().set_input_as_handled()


func _rad_bauen() -> void:
	if headless:
		return
	if rad == null:
		rad = Control.new()
		rad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rad.set_anchors_preset(Control.PRESET_FULL_RECT)
		rad.draw.connect(_malen_rad)
		main.ui_root.add_child(rad)
	rad.visible = true


func _malen_rad() -> void:
	var m := rad.size * 0.5
	var w := gewaehlt()
	rad.draw_circle(m, 34.0, Color(0.15, 0.09, 0.05, 0.75))
	rad.draw_line(m, m + zug.limit_length(30.0), Color(1, 0.84, 0.35), 6.0)
	for i in RAD.size():
		var r := Vector2.UP.rotated(i * TAU / RAD.size())
		var p := m + r * Vector2(250, 165)
		var f := Rect2(p - Vector2(108, 29), Vector2(216, 58))
		var hell := i == w
		rad.draw_style_box(main.guistil.schild(Color(0.95, 0.76, 0.3, 0.97) if hell else Color(0.15, 0.09, 0.05, 0.88), Color(0.52, 0.34, 0.17), 14, 4), f.grow(5.0 if hell else 0.0))
		var bild_: Texture2D = main.icon_tex(BILD[RAD[i]])
		if bild_:
			rad.draw_texture_rect(bild_, Rect2(f.position + Vector2(12, 11), Vector2(36, 36)), false)
		schrift(rad, tr(RAD[i]), f.position + Vector2(52, 37), 20, Color(1, 0.96, 0.86), 158.0, HORIZONTAL_ALIGNMENT_CENTER)


## Handy: Kacheln für touch.gd [Text, Bild, was tun]
func kacheln() -> Array:
	var k := [["Zeigen", "kn_lupe", {"tu": func(): main.local_player._ping.call_deferred()}]]
	for t in RAD + ["Danke!"]:
		k.append([t, BILD[t], {"tu": func(): main.req_emote.rpc_id(1, nummer(main, t))}])
	return k


# ---------------------------------------------------------------- Bei allen

## Jemand hat einen Spruch gerufen (main.emote_fx): wer weiter weg ist, erfährt es trotzdem
func ruf(p: Node3D, i: int) -> void:
	var lp = main.local_player
	if lp == null or p == lp or lp.global_position.distance_to(p.global_position) < WEIT:
		return
	var t: String = main.EMOTES[i][0]
	if t in PFEIL:
		main.marke(p.global_position, t, p.player_name)
	elif t in RAD or t == "Danke!":
		main.notify_local("%s: %s" % [p.player_name, tr(t)])


## Was dort steht, leuchtet: Baum, Figur oder einfach die Stelle. Alle Rechner suchen es selbst, geschickt wird nur der Ort
func leuchte(pos: Vector3) -> void:
	if headless:
		return
	var h := 1.0
	var r := 0.75
	var o := pos
	var da := false
	for i in main._trees_near(pos, 4.0):
		var tr_: float = main.tree_r(i)
		if absf(main._flat(pos).distance_to(main.tree_pos(i)) - tr_) < 0.6:
			o = main.tree_pos(i)
			r = tr_ * 1.12 + 0.08
			h = minf(main.tree_h(i) * 0.8, 9.0)
			da = true
			break
	if not da:
		o.y = pos.y - 0.6
		h = 1.6
	if glas == null:
		glas = ShaderMaterial.new()
		glas.shader = Shader.new()
		glas.shader.code = """shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float kraft = 1.0;
void fragment() {
	float hoch = 1.0 - UV.y * 2.0;
	float streif = 0.55 + 0.45 * sin(UV.y * 26.0 + TIME * 4.0);
	ALBEDO = vec3(1.0, 0.78, 0.22);
	ALPHA = kraft * (0.16 + 0.34 * streif) * smoothstep(1.0, 0.75, abs(hoch));
}"""
	var n := Node3D.new()
	main.add_child(n)
	n.global_position = o
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r * 1.05
	c.height = h
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 20
	mi.mesh = c
	mi.position.y = h * 0.5
	var mat: ShaderMaterial = glas.duplicate()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	scheine.append([n, LEUCHT_S, mat])
	if scheine.size() > 6:
		scheine.pop_front()[0].queue_free()


func selbsttest() -> Array:
	var f := []
	for t in RAD + PFEIL + ["Danke!"]:
		if nummer(main, t) < 0 or not BILD.has(t):
			f.append("zeigen: Spruch fehlt: %s" % t)
	for i in RAD.size():
		zug = Vector2.UP.rotated(i * TAU / RAD.size()) * 60.0
		if gewaehlt() != i:
			f.append("zeigen: Rad wählt %d statt %d" % [gewaehlt(), i])
	zug = Vector2.ZERO
	if gewaehlt() != -1 or kacheln().size() != RAD.size() + 2:
		f.append("zeigen: Auswahl ohne Richtung")
	return f


func posen() -> void:
	main.shot_posen.append(["zeigen_baum", func():
		main.day_time = 0.45
		var i := 0
		while main.t_zone[i] != 1 or main.t_state[i] != 0 or main._trees_near(main.tree_pos(i), 5.0).size() > 2:
			i += 1
		var p: Vector3 = main.tree_pos(i)
		main._pose(p + Vector3(0, 0.3, 6.0), p, 0.0)
		main.ping_fx(ich_id(), p + Vector3(0, 1.4, main.tree_r(i)), "Schau mal da!")
		await get_tree().create_timer(0.9).timeout])
	main.shot_posen.append(["zeigen_rad", func():
		an("ping")
		auf = true
		zug = Vector2(70, -70)
		_rad_bauen()
		await get_tree().create_timer(0.2).timeout
		rad.visible = true])
	main.shot_posen.append(["zeigen_ruf", func():
		_zu()
		var q: Vector3 = main.local_player.global_position
		bildkamera(q + Vector3(2.2, 2.0, -2.6), q + Vector3(0, 1.4, 0))
		main.emote_fx(ich_id(), nummer(main, "Hilfe!"))
		await get_tree().create_timer(0.6).timeout])
	main.shot_posen.append(["zeigen_ende", func(): bildkamera(Vector3.ZERO, Vector3.ZERO, true)])
	if main.mobile:
		main.shot_posen.append(["zeigen_handy", func():
			main.touch.rufen_auf()
			await get_tree().create_timer(0.8).timeout])
		main.shot_posen.append(["zeigen_handy_zu", func(): main.touch.mehr = false])
