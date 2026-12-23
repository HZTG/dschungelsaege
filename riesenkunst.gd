extends "res://neuort.gd"
## Update 170 Große Skulptur aus einem Stamm: drei Sockel (Bär, Affe, Opa). [E] stellt einen Riesenstamm auf (Holz),
## danach sägt jeder mit [E] ein Stück nach dem anderen heraus, von oben nach unten. Innen steckt die fertige Figur.
## Es ist immer nur ein Stamm in Arbeit. Fertige Figuren bleiben für immer stehen, unten steht, wer gesägt hat.
## Daten: main.prog.riese {n: [-1 leer, 0..21 Stücke weg] x3, von: [[Namen] x3]}

const RGLB := "riesenkunst"
const FIGUR := [["RBaer", "Bär"], ["RAffe", "Affe"], ["ROpa", "Opa"]]
const SATZ := ["Ein Bär mit Fisch! Und er winkt.", "Ein Affe mit Banane! Aus Holz, also bleibt sie ihm.", "Ein Opa! Er schaut schon wieder streng."]
const KLOPF := ["Hohl klingt er nicht. Satt klingt er.", "Die Banane sitzt fest. Schon probiert.", "Der Opa sagt nichts. Aber er denkt es."]
const SOCKEL := [Vector3(3.55, 0, 0.7), Vector3(0, 0, 0.7), Vector3(-3.55, 0, 0.7)]
const HOLZ := 30
const STUECKE := 21           # Deckel und vier Ringe zu je fünf Stücken
const RING_H := 0.95
const FUSS := 0.36
const SAEGE_S := 0.9

var teile: Array = [[], [], []]     # je Sockel die 21 Stücke, von oben nach unten
var figuren: Array = []
var namen: Array = []
var gebaut := ""
var letzt := {}


func _init() -> void:
	_init_ort(3)
	titel = "Riesen-Skulpturen"
	neu_text = "Stellt einen Riesenstamm auf und sägt eine Figur heraus."
	icon = "st_werkbank"
	PLATZ = AABB(Vector3(-5.4, 0.1, -2.6), Vector3(10.8, 5.0, 5.2))


func stand() -> Dictionary:
	var d: Dictionary = main.prog.get("riese", {})
	return d if d.has("n") else {"n": [-1, -1, -1], "von": [[], [], []]}


func arbeit() -> int:
	return range(3).filter(func(i): return int(stand().n[i]) >= 0 and int(stand().n[i]) < STUECKE).reduce(func(_a, b): return b, -1)


func fertig(i: int) -> bool:
	return int(stand().n[i]) >= STUECKE


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_tun(i: int) -> void:
	if multiplayer.is_server() and i >= 0 and i < 3 and da(main._sender(), 10.0):
		tun(main._sender(), i)


func tun(s: int, i: int) -> void:
	var d := stand().duplicate(true)
	var n := int(d.n[i])
	if n >= STUECKE:
		return
	if n < 0:
		if arbeit() >= 0:
			main._tell(s, "Sägt erst die andere Figur fertig.")
			return
		if main.carry_list.get(s, []).size() + int(main.wood_store) < HOLZ:
			main._tell(s, "Für den Riesenstamm fehlt noch Holz. Du brauchst %d Stämme." % HOLZ)
			return
		holz_nehmen(s, HOLZ)
		d.n[i] = 0
	else:
		var ms := Time.get_ticks_msec()
		if ms - int(letzt.get(s, -9999)) < SAEGE_S * 1000.0:
			return
		letzt[s] = ms
		d.n[i] = n + 1
		var wer: String = main._pname(s)
		if not wer in d.von[i]:
			d.von[i].append(wer)
	main.prog["riese"] = d
	tun_fx.rpc(i, n)
	main.sync_prog.rpc(main.prog)


@rpc("authority", "call_local", "reliable")
func tun_fx(i: int, n: int) -> void:
	if headless or node == null:
		return
	var o := welt(SOCKEL[i])
	if n < 0:
		melde(o + Vector3(0, 0.6, 0), Color(0.6, 0.45, 0.3), "bumm")
		return
	var w: Node3D = teile[i][n]
	var h := float(w.position.y) + 0.5
	var raus := Vector3(0, 0.25, 0) if n == 0 else Vector3(cos(w.rotation.y), 0, -sin(w.rotation.y))
	var stueck: Node3D = fk.teil(w.get_parent(), RGLB, "RDeckel" if n == 0 else "RStueck", w.position, w.rotation.y)
	w.visible = false
	for k in 3:
		main.chips(w.get_parent().global_transform * (Vector3(0, h, 0) + raus * 1.4), Color(0.9, 0.72, 0.45), 12)
	main.play_sfx("saege_zug", o + Vector3(0, h, 0), 0.0, randf_range(0.9, 1.15))
	var tw := create_tween()   # erst wackelt es, dann rutscht es heraus und fällt neben den Sockel
	tw.tween_property(stueck, "rotation:z", 0.05, 0.1)
	tw.tween_property(stueck, "rotation:z", -0.05, 0.1)
	if n == 0:
		raus = Vector3(0, 0, -1)
		tw.tween_property(stueck, "position", w.position + Vector3(0, 0.5, -1.2), 0.3)
	else:
		tw.tween_property(stueck, "position", w.position + raus * 0.7, 0.3).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(stueck, "position", Vector3(0, 0.1, 0) + raus * 1.25, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(stueck, "rotation:x", -0.8, 0.4)
	tw.tween_callback(func(): main.play_sfx("holzblock", o, -2.0, 0.8))
	tw.tween_property(stueck, "scale", Vector3.ONE * 0.05, 0.3).set_delay(0.4)
	tw.tween_callback(stueck.queue_free)
	if n + 1 == STUECKE:
		get_tree().create_timer(0.8).timeout.connect(func():
			main.confetti_at(o + Vector3(0, 3.5, 0))
			main.show_banner("FERTIG GESÄGT: " + tr(FIGUR[i][1]).to_upper(), SATZ[i])
			main.play_sfx("fanfare", o))


# ---------------------------------------------------------------- Bauen

func _ort() -> void:
	schild_bauen()
	for i in 3:
		var n := Node3D.new()
		n.position = SOCKEL[i]
		node.add_child(n)
		fk.teil(n, RGLB, "RSockel", Vector3.ZERO)
		var fi: Node3D = fk.teil(n, RGLB, FIGUR[i][0], Vector3(0, FUSS, 0))
		fi.visible = false
		figuren.append(fi)
		var l: Label3D = fk.schild(n, FIGUR[i][1], Vector3(0, 0.2, -1.605), 44, Color(0.28, 0.16, 0.07))
		l.visibility_range_end = 40.0
		namen.append(l)
		var de: Node3D = fk.teil(n, RGLB, "RDeckel", Vector3(0, FUSS + 4 * RING_H, 0))
		teile[i].append(de)
		for r in [3, 2, 1, 0]:
			for k in 5:   # vorn zuerst, damit man gleich etwas sieht
				teile[i].append(fk.teil(n, RGLB, "RStueck", Vector3(0, FUSS + r * RING_H, 0), PI / 2 + r * 0.3 + [0, 1, 4, 2, 3][k] * TAU / 5.0))
		for t_ in teile[i]:
			t_.visible = false
			t_.visibility_range_end = 90.0
	var b := StaticBody3D.new()
	node.add_child(b)
	for i in 3:
		var c := CollisionShape3D.new()
		var z := CylinderShape3D.new()
		z.radius = 1.5
		z.height = 4.0
		c.shape = z
		c.position = SOCKEL[i] + Vector3(0, 2.0, 0)
		b.add_child(c)


func schild_bauen() -> void:
	teil("WeideTafel", Vector3(-1.78, 0, -1.9), 0.0, null, "res://models/tierhof.glb")
	schild("WER SÄGT MIT?", Vector3(-1.78, 0.82, -1.975), 21)


func _takt(_delta: float) -> void:
	if headless:
		return
	var d := stand()
	var sig := str(d)
	if sig == gebaut:
		return
	gebaut = sig
	for i in 3:
		var n := int(d.n[i])
		figuren[i].visible = n >= 0
		for k in STUECKE:
			teile[i][k].visible = n >= 0 and k >= n


# ---------------------------------------------------------------- Ziel

func target(_p: Vector3) -> Array:
	if headless or node == null or not fk.nah(node, 9.0):
		return []
	var k: int = main.interact.bester(SOCKEL.map(func(p): return [welt(p + Vector3(0, 1.6, 0)), 4.0, 0.8]))
	return ["s", k] if k >= 0 else []


func prompt(z: Array) -> String:
	var i: int = z[1]
	var n := int(stand().n[i])
	if n < 0:
		return "Hier passt später noch eine Figur hin." if arbeit() >= 0 else "[E] Riesenstamm aufstellen: %d Holz. Darin steckt: %s" % [HOLZ, tr(FIGUR[i][1])]
	if n < STUECKE:
		return "[E] Ein Stück heraussägen (noch %d)" % (STUECKE - n)
	return "[E] Anklopfen. Gesägt von %s" % ", ".join(PackedStringArray(stand().von[i]))


func use(z: Array) -> void:
	var i: int = z[1]
	if fertig(i):
		main.play_sfx("holzblock", welt(SOCKEL[i] + Vector3(0, 1.4, -1.0)), 0.0, 0.7 + 0.2 * i)
		main.float_text(welt(SOCKEL[i] + Vector3(0, 2.2, -1.6)), KLOPF[i], Color(1.0, 0.92, 0.75), 60)
		return
	req_tun.rpc_id(1, i)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("riese")
	var war := [main.wood_store, main.carry_list.get(1, []).duplicate()]
	main.prog.erase("riese")
	main._set_carry_list(1, [])
	main.wood_store = HOLZ - 1
	tun(1, 0)
	if int(stand().n[0]) >= 0:
		f.append("riesenkunst ohne Holz")
	main.wood_store = HOLZ * 2
	tun(1, 0)
	tun(1, 1)
	if stand().n != [0, -1, -1] or main.wood_store != HOLZ or arbeit() != 0:
		f.append("riesenkunst aufstellen %s" % str(stand().n))
	tun(1, 0)
	tun(1, 0)   # zu schnell
	if int(stand().n[0]) != 1:
		f.append("riesenkunst zu schnell %s" % str(stand().n))
	for k in STUECKE:
		letzt.clear()
		tun(1, 0)
	if not fertig(0) or arbeit() != -1 or stand().von[0] != [main._pname(1)]:
		f.append("riesenkunst fertig %s" % str(stand()))
	letzt.clear()
	main.wood_store = war[0]
	main._set_carry_list(1, war[1])
	if alt == null:
		main.prog.erase("riese")
	else:
		main.prog["riese"] = alt
	return f


func posen() -> void:
	foto("t170_riese", Vector3(0.8, 0.9, -8.6), Vector3(0, 2.0, 0.7), func(): main.prog["riese"] = {"n": [21, 9, 21], "von": [["Adrian"], [], ["Tim"]]}, 0.02)
	foto("t170_riese_nah", Vector3(3.0, 0.7, -4.6), Vector3(3.55, 2.0, 0.7), func(): main.prog["riese"] = {"n": [21, 0, -1], "von": [["Adrian", "Tim"], [], []]}, 0.05)
