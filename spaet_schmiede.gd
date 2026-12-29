extends "res://spaet_ereignis.gd"
## Update 165, Zone 23: die Sternen-Schmiede. Feuer anfachen, einen Stern vom Himmel rufen, schmieden: der Himmel feiert mit
## einem Sternenregen, und jeder bekommt Sternen-Stiefel (Werkzeug: nach dem Sprung in der Luft bebt die Landung).
## Update 180, danach: Einen Stern rufen, er fällt an den Waldweg. Aufheben, auf den Amboss legen, zusammen schmieden: wer mitgeschlagen
## hat, sucht sich ein Zierteil aus und trägt es am Körper, alle sehen es. Ein Teil je Spieler und Camp-Tag.
## prog.spaet.zier {Name: {"da": [Nummern], "an": Nummer, -1 = keins}}

const REGEN := 40.0
const AMBOSS := Vector3(0, 0, -3.2)
var balg: Node3D
var brocken: Node3D
var stiefel: Node3D
var hammer: Node3D
var feuer: OmniLight3D
var funken: CPUParticles3D
var schnuppen: Array = []
var fall := -1.0
var glut_ := 0.0
const HIEBE := 8
const RUHE_S := 300.0        # so lange wartet ein Stern auf euch
const ZIER := [["Stern-Schnalle", "Sitzt vorne am Gürtel."], ["Mond-Laterne", "Hängt an der Hüfte und leuchtet nachts."], ["Sternen-Glöckchen", "Drei Stück, links an der Hüfte."], ["Schulter-Mond", "Er schläft auf deiner Schulter."],
	["Kleine Planeten", "Drei Stück kreisen um deinen Bauch."], ["Flügel-Stiefel", "Kleine Flügel an beiden Stiefeln."], ["Hüpf-Sternchen", "Es hüpft dir überall hinterher."], ["Sternen-Reifen", "Einer für jeden Arm."]]
const ZIER_BILD := ["zier_0", "zier_1", "zier_2", "zier_3", "zier_4", "zier_5", "zier_6", "zier_7"]
var stern_z := ""            # "", "faellt", "liegt", "getragen", "amboss"
var stern_o := Vector3.ZERO  # wo er liegt
var stern_wer := 0           # wer ihn trägt
var hiebe := 0
var ruhe := 0.0
var geschlagen := {}         # Host: wer mitgeschlagen hat
var darf := {}               # Host: wer sich noch eins aussuchen darf
var ich_darf := false
var stern_n: Node3D
var flug := 0.0
var traegt := {}             # Spieler -> [Nummer, [Knoten]]
var zier_t := 0.0
## Runde 207, neue Runde: dem Mond ist ein Stück abgebrochen. Man schmiedet es wieder rund, aber nur wenn es golden glüht, zählt der Schlag
const MOND := Vector3(-3.4, 0, -1.9)   # ein zweiter kleiner Amboss
const MOND_HIEBE := 8
var mond: Node3D
var mond_licht: OmniLight3D
var mond_p := 0.0            # läuft im Kreis: 0 bis 1, ab HEISS_AB glüht er
const HEISS_AB := 0.6


func kapitel() -> Array:
	return [[6, "Den Blasebalg drücken", "In der alten Schmiede glimmt blaue Glut. Drückt den Blasebalg!", "Das blaue Feuer brennt wieder!"],
		[4, "Auf den Amboss schlagen", "Der Amboss summt. Schlagt darauf, bis ein Stern euch hört!", "Ein Stern ist auf den Amboss gefallen!"],
		[10, "Den Stern schmieden", "Der Stern glüht. Schmiedet etwas daraus!", "Fertig! Der ganze Himmel feiert mit."]]


func werkzeug() -> Array:
	return ["Sternen-Stiefel", "Spring in der Luft noch einmal. Wenn du landest, bebt der Boden und trifft alle Bäume um dich herum."]


func warten() -> String:
	return "Das Feuer braucht Holz. Fällt noch %d Bäume in dieser Zone."


func punkt() -> Vector3:
	return P(62, 3.4, 0.9) if kap() == 0 else AMBOSS + Vector3(0, 1.4, 0)


func bauen() -> void:
	lteil("SchmiedePlatz")
	lteil("Esse", Vector3(0, 0, 1.8))
	lteil("SternAmboss", AMBOSS)
	var b := Node3D.new()
	node.add_child(b)
	b.position = P(62, 3.6, 0.5)
	b.rotation.y = PI + 0.75
	lteil("BalgUnten", Vector3.ZERO, 0.0, b)
	balg = lteil("BalgOben", Vector3(0, 0.55, 0), 0.0, b)
	brocken = lteil("SternBrocken", AMBOSS + Vector3(0, 2.0, 0))
	stiefel = lteil("SternStiefel", AMBOSS + Vector3(0, 1.52, 0), PI)
	hammer = gelenk("SternHammer", AMBOSS + Vector3(1.0, 1.9, 0.2))
	hammer.rotation = Vector3(0, 0, -0.5)
	feuer = licht(Vector3(0, 1.4, 0.2), Color(0.5, 0.65, 1.0), 11.0, 2.0, true)
	funken = staub(Vector3(0, 6.4, 1.8), Color(0.65, 0.8, 1.0), 26, 2.4, Vector3(0, 2.6, 0), 0.4, 0.1)
	schnuppen = []
	for i in 6:
		schnuppen.append(lteil("SternBrocken", Vector3(0, -50, 0)))
		schnuppen[i].visibility_range_end = 400.0
		schnuppen[i].set_meta("t", 0.4 * i)
	rohr(2.1, 5.0, Vector3(0, 0, 1.8))
	rohr(0.85, 1.4, AMBOSS)
	kiste(Vector3(1.3, 1.0, 2.6), P(62, 3.6, 0.5), null, Vector3(0, PI + 0.75, 0))
	glut_ = 1.0 if kap() > 0 else 0.15


func zeigen() -> void:
	brocken.visible = kap() == 2 or fall >= 0.0 or stern_z == "amboss"
	stiefel.visible = kap() >= 3 and stern_z != "amboss"
	an(funken, kap() > 0)


func nah(delta: float) -> void:
	tut_t = maxf(0.0, tut_t - delta)
	glut_ = move_toward(glut_, 1.0 if kap() > 0 else 0.15 + 0.12 * n_tun, delta * 0.6)
	feuer.light_energy = glut_ * (2.4 + 0.4 * sin(uhr * 9.0) + 0.3 * sin(uhr * 23.0))
	balg.rotation.x = -0.4 + 0.4 * sin(clampf(tut_t / 0.35, 0.0, 1.0) * PI) if kap() == 0 else -0.2
	hammer.rotation.z = lerpf(-0.5, 0.9, sin(clampf(tut_t / 0.35, 0.0, 1.0) * PI)) if kap() > 0 else -0.5
	brocken.rotation.y += delta * 0.8
	if fall >= 0.0:
		fall += delta / 1.6
		var k := minf(fall, 1.0)
		brocken.position = AMBOSS + Vector3(-26.0 * (1.0 - k), 2.0 + 60.0 * (1.0 - k), -14.0 * (1.0 - k))
		if fall >= 1.0:
			fall = -1.0
			brocken.position = AMBOSS + Vector3(0, 2.0, 0)
			main._shake_near(mitte(), 0.8, 40.0)
			ton("bumm", welt(AMBOSS), 6.0, 0.7)
			ton("sz_stern", welt(AMBOSS), 4.0)
			main.chips(welt(AMBOSS + Vector3(0, 2, 0)), Color(1, 0.95, 0.6), 60)
			zeigen()
	if stiefel.visible:
		stiefel.position.y = 1.95 + 0.12 * sin(uhr * 1.8)
		stiefel.rotation.y += delta * 0.7
	gross = maxf(0.0, gross - delta)
	for i in schnuppen.size():
		var s: Node3D = schnuppen[i]
		s.visible = gross > 0.0
		if gross > 0.0:
			var t: float = float(s.get_meta("t")) + delta / 1.7
			if t > 1.0:
				t = 0.0
				s.set_meta("w", randf() * TAU)
				s.set_meta("r", randf_range(16.0, 48.0))
			s.set_meta("t", t)
			var w: float = float(s.get_meta("w", i * 1.0))
			var r: float = float(s.get_meta("r", 25.0))
			s.position = Vector3(cos(w) * r - 34.0 * (0.5 - t), 46.0 - 24.0 * t, sin(w) * r)
			s.scale = Vector3.ONE * 1.6 * sin(t * PI)
	if gross > 0.0 and fmod(gross, 2.1) < delta:
		ton("sz_stern", mitte() + Vector3(0, 10, 0), -6.0, randf_range(0.8, 1.4))


func griff_fx(n: int, k: int) -> void:
	match k:
		0:
			ton("pusten", welt(P(62, 3.4)), 4.0, 0.8)
			main.chips(welt(Vector3(0, 1.0, -0.4)), Color(0.55, 0.7, 1.0), 20)
		_:
			ton("amboss", welt(AMBOSS), 3.0, 0.9 + 0.05 * n)
			main.chips(welt(AMBOSS + Vector3(0, 1.7, 0)), Color(1.0, 0.92, 0.55), 26)
			huepf(brocken, 0.8)


func kapitel_fx(k: int) -> void:
	match k:
		1:
			ton("dampf", mitte(), 8.0, 0.7)
		2:
			fall = 0.0
			ton("schwung", mitte(), 3.0, 0.8)
		3:
			gross = REGEN
			ton("sz_stern", mitte(), 6.0, 0.7)
			main.confetti_at(welt(AMBOSS + Vector3(0, 2, 0)))


# ---------------------------------------------------------------- Runde 207: das Stück vom Mond

func wende() -> Array:
	return ["Dem Mond ist ein Stück abgebrochen! Schmiedet es glatt. Schlagt nur zu, wenn es golden glüht.", "Das Mondstück ist wieder rund. Der ganze Himmel feiert!", "bernstein", 2]


func wd_punkt() -> Vector3:
	return MOND + Vector3(0, 1.4, 0)


func _heiss() -> bool:
	return mond_p >= HEISS_AB


func wd_bauen() -> void:
	lteil("SternAmboss", MOND, PI, wd_n)
	rohr(0.85, 1.4, MOND, wd_n)
	mond = Node3D.new()
	mond.position = MOND + Vector3(0, 2.05, 0)
	wd_n.add_child(mond)
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 12
	m.rings = 6
	var st := StandardMaterial3D.new()
	st.albedo_color = Color(0.86, 0.88, 0.95)
	st.roughness = 1.0
	st.emission_enabled = true
	st.emission = Color(1.0, 0.5, 0.06)
	m.material = st
	for e in [[Vector3.ZERO, 1.0], [Vector3(0.42, 0.24, -0.1), 0.55], [Vector3(-0.34, -0.2, -0.26), 0.5], [Vector3(0.05, 0.42, 0.24), 0.46]]:  # Beulen, die mit jedem Schlag kleiner werden
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.position = e[0]
		mi.scale = Vector3.ONE * float(e[1])
		mi.set_meta("p", e[0])
		mond.add_child(mi)
	mond_licht = licht(MOND + Vector3(0, 2.4, -0.7), Color(1.0, 0.78, 0.3), 8.0, 0.0, true, wd_n)


func wd_bild(delta: float) -> void:
	mond_p = fmod(mond_p + delta / maxf(1.5, 2.6 - 0.12 * wd_zahl(0)), 1.0)
	var glut := smoothstep(HEISS_AB - 0.12, HEISS_AB, mond_p) * (1.0 - smoothstep(0.96, 1.0, mond_p))
	var kern: MeshInstance3D = mond.get_child(0)
	kern.mesh.material.emission_energy_multiplier = 0.04 + 0.55 * glut
	kern.mesh.material.albedo_color = Color(0.62, 0.66, 0.76).lerp(Color(1.0, 0.62, 0.16), glut)
	mond_licht.light_energy = 1.0 * glut
	mond.scale = Vector3.ONE * (1.0 + 0.12 * glut - 0.3 * sin(clampf(tut_t / 0.35, 0.0, 1.0) * PI))
	mond.rotation.y += delta * 0.5
	for i in range(1, mond.get_child_count()):
		mond.get_child(i).position = Vector3(mond.get_child(i).get_meta("p")) * (1.0 - 0.8 * wd_zahl(0) / float(MOND_HIEBE))


func wd_target() -> Array:
	return ["n_mond", int(_heiss())] if schaut(welt(MOND + Vector3(0, 1.4, 0)), 3.6, 0.6) else []


func wd_satz(t: Array) -> String:
	return "[E] JETZT zuschlagen! (%d von %d)" % [wd_zahl(0), MOND_HIEBE] if int(t[1]) == 1 else "Warte, bis es golden glüht. (%d von %d)" % [wd_zahl(0), MOND_HIEBE]


func wd_bitte(p: int, was: String, i: int) -> void:
	if was != "n_mond" or not bei(p, welt(MOND + Vector3(0, 1.4, 0)), REICH + 3.0) or wd_zu_schnell(p):
		return
	geschlagen[p] = true
	if i == 1 and wd_zahl(0) + 1 >= MOND_HIEBE:
		wd_fertig(p)
		return
	if i == 1:
		wd_setze([wd_zahl(0) + 1])
	sp.fx.rpc(z, "n_mond", [i, p])


## Wer mitgeschlagen hat, darf sich gleich ein Zierteil aussuchen, auch wenn er heute schon eins hat
func wd_nach(_p: int) -> void:
	var wer := []
	for q in geschlagen:
		if main._player(q) != null and zier_von(main._pname(q)).get("da", []).size() < ZIER.size():
			darf[q] = true
			wer.append(q)
	geschlagen = {}
	if not wer.is_empty():
		sp.fx.rpc(z, "w_fertig", [wer, stern_z != ""])  # ein gerufener Stern bleibt dabei liegen


func wd_spielen() -> void:
	main.local_player.global_position = welt(MOND + Vector3(0, 0.5, -1.8))
	srv.clear()
	bitte(1, "n_mond", 0)  # kalt: zählt nicht
	if wd_zahl(0) != 0:
		return
	for k in MOND_HIEBE:
		srv.clear()
		bitte(1, "n_mond", 1)
	if not ich_darf:
		setze_er(0, 0)
	ich_darf = false
	darf = {}


# ---------------------------------------------------------------- Update 180: Sterne rufen und schmieden

func zier_von(name_: String) -> Dictionary:
	var e = main.prog.get("spaet", {}).get("zier", {}).get(name_, {})
	return e if e is Dictionary else {}


func _landeplatz() -> Vector3:
	var o: Dictionary = sp.ort(z)
	for i in 20:  # nicht in der Nachbarzone und nicht neben dem Weg
		var r: float = main._eucl_c(o.weg) + randf_range(8.0, 22.0) * (1.0 if randf() < 0.5 else -1.0)
		var a: float = main.trail_angle(o.k, r)
		var p: Vector3 = main.CENTER + Vector3(cos(a), 0, sin(a)) * r
		if main.zone_at(p) == zn() and main._on_trail(p, 1.5):
			return p
	return o.weg


func _amboss() -> Vector3:
	return welt(AMBOSS + Vector3(0, 1.4, 0))


func wieder() -> Array:
	var lp = main.local_player
	if stern_z == "liegt" and schaut(stern_o + Vector3(0, 0.6, 0), 3.6, 0.5):
		return ["w_heb"]
	if not schaut(_amboss(), REICH, 0.6):
		return []
	if stern_z == "getragen" and stern_wer == main._my_id():
		return ["w_leg"]
	return ["w_hieb"] if stern_z == "amboss" and lp else ["w_fenster"]


func wieder_satz(t: Array) -> String:
	match t[0]:
		"w_heb":
			return "[E] Den warmen Stern aufheben"
		"w_leg":
			return "[E] Den Stern auf den Amboss legen"
		"w_hieb":
			return "[E] Den Stern schmieden (%d von %d)" % [hiebe, HIEBE]
	return "[E] Zierteil aussuchen" if ich_darf else "[E] Sterne rufen und Zierteile ansehen"


func wieder_tun(t: Array) -> void:
	if t[0] == "w_fenster":
		main.funktionen.spaetfenster.auf(self, _amboss())
	else:
		super(t)


func fenster(body: Node) -> void:
	var g: Node = main.guistil
	var ich := zier_von(main._pname(main._my_id()))
	var da: Array = ich.get("da", []).map(func(x): return int(x))
	var an_ := int(ich.get("an", -1))
	main.overlay_title.text = "STERNEN-SCHMIEDE"
	if ich_darf:
		g.hinweis(body, "Dein Stern ist fertig geschmiedet. Was soll daraus werden?")
	else:
		var frei: bool = main.funktionen.heute_frei(main._my_id(), "zier", 1)
		g.kachel(body, "sz_123", g.GOLD, "Einen Stern rufen", "Er fällt an den Waldweg. Holt ihn und schmiedet ihn zusammen." if frei else "Heute hast du schon ein Zierteil gemacht. Nach der Nacht im Camp hört dich wieder ein Stern.", [["Rufen", frei and stern_z == "", func():
			main.open_overlay("")
			sp.req.rpc_id(1, z, "w_ruf", 0)]], "card_max", -1, true)
	g.leiste(body, "Deine Zierteile")
	var ra: GridContainer = g.raster(body)
	for i in ZIER.size():
		var hat_: bool = i in da
		var kn := []
		if ich_darf and not hat_:
			kn = [["Das hier!", true, func():
				ich_darf = false
				main.open_overlay("")
				sp.req.rpc_id(1, z, "w_zier", i)]]
		elif hat_:
			kn = [["Ablegen" if an_ == i else "Anstecken", true, func(): sp.req.rpc_id(1, z, "w_an", -1 if an_ == i else i)]]
		g.kachel(ra, ZIER_BILD[i], g.GOLD if hat_ else Color(0.7, 0.8, 1.0), ZIER[i][0], ZIER[i][1], kn, "card_max" if an_ == i else ("card" if hat_ or ich_darf else "card_off"))


func wieder_bitte(p: int, was: String, i: int) -> void:
	var fk: Node = main.funktionen
	match was:
		"w_ruf":
			if stern_z != "" or not bei(p, mitte(), 12.0) or not fk.heute_frei(p, "zier", 1):
				return
			sp.fx.rpc(z, "w_ruf", [_landeplatz()])
		"w_heb":
			if stern_z == "liegt" and bei(p, stern_o, 6.0):
				sp.fx.rpc(z, "w_heb", [p])
		"w_leg":
			if stern_z == "getragen" and stern_wer == p and bei(p, _amboss(), REICH + 3.0):
				geschlagen = {}
				sp.fx.rpc(z, "w_leg", [])
		"w_hieb":
			var jetzt := Time.get_ticks_msec()
			if stern_z != "amboss" or not bei(p, _amboss(), REICH + 3.0) or jetzt - int(srv.get(p, -9999)) < 280:
				return
			srv[p] = jetzt
			geschlagen[p] = true
			sp.fx.rpc(z, "w_hieb", [hiebe + 1])
			if hiebe >= HIEBE:
				var wer := []
				for q in geschlagen:
					if fk.heute_frei(q, "zier", 1) and zier_von(main._pname(q)).get("da", []).size() < ZIER.size():
						darf[q] = true
						wer.append(q)
					elif fk.heute_frei(q, "zier", 1):  # hat schon alle acht
						fk.heute_plus(q, "zier")
						sp.lohn(q, z, 5.0, "bernstein", 1, 1, "Du hast schon alle Zierteile. Vom Stern bleibt etwas Schönes übrig.")
				sp.fx.rpc(z, "w_fertig", [wer])
		"w_zier":
			if not darf.has(p) or i < 0 or i >= ZIER.size() or _hat(p, i):
				return
			darf.erase(p)
			fk.heute_plus(p, "zier")
			_merken(p, i, true)
			main._send_team(0, "%s hat aus einem Stern etwas geschmiedet: %s!" % [main._pname(p), ZIER[i][0]])
		"w_an":
			if i == -1 or i >= 0 and i < ZIER.size() and _hat(p, i):
				_merken(p, i, false)


func _hat(p: int, i: int) -> bool:
	return zier_von(main._pname(p)).get("da", []).any(func(x): return int(x) == i)


func _merken(p: int, i: int, neu: bool) -> void:
	var d := daten()
	if not d.get("zier") is Dictionary:
		d["zier"] = {}
	var e := zier_von(main._pname(p))
	d.zier[main._pname(p)] = {"da": e.get("da", []) + ([i] if neu else []), "an": i}
	main.sync_prog.rpc(main.prog)
	sp.fx.rpc(z, "w_neu", [])


func wieder_fx(was: String, d: Array) -> void:
	match was:
		"n_mond":
			var heiss := int(d[0]) == 1
			ton("amboss", welt(MOND), 3.0 if heiss else -4.0, 0.9 + 0.05 * wd_zahl(0) if heiss else 0.5)
			if int(d[1]) == main._my_id() and heiss:
				mond_p = 0.0
			if node:
				tut_t = 0.35
				main.chips(welt(MOND + Vector3(0, 2.0, 0)), Color(1.0, 0.85, 0.4) if heiss else Color(0.6, 0.65, 0.75), 24 if heiss else 6)
			if not heiss and int(d[1]) == main._my_id() and not headless:
				main.notify_local("Klonk! Das Mondstück ist noch kalt. Warte, bis es golden glüht.")
		"w_ruf":
			stern_z = "faellt"
			stern_o = d[0]
			stern_o.y = main._ground_y(stern_o, 0.0)
			flug = 0.0
			ruhe = RUHE_S
			ton("schwung", stern_o, 5.0, 0.8)
			if not headless and main._flat(main.local_player.global_position).distance_to(mitte()) < 60.0:
				main.notify_local("Ein Stern hat dich gehört! Er fällt an den Waldweg. Die Pfeile am Boden zeigen dir, wohin.")
				main.funktionen.wegvogel.zeig(stern_o)
		"w_heb":
			stern_z = "getragen"
			stern_wer = d[0]
			ton("sz_stern", stern_o, 0.0, 1.4)
		"w_leg":
			stern_z = "amboss"
			hiebe = 0
			ton("amboss", _amboss(), -3.0, 0.7)
		"w_hieb":
			hiebe = d[0]
			tut_t = 0.35
			if node:
				griff_fx(hiebe, 2)
		"w_fertig":
			if d.size() < 2 or not d[1]:
				stern_z = ""
				hiebe = 0
			gross = 14.0
			ton("sz_stern", mitte(), 6.0, 0.7)
			if main._my_id() in d[0]:
				ich_darf = true
				if not headless:
					main.play_fanfare()
					main.funktionen.spaetfenster.auf(self, _amboss())
		"w_neu":
			zier_t = 0.0
			if main.overlay_kind == "fk_SpaetFenster":
				main._fill_overlay.call_deferred()
		"w_weg":
			stern_z = ""
	if node:
		zeigen()


func stand() -> Array:
	return ["s", stern_z, stern_o, stern_wer, hiebe] if fertig() and stern_z != "" else super()


func setze(d: Array) -> void:
	if not d[0] is String:
		super(d)
		return
	if stern_z != "faellt" or d[1] != "liegt" or flug > 1.0:
		stern_z = d[1]
	stern_o = d[2]
	stern_wer = d[3]
	hiebe = d[4]


func lauf(delta: float) -> void:
	if node == null:
		gross = maxf(0.0, gross - delta)
	_stern(delta)
	if headless:
		return
	zier_t -= delta
	if zier_t <= 0.0:
		zier_t = 1.0
		_zier_zeigen()
	_zier_bild(delta)


func _stern(delta: float) -> void:
	if stern_z == "faellt":
		flug += delta / 1.8
		if flug >= 1.0:
			stern_z = "liegt"
			ton("bumm", stern_o, 4.0, 0.8)
			ton("sz_stern", stern_o, 4.0)
			if not headless:
				main._shake_near(stern_o, 0.6, 30.0)
				main.chips(stern_o + Vector3(0, 0.6, 0), Color(1, 0.95, 0.6), 50)
	elif stern_z != "" and multiplayer.is_server():
		ruhe -= delta
		var p: Node3D = main._player(stern_wer) if stern_z == "getragen" else null
		if ruhe <= 0.0:
			sp.fx.rpc(z, "w_weg", [])
		elif stern_z == "getragen" and (p == null or main._flat(p.global_position).distance_to(mitte()) > 90.0):  # verloren: er liegt wieder am Weg
			stern_z = "liegt"
	if headless:
		return
	var da := stern_z in ["faellt", "liegt", "getragen"]
	if da and (stern_n == null or not is_instance_valid(stern_n)):
		stern_n = Node3D.new()
		main.add_child(stern_n)
		lteil("SternBrocken", Vector3(0, 0.25, 0), 0.0, stern_n).visibility_range_end = 300.0
		licht(Vector3(0, 1.0, 0), Color(1.0, 0.88, 0.5), 9.0, 3.0, true, stern_n)
		staub(Vector3(0, 0.5, 0), Color(1.0, 0.92, 0.6), 24, 1.3, Vector3(0, 1.2, 0), 0.5, 0.09, 0.0, stern_n).local_coords = false
	elif not da and stern_n:
		stern_n.queue_free()
		stern_n = null
	if not da:
		return
	stern_n.rotation.y += delta * (6.0 if stern_z == "faellt" else 0.7)
	stern_n.scale = Vector3.ONE * (0.5 if stern_z == "getragen" else 0.9)
	match stern_z:
		"faellt":
			stern_n.global_position = stern_o + Vector3(-22.0, 60.0, -14.0) * (1.0 - flug)
		"liegt":
			stern_n.global_position = stern_o
		"getragen":
			var t: Node3D = main._player(stern_wer)
			if t:
				stern_n.global_position = t.model.global_transform * Vector3(0, 0.95, -0.62)


## Wer trägt was? Einmal je Sekunde, dazu gleich nach jeder Änderung
func _zier_zeigen() -> void:
	for s in traegt.keys():
		if main._player(s) == null:
			_zier_weg(s)
	for p in main.players_node.get_children():
		var i := int(zier_von(main._pname(p.peer_id)).get("an", -1))
		if i >= ZIER.size():
			i = -1
		if int(traegt.get(p.peer_id, [-1])[0]) == i:
			continue
		_zier_weg(p.peer_id)
		if i >= 0:
			traegt[p.peer_id] = [i, zier_bauen(i, p.model, p.leg_l, p.leg_r, p.arm_l, p.arm_r)]


func _zier_weg(s: int) -> void:
	for n in traegt.get(s, [0, []])[1]:
		if is_instance_valid(n):
			n.queue_free()
	traegt.erase(s)


## Ein Zierteil an eine Figur stecken, gibt die neuen Knoten zurück
func zier_bauen(i: int, rumpf: Node3D, bl: Node3D, br: Node3D, al: Node3D, ar: Node3D) -> Array:
	var fk: Node = main.funktionen
	var name_ := "Zier%d" % i
	match i:
		4:
			return [fk.teil(rumpf, "orte180", name_, Vector3(0, 0.95, 0))]
		5:
			var links: Node3D = fk.teil(bl, "orte180", name_, Vector3.ZERO, PI)
			links.scale.z = -1.0  # gespiegelt, die Spitzen zeigen nach hinten
			return [links, fk.teil(br, "orte180", name_, Vector3.ZERO)]
		6:
			var n: Node3D = fk.teil(main, "orte180", name_, rumpf.global_position)
			n.set_meta("wer", rumpf)
			return [n]
		7:
			return [fk.teil(al, "orte180", name_, Vector3.ZERO), fk.teil(ar, "orte180", name_, Vector3.ZERO)]
	var t: Node3D = fk.teil(rumpf, "orte180", name_, Vector3.ZERO)
	if i == 1:
		licht(Vector3(-0.46, 0.45, 0), Color(0.7, 0.82, 1.0), 6.0, 1.4, true, t)
	return [t]


func _zier_bild(delta: float) -> void:
	for s in traegt:
		var i: int = traegt[s][0]
		var n: Node3D = traegt[s][1][0]
		if not is_instance_valid(n):
			continue
		if i == 4:
			n.rotation.y += delta * 1.1
			n.rotation.x = 0.12 * sin(uhr * 0.9)
		elif i == 6:
			_huepfen(n, delta)


## Das Sternchen hüpft in kleinen Sätzen hinterher und schaut seinen Menschen an
func _huepfen(n: Node3D, delta: float) -> void:
	var m: Node3D = n.get_meta("wer")
	if not is_instance_valid(m):
		return
	var zu: Vector3 = m.global_transform * Vector3(0.75, 0, 0.9)
	var weg := main._flat(zu - n.global_position) as Vector3
	if weg.length() > 14.0:
		n.global_position = zu
		weg = Vector3.ZERO
	var laeuft := weg.length() > 0.35
	n.global_position += weg * minf(1.0, delta * 3.2) if laeuft else Vector3.ZERO
	n.global_position.y = m.global_position.y + (0.3 * absf(sin(uhr * 7.0)) if laeuft else 0.03 * absf(sin(uhr * 2.0)))
	var blick: Vector3 = main._flat(m.global_position - n.global_position)
	if blick.length() > 0.1:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-blick.x, -blick.z), minf(1.0, delta * 6.0))


func selbsttest() -> Array:
	var f := super()
	var d := daten()
	var er0: Dictionary = d.get("er", {}).duplicate(true)
	var wo_: Vector3 = main.local_player.global_position
	setze_er(3, 0)
	stern_z = ""
	main.local_player.global_position = welt(AMBOSS + Vector3(0, 0.5, -2.0))
	bitte(1, "w_zier", 2)
	if not zier_von(main._pname(1)).is_empty():
		f.append("schmiede ohne Stern")
	bitte(1, "w_ruf", 0)
	if stern_z != "faellt" or not main._on_trail(stern_o, 1.5) or main.zone_at(stern_o) != 23:
		f.append("schmiede ruf %s %s Weg %s Zone %d" % [stern_z, stern_o, main._on_trail(stern_o, 1.5), main.zone_at(stern_o)])
	_stern(2.0)
	bitte(1, "w_heb", 0)
	if stern_z != "liegt":
		f.append("schmiede von weitem gehoben")
	main.local_player.global_position = stern_o + Vector3(1, 0.5, 0)
	bitte(1, "w_heb", 0)
	setze(stand())
	main.local_player.global_position = welt(AMBOSS + Vector3(0, 0.5, -2.0))
	bitte(1, "w_leg", 0)
	for k in HIEBE:
		srv.clear()
		bitte(1, "w_hieb", 0)
	if stern_z != "" or not ich_darf:
		f.append("schmiede fertig %s %d" % [stern_z, hiebe])
	ich_darf = false
	bitte(1, "w_zier", 2)
	bitte(1, "w_zier", 3)
	bitte(1, "w_ruf", 0)
	var e := zier_von(main._pname(1))
	if e.get("da", []) != [2] or int(e.get("an", -1)) != 2 or stern_z != "":
		f.append("schmiede zier %s" % [e])
	bitte(1, "w_an", 5)
	bitte(1, "w_an", -1)
	if int(zier_von(main._pname(1)).an) != -1:
		f.append("schmiede ablegen")
	d.erase("zier")
	d["er"] = er0
	gross = 0.0
	main.local_player.global_position = wo_
	return f


func _zier_pose() -> void:
	_stell(3)
	gross = 0.0
	for i in ZIER.size():
		var f: Dictionary = preload("res://figuren.gd").bauen(main, node, "holz", Vector3(-4.55 + 1.3 * i, 0.4, -5.6), 0.0, i)
		var r: Node3D = f.n
		zier_bauen(i, r, f.bein_l, f.bein_r, f.arm_l, f.arm_r).map(func(n):
			if i == 6:
				n.global_position = r.global_transform * Vector3(0.55, 0, 0.1)
				n.rotation.y = r.global_rotation.y)
	await get_tree().create_timer(0.3).timeout


func bilder() -> Array:
	return [["_mond", 0.0, Vector3(-4.4, 0.2, -6.6), MOND + Vector3(0, 1.6, 0), 0.0, func():
		_stell(3)
		gross = 0.0
		stern_z = ""
		daten()["wd"] = {"123": [WD_NOETIG, [3]]}
		zeigen()
		wd_zeigen(0.0)
		mond_p = 0.62
		await get_tree().create_timer(0.1).timeout], ["_kalt", 0.0, Vector3(-4.4, 0.2, -6.6), MOND + Vector3(0, 1.6, 0), 0.0, func():
		mond_p = 0.05
		await get_tree().create_timer(0.1).timeout], ["_zier", 0.45, Vector3(0, 0.0, -9.6), Vector3(0, 1.0, -5.6), 0.0, _zier_pose], ["_stern", 0.9, P(4, 10.0, 0.2), Vector3(0, 1.0, 0), 0.0, func():
		_stell(3)
		stern_z = "liegt"
		ruhe = RUHE_S
		stern_o = _landeplatz()
		stern_o.y = main._ground_y(stern_o, 0.0)
		main._pose(stern_o + (mitte() - stern_o).normalized() * 4.5 + Vector3(0, 0.3, 0), stern_o + Vector3(0, 0.4, 0), 0.0)
		await get_tree().create_timer(1.0).timeout, true],
		["_fenster", 0.45, P(6, 9.0, 0.3), Vector3(0, 1.6, -3), 0.1, func():
		_stell(3)
		gross = 0.0
		stern_z = ""
		daten()["zier"] = {main._pname(main._my_id()): {"da": [1, 4, 6], "an": 4}}
		await main.funktionen.spaetfenster.zeig(self, _amboss()), true],
		["", 0.0, P(4, 10.5, 0.2), Vector3(0, 2.0, 0), 0.08, _stell.bind(1)], ["_regen", 0.0, P(14, 13.0, 0.3), Vector3(0, 4.0, 0), 0.2, _stell.bind(3)]]


func _stell(k: int) -> void:
	setze_er(k, 0)
	gross = REGEN if k == 3 else 0.0
	glut_ = 1.0
	zeigen()
