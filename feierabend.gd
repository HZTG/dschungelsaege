extends Node
## Update 114 Feierabend am Lagerfeuer: abends ([E] auf einem der 4 Plätze zwischen den Sitzstämmen) setzt man sich ans Feuer.
## Man hält einen Stock ins Feuer: Stockbrot, danach Marshmallow (wird langsam goldbraun, dann [E] essen).
## Kreidetafel neben dem Feuer: heute gefällt, heute verdient, wer am Feuer saß, Bonus für morgen.
## Bonus: wer nachts mind. 30 s am Feuer saß: +3 % Geld am nächsten Tag (pro Person, wer dazu etwas gegessen hat +1 %), max +15 %.
## Stammplatz: wer zusammen drei Minuten auf demselben Platz saß, dessen Name ist in den Sitzstamm daneben geritzt (wer dort am längsten saß).
## Daten (Host): main.prog.stammplatz = {Platz 0..3 als Text: {Name: Sekunden}}, main.prog.feier = {b0, g0, bonus, sitzer [Namen], esser [Namen], nacht: bool}

var main: Node
var cl: Node
var headless := DisplayServer.get_name() == "headless"
const SITZ_R := 1.9
const GAR_ZEIT := 18.0
const SITZ_MIN := 30.0
const PRO_SITZER := 0.03
const PRO_ESSER := 0.01
const BONUS_MAX := 0.15
const STAMM_S := 180.0
const TAFEL_BOX := AABB(Vector3(-0.8, 0.1, -0.6), Vector3(1.6, 2.0, 1.1))

var tafel: Node3D
var tafel_txt: Label3D
var sitz := {}       # peer -> Platz (alle Rechner, per RPC)
var sitz_zeit := {}  # Host: peer -> Sekunden am Feuer in dieser Nacht
var ritz: Array[Label3D] = []  # Name im Sitzstamm, je Platz einer
var stoecke := {}    # peer -> {node, brot, marsh, mat, t}
var mein_gar := 0.0
var mein_marsh := false
var host_acc := 0.0
var war_nacht := false
var sig := ""


func bauen() -> void:
	tafel = Node3D.new()
	tafel.name = "Kreidetafel"
	main.add_child(tafel)
	tafel.position = main._flat(main.FIRE_POS) + Vector3(-4.5, 0, 2.0)
	cl.mi("Kreidetafel", tafel, Vector3.ZERO, 0.0, cl.PLATZ)
	tafel_txt = Label3D.new()
	tafel_txt.font = main.font_bold
	tafel_txt.font_size = 26
	tafel_txt.pixel_size = 0.004
	tafel_txt.modulate = Color(0.95, 0.95, 0.9)
	tafel_txt.outline_size = 0
	tafel_txt.width = 290
	tafel_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tafel_txt.position = Vector3(0, 1.25, -0.29)  # Blender y 0.25 -> Godot z -0.25, knapp davor
	tafel_txt.rotation = Vector3(-0.12, PI, 0)  # so schräg wie die Tafel (oben nach hinten), sonst steckt die halbe Schrift im Holz
	tafel.add_child(tafel_txt)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.4, 1.9, 0.5)
	cs.shape = bx
	cs.position = Vector3(0, 0.95, 0)
	body.add_child(cs)
	tafel.add_child(body)
	for k in 4:
		ritz.append(_ritz(k))
	platzieren()


## Schrift auf dem Sitzstamm neben Platz k: läuft den Stamm entlang, auf der Rundung zum Platz hin, wie mit dem Messer geritzt
func _ritz(k: int) -> Label3D:
	var aus := Vector3(cos(k * PI / 2), 0, sin(k * PI / 2))
	var hin := Vector3(-aus.z, 0, aus.x)  # vom Stamm zum Platz
	var l := Label3D.new()
	l.set_meta("schrift_frei", true)  # kein Papierschild dahinter (schrift.gd)
	l.font = main.font_bold
	l.font_size = 40
	l.pixel_size = 0.0045
	l.modulate = Color(0.2, 0.11, 0.04)
	l.outline_size = 0
	l.double_sided = false
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.visibility_range_end = 25.0
	var hoch := (Vector3.UP + hin * 0.6).normalized()  # weg vom Holz
	var oben := (Vector3.UP * 0.6 - hin).normalized()  # Oberkante der Schrift
	l.basis = Basis(oben.cross(hoch), oben, hoch)
	l.position = main.FIRE_POS + aus * 2.5 + Vector3(0, 0.25, 0) + hoch * 0.305
	main.add_child(l)
	return l


## Wem gehört der Platz? "" solange dort keiner lange genug saß
func stammgast(k: int) -> String:
	var d: Dictionary = main.prog.get("stammplatz", {}).get(str(k), {})
	var wer := ""
	for nm in d:
		if float(d[nm]) >= STAMM_S and (wer == "" or float(d[nm]) > float(d[wer])):
			wer = nm
	return wer


## Host: jemand saß sek Sekunden auf Platz k. true = ab jetzt steht sein Name im Stamm
func gesessen(k: int, nm: String, sek: float) -> bool:
	var alle: Dictionary = main.prog.get("stammplatz", {})
	var d: Dictionary = alle.get(str(k), {})
	var vorher := stammgast(k)
	d[nm] = float(d.get(nm, 0.0)) + sek
	alle[str(k)] = d
	main.prog["stammplatz"] = alle
	return stammgast(k) == nm and vorher != nm


func platzieren() -> void:
	cl.platz(tafel, TAFEL_BOX, main._flat(main.FIRE_POS), [4.6, 5.4, 6.2, 7.2], main._flat(main.FIRE_POS))


func sitz_pos(k: int) -> Vector3:
	var a := PI / 4.0 + k * PI / 2.0
	return main._flat(main.FIRE_POS) + Vector3(cos(a), 0, sin(a)) * SITZ_R


func abends() -> bool:
	return main.is_night() or main.day_time > 0.72


func feier() -> Dictionary:
	if not main.prog.has("feier") or typeof(main.prog.feier) != TYPE_DICTIONARY:
		main.prog["feier"] = {"b0": _baeume(), "g0": float(main.season_earned), "bonus": 0.0, "sitzer": [], "esser": [], "nacht": false}
	return main.prog.feier


func _baeume() -> int:
	var n := 0
	for k in main.stats:
		n += int(main.stats[k].get("baeume", 0))
	return n


func geld_mult(_peer: int) -> float:
	if main.is_night():
		return 1.0
	return 1.0 + float(main.prog.get("feier", {}).get("bonus", 0.0))


func bonus_morgen(f: Dictionary) -> float:
	return minf(BONUS_MAX, PRO_SITZER * f.get("sitzer", []).size() + PRO_ESSER * f.get("esser", []).size())


# ---------------------------------------------------------------- Host

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_host(delta)
	if headless:
		return
	_stoecke(delta)
	_selbst(delta)
	for k in 4:
		var nm: String = main.SPRACHE.verdecken(stammgast(k))
		if ritz[k].text != nm:
			ritz[k].text = nm
	var s := "%s|%d|%d" % [str(main.prog.get("feier", {})), _baeume(), int(main.season_earned) / 10]
	if s != sig:
		sig = s
		_tafel()
	if cl.schaut(tafel.global_position + Vector3(0, 1.3, 0), 6.0):
		main.stationen.fremd = [tafel.global_position + Vector3(0, 2.3, 0), main.icon_tex("item_seite"), "[b]Feierabend-Tafel[/b]\nSetz dich nachts 30 s ans Feuer ([E]).\nMorgen fürs Team: [b]+3 %[/b] Geld pro Spieler.\nMit Stockbrot oder Marshmallow +1 % mehr."]


func _host(delta: float) -> void:
	var f := feier()
	var nacht: bool = main.is_night()
	for peer in sitz.keys():
		if main._player(peer) == null:
			sitz.erase(peer)
			sitz_fx.rpc(peer, -1)
			continue
		if nacht:
			sitz_zeit[peer] = float(sitz_zeit.get(peer, 0.0)) + delta
			var nm: String = main._pname(peer)
			if float(sitz_zeit[peer]) >= SITZ_MIN and not nm in f.sitzer:
				f.sitzer.append(nm)
				main.sync_prog.rpc(main.prog)
				main._send_team(0, "%s macht Feierabend am Feuer. Morgen gibt es +%d %% Geld fürs Team." % [nm, int(round(bonus_morgen(f) * 100.0))])
	host_acc += delta
	if host_acc < 1.0:
		return
	host_acc = 0.0
	for peer in sitz:
		var nm2: String = main._pname(peer)
		if gesessen(int(sitz[peer]), nm2, 1.0):
			main.sync_prog.rpc(main.prog)
			main._send_team(0, "%s hat am Feuer jetzt einen Stammplatz. Der Name ist in den Sitzstamm geritzt." % nm2)
	if float(main.season_earned) < float(f.g0):  # neue Saison: Zähler neu
		f.g0 = float(main.season_earned)
	if nacht and not bool(f.nacht):  # Abend: der heutige Bonus ist verbraucht, die Tafel zeigt den Rückblick
		f.nacht = true
		f.bonus = 0.0
		f.sitzer = []
		f.esser = []
		sitz_zeit.clear()
		main.sync_prog.rpc(main.prog)
	elif not nacht and bool(f.nacht):  # Morgen: Bonus aus der Nacht gilt den ganzen Tag, neuer Tag fängt bei 0 an
		f.nacht = false
		f.bonus = bonus_morgen(f)
		f.b0 = _baeume()
		f.g0 = float(main.season_earned)
		main.sync_prog.rpc(main.prog)
		if float(f.bonus) > 0.0:
			main._send_team(0, "Guten Morgen! Ausgeruht vom Feierabend: +%d %% Geld bis zum Abend." % int(round(float(f.bonus) * 100.0)))


@rpc("any_peer", "call_local", "reliable")
func req_sitzen(k: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if k < 0:
		if sitz.has(s):
			sitz.erase(s)
			sitz_fx.rpc(s, -1)
		return
	if k > 3:
		return
	if k in sitz.values():
		main._tell(s, "Dieser Platz ist besetzt. Such dir einen anderen Baumstamm.")
		return
	if not abends():
		main._tell(s, "Feierabend ist erst abends. Jetzt wird noch Holz gemacht!")
		return
	sitz[s] = k
	sitz_fx.rpc(s, k)


## Host: wer dazukommt, sieht die anderen am Feuer sitzen
func fuer_neue(id: int) -> void:
	for peer in sitz:
		sitz_fx.rpc_id(id, peer, int(sitz[peer]))


@rpc("any_peer", "call_local", "reliable")
func req_essen(marsh: bool) -> void:
	if not multiplayer.is_server() or not sitz.has(main._sender()):
		return
	var s: int = main._sender()
	var f := feier()
	var nm: String = main._pname(s)
	if main.is_night() and not nm in f.esser:
		f.esser.append(nm)
		main.sync_prog.rpc(main.prog)
	essen_fx.rpc(s, marsh)


@rpc("authority", "call_local", "reliable")
func sitz_fx(peer: int, k: int) -> void:
	if k < 0:
		sitz.erase(peer)
	else:
		sitz[peer] = k
	if headless:
		return
	var p = main._player(peer)
	if k >= 0 and p and p == main.local_player:
		p.global_position = sitz_pos(k) + Vector3(0, 0.6, 0)
		var zu: Vector3 = main._flat(main.FIRE_POS) - sitz_pos(k)
		p.yaw = atan2(-zu.x, -zu.z)
		mein_gar = 0.0
	if k < 0 and stoecke.has(peer):
		stoecke[peer].node.queue_free()
		stoecke.erase(peer)


@rpc("authority", "call_local", "reliable")
func essen_fx(peer: int, marsh: bool) -> void:
	if headless:
		return
	var p = main._player(peer)
	if p == null:
		return
	main.chips(p.global_position + Vector3(0, 1.5, 0), Color(0.95, 0.8, 0.5), 10)
	main.float_text(p.global_position + Vector3(0, 2.2, 0), "Mmh, Marshmallow!" if marsh else "Mmh, Stockbrot!", Color(1, 0.85, 0.6), 48)
	main.play_sfx("biss", p.global_position, -4.0, 1.0)
	if p.has_method("cheer"):
		p.cheer()


# ---------------------------------------------------------------- Anzeige

## Sitzende halten die Sitz-Pose (auch bei Mitspielern) und einen Stock ins Feuer
func _stoecke(delta: float) -> void:
	for peer in sitz:
		var p = main._player(peer)
		if p == null:
			continue
		p.idle_kind = "sitzen"
		p.idle_next = 5.0
		p.idle_t = 20.0
		if not stoecke.has(peer):
			var n := Node3D.new()
			main.add_child(n)
			var st: MeshInstance3D = cl.mi("Stock", n)
			st.rotation.y = PI  # Blender +Y = Godot -Z: zeigt nach vorne ins Feuer
			var br: MeshInstance3D = cl.mi("Stockbrot", n, Vector3(0, 0, -1.15))
			var ma: MeshInstance3D = cl.mi("Marsh", n, Vector3(0, 0, -1.25))
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.93, 0.84, 0.62)
			mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			br.material_override = mat
			ma.material_override = mat
			stoecke[peer] = {"node": n, "brot": br, "marsh": ma, "mat": mat, "t": 0.0}
		var sk: Dictionary = stoecke[peer]
		var k := int(sitz[peer])
		var zu: Vector3 = (main._flat(main.FIRE_POS) - sitz_pos(k)).normalized()
		var n2: Node3D = sk.node
		n2.global_position = p.global_position + zu * 0.25 + Vector3(0, -0.1, 0) + zu.cross(Vector3.UP) * -0.2
		n2.rotation = Vector3(0.28, atan2(-zu.x, -zu.z), 0)  # leicht nach oben ins Feuer
		sk.t = float(sk.t) + delta
		var gar: float = mein_gar / GAR_ZEIT if p == main.local_player else fposmod(float(sk.t), GAR_ZEIT) / GAR_ZEIT
		var marsh: bool = mein_marsh if p == main.local_player else int(float(sk.t) / GAR_ZEIT) % 2 == 1
		sk.brot.visible = not marsh
		sk.marsh.visible = marsh
		var roh := Color(0.98, 0.96, 0.92) if marsh else Color(0.93, 0.84, 0.62)
		sk.mat.albedo_color = roh.lerp(Color(0.72, 0.45, 0.2), clampf(gar, 0.0, 1.0))
		n2.rotation.z = sin(float(sk.t) * 0.9) * 0.15  # Stock drehen, damit es gleichmäßig wird
	for peer in stoecke.keys():
		if not sitz.has(peer):
			stoecke[peer].node.queue_free()
			stoecke.erase(peer)


func _selbst(delta: float) -> void:
	var lp = main.local_player
	if lp == null or not sitz.has(lp.peer_id):
		return
	mein_gar = minf(GAR_ZEIT, mein_gar + delta)
	if main._flat(lp.global_position).distance_to(sitz_pos(int(sitz[lp.peer_id]))) > 0.9:  # aufgestanden
		req_sitzen.rpc_id(1, -1)
		sitz.erase(lp.peer_id)


func _tafel() -> void:
	var f: Dictionary = main.prog.get("feier", {})
	if f.is_empty():
		tafel_txt.text = "FEIERABEND\n\nNoch kein Tag vorbei."
		return
	var t := "HEUTE\nGefällt: %d Bäume\nVerdient: %s\n" % [maxi(0, _baeume() - int(f.get("b0", 0))), main.fmt(maxf(0.0, float(main.season_earned) - float(f.get("g0", 0.0))))]
	var sitzer: Array = f.get("sitzer", [])
	t += "Am Feuer: %s\n" % (", ".join(sitzer) if not sitzer.is_empty() else "noch keiner")
	if bool(f.get("nacht", false)):
		t += "Morgen: +%d %% Geld" % int(round(bonus_morgen(f) * 100.0))
	else:
		t += "Ausgeruht: +%d %% Geld" % int(round(float(f.get("bonus", 0.0)) * 100.0))
	tafel_txt.text = t


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	var lp = main.local_player
	if sitz.has(lp.peer_id):
		return ["essen"] if mein_gar >= GAR_ZEIT else []
	if not abends():
		return []
	for k in 4:
		if main._flat(pos).distance_to(sitz_pos(k)) < 1.8 and cl.schaut(sitz_pos(k) + Vector3(0, 0.4, 0), 1.8, 0.7) and not k in sitz.values():
			return ["sitzen", k]
	return []


func prompt(t: Array) -> String:
	if str(t[0]) == "essen":
		return "[E] %s essen" % ("Marshmallow" if mein_marsh else "Stockbrot")
	return "[E] Hinsetzen, Feierabend am Feuer"


func use(t: Array) -> void:
	if str(t[0]) == "essen":
		req_essen.rpc_id(1, mein_marsh)
		mein_marsh = not mein_marsh
		mein_gar = 0.0
		return
	req_sitzen.rpc_id(1, int(t[1]))


# ---------------------------------------------------------------- Prüfen

func plaetze() -> Array:
	return [[tafel, TAFEL_BOX]]


func selbsttest(fails: Array) -> void:
	var alt = main.prog.get("feier")
	main.prog.erase("feier")
	var f := feier()
	f.nacht = true
	f.sitzer = ["A", "B"]
	f.esser = ["A"]
	if absf(bonus_morgen(f) - 0.07) > 0.0001:
		fails.append("feier bonus %.3f" % bonus_morgen(f))
	f.sitzer = ["A", "B", "C", "D", "E", "F"]
	if absf(bonus_morgen(f) - BONUS_MAX) > 0.0001:
		fails.append("feier max")
	var dt: float = main.day_time
	main.day_time = 0.5  # Morgen: Bonus wird aktiv
	host_acc = 1.0
	_host(0.0)
	if absf(float(f.bonus) - BONUS_MAX) > 0.0001 or bool(f.nacht) or absf(geld_mult(1) - (1.0 + BONUS_MAX)) > 0.0001:
		fails.append("feier morgen %s" % str(f))
	main.day_time = dt
	var st = main.prog.get("stammplatz")
	main.prog.erase("stammplatz")
	if gesessen(1, "A", STAMM_S - 1.0) or stammgast(1) != "" or not gesessen(1, "A", 1.0) or gesessen(1, "B", STAMM_S) or stammgast(1) != "A" or not gesessen(1, "B", 1.0) or stammgast(0) != "":
		fails.append("feier Stammplatz %s" % str(main.prog.stammplatz))
	if st == null:
		main.prog.erase("stammplatz")
	else:
		main.prog["stammplatz"] = st
	if alt == null:
		main.prog.erase("feier")
	else:
		main.prog["feier"] = alt
