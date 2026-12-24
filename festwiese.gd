extends "res://neuort.gd"
## Update 170 Festwiese an der Südstraße: drei Camp-Tage lang steht hier der Zirkus (zirkus.gd), danach ist die Wiese leer,
## dann kommt für einen Tag der Holzfäller-Wettkampf (wettkampf.gd). Die Tafel sagt immer, was heute ist und was als Nächstes kommt.
## Beide Spiele laufen mit einem Knopf ([E], Linksklick, großer Knopf am Handy). Springen bricht ab.
## Daten: main.prog.fest170 {t0: erster Tag, zb: {Nummer: [Güte, Name]}, w: {tag, p: {Name: [Punkte x3]}, fertig: [Name]}, siege: {Name: n}}

const GLB170 := "festwiese"
const RUNDE := ["zirkus", "zirkus", "zirkus", "", "", "wett", ""]
const TAFEL := Vector3(5.2, 0, -6.6)

## Knopf und Anzeige aus spassort.gd benutzen
class Knopf extends "res://spassort.gd":
	var f: Node
	func taste() -> String:
		return f.taste()
	func druck(an: bool) -> void:
		f.druck(an)
	func malen(c: Control, g: Vector2) -> void:
		var s: Node = f.spielt()
		if s:
			s.malen(c, g, self)


var zirkus: Node
var wett: Node
var knopf: Node
var zwang := ""              # nur für Bilder und Tests
var war := "?"
var tafel: Label3D
var tafel_t := 0.0


func _init() -> void:
	_init_ort(6)
	titel = "Festwiese"
	neu_text = "Hier wechseln sich der Zirkus und der Holzfäller-Wettkampf ab."
	icon = "zk_hut"
	PLATZ = AABB(Vector3(-7.0, 0.1, -8.0), Vector3(14.0, 8.0, 16.0))


func bauen() -> void:
	zirkus = preload("res://zirkus.gd").new()
	wett = preload("res://wettkampf.gd").new()
	knopf = Knopf.new()
	for x in [[zirkus, "Zirkus"], [wett, "Wettkampf"], [knopf, "Knopf"]]:
		x[0].name = x[1]
		x[0].main = main
		x[0].fk = fk
		x[0].f = self
		add_child(x[0])


func fest() -> Dictionary:
	return main.prog.get("fest170", {})


func tag() -> int:
	return int(main.draussen.klima.tage())


## Was steht heute auf der Wiese? "zirkus", "wett" oder "" (in: so viele Tage später)
func heute(in_: int = 0) -> String:
	if zwang != "":
		return zwang
	if not fest().has("t0"):
		return ""
	return RUNDE[posmod(tag() - int(fest().t0) + in_, RUNDE.size())]


func _host(delta: float) -> void:
	if not fest().has("t0"):
		main.prog["fest170"] = {"t0": tag()}
		main.sync_prog.rpc(main.prog)
	zirkus.host(delta)
	wett.host(delta)


## Wer dazukommt, sieht, wer gerade auftritt oder im Wettkampf ist
func fuer_neue(id: int) -> void:
	if not zirkus.kuer.is_empty():
		zirkus.los_fx.rpc_id(id, zirkus.kuer.p, zirkus.kuer.n, zirkus.kuer.a)
	for d in 3:
		if wett.wer[d] != 0:
			wett.start_fx.rpc_id(id, d, wett.wer[d])


func _ort() -> void:
	var n: Node3D = fk.teil(node, GLB170, "FestTafel", TAFEL, -0.25)
	tafel = fk.schild(n, "", Vector3(0, 1.4, -0.06), 27, Color(0.28, 0.16, 0.07))
	tafel.line_spacing = -2.0
	tafel.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # Zeilen sind schon übersetzt, Namen bleiben
	tafel.visibility_range_end = 45.0
	fk.kollision(node, [[Vector3(2.6, 2.4, 0.3), TAFEL + Vector3(0, 1.2, 0)]])
	zirkus.bauen(node)
	wett.bauen(node)


func _takt(delta: float) -> void:
	var h := heute()
	if h != war:
		var erst := war == "?"
		war = h
		zirkus.zeigen(h == "zirkus")
		wett.zeigen(h == "wett")
		_roden_()
		if not headless and not erst and fk.nah(node, 60.0):
			melde(welt(Vector3(0, 1.5, 0)), Color(0.9, 0.3, 0.25), "bumm")
	tafel_t -= delta
	if tafel_t <= 0.0 and not headless:
		tafel_t = 2.0
		tafel.text = main.SPRACHE.verdecken(_tafel_text())
	knopf.schau_zeigen(spielt() != null and not headless, 620.0, 150.0)


func _roden_() -> void:
	if multiplayer.is_server():
		fk._roden(node, PLATZ)


func _tafel_text() -> String:
	if heute() == "wett":
		return wett.tafel_text()
	var z := tr("FESTWIESE") + "\n\n"
	if heute() == "zirkus":
		return z + tr("Heute: Zirkus Banani!") + "\n" + tr("Wer mag, tritt selbst auf.") + "\n\n" + zirkus.beste()
	for i in range(1, RUNDE.size()):
		if heute(i) != "":
			return z + tr("Heute ist hier Ruhe.") + "\n\n" + tr("Zirkus" if heute(i) == "zirkus" else "Holzfäller-Wettkampf") + "\n" + tr("kommt morgen!" if i == 1 else "kommt in %d Tagen.") % ([] if i == 1 else [i])
	return z


func _nah(delta: float) -> void:
	if heute() == "zirkus":
		zirkus.nah(delta)
	elif heute() == "wett":
		wett.nah(delta)


# ---------------------------------------------------------------- Spielen

## Spielt der eigene Spieler gerade? Dann das Spiel
func spielt() -> Node:
	if node == null:
		return null
	return zirkus if zirkus.ich_dran() else (wett if wett.ich_dran() else null)


func taste() -> String:
	var s := spielt()
	return s.taste() if s else ""


func druck(an: bool) -> void:
	var s := spielt()
	if s:
		s.druck(an)


## player.gd: hält den eigenen Spieler auf der Bühne, am Stamm oder auf dem Balken fest
func haelt(p: CharacterBody3D) -> bool:
	var s := spielt()
	if s == null:
		return false
	p.global_position = welt(s.steht())
	p.velocity = Vector3.ZERO
	fk.team.quatsch._blick(p)
	if Input.is_action_just_pressed("jump") and p._playing():
		s.req_ab.rpc_id(1)
	return true


## player.gd: Körperhaltung, auch für die Mitspieler
func haltung(p: Node3D) -> void:
	if node:
		zirkus.pose(p)
		wett.pose(p)


func target(p: Vector3) -> Array:
	if headless or node == null or not fk.nah(node, 13.0):
		return []
	var s := spielt()
	if s:
		return ["spiel", 0]
	if fk.schaut(welt(TAFEL + Vector3(0, 1.4, 0)), 3.6, 0.88):
		return ["tafel", 0]
	return zirkus.target(p) if heute() == "zirkus" else (wett.target(p) if heute() == "wett" else [])


func prompt(z: Array) -> String:
	if z[0] in ["spiel", "takt"]:  # takt: interact.gd, solange hier jemand spielt
		return "Springen hört auf"
	if z[0] == "tafel":
		return "Hier steht, was auf der Festwiese los ist"
	return zirkus.prompt(z) if heute() == "zirkus" else wett.prompt(z)


func use(z: Array) -> void:
	if z[0] in ["spiel", "takt", "tafel"]:
		return
	if heute() == "zirkus":
		zirkus.use(z)
	else:
		wett.use(z)


func fuellen() -> void:
	zirkus.fuellen()


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("fest170")
	var alt_w := [main.money, main.prog.get("tag_limit")]
	main.prog["fest170"] = {"t0": tag()}
	var l := range(RUNDE.size()).map(func(i): return heute(i))
	if l != Array(RUNDE) or heute(RUNDE.size()) != "zirkus":
		f.append("festwiese Tage %s" % str(l))
	f.append_array(zirkus.selbsttest())
	f.append_array(wett.selbsttest())
	print("MP festwiese.gd:223 ", main.money)
	main.money = alt_w[0]
	if alt_w[1] == null:
		main.prog.erase("tag_limit")
	else:
		main.prog["tag_limit"] = alt_w[1]
	if alt == null:
		main.prog.erase("fest170")
	else:
		main.prog["fest170"] = alt
	return f


func posen() -> void:
	zirkus.posen()
	wett.posen()
