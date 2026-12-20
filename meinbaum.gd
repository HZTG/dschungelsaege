extends Node
## Update 102 (Adrian 21:27: "jeder spieler seinen eigenen ... der dadurch wächst durch diese upgrades und die upgrades
## sollen im baum angezeigt werden in einem ast oder angedeutet vieleicht mit chrystallen"; Karte: Team kauft, Baum zeigt deins).
## Neben dem Talent-Baum steht für jeden Spieler ein eigener Baum. Jede Station (Upgrade-Gruppe) ist ein Ast,
## jedes Upgrade, das DU in der Baumeister-Hütte kaufst, lässt dort Kristalle in der Farbe der Gruppe wachsen.
## Der ganze Baum wird mit deinen Käufen größer. Daten: main.prog.upg_von {Name: {Upgrade: Stufen}} (Host zählt in req_upg).

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/talentbaum.glb"
const PLAETZE := 4
const PLATZ := AABB(Vector3(-2.6, 0.1, -2.9), Vector3(5.2, 6.6, 5.4))  # voller Baum + Schild
const FARBE := [Color(0.95, 0.35, 0.25), Color(0.35, 0.85, 0.4), Color(1.0, 0.75, 0.2), Color(0.35, 0.7, 1.0),
	Color(0.85, 0.45, 1.0), Color(1.0, 0.55, 0.8), Color(0.95, 0.95, 0.85)]  # je main.UPG_CATS
const MAX_KRIST := 7

var baeume: Array = []   # [{node, baum, schild: Label3D, aeste: [Node3D], name}]
var mats: Array = []
var sig := ""
var acc := 0.0
var platz_t := 0.0
var platziert := 0
var ziel := -1


func von(name: String) -> Dictionary:
	return main.prog.get("upg_von", {}).get(name, {})


## Host: ein Kauf von name zählt für seinen Baum
func gekauft(name: String, k: String) -> void:
	var alle: Dictionary = main.prog.get("upg_von", {})
	var m: Dictionary = alle.get(name, {})
	m[k] = int(m.get(k, 0)) + 1
	alle[name] = m
	main.prog.upg_von = alle


## Alte Spielstände: was schon gekauft ist, gehört erst mal dem Host
func migrieren(host_name: String) -> void:
	if main.prog.has("upg_von") or main.prog.get("upg", {}).is_empty():
		return
	main.prog.upg_von = {host_name: (main.prog.upg as Dictionary).duplicate()}


func summe(name: String) -> Array:
	var je := []
	je.resize(main.UPG_CATS.size())
	je.fill(0)
	var m := von(name)
	for k in m:
		if main.UPGRADES.has(k):
			je[int(main.UPGRADES[k][0])] += int(m[k])
	return je


func bauen() -> void:
	for c in FARBE:
		var m := StandardMaterial3D.new()
		m.albedo_color = c.lerp(Color.WHITE, 0.15)
		m.metallic = 0.1
		m.roughness = 0.12
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.45
		mats.append(m)
	for i in PLAETZE:
		var n := Node3D.new()
		n.name = "MeinBaum%d" % i
		n.visible = false
		main.add_child(n)
		var b := Node3D.new()
		n.add_child(b)
		var st := MeshInstance3D.new()
		st.mesh = main.glb_mesh(GLB, "TalentStamm")
		st.scale = Vector3(0.8, 0.78, 0.8)
		b.add_child(st)
		var top := MeshInstance3D.new()
		top.mesh = main.glb_mesh(GLB, "TalentKrone")
		top.position = Vector3(0, 4.7, 0)
		top.scale = Vector3.ONE * 0.75
		b.add_child(top)
		var aeste := []
		for g in main.UPG_CATS.size():
			var ang: float = -PI * 0.5 + (g - 3) * 0.52  # Fächer zur Schild-Seite, damit man alle Äste sieht
			var von_p := Vector3(0, 1.3 + g * 0.42, 0)
			var bis := von_p + Vector3(cos(ang) * 1.45, 0.75, sin(ang) * 1.45)
			var ast := MeshInstance3D.new()
			ast.mesh = main.glb_mesh(GLB, "TalentAst")
			ast.transform = main.tbaum._ast_tf(von_p, bis, 0.7)
			b.add_child(ast)
			var a := Node3D.new()  # Anker am Ast-Ende, Kristalle sitzen entlang des Astes
			a.position = bis
			a.set_meta("von", von_p)
			b.add_child(a)
			aeste.append(a)
		var body := StaticBody3D.new()  # nur der Stamm ist fest
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.4
		cyl.height = 3.0
		cs.shape = cyl
		cs.position = Vector3(0, 1.5, 0)
		body.add_child(cs)
		n.add_child(body)
		var sch := MeshInstance3D.new()
		sch.mesh = main.glb_mesh(GLB, "TalentSchild")
		sch.position = Vector3(0, 0, -2.3)
		sch.scale = Vector3.ONE * 0.85
		n.add_child(sch)
		var l := Label3D.new()
		l.font = main.font_bold
		l.position = Vector3(0, 0.89, -2.43)
		l.rotation.y = PI
		l.font_size = 34
		l.pixel_size = 0.0042
		l.modulate = Color(0.25, 0.14, 0.05)
		l.outline_size = 0
		n.add_child(l)
		baeume.append({"node": n, "baum": b, "schild": l, "aeste": aeste, "name": ""})


func _namen() -> Array:
	var on := []
	for p in main.players_node.get_children():
		if "player_name" in p and str(p.player_name) != "" and not on.has(str(p.player_name)):
			on.append(str(p.player_name))
	on.sort()
	var off := []
	for n in main.prog.get("upg_von", {}):
		if not on.has(n):
			off.append(n)
	off.sort_custom(func(a, b): return _gesamt(a) > _gesamt(b))
	return (on + off).slice(0, PLAETZE)


func _gesamt(name: String) -> int:
	var n := 0
	for v in summe(name):
		n += v
	return n


func auffrischen() -> void:
	var namen := _namen()
	for i in baeume.size():
		var t: Dictionary = baeume[i]
		var name: String = namen[i] if i < namen.size() else ""
		t.name = name
		var je := summe(name)
		var ges := _gesamt(name) if name != "" else 0
		(t.baum as Node3D).scale = Vector3.ONE * (0.6 + 0.45 * minf(1.0, float(ges) / 80.0))
		var mein: bool = main.local_player != null and name == str(main.local_player.player_name)
		t.schild.text = ("%s\n%d Upgrades" % [name, ges]) if name != "" else "Freier Platz\nfür einen Freund"
		t.schild.modulate = Color(0.45, 0.22, 0.02) if mein else Color(0.25, 0.14, 0.05)
		for g in t.aeste.size():
			_ast_fuellen(t.aeste[g], g, int(je[g]) if name != "" else 0)


func _ast_fuellen(a: Node3D, g: int, n: int) -> void:
	for c in a.get_children():
		c.queue_free()
	if headless:
		return
	var von_p: Vector3 = a.get_meta("von")
	var bis := a.position
	var zahl := mini(n, MAX_KRIST)
	var gross := 1.9 + 1.2 * minf(1.0, float(n) / 25.0)  # mehr Stufen = dickere Kristalle
	var quer := (bis - von_p).cross(Vector3.UP).normalized()
	for j in zahl:
		var f := 0.3 + 0.7 * float(j + 1) / float(MAX_KRIST)
		var k := MeshInstance3D.new()
		k.mesh = main.glb_mesh(GLB, "TalentKristall")
		k.material_override = mats[g]
		var seite := 1.0 if j % 2 == 0 else -1.0
		k.position = (von_p.lerp(bis, f) - bis) + Vector3(0, 0.1, 0) + quer * 0.14 * seite
		k.rotation = Vector3(0.35 * seite, j * 1.7, 0.3 * seite)
		k.scale = Vector3.ONE * gross * (0.8 + 0.4 * f)
		a.add_child(k)
	var end := MeshInstance3D.new()
	if n > 0:
		end.mesh = main.glb_mesh(GLB, "TalentKrone")
		end.scale = Vector3.ONE * (0.35 + 0.35 * minf(1.0, float(n) / 25.0))
	else:
		end.mesh = main.glb_mesh(GLB, "TalentKnospe")
		end.rotation.x = -PI * 0.5
	a.add_child(end)


## Freie Plätze rund um den Talent-Baum, einer nach dem anderen (nichts darf ineinander stecken)
func _platz() -> void:
	if main.tbaum == null or main.tbaum.node == null:
		return
	var c: Vector3 = main.tbaum.node.global_position
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for t in baeume:
		(t.node as Node3D).visible = false
	var belegt: Array = [main.tbaum.node.global_transform * main.tbaum.PLATZ]  # Plätze, in die nichts hinein darf
	for t in baeume:
		var n: Node3D = t.node
		n.visible = true
		var best := 1e9
		var wahl := c
		var dreh := 0.0
		for abst in [7.0, 9.0, 11.0, 13.5, 16.0]:
			for w in 16:
				var ang := w * TAU / 16.0
				var p: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
				p.y = 0
				n.position = p
				var zu: Vector3 = Vector3(main.CENTER.x, 0, main.CENTER.z) - p
				n.rotation.y = atan2(-zu.x, -zu.z) if zu.length() > 1.0 else 0.0
				var s: float = main.stationen._treffer(n, alle, PLATZ).size() * 1000.0 + p.distance_to(c) + zu.length() * 0.3
				var meins: AABB = n.global_transform * PLATZ
				for bx in belegt:
					if meins.intersects(bx):
						s += 1000.0
				if s < best:
					best = s
					wahl = p
					dreh = n.rotation.y
		n.position = wahl
		n.rotation.y = dreh
		belegt.append(n.global_transform * PLATZ)


func _process(delta: float) -> void:
	if main == null or not main.in_game or baeume.is_empty():
		return
	platz_t += delta
	if platziert == 0 and multiplayer.is_server() and main.local_player:
		var hatte: bool = main.prog.has("upg_von")
		migrieren(str(main.local_player.player_name))
		if not hatte and main.prog.has("upg_von"):
			main.sync_prog.rpc(main.prog)
	if (platziert == 0 and platz_t > 4.0) or (platziert == 1 and platz_t > 7.0):
		platziert += 1
		_platz()
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		var s := str(main.prog.get("upg_von", {})) + str(_namen())
		if s != sig:
			var alt := sig
			sig = s
			auffrischen()
			if alt != "" and not headless:
				_wachs_fx()
	if headless or platziert == 0:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for i in mats.size():
		mats[i].emission_energy_multiplier = 0.35 + 0.25 * (0.5 + 0.5 * sin(t * 1.8 + i))
	_karte()


## Etwas ist gewachsen: die Bäume schütteln sich
func _wachs_fx() -> void:
	for t in baeume:
		if t.name == "":
			continue
		var b: Node3D = t.baum
		var tw := b.create_tween()
		tw.tween_property(b, "rotation:z", 0.025, 0.1)
		tw.tween_property(b, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC)


func _karte() -> void:
	var lp = main.local_player
	var st = main.stationen
	ziel = -1
	if lp == null or lp.cam == null or st == null or main.overlay_kind != "":
		return
	var co: Vector3 = lp.cam.global_position
	var fw: Vector3 = -lp.cam.global_transform.basis.z
	var best := 0.95
	for i in baeume.size():
		var n: Node3D = baeume[i].node
		var p := n.global_position + Vector3(0, 2.2, 0)
		if co.distance_to(p) > 14.0:
			continue
		var d := fw.dot((p - co).normalized())
		if d > best:
			best = d
			ziel = i
	if ziel < 0:
		return
	var t: Dictionary = baeume[ziel]
	var s := ""
	if t.name == "":
		s = "[b]Freier Platz[/b]\nKommt ein Freund dazu, wächst hier sein eigener Baum."
	else:
		s = "[b]Baum von %s[/b]\nJedes Upgrade, das %s in der Baumeister-Hütte kauft, lässt hier Kristalle wachsen." % [t.name, t.name]
		var je := summe(t.name)
		for g in je.size():
			if je[g] > 0:
				s += "\n[color=#%s]◆[/color] %s: [b]%d[/b]" % [(FARBE[g] as Color).darkened(0.3).to_html(false), main.UPG_CATS[g], je[g]]
	st.fremd = [(t.node as Node3D).global_position + Vector3(0, 2.4, 0), main.icon_tex("st_erfinder"), s]


## Mein Baum für den Kompass
func mein_pos() -> Variant:
	if main.local_player == null:
		return null
	for t in baeume:
		if t.name == str(main.local_player.player_name) and (t.node as Node3D).visible:
			return (t.node as Node3D).global_position
	return null


## Prüf-Hilfe (--u102check)
func pruef() -> Array:
	var out := []
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for t in baeume:
		out.append_array(main.stationen._treffer(t.node, alle, PLATZ))
	return out
