extends "res://ort7.gd"
## Leuchtturm (ab Zone 9): brennt nachts mit Harz. Im Camp kreist der Lichtstrahl über den Wald.
## Wer nachts draußen ist, bekommt seinen eigenen Strahl: er legt sich vom Turm bis über deinen Kopf und zeigt den Heimweg.
## Läufst du im Licht Richtung Camp, bist du 15 % schneller (heim_mult, aus funktionen.speed_mult).
## [E] am Tank: 2 Harz = 2 Nächte. Daten: main.prog.leuchtturm {naechte}

const LAMPE := Vector3(0, 13.8, 0)
const TANK := Vector3(1.45, 0.95, -1.75)
const HARZ := 2
const NAECHTE_MAX := 8
const DRAUSSEN := 80.0       # Camp-Rand liegt bei 70
const HEIM := 1.15
const KOPF := 6.5            # so hoch über dir endet der Strahl
## Warmer Lichtstrahl: in der Mitte am hellsten, zu den Rändern und zum Ende hin weich weg (UV.y 0 = Ende, 0.5 = Lampe)
const STRAHL := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
varying vec3 achse;
void vertex() { achse = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
void fragment() {
	vec3 quer = normalize(VIEW - achse * dot(VIEW, achse) + vec3(0.0001));
	float mitte = abs(dot(normalize(NORMAL), quer));
	ALBEDO = vec3(1.0, 0.68, 0.3);
	ALPHA = pow(mitte, 2.5) * smoothstep(0.0, 0.5, UV.y) * 0.16;
}"

var kopf_n: Node3D
var strahl: Array = []       # 2 Drehpunkte mit je einem Licht-Kegel
var licht: OmniLight3D
var linse: StandardMaterial3D
var letzt := -1.0
var hell := 0.0
var weg := 0.0               # 0 = kreist, 1 = zeigt auf mich


func _init() -> void:
	ab = 9
	titel = "Leuchtturm"
	neu_text = "Nachts zeigt sein Licht den Weg zurück ins Camp."
	icon = "pc_ausguck"
	PLATZ = AABB(Vector3(-2.3, 0.1, -3.2), Vector3(4.6, 15.8, 5.5))


func naechte() -> int:
	return int(main.prog.get("leuchtturm", {}).get("naechte", 2))


func brennt() -> bool:
	return node != null and naechte() > 0 and main.is_night()


func _ort() -> void:
	teil("Leuchtturm", Vector3.ZERO, 0.0, null, HANDEL)
	schild("LEUCHTTURM", Vector3(0, 3.05, -1.63), 30, Color(1, 0.93, 0.78))
	kopf_n = teil("TurmLampe", LAMPE)
	linse = StandardMaterial3D.new()
	linse.albedo_color = Color(1, 0.93, 0.7)
	linse.emission_enabled = true
	linse.emission = Color(1, 0.82, 0.45)
	var sh := Shader.new()
	sh.code = STRAHL
	var sm := ShaderMaterial.new()
	sm.shader = sh
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 0.25
	cm.height = 1.0
	cm.radial_segments = 20
	cm.rings = 0
	cm.cap_top = false
	cm.cap_bottom = false
	for i in 2:
		var p := Node3D.new()
		p.position = LAMPE
		node.add_child(p)
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = sm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.rotation.x = -PI / 2  # Kegel zeigt nach -Z
		mi.set_meta("darf_rein", true)
		p.add_child(mi)
		p.visible = false
		strahl.append(p)
	licht = OmniLight3D.new()
	licht.light_color = Color(1, 0.85, 0.55)
	licht.omni_range = 26.0
	licht.light_energy = 0.0
	licht.visible = false
	licht.position = LAMPE + Vector3(0, 1.0, 0)
	node.add_child(licht)
	var linsen := MeshInstance3D.new()  # leuchtende Scheiben über den Linsen des Modells
	var bm := BoxMesh.new()
	bm.size = Vector3(0.4, 0.4, 0.64)
	linsen.mesh = bm
	linsen.material_override = linse
	linsen.position = Vector3(0, 0.05, 0)
	kopf_n.add_child(linsen)
	fk.kollision(node, [[Vector3(3.4, 15.0, 3.4), Vector3(0, 7.5, 0)], [Vector3(1.3, 1.0, 1.6), Vector3(0, 0.3, -2.2)], [Vector3(0.9, 1.0, 0.9), Vector3(1.45, 0.5, -1.75)]])


@rpc("any_peer", "call_local", "reliable")
func req_harz() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not da(s):
		return
	if naechte() >= NAECHTE_MAX:
		main._tell(s, "Der Tank ist voll: das Licht brennt noch %d Nächte." % naechte())
		return
	if main.hat(s, "harz") < HARZ:
		main._tell(s, "Du brauchst %d Harz. Es tropft beim Fällen aus den Bäumen." % HARZ)
		return
	main.nimm(s, "harz", HARZ)
	main._send_inv(s)
	daten("leuchtturm")["naechte"] = mini(NAECHTE_MAX, naechte() + 2)
	main._tell(s, "Der Leuchtturm hat jetzt Harz für %d Nächte." % naechte())
	main.sync_prog.rpc(main.prog)
	tank_fx.rpc()


@rpc("authority", "call_local", "reliable")
func tank_fx() -> void:
	if headless or node == null:
		return
	main.play_sfx("platsch", welt(TANK), -4.0, 0.7)
	main.chips(welt(TANK + Vector3(0, 0.3, 0)), Color(1.0, 0.6, 0.15), 14)


func _host(_delta: float) -> void:
	var dz: float = main.day_time
	if letzt >= 0.0 and letzt < 0.25 and dz >= 0.25 and dz < 0.4 and naechte() > 0:  # die Nacht ist um
		daten("leuchtturm")["naechte"] = naechte() - 1
		if naechte() == 0:
			main._send_team(0, "Der Leuchtturm hat kein Harz mehr. %d Harz bringen ihn wieder zum Leuchten." % HARZ)
		else:
			main.sync_prog.rpc(main.prog)
	letzt = dz


## Lokal: schneller nach Hause, solange der Strahl auf dich zeigt
func heim_mult() -> float:
	if not brennt() or main.local_player == null:
		return 1.0
	return heim(main._flat(main.local_player.global_position) - main._flat(main.CENTER), main._flat(main.local_player.velocity))


func heim(ab_mitte: Vector3, tempo: Vector3) -> float:
	return HEIM if ab_mitte.length() > DRAUSSEN and tempo.length() > 0.5 and tempo.normalized().dot(-ab_mitte.normalized()) > 0.6 else 1.0


## Der Strahl muss auch von weit weg stimmen, darum in _takt (nur wenige Umformungen)
func _takt(delta: float) -> void:
	if headless:
		return
	var an_ := brennt()
	hell = move_toward(hell, 1.0 if an_ else 0.0, delta * 0.6)
	var sichtbar := hell > 0.01
	licht.visible = sichtbar
	strahl[0].visible = sichtbar
	strahl[1].visible = sichtbar and weg < 0.5
	linse.emission_energy_multiplier = hell * 3.0
	if not sichtbar:
		return
	licht.light_energy = hell * 2.5
	var lp = main.local_player
	var draussen: bool = lp != null and main._flat(lp.global_position).distance_to(main._flat(main.CENTER)) > DRAUSSEN and lp.global_position.y < 25.0
	weg = move_toward(weg, 1.0 if draussen else 0.0, delta * 0.5)
	var lampe: Vector3 = welt(LAMPE)
	var dreh := t() * 0.5
	var ziel: Vector3 = lampe + Vector3(cos(dreh), -0.03, sin(dreh)) * 95.0
	if weg > 0.0 and lp:
		ziel = ziel.lerp(lp.global_position + Vector3(0, KOPF, 0), smoothstep(0.0, 1.0, weg))
	_richten(strahl[0], lampe, ziel, lerpf(4.0, 1.3, weg))
	if weg < 0.5:
		_richten(strahl[1], lampe, lampe + Vector3(-cos(dreh), -0.03, -sin(dreh)) * 95.0, 4.0)
	kopf_n.rotation.y = strahl[0].rotation.y


func _richten(p: Node3D, von: Vector3, nach: Vector3, dick: float) -> void:
	var l := von.distance_to(nach)
	if l < 1.0:
		return
	p.look_at(nach, Vector3.UP)
	var mi: Node3D = p.get_child(0)
	mi.position = Vector3(0, 0, -l * 0.5)
	mi.scale = Vector3(dick, l, dick) * Vector3(hell, 1, hell)


func _nah(_delta: float) -> void:
	if _ziel():
		fk.karte(welt(Vector3(2.6, 2.2, -1.5)), icon, "[b]Leuchtturm[/b]\nHarz für [b]%d[/b] Nächte%s\nBist du nachts draußen, zeigt der Strahl auf dich:\nihm entlang geht es heim, und du läufst [b]15 %% schneller[/b]." % [naechte(), "" if naechte() > 0 else "  [b][color=#7a2a1e](dunkel!)[/color][/b]"])


func _ziel() -> bool:
	return node != null and fk.schaut(welt(TANK), 4.5, 0.85)


func target(_pos: Vector3) -> Array:
	return ["tank"] if _ziel() else []


func prompt(_t: Array) -> String:
	return "[E] %d Harz einfüllen" % HARZ


func use(_t: Array) -> void:
	req_harz.rpc_id(1)


func selbsttest() -> Array:
	var f := []
	if heim(Vector3(100, 0, 0), Vector3(-4, 0, 0)) != HEIM or heim(Vector3(100, 0, 0), Vector3(4, 0, 0)) != 1.0 or heim(Vector3(20, 0, 0), Vector3(-4, 0, 0)) != 1.0:
		f.append("leuchtturm heim")
	var alt = main.prog.get("leuchtturm", null)
	main.prog["leuchtturm"] = {"naechte": 2}
	var dz: float = main.day_time
	letzt = 0.24
	main.day_time = 0.26
	_host(0.1)
	_host(0.1)
	if naechte() != 1:
		f.append("leuchtturm nacht %d" % naechte())
	main.day_time = dz
	letzt = -1.0
	if alt == null:
		main.prog.erase("leuchtturm")
	else:
		main.prog["leuchtturm"] = alt
	return f


func posen() -> void:
	pose("leuchtturm", Vector3(4.0, 0.5, -17.0), Vector3(0, 7.0, 0), 0.32)
	pose("leuchtturm_nacht", Vector3(6.0, 0.5, -20.0), Vector3(0, 7.0, 0), 0.3, func():
		main.prog["leuchtturm"] = {"naechte": 4}
		main.day_time = 0.95
		hell = 1.0)
	main.shot_posen.append(["leuchtturm_heimweg", func():
		main.day_time = 0.95
		weg = 1.0
		var c: Vector3 = main._flat(main.CENTER)
		var r: Vector3 = (main._flat(node.global_position) - c).normalized()
		var p := c + r * 120.0
		for i in 60:  # Stelle ohne Baum vor der Nase
			p = c + r.rotated(Vector3.UP, i * 0.1) * 120.0
			if not main._tree_near(p, 5.0) and not main._tree_near(p.lerp(c, 0.07), 5.0):
				break
		main._pose(p + Vector3(0, 0.5, 0), c, 0.3)])
