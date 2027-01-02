extends "res://zielmodul.gd"
## Runde 224: Jede Station fängt ganz klein an und wächst mit ihren Stufen (Adrian y28: "die ganzen Stationen sollen auch erst ganz klein anfangen").
## Stufe 1: Schmiede, Sägemühle und Garage sind nur ein Stand unter einer Plane, die anderen winzig. Stufe 4: volle Größe.
## Die echte Station bleibt ein Knoten. Klein heißt: kleiner skaliert, und auf Stufe 1 sind Haus und Körper aus (ausgenommen was davor steht).

const GLB := "bau224"
const DATEI := "res://models/bau224.glb"
const GROESSE := {  # Stufe 1 bis 5
	"schmiede": [1.0, 0.76, 0.88, 1.0, 1.0], "muehle": [1.0, 0.7, 0.85, 1.0, 1.0], "garage": [1.0, 0.7, 0.85, 1.0, 1.0],
	"rucksack": [0.55, 0.7, 0.85, 1.0, 1.0], "huette": [0.72, 0.82, 0.92, 1.0, 1.0], "trophaeen": [0.6, 0.74, 0.88, 1.0, 1.0], "werkbank": [0.8, 0.87, 0.94, 1.0, 1.0]}
const STAND := ["schmiede", "muehle", "garage"]
const SAEGE := Vector3(0.0, 0, 0.9)     # da steht der Sägebock auf Stufe 1
const DAUER := 1.1
const WAND := [0.62, 1.0, 1.0, 1.0, 1.0]   # die Ausbau-Wand daneben ist am Anfang auch klein

var da := {}          # Station -> Stufe, die gerade dasteht
var stand := {}       # Station -> Knoten mit dem kleinen Stand
var aus := {}         # Station -> [[Knoten, früherer Wert], ...], solange sie klein ist
var deko_t := {}      # Station -> Platz der Anbauten bei voller Größe
var acc := 0.0
var nach := 4.0       # später kommt manches dazu: einmal nachschauen
var blatt: MeshInstance3D
var voll := "--u109check" in OS.get_cmdline_user_args()  # die Prüfung misst immer das größte Haus


func bauen() -> void:
	node = Node3D.new()
	node.name = "StationsWuchs"
	main.add_child(node)
	for st in STAND:
		if main.station_nodes.has(st):
			stand[st] = _stand(st)
	setzen_alle()


func _stand(st: String) -> Node3D:
	var n := Node3D.new()
	n.name = "KleinStand"
	n.set_meta("darf_rein", true)   # steht, wo später das Haus steht, aber nie gleichzeitig
	main.station_nodes[st].add_child(n)
	var teil := func(nm: String, pos := Vector3.ZERO, ry := 0.0) -> MeshInstance3D: return fk.teil(n, GLB, nm, pos, ry)
	match st:
		"schmiede":
			teil.call("SchmiedeWerk")
			teil.call("SchmiedeBoden")
			teil.call("StandPlaneRot", Vector3(2.9, 0, 1.0))
			_schild(n, "SCHMIEDE", Vector3(0.3, 0, -1.6))
			fk.kollision(n, [[Vector3(1.9, 1.3, 1.7), Vector3(2.8, 0.65, -0.26)], [Vector3(0.9, 1.4, 0.8), Vector3(2.65, 0.7, 2.85)], [Vector3(0.9, 1.2, 0.9), Vector3(3.9, 0.6, 2.4)], [Vector3(0.6, 1.0, 0.7), Vector3(-4.55, 0.5, 1.0)]])
		"muehle":
			teil.call("StandSaege", SAEGE)
			blatt = teil.call("StandBlatt", SAEGE + Vector3(0, 0.95, 0))
			teil.call("StandPlaneGruen", SAEGE)
			_schild(n, "SÄGEMÜHLE", Vector3(-3.0, 0, -0.5))
			fk.kollision(n, [[Vector3(2.4, 1.1, 0.9), SAEGE + Vector3(0, 0.55, 0)]])
		"garage":
			teil.call("StandPlaneGelb", Vector3(0, 0, 1.6))
			teil.call("StandKram", Vector3(0, 0, 2.2))
			_schild(n, "GARAGE", Vector3(-3.2, 0, -0.4))
			fk.kollision(n, [[Vector3(2.6, 1.0, 1.2), Vector3(0, 0.5, 2.2)]])
	return n


func _schild(n: Node3D, text: String, pos: Vector3) -> void:
	fk.teil(n, GLB, "StandSchild", pos)
	fk.schild(n, text, pos + Vector3(0, 1.35, -0.11), 44, Color(0.25, 0.15, 0.08))


func stufe(st: String) -> int:
	return 5 if voll else main.stationen.stufe(st)


## Was auf Stufe 1 stehen bleibt: alles vor dem Haus, und in der Schmiede Esse, Amboss und Schleifstein
func _bleibt(st: String, p: Vector3) -> bool:
	if st == "schmiede":
		return main.stationen.ARBEIT.any(func(b): return b.grow(0.3).has_point(p))
	return p.z < -1.3 and p.y < 3.0


## Zum Messen freier Plätze (stationen.neu_platzieren) alles in voller Größe
func strecken() -> void:
	for st in da:
		main.station_nodes[st].scale = Vector3.ONE
		if deko_t.has(st):
			main.stationen.tische[st].deko.transform = deko_t[st]


func setzen_alle() -> void:
	for st in GROESSE:
		if main.station_nodes.has(st) and main.stationen.tische.has(st):
			deko_t[st] = (main.stationen.tische[st].deko as Node3D).transform
			_klein(st, false)
			da.erase(st)
			setzen(st, stufe(st))


func setzen(st: String, lv: int, zeigen := false) -> void:
	var sn: Node3D = main.station_nodes[st]
	var von: float = sn.scale.x if not (st in STAND and da.get(st, lv) == 1) else 0.45
	da[st] = lv
	_klein(st, lv == 1 and st in STAND)
	_ziel_neu(sn)
	var s: float = GROESSE[st][lv - 1]
	if zeigen and not headless and sn.is_visible_in_tree():
		var tw := create_tween()
		tw.tween_method(_skala.bind(st), von, s, DAUER).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		main.play_sfx("holzblock", sn.global_position, 0.0, 0.7)
		main.ausbau._wumms(sn.global_transform * Vector3(0, 0.2, -1.0), 5.0)
		tw.tween_callback(func(): main.play_sfx("pop", sn.global_position, 0.0, 0.7))
	else:
		_skala(s, st)
	_raus_da(st)


func _skala(s: float, st: String) -> void:
	main.station_nodes[st].scale = Vector3.ONE * s
	if deko_t.has(st):  # die Anbauten daneben wachsen nicht mit dem Haus, sie bleiben an ihrem Platz
		var t: Transform3D = deko_t[st]
		main.stationen.tische[st].deko.transform = Transform3D(t.basis.scaled(Vector3.ONE / s * float(WAND[da.get(st, 5) - 1])), t.origin / s)


## Kiste, auf die man schaut, neu messen
func _ziel_neu(sn: Node3D) -> void:
	if sn.has_meta("ziel_box"):
		sn.remove_meta("ziel_box")


## Stufe 1: Haus, Dach, Wasserrad und ihre Körper aus. Danach genau so wieder an wie vorher.
func _klein(st: String, an: bool) -> void:
	for a in aus.get(st, []):
		if is_instance_valid(a[0]):
			a[0].set(a[1], a[2])
	aus.erase(st)
	if stand.has(st):
		stand[st].visible = an
		for c in stand[st].find_children("*", "CollisionShape3D", true, false):
			c.disabled = not an
	if not an:
		return
	var sn: Node3D = main.station_nodes[st]
	var inv := sn.global_transform.affine_inverse()
	var l := []
	for c in sn.find_children("*", "Node3D", true, false):
		if st == "muehle" and main.price_title and main.price_title.get_parent().is_ancestor_of(c):
			continue   # die Holzpreise liest man immer
		if stand[st].is_ancestor_of(c) or main.stationen.tische[st].deko.is_ancestor_of(c):
			continue
		if c is GeometryInstance3D:
			var wo: Vector3 = inv * (c.global_transform * (c.get_aabb().get_center() if c is MeshInstance3D else Vector3.ZERO))
			if not _bleibt(st, wo):
				l.append([c, "layers", c.layers])
				c.layers = 0
		elif c is CollisionShape3D and not _bleibt(st, inv * c.global_position):
			l.append([c, "disabled", c.disabled])
			c.disabled = true
		elif c is OmniLight3D and not _bleibt(st, inv * c.global_position):
			l.append([c, "light_cull_mask", c.light_cull_mask])
			c.light_cull_mask = 0
	aus[st] = l


## Beim Wachsen steht keiner plötzlich in der Wand
func _raus_da(st: String) -> void:
	var p: Node3D = main.local_player
	if p == null or not main.in_game:
		return
	var sn: Node3D = main.station_nodes[st]
	var b: AABB = main.stationen._grundriss(st)
	b = b.intersection(AABB(Vector3(-6.5, -1, -3.0), Vector3(13, 9, 12)))
	if b.grow(0.3).has_point(sn.global_transform.affine_inverse() * p.global_position):
		p.global_position = sn.global_transform * Vector3(0, 0, minf(b.position.z, -2.0) - 1.5) + Vector3(0, 0.3, 0)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	if nach > 0.0:
		nach -= delta
		if nach <= 0.0:
			for st in STAND:
				if da.get(st, 0) == 1:
					_klein(st, true)
	if blatt and da.get("muehle", 0) == 1 and main.saw_busy > 0.0:
		blatt.rotate_z(-delta * 16.0)
	acc -= delta
	if acc > 0.0:
		return
	acc = 0.5
	for st in da:
		if stufe(st) != da[st] and main.baustellen.film_k != "st:" + st and not main.baustellen.filme.any(func(f): return f[0] == "st:" + st):  # erst der Film
			setzen(st, stufe(st), stufe(st) > da[st])


## Sägemühle auf Stufe 1: aus main.saw_fx. Die Stämme rutschen über den Sägebock, zwei Bretter fallen ins Gras.
func saegen(n: int) -> bool:
	if da.get("muehle", 0) != 1:
		return false
	var k: Node3D = stand.muehle
	for i in clampi(n, 0, 8):
		var lg := MeshInstance3D.new()
		lg.mesh = main.log_mesh
		lg.material_override = main.log_mat
		lg.rotation.z = PI / 2
		lg.scale = Vector3(0.75, 0.55, 0.75)
		lg.position = SAEGE + Vector3(-2.4, 1.15, 0)
		lg.visible = false
		k.add_child(lg)
		var tw := lg.create_tween()
		tw.tween_interval(i * 0.7)
		tw.tween_callback(func(): lg.visible = true)
		tw.tween_property(lg, "position:x", -0.5, 0.45)
		tw.tween_callback(func():
			main.play_sfx("ritsch", k.to_global(SAEGE + Vector3(0, 1, 0)), -4.0, 1.2)
			main.chips(k.to_global(SAEGE + Vector3(0, 1.1, 0)), Color(0.95, 0.8, 0.55), 8))
		tw.tween_property(lg, "position:x", 0.9, 0.5)
		tw.tween_callback(_brett.bind(k))
		tw.tween_callback(lg.queue_free)
	return true


func _brett(k: Node3D) -> void:
	for s in [-1, 1]:
		var b := MeshInstance3D.new()
		b.mesh = main.glb_mesh("res://models/industrie.glb", "MuBrett")
		b.scale = Vector3.ONE * 0.7
		b.position = SAEGE + Vector3(1.2, 1.1, 0.12 * s)
		k.add_child(b)
		var tw := b.create_tween()
		tw.tween_property(b, "position", SAEGE + Vector3(2.4 + 0.2 * s, 0.05, 0.45 * s), 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_interval(6.0)
		tw.tween_property(b, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(b.queue_free)


func selbsttest() -> Array:
	var f := []
	var war: Dictionary = main.prog.get("st_lvl", {}).duplicate()
	for st in GROESSE:
		var sn: Node3D = main.station_nodes.get(st)
		if sn == null:
			f.append("wuchs %s fehlt" % st)
			continue
		var deko: Node3D = main.stationen.tische[st].deko
		var vor := deko.global_position
		for lv in [1, 2, 5]:
			setzen(st, lv)
			if absf(sn.scale.x - float(GROESSE[st][lv - 1])) > 0.01 or deko.global_position.distance_to(vor) > 0.05 or absf(deko.global_basis.x.length() - float(WAND[lv - 1])) > 0.01:
				f.append("wuchs %s Stufe %d" % [st, lv])
		if aus.has(st) or (stand.has(st) and stand[st].visible):
			f.append("wuchs %s bleibt klein" % st)
		if st in STAND:
			setzen(st, 1)
			if aus.get(st, []).size() < 2 or not stand[st].visible:
				f.append("wuchs %s Stand" % st)
	setzen("muehle", 1)
	if not saegen(2):
		f.append("wuchs Sägebock")
	main.prog["st_lvl"] = war
	setzen_alle()
	return f


func posen() -> void:
	for st in GROESSE:
		for lv in [1, 2, 3, 5]:
			main.shot_posen.append(["wu_%s%d" % [st, lv], func():
				if not main.prog.has("st_lvl"):
					main.prog["st_lvl"] = {}
				main.prog.st_lvl[st] = lv
				main.day_time = 0.4
				main.stationen.auffrischen()
				setzen(st, lv)
				var sn: Node3D = main.station_nodes[st]
				var weit := 11.0 if st in STAND or st == "rucksack" else 7.0
				main._pose(sn.global_transform.orthonormalized() * Vector3(2.0, 0.1, -weit), sn.global_transform.orthonormalized() * Vector3(0, 1.6, 0), 0.0)
				if st == "muehle" and lv == 1:
					main.saw_fx(3)
				await get_tree().create_timer(1.1).timeout])
