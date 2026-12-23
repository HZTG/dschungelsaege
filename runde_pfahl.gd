extends Node
## Update 181: der Runden-Pfahl am Lagerfeuer. Ab Runde 2 bekommt er für jede geschaffte Runde einen geschnitzten Kopf dazu,
## und die Wimpel wechseln die Farbe. In den beiden Regalen daneben stehen Andenken: kleine Modelle von allem Großen, das ihr
## in irgendeiner Runde gefunden habt (prog.runde.andenken). [E] zeigt alle Runden in einem Fenster.

const O := preload("res://runde_orte.gd")
const KOEPFE := ["Biber", "Bär", "Eule", "Fuchs", "Affe", "Hahn"]
const KOPF_H := 1.5
const FUSS_H := 0.85
const REGAL_X := 1.95
const MINI := 0.44            # so groß ist ein Andenken

var main: Node
var runde: Node               # runde.gd
var headless := DisplayServer.get_name() == "headless"
var node: Node3D
var kopf: Array = []
var takt := 0.0
var _stand := []              # [Köpfe, Andenken], so steht er gerade da


func koepfe() -> int:
	return clampi(main.season - 1, 0, KOEPFE.size())


func _process(delta: float) -> void:
	takt -= delta
	if takt > 0.0:
		return
	takt = 1.0
	if main == null or not main.in_game or main.prog.is_empty():
		return
	var soll := [main.season, runde.andenken().duplicate()]
	if soll != _stand:
		var neu: bool = not _stand.is_empty() and int(_stand[0]) >= 1 and int(_stand[0]) < main.season
		_stand = soll
		aufstellen(neu)


func _teil(mesh: String, pos: Vector3, eltern: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(O.GLB, mesh)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.visibility_range_end = 160.0
	(eltern if eltern else node).add_child(mi)
	return mi


func _fest(shape: Shape3D, pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	sb.add_child(cs)
	node.add_child(sb)


func aufstellen(neu := false) -> void:
	if node:
		node.name = "AltPfahl"
		node.queue_free()
		node = null
	kopf = []
	var n := koepfe()
	if n < 1:
		return
	node = Node3D.new()
	node.name = "RundenPfahl"
	main.add_child(node)
	node.position = main.LP.ort("RundenPfahl")
	node.rotation.y = main.LP.dreh("RundenPfahl")
	_teil("PfahlFuss", Vector3.ZERO)
	for i in n:
		kopf.append(_teil("PfahlKopf%d" % i, Vector3(0, FUSS_H + i * KOPF_H, 0)))
	var spitze := _teil("PfahlSpitze", Vector3(0, FUSS_H + n * KOPF_H, 0))
	var c := CylinderShape3D.new()
	c.radius = 0.95
	c.height = FUSS_H + n * KOPF_H
	_fest(c, Vector3(0, c.height * 0.5, 0))
	var dinge: Array = runde.andenken()
	for sx in 2:
		var x := REGAL_X * (1.0 if sx else -1.0)
		_teil("PfahlRegal", Vector3(x, 0, 0))
		var b := BoxShape3D.new()
		b.size = Vector3(1.7, 2.2, 0.6)
		_fest(b, Vector3(x, 1.1, 0))
	for i in mini(dinge.size(), 12):
		if O.ANDENKEN.has(dinge[i]):
			_mini(O.ANDENKEN[dinge[i]], Vector3((REGAL_X if i >= 6 else -REGAL_X) + (i % 3 - 1) * 0.5, 1.26 if i % 6 < 3 else 0.54, -0.06))
	var hoch := minf(FUSS_H + n * KOPF_H, 4.4)
	for e in [Vector3(-2.7, 2.0, -0.45), Vector3(2.7, 2.0, -0.45)]:
		var von := Vector3(signf(e.x) * 0.7, hoch, -0.3)
		var w := _teil("PfahlWimpel%d" % ((main.season - 2) % 6), von)
		w.basis = Basis(e - von, Vector3.UP, Vector3(0, 0, 1))
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.visibility_range_end = 70.0
	if neu and not headless:
		_kopf_faellt(kopf[n - 1], spitze)


## Der neue Kopf plumpst von oben auf den Pfahl
func _kopf_faellt(k: Node3D, spitze: Node3D) -> void:
	for e in [k, spitze]:
		var y: float = e.position.y
		e.position.y = y + 14.0
		var tw: Tween = e.create_tween()
		tw.tween_interval(3.0)
		tw.tween_property(e, "position:y", y, 0.9 if e == k else 1.15).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(3.4).timeout
	if is_instance_valid(k):
		main.play_sfx("plumps", k.global_position)
		main.chips(k.global_position, Color(1.0, 0.85, 0.4), 24)


func _mini(mesh: String, unten: Vector3) -> void:
	var mi := _teil(mesh, unten)
	var a: AABB = mi.mesh.get_aabb()
	var gr: float = MINI / maxf(a.size.y, maxf(a.size.x, a.size.z))
	mi.scale = Vector3.ONE * gr
	mi.position = unten - Vector3(a.get_center().x, a.position.y, a.get_center().z) * gr
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 26.0


func ziel() -> bool:
	return node != null and runde.insel.d.schaut(node.position + Vector3(0, 1.5, 0), 3.8, 0.7)


# ================================================================ Fenster

func fenster(body: Node) -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "EURE RUNDEN"
	g.leiste(body, "Runde %d" % main.season)
	var e: Node = main.draussen.ecken
	var r: GridContainer = g.raster(body)
	for p in O.plan(main.season):
		if O.ist_kette(p[0]):
			continue
		if runde.hier_gefunden(p[0]):
			g.kachel(r, "eck_" + p[0], g.GOLD, "✓ " + tr(O.NAMEN[p[0]]), "Gefunden! Es bleibt bis zum Ende dieser Runde stehen.", [], "card_max")
		else:
			g.kachel(r, "item_karte", Color(0.6, 0.55, 0.45), "Etwas Großes", "Es steht irgendwo in Zone %d. Vorher war es noch nie da." % p[1], [])
	var k := O.kette(main.season)
	var teile := 0
	for i in 4:
		teile += int(runde.hier_gefunden(k + str(i + 1)))
	g.kachel(r, "eck_%s%d" % [k, 4 if teile == 4 else 1] if teile > 0 else "f_buch", g.GOLD if teile == 4 else Color(0.6, 0.55, 0.45), tr(O.KETTEN_NAMEN[k]) if teile > 0 else "Eine kleine Geschichte",
		"%d von 4 Teilen gefunden." % teile if teile > 0 else "Sie fängt in Zone 2 an und zieht durch vier Zonen.", [], "card_max" if teile == 4 else "card")
	g.hinweis(body, "%d von %d geheimen Orten in dieser Runde gefunden." % [e.zahl_gefunden(), e.plaetze().size()])
	if main.season < 2:
		return
	g.leiste(body, "Geschaffte Runden")
	r = g.raster(body)
	for i in range(main.season - 1, 0, -1):
		var a: Dictionary = runde.d().alt.get(str(i), {})
		var was: Array = a.get("was", []).map(func(q): return tr(O.NAMEN.get(q, "")))
		var satz: String = tr("%d geheime Orte gefunden.") % int(a.n) if a.has("n") else tr("Der Mega-Baum ist gefallen.")
		g.kachel(r, "eck_pfahl", g.GOLD, tr("Runde %d") % i + ": " + tr(KOEPFE[(i - 1) % KOEPFE.size()]), satz + ("\n" + ", ".join(was) if not was.is_empty() else ""), [])


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f := []
	var saison: int = main.season
	var r: Dictionary = runde.d()
	var merk: Array = r.andenken
	for s in [1, 2, 4, 9]:
		main.season = s
		r.andenken = O.ANDENKEN.keys() if s > 2 else []
		aufstellen()
		if (node != null) != (s > 1) or kopf.size() != koepfe():
			f.append("pfahl runde %d" % s)
	if node and not main.LP.PLAN.has("RundenPfahl"):
		f.append("pfahl platz")
	main.season = saison
	r.andenken = merk
	_stand = []
	aufstellen()
	return f


# ================================================================ Kontrollbilder: --runden oder --runden=uhr,rad,camp

const O_BLICK := {"uhr": [Vector3(3.6, 0, -13.5), Vector3(0, 5.5, 0), 0.2], "rad": [Vector3(4.0, 0, -13.5), Vector3(0, 5.5, 0), 0.2], "rakete": [Vector3(3.4, 0, -13.0), Vector3(0, 4, 0), 0.12], "theater": [Vector3(1.0, 0, -9.5), Vector3(0, 3, 0), 0.1],
	"klang": [Vector3(4.5, 0, -13.5), Vector3(0, 5.5, 0), 0.2], "nuss": [Vector3(3.0, 0, -12.5), Vector3(0, 5, 0), 0.16]}


func posen(nur: PackedStringArray) -> void:
	main.cfg.filme = false
	for r in [2, 3, 4]:
		for p in O.plan(r):
			if nur.is_empty() or p[0] in nur or "gross" in nur and p[0] in O.GROSS or "story" in nur and O.ist_kette(p[0]):
				for teil in ["", "_b"]:
					main.shot_posen.append(["runde_%s%s" % [p[0], teil], _bild.bind(p[0], r, teil != "")])
	if nur.is_empty() or "camp" in nur:
		for r in [2, 7]:
			main.shot_posen.append(["runde_camp%d" % r, _bild_camp.bind(r)])
		main.shot_posen.append(["runde_fenster", func():
			_bild_camp(4)
			main.open_overlay("ins_runden")
			await get_tree().create_timer(1.0).timeout])


func _bild_camp(r: int) -> void:
	main.open_overlay("")
	main.season = r
	main.day_time = 0.45
	runde.d().andenken = O.ANDENKEN.keys() if r > 2 else ["uhr"]
	runde.d().nr = r
	runde.d().alt = {"1": {"n": 14, "was": []}, "2": {"n": 31, "was": ["uhr", "zapf4"]}, "3": {"n": 22, "was": ["rakete"]}}
	_stand = []
	aufstellen()
	_stand = [main.season, runde.andenken().duplicate()]
	main._pose(main.LP.ort("RundenPfahl") + (Vector3(6.4, 0.2, -1.4) if r < 5 else Vector3(9.5, 0.2, -4.5)), main.LP.ort("RundenPfahl"), 0.05 if r < 5 else 0.24)
	await get_tree().create_timer(1.5).timeout


func _bild(art: String, r: int, los: bool) -> void:
	var e: Node = main.draussen.ecken
	main.open_overlay("")
	main.day_time = 0.45
	main.world_event = ""
	main.draussen.klima.force = "trocken"
	main.unlocked_zone = 25
	if main.season != r or e.dinge.is_empty():
		main.season = r
		main.prog["eck"] = {"s": 160}
		e.daten()
		runde.d().nr = r
		e.aufstellen(160)
	var n: Node = e.dinge.filter(func(q): return q.art == art)[0]
	var b: Array = O_BLICK.get(art, [Vector3(1.6, 0, -6.4), Vector3(0, 1.3, 0), -0.02])
	main._pose(n.welt(b[0]), n.welt(b[1]), b[2])
	main.zonen.sofort(n.mitte())
	if n.node == null:
		e.errichten(n.z)
	await get_tree().create_timer(2.0).timeout
	if not los:
		for t in main.stationen._treffer(n.node, main.find_children("*", "MeshInstance3D", true, false), AABB(Vector3(-4.6, 0.4, -4.6), Vector3(9.2, 8.0, 9.2))):
			print("RUNDECHECK %s %s %s" % [art, t.get_path(), n.hier(t.global_position)])
		return
	var warte := 0.7
	match art:
		"uhr":
			n.fx("zug", [7, 0])
			warte = 4.0
		"rad":
			n.v = 0.4
			n.w = 0.4
			await get_tree().create_timer(0.3).timeout
			main.local_player.global_position = n.welt(n.gondel[0].position + Vector3(0, -1.6, 0))
			warte = 1.5
		"rakete":
			n.fx("holz", [3])
			warte = 2.4
		"theater":
			n.fx("vorhang", [0])
			warte = 10.5
		"klang":
			main._pose(n.welt(n.P(100.0, 2.0, n.stufe_y(19) + 0.2)), n.welt(n.P(160.0, 2.0, 5.0)), -0.1)
			n.fx("glocke", [])
			warte = 2.2
		"nuss":
			n.fx("hebel", [3, 0])
			warte = 1.6
		_:
			if n.nummer() == 4:
				n.fx("tipp", [3])
				warte = 2.0
			else:
				n.fx("tipp", [2])
	await get_tree().create_timer(warte).timeout
