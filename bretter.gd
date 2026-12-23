extends "res://ort7.gd"
## Update 179 "Bretter werden ein echter Baustoff" (Adrian): Der Säger (helfer2.gd) füllt den Stapel am Sägebock, man kann auch selbst sägen
## (ein Stamm vom Rücken, vier Züge, drei Bretter). Mit den Brettern auf der Schulter läuft man zu einem Bauplatz mit Schild und Kreis:
## Brett für Brett wächst dort das Bauwerk. Sechs Plätze im Camp (lagerplan.gd BAU), einer an jedem Haus (Zaun mit Tor).
## Jedes fertige Bauwerk macht Camp- und Stations-Ausbauten 2 % billiger, höchstens 12 %. Bretter haben keinen Verkaufswert.
## Ein Bauwerk ist nur eine Liste von Brettern [Größe, Ort, Drehung] in einem MultiMesh, so viele davon sind zu sehen, wie verbaut sind.
## Daten: prog.bretter = Stapel, prog.bau {p: {Platz: [Art, Bretter, Name]}, t: {Name: Bretter auf der Schulter}, s: 1 = Stamm liegt auf dem Bock}.

const LP := preload("res://lagerplan.gd")
const AL := preload("res://neuort.gd")  # Prüfläufe: alles sofort da
const AB_ZONE := 4
const TRAG_MAX := 10
const ZUEGE := 4
const AUS_STAMM := 3
const TAKT := 0.26           # so schnell wandern die Bretter vom Rücken ins Bauwerk
const WALD := ["bank", "laterne", "blumen", "schaukel", "unterstand"]
const ART := {
	"bank": ["Bank", "item_stuhl", "Zum Hinsetzen und Schauen."],
	"laterne": ["Laternenpfahl", "pc_laterne", "Leuchtet, sobald es dunkel wird."],
	"blumen": ["Blumenkasten", "wk_blumenampel", "Ein großer Kasten voller Blumen."],
	"schaukel": ["Schaukelbank", "wk_haengematte", "Setz dich hinein, sie schaukelt sanft."],
	"unterstand": ["Unterstand", "st_huette", "Ein kleines Dach mit einer Bank darunter."],
	"hochsitz": ["Hochsitz", "item_leiter", "Steig die Treppe hinauf und schau über das Camp."],
	"zaun": ["Zaun mit Tor", "item_holzkiste", "Ein Zaun ums Haus und ein Tor mit deinem Namen."],
}
const SITZ := {"bank": Vector3(0, 0.62, -0.05), "schaukel": Vector3(0, 0.68, -0.05), "unterstand": Vector3(0, 0.62, 0.32)}
const SCHAUKEL_AB := 5       # ab diesem Brett gehört es zum Sitz, der schwingt
const DREHPUNKT := Vector3(0, 2.2, 0)
const HAUS_TOR := Vector3(-2.78, 0, -4.85)

var plaetze := {}            # Platz -> {n, mm, geist, schild, l, extra, sig, art, n_da, body}
var plan_ := {}              # Art -> Bretter-Liste (einmal gerechnet)
var stoff: StandardMaterial3D
var stoff_geist: StandardMaterial3D
var baut := {}               # Host: Spieler -> [Platz, Zeit bis zum nächsten Brett]
var zuege := 0
var saege_ms := {}
var stamm: MeshInstance3D
var lasten := {}             # Spieler -> Node3D mit den Brettern auf der Schulter
var sitzt := {}              # Spieler -> Platz
var setzt_ms := {}           # Spieler -> seit wann
var ich_sitze := false
var halb := 0.0
var fenster_ms := 0


func _init() -> void:
	titel = "Bauplatz"
	ab = AB_ZONE


# ---------------------------------------------------------------- Stand

func stand() -> Dictionary:
	return main.prog.get("bau", {})


func offen() -> bool:
	return main.prog.has("bau")


## [Art, verbaute Bretter, wer es ausgesucht hat]
func eintrag(id: String) -> Array:
	return stand().get("p", {}).get(id, ["", 0, ""])


func brauch(art: String) -> int:
	return bretter_von(art).size()


func fertig(id: String) -> bool:
	var e := eintrag(id)
	return e[0] != "" and int(e[1]) >= brauch(e[0])


func fertig_n() -> int:
	return stand().get("p", {}).keys().filter(fertig).size()


## So viel billiger sind die Ausbauten (0 bis 0.12)
func rabatt() -> float:
	return minf(0.12, 0.02 * fertig_n())


func traegt(name: String) -> int:
	return int(stand().get("t", {}).get(name, 0))


func waehlbar(id: String) -> Array:
	return ["hochsitz"] if id == "BauHochsitz" else ["zaun"] if id.begins_with("haus_") else WALD


# ---------------------------------------------------------------- Die Bauwerke, Brett für Brett in der Reihenfolge, in der man sie baut

func bretter_von(art: String) -> Array:
	if not plan_.has(art):
		plan_[art] = _plan(art)
	return plan_[art]


static func _b(l: float, h: float, t: float, x: float, y: float, z: float, rx := 0.0, rz := 0.0) -> Array:
	return [Vector3(l, h, t), Vector3(x, y, z), Vector3(rx, 0, rz)]


static func _plan(art: String) -> Array:
	var o := []
	match art:
		"bank":
			for s in [-0.75, 0.75]:
				o.append(_b(0.1, 0.42, 0.5, s, 0.21, 0))
			for z in [-0.18, 0.0, 0.18]:
				o.append(_b(1.9, 0.06, 0.16, 0, 0.45, z))
			for s in [-0.75, 0.75]:
				o.append(_b(0.08, 0.62, 0.06, s, 0.74, 0.3, 0.18))
			o.append(_b(1.9, 0.15, 0.05, 0, 0.7, 0.24, 0.18))
			o.append(_b(1.9, 0.15, 0.05, 0, 0.93, 0.285, 0.18))
		"laterne":
			o = [_b(0.95, 0.1, 0.16, 0, 0.05, 0), _b(0.16, 0.12, 0.95, 0, 0.07, 0), _b(0.17, 1.35, 0.17, 0, 0.78, 0), _b(0.15, 1.3, 0.15, 0, 2.08, 0),
				_b(1.05, 0.11, 0.11, 0.36, 2.66, 0), _b(0.62, 0.08, 0.07, 0.27, 2.4, 0, 0, 0.8), _b(0.42, 0.05, 0.42, 0.72, 2.58, 0)]
		"blumen":
			for x in [-0.72, 0.72]:
				o.append(_b(0.12, 0.2, 0.56, x, 0.1, 0))
			for y in [0.3, 0.51]:
				for z in [-0.32, 0.32]:
					o.append(_b(2.1, 0.2, 0.06, 0, y, z))
			for x in [-1.02, 1.02]:
				o.append(_b(0.06, 0.42, 0.6, x, 0.41, 0))
		"schaukel":
			for x in [-1.25, 1.25]:
				for s in [-1.0, 1.0]:
					o.append(_b(0.12, 2.3, 0.12, x, 1.09, s * 0.36, -s * 0.33))
			o.append(_b(2.8, 0.15, 0.15, 0, 2.24, 0))
			for z in [-0.18, 0.0, 0.18]:
				o.append(_b(1.75, 0.05, 0.16, 0, 0.5, z))
			for x in [-0.8, 0.8]:
				o.append(_b(0.07, 0.62, 0.06, x, 0.8, 0.3, 0.16))
			o.append(_b(1.75, 0.14, 0.05, 0, 0.78, 0.26, 0.16))
			o.append(_b(1.75, 0.14, 0.05, 0, 1.0, 0.3, 0.16))
		"unterstand":
			for x in [-1.25, 1.25]:
				o.append(_b(0.14, 2.45, 0.14, x, 1.22, -0.65))
				o.append(_b(0.14, 2.15, 0.14, x, 1.07, 0.65))
			o.append(_b(2.85, 0.14, 0.12, 0, 2.5, -0.65))
			o.append(_b(2.85, 0.14, 0.12, 0, 2.2, 0.65))
			for y in [0.85, 1.12, 1.39]:
				o.append(_b(2.5, 0.22, 0.05, 0, y, 0.62))
			for x in [-0.95, 0.95]:
				o.append(_b(0.1, 0.42, 0.42, x, 0.21, 0.34))
			for z in [0.22, 0.44]:
				o.append(_b(2.2, 0.06, 0.2, 0, 0.45, z))
			for i in 7:
				o.append(_b(0.42, 0.05, 1.85, -1.29 + i * 0.43, 2.47, 0, 0.227))
		"hochsitz":
			for x in [-1.0, 1.0]:
				for z in [0.55, 2.25]:
					o.append(_b(0.15, 4.3 if z < 1.0 else 4.0, 0.15, x, 2.15 if z < 1.0 else 2.0, z))
			for s in [-1.0, 1.0]:
				o.append(_b(2.7, 0.1, 0.07, 0, 1.15, 2.33 + s * 0.035, 0, s * 0.78))
			for i in 5:
				o.append(_b(2.3, 0.07, 0.37, 0, 2.3, 0.62 + i * 0.39))
			o.append(_b(2.15, 0.12, 0.06, 0, 3.15, 2.25))
			for x in [-1.0, 1.0]:
				o.append(_b(0.06, 0.12, 1.75, x, 3.15, 1.4))
			for x in [-0.45, 0.45]:
				o.append(_b(0.08, 0.16, 3.5, x, 1.1, -0.88, -0.705))
			for i in 7:
				o.append(_b(1.0, 0.05, 0.28, 0, 0.3 + i * 0.3, -1.95 + i * 0.352))
			for i in 4:
				o.append(_b(2.7, 0.05, 0.6, 0, 4.36 - i * 0.082, 0.56 + i * 0.56, 0.145))
		"zaun":  # im Raum vom Grundstück (haus.gd): vorn links und rechts vom Tor, dann die linke Seite entlang
			var z := HAUS_TOR.z
			for p in [Vector2(-5.95, z), Vector2(-4.75, z), Vector2(-0.8, z), Vector2(0.42, z), Vector2(-5.95, -2.6), Vector2(-5.95, -0.4), Vector2(-5.95, 1.8), Vector2(-5.95, 4.0)]:
				o.append(_b(0.11, 0.95, 0.11, p.x, 0.47, p.y))
			for y in [0.36, 0.7]:
				o.append(_b(2.42, 0.13, 0.05, -4.78, y, z - 0.07))
				o.append(_b(2.5, 0.13, 0.05, -0.78, y, z - 0.07))
				for i in 3:
					o.append(_b(0.05, 0.13, 2.3, -6.02, y, -3.72 + i * 2.2 if i > 0 else -3.74))
			for x in [-3.52, -2.04]:
				o.append(_b(0.17, 2.55, 0.17, x, 1.27, z))
			o.append(_b(2.1, 0.17, 0.19, HAUS_TOR.x, 2.52, z))
			for s in [-1.0, 1.0]:
				o.append(_b(2.35, 0.06, 0.52, HAUS_TOR.x, 2.78, z + s * 0.2, s * 0.6))
			o.append(_b(1.3, 0.34, 0.05, HAUS_TOR.x, 2.24, z))
	return o


static func _xf(b: Array) -> Transform3D:
	return Transform3D(Basis.from_euler(b[2]) * Basis.from_scale(b[0]), b[1])


# ---------------------------------------------------------------- Host

## Erst wenn gerade nichts anderes neu ist: ein Satz, dann stehen die Bauschilder
func _anfangen(delta: float) -> void:
	uhr += delta
	if uhr < 4.0 or main.prog.is_empty():
		return
	if AL.alle:
		_alles_fertig()
		return
	if main.unlocked_zone < AB_ZONE or (main.tutor and not main.tutor.fertig()) or main.baustellen.zu("HelferWerkplatz"):
		return
	for k in ["r170", "spass169"]:
		if main.prog.has(k) and float(main.prog[k].get("t", 999.0)) < 240.0:
			return
	main.prog["bau"] = {"p": {}, "t": {}, "s": 0}
	main._send_team(0, "Im Camp stehen jetzt Bauschilder. Hol dir Bretter am Sägebock und bau dort etwas Schönes!")
	main.sync_prog.rpc(main.prog)


func _alles_fertig() -> void:
	var p := {}
	for id in orte_():
		var w := waehlbar(id)
		p[id] = [w[p.size() % w.size()], 0, "Opa"]
		p[id][1] = brauch(p[id][0])
	main.prog["bau"] = {"p": p, "t": {}, "s": 0}


func _daten() -> Dictionary:
	var d: Dictionary = main.prog.get_or_add("bau", {})
	for k in ["p", "t"]:
		d.get_or_add(k, {})
	return d


func _bei(s: int, id: String, reich: float) -> bool:
	var p = main._player(s)
	return p != null and plaetze.has(id) and main._flat(p.global_position).distance_to(main._flat(kreis_ort(id))) < reich


func _am_bock(s: int) -> bool:
	var p = main._player(s)
	return p != null and offen() and main.helfer2.node != null and main._flat(p.global_position).distance_to(main._flat(main.helfer2.node.global_position)) < 7.0


@rpc("any_peer", "call_local", "reliable")
func req_holen() -> void:
	if multiplayer.is_server() and _am_bock(main._sender()):
		holen(main._sender())


## Bretter vom Stapel auf die Schulter
func holen(s: int) -> int:
	var name: String = main._pname(s)
	var n := mini(TRAG_MAX - traegt(name), main.helfer2.stapel())
	if n <= 0:
		return 0
	_daten().t[name] = traegt(name) + n
	main.prog["bretter"] = main.helfer2.stapel() - n
	main.sync_prog.rpc(main.prog)
	ton_fx.rpc("klack", main.helfer2.stapel_ort())
	return n


@rpc("any_peer", "call_local", "reliable")
func req_saegen() -> void:
	if not multiplayer.is_server() or not _am_bock(main._sender()):
		return
	var s: int = main._sender()
	if Time.get_ticks_msec() < int(saege_ms.get(s, 0)):
		return
	saege_ms[s] = Time.get_ticks_msec() + 220
	var grund := saegen(s)
	if grund != "":
		main._tell(s, grund)


## Stamm auf den Bock, dann Zug um Zug. Gibt einen Satz zurück, wenn es nicht geht.
func saegen(s: int) -> String:
	var d := _daten()
	if int(d.get("s", 0)) == 0:
		if main.helfer2.stapel() >= main.helfer2.STAPEL_MAX:
			return "Der Stapel ist voll. Bau erst etwas aus den Brettern."
		var lst: Array = main.carry_list.get(s, []).duplicate()
		if lst.is_empty():
			return "Zum Sägen brauchst du einen Stamm auf dem Rücken."
		var i := 0  # der billigste Stamm reicht
		for k in lst.size():
			if float(lst[k][1]) < float(lst[i][1]):
				i = k
		lst.remove_at(i)
		main._set_carry_list(s, lst)
		d["s"] = 1
		zuege = 0
		main.sync_prog.rpc(main.prog)
		ton_fx.rpc("holzblock", main.helfer2.node.global_position + Vector3(0, 1, 0))
		return ""
	zuege += 1
	saege_fx.rpc(zuege)
	if zuege >= ZUEGE:
		d["s"] = 0
		main.prog["bretter"] = main.helfer2.stapel() + AUS_STAMM
		main.sync_prog.rpc(main.prog)
	return ""


@rpc("any_peer", "call_local", "reliable")
func req_waehlen(id: String, art: String) -> void:
	if multiplayer.is_server() and _bei(main._sender(), id, 9.0):
		waehlen(main._sender(), id, art)


func waehlen(s: int, id: String, art: String) -> bool:
	if not offen() or not art in waehlbar(id) or int(eintrag(id)[1]) > 0:
		return false
	_daten().p[id] = [art, 0, main._pname(s)]
	main.sync_prog.rpc(main.prog)
	return true


@rpc("any_peer", "call_local", "reliable")
func req_bauen(id: String) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and _bei(s, id, 5.5) and not baut.has(s) and eintrag(id)[0] != "" and not fertig(id) and traegt(main._pname(s)) > 0:
		baut[s] = [id, 0.0]


## Ein Brett von der Schulter ins Bauwerk
func verbauen(s: int, id: String) -> bool:
	var name: String = main._pname(s)
	var e := eintrag(id)
	if traegt(name) <= 0 or e[0] == "" or fertig(id):
		return false
	_daten().t[name] = traegt(name) - 1
	brett_fx.rpc(id, [e[0], int(e[1]) + 1, e[2]], name, traegt(name))
	if fertig(id):
		main._send_team(0, "%s ist fertig: %s!" % [str(ART[e[0]][0]), "Ausbauten im Camp sind jetzt %d %% billiger" % roundi(rabatt() * 100.0)])
	return true


@rpc("any_peer", "call_local", "reliable")
func req_abbauen(id: String) -> void:
	if multiplayer.is_server() and _bei(main._sender(), id, 9.0):
		abbauen(main._sender(), id)


## Alles wieder zu Brettern: sie kommen auf den Stapel am Sägebock, keins geht verloren
func abbauen(s: int, id: String) -> bool:
	var e := eintrag(id)
	if e[0] == "" or (id.begins_with("haus_") and id != "haus_" + str(main._pname(s))):
		return false
	_daten().p.erase(id)
	main.prog["bretter"] = main.helfer2.stapel() + int(e[1])
	main.sync_prog.rpc(main.prog)
	ton_fx.rpc("plumps", kreis_ort(id))
	return true


func _host(delta: float) -> void:
	for s in baut.keys():
		var b: Array = baut[s]
		b[1] = float(b[1]) - delta
		if float(b[1]) > 0.0:
			continue
		b[1] = TAKT
		if not _bei(s, b[0], 5.5) or not verbauen(s, b[0]):
			baut.erase(s)
			main.sync_prog.rpc(main.prog)


# ---------------------------------------------------------------- Zu sehen bei allen

@rpc("authority", "call_local", "reliable")
func ton_fx(ton: String, wo: Vector3) -> void:
	if not headless:
		main.play_sfx(ton, wo, -3.0, randf_range(0.85, 1.05))


@rpc("authority", "call_local", "reliable")
func saege_fx(n: int) -> void:
	main.helfer2.saegt = 0.4
	if headless or main.helfer2.node == null:
		return
	var wo: Vector3 = main.helfer2.node.global_transform * Vector3(0.25, 1.05, 0)
	main.play_sfx("ritsch", wo, -3.0, 0.8 + 0.08 * n)
	main.chips(wo, Color(0.9, 0.75, 0.5), 5 + n * 2)
	if n >= ZUEGE:
		main.play_sfx("klack", wo, 0.0, 0.8)


@rpc("authority", "call_local", "reliable")
func brett_fx(id: String, e: Array, name: String, rest: int) -> void:
	var d := _daten()
	d.p[id] = e
	d.t[name] = rest
	if headless or not plaetze.has(id):
		return
	var o: Dictionary = plaetze[id]
	var liste := bretter_von(e[0])
	if int(e[1]) > liste.size() or not fk.nah(o.n, 60.0):
		return
	var ziel: Vector3 = (o.n as Node3D).global_transform * (liste[int(e[1]) - 1][1] as Vector3)
	var von: Vector3 = kreis_ort(id) + Vector3(0, 1.4, 0)
	for p in main.players_node.get_children():
		if p.player_name == name:
			von = p.global_position + Vector3(0, 1.4, 0)
	var b: Node3D = fk.teil(main, "helfer2", "Brett", von)
	var tw := b.create_tween().set_parallel()
	tw.tween_property(b, "global_position", ziel, 0.22)
	tw.tween_property(b, "rotation", Vector3(0, (o.n as Node3D).global_rotation.y + TAU, 0), 0.22)
	tw.chain().tween_callback(func():
		b.queue_free()
		main.play_sfx("klack", ziel, -4.0, 0.85 + 0.3 * float(e[1]) / liste.size())
		main.chips(ziel, Color(0.85, 0.65, 0.4), 4)
		if int(e[1]) >= liste.size():
			main.play_sfx("perfekt", ziel, -2.0)
			main.confetti_at(ziel + Vector3(0, 1.2, 0)))


# ---------------------------------------------------------------- Bauplätze in der Welt

func bauen() -> void:
	stoff = StandardMaterial3D.new()
	stoff.albedo_texture = load("res://textures/mix_holz_glatt.png")
	stoff.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	stoff.uv1_triplanar = true
	stoff.uv1_world_triplanar = true
	stoff.uv1_scale = Vector3.ONE * 0.5
	stoff.vertex_color_use_as_albedo = true
	stoff.roughness = 0.9
	stoff_geist = StandardMaterial3D.new()
	stoff_geist.albedo_color = Color(0.75, 0.92, 1.0, 0.2)
	stoff_geist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff_geist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


## Alle Plätze: sechs im Camp, dazu jedes bewohnte Grundstück ab der Hütte
func orte_() -> Array:
	var o: Array = LP.BAU.keys()
	for nm in main.haus.namen():
		if main.haus.stufe(nm) >= 2 or AL.alle:
			o.append("haus_" + str(nm))
	return o


func _errichten_(id: String) -> void:
	var n := Node3D.new()
	n.name = id.validate_node_name()
	var haus := id.begins_with("haus_")
	if haus:
		main.haus.grund[main.haus.index_von(id.trim_prefix("haus_"))].node.add_child(n)
	else:
		main.add_child(n)
		var e: Array = LP.BAU[id]
		main.lager_platz(n, AABB(Vector3(-float(e[3]) * 0.5, 0.1, -float(e[4]) * 0.5), Vector3(e[3], 2.5, e[4])))
		fk.pflanzen_neu(n.position)
	fk.orte.append(n)
	var o := {"n": n, "sig": "", "art": "", "extra": null, "body": null}
	for k in ["mm", "geist"]:
		var mi := MultiMeshInstance3D.new()
		mi.name = "Bauwerk" if k == "mm" else "Umriss"
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = k == "mm"
		var bm := BoxMesh.new()
		bm.material = stoff if k == "mm" else stoff_geist
		mm.mesh = bm
		mi.multimesh = mm
		mi.visibility_range_end = 90.0 if k == "mm" else 35.0
		if k == "geist":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		o[k] = mi
	var s := Node3D.new()
	s.position = Vector3(1.05, 0, -5.0) if haus else Vector3(-1.35, 0, -float(LP.BAU[id][4]) * 0.5 + 0.05)
	n.add_child(s)
	fk.kiste(s, Vector3(0.1, 1.15, 0.1), Vector3(0, 0.57, 0.05), Color(0.42, 0.27, 0.14))
	fk.kiste(s, Vector3(0.95, 0.5, 0.06), Vector3(0, 1.1, -0.03), Color(0.86, 0.68, 0.43))
	o["l"] = fk.schild(s, "", Vector3(0, 1.1, -0.066), 26, Color(0.28, 0.16, 0.07))
	o.l.visibility_range_end = 25.0
	o.l.set_meta("schrift_frei", true)  # das Brett ist hell genug, kein Papier dahinter
	o["schild"] = s
	plaetze[id] = o


## Mitte vom Kreis vor dem Bauplatz
func kreis_ort(id: String) -> Vector3:
	var t: Transform3D = (plaetze[id].n as Node3D).global_transform
	return t * (HAUS_TOR + Vector3(0, 0, -2.3) if id.begins_with("haus_") else Vector3(0, 0, -float(LP.BAU[id][4]) * 0.5 - 2.2))


## Für kreise.gd: nur wer Bretter trägt, sieht die Kreise vor den offenen Bauplätzen
func kreise() -> Array:
	if not offen() or traegt(fk.ich()) <= 0:
		return []
	var out := []
	for id in plaetze:
		if not fertig(id):
			out.append(main.kreise._kreis("bau_" + str(id), kreis_ort(id), (plaetze[id].n as Node3D).global_rotation.y, "bau", "BAUEN", 0.3, func(): return traegt(fk.ich()) > 0, _im_kreis.bind(id)))
	return out


func _im_kreis(id: String) -> void:
	if eintrag(id)[0] != "":
		req_bauen.rpc_id(1, id)
	elif main.overlay_kind == "" and Time.get_ticks_msec() > fenster_ms:
		fenster(id)


func _process(delta: float) -> void:
	if not main.in_game or main.haus == null or main.helfer2 == null or main.helfer2.node == null:
		return
	if not offen():
		if multiplayer.is_server():
			_anfangen(delta)
		return
	if multiplayer.is_server():
		_host(delta)
	halb -= delta
	if halb <= 0.0:
		halb = 0.25
		_auffrischen()
	if headless:
		return
	_sitzen()
	_schwingen()
	if fk.ort_auf == self and main.overlay_kind == "ort7" and not fk.nah(node, 13.0):
		main.open_overlay("")


func _auffrischen() -> void:
	var da := orte_()
	for id in da:
		if not plaetze.has(id):
			_errichten_(id)
		_zeigen(id)
	for id in plaetze.keys():
		if not id in da:
			fk.orte.erase(plaetze[id].n)
			plaetze[id].n.queue_free()
			plaetze.erase(id)
	if headless:
		return
	for id in plaetze:
		if plaetze[id].extra and plaetze[id].art == "laterne":
			plaetze[id].extra.get_node("Licht").visible = main.is_night()
	_bock()
	_lasten()


func _zeigen(id: String) -> void:
	var o: Dictionary = plaetze[id]
	var e := eintrag(id)
	if o.sig == str(e):
		return
	o.sig = str(e)
	var liste: Array = bretter_von(e[0]) if e[0] != "" else []
	if o.art != e[0]:
		o.art = e[0]
		for k in ["extra", "body"]:
			if o[k]:
				o[k].queue_free()
				o[k] = null
		for k in ["mm", "geist"]:
			var mm: MultiMesh = o[k].multimesh
			mm.visible_instance_count = -1
			mm.instance_count = liste.size()
			for i in liste.size():
				var x := _xf(liste[i])
				mm.set_instance_transform(i, x if k == "mm" else x.scaled_local(Vector3.ONE * 0.97))
				if k == "mm":
					mm.set_instance_color(i, Color(0.93, 0.66, 0.38).darkened(0.06 * (i * 7 % 5)))
	(o.mm.multimesh as MultiMesh).visible_instance_count = int(e[1])
	o.mm.visible = int(e[1]) > 0
	var voll := fertig(id)
	o.geist.visible = e[0] != "" and not voll
	o.l.text = tr("BAUPLATZ") if e[0] == "" else (tr(ART[e[0]][0]) + ("\n%d / %d" % [int(e[1]), liste.size()] if not voll else "\n" + tr("von %s") % e[2]))
	o.l.pixel_size = minf(0.0045, 0.86 / maxf(1.0, main.font_bold.get_multiline_string_size(o.l.text, HORIZONTAL_ALIGNMENT_CENTER, -1, 26).x)) if main.font_bold else 0.0045
	for k in ["extra", "body"]:
		if o[k] and not voll:
			o[k].queue_free()
			o[k] = null
	if voll and o.body == null and "--u109check" in OS.get_cmdline_user_args():  # die Prüfung sieht keine MultiMeshes
		for b in liste:
			fk.kiste(o.n, b[0], b[1], Color.WHITE, b[2])
	if voll and o.body == null:
		o.body = fk.kollision(o.n, _wand(e[0]))
		if e[0] == "hochsitz":
			var c: CollisionShape3D = o.body.get_child(0)  # die Treppe ist eine schräge Rampe
			c.rotation.x = -0.705
		_extra(id, e)


## Kollision des fertigen Bauwerks [[Größe, Ort], ...]
func _wand(art: String) -> Array:
	match art:
		"bank":
			return [[Vector3(1.9, 0.46, 0.55), Vector3(0, 0.23, 0)], [Vector3(1.9, 1.0, 0.1), Vector3(0, 0.5, 0.3)]]
		"laterne":
			return [[Vector3(0.25, 2.6, 0.25), Vector3(0, 1.3, 0)]]
		"blumen":
			return [[Vector3(2.1, 0.65, 0.7), Vector3(0, 0.32, 0)]]
		"schaukel":
			return [[Vector3(0.15, 2.2, 0.9), Vector3(-1.25, 1.1, 0)], [Vector3(0.15, 2.2, 0.9), Vector3(1.25, 1.1, 0)], [Vector3(1.7, 0.5, 0.5), Vector3(0, 0.25, 0)]]
		"unterstand":
			return [[Vector3(2.6, 2.2, 0.12), Vector3(0, 1.1, 0.65)], [Vector3(2.2, 0.46, 0.45), Vector3(0, 0.23, 0.34)], [Vector3(0.16, 2.4, 0.16), Vector3(-1.25, 1.2, -0.65)], [Vector3(0.16, 2.4, 0.16), Vector3(1.25, 1.2, -0.65)]]
		"hochsitz":
			return [[Vector3(1.05, 0.1, 3.7), Vector3(0, 1.13, -0.95)], [Vector3(2.3, 0.1, 2.0), Vector3(0, 2.29, 1.4)], [Vector3(2.2, 1.0, 0.1), Vector3(0, 2.8, 2.28)],
				[Vector3(0.1, 1.0, 1.9), Vector3(-1.05, 2.8, 1.4)], [Vector3(0.1, 1.0, 1.9), Vector3(1.05, 2.8, 1.4)], [Vector3(0.18, 2.3, 0.18), Vector3(-1.0, 1.15, 0.55)],
				[Vector3(0.18, 2.3, 0.18), Vector3(1.0, 1.15, 0.55)], [Vector3(2.2, 2.2, 0.15), Vector3(0, 1.1, 2.3)]]
		"zaun":
			var z := HAUS_TOR.z
			return [[Vector3(2.5, 0.8, 0.12), Vector3(-4.75, 0.4, z)], [Vector3(2.5, 0.8, 0.12), Vector3(-0.8, 0.4, z)], [Vector3(0.12, 0.8, 8.9), Vector3(-5.97, 0.4, -0.4)],
				[Vector3(0.18, 2.5, 0.18), Vector3(-3.52, 1.25, z)], [Vector3(0.18, 2.5, 0.18), Vector3(-2.04, 1.25, z)]]
	return []


## Was nicht aus Brettern ist und erst am Schluss dazukommt: Licht, Blumen, Seile, der Name am Tor
func _extra(id: String, e: Array) -> void:
	if headless:
		return
	var o: Dictionary = plaetze[id]
	var x := Node3D.new()
	(o.n as Node3D).add_child(x)
	o.extra = x
	match e[0]:
		"laterne":
			var lampe := teil("Laempchen", Vector3(0.72, 2.38, 0), 0.0, x)
			lampe.scale = Vector3.ONE * 2.6
			var l := OmniLight3D.new()
			l.name = "Licht"
			l.light_color = Color(1, 0.76, 0.45)
			l.light_energy = 2.2
			l.omni_range = 8.0
			l.position = Vector3(0.72, 2.1, 0)
			l.distance_fade_enabled = true
			l.distance_fade_begin = 35.0
			l.visible = false
			x.add_child(l)
		"blumen":
			fk.kiste(x, Vector3(2.0, 0.08, 0.6), Vector3(0, 0.54, 0), Color(0.3, 0.19, 0.11))
			for i in 4:
				fk.teil(x, "bienenzucht", "Blumen%d_3" % i, Vector3(-0.75 + i * 0.5, 0.52, 0), i * 1.7, 0.6)
		"schaukel":
			for k in 2:
				fk.rolle(x, 0.025, 1.66, DREHPUNKT + Vector3(-0.8 + k * 1.6, -0.85, 0), Color(0.8, 0.68, 0.45), 6)
			for c in x.get_children():
				c.position -= DREHPUNKT
			x.position = DREHPUNKT
		"zaun":
			for s in [-1.0, 1.0]:
				var l: Label3D = fk.schild(x, id.trim_prefix("haus_"), HAUS_TOR + Vector3(0, 2.24, s * 0.03), 60, Color(0.28, 0.16, 0.07), PI if s < 0.0 else 0.0)
				l.pixel_size = minf(0.0045, 1.15 / maxf(1.0, main.font_bold.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x))
				l.visibility_range_end = 45.0


## Die fertige Schaukelbank schwingt, wenn man in der Nähe ist
func _schwingen() -> void:
	for id in plaetze:
		var o: Dictionary = plaetze[id]
		if o.art != "schaukel" or o.extra == null or not fk.nah(o.n, 22.0):
			continue
		var w := sin(t() * 1.7) * (0.12 if id in sitzt.values() else 0.03)
		var dreh := Transform3D(Basis(), DREHPUNKT) * Transform3D(Basis(Vector3.RIGHT, w), Vector3.ZERO) * Transform3D(Basis(), -DREHPUNKT)
		var liste := bretter_von("schaukel")
		for i in range(SCHAUKEL_AB, liste.size()):
			o.mm.multimesh.set_instance_transform(i, dreh * _xf(liste[i]))
		o.extra.rotation.x = w


## Der Stamm auf dem Sägebock
func _bock() -> void:
	if stamm == null:
		stamm = MeshInstance3D.new()
		stamm.mesh = main.log_mesh
		stamm.material_override = main.log_mat_z(0)
		stamm.rotation.z = PI / 2
		stamm.scale = Vector3(0.62, 1.0, 0.62)
		stamm.position = Vector3(0.1, 1.0, 0)
		main.helfer2.node.add_child(stamm)
	stamm.visible = int(stand().get("s", 0)) == 1


## Bretter auf der Schulter, bei mir selbst links unten im Bild
func _lasten() -> void:
	for p in main.players_node.get_children():
		var n := traegt(p.player_name)
		var l: Node3D = lasten.get(p)
		if l == null and n > 0:
			l = Node3D.new()
			var ich: bool = p == main.local_player and p.cam != null
			(p.cam if ich else p).add_child(l)
			l.position = Vector3(-0.62, -0.47, -0.8) if ich else Vector3(-0.36, 1.52, 0)
			l.rotation = Vector3(0.12, PI / 2 + (0.12 if ich else 0.0), 0)
			l.scale = Vector3.ONE * (0.42 if ich else 1.0)
			for i in TRAG_MAX:
				fk.teil(l, "helfer2", "Brett", Vector3(0.05 * (i % 3), 0.082 * (i / 2), (i % 2) * 0.27 - 0.13))
			lasten[p] = l
		if l:
			for i in TRAG_MAX:
				l.get_child(i).visible = i < n
	for p in lasten.keys():
		if not is_instance_valid(p):
			lasten.erase(p)


# ---------------------------------------------------------------- Hinsetzen

@rpc("any_peer", "call_local", "reliable")
func setzen(id: String) -> void:
	if plaetze.has(id) and not id in sitzt.values():
		sitzt[main._sender()] = id
		setzt_ms[main._sender()] = Time.get_ticks_msec()


func _sitz(id: String) -> Vector3:
	return (plaetze[id].n as Node3D).global_transform * (SITZ[eintrag(id)[0]] as Vector3)


func _sitzen() -> void:
	for peer in sitzt.keys():
		var p = main._player(peer)
		var id: String = sitzt[peer]
		if p == null or not plaetze.has(id) or not SITZ.has(eintrag(id)[0]) or not fertig(id) or (main._flat(p.global_position).distance_to(main._flat(_sitz(id))) > 0.6
				and (p == main.local_player or Time.get_ticks_msec() - int(setzt_ms.get(peer, 0)) > 1500)):   # beim Freund kommt sein neuer Ort erst einen Moment später an
			sitzt.erase(peer)
			if p != null:
				p.idle_kind = ""
			continue
		p.idle_kind = "sitzen"
		p.idle_next = 5.0
		p.idle_t = 20.0
	ich_sitze = sitzt.has(main._my_id())  # war ein anderer schneller, sitze ich nicht


# ---------------------------------------------------------------- Ziel und Fenster

func target(_p: Vector3) -> Array:
	if headless or not offen() or ich_sitze or main.baustellen.zu("HelferWerkplatz"):
		return []
	var h2 = main.helfer2
	if fk.nah(h2.node, 8.0):
		if fk.schaut(h2.stapel_ort() + Vector3(0, 0.3, 0), 3.6, 0.88) and h2.stapel() > 0 and traegt(fk.ich()) < TRAG_MAX:
			return ["holen"]
		if fk.schaut(h2.node.global_transform * Vector3(0.1, 0.95, 0), 3.6, 0.88) and (int(stand().get("s", 0)) == 1 or int(main.carry.get(main._my_id(), 0)) > 0):
			return ["saegen"]
	for id in plaetze:
		var o: Dictionary = plaetze[id]
		if not fk.nah(o.n, 9.0):
			continue
		if fk.schaut((o.schild as Node3D).global_position + Vector3(0, 1.1, 0), 4.2, 0.92):
			return ["schild", id]
		if SITZ.has(eintrag(id)[0]) and fertig(id) and not id in sitzt.values() and fk.schaut(_sitz(id) + Vector3(0, 0.1, 0), 3.0, 0.85):
			return ["sitzen", id]
	return []


func prompt(z: Array) -> String:
	match z[0]:
		"holen":
			return "[E] Bretter auf die Schulter nehmen (%d auf dem Stapel)" % main.helfer2.stapel()
		"saegen":
			return "[E] Sägen" if int(stand().get("s", 0)) == 1 else "[E] Einen Stamm zu Brettern sägen"
		"sitzen":
			return "[E] Hinsetzen"
	var e := eintrag(z[1])
	if e[0] == "":
		return "[E] Aussuchen, was hier gebaut wird"
	return tr("[E] %s ansehen") % tr(ART[e[0]][0]) if fertig(z[1]) else tr("[E] %s: %d von %d Brettern") % [tr(ART[e[0]][0]), int(e[1]), brauch(e[0])]


func use(z: Array) -> void:
	match z[0]:
		"holen":
			req_holen.rpc_id(1)
		"saegen":
			req_saegen.rpc_id(1)
		"sitzen":
			var lp = main.local_player
			lp.global_position = _sitz(z[1])
			lp.velocity = Vector3.ZERO
			lp.yaw = (plaetze[z[1]].n as Node3D).global_rotation.y
			ich_sitze = true
			setzen.rpc(z[1])
		"schild":
			fenster(z[1])


var platz_auf := ""

func fenster(id: String) -> void:
	platz_auf = id
	node = plaetze[id].schild  # dorthin dreht sich die Kamera
	fenster_ms = Time.get_ticks_msec() + 9000
	auf()


func fuellen() -> void:
	if not plaetze.has(platz_auf):
		return
	var id := platz_auf
	var e := eintrag(id)
	var g: Node = main.guistil
	if e[0] == "":
		kopf("BAUPLATZ", "st_huette", "Such dir aus, was hier stehen soll. Bretter gibt es am Sägebock beim Helfer-Markt.")
		var ra: GridContainer = g.raster(main.overlay_body)
		for a in waehlbar(id):
			g.kachel(ra, ART[a][1], g.GOLD, ART[a][0], tr(ART[a][2]) + "\n" + tr("Braucht %d Bretter.") % brauch(a), [["Hier bauen", true, func(): _dann(func(): req_waehlen.rpc_id(1, id, a), true)]])
	else:
		kopf(tr(ART[e[0]][0]).to_upper(), ART[e[0]][1], ART[e[0]][2])
		if fertig(id):
			absatz(tr("Ausgesucht von %s. Fertig!") % e[2], 20)
		else:
			absatz(tr("%d von %d Brettern sind verbaut. Du trägst gerade %d.") % [int(e[1]), brauch(e[0]), traegt(fk.ich())] + "\n" + tr("Hol Bretter am Sägebock und stell dich hier in den Kreis."), 20)
		if not id.begins_with("haus_") or id == "haus_" + fk.ich():
			g.kachel(main.overlay_body, "st_huette", Color(0.8, 0.6, 0.45), "Etwas anderes bauen?" if waehlbar(id).size() > 1 else "Wieder abbauen?", "Alle Bretter kommen zurück auf den Stapel.", [["Abbauen", true, func(): _dann(func(): req_abbauen.rpc_id(1, id), false)]])
	absatz(tr("Jedes fertige Bauwerk macht Ausbauten im Camp 2 %% billiger, höchstens 12 %%. Gerade sind es %d %%.") % roundi(rabatt() * 100.0))


func _dann(tun: Callable, zu: bool) -> void:
	tun.call()
	if zu:
		main.open_overlay("")
		return
	await get_tree().create_timer(0.25).timeout
	if fk.ort_auf == self and main.overlay_kind == "ort7":
		main.open_overlay("ort7")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	ich_sitze = true   # ein anderer war schneller auf der Bank
	_sitzen()
	if ich_sitze:
		f.append("bretter: sitzt fest, obwohl der Platz vergeben ist")
	var alt = main.prog.get("bau")
	var war := [main.prog.get("bretter", 0), main.carry_list.get(1, []).duplicate(), baut.duplicate()]
	var name: String = main._pname(1)
	main.prog["bau"] = {"p": {}, "t": {}, "s": 0}
	main.prog["bretter"] = 0
	_auffrischen()
	main._set_carry_list(1, [])
	if saegen(1) == "":
		f.append("bretter: sägen ohne Stamm")
	main._set_carry_list(1, [[1, 50.0], [1, 5.0]])
	for i in 1 + ZUEGE:
		saegen(1)
	if main.helfer2.stapel() != AUS_STAMM or main.carry_list[1].size() != 1 or float(main.carry_list[1][0][1]) != 50.0:
		f.append("bretter: aus einem Stamm werden %d, übrig %s" % [main.helfer2.stapel(), str(main.carry_list[1])])
	main.prog["bretter"] = main.helfer2.STAPEL_MAX
	if saegen(1) == "":
		f.append("bretter: voller Stapel")
	if holen(1) != TRAG_MAX or holen(1) != 0 or main.helfer2.stapel() != main.helfer2.STAPEL_MAX - TRAG_MAX:
		f.append("bretter: holen, trägt %d" % traegt(name))
	if waehlen(1, "BauOst", "hochsitz") or not waehlen(1, "BauOst", "bank") or waehlen(1, "gibtsnicht_x", "zaun"):
		f.append("bretter: aussuchen")
	var n := 0
	while verbauen(1, "BauOst"):
		n += 1
	if n != brauch("bank") or not fertig("BauOst") or traegt(name) != TRAG_MAX - n or waehlen(1, "BauOst", "laterne"):
		f.append("bretter: %d verbaut, trägt %d" % [n, traegt(name)])
	_auffrischen()
	if plaetze.BauOst.body == null or plaetze.BauOst.mm.multimesh.visible_instance_count != n:
		f.append("bretter: Bank ist nicht zu sehen")
	if not is_equal_approx(rabatt(), 0.02) or not is_equal_approx(main.helfer2.rabatt(), 0.98):
		f.append("bretter: Rabatt %.2f" % rabatt())
	var vor: int = main.helfer2.stapel() + traegt(name)
	if not abbauen(1, "BauOst") or main.helfer2.stapel() + traegt(name) != vor + n or rabatt() != 0.0 or abbauen(1, "haus_Fremder"):
		f.append("bretter: abbauen verliert Bretter")
	for a in ART:  # jedes Bauwerk passt auf seinen Platz und ist zu tragen
		if brauch(a) < 5 or brauch(a) > 30:
			f.append("bretter: %s braucht %d" % [a, brauch(a)])
	for a in WALD:
		var ab_ := AABB()
		for b in bretter_von(a):
			ab_ = ab_.merge(_xf(b) * AABB(Vector3.ONE * -0.5, Vector3.ONE))
		if ab_.size.x > 3.2 or ab_.size.z > 2.0 or ab_.position.y < -0.06:
			f.append("bretter: %s ist zu groß %s" % [a, str(ab_)])
	for id in LP.BAU:
		var p: Vector3 = Vector3(LP.BAU[id][0], 0, LP.BAU[id][1])
		if main.lplan.flaeche(p, id, 1.0) != "" or LP.auf_strasse(p):
			f.append("bretter: %s liegt in %s" % [id, main.lplan.flaeche(p, id, 1.0)])
	main._set_carry_list(1, war[1])
	main.prog["bretter"] = war[0]
	baut = war[2]
	if alt == null:
		main.prog.erase("bau")
	else:
		main.prog["bau"] = alt
	for id in plaetze:
		fk.orte.erase(plaetze[id].n)
		plaetze[id].n.queue_free()
	plaetze.clear()
	return f


func posen() -> void:
	var setze := func(id: String, art: String, n: int):
		_daten().p[id] = [art, mini(n, brauch(art)), fk.ich()]
	var blick := func(nm: String, id: String, von: Vector3, nach: Vector3, tun: Callable):
		main.shot_posen.append([nm, func():
			tun.call()
			_auffrischen()
			var o: Transform3D = plaetze[id].n.global_transform
			main._pose(o * von, o * nach, -0.08)
			await get_tree().create_timer(1.4).timeout])
	main.shot_posen.append(["br_saegebock", func():
		_daten().p.clear()
		_daten()["s"] = 1
		main.prog["bretter"] = 20
		_auffrischen()
		var h: Transform3D = main.helfer2.node.global_transform
		main._pose(h * Vector3(1.2, 0.2, -3.9), h * Vector3(1.2, 0.7, 0), -0.15)
		await get_tree().create_timer(2.5).timeout])
	blick.call("br_aussuchen", "BauSuedOst", Vector3(0.4, 0.2, -4.2), Vector3(-0.6, 1.0, 0), func():
		_daten().t[fk.ich()] = 6
		get_tree().create_timer(0.3).timeout.connect(fenster.bind("BauSuedOst")))
	blick.call("br_halb", "BauSuedOst", Vector3(1.6, 0.2, -4.8), Vector3(0, 1.0, 0), func(): setze.call("BauSuedOst", "unterstand", 11))
	blick.call("br_unterstand", "BauSuedOst", Vector3(1.6, 0.2, -4.4), Vector3(0, 1.1, 0), func(): setze.call("BauSuedOst", "unterstand", 99))
	blick.call("br_schaukel", "BauSuedWest", Vector3(1.4, 0.2, -4.0), Vector3(0, 1.0, 0), func(): setze.call("BauSuedWest", "schaukel", 99))
	blick.call("br_blumen", "BauOst", Vector3(1.0, 0.2, -3.4), Vector3(0, 0.7, 0), func(): setze.call("BauOst", "blumen", 99))
	blick.call("br_bank", "BauGasse", Vector3(1.0, 0.2, -3.6), Vector3(0, 0.7, 0), func(): setze.call("BauGasse", "bank", 99))
	blick.call("br_laterne", "BauGasseNord", Vector3(-1.4, 0.2, -4.0), Vector3(0, 1.5, 0), func():
		main.day_time = 0.95
		setze.call("BauGasseNord", "laterne", 99))
	blick.call("br_hochsitz", "BauHochsitz", Vector3(4.5, 0.2, -7.0), Vector3(0, 2.0, 0.5), func():
		main.day_time = 0.4
		setze.call("BauHochsitz", "hochsitz", 99))
	main.shot_posen.append(["br_oben", func():  # die Treppe wirklich hinauflaufen
		var o: Transform3D = plaetze.BauHochsitz.n.global_transform
		main._pose(o * Vector3(0, 0.3, -3.2), o * Vector3(0, 1.0, 0), 0.0)
		Input.action_press("move_forward")
		await get_tree().create_timer(1.6).timeout
		Input.action_release("move_forward")
		print("BRETTER oben: ", o.affine_inverse() * main.local_player.global_position)
		main.local_player.yaw += PI
		await get_tree().create_timer(0.8).timeout])
	var ich := "haus_" + str(main.local_player.player_name)
	main.shot_posen.append(["br_haus", func():
		main.prog["haus"] = {main.local_player.player_name: {"st": 3, "holz": 30.0, "m": {}}}
		_auffrischen()
		await get_tree().create_timer(1.0).timeout
		setze.call(ich, "zaun", 99)
		_auffrischen()
		var o: Transform3D = plaetze[ich].n.global_transform
		main._pose(o * Vector3(-4.6, 0.3, -11.0), o * Vector3(-2.6, 1.5, -2.0), -0.05)
		await get_tree().create_timer(1.4).timeout])
