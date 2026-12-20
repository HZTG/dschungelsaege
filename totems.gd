extends Node
## C7 Totems (Adrian: Totems groß machen): sechs Totem-Plätze (Steinkreis mit rohem Stamm und Opferschale) im Wald.
## [E] auf den Stamm = Totem schnitzen (Stämme aus dem Rucksack, ab Stufe 2 auch Geld). Jede Stufe = ein Kopf mehr,
## Stufe 3 bekommt Flügel. Wirkung im Umkreis (sieht man am leuchtenden Ring und an den Augen):
##   Wachstum: gefällte Bäume im Umkreis wachsen nach.  Glück: mehr Glücks-Bündel (Stamm 10x wert).
##   Affen-Abwehr: Affen, Ferkel, Tukane und die Bande trauen sich nicht hinein.
## [E] auf die Schale = Opfergabe (Banane, Kokos, Melone, Goldfrucht) lädt das Totem auf. Die Ladung hält etwa eine Stunde.
## Host entscheidet (req_*), Daten in main.prog.totems {"i": {stufe, ladung, t}}.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/totems.glb"   # art/c7.py
## Platz: [Zone, Winkel (rad), Anteil in der Zone, Art]
const PLAETZE := [[2, 0.55, 0.5, "abwehr"], [2, 2.6, 0.55, "glueck"], [3, 4.3, 0.5, "wachstum"],
	[4, 1.5, 0.45, "abwehr"], [4, 5.4, 0.5, "glueck"], [5, 3.4, 0.5, "wachstum"]]
const ART := {
	"wachstum": {"name": "Wachstums-Totem", "kopf": "KopfWachstum", "farbe": Color(0.45, 1.0, 0.35), "info": "Gefällte Bäume im Umkreis wachsen nach."},
	"glueck": {"name": "Glücks-Totem", "kopf": "KopfGlueck", "farbe": Color(1.0, 0.85, 0.25), "info": "Mehr Glücks-Bündel im Umkreis (Stamm 10x wert)."},
	"abwehr": {"name": "Affen-Abwehr-Totem", "kopf": "KopfAbwehr", "farbe": Color(1.0, 0.4, 0.3), "info": "Affen, Ferkel, Tukane und die Bande bleiben draußen."},
}
const STAEMME := [6, 10, 16]             # Stämme für Stufe 1, 2, 3
const GELD_F := [0.0, 150.0, 400.0]      # x Holzwert der Zone
const OPFER := [["banane", 15.0], ["kokos", 20.0], ["melone", 25.0], ["gold", 100.0]]
const LADUNG_H := 3600.0                 # 100 % halten eine Stunde
const PLATZ := AABB(Vector3(-2.1, 0.05, -2.1), Vector3(4.2, 3.6, 4.2))

var pos := []                            # Weltposition je Platz
var nodes := []                          # je Platz {n, stamm, stapel, augen: [], ring, licht, mat}
var acc := 0.0
var ziel := []                           # [i, "schnitz"/"opfer"] lokal angeschaut
var zeige_stufe := {}                    # Kontrollbilder: i -> Stufe erzwingen


func _ready() -> void:
	for p in PLAETZE:
		pos.append(_suche(p))


## deterministisch: vom Wunsch-Winkel aus die erste Stelle neben Pfaden, Lichtungen und Bauten
func _suche(p: Array) -> Vector3:
	for k in 24:
		var a: float = float(p[1]) + (k / 2) * 0.06 * (1 if k % 2 == 0 else -1)
		var q: Vector3 = main._polar(int(p[0]), a, float(p[2]))
		q.y = 0
		if main._on_trail(q, 6.0) or main._near_lichtung(q, 14.0) or q.distance_to(main.halle.POS) < 20.0 or q.distance_to(main.FAB_POS) < main.FAB_HALF + 12.0 \
				or q.distance_to(main.HAIN_POS) < 25.0 or q.distance_to(main.KOENIG_POS) < 20.0:
			continue
		return q
	return main._polar(int(p[0]), float(p[1]), float(p[2]))


func clear_spots() -> Array:
	var out := []
	for p in pos:
		out.append([p, 4.5])
	return out


func data(i: int) -> Dictionary:
	return main.prog.get("totems", {}).get(str(i), {})


func stufe(i: int) -> int:
	return int(zeige_stufe.get(i, data(i).get("stufe", 0)))


func ladung(i: int) -> float:
	var d := data(i)
	if d.is_empty():
		return 0.0
	return clampf(float(d.get("ladung", 0.0)) - (Time.get_unix_time_from_system() - float(d.get("t", 0.0))) / LADUNG_H * 100.0, 0.0, 100.0)


func radius(i: int) -> float:
	return 14.0 + 6.0 * stufe(i)


func wirkt(i: int) -> bool:
	return stufe(i) > 0 and ladung(i) > 0.0


func _in(i: int, p: Vector3, art: String) -> bool:
	return PLAETZE[i][3] == art and wirkt(i) and main._flat(p).distance_to(pos[i]) < radius(i)


# ---------------------------------------------------------------- Wirkung (Host-Hooks)

## Affen, Ferkel, Tukane, Bande: hier nicht klauen
func abwehr(p: Vector3) -> bool:
	for i in pos.size():
		if _in(i, p, "abwehr"):
			return true
	return false


## + Chance auf Glücks-Bündel (main: Baum fällt)
func glueck(p: Vector3) -> float:
	var g := 0.0
	for i in pos.size():
		if _in(i, p, "glueck"):
			g += 0.02 * stufe(i)
	return g


## Host: Baum gefällt -> im Wachstums-Umkreis wächst er nach (Stufe 1: 150 s, 2: 110 s, 3: 70 s)
func baum_gefaellt(idx: int, p: Vector3) -> void:
	for i in pos.size():
		if _in(i, p, "wachstum"):
			await get_tree().create_timer(190.0 - 40.0 * stufe(i)).timeout
			if main.in_game and main.t_state[idx] == 1:
				main.t_state[idx] = 0
				main.t_hp[idx] = main.tree_max_hp(idx)
				main.regrow.rpc(idx)
				totem_fx.rpc(i, "wachs")
			return


# ---------------------------------------------------------------- Host: schnitzen, opfern

func kosten(i: int) -> Array:
	var s := stufe(i)
	if s >= 3:
		return []
	return [STAEMME[s], main.zone_value(int(PLAETZE[i][0])) * GELD_F[s]]


func schnitzen(s: int, i: int, abstand := true) -> bool:
	if not multiplayer.is_server() or i < 0 or i >= pos.size():
		return false
	var p = main._player(s)
	if p == null or (abstand and main._flat(p.global_position).distance_to(pos[i]) > 7.0):
		return false
	if int(PLAETZE[i][0]) > main.unlocked_zone:
		return false
	var k := kosten(i)
	if k.is_empty():
		main._tell(s, "Das Totem ist schon fertig geschnitzt. Bring Opfergaben in die Schale!")
		return false
	var lst: Array = main.carry_list.get(s, [])
	if lst.size() < int(k[0]):
		main._tell(s, "Zum Schnitzen brauchst du %d Stämme im Rucksack (du hast %d)." % [k[0], lst.size()])
		return false
	if main.money < float(k[1]):
		main._tell(s, "Stufe %d kostet noch %s dazu." % [stufe(i) + 1, main.fmt(float(k[1]))])
		return false
	main.money -= float(k[1])
	lst.resize(lst.size() - int(k[0]))
	main._set_carry_list(s, lst)
	var t: Dictionary = main.prog.get("totems", {})
	var d: Dictionary = t.get(str(i), {"stufe": 0, "ladung": 0.0, "t": Time.get_unix_time_from_system()})
	d.ladung = maxf(ladung(i), 50.0 if d.stufe == 0 else ladung(i))  # frisch geschnitzt: halb geladen
	d.t = Time.get_unix_time_from_system()
	d.stufe = int(d.stufe) + 1
	t[str(i)] = d
	main.prog["totems"] = t
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat das %s auf Stufe %d geschnitzt!" % [main._pname(s), ART[PLAETZE[i][3]].name, d.stufe])
	totem_fx.rpc(i, "schnitz")
	return true


func opfern(s: int, i: int, abstand := true) -> bool:
	if not multiplayer.is_server() or i < 0 or i >= pos.size() or stufe(i) <= 0:
		return false
	var p = main._player(s)
	if p == null or (abstand and main._flat(p.global_position).distance_to(pos[i]) > 7.0):
		return false
	if ladung(i) >= 99.0:
		main._tell(s, "Das Totem ist schon voll geladen.")
		return false
	for o in OPFER:
		if int(main.inv.get(s, {}).get(o[0], 0)) > 0:
			main._give(s, o[0], -1)
			var t: Dictionary = main.prog.totems
			var d: Dictionary = t[str(i)]
			d.ladung = minf(100.0, ladung(i) + float(o[1]))
			d.t = Time.get_unix_time_from_system()
			main.sync_prog.rpc(main.prog)
			main._tell(s, "%s geopfert. Ladung %d %%." % [main.ITEMS[o[0]].name, int(d.ladung)])
			totem_fx.rpc(i, "opfer_" + str(o[0]))
			return true
	main._tell(s, "Keine Opfergabe dabei. Bananen, Kokosnüsse, Melonen oder Goldfrüchte laden das Totem.")
	return false


@rpc("any_peer", "call_local", "reliable")
func req_schnitzen(i: int) -> void:
	if multiplayer.is_server():
		schnitzen(main._sender(), i)


@rpc("any_peer", "call_local", "reliable")
func req_opfer(i: int) -> void:
	if multiplayer.is_server():
		opfern(main._sender(), i)


# ---------------------------------------------------------------- Bauen und Anzeige

func bauen() -> void:
	for i in pos.size():
		var n := Node3D.new()
		n.name = "Totem%d" % i
		n.position = pos[i]
		var zu: Vector3 = main._flat(main.CENTER) - pos[i]
		n.rotation.y = atan2(-zu.x, -zu.z)  # Schale zeigt zum Camp (da kommt man her)
		main.add_child(n)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = 0.45
		cy.height = 3.6
		cs.shape = cy
		cs.position.y = 1.8
		body.add_child(cs)
		n.add_child(body)
		var e := {"n": n, "stapel": null, "augen": [], "gebaut": -1}
		if not headless:
			_mi("TotemPlatz", n)
			_mi("Opferschale", n, Vector3(0, 0, -1.15))
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(1, 0.9, 0.5)
			mat.emission_enabled = true
			mat.emission = ART[PLAETZE[i][3]].farbe
			e.mat = mat
			var ring := CPUParticles3D.new()
			ring.amount = 60
			ring.lifetime = 2.4
			ring.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			ring.emission_ring_axis = Vector3.UP
			ring.emission_ring_height = 0.1
			ring.emission_ring_inner_radius = 0.0
			ring.direction = Vector3.UP
			ring.spread = 10.0
			ring.gravity = Vector3(0, 0.4, 0)
			ring.initial_velocity_min = 0.3
			ring.initial_velocity_max = 0.7
			var bm := BoxMesh.new()
			bm.size = Vector3(0.14, 0.14, 0.14)
			ring.mesh = bm
			var rm := StandardMaterial3D.new()
			rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			rm.albedo_color = ART[PLAETZE[i][3]].farbe
			ring.material_override = rm
			ring.position.y = 0.3
			ring.emitting = false
			n.add_child(ring)
			e.ring = ring
			var l := OmniLight3D.new()
			l.light_color = ART[PLAETZE[i][3]].farbe
			l.omni_range = 7.0
			l.light_energy = 0.0
			l.position = Vector3(0, 2.5, -1.0)
			n.add_child(l)
			e.licht = l
		nodes.append(e)
	_stapel_alle()


func _mi(mesh: String, parent: Node3D, p := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(GLB, mesh)
	m.position = p
	parent.add_child(m)
	return m


## Kopf-Stapel neu aufbauen, wenn sich die Stufe geändert hat
func _stapel_alle() -> void:
	if headless:
		return
	for i in nodes.size():
		var e: Dictionary = nodes[i]
		var s := stufe(i)
		if int(e.gebaut) == s:
			continue
		e.gebaut = s
		if e.stapel:
			(e.stapel as Node3D).queue_free()
		var st := Node3D.new()
		(e.n as Node3D).add_child(st)
		e.stapel = st
		e.augen = []
		if s == 0:
			_mi("SchnitzStamm", st)
			continue
		_mi("TotemSockel", st)
		for k in s:
			_mi(ART[PLAETZE[i][3]].kopf, st, Vector3(0, 0.52 + k * 0.98, 0))
			var au := _mi("TotemAugen", st, Vector3(0, 0.52 + k * 0.98 + 0.6, -0.33))
			au.material_override = e.mat
			e.augen.append(au)
		if s >= 3:
			_mi("TotemFluegel", st, Vector3(0, 0.52 + 3 * 0.98, 0))


func _process(delta: float) -> void:
	if headless or not main.in_game or main.local_player == null or nodes.is_empty():
		return
	_schauen()
	acc -= delta
	if acc > 0.0:
		return
	acc = 0.2
	_stapel_alle()
	var lp: Vector3 = main.local_player.global_position
	var tz := Time.get_ticks_msec() * 0.001
	for i in nodes.size():
		var e: Dictionary = nodes[i]
		var nah: bool = main._flat(lp).distance_to(pos[i]) < 90.0
		var l := ladung(i) / 100.0 if stufe(i) > 0 else 0.0
		(e.ring as CPUParticles3D).emitting = nah and l > 0.0
		if nah and l > 0.0:
			(e.ring as CPUParticles3D).emission_ring_radius = radius(i)
		(e.mat as StandardMaterial3D).emission_energy_multiplier = 0.2 + l * (2.5 + sin(tz * 3.0) * 0.6)
		(e.licht as OmniLight3D).light_energy = l * 1.4 if nah else 0.0


func _schauen() -> void:
	ziel = []
	var lp = main.local_player
	if lp.cam == null or main.overlay_kind != "":
		return
	for i in pos.size():
		var n: Node3D = nodes[i].n
		if main._flat(lp.global_position).distance_to(pos[i]) > 6.5:
			continue
		var co: Vector3 = lp.cam.global_position
		var fw: Vector3 = -lp.cam.global_transform.basis.z
		var schale: Vector3 = n.global_transform * Vector3(0, 0.6, -1.15)
		var stamm: Vector3 = n.global_transform * Vector3(0, 1.2 + stufe(i) * 0.4, 0)
		var ds := fw.dot((schale - co).normalized())
		var dt := fw.dot((stamm - co).normalized())
		if stufe(i) > 0 and ds > 0.94 and ds > dt:
			ziel = [i, "opfer"]
		elif dt > 0.8:
			ziel = [i, "schnitz"]
		if not ziel.is_empty():
			_karte(i)
			return


func target(_p: Vector3) -> Array:
	return ["totem", ziel[0], ziel[1]] if not ziel.is_empty() else []


func prompt(t: Array) -> String:
	var i: int = t[1]
	var a: Dictionary = ART[PLAETZE[i][3]]
	if int(PLAETZE[i][0]) > main.unlocked_zone:
		return "%s: ab Zone %d" % [a.name, PLAETZE[i][0]]
	if t[2] == "opfer":
		return "[E] Opfergabe in die Schale (Ladung %d %%)" % int(ladung(i))
	var k := kosten(i)
	if k.is_empty():
		return "%s: fertig geschnitzt. Opfergaben in die Schale!" % a.name
	if stufe(i) == 0:
		return "[E] %s schnitzen: %d Stämme aus dem Rucksack" % [a.name, k[0]]
	return "[E] Stufe %d schnitzen: %d Stämme + %s" % [stufe(i) + 1, k[0], main.fmt(float(k[1]))]


func use(t: Array) -> void:
	if int(PLAETZE[int(t[1])][0]) > main.unlocked_zone:
		return
	if t[2] == "opfer":
		req_opfer.rpc_id(1, int(t[1]))
	else:
		req_schnitzen.rpc_id(1, int(t[1]))


func _karte(i: int) -> void:
	if main.stationen == null:
		return
	var a: Dictionary = ART[PLAETZE[i][3]]
	var s := "[b]%s[/b]  ·  Stufe %d von 3\n%s" % [a.name, stufe(i), a.info]
	if stufe(i) > 0:
		s += "\nUmkreis %d m  ·  Ladung [b]%d %%[/b]" % [int(radius(i)), int(ladung(i))]
		if ladung(i) <= 0.0:
			s += "\n[color=#a0401e]Leer! Opfergaben in die Schale legen.[/color]"
	s += "\n[color=#6b4a1e]Stamm anschauen: schnitzen. Schale anschauen: opfern.[/color]"
	main.stationen.fremd = [(nodes[i].n as Node3D).global_transform * Vector3(1.6, 2.2, 0), main.icon_tex("item_banane"), s]


@rpc("authority", "call_local", "reliable")
func totem_fx(i: int, art: String) -> void:
	if headless or i < 0 or i >= nodes.size():
		return
	var n: Node3D = nodes[i].n
	var c: Color = ART[PLAETZE[i][3]].farbe
	match art:
		"schnitz":  # Späne fliegen, dann wächst der neue Kopf heraus
			for k in 6:
				get_tree().create_timer(k * 0.3).timeout.connect(func():
					main.chips(n.global_position + Vector3(randf_range(-0.4, 0.4), 0.6 + stufe(i) * 0.9, randf_range(-0.4, 0.4)), Color(0.85, 0.65, 0.4), 12)
					main.play_sfx("chop", n.global_position, -4.0, randf_range(1.1, 1.4)))
			get_tree().create_timer(1.9).timeout.connect(func():
				nodes[i].gebaut = -1
				_stapel_alle()
				var st: Node3D = nodes[i].stapel
				st.scale = Vector3(1, 0.2, 1)
				st.create_tween().tween_property(st, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				main.confetti_at(n.global_position + Vector3(0, 3.0, 0))
				main.play_sfx("perfekt", n.global_position, 0.0))
		"wachs":
			main.play_sfx("ping", n.global_position, -6.0, 0.8)
		_:
			if art.begins_with("opfer_"):
				var it: String = art.substr(6)
				var mi := MeshInstance3D.new()
				mi.mesh = main.item_mesh
				mi.material_override = main.item_mats.get(it)
				main.add_child(mi)
				var von: Vector3 = n.global_transform * Vector3(0, 1.4, -2.6)
				var bis: Vector3 = n.global_transform * Vector3(0, 0.75, -1.15)
				var tw := mi.create_tween()
				tw.tween_method(func(t: float): mi.global_position = von.lerp(bis, t) + Vector3(0, sin(t * PI) * 1.2, 0), 0.0, 1.0, 0.5)
				tw.tween_callback(func():
					mi.queue_free()
					main.chips(bis + Vector3(0, 0.3, 0), c, 16)
					main.play_sfx("bell", bis, -2.0, 1.3))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("totems")
	var alt_geld: float = main.money
	var alt_list: Array = main.carry_list.get(1, []).duplicate(true)
	var alt_inv: Dictionary = main.inv.get(1, {}).duplicate()
	var alt_zone: int = main.unlocked_zone
	main.unlocked_zone = 5
	main.prog.erase("totems")
	if pos.size() != PLAETZE.size():
		f.append("totem plaetze")
	main._set_carry_list(1, [])
	if schnitzen(1, 0, false):
		f.append("totem ohne staemme")
	var lst := []
	for k in 40:
		lst.append([2, 10.0])
	main._set_carry_list(1, lst)
	main.money = 1.0e9
	if not schnitzen(1, 0, false) or stufe(0) != 1 or main.carry_list[1].size() != 34 or not wirkt(0):
		f.append("totem schnitzen %d" % stufe(0))
	if not abwehr(pos[0] + Vector3(5, 0, 0)) or abwehr(pos[0] + Vector3(60, 0, 0)):
		f.append("totem abwehr")
	schnitzen(1, 0, false)
	schnitzen(1, 0, false)
	if stufe(0) != 3 or schnitzen(1, 0, false):
		f.append("totem stufe3 %d" % stufe(0))
	schnitzen(1, 1, false)
	if absf(glueck(pos[1]) - 0.02) > 0.001 or glueck(pos[0]) != 0.0:
		f.append("totem glueck %.3f" % glueck(pos[1]))
	main.prog.totems["0"].ladung = 0.0
	if wirkt(0) or abwehr(pos[0]):
		f.append("totem leer wirkt")
	main.inv[1] = {"banane": 1}
	if not opfern(1, 0, false) or absf(ladung(0) - 15.0) > 0.5 or int(main.inv[1].get("banane", 0)) != 0:
		f.append("totem opfer %.1f" % ladung(0))
	if opfern(1, 0, false):
		f.append("totem opfer ohne frucht")
	if alt == null:
		main.prog.erase("totems")
	else:
		main.prog["totems"] = alt
	main.money = alt_geld
	main._set_carry_list(1, alt_list)
	main.inv[1] = alt_inv
	main.unlocked_zone = alt_zone
	return f


func pruef() -> Array:
	var out := []
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for i in nodes.size():
		for z in main.stationen._treffer(nodes[i].n, alle, PLATZ):
			out.append([i, z])
	return out


func posen() -> void:
	var ma = main
	for i in [2, 0, 1]:
		var n: Node3D = nodes[i].n
		ma.shot_posen.append(["totem_%s" % PLAETZE[i][3], func():
			zeige_stufe[i] = 3 if i != 1 else 2
			ma.prog["totems"] = {"0": {"stufe": 3, "ladung": 100.0, "t": Time.get_unix_time_from_system()}, "1": {"stufe": 2, "ladung": 70.0, "t": Time.get_unix_time_from_system()},
				"2": {"stufe": 3, "ladung": 100.0, "t": Time.get_unix_time_from_system()}}
			ma._pose(n.global_transform * Vector3(1.5, 0.5, -6.5), n.global_transform * Vector3(0, 2.0, 0), -0.05)])
	ma.shot_posen.append(["totem_leer", func():
		zeige_stufe[3] = 0
		var n: Node3D = nodes[3].n
		ma._pose(n.global_transform * Vector3(1.0, 0.5, -5.0), n.global_transform * Vector3(0, 1.0, 0), -0.1)])
