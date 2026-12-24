extends Node
## Update 185: so wehrt sich der Mega-Baum. Alles lustig, nichts tut weh:
##   Wurzelwelle und Mega-Nüsse (finale.gd), Harztropfen (klebt), Rüttler (alle hüpfen), Sturmböe, Niesen "HATSCHI!"
## Wer vom Baum fällt, segelt an einem Riesenblatt sanft nach unten und fährt mit dem Korb wieder hoch.
## Host sagt nur an (finale.mega_attack), jeder rechnet seinen eigenen Spieler.

const M := preload("res://mega_masse.gd")
const KLEB_R := 2.3
const KLEB_S := 7.0
const KLEB_MAX := 14

var main: Node
var g: Node
var pfuetzen: Array = []     # [Netz, Sekunden, Ort (Welt)]
var klebt := 0.0
var blatt: MeshInstance3D
var faellt := false
var gesagt := false
var freund_blatt := {}       # Peer -> [letzte Höhe, Tempo, Blatt, Höhe beim Losfallen], damit Freunde das Blatt auch sehen


## Womit wehrt er sich gerade? n zählt hoch
func womit(n: int) -> String:
	match g.art():
		"tor", "wurzel":
			return "welle" if n % 3 != 0 else "nuss"
		"keil", "bernstein":
			return "harz" if n % 3 != 0 else "welle"
		"balken", "tier":
			return "ruettel"
		"baum":
			return "boe" if n % 3 != 0 else "nuss"
		"stufe":
			return "boe" if n % 2 == 0 else "ruettel"
		"ast":
			return ["boe", "nuss", "ruettel"][n % 3]
		"kerbe":
			return ["hatschi", "welle", "nuss"][n % 3]
		"spalt":
			return ["welle", "hatschi"][n % 2]
	return ""


## [Radius am Anfang, Höhe] der Wurzelwelle: drinnen beginnt sie in der Mitte
func welle_ort() -> Array:
	return [M.DICK, 0.0] if g.s() == 7 else [2.0, M.ETAGE[clampi(g.s() - 1, 0, 4)]]


## alle Rechner, aus finale.mega_attack
func los(was: String, orte: Array) -> void:
	var lp = main.local_player
	if g.headless or lp == null or g.node == null or main._flat(lp.global_position).distance_to(g.mitte()) > 62.0:
		return
	var l: Vector3 = g.hier(lp.global_position)
	var weg := Vector3(l.x, 0, l.z).normalized()
	match was:
		"harz":
			main.notify_local("Harz tropft von der Decke! Bleib nicht in den Pfützen stehen.")
			g.ton("creak", lp.global_position + Vector3(0, 8, 0), 0.0, 1.3)
			for p in orte:
				_tropfen(p)
		"ruettel":
			main.notify_local("Der Mega-Baum schüttelt sich! Alle hüpfen mit.")
			g.ton("creak", lp.global_position + Vector3(0, 6, 0), 6.0, 0.55)
			main._shake_near(lp.global_position, 0.9, 40.0)
			for k in 3:
				get_tree().create_timer(0.35 + 0.55 * k).timeout.connect(_huepf.bind(6.5 - k))
			for k in 6:
				main.chips(lp.global_position + Vector3(randf_range(-4, 4), randf_range(3, 6), randf_range(-4, 4)), Color(0.55, 0.4, 0.5), 8)
		"boe":
			main.notify_local("Eine Böe! Halt dich nah am Stamm.")
			g.ton("z_wind", lp.global_position, 8.0, 1.4)
			var r := Vector2(l.x, l.z).length()
			var stark := 9.0 if r > 13.0 else 4.0
			if lp.ride_t < 0.0:
				lp.push = g.xf().basis * (M.quer(rad_to_deg(atan2(l.x, -l.z))) + weg * 0.25).normalized() * stark
			for k in 6:
				main.chips(lp.global_position + Vector3(randf_range(-4, 4), randf_range(0, 4), randf_range(-4, 4)), Color(0.65, 0.4, 0.9), 8)
		"hatschi":
			main.show_banner(tr("HATSCHI!"), tr("Der Mega-Baum hat Späne in der Nase."))
			g.ton("z_wind", g.welt(Vector3(0, 12, -14)), 10.0, 0.7)
			main.play_sfx("fall", g.welt(Vector3(0, 12, -14)), 4.0, 0.6)
			main._shake_near(g.mitte(), 1.0, 60.0)
			if lp.ride_t < 0.0 and l.y < 8.0:
				lp.push = g.xf().basis * weg * 20.0
				lp.velocity.y = 6.0
			for k in 10:
				main.chips(g.welt(M.P(randf() * 360.0, 17.0, randf_range(3, 16))), [Color(0.65, 0.4, 0.9), Color(0.95, 0.8, 0.5)][k % 2], 18)


func _huepf(hoch: float) -> void:
	var lp = main.local_player
	if lp and lp.is_on_floor() and lp.ride_t < 0.0:
		lp.velocity.y = hoch
		lp.shake(0.2)


# ---------------------------------------------------------------- Harz

func _tropfen(p: Vector3) -> void:
	if pfuetzen.size() >= KLEB_MAX or g.node == null:
		return
	var y: float = main._ground_y(p, p.y)
	var t: MeshInstance3D = g.bau.teil("MFassHarz", g.node, g.hier(Vector3(p.x, y + 14.0, p.z)), 0.0, g.bau.INNEN, "tropfen%d" % (Time.get_ticks_usec() % 100000))
	t.scale = Vector3(0.25, 40.0, 0.25)  # lang gezogen fällt er herunter
	var tw := t.create_tween()
	tw.tween_property(t, "position:y", g.hier(Vector3(0, y, 0)).y + 0.05, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(t, "scale", Vector3(KLEB_R / 1.18, 1.5, KLEB_R / 1.18), 0.25).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(func(): g.ton("platsch", Vector3(p.x, y, p.z), -4.0, 0.7))
	pfuetzen.append([t, KLEB_S, Vector3(p.x, y, p.z)])


## Tempo des eigenen Spielers (player.gd): Harz klebt, mit den Steigeisen geht es am Baum schneller voran
func tempo() -> float:
	if g.node == null:
		return 1.0
	if klebt > 0.0:
		return 0.4
	var l: Vector3 = g.hier(main.local_player.global_position)
	return 1.25 if g.entdeckt_einmal() and Vector2(l.x, l.z).length() < 60.0 and (l.y > 1.5 or Vector2(l.x, l.z).length() < 12.0) else 1.0


# ---------------------------------------------------------------- fallen

## Freunde segeln am selben Blatt. Das Fallen liest jeder Rechner an der Figur ab, es braucht keinen eigenen Funkspruch.
func _freunde(delta: float) -> void:
	for id in freund_blatt.keys():
		if main._player(id) == null:
			_freund_weg(freund_blatt[id])
			freund_blatt.erase(id)
	for p in main.players_node.get_children():
		if p == main.local_player:
			continue
		var y: float = p.global_position.y
		var e: Array = freund_blatt.get_or_add(p.peer_id, [y, 0.0, null, y])
		e[1] = lerpf(e[1], clampf((y - e[0]) / maxf(delta, 0.001), -30.0, 30.0), minf(1.0, delta * 8.0))
		e[0] = y
		if not segelt(g.hier(p.global_position), e[1]):
			_freund_weg(e)
			e[3] = y
			continue
		if e[3] - y < 4.0:  # nur ein kleiner Hüpfer
			continue
		if not is_instance_valid(e[2]):
			e[2] = g.bau.teil("MABlatt", g.node, Vector3.ZERO)
		e[2].visible = true
		e[2].global_position = p.global_position
		e[2].rotation = Vector3(0.12 * sin(g.uhr * 2.3), p.yaw, 0.16 * sin(g.uhr * 1.7))


## Der Korb fährt auch abwärts, dort gibt es kein Blatt
func segelt(l: Vector3, tempo: float) -> bool:
	var k: Vector3 = g.korb.halt(0)
	return tempo < -4.5 and l.y > 1.2 and l.y < 175.0 and Vector2(l.x, l.z).length() < 75.0 and Vector2(l.x - k.x, l.z - k.z).length() > 1.2


func _freund_weg(e: Array) -> void:
	if is_instance_valid(e[2]):
		e[2].visible = false


func nah(delta: float) -> void:
	_freunde(delta)
	klebt = maxf(0.0, klebt - delta)
	var lp = main.local_player
	for k in range(pfuetzen.size() - 1, -1, -1):
		var q: Array = pfuetzen[k]
		q[1] -= delta
		if not is_instance_valid(q[0]):
			pfuetzen.remove_at(k)
			continue
		if q[1] < 1.0:
			q[0].scale = Vector3.ONE * maxf(0.01, q[1]) * KLEB_R / 1.18
		if q[1] <= 0.0:
			q[0].queue_free()
			pfuetzen.remove_at(k)
		elif q[1] < KLEB_S - 0.9 and lp.is_on_floor() and lp.global_position.distance_to(q[2]) < KLEB_R:
			if klebt <= 0.0:
				main.float_text(lp.global_position + Vector3(0, 2.4, 0), "Klebrig!", Color(1.0, 0.75, 0.3), 48)
			klebt = 0.25


func physik(_delta: float) -> void:
	var lp = main.local_player
	if lp == null or lp.ride_t >= 0.0:
		_blatt_weg()
		return
	var l: Vector3 = g.hier(lp.global_position)
	if not faellt:
		if lp.velocity.y < -11.0 and l.y > 7.0 and l.y < 175.0 and Vector2(l.x, l.z).length() < 75.0:
			faellt = true
			g.ton("z_wind", lp.global_position, 0.0, 1.6)
			if blatt == null or not is_instance_valid(blatt):
				blatt = g.bau.teil("MABlatt", main, Vector3.ZERO)
			blatt.visible = true
		else:
			return
	if lp.is_on_floor():
		if l.y < 3.0 and g.korb.bis() > 0 and not gesagt:
			gesagt = true
			main.notify_local("Weich gelandet! Der Korb-Aufzug bringt dich wieder nach oben.")
		_blatt_weg()
		return
	lp.velocity.y = maxf(lp.velocity.y, -7.0)
	blatt.global_position = lp.global_position
	blatt.rotation = Vector3(0.12 * sin(g.uhr * 2.3), lp.yaw, 0.16 * sin(g.uhr * 1.7))


func _blatt_weg() -> void:
	faellt = false
	if blatt and is_instance_valid(blatt):
		blatt.visible = false


func selbsttest() -> Array:
	var f := []
	for a in ["tor", "keil", "balken", "baum", "stufe", "ast", "kerbe", "spalt"]:
		if not a in g.T.ART:
			f.append("mega wehr %s" % a)
	var k: Vector3 = g.korb.halt(0)
	if not segelt(Vector3(-40, 60, 0), -7.0) or segelt(Vector3(-40, 60, 0), 0.0) or segelt(k + Vector3(0, 40, 0), -7.0):
		f.append("mega wehr Blatt der Freunde")
	return f
