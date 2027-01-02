extends Node
## Update 158: der sture Baum (Adrian: "WITZIG", er flext, gähnt, weicht aus, fängt deine Axt und fällt beleidigt in Zeitlupe).
## Ab und zu weigert sich ein Baum beim letzten Schlag: Augen gehen auf, Ast-Arme klappen aus, er zeigt seine Muskeln.
## Host: wer, wie oft, welcher Streich (stoppt(), aus main._damage_tree und beim Helfer). Alle anderen zeigen nur (stur_*).
## Höchstens einer zur Zeit: deshalb gibt es Gesicht, Arme und Farbe genau einmal. Modelle: art/sturbaum.py

const GLB := "res://models/sturbaum.glb"
const ERST_NACH := 480.0     # Sekunden Spielzeit bis zum ersten
const PAUSE := 780.0         # und danach dazwischen
const CHANCE := 0.09         # je dickem genug Baum, wenn die Pause um ist
const HIEBE := 9             # so viele echte Treffer hält er noch aus, egal wie stark die Axt ist
const HIEB_ABSTAND := 0.3    # auch für Kettensägen: so schnell zählt ein Treffer
const FALL := 5.2            # so lange fällt er
const SAUER := 200.0         # ohne Treffer schläft er wieder ein
const STREICHE := {"flext": 3.0, "weicht": 1.5, "faengt": 2.9, "gaehnt": 2.6}
const LUFT := ["flext", "weicht", "faengt"]  # dabei prallt alles ab
const NASE := "trank_kraft"  # steckt in seiner Nase
const HUEFTE := [-0.62, 0.25, -1.9]  # Arm-Haltung: Schulter hoch, Schulter vor, Ellbogen
const STIRN := [0.9, 0.5, 1.85]

var main: Node
var headless := DisplayServer.get_name() == "headless"
var baum := -1               # alle
var faellt_t := -1.0         # alle: >= 0, wenn er gerade fällt
var bald := false            # alle: beim nächsten Hieb weicht er aus oder fängt die Axt
# Host
var uhr := 0.0
var naechst := ERST_NACH
var rest := 0
var hiebe := HIEBE           # berühmte Riesen halten mehr aus
var zaehl := 0
var plan := {}
var sperr := 0.0
var letzt := 0.0
var frei_baum := -1          # Meisterschlag: der wehrt sich nicht


# ================================================================ Host

func _host(delta: float) -> void:
	uhr += delta
	if baum >= 0 and faellt_t < 0.0 and uhr - letzt > SAUER:
		stur_schlaeft.rpc()


## aus main._damage_tree: true = dieser Treffer macht nichts Normales
func stoppt(sender: int, idx: int, dmg: float) -> bool:
	if idx == baum:
		return faellt_t >= 0.0 or _treffer(sender, idx)
	if baum < 0 and main.gross_f.has(idx) and not main.draussen.wald.riesen.plan(idx).is_empty():  # Update 160: ein berühmter Riese wacht beim ersten Hieb auf
		wecken(idx, sender)
		return true
	if dmg < main.t_hp[idx] or not will(idx) or not _dran():
		return false
	wecken(idx, sender)
	return true


## Im Spiel sagt die Ereignis-Uhr, wann. Bei Tests, wo sie immer ja sagt, bleibt es beim Zufall
func _dran() -> bool:
	return randf() < CHANCE if main.ereignisse.frei else main.ereignisse.darf("sturbaum")


## könnte dieser Baum gerade stur werden?
func will(idx: int) -> bool:
	return baum < 0 and uhr >= naechst and idx != frei_baum and main.unlocked_zone >= 2 and main.t_size[idx] >= 1 \
		and main.t_zone[idx] >= 1 and main.t_zone[idx] <= main.MAX_ZONE and main.tree_r(idx) >= 0.5 and not main.kreativ.ein_schlag


## Helfer hat zu Ende gehackt. true = der Baum steht noch
func helfer(idx: int, pos: Vector3) -> bool:
	if idx == baum:
		if faellt_t >= 0.0:
			return true
		if rest > 2:  # den Rest überlässt er dir
			_treffer(1, idx)
		return true
	if main.gross_f.has(idx) and main.draussen.wald.riesen.ist(idx):  # den weckt nur ein Spieler
		return true
	if not will(idx):
		return false
	for p in main.players_node.get_children():
		if p.global_position.distance_to(pos) < 25.0 and _dran():  # nur wenn es jemand sieht
			wecken(idx, 1)
			return true
	return false


func wecken(idx: int, sender: int) -> void:
	naechst = uhr + PAUSE
	rest = HIEBE
	hiebe = HIEBE
	zaehl = 0
	letzt = uhr
	sperr = uhr + float(STREICHE.flext)
	var s := ["weicht", "faengt", "gaehnt"]
	s.shuffle()
	plan = {2: s[0], 5: s[1], 8: s[2]}
	var r: Array = main.draussen.wald.riesen.plan(idx) if main.gross_f.has(idx) else []
	if not r.is_empty():
		hiebe = r[0]
		rest = hiebe
		plan = r[1]
	var davor := PackedInt32Array()  # Update 224: junge Bäume direkt vor seinem Gesicht weichen
	for i in main._clear_ids(main.tree_pos(idx), main.tree_r(idx) + 3.5):
		if i != idx and main.t_size[i] == 0:
			davor.append(i)
	main.set_tree_states.rpc(davor, 2)
	main.t_hp[idx] = main.tree_max_hp(idx) * 0.45
	main.set_tree_hp.rpc(idx, main.t_hp[idx])
	stur_wach.rpc(idx, sender)


func _treffer(sender: int, idx: int) -> bool:
	if uhr < sperr or uhr - letzt < HIEB_ABSTAND:
		return true
	letzt = uhr
	zaehl += 1
	var streich: String = plan.get(zaehl, "")
	if streich != "":
		stur_streich.rpc(streich, sender)
		if streich in LUFT:  # daneben oder gefangen, kostet dich nichts
			sperr = uhr + float(STREICHE[streich])
			return true
	rest -= 1
	if rest <= 0:
		main.t_hp[idx] = 0.0
		return false  # jetzt fällt er wirklich, ab hier läuft alles wie bei jedem Baum
	main.t_hp[idx] = main.tree_max_hp(idx) * 0.45 * rest / hiebe
	main.set_tree_hp.rpc(idx, main.t_hp[idx])
	if plan.get(zaehl + 1, "") in LUFT:  # der nächste Hieb geht daneben: die Figur soll dann auch ins Leere schlagen
		stur_bald.rpc()
	return true


@rpc("authority", "call_local", "reliable")
func stur_bald() -> void:
	bald = true


## eigener Hieb auf idx: trifft er gerade nichts? (player._local_chop: keine Späne, nur ein Wusch)
func daneben(idx: int) -> bool:
	if idx != baum or faellt_t >= 0.0:
		return false
	if bald or streich_name in LUFT:
		main.play_sfx("st_wusch", _kopf(), -4.0, randf_range(1.1, 1.3))
		return true
	return false


## Neu dazugekommen: steht gerade einer da?
func sync_neu(id: int) -> void:
	if baum >= 0 and faellt_t < 0.0:
		stur_wach.rpc_id(id, baum, 0)


# ================================================================ Alle

@rpc("authority", "call_local", "reliable")
func stur_wach(idx: int, peer: int) -> void:
	if idx < 0 or idx >= main.t_pos.size():
		return
	baum = idx
	faellt_t = -1.0
	bald = false
	streich_name = "flext"
	streich_t = 0.0
	hieb_t = 9.0
	if headless:
		return
	_figur()
	_anziehen(idx)
	auf = 0.0
	var tp: Vector3 = main.tree_pos(idx)
	main.hg.ton.spiel("hk_krach_1", tp + Vector3(0, kopf_y, 0), 0.0, 0.9)
	main.hg.laub(tp + Vector3(0, main.tree_h(idx), 0), main._tree_colors(idx)[1], main.tree_r(idx) * 2.5)
	_stimme("st_hng", 0.55)
	main._shake_near(tp, 0.22, 18.0)
	if peer == main._my_id():
		main.notify_local("Der Baum will nicht fallen. Der ist stur!")


@rpc("authority", "call_local", "reliable")
func stur_streich(art: String, peer: int) -> void:
	if baum < 0 or not STREICHE.has(art):
		return
	bald = false
	streich_name = art
	streich_t = 0.0
	if headless:
		return
	match art:
		"weicht":
			seite = 1.0 if randf() < 0.5 else -1.0
			main.hg.ton.spiel("st_wusch", _kopf(), 0.0, 1.0)
			_stimme("st_kicher", 0.45)
		"faengt":
			axt_da = peer
			var p = main._player(peer)
			hand_axt.mesh = p.axt_netz() if p else main.glb_mesh("res://models/werkzeug.glb", "Tool%d" % main.tool_m(main.tool_tier()))
			axt_von = p.global_position + Vector3(0, 1.3, 0) if p else _kopf()
			main.hg.ton.spiel("st_patsch", _kopf(), 2.0, 1.0)
			_stimme("st_kicher", 0.9)
			_stimme("st_hng", 2.0)
		"gaehnt":
			_stimme("st_gaehn", 0.1)


@rpc("authority", "call_local", "reliable")
func stur_schlaeft() -> void:
	if baum >= 0 and not headless:
		main._set_tree_visual(baum)
	_weg()


## aus main.fell_tree, bei allen: der Baum kippt. main.fall_time(baum) ist jetzt FALL.
func faellt(idx: int, dir: Vector3) -> void:
	if idx != baum:
		return
	faellt_t = 0.0
	axt_da = 0
	streich_name = ""
	if multiplayer.is_server():
		main.draussen.wald.riesen.gefallen(idx)
		var ort: Vector3 = main.tree_pos(idx) + dir * (main.tree_r(idx) + 2.2) + dir.cross(Vector3.UP) * 1.4
		get_tree().create_timer(FALL).timeout.connect(func():
			if main.in_game:
				main._server_spawn_drop(ort, NASE, 0)
				main._send_team(0, "Der sture Baum ist gefallen. Beleidigt! In seiner Nase steckte ein Krafttrank."))
	if headless:
		return
	_stimme("st_hmpf", 0.15)
	_stimme("st_ohh", FALL * 0.5)
	main.hg.ton.spiel("hk_aechz_0", _kopf(), 0.0, 0.7)
	if main.local_player and main.local_player.global_position.distance_to(main.tree_pos(idx)) < 22.0:
		main._slowmo_cam(FALL - 1.4)


## Winkel beim Fallen (u 0..1): schwankt theatralisch, steht noch einmal stolz da, kippt dann ganz langsam
func fallwinkel(u: float, a1: float) -> float:
	if u < 0.34:
		return sin(u / 0.34 * TAU * 1.5) * 0.075 * smoothstep(0.0, 0.2, u)
	if u < 0.5:
		return -0.035 * sin((u - 0.34) / 0.16 * PI)
	return a1 * pow((u - 0.5) / 0.5, 2.0)


## Die Axt der Figur ist gerade in seiner Hand (handwerk.axt_weg)
func haelt(peer: int) -> bool:
	return axt_da != 0 and axt_da == peer


# ================================================================ Figur

var wurzel: Node3D           # am Stammfuß, wird mit dem Stamm geschert
var dreh: Node3D             # schaut zum nächsten Spieler
var kopf: Node3D
var augen: Array = []        # [Auge, Pupille, Lid]
var brauen: Array = []
var muender := {}
var zunge: MeshInstance3D
var nase: MeshInstance3D
var arme: Array = []         # [Schulter, Ellbogen, Hand, Bizeps]
var hand_axt: MeshInstance3D
var rinde: Array = []        # die drei Rinden-Farben, umgefärbt je Baum
var kopf_y := 2.0
var gross := 0.8
var auf := 0.0               # 0 Baum, 1 Figur ganz da
var streich_name := ""
var streich_t := 0.0
var axt_da := 0
var axt_von := Vector3.ZERO
var seite := 1.0
var hieb_t := 9.0
var zeit := 0.0
var leg := Vector2.ZERO      # wie weit er sich lehnt (Seite, vor)
var hoch := 1.0
var pose := [[-1.2, 0.0, 0.3], [-1.2, 0.0, 0.3]]  # je Arm: Schulter hoch, Schulter vor, Ellbogen
var grund: Array = []        # Lage von Stamm und Krone ohne Streich
var laute: Array = []        # [Zeit, Name]


func _teil(name: String, an: Node3D, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, name)
	mi.set_meta("umriss", true)  # interact.gd: kein goldener Umriss um einzelne Gesichtsteile
	mi.position = pos
	an.add_child(mi)
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
		if m and m.resource_name.begins_with("BarkStur"):
			var k := 1 if m.resource_name == "BarkSturDunkel" else (2 if m.resource_name == "BarkSturHell" else 0)
			if rinde[k] == null:
				rinde[k] = m.duplicate()
			mi.set_surface_override_material(i, rinde[k])
	return mi


func _figur() -> void:
	if wurzel:
		return
	rinde = [null, null, null]
	wurzel = Node3D.new()
	add_child(wurzel)
	dreh = Node3D.new()
	wurzel.add_child(dreh)
	kopf = Node3D.new()
	dreh.add_child(kopf)
	_teil("StGesicht", kopf)
	for s: float in [-1.0, 1.0]:  # Godot: Gesicht schaut nach -Z
		var au := _teil("StAuge", kopf, Vector3(0.3 * s, 0.28, -0.02))
		var pu := _teil("StPupille", au, Vector3(0, 0, -0.14))
		var li := _teil("StLid", kopf, Vector3(0.3 * s, 0.28, -0.02))
		augen.append([au, pu, li])
		brauen.append(_teil("StBraue", kopf, Vector3(0.3 * s, 0.62, -0.13)))
	nase = _teil("StNase", kopf, Vector3(0, 0.02, 0.0))
	for m in ["Grins", "Auf", "Schmoll"]:
		muender[m] = _teil("StMund" + m, kopf, Vector3(0, -0.33, 0.0))
	zunge = _teil("StZunge", kopf, Vector3(0.04, -0.42, 0.02))
	for s: float in [1.0, -1.0]:
		var spiegel := Node3D.new()
		spiegel.scale.x = s
		kopf.add_child(spiegel)
		var schulter := _teil("StOberarm", spiegel, Vector3(0.85, -0.25, 0.25))
		var biz := _teil("StBizeps", schulter, Vector3(0.42, 0.1, 0.0))
		var ell := _teil("StUnterarm", schulter, Vector3(0.8, 0, 0))
		var hand := _teil("StHand", ell, Vector3(0.64, 0, 0))
		arme.append([schulter, ell, hand, biz])
	hand_axt = MeshInstance3D.new()
	add_child(hand_axt)
	hand_axt.scale = Vector3.ONE * 1.6


func _anziehen(idx: int) -> void:
	var r: float = main.tree_r(idx)
	gross = main.draussen.wald.riesen.groesse(r) if main.gross_f.has(idx) else clampf(r * 1.12, 0.62, 1.5)
	kopf_y = 1.45 + gross * 0.85
	var c: Color = main._tree_colors(idx)[0]
	for k in 3:
		rinde[k].albedo_color = [c.lightened(0.22), c.darkened(0.12), c.lightened(0.38)][k]
	kopf.position = Vector3(0, kopf_y, -r * (float(main.draussen.wald.riesen.VORN.get(main.t_zone[idx], 0.97)) if main.gross_f.has(idx) else 0.97))
	for a in 2:  # Schultern sitzen seitlich am Stamm
		arme[a][0].position = Vector3(r * 0.8 / gross, -0.3, r * 0.62 / gross)
	main._set_tree_visual(idx)
	grund = main.tree_teile(idx)
	leg = Vector2.ZERO
	hoch = 1.0
	wurzel.visible = true
	hand_axt.visible = false
	laute.clear()
	var lp = main.local_player
	if lp:
		dreh.rotation.y = _zu(lp.global_position)


func _zu(p: Vector3) -> float:
	var d: Vector3 = p - main.tree_pos(baum)
	return atan2(-d.x, -d.z)


func _kopf() -> Vector3:
	return main.tree_pos(baum) + Vector3(0, kopf_y, 0)


func _stimme(name: String, nach: float) -> void:
	laute.append([nach, name])


func _weg() -> void:
	baum = -1
	faellt_t = -1.0
	axt_da = 0
	streich_name = ""
	if wurzel:
		wurzel.visible = false
		hand_axt.visible = false


## aus hackgefuehl.federn: er zuckt statt zu federn
func zuckt() -> void:
	hieb_t = 0.0
	if streich_name == "" and not headless and randf() < 0.4:
		_stimme("st_kicher" if randf() < 0.5 else "st_hmpf", 0.05)


func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if multiplayer.is_server():
		_host(delta)
	if baum < 0:
		return
	if faellt_t >= 0.0:
		faellt_t += delta
		if faellt_t > FALL + 2.0:
			_weg()
			return
	if streich_name != "":
		streich_t += delta
		if streich_t > float(STREICHE[streich_name]):
			streich_name = ""
	if headless or wurzel == null:
		return
	zeit += delta
	hieb_t += delta
	for i in range(laute.size() - 1, -1, -1):
		laute[i][0] -= delta
		if laute[i][0] <= 0.0:
			main.hg.ton.spiel(laute[i][1], _kopf(), 3.0, clampf(1.25 - 0.28 * gross, 0.75, 1.1))
			laute.remove_at(i)
	auf = move_toward(auf, 1.0, delta * 1.9)
	if main.local_player and main.local_player.global_position.distance_to(main.tree_pos(baum)) > 80.0:
		return
	_bewegen(delta)


## Ziel-Haltung für den Moment, alles gleitet dorthin
func _bewegen(delta: float) -> void:
	var tp: Vector3 = main.tree_pos(baum)
	var lp = main.local_player
	var weich := 1.0 - exp(-delta * 9.0)
	var mund := "Grins"
	var lid := 0.35             # 0 offen, 1 zu
	var braue := 0.0            # Drehung nach innen (böse +, traurig -)
	var braue_h := 0.0
	var blick := Vector2.ZERO
	var zl := Vector2(sin(zeit * 1.3) * 0.012, 0.0)
	var zh := 1.0 + sin(zeit * 2.1) * 0.006
	var arm := [[-1.05 + sin(zeit * 2.0) * 0.06, 0.1, 0.35], [-1.05 - sin(zeit * 2.0) * 0.06, 0.1, 0.35]]
	var bizeps := 0.75
	var raus := false
	var t := streich_t
	if faellt_t >= 0.0:
		var u: float = faellt_t / FALL
		mund = "Schmoll" if u < 0.52 else "Auf"
		lid = 0.55 if u < 0.34 else (0.15 if u < 0.5 else 0.3)
		braue = -0.45
		braue_h = 0.06
		if u < 0.34:  # Hand an die Stirn, die andere rudert
			arm = [STIRN, [0.3 + sin(zeit * 6.0) * 0.4, 0.3, 0.3]]
		elif u < 0.5:  # verschränkt die Arme: dreht sich beleidigt weg
			arm = [[-0.8, 0.75, -2.2], [-0.95, 0.75, -2.2]]
			blick = Vector2(0.7, 0.4)
		elif u < 1.0:
			arm = [[1.0 + sin(zeit * 9.0) * 0.2, 0.2, 0.2], STIRN]
		else:  # liegt da, winkt noch einmal schwach
			arm = [[1.1, 0.2, 0.4 + sin(zeit * 7.0) * 0.45], [-0.2, 0.0, 0.2]]
			lid = 0.8
			mund = "Schmoll"
	else:
		match streich_name:
			"flext":
				var druck := 0.5 + 0.5 * sin(t * 7.5 - 1.2)
				arm = [[0.12 + 0.12 * druck, 0.05, 1.75 + 0.45 * druck], [0.12 + 0.12 * druck, 0.05, 1.75 + 0.45 * druck]]
				if t > 1.7:  # zweite Pose: einer hoch, der andere vor den Bauch
					arm = [[0.75, 0.0, 1.5 + 0.4 * druck], HUEFTE]
				bizeps = 1.15 + 0.75 * druck
				zh = 1.0 + 0.035 * druck
				zl.x = 0.05 if t > 1.7 else 0.0
				lid = 0.12 + 0.25 * druck
				braue = 0.35
				braue_h = 0.05
				blick = Vector2(0.75, 0.0) if t > 0.8 and t < 1.6 else Vector2(0, -0.2)  # bewundert seinen Oberarm
			"weicht":
				var k := sin(clampf(t / 0.95, 0.0, 1.0) * PI)
				zl = Vector2(seite * 0.36 * minf(1.0, k * 1.5), 0.0)
				zh = 1.0 - 0.05 * k
				lid = 0.5
				braue_h = 0.09
				arm = [HUEFTE, HUEFTE]  # Hände in die Hüften
				blick = Vector2(-seite * 0.6, -0.2)
				raus = t > 0.5
			"faengt":
				lid = 0.42
				braue_h = 0.08
				raus = t > 0.7 and t < 1.9
				if t < 1.7:  # hoch damit, dreht sie zwischen den Fingern
					arm[0] = [0.55, 0.35, 0.75]
				else:  # "Hier, bitte. Hast du verloren."
					arm[0] = [-0.45, 1.25, 0.1]
					zl.y = -0.08
				arm[1] = HUEFTE
				blick = Vector2(0.5, 0.35) if t > 0.5 and t < 1.6 else Vector2(0, -0.3)
			"gaehnt":
				var g := smoothstep(0.1, 0.7, t) * (1.0 - smoothstep(1.9, 2.4, t))
				mund = "Auf" if g > 0.15 else "Grins"
				muender.Auf.scale = Vector3(0.75 + 0.3 * g, 0.35 + 0.95 * g, 1.0)
				lid = lerpf(0.5, 0.97, g)
				braue_h = 0.12 * g
				zh = 1.0 + 0.04 * g
				zl.y = 0.06 * g
				arm = [[lerpf(-1.0, 1.15, g), -0.1, 0.35], [lerpf(-1.0, -0.05, g), 0.9, lerpf(0.4, 2.2, g)]]  # streckt sich, Hand vor den Mund
			_:
				if fmod(zeit, 3.7) < 0.13:
					lid = 1.0
				if fmod(zeit, 7.0) > 5.4:  # wartet: trommelt mit den Fingern, schaut weg
					blick = Vector2(0.6, 0.5)
					arm[1] = HUEFTE
	if hieb_t < 0.3 and streich_name != "faengt":  # autsch
		var au := 1.0 - hieb_t / 0.3
		lid = maxf(lid, 0.85)
		mund = "Schmoll"
		zh -= 0.05 * au * absf(cos(hieb_t * 40.0))
		zl.y += 0.05 * au * cos(hieb_t * 34.0)
	# gleiten
	var schnell := 1.0 - exp(-delta * (16.0 if streich_name == "weicht" else 8.0))
	leg = leg.lerp(zl, schnell)
	hoch = lerpf(hoch, zh, schnell)
	for a in 2:
		for k in 3:
			pose[a][k] = lerpf(pose[a][k], arm[a][k], weich)
		var A: Array = arme[a]
		A[0].rotation = Vector3(0, pose[a][1], pose[a][0])
		A[1].rotation = Vector3(0, pose[a][1] * 0.4, pose[a][2])
		A[2].rotation = Vector3(0, 0, 0.3 * sin(zeit * 3.0 + a))
		A[0].scale = Vector3.ONE * lerpf(0.02, 1.2, clampf(auf * 1.6 - 0.35 - 0.2 * a, 0.0, 1.0))
		var bz := lerpf(A[3].scale.x, bizeps, weich * 1.4)
		A[3].scale = Vector3(minf(1.15, bz), bz, bz)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var li: Node3D = augen[i][2]
		li.rotation.x = lerpf(li.rotation.x, lerpf(0.95, -1.25, lid), weich * 2.0 if weich < 0.5 else 1.0)
		var pu: Node3D = augen[i][1]
		pu.position = pu.position.lerp(Vector3(blick.x * 0.09, blick.y * 0.08, -0.135 + 0.02 * blick.length()), weich)
		brauen[i].rotation.z = lerpf(brauen[i].rotation.z, braue * s, weich)
		brauen[i].position.y = lerpf(brauen[i].position.y, 0.62 + braue_h + (0.05 if i == 0 and streich_name in ["weicht", "faengt"] else 0.0), weich)
	for m in muender:
		muender[m].visible = m == mund
	zunge.visible = raus and mund == "Grins"
	nase.visible = faellt_t < FALL  # beim Aufschlag springt sie ab
	kopf.scale = Vector3.ONE * gross * lerpf(0.05, 1.0, clampf(auf * 1.4, 0.0, 1.0)) * (1.0 + 0.12 * sin(clampf(auf, 0.0, 1.0) * PI))
	if faellt_t >= 0.0:
		var e: Dictionary = main.hg.fall_von(baum)
		if e.is_empty():
			wurzel.visible = false
			return
		wurzel.global_transform = e.n.global_transform * Transform3D(Basis(), tp - e.angel)
		return
	if lp and streich_name != "weicht":
		dreh.rotation.y = lerp_angle(dreh.rotation.y, _zu(lp.global_position), 1.0 - exp(-delta * 4.0))
	# lehnen = scheren: die Wurzeln bleiben im Boden, der Stamm biegt sich
	var vor := Vector3(leg.x, 0, leg.y).rotated(Vector3.UP, dreh.rotation.y)
	var br := 1.0 / sqrt(hoch)
	var S := Basis(Vector3(br, 0, 0), Vector3(vor.x, hoch, vor.z), Vector3(0, 0, br))
	wurzel.global_transform = Transform3D(S, tp)
	_stamm(S, vor, tp)
	_axt(lp)


func _stamm(S: Basis, vor: Vector3, tp: Vector3) -> void:
	var key: Vector2i = main._chunk_of(baum)
	if not main.chunk_vis.has(key):
		return
	var ck: Dictionary = main.chunk_vis[key]
	var form: Array = main._baum(baum)
	var kipp := Basis(Vector3(vor.z, 0, -vor.x).normalized(), vor.length() * 1.2) if vor.length() > 0.001 else Basis()
	for k in mini(2, grund.size()):
		var x: Transform3D = grund[k][1]
		var b: Basis = S * x.basis if k == 0 else kipp * x.basis * Basis.from_scale(Vector3.ONE * (1.0 + (hoch - 1.0) * 2.5))
		(ck.mm[form[k * 2]] as MultiMesh).set_instance_transform(ck.platz[baum][k], Transform3D(b, tp + S * (x.origin - tp)))


## Die gefangene Axt: fliegt in seine Hand, wird gedreht, kommt höflich zurück
func _axt(lp: Node3D) -> void:
	if axt_da == 0:
		return
	var p = main._player(axt_da)
	if streich_name != "faengt" or p == null:
		if p:
			p.shown_tier = -1  # wieder in der Hand
		axt_da = 0
		hand_axt.visible = false
		return
	var hand: Vector3 = arme[0][2].global_transform * Vector3(0.24, 0, 0)
	var t := streich_t
	hand_axt.visible = true
	var ziel: Vector3 = p.global_position + Vector3(0, 1.1, 0)
	if t < 0.22:
		hand_axt.global_position = axt_von.lerp(hand, t / 0.22)
	elif t < 2.45:
		hand_axt.global_position = hand
	else:
		var v := (t - 2.45) / 0.45
		hand_axt.global_position = hand.lerp(ziel, v) + Vector3(0, sin(v * PI) * 0.35, 0)
	hand_axt.rotation = Vector3(0.0, dreh.global_rotation.y, (t * 13.0 if t < 1.6 else 0.35))
	for w in p.tools + p.view_tools:
		(w as Node3D).visible = false


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f := []
	var lp = main.local_player  # Adrian 29.12.: "Ich habe sie immer noch in der Hand, wenn er mir die wegnimmt"
	var in_hand := func() -> bool: return ([lp.sammel, lp.vsammel] + lp.tools + lp.view_tools).any(func(a): return a != null and a.visible)
	lp._update_visuals(0.01)
	var vorher: bool = in_hand.call()
	axt_da = lp.peer_id
	lp._update_visuals(0.01)
	if in_hand.call():
		f.append("Sturer Baum hat die Axt, sie ist aber noch in der Hand")
	axt_da = 0
	lp.shown_tier = -1
	lp._update_visuals(0.01)
	if in_hand.call() != vorher or not vorher:
		f.append("Axt kommt nach dem sturen Baum nicht zurück in die Hand")
	var i := -1
	for j in main.t_pos.size():
		if main.t_zone[j] == 2 and main.t_size[j] == 2 and main.t_state[j] == 0:
			i = j
			break
	var alt := [uhr, naechst, main.unlocked_zone]
	main.unlocked_zone = maxi(2, main.unlocked_zone)
	if will(i):
		f.append("stur: zu früh")
	uhr = naechst + 1.0
	if not will(i):
		f.append("stur: will nicht")
	wecken(i, 1)
	if baum != i or main.t_state[i] != 0 or main.t_hp[i] <= 0.0:
		f.append("stur: wacht nicht auf")
	var n := 0
	while main.t_state[i] == 0 and n < 40:  # auch ein Riesenschaden braucht HIEBE Treffer und drei Streiche
		n += 1
		uhr += 4.0
		main._damage_tree(1, i, 1e12, main.tree_pos(i) + Vector3(0, 0, 2))
	if n < HIEBE + 2 or n > HIEBE + 3 or main.t_state[i] != 1:
		f.append("stur: %d Hiebe, Zustand %d" % [n, main.t_state[i]])
	if absf(main.fall_time(i) - FALL) > 0.01:
		f.append("stur: Fallzeit %.1f" % main.fall_time(i))
	var weg := main.drops.size() as int
	await get_tree().create_timer(FALL + 2.4).timeout
	var da := false
	for d in main.drops.values():
		da = da or d.type == NASE
	if not da or baum != -1:
		f.append("stur: Nase %s, Baum %d, Sachen %d" % [da, baum, weg])
	uhr = alt[0]
	naechst = alt[1]
	main.unlocked_zone = alt[2]
	if fallwinkel(1.0, 1.4) < 1.39 or absf(fallwinkel(0.2, 1.4)) > 0.1:
		f.append("stur: Fallwinkel")
	return f
