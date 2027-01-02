extends Node
## Update 203 (Adrian: "Helfer sollen Baumstämme in die Lager legen können und das Lager soll Upgradebar sein").
## - Das Holzlager im Camp hat 5 Ausbau-Stufen (Holz + Geld). Jede sieht man: höheres Gestell, zweites Gestell, Kran, Füllstand mit Laternen, Gold.
## - Im Fenster stellt man ein, wie viel Holz die Helfer herbringen: keins, jeden zweiten Stamm oder alles. Ist es voll, verkaufen sie weiter.
## Ihr Holz läuft weiter über holzhof.ankunft, hier steht nur, wie viel davon bleibt und wohin sie laufen (main._hw_delivery).

const PLATZ := [40, 150, 350, 800, 2200, 6500]     # reicht immer für die nächsten Ausbauten (stationen.ST_HOLZ, main.BASE_LEVELS)
const HOLZ := [0, 20, 65, 160, 380, 1150]         # Holz für Stufe i
const ZONE := [0, 1, 3, 5, 8, 14]                  # Zone, ab der Stufe i gebaut werden kann
const TEIL := 0.15                                 # Preis: so viel von dem, was die nächste Zone kostet
const NEU := ["", "Höheres Gestell", "Zweites Gestell dahinter", "Kran mit Haken", "Laternen und Füllstand", "Gold und das große Sägeblatt"]
const WAHL := ["Nichts", "Jeden zweiten Stamm", "Alles, bis es voll ist"]
const VOR := Vector3(0, 0, -2.6)                   # hier laden die Helfer ab
const GLB := "lagerstufen"

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var halb := false              # "jeden zweiten": war der letzte Stamm fürs Lager?
var teile: Array = []          # je Stufe die Teile im Camp
var haken: Node3D
var zeiger: Node3D
var gezeigt := -1              # Stufe, die gerade zu sehen ist
## Update 224 (Ideenwand "Holzlager zum Zusehen"): jeder neue Stamm rollt von vorn hinein und stößt an die anderen
const ROLL_MAX := 12           # kommt auf einmal mehr, liegt es gleich da
const KNARRT := 0.85           # ab so voll knarrt und schwankt das Gestell
var regal: MultiMesh
var lagen: Array[Transform3D] = []
var drin := -1                 # so viel Holz ist eingeräumt oder unterwegs
var fest := 0                  # so viele Stämme liegen schon
var wartet: Array = []         # Plätze der Stämme, die noch rollen (-1 = rutscht in eine Lücke)
var lose: Array = []           # Stämme, die gerade rollen
var roll_t := 0.0
var roll_stufe := -1
var knarr_t := 0.0


func stand() -> Dictionary:
	return main.prog.get("lager", {})


func stufe() -> int:
	return clampi(int(stand().get("st", 0)), 0, PLATZ.size() - 1)


func helfer() -> int:
	return clampi(int(stand().get("helfer", 1)), 0, WAHL.size() - 1)


func platz() -> int:
	return PLATZ[stufe()]


func preis() -> float:
	if main.tutor and main.tutor.opa_zahlt("ausbau"):
		return 0.0
	return main.zone_preis_fest(ZONE[mini(stufe() + 1, PLATZ.size() - 1)] + 1) * TEIL * main.helfer2.rabatt()


## "" = kann ausgebaut werden, sonst der Grund
func sperre() -> String:
	var n := stufe() + 1
	if n >= PLATZ.size():
		return "Höchste Stufe erreicht"
	if not main.baustellen.steht("lager"):
		return "Steht noch nicht, erst bauen lassen"
	if main.unlocked_zone < ZONE[n]:
		return "Ab Zone %d" % ZONE[n]
	return ""


# ---------------------------------------------------------------- Helfer

## Bringen die Helfer gerade Holz hierher?
func will() -> bool:
	return helfer() > 0 and main.baustellen.steht("lager") and main.wood_store < main.wood_cap()


## Host: so viele von n Helfer-Stämmen kommen ins Lager
func anteil(n: int) -> int:
	if not will():
		return 0
	if helfer() == 2:
		return n
	var rein := 0
	for i in n:
		halb = not halb
		rein += int(halb)
	return rein


func ablage() -> Vector3:
	return main._flat(main.station_nodes.truhe.global_transform * VOR)


# ---------------------------------------------------------------- Host

func _setze(k: String, v: int) -> void:
	var s := stand().duplicate()
	s[k] = v
	main.prog["lager"] = s
	main.sync_prog.rpc(main.prog)


@rpc("any_peer", "call_local", "reliable")
func req_ausbau() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var warum := sperre()
	if warum != "":
		main._tell(s, warum)
		return
	var n := stufe() + 1
	var p := preis()
	if main.wood_store < HOLZ[n]:
		main._tell(s, "Zu wenig Holz im Lager: %d gebraucht, %d da." % [HOLZ[n], main.wood_store])
		return
	if main.money < p:
		main._tell(s, main.geld_fehlt(p))
		return
	main.wood_store -= HOLZ[n]
	main.money -= p
	_setze("st", n)
	main._fill_racks()
	main._send_team(0, "%s hat das Holzlager ausgebaut: Platz für %d Stämme!" % [main._pname(s), main.wood_cap()])
	ausbau_fx.rpc(n)


@rpc("any_peer", "call_local", "reliable")
func req_helfer(w: int) -> void:
	if not multiplayer.is_server() or w < 0 or w >= WAHL.size() or w == helfer():
		return
	_setze("helfer", w)
	main._send_team(0, "")


@rpc("authority", "call_local", "reliable")
func ausbau_fx(n: int) -> void:
	if headless:
		return
	auffrischen()
	main._fill_racks()
	main.ausbau.herein(teile[n], "lagerhaus", "Holzlager Stufe %d" % n, -main.station_nodes.truhe.global_basis.z)


# ---------------------------------------------------------------- Camp

func bauen() -> void:
	var sn: Node3D = main.station_nodes.get("truhe")
	if sn == null:
		return
	for i in PLATZ.size():
		teile.append([])
		if i == 0 or headless:
			continue
		var n := Node3D.new()
		n.name = "LagerStufe%d" % i
		sn.add_child(n)
		fk.teil(n, GLB, "LagerStufe%d" % i, Vector3.ZERO)
		teile[i].append(n)
		if i == 3:
			haken = fk.teil(n, GLB, "LagerHaken", Vector3(0, 2.8, -1.35))
		elif i == 4:
			zeiger = fk.teil(n, GLB, "LagerZeiger", Vector3(2.1, 0.6, -1.57))
	auffrischen()


func auffrischen() -> void:
	gezeigt = stufe()
	for i in teile.size():
		for t in teile[i]:
			t.visible = i <= stufe()
	var lb: Node3D = main.station_nodes.truhe.get_node_or_null("rack_lbl")
	if lb:
		lb.position = Vector3(0, 2.45, -1.7)  # vor den Stämmen


## Der Haken fährt langsam hin und her, der Zeiger zeigt den Füllstand
func _process(_delta: float) -> void:
	if not teile.is_empty() and gezeigt != stufe():  # Update 204: nach dem Laden und bei Gästen kommt der Stand erst nach dem Bauen
		auffrischen()
		main._fill_racks()
	_rollen(_delta)
	if haken == null or stufe() < 3 or main.local_player == null or main.local_player.global_position.distance_squared_to(haken.global_position) > 1600.0:
		return
	var z := Time.get_ticks_msec() / 1000.0
	haken.position.x = sin(z * 0.35) * 1.0
	haken.rotation.x = sin(z * 1.3) * 0.05
	if stufe() >= 4:
		zeiger.position.y = move_toward(zeiger.position.y, 0.6 + 1.8 * voll(), 0.02)


func voll() -> float:
	return clampf(float(main.wood_store) / maxf(1.0, main.wood_cap()), 0.0, 1.0)


## Plätze der sichtbaren Stämme (lokal). voll: 0 bis 1
func stapel(wie_voll: float, camp := true) -> Array[Transform3D]:
	var alle: Array[Transform3D] = []
	var st := stufe() if camp else 0  # selbst gebaute Lager wachsen nicht mit
	var lage := Basis(Vector3(0, 0, 1), PI / 2.0) * Basis.from_scale(Vector3(1, 2.0, 1))
	for i in 30 if st == 1 else 25:
		alle.append(Transform3D(lage, Vector3(_wackel(i), 0.55 + i / 5 * 0.36, 0.72 - i % 5 * 0.36 + (0.18 if i / 5 % 2 else 0.0) - (0.09 if st > 0 else 0.0))))  # hinten zuerst, von vorn rollt es dagegen
	if st >= 2:  # das hohe Gestell dahinter
		for i in 32:
			alle.append(Transform3D(lage, Vector3(_wackel(i + 40), 0.55 + i / 4 * 0.36, 2.68 - i % 4 * 0.36 + (0.12 if i / 4 % 2 else 0.0))))
	return alle.slice(0, ceili(alle.size() * wie_voll))


func _wackel(i: int) -> float:
	return sin(i * 7.3) * 0.08


# ---------------------------------------------------------------- Einräumen zum Zusehen (main._fill_racks)

func einraeumen(mm: MultiMesh, neu: Array[Transform3D], holz: int) -> void:
	regal = mm
	var dazu := holz - drin
	if dazu == 0 and roll_stufe == stufe() and neu.size() == lagen.size():
		return
	var sofort: bool = headless or drin < 0 or dazu <= 0 or dazu > ROLL_MAX or main.tutor.lf.laeuft or roll_stufe != stufe() or not main.in_game or not fk.nah(main.station_nodes.truhe, 45.0)
	var geplant := lagen.size()
	drin = holz
	roll_stufe = stufe()
	lagen = neu
	mm.instance_count = lagen.size()
	for i in lagen.size():
		mm.set_instance_transform(i, lagen[i])
	if sofort:
		for l in lose:
			if is_instance_valid(l):
				l.queue_free()
		lose.clear()
		wartet.clear()
		fest = lagen.size()
	else:
		for i in dazu:
			wartet.append(geplant + i if geplant + i < lagen.size() else -1)
	mm.visible_instance_count = fest


func _rollen(delta: float) -> void:
	knarr_t = maxf(0.0, knarr_t - delta)
	roll_t -= delta
	if wartet.is_empty() or roll_t > 0.0:
		return
	roll_t = 0.45
	_roll(int(wartet.pop_front()))


## Ein Stamm springt von vorn aufs Gestell, rollt nach hinten und stößt an. Ohne eigenen Platz sackt er in die Lücke darunter
func _roll(platz_nr: int) -> void:
	var nr := platz_nr if platz_nr >= 0 else fest - 1
	if nr < 0 or nr >= lagen.size():
		return
	var l := MeshInstance3D.new()
	l.mesh = main.log_mesh
	l.material_override = main.log_mat
	main.station_nodes.truhe.add_child(l)
	lose.append(l)
	var ziel: Vector3 = lagen[nr].origin + (Vector3.ZERO if platz_nr >= 0 else Vector3(0, 0.34, 0))
	var kante := Vector3(ziel.x, ziel.y + 0.04, minf(ziel.z, 1.3 if nr >= 30 or ziel.z > 1.4 else -1.15))
	var start := Vector3(ziel.x, 1.0, -2.7)
	var oben := Vector3(ziel.x, kante.y + 1.1 + maxf(0.0, kante.z), (start.z + kante.z) * 0.5)
	var lage := func(p: Vector3, rollen: float) -> void:
		l.transform = Transform3D(Basis(Vector3.RIGHT, rollen) * lagen[0].basis, p)
	lage.call(start, 0.0)
	var weg := ziel.z - kante.z
	var tw := l.create_tween()
	tw.tween_method(func(t: float): lage.call(start.lerp(oben, t).lerp(oben.lerp(kante, t), t), t * 3.0), 0.0, 1.0, 0.5)
	tw.tween_callback(func(): main.play_sfx("klack", l.global_position, -8.0, 0.7))
	tw.tween_method(func(t: float): lage.call(kante.lerp(ziel, t), 3.0 + weg * t / 0.18), 0.0, 1.0, 0.15 + weg * 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(_stoss.bind(nr, platz_nr >= 0))
	if platz_nr < 0:
		tw.tween_method(func(t: float): lage.call(ziel - Vector3(0, 0.34 * t, 0), 3.0 + weg / 0.18), 0.0, 1.0, 0.3)
	tw.tween_callback(func():
		lose.erase(l)
		l.queue_free())


## Er stößt an: die Stämme in seiner Reihe wackeln nach hinten und zurück. Fast voll: das ganze Gestell knarrt
func _stoss(nr: int, liegt: bool) -> void:
	if regal == null or nr >= regal.instance_count:
		return
	if liegt:
		fest = maxi(fest, nr + 1)
		regal.visible_instance_count = fest
	var ort: Vector3 = main.station_nodes.truhe.global_transform * lagen[nr].origin
	main.play_sfx("kiste", ort, -4.0, 1.25)
	main.chips(ort, Color(0.55, 0.38, 0.22), 4)
	var z0 := lagen[nr].origin.z
	var reihe := range(regal.instance_count).filter(func(i): return i != nr and absf(lagen[i].origin.y - lagen[nr].origin.y) < 0.1 and lagen[i].origin.z > z0 and lagen[i].origin.z < z0 + 1.6)
	var tw := create_tween()
	tw.tween_method(func(t: float):
		for i in reihe:
			if i < regal.instance_count and i < lagen.size():
				regal.set_instance_transform(i, lagen[i].translated(Vector3(0, 0, 0.07 * sin(t * PI) * (1.0 - t)))), 0.0, 1.0, 0.35)
	if voll() >= KNARRT and knarr_t <= 0.0:
		knarren()


func knarren() -> void:
	knarr_t = 1.6
	var sn: Node3D = main.station_nodes.truhe
	main.play_sfx("creak", sn.global_position + Vector3(0, 1.5, 0), 2.0, 0.75)
	var holz := sn.get_children().filter(func(c): return (c is MeshInstance3D and not c in lose) or c.name == "rack_logs" or str(c.name).begins_with("LagerStufe"))
	create_tween().tween_method(func(t: float):
		for c in holz:
			if is_instance_valid(c):
				c.rotation.z = sin(t * 22.0) * 0.022 * (1.0 - t), 0.0, 1.0, 1.5)


# ---------------------------------------------------------------- Fenster (main._fill_truhe)

func fenster(body: Node) -> void:
	var g = main.guistil
	var n: int = main.carry.get(main._my_id(), 0)
	g.kachel(body, "st_holzlager", g.GOLD, "%d von %d Stämmen im Holzlager" % [main.wood_store, main.wood_cap()], "Damit baut ihr: im Bau-Modus [B], an der Werkbank und bei jedem Ausbau.",
		[["%d einlagern" % n, true, func(): main.req_store.rpc_id(1)]] if n > 0 else [], "card_max", -1, true)
	var i := stufe() + 1
	if i >= PLATZ.size():
		g.kachel(body, "st_holzlager", g.GOLD, "Holzlager Stufe %d" % stufe(), "Fertig ausgebaut!", [], "card_max", stufe())
	else:
		var warum := sperre()
		var holz: bool = main.wood_store >= HOLZ[i]
		g.kachel(body, "st_holzlager", g.GOLD, "Ausbauen auf Stufe %d" % i,
			"%s\nPlatz %d → [color=#2f7a1f][b]%d[/b][/color]\nDazu [color=%s][b]%d Holz[/b][/color] aus dem Holzlager" % [tr(NEU[i]), main.wood_cap(), main.wood_cap() - platz() + PLATZ[i], "#2f7a1f" if holz else "#9a3b1e", HOLZ[i]],
			[["Ausbauen" if warum == "" else warum, warum == "" and holz, _ausbauen, preis()]], "card" if warum == "" else "card_off", stufe(), true)
	fk.fuhrpark.kachel(body, "karre")
	g.leiste(body, "Was bringen deine Helfer hierher?")
	g.reiter(body, WAHL, helfer(), func(w: int): req_helfer.rpc_id(1, w))
	g.absatz(g.blatt(body), ["Sie verkaufen alles Holz.", "Den anderen Stamm verkaufen sie. Ist das Lager voll, verkaufen sie alles.", "Ist das Lager voll, verkaufen sie wieder."][helfer()])


func _ausbauen() -> void:
	main.ausbau.bestellen("lagerhaus")
	req_ausbau.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var war := [main.prog.get("lager"), main.money, main.wood_store, main.unlocked_zone]
	main.prog.erase("lager")
	var grund: int = main.wood_cap()
	main.wood_store = 40
	main.money = 0.0
	req_ausbau()
	if stufe() != 0:
		f.append("lagerhaus ausbau ohne geld")
	main.unlocked_zone = main.MAX_ZONE
	for i in range(1, PLATZ.size()):
		if HOLZ[i] > PLATZ[i - 1]:
			f.append("lagerhaus Stufe %d braucht mehr Holz, als reinpasst" % i)
		main.wood_store = HOLZ[i] + 1
		main.money = preis() + 1.0
		req_ausbau()
		if stufe() != i or main.wood_store != 1 or main.money > 1.1 or main.wood_cap() != grund - PLATZ[0] + PLATZ[i]:
			f.append("lagerhaus ausbau %d: %d %d" % [i, stufe(), main.wood_store])
	req_ausbau()
	if stufe() != PLATZ.size() - 1:
		f.append("lagerhaus über die letzte Stufe")
	main.prog["lager"] = {"st": 2}  # wie nach dem Laden: nur der Stand ändert sich
	_process(0.0)
	if gezeigt != 2:
		f.append("lagerhaus zeigt nach dem Laden Stufe %d" % gezeigt)
	main.prog["lager"] = {"st": PLATZ.size() - 1}
	main.prog.erase("hof")
	var ort := ablage()
	var ganz := 0.0  # vier Stämme verkauft, samt Vielfalt-Bonus
	for w in WAHL.size():  # vier Stämme vom Helfer: 0, 2 oder 4 bleiben im Lager, der Rest wird Geld
		req_helfer(w)
		main.wood_store = 0
		var geld: float = main.holzhof.ankunft(1, 4, 100.0, "helfer", ort)
		if w == 0:
			ganz = geld
		if main.wood_store != w * 2 or ganz < 100.0 or absf(geld - ganz * (1.0 - w * 0.5)) > 0.01 or (main._hw_delivery(main._flat(main.FIRE_POS)) == ort) != (w > 0):
			f.append("lagerhaus helfer %d: %d Holz, %.0f Geld" % [w, main.wood_store, geld])
	main.wood_store = main.wood_cap()
	if anteil(4) != 0 or main._hw_delivery(main._flat(main.FIRE_POS)) == ort:
		f.append("lagerhaus voll, Helfer bringen trotzdem")
	main.prog.erase("hof")
	var mm := MultiMesh.new()  # Update 224: vier Stämme mehr, das Regal zeigt am Ende genau den Füllstand
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var alt := [regal, drin, lagen, fest]
	drin = -1
	for h in [10, 14, 9]:
		einraeumen(mm, stapel(h / 40.0), h)
		while not wartet.is_empty():
			_stoss(maxi(0, int(wartet.pop_front())), true)
		if mm.instance_count != stapel(h / 40.0).size() or mm.visible_instance_count != mm.instance_count:
			f.append("lagerhaus einräumen %d: %d von %d" % [h, mm.visible_instance_count, mm.instance_count])
	regal = alt[0]
	drin = alt[1]
	lagen = alt[2]
	fest = alt[3]
	if war[0] == null:
		main.prog.erase("lager")
	else:
		main.prog["lager"] = war[0]
	main.money = war[1]
	main.wood_store = war[2]
	main.unlocked_zone = war[3]
	return f


func posen() -> void:
	var sn: Node3D = main.station_nodes.truhe
	for i in PLATZ.size():
		main.shot_posen.append(["lager_%d" % i, func():
			main.open_overlay("")
			main.prog["lager"] = {"st": i}
			main.wood_store = int(main.wood_cap() * [0.5, 0.8, 0.9, 1.0, 0.65, 1.0][i])
			auffrischen()
			main._fill_racks()
			if zeiger:
				zeiger.position.y = 0.6 + 1.8 * voll()
			main._pose(sn.global_transform * Vector3(-0.9, 0.5, -5.4), sn.global_transform * Vector3(0.1, 1.7, 0), 0.05)])
	for k in 3:  # Update 224: drei Stämme rollen hinein, das volle Gestell knarrt
		main.shot_posen.append(["lager_rollt%d" % k, func():
			main.open_overlay("")
			main.prog["lager"] = {"st": 1}
			auffrischen()
			if k < 2:
				main.wood_store = 60
				main._fill_racks()
				main.wood_store = 66
			else:
				main.wood_store = 146
				main._fill_racks()
				main.wood_store = 150
			main._pose(sn.global_transform * Vector3(-3.4, 0.6, -4.4), sn.global_transform * Vector3(0.0, 1.5, 0), 0.05)
			main._fill_racks()
			await main.get_tree().create_timer([0.35, 1.0, 1.5][k]).timeout])
	main.shot_posen.append(["lager_fenster", func():
		main.prog["lager"] = {"st": 2}
		main.wood_store = 270
		main.money = 1e9
		main.unlocked_zone = 6
		main.open_overlay("truhe")])
	main.shot_posen.append(["lager_helfer", func():
		main.open_overlay("")
		main.wood_store = 100
		main._pose(sn.global_transform * Vector3(-3.5, 0.8, -8.0), sn.global_transform * Vector3(0, 1.4, -1.5), 0.0)
		main.holzhof.ankunft_fx(ablage(), 5, 0.0, 5)
		await main.get_tree().create_timer(0.5).timeout])


# ---------------------------------------------------------------- Pflicht für Module in funktionen.gd: [E] läuft hier über main ("truhe")

func target(_pos: Vector3) -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


func innen_check() -> Array:
	return []
