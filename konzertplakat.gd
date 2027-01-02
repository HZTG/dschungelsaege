extends "res://campwesen.gd"
## Update 213: Vor jedem großen Auftritt hängen im Camp Plakate, und darauf seid ihr. Sobald am Konzert-Bogen ein Konzert möglich ist, ploppen
## sechs Plakat-Wände aus dem Boden, reihum mit jeder Figur aus der Mannschaft. Nach dem letzten Ton verschwinden sie wieder.
## Alles folgt aus konzert.gd, darum ist hier nichts zu speichern.

## Neben den Straßen, auf freier Wiese: [x, z, Drehung°]
const WAENDE := [[-5.0, 311.0, -90.0], [17.0, 202.5, 0.0], [-44.0, 275.0, 0.0], [70.0, 275.0, 0.0], [71.0, 289.0, -90.0], [-20.0, 344.0, 165.0]]
const SPRUCH := ["Laut und fast richtig!", "Heute ohne Ohrenstöpsel!", "Mit echter Axt!", "Der Wald tanzt mit!", "Eintritt frei, Ausgang auch!", "Zugabe ist Pflicht!"]
const SICHT := 55.0

var waende: Array = []          # {n, papier, bueste, hoch}
var stand := ""
var acc := 0.0


func bauen() -> void:
	for i in WAENDE.size():
		var n := Node3D.new()
		n.name = "KonzertWand%d" % i
		n.position = Vector3(WAENDE[i][0], 0, WAENDE[i][1])
		n.rotation.y = deg_to_rad(WAENDE[i][2])
		n.visible = false
		main.add_child(n)
		var k: StaticBody3D = fk.kollision(n, [[Vector3(1.85, 2.4, 0.3), Vector3(0, 1.2, 0)]])
		main.lplan.deko.append([n.position, 1.2])
		waende.append({"n": n, "koll": k.get_child(0), "auf": 0.0})
		k.get_child(0).disabled = true


## Steht ein großer Auftritt an?
func dran() -> bool:
	var ko: Node = fk.konzert
	return ko.offen() and (ko.phase != "" or ko.hindernis() == "")


func _process(delta: float) -> void:
	if not bereit():
		return
	acc -= delta
	if acc < 0.0:
		acc = 1.5
		_abgleich()
	if headless or stand == "":
		return
	var t := Time.get_ticks_msec() * 0.001
	for i in waende.size():
		var w_: Dictionary = waende[i]
		if not fk.nah(w_.n, SICHT):
			continue
		w_.auf = minf(1.0, w_.auf + delta * 1.6)
		var a: float = w_.auf
		w_.n.scale = Vector3.ONE * (1.0 if a >= 1.0 else maxf(0.02, 1.0 + 0.35 * sin(a * 9.0) * (1.0 - a) - pow(1.0 - a, 3.0)))
		if w_.has("papier"):  # der Wind zupft unten am Papier
			w_.papier.rotation.x = maxf(0.0, sin(t * 1.7 + i * 2.0) * sin(t * 0.6 + i)) * 0.16


func _abgleich() -> void:
	var leute: Dictionary = fk.mitspieler.leute()
	var namen: Array = fk.mitspieler.namen()
	if namen.is_empty():
		namen = [fk.ich()]
	var key := ""
	if dran():
		key = "%d" % fk.konzert.thema() + ",".join(namen.map(func(n): return "%s%d_%d" % [n, int(leute.get(n, {}).get("sk", main.my_skin)), hash(main.look.data(n))]))
	if key == stand:
		return
	stand = key
	for i in waende.size():
		var w_: Dictionary = waende[i]
		w_.n.visible = key != ""
		w_.koll.disabled = key == ""
		w_.auf = 0.0
		if w_.has("papier"):
			w_.papier.queue_free()
			w_.erase("papier")
		if key == "" or headless:
			continue
		if not w_.has("stand"):
			w_["stand"] = fk.teil(w_.n, GLB, "PlakatStand", Vector3.ZERO)
			w_.stand.visibility_range_end = SICHT + 10.0
		var nm := str(namen[i % namen.size()])
		var p := Node3D.new()
		p.position = Vector3(0, 2.22, -0.045)
		w_.n.add_child(p)
		w_["papier"] = p
		fk.teil(p, GLB, "PlakatPapier", Vector3.ZERO).visibility_range_end = SICHT
		var b: Node3D = fk.mitspieler._bueste(p, main.look.aussehen(nm, int(leute.get(nm, {}).get("sk", main.my_skin))))
		b.position += Vector3(0, -0.76, -0.005)
		fk.schild(p, "GROSSES KONZERT", Vector3(0, -0.19, -0.022), 26, Color(0.75, 0.16, 0.12))
		var l: Label3D = fk.schild(p, nm, Vector3(0, -1.13, -0.022), 30, Color(0.2, 0.2, 0.42))
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		fk.schild(p, SPRUCH[i], Vector3(0, -1.25, -0.022), 17, Color(0.3, 0.2, 0.13))
		for q in p.get_children():
			if q is Label3D:
				q.visibility_range_end = 26.0


func offen() -> bool:
	return stand != ""


func selbsttest() -> Array:
	var f := []
	for x in WAENDE:
		var p := Vector3(x[0], 0, x[1])
		var b := Basis(Vector3.UP, deg_to_rad(x[2]))
		for e in [Vector3(-1.0, 0, 0), Vector3.ZERO, Vector3(1.0, 0, 0)]:
			var q: Vector3 = p + b * e
			if LP.auf_strasse(q) or main.lplan.flaeche(q) != "" or main.lplan.flaeche_frei(q) >= 0:
				f.append("konzertplakat im Weg %s %s" % [x, main.lplan.flaeche(q)])
				break
	var war: String = fk.konzert.phase
	fk.konzert.phase = "haupt"
	stand = "?"
	_abgleich()
	if fk.konzert.offen() and not waende[0].n.visible:
		f.append("konzertplakat hängt nicht")
	fk.konzert.phase = war
	_abgleich()
	if stand == "" and (waende[0].n.visible or not waende[0].koll.disabled):
		f.append("konzertplakat bleibt hängen")
	return f


func posen() -> void:
	for i in [0, 2]:
		main.shot_posen.append(["konzertplakat_%d" % i, func():
			main.day_time = 0.45
			fk.konzert.phase = "einlass"
			acc = 99.0
			_abgleich()
			fk.konzert.phase = ""
			var n: Node3D = waende[i].n
			main._pose(n.global_transform * Vector3(0.9, 0.1, -3.6), n.global_position + Vector3(0, 1.5, 0), 0.0)
			await get_tree().create_timer(1.2).timeout])
