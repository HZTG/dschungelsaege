extends Node
## C7 Störenfriede (Adrian: nervig und lustig, NIE gefährlich; keine Überfälle/Fallen/gefährlichen Tiere):
## - Wildschwein-Ferkel (ab Zone 2): schnüffeln liegende Stämme an oder rempeln dich, ein Stamm fällt vom Rucksack,
##   und sie rollen ihn quiekend mit der Schnauze davon. Nach ein paar Metern lassen sie ihn liegen.
## - Freche Tukane (ab Zone 3): landen auf deinem Rucksack und picken Späne vom obersten Stamm (er ist dann etwas weniger wert).
## - Die Bande vom Affen-König (ab Zone 4, öfter wenn der König beleidigt ist): Polonaise mit Krone, tanzt um dich herum
##   und jongliert dir Stämme vom Rücken. Wenn sie abzieht, liegen die Stämme verstreut herum.
## Gegenmittel = Affen-Stand (affen.gd): Lärm-Topf verscheucht alle in 14 m, Spritze macht einen nass, Bananen-Köder lockt alle an.
## Totem der Affen-Abwehr (totems.gd) hält alle fern. Im Camp und nachts ist Ruhe. Später im Spiel kommen sie öfter und in größeren Gruppen.
## Host rechnet (Liste "alle"), Clients bekommen 10x pro Sekunde Art/Position/Zustand und animieren selbst.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/stoerer.glb"   # art/c7.py
const ARTEN := ["ferkel", "tukan", "bande"]
const AB_ZONE := {"ferkel": 2, "tukan": 3, "bande": 4}
const NAME := {"ferkel": "Ferkel", "tukan": "Tukan", "bande": "Affenbande"}
const CAMP_RUHE := 74.0          # so weit ums Camp ist Ruhe
const SPAN_ANTEIL := 0.08        # ein Pick nimmt 8 % vom obersten Stamm
enum { HIN, AKTION, FLUCHT, MAMPF, NASS }

var alle := {}                   # Host: id -> Dictionary
var vis := {}                    # alle Rechner: id -> {node, art, parts, st, pos, log, t}
var next_id := 1
var spawn_acc := 40.0
var tick_acc := 0.0
var send_acc := 0.0
var aus := false                 # Selbsttest/Kontrollbilder: kein Zufalls-Spawn


# ---------------------------------------------------------------- Host

func _process(delta: float) -> void:
	if not main.in_game:
		return
	if multiplayer.multiplayer_peer != null and multiplayer.is_server():
		tick_acc += delta
		if tick_acc >= 0.1:
			host_tick(tick_acc)
			tick_acc = 0.0
		send_acc += delta
		if send_acc >= 0.1:
			send_acc = 0.0
			_senden()
	if not headless:
		_animieren(delta)


func intervall() -> float:
	return maxf(40.0, 170.0 - main.unlocked_zone * 14.0)  # Zone 2: 142 s ... ab Zone 10: alle 40 s


func max_anzahl() -> int:
	return mini(2 + main.unlocked_zone / 3, 6)


func host_tick(dt: float) -> void:
	if not aus and not main.prog.is_empty():
		spawn_acc -= dt
		if spawn_acc <= 0.0:
			spawn_acc = intervall() * randf_range(0.7, 1.3)
			if not main.is_night():
				_spawn_zufall()
	var koeder: Array = main.affen.koeder if main.affen else []
	for id in alle.keys():
		if alle.has(id):
			_schritt(alle[id], dt, koeder)


func _gruppen() -> int:
	var n := 0
	for id in alle:
		if alle[id].art != "bande" or int(alle[id].k) == 0:
			n += 1
	return n


func _ruhe(p: Vector3) -> bool:
	return main._flat(p).distance_to(main._flat(main.CENTER)) < CAMP_RUHE or (main.totems and main.totems.abwehr(p))


## Dieser Spieler will gerade nicht geärgert werden (im Camp, am Totem oder im ruhigen Modus)
func _ruhe_fuer(p: Node3D) -> bool:
	return _ruhe(p.global_position) or main.funktionen.affenbande.mag_ruhe(p.peer_id)


func _spawn_zufall() -> void:
	if _gruppen() >= max_anzahl() or main.players_node == null:
		return
	var pls: Array = main.players_node.get_children().filter(func(p): return not _ruhe_fuer(p))
	if pls.is_empty():
		return
	var p = pls.pick_random()
	var moegl := []
	for a in ARTEN:
		if main.unlocked_zone >= int(AB_ZONE[a]):
			moegl.append(a)
	if moegl.is_empty():
		return
	var a: String = moegl.pick_random()
	if a == "bande" and (_bande_da() or randf() > (0.7 if main.kg_gunst() == 0 else 0.35)):
		a = "ferkel"
	if main.ereignisse.darf("stoerer:" + a) and spawn(a, p.peer_id) == 0:
		main.ereignisse.doch_nicht("stoerer:" + a)


func _bande_da() -> bool:
	for id in alle:
		if alle[id].art == "bande":
			return true
	return false


## Host: Störenfried(e) auf Spieler peer ansetzen. Gibt die Anzahl zurück (0 = passt gerade nicht).
func spawn(art: String, peer: int) -> int:
	var p = main._player(peer)
	if p == null:
		return 0
	var c: int = int(main.carry.get(peer, 0))
	var drop := -1
	if art == "ferkel":
		drop = _freier_stamm(p.global_position)
		if drop < 0 and c <= 0:
			return 0
	elif (art == "tukan" and c <= 0) or (art == "bande" and c < 2):
		return 0
	var w := randf() * TAU
	var start: Vector3 = main._flat(p.global_position) + Vector3(cos(w), 0, sin(w)) * 20.0
	var z: int = main.unlocked_zone
	var anzahl := 1
	if art == "ferkel":
		anzahl = 1 + int(z >= 5) + int(z >= 8)
	elif art == "bande":
		anzahl = mini(3 + z / 4, 6)
	var chef := next_id
	for k in anzahl:
		var e := {"id": next_id, "art": art, "pos": start + Vector3(cos(w), 0, sin(w)) * k * 1.3, "st": HIN, "t": 0.0, "opfer": peer,
			"log": [], "drop": drop, "n": 0, "k": k, "chef": chef, "von": Vector3.ZERO, "y": 0.0, "dauer": 0.0}
		if art == "tukan":
			e.y = 6.0
			e.n = mini(2 + z / 4, 5)
		alle[next_id] = e
		next_id += 1
	return anzahl


func _freier_stamm(von: Vector3) -> int:
	var best := -1
	var bd := 25.0
	for id in main.drops:
		if str(main.drops[id].type) != "holz":
			continue
		var dp: Vector3 = main._flat(main.drops[id].node.global_position)
		var d: float = dp.distance_to(main._flat(von))
		if d < bd and d > 4.0 and not _ruhe(dp):
			bd = d
			best = id
	return best


func _gehe(e: Dictionary, ziel: Vector3, speed: float, dt: float) -> float:
	var to: Vector3 = main._flat(ziel) - main._flat(e.pos)
	var d := to.length()
	if d > 0.01:
		if str(e.get("art", "")) == "tukan":
			e.pos = main._flat(e.pos) + to / d * minf(d, speed * dt)
		else:  # Update 132: um Häuser herum
			e.pos = main._flat(main.lplan.schritt(e, main._flat(e.pos), main._flat(ziel), speed * dt, dt))
	return d


func _schritt(e: Dictionary, dt: float, koeder: Array) -> void:
	e.t = float(e.t) + dt
	var p = main._player(int(e.opfer))
	# Bananen-Köder schlägt alles (außer schon satt / auf der Flucht)
	if e.st == HIN or e.st == AKTION:
		for k in koeder:
			if main._flat(k.pos).distance_to(main._flat(e.pos)) < main.affen.KOEDER_R:
				_ablegen(e)
				e.st = MAMPF
				e.von = k.pos
				e.t = 0.0
				break
	if (e.st == HIN or e.st == AKTION) and (_ruhe(e.pos) or (p != null and (main.funktionen.affenbande.mag_ruhe(p.peer_id) or main.totems and main.totems.abwehr(p.global_position)))):
		schreck(e, e.pos + Vector3(1, 0, 0), "schreck")
	match e.st:
		HIN:
			_hin(e, p, dt)
		AKTION:
			_aktion(e, p, dt)
		MAMPF:
			var da := false
			for k in koeder:
				if (k.pos as Vector3).distance_to(e.von) < 0.5:
					da = true
			var a: float = int(e.id) * 2.1
			_gehe(e, e.von + Vector3(cos(a), 0, sin(a)) * 1.1, 4.0, dt)
			e.y = maxf(0.0, float(e.y) - dt * 6.0)
			if not da:
				_flucht(e, e.von, "satt")
		NASS:
			if float(e.t) > 1.6:
				_flucht(e, e.von, "")
		FLUCHT:
			var weg: Vector3 = main._flat(e.pos) - main._flat(e.von)
			weg = weg.normalized() if weg.length() > 0.1 else Vector3.RIGHT
			var sp: float = {"ferkel": 7.5, "tukan": 11.0, "bande": 6.5}[e.art]
			_gehe(e, main._flat(e.pos) + weg * 6.0, sp, dt)
			if e.art == "tukan":
				e.y = float(e.y) + dt * 3.0
			if float(e.t) > 4.5:
				_ablegen(e)
				alle.erase(e.id)


func _hin(e: Dictionary, p, dt: float) -> void:
	if p == null or float(e.t) > 40.0:
		_flucht(e, e.pos, "")
		return
	var pp: Vector3 = main._flat(p.global_position)
	match e.art:
		"tukan":
			var d := _gehe(e, pp, 9.0, dt)
			e.y = clampf(d * 0.25, 1.8, 6.0)
			if d < 0.6:
				e.st = AKTION
				e.t = 0.0
				_tell(e.opfer, "Ein Tukan sitzt auf deinem Rucksack und pickt Späne vom Holz! Krachmacher oder Spritze!")
				fx.rpc(e.id, "krah")
		"ferkel":
			if int(e.drop) >= 0 and main.drops.has(int(e.drop)):
				var dp: Vector3 = main.drops[int(e.drop)].node.global_position
				if _gehe(e, dp - (dp - main._flat(e.pos)).normalized() * 0.6 * int(e.k), 4.5, dt) < 0.9 and int(e.k) == 0:
					e.log = [int(main.drop_zone.get(int(e.drop), 0)), float(main.drop_val.get(int(e.drop), 10.0))]
					main.drop_val.erase(int(e.drop))
					main.drop_zone.erase(int(e.drop))
					main.remove_drop.rpc(int(e.drop))
					_rollen(e, pp)
			elif int(e.k) == 0:
				e.drop = -1
				if int(main.carry.get(int(e.opfer), 0)) <= 0:
					_flucht(e, pp, "")
				elif _gehe(e, pp, 5.0, dt) < 1.3:
					e.log = _klau(int(e.opfer))
					_tell(e.opfer, "Ein Ferkel hat dich angerempelt! Es rollt deinen Stamm davon. Hinterher oder Krachmacher!")
					_rollen(e, pp)
			else:
				_folge_chef(e, dt, 4.5)
		"bande":
			if int(e.k) == 0:
				if _gehe(e, pp, 4.2, dt) < 3.2:
					for id in alle:
						if alle[id].art == "bande" and int(alle[id].chef) == int(e.chef) and alle[id].st == HIN:
							alle[id].st = AKTION
							alle[id].t = 0.0
							alle[id].dauer = 18.0 + main.unlocked_zone
					_tell(e.opfer, "Die Bande vom Affenkönig tanzt um dich herum und jongliert mit deinem Holz! Krachmacher oder Köder hilft.")
					fx.rpc(e.id, "kicher")
			else:
				_folge_chef(e, dt, 4.6)


## Polonaise: jeder läuft hinter dem Vordermann her
func _folge_chef(e: Dictionary, dt: float, sp: float) -> void:
	var vor = alle.get(int(e.id) - 1)
	if vor == null or int(vor.chef) != int(e.chef):
		vor = alle.get(int(e.chef))
	if vor == null:
		_flucht(e, e.pos, "")
		return
	var to: Vector3 = main._flat(e.pos) - main._flat(vor.pos)
	_gehe(e, main._flat(vor.pos) + (to.normalized() if to.length() > 0.1 else Vector3.BACK) * 1.2, sp, dt)


func _rollen(e: Dictionary, weg_von: Vector3) -> void:
	e.st = AKTION
	e.t = 0.0
	e.dauer = 5.0 + main.unlocked_zone * 0.5
	e.von = weg_von
	fx.rpc(e.id, "quiek")


func _aktion(e: Dictionary, p, dt: float) -> void:
	match e.art:
		"tukan":
			if p == null or int(main.carry.get(int(e.opfer), 0)) <= 0:
				_flucht(e, e.pos, "")
				return
			e.pos = main._flat(p.global_position) + p.global_basis.z * 0.3
			e.y = 1.75
			if float(e.t) > 1.5:
				e.t = 0.0
				_picken(int(e.opfer))
				fx.rpc(e.id, "pick")
				e.n = int(e.n) - 1
				if int(e.n) <= 0:
					_flucht(e, e.pos + Vector3(0, 0, 1), "span")
		"ferkel":
			if int(e.k) == 0:
				var weg: Vector3 = main._flat(e.pos) - main._flat(e.von)
				weg = weg.normalized() if weg.length() > 0.1 else Vector3.FORWARD
				_gehe(e, main._flat(e.pos) + weg * 6.0, 2.4, dt)
				if float(e.t) > float(e.dauer):
					_ablegen(e)
					_flucht(e, e.von, "")
			else:
				_folge_chef(e, dt, 4.0)
				var chef = alle.get(int(e.chef))
				if chef == null or chef.st != AKTION:
					_flucht(e, e.pos, "")
		"bande":
			if p == null:
				_flucht(e, e.pos, "")
				return
			var n := 0
			for id in alle:
				if alle[id].art == "bande" and int(alle[id].chef) == int(e.chef):
					n += 1
			var w := float(e.t) * 0.9 + int(e.k) * TAU / maxf(1.0, n)
			_gehe(e, main._flat(p.global_position) + Vector3(cos(w), 0, sin(w)) * 2.8, 6.0, dt)
			# alle 3 s klaut einer (reihum) einen Stamm vom Rücken und jongliert ihn
			var takt := int(float(e.t) / 3.0)
			if e.log.is_empty() and takt > int(e.n) and takt % n == int(e.k) and int(main.carry.get(int(e.opfer), 0)) > 0:
				e.log = _klau(int(e.opfer))
				fx.rpc(e.id, "jongl")
			e.n = takt
			if float(e.t) > float(e.dauer):
				_flucht(e, p.global_position, "abzug")


func _klau(peer: int) -> Array:
	var lst: Array = main.carry_list.get(peer, [])
	if lst.is_empty():
		return []
	var lg: Array = lst.pop_back()
	main._set_carry_list(peer, lst)
	return [int(lg[0]), float(lg[1])]


func _picken(peer: int) -> void:
	var lst: Array = main.carry_list.get(peer, [])
	if lst.is_empty():
		return
	var lg: Array = lst[lst.size() - 1]
	lst[lst.size() - 1] = [lg[0], float(lg[1]) * (1.0 - SPAN_ANTEIL)]
	main._set_carry_list(peer, lst)


## Stamm wieder hinlegen (er liegt dann da, wo der Störenfried gerade ist)
func _ablegen(e: Dictionary) -> void:
	if e.log.is_empty():
		return
	main._server_spawn_drop(main._flat(e.pos) + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5)), "holz", float(e.log[1]), int(e.log[0]))
	e.log = []


func _flucht(e: Dictionary, von: Vector3, art: String) -> void:
	e.st = FLUCHT
	e.t = 0.0
	e.von = main._flat(von)
	if art != "":
		fx.rpc(e.id, art)


## Host: erschrecken (Topf, Totem). Lässt das Holz fallen und rennt weg.
func schreck(e: Dictionary, von: Vector3, art: String) -> void:
	_ablegen(e)
	_flucht(e, von, art)


## Host: Hook aus affen.req_einsatz. Gibt die Anzahl der getroffenen Störenfriede zurück.
func einsatz(tool: String, von: Vector3, ziel: Vector3) -> int:
	var n := 0
	match tool:
		"topf":
			for id in alle.keys():
				var e: Dictionary = alle[id]
				if e.st != FLUCHT and main._flat(e.pos).distance_to(main._flat(von)) < main.affen.TOPF_R:
					schreck(e, von, "ohren")
					n += 1
		"spritze":
			var best := -1
			var bd := 3.5
			for id in alle:
				var e: Dictionary = alle[id]
				var d: float = (e.pos + Vector3(0, float(e.y) + 0.5, 0)).distance_to(ziel)
				if e.st != FLUCHT and d < bd and main._flat(e.pos).distance_to(main._flat(von)) < main.affen.SPRITZE_R + 3.0:
					bd = d
					best = id
			if best >= 0:
				var e: Dictionary = alle[best]
				_ablegen(e)
				e.st = NASS
				e.t = 0.0
				e.von = main._flat(von)
				fx.rpc(best, "nass")
				n = 1
	return n


func _tell(peer, msg: String) -> void:
	main._tell(int(peer), msg)


func _senden() -> void:
	var ids := PackedInt32Array()
	var pos := PackedVector3Array()
	var st := PackedByteArray()
	for id in alle:
		var e: Dictionary = alle[id]
		ids.append(id)
		pos.append(main._flat(e.pos) + Vector3(0, float(e.y), 0))
		st.append(int(e.st) + (8 if not e.log.is_empty() else 0) + ARTEN.find(e.art) * 16 + (64 if int(e.k) == 0 else 0))
	if ids.is_empty() and vis.is_empty():
		return
	sync.rpc(ids, pos, st)


# ---------------------------------------------------------------- Anzeige (alle)

@rpc("authority", "call_local", "unreliable_ordered")
func sync(ids: PackedInt32Array, pos: PackedVector3Array, st: PackedByteArray) -> void:
	if headless:
		return
	var da := {}
	for i in mini(ids.size(), mini(pos.size(), st.size())):
		var id := ids[i]
		da[id] = true
		var art: String = ARTEN[clampi((st[i] >> 4) & 3, 0, 2)]
		if not vis.has(id):
			vis[id] = _bauen(art, (st[i] & 64) == 64)
			vis[id].node.position = pos[i]
		var v: Dictionary = vis[id]
		v.ziel = pos[i]
		v.st = st[i] & 7
		v.log.visible = (st[i] & 8) == 8
	for id in vis.keys():
		if not da.has(id):
			(vis[id].node as Node3D).queue_free()
			vis.erase(id)


func _mi(mesh: String, parent: Node3D, pos := Vector3.ZERO, file := GLB) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = main.glb_mesh(file, mesh)
	m.position = pos
	parent.add_child(m)
	return m


func _bauen(art: String, chef: bool) -> Dictionary:
	var n := Node3D.new()
	main.add_child(n)
	var body := Node3D.new()
	n.add_child(body)
	var p := {}
	match art:
		"tukan":
			p.k = _mi("Tukan", body)
			p.fl = _mi("TukanFluegelL", body, Vector3(0.11, 0.42, 0))
			p.fr = _mi("TukanFluegelR", body, Vector3(-0.11, 0.42, 0))
			body.scale = Vector3.ONE * 1.3
		"ferkel":
			p.k = _mi("Ferkel", body)
			p.kopf = _mi("FerkelKopf", body, Vector3(0, 0.42, -0.3))
			p.sw = _mi("FerkelSchwanz", body, Vector3(0, 0.48, 0.3))
			p.beine = []
			for b in [Vector3(0.12, 0.25, -0.2), Vector3(-0.12, 0.25, 0.2), Vector3(-0.12, 0.25, -0.2), Vector3(0.12, 0.25, 0.2)]:
				p.beine.append(_mi("FerkelBein", body, b))
		"bande":
			for pn in ["AffeKoerper", "AffeKopf", "AffeArmL", "AffeArmR", "AffeBeinL", "AffeBeinR", "AffeSchwanz"]:
				p[pn] = _mi(pn, body, main.glb_pos("res://models/affe.glb", pn), "res://models/affe.glb")
			if chef:
				_mi("BandenKrone", p.AffeKopf, Vector3(0, 0.5, 0))
				body.scale = Vector3.ONE * 1.12
	# Stamm: Ferkel rollt ihn vor sich her, Affen halten ihn über dem Kopf, Tukane haben einen Span im Schnabel
	var log := Node3D.new()
	body.add_child(log)
	var lm := MeshInstance3D.new()
	if art == "tukan":
		lm.mesh = main.glb_mesh(GLB, "Span")
		log.position = Vector3(0, 0.48, -0.7)
	else:
		lm.mesh = main.log_mesh
		lm.material_override = main.log_mat_z(main.unlocked_zone)
		lm.rotation.z = PI / 2
		log.position = Vector3(0, 0.28, -0.75) if art == "ferkel" else Vector3(0, 2.15, 0)
	log.add_child(lm)
	log.visible = false
	if art != "tukan":
		main.laufregel.dazu(n, 1.25, {"huepft": art == "ferkel"})
	return {"node": n, "body": body, "art": art, "p": p, "st": HIN, "ziel": Vector3.ZERO, "log": log, "t": randf() * 5.0, "rk": "", "rk_t": 0.0}


@rpc("authority", "call_local", "reliable")
func fx(id: int, art: String) -> void:
	if headless or not vis.has(id):
		return
	var v: Dictionary = vis[id]
	v.rk = art
	v.rk_t = 0.0
	var p: Vector3 = (v.node as Node3D).global_position + Vector3(0, 0.6, 0)
	match art:
		"quiek", "ohren", "schreck":
			main.play_sfx("quiek" if v.art == "ferkel" else ("bird" if v.art == "tukan" else "kicher"), p, 0.0, randf_range(0.9, 1.2))
		"krah":
			main.play_sfx("bird", p, 2.0, 0.55)
		"pick":
			main.chips(p + Vector3(0, 0.2, 0), Color(0.85, 0.65, 0.4), 8)
			main.play_sfx("klack", p, -6.0, 2.2)
		"nass":
			main.chips(p, Color(0.45, 0.7, 1.0), 14)
			main.play_sfx("quiek" if v.art == "ferkel" else "kicher", p, -2.0, 1.4)
		"jongl", "kicher", "abzug":
			main.play_sfx("kicher", p, -2.0, randf_range(1.0, 1.3))
		"satt":
			main.play_sfx("grunz" if v.art == "ferkel" else "kicher", p, -4.0, 0.8)
		"span":
			main.float_text(p + Vector3(0, 0.8, 0), "Späne weg!", Color(1, 0.8, 0.4), 50)


func _animieren(delta: float) -> void:
	for id in vis:
		var v: Dictionary = vis[id]
		var n: Node3D = v.node
		v.t = float(v.t) + delta
		v.rk_t = float(v.rk_t) + delta
		var to: Vector3 = main._flat(v.ziel) - main._flat(n.position)
		n.position = n.position.lerp(v.ziel, minf(1.0, delta * 10.0))
		var laeuft := to.length() > 0.03
		if laeuft:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 8.0))
		var t: float = v.t
		var schnell: float = 2.0 if v.st == FLUCHT else 1.0
		var b: Node3D = v.body
		var p: Dictionary = v.p
		b.rotation = Vector3.ZERO
		b.position = Vector3.ZERO
		match v.art:
			"tukan":
				var ich = main.local_player
				n.visible = not (ich and ich.first_person and ich.cam.global_position.distance_to(n.global_position) < 0.9)   # auf dem eigenen Rucksack sieht man ihn nicht
				var sitzt: bool = v.st == AKTION or (v.st == MAMPF and n.position.y < 0.2)
				var flap := 0.15 if sitzt else sin(t * 28.0) * 0.9
				p.fl.rotation.z = flap
				p.fr.rotation.z = -flap
				if sitzt:
					b.rotation.x = -maxf(0.0, sin(t * (4.2 if v.st == AKTION else 6.0))) * 0.6  # picken
				else:
					b.position.y = sin(t * 4.0) * 0.12
			"ferkel":
				var bein := sin(t * 18.0 * schnell) * 0.7 if laeuft else 0.0
				for i in 4:
					(p.beine[i] as Node3D).rotation.x = bein * (1.0 if i % 2 == 0 else -1.0)
				p.sw.rotation.y = sin(t * 20.0) * 0.6
				b.position.y = absf(sin(t * 18.0 * schnell)) * 0.06 if laeuft else 0.0
				p.kopf.rotation.x = (-0.35 + sin(t * 9.0) * 0.1) if v.st == AKTION or v.st == MAMPF else sin(t * 5.0) * 0.12
				v.log.rotation.x = -t * 5.0 if v.st == AKTION else 0.0
			"bande":
				var hops := absf(sin(t * 9.0 * schnell)) * 0.18
				b.position.y = hops
				p.AffeBeinL.rotation.x = sin(t * 9.0) * 0.6
				p.AffeBeinR.rotation.x = -sin(t * 9.0) * 0.6
				if v.st == HIN:  # Polonaise: Hände nach vorn auf die Schultern des Vordermanns
					p.AffeArmL.rotation = Vector3(1.4, 0, 0)
					p.AffeArmR.rotation = Vector3(1.4, 0, 0)
					b.rotation.z = sin(t * 4.5) * 0.15
				elif v.log.visible:  # jonglieren: Arme hoch, Stamm dreht sich über dem Kopf
					p.AffeArmL.rotation = Vector3(-2.9, 0, 0.3)
					p.AffeArmR.rotation = Vector3(-2.9, 0, -0.3)
					v.log.rotation.y = t * 7.0
					v.log.position.y = 2.15 + absf(sin(t * 6.0)) * 0.5
				else:  # tanzen
					p.AffeArmL.rotation = Vector3(-2.5 + sin(t * 9.0) * 0.5, 0, 0.4)
					p.AffeArmR.rotation = Vector3(-2.5 - sin(t * 9.0) * 0.5, 0, -0.4)
					b.rotation.y = sin(t * 3.0) * 0.6
				p.AffeSchwanz.rotation.y = sin(t * 6.0) * 0.5
		match str(v.rk):
			"nass":
				if v.rk_t < 1.6:
					b.rotation.y = sin(v.rk_t * 40.0) * 0.5
			"ohren", "schreck":
				if v.rk_t < 0.6:
					b.position.y += sin(v.rk_t / 0.6 * PI) * 0.8  # Hopser vor Schreck
		if v.st == MAMPF and v.art != "tukan":
			b.rotation.x = 0.25 + sin(t * 10.0) * 0.06


# ---------------------------------------------------------------- Prüfen

## Selbsttest (Host): Ferkel rollt Stamm, Topf, Tukan pickt, Spritze, Bande, Köder, Totem-Abwehr
func selbsttest() -> Array:
	var f := []
	aus = true
	alle.clear()
	var lp = main._player(1)
	if lp == null:
		return ["stoerer kein spieler"]
	var alt_pos: Vector3 = lp.global_position
	var alt_list: Array = main.carry_list.get(1, []).duplicate(true)
	var alt_zone: int = main.unlocked_zone
	main.unlocked_zone = 4
	lp.global_position = main._polar(3, 1.0, 0.5) + Vector3(0, 1, 0)
	main._set_carry_list(1, [[1, 100.0], [1, 100.0], [1, 100.0], [1, 100.0]])
	# Ferkel rempelt, nimmt einen Stamm, rollt ihn weg und legt ihn wieder ab
	if spawn("ferkel", 1) != 1:
		f.append("stoerer ferkel spawn")
	var e: Dictionary = alle.values()[0]
	e.pos = main._flat(lp.global_position) + Vector3(1, 0, 0)
	e.drop = -1
	host_tick(0.1)
	if e.st != AKTION or e.log.is_empty() or int(main.carry.get(1, 0)) != 3:
		f.append("stoerer ferkel klau %d %d" % [e.st, int(main.carry.get(1, 0))])
	var drops_vor: int = main.drops.size()
	einsatz("topf", lp.global_position, Vector3.ZERO)
	if e.st != FLUCHT or not e.log.is_empty() or main.drops.size() != drops_vor + 1:
		f.append("stoerer ferkel topf %d" % e.st)
	for i in 50:
		host_tick(0.1)
	if not alle.is_empty():
		f.append("stoerer flucht weg")
	# Tukan landet und pickt Späne, Spritze macht ihn nass
	main._set_carry_list(1, [[1, 100.0]])
	spawn("tukan", 1)
	e = alle.values()[0]
	e.pos = main._flat(lp.global_position)
	host_tick(0.1)
	if e.st != AKTION:
		f.append("stoerer tukan landet %d" % e.st)
	for i in 16:
		host_tick(0.1)
	var w: float = float(main.carry_list[1][0][1])
	if absf(w - 100.0 * (1.0 - SPAN_ANTEIL)) > 0.01:
		f.append("stoerer tukan picken %.2f" % w)
	if einsatz("spritze", lp.global_position, e.pos + Vector3(0, e.y + 0.5, 0)) != 1 or e.st != NASS:
		f.append("stoerer tukan nass")
	alle.clear()
	# Bande: Polonaise, tanzt, klaut einen Stamm zum Jonglieren
	main._set_carry_list(1, [[1, 50.0], [1, 50.0], [1, 50.0]])
	var nb := spawn("bande", 1)
	if nb < 3:
		f.append("stoerer bande %d" % nb)
	for id in alle:
		alle[id].pos = main._flat(lp.global_position) + Vector3(2, 0, int(alle[id].k) * 1.2)
	host_tick(0.1)
	for i in 45:
		host_tick(0.1)
	var jongl := 0
	for id in alle:
		jongl += 0 if alle[id].log.is_empty() else 1
	if jongl < 1 or int(main.carry.get(1, 0)) > 2:
		f.append("stoerer bande jongliert nicht %d" % jongl)
	# Köder lockt alle an, sie lassen das Holz fallen
	var kd: Array = main.affen.koeder
	main.affen.koeder = [{"pos": lp.global_position + Vector3(3, 0, 0), "bis": Time.get_ticks_msec() / 1000.0 + 30.0, "peer": 1}]
	host_tick(0.1)
	for id in alle:
		if alle[id].st != MAMPF or not alle[id].log.is_empty():
			f.append("stoerer koeder %d" % alle[id].st)
			break
	main.affen.koeder = kd
	alle.clear()
	# Im Camp ist Ruhe
	lp.global_position = main.SPAWN
	spawn("tukan", 1)
	host_tick(0.1)
	if not alle.is_empty() and alle.values()[0].st != FLUCHT:
		f.append("stoerer camp ruhe")
	alle.clear()
	_senden()
	lp.global_position = alt_pos
	main._set_carry_list(1, alt_list)
	main.unlocked_zone = alt_zone
	aus = false
	return f


## --u126: Kontrollbild-Posen (Haupt-Thread macht die Bilder)
func posen() -> void:
	var ma = main
	var vor_mir := func(art: String, st: int, abst: float, mit_log: bool) -> void:
		aus = true
		alle.clear()
		var lp = ma.local_player
		var fw: Vector3 = ma._flat(-lp.cam.global_basis.z).normalized()
		var n := spawn(art, 1) if art != "tukan" else 0
		if art == "tukan":
			ma._set_carry_list(1, [[1, 10.0]])
			n = spawn(art, 1)
		for id in alle:
			var e: Dictionary = alle[id]
			e.pos = ma._flat(lp.global_position) + fw * (abst + int(e.k) * 1.2) + fw.cross(Vector3.UP) * (int(e.k) - n * 0.5) * 0.9
			e.st = st
			e.t = 0.0
			e.dauer = 999.0
			e.log = [1, 10.0] if mit_log else []
			if art == "tukan":
				e.y = 2.2
	ma.shot_posen.append(["stoerer_ferkel", func(): vor_mir.call("ferkel", AKTION, 3.5, true)])
	ma.shot_posen.append(["stoerer_tukan", func(): vor_mir.call("tukan", HIN, 3.0, false)])
	ma.shot_posen.append(["stoerer_bande", func(): vor_mir.call("bande", HIN, 4.0, false)])
	ma.shot_posen.append(["stoerer_jongl", func():
		await vor_mir.call("bande", AKTION, 4.0, true)
		alle.clear()])
