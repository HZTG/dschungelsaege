extends Node3D
## Runde 212: die Bühne hinter dem Hauptmenü. Eine Lichtung im echten Wald von Zone 2: Lagerfeuer, dein Holzfäller spaltet Scheite,
## ein Affe schaut vom Baumstumpf zu. Bäume, Kraut und Boden gehören der Welt, hier stehen nur ein paar Dinge dazu.
## Das Licht richtet sich nach der Uhr draußen. Geht das Spiel los, räumt main sie weg.

const ORT := Vector3(114.34, 0, 319.35)   # hier steht die Kamera, sie schaut nach -Z. frei() prüft im Selbsttest, ob kein Baum im Bild steht
const FEUER := Vector3(0.5, 0, -8.2)
const KLOTZ := Vector3(1.75, 0, -6.1)
const ICH := Vector3(2.7, 0, -6.55)
const AFFE := Vector3(4.75, 0, -8.5)
const SCHLAEGE := 3                        # so viele Hiebe braucht ein Scheit
const KNACK_S := 1.05                      # Sekunden je Hieb
const PAUSE_S := 2.6                       # danach liegt es da und ein neuer kommt
const TAGESZEIT := [[5, 0.228], [10, 0.765], [21, 0.86]]   # ab Stunde -> day_time. Runde 218 (Adrian: "das helle im Menü gefällt mir nicht"): nie heller als Dämmerung

var main: Node
var ich: Node3D
var kam: Camera3D
var affe := {"parts": {}, "vis": null, "hop": 2.0, "sitzt": 0.0}
var scheit: MeshInstance3D
var haelften := []
var t := 0.0
var hieb := 0
var hub_vor := 0.0
var pause := 2.4           # am Anfang winkt er erst
var kraut_t := 0.0
var schwenk := 0.0         # 1 = eine Tafel ist offen, das Bild rückt zur Seite


static func tageszeit(stunde: int) -> float:
	var d: float = TAGESZEIT[-1][1]
	for z in TAGESZEIT:
		if stunde >= z[0]:
			d = z[1]
	return d


func bauen() -> void:
	position = ORT
	set_meta("perf", true)  # sonst blendet perf_tune am Handy nach ein paar Sekunden Arme, Beine und den Affen aus
	main.add_child(self)
	main._campfire(FEUER, self)
	main.eigenklang.dauer("l_feuer", self, FEUER, -7.0)
	for s in [[FEUER + Vector3(-2.1, 0.25, 0.3), 1.2], [FEUER + Vector3(0.2, 0.25, -2.3), 0.05]]:  # Sitzstämme
		_ding(main.log_mesh, s[0], Vector3(0, s[1], PI / 2), Vector3(1.2, 1.5, 1.2), main.log_mat)
	for i in 6:  # der Stapel hinter ihm
		var reihe := 0 if i < 3 else (1 if i < 5 else 2)
		_ding(main.log_mesh, Vector3(6.7 + (i - [0, 3, 5][reihe]) * 0.52 + reihe * 0.26, 0.25 + reihe * 0.44, -7.2), Vector3(PI / 2, 0, 0), Vector3.ONE, main.log_mat)
	var stumpf: Mesh = main.glb_mesh("res://models/platz.glb", "Stumpf")
	_ding(stumpf, KLOTZ, Vector3(0, 0.5, 0), Vector3(0.62, 0.7, 0.62))
	_ding(stumpf, AFFE, Vector3(0, 2.0, 0), Vector3(0.8, 0.85, 0.8))
	scheit = _ding(main.log_mesh, KLOTZ + Vector3(0, 0.9, 0), Vector3.ZERO, Vector3(0.8, 0.44, 0.8), main.log_mat)
	for s in [-1.0, 1.0]:
		haelften.append(_ding(main.glb_mesh("res://models/handwerk.glb", "MeilerScheit"), KLOTZ, Vector3.ZERO, Vector3.ONE))
	haelften.map(func(h): h.visible = false)
	_affe()
	ich = main.Player.new()
	ich.main = main
	ich.peer_id = -7
	ich.position = ICH
	ich.yaw = main._yaw_to(ICH, KLOTZ + Vector3(-0.1, 0, 0))
	ich.target_yaw = ich.yaw
	add_child(ich)
	ich.collision_layer = 0
	ich.emote_kind = "wink"
	ich.emote_t = 3.0
	ich.name_label.get_parent().visible = false  # sein Name steht schon auf der Tafel daneben
	if not main.mobile:  # Feuerschein im Gesicht, auch am Tag
		var schein := OmniLight3D.new()
		schein.light_color = Color(1, 0.72, 0.4)
		schein.light_energy = 2.4
		schein.omni_range = 7.0
		schein.position = Vector3(0.9, 1.6, -4.6)
		add_child(schein)
	kam = Camera3D.new()
	add_child(kam)
	kam.fov = 46.0
	kam.current = true
	main.day_time = tageszeit(Time.get_datetime_dict_from_system().hour)
	for dx in [-0.5, 0.0, 0.5]:  # was gleich im Bild ist, sofort; den Rest stellt der Wald nach und nach hin
		var k := Vector2i(floori((ORT.x + dx * 30.0) / main.CHUNK), floori((ORT.z - 12.0) / main.CHUNK))
		if main.chunk_trees.has(k) and not main.chunk_vis.has(k):
			main._build_chunk(k)
	bild(0.0)


func _ding(mesh: Mesh, p: Vector3, dreh: Vector3, gr: Vector3, stoff: Material = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = stoff
	m.position = p
	m.rotation = dreh
	m.scale = gr
	add_child(m)
	return m


func _affe() -> void:
	var n := Node3D.new()
	n.position = AFFE + Vector3(0, 0.62, 0)
	n.rotation.y = main._yaw_to(AFFE, KLOTZ + Vector3(-1.5, 0, 2.0))
	add_child(n)
	affe.vis = Node3D.new()
	n.add_child(affe.vis)
	for pn in ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"]:
		var m := MeshInstance3D.new()
		m.mesh = main.glb_mesh("res://models/affe.glb", pn)
		m.position = main.glb_pos("res://models/affe.glb", pn)
		affe.vis.add_child(m)
		affe.parts[pn] = m
	main._monkey_hat(affe.parts.AffeKopf)


## Jedes Bild aus main._animate_menu
func bild(delta: float) -> void:
	t += delta
	_kamera(delta)
	_hacken(delta)
	main.affen.rast(affe, delta)
	if ich.hub < -0.4 and scheit.visible:  # zuckt bei jedem Hieb
		affe.parts.AffeKopf.rotation.x = -0.25
	if kraut_t >= 0.0:  # das Kraut wächst erst nach und nach ins Bild: dort weg, wo etwas steht
		kraut_t += delta
		if kraut_t > 0.8:
			kraut_t = 0.01 if t < 14.0 else -1.0
			for p in [[FEUER, 1.7], [KLOTZ, 1.3], [ICH, 0.9], [AFFE, 1.1], [Vector3(7.2, 0, -7.2), 1.2], [Vector3(0, 0, -1.0), 2.6]]:
				main.anfang._busch_weg(ORT + p[0], p[1])


func _kamera(delta: float) -> void:
	schwenk = move_toward(schwenk, 1.0 if main.startmenu.seite != "" else 0.0, delta * 1.6)
	var s := smoothstep(0.0, 1.0, schwenk)
	var an := 1.0 - pow(1.0 - clampf(t / 3.2, 0.0, 1.0), 3.0)  # am Anfang einmal heran
	var breit: float = clampf(main.ui_root.size.x / maxf(main.ui_root.size.y, 1.0), 1.3, 2.4)
	kam.position = Vector3(sin(t * 0.11) * 0.55, 1.75 + sin(t * 0.17) * 0.12 + (1.0 - an) * 1.3, 0.5 + (1.0 - an) * 2.4)
	kam.look_at(ORT + Vector3(0.75 - s * (4.4 if main.mobile else 1.6) + (1.1 if main.mobile else (1.78 - breit) * 0.8), 1.75, -7.0), Vector3.UP)


func _hacken(delta: float) -> void:
	pause -= delta
	ich.chopping = pause <= 0.0
	ich.cd_t = 9.0
	ich.cd_bild = KNACK_S
	if pause > 0.0:
		if haelften[0].visible:
			var u := PAUSE_S - pause
			for i in 2:
				var s := -1.0 if i == 0 else 1.0
				var f := minf(u * 1.7, 1.0)
				haelften[i].position = KLOTZ + Vector3(s * (0.12 + f * 0.75), 0.9 * (1.0 - f * f) + sin(f * PI) * 0.35 + 0.1, 0.15 * s)
				haelften[i].rotation = Vector3(0, 0.4 * s, PI / 2 - s * f * 1.5)
				haelften[i].scale = Vector3(0.78, 1.2, 1.2) * clampf((pause - 0.5) * 3.0, 0.01, 1.0)
			if pause < 0.5:
				haelften.map(func(h): h.visible = false)
		elif pause < 0.45 or t < 2.4:
			scheit.visible = true
			scheit.scale = Vector3(0.8, 0.44, 0.8) * clampf((0.45 - pause) * 4.0 if t > 2.4 else 1.0, 0.01, 1.0)
	var trifft: bool = ich.hub < -0.4 and hub_vor >= -0.4 and ich.chopping
	hub_vor = ich.hub
	if not trifft:
		return
	main.chips(ORT + KLOTZ + Vector3(0, 1.0, 0), Color(0.9, 0.7, 0.42), 7)
	hieb += 1
	if hieb >= SCHLAEGE:
		hieb = 0
		pause = PAUSE_S
		scheit.visible = false
		haelften.map(func(h): h.visible = true)


## Selbsttest: neue Wege oder Orte können Bäume verschieben. Dann braucht die Lichtung einen neuen Platz
static func selbsttest(m: Node) -> Array:
	for i in m.t_pos.size():
		var p: Vector3 = m.tree_pos(i) - ORT
		if p.z < 1.5 and p.z > -10.0 and absf(p.x) < 0.5 * maxf(-p.z, 0.0) + 2.4 + m.tree_r(i):
			return ["Menü-Bühne: ein Baum steht im Bild bei %s" % p]
	return [] if tageszeit(3) == tageszeit(23) and range(24).all(func(h): return cos(tageszeit(h) * TAU) > 0.05) else ["Menü-Bühne: Tageszeit"]
