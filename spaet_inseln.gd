extends "res://spaet_ding.gd"
## Update 149, Zone 23: die Schlafenden Inseln. Am Tag liegen sechs Grashügel mit schnarchenden Gesichtern im Steinkreis. Nachts wachen sie auf
## und steigen als Wendeltreppe in den Himmel. Sprungblätter federn von Insel zu Insel, ganz oben hängt eine Stern-Laterne zum Läuten.
## Auf und ab hängt nur an Tag und Nacht, deshalb rechnet jeder Rechner selbst.

const HOEHEN := [0.6, 3.0, 5.2, 7.4, 9.6, 11.9]
const ART := ["Insel0", "Insel1", "Insel0", "Insel1", "Insel0", "Insel2"]
const RADIUS := [1.9, 1.55, 1.9, 1.55, 1.9, 2.5]
const DICK := [1.5, 1.25, 1.5, 1.25, 1.5, 1.9]
const TAGS := 0.85
const RING := 7.2
const SPRUNG := 13.0
const STERN := Vector3(1.15, 2.0, 0)

var auf := 0.0             # 0 Tag .. 1 Nacht
var inseln: Array = []     # {n, schlaf, wach, blatt}
var stern: Node3D
var regen: CPUParticles3D
var schnarch := 2.0
var laeut := 0.0
var letzter := -1.0


## Platz einer Insel (lokal); k 0 = liegt im Gras, 1 = oben
func platz(i: int, k: float) -> Vector3:
	var kk := smoothstep(0.0, 1.0, clampf(k * 1.5 - i * 0.1, 0.0, 1.0))
	return P(30.0 + i * 62.0, RING, lerpf(TAGS, HOEHEN[i], kk) + 0.14 * sin(uhr * 0.8 + i * 1.7) * kk)


func bauen() -> void:
	teil("InselPlatz")
	inseln = []
	for i in 6:
		var n := Node3D.new()
		node.add_child(n)
		n.position = platz(i, auf)
		n.rotation.y = -deg_to_rad(30.0 + i * 62.0)
		var ins := teil(ART[i], Vector3.ZERO, 0.0, n)
		ins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rohr(RADIUS[i] * 0.94, DICK[i], Vector3(0, -DICK[i], 0), n)
		var g := Vector3(0, -0.4, -RADIUS[i] * 0.99)
		var e := {"n": n, "schlaf": teil("InselSchlaf", g, 0.0, n), "wach": teil("InselWach", g, 0.0, n), "blatt": null}
		e.schlaf.scale = Vector3.ONE * 1.35
		e.wach.scale = Vector3.ONE * 1.35
		if i < 5:
			e.blatt = teil("InselBlatt", Vector3(0.3, 0, 0.2), 0.0, n)
		inseln.append(e)
		licht(Vector3(0, -DICK[i] - 0.5, 0), Color(0.55, 0.6, 1.0), 7.0, 1.7, false, n)
	var top: Node3D = inseln[5].n
	teil("SternBaum", Vector3(-0.4, 0, 0.3), 0.0, top)
	stern = teil("Stern", STERN + Vector3(-0.4, 0, 0.3), 0.0, top)
	licht(Vector3(0.8, 2.0, 0), Color(1.0, 0.88, 0.5), 12.0, 3.0, false, top)
	regen = staub(Vector3(0, 9.0, 0), Color(1.0, 0.93, 0.55), 60, 3.0, Vector3(0, -3.5, 0), 6.0, 0.14, 1.5, top)
	regen.emitting = false
	auf = 1.0 if main.is_night() else 0.0


func zeigen() -> void:
	for e in inseln:
		e.schlaf.visible = auf < 0.35
		e.wach.visible = auf >= 0.35


func lauf(delta: float) -> void:
	auf = move_toward(auf, 1.0 if main.is_night() else 0.0, delta / 18.0)
	laeut = maxf(0.0, laeut - delta)


func physik(_delta: float) -> void:
	var lp = main.local_player
	for i in 6:
		var n: Node3D = inseln[i].n
		var alt := n.global_transform
		n.position = platz(i, auf)
		mitnehmen(alt, n.global_transform, AABB(Vector3(-RADIUS[i], -0.25, -RADIUS[i]), Vector3(RADIUS[i] * 2.0, 1.2, RADIUS[i] * 2.0)))
		if not main.is_night() and auf > 0.0 and n.position.y - DICK[i] < 2.6 and lp and hier(lp.global_position).y < n.position.y - 0.5:
			platz_da(main._flat(n.position), RADIUS[i] + 0.5, RADIUS[i] + 0.5)
		if inseln[i].blatt and lp and auf > 0.5 and lp.velocity.y <= 0.5 and uhr - letzter > 0.4:
			var l: Vector3 = inseln[i].blatt.global_transform.affine_inverse() * lp.global_position
			if Vector2(l.x, l.z).length() < 0.95 and l.y > -0.3 and l.y < 0.65:
				letzter = uhr
				lp.velocity.y = SPRUNG
				ton("boing", n.global_position, -2.0, 0.9 + i * 0.08)
				inseln[i].blatt.scale.y = 0.35


func nah(delta: float) -> void:
	for i in 6:
		var e: Dictionary = inseln[i]
		if e.blatt:
			e.blatt.scale.y = lerpf(e.blatt.scale.y, 1.0 + 0.06 * sin(uhr * 2.0 + i), minf(1.0, delta * 7.0))
		e.n.scale.y = 1.0 + (0.035 * sin(uhr * 1.5 + i * 0.9) if auf < 0.05 else 0.0)  # atmet im Schlaf
	schnarch -= delta
	if schnarch <= 0.0:
		schnarch = 2.4
		if auf < 0.05:
			ton("sz_schnarch", inseln[randi() % 6].n.global_position, -4.0, randf_range(1.2, 1.9))
	stern.rotation = Vector3(sin(uhr * 9.0) * 0.5 * minf(1.0, laeut), uhr * 0.6, 0)
	an(regen, laeut > 0.5)


func bitte(p: int, was: String, _i: int) -> void:
	if was == "stern" and main.is_night() and bei(p, welt(platz(5, 1.0) + Vector3(0, 1.0, 0)), 6.0):
		sp.fx.rpc(z, "stern", [])
		if not sp.lohn(p, z, 25.0, "kristall", 1, 1, "Der Stern läutet nur für dich!"):
			main._tell(p, "Der Stern läutet leise. In der nächsten Nacht im Camp schenkt er dir wieder etwas.")


func fx(_was: String, _d: Array) -> void:
	laeut = 7.0
	var p := welt(platz(5, 1.0) + Vector3(0, 2.0, 0))
	ton("sz_stern", p, 6.0)
	ton("glocke", p, 0.0, 1.5)
	if not headless and node:
		main.confetti_at(p)


func target() -> Array:
	if auf > 0.9 and main.local_player.global_position.y > 9.0 and schaut(stern.global_position, 3.4, 0.6):
		return ["stern"]
	if auf < 0.05:
		for e in inseln:
			if schaut(e.n.global_position, 3.2, 0.85):
				return ["pst"]
	return []


func prompt(t: Array) -> String:
	return "[E] Am Stern läuten" if t[0] == "stern" else "Zzz ... Die Insel schläft. Komm bei Nacht wieder."


func use(t: Array) -> void:
	if t[0] == "stern":
		sp.req.rpc_id(1, z, "stern", 0)
	else:
		ton("sz_schnarch", main.local_player.global_position, 2.0, 1.4)


func selbsttest() -> Array:
	var f := []
	for i in 5:  # jeder Sprung ist zu schaffen: Sprungblatt 13 m/s, laufen 6.5 m/s
		var a := platz(i, 1.0)
		var b := platz(i + 1, 1.0)
		var hoch := b.y - a.y
		var weit: float = Vector2(b.x - a.x, b.z - a.z).length() - RADIUS[i + 1]
		var zeit := (SPRUNG + sqrt(maxf(0.0, SPRUNG * SPRUNG - 32.0 * hoch))) / 16.0
		if hoch > 4.6 or weit > zeit * 6.5 * 0.9:
			f.append("spaet insel %d zu weit: %.1f hoch, %.1f weit" % [i, hoch, weit])
		if weit < RADIUS[i] + 0.8:
			f.append("spaet insel %d zu eng" % i)
	return f


func bilder() -> Array:
	return [
		["", 0.5, P(-10, 17.5, 0.2), Vector3(0, 1.0, 0), 0.02, _hoehe.bind(0.0)],
		["_nah", 0.5, P(30, 13.2, 0.2), P(30, RING, 0.7), -0.15, _hoehe.bind(0.0)],
		["_n", 0.95, P(-10, 18.5, 0.2), Vector3(0, 6.0, 0), 0.27, _hoehe.bind(1.0)],
		["_stern", 0.95, Vector3.ZERO, Vector3.ZERO, 0.0, _oben, 1],
	]


func _oben() -> void:
	_hoehe(1.0)
	await get_tree().create_timer(0.3).timeout
	var o := platz(5, 1.0)
	main._pose(welt(o * Vector3(1.25, 1, 1.25) + Vector3(0, 0.4, 0)), welt(o + Vector3(0, 1.0, 0)), 0.1)


func _hoehe(k: float) -> void:
	auf = k
	zeigen()
	laeut = 7.0 * k
