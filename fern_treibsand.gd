extends "res://fern216.gd"
## Update 216, Zone 7: Treibsand, der kitzelt. Wer hineinläuft, sinkt bis zum Bauch ein und muss immer lauter lachen. Dann muss der Sand selbst niesen
## und spuckt einen im hohen Bogen wieder aus, manchmal mit einer Sache, die ein anderer verloren hat. Gefährlich ist er nicht.
## Jeder Rechner lässt alle Figuren selbst einsinken (player.sink), der Host zählt nur. Stand: prog.fern.treibsand {n: wie oft gespuckt}

const PLATZ := AABB(Vector3(-3.4, 0, -3.4), Vector3(6.8, 1.0, 6.8))
const R := 2.55
const TIEF := 0.95
const DAUER := 5.2
const SCHILD := "KITZEL-SAND\nBetreten macht Spaß"
const LACHT := ["Hihi!", "Hihihi! Aufhören!", "HAHAHA! Nicht unter dem Fuß!", "HAHAHAHA! Mein Bauch!", "HAAAHAHAHA! PLOPP!"]

var sand: Node3D
var drin_t := {}              # Figur -> Sekunden im Sand
var stufe := {}
var satt := {}                # Host: Spieler -> ms


func _init() -> void:
	_neu("treibsand", 7, 4.6, "Kitzel-Sand", "Lumi: Da vorne lacht der Boden. Ich glaube, er kitzelt jeden, der darauf tritt.", "sand")


func aufbau() -> void:
	fern("SandRand")
	sand = fern("SandFlaeche", Vector3(0, 0.1, 0))
	aus(GW, "WirrPfosten", Vector3(3.0, 0, -2.9), null, 0.8)
	fk.schild(drin, SCHILD, Vector3(3.0, 1.9, -3.28), 46, Color(0.98, 0.94, 0.82))


func _abbau() -> void:
	for p in main.players_node.get_children():
		p.sink = 0.0
	drin_t.clear()
	super()


func bild(delta: float) -> void:
	var unruhe := 0.0
	for p in main.players_node.get_children():
		var l: Vector3 = node.global_transform.affine_inverse() * p.global_position
		var rein_: bool = Vector2(l.x, l.z).length() < R and l.y < 0.7
		var tt: float = drin_t.get(p, 0.0)
		if not rein_:
			if tt > 0.0:
				drin_t.erase(p)
				stufe.erase(p)
			p.sink = move_toward(p.sink, 0.0, delta * 4.0)
			continue
		tt += delta
		drin_t[p] = tt
		var a := clampf(tt / DAUER, 0.0, 1.0)
		p.sink = TIEF * smoothstep(0.0, 0.85, a) + 0.05 * sin(uhr * 21.0) * a
		unruhe = maxf(unruhe, a)
		var st := mini(4, int(a * 5.0))
		if st != int(stufe.get(p, -1)):
			stufe[p] = st
			sagen(LACHT[st], l + Vector3(0, 2.4 - p.sink, 0), 1.2)
			ton("kicher", l, -4.0 + st * 1.5, 1.25 - 0.08 * st)
			spritz(l + Vector3(0, 0.3, 0), Color(0.9, 0.76, 0.5), 5 + st * 3)
		if p == main.local_player:
			p.velocity.x *= 1.0 - 0.6 * a   # zäh, aber man kommt immer heraus
			p.velocity.z *= 1.0 - 0.6 * a
			if tt >= DAUER:
				drin_t[p] = -0.6
				stufe.erase(p)
				p.sink = 0.0
				hopp(15.0, (Vector3(l.x, 0, l.z).normalized() if l.length() > 0.3 else Vector3(0, 0, -1)) * 9.0)
				will(0)
	sand.scale = Vector3(1, 1, 1) * (1.0 + 0.03 * unruhe * sin(uhr * 17.0))
	sand.position.y = 0.1 + 0.05 * sin(uhr * 1.6) + 0.06 * unruhe * sin(uhr * 13.0)
	sand.rotation.y += delta * (0.12 + unruhe * 0.9)


func tat(s: int, _i: int) -> void:
	if not bei(s, Vector3.ZERO, 7.0, 9.0) or Time.get_ticks_msec() - int(satt.get(s, -99999)) < int(DAUER * 800.0):
		return
	satt[s] = Time.get_ticks_msec()
	merke("n", x("n") + 1)
	var p = main._player(s)
	melde("spuck", [node.global_transform.affine_inverse() * p.global_position, randi() % 5])
	lohn([p], ["stiefel", "sandale", "kokos", "ente"][randi() % 4], 1, "Der Sand hat noch etwas mit ausgespuckt. Das gehört jetzt dir.")


func fx(was: String, d: Array) -> void:
	if was != "spuck":
		return
	var o: Vector3 = d[0]
	o.y = 0.4
	ton("pusten", o, 3.0, 0.7)
	ton("boing", o, 2.0, 0.8)
	spritz(o, Color(0.92, 0.78, 0.5), 34)
	sagen(["HATSCHI! Entschuldigung.", "Puh, du bist aber kitzlig!", "Der Nächste bitte!", "Bäh, Schuhe!", "Noch mal? Noch mal!"][int(d[1]) % 5], Vector3(0, 1.4, 0), 2.6)
	var so := fern("Socke", o, null, 1.2)
	var tw := so.create_tween()
	tw.tween_method(func(t: float):
		so.position = o + Vector3(3.6 * t, 5.0 * sin(t * PI), 2.8 * t)
		so.rotation = Vector3(t * 8.0, t * 5.0, 0), 0.0, 1.0, 1.4)
	tw.tween_interval(4.0)
	tw.tween_callback(so.queue_free)


func probe() -> Array:
	var f := []
	main.local_player.global_position = wo(Vector3(0.5, 0.1, 0))
	for i in 30:
		bild(0.1)
	if main.local_player.sink < 0.5:
		f.append("treibsand: sinkt nicht ein (%.2f)" % main.local_player.sink)
	satt.clear()
	for i in 26:
		bild(0.1)
	satt.clear()
	ms.clear()
	tat(1, 0)
	if x("n") < 1 or main.local_player.sink > 0.4:
		f.append("treibsand: spuckt nicht aus")
	main.local_player.sink = 0.0
	return f


func bilder() -> Array:
	return [["treibsand", Vector3(0, 0, -5.8), Vector3(0, 0, 0), 0.45, func():
		main._pose(wo(Vector3(0, 0.1, -0.6)), wo(Vector3(0, 0, 3)), -0.1)
		await get_tree().create_timer(3.4).timeout, -0.1]]
