extends "res://grosstier.gd"
## Runde 215: Tante Emma, Trudes kleine Schwester, trägt einen Laden auf dem Panzer. Ein echter Tante-Emma-Laden!
## Eingekauft wird nur im Mitlaufen: Wer stehen bleibt, bekommt nichts. Wer oben mitfährt, ist Kassierer und darf auch nichts kaufen.
## An sechs Körben hängt jeden Camp-Tag etwas anderes, eins davon ist die Wundertüte. Jeder zehnte Einkauf ist geschenkt.
## Der Host prüft Laufen, Geld und Karte. Daten: main.prog.emma {Name: Stempel}

const TRUDE := "res://models/spaetzonen.glb"
const PLATZ := AABB(Vector3(-2.5, 0, -4.2), Vector3(5.0, 6.0, 7.4))
const OBEN := 2.86
const KORB_Y := 4.9
const WAREN := [["banane", 5], ["kokos", 2], ["harz", 3], ["pilz", 3], ["honig", 1], ["samen", 5], ["keil", 2], ["sandale", 1], ["scheuche", 1], ["ente", 1], ["feuerwerk", 1], ["kupfer", 2], ["eisen", 1]]
const TUETE := [["banane", 3], ["harz", 2], ["samen", 3], ["ente", 1], ["stiefel", 1], ["pilz", 2], ["keil", 1]]
const FAKTOR := 0.9
const KARTE := 10
const LAUFEN := 0.8           # m/s
const HALLO := ["Frische Ware! Heute besonders langsam für euch unterwegs!", "Kommt mit, kommt mit! Mein Laden hat keine Tür, nur Beine!", "Wer steht, der steht. Wer läuft, der kauft!", "Meine Schwester Trude schläft lieber. Ich mache Umsatz!"]
const STEHT_ := ["Nicht stehen bleiben! Gekauft wird im Gehen!", "Hoppla, da musst du schon mitlaufen, Schätzchen!", "Im Stehen? In MEINEM Laden? Niemals!"]
const DANKE := ["Beehren Sie mich bald wieder! Ich bin nicht zu übersehen.", "Danke! Tüte? Ich habe nur Blätter.", "Gute Wahl! Das hätte ich auch gegessen.", "Klingeling! Vielen Dank!"]
const RAST_ := "Mittagspause! Der Laden ist kurz zu. Gleich geht es weiter."

var kopf: Node3D
var lider: Node3D
var schwanz: Node3D
var glocke: Node3D
var beine: Array = []
var koerbe: Array = []
var gruss := false
var spur: Array = []          # eigener Ort, jede Viertelsekunde
var spur_t := 0.0
var orte := {}                # Host: Spieler -> [Orte]
var orte_t := 0.0


func _init() -> void:
	ab = 3
	bis_zone = 9
	frei = 2.6
	tempo = 1.5
	rast = 14.0
	vorn = 4.0
	box = AABB(Vector3(-1.5, 2.3, -2.0), Vector3(3.0, 3.4, 4.0))


func aufbau() -> void:
	gt("TrudePanzer", Vector3.ZERO, null, TRUDE)
	gt("EmLaden")
	kopf = gt("TrudeKopf", Vector3(0, 1.15, -2.2), null, TRUDE)
	lider = gt("TrudeLider", Vector3.ZERO, kopf, TRUDE)
	gt("EmBrille", Vector3(0, 0.62, -1.52), kopf)
	gt("EmDutt", Vector3(0, 0.95, -0.75), kopf)
	schwanz = gt("TrudeSchwanz", Vector3(0, 1.0, 2.4), null, TRUDE)
	beine = []
	for x in [-1.15, 1.15]:
		for zz in [-1.45, 1.45]:
			beine.append(gt("TrudeBein", Vector3(x, 0.95, zz), null, TRUDE))
	glocke = gt("EmGlocke", Vector3(0.75, 4.72, -1.95))
	fk.schild(drin, "TANTE EMMA", Vector3(0, 4.74, -1.91), 72, Color(0.75, 0.2, 0.18))
	fk.kollision(drin, [[Vector3(2.7, 1.55, 3.3), Vector3(0, 1.975, 0)], [Vector3(3.4, 1.7, 4.6), Vector3(0, 0.95, 0)], [Vector3(3.1, 0.12, 3.7), Vector3(0, 2.78, 0)],
		[Vector3(0.36, 1.0, 3.1), Vector3(1.4, 3.3, 0)], [Vector3(0.36, 1.0, 3.1), Vector3(-1.4, 3.3, 0)]])
	koerbe = []
	for i in 6:
		var k := gt("EmKorb", korb_ort(i) + Vector3(0, KORB_Y - 1.75, 0))
		var bild_ := Sprite3D.new()
		bild_.position = Vector3(0, -2.5, 0)
		bild_.rotation.y = PI * 0.5 if i < 3 else -PI * 0.5
		bild_.no_depth_test = false
		bild_.shaded = false
		bild_.visibility_range_end = 40.0
		k.add_child(bild_)
		var preis_: Label3D = fk.schild(k, "", Vector3(0.27 if i < 3 else -0.27, -2.87, 0), 32, Color(0.28, 0.16, 0.08), PI * 0.5 if i < 3 else -PI * 0.5)
		preis_.visibility_range_end = 16.0
		preis_.outline_size = 8
		preis_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		preis_.width = 1.05 / preis_.pixel_size   # schmaler als der Abstand der Körbe
		preis_.outline_modulate = Color(1.0, 0.94, 0.8)
		koerbe.append([k, bild_, preis_])
	_waren()


## Drei Körbe rechts (+X), drei links
func korb_ort(i: int) -> Vector3:
	return Vector3(2.0 if i < 3 else -2.0, 1.75, -1.15 + 1.15 * (i % 3))


## Heute in Korb i: [Sache, Anzahl]. Korb 5 ist die Wundertüte
func ware(i: int) -> Array:
	if i == 5:
		return ["tuete", 1]
	var tag := int(main.draussen.klima.tage())
	return WAREN[posmod(tag * 5 + i * 3 + tag / 7, WAREN.size())]


func kosten(i: int) -> float:
	var w := ware(i)
	return maxf(fk.preis(1.4), tuete_wert() * 1.3) if w[0] == "tuete" else main.kauf_preis(w[0], w[1], FAKTOR)


## Was in der Wundertüte im Schnitt steckt
func tuete_wert() -> float:
	var g := 0.0
	for w in TUETE:
		g += main.verkauf_max(w[0]) * w[1] / TUETE.size()
	return g


func _waren() -> void:
	if drin == null:
		return
	for i in koerbe.size():
		var w := ware(i)
		var tx: Texture2D = main.icon_tex("item_" + ("kiste" if w[0] == "tuete" else str(w[0])))
		koerbe[i][1].texture = tx
		if tx:
			koerbe[i][1].pixel_size = 0.62 / maxf(tx.get_width(), 1.0)
		koerbe[i][2].text = tr("Wundertüte") if w[0] == "tuete" else ("%d x " % w[1] if w[1] > 1 else "") + tr(main.sache(w[0], w[1]))


func neuer_tag() -> void:
	_waren.call_deferred()


# ---------------------------------------------------------------- Bewegung

func bild(delta: float) -> void:
	var lp = main.local_player
	spur_t -= delta
	if spur_t <= 0.0:
		spur_t = 0.25
		spur.append(main._flat(lp.global_position))
		if spur.size() > 5:
			spur.pop_front()
	if not fk.nah(node, 34.0):
		gruss = false
		return
	if not gruss and fk.nah(node, 12.0):
		gruss = true
		_waren()
		sagen(HALLO[randi() % HALLO.size()], Vector3(0, 6.4, -1.5), 5.0)
		main.play_sfx("glocke", node.global_position, -4.0, 1.4)
	for i in 4:
		var ph := schritt * 1.5 + (PI if i in [1, 2] else 0.0)
		beine[i].rotation.x = 0.0 if steht else sin(ph) * 0.42
		beine[i].position.y = 0.95 + (0.0 if steht else maxf(0.0, cos(ph)) * 0.14)
	kopf.rotation.x = 0.06 * sin(schritt)
	kopf.rotation.y = lerpf(kopf.rotation.y, 0.5 * sin(uhr * 0.7) if steht else 0.15 * sin(uhr * 0.6), minf(1.0, delta * 3.0))
	lider.visible = fmod(uhr, 4.3) < 0.16
	schwanz.rotation.y = sin(uhr * 2.6) * 0.5
	var wippt := 0.0 if steht else 1.0
	glocke.rotation.z = 0.35 * wippt * sin(schritt * 1.5)
	for i in koerbe.size():
		koerbe[i][0].rotation.x = 0.04 * wippt * sin(schritt * 1.5 + i)
		koerbe[i][0].rotation.z = 0.03 * wippt * sin(schritt * 1.5 + i * 2.0)
	if not steht and fmod(schritt * 1.5, PI) < delta * tempo * 2.3:
		main.play_sfx("bell", node.global_position, -16.0, 1.9)


## Läuft der eigene Spieler gerade wirklich mit?
func laeuft() -> bool:
	return spur.size() > 4 and spur[0].distance_to(spur[4]) >= LAUFEN and not steht


# ---------------------------------------------------------------- Host

func host_takt(delta: float) -> void:
	orte_t -= delta
	if orte_t > 0.0:
		return
	orte_t = 0.25
	for p in main.players_node.get_children():
		if p.global_position.distance_to(bei_m(s)) > 12.0:
			orte.erase(p.peer_id)
			continue
		var o: Array = orte.get_or_add(p.peer_id, [])
		o.append(main._flat(p.global_position))
		if o.size() > 5:
			o.pop_front()


@rpc("any_peer", "call_local", "reliable")
func req_kauf(i: int) -> void:
	var id: int = main._sender()
	if i < 0 or i > 5 or not darf(id, 8.0):
		return
	var p: Vector3 = main._player(id).global_position
	var o: Array = orte.get(id, [])
	if ist_oben(p):
		return
	if pause > 0.0:
		sagt_fx.rpc(RAST_)
		return
	if o.size() < 4 or o[0].distance_to(o[-1]) < LAUFEN * 0.6:
		sagt_fx.rpc(STEHT_[randi() % STEHT_.size()])
		return
	kaufen(id, i)


func kaufen(id: int, i: int) -> bool:
	var karte_: Dictionary = main.prog.get("emma", {}).duplicate()
	var wer: String = main._pname(id)
	var st := int(karte_.get(wer, 0))
	var geschenkt := st >= KARTE - 1
	var p := 0.0 if geschenkt else kosten(i)
	if main.money < p:
		main._tell(id, "Dafür reicht euer Geld noch nicht.")
		return false
	main.money -= p
	karte_[wer] = 0 if geschenkt else st + 1
	main.prog["emma"] = karte_
	main.sync_prog.rpc(main.prog)
	var w := ware(i)
	if w[0] == "tuete":
		w = TUETE.pick_random()
	main._give(id, w[0], w[1])
	main._tell(id, "Von Tante Emma: %d %s. %s" % [w[1], main.sache(w[0], w[1]), "Dein zehnter Einkauf, geschenkt!" if geschenkt else "Stempel %d von %d." % [st + 1, KARTE]])
	kauf_fx.rpc(i, randi() % DANKE.size(), geschenkt)
	return true


@rpc("authority", "call_local", "reliable")
func kauf_fx(i: int, satz: int, geschenkt: bool) -> void:
	if drin == null:
		return
	main.play_sfx("kasse", node.global_position)
	main.chips(node.global_transform * korb_ort(i), Color(1.0, 0.85, 0.3), 12)
	if geschenkt:
		main.confetti_at(node.global_transform * (korb_ort(i) + Vector3(0, 1, 0)))
	sagen("Zehn Stempel! Das geht aufs Haus! Also, auf den Panzer." if geschenkt else DANKE[satz], Vector3(0, 6.4, -1.5), 3.5)


@rpc("authority", "call_local", "reliable")
func sagt_fx(satz: String) -> void:
	sagen(satz, Vector3(0, 6.4, -1.5), 3.5)
	if drin:
		main.play_sfx("glocke", node.global_position, -6.0, 1.0)


# ---------------------------------------------------------------- Benutzen

func target(_p: Vector3) -> Array:
	if drin == null or main.local_player == null or main.local_player.ride_t >= 0.0 or not fk.nah(node, 7.0):
		return []
	if ist_oben(main.local_player.global_position):
		return ["glocke"] if fk.schaut(node.global_transform * Vector3(0.75, 4.5, -1.95), 4.0, 0.8) else []
	var best := -1
	var ab_ := 2.6
	for i in 6:
		var w: Vector3 = node.global_transform * korb_ort(i)
		var d: float = w.distance_to(main.local_player.global_position + Vector3(0, 1.4, 0))
		if d < ab_ and fk.schaut(w, 3.0, 0.72):
			ab_ = d
			best = i
	if best >= 0:
		return ["korb", best]
	if fk.schaut(node.global_transform * Vector3(0, 1.4, 2.6), 3.4, 0.8):
		return ["auf"]
	return ["kopf"] if fk.schaut(node.global_transform * Vector3(0, 1.4, -3.3), 3.6, 0.8) else []


func prompt(t: Array) -> String:
	match t[0]:
		"glocke":
			return "[E] Die Ladenglocke läuten"
		"auf":
			return "[E] Hinten in den Laden klettern"
		"kopf":
			return "[E] Tante Emma streicheln"
	if pause > 0.0:
		return "Tante Emma macht Pause. Gleich läuft sie weiter."
	if not laeuft():
		return "Lauf neben Tante Emma her, dann kannst du einkaufen."
	var w := ware(t[1])
	var frei_ := int(main.prog.get("emma", {}).get(main._pname(main._my_id()), 0)) >= KARTE - 1
	var was: String = tr("Wundertüte") if w[0] == "tuete" else "%d %s" % [w[1], tr(main.sache(w[0], w[1]))]
	return tr("[E] %s mitnehmen, heute geschenkt") % was if frei_ else tr("[E] %s kaufen: %s") % [was, main.fmt(kosten(t[1]))]


func use(t: Array) -> void:
	match t[0]:
		"auf":
			hoch(Vector3(0, OBEN + 0.12, 0.9))
		"glocke":
			req_glocke.rpc_id(1)
		"kopf":
			req_streicheln.rpc_id(1)
		"korb":
			req_kauf.rpc_id(1, t[1])


@rpc("any_peer", "call_local", "reliable")
func req_glocke() -> void:
	if darf(main._sender(), 8.0):
		sagt_fx.rpc(HALLO[randi() % HALLO.size()])


@rpc("any_peer", "call_local", "reliable")
func req_streicheln() -> void:
	if darf(main._sender(), 8.0):
		streichel_fx.rpc()


@rpc("authority", "call_local", "reliable")
func streichel_fx() -> void:
	if drin:
		main.play_sfx("herz", node.global_position)
		main.chips(node.global_transform * Vector3(0, 2.4, -3.3), Color(1.0, 0.45, 0.6), 10)
		sagen("Ach, du bist ja ein Lieber! Aber Rabatt gibt es trotzdem keinen.", Vector3(0, 6.4, -1.5), 4.0)


func tier_liste() -> Array:
	return [["emma", drin, 5.9, "kroete", "Tante Emma", kopf]] if drin else []


func tier_von(t: Array) -> String:
	return "emma" if t[0] == "kopf" else ""


func selbsttest() -> Array:
	var f := probe_pfad()
	var alt := probe_weg()
	var geld: float = main.money
	var prog_: Dictionary = main.prog.get("emma", {}).duplicate()
	var sack: Dictionary = main.inv.duplicate(true)
	for i in 60:
		_physics_process(0.1)
		bild(0.1)
	if s < 6.0:
		f.append("emma läuft nicht: %.1f m" % s)
	for i in 5:   # teurer als der Verkauf, sonst kauft und verkauft man sich reich
		var w := ware(i)
		if not main.ITEMS.has(w[0]) or main.icon_tex("item_" + w[0]) == null or kosten(i) < main.verkauf_max(w[0]) * w[1]:
			f.append("emma: Ware %s" % [w])
	for w in WAREN + TUETE:
		if not main.ITEMS.has(w[0]):
			f.append("emma: %s gibt es nicht" % w[0])
	main.prog["emma"] = {main._pname(1): KARTE - 1}
	main.money = 0.0
	if not kaufen(1, 0) or main.money != 0.0 or int(main.prog.emma[main._pname(1)]) != 0:
		f.append("emma: der zehnte Einkauf ist nicht geschenkt")
	if kaufen(1, 1):
		f.append("emma verkauft ohne Geld")
	main.money = geld
	main.prog["emma"] = prog_
	main.inv = sack
	probe_ende(alt)
	return f


func posen() -> void:
	foto_da("emma_korb", Vector3(5.2, 0.0, 0.4), Vector3(0, 0, 0.0), 0.45, Callable(), 0.12)
	foto_da("emma", Vector3(6.6, 0.0, -7.4), Vector3(0, 0, -0.4), 0.45, Callable(), 0.12)
	foto_da("emma_seite", Vector3(-8.5, 0.0, -3.0), Vector3(0, 0, -0.4), 0.45, Callable(), 0.12)
