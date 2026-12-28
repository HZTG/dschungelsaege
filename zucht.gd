extends "res://neuort.gd"
## Update 170 Nachpflanzen: Dicke Bäume lassen manchmal einen besonderen Samen fallen (vier Arten, Riesen immer).
## Im Zuchtgarten legst du zwei verschiedene Samen in die beiden Töpfe ([E] wechselt) und pflanzt sie in ein Beet.
## Aus jedem Paar wächst eine Baumsorte, die es sonst nirgends gibt: sechs Paare, sechs Beete. [E] schüttelt den fertigen Baum.
## Daten: main.prog.zucht {s: [Anzahl je Samen], t: [Topf links, Topf rechts] (-1 leer), b: [[Paar oder -1, Pflanzzeit] x6]}

const ZGLB := "bienenzucht"
const SAMEN := ["Kicher-Samen", "Leucht-Samen", "Flausch-Samen", "Klingel-Samen"]
## Paar (a * 4 + b, a < b): [Name, Netz, Satz beim ersten Mal]
const SORTEN := {
	1: ["Regenbogenbaum", "ZBogen", "Ein Regenbogenbaum! Ganz ohne Regen."],
	2: ["Popcornbaum", "ZPopcorn", "Ein Popcornbaum! Nicht zu nah ans Feuer stellen."],
	3: ["Glockenbaum", "ZGlocke", "Ein Glockenbaum! Bei Wind hört ihn das ganze Camp."],
	6: ["Zuckerwattebaum", "ZWatte", "Ein Zuckerwattebaum! Die Affen schauen schon."],
	7: ["Laternenbaum", "ZLaterne", "Ein Laternenbaum! Nachts knipst er sich selbst an."],
	11: ["Kissenbaum", "ZKissen", "Ein Kissenbaum! Endlich weich fallen."],
}
const TOPF := [Vector3(2.95, 1.12, -2.6), Vector3(1.85, 1.12, -2.6)]
const BEET := [Vector3(-2.6, 0, 1.95), Vector3(0, 0, 1.95), Vector3(2.6, 0, 1.95), Vector3(-2.6, 0, -0.3), Vector3(0, 0, -0.3), Vector3(2.6, 0, -0.3)]
const CHANCE := 0.16
const WACHS_S := [120.0, 480.0]      # Keim -> junger Baum -> fertig
const GABEN := ["banane", "kokos", "melone"]
const GROSS := 0.9

var beet_n: Array = []
var topf_n: Array = [null, null]
var gebaut := ""
var wackel: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var licht: OmniLight3D
var tafeln: Array = []


func _init() -> void:
	_init_ort(2)
	titel = "Zuchtgarten"
	neu_text = "Zwei besondere Samen ergeben eine Baumsorte, die es sonst nirgends gibt."
	icon = "item_samen"
	PLATZ = AABB(Vector3(-3.9, 0.1, -3.2), Vector3(7.8, 3.0, 6.4))


func stand() -> Dictionary:
	var d: Dictionary = main.prog.get("zucht", {})
	return d if d.has("s") else {"s": [1, 1, 0, 0], "t": [-1, -1], "b": [[-1, 0.0], [-1, 0.0], [-1, 0.0], [-1, 0.0], [-1, 0.0], [-1, 0.0]]}


static func paar(a: int, b: int) -> int:
	return -1 if a < 0 or b < 0 or a == b else mini(a, b) * 4 + maxi(a, b)


## 0 = leer, 1 = Keim, 2 = junger Baum, 3 = fertig
func stufe(i: int) -> int:
	var b: Array = stand().b[i]
	if int(b[0]) < 0:
		return 0
	var seit := jetzt() - float(b[1])
	return 1 + int(seit >= WACHS_S[0]) + int(seit >= WACHS_S[1])


func fertige() -> int:
	return range(BEET.size()).filter(func(i): return stufe(i) == 3).size()


func steht(p: int) -> bool:
	return stand().b.any(func(b): return int(b[0]) == p)


# ---------------------------------------------------------------- Host

## Aus funktionen.on_fell: dicke Bäume haben manchmal einen Samen, die ganz großen immer
func on_fell(s: int, idx: int) -> void:
	if not dran() or main.t_zone[idx] <= 0:
		return
	var riese: bool = main.gross_f.has(idx)
	if riese or (main.t_size[idx] == 2 and randf() < CHANCE):
		samen_geben(s, main.tree_pos(idx))


func samen_geben(s: int, wo: Vector3) -> int:
	var d := stand().duplicate(true)
	var alle_da := SORTEN.keys().all(steht)
	if alle_da:
		return -1
	var wenig: int = d.s.min()
	var a: int = range(4).filter(func(i): return int(d.s[i]) == wenig).pick_random()   # nie viermal dasselbe hintereinander
	d.s[a] = int(d.s[a]) + 1
	main.prog["zucht"] = d
	main.sync_prog.rpc(main.prog)
	main._tell(s, "Aus dem dicken Baum fällt ein %s! Bring ihn in den Zuchtgarten." % SAMEN[a])
	samen_fx.rpc(s, a, wo)
	return a


@rpc("any_peer", "call_local", "reliable")
func req_topf(i: int) -> void:
	if multiplayer.is_server() and i in [0, 1] and da(main._sender(), 10.0):
		topf(i)


## Der nächste Samen, von dem noch einer da ist (danach wieder leer)
func topf(i: int) -> void:
	var d := stand().duplicate(true)
	var a := int(d.t[i])
	for k in 5:
		a = a + 1 if a < 3 else -1
		if a < 0 or int(d.s[a]) > int(int(d.t[1 - i]) == a):
			break
	d.t[i] = a
	main.prog["zucht"] = d
	main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_beet(i: int) -> void:
	if multiplayer.is_server() and i >= 0 and i < BEET.size() and da(main._sender(), 10.0):
		if stufe(i) == 0:
			pflanzen(main._sender(), i)
		elif stufe(i) == 3:
			schuetteln(main._sender(), i)


func pflanzen(s: int, i: int) -> bool:
	var d := stand().duplicate(true)
	var a := int(d.t[0])
	var b := int(d.t[1])
	var p := paar(a, b)
	if a < 0 or b < 0:
		main._tell(s, "Leg erst in jeden Topf auf dem Tisch einen Samen.")
		return false
	if p < 0:
		main._tell(s, "Zwei gleiche Samen geben nur einen ganz normalen Baum. Nimm zwei verschiedene.")
		return false
	if steht(p):
		main._tell(s, "Diese Sorte wächst hier schon. Probier zwei andere Samen.")
		return false
	d.s[a] = int(d.s[a]) - 1
	d.s[b] = int(d.s[b]) - 1
	d.t = [-1, -1]
	d.b[i] = [p, jetzt()]
	main.prog["zucht"] = d
	main.sync_prog.rpc(main.prog)
	beet_fx.rpc(i, "pflanzen")
	return true


func schuetteln(s: int, i: int) -> void:
	beet_fx.rpc(i, "wackeln")
	if fk.heute_frei(s, "zucht%d" % i, 1):
		fk.heute_plus(s, "zucht%d" % i)
		var g: String = GABEN[randi() % GABEN.size()]
		main._give(s, g, 1)
		main._tell(s, "Etwas fällt herunter: %s! Nach der Nacht im Camp hängt wieder etwas dran." % main.ITEMS[g].name)
		main.sync_prog.rpc(main.prog)


var fertig_n := -1

func _host(_delta: float) -> void:
	var n := fertige()
	if fertig_n >= 0 and n > fertig_n:   # gerade fertig geworden
		for i in BEET.size():
			if stufe(i) == 3 and jetzt() - float(stand().b[i][1]) < WACHS_S[1] + 3.0:
				reif_fx.rpc(int(stand().b[i][0]), n)
	fertig_n = n


# ---------------------------------------------------------------- Zu sehen bei allen

@rpc("authority", "call_local", "reliable")
func reif_fx(p: int, n: int) -> void:
	if headless:
		return
	main.show_banner(str(SORTEN[p][0]).to_upper(), SORTEN[p][2] if n < BEET.size() else "Alle sechs neuen Sorten wachsen jetzt im Zuchtgarten!")


@rpc("authority", "call_local", "reliable")
func samen_fx(peer: int, a: int, wo: Vector3) -> void:
	var p = main._player(peer)
	if headless or p == null or main.local_player.global_position.distance_to(wo) > 60.0:
		return
	var n: Node3D = fk.teil(main, ZGLB, "Samen%d" % a, wo + Vector3(0, 3.0, 0), 0.0, 2.2)
	var ziel: Vector3 = wo.lerp(p.global_position, 0.5)
	var tw := n.create_tween()
	tw.tween_property(n, "position", main._flat(ziel) + Vector3(0, 0.1, 0), 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(n, "rotation:y", 5.0, 0.7)
	tw.tween_interval(0.8)
	tw.tween_property(n, "position", p.global_position + Vector3(0, 1.2, 0), 0.4)
	tw.parallel().tween_property(n, "scale", Vector3.ONE * 0.2, 0.4)
	tw.tween_callback(n.queue_free)
	main.play_sfx("funkeln", wo, 0.0, 1.2)


@rpc("authority", "call_local", "reliable")
func beet_fx(i: int, was: String) -> void:
	if headless or node == null:
		return
	var o := welt(BEET[i])
	if was == "pflanzen":
		melde(o + Vector3(0, 0.3, 0), Color(0.45, 0.3, 0.16), "step_erde")
		return
	wackel[i] = 1.2
	var krone := o + Vector3(0, 2.1, 0)
	match int(stand().b[i][0]):
		1:
			for c in [Color(0.9, 0.3, 0.25), Color(1, 0.6, 0.2), Color(1, 0.85, 0.3), Color(0.4, 0.8, 0.7), Color(0.3, 0.55, 0.85), Color(0.7, 0.5, 0.9)]:
				main.chips(krone, c, 7)
			main.play_sfx("funkeln", krone)
		2:
			for k in 6:
				get_tree().create_timer(k * 0.13).timeout.connect(func():
					main.chips(krone + Vector3(randf() - 0.5, 0.2, randf() - 0.5), Color(1, 0.96, 0.82), 9)
					main.play_sfx("knack", krone, 0.0, randf_range(1.0, 1.6)))
		3:
			for k in 6:
				get_tree().create_timer(k * 0.2).timeout.connect(func(): main.play_sfx("klingel", krone, -3.0, [1.0, 1.26, 1.5, 1.26, 1.5, 2.0][k]))
		6:
			melde(krone, Color(1.0, 0.7, 0.82), "biss")
			main.float_text(krone + Vector3(0, 0.8, 0), "Mmmh!", Color(1.0, 0.75, 0.88), 70)
		7:
			melde(krone, Color(1.0, 0.8, 0.4), "ping")
			if licht:
				licht.light_energy = 6.0
		11:
			melde(krone, Color(0.97, 0.95, 0.9), "plumps", 0.8)
			var lp = main.local_player
			if lp.global_position.distance_to(o) < 3.0:   # wer drunter steht, federt hoch
				lp.velocity.y = 9.0


# ---------------------------------------------------------------- Bauen

func _ort() -> void:
	fk.teil(node, ZGLB, "ZuchtZaun", Vector3.ZERO)
	fk.teil(node, ZGLB, "GartenTor", Vector3(0, 0, -3.1), 0.0, 0.92)
	fk.teil(node, ZGLB, "PflanzTisch", Vector3(2.4, 0, -2.55), PI)
	schild("ZUCHTGARTEN", Vector3(0, 1.71, -3.21), 54)
	for i in BEET.size():
		fk.teil(node, ZGLB, "ZuchtBeet", BEET[i], i * 0.7)
		var b: Node3D = fk.teil(node, ZGLB, "ZKeim", BEET[i] + Vector3(0, 0.1, 0), i * 1.9)
		b.visible = false
		beet_n.append(b)
		var ta: Node3D = fk.teil(node, ZGLB, "ZTafel", BEET[i] + Vector3(0.62, 0.05, -0.62))
		ta.visible = false
		var l := Label3D.new()
		l.font = main.font_bold
		l.font_size = 26
		l.pixel_size = 0.0032
		l.outline_size = 0
		l.modulate = Color(0.28, 0.16, 0.07)
		l.position = Vector3(0, 0.58, -0.062)
		l.rotation.y = PI
		l.width = 170.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.visibility_range_end = 25.0
		ta.add_child(l)
		tafeln.append([ta, l])
	fk.kollision(node, [[Vector3(7.7, 0.8, 0.12), Vector3(0, 0.4, 3.1)], [Vector3(0.12, 0.8, 6.2), Vector3(-3.8, 0.4, 0)], [Vector3(0.12, 0.8, 6.2), Vector3(3.8, 0.4, 0)],
		[Vector3(2.7, 0.8, 0.12), Vector3(-2.45, 0.4, -3.1)], [Vector3(2.7, 0.8, 0.12), Vector3(2.45, 0.4, -3.1)], [Vector3(2.2, 0.95, 0.8), Vector3(2.4, 0.47, -2.55)]])
	licht = OmniLight3D.new()
	licht.light_color = Color(1.0, 0.75, 0.45)
	licht.omni_range = 6.0
	licht.distance_fade_enabled = true
	licht.distance_fade_begin = 30.0
	licht.visible = false
	node.add_child(licht)


func _takt(_delta: float) -> void:
	if headless:
		return
	var d := stand()
	var sig := str(d.t) + str(range(BEET.size()).map(func(i): return [int(d.b[i][0]), stufe(i)]))
	if sig == gebaut:
		return
	gebaut = sig
	for i in 2:
		if topf_n[i]:
			topf_n[i].queue_free()
			topf_n[i] = null
		if int(d.t[i]) >= 0:
			topf_n[i] = fk.teil(node, ZGLB, "Samen%d" % int(d.t[i]), TOPF[i], PI, 1.15)
	licht.visible = false
	for i in BEET.size():
		var s := stufe(i)
		beet_n[i].visible = s > 0
		tafeln[i][0].visible = s > 0
		if s == 0:
			continue
		var so: Array = SORTEN[int(d.b[i][0])]
		beet_n[i].mesh = main.glb_mesh("res://models/%s.glb" % ZGLB, ["ZKeim", "ZJung", so[1]][s - 1])
		beet_n[i].scale = Vector3.ONE * (GROSS if s == 3 else 1.0)
		tafeln[i][1].text = so[0] if s == 3 else "Was wird das?"
		if s == 3 and int(d.b[i][0]) == 7:
			licht.position = BEET[i] + Vector3(0, 1.7, -0.9)
			licht.visible = true


func _nah(delta: float) -> void:
	var u := t()
	licht.light_energy = lerpf(licht.light_energy, 2.4 if main.is_night() else 0.0, minf(1.0, delta * 2.0))
	for i in BEET.size():
		var b: Node3D = beet_n[i]
		if not b.visible:
			continue
		wackel[i] = maxf(0.0, float(wackel[i]) - delta)
		b.rotation.z = sin(u * 0.9 + i) * 0.015 + sin(u * 22.0) * 0.07 * float(wackel[i])
		b.rotation.x = cos(u * 0.7 + i * 2.0) * 0.015
	for i in 2:
		if topf_n[i]:
			topf_n[i].rotation.y = PI + sin(u * 1.6 + i * 2.0) * 0.5


# ---------------------------------------------------------------- Ziel

func target(_p: Vector3) -> Array:
	if headless or node == null or not fk.nah(node, 9.0):
		return []
	var k: int = main.interact.bester(TOPF.map(func(p): return [welt(p + Vector3(0, 0.05, 0)), 2.8, 0.95]))
	if k >= 0:
		return ["topf", k]
	var b: int = main.interact.bester(BEET.map(func(p): return [welt(p + Vector3(0, 0.7, 0)), 3.0, 0.85]))
	return ["beet", b] if b >= 0 else []


func prompt(z: Array) -> String:
	var d := stand()
	if z[0] == "topf":
		var a := int(d.t[z[1]])
		if d.s.max() == 0:
			return "Noch keine besonderen Samen. Dicke Bäume lassen sie manchmal fallen."
		return "[E] Samen in den Topf legen" if a < 0 else "[E] %s im Topf, noch %d da. Wechseln" % [tr(SAMEN[a]), int(d.s[a])]
	match stufe(z[1]):
		0:
			var p := paar(int(d.t[0]), int(d.t[1]))
			if p < 0:
				return "Leeres Beet. Leg zwei verschiedene Samen in die Töpfe."
			return "[E] Beide Samen einpflanzen"
		3:
			return "[E] %s schütteln" % tr(SORTEN[int(d.b[z[1]][0])][0])
	return "Hier wächst etwas ganz Neues. Noch %d Min." % ceili((WACHS_S[1] - jetzt() + float(d.b[z[1]][1])) / 60.0)


func use(z: Array) -> void:
	if z[0] == "topf":
		main.play_sfx("stein", welt(TOPF[z[1]]), -9.0, 0.9)
		req_topf.rpc_id(1, z[1])
	else:
		req_beet.rpc_id(1, z[1])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("zucht")
	var tl = main.prog.get("tag_limit")
	main.prog["zucht"] = {"s": [3, 3, 3, 3], "t": [-1, -1], "b": range(6).map(func(_i): return [-1, 0.0])}
	topf(0)
	if pflanzen(1, 0) or int(stand().t[0]) != 0:
		f.append("zucht Topf %s" % str(stand().t))
	topf(1)
	if pflanzen(1, 0):
		f.append("zucht zwei gleiche Samen")
	var i := 0
	for a in 4:
		for b in range(a + 1, 4):
			main.prog.zucht.t = [b, a]
			if not pflanzen(1, i) or stufe(i) != 1:
				f.append("zucht Paar %d %d" % [a, b])
			i += 1
	if stand().s != [0, 0, 0, 0] or not SORTEN.keys().all(steht) or samen_geben(1, Vector3.ZERO) != -1:
		f.append("zucht Samen übrig %s" % str(stand().s))
	main.prog.zucht.b[2][1] = jetzt() - 500.0
	main.prog.zucht.b[3][1] = jetzt() - 200.0
	if stufe(2) != 3 or stufe(3) != 2 or fertige() != 1:
		f.append("zucht wachsen")
	main.prog.erase("zucht")
	var vier := {}
	for k in 2:
		vier[samen_geben(1, Vector3.ZERO)] = true
	if vier.size() != 2 or vier.has(0) or vier.has(1):
		f.append("zucht Samen %s" % str(vier))
	for kv in [["zucht", alt], ["tag_limit", tl]]:
		if kv[1] == null:
			main.prog.erase(kv[0])
		else:
			main.prog[kv[0]] = kv[1]
	fertig_n = -1
	return f


func posen() -> void:
	var voll := func():
		var b := []
		for p in SORTEN:
			b.append([p, 1.0])
		main.prog["zucht"] = {"s": [2, 1, 0, 3], "t": [0, 3], "b": b}
	foto("t170_zucht", Vector3(0.0, 1.5, -5.4), Vector3(0, 1.6, 0.4), voll, -0.28)
	foto("t170_zucht_tisch", Vector3(1.6, 0.2, -0.9), Vector3(2.4, 1.0, -2.6), voll, -0.3)
