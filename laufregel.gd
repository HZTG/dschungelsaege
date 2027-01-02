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
const KOPF := "(Kopf|Head|_Kunde\\d|_Helfer\\d|_Opa|_Baeckerin|_Ausrufer)"   # daran erkennt man Leute, die nur dastehen
const LEUTE_S := 1.0         # wer so lange gegen einen drückt, will wirklich durch
const SEITE := [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]

var main: Node
var headless := DisplayServer.get_name() == "headless"
var liste: Array = []
var nah: Array = []
var leute := {}              # Update 224: Kopf -> {n, k ...}. Auch wer nur dasteht, ist fest, sonst läuft man ihm mitten durchs Gesicht
var ist_kopf := {}           # Netz im Bild -> halbe Breite, 0 = kein Kopf
var kopf_re := RegEx.create_from_string(KOPF)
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
		_leute_suchen(lp)
	for h in leute:
		if is_instance_valid(h):
			_klemmt(leute[h], lp, Vector3(_mitte(h).x, lp.global_position.y - 0.3, _mitte(h).z), delta)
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


## Köpfe auf Augenhöhe, die keiner angemeldet hat
func _leute_suchen(lp: Node3D) -> void:
	var da := {}
	var eigen := {}
	for e in nah:
		eigen[e.n] = true
	var o := lp.global_position
	for id in RenderingServer.instances_cull_aabb(AABB(o + Vector3(-3.5, 0.9, -3.5), Vector3(7.0, 0.9, 7.0)), main.get_world_3d().scenario):
		var h := instance_from_id(id) as MeshInstance3D
		if h == null or h.mesh == null or not h.is_visible_in_tree() or h.get_parent() == main.interact:
			continue
		if not ist_kopf.has(id):
			var b := h.get_aabb().size
			var kopf := maxf(b.x, b.z) < 2.0 and kopf_re.search(str(h.name) + " " + h.mesh.resource_name) != null
			ist_kopf[id] = clampf(maxf(b.x, b.z) * 0.5 - 0.05, 0.3, 0.5) if kopf else 0.0
		if ist_kopf[id] == 0.0:
			continue
		var v: Node = h
		while v and v != main and not eigen.has(v) and v != main.players_node:
			v = v.get_parent()
		if v != main:
			continue
		da[h] = leute.get(h, {"n": h, "koerper": ist_kopf[id], "eng": 0.0, "durch": true, "warte": LEUTE_S})
		_koerper(da[h])
	for h in leute:
		if not da.has(h):
			leute[h].k.queue_free()
	leute = da


func _mitte(h: MeshInstance3D) -> Vector3:
	return h.global_transform * h.get_aabb().get_center()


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
	if ab >= 0.15 or not will or _platt(lp.global_position - e.get("eng_ort", Vector3.INF)).length() > 0.6:   # kommt voran (Tempo zählt nicht: am Tier zittert er nur)
		e.eng = 0.0
		e["eng_ort"] = lp.global_position
	else:
		e.eng = float(e.eng) + delta
	if ab < -0.12 or e.eng > float(e.get("warte", KLEMMT_S)):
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
