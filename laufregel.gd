extends Node
## Update 222: Kein Tier und keine Figur läuft einem ins Gesicht. Wer umherläuft, meldet sich einmal an: main.laufregel.dazu(knoten, abstand, {...}).
## Danach bewegt das eigene Modul ihn wie immer, hier wird er zuletzt im Bild um die Spieler herum geschoben (nur auf diesem Rechner, nur zu sehen).
## Um Häuser, Bäume, Felsen und Zäune geht es schon beim Laufen selbst: lagerplan.schritt und lagerplan.geh.
## Große Tiere haben einen festen Körper auf eigener Schicht: Kamera, Axt und Blick gehen hindurch, nur der Spieler nicht. Klemmt er, wird das Tier durchlässig.

const SICHT := 14.0          # weiter weg wird nichts gerechnet
const TAKT := 0.25
const SCHICHT := 8           # nur eigene Figur und Tiere stoßen daran
const GESICHT := 1.3         # so weit bleibt Fliegendes von den Augen weg
const ICH_R := 0.4           # halbe Breite des Spielers
const KLEMMT_S := 1.0
const HOCH := 2.5            # steht einer auf dem Dach, läuft das Tier unten ungestört
const SEITE := [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]

var main: Node
var headless := DisplayServer.get_name() == "headless"
var liste: Array = []
var nah: Array = []
var takt := 0.0
var orte := {}               # Spieler -> Ort im letzten Bild


func _init() -> void:
	process_priority = 90    # nach allen, die etwas bewegen, vor hud2.gd und interact.gd


## abstand: Mitte zu Mitte in m. wie: "koerper" halbe Breite des festen Körpers, "huepft" kleine Tiere hüpfen weg,
## "fest" sein Modul setzt den Ort jedes Mal ganz neu, "aus" Callable: gerade nicht schieben (getragen, sitzt, liegt)
func dazu(n: Node3D, abstand := 1.5, wie := {}) -> void:
	if headless:
		return
	var e := {"n": n, "r": abstand, "koerper": float(wie.get("koerper", 0.0)), "huepft": bool(wie.get("huepft", false)), "fest": bool(wie.get("fest", false)),
		"aus": wie.get("aus", Callable()), "off": Vector3.ZERO, "zuletzt": Vector3.INF, "basis": Vector3.ZERO, "hoch": 0.0, "t": randf() * TAU, "eng": 0.0, "durch": false}
	liste.append(e)


## Fliegendes: derselbe Ort, aber nie direkt vor den Augen
func gesicht(p: Vector3) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	return weg_von(p, cam.global_position) if cam else p


static func weg_von(p: Vector3, auge: Vector3) -> Vector3:
	var d := p - auge
	var l := d.length()
	if l >= GESICHT:
		return p
	return auge + (d / l if l > 0.01 else Vector3.UP) * GESICHT


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game or main.local_player == null:
		return
	var lp: Node3D = main.local_player
	takt -= delta
	if takt <= 0.0:
		takt = TAKT
		_umsehen(lp)
	if nah.is_empty():
		orte.clear()
		return
	var mitten := _mitten(lp, delta)
	for e in nah:
		if is_instance_valid(e.n):
			_dran(e, lp, mitten, delta)


func _umsehen(lp: Node3D) -> void:
	lp.collision_mask |= SCHICHT
	var o := lp.global_position
	nah = []
	for i in range(liste.size() - 1, -1, -1):
		var e: Dictionary = liste[i]
		if not is_instance_valid(e.n):
			if is_instance_valid(e.get("k")):
				e.k.queue_free()
			liste.remove_at(i)
			continue
		var n: Node3D = e.n
		if n.is_visible_in_tree() and n.global_position.distance_squared_to(o) < SICHT * SICHT:
			nah.append(e)
			if e.koerper > 0.0:
				_koerper(e)
		elif e.zuletzt != Vector3.INF:
			_los(e)


func _los(e: Dictionary) -> void:
	e.zuletzt = Vector3.INF
	e.off = Vector3.ZERO
	e.hoch = 0.0
	if is_instance_valid(e.get("k")):
		e.k.collision_layer = 0


func _koerper(e: Dictionary) -> void:
	if not e.has("k"):
		var k := AnimatableBody3D.new()
		k.sync_to_physics = false
		k.collision_mask = 0
		k.collision_layer = 0
		var cs := CollisionShape3D.new()
		var z := CylinderShape3D.new()
		z.height = 2.4           # so hoch, dass keiner daraufspringt
		cs.shape = z
		cs.position.y = 1.2
		k.add_child(cs)
		add_child(k)
		e["k"] = k
		e["form"] = z
	e.form.radius = e.koerper * e.n.global_basis.get_scale().x


## Um wen läuft man herum: [Ort, Bewegung, Zuschlag]
func _mitten(lp: Node3D, delta: float) -> Array:
	var m := []
	for p in main.players_node.get_children():
		var o: Vector3 = p.global_position
		if p.visible and o.distance_squared_to(lp.global_position) < 900.0:
			m.append([o, (o - orte.get(p, o)) / maxf(delta, 0.001), 0.5 if p.riding else 0.0])
		orte[p] = o
	var cam := get_viewport().get_camera_3d()
	if cam and lp.cam == cam and cam.global_position.distance_to(lp.global_position) > 2.6:   # von hinten gesehen steht die Kamera für sich
		m.append([cam.global_position - Vector3(0, 1.5, 0), Vector3.ZERO, -0.4])
	return m


func _dran(e: Dictionary, lp: Node3D, mitten: Array, delta: float) -> void:
	var n: Node3D = e.n
	if (e.aus as Callable).is_valid() and e.aus.call() or not n.is_visible_in_tree():
		_los(e)
		return
	var q := n.global_position
	if e.hoch != 0.0 and e.zuletzt != Vector3.INF and is_equal_approx(q.y, e.zuletzt.y):
		q.y -= e.hoch
	var p := schieben(e, q, mitten, delta)
	e.hoch = absf(sin(e.t)) * 0.14 if e.huepft and e.eilt else 0.0
	e.t += delta * 15.0
	if e.off != Vector3.ZERO or e.hoch != 0.0 or p != n.global_position:
		n.global_position = p + Vector3(0, e.hoch, 0)
	e.zuletzt = n.global_position
	if e.has("k"):
		_klemmt(e, lp, p, delta)


## Wo das Tier diesmal steht. q: wohin sein Modul es gestellt hat. Weicht der Spieler, geht es von selbst zurück auf seinen Weg
func schieben(e: Dictionary, q: Vector3, mitten: Array, delta: float) -> Vector3:
	var gang := Vector3.ZERO     # eigener Schritt des Tiers
	if e.zuletzt == Vector3.INF:
		e.off = Vector3.ZERO
		e.basis = q
	else:
		var a := _platt(q).distance_to(_platt(e.zuletzt))
		var b := _platt(q).distance_to(_platt(e.basis))
		if a < 0.0005:           # niemand hat es bewegt
			q = Vector3(e.basis.x, q.y, e.basis.z)
		else:
			if e.off != Vector3.ZERO and not e.fest and a <= b or minf(a, b) > 3.0:
				e.off = Vector3.ZERO   # sein Modul rechnet vom verschobenen Ort weiter
			gang = _platt(q - (e.basis if e.fest or b < a else e.zuletzt))
			e.basis = q
	gang /= maxf(delta, 0.001)
	var tempo := maxf(1.3 if e.koerper > 0.0 else 12.0, gang.length() * 1.4)
	e["eilt"] = false
	var p: Vector3 = q + e.off
	if e.off != Vector3.ZERO:
		var zurueck := maxf(1.3, gang.length() * 1.5)
		p = q + (e.off as Vector3).move_toward(Vector3.ZERO, zurueck * delta)
		tempo += zurueck         # sonst zieht der eigene Weg stärker, als der Spieler schiebt
		e.eilt = true
	for m in mitten:
		var r: float = e.r + m[2]
		var d := _platt(p - m[0])
		var l := d.length()
		if l >= r or absf(p.y - m[0].y) > HOCH:
			continue
		var dir := d / l if l > 0.05 else Vector3(sin(e.t), 0, cos(e.t))
		var v := _platt(m[1]) - gang
		var quer := dir.cross(Vector3.UP)
		if v.length() > 0.2 and dir.dot(v.normalized()) > 0.3:   # laufen sie aufeinander zu, weicht es zur Seite aus
			dir = (dir + quer * (-1.0 if quer.dot(v) > 0.0 else 1.0) * minf(delta * v.length() / r, 0.5)).normalized()
		for w in SEITE:
			var hin: Vector3 = _platt(m[0]) + dir.rotated(Vector3.UP, w) * r + Vector3(0, p.y, 0)
			var weg := hin - p
			if weg.length() > 0.02 and main.lplan._wand(p, weg.normalized(), weg.length() + 0.25):
				continue             # dort steht etwas, andere Seite
			p = p.move_toward(hin, tempo * delta)
			e.eilt = tempo * delta > 0.0 and weg.length() > 0.004
			break
	e.off = _platt(p - q)
	return p


## Fester Körper mitführen. Steckt der Spieler darin oder kommt er nicht weg, geht er hindurch, bis er wieder frei steht
func _klemmt(e: Dictionary, lp: Node3D, p: Vector3, delta: float) -> void:
	e.k.global_position = p
	var ab := _platt(lp.global_position - p).length() - float(e.form.radius) - ICH_R
	var will: bool = Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.3
	var steht: bool = _platt(lp.velocity).length() < 0.6
	e.eng = float(e.eng) + delta if ab < 0.15 and will and steht else 0.0
	if ab < -0.12 or e.eng > KLEMMT_S:
		e.durch = true
	elif ab > 0.2:
		e.durch = false
	e.k.collision_layer = 0 if e.durch else SCHICHT


static func _platt(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if weg_von(Vector3(0.2, 0, 0), Vector3.ZERO).length() < GESICHT - 0.01 or weg_von(Vector3(5, 0, 0), Vector3.ZERO) != Vector3(5, 0, 0):
		f.append("laufregel Gesicht")
	for fest in [false, true]:
		for koerper in [0.0, 0.6]:
			var e := {"r": 1.5, "koerper": koerper, "fest": fest, "off": Vector3.ZERO, "zuletzt": Vector3.INF, "basis": Vector3.ZERO, "t": 1.0}
			var ich := Vector3(0, 900, 0)      # hoch oben: da steht nichts im Weg
			var n := ich + Vector3(-5, 0, 0.01)
			var weg := n
			var eng := INF
			for i in 900:                      # läuft genau durch den Spieler hindurch
				weg = (weg if fest else n).move_toward(ich + Vector3(5, 0, 0), 0.03)
				n = schieben(e, weg, [[ich, Vector3.ZERO, 0.0]], 1.0 / 60.0)
				e.zuletzt = n
				eng = minf(eng, n.distance_to(ich))
			if eng < 1.35 or n.distance_to(ich + Vector3(5, 0, 0)) > 0.2:
				f.append("laufregel fest %s Körper %.1f: %.2f m am Spieler, Ende %s" % [fest, koerper, eng, n - ich])
	return f


# ---------------------------------------------------------------- Bilder und Messung (--regel222)

## Schaut sek lang zu und meldet: kleinster Abstand je Tier, wer in etwas Festem steckt, Kosten. bild: sobald eines so nah ist, reicht es
func _zusehen(name_: String, sek: float, bild := 0.0) -> void:
	var lp: Node3D = main.local_player
	var min_ := {}
	var drin := {}
	var drin_basis := {}
	var bilder := 0
	var ende := Time.get_ticks_msec() + int(sek * 1000.0)
	while Time.get_ticks_msec() < ende:
		await get_tree().process_frame
		bilder += 1
		var naechstes := INF
		for e in nah:
			if not is_instance_valid(e.n) or e.zuletzt == Vector3.INF:
				continue
			var s := "%s %s" % [(e.n.get_script().resource_path.get_file() if e.n.get_script() else String(e.n.name)), e.n.get_instance_id() % 1000]
			var l := _platt(e.n.global_position - lp.global_position).length()
			naechstes = minf(naechstes, l)
			if l < min_.get(s, [INF])[0]:
				min_[s] = [l, e.r]
			for was in [[drin, e.n.global_position], [drin_basis, e.basis]]:
				var q := PhysicsPointQueryParameters3D.new()
				q.position = was[1] + Vector3(0, 0.6, 0)
				q.collision_mask = 1
				for h in main.get_world_3d().direct_space_state.intersect_point(q, 4):
					if h.collider is StaticBody3D:
						was[0][s] = int(was[0].get(s, 0)) + 1
		if naechstes < bild:
			break
	print("REGEL %s: %d Bilder, %d nah, Abstand %s, in Festem %s (ohne Schieben %s)" % [name_, bilder, nah.size(),
		", ".join(min_.keys().map(func(k): return "%s %.2f/%.1f" % [k, min_[k][0], min_[k][1]])), drin, drin_basis])
	var t0 := Time.get_ticks_usec()
	for i in 200:
		_process(0.0001)
	var t1 := Time.get_ticks_usec()
	for i in 1000:
		main.lplan._wand(lp.global_position, Vector3(sin(i), 0, cos(i)), 1.2)
	print("REGEL Kosten: %.3f ms je Bild bei %d nahen, ein Schritt %.4f ms" % [(t1 - t0) / 200000.0, nah.size(), (Time.get_ticks_usec() - t1) / 1.0e6])


func posen() -> void:
	var ct: Node = main.funktionen.camptiere
	main.shot_posen.append(["r_moosi", func():
		main.day_time = 0.4
		main.prog["moosi"] = {"n": 9}
		var la: Array = ct.moosi_lage(0.4)
		main._pose(la[0] + la[1] * 6.0 + Vector3(0, 0.2, 0), la[0] + Vector3(0, 0.7, 0), -0.1)
		await _zusehen("Moosi geht auf mich zu", 40.0, 2.35)])
	main.shot_posen.append(["r_moosi_vorbei", func(): await _zusehen("Moosi geht an mir vorbei", 45.0)])
	main.shot_posen.append(["r_gans", func():
		main.day_time = 0.4
		main._pose(ct.gans_ort(0.4 * ct.TAG_S + 4.0) + Vector3(0, 0.2, 0), ct.gans_ort(0.4 * ct.TAG_S), -0.2)
		await _zusehen("Gerda", 20.0)])
	main.shot_posen.append(["r_mitte", func():
		main.day_time = 0.4
		main._pose(main.CENTER + Vector3(0, 0.3, 6), main.CENTER, -0.1)
		await _zusehen("Lagermitte", 40.0)])
	main.shot_posen.append(["r_kapi", func():
		main.prog["kapi"] = 3
		main.prog["kapistall"] = {"stufe": 4}
		var n: Node3D = main.funktionen.kapistall.node
		main._pose(n.global_transform * Vector3(0, 0.4, -1.5), n.global_transform * Vector3(0, 0.8, 1.5), -0.2)
		await _zusehen("Kapistall", 40.0)])
	main.shot_posen.append(["r_hof", func():
		var th: Node = main.funktionen.tierhof
		main.funktionen.orte_alle = true
		var d := {}
		for a in th.TIER:
			d[a] = th.jetzt() - 9999.0
		main.prog["eier"] = {"da": d, "von": {}}
		await get_tree().create_timer(4.0).timeout
		main._pose(th.node.global_transform * Vector3(0, 0.4, -1.5), th.node.global_transform * Vector3(0, 0.5, 2.0), -0.2)
		await _zusehen("Tierhof", 40.0)])
	main.shot_posen.append(["r_affen", func():
		var m: Dictionary = main.monkeys[0]
		main._pose(m.pos + Vector3(3, 0.3, 0), m.pos, -0.2)
		await _zusehen("Affen", 40.0)])
	main.shot_posen.append(["r_helfer", func():
		main._hw_ensure(4)
		await get_tree().create_timer(6.0).timeout
		var w: Dictionary = main.workers[0]
		main._pose(w.pos + Vector3(2.5, 0.3, 0), w.pos, -0.2)
		await _zusehen("Helfer", 40.0)])
