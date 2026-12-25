extends RefCounted
## Runde 196, Punkt 64: Offene Fenster wurden jede Sekunde ganz neu gebaut (Werte: 75 bis 130 ms), das ruckelte am Handy.
## Jetzt schaut das Spiel jede Sekunde nur nach, ob sich etwas geändert hat, und baut sonst selten neu:
## - sofort, wenn etwas gekauft wurde, sich eine Stufe geändert hat oder das Geld für einen gezeigten Preis neu reicht
## - teure Fenster, in denen etwas läuft (Zeit, Erfahrung), so selten, dass der Neubau kaum Rechenzeit kostet
## - Fenster, in denen zuletzt alles gleich blieb, höchstens alle LANG Sekunden (zur Sicherheit)
## Käufe und Klicks warten nie: main.overlay_jetzt füllt wie immer gleich.

const LANG := 6.0
const ANTEIL := 40.0        # ein Neubau von 50 ms kommt frühestens nach 2 Sekunden wieder
const KLICK_MS := 4000      # so lange nach einem Klick wie früher jede Sekunde, die Antwort vom Host kann dauern

var main: Node
var pause := 1.0            # Sekunden bis zum nächsten Neubau, wenn sich nichts Wichtiges ändert
var kosten := 1.0           # kürzeste Pause für dieses Fenster (nach der Dauer des letzten Neubaus)
var gefuellt_ms := 0
var stand := 0
var preise := {}            # Preis im Fenster -> reichte das Geld beim Füllen?
var neubauten := 0


## main._fill_overlay: das Fenster wird gerade neu gebaut, von wem auch immer
func beginnt() -> void:
	pause = 1.0
	stand = _stand()
	preise.clear()
	gefuellt_ms = Time.get_ticks_msec()
	neubauten += 1


## Jeder Preis, der im Fenster steht (guistil.knopf, upgfenster._geld)
func reicht(preis: float) -> bool:
	preise[preis] = main.money >= preis
	return preise[preis]


## Einmal je Sekunde aus main._process. sofort: jemand hat overlay_auffrischen gerufen
func tick(sofort: bool) -> void:
	var jetzt := Time.get_ticks_msec()
	if not sofort and jetzt - gefuellt_ms < int(pause * 1000.0) - 50 and jetzt - main.last_click_ms > KLICK_MS and not _anders():
		_geld_zeigen()
		return
	var vorher := pause
	var alt := inhalt()
	var t := Time.get_ticks_usec()
	main._fill_overlay()
	kosten = clampf((Time.get_ticks_usec() - t) / 1000000.0 * ANTEIL, 1.0, LANG)
	pause = kosten if inhalt() != alt else clampf(vorher * 2.0, kosten, LANG)


func _anders() -> bool:
	return stand != _stand() or preise.keys().any(func(p): return (main.money >= p) != preise[p])


## Was man in Fenstern kauft und verbessert. Alles andere zeigt spätestens der Neubau nach LANG Sekunden
func _stand() -> int:
	var p: Dictionary = main.prog
	return [main.overlay_kind, main.tool_level, main.bag_level, main.mill_level, main.magnet_level, main.hain_open, main.unlocked_zone, main.base_level, main.season,
		main.blades, main.talents, main.my_inv, main.trophies.size(), main.carry.get(main._my_id(), 0), p.get("upg"), p.get("st_lvl"), p.get("pst"), p.get("lvl")].hash()


func _geld_zeigen() -> void:
	main.overlay_money_lbl.text = main.fmt(main.money)
	if main.upgf and is_instance_valid(main.upgf.geld_lbl):
		main.upgf.geld_lbl.text = main.upgf.geld_text()


## Alles, was man im Fenster lesen kann, als eine Zahl (ohne das Team-Geld im Kopf, das läuft einzeln mit)
func inhalt() -> int:
	var w: Node = main.upgf.inhalt if main.upgf and main.upgf.hat(main.overlay_kind) else main.overlay_body
	if w == null:
		return 0
	var h := []
	var rest: Array = [w]
	while not rest.is_empty():
		var n: Node = rest.pop_back()
		if n is Label or n is RichTextLabel:
			if not main.upgf or n != main.upgf.geld_lbl:
				h.append(n.text)
		elif n is Button:
			h.append_array([n.text, n.disabled])
		elif n is Range:
			h.append(n.value)
		elif n is TextureRect:
			h.append(n.texture)
		rest.append_array(n.get_children())
	return h.hash()


## Prüfung: gleicher Inhalt baut nicht neu, ein Preis, der jetzt reicht, und eine neue Stufe sofort
func selbsttest(fails: Array) -> void:
	var geld: float = main.money
	var klick: int = main.last_click_ms
	main.last_click_ms = -100000
	main.money = 0.0
	main.open_overlay("rucksack")
	var n := neubauten
	tick(false)
	if neubauten != n:
		fails.append("fenstertakt: baut ohne Grund neu")
	main.money = 1e15
	tick(false)
	if neubauten != n + 1:
		fails.append("fenstertakt: Geld reicht jetzt, Knopf bleibt grau")
	main.bag_level += 1
	tick(false)
	if neubauten != n + 2:
		fails.append("fenstertakt: neue Stufe nicht gezeigt")
	main.bag_level -= 1
	main.open_overlay("")
	main.money = geld
	main.last_click_ms = klick
