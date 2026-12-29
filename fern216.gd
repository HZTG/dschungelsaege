extends "res://fernort.gd"
## Update 216 "Mehr zu entdecken": Grundlage für die Orte aus der Ideenliste. Zone 1 fern_maulwurf, Zone 2 fern_telefon, fern_brief, Zone 3 fern_pilzlift,
## Zone 5 fern_windrad, Zone 6 fern_hecken, Zone 7 fern_treibsand, Zone 4/9/13 fern_klettern, Zone 8/10/13 fern_loch, Zone 8 fern_froesche, Zone 11 fern_krimi.
## Alles wie bei fernort.gd, nur mit eigener Modelldatei (art/wald216.py) und eigenem Bild, weil sich hier mehrere Orte eine Zone teilen.

const GO := "res://models/waldorte214.glb"
const GW := "res://models/wald214.glb"
const BLATT_S := 30.0         # so lange trägt das Blatt höchstens

var bild_ := ""
var blatt_t := 0.0
var blatt_an: Node3D


func _neu(a: String, zone: int, r: float, nm: String, satz: String, bild__: String) -> void:
	glb = "res://models/wald216.glb"
	_fern(a, zone, r, nm, satz)
	bild_ = "sz_fern_" + bild__


func bild_name() -> String:
	return bild_


func aus(datei: String, mesh: String, pos := Vector3.ZERO, eltern: Node3D = null, gr := 1.0) -> MeshInstance3D:
	var alt := glb
	glb = datei
	var m := fern(mesh, pos, eltern, gr)
	glb = alt
	return m


func tag() -> int:
	return int(main.draussen.klima.tage())


## Host: steht Spieler s an dieser Stelle?
func bei(s: int, pos: Vector3, weit: float, hoch := 3.0) -> bool:
	var p = main._player(s)
	return p != null and main._flat(p.global_position).distance_to(main._flat(wo(pos))) < weit and absf(p.global_position.y - pos.y) < hoch


## Kiste zum Draufstehen
func planke(gr: Vector3, pos: Vector3, eltern: Node3D = null) -> StaticBody3D:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = gr
	cs.shape = b
	sb.add_child(cs)
	sb.position = pos
	(eltern if eltern else drin).add_child(sb)
	return sb


func spritz(pos: Vector3, c: Color, n := 14) -> void:
	main.chips(wo(pos), c, n)


## Der eigene Spieler nimmt ein großes Blatt und segelt damit, bis er wieder unten steht
func blatt_nehmen() -> void:
	var lp = main.local_player
	lp.set_meta("blatt216", true)
	blatt_t = BLATT_S
	if blatt_an == null and not headless:
		blatt_an = main.funktionen.stumpf.ding("BlattSchirm", lp.model, Vector3(0, 2.75, 0), 1.0)
	main.play_sfx("stoff", null, -2.0)


func _physics_process(delta: float) -> void:
	if blatt_t <= 0.0:
		return
	blatt_t -= delta
	var lp = main.local_player
	if lp == null or blatt_t <= 0.0 or lp.is_on_floor() and blatt_t < BLATT_S - 1.2:
		blatt_t = 0.0
		if lp:
			lp.remove_meta("blatt216")
		if blatt_an:
			main.funktionen.stumpf.fort(blatt_an)
			blatt_an = null
