extends Node
## Update 103 "Werkbank neu" (Adrian 19:53: "die werkbank bischen anders gefällt mir noch nicht ... darf schon gui haben
## aber so die richtung" = Pyramiden-Prinzip: hinschauen, Karte in der Welt, [E]). Modell: art/werkbank2.py.
## - Auf der Bank stehen die Bastel-Stücke (Spaltkeil, Rinden-Sandalen, Affen-Scheuche). Hinschauen zeigt die Karte,
##   [E] werkelt mit den Händen (Hammer, Späne) und baut das Stück aus Holz aus dem Lager.
## - Große Werkbank-Projekte: Werkzeugwand -> Schnitzbank -> Holz-Kran. Jedes hat 4 Bauschritte, das nächste Teil steht
##   halb durchsichtig da. Fertig = dauerhafter Team-Bonus. Daten: main.prog.wb_proj [Schritte je Projekt].
## - Das Schild an der Rückwand baut die Basis aus (früher nur im Fenster).
## C-Liste Handwerk 2: hintere Reihe der Bank mit Schnitzmesser, Holzschuhen, Kiepe und Hocker (Wirkung: WIRKUNG).
## Basteln in Ich-Sicht: [E] am Stück öffnet die Hand-Szene (craft3d.gd, Stil "schnitzen"): das Stück steht auf der
## Bank und wächst mit jedem Hammerschlag, Späne fliegen, dann hebst du es hoch. Ohne Hand-Szene (Handy, aus) wie früher.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/werkbank2.glb"
const STUECKE := {"keil": ["WbKeil", Vector3(-0.47, 1.08, -0.15)], "sandale": ["WbSandale", Vector3(-0.08, 1.08, -0.2)],
	"scheuche": ["WbScheuche", Vector3(0.5, 1.08, -0.1)],
	"messer": ["WbMesser", Vector3(-1.3, 1.08, 0.25)], "klompen": ["WbKlompen", Vector3(-0.75, 1.08, 0.25)],
	"kiepe": ["WbKiepe", Vector3(0.55, 1.08, 0.22)], "hocker": ["WbHocker", Vector3(1.3, 1.08, 0.2)]}
const WIRKUNG := {"messer": ["scharf", 240.0], "klompen": ["speed", 240.0], "kiepe": ["pilz", 180.0], "hocker": ["nickerchen", 360.0]}  # Buff, Sekunden (main.req_item)
const EGO_T := 3.0     # so lange dauert die Hand-Szene, dann ist das Stück fertig
const PROJ := [
	{"name": "Werkzeugwand", "holz": 25, "bonus": "+5 % Hack-Schaden für alle", "zone": 1},
	{"name": "Schnitzbank", "holz": 60, "bonus": "Werkbank-Sachen wirken doppelt so lange", "zone": 2},
	{"name": "Holz-Kran", "holz": 150, "bonus": "+5 % Holzpreis für alle", "zone": 3},
]
const TEILE := 4
const BLICK := 0.975
const REICH := 5.0

var st: Node3D
var stuecke := {}      # key -> MeshInstance3D
var teile: Array = []  # [projekt][teil] -> MeshInstance3D
var schild: Node3D
var ziel: Array = []
var werk_t := 0.0
var werk_was: Array = []
var sig := ""
var start_ms := 0


func schritte(p: int) -> int:
	var w: Array = main.prog.get("wb_proj", [])
	return int(w[p]) if p < w.size() else 0


func fertig(p: int) -> bool:
	return schritte(p) >= TEILE


func aktuell() -> int:
	for p in PROJ.size():
		if not fertig(p):
			return p
	return -1


## Boni für main: tool_dmg, sell_mult, Dauer der Werkbank-Sachen
func dmg_mult() -> float:
	return 1.05 if fertig(0) else 1.0


func dauer_mult() -> float:
	return 2.0 if fertig(1) else 1.0


func preis_mult() -> float:
	return 1.05 if fertig(2) else 1.0


func bauen() -> void:
	start_ms = Time.get_ticks_msec()
	st = main.station_nodes.get("werkbank")
	if st == null:
		return
	main._dress(st, "WbTisch", [], GLB)
	var wand := MeshInstance3D.new()
	wand.mesh = main.glb_mesh(GLB, "WbWand")
	st.add_child(wand)
	for k in STUECKE:
		var m := MeshInstance3D.new()
		m.mesh = main.glb_mesh(GLB, STUECKE[k][0])
		m.position = STUECKE[k][1]
		m.rotation.y = randf_range(-0.3, 0.3)
		st.add_child(m)
		stuecke[k] = m
	for p in PROJ.size():
		var reihe := []
		for i in TEILE:
			var m := MeshInstance3D.new()
			m.mesh = main.glb_mesh(GLB, "WbP%d_%d" % [p, i])
			st.add_child(m)  # erst sichtbar: Deko der Station (stationen.gd) weicht allen späteren Teilen aus
			reihe.append(m)
		teile.append(reihe)
	schild = Node3D.new()  # Basis-Schild oben an der Rückwand (Teil von WbWand), Anker für Blick und Karte
	schild.position = Vector3(1.25, 2.6, 0.62)
	st.add_child(schild)
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = "CAMP"
	l.font_size = 40
	l.pixel_size = 0.006
	l.modulate = Color(0.3, 0.16, 0.06)
	l.outline_size = 0
	l.position = Vector3(0, 0.05, -0.0)
	l.rotation.y = PI
	schild.add_child(l)


func auffrischen() -> void:
	var akt := aktuell()
	for p in teile.size():
		for i in TEILE:
			var m: MeshInstance3D = teile[p][i]
			var da: bool = i < schritte(p)
			var geist: bool = p == akt and i == schritte(p) and main.unlocked_zone >= int(PROJ[p].zone)
			m.visible = da or geist
			m.transparency = 0.0 if da else 0.65


func _process(delta: float) -> void:
	if st == null or not main.in_game:
		return
	if Time.get_ticks_msec() < 4000 + start_ms:
		return
	var s := str(main.prog.get("wb_proj", [])) + str(main.unlocked_zone)
	if s != sig:
		var alt := sig
		sig = s
		auffrischen()
		if alt != "" and not headless:
			_fertig_fx()
	if werk_t > 0.0:
		werk_t -= delta
		var lp = main.local_player
		if lp and lp.hammer_t <= 0.0:
			lp.hammer_t = 0.35
			main.play_sfx("klack", st.global_position, -6.0, randf_range(0.8, 1.1))
			main.chips(st.global_transform * Vector3(0, 1.2, -0.3), Color(0.85, 0.68, 0.42), 5)
		if werk_t <= 0.0:
			_werk_fertig()
	if headless:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for p in teile.size():  # das nächste Teil schimmert
		for m in teile[p]:
			if m.visible and m.transparency > 0.0:
				m.transparency = 0.55 + 0.15 * sin(t * 3.0)
	_karte()


func _fertig_fx() -> void:
	var p := st.global_transform * Vector3(0, 2.2, 0)
	main.play_sfx("pop", p, -2.0, 0.9)
	main.chips(p, Color(0.85, 0.68, 0.42), 16)


# ================================================================ Hinschauen + [E]

func _anker() -> Dictionary:
	var a := {}
	for k in stuecke:
		a["stueck:" + k] = (stuecke[k] as Node3D).global_transform * Vector3(0, 0.12, 0)
	var akt := aktuell()
	if akt >= 0 and main.unlocked_zone >= int(PROJ[akt].zone):
		var m: MeshInstance3D = teile[akt][schritte(akt)]
		a["projekt"] = m.global_transform * m.get_aabb().get_center()
	a["basis"] = schild.global_position
	return a


func target(pos: Vector3) -> Array:
	var lp = main.local_player
	ziel = []
	if st == null or lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return []
	if main._flat(pos).distance_to(main._flat(st.global_position)) > REICH:
		return []
	var best := BLICK
	var a := _anker()
	for k in a:
		var d: float = main.interact.blick(a[k] as Vector3, self)
		if d > best:
			best = d
			ziel = ["wb", k]
	return ziel


func grund(t: Array) -> String:
	var k: String = t[1]
	if werk_t > 0.0:
		return "Wird gerade gebaut ..."
	if k.begins_with("stueck:"):
		return "%s: zu wenig Holz im Lager (%d/%d)" % [main.ITEMS[k.substr(7)].name, main.wood_store, int(main.CRAFTS[k.substr(7)])]
	if k == "projekt":
		var p := aktuell()
		return "Das große Projekt ist fertig" if p < 0 else "%s: zu wenig Holz im Lager (%d/%d)" % [PROJ[p].name, main.wood_store, int(PROJ[p].holz)]
	if main.base_level >= main.BASE_LEVELS.size():
		return "Das Camp ist schon ganz ausgebaut"
	var nb: Dictionary = main.BASE_LEVELS[main.base_level]
	if main.wood_store < int(nb.wood):
		return "Camp ausbauen: zu wenig Holz im Lager (%d/%d)" % [main.wood_store, int(nb.wood)]
	return "Camp ausbauen: zu wenig Geld (%s / %s)" % [main.fmt(main.money), main.fmt(float(nb.money) * main.geld_s())]


func prompt(t: Array) -> String:
	if werk_t > 0.0:
		return ""
	var k: String = t[1]
	if k.begins_with("stueck:"):
		var it := k.substr(7)
		return "[E] Bauen (%d Holz)" % int(main.CRAFTS[it]) if main.wood_store >= int(main.CRAFTS[it]) else ""
	if k == "projekt":
		var p := aktuell()
		return "[E] Weiterbauen (%d Holz)" % int(PROJ[p].holz) if p >= 0 and main.wood_store >= int(PROJ[p].holz) else ""
	if k == "basis" and main.base_level < main.BASE_LEVELS.size():
		var nb: Dictionary = main.BASE_LEVELS[main.base_level]
		return "[E] Camp ausbauen" if main.wood_store >= int(nb.wood) and main.money >= float(nb.money) * main.geld_s() else ""
	return ""


func use(t: Array) -> void:
	if werk_t > 0.0 or prompt(t) == "":
		main.play_sfx("klack", null, -10.0, 0.7)
		return
	var k: String = t[1]
	if k == "basis":
		main.req_buy.rpc_id(1, "basis")
		return
	werk_was = t.duplicate()
	werk_t = 1.1  # erst werkeln, dann ist es fertig
	if k.begins_with("stueck:") and _ego(k.substr(7)):
		werk_t = EGO_T


## Ich-Sicht-Basteln: Hände an der Bank, das Stück entsteht unter dem Hammer (craft3d.gd, Stil "schnitzen")
func _ego(it: String) -> bool:
	if headless or main.von_oben() or not main.cfg.get("hand_anim", true) or not STUECKE.has(it):
		return false
	var c = load("res://craft3d.gd").new()
	c.datei = GLB
	c.setup(main, STUECKE[it][0], "%s fertig!" % main.ITEMS[it].name, "schnitzen")
	main.ui_root.add_child(c)
	c.move_to_front()
	return true


func _werk_fertig() -> void:
	if werk_was.is_empty():
		return
	var k: String = werk_was[1]
	werk_was = []
	if k.begins_with("stueck:"):
		main.req_craft.rpc_id(1, k.substr(7))
		var m: Node3D = stuecke[k.substr(7)]
		var s0 := m.scale
		m.scale = s0 * 1.4
		m.create_tween().tween_property(m, "scale", s0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	elif k == "projekt":
		req_schritt.rpc_id(1)


## Host: ein Bauschritt am aktuellen Projekt
@rpc("any_peer", "call_local", "reliable")
func req_schritt() -> void:
	if not multiplayer.is_server():
		return
	var sender: int = main._sender()
	var p := aktuell()
	if p < 0 or main.unlocked_zone < int(PROJ[p].zone):
		return
	var h: int = int(PROJ[p].holz)
	if main.wood_store < h:
		main._tell(sender, "Zu wenig Holz im Lager (%d nötig)." % h)
		return
	main.wood_store -= h
	var w: Array = main.prog.get("wb_proj", [])
	while w.size() < PROJ.size():
		w.append(0)
	w[p] = int(w[p]) + 1
	main.prog.wb_proj = w
	main.sync_prog.rpc(main.prog)
	if int(w[p]) >= TEILE:
		main._send_team(0, "%s hat die %s fertig gebaut! %s" % [main._pname(sender), PROJ[p].name, PROJ[p].bonus])
		main.buy_fx.rpc("upg")
	else:
		main._send_team(0, "%s baut an der %s (%d/%d)" % [main._pname(sender), PROJ[p].name, int(w[p]), TEILE])


func _karte() -> void:
	var s = main.stationen
	if s == null or ziel.is_empty() or main.overlay_kind != "":
		return
	var k: String = ziel[1]
	var a := _anker()
	if not a.has(k):
		return
	var txt := ""
	var icon: Texture2D = main.icon_tex("st_werkbank")
	var holz := "Holz im Lager: [b]%d[/b]" % main.wood_store
	if k.begins_with("stueck:"):
		var it := k.substr(7)
		var d: Dictionary = main.ITEMS[it]
		var c: int = int(main.CRAFTS[it])
		txt = "[b]%s[/b]\n%s\n[b][color=%s]%d Holz[/color][/b]   (%s)" % [d.name, d.use, "#2f7a1f" if main.wood_store >= c else "#9a3b1e", c, holz]
		if fertig(1):
			txt += "\n[color=#2f7a1f]Schnitzbank: wirkt doppelt so lange[/color]"
	elif k == "projekt":
		var p := aktuell()
		var h: int = int(PROJ[p].holz)
		txt = "[b]Projekt: %s[/b]  (%d/%d)\nFertig: %s\nNächstes Teil: [b][color=%s]%d Holz[/color][/b]   (%s)" % [PROJ[p].name, schritte(p), TEILE, PROJ[p].bonus,
			"#2f7a1f" if main.wood_store >= h else "#9a3b1e", h, holz]
	elif k == "basis":
		txt = "[b]Camp: %s[/b]\n+%d %% Geld, Bauplatz %d m" % [main.BASE_LEVELS[main.base_level - 1].name, int(main.base_bonus() * 100.0 + 0.5), int(main.BASE_LEVELS[main.base_level - 1].radius)]
		if main.base_level < main.BASE_LEVELS.size():
			var nb: Dictionary = main.BASE_LEVELS[main.base_level]
			var ok: bool = main.wood_store >= int(nb.wood) and main.money >= float(nb.money) * main.geld_s()
			txt += "\nAusbauen zur [b]%s[/b]: [b][color=%s]%d Holz + %s[/color][/b]" % [nb.name, "#2f7a1f" if ok else "#9a3b1e", int(nb.wood), main.fmt(float(nb.money) * main.geld_s())]
	s.fremd = [a[k], icon, txt]


## Selbsttest (Host): jedes Rezept baut sein Stück aus Lager-Holz, und die neuen Stücke wirken
func selbsttest() -> Array:
	var f := []
	var ws: int = main.wood_store
	var inv_alt: Dictionary = main.inv.get(1, {}).duplicate()
	var buff_alt: Dictionary = main.buffs.get(1, {}).duplicate()
	for it in WIRKUNG:
		if not main.CRAFTS.has(it) or not main.ITEMS.has(it) or not STUECKE.has(it):
			f.append("werkbank rezept %s fehlt" % it)
			continue
		main.wood_store = int(main.CRAFTS[it])
		main.req_craft(it)
		if main.wood_store != 0 or int(main.inv.get(1, {}).get(it, 0)) < 1:
			f.append("werkbank bauen %s" % it)
		main.req_item(it, "use")
		if not main._srv_buff(1, WIRKUNG[it][0]):
			f.append("werkbank wirkung %s" % it)
	main.wood_store = ws
	main.inv[1] = inv_alt
	main.buffs[1] = buff_alt
	main._send_inv(1)
	print("WERKBANK2 selbsttest ", "ok" if f.is_empty() else str(f))
	return f


## Prüf-Hilfe (--u103check): stecken die Werkbank-Teile in etwas?
func pruef() -> Array:
	if st == null:
		return []
	for p in teile:
		for m in p:
			m.visible = true
	var out: Array = main.stationen._treffer(st, main.find_children("*", "MeshInstance3D", true, false), AABB(Vector3(-2.75, 0.1, -1.0), Vector3(5.6, 3.9, 2.25)))
	var andere: Array = stuecke.values()  # C-Liste: Stücke auf der Bank untereinander und gegen die Projekt-Teile
	for p in teile:
		andere.append_array(p)
	for k in stuecke:
		var m: MeshInstance3D = stuecke[k]
		var bx: AABB = (m.global_transform * m.get_aabb()).grow(-0.01)
		for o in andere:
			if o != m and bx.intersects((o as MeshInstance3D).global_transform * (o as MeshInstance3D).get_aabb()):
				out.append(m)
	auffrischen()
	return out
