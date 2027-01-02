extends Node
## Runde 204 Beruf "Fahrer": trägt man einen Helfer zum Holzlaster, fährt er damit in den Wald, lädt am Ladeplatz Stamm für Stamm auf,
## fährt rückwärts vor den Holzhof, lädt ab und parkt wieder. Der Weg liegt fest (fahrer_weg.gd). Am Ladeplatz sammeln die Waldleute
## für jede Fahrt ein paar Stämme, dazu kommt, was Fäller in der Nähe dorthin tragen.
## Spieler haben Vorrang: wer sich ans Steuer setzt, fährt, der Helfer rutscht zur Seite. Steigt der Spieler aus, bringt der Helfer den Laster auf
## derselben Spur rückwärts zurück und macht weiter. Steht jemand im Weg, hupt er und wartet. Nachts und müde fährt er nicht mehr los.
## Der Host rechnet, laster.gd schickt die Stelle an alle. Daten: main.prog.fahrer {ph, s, bruch, wald [[Zone, Wert], ...]}
## Zustände der Helfer (workers[k].state): 50 läuft zum Laster, 51 sitzt darin, 52 trägt einen Stamm, 53 holt den nächsten.

const WEG := preload("res://fahrer_weg.gd")
const PARKT := 0
const HIN := 1
const LADEN := 2
const HEIM := 3
const ABLADEN := 4
const PARKEN := 5
const BRUCH := 5             # so viele Stämme legen die Waldleute je Fahrt bereit
const HEIM_WERT := 0.18      # wie main.POST_EFF: Helfer bringen viel weniger als ein Spieler
const RUHE := 25.0           # Pause am Parkplatz
const FAHRT := 200.0         # Sekunden, die eine ganze Runde höchstens dauert: so früh vor dem Abend fährt er nicht mehr los
const WALD_MAX := 60
const NIE_WEG := 70.0        # weiter weg von allen Spielern sieht niemand, wie er die Spur zurückfährt
const STAND := Vector3(-2.4, 0, -2.4)  # hier wartet er am Parkplatz

var main: Node
var headless := DisplayServer.get_name() == "headless"
var stand: Node3D            # Parkplatz (helfersitze.gd steckt den Pflock daneben)
var platz: Node3D            # Ladeplatz im Wald
var holz: MultiMeshInstance3D
var tempo := 0.0
var t := 0.0
var warnt := 0.0             # Hupe
var klemmt := 0.0            # so lange steht schon etwas im Weg
var frei_t := 0.0
var frei := true
var gegruesst := {}          # Spieler -> wann zuletzt
var zeigt := [-1, -1]        # [Phase, Stämme am Ladeplatz] wie zuletzt an alle geschickt
var saison := -1
var ph := PARKT              # alle: was gerade passiert
var am_platz := 0            # alle: Stämme am Ladeplatz


func d() -> Dictionary:
	return main.prog.get_or_add("fahrer", {"ph": PARKT, "s": 0.0, "bruch": BRUCH, "wald": []})


func bauen() -> void:
	WEG.bereit(main)
	stand = Node3D.new()
	stand.name = "LasterPlatz"
	main.add_child(stand)
	stand.position = main.LP.ort("Laster")
	stand.rotation.y = main.LP.dreh("Laster")


## Nummer des Helfers mit dem Beruf Fahrer, -1 = keiner
func nummer() -> int:
	var hw: Array = main.prog.get("hw", [])
	for k in hw.size():
		if main.berufe.beruf(hw[k]) == "fahrer" and str(hw[k].get("task", "")) != "pause":
			return k
	return -1


func wer() -> String:
	var k := nummer()
	return str(main.prog.hw[k].n) if k >= 0 else "der Fahrer"


## Mitten in der Runde: dann hört er auf niemanden, bis der Laster wieder parkt
func unterwegs(k: int) -> bool:
	return k == nummer() and (int(d().ph) != PARKT or main.laster.helfer >= 0) and k < main.workers.size() and int(main.workers[k].state) != 8


func karte() -> String:
	if nummer() < 0:
		return main.tr("\nTrag einen Helfer hierher, dann fährt er für euch.")
	return "\n[color=#6b4a1e]%s: [b]%s[/b][/color]" % [wer(), main.tr(["wartet am Laster", "fährt in den Wald", "lädt am Ladeplatz auf", "fährt zum Holzhof", "lädt am Holzhof ab", "parkt gleich wieder"][ph])]


# ---------------------------------------------------------------- Holz am Ladeplatz (Host)

## Ein Fäller ist mit einem Stamm da, wo er hinwollte. true = am Ladeplatz abgelegt, der Laster bringt ihn heim
func annehmen(w: Dictionary) -> bool:
	if nummer() < 0 or main._flat(w.goal).distance_to(WEG.mitte) > 1.0 or d().wald.size() >= WALD_MAX:
		return false
	d().wald.append([int(w.get("lz", 1)), float(w.val)])
	return true


## Für main._hw_delivery: Ist der Ladeplatz näher als p?
func naeher(von: Vector3, p: Vector3) -> Vector3:
	return WEG.mitte if nummer() >= 0 and main._flat(von).distance_to(WEG.mitte) < main._flat(von).distance_to(p) and d().wald.size() < WALD_MAX else p


func wartet() -> int:
	return int(d().bruch) + d().wald.size()


## Geld für einen Stamm vom Helfer-Laster, wie bei jedem Fäller
func geld(wert: float) -> float:
	return wert * main.mill_mult() * main.money_mult()


# ---------------------------------------------------------------- Arbeit (Host, aus berufe.tick)

## true = der Fahrer ist versorgt
func tick(k: int, w: Dictionary, hw: Dictionary, delta: float) -> bool:
	var L = main.laster
	if main.berufe.beruf(hw) != "fahrer":
		if L.helfer == k:
			_raus(w)
		elif int(w.state) >= 50:
			w.state = 0
		return false
	if L.node == null or main.unlocked_zone < 2 or not main.baustellen.steht("holzhof"):
		return false
	var phase := int(d().ph)
	if phase == PARKT and L.fahrer == 0 and L.spur.is_empty() and main._hw_wants_rest(hw):  # müde oder Nacht: erst parken, dann ans Feuer
		if L.helfer == k:
			_raus(w)
		if int(w.state) < 4 or int(w.state) >= 50:
			w.state = 5
		return false
	if int(w.state) in [4, 5]:
		return false
	if int(w.state) < 50:
		w.state = 50
	if L.helfer == k:
		w.pos = main._flat(L.node.global_transform * L.helfer_sitz())
		w.yaw = L.node.rotation.y
	if L.fahrer != 0 or L.helfer == L.RONNY:  # ein Spieler fährt (oder der Waschbär): wer drinsitzt, bleibt sitzen, sonst wartet er am Parkplatz
		tempo = 0.0
		t = 0.0
		if L.helfer != k:
			main._worker_walk(w, stand.global_transform * STAND, delta)
		return true
	t += delta
	if L.helfer != k:
		_zu_fuss(k, w, phase, delta)
		return true
	w.state = 51
	if not L.spur.is_empty():
		if t > 3.0:  # kurz warten, vielleicht steigt gleich wieder jemand ein
			_zurueck(delta)
		return true
	match phase:
		HIN:
			if _rollen(WEG.laden, delta):
				_raus(w)
				_phase(LADEN)
				w.state = 53
		LADEN:
			_phase(HEIM)
		HEIM:
			if _rollen(WEG.abladen, delta):
				_phase(ABLADEN)
		ABLADEN:
			if t > 0.5:
				t = 0.0
				if _abladen():
					main._hw_work(k, hw)
					main._hw_work(k, hw)
					_phase(PARKEN)
		PARKEN:
			if _rollen(WEG.n() - 1, delta):
				_raus(w)
				d().s = 0.0
				_phase(PARKT)
		_:
			_phase(HIN)
	return true


func _phase(neu: int) -> void:
	d().ph = neu
	t = 0.0
	tempo = 0.0


## Am Boden: am Parkplatz warten, laden oder zum Laster laufen und einsteigen
func _zu_fuss(k: int, w: Dictionary, phase: int, delta: float) -> void:
	var L = main.laster
	var tuer: Vector3 = main._flat(L.node.global_transform * L.TUER[0])
	if phase == PARKT and L.spur.is_empty():
		var satt: bool = L.ladung().size() >= main.funktionen.fuhrpark.platz("laster")
		if t < RUHE or not satt and _zu_spaet():
			w.state = 50
			if main._worker_walk(w, stand.global_transform * STAND, delta):
				w.yaw = stand.rotation.y
			return
		d().bruch = BRUCH
	if phase == LADEN and L.spur.is_empty():
		var seite: Vector3 = main._flat(L.node.global_transform * Vector3(-2.1, 0, 1.6))
		var voll: bool = L.ladung().size() >= main.funktionen.fuhrpark.platz("laster")
		if int(w.state) == 52:
			if main._worker_walk(w, seite, delta):
				w.state = 53
				_aufladen(int(w.get("arm", 1)))
			return
		if wartet() > 0 and not voll:
			w.state = 53
			if main._worker_walk(w, WEG.mitte + (seite - WEG.mitte).normalized() * 2.0, delta):
				w.arm = maxi(1, ceili(wartet() / 10.0))
				w.state = 52
			return
		_phase(HEIM)
	w.state = 50
	if main._worker_walk(w, tuer, delta):
		L.helfer = k
		w.state = 51
		t = 0.0
		tempo = 0.0
		_melden(true)


func _raus(w: Dictionary) -> void:
	var L = main.laster
	L.helfer = -1
	L.speed = 0.0
	w.pos = main._flat(L.node.global_transform * L.TUER[0])
	w.state = 50
	t = 0.0
	_melden(true)


func _zu_spaet() -> bool:
	return main.is_night() or main.day_time + FAHRT / main.DAY_SECONDS > 0.8


## Bis zu n Stämme vom Holzstoß auf den Laster. Das letzte Feld merkt sich: gehört dem Helfer, zahlt wie ein Fäller
func _aufladen(n: int) -> void:
	var l: Array = main.laster.ladung().duplicate()
	var vorher := l.size()
	for _i in mini(n, main.funktionen.fuhrpark.platz("laster") - vorher):
		if not d().wald.is_empty():
			var e: Array = d().wald.pop_front()
			l.append([int(e[0]), float(e[1]), 0, "h"])
		elif int(d().bruch) > 0:
			d().bruch = int(d().bruch) - 1
			l.append([main.unlocked_zone, main.zone_value(main.unlocked_zone) * HEIM_WERT, 0, "h"])
	main.prog["laster"] = l
	main.laster.ladung_fx.rpc(l.size(), l.size() - vorher)


## Ein Schwung Stämme fliegt in den Holzhof. Was Spieler hinten draufgelegt haben, zählt voll für das Team. true = leer
func _abladen() -> bool:
	var l: Array = main.laster.ladung()
	if l.is_empty():
		return true
	var weg := l.slice(0, 5)
	main.prog["laster"] = l.slice(5)
	var von: Vector3 = main.laster.node.global_transform * Vector3(0, 1.6, 3.6)
	var hl := weg.filter(func(e): return e.size() > 3)
	var sp := weg.filter(func(e): return e.size() <= 3)
	var got := 0.0
	if not hl.is_empty():
		got += main.holzhof.ankunft(1, hl.size(), geld(hl.reduce(func(a, e): return a + float(e[1]), 0.0)), "helfer", von)
	if not sp.is_empty():
		got += main.holzhof.ankunft(1, sp.size(), sp.reduce(func(a, e): return a + float(e[1]) * main.market_f(int(e[0])), 0.0) * main.sell_mult(1), "laster", von)
	main.money += got
	main.laster.ladung_fx.rpc(main.laster.ladung().size(), -weg.size())
	main.post_fx.rpc(main._flat(von), got)
	return main.laster.ladung().is_empty()


# ---------------------------------------------------------------- Fahren (Host)

## Auf dem Weg bis zur Stelle bis. true = da
func _rollen(bis: int, delta: float) -> bool:
	var s := float(d().s)
	if s >= bis - 0.05:
		s = bis
	else:
		var v: float = WEG.tempo[int(s)]
		if not _frei(WEG.ort(minf(bis, s + 6.0 + tempo * 2.2)), delta):
			v = 0.0
		tempo = move_toward(tempo, v, (2.2 if v > tempo else 9.0) * delta)
		s = minf(bis, s + tempo * delta / WEG.SCHRITT)
	d().s = s
	main.laster.stellen(WEG.ort(s), tempo * (-1.0 if WEG.rueck[mini(int(s) + 1, WEG.n() - 1)] else 1.0), delta)
	if s >= bis:
		tempo = 0.0
		return true
	return false


## Ein Spieler hat den Laster woanders abgestellt: auf seiner Spur rückwärts bis dahin, wo der Weg weitergeht
func _zurueck(delta: float) -> void:
	var L = main.laster
	var ziel: Transform3D = WEG.ort(float(d().s))
	if not _in_sicht(L.node.global_position) and not _in_sicht(ziel.origin):
		L.spur = []
		L.stellen(ziel, 0.0, delta)
		return
	var e: Array = L.spur[-1]
	var zu: Vector3 = Vector3(e[0], 0, e[1]) - L.node.position
	var vor: Array = L.spur[maxi(0, L.spur.size() - 4)]
	tempo = move_toward(tempo, 5.0 if _frei(Transform3D(Basis(Vector3.UP, float(vor[2])), Vector3(vor[0], 0, vor[1])), delta) else 0.0, 5.0 * delta)
	var schritt: float = minf(1.0, tempo * delta / maxf(zu.length(), 0.3))
	var neu := Transform3D(Basis(Vector3.UP, lerp_angle(L.node.rotation.y, float(e[2]), schritt)), L.node.position + zu * schritt)
	L.stellen(neu, tempo * signf(-zu.dot(L.node.global_basis.z) + 0.0001), delta)
	if schritt >= 1.0 or zu.length() < 0.05:
		L.spur.pop_back()
	if L.spur.is_empty():
		tempo = 0.0
		L.stellen(ziel, 0.0, delta)


func _in_sicht(p: Vector3) -> bool:
	return main.players_node.get_children().any(func(q): return main._flat(q.global_position).distance_to(main._flat(p)) < NIE_WEG)


## Ist die Stelle dort vorn frei? Steht jemand da, hupt er und wartet
func _frei(dort: Transform3D, delta: float) -> bool:
	warnt -= delta
	frei_t -= delta
	if frei_t <= 0.0:
		frei_t = 0.15
		frei = not _steht_wer(dort)
		if frei and _in_sicht(dort.origin) and main.laster.steckt(dort):
			frei = false
			klemmt += 0.15
			if klemmt > 8.0:
				klemmt = -120.0
				main._send_team(0, "Dem Holzlaster steht etwas im Weg. Räumt es weg, dann fährt %s weiter." % wer())
		elif frei:
			klemmt = 0.0
	if not frei and warnt <= 0.0:
		warnt = 3.5
		hupen.rpc()
	return frei


func _steht_wer(dort: Transform3D) -> bool:
	var hier: Transform3D = main.laster.node.global_transform
	var in_box := func(x: Transform3D, p: Vector3) -> bool:
		var l := x.affine_inverse() * p
		return absf(l.x) < 1.9 and absf(l.z) < 4.9
	for p in main.players_node.get_children():
		if main.laster.platz_von(p.peer_id) >= 0 or p.global_position.y > 1.0:
			continue
		var o: Vector3 = main._flat(p.global_position)
		if in_box.call(dort, o) or in_box.call(hier.interpolate_with(dort, 0.5), o) and not in_box.call(hier, o):
			return true
		if o.distance_to(main._flat(hier.origin)) < 12.0 and Time.get_ticks_msec() - int(gegruesst.get(p.peer_id, -99999)) > 50000:  # im Vorbeifahren einmal hupen
			gegruesst[p.peer_id] = Time.get_ticks_msec()
			hupen.rpc()
	for i in main.workers.size():
		if i != main.laster.helfer and in_box.call(dort, main._flat(main.workers[i].pos)):
			return true
	return false


# ---------------------------------------------------------------- Alle

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.laster == null or main.laster.node == null:
		return
	if multiplayer.is_server():
		_host(delta)
	if platz == null and nummer() >= 0 and main.unlocked_zone >= 2:
		_ladeplatz()
	if platz:
		platz.visible = main.unlocked_zone >= 2
		if holz:
			holz.multimesh.visible_instance_count = mini(am_platz, holz.multimesh.instance_count)


func _host(_delta: float) -> void:
	if main.prog.is_empty():
		return
	if saison != int(main.season):
		if saison >= 0 and main.unlocked_zone < 2:  # neue Runde: die Hecke steht wieder, der Laster ist zurück am Parkplatz
			_heim()
		saison = int(main.season)
		if main.prog.has("fahrer") and int(d().ph) != PARKT:  # geladen mitten in der Fahrt: er steht genau dort
			main.laster.stellen(WEG.ort(float(d().s)), 0.0, 1.0)
		if nummer() >= 0:
			_platz_machen()
	if not main.prog.has("fahrer"):
		if nummer() >= 0:
			d()
			_platz_machen()
		return
	if nummer() < 0:
		if main.laster.helfer >= 0:
			main.laster.helfer = -1
		if not d().wald.is_empty():  # kein Fahrer mehr: die Waldleute verkaufen den Rest
			var l: Array = d().wald
			d().wald = []
			main.money += main.holzhof.ankunft(1, l.size(), geld(l.reduce(func(a, e): return a + float(e[1]), 0.0)), "helfer", WEG.mitte)
	_melden()


func _heim() -> void:
	main.laster.spur = []
	main.laster.helfer = -1
	main.prog.erase("fahrer")
	main.laster.stellen(WEG.ort(0.0), 0.0, 1.0)


## Host: die Bäume, an denen der Laster hängen bliebe, sind weg (Zufahrt neben dem Wegweiser)
func _platz_machen() -> void:
	var ids := PackedInt32Array()
	for i in range(0, WEG.n(), 3):
		var o := WEG.ort(i)
		for j in main._trees_near(o.origin, 6.5):
			var l: Vector3 = o.affine_inverse() * main.tree_pos(j)
			var r: float = main.tree_r(j) + 0.25
			if main.t_state[j] != 2 and not j in ids and absf(l.x) < 1.5 + r and absf(l.z) < 4.3 + r:
				main.t_state[j] = 2
				ids.append(j)
	if not ids.is_empty():
		main.set_tree_states.rpc(ids, 2)


func _melden(sofort := false) -> void:
	var jetzt := [int(d().ph), wartet()]
	if sofort or jetzt != zeigt:
		zeigt = jetzt
		zustand.rpc(jetzt[0], jetzt[1], main.laster.helfer)


@rpc("authority", "call_local", "reliable")
func zustand(phase: int, n: int, sitzt: int) -> void:
	ph = phase
	am_platz = n
	main.laster.helfer = sitzt


@rpc("authority", "call_local", "unreliable")
func hupen() -> void:
	main.laster.hupen()


func an_neuen(id: int) -> void:
	if main.prog.has("fahrer"):
		zustand.rpc_id(id, int(d().ph), wartet(), main.laster.helfer)
		if main.laster.bewegt:
			main.laster.pos_sync.rpc_id(id, main.laster.node.position, main.laster.node.rotation.y)


func _ladeplatz() -> void:
	platz = Node3D.new()
	platz.name = "Ladeplatz"
	main.add_child(platz)
	platz.position = WEG.mitte
	var zum_weg: Vector3 = main._flat(main.CENTER) - WEG.mitte  # das Schild schaut dem entgegen, der vom Camp kommt
	platz.rotation.y = atan2(-zum_weg.x, -zum_weg.z)
	main.berufe._koerper(platz, [[Vector3(0, 0.9, 0), Vector3(3.2, 1.8, 2.9)], [Vector3(0, 1.3, -2.5), Vector3(2.4, 2.6, 0.35)], [Vector3(3.2, 0.3, -0.2), Vector3(1.8, 0.6, 0.6)]])
	if headless:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(main.berufe.GLB, "Ladeplatz")
	platz.add_child(mi)
	main.berufe._schild(platz, "LADEPLATZ", Vector3(0, 2.05, -2.6), 96)
	holz = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = main.log_mesh
	mm.instance_count = 28
	var i := 0
	for lage in 7:
		for j in 4:
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.FORWARD, PI / 2) * Basis.from_scale(Vector3(1.05, 2.1, 1.05)), Vector3(0, 0.55 + lage * 0.46, (j - 1.5) * 0.58 + (0.0 if lage % 2 == 0 else 0.08))))
			i += 1
	holz.multimesh = mm
	holz.material_override = main.log_mat
	platz.add_child(holz)


## Der Fahrer auf seinem Platz (aus berufe.visual, nach dem Laufen)
func visual(vi: int, v: Dictionary, n: Node3D, st: int) -> void:
	if st < 50 or st > 53:
		return
	var arm: Node3D = v.arm
	v.log.visible = st == 52
	if st == 52:
		v.log.position = Vector3(0, 1.05, -0.4)
	if st != 51 or main.laster.helfer != vi:
		var steht: bool = st == 50 and n.global_position.distance_to(v.pos) < 0.05
		n.position.y = absf(sin(v.t)) * (0.02 if steht else 0.12)
		if arm:
			arm.rotation.x = 1.2 if st == 52 else sin(v.t) * 0.4
		return
	var L = main.laster
	n.global_position = L.node.global_transform * (L.helfer_sitz() + Vector3(0, 0.5, 0))
	n.rotation = L.node.rotation
	if arm:  # Hände am Lenkrad, wer in der Nähe steht, dem winkt er
		var lp = main.local_player
		var nah: bool = lp != null and L.platz_von(lp.peer_id) < 0 and lp.global_position.distance_to(n.global_position) < 14.0
		arm.rotation.x = (2.7 + sin(v.t * 1.4) * 0.35) if nah else 1.2


# ---------------------------------------------------------------- Prüfen

## Kontrollbilder (--shot --fahrerbild): parken, laden, fahren, abladen. von und auf sind vom Laster aus gesehen
func posen() -> void:
	var L = main.laster
	var bild := func(nm: String, phase: int, s: float, n: int, von: Vector3, auf_: Vector3, tun := Callable()):
		main.shot_posen.append([nm, func():
			main.unlocked_zone = 6
			main.day_time = 0.4
			main.world_event = ""
			main.baustellen.alle = true
			main.prog["kap"] = {"n": 5, "wahl": {"0": 0, "1": 0, "2": 0, "3": 0}}
			main.prog.hw = [{"n": "Kurt", "xp": 0.0, "mood": 100.0, "task": "faellen", "tr": "flink", "k": 0, "beruf": "fahrer"}]
			L.spur = []
			main.prog["fahrer"] = {"ph": phase, "s": s, "bruch": 6, "wald": range(14).map(func(_i): return [2, 5.0])}
			main.prog["laster"] = range(n).map(func(_i): return [2, 5.0, 0, "h"])
			_platz_machen()
			main.laster.ladung_fx(n, 0)
			L.stellen(WEG.ort(s), 0.0, 1.0)
			var x := WEG.ort(s)
			main._pose(x * von, x * auf_, 0.0)
			main.zonen.sofort(x.origin)
			main.build_all_near(x.origin)
			await get_tree().create_timer(1.5).timeout
			if phase in [LADEN, PARKT]:
				L.helfer = -1
				main.workers[0].pos = x * Vector3(-2.6, 0, -1.0)
			else:
				L.helfer = 0
			main.workers[0].state = 50
			t = 0.0
			L.stellen(WEG.ort(s), 0.0, 1.0)
			d().ph = phase
			d().s = s
			if tun.is_valid():
				tun.call()
			x = WEG.ort(s)
			main._pose(x * von, x * auf_, 0.0)
			await get_tree().create_timer(1.2).timeout])
	bild.call("fahrer_parkt", PARKT, 0.0, 0, Vector3(-7.5, 0.3, -8.0), Vector3(0, 1.6, 0))
	bild.call("fahrer_laedt", LADEN, float(WEG.laden), 7, Vector3(-9.0, 0.6, 7.5), Vector3(-1.5, 1.4, 0))
	bild.call("fahrer_ladeplatz", LADEN, float(WEG.laden), 7, Vector3(-3.5, 0.6, 9.0), Vector3(-8.0, 1.0, 0))
	bild.call("fahrer_faehrt", HEIM, 575.0, 14, Vector3(3.2, 0.4, -15.0), Vector3(0, 1.6, -3.0), func():
		var p: Node3D = main._spawn_player(2)
		p.player_name = "Mia"
		L.hinten = [2])
	bild.call("fahrer_laedt_ab", ABLADEN, float(WEG.abladen), 20, Vector3(-4.5, 0.5, -11.0), Vector3(0, 1.8, 0))



func selbsttest() -> Array:
	var f := []
	var L = main.laster
	var merk := [main.prog.get("fahrer"), main.prog.get("laster"), main.prog.hw, main.money, main.day_time, main.unlocked_zone, main.workers, main.local_player.global_position, L.spur, main.season]
	for i in range(1, WEG.n()):  # der Weg selbst: keine Sprünge, kein Knick, kein Baum, kein Haus
		if Vector2(WEG.x[i] - WEG.x[i - 1], WEG.z[i] - WEG.z[i - 1]).length() > 0.7 or absf(wrapf(WEG.ry[i] - WEG.ry[i - 1], -PI, PI)) > 0.12:
			f.append("fahrer weg springt bei %d" % i)
			break
	if WEG.ort(0).origin.distance_to(WEG.ort(WEG.n() - 1).origin) > 0.05 or absf(wrapf(WEG.ry[-1] - WEG.ry[0], -PI, PI)) > 0.02:
		f.append("fahrer parkt schief")
	for i in WEG.n():
		for nm in main.LP.PLAN:
			if nm != "Laster" and main.LP._drin(main.LP.PLAN[nm], WEG.ort(i).origin, 1.3):
				f.append("fahrer weg durch %s" % nm)
	for i in range(8, WEG.n() - 30, 3):  # nichts Festes auf dem Weg
		if L.steckt(WEG.ort(i)):
			f.append("fahrer weg versperrt bei %s: %s" % [WEG.ort(i).origin, L.im_weg])
			break
	# Eine ganze Runde im Zeitraffer, der Spieler steht im Camp
	main.unlocked_zone = 3
	main.day_time = 0.3
	main.prog.erase("fahrer")
	main.prog.laster = [[1, 10.0]]  # ein Stamm vom Spieler ist schon drauf
	main.prog.hw = [{"n": "Kurt", "xp": 0.0, "mood": 100.0, "task": "faellen", "tr": "flink", "k": 0, "beruf": "fahrer"}]
	var w := {"kind": 0, "pos": stand.position + Vector3(2, 0, 2), "yaw": 0.0, "state": 0, "t": 0.0}
	main.workers = [w]
	L.spur = []
	L.fahrer = 0
	L.helfer = -1
	L.stellen(WEG.ort(0), 0.0, 1.0)
	main.local_player.global_position = Vector3(-20, 0, 262)
	_platz_machen()
	d().wald = [[2, 50.0], [2, 50.0]]
	var affe: Node3D = main.monkeys[0].node
	var affe_alt := affe.position
	affe.position = WEG.ort(60.0).origin   # Affen auf dem Weg halten ihn nicht auf
	PhysicsServer3D.body_set_state(affe.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, affe.global_transform)
	if L.steckt(WEG.ort(60.0)):
		f.append("fahrer hängt an einem Affen: %s" % L.im_weg)
	var phasen := []
	var m0: float = main.money
	var meist := 0
	var sek := 0.0
	var steht_t := 0.0
	while sek < 420.0:
		tick(0, w, main.prog.hw[0], 0.05)
		sek += 0.05
		meist = maxi(meist, L.ladung().size())
		if phasen.is_empty() or phasen[-1] != int(d().ph):
			phasen.append(int(d().ph))
		if int(d().ph) == HIN and float(d().s) > 60.0 and steht_t < 6.0:  # jemand stellt sich in den Weg: er muss halten
			var vorn: Vector3 = L.node.global_transform * Vector3(0, 0, -10)
			if steht_t == 0.0:
				main.local_player.global_position = vorn
			steht_t += 0.05
			if L._abstand(main.local_player.global_position) < 0.3:
				f.append("fahrer fährt jemanden um")
				break
			if steht_t >= 6.0:
				if tempo > 0.01:
					f.append("fahrer wartet nicht")
				main.local_player.global_position = Vector3(-20, 0, 262)
		if phasen.size() > 2 and phasen[-1] == PARKT:
			break
	if phasen != [PARKT, HIN, LADEN, HEIM, ABLADEN, PARKEN, PARKT]:
		f.append("fahrer runde %s" % [phasen])
	if meist != 1 + BRUCH + 2 or not L.ladung().is_empty() or main.money <= m0 or not d().wald.is_empty():
		f.append("fahrer ladung %d, Rest %d, %s Geld" % [meist, L.ladung().size(), main.fmt(main.money - m0)])
	if L.node.position.distance_to(stand.position) > 0.1 or L.helfer >= 0 or sek > FAHRT + RUHE:
		f.append("fahrer heim %s nach %.0f s, im Weg: %s, frei %s, steht %s" % [L.node.position, sek, L.im_weg, frei, _steht_wer(WEG.ort(minf(float(d().s) + 6.0, WEG.n() - 1)))])
	affe.position = affe_alt
	print("FAHRER Runde in %.0f s, %d Stämme, %s Geld" % [sek, meist, main.fmt(main.money - m0)])
	# Spieler hat Vorrang, danach bringt er den Laster auf der Spur zurück
	d().ph = HIN
	d().s = 100.0
	L.stellen(WEG.ort(100.0), 0.0, 1.0)
	L.helfer = 0
	w.state = 51
	main.local_player.global_position = L.node.position + Vector3(0, 0, 3)
	L.req_einsteigen()
	if L.fahrer != 1 or L.helfer_sitz() != L.SITZ[1]:
		f.append("fahrer gibt den Laster nicht frei")
	for i in 20:
		L.node.transform = WEG.ort(100.0 + i * 2.5)
		L.ziel_pos = L.node.position
		L._spur_merken()
		tick(0, w, main.prog.hw[0], 0.05)
	if float(d().s) != 100.0 or L.spur.size() < 8:
		f.append("fahrer spur %d" % L.spur.size())
	L.req_aussteigen()
	main.local_player.global_position = L.node.position + Vector3(0, 0, 15)
	for i in 900:
		tick(0, w, main.prog.hw[0], 0.05)
		if L.spur.is_empty():
			break
	if not L.spur.is_empty() or L.node.position.distance_to(WEG.ort(100.0).origin) > 1.0:
		f.append("fahrer findet nicht zurück %s" % L.node.position)
	# Gespeichert mitten in der Fahrt: nach dem Laden steht er wieder genau dort
	main.prog["fahrer"] = JSON.parse_string(JSON.stringify({"ph": HEIM, "s": 500.0, "bruch": 0, "wald": [[2, 5.0]]}))
	L.stellen(WEG.ort(0), 0.0, 1.0)
	saison = -1
	_host(0.0)
	if L.node.position.distance_to(WEG.ort(500.0).origin) > 0.05 or not unterwegs(0) or am_platz != 1:
		f.append("fahrer nach dem Laden %s" % L.node.position)
	# Abends fährt er nicht mehr los, sondern geht ans Feuer
	_heim()
	main.day_time = 0.75
	w.state = 0
	for i in 800:
		tick(0, w, main.prog.hw[0], 0.05)
	if int(d().ph) != PARKT:
		f.append("fahrer fährt am Abend los")
	main.day_time = 0.9
	tick(0, w, main.prog.hw[0], 0.05)
	if int(w.state) != 5:
		f.append("fahrer schläft nicht")
	_heim()
	for e in [["fahrer", merk[0]], ["laster", merk[1]]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	main.prog.hw = merk[2]
	main.money = merk[3]
	main.day_time = merk[4]
	main.unlocked_zone = merk[5]
	main.workers = merk[6]
	main.local_player.global_position = merk[7]
	L.spur = merk[8]
	L.bewegt = false
	L.ladung_fx(L.ladung().size(), 0)
	return f


func check() -> void:
	await main.get_tree().create_timer(14.0).timeout
	print("FAHRER Weg ", WEG.n(), " laden ", WEG.laden, " abladen ", WEG.abladen, " mitte ", WEG.mitte, " Zone ", main.zone_at(WEG.mitte))
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.is_visible_in_tree() and m.mesh and not main.laster.node.is_ancestor_of(m) and not main.players_node.is_ancestor_of(m))
	var was := {}
	print("FAHRER Bäume an der Schleife ", main._trees_near(WEG.mitte, 11.0).size(), " Enge ", range(1, WEG.n()).map(func(i): return absf(wrapf(WEG.ry[i] - WEG.ry[i - 1], -PI, PI))).max())
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.9, 3.5, 8.2)
	q.shape = bs
	q.exclude = [main.laster.body.get_rid()]
	var boxen := alle.map(func(m): return m.global_transform * m.get_aabb())
	for i in range(0, WEG.n(), 2):
		var t := WEG.ort(i)
		q.transform = t * Transform3D(Basis(), Vector3(0, 2.2, 0.1))
		for h in space.intersect_shape(q, 8):
			var cs: Node = h.collider.shape_owner_get_owner(h.collider.shape_find_owner(h.shape))
			var k := "KOERPER %s %s %s %s ry %.2f, darüber %s" % [main.get_path_to(h.collider), cs.global_position, cs.shape.get("size"), cs.shape.get("radius"), cs.global_rotation.y, h.collider.get_parent().get_children().filter(func(c): return c is MeshInstance3D and c.mesh).map(func(c): return c.mesh.resource_name).slice(0, 5)]
			was.get_or_add(k, []).append(i)
		for j in main._trees_near(t.origin, 7.0):
			var l: Vector3 = t.affine_inverse() * main.tree_pos(j)
			var r: float = main.tree_r(j)
			if absf(l.x) < 1.5 + r and absf(l.z) < 4.3 + r:
				was.get_or_add("BAUM %d" % j, []).append(i)
		var welt: AABB = t * AABB(Vector3(-1.45, 0.3, -4.2), Vector3(2.9, 3.7, 8.4))
		for m in alle.size():
			if not welt.intersects(boxen[m]):
				continue
			var lokal: AABB = (t.affine_inverse() * alle[m].global_transform) * alle[m].get_aabb()
			if lokal.intersects(AABB(Vector3(-1.45, 0.3, -4.2), Vector3(2.9, 3.7, 8.4))):
				was.get_or_add("BILD %s %s" % [str(main.get_path_to(alle[m])), str(alle[m].global_position.round())], []).append(i)
	for k in was:
		print("FAHRER ", k, " bei ", was[k][0], " bis ", was[k][-1], " (", was[k].size(), ") ", WEG.ort(was[k][0]).origin.round())
	print("FAHRER fertig ", selbsttest())
