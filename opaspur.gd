extends "res://spaet_ereignis.gd"
## Update 165 Opas Geheimnis: fünf bemooste Pfosten mit kleinen Bildern stehen neben Waldwegen in den Zonen 2, 7, 12, 17 und 22.
## Wer davor steht, liest sie mit [E]. Was sie zusammen bedeuten, sieht man erst am Mega-Baum (spaet_mega.gd).
## Stand: prog.opaspur {"0": Name des Finders}

const ZONEN := [2, 7, 12, 17, 22]
const R := 2.2
const SICHT_ := 90.0
const TEXTE := [
	["Zwei Kinder und ein Trieb", "Zwei kleine Leute, ganz schief geschnitzt. Zwischen ihnen wächst etwas Winziges.\n\nDarunter steht: E und F."],
	["Die kleine Kanne", "Eine rostige Kinder-Gießkanne. Jemand hat sie nie weggeworfen.\n\nDarunter steht: Jeden Tag eine. Auch bei Regen."],
	["Der Mess-Stab", "Kerben bis hoch über deinen Kopf. Unten steht: E, 1 Meter 10.\n\nGanz oben steht nur: Er. Er hat mich überholt."],
	["Das rote Herz", "Eine Axt für Kinder lehnt am Pfosten. Sie ist ganz stumpf.\n\nDarunter steht: Den hier nicht. Versprochen."],
	["Der kleine Schlitten", "Ein Schlitten, mitten im Dschungel. Komisch.\n\nDarunter steht: F wohnt jetzt im Schnee. Ich passe solange auf ihn auf."]]

var orte: Array = []
var nodes := {}
var takt_ := 0.0


func ort_(i: int) -> Dictionary:
	if orte.is_empty():
		for k in ZONEN.size():
			var zz: int = ZONEN[k]
			var m: Array = sp._meiden(zz)
			for dz in sp.DINGE:
				if absi(dz % 100 - zz) <= 1:
					m.append([sp.ort(dz).p, float(sp.DINGE[dz][2]) + 2.0])
			for c in sp.d.wald.kreise():
				m.append([c[0], float(c[1]) + 1.0])
			orte.append(sp._suche(zz + 200 * (k + 1), R, m))
	return orte[i]


func kreise() -> Array:
	return range(ZONEN.size()).map(func(i): return [ort_(i).p, R + 0.6])


func da(i: int) -> bool:
	return main.prog.get("opaspur", {}).has(str(i))


func anzahl() -> int:
	return main.prog.get("opaspur", {}).size()


func _process(delta: float) -> void:
	takt_ -= delta
	if headless or takt_ > 0.0 or main == null or not main.in_game or main.local_player == null:
		return
	takt_ = 0.7
	for i in ZONEN.size():
		var nahe: bool = ZONEN[i] <= int(main.unlocked_zone) and main._flat(main.local_player.global_position).distance_to(ort_(i).p) < SICHT_
		if nahe and not nodes.has(i):
			var n := Node3D.new()
			main.add_child(n)
			n.global_transform = Transform3D(Basis(Vector3.UP, float(ort_(i).ry)), ort_(i).p)
			lteil("OSpur", Vector3.ZERO, 0.0, n)
			lteil("OSpur%d" % i, Vector3.ZERO, 0.0, n)
			rohr(0.2, 1.8, Vector3.ZERO, n)
			if not da(i):
				staub(Vector3(0, 1.2, -0.2), Color(1.0, 0.9, 0.5), 5, 1.8, Vector3(0, 0.6, 0), 0.5, 0.05, 0.0, n)
			nodes[i] = n
		elif not nahe and nodes.has(i):
			nodes[i].queue_free()
			nodes.erase(i)


func target() -> Array:
	for i in nodes:
		if schaut(ort_(i).p + Vector3(0, 1.2, 0), 3.2, 0.72):
			return [i]
	return []


func prompt(_t: Array) -> String:
	return "[E] Was ist da geschnitzt?"


func use(t: Array) -> void:
	sp.d.ecken.brief = [tr(TEXTE[t[0]][0]), TEXTE[t[0]][1]]
	main.open_overlay("eckbrief")
	req_gelesen.rpc_id(1, t[0])
	sp.d.megawelt.vom_pfosten(t[0])


@rpc("any_peer", "call_local", "reliable")
func req_gelesen(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= ZONEN.size() or da(i) or ZONEN[i] > int(main.unlocked_zone):
		return
	var s: int = main._sender()
	if not bei(s, ort_(i).p, 7.0):
		return
	var d: Dictionary = main.prog.get("opaspur", {})
	d[str(i)] = main._pname(s)
	main.prog["opaspur"] = d
	var m: float = 10.0 * main.zone_value(ZONEN[i]) * main.mill_mult()
	print("MP opaspur.gd:98 ", main.money)
	main.money += m
	main._send_team(0, "%s hat eine alte Spur im Wald gefunden (%d von %d). +%s Geld" % [main._pname(s), anzahl(), ZONEN.size(), main.fmt(m)])


func selbsttest() -> Array:
	var f := []
	for i in ZONEN.size():
		var o := ort_(i)
		if o.is_empty() or main.zone_at(o.p) != ZONEN[i] or not sp.eigen_frei_halten(o.p):
			f.append("opaspur ort %d %s" % [i, str(o)])
	var alt: Dictionary = main.prog.get("opaspur", {}).duplicate()
	var zone: int = main.unlocked_zone
	var geld: float = main.money
	var wo: Vector3 = main.local_player.global_position
	main.prog["opaspur"] = {}
	main.unlocked_zone = 25
	req_gelesen(0)
	if anzahl() != 0:
		f.append("opaspur von weitem")
	for i in ZONEN.size():
		main.local_player.global_position = ort_(i).p + Vector3(0, 0.5, 0)
		req_gelesen(i)
		req_gelesen(i)
	if anzahl() != ZONEN.size():
		f.append("opaspur %d" % anzahl())
	main.local_player.global_position = wo
	main.unlocked_zone = zone
	print("MP opaspur.gd:125 ", main.money)
	main.money = geld
	main.prog["opaspur"] = alt
	return f
