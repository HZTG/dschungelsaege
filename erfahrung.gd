extends "res://zielmodul.gd"
## Update 199: Ein bisschen Erfahrung gibt es auch für Lieder, Fische, Hilfe und Entdeckungen. Bäume bleiben der Hauptweg:
## an einem Spieltag kommt so höchstens TOPF vom Bedarf des Levels zusammen (fürs ganze Team, egal wie viele spielen).
## Unter dem Level-Balken steht, wofür die letzte Erfahrung kam. Daten: prog.neben {tag, n}.

const TOPF := 0.01
const TOPF_MIN := 2
## Anteil vom Topf
const ARTEN := {"lied": [0.5, "Lied gespielt"], "fisch": [0.25, "Fisch gefangen"], "hilfe": [0.5, "Jemandem geholfen"], "fund": [0.5, "Etwas entdeckt"]}
const BLAU := Color(0.45, 0.85, 1.0)
const ZEIGEN_S := 4.0

var zeile: Label
var zeigen := 0.0
var stand_alt := -1.0
var summe := 0            # gerade gezeigte Bäume
var nebenher := 0.0       # schon angesagt, zählt nicht als Baum
var acc := 0.0
var voll_tag := ""        # Host: heute schon gesagt, dass der Topf leer ist


func topf() -> int:
	return maxi(TOPF_MIN, roundi(main.xp_need(int(main.prog.get("lvl", 0))) * TOPF))


## Host: s hat etwas Schönes getan. Gibt zurück, wie viel Erfahrung es dafür gab
func geben(s: int, art: String) -> int:
	if not host() or not ARTEN.has(art) or int(main.prog.get("lvl", 0)) >= main.MAX_LVL - 1:
		return 0
	var tag: String = fk.camp_tag()
	var d: Dictionary = main.prog.get("neben", {})
	var n: int = int(d.get("n", 0)) if str(d.get("tag", "")) == tag else 0
	var plus := mini(maxi(1, roundi(topf() * float(ARTEN[art][0]))), topf() - n)
	if plus <= 0:
		if voll_tag != tag:
			voll_tag = tag
			main._send_team(0, "Für heute habt ihr genug nebenbei gelernt. Bäume geben weiter Erfahrung, der Rest erst wieder morgen.")
		return 0
	main.prog["neben"] = {"tag": tag, "n": n + plus}
	plus_fx.rpc(plus, art, s)
	main._add_xp(plus)
	main.sync_prog.rpc(main.prog)
	return plus


@rpc("authority", "call_local", "reliable")
func plus_fx(n: int, art: String, s: int) -> void:
	nebenher += n
	if headless or not ARTEN.has(art):
		return
	_sagen("+%d  %s" % [n, tr(ARTEN[art][1])])
	summe = 0
	var p = main._player(s)
	if p and p != main.local_player:  # beim Freund sieht man es, bei einem selbst steht es schon oben links
		var o: Vector3 = p.global_position + Vector3(0, 2.3, 0)
		main.float_text(o, tr("+%d Erfahrung") % n, BLAU, 80)
		main.chips(o, BLAU, 16)


func _sagen(t: String) -> void:
	zeigen = ZEIGEN_S
	if zeile:
		zeile.text = t


func gesamt() -> float:
	var x := float(main.prog.get("xp", 0.0))
	for l in int(main.prog.get("lvl", 0)):
		x += main.xp_need(l)
	return x


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game or main.prog.is_empty() or main.xp_bar == null:
		return
	if zeile == null:
		zeile = main._lbl(main.xp_bar.get_parent().get_parent(), 14, BLAU)
		zeile.get_parent().move_child(zeile, main.xp_bar.get_parent().get_index() + 1)
	zeigen -= delta
	zeile.visible = zeigen > 0.0
	zeile.modulate.a = clampf(zeigen, 0.0, 1.0)
	acc -= delta
	if acc > 0.0:
		return
	acc = 0.3
	var jetzt := gesamt()
	var neu := jetzt - stand_alt - nebenher
	if stand_alt >= 0.0 and neu >= 1.0 and neu < 500.0:  # mehr auf einmal ist ein geladener Stand
		summe = int(neu) + (summe if zeigen > 0.0 else 0)
		_sagen(tr("+%d  Bäume gefällt") % summe)
	elif stand_alt >= 0.0 and jetzt < stand_alt + nebenher and nebenher > 0.0:
		return  # die Ansage war schneller als der Spielstand
	if stand_alt < 0.0 or neu >= 1.0 or nebenher > 0.0 or neu < 0.0:
		stand_alt = jetzt
		nebenher = 0.0


func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.duplicate(true), main.money]
	main.prog["lvl"] = 10
	main.prog["xp"] = 0.0
	main.prog.erase("neben")
	var a := 0
	for i in 40:
		a += geben(1, ["lied", "fisch", "hilfe", "fund"][i % 4])
	if a != topf() or float(main.prog.xp) != float(a) or a > main.xp_need(10) * 0.02:
		f.append("erfahrung grenze %d von %d" % [a, topf()])
	main.prog["neben"] = {"tag": "gestern", "n": 9999}
	if geben(1, "fisch") < 1 or geben(1, "quatsch") != 0:
		f.append("erfahrung neuer tag")
	main.prog = alt[0]
	main.money = alt[1]
	return f
