extends "res://wald216.gd"
## Update 216: die wandernde Lichtung. Ein Ring aus Pilzen mit Füßen, der jeden Camp-Tag woanders steht. In der Mitte liegt jedes Mal etwas anderes:
## Teetisch, Wunschblume, Nest, Tanzfläche, Matratze, Wunschkiste oder ein Bär beim Ballett. Geht der Tag zu Ende, laufen die Pilze einfach los.
## Host: prog.wald216.lichtung {tag: Tag + 1, x, z: Dezimeter, art, zone, n: Besuche}. Auf der Weltkarte ist sie eingezeichnet.

const WF := preload("res://wegfrei.gd")
const R := 3.0
const PILZE := 11
const ARTEN := [["tee", "Tee trinken"], ["blume", "Ein Blütenblatt zupfen"], ["nest", "Am Ei horchen"], ["disko", "Den Mond anschubsen"], ["matratze", "Auf die Matratze springen"], ["kiste", "In die Wunschkiste greifen"], ["baer", "Mittanzen"]]
const SPRUCH := {"tee": ["Noch ein Tässchen? Es ist Matsch-Tee.", "Zucker? Der Zucker ist ein Stein.", "Prost! Kleiner Finger hoch! Ich habe keinen."],
	"blume": ["Er liebt mich. Er liebt mich nicht. Er liebt Käse.", "Wünsch dir was! Aber nicht laut!", "Autsch. Schon gut. Wächst nach."],
	"nest": ["Im Ei singt jemand unter der Dusche.", "Im Ei sagt jemand: Herein!", "Das Ei horcht zurück."],
	"disko": ["Der Mond dreht durch!", "Uuund alle Pilze!", "Kopf nicke, Hut wackel!"],
	"matratze": ["BOING!", "Höher! Die Wolke hat gewunken!", "Schuhe aus! Ach, egal!"],
	"kiste": ["Da war ein Wunsch drin. Er ist weggerannt.", "Etwas hat zurückgegriffen!", "Leer. Halt! Doch nicht!"],
	"baer": ["Eins, zwei, drei, und Drehung!", "Mein Fuß! Ach nein, das war deiner.", "Du tanzt wie ein Bär. Das ist ein Lob!"]}

var takt := 0.0
var bau_ := {}                 # {n, p: Pilze, ding: Mitte, tag}
var geht: Array = []           # Pilze, die gerade weglaufen: [Node, Richtung, Sekunden]
var kick := 0.0
var _bl := {}


func bauen() -> void:
	node = Node3D.new()
	node.name = "WanderLichtung"
	node.visible = false
	main.add_child(node)
	titel = "Wandernde Lichtung"


func st() -> Dictionary:
	return stand("lichtung")


func hier() -> bool:
	return int(st().get("tag", 0)) == tag() + 1


func ort_() -> Vector3:
	return Vector3(int(st().get("x", 0)) / 10.0, 0, int(st().get("z", 0)) / 10.0)


func art() -> String:
	return ARTEN[posmod(int(st().get("art", 0)), ARTEN.size())][0]


## Host: für heute einen freien Fleck suchen. Klappt es nicht sofort, dann beim nächsten Mal
func suchen() -> bool:
	for v in 5:
		var z := randi_range(1, int(main.unlocked_zone))
		var o := buehne(WF.auf_pfad(main, randi() % main.TRAILS, lerpf(main.ZR[z - 1], main.ZR[z], randf_range(0.3, 0.7))), 4.5, 22.0, R + 0.3)
		if o == Vector3.INF or main._on_trail(o, R):
			continue
		var d := {"tag": tag() + 1, "x": int(o.x * 10.0), "z": int(o.z * 10.0), "art": posmod(int(st().get("art", randi() % 7)) + randi_range(1, ARTEN.size() - 1), ARTEN.size()), "zone": main.zone_at(o), "n": int(st().get("n", 0))}
		main.prog.get_or_add("wald216", {})["lichtung"] = d
		gemerkt.rpc("lichtung", d)
		return true
	return false


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	uhr += delta
	takt -= delta
	if takt <= 0.0:
		takt = 1.0
		if multiplayer.is_server() and not hier() and main.tutor.fertig() and not main.anfangs_ruhe():
			if main.ereignisse.darf("lichtung") and not suchen():
				main.ereignisse.doch_nicht("lichtung")
		_abgleich()
	if headless:
		return
	for g in geht.duplicate():
		g[2] += delta
		g[0].position += g[1] * delta * 1.6
		g[0].position.y = 0.12 * absf(sin(uhr * 11.0 + g[2]))
		g[0].rotation.z = 0.2 * sin(uhr * 11.0)
		if g[2] > 7.0:
			geht.erase(g)
			g[0].queue_free()
	if not bau_.is_empty() and ich_ab(node.position) < 45.0:
		_bild(delta)


func _abgleich() -> void:
	node.visible = hier()
	wild = int(st().get("zone", 0)) if hier() else 0
	if hier():
		node.position = ort_()
	var soll: bool = hier() and ich_ab(ort_()) < 85.0
	if not bau_.is_empty() and (not soll or bau_.tag != int(st().tag)):
		if not hier() or bau_.tag != int(st().tag):      # der Tag ist um: die Pilze stehen auf und gehen
			if not headless and ich_ab(bau_.n.position) < 60.0:
				main.play_sfx("schnatter", bau_.n.position, -2.0, 1.4)
				for p in bau_.p:
					var o: Vector3 = p.global_position
					p.reparent(main)
					var ri: Vector3 = main._flat(o - bau_.n.position).normalized()
					p.rotation = Vector3(0, atan2(-ri.x, -ri.z), 0)
					geht.append([p, ri, randf()])
		bau_.n.queue_free()
		bau_ = {}
		_bl = {}
	if soll and bau_.is_empty():
		_aufstellen()


func _aufstellen() -> void:
	var n := Node3D.new()
	main.add_child(n)
	n.position = ort_()
	bau_ = {"n": n, "p": [], "tag": int(st().tag), "extra": []}
	for k in PILZE:
		var w := k * TAU / PILZE
		var g := Node3D.new()
		n.add_child(g)
		g.position = Vector3(sin(w), 0, cos(w)) * R
		g.rotation.y = w                    # alle schauen in die Mitte
		var gr := 1.2 + 0.5 * absf(sin(k * 2.3))
		ding("LichtFuesse", g, Vector3.ZERO, gr)
		ding("LichtPilz", g, Vector3(0, 0.16 * gr, 0), gr)
		bau_.p.append(g)
	var m := Node3D.new()
	n.add_child(m)
	bau_["ding"] = m
	match art():
		"tee":
			ding("TeeTisch", m)
			fk.kollision(n, [[Vector3(1.2, 0.8, 1.2), Vector3(0, 0.4, 0)]])
			for g in [["Maulwurf", Vector3(-1.5, 0, 0.3), -PI / 2 - 0.2], ["Guenther", Vector3(1.4, 0, 0.5), PI / 2 + 0.3]]:
				var t := ding(g[0], m, g[1], 0.95)
				t.rotation.y = g[2]
				bau_.extra.append(t)
		"blume":
			ding("WunschBlume", m)
		"nest":
			ding("Riesennest", m, Vector3.ZERO, 0.8)
			bau_.extra.append(ding("Riesenei", m, Vector3(0, 0.15, 0), 1.0))
		"disko":
			ding("Tanzplatte", m, Vector3.ZERO, 1.6)
			bau_.extra.append(ding("Glitzerkugel", m, Vector3(0, 2.9, 0), 0.8))
		"matratze":
			var ma := ding("Matratze", m, Vector3.ZERO, 1.35)
			bau_.extra.append(ma)
			fk.kollision(n, [[Vector3(1.3, 0.5, 2.6), Vector3(0, 0.25, 0)]])
		"kiste":
			bau_.extra.append(ding("Kiste", m, Vector3.ZERO, 1.2, GW))
			fk.kollision(n, [[Vector3(1.1, 1.0, 1.1), Vector3(0, 0.5, 0)]])
		"baer":
			bau_.extra.append(ding("TanzBaer", m, Vector3.ZERO, 0.95))
	if not headless:
		plopp(m, 1.0, 0.7)


func _bild(delta: float) -> void:
	kick = maxf(0.0, kick - delta)
	var takt_ := absf(sin(uhr * (9.0 if kick > 0.0 else 1.6)))
	for k in bau_.p.size():
		var g: Node3D = bau_.p[k]
		g.position.y = (0.35 if kick > 0.0 else 0.03) * absf(sin(uhr * (9.0 if kick > 0.0 else 1.6) + k * 1.1))
		g.rotation.z = 0.08 * sin(uhr * 2.0 + k)
	for e in bau_.extra:
		match art():
			"disko":
				e.rotation.y += delta * (0.6 + 6.0 * minf(1.0, kick))
				e.position.y = 2.9 + 0.12 * sin(uhr * 1.4)
			"baer":
				e.position.y = 0.16 * takt_
				e.rotation.y = fposmod(uhr * 6.0, TAU) if kick > 1.0 else 0.35 * sin(uhr * 1.6)
			"nest", "kiste":
				e.rotation.z = 0.1 * sin(uhr * 22.0) * minf(1.0, kick) + 0.02 * sin(uhr * 2.0)
			"matratze":
				e.scale.y = 1.35 * (1.0 - 0.45 * maxf(0.0, kick - 1.6))
			_:
				e.position.y = 0.1 * absf(sin(uhr * 7.0)) * minf(1.0, kick)
	if art() == "blume":
		bau_.ding.rotation.z = 0.06 * sin(uhr * 1.7) + 0.16 * sin(uhr * 13.0) * minf(1.0, kick)


func target(p: Vector3) -> Array:
	if bau_.is_empty() or kick > 0.4 or main._flat(p).distance_to(ort_()) > 3.6 or not fk.schaut(ort_() + Vector3(0, 0.9, 0), 3.4, 0.62):
		return []
	return ["lichtung"]


func prompt(_t: Array) -> String:
	return "[E] " + main.tr(ARTEN[posmod(int(st().get("art", 0)), ARTEN.size())][1])


func use(_t: Array) -> void:
	req_mitte.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_mitte() -> void:
	var s: int = main._sender()
	if not hier() or not darf(s, ort_(), 5.0, 900):
		return
	mitte_fx.rpc(randi() % 3, s)
	if fk.heute_frei(s, "lichtung", 1):
		merke("lichtung", "n", int(st().get("n", 0)) + 1)
		lohn(s, "lichtung", 1, 6.0, {"tee": "honig", "blume": "goldpilz", "nest": "banane", "disko": "ente", "matratze": "kokos", "kiste": "karte", "baer": "honig"}[art()], 1, "Die Lichtung schenkt dir etwas. Morgen steht sie woanders!")


@rpc("authority", "call_local", "reliable")
func mitte_fx(i: int, s: int) -> void:
	if headless or bau_.is_empty() or ich_ab(ort_()) > 60.0:
		return
	kick = 3.0
	var o := ort_()
	if _bl.is_empty():
		_bl = {"n": bau_.n}
	sagt(_bl, 3.3, SPRUCH[art()][i % 3], 3.0)
	main.play_sfx({"tee": "schnatter", "blume": "funkeln", "nest": "quiek", "disko": "marimba", "matratze": "boing", "kiste": "kiste", "baer": "grunz"}[art()], o, 1.0)
	main.chips(o + Vector3(0, 1.4, 0), [Color(1, 0.6, 0.75), Color(1, 0.88, 0.4), Color(0.6, 0.9, 1.0)][i % 3], 22)
	if art() in ["disko", "baer", "blume"]:
		main.confetti_at(o + Vector3(0, 2.2, 0))
	if art() == "matratze" and s == main._my_id():
		main.local_player.velocity.y = 13.0
		main.play_sfx("huiii", null, -4.0)


func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("wald216", {}).duplicate(true), main.money, main.inv.duplicate(true), main.local_player.global_position, main.unlocked_zone, main.prog.get("tag_limit")]
	main.prog["wald216"] = {}
	main.unlocked_zone = 6
	var n := 0
	for i in 8:
		if suchen():
			n += 1
	print("LICHTUNG216 Platz gefunden: %d von 8" % n)
	if n < 5:
		f.append("lichtung216 findet nur %d von 8 Plätzen" % n)
	for a in ARTEN.size():
		main.prog.wald216.lichtung["art"] = a
		main.prog.wald216.lichtung["tag"] = tag() + 1
		main.local_player.global_position = ort_() + Vector3(0, 0.2, 2.0)
		_abgleich()
		if bau_.is_empty() or bau_.p.size() != PILZE:
			f.append("lichtung216 %s nicht gebaut" % ARTEN[a][0])
			continue
		_bild(0.1)
		ms.clear()
		req_mitte()
		main.prog.wald216.lichtung["tag"] = -1
		_abgleich()
	if int(st().get("n", 0)) != 1 or node.visible:
		f.append("lichtung216 zählt nicht %s" % [st()])
	main.prog["wald216"] = alt[0]
	main.money = alt[1]
	main.inv = alt[2]
	main.local_player.global_position = alt[3]
	main.unlocked_zone = alt[4]
	main.prog.erase("tag_limit")
	if alt[5] != null:
		main.prog["tag_limit"] = alt[5]
	_abgleich()
	return f


func posen() -> void:
	for a in ARTEN.size():
		main.shot_posen.append(["lichtung_" + ARTEN[a][0], func():
			main.unlocked_zone = maxi(6, main.unlocked_zone)
			main.day_time = 0.45
			main.draussen.klima.force = "trocken"
			for v in 10:
				if hier() or suchen():
					break
			main.prog.wald216.lichtung["art"] = a
			main.prog.wald216.lichtung["tag"] = tag() + 1
			if not bau_.is_empty():
				bau_.tag = -1
			var o := ort_()
			main._pose(o + Vector3(0.4, 0, 4.6), o, -0.05)
			await get_tree().create_timer(2.0).timeout
			_abgleich()
			await get_tree().create_timer(1.0).timeout
			mitte_fx(0, -1)
			await get_tree().create_timer(0.3).timeout])
