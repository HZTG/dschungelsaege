extends RefCounted
## Runde 209 "Das habt ihr noch nie ausprobiert": drei Dinge aus offenen Zonen und fertigen Gebäuden, die es schon gibt und die diese Welt laut
## Spielstand noch nie gemacht hat. rueckkehr.gd zeigt sie nach einer langen Pause. Hier steht nur, was sich am Spielstand sicher ablesen lässt.
## Nie hinein: der seltene Mond mit Schlafmütze und was am Mega-Baum passiert. Das sollen alle selbst entdecken.

const LP := preload("res://lagerplan.gd")
const ZAHL := 3


## [Schlüssel, Bild, Titel, wo es ist, geht das jetzt?, schon gemacht?, Ort in der Welt (INF = steht noch nicht)]
static func alle(m: Node) -> Array:
	var p: Dictionary = m.prog
	var fk: Node = m.funktionen
	var z := int(m.unlocked_zone)
	var war := func(k: String) -> bool: return not p.get(k, {}).is_empty()
	var turm: Dictionary = p.get("bauwerk", {})
	var foto: Dictionary = p.get("fotowett", {})
	var mus: Array = fk.musikanten.orte().values()
	var mu := Vector3.INF if mus.is_empty() else Vector3(mus[0][0], 0, mus[0][1])
	var a := [
		["band", "mu_banjo", "Mit der Band spielen", "Vor der Bühne am Lagerfeuer leuchtet ein Platz. Stell dich drauf.", true, war.call("bandheld") or int(p.get("bandlieder", 0)) > 0, fk.bandheld.tafel.global_position if fk.bandheld.tafel else m.FIRE_POS],
		["stockbrot", "w_feuer", "Stockbrot rösten", "Setz dich abends zwischen die Sitzstämme am Lagerfeuer.", true, war.call("stammplatz"), m.FIRE_POS],
		["turm", "pc_ausguck", "Am Aussichtsturm bauen", "Er steht am Rand vom Camp. Bring Stämme zur Bautafel.", true, int(turm.get("stufe", 0)) > 0 or int(turm.get("holz", 0)) > 0, LP.ort("AussichtsTurm")],
		["haus", "st2_werkstatt", "Ein eigenes Haus bauen", "Dein Grundstück liegt im Viertel Wohnen. Lade Stämme am Holzstapel ab.", true, p.get("haus", {}).values().any(func(h): return int(h.get("st", 0)) > 0 or int(h.get("holz", 0)) > 0), LP.ort("Grundstueck%d" % maxi(0, m.haus.namen().find(fk.ich())))],
		["lieder", "mu_trommel", "Einem Musikanten zuhören", "In jeder Zone sitzt einer neben einem Weg. Folge der Musik.", not fk.musikanten.orte().is_empty(), war.call("lieder"), mu],
		["leute", "f_sprechen", "Jemandem im Wald helfen", "In jeder Zone wartet jemand neben einem Weg auf euch.", true, p.get("zq", {}).values().any(func(q): return int(q[0]) > 0), fk.zonenleute.ort(1).p],
		["bilder", "f_hoehle", "Eine Höhlenmalerei finden", "Sie sind auf den geheimen Lichtungen im Wald. Die erste liegt in Zone 2.", z >= 2, war.call("bilder"), m.geschichten.bild_pos(0)],
		["axtwurf", "wurfbeil", "Äxte auf die Scheibe werfen", "Der Festplatz liegt südöstlich vom Camp, am Rundweg.", z >= 2, war.call("axtwurf"), m.feste.wurf_pos()],
		["fotos", "ht_foto", "Ein Foto aufhängen", "Die Foto-Wand steht im Viertel Spaß & Feierabend.", m.baustellen.steht("fotowand"), war.call("fotowand"), LP.ort("FotoWand")],
		["angeln", "item_fisch", "Einen Fisch angeln", "Der Angelteich liegt im Viertel Spaß & Feierabend.", m.baustellen.steht("teich"), m.FISH_TABLE.any(func(f): return p.get("book", {}).has("item_" + str(f[0]))), LP.ort("teich")],
		["taverne", "pc_taverne", "Gäste in der Taverne bedienen", "Die Taverne steht im Viertel Spaß & Feierabend.", m.baustellen.steht("taverne"), fk.taverne.ruf() > 0, LP.ort("Taverne")],
		["duell", "st_saegebau", "Um die Wette sägen", "Der Duell-Platz liegt im Viertel Spaß & Feierabend.", m.baustellen.steht("duell"), war.call("duell"), LP.ort("DuellPlatz")],
		["museum", "item_fossil", "Einen Fund ins Museum bringen", "Das Museum steht im Viertel Spaß & Feierabend. Der Kurator freut sich.", m.baustellen.steht("museum"), not p.get("museum", {}).get("stuecke", []).is_empty() or not p.get("museum", {}).get("funde", []).is_empty(), LP.ort("Museum")],
		["sterne", "st_sternwarte", "Ein Sternbild nachzeichnen", "Das geht nachts an der Sternwarte im Camp.", m.baustellen.steht("sternwarte"), war.call("sternbilder"), LP.ort("Sternwarte")],
	]
	# Diese Orte kommen nacheinander (spassort.gd, neuort.gd). Es zählt nur, was schon wirklich dasteht
	for e in [
		["karaoke", "eck_froschchor", "Karaoke singen", "Am Lagerfeuer steht ein Mikrofon. Die Frösche geben Noten.", war.call("karaoke")],
		["bowling", "eck_kegel", "Fässer umkegeln", "Die Bowlingbahn ist im Viertel Spaß & Feierabend.", war.call("bowling")],
		["tauziehen", "zk_seil", "Tauziehen gegen die Affen", "Das dicke Tau liegt am Angelteich.", war.call("tauziehen")],
		["fotowett", "f_stern", "Beim Foto der Woche mitmachen", "Der Bilderrahmen hängt an einem Tor vom Camp.", not foto.get("ein", []).is_empty() or not foto.get("sieg", []).is_empty()],
		["flagge", "f_wappen", "Eine eigene Flagge malen", "Die Farben stehen am Fahnenmast im Camp.", war.call("flagge")],
		["kuerbisball", "zk_ball", "Fußball mit einem Kürbis spielen", "Der kleine Platz liegt neben dem Camp.", war.call("kuerbisball")],
		["witzbaum", "vb_stumpf", "Dem Witzbaum zuhören", "Er steht im Wald und trägt eine rote Fliege.", int(p.get("witz", {}).get("n", 0)) > 0],
		["ruhebank", "f_schnitzen", "Auf der Bank etwas schnitzen", "Die Ruhe-Bank steht am Angelteich.", not p.get("ruhe", {}).get("fig", []).is_empty()],
		["flasche", "kram_flaschenpost", "Eine Flaschenpost abschicken", "Im Wald fließt ein Bach bis zum Meer. Dort liegen leere Flaschen.", war.call("flasche")],
		["spiegelteich", "eck_wasserfall", "In den Spiegelteich schauen", "Er liegt versteckt im Wald.", war.call("teich168")],
		["drachen", "eck_ballonigel", "Einen Drachen steigen lassen", "Er hängt oben auf dem Aussichtsturm.", war.call("drachen")],
		["klangholz", "mu_floete", "Ein Instrument aus Holz bauen", "Die Klangwerkstatt steht im Camp.", war.call("klangholz")],
		["konzert", "mu_geige", "Ein großes Konzert geben", "Das Plakat hängt am Konzert-Bogen bei der Bühne.", not p.get("konzert", {}).get("s", {}).is_empty()],
		["bandtour", "mu_akkordeon", "Mit der Band auf Tour fahren", "Der bunte Bandwagen steht im Camp.", not p.get("bandtour", {}).get("n", {}).is_empty()],
		["bienen", "item_honig", "Honig ernten", "Moritz wartet auf der Bienenwiese beim Camp.", war.call("bienen")],
		["riesenkunst", "hammer", "Eine Riesen-Skulptur sägen", "Im Camp stehen drei große Sockel. Bring deine Säge mit.", war.call("riese")],
		["laden", "item_stuhl", "Etwas ins Schaufenster stellen", "Der kleine Laden steht im Viertel Handel.", war.call("laden")],
		["dackel", "kn_lupe", "Einen Fall lösen", "Inspektor Wurst sitzt vor seiner Detektei im Camp. Jeden Tag ist etwas anderes weg.", int(p.get("dackel", {}).get("n", 0)) > 0],
		["hochzeit", "torte", "Bei einer Hochzeit helfen", "Am Traubogen im Camp warten zwei auf Bananen, Blumen und Ringe.", int(p.get("hochzeit", {}).get("camp", {}).get("n", 0)) > 0 or not p.get("hochzeit", {}).get("paare", []).is_empty()],
		["quatschplatz", "f_sprechen", "Einen Affen vor Gericht stellen", "Der Quatschplatz steht im Camp neben dem Tor zur Expedition.", not p.get("quatsch", {}).get("ges", []).is_empty()],
		["waschhaus", "wb_haus", "Ronny den Waschbären anziehen", "Seine Bude steht am Westtor. Vorsicht mit den Taschen.", war.call("wasch")],
		["biber", "st_holzlager", "Den Bibern Holz bringen", "Die drei Biber wohnen gleich neben dem Camp.", war.call("biber")]]:
		var n: Node = fk.get(e[0])
		var da: bool = n.offen() and n.node != null and n.node.visible
		a.append([e[0], e[1], e[2], e[3], da, e[4], n.node.global_position if da else Vector3.INF])
	return a


## Schlüssel von höchstens drei Dingen. An einem Tag für alle dieselben, am nächsten Tag andere
static func wahl(m: Node) -> Array:
	var l := alle(m).filter(func(e): return e[4] and not e[5]).map(func(e): return e[0])
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s%s" % [Time.get_date_string_from_system(), m.prog.get("welt", {}).get("id", "")])
	for i in range(l.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var x = l[i]
		l[i] = l[j]
		l[j] = x
	return l.slice(0, ZAHL)
