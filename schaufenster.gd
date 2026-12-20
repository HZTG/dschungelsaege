extends Node
## Update 82 "Welt statt Fenster" (Adrian: "ich will schon das man den shop richtig sieht ... so herzlos überall nur gui"):
## Ueber jedem Laden schwebt das naechste Angebot als Schaufenster: die naechste Axt in 3D, sonst das Bild des Upgrades,
## darunter Preis und was es bringt. Kann man es bezahlen, leuchtet es golden und huepft. Beim Kauf springt es hoch und dreht sich.

var main: Node
var headless := false
const LAEDEN := ["schmiede", "rucksack", "muehle", "garage", "erfinder"]
const KAUF := {"tool": "schmiede", "bag": "rucksack", "mill": "muehle", "magnet": "garage", "upg": "erfinder"}
var fenster := {}   # laden -> {root, mesh, sprite, lbl, key, jump}
var acc := 0.0


func _ready() -> void:
	headless = DisplayServer.get_name() == "headless"


func _bauen(k: String) -> void:
	if not main.station_pos.has(k):
		return
	var sp: Vector3 = main._flat(main.station_pos[k])
	var zum_camp: Vector3 = (main._flat(main.SPAWN) - sp).normalized()
	var root := Node3D.new()
	main.add_child(root)
	root.global_position = sp + zum_camp * 4.6 + Vector3(0, 4.0, 0)
	var spr := Sprite3D.new()
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.pixel_size = 0.02
	spr.shaded = false
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	root.add_child(spr)
	var mi := MeshInstance3D.new()
	root.add_child(mi)
	var lb: Label3D = main._label("", Vector3(0, -1.4, 0), root, 56)
	lb.visibility_range_end = 40.0
	var ring := MeshInstance3D.new()
	ring.mesh = main._cyl(0.8, 0.8, 0.04, 20)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(1, 0.8, 0.3, 0.0)
	ring.material_override = rm
	ring.position.y = -0.95
	root.add_child(ring)
	root.visible = false
	fenster[k] = {"root": root, "mesh": mi, "spr": spr, "lbl": lb, "key": "", "jump": 0.0, "ring": rm, "kann": false}


## [Bild oder Mesh, Titel, Preis] oder [] wenn es nichts mehr gibt
func angebot(k: String) -> Array:
	var m = main
	match k:
		"schmiede":
			if m.tool_level >= m.up_cap():
				return []
			var nxt: int = mini((m.tool_level + 1) / 5, m.TOOL_TIERS.size() - 1)
			return ["mesh:Tool%d" % nxt, "%s Stufe %d" % [m.TOOL_TIERS[nxt].name, m.tool_level + 2], m.tool_price()]
		"rucksack":
			if m.bag_level >= m.up_cap():
				return []
			return ["st_rucksack", "Rucksack: %d → %d Holz" % [m.bag_cap(), m.bag_cap() + 2], m.bag_price()]
		"muehle":
			if m.mill_level >= m.up_cap():
				return []
			return ["st_muehle", "Holzpreis x%.1f → x%.1f" % [m.mill_mult(), m.mill_mult_at(m.mill_level + 1)], m.mill_price()]
		"garage":
			if m.magnet_level >= mini(10, m.up_cap()):
				return []
			return ["st_werkstatt", "Magnet %d m → %d m" % [int(m.magnet_r()), int(m.magnet_r() + 1.6)], m.magnet_price()]
		"erfinder":
			var best := ""
			for u in m.UPGRADES:
				if m.upg_lock(u) == "" and (best == "" or m.upg_price(u) < m.upg_price(best)):
					best = u
			if best == "":
				return []
			return [str(m.UPGRADES[best][3]), "%s Stufe %d" % [m.UPGRADES[best][1], m.u(best) + 1], m.upg_price(best)]
	return []


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game:
		return
	if fenster.is_empty():
		for k in LAEDEN:
			_bauen(k)
	acc -= delta
	var neu := acc <= 0.0
	if neu:
		acc = 0.5
	var t := Time.get_ticks_msec() * 0.001
	for k in fenster:
		var f: Dictionary = fenster[k]
		var root: Node3D = f.root
		if neu:
			_auffrischen(k, f)
		if not root.visible:
			continue
		f.jump = maxf(0.0, float(f.jump) - delta)
		var j: float = sin(float(f.jump) / 0.8 * PI) * 1.2 if f.jump > 0.0 else 0.0
		var hops := absf(sin(t * 3.2)) * 0.12 if f.kann else sin(t * 1.3) * 0.05
		var bild: Node3D = f.mesh if (f.mesh as MeshInstance3D).mesh != null else f.spr
		bild.position.y = hops + j
		bild.rotation.y = t * 0.9 + (TAU * (1.0 - float(f.jump) / 0.8) if f.jump > 0.0 else 0.0)
		(f.ring as StandardMaterial3D).albedo_color.a = (0.35 + 0.2 * sin(t * 4.0)) if f.kann else 0.0


func _auffrischen(k: String, f: Dictionary) -> void:
	var a := angebot(k)
	var root: Node3D = f.root
	root.visible = not a.is_empty() and main.local_player != null and main.local_player.global_position.distance_to(root.global_position) < 45.0
	if a.is_empty():
		return
	var key := str(a[0])
	if key != f.key:
		f.key = key
		var mi: MeshInstance3D = f.mesh
		var spr: Sprite3D = f.spr
		if key.begins_with("mesh:"):
			mi.mesh = main.glb_mesh("res://models/werkzeug.glb", key.substr(5))
			mi.scale = Vector3.ONE * 2.2
			spr.texture = null
		else:
			mi.mesh = null
			spr.texture = main.icon_tex(key)
	f.kann = main.money >= float(a[2])
	var lb: Label3D = f.lbl
	lb.text = "%s\n%s%s" % [a[1], main.fmt(float(a[2])), "  ✓ kaufbar!" if f.kann else ""]
	lb.modulate = Color(0.6, 1, 0.5) if f.kann else Color(1, 0.95, 0.8)
	var spr2: Sprite3D = f.spr
	spr2.modulate = Color(1.25, 1.15, 0.85) if f.kann else Color(0.85, 0.85, 0.85)


## aus main.buy_fx: das Schaufenster springt und dreht sich
func kauf(kind: String) -> void:
	var k: String = KAUF.get(kind, "")
	if fenster.has(k):
		fenster[k].jump = 0.8
		acc = 0.0
