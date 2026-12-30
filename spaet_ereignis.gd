extends "res://spaet_ding.gd"
## Update 165: Grundgerüst für die großen Ereignisse der Zonen 21 bis 25 (spaet_blume, spaet_kaefer, spaet_schmiede, spaet_orgel, spaet_mega).
## Jedes hat drei Kapitel. Bäume fällen in der Zone bringt das nächste Kapitel, dann packt das Team am Ort gemeinsam an ([E], jeder zählt).
## Nach dem dritten passiert einmal etwas Großes, und das Team behält ein neues Werkzeug (fundwerk.gd).
## Stand: prog.spaet.er {"21": [Kapitel 0..3, Bäume]}, prog.spaet.wz {"21": 1}
## Runde 207: In jeder neuen Runde gehen Knospe, Goldkäfer, Schmiede und Orgel noch einmal auf, mit einer ganz anderen Aufgabe (wende).
## Kapitel und Werkzeug bleiben dabei fertig. Stand: prog.spaet.wd {"21": [Bäume, [Zahlen der Aufgabe]]}, Bäume -1 = in dieser Runde geschafft

const LG := "res://models/letzte.glb"
const NOETIG := {21: [130, 150, 170], 22: [130, 150, 170], 123: [110, 180, 220], 24: [70, 120, 140], 25: [90, 130, 160]}  # Bäume je Kapitel, nach der Messung mit dem Prüf-Spieler (etwa 420 Bäume je Stunde): das dritte Kapitel liegt noch vor dem Wächter
const LOHN := [25.0, 25.0, 80.0]   # x Holzwert der Zone
const REICH := 4.6
const WD_NOETIG := 90        # so viele Bäume in der Zone, bis die neue Aufgabe da ist

var n_tun := 0               # so oft hat das Team in diesem Kapitel schon angepackt
var srv := {}                # Host: Spieler -> letzter Griff (ms)
var gross := 0.0             # das große Ereignis läuft noch so viele Sekunden
var tut_t := 0.0
var wd_n: Node3D             # Modelle der neuen Aufgabe, nur solange sie offen ist


# ---------------------------------------------------------------- füllen die Kinder aus

## je Kapitel: [wie oft anpacken, Satz "[E] ...", Meldung wenn es so weit ist, Meldung danach]
func kapitel() -> Array:
	return []


## [Name, Satz] des neuen Werkzeugs
func werkzeug() -> Array:
	return ["", ""]


## noch schlafend: "... Noch %d Bäume."
func warten() -> String:
	return ""


## wo man gerade anpackt (lokal)
func punkt() -> Vector3:
	return Vector3(0, 1.2, -4.0)


func griff_fx(_n: int, _k: int) -> void:
	pass


## Kapitel k ist gerade geschafft (alle Rechner); k = 3: das große Ereignis
func kapitel_fx(_k: int) -> void:
	pass


# ---------------------------------------------------------------- Update 180: wiederkommen. Ist alles geschafft, kann man hier weiter etwas tun

## wie target(): [] oder ["w_...", Zahl]
func wieder() -> Array:
	return []


func wieder_satz(_t: Array) -> String:
	return ""


func wieder_tun(t: Array) -> void:
	sp.req.rpc_id(1, z, t[0], int(t[1]) if t.size() > 1 else 0)


## Host
func wieder_bitte(_p: int, _was: String, _i: int) -> void:
	pass


func wieder_fx(_was: String, _d: Array) -> void:
	pass


## Inhalt vom Holzfenster (spaet_fenster.gd)
func fenster(_body: Node) -> void:
	pass


## Host: alle, die nah genug dabei sind, bekommen einmal am Camp-Tag eine Kleinigkeit
func gabe(r: float, item: String, satz: String) -> void:
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(mitte()) < r:
			sp.lohn(p.peer_id, z, 5.0, item, 1, 1, satz)


# ---------------------------------------------------------------- Runde 207: die neue Aufgabe, einmal je Runde

## [Satz auf der Ziel-Karte, Dank, Ding für jeden, wie viele] oder [], wenn es hier keine gibt
func wende() -> Array:
	return []


## Zahlen am Anfang der Aufgabe
func wd_start() -> Array:
	return [0]


## wo es losgeht (lokal), für Vogel und Ziel-Karte
func wd_punkt() -> Vector3:
	return punkt()


func wd_bauen() -> void:
	pass


func wd_bild(_delta: float) -> void:
	pass


## noch etwas zu sehen, obwohl die Aufgabe schon geschafft ist?
func wd_nachspiel() -> bool:
	return false


## wie target(): [] oder ["n_...", Zahl]
func wd_target() -> Array:
	return []


func wd_satz(_t: Array) -> String:
	return ""


## Host
func wd_bitte(_p: int, _was: String, _i: int) -> void:
	pass


## Host: Extra-Lohn
func wd_nach(_p: int) -> void:
	pass


## Prüfung: einmal ganz durchspielen
func wd_spielen() -> void:
	pass


func wd() -> Array:
	return main.prog.get("spaet", {}).get("wd", {}).get(str(z), [-1, []])


func wd_da() -> bool:
	return int(wd()[0]) >= WD_NOETIG and fertig()


func wd_zahl(i: int) -> int:
	return int(wd()[1][i]) if i < wd()[1].size() else 0


## Host: ein Stück weiter, alle bekommen es
func wd_setze(zahlen: Array) -> void:
	daten().wd[str(z)] = [WD_NOETIG, zahlen]
	main.sync_prog.rpc(main.prog)


## Host: nicht schneller als ein Mensch drückt
func wd_zu_schnell(p: int) -> bool:
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(srv.get(p, -9999)) < 280:
		return true
	srv[p] = jetzt
	return false


## Host: geschafft, für diese Runde
func wd_fertig(p: int) -> void:
	daten().wd[str(z)] = [-1, []]
	var m: float = LOHN[2] * main.zone_value(int(main.unlocked_zone)) * main.lohn_mult()
	main.money += m
	var w := wende()
	main._give_alle({w[2]: w[3]})
	main._send_team(0, "%s  +%s Geld fürs Team und %d %s für jeden" % [w[1], main.fmt(m), w[3], main.sache(w[2], w[3])])
	main.sync_prog.rpc(main.prog)
	sp.fx.rpc(z, "n_fertig", [])
	wd_nach(p)


## Alle: aus spaetzonen, solange der Ort steht
func wd_zeigen(delta: float) -> void:
	var da: bool = is_instance_valid(wd_n) and not wd_n.is_queued_for_deletion() and wd_n.get_parent() == node
	if wd_da() or wd_nachspiel():
		if not da:
			wd_n = Node3D.new()
			node.add_child(wd_n)
			wd_bauen()
		wd_bild(delta)
	elif da:
		wd_n.queue_free()


# ---------------------------------------------------------------- Stand

func zn() -> int:
	return z % 100


func er() -> Array:
	return main.prog.get("spaet", {}).get("er", {}).get(str(z), [0, 0])


func kap() -> int:
	return clampi(int(er()[0]), 0, 3)


func fertig() -> bool:
	return kap() >= 3


func noetig() -> int:
	return NOETIG[z][mini(kap(), 2)]


func bereit() -> bool:
	return not fertig() and int(er()[1]) >= noetig()


func fehlt() -> int:
	return maxi(0, noetig() - int(er()[1]))


func setze_er(k: int, b: int) -> void:
	var d := daten()
	if not d.has("er"):
		d["er"] = {}
	d.er[str(z)] = [k, b]


## Wer mitten im Kapitel dazukommt, sieht so auch, wie weit es ist
func stand() -> Array:
	return [n_tun] if bereit() else []


func setze(d: Array) -> void:
	n_tun = int(d[0])


## Host: in dieser Zone ist ein Baum gefallen
func baum() -> void:
	if fertig() and int(wd()[0]) >= 0 and not wd_da():
		daten().wd[str(z)] = [int(wd()[0]) + 1, wd()[1]]
		if wd_da():
			main.sync_prog.rpc(main.prog)
			sp.fx.rpc(z, "n_da", [])
		elif int(wd()[0]) % 15 == 0:
			main.sync_prog.rpc(main.prog)
		return
	if fertig() or bereit():
		return
	var b := int(er()[1]) + 1
	setze_er(kap(), b)
	if bereit():
		main.sync_prog.rpc(main.prog)
		sp.fx.rpc(z, "bereit", [kap()])
	elif b % 15 == 0:
		main.sync_prog.rpc(main.prog)


func bitte(p: int, was: String, i: int) -> void:
	if was.begins_with("n_"):
		if wd_da():
			wd_bitte(p, was, i)
		return
	if fertig() and was.begins_with("w_"):
		wieder_bitte(p, was, i)
		return
	if was != "tun" or not bereit() or not bei(p, welt(punkt()), REICH + 3.0):
		return
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(srv.get(p, -9999)) < 280:
		return
	srv[p] = jetzt
	n_tun += 1
	var k := kap()
	sp.fx.rpc(z, "griff", [n_tun, k])
	if n_tun >= int(kapitel()[k][0]):
		weiter(p)


## Host: ein Kapitel ist geschafft
func weiter(p: int) -> void:
	var k := kap()
	n_tun = 0
	setze_er(k + 1, 0)
	var m: float = LOHN[k] * main.zone_value(int(main.unlocked_zone)) * main.lohn_mult()
	main.money += m
	if k == 2 and werkzeug()[0] != "":
		var d := daten()
		if not d.has("wz"):
			d["wz"] = {}
		d.wz[str(z)] = 1
	main._send_team(0, "%s  +%s Geld fürs Team" % [kapitel()[k][3], main.fmt(m)])
	sp.fx.rpc(z, "kap", [k + 1])
	nach_kapitel(k + 1, p)


## Host: Extra-Folgen
func nach_kapitel(_k: int, _p: int) -> void:
	pass


## Prüf-Spieler (simbot.gd): Minuten-Wert der Arbeit in Sekunden, 0 = nichts zu tun
func bot() -> float:
	if wd_da():
		wd_fertig(1)
		return 90.0
	if not bereit():
		return 0.0
	var k := kap()
	weiter(1)
	return 45.0 + 1.0 * float(kapitel()[k][0])


func fx(was: String, d: Array) -> void:
	match was:
		"bereit":
			if main.local_player:  # auch ohne Bild, damit der Selbsttest hier durchkommt
				main.show_banner(tr(sp.DINGE[z][1]).to_upper(), tr(kapitel()[int(d[0])][2]))
				if z == 25:  # nur der Mega-Baum gehört zum Hauptziel, der Rest steht auf der Weltkarte
					main.funktionen.wegvogel.zeig(mitte())
				main.play_sfx("klingel", null, 0.0, 0.8)
		"griff":
			n_tun = int(d[0])
			tut_t = 0.35
			if node:
				griff_fx(int(d[0]), int(d[1]))
		"kap":
			n_tun = 0
			if not headless:
				main.play_fanfare()
				if int(d[0]) == 3 and werkzeug()[0] != "":
					get_tree().create_timer(5.0).timeout.connect(func():
						main.show_banner(tr("NEUES WERKZEUG") + ": " + tr(werkzeug()[0]).to_upper(), tr(werkzeug()[1])))
			if node:
				kapitel_fx(int(d[0]))
				zeigen()
		"n_da":
			if main.local_player:
				main.show_banner(tr(sp.DINGE[z][1]).to_upper(), tr(wende()[0]))
				main.play_sfx("klingel", null, 0.0, 0.8)
		"n_fertig":
			if not headless:
				main.play_fanfare()
			if node:
				kapitel_fx(3)
				zeigen()
		_:
			wieder_fx(was, d)


func target() -> Array:
	if fertig():
		var neu := wd_target() if wd_da() else []
		return wieder() if neu.is_empty() else neu
	if bereit():
		return ["tun"] if schaut(welt(punkt()), REICH, 0.6) else []
	return ["warten"] if main._flat(main.local_player.global_position).distance_to(mitte()) < float(sp.DINGE[z][2]) and schaut(welt(punkt()), REICH + 1.5, 0.75) else []


func prompt(t: Array) -> String:
	if str(t[0]).begins_with("n_"):
		return wd_satz(t)
	if str(t[0]).begins_with("w_"):
		return wieder_satz(t)
	if t[0] == "warten":
		return tr(warten()) % fehlt()
	var k: Array = kapitel()[kap()]
	return "[E] %s (%d von %d)" % [tr(k[1]), n_tun, int(k[0])]


func use(t: Array) -> void:
	if t[0] == "tun":
		sp.req.rpc_id(1, z, "tun", 0)
	elif str(t[0]).begins_with("n_"):
		sp.req.rpc_id(1, z, t[0], int(t[1]) if t.size() > 1 else 0)
	elif str(t[0]).begins_with("w_"):
		wieder_tun(t)


## Ziel-Karte (zielkarte.gd): {} oder was hier gerade zu tun ist
func ziel() -> Dictionary:
	if wd_da():
		return {"titel": tr(sp.DINGE[z][1]), "text": tr(wende()[0]), "pos": welt(wd_punkt()), "ort": sp.DINGE[z][1]}
	if not bereit():
		return {}
	return {"titel": tr(sp.DINGE[z][1]), "text": tr(kapitel()[kap()][2]), "pos": welt(punkt()), "ort": sp.DINGE[z][1]}


# ---------------------------------------------------------------- Helfer

func lteil(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(LG, mesh, pos, ry, eltern)


## Drehpunkt mit Kind-Modell
func gelenk(mesh: String, pos: Vector3, ry := 0.0, eltern: Node3D = null) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = ry
	(eltern if eltern else node).add_child(g)
	lteil(mesh, Vector3.ZERO, 0.0, g)
	return g


## springt auf und wieder in Form
func huepf(n: Node3D, gr := 1.15) -> void:
	if n == null or not is_instance_valid(n):
		return
	var alt: Vector3 = n.get_meta("gr", n.scale)
	n.set_meta("gr", alt)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", alt * gr, 0.07)
	tw.tween_property(n, "scale", alt, 0.3).set_trans(Tween.TRANS_ELASTIC)


func selbsttest() -> Array:
	var f := []
	var d := daten()
	var er0: Dictionary = d.get("er", {}).duplicate(true)
	var wz0: Dictionary = d.get("wz", {}).duplicate(true)
	setze_er(0, 0)
	for k in 3:
		if bereit() or kap() != k:
			f.append("ereignis %d kapitel %d" % [z, k])
		bitte(1, "tun", 0)
		if kap() != k:
			f.append("ereignis %d zu früh" % z)
		setze_er(k, noetig() - 1)
		baum()
		if not bereit() or fehlt() != 0 or ziel().is_empty():
			f.append("ereignis %d bereit %d" % [z, k])
		if (main.funktionen.wegvogel.ziel == mitte()) != (z == 25):
			f.append("ereignis %d: Pfeile nur zum Mega-Baum" % z)
		main.funktionen.wegvogel.aus()
		var alt: Vector3 = main.local_player.global_position
		main.local_player.global_position = welt(punkt())
		for i in int(kapitel()[k][0]):
			srv.clear()
			bitte(1, "tun", 0)
		main.local_player.global_position = alt
		zeigen()
	if not fertig() or (werkzeug()[0] != "" and not d.get("wz", {}).has(str(z))):
		f.append("ereignis %d ende" % z)
	gross = 0.0
	if not wende().is_empty():
		f.append_array(_wd_test())
	gross = 0.0
	d["er"] = er0
	d["wz"] = wz0
	return f


## Neue Runde: erst schläft es, dann kommt die neue Aufgabe, und danach ist bis zur nächsten Runde Schluss. Das Alte bleibt fertig
func _wd_test() -> Array:
	var f := []
	var d := daten()
	var wo_: Vector3 = main.local_player.global_position
	var saison: int = main.season
	for runde in [2, 5]:
		main.season = runde
		sp.wenden()
		d["wd"] = JSON.parse_string(JSON.stringify(d.wd))
		if wd_da() or not ziel().is_empty() or not fertig():
			f.append("wende %d zu früh" % z)
		for i in WD_NOETIG:
			baum()
		if not wd_da() or ziel().is_empty() or wende().size() != 4 or not main.ITEMS.has(wende()[2]):
			f.append("wende %d kommt nicht %s" % [z, wd()])
		main.funktionen.wegvogel.aus()
		zeigen()
		wd_zeigen(0.1)
		if not is_instance_valid(wd_n):
			f.append("wende %d bau" % z)
		var hat0: int = main.hat(1, wende()[2])
		wd_spielen()
		if int(wd()[0]) != -1 or main.hat(1, wende()[2]) != hat0 + int(wende()[3]) or not fertig():
			f.append("wende %d hängt %s" % [z, wd()])
		baum()
		if int(wd()[0]) != -1:
			f.append("wende %d zweimal" % z)
	main.season = saison
	main.local_player.global_position = wo_
	d.erase("wd")
	return f
