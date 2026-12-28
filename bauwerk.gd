extends Node
## C-Liste "Großes Team-Bauwerk": der Holz-Aussichtsturm am Camp-Rand. Das ganze Team baut ihn über lange Zeit
## Abschnitt für Abschnitt (Fundament, 5 Stockwerke, Plattform, Dach) mit Stämmen, Brettern und Holzkohle:
## - [E] an der Bautafel liefert: getragene Stämme, dann Stämme aus dem Holzlager, dann Holzkohle (Rucksack + Regal).
##   Stämme, die nicht mehr als Holz gebraucht werden, sägt der Brettbock zu Brettern (1 Stamm -> 2 Bretter).
## - Ist alles da, bauen die Arbeiter auf dem Gerüst, der Kran hebt Bretter hoch, der Abschnitt wächst nach oben.
## - Fertig = Meilenstein-Feier (Feuerwerk, Konfetti, Fanfare) und für immer +1 % Holzwert, ganzer Turm +15 %.
## - Update 159: schon ab dem 1. Stockwerk klettert man mit [E] hoch. Oben stehen über dem Wald die Fahnen aller besuchten Zonen;
##   je höher der Turm, desto mehr davon sieht man. Auf der Plattform gibt es ein Fernrohr mit weitem Ausblick.
## Daten: main.prog.bauwerk {stufe, holz, brett, kohle, saege, bau, wer {name: beitrag}}. Modelle: art/bauwerk.py.
## Hier hängen auch der Wochen-Wettbewerb (wettbewerb.gd, .wett) und der Skulpturen-Park (skulpturen.gd, .park).

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/bauwerk.glb"
const GLB_TURM := "res://models/turm.glb"  # Update 149: art/turm.py, jedes Stockwerk mit eigener Farbe
const TURM := ["Fundament", "Stock1", "Stock2", "Stock3", "Stock4", "Stock5", "Plattform", "Dach"]
const TEILE := ["Fundament", "1. Stockwerk", "2. Stockwerk", "3. Stockwerk", "4. Stockwerk", "5. Stockwerk", "Aussichts-Plattform", "Dach mit Fahne"]
const STOCK_H := 3.2
const FUND_H := 0.8
const PLATT_Y := 16.8          # Oberkante 5. Stockwerk
const DECK_Y := 17.02          # Oberkante Plattform
const KRAN := Vector3(8.0, 0, 1.0)
const KRAN_H := 28.0
const KATZE := 9.0             # Laufkatze: Abstand vom Kran-Mast
const HOF := Vector3(2.5, 0, -6.1)  # hier holt der Kran die Bretter (Abstand 9 m zum Kran)
const BOCK := Vector3(-0.5, 0, -7.0)
const TAFEL := Vector3(-6.3, 0, -6.0)
const HOLZ_P := Vector3(-3.6, 0, -6.4)
const KOHLE_P := Vector3(5.2, 0, -6.3)
const PLATZ := AABB(Vector3(-8.0, 0.1, -8.4), Vector3(17.6, 4.0, 13.2))
const SAEGE_ZEIT := 2.5
const BONUS_TEIL := 0.01
const BONUS_GANZ := 0.07
const FERNROHR := Vector3(2.9, DECK_Y, -2.9)

var wett: Node
var park: Node
var node: Node3D
var teile: Array = []      # MeshInstance3D je Abschnitt
var geruest: Node3D
var kran_arm: Node3D
var kran_turm: Node3D
var seil: Node3D
var last: Node3D
var blatt: Node3D
var fahne: Node3D
var fernrohr: Node3D
var tafel: Label3D
var arbeiter: Array = []   # [{n, arm, t}]
var holz_nodes: Array = []
var brett_nodes: Array = []
var kohle_nodes: Array = []
var bock_nodes: Array = []
var body: StaticBody3D
var col_stufe := -1
var sig := ""
var platz_t := 0.0
var platziert := 0
var host_acc := 0.0
var saege_acc := 0.0
var sync_t := 0.0
var dirty := false
var anim_t := 0.0
var saege_vis := 0.0       # Rest-Zeit der Säge-Animation
var wachsen := 1.0         # Anzeige: wie weit der Abschnitt im Bau steht (0..1)
var rohr_an := false       # durchs Fernrohr schauen
var rohr_pos := Vector3.ZERO
var feier_t := 0.0
var roden_acc := 0.0
var rohr_zoom := false
var fahnen: Node3D         # Zonen-Fahnen über dem Wald, nur für den, der oben steht
var fahnen_nr := -1
const FAHNEN_WEIT := 72.0  # so weit weg stehen die Fahnen, die Richtung stimmt (Eingang der Zone)
const ZONEN_JE_STOCK := 3


func _ready() -> void:
	wett = preload("res://wettbewerb.gd").new()
	wett.name = "WettbewerbLogik"
	wett.main = main
	wett.bw = self
	add_child(wett)
	park = preload("res://skulpturen.gd").new()
	park.name = "SkulpturenLogik"
	park.main = main
	park.bw = self
	add_child(park)


# ---------------------------------------------------------------- Daten

func bw() -> Dictionary:
	if not main.prog.has("bauwerk"):
		main.prog["bauwerk"] = {"stufe": 0, "holz": 0, "brett": 0, "kohle": 0, "saege": 0, "bau": 0.0, "wer": {}}
	return main.prog.bauwerk


func stufe() -> int:
	return int(main.prog.get("bauwerk", {}).get("stufe", 0))


func fertig() -> bool:
	return stufe() >= TEILE.size()


## Was Abschnitt i braucht: [Stämme, Bretter, Holzkohle]
func bedarf(i: int) -> Array:
	return [60 + 50 * i, 30 * i, 4 * i]


## Holzwert-Bonus für immer (Turm) mal Park-Bonus
func geld_mult() -> float:
	var n := mini(stufe(), TEILE.size())
	return (1.0 + BONUS_TEIL * n + (BONUS_GANZ if n >= TEILE.size() else 0.0)) * (park.geld_mult() if park else 1.0)


## Unterkante von Abschnitt i (Turm-lokal)
func hoehe(i: int) -> float:
	if i <= 0:
		return 0.0
	if i <= 5:
		return FUND_H + (i - 1) * STOCK_H
	return PLATT_Y if i == 6 else DECK_Y


# ---------------------------------------------------------------- Host

## Server: liefern. Gibt [Stämme, Kohle] zurück, die wirklich genommen wurden. abstand: nur an der Baustelle
func liefern(s: int, abstand := true) -> Array:
	if not multiplayer.is_server() or fertig():
		return [0, 0]
	var p = main._player(s)
	if abstand and (p == null or node == null or main._flat(p.global_position).distance_to(main._flat(node.global_transform * TAFEL)) > 9.0):
		return [0, 0]
	var b := bw()
	var need := bedarf(int(b.stufe))
	if float(b.bau) > 0.0:
		main._tell(s, "Die Arbeiter bauen gerade. Gleich geht es mit dem nächsten Abschnitt weiter.")
		return [0, 0]
	var will_holz: int = maxi(0, int(need[0]) - int(b.holz)) + maxi(0, ceili((int(need[1]) - int(b.brett)) / 2.0) - int(b.saege))
	var n := 0
	var lst: Array = main.carry_list.get(s, [])
	if will_holz > 0 and not lst.is_empty():  # erst was man trägt
		var k := mini(will_holz, lst.size())
		main._set_carry_list(s, lst.slice(k))
		n += k
	if will_holz - n > 0 and main.wood_store > 0:  # dann aus dem Holzlager
		var k2 := mini(will_holz - n, main.wood_store)
		main.wood_store -= k2
		main._fill_racks()
		n += k2
	var zu_holz := mini(n, maxi(0, int(need[0]) - int(b.holz)))
	b.holz = int(b.holz) + zu_holz
	b.saege = int(b.saege) + n - zu_holz
	var kohle := mini(maxi(0, int(need[2]) - int(b.kohle)), main.hat(s, "kohle"))
	if kohle > 0:
		main.nimm(s, "kohle", kohle)
		main._send_inv(s)
		b.kohle = int(b.kohle) + kohle
	if n + kohle <= 0:
		var fehlt := _fehlt_text()
		main._tell(s, "Nichts zum Liefern dabei. Es fehlen noch: %s. Stämme tragen oder ins Holzlager, Holzkohle aus der Schreinerei." % fehlt if fehlt != "" else "Gerade wird nichts gebraucht.")
		return [0, 0]
	var wer: Dictionary = b.wer
	var nm: String = main._pname(s)
	wer[nm] = int(wer.get(nm, 0)) + n + kohle * 5
	_pruefen()
	main.sync_prog.rpc(main.prog)
	liefer_fx.rpc(n, kohle)
	main._tell(s, "Turm-Baustelle: %d Stämme%s geliefert. %s" % [n, (" und %d Holzkohle" % kohle) if kohle > 0 else "", ("Es fehlen noch: " + _fehlt_text()) if _fehlt_text() != "" else "Alles da, die Arbeiter legen los!"])
	return [n, kohle]


func _fehlt_text() -> String:
	var b := bw()
	var need := bedarf(int(b.stufe))
	var out := []
	if int(b.holz) < int(need[0]):
		out.append("%d Stämme" % (int(need[0]) - int(b.holz)))
	var bf: int = int(need[1]) - int(b.brett) - int(b.saege) * 2
	if bf > 0:
		out.append("%d Bretter (= %d Stämme)" % [bf, ceili(bf / 2.0)])
	if int(b.kohle) < int(need[2]):
		out.append("%d Holzkohle" % (int(need[2]) - int(b.kohle)))
	return ", ".join(out)


## Alles da? Dann fangen die Arbeiter an
func _pruefen() -> void:
	var b := bw()
	if fertig() or float(b.bau) > 0.0:
		return
	var need := bedarf(int(b.stufe))
	if int(b.holz) >= int(need[0]) and int(b.brett) >= int(need[1]) and int(b.kohle) >= int(need[2]):
		b.bau = bauzeit(int(b.stufe))
		main._send_team(0, "Turm: alles Material für %s ist da. Die Arbeiter bauen!" % TEILE[int(b.stufe)])


func bauzeit(i: int) -> float:
	return 60.0 + 15.0 * i


## Server-Takt: Brettbock sägt, Arbeiter bauen
func _host_tick(dt: float) -> void:
	var b := bw()
	if fertig():
		return
	var need := bedarf(int(b.stufe))
	if int(b.saege) > 0 and int(b.brett) < int(need[1]):
		saege_acc += dt
		if saege_acc >= SAEGE_ZEIT:
			saege_acc = 0.0
			b.saege = int(b.saege) - 1
			b.brett = mini(int(need[1]), int(b.brett) + 2)
			dirty = true
			saege_fx.rpc()
			_pruefen()
	if float(b.bau) > 0.0:
		b.bau = maxf(0.0, float(b.bau) - dt)
		if int(b.bau * 2.0) != int((b.bau + dt) * 2.0):
			dirty = true
		if float(b.bau) <= 0.0:
			_abschnitt_fertig()


func _abschnitt_fertig() -> void:
	var b := bw()
	var i := int(b.stufe)
	b.stufe = i + 1
	b.holz = 0
	b.brett = 0
	b.kohle = 0
	b.bau = 0.0
	var best := ""
	var bv := -1
	for nm in b.wer:
		if int(b.wer[nm]) > bv:
			bv = int(b.wer[nm])
			best = nm
	b.wer = {}
	main.sync_prog.rpc(main.prog)
	var bonus := "+1 % Holzwert für immer" if i + 1 < TEILE.size() else "DER TURM IST FERTIG! Zusammen +15 % Holzwert für immer, oben wartet der Ausblick"
	main._send_team(0, ("MEILENSTEIN: %s fertig! " % TEILE[i]) + bonus + ((". Fleißigster Bauarbeiter: %s" % best) if best != "" else ""))
	meilenstein_fx.rpc(i)
	_pruefen()


@rpc("any_peer", "call_local", "reliable")
func req_liefern() -> void:
	if multiplayer.is_server():
		liefern(main._sender())


# ---------------------------------------------------------------- Effekte

@rpc("authority", "call_local", "unreliable")
func liefer_fx(n: int, kohle: int) -> void:
	if headless or node == null:
		return
	var tp: Vector3 = node.global_transform * TAFEL
	main.play_sfx("kiste", tp, -8.0, 0.9)
	main.float_text(tp + Vector3(0, 3.2, 0), "+%d Stämme%s" % [n, ("  +%d Kohle" % kohle) if kohle > 0 else ""], Color(0.95, 0.8, 0.45), 60)


@rpc("authority", "call_local", "unreliable")
func saege_fx() -> void:
	if headless or node == null:
		return
	saege_vis = SAEGE_ZEIT
	var bp: Vector3 = node.global_transform * (BOCK + Vector3(0, 1.0, 0))
	if main.local_player and main.local_player.global_position.distance_to(bp) < 50.0:
		main.chips(bp, Color(0.9, 0.75, 0.5), 10)
		main.play_sfx("bw_saege", bp, -10.0, 1.1)


@rpc("authority", "call_local", "reliable")
func meilenstein_fx(i: int) -> void:
	main.play_fanfare()
	if headless or node == null:
		return
	feier_t = 6.0
	var oben: Vector3 = node.global_transform * Vector3(0, hoehe(i) + 3.5, 0)
	for k in 4:
		get_tree().create_timer(k * 0.6).timeout.connect(func(): main.confetti_at(oben + Vector3(randf_range(-3, 3), randf() * 2.0, randf_range(-3, 3))))
	for k in 3:
		get_tree().create_timer(0.4 + k * 0.9).timeout.connect(func(): main._firework_launch(node.global_transform * Vector3(randf_range(-6, 6), 1.0, -9.0)))
	main.float_text(oben + Vector3(0, 2, 0), "%s FERTIG!" % TEILE[i], Color(1, 0.85, 0.3), 110)
	main.play_sfx("bell", oben, 2.0, 1.0)


# ---------------------------------------------------------------- Bauen

func bauen() -> void:
	node = Node3D.new()
	node.name = "AussichtsTurm"
	main.add_child(node)
	for i in TEILE.size():
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(GLB_TURM, TURM[i])
		mi.position = Vector3(0, hoehe(i), 0)
		mi.visible = false
		node.add_child(mi)
		teile.append(mi)
	fahne = _teil("Fahne", Vector3(0.09, 7.6, 0), teile[7])  # Fahne gehört zum Dach (nur sichtbar, wenn es steht)
	var bein := _teil("FernrohrBein", FERNROHR - Vector3(0, PLATT_Y, 0), teile[6])
	bein.rotation.y = PI * 0.25
	fernrohr = _teil("Fernrohr", Vector3(0, 1.3, 0), bein)
	geruest = _teil("Geruest", Vector3.ZERO)
	kran_turm = _teil("KranTurm", KRAN)
	kran_arm = _teil("KranArm", KRAN + Vector3(0, KRAN_H, 0))
	seil = _teil("KranSeil", Vector3(0, 0.2, -KATZE), kran_arm)
	last = _teil("KranLast", Vector3.ZERO, kran_arm)
	var bock := _teil("Brettbock", BOCK)
	blatt = _teil("BockBlatt", Vector3(0, 1.0, 0), bock)
	_teil("Bautafel", TAFEL)
	tafel = _schild("", TAFEL + Vector3(0, 1.72, -0.11), 19, Color(0.25, 0.14, 0.05))
	tafel.width = 560
	tafel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_schild("AUSSICHTSTURM", TAFEL + Vector3(0, 2.66, -0.175), 44, Color(0.3, 0.16, 0.06)).outline_size = 0
	for k in 3:
		var a := Node3D.new()
		node.add_child(a)
		var km := MeshInstance3D.new()
		km.mesh = main.glb_mesh(GLB, "Arbeiter")
		a.add_child(km)
		var arm := MeshInstance3D.new()
		arm.mesh = main.glb_mesh(GLB, "ArbeiterArm")
		arm.position = main.glb_pos(GLB, "ArbeiterArm")  # Figuren-Baukasten: Schulter aus dem Modell
		a.add_child(arm)
		arbeiter.append({"n": a, "k": km, "arm": arm, "t": k * 0.37})
	if not headless:
		_stapel_bauen()
	body = StaticBody3D.new()
	node.add_child(body)
	_kollision()
	wett.bauen()
	park.bauen()
	_platz()


func _stapel_bauen() -> void:
	for k in 15:  # Stamm-Pyramide 5 + 4 + 3 + 2 + 1, Stämme quer (entlang X)
		var reihe := 0
		var start := 0
		while k >= start + 5 - reihe:
			start += 5 - reihe
			reihe += 1
		var anz := 5 - reihe
		var l := MeshInstance3D.new()
		l.mesh = main.log_mesh
		l.material_override = main.log_mat
		l.rotation = Vector3(0, 0, PI / 2)
		l.position = HOLZ_P + Vector3(0, 0.26 + reihe * 0.43, (k - start - (anz - 1) * 0.5) * 0.5)
		l.visible = false
		node.add_child(l)
		holz_nodes.append(l)
	for k in 14:  # Bretter kreuzweise gestapelt, zwei pro Lage
		var lage := k / 2
		var seite := 0.13 if k % 2 else -0.13
		var b := _teil("Brett", HOF + (Vector3(0, lage * 0.085, seite) if lage % 2 == 0 else Vector3(seite, lage * 0.085, 0)))
		b.rotation.y = 0.0 if lage % 2 == 0 else PI / 2
		b.visible = false
		brett_nodes.append(b)
	for k in 6:
		var s := _teil("KohleSack", KOHLE_P + Vector3((k % 3) * 0.6, 0, (k / 3) * 0.5))
		s.rotation.y = k * 0.7
		s.visible = false
		kohle_nodes.append(s)
	for k in 3:  # wartende Stämme auf dem Brettbock, der vorderste wird gesägt
		var l := MeshInstance3D.new()
		l.mesh = main.log_mesh
		l.material_override = main.log_mat
		l.rotation = Vector3(PI / 2, 0, 0)
		l.visible = false
		node.add_child(l)
		bock_nodes.append(l)


func _teil(name: String, pos: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB_TURM if name in ["Fahne", "Fernrohr", "FernrohrBein", "Bautafel"] else GLB, name)
	mi.position = pos
	(parent if parent else node).add_child(mi)
	return mi


func _schild(text: String, pos: Vector3, size: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0045
	l.modulate = col
	l.outline_size = 0
	l.position = pos
	l.rotation.y = PI
	node.add_child(l)
	return l


func _box(b: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.position = pos
	b.add_child(cs)


## Kollision passend zu den fertigen Abschnitten (man kann oben auf der Plattform stehen)
func _kollision() -> void:
	var n := stufe()
	if n == col_stufe:
		return
	col_stufe = n
	for c in body.get_children():
		c.queue_free()
	_box(body, Vector3(0.8, 0.5, 0.8), KRAN + Vector3(0, 0.25, 0))
	if not fertig():
		_box(body, Vector3(1.0, KRAN_H, 1.0), KRAN + Vector3(0, KRAN_H * 0.5, 0))
	_box(body, Vector3(2.4, 1.0, 0.9), BOCK + Vector3(0, 0.5, 0))
	_box(body, Vector3(3.0, 2.0, 0.3), TAFEL + Vector3(0, 1.0, 0))
	if n >= 1:
		_box(body, Vector3(7.2, FUND_H, 7.2), Vector3(0, FUND_H * 0.5, 0))
	for i in range(1, mini(n, 5) + 1):
		var y := hoehe(i)
		for x in [-2.8, 2.8]:
			for z in [-2.8, 2.8]:
				_box(body, Vector3(0.4, STOCK_H, 0.4), Vector3(x, y + STOCK_H * 0.5, z))
		_box(body, Vector3(6.0, 0.15, 6.0), Vector3(0, y + STOCK_H - 0.07, 0))
	if n >= 7:
		_box(body, Vector3(8.4, 0.22, 8.4), Vector3(0, PLATT_Y + 0.11, 0))
		for s in 4:
			var a := s * PI / 2.0
			_box(body, Vector3(8.4 if s % 2 == 0 else 0.2, 1.2, 0.2 if s % 2 == 0 else 8.4), Vector3(sin(a) * 4.1, DECK_Y + 0.6, -cos(a) * 4.1))
	if n >= 8:
		for x in [-3.6, 3.6]:
			for z in [-3.6, 3.6]:
				_box(body, Vector3(0.3, 2.7, 0.3), Vector3(x, DECK_Y + 1.35, z))


## Freier Platz am Camp-Rand (der Turm ist groß: lieber weiter draußen), Baustelle zur Camp-Mitte
func _platz() -> void:
	suche(node, PLATZ, [30.0, 34.0, 38.0, 42.0, 46.0, 50.0], 40.0, [])
	park.platz()
	wett.platz()
	if platziert >= 2:  # erst am endgültigen Platz roden
		roden()


## Host: Bäume auf den drei Plätzen verschwinden (wie beim Camp-Roden, Status 2). Nach einer neuen Saison wieder.
func roden() -> void:
	if not multiplayer.is_server() or node == null:
		return
	var ids := PackedInt32Array()
	for e in belegt() + [[node, PLATZ.grow(5.0)]]:  # rund um den Turm Platz, sonst sieht man von oben nur Stämme
		for i in baeume(e[0], e[1]):
			if main.t_hp[i] >= main.tree_max_hp(i) - 0.01:  # an dem gerade jemand hackt, bleibt stehen
				ids.append(i)
	for i in ids:
		main.t_state[i] = 2
	if not ids.is_empty():
		main.set_tree_states.rpc(ids, 2)


## Sucht auf Ringen um die Camp-Mitte den Platz, an dem nichts steckt (Vorbild holzhof._platz / stationen._treffer).
## ideal: Wunsch-Abstand zur Mitte. frei: [[Node3D, AABB], ...] die nicht überlappt werden dürfen
func suche(n: Node3D, platz: AABB, ringe: Array, ideal: float, frei: Array) -> void:
	if main.lager_platz(n, platz, true):  # Update 132: fester Platz im Lagerplan
		return
	var c := Vector3(main.CENTER.x, 0, main.CENTER.z)
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var best := 1e9
	var wahl := c + Vector3(0, 0, ideal)
	var dw := 0.0
	for abst in ringe:
		for w in 28:
			var ang := w * TAU / 28.0 + 0.11
			var p: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
			n.position = p
			var zu: Vector3 = c - p
			n.rotation.y = atan2(-zu.x, -zu.z)
			var s: float = main.lplan.strafe(n, platz) + main.stationen._treffer(n, alle, platz).size() * 1000.0 + baeume(n, platz).size() * 15.0 + absf(float(abst) - ideal) * 3.0 + main.lager_strafe(n)
			for f in frei:
				if f[0] != n and (f[0] as Node3D).is_inside_tree() and ((f[0] as Node3D).global_transform * (f[1] as AABB)).intersects(n.global_transform * platz):
					s += 1000.0
			if s < best:
				best = s
				wahl = p
				dw = n.rotation.y
	n.position = wahl
	n.rotation.y = dw


## Bäume (stehende) im Platz: die stecken in keinem MeshInstance3D, also eigens prüfen
func baeume(n: Node3D, platz: AABB) -> Array:
	var out := []
	var inv: Transform3D = n.global_transform.affine_inverse()
	var c: Vector3 = n.global_position
	var k0 := Vector2i(floori(c.x / main.CHUNK), floori(c.z / main.CHUNK))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for i in main.chunk_trees.get(k0 + Vector2i(dx, dz), PackedInt32Array()):
				if main.t_state[i] != 0:
					continue
				var l: Vector3 = inv * main.tree_pos(i)
				var r: float = main.tree_r(i) + 1.5  # Krone und Platz zum Hinlaufen
				if l.x > platz.position.x - r and l.x < platz.end.x + r and l.z > platz.position.z - r and l.z < platz.end.z + r:
					out.append(i)
	return out


func belegt() -> Array:
	var out := [[node, PLATZ]]
	if park and park.node:
		out.append([park.node, park.PLATZ])
	if wett and wett.node:
		out.append([wett.node, wett.PLATZ])
	return out


# ---------------------------------------------------------------- Laufend

func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 7.0) or (platziert == 1 and platz_t > 10.5):  # nach Holzhof, Kurs-Tafel und Affen-Stand
		platziert += 1
		_platz()
	if multiplayer.is_server():
		host_acc += delta
		if host_acc >= 0.25:
			_host_tick(host_acc)
			host_acc = 0.0
			roden_acc -= 0.25
			if roden_acc <= 0.0 and platziert >= 2:
				roden_acc = 60.0
				roden()
		if dirty:
			sync_t -= delta
			if sync_t <= 0.0:
				sync_t = 2.0
				dirty = false
				main.sync_prog.rpc(main.prog)
	var s := str(main.prog.get("bauwerk", {}))
	if s != sig:
		sig = s
		_zustand()
	if headless:
		return
	_fernrohr(delta)
	_ausblick(delta)
	var lp = main.local_player
	if lp == null or lp.global_position.distance_to(node.global_position) > 150.0:
		return
	_anim(delta)
	_karte()


## Sichtbarkeit nach dem Spielstand (nur wenn er sich ändert)
func _zustand() -> void:
	var b: Dictionary = main.prog.get("bauwerk", {})
	var n := stufe()
	for i in teile.size():
		(teile[i] as Node3D).visible = i < n or (i == n and float(b.get("bau", 0.0)) > 0.0)
		(teile[i] as Node3D).scale = Vector3.ONE
	var im_bau := n < TEILE.size() and float(b.get("bau", 0.0)) > 0.0
	wachsen = 1.0 - float(b.get("bau", 0.0)) / bauzeit(n) if im_bau else 1.0
	geruest.visible = n >= 1 and n <= 5
	geruest.position = Vector3(0, hoehe(n), 0)
	kran_turm.visible = not fertig()
	kran_arm.visible = not fertig()
	for i in arbeiter.size():
		var a: Node3D = arbeiter[i].n
		a.visible = not fertig()
		var y := hoehe(n) + (1.63 if n >= 1 and n <= 5 else 0.0)
		if n >= 6:
			y = DECK_Y
		var r := 3.35 if n >= 1 and n <= 5 else (4.5 if n == 0 else 2.6)
		var ang: float = [0.0, PI * 0.5, PI][i]
		a.position = Vector3(sin(ang) * r, y, -cos(ang) * r)
		a.rotation.y = PI - ang  # schaut zum Turm
	_kollision()
	if headless:
		return
	var need := bedarf(mini(n, TEILE.size() - 1))
	var f := func(have, soll) -> float: return 1.0 if int(soll) <= 0 else clampf(float(have) / float(soll), 0.0, 1.0)
	var zeig := func(arr: Array, anteil: float) -> void:
		for k in arr.size():
			(arr[k] as Node3D).visible = not fertig() and k < ceili(anteil * arr.size())
	zeig.call(holz_nodes, f.call(b.get("holz", 0), need[0]) if not im_bau else 0.3)
	zeig.call(brett_nodes, f.call(b.get("brett", 0), need[1]) if not im_bau else 0.5)
	zeig.call(kohle_nodes, f.call(b.get("kohle", 0), need[2]) if not im_bau else 0.3)
	for k in bock_nodes.size():
		(bock_nodes[k] as Node3D).visible = k < int(b.get("saege", 0))
	_tafel_text()


func _tafel_text() -> void:
	var b: Dictionary = main.prog.get("bauwerk", {})
	var n := stufe()
	if n >= TEILE.size():
		tafel.text = "FERTIG!\nDanke an alle Bauarbeiter.\n+15 % Holzwert für immer\n[E] am Turm: hochklettern"
		return
	var need := bedarf(n)
	var t := "Abschnitt %d / %d: %s\n" % [n + 1, TEILE.size(), TEILE[n]]
	if float(b.get("bau", 0.0)) > 0.0:
		t += "Wird gebaut ... noch %d s\n" % ceili(float(b.bau))
	else:
		t += "Stämme  %d / %d\n" % [int(b.get("holz", 0)), int(need[0])]
		if int(need[1]) > 0:
			t += "Bretter  %d / %d%s\n" % [int(b.get("brett", 0)), int(need[1]), ("  (Säge: %d)" % int(b.saege)) if int(b.get("saege", 0)) > 0 else ""]
		if int(need[2]) > 0:
			t += "Holzkohle  %d / %d\n" % [int(b.get("kohle", 0)), int(need[2])]
	t += "Bonus jetzt: +%d %% Holzwert" % n
	tafel.text = t


func _anim(delta: float) -> void:
	anim_t += delta
	var b: Dictionary = main.prog.get("bauwerk", {})
	var n := stufe()
	var im_bau := n < TEILE.size() and float(b.get("bau", 0.0)) > 0.0
	if im_bau:  # Abschnitt wächst von unten nach oben
		wachsen = move_toward(wachsen, 1.0 - float(b.bau) / bauzeit(n), delta * 0.05)
		(teile[n] as Node3D).scale = Vector3(1.0, clampf(0.08 + 0.92 * wachsen, 0.08, 1.0), 1.0)
	feier_t = maxf(0.0, feier_t - delta)
	for a in arbeiter:  # hämmern beim Bauen, hüpfen beim Feiern, sonst Pause
		var an: Node3D = a.n
		if not an.visible:
			continue
		a.t += delta
		var arm: Node3D = a.arm
		var k: Node3D = a.k
		if feier_t > 0.0:
			k.position.y = absf(sin(a.t * 7.0)) * 0.4
			arm.rotation.x = 2.8
		elif im_bau:
			var s := absf(sin(a.t * 6.0))
			arm.rotation.x = 0.4 + s * 1.6  # plus ist nach vorn, sonst hämmern sie hinter dem Rücken
			k.position.y = 0.0
			if s < 0.06 and fmod(a.t, 1.0) < delta * 2.0:
				main.chips(an.global_position + an.global_basis * Vector3(0, 1.2, -0.6), Color(0.85, 0.7, 0.45), 3)
		else:
			arm.rotation.x = lerpf(arm.rotation.x, sin(a.t) * 0.1, minf(1.0, delta * 4.0))
			k.position.y = 0.0
	# Brettbock: Blatt dreht, der vordere Stamm wandert durch die Säge
	saege_vis = maxf(0.0, saege_vis - delta)
	blatt.rotation.x += (30.0 if saege_vis > 0.0 else 0.0) * delta
	for k in bock_nodes.size():
		var l: Node3D = bock_nodes[k]
		l.position = BOCK + (Vector3(0.0, 1.21, lerpf(0.7, -0.7, 1.0 - saege_vis / SAEGE_ZEIT)) if k == 0 else Vector3(-0.55 - (k - 1) * 0.53, 1.21, 0.0))
	# Kran: holt Bretter vom Stapel und hebt sie aufs Stockwerk im Bau (16 s Takt)
	if kran_arm.visible:
		var zyk := fmod(anim_t, 16.0) / 16.0 if im_bau or int(b.get("brett", 0)) > 0 else 0.0
		var w_hof := _kran_winkel(HOF)
		var w_turm := _kran_winkel(Vector3.ZERO)
		var ziel_y := hoehe(n) + (STOCK_H if n >= 1 and n <= 5 else 1.0) + 0.9
		var w := w_hof
		var tief := KRAN_H - 1.0
		if zyk < 0.15:
			tief = lerpf(6.0, KRAN_H - 1.0, zyk / 0.15)
		elif zyk < 0.3:
			tief = lerpf(KRAN_H - 1.0, 6.0, (zyk - 0.15) / 0.15)
		elif zyk < 0.5:
			tief = 6.0
			w = lerp_angle(w_hof, w_turm, smoothstep(0.3, 0.5, zyk))
		elif zyk < 0.65:
			w = w_turm
			tief = lerpf(6.0, KRAN_H - ziel_y, (zyk - 0.5) / 0.15)
		elif zyk < 0.8:
			w = w_turm
			tief = lerpf(KRAN_H - ziel_y, 6.0, (zyk - 0.65) / 0.15)
		else:
			tief = 6.0
			w = lerp_angle(w_turm, w_hof, smoothstep(0.8, 1.0, zyk))
		if zyk == 0.0:
			w = w_hof + sin(anim_t * 0.1) * 0.2
			tief = 6.0
		kran_arm.rotation.y = w
		seil.scale = Vector3(1, maxf(0.1, tief - 0.2), 1)
		last.position = Vector3(0, 0.2 - tief, -KATZE)
		last.visible = zyk > 0.15 and zyk < 0.65
	if fahne.is_visible_in_tree():
		fahne.rotation.y = sin(anim_t * 3.0) * 0.25
	if fernrohr.is_visible_in_tree() and not rohr_an:
		fernrohr.rotation.y = sin(anim_t * 0.3) * 0.8


func _kran_winkel(ziel: Vector3) -> float:
	var d := ziel - KRAN
	return atan2(-d.x, -d.z)


# ---------------------------------------------------------------- Ausblick: Fahnen der besuchten Zonen

## Boden, auf dem man oben steht (0 = noch nichts zum Hochklettern)
func deck() -> float:
	var n := stufe()
	return DECK_Y if n >= 7 else (hoehe(n) if n >= 2 else 0.0)


## So viele Zonen sieht man von der jetzigen Höhe
func sicht() -> int:
	var n := stufe()
	return main.unlocked_zone if n >= 7 else mini(main.unlocked_zone, maxi(0, n - 1) * ZONEN_JE_STOCK)


func _ausblick(delta: float) -> void:
	var da := oben()
	if not da:
		if fahnen and fahnen.visible:
			fahnen.visible = false
		return
	var n := sicht()
	if fahnen == null or fahnen_nr != n * 100 + stufe():
		_fahnen_bauen(n)
	if not fahnen.visible:
		fahnen.visible = true
		for i in fahnen.get_child_count():  # eine nach der anderen steigt aus dem Wald
			var f: Node3D = fahnen.get_child(i)
			f.position.y = -45.0
			var tw := f.create_tween()
			tw.tween_interval(0.12 * i)
			tw.tween_property(f, "position:y", float(f.get_meta("y")), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var t := Time.get_ticks_msec() * 0.001
	for i in fahnen.get_child_count():
		(fahnen.get_child(i).get_child(1) as Node3D).rotation.y = sin(t * 1.6 + i) * 0.22


func _fahnen_bauen(n: int) -> void:
	if fahnen:
		fahnen.queue_free()
	fahnen_nr = n * 100 + stufe()
	fahnen = Node3D.new()
	fahnen.set_meta("baustelle", true)
	fahnen.visible = false
	main.add_child(fahnen)
	fahnen.global_position = main._flat(node.global_position)
	var winkel := []
	var bandstoff := StandardMaterial3D.new()
	bandstoff.albedo_color = Color(0.2, 0.11, 0.05)
	bandstoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bandstoff.disable_fog = true
	for z in range(1, n + 1):
		var tor: Node = main.draussen.wald.tor if main.draussen else null  # Update 160: die Tore stehen in zonentor.gd
		var zu: Vector3 = main._flat((tor.ort(z, z % main.TRAILS).origin if tor and tor.ART.has(z) else main.CENTER + Vector3(sin(z * 2.4), 0, cos(z * 2.4)) * 300.0) - node.global_position)
		var w := atan2(zu.x, zu.z)
		for versuch in 60:  # Fahnen dürfen sich nicht verdecken: ein kleines Stück zur Seite
			if not winkel.any(func(a): return absf(wrapf(a - w, -PI, PI)) < 0.21):
				break
			w += 0.105 * (versuch + 1) * (1 if versuch % 2 else -1)
		winkel.append(w)
		var f := Node3D.new()
		var y := maxf(deck(), 13.0) - 6.0 + (z % 3) * 1.8  # auf Augenhöhe, unter dem Dach zu sehen
		f.position = Vector3(sin(w), 0, cos(w)) * FAHNEN_WEIT + Vector3(0, y, 0)
		f.set_meta("y", y)
		f.rotation.y = w  # Vorderseite (-Z) zum Turm
		f.scale = Vector3.ONE * 1.25
		fahnen.add_child(f)
		for t in ["ZonenMast", "ZonenFahne"]:
			var mi := MeshInstance3D.new()
			mi.mesh = main.glb_mesh("res://models/funde.glb", t)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			f.add_child(mi)
		var tuch: MeshInstance3D = f.get_child(1)
		tuch.position = Vector3(0.3, 12.7, 0)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.from_hsv(fmod(z * 0.381 + 0.62, 1.0), 0.72, 0.95)  # Nachbarn sehen klar verschieden aus
		m.disable_fog = true
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tuch.material_override = m
		for e in [[str(z), 3.5, -2.0, 130, 0.028], [str(main.ZONES[z].get("name", "")), 0.8, -7.4, 90, 0.017]]:
			var l := Label3D.new()
			l.font = main.font_bold
			l.text = e[0]
			l.font_size = e[3]
			l.pixel_size = e[4]
			l.outline_size = 26
			l.modulate = Color(1, 0.97, 0.88)
			l.outline_modulate = Color(0.22, 0.12, 0.05)
			l.position = Vector3(float(e[1]), float(e[2]), -0.4)
			if e[1] < 3.0:  # Zonen-Name: beginnt neben dem Mast, dunkles Band dahinter
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				var breit: float = main.font_bold.get_string_size(tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 90).x * 0.017
				var band := MeshInstance3D.new()
				band.mesh = BoxMesh.new()
				band.mesh.size = Vector3(breit + 0.8, 2.1, 0.1)
				band.position = Vector3(0.8 + breit * 0.5, e[2], -0.2)
				band.material_override = bandstoff
				band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				tuch.add_child(band)
			l.rotation.y = PI
			tuch.add_child(l)


# ---------------------------------------------------------------- [E], Karte, Ausblick

func _schaut(wo: Vector3, reich: float, genau := 0.85) -> bool:
	var lp = main.local_player
	if node == null or lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	var ziel: Vector3 = node.global_transform * wo
	if lp.global_position.distance_to(ziel) > reich:
		return false
	return main.interact.blick(ziel, self) > genau


func oben() -> bool:
	var lp = main.local_player
	if lp == null or node == null or deck() <= 0.0:
		return false
	var l: Vector3 = node.global_transform.affine_inverse() * lp.global_position
	return l.y > deck() - 0.5 and absf(l.x) < 4.6 and absf(l.z) < 4.6


func target(pos: Vector3) -> Array:
	if node == null:
		return []
	var pt: Array = park.target(pos) if park else []
	if not pt.is_empty():
		return pt
	var wt: Array = wett.target(pos) if wett else []
	if not wt.is_empty():
		return wt
	if oben():
		return ["bw", "rohr"] if stufe() >= 7 and _schaut(FERNROHR + Vector3(0, 1.3, 0), 3.0, 0.8) else ["bw", "runter"]
	if _schaut(TAFEL + Vector3(0, 1.7, 0), 4.5, 0.8) and not fertig():
		return ["bw", "liefern"]
	if stufe() >= 2 and _schaut(Vector3(0, 2.0, 0), 9.0, 0.6) and main._flat(pos).distance_to(main._flat(node.global_position)) < 7.0:
		return ["bw", "hoch"]
	return []


func prompt(t: Array) -> String:
	match str(t[1]):
		"liefern":
			return "[E] Material liefern (Stämme, Holzkohle)"
		"hoch":
			return "[E] Auf den Turm klettern"
		"runter":
			return "[E] Runterklettern"
		"rohr":
			return "[E] Fernrohr absetzen" if rohr_an else "[E] Durchs Fernrohr schauen"
		"park":
			return park.prompt(t)
		"wett":
			return wett.prompt(t)
	return ""


func use(t: Array) -> void:
	var lp = main.local_player
	match str(t[1]):
		"liefern":
			req_liefern.rpc_id(1)
		"hoch":
			lp.position = node.global_transform * Vector3(0, deck() + 0.3, 1.2)
			lp.velocity = Vector3.ZERO
			main.play_sfx("step_holz", null, 0.0, 1.0)
			if sicht() < main.unlocked_zone:
				main.notify_local("Du siehst die Fahnen von %d Zonen. Baut den Turm höher, dann werden es mehr." % sicht())
			else:
				main.notify_local("Was für ein Ausblick! Jede Fahne steht über einer Zone, die ihr schon kennt.")
		"runter":
			rohr_an = false
			lp.position = node.global_transform * Vector3(0, 0.5, -5.0)
			lp.velocity = Vector3.ZERO
		"rohr":
			rohr_an = not rohr_an
			rohr_pos = lp.global_position
			if rohr_an and not lp.first_person:
				lp.toggle_view()
		"park":
			park.use(t)
		"wett":
			wett.use(t)


## Fernrohr: Blick 5x näher, endet beim Weggehen
func _fernrohr(delta: float) -> void:
	var lp = main.local_player
	if lp == null or lp.cam == null:
		return
	if rohr_an and (lp.global_position.distance_to(rohr_pos) > 1.2 or main.overlay_kind != ""):
		rohr_an = false
	var basis: float = lp.sichtfeld()
	if rohr_an:
		rohr_zoom = true
		lp.cam.fov = lerpf(lp.cam.fov, basis / 5.0, minf(1.0, delta * 4.0))
		fernrohr.global_rotation.y = float(lp.yaw)
	elif rohr_zoom:  # nur zurückstellen, was das Fernrohr verstellt hat
		lp.cam.fov = lerpf(lp.cam.fov, basis, minf(1.0, delta * 6.0))
		if lp.cam.fov > basis - 0.6:
			lp.cam.fov = basis
			rohr_zoom = false


func _karte() -> void:
	if main.stationen == null:
		return
	var s := ""
	var wo := Vector3.ZERO
	if _schaut(TAFEL + Vector3(0, 1.7, 0), 9.0):
		var n := stufe()
		s = "[b]Aussichtsturm[/b]  ·  das große Team-Bauwerk"
		if n < TEILE.size():
			s += "\nJetzt: [b]%s[/b] (%d von %d)." % [TEILE[n], n + 1, TEILE.size()]
			var fehlt := _fehlt_text()
			s += ("\nEs fehlen: " + fehlt) if fehlt != "" and float(bw().bau) <= 0.0 else "\nDie Arbeiter bauen gerade."
			s += "\n[color=#6b4a1e][E] liefert Holz vom Rücken und aus dem Lager.[/color]"
		s += "\nHolzwert für immer: jetzt [b]+%d %%[/b], ganzer Turm +15 %%" % int(round((geld_mult() / (park.geld_mult() if park else 1.0) - 1.0) * 100.0))
		wo = TAFEL + Vector3(-2.0, 2.2, 0)
	elif stufe() >= 7 and oben() and _schaut(FERNROHR + Vector3(0, 1.3, 0), 3.0, 0.8):
		s = "[b]Fernrohr[/b]  ·  5x näher\n[E] durchschauen, weggehen beendet."
		wo = FERNROHR + Vector3(0, 1.8, 0)
	if s != "":
		main.stationen.fremd = [node.global_transform * wo, main.icon_tex("st_werkbank"), s]


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("bauwerk")
	var ws: int = main.wood_store
	var kohle_alt := int(main.inv.get(1, {}).get("kohle", 0))
	main.prog.erase("bauwerk")
	if absf(geld_mult() / park.geld_mult() - 1.0) > 0.0001:
		f.append("bauwerk mult leer")
	main.wood_store = 100
	var r := liefern(1, false)  # Fundament: 60 Stämme, keine Bretter, keine Kohle
	if int(r[0]) != 60 or main.wood_store != 40 or float(bw().bau) <= 0.0:
		f.append("bauwerk liefern %s %d %.1f" % [r, main.wood_store, float(bw().bau)])
	_host_tick(bauzeit(0) + 0.1)
	if stufe() != 1 or absf(geld_mult() / park.geld_mult() - 1.01) > 0.0001:
		f.append("bauwerk stufe %d" % stufe())
	main.wood_store = 200  # 1. Stockwerk: 110 Stämme + 30 Bretter (15 Stämme) + 4 Kohle
	if not main.inv.has(1):
		main.inv[1] = {}
	main.inv[1]["kohle"] = 10
	r = liefern(1, false)
	if int(r[0]) != 125 or int(r[1]) != 4 or int(bw().saege) != 15 or int(main.inv[1].kohle) != 6:
		f.append("bauwerk liefern2 %s %d" % [r, int(bw().saege)])
	for k in 16:
		_host_tick(SAEGE_ZEIT + 0.01)
	if int(bw().brett) != 30 or float(bw().bau) <= 0.0:
		f.append("bauwerk saege %d %.1f" % [int(bw().brett), float(bw().bau)])
	bw().stufe = 1
	if deck() != 0.0:
		f.append("bauwerk deck 1")
	bw().stufe = 3
	if absf(deck() - hoehe(3)) > 0.001 or sicht() != mini(main.unlocked_zone, 6):
		f.append("bauwerk sicht %d" % sicht())
	bw().stufe = TEILE.size()
	if sicht() != main.unlocked_zone:
		f.append("bauwerk sicht oben")
	if absf(geld_mult() / park.geld_mult() - 1.15) > 0.0001 or not liefern(1, false) == [0, 0]:
		f.append("bauwerk fertig %.3f" % geld_mult())
	f.append_array(wett.selbsttest())
	f.append_array(park.selbsttest())
	if alt == null:
		main.prog.erase("bauwerk")
	else:
		main.prog["bauwerk"] = alt
	main.wood_store = ws
	main.inv[1]["kohle"] = kohle_alt
	sig = ""
	return f


func pruef() -> Array:
	return main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)


## --u123: Kontrollbild-Posen (der Haupt-Thread macht die Bilder)
func posen() -> void:
	var ma = main
	var tn: Node3D = node
	var bau := func(n: int, bau_rest: float) -> void:
		ma.prog["bauwerk"] = {"stufe": n, "holz": 40, "brett": 20, "kohle": 2, "saege": 2, "bau": bau_rest, "wer": {}}
		sig = ""
	ma.shot_posen.append(["turm_baustelle", func():
		bau.call(3, 30.0)
		ma._pose(tn.global_transform * Vector3(-2.0, 0.5, -20.0), tn.global_transform * Vector3(0, 7.0, 0), 0.15)])
	ma.shot_posen.append(["turm_hof", func():
		bau.call(2, 0.0)
		saege_vis = 1.2
		ma._pose(tn.global_transform * Vector3(-1.0, 0.5, -12.5), tn.global_transform * Vector3(-0.5, 1.0, -6.5), -0.15)])
	ma.shot_posen.append(["turm_arbeiter", func():
		bau.call(4, 50.0)
		ma._pose(tn.global_transform * Vector3(-9.0, hoehe(4) + 2.0, -9.0), tn.global_transform * Vector3(0, hoehe(4) + 1.5, 0), -0.1)])
	ma.shot_posen.append(["turm_feier", func():
		bau.call(6, 0.0)
		meilenstein_fx(5)
		ma._pose(tn.global_transform * Vector3(0.0, 0.5, -26.0), tn.global_transform * Vector3(0, 12.0, 0), 0.3)])
	ma.shot_posen.append(["turm_fertig", func():
		bau.call(8, 0.0)
		ma._pose(tn.global_transform * Vector3(4.0, 0.5, -30.0), tn.global_transform * Vector3(0, 11.0, 0), 0.3)])
	ma.shot_posen.append(["turm_ausblick", func():
		bau.call(8, 0.0)
		await get_tree().create_timer(0.3).timeout
		ma._pose(tn.global_transform * Vector3(0, DECK_Y + 0.3, 1.5), tn.global_transform * Vector3(0, DECK_Y - 4.0, -30.0), -0.1)])
	wett.posen()
	park.posen()


## --u123check: Überschneidungen ausgeben
func check() -> void:
	await get_tree().create_timer(13.0).timeout
	for z in pruef():
		print("U123CHECK turm ", z.get_path(), " ", z.global_position)
	for z in wett.pruef():
		print("U123CHECK wett ", z.get_path(), " ", z.global_position)
	for z in park.pruef():
		print("U123CHECK park ", z.get_path(), " ", z.global_position)
	var b := belegt()
	for e in b:  # Bäume im Platz?
		for i in baeume(e[0], e[1]):
			print("U123CHECK baum in ", e[0].name, " ", main.t_pos[i])
	for i in b.size():
		for j in range(i + 1, b.size()):
			if ((b[i][0] as Node3D).global_transform * (b[i][1] as AABB)).intersects((b[j][0] as Node3D).global_transform * (b[j][1] as AABB)):
				print("U123CHECK überlappt ", b[i][0].name, " ", b[j][0].name)
	print("U123CHECK platz turm ", node.global_position, " park ", park.node.global_position, " wett ", wett.node.global_position, " mitte ", main.CENTER)
	print("U123CHECK fertig")
