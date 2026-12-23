extends "res://herz.gd"
## Zone 2, Kapitel 1: Dornen-Ranken drücken den Wurzelbogen auf den Boden. Wer eine durchhackt, sieht ihn ein Stück aufatmen.

const FUSS := [Vector3(-4.3, 0, -3.0), Vector3(4.3, 0, -3.0), Vector3(-2.0, 0, -3.8), Vector3(2.0, 0, -3.8), Vector3(-3.4, 0, 3.0), Vector3(3.4, 0, 3.0)]  # gleiche Zahlen in art/megawurzel.py
const SEK := 13.0
const TIEF := 0.62           # so platt ist der Bogen am Anfang

var bogen: Node3D
var ranken: Array = []
var koerper: Array = []
var hoch := TIEF


func teile_zahl() -> int:
	return FUSS.size()


func aufgabe() -> String:
	return "Dornen-Ranken drücken eine Riesenwurzel auf den Boden. Hack alle sechs unten durch."


func bauen() -> void:
	mteil("W0Boden")
	bogen = Node3D.new()
	node.add_child(bogen)
	mteil("W0Bogen", Vector3.ZERO, 0.0, bogen)
	ranken = []
	koerper = []
	for i in FUSS.size():
		var r := mteil("W0Ranke%d" % i, Vector3.ZERO, 0.0, bogen)
		r.set_meta("gr", Vector3.ONE)
		ranken.append(r)
		koerper.append(axt_ziel(i, 0.5, 3.2, FUSS[i]))
	for x in [-1.0, 1.0]:
		rohr(1.35, 3.4, Vector3(x * 6.3, 0, 0))
	kammer(Vector3(0, 0, 4.6), 0.0)
	hoch = _soll()
	bogen.scale.y = hoch


func _soll() -> float:
	return lerpf(TIEF, 1.0, summe() / FUSS.size())


func zeigen() -> void:
	super()
	for i in ranken.size():
		var weg := teil_ist(i) >= 1.0
		if not ranken[i].has_meta("faellt"):
			ranken[i].visible = not weg
		koerper[i].disabled = weg


func nah(delta: float) -> void:
	super(delta)
	var s := _soll()
	if absf(hoch - s) > 0.0005:
		hoch = lerpf(hoch, s, minf(1.0, delta * 2.2))
		bogen.scale.y = hoch


func ziel_axt(i: int) -> Dictionary:
	if i < 0 or i >= FUSS.size() or teil_ist(i) >= 1.0:
		return {}
	return {"name": "Dornen-Ranke", "pos": welt(FUSS[i]), "r": 0.5, "teil": teil_ist(i)}


func hieb(_p: int, i: int, sek: float) -> void:
	weiter(i, sek, SEK)


func teil_fx(i: int, x: float) -> void:
	var r: MeshInstance3D = ranken[i]
	var o := welt(FUSS[i] + Vector3(0, 1.0, 0))
	main.chips(o, Color(0.45, 0.8, 0.3), 5 if x < 1.0 else 26)
	if x < 1.0:
		return
	r.set_meta("faellt", true)
	koerper[i].disabled = true
	ton("knack", o, 2.0, 0.8)
	ton("creak", o + Vector3(0, 4, 0), 3.0, 0.7)
	main._shake_near(o, 0.4, 25.0)
	var tw := r.create_tween()  # schnalzt nach oben weg
	tw.tween_property(r, "position:y", 3.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(r, "scale", Vector3(0.7, 0.05, 0.7), 0.5)
	tw.tween_callback(func():
		r.visible = false
		r.remove_meta("faellt")
		r.position = Vector3.ZERO
		r.scale = Vector3.ONE)


func probe() -> Array:
	var f := []
	for i in FUSS.size():
		if ziel_axt(i).is_empty():
			f.append("ranke %d fehlt" % i)
		var n := 0
		while teil_ist(i) < 1.0 and n < 200:
			hieb(1, i, main.tool_cd())
			n += 1
		if float(n) * main.tool_cd() < 8.0:
			f.append("ranke %d zu schnell (%d)" % [i, n])
	return f


func bilder() -> Array:
	return [["", 0.45, Vector3(-3.5, 0.2, -13.0), Vector3(0, 3.2, 0), 0.05], ["_offen", 0.36, Vector3(1.5, 0.2, -4.0), Vector3(0, 1.9, 4.6), 0.0, func():
		sofort_fertig()
		zeigen()
		await get_tree().create_timer(2.5).timeout]]
