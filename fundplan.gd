extends RefCounted
## Welche versteckte Sache ist heute da? (Wunsch Adrian: "findet man viel zu viel, das muss viel seltener sein"). Aufruf main.fundplan, jeder Rechner
## rechnet dasselbe aus Camp-Tag und Welt. In jeder Zone liegt an einem Camp-Tag höchstens eine aus dem Topf bereit, jeden vierten Tag ungefähr keine.
## Bevor etwas zum zweiten Mal kommt, war alles andere der Zone dran. Im Topf: ecken.gd, verborgen.gd, fern_*.gd, verstecke, stiefel, knochen.
## Wegdinge (wegdinge.gd) stehen nicht im Topf, von ihnen ist jeden Tag ein anderes Fünftel da.
## Immer da bleibt, was auf der Karte als Fragezeichen steht, was angefangen ist, und alles, solange noch jemand in der Nähe ist.

const LEER := 3              # auf so viele Sachen kommt ein leerer Tag
const NAH := 175.0           # wer so nah ist, sieht nichts verschwinden
const DING_TEIL := 5
const REIHE_TAGE := 3        # Stiefel (25) und Knochen (12): nach dem ersten Fund liegt der aus dieser Zone jeden dritten Tag da, sonst bekäme man sie nie zusammen

var main: Node
## Tests und Kontrollbilder sehen alles. Der Prüf-Spieler spielt wie ein echter
var frei: bool = preload("res://ereignisuhr.gd").pruefung()
var toepfe := {}             # Zone -> [Namen]
var heute_ := {}             # Zone -> [Tag, Welt, Name]
var halt := {}               # Name -> ist gerade aufgebaut


func tag() -> int:
	return int(main.draussen.klima.tage())


func topf(zone: int) -> Array:
	if not toepfe.has(zone):
		var l := ["versteck", "schwer", "stiefel"]
		for i in main.draussen.ecken.JE_ZONE:
			l.append("ecke%d" % ((zone - 1) * main.draussen.ecken.JE_ZONE + i))
		for o in main.draussen.verborgen.ORTE:
			if int(o[2]) == zone and float(o[3]) > 0.0 and not "verb" + o[4] in l and o[1] != "Stumpf":
				l.append("verb" + o[4])
		for m in main.funktionen.module:
			if str(m.get_script().resource_path).begins_with("res://fern_") and int(m.wild) == zone:
				l.append("fern_" + m.art)
		if zone in main.funktionen.knochen.ZONEN:
			l.append("knochen")
		l.sort()
		toepfe[zone] = l
	return toepfe[zone]


## Was liegt in dieser Zone an diesem Tag bereit? "" = nichts
func ziehen(zone: int, t: int, welt: int) -> String:
	var l := topf(zone).duplicate()
	for i in ceili(l.size() / float(LEER)):
		l.append("")
	var r := RandomNumberGenerator.new()
	r.seed = hash([welt, zone, floori(t / float(l.size()))])
	for i in range(l.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var x = l[i]
		l[i] = l[j]
		l[j] = x
	return l[posmod(t, l.size())]


func wahl(zone: int) -> String:
	var t := tag()
	var welt := int(main.prog.get("eck", {}).get("s", 0))
	var h: Array = heute_.get(zone, [])
	if h.is_empty() or h[0] != t or h[1] != welt:
		h = [t, welt, ziehen(zone, t, welt)]
		heute_[zone] = h
	return h[2]


## ort: wo es steht
func da(id: String, zone: int, ort: Vector3) -> bool:
	if frei or wahl(zone) == id:
		halt[id] = true
		return true
	if not halt.has(id):
		return false
	if main.players_node.get_children().any(func(p): return p.global_position.distance_to(ort) < NAH):
		return true
	halt.erase(id)
	return false


## waldklein.gd: gibt es die kleine Sache k heute? Aus dem Topf kommt nur eine je Zone, auch wenn es mehrere Plätze gibt
func klein(k: Vector2i, zone: int, was: String) -> bool:
	if frei or was == "zerhau":
		return true
	if was == "ding":
		return posmod(hash([k.x, k.y, tag()]), DING_TEIL) == 0
	if wahl(zone) != was and not (posmod(tag() + zone, REIHE_TAGE) == 0 and angefangen(was)):
		return false
	var l: Array = main.funktionen.waldplatz.liste(zone, was).keys()
	l.sort()
	return k == l[posmod(tag() * 7, l.size())]


func angefangen(was: String) -> bool:
	return was == "stiefel" and main.funktionen.stiefel.zahl() > 0 or was == "knochen" and not main.funktionen.knochen.da_zonen().is_empty()


func selbsttest() -> Array:
	var f := []
	var da_ := 0.0
	var vorher := 0
	for zone in range(1, main.MAX_ZONE + 1):
		var l := topf(zone)
		vorher += l.size()
		var runde: int = l.size() + ceili(l.size() / float(LEER))
		var kam := {}
		for t in runde:
			var w := ziehen(zone, t + runde * 3, 77)
			if w != "":
				kam[w] = int(kam.get(w, 0)) + 1
		if kam.size() != l.size() or kam.values().max() != 1:
			f.append("fundplan: Zone %d bringt nicht alles genau einmal %s" % [zone, kam])
		da_ += kam.size() / float(runde)
	var alt := [main.prog.get("stiefel214"), main.prog.get("klima"), frei]   # angefangen: Tilda bleibt, der Stiefel jeder Zone kommt spätestens jeden dritten Tag
	main.prog["stiefel214"] = [1]
	frei = false
	var l2: Array = main.funktionen.waldplatz.liste(2, "stiefel").keys()
	var tage := 0
	for t in 30:
		main.prog["klima"] = {"tage": t}
		tage += int(l2.any(func(k): return klein(k, 2, "stiefel")))
	if tage < 10 or tage > 16 or not main.funktionen.fern_tilda.wartet():
		f.append("fundplan: Tildas Stiefel in Zone 2 an %d von 30 Tagen (%d Plätze)" % [tage, l2.size()])
	main.prog["stiefel214"] = [main.funktionen.stiefel.ENDE]
	if main.funktionen.fern_tilda.wartet():
		f.append("fundplan: Tilda wartet noch am Ende")
	for i in 2:
		var k: String = ["stiefel214", "klima"][i]
		if alt[i] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = alt[i]
	frei = alt[2]
	print("FUNDPLAN früher %d Sachen auf einmal, jetzt im Schnitt %.1f" % [vorher, da_])
	if da_ > vorher / 5.0:
		f.append("fundplan: immer noch zu viel")
	return f
