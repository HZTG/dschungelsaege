extends RefCounted
## Neue Runde: Das Camp erinnert sich an die Runde davor. Beim Neustart schreibt der Host auf, wer dabei war und was war:
## main.prog.runde.erinn {nr, w: wer den Mega-Baum gefällt hat, h: Stunden, b: Bäume zusammen, l: [[Name, Bäume, Meter, Schubser, Mützen, Geschenke, Rettungen]], tag}
## main.prog.runde.stat0 {Name: Zahlen beim Rundenbeginn}, denn main.stats zählt über alle Runden weiter.
## Leute im Camp (gerede.gd), Opa am Feuer und das Klatsch-Brett (campleute.gd) reden darüber, die Orte in runde_erinnern.gd zeigen es.

const WERTE := ["baeume", "laufen", "schubser", "hutklau", "geschenke", "rettungen"]
const O := preload("res://runde_orte.gd")


static func _zahlen(main: Node) -> Dictionary:
	var aus := {}
	for nm in main.stats:
		if not str(nm).begins_with("_"):
			aus[nm] = WERTE.map(func(k): return int(main.stats[nm].get(k, 0)))
	return aus


## Host, zu Beginn der neuen Runde. Alte Spielstände ohne stat0 bekommen einmal alles, was sie bisher gemacht haben
static func merken(main: Node, d: Dictionary) -> void:
	var alt: Dictionary = d.get("stat0", {})
	var jetzt := _zahlen(main)
	var l := []
	for nm in jetzt:
		var v: Array = alt.get(nm, [0, 0, 0, 0, 0, 0])
		var w := [str(nm)]
		for i in WERTE.size():
			w.append(maxi(0, jetzt[nm][i] - int(v[i])))
		if w[1] > 0 or w[2] > 100:
			l.append(w)
	l.sort_custom(func(a, b): return a[1] > b[1])
	var e: Dictionary = main.finale.last_entry()
	if l.is_empty():
		for nm in str(e.get("n", main._pname(1))).split(", ", false):
			l.append([nm, 0, 0, 0, 0, 0, 0])
	d["erinn"] = {"nr": main.season - 1, "w": str(e.get("w", l[0][0])), "h": float(e.get("h", 0.0)), "b": l.reduce(func(a, w): return a + w[1], 0), "l": l.slice(0, 6), "tag": main.funktionen.campleute.nacht()}
	d["stat0"] = jetzt


## Die Runde davor, oder {} in Runde 1
static func von(main: Node) -> Dictionary:
	var r = main.prog.get("runde")
	return r.get("erinn", {}) if r is Dictionary and main.season >= 2 else {}


## Sätze für die Leute im Camp
static func saetze(main: Node) -> Array:
	var e := von(main)
	if e.is_empty():
		return []
	var aus := ["Das ist jetzt Runde %d. Und ihr kommt immer noch zu Fuß?" % main.season, "%s hat letzte Runde den Mega-Baum gefällt. Ich stand hinter dem Fass und habe geholfen." % e.w]
	if float(e.h) >= 2.0:
		aus.append("Letzte Runde wart ihr %d Stunden im Wald. So lange hat Fritz noch nie am Stück geschlafen." % int(e.h))
	for w in e.l:
		if w[1] >= 25:
			aus.append("Kennst du noch %s? Letzte Runde %d Bäume! Die Bäume kennen %s auch noch." % [w[0], w[1], w[0]])
		if w[2] >= 3000:
			aus.append("%s ist letzte Runde %d Kilometer gelaufen. Mir tun schon vom Zuhören die Füße weh." % [w[0], w[2] / 1000])
		if w[3] >= 3:
			aus.append("Vorsicht, %s schubst! Letzte Runde %d mal. Ich habe mitgezählt." % [w[0], w[3]])
		if w[4] >= 2:
			aus.append("%s und die Mützen! Letzte Runde haben die Affen %d Stück geholt." % [w[0], w[4]])
	return aus


## Was Opa in den ersten zwei Nächten der Runde und danach jede dritte Nacht erzählt. "" = heute nicht
static func opa(main: Node, n: int) -> String:
	var e := von(main)
	if e.is_empty() or n - int(e.tag) > 1 and n % 3 != 0:
		return ""
	var l := ["%s hat den Mega-Baum gefällt. Und was macht ihr danach? Ihr fangt einfach von vorne an. Ihr seid verrückt. Ich mag das." % e.w,
		"In der letzten Runde habt ihr %d Bäume gefällt. Der Wald hat alle nachgezählt. Und dann hat er sich umgezogen." % int(e.b)]
	for t in [["altlager", "Im Wald steht noch euer altes Lager, irgendwo in Zone %d. Das Moos wohnt jetzt drin."],
			["museum", "Die Affen haben euren Kram eingesammelt. In Zone %d zeigen sie ihn her und nennen es Museum. Ich nenne es Diebstahl."],
			["kenner", "In Zone %d steht ein Baum, der sich alles merkt. Lügt ihn nicht an. Er wirft mit Eicheln."]]:
		l.append(t[1] % O.zone_von(t[0], O.jetzt(main)))
	return l[posmod(n - int(e.tag), l.size())]
