extends Node
## Runde 209: in den Zonen 21 bis 25 gab es am Wegrand nichts zu sehen. Jetzt steht je Zone an vier bis sieben Trampelpfaden etwas, das sich bewegt:
##   21 Klapperbambus unter einem Papierschirm   22 Goldpfau, schlägt sein Rad, wenn jemand kommt   23 Sternen-Uhr mit Planeten
##   24 Regenbogen-Kreisel                       25 Alter Steinkopf, schaut dem Nächsten nach und gähnt
## Nur zum Anschauen, ohne Lohn. Plätze: Lücken zwischen den fertigen Bäumen, bei jedem gleich (stehen mit in baeume.bin). Modelle: art/wegblick.py

const GLB := "res://models/wegblick.glb"
const WF := preload("res://wegfrei.gd")
const ZONEN := [21, 22, 23, 24, 25]
const GROSS := 1.3          # neben den Riesenstämmen wirkten die Modelle winzig
const R := 2.2 * GROSS      # Platz des Modells
const SCHIRM := 0.7         # so weit ragt der Papierschirm (21) oben darüber hinaus
const SICHT := 110.0
const NAH := 60.0           # so nah bewegt es sich
const TEILE := {            # [Teil, Lage]
	21: [["KirschFest", Vector3.ZERO], ["KirschWippe", Vector3(0.35, 1.05, 0.75)], ["KirschSchirm", Vector3(-1.05, 2.75, 0.95)]],
	22: [["PfauFest", Vector3.ZERO], ["PfauLeib", Vector3(0, 1.02, -0.1)]],
	23: [["UhrFest", Vector3.ZERO], ["UhrArm1", Vector3(0, 1.0, 0)], ["UhrArm2", Vector3(0, 1.3, 0)], ["UhrArm3", Vector3(0, 1.6, 0)]],
	24: [["KreiselFest", Vector3.ZERO], ["KreiselKern", Vector3(0, 2.2, 0)], ["KreiselRing", Vector3(0, 2.15, 0)]],
	25: [["KopfFest", Vector3.ZERO], ["KopfKiefer", Vector3(0, 1.12, -0.8)], ["KopfAuge", Vector3(0.62, 1.95, -0.86)], ["KopfAuge", Vector3(-0.62, 1.95, -0.86)],
		["KopfLid", Vector3(0.62, 1.95, -0.86)], ["KopfLid", Vector3(-0.62, 1.95, -0.86)]],
}
const FEST := {21: [1.35, 0.6], 22: [1.15, 1.0], 23: [1.3, 0.6], 24: [1.45, 0.5], 25: [1.35, 3.2]}  # Hindernis: Radius, Höhe
const FEDERN := 9

var main: Node
var d: Node                 # draussen.gd
var headless := DisplayServer.get_name() == "headless"
var _orte: Array = []       # [[Ort, Drehung, Zone, Pfad]]
var knoten := {}            # Nummer -> Node3D
var takt := 0.0
var uhr := 0.0


## Einmal gesucht, direkt nach dem Pflanzen (wegfrei.raeumen rückt dann die paar Bäume beiseite, die dort noch stehen)
func orte() -> Array:
	if not _orte.is_empty():
		return _orte
	var neu := []
	for z in ZONEN:
		var meiden: Array = d.spaet._meiden(z) + d.spaet.kreise()
		for y in [z, z + 1]:
			if d.wald.tor.ART.has(y):
				for t in main.TRAILS:
					meiden.append([d.wald.tor.ort(y, t).origin, 11.0])
		for k in main.TRAILS:
			var o := _suche(z, k, meiden)
			if not o.is_empty():
				neu.append(o)
	_orte = neu
	return _orte


## Von der Mitte der Zone nach beiden Seiten: die Stelle neben dem Pfad, an der die wenigsten Bäume stehen
func _suche(z: int, k: int, meiden: Array) -> Array:
	var mitte: float = lerpf(main.ZR[z - 1], main.ZR[z], 0.5)
	var best := []
	var wenig := INF
	for i in 144:
		if i == 72 and not best.is_empty():
			break
		var ab := R + (2.4 if i < 72 else 4.5)  # nur wenn es direkt am Pfad nirgends geht, weiter weg
		var q := mitte + (i % 72 / 2 + 1) * (1.0 if i % 2 else -1.0)
		var weg := WF.auf_pfad(main, k, q)
		var quer: Array = WF.quer(main, weg)
		for seite in [1.0, -1.0]:
			var p: Vector3 = weg + quer[1] * (seite * ab)
			if main.zone_at(p) != z or not _platz(p, z, meiden):
				continue
			var zu: Vector3 = quer[1] * -seite
			var o := [p, atan2(-zu.x, -zu.z), z, k]
			var n := im_platz(o).size()
			if n < wenig:
				best = o
				wenig = n
	return best


func _platz(p: Vector3, z: int, meiden: Array) -> bool:
	if absf(WF.quer(main, p)[0]) < R + 2.2 or main._blocked(p, z):
		return false
	for m in meiden:
		if main._flat(p).distance_to(main._flat(m[0])) < float(m[1]) + R + 0.5:
			return false
	return not d.spaet.frei_halten(p, R) and not d.frei_halten(p)


## Der Platz selbst, und schräg davor zum Pfad hin rechts und links: sonst verdeckt ein Stamm die Sicht, bis man davorsteht
func _kreise_von(o: Array) -> Array:
	var b := Basis(Vector3.UP, o[1])
	return [[o[0], R + (SCHIRM if o[2] == 21 else 0.0)], [o[0] + b * Vector3(3.4, 0, -1.8), 1.5], [o[0] + b * Vector3(-3.4, 0, -1.8), 1.5]]


## Bäume, die in den Platz o ragen
func im_platz(o: Array) -> Array:
	var k := Vector2i(floori(o[0].x / main.CHUNK), floori(o[0].z / main.CHUNK))
	var kr := _kreise_von(o)
	var out := []
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for i in main.chunk_trees.get(k + Vector2i(dx, dz), []):
				var fuss: float = main._base_r(main.t_zone[i]) * main.SIZE_R[main.t_size[i]] * 1.25
				if kr.any(func(c): return main.t_pos[i].distance_to(Vector2(c[0].x, c[0].z)) < c[1] + fuss):
					out.append(i)
	return out


func frei_halten(p: Vector3, r := 0.0) -> bool:
	for o in _orte:
		if main._flat(p).distance_squared_to(o[0]) < (R + r + 5.0) * (R + r + 5.0) and _kreise_von(o).any(func(c): return main._flat(p).distance_to(c[0]) < c[1] + r):
			return true
	return false


## [Mitte, Radius] für das Unterholz (spaetzonen.kreise)
func kreise() -> Array:
	return _orte.map(func(o): return [o[0], R])


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.local_player == null:
		return
	var lp: Vector3 = main.local_player.global_position
	uhr += delta
	takt -= delta
	if takt <= 0.0:
		takt = 0.5
		if int(main.zone_at(lp)) < ZONEN[0] - 1:  # im Camp und in den frühen Zonen kostet es nichts
			for i in knoten.keys():
				_weg(i)
			return
		for i in orte().size():
			var ab: float = main._flat(lp).distance_to(_orte[i][0])
			if ab < SICHT and not knoten.has(i):
				bauen(i)
			elif ab > SICHT + 20.0:
				_weg(i)
	if headless:
		return
	for i in knoten:
		if lp.distance_squared_to(_orte[i][0]) < NAH * NAH:
			_bewegen(knoten[i], i, delta)


func _weg(i: int) -> void:
	if knoten.has(i):
		knoten[i].queue_free()
		knoten.erase(i)


func bauen(i: int) -> void:
	var o: Array = _orte[i]
	var n := Node3D.new()
	n.name = "Wegblick%d" % i
	n.transform = Transform3D(Basis(Vector3.UP, o[1]).scaled(Vector3.ONE * GROSS), o[0])
	main.add_child(n)
	knoten[i] = n
	for t in TEILE[o[2]]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, t[0])
		mi.material_override = main.zonen.blick_stoff
		mi.position = t[1]
		mi.visibility_range_end = SICHT + 10.0
		n.add_child(mi)
	if o[2] == 22:
		var xs := []
		var weiss := []
		for f in FEDERN:
			xs.append(Transform3D())
			weiss.append(Color.WHITE)
		var rad: MultiMeshInstance3D = main.unterholz.feld(main.glb_mesh(GLB, "PfauFeder"), xs, weiss, SICHT + 10.0)
		rad.material_override = main.zonen.blick_stoff
		rad.position = Vector3(0, 1.65, 0.45)
		rad.custom_aabb = AABB(Vector3(-2.3, -1.0, -0.5), Vector3(4.6, 3.4, 1.0))
		n.add_child(rad)
		_rad(rad, 0.0)
	var sb := StaticBody3D.new()  # eigener Knoten, weil Kollisionen nicht skaliert sein dürfen
	sb.top_level = true
	sb.position = o[0]
	var cs := CollisionShape3D.new()
	var form := CylinderShape3D.new()
	form.radius = FEST[o[2]][0] * GROSS
	form.height = FEST[o[2]][1] * GROSS
	cs.shape = form
	cs.position.y = form.height * 0.5
	sb.add_child(cs)
	n.add_child(sb)


## Pfauenrad: 0 = zusammengelegt hinter dem Rücken, 1 = ganz offen
func _rad(rad: MultiMeshInstance3D, auf: float) -> void:
	for f in FEDERN:
		var w := (f - (FEDERN - 1) * 0.5) / ((FEDERN - 1) * 0.5)
		var b := Basis(Vector3.RIGHT, lerpf(1.75, 0.12, auf)) * Basis(Vector3.FORWARD, w * lerpf(0.12, 1.42, auf))
		rad.multimesh.set_instance_transform(f, Transform3D(b, Vector3(0, 0, absf(w) * 0.03 + f * 0.006)))


func _bewegen(n: Node3D, i: int, delta: float) -> void:
	var t := uhr + i * 3.7
	match int(_orte[i][2]):
		21:
			var p := fmod(t, 6.0)  # läuft langsam voll, kippt, schlägt zurück
			var w := 0.32 - 0.1 * smoothstep(0.0, 4.6, p)
			if p > 4.6:
				w = lerpf(0.22, -0.55, smoothstep(4.6, 4.95, p)) if p < 5.4 else lerpf(-0.55, 0.32, smoothstep(5.4, 5.65, p))
			var alt: float = n.get_meta("p", 0.0)
			if alt < 5.65 and p >= 5.65:
				_ton(n, "klack", -10.0, 0.7, 16.0)
			n.set_meta("p", p)
			n.get_child(1).rotation.x = w
			n.get_child(2).rotation.y = t * 0.35
		22:
			var wer := _naechster(n, 13.0)
			var alt: float = n.get_meta("p", 0.0)
			var auf := move_toward(alt, 1.0 if wer != Vector3.INF or fmod(t, 24.0) > 16.0 else 0.0, delta * 0.9)
			n.set_meta("p", auf)
			var leib: Node3D = n.get_child(1)
			leib.rotation = Vector3(0.03 * sin(t * 2.0), 0.25 * sin(t * 0.7) * (1.0 - auf), 0)
			var s := smoothstep(0.0, 1.0, auf)
			if auf != alt or auf > 0.99 or alt == 0.0:
				_rad(n.get_child(2), s * (0.97 + 0.03 * sin(t * 14.0)))  # offen zittert das Rad leise
		23:
			for k in 3:
				n.get_child(k + 1).rotation.y = t * [0.9, 0.5, 0.28][k] + k * 2.1
		24:
			n.get_child(1).rotation.y = t * 0.8
			n.get_child(1).position.y = 2.2 + 0.18 * sin(t * 1.3)
			n.get_child(2).rotation.y = -t * 0.45
			n.get_child(2).position.y = 2.15 + 0.1 * sin(t * 0.9 + 1.0)
			var p := fmod(t, 9.0)
			if p < n.get_meta("p", 0.0):
				_ton(n, "z_kling", -12.0, 1.2, 18.0)
			n.set_meta("p", p)
		25:
			var wer := _naechster(n, 30.0)
			var ziel := Vector3(sin(t * 0.4), 1.9, -3.0) if wer == Vector3.INF else n.global_transform.affine_inverse() * (wer + Vector3(0, 1.5, 0))
			var p := fmod(t, 17.0)
			var gaehn := smoothstep(0.0, 1.3, p) * (1.0 - smoothstep(2.4, 3.1, p))
			var zu := maxf(gaehn, 1.0 if fmod(t, 4.3) < 0.16 else 0.0)
			if p < n.get_meta("p", 0.0):
				_ton(n, "z_grollen", -12.0, 1.5, 18.0)
			n.set_meta("p", p)
			n.get_child(1).rotation.x = -0.5 * gaehn
			for k in 2:
				var auge: Node3D = n.get_child(2 + k)
				var r: Vector3 = ziel - auge.position
				var w := Vector2(clampf(atan2(-r.x, -r.z), -0.5, 0.5), clampf(atan2(r.y, Vector2(r.x, r.z).length()), -0.35, 0.35))
				auge.rotation.y = lerp_angle(auge.rotation.y, w.x, minf(1.0, delta * 5.0))
				auge.rotation.x = lerpf(auge.rotation.x, w.y, minf(1.0, delta * 5.0))
				n.get_child(4 + k).rotation.x = lerpf(0.25, -1.45, zu)


## Der nächste Spieler im Umkreis, INF = keiner. Jeder Rechner sieht alle Spieler, also schaut der Kopf bei allen gleich
func _naechster(n: Node3D, weit: float) -> Vector3:
	var best := Vector3.INF
	for p in main.players_node.get_children():
		var ab: float = p.global_position.distance_to(n.global_position)
		if ab < weit:
			weit = ab
			best = p.global_position
	return best


func _ton(n: Node3D, name: String, laut: float, hoch: float, weit: float) -> void:
	if main.local_player.global_position.distance_to(n.global_position) < weit:
		main.play_sfx(name, n.global_position + Vector3(0, 1.5, 0), laut, hoch)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var breit := WF.messen(main)
	for z in breit:
		if breit[z][1] < 3.3:
			f.append("wegfrei: Zone %d nur %.1f m" % [z, breit[z][1]])
	var je := {}
	for i in orte().size():
		var o: Array = _orte[i]
		je[o[2]] = je.get(o[2], 0) + 1
		if not o[0].is_finite() or main.zone_at(o[0]) != o[2] or not im_platz(o).is_empty() or absf(WF.quer(main, o[0])[0]) < R + 2.0:
			f.append("wegblick %d steht falsch" % i)
	for z in ZONEN:
		if je.get(z, 0) < 4:
			f.append("wegblick: Zone %d nur an %d Pfaden" % [z, je.get(z, 0)])
			continue
		var i := _orte.find_custom(func(o): return o[2] == z)
		var da := knoten.has(i)
		if not da:
			bauen(i)
		for t in 40:
			uhr += 0.5
			_bewegen(knoten[i], i, 0.5)
		if not da:
			_weg(i)
	print("WEGBLICK Plätze je Zone ", je, " Fehler: ", f)
	return f


## --wegblick, --wegblick=21,25: vom Weg aus, Tag und Nacht. --wegblick=weg,10,12: nur der Weg dieser Zonen
func posen(nur: PackedStringArray) -> void:
	main.unlocked_zone = 25
	for z in range(1, main.MAX_ZONE + 1):
		if not nur.is_empty() and not str(z) in nur:
			continue
		for tag in [["t", 0.45], ["n", 0.0]]:
			if z in ZONEN and not "weg" in nur:
				main.shot_posen.append(["wb_%d_%s" % [z, tag[0]], _bild_blick.bind(z, tag[1], 6.5, 0)])
				main.shot_posen.append(["wb_%d_fern_%s" % [z, tag[0]], _bild_blick.bind(z, tag[1], 17.0, 1)])
			else:
				main.shot_posen.append(["weg_%d_%s" % [z, tag[0]], _bild_weg.bind(z, tag[1], 0.0)])
				main.shot_posen.append(["wald_%d_%s" % [z, tag[0]], _bild_weg.bind(z, tag[1], 15.0)])


func _bild_blick(z: int, tag: float, weit: float, nr: int) -> void:
	var o: Array = orte().filter(func(e): return e[2] == z)[nr]
	var quer: Array = WF.quer(main, o[0])
	var weg: Vector3 = o[0] - quer[1] * quer[0] + quer[2] * weit
	weg -= WF.quer(main, weg)[1] * WF.quer(main, weg)[0]
	await _hin(z, tag, weg, o[0] if weit < 10.0 else o[0].lerp(weg + (o[0] - quer[1] * quer[0] - weg), 0.5))
	var i := _orte.find(o)
	for t in main.stationen._treffer(knoten[i], main.find_children("*", "MeshInstance3D", true, false), AABB(Vector3(-1.6, 0.3, -1.6), Vector3(3.2, 3.0, 3.2))):
		if not knoten[i].is_ancestor_of(t):
			print("WEGBLICKCHECK z%d %s" % [z, t.get_path()])


## neben = so weit abseits im Wald, Blick längs zum Pfad
func _bild_weg(z: int, tag: float, neben: float) -> void:
	var q: float = lerpf(main.ZR[z - 1], main.ZR[z], 0.3)
	var p := WF.auf_pfad(main, 0, q)
	var ziel := WF.auf_pfad(main, 0, q + 6.0)
	var seit: Vector3 = WF.quer(main, p)[1] * neben
	while neben > 0.0 and main._tree_near(p + seit, 1.0):
		seit += seit.normalized()
	await _hin(z, tag, p + seit, ziel + seit)


func _hin(z: int, tag: float, p: Vector3, ziel: Vector3) -> void:
	main.day_time = tag
	main.world_event = ""
	main.open_overlay("")
	d.klima.force = "trocken"
	main.prog["naechte"] = 1  # kein Vollmond
	main._pose(p + Vector3(0, 0.3, 0), ziel, 0.02)
	main.zonen.sofort(p)
	for i in orte().size():
		if p.distance_to(_orte[i][0]) < SICHT and not knoten.has(i):
			bauen(i)
	main.meld.set_process(false)
	if main.meld.karte:
		main.meld.karte.visible = false
	for k in 12:
		main.zonen.zone_jetzt = z
		main.zonen.w = 0.0
		main.zonen.licht_ziel(10.0)
		main.welt2.deep = smoothstep(16.0, 23.0, float(z))
		await get_tree().process_frame
	main._pose(main.local_player.global_position, ziel, 0.02)
	await get_tree().create_timer(1.0).timeout
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(64, 36, Image.INTERPOLATE_LANCZOS)
	var l := []
	for y in range(0, 24):  # ohne Hand und Leiste
		for x in 64:
			l.append(im.get_pixel(x, y + 4).get_luminance())
	l.sort()
	print("HELL z%d tag %.2f mittel %.3f dunkelstes Viertel %.3f" % [z, tag, l.reduce(func(s, v): return s + v, 0.0) / l.size(), l[l.size() / 4]])
