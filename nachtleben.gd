extends Node
## Update 114 Nachtleben (ruhig, nichts Gefährliches): nachts flattern Nachtfalter um die Lichter (Lagerfeuer, Schaukasten,
## Tierhaus) und im Wald rund ums Camp wachsen leuchtende Pilze. [E] fängt einen Falter (6 Arten) bzw. pflückt Pilze.
## Alles landet im Schaukasten am Camp: Falter flattern hinter Glas, Pilze leuchten auf dem Moos.
## Bonus nur nachts: +1 % Geld je Falter-Art, +0,5 % je Pilz im Kasten (max 8). Glühwürmchen: tiere.gd, Sternbilder: Sternwarte.
## Daten (Host): main.prog.nacht = {arten: [0..5], pilze: int, gepflueckt: [Stellen dieser Nacht], nacht_id}

var main: Node
var cl: Node
var headless := DisplayServer.get_name() == "headless"
const ARTEN := [["Mondfalter", Color(0.75, 0.95, 0.8)], ["Rosen-Eule", Color(0.95, 0.6, 0.7)], ["Rindenspanner", Color(0.6, 0.48, 0.35)],
	["Goldauge", Color(1.0, 0.85, 0.35)], ["Nachtblau", Color(0.45, 0.55, 0.95)], ["Aschgrauer Wicht", Color(0.7, 0.7, 0.72)]]
const PILZ_N := 8
const PILZ_R := 31.0
const PILZ_MAX := 8
const FALTER_CD := 150000
const KASTEN_BOX := AABB(Vector3(-1.0, 0.1, -0.6), Vector3(2.0, 2.1, 1.2))
const PILZ_BOX := AABB(Vector3(-0.3, 0.05, -0.3), Vector3(0.6, 0.4, 0.6))

var kasten: Node3D
var kasten_falter: Array = []  # MeshInstance3D je Art im Kasten
var kasten_pilze: Array = []
var hinweise: Array = []       # was noch fehlt, weg sobald alles da ist
var schwaerme: Array = []      # {mitte: Callable->Vector3, falter: [Node3D]}
var pilze: Array = []          # Node3D je Stelle
var falter_cd := {}            # Host: Schwarm -> ms
var war_nacht := false
var sig := ""


func bauen() -> void:
	kasten = Node3D.new()
	kasten.name = "Schaukasten"
	main.add_child(kasten)
	kasten.position = main.LP.ort("Schaukasten")
	cl.mi("Schaukasten", kasten, Vector3.ZERO, 0.0, cl.PLATZ)
	var glas: MeshInstance3D = cl.mi("SchaukastenGlas", kasten)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.75, 0.9, 1.0, 0.22)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.1
	glas.material_override = gm
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.8, 2.1, 0.8)
	cs.shape = bx
	cs.position = Vector3(0, 1.05, 0)
	body.add_child(cs)
	kasten.add_child(body)
	var sch: Label3D = main._label("NACHT-SAMMLUNG", Vector3(0, 2.0, -0.42), kasten, 26)
	sch.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sch.rotation.y = PI
	sch.modulate = Color(0.35, 0.2, 0.08)
	sch.outline_size = 0
	if not headless:
		for i in ARTEN.size():  # Falter im Kasten (oberes Fach), Godot -Z = Glasseite
			var f: MeshInstance3D = cl.mi("Falter", kasten, Vector3(-0.6 + i * 0.24, 1.65, -0.05))
			f.scale = Vector3.ONE * 0.85  # sonst berühren sich die Flügel, wenn sie nachts flattern
			kasten_falter.append(f)
		for i in PILZ_MAX:
			var p: MeshInstance3D = cl.mi("Leuchtpilz", kasten, Vector3(-0.62 + i * 0.175, 0.93, 0.08 - (i % 2) * 0.14), i * 0.8)
			p.scale = Vector3.ONE * 0.7
			kasten_pilze.append(p)
		for h in [["Diese Falter fliegen nachts um die Lichter.", 1.47], ["Diese Pilze leuchten nachts im Wald.", 0.975]]:
			var l2: Label3D = main.funktionen.schild(kasten, h[0], Vector3(0, h[1], -0.36), 12, Color(1.0, 0.94, 0.78))
			l2.visibility_range_end = 12.0
			hinweise.append(l2)
		var l := OmniLight3D.new()
		l.light_color = Color(0.4, 1.0, 0.85)
		l.omni_range = 4.0
		l.light_energy = 0.0
		l.position = Vector3(0, 1.2, -0.7)
		kasten.add_child(l)
		kasten.set_meta("licht", l)
	for k in PILZ_N:
		var n := Node3D.new()
		n.name = "Leuchtpilz%d" % k
		main.add_child(n)
		var a := k * TAU / PILZ_N + 0.35
		n.position = main._flat(main.CENTER) + Vector3(cos(a), 0, sin(a)) * PILZ_R
		cl.mi("Leuchtpilz", n)
		if not headless:
			var pl := OmniLight3D.new()
			pl.light_color = Color(0.3, 1.0, 0.85)
			pl.omni_range = 3.0
			pl.light_energy = 0.8
			pl.position = Vector3(0, 0.5, 0)
			pl.distance_fade_enabled = true
			pl.distance_fade_begin = 40.0
			n.add_child(pl)
		n.visible = false
		pilze.append(n)
	if not headless:
		for mitte in [func(): return main._flat(main.FIRE_POS) + Vector3(0, 2.6, 0), func(): return kasten.global_position + Vector3(0, 2.5, 0),
				func(): return main.tiere.HAUS_POS + Vector3(0, 3.0, 0)]:
			var fl := []
			for i in 4:
				var f: MeshInstance3D = cl.mi("Falter", main)
				f.material_override = _falter_mat(ARTEN[(schwaerme.size() * 2 + i) % ARTEN.size()][1])
				f.visible = false
				fl.append(f)
			schwaerme.append({"mitte": mitte, "falter": fl})
	platzieren()


func platzieren() -> void:
	cl.platz(kasten, KASTEN_BOX, main._flat(main.FIRE_POS), [11.5, 12.5, 14.0, 16.0], main._flat(main.FIRE_POS))
	await main.get_tree().process_frame  # jede Suche dauert: ein Pilz pro Bild
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var mitten := alle.map(func(mi): return mi.global_transform * mi.get_aabb().get_center())
	for k in pilze.size():
		await main.get_tree().process_frame
		var a := k * TAU / PILZ_N + 0.35
		var n: Node3D = pilze[k]
		var war: bool = n.visible
		n.visible = true  # unsichtbar zählt _treffer nicht: zum Suchen kurz zeigen
		var m: Vector3 = main._flat(main.CENTER) + Vector3(cos(a), 0, sin(a)) * PILZ_R
		var nah := range(alle.size()).filter(func(i): return m.distance_to(mitten[i]) < 40.0).map(func(i): return alle[i])
		cl.platz(n, PILZ_BOX, m, [0.0, 1.5, 3.0, 4.5], main.CENTER, nah)
		n.visible = war


func _falter_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c * 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	return m


func nacht() -> Dictionary:
	if not main.prog.has("nacht") or typeof(main.prog.nacht) != TYPE_DICTIONARY:
		main.prog["nacht"] = {"arten": [], "pilze": 0, "gepflueckt": []}
	return main.prog.nacht


func geld_mult(_peer: int) -> float:
	if not main.is_night():
		return 1.0
	var d: Dictionary = main.prog.get("nacht", {})
	return 1.0 + 0.01 * d.get("arten", []).size() + 0.005 * mini(PILZ_MAX, int(d.get("pilze", 0)))


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_falter(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= 3:
		return
	var s: int = main._sender()
	if k < schwaerme.size() and not await main.netzwelt.war_bei(s, schwaerme[k].mitte.call(), 3.2):
		return
	if not main.is_night():
		return
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(falter_cd.get(k, -FALTER_CD)) < FALTER_CD:
		main._tell(s, "Die Falter hier sind gerade scheu. Probier ein anderes Licht!")
		return
	falter_cd[k] = jetzt
	var d := nacht()
	var offen := []
	for i in ARTEN.size():
		if not i in d.arten:
			offen.append(i)
	if offen.is_empty():
		main._tell(s, "Alle 6 Falter-Arten sind schon im Falter-Kasten. Du lässt ihn wieder fliegen.")
		fang_fx.rpc(k, -1)
		return
	var art: int = offen.pick_random()
	d.arten.append(art)
	main.sync_prog.rpc(main.prog)
	fang_fx.rpc(k, art)
	main._send_team(0, "%s hat einen %s gefangen! Falter %d von 6 im Falter-Kasten (nachts +1 %% Geld je Art)." % [main._pname(s), ARTEN[art][0], d.arten.size()])


@rpc("any_peer", "call_local", "reliable")
func req_pilz(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= PILZ_N:
		return
	var s: int = main._sender()
	if not await main.netzwelt.war_bei(s, pilze[k].global_position, 2.4):
		return
	var d := nacht()
	if not main.is_night() or k in d.gepflueckt:
		return
	d.gepflueckt.append(k)
	d.pilze = int(d.pilze) + 1
	main.sync_prog.rpc(main.prog)
	if int(d.pilze) <= PILZ_MAX:
		main._send_team(0, "%s hat Leuchtpilze gepflückt! %d von %d leuchten im Falter-Kasten (nachts +0,5 %% Geld je Pilz)." % [main._pname(s), int(d.pilze), PILZ_MAX])
	else:
		main._tell(s, "Der Falter-Kasten ist voll. Die Pilze leuchten jetzt in deiner Tasche. Hübsch!")


func _host_tick() -> void:
	var n: bool = main.is_night()
	if n != war_nacht:
		war_nacht = n
		if n:  # neue Nacht: Pilze wachsen nach
			nacht().gepflueckt = []
			main.sync_prog.rpc(main.prog)


@rpc("authority", "call_local", "reliable")
func fang_fx(k: int, art: int) -> void:
	if headless or k >= schwaerme.size():
		return
	var at: Vector3 = schwaerme[k].mitte.call()
	main.chips(at, ARTEN[maxi(0, art)][1], 12)
	main.play_sfx("funkeln", at, -6.0, 1.3)


# ---------------------------------------------------------------- Anzeige

func _process(_delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_host_tick()
	if headless or kasten == null:
		return
	var night: bool = main.is_night()
	var d: Dictionary = main.prog.get("nacht", {})
	var s := "%s|%s" % [str(d), str(night)]
	if s != sig:
		sig = s
		var arten: Array = d.get("arten", [])
		for i in kasten_falter.size():
			kasten_falter[i].material_override = _falter_mat(ARTEN[i][1]) if i in arten else main.funktionen.umriss()
		for i in kasten_pilze.size():
			kasten_pilze[i].material_override = null if i < int(d.get("pilze", 0)) else main.funktionen.umriss()
		if hinweise.size() == 2:
			hinweise[0].visible = arten.size() < ARTEN.size()
			hinweise[1].visible = int(d.get("pilze", 0)) < PILZ_MAX
		var gp: Array = d.get("gepflueckt", [])
		for k in pilze.size():
			pilze[k].visible = night and not k in gp
		(kasten.get_meta("licht") as OmniLight3D).light_energy = 0.9 if night and int(d.get("pilze", 0)) > 0 else 0.0
		for sw in schwaerme:
			for f in sw.falter:
				f.visible = night
	var t := Time.get_ticks_msec() * 0.001
	var lp = main.local_player
	if night and lp:
		for si in schwaerme.size():
			var sw: Dictionary = schwaerme[si]
			var m: Vector3 = sw.mitte.call()
			if lp.global_position.distance_to(m) > 60.0:
				continue
			for i in sw.falter.size():
				var f: Node3D = sw.falter[i]
				var a: float = t * (1.3 + i * 0.21) + i * 1.7 + si
				f.global_position = main.laufregel.gesicht(m + Vector3(cos(a) * (0.9 + 0.3 * sin(t + i)), (i - 1) * 0.3 + sin(t * 2.3 + i) * 0.08, sin(a) * (0.9 + 0.3 * cos(t * 0.7 + i))))
				f.rotation = Vector3(sin(t * 30.0 + i) * 0.6, -a, 0)  # Flügelschlag als Wackeln
		for f in kasten_falter:
			if f.material_override != main.funktionen.umriss():
				f.rotation.z = sin(t * 3.0 + f.position.x * 9.0) * 0.4
	if cl.schaut(kasten.global_position + Vector3(0, 1.3, 0), 6.0):
		main.stationen.fremd = [kasten.global_position + Vector3(0, 2.4, 0), main.icon_tex("st_geheim"), _karte_text(d)]


func _karte_text(d: Dictionary) -> String:
	var namen := []
	for i in d.get("arten", []):
		namen.append(ARTEN[i][0])
	var s := "[b]Nacht-Sammlung[/b]  ·  nachts ist was los\n"
	s += "Nachtfalter: [b]%d / 6[/b] %s\n" % [namen.size(), ("(" + ", ".join(namen) + ")") if not namen.is_empty() else "– flattern nachts um Lagerfeuer, Falter-Kasten, Tierhaus"]
	s += "Leuchtpilze: [b]%d / %d[/b] – wachsen nachts im Wald ums Camp nach\n" % [mini(PILZ_MAX, int(d.get("pilze", 0))), PILZ_MAX]
	s += "Nachts: [b]+%d %%[/b] Geld\n" % int(round((geld_mult(0) - 1.0) * 100.0)) if main.is_night() else "Bonus nur nachts: +1 % je Falter-Art, +0,5 % je Pilz\n"
	s += "[color=#6b4a1e]Auch nachts: Glühwürmchen ins Glas, Sternbilder in der Sternwarte[/color]"
	return s


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	if not main.is_night():
		return []
	for si in schwaerme.size():
		var m: Vector3 = schwaerme[si].mitte.call()
		if main._flat(pos).distance_to(main._flat(m)) < 3.2 and cl.schaut(m, 3.2, 0.7):
			return ["falter", si]
	var gp: Array = main.prog.get("nacht", {}).get("gepflueckt", [])
	for k in pilze.size():
		if not k in gp and cl.schaut(pilze[k].global_position + Vector3(0, 0.3, 0), 2.4, 0.8):
			return ["pilz", k]
	return []


func prompt(t: Array) -> String:
	return "[E] Nachtfalter fangen (vorsichtig!)" if str(t[0]) == "falter" else "[E] Leuchtpilze pflücken"


func use(t: Array) -> void:
	if str(t[0]) == "falter":
		req_falter.rpc_id(1, int(t[1]))
	else:
		var n: Node3D = pilze[int(t[1])]
		main.chips(n.global_position + Vector3(0, 0.3, 0), Color(0.3, 1, 0.85), 10)
		n.visible = false
		req_pilz.rpc_id(1, int(t[1]))


# ---------------------------------------------------------------- Prüfen

func plaetze() -> Array:
	var out := [[kasten, KASTEN_BOX]]
	for n in pilze:
		out.append([n, PILZ_BOX])
	return out


func selbsttest(fails: Array) -> void:
	var alt = main.prog.get("nacht")
	main.prog.erase("nacht")
	var dt: float = main.day_time
	main.day_time = 0.95
	falter_cd.clear()
	req_falter(0)
	req_falter(0)  # gleicher Schwarm: scheu
	req_falter(1)
	req_pilz(2)
	req_pilz(2)    # schon gepflückt
	var d := nacht()
	if d.arten.size() != 2 or int(d.pilze) != 1 or absf(geld_mult(1) - 1.025) > 0.0001:
		fails.append("nacht %s %.3f" % [str(d), geld_mult(1)])
	main.day_time = 0.5
	if absf(geld_mult(1) - 1.0) > 0.0001:
		fails.append("nacht tag")
	main.day_time = dt
	falter_cd.clear()
	if alt == null:
		main.prog.erase("nacht")
	else:
		main.prog["nacht"] = alt
