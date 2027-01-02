extends Node
## Update 106 Hände in Ich-Sicht (Adrian Q16: "alle"): Essen (Frucht zum Mund, Bissen), Kaufen (Münzen aus der Hand,
## Ware nehmen), Bauen und Werkbank (linke Hand hält den Nagel, rechts schlägt der Hammer aus player.gd), Tragen
## (Stamm auf der Schulter, Schubkarre, Riesenstamm). Rechte Hand mit Werkzeug bleibt in player.gd (view_pivot).
## Hand-Modelle: models/drehtisch.glb (HandGriff/HandOffen, 5x groß, Finger nach -Z, Handfläche unten, Daumen -X).

var main: Node
var headless := DisplayServer.get_name() == "headless"
const HANDS := "res://models/drehtisch.glb"
const FOTO := "res://models/fotokamera.glb"
const HS := 0.17  # Hand-Modelle auf echte Größe
const ESS_DAUER := 1.15
const KAUF_DAUER := 1.5
const WURF_DAUER := 0.32

var rig: Node3D            # hängt an der Kamera des eigenen Spielers
var l_griff: MeshInstance3D
var l_offen: MeshInstance3D
var r_griff: MeshInstance3D  # zweite rechte Hand: nur beim Tragen mit beiden Händen
var frucht: MeshInstance3D
var frucht_gr := 0.13
var muenzen: Array = []
var paket: MeshInstance3D
var nagel: MeshInstance3D
var stamm: MeshInstance3D   # getragener Stamm auf der linken Schulter
var anim := ""             # "essen" / "kaufen" / "wurf" / ""
var at := 0.0
var bissen := 0
var klang := 0             # wie viele Münzen schon geklimpert haben
var farbe := Color.WHITE   # Krümel beim Abbeißen
var foto: Node3D           # alte Kamera (art/fotokamera.py) beim Fotografieren
var foto_teile := {}
var foto_hoch := 0.0       # 0 unten, 1 vor dem Gesicht
var foto_klick := 99.0     # Sekunden seit dem Auslösen
var foto_weg := false      # genau im Bild: Kamera und Hände sind nicht mit drauf
var trage := ""            # "riese" / "karre" / "rucksack" / ""
var trage_acc := 0.0
var bau_nach := 0.0        # Nagel-Hand bleibt kurz nach dem letzten Schlag
var frei_t := -1.0         # nur für Kontrollbilder: Zeit anhalten


## Basis einer Hand: b dreht die (rechte) Hand, mirror macht eine linke daraus
static func hand_basis(b: Basis, mirror: bool) -> Basis:
	return b * Basis.from_scale(Vector3(-HS if mirror else HS, HS, HS))


func neue_hand(griff: bool, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(HANDS, "HandGriff" if griff else "HandOffen")
	mi.visible = false
	parent.add_child(mi)
	_faerbbar(mi)
	# der Ärmel reicht bis aus dem Bild und zeigt zum Ellbogen (auf dem PC erst seit Update 214: dort endete er beim Schlag mitten in der Luft)
	var arm := MeshInstance3D.new()
	_aermel(mi.mesh)
	mi.mesh = _ohne_aermel(mi.mesh)
	arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(arm)
	_faerbbar(mi)
	arm.mesh = _arm()
	arm.add_to_group("ich_arm")
	return mi


# ---------------------------------------------------------------- Runde 218: Haut, Ärmel und Handschuh wie bei der eigenen Figur

const BAU := preload("res://figurbau.gd")
var stoffe := {}   # Name -> eigener Stoff, alle Hände teilen ihn


func _faerbbar(mi: MeshInstance3D) -> void:
	for i in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(i) as BaseMaterial3D
		if sm == null:
			continue
		if not stoffe.has(sm.resource_name):
			stoffe[sm.resource_name] = sm.duplicate()
		mi.set_surface_override_material(i, stoffe[sm.resource_name])


## look._apply ruft das, wenn sich mein Aussehen ändert
func faerben(p: Node) -> void:
	var f := BAU.armfarben(p.aussehen)
	for z in [["Plaid", f[0]], ["PlaidDark", f[1]], ["Skin", f[2]], ["Nail", f[2].lightened(0.2)], ["ArmHair", f[3]]]:
		if stoffe.has(z[0]):
			stoffe[z[0]].albedo_color = z[1]
	# Runde 222: ist der Unterarm frei, sieht man ihn auch in der Ich-Sicht, mit Tattoo
	var a: Dictionary = p.aussehen
	arm_haut = f[4]
	arm_frei = BAU.L.arm_frei(a)
	var tat: Array = [a.tat, a.tat_f, BAU.L.wert(a, "tg")] if arm_frei > 0 and int(a.get("tat", -1)) >= 0 and BAU.L.wert(a, "tp") == 0 else []
	if tat != arm_tat:
		arm_tat = tat
		arme.clear()
	for arm in get_tree().get_nodes_in_group("ich_arm"):
		arm.mesh = _arm()
	if stoffe.has("Arm"):
		stoffe.Arm.albedo_color = arm_haut


var aermel: ArrayMesh
func _aermel(hand: Mesh) -> ArrayMesh:
	if aermel == null:
		aermel = ArrayMesh.new()
		for i in 2:  # Plaid und PlaidDark, die ersten beiden Farben der Hand
			var st := SurfaceTool.new()
			for k in [0.0, 1.0, 2.0]:
				st.append_from(hand, i, Transform3D(Basis.from_scale(Vector3(1.0 - 0.14 * k, 1.0 - 0.14 * k, 1.0)), Vector3(0, 0, k)))
			st.set_material(hand.surface_get_material(i))
			st.commit(aermel)
	return aermel


# ---------------------------------------------------------------- Runde 222: nackter Unterarm mit Tattoo

const ARM := [[0.25, 0.0, 0.05], [0.28, 0.12, 0.05], [0.36, 0.2, 0.05], [0.5, 0.25, 0.05], [0.75, 0.262, 0.035], [1.25, 0.285, 0.045], [3.2, 0.31, 0.05]]   # hinter der Hand: [wie weit, Dicke, Höhe der Mitte]. Vorn rund um den Drehpunkt in ellbogen(), sonst steht beim Zuschlagen ein Armstumpf heraus
const TAT_WINKEL := [2.3, 4.9]   # Mitte vom Tattoo: oben, etwas zum Daumen hin. Und innen, sonst sieht man es mit offener Hand nie
const TAT_ORT := 0.72
var arm_haut := Color.WHITE
var arm_frei := 0            # wie lookliste.arm_frei
var arm_tat := []            # [Motiv, Farbe, Größe], leer = keins zu sehen
var arme := {}               # arm_frei -> fertiges Netz


func _arm() -> ArrayMesh:
	if arm_frei == 0:
		for i in 2:
			aermel.surface_set_material(i, stoffe[["Plaid", "PlaidDark"][i]])
		return aermel
	if not arme.has(arm_frei):
		if not stoffe.has("Arm"):
			stoffe["Arm"] = stoffe.Skin.duplicate()
			stoffe.Arm.albedo_color = arm_haut
		var am := ArrayMesh.new()
		if arm_frei == 1:   # der Ärmel beginnt weiter hinten
			for i in 2:
				var st := SurfaceTool.new()
				st.append_from(aermel, i, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.75)))
				st.set_material(stoffe[["Plaid", "PlaidDark"][i]])
				st.commit(am)
		_rohr(am, 0.0, TAU, 12, ARM[0][0], ARM[-1][0] if arm_frei == 2 else 1.3, 0.0, stoffe.Arm)   # unter dem Ärmel ist Schluss
		if not arm_tat.is_empty():
			var m := StandardMaterial3D.new()
			m.albedo_texture = BAU.tattoo_bild(arm_tat[0], arm_tat[1])
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			var halb := lerpf(0.17, 0.27, arm_tat[2] / 100.0)
			for w in TAT_WINKEL:
				_rohr(am, w - halb / 0.255, w + halb / 0.255, 8, TAT_ORT - halb, TAT_ORT + halb, 0.009, m)
		arme[arm_frei] = am
	return arme[arm_frei]


## Ein Stück Unterarm-Haut von Winkel w0 bis w1 (0 = +X, PI / 2 = oben), z0 bis z1
func _rohr(am: ArrayMesh, w0: float, w1: float, n: int, z0: float, z1: float, plus: float, stoff: Material) -> void:
	var zs := [z0] + ARM.map(func(r): return r[0]).filter(func(z): return z > z0 and z < z1) + [z1]
	var punkt := func(i: int, z: float) -> Vector3:
		var k := 1
		while k < ARM.size() - 1 and z > ARM[k][0]:
			k += 1
		var t := clampf((z - ARM[k - 1][0]) / (ARM[k][0] - ARM[k - 1][0]), 0.0, 1.0)
		var w := lerpf(w0, w1, float(i) / n)
		# auf den Kanten vom 12-Eck bleiben, sonst taucht das Tattoo in die flachen Seiten
		var eck := cos(PI / 12.0) / cos(fposmod(w, PI / 6.0) - PI / 12.0)
		var r := lerpf(ARM[k - 1][1], ARM[k][1], t) * eck + plus
		return Vector3(cos(w) * r, sin(w) * r + lerpf(ARM[k - 1][2], ARM[k][2], t), z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1 if plus == 0.0 else 0)
	for j in zs.size() - 1:
		for i in n:
			for e in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var z: float = zs[j + e[1]]
				st.set_uv(Vector2(1.0 - float(i + e[0]) / n, (z - z0) / (z1 - z0)))
				st.add_vertex(punkt.call(i + e[0], z))
	st.generate_normals()
	st.set_material(stoff)
	st.commit(am)


var nackt := {}  # Hand -> dieselbe ohne Ärmel
func _ohne_aermel(hand: Mesh) -> ArrayMesh:
	if not nackt.has(hand):
		var am := ArrayMesh.new()
		for i in range(2, hand.get_surface_count()):
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, preload("res://flaechen.gd").lies(hand, i))
			am.surface_set_material(i - 2, hand.surface_get_material(i))
		nackt[hand] = am
	return nackt[hand]


## Der Ellbogen bleibt unten aus dem Bild (Ort vor der Kamera). Sonst liegt der Arm quer unter den Knöpfen
func ellbogen(hand: Node3D, ort: Vector3) -> void:
	var knick := Vector3(0, 0.05, 0.5)  # Ende vom nackten Unterarm
	var auge := hand.get_parent_node_3d()   # das Gestell gleich unter der Kamera, es ist verkleinert (player.NAH)
	while not auge.get_parent() is Camera3D:
		auge = auge.get_parent_node_3d()
	var hin: Vector3 = (hand.global_transform.affine_inverse() * (auge.global_transform * ort) - knick).normalized()
	var b := Basis(Quaternion(Vector3.BACK, hin))
	(hand.get_child(0) as Node3D).transform = Transform3D(b, knick - b * knick)


func _bauen(cam: Camera3D) -> void:
	rig = Node3D.new()
	rig.name = "HaendeRig"
	rig.scale = Vector3.ONE * main.local_player.NAH
	cam.add_child(rig)
	l_griff = neue_hand(true, rig)
	l_offen = neue_hand(false, rig)
	r_griff = neue_hand(true, rig)
	frucht = MeshInstance3D.new()
	frucht.visible = false
	rig.add_child(frucht)
	var gold: StandardMaterial3D = main._mat(Color(1.0, 0.8, 0.25))
	gold.metallic = 0.8
	main.metall_handy(gold)
	for i in 4:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.016
		cm.bottom_radius = 0.016
		cm.height = 0.006
		cm.radial_segments = 8
		m.mesh = cm
		m.material_override = gold
		m.visible = false
		rig.add_child(m)
		muenzen.append(m)
	paket = _klotz(Vector3(0.09, 0.06, 0.07), Color(0.72, 0.52, 0.3))
	var schnur := _klotz(Vector3(0.094, 0.064, 0.012), Color(0.35, 0.2, 0.1), paket)
	schnur.visible = true
	nagel = _klotz(Vector3(0.008, 0.07, 0.008), Color(0.55, 0.56, 0.6))
	var kopf := _klotz(Vector3(0.02, 0.005, 0.02), Color(0.5, 0.5, 0.55), nagel)
	kopf.position.y = 0.035
	kopf.visible = true
	stamm = MeshInstance3D.new()
	stamm.mesh = main.log_mesh
	stamm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stamm.visible = false
	rig.add_child(stamm)
	foto = foto_bauen(rig, foto_teile)


## Die alte Kamera mit beweglichem Knopf, Kurbel und Birne (auch für die Figur, fotos.gd)
func foto_bauen(parent: Node, teile := {}) -> Node3D:
	var n := Node3D.new()
	n.name = "FotoKamera"
	parent.add_child(n)
	for k in ["FotoKamera", "FotoAusloeser", "FotoKurbel", "FotoBirne"]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(FOTO, k)
		mi.position = main.glb_pos(FOTO, k)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		teile[k] = mi
	return n


## Kamera hochnehmen, halten, auslösen: Knopf runter, Birne blitzt, Kasten ruckt, danach dreht die Kurbel den Film weiter
func _foto(delta: float, bob: float) -> void:
	foto_klick += delta
	var h := smoothstep(0.0, 1.0, foto_hoch)
	var ruck := sin(clampf(foto_klick / 0.16, 0.0, 1.0) * PI)
	foto.visible = true
	foto.position = Vector3(0.02, lerpf(-0.95, -0.4, h) + bob * 0.4 + ruck * 0.012, -0.62 + ruck * 0.03)
	foto.rotation = Vector3(lerpf(-0.7, 0.1, h) + ruck * 0.05, 0.1, 0.0)
	(foto_teile.FotoAusloeser as Node3D).position.y = main.glb_pos(FOTO, "FotoAusloeser").y - 0.01 * ruck
	(foto_teile.FotoKurbel as Node3D).rotation.x = -TAU * 2.0 * smoothstep(0.25, 0.85, foto_klick)
	(foto_teile.FotoBirne as Node3D).scale = Vector3.ONE * (1.0 + 1.6 * (1.0 - smoothstep(0.0, 0.2, foto_klick)))
	var kurbelt := smoothstep(0.15, 0.25, foto_klick) * (1.0 - smoothstep(0.85, 1.0, foto_klick))
	var x := foto.transform
	_zeige(l_griff, x * Vector3(-0.165, -0.03, 0.0), foto.basis * _faust(true, 0.0, -0.15, 0.0))
	_zeige(r_griff, x * Vector3(0.165, -0.02 + sin(foto_klick * 21.0) * 0.03 * kurbelt, 0.0 + cos(foto_klick * 21.0) * 0.03 * kurbelt), foto.basis * _faust(false, 0.0, 0.15, 0.0))


func _klotz(size: Vector3, c: Color, parent: Node = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	var mat: StandardMaterial3D = main._mat(c)
	main.pixelize_mat(mat, 0.6)
	m.material_override = mat
	m.visible = false
	(parent if parent else rig).add_child(m)
	return m


func _ego() -> Camera3D:
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp) or lp.cam == null or not lp.first_person or not lp.cam.current:
		return null
	return lp.cam


# ---------------------------------------------------------------- Auslöser

## aus look.essen (hotbar.gd, Rucksack): Frucht zum Mund führen und zweimal abbeißen
func essen(item: String) -> void:
	if headless:
		return
	var cam := _ego()
	if cam == null:
		return
	if rig == null or rig.get_parent() != cam:
		_neu_an(cam)
	main.item_modell(frucht, item, 0.13)
	frucht_gr = frucht.scale.x
	farbe = main.ITEMS[item].color if main.ITEMS.has(item) else Color(0.8, 0.5, 0.3)
	anim = "essen"
	at = 0.0
	bissen = 0


## Host -> Käufer: Münzen aus der Hand geben, Ware nehmen
@rpc("authority", "call_local", "reliable")
func kauf(_kind: String) -> void:
	if main.touch:
		main.touch.spueren("kauf")
	if headless or (main.schmiede2 and main.schmiede2.aktiv()):
		return
	var cam := _ego()
	if cam == null:
		return
	if rig == null or rig.get_parent() != cam:
		_neu_an(cam)
	anim = "kaufen"
	at = 0.0
	klang = 0


## aus wurf.gd: linke Hand schleudert einen Stamm nach vorn
func wurf() -> void:
	var cam := _ego()
	if headless or cam == null or anim in ["essen", "kaufen"]:
		return
	if rig == null or rig.get_parent() != cam:
		_neu_an(cam)
	anim = "wurf"
	at = 0.0


## aus halle.gd: linke Hand zieht den Hebel ("hebel") oder drückt und greift ("knopf")
func greifen(art: String) -> void:
	if anim == "":
		wurf()
		if anim == "wurf":
			anim = art


func _neu_an(cam: Camera3D) -> void:
	if rig and is_instance_valid(rig):
		rig.queue_free()
	muenzen.clear()
	_bauen(cam)


# ---------------------------------------------------------------- Ablauf

var axt_vorher := false   # Axt in der Hand war zu sehen, bevor eine Szene ihre eigene Kamera nahm
var fremd := false


## Szenen mit eigener Kamera (Schmiede, Ausbau, Film) haben eigene Hände: die normale Hand mit Axt gehört dann weg
func _fremde_kamera() -> void:
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp) or not lp.is_inside_tree():
		return
	var jetzt: bool = not lp.cam.current
	if jetzt and not fremd:
		axt_vorher = lp.view_pivot.visible
	if jetzt:
		lp.view_pivot.visible = false
	elif fremd:
		lp.view_pivot.visible = axt_vorher and lp.first_person
	fremd = jetzt

func _process(delta: float) -> void:
	if headless or main == null or not main.in_game:
		return
	_fremde_kamera()
	var cam := _ego()
	if cam == null:
		if rig and is_instance_valid(rig):
			rig.visible = false
		return
	if rig == null or not is_instance_valid(rig) or rig.get_parent() != cam:
		_neu_an(cam)
	rig.visible = true
	rig.scale = Vector3.ONE * main.local_player.NAH
	for c in rig.get_children():
		(c as Node3D).visible = false
	if main.funktionen and main.funktionen.gitarre.ich_an:  # beide Hände sind an der Gitarre
		return
	if frei_t >= 0.0:
		at = frei_t
	elif anim != "":
		at += delta
	trage_acc -= delta
	if trage_acc <= 0.0:
		trage_acc = 0.2
		trage = _trage_zustand()
	var lp = main.local_player
	var bob: float = sin(lp.walk_t) * 0.015
	var fo: Node = main.funktionen.fotos if main.funktionen else null
	var foto_an: bool = fo != null and fo.oben and fo.modus == 0
	foto_hoch = move_toward(foto_hoch, 1.0 if foto_an else 0.0, delta * 3.5)
	if foto_hoch > 0.0:
		lp.view_pivot.visible = false
		foto_klick = minf(foto_klick, 50.0)
		anim = ""
		if not foto_weg:
			_foto(delta, bob)
		elif foto_hoch >= 1.0:
			foto_klick = 0.0
		return
	if foto_klick < 90.0:  # Kamera ist unten: das Werkzeug kommt wieder in die Hand
		foto_klick = 99.0
		lp.view_pivot.visible = lp.first_person
	match anim:
		"essen":
			_essen(at)
			if at >= ESS_DAUER and frei_t < 0.0:
				anim = ""
			return
		"kaufen":
			_kaufen(at)
			if at >= KAUF_DAUER and frei_t < 0.0:
				anim = ""
			return
		"wurf":
			var vor := smoothstep(0.0, 0.14, at) * (1.0 - smoothstep(0.18, WURF_DAUER, at))
			_zeige(l_offen, Vector3(-0.34, -0.42, -0.4).lerp(Vector3(-0.12, -0.16, -0.72), vor), hand_basis(Basis.from_euler(Vector3(0.3 + vor * 0.7, 0.0, PI)), true))
			if at >= WURF_DAUER:
				anim = ""
			return
		"hebel", "knopf":
			var lang := 0.75 if anim == "hebel" else 0.4
			var hin := smoothstep(0.0, 0.12, at) * (1.0 - smoothstep(lang - 0.2, lang, at))
			var zug := smoothstep(0.12, 0.34, at) * 0.26 if anim == "hebel" else 0.0
			_zeige(l_offen, Vector3(-0.34, -0.42, -0.4).lerp(Vector3(-0.06, -0.12 - zug, -0.74), hin), hand_basis(Basis.from_euler(Vector3(0.3 + hin * 0.9, 0.0, PI)), true))
			if at >= lang:
				anim = ""
			return
	if lp.hammer_t > 0.0:
		bau_nach = 0.5
	bau_nach = maxf(0.0, bau_nach - delta)
	if bau_nach > 0.0:
		_nagel(lp.hammer_t)
		return
	if main.funktionen and lp.hand:
		lp.hand.visible = not main.funktionen.stumpfsitz.axt_weg(lp.peer_id) and not main.hotbar.waffe_dran()
	if main.funktionen and main.funktionen.stumpf.zieht.has(lp.peer_id):  # Update 223: beide Fäuste am Wurzelhaken
		_ziehen(main.funktionen.stumpf.zieht[lp.peer_id][0])
		return
	if trage != "":
		_tragen(bob)


func _ziehen(haken: Node3D) -> void:
	if not is_instance_valid(haken):
		return
	var lang: float = haken.get_child(0).scale.z
	rig.scale = Vector3.ONE   # diese Hände greifen an ein Ding in der Welt
	var dreh := Basis(Quaternion(Vector3.UP, (rig.global_basis.inverse() * haken.global_basis.z).normalized()))
	_zeige(r_griff, rig.to_local(haken.to_global(Vector3(0, 0, lang - 0.1))), dreh * _faust(false, 0.0, 0.0, 0.0))
	_zeige(l_griff, rig.to_local(haken.to_global(Vector3(0, 0, lang - 0.45))), dreh * _faust(true, 0.0, 0.0, 0.0))


func _trage_zustand() -> String:
	var me: int = main._my_id()
	if main.funktionen and main.funktionen.stumpfsitz.ich_sitze():  # Update 223: die Stämme liegen neben dem Stumpf
		return ""
	var h2 = main.holz2
	if h2:
		for id in h2.riesen:
			if (h2.riesen[id].tr as Array).has(me):
				return "riese"
		if h2.schiebe_ich():
			return "karre"
	if int(main.carry.get(me, 0)) > 0 and not (main.funktionen and main.funktionen.stumpfsitz.ich_sitze()):  # Update 223: auf dem Stumpf liegt alles daneben
		return "rucksack"
	return ""


func _zeige(mi: MeshInstance3D, pos: Vector3, b: Basis) -> void:
	mi.visible = true
	mi.position = pos
	mi.basis = b
	for arm in mi.get_children():  # wieder gerade, falls der Ellbogen vorher geknickt war
		arm.transform = Transform3D.IDENTITY


## Faust mit Daumen nach oben (Griff um einen senkrechten Stiel); roll < 0 kippt nach innen
func _faust(links: bool, pitch: float, yaw: float, roll: float) -> Basis:
	var r := Basis.from_euler(Vector3(pitch, yaw, roll + (PI / 2 if links else -PI / 2)))
	return hand_basis(r, links)


func _essen(t: float) -> void:
	var hoch := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.85, ESS_DAUER, t))
	var unten := Vector3(-0.32, -0.5, -0.5)
	var mund := Vector3(-0.05, -0.2, -0.26)
	var p := unten.lerp(mund, hoch)
	var biss := 0.0
	for bt in [0.38, 0.62]:  # zweimal abbeißen: Hand zuckt zum Mund
		var d: float = t - bt
		if d >= 0.0 and d < 0.15:
			biss = sin(d / 0.15 * PI)
	p += Vector3(0.0, 0.01, 0.04) * biss
	_zeige(l_griff, p, _faust(true, 0.3, -0.5 * hoch, 0.2))
	var rest := 1.0
	for bt in [0.4, 0.64]:
		if t >= bt:
			rest -= 0.33
	var nb := int(t >= 0.4) + int(t >= 0.64)
	if nb > bissen:
		bissen = nb
		main.play_sfx("biss", null, -6.0, randf_range(1.1, 1.4))
		main.chips(rig.global_transform * Vector3(-0.02, -0.18, -0.3), farbe, 4)
	frucht.visible = rest > 0.05
	frucht.position = p + Vector3(0.02, 0.0, -0.06)
	frucht.basis = Basis.from_euler(Vector3(0.4, 0.6, 0)).scaled(Vector3.ONE * frucht_gr * rest)


func _kaufen(t: float) -> void:
	# 0-0.45 Hand mit Münzen nach vorn, 0.45-0.8 kippen (Münzen fliegen weg), 0.8-1.5 greifen und Ware heranziehen
	var vor := smoothstep(0.0, 0.45, t)
	var kipp := smoothstep(0.45, 0.65, t)
	var zurueck := smoothstep(0.85, 1.35, t)
	var weg := smoothstep(1.3, KAUF_DAUER, t)
	var p := Vector3(-0.3, -0.48, -0.42).lerp(Vector3(-0.08, -0.22, -0.7), vor)
	if t < 0.8:
		var b := Basis.from_euler(Vector3(0.15, 0.0, PI - kipp * 0.9))  # Handfläche nach oben, dann seitlich kippen
		_zeige(l_offen, p, hand_basis(b, true))
		for i in muenzen.size():
			var m: MeshInstance3D = muenzen[i]
			var flug := clampf((t - 0.5 - i * 0.04) / 0.25, 0.0, 1.0)
			m.visible = flug < 1.0
			m.position = p + Vector3(0.0, 0.035 + i * 0.007, -0.06) + Vector3(0.05, 0.1, -0.35) * flug + Vector3(0, -0.2, 0) * flug * flug
			m.rotation = Vector3(flug * 6.0, 0, 0.3)
		var n := clampi(int((t - 0.5) / 0.06) + 1, 0, muenzen.size()) if t >= 0.5 else 0
		if n > klang:
			klang = n
			main.play_sfx("coin", null, -10.0, randf_range(1.2, 1.6))
		return
	p = Vector3(-0.08, -0.22, -0.7).lerp(Vector3(-0.2, -0.32, -0.42), zurueck).lerp(Vector3(-0.3, -0.6, -0.4), weg)
	_zeige(l_griff, p, _faust(true, 0.2, -0.3, -0.4))
	paket.visible = true
	paket.position = p + Vector3(0.03, 0.03, -0.07)
	paket.rotation = Vector3(0.2, 0.4, 0.0)


func _nagel(hammer_t: float) -> void:
	var schlag: float = sin(hammer_t / 0.35 * PI) if hammer_t > 0.0 else 0.0
	var p := Vector3(-0.14, -0.3, -0.58) + Vector3(0, -0.012, 0) * (1.0 - schlag)  # beim Treffer zuckt die Hand
	_zeige(l_griff, p, _faust(true, -0.2, -0.3, 0.0))
	nagel.visible = true
	nagel.position = p + Vector3(0.035, -0.03, -0.06)
	nagel.rotation = Vector3(0.0, 0.0, 0.15)


func _tragen(bob: float) -> void:
	match trage:
		"riese":  # beide Hände oben am Stamm
			_zeige(l_griff, Vector3(-0.3, 0.12 + bob, -0.5), _faust(true, 1.3, 0.0, 0.0))
			_zeige(r_griff, Vector3(0.3, 0.12 - bob, -0.5), _faust(false, 1.3, 0.0, 0.0))
		"karre":  # beide Hände unten an den Griffen der Schubkarre
			_zeige(l_griff, Vector3(-0.3, -0.42 + bob, -0.58), hand_basis(Basis.from_euler(Vector3(0.1, 0.0, 0.0)), true))
			_zeige(r_griff, Vector3(0.3, -0.42 - bob, -0.58), hand_basis(Basis.from_euler(Vector3(0.1, 0.0, 0.0)), false))
		"rucksack":  # der erste Stamm liegt auf der linken Schulter, die Hand hält ihn; je mehr Holz, desto tiefer
			var me: int = main._my_id()
			var tief := clampf(int(main.carry.get(me, 0)) / 10.0, 0.0, 1.0) * 0.04
			var zs: PackedByteArray = main.carry_z.get(me, PackedByteArray())
			var dreh := Basis.from_euler(Vector3(0.16, -0.14, 0.0))
			var p := Vector3(-0.47, -0.36 - tief + bob * 1.5, -0.42) + (Vector3(0.13, 0, -0.2) if main.mobile else Vector3.ZERO)  # am Handy nicht unter dem Joystick
			_zeige(stamm, p, dreh * Basis.from_euler(Vector3(-PI / 2, 0.0, 0.0)) * Basis.from_scale(Vector3(0.34, 0.62, 0.34)))
			stamm.material_override = main.guete.mat(zs[0] if zs.size() > 0 and zs[0] > 0 else main.unlocked_zone, main.guete.q_von(me, 0))
			_zeige(l_offen, p + dreh * Vector3(-0.02, 0.1, -0.24), dreh * hand_basis(Basis.from_euler(Vector3(0.0, -0.5, -0.4)), true))
			ellbogen(l_offen, Vector3(-0.5, -1.1, -0.75))
