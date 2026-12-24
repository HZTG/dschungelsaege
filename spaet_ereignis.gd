extends "res://spaet_ding.gd"
## Update 165: Grundgerüst für die großen Ereignisse der Zonen 21 bis 25 (spaet_blume, spaet_kaefer, spaet_schmiede, spaet_orgel, spaet_mega).
## Jedes hat drei Kapitel. Bäume fällen in der Zone bringt das nächste Kapitel, dann packt das Team am Ort gemeinsam an ([E], jeder zählt).
## Nach dem dritten passiert einmal etwas Großes, und das Team behält ein neues Werkzeug (fundwerk.gd).
## Stand: prog.spaet.er {"21": [Kapitel 0..3, Bäume]}, prog.spaet.wz {"21": 1}

const LG := "res://models/letzte.glb"
const NOETIG := {21: [130, 150, 170], 22: [130, 150, 170], 123: [110, 180, 220], 24: [70, 120, 140], 25: [90, 130, 160]}  # Bäume je Kapitel, nach der Messung mit dem Prüf-Spieler (etwa 420 Bäume je Stunde): das dritte Kapitel liegt noch vor dem Wächter
const LOHN := [25.0, 25.0, 80.0]   # x Holzwert der Zone
const REICH := 4.6

var n_tun := 0               # so oft hat das Team in diesem Kapitel schon angepackt
var srv := {}                # Host: Spieler -> letzter Griff (ms)
var gross := 0.0             # das große Ereignis läuft noch so viele Sekunden
var tut_t := 0.0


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
	var m: float = LOHN[k] * main.zone_value(zn()) * main.mill_mult()
	print("MP spaet_ereignis.gd:167 ", main.money)
	main.money += m
	if k == 2 and werkzeug()[0] != "":
		var d := daten()
		if not d.has("wz"):
			d["wz"] = {}
		d.wz[str(z)] = 1
	main._send_team(0, "%s  +%s Geld fürs Team" % [tr(kapitel()[k][3]), main.fmt(m)])
	sp.fx.rpc(z, "kap", [k + 1])
	nach_kapitel(k + 1, p)


## Host: Extra-Folgen
func nach_kapitel(_k: int, _p: int) -> void:
	pass


## Prüf-Spieler (simbot.gd): Minuten-Wert der Arbeit in Sekunden, 0 = nichts zu tun
func bot() -> float:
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
		_:
			wieder_fx(was, d)


func target() -> Array:
	if fertig():
		return wieder()
	if bereit():
		return ["tun"] if schaut(welt(punkt()), REICH, 0.6) else []
	return ["warten"] if main._flat(main.local_player.global_position).distance_to(mitte()) < float(sp.DINGE[z][2]) and schaut(welt(punkt()), REICH + 1.5, 0.75) else []


func prompt(t: Array) -> String:
	if str(t[0]).begins_with("w_"):
		return wieder_satz(t)
	if t[0] == "warten":
		return tr(warten()) % fehlt()
	var k: Array = kapitel()[kap()]
	return "[E] %s (%d von %d)" % [tr(k[1]), n_tun, int(k[0])]


func use(t: Array) -> void:
	if t[0] == "tun":
		sp.req.rpc_id(1, z, "tun", 0)
	elif str(t[0]).begins_with("w_"):
		wieder_tun(t)


## Ziel-Karte (zielkarte.gd): {} oder was hier gerade zu tun ist
func ziel() -> Dictionary:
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
		if main.funktionen.wegvogel.ziel != mitte():
			f.append("ereignis %d: niemand zeigt den Weg" % z)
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
	d["er"] = er0
	d["wz"] = wz0
	return f
