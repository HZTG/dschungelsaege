extends Node
## Update 147 große Hallen (Adrian: "nicht so viele kleine Stationen, sondern mehrere größere", "erkennen, was da passiert"):
## Werkstatt, Holzlager und Markthalle. Die Stationen darin bleiben, was sie sind, jede steht in ihrer eigenen Bucht.
## Am Balken über jeder Bucht hängt ein Brett: Name und was man dort macht. Plätze: lagerplan.gd (HALLEN, PLAN). Modelle: art/werkhallen.py, art/handel.py.

const LP := preload("res://lagerplan.gd")
const HANDEL := "res://models/handel.glb"  # Update 149: Markthalle mit Zeltkuppeln, Luftschiff-Hafen, Riesen-Rucksack (art/handel.py)
const TRAUFE := 4.0
## Update 149: Werkstatt und Lager haben eigene Häuser (art/werkhallen.py)
const GLB2 := "res://models/werkhallen.glb"
const NAH := 60.0  # nur so nah an der Kamera wird etwas bewegt
## Station -> [Name wie im Lagerplan und in den Tipps, was man dort macht]
const BUCHT := {
	"werkbank": ["WERKBANK", "Basteln und Camp ausbauen"], "AxtStaender": ["AXTSTÄNDER", "Axt wechseln und verbessern"],
	"SaegeBank": ["KETTENSÄGENBANK", "Teile einbauen"], "ErzBank": ["ERZBANK", "Spitzhacke verbessern"], "WerkzeugWand": ["WERKZEUGWAND", "Neue Werkzeuge kaufen"],
	"truhe": ["HOLZLAGER", "Holz zum Bauen ablegen"], "RohstoffRegal": ["ROHSTOFFE", "Harz, Kohle und Erz ablegen"], "KarrenStand": ["SCHUBKARREN", "Karre nehmen, mehr tragen"],
	"HolzKurs": ["TAGESANGEBOT", "Dieses Holz bringt heute mehr"], "auktion": ["HOLZAUKTION", "Holz versteigern, mit Glück"],
	"AffenStand": ["AFFENSTAND", "Sachen gegen Affen kaufen"], "Brot": ["BERTAS BROT", "Brot macht dich stärker"],
}

var main: Node
var headless := DisplayServer.get_name() == "headless"
var schilder: Array = []
var blatt: MeshInstance3D  # Riesen-Sägeblatt auf der Werkstatt, dreht sich langsam
var ballon: Node3D
var windsack: Node3D


func bauen() -> void:
	for h in LP.HALLEN:
		var e: Array = LP.HALLEN[h]
		var n := Node3D.new()
		n.name = "Hallenbau_" + h
		n.position = Vector3(e[0], 0, e[1])
		n.rotation.y = deg_to_rad(float(e[2]))
		main.add_child(n)
		if not headless or "--u109check" in OS.get_cmdline_user_args():
			var mi := MeshInstance3D.new()
			mi.name = "Hallenbau"
			mi.mesh = main.glb_mesh(HANDEL if h == "Markthalle" else GLB2, h)
			n.add_child(mi)
			if h == "Werkstatthalle":
				blatt = MeshInstance3D.new()
				blatt.mesh = main.glb_mesh(GLB2, "HallenBlatt")
				blatt.position = main.glb_pos(GLB2, "HallenBlatt")
				blatt.name = "Hallenbau_Blatt"
				n.add_child(blatt)
		var b := float(e[3])
		var t := float(e[4])
		var body := StaticBody3D.new()
		n.add_child(body)
		_wand(body, Vector3(b, 3.2, 0.2), Vector3(0, 1.6, t * 0.5 - 0.12))
		for s in [-1.0, 1.0]:
			_wand(body, Vector3(0.2, 3.2, t * 0.62), Vector3(s * (b * 0.5 - 0.12), 1.6, t * 0.19))
		if h == "Werkstatthalle":   # das Schild hängt über der Werkbank, daneben stehen die Riesen-Werkzeuge
			_brett(n, str(e[5]), Vector3(-6.6, TRAUFE + 1.75, -t * 0.5 + 0.23), 3.9, 0.95, 60.0)
		else:
			_brett(n, str(e[5]), Vector3(0, TRAUFE + 1.75, -t * 0.5 + (-0.69 if h == "Markthalle" else 0.23)), 7.0, 0.95, 60.0)
		if not headless:   # drinnen ist es hell (Runde 225: auch in der Markthalle, dort war es am dunkelsten)
			for s in [-0.27, 0.27]:
				var l := OmniLight3D.new()
				l.position = Vector3(b * s, 2.9, -0.4)
				l.light_color = Color(1.0, 0.88, 0.68)
				l.light_energy = 2.4
				l.omni_range = 8.5
				l.distance_fade_enabled = true
				l.distance_fade_begin = 32.0
				n.add_child(l)
		for k in BUCHT:
			if _halle(k) != h:
				continue
			var l: Vector3 = n.transform.affine_inverse() * LP.ort(k)
			var breit := minf(float(LP.PLAN[k][3]) + 0.5, 3.6) - 0.24
			_wand(body, Vector3(0.32, 4.0, 0.32), Vector3(l.x + float(LP.PLAN[k][3]) * 0.5 + 0.6, 2.0, -t * 0.5 + 0.25))
			_brett(n, BUCHT[k][0], Vector3(l.x, TRAUFE - 0.63, -t * 0.5 + 0.165), breit, 0.36, 28.0)
			_brett(n, BUCHT[k][1], Vector3(l.x, TRAUFE - 0.99, -t * 0.5 + 0.165), breit, 0.23, 18.0)
	_brett(main.station_nodes["rucksack"], "RUCKSACKLADEN", Vector3(0, 4.5, -3.0), 3.1, 0.46, 60.0)
	if not headless:
		var hafen: Node3D = main.station_nodes["hafen"]
		ballon = main.funktionen.teil(hafen, "handel", "HafenBallon", Vector3(-2.5, 0.3, 1.2))
		windsack = main.funktionen.teil(hafen, "handel", "HafenWindsack", Vector3(1.0, 6.3, 2.75))


static func _halle(k: String) -> String:
	for h in LP.HALLEN:
		if LP._drin(LP.HALLEN[h], LP.ort(k), 0.0):
			return h
	return ""


func _wand(body: Node3D, groesse: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = groesse
	cs.shape = bs
	cs.position = pos
	body.add_child(cs)


func _brett(n: Node3D, text: String, pos: Vector3, breit: float, hoch: float, weit: float) -> void:
	if headless:
		return
	var l := Label3D.new()
	l.set_meta("schrift_frei", true)
	l.set_meta("brett", Vector2(breit, hoch))
	l.text = text
	l.font_size = 96
	l.outline_size = 0
	l.modulate = Color(0.2, 0.1, 0.03)
	l.position = pos
	l.rotation.y = PI
	l.visibility_range_end = weit
	n.add_child(l)
	schilder.append(l)


## Fesselballon wiegt sich am Seil, Windsack flattert
func _process(delta: float) -> void:
	if headless:
		set_process(false)
		return
	if not schilder.is_empty():
		_einpassen()
	if blatt and main.local_player and main.local_player.global_position.distance_squared_to(blatt.global_position) < 3600.0:
		blatt.rotate_z(-delta * 0.8)
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(ballon.global_position) > NAH:
		return
	var z := Time.get_ticks_msec() / 1000.0
	ballon.rotation = Vector3(sin(z * 0.5) * 0.05, sin(z * 0.17) * 0.6, sin(z * 0.63) * 0.05)
	windsack.rotation = Vector3(0, sin(z * 0.4) * 0.5, sin(z * 2.3) * 0.08)


## Die Schriftart gibt es erst nach dem Aufbau der Oberfläche: dann jede Schrift auf ihr Brett einpassen
func _einpassen() -> void:
	if main.font_bold == null:
		return
	for l in schilder:
		var platz: Vector2 = l.get_meta("brett")
		l.font = main.font_bold
		var w: float = main.font_bold.get_string_size(tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
		l.pixel_size = minf(platz.x / maxf(w, 1.0), platz.y / 96.0)
	schilder.clear()


func selbsttest() -> Array:
	var f := []
	for k in BUCHT:
		var h := _halle(k)
		if h == "":
			f.append("halle %s steht draußen" % k)
			continue
		var e: Array = LP.PLAN[k]
		for sx in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				if not LP._drin(LP.HALLEN[h], LP.ort(k) + Basis(Vector3.UP, LP.dreh(k)) * Vector3(sx * float(e[3]), 0, sz * float(e[4])), -0.25):
					f.append("halle %s ragt aus %s" % [k, h])
	return f
