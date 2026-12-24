extends Node3D
## Update 188: Leben auf dem gefällten Mega-Baum: Pilze, junge Triebe, eine Schnecke, ein Nest mit Tukan und eine Bank mit Blick zum Camp.
## Steht mit dem Stamm da und verschwindet mit ihm (mega_bau.liegt). Sitzen braucht keine Nachricht: wer still auf der Bank steht, sitzt, auf jedem Rechner.

const M := preload("res://mega_masse.gd")
const BANK := Vector2(125.0, 0.0)            # Weg am Stamm entlang, Schritte zur Seite
const SITZ := [Vector3(-0.6, 0.62, -0.05), Vector3(0.6, 0.62, -0.05)]
const NEST := Vector2(136.0, 1.5)
const ROHR := Vector2(128.4, -0.6)
const SCHNECKE := Vector2(72.0, 4.2)
## [Datei, Name, wo, Größe]
const HEIM_S := 9.0
const DEKO := [["zonen", "PilzGruppe", Vector2(38, 4.5), 2.0], ["zonen", "PilzGruppe", Vector2(57, -5.0), 1.6], ["grossmomente", "WunderPilz", Vector2(66, 5.0), 1.1], ["grossmomente", "PilzTreppe", Vector2(82, -4.6), 2.0],
	["zonen", "PilzGruppe", Vector2(130.0, -2.6), 1.5], ["koennen", "Spross", Vector2(48, 2.5), 1.3], ["koennen", "Spross", Vector2(76, -3.4), 1.7], ["koennen", "Spross", Vector2(121.5, 2.6), 1.5], ["grossmomente", "FarbBlume", Vector2(122.2, -1.6), 0.6],
	["letzte", "MNest", NEST, 0.9]]

var g: Node
var bank: Node3D
var rohr: Node3D
var vogel: Node3D
var schnecke: Node3D


## Punkt oben auf dem liegenden Stamm (Formel wie lieg() in art/mega.py: dort ist der Stamm oben flach)
static func oben(o: Vector2) -> Vector3:
	return M.P(M.LIEG_W, o.x) + M.quer(M.LIEG_W) * o.y + Vector3(0, 1.55 * M.aussen(o.x - M.LIEG_AB + 6.0), 0)


func bauen() -> void:
	name = "LiegLeben"
	g.node.add_child(self)
	for i in DEKO.size():
		var d: Array = DEKO[i]
		var mi := _teil(d[0], d[1], oben(d[2]) - Vector3(0, 0.05, 0), float(d[3]))
		mi.rotation.y = i * 2.1
		if d[0] in ["grossmomente", "letzte"]:  # diese Modelle haben nur Farben an den Ecken
			mi.material_override = g.main.zonen.blick_stoff
	bank = _teil("einfall168", "RuheBank", oben(BANK))
	var sb := StaticBody3D.new()
	bank.add_child(sb)
	for k in [[Vector3(2.4, 0.6, 0.6), Vector3(0, 0.3, 0)], [Vector3(2.4, 1.5, 0.12), Vector3(0, 0.75, 0.3)]]:
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		cs.shape.size = k[0]
		cs.position = k[1]
		sb.add_child(cs)
	rohr = _teil("ziele", "Sternrohr", oben(ROHR))
	_teil("ziele", "SternrohrRohr", oben(ROHR) + Vector3(0, 1.62, 0))
	vogel = _teil("band2", "BTukan", oben(NEST) + Vector3(0, 0.25, 0))
	schnecke = _teil("einfall168", "Schnecke", oben(SCHNECKE), 1.4)


func _teil(glb: String, name_: String, pos: Vector3, gr := 1.0) -> MeshInstance3D:
	var mi: MeshInstance3D = g.main.funktionen.teil(self, glb, name_, pos, 0.0, gr)
	mi.visibility_range_end = 120.0
	return mi


func an(da: bool) -> void:
	visible = da
	for cs in bank.get_child(0).get_children():
		cs.disabled = not da


func _process(_delta: float) -> void:
	if g.headless or not is_visible_in_tree() or g.main.local_player == null or g.main.local_player.global_position.distance_to(bank.global_position) > 90.0:
		return
	var u := Time.get_ticks_msec() * 0.001
	vogel.rotation.y = 0.6 + smoothstep(-0.3, 0.3, sin(u * 0.7)) * 1.4   # schaut mal hierhin, mal dorthin
	vogel.rotation.x = maxf(0.0, sin(u * 2.3)) * 0.12
	schnecke.position = oben(SCHNECKE + Vector2(sin(u * 0.05) * 2.0, 0.0))
	schnecke.rotation.y = -deg_to_rad(M.LIEG_W) + (0.0 if cos(u * 0.05) > 0.0 else PI)
	for p in g.main.players_node.get_children():
		if p.idle_t > 0.3 and SITZ.any(func(s): return p.global_position.distance_to(bank.global_transform * s) < 0.45):
			p.idle_kind = "sitzen"
			p.idle_next = 5.0
			p.idle_t = 20.0


## welcher Platz ist frei? -1 = keiner
func frei() -> int:
	for i in SITZ.size():
		if not g.main.players_node.get_children().any(func(p): return p.global_position.distance_to(bank.global_transform * SITZ[i]) < 0.6):
			return i
	return -1


func target() -> Array:
	if visible and not g.main.film.an and g.schaut(rohr.global_position + Vector3(0, 1.3, 0), 3.2, 0.75):
		return ["rohr"]
	return ["bank"] if visible and frei() >= 0 and g.main.local_player.idle_kind != "sitzen" and g.schaut(bank.global_position + Vector3(0, 0.6, 0), 3.4, 0.6) else []


func sitz() -> void:
	var i := frei()
	if i < 0:
		return
	var lp = g.main.local_player
	lp.global_position = bank.global_transform * SITZ[i]
	lp.velocity = Vector3.ZERO
	lp.yaw = bank.global_rotation.y
	lp.idle_t = 1.0


## Durchs Fernrohr nach Hause: einmal langsam um das Camp herum
func heimblick() -> void:
	var main: Node = g.main
	var rohr_: Node = main.draussen.wald.ausguck
	var stand := {"an": false}
	main.film.szene(HEIM_S, func(t: float) -> Array:
		var w := 0.4 + t * 0.12
		return [main.CENTER + Vector3(sin(w) * 66.0, 36.0, cos(w) * 66.0), main.CENTER + Vector3(0, 2.0, 0)], "", "", 99.0, func(_t: float) -> void:
		main.env_res.fog_density = 0.0009   # klare Sicht, welt2 holt den Dunst zurück
		if not stand.an:
			stand.an = true
			rohr_._maske()
			main.film.sagen(tr("Da unten ist euer Camp. So weit seid ihr gekommen!")), func(): rohr_.maske = null)
	main.play_sfx("creak", null, -4.0, 0.9)
