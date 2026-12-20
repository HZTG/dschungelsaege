extends Node
## Update 95 "Stationen-Umbau" (Adrian 18:14: "die ganzen stationen soll man alle einzeln verbessern",
## die Erfinder-Werkstatt als Sammelstelle gefiel ihm nicht; Prinzip wie im Pyramiden-Spiel: hinschauen, Infos am Ding).
## Jede Station hat ein Upgrade-Brett daneben: oben das Stufen-Schild (Station ausbauen mit Holz + Geld),
## darunter hängen die Upgrades dieser Station als Plaketten. Hinschauen zeigt eine kleine Holzkarte am Ding, [E] kauft.
## Die Station-Stufe begrenzt, wie weit die Upgrades dort gehen. Jede Stufe baut sichtbar etwas an (Laterne, Wimpel, Schuppen, Gold).
## Daten: prog.st_lvl {station: 1..5}. Modelle: art/stationen.py -> models/stationen.glb.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/stationen.glb"
const KAT_ST := ["schmiede", "rucksack", "muehle", "garage", "werkbank", "huette", "trophaeen"]  # Index = main.UPG_CATS
const MAX_STUFE := 5
const ST_ZONE := [0, 1, 2, 5, 9, 14]        # Zone, ab der Stufe i gebaut werden kann
const ST_HOLZ := [0, 0, 40, 120, 320, 800]  # Holz aus dem Lager für Stufe i
const BLICK := 0.965                        # wie genau man hinschauen muss (cos)
const REICH := 4.2

var bretter := {}      # station -> {node, schild: Label3D, plak: {key: {node, lbl}}, deko: Node3D}
var sig := ""
var acc := 0.0
var ziel: Array = []   # aktuell angeschaut: ["st", "upg", key] / ["st", "ausbau", station]
var karte: PanelContainer
var karte_txt: RichTextLabel
var karte_icon: TextureRect
var scharf_k := ""     # teurer Kauf: zweites [E] innerhalb kurzer Zeit
var scharf_t := 0.0
var bau_t := {}        # station -> Geruest-Restzeit
var platz_t := 0.0     # Sekunden seit Spielstart; bei 0.1 s und 3 s wird geprüft
var platziert := 0     # nach dem Weltbau nochmal freie Seiten suchen (manche Deko entsteht erst nach den Brettern)


func stufe(st: String) -> int:
	return clampi(int(main.prog.get("st_lvl", {}).get(st, 1)), 1, MAX_STUFE)


func station_von(k: String) -> String:
	return KAT_ST[int(main.UPGRADES[k][0])] if main.UPGRADES.has(k) else ""


## Höchste Upgrade-Stufe, die die Station gerade erlaubt
func cap(k: String) -> int:
	var mx: int = int(main.UPGRADES[k][4])
	return mini(mx, ceili(float(mx) * float(stufe(station_von(k))) / float(MAX_STUFE)))


func upgs(st: String) -> Array:
	var out := []
	var i := KAT_ST.find(st)
	for k in main.UPGRADES:
		if int(main.UPGRADES[k][0]) == i:
			out.append(k)
	return out.slice(0, 5)


func ausbau_preis(st: String) -> float:
	var n := stufe(st) + 1
	return main.zone_price(ST_ZONE[n]) * 0.5 if n <= MAX_STUFE else 0.0


## "" = kann ausgebaut werden, sonst der Grund
func ausbau_lock(st: String) -> String:
	var n := stufe(st) + 1
	if n > MAX_STUFE:
		return "Höchste Stufe erreicht"
	if main.unlocked_zone < ST_ZONE[n]:
		return "Ab Zone %d" % ST_ZONE[n]
	return ""


## Alte Spielstände: Stationen starten so hoch, dass gekaufte Upgrades nicht über der Grenze liegen
func migrieren() -> void:
	if main.prog.has("st_lvl"):
		return
	var d := {}
	for st in KAT_ST:
		var lv := 1
		for k in upgs(st):
			var mx: int = int(main.UPGRADES[k][4])
			while lv < MAX_STUFE and main.u(k) > ceili(float(mx) * lv / float(MAX_STUFE)):
				lv += 1
		d[st] = lv
	main.prog["st_lvl"] = d


# ================================================================ Welt

const PLATZ := AABB(Vector3(-5.0, 0.1, -2.6), Vector3(7.7, 3.4, 3.5))  # Brett + Laterne + Wimpel + Schuppen + Platz davor zum Stehen


func bauen() -> void:
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for st in KAT_ST:
		if not main.station_nodes.has(st):
			continue
		var sn: Node3D = main.station_nodes[st]
		var n := Node3D.new()
		n.name = "UpgBrett"
		sn.add_child(n)
		_platz_waehlen(sn, n, alle)
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, "UpgBrett")
		n.add_child(mi)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(3.8, 2.8, 0.35)
		cs.shape = bs
		cs.position = Vector3(0, 1.4, 0)
		body.add_child(cs)
		n.add_child(body)
		var sch := Label3D.new()
		sch.font = main.font_bold
		sch.font_size = 40
		sch.pixel_size = 0.004
		sch.modulate = Color(0.25, 0.13, 0.05)
		sch.outline_size = 0
		sch.position = Vector3(0, 2.3, -0.19)
		sch.rotation.y = PI
		n.add_child(sch)
		var plak := {}
		var ks := upgs(st)
		for i in ks.size():
			var p := Node3D.new()
			p.position = Vector3(-(i - (ks.size() - 1) * 0.5) * 0.65, 1.62, -0.14)  # mittig, von links nach rechts
			n.add_child(p)
			var pm := MeshInstance3D.new()
			pm.mesh = main.glb_mesh(GLB, "Plakette")
			pm.rotation.y = PI
			p.add_child(pm)
			var ic := Sprite3D.new()
			ic.texture = main.icon_tex(main.UPGRADES[ks[i]][3])
			if ic.texture:
				ic.pixel_size = 0.44 / float(ic.texture.get_width())
			ic.position = Vector3(0, -0.3, -0.06)
			ic.rotation.y = PI
			ic.shaded = false
			p.add_child(ic)
			var l := Label3D.new()
			l.font = main.font_bold
			l.font_size = 30
			l.pixel_size = 0.004
			l.outline_size = 8
			l.position = Vector3(0, -0.66, -0.06)
			l.rotation.y = PI
			p.add_child(l)
			plak[ks[i]] = {"node": p, "lbl": l, "mi": pm}
		var deko := Node3D.new()
		n.add_child(deko)
		bretter[st] = {"node": n, "schild": sch, "plak": plak, "deko": deko}
	auffrischen()


## Adrian: nichts soll ineinander buggen. Das Brett kommt an die Seite der Station, wo nichts anderes steht.
func _platz_waehlen(sn: Node3D, n: Node3D, alle: Array) -> void:
	var box := _aabb(sn)
	var c := box.get_center()
	var kandidaten := []
	for abst in [1.6, 3.0, 4.5]:
		var seiten := [[Vector3(box.end.x + abst, 0, c.z), -PI / 2], [Vector3(box.position.x - abst, 0, c.z), PI / 2],
			[Vector3(c.x, 0, box.end.z + abst), PI], [Vector3(c.x, 0, box.position.z - abst), 0.0]]
		for sd in seiten:
			for schub in [0.0, 3.0, -3.0]:
				var b: Basis = Basis(Vector3.UP, sd[1])
				kandidaten.append([sd[0] + b * Vector3(schub, 0, 0), sd[1]])
	var best := 9999
	var wahl: Array = kandidaten[0]
	for k in kandidaten:
		n.position = k[0]
		n.rotation.y = k[1]
		var treffer := _treffer(n, alle).size()
		if treffer < best:
			best = treffer
			wahl = k
		if treffer == 0:
			break
	n.position = wahl[0]
	n.rotation.y = wahl[1]


func neu_platzieren() -> void:
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for st in bretter:
		_platz_waehlen(main.station_nodes[st], bretter[st].node, alle)


## Was steckt im Platz des Bretts? Feste Körper (Häuser, Hecken, Podeste) genau über die Physik,
## kleine Deko ohne Kollision über ihre Box.
func _treffer(n: Node3D, alle: Array, platz := PLATZ) -> Array:
	var out := []
	var welt: AABB = n.global_transform * platz
	for mi in alle:
		if not is_instance_valid(mi) or not mi.is_visible_in_tree() or mi.mesh == null or n.is_ancestor_of(mi):
			continue
		if mi.global_position.distance_to(n.global_position) > 30.0:
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		if b.size.y < 0.15 or b.size.length() > 8.0:  # Boden, Wege; Grosses prueft die Physik
			continue
		if b.intersects(welt):
			out.append(mi)
	var space: PhysicsDirectSpaceState3D = n.get_world_3d().direct_space_state if n.is_inside_tree() else null
	if space == null:
		return out
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(platz.size.x, platz.size.y - 0.3, platz.size.z)
	q.shape = bs
	q.transform = n.global_transform * Transform3D(Basis(), platz.get_center() + Vector3(0, 0.15, 0))
	var eigen := []
	for c in n.find_children("*", "CollisionObject3D", true, false):
		eigen.append(c.get_rid())
	q.exclude = eigen
	for h in space.intersect_shape(q, 16):
		var co = h.get("collider")
		if co and not (co is CharacterBody3D) and not out.has(co):
			out.append(co)
	return out


func _aabb(sn: Node3D) -> AABB:
	var box := AABB(Vector3(-2, 0, -2), Vector3(4, 3, 4))
	var first := true
	for mi in sn.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.mesh == null:
			continue
		var t: Transform3D = sn.global_transform.affine_inverse() * mi.global_transform
		var b: AABB = t * mi.get_aabb()
		if b.size.length() > 40.0:  # Boden-Platten und Ähnliches nicht mitzählen
			continue
		box = b if first else box.merge(b)
		first = false
	return box


func auffrischen() -> void:
	for st in bretter:
		var b: Dictionary = bretter[st]
		var lv := stufe(st)
		b.schild.text = "%s\n%s" % [str(main.BUILDINGS[st].name).to_upper(), "★".repeat(lv) + "☆".repeat(MAX_STUFE - lv)]
		for k in b.plak:
			var lbl: Label3D = b.plak[k].lbl
			var lock: String = main.upg_lock(k)
			lbl.text = "%d/%d" % [main.u(k), cap(k)]
			if lock == "MAX":
				lbl.modulate = Color(1, 0.85, 0.3)
			elif lock == "" and main.money >= main.upg_price(k):
				lbl.modulate = Color(0.6, 1, 0.5)
			else:
				lbl.modulate = Color(0.9, 0.9, 0.85)
			(b.plak[k].mi as MeshInstance3D).transparency = 0.45 if lock.begins_with("Ab Zone") else 0.0
		_deko(st, lv)


## Sichtbarer Ausbau: jede Stufe bringt ein Teil dazu
func _deko(st: String, lv: int) -> void:
	var deko: Node3D = bretter[st].deko
	if int(deko.get_meta("lv", 0)) == lv:
		return
	deko.set_meta("lv", lv)
	for c in deko.get_children():
		c.queue_free()
	var teile := [["StLaterne", 2, Vector3(2.3, 0, -0.2), 0.0], ["StWimpel", 3, Vector3(-2.3, 0, 0.1), 0.0],
		["StAnbau", 4, Vector3(-4.0, 0, -0.1), PI / 2], ["StGold", 5, Vector3(0, 2.95, -0.2), PI]]
	for t in teile:
		if lv < int(t[1]):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, t[0])
		mi.position = t[2]
		mi.rotation.y = t[3]
		deko.add_child(mi)
		if t[0] == "StLaterne" and not headless:
			var li := OmniLight3D.new()
			li.light_color = Color(1, 0.75, 0.4)
			li.omni_range = 5.0
			li.light_energy = 0.9
			li.position = t[2] + Vector3(0, 1.7, -0.42)
			deko.add_child(li)


func _process(delta: float) -> void:
	if main == null or not main.in_game or bretter.is_empty():
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 0.1) or (platziert == 1 and platz_t > 3.0):
		platziert += 1
		neu_platzieren()
	scharf_t -= delta
	acc -= delta
	if acc <= 0.0:
		acc = 0.4
		var s := str(main.prog.get("st_lvl", {})) + str(main.prog.get("upg", {})) + str(main.unlocked_zone) + str(int(log(maxf(main.money, 1.0)) * 4.0))
		if s != sig:
			sig = s
			auffrischen()
	for st in bau_t.keys():
		bau_t[st] -= delta
		if bau_t[st] <= 0.0:
			var g = bretter[st].node.get_node_or_null("Geruest")
			if g:
				g.queue_free()
			bau_t.erase(st)
	_karte_zeigen()


# ================================================================ Hinschauen + Karte am Ding

func _cam() -> Camera3D:
	var lp = main.local_player
	return lp.cam if lp and is_instance_valid(lp) and lp.cam else null


func target(pos: Vector3) -> Array:
	var cam := _cam()
	if cam == null or main.overlay_kind != "" or main.build_mode:
		ziel = []
		return []
	var co: Vector3 = cam.global_position
	var fw: Vector3 = -cam.global_transform.basis.z
	var best := BLICK
	var t: Array = []
	for st in bretter:
		var n: Node3D = bretter[st].node
		if main._flat(pos).distance_to(main._flat(n.global_position)) > REICH + 4.0:
			continue
		var punkte := [[n.global_transform * Vector3(0, 2.3, -0.2), ["st", "ausbau", st]]]
		for k in bretter[st].plak:
			punkte.append([(bretter[st].plak[k].node as Node3D).global_transform * Vector3(0, -0.3, 0), ["st", "upg", k]])
		for pk in punkte:
			if main._flat(pos).distance_to(main._flat(pk[0])) > REICH:
				continue
			var d := fw.dot((pk[0] - co).normalized())
			if d > best:
				best = d
				t = pk[1]
	ziel = t
	return t


func prompt(t: Array) -> String:
	if str(t[1]) == "upg":
		var k: String = t[2]
		var lock: String = main.upg_lock(k)
		if lock != "":
			return ""  # die Karte am Brett sagt schon, warum
		if scharf_k == k and scharf_t > 0.0:
			return "[E] Nochmal drücken: wirklich kaufen"
		return "[E] Kaufen"
	var st: String = t[2]
	var why := ausbau_lock(st)
	if why != "":
		return ""
	return "[E] Ausbauen"


func use(t: Array) -> void:
	if str(t[1]) != "upg":
		req_ausbau.rpc_id(1, str(t[2]))
		return
	var k: String = t[2]
	if main.upg_lock(k) != "":
		main.play_sfx("klack", null, -10.0, 0.7)
		return
	var p: float = main.upg_price(k)
	if p > 1000.0 and p >= main.money * 0.5 and not (scharf_k == k and scharf_t > 0.0):
		scharf_k = k  # teuer: erst nach dem zweiten [E]
		scharf_t = 2.5
		main.play_sfx("klack", null, -8.0, 1.2)
		return
	scharf_k = ""
	main.req_upg.rpc_id(1, k)
	_plakette_wackeln(k)


func _plakette_wackeln(k: String) -> void:
	for st in bretter:
		if bretter[st].plak.has(k):
			var p: Node3D = bretter[st].plak[k].node
			var tw := p.create_tween()
			tw.tween_property(p, "rotation:z", 0.35, 0.08)
			tw.tween_property(p, "rotation:z", -0.25, 0.12)
			tw.tween_property(p, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _karte_bauen() -> void:
	if headless or main.ui_root == null or not main.ui_root.is_inside_tree():
		return
	karte = PanelContainer.new()
	karte.add_theme_stylebox_override("panel", main.ui_sb("card", Vector4(30, 30, 30, 30), Vector4(16, 14, 16, 12)))
	karte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	karte.visible = false
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	karte.add_child(h)
	karte_icon = TextureRect.new()
	karte_icon.custom_minimum_size = Vector2(56, 56)
	karte_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	karte_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	karte_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(karte_icon)
	karte_txt = RichTextLabel.new()
	karte_txt.bbcode_enabled = true
	karte_txt.fit_content = true
	karte_txt.scroll_active = false
	karte_txt.custom_minimum_size = Vector2(270, 0)
	karte_txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	karte_txt.add_theme_color_override("default_color", Color(0.22, 0.13, 0.06))
	karte_txt.add_theme_font_size_override("normal_font_size", 16)
	karte_txt.add_theme_font_size_override("bold_font_size", 20)
	h.add_child(karte_txt)
	main.ui_root.add_child(karte)


## Pyramiden-Prinzip: die Infos stehen neben dem Ding, das man anschaut
func _karte_zeigen() -> void:
	if karte == null:
		_karte_bauen()  # erst wenn die Oberfläche steht (das Brett wird vorher gebaut)
		if karte == null:
			return
	var cam := _cam()
	var t: Array = ziel if main.overlay_kind == "" else []
	if cam == null or t.is_empty() or main.local_player == null:
		karte.visible = false
		return
	var wp: Vector3
	if str(t[1]) == "upg":
		var k: String = t[2]
		var st := station_von(k)
		wp = (bretter[st].node as Node3D).global_transform * Vector3(2.05, 1.5, 0)  # links neben das Brett, deckt keine Plakette zu
		var d: Array = main.UPGRADES[k]
		var lock: String = main.upg_lock(k)
		karte_icon.texture = main.icon_tex(d[3])
		var s := "[b]%s[/b]\n%s\nStufe [b]%d[/b] von %d" % [d[1], d[2], main.u(k), int(d[4])]
		if cap(k) < int(d[4]):
			s += "\n[color=#6b4a1e]Diese Station erlaubt bis %d. Bau sie aus für mehr.[/color]" % cap(k)
		if lock == "MAX":
			s += "\n[color=#2f7a1f][b]Fertig![/b][/color]"
		elif lock != "":
			s += "\n[color=#9a3b1e]%s[/color]" % lock
		else:
			var p: float = main.upg_price(k)
			s += "\n[b][color=%s]%s Geld[/color][/b]" % ["#2f7a1f" if main.money >= p else "#9a3b1e", main.fmt(p)]
		karte_txt.text = s
	else:
		var st: String = t[2]
		wp = (bretter[st].node as Node3D).global_transform * Vector3(2.05, 2.0, 0)
		karte_icon.texture = main.icon_tex("st_" + st)
		var lv := stufe(st)
		var s := "[b]%s[/b]  %s\n" % [main.BUILDINGS[st].name, "★".repeat(lv) + "☆".repeat(MAX_STUFE - lv)]
		var why := ausbau_lock(st)
		if lv >= MAX_STUFE:
			s += "[color=#2f7a1f][b]Voll ausgebaut![/b][/color]"
		else:
			s += "Nächste Stufe: die Upgrades hier gehen weiter.\n"
			var h: int = ST_HOLZ[lv + 1]
			var p := ausbau_preis(st)
			s += "[b][color=%s]%d Holz[/color][/b] aus dem Lager  +  [b][color=%s]%s Geld[/color][/b]" % [
				"#2f7a1f" if main.wood_store >= h else "#9a3b1e", h, "#2f7a1f" if main.money >= p else "#9a3b1e", main.fmt(p)]
			if why != "":
				s += "\n[color=#9a3b1e]%s[/color]" % why
		karte_txt.text = s
	if cam.is_position_behind(wp):
		karte.visible = false
		return
	var sp: Vector2 = cam.unproject_position(wp) / main.get_window().content_scale_factor
	karte.visible = true
	karte.reset_size()
	karte.position = (sp - Vector2(karte.size.x + 30.0, karte.size.y * 0.5)).clamp(Vector2(8, 60), main.ui_root.size - karte.size - Vector2(8, 120))


# ================================================================ Host: Station ausbauen

@rpc("any_peer", "call_local", "reliable")
func req_ausbau(st: String) -> void:
	if not multiplayer.is_server() or not KAT_ST.has(st):
		return
	var s: int = main._sender()
	var why := ausbau_lock(st)
	if why != "":
		main._tell(s, why)
		return
	var n := stufe(st) + 1
	var h: int = ST_HOLZ[n]
	var p := ausbau_preis(st)
	if main.wood_store < h:
		main._tell(s, "Zu wenig Holz im Lager: %d gebraucht, %d da." % [h, main.wood_store])
		return
	if main.money < p:
		main._tell(s, "Zu wenig Geld: %s gebraucht." % main.fmt(p))
		return
	main.wood_store -= h
	main.money -= p
	migrieren()
	main.prog.st_lvl[st] = n
	main._fill_racks()
	ausbau_fx.rpc(st, n)
	main._send_team(0, "%s hat %s auf Stufe %d ausgebaut!" % [main._pname(s), main.BUILDINGS[st].name, n])


@rpc("authority", "call_local", "reliable")
func ausbau_fx(st: String, n: int) -> void:
	if not main.prog.has("st_lvl"):
		main.prog["st_lvl"] = {}
	main.prog.st_lvl[st] = n
	sig = ""
	if not bretter.has(st) or headless:
		return
	var b: Node3D = bretter[st].node
	var g := MeshInstance3D.new()
	g.name = "Geruest"
	g.mesh = main.glb_mesh(GLB, "Geruest")
	g.position = Vector3(0, 0, 0.9)
	b.add_child(g)
	bau_t[st] = 2.6
	var pos: Vector3 = b.global_transform * Vector3(0, 1.6, -0.4)
	for i in 6:  # Hämmern, Späne, dann Fanfare
		get_tree().create_timer(0.3 * i).timeout.connect(func():
			main.play_sfx("chop", pos, -4.0, randf_range(1.3, 1.6))
			main.chips(pos + Vector3(randf_range(-1, 1), randf_range(0, 1), 0), Color(0.75, 0.55, 0.3), 8))
	get_tree().create_timer(2.0).timeout.connect(func():
		main.play_sfx("fanfare", pos, -4.0, 1.0)
		main.confetti_at(pos + Vector3(0, 1.2, 0))
		main.float_text(pos + Vector3(0, 1.8, 0), "%s  %s" % [main.BUILDINGS[st].name, "★".repeat(n)], Color(1, 0.85, 0.3), 80))


## Prüf-Hilfe (--u95check): welche fremden Modelle stecken im Brett oder seinen Ausbau-Teilen? (Adrian: nichts soll ineinander buggen)
func pruef() -> Array:
	var out := []
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for st in bretter:
		for mi in _treffer(bretter[st].node, alle):
			out.append("%s <- %s %s" % [st, str(mi.get_path()).right(60), str(mi.global_transform * mi.get_aabb())])
	return out
