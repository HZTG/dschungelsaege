extends "res://einfallort.gd"
## Update 168 (w_19) Etwas richtig Seltenes: in einer von zehntausend Nächten kommt der Mond herunter und redet mit EINEM Spieler.
## Rechnung: rund 100 Nächte Spielzeit im Leben eines Spielers x 0,0001 = einer von hundert sieht ihn je. Nur dieser eine sieht ihn, die anderen im
## Team glauben ihm kein Wort. Als Beweis hängt danach ein kleiner Mond-Krümel an seinem Gürtel (look.gd), den sehen alle.
## Steht mit Absicht in keinem Tipp und in keiner Liste. Daten: prog.mond168 {Name: Tag}

const PLATZ := AABB()
const CHANCE := 0.0001
const DAUER := 41.0
const SAETZE := [
	[5.0, "Psst. Nicht erschrecken. Ich bin es nur, der Mond."],
	[11.0, "Von oben sehe ich jede Nacht deine Lichter. Die sind schön."],
	[17.0, "Manchmal komme ich runter, wenn keiner schaut. Meine Füße sind kalt."],
	[23.0, "Ich habe gar keine Füße. Das ist mir gerade erst aufgefallen."],
	[29.0, "Hier, ein Krümel von mir. Erzähl ruhig davon. Es glaubt dir sowieso keiner."],
	[35.0, "Ich muss wieder hoch. Sonst ist es überall dunkel. Gute Nacht!"],
]

var nacht := false
var gewuerfelt := false
var kopf: Node3D
var augen: Array = []
var lider: Array = []
var mund: Node3D
var licht: OmniLight3D
var blase: Label3D
var t := -1.0
var ort := Vector3.ZERO
var gesagt := -1


func offen() -> bool:
	return true


func _host() -> void:
	var n: bool = main.is_night()
	if n and not nacht:
		for p in main.players_node.get_children():
			if randf() < CHANCE and not main.prog.get("mond168", {}).has(p.player_name) and p.global_position.y < 6.0 and main.cave_of(p.global_position) < 0:
				kommen(p)
				break
	nacht = n


func kommen(p: Node) -> void:
	(main.prog.get_or_add("mond168", {}) as Dictionary)[p.player_name] = main.draussen.klima.tage()
	mond_fx.rpc_id(p.peer_id)
	await get_tree().create_timer(30.0).timeout
	if main.in_game:
		main.sync_prog.rpc(main.prog)


@rpc("authority", "call_local", "reliable")
func mond_fx() -> void:
	if headless or t >= 0.0 or main.local_player == null:
		return
	var p = main.local_player
	ort = main._flat(p.global_position) + Vector3(-sin(p.yaw), 0, -cos(p.yaw)) * 9.0
	node = Node3D.new()
	main.add_child(node)
	kopf = modell("Mond", Vector3.ZERO, node, 2.2)
	for s in [-1.0, 1.0]:
		augen.append(modell("MondAuge", Vector3(0.33 * s, 0.16, -0.9), kopf))
		lider.append(modell("MondLid", Vector3(0.33 * s, 0.16, -0.95), kopf))
	mund = modell("MondMund", Vector3(0, -0.34, -0.94), kopf)
	modell("MondMuetze", Vector3(0, 0.78, 0), kopf)
	licht = OmniLight3D.new()
	licht.light_color = Color(1.0, 0.93, 0.72)
	licht.light_energy = 2.2
	licht.omni_range = 22.0
	node.add_child(licht)
	licht.position = Vector3(0, 0, -3.0)
	blase = fk.blase(node, 2.9)
	blase.font_size = 40
	blase.width = 620
	t = 0.0
	gesagt = -1
	main.play_sfx("ei_mond", null, -4.0, 0.8)


func _process(delta: float) -> void:
	if not main.in_game or main.prog.is_empty():
		return
	if multiplayer.is_server():
		_host()
	if t < 0.0 or node == null:
		return
	t += delta
	if t > DAUER or main.local_player == null:
		node.queue_free()
		node = null
		augen.clear()
		lider.clear()
		t = -1.0
		return
	var ab_ := 1.0 - smoothstep(0.0, 4.5, t) + smoothstep(DAUER - 5.0, DAUER, t)
	node.position = ort + Vector3(sin(t * 0.5) * 0.5, 3.4 + sin(t * 1.1) * 0.22, 0) + Vector3(0, 70.0, 0) * ab_ * ab_
	var z: Vector3 = main.local_player.global_position - node.position
	node.rotation.y = atan2(-z.x, -z.z)
	kopf.rotation = Vector3(-0.12, 0, sin(t * 0.9) * 0.08)
	var redet := false
	for i in SAETZE.size():
		var d: float = t - float(SAETZE[i][0])
		if d >= 0.0 and i > gesagt:
			gesagt = i
			blase.text = SAETZE[i][1]
			blase.visible = true
			main.play_sfx("ei_mond", node.position, -10.0, 1.0 + i * 0.05)
			if i == 4:
				_kruemel()
		redet = redet or d >= 0.0 and d < 3.2
	if t > DAUER - 2.5:
		blase.visible = false
	var zwinkert := fmod(t, 3.9) < 0.16 or gesagt == 4 and fmod(t, 5.9) < 0.9
	for i in 2:
		lider[i].visible = zwinkert
		augen[i].visible = not zwinkert
	mund.scale = Vector3(1.0, 0.5 + 0.5 * absf(sin(t * 9.0)), 1.0) if redet else Vector3(1.5, 0.3, 1.0)


func _kruemel() -> void:
	var k := modell("Mond", Vector3.ZERO, main, 0.16)
	bogen(k, node.position + Vector3(0, -1.5, 0), main.local_player.global_position + Vector3(0, 1.0, 0), 1.0, 2.2, func():
		main.play_sfx("funkeln", null, -6.0)
		main.chips(k.global_position, Color(1, 0.93, 0.7), 20)
		k.queue_free())


func selbsttest() -> Array:
	return [] if SAETZE[-1][0] < DAUER - 4.0 and CHANCE * 100.0 <= 0.0101 else ["mond Zeiten"]


func posen() -> void:
	main.look.posen()
	main.shot_posen.append(["mond", func():
		main.day_time = 0.95
		var a: float = main.trail_angle(0, lerpf(main.ZR[1], main.ZR[2], 0.5))
		var o: Vector3 = main._at_q(a, lerpf(main.ZR[1], main.ZR[2], 0.5))
		main._pose(o, main._at_q(a, lerpf(main.ZR[1], main.ZR[2], 0.7)), 0.13)
		await get_tree().create_timer(1.0).timeout
		mond_fx()
		await get_tree().create_timer(6.5).timeout])
