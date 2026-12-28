extends Node
## Wetter-Wette (ab Zone 3): am Wetter-Brett tippen alle, wie das Wetter am nächsten Spieltag wird.
## - Brett mit HEUTE und MORGEN (Vorhang), Wetterfrosch im Glas klettert auf der Leiter, Barometer-Zeiger wackelt.
##   Beide geben Tipps, liegen aber manchmal daneben (Frosch 70 %, Barometer 60 %).
## - Das Wetter gilt wirklich: Sonne (kein Regen), Regen (Schauer), Nebel (Dunst), Wind (viele Böen).
## - Einsatz: nichts oder 1 Frucht. Richtig: Früchte und ein bisschen Geld, höchstens PREIS_MAX-mal pro Tag.
##   Falsch: eine kleine Regenwolke gießt dich kurz nass. Sonst passiert nichts.
## Daten (Host): main.prog.wetter {tag, heute, morgen, frosch, baro, wetten {name: [art, frucht]}, serie {name: n}, best [n, name], gestern [[name, tipp, richtig]]}

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"

const AB_ZONE := 3
const PLATZ := AABB(Vector3(-2.7, 0.1, -2.6), Vector3(5.4, 3.6, 3.4))
const RINGE := [24.0, 28.0, 32.0, 36.0, 41.0, 46.0, 52.0, 58.0]
const GLB := "spass"
const ARTEN := ["sonne", "regen", "nebel", "wind"]
const NAME := {"sonne": "Sonne", "regen": "Regen", "nebel": "Nebel", "wind": "Wind"}
const MESH := {"sonne": "WSonne", "regen": "WRegen", "nebel": "WNebel", "wind": "WWind"}
const FROSCH_H := {"sonne": 0.66, "wind": 0.46, "nebel": 0.26, "regen": 0.06}   # Leiter-Sprosse je Tipp
const BARO_W := {"sonne": -0.9, "wind": -0.3, "nebel": 0.35, "regen": 0.95}
const FRUECHTE := ["banane", "kokos", "melone"]
const PREIS_MAX := 4
const BOEE_S := 42.0

var node: Node3D
var symbole := {}          # art -> [heute-Mesh, morgen-Mesh]
var vorhang: Node3D
var frosch: Node3D
var zeiger: Node3D
var hahn: Node3D
var stand := ""
var boee_t := 20.0
var wolken: Array = []     # [Node3D, peer, t]
var acc := 0.0


func daten() -> Dictionary:
	return main.prog.get("wetter", {})


func offen() -> bool:
	return main.unlocked_zone >= AB_ZONE


## Wetter des laufenden Spieltags ("" = noch nichts bestimmt: dann gilt nur die Jahreszeit)
func heute() -> String:
	return str(daten().get("heute", ""))


## welt2.licht: zusätzlicher Dunst an Nebeltagen
func dunst() -> float:
	if heute() != "nebel":
		return 0.0
	var lp = main.local_player
	var weit: float = main._flat(lp.global_position).distance_to(main._flat(main.CENTER)) if lp else 0.0
	return 0.009 * lerpf(0.15, 1.0, smoothstep(65.0, 110.0, weit))  # im Camp bleiben die Schilder lesbar, dicht wird es erst im Wald


# ---------------------------------------------------------------- Host

func gewichte(tag: int) -> Array:  # Prozent je ARTEN, die Wetterstation zeigt die Regen-Chance
	var regenzeit: bool = (tag / main.draussen.klima.TAGE_PRO) % 2 == 1 if main.draussen else false
	return [20, 42, 22, 16] if regenzeit else [42, 14, 20, 24]


func _wuerfeln(tag: int) -> String:
	var g := gewichte(tag)
	var r := randi() % 100
	for i in 4:
		r -= g[i]
		if r < 0:
			return ARTEN[i]
	return "sonne"


func _tipp(wahr: String, sicher: float) -> String:
	if randf() < sicher:
		return wahr
	return ARTEN.filter(func(a): return a != wahr).pick_random()


## Host: neuer Spieltag. Aus MORGEN wird HEUTE, die Wetten werden ausgezahlt.
func neuer_tag(tag: int) -> Array:
	var d := daten().duplicate(true)
	var neu: String = d.get("morgen", "")
	if neu == "":
		neu = _wuerfeln(tag)
	var gestern := []
	var serie: Dictionary = d.get("serie", {})
	var w: Dictionary = d.get("wetten", {})
	for nm in w:
		var gut: bool = str(w[nm][0]) == neu
		serie[nm] = int(serie.get(nm, 0)) + 1 if gut else 0
		gestern.append([nm, str(w[nm][0]), gut, str(w[nm][1])])
		if int(serie[nm]) > int(d.get("best", [0, ""])[0]):
			d["best"] = [int(serie[nm]), nm]
	var morgen := _wuerfeln(tag + 1)
	d.merge({"tag": tag, "heute": neu, "morgen": morgen, "frosch": _tipp(morgen, 0.7), "baro": _tipp(morgen, 0.6), "wetten": {}, "serie": serie, "gestern": gestern}, true)
	main.prog["wetter"] = d
	return gestern


func _auszahlen(gestern: Array) -> void:
	var da: Array = main.players_node.get_children().map(func(p): return main._pname(int(str(p.name))))
	for e in gestern:
		if e[2] and str(e[3]) != "" and not e[0] in da:  # nicht da: sein Gewinn wartet
			var o: Dictionary = main.prog["wetter"].get("offen", {})
			o[e[0]] = str(e[3])
			main.prog["wetter"]["offen"] = o
	for p in main.players_node.get_children():
		var id := int(str(p.name))
		for e in gestern:
			if e[0] != main._pname(id):
				continue
			if e[2]:
				var txt := "Richtig getippt: %s!" % NAME[heute()]
				if fk.heute_frei(id, "wetter", PREIS_MAX):
					fk.heute_plus(id, "wetter")
					var fr: String = e[3] if e[3] != "" else "banane"
					main._give(id, fr, 3 if e[3] != "" else 1)
					var g: float = fk.preis(3.0)
					main.money += g
					txt += " Du bekommst %d × %s und %s." % [3 if e[3] != "" else 1, main.sache(fr, 3 if e[3] != "" else 1), main.fmt(g)]
				else:
					txt += " Heute gibt es dafür nur noch Ruhm und Ehre."
				var s := int(daten().serie.get(e[0], 0))
				main._tell(id, "Wetter-Wette: " + txt + (" Serie: %d!" % s if s > 1 else ""))
			else:
				main._tell(id, "Wetter-Wette: Du hast %s getippt, es gibt %s. Platsch!" % [NAME[e[1]], NAME[heute()]])
			ergebnis_fx.rpc(id, e[2])


## Host, aus main.req_hello: er hatte richtig getippt, war beim Auszahlen aber nicht da
func abholen(id: int) -> void:
	var o: Dictionary = main.prog.get("wetter", {}).get("offen", {})
	var nm: String = main._pname(id)
	if not o.has(nm):
		return
	var fr: String = o[nm]
	o.erase(nm)
	main._give(id, fr, 3)
	main._tell(id, "Wetter-Wette: Du hattest richtig getippt! Du bekommst %d × %s." % [3, main.sache(fr, 3)])


@rpc("any_peer", "call_local", "reliable")
func req_tipp(art: String, frucht: String) -> void:
	if not multiplayer.is_server() or not art in ARTEN or not offen() or heute() == "":
		return
	var s: int = main._sender()
	if not fk.steht_bei(s, node, 7.0):
		return
	if main.halle.gratis():
		frucht = ""
	var d := daten()
	var nm: String = main._pname(s)
	var alt: Array = d.wetten.get(nm, ["", ""])
	if frucht != "" and frucht != alt[1]:
		if not frucht in FRUECHTE or main.hat(s, frucht) < 1:
			main._tell(s, "Dafür fehlt dir die Frucht. Ohne Einsatz geht es auch!")
			return
	if frucht != alt[1]:  # Einsatz gewechselt: alte Frucht zurück, neue hinlegen
		if alt[1] != "":
			main._give(s, alt[1], 1)
		if frucht != "":
			main.nimm(s, frucht, 1)
			main._send_inv(s)
	d.wetten[nm] = [art, frucht]
	main.sync_prog.rpc(main.prog)
	tipp_fx.rpc(s, art)


@rpc("authority", "call_local", "reliable")
func tipp_fx(peer: int, art: String) -> void:
	if headless or node == null:
		return
	main.play_sfx("klack", node.global_position + Vector3(0, 1.5, 0), -4.0, 1.2)
	main.play_sfx("quak", node.global_position + Vector3(0, 1.0, 0), -8.0)
	main.float_text(node.global_transform * Vector3(-0.67, 2.2, -0.4), "%s tippt %s" % [main._pname(peer), NAME[art]], Color(1, 0.9, 0.5), 48)
	main.overlay_auffrischen()


@rpc("authority", "call_local", "reliable")
func ergebnis_fx(peer: int, gut: bool) -> void:
	if headless:
		return
	var p = main._player(peer)
	if p == null:
		return
	if gut:
		main.confetti_at(p.global_position + Vector3(0, 2.2, 0))
		main.play_sfx("fanfare", p.global_position, -6.0)
		p.cheer()
		return
	var w := Node3D.new()  # kleine Regenwolke über dem Kopf
	fk.teil(w, GLB, "Regenwolke", Vector3.ZERO)
	var r := CPUParticles3D.new()
	r.amount = 50
	r.lifetime = 0.5
	r.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	r.emission_box_extents = Vector3(0.5, 0.02, 0.35)
	r.direction = Vector3.DOWN
	r.spread = 3.0
	r.initial_velocity_min = 4.0
	r.initial_velocity_max = 5.0
	var bm := BoxMesh.new()
	bm.size = Vector3(0.012, 0.09, 0.012)
	r.mesh = bm
	r.material_override = fk.mat(Color(0.45, 0.7, 1.0))
	w.add_child(r)
	main.add_child(w)
	w.scale = Vector3.ONE * 0.05
	w.create_tween().tween_property(w, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	wolken.append([w, peer, 5.0])
	main.play_sfx("spritz", p.global_position + Vector3(0, 2.5, 0), -4.0)


# ---------------------------------------------------------------- Bauen, Anzeige

func bauen() -> void:
	node = Node3D.new()
	node.name = "WetterWette"
	main.add_child(node)
	fk.teil(node, "spassviertel", "WetterTafel", Vector3.ZERO)
	for art in ARTEN:
		var a: MeshInstance3D = fk.teil(node, GLB, MESH[art], Vector3(0.67, 1.37, -0.1), 0.0, 0.9)
		var b: MeshInstance3D = fk.teil(node, GLB, MESH[art], Vector3(-0.67, 1.37, -0.1), 0.0, 0.9)
		a.visible = false
		b.visible = false
		symbole[art] = [a, b]
	vorhang = fk.teil(node, GLB, "WetterVorhang", Vector3(-0.67, 2.06, -0.17))
	hahn = fk.teil(node, GLB, "WetterHahn", Vector3(0, 3.5, 0))
	zeiger = fk.teil(node, GLB, "WetterZeiger", Vector3(2.15, 1.36, -0.13))
	fk.teil(node, GLB, "WetterLeiter", Vector3(-2.15, 0.83, -0.05))
	frosch = fk.teil(node, "zonen", "UferFrosch", Vector3(-2.15, 0.9, -0.14), 0.0, 0.62)
	var glas: MeshInstance3D = fk.rolle(node, 0.3, 0.95, Vector3(-2.15, 1.31, -0.05), Color.WHITE, 10)
	glas.material_override = fk.glas()
	glas.set_meta("eigen", true)
	fk.schild(node, "HEUTE", Vector3(0.67, 1.95, -0.1), 30, Color(0.3, 0.18, 0.08))
	fk.schild(node, "WETTER-WETTE", Vector3(0, 2.18, -0.16), 26, Color(0.98, 0.9, 0.7))
	fk.schild(node, "MORGEN?", Vector3(-0.67, 1.5, -0.24), 38, Color(1.0, 0.95, 0.8))
	fk.kollision(node, [[Vector3(3.2, 3.0, 0.3), Vector3(0, 1.5, 0)], [Vector3(0.7, 1.8, 0.7), Vector3(-2.15, 0.9, -0.05)], [Vector3(0.7, 1.8, 0.7), Vector3(2.15, 0.9, -0.05)]])
	fk.verstecken(self)


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	fk.setzen(self, 15.6)
	if multiplayer.is_server():
		_host_tick(delta)
	if headless:
		return
	_wolken_tick(delta)
	if not node.visible or not fk.nah(node, 45.0):
		return
	var d := daten()
	var h := str(d.get("heute", ""))
	if h + str(d.get("tag", 0)) != stand:
		if stand != "" and d.has("tag"):
			_vorhang_auf()
		stand = h + str(d.get("tag", 0))
		for a in ARTEN:
			(symbole[a][0] as Node3D).visible = a == h
	var t := Time.get_ticks_msec() * 0.001
	var ziel: float = 0.83 + float(FROSCH_H.get(str(d.get("frosch", "")), 0.06))
	if absf(frosch.position.y - ziel) > 0.01:  # klettert in kleinen Hüpfern
		frosch.position.y = move_toward(frosch.position.y, ziel, delta * 0.35 * maxf(0.0, sin(t * 7.0)))
	frosch.rotation.y = sin(t * 0.7) * 0.25
	frosch.scale = Vector3(0.62, 0.62 * (1.0 + sin(t * 3.0) * 0.05), 0.62)
	zeiger.rotation.z = -(float(BARO_W.get(str(d.get("baro", "")), 0.0)) + sin(t * 2.3) * 0.05 + sin(t * 11.0) * 0.02)
	hahn.rotation.y = lerp_angle(hahn.rotation.y, -main.welt3.wind_dir + (sin(t * 9.0) * 0.8 * main.welt3.boe if main.welt3 else 0.0), minf(1.0, delta * 3.0))
	if h == "sonne":
		(symbole.sonne[0] as Node3D).rotation.z = sin(t * 0.8) * 0.25
	elif h != "":
		(symbole[h][0] as Node3D).position.x = 0.67 + sin(t * 1.4) * 0.04
	vorhang.rotation.x = sin(t * 1.1) * 0.03 - 0.03


func _host_tick(delta: float) -> void:
	acc += delta
	if acc < 0.5:
		return
	var dt := acc
	acc = 0.0
	var tag: int = main.draussen.klima.tage()
	if int(daten().get("tag", -1)) != tag and not main.prog.is_empty():
		var g := neuer_tag(tag)
		_auszahlen(g)
		main.sync_prog.rpc(main.prog)
	if heute() == "wind" and main.welt3:
		boee_t -= dt
		if boee_t <= 0.0:
			boee_t = BOEE_S * randf_range(0.8, 1.2)
			if main.welt3.boe <= 0.0:
				main.welt3.boe_start.rpc(main.welt3.wind_dir + randf_range(-0.4, 0.4))


## Neuer Tag: der Vorhang fliegt kurz hoch und zeigt, was kam (steht dann links bei HEUTE), dann fällt er wieder
func _vorhang_auf() -> void:
	var h := heute()
	if h == "":
		return
	var s: Node3D = symbole[h][1]
	s.visible = true
	main.play_sfx("stoff", vorhang.global_position, -8.0, 0.8)
	var tw := vorhang.create_tween()
	tw.tween_property(vorhang, "scale:y", 0.08, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_interval(6.0)
	tw.tween_property(vorhang, "scale:y", 1.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): s.visible = false)


func _wolken_tick(delta: float) -> void:
	for e in wolken.duplicate():
		e[2] -= delta
		var p = main._player(e[1])
		if e[2] <= 0.0 or p == null:
			e[0].queue_free()
			wolken.erase(e)
			continue
		e[0].global_position = p.global_position + Vector3(0, 2.9 + sin(e[2] * 3.0) * 0.06, 0)


# ---------------------------------------------------------------- Ziel, Fenster

func target(_pos: Vector3) -> Array:
	if node == null or not node.visible:
		return []
	for p in [Vector3(0, 1.5, -0.1), Vector3(-2.15, 1.2, 0), Vector3(2.15, 1.3, 0)]:
		if fk.schaut(node.global_transform * p, 4.4, 0.88):
			return ["brett"]
	return []


func prompt(_t: Array) -> String:
	if not offen():
		return "Wetter-Wette: ab Zone %d" % AB_ZONE
	var w: Array = daten().get("wetten", {}).get(fk.ich(), [])
	return "[E] Wetter-Wette: wie wird es morgen?" if w.is_empty() else "[E] Wetter-Wette (dein Tipp: %s)" % NAME[w[0]]


func use(_t: Array) -> void:
	if offen():
		fk.oeffnen(self)


var einsatz := ""

func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	var d := daten()
	main.overlay_title.text = "WETTER-WETTE"
	var ro: GridContainer = g.raster(body)
	g.kachel(ro, "wetter_" + str(d.get("frosch", "")), Color(0.6, 0.85, 0.5), "Der Frosch sagt", "Morgen: [b]%s[/b]" % NAME.get(str(d.get("frosch", "")), "Quak?"), [])
	g.kachel(ro, "wetter_" + str(d.get("baro", "")), Color(0.5, 0.75, 1.0), "Das Barometer sagt", "Morgen: [b]%s[/b]" % NAME.get(str(d.get("baro", "")), "?"), [])
	g.hinweis(body, "Beide irren sich manchmal. Heute ist: %s." % NAME.get(heute(), "?"))
	var mein: Array = d.get("wetten", {}).get(fk.ich(), ["", ""])
	var ohne: bool = main.halle.gratis()
	if ohne:
		einsatz = ""
	else:
		g.leiste(body, "1. Was setzt du?")
	var wahl := [""]
	for f in ([] if ohne else FRUECHTE):
		if main.hat(main._my_id(), f) > 0 or mein[1] == f or einsatz == f:
			wahl.append(f)
	if not ohne:
		g.reiter(body, wahl.map(func(f): return "Nichts" if f == "" else "1 " + str(main.ITEMS[f].name)), wahl.find(einsatz), func(i: int):
			einsatz = wahl[i]
			main._fill_overlay())
	g.hinweis(body, "Richtig geraten: %s" % ("1 Banane" if einsatz == "" else "3 Früchte und %s Geld" % main.fmt(fk.preis(3.0))))
	g.leiste(body, "Wie wird das Wetter morgen?" if ohne else "2. Wie wird das Wetter morgen?")
	var ra: GridContainer = g.raster(body)
	for a in ARTEN:
		var art: String = a
		var meins: bool = mein[0] == a
		g.kachel(ra, "wetter_" + a, main.guistil.GOLD, NAME[a], "", [["Dein Tipp" if meins and mein[1] == einsatz else "Darauf tippen", not meins or mein[1] != einsatz, func(): req_tipp.rpc_id(1, art, einsatz)]], "card_max" if meins else "card")
	var txt := []
	for nm in d.get("wetten", {}):
		txt.append("%s tippt %s." % [nm, NAME[d.wetten[nm][0]]])
	if not txt.is_empty():
		g.hinweis(body, "  ".join(txt))
	var best: Array = d.get("best", [0, ""])
	g.hinweis(body, "Heute noch %d Preise  ·  Deine Serie: %d  ·  Beste Serie: %s" % [maxi(0, PREIS_MAX - fk.heute_n(main._my_id(), "wetter")), int(d.get("serie", {}).get(fk.ich(), 0)), "%d (%s)" % [int(best[0]), best[1]] if int(best[0]) > 0 else "noch keine"])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("wetter")
	main.prog.erase("wetter")
	neuer_tag(5)
	var d := daten()
	if not heute() in ARTEN or not str(d.morgen) in ARTEN or not str(d.frosch) in ARTEN:
		f.append("wetter tag %s" % str(d))
	var m: String = d.morgen
	d.wetten = {"A": [m, ""], "B": [ARTEN.filter(func(a): return a != m)[0], "kokos"]}
	var g := neuer_tag(6)
	d = daten()
	if heute() != m or g.size() != 2 or not g[0][2] or g[1][2] or int(d.serie.A) != 1 or int(d.serie.B) != 0 or not d.wetten.is_empty() or d.best[1] != "A":
		f.append("wetter wette %s" % str(d))
	if main.draussen:  # das Wetter gilt wirklich
		var t0: float = main.day_time
		var nass := [0, 0]
		for i in 40:
			main.day_time = i / 40.0
			for k in 2:
				d.heute = ["sonne", "regen"][k]
				nass[k] += 1 if main.draussen.klima.regnet() else 0
		main.day_time = t0
		if nass[0] != 0 or nass[1] < 15:
			f.append("wetter regen %s" % str(nass))
	if alt == null:
		main.prog.erase("wetter")
	else:
		main.prog["wetter"] = alt
	return f


func innen_check() -> Array:
	return []


func posen() -> void:
	var ma = main
	var n: Node3D = node
	ma.shot_posen.append(["wetter", func():
		ma.day_time = 0.5
		ma._pose(n.global_transform * Vector3(0.6, 0.3, -5.2), n.global_transform * Vector3(0, 1.6, 0), 0.03)])
	ma.shot_posen.append(["wetter_nah", func():
		ma._pose(n.global_transform * Vector3(-1.6, 0.0, -2.6), n.global_transform * Vector3(-1.4, 1.4, 0), -0.1)
		ergebnis_fx(1, false)])
	ma.shot_posen.append(["wetter_fenster", func():
		ma._pose(n.global_transform * Vector3(0.6, 0.3, -5.2), n.global_transform * Vector3(0, 1.6, 0), 0.03)
		fk.zeig_fenster(self)])
