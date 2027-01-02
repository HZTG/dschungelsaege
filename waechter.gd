extends Node
## Update 72: Waechter & Expedition. Ab Zone 3 bewacht ein uralter Waechter-Baum den Weg in die naechste Zone:
## erst wenn er faellt, kann man die Zone kaufen. Er wehrt sich (Wurzelwelle, Nuesse wie der Mega-Baum).
## Nach 5 Waechtern oeffnet sich im Camp das Nebel-Tor ins Nebeltal.
## Update 116: das Nebeltal ist ein Lauf mit 5 Stufen in 15 Minuten. Jede Stufe: Nebelholz-Baeume faellen, dann in der
## Mitte eine von 3 leuchtenden Nebel-Karten nehmen (gilt bis zum Ende des Laufs). Stufe 5: der Nebel-Riese, dann die Truhe.
## Nichts ist gefaehrlich: laeuft die Zeit ab, geht es einfach zurueck ins Camp (ab Stufe 3 mit Trostpreis).

var main: Node
var headless := false

const GLB := "res://models/waechter.glb"  # art/waechter.py
const AB_ZONE := 3              # Zone 2 bleibt frei (Tutorial)
const ATTACK_S := 11.0
const NAH_BAEUME := 20          # so viele Bäume vor dem nötigen Level wird er angesagt, sonst erst, wenn jemand vor ihm steht
const TOR_POS := Vector3(-31, 0, 181)  # eigene kleine Lichtung nordwestlich vom Camp (lagerplan.gd "Waechter")
const EXP_POS := Vector3(-3000, 0, 0)   # weit weg von der Karte, eigener Boden
const EXP_R := 70.0
const EXP_SEK := 900.0
const JE_TAG := 3               # so oft darf jeder am Tag mit. Geld und Holz gibt es fürs Team auch nur bei den ersten drei
const EXP_N := 4                # Nebelholz-Baeume auf Stufe 1 (dann je Stufe einer mehr)
const STUFEN := 5               # Stufe 5 = Nebel-Riese
const KARTE_POS := [Vector3(-5.5, 0, 7.0), Vector3(0, 0, 8.5), Vector3(5.5, 0, 7.0)]  # relativ zu EXP_POS
const KARTEN := {
	"klinge": {"n": "Nebelklinge", "t": "+35 % Schaden\nim Nebeltal", "c": Color(0.55, 0.8, 1.0)},
	"flink": {"n": "Flinke Hände", "t": "Schläge\n20 % schneller", "c": Color(0.5, 1.0, 0.6)},
	"leucht": {"n": "Leuchtauge", "t": "Kritischer Treffer\n+60 % stärker", "c": Color(1.0, 0.85, 0.4)},
	"uhr": {"n": "Nebeluhr", "t": "+2 Minuten\nZeit", "c": Color(0.8, 0.7, 1.0)},
	"glueck": {"n": "Glückspilz", "t": "Truhe am Ende:\neine Seltenheit besser", "c": Color(1.0, 0.55, 0.8)},
	"regen": {"n": "Holzregen", "t": "Nebelholz wirft\ndoppelt so viel Holz", "c": Color(0.8, 0.6, 0.4)},
	"gold": {"n": "Goldader", "t": "+1 Goldene Frucht\nfür jeden am Ende", "c": Color(1.0, 0.75, 0.2)},
}
const EXP_NOETIG := 5           # so viele Waechter muessen gefallen sein
const STEIN_POS := Vector3(-31, 0, 188)  # vor dem Tor, die Steine stehen links und rechts davon

var atk_acc := 0.0
var atk_n := 0
var spawn_acc := 0.0
var angesagt := 0               # Host: für diese Zone kam die Ansage schon
var exp_ende := 0.0             # Host + Clients: wann die Expedition endet (0 = keine)
var truhe_auf := false
var truhe_los := false      # Update 222: sie ist gerade aufgegangen, gleich geht es heim
var wartet_gesagt := false      # Host
var dabei: Array = []           # Host: Namen, die in diesem Lauf schon drin waren
var mit_geld := true            # Host: einer der ersten drei Läufe heute
var stufe := 0                  # Host + Clients: Stufe des laufenden Nebeltal-Laufs (0 = keiner)
var wahl: Array = []            # Karten, die gerade in der Mitte stehen
var karten: Array = []          # schon genommene Karten in diesem Lauf
var karte_nodes: Array = []
var karte_sig := ""
var tor_nebel: MeshInstance3D
var tal_boden: MeshInstance3D  # bis _tal_wald ihn eingekleidet hat
var steine: Array = []
var stein_rune: BaseMaterial3D
var hud: Label
var trick: Node                 # waechter_trick.gd: die zehn Wächter-Arten


func _ready() -> void:
	trick = preload("res://waechter_trick.gd").new()
	trick.name = "Trick"
	trick.main = main
	trick.w = self
	add_child(trick)
	headless = DisplayServer.get_name() == "headless"
	_boden()
	if headless:
		return
	var tor := MeshInstance3D.new()
	tor.mesh = main.glb_mesh("res://models/abenteuer.glb", "WaechterTor")  # Update 149: art/abenteuer.py
	tor.position = TOR_POS
	tor.rotation.y = PI  # schaut zum Camp
	main.add_child(tor)
	tor_nebel = MeshInstance3D.new()
	tor_nebel.mesh = main.glb_mesh("res://models/abenteuer.glb", "WaechterNebel")
	tor_nebel.material_override = main.wirbel_mat(Color(0.12, 0.3, 0.4), Color(0.3, 0.7, 0.82), Color(0.85, 1.0, 1.0), Vector2(0, 2.6), 3.2)
	tor_nebel.position = TOR_POS
	tor_nebel.rotation.y = PI
	tor_nebel.visible = false
	main.add_child(tor_nebel)
	_nebeltal()


func _now() -> float:
	return main.zeit()


func anzahl() -> int:
	if main.season >= 2:  # Steine und Nebel-Tor bleiben, auch wenn die Wächter in der neuen Runde wieder dastehen
		return main.MAX_ZONE - AB_ZONE + 1
	return maxi(0, mini(int(main.prog.get("waechter", main.unlocked_zone)), main.MAX_ZONE) - AB_ZONE + 1)


func clear_spots() -> Array:
	return [[TOR_POS + Vector3(-1, 0, 3), 10.0]]


## Darf Zone nz gekauft werden? Sonst steht noch ihr Waechter.
func blockiert(nz: int) -> bool:
	return nz >= AB_ZONE and int(main.prog.get("waechter", main.unlocked_zone)) < nz


func waechter_pos(nz: int) -> Vector3:
	return main._at_q(-PI / 2.0, main.ZR[nz - 1] - 14.0) + Vector3(-10 if nz == 5 else -15, 0, 0)  # neben dem Laternen-Weg, vor Zone 5 parkt links ein Holz-Laster


func _riese_id() -> int:
	for id in main.specials:
		if main.specials[id].type == "nebelriese":
			return id
	return -1


func baeume_fuer(st: int) -> int:
	return EXP_N + st - 1


func n_karte(k: String) -> int:
	return karten.count(k)


func im_tal(peer: int) -> bool:
	if exp_ende <= 0.0:
		return false
	var p = main._player(peer)
	return p != null and main._flat(p.global_position).distance_to(main._flat(EXP_POS)) < EXP_R + 20.0


## Schaden-Faktor der Nebel-Karten (nur im Nebeltal)
func lauf_mult(peer: int, crit: bool) -> float:
	if karten.is_empty() or not im_tal(peer):
		return 1.0
	return (1.0 + 0.35 * n_karte("klinge")) * ((1.0 + 0.6 * n_karte("leucht")) if crit else 1.0)


func lauf_cd(peer: int) -> float:
	if n_karte("flink") == 0 or not im_tal(peer):
		return 1.0
	return pow(0.8, n_karte("flink"))


func _waechter_id() -> int:
	for id in main.specials:
		if main.specials[id].type == "waechter":
			return id
	return -1


func _nebel_rest() -> int:
	var n := 0
	for id in main.specials:
		n += 1 if main.specials[id].type == "nebel" else 0
	return n


# ---------------------------------------------------------------- Host

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if multiplayer.multiplayer_peer and multiplayer.is_server():
		_host_tick(delta)
	if not headless:
		_vis()
		if tal_boden and main.local_player and main.local_player.global_position.distance_to(EXP_POS) < EXP_R + 60.0:
			_tal_wald()


func _host_tick(delta: float) -> void:
	spawn_acc -= delta
	var nz: int = main.unlocked_zone + 1
	if spawn_acc <= 0.0 and (nz > main.MAX_ZONE or spawn_acc < -5.0 or main.zonen.ringsum_bekannt(waechter_pos(nz), Time.get_ticks_usec() + 2000)):  # erst die Orte rundherum rechnen, in Stücken
		spawn_acc = 4.0
		if nz <= main.MAX_ZONE and blockiert(nz) and _waechter_id() < 0:
			_weiterkaempfen(main._spawn_random_special("waechter", waechter_pos(nz)), nz)
	var wid := _waechter_id()
	if wid >= 0 and angesagt != nz and (main.lvl_fehlt(nz) == 0 or main.season < 2 and main.baeume_fehlen(nz) <= NAH_BAEUME or not trick._leute(main.specials[wid], 40.0).is_empty()):
		angesagt = nz
		main.notify.rpc("Ein uralter WÄCHTERBAUM bewacht den Weg in Zone %d! Erst wenn er fällt, geht es weiter (Kompass: Wächter)." % nz)
	if wid >= 0 and main.specials[wid].has("wartet") and not trick._leute(main.specials[wid], 40.0).is_empty():
		main.specials[wid].erase("wartet")
		main.specials[wid].last = Time.get_ticks_msec()
	_angriff(delta)
	_schild(delta)
	trick.host_tick(delta)
	if wartet() and exp_ende <= 0.0 and not wartet_gesagt and main.local_player:
		wartet_gesagt = true
		main._send_team(0, _wartet_text())
	if exp_ende > 0.0 and _now() >= exp_ende:
		_exp_schluss(truhe_auf)  # Riese besiegt, aber keiner war an der Truhe: es zählt trotzdem


## Runde 203, für den Spielstand (prog.waechter_kampf): wie viel Leben er noch hat (0 bis 1), der laufende Trick oder Schild, wann der nächste kommt
func sichern() -> Dictionary:
	var id := _waechter_id()
	if id < 0:
		return main.prog.get("waechter_kampf", {})   # gerade geladen, er steht noch nicht
	var s: Dictionary = main.specials[id]
	return {"z": int(s.zone) + 1, "hp": float(s.hp) / float(s.max), "acc": schild_acc, "knoten": knoten_ids().map(func(k):
		var kn: Dictionary = main.specials[k]
		return [kn.pos.x, kn.pos.y, kn.pos.z, float(kn.hp) / float(kn.max), int(kn.boss)])}.merged(trick.sichern(knoten_ids()))


## Host: nach dem Laden geht der Kampf dort weiter, wo er war. Er heilt nicht und spielt nichts aus, bis wieder jemand vor ihm steht
func _weiterkaempfen(id: int, nz: int) -> void:
	var k: Dictionary = main.prog.get("waechter_kampf", {})
	main.prog.erase("waechter_kampf")
	if int(k.get("z", 0)) != nz or float(k.get("hp", 0.0)) <= 0.0:
		return
	var s: Dictionary = main.specials[id]
	s["wartet"] = true
	main.spawn_special.rpc(id, "waechter", 0, s.pos, s.max, s.max * minf(1.0, float(k.hp)))
	schild_acc = float(k.get("acc", 0.0))
	var mx: float = main.zone_hp(maxi(1, int(s.zone)))
	var neu := []
	for kn in k.get("knoten", []):
		var voll := mx * (0.6 if int(kn[4]) == 1 else 0.5)
		neu.append(main.next_special)
		main.spawn_special.rpc(main.next_special, "knoten", int(kn[4]), Vector3(kn[0], kn[1], kn[2]), voll, voll * float(kn[3]))
		main.next_special += 1
	trick.laden(id, k, neu)
	if not trick.laeuft() and not neu.is_empty():
		schild_fx.rpc(true)


func _angriff(delta: float) -> void:
	var id := _waechter_id()
	var rid := _riese_id()  # Update 116: der Nebel-Riese wehrt sich genauso (Wurzelwelle, Nüsse, tut nicht weh)
	if rid >= 0 and (id < 0 or int(main.specials[rid].get("last", 0)) > int(main.specials[id].get("last", 0))):  # Runde 210: fast immer steht nebenbei noch ein Wächter im Wald, dann wehrte sich der Riese nie
		id = rid
	if id < 0:
		return
	var s: Dictionary = main.specials[id]
	if float(s.hp) <= 0.0 or (id != rid and trick.laeuft()) or Time.get_ticks_msec() - int(s.get("last", 0)) > 4000:  # im Trick neckt er nicht: Stillstehen und Pusten geht nicht zugleich
		atk_acc = 0.0
		return
	atk_acc += delta
	if atk_acc < ATTACK_S:
		return
	atk_acc = 0.0
	atk_n += 1
	var spots := []
	var neck: Array = trick.ARTEN[trick.arten(int(s.zone))[0]].neck if s.type == "waechter" else ["welle", "nuss"]
	var kind: String = neck[atk_n % neck.size()]
	if kind in ["nuss", "eichel", "kohle"]:
		for p in main.players_node.get_children():
			var fp: Vector3 = main._flat(p.global_position)
			if fp.distance_to(main._flat(s.pos)) < float(s.r) + 20.0:
				spots.append(fp + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))
		for k in 3:
			spots.append(main._around(s.pos, float(s.r) + randf_range(3.0, 12.0)))
	angriff.rpc(id, kind, spots)


@rpc("authority", "call_local", "reliable")
func angriff(id: int, kind: String, spots: Array) -> void:
	if headless or not main.specials.has(id):
		return
	var s: Dictionary = main.specials[id]
	main.play_sfx("creak", s.pos + Vector3(0, 4, 0), 3.0, 0.5)
	if kind == "welle":
		if main.local_player and main._flat(main.local_player.global_position).distance_to(main._flat(s.pos)) < 40.0:
			main.meld.warnung("Der Wächter wehrt sich: WURZELWELLE! Spring drüber!" if s.type == "waechter" else "Der Nebelriese wehrt sich: WURZELWELLE! Spring drüber!")
		main.finale._start_welle(s)
	elif kind == "puste":
		trick.puste(s)
	else:
		for p in spots:
			main.finale._drop_nuss(p, {"eichel": "T_Eichel", "kohle": "T_Kohle"}.get(kind, ""))


## Aus main.req_chop_special: der Waechter ist gefallen
func on_fell(s: Dictionary, who: String) -> void:
	var z: int = int(s.zone)
	var nz: int = mini(z + 1, main.MAX_ZONE)
	main.prog["waechter"] = maxi(int(main.prog.get("waechter", main.unlocked_zone)), nz)
	var g: float = main.zone_value(z) * 30.0 * main.lohn_mult()  # Update 224: halb so viel, es war ein Drittel von allem, was die ganze Zone bringt, und gleich danach wird alles billiger
	main.money += g
	for k in 20:
		main._server_spawn_drop(main._around(s.pos, float(s.r) + 3.0), "holz", main.zone_value(z) * 1.5, z)
	for k in 2:
		main._server_spawn_drop(main._around(s.pos, float(s.r) + 2.0), "harz", 0)
	main._server_spawn_drop(main._around(s.pos, float(s.r) + 2.0), "juwel", 0)
	main.book_add("waechter")
	for kid in knoten_ids():  # Update 117: übrige Wurzel-Knoten verschwinden mit ihm
		main.fell_special.rpc(kid, Vector3.FORWARD)
	trick.ende()
	if schild_an:
		schild_fx.rpc(false)
	if main.bauwerk and main.bauwerk.wett:
		main.bauwerk.wett.team_add("waechter", 1.0)
	var txt := "Der WÄCHTER von Zone %d ist gefallen! Letzter Schlag: %s. +%s Geld!" % [nz, who, main.fmt(g)]
	if anzahl() == EXP_NOETIG:
		txt += "  Das NEBELTOR im Camp leuchtet!"
	if main.lvl_fehlt(nz) > 0:
		txt += ("  Die Hecke geht auf, sobald ihr Holzfällerlevel %d habt." if main.season < 2 else "  Die Hecke geht auf, sobald ihr Rundenlevel %d habt.") % main.lvl_fuer_zone(nz)
	else:
		txt += "  Die Hecke zu Zone %d ist offen, hin und [E]!" % nz
	main.funktionen.kapitel.riese_faellt(s.pos, nz)  # Update 162
	main._send_team(0, txt)


## Aus main.req_chop_special: ein Nebelholz-Baum im Nebeltal
func on_nebel(s: Dictionary, who: String) -> void:
	var z: int = main.unlocked_zone
	if mit_geld:
		for k in 6 * (1 + n_karte("regen")):
			main._server_spawn_drop(main._around(s.pos, float(s.r) + 2.0), "holz", main.zone_value(z) * 8.0, z)
		main._server_spawn_drop(main._around(s.pos, float(s.r) + 2.0), "harz", 0)
	var rest := _nebel_rest()
	if rest > 0:
		main._send_team(0, "%s fällt ein NEBELHOLZ! Noch %d auf Stufe %d." % [who, rest, stufe])
		return
	var pool: Array = KARTEN.keys()
	pool.shuffle()
	wahl = pool.slice(0, 3)
	_lauf_sync()
	main._send_team(0, "Stufe %d geschafft! In der Mitte leuchten 3 NEBELKARTEN. Einer nimmt eine für alle." % stufe)


## Aus main.req_chop_special: der Nebel-Riese auf Stufe 5
func on_riese(s: Dictionary, who: String) -> void:
	var z: int = main.unlocked_zone
	if mit_geld:
		for k in 16 * (1 + n_karte("regen")):
			main._server_spawn_drop(main._around(s.pos, float(s.r) + 3.0), "holz", main.zone_value(z) * 8.0, z)
		for k in 2:
			main._server_spawn_drop(main._around(s.pos, float(s.r) + 2.0), "juwel", 0)
	main.book_add("nebelriese")
	main._send_team(0, "Der NEBELRIESE fällt! Letzter Schlag: %s. Die Truhe in der Mitte ist offen!" % who)
	exp_stand.rpc(exp_ende, true)


# ---------------------------------------------------------------- Expedition

func target(pos: Vector3) -> Array:
	var pp := Vector2(pos.x, pos.z)
	if pp.distance_to(Vector2(TOR_POS.x, TOR_POS.z)) < 4.0:
		return ["waechter", "tor"]
	if exp_ende > 0.0 and pp.distance_to(Vector2(EXP_POS.x, EXP_POS.z)) < 3.0:
		return ["waechter", "truhe"]
	if exp_ende > 0.0:
		for k in wahl.size():
			var kp: Vector3 = EXP_POS + KARTE_POS[k]
			if pp.distance_to(Vector2(kp.x, kp.z)) < 2.4:
				return ["waechter", "karte", k]
	if pp.distance_to(Vector2(EXP_POS.x, EXP_POS.z + EXP_R - 4.0)) < 4.0:
		return ["waechter", "heim"]
	return []


func prompt(t: Array) -> String:
	match str(t[1]):
		"tor":
			if anzahl() < EXP_NOETIG:
				return "Nebeltor: noch zu. Fällt %d Wächter (%d/%d)" % [EXP_NOETIG, anzahl(), EXP_NOETIG]
			if exp_ende > 0.0:
				return "[E] Ins Nebeltal springen"
			if wartet():
				return tr("[E] Zurück ins Nebeltal (weiter auf Stufe %d)") % int(main.prog.nebel_lauf.st)
			return "[E] Expedition ins Nebeltal starten" if main.players_node.get_child_count() < 2 else "[E] Expedition ins Nebeltal starten (deine Freunde werden gefragt)"
		"truhe":
			return "[E] Nebeltruhe öffnen" if truhe_auf else "Nebeltruhe: erst den Nebelriesen auf Stufe %d fällen" % STUFEN
		"karte":
			var kd: Dictionary = KARTEN.get(str(wahl[int(t[2])]) if int(t[2]) < wahl.size() else "", {})
			return "[E] Karte nehmen: %s (%s)" % [kd.n, str(kd.t).replace("\n", " ")] if not kd.is_empty() else ""
		"heim":
			return "[E] Zurück ins Camp"
	return ""


func use(t: Array) -> void:
	match str(t[1]):
		"tor":
			if anzahl() < EXP_NOETIG:
				return
			if exp_ende > 0.0:
				req_rein.rpc_id(1)
			else:
				req_start.rpc_id(1)
		"truhe":
			if truhe_auf:
				req_truhe.rpc_id(1)
		"karte":
			req_karte.rpc_id(1, int(t[2]))
		"heim":
			main.teleport_to(TOR_POS + Vector3(0, 1, 5))


@rpc("any_peer", "call_local", "reliable")
func req_start() -> void:
	if not multiplayer.is_server() or exp_ende > 0.0 or anzahl() < EXP_NOETIG:
		return
	var s: int = main._sender()
	var tag: int = main.echter_tag()
	if int(main.prog.get("exp_tag", -1)) != tag:
		main.prog["exp_tag"] = tag
		main.prog["exp_heute"] = 0
		main.prog["exp_wer"] = {}
	var weiter := wartet()
	dabei = main.prog.nebel_lauf.da.duplicate() if weiter else []
	if not _zaehlen(s):
		return
	if not weiter:
		mit_geld = int(main.prog.get("exp_heute", 0)) < JE_TAG  # mehr Freunde heißt mehr Läufe, aber nicht mehr Geld
		main.prog["exp_heute"] = int(main.prog.get("exp_heute", 0)) + 1
	if weiter:
		_lauf_laden(main.prog.nebel_lauf)
		main.prog.erase("nebel_lauf")
	else:
		exp_ende = _now() + EXP_SEK
		stufe = 1
		karten = []
		wahl = []
		_stufe_spawn()
	main.sync_prog.rpc(main.prog)
	exp_stand.rpc(exp_ende, truhe_auf)
	_lauf_sync()
	main._send_team(0, "%s geht zurück ins Nebeltal! Der Lauf geht auf Stufe %d weiter." % [main._pname(s), stufe] if weiter else "%s startet eine EXPEDITION ins Nebeltal! 15 Minuten, 5 Stufen: Nebelholz fällen, Karten wählen, am Ende der Nebelriese." % main._pname(s))
	if not mit_geld and not weiter:
		main._send_team(0, "Geld und Holz aus dem Nebeltal habt ihr heute schon dreimal geholt. Die Truhe ist trotzdem für jeden voll, der mitkommt.")
	rein.rpc_id(s)
	for p in main.players_node.get_children():
		if p.peer_id != s and p.bekannt():
			_fragen(p.peer_id, main._pname(s))


## Ein Lauf vom letzten Mal wartet am Nebel-Tor (alle, prog kommt über sync_prog)
func wartet() -> bool:
	return not main.prog.get("nebel_lauf", {}).is_empty()


func _wartet_text() -> String:
	return "Eure Expedition wartet auf euch: Am Nebeltor geht es auf Stufe %d weiter." % int(main.prog.nebel_lauf.st)


## Host, für den Spielstand (prog.nebel_lauf): der laufende Lauf. Die Zeit steht, bis jemand wieder durchs Tor geht
func lauf_sichern() -> Dictionary:
	if exp_ende <= 0.0:
		return main.prog.get("nebel_lauf", {})   # wartet noch
	var b := []
	for id in main.specials:
		var s: Dictionary = main.specials[id]
		if s.type in ["nebel", "nebelriese"] and float(s.hp) > 0.0:
			b.append([s.pos.x, s.pos.z, float(s.hp) / float(s.max)])
	return {"rest": maxf(60.0, exp_ende - _now()), "st": stufe, "wahl": wahl, "k": karten, "auf": int(truhe_auf), "geld": int(mit_geld), "da": dabei, "b": b}


func _lauf_laden(d: Dictionary) -> void:
	exp_ende = _now() + float(d.rest)
	stufe = clampi(int(d.st), 1, STUFEN)
	wahl = d.wahl.filter(func(k): return KARTEN.has(k))
	karten = d.k.filter(func(k): return KARTEN.has(k))
	truhe_auf = int(d.auf) == 1
	mit_geld = int(d.geld) == 1
	var mx := _leben()
	for q in d.b:
		main.spawn_special.rpc(main.next_special, "nebelriese" if stufe >= STUFEN else "nebel", 0, Vector3(q[0], EXP_POS.y, q[1]), mx, mx * clampf(float(q[2]), 0.01, 1.0))
		main.next_special += 1
	if d.b.is_empty() and wahl.is_empty() and not truhe_auf:
		_stufe_spawn()


func _leben() -> float:
	return main.zone_hp(main.unlocked_zone) * (30.0 if stufe >= STUFEN else 1.6 + 0.5 * stufe)


## Host: jeder darf JE_TAG mal am Tag mit, egal wie oft die anderen gehen. In einem Lauf zählt es nur einmal
func _zaehlen(s: int) -> bool:
	var nm: String = main._pname(s)
	if nm in dabei:
		return true
	var wer: Dictionary = main.prog.get_or_add("exp_wer", {})
	if int(wer.get(nm, 0)) >= JE_TAG:
		main._tell(s, "Du warst heute schon dreimal im Nebeltal. Ab Mitternacht (echte Uhr) darfst du wieder hinein!")
		return false
	wer[nm] = int(wer.get(nm, 0)) + 1
	dabei.append(nm)
	return true


## Host: kommst du mit? Wer heute schon dreimal war, wird nicht gefragt, außer er gehört schon zu diesem Lauf
func _fragen(id: int, wer: String) -> void:
	if main._pname(id) in dabei or int(main.prog.get("exp_wer", {}).get(main._pname(id), 0)) < JE_TAG:
		main.frage.stellen.rpc_id(id, "nebel", wer, "")


## Einer will zu den anderen ins Nebeltal: gleich am Anfang oder später
@rpc("any_peer", "call_local", "reliable")
func req_rein() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	if exp_ende <= 0.0:
		main._tell(s, "Die Expedition ist schon vorbei.")
	elif _zaehlen(s):
		main.sync_prog.rpc(main.prog)
		rein.rpc_id(s)


@rpc("authority", "call_local", "reliable")
func rein() -> void:
	if main.local_player:
		main.teleport_to(EXP_POS + Vector3(randf_range(-3, 3), 1, EXP_R - 10.0))
		main.play_sfx("fanfare")


## Host: wer war dabei und ist noch da? Die bekommen, was in der Truhe liegt
func _drin() -> Array:
	return main.players_node.get_children().filter(func(p): return main._pname(p.peer_id) in dabei and im_tal(p.peer_id))


func _stufe_spawn() -> void:
	var mx := _leben()
	if stufe >= STUFEN:
		var rid: int = main.next_special
		main.next_special += 1
		main.spawn_special.rpc(rid, "nebelriese", 0, EXP_POS + Vector3(0, 0, -26), mx, mx)
		main._send_team(0, "Stufe %d: der NEBELRIESE erwacht! Gemeinsam geht es schneller." % stufe)
		return
	var belegt: Array = []
	for k in baeume_fuer(stufe):
		var p := _tal_spot(belegt)
		belegt.append(p)
		var id: int = main.next_special
		main.next_special += 1
		main.spawn_special.rpc(id, "nebel", 0, p, mx, mx)


## Freier Platz für einen Nebelholz-Baum: weg von Mitte, Karten, Rückweg-Tor, Pilzen und anderen Bäumen
func _tal_spot(belegt: Array) -> Vector3:
	var best := EXP_POS + Vector3(30, 0, 0)
	for versuch in 40:
		var a := randf() * TAU
		var p := EXP_POS + Vector3(cos(a), 0, sin(a)) * randf_range(16.0, 50.0)
		var frei := p.distance_to(EXP_POS + Vector3(0, 0, EXP_R - 4.0)) > 10.0 and p.distance_to(EXP_POS + Vector3(0, 0, -26)) > 9.0
		for q in belegt:
			frei = frei and p.distance_to(q) > 6.0
		for pz in pilz_liste():
			frei = frei and p.distance_to(pz[0]) > 2.0 + 1.2 * float(pz[1])
		if frei:
			return p
		best = p
	return best


## Die Pilze im Nebeltal, gleich auf Host und Clients (fester Zufall)
func pilz_liste() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 72
	for k in 60:
		var a := rng.randf() * TAU
		var d := rng.randf_range(12.0, EXP_R)
		var pp := EXP_POS + Vector3(cos(a) * d, 0, sin(a) * d)
		var sc := rng.randf_range(0.7, 2.6)
		var dreh := rng.randf() * TAU
		# kein Pilz im Nebel-Riesen oder im Rückweg-Tor
		if pp.distance_to(EXP_POS + Vector3(0, 0, -26)) < 5.0 + 1.2 * sc or pp.distance_to(EXP_POS + Vector3(0, 0, EXP_R - 4.0)) < 4.5 + 1.2 * sc:
			continue
		out.append([pp, sc, dreh])
	return out


@rpc("any_peer", "call_local", "reliable")
func req_karte(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= wahl.size() or exp_ende <= 0.0:
		return
	var s: int = main._sender()
	if not im_tal(s):
		return
	var id: String = str(wahl[k])
	karten.append(id)
	wahl = []
	if id == "uhr":
		exp_ende += 120.0
		exp_stand.rpc(exp_ende, truhe_auf)
	stufe += 1
	_stufe_spawn()
	_lauf_sync()
	main._send_team(0, "%s nimmt die Karte %s! Weiter mit Stufe %d." % [main._pname(s), KARTEN[id].n, stufe])


func _lauf_sync() -> void:
	lauf_stand.rpc(stufe, wahl, karten)


@rpc("authority", "call_local", "reliable")
func lauf_stand(st: int, w: Array, k: Array) -> void:
	stufe = st
	wahl = w
	karten = k


@rpc("authority", "call_local", "reliable")
func exp_stand(ende: float, auf: bool) -> void:
	exp_ende = ende
	truhe_auf = auf
	truhe_los = truhe_los and auf
	if ende <= 0.0:
		main.frage.weg("nebel")
	if ende <= 0.0 and main.local_player and main._flat(main.local_player.global_position).distance_to(main._flat(EXP_POS)) < EXP_R + 30.0:
		main.teleport_to(TOR_POS + Vector3(randf_range(-2, 2), 1, 5))


@rpc("any_peer", "call_local", "reliable")
func req_truhe() -> void:
	if not multiplayer.is_server() or not await main.netzwelt.war_bei(main._sender(), EXP_POS, 3.0) or not truhe_auf or exp_ende <= 0.0:
		return
	truhe_oeffnen(main._sender())


## Host: mit [E] oder mit der Axt (aufhieb.gd). Erst hüpft die Beute heraus, dann geht es zurück ins Camp
func truhe_oeffnen(s: int) -> void:
	if truhe_los or not truhe_auf or exp_ende <= 0.0:
		return
	los_stand.rpc(true)
	main.funktionen.aufhieb.auf("n0", [["taler", 9], ["juwel", 2], ["gold", 1 + n_karte("gold")]], s)
	get_tree().create_timer(3.4).timeout.connect(func():
		if truhe_los and exp_ende > 0.0 and main.in_game:
			_exp_schluss(true))


@rpc("authority", "call_local", "reliable")
func los_stand(an: bool) -> void:
	truhe_los = an


func _exp_schluss(geschafft: bool) -> void:
	var drin := _drin()   # solange der Lauf noch zählt
	for id in main.specials.keys():
		if main.specials[id].type in ["nebel", "nebelriese"]:
			main.fell_special.rpc(id, Vector3.FORWARD)
	exp_ende = 0.0
	if geschafft:
		var g: float = main.zone_value(main.unlocked_zone) * 150.0 * main.lohn_mult() if mit_geld else 0.0
		main.money += g
		main.prog["expeditionen"] = int(main.prog.get("expeditionen", 0)) + 1
		var s_min := mini(2 + n_karte("glueck"), 4)
		for p in drin:
			var pid: int = p.peer_id
			main._give(pid, "juwel", 2)
			main._give(pid, "gold", 1 + n_karte("gold"))
			main.beute.truhe(pid, p.global_position, s_min)  # jede Nebel-Truhe gibt jedem eine Axt (ab Selten, mit Glückspilz besser)
		main.book_add("expedition")
		if main.bauwerk and main.bauwerk.wett:
			main.bauwerk.wett.team_add("nebeltal", 1.0)  # Update 117: Wochen-Ziel
		var fund := [1 + n_karte("gold"), str(main.beute.SELTEN[s_min].n).to_lower() + "e"]
		main._send_team(0, "EXPEDITION GESCHAFFT! Die Nebeltruhe: %s Geld, 2 Juwelen, %d Goldene Frucht und eine %s Axt für jeden, der dabei war!" % ([main.fmt(g)] + fund) if mit_geld
			else "EXPEDITION GESCHAFFT! Die Nebeltruhe: 2 Juwelen, %d Goldene Frucht und eine %s Axt für jeden, der dabei war!" % fund)
	elif stufe >= 3:
		for p in drin:
			main.beute.truhe(p.peer_id, p.global_position, 1)
		main._send_team(0, "Der Nebel wird zu dicht... zurück ins Camp. Stufe %d erreicht: Wer dabei war, bekommt eine Axt als Trostpreis!" % stufe)
	else:
		main._send_team(0, "Der Nebel wird zu dicht... zurück ins Camp. Stufe %d erreicht. Nächstes Mal schneller!" % stufe)
	stufe = 0
	karten = []
	wahl = []
	_lauf_sync()
	exp_stand.rpc(0.0, false)


# ---------------------------------------------------------------- Bilder

func _boden() -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(EXP_R * 2.4, 2.0, EXP_R * 2.4)
	cs.shape = bs
	cs.position = EXP_POS + Vector3(0, -1, 0)
	b.add_child(cs)
	main.add_child.call_deferred(b)


## Update 224: Vorher war das Tal eine glatte blaue Platte mit 28 glatten Säulen. Beim ersten Besuch kommen der Boden aus dem Wald, Gras, Farne
## und ringsum dicke Bäume aus dem Sternenwald dazu (erst dann, denn die Bäume der Welt sind hier oben noch nicht gerechnet)
func _tal_wald() -> void:
	var g := tal_boden
	tal_boden = null
	if main.mobile:  # am Handy liegt der Boden als Bild der echten Welt da, das reicht nicht bis hierher
		g.material_override = main._mat(Color(0.2, 0.32, 0.38))
		(g.material_override as StandardMaterial3D).uv1_world_triplanar = true
	else:
		var bm: ShaderMaterial = main.boden_mat.duplicate()
		var gras := PackedVector3Array()
		var fleck := PackedColorArray()
		for z in main.MAX_ZONE + 2:
			gras.append(Vector3(0.05, 0.13, 0.17))
			fleck.append(Color(0.07, 0.13, 0.25, 0.24))
		bm.set_shader_parameter("ztint", gras)
		bm.set_shader_parameter("zpatch", fleck)
		g.material_override = bm
	var rng := RandomNumberGenerator.new()
	rng.seed = 224
	var dicke := []
	for i in main.t_pos.size():
		if main.t_zone[i] == 23 and main.t_size[i] == 2 and main.t_state[i] == 0:
			dicke.append(i)
			if dicke.size() == 12:
				break
	var formen := {}
	for reihe in 3 if not dicke.is_empty() else 0:
		var n := 44 + reihe * 8
		for k in n:
			var a := TAU * (k + 0.5 * reihe) / n + rng.randf_range(-0.03, 0.03)
			var i: int = dicke[rng.randi() % dicke.size()]
			var hin := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), EXP_POS + Vector3(cos(a), 0, sin(a)) * (EXP_R + 5.0 + reihe * 7.0 + rng.randf_range(-1.5, 1.5))) * Transform3D(Basis(), -main.tree_pos(i))
			for t in main.tree_teile(i):
				formen.get_or_add(t[0], []).append([hin * (t[1] as Transform3D), t[2], t[3]])
	for form in formen:
		var mmi: MultiMeshInstance3D = main._baum_mmi(form, formen[form].size())
		for j in formen[form].size():
			mmi.multimesh.set_instance_transform(j, formen[form][j][0])
			mmi.multimesh.set_instance_color(j, formen[form][j][1])
			mmi.multimesh.set_instance_custom_data(j, formen[form][j][2])
		main.add_child(mmi)
	for art in [["Gras", 420, 0.9, 1.6, Color(0.3, 0.5, 0.56)], ["Farn", 110, 1.0, 1.8, Color(0.26, 0.42, 0.62)]]:
		var xs := []
		var cs := []
		for k in art[1]:
			var a := rng.randf() * TAU
			var p := EXP_POS + Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * EXP_R
			if p.distance_to(EXP_POS + Vector3(0, 0, EXP_R - 4.0)) < 6.0 or p.distance_to(EXP_POS + Vector3(0, 0, 7.5)) < 9.0:  # Tor und Karten bleiben frei
				continue
			xs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(art[2], art[3])), p))
			cs.append(Color(art[4], 0.0))
		main.add_child(main.unterholz.feld(main.glb_mesh(main.unterholz.GLB, art[0]), xs, cs, 70.0))


func _nebeltal() -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(EXP_R * 3.2, EXP_R * 3.2)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.16, 0.24, 0.3)
	g.material_override = gm
	g.position = EXP_POS
	main.add_child(g)
	tal_boden = g
	var pilz: Mesh = main.glb_mesh(GLB, "NebelPilz")
	for pz in pilz_liste():
		var m := MeshInstance3D.new()
		m.mesh = pilz
		m.position = pz[0]
		m.scale = Vector3.ONE * float(pz[1])
		m.rotation.y = float(pz[2])
		main.add_child(m)
	_karten_bauen()
	for k in 5:
		var l := OmniLight3D.new()
		l.light_color = Color(0.45, 0.7, 1.0)
		l.light_energy = 2.5
		l.omni_range = 40.0
		var a := TAU * k / 5.0
		l.position = EXP_POS + Vector3(cos(a) * 30.0, 6, sin(a) * 30.0)
		main.add_child(l)
	var heim := MeshInstance3D.new()
	heim.mesh = main.glb_mesh(GLB, "ExpTor")
	heim.position = EXP_POS + Vector3(0, 0, EXP_R - 4.0)
	main.add_child(heim)
	var hn := MeshInstance3D.new()
	hn.mesh = main.glb_mesh(GLB, "ExpNebel")
	hn.position = heim.position
	main.add_child(hn)
	hud = Label.new()
	hud.add_theme_font_size_override("font_size", 26)
	hud.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	hud.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.12))
	hud.add_theme_constant_override("outline_size", 8)
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud.offset_top = 150
	hud.offset_left = -200  # Update 224: zwei kurze Zeilen, eine lange lag über der Meldung links und der Ziel-Tafel rechts
	hud.offset_right = 200
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.visible = false


## Update 116: drei stehende Nebel-Karten in der Mitte (wie Karten aus Stein, Text steht direkt drauf)
func _karten_bauen() -> void:
	var holz := StandardMaterial3D.new()
	holz.albedo_color = Color(0.22, 0.2, 0.3)
	main.pixelize_mat(holz, 0.5)
	for k in 3:
		var n := Node3D.new()
		n.position = EXP_POS + KARTE_POS[k]
		n.rotation.y = -0.35 * (k - 1)  # leicht zum Ankommenden gedreht
		n.visible = false
		main.add_child(n)
		var sockel := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(2.2, 0.4, 0.9)
		sockel.mesh = sm
		sockel.material_override = holz
		sockel.position = Vector3(0, 0.2, 0)
		n.add_child(sockel)
		var karte := Node3D.new()
		karte.position = Vector3(0, 1.95, 0)
		n.add_child(karte)
		var rahmen := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(1.9, 2.9, 0.22)
		rahmen.mesh = rm
		rahmen.material_override = holz
		karte.add_child(rahmen)
		var flaeche := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(1.6, 2.55, 0.06)
		flaeche.mesh = fm
		flaeche.position = Vector3(0, 0, 0.13)
		var fmat := StandardMaterial3D.new()
		fmat.emission_enabled = true
		fmat.emission_energy_multiplier = 0.8
		main.pixelize_mat(fmat, 0.35)
		flaeche.material_override = fmat
		karte.add_child(flaeche)
		var txt := Label3D.new()
		txt.font_size = 44
		txt.pixel_size = 0.0055
		txt.outline_size = 10
		txt.outline_modulate = Color(0.05, 0.05, 0.12)
		txt.position = Vector3(0, 0, 0.18)
		txt.autowrap_mode = TextServer.AUTOWRAP_WORD
		txt.width = 270.0
		karte.add_child(txt)
		var licht := OmniLight3D.new()
		licht.light_energy = 1.4
		licht.omni_range = 6.0
		licht.position = Vector3(0, 1.8, 1.2)
		n.add_child(licht)
		karte_nodes.append({"n": n, "karte": karte, "mat": fmat, "txt": txt, "licht": licht})


func _karten_vis() -> void:
	var sig := "%s|%s" % [wahl, exp_ende > 0.0]
	if sig != karte_sig:
		karte_sig = sig
		for k in karte_nodes.size():
			var kn: Dictionary = karte_nodes[k]
			var da: bool = exp_ende > 0.0 and k < wahl.size()
			kn.n.visible = da
			if da:
				var kd: Dictionary = KARTEN[str(wahl[k])]
				kn.mat.albedo_color = Color(kd.c).darkened(0.35)
				kn.mat.emission = Color(kd.c) * 0.5
				kn.licht.light_color = kd.c
				kn.txt.text = "%s\n\n%s" % [str(kd.n).to_upper(), kd.t]
	for k in karte_nodes.size():
		if karte_nodes[k].n.visible:
			karte_nodes[k].karte.position.y = 1.95 + 0.12 * sin(Time.get_ticks_msec() * 0.002 + k * 2.0)


func _vis() -> void:
	_karten_vis()
	_schild_vis()
	if hud and hud.get_parent() == null and main.ui_root:
		main.ui_root.add_child(hud)
	if tor_nebel:
		tor_nebel.visible = anzahl() >= EXP_NOETIG
		if tor_nebel.visible:
			tor_nebel.scale = Vector3(1.0 + 0.03 * sin(Time.get_ticks_msec() * 0.003), 1, 1)
	var n := mini(anzahl(), 24)
	while steine.size() < n:  # ein Waechter-Stein pro gefallenem Waechter, abwechselnd links und rechts vom Tor, von vorn nach hinten. Alle in einem Haufen steckten im Schild und in Bäumen
		var k := steine.size()
		var m := MeshInstance3D.new()
		m.mesh = main.glb_mesh(GLB, "WStein")
		var seite := -1.0 if k % 2 == 0 else 1.0
		m.position = STEIN_POS + Vector3(seite * (5.2 + (k / 2 % 2) * 1.3), 0, -(k / 4) * 1.4)
		for i in m.mesh.get_surface_count():  # die Rune soll blau leuchten und nicht weiß wie ein Bildschirm
			var st := m.mesh.surface_get_material(i) as BaseMaterial3D
			if st and st.emission_enabled:
				if stein_rune == null:
					stein_rune = st.duplicate()
					stein_rune.emission_energy_multiplier *= 0.3
				m.set_surface_override_material(i, stein_rune)
		m.rotation.y = PI
		main.add_child(m)
		steine.append(m)
	if hud:
		var drin: bool = exp_ende > 0.0 and main.local_player != null and main._flat(main.local_player.global_position).distance_to(main._flat(EXP_POS)) < EXP_R + 20.0
		hud.visible = drin
		if drin:
			var rest := maxf(0.0, exp_ende - _now())
			var was := "Nebelholz: %d übrig" % _nebel_rest()
			if truhe_auf:
				was = "Truhe in der Mitte offen!"
			elif not wahl.is_empty():
				was = "Karte in der Mitte wählen!"
			elif stufe >= STUFEN:
				was = "Fällt den NEBELRIESEN!"
			hud.text = "NEBELTAL  Stufe %d/%d   %d:%02d\n%s" % [stufe, STUFEN, int(rest) / 60, int(rest) % 60, was]


## Update 116: Selbsttest für den Nebeltal-Lauf (Host). "" = alles gut.
func selbsttest_lauf() -> String:
	var me = main._player(1)
	if me == null:
		return "kein spieler"
	var alt_pos: Vector3 = me.global_position
	main.prog.erase("exp_tag")
	if exp_ende > 0.0:
		_exp_schluss(false)
	main.prog["exp_heute"] = 0
	var gast: Node3D = main._spawn_player(76)  # ein Freund, der im Camp bleibt
	gast.set_meta("drin", true)
	gast.roh_name = "Lina"
	gast.player_name = "Lina"
	req_start()
	var gast_ort: Vector3 = gast.global_position
	var allein := im_tal(76) or dabei != [main._pname(1)]
	exp_stand(exp_ende, false)
	gast.free()
	if allein or gast_ort.distance_to(EXP_POS) < EXP_R:
		return "freund mitgerissen %s" % [dabei]
	if stufe != 1 or _nebel_rest() != baeume_fuer(1) or exp_ende <= 0.0:
		return "start stufe=%d rest=%d" % [stufe, _nebel_rest()]
	me.global_position = EXP_POS + Vector3(0, 1, 10)
	for st in range(1, STUFEN):
		for id in main.specials.keys():
			if main.specials.has(id) and main.specials[id].type == "nebel":
				var s: Dictionary = main.specials[id]
				main.fell_special.rpc(id, Vector3.FORWARD)
				on_nebel(s, "Test")
		if wahl.size() != 3:
			return "karten stufe %d: %s" % [st, wahl]
		var k := maxi(0, wahl.find("klinge"))
		req_karte(k)
		if karten.size() != st or stufe != st + 1 or not wahl.is_empty():
			return "karte stufe %d: %s %d" % [st, karten, stufe]
		if st < STUFEN - 1 and _nebel_rest() != baeume_fuer(stufe):
			return "baeume stufe %d: %d" % [stufe, _nebel_rest()]
	if not "klinge" in karten and lauf_mult(1, false) != 1.0:
		return "mult ohne klinge"
	if "klinge" in karten and lauf_mult(1, false) <= 1.0:
		return "klinge wirkt nicht"
	var rid := _riese_id()
	if rid < 0 or _nebel_rest() != 0:
		return "riese fehlt"
	var rs: Dictionary = main.specials[rid]
	var wache: int = -1
	if _waechter_id() < 0:   # Runde 210: im Wald steht nebenbei ein Wächter, trotzdem wehrt sich der Riese
		wache = main.next_special
		main.next_special += 1
		main.spawn_special.rpc(wache, "waechter", 0, waechter_pos(10), 9.0, 9.0)
	var alt_n := atk_n
	rs["last"] = Time.get_ticks_msec()
	atk_acc = ATTACK_S
	_angriff(0.1)
	if wache >= 0:
		main.fell_special.rpc(wache, Vector3.FORWARD)
	if atk_n != alt_n + 1:
		return "riese wehrt sich nicht"
	main.fell_special.rpc(rid, Vector3.FORWARD)
	on_riese(rs, "Test")
	if not truhe_auf:
		return "truhe zu"
	var m0: float = main.money
	var a0 := int(main.beute.daten(main._pname(1)).n)
	var lade := _selbsttest_lauf_laden()
	if lade != "":
		return lade
	req_truhe()
	if not truhe_los:
		return "truhe geht nicht auf"
	_exp_schluss(true)  # sonst erst, wenn die Beute draußen ist
	if stufe != 0 or exp_ende > 0.0 or main.money <= m0 or not karten.is_empty():
		return "ende stufe=%d" % stufe
	if int(main.beute.daten(main._pname(1)).n) <= a0:
		return "keine axt"
	# Drei Mal am Tag je Spieler. Geht dann ein anderer, gibt es kein Geld mehr
	main.prog["exp_wer"] = {main._pname(1): JE_TAG}
	req_start()
	if exp_ende > 0.0:
		return "viertes Mal"
	main.prog["exp_wer"] = {}
	main.prog["exp_heute"] = JE_TAG
	req_start()
	m0 = main.money
	me.global_position = EXP_POS + Vector3(0, 1, 10)
	_exp_schluss(true)
	if mit_geld or main.money != m0:
		return "vierter Lauf zahlt"
	main.prog["exp_heute"] = 0
	me.global_position = alt_pos
	print("NEBELTAL selbsttest ok, Stufen ", STUFEN, " Äxte ", main.beute.aexte_von(main._pname(1)).size())
	return ""


# ---------------------------------------------------------------- Update 117: Wurzel-Schild und Rollen
## Wer am Wächter kämpft, sieht alle ~30 s einen Wurzel-Schild: dann stehen 2-4 leuchtende Wurzel-Knoten um ihn herum.
## Solange einer steht, macht der Stamm nur 15 % Schaden. Rollen ergeben sich von selbst: Wurzelhacker an die Knoten,
## Fäller am Stamm. Allein geht es auch, dann eben erst Knoten, dann Stamm.

const SCHILD_S := 28.0
const SCHILD_MULT := 0.15
const SCHILDE := 4              # so oft in einem Kampf, sonst wartete man bei den späten länger, als man hackte
var schild_acc := 0.0
var schild_an := false
var schild_mesh: MeshInstance3D


func knoten_ids() -> Array:
	var out := []
	for id in main.specials:
		if main.specials[id].type == "knoten":
			out.append(id)
	return out


func schild_mult(typ: String, wer := 0) -> float:
	if typ != "waechter":
		return 1.0
	return SCHILD_MULT if not trick.laeuft() and not knoten_ids().is_empty() else trick.mult(wer)


func _schild(delta: float) -> void:
	var id := _waechter_id()
	if id < 0:
		schild_acc = 0.0
		return
	var s: Dictionary = main.specials[id]
	if float(s.hp) <= 0.0 or Time.get_ticks_msec() - int(s.get("last", 0)) > 4000 or trick.laeuft() or not knoten_ids().is_empty():
		return
	schild_acc += delta
	if schild_acc < SCHILD_S or int(s.get("schilde", 0)) >= SCHILDE:
		return
	schild_acc = 0.0
	s["schilde"] = int(s.get("schilde", 0)) + 1
	if not trick.start(id):
		schild_hoch(id)


func schild_hoch(id: int) -> void:
	var s: Dictionary = main.specials[id]
	var n: int = clampi(main.funktionen.team.quatsch.hier(s.pos), 2, 4)  # zu zweit nicht mehr als allein, sonst dauert es mit Freund länger
	var z: int = maxi(1, int(s.zone))
	var mx: float = main.zone_hp(z) * 0.5
	var orte: Array = trick._plaetze(s, n, float(s.r) + 4.5)
	for p in orte:
		var kid: int = main.next_special
		main.next_special += 1
		main.spawn_special.rpc(kid, "knoten", 0, p, mx, mx)
	if orte.is_empty():
		return
	schild_fx.rpc(true)
	main._send_team(0, "Der WÄCHTER zieht einen WURZELSCHILD hoch! Wurzelhacker an die %d Knoten, Fäller bleiben am Stamm." % orte.size())


## Kein Knoten in einem Baumstamm, Felsen-frei prüft lager nicht: nur Bäume und andere Knoten
func _knoten_frei(p: Vector3) -> bool:
	var k0 := Vector2i(floori(p.x / main.CHUNK), floori(p.z / main.CHUNK))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for j in main.chunk_trees.get(k0 + Vector2i(dx, dz), PackedInt32Array()):
				if main.t_state[j] == 0 and main._flat(main.tree_pos(j)).distance_to(p) < main.tree_r(j) + 1.2:
					return false
	for id in knoten_ids():
		if main._flat(main.specials[id].pos).distance_to(p) < 2.5:
			return false
	# Runde 201: vor Zone 5 steckte eine Trommel des Schnarchers hinter dem Holzlaster
	return not main._truck_spots(clampi(main.zone_at(p), 1, main.MAX_ZONE)).any(func(t): return main._flat(t).distance_to(main._flat(p)) < 6.5)


func on_knoten(s: Dictionary, who: String, sender: int, kid := -1) -> void:
	if trick.knospe(kid, s.pos):
		return
	var rest := knoten_ids().size()
	var w := _waechter_id()  # nach außen, im Stamm kam keiner an das Harz heran
	var weg: Vector3 = main._flat(s.pos - main.specials[w].pos).normalized() * 1.5 if w >= 0 else Vector3.ZERO
	main._server_spawn_drop(main._flat(s.pos) + weg, "harz", 0)
	if rest > 0:
		main._send_team(0, "%s zerschlägt einen Wurzelknoten! Noch %d." % [who, rest])
		return
	schild_acc = 0.0
	schild_fx.rpc(false)
	main._send_team(0, "Der Wurzelschild ist weg! Jetzt alle an den Stamm!")


## Host: wer dazukommt, sieht den Wurzel-Schild und den Lauf im Nebeltal und darf noch mit
func fuer_neue(id: int) -> void:
	if exp_ende > 0.0:
		lauf_stand.rpc_id(id, stufe, wahl, karten)
		exp_stand.rpc_id(id, exp_ende, truhe_auf)
		get_tree().create_timer(12.0).timeout.connect(func():   # erst soll er sich umsehen können
			var drin := _drin()
			if exp_ende - _now() > 60.0 and main._player(id) and main._player(id).bekannt() and not im_tal(id) and not drin.is_empty():
				_fragen(id, main._pname(drin[0].peer_id)))
	elif wartet():   # allen anderen hat es der Gastgeber gleich nach dem Laden gesagt
		main._tell(id, _wartet_text())
	if trick.laeuft():
		trick.fuer_neue(id)
	elif schild_an:
		schild_fx.rpc_id(id, true)


@rpc("authority", "call_local", "reliable")
func schild_fx(an: bool) -> void:
	schild_an = an
	if headless:
		return
	main.play_sfx("warnung" if an else "perfekt")


func _schild_vis() -> void:
	var id := _waechter_id()
	var zeigen: bool = schild_an and id >= 0 and not trick.laeuft()
	if not zeigen:
		if schild_mesh:
			schild_mesh.visible = false
		return
	var s: Dictionary = main.specials[id]
	if schild_mesh == null:
		schild_mesh = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.radial_segments = 16
		schild_mesh.mesh = cm
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(0.45, 1.0, 0.55, 0.22)
		schild_mesh.material_override = mat
		schild_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.add_child(schild_mesh)
	var cm2: CylinderMesh = schild_mesh.mesh
	cm2.top_radius = float(s.r) + 0.9
	cm2.bottom_radius = float(s.r) + 1.1
	cm2.height = 7.0
	schild_mesh.position = main._flat(s.pos) + Vector3(0, 3.5, 0)
	schild_mesh.visible = true
	schild_mesh.rotation.y += 0.01


## Selbsttest (Host): Schild hoch, Stamm macht weniger Schaden, Knoten weg, Schild weg. "" = gut.
func selbsttest_schild() -> String:
	var id := _waechter_id()
	if id < 0:
		return "kein wächter"
	schild_hoch(id)
	var kn := knoten_ids()
	if kn.size() < 2 or schild_mult("waechter") != SCHILD_MULT:
		return "schild hoch %d" % kn.size()
	for kid in kn:
		var ks: Dictionary = main.specials[kid]
		main.fell_special.rpc(kid, Vector3.FORWARD)
		on_knoten(ks, "Test", 1)
	if not knoten_ids().is_empty() or schild_mult("waechter") != 1.0:
		return "schild weg"
	var arten: String = trick.selbsttest(id)
	if arten != "":
		return arten
	var laden_ := _selbsttest_laden()
	if laden_ != "":
		return laden_
	if main.zone_kosten(maxi(AB_ZONE, main.unlocked_zone + 1)) != 0.0:
		return "zone kostet noch"
	return ""


## Selbsttest: den Lauf auf jeder Stufe speichern und laden, zuletzt mit offener Truhe (so bleibt er stehen)
func _selbsttest_lauf_laden() -> String:
	var war_k := karten.duplicate()
	for st in [2, STUFEN, 0]:
		if st > 0:
			truhe_auf = false
			stufe = st
			_stufe_spawn()
			for id in main.specials:
				if main.specials[id].type in ["nebel", "nebelriese"]:
					main.specials[id].hp = main.specials[id].max * 0.5
		else:
			truhe_auf = true
			stufe = STUFEN
		var soll := [stufe, _nebel_rest(), _riese_id() >= 0, truhe_auf, dabei.duplicate(), war_k]
		var heute := int(main.prog.exp_heute)
		var rest := exp_ende - _now()
		var d: Dictionary = JSON.parse_string(JSON.stringify(lauf_sichern()))
		if not main.netzwelt.KOPIE._passt({"nebel_lauf": d}, main.netzwelt.KOPIE.FORM):
			return "nebel laden: Kopie für Freunde passt nicht %s" % d
		for id in main.specials.keys():
			if main.specials[id].type in ["nebel", "nebelriese"]:
				main.fell_special(id, Vector3.FORWARD)
		exp_ende = 0.0
		stufe = 0
		karten = []
		dabei = []
		truhe_auf = false
		main.prog["nebel_lauf"] = d
		if lauf_sichern() != d:
			return "nebel laden: wartet nicht"
		req_start()
		var ist := [stufe, _nebel_rest(), _riese_id() >= 0, truhe_auf, dabei, karten]
		if ist != soll or absf(exp_ende - _now() - maxf(60.0, rest)) > 2.0 or wartet() or int(main.prog.exp_heute) != heute:
			return "nebel laden Stufe %d: %s statt %s" % [st, ist, soll]
		for id in main.specials.keys():
			if main.specials[id].type in ["nebel", "nebelriese"]:
				if absf(main.specials[id].hp / main.specials[id].max - 0.5) > 0.01:
					return "nebel laden Leben"
				main.fell_special(id, Vector3.FORWARD)
	return ""


## Selbsttest: jeden Trick und den Wurzel-Schild speichern, neu laden und zu Ende bringen. Ohne die Angaben (alter Stand) steht er mit vollem Leben da
func _selbsttest_laden() -> String:
	var her: Vector3 = main.local_player.global_position
	var fehler := ""
	for a in trick.ARTEN.keys() + ["alt"]:
		var id := _waechter_id()
		var s: Dictionary = main.specials[id]
		main.local_player.global_position = s.pos + Vector3(0, 1, 7)
		trick.erzwungen = [a] if a != "alt" else []
		trick.zuletzt = {}
		s.hp = s.max * 0.4
		if a == "wurzel":
			schild_hoch(id)
		elif a != "alt":
			trick.start(id)
		var war := [trick.art, trick.n, trick.orte.size(), knoten_ids().size()]
		var k: Dictionary = JSON.parse_string(JSON.stringify(sichern()))
		if not main.netzwelt.KOPIE._passt({"waechter_kampf": k}, main.netzwelt.KOPIE.FORM):
			fehler = "%s: Kopie für Freunde passt nicht %s" % [a, k]
		for weg in knoten_ids() + [id]:
			main.fell_special(weg, Vector3.FORWARD)
		trick.ende()
		schild_an = false
		trick.verdutzt = 0.0
		if a != "alt":
			main.prog["waechter_kampf"] = k
		main.local_player.global_position = s.pos + Vector3(300, 1, 0)
		spawn_acc = -6.0
		_host_tick(0.01)
		id = _waechter_id()
		if id < 0:
			return "%s: nach dem Laden steht keiner da" % a
		s = main.specials[id]
		if a == "alt":
			if s.hp != s.max or s.has("wartet"):
				fehler = "alter Stand: Leben %.2f" % (s.hp / s.max)
			break
		if absf(s.hp / s.max - 0.4) > 0.001 or [trick.art, trick.n, trick.orte.size(), knoten_ids().size()] != war or schild_an != (war[0] != "" or war[3] > 0) or main.prog.has("waechter_kampf"):
			fehler = "%s nach dem Laden: Leben %.2f, %s statt %s" % [a, s.hp / s.max, [trick.art, trick.n, trick.orte.size(), knoten_ids().size()], war]
		trick._process(60.0)
		trick.host_tick(60.0)
		if trick.art != war[0]:
			fehler = "%s wartet nicht, bis jemand da ist" % a
		main.local_player.global_position = s.pos + Vector3(0, 1, 7)
		_host_tick(0.01)
		if s.has("wartet"):
			fehler = "%s wartet immer noch" % a
		for schritt in 80:
			if trick.art == "":
				break
			trick._vormachen(s, main.local_player)
			trick.t += 0.3
			trick.host_tick(0.3)
		if trick.art != "" or a != "wurzel" and war[0] != "" and trick.verdutzt <= 0.0:
			fehler = "%s geht nach dem Laden nicht auf" % a
		if fehler != "":
			break
	trick.erzwungen = []
	trick.n_trick = 0
	trick.verdutzt = 0.0
	main.local_player.global_position = her
	return fehler
