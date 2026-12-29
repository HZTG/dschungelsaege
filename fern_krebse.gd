extends "res://spaetort.gd"
## Runde 219, Zone 15: Makler Schnipp vermittelt Wohnungen an Einsiedlerkrebse. Vorn stehen drei leere Häuser. Schenkt man dem ersten eines,
## zieht er um, der Zweite nimmt sein altes, der Dritte das vom Zweiten und so weiter. Dazwischen steht jeder kurz in Unterhose da.
## Nach fünf Umzügen sind alle zufrieden. Fast. Stand: prog.fern.krebse {h: Reihenfolge der sieben Häuser als Zahl mit einer 1 davor}

const PLATZ := AABB(Vector3(-3.6, 0, -2.9), Vector3(7.2, 2.4, 5.0))
const HAUS := ["Die Teekanne", "Der Gummistiefel", "Die Dose", "Das Vogelhaus", "Die Sandburg", "Der Kürbis", "Die Disko-Kugel"]
const SAGT := ["Endlich eine Badewanne! Nur der Boden ist rund.", "Eine Wohnung mit Schacht! Wie ein Hochhaus, nur in gelb.", "Riecht nach Ravioli. Ich nehme sie!", "Mit Vorgarten-Stange! Kommt da noch ein Vogel zurück?", "Ich bin jetzt KÖNIG. Bis es regnet.", "Ich wohne in meinem Abendessen!", "Nachbarn, heute Party bei mir! Ab jetzt immer."]
const NACKT := ["Nicht gucken!", "Dreh dich UM!", "Das ist meine gute Unterhose!", "Huch, ist das luftig!"]
const MAKLER := ["Ein Traum in ruhiger Lage. Direkt am Boden.", "Kleine Küche, kein Bad, keine Tür. Sehr begehrt!", "Drei Sekunden zum Bahnhof. Wenn man fliegt.", "Und wieder ein Umzug! Ich liebe meinen Beruf."]

var makler: Node3D
var krebse: Array = []        # {n: Knoten, haus: MeshInstance3D}
var frei_: Array = []         # die drei leeren Häuser
var ordnung: Array = [0, 1, 2, 3, 4, 5, 6]


func _init() -> void:
	_spaet("krebse", 15, 4.2, "Makler Schnipp und die Wohnungskrebse", "Lumi: Da vorne ziehen Krebse um. Alle auf einmal. Und der Möbelwagen fehlt.")
	bote_ = ["d_krebs_0", "br_kind", 1.7, "Nicht gucken! Ich bin zwischen zwei Wohnungen! Weißt du ein Haus für mich?"]
	schritte = 5
	pause = 6.6
	ende_s = 12.0
	reich = 2.9
	danke = "Makler Schnipp zahlt dir eine Provision. In Muscheln und Kleinkram."


func _platz_k(i: int) -> Vector3:
	return Vector3(-1.1 + 1.15 * i, 0, 0.7 + 0.12 * absf(i - 1.5))


func _platz_f(i: int) -> Vector3:
	return Vector3(-0.9 + 1.5 * i, 0, -1.7)


func _lesen() -> Array:
	var h := str(x("h"))
	return range(7).map(func(i): return h[i + 1].to_int()) if h.length() == 8 else [0, 1, 2, 3, 4, 5, 6]


func bauen_() -> void:
	krebse = []
	frei_ = []
	ordnung = _lesen()
	makler = teil("d_krebs_1", Vector3(-2.75, 0, 0.1), null, 1.25, -0.45)
	fest("d_koffer", Vector3(-2.2, 0, -0.45), 1.1, 0.3)
	for i in 4:
		var n := gelenk(_platz_k(i))
		teil("d_krebs_0", Vector3.ZERO, n)
		krebse.append({"n": n, "haus": teil("d_haus_%d" % ordnung[i], n.position + Vector3(0, 0.2, 0.1))})
	for i in 3:
		frei_.append(teil("d_haus_%d" % ordnung[4 + i], _platz_f(i)))
	tafel("SCHNIPP & SOHN\nWohnungen für\nalle mit Scheren", Vector3(-2.75, 0, 1.3), 0.3, false, 28)


func regung(_delta: float) -> void:
	var t := uhr
	makler.rotation.z = 0.05 * sin(t * 3.0)
	for i in 4:
		var n: Node3D = krebse[i].n
		if not n.has_meta("nackt"):
			n.position.y = 0.03 * absf(sin(t * 2.5 + i))
			n.rotation.y = 0.12 * sin(t * 0.9 + i * 1.7)
		else:
			n.position.y = 0.16 * absf(sin(t * 16.0))
			n.rotation.y = 0.5 * sin(t * 11.0)
		if not krebse[i].has("zieht"):
			_ganz(i, true)


## Wer ruhig wohnt, ist mit seinem Haus zusammen ein Netz
func _ganz(i: int, an: bool) -> void:
	var k: Dictionary = krebse[i]
	var nr: int = ordnung[i] if an else -1
	if k.get("ganz", -1) == nr:
		return
	k["ganz"] = nr
	k.haus.visible = not an
	k.haus.position = k.n.position + Vector3(0, 0.2, 0.1)
	k.haus.rotation.y = k.n.rotation.y
	k.n.get_child(0).mesh = MODELL.fest([["d_krebs_0", Transform3D()], ["d_haus_%d" % nr, Transform3D(Basis(), Vector3(0, 0.2, 0.1))]]) if an else MODELL.netz("d_krebs_0")


func target(p: Vector3) -> Array:
	if drin == null or sperre > 0.0:
		return []
	var i: int = main.interact.bester([0, 1, 2].map(func(k): return [wo(_platz_f(k) + Vector3(0, 0.5, 0)), reich, 0.72]), self)
	return [art, i] if i >= 0 and p != Vector3.INF else []


func prompt(t: Array) -> String:
	return "[E] " + tr("%s anbieten") % tr(HAUS[ordnung[4 + int(t[1])]])


func darf(s: int, i: int) -> bool:
	return i >= 0 and i < 3 and bei(s, _platz_f(i), 5.0)


func tat(s: int, i: int) -> void:
	if uhr < frei_ab or not darf(s, i):
		return
	var o := _lesen()
	var neu_ := [o[4 + i], o[0], o[1], o[2], o[4], o[5], o[6]]
	neu_[4 + i] = o[3]
	merke("h", int("1" + "".join(neu_.map(func(k): return str(k)))))
	super(s, i)


func schritt(st: int, _n: int, _s: int, i: int) -> void:
	_umzug(i, func(): _sag(makler, MAKLER[(st - 1) % MAKLER.size()], 2.8))


func _sag(n: Node3D, text: String, sek := 2.4, hoch := 1.7) -> void:
	sagen(text, n.position + Vector3(0, 1.75, 0), sek)
	ton("br_brummig" if n == makler else "br_kind", n.position, 1.0, 1.1 if n == makler else hoch)


## Der Reihe nach: heraus aus dem alten Haus, hinein ins neue
func _umzug(i: int, danach: Callable) -> void:
	var neu_: MeshInstance3D = frei_[i]
	var kette := [neu_] + krebse.map(func(k): return k.haus)
	for k in 4:
		var kr: Dictionary = krebse[k]
		_ganz(k, false)
		kr["zieht"] = true
		spaeter(0.15 + 0.85 * k, func():
			kr.n.set_meta("nackt", true)
			create_tween().tween_property(kette[k + 1], "position:y", 1.35, 0.15)   # das alte Haus geht hoch, da steht er nun
			ton("pop", kr.n.position, 0.0, 1.0 + 0.1 * k)
			if k % 2 == 0:
				_sag(kr.n, NACKT[(k + ordnung[0]) % NACKT.size()], 1.1)
			wurf(kette[k], _platz_k(k) + Vector3(0, 0.2, 0.1), 1.3, 0.65, func():
				kr.n.remove_meta("nackt")
				kr.erase("zieht")
				ton("klack", kr.n.position, 0.0)
				pop(kr.n, 0.25)))
	spaeter(0.15 + 0.85 * 3 + 0.2, func(): wurf(kette[4], _platz_f(i), 1.6, 0.8, func(): ton("plumps", _platz_f(i), -2.0, 1.4)))
	for k in 4:
		krebse[k].haus = kette[k]
	frei_[i] = kette[4]
	ordnung = _lesen()
	var erster: Node3D = krebse[0].n
	var satz: String = SAGT[ordnung[0]]
	spaeter(3.7, func(): _sag(erster, satz, 2.6))
	spaeter(6.3, danach)


func ende(n: int, _s: int, i: int) -> void:
	_umzug(i, func():
		_sag(makler, ["ALLE VERSORGT! Fünf Umzüge an einem Tag! Rekord!", "Alle glücklich! Das gibt eine Doppelseite in der Muschel-Zeitung!"][n % 2], 2.8)
		jubel_ende(Vector3(0, 1.5, 0)))
	spaeter(9.2, func(): _sag(krebse[3].n, "Entschuldigung. Ich hätte gern wieder mein ERSTES Haus.", 2.6, 1.3))


func plaudern() -> void:
	if randf() < 0.5:
		_sag(makler, ["Suchen Sie auch etwas? Ihr Haus ist ja wohl eine MÜTZE.", "Nur gucken kostet nichts. Gucken und seufzen auch nicht."][randi() % 2], 3.4)
	else:
		_sag(krebse[randi() % 4].n, ["Hier zieht es. Und zwar mich, nach nebenan.", "Bei mir tropft es. Ach nein, das bin ich.", "Der Nachbar schnarcht mit den Scheren."][randi() % 3], 3.2)


func probe() -> Array:
	var f := []
	for k in schritte:
		frei_ab = 0.0
		main.local_player.global_position = wo(_platz_f(k % 3) + Vector3(0, 0.2, -1.0))
		tat(1, k % 3)
	var o := _lesen()
	o.sort()
	if x("n") != 1 or o != range(7):
		f.append("krebse: %d, Häuser %s" % [x("n"), o])
	return f


func bilder() -> Array:
	return [["krebse", Vector3(-0.6, 0, -4.8), Vector3(0, 0.6, 0), 0.45, func(): await get_tree().create_timer(0.5).timeout, 0.2],
		["krebse_um", Vector3(0.6, 0, -5.2), Vector3(0.4, 0.6, 0), 0.45, func():
			frei_ab = 0.0
			tat(1, 1)
			await get_tree().create_timer(1.1).timeout, 0.2]]
