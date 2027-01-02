extends Node
## C-Liste "Funktions-Check" (Holz-Industrie): die vorhandene Fabrik (main.gd "Version 8") und die Sägemühle
## laufen jetzt sichtbar in der Welt statt nur als Zahlen im Fenster.
## Fabrik: echte Ware auf den Bändern (Stämme, Bretter, Späne, Trockenbretter, Stühle, Pellet-Säcke), so viele wie im
##   Lager davor liegen. Ist das Lager hinter einer Maschine voll, staut sich das Band (Ware steht dicht am Ende) und die
##   Ampel an der Maschine wird rot. Gelb = wartet auf Nachschub, grün = läuft. Der Sägewagen fährt den Stamm durchs
##   Blatt, der Hammer-Arm der Schreinerei klopft, der Ofen raucht, die Trocken-Gestelle füllen sich Brett für Brett,
##   fertige Stühle stapeln sich vor der Schreinerei, Pellet-Säcke neben dem Recycler.
##   Ausbau an der Maschine selbst: hinschauen = Karte (Stufe, Tempo, Zustand, Engpass), [E] = bauen/ausbauen,
##   leerer Hocker daneben = [E] Helfer einstellen. Teure Käufe brauchen ein zweites [E].
## Mühle: Stämme kommen über die Einzug-Kette vom Stammhaufen aufs Band, fahren durchs Sägeblatt, werden in drei Bretter
##   geschnitten und landen hinten auf dem Bretterstapel. Das Wasserrad dreht schneller, solange gesägt wird.
##   Mit der Stations-Stufe (stationen.gd) wächst die Mühle: Stufe 2/3/5 größeres Blatt (ab 3 mit großer Schutzhaube),
##   Stufe 4 zweites Wasserrad mit eigener Rinne.
## Nur Optik + Kauf-Wünsche: die Logik (Lager, Tempo, Preise) bleibt in main.gd (_fab_tick, fab_buy, req_buy).
## Modelle: art/industrie.py -> models/industrie.glb.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const Rauch := preload("res://rauch.gd")
const GLB := "res://models/industrie.glb"

# ---------------------------------------------------------------- Fabrik
const WARE := ["IndStamm", "IndBrett", "IndSpaene", "IndTrocken", "IndStuhl", "IndPellet"]  # je Band wie main.fab_belts
const QUELLE := ["in", "brett", "spaene", "trocken", "moebel", "pellet"]
const ZIEL := [0, 2, 1, 3, 4, 2]          # Maschine am Bandende
const BAND_MAX := 6
const ABST := 0.62                        # Abstand der Ware im Stau
const V_BAND := 1.1                       # m/s
const AMPEL := [Vector3(-2.0, 0, -1.6), Vector3(-2.0, 0, -1.6), Vector3(-2.0, 0, -1.6), Vector3(-2.5, 0, -1.6), Vector3(-2.0, 0, -1.6)]  # je Maschine (lokal)
const HOCKER := [Vector3(-1.8, 0, 1.4), Vector3(-1.8, 0, 1.4), Vector3(1.9, 0, 1.6), Vector3(-2.3, 0, 1.6), Vector3(-1.8, 0, 1.4)]  # neben dem Helfer-Platz
const GESTELLE := [Vector3(-0.2, 0, -2.6), Vector3(2.6, 0, -2.6)]
const BOEDEN := 4
const PRO_BODEN := 5
const MOEBEL := Vector3(6.0, 0, 2.75)
const PELLETS := Vector3(-8.5, 0, 7.0)
const PELLET_MAX := 9
const KLOPFER := Vector3(6.0, 0, -2.6)
const BLICK := 0.955
const REICH := 9.0

var fab: Node3D                           # eigener Knoten unter main.fab_root
var baender: Array = []                   # [{a, b, len, items: [MeshInstance3D], f: [float]}]
var ampeln: Array = []                    # je Maschine [rot, gelb, grün]
var hocker: Array = []
var gestell_bretter: Array = []
var gestelle: Array = []
var moebel_nodes: Array = []
var pellet_nodes: Array = []
var wagen: Node3D
var wagen_stamm: Node3D
var arm: Node3D
var lampen := {}
var t_arm := 0.0
var rauch: CPUParticles3D
var alt_moebel := -1
var ziel: Array = []
var ziel_frame := -10                     # target() läuft nur, wenn nichts davor in der [E]-Kette greift
var scharf_k := ""
var scharf_t := 0.0
var karte_t := 0.0
var karte_k := ""
var karte_cache: Array = []
var zustaende := [0, 0, 0, 0, 0]


func bauen() -> void:
	_mats()
	_fab_bauen()
	_muehle_bauen()


func _mi(name: String, parent: Node3D, pos := Vector3.ZERO, rot_y := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(GLB, name)
	m.name = name
	m.position = pos
	m.rotation.y = rot_y
	parent.add_child(m)
	return m


func _mats() -> void:
	var farben := {"rot": Color(1, 0.15, 0.1), "gelb": Color(1, 0.8, 0.1), "gruen": Color(0.2, 1, 0.3), "aus": Color(0.15, 0.15, 0.15)}
	for k in farben:
		var m: StandardMaterial3D = main._mat(farben[k])
		if k != "aus":
			m.emission_enabled = true
			m.emission = farben[k]
			m.emission_energy_multiplier = 2.5
		lampen[k] = m


func _fab_bauen() -> void:
	if main.fab_root == null:
		return
	fab = Node3D.new()
	fab.name = "Industrie"
	main.fab_root.add_child(fab)
	for b in main.fab_belts:  # die alten Klötzchen bleiben unsichtbar, echte Ware fährt
		for it in b[2]:
			it.visible = false
	for bi in main.fab_belts.size():
		var b: Array = main.fab_belts[bi]
		var a: Vector3 = b[0] - Vector3(0, 0.12, 0)
		var e: Vector3 = b[1] - Vector3(0, 0.12, 0)
		var band := {"a": a, "b": e, "len": a.distance_to(e), "items": [], "f": []}
		for k in BAND_MAX:
			var it := _mi(WARE[bi], fab)
			it.rotation.y = atan2(e.x - a.x, e.z - a.z)  # Ware liegt längs zum Band
			if bi == 4:
				it.scale = Vector3.ONE * 0.75
			it.visible = false
			band.items.append(it)
			band.f.append(float(k) / BAND_MAX)
		baender.append(band)
	for i in main.MACHINES.size():
		var mp: Vector3 = main.fab_machines[i].position
		var am := _mi("IndAmpel", fab, mp + AMPEL[i])
		var l := []
		for j in 3:
			var lin := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.14, 0.14, 0.26)
			lin.mesh = bm
			lin.position = Vector3(0, 2.38 - j * 0.18, 0)
			lin.material_override = lampen.aus
			am.add_child(lin)
			l.append(lin)
		ampeln.append(l)
		var h := _mi("IndHocker", fab, mp + HOCKER[i], PI)
		h.visible = false
		hocker.append(h)
	for gp in GESTELLE:
		var g := _mi("IndGestell", fab, gp)
		gestelle.append(g)
		for k in BOEDEN:
			for j in PRO_BODEN:
				var br := _mi("IndTrocken", g, Vector3(-0.84 + j * 0.42, 0.35 + k * 0.55 + 0.055, 0))
				br.visible = false
				gestell_bretter.append(br)
	var st := Node3D.new()
	st.position = MOEBEL
	fab.add_child(st)
	for lage in 3:
		for j in 4 - lage:
			var c := _mi("IndStuhl", st, Vector3((j - (3 - lage) / 2.0) * 0.55, lage * 0.48, -0.1 * lage), PI)
			c.visible = false
			moebel_nodes.append(c)
	var ps := Node3D.new()
	ps.position = PELLETS
	fab.add_child(ps)
	for k in PELLET_MAX:
		var lage := 0 if k < 6 else 1
		var j := k if k < 6 else k - 6
		var pp := Vector3((j % 3 - 1) * 0.36, lage * 0.36, (j / 3 - 0.5) * 0.3) if lage == 0 else Vector3((j - 1) * 0.36, 0.36, 0)
		var s := _mi("IndPellet", ps, pp, randf_range(-0.2, 0.2))
		s.visible = false
		pellet_nodes.append(s)
	var m0: Vector3 = main.fab_machines[0].position
	wagen = _mi("IndWagen", fab, m0 + Vector3(0, 1.53, -0.2))
	wagen_stamm = _mi("IndStamm", wagen, Vector3(0, 0.08, 0), PI / 2)
	var kl := _mi("IndKlopfer", fab, KLOPFER)
	arm = Node3D.new()
	arm.position = Vector3(0, 1.45, 0.25)  # Gelenk oben am Pfosten, der Arm zeigt nach -Z zum Amboss-Klotz
	kl.add_child(arm)
	_mi("IndArm", arm)


## Zustand je Maschine aus den Lagerzahlen (die Clients sehen nur fab_view): 0 aus, 1 läuft, 2 wartet, 3 Stau
func zustand(i: int, buf: Dictionary, an: bool) -> int:
	if main.fab_lvl[i] <= 0:
		return 0
	var cap: int = main.lager_cap()
	var stau := false
	var leer := false
	match i:
		0:
			stau = int(buf.get("brett", 0)) + 2 > cap
			leer = int(buf.get("in", 0)) <= 0
		1:
			stau = int(buf.get("pellet", 0)) >= cap
			leer = int(buf.get("spaene", 0)) < 3
		2:
			stau = int(buf.get("trocken", 0)) >= cap
			leer = int(buf.get("brett", 0)) <= 0
		3:
			stau = int(buf.get("moebel", 0)) >= cap
			leer = int(buf.get("trocken", 0)) < 3
		4:
			leer = int(buf.get("moebel", 0)) + int(buf.get("trocken", 0)) + int(buf.get("brett", 0)) <= 0
	if stau:
		return 3
	if leer:
		return 2
	return 1 if an else 2


## aus main._animate_fab (nur in der Nähe der offenen Fabrik): Bänder, Maschinen, Lager-Anzeigen
func fab_anim(delta: float) -> void:
	if fab == null:
		return
	var on: bool = main.fab_view.get("active", false)
	var buf: Dictionary = main.fab_view.get("buf", {})
	var cap: int = maxi(1, main.lager_cap())
	for i in main.MACHINES.size():
		zustaende[i] = zustand(i, buf, on)
		var l: Array = ampeln[i]
		var blink := fmod(Time.get_ticks_msec() / 1000.0, 0.8) < 0.5
		_lampe(l[0], lampen.rot if zustaende[i] == 3 and blink else lampen.aus)  # nur bei Wechsel setzen (Leistung)
		_lampe(l[1], lampen.gelb if zustaende[i] == 2 else lampen.aus)
		_lampe(l[2], lampen.gruen if zustaende[i] == 1 else lampen.aus)
		hocker[i].visible = main.fab_lvl[i] > 0 and not main.fab_helper[i]
	for g in gestelle:  # ohne Trocken-Ofen stünden sie nur leer vor den Bauplätzen
		g.visible = main.fab_lvl[2] > 0
	for bi in baender.size():
		_band(bi, delta, int(buf.get(QUELLE[bi], 0)), on)
	_fuellen(gestell_bretter, int(buf.get("trocken", 0)), cap)
	_fuellen(moebel_nodes, int(buf.get("moebel", 0)), cap)
	_fuellen(pellet_nodes, int(buf.get("pellet", 0)), cap)
	var t := Time.get_ticks_msec() / 1000.0
	# Sägewagen schiebt den Stamm durchs Blatt
	wagen.visible = main.fab_lvl[0] > 0
	wagen_stamm.visible = int(buf.get("in", 0)) > 0
	if zustaende[0] == 1:
		wagen.position.x = main.fab_machines[0].position.x + sin(t * 1.3 * minf(main.machine_speed(0), 3.0)) * 0.75
	# Hammer-Arm der Schreinerei
	arm.get_parent().visible = main.fab_lvl[3] > 0
	if zustaende[3] == 1:
		var alt := t_arm
		t_arm = fmod(t_arm + delta * clampf(main.machine_speed(3) * 2.0, 0.6, 2.5), 1.0)
		arm.rotation.x = lerpf(0.5, -1.05, _schlag(t_arm))
		if alt < 0.5 and t_arm >= 0.5 and not headless:
			var hp: Vector3 = arm.global_transform * Vector3(0, -0.06, -0.68)
			main.chips(hp, Color(0.85, 0.66, 0.42), 5)
			if main.local_player and main.local_player.global_position.distance_to(hp) < 25.0:
				main.play_sfx("klack", hp, -8.0, randf_range(0.9, 1.1))
	else:
		arm.rotation.x = lerpf(arm.rotation.x, 0.5, delta * 3.0)
	# Ofen raucht
	if rauch == null and DisplayServer.get_name() != "headless":
		rauch = Rauch.neu(Color(0.62, 0.61, 0.6, 0.65), 14, 3.6, 1.3, 1.2, 0.12)
		rauch.position = main.fab_machines[2].position + Vector3(0.9, 5.4, -0.6)
		main.fab_root.add_child(rauch)
	if rauch:
		rauch.emitting = zustaende[2] == 1
	# Verkaufskiste: Münzen springen, wenn Möbel verkauft wurden
	var mb := int(buf.get("moebel", 0))
	if alt_moebel >= 0 and mb < alt_moebel and main.fab_lvl[4] > 0:
		main.chips(main.fab_root.global_transform * (main.fab_machines[4].position + Vector3(0, 1.9, 0)), Color(1, 0.85, 0.2), 6)
	alt_moebel = mb


func _lampe(m: MeshInstance3D, mat: Material) -> void:
	if m.material_override != mat:
		m.material_override = mat


func _schlag(x: float) -> float:
	return smoothstep(0.0, 0.5, x) if x < 0.5 else 1.0 - smoothstep(0.5, 1.0, x)


func _fuellen(nodes: Array, menge: int, cap: int) -> void:
	var n := 0 if menge <= 0 else clampi(ceili(nodes.size() * float(menge) / float(cap)), 1, nodes.size())
	for k in nodes.size():
		nodes[k].visible = k < n


## Ein Band: so viele Stücke wie im Lager davor (max 6). Läuft die Maschine am Ende, fahren sie hinein;
## ist ihr Ausgang voll (Stau) oder ist sie nicht gebaut, rücken sie dicht ans Ende und bleiben stehen.
func _band(bi: int, delta: float, menge: int, on: bool) -> void:
	var b: Dictionary = baender[bi]
	var n := mini(menge, BAND_MAX)
	var z: int = ZIEL[bi]
	var stau: bool = main.fab_lvl[z] <= 0 or zustaende[z] == 3
	var laeuft: bool = on and not stau
	var ln: float = b.len
	var rang := []
	for k in n:
		rang.append([b.f[k], k])
	rang.sort_custom(func(x, y): return x[0] > y[0])
	for r in rang.size():
		var k: int = rang[r][1]
		var f: float = b.f[k]
		if laeuft:
			f += V_BAND * delta / ln
			if f > 1.0:
				f -= 1.0
		elif on or stau:
			var soll := clampf(1.0 - (0.35 + r * ABST) / ln, 0.0, 1.0)
			f = move_toward(f, soll, V_BAND * delta / ln) if f < soll else f
		b.f[k] = f
	for k in BAND_MAX:
		var it: MeshInstance3D = b.items[k]
		it.visible = k < n
		if it.visible:
			it.position = (b.a as Vector3).lerp(b.b, b.f[k])


# ---------------------------------------------------------------- Ausbau an der Maschine

func _anker() -> Dictionary:
	var a := {}
	if fab == null or not main.fab_open:
		return a
	for i in main.MACHINES.size():
		var m: Node3D = main.fab_machines[i]
		a["m%d" % i] = m.global_position + Vector3(0, 1.4, 0)
		if hocker[i].visible:
			a["h%d" % i] = (hocker[i] as Node3D).global_position + Vector3(0, 0.6, 0)
	return a


func target(pos: Vector3) -> Array:
	ziel = []
	ziel_frame = Engine.get_process_frames()
	var lp = main.local_player
	if fab == null or not main.fab_open or lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return []
	if main._flat(pos).distance_to(main.FAB_POS) > main.FAB_HALF + 3.0:
		return []
	var best := BLICK
	var a := _anker()
	for k in a:
		var wp: Vector3 = a[k]
		if main._flat(wp).distance_to(main._flat(pos)) > REICH:
			continue
		var d: float = main.interact.blick(wp, self)
		if d > best:
			best = d
			ziel = ["ind", k]
	return ziel


func _kauf(k: String) -> Array:
	var i := int(k.substr(1))
	if k.begins_with("h"):
		return ["fhelf%d" % i, main.fab_helper_price(i)]
	return ["masch%d" % i, main.machine_price(i)]


func grund(t: Array) -> String:
	var k: String = t[1]
	return "%s: es fehlen noch %s Geld" % ["Helfer" if k.begins_with("h") else str(main.MACHINES[int(k.substr(1))].name), main.fmt(float(_kauf(k)[1]) - main.money)]


func prompt(t: Array) -> String:
	var k: String = t[1]
	var kp := _kauf(k)
	if main.money < float(kp[1]):
		return ""
	if scharf_k == k and scharf_t > 0.0:
		return "[E] nochmal: kaufen (%s)" % main.fmt(kp[1])
	if k.begins_with("h"):
		return "[E] Helfer einstellen  %s" % main.fmt(kp[1])
	return ("[E] Bauen  %s" if main.fab_lvl[int(k.substr(1))] <= 0 else "[E] Ausbauen  %s") % main.fmt(kp[1])


func use(t: Array) -> void:
	var k: String = t[1]
	var kp := _kauf(k)
	var preis: float = kp[1]
	if main.money < preis:
		main.play_sfx("klack", null, -10.0, 0.7)
		return
	if preis > 1000.0 and preis >= main.money * 0.5 and not (scharf_k == k and scharf_t > 0.0):
		scharf_k = k
		scharf_t = 2.5
		main.play_sfx("klack", null, -6.0, 1.2)
		return
	scharf_k = ""
	main.req_buy.rpc_id(1, kp[0])
	var i := int(k.substr(1))
	var m: Node3D = main.fab_machines[i]
	main.chips(m.global_position + Vector3(0, 2.0, 0), Color(1, 0.85, 0.3), 14)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(1.12, 0.9, 1.12), 0.08)
	tw.tween_property(m, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


const ENGPASS := {0: "Bretterlager voll: Trockenofen ausbauen!", 1: "Pelletlager voll: der Ofen braucht mehr Tempo.",
	2: "Trockenbretterlager voll: Schreinerei ausbauen!", 3: "Möbellager voll: Verkaufskiste ausbauen!"}
const WARTET := {0: "wartet auf Stämme: wirf Holz in den Trichter", 1: "wartet auf Sägespäne (3 pro Pellet)",
	2: "wartet auf Bretter von der Bandsäge", 3: "wartet auf Trockenbretter (3 pro Möbel)", 4: "wartet auf fertige Ware"}


func karte_text(k: String) -> String:
	var i := int(k.substr(1))
	var md: Dictionary = main.MACHINES[i]
	var buf: Dictionary = main.fab_view.get("buf", {})
	var cap: int = main.lager_cap()
	var kp := _kauf(k)
	var preis: float = kp[1]
	var farbe := "#2f7a1f" if main.money >= preis else "#9a3b1e"
	if k.begins_with("h"):
		return "[b]Helfer für die %s[/b]\nArbeitet auch, wenn niemand in der Fabrik ist.\n[b][color=%s]%s Geld[/color][/b]" % [md.name, farbe, main.fmt(preis)]
	if main.fab_lvl[i] <= 0:
		return "[b]Bauplatz: %s[/b]\n%s\nBauen: [b][color=%s]%s Geld[/color][/b]" % [md.name, md.desc, farbe, main.fmt(preis)]
	var s := "[b]%s[/b]  Stufe %d%s\n%s\nTempo: [b]%.1f pro s[/b]  →  %.1f" % [md.name, main.fab_lvl[i], "  + Helfer" if main.fab_helper[i] else "", md.desc,
		main.machine_speed(i), main.machine_speed(i) * 1.35]
	var z: int = zustaende[i]
	if z == 3:
		s += "\n[color=#9a3b1e][b]STAU[/b]: %s[/color]" % ENGPASS.get(i, "")
	elif z == 2:
		s += "\n[color=#8a6a10]%s[/color]" % ("Keiner da: Maschinen laufen nur mit Spieler in der Fabrik oder Helfer." if not main.fab_view.get("active", false) else WARTET.get(i, "wartet"))
	else:
		s += "\n[color=#2f7a1f]läuft[/color]"
	var lager := {0: ["Stämme", "in"], 1: ["Pellets", "pellet"], 2: ["Trockenbretter", "trocken"], 3: ["Möbel", "moebel"], 4: ["Möbel", "moebel"]}
	s += "   %s im Lager: %d / %d" % [lager[i][0], int(buf.get(lager[i][1], 0)), cap * (2 if i == 0 else 1)]
	if i == 2 and int(buf.get("pellet", 0)) <= 0:
		s += "\n[color=#8a6a10]Ohne Pellets nur 25 % Tempo: Recycler bauen![/color]"
	s += "\nAusbauen: [b][color=%s]%s Geld[/color][/b]" % [farbe, main.fmt(preis)]
	return s


func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	scharf_t -= delta
	karte_t -= delta
	if not headless and not ziel.is_empty() and Engine.get_process_frames() - ziel_frame <= 2 and main.overlay_kind == "" and main.stationen:
		var a := _anker()
		if a.has(ziel[1]):
			var k: String = ziel[1]
			if karte_t <= 0.0 or karte_k != k:  # Karte nur 4x pro Sekunde neu schreiben (Leistung)
				karte_t = 0.25
				karte_k = k
				karte_cache = [a[k], main.icon_tex("fab_m%d" % int(k.substr(1))), karte_text(k)]
			karte_cache[0] = a[k]
			main.stationen.fremd = karte_cache
	_muehle_tick(delta)


# ---------------------------------------------------------------- Sägemühle

const RAMPE_A := Vector3(-9.7, 0.6, 0.6)
const RAMPE_B := Vector3(-6.55, 1.36, 0.6)
const BAND_Y := 1.42
const SCHNITT_X := 0.0
const STAPEL := Vector3(7.8, 0.0, 0.6)
const STAPEL_MAX := 24
const STAPEL_WEG := 15.0                  # alle 15 s holt jemand ein Brett ab (nur Optik)
const BLATT := [1.0, 1.0, 1.12, 1.24, 1.24, 1.36]

var mst: Node3D                           # Mühlen-Station
var haube: Node3D
var rad2: MeshInstance3D
var riesenblatt: MeshInstance3D
var lager2: Node3D
var stapel_nodes: Array = []
var stapel := 0
var stapel_t := 0.0
var m_lv := -1
var m_acc := 0.0


func _muehle_bauen() -> void:
	mst = main.station_nodes.get("muehle")
	if mst == null:
		return
	_mi("MuRampe", mst)
	haube = _mi("MuHaube", mst)
	lager2 = _mi("MuLager2", mst)
	if main.water_wheel:
		rad2 = MeshInstance3D.new()
		rad2.mesh = main.water_wheel.mesh
		rad2.position = main.water_wheel.position + Vector3(2.3, 0, 0)
		mst.add_child(rad2)
	riesenblatt = MeshInstance3D.new()  # Update 149: Wahrzeichen über dem Eingang
	riesenblatt.mesh = main.glb_mesh("res://models/saegewerk.glb", "Riesenblatt")
	riesenblatt.position = main.glb_pos("res://models/saegewerk.glb", "Riesenblatt")
	mst.add_child(riesenblatt)
	var sp := Node3D.new()
	sp.position = STAPEL
	mst.add_child(sp)
	for k in STAPEL_MAX:
		var lage := k / 3
		var j := k % 3 - 1
		var quer := lage % 2 == 1
		var m := _mi("MuBrett", sp, Vector3(j * 0.47, lage * 0.1, 0) if quer else Vector3(0, lage * 0.1, j * 0.47), PI / 2 if quer else 0.0)
		m.visible = false
		stapel_nodes.append(m)
	_stufe_zeigen(true)


func _stufe_zeigen(still: bool) -> void:
	var lv: int = main.stationen.stufe("muehle") if main.stationen else 1
	lv = clampi(lv, 0, BLATT.size() - 1)
	if lv == m_lv:
		return
	m_lv = lv
	if main.saw_blade:
		main.saw_blade.scale = Vector3.ONE * BLATT[lv]
	haube.visible = lv >= 3
	lager2.visible = lv >= 4
	if rad2:
		rad2.visible = lv >= 4
	if not still and not headless:
		main.chips(mst.global_transform * Vector3(0, 3.5, 0.6), Color(1, 0.85, 0.3), 18)
		main.play_sfx("pop", mst.global_position, -2.0, 0.9)


func _muehle_tick(delta: float) -> void:
	if mst == null:
		return
	m_acc -= delta
	if m_acc <= 0.0:
		m_acc = 1.0
		_stufe_zeigen(false)
	stapel_t += delta
	if stapel_t >= STAPEL_WEG:
		stapel_t = 0.0
		if stapel > 0:
			stapel -= 1
			_stapel_zeigen()
	if headless or main.local_player == null or main.local_player.global_position.distance_to(mst.global_position) > 70.0:
		return
	riesenblatt.rotate_z(-delta * (3.0 if main.saw_busy > 0.0 else 0.9))
	var busy: bool = main.saw_busy > 0.0
	if busy and main.water_wheel:
		main.water_wheel.rotate_x(-delta * 1.8)  # dreht zusammen mit main.gd dann dreimal so schnell
	if rad2 and rad2.visible:
		rad2.rotate_x(-delta * (3.0 if busy else 1.2))


func _stapel_zeigen() -> void:
	for k in stapel_nodes.size():
		stapel_nodes[k].visible = k < stapel


## aus main.saw_fx: n Stämme fahren die Einzug-Kette hoch, übers Band durchs Blatt, werden drei Bretter und
## landen hinten auf dem Stapel. Gibt true zurück, wenn die Mühle das übernommen hat.
func muehle_fx(n: int) -> bool:
	if mst == null:
		return false
	if main.funktionen.stationswuchs and main.funktionen.stationswuchs.saegen(n):
		return true   # Stufe 1: nur der Sägebock
	var ang := atan2(RAMPE_B.y - RAMPE_A.y, RAMPE_B.x - RAMPE_A.x)
	for i in n:
		var lg := MeshInstance3D.new()
		lg.mesh = main.log_mesh
		lg.material_override = main.log_mat
		lg.rotation = Vector3(0, 0, PI / 2 + ang)
		lg.scale = Vector3(1, 0.8, 1)
		lg.position = RAMPE_A
		lg.visible = false
		mst.add_child(lg)
		var tw := lg.create_tween()
		tw.tween_interval(i * 1.1)
		tw.tween_callback(func(): lg.visible = true)
		tw.tween_property(lg, "position", RAMPE_B, 1.1)
		tw.parallel().tween_property(lg, "rotation:z", PI / 2, 0.25).set_delay(0.85)
		tw.tween_property(lg, "position", Vector3(SCHNITT_X - 1.0, BAND_Y, 0.6), 0.8)
		tw.tween_callback(func(): _schnitt(lg.position))
		tw.tween_property(lg, "position:x", SCHNITT_X + 0.5, 0.55)
		tw.tween_callback(func(): _bretter(lg))
	return true


func _schnitt(p: Vector3) -> void:
	main.saw_busy = maxf(main.saw_busy, 1.0)
	if headless:
		return
	var wp := mst.global_transform * Vector3(SCHNITT_X, 1.5, 0.6)
	main.play_sfx("chop", wp, -4.0, 1.6)
	main.chips(wp, Color(0.95, 0.8, 0.55), 12)


func _bretter(lg: MeshInstance3D) -> void:
	var start: Vector3 = lg.position
	lg.queue_free()
	var paket := Node3D.new()
	paket.position = start + Vector3(0, -0.28, 0)
	mst.add_child(paket)
	for j in 3:
		_mi("MuBrett", paket, Vector3(0, 0, (j - 1) * 0.36))
	var tw := paket.create_tween()
	tw.tween_property(paket, "position:x", 6.3, 1.3)
	tw.tween_property(paket, "position", STAPEL + Vector3(0, 0.15 + (stapel / 3) * 0.1, 0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		stapel = mini(STAPEL_MAX, stapel + 3)
		stapel_t = 0.0
		_stapel_zeigen()
		if not headless:
			main.play_sfx("kiste", paket.global_position, -10.0, 0.8)
		paket.queue_free())


# ---------------------------------------------------------------- Selbsttest, Prüfung, Kontrollbilder

func selbsttest() -> Array:
	var f := []
	if fab == null or mst == null:
		return ["industrie: nicht gebaut"]
	var buf := {"in": 5, "brett": 0, "spaene": 0, "pellet": 0, "trocken": 0, "moebel": 0}
	var alt: Array = main.fab_lvl.duplicate()
	main.fab_lvl = [1, 1, 1, 1, 1]
	if zustand(0, buf, true) != 1 or zustand(2, buf, true) != 2:
		f.append("industrie zustand laeuft/wartet")
	buf.brett = main.lager_cap()
	if zustand(0, buf, true) != 3:
		f.append("industrie stau")
	zustaende[2] = 3
	main.fab_lvl[2] = 1
	baender[1].f = [0.1, 0.5, 0.9, 0.2, 0.3, 0.4]
	for k in 60:
		_band(1, 0.1, 6, true)
	var fs: Array = baender[1].f.duplicate()
	fs.sort()
	if fs[5] > 1.0 - 0.3 / baender[1].len or fs[5] - fs[4] < ABST / baender[1].len * 0.9:
		f.append("industrie band-stau %s" % str(fs))
	_fuellen(gestell_bretter, 30, 60)
	var sichtbar := 0
	for b in gestell_bretter:
		sichtbar += 1 if b.visible else 0
	if sichtbar != gestell_bretter.size() / 2:
		f.append("industrie gestell %d" % sichtbar)
	main.fab_lvl = alt
	var st0 := stapel
	muehle_fx(1)
	if stapel != st0:
		f.append("industrie muehle sofort")
	stapel = st0
	# Runde 149: nach dem Ausbau darf vom Wasserrad nichts stehen bleiben; Meer hinter der Mauer, Mega-Baum auf Land
	var kraft: int = main.fab_power
	var kinder: Array = []
	for st in [1, 2, 1, 2]:
		main.fab_power = st
		main._update_fab_visuals()
		kinder.append(main.fab_root.get_children().filter(func(c): return not c.is_queued_for_deletion() and c.position == Vector3(-8, 0, -8)).size())
	main.fab_power = kraft
	main._update_fab_visuals()
	if kinder != [1, 1, 1, 1]:
		f.append("fabrik kraft doppelt %s" % str(kinder))
	if not main.im_meer(main.SEA_A) or main.im_meer(main.mega_pos()) or main.im_meer(main.CENTER):
		f.append("meer liegt falsch")
	print("INDUSTRIE selbsttest ", "ok" if f.is_empty() else str(f))
	return f


## Alles zeigen (voller Ausbau), dann prüfen, ob die neuen Teile in etwas stecken (--u124check)
func pruef() -> Array:
	var out := []
	if fab == null or mst == null:
		return ["nicht gebaut"]
	main.sync_fab({"open": true, "lvl": [3, 3, 3, 3, 3], "helper": [false, false, false, false, false], "power": 0, "lager": 0})
	main.fab_view.buf = {"in": 99, "brett": 99, "spaene": 99, "pellet": 999, "trocken": 999, "moebel": 999}
	main.fab_view.active = true
	fab_anim(0.016)
	for h in hocker:
		h.visible = true
	m_lv = -1
	main.prog.st_lvl = main.prog.get("st_lvl", {}).duplicate()
	main.prog.st_lvl["muehle"] = 5
	_stufe_zeigen(true)
	stapel = STAPEL_MAX
	_stapel_zeigen()
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var gruppen := []
	var band_ware := []
	for b in baender:
		band_ware.append_array(b.items)
	for c in fab.get_children():
		if not band_ware.has(c):  # Ware fährt absichtlich in die Maschinen hinein
			gruppen.append(c)
	gruppen.append_array([haube, lager2, stapel_nodes[0].get_parent()])
	for n in mst.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh == main.glb_mesh(GLB, "MuRampe"):
			gruppen.append(n)
	for g in gruppen:
		var box := _lokal_aabb(g)
		if box.size == Vector3.ZERO:
			continue
		for z in main.stationen._treffer(g, alle, box.grow(-0.04)):
			if _erlaubt(g, z):
				continue
			out.append([g, z])
	return out


func _lokal_aabb(g: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var ms: Array = g.find_children("*", "MeshInstance3D", true, false)
	if g is MeshInstance3D:
		ms.append(g)
	for mi in ms:
		if not mi.visible or mi.mesh == null:
			continue
		var b: AABB = (g.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Gewollte Berührungen: Ware auf dem eigenen Band, Teile, die bewusst an der Station sitzen
func _erlaubt(g: Node3D, z: Object) -> bool:
	if z == g or not (z is Node3D):
		return z == g
	var zn := z as Node3D
	if fab and fab.is_ancestor_of(zn):
		return true  # untereinander (Ware auf den Bändern, Wagen auf der Säge) gewollt
	if main.fab_root and main.fab_root.is_ancestor_of(zn) and g == wagen:
		return true  # Sägewagen fährt auf der Bandsäge durchs Blatt
	for b in main.fab_belts:
		if b[2].has(zn):
			return true  # alte, unsichtbare Band-Klötze
	if zn == main.saw_blade or zn == main.water_wheel or zn == rad2:
		return g == haube or g == lager2  # Haube deckt das Blatt, Rinne speist die Räder
	return false


func check() -> void:
	await get_tree().create_timer(10.0).timeout
	var treffer := pruef()
	for t in treffer:
		if t is Array:
			var z = t[1]
			var zn: String = str(z.get_path()) if z is Node else str(z)
			if z is MeshInstance3D and (z as MeshInstance3D).mesh:
				zn += " [%s %s]" % [(z as MeshInstance3D).mesh.resource_name, str((z as MeshInstance3D).get_aabb().size)]
			print("U124CHECK ", (t[0] as Node).name, " @", (t[0] as Node3D).global_position, " steckt in ", zn, " ", (z as Node3D).global_position if z is Node3D else "")
		else:
			print("U124CHECK ", t)
	print("U124CHECK fabrik ", main.FAB_POS, " muehle ", main.station_pos.get("muehle"), " hof ", main.holzhof.node.global_position if main.holzhof and main.holzhof.node else null)
	print("U124CHECK fertig ", treffer.size())


## Kontrollbilder (--u124): Fabrik-Kette mit Stau, Gestelle, Möbel; Mühle voll ausgebaut; Werkbank-Reihe
func posen() -> void:
	var fr: Node3D = main.fab_root
	main.shot_posen.append(["fab_kette", func():
		main.sync_fab({"open": true, "lvl": [3, 2, 2, 1, 2], "helper": [true, false, true, false, true], "power": 1, "lager": 0})
		main.fab_view.active = true
		main.fab_view.buf = {"in": 9, "brett": 30, "spaene": 6, "pellet": 4, "trocken": 60, "moebel": 20}
		main._pose(fr.global_transform * Vector3(-4, 0.5, -10), fr.global_transform * Vector3(2, 1.2, 0), -0.1)])
	main.shot_posen.append(["fab_gestell", func():
		main._pose(fr.global_transform * Vector3(1.2, 0.5, -7.5), fr.global_transform * Vector3(1.2, 1.4, -2.6), 0.0)])
	main.shot_posen.append(["fab_moebel", func():
		main._pose(fr.global_transform * Vector3(4, 0.5, 7.5), fr.global_transform * Vector3(6, 1.0, 2.5), -0.1)])
	main.shot_posen.append(["muehle_voll", func():
		main.prog.st_lvl = main.prog.get("st_lvl", {}).duplicate()
		main.prog.st_lvl["muehle"] = 5
		stapel = 15
		_stapel_zeigen()
		main.saw_fx(3)
		main._pose(mst.global_transform * Vector3(-2, 0.5, -11), mst.global_transform * Vector3(1, 1.8, 1), -0.05)])
	main.shot_posen.append(["muehle_rampe", func():
		main._pose(mst.global_transform * Vector3(-11, 0.5, -5), mst.global_transform * Vector3(-7.5, 1.0, 0.6), -0.1)])
	if main.werkbank2 and main.werkbank2.st:
		var wb: Node3D = main.werkbank2.st
		main.shot_posen.append(["wb_reihe", func(): main._pose(wb.global_transform * Vector3(0.0, 0.5, -3.0), wb.global_transform * Vector3(0, 1.2, 0.1), -0.3)])
