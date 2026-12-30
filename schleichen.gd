extends Node
## Schleichen und Affen ärgern (Adrian: "will sneaken können und was mit dem Affen: beklauen und am Schwanz rumziehen und werfen").
## - [Strg] halten: geduckt, langsam, leise, Kamera tiefer. Ein kleines Auge am Bildrand zeigt, wie sehr ein Affe aufpasst.
## - Affen merken Rennen weit, Gehen nah, Schleichen nur von vorn. Bemerkt = Schreck, dann weg. Mit Holz auf dem Rücken klauen sie weiter wie immer.
## - [E] am Affen: Beute zurück oder ein kleiner Fund (je Affe alle 3 Minuten). [E] halten: Schwanz packen, er schleift hinterher, so weit man will (Update 220).
##   Linksklick halten schleudert ihn herum, loslassen wirft. Er landet im Busch oder auf dem Hintern, schimpft und rennt weg. Tut keinem weh.
## - Trifft er einen anderen Affen, purzeln beide, und geklautes Holz fällt runter.
## Host prüft und entscheidet (req_*), alle spielen denselben Ablauf (griffe) ab. Andere Affen-Sachen: affen.gd.

const GLB := "res://models/affe.glb"
const TEMPO := 0.42          # Schleichen: Anteil vom Gehen
const NAH := 2.9             # so nah muss man zum Zugreifen sein
const HALTEN_S := 0.28       # [E] so lange halten = Schwanz packen
const SCHWUNG_MAX := 13.0     # danach fliegt er von selbst los
const SCHWUNG_VOLL := 1.6    # bis hier flacher Wurf (4,5 bis 14 m), genau auf Diebe
const SCHWUNG_WEIT := 6.5    # so lange laden = 100 Meter, im hohen Bogen über die Bäume
const SCHWUNG_ORBIT := 9.5    # noch länger = er fliegt bis zu den Sternen
const ORBIT_FLUG := 2.6       # s, bis er nur noch ein Punkt ist, dann blitzt der Stern
const ORBIT_STERN := 1.0
const ORBIT_FALL := 5.2       # ab hier schwebt er am Schirm zurück
const ORBIT_DA := 11.0
const ORBIT_M := 48.0         # so weit weg blitzt es (er wird unterwegs klein, das sieht aus wie Kilometer)
const WEIT := Vector2(4.5, 14.0)
const WEIT_MAX := 100.0
const HEIM_S := 30.0         # so lange darf er nach einem weiten Wurf nach Hause laufen
const KLAU_AFFE := 180.0     # s Pause je Affe
const KLAU_ICH := 15.0       # s Pause je Spieler
const LEINE := 1.35          # Hand bis Bauch beim Ziehen
const TAKT := 0.2
const DAUER := {"schreck": 0.55, "taschen": 1.5, "sitz": 2.1, "busch": 2.4, "schimpf": 2.6}
const KANN := ["wander", "sleep", "koeder", "nass", "chase"]
const HALT := ["zieh", "schwung"]
const PROTEST := ["He! Mein Schwanz!", "Loslassen!", "Das sag ich dem König!", "Ich bin kein Rucksack!", "Uh uh UH!", "Hilfe! Ein Bart!", "Nicht so schnell!"]
const SCHIMPF := ["Unverschämtheit!", "Das gibt Ärger!", "Ich hab ZWEI Sterne gesehen!", "Nochmal! Äh, ich meine: Frechheit!", "Mein armer Po!", "Warte nur, bis du schläfst!"]
const TASCHEN := ["Hä? Wo ist mein ...", "DIEB! Dieb!", "Das war MEINS! Fast.", "Beklaut! Ich! Ein Profi!"]
const ORBIT_RUF := ["Uuuaaaaaaaaah!", "Ich komm wiiieder!", "Grüßt mir die Bananen!", "Warum immer iiiich?"]
const ORBIT_DAHEIM := ["Da oben gibt es KEINE Bananen!", "Von oben seid ihr alle winzig!", "Nochmal! Äh, ich meine: Frechheit!", "Ich hab den Mond gestreift!"]
const JOB := ["He! Ich bin im Dienst!", "Finger weg, ich hab einen Vertrag!", "Am Schwanz ziehen kostet extra.", "Psst, der Chef guckt.", "Such dir einen Affen ohne Beruf!", "Das melde ich der Affen-Gewerkschaft!"]

var main: Node
var headless := DisplayServer.get_name() == "headless"
var griffe := {}             # Affe -> {ph, t, peer, ...}: was gerade mit ihm passiert (alle)
var klau_ms := {}            # Affe -> ms, ab wann er wieder etwas in den Taschen hat (alle)
var ich_ms := {}             # Host: peer -> ms, ab wann wieder ein Fund geht
var tempo := {}              # Host: peer -> [letzter Ort, m/s]
var takt := 0.0
var gemeldet := {}           # Host: peer -> zuletzt geschickter Blick-Wert
var spruch_ms := {}          # Host: peer -> ms
var e_affe := -1             # [E] wird gerade auf diesem Affen gehalten
var e_ms := 0
var dreht_ich := false
var blick_ziel := 0.0        # wie sehr ein Affe zu mir schaut, 0..1 (vom Host)
var blick_ist := 0.0
var auge: Control
var auge_da := 0.0
var deckel := PackedVector2Array()
var blasen: Array = []       # [Label3D, bis ms, Knoten]
var sterne: Array = []       # Node3D mit 4 Sternen
var ego: Dictionary = {}
var blitz: Node3D            # der Stern am Himmel
var pitch_soll := INF         # so hat der Orbit-Wurf meinen Blick zuletzt gestellt, INF = gar nicht
var pitch_vor := 0.0
var kraft: Control           # Anzeige beim Schleudern: so weit fliegt er
var halt := false            # nur Kontrollbilder: Ablauf anhalten
var duck := false            # nur Kontrollbilder: schleichen ohne Taste


func _ready() -> void:
	if headless:
		return
	for i in 4:
		var l: Label3D = preload("res://sprechblasen.gd").neu(main, 0.0)
		blasen.append([l, 0, null])
		var s := Node3D.new()
		s.visible = false
		for k in 4:
			var mi := MeshInstance3D.new()
			mi.mesh = main.glb_mesh("res://models/rauchzeug.glb", "Stern")
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3(cos(k * TAU / 4.0), 0, sin(k * TAU / 4.0)) * 0.42
			s.add_child(mi)
		main.add_child(s)
		sterne.append(s)


# ---------------------------------------------------------------- Schleichen (player.gd)

## Will der eigene Spieler gerade schleichen?
func will(p: Node) -> bool:
	if p.riding or p.gliding or p.ride_t >= 0.0 or p.squash_t > 0.0 or main.kreativ.flug or not (p._playing() or duck):
		return false
	return Input.is_action_pressed("schleichen") or duck


func speed_mult(p: Node) -> float:
	return (TEMPO if p.schleicht else 1.0) * (0.75 if _schwingt(p.peer_id) else 1.0)


## Geduckte Figur auf Zehenspitzen (alle), nach der Laufanimation
func hocke(p: Node, moved: float) -> void:
	var h: float = smoothstep(0.0, 1.0, p.hock)
	p.model.rotation.x = -0.34 * h
	p.model.position.y -= 0.03 * h
	var s: float = sin(p.walk_t) if moved > 0.4 else 0.35
	p.leg_l.rotation.x = lerpf(p.leg_l.rotation.x, 0.34 + s * 0.75, h)
	p.leg_r.rotation.x = lerpf(p.leg_r.rotation.x, 0.34 - s * 0.75, h)
	p.head.rotation.x = lerpf(p.head.rotation.x, 0.3, h)
	if p.chopping or haelt(p.peer_id):
		return
	p.arm_l.rotation.x = lerpf(p.arm_l.rotation.x, 1.25 - s * 0.3, h)  # Hände vor der Brust, wie ein Dieb im Trickfilm
	p.arm_l.rotation.z = lerpf(p.arm_l.rotation.z, 0.35, h)
	if int(main.carry.get(p.peer_id, 0)) == 0:
		p.arm_r.rotation.x = lerpf(p.arm_r.rotation.x, 1.25 + s * 0.3, h)


# ---------------------------------------------------------------- Wer hält was

func affe_von(peer: int) -> int:
	for i in griffe:
		if griffe[i].peer == peer and griffe[i].ph in HALT:
			return i
	return -1


func haelt(peer: int) -> bool:
	return not griffe.is_empty() and affe_von(peer) >= 0


## Beim Schleudern ist man langsam, beim Herumtragen so schnell wie immer
func _schwingt(peer: int) -> bool:
	var i := affe_von(peer) if not griffe.is_empty() else -1
	return i >= 0 and griffe[i].ph == "schwung"


## Darf dieser Affe den Spieler als Klau-Opfer sehen? (main._monkey_step)
func sieht(m: Dictionary, p: Node) -> bool:
	return not p.schleicht or float(m.get("acht", 0.0)) > 0.6


# ---------------------------------------------------------------- Host: Aufpassen

func _aufpassen(dt: float) -> void:
	var werte := {}
	for p in main.players_node.get_children():
		var ort: Vector3 = main._flat(p.global_position)
		var alt: Array = tempo.get(p.peer_id, [ort, 0.0])
		var v: float = ort.distance_to(alt[0]) / dt
		tempo[p.peer_id] = [ort, v if v < 25.0 else 0.0]  # Teleport ist kein Rennen
		werte[p.peer_id] = 0.0
	for i in main.monkeys.size():
		var m: Dictionary = main.monkeys[i]
		if not m.state in ["wander", "sleep"]:
			m.acht = 0.0
			continue
		var plus := 0.0
		var wer: Node = null
		for p in main.players_node.get_children():
			var ab: Vector3 = main._flat(p.global_position) - main._flat(m.pos)
			if absf(ab.x) > 14.0 or absf(ab.z) > 14.0 or p.global_position.y > 6.0:
				continue
			var k := merken(p.schleicht, tempo[p.peer_id][1], ab, -m.node.global_basis.z, m.state == "sleep")
			if k > plus:
				plus = k
				wer = p
		var acht: float = m.get("acht", 0.0)
		acht = clampf(acht + (plus if plus > 0.0 else -0.35) * dt, 0.0, 1.0)
		m.acht = acht
		if wer == null:
			continue
		werte[wer.peer_id] = maxf(werte[wer.peer_id], acht)
		if acht >= 1.0:
			_start(i, "schreck", wer.peer_id)
	for peer in werte:
		var w := snappedf(werte[peer], 0.1)
		if gemeldet.get(peer, 0.0) != w:
			gemeldet[peer] = w
			blick_fx.rpc_id(peer, w)


## Wie schnell ein Affe aufmerksam wird (je Sekunde). ab = Affe -> Spieler, vorn = Blick des Affen
static func merken(leise: bool, v: float, ab: Vector3, vorn: Vector3, schlaeft: bool) -> float:
	var d := ab.length()
	var sicht := ab.normalized().dot(vorn) > 0.35 and not schlaeft
	if leise:
		return 0.75 * (1.0 - d / 8.0) + 0.15 if sicht and d < 7.0 and v > 0.3 else 0.0
	if v > 7.5:
		return 2.4 if d < (6.0 if schlaeft else 12.0) else 0.0
	if v > 0.6:
		return 0.0 if schlaeft and d > 2.5 else (0.9 if sicht else 0.45) if d < (9.0 if sicht else 6.0) else 0.0
	return 0.3 if sicht and d < 5.0 else 0.0


@rpc("authority", "call_local", "reliable")
func blick_fx(w: float) -> void:
	blick_ziel = w


# ---------------------------------------------------------------- Host: Zugreifen

func _affe_ok(i: int, s: int) -> bool:
	var p = main._player(s)
	return i >= 0 and i < main.monkeys.size() and p != null and not griffe.has(i) and p.squash_t <= 0.0 \
		and main._flat(main.monkeys[i].pos).distance_to(main._flat(p.global_position)) < NAH + 0.8 and absf(p.global_position.y - main.monkeys[i].pos.y) < 3.0


@rpc("any_peer", "call_local", "reliable")
func req_klau(i: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not _affe_ok(i, s):
		return
	var m: Dictionary = main.monkeys[i]
	if m.state == "ko" or not (m.hold or m.state in KANN):
		return
	var ms := Time.get_ticks_msec()
	var was := ""
	if m.hold:
		was = "holz"
		var p = main._player(s)
		m.hold = false
		main._server_spawn_drop(main._flat(p.global_position) + Vector3(0, m.pos.y, 0), "holz", m.stolen, m.get("stolen_zone", 0))
	elif ms < int(klau_ms.get(i, 0)):
		main._tell(s, "Seine Taschen sind leer. Den hast du doch gerade erst beklaut!")
		return
	elif ms < int(ich_ms.get(s, 0)):
		main._tell(s, "Kurz die Finger ausruhen. Gleich geht es weiter.")
		return
	else:
		was = "banane" if randf() < 0.6 else "geld"
		ich_ms[s] = ms + int(KLAU_ICH * 1000.0)
		if was == "banane":
			main._give(s, "banane", 1)
		else:
			var g: float = fund(m)
			main.money += g
			main._send_team(0, "%s hat einem Affen %s Geld stibitzt." % [main._pname(s), main.fmt(g)])
	if m.hat:
		m.hat = false
	klau_fx.rpc(i, s, was)
	_start(i, "taschen", s)


func fund(m: Dictionary) -> float:
	return maxf(5.0, main.zone_value(main.unlocked_zone) * (3.0 if m.gold else 1.5) * main.lohn_mult())


@rpc("any_peer", "call_local", "reliable")
func req_griff(i: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if not _affe_ok(i, s) or haelt(s) or main._player(s).riding:
		return
	var m: Dictionary = main.monkeys[i]
	if not m.state in KANN and not (m.hold and m.state == "flee"):
		return
	if m.hold:  # vor Schreck fällt die Beute
		_beute_weg(m)
	_start(i, "zieh", s)
	main._tell(s, "Nimm ihn mit, wohin du willst!")


@rpc("any_peer", "call_local", "reliable")
func req_schwung() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var i := affe_von(s)
	if i >= 0 and griffe[i].ph == "zieh" and griffe[i].t > 0.3:
		start_fx.rpc(i, "schwung", s, main.monkeys[i].pos)


@rpc("any_peer", "call_local", "reliable")
func req_werfen(yaw: float) -> void:
	if not multiplayer.is_server() or not is_finite(yaw):
		return
	var i := affe_von(main._sender())
	if i >= 0 and griffe[i].ph == "schwung":
		_werfen(i, yaw)


@rpc("any_peer", "call_local", "reliable")
func req_los() -> void:
	if multiplayer.is_server():
		var i := affe_von(main._sender())
		if i >= 0:
			_start(i, "schimpf", griffe[i].peer)


@rpc("any_peer", "call_local", "reliable")
func req_job(ort: Vector3) -> void:
	if not multiplayer.is_server() or not ort.is_finite():
		return
	var s: int = main._sender()
	var p = main._player(s)
	var ms := Time.get_ticks_msec()
	if p == null or p.global_position.distance_to(ort) > 6.0 or ms < int(spruch_ms.get(s, 0)):
		return
	spruch_ms[s] = ms + 1200
	job_fx.rpc(ort, randi() % JOB.size())


func _start(i: int, ph: String, peer: int) -> void:
	var m: Dictionary = main.monkeys[i]
	m.state = "griff"  # main._monkey_step und die Waffen lassen ihn so lange in Ruhe
	m.acht = 0.0
	start_fx.rpc(i, ph, peer, m.pos)


func _beute_weg(m: Dictionary) -> void:
	if m.hold:
		m.hold = false
		main._server_spawn_drop(m.pos + Vector3(0, 0, 0.6), "holz", m.stolen, m.get("stolen_zone", 0))


## So weit fliegt er nach t Sekunden Schleudern
static func wurfweite(t: float) -> float:
	if t <= SCHWUNG_VOLL:
		return lerpf(WEIT.x, WEIT.y, clampf(t / SCHWUNG_VOLL, 0.0, 1.0))
	return lerpf(WEIT.y, WEIT_MAX, clampf((t - SCHWUNG_VOLL) / (SCHWUNG_WEIT - SCHWUNG_VOLL), 0.0, 1.0))


func _werfen(i: int, yaw: float) -> void:
	var g: Dictionary = griffe[i]
	var p = main._player(g.peer)
	var wucht := clampf(float(g.t) / SCHWUNG_VOLL, 0.0, 1.0)
	var vor := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	var weit := wurfweite(g.t)
	var hoch := weit > WEIT.y + 0.1
	var von: Vector3 = main._flat(p.global_position)
	if g.t >= SCHWUNG_ORBIT:
		var da: Vector3 = main.wurf._ziel(p, vor * 9.0, true)  # hier kommt er wieder herunter
		orbit_fx.rpc(i, g.peer, yaw, (da if da != Vector3.INF else von + vor * 1.2) + Vector3(0, main.monkeys[i].get("boden", 0.0), 0))
		main._send_team(0, "%s hat einen Affen bis zu den Sternen geschleudert!" % main._pname(g.peer))
		main.geschichten.auftrag("affe", 1)
		return
	var ziel: Vector3 = von + vor * weit
	var dieb := -1
	for j in main.monkeys.size():  # ein Dieb ungefähr in der Richtung: genau auf ihn
		var o: Dictionary = main.monkeys[j]
		if j == i or not (o.hold or o.state == "chase") or griffe.has(j):
			continue
		var d: Vector3 = main._flat(o.pos) - von
		if d.length() < weit + 2.5 and d.length() > (weit - 8.0 if hoch else 1.0) and vor.angle_to(d) < 0.35 and (dieb < 0 or d.length() < von.distance_to(main._flat(main.monkeys[dieb].pos))):
			dieb = j
			ziel = main._flat(o.pos)
	var frei: Vector3 = main.wurf._ziel(p, ziel - von, hoch)
	if dieb < 0:
		ziel = frei if frei != Vector3.INF else von + vor * 1.2
	var busch := false
	if dieb < 0:
		var b := _busch(ziel)
		if b != Vector3.INF:
			ziel = b
			busch = true
	var strecke := von.distance_to(ziel)
	flug_fx.rpc(i, g.peer, ziel + Vector3(0, main.monkeys[i].get("boden", 0.0), 0), 0.55 + 0.055 * minf(strecke, WEIT.y) + 0.038 * maxf(0.0, strecke - WEIT.y), wucht, busch)


## Affen bleiben in ihrer Zone, sonst springt er beim Weiterlaufen zurück
func _im_revier(m: Dictionary, ort: Vector3) -> Vector3:
	var bb: Vector2 = main._zone_band(m.zone)
	var q: float = main._dist_c(ort)
	return ort if q >= bb.x and q <= bb.y else main._flat(main.grenze(atan2(ort.z - main.CENTER.z, ort.x - main.CENTER.x), clampf(q, bb.x + 0.3, bb.y - 0.3)))


## Nächster echter Busch im Unterholz (3 m), INF = keiner
func _busch(ort: Vector3) -> Vector3:
	var key := Vector2i(int(floor(ort.x / main.CHUNK)), int(floor(ort.z / main.CHUNK)))
	var netz: Mesh = main.glb_mesh("res://models/unterholz.glb", "Busch")
	var best := Vector3.INF
	var bd := 3.0
	for mi in main.plant_vis.get(key, []):
		if not is_instance_valid(mi) or mi.multimesh.mesh != netz:
			continue
		for k in mi.multimesh.instance_count:
			var o: Vector3 = mi.multimesh.get_instance_transform(k).origin
			var d: float = main._flat(o).distance_to(ort)
			if d < bd:
				bd = d
				best = main._flat(o)
	return best


func _host(dt: float) -> void:
	takt += dt
	if takt >= TAKT:
		_aufpassen(takt)
		takt = 0.0
	for i in griffe:
		var g: Dictionary = griffe[i]
		var m: Dictionary = main.monkeys[i]
		m.state = "griff"
		var p = main._player(g.peer)
		match str(g.ph):
			"zieh", "schwung":
				if p == null or p.squash_t > 0.0 or p.riding:
					if p != null and g.t > 1.0:
						main._tell(g.peer, "Entwischt!")
					m.pos = main._flat(m.pos) + Vector3(0, g.boden, 0)
					_start(i, "schimpf", g.peer)
					return
				if g.ph == "schwung" and g.t > SCHWUNG_MAX:
					_werfen(i, p.yaw)
					return
			"flug":
				var getroffen := -1
				for j in main.monkeys.size():
					var o: Dictionary = main.monkeys[j]
					if j != i and not griffe.has(j) and o.state != "ko" and o.pos.distance_to(m.pos) < (1.7 if o.hold or o.state == "chase" else 1.1):
						getroffen = j
						break
				if getroffen >= 0 and g.t > 0.12:
					var o: Dictionary = main.monkeys[getroffen]
					_beute_weg(o)
					var weg: Vector3 = main._flat(g.nach - g.von).normalized()
					o.state = "griff"
					o.acht = 0.0
					flug_fx.rpc(getroffen, 0, _im_revier(o, main._flat(o.pos) + weg * 1.6 + weg.cross(Vector3.UP) * 0.7) + Vector3(0, o.pos.y, 0), 0.5, 0.2, false)
					m.pos = main._flat(m.pos) + Vector3(0, g.boden, 0)
					start_fx.rpc(i, "sitz", g.peer, m.pos)
					main._send_team(0, "Volltreffer! %s hat zwei Affen durcheinander gepurzelt." % main._pname(g.peer))
					return
				if g.t >= g.dauer:
					var meter: float = main._flat(g.nach - g.von).length()
					if g.peer != 0 and meter >= 30.0:
						main.geschichten.auftrag("affe", 1)
					if g.peer != 0 and meter > 20.0:
						main._tell(g.peer, "Weitwurf! Der Affe ist %d Meter weit geflogen." % int(round(meter)))
						main.funktionen.affenwurf.wald(g.peer, meter)
					start_fx.rpc(i, "busch" if g.busch else "sitz", g.peer, g.nach)
					return
			"orbit":
				if g.t >= ORBIT_DA:
					main.funktionen.sternaffe.gelandet(g.peer, g.nach)
					start_fx.rpc(i, "sitz", g.peer, g.nach)
					return
			_:
				if g.t < DAUER[g.ph]:
					continue
				if g.ph in ["sitz", "busch", "taschen"] and g.peer != 0:
					start_fx.rpc(i, "schimpf", g.peer, m.pos)
					return
				m.state = "flee"
				m.heim = maxf(HEIM_S, main._flat(m.pos).distance_to(_im_revier(m, main._flat(m.pos))) / 8.0)  # weit geworfen: main._monkey_step lässt ihn nach Hause laufen
				m.timer = 3.5
				m.cd = 14.0 if g.ph != "schreck" else maxf(m.cd, 3.0)
				m.flee_from = main._flat(p.global_position) if p != null else m.pos + Vector3(randf() - 0.5, 0, randf() - 0.5)
				ende_fx.rpc(i)
				return


# ---------------------------------------------------------------- Ablauf (alle)

@rpc("authority", "call_local", "reliable")
func start_fx(i: int, ph: String, peer: int, ort: Vector3) -> void:
	if i < 0 or i >= main.monkeys.size() or not (DAUER.has(ph) or ph in HALT):
		return
	var g := _griff(i, ph, peer)
	var m: Dictionary = main.monkeys[i]
	m.pos = ort
	if ph == "zieh":
		g.boden = ort.y
		m.boden = ort.y
	if not ph in HALT:
		m.pos.y = g.boden
	if headless:
		return
	var kopf: Vector3 = m.pos + Vector3(0, 1.3, 0)
	match ph:
		"schreck":
			main.float_text(kopf + Vector3(0, 0.7, 0), "!", Color(1, 0.75, 0.2), 90)
			main.play_sfx("schnatter", kopf, -7.0, 1.5)
		"zieh":
			main.play_sfx("schnatter", kopf, 0.0, 1.1)
			_sagen(i, "He! Mein Schwanz!", 1.6)
		"schwung":
			main.play_sfx("huiii", kopf, 0.0, 0.9)
			_sagen(i, "Nicht dreeeehen!", 1.4)
		"sitz", "busch":
			main.play_sfx("plumps", kopf, -2.0, 1.0)
			if ph == "busch":
				main.play_sfx("step_gras", kopf, 2.0, 0.7)
				main.chips(m.pos + Vector3(0, 0.6, 0), Color(0.36, 0.62, 0.26), 22)
			else:
				main.chips(m.pos + Vector3(0, 0.15, 0), Color(0.62, 0.5, 0.36), 14)
		"taschen":
			_sagen(i, TASCHEN[(i + int(Time.get_ticks_msec() / 1000.0)) % TASCHEN.size()], 1.5)
		"schimpf":
			main.play_sfx("schnatter", kopf, -1.0, 0.95)
			_sagen(i, SCHIMPF[(i + int(Time.get_ticks_msec() / 1000.0)) % SCHIMPF.size()], DAUER.schimpf)


@rpc("authority", "call_local", "reliable")
func flug_fx(i: int, peer: int, nach: Vector3, dauer: float, kraft: float, busch: bool) -> void:
	if i < 0 or i >= main.monkeys.size():
		return
	var g := _griff(i, "flug", peer)
	g.von = main.monkeys[i].pos
	g.nach = nach
	g.boden = nach.y
	g.dauer = maxf(0.2, dauer)
	g.kraft = kraft
	g.busch = busch
	if not headless:
		main.play_sfx("huiii", g.von, 1.0, 1.25)
		_sagen(i, "Uuuaaaaah!" if peer != 0 else "Uff!", dauer)


@rpc("authority", "call_local", "reliable")
func klau_fx(i: int, peer: int, was: String) -> void:
	if was != "holz":
		klau_ms[i] = Time.get_ticks_msec() + int(KLAU_AFFE * 1000.0)
	var p = main._player(peer)
	if headless or p == null:
		return
	p.set_meta("griff_ms", Time.get_ticks_msec())
	main.play_sfx("coin" if was == "geld" else "pop", main.monkeys[i].pos + Vector3(0, 1, 0), -4.0, 1.4)
	main.float_text(p.global_position + Vector3(0, 2.6, 0), {"holz": "Holz zurückgeholt!", "banane": "+1 Banane", "geld": "Klimper!"}.get(was, ""), Color(1, 0.88, 0.3), 62)


## Bis zu den Sternen: schräg hoch, immer kleiner, am Ende blitzt es. Später schwebt er an einem Schirm aus Blättern zurück.
@rpc("authority", "call_local", "reliable")
func orbit_fx(i: int, peer: int, yaw: float, nach: Vector3) -> void:
	if i < 0 or i >= main.monkeys.size() or not nach.is_finite():
		return
	var g := _griff(i, "orbit", peer)
	g.von = main.monkeys[i].pos
	g.nach = nach
	g.boden = nach.y
	g.himmel = g.von + Basis(Vector3.UP, yaw) * Vector3(0, 0.6, -0.8) * ORBIT_M
	g.schritt = 0
	if headless:
		return
	var lp = main.local_player
	if main.von_oben() and lp:  # von oben sieht man keinen Himmel: er fliegt in die Ecke vom Bild
		var bild: Vector2 = lp.cam.get_viewport().get_visible_rect().size
		g.himmel = lp.cam.project_position(bild * Vector2(0.68, 0.2), 12.0)
	elif lp and peer == lp.peer_id:
		pitch_vor = lp.pitch
		pitch_soll = lp.pitch
	main.play_sfx("bumm", g.von, 0.0, 1.2)
	main.play_sfx("huiii", g.von, 3.0, 1.35)
	main.chips(main._flat(g.von) + Vector3(0, nach.y + 0.2, 0), Color(0.72, 0.62, 0.46), 30)
	main._shake_near(g.von, 0.5, 14.0)
	_sagen(i, ORBIT_RUF[(i + int(Time.get_ticks_msec() / 1000.0)) % ORBIT_RUF.size()], ORBIT_FLUG)


@rpc("authority", "call_local", "reliable")
func ende_fx(i: int) -> void:
	if griffe.has(i):
		if griffe[i].has("stern"):
			griffe[i].stern.visible = false
		if griffe[i].get("schritt", 0) == 1:
			blitz.visible = false
		griffe.erase(i)
		_aufraeumen(main.monkeys[i])


@rpc("authority", "call_local", "reliable")
func job_fx(ort: Vector3, n: int) -> void:
	if headless:
		return
	main.play_sfx("schnatter", ort, -5.0, 1.2)
	_blase(null, ort + Vector3(0, 0.75, 0), JOB[posmod(n, JOB.size())], 2.4)


func _griff(i: int, ph: String, peer: int) -> Dictionary:
	if not griffe.has(i):
		griffe[i] = {"boden": main.monkeys[i].pos.y, "winkel": 0.0, "lieg": 0.0, "ruf": 1.8, "staub": 0.0, "nach": Vector3.ZERO, "von": Vector3.ZERO, "dauer": 1.0, "kraft": 0.0, "busch": false, "letzt": Vector3.INF, "yaw": main.monkeys[i].node.rotation.y}
		main.monkeys[i].node.collision_layer = 0  # beim Werfen nicht im Weg
	var g: Dictionary = griffe[i]
	_schirm_weg(main.monkeys[i])
	main.monkeys[i].vis.visible = true
	if main.begegnung.cur.get("node") == main.monkeys[i].node:  # wollte gerade noch ein High Five
		main.begegnung._end()
	if ph == "schwung":
		var p = main._player(peer)
		if p:
			var ab: Vector3 = main._flat(main.monkeys[i].pos - p.global_position)
			g.winkel = atan2(ab.z, ab.x)
	g.ph = ph
	g.peer = peer
	g.t = 0.0
	return g


func _aufraeumen(m: Dictionary) -> void:
	_schirm_weg(m)
	m.vis.visible = true
	m.node.collision_layer = 2
	m.vis.transform = Transform3D.IDENTITY
	for pn in m.parts:
		m.parts[pn].transform = Transform3D(Basis.IDENTITY, main.glb_pos(GLB, pn))
	m.stars.visible = false


## Wo der Affe gerade ist (jeder rechnet selbst, der Host schickt seinen Stand mit sync_monkeys hinterher)
func _bewegen(i: int, g: Dictionary, delta: float) -> void:
	var m: Dictionary = main.monkeys[i]
	var p = main._player(g.peer)
	g.t += delta
	match str(g.ph):
		"zieh":
			if p == null:
				return
			var h: Vector3 = p.global_position + Basis(Vector3.UP, p.yaw) * Vector3(0.5, 0.8, 0.35)
			var ab: Vector3 = main._flat(m.pos - h)
			if g.letzt == Vector3.INF:
				g.letzt = m.pos
			if ab.length() < 0.05:
				ab = Basis(Vector3.UP, p.yaw) * Vector3(0, 0, 1)
			var ort: Vector3 = m.pos
			if ab.length() > LEINE:
				ort = main._flat(h) + ab.normalized() * LEINE
			elif ab.length() < 0.8:  # nie in die Beine
				ort = main._flat(h) + ab.normalized() * 0.8
			ort = _vor_wand(p, ort)
			ort.y = maxf(g.boden, p.global_position.y - 0.05) if p.is_on_floor() or p != main.local_player else g.boden
			var v: float = main._flat(ort - g.letzt).length() / maxf(delta, 0.001)
			g.letzt = ort
			g.lieg = move_toward(g.lieg, 1.0 if v > 0.8 else 0.0, delta * 3.5)
			m.pos = ort
			g.yaw = lerp_angle(g.yaw, atan2(-ab.x, -ab.z), minf(1.0, delta * 14.0))  # schaut weg: der Schwanz zeigt zu dir
		"schwung":
			if p == null:
				return
			var vorher := int(g.winkel / TAU)
			g.winkel += (lerpf(4.0, 12.5, smoothstep(0.0, SCHWUNG_VOLL, g.t)) + 7.0 * smoothstep(SCHWUNG_VOLL, SCHWUNG_WEIT, g.t) + 7.0 * smoothstep(SCHWUNG_WEIT, SCHWUNG_ORBIT, g.t)) * delta
			if int(g.winkel / TAU) != vorher and not headless:  # Sausen, wird mit der Weite höher
				main.play_sfx("wusch", m.pos, -7.0, lerpf(0.8, 1.7, wurfweite(g.t) / WEIT_MAX) + 0.5 * orbit_teil(g.t))
				if orbit_teil(g.t) > 0.3:  # der Wirbel reißt Staub hoch
					main.chips(p.global_position + Vector3(cos(g.winkel), 0.1, sin(g.winkel)) * 1.2, Color(0.72, 0.62, 0.46), 3)
			if not headless and g.t >= SCHWUNG_ORBIT and g.t - delta < SCHWUNG_ORBIT:  # jetzt loslassen!
				main.play_sfx("funkeln", m.pos, 0.0, 1.3)
				_sagen(i, "Mir wird schleeecht!", 2.0)
			var weit := lerpf(LEINE, 1.75, smoothstep(0.0, 0.4, g.t))
			var hoch: float = lerpf(0.4, 1.15, smoothstep(0.0, 0.5, g.t)) + sin(g.winkel) * 0.12
			var raus := Vector3(cos(g.winkel), 0, sin(g.winkel))
			m.pos = p.global_position + raus * weit + Vector3(0, hoch, 0)
			g.yaw = atan2(-raus.x, -raus.z)
		"flug":
			var u: float = clampf(g.t / g.dauer, 0.0, 1.0)
			var w: Vector3 = g.nach - g.von
			var gipfel: float = 0.7 + 1.5 * g.kraft + 0.3 * maxf(0.0, main._flat(w).length() - WEIT.y)  # weite Würfe über die Bäume
			m.pos = g.von.lerp(g.nach, u) + Vector3(0, 4.0 * gipfel * u * (1.0 - u), 0)
			if main._flat(w).length() > 0.1:
				g.yaw = atan2(-w.x, -w.z)
		"orbit":
			if g.t < ORBIT_FALL:
				m.pos = g.von.lerp(g.himmel, clampf(g.t / ORBIT_FLUG, 0.0, 1.0))
				var hin: Vector3 = g.himmel - g.von
				g.yaw = atan2(-hin.x, -hin.z)
			else:  # pendelt am Schirm herunter
				var rest: float = 1.0 - clampf((g.t - ORBIT_FALL) / (ORBIT_DA - ORBIT_FALL), 0.0, 1.0)
				m.pos = g.nach + Vector3(sin(g.t * 1.7) * 1.6 * rest, 24.0 * rest, cos(g.t * 1.3) * 0.8 * rest)
				if p != null:
					var her: Vector3 = p.global_position - m.pos
					g.yaw = lerp_angle(g.yaw, atan2(-her.x, -her.z), minf(1.0, delta * 3.0))
			if not headless:
				_orbit_bild(i, g, m, delta)
		_:
			if p != null and not g.ph == "busch":  # schaut den Frechdachs an
				var zu: Vector3 = p.global_position - m.pos
				g.yaw = lerp_angle(g.yaw, atan2(-zu.x, -zu.z), minf(1.0, delta * 7.0))
	m.target = m.pos
	m.node.global_position = m.pos
	m.node.rotation.y = g.yaw


## Er rutscht nicht durch Wände und Zäune: dahinter bleibt er näher bei dir
func _vor_wand(p: Node3D, ort: Vector3) -> Vector3:
	var von: Vector3 = p.global_position + Vector3(0, 0.6, 0)
	var weg: Vector3 = main._flat(ort - von)
	var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(von, von + weg + weg.normalized() * 0.5, 1, [p.get_rid()]))
	if hit.is_empty():
		return ort
	return main._flat(von) + weg.normalized() * maxf(0.35, main._flat(hit.position - von).length() - 0.5)


## 0 bis 1: wie weit zwischen 100 Metern und den Sternen
static func orbit_teil(t: float) -> float:
	return clampf((t - SCHWUNG_WEIT) / (SCHWUNG_ORBIT - SCHWUNG_WEIT), 0.0, 1.0)


func _orbit_bild(i: int, g: Dictionary, m: Dictionary, delta: float) -> void:
	var s: float = g.t - ORBIT_FLUG
	m.vis.visible = s < 0.0 or g.t >= ORBIT_FALL
	if s < 0.0 and g.t < 0.7 and int(g.t * 14.0) != int((g.t - delta) * 14.0):  # Wölkchen hinterher
		main.chips(m.pos, Color(0.95, 0.94, 0.9), 3)
	if s >= 0.0 and s < ORBIT_STERN:
		if g.schritt == 0:
			g.schritt = 1
			main.play_sfx("pling", null, 0.0, 1.9)
			main.play_sfx("funkeln", null, -4.0, 1.5)
		_blitzen(g.himmel, s / ORBIT_STERN)
	elif g.schritt == 1:
		g.schritt = 2
		blitz.visible = false
	if g.t >= ORBIT_FALL and g.schritt < 3:
		g.schritt = 3
		var sch := MeshInstance3D.new()
		sch.mesh = main.glb_mesh("res://models/runden.glb", "RaketeSchirm")
		sch.scale = Vector3.ONE * 0.42
		sch.position.y = 1.0
		m.node.add_child(sch)
		m.schirm = sch
		main.funktionen.sternaffe.in_die_hand(m, g.nach)  # Update 214
		main.play_sfx("wusch", m.pos, -4.0, 0.7)
	elif g.schritt == 3 and g.t > ORBIT_DA - 3.2:
		g.schritt = 4
		_sagen(i, ORBIT_DAHEIM[(i + int(Time.get_ticks_msec() / 1000.0)) % ORBIT_DAHEIM.size()], 3.0)
	var lp = main.local_player
	if lp == null or g.peer != lp.peer_id or pitch_soll == INF:
		return
	if absf(lp.pitch - pitch_soll) > 0.004 or s > ORBIT_STERN + 1.5:  # schaut selbst woanders hin
		pitch_soll = INF
		return
	lp.pitch = move_toward(lp.pitch, maxf(pitch_vor, 0.42) if s < ORBIT_STERN else pitch_vor, delta * 0.8)
	pitch_soll = lp.pitch


func _schirm_weg(m: Dictionary) -> void:
	if m.has("mitbringsel"):
		m.mitbringsel.queue_free()
		m.erase("mitbringsel")
	if m.has("schirm"):
		m.schirm.queue_free()
		m.erase("schirm")


## Ein Funkeln am Himmel wie von einem Stern: springt auf, dreht sich, blitzt kurz nach und ist weg. u 0 bis 1
func _blitzen(ort: Vector3, u: float) -> void:
	if blitz == null:
		blitz = Node3D.new()
		for teil in [[1.0, 0.17, Color(1.0, 0.99, 0.9)], [0.62, 0.3, Color(1.0, 0.82, 0.35)]]:  # langer Vierzack, dazwischen ein kurzer
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for k in 8:
				for w in [-1, k, k + 1]:
					var r: float = 0.0 if w < 0 else (teil[0] if w % 2 == 0 else teil[1] * teil[0])
					st.add_vertex(Vector3(cos(w * TAU / 8.0), sin(w * TAU / 8.0), 0) * r)
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.rotation.z = 0.0 if teil[0] == 1.0 else PI / 4.0
			mi.position.z = 0.0 if teil[0] == 1.0 else -0.01
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = teil[2]
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.no_depth_test = true  # auch durch ein Blätterdach zu sehen
			mat.disable_fog = true
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # sonst malt der Schein darüber
			mat.render_priority = 10 if teil[0] == 1.0 else 9
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			blitz.add_child(mi)
		var glut := MeshInstance3D.new()  # weicher Schein dahinter
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 2.2
		var bild := GradientTexture2D.new()
		bild.fill = GradientTexture2D.FILL_RADIAL
		bild.fill_from = Vector2(0.5, 0.5)
		bild.fill_to = Vector2(1.0, 0.5)
		bild.gradient = Gradient.new()
		bild.gradient.colors = PackedColorArray([Color(1, 0.95, 0.7, 0.75), Color(1, 0.9, 0.5, 0.0)])
		var mg: StandardMaterial3D = (blitz.get_child(0) as MeshInstance3D).material_override.duplicate()
		mg.albedo_color = Color.WHITE
		mg.albedo_texture = bild
		mg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mg.render_priority = 8
		quad.material = mg
		glut.mesh = quad
		glut.position.z = -0.02
		glut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blitz.add_child(glut)
		main.add_child(blitz)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var gross := sin(minf(u / 0.7, 1.0) * PI) + 0.35 * sin(clampf((u - 0.7) / 0.3, 0.0, 1.0) * PI)
	blitz.visible = gross > 0.01
	blitz.global_transform = Transform3D(cam.global_basis.orthonormalized() * Basis(Vector3.BACK, u * 1.6) * Basis.from_scale(Vector3.ONE * maxf(gross, 0.01) * cam.global_position.distance_to(ort) * 0.15), ort)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.players_node == null:
		return
	if main.shot_freeze:
		delta = minf(delta, 0.05)
	for i in griffe:
		_bewegen(i, griffe[i], 0.0 if halt else delta)
	if halt:
		pass
	elif multiplayer.multiplayer_peer and multiplayer.is_server():
		_host(delta)
	elif not griffe.is_empty():  # Gast: der Host ist weg vom Affen, die Nachricht kam nie an
		for i in griffe:
			if griffe[i].t > 20.0:
				ende_fx(i)
				break
	if not halt:
		_eingabe()
	if headless:
		return
	_halter(delta)
	_auge_tick(delta)
	_kraft_tick()
	var ms := Time.get_ticks_msec()
	for b in blasen:
		var l: Label3D = b[0]
		if l.visible:
			if ms > b[1] and not halt:
				l.visible = false
			elif b[2] != null and is_instance_valid(b[2]):
				l.global_position = b[2].global_position + Vector3(0, 2.0, 0)


func _sagen(i: int, text: String, s: float) -> void:
	if not headless and main.local_player and main.monkeys[i].pos.distance_to(main.local_player.global_position) < 30.0:
		_blase(main.monkeys[i].node, main.monkeys[i].pos + Vector3(0, 2.0, 0), text, s)


func _blase(an: Node3D, ort: Vector3, text: String, s: float) -> void:
	var b: Array = blasen[0]
	for x in blasen:  # die eigene weiterverwenden, sonst die älteste
		if x[2] == an and an != null:
			b = x
			break
		if x[1] < b[1]:
			b = x
	b[1] = Time.get_ticks_msec() + int(s * 1000.0)
	b[2] = an
	b[0].text = text
	b[0].global_position = ort
	b[0].visible = true


# ---------------------------------------------------------------- Bewegung der Affen (Hook in main._animate_monkey)

## Dreht den Affen um seine Mitte (0.8 über den Füßen), hoehe = Mitte über m.pos
func _legen(vis: Node3D, x: float, y: float, z: float, hoehe: float) -> void:
	vis.basis = Basis.from_euler(Vector3(x, y, z))
	vis.position = Vector3(0, hoehe, 0) - vis.basis * Vector3(0, 0.8, 0)


func anim(m: Dictionary, delta: float) -> bool:
	if griffe.is_empty():
		return false
	var i: int = m.node.get_meta("monkey_index")
	if not griffe.has(i):
		return false
	var g: Dictionary = griffe[i]
	var pa: Dictionary = m.parts
	var t: float = g.t
	var z := sin(t * 19.0)
	pa.AffeKoerper.scale = Vector3.ONE
	match str(g.ph):
		"schreck":
			var u := clampf(t / DAUER.schreck, 0.0, 1.0)
			_legen(m.vis, 0.0, 0.0, 0.0, 0.8 + sin(u * PI) * 0.55)
			_glieder(pa, Vector3(-2.6 + z * 0.2, 0, 0.5), Vector3(-2.6 - z * 0.2, 0, -0.5), 0.4, -0.4, Vector3(-0.15, z * 0.1, 0))
		"taschen":  # klopft sich die Taschen ab, schaut hin und her
			_legen(m.vis, 0.0, sin(t * 5.0) * 0.3, 0.0, 0.8)
			_glieder(pa, Vector3(-0.35 + absf(z) * 0.4, 0, 0.35), Vector3(-0.35 + absf(sin(t * 19.0 + 1.5)) * 0.4, 0, -0.35), 0.0, 0.0, Vector3(0.3, sin(t * 6.0) * 0.7, 0))
		"zieh":
			var l: float = smoothstep(0.0, 1.0, g.lieg)
			var hops: float = absf(sin(t * 11.0))
			_legen(m.vis, lerpf(-0.5 + z * 0.05, -1.32, l), sin(t * 7.0) * 0.22, sin(t * 9.0) * 0.3, lerpf(0.74, 0.33 + hops * 0.13, l))
			# liegt er, krallt er in den Boden; steht der Spieler, stemmt er sich dagegen und rennt auf der Stelle
			var a: float = lerpf(-1.4, -2.75, l)
			_glieder(pa, Vector3(a + z * 0.75, 0, -0.35), Vector3(a - z * 0.75, 0, 0.35), z * 0.85, -z * 0.85, Vector3(lerpf(0.1, 0.75, l), sin(t * 8.0) * 0.5, sin(t * 6.0) * 0.2))
			g.ruf -= delta
			if g.ruf <= 0.0:
				g.ruf = randf_range(2.0, 3.2)
				main.play_sfx("schnatter", m.pos, -3.0, randf_range(0.95, 1.35))
				_sagen(i, PROTEST[randi() % PROTEST.size()], 1.6)
			g.staub -= delta
			if g.staub <= 0.0 and l > 0.6:
				g.staub = 0.28
				main.chips(m.pos, Color(0.62, 0.5, 0.36), 4)
		"schwung":  # waagerecht am Schwanz, alle Viere von sich gestreckt
			_legen(m.vis, -PI / 2 + sin(t * 13.0) * 0.12, 0.0, sin(t * 17.0) * 0.25, 0.0)
			_glieder(pa, Vector3(-2.75 + z * 0.3, 0, -0.55), Vector3(-2.75 - z * 0.3, 0, 0.55), z * 0.5, -z * 0.5, Vector3(0.55, sin(t * 15.0) * 0.3, 0))
		"flug":
			var u: float = clampf(t / g.dauer, 0.0, 1.0)
			_legen(m.vis, -PI / 2 - u * TAU * (0.75 if not g.busch else 1.25), 0.0, sin(t * 9.0) * 0.3, lerpf(0.0, 0.5, u))
			_glieder(pa, Vector3(z * 1.4, 0, -1.3), Vector3(-z * 1.4, 0, 1.3), z, -z, Vector3(0.2, z * 0.3, 0))
		"orbit":
			if t < ORBIT_FALL:
				_legen(m.vis, -PI / 2 - t * 9.0, 0.0, sin(t * 9.0) * 0.4, 0.5)
				m.vis.scale = Vector3.ONE * lerpf(1.0, 0.08, smoothstep(0.15, 1.0, t / ORBIT_FLUG))
				_glieder(pa, Vector3(z * 1.4, 0, -1.3), Vector3(-z * 1.4, 0, 1.3), z, -z, Vector3(0.2, z * 0.3, 0))
			else:  # hält sich an den Leinen fest und baumelt
				_legen(m.vis, 0.0, 0.0, sin(t * 1.7) * 0.22, 0.8)
				_glieder(pa, Vector3(-2.7, 0, 0.35), Vector3(-2.7, 0, -0.35), sin(t * 3.0) * 0.4, -sin(t * 3.0) * 0.4, Vector3(0.25, sin(t * 1.1) * 0.6, 0))
		"busch":  # kopfüber, die Beine strampeln raus; dann ploppt er hoch und sitzt
			if t < 1.45:
				_legen(m.vis, PI, 0.0, sin(t * 10.0) * 0.14, 0.62)
				_glieder(pa, Vector3(0, 0, -0.5), Vector3(0, 0, 0.5), z * 0.9, -z * 0.9, Vector3.ZERO)
			else:
				var u := clampf((t - 1.45) / 0.4, 0.0, 1.0)
				_legen(m.vis, PI * (1.0 - u), 0.0, 0.0, 0.62 + sin(u * PI) * 0.9 + 0.05 * u)
				_glieder(pa, Vector3(0, 0, -1.2), Vector3(0, 0, 1.2), -1.3 * u, -1.3 * u, Vector3.ZERO)
				_sternchen(g, m)
		"sitz":  # auf dem Hintern, Sterne kreisen
			var feder := sin(t * 20.0) * 0.12 * exp(-t * 5.0)
			_legen(m.vis, 0.12, 0.0, sin(t * 3.4) * 0.12, 0.66 + feder)
			m.vis.basis = m.vis.basis * Basis.from_scale(Vector3(1.0 - feder, 1.0 + feder, 1.0 - feder))
			_glieder(pa, Vector3(0.35, 0, -0.45), Vector3(0.35, 0, 0.45), -1.4, -1.4, Vector3(sin(t * 5.0) * 0.18, 0, cos(t * 5.0) * 0.22))
			_sternchen(g, m)
		"schimpf":  # Faust schütteln, aufstampfen
			var st := absf(sin(t * 8.0))
			_legen(m.vis, -0.08, 0.0, 0.0, 0.8 + st * 0.12)
			_glieder(pa, Vector3(0.0, 0, -0.9), Vector3(-2.3 + sin(t * 17.0) * 0.55, 0, -0.1), sin(t * 8.0) * 0.7, -sin(t * 8.0) * 0.7, Vector3(0.1, sin(t * 12.0) * 0.25, 0))
	if g.ph in HALT:
		pass  # _halter zieht den Schwanz in die Hand, sobald beide am richtigen Ort sind
	elif t < 0.1 or g.ph == "schreck":
		pa.AffeSchwanz.transform = Transform3D(Basis.IDENTITY, main.glb_pos(GLB, "AffeSchwanz"))
	else:
		pa.AffeSchwanz.rotation = Vector3(0, sin(t * 6.0) * 0.6, 0)
	if g.has("stern") and not g.ph in ["sitz", "busch"]:
		g.stern.visible = false
		g.erase("stern")
	return true


func _glieder(pa: Dictionary, al: Vector3, ar: Vector3, bl: float, br: float, kopf: Vector3) -> void:
	pa.AffeArmL.rotation = al
	pa.AffeArmR.rotation = ar
	pa.AffeBeinL.rotation.x = bl
	pa.AffeBeinR.rotation.x = br
	pa.AffeKopf.rotation = kopf


## Schwanz bis in die Hand langziehen
func _schwanz(m: Dictionary, ort: Vector3) -> void:
	var s: MeshInstance3D = m.parts.AffeSchwanz
	var fest: Vector3 = main.glb_pos(GLB, "AffeSchwanz")
	var hand: Vector3 = m.vis.global_transform.affine_inverse() * ort
	var d := hand - fest
	if d.length() < 0.05:
		return
	const ACHSE := Vector3(0, 0.6, 0.8)  # so liegt der Schwanz im Modell (0.62 lang)
	var zug := d.length() / 0.62
	var dreh := Basis(Quaternion(ACHSE, d.normalized()))
	var a := Basis(Quaternion(Vector3.BACK, ACHSE))
	s.transform = Transform3D(dreh * a * Basis.from_scale(Vector3(0.9, 0.9, zug)) * a.inverse(), fest)


func _sternchen(g: Dictionary, m: Dictionary) -> void:
	if not g.has("stern"):
		for s in sterne:
			if not s.visible:
				g.stern = s
				break
		if not g.has("stern"):
			return
	var s: Node3D = g.stern
	s.visible = true
	s.global_position = m.vis.global_transform * Vector3(0, 1.85, 0)
	s.rotation = Vector3(0.18 * sin(g.t * 3.0), g.t * 5.0, 0.12)


# ---------------------------------------------------------------- Der Spieler, der festhält

func _halter(delta: float) -> void:
	var mich := false
	for p in main.players_node.get_children():
		if p.has_meta("griff_ms") and (halt or Time.get_ticks_msec() - int(p.get_meta("griff_ms")) < 380):  # flinke Hand in die Tasche
			var u: float = 0.5 if halt else (Time.get_ticks_msec() - int(p.get_meta("griff_ms"))) / 380.0
			p.arm_l.rotation.x = 1.4 * sin(u * PI)
			if p == main.local_player and main.haende._ego() != null:
				mich = true
				_ego_griff(p, sin(u * PI))
	if griffe.is_empty():
		if not mich:
			_ego_weg()
		return
	for i in griffe:
		var g: Dictionary = griffe[i]
		var p = main._player(g.peer)
		if p == null or not g.ph in HALT:
			continue
		var m: Dictionary = main.monkeys[i]
		var zu: Vector3 = p.model.global_transform.affine_inverse() * (m.pos + Vector3(0, 0.5, 0)) - p.arm_r.position
		p.arm_r.quaternion = Quaternion(Vector3.DOWN, zu.normalized())
		if g.ph == "schwung":  # beide Hände, er lehnt sich dagegen
			p.arm_l.quaternion = Quaternion(Vector3.DOWN, (zu + Vector3(0.6, 0, 0)).normalized())
			var raus: Vector3 = p.model.global_basis.inverse() * main._flat(m.pos - p.global_position).normalized()
			p.model.rotation.x = -raus.z * 0.2
			p.model.rotation.z = raus.x * 0.2
		if p == main.local_player:
			mich = true
			if main.haende._ego() != null:
				_schwanz(m, _ego(p, g, delta))
				continue
		_schwanz(m, p.arm_r.global_transform * Vector3(0, -0.55, 0))
	if not mich:
		_ego_weg()


func _ego_bauen(p: Node) -> void:
	if ego.is_empty() or not is_instance_valid(ego.r) or ego.r.get_parent() != p.cam:
		ego = {"r": main.haende.neue_hand(true, p.cam), "l": main.haende.neue_hand(true, p.cam), "pos": Vector3(0.3, -0.6, -0.4)}


## In die Taschen greifen: linke Hand schnellt vor und zurück, u 0..1
func _ego_griff(p: Node, u: float) -> void:
	_ego_bauen(p)
	ego.r.visible = false
	ego.l.visible = true
	ego.l.position = Vector3(-0.3, -0.5, -0.3).lerp(Vector3(-0.13, -0.22, -0.5), u)
	ego.l.basis = main.haende.hand_basis(Basis.from_euler(Vector3(0.15, -0.3, 0.2)), true)


## Gibt den Ort der Faust zurück
func _ego(p: Node, g: Dictionary, delta: float) -> Vector3:
	_ego_bauen(p)
	var ziel := Vector3(0.24, -0.27, -0.45)
	var ruck: float = sin(g.t * 11.0) * 0.012 * (0.4 + g.lieg)
	if g.ph == "schwung":  # die Fäuste gehen mit dem Affen im Kreis
		var raus: Vector3 = p.cam.global_basis.inverse() * Vector3(cos(g.winkel), 0, sin(g.winkel))
		ziel = Vector3(0.0, -0.26, -0.5) + Vector3(raus.x * 0.14, 0, raus.z * 0.09)
	ego.pos = ego.pos.lerp(ziel, minf(1.0, delta * 12.0))
	p.view_pivot.visible = false
	ego.r.visible = true
	ego.r.position = ego.pos + Vector3(ruck, ruck, 0)
	ego.r.basis = main.haende._faust(false, 0.2, 0.25, 0.25)
	ego.l.visible = g.ph == "schwung"
	ego.l.position = ego.pos + Vector3(-0.09, -0.05, 0.03)
	ego.l.basis = main.haende._faust(true, 0.2, -0.25, -0.25)
	return p.cam.global_transform * (ego.r.position + Vector3(0, 0, -0.04))


func _ego_weg() -> void:
	if ego.is_empty() or not is_instance_valid(ego.r) or not (ego.r.visible or ego.l.visible):
		return
	ego.r.visible = false
	ego.l.visible = false
	ego.pos = Vector3(0.3, -0.6, -0.4)
	var lp = main.local_player
	if lp and lp.view_pivot:
		lp.view_pivot.visible = lp.first_person


# ---------------------------------------------------------------- [E] und Linksklick

func _eingabe() -> void:
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	if e_affe >= 0:
		var lang := Time.get_ticks_msec() - e_ms
		if Input.is_action_pressed("interact") and lang >= int(HALTEN_S * 1000.0):
			req_griff.rpc_id(1, e_affe)
			e_affe = -1
		elif not Input.is_action_pressed("interact"):
			if _leer(e_affe) and not main.monkeys[e_affe].hold:
				req_griff.rpc_id(1, e_affe)
			else:
				req_klau.rpc_id(1, e_affe)
			e_affe = -1
	var i := affe_von(lp.peer_id) if not griffe.is_empty() else -1
	if i < 0:
		dreht_ich = false
		return
	var druck: bool = Input.is_action_pressed("chop") and lp._playing() and not lp.mob
	if druck and griffe[i].ph == "zieh" and not dreht_ich and griffe[i].t > 0.3:
		dreht_ich = true
		req_schwung.rpc_id(1)
	elif not druck and griffe[i].ph == "schwung" and dreht_ich and griffe[i].t > 0.25:
		dreht_ich = false
		req_werfen.rpc_id(1, lp.yaw)
	elif not druck and griffe[i].ph == "zieh":
		dreht_ich = false


func _leer(i: int) -> bool:
	return Time.get_ticks_msec() < int(klau_ms.get(i, 0))


## Affen mit Beruf: Kurier, Lehrer, Schiedsrichter, Verkäufer, Bongo, Croupier
func _berufsaffen() -> Array:
	var out := []
	for a in main.holztafel.affen:
		out.append(a.f.n)
	if main.funktionen:
		if main.funktionen.flohmarkt:
			for a in main.funktionen.flohmarkt.affen:
				out.append(a.n)
		if main.funktionen.duell and not main.funktionen.duell.affe.is_empty():
			out.append(main.funktionen.duell.affe.n)
	if main.halle and main.halle.dealer:
		out.append(main.halle.dealer)
	if main.band.has("AffeKopf"):
		out.append(main.band.AffeKopf.get_parent())
	return out


func target(pos: Vector3) -> Array:
	var lp = main.local_player
	if lp == null or lp.riding or haelt(lp.peer_id) or main.build_mode:
		return []
	var best := -1
	var bd := 0.8
	for i in main.monkeys.size():
		var m: Dictionary = main.monkeys[i]
		if absf(m.pos.x - pos.x) > NAH or absf(m.pos.z - pos.z) > NAH or griffe.has(i) or m.state == "ko" or absf(m.pos.y - pos.y) > 2.5:
			continue
		if main._flat(m.pos).distance_to(main._flat(pos)) > NAH:
			continue
		var d: float = main.interact.blick(m.node.global_position + Vector3(0, 0.8, 0), self)
		if d > bd:
			bd = d
			best = i
	if best >= 0:
		return ["affe_e", "affe", best]
	if lp.schleicht or lp.hock > 0.5:
		for n in _berufsaffen():
			if is_instance_valid(n) and n.is_visible_in_tree() and n.global_position.distance_to(pos) < NAH + 0.4 and main.interact.blick(n.global_position + Vector3(0, 0.8, 0), self) > 0.85:
				return ["affe_e", "job", n]
	return []


func prompt(t: Array) -> String:
	match str(t[1]):
		"halten":
			var i := affe_von(main.local_player.peer_id)
			if i >= 0 and griffe[i].ph == "schwung":
				return "[Werfen] nochmal drücken: werfen!" if main.von_oben() else "Loslassen: werfen!"
			return "[Werfen] schleudert ihn: bis 100 m weit" if main.von_oben() else "[Schleudern] halten: werfen   [E] Laufen lassen" if main.mobile else "Linksklick halten: werfen   [E] Laufen lassen"
		"job":
			return "[E] Am Schwanz ziehen?"
	if main.monkeys[t[2]].hold:
		return "[E] Holz zurückholen   [E] halten: Am Schwanz packen"
	return "[E] Am Schwanz packen" if _leer(t[2]) else "[E] In die Taschen greifen   [E] halten: Am Schwanz packen"


func use(t: Array) -> void:
	match str(t[1]):
		"halten":
			if main.von_oben():
				var i := affe_von(main.local_player.peer_id)
				if i >= 0 and griffe[i].ph == "schwung":
					req_werfen.rpc_id(1, main.local_player.yaw)
				else:
					req_schwung.rpc_id(1)
			else:
				req_los.rpc_id(1)
		"job":
			if is_instance_valid(t[2]):
				req_job.rpc_id(1, t[2].global_position + Vector3(0, 1.0, 0))
		"affe":
			e_affe = t[2]
			e_ms = Time.get_ticks_msec()


# ---------------------------------------------------------------- Wie weit fliegt er? (Balken unter dem Fadenkreuz)

func _kraft_tick() -> void:
	var lp = main.local_player
	var i := affe_von(lp.peer_id) if lp != null and not griffe.is_empty() else -1
	var an: bool = i >= 0 and griffe[i].ph == "schwung" and main.stats_panel.visible
	if kraft == null:
		if not an:
			return
		kraft = Control.new()
		kraft.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		kraft.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kraft.draw.connect(_kraft_malen)
		main.ui_root.add_child(kraft)
	kraft.visible = an
	if an:
		kraft.queue_redraw()


func _kraft_malen() -> void:
	var i := affe_von(main.local_player.peer_id)
	if i < 0:
		return
	var weit := wurfweite(griffe[i].t)
	var u := weit / WEIT_MAX
	var feld := Rect2(-150, 62, 300, 26)
	kraft.draw_rect(feld.grow(5), Color(0.2, 0.11, 0.05, 0.92))
	kraft.draw_rect(feld, Color(0.36, 0.23, 0.12))
	kraft.draw_rect(Rect2(feld.position, Vector2(feld.size.x * u, feld.size.y)), Color(0.45, 0.78, 0.3).lerp(Color(1, 0.75, 0.15), smoothstep(0.1, 0.6, u)).lerp(Color(1, 0.36, 0.14), smoothstep(0.7, 1.0, u)))
	for k in [25, 50, 75]:
		kraft.draw_line(feld.position + Vector2(k * 3.0, 0), feld.position + Vector2(k * 3.0, feld.size.y), Color(0.2, 0.11, 0.05, 0.6), 2.0)
	var o := orbit_teil(griffe[i].t)
	if o > 0.0:  # zweite Runde: über 100 Meter hinaus wird es Nacht im Balken, bis die Sterne da sind
		var voll := o >= 1.0
		var puls := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.018)
		kraft.draw_rect(Rect2(feld.position, Vector2(feld.size.x * o, feld.size.y)), Color(0.98, 0.66, 0.1).lerp(Color(1.0, 0.86, 0.4), puls) if voll else Color(0.2, 0.18, 0.5))
		for k in 7:
			var st := feld.position + Vector2(20 + k * 43.0, 13 + (6 if k % 2 else -6))
			if st.x < feld.position.x + feld.size.x * o:
				kraft.draw_circle(st, 2.0 + puls, Color(1, 0.95, 0.7))
		if voll:
			kraft.draw_rect(feld.grow(5.0 + 3.0 * puls), Color(1, 0.86, 0.35), false, 3.0)
	var text := "%d m" % int(round(weit)) if o <= 0.0 else (tr("Zu den Sternen! Loslassen!") if o >= 1.0 else tr("Weiter! Weiter!"))
	kraft.draw_string_outline(main.font_bold, Vector2(-150, 83), text, HORIZONTAL_ALIGNMENT_CENTER, 300, 22, 8, Color(0.16, 0.08, 0.03))
	kraft.draw_string(main.font_bold, Vector2(-150, 83), text, HORIZONTAL_ALIGNMENT_CENTER, 300, 22, Color(1, 0.97, 0.88))


# ---------------------------------------------------------------- Auge am Bildrand

func _auge_tick(delta: float) -> void:
	var lp = main.local_player
	var an: bool = main.in_game and main.overlay_kind == "" and not main.build_mode and main.stats_panel.visible and lp != null and (lp.schleicht or blick_ziel >= 0.3)
	auge_da = move_toward(auge_da, 1.0 if an else 0.0, delta * 4.0)
	if auge == null:
		if auge_da <= 0.0:
			return
		auge = Control.new()
		auge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		auge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		auge.draw.connect(_auge_malen)
		main.ui_root.add_child(auge)
		deckel.resize(18)
	auge.visible = auge_da > 0.0
	if not auge.visible:
		return
	var alt := blick_ist
	blick_ist = move_toward(blick_ist, blick_ziel, delta * 2.5)
	auge.modulate.a = auge_da * 0.95
	if alt != blick_ist or auge_da < 1.0 or blick_ist > 0.75:
		auge.queue_redraw()


func _auge_malen() -> void:
	var mitte := Vector2(-322, -40)  # links neben der Leiste
	var c := Color(0.93, 0.9, 0.78).lerp(Color(1, 0.78, 0.2), clampf(blick_ist * 2.0, 0.0, 1.0)).lerp(Color(1, 0.32, 0.18), clampf(blick_ist * 2.0 - 1.0, 0.0, 1.0))
	if blick_ist > 0.75:
		mitte.x += sin(Time.get_ticks_msec() * 0.05) * 2.0
	auge.draw_circle(mitte, 25.0, Color(0.16, 0.09, 0.04, 0.82))
	auge.draw_arc(mitte, 25.0, 0.0, TAU, 24, Color(0.62, 0.42, 0.2), 3.0)
	var auf := lerpf(0.0, 10.0, smoothstep(0.0, 0.7, blick_ist))
	if auf < 1.0:  # zu: keiner schaut
		auge.draw_arc(mitte + Vector2(0, -9), 17.0, 0.5, PI - 0.5, 12, c, 3.5)
		for k in 3:
			var w := PI * 0.5 + (k - 1) * 0.5
			auge.draw_line(mitte + Vector2(0, -9) + Vector2(cos(w), sin(w)) * 17.0, mitte + Vector2(0, -9) + Vector2(cos(w), sin(w)) * 23.0, c, 3.0)
		return
	for k in 18:
		var x := (float(k) / 8.0 if k < 9 else float(17 - k) / 8.0) * 2.0 - 1.0
		deckel[k] = mitte + Vector2(x * 17.0, (-1.0 if k < 9 else 1.0) * (auf * (1.0 - x * x) + 0.4))
	auge.draw_colored_polygon(deckel, c)
	auge.draw_circle(mitte, minf(auf * 0.62, 6.0), Color(0.12, 0.06, 0.03))


# ---------------------------------------------------------------- Kontrollbilder (--u149affe)

func posen() -> void:
	var lp = main.local_player
	var ma = main
	var los := func(ich: bool, dist: float) -> Array:  # [Spieler, Affe 0]: ich halte ihn oder ein Freund neben mir
		ma.shot_freeze = true
		halt = true
		duck = false
		for i in griffe.keys():
			ende_fx(i)
		blick_ziel = 0.0
		lp.remove_meta("griff_ms")
		var m: Dictionary = ma.monkeys[0]
		var bb: Vector2 = ma._zone_band(m.zone)
		var platz: Vector3 = ma._flat(ma._at_q(PI * 0.5, bb.x + 3.0)) + Vector3(0, 0.3, 0)
		ma._pose(platz, platz + Vector3(0, 0, 9), -0.15)
		var fr = ma._spawn_player(2)
		fr.position = platz + (Vector3(6, 0, -3) if ich else Vector3(0, 0, dist))
		fr.target_pos = fr.position
		fr.yaw = lp.yaw + PI * 0.5
		fr.target_yaw = fr.yaw
		fr.schleicht = false
		for k in [0, 1, 2]:
			var x: Dictionary = ma.monkeys[k]
			x.state = "wander"
			x.hold = false
			x.pos = platz + Vector3(-3.0 + k * 3.0, 0, 14 + k)
			x.target = x.pos
			x.node.position = x.pos
			x.node.rotation.y = 0.0
		await get_tree().create_timer(0.8).timeout
		return [lp if ich else fr, m]
	var ph := func(i: int, was: String, peer: int, ort: Vector3, t: float) -> Dictionary:
		start_fx(i, was, peer, ort)
		griffe[i].t = t
		return griffe[i]
	var schau := func(x: Array, wert: float) -> void:
		var m: Dictionary = x[1]
		m.pos = lp.position + Vector3(0.6, -0.25, 3.0)
		m.node.position = m.pos
		m.node.rotation.y = PI if wert < 0.4 else 0.0
		duck = true
		blick_ziel = wert
	for x in [["a_schleich_zu", 0.0], ["a_schleich_halb", 0.5], ["a_schleich_rot", 1.0]]:
		ma.shot_posen.append([x[0], func(): schau.call(await los.call(true, 0.0), x[1])])
	ma.shot_posen.append(["a_f_schleich", func():
		var x: Array = await los.call(false, 3.2)
		x[0].schleicht = true
		x[1].pos = x[0].position + Vector3(-1.9, -0.25, 0.2)
		x[1].node.position = x[1].pos
		x[1].node.rotation.y = PI * 0.5])
	ma.shot_posen.append(["a_tasche", func():
		var x: Array = await los.call(true, 0.0)
		ph.call(0, "taschen", 1, lp.position + Vector3(0.2, -0.25, 2.2), 0.5)
		klau_fx(0, 1, "banane")])
	for e in [true, false]:
		var vor := "a_" if e else "a_f_"
		for lieg in [1.0, 0.0]:
			ma.shot_posen.append([vor + ("zieh" if lieg > 0.5 else "stemmt"), func():
				var x: Array = await los.call(e, 3.4)
				var p = x[0]
				if e:
					lp.pitch = -0.55
				var hin := Vector3(0.2, 0, 2.0) if e else Vector3(1.9, 0, 0.0)
				var g: Dictionary = ph.call(0, "zieh", p.peer_id, p.position + hin, 0.75)
				g.lieg = lieg
				g.yaw = atan2(-hin.x, -hin.z)])
		ma.shot_posen.append([vor + "schwung", func():
			var x: Array = await los.call(e, 4.2)
			var g: Dictionary = ph.call(0, "schwung", x[0].peer_id, x[0].position + Vector3(0, 0, 1), 1.4)
			g.winkel = 1.5 if e else 0.25])
	ma.shot_posen.append(["a_camp", func():  # Update 220: mit ihm mitten durchs Camp
		await los.call(true, 0.0)
		lp.position = ma.SPAWN + Vector3(0, 0, 4)
		lp.pitch = -0.12
		if lp.first_person:
			lp.toggle_view()
		var g: Dictionary = ph.call(0, "zieh", 1, lp.position + Vector3(0.4, 0, -1.4), 0.75)
		g.boden = 0.0
		g.lieg = 1.0])
	ma.shot_posen.append(["a_schwung_voll", func():
		var x: Array = await los.call(true, 4.2)
		ph.call(0, "schwung", 1, x[0].position + Vector3(0, 0, 1), 5.2).winkel = 1.5])
	ma.shot_posen.append(["a_weitwurf", func():
		await los.call(true, 0.0)
		lp.pitch = 0.45
		flug_fx(0, 1, lp.position + Vector3(0, -0.3, 95), 4.6, 1.0, false)
		griffe[0].von = lp.position + Vector3(0, 1, 1)
		griffe[0].t = 0.5])
	ma.shot_posen.append(["a_schwung_orbit", func():
		var x: Array = await los.call(true, 4.2)
		ph.call(0, "schwung", 1, x[0].position + Vector3(0, 0, 1), SCHWUNG_ORBIT + 0.2).winkel = 1.5])
	for o in [["a_orbit_los", 0.25], ["a_orbit_hoch", 0.9], ["a_orbit_stern", ORBIT_FLUG + 0.35], ["a_orbit_schirm", ORBIT_DA - 1.7]]:
		ma.shot_posen.append([o[0], func():
			await los.call(true, 0.0)
			lp.position += Vector3(0, 0, 13)  # hinter dem Tor, freier Himmel
			lp.pitch = 0.36 if o[1] > 8.0 else 0.42
			orbit_fx(0, 1, lp.yaw, lp.position + Vector3(0, -0.3, 9.0))
			griffe[0].von = lp.position + Vector3(0, 1, 1)
			griffe[0].himmel = griffe[0].von + Vector3(0, 0.6, 0.8) * ORBIT_M
			griffe[0].t = o[1]])
	ma.shot_posen.append(["a_flug", func():
		var x: Array = await los.call(false, 3.4)
		flug_fx(0, 2, x[0].position + Vector3(-6, -0.3, 3), 1.0, 0.7, false)
		griffe[0].von = x[0].position
		griffe[0].t = 0.35])
	for y in [["a_busch", "busch", 0.7], ["a_sitz", "sitz", 0.6], ["a_schimpf", "schimpf", 0.6], ["a_schreck", "schreck", 0.25]]:
		ma.shot_posen.append([y[0], func():
			await los.call(true, 0.0)
			var ort: Vector3 = lp.position + Vector3(0, -0.3, 3.2)
			if y[1] == "busch":
				var b := Vector3.INF
				for w in 40:
					b = _busch(ma._flat(lp.position) + Vector3(w % 8 - 4, 0, w / 8) * 3.0)
					if b != Vector3.INF:
						break
				print("U149 busch ", b)
				if b != Vector3.INF:
					ort = b + Vector3(0, ma.monkeys[0].pos.y, 0)
					lp.position = b + Vector3(0, 0.3, -3.2)
			ph.call(0, y[1], 1, ort, y[2])])
	ma.shot_posen.append(["a_treffer", func():
		await los.call(true, 0.0)
		ph.call(0, "sitz", 1, lp.position + Vector3(-1.0, -0.3, 3.6), 0.5)
		flug_fx(1, 0, lp.position + Vector3(2.4, -0.3, 4.4), 0.5, 0.3, false)
		griffe[1].von = lp.position + Vector3(-0.6, -0.3, 3.6)
		griffe[1].t = 0.28])
	ma.shot_posen.append(["a_beruf", func():
		await los.call(true, 0.0)
		var n: Node3D = _berufsaffen()[0]
		var vorn: Vector3 = -n.global_basis.z
		ma._pose(ma._flat(n.global_position) + vorn * 2.3 + Vector3(0, 0.3, 0), n.global_position, -0.1)
		duck = true
		await get_tree().create_timer(0.5).timeout
		job_fx(n.global_position + Vector3(0, 1.0, 0), 1)])


# ---------------------------------------------------------------- Prüfen (main.selftest, Host)

func selbsttest() -> Array:
	var f := []
	var lp = main.local_player
	var ort: Vector3 = lp.global_position
	var vorn := Vector3(0, 0, -1)
	if merken(true, 2.7, Vector3(0, 0, 3), vorn, false) != 0.0 or merken(true, 2.7, Vector3(0, 0, -3), vorn, false) <= 0.0:
		f.append("schleichen von hinten/vorn")
	if merken(false, 10.0, Vector3(0, 0, 9), vorn, false) <= merken(false, 5.0, Vector3(0, 0, 4), vorn, false) or merken(false, 10.0, Vector3(0, 0, 13), vorn, false) != 0.0:
		f.append("schleichen rennen")
	var i := 5
	var j := 6
	var m: Dictionary = main.monkeys[i]
	var o: Dictionary = main.monkeys[j]
	var alt := []
	for x in [m, o]:
		alt.append({"state": x.state, "pos": x.pos, "hold": x.hold, "target": x.target, "cd": x.cd, "zone": x.zone})
	var inv0: Dictionary = main.inv.get(1, {}).duplicate()
	var geld: float = main.money
	var bb: Vector2 = main._zone_band(m.zone)
	var pos: Vector3 = main._flat(main._at_q(0.7, (bb.x + bb.y) * 0.5))
	lp.global_position = pos + Vector3(0, 0.1, 0)
	m.pos = pos + Vector3(0, 0, 1.5)
	m.state = "wander"
	m.hold = false
	klau_ms.erase(i)
	ich_ms.erase(1)
	req_klau(i)
	var ban: int = main.inv.get(1, {}).get("banane", 0)
	if not (ban == int(inv0.get("banane", 0)) + 1 or main.money > geld) or main.money - geld > fund(m) + 0.01:
		f.append("affe beklauen")
	if m.state != "griff" or griffe[i].ph != "taschen":
		f.append("affe merkt nichts %s" % m.state)
	ende_fx(i)
	m.state = "wander"
	req_klau(i)
	if griffe.has(i):
		f.append("affe zweimal beklaut")
	m.hold = true
	m.stolen = 5.0
	req_klau(i)
	if m.hold or not griffe.has(i):
		f.append("affe holz zurück")
	ende_fx(i)
	m.state = "wander"
	lp.global_position = pos + Vector3(20, 0.1, 0)
	req_griff(i)
	if haelt(1):
		f.append("affe zu weit gepackt")
	lp.global_position = pos + Vector3(0, 0.1, 0)
	req_griff(i)
	if not haelt(1) or m.state != "griff":
		f.append("affe packen")
		return f
	req_werfen(0.0)
	if griffe[i].ph != "zieh":
		f.append("affe wurf ohne schwung")
	m.pos = pos + Vector3(0, 0, 4)
	_bewegen(i, griffe[i], 0.4)
	if m.pos.distance_to(lp.global_position) > LEINE + 0.9:
		f.append("affe schleift nicht %.1f" % m.pos.distance_to(lp.global_position))
	griffe[i].t = 300.0  # Update 220: er kommt mit, so lange und so weit man will
	lp.global_position = main.SPAWN
	_bewegen(i, griffe[i], 0.05)
	_host(0.05)
	if not haelt(1) or main._flat(m.pos).distance_to(main._flat(main.SPAWN)) > LEINE + 0.9 or speed_mult(lp) < 1.0:
		f.append("affe kommt nicht mit ins Camp %s" % m.pos)
		return f
	lp.global_position = pos + Vector3(0, 0.1, 0)
	_bewegen(i, griffe[i], 0.05)
	req_schwung()
	_bewegen(i, griffe[i], SCHWUNG_VOLL)
	o.state = "flee"  # Dieb mit Beute genau in Wurfrichtung
	o.zone = m.zone
	o.hold = true
	o.stolen = 5.0
	o.pos = pos + Vector3(0, 0, -6)
	req_werfen(0.0)
	if griffe[i].ph != "flug":
		f.append("affe werfen %s" % griffe[i].ph)
	for k in 40:
		_bewegen(i, griffe[i], 0.05)
		_host(0.05)
		if griffe[i].ph != "flug":
			break
	if griffe[i].ph != "sitz" or o.hold or not griffe.has(j):
		f.append("affe trifft dieb %s %s" % [griffe[i].ph, o.hold])
	for k in 200:
		for x in griffe:
			griffe[x].t += 0.1
		_host(0.0)
		if griffe.is_empty():
			break
	if not griffe.is_empty() or m.state != "flee" or m.node.collision_layer != 2:
		f.append("affe rennt nicht weg %s %s" % [m.state, griffe.keys()])
	if wurfweite(SCHWUNG_VOLL) != WEIT.y or wurfweite(SCHWUNG_WEIT) != WEIT_MAX:
		f.append("affe wurfweite")
	m.state = "wander"  # lange geladen: weit über die Bäume, danach läuft er selbst heim
	m.hold = false
	m.pos = pos + Vector3(0, 0, 1.5)
	req_griff(i)
	griffe[i].t = 1.0
	req_schwung()
	griffe[i].t = SCHWUNG_WEIT
	o.hold = false
	var weg: Vector3 = main._flat(main._at_q(0.7, main._zone_band(m.zone).y + 40.0)) - pos
	req_werfen(atan2(-weg.x, -weg.z))
	var flog: float = main._flat(griffe[i].nach).distance_to(pos)
	if griffe[i].ph != "flug" or flog < 85.0 or flog > 104.0:
		f.append("affe weitwurf %.1f" % flog)
	_bewegen(i, griffe[i], griffe[i].dauer * 0.5)
	if m.pos.y < 20.0:
		f.append("affe weitwurf zu flach %.1f" % m.pos.y)
	m.pos = griffe[i].nach
	ende_fx(i)
	m.state = "wander"  # noch länger geladen: bis zu den Sternen, danach kommt er am Schirm zurück
	m.pos = pos + Vector3(0, 0, 1.5)
	lp.global_position = pos + Vector3(0, 0.1, 0)
	req_griff(i)
	griffe[i].t = 1.0
	req_schwung()
	griffe[i].t = SCHWUNG_ORBIT
	req_werfen(0.0)
	if griffe[i].ph != "orbit":
		f.append("affe orbit %s" % griffe[i].ph)
	else:
		_bewegen(i, griffe[i], ORBIT_FLUG)
		if m.pos.y < 25.0:
			f.append("affe orbit zu niedrig %.1f" % m.pos.y)
		_bewegen(i, griffe[i], ORBIT_DA - ORBIT_FLUG)
		_host(0.0)
		if griffe[i].ph != "sitz" or main._flat(m.pos).distance_to(pos) > 14.0 or m.pos.y > 1.5 or m.has("schirm"):
			f.append("affe kommt nicht aus dem orbit zurück %s %s" % [griffe[i].ph, m.pos - pos])
	m.pos = pos + weg.normalized() * flog
	ende_fx(i)
	m.state = "wander"
	m.heim = HEIM_S
	main._monkey_step(i, 0.05)
	if main._flat(m.pos).distance_to(pos) < flog - 3.0:
		f.append("affe springt nach dem weitwurf zurück")
	var uhrzeit: float = main.day_time
	main.day_time = 0.9  # Runde 210: auch nachts läuft er erst heim
	for k in 600:
		main._monkey_step(i, 0.05)
	main.day_time = uhrzeit
	bb = main._zone_band(m.zone)
	if main._dist_c(m.pos) < bb.x - 0.1 or main._dist_c(m.pos) > bb.y + 0.1:
		f.append("affe findet nicht heim")
	for z in [2, 14, 24]:  # Runde 210: am Rand der Zone hielt ihn die ungenaue Umrechnung fest, bis zu 75 m daneben
		m.zone = z
		bb = main._zone_band(z)
		for k in 24:
			m.state = "wander"
			m.hold = true  # sonst schläft er nachts ein
			m.heim = 0.0
			m.pos = main._at_q(k * TAU / 24.0, bb.y + 90.0)
			m.target = m.pos
			main._monkey_step(i, 0.05)
			if main._dist_c(m.pos) > bb.y + 0.1 or main._dist_c(m.pos) < bb.x - 0.1:
				f.append("affe hängt am Rand von Zone %d fest: %.1f, erlaubt %s" % [z, main._dist_c(m.pos), bb])
				break
	griffe.clear()
	for x in 2:
		_aufraeumen([m, o][x])
		for k in alt[x]:
			[m, o][x][k] = alt[x][k]
	klau_ms.erase(i)
	ich_ms.erase(1)
	main.inv[1] = inv0
	main._send_inv(1)
	main.money = geld
	lp.global_position = ort
	return f
