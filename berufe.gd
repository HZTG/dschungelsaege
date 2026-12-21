extends Node
## Update 120 Helfer-Berufe (C-Liste): jeder Helfer kann einen Beruf lernen. Man trägt ihn ([E] am Helfer) zur
## Berufs-Tafel neben dem Helfer-Markt, schaut eine Plakette an und drückt [E]. Man sieht den Beruf an Hut und
## Werkzeug auf dem Rücken, und jeder Beruf hat seinen eigenen Arbeitsort:
##   Fäller -> nur im Wald, Träger -> Stämme sammeln + Edelholz vom Regal zum Holzhof, Säger -> Werkplatz (helfer2.gd),
##   Pflanzer -> Baumschule (Samen -> Edel-Setzling -> Edelholz), Köhler-Gehilfe -> Kohlenmeiler (Holzkohle ins Regal),
##   Späher -> Ausguck am Expeditions-Tor (Erkundungen schneller und ergiebiger).
## Helfer bleiben Nebenbonus: das Helfer-Geld (main.helper_income) ändert sich durch Berufe nicht.
## Erkundung (Expeditions-Tor, Logbuch): erkundung.gd, hängt hier dran (berufe.erk).
## Daten: prog.hw[i].beruf, prog.bschule [6 x {t, e}], prog.meiler {p}, prog.bf_platz {ort: [x, z, ry]}.
## Zustände (workers[k].state): 20-24 Träger, 30-32 Pflanzer, 35-37 Köhler, 38-39 Späher, 40-45 Erkundung.

var main: Node
var erk: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/berufe.glb"
const ORDNUNG := ["faeller", "traeger", "saeger", "pflanzer", "koehler", "spaeher", ""]
const INFO := {
	"faeller": {"name": "Fäller", "ort": "im Wald", "text": "Fällt nur noch im Wald (oder am Arbeitsposten), nie am Werkplatz."},
	"traeger": {"name": "Träger", "ort": "Regal und Holzhof", "text": "Sammelt Stämme vom Boden und trägt Edelholz aus dem Rohstoff-Regal zum Holzhof: das gibt Geld."},
	"saeger": {"name": "Säger", "ort": "Werkplatz", "text": "Sägt immer am Werkplatz neben dem Helfer-Markt Bretter."},
	"pflanzer": {"name": "Pflanzer", "ort": "Baumschule", "text": "Pflegt die Baumschule. Mit Samen aus dem Regal wachsen Edel-Setzlinge, daraus wird Edelholz."},
	"koehler": {"name": "Köhler-Gehilfe", "ort": "Kohlenmeiler", "text": "Hält den Kohlenmeiler in Gang. Die Holzkohle landet im Rohstoff-Regal."},
	"spaeher": {"name": "Späher", "ort": "Ausguck am Expeditions-Tor", "text": "Sitzt auf dem Ausguck: Erkundungen dauern kürzer und bringen mehr mit. Auf Erkundung findet er Karten-Schnipsel."},
	"": {"name": "Ohne Beruf", "ort": "überall", "text": "Macht wieder alles ein bisschen: fällen, sägen, sammeln."},
}
const JOBS := ["traeger", "pflanzer", "koehler", "spaeher"]  # Berufe mit eigener Zustandsmaschine
const TAFEL_PLATZ := AABB(Vector3(-2.7, 0.1, -1.4), Vector3(5.4, 3.3, 2.0))
const BS_PLATZ := AABB(Vector3(-2.6, 0.05, -1.7), Vector3(5.2, 1.6, 3.4))
const MEILER_PLATZ := AABB(Vector3(-2.0, 0.05, -2.3), Vector3(5.6, 2.0, 4.0))
const SLOTS := [Vector3(-1.1, 0.38, -0.36), Vector3(0, 0.38, -0.36), Vector3(1.1, 0.38, -0.36), Vector3(-1.1, 0.38, 0.36), Vector3(0, 0.38, 0.36), Vector3(1.1, 0.38, 0.36)]
const WACHS := 180.0       # normaler Setzling (s)
const WACHS_EDEL := 420.0  # Edel-Setzling (s)
const MEILER_N := 12       # Schaufel-Runden bis der Meiler aufgeht
const MEILER_KOHLE := 2
const KORB := Vector3(2.0, 0, 0.9)
const HOLZSTOSS := Vector3(2.2, 0, -1.2)
const AUSGUCK_H := 3.0
const REICH := 5.5

var tafel: Node3D
var bschule: Node3D
var meiler: Node3D
var setzlinge: Array = []
var rauch: Array = []        # [mesh, mat, alter]
var rauch_t := 0.0
var platz_t := 0.0
var platziert := 0
var acc := 0.0
var belegt: Array = []       # Welt-AABBs der schon platzierten eigenen Orte


func beruf(hw: Dictionary) -> String:
	return str(hw.get("beruf", ""))


func name_von(b: String) -> String:
	return str(INFO.get(b, INFO[""]).name)


# ================================================================ Bauen + Platz (nichts darf ineinander stecken)

func bauen() -> void:
	tafel = _gruppe("BerufsTafel", [["Tafel", Vector3.ZERO]])
	var kopf := _schild(tafel, "BERUFE", Vector3(0, 2.48, -0.14), 40)
	kopf.modulate = Color(0.3, 0.16, 0.06)
	for i in ORDNUNG.size():
		var b: String = ORDNUNG[i]
		var x := -2.04 + i * 0.68
		_schild(tafel, name_von(b).replace("-", "-\n") if b == "koehler" else name_von(b), Vector3(x, 1.0, -0.15), 15)
		if b != "":
			var h := MeshInstance3D.new()
			h.mesh = main.glb_mesh(GLB, "Hut_" + b)
			h.position = Vector3(x, 1.86, -0.17)
			h.scale = Vector3.ONE * 0.55
			tafel.add_child(h)
			var r := MeshInstance3D.new()
			r.mesh = main.glb_mesh(GLB, "Ruecken_" + b)
			r.position = Vector3(x, 1.42, -0.12)
			r.rotation.y = PI  # Werkzeug zeigt nach vorn aus der Plakette
			r.scale = Vector3.ONE * 0.36
			tafel.add_child(r)
	_koerper(tafel, [[Vector3(-2.45, 1.5, 0), Vector3(0.25, 3.0, 0.25)], [Vector3(2.45, 1.5, 0), Vector3(0.25, 3.0, 0.25)], [Vector3(0, 1.75, 0), Vector3(4.8, 1.9, 0.14)]])
	bschule = _gruppe("Baumschule", [["Baumschule", Vector3.ZERO]])
	_koerper(bschule, [[Vector3(0, 0.22, 0), Vector3(3.5, 0.44, 1.6)], [Vector3(2.2, 0.4, -0.3), Vector3(0.66, 0.8, 0.66)]])
	setzlinge.clear()
	for s in SLOTS:
		var mi := MeshInstance3D.new()
		mi.position = s
		mi.visible = false
		bschule.add_child(mi)
		setzlinge.append(mi)
	meiler = _gruppe("Kohlenmeiler", [["Meiler", Vector3.ZERO], ["KohleKorb", KORB], ["Holzstoss", HOLZSTOSS]])
	_koerper(meiler, [[Vector3(0, 0.7, 0), Vector3(2.4, 1.4, 2.4)], [KORB + Vector3(0, 0.25, 0), Vector3(0.8, 0.5, 0.8)], [HOLZSTOSS + Vector3(0, 0.3, 0), Vector3(1.2, 0.6, 1.3)]])
	if not headless:
		for i in 6:
			var mi := MeshInstance3D.new()
			mi.mesh = main.glb_mesh(GLB, "Rauch")
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.78, 0.76, 0.74, 0.0)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi.material_override = m
			mi.visible = false
			meiler.add_child(mi)
			rauch.append([mi, m, 99.0])
	erk = preload("res://erkundung.gd").new()
	erk.name = "Erkundung"
	erk.main = main
	erk.bf = self
	add_child(erk)
	erk.bauen()
	_platz_alle()


func _gruppe(name: String, teile: Array) -> Node3D:
	var n := Node3D.new()
	n.name = name
	main.add_child(n)
	for t in teile:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB, t[0])
		mi.position = t[1]
		n.add_child(mi)
	return n


func _koerper(n: Node3D, boxen: Array) -> void:
	for p in boxen:
		var bd := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = p[1]
		cs.shape = bs
		cs.position = p[0]
		bd.add_child(cs)
		n.add_child(bd)


func _schild(n: Node3D, text: String, pos: Vector3, size: int) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.outline_size = 0
	l.modulate = Color(0.28, 0.15, 0.06)
	l.position = pos
	l.rotation.y = PI
	n.add_child(l)
	return l


func _platz_alle() -> void:
	belegt.clear()
	var hu: Node3D = main.station_nodes.get("huette")
	var mitte: Vector3 = hu.global_position if hu else main.SPAWN
	erk.platz()  # zuerst das Tor am Camp-Rand, dann die Orte um den Helfer-Markt
	belegt.append(erk.node.global_transform * erk.PLATZ)
	_platz(tafel, TAFEL_PLATZ, mitte, [7.0, 9.0, 11.5, 14.0, 17.0])
	_platz(bschule, BS_PLATZ, mitte, [10.0, 13.0, 16.0, 20.0, 24.0])
	main.lager_suche(meiler, MEILER_PLATZ, main.CENTER, [22.0, 25.0, 28.0, 31.0, 35.0, 39.0], belegt)  # Update 113: ins Holz-Viertel
	belegt.append(meiler.global_transform * MEILER_PLATZ)
	if multiplayer.is_server():  # Clients nehmen die Plätze vom Host
		var d := {}
		for n in [tafel, bschule, meiler, erk.node]:
			d[str(n.name)] = [n.global_position.x, n.global_position.z, n.rotation.y]
		main.prog.bf_platz = d


## Bewertung eines Platzes: fremde Modelle, Bäume und schon belegte eigene Orte
func wertung(n: Node3D, platz: AABB, alle: Array, baeume := true) -> float:
	var s: float = main.stationen._treffer(n, alle, platz).size() * 1000.0
	var welt: AABB = n.global_transform * platz
	for bx in belegt:
		if welt.intersects(bx):
			s += 1000.0
	for i in (main._trees_near(welt.get_center(), welt.size.length() * 0.5 + 2.0) if baeume else []):
		var tp: Vector3 = main.tree_pos(i)
		if welt.grow(main.tree_r(i) + 0.3).has_point(Vector3(tp.x, welt.position.y + 0.5, tp.z)):
			s += 1000.0
	if main.regal and main.regal.node and welt.intersects(main.regal.node.global_transform * main.regal.PLATZ):
		s += 1000.0
	return s


func _platz(n: Node3D, platz: AABB, mitte: Vector3, radien: Array) -> void:
	if main.lager_platz(n, platz):  # Update 132: fester Platz im Lagerplan
		belegt.append(n.global_transform * platz)
		return
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var best := 1e9
	var wahl := [n.global_position, n.rotation.y]
	var zum_camp: Vector3 = main._flat(main.CENTER - mitte).normalized()
	if zum_camp.length() < 0.5:
		zum_camp = Vector3(0, 0, 1)
	for r in radien:
		for i in 16:
			var a := (i / 2) * 0.4 * (1 if i % 2 == 0 else -1)
			var dir: Vector3 = zum_camp.rotated(Vector3.UP, a)
			var p: Vector3 = mitte + dir * float(r)
			p.y = 0.0
			if main._dist_c(p) > main.ZR[0] - 3.0:
				continue
			n.global_position = p
			n.rotation = Vector3(0, atan2(dir.x, dir.z), 0)  # Vorderseite (-Z) schaut zum Helfer-Markt
			var s := wertung(n, platz, alle) + float(r) * 0.1
			if s < best:
				best = s
				wahl = [p, n.rotation.y]
		if best < 1000.0:
			break
	n.global_position = wahl[0]
	n.rotation.y = wahl[1]
	belegt.append(n.global_transform * platz)


## Prüf-Hilfe (--u120check): was steckt in unseren Orten?
func pruef() -> Array:
	var out := []
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var helfer := func(z) -> bool:
		for v in main.worker_vis:
			if v.node == z or v.node.is_ancestor_of(z):
				return true
		return false
	for p in [[tafel, TAFEL_PLATZ], [bschule, BS_PLATZ], [meiler, MEILER_PLATZ], [erk.node, erk.PLATZ]]:
		for z in main.stationen._treffer(p[0], alle, p[1]):
			if not helfer.call(z):
				out.append([p[0].name, z])
		var welt: AABB = p[0].global_transform * p[1]
		for i in main._trees_near(welt.get_center(), welt.size.length() * 0.5 + 2.0):
			var tp: Vector3 = main.tree_pos(i)
			if welt.grow(main.tree_r(i)).has_point(Vector3(tp.x, welt.position.y + 0.5, tp.z)):
				out.append([p[0].name, "baum %d" % i])
	var nodes := [tafel, bschule, meiler, erk.node]
	for i in nodes.size():
		for j in range(i + 1, nodes.size()):
			var ni: Node3D = nodes[i]
			var nj: Node3D = nodes[j]
			if (ni.global_transform * [TAFEL_PLATZ, BS_PLATZ, MEILER_PLATZ, erk.PLATZ][i]).intersects(nj.global_transform * [TAFEL_PLATZ, BS_PLATZ, MEILER_PLATZ, erk.PLATZ][j]):
				out.append([ni.name, nj.name])
	return out


# ================================================================ Beruf lernen (Tafel, Host)

@rpc("any_peer", "call_local", "reliable")
func req_beruf(k: int, b: String) -> void:
	if not multiplayer.is_server() or not INFO.has(b):
		return
	var s: int = main._sender()
	var hw: Array = main.prog.get("hw", [])
	if k < 0 or k >= hw.size() or int(main.hmarkt.traeger.get(k, -1)) != s:
		return
	var h: Dictionary = hw[k]
	if b == "":
		h.erase("beruf")
	else:
		h.beruf = b
	if b != "faeller" and b != "":
		h.erase("post")  # eigener Arbeitsort statt Posten im Wald
	if str(h.task) == "sammeln":
		h.task = "faellen"
	main.hmarkt.traeger_sync.rpc(k, 0)
	if k < main.workers.size():
		var w: Dictionary = main.workers[k]
		w.pos = main._flat(tafel.global_transform * Vector3(0, 0, -1.8))
		w.state = 0
		w.t = 0.0
	main.sync_prog.rpc(main.prog)
	beruf_fx.rpc(k)
	if b == "":
		main._send_team(0, "%s hat keinen Beruf mehr und macht wieder ein bisschen von allem." % h.n)
	else:
		main._send_team(0, "%s ist jetzt %s! Arbeitsort: %s." % [h.n, name_von(b), INFO[b].ort])


@rpc("authority", "call_local", "reliable")
func beruf_fx(k: int) -> void:
	if headless or k >= main.worker_vis.size():
		return
	var n: Node3D = main.worker_vis[k].node
	main.play_sfx("pop", n.global_position, -4.0, 1.4)
	main.chips(n.global_position + Vector3(0, 1.6, 0), Color(1.0, 0.85, 0.4), 12)


# ================================================================ Arbeit (Host, aus main._workers_tick)

## true = dieser Helfer ist hier versorgt (main überspringt seine eigene Logik)
func tick(k: int, w: Dictionary, hw: Dictionary, delta: float) -> bool:
	if erk.tick(k, w, hw, delta):
		return true
	var b := beruf(hw)
	var st := int(w.state)
	if b == "saeger" or b == "faeller":
		if st == 0 and main.helfer2:  # helfer2 zählt w.zyk hoch: Säger immer, Fäller nie am Werkplatz (außer Nachtschicht)
			w.zyk = main.helfer2.JEDE_N - 1 if b == "saeger" else 0
		return false
	if not JOBS.has(b):
		if st >= 20 and st <= 39:
			w.state = 0
		return false
	if st == 4 or st == 5:
		return false
	if main._hw_wants_rest(hw):
		if st >= 20:
			w.state = 5
		return false
	if st != 0 and (st < 20 or st > 39):
		if b == "traeger" and (st == 3 or st == 6):
			return false  # sammelt gerade (main macht das)
		w.state = 0
		st = 0
	match b:
		"traeger":
			return _traeger(k, w, hw, delta, st)
		"pflanzer":
			_pflanzer(k, w, hw, delta, st)
		"koehler":
			_koehler(k, w, hw, delta, st)
		"spaeher":
			_spaeher(k, w, hw, delta, st)
	return true


func _regal_vorn() -> Vector3:
	return main._flat(main.regal.node.global_transform * Vector3(0, 0, -1.4))


func _hof_tor() -> Vector3:
	return main._flat(main.holzhof.node.global_transform * Vector3(0, 0, -4.8))


func _traeger(k: int, w: Dictionary, hw: Dictionary, delta: float, st: int) -> bool:
	var hat_hof: bool = main.regal and main.regal.node and main.holzhof and main.holzhof.node
	match st:
		0:
			if hat_hof and main.regal.menge("edelholz") > 0:
				w.state = 20
				return true
			var d: int = main._worker_find_drop(w.pos)
			if d >= 0:
				w.drop = d
				w.state = 6
				return false
			w.state = 24
			w.t = 0.0
		20:
			if not hat_hof or main._worker_walk(w, _regal_vorn(), delta):
				w.state = 21
				w.t = 0.0
		21:
			w.t += delta
			if w.t >= 1.0:
				var r: Dictionary = main.prog.get("regal", {})
				if int(r.get("edelholz", 0)) <= 0:
					w.state = 0
					return true
				r.edelholz = int(r.edelholz) - 1
				main.sync_prog.rpc(main.prog)
				w.state = 22
		22:
			if not hat_hof or main._worker_walk(w, _hof_tor(), delta):
				w.state = 23
				w.t = 0.0
		23:
			w.t += delta
			if w.t >= 0.8:
				var wert: float = main.item_value("edelholz") * main.money_mult()
				var got: float = main.holzhof.ankunft(1, 1, wert, "helfer", w.pos) if hat_hof else wert
				main.money += got
				main.post_fx.rpc(w.pos, got)
				main._hw_work(k, hw)
				w.state = 0
		24:  # wartet am Regal auf Arbeit
			if hat_hof and main._flat(w.pos).distance_to(_regal_vorn()) > 1.0:
				main._worker_walk(w, _regal_vorn() + Vector3(1.2, 0, 0), delta)
			w.t += delta
			if w.t >= 4.0:
				w.state = 0
	return true


## Pflanzer: reif -> ernten, leer -> pflanzen (mit Samen: Edel-Setzling), sonst gießen (wächst schneller)
func beet() -> Array:
	var b: Array = main.prog.get("bschule", [])
	while b.size() < SLOTS.size():
		b.append({})
	return b


func reif(e: Dictionary, jetzt: float) -> bool:
	return e.has("t") and jetzt - float(e.t) >= (WACHS_EDEL if bool(e.get("e", false)) else WACHS)


func _slot_wahl(k: int) -> int:
	var b := beet()
	var jetzt := Time.get_unix_time_from_system()
	var besetzt := {}
	for j in main.workers.size():
		if j != k and int(main.workers[j].state) in [30, 31]:
			besetzt[int(main.workers[j].get("slot", -1))] = true
	for wunsch in ["reif", "leer", "wachsend"]:
		var opts := []
		for i in b.size():
			if besetzt.has(i):
				continue
			var e: Dictionary = b[i]
			if (wunsch == "reif" and reif(e, jetzt)) or (wunsch == "leer" and not e.has("t")) or (wunsch == "wachsend" and e.has("t") and not reif(e, jetzt)):
				opts.append(i)
		if not opts.is_empty():
			return opts[randi() % opts.size()]
	return -1


func _slot_stand(s: int) -> Vector3:
	var sp: Vector3 = SLOTS[s]
	return main._flat(bschule.global_transform * Vector3(sp.x, 0, signf(sp.z) * 1.15))


func _pflanzer(k: int, w: Dictionary, hw: Dictionary, delta: float, st: int) -> void:
	if (st == 30 or st == 31) and (int(w.get("slot", -1)) < 0 or int(w.slot) >= SLOTS.size()):
		st = 0
	match st:
		0:
			var s := _slot_wahl(k)
			if s < 0:
				w.state = 32
				w.t = 0.0
				return
			w.slot = s
			w.state = 30
		30:
			if main._worker_walk(w, _slot_stand(int(w.slot)), delta):
				w.state = 31
				w.t = 0.0
		31:
			var ziel: Vector3 = bschule.global_transform * SLOTS[int(w.slot)] - main._flat(w.pos)
			w.yaw = atan2(-ziel.x, -ziel.z)
			w.t += delta * main.hw_speed(hw)
			if w.t >= 3.5:
				pflanz_arbeit(int(w.slot), str(hw.n))
				main._hw_work(k, hw)
				w.state = 32
				w.t = 0.0
		32:
			w.t += delta
			if w.t >= 2.0:
				w.state = 0


## Host: eine Arbeit am Beet-Platz s. Gibt zurück, was passiert ist (für den Selbsttest).
func pflanz_arbeit(s: int, wer: String) -> String:
	var b := beet()
	var e: Dictionary = b[s]
	var jetzt := Time.get_unix_time_from_system()
	var was := ""
	if reif(e, jetzt):
		if bool(e.get("e", false)):
			var r: Dictionary = main.prog.get("regal", {})
			r.edelholz = int(r.get("edelholz", 0)) + 1
			main.prog.regal = r
			main._send_team(0, "%s hat einen Edel-Setzling geerntet: 1 Edelholz liegt im Rohstoff-Regal." % wer)
			was = "edel"
		else:
			was = "verpflanzt"  # ab in den Wald
		b[s] = {}
	elif not e.has("t"):
		var edel: bool = int(main.prog.get("regal", {}).get("samen", 0)) > 0
		if edel:
			main.prog.regal.samen = int(main.prog.regal.samen) - 1
		b[s] = {"t": jetzt, "e": edel}
		was = "edel-gepflanzt" if edel else "gepflanzt"
	else:
		e.t = float(e.t) - 20.0  # gießen: wächst schneller
		was = "gegossen"
	main.prog.bschule = b
	main.sync_prog.rpc(main.prog)
	return was


func _koehler(k: int, w: Dictionary, hw: Dictionary, delta: float, st: int) -> void:
	match st:
		0:
			w.state = 35
		35:  # Holz holen
			if main._worker_walk(w, main._flat(meiler.global_transform * (HOLZSTOSS + Vector3(-0.9, 0, 0))), delta):
				w.state = 36
		36:  # Scheit zum Meiler tragen
			if main._worker_walk(w, main._flat(meiler.global_transform * Vector3(0, 0, -1.9)), delta):
				w.state = 37
				w.t = 0.0
		37:  # nachlegen und abdecken
			var zu: Vector3 = meiler.global_position - main._flat(w.pos)
			w.yaw = atan2(-zu.x, -zu.z)
			w.t += delta * main.hw_speed(hw)
			if w.t >= 6.0:
				meiler_runde(str(hw.n))
				main._hw_work(k, hw)
				w.state = 0


## Host: eine Schaufel-Runde; nach MEILER_N Runden geht der Meiler auf -> Holzkohle ins Regal
func meiler_runde(wer: String) -> bool:
	var m: Dictionary = main.prog.get("meiler", {})
	m.p = int(m.get("p", 0)) + 1
	var fertig := int(m.p) >= MEILER_N
	if fertig:
		m.p = 0
		var r: Dictionary = main.prog.get("regal", {})
		r.kohle = int(r.get("kohle", 0)) + MEILER_KOHLE
		main.prog.regal = r
		main._send_team(0, "Der Kohlenmeiler ist durch: %s hat %d Holzkohle ins Rohstoff-Regal gebracht." % [wer, MEILER_KOHLE])
		meiler_fx.rpc()
	main.prog.meiler = m
	if fertig:
		main.sync_prog.rpc(main.prog)
	else:
		main.role_sync_acc = maxf(main.role_sync_acc, 0.01)  # gesammelt abgleichen (wie _hw_work)
	return fertig


@rpc("authority", "call_local", "reliable")
func meiler_fx() -> void:
	if headless or meiler == null:
		return
	main.play_sfx("pop", meiler.global_position, -4.0, 0.7)
	main.chips(meiler.global_position + Vector3(0, 1.4, 0), Color(0.15, 0.15, 0.15), 16)


func _spaeher(k: int, w: Dictionary, hw: Dictionary, delta: float, st: int) -> void:
	var au: Node3D = erk.ausguck
	match st:
		0:
			w.state = 38
		38:
			if main._worker_walk(w, main._flat(au.global_transform * Vector3(0, 0, -1.9)), delta):
				w.state = 39
				w.t = 0.0
				w.pos = main._flat(au.global_position)
		39:  # oben: dreht sich langsam und schaut in den Dschungel
			w.pos = main._flat(au.global_position)
			w.yaw = float(w.yaw) + delta * 0.25
			w.t += delta
			if w.t >= 40.0:
				w.t = 0.0
				main._hw_work(k, hw)


## Sitzt gerade ein Späher oben auf dem Ausguck? (Erkundungen schneller + ergiebiger)
func spaeher_oben() -> bool:
	for w in main.workers:
		if int(w.state) == 39:
			return true
	return false


# ================================================================ Bild (alle, aus main._workers_visual)

func visual(vi: int, v: Dictionary, n: Node3D, delta: float) -> void:
	var hw: Array = main.prog.get("hw", [])
	var b: String = beruf(hw[vi]) if vi < hw.size() else ""
	if str(v.get("beruf_g", "-")) != b:
		_ausruesten(v, n, b)
	var st := int(v.state)
	if int(v.get("st_bf", -1)) != st:
		v.st_bf = st
		v.bt = 0.0
	v.bt = float(v.get("bt", 0.0)) + delta
	var edel: MeshInstance3D = v.get("edel")
	if edel:
		edel.visible = st == 22
	erk.visual(vi, v, n, delta, st)
	if st < 20 or st > 39:
		return
	var arm: Node3D = v.arm
	match st:
		20, 22, 24, 30, 32, 35, 36, 38:
			var geht: bool = st != 24 and st != 32
			n.position.y = absf(sin(v.t)) * (0.12 if geht else 0.02)
			if arm:
				arm.rotation.x = (-1.2 if st == 36 or st == 22 else sin(v.t) * 0.4)
			if st == 36:
				v.log.visible = true
				v.log.position = Vector3(0, 1.05, -0.4)
			if st == 22 and edel == null:
				edel = MeshInstance3D.new()
				edel.mesh = main.log_mesh
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(0.62, 0.2, 0.14)
				edel.material_override = m
				edel.rotation = Vector3(0, 0, PI / 2)
				edel.scale = Vector3(0.7, 0.6, 0.7)
				edel.position = Vector3(0, 1.05, -0.4)
				n.add_child(edel)
				v.edel = edel
		21, 23:
			n.position.y = -0.08
			if arm:
				arm.rotation.x = 0.5
		31:  # kniet am Beet, gräbt und gießt
			n.position.y = -0.14
			if arm:
				arm.rotation.x = 0.3 + absf(sin(v.t * 0.8)) * 0.9
			if not headless and randf() < delta * 2.0 and _nah(n, 20.0):
				main.chips(n.global_position + n.global_transform.basis * Vector3(0, 0.3, -0.7), Color(0.35, 0.22, 0.12), 3)
		37:  # Schaufel schwingt
			n.position.y = 0.0
			if arm:
				arm.rotation.x = -0.6 + sin(v.t * 0.9) * 0.9
			if not headless and randf() < delta * 1.5 and _nah(n, 20.0):
				main.chips(n.global_position + n.global_transform.basis * Vector3(0, 0.5, -0.9), Color(0.2, 0.18, 0.16), 3)
		39:  # klettert die Leiter hoch, dann oben mit Fernrohr
			n.position.y = AUSGUCK_H * clampf(float(v.bt) / 1.6, 0.0, 1.0)
			if arm:
				arm.rotation.x = -1.5 + sin(v.t * 0.2) * 0.1


func _nah(n: Node3D, r: float) -> bool:
	return main.local_player != null and main.local_player.global_position.distance_to(n.global_position) < r


## Körper-Maße der Helfer-Art: [AABB, Radius] (Kleidung wird danach skaliert)
func koerper(n: Node3D) -> Array:
	for c in n.get_children():
		if c is MeshInstance3D and c.name != "arm" and c.name != "karre" and c.name != "gesicht" and c.mesh != main.log_mesh:
			var bb: AABB = c.get_aabb()
			return [bb, minf(bb.size.x, bb.size.z) * 0.5 * 1.08]
	return []


## Hut auf den Kopf, Werkzeug auf den Rücken (Größe nach dem Körper der Helfer-Art)
func _ausruesten(v: Dictionary, n: Node3D, b: String) -> void:
	v.beruf_g = b
	var alt := n.get_node_or_null("BerufGear")
	if alt:
		alt.free()
	var kp := koerper(n)
	if b == "" or headless or kp.is_empty():
		return
	var bb: AABB = kp[0]
	var rad: float = kp[1]
	var sk := rad / 0.5
	var g := Node3D.new()
	g.name = "BerufGear"
	n.add_child(g)
	var c := bb.get_center()
	var hut := MeshInstance3D.new()
	hut.mesh = main.glb_mesh(GLB, "Hut_" + b)
	hut.position = Vector3(c.x, bb.end.y - 0.06 * sk, c.z)
	hut.scale = Vector3.ONE * sk * 0.75
	g.add_child(hut)
	var r := MeshInstance3D.new()
	r.name = "ruecken"
	r.mesh = main.glb_mesh(GLB, "Ruecken_" + b)
	r.position = Vector3(c.x, bb.position.y + bb.size.y * 0.42, c.z + rad * 0.95)
	r.scale = Vector3.ONE * sk * 0.8
	g.add_child(r)


# ================================================================ Takt: Beet, Rauch, Karten, Plätze

func _process(delta: float) -> void:
	if main == null or not main.in_game or tafel == null:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 0.5) or (platziert == 1 and platz_t > 9.0):  # nach allen anderen Orten
		platziert += 1
		_platz_alle()
	_rauch(delta)
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		_beet_zeigen()
		if not multiplayer.is_server():
			var pl = main.prog.get("bf_platz")
			if typeof(pl) == TYPE_DICTIONARY:
				for n in [tafel, bschule, meiler, erk.node]:
					var p = pl.get(str(n.name))
					if typeof(p) == TYPE_ARRAY and p.size() == 3:
						n.global_position = Vector3(float(p[0]), 0.0, float(p[1]))
						n.rotation.y = float(p[2])
	if not headless and main.overlay_kind == "" and main.stationen:
		_karte()


func _beet_zeigen() -> void:
	var b := beet()
	var jetzt := Time.get_unix_time_from_system()
	for i in setzlinge.size():
		var mi: MeshInstance3D = setzlinge[i]
		var e: Dictionary = b[i]
		mi.visible = e.has("t")
		if not mi.visible:
			continue
		var ed := bool(e.get("e", false))
		mi.mesh = main.glb_mesh(GLB, "EdelSetzling" if ed else "Setzling")
		var f := clampf((jetzt - float(e.t)) / (WACHS_EDEL if ed else WACHS), 0.0, 1.0)
		mi.scale = Vector3.ONE * lerpf(0.25, 1.15, f)


func _rauch(delta: float) -> void:
	if rauch.is_empty() or meiler == null:
		return
	var an := int(main.prog.get("meiler", {}).get("p", 0)) > 0 and _nah(meiler, 80.0)
	rauch_t -= delta
	if an and rauch_t <= 0.0:
		rauch_t = 0.7
		for r in rauch:
			if float(r[2]) >= 3.5:
				r[2] = 0.0
				(r[0] as Node3D).visible = true
				break
	for r in rauch:
		if float(r[2]) >= 3.5:
			continue
		r[2] = float(r[2]) + delta
		var a: float = float(r[2]) / 3.5
		var mi: MeshInstance3D = r[0]
		mi.position = Vector3(sin(a * 4.0) * 0.3, 1.5 + a * 3.0, a * 0.6)
		mi.scale = Vector3.ONE * (0.6 + a * 1.6)
		(r[1] as StandardMaterial3D).albedo_color.a = 0.55 * (1.0 - a)
		if a >= 1.0:
			mi.visible = false


func _schaut(pos: Vector3, reich: float, dot: float) -> bool:
	return main.helfer2 != null and main.helfer2._schaut(pos, reich, dot)


## Welche Plakette schaue ich an? (-1 = keine)
func plakette() -> int:
	var lp = main.local_player
	if lp == null or lp.cam == null or tafel == null or main.build_mode:
		return -1
	if main._flat(lp.global_position).distance_to(main._flat(tafel.global_position)) > REICH:
		return -1
	var best := -1
	var bd := 0.985
	var co: Vector3 = lp.cam.global_position
	var fw: Vector3 = -lp.cam.global_transform.basis.z
	for i in ORDNUNG.size():
		var p: Vector3 = tafel.global_transform * Vector3(-2.04 + i * 0.68, 1.55, -0.1)
		var d := fw.dot((p - co).normalized())
		if d > bd:
			bd = d
			best = i
	return best


func target(pos: Vector3) -> Array:
	var i := plakette() if main.hmarkt.trage_ich() else -1  # ohne getragenen Helfer nur die Karte (Helfer davor bleiben greifbar)
	if i >= 0:
		return ["beruf", "tafel", i]
	return erk.target(pos)


func prompt(t: Array) -> String:
	if t[1] != "tafel":
		return erk.prompt(t)
	var k: int = main.hmarkt._mein_helfer()
	var hw: Array = main.prog.get("hw", [])
	if k < 0 or k >= hw.size():
		return ""
	var b: String = ORDNUNG[int(t[2])]
	if beruf(hw[k]) == b:
		return "%s ist schon %s" % [hw[k].n, name_von(b)]
	return "[E] %s lernt: %s" % [hw[k].n, name_von(b)] if b != "" else "[E] %s: Beruf ablegen" % hw[k].n


func use(t: Array) -> void:
	if t[1] != "tafel":
		erk.use(t)
		return
	var k: int = main.hmarkt._mein_helfer()
	if k < 0:
		main.play_sfx("klack", null, -10.0, 0.7)
		return
	req_beruf.rpc_id(1, k, ORDNUNG[int(t[2])])


func _wer(b: String) -> String:
	var n := []
	for h in main.prog.get("hw", []):
		if beruf(h) == b:
			n.append(str(h.n))
	return ", ".join(n) if not n.is_empty() else "noch niemand"


func _karte() -> void:
	var st = main.stationen
	var i := plakette()
	if i >= 0:
		var b: String = ORDNUNG[i]
		var s := "[b]%s[/b]  (Arbeitsort: %s)\n%s\nHat diesen Beruf: [b]%s[/b]" % [name_von(b), INFO[b].ort, INFO[b].text, _wer(b)]
		if main.hmarkt._mein_helfer() < 0:
			s += "\n[color=#6b4a1e]Trag einen Helfer her ([E] am Helfer) und drück hier [E].[/color]"
		st.fremd = [tafel.global_transform * Vector3(-2.04 + i * 0.68, 2.2, -0.4), main.icon_tex("st_huette"), s]
		return
	var jetzt := Time.get_unix_time_from_system()
	if _schaut(bschule.global_position + Vector3(0, 0.5, 0), 6.0, 0.9):
		var nw := 0
		var ne := 0
		var nr := 0
		for e in beet():
			if e.has("t"):
				nw += 1
				ne += 1 if bool(e.get("e", false)) else 0
				nr += 1 if reif(e, jetzt) else 0
		st.fremd = [bschule.global_position + Vector3(0, 1.6, 0), main.icon_tex("item_samen"), "[b]Baumschule[/b]  (Pflanzer: %s)\n%d Setzlinge wachsen, davon %d Edel-Setzlinge, %d reif.\nSamen im Rohstoff-Regal: [b]%d[/b]\n[color=#6b4a1e]Samen bringen Helfer von der Erkundung mit.[/color]" % [_wer("pflanzer"), nw, ne, nr, main.regal.menge("samen") if main.regal else 0]]
		return
	if _schaut(meiler.global_position + Vector3(0, 0.8, 0), 6.5, 0.9):
		st.fremd = [meiler.global_position + Vector3(0, 2.4, 0), main.icon_tex("item_kohle"), "[b]Kohlenmeiler[/b]  (Köhler: %s)\nGlut: %d / %d Runden, dann %d Holzkohle ins Rohstoff-Regal." % [_wer("koehler"), int(main.prog.get("meiler", {}).get("p", 0)), MEILER_N, MEILER_KOHLE]]
		return
	erk.karte()


# ================================================================ Selbsttest (Host, aus main._selftest)

func selbsttest() -> Array:
	var f := []
	if tafel == null or bschule == null or meiler == null or erk.node == null:
		return ["orte"]
	for nm in ["Tafel", "Hut_faeller", "Ruecken_spaeher", "Baumschule", "EdelSetzling", "Meiler", "Ausguck", "Tor", "Steg", "Logbuch", "Buendel", "Rucksack", "FundEcke"]:
		if not main._glb_cache.get(GLB, {}).has(nm):
			f.append("modell %s" % nm)
	var hw_alt: Array = main.prog.hw.duplicate(true)
	var regal_alt: Dictionary = main.prog.get("regal", {}).duplicate(true)
	var geld_alt: float = main.money
	main._hw_ensure(3)
	# Beruf an der Tafel: nur der getragene Helfer, Posten fällt weg
	main.prog.hw[0].post = [1.0, 2.0]
	main.hmarkt.traeger[0] = 1
	req_beruf(0, "pflanzer")
	if beruf(main.prog.hw[0]) != "pflanzer" or main.prog.hw[0].has("post") or main.hmarkt.traeger.has(0):
		f.append("lernen %s" % beruf(main.prog.hw[0]))
	req_beruf(1, "koehler")  # nicht getragen: darf nicht
	if beruf(main.prog.hw[1]) != "":
		f.append("lernen-ohne-tragen")
	# Helfer-Geld bleibt gleich (Berufe sind Nebenbonus)
	var inc0: float = main.helper_income()
	main.prog.hw[1].beruf = "koehler"
	main.prog.hw[2].beruf = "spaeher"
	if absf(main.helper_income() - inc0) > 0.0001:
		f.append("geld %s %s" % [main.fmt(inc0), main.fmt(main.helper_income())])
	# Baumschule: ohne Samen normaler Setzling, mit Samen Edel-Setzling -> Edelholz
	main.prog.regal = {"samen": 1}
	main.prog.bschule = []
	var a := pflanz_arbeit(0, "T")
	var b := pflanz_arbeit(1, "T")
	if a != "edel-gepflanzt" or b != "gepflanzt" or main.regal.menge("samen") != 0:
		f.append("pflanzen %s %s" % [a, b])
	main.prog.bschule[0].t = Time.get_unix_time_from_system() - WACHS_EDEL - 1.0
	if pflanz_arbeit(0, "T") != "edel" or main.regal.menge("edelholz") != 1 or not beet()[0].is_empty():
		f.append("ernten")
	if pflanz_arbeit(1, "T") != "gegossen":
		f.append("giessen")
	# Pflanzer-Zustände einmal durch
	var w := {"pos": _slot_stand(2) + Vector3(0, 0, 0.1), "yaw": 0.0, "state": 0, "t": 0.0}
	var hh := {"n": "P", "xp": 0.0, "mood": 100.0, "task": "faellen", "tr": "flink", "k": 0, "beruf": "pflanzer"}
	var dt_alt: float = main.day_time
	main.day_time = 0.5
	var war := []
	for _i in 300:
		tick(0, w, hh, 0.1)
		if war.is_empty() or war[-1] != int(w.state):
			war.append(int(w.state))
		if war.size() > 1 and int(w.state) == 0:
			break
	if war.slice(0, 4) != [30, 31, 32, 0] or float(hh.xp) < 1.0:
		f.append("pflanzer %s" % str(war))
	# Köhler: Meiler geht nach MEILER_N Runden auf
	main.prog.meiler = {}
	for _i in MEILER_N - 1:
		meiler_runde("T")
	if int(main.prog.meiler.p) != MEILER_N - 1 or not meiler_runde("T") or main.regal.menge("kohle") != MEILER_KOHLE:
		f.append("meiler")
	# Träger: holt Edelholz aus dem Regal und verkauft es im Holzhof
	main.prog.regal.edelholz = 1
	var wt := {"pos": _regal_vorn(), "yaw": 0.0, "state": 0, "t": 0.0}
	var ht := {"n": "T", "xp": 0.0, "mood": 100.0, "task": "faellen", "tr": "flink", "k": 0, "beruf": "traeger"}
	var m0: float = main.money
	for _i in 2000:
		tick(0, wt, ht, 0.1)
		if float(ht.xp) >= 1.0:
			break
	if main.regal.menge("edelholz") != 0 or main.money <= m0:
		f.append("traeger %d %s" % [int(wt.state), main.fmt(main.money - m0)])
	# Späher steigt auf den Ausguck
	var ws := {"pos": main._flat(erk.ausguck.global_position) + Vector3(0, 0, 3), "yaw": 0.0, "state": 0, "t": 0.0}
	var hs := {"n": "S", "xp": 0.0, "mood": 100.0, "task": "faellen", "tr": "flink", "k": 0, "beruf": "spaeher"}
	for _i in 300:
		tick(0, ws, hs, 0.1)
		if int(ws.state) == 39:
			break
	if int(ws.state) != 39:
		f.append("spaeher %d" % int(ws.state))
	# Nachts ruhen Berufe wie alle (außer Nachtschicht)
	main.day_time = 0.9
	tick(0, ws, hs, 0.1)
	if int(ws.state) != 5:
		f.append("nachtruhe %d" % int(ws.state))
	main.day_time = dt_alt
	f.append_array(erk.selbsttest())
	main.prog.hw = hw_alt
	main.prog.regal = regal_alt
	main.prog.erase("bschule")
	main.prog.erase("meiler")
	main.hmarkt.traeger.clear()
	main.money = geld_alt
	return f


# ================================================================ Kontrollbilder (--u120) + Prüfung (--u120check)

func posen(shot_posen: Array) -> void:
	var setze := func(k: int, b: String, st: int, pos: Vector3, yaw := 0.0):
		if k >= main.workers.size():
			return
		main.prog.hw[k].beruf = b
		main.workers[k].state = st
		main.workers[k].pos = pos
		main.workers[k].yaw = yaw
		main.workers[k].t = 0.0
	shot_posen.append(["berufstafel", func():
		main.day_time = 0.5
		main.prog.crew_v = 1  # Crew aus prog.hw (sonst gibt es im frischen Spielstand keine Helfer)
		main._hw_ensure(6)
		for k in 6:
			main.prog.hw[k].k = k
		await main.get_tree().create_timer(1.0).timeout
		for k in 6:
			setze.call(k, ORDNUNG[k], 24, main._flat(tafel.global_transform * Vector3(-2.0 + k * 0.8, 0, -2.2)), tafel.rotation.y + PI)
		await main.get_tree().create_timer(0.8).timeout
		main._pose(tafel.global_transform * Vector3(0, 0.5, -6.5), tafel.global_transform * Vector3(0, 1.4, 0), -0.08)])
	shot_posen.append(["baumschule", func():
		var b := []
		var jetzt := Time.get_unix_time_from_system()
		for i in 6:
			b.append({"t": jetzt - [500.0, 200.0, 90.0, 400.0, 30.0, 300.0][i], "e": i % 2 == 0})
		main.prog.bschule = b
		setze.call(0, "pflanzer", 31, _slot_stand(1), bschule.rotation.y)
		if not main.workers.is_empty():
			main.workers[0].slot = 1
		await main.get_tree().create_timer(1.0).timeout
		main._pose(bschule.global_transform * Vector3(2.5, 0.5, -5.0), bschule.global_position + Vector3(0, 0.5, 0), -0.15)])
	shot_posen.append(["kohlenmeiler", func():
		main.prog.meiler = {"p": 5}
		setze.call(1, "koehler", 37, main._flat(meiler.global_transform * Vector3(0, 0, -1.9)), meiler.rotation.y)
		await main.get_tree().create_timer(2.0).timeout
		main._pose(meiler.global_transform * Vector3(1.5, 0.5, -6.0), meiler.global_position + Vector3(0, 1.0, 0), -0.08)])
	erk.posen(shot_posen, setze)


func check() -> void:
	await main.get_tree().create_timer(12.0).timeout
	for z in pruef():
		print("U120CHECK ", z[0], " <- ", z[1].get_path() if z[1] is Node else str(z[1]), " ", z[1].global_position if z[1] is Node3D else "", " ", z[1].get_child(0).shape if z[1] is StaticBody3D and z[1].get_child_count() > 0 else "", " ", (z[1].get_child(0).shape as BoxShape3D).size if z[1] is StaticBody3D and z[1].get_child_count() > 0 and z[1].get_child(0).shape is BoxShape3D else "")
	print("U120CHECK tafel ", tafel.global_position, " schule ", bschule.global_position, " meiler ", meiler.global_position, " tor ", erk.node.global_position, " markt ", main.station_nodes.huette.global_position)
	print("U120CHECK done")
