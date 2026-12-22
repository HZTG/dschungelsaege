extends Node
## Update 125 Kapi-Stall: das Reittier Kapi (Wasserschwein) hat ein Zuhause im Camp.
## - Im Gehege stehen eure Kapis (eins je Kapi-Stufe), sie grasen und laufen herum.
## - [E] am Kapi: Kapi kaufen oder verbessern (schneller, mehr Satteltaschen). Reiten wie immer mit [H].
## - [E] am Futtertrog: mit einer Banane füttern. Ein sattes Kapi läuft beim Reiten schneller.
## - [E] am Bau-Schild: Stall ausbauen (Holz aus dem Holzlager + Geld). 4 Stufen, jede sieht man:
##   1 Gehege und Trog, 2 Dach, 3 Heuboden und zweiter Trog, 4 Badeteich. Jede Stufe: satt länger und schneller.
## Daten: main.prog.kapistall {stufe}. Satt = Buff "kapisatt" (Host, main.buffs).

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const PLATZ := AABB(Vector3(-4.4, 0.1, -5.0), Vector3(8.8, 3.6, 8.4))
const STUFEN := 4
const AUSBAU := [[0, 0.0], [40, 20.0], [120, 60.0], [300, 200.0]]  # [Holz, Geld-Faktor] für Stufe i+1
const SATT_SEK := 600.0
const TROG := Vector3(-2.6, 0, 2.2)
const SCHILD := Vector3(2.4, 0, -3.3)
const KAPI_PLAETZE := [Vector3(-1.6, 0, -0.6), Vector3(1.0, 0, 0.6), Vector3(2.4, 0, -1.4)]
const TEICH := Vector3(2.4, 0, 1.7)

var node: Node3D
var stufen_teile: Array = [[], [], [], []]
var kapis: Array = []     # [{n, ziel, warte, mampf}]
var sig := ""
var platz_t := 0.0
var platziert := 0


func stufe() -> int:
	return clampi(int(main.prog.get("kapistall", {}).get("stufe", 1)), 1, STUFEN)


func satt_sek() -> float:
	return SATT_SEK * stufe()


func satt_mult() -> float:
	return 1.05 + 0.05 * stufe()


func ausbau_kosten() -> Array:
	var a: Array = AUSBAU[mini(stufe(), STUFEN - 1)]
	return [int(a[0]), fk.preis(float(a[1]))]


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_ausbau() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if stufe() >= STUFEN:
		main._tell(s, "Der Kapi-Stall ist fertig ausgebaut. Die Kapis lieben ihren Badeteich!")
		return
	var k := ausbau_kosten()
	if main.wood_store < int(k[0]) or main.money < float(k[1]):
		main._tell(s, "Ausbau braucht %d Holz im Holzlager (da: %d) und %s." % [int(k[0]), main.wood_store, main.fmt(float(k[1]))])
		return
	main.wood_store -= int(k[0])
	main.money -= float(k[1])
	main._fill_racks()
	var ks: Dictionary = main.prog.get("kapistall", {})
	ks["stufe"] = stufe() + 1
	main.prog["kapistall"] = ks
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat den Kapi-Stall auf Stufe %d ausgebaut! Satte Kapis laufen jetzt +%d %% schneller." % [main._pname(s), stufe(), int(round((satt_mult() - 1.0) * 100.0))])
	ausbau_fx.rpc()


@rpc("authority", "call_local", "reliable")
func ausbau_fx() -> void:
	if headless or node == null:
		return
	_auffrischen()
	main.ausbau.herein(stufen_teile[stufe() - 1], "kapistall", "Kapi-Stall Stufe %d" % stufe(), -node.global_basis.z)


@rpc("any_peer", "call_local", "reliable")
func req_fuettern() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if main.hat(s, "banane") <= 0:
		main._tell(s, "Kapis fressen am liebsten Bananen. Du hast keine dabei.")
		return
	main.nimm(s, "banane", 1)
	fk.buff(s, "kapisatt", satt_sek())
	main._tell(s, "Mampf! Dein Kapi ist satt: beim Reiten +%d %% schneller für %d Minuten." % [int(round((satt_mult() - 1.0) * 100.0)), int(satt_sek() / 60.0)])
	fk.ereignis(s, "kapi_futter")
	fuettern_fx.rpc()


@rpc("authority", "call_local", "reliable")
func fuettern_fx() -> void:
	if headless or node == null:
		return
	var tp: Vector3 = node.global_transform * (TROG + Vector3(0, 0.6, 0))
	main.play_sfx("biss", tp, 0.0)
	main.chips(tp, Color(1, 0.88, 0.2), 8)
	for i in kapis.size():  # alle laufen zum Trog und mampfen
		kapis[i].ziel = TROG + Vector3(-0.7 + i * 0.9, 0, -1.6)
		kapis[i].warte = 6.0
		kapis[i].mampf = 6.0


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	node = Node3D.new()
	node.name = "KapiStall"
	main.add_child(node)
	var holz := Color(0.55, 0.36, 0.2)
	var hell := Color(0.7, 0.5, 0.3)
	var heu := Color(0.9, 0.78, 0.35)
	var s1: Array = stufen_teile[0]
	# Stufe 1: Gehege (Bretterzaun, vorn ein Tor), Trog, Schild
	s1.append(fk.kiste(node, Vector3(8.0, 0.8, 0.08), Vector3(0, 0.4, 3.0), hell))
	s1.append(fk.kiste(node, Vector3(0.08, 0.8, 5.92), Vector3(-3.96, 0.4, 0), hell))
	s1.append(fk.kiste(node, Vector3(0.08, 0.8, 5.92), Vector3(3.96, 0.4, 0), hell))
	s1.append(fk.kiste(node, Vector3(3.0, 0.8, 0.08), Vector3(-2.5, 0.4, -3.0), hell))
	s1.append(fk.kiste(node, Vector3(3.0, 0.8, 0.08), Vector3(2.5, 0.4, -3.0), hell))
	s1.append(fk.kiste(node, Vector3(1.6, 0.4, 0.6), TROG + Vector3(0, 0.2, 0), holz))
	s1.append(fk.kiste(node, Vector3(1.4, 0.06, 0.4), TROG + Vector3(0, 0.43, 0), heu))
	fk.kiste(node, Vector3(1.6, 0.9, 0.1), SCHILD + Vector3(0, 1.15, 0), hell)  # Bau-Schild
	fk.rolle(node, 0.06, 0.7, SCHILD + Vector3(0, 0.35, 0.1), holz, 6)
	fk.schild(node, "KAPI-STALL", SCHILD + Vector3(0, 1.35, -0.06), 22, Color(0.3, 0.18, 0.08))
	fk.schild(node, "AUSBAU", SCHILD + Vector3(0, 0.98, -0.06), 16, Color(0.2, 0.4, 0.15))
	# Stufe 2: Dach über der hinteren Hälfte
	var s2: Array = stufen_teile[1]
	for pp in [Vector3(-3.7, 0, 0.6), Vector3(3.7, 0, 0.6), Vector3(-3.7, 0, 2.75), Vector3(3.7, 0, 2.75)]:
		s2.append(fk.rolle(node, 0.1, 2.6, pp + Vector3(0, 1.3, 0), holz, 6))
	s2.append(fk.kiste(node, Vector3(8.2, 0.2, 2.9), Vector3(0, 2.7, 1.65), Color(0.62, 0.28, 0.2)))
	# Stufe 3: Heuboden (Ballen) und zweiter Trog
	var s3: Array = stufen_teile[2]
	s3.append(fk.kiste(node, Vector3(1.0, 0.6, 0.7), Vector3(-0.4, 0.3, 2.4), heu))
	s3.append(fk.kiste(node, Vector3(1.0, 0.6, 0.7), Vector3(0.7, 0.3, 2.4), heu.darkened(0.08)))
	s3.append(fk.kiste(node, Vector3(1.0, 0.6, 0.7), Vector3(0.15, 0.9, 2.4), heu.lightened(0.05)))
	s3.append(fk.kiste(node, Vector3(1.6, 0.4, 0.6), Vector3(-3.3, 0.2, -0.5), holz, Vector3(0, PI / 2, 0)))
	s3.append(fk.kiste(node, Vector3(1.4, 0.06, 0.4), Vector3(-3.3, 0.43, -0.5), heu, Vector3(0, PI / 2, 0)))
	# Stufe 4: Badeteich mit Steinrand
	var s4: Array = stufen_teile[3]
	var wasser = fk.kiste(node, Vector3(2.0, 0.05, 1.3), TEICH + Vector3(0, 0.1, 0), Color(0.3, 0.6, 0.85))
	s4.append(wasser)
	for r in [[Vector3(2.4, 0.25, 0.25), Vector3(0, 0.125, -0.775)], [Vector3(2.4, 0.25, 0.25), Vector3(0, 0.125, 0.775)],
			[Vector3(0.25, 0.25, 1.3), Vector3(-1.125, 0.125, 0)], [Vector3(0.25, 0.25, 1.3), Vector3(1.125, 0.125, 0)]]:
		s4.append(fk.kiste(node, r[0], TEICH + r[1], Color(0.6, 0.58, 0.55)))
	var bad = fk.teil(node, "transport", "Kapi", TEICH + Vector3(0.2, -0.35, 0.0), PI / 2, 0.55)  # Kapi im Bad, nur Kopf und Rücken schauen raus
	s4.append(bad)
	for i in 3:
		var n := Node3D.new()
		n.position = KAPI_PLAETZE[i]
		n.rotation.y = randf() * TAU
		node.add_child(n)
		var mi = fk.teil(n, "transport", "Kapi", Vector3.ZERO, 0.0, 0.8)
		kapis.append({"n": n, "k": mi, "ziel": KAPI_PLAETZE[i], "warte": randf_range(2.0, 6.0), "mampf": 0.0})
	_auffrischen()
	_platz()


func _platz() -> void:
	fk.platz(node, PLATZ, [26.0, 30.0, 34.0, 38.0, 43.0, 48.0, 54.0], platziert >= 2)


func _auffrischen() -> void:
	var st := stufe()
	for i in STUFEN:
		for t in stufen_teile[i]:
			(t as Node3D).visible = i < st
	var n: int = main.kapi_lvl()
	for i in kapis.size():
		(kapis[i].n as Node3D).visible = i < n


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 11.5) or (platziert == 1 and platz_t > 14.0):
		platziert += 1
		_platz()
	if headless:
		return
	var s := "%d %d" % [stufe(), main.kapi_lvl()]
	if s != sig:
		sig = s
		_auffrischen()
	if not fk.nah(node, 45.0):
		return
	var t := Time.get_ticks_msec() * 0.001
	for i in kapis.size():
		var kp: Dictionary = kapis[i]
		var n: Node3D = kp.n
		if not n.visible:
			continue
		var d: Vector3 = kp.ziel - n.position
		d.y = 0
		if d.length() > 0.1:
			n.position += d.normalized() * minf(d.length(), delta * 1.1)
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 4.0))
			(kp.k as Node3D).position.y = absf(sin(t * 9.0 + i)) * 0.06
			(kp.k as Node3D).rotation.x = 0.0
			continue
		(kp.k as Node3D).position.y = 0.0
		kp.mampf = maxf(0.0, float(kp.mampf) - delta)
		(kp.k as Node3D).rotation.x = (-0.12 + sin(t * 8.0) * 0.05) if float(kp.mampf) > 0.0 else sin(t * 0.8 + i) * 0.04  # grasen / Kopf senken
		kp.warte = float(kp.warte) - delta
		if kp.warte <= 0.0:
			kp.warte = randf_range(4.0, 9.0)
			kp.ziel = Vector3(randf_range(-2.6, 2.6), 0, randf_range(-1.8, 0.2))
	var ziel := _ziel()
	if not ziel.is_empty():
		_karte(ziel)


## ["trog"] / ["kapi"] / ["ausbau"] / []
func _ziel() -> Array:
	if node == null:
		return []
	if fk.schaut(node.global_transform * (TROG + Vector3(0, 0.4, 0)), 3.0, 0.9):
		return ["trog"]
	if fk.schaut(node.global_transform * (SCHILD + Vector3(0, 1.15, 0)), 3.2, 0.9):
		return ["ausbau"]
	for kp in kapis:
		if (kp.n as Node3D).visible and fk.schaut((kp.n as Node3D).global_position + Vector3(0, 0.6, 0), 4.0, 0.93):
			return ["kapi"]
	if main.kapi_lvl() <= 0 and fk.schaut(node.global_transform * Vector3(0, 0.6, 0), 6.0, 0.85):
		return ["kapi"]
	return []


func target(_pos: Vector3) -> Array:
	return _ziel()


func prompt(t: Array) -> String:
	match str(t[0]):
		"trog":
			return "[E] Kapi mit einer Banane füttern"
		"ausbau":
			if stufe() >= STUFEN:
				return "Stall fertig ausgebaut"
			var k := ausbau_kosten()
			return "[E] Stall ausbauen: %d Holz + %s" % [int(k[0]), main.fmt(float(k[1]))]
		"kapi":
			if main.kapi_lvl() >= main.KAPI_MAX:
				return "Kapi Stufe %d (max)  ·  [H] reiten" % main.kapi_lvl()
			return "[E] %s: %s" % ["Kapi kaufen" if main.kapi_lvl() == 0 else "Kapi Stufe %d" % (main.kapi_lvl() + 1), main.fmt(main.transport_price("kapi"))]
	return ""


func use(t: Array) -> void:
	match str(t[0]):
		"trog":
			req_fuettern.rpc_id(1)
		"ausbau":
			main.ausbau.bestellen("kapistall")
			req_ausbau.rpc_id(1)
		"kapi":
			if main.kapi_lvl() < main.KAPI_MAX:
				if main.unlocked_zone < int(main.TRANSPORT_ZONE.kapi):
					main.notify_local("Kapis gibt es ab Zone %d." % int(main.TRANSPORT_ZONE.kapi))
					return
				main.req_buy.rpc_id(1, "kapi")


func _karte(z: Array) -> void:
	var s := ""
	var wp: Vector3
	match str(z[0]):
		"trog":
			s = "[b]Futtertrog[/b]\nEine Banane: dein Kapi ist %d Minuten satt und läuft beim Reiten [b]+%d %%[/b] schneller." % [int(satt_sek() / 60.0), int(round((satt_mult() - 1.0) * 100.0))]
			wp = node.global_transform * (TROG + Vector3(0, 1.6, 0))
		"ausbau":
			s = "[b]Kapi-Stall Stufe %d / %d[/b]\n" % [stufe(), STUFEN]
			if stufe() < STUFEN:
				var k := ausbau_kosten()
				s += "Nächste Stufe: %s\nKosten: %d Holz aus dem Holzlager (da: %d) + %s\n" % [["", "Dach", "Heuboden und zweiter Trog", "Badeteich"][stufe()], int(k[0]), main.wood_store, main.fmt(float(k[1]))]
			s += "[color=#6b4a1e]Jede Stufe: satt länger und schneller.[/color]"
			wp = node.global_transform * (SCHILD + Vector3(0, 2.2, 0))
		"kapi":
			var l: int = main.kapi_lvl()
			s = "[b]Reittier Kapi[/b]  ·  Stufe %d / %d\n" % [l, main.KAPI_MAX]
			s += "Tempo +%d %%, Satteltaschen +%d Holz. [H] aufsteigen." % [int((main.KAPI_SPEED[l] - 1.0) * 100.0), main.KAPI_BAG[l]] if l > 0 else "Noch kein Kapi. Ab Zone %d zu kaufen." % int(main.TRANSPORT_ZONE.kapi)
			wp = node.global_position + Vector3(0, 2.4, 0)
	fk.karte(wp, "st_kapi", s)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("kapistall", null)
	var geld: float = main.money
	var holz: int = main.wood_store
	main.prog.erase("kapistall")
	if stufe() != 1 or satt_sek() != SATT_SEK:
		f.append("kapistall start")
	main.money = 0.0
	req_ausbau()
	if stufe() != 1:
		f.append("kapistall ausbau ohne geld")
	main.money = fk.preis(1000.0)
	main.wood_store = 50
	req_ausbau()
	if stufe() != 2 or main.wood_store != 10:
		f.append("kapistall ausbau %d %d" % [stufe(), main.wood_store])
	var inv_alt: Dictionary = main.inv.get(1, {}).duplicate()
	var bz_alt: Dictionary = main.buffs.get(1, {}).duplicate()
	main.inv[1] = {"banane": 1}
	req_fuettern()
	if not main._srv_buff(1, "kapisatt") or main.hat(1, "banane") != 0 or absf(satt_mult() - 1.15) > 0.001:
		f.append("kapistall fuettern")
	main.inv[1] = inv_alt
	main.buffs[1] = bz_alt
	main.money = geld
	main.wood_store = holz
	if alt == null:
		main.prog.erase("kapistall")
	else:
		main.prog["kapistall"] = alt
	return f


func innen_check() -> Array:
	return fk.innen(node)


func posen() -> void:
	var ma = main
	var n: Node3D = node
	ma.shot_posen.append(["kapistall", func():
		ma.prog["kapi"] = 3
		ma.prog["kapistall"] = {"stufe": 4}
		ma._pose(n.global_transform * Vector3(1.0, 0.5, -9.0), n.global_transform * Vector3(0, 0.8, 0.5), -0.15)])
	ma.shot_posen.append(["kapi_reiten", func():
		var lp = ma.local_player
		if lp.first_person:
			lp.toggle_view()
		if not lp.riding:
			lp.toggle_ride()
		lp.position = n.global_transform * Vector3(0, 0.5, -6.0)
		lp.yaw = n.global_rotation.y + PI
		lp.pitch = -0.3])
