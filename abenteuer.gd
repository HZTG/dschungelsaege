extends "res://zielmodul.gd"
## Runde 216: Abenteuer-Medaillen für alles, was seit Runde 214 dazugekommen ist. Eine Tabelle, der Host schaut alle paar Sekunden
## in den Spielstand (WO) und gibt höchstens eine auf einmal. Die Bilder hängen im Tagebuch unter "Erfolge".
## Daten: main.prog.abenteuer [ids]. Auf Steam zusammen mit main.ERFOLGE und lustig.LISTE höchstens 100 (plattform.gd).

## [Kürzel, Titel, was man tun muss, wo es im Spielstand steht, ab wann es zählt]
## Weg im Spielstand: "a/b" Eintrag, "*" der größte unter allen, "a=x" wenn dort genau x steht. Listen zählen ihre Länge.
const LISTE := [
	["ab_netz", "Hüpfspinne", "Springe zehn Mal hintereinander auf Selmas Netz.", "fern/netz/k", 10],
	["ab_domino", "Klack, klack, klack", "Bringt die Baum-Dominos zu Fall.", "fern/domino/t", 1],
	["ab_schafe", "Gute Nacht, Schafe", "Bringt alle Wolkenschafe in den Stall.", "fern/schafe/t", 1],
	["ab_kroko", "Zahnarzt", "Putzt Krokodil Knirsch die Zähne und zieht ihm den Splitter.", "fern/kroko/g", 1],
	["ab_schal", "Schal für eine Schlange", "Kuschelt mit Kordula, bis ihr Schal fertig ist.", "fern/schlange/k", 12],
	["ab_beutel", "Staubwolke", "Klopft Herrn Schnorchel den vollen Beutel aus.", "fern/ameisenbaer/b", 1],
	["ab_maschine", "Läuft wieder", "Bringt die Bananen-Maschine der Affen zum Laufen.", "fern/maschine/l", 1],
	["ab_kranich", "Papierflieger", "Faltet sieben Kraniche für die Leine.", "fern/kranich/n", 7],
	["ab_mammut", "Eis am Stiel", "Hackt Mammut Momo aus dem Eis.", "fern/momo/n", 18],
	["ab_pilz", "Gesundheit!", "Kitzelt Riesenpilz Hatschi, bis alle seine Lampen leuchten.", "fern/hatschi/n", 7],
	["ab_stiefel", "Barfuß war gestern", "Findet alles, was die Riesin Tilda verloren hat.", "stiefel214=99", 1],
	["ab_versteck", "Ich sehe dich", "Findet fünf Verstecke im Wald.", "versteck", 5],
	["ab_sternaffe", "Post vom Himmel", "Schleudert zehn Affen bis in den Weltraum.", "sternaffe/n", 10],
	["ab_urlaub", "Fünf Sterne", "Verwöhnt die Affen im Urlaub, bis sie eine Karte schreiben.", "affenurlaub/k", 1],
	["ab_pokal", "Trainer des Jahres", "Gewinnt mit dem Affen-Team einen Pokal.", "affenteam/p", 1],
	["ab_wummbo", "Bauchkrauler", "Krault Wummbo zehn Mal.", "wummbo/n", 10],
	["ab_emma", "Stammkunde", "Sammle auf Emmas Karte alle Stempel.", "emma/*", 9],
	["ab_rudi", "Rudis Geschichte", "Erlebt Rudis ganze Geschichte bis zum Schluss.", "rudi/v", 1],
	["ab_erfinder", "Puff, Peng, Pling", "Entdeckt fünf Wirkungen an der Erfinder-Maschine.", "erfinder/p", 5],
	["ab_pizza", "Pizzabäcker", "Backt zusammen zehn Pizzen.", "pizza/n", 10],
	["ab_eis", "Hirnfrost", "Probiere fünf Eissorten.", "eis/*", 5],
	["ab_chamaeleon", "Adlerauge", "Finde das Chamäleon drei Mal.", "chamaeleon/n/*", 3],
	["ab_floh", "Manege frei", "Schau dir drei Nummern im Flohzirkus an.", "flohzirkus/*", 3],
	["ab_hochzeit", "Ja!", "Feiert eine Hochzeit im Camp.", "hochzeit/paare", 1],
	["ab_dackel", "Meisterdetektiv", "Löst mit dem Dackel drei Fälle.", "dackel/n", 3],
	["ab_socken", "Wo Socken wohnen", "Finde so viele Socken, bis König Schorsch dir seinen Thron schenkt.", "stube/*/sk", 6],
	["ab_hoehle", "Kopfüber", "Hol dir den Baum aus der Kopfüber-Höhle.", "hoehle/wer/*", 1],
	["ab_konzert", "Inselrocker", "Spielt ein Konzert auf den Inseln.", "inselkonzert/n", 1],
	["ab_platten", "Goldene Ohren", "Sammle drei goldene Schallplatten.", "goldplatten/*", 3],
	["ab_kopf", "Dickschädel", "Erlebe den Riesenkopf-Tag.", "sondertag/art=kopf", 1],
	["ab_stumm", "Bitte leise", "Erlebe den Stummfilm-Tag.", "sondertag/art=stumm", 1],
	["ab_musical", "Alle singen mit", "Erlebe den Musical-Tag.", "sondertag/art=musical", 1],
	["ab_knorbert", "Baum gegen Mensch", "Lass dich von Knorbert fällen, bis er seine Prüfung schafft.", "fern/axtbaum/m", 1],
	["ab_zeit", "Ich war das nicht", "Benutze die falsche Zeitmaschine.", "fern/zeit/n", 1],
	["ab_karla", "Warme Füße", "Bringt Karla so viel Wolle, bis beide Riesensocken fertig sind.", "fern/karla/n", 16],
	["ab_knochen", "Klapperich", "Setzt das Riesenskelett ganz zusammen.", "knochen/n", 12],
	["ab_traum", "Bitte nicht wecken", "Lauf durch den Traum des Riesen bis zum Ende.", "traum/m", 1],
	["ab_otto", "Gesundheit, Ottokar!", "Kitzle Ottokar im Bergsee an der Nase.", "verb/otto", 1],
	["ab_frieda", "Nestwärme", "Heizt das Bibber-Ei, bis jemand schlüpft.", "riesenei/da", 1],
	["ab_himmel", "Für immer am Himmel", "Gewinnt das Spiel und schaut nachts nach oben.", "sterne", 1],
]
const WELT := preload("res://weltkopie.gd")
const TAKT := 4.0
const LOHN := 6.0             # x Holzwert, wie eine Quatsch-Medaille

var acc := 0.0


func hat(id: String) -> bool:
	return id in main.prog.get("abenteuer", [])


## Wie weit ist das? Fehlt etwas im Spielstand, ist es 0.
func wert(weg_: String) -> float:
	var ist := weg_.get_slice("=", 1) if "=" in weg_ else ""
	var d = main.prog
	var offen_: Array = Array(weg_.get_slice("=", 0).split("/"))
	return _tief(d, offen_, ist)


func _tief(d, rest: Array, ist: String) -> float:
	if rest.is_empty():
		if ist != "":
			return float((d as Array).any(func(x): return str(int(x)) == ist)) if d is Array else float(str(d) == ist)
		if d is Array or d is Dictionary:
			return float(d.size())
		return float(d) if d is int or d is float or d is bool else 0.0
	if not d is Dictionary:
		return 0.0
	var mehr := rest.slice(1)
	if rest[0] == "*":
		return d.values().reduce(func(m, x): return maxf(m, _tief(x, mehr, ist)), 0.0)
	return _tief(d[rest[0]], mehr, ist) if d.has(rest[0]) else 0.0


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or headless or not multiplayer.is_server():
		return
	acc += delta
	if acc >= TAKT:
		acc = 0.0
		schauen()


## Host: eine nach der anderen, sonst kommen bei alten Spielständen zwanzig Meldungen auf einmal
func schauen() -> void:
	for e in LISTE:
		if not hat(e[0]) and wert(e[3]) >= e[4]:
			geben(e)
			return


func geben(e: Array) -> void:
	main.prog["abenteuer"] = main.prog.get("abenteuer", []) + [e[0]]
	var g: float = main.zone_value(main.unlocked_zone) * LOHN * main.lohn_mult()
	main.money += g
	main._send_team(0, "ABENTEUER-MEDAILLE: %s!  +%s Geld" % [e[1], main.fmt(g)])
	fk.momente.merken(str(e[1]), 0.3)


## Tagebuch, Seite "Erfolge"
func inhalt(ob: Control) -> void:
	var g: Node = main.guistil
	var da: Array = main.prog.get("abenteuer", [])
	g.leiste(ob, tr("Abenteuer-Medaillen  %d / %d") % [da.size(), LISTE.size()])
	var r: GridContainer = g.raster(ob, 3)
	for nur in [true, false]:
		for e in LISTE:
			if (e[0] in da) != nur:
				continue
			var stand_ := "" if nur or e[4] < 2 else "  (%d / %d)" % [mini(int(wert(e[3])), e[4]), e[4]]
			var k: PanelContainer = g.kachel(r, "", g.GOLD, ("✓ " if nur else "") + tr(e[1]), tr(e[2]) + stand_, [], "card_max" if nur else "card_off")
			k.custom_minimum_size.x = 270


func selbsttest() -> Array:
	var f := []
	var alt: Dictionary = main.prog
	var geld: float = main.money
	for e in LISTE:   # jede Medaille: vorher nicht, danach genau einmal
		main.prog = {"momente": []}
		if wert(e[3]) != 0.0:
			f.append("abenteuer %s zählt ohne Stand" % e[0])
		_setze(e[3], e[4] - 1)
		if e[4] > 1:
			schauen()
			if hat(e[0]):
				f.append("abenteuer %s zu früh" % e[0])
		_setze(e[3], e[4])
		f.append_array(WELT.falsch(main.prog, WELT.FORM))
		schauen()
		schauen()
		if main.prog.get("abenteuer", []) != [e[0]]:
			f.append("abenteuer %s: %s" % [e[0], main.prog.get("abenteuer", [])])
	var kasten := VBoxContainer.new()
	inhalt(kasten)
	if kasten.get_child_count() < 2:
		f.append("abenteuer: Tagebuch-Seite leer")
	kasten.free()
	main.prog = alt
	main.money = geld
	return f


## Prüfen: baut im Spielstand genau das, was die Tabelle lesen will
func _setze(weg_: String, n: int) -> void:
	var ist := weg_.get_slice("=", 1) if "=" in weg_ else ""
	var teile := weg_.get_slice("=", 0).split("/")
	var ganz: String = "/".join(teile).replace("*", "Ada")
	var x: Variant = n
	if ist != "":
		x = [int(ist)] if ist.is_valid_int() else ist
	elif ganz in ["hochzeit/paare"]:
		x = range(n).map(func(_i): return {"a": "Ada", "b": "Bo", "tag": 1, "fest": 0})
	elif ganz in ["eis/Ada", "goldplatten/Ada"]:
		x = range(n).map(func(i): return "s%d" % i)
	elif ganz == "flohzirkus/Ada":
		x = range(n)
	elif ganz == "erfinder/p":
		x = {}
		for i in n:
			x["w%d" % i] = "Ada"
	elif ganz == "versteck":
		x = {}
		for i in n:
			x["%d,1" % i] = 3
	var d: Dictionary = main.prog
	var wege := ganz.split("/")
	for i in wege.size() - 1:
		d = d.get_or_add(wege[i], {})
	d[wege[-1]] = x
