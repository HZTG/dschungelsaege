extends Node
## Update 120 Erkundung (C-Liste): Am Camp-Rand steht das Expeditions-Tor mit einem Holz-Steg in den Dschungel,
## daneben der Ausguck (Späher) und die Logbuch-Tafel. Man trägt einen Helfer zum Tor und drückt [E]: er schnallt den
## Rucksack um, läuft über den Steg in den Dschungel und verschwindet zwischen den Bäumen. Nach ein paar Minuten kommt
## er mit einem prallen Fund-Bündel zurück, winkt, bringt alles zum Rohstoff-Regal und lädt ab.
## Funde: Samen, Edelholz, Karten-Schnipsel (4 = Schatzkarte am Logbuch), Kuriositäten (Bernstein, Fossil, Relikt).
## Nichts Gefährliches: Helfer kommen IMMER zurück (auch offline: dann stehen sie beim Laden schon am Waldrand).
## Daten: prog.hw[i].exp {bis, fund}, prog.exlog [{n, text, z}], prog.ex_n. Zustände 40-45 (siehe tick()).

var main: Node
var bf: Node  # berufe.gd
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/berufe.glb"
const GLB_A := "res://models/abenteuer.glb"  # Update 149: Tor, Logbuch und Ausguck neu (art/abenteuer.py)
const PLATZ := AABB(Vector3(-4.5, 0.05, -2.5), Vector3(9.4, 5.0, 11.8))
const DAUER := 420.0
const SPAEHER_TEMPO := 0.8
const GLEICHZEITIG := 2
const LOG_MAX := 8
const SCHNIPSEL_KARTE := 4
const TOR_VORN := Vector3(0, 0, -2.6)
const DRAUSSEN := Vector3(0, 0, 22.0)
const LOG_POS := Vector3(-3.4, 0, -1.0)
const AUSGUCK_POS := Vector3(3.6, 0, 0.6)
const KURIOS := [["bernstein", 0.5], ["fossil", 0.3], ["relikt", 0.2]]
const ERLEBT := ["hat einen Frosch mit Hut gesehen", "ist über eine Liane gestolpert und hat gelacht", "hat mit einem Tukan Kekse geteilt",
	"hat sich kurz verlaufen und den Rückweg gepfiffen", "hat einen Wasserfall gefunden (sehr nass)", "wurde von einem Faultier freundlich ignoriert",
	"hat unter einem Riesenfarn ein Nickerchen gemacht", "hat Blätter im Haar und grinst", "hat einen Baum gefunden, der wie Fritz aussieht",
	"hat einem Papagei das Wort Holz beigebracht", "ist auf einem Moos-Teppich ausgerutscht", "hat Glühwürmchen gezählt (bis 41)"]

var node: Node3D
var ausguck: Node3D
var tor_t := 0.0


func bauen() -> void:
	node = Node3D.new()
	node.name = "ExpeditionsTor"
	main.add_child(node)
	for t in [["Tor", Vector3.ZERO], ["Steg", Vector3.ZERO], ["Logbuch", LOG_POS]]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB if t[0] == "Steg" else GLB_A, t[0])
		mi.position = t[1]
		node.add_child(mi)
	ausguck = Node3D.new()
	ausguck.name = "Ausguck"
	ausguck.position = AUSGUCK_POS
	node.add_child(ausguck)
	var am := MeshInstance3D.new()
	am.mesh = main.glb_mesh(GLB_A, "Ausguck")
	ausguck.add_child(am)
	bf._schild(node, "ERKUNDUNG", Vector3(0, 2.55, -0.11), 34)
	bf._schild(node, "LOGBUCH", LOG_POS + Vector3(0, 2.33, -0.11), 28)
	var boxen := []
	for x in [-1.7, 1.7]:
		boxen.append([Vector3(x, 1.9, 0), Vector3(0.5, 3.8, 0.5)])
	for x in [-0.95, 0.95]:
		boxen.append([LOG_POS + Vector3(x, 1.15, 0), Vector3(0.2, 2.3, 0.2)])
	boxen.append([LOG_POS + Vector3(0, 0.5, -0.75), Vector3(0.5, 1.0, 0.4)])
	for x in [-0.8, 0.8]:
		for z in [-0.8, 0.8]:
			boxen.append([AUSGUCK_POS + Vector3(x, 2.3, z), Vector3(0.2, 4.6, 0.2)])
	bf._koerper(node, boxen)


## Am Camp-Rand, Vorderseite zum Camp, Steg zeigt nach draußen; möglichst nah am Helfer-Markt
func platz() -> void:
	if main.lager_platz(node, PLATZ):  # Update 132: fester Platz im Lagerplan
		_schneise()
		return
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var hu: Node3D = main.station_nodes.get("huette")
	var hw_a := 0.0
	if hu:
		hw_a = atan2(hu.global_position.z - main.CENTER.z, hu.global_position.x - main.CENTER.x)
	var best := 1e9
	var wahl := [node.global_position, node.rotation.y]
	for q in [main.ZR[0] - 4.0, main.ZR[0] - 6.0, main.ZR[0] - 2.0, main.ZR[0] - 8.0, main.ZR[0]]:
		for i in 48:
			var a := i * TAU / 48.0
			var p: Vector3 = main._at_q(a, float(q))
			p.y = 0.0
			var d: Vector3 = main._flat(main.CENTER - p).normalized()
			node.global_position = p
			node.rotation = Vector3(0, atan2(-d.x, -d.z), 0)
			var s: float = bf.wertung(node, PLATZ, alle, false) + absf(wrapf(a - hw_a, -PI, PI)) * 20.0
			if s < best:
				best = s
				wahl = [p, node.rotation.y]
		if best < 1000.0:
			break
	node.global_position = wahl[0]
	node.rotation.y = wahl[1]
	if "--u120check" in OS.get_cmdline_user_args():
		print("U120CHECK tor-wertung ", best)
	_schneise()


## Host: Bäume auf dem Steg und um Tor, Ausguck und Logbuch verschwinden (Schneise in den Dschungel)
func _schneise() -> void:
	if not multiplayer.is_server() or main.t_state.is_empty():
		return
	var welt: AABB = (node.global_transform * PLATZ).grow(0.5)
	var ids := PackedInt32Array()
	for i in main._clear_ids(welt.get_center(), welt.size.length() * 0.5 + 1.0):
		var tp: Vector3 = main.tree_pos(i)
		if welt.grow(main.tree_r(i)).has_point(Vector3(tp.x, welt.position.y + 0.5, tp.z)):
			ids.append(i)
	for i in ids:
		main.t_state[i] = 2
	if not ids.is_empty():
		main.set_tree_states.rpc(ids, 2)


func _w(lokal: Vector3) -> Vector3:
	return main._flat(node.global_transform * lokal)


# ================================================================ Losschicken (Host)

func unterwegs() -> int:
	var n := 0
	for h in main.prog.get("hw", []):
		n += 1 if h.has("exp") else 0
	return n


func dauer() -> float:
	return DAUER * (SPAEHER_TEMPO if bf.spaeher_oben() else 1.0)


@rpc("any_peer", "call_local", "reliable")
func req_los(k: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var hw: Array = main.prog.get("hw", [])
	if k < 0 or k >= hw.size() or int(main.hmarkt.traeger.get(k, -1)) != s or hw[k].has("exp"):
		return
	if unterwegs() >= GLEICHZEITIG:
		main._tell(s, "Höchstens %d Helfer sind gleichzeitig auf Erkundung." % GLEICHZEITIG)
		return
	var d := dauer()
	hw[k].exp = {"bis": Time.get_unix_time_from_system() + d}
	main.hmarkt.traeger_sync.rpc(k, 0)
	if k < main.workers.size():
		main.workers[k].pos = _w(TOR_VORN)
		main.workers[k].state = 40
		main.workers[k].t = 0.0
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s zieht auf Erkundung in den Dschungel! Zurück in etwa %d Minuten.%s" % [hw[k].n, roundi(d / 60.0), "  (Der Späher hat den Weg ausgekundschaftet.)" if d < DAUER else ""])


## Host: was bringt ein Helfer mit?
func wuerfeln(hw: Dictionary) -> Dictionary:
	var f := {"samen": randi_range(1, 3)}
	if randf() < 0.65:
		f.edelholz = randi_range(1, 2)
	var sn := 1 if randf() < 0.5 else 0
	if bf.beruf(hw) == "spaeher":
		sn += 1
	if sn > 0:
		f.schnipsel = sn
	if randf() < 0.12 + 0.01 * main.hw_lvl(hw):
		var r := randf()
		for k in KURIOS:
			r -= float(k[1])
			if r <= 0.0:
				f[k[0]] = 1
				break
	if bf.spaeher_oben():  # Späher hat vom Ausguck aus eine gute Stelle gesehen
		var extra: String = ["samen", "edelholz"][randi() % 2]
		f[extra] = int(f.get(extra, 0)) + 1
	return f


func fund_text(f: Dictionary) -> String:
	var t := []
	for k in f:
		t.append("%d %s" % [int(f[k]), main.sache(k, int(f[k])) if main.ITEMS.has(k) else str(k)])
	return ", ".join(t)


## Host: Bündel am Regal abladen -> alles ins Rohstoff-Regal, Eintrag ins Logbuch
func abladen(hw: Dictionary) -> void:
	var f: Dictionary = hw.get("exp", {}).get("fund", {})
	if f.is_empty():
		f = wuerfeln(hw)
	var r: Dictionary = main.prog.get("regal", {})
	for k in f:
		r[k] = int(r.get(k, 0)) + int(f[k])
		main.book_add("item_" + str(k))
	main.prog.regal = r
	hw.erase("exp")
	var lg: Array = main.prog.get("exlog", [])
	lg.push_front({"n": str(hw.n), "text": fund_text(f), "z": ERLEBT[randi() % ERLEBT.size()], "t": Time.get_time_string_from_system().substr(0, 5)})
	while lg.size() > LOG_MAX:
		lg.pop_back()
	main.prog.exlog = lg
	main.prog.ex_n = int(main.prog.get("ex_n", 0)) + 1
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s ist zurück und hat ins Regal geräumt: %s." % [hw.n, fund_text(f)])


## Zustände: 40 zum Tor, 41 über den Steg in den Dschungel, 42 weg, 43 zurück zum Tor, 44 zum Regal, 45 abladen
func tick(k: int, w: Dictionary, hw: Dictionary, delta: float) -> bool:
	if not hw.has("exp") or node == null:
		return false
	var jetzt := Time.get_unix_time_from_system()
	var bis := float(hw.exp.get("bis", 0.0))
	var st := int(w.state)
	if st < 40 or st > 45:
		if jetzt < bis:
			st = 40
		else:  # nach dem Laden oder Absetzen: kommt gleich aus dem Wald
			st = 43
			w.pos = _w(DRAUSSEN)
			_fund_fest(hw)
		w.state = st
		w.t = 0.0
	match st:
		40:
			if main._worker_walk(w, _w(TOR_VORN), delta):
				w.state = 41
		41:
			if main._worker_walk(w, _w(DRAUSSEN), delta):
				w.state = 42
		42:
			w.pos = _w(DRAUSSEN)
			if jetzt >= bis:
				_fund_fest(hw)
				w.state = 43
				zurueck_fx.rpc(str(hw.n))
		43:
			if main._worker_walk(w, _w(TOR_VORN), delta):
				w.state = 44
		44:
			var ziel: Vector3 = bf._regal_vorn() if main.regal and main.regal.node else _w(TOR_VORN + Vector3(0, 0, -3))
			if main._worker_walk(w, ziel, delta):
				w.state = 45
				w.t = 0.0
		45:
			w.t += delta
			if w.t >= 1.5:
				abladen(hw)
				for _i in 3:
					main._hw_work(k, hw)
				abladen_fx.rpc(w.pos)
				w.state = 0
	return true


func _fund_fest(hw: Dictionary) -> void:
	if not hw.exp.has("fund"):
		hw.exp.fund = wuerfeln(hw)


@rpc("authority", "call_local", "reliable")
func zurueck_fx(wer: String) -> void:
	if headless or node == null:
		return
	tor_t = 2.5
	if main.local_player and main.local_player.global_position.distance_to(node.global_position) < 70.0:
		main.play_sfx("pop", node.global_position + Vector3(0, 2, 0), -2.0, 0.6)
		main.float_text(node.global_position + Vector3(0, 4.4, 0), "%s ist zurück!" % wer, Color(0.6, 1.0, 0.5), 56)


@rpc("authority", "call_local", "reliable")
func abladen_fx(pos: Vector3) -> void:
	if headless:
		return
	main.play_sfx("pop", pos, -4.0, 1.2)
	main.chips(pos + Vector3(0, 0.8, 0), Color(0.9, 0.75, 0.45), 14)


# ================================================================ Bild (alle)

func visual(vi: int, v: Dictionary, n: Node3D, delta: float, st: int) -> void:
	var weg := st == 42
	if n.visible == weg:
		n.visible = not weg
	var pack: MeshInstance3D = v.get("exp_pack")
	var art := "Rucksack" if st == 40 or st == 41 else ("Buendel" if st >= 43 and st <= 45 else "")
	var gear := n.get_node_or_null("BerufGear/ruecken") as Node3D
	if gear:
		gear.visible = art == ""
	if art == "":
		if pack:
			pack.visible = false
		return
	if pack == null or str(pack.get_meta("art", "")) != art:
		if pack == null:
			pack = MeshInstance3D.new()
			n.add_child(pack)
			v.exp_pack = pack
		var kp: Array = bf.koerper(n)
		var bb: AABB = kp[0] if not kp.is_empty() else AABB(Vector3(-0.3, 0, -0.3), Vector3(0.6, 1.3, 0.6))
		var rad: float = kp[1] if not kp.is_empty() else 0.3
		pack.mesh = main.glb_mesh(GLB, art)
		pack.set_meta("art", art)
		pack.set_meta("ruhe", Vector3(bb.get_center().x, bb.position.y + bb.size.y * 0.5, bb.get_center().z + rad * 0.95))
		pack.scale = Vector3.ONE * rad / 0.5 * 0.85
	pack.visible = true
	var ruhe: Vector3 = pack.get_meta("ruhe")
	var arm: Node3D = v.arm
	match st:
		40, 41, 44:
			n.position.y = absf(sin(v.t)) * 0.12
			pack.position = ruhe + Vector3(0, absf(sin(v.t)) * 0.04, 0)
			if arm:
				arm.rotation.x = sin(v.t) * 0.4
		43:  # Rückkehr: erst winken, dann zügig heim
			n.position.y = absf(sin(v.t)) * 0.12
			pack.position = ruhe
			if arm:
				arm.rotation.x = (-2.6 + sin(v.t * 2.2) * 0.5) if float(v.get("bt", 0.0)) < 3.0 else sin(v.t) * 0.4
		45:  # Bündel vom Rücken nach vorn auf den Boden
			var a := clampf(float(v.get("bt", 0.0)) / 1.2, 0.0, 1.0)
			pack.position = ruhe.lerp(Vector3(0, 0.15, -0.9), a) + Vector3(0, sin(a * PI) * 0.5, 0)
			n.position.y = -0.1
			if arm:
				arm.rotation.x = 0.6
	if st in [40, 41, 43] and node:  # auf dem Steg laufen sie auf den Brettern
		var l: Vector3 = node.global_transform.affine_inverse() * n.global_position
		if absf(l.x) < 1.1 and l.z > -2.0 and l.z < 9.0:
			n.position.y += 0.11


# ================================================================ Tor + Logbuch: anschauen, [E]

func _schaut(lokal: Vector3, reich: float, dot: float) -> bool:
	return node != null and main.helfer2 != null and not main.build_mode and main.helfer2._schaut(node.global_transform * lokal, reich, dot)


func target(_pos: Vector3) -> Array:
	if main.regal and main.regal.menge("schnipsel") >= SCHNIPSEL_KARTE and _schaut(LOG_POS + Vector3(0, 1.5, 0), 5.0, 0.93):
		return ["beruf", "log"]
	if main.hmarkt.trage_ich() and _schaut(Vector3(0, 2.0, 0), 8.0, 0.9):
		return ["beruf", "tor"]
	return []


func prompt(t: Array) -> String:
	if t[1] == "log":
		return "[E] Karte zusammensetzen (%d Schnipsel)" % SCHNIPSEL_KARTE if main.regal and main.regal.menge("schnipsel") >= SCHNIPSEL_KARTE else ""
	var k: int = main.hmarkt._mein_helfer()
	var hw: Array = main.prog.get("hw", [])
	if k < 0 or k >= hw.size():
		return ""
	if unterwegs() >= GLEICHZEITIG:
		return "Schon %d Helfer unterwegs. Warte, bis einer zurück ist." % GLEICHZEITIG
	return "[E] %s auf Erkundung schicken (etwa %d Min.)" % [hw[k].n, roundi(dauer() / 60.0)]


func use(t: Array) -> void:
	if t[1] == "log":
		req_karte.rpc_id(1)
		return
	var k: int = main.hmarkt._mein_helfer()
	if k < 0:
		main.play_sfx("klack", null, -10.0, 0.7)
		return
	req_los.rpc_id(1, k)


## Host: 4 Karten-Schnipsel aus dem Regal -> eine Schatzkarte in den Rucksack
@rpc("any_peer", "call_local", "reliable")
func req_karte() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var r: Dictionary = main.prog.get("regal", {})
	if int(r.get("schnipsel", 0)) < SCHNIPSEL_KARTE:
		return
	r.schnipsel = int(r.schnipsel) - SCHNIPSEL_KARTE
	main.prog.regal = r
	main._give(s, "karte", 1)
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s hat am Logbuch %d Karten-Schnipsel zu einer Schatzkarte zusammengesetzt!" % [main._pname(s), SCHNIPSEL_KARTE])
	abladen_fx.rpc(node.global_transform * (LOG_POS + Vector3(0, 1.0, -0.8)))


func logbuch_text() -> String:
	var s := "[b]Expeditions-Logbuch[/b]  (%d Erkundungen)" % int(main.prog.get("ex_n", 0))
	var jetzt := Time.get_unix_time_from_system()
	for h in main.prog.get("hw", []):
		if h.has("exp"):
			var rest := float(h.exp.get("bis", 0.0)) - jetzt
			s += "\n[color=#2d6a1e]Unterwegs: [b]%s[/b] %s[/color]" % [h.n, "(noch %d Min.)" % maxi(1, ceili(rest / 60.0)) if rest > 0.0 else "(kommt gerade zurück)"]
	var lg: Array = main.prog.get("exlog", [])
	if lg.is_empty():
		s += "\nNoch leer. Trag einen Helfer zum Tor und schick ihn los!"
	for e in lg.slice(0, 5):
		s += "\n%s [b]%s[/b]: %s. %s %s." % [str(e.get("t", "")), e.n, e.text, e.n, e.z]
	var sn: int = main.regal.menge("schnipsel") if main.regal else 0
	s += "\nKarten-Schnipsel im Regal: [b]%d / %d[/b]%s" % [sn, SCHNIPSEL_KARTE, "  [color=#6b4a1e][E] Schatzkarte zusammensetzen[/color]" if sn >= SCHNIPSEL_KARTE else ""]
	return s


func karte() -> void:
	var st = main.stationen
	if node == null or st == null:
		return
	if _schaut(LOG_POS + Vector3(0, 1.5, 0), 5.5, 0.9):
		st.fremd = [node.global_transform * (LOG_POS + Vector3(1.2, 2.0, -0.5)), main.icon_tex("item_karte"), logbuch_text()]
	elif _schaut(Vector3(0, 2.0, 0), 8.5, 0.88):
		var s := "[b]Expeditions-Tor[/b]  (unterwegs: %d / %d)\nTrag einen Helfer her und drück [E]: er läuft in den Dschungel und kommt nach etwa %d Minuten zurück.\nBringt mit: Samen, Edelholz, Karten-Schnipsel, manchmal Kuriositäten. Alles landet im Regal Rohstoffe.\nNichts Gefährliches: er kommt immer zurück." % [unterwegs(), GLEICHZEITIG, roundi(dauer() / 60.0)]
		if bf.spaeher_oben():
			s += "\n[color=#2d6a1e]Ein Späher sitzt auf dem Ausguck: schneller und mehr Funde![/color]"
		st.fremd = [node.global_position + Vector3(0, 3.6, 0), main.icon_tex("st_huette"), s]
	elif _schaut(AUSGUCK_POS + Vector3(0, 3.5, 0), 9.0, 0.93):
		st.fremd = [node.global_transform * (AUSGUCK_POS + Vector3(0, 5.2, 0)), main.icon_tex("st_huette"), "[b]Ausguck[/b]  (Späher: %s)\nSitzt hier oben ein Späher, dauern Erkundungen kürzer und bringen mehr mit." % bf._wer("spaeher")]


func _process(delta: float) -> void:
	if tor_t > 0.0 and node and not headless:  # Rückkehr: die Laternen am Tor blinken
		tor_t -= delta
		if randf() < delta * 6.0:
			main.chips(node.global_transform * Vector3([-1.7, 1.7][randi() % 2], 2.6, -0.3), Color(1.0, 0.8, 0.35), 4)


# ================================================================ Selbsttest + Kontrollbilder

func selbsttest() -> Array:
	var f := []
	var hw: Dictionary = main.prog.hw[0]
	hw.erase("exp")
	main.prog.hw[1].erase("exp")
	main.prog.hw[2].erase("exp")
	var log_alt := int(main.prog.get("ex_n", 0))
	main.hmarkt.traeger[0] = 1
	req_los(0)
	if not hw.has("exp") or main.hmarkt.traeger.has(0) or float(hw.exp.bis) <= Time.get_unix_time_from_system():
		f.append("los")
	main.prog.hw[1].exp = {"bis": 0.0}
	main.hmarkt.traeger[2] = 1
	req_los(2)  # dritter darf nicht
	if main.prog.hw[2].has("exp"):
		f.append("max")
	main.hmarkt.traeger.clear()
	main.prog.hw[1].erase("exp")
	# Helfer auf Erkundung kann man nicht aufheben (Helfer-Plan, Fehler 7)
	if main.workers.size() > 0 and main._player(1):
		main._player(1).position = main.workers[0].pos + Vector3(0.8, 0.5, 0)
		main.hmarkt.req_heben(0)
		if main.hmarkt.traeger.has(0):
			f.append("heben-unterwegs")
		main.hmarkt.traeger.clear()
	hw.erase("exp")
	# ganze Reise: hin, weg, zurück, abladen
	hw.exp = {"bis": Time.get_unix_time_from_system() + 3.0}
	main.prog.regal = {}
	var w := {"pos": _w(TOR_VORN + Vector3(0, 0, -4)), "yaw": 0.0, "state": 0, "t": 0.0}
	var war := []
	for _i in 3000:
		tick(0, w, hw, 0.1)
		if war.is_empty() or war[-1] != int(w.state):
			war.append(int(w.state))
		if int(w.state) == 42:
			hw.exp.bis = 0.0  # Zeit vorspulen
		if int(w.state) == 0:
			break
	if war != [40, 41, 42, 43, 44, 45, 0] or hw.has("exp") or main.regal.menge("samen") < 1 or int(main.prog.get("ex_n", 0)) != log_alt + 1 or main.prog.exlog.is_empty():
		f.append("reise %s samen %d" % [str(war), main.regal.menge("samen")])
	# Offline zurück: steht gleich am Waldrand und kommt heim
	hw.exp = {"bis": 1.0}
	var w2 := {"pos": main.SPAWN, "yaw": 0.0, "state": 0, "t": 0.0}
	tick(0, w2, hw, 0.1)
	if int(w2.state) != 43 or not hw.exp.has("fund"):
		f.append("offline %d" % int(w2.state))
	hw.erase("exp")
	# Funde: immer Samen, Späher bringt Schnipsel; 4 Schnipsel = Schatzkarte
	var sp := {"n": "S", "xp": 0.0, "beruf": "spaeher"}
	var fu := wuerfeln(sp)
	if int(fu.get("samen", 0)) < 1 or int(fu.get("schnipsel", 0)) < 1:
		f.append("fund %s" % str(fu))
	main.prog.regal = {"schnipsel": 5}
	var k0 := int(main.inv.get(1, {}).get("karte", 0))
	req_karte()
	if main.regal.menge("schnipsel") != 1 or int(main.inv.get(1, {}).get("karte", 0)) != k0 + 1:
		f.append("karte")
	main.nimm(1, "karte", 1)
	req_karte()  # zu wenig: nichts
	if main.regal.menge("schnipsel") != 1:
		f.append("karte-leer")
	return f


func posen(shot_posen: Array, setze: Callable) -> void:
	shot_posen.append(["expeditionstor", func():
		main.prog.exlog = [{"n": "Bodo", "text": "2 Dschungel-Samen, 1 Edelholz, 1 Karten-Schnipsel", "z": ERLEBT[0], "t": "14:05"}, {"n": "Kiki", "text": "1 Dschungel-Samen, 1 Bernstein", "z": ERLEBT[2], "t": "13:40"}]
		setze.call(5, "spaeher", 39, main._flat(ausguck.global_position), node.rotation.y + PI)
		await main.get_tree().create_timer(2.0).timeout
		main._pose(node.global_transform * Vector3(1.0, 0.5, -9.0), node.global_transform * Vector3(0, 1.8, 2.0), -0.06)])
	shot_posen.append(["erkundung_los", func():
		if main.prog.hw.size() > 2:
			main.prog.hw[2].exp = {"bis": Time.get_unix_time_from_system() + 600.0}
			main.workers[2].state = 41
			main.workers[2].pos = _w(Vector3(0, 0, 3.0))
		await main.get_tree().create_timer(0.3).timeout
		main._pose(node.global_transform * Vector3(-2.5, 0.5, -5.0), node.global_transform * Vector3(0, 1.0, 4.0), -0.1)])
	shot_posen.append(["erkundung_zurueck", func():
		if main.prog.hw.size() > 3:
			main.prog.hw[3].exp = {"bis": 0.0, "fund": {"samen": 2, "edelholz": 1}}
			main.workers[3].state = 43
			main.workers[3].pos = _w(Vector3(0, 0, 6.0))
		await main.get_tree().create_timer(0.4).timeout
		main._pose(node.global_transform * Vector3(1.5, 0.5, -4.0), node.global_transform * Vector3(0, 1.0, 4.0), -0.1)])
	shot_posen.append(["logbuch", func():
		main.prog.regal = {"schnipsel": 4, "samen": 3, "edelholz": 2, "kohle": 4}
		await main.get_tree().create_timer(0.8).timeout
		main._pose(node.global_transform * (LOG_POS + Vector3(0.3, 0.5, -3.2)), node.global_transform * (LOG_POS + Vector3(0, 1.5, 0)), -0.05)])
	shot_posen.append(["fundecke_regal", func():
		var rn: Node3D = main.regal.node
		main._pose(rn.global_transform * Vector3(1.6, 0.5, -4.0), rn.global_transform * Vector3(1.3, 1.2, 0), -0.05)])
