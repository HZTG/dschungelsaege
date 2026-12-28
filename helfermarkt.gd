extends Node
## Update 77 Shabti-Prinzip, Helfer-Plan "Holz-Shabtis" (Adrian: "Helfer sind ein Nebenbonus, nie das Haupteinkommen"):
## - Bewerber stehen an der Bewerber-Bank am Lagerfeuer (höchstens 3). Alle 2 Minuten kommt ein neuer über den Weg
##   ins Camp gelaufen, wenn ein Platz frei ist. Keine Glocke, kein Neu-Würfeln.
## - [E] am Bewerber: eingestellt, und er sitzt gleich auf deiner Schulter.
## - Wo man ihn absetzt, das ist seine Arbeit: an einem Sitz eines Arbeitsorts (helfersitze.gd), im Wald (Fäller),
##   am Feuer (Pause). Sonst hat er keine Arbeit und wartet am Feuer. Zur Bank tragen + [E] = entlassen.
## - Alle Helfer-Arten sind gleich stark (die Art ist nur das Aussehen), der Preis hängt an der Crew-Größe.
## - Crew-Plätze: 2 am Anfang, jeder Ausbau des Helfer-Markts (Baumeister-Hütte) gibt einen mehr, bis 6.
## Daten (Host): prog.hw = Crew [{n, xp, mood, task, tr, k, beruf?, post?, exp?}], prog.bew = Bewerber [{k, n, tr, gold}],
## prog.bew_t Zeit des letzten Bewerbers, prog.crew_v Migration (1 = Update 77, 2 = Helfer-Plan).

var main: Node

const START_PLAETZE := 2
const MAX_PLAETZE := 6
const PLATZ_PREIS := [0, 0, 0, 1500.0, 25000.0, 400000.0, 6000000.0, 120000000.0]  # alte gekaufte Plätze (nur Erstattung)
const BANK_N := 3
const NEU_ALLE := 120.0
const GOLD_CHANCE := 0.08
const GOLD_XP := 16.0          # Level 3
const PREIS_STAMM := 25.0      # Preis = so viele Stamm-Werte der besten Zone, x1.8 je Helfer in der Crew
const ARTEN := 7               # Helfer-Arten 0..6 als Bewerber (der Drohnen-Schwarm passt nicht in den Dschungel)
const BANK_PLATZ := AABB(Vector3(-1.5, 0.05, -1.0), Vector3(3.0, 2.2, 1.5))
const ENTLASS_R := 2.6

var bank: Node3D
var bew_key := ""
var figs: Array = []   # [Figur, Schild, Halter, Start (lokal), Weg 0..1]
var alt_bew: Array = []  # wer neu ist, kommt ins Camp gelaufen
var gebaut := false
var platz_t := 0.0
var platziert := 0
var t := 0.0
var acc := 0.0
var blick_i := -1  # Helfer, den ich gerade anschaue (dreht sich zu mir)


func _process(delta: float) -> void:
	if not main.in_game:
		return
	t += delta
	acc += delta
	platz_t += delta
	if bank == null:
		_bank_bauen()
	if (platziert == 0 and platz_t > 1.0) or (platziert == 1 and platz_t > 6.0) or (platziert == 2 and platz_t > 11.0):
		platziert += 1  # nach den anderen Orten (Berufe-Orte bei 0.5 s und 9 s) noch einmal suchen
		_bank_platz()
	if acc >= 2.0:
		acc = 0.0
		if multiplayer.is_server():
			fix()
			var bew: Array = main.prog.get("bew", [])
			if bew.size() < BANK_N and Time.get_unix_time_from_system() - float(main.prog.get("bew_t", 0.0)) > NEU_ALLE:
				bew.append(_neuer())
				main.prog.bew = bew
				main.prog.bew_t = Time.get_unix_time_from_system()
				main.sync_prog.rpc(main.prog)
		elif bank:
			var bp = main.prog.get("bank_platz")
			if typeof(bp) == TYPE_ARRAY and bp.size() == 3:
				bank.global_position = Vector3(float(bp[0]), 0.0, float(bp[1]))
				bank.rotation.y = float(bp[2])
	var key := str(main.prog.get("bew", []))
	if key != bew_key and bank:
		bew_key = key
		_figuren()
	var ziel: Array = target(main.local_player.global_position) if main.local_player else []
	for i in figs.size():
		var f: Node3D = figs[i][0]
		var nah: bool = ziel.size() > 2 and int(ziel[2]) == i
		var weg: float = figs[i][4]
		var fh: Node3D = figs[i][2]
		if weg < 1.0:  # neuer Bewerber läuft über den Weg zur Bank
			weg = minf(1.0, weg + delta / 6.0)
			figs[i][4] = weg
			var von: Vector3 = figs[i][3]
			var sitz := _sitz(i)
			fh.position = von.lerp(sitz, weg)
			f.position.y = absf(sin(t * 9.0 + i)) * 0.15
			var lauf: Vector3 = sitz - von
			f.rotation.y = atan2(-lauf.x, -lauf.z)  # Blick in Laufrichtung (lokal zur Bank)
			(figs[i][1] as Label3D).visible = false
			continue
		fh.position = _sitz(i)
		(figs[i][1] as Label3D).visible = nah or main.helfer2.zeig(f.global_position + Vector3(0, 1.6, 0))
		f.position.y = absf(sin(t * 6.0 + i)) * 0.12 if nah else 0.0  # wer angeschaut wird, hüpft
		f.rotation.y = sin(t * 5.0) * 0.4 if nah else sin(t * 0.5 + i * 2.0) * 0.15


# ================================================================ Regeln

func plaetze() -> int:
	var st: int = main.stationen.stufe("huette") if main.stationen else 1
	return clampi(1 + st, START_PLAETZE, MAX_PLAETZE)


func crew() -> Array:
	return main.prog.get("hw", [])


func sync_helpers() -> void:
	var h := [0, 0, 0, 0, 0, 0, 0, 0]
	for m in crew():
		h[clampi(int(m.get("k", 0)), 0, 7)] += 1
	main.helpers = h


## Name, den noch keiner in der Crew oder auf der Bank hat (Fehler 8: alle hießen "Lotte")
func freier_name() -> String:
	var weg := {}
	for h in crew():
		weg[str(h.n)] = true
	for c in main.prog.get("bew", []):
		weg[str(c.n)] = true
	var frei: Array = main.HELFER_NAMEN.filter(func(n): return not weg.has(n))
	if frei.is_empty():
		frei = main.HELFER_NAMEN
	return frei[randi() % frei.size()]


func _neuer() -> Dictionary:
	return {"k": randi() % ARTEN, "n": freier_name(), "tr": main.HW_TRAITS.keys()[randi() % main.HW_TRAITS.size()], "gold": randf() < GOLD_CHANCE}


func preis(c: Dictionary) -> float:
	return main.zone_value(main.unlocked_zone) * PREIS_STAMM * pow(1.8, crew().size()) * (1.6 if bool(c.get("gold", false)) else 1.0)


## Host: alte Spielstände. v1 (Update 77): Helfer-Stufen werden zur Crew. v2 (Helfer-Plan): Rang -> Level,
## Nachtschicht/Lohn/Schule weg, gekaufte Crew-Plätze erstattet.
func fix() -> void:
	if int(main.prog.get("crew_v", 0)) < 1:
		var old: Array = main._worker_kinds_alt()
		var refund := 0.0
		for i in main.HELPERS.size():
			for j in range(old.count(i), int(main.helpers[i])):
				refund += main.HELPERS[i].price * pow(1.22, j)
		if not main.prog.has("hw"):
			main.prog.hw = []
		main._hw_ensure(old.size())
		main.prog.hw.resize(old.size())
		for i in old.size():
			main.prog.hw[i].k = int(old[i])
		main.prog.crew_n = maxi(3, main.prog.hw.size())
		main.prog.crew_v = 1
		if refund > 0.0:
			main.money += refund
			main.notify.rpc("Zu viele Helfer: %s Geld zurück." % main.fmt(refund))
	if int(main.prog.crew_v) < 2:
		var geld := 0.0
		for p in range(3, mini(int(main.prog.get("crew_n", 3)), PLATZ_PREIS.size())):
			geld += float(PLATZ_PREIS[p])
		for h in crew():
			if int(h.get("rang", 0)) > 0:
				h.xp = maxf(float(h.get("xp", 0.0)), main.hw_xp_fuer(clampi(2 * int(h.rang), 1, main.HW_LVL_MAX)))
			for k in ["rang", "tr_end", "tr_slot", "nacht", "tired"]:
				h.erase(k)
			if int(h.get("k", 0)) >= ARTEN:
				h.k = randi() % ARTEN
			if str(h.get("task", "")) == "sammeln":
				h.beruf = "traeger"
			h.task = "faellen"
		for k in ["crew_n", "streik", "mpost", "nacht_log", "bew_gratis"]:
			main.prog.erase(k)
		var bew: Array = main.prog.get("bew", [])
		main.prog.bew = bew.slice(0, BANK_N)
		main.prog.crew_v = 2
		sync_helpers()
		if geld > 0.0:
			main.money += geld
		if not crew().is_empty():
			main._send_team(0, "Neu bei den Helfern: Trag sie an ihre Arbeitsorte, dort arbeiten sie.%s" % ("  Gekaufte Crew-Plätze: %s Geld zurück." % main.fmt(geld) if geld > 0.0 else ""))
	sync_helpers()
	if main.prog.get("bew", []).is_empty() and not main.prog.has("bew_t"):
		main.prog.bew = []
		for _i in BANK_N:
			main.prog.bew.append(_neuer())
		main.prog.bew_t = Time.get_unix_time_from_system()


# ================================================================ Einstellen, entlassen (Host)

@rpc("any_peer", "call_local", "reliable")
func req_hire(i: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var bew: Array = main.prog.get("bew", [])
	if i < 0 or i >= bew.size():
		return
	if crew().size() >= plaetze():
		main._tell(s, "Die Crew ist voll (%d Plätze). Bau den Helfer-Markt in der Baumeister-Hütte aus oder entlass jemanden." % plaetze())
		return
	var c: Dictionary = bew[i]
	var p := preis(c)
	if main.money < p:
		main._tell(s, main.geld_fehlt(p))
		return
	main.money -= p
	if not main.prog.has("hw"):
		main.prog.hw = []
	main.prog.hw.append({"n": c.n, "xp": GOLD_XP if bool(c.get("gold", false)) else 0.0, "mood": 100.0, "task": "faellen", "tr": c.tr, "k": clampi(int(c.k), 0, ARTEN - 1)})
	bew.remove_at(i)
	main.prog.bew_t = Time.get_unix_time_from_system()  # der nächste Bewerber kommt in 2 Minuten
	sync_helpers()
	main.book_add("helfer%d" % clampi(int(c.k), 0, ARTEN - 1))
	var k: int = crew().size() - 1
	var auf: bool = main._player(s) != null and not traeger.values().has(s) and k < main.WORKER_MAX
	if auf:  # Helfer-Plan: er sitzt gleich auf der Schulter
		traeger_sync.rpc(k, s)
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s gehört jetzt zur Crew!%s%s" % [c.n, " Gold-Bewerber: schon Level 3!" if bool(c.get("gold", false)) else "",
		" Jetzt auf deiner Schulter: Trag deinen Helfer in den Wald und setz ihn mit [E] ab, dann fällt er dort Bäume." if auf else ""])
	main.buy_fx.rpc("helfer%d" % clampi(int(c.k), 0, ARTEN - 1))


## Host: Helfer k verlässt die Crew. Fehler 1: alle Listen, die an der Nummer hängen, rücken mit.
@rpc("any_peer", "call_local", "reliable")
func req_entlassen(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= crew().size():
		return
	var n: String = str(crew()[k].n)
	crew().remove_at(k)
	if k < main.workers.size():
		main.workers.remove_at(k)
	var neu := {}
	for i in traeger:
		if int(i) != k:
			neu[int(i) - 1 if int(i) > k else int(i)] = traeger[i]
	traeger_alle.rpc(neu)
	sync_helpers()
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "%s verabschiedet sich und winkt. Tschüss!" % n)


# ================================================================ Welt: Bewerber-Bank am Lagerfeuer

func _bank_bauen() -> void:
	bank = Node3D.new()
	bank.name = "BewerberBank"
	main.add_child(bank)
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh("res://models/helferdorf.glb", "Bank")
	bank.add_child(mi)
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.4, 0.5, 0.5)
	cs.shape = bs
	cs.position = Vector3(0, 0.25, 0)
	b.add_child(cs)
	bank.add_child(b)
	_bank_platz()


## Freier Platz am Lagerfeuer, die Sitzfläche (lokal -Z) schaut zum Feuer. Nichts darf ineinander stecken.
func _bank_platz() -> void:
	if bank == null:
		return
	if not multiplayer.is_server():
		return  # Clients nehmen den Platz vom Host (prog.bank_platz)
	var feuer: Vector3 = main._flat(main.FIRE_POS)
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var best := 1e12
	var wahl := [bank.global_position, bank.rotation.y]
	for r in [5.5, 6.5, 7.5, 9.0, 10.5]:
		for w in 24:
			var a := w * TAU / 24.0
			var q: Vector3 = feuer + Vector3(cos(a), 0, sin(a)) * float(r)
			bank.global_position = q
			var zu: Vector3 = feuer - q
			bank.rotation = Vector3(0, atan2(-zu.x, -zu.z), 0)
			var s: float = float(r) * 0.5
			if main.lplan.flaeche(q, "", 1.4) != "":  # Sachen vom Lagerfeuer-Platz stehen dort (auch wenn sie erst später geladen werden)
				s += 5000.0
			if _im_startweg(q) or _an_der_band(q):
				s += 5000.0
			if s >= best:  # kann nur noch schlechter werden
				continue
			s += main.berufe.wertung(bank, BANK_PLATZ, alle) if main.berufe else main.stationen._treffer(bank, alle, BANK_PLATZ).size() * 1000.0
			if s < best:
				best = s
				wahl = [q, bank.rotation.y]
		if best < 1000.0:
			break
	bank.global_position = wahl[0]
	bank.rotation.y = wahl[1]
	main.prog.bank_platz = [bank.global_position.x, bank.global_position.z, bank.rotation.y]


## Zwischen Startplatz und Feuer: neue Spieler laufen geradeaus los und blieben an der Bank hängen. Westlich vom Feuer stehen die Notenbahnen (Update 184)
func _im_startweg(q: Vector3) -> bool:
	return absf(q.x - main.SPAWN.x) < 3.4 and q.z > main.FIRE_POS.z or q.x < main.FIRE_POS.x - 1.0 and absf(q.z - main.FIRE_POS.z) < 5.6


## Östlich vom Feuer steht die Band im Halbkreis, davor und dahinter bleibt frei
func _an_der_band(q: Vector3) -> bool:
	return q.x > main.FIRE_POS.x + 1.5 and absf(q.z - main.FIRE_POS.z) < 9.0


## Platz i vor der Bank (lokal). Sie stehen: die Figuren haben keine Knie, sitzend steckten die Beine im Holz.
func _sitz(i: int) -> Vector3:
	return Vector3((float(i) - 1.0) * 1.05, 0.0, -0.72)


func _figuren() -> void:
	for f in figs:
		(f[2] as Node3D).queue_free()
	figs.clear()
	var bew: Array = main.prog.get("bew", [])
	for i in mini(bew.size(), BANK_N):
		var c: Dictionary = bew[i]
		var gold := bool(c.get("gold", false))
		var fh := Node3D.new()
		bank.add_child(fh)
		var f: Node3D = main._make_helper(clampi(int(c.k), 0, main.HELPERS.size() - 1))
		var kp: Array = main.berufe.koerper(f) if main.berufe else []
		if not kp.is_empty():  # große Tiere passen auch auf die Bank
			f.scale = Vector3.ONE * minf(1.0, 0.75 / maxf(0.1, (kp[0] as AABB).size.x))
		fh.add_child(f)
		if not main.funktionen.headless:
			main.funktionen.marotten.dran(f, str(c.n))
		var tr: Dictionary = main.HW_TRAITS.get(str(c.tr), {"name": "?", "desc": ""})
		var lb: Label3D = main._label("%s%s\n%s\n%s" % ["★ " if gold else "", c.n, tr.name, main.fmt(preis(c))], Vector3(0, 2.25, 0), fh, 26)
		lb.modulate = Color(1, 0.85, 0.3) if gold else Color(1, 1, 1)
		lb.visibility_range_end = 16.0
		var neu: bool = gebaut and (i >= alt_bew.size() or str(alt_bew[i]) != str(c))
		var von: Vector3 = Vector3(14.0 if i % 2 == 0 else -14.0, 0, -4.0)  # kommt von der Seite über den Weg
		fh.position = von if neu else _sitz(i)
		figs.append([f, lb, fh, von, 0.0 if neu else 1.0])
		if gold:
			var l := OmniLight3D.new()
			l.light_color = Color(1, 0.8, 0.3)
			l.omni_range = 2.5
			l.light_energy = 1.0
			l.position = Vector3(0, 1.4, 0)
			fh.add_child(l)
	alt_bew = bew.duplicate(true)
	gebaut = true


func bank_pos() -> Vector3:
	return bank.global_position if bank else main._flat(main.FIRE_POS)


## Der Bewerber, den man ANSCHAUT, zählt (bis 4.5 m)
func target(pos: Vector3) -> Array:
	var best := []
	var bs := INF
	var lp = main.local_player
	var fw := Vector2(-sin(lp.yaw), -cos(lp.yaw)) if lp else Vector2.ZERO
	for i in figs.size():
		var fp: Vector3 = figs[i][0].global_position
		var dv := Vector2(fp.x - pos.x, fp.z - pos.z)
		var d := dv.length()
		if d > 4.5 or float(figs[i][4]) < 1.0:
			continue
		var w := absf(fw.angle_to(dv)) if d > 1.2 and fw != Vector2.ZERO else 0.0
		if w > 0.6:
			continue
		var sc := w * 3.0 + d
		if sc < bs:
			bs = sc
			best = ["hmarkt", "bew", i]
	return best


func prompt(tg: Array) -> String:
	var bew: Array = main.prog.get("bew", [])
	var i := int(tg[2])
	if i >= bew.size():
		return ""
	var c: Dictionary = bew[i]
	if crew().size() >= plaetze():
		return "%s möchte mitmachen, aber die Crew ist voll (%d / %d)" % [c.n, crew().size(), plaetze()]
	var tr: Dictionary = main.HW_TRAITS.get(str(c.tr), {"name": "?", "desc": ""})
	return "[E] %s einstellen (%s): %s, %s\n%s %s" % [c.n, main.fmt(preis(c)), tr.name, tr.desc, c.n, main.funktionen.marotten.ueber(str(c.n))]


func use(tg: Array) -> void:
	req_hire.rpc_id(1, int(tg[2]))
	var n: Node3D = figs[int(tg[2])][0] if int(tg[2]) < figs.size() else null
	if n:
		var tw := n.create_tween()
		tw.tween_property(n, "scale", n.scale * Vector3(1.15, 0.85, 1.15), 0.08)
		tw.tween_property(n, "scale", n.scale, 0.18)


## Kopf im Fenster des Helfer-Markts
func fill_kopf(body: Control) -> void:
	var k: PanelContainer = main.guistil.kachel(body, "helfer0", Color(0.6, 0.85, 0.5), "Deine Crew", "Mehr Plätze: Helfer-Markt in der Baumeister-Hütte ausbauen." if plaetze() < MAX_PLAETZE else "Alle Plätze gebaut!", [], "card_max")
	main.guistil.balken(main.guistil.spalte(k), crew().size(), plaetze(), "%d / %d Plätze" % [crew().size(), plaetze()])


# ================================================================ Update 96: Helfer tragen (Adrian: "man soll die helfer tragen können")
## [E] beim Helfer: auf die Schulter nehmen. Hintragen, [E]: absetzen. Wo er abgesetzt wird, ist seine Arbeit.
var traeger := {}  # Helfer-Index -> Peer, der ihn trägt (alle kennen das)


func trage_ich() -> bool:
	return traeger.values().has(main._my_id())


func _mein_helfer() -> int:
	for i in traeger:
		if int(traeger[i]) == main._my_id():
			return int(i)
	return -1


func trage_target(pos: Vector3) -> Array:
	blick_i = -1
	var mi := _mein_helfer()
	if mi >= 0:
		return ["hwt", "ab", mi]
	var lp = main.local_player
	if lp == null:
		return []
	var fw := Vector3(-sin(lp.yaw), 0, -cos(lp.yaw))
	var best := []
	var bd := 3.5  # Helfer-Plan: leichter zu greifen (vorher 2.3 m)
	var hw: Array = main.prog.get("hw", [])
	for i in main.worker_vis.size():
		if traeger.has(i) or (i < hw.size() and hw[i].has("exp")):  # Fehler 7: wer auf Erkundung ist, ist nicht greifbar
			continue
		if not main.worker_vis[i].node.visible:
			continue  # Update 213: marotten.gd zeigt nur die nächsten
		var wp: Vector3 = main.worker_vis[i].node.global_position
		var zu: Vector3 = main._flat(wp) - main._flat(pos)
		var d := zu.length()
		if d < bd and (d < 0.8 or fw.dot(zu.normalized()) > 0.75):
			bd = d
			best = ["hwt", "heben", i]
	if not best.is_empty():
		blick_i = int(best[2])
	return best


## Was passiert, wenn man hier absetzt? [Art, Beruf/Text]: "entlassen", "pause", "sitz", "voll", "wald", "nichts"
func absetz_art(pos: Vector3, i: int) -> Array:
	if main._flat(pos).distance_to(main._flat(bank_pos())) < ENTLASS_R:
		return ["entlassen", ""]
	if main._flat(pos).distance_to(main._flat(main.FIRE_POS)) < 4.5:
		return ["pause", ""]
	var b: String = main.sitze.ort_bei(pos) if main.sitze else ""
	if b != "":
		return ["sitz" if main.sitze.frei(b, i) else "voll", b]
	if main.zone_at(pos) >= 1 and main._dist_c(pos) >= main.ZR[0] and main.cave_of(pos) < 0 and main.zone_at(pos) <= main.unlocked_zone:
		return ["wald", ""]
	return ["nichts", ""]


func trage_prompt(tg: Array) -> String:
	var i := int(tg[2])
	var hw: Array = main.prog.get("hw", [])
	var name: String = str(hw[i].n) if i < hw.size() else "Helfer"
	if tg[1] != "ab":
		return "[E] %s hintragen     [Z] Arbeit geben" % name
	var a := absetz_art(main.local_player.global_position, i)
	match a[0]:
		"entlassen":
			return "[E] %s entlassen (verlässt die Crew)" % name
		"pause":
			return "[E] %s absetzen: Pause am Feuer" % name
		"sitz":
			return "[E] %s absetzen: %s %s" % [name, main.berufe.name_von(a[1]), main.berufe.INFO[a[1]].ort]
		"voll":
			return "Hier ist kein Sitz mehr frei (%s)" % main.berufe.INFO[a[1]].ort
		"wald":
			return "[E] %s absetzen: Fäller in Zone %d" % [name, main.zone_at(main.local_player.global_position)]
	return "[E] %s absetzen (hier gibt es keine Arbeit, trag ihn in den Wald)" % name


func trage_use(tg: Array) -> void:
	if tg[1] == "ab":
		req_absetzen.rpc_id(1)
	else:
		req_heben.rpc_id(1, int(tg[2]))


## Host: trägt der Helfer gerade Holz, fällt es runter, nichts geht verloren
func ladung_ablegen(w: Dictionary) -> void:
	if int(w.state) == 3 or int(w.state) == 7:
		main._server_spawn_drop(w.pos + Vector3(0, 0.5, 0), "holz", float(w.get("val", 10.0)), int(w.get("lz", 1)))


@rpc("any_peer", "call_local", "reliable")
func req_heben(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= main.workers.size() or traeger.has(i):
		return
	var s: int = main._sender()
	var p = main._player(s)
	if i < crew().size() and crew()[i].has("exp"):
		return
	if main.berufe.fahrer.unterwegs(i):
		main._tell(s, "Er ist mit dem Laster unterwegs. Warte, bis er wieder parkt.")
		return
	if p == null or traeger.values().has(s) or main._flat(p.global_position).distance_to(main._flat(main.workers[i].pos)) > 4.0:
		return
	var w: Dictionary = main.workers[i]
	ladung_ablegen(w)
	w.state = 8
	traeger_sync.rpc(i, s)
	main._send_team(0, "")


@rpc("any_peer", "call_local", "reliable")
func req_absetzen() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	for i in traeger.keys():
		if int(traeger[i]) == s:
			_absetzen(int(i), s)
			return


func _absetzen(i: int, s: int) -> void:
	var p = main._player(s)
	var pos: Vector3 = main._flat(p.global_position) + Vector3(-sin(p.yaw), 0, -cos(p.yaw)) * 1.2 if p else main.workers[i].pos
	var a := absetz_art(main._flat(p.global_position) if p else pos, i)
	if a[0] == "voll":
		main._tell(s, "Hier ist kein Sitz mehr frei. Such einen anderen Arbeitsort.")
		return
	traeger_sync.rpc(i, 0)
	if a[0] == "entlassen":
		req_entlassen(i)
		return
	if i >= main.workers.size():
		return
	main.workers[i].pos = pos
	main.workers[i].state = 0
	main.workers[i].t = 0.0
	var hw: Array = crew()
	if i >= hw.size():
		return
	var h: Dictionary = hw[i]
	match a[0]:
		"pause":
			main.berufe.setzen(i, "")
			h.task = "pause"
			main._send_team(0, "%s macht Pause am Feuer." % h.n)
		"sitz":
			main.berufe.setzen(i, a[1])
			main._send_team(0, "%s ist jetzt %s %s." % [h.n, main.berufe.name_von(a[1]), main.berufe.INFO[a[1]].ort])
		"wald":
			main.berufe.setzen(i, "faeller")
			h.post = [snappedf(pos.x, 0.1), snappedf(pos.z, 0.1)]
			main._send_team(0, "%s fällt jetzt Bäume in Zone %d." % [h.n, main.zone_at(pos)])
		_:
			main.berufe.setzen(i, "")
			main._send_team(0, "%s hat noch keine Arbeit. Trag ihn an einen Arbeitsort oder in den Wald." % h.n)


@rpc("authority", "call_local", "reliable")
func traeger_sync(i: int, peer: int) -> void:
	if peer == 0:
		traeger.erase(i)
		if main.local_player:
			main.play_sfx("pop", main.local_player.global_position, -6.0, 0.8)
		return
	traeger[i] = peer
	var p = main._player(peer)
	if p:
		main.play_sfx("pop", p.global_position, -4.0, 1.3)


## Alle: ganze Träger-Liste neu (nach dem Entlassen rücken die Nummern nach)
@rpc("authority", "call_local", "reliable")
func traeger_alle(d: Dictionary) -> void:
	traeger = d


## Host: Träger weg (Verbindung getrennt)? Dann steht der Helfer da, wo er war
func trage_tick() -> void:
	if not multiplayer.is_server():
		return
	for i in traeger.keys():
		var p = main._player(int(traeger[i]))
		if p == null or i >= main.workers.size():
			if i < main.workers.size() or i >= crew().size():
				traeger_sync.rpc(int(i), 0)
			if i < main.workers.size():
				main.workers[i].state = 0
			continue
		main.workers[i].pos = main._flat(p.global_position)
		main.workers[i].yaw = p.yaw


## Alle: getragener Helfer liegt wie ein Sack auf der linken Schulter, Kopf nach vorn
func trage_visual(i: int, n: Node3D) -> bool:
	if not traeger.has(i):
		return false
	var p = main._player(int(traeger[i]))
	if p == null:
		return false
	var b := Basis(Vector3.UP, p.yaw)
	var ego: bool = p == main.local_player and p.first_person  # in der Ich-Sicht weiter weg vom Auge, sonst sieht man nur noch Helfer
	n.global_position = p.global_position + b * (Vector3(-0.8, 0.95, 0.6) if ego else Vector3(-0.55, 1.25, 0.1))
	n.rotation = Vector3(-PI / 2, p.yaw, 0)  # liegt nach vorn gekippt
	return true


func sync_traeger(id: int) -> void:
	traeger_alle.rpc_id(id, traeger)
