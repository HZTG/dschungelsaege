extends "res://alle_zweit.gd"
## Prüfung zu zweit: --host --port=7000 --dorfzwei startet selbst zwei Gäste. Lina ist von Anfang an da, Ole kommt mitten im Geschehen dazu.
## Dorf, Kullers Turm, Rätsel aus dem Radio, Besuch im Camp und Entdecker-Wand: Beide sehen alles, drücken wirklich [E], und nichts gibt es doppelt.
## Gelaufen wird mit echter Bewegung: in alle drei Häuser hinein und hinaus, und einmal selbst den Turm hinunter (DORFZWEI ...).

const LINA := ["laufen", "suppe", "trommeln", "masken", "kuller", "rutschen", "hin1", "zug1", "hin2", "zug2", "radio", "ei", "enten", "besuch", "heimweg", "wand"]
const OLE := ["da", "fangen", "hin1", "zug1", "hin2", "zug2", "uhr", "besuch", "weg", "wand"]
const HALT := 25.0             # so alt darf das Fangen werden, bis Ole da ist

var fk: Node
var tag := 0.5                 # Host: die Uhr steht
var getan := {}                # Host: Gast -> letzter fertiger Schritt
var werte := {}                # Host: Gast -> {was: Wert}
var warten_auf_ole := false
var hoch := {}                 # Host: so hoch war ein Gast schon


func _init() -> void:
	lauf = "dorfzwei"


func _process(_delta: float) -> void:
	if fk == null or not multiplayer.is_server():
		return
	main.day_time = tag
	for p in main.players_node.get_children():
		hoch[p.peer_id] = maxf(hoch.get(p.peer_id, 0.0), p.global_position.y)
	var dorf: Node = fk.inseldorf
	if warten_auf_ole and (dorf.s.fang.is_empty() or dorf._fang_t() > HALT):
		dorf.s.fang = {"n": 1, "w": 0.0, "ri": 1, "v": 5.6}
		dorf._senden()


@rpc("any_peer", "reliable")
func fertig_mit(s: String) -> void:
	getan[multiplayer.get_remote_sender_id()] = s


@rpc("any_peer", "reliable")
func wert(was: String, w: Variant) -> void:
	werte.get_or_add(multiplayer.get_remote_sender_id(), {})[was] = w


## Ab hier geht alles auf, auch ohne Bild
func _bereit() -> void:
	fk = main.funktionen
	fk.orte_alle = true
	main.cfg.tut = 99
	for m in [fk.inseldorf, fk.campbesuch, fk.radiospur, fk.zonenleute, main.draussen.spaet]:
		m.headless = false
	main.local_player.set_meta("reel", true)   # ohne Fenster ist die Maus nie gefangen
	if not main.local_player.first_person:
		main.local_player.toggle_view()


func _setzen(p: Vector3) -> void:
	main.local_player.global_position = p
	main.local_player.velocity = Vector3.ZERO
	await _warte(0.3)


# ---------------------------------------------------------------- Laufen und drücken

## Mit echter Bewegung hinlaufen, wie mit der Taste. false = hängen geblieben
func _lauf_zu(p: Vector3, sek := 5.0) -> bool:
	var lp: Node3D = main.local_player
	while sek > 0.0 and main._flat(p - lp.global_position).length() > 0.4:
		var d: Vector3 = p - lp.global_position
		lp.yaw = atan2(-d.x, -d.z)
		Input.action_press("move_forward")
		await get_tree().physics_frame
		sek -= get_physics_process_delta_time()
	Input.action_release("move_forward")
	return sek > 0.0


## Von der Dorfmitte die Treppe hoch, durch die Tür, drinnen gegen die Wand und wieder hinaus
func _ins_haus(h: String, drin: Vector3, wand: Vector3) -> void:
	var dorf: Node = fk.inseldorf
	var hin := func(l: Vector3) -> Vector3: return dorf.welt(dorf.haus(h, l))
	await _setzen(hin.call(Vector3(0, 0.2, -7.0)))
	var gut: bool = await _lauf_zu(hin.call(Vector3(0, 0, -4.9)))
	gut = gut and await _lauf_zu(hin.call(Vector3(0, 0, -2.2)))
	gut = gut and await _lauf_zu(hin.call(drin))
	var lp: Node3D = main.local_player
	_pruef(gut and absf(lp.global_position.y - dorf.mitte().y - dorf.BODEN) < 0.25, "Haus %s: hinein, steht auf %.2f m %s" % [h, lp.global_position.y - dorf.mitte().y, dorf.insel.to_local(lp.global_position)])
	await _lauf_zu(hin.call(wand), 1.2)
	var weit: float = main._flat(lp.global_position).distance_to(main._flat(hin.call(Vector3.ZERO)))
	_pruef(weit < 3.6, "Haus %s: die Wand hält (%.1f m von der Mitte)" % [h, weit])
	gut = await _lauf_zu(hin.call(drin))
	gut = gut and await _lauf_zu(hin.call(Vector3(0, 0, -2.2)))
	gut = gut and await _lauf_zu(hin.call(Vector3(0, 0, -6.5)))
	await _warte(0.3)
	_pruef(gut and lp.global_position.y - dorf.mitte().y < 0.3, "Haus %s: wieder hinaus %s" % [h, dorf.insel.to_local(lp.global_position)])


func _alle_haeuser() -> void:
	await _setzen(fk.inseldorf.welt(Vector3(0, 0.3, -5)))
	await _bis("das Dorf steht", func(): return fk.inseldorf.insel != null and fk.inseldorf.innen != null)
	await _ins_haus("s", Vector3(0.9, 0, -1.2), Vector3(5.5, 0, -1.2))
	await _ins_haus("t", Vector3(0, 0, -1.0), Vector3(6.0, 0, -1.0))
	await _ins_haus("m", Vector3(0.6, 0, 0.4), Vector3(6.0, 0, 0.4))


## Hinstellen, hinschauen, [E]. soll steht im Ziel, das gerade angezeigt wird
func _druecke(stand: Vector3, ziel: Vector3, soll: String, melden := true) -> bool:
	var lp: Node3D = main.local_player
	main.open_overlay("")
	await _setzen(stand)
	for i in 8:
		for j in 4:
			var d: Vector3 = ziel - lp.blick().origin
			lp.yaw = atan2(-d.x, -d.z)
			lp.pitch = atan2(d.y, Vector2(d.x, d.z).length())
			await get_tree().physics_frame
		main.interact.suche()
		if soll in str(main.interact.ziel):
			break
		await _warte(0.25)
	var gut: bool = soll in str(main.interact.ziel)
	if melden or not gut:
		_pruef(gut, "[E] %s: %s %s" % [soll, main.interact.ziel, main.interact.hinweis()])
	if gut:
		main._interact()
	return gut


func _im_haus(h: String, l: Vector3) -> Vector3:
	return fk.inseldorf.welt(fk.inseldorf.haus(h, l + Vector3(0, fk.inseldorf.BODEN + 0.05, 0)))


func _punkt(h: String, l: Vector3) -> Vector3:
	return fk.inseldorf.welt(fk.inseldorf.haus(h, l))


# ---------------------------------------------------------------- Host

## Der Gast macht einen Schritt, der Host wartet darauf
func _dann(gast: int, s: String, t := 60.0) -> void:
	weiter.rpc_id(gast, s)
	await _bis("Schritt " + s, func(): return getan.get(gast, "") == s, t)


func _einmal(was: String, geld: float, mal: float) -> void:
	var soll: float = fk.preis(mal)
	_pruef(absf(main.money - geld - soll) < soll * 0.02 + 0.01, "%s: genau einmal Geld (%.1f, soll %.1f)" % [was, main.money - geld, soll])


func _host() -> void:
	_bereit()
	main.unlocked_zone = 16
	main.prog["inseln"] = true
	main.prog.get_or_add("museum", {})["funde"] = fk.museum.FUNDE.keys()  # sonst gibt ein zufälliger Fund mitten in der Prüfung auch Geld
	for e in [["dorf199", {}], ["besuch", {}], ["spur", {}]]:
		main.prog[e[0]] = e[1]
	main.prog["spaet"] = {"kuller": [0, 1, 2], "e": {"8": 1, "11": 1, "12": 1}}
	var zq: Dictionary = main.prog.get_or_add("zq", {})
	for z in range(1, 14):
		zq[str(z)] = [1, 0, 0]
	main.prog.get_or_add("spass169", {"da": [], "t": 0.0}).da.append("entdeckerwand")
	fk.campbesuch.pause = 9999.0
	fk.radiospur.such_ms = 1 << 60   # er sucht sich hier nichts selbst aus
	await _alle_haeuser()
	var dorf: Node = fk.inseldorf
	var lina: int = await _dazu("a", "Lina", 1)
	if lina == 0:
		return
	# Dorf
	await _setzen(_im_haus("s", Vector3(0, 0, -1.4)))
	await _dann(lina, "laufen", 90.0)
	_pruef(hoch[lina] > dorf.mitte().y + 0.6, "Host sieht Lina im Haus oben, %.2f m" % hoch[lina])
	await _dann(lina, "suppe")
	_pruef(dorf.s.suppe == "" and dorf.s.topf.is_empty() and dorf.daten().suppe == ["03"], "eine Suppe an der Tafel %s" % [dorf.daten()])
	await _setzen(_im_haus("t", Vector3(0, 0, -1.4)))
	var geld: float = main.money
	await _dann(lina, "trommeln", 90.0)
	_pruef("trommel" in dorf.daten().get("gift", []), "Lina hat gewonnen")
	_einmal("Trommeln", geld, dorf.LOHN)
	dorf._geschenk("trommel", "%s")
	_einmal("Trommeln noch einmal", geld, dorf.LOHN)
	await _setzen(_im_haus("m", Vector3(0, 0, -1.0)))
	await _druecke(_im_haus("m", Vector3(-1.2, 0, 0.7)), _punkt("m", dorf._haken(1)), "\"maske\", 1")
	await _dann(lina, "masken")
	_pruef(int(dorf.s.masken.get(1, -1)) == 1 and int(dorf.s.masken.get(lina, -1)) == 2, "jeder hat seine Maske %s" % [dorf.s.masken])
	_pruef(dorf.innen and not dorf.teile.ma2.visible and dorf.teile.hk2.visible and not dorf.teile.hk3.visible, "nur leere Haken haben einen Knopf")
	# Ole kommt mitten hinein: Masken auf, eine Zutat im Topf, Pepe rennt
	dorf.s.topf = [1]
	tag = 0.33
	warten_auf_ole = true
	var ole: int = await _dazu("b", "Ole", 2)
	if ole == 0:
		return
	await _dann(ole, "da")
	warten_auf_ole = false
	var o: Vector3 = werte.get(ole, {}).get("pepe", Vector3.INF)
	_pruef(o.distance_to(dorf.fang_ort(dorf._fang_t())) < 8.0, "Pepe rennt bei beiden am selben Ort (%.1f m)" % o.distance_to(dorf.fang_ort(dorf._fang_t())))
	geld = main.money
	await _dann(ole, "fangen")
	_pruef("fang" in dorf.daten().get("gift", []) and dorf.s.fang.is_empty(), "Ole hat Pepe gefangen %s" % [dorf.s.fang])
	_einmal("Fangen", geld, dorf.LOHN)
	# Kullers Turm: es fehlt nur noch Weg 4
	tag = 0.5
	var ku: Node = main.draussen.spaet.dinge[111]
	await _setzen(ku.welt(ku.P(-30.0, 11.0, 0.3)))
	_platz_im_wald()
	geld = main.money
	ku.hebel = [1, 0]
	await _dann(lina, "kuller", 120.0)
	_pruef(ku.gesehen().map(func(x): return int(x)) == [0, 1, 2, 3], "alle vier Wege %s" % [ku.gesehen()])
	_einmal("Kuller", geld, ku.LOHN)
	hoch[lina] = 0.0
	await _dann(lina, "rutschen", 60.0)
	_pruef(hoch[lina] > ku.OBEN - 1.0, "Host sieht Lina oben auf dem Turm (%.1f m)" % hoch[lina])
	# Beide drücken im selben Moment: 1 = Lina will rutschen und Ole schickt Kuller los, 2 = beide wollen rutschen
	for nr in [1, 2]:
		for was in ["hin", "zug"]:
			for p in [lina, ole]:
				weiter.rpc_id(p, "%s%d" % [was, nr])
			await _bis("beide: %s%d" % [was, nr], func(): return [lina, ole].all(func(p): return getan.get(p, "") == "%s%d" % [was, nr]), 60.0)
		var sieht: Array = [lina, ole].map(func(p): return werte.get(p, {}).get("zug%d" % nr, []))
		var faehrt: int = sieht.filter(func(e): return e.size() == 3 and e[2]).size()
		_pruef((ku.t >= 0.0) != (ku.besetzt > 0.0) and faehrt == int(ku.besetzt > 0.0), "Druck %d zugleich: nur einer ist auf der Bahn, Kuller %.1f, belegt %.1f, es rutschen %d" % [nr, ku.t, ku.besetzt, faehrt])
		_pruef(sieht.all(func(e): return e.size() == 3 and e[0] == (ku.t >= 0.0) and e[1] == (ku.besetzt > 0.0)), "Druck %d zugleich: beide Gäste sehen dasselbe %s" % [nr, sieht])
		await _bis("Bahn wieder frei", func(): return ku.t < 0.0 and ku.besetzt <= 0.0, 60.0)
	# Radio Wald
	var sp: Node = fk.radiospur
	for i in 8:
		if sp.akt().is_empty():
			sp._neu(4)
	_pruef(not sp.akt().is_empty() and int(sp.akt().h) == 0, "Rätsel ausgesucht %s" % [sp.akt()])
	await _bis("Radio steht", func(): return fk.waldradio.node.visible)
	await _setzen(fk.waldradio.node.to_global(Vector3(0, 0.2, -5.0)))
	await _dann(lina, "radio")
	_pruef(int(sp.akt().h) == 1 and sp.GESCHICHTEN[4][2] in fk.waldradio.zeilen, "Radio lief einmal %s" % [sp.akt()])
	geld = main.money
	await _dann(lina, "ei")
	_pruef(sp.akt().is_empty() and sp.st().da.has("4"), "Das Ei ist geschlüpft")
	_einmal("Ei", geld, sp.LOHN)
	for e in [[3, lina, "enten"], [5, ole, "uhr"]]:
		for i in 8:  # findet er keinen Platz, versucht er es im Spiel später noch einmal
			if sp.akt().is_empty():
				sp._neu(e[0])
		_pruef(int(sp.akt().get("n", -1)) == e[0], "Rätsel %d" % e[0])
		sp.gehoert()
		geld = main.money
		await _dann(e[1], e[2])
		_pruef(sp.akt().is_empty() and sp.st().da.has(str(e[0])), "Rätsel %d gelöst" % e[0])
		_einmal("Rätsel %d" % e[0], geld, sp.LOHN)
	# Besuch
	var cb: Node = fk.campbesuch
	cb.kommt(6)
	var g: Dictionary = cb.gaeste[0]
	g.p = cb.vor(cb.LEUTE[6][0])
	g.ph = 1
	g.t = 9999.0
	await _setzen(g.p + Vector3(3.0, 0.3, 0))
	for p in [lina, ole]:
		var hat := int(main.inv.get(p, {}).get("fisch", 0))
		await _dann(p, "besuch")
		await _warte(0.5)
		_pruef(int(main.inv.get(p, {}).get("fisch", 0)) == hat + 1, "Mitbringsel genau einmal für %s" % main._pname(p))
	await _dann(lina, "heimweg")
	_pruef(cb.gaeste.is_empty(), "wer daheim gebraucht wird, geht aus dem Camp")
	await _dann(ole, "weg")
	# Wand
	for p in [lina, ole]:
		await _dann(p, "wand")
		_pruef(str(werte.get(p, {}).get("wand", "")) == _wand(), "%s sieht dieselbe Wand" % main._pname(p))
	for p in [lina, ole]:
		weiter.rpc_id(p, "ende")
	await _bis("beide Gäste fertig", func(): return fertig == 2, 40.0)


## Kullers Turm und die Funde aus dem Radio halten Abstand zu geheimen Orten, Musikern und Häusern der Band
func _platz_im_wald() -> void:
	var sp: Node = main.draussen.spaet
	var mitte: Vector3 = sp.ort(111).p
	var r: float = sp.DINGE[111][2]
	var eng: Array = main.draussen.ecken.kreise().filter(func(k): return main._flat(k[0]).distance_to(mitte) < r + float(k[1]))
	_pruef(eng.is_empty(), "um Kullers Turm ist kein geheimer Ort im Weg %s" % [eng])
	main.prog.get_or_add("bandsuche", {}).get_or_add("o", {})["4"] = [mitte.x + r + 9.0, mitte.z, 0.0]
	_pruef(fk.radiospur._besetzt(mitte + Vector3(r + 12.5, 0, 0), 2.0) and not fk.radiospur._besetzt(mitte + Vector3(r + 16.0, 0, 0), 2.0), "neben einem Haus der Band ist kein Platz für einen Fund")
	main.prog.bandsuche.o.erase("4")


func _wand() -> String:
	return str(range(3).map(func(f): return fk.entdeckerwand.liste(f).filter(func(e): return e[4]).map(func(e): return e[0])))


# ---------------------------------------------------------------- Gäste

func _gast() -> void:
	multiplayer.server_disconnected.connect(get_tree().quit)
	_bereit()
	var zuletzt := ""
	var t := 0.0
	while schritt != "ende" and t < 600.0:
		if schritt == zuletzt:
			await _warte(0.1)
			t += 0.1
			continue
		zuletzt = schritt
		t = 0.0
		await call("_g_" + schritt)
		fertig_mit.rpc_id(1, zuletzt)
	_pruef(schritt == "ende" and zuletzt == (LINA if rolle == 1 else OLE)[-1], "alles gemacht")


func _g_laufen() -> void:
	await _alle_haeuser()


func _g_suppe() -> void:
	var dorf: Node = fk.inseldorf
	var hier := _im_haus("s", Vector3(-1.1, 0, -0.9))
	await _druecke(hier, _punkt("s", dorf._korb(0)), "\"korb\", 0")
	await _bis("eine Zutat im Topf", func(): return dorf.s.topf == [0])
	await _druecke(hier, _punkt("s", dorf._korb(3)), "\"korb\", 3")
	await _bis("Suppe fertig", func(): return dorf.s.suppe == "03")
	await _druecke(_im_haus("s", Vector3(0, 0, -1.2)), _punkt("s", Vector3(0, 1.6, 0.9)), "\"suppe\", 0")
	await _bis("Topf wieder leer, an der Tafel steht sie", func(): return dorf.s.suppe == "" and main.prog.dorf199.get("suppe", []) == ["03"])


func _g_trommeln() -> void:
	var dorf: Node = fk.inseldorf
	await _setzen(_im_haus("t", Vector3(0, 0, -0.9)))
	await _bis("Beni steht an den Trommeln", func(): return dorf.leute.Beni.get("st", "") == "trommeln")
	await _druecke(_im_haus("t", Vector3(0, 0, -0.9)), dorf.leute.Beni.n.global_position + Vector3(0, 1.0, 0), "\"leute\", 1")
	for r in 3:
		await _bis("Beni spielt %d Töne vor" % (3 + r), func(): return not dorf.s.echo.is_empty() and int(dorf.s.echo.r) == r and dorf.vor.size() == 3 + r)
		await _warte(maxf(0.0, (dorf.vor_ms - Time.get_ticks_msec()) / 1000.0) + 0.8 + dorf.NOTE_S * dorf.vor.size() + 0.3)   # erst zuhören
		for i in dorf.s.echo.get("f", []).duplicate():
			var x: Vector3 = dorf._trommel(int(i))
			await _druecke(_im_haus("t", Vector3(x.x * 0.8, 0, -0.9)), _punkt("t", x + Vector3(0, 0.8, 0)), "\"schlag\", %d" % int(i), false)
			await _warte(0.15)
	await _bis("gewonnen, und Beni hört auf", func(): return dorf.s.echo.is_empty() and "trommel" in main.prog.dorf199.get("gift", []))


func _g_masken() -> void:
	var dorf: Node = fk.inseldorf
	var ich: int = main._my_id()
	await _bis("Maske vom Gastgeber auf seinem Kopf", func(): return int(dorf.s.masken.get(1, -1)) == 1 and main._player(1).has_meta("maske199") and not dorf.teile.ma1.visible)
	await _druecke(_im_haus("m", Vector3(-0.4, 0, 0.7)), _punkt("m", dorf._haken(2)), "\"maske\", 2")
	await _bis("Maske auf dem eigenen Kopf", func(): return int(dorf.s.masken.get(ich, -1)) == 2 and main.local_player.has_meta("maske199"))
	await _druecke(_im_haus("m", Vector3(-0.4, 0, 0.7)), _punkt("m", dorf._haken(2)), "\"haken\", 2")
	await _bis("Maske hängt wieder", func(): return not dorf.s.masken.has(ich) and dorf.teile.ma2.visible)
	await _druecke(_im_haus("m", Vector3(-0.4, 0, 0.7)), _punkt("m", dorf._haken(2)), "\"maske\", 2")
	await _bis("Maske wieder auf", func(): return int(dorf.s.masken.get(ich, -1)) == 2)
	dorf.req.rpc_id(1, "maske", 1)   # die hat schon der Gastgeber
	await _warte(1.0)
	_pruef(int(dorf.s.masken.get(ich, -1)) == 2 and int(dorf.s.masken.get(1, -1)) == 1, "eine Maske kann nur einer tragen")


## Ole: was lief schon, bevor er kam?
func _g_da() -> void:
	var dorf: Node = fk.inseldorf
	await _setzen(_im_haus("m", Vector3(0, 0, -1.0)))
	await _bis("das Dorf steht", func(): return dorf.insel != null and dorf.innen != null)
	_pruef(dorf.s.masken.size() == 2 and not dorf.teile.ma1.visible and not dorf.teile.ma2.visible and dorf.teile.ma3.visible, "zwei Haken sind leer %s" % [dorf.s.masken])
	await _bis("beide Masken sitzen auf Köpfen", func(): return main.players_node.get_children().filter(func(p): return p.has_meta("maske199")).size() == 2)
	_pruef(dorf.s.topf == [1], "eine Zutat im Topf %s" % [dorf.s.topf])
	_pruef(main.prog.dorf199.get("gift", []) == ["trommel"] and main.prog.dorf199.get("suppe", []) == ["03"], "was das Team schon hat %s" % [main.prog.dorf199])
	await _bis("Pepe rennt", func(): return not dorf.s.fang.is_empty() and int(dorf.s.fang.n) == 1)
	wert.rpc_id(1, "pepe", dorf.fang_ort(dorf._fang_t()))
	_pruef(main.prog.get("spaet", {}).get("kuller", []).size() == 3, "drei von vier Wegen auf Kullers Tafel")


func _g_fangen() -> void:
	var dorf: Node = fk.inseldorf
	var t := 20.0
	while t > 0.0 and not "fang" in main.prog.dorf199.get("gift", []):
		if dorf.s.fang.is_empty():
			break
		main.local_player.global_position = dorf.welt(dorf.fang_ort(dorf._fang_t())) + Vector3(0, 0.2, 0)
		await get_tree().process_frame
		t -= get_process_delta_time()
	await _bis("Pepe ist gefangen", func(): return "fang" in main.prog.dorf199.get("gift", []))


func _kuller() -> Node:
	return main.draussen.spaet.dinge[111]


func _g_kuller() -> void:
	var ku := _kuller()
	await _setzen(ku.welt(ku.P(ku.PULT[0], ku.PULT[1] + 2.2, 0.3)))
	await _bis("Kullers Turm steht", func(): return ku.node != null)
	await _bis("die Hebel stehen wie beim Gastgeber", func(): return ku.hebel == [1, 0])
	await _druecke(ku.welt(ku.P(ku.PULT[0], ku.PULT[1] + 2.2, 0.3)), ku.teile.hebel[1].global_position + Vector3(0, 0.3, 0), "\"hebel\", 1")
	await _bis("unterer Hebel umgelegt", func(): return ku.hebel == [1, 1])
	await _druecke(ku.welt(ku.P(ku.HAUS_W, ku.PULT[1] + 2.4, 0.3)), ku.welt(ku.P(ku.HAUS_W, ku.PULT[1], 0.6)), "\"los\"")
	await _bis("Kuller rollt oben los", func(): return ku.t > ku.LOS and ku.teile.kugel.visible, 20.0)
	await _bis("Kuller ist unten", func(): return ku.ende_da, 60.0)
	await _bis("Tafel voll, goldener Helm", func(): return ku.alles() and ku.teile.helm.visible)
	await _bis("Kuller wartet wieder", func(): return ku.t < 0.0, 20.0)


func _g_hin1() -> void:
	var ku := _kuller()
	await _setzen(ku.welt(ku.P(0, ku.KORB_R + 2.2, 0.3) if rolle == 1 else ku.P(ku.HAUS_W, ku.PULT[1] + 2.4, 0.3)))
	await _bis("Bahn ist auch hier frei", func(): return ku.node != null and ku.t < 0.0 and ku.besetzt <= 0.0)
	await _warte(0.5)  # der Gastgeber muss mich dort sehen


func _g_hin2() -> void:
	var ku := _kuller()
	await _setzen(ku.welt(ku.P(0, ku.KORB_R + 2.2 + rolle * 0.6, 0.3)))
	await _bis("Bahn ist auch hier frei", func(): return ku.t < 0.0 and ku.besetzt <= 0.0)
	await _warte(0.5)


func _g_zug1() -> void:
	await _zugleich(["selbst", 0] if rolle == 1 else ["los", 0])


func _g_zug2() -> void:
	await _zugleich(["selbst", 0])


## Direkt an den Gastgeber, ohne die eigene Sperre: so kommen sicher beide Wünsche bei ihm an
func _zugleich(k: Array) -> void:
	var ku := _kuller()
	ku.sp.req.rpc_id(1, ku.z, k[0], k[1])
	await _warte(2.0)
	wert.rpc_id(1, schritt, [ku.t >= 0.0, ku.besetzt > 0.0, main.local_player.ride_t >= 0.0])


func _g_rutschen() -> void:
	var ku := _kuller()
	var lp: Node3D = main.local_player
	if not await _druecke(ku.welt(ku.P(0, ku.KORB_R + 2.2, 0.3)), ku.welt(ku.P(0, ku.KORB_R, 0.5)), "\"selbst\""):
		return
	await _bis("der Gastgeber lässt mich rutschen", func(): return lp.ride_t >= 0.0 and ku.besetzt > 0.0, 5.0)
	var oben := 0.0
	var korb := 0.0
	var t := 0.0
	var sprung := 0.0
	var alt: Vector3 = lp.global_position
	while lp.ride_t >= 0.0 and t < 60.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		oben = maxf(oben, lp.global_position.y)
		korb = maxf(korb, ku.teile.korb.position.y)
		sprung = maxf(sprung, alt.distance_to(lp.global_position))
		alt = lp.global_position
	_pruef(oben > ku.OBEN - 1.0 and korb > ku.OBEN - 2.0, "oben auf dem Turm %.1f m, der Korb fährt mit bis %.1f m" % [oben, korb])
	_pruef(absf(t - ku._selbst_zeit()) < 2.0 and sprung < 1.0, "die ganze Rutsche in %.1f s, größter Sprung %.2f m" % [t, sprung])
	await _warte(1.0)
	var o: Vector3 = ku.node.to_local(lp.global_position)
	_pruef(lp.is_on_floor() and o.y < 0.6, "steht unten auf dem Boden %s" % o)
	var raus := Vector3(o.x, 0, o.z).normalized()
	_pruef(await _lauf_zu(ku.welt(raus * (Vector2(o.x, o.z).length() + 3.0)), 3.0), "und läuft weiter")


func _g_radio() -> void:
	await _bis("Radio steht", func(): return fk.waldradio.node.visible)
	await _setzen(fk.waldradio.node.to_global(Vector3(0, 0.2, -3.0)))
	_pruef(fk.radiospur.gebaut.is_empty(), "vor dem Rätsel steht noch nichts")
	fk.waldradio.req_hoeren.rpc_id(1)
	await _bis("das Rätsel kommt im Radio", func(): return fk.radiospur.GESCHICHTEN[4][2] in fk.waldradio.zeilen and int(fk.radiospur.akt().get("h", 0)) == 1)


func _zum_raetsel(i: int) -> Vector3:
	var sp: Node = fk.radiospur
	var o: Vector3 = sp._p(sp.akt().o)
	await _setzen(o + Vector3(0, 0.3, 2.4))
	await _bis("Rätsel %d ist aufgebaut" % i, func(): return sp.gebaut.has(i))
	return o


func _g_ei() -> void:
	var sp: Node = fk.radiospur
	var o: Vector3 = await _zum_raetsel(4)
	var vor: Vector3 = o + main._flat(main.CENTER - o).normalized() * 2.4 + Vector3(0, 0.3, 0)
	for i in 4:
		await _druecke(vor, o + Vector3(0, 0.9, 0), "\"tun\", 4", i == 0)
		await _warte(1.1)
	await _bis("Trudes Kind ist da und bleibt", func(): return sp.st().get("da", {}).has("4") and sp.gebaut.has(4) and sp.gebaut[4].fertig)


func _g_enten() -> void:
	var sp: Node = fk.radiospur
	var o: Vector3 = await _zum_raetsel(3)
	for k in 3:
		var q: Vector3 = sp._p(sp.akt().q[k])
		await _druecke(q + main._flat(main.CENTER - q).normalized() * 2.0 + Vector3(0, 0.3, 0), q + Vector3(0, 0.4, 0), "\"tun\", 3, %d" % k)
		await _bis("Ente %d läuft mir nach" % k, func(): return int(sp.akt().s[k]) == main._my_id())
	await _setzen(o + Vector3(0, 0.3, 2.0))
	await _bis("alle Enten sind da", func(): return sp.akt().is_empty() and sp.gebaut.has(3) and sp.gebaut[3].fertig)


func _g_uhr() -> void:
	var sp: Node = fk.radiospur
	_pruef(sp.st().da.size() == 2, "Ole kennt die zwei gelösten Rätsel %s" % [sp.st().da.keys()])
	await _zum_raetsel(5)
	for k in 3:
		var q: Vector3 = sp._p(sp.akt().q[k])
		await _druecke(q + main._flat(main.CENTER - q).normalized() * 2.0 + Vector3(0, 0.3, 0), q + Vector3(0, 0.4, 0), "\"tun\", 5, %d" % k)
		await _warte(0.5)
	await _bis("die kleine Uhr läuft", func(): return sp.akt().is_empty() and sp.gebaut.has(5) and sp.gebaut[5].fertig)


func _g_besuch() -> void:
	var cb: Node = fk.campbesuch
	await _setzen(cb.vor(cb.LEUTE[6][0]) + Vector3(-2.2, 0.3, 0))
	await _bis("Besuch ist da", func(): return cb.bilder.has(6))
	await _warte(1.0)
	for i in 2:
		await _druecke(cb.bilder[6].n.global_position + Vector3(-2.2, 0.3, 0), cb.bilder[6].n.global_position + Vector3(0, 1.0, 0), "CampBesuch\", 6")
		await _warte(0.6)
	_pruef(main.prog.get("besuch", {}).get(main.my_name, []).size() == 1, "steht einmal auf der Liste %s" % [main.prog.get("besuch", {})])


## Lina geht zu ihm nach Hause: dann ist er dort und nicht mehr im Camp
func _g_heimweg() -> void:
	var zl: Node = fk.zonenleute
	await _setzen(zl.ort(6).p + Vector3(0, 0.3, 3.0))
	await _bis("er steht daheim und nicht im Camp", func(): return fk.campbesuch.bilder.is_empty() and zl.gebaut.has(6) and zl.gebaut[6].k.visible)


func _g_weg() -> void:
	await _bis("auch bei Ole ist der Besuch weg", func(): return fk.campbesuch.bilder.is_empty())


func _g_wand() -> void:
	await _bis("Wand steht", func(): return fk.entdeckerwand.ort_da())
	var w: Node3D = fk.entdeckerwand.node
	await _druecke(w.to_global(Vector3(0, 0.2, -3.4)), w.to_global(Vector3(0, 1.7, 0)), "EntdeckerWand")
	_pruef("EntdeckerWand" in main.overlay_kind, "das Fenster der Wand geht auf: %s" % main.overlay_kind)
	main.open_overlay("")
	wert.rpc_id(1, "wand", _wand())
