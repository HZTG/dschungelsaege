extends Node
## Update 110 Affen verscheuchen (Adrian: lustig, nicht tödlich, holzfäller-thematisch, KEINE Schleuder):
## - Affen-Stand neben der Schmiede: Theke mit Lärm-Topf, Bambus-Spritze und Bananen-Köder, ein Verkäufer ruft die Sachen aus.
##   [E] auf ein Ding = kaufen (fürs ganze Team) bzw. in die Hand nehmen. Taste N wechselt: Waffe -> Topf -> Spritze -> Köder.
## - Rechtsklick benutzt das Ding in der Hand (statt der Waffe):
##   Lärm-Topf: Kelle auf den Topf, KLONG! Affen in 14 m halten sich die Ohren zu, lassen Holz fallen und rennen weg.
##   Bambus-Spritze: Wasserstrahl auf einen Affen. Er schüttelt sich wie ein nasser Hund, lässt das Holz fallen und haut ab.
##   Bananen-Köder: Korb auslegen. Affen in 25 m rennen 40 s lang zu den Bananen und mampfen, statt Holz zu klauen.
## - Die alten Waffen bleiben, aber Affen reagieren jetzt witzig (Pirouette, Hopser, Pfannkuchen ...) und der Wurf hat Schwung.
## Host rechnet alles (req_*), Effekte per rpc. Daten: main.prog.affen {topf, spritze, koeder: true}. Modelle: art/affenabwehr.py.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/affenabwehr.glb"
const WZ := {
	"topf": {"name": "Krachmacher", "preis": 1200.0, "cd": 5.0, "info": "Kelle auf den Topf: Affen in 14 m halten sich die Ohren zu, lassen das Holz fallen und rennen weg."},
	"spritze": {"name": "Bambusspritze", "preis": 8000.0, "cd": 0.9, "info": "Wasserstrahl auf einen Affen (20 m). Er schüttelt sich nass und lässt das Holz fallen."},
	"koeder": {"name": "Bananenköder", "preis": 3000.0, "cd": 30.0, "info": "Korb mit Bananen auslegen. 40 s lang rennen die Affen in 25 m dorthin statt zum Holz."},
}
const SITZ_Y := -0.46  # so tief sitzt ein Affe auf dem Boden
const REIHE := ["topf", "spritze", "koeder"]
const TOPF_R := 14.0
const SPRITZE_R := 20.0
const KOEDER_R := 25.0
const KOEDER_ZEIT := 40.0
const PLATZ := AABB(Vector3(-1.7, 0.1, -2.4), Vector3(4.0, 3.2, 3.6))  # Stand, Kiste, Verkäufer und Platz davor (-Z)
const AUSLAGE := {"topf": Vector3(-0.85, 1.0, 0.05), "spritze": Vector3(0.0, 1.07, 0.05), "koeder": Vector3(0.85, 1.0, 0.05)}
## Reaktion der Affen: Dauer in Sekunden; die Waffen-Reaktionen je Waffen-Index (-2 Schwert, -1 Axt)
const DAUER := {"ohren": 3.5, "nass": 1.8, "mampf": 45.0, "beule": 0.9, "dreh": 0.9, "zappel": 1.2, "hops": 1.0, "kleb": 1.6, "platt": 1.3, "frisur": 1.0}
const TREFFER := {-2: "beule", -1: "beule", 0: "dreh", 1: "zappel", 2: "hops", 3: "kleb", 4: "platt", 5: "frisur"}

var node: Node3D
var verkaeufer: Dictionary
var auslage := {}          # tool -> Node3D auf der Theke
var hand := ""             # was der eigene Spieler gerade in der Hand hat ("" = Waffe)
var sel := {}              # peer -> tool (für die Figuren der anderen)
var hand_nodes := {}       # peer -> Node3D an arm_l
var benutzt := {}          # peer -> [art, zeit] (Arm-Animation 3. Person)
var cd_lokal := 0.0
var ego: Node3D
var ego_teile := {}
var ego_art := ""
var ego_t := 9.0
var ego_w := -1
var koeder_vis: Array = []  # [Node3D, bis]
var host_acc := 0.0
var lauf_acc := 0.0
var cds := {}              # Host: peer -> {tool: zeit}
var koeder: Array = []     # Host: [{pos, bis, peer}]
var platz_t := 0.0
var platziert := 0
var schaut_auf := ""
var ego_halt := -1.0       # Kontrollbilder: Ego-Animation auf diesem Zeitpunkt festhalten
var halten := false        # Kontrollbilder: Affen-Reaktionen laufen endlos


func hat(tool: String) -> bool:
	return bool(main.prog.get("affen", {}).get(tool, false))


# ---------------------------------------------------------------- Host

## Kaufen fürs Team. abstand: nur am Stand (der Selbsttest ruft ohne)
func kauf(s: int, tool: String, abstand := true) -> bool:
	if not multiplayer.is_server() or not WZ.has(tool) or hat(tool):
		return false
	var p = main._player(s)
	if abstand and (p == null or node == null or main._flat(p.global_position).distance_to(main._flat(node.global_position)) > 9.0):
		return false
	var preis: float = main.preis_heute(WZ[tool].preis)
	if main.money < preis:
		main._tell(s, "%s kostet %s. Ihr habt nur %s." % [WZ[tool].name, main.fmt(preis), main.fmt(main.money)])
		return false
	main.money -= preis
	main.rueckgabe.kurz_vorher("affen", preis)
	var a: Dictionary = main.prog.get("affen", {})
	a[tool] = true
	main.prog["affen"] = a
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat %s gekauft! Taste N: in die Hand, Rechtsklick: benutzen." % [main._pname(s), WZ[tool].name])
	kauf_fx.rpc(s, tool)
	return true


@rpc("any_peer", "call_local", "reliable")
func req_kauf(tool: String) -> void:
	if multiplayer.is_server():
		kauf(main._sender(), tool)


@rpc("any_peer", "call_local", "reliable")
func req_einsatz(tool: String, ziel: Vector3, affe: int) -> void:
	if not multiplayer.is_server() or not WZ.has(tool) or not hat(tool) or not ziel.is_finite():
		return
	var s: int = main._sender()
	var p = main._player(s)
	if p == null:
		return
	var jetzt := Time.get_ticks_msec() / 1000.0
	var c: Dictionary = cds.get(s, {})
	if jetzt - float(c.get(tool, -99.0)) < float(WZ[tool].cd) * 0.8:
		return
	c[tool] = jetzt
	cds[s] = c
	var von: Vector3 = p.global_position
	match tool:
		"topf":
			var n := 0
			for i in main.monkeys.size():
				if main._flat(main.monkeys[i].pos).distance_to(main._flat(von)) < TOPF_R and verscheuchen(i, von, "ohren"):
					n += 1
			var n2: int = main.stoerer.einsatz("topf", von, ziel) if main.stoerer else 0  # C7: Ferkel, Tukane, Bande
			if n > 0:
				main._tell(s, "KLONG! %d %s hält sich die Ohren zu." % [n, "Affe" if n == 1 else "Affen"])
			elif n2 > 0:
				main._tell(s, "KLONG! %d Störenfried%s verscheucht." % [n2, "" if n2 == 1 else "e"])
		"spritze":
			if affe >= 0 and affe < main.monkeys.size() and main._flat(main.monkeys[affe].pos).distance_to(main._flat(von)) < SPRITZE_R + 3.0:
				verscheuchen(affe, von, "nass")
			elif main.stoerer:
				main.stoerer.einsatz("spritze", von, ziel)  # C7: Ferkel, Tukane, Bande
		"koeder":
			if main._flat(ziel).distance_to(main._flat(von)) > 8.0:
				ziel = von
			koeder = koeder.filter(func(k): return int(k.peer) != s)  # jeder hat einen Korb
			koeder.append({"pos": ziel, "bis": jetzt + KOEDER_ZEIT, "peer": s})
			_koeder_senden()
	einsatz_fx.rpc(s, tool, ziel)


## Host: Affe erschrickt. Gibt true zurück, wenn er reagiert hat.
func verscheuchen(i: int, von: Vector3, art: String) -> bool:
	var m: Dictionary = main.monkeys[i]
	if m.state in ["ko", "sleep", "griff"]:
		return false
	if m.hold:
		m.hold = false
		main._server_spawn_drop(m.pos + Vector3(0, 0, 1), "holz", m.stolen, m.get("stolen_zone", 0))
		main.notify.rpc("Der Affe lässt vor Schreck das Holz fallen!")
	m.flee_from = main._flat(von)
	m.cd = 14.0
	if art == "nass":
		m.state = "nass"  # unbekannter Zustand: main._monkey_step läuft nur zum Ziel, das ist er selbst
		m.target = m.pos
		m.aw_t = DAUER.nass
	else:
		m.state = "flee"
		m.timer = 5.0
	reakt_fx.rpc(i, art)
	return true


## Host: Waffen-Treffer (main.req_hit_monkey) -> witzige Reaktion
func treffer(i: int, waffe: int) -> void:
	if multiplayer.is_server():
		reakt_fx.rpc(i, TREFFER.get(waffe, "beule"))


func _host_tick(dt: float) -> void:
	var jetzt := Time.get_ticks_msec() / 1000.0
	var alt := koeder.size()
	koeder = koeder.filter(func(k): return float(k.bis) > jetzt)
	if koeder.size() != alt:
		_koeder_senden()
	for i in main.monkeys.size():
		var m: Dictionary = main.monkeys[i]
		if m.state == "nass":
			m.aw_t = float(m.get("aw_t", 0.0)) - dt
			if m.aw_t <= 0.0:
				m.state = "flee"
				m.timer = 4.0
		elif m.state == "koeder":
			var kp: Vector3 = m.get("koeder_pos", Vector3.ZERO)
			var da := false
			for k in koeder:
				if (k.pos as Vector3).distance_to(kp) < 0.5:
					da = true
			if not da:  # Bananen alle: satt und zufrieden
				m.state = "wander"
				m.cd = 15.0
				m.mampft = false
				reakt_fx.rpc(i, "")
			elif not m.get("mampft", false) and m.pos.distance_to(m.target) < 0.4:
				m.mampft = true
				reakt_fx.rpc(i, "mampf")
		elif m.state == "wander" or m.state == "chase" or (m.state == "flee" and m.hold):
			for k in koeder:
				var kp: Vector3 = main._flat(k.pos)
				if main._flat(m.pos).distance_to(kp) < KOEDER_R:
					if m.hold:  # Banane ist besser als Holz
						m.hold = false
						main._server_spawn_drop(m.pos + Vector3(0, 0, 1), "holz", m.stolen, m.get("stolen_zone", 0))
					m.state = "koeder"
					m.koeder_pos = k.pos
					var a: float = i * 2.4
					m.target = kp + Vector3(cos(a), 0, sin(a)) * 0.9 + Vector3(0, m.pos.y, 0)
					m.cd = 10.0
					m.mampft = false
					break


func _koeder_senden() -> void:
	var jetzt := Time.get_ticks_msec() / 1000.0
	var arr := []
	for k in koeder:
		arr.append([k.pos, float(k.bis) - jetzt])
	koeder_sync.rpc(arr)


# ---------------------------------------------------------------- Effekte (alle)

@rpc("authority", "call_local", "reliable")
func reakt_fx(i: int, art: String) -> void:
	if i < 0 or i >= main.monkeys.size():
		return
	var m: Dictionary = main.monkeys[i]
	m.rk = art
	m.rk_t = float(DAUER.get(art, 0.0))
	m.rk_a = 0.0
	if headless or art == "":
		return
	var p: Vector3 = m.node.global_position + Vector3(0, 1.0, 0)
	match art:
		"nass":
			main.chips(p, Color(0.45, 0.7, 1.0), 14)
		"frisur":
			main.chips(p + Vector3(0, 0.4, 0), Color(0.45, 0.3, 0.18), 12)
		"platt":
			main.play_sfx("klack", p, -2.0, 0.6)
		"ohren", "mampf":
			main.play_sfx("kicher", p, -6.0, 1.4 if art == "ohren" else 0.8)


@rpc("authority", "call_local", "reliable")
func kauf_fx(_s: int, tool: String) -> void:
	main.play_sfx("buy", null, 0.0, 1.0)
	if main.kurs and not verkaeufer.is_empty():
		main.kurs.rufen(verkaeufer, "Danke! Die Affen werden staunen!")
	if auslage.has(tool):
		var a: Node3D = auslage[tool]
		var tw := a.create_tween()
		tw.tween_property(a, "position:y", a.position.y + 0.5, 0.2).set_ease(Tween.EASE_OUT)
		tw.tween_property(a, "position:y", a.position.y, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)


@rpc("authority", "call_local", "reliable")
func einsatz_fx(peer: int, tool: String, ziel: Vector3) -> void:
	benutzt[peer] = [tool, 0.0]
	if headless:
		return
	var p = main._player(peer)
	if p == null:
		return
	var hand_pos: Vector3 = p.global_position + Vector3(0, 1.4, 0) - p.global_basis.z * 0.4
	match tool:
		"topf":
			for k in 3:
				get_tree().create_timer(k * 0.17).timeout.connect(func(): main.play_sfx("scheppern", hand_pos, 2.0, randf_range(0.85, 1.15)))
			main.float_text(p.global_position + Vector3(0, 2.7, 0), "KLONG!", Color(1, 0.9, 0.4), 70)
			main._shake_near(hand_pos, 0.15, 6.0)
		"spritze":
			var ziel2: Vector3 = ziel if ziel != Vector3.ZERO else hand_pos - p.global_basis.z * 15.0
			_wasser(hand_pos, ziel2)
			main.play_sfx("spritz", hand_pos, -2.0)
		"koeder":
			_wurf_korb(hand_pos, ziel)


## Wasserstrahl: Tropfen fliegen im Bogen zum Ziel
func _wasser(von: Vector3, ziel: Vector3) -> void:
	var pt := CPUParticles3D.new()
	pt.one_shot = true
	pt.amount = 40
	pt.lifetime = 0.75
	pt.explosiveness = 0.15
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.09, 0.14)
	pt.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.78, 1.0, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pt.material_override = mat
	var d := von.distance_to(ziel)
	pt.direction = Vector3(0, 0.12, -1)  # etwas nach oben, die Schwerkraft macht den Bogen
	pt.spread = 3.0
	pt.initial_velocity_min = d / 0.62
	pt.initial_velocity_max = d / 0.56
	pt.gravity = Vector3(0, -6.0, 0)
	pt.scale_amount_min = 0.7
	pt.scale_amount_max = 1.3
	main.add_child(pt)
	pt.global_position = von
	if von.distance_to(ziel) > 0.5 and absf((ziel - von).normalized().y) < 0.98:
		pt.look_at(ziel, Vector3.UP)
	pt.emitting = true
	get_tree().create_timer(1.0).timeout.connect(func(): main.chips(ziel, Color(0.5, 0.78, 1.0), 10))
	get_tree().create_timer(1.6).timeout.connect(pt.queue_free)


func _wurf_korb(von: Vector3, ziel: Vector3) -> void:
	var k := MeshInstance3D.new()
	k.mesh = main.glb_mesh(GLB, "Koeder")
	main.add_child(k)
	k.global_position = von
	var mitte := (von + ziel) * 0.5 + Vector3(0, 2.0, 0)
	var tw := k.create_tween()
	tw.tween_method(func(t: float):
		k.global_position = von.lerp(mitte, t).lerp(mitte.lerp(ziel, t), t)
		k.rotation.y = t * TAU, 0.0, 1.0, 0.55)
	tw.tween_callback(func():
		main.play_sfx("plumps", ziel, -6.0, 1.2)
		main.chips(ziel, Color(1, 0.85, 0.2), 6)
		k.queue_free())


@rpc("authority", "call_local", "reliable")
func koeder_sync(arr: Array) -> void:
	if headless:
		return
	for kv in koeder_vis:
		(kv[0] as Node3D).queue_free()
	koeder_vis.clear()
	var jetzt := Time.get_ticks_msec() / 1000.0
	for a in arr:
		var k := MeshInstance3D.new()
		k.mesh = main.glb_mesh(GLB, "Koeder")
		main.add_child(k)
		k.global_position = a[0]
		koeder_vis.append([k, jetzt + float(a[1])])


@rpc("any_peer", "call_local", "reliable")
func waehle(tool: String) -> void:
	if tool != "" and not WZ.has(tool):
		return
	var s := multiplayer.get_remote_sender_id()
	sel[s if s != 0 else multiplayer.get_unique_id()] = tool


## Hook aus main.show_shot: Waffe wird geworfen (alle Clients) -> Arm schwingt, in der Ego-Sicht mit Schwung und Trick
func wurf_fx(waffe: int) -> void:
	var s := multiplayer.get_remote_sender_id()
	if s == 0:
		s = multiplayer.get_unique_id()
	benutzt[s] = ["wurf", 0.0]
	if s == multiplayer.get_unique_id():
		ego_art = "wurf"
		ego_t = 0.0
		ego_w = waffe


# ---------------------------------------------------------------- Affen-Animation (Hook in main._animate_monkey)

## Gibt true zurück, wenn hier animiert wurde (dann überspringt main die normale Animation)
func anim(m: Dictionary, delta: float) -> bool:
	if main.funktionen.affenbande.anim(m, delta):  # Update 163: hackt mit dem Stock nach oder winkt
		return true
	var art: String = m.get("rk", "")
	if art == "":
		return false
	m.rk_t -= delta
	m.rk_a += delta
	if halten:
		m.rk_t = 99.0
		m.rk_a = fmod(m.rk_a, minf(float(DAUER.get(art, 1.0)), 2.5))
	var vis: Node3D = m.vis
	if m.rk_t <= 0.0 or m.state == "sleep" or (art != "mampf" and art != "ohren" and m.rk_a > 3.0):
		m.rk = ""
		vis.rotation.y = 0.0
		vis.scale = Vector3.ONE
		return false
	var pa: Dictionary = m.parts
	var a: float = m.rk_a
	var k := minf(1.0, delta * 12.0)
	vis.rotation.x = 0.0
	vis.rotation.z = lerpf(vis.rotation.z, 0.0, k)
	match art:
		"ohren":  # rennt weg und hält sich die Ohren zu
			m.hop += delta * 14.0
			var sw := sin(m.hop) * 0.9
			vis.position.y = main.Gang.BODEN + absf(sin(m.hop)) * 0.2
			vis.rotation.x = -0.3
			pa.AffeBeinL.rotation.x = sw
			pa.AffeBeinR.rotation.x = -sw
			pa.AffeArmL.rotation = Vector3(-2.45, 0, 0.6)
			pa.AffeArmR.rotation = Vector3(-2.45, 0, -0.6)
			pa.AffeKopf.rotation = Vector3(0.15, sin(a * 22.0) * 0.45, 0)
			pa.AffeSchwanz.rotation.y = sin(a * 30.0) * 0.8
		"nass":  # schüttelt sich wie ein nasser Hund
			var st := exp(-a * 0.9)
			vis.position.y = main.Gang.BODEN
			vis.rotation.y = sin(a * 38.0) * 0.55 * st
			pa.AffeArmL.rotation = Vector3(0, 0, -1.1)
			pa.AffeArmR.rotation = Vector3(0, 0, 1.1)
			pa.AffeKopf.rotation = Vector3(0, -sin(a * 38.0) * 0.6 * st, 0)
			pa.AffeBeinL.rotation.x = 0.0
			pa.AffeBeinR.rotation.x = 0.0
			if not headless and fmod(a, 0.2) < delta:
				main.chips(m.node.global_position + Vector3(0, 1.0, 0), Color(0.45, 0.7, 1.0), 4)
		"mampf":  # sitzt bei den Bananen und futtert
			if a < 1.0:
				for kv in koeder_vis:  # Gesicht zum Korb
					var zu: Vector3 = (kv[0] as Node3D).global_position - m.node.global_position
					if Vector2(zu.x, zu.z).length() < 2.0:
						m.node.rotation.y = lerp_angle(m.node.rotation.y, atan2(-zu.x, -zu.z), k)
			vis.position.y = lerpf(vis.position.y, SITZ_Y, k)
			pa.AffeBeinL.rotation.x = 1.4
			pa.AffeBeinR.rotation.x = 1.4
			var e := sin(a * 7.0)
			pa.AffeArmL.rotation = Vector3(1.4 + e * 0.4, 0, 0.45)  # abwechselnd vom Boden zum Mund
			pa.AffeArmR.rotation = Vector3(1.4 - e * 0.4, 0, -0.45)
			pa.AffeKopf.rotation = Vector3(-0.1 + sin(a * 14.0) * 0.08, sin(a * 0.8) * 0.3, 0)
			pa.AffeSchwanz.rotation.y = sin(a * 5.0) * 0.9
		"beule":  # Axt/Schwert: Kopf eiert
			pa.AffeKopf.rotation = Vector3(sin(a * 12.0) * 0.35, 0, cos(a * 12.0) * 0.35)
			vis.rotation.z = sin(a * 9.0) * 0.15
		"dreh":  # Wurfbeil: Pirouette mit ausgestreckten Armen
			var f := a / DAUER.dreh
			vis.rotation.y = smoothstep(0.0, 1.0, f) * TAU * 2.0
			vis.position.y = sin(f * PI) * 0.45
			pa.AffeArmL.rotation = Vector3(0, 0, -1.35)
			pa.AffeArmR.rotation = Vector3(0, 0, 1.35)
		"zappel":  # Flößerhaken: hängt in der Luft und strampelt
			vis.position.y = 0.55 + sin(a * 4.0) * 0.08
			pa.AffeBeinL.rotation.x = sin(a * 30.0) * 1.0
			pa.AffeBeinR.rotation.x = -sin(a * 30.0) * 1.0
			pa.AffeArmL.rotation = Vector3(-2.6 + sin(a * 26.0) * 0.4, 0, -0.3)
			pa.AffeArmR.rotation = Vector3(-2.6 - sin(a * 26.0) * 0.4, 0, 0.3)
		"hops":  # Keil-Armbrust: Hopser, Hände an den Po
			vis.position.y = sin(a / DAUER.hops * PI) * 1.3
			pa.AffeArmL.rotation = Vector3(-0.9, 0, 0.35)
			pa.AffeArmR.rotation = Vector3(-0.9, 0, -0.35)
			pa.AffeBeinL.rotation.x = 0.6
			pa.AffeBeinR.rotation.x = 0.6
		"kleb":  # Harz: klebt fest und zieht sich lang
			var q := sin(a * 5.0)
			vis.scale = Vector3(1.0 - q * 0.12, 1.0 + q * 0.18, 1.0 - q * 0.12)
			vis.position.y = main.Gang.BODEN
			pa.AffeArmL.rotation = Vector3(-0.3, 0, -0.1)
			pa.AffeArmR.rotation = Vector3(-0.3, 0, 0.1)
			pa.AffeBeinL.rotation.x = sin(a * 14.0) * 0.25
			pa.AffeBeinR.rotation.x = -sin(a * 14.0) * 0.25
		"platt":  # Stamm-Kanone: Pfannkuchen, dann ploppt er zurück
			vis.position.y = main.Gang.BODEN
			if a < 0.7:
				vis.scale = Vector3(1.5, 0.25, 1.5)
			else:
				var b := a - 0.7
				var w := sin(b * 22.0) * 0.35 * exp(-b * 5.0)
				vis.scale = Vector3(1.0 - w * 0.5, 1.0 + w, 1.0 - w * 0.5)
			pa.AffeArmL.rotation = Vector3(0, 0, -1.5)
			pa.AffeArmR.rotation = Vector3(0, 0, 1.5)
		"frisur":  # Sägen-Werfer: Fell ab, Kopf dreht sich verdutzt
			pa.AffeKopf.rotation = Vector3(0, a * 14.0, 0)
			vis.position.y = absf(sin(a * 10.0)) * 0.15
			pa.AffeArmL.rotation = Vector3(-2.8, 0, 0.5)
			pa.AffeArmR.rotation = Vector3(-2.8, 0, -0.5)
	return true


## Pause unterwegs: schaut sich um, kratzt sich am Kopf oder sitzt da und wippt mit den Füßen. Aufruf aus main._animate_monkey
func rast(m: Dictionary, delta: float) -> void:
	m["sitzt"] = float(m.get("sitzt", 0.0)) + delta
	var a: float = m.sitzt
	var k := minf(1.0, delta * 7.0)
	var pa: Dictionary = m.parts
	var art := int(m.hop) % 3 if a > 0.4 else 0  # hop zählt nur beim Laufen, also bleibt es eine Pause lang gleich
	var sitzt := art != 0
	var kratzt: bool = art == 1 and fmod(a, 2.6) > 1.1
	m.vis.rotation = (m.vis.rotation as Vector3).lerp(Vector3.ZERO, k)
	m.vis.position.y = lerpf(m.vis.position.y, SITZ_Y if sitzt else main.Gang.BODEN, k)
	var fuss := sin(a * 5.0) * 0.18 if art == 2 else 0.0
	pa.AffeBeinL.rotation.x = lerpf(pa.AffeBeinL.rotation.x, 1.4 + fuss if sitzt else 0.0, k)
	pa.AffeBeinR.rotation.x = lerpf(pa.AffeBeinR.rotation.x, 1.4 - fuss if sitzt else 0.0, k)
	pa.AffeArmL.rotation = (pa.AffeArmL.rotation as Vector3).lerp(Vector3(0.95 if sitzt else 0.05, 0, -0.15), k)
	pa.AffeArmR.rotation = (pa.AffeArmR.rotation as Vector3).lerp(Vector3(2.7 + sin(a * 22.0) * 0.15, 0, -0.3) if kratzt else Vector3(0.95 if sitzt else 0.05, 0, 0.15), k)
	pa.AffeKopf.rotation = (pa.AffeKopf.rotation as Vector3).lerp(Vector3(0, sin(a * 1.1) * 0.7 if art == 0 else 0.0, sin(a * 2.5) * 0.18 if art == 2 else (0.2 if kratzt else 0.0)), k)
	pa.AffeSchwanz.rotation.y = sin(a * 2.2) * 0.5


# ---------------------------------------------------------------- Bauen, Ort

func bauen() -> void:
	node = Node3D.new()
	node.name = "AffenStand"
	main.add_child(node)
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh("res://models/handel.glb", "AffenStand")  # Update 149: art/handel.py
	node.add_child(m)
	var body := StaticBody3D.new()
	node.add_child(body)
	for b in [[Vector3(2.8, 1.0, 0.9), Vector3(0, 0.5, 0)], [Vector3(0.3, 2.7, 0.3), Vector3(-1.35, 1.35, 0.4)], [Vector3(0.3, 2.7, 0.3), Vector3(1.35, 1.35, 0.4)],
			[Vector3(0.65, 0.45, 0.55), Vector3(1.75, 0.22, -0.2)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = b[0]
		cs.shape = bx
		cs.position = b[1]
		body.add_child(cs)
	for t in REIHE:
		var a := Node3D.new()
		a.position = AUSLAGE[t]
		node.add_child(a)
		var teile := [["Topf", Vector3.ZERO, Vector3(0, 0.3, 0)], ["Kelle", Vector3(0.28, 0.02, 0.15), Vector3(PI / 2, 0, 0.3)]] if t == "topf" else (
			[["SpritzeRohr", Vector3.ZERO, Vector3(0, 0.6, 0)], ["SpritzeKolben", Vector3.ZERO, Vector3(0, 0.6, 0)]] if t == "spritze" else [["Koeder", Vector3.ZERO, Vector3.ZERO]])
		for tl in teile:
			var mi := MeshInstance3D.new()
			mi.mesh = main.glb_mesh(GLB, tl[0])
			mi.position = tl[1]
			mi.rotation = tl[2]
			a.add_child(mi)
		auslage[t] = a
	if main.kurs:
		verkaeufer = main.kurs.ausrufer_bauen(node, Vector3(0.2, 0, 0.95), 0.0)
	_platz()


## Neben der Schmiede (dort gibt es auch die Waffen), Theke zur Camp-Mitte
func _platz() -> void:
	if main.kurs == null:
		return
	var c: Vector3 = main.station_pos.get("schmiede", main.FIRE_POS)
	main.kurs.platz_suchen(node, PLATZ, c, [7.0, 9.0, 11.0, 13.5, 16.0, 19.0, 23.0], main.kurs.node, main.kurs.PLATZ)


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 6.0) or (platziert == 1 and platz_t > 9.5):  # nach der Kurs-Tafel
		platziert += 1
		_platz()
	if multiplayer.is_server():
		host_acc += delta
		if host_acc >= 0.1:
			_host_tick(host_acc)
			host_acc = 0.0
	if headless:
		return
	if main.kurs and not verkaeufer.is_empty():
		main.kurs.ausrufer_tick(verkaeufer, delta, _satz)
	for t in auslage:  # Auslage dreht sich leicht hin und her
		(auslage[t] as Node3D).rotation.y = sin(Time.get_ticks_msec() * 0.001 + float(REIHE.find(t))) * 0.15
	var jetzt := Time.get_ticks_msec() / 1000.0
	for kv in koeder_vis:  # Korb wird leerer (kleiner), je länger gefuttert wird
		var rest: float = float(kv[1]) - jetzt
		(kv[0] as Node3D).scale = Vector3.ONE * clampf(0.55 + rest / KOEDER_ZEIT * 0.45, 0.55, 1.0)
	lauf_acc -= delta
	if lauf_acc <= 0.0:
		lauf_acc = 0.5
		_haende()
	_arme(delta)
	_ego(delta)
	_eingabe(delta)
	schaut_auf = _schaut()
	if schaut_auf != "" or _schaut_stand():
		_karte()
		if not verkaeufer.is_empty():  # Update 195: die Info-Tafel lag über der Sprechblase
			(verkaeufer.blase as Label3D).visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("affensache") and main.in_game and main.overlay_kind == "" and main.local_player:
		wechseln()


## Taste N: Waffe -> Topf -> Spritze -> Köder (nur gekaufte)
func wechseln() -> void:
	var liste := [""]
	for t in REIHE:
		if hat(t):
			liste.append(t)
	if liste.size() == 1:
		main.notify_local("Noch nichts gegen Affen. Am Affenstand im Viertel Handel gibt es Krachmacher, Spritze und Köder.")
		return
	hand = liste[(liste.find(hand) + 1) % liste.size()]
	waehle.rpc(hand)
	main.notify_local(("%s in der Hand. Rechtsklick: benutzen." % WZ[hand].name) if hand != "" else ("Waffe in der Hand." if main.weapon_level > 0 else "Hände frei."))


func _eingabe(delta: float) -> void:
	cd_lokal = maxf(0.0, cd_lokal - delta)
	var lp = main.local_player
	if hand == "" or lp == null or cd_lokal > 0.0 or main.build_mode or main.overlay_kind != "" or not hat(hand) or main.schleichen.haelt(lp.peer_id):
		return
	if not (Input.is_action_pressed("shoot") or (main.hotbar.waffe_dran() and Input.is_action_pressed("chop"))) or not lp._playing():
		return
	cd_lokal = float(WZ[hand].cd)
	var ziel := Vector3.ZERO
	var affe := -1
	if hand == "spritze":
		var hit: Dictionary = lp._aim(SPRITZE_R)
		ziel = main.interact.auge() + main.interact.richtung() * SPRITZE_R
		if not hit.is_empty():
			ziel = hit.position
			if is_instance_valid(hit.collider) and hit.collider.has_meta("monkey_index"):
				affe = int(hit.collider.get_meta("monkey_index"))
		if lp.mob and affe < 0:
			affe = lp.affe_vorn(SPRITZE_R)
			if affe >= 0:
				ziel = main.monkeys[affe].node.global_position + Vector3(0, 0.8, 0)
	elif hand == "koeder":
		var vor: Vector3 = main._flat(main.interact.richtung()).normalized()
		ziel = lp.global_position + vor * 3.0
	ego_art = hand
	ego_t = 0.0
	req_einsatz.rpc_id(1, hand, ziel, affe)


# ---------------------------------------------------------------- Hand (3. Person) und Ego-Sicht

func _haende() -> void:
	if main.players_node == null:
		return
	var me := multiplayer.get_unique_id()
	sel[me] = hand
	for p in main.players_node.get_children():
		var id := int(str(p.name)) if str(p.name).is_valid_int() else 0
		var t: String = sel.get(id, "")
		var hn: Node3D = hand_nodes.get(id)
		if hn != null and not is_instance_valid(hn):
			hn = null
		if hn == null and t != "" and p.get("arm_l"):
			hn = Node3D.new()
			hn.position = Vector3(0, -0.45, 0)
			hn.rotation.x = -PI / 2
			p.arm_l.add_child(hn)
			hand_nodes[id] = hn
		if hn and str(hn.get_meta("t", "")) != t:
			hn.set_meta("t", t)
			for c in hn.get_children():
				c.queue_free()
			var mn: String = {"topf": "Topf", "spritze": "SpritzeRohr", "koeder": "Koeder"}.get(t, "")
			if mn != "":
				var mi := MeshInstance3D.new()
				mi.mesh = main.glb_mesh(GLB, mn)
				hn.add_child(mi)
		if p.get("weapon_pivot"):
			p.weapon_pivot.visible = t == ""


## Arm-Schwung der Figuren beim Benutzen (überschreibt kurz die Lauf-Animation)
func _arme(delta: float) -> void:
	for id in benutzt.keys():
		var b: Array = benutzt[id]
		b[1] = float(b[1]) + delta
		var p = main._player(id)
		if p == null or float(b[1]) > 0.8:
			benutzt.erase(id)
			continue
		var a: float = b[1]
		match str(b[0]):
			"topf":
				p.arm_l.rotation.x = 1.5 + sin(a * 36.0) * 0.25
				p.arm_r.rotation.x = 1.2 + absf(sin(a * 18.0)) * 1.2
			"spritze":
				p.arm_l.rotation.x = 1.55
			"koeder":
				p.arm_l.rotation.x = lerpf(-0.8, 2.4, smoothstep(0.0, 0.35, a))
			"wurf":  # ausholen, mit Schwung werfen, nachschwingen
				p.arm_l.rotation.x = lerpf(-1.0, 2.7, smoothstep(0.1, 0.3, a)) - sin(clampf(a - 0.3, 0.0, 0.5) * 18.0) * 0.3 * exp(-a * 3.0)


func _ego_bauen() -> void:
	var lp = main.local_player
	ego = Node3D.new()
	ego.position = Vector3(-0.36, -0.4, -0.7)
	ego.rotation = Vector3(0.1, -0.3, 0)
	lp.nah.add_child(ego)
	for t in [["topf", "Topf"], ["kelle", "Kelle"], ["rohr", "SpritzeRohr"], ["kolben", "SpritzeKolben"], ["koeder", "Koeder"]]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, t[1])
		mi.scale = Vector3.ONE * 0.6
		mi.visible = false
		ego.add_child(mi)
		ego_teile[t[0]] = mi
	var w := MeshInstance3D.new()
	w.scale = Vector3.ONE * 0.6
	w.visible = false
	ego.add_child(w)
	ego_teile["waffe"] = w
	ego_teile["faust2"] = main.haende.neue_hand(true, ego)   # rechts an der Kelle
	ego_teile["faust"] = main.haende.neue_hand(true, ego)   # Update 224: vorher schwebten Waffe, Topf und Spritze ohne Hand im Bild


## Auf den Topf schlagen braucht beide Hände, so lange ist die Axt weg (hotbar.gd)
func klopft() -> bool:
	return ego_art == "topf" and ego_t < 0.8 and ego != null and is_instance_valid(ego) and ego.visible


## Die Hand am Griff: so wie am Axtstiel (player.gd), links gespiegelt
func _ego_faust(lp: Node, rechts: bool) -> void:
	var s := 1.0 if rechts else -1.0
	var f: Node3D = ego_teile.faust
	f.visible = true
	f.basis = main.haende.hand_basis(Basis.from_euler(Vector3(0.12, 0.0, -PI / 2.0 * s)), not rechts)
	f.scale *= 1.3
	f.position = Vector3(0.035 * s, -0.02, 0.085)
	main.haende.ellbogen(f, Vector3(1.3 * s, -0.95, -0.45))


func _ego(delta: float) -> void:
	var lp = main.local_player
	if lp == null or lp.cam == null:
		return
	if ego == null or not is_instance_valid(ego):
		_ego_bauen()
	ego_t = ego_halt if ego_halt >= 0.0 else ego_t + delta
	var art := ego_art if ego_t < 0.8 else ""
	var zeigt := hand if art == "" or art == "wurf" else art
	if art == "wurf":
		zeigt = "wurf"
	var rechts: bool = main.hotbar.waffe_dran()  # aus der Leiste gewählt: liegt vorn in der rechten Hand
	if rechts and zeigt == "" and main.weapon_level > 0:
		zeigt = "wurf"
		ego_w = main.weapon_level - 1
	ego.visible = lp.first_person and (zeigt != "") and main.overlay_kind == "" and not main.schleichen.haelt(lp.peer_id)
	if not ego.visible:
		return
	var tt: Dictionary = ego_teile
	tt.topf.visible = zeigt == "topf"
	tt.kelle.visible = zeigt == "topf"
	tt.rohr.visible = zeigt == "spritze"
	tt.kolben.visible = zeigt == "spritze"
	tt.koeder.visible = zeigt == "koeder"
	tt.waffe.visible = zeigt == "wurf"
	_ego_faust(lp, rechts)
	tt.faust2.visible = art == "topf"
	var a := ego_t
	var k := minf(1.0, delta * 12.0)
	ego.position = ego.position.lerp(Vector3(0.36 if rechts else -0.36, -0.4, -0.7), k)
	ego.rotation = ego.rotation.lerp(Vector3(0.1, 0.3 if rechts else -0.3, 0), k)
	match zeigt:
		"topf":
			tt.topf.position = Vector3(0, -0.05, 0)
			tt.topf.rotation = Vector3(0.5, 0, 0)
			if art == "topf":  # drei Schläge, Topf wackelt
				var s := absf(sin(a * 17.0))
				tt.kelle.position = Vector3(0.22, 0.1, 0.02)
				tt.kelle.rotation = Vector3(-0.3 - s * 1.3, 0, 0.5)
				tt.faust2.transform = Transform3D(main.haende.hand_basis(Basis.from_euler(Vector3(0.3, 0, 0.5)), false), tt.kelle.position)
				main.haende.ellbogen(tt.faust2, Vector3(1.1, -0.95, -0.3))
				tt.topf.position.y = -0.05 - (1.0 - s) * 0.03
				tt.topf.rotation.z = sin(a * 40.0) * 0.12 * exp(-a * 3.0)
			else:
				tt.kelle.position = Vector3(0.13, 0.22, -0.16)   # steht im Topf, die rechte Hand hält ja die Axt
				tt.kelle.rotation = Vector3(0, 0, PI - 0.5)
		"spritze":
			tt.rohr.position = Vector3(0.1, 0.05, 0)
			tt.rohr.rotation = Vector3(0.05, 0.3, 0)
			tt.kolben.rotation = tt.rohr.rotation
			var push := 0.0
			if art == "spritze":
				push = smoothstep(0.0, 0.12, a) * (1.0 - smoothstep(0.25, 0.8, a))
				ego.position.z = -0.7 + push * 0.06  # Rückstoß
			tt.kolben.position = tt.rohr.position + Vector3(0, 0, 0.15 * (1.0 - push)).rotated(Vector3.UP, 0.3)
		"koeder":
			if art == "koeder":  # ausholen, nach vorne werfen, neuer Korb kommt von unten
				if a < 0.2:
					tt.koeder.position = Vector3(0, 0.1 * a / 0.2, 0.15 * a / 0.2)
				elif a < 0.35:
					tt.koeder.position = Vector3(0, 0.1, 0.15).lerp(Vector3(0.1, 0.2, -0.8), (a - 0.2) / 0.15)
				else:
					tt.koeder.position = Vector3(0, -0.5 + 0.5 * smoothstep(0.35, 0.8, a), 0)
				tt.koeder.visible = a < 0.32 or a > 0.45
			else:
				tt.koeder.position = Vector3(0, -0.05, 0)
		"wurf":
			if int(tt.waffe.get_meta("w", -9)) != ego_w and ego_w >= 0 and ego_w < main.WEAPONS.size():
				tt.waffe.set_meta("w", ego_w)
				tt.waffe.mesh = main.glb_mesh("res://models/werkzeug.glb", main.WEAPONS[ego_w].model)
			# Trick: einmal in der Hand drehen, ausholen, Wurf, leere Hand, Waffe kommt mit Wackler zurück
			tt.waffe.rotation = Vector3(-0.2, 0, 0)
			tt.waffe.position = Vector3.ZERO
			if a < 0.18:
				tt.waffe.rotation.z = a / 0.18 * TAU
				ego.rotation.x = 0.1 + a / 0.18 * 0.5
			elif a < 0.3:
				ego.rotation.x = lerpf(0.6, -0.9, (a - 0.18) / 0.12)
				tt.waffe.visible = a < 0.26
			else:
				tt.waffe.position.y = -0.4 + 0.4 * smoothstep(0.3, 0.7, a)
				tt.waffe.rotation.z = sin(a * 25.0) * 0.3 * exp(-(a - 0.3) * 5.0)


# ---------------------------------------------------------------- [E] am Stand, Karte

func _schaut() -> String:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode or node == null:
		return ""
	if main._flat(lp.global_position).distance_to(main._flat(node.global_position)) > 6.0:
		return ""
	var best := ""
	var bd := 0.93
	for t in auslage:
		var d: float = main.interact.blick((auslage[t] as Node3D).global_position, self)
		if d > bd:
			bd = d
			best = t
	return best


func _schaut_stand() -> bool:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "":
		return false
	var ziel: Vector3 = node.global_transform * Vector3(0, 1.6, 0)
	if main._flat(lp.global_position).distance_to(main._flat(ziel)) > 10.0:
		return false
	return main.interact.blick(ziel, self) > 0.85


func target(_pos: Vector3) -> Array:
	var t := _schaut()
	return ["affen", t] if t != "" else []


func prompt(t: Array) -> String:
	var tool: String = t[1]
	if hat(tool):
		return "[E] %s in die Hand nehmen" % WZ[tool].name
	return "[E] %s kaufen: %s" % [WZ[tool].name, main.fmt(main.preis_heute(WZ[tool].preis))]


func use(t: Array) -> void:
	var tool: String = t[1]
	if hat(tool):
		hand = tool
		waehle.rpc(hand)
		main.notify_local("%s in der Hand. Rechtsklick: benutzen. Taste N: wechseln." % WZ[tool].name)
	else:
		req_kauf.rpc_id(1, tool)


func _karte() -> void:
	if main.stationen == null:
		return
	var s := "[b]Affenschreck[/b]  ·  tut keinem Affen weh"
	if schaut_auf != "":
		var w: Dictionary = WZ[schaut_auf]
		s = "[b]%s[/b]  ·  %s\n%s" % [w.name, "gekauft" if hat(schaut_auf) else "kostet %s Geld" % main.fmt(main.preis_heute(w.preis)), w.info]
	else:
		for t in REIHE:
			s += "\n%s: %s" % [WZ[t].name, "gekauft" if hat(t) else main.fmt(main.preis_heute(WZ[t].preis))]
	s += "\n[color=#6b4a1e][N] wechselt, Rechtsklick benutzt.[/color]"
	main.stationen.fremd = [node.global_transform * Vector3(-1.9, 2.0, 0), main.icon_tex("affe"), s]


func _satz() -> String:
	var fehlt := []
	for t in REIHE:
		if not hat(t):
			fehlt.append(t)
	if fehlt.is_empty():
		return ["Na? Zittern die Affen schon?", "Nachschub Bananen? Die wachsen hier überall!", "Klong macht der Topf, weg sind die Affen!"].pick_random()
	match str(fehlt.pick_random()):
		"topf":
			return "Krachmacher! Affen hassen Krach! Nur %s!" % main.fmt(main.preis_heute(WZ.topf.preis))
		"spritze":
			return "Nasse Affen klauen nicht! Bambusspritze, %s!" % main.fmt(main.preis_heute(WZ.spritze.preis))
	return "Bananenköder! Affen lieben Bananen mehr als Holz!"


# ---------------------------------------------------------------- Prüfen

## Selbsttest (Host): Kauf, Topf, Spritze, Köder, Treffer-Reaktion
func selbsttest() -> Array:
	var f := []
	var alt_prog = main.prog.get("affen")
	var alt_geld: float = main.money
	main.prog.erase("affen")
	main.money = 0.0
	if kauf(1, "topf", false):
		f.append("affen kauf ohne geld")
	main.money = 1.0e6
	if not kauf(1, "topf", false) or not hat("topf") or absf(main.money - (1.0e6 - WZ.topf.preis)) > 0.01:
		f.append("affen kauf")
	if kauf(1, "topf", false):
		f.append("affen doppelt")
	var i := 4
	var m: Dictionary = main.monkeys[i]
	var ms := {"state": m.state, "pos": m.pos, "hold": m.hold, "target": m.target, "cd": m.cd}
	m.state = "wander"
	m.hold = true
	m.stolen = 5.0
	if not verscheuchen(i, m.pos + Vector3(2, 0, 0), "ohren") or m.state != "flee" or m.hold:
		f.append("affen topf %s %s" % [m.state, m.hold])
	m.state = "wander"
	verscheuchen(i, m.pos + Vector3(2, 0, 0), "nass")
	_host_tick(DAUER.nass + 0.1)
	if m.state != "flee":
		f.append("affen nass %s" % m.state)
	m.state = "wander"
	koeder = [{"pos": m.pos + Vector3(5, 0, 0), "bis": Time.get_ticks_msec() / 1000.0 + 30.0, "peer": 1}]
	_host_tick(0.1)
	if m.state != "koeder" or (m.target as Vector3).distance_to(m.pos + Vector3(5, 0, 0)) > 1.5:
		f.append("affen koeder %s" % m.state)
	koeder.clear()
	_host_tick(0.1)
	if m.state != "wander":
		f.append("affen koeder ende %s" % m.state)
	treffer(i, 4)
	if str(m.get("rk", "")) != "platt":
		f.append("affen treffer %s" % m.get("rk", ""))
	for k in ms:
		m[k] = ms[k]
	m.rk = ""
	koeder.clear()
	_koeder_senden()
	if alt_prog == null:
		main.prog.erase("affen")
	else:
		main.prog["affen"] = alt_prog
	main.money = alt_geld
	return f


## --u110check: was steckt im Stand?
func pruef() -> Array:
	return main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)


## --u110: Kontrollbild-Posen (Haupt-Thread macht die Bilder)
func posen() -> void:
	var ma = main
	var lp = ma.local_player
	var an: Node3D = node
	var kn: Node3D = main.kurs.node
	ma.prog["affen"] = {"topf": true, "spritze": true, "koeder": true}
	var vor_mir := func(arten: Array, abst: float) -> void:  # Affen vor die Kamera stellen
		ma.shot_freeze = true
		halten = true
		await get_tree().create_timer(0.4).timeout
		var fw: Vector3 = ma._flat(-lp.blick().basis.z).normalized()
		var rechts := fw.cross(Vector3.UP)
		for k in 3:
			var mk: Dictionary = ma.monkeys[k]
			mk.state = "wander"
			mk.hold = false
			mk.pos = lp.global_position + fw * (abst + k * 0.8) + rechts * ((k - 1) * 1.8) + Vector3(0, -0.05, 0)
			mk.target = mk.pos
			mk.node.position = mk.pos
			mk.node.rotation.y = atan2(-fw.x, -fw.z) + (PI if arten[k] != "mampf" and arten[k] != "nass" else 0.0)
			mk.node.visible = arten[k] != ""
			reakt_fx(k, arten[k])
	ma.shot_posen.append(["affen_stand", func():
		ma._pose(an.global_transform * Vector3(1.2, 0.5, -6.5), an.global_transform * Vector3(0, 1.4, 0), -0.12)
		main.kurs.rufen(verkaeufer, "Krachmacher! Affen hassen Krach!")])
	ma.shot_posen.append(["laerm_topf", func():
		ma._pose(kn.global_transform * Vector3(0, 0.5, -9.0), kn.global_transform * Vector3(0, 0.5, -30.0), -0.05)
		hand = "topf"
		ego_art = "topf"
		ego_halt = 0.08
		await vor_mir.call(["ohren", "ohren", "ohren"], 4.0)])
	ma.shot_posen.append(["spritze", func():
		hand = "spritze"
		ego_art = "spritze"
		ego_halt = 0.15
		await vor_mir.call(["", "nass", ""], 7.0)
		get_tree().create_timer(0.75).timeout.connect(func(): einsatz_fx(multiplayer.get_unique_id(), "spritze", ma.monkeys[1].pos + Vector3(0, 1.0, 0)))])
	ma.shot_posen.append(["koeder", func():
		hand = "koeder"
		ego_halt = -1.0
		ego_art = ""
		if lp.first_person:
			lp.toggle_view()
		await vor_mir.call(["mampf", "mampf", "mampf"], 6.0)
		var kp: Vector3 = ma.monkeys[1].pos + ma._flat(lp.global_position - ma.monkeys[1].pos).normalized() * 1.0
		koeder_sync([[kp, 30.0]])
		for k in 3:  # im Kreis um den Korb, Blick zum Korb
			var mk: Dictionary = ma.monkeys[k]
			var a := k * TAU / 3.0
			mk.pos = kp + Vector3(cos(a), 0, sin(a)) * 0.95
			mk.node.position = mk.pos
			var zu: Vector3 = kp - mk.pos
			mk.node.rotation.y = atan2(-zu.x, -zu.z)
		lp.spring.spring_length = 4.5
		lp.pitch = -0.4])
	ma.shot_posen.append(["treffer", func():
		hand = ""
		await vor_mir.call(["dreh", "platt", "hops"], 6.0)])
	ma.shot_posen.append(["kurs_tafel", func():
		ma._pose(kn.global_transform * Vector3(-0.6, 0.5, -6.0), kn.global_transform * Vector3(0, 1.9, 0), 0.02)
		main.kurs.rufen(main.kurs.ausrufer, main.kurs._satz_angebot())])
	ma.shot_posen.append(["kurs_nah", func(): ma._pose(kn.global_transform * Vector3(0, 0.5, -3.0), kn.global_transform * Vector3(0, 1.85, 0), 0.0)])


## --u110check: Überschneidungen von Stand und Kurs-Tafel ausgeben
func check() -> void:
	await get_tree().create_timer(11.0).timeout
	for z in pruef():
		print("U110CHECK stand ", z.get_path(), " ", z.global_position)
	for z in main.kurs.pruef():
		print("U110CHECK kurs ", z.get_path(), " ", z.global_position)
	if (node.global_transform * PLATZ).intersects(main.kurs.node.global_transform * main.kurs.PLATZ):
		print("U110CHECK stand und kurs überlappen")
	print("U110CHECK platz stand ", node.global_position, " schmiede ", main.station_pos.get("schmiede"), " kurs ", main.kurs.node.global_position, " hof ", main.holzhof.node.global_position)
	print("U110CHECK fertig")
