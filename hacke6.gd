extends Node
## Update 115 Spitzhacke mit eigenem Weg (werkzeuge2.gd verkauft sie an der Werkzeug-Wand):
## - Erzfelsen liegen im ganzen Wald (je weiter draußen, desto besseres Erz: Kupfer, Eisen, Gluterz, Kristall).
##   Nur mit Spitzhacke. Jeder Schlag gibt Hacken-Erfahrung, zerbrochene Felsen geben Erz, manchmal einen Kisten-Schlüssel.
## - Hacken-Stufe (eigener Fortschritt, fürs Team): bessere Erze brauchen eine höhere Stufe.
## - Erz-Bank neben der Schmiede: eigene Upgrades im Upgrade-Fenster-Stil (upgfenster ORT "hacke"), bezahlt mit Erz + Geld.
## Daten: prog.w6.hacke {xp, upg {spitze, nase, funke, spuerer}}. Felsen-Positionen per Hash (alle sehen dasselbe).

var main: Node
var w: Node
var headless := DisplayServer.get_name() == "headless"
const ZELLE := 52.0
const FELS_R := 0.95
const RESPAWN := 300.0
const ERZE := ["kupfer", "eisen", "gluterz", "kristall"]
const ERZ_NAME := ["Kupferfels", "Eisenfels", "Glutfels", "Kristallfels"]
const ERZ_STUFE := [0, 3, 7, 12]
const MAX_STUFE := 20
const UPG := {
	"spitze": {"name": "Gehärtete Spitze", "txt": "+25 % Schaden an Erzfelsen", "max": 6, "ab": 0, "icon": "wz_spitzhacke"},
	"nase": {"name": "Erznase", "txt": "+12 % Chance auf doppeltes Erz", "max": 5, "ab": 2, "icon": "item_kupfer"},
	"funke": {"name": "Glücksfunke", "txt": "+3 % Chance auf ein Juwel", "max": 5, "ab": 5, "icon": "item_gluterz"},
	"spuerer": {"name": "Schlüsselspürer", "txt": "+5 % Chance auf einen Kistenschlüssel", "max": 4, "ab": 3, "icon": "item_kiste"},
}
const BANK_PLATZ := AABB(Vector3(-1.4, 0.1, -0.9), Vector3(2.8, 2.6, 2.0))

var felsen := {}            # Zellen-Id -> {node, body, pos, tier}
var leer := {}              # Zellen ohne Fels (nicht jedes Mal neu rechnen)
var hp := {}                # id -> Rest (Host + Spiegel)
var tot := {}               # id -> true (zerbrochen)
var last_hit := {}          # Host: peer -> ms
var acc := 0.0
var bank: Node3D
var rad: Node3D
var platz_t := 0.0
var platziert := 0


func daten() -> Dictionary:
	var dd: Dictionary = w.d()
	if not dd.has("hacke"):
		dd["hacke"] = {"xp": 0.0, "upg": {}}
	return dd.hacke


func xp() -> float:
	return float(w.d().get("hacke", {}).get("xp", 0.0))


func stufe() -> int:
	return clampi(int(floor(sqrt(xp() / 30.0))), 0, MAX_STUFE)


func xp_fuer(n: int) -> float:
	return 30.0 * n * n


func upg(k: String) -> int:
	return int(w.d().get("hacke", {}).get("upg", {}).get(k, 0))


# ================================================================ Felsen-Positionen

func _id(k: Vector2i) -> int:
	return (k.x + 4000) * 10000 + (k.y + 4000)


func _key(id: int) -> Vector2i:
	return Vector2i(id / 10000 - 4000, id % 10000 - 4000)


## Position eines Felsens in der Zelle (INF = keiner da)
func fels_pos(k: Vector2i) -> Vector3:
	var h: int = abs(hash(k * 7 + Vector2i(51, 3)))
	if h % 3 != 0:
		return Vector3.INF
	var p := Vector3((k.x + 0.2 + 0.6 * float(h % 89) / 89.0) * ZELLE, 0, (k.y + 0.2 + 0.6 * float(h % 67) / 67.0) * ZELLE)
	var z: int = main.zone_at(p)
	if z <= 0 or z > main.MAX_ZONE or main._meadow(p) or main._on_trail(p, 3.5) or main._flat(p).distance_to(main._flat(main.CENTER)) < 60.0 or (main.draussen and main.draussen.spaet.frei_halten(p, 2.0)):
		return Vector3.INF
	if main.in_hain(p + (main.HAIN_POS - p).limit_length(4.0)) or main.lplan.flaeche(p, "", 2.0) != "" or (z >= 2 and p.distance_to(main.lichtung_pos(z)) < 8.5):  # Update 132: nicht im Hain-Zaun, nicht auf Bauplätzen, 224: nicht im Steinkreis
		return Vector3.INF
	var key := Vector2i(floori(p.x / main.CHUNK), floori(p.z / main.CHUNK))  # nicht in einem Stamm (auch gefällte zählen)
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for i in main.chunk_trees.get(key + Vector2i(dx, dz), PackedInt32Array()):
				if Vector2(p.x, p.z).distance_to(main.t_pos[i]) < main.tree_r(i) + FELS_R + 0.8:
					return Vector3.INF
	return p


func tier_von(z: int) -> int:
	return 0 if z < 4 else (1 if z < 9 else (2 if z < 15 else 3))


func fels_max(id: int) -> float:
	var p := fels_pos(_key(id))
	return main.zone_hp(maxi(1, main.zone_at(p))) * 2.5


func info(id: int) -> Dictionary:
	var f: Dictionary = felsen.get(id, {})
	if f.is_empty():
		return {}
	var t: int = f.tier
	var z: int = main.zone_at(f.pos)
	var locked: bool = main.unlocked_zone < z
	var hard := ""
	if not (main.wz2 and main.wz2.hat("spitz")):
		hard = "Erz knackst du nur mit der Spitzhacke (Werkzeugwand an der Schmiede)."
	elif stufe() < ERZ_STUFE[t]:
		hard = "%s braucht Bergbaustufe %d (ihr habt %d). Erst leichtere Felsen hacken!" % [main.ITEMS[ERZE[t]].name, ERZ_STUFE[t], stufe()]
	return {"name": ERZ_NAME[t], "pos": f.pos, "r": FELS_R, "h": 1.3, "hp": float(hp.get(id, fels_max(id))), "max": fels_max(id),
		"alive": not tot.has(id), "locked": locked, "msg": "Diese Zone ist noch gesperrt." if locked else "", "hard": hard,
		"color": main.ITEMS[ERZE[t]].color}


## Spitzhacke kommt von allein in die Hand (werkzeuge2._modi)
func nah(pp: Vector3) -> bool:
	for id in felsen:
		if not tot.has(id) and pp.distance_to(main._flat(felsen[id].pos)) < 3.4:
			return true
	return false


# ================================================================ Streamen (Clients)

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if bank:
		platz_t += delta
		if (platziert == 0 and platz_t > 6.0) or (platziert == 1 and platz_t > 11.0):
			platziert += 1
			_platz()
		rad.rotation.x += delta * 1.5
	if headless:
		return
	acc += delta
	if acc < 0.8:
		return
	acc = 0.0
	var lp = main.local_player
	if lp == null or not is_instance_valid(lp):
		return
	var pp: Vector3 = lp.global_position
	var k0 := Vector2i(floori(pp.x / ZELLE), floori(pp.z / ZELLE))
	var want := {}
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			want[_id(k0 + Vector2i(dx, dz))] = true
	for id in felsen.keys():
		if not want.has(id):
			felsen[id].node.queue_free()
			felsen.erase(id)
	if leer.size() > 400:
		leer.clear()
	for id in want:
		if felsen.has(id) or leer.has(id):
			continue
		var p := fels_pos(_key(id))
		if p == Vector3.INF:
			leer[id] = true
			continue
		var t := tier_von(main.zone_at(p))
		var n := MeshInstance3D.new()
		n.mesh = main.glb_mesh(w.GLB, "Erzfels%d" % t)
		n.position = p
		n.rotation.y = float(abs(hash(id)) % 628) / 100.0
		n.scale = Vector3.ONE * 1.2
		n.visible = not tot.has(id)
		main.add_child(n)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = FELS_R
		sh.height = 1.3
		cs.shape = sh
		cs.position.y = 0.65
		body.add_child(cs)
		body.set_meta("erz6_id", id)
		n.add_child(body)
		if tot.has(id):
			body.process_mode = Node.PROCESS_MODE_DISABLED
			body.position.y = -50.0
		felsen[id] = {"node": n, "body": body, "pos": p, "tier": t}


# ================================================================ Host: hacken

@rpc("any_peer", "call_local", "reliable")
func req_hack(id: int, crit: bool) -> void:
	if not multiplayer.is_server() or tot.has(id) or not (main.wz2 and main.wz2.hat("spitz")):
		return
	var p := fels_pos(_key(id))
	if p == Vector3.INF:
		return
	var s: int = main._sender()
	var pl = main._player(s)
	var t := tier_von(main.zone_at(p))
	if pl == null or main.unlocked_zone < main.zone_at(p) or main._flat(pl.global_position).distance_to(p) > 5.0:
		return
	if stufe() < ERZ_STUFE[t]:
		main._tell(s, "Zu hart! %s braucht Bergbaustufe %d." % [main.ITEMS[ERZE[t]].name, ERZ_STUFE[t]])
		return
	var now := Time.get_ticks_msec()
	if now - int(last_hit.get(s, 0)) < main.tool_cd() * 700.0:
		return
	last_hit[s] = now
	var dmg: float = main.tool_dmg_fuer(s) * (1.0 + 0.25 * upg("spitze")) * (main.crit_mult() if crit else 1.0)
	var rest: float = maxf(0.0, float(hp.get(id, fels_max(id))) - dmg)
	hp[id] = rest
	xp_dazu(s, 1.0 + (1.0 if crit else 0.0))
	if rest > 0.0:
		fels_fx.rpc(id, rest, false)
		return
	tot[id] = true
	fels_fx.rpc(id, 0.0, true)
	xp_dazu(s, 6.0 + 4.0 * t)
	var n := 2 + t
	if randf() < 0.12 * upg("nase"):
		n *= 2
		main._tell(s, "Erznase: doppeltes Erz!")
	for i in n:
		main._server_spawn_drop(main._around(p, 1.3), ERZE[t], 0)
	if randf() < 0.03 * upg("funke") + 0.02:
		main._server_spawn_drop(main._around(p, 1.3), "juwel", 0)
		main._send_team(0, "%s hat ein Juwel aus einem Erzfels geschlagen!" % main._pname(s))
	if randf() < 0.06 + 0.05 * upg("spuerer"):
		w.kisten.schluessel_geben(s, 1, p)
	main.prog_event("erz", 1.0)
	await get_tree().create_timer(RESPAWN).timeout
	if main.in_game:
		tot.erase(id)
		hp.erase(id)
		fels_fx.rpc(id, fels_max(id), false)


## Host: Hacken-Erfahrung (auch von Steinbäumen)
func xp_dazu(s: int, n: float) -> void:
	var vor := stufe()
	var h := daten()
	h["xp"] = float(h.get("xp", 0.0)) + n
	if stufe() > vor:
		stufe_fx.rpc(stufe())
		main._send_team(0, "Bergbaustufe %d! %s" % [stufe(), _neu_text(stufe())])
	w.senden()


func _neu_text(n: int) -> String:
	for t in ERZ_STUFE.size():
		if ERZ_STUFE[t] == n:
			return "Jetzt geht auch %s." % main.ITEMS[ERZE[t]].name
	for k in UPG:
		if int(UPG[k].ab) == n:
			return "An der Erzbank gibt es jetzt: %s." % UPG[k].name
	return "Die Spitzhacke liegt besser in der Hand."


@rpc("authority", "call_local", "reliable")
func stufe_fx(n: int) -> void:
	if main.gh:
		main.gh.banner("BERGBAUSTUFE %d" % n, "Spitzhacke", _neu_text(n), Color(0.85, 0.65, 0.4), "wz_spitzhacke", "fanfare")


## Host, aus welt6.sync_neu: wer dazukommt, sieht, welche Felsen schon zerbrochen oder angeschlagen sind
func sync_neu(id: int) -> void:
	felsen_stand.rpc_id(id, tot, hp)


@rpc("authority", "reliable")
func felsen_stand(t: Dictionary, h: Dictionary) -> void:
	tot = t
	hp = h
	for id in felsen.keys():  # der nächste Blick in die Runde baut sie richtig auf
		felsen[id].node.queue_free()
	felsen.clear()


@rpc("authority", "call_local", "reliable")
func fels_fx(id: int, rest: float, broke: bool) -> void:
	hp[id] = rest
	if broke:
		tot[id] = true
	elif rest > 0.0 and tot.has(id) and not multiplayer.is_server():
		tot.erase(id)
	if headless or not felsen.has(id):
		return
	var f: Dictionary = felsen[id]
	var n: Node3D = f.node
	var body: StaticBody3D = f.body
	if broke:
		main.chips(f.pos + Vector3(0, 0.8, 0), main.ITEMS[ERZE[int(f.tier)]].color, 20)
		main.chips(f.pos + Vector3(0, 0.8, 0), Color(0.5, 0.5, 0.52), 16)
		main.float_text(f.pos + Vector3(0, 2.0, 0), "KRACH!", Color(1, 0.8, 0.5), 70)
		main.play_sfx("erz", f.pos, -5.0)
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3(1.5, 0.1, 1.5), 0.25)
		tw.tween_callback(func(): n.visible = false)
		body.process_mode = Node.PROCESS_MODE_DISABLED
		body.position.y = -50.0
	elif not n.visible:
		n.visible = true
		n.scale = Vector3.ONE * 1.2
		body.position.y = 0.0
		body.process_mode = Node.PROCESS_MODE_INHERIT
	else:
		var tw2 := n.create_tween()  # wackelt beim Treffer
		tw2.tween_property(n, "scale", Vector3(1.28, 1.12, 1.28), 0.06)
		tw2.tween_property(n, "scale", Vector3.ONE * 1.2, 0.12)
		main.play_sfx("pling", f.pos, -10.0, randf_range(0.7, 1.0))


# ================================================================ Erz-Bank + Upgrades

func bauen() -> void:
	bank = Node3D.new()
	bank.name = "ErzBank"
	main.add_child(bank)
	w.modell("ErzBank", bank, Vector3.ZERO, AABB(Vector3(-1.3, 0, -0.7), Vector3(2.6, 1.0, 1.4)))
	rad = w.modell("ErzBankRad", bank, Vector3(0.7, 1.55, 0))
	_platz()


func _platz() -> void:
	if bank:
		w.platz(bank, BANK_PLATZ, main.station_pos.get("schmiede", main.CENTER), [7.0, 8.5, 10.0, 12.0], main.CENTER)


func plaetze() -> Array:
	return [] if bank == null else [[bank, BANK_PLATZ]]


func bank_pos() -> Vector3:
	return bank.global_position if bank else main.station_pos.get("schmiede", main.CENTER)


func target(pos: Vector3) -> Array:
	if bank and w.schaut(bank.global_position + Vector3(0, 1.0, 0), 3.5, 0.7):
		return ["w6", "hacke"]
	return []


func prompt(_t: Array) -> String:
	return "[E] Erzbank: Spitzhacke verbessern  (Bergbaustufe %d)" % stufe()


func use(_t: Array) -> void:
	main.open_overlay("hacke")


func blick() -> Array:
	if bank == null or not w.schaut(bank.global_position + Vector3(0, 1.2, 0), 8.0, 0.88):
		return []
	var n := stufe()
	var s := "[b]Erzbank[/b]  ·  Bergbaustufe [b]%d[/b]" % n
	if n < MAX_STUFE:
		s += "  (%d / %d Erfahrung)" % [int(xp()), int(xp_fuer(n + 1))]
	s += "\nErzfelsen liegen im ganzen Wald. Jeder Schlag gibt Erfahrung."
	var erz := []
	for t in ERZE.size():
		erz.append(("[color=#2f7a1f]%s[/color]" if n >= ERZ_STUFE[t] else "[color=#9a3b1e]%s ab %d[/color]") % ([main.ITEMS[ERZE[t]].name] if n >= ERZ_STUFE[t] else [main.ITEMS[ERZE[t]].name, ERZ_STUFE[t]]))
	s += "\n" + "  ·  ".join(erz)
	if not (main.wz2 and main.wz2.hat("spitz")):
		s += "\n[color=#9a3b1e]Erst die Spitzhacke an der Werkzeugwand kaufen.[/color]"
	return [bank.global_position + Vector3(0, 1.8, 0) + bank.global_transform.basis.x * 1.6, main.icon_tex("wz_spitzhacke"), s]


func preis(k: String) -> float:
	return main.zone_preis_fest(3) * 0.06 * pow(1.9, upg(k))


func erz_kosten(k: String) -> Array:
	var s := upg(k)
	return [ERZE[mini(s / 2, 3)], 3 + s * 2]


func _erz_da(e: String) -> int:
	return int(main.my_inv.get(e, 0)) + int(main.prog.get("regal", {}).get(e, 0))


## Kacheln fürs Upgrade-Fenster (upgfenster.gd, Ort "hacke")
func eintraege() -> Array:
	var out := []
	for k in UPG:
		var u: Dictionary = UPG[k]
		var s := upg(k)
		var p := preis(k)
		var ek := erz_kosten(k)
		var lock := ""
		if s >= int(u.max):
			lock = "MAX"
		elif not (main.wz2 and main.wz2.hat("spitz")):
			lock = "Erst die Spitzhacke kaufen (Werkzeugwand)"
		elif stufe() < int(u.ab):
			lock = "Ab Bergbaustufe %d" % int(u.ab)
		var hat_erz := _erz_da(ek[0]) >= int(ek[1])
		var kann: bool = main.money >= p and hat_erz
		out.append({"id": "h_" + k, "icon": u.icon, "name": u.name, "stufe": s, "max": int(u.max), "effekt": "%s pro Stufe" % u.txt,
			"farbe": Color(0.85, 0.6, 0.35), "lock": lock, "kann": kann, "preis": "%d %s + %s" % [int(ek[1]), main.ITEMS[ek[0]].name, main.fmt(p)],
			"vorher": main.upgf._jetzt_danach(u.txt, s)[0], "nachher": main.upgf._jetzt_danach(u.txt, s)[1],
			"kosten": [[main.icon_tex("item_" + str(ek[0])), "%d %s" % [int(ek[1]), main.ITEMS[ek[0]].name], hat_erz], [main.upgf.MUENZE, main.fmt(p), main.fen_takt.reicht(p)]],
			"fehlt": "" if kann else ("Es fehlt %s" % main.ITEMS[ek[0]].name if not hat_erz else "Es fehlen %s Geld" % main.fmt(p - main.money)),
			"kaufen": func(): req_upg.rpc_id(1, k)})
	return out


@rpc("any_peer", "call_local", "reliable")
func req_upg(k: String) -> void:
	if not multiplayer.is_server() or not UPG.has(k):
		return
	var s: int = main._sender()
	var u: Dictionary = UPG[k]
	if upg(k) >= int(u.max) or stufe() < int(u.ab) or not (main.wz2 and main.wz2.hat("spitz")):
		return
	var p := preis(k)
	var ek := erz_kosten(k)
	if main.money < p or main.hat(s, ek[0]) < int(ek[1]):
		main._tell(s, "Dafür fehlt noch etwas: %d %s und %s." % [int(ek[1]), main.ITEMS[ek[0]].name, main.fmt(p)])
		return
	main.money -= p
	main.nimm(s, ek[0], int(ek[1]))
	main._send_inv(s)
	var h := daten()
	var ug: Dictionary = h.get("upg", {})
	ug[k] = upg(k) + 1
	h["upg"] = ug
	main.sync_prog.rpc(main.prog)
	upg_fx.rpc(k)
	main._send_team(0, "%s hat die Spitzhacke verbessert: %s Stufe %d." % [main._pname(s), u.name, upg(k)])


@rpc("authority", "call_local", "reliable")
func upg_fx(_k: String) -> void:
	if headless or bank == null:
		return
	main.chips(bank.global_position + Vector3(-0.7, 1.4, 0), Color(1, 0.7, 0.3), 16)  # das neue Werkzeug am Brett zeigt ausbau.gd


func selbsttest(fails: Array) -> void:
	if _key(_id(Vector2i(-37, 812))) != Vector2i(-37, 812):
		fails.append("hacke-id")
	var n := 0
	for x in range(-30, 30):
		for z in range(-30, 30):
			if fels_pos(Vector2i(x, z)) != Vector3.INF:
				n += 1
	if n < 20:
		fails.append("hacke-felsen %d" % n)
	var alt = w.d().duplicate(true)
	daten()["xp"] = xp_fuer(3) - 0.5
	xp_dazu(1, 1.0)
	if stufe() != 3:
		fails.append("hacke-stufe %d" % stufe())
	var wz: Dictionary = main.prog.get("wz", {})
	var hatte: bool = bool(wz.get("spitz", false))
	wz["spitz"] = true
	main.prog["wz"] = wz
	var geld: float = main.money
	main.money = 1e12
	main._give(1, "kupfer", 5)
	req_upg("spitze")
	if upg("spitze") != 1:
		fails.append("hacke-upg")
	if eintraege().size() != UPG.size():
		fails.append("hacke-kacheln")
	wz["spitz"] = hatte
	main.money = geld
	main.prog["w6"] = alt
