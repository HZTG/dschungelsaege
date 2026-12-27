extends Node
## Update 166 "Nach dem Mega-Baum": Werft, Schiff und Überfahrt zur Winterinsel. Kinder: insel_ort.gd (die Insel selbst), wrack.gd (Tauchen),
## runde.gd (neue Runde mit Sonderregeln). Hängt als Teil "Insel" unter draussen.gd, wie die anderen Entdeckungen.
## Die Werft steht am Nordufer beim Mega-Baum. Alle bringen Holz ("holz") und hämmern dann zusammen ("schlag"), so wächst das
## Schiff in fünf großen Teilen. Die Überfahrt steht für alle an derselben Stelle im Meer (SEE): das Schiff bleibt fest,
## Wellen, Delfine und Eisberge ziehen vorbei. So können alle frei an Deck laufen und sehen sich ohne Zittern.
## Gebaut wird erst, wenn man in der Nähe ist, und danach wieder weggeräumt. Weit weg kostet das alles nichts.
## Stand: main.prog.insel (daten()). Nur der Host ändert ihn (req_*).

const GLB := "res://models/winter.glb"   # art/winter.py
const WERFT := Vector3(-31, 0, -1200)
const WERFT_RY := PI / 2.0               # Bug zeigt nach Westen, die Breitseite zum Wald
const WERFT_R := 12.0
const AUF := 1.75                        # so hoch liegt das Schiff auf den Rollen
const SICHT := 150.0
const SEE := Vector3(-330, -0.45, -1640)
const DAUER := 34.0
const DAUER_KURZ := 14.0                 # wer die Insel kennt, ist schneller da
const TEILE := [["Kiel", 20], ["Rumpf", 45], ["Mast", 30], ["Segel", 25], ["Bugfigur", 10]]
const SCHLAEGE := 12                     # so oft hämmert das Team je Teil
const FARBEN := [["Rot", Color(0.78, 0.22, 0.16)], ["Blau", Color(0.2, 0.42, 0.72)], ["Grün", Color(0.25, 0.55, 0.3)], ["Gelb", Color(0.93, 0.7, 0.2)], ["Lila", Color(0.52, 0.32, 0.65)], ["Weiß", Color(0.92, 0.9, 0.84)]]
const FIGUREN := ["Affe mit Krone", "Pinguin", "Goldene Axt", "Badeente"]
const BUG := Vector3(0, 2.35, -8.35)     # hier sitzt die Bugfigur (Schiff-lokal)
const DECK := 1.5

var main: Node
var d: Node                    # draussen.gd
var headless := DisplayServer.get_name() == "headless"
var ort: Node                  # insel_ort.gd
var wrack: Node                # wrack.gd
var runde: Node                # runde.gd
var werft: Node3D
var w_schiff: Node3D
var w_tafel: Label3D
var w_stand := []              # was gerade gebaut dasteht
var w_haufen: Array = []
var w_pip: Node3D
var lack: StandardMaterial3D
var tuch: StandardMaterial3D
var takt := 0.0
var uhr := 0.0
var schlag_ms := {}            # Host: peer -> ms
var auf_reise := []            # Host: wer zuletzt zur Insel abgelegt hat, nur der kann sie entdecken
var klopf_t := 9.0
# Überfahrt (nur bei denen, die mitfahren)
var fahrt := {}                # {t, dauer, hin}
var see: Node3D
var s_schiff: Node3D
var delfine: Array = []
var berge: Array = []
var wellen: MultiMeshInstance3D
var kueste: Node3D
var rad: Node3D
var glocke: Node3D
var jubel := 0.0               # Glocke geläutet: alle Delfine springen hoch
var wimpel: Array = []


func _ready() -> void:
	for t in [["ort", "insel_ort.gd", "Ort"], ["wrack", "wrack.gd", "Wrack"], ["runde", "runde.gd", "Runde"]]:
		var n: Node = load("res://" + t[1]).new()
		n.name = t[2]
		n.main = main
		n.set("insel", self)
		add_child(n)
		set(t[0], n)


func bauen() -> void:
	lack = StandardMaterial3D.new()
	tuch = StandardMaterial3D.new()
	for m in [[lack, "planken"], [tuch, "stoff"]]:
		m[0].albedo_texture = load("res://textures/mix_%s.png" % m[1])
		m[0].texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m[0].uv1_triplanar = true
		m[0].uv1_scale = Vector3.ONE * 0.5
		m[0].vertex_color_use_as_albedo = true
		m[0].diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		m[0].specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	tuch.cull_mode = BaseMaterial3D.CULL_DISABLED
	runde.bauen()


# ================================================================ Stand

func daten() -> Dictionary:
	if not main.prog.get("insel") is Dictionary:
		main.prog["insel"] = {}
	main.prog.insel.merge({"teil": 0, "holz": 0, "schlag": 0, "farbe": 0, "bug": 0, "wer": {}, "da": 0, "ziel": 0, "baum": 0, "scheit": 0, "feuer": [0, 0, 0], "licht": [0, 0, 0], "tanz": 0, "hallo": 0, "funde": [], "luft": 0})
	return main.prog.insel


## Nur lesen, auch bevor es losgeht
func st(k: String, sonst = 0):
	var s = main.prog.get("insel")
	return s.get(k, sonst) if s is Dictionary else sonst


func offen() -> bool:
	return main.inseln_open()


## Licht und Nebel in kaltem Blau statt in der Farbe der letzten Zone (zonen.licht_ziel)
func winterlich() -> bool:
	return not fahrt.is_empty() or ort.node != null and main.local_player != null and ort.hier(main.local_player.global_position)


func schiff_fertig() -> bool:
	return int(st("teil")) >= TEILE.size()


func sync() -> void:
	main.sync_prog.rpc(main.prog)


## Kleine Belohnung fürs Team, in Stämmen der besten Zone
func geld(n: float) -> float:
	var m: float = n * main.zone_value(main.unlocked_zone) * main.lohn_mult()
	main.money += m
	main._send_team(0, "")
	return m


# ================================================================ Bauhelfer (auch für insel_ort und wrack)

func teil(name: String, eltern: Node3D, pos := Vector3.ZERO, ry := 0.0, gr := 1.0, schatten := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, name)
	mi.position = pos
	mi.rotation.y = ry
	mi.scale = Vector3.ONE * gr
	if not schatten:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(mi)
	return mi


func kiste(gr: Vector3, pos: Vector3, eltern: Node3D, ry := 0.0) -> StaticBody3D:
	var b := BoxShape3D.new()
	b.size = gr
	return form(b, pos, eltern, ry)


func rohr(r: float, h: float, pos: Vector3, eltern: Node3D) -> StaticBody3D:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	return form(c, pos + Vector3(0, h * 0.5, 0), eltern)


func form(s: Shape3D, pos: Vector3, eltern: Node3D, ry := 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = s
	sb.add_child(cs)
	sb.position = pos
	sb.rotation.y = ry
	eltern.add_child(sb)
	return sb


## Das Schiff bis Teil n. Anstrich und Segel haben die gewählte Farbe.
func schiff(eltern: Node3D, n: int, mit_figur := true) -> Node3D:
	var s := Node3D.new()
	eltern.add_child(s)
	var c: Color = FARBEN[clampi(int(st("farbe")), 0, FARBEN.size() - 1)][1]
	lack.albedo_color = c.lightened(0.12)
	tuch.albedo_color = c.lightened(0.2)
	for i in mini(n, 4):
		var mi := teil("Schiff" + ["Kiel", "Rumpf", "Mast", "Segel"][i], s)
		_farbe(mi)
		if i == 2:
			teil("Steuerrad", s, Vector3(0, 2.55, 3.05), 0.0, 1.0, false).name = "Rad"
			teil("Glocke", s, Vector3(-1.1, 2.9, -4.0), 0.0, 1.0, false).name = "Glocke"
	if n >= 4:
		var wi := teil("Wimpel", s, Vector3(0, 10.9, -0.6), 0.0, 1.0, false)
		wi.name = "Wimpel"
		_farbe(wi)
		main.funktionen.flagge.an(wi, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(0, 0.75, 0)), 2.4, 1.6)  # Update 168
	if n >= 5 and mit_figur:
		teil("Bug%d" % clampi(int(st("bug")), 0, FIGUREN.size() - 1), s, BUG).name = "Bug"
	return s


func _farbe(mi: MeshInstance3D) -> void:
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m and m.resource_name == "WoodLack":
			mi.set_surface_override_material(i, lack)
		elif m and m.resource_name == "ClothFarbe":
			mi.set_surface_override_material(i, tuch)


func _halb(y: float) -> float:
	var t := (y + 7.0) / 15.0
	return 2.6 * (minf(1.0, 0.72 + t * 1.4) if t < 0.2 else (1.0 if t < 0.55 else maxf(0.0, 1.0 - pow((t - 0.55) / 0.45, 2.1))))


## Boden und Reling zum Anstoßen (Bug = -Z)
func _deck(s: Node3D) -> void:
	for i in 14:
		var y := -6.5 + i
		kiste(Vector3(maxf(0.8, _halb(y) * 2.0), 0.6, 1.02), Vector3(0, DECK - 0.3, -y), s)
	var alt := Vector2(_halb(-7.0), -7.0)
	for i in range(1, 15):
		var y := -7.0 + i
		var neu := Vector2(maxf(0.15, _halb(y)), y)
		for sx: float in [1.0, -1.0]:
			var a := Vector3(alt.x * sx, 0, -alt.y)
			var b := Vector3(neu.x * sx, 0, -neu.y)
			kiste(Vector3(0.3, 4.0, a.distance_to(b) + 0.2), (a + b) * 0.5 + Vector3(0, DECK + 1.6, 0), s, atan2(b.x - a.x, b.z - a.z))
		alt = neu
	kiste(Vector3(5, 4, 0.3), Vector3(0, DECK + 1.6, 6.9), s)
	kiste(Vector3(3.2, 1.8, 2.3), Vector3(0, DECK + 0.9, 5.2), s)
	kiste(Vector3(0.5, 9.0, 0.5), Vector3(0, DECK + 4.5, -0.6), s)
	kiste(Vector3(0.6, 1.0, 0.4), Vector3(0, DECK + 0.5, 3.3), s)
	kiste(Vector3(0.7, 0.8, 0.7), Vector3(1.7, DECK + 0.4, -0.6), s)
	kiste(Vector3(0.9, 0.8, 0.9), Vector3(-1.7, DECK + 0.4, -0.2), s)


# ================================================================ Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	uhr += delta
	takt -= delta
	if takt <= 0.0:
		takt = 0.5
		if not headless:
			_strom()
	if headless:
		return
	if werft:
		_werft_bild(delta)
	if not fahrt.is_empty():
		_see_bild(delta)


## Aufbauen und wegräumen je nach Abstand
func _strom() -> void:
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	var weit: float = main._flat(lp.global_position).distance_to(WERFT)
	if werft == null and weit < SICHT and offen():
		_werft_bauen()
	elif werft and (weit > SICHT + 40.0 or not offen()):
		werft.queue_free()
		werft = null
	if werft:
		_werft_stand()
	if fahrt.is_empty():
		ort.strom(lp.global_position)


# ================================================================ Werft

func _werft_bauen() -> void:
	werft = Node3D.new()
	werft.name = "Werft"
	main.add_child(werft)
	werft.position = WERFT
	werft.rotation.y = WERFT_RY
	w_stand = []
	w_haufen = []
	w_schiff = null
	w_pip = null
	teil("Helling", werft)
	kiste(Vector3(5.0, 3.6, 14.0), Vector3(0, 1.8, 0), werft)
	# Bautafel, zeigt zum Wald (+X der Werft ist Süden)
	var t := teil("Zielschild", werft, Vector3(5.6, 0, 3.0), -PI / 2.0)
	kiste(Vector3(0.3, 2.8, 3.0), Vector3(5.6, 1.4, 3.0), werft)
	w_tafel = schild(t, 26)
	for k in 8:  # Holz, das schon geliefert ist
		var h := teil("Scheit", werft, Vector3(4.6 + 0.75 * (k % 4) * 0.55, 0.05 + 0.3 * (k / 4), -3.6), 0.0, 1.35, false)
		w_haufen.append(h)
	_werft_stand()


## Schrift auf dem Zielschild (Vorderseite = -Z des Schilds)
func schild(t: Node3D, gr: int) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.font_size = gr * 2
	l.pixel_size = 0.0028
	l.outline_size = 0
	l.modulate = Color(0.24, 0.12, 0.05)
	l.position = Vector3(0, 1.65, -0.14)
	l.rotation.y = PI
	l.width = 1000.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.double_sided = false
	l.visibility_range_end = 45.0
	t.add_child(l)
	return l


func _werft_stand() -> void:
	var n := int(st("teil"))
	var neu := [n, st("farbe"), st("bug"), int(st("ziel")) >= ort.ZIELE.size()]
	var i := mini(n, TEILE.size() - 1)
	var voll: bool = int(st("holz")) >= int(TEILE[i][1])
	if n >= TEILE.size():
		w_tafel.text = tr("Euer Schiff ist fertig!") + "\n" + tr("Steigt ein, die Winterinsel wartet.")
	else:
		w_tafel.text = tr("Schiff: %s (%d von %d)" % [tr(TEILE[i][0]), n + 1, TEILE.size()]) + "\n" + (tr("Holz ist da. Jetzt alle hämmern! %d von %d" % [int(st("schlag")), SCHLAEGE]) if voll else tr("%d von %d Stämmen" % [int(st("holz")), int(TEILE[i][1])]))
	for k in w_haufen.size():
		w_haufen[k].visible = n < TEILE.size() and int(st("holz")) * 8 > k * int(TEILE[i][1])
	if neu == w_stand:
		return
	var wuchs: bool = not w_stand.is_empty() and n > int(w_stand[0])
	w_stand = neu
	if w_schiff:
		w_schiff.free()
	w_schiff = schiff(werft, n)
	w_schiff.position.y = AUF
	if wuchs:  # das neue Teil senkt sich herab
		var kinder := w_schiff.get_children()
		var t: Node3D = kinder[kinder.size() - 1] if n != 3 else w_schiff.get_node_or_null("SchiffMast")
		if t:
			var ziel: float = t.position.y
			t.position.y = ziel + 6.0
			create_tween().tween_property(t, "position:y", ziel, 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if n >= 2:  # Farbtopf und Figuren-Bock: hier wählt man aus
		if werft.get_node_or_null("Topf") == null:
			var to := teil("Fund0", werft, Vector3(5.2, 0, -0.6), -PI / 2.0, 1.0)
			to.name = "Topf"
			var b := teil("Bug3", werft, Vector3(5.2, 1.0, -0.6), -PI / 2.0, 0.55, false)
			b.name = "TopfBild"
	if w_pip == null and neu[3]:  # Pip ist mitgekommen und passt auf das Schiff auf
		w_pip = ort.pinguin(werft, true)
		w_pip.position = Vector3(5.4, 0, 5.6)
		w_pip.rotation.y = -PI / 2.0


func _werft_bild(delta: float) -> void:
	klopf_t += delta
	if w_schiff:
		w_schiff.rotation.z = sin(klopf_t * 40.0) * 0.012 * maxf(0.0, 1.0 - klopf_t * 4.0)
		var wi := w_schiff.get_node_or_null("Wimpel")
		if wi:
			wi.rotation.y = 2.6 + sin(uhr * 2.3) * 0.3
	if w_pip:
		ort.pip_bild(w_pip, uhr)


## Host: Bäume unter der Werft weg (main._clear_floss ruft das nach jedem Laden auf)
func roden() -> void:
	if not multiplayer.is_server():
		return
	var ids: Array = main._clear_ids(WERFT, WERFT_R)
	for i in ids:
		main.t_state[i] = 2
	if not ids.is_empty():
		main.set_tree_states.rpc(ids, 2)


# ================================================================ Host: bauen, wählen, fahren

func _an_werft(s: int, r := 16.0) -> bool:
	var p = main._player(s)
	return p != null and main._flat(p.global_position).distance_to(WERFT) < r


@rpc("any_peer", "call_local", "reliable")
func req_holz() -> void:
	if not multiplayer.is_server() or not offen() or schiff_fertig() or not _an_werft(main._sender()):
		return
	var s: int = main._sender()
	var da := daten()
	var fehlt: int = int(TEILE[int(da.teil)][1]) - int(da.holz)
	if fehlt <= 0:
		return
	var lst: Array = main.carry_list.get(s, [])
	var n := mini(fehlt, lst.size())
	if n > 0:
		main._set_carry_list(s, lst.slice(n))
	var k := mini(fehlt - n, int(main.wood_store))
	if k > 0:
		main.wood_store -= k
		main._fill_racks()
		n += k
	if n <= 0:
		main._tell(s, "Bring Stämme mit. Holz aus dem Holzlager zählt auch.")
		return
	da.holz = int(da.holz) + n
	_mitgemacht(s, n)
	sync()
	bau_fx.rpc("holz", n)


@rpc("any_peer", "call_local", "reliable")
func req_schlag() -> void:
	if not multiplayer.is_server() or not offen() or schiff_fertig() or not _an_werft(main._sender()):
		return
	var s: int = main._sender()
	var da := daten()
	var jetzt := Time.get_ticks_msec()
	if int(da.holz) < int(TEILE[int(da.teil)][1]) or jetzt - int(schlag_ms.get(s, 0)) < 280:
		return
	schlag_ms[s] = jetzt
	da.schlag = int(da.schlag) + 1
	_mitgemacht(s, 1)
	if int(da.schlag) >= SCHLAEGE:
		da.schlag = 0
		da.holz = 0
		da.teil = int(da.teil) + 1
		main._send_team(0, "Das Schiff wächst! Fertig ist jetzt: %s." % TEILE[int(da.teil) - 1][0])
	sync()
	bau_fx.rpc("fertig" if int(da.schlag) == 0 else "schlag", int(da.teil))


func _mitgemacht(s: int, n: int) -> void:
	var w: Dictionary = daten().wer
	var nm: String = main._pname(s)
	w[nm] = int(w.get(nm, 0)) + n


@rpc("any_peer", "call_local", "reliable")
func req_aussehen(was: String, i: int) -> void:
	if not multiplayer.is_server() or not offen() or not _an_werft(main._sender()):
		return
	if was == "farbe" and i >= 0 and i < FARBEN.size() or was == "bug" and i >= 0 and i < FIGUREN.size():
		daten()[was] = i
		sync()


@rpc("authority", "call_local", "reliable")
func bau_fx(was: String, n: int) -> void:
	if headless:
		return
	var p := WERFT + Vector3(randf_range(-5, 5), 2.2, 2.8)
	if was == "holz":
		main.play_sfx("plumps", p, 0.0, 0.8)
		main.chips(WERFT + Vector3(-4, 1, 5), Color(0.6, 0.4, 0.22), mini(20, 6 + n))
		return
	klopf_t = 0.0
	main.play_sfx("hammer", p, -5.0, randf_range(0.85, 1.1))
	main.chips(p, Color(0.7, 0.5, 0.3), 8)
	if was == "fertig":
		main.play_fanfare()
		main.confetti_at(WERFT + Vector3(0, 5, 0))
		takt = 0.0
		if n >= TEILE.size():
			main.show_banner(tr("EUER SCHIFF IST FERTIG!"), tr("Steigt ein. Hinter dem Meer liegt eine Insel voller Schnee."))


## Ablegen: alle, die beim Schiff stehen, fahren zusammen
@rpc("any_peer", "call_local", "reliable")
func req_los(hin: bool) -> void:
	if not multiplayer.is_server() or not schiff_fertig():
		return
	var von: Vector3 = WERFT if hin else ort.LANDUNG
	var wer := []
	var s: int = main._sender()
	var da := false
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(main._flat(von)) < 17.0:
			wer.append(p.peer_id)
			da = da or p.peer_id == s
	if da:
		if hin:
			for x in wer:  # wer schon unterwegs ist, entdeckt sie trotzdem
				if not x in auf_reise:
					auf_reise.append(x)
		los.rpc(wer, hin, DAUER_KURZ if int(st("da")) == 1 else DAUER)


@rpc("authority", "call_local", "reliable")
func los(wer: Array, hin: bool, dauer: float) -> void:
	var i := wer.find(main._my_id())
	if i < 0 or not fahrt.is_empty() or main.local_player == null:
		return
	if headless:
		_ankunft(hin)
		return
	if main.local_player.riding:
		main.local_player.toggle_ride()
	main.open_overlay("")
	fahrt = {"t": -0.4, "dauer": dauer, "hin": hin, "ende": false}
	main._fade(func():
		_see_bauen(hin)
		ort.weg()
		var lp = main.local_player
		lp.global_position = SEE + Vector3((i % 3 - 1) * 1.1, DECK + 0.15, 1.6 - (i / 3) * 1.4)
		lp.velocity = Vector3.ZERO
		lp.yaw = 0.35
		main.notify_local("Leinen los! Lauf ruhig an Deck herum. An der Glocke warten die Delfine."))


@rpc("any_peer", "call_local", "reliable")
func req_deck(was: String) -> void:
	if not multiplayer.is_server() or not was in ["glocke", "schnell"]:
		return
	var p = main._player(main._sender())
	if p != null and p.global_position.distance_to(SEE) < 20.0:
		deck_fx.rpc(was)


@rpc("authority", "call_local", "reliable")
func deck_fx(was: String) -> void:
	if headless or fahrt.is_empty() or see == null:
		return
	if was == "glocke":
		jubel = 5.0
		main.play_sfx("glocke", SEE + Vector3(0, 3, -4), 2.0, 1.2)
	elif float(fahrt.t) < float(fahrt.dauer) - 5.0:
		fahrt.dauer = float(fahrt.t) + maxf(4.0, (float(fahrt.dauer) - float(fahrt.t)) * 0.5)
		main.play_sfx("z_wind", SEE + Vector3(0, 5, 0), 4.0, 1.2)
		main.notify_local("Volle Segel voraus!")


# ================================================================ Überfahrt

func _see_bauen(hin: bool) -> void:
	see = Node3D.new()
	see.name = "Ueberfahrt"
	main.add_child(see)
	see.position = SEE
	s_schiff = schiff(see, 5)
	_deck(see)
	rad = s_schiff.get_node("Rad")
	glocke = s_schiff.get_node("Glocke")
	wimpel = [s_schiff.get_node("Wimpel")]
	delfine = []
	for k in 6:
		delfine.append({"n": teil("Delfin", see, Vector3(0, -3, 0), 0.0, 1.25, false), "x": (6.3 + (k % 3) * 1.7) * (1.0 if k % 2 == 0 else -1.0), "z": -7.0 + k * 2.7, "o": k * 0.61, "nass": true})
	berge = []
	for k in 5:
		var b := Node3D.new()
		see.add_child(b)
		teil("Eisberg", b, Vector3.ZERO, k * 1.3, 1.0 + 0.35 * (k % 3), false)
		var pi: Node3D = null
		if k % 2 == 0:
			pi = ort.pinguin(b, k == 0)
			pi.position = Vector3(0, 3.88, 0) * (1.0 + 0.35 * (k % 3))
		berge.append({"n": b, "p": pi, "z": -60.0 - k * 34.0, "x": (17.0 + 5.0 * (k % 3)) * (1.0 if k % 2 == 0 else -1.0)})
	var wm := SphereMesh.new()   # flache Wellenkämme, ziehen vorbei
	wm.radius = 1.0
	wm.height = 1.2
	wm.radial_segments = 10
	wm.rings = 4
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = wm
	mm.instance_count = 46
	wellen = MultiMeshInstance3D.new()
	wellen.multimesh = mm
	wellen.custom_aabb = AABB(Vector3(-70, -3, -110), Vector3(140, 8, 170))
	wellen.material_override = main._mat(Color(0.7, 0.9, 1.0))   # helle Kämme, dunkles Wasser sah aus wie Steine
	wellen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	see.add_child(wellen)
	for sx: float in [1.0, -1.0]:   # Gischt am Bug
		var g: CPUParticles3D = d.spaet.dinge.values()[0].staub(Vector3(sx * 1.0, 0.1, -6.6), Color(0.92, 0.97, 1.0), 26, 1.5, Vector3(sx * 2.2, 2.0, 5.0), 0.35, 0.2, 5.0, see)
		g.visibility_range_end = 0.0
	kueste = Node3D.new()        # das Ziel kommt langsam näher
	see.add_child(kueste)
	kueste.position = Vector3(0, 0, -240)
	if hin:
		ort.kulisse(kueste)
	else:
		for e in [["Turm", Vector3(-14, 0.3, 0), 1.4], ["Riesenpilz", Vector3(8, 0.3, -6), 2.4], ["Riesenpilz2", Vector3(20, 0.3, 3), 1.9], ["Pfahlhaus", Vector3(-2, 0.3, 6), 1.4]]:
			var mi := teil("Stumpf", kueste, e[1], 0.4, e[2])
			mi.mesh = main.glb_mesh("res://models/inseln.glb", e[0])
		var bo := teil("Wehe1", kueste, Vector3.ZERO, 0.0, 12.0)
		bo.mesh = main.glb_mesh("res://models/inseln.glb", "Insel")
		bo.scale = Vector3(34, 1.0, 26)


func _see_bild(delta: float) -> void:
	fahrt.t = float(fahrt.t) + delta
	var t: float = fahrt.t
	if see == null:
		return
	jubel = maxf(0.0, jubel - delta)
	var tempo := 9.0
	s_schiff.rotation = Vector3(sin(uhr * 1.1) * 0.011, 0, sin(uhr * 0.8) * 0.014)
	rad.rotation.z = sin(uhr * 0.6) * 0.7
	glocke.rotation.x = sin(uhr * 9.0) * 0.6 * minf(1.0, jubel) + sin(uhr * 1.3) * 0.06
	wimpel[0].rotation.y = 0.2 + sin(uhr * 3.0) * 0.25
	for e in delfine:
		var u := fposmod(uhr / 2.3 + float(e.o), 1.6)   # 0..1 in der Luft, danach unter Wasser
		var h := 2.3 + (2.0 if jubel > 0.0 else 0.0)
		var hoch := sin(PI * clampf(u, 0.0, 1.0)) * h - (0.9 if u <= 1.0 else 2.4)
		e.n.position = Vector3(e.x, hoch, float(e.z) + 3.0 - u * 6.0)
		e.n.rotation.x = cos(PI * clampf(u, 0.0, 1.0)) * 0.85
		e.n.rotation.z = (uhr * 7.0 if jubel > 0.0 else 0.0)
		var nass: bool = hoch < 0.0
		if nass != bool(e.nass):
			e.nass = nass
			main.chips(SEE + Vector3(e.x, 0.2, e.n.position.z), Color(0.85, 0.95, 1.0), 7)
			if nass and randf() < 0.35:
				main.play_sfx("platsch", SEE + e.n.position, -9.0, randf_range(1.1, 1.4))
	for b in berge:
		b.z = float(b.z) + tempo * delta
		if float(b.z) > 70.0:
			b.z = float(b.z) - 190.0
		b.n.position = Vector3(b.x, sin(uhr * 0.7 + float(b.x)) * 0.15, b.z)
		if b.p:
			ort.winken(b.p, uhr, SEE + Vector3(0, 0, 0))
	for k in wellen.multimesh.instance_count:
		var z := fposmod(k * 37.7 + uhr * tempo, 160.0) - 100.0
		var x := (4.6 + fposmod(k * 13.3, 52.0)) * (1.0 if k % 2 == 0 else -1.0)
		var gr := 0.75 + 0.5 * sin(k * 2.1)
		wellen.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(2.4 * gr + 0.8, 0.3 + 0.16 * sin(uhr * 1.6 + k), 0.42)), Vector3(x, -0.12, z)))
	kueste.position.z = lerpf(-240.0, -58.0, smoothstep(0.0, 1.0, clampf(t / float(fahrt.dauer), 0.0, 1.0)))
	if main.local_player.global_position.y < SEE.y - 0.5:   # über Bord geht nicht, aber sicher ist sicher
		main.local_player.global_position = SEE + Vector3(0, DECK + 0.3, 1.0)
	if t >= float(fahrt.dauer) and not fahrt.ende:
		fahrt.ende = true
		var hin: bool = fahrt.hin
		main._fade(func():
			fahrt = {}
			see.queue_free()
			see = null
			_ankunft(hin))


## Neue Runde mitten auf dem Meer: main.new_season stellt alle ins Camp, da darf die Fahrt später niemanden mehr abholen
func abbruch() -> void:
	if see and not fahrt.get("ende", true):
		fahrt = {}
		see.queue_free()
		see = null


func _ankunft(hin: bool) -> void:
	var lp = main.local_player
	if hin:
		ort.errichten()
		lp.global_position = ort.LANDUNG + Vector3(randf_range(-0.8, 0.8), 0.5, randf_range(-1.5, 1.5))
		lp.yaw = 0.0
		req_da.rpc_id(1)
	else:
		main.build_all_near(WERFT)
		lp.global_position = WERFT + Vector3(randf_range(-2, 2), 0.5, 8.0)
		lp.yaw = 0.0
	lp.velocity = Vector3.ZERO
	takt = 0.0


@rpc("any_peer", "call_local", "reliable")
func req_da() -> void:
	if not multiplayer.is_server() or int(st("da")) == 1 or not main._sender() in auf_reise:
		return
	daten().da = 1
	sync()
	main._send_team(0, "WINTERINSEL ENTDECKT! +%s Geld" % main.fmt(geld(60.0)))
	entdeckt.rpc()


@rpc("authority", "call_local", "reliable")
func entdeckt() -> void:
	if not headless:
		main.show_banner(tr("DIE WINTERINSEL"), tr("Hier wohnen Pinguine und ein alter Freund von Opa."))
		main.play_fanfare()


# ================================================================ Wasser (main._insel_tick fragt)

## true = hier regelt die Insel das Wasser selbst (Überfahrt, Tauchen, Winterinsel), der Fischer bleibt daheim
func eigenes_wasser(p: Vector3) -> bool:
	return not fahrt.is_empty() or ort.hier(p)


# ================================================================ [E]

func target(_pos: Vector3) -> Array:
	if headless and not main.in_game or main.local_player == null:
		return []
	if not fahrt.is_empty():
		if see:
			if d.schaut(SEE + Vector3(0, 2.6, 3.0), 2.6, 0.8):
				return ["c3", self, "schnell"]
			if d.schaut(SEE + Vector3(-1.1, 2.6, -4.0), 2.8, 0.8):
				return ["c3", self, "glocke"]
		return []
	if werft:
		var t := _werft_ziel()
		if t != "":
			return ["c3", self, t]
	if runde.chor.ziel():
		return ["c3", self, "runden"]
	return ort.ziel()


func _werft_ziel() -> String:
	if int(st("teil")) >= 2 and d.schaut(werft.to_global(Vector3(5.2, 0.9, -0.6)), 2.8, 0.86):
		return "malen"
	if d.schaut(werft.to_global(Vector3(5.6, 1.6, 3.0)), 4.0, 0.8) or d.schaut(werft.to_global(Vector3(2.4, 1.8, 0)), 7.0, 0.55):
		if schiff_fertig():
			return "los"
		return "schlag" if int(st("holz")) >= int(TEILE[int(st("teil"))][1]) else "holz"
	return ""


func prompt(t: Array) -> String:
	match str(t[2]):
		"schnell":
			return "[E] Volle Segel (schneller ankommen)"
		"glocke":
			return "[E] Glocke läuten"
		"malen":
			return "[E] Farbe und Bugfigur aussuchen"
		"los":
			return "[E] Alle an Bord! Zur Winterinsel fahren"
		"schlag":
			return "[E] Hämmern! (%d von %d)" % [int(st("schlag")), SCHLAEGE]
		"holz":
			return "[E] Holz fürs Schiff geben (%d von %d)" % [int(st("holz")), int(TEILE[int(st("teil"))][1])]
	return "[E] Eure Runden ansehen" if str(t[2]) == "runden" else ort.satz(t)


func use(t: Array) -> void:
	match str(t[2]):
		"schnell", "glocke":
			req_deck.rpc_id(1, str(t[2]))
		"malen":
			main.open_overlay("ins_schiff")
		"los":
			req_los.rpc_id(1, true)
		"schlag":
			main.local_player.cheer()
			req_schlag.rpc_id(1)
		"holz":
			req_holz.rpc_id(1)
		"runden":
			runde.chor.req_singen.rpc_id(1)
			main.open_overlay("ins_runden")
		_:
			ort.nutzen(t)


# ================================================================ Fenster (main fragt: overlay_kind beginnt mit "ins_")

func fenster(kind: String, body: Node) -> void:
	var g: Node = main.guistil
	if kind == "ins_runden":  # Update 181
		runde.chor.fenster(body)
		return
	if kind == "ins_fiete":
		ort.fenster(body)
		return
	main.overlay_title.text = "EUER SCHIFF"
	g.leiste(body, "Farbe")
	var r: GridContainer = g.raster(body, 3)
	for i in FARBEN.size():
		var b: Button = g.knopf(r, FARBEN[i][0], true, func(): _waehle("farbe", i))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 46
		var sb := StyleBoxFlat.new()
		sb.bg_color = FARBEN[i][1]
		sb.set_corner_radius_all(12)
		sb.set_content_margin_all(12)
		sb.border_color = Color(1, 0.95, 0.7) if i == int(st("farbe")) else Color(0.2, 0.1, 0.05)
		sb.set_border_width_all(5 if i == int(st("farbe")) else 2)
		for z in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(z, sb)
		b.add_theme_color_override("font_color", Color.BLACK if FARBEN[i][1].get_luminance() > 0.45 else Color.WHITE)
	g.leiste(body, "Figur vorne am Bug")
	var r2: GridContainer = g.raster(body)
	for i in FIGUREN.size():
		var kn: Button = g.knopf(r2, ("✓ " if i == int(st("bug")) else "") + tr(FIGUREN[i]), true, func(): _waehle("bug", i))
		kn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var w: Dictionary = st("wer", {})
	if not w.is_empty():
		var z := []
		for n in w:
			z.append("%s: %d" % [g.roh(str(n)), int(w[n])])
		g.kachel(body, "w_schiff", g.GOLD, "Das haben alle mitgebaut", "  ·  ".join(z), [])


func _waehle(was: String, i: int) -> void:
	req_aussehen.rpc_id(1, was, i)
	main.play_sfx("spritz", null, -4.0)
	takt = 0.15
	await get_tree().create_timer(0.15).timeout
	if main.overlay_kind == "ins_schiff":
		main._fill_overlay()


# ================================================================ Ziel-Karte

## Dictionary für zielkarte.gd: {icon, titel, text, pos, ort} oder {}
func zielkarte() -> Dictionary:
	if main.local_player == null:
		return {}
	if not fahrt.is_empty():
		return {"icon": "w_schiff", "titel": "Ihr seid auf See", "text": "Läute die Glocke oder dreh am Steuerrad.", "pos": Vector3.INF, "ort": ""}
	if ort.hier(main.local_player.global_position):
		return ort.zielkarte()
	if main.won and not schiff_fertig():
		var i := int(st("teil"))
		if int(st("holz")) >= int(TEILE[i][1]):
			return {"icon": "w_schiff", "titel": "Hämmert am Schiff", "text": tr("Das Holz ist da. Drückt [E] am Schiff: %s." % tr(TEILE[i][0])), "pos": WERFT + Vector3(0, 0, 6), "ort": "Werft"}
		return {"icon": "w_schiff", "titel": "Baut euer Schiff", "text": tr("Nächstes Teil: %s. Bringt %d Stämme." % [tr(TEILE[i][0]), int(TEILE[i][1]) - int(st("holz"))]), "pos": WERFT + Vector3(0, 0, 6), "ort": "Werft"}
	if main.won and int(st("da")) == 0:
		return {"icon": "w_schiff", "titel": "Fahrt zur Winterinsel", "text": "Euer Schiff ist fertig. Steigt ein!", "pos": WERFT + Vector3(0, 0, 6), "ort": "Werft"}
	return {}


# ================================================================ Prüfen

func selbsttest() -> Array:
	var f := []
	main.prog["insel"] = {}
	main.prog["inseln"] = true
	var lp = main.local_player
	var ort_alt: Vector3 = lp.global_position
	var geld_alt: float = main.money
	var lager_alt: int = main.wood_store
	lp.global_position = WERFT + Vector3(0, 0.5, 6)
	for n in TEILE.size():
		main.wood_store = 500
		req_holz()
		if int(st("holz")) != int(TEILE[n][1]):
			f.append("insel holz %d" % n)
		for k in SCHLAEGE:
			schlag_ms = {}
			req_schlag()
	if not schiff_fertig():
		f.append("insel schiff %s" % [daten()])
	req_aussehen("farbe", 3)
	req_aussehen("bug", 99)
	if int(st("farbe")) != 3 or int(st("bug")) != 0:
		f.append("insel aussehen")
	req_los(true)
	if headless and (not ort.hier(lp.global_position) or int(st("da")) != 1):
		f.append("insel ankunft %s" % lp.global_position)
	lp.global_position = ort.LANDUNG + Vector3(0, 0.5, 0)
	f.append_array(ort.selbsttest())
	f.append_array(wrack.selbsttest())
	f.append_array(runde.selbsttest())
	f.append_array(preload("res://umzug.gd").selbsttest())
	lp.global_position = ort_alt
	lp.velocity = Vector3.ZERO
	main.money = geld_alt
	main.wood_store = lager_alt
	fahrt = {}
	for i in main.t_pos.size():
		if main.t_state[i] == 0 and main.t_pos[i].distance_to(Vector2(WERFT.x, WERFT.z)) < WERFT_R - 1.0:
			f.append("insel baum in der werft")
			break
	print("INSEL Fehler: ", f)
	return f


## --winter: Kontrollbilder
func posen() -> void:
	main.prog["inseln"] = true
	main.unlocked_zone = main.MAX_ZONE
	var da := daten()
	da.farbe = 0
	var sp: Array = main.shot_posen
	for n in [1, 2, 5]:
		sp.append(["winter_werft%d" % n, func():
			main.prog["inseln"] = true
			main.day_time = 0.5
			main.open_overlay("")
			da.teil = n
			da.holz = 12
			main._pose(WERFT + Vector3(-5, 0.5, 11.5), WERFT + Vector3(0, 3, 0), 0.08)
			await get_tree().create_timer(1.5).timeout])
	sp.append(["winter_see", _pose_see.bind(Vector3(0.6, DECK + 0.1, 2.2), 0.25, 9.0)])
	sp.append(["winter_see2", _pose_see.bind(Vector3(1.6, DECK + 0.1, -3.0), -1.2, 9.0)])
	sp.append(["winter_see3", _pose_see.bind(Vector3(-0.5, DECK + 0.1, 1.5), 0.0, 32.0)])
	ort.posen(sp)
	wrack.posen(sp)
	runde.posen(sp)


func _ende_see() -> void:
	fahrt = {}
	if see:
		see.queue_free()
		see = null


func _pose_see(p: Vector3, yaw: float, t: float) -> void:
	daten().teil = 5
	main.open_overlay("")
	if see == null:
		fahrt = {"t": 0.0, "dauer": DAUER, "hin": true, "ende": false}
		_see_bauen(true)
	fahrt.t = t
	fahrt.dauer = DAUER
	main._pose(SEE + p, SEE + p + Vector3(-sin(yaw), 0, -cos(yaw)), 0.02)
	await get_tree().create_timer(1.0).timeout
	fahrt.t = t
	if t > 30.0:
		fahrt.dauer = 9999.0
		await get_tree().process_frame
		kueste.position.z = -62.0
		fahrt.t = 9000.0
