extends "res://zielmodul.gd"
## Update 218: die Kopfüber-Höhle. In Zone 4 steht ein Baum auf dem Kopf, darunter liegt eine große Höhle, in der die Bäume von der Decke wachsen.
## Der Weg: Kipp-Ring A dreht dich an die Decke, dort liegt das Dorf der Kopfüberlinge. Ring B bringt dich hinunter auf die Insel im See,
## Ring C hinunter vor das Tor. Drei Schlafblumen wollen geweckt werden, aber nur von jemandem, der genauso herum steht wie sie.
## Dann lacht das Tor, und dahinter wartet der Kopfüber-Baum fürs Haus (einrichten.gd, einmal je Spieler).
## Holz: ein gefällter Baum fällt nach oben. Zwei Kopfüberlinge rollen den Stamm in die Rinne, das Wasserrad trägt ihn nach unten vor deine Füße.
## Der Host entscheidet (req_*). Das Drehen macht jeder für sich (player.kippen), die anderen sehen es über sync_state.
## Stand: prog.hoehle {f: 1 gesehen, wer: {Name: 1 hat den Baum}}. Blumen und Bäume gelten nur, solange jemand unten ist.
## Bild und Bewegung: hoehle_drin.gd, Modelle: art/hoehle.py

const DRIN := preload("res://hoehle_drin.gd")
const ZONE := 4
const EINGANG := Vector3(-73.0, 0, 428.0)   # fester Platz am Waldweg, dort steht sonst nichts
const EINGANG_RY := -1.77
const R := 5.4
const TIEF := -2300.0           # hinter den verborgenen Orten (verborgen.gd)
const NEU_S := 150.0            # so lange wächst ein Baum nach
const HIEBE := 6
const STAEMME := 2              # so viel Holz gibt ein Baum
const WEG_S := 11.0             # so lange ist der Stamm unterwegs, bis er unten liegt
const LEER_S := 45.0            # so lange ist niemand mehr da, dann schlafen die Blumen wieder
const RING_NAH := 1.9

var drin: Node                  # hoehle_drin.gd, nur gebaut, solange man unten ist
var blumen := [0, 0, 0]
var steht: Array = []
var hiebe: Array = []
var weg_bis: Array = []         # Host: ms
var last_ms := {}
var leer := 0.0
var acc := 0.0
var fern_alt := 0.0             # Sichtweite der Kamera draußen
var oben_alt := false           # Handy: draußen Sicht von oben


# ---------------------------------------------------------------- Eingang: Platz im Wald

## Abstand zum Platz: der Baum selbst und schräg davor zum Weg hin, damit man ihn sieht
static func im_platz(p: Vector3, r: float) -> bool:
	if absf(p.x - EINGANG.x) > 20.0 or absf(p.z - EINGANG.z) > 20.0:
		return false
	var l := Basis(Vector3.UP, EINGANG_RY).inverse() * Vector3(p.x - EINGANG.x, 0, p.z - EINGANG.z)
	return l.length() < R + r or l.distance_to(Vector3(3.2, 0, -5.4)) < 2.0 + r or l.distance_to(Vector3(-3.2, 0, -5.4)) < 2.0 + r


## spaetzonen.frei_halten fragt mit. Erst wenn alle Bäume gewürfelt sind, sonst verschiebt sich der Zufall (wegfrei.gd räumt danach)
static func frei_halten(main_: Node, p: Vector3, r := 0.0) -> bool:
	return main_.trees_base > 0 and im_platz(p, r)


func offen() -> bool:
	return int(main.unlocked_zone) >= ZONE


func bauen() -> void:
	steht.resize(DRIN.BAEUME.size())
	hiebe.resize(DRIN.BAEUME.size())
	weg_bis.resize(DRIN.BAEUME.size())
	steht.fill(true)
	hiebe.fill(0)
	weg_bis.fill(0)
	node = Node3D.new()
	node.name = "KopfHoehleEingang"
	main.add_child(node)
	node.position = EINGANG
	node.rotation.y = EINGANG_RY
	for m in ["HTor0", "HTorGlut"]:
		var mi: MeshInstance3D = fk.teil(node, "hoehle", m, Vector3.ZERO)
		mi.material_override = main.zonen.blick_stoff
		mi.visibility_range_end = 220.0
	var b := StaticBody3D.new()     # Krone rundherum, vorne offen
	node.add_child(b)
	for i in 11:
		var w := deg_to_rad(50.0 + i * 26.0)
		var cs := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = 0.95
		c.height = 3.4
		cs.shape = c
		cs.position = Vector3(sin(w) * 3.0, 1.7, -cos(w) * 3.0)
		b.add_child(cs)
	fk.kollision(node, [[Vector3(5.0, 1.2, 5.0), Vector3(0, 3.6, 0)], [Vector3(1.6, 5.0, 1.6), Vector3(0, 6.5, 0)]])
	if headless:
		return
	var l := OmniLight3D.new()
	l.light_color = Color(0.35, 1.0, 0.85)
	l.light_energy = 2.0
	l.omni_range = 6.0
	l.position = Vector3(0, 1.3, -2.6)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 50.0
	node.add_child(l)
	var p := CPUParticles3D.new()   # Blätter fallen nach oben
	p.mesh = main.glb_mesh("res://models/hoehle.glb", "HBlatt")
	p.material_override = main.zonen.blick_stoff
	p.amount = 14
	p.lifetime = 7.0
	p.direction = Vector3.UP
	p.spread = 20.0
	p.gravity = Vector3(0, 0.12, 0)
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.2
	p.angular_velocity_max = 90.0
	p.angle_max = 180.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 3.4
	p.position = Vector3(0, 2.6, 0)
	p.visibility_range_end = 70.0
	node.add_child(p)


# ---------------------------------------------------------------- Unten

static func ort() -> Vector3:
	return Vector3(4000.0, 0, TIEF)


static func innen(p: Vector3) -> bool:
	return p.x > 3900.0 and absf(p.z - TIEF) < 80.0


func leute() -> Array:
	return main.players_node.get_children().filter(func(p): return innen(p.global_position))


func daten_() -> Dictionary:
	return daten("hoehle")


func hat_baum(name_: String) -> bool:
	return int(main.prog.get("hoehle", {}).get("wer", {}).get(name_, 0)) == 1


func tor_auf() -> bool:
	return blumen.min() == 1


## Weltkarte: Fragezeichen gibt es keins, der Ort steht dort, sobald jemand davor war
func karte() -> Array:
	return [[EINGANG, "Kopfüber-Höhle", "vb_hoehle", true]] if main.prog.get("hoehle", {}).get("f", 0) else []


## Kleine Karte: [Mitte, Halbmesser, Farbe] von der Halle, dem See und den Kipp-Ringen
func karte_innen() -> Array:
	var a := []
	for i in 17:
		var z := 31.0 - 4.0 * i
		a.append([ort() + Vector3(0, 0, z), 3.0 if z > 26.0 or absf(z + 25.0) < 1.5 else 7.0 if z > 21.0 or z < -20.0 else 11.0, Color(0.3, 0.33, 0.55)])
	for x in [-7.0, 0.0, 7.0]:
		a.append([ort() + Vector3(x, 0, -4), 5.0, Color(0.3, 0.6, 0.85)])
	a.append([ort() + Vector3(0, 0, -4), 3.0, Color(0.35, 0.65, 0.5)])
	for r in DRIN.RINGE:
		a.append([ort() + r, 1.3, Color(0.4, 1.0, 0.85)])
	return a


func _process(delta: float) -> void:
	var lp = main.local_player if main else null
	if main == null or not main.in_game or lp == null or not is_instance_valid(lp):
		if drin:
			_weg(null)
		return
	var hier := innen(lp.global_position)
	if lp.kopf and (not hier or lp.global_position.y > 16.0):
		lp.kippen(false, Vector3.INF, true)
	if hier and drin == null:
		_errichten()
	elif not hier and drin:
		_weg(lp)
	if drin and not headless:
		lp.cam.far = 90.0
		if lp.mob:  # von oben sähe man nur Fels
			oben_alt = true
			lp.sicht_oben(false)
		drin.bild(delta)
	acc += delta
	if acc > 0.5:
		if host():
			_host(acc)
		acc = 0.0


## Host, zweimal je Sekunde: Bäume wachsen nach, ohne Leute schlafen die Blumen wieder ein
func _host(sek: float) -> void:
	var jetzt := Time.get_ticks_msec()
	for i in steht.size():
		if not steht[i] and jetzt > int(weg_bis[i]):
			baum_da.rpc(i)
	if offen() and not daten_().has("f") and main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(EINGANG) < 26.0):
		daten_()["f"] = 1
		main.sync_prog.rpc(main.prog)
	leer = 0.0 if not leute().is_empty() else leer + sek
	if leer > LEER_S and blumen.max() == 1:
		blumen_stand.rpc([0, 0, 0], -1)


func _errichten() -> void:
	drin = DRIN.new()
	drin.name = "KopfHoehleInnen"
	drin.main = main
	drin.sp = self
	add_child(drin)
	drin.node = Node3D.new()
	drin.node.name = "KopfHoehle"
	main.add_child(drin.node)
	drin.node.global_position = ort()
	drin.bauen()
	if headless:
		return
	fern_alt = main.local_player.cam.far


func _weg(lp) -> void:
	drin.node.queue_free()
	drin.queue_free()
	drin = null
	if lp == null or headless:
		return
	lp.cam.far = fern_alt
	if oben_alt:
		oben_alt = false
		lp.sicht_oben(true)


@rpc("any_peer", "call_local", "reliable")
func req_rein() -> void:
	if not multiplayer.is_server() or not offen():
		return
	var s: int = main._sender()
	var p: Node3D = main._player(s)
	if p == null or main._flat(p.global_position).distance_to(EINGANG) > 12.0:
		return
	stand_an.rpc_id(s, blumen, steht)
	rein.rpc_id(s)


func fuer_neue(id: int) -> void:
	stand_an.rpc_id(id, blumen, steht)


@rpc("authority", "call_local", "reliable")
func stand_an(b: Array, st: Array) -> void:
	if b.size() != 3 or st.size() != DRIN.BAEUME.size():
		return
	blumen = b.duplicate()
	steht = st.duplicate()
	if drin:
		drin.zeigen()


@rpc("authority", "call_local", "reliable")
func rein() -> void:
	main.open_overlay("")
	main._fade(func():
		main.teleport_to(ort() + DRIN.START)
		main.local_player.yaw = 0.0
		main.show_banner("KOPFÜBER-HÖHLE", "Hier wachsen die Bäume von der Decke"))


## Heim geht es immer, von beiden Leitern aus und für jeden allein
func raus() -> void:
	main._fade(func():
		if main.local_player.kopf:
			main.local_player.kippen(false, Vector3.INF, true)
		var vorn := Basis(Vector3.UP, EINGANG_RY) * Vector3(0, 0, -1)
		main.teleport_to(EINGANG + vorn * 6.6)
		main.local_player.yaw = EINGANG_RY)


## Der eigene Spieler dreht sich im Kipp-Ring i um. Wer das Wackeln ausgeschaltet hat, bekommt eine kurze Blende statt der Drehung
func drehen(i: int) -> void:
	var lp = main.local_player
	if lp.kipp_t < 1.0 or lp.riding and not lp.is_on_floor():
		return
	var an: bool = not lp.kopf
	var r: Vector3 = DRIN.RINGE[i]
	var ziel := ort() + Vector3(r.x, DRIN.H - 0.05 if an else r.y + 0.05, r.z)
	main.play_sfx("schwung", null, -4.0, 0.7)
	main.play_sfx("z_kling", null, -6.0, 1.3 if an else 0.9)
	if main.cfg.shake:
		lp.kippen(an, ziel)
	else:
		main._fade(func(): lp.kippen(an, ziel, true))


# ---------------------------------------------------------------- Bäume an der Decke

## Für player.gd: Zielen und Hacken. Vom Boden aus trifft man die Spitze, an der Decke den Fuß.
func info(i: int) -> Dictionary:
	if i < 0 or i >= steht.size():
		return {}
	var p: Vector3 = ort() + DRIN.BAEUME[i]
	var k: bool = main.local_player.kopf
	return {"name": tr("Deckentanne"), "pos": p + Vector3(0, DRIN.H - 2.7 if k else 0.0, 0), "r": 0.45 if k else 0.24, "h": 4.0, "hp": float(HIEBE - int(hiebe[i])), "max": float(HIEBE),
		"alive": steht[i], "locked": false, "msg": "", "color": Color(0.6, 0.42, 0.54)}


@rpc("any_peer", "call_local", "reliable")
func req_hack(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= steht.size() or not steht[i]:
		return
	var s: int = main._sender()
	var p = main._player(s)
	var jetzt := Time.get_ticks_msec()
	if p == null or not innen(p.global_position) or main._flat(p.global_position).distance_to(main._flat(ort() + DRIN.BAEUME[i])) > 5.5 or jetzt - int(last_ms.get(s, 0)) < main.tool_cd_fuer(s) * 700.0:
		return
	last_ms[s] = jetzt
	hieb.rpc(i, int(hiebe[i]) + 1)
	if int(hiebe[i]) >= HIEBE:
		_faellt(i)


func _faellt(i: int) -> void:
	weg_bis[i] = Time.get_ticks_msec() + int(NEU_S * 1000.0)
	baum_faellt.rpc(i)
	await get_tree().create_timer(WEG_S).timeout
	if host() and main.in_game:
		for k in STAEMME:  # so viel wert wie ein Stamm aus der Zone, in der die Höhle liegt
			main._server_spawn_drop(ort() + DRIN.AUSGABE + Vector3(0, 0, -0.7 + 1.4 * k), "holz", main.zone_value(ZONE), ZONE)


@rpc("authority", "call_local", "reliable")
func hieb(i: int, n: int) -> void:
	hiebe[i] = n
	if drin:
		drin.baum_wackelt(i)


@rpc("authority", "call_local", "reliable")
func baum_faellt(i: int) -> void:
	steht[i] = false
	if drin:
		drin.baum_faellt(i)


@rpc("authority", "call_local", "reliable")
func baum_da(i: int) -> void:
	steht[i] = true
	hiebe[i] = 0
	if drin:
		drin.baum_waechst(i)


# ---------------------------------------------------------------- Blumen, Tor, Belohnung

## Steht dieser Spieler so herum wie die Blume und ist er nah genug?
func passt(p: Node3D, i: int) -> bool:
	return p != null and innen(p.global_position) and p.kopf == DRIN.BLUMEN[i][1] and main._flat(p.global_position).distance_to(main._flat(ort() + DRIN.BLUMEN[i][0])) < 4.0


@rpc("any_peer", "call_local", "reliable")
func req_blume(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i > 2 or blumen[i] == 1 or not passt(main._player(main._sender()), i):
		return
	var b := blumen.duplicate()
	b[i] = 1
	blumen_stand.rpc(b, i)


## neu: diese Blume ist gerade aufgewacht, -1 = alle schlafen wieder
@rpc("authority", "call_local", "reliable")
func blumen_stand(b: Array, neu: int) -> void:
	blumen = b.duplicate()
	if drin:
		drin.blume_wacht(neu)


@rpc("any_peer", "call_local", "reliable")
func req_schatz() -> void:
	if not multiplayer.is_server() or not tor_auf():
		return
	var s: int = main._sender()
	var p: Node3D = main._player(s)
	if p == null or not innen(p.global_position) or main._flat(p.global_position).distance_to(main._flat(ort() + DRIN.SOCKEL)) > 5.0:
		return
	schatz(s)


## Host: einmal je Spieler. Gibt zurück, ob es etwas gab
func schatz(s: int) -> bool:
	var nm: String = main._pname(s)
	if hat_baum(nm):
		return false
	var d := daten_()
	if not d.has("wer"):
		d["wer"] = {}
	d.wer[nm] = 1
	d["f"] = 1
	var g: float = 6.0 * main.zone_value(ZONE) * main.lohn_mult()
	main.money += g
	main.funktionen.erfahrung.geben(s, "fund")
	main._send_team(0, "%s hat den Kopfüber-Baum gefunden. +%s Geld" % [nm, main.fmt(g)])
	main._tell(s, "Er wartet in der Möbelkiste in deinem Haus. Bauen kostet dich kein Holz.")
	main.sync_prog.rpc(main.prog)
	schatz_fx.rpc()
	return true


@rpc("authority", "call_local", "reliable")
func schatz_fx() -> void:
	if drin and not headless:
		main.play_sfx("fanfare", null, -5.0)
		drin.funken(DRIN.SOCKEL + Vector3(0, 1.6, 0), Color(1.0, 0.85, 0.4), 30)


## Ein Kopfüberling sagt etwas, alle hören es
@rpc("any_peer", "call_local", "reliable")
func req_reden(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= DRIN.LEUTE.size() or main._player(main._sender()) == null:
		return
	redet.rpc(i, randi() % 64, main._player(main._sender()).kopf)


@rpc("authority", "call_local", "reliable")
func redet(i: int, n: int, richtig: bool) -> void:
	if drin:
		drin.sagt(i, n, richtig)


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if drin:
		return drin.target()
	if main.local_player and main._flat(main.local_player.global_position).distance_to(EINGANG) < 9.0 and offen() and fk.schaut(node.to_global(Vector3(0, 1.3, -2.4)), 5.6, 0.72):
		return ["rein"]
	return []


func prompt(t: Array) -> String:
	return "[E] Kopfüber hineinklettern" if t[0] == "rein" else drin.prompt(t) if drin else ""


func use(t: Array) -> void:
	if t[0] == "rein":
		req_rein.rpc_id(1)
	elif drin:
		drin.use(t)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var alt: Dictionary = main.prog.get("hoehle", {}).duplicate(true)
	var geld_: float = main.money
	var wo: Vector3 = lp.global_position
	var yaw: float = lp.yaw
	if main.zone_at(EINGANG) != ZONE or main._on_trail(EINGANG, R + 1.0) or not main.draussen.frei_halten(EINGANG):
		f.append("hoehle Lage")
	for i in main.t_pos.size():
		if absf(main.t_pos[i].x - EINGANG.x) < 9.0 and absf(main.t_pos[i].y - EINGANG.z) < 9.0 and im_platz(main.tree_pos(i), 0.3):
			f.append("hoehle Baum im Eingang %d" % i)
	for p in [main.funktionen.musikanten.pos(ZONE), main.funktionen.zonenleute.ort(ZONE).p, main.lichtung_pos(ZONE)] + main._truck_spots(ZONE):
		if main._flat(p).distance_to(EINGANG) < R + 6.0:
			f.append("hoehle jemand im Eingang %s" % p)
	# Drehen und zurück: man schaut danach in dieselbe Richtung und fällt nach oben
	lp.global_position = ort() + DRIN.RINGE[0] + Vector3(0, 0.1, 0)
	lp.yaw = 0.7
	var vor: Vector3 = lp.basis * Basis(Vector3.UP, lp.yaw) * Vector3.FORWARD
	lp.kippen(true, ort() + DRIN.RINGE[0] + Vector3(0, DRIN.H, 0))
	var start: Vector3 = lp.basis * Basis(Vector3.UP, lp.yaw) * Vector3.FORWARD
	for i in 30:
		lp._kipp_schritt(0.1)
	var nach: Vector3 = lp.basis * Basis(Vector3.UP, lp.yaw) * Vector3.FORWARD
	if vor.distance_to(start) > 0.01 or vor.distance_to(nach) > 0.01 or lp.basis.y.y > -0.99 or lp.up_direction.y > -0.99 or absf(lp.global_position.y - DRIN.H) > 0.01:
		f.append("hoehle Drehen %s %s %s" % [vor, start, nach])
	if not passt(lp, 0) and DRIN.BLUMEN[0][1]:
		lp.global_position = ort() + DRIN.BLUMEN[0][0]
		if not passt(lp, 0) or passt(lp, 1):
			f.append("hoehle Blume sieht dich falsch")
	_errichten()
	drin.uhr = 0.0
	if drin.node.get_child_count() < 30:
		f.append("hoehle Bau")
	f.append_array(drin.selbsttest())
	# Rätsel: erst drei Blumen, dann das Tor, der Baum nur einmal
	main.prog["hoehle"] = {}
	for i in 3:
		if tor_auf():
			f.append("hoehle Tor zu früh")
		lp.kippen(DRIN.BLUMEN[i][1], Vector3.INF, true)
		lp.global_position = ort() + DRIN.BLUMEN[i][0]
		req_blume(i)
	if not tor_auf():
		f.append("hoehle Tor zu %s" % [blumen])
	if fk.einrichten.gibt_es("kopfbaum") or not schatz(1) or schatz(1) or not fk.einrichten.gibt_es("kopfbaum") or main.money <= geld_:
		f.append("hoehle Schatz")
	# Baum: fällt nach HIEBE, wächst nach
	lp.kippen(false, Vector3.INF, true)
	lp.global_position = ort() + DRIN.BAEUME[2] + Vector3(0, 0.2, 1.0)
	for i in HIEBE:
		last_ms.clear()
		req_hack(2)
	if steht[2] or info(2).alive:
		f.append("hoehle Baum fällt nicht %s" % [hiebe])
	weg_bis[2] = 0
	_host(0.5)
	if not steht[2] or int(hiebe[2]) != 0:
		f.append("hoehle Baum wächst nicht nach")
	lp.kippen(true, Vector3.INF, true)
	lp.global_position = wo
	_process(0.01)
	if lp.kopf or lp.basis != Basis.IDENTITY or drin != null:
		f.append("hoehle draußen noch kopfüber")
	lp.yaw = yaw
	leer = LEER_S
	_host(1.0)
	if blumen.max() != 0:
		f.append("hoehle Blumen schlafen nicht wieder")
	main.money = geld_
	if alt.is_empty():
		main.prog.erase("hoehle")
	else:
		main.prog["hoehle"] = alt
	return f


func posen() -> void:
	var sp: Array = main.shot_posen
	var warte := func(t: float) -> void: await get_tree().create_timer(t).timeout
	var o := ort()
	var stell := func(p: Vector3, z: Vector3, neig: float, kopf_: bool, ich := true) -> void:
		main.unlocked_zone = 12
		main.cfg.filme = false
		main.world_event = ""
		main.day_time = 0.45
		main.open_overlay("")
		var lp = main.local_player
		main._pose(p, z, neig)
		if not ich and lp.first_person:
			lp.toggle_view()
		lp.kopf = not kopf_
		lp.basis = Basis.IDENTITY if kopf_ else lp.KOPF
		lp.yaw = -lp.yaw if kopf_ else lp.yaw
		lp.kippen(kopf_, Vector3.INF, true)
		lp.pitch = neig
	sp.append(["hoehle_eingang", func():
		var b := Basis(Vector3.UP, EINGANG_RY)
		main._pose(EINGANG + b * Vector3(-3.2, 0.2, -10.5), EINGANG, 0.18)
		main.unlocked_zone = 12
		main.day_time = 0.45
		main.zonen.sofort(EINGANG)
		await warte.call(3.0)])
	sp.append(["hoehle_start", func():
		stell.call(o + Vector3(-0.6, 0.1, 29.0), o + Vector3(0.6, 0, 0), 0.12, false)
		await warte.call(2.5)])
	sp.append(["hoehle_bommel", func():
		stell.call(o + Vector3(-0.2, 0.1, 25.4), o + Vector3(1.2, 0, 22), 0.2, false)
		await warte.call(1.5)
		redet(0, 0, false)
		await warte.call(1.0)])
	sp.append(["hoehle_hain", func():
		stell.call(o + Vector3(0.4, 0.1, 19.0), o + Vector3(1.6, 0, 0), 0.22, false)
		await warte.call(1.5)])
	sp.append(["hoehle_faellt", func():
		stell.call(o + Vector3(-4.5, 0.1, 16.2), o + DRIN.BAEUME[4], 0.5, false)
		await warte.call(0.5)
		baum_faellt(4)
		await warte.call(1.0)])
	sp.append(["hoehle_rad", func():
		stell.call(o + Vector3(1.0, 0.1, 15.5), o + Vector3(6.5, 0, 9), 0.3, false)
		await warte.call(4.6)])
	sp.append(["hoehle_holz", func():
		stell.call(o + Vector3(-1.5, 0.1, 12.5), o + Vector3(5.0, 0, 8.5), 0.16, false)
		await warte.call(2.6)])
	sp.append(["hoehle_drehen", func():
		stell.call(o + DRIN.RINGE[0] + Vector3(0, 0.05, 0), o + Vector3(0, 0, -20), 0.0, false, false)
		drehen(0)
		await warte.call(1.0)])
	sp.append(["hoehle_dorf", func():
		stell.call(o + Vector3(0.8, DRIN.H - 0.1, 5.6), o + Vector3(-1.0, 0, -12), 0.0, true)
		await warte.call(2.0)])
	sp.append(["hoehle_dorf_ich", func():
		stell.call(o + Vector3(1.0, DRIN.H - 0.1, 1.4), o + Vector3(5.0, 0, -4), 0.05, true, false)
		await warte.call(2.0)])
	sp.append(["hoehle_tee", func():
		stell.call(o + Vector3(1.2, DRIN.H - 0.1, 0.6), o + DRIN.LEUTE[2][0], -0.08, true)
		await warte.call(1.0)
		redet(2, 0, true)
		await warte.call(1.0)])
	sp.append(["hoehle_see", func():
		stell.call(o + Vector3(1.5, 0.1, 7.6), o + Vector3(-1.0, 0, -10), 0.14, false)
		await warte.call(1.5)])
	sp.append(["hoehle_insel", func():
		stell.call(o + Vector3(2.2, 0.3, -3.0), o + DRIN.BLUMEN[1][0], -0.06, false)
		await warte.call(1.5)])
	sp.append(["hoehle_blume_an", func():
		blumen_stand([0, 1, 0], 1)
		await warte.call(1.2)])
	sp.append(["hoehle_tor", func():
		stell.call(o + Vector3(1.4, 0.1, -16.5), o + Vector3(0, 0, -24), 0.12, false)
		await warte.call(1.0)])
	sp.append(["hoehle_tor_lacht", func():
		blumen_stand([1, 1, 1], 0)
		await warte.call(1.9)])
	sp.append(["hoehle_schatz", func():
		await warte.call(4.0)
		stell.call(o + Vector3(1.2, 0.1, -26.2), o + DRIN.SOCKEL, 0.05, false)
		await warte.call(1.5)])
	sp.append(["hoehle_moebel", func():
		main.prog["hoehle"] = {"f": 1, "wer": {fk.ich(): 1}}
		main.prog["haus"] = {fk.ich(): {"st": 3, "holz": 5.0, "m": {"kopfbaum": 1, "teppich": 1, "stuhl": 1}, "p": {"kopfbaum": [0.9, 0.9, 0], "stuhl": [-0.9, 0.7, 1]}}}
		main.haus.auffrischen()
		await warte.call(1.0)
		var h: Node3D = main.haus.grund[main.haus.index_von(fk.ich())].haus
		main._pose(h.to_global(Vector3(-0.6, 0.3, -1.2)), h.to_global(Vector3(0.7, 0, 1.0)), -0.12)
		await warte.call(2.0)])
