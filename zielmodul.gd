extends Node
## Update 162: gemeinsames Gerüst für die Ziel-Module in funktionen.gd (kapitel, rueckkehr, lustig, momente, gerede, gepaeck).
## funktionen.gd ruft bauen(), target(), prompt(), use(), selbsttest(), innen_check() und posen() bei jedem Modul auf.

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var node: Node3D = null
var PLATZ := AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2))


func bauen() -> void:
	pass


func target(_pos: Vector3) -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


func selbsttest() -> Array:
	return []


func innen_check() -> Array:
	return []


func posen() -> void:
	pass


func host() -> bool:
	return multiplayer.multiplayer_peer != null and multiplayer.is_server()


## Host: Daten im Spielstand unter einem Schlüssel (wird angelegt)
func daten(schluessel: String) -> Dictionary:
	if not main.prog.has(schluessel):
		main.prog[schluessel] = {}
	return main.prog[schluessel]


func kopf(text: String, satz := "") -> void:
	main.overlay_title.text = text
	main.overlay_help.text = satz


## Eine Zeile zum Durchblättern im Fenster: Name, <, Wert, >
func wahl(body: Node, name_: String, wert: String, cb: Callable) -> void:
	var r: HBoxContainer = main._row(body)
	var l: Label = main.guistil._label(r, name_, 19, main.guistil.INK, true)
	l.custom_minimum_size.x = 120
	main._btn(r, "<", true, func():
		cb.call(-1)
		main._fill_overlay()).custom_minimum_size = Vector2(56, 48)
	var w: Label = main.guistil._label(r, wert, 19, main.guistil.INK, true)
	w.custom_minimum_size.x = 230
	w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main._btn(r, ">", true, func():
		cb.call(1)
		main._fill_overlay()).custom_minimum_size = Vector2(56, 48)


## Textfeld für einen kurzen Satz. merken bekommt bei jeder Taste den neuen Text
func textfeld(body: Node, platzhalter: String, text: String, lang: int, merken: Callable) -> LineEdit:
	var le := LineEdit.new()
	le.placeholder_text = platzhalter
	le.max_length = lang
	le.text = text
	le.custom_minimum_size = Vector2(320, 48)
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.text_changed.connect(merken)
	body.add_child(le)
	return le


## Was ich gerade im Rucksack habe
func meine_sachen() -> Array:
	return main.my_inv.keys().filter(func(k): return main.ITEMS.has(k) and int(main.my_inv[k]) > 0)


## Host: 1 Stück aus dem Rucksack nehmen. false = hat er nicht
func nehmen(peer: int, item: String) -> bool:
	var n := int(main.inv.get(peer, {}).get(item, 0))
	if not main.ITEMS.has(item) or n <= 0:
		return false
	main.inv[peer][item] = n - 1
	main._send_inv(peer)
	return true
