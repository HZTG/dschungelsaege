extends Node
## Update 181: der Runden-Chor am Platz. Ab Runde 2 steht dort ein offenes Holzhaus mit Regalen. Für jede geschaffte Runde setzt sich
## ein geschnitzter Kopf aufs Dach (bis zur Pyramide aus sechs), und die Borte unterm Dach wechselt die Farbe. In den Regalen stehen
## Andenken: kleine Modelle von allem Großen, das ihr in irgendeiner Runde gefunden habt (prog.runde.andenken).
## Die Köpfe singen einen Kanon, jeder setzt später ein: jeden Morgen und bei [E]. [E] zeigt auch alle Runden in einem Fenster.

const O := preload("res://runde_orte.gd")
const KOEPFE := ["Biber", "Bär", "Affe", "Eule", "Fuchs", "Hahn"]
const MODELL := [0, 1, 4, 2, 3, 5]      # PfahlKopf0 bis 5 in runden.glb: erst die ohne spitze Ohren, darauf sitzt die nächste Reihe
const DACH := 2.43
const KOPF := 0.8             # Größe eines Kopfes (Modell 1,5 m)
const SITZ := [Vector3(1.47, 0, 0), Vector3(0, 0, 0), Vector3(-1.47, 0, 0), Vector3(0.78, 1.2, 0), Vector3(-0.78, 1.2, 0), Vector3(0, 2.86, 0)]
const MINI := 0.6             # so groß ist ein Andenken
## Update 187: eigener Kanon. Vier Zeilen zu acht Schlägen, alle über denselben Akkorden (C C F F C G G C), darum passen sie übereinander
const LIED := [4, 7, 9, 5, 4, 2, -1, 0, 12, 12, 9, 7, 11, 14, 12, 7, 9, 7, 4, 5, 7, 9, 5, 4, 2, 4, 5, 2, 4, 0, 0, 5, 5, 0, -5, 0]
const DAUER := [1, 1, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 1, 0.5, 0.5, 0.5, 0.5, 1, 1, 1, 1, 1, 1, 2, 1]
const TAKT := 0.42
const EINSATZ := 8.0          # Schläge, bis die nächste Stimme dazukommt
const LAGE := [0, -12, 12, 0, 12, -12]

var main: Node
var runde: Node               # runde.gd
var headless := DisplayServer.get_name() == "headless"
var node: Node3D
var kopf: Array = []
var takt := 0.0
var _stand := []              # [Runde, Andenken], so steht er gerade da
var stimmen: Array = []       # je Kopf [Note, wartet noch s]
var morgen := false
var sing_ms := -99999


func koepfe() -> int:
	return clampi(main.season - 1, 0, KOEPFE.size())


func _process(delta: float) -> void:
	if not stimmen.is_empty():
		_singen(delta)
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
	var frueh: bool = main.day_time > 0.27 and main.day_time < 0.4
	if frueh and not morgen and node and not headless:
		_los()
	morgen = frueh


func _teil(mesh: String, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(O.GLB, mesh)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.visibility_range_end = 160.0
	node.add_child(mi)
	return mi


func _fest(groesse: Vector3, pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = groesse
	cs.shape = b
	cs.position = pos
	sb.add_child(cs)
	node.add_child(sb)


func aufstellen(neu := false) -> void:
	if node:
		node.name = "AltChor"
		node.queue_free()
		node = null
	kopf = []
	stimmen = []
	var n := koepfe()
	if n < 1:
		return
	node = Node3D.new()
	node.name = "RundenChor"
	main.add_child(node)
	node.position = main.LP.ort("RundenChor")
	node.rotation.y = main.LP.dreh("RundenChor")
	_teil("ChorHaus", Vector3.ZERO)
	_teil("ChorBorte%d" % ((main.season - 2) % 6), Vector3.ZERO).visibility_range_end = 90.0
	main.draussen.schild("RUNDEN-CHOR", node, Vector3(0, 2.36, -0.78), 60, Color(0.3, 0.16, 0.07), PI).visibility_range_end = 45.0
	for i in n:
		var k := _teil("PfahlKopf%d" % MODELL[i], Vector3(0, DACH, 0.05) + SITZ[i])
		k.scale = Vector3.ONE * KOPF
		kopf.append(k)
	if n >= 6:
		_teil("ChorNest", Vector3(0, DACH + 2.36, 0.05))
	_fest(Vector3(4.6, 2.4, 0.9), Vector3(0, 1.2, 0.1))
	_fest(Vector3(4.4 if n >= 3 else 1.2 + 1.5 * (n - 1), 1.2, 0.9), Vector3(0.0 if n >= 3 else 1.47 - 0.735 * (n - 1), DACH + 0.6, 0.05))
	var dinge: Array = runde.andenken()
	for i in mini(dinge.size(), 10):
		if O.ANDENKEN.has(dinge[i]):
			_mini(O.ANDENKEN[dinge[i]], Vector3(1.68 - (i % 5) * 0.84, 1.28 if i < 5 else 0.54, 0.0))
	if neu and not headless:
		_kopf_faellt(kopf[n - 1])


## Der neue Kopf plumpst von oben auf seinen Platz, dann singen alle
func _kopf_faellt(k: Node3D) -> void:
	var y: float = k.position.y
	k.position.y = y + 14.0
	var tw := k.create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(k, "position:y", y, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(3.4).timeout
	if not is_instance_valid(k):
		return
	main.play_sfx("plumps", k.global_position)
	main.chips(k.global_position, Color(1.0, 0.85, 0.4), 24)
	await get_tree().create_timer(1.6).timeout
	if is_instance_valid(k):
		_los()


func _mini(mesh: String, unten: Vector3) -> void:
	var mi := _teil(mesh, unten)
	var a: AABB = mi.mesh.get_aabb()
	var gr: float = MINI / maxf(a.size.y, maxf(a.size.x, a.size.z))
	mi.scale = Vector3.ONE * gr
	mi.position = unten - Vector3(a.get_center().x, a.position.y, a.get_center().z) * gr
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 30.0


# ================================================================ Singen

@rpc("any_peer", "call_local", "reliable")
func req_singen() -> void:
	var p: Node3D = main._player(main._sender())
	if not multiplayer.is_server() or koepfe() < 1 or p == null or main._flat(p.global_position).distance_to(main.LP.ort("RundenChor")) > 9.0 or Time.get_ticks_msec() - sing_ms < 20000:
		return
	sing_ms = Time.get_ticks_msec()
	sing_fx.rpc()


@rpc("authority", "call_local", "reliable")
func sing_fx() -> void:
	if not headless:
		_los()


func _los() -> void:
	stimmen = []
	for i in kopf.size():
		stimmen.append([0, i * EINSATZ * TAKT])


func _singen(delta: float) -> void:
	var laeuft := false
	for i in stimmen.size():
		var s: Array = stimmen[i]
		if s[0] >= LIED.size() or i >= kopf.size() or not is_instance_valid(kopf[i]):
			continue
		laeuft = true
		s[1] -= delta
		if s[1] > 0.0:
			continue
		var k: Node3D = kopf[i]
		main.play_sfx("marimba", k.global_position, -7.0, pow(2.0, (LIED[s[0]] + LAGE[i]) / 12.0) * 0.9)
		s[1] += float(DAUER[s[0]]) * TAKT
		s[0] += 1
		var tw := k.create_tween()
		tw.tween_property(k, "scale", Vector3(0.94, 1.1, 0.94) * KOPF, 0.07)
		tw.tween_property(k, "scale", Vector3.ONE * KOPF, 0.14)
		k.rotation.y = 0.12 * (1.0 if int(s[0]) % 2 else -1.0)
	if not laeuft:
		stimmen = []


func ziel() -> bool:
	return node != null and runde.insel.d.schaut(node.position + Vector3(0, 1.5, 0), 4.2, 0.7)


# ================================================================ Fenster

func fenster(body: Node) -> void:
	var g: Node = main.guistil
	main.overlay_title.text = "EURE RUNDEN"
	g.leiste(body, "Runde %d" % main.season)
	var e: Node = main.draussen.ecken
	var r: GridContainer = g.raster(body)
	var j: String = runde.wuchs.jahr()
	if j != "":
		g.kachel(r, "eck_jahr_" + j, g.GOLD, runde.wuchs.ARTEN[j][0], runde.wuchs.ARTEN[j][1], [])
	for p in O.jetzt(main):
		if O.ist_kette(p[0]):
			continue
		if runde.hier_gefunden(p[0]):
			g.kachel(r, "eck_" + p[0], g.GOLD, "✓ " + tr(O.NAMEN[p[0]]), "Gefunden! Es bleibt bis zum Ende dieser Runde stehen.", [], "card_max")
		elif p[0] in O.ERINNERN:
			g.kachel(r, "item_karte", Color(0.6, 0.55, 0.45), "Etwas, das euch kennt", "Es steht irgendwo in Zone %d. Es erinnert sich an eure letzte Runde." % p[1], [])
		else:
			g.kachel(r, "item_karte", Color(0.6, 0.55, 0.45), "Etwas Großes", ("Es steht irgendwo in Zone %d. Ihr kennt es aus einer früheren Runde." if O.schon_da(p[0], main.season) else "Es steht irgendwo in Zone %d. Vorher war es noch nie da.") % p[1], [])
	var k := O.kette(main.season)
	var teile := 0
	for i in 4:
		teile += int(runde.hier_gefunden(k + str(i + 1)))
	g.kachel(r, "eck_%s%d" % [k, 4 if teile == 4 else 1] if teile > 0 else "f_buch", g.GOLD if teile == 4 else Color(0.6, 0.55, 0.45), tr(O.KETTEN_NAMEN[k]) if teile > 0 else "Eine kleine Geschichte",
		"%d von 4 Teilen gefunden." % teile if teile > 0 else "Sie fängt in Zone 2 an und zieht durch vier Zonen.", [], "card_max" if teile == 4 else "card")
	var sp: Node = main.draussen.spaet
	for z in sp.EREIGNISSE:  # Runde 207: sie gehen in jeder neuen Runde noch einmal auf
		if main.season >= 2 and main.prog.get("spaet", {}).get("wd", {}).has(str(z)):
			var offen: bool = int(sp.dinge[z].wd()[0]) >= 0
			g.kachel(r, "sz_%d" % z, Color(0.6, 0.55, 0.45) if offen else g.GOLD, ("" if offen else "✓ ") + tr(sp.DINGE[z][1]), "In Zone %d hat sich etwas Neues getan. Fällt dort Bäume, dann geht es los." % sp.zn(z) if offen else "Geschafft! In der nächsten Runde passiert hier wieder etwas.", [], "card" if offen else "card_max")
	g.hinweis(body, "%d von %d geheimen Orten in dieser Runde gefunden." % [e.zahl_gefunden(), e.plaetze().size()])
	if main.season < 2:
		return
	var zl: Node = main.funktionen.zonenleute
	var freunde: Array = main.prog.get("zf", {}).keys().map(func(k): return int(k)).filter(zl.freund)
	if not freunde.is_empty():  # Runde 207
		g.leiste(body, "Alte Freunde melden sich")
		r = g.raster(body)
		for z in freunde:
			var da: bool = zl.zu_ende(z)
			g.kachel(r, "zl_%d" % z, g.GOLD if da else Color(0.6, 0.55, 0.45), ("✓ " if da else "") + tr(zl.LEUTE[z].n), "Ihr habt geholfen. Jetzt ist die Welt wieder in Ordnung." if da else "Braucht euch in Zone %d noch einmal." % z, [], "card_max" if da else "card")
	g.leiste(body, "Geschaffte Runden")
	r = g.raster(body)
	for i in range(main.season - 1, 0, -1):
		var a: Dictionary = runde.d().alt.get(str(i), {})
		var was: Array = a.get("was", []).map(func(q): return tr(O.NAMEN.get(q, "")))
		var satz: String = tr("%d geheime Orte gefunden.") % int(a.n) if a.has("n") else tr("Der Mega-Baum ist gefallen.")
		g.kachel(r, "eck_chor", g.GOLD, tr("Runde %d") % i + ": " + tr(KOEPFE[(i - 1) % KOEPFE.size()]), satz + ("\n" + ", ".join(was) if not was.is_empty() else ""), [])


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
			f.append("chor runde %d" % s)
	if node and not main.LP.PLAN.has("RundenChor"):
		f.append("chor platz")
	if range(2, 4).any(func(s): return O.plan(s).any(func(p): return p[0] in O.GROSS + O.SPAET and O.schon_da(p[0], s))) or not O.SPAET.any(func(a): return O.schon_da(a, 4)) or O.plan(5).any(func(p): return p[0] in O.GROSS and not O.schon_da(p[0], 5)):
		f.append("chor schon da")
	main.season = saison
	r.andenken = merk
	_stand = []
	aufstellen()
	return f


# ================================================================ Kontrollbilder: --runden oder --runden=kaugummi,rad,camp

const O_BLICK := {"kaugummi": [Vector3(1.0, 0, -11.5), Vector3(0, 5, 0), 0.2], "rad": [Vector3(4.0, 0, -13.5), Vector3(0, 5.5, 0), 0.2], "rakete": [Vector3(3.4, 0, -13.0), Vector3(0, 4, 0), 0.12], "theater": [Vector3(1.0, 0, -9.5), Vector3(0, 3, 0), 0.1],
	"klang": [Vector3(-1.5, 0, -10.5), Vector3(0, 5.5, 0), 0.2], "nuss": [Vector3(3.0, 0, -12.5), Vector3(0, 5, 0), 0.16],
	"altlager": [Vector3(0.6, 0, -8.6), Vector3(0, 1.2, 0), -0.02], "museum": [Vector3(1.4, 0, -8.2), Vector3(0, 2.0, 0), 0.05], "kenner": [Vector3(1.6, 0, -9.6), Vector3(0, 3.4, 0), 0.14]}


func posen(nur: PackedStringArray) -> void:
	main.cfg.filme = false
	for r in [2, 3, 4]:
		for p in O.plan(r):
			if nur.is_empty() or p[0] in nur or "gross" in nur and p[0] in O.GROSS or "story" in nur and O.ist_kette(p[0]) or "erinnern" in nur and p[0] in O.ERINNERN and r == 2:
				for teil in ["", "_b"]:
					main.shot_posen.append(["runde_%s%s" % [p[0], teil], _bild.bind(p[0], r, teil != "")])
	if nur.is_empty() or "jahr" in nur:
		runde.wuchs.posen()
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
	runde.d().andenken = O.ANDENKEN.keys() if r > 2 else ["kaugummi"]
	runde.d().nr = r
	runde.d().alt = {"1": {"n": 14, "was": []}, "2": {"n": 31, "was": ["kaugummi", "zapf4"]}, "3": {"n": 22, "was": ["rakete"]}}
	_stand = []
	aufstellen()
	_stand = [main.season, runde.andenken().duplicate()]
	main._pose(main.LP.ort("RundenChor") + (Vector3(5.0, 0.2, 1.2) if r < 5 else Vector3(7.0, 0.2, 2.4)), main.LP.ort("RundenChor"), 0.06 if r < 5 else 0.2)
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
		runde.d().erinn = {"nr": 1, "w": "Ada", "h": 14.0, "b": 812, "tag": 0, "l": [["Ada", 402, 0, 0, 0, 0, 0], ["Bo", 251, 0, 0, 0, 0, 0], ["Kim", 159, 0, 0, 0, 0, 0]]}
		e.aufstellen(160)
	var n: Node = e.dinge.filter(func(q): return q.art == art)[0]
	var b: Array = O_BLICK.get(art, [Vector3(1.6, 0, -6.4), Vector3(0, 1.3, 0), -0.02])
	main._pose(n.welt(b[0]), n.welt(b[1]), b[2])
	main.zonen.sofort(n.mitte())
	if n.node == null:
		e.errichten(n.z)
	await get_tree().create_timer(2.0).timeout
	main.funktionen.wegvogel.aus()
	for q in main.get_children():  # Meldungen stehen sonst mitten im Bild
		if q is CanvasLayer and q != main.overlay_layer:
			q.visible = false
	if not los:
		for t in main.stationen._treffer(n.node, main.find_children("*", "MeshInstance3D", true, false), AABB(Vector3(-4.6, 0.4, -4.6), Vector3(9.2, 8.0, 9.2))):
			print("RUNDECHECK %s %s %s" % [art, t.get_path(), n.hier(t.global_position)])
		return
	var warte := 0.7
	match art:
		"kaugummi":
			n.fx("mampf", [true, 1, 3])
			warte = 5.6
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
		"altlager":
			n.fx("ab", [0])
			n.fx("ab", [2])
			n.fx("ab", [1])
			warte = 1.5
		"museum":
			n.fx("zeig", [1])
			warte = 2.0
		"kenner":
			n.fx("falsch", [1, 0, 0])
			warte = 0.8
		_:
			if n.nummer() == 4:
				n.fx("tipp", [3])
				warte = 2.0
			else:
				n.fx("tipp", [2])
	await get_tree().create_timer(warte).timeout
