extends Node3D
## Update 184: Die Notenbahn in der Welt (art/bandheld184.py). Ein langes Griffbrett auf Böcken läuft schräg auf den Spieler zu, Baumscheiben
## rutschen auf vier Saiten heran und müssen genau auf den Knöpfen gedrückt werden. Zeigt nur, gerechnet wird in bandnoten.gd (Lauf).
## Nullpunkt: Boden am Ende beim Spieler, -Z läuft von ihm weg.

const SAITE := [-0.57, -0.19, 0.19, 0.57]
const LINIE := 0.55         # so weit vom Rand liegen die Knöpfe
const HINTEN := 4.45
const VOR_MS := 1750.0      # so lange ist eine Note unterwegs
const GLB := "res://models/bandheld.glb"
const HOCH := 0.72
const NEIGUNG := 0.1047     # 6 Grad
const BUENDE := 9            # so viele Schläge sieht man höchstens
const FARBEN := [Color(0.62, 0.4, 0.88), Color(0.16, 0.74, 0.72), Color(0.98, 0.48, 0.4), Color(0.68, 0.84, 0.24)]
const GOLD := Color(1.0, 0.8, 0.25)
const TASTEN := ["D", "F", "J", "K"]
const HALS_FARBE := [Color(1, 0.8, 0.4, 0.0), Color(1, 0.75, 0.3, 0.10), Color(1, 0.6, 0.25, 0.17), Color(1, 0.45, 0.35, 0.24)]

var main: Node
var fk: Node
var hals: Node3D
var knopf: Array = []
var gedrueckt := [false, false, false, false]
var blitz := [0.0, 0.0, 0.0, 0.0]
var strang: Array = []       # Leuchten je Saite
var schein: StandardMaterial3D
var harz: Node3D
var harz_licht: OmniLight3D
var schild: Label3D
var noten := {}              # Nummer -> {n, streif}
var buende: Array = []        # MultiMesh: alle Schläge, die Einsen
var stern_t := 0.0
var offen := false           # Runde 215: freie Stelle, alle vier Saiten leuchten und warten auf dich


## Runde 210: was sich nie einzeln bewegt, ist ein Modell. Vorher kostete die Bahn am Handy 80 Zeichen-Aufrufe
static func stuecke() -> Array:
	return [["Hals", Transform3D()], ["Boecke", _hals_lage().affine_inverse()]] + range(4).map(func(k): return ["Fassung%d" % k, Transform3D(Basis(), Vector3(SAITE[k], 0.0, -LINIE))])


static func _hals_lage() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, NEIGUNG), Vector3(0, HOCH, 0))


static func _gestell(m: Node) -> Mesh:
	return m.netze.buendel("notenbahn", stuecke().map(func(t): return [m.glb_mesh(GLB, t[0]), t[1]]))


## Hinter dem Ladebild (bandsaal.vorab)
static func vorab(m: Node) -> void:
	_gestell(m)
	for t in ["Glas", "Scheibe0", "Scheibe1", "Scheibe2", "Scheibe3", "Gold0", "Gold1", "Gold2", "Gold3"]:
		m.netze.flach(m.glb_mesh(GLB, t))


func _teil(p: Node3D, t: String, wo: Vector3) -> void:
	var mi: MeshInstance3D = fk.teil(p, "bandheld", t, wo)
	mi.mesh = main.netze.flach(mi.mesh)


func bauen(eigen: bool) -> void:
	hals = Node3D.new()
	hals.transform = _hals_lage()
	add_child(hals)
	var gestell := _gestell(main)
	if gestell:
		var mi := MeshInstance3D.new()
		mi.mesh = gestell
		hals.add_child(mi)
	else:
		for t in stuecke():
			fk.teil(hals, "bandheld", t[0], Vector3.ZERO).transform = t[1]
	for k in 4:
		var o := Vector3(SAITE[k], 0.0, -LINIE)
		var kn: Node3D = fk.teil(hals, "bandheld", "Knopf%d" % k, o)
		knopf.append(kn)
		if eigen and not main.mobile:
			var l: Label3D = fk.schild(kn, TASTEN[k], Vector3(0, 0.098, 0.0), 44, Color(0.25, 0.14, 0.06), 0.0)
			l.rotation.x = -PI / 2.0
			l.set_meta("schrift_frei", true)  # Runde 210: sonst klebt schrift.gd nach kurzer Zeit ein weißes Kärtchen auf jeden Knopf
		var st := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.3, 0.004, HINTEN - 0.1)
		st.mesh = bx
		st.material_override = _leuchten(FARBEN[k])
		st.position = Vector3(SAITE[k], 0.014, -HINTEN * 0.5)
		st.visible = false
		hals.add_child(st)
		strang.append(st)
	var gl := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(1.6, 0.004, HINTEN + 0.1)
	gl.mesh = q
	schein = _leuchten(HALS_FARBE[0])
	gl.material_override = schein
	gl.position = Vector3(0, 0.01, -HINTEN * 0.5)
	hals.add_child(gl)
	for t in ["Bund", "BundEins"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = main.glb_mesh(GLB, t)
		mm.instance_count = BUENDE
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.custom_aabb = AABB(Vector3(-1, -0.1, -HINTEN - 0.5), Vector3(2, 0.4, HINTEN + 1.0))
		hals.add_child(mi)
		buende.append(mm)
	var glas := Node3D.new()
	glas.position = Vector3(1.06, 0.72, -0.35)
	add_child(glas)
	_teil(glas, "Glas", Vector3.ZERO)
	fk.rolle(glas, 0.05, 0.4, Vector3(0, -0.52, 0), Color(0.33, 0.2, 0.12))
	harz = fk.teil(glas, "bandheld", "Harz", Vector3(0, 0.03, 0))
	harz.scale.y = 0.02
	harz_licht = OmniLight3D.new()
	harz_licht.light_color = Color(1.0, 0.65, 0.2)
	harz_licht.omni_range = 3.5
	harz_licht.light_energy = 0.0
	harz_licht.position.y = 0.4
	glas.add_child(harz_licht)
	schild = fk.schild(hals, "", Vector3(0, 0.1, -HINTEN - 0.95), 46, Color(1.0, 0.86, 0.45), 0.0)
	schild.outline_size = 12
	schild.outline_modulate = Color(0.2, 0.1, 0.04)
	schild.rotation.x = -0.35
	schild.set_meta("darf_rein", true)


func _leuchten(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = c
	return m


static func weit(t: float, jetzt: float) -> float:
	return -(LINIE + (t - jetzt) / VOR_MS * (HINTEN - LINIE))


func taste(s: int, an: bool) -> void:
	gedrueckt[s] = an


## Getroffen: Knopf leuchtet, Späne fliegen
func treffer(s: int, gut: bool, gold: bool) -> void:
	blitz[s] = 1.0
	var p: Vector3 = hals.global_transform * Vector3(SAITE[s], 0.12, -LINIE)
	main.chips(p, GOLD if gold else FARBEN[s], 14 if gut else 7)


## Bild für diese Lied-Zeit. l: bandnoten.gd Lauf
func bild(t: float, l: RefCounted, sch: PackedInt32Array, delta: float) -> void:
	for k in 4:
		var haelt: bool = l != null and l.haelt.has(k)
		blitz[k] = 0.55 if haelt else move_toward(blitz[k], 0.0, delta * 4.0)
		knopf[k].position.y = lerpf(knopf[k].position.y, -0.055 if gedrueckt[k] or haelt else 0.0, minf(1.0, delta * 30.0))
		strang[k].visible = blitz[k] > 0.02 or offen
		var c: Color = FARBEN[k]
		c.a = maxf(0.55 * blitz[k], 0.2 + 0.1 * sin(t * 0.008 + k * 1.2) if offen else 0.0)
		(strang[k].material_override as StandardMaterial3D).albedo_color = c
	if l == null:
		return
	_noten(t, l)
	_buende(t, sch)
	var an: bool = l.harz(t)
	var c2: Color = HALS_FARBE[l.mal() - 1]
	if an:
		c2 = Color(1.0, 0.62, 0.1, 0.32 + 0.08 * sin(t * 0.012))
	schein.albedo_color = schein.albedo_color.lerp(c2, minf(1.0, delta * 6.0))
	harz.scale.y = lerpf(harz.scale.y, maxf(0.02, l.fuellung(t)), minf(1.0, delta * 6.0))
	harz_licht.light_energy = lerpf(harz_licht.light_energy, 2.6 + sin(t * 0.01) if l.harz_voll(t) or an else 0.0, minf(1.0, delta * 5.0))
	if an and fmod(t, 260.0) < delta * 1000.0:
		main.chips(hals.global_transform * Vector3([-0.8, 0.8][int(t / 260.0) % 2], 0.1, -randf() * HINTEN), GOLD, 5)


func _noten(t: float, l: RefCounted) -> void:
	for i in noten.keys():
		var e: Array = l.noten[i] if i < l.noten.size() else []
		if e.is_empty() or (l.st[i] == 1 and not l.haelt.values().has(i)) or t - float(e[0]) > 240.0 + (e[2] if l.haelt.values().has(i) else 0):
			noten[i].queue_free()
			noten.erase(i)
	var i: int = maxi(0, l.i0 - 3)
	while i < l.noten.size() and l.noten[i][0] - t < VOR_MS:
		if not noten.has(i) and l.st[i] != 1 and t - l.noten[i][0] < 200.0:
			noten[i] = _note(l.noten[i])
		i += 1
	for k in noten:
		var e: Array = l.noten[k]
		var n: Node3D = noten[k]
		var haelt: bool = l.haelt.values().has(k)
		var z := weit(e[0], t)
		n.position = Vector3(0, 0.012, minf(z, -LINIE) if haelt else z)
		n.scale = Vector3.ONE * clampf((HINTEN + 0.35 + z) * 2.5, 0.05, 1.0)
		if z > -0.02:  # verpasst: rutscht vorne herunter
			n.position.y -= (z + 0.02) * 1.6
		var s: Node3D = n.get_node_or_null("Streif")
		if s:
			var lang: float = (weit(e[0], 0.0) - weit(e[0] + e[2], 0.0)) if not haelt else maxf(0.02, n.position.z - weit(e[0] + e[2], t))
			lang = minf(lang, maxf(0.02, HINTEN + n.position.z))
			s.scale.z = lang
			s.position.z = -lang * 0.5
			for m in n.get_children():
				if m != s and haelt:
					m.visible = false


func _note(e: Array) -> Node3D:
	var n := Node3D.new()
	hals.add_child(n)
	for s in [e[1], e[4]]:
		if s >= 0:
			_teil(n, ("Gold%d" if e[3] else "Scheibe%d") % s, Vector3(SAITE[s], 0, 0))
	if e[4] >= 0:
		fk.kiste(n, Vector3(absf(SAITE[e[1]] - SAITE[e[4]]), 0.03, 0.05), Vector3((SAITE[e[1]] + SAITE[e[4]]) * 0.5, 0.035, 0), Color(0.93, 0.78, 0.55))
	if e[2] > 0:
		var st := MeshInstance3D.new()
		st.name = "Streif"
		var b := BoxMesh.new()
		b.size = Vector3(0.12, 0.03, 1.0)
		st.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_color = GOLD if e[3] else FARBEN[e[1]]
		m.emission_enabled = true
		m.emission = m.albedo_color * 0.35
		st.material_override = m
		st.position = Vector3(SAITE[e[1]], 0.02, 0)
		n.add_child(st)
	return n


## Runde 215: beim freien Spielen fliegt der Ton als Scheibe zur Band
func werfen(s: int) -> void:
	var n := Node3D.new()
	n.position = Vector3(SAITE[s], 0.05, -LINIE)
	hals.add_child(n)
	_teil(n, "Scheibe%d" % s, Vector3.ZERO)
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "position:z", -HINTEN - 1.2, 0.5)
	tw.tween_property(n, "position:y", 1.1, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(n, "scale", Vector3.ONE * 0.3, 0.5)
	tw.chain().tween_callback(n.queue_free)


func _buende(t: float, sch: PackedInt32Array) -> void:
	var i := 0
	var n := sch.size() / 4
	if n > 0:
		i = preload("res://bandsatz.gd").schlag_nr(sch, int(t))
	var da := 0
	var eins := 0
	for j in range(i, mini(i + BUENDE, n)):
		if sch[j * 4] - t < VOR_MS and sch[j * 4] - t > -200.0:
			var wo := Transform3D(Basis(), Vector3(0, 0.012, weit(sch[j * 4], t)))
			buende[0].set_instance_transform(da, wo)
			da += 1
			if sch[j * 4 + 2] == 1:
				buende[1].set_instance_transform(eins, wo)
				eins += 1
	buende[0].visible_instance_count = da
	buende[1].visible_instance_count = eins


func leeren() -> void:
	for i in noten:
		noten[i].queue_free()
	noten.clear()
