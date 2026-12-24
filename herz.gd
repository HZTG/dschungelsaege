extends "res://spaet_ding.gd"
## megawelt186: Grundgerüst für die fünf Wurzeln vom Mega-Baum (herz_ranken, herz_rinnen, herz_klopfen, herz_stuetzen, herz_turm).
## Jede hat eine eigene Aufgabe. Danach geht ihre Herzkammer auf, und wer hineingreift, holt den Herzsplitter fürs ganze Team.
## spaetzonen.gd stellt sie hin und verteilt die Nachrichten (Schlüssel 202, 207, 212, 217, 222).
## Stand: prog.mw.a {"0": {"d": [Fortschritt je Teil 0..1], "f": 1 = Kammer offen}}, gefunden: prog.herz [Kapitel 0 bis 4], prog.herz_wer {"0": Name}

const MW := "res://models/megawurzel.glb"
const TEAM := 0.6            # jeder weitere Mitspieler in der Nähe bringt so viel mehr Arbeit mit
const LOHN_HERZ := 30.0      # x Holzwert der Zone
const NAH := 26.0

var klappen: Array = []
var splitter: MeshInstance3D
var kammer_l := Transform3D.IDENTITY   # wo die Herzkammer steht (lokal)
var auf := 0.0
var krach_t := 0.0


# ---------------------------------------------------------------- füllen die Kinder aus

func teile_zahl() -> int:
	return 1


## [Titel, was zu tun ist] für Hinweise und das Notizbuch
func aufgabe() -> String:
	return ""


## Körper mit der Axt (player.gd): {"pos", "r", "sperre": Satz oder ""} oder {} = gerade nichts
func ziel_axt(_i: int) -> Dictionary:
	return {}


## Host: ein gültiger Hieb, sek = so viele Sekunden Arbeit stecken darin
func hieb(_p: int, _i: int, _sek: float) -> void:
	pass


# ---------------------------------------------------------------- Stand

func kapitel() -> int:
	return (z % 100) / 5


func welt_() -> Node:
	return sp.d.megawelt


func mein() -> Dictionary:
	return main.prog.get("mw", {}).get("a", {}).get(str(kapitel()), {})


## Host: zum Schreiben
func meins() -> Dictionary:
	var a: Dictionary = welt_().daten().a
	if not a.has(str(kapitel())):
		var d := []
		d.resize(teile_zahl())
		d.fill(0.0)
		a[str(kapitel())] = {"d": d, "f": 0}
	return a[str(kapitel())]


func teil_ist(i: int) -> float:
	var d: Array = mein().get("d", [])
	return float(d[i]) if i < d.size() else 0.0


func summe() -> float:
	var s := 0.0
	for i in teile_zahl():
		s += clampf(teil_ist(i), 0.0, 1.0)
	return s


func offen() -> bool:
	return int(mein().get("f", 0)) == 1 or gefunden()


func gefunden() -> bool:
	return kapitel() in welt_().herzen()


func leute() -> int:
	var n := 0
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(mitte()) < 40.0:
			n += 1
	return maxi(1, n)


func arbeit() -> float:
	return 1.0 + TEAM * (leute() - 1)


## Host: Teil i ist um sek Sekunden weiter, gesamt = Sekunden allein. true = jetzt fertig
func weiter(i: int, sek: float, gesamt: float) -> bool:
	var d: Array = meins().d
	if float(d[i]) >= 1.0:
		return false
	d[i] = minf(1.0, float(d[i]) + sek / gesamt / arbeit())
	sp.fx.rpc(z, "teil", [i, d[i]])
	if float(d[i]) >= 1.0:
		main.sync_prog.rpc(main.prog)
		if d.all(func(x): return float(x) >= 1.0):
			geschafft()
		return true
	return false


## Host
func geschafft() -> void:
	if int(meins().f) == 1:
		return
	meins()["f"] = 1
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "Die Herzkammer ist offen! Darin steckt etwas vom Mega-Baum.")
	sp.fx.rpc(z, "auf", [])


func bitte(p: int, was: String, _i: int) -> void:
	if was == "herz" and offen() and not gefunden() and bei(p, welt(kammer_l * Vector3(0, 0, -1.4)), 6.0):
		welt_().gefunden_von(kapitel(), p, LOHN_HERZ * main.zone_value(z % 100) * main.mill_mult())


func stand() -> Array:
	return []


func fx(was: String, d: Array) -> void:
	match was:
		"teil":
			if not multiplayer.is_server():
				var a: Dictionary = meins()
				a.d[int(d[0])] = float(d[1])
			if node:
				teil_fx(int(d[0]), float(d[1]))
		"auf":
			if not multiplayer.is_server():
				meins()["f"] = 1
			if node:
				ton("creak", welt(kammer_l.origin), 4.0, 0.6)
				ton("sz_stern", welt(kammer_l.origin), 2.0, 0.8)
				main._shake_near(mitte(), 0.5, 40.0)
				main.confetti_at(welt(kammer_l * Vector3(0, 2.4, -1.2)))
				zeigen()


func teil_fx(_i: int, _x: float) -> void:
	pass


# ---------------------------------------------------------------- Bauen

func mteil(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(MW, mesh, pos, ry, eltern)


## Körper, den die Axt trifft
func axt_ziel(i: int, r: float, h: float, pos: Vector3, eltern: Node3D = null) -> CollisionShape3D:
	var c := rohr(r, h, pos, eltern)
	c.get_parent().set_meta("herz_id", z * 100 + i)
	return c


func kammer(pos: Vector3, ry: float) -> void:
	kammer_l = Transform3D(Basis(Vector3.UP, ry), pos)
	var k := Node3D.new()
	k.transform = kammer_l
	node.add_child(k)
	mteil("Kammer", Vector3.ZERO, 0.0, k)
	rohr(1.25, 2.6, Vector3(0, -0.1, 0.25), k)
	klappen = []
	for i in 3:
		var g := Node3D.new()
		g.basis = Basis(Vector3.BACK, i * TAU / 3.0)
		g.position = Vector3(0, 1.35, -0.82) + g.basis * Vector3(0, -0.92, 0)
		k.add_child(g)
		klappen.append(mteil("Klappe%d" % i, Vector3.ZERO, 0.0, g))
	splitter = mteil("Splitter%d" % kapitel(), Vector3(0, 1.35, -0.62), 0.0, k)
	auf = 1.0 if offen() else 0.0
	_klappen()
	var l := licht(pos + kammer_l.basis * Vector3(0, 1.4, -1.6), Color(1, 0.72, 0.3), 8.0, 2.2)
	l.visible = false


func _klappen() -> void:
	for k in klappen:
		k.rotation.x = -2.0 * ease(auf, 0.5)


func zeigen() -> void:
	if splitter:
		splitter.visible = offen() and not gefunden()


func nah(delta: float) -> void:
	var soll := 1.0 if offen() else 0.0
	if auf != soll:
		auf = move_toward(auf, soll, delta * 0.7)
		_klappen()
	if splitter and splitter.visible:
		splitter.rotation.y = uhr * 1.1
		splitter.position.y = 1.35 + sin(uhr * 2.0) * 0.07


func target() -> Array:
	if offen() and not gefunden() and schaut(welt(kammer_l * Vector3(0, 1.35, -0.8)), 4.6, 0.7):
		return ["herz"]
	return []


func prompt(_t: Array) -> String:
	return "[E] Herzsplitter herausholen"


func use(t: Array) -> void:
	sp.req.rpc_id(1, z, t[0], int(t[1]) if t.size() > 1 else 0)


## Prüf-Spieler und Selbsttest: alles auf einmal
func sofort_fertig() -> void:
	var d: Array = meins().d
	for i in d.size():
		d[i] = 1.0
	geschafft()


func selbsttest() -> Array:
	var f := []
	var m := welt_()
	var alt: Dictionary = main.prog.get("mw", {}).duplicate(true)
	var h0: Array = m.herzen().duplicate()
	var w0: Dictionary = main.prog.get("herz_wer", {}).duplicate()
	var geld: float = main.money
	var wo_: Vector3 = main.local_player.global_position
	main.prog["herz"] = []
	m.daten().a.erase(str(kapitel()))
	if offen() or gefunden():
		f.append("herz %d ist schon offen" % z)
	bitte(1, "herz", 0)
	if gefunden():
		f.append("herz %d ohne Aufgabe" % z)
	main.local_player.global_position = mitte() + Vector3(0, 0.5, 0)
	f.append_array(probe())
	if not offen():
		f.append("herz %d: Aufgabe geht nicht auf %s" % [z, mein()])
	main.local_player.global_position = mitte() + Vector3(0, 0.5, 60)
	bitte(1, "herz", 0)
	if gefunden():
		f.append("herz %d von weitem" % z)
	main.local_player.global_position = welt(kammer_l * Vector3(0, 0.5, -1.6))
	bitte(1, "herz", 0)
	bitte(1, "herz", 0)
	if m.herzen() != [kapitel()] or main.prog.get("herz_wer", {}).get(str(kapitel()), "") == "":
		f.append("herz %d nicht gefunden: %s" % [z, m.herzen()])
	main.prog["mw"] = alt
	main.prog["herz"] = h0
	main.prog["herz_wer"] = w0
	print("MP herz.gd:261 ", main.money)
	main.money = geld
	main.local_player.global_position = wo_
	return f


## Kinder: die Aufgabe einmal ganz lösen
func probe() -> Array:
	return []
