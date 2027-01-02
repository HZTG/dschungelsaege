extends Node
## Update 165 "Große Momente": seltene Ereignisse in der Welt, höchstens eins alle 40 bis 60 Minuten Spielzeit, das erste nach etwa einer Stunde.
## tausch: grossmoment_tausch.gd (Update 171)
## umzug, regen, baum: grossmoment_wald.gd · affe, winzig, holz: grossmoment_zauber.gd · axt, stille: grossmoment_himmel.gd (Grundklasse grossmoment.gd)
## Der Host plant und entscheidet, alle Rechner bauen dasselbe aus akt (Art, Ort, Mischung) und sp.t. Wer dazukommt, bekommt akt und t (an_neuen).
## Nie bei Boss, Szene, Einführung oder einem anderen Ereignis, nie zweimal dasselbe hintereinander.
## Stand: prog.grossmom {"t": Sekunden bis zum nächsten, "letzt": Art, "kommt": Art, "n": {Art: wie oft}}
## Verwandeln (Affe, winzig): akt.wer {peer: Form}. Wer zu weit weg geht, stirbt nie, sondern ist einfach wieder normal.
## Tests: --grossmoment=affe startet einen Moment, --grossmomente macht die Kontrollbilder.

const ERSTES := Vector2(55.0, 65.0)      # Minuten Spielzeit
const PAUSE := Vector2(40.0, 60.0)
const AB_ZONE := 2
const LOHN := 12.0                       # x Holzwert der höchsten Zone, wie zwölf Stämme
const REICH := 62.0                      # so weit vom Ort hält der Zauber
const ARTEN := {
	"umzug": {"name": "Der Umzug der Tiere", "text": "Alle Tiere ziehen durch den Wald!", "dauer": 180.0, "r": 0.0, "breit": 2.6, "lang": 120.0, "ab": 4, "farbe": Color(1.0, 0.62, 0.3)},
	"regen": {"name": "Der große Regen", "text": "Der Wald steht unter Wasser. Da kommt ein Floß!", "dauer": 230.0, "r": 0.0, "breit": 3.6, "lang": 110.0, "ab": 4, "farbe": Color(0.5, 0.8, 1.0)},
	"baum": {"name": "Der Baum, der weggeht", "text": "Ein Baum hat genug vom Stehen. Er zieht um!", "dauer": 240.0, "r": 0.0, "breit": 3.0, "lang": 62.0, "ab": 2, "farbe": Color(0.6, 0.9, 0.4)},
	"affe": {"name": "Ein Tag als Affe", "text": "Du wachst auf und hast einen Schwanz! Lauf gegen einen Baum, dann kletterst du.", "dauer": 290.0, "r": 0.0, "breit": 0.0, "lang": 0.0, "ab": 2, "farbe": Color(1.0, 0.85, 0.25)},
	"winzig": {"name": "Winzig klein", "text": "Ein Wunderpilz ist gewachsen. Beiß hinein!", "dauer": 240.0, "r": 5.5, "breit": 0.0, "lang": 0.0, "ab": 2, "farbe": Color(0.75, 0.55, 1.0)},
	"holz": {"name": "Alles aus Holz", "text": "Der ganze Wald wird zu Holz! Nur sechs Blumen bleiben bunt.", "dauer": 210.0, "r": 0.0, "breit": 0.0, "lang": 76.0, "ab": 2, "farbe": Color(0.85, 0.6, 0.35)},
	"axt": {"name": "Die Riesenaxt", "text": "Etwas Riesiges fällt vom Himmel!", "dauer": 200.0, "r": 7.0, "breit": 0.0, "lang": 0.0, "ab": 2, "farbe": Color(1.0, 0.8, 0.4)},
	"stille": {"name": "Die stille Stunde", "text": "Der Wald hält den Atem an. Sterne fallen leise herunter.", "dauer": 190.0, "r": 7.0, "breit": 0.0, "lang": 76.0, "ab": 2, "farbe": Color(1.0, 0.92, 0.6)},
	"tausch": {"name": "Vertauschter Tag", "text": "Heute ist alles andersrum! Die Affen verkaufen Holz, und die Bäume haben Äxte.", "dauer": 230.0, "r": 6.6, "breit": 0.0, "lang": 0.0, "ab": 2, "farbe": Color(1.0, 0.6, 0.75)}}
const GROSS := {"winzig": 0.2, "affe": 1.0}
const AUGE := {"winzig": 0.2, "affe": 0.68}
const TEMPO := {"winzig": 0.34, "affe": 1.35}
const SPRUNG := {"winzig": 0.56, "affe": 1.45}
const KLETTERN := 4.6
const BETT := Vector2i(8, 11)              # Update 220: "affe" kommt nur beim Aufwachen, jedes so vielte Mal
const QUER := 20.0                       # weg[0] ab hier: kein Waldweg, sondern geradeaus in diese Richtung (Winkel + QUER)
const BETT_WEIT := 125.0
const TIPPS := [
	"Tipp: Ganz selten passiert im Wald etwas Großes. Siehst du eine Säule aus leuchtenden Blättern? Lauf hin!",
]

const Wald := preload("res://grossmoment_wald.gd")
const Zauber := preload("res://grossmoment_zauber.gd")
const Himmel := preload("res://grossmoment_himmel.gd")
const Vertauscht := preload("res://grossmoment_tausch.gd")
const Figuren := preload("res://figuren.gd")

var main: Node
var d: Node                   # draussen.gd
var headless := DisplayServer.get_name() == "headless"
var akt := {}                 # läuft gerade: {k, saat, p, ry, z, weg: [Ast, von, bis], dauer, st, wer}
var t := 0.0
var ding: Node                # grossmoment.gd
var bahn := PackedVector3Array()
var tore := PackedFloat32Array()  # hier führt der Weg durch ein Zonen-Tor (Meter)
var takt := 0.0
var takt_s := 0.0
var fertig_t := -1.0          # Host: Ziel erreicht, noch kurz feiern
var bereit := 0.0             # Host: nach einem vergeblichen Platz-Suchen kurz warten
var baeume := {}              # Host: verdeckte Bäume -> Zustand vorher
var vorbild := {}             # peer -> was an der Figur zurückgestellt wird
var klettert := false
var stoff_frei := Vector4.ZERO
var kein_platz := 0
var probe := false            # --grossmoment= ist schon gestartet
var test_ort := Vector3.INF   # nur für Tests


# ---------------------------------------------------------------- Plan (Host)

func daten() -> Dictionary:
	if typeof(main.prog.get("grossmom")) != TYPE_DICTIONARY:
		main.prog["grossmom"] = {}
	var m: Dictionary = main.prog.grossmom
	if not m.has("t") or not is_finite(float(m.t)):
		m["t"] = randf_range(ERSTES.x, ERSTES.y) * 60.0
	if typeof(m.get("n")) != TYPE_DICTIONARY:
		m["n"] = {}
	return m


func laeuft() -> bool:
	return not akt.is_empty()


## main fragt: solange einer der Momente läuft oder gleich kommt, startet kein Welt-Ereignis
func belegt() -> bool:
	return laeuft() or (float(main.prog.get("grossmom", {}).get("t", 999.0)) <= 0.0 and bereit <= 0.0)


## Welche Art kommt als Nächstes? Erst alle einmal, dann von vorn, nie zweimal dieselbe hintereinander
func waehlen() -> String:
	var m := daten()
	var n: Dictionary = m.n
	var moeglich: Array = ARTEN.keys().filter(func(k): return k != "affe" and k != m.get("letzt", "") and int(ARTEN[k].ab) <= int(main.unlocked_zone))
	if moeglich.is_empty():
		return ""
	var wenig: int = moeglich.map(func(k): return int(n.get(k, 0))).min()
	moeglich = moeglich.filter(func(k): return int(n.get(k, 0)) == wenig)
	return moeglich[randi() % moeglich.size()]


## Wartet ein Moment nur noch auf seine Tageszeit? (ereignisuhr.gd)
func faellig() -> bool:
	return float(daten().t) <= 0.0 and main.unlocked_zone >= AB_ZONE


## Ist seine Tageszeit gerade oder gleich? Dann lassen ihm die kleinen Ereignisse den Vortritt
func bald() -> bool:
	return main.day_time > 0.55 or main.day_time < 0.02 if daten().get("kommt", "") == "stille" else main.day_time < 0.62


## Passt es gerade? (kein Boss, keine Szene, kein anderes Ereignis, Einführung vorbei)
func passt() -> bool:
	if main.kreativ.an or main.world_event != "" or main.unlocked_zone < AB_ZONE:
		return false
	if (main.tutor and not main.tutor.fertig()) or (main.film and main.film.an) or (main.anfang and main.anfang.aktiv()) or main.ride_kind != "":
		return false
	for s in main.specials.values():
		if s.type in ["boss", "mega", "ent", "waechter", "nebel", "nebelriese"] and float(s.hp) < float(s.max) and float(s.hp) > 0.0:
			return false
	for p in main.players_node.get_children():
		if main._flat(p.global_position).distance_to(main.mega_pos()) < 90.0:
			return false
	return true


func tageszeit(k: String) -> bool:
	return main.day_time > 0.82 or main.day_time < 0.02 if k == "stille" else main.day_time > 0.26 and main.day_time < 0.62


func _plan(delta: float) -> void:
	var m := daten()
	bereit = maxf(0.0, bereit - delta)
	if main.players_node.get_child_count() == 0 or (main.tutor and not main.tutor.fertig()):
		return
	m["t"] = maxf(0.0, float(m.t) - delta)
	if float(m.t) > 0.0 or bereit > 0.0:
		return
	if not ARTEN.has(m.get("kommt", "")) or m.kommt == "affe" or m.kommt == m.get("letzt", "") or int(ARTEN[m.kommt].ab) > int(main.unlocked_zone):
		m["kommt"] = waehlen()
	if m.kommt == "" or not tageszeit(m.kommt) or not passt():
		bereit = 12.0  # Welt-Ereignisse dürfen solange laufen
	elif not main.ereignisse.darf("gross:" + m.kommt, true):
		bereit = 12.0
	elif not starten(m.kommt):
		main.ereignisse.doch_nicht("gross:" + m.kommt)
		bereit = 12.0
		kein_platz += 1
		if kein_platz >= 5:  # hier passt das nicht hin: diese Runde ist eine andere Art dran
			kein_platz = 0
			m.n[m.kommt] = int(m.n.get(m.kommt, 0)) + 1
			m["kommt"] = ""


## Host, aus schlafplatz.gd: alle schlafen. Wachen sie diesmal als Affen auf?
func affenmorgen() -> bool:
	var m := daten()
	if int(m.get("bett", 0)) <= 0:
		m["bett"] = randi_range(BETT.x, BETT.y) + 1
	m.bett = maxi(1, int(m.bett) - 1)
	if int(m.bett) > 1 or laeuft() or not passt():
		return false
	m.bett = 0
	return true


## Host: am Schlafbaum, für alle, die geschlafen haben
func affentag(wer: Array) -> bool:
	if laeuft() or wer.is_empty():
		return false
	var bett: Node3D = main.funktionen.schlafplatz.node
	var form_je := {}
	for i in wer:
		form_je[i] = "affe"
		main.funktionen.team.quatsch._absetzen(i)
	_los({"k": "affe", "saat": randi() % 100000000, "p": main._flat(bett.global_position), "ry": bett.rotation.y, "z": 1, "weg": [0, float(main.ZR[0]) + 10.0, float(main.ZR[0]) + 16.0], "dauer": 200.0, "st": [], "wer": form_je})
	var m := daten()
	m["t"] = maxf(float(m.t), PAUSE.x * 60.0)
	return true


## Host: Platz in der Nähe eines Spielers suchen, der im Wald ist
func starten(k: String) -> bool:
	if laeuft() or not ARTEN.has(k):
		return false
	if k == "affe":  # nur für Prüfung und Bilder, sonst schlafplatz.gd
		return affentag(main.players_node.get_children().map(func(p): return p.peer_id))
	var draus: Array = main.players_node.get_children().map(func(p): return p.global_position).filter(func(p): return main.cave_of(p) < 0 and not main.im_meer(p) and main._dist_c(p) > float(main.ZR[0]) - 6.0 and main._dist_c(p) < float(main.ZR[main.unlocked_zone]) + 4.0 and p.y < 12.0)
	if test_ort != Vector3.INF:
		draus = [test_ort]
	if draus.is_empty():
		return false
	draus.shuffle()
	var o := {}
	for p in draus:
		if o.is_empty():
			o = suche(k, main._flat(p))
	if o.is_empty():
		return false
	var neu := {"k": k, "saat": randi() % 100000000, "p": o.p, "ry": o.ry, "z": o.z, "weg": o.weg, "dauer": 200.0, "st": [], "wer": {}}
	_ausstatten(neu)
	kein_platz = 0
	var m := daten()
	m["letzt"] = k
	m["kommt"] = ""
	m.n[k] = int(m.n.get(k, 0)) + 1
	m["t"] = randf_range(PAUSE.x, PAUSE.y) * 60.0 + float(neu.dauer)
	fertig_t = -1.0
	start_rpc.rpc(neu, 0.0)
	return true


func _los(neu: Dictionary) -> void:
	_ausstatten(neu)
	fertig_t = -1.0
	start_rpc.rpc(neu, 0.0)


func _ausstatten(neu: Dictionary) -> void:
	_bahn(neu)
	akt = neu
	_baeume_weg()
	ding = _neu(neu.k)
	neu["dauer"] = ding.dauer()
	neu["st"] = ding.anfang()
	ding.free()
	ding = null
	akt = {}


## Ein Stück Waldweg: weit genug weg, dass man hinläuft, nah genug, dass man es sieht. Nichts Gebautes, kein geheimer Ort, keine Grenze.
## Update 224: später liegen die sieben Waldwege Hunderte Meter auseinander. Dann geht es auch quer durch den Wald (die Bäume machen Platz)
## oder auf einem Weg, der weiter weg ist.
func suche(k: String, pp: Vector3) -> Dictionary:
	var nah := _suche_auf(k, pp, range(main.TRAILS), 110.0, 0.62)
	if nah.is_empty():
		var w := atan2(pp.z - main.CENTER.z, pp.x - main.CENTER.x)
		nah = _suche_auf(k, pp, range(-90, 91, 18).map(func(m): return QUER + fposmod(w + m / maxf(main._eucl_c(pp), 60.0), TAU)), 110.0, 0.4)
	return nah if not nah.is_empty() else _suche_auf(k, pp, range(main.TRAILS), 260.0, 0.45)


func _suche_auf(k: String, pp: Vector3, wege: Array, fern: float, knapp: float) -> Dictionary:
	var a: Dictionary = ARTEN[k]
	var best := {}
	var guete := 1e9
	var q0: float = main._dist_c(pp)
	var qmax: float = float(main.ZR[main.unlocked_zone]) - 7.0
	for i: float in wege:
		var q := maxf(float(main.ZR[0]) + 9.0, q0 - maxf(90.0, fern))
		while q < minf(qmax, q0 + maxf(90.0, fern)):
			var p := punkt(i, q)
			q += 6.0
			var weit := pp.distance_to(p)
			if weit < 24.0 or weit > fern:
				continue
			var z: int = main.zone_at(p)
			var r: float = maxf(float(a.r), 2.0)
			var qr: float = main._dist_c(p)
			if minf(qr - float(main.ZR[z - 1]), float(main.ZR[z]) - qr) < r + 3.0 or not _platz_frei(p, r, z):
				continue
			var weg := [i, qr - 2.0, qr + 2.0]
			if float(a.lang) > 0.0:
				var halb: float = float(a.lang) * 0.5
				var breit: float = maxf(1.5, float(a.breit) * 0.55)
				var von: float = float(main.ZR[0]) + 9.0
				var bis := qmax
				for zz in main.draussen.wald.tor.ART:  # nie über eine Zonen-Brücke: der Weg steigt dort an
					if main.draussen.wald.tor.ART[zz] == "TorBruecke":
						if qr > float(main.ZR[zz - 1]):
							von = maxf(von, float(main.ZR[zz - 1]) + 9.0)
						else:
							bis = minf(bis, float(main.ZR[zz - 1]) - 11.0)
				if i >= QUER:  # quer bleibt es in der Zone, an der Grenze steht die Hecke
					von = maxf(von, float(main.ZR[z - 1]) + 6.0)
					bis = minf(bis, float(main.ZR[z]) - 6.0)
				var hinten := _vor_tor(_frei_bis(i, qr, maxf(von, qr - halb), breit), 1.0)
				weg = [i, hinten, _vor_tor(_frei_bis(i, qr, minf(bis, hinten + float(a.lang)), breit), -1.0)]
				if weg[2] - weg[1] < float(a.lang) * knapp:
					continue
			var wert := absf(weit - 45.0) + randf() * 8.0 + 2.5 * _im_kreis(p, r).size()
			if wert < guete:
				guete = wert
				var v := punkt(i, qr + 2.0) - punkt(i, qr - 2.0)
				best = {"p": p, "ry": atan2(-v.x, -v.z) + (PI if pp.distance_to(p + v) < pp.distance_to(p - v) else 0.0) + PI, "z": z, "weg": weg}
	return best


## Weltpunkt auf dem Waldweg i beim Zonen-Abstand q
func punkt(i: float, q: float) -> Vector3:
	if i >= QUER:
		return main._at_q(i - QUER, q)
	var a: float = main.trail_angle(int(i), q)
	for w in 3:
		a = main.trail_angle(int(i), main._eucl_c(main._at_q(a, q)))
	return main._at_q(a, q)


func _platz_frei(p: Vector3, r: float, z: int) -> bool:
	for w in 9:
		var rp := p + (Vector3(cos(w * TAU / 8.0), 0, sin(w * TAU / 8.0)) * r if w < 8 else Vector3.ZERO)
		if d.frei_halten(rp):
			return false
	for m in d.spaet._meiden(z):
		if p.distance_to(main._flat(m[0])) < float(m[1]) + r:
			return false
	return not _steht_was(p, r)


## Etwas Gebautes im Weg? Bäume zählen nicht, die machen Platz.
func _steht_was(p: Vector3, r: float) -> bool:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = 2.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c
	q.transform.origin = p + Vector3(0, 1.4, 0)
	q.collision_mask = 1
	return main.get_world_3d().direct_space_state.intersect_shape(q, 32).any(func(h): return is_instance_valid(h.collider) and not h.collider.has_meta("tree_index") and not h.collider is CharacterBody3D)


## So weit kommt man auf dem Waldweg von q bis hin, ohne dass etwas Gebautes im Weg steht (sonst ein Stück davor)
func _frei_bis(i: float, q: float, hin: float, r: float) -> float:
	var s := signf(hin - q) * 3.0
	while absf(hin - q) > 3.0:
		if _steht_was(punkt(i, q + s), r):
			return q - s * 0.5
		q += s
	return hin


## Anfang und Ende stehen nie in einem Zonen-Tor
func _vor_tor(q: float, r: float) -> float:
	for g in main.ZR:
		if absf(q - float(g)) < 9.0:
			return float(g) + 9.0 * r
	return q


## Weg in Schritten von einem Meter (alle rechnen dasselbe aus)
func _bahn(a: Dictionary) -> void:
	bahn = PackedVector3Array()
	var q: float = a.weg[1]
	var rest := 0.0
	var alt := punkt(a.weg[0], q)
	bahn.append(alt)
	while q < float(a.weg[2]):
		q += 1.0
		var p := punkt(a.weg[0], q)
		var l := alt.distance_to(p)
		rest += l
		while rest >= 1.0:
			rest -= 1.0
			bahn.append(p.lerp(alt, rest / maxf(l, 0.001)))
		alt = p
	if int(a.saat) % 2 == 1:
		bahn.reverse()
	tore = PackedFloat32Array()
	for z in main.draussen.wald.tor.ART:
		if float(a.weg[0]) < QUER and float(main.ZR[z - 1]) > float(a.weg[1]) and float(main.ZR[z - 1]) < float(a.weg[2]):
			var o: Vector3 = main.draussen.wald.tor.ort(z, a.weg[0]).origin
			tore.append(range(bahn.size()).reduce(func(x, y): return y if bahn[y].distance_to(o) < bahn[x].distance_to(o) else x, 0))


## 1 mitten in einem Zonen-Tor, 0 weit weg davon
func im_tor(s: float) -> float:
	var e := 0.0
	for g in tore:
		e = maxf(e, 1.0 - smoothstep(5.5, 8.5, absf(s - g)))
	return e


func lang() -> float:
	return float(bahn.size() - 1)


## Ort nach s Metern, seite = Meter nach rechts
func auf(s: float, seite := 0.0) -> Vector3:
	var g := clampf(s, 0.0, lang() - 0.01)
	var i := int(g)
	var p := bahn[i].lerp(bahn[i + 1], g - i)
	if seite != 0.0 and im_tor(s) > 0.0:
		seite = clampf(seite, -1.3, 1.3)  # im Zonen-Tor ist es eng
	return p + richtung(s).cross(Vector3.UP) * seite


func richtung(s: float) -> Vector3:
	var i := clampi(int(s), 2, bahn.size() - 3)
	return (bahn[i + 2] - bahn[i - 2]).normalized()


# ---------------------------------------------------------------- Bäume machen Platz (Host)

func _im_kreis(p: Vector3, r: float) -> Array:
	var aus := []
	var c := Vector2i(floori(p.x / main.CHUNK), floori(p.z / main.CHUNK))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for i in main.chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if main.t_state[i] != 2 and p.distance_to(main.tree_pos(i)) < r + main.tree_r(i):
					aus.append(i)
	return aus


func _baeume_weg() -> void:
	var a: Dictionary = ARTEN[akt.k]
	var weg := {}
	if float(a.r) > 0.0:
		for i in _im_kreis(akt.p, a.r):
			weg[i] = main.t_state[i]
	var breit: float = maxf(a.breit, 1.9) if float(akt.weg[0]) >= QUER and float(a.lang) > 0.0 else float(a.breit)
	if breit > 0.0:
		for s in range(0, bahn.size(), 2):
			for i in _im_kreis(bahn[s], breit):
				weg[i] = main.t_state[i]
	for i in weg:
		baeume[i] = weg[i]
		main.t_state[i] = 2
	if not weg.is_empty():
		main.set_tree_states.rpc(PackedInt32Array(weg.keys()), 2)


## Bäume kommen zurück, aber nie dort, wo gerade jemand steht
func _baeume_her() -> void:
	var je := {0: PackedInt32Array(), 1: PackedInt32Array()}
	for i in baeume.keys():
		if main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(main.tree_pos(i)) < main.tree_r(i) + 1.6):
			continue
		if i < main.t_state.size() and main.t_state[i] == 2:
			je[1 if baeume[i] == 1 else 0].append(i)
		baeume.erase(i)
	for s in je:
		if not je[s].is_empty():
			for i in je[s]:
				main.t_state[i] = s
			main.set_tree_states.rpc(je[s], s)


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		if laeuft():
			_schluss()
		return
	var host: bool = multiplayer.is_server()
	takt -= delta
	if takt <= 0.0:
		takt = 0.5
		if host and not laeuft():
			var args := OS.get_cmdline_user_args()
			if not main.ereignisse.frei:
				_plan(0.5)
			elif not probe:  # --grossmoment=affe: gleich starten
				for a in args:
					if a.begins_with("--grossmoment=") and main.local_player:
						main.unlocked_zone = maxi(main.unlocked_zone, 8)
						test_ort = punkt(1, 150.0)
						main.local_player.global_position = test_ort + Vector3(0, 0.2, 0)
						probe = starten(a.get_slice("=", 1))
						print("PROBE ", a, " ", probe)
						test_ort = Vector3.INF
		if host and not laeuft() and not baeume.is_empty():
			_baeume_her()
	if not laeuft():
		return
	t += delta
	if ding == null:
		_errichten()
	ding.lauf(delta)
	if not laeuft():
		return
	if ding.node and (headless or main.local_player and main._flat(main.local_player.global_position).distance_to(akt.p) < 230.0):
		if not ding.has_meta("still"):
			ding.bild(delta)
	_formen(delta)
	if not host:
		if t > float(akt.dauer) + 20.0:  # vom Host kam nichts mehr
			_schluss()
		return
	takt_s -= delta
	if takt_s <= 0.0:
		takt_s = 2.0
		for w in akt.wer.keys():
			if main._player(w) == null:
				akt.wer.erase(w)
		sende()
	if fertig_t >= 0.0:
		fertig_t += delta
	if t >= float(akt.dauer) or akt.k == "affe" and akt.wer.is_empty() or fertig_t > float(ARTEN[akt.k].get("feier", 14.0)):
		beenden()


func _physics_process(delta: float) -> void:
	if laeuft() and ding and ding.node:
		ding.physik(delta)


func _neu(k: String) -> Node:
	var n: Node = {"umzug": Wald.Umzug, "regen": Wald.Regen, "baum": Wald.Baum, "affe": Zauber.Affe, "winzig": Zauber.Winzig, "holz": Zauber.Holz, "axt": Himmel.Axt, "stille": Himmel.Stille, "tausch": Vertauscht.Tausch}[k].new()
	n.main = main
	n.sp = self
	n.art = k
	return n


func _errichten() -> void:
	ding = _neu(akt.k)
	ding.name = "Moment"
	add_child(ding)
	ding.node = Node3D.new()
	ding.node.name = "MomentOrt"
	main.add_child(ding.node)
	ding.node.global_transform = ding.xf()
	ding.bauen()
	ding.zeigen()
	stoff_frei = Vector4(akt.p.x, akt.p.z, float(ARTEN[akt.k].r), 0)
	main.unterholz.stoff.set_shader_parameter("frei", stoff_frei)
	if not headless and t < 90.0 and not akt.k in ["stille", "affe"]:  # nachts leuchten die Sterne selbst
		_saeule(ARTEN[akt.k].farbe)


## Damit man es findet: leuchtende Blätter steigen über dem Ort auf
func _saeule(c: Color) -> void:
	var q := CPUParticles3D.new()
	q.amount = 90
	q.lifetime = 7.0
	q.preprocess = 4.0
	q.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	q.emission_ring_axis = Vector3.UP
	q.emission_ring_radius = 2.4
	q.emission_ring_inner_radius = 1.2
	q.emission_ring_height = 0.5
	q.direction = Vector3.UP
	q.spread = 4.0
	q.gravity = Vector3.ZERO
	q.initial_velocity_min = 3.2
	q.initial_velocity_max = 5.0
	q.orbit_velocity_min = 0.0
	q.angular_velocity_min = -160.0
	q.angular_velocity_max = 160.0
	q.particle_flag_rotate_y = true
	q.scale_amount_min = 0.6
	q.scale_amount_max = 1.3
	var qm := PrismMesh.new()
	qm.size = Vector3(0.26, 0.42, 0.04)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position.y = 0.6 if float(ARTEN[akt.k].r) == 0.0 else 3.0
	ding.node.add_child(q)
	await get_tree().create_timer(60.0).timeout
	if is_instance_valid(q):
		q.emitting = false


func geschafft() -> void:
	if not multiplayer.is_server() or not laeuft() or fertig_t >= 0.0:
		return
	fertig_t = 0.0
	var geld: float = LOHN * main.zone_value(int(main.unlocked_zone)) * main.lohn_mult()
	main.money += geld
	geschafft_fx.rpc(akt.k, main.fmt(geld))


@rpc("authority", "call_local", "reliable")
func geschafft_fx(k: String, geld: String) -> void:
	if headless or not ARTEN.has(k) or ding == null:
		return
	await get_tree().create_timer(1.5).timeout
	if not main.in_game:
		return
	main.meld.gross("GESCHAFFT!", "%s: +%s Geld für euer Team" % [tr(ARTEN[k].name), geld], "", main.meld.GOLD, "", "")
	main.play_fanfare()


## Host: vorbei (Zeit um, geschafft oder abgebrochen)
func beenden() -> void:
	if laeuft() and multiplayer.is_server():
		ende_rpc.rpc()
		fertig_t = -1.0
		takt = 0.0


func _schluss() -> void:
	if ding:
		ding.weg_damit()
		if ding.node:
			if not headless:
				main.chips(akt.p + Vector3(0, 1.2, 0), ARTEN[akt.k].farbe, 30)
			ding.node.queue_free()
		ding.name = "Alt%d" % ding.get_instance_id()
		ding.queue_free()
		ding = null
	akt = {}
	_formen(0.0)
	t = 0.0
	main.unterholz.stoff.set_shader_parameter("frei", Vector4.ZERO)


# ---------------------------------------------------------------- Netz

func an_neuen(id: int) -> void:
	if laeuft():
		start_rpc.rpc_id(id, akt, t)


@rpc("authority", "call_local", "reliable")
func start_rpc(a: Dictionary, zeit: float) -> void:
	if not ARTEN.has(a.get("k", "")):
		return
	if laeuft():
		_schluss()
	akt = a if multiplayer.is_server() else a.duplicate(true)
	t = zeit
	_bahn(akt)
	if "--grossgast" in OS.get_cmdline_user_args() and not multiplayer.is_server():
		_gast_test()
	if headless or zeit > 60.0:
		return
	if a.k == "affe":
		main.play_sfx("schnatter", null, -2.0)
	if a.k == "affe" and form(main._my_id()) == "":
		return
	main.meld.gross(tr(ARTEN[a.k].name).to_upper(), ARTEN[a.k].text, "", ARTEN[a.k].farbe, "", "")
	if a.k != "affe":
		main.play_sfx("sz_stern" if a.k == "stille" else "sz_horn", null, -4.0)


func sende() -> void:
	stand_rpc.rpc(akt.st, akt.wer, t, akt.dauer)


@rpc("authority", "reliable")
func stand_rpc(s: Array, wer: Dictionary, zeit: float, dauer: float) -> void:
	if not laeuft():
		return
	akt.st = s
	akt.wer = wer
	akt.dauer = dauer
	if absf(zeit - t) > 0.4:
		t = zeit
	if ding:
		ding.zeigen()


@rpc("authority", "call_local", "reliable")
func ende_rpc() -> void:
	print("GROSSMOMENT %s zu Ende nach %.0f s" % [akt.get("k", ""), t])
	_schluss()


@rpc("any_peer", "call_local", "reliable")
func req(_z: int, was: String, i: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not laeuft() or ding == null or main._player(s) == null:
		return
	if was == "form":  # Verwandeln: 1 = hinein (nur am Ort), 0 = zurück (immer)
		var f: String = akt.k if i == 1 and akt.k == "winzig" and main._flat(main._player(s).global_position).distance_to(akt.p) < 9.0 else ""
		if f != form(s):
			ding.form_weg(s)
			if f == "":
				akt.wer.erase(s)
			else:
				akt.wer[s] = f
				main.funktionen.team.quatsch._absetzen(s)  # winzig trägt man niemanden huckepack
			sende()
		return
	ding.bitte(s, was, i)


@rpc("authority", "call_local", "reliable")
func fx(_z: int, was: String, dat: Array) -> void:
	if laeuft() and ding and ding.node:
		ding.fx(was, dat)


## ecke.gd fragt das über sp
func ort(_z: int) -> Dictionary:
	return akt


# ---------------------------------------------------------------- [E] und Ziel-Karte

func target(_pos: Vector3) -> Array:
	if not laeuft() or ding == null or ding.node == null:
		return []
	var r: Array = ding.target()
	return [] if r.is_empty() else ["c3", self] + r


## Verwandelt geht nur, was zum Moment gehört (interact.gd): kein Haus, kein Boot, kein Laden
func nur_hier() -> Array:
	if form(main._my_id()) == "":
		return []
	var r := target(Vector3.ZERO)
	return r if not r.is_empty() else ["c3", self, "nix"]


func prompt(z: Array) -> String:
	return "" if z[2] == "nix" or ding == null else ding.prompt(z.slice(2))


func use(z: Array) -> void:
	if z[2] != "nix" and ding:
		ding.use(z.slice(2))


## Für zielkarte.gd: {titel, text, pos} oder leer
func ziel() -> Dictionary:
	if not laeuft() or ding == null or main.local_player == null or fertig_t >= 0.0 or main._flat(main.local_player.global_position).distance_to(akt.p) > 260.0:
		return {}
	var r: Array = ding.ziel()
	return {} if r[0] == "" else {"titel": ARTEN[akt.k].name, "text": r[0], "pos": r[1]}


# ---------------------------------------------------------------- Verwandelt

func form(peer: int) -> String:
	return akt.get("wer", {}).get(peer, "")


func tempo(p: Node3D) -> float:
	return TEMPO.get(form(p.peer_id), 1.0)


func sprung() -> float:
	return SPRUNG.get(form(main._my_id()), 1.0) if laeuft() else 1.0


func _formen(delta: float) -> void:
	for p in main.players_node.get_children():
		var f := form(p.peer_id)
		if f != p.get_meta("grossmoment_form", ""):
			_verwandeln(p, f)
		if f == "affe" and p.has_meta("grossmoment_affe"):
			_affe_bewegen(p, delta)
	var lp = main.local_player
	if lp and laeuft() and form(lp.peer_id) != "":
		if main._flat(lp.global_position).distance_to(akt.p) > (BETT_WEIT if akt.k == "affe" else REICH) or main.cave_of(lp.global_position) >= 0 or lp.global_position.y < -3.0:
			if test_ort == Vector3.INF and Engine.get_process_frames() % 20 == 0:
				req.rpc_id(1, 0, "form", 0)


func _verwandeln(p: Node3D, f: String) -> void:
	var war: String = p.get_meta("grossmoment_form", "")
	p.set_meta("grossmoment_form", f)
	p.gr = float(GROSS.get(f, 1.0))
	p.auge_k = float(AUGE.get(f, 1.0))
	var cs: CollisionShape3D = p.get_child(0)
	var kapsel: CapsuleShape3D = cs.shape
	kapsel.radius = {"winzig": 0.08, "affe": 0.34}.get(f, 0.4)
	kapsel.height = {"winzig": 0.36, "affe": 1.25}.get(f, 1.8)
	cs.position.y = kapsel.height * 0.5
	if not headless:
		main.chips(p.global_position + Vector3(0, 0.8, 0), ARTEN.get(f if f != "" else war, ARTEN.affe).farbe, 26)
		main.play_sfx("pop", p.global_position, 2.0, 1.7 if f == "winzig" else 0.7 if f == "" else 1.2)
	if war == "affe":
		for c in vorbild.get(p.peer_id, []):
			if is_instance_valid(c):
				c.visible = true
		vorbild.erase(p.peer_id)
		if p.has_meta("grossmoment_affe"):
			p.get_meta("grossmoment_affe").n.queue_free()
			p.remove_meta("grossmoment_affe")
	if f == "affe":
		var weg := []
		for c in p.model.get_children():
			if c is Node3D and c.visible and not c in p.back_logs and c != p.glider:
				c.visible = false
				weg.append(c)
		vorbild[p.peer_id] = weg
		var a: Dictionary = Figuren.bauen(main, p.model, "affe")
		var hut := MeshInstance3D.new()  # damit man sieht, wer es ist: Mütze in seiner Farbe
		hut.mesh = main.glb_mesh("res://models/look.glb", "Hut7")
		hut.position = Vector3(0, 0.47, 0)
		hut.scale = Vector3.ONE * 0.8
		a.kopf.add_child(hut)
		p.set_meta("grossmoment_affe", a)
	if not p.is_local() or p.cam == null:
		return
	klettert = false
	p.riding = false
	p.gliding = false
	p.hook_t = 0.0
	p.cam.near = 0.012 if f == "winzig" else 0.05
	p.view_pivot.scale = Vector3.ONE * (0.001 if f != "" else 1.0)
	var arm: Node = p.cam.get_node_or_null("MomentArm")
	if arm:
		arm.name = "Alt"
		arm.queue_free()
	if f == "affe":  # Ich-Sicht: zwei Affenarme
		var arme := Node3D.new()
		arme.name = "MomentArm"
		p.cam.add_child(arme)
		for s in [-1.0, 1.0]:
			var mi := MeshInstance3D.new()
			mi.mesh = main.glb_mesh("res://models/affe.glb", "AffeArmL" if s < 0.0 else "AffeArmR")
			mi.position = Vector3(0.34 * s, -0.42, -0.12)
			mi.rotation = Vector3(1.9, 0, -0.25 * s)
			mi.scale = Vector3.ONE * 0.75
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			arme.add_child(mi)
	if p.mob:
		p.spring.spring_length = p.MOB_DIST * p.zoom_k()
	elif not p.first_person:
		p.spring.spring_length = 5.0 * p.zoom_k()
	p.spring.position.x = 0.0 if p.first_person or p.mob else 0.9 * p.zoom_k()
	if f == "":
		_freistellen(p)


## Wieder groß: niemand steckt danach in einem Stamm, einer Eichel oder unter einem Ast fest
func _freistellen(p: Node3D) -> void:
	p.velocity = Vector3.ZERO
	var q := PhysicsShapeQueryParameters3D.new()
	var k := CapsuleShape3D.new()
	k.radius = 0.38
	k.height = 1.7
	q.shape = k
	q.exclude = [p.get_rid()]
	q.collision_mask = 1
	var raum: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var von: Vector3 = p.global_position
	if laeuft() or not bahn.is_empty():
		for i in 40:
			var o := von + (Vector3.ZERO if i == 0 else Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.5 + 0.2 * i))
			o.y = maxf(von.y, 0.0) + 0.05
			q.transform.origin = o + Vector3(0, 0.97, 0)
			if raum.intersect_shape(q, 1).is_empty() and not main._tree_near(o, 0.4):
				p.global_position = o
				return
	p.global_position = main.SPAWN


## player.gd, kurz vor move_and_slide: Kamera-Höhe und Klettern
func bewegen(p: Node3D, dir: Vector3) -> void:
	if form(p.peer_id) != "affe":
		return
	var stamm := -1
	if p.is_on_wall():
		for i in p.get_slide_collision_count():
			var c: Object = p.get_slide_collision(i).get_collider()
			if is_instance_valid(c) and c.has_meta("tree_index") and dir.dot(p.get_slide_collision(i).get_normal()) < 0.1:
				stamm = c.get_meta("tree_index")
	var hoch: float = minf(8.5, main.tree_h(stamm) * 0.62) if stamm >= 0 else 0.0
	if Input.is_action_just_pressed("jump") and klettert and p._playing():
		klettert = false
		var v: Vector3 = Basis(Vector3.UP, p.yaw) * Vector3(0, 0, -1)
		p.push = v * 11.0
		p.velocity = Vector3(v.x * 6.0, 7.5, v.z * 6.0)
	elif stamm >= 0 and dir.length() > 0.2:
		klettert = true
		p.velocity.y = KLETTERN if p.global_position.y < hoch else 0.0
	elif klettert and dir.length() < 0.2 and not p.is_on_floor() and _am_stamm(p):
		p.velocity = Vector3.ZERO  # hält sich fest
	else:
		klettert = false


func _am_stamm(p: Node3D) -> bool:
	return not main._trees_near(p.global_position, 0.75).is_empty()


func _affe_bewegen(p: Node3D, delta: float) -> void:
	var a: Dictionary = p.get_meta("grossmoment_affe")
	var s := sin(p.walk_t)
	var oben: bool = p.global_position.y > 0.6 and not p.is_on_floor()
	var fest := absf(p.global_position.y - float(a.get("y", 0.0))) > 0.005
	a["y"] = p.global_position.y
	if oben:
		a["h"] = float(a.get("h", 0.0)) + (delta * 11.0 if fest else 0.0)
		var k := sin(float(a.h))
		a.arm_l.rotation = Vector3(2.5 + k * 0.5, 0, -0.1)
		a.arm_r.rotation = Vector3(2.5 - k * 0.5, 0, 0.1)
	else:
		a.arm_l.rotation = Vector3(-p.leg_l.rotation.x * 1.2, 0, -0.15)
		a.arm_r.rotation = Vector3(-p.leg_r.rotation.x * 1.2, 0, 0.15)
	a.kopf.rotation.y = s * 0.12
	for i in 2:
		var b: Node3D = a.k.get_child(1 + i)
		b.rotation.x = (p.leg_l if i == 0 else p.leg_r).rotation.x if not oben else 0.7
	if p.is_local():
		var arme: Node = p.cam.get_node_or_null("MomentArm")
		if arme:
			arme.visible = p.first_person
			for i in 2:
				var z := 1.0 if i == 0 else -1.0
				arme.get_child(i).position.y = -0.42 + (0.18 * maxf(0.0, sin(float(a.get("h", 0.0))) * z) if oben else 0.03 * s * z)
				arme.get_child(i).rotation.x = 1.9 + (0.35 if oben else 0.0) + 0.15 * s * z


# ---------------------------------------------------------------- Für main.gd: Licht und Ton

func regnet() -> bool:
	return laeuft() and akt.k == "regen" and t < float(akt.dauer) - 14.0


## Beim großen Regen zieht der Himmel zu und wird wieder hell, wenn das Wasser geht
func licht() -> void:
	if not regnet() or ding == null or main.licht_hell < 0.05:
		return
	var k: float = 0.8 * ding.hoch() / ding.PEGEL
	main.sun.light_energy *= 1.0 - 0.55 * k
	main.sky_res.sky_top_color = main.sky_res.sky_top_color.lerp(Color(0.36, 0.42, 0.48), k)
	main.sky_res.sky_horizon_color = main.sky_res.sky_horizon_color.lerp(Color(0.56, 0.62, 0.66), k)
	main.sky_res.ground_horizon_color = main.sky_res.sky_horizon_color
	main.env_res.fog_light_color = main.env_res.fog_light_color.lerp(Color(0.5, 0.57, 0.62), k)


func still() -> bool:
	return laeuft() and akt.k == "stille"


# ---------------------------------------------------------------- Test

func selbsttest() -> Array:
	var f := []
	var alt := {"uz": main.unlocked_zone, "geld": main.money, "tag": main.day_time, "ev": main.world_event, "ort": main.local_player.global_position if main.local_player else Vector3.ZERO}
	var orte_wild: Array = main.funktionen.module.filter(func(m): return m.get("wild") and m.is_processing())
	for ow in orte_wild:
		ow.set_process(false)  # sonst rodet ein Ort mitten im Zählen seinen Platz
	main.unlocked_zone = 8
	main.world_event = ""
	main.prog.erase("grossmom")
	var m := daten()
	if float(m.t) < 3000.0 or float(m.t) > 4000.0:
		f.append("grossmomente erstes %.0f" % m.t)
	# Plan: nie zweimal hintereinander, erst alle einmal
	var folge := []
	for i in (ARTEN.size() - 1) * 3:
		var k := waehlen()
		if k == "" or (not folge.is_empty() and folge.back() == k):
			f.append("grossmomente doppelt %d %s" % [i, k])
		folge.append(k)
		m["letzt"] = k
		m.n[k] = int(m.n.get(k, 0)) + 1
	for k in ARTEN:
		if folge.count(k) != (0 if k == "affe" else 3):
			f.append("grossmomente %s kam %d mal" % [k, folge.count(k)])
	m.erase("bett")
	var naechte := 0
	while naechte < 40 and int(m.get("bett", 0)) != 1:
		affenmorgen()
		naechte += 1
	if naechte < BETT.x or naechte > BETT.y:
		f.append("affentag nach %d Nächten" % naechte)
	m.erase("bett")
	main.unlocked_zone = 1
	if passt() or waehlen() != "":
		f.append("grossmomente zu früh")
	main.unlocked_zone = 8
	main.world_event = "gewitter"
	if passt():
		f.append("grossmomente neben Ereignis")
	main.world_event = ""
	var pid: int = main._my_id()
	var orte := func() -> int: return main.get_children().filter(func(c): return str(c.name).contains("MomentOrt")).size()
	main.funktionen.kapitel.set_process(false)  # Zone 8 nur zum Test: kein Kapitel feiert das
	var vorher := func() -> Array: return [main.local_player.gr, main.local_player.get_child(0).shape.height, main.local_player.view_pivot.scale, main.local_player.model.get_children().map(func(c): return c.visible).slice(0, 6)]
	var normal: Array = vorher.call() if main.local_player else []
	await get_tree().process_frame
	await get_tree().process_frame  # Runde 215: Orte, die mit Zone 8 aufgehen, roden erst ihren Platz
	for k in ARTEN:
		m.n = {}
		m["letzt"] = ""
		var gefunden := 0
		for q in [90.0, 150.0, 215.0, 290.0]:
			gefunden += 0 if suche(k, punkt(1, q)).is_empty() else 1
		if gefunden < 2 and k != "affe":
			f.append("grossmomente %s findet nur %d Plätze" % [k, gefunden])
		main.unlocked_zone = 18   # mitten zwischen zwei Waldwegen, der nächste ist 400 m weit weg
		var tief: Array = [0, 1, 2, 3, 4, 5].map(func(i): return suche(k, punkt(i, 920.0).lerp(punkt(i + 1, 920.0), 0.5)))
		main.unlocked_zone = 8
		print("GROSSMOMENT %s: %d von 4 am Weg, %d von 6 im tiefen Wald" % [k, gefunden, tief.filter(func(x): return not x.is_empty()).size()])
		if tief.filter(func(x): return not x.is_empty()).size() < 4:
			f.append("grossmomente %s findet im tiefen Wald keinen Platz" % k)
		test_ort = punkt(2, 200.0)
		var kinder: int = orte.call()
		var zu: int = main.t_state.count(2)
		if not starten(k):
			f.append("grossmomente %s startet nicht" % k)
			continue
		if starten("axt") or float(m.t) < PAUSE.x * 60.0 or float(m.t) > PAUSE.y * 60.0 + 300.0 or m.letzt != k and k != "affe":
			f.append("grossmomente %s Pause %.0f" % [k, m.t])
		if akt.dauer < 100.0 or akt.dauer > 300.0:
			f.append("grossmomente %s dauert %.0f" % [k, akt.dauer])
		start_rpc(akt.duplicate(true), 0.0)  # so kommt es bei einem Gast an, der dazukommt
		t = float(akt.dauer) * 0.5
		_errichten()
		if ding.node.get_child_count() < 2:
			f.append("grossmomente %s leer" % k)
		if GROSS.has(k) and main.local_player:
			akt.wer[pid] = k
			_formen(0.1)
			if main.local_player.get_meta("grossmoment_form", "") != k or nur_hier().is_empty() or (k == "winzig" and main.local_player.gr > 0.3):
				f.append("grossmomente %s verwandelt nicht" % k)
		for i in 40:
			t += 1.0
			ding.lauf(0.1)
			if not laeuft():
				break
			ding.bild(0.1)
		var g: float = main.money
		geschafft()
		geschafft()
		if absf(main.money - g - LOHN * main.zone_value(8) * main.lohn_mult()) > 0.01 * main.money + 0.1:
			f.append("grossmomente %s Lohn" % k)
		beenden()
		_baeume_her()
		await get_tree().process_frame
		await get_tree().process_frame
		if main.local_player and (vorher.call() != normal or main.local_player.has_meta("grossmoment_affe") or form(pid) != ""):
			f.append("grossmomente %s nicht zurück %s %s" % [k, vorher.call(), normal])
		if laeuft() or ding != null or orte.call() > kinder or main.t_state.count(2) != zu or not baeume.is_empty():
			f.append("grossmomente %s räumt nicht auf (%d/%d Knoten, %d/%d Bäume, %d)" % [k, orte.call(), kinder, main.t_state.count(2), zu, baeume.size()])
	test_ort = Vector3.INF
	main.funktionen.kapitel.set_process(true)
	main.unlocked_zone = alt.uz
	main.money = alt.geld
	main.day_time = alt.tag
	main.world_event = alt.ev
	if main.local_player:
		main.local_player.global_position = alt.ort
	main.prog.erase("grossmom")
	for ow in orte_wild:
		ow.set_process(true)
	return f


## Kontrollbilder --grossmomente oder --grossmomente=affe,winzig: [Name, Sekunde, Vorbereitung -> [Standort, Blick], Verwandlung, von hinten]
func posen(nur: PackedStringArray) -> void:
	var o := func(v: Vector3) -> Vector3: return ding.welt(v)
	var bilder := [
		["umzug_a", 63.0, func(): return [auf(61.0, 1.7), auf(48.0) + Vector3(0, 1.2, 0)]],
		["umzug_b", 74.0, func():
			akt.st = [1, 1]
			return [auf(39.0, 3.2), auf(28.0) + Vector3(0, 1.9, 0)]],
		["umzug_c", 34.0, func():
			akt.st = [0, 0]
			ding.kind_ort = ding._heim()
			return [auf(lang() * 0.62 + 4.2, 0.0), ding._heim() + Vector3(0, 0.8, 0)]],
		["regen_a", 55.0, func(): return [auf(38.0, 2.2), auf(24.0) + Vector3(0, 1.4, 0)]],
		["regen_b", 75.0, func(): return [ding.floss.global_transform * Vector3(0, 0.45, 1.5), auf(ding.floss_s() + 12.0) + Vector3(0, 1.0, 0)], "", true],
		["regen_c", 60.0, func():
			akt.st = [0b1101, 3]
			ding.zeigen()
			return [ding.kiste_ort(4) + (auf(30.0) - ding.kiste_ort(4)).normalized() * 3.4, ding.kiste_ort(4) + Vector3(0, 0.7, 0)]],
		["baum_a", 20.0, func():
			akt.st = [1, 12.0, -1, 0, 0, 5.0]
			ding.s_bild = 12.0
			return [auf(20.5, 1.2), auf(13.0) + Vector3(0, 3.4, 0)]],
		["baum_b", 40.0, func():
			akt.st = [2, ding._verlust(0), 0, 0, 0, 2.0]
			ding.s_bild = ding._verlust(0)
			return [auf(ding._verlust(0) - 9.5, -0.6), auf(ding._verlust(0)) + Vector3(0, 2.5, 0)]],
		["baum_c", 120.0, func():
			akt.st = [3, lang() - 3.0, -1, 0, 3, 3.0]
			ding.s_bild = lang() - 3.0
			return [auf(lang() - 12.0, 0.5), auf(lang() - 3.0) + Vector3(0, 3.0, 0)]],
		["affe_a", 20.0, func(): return [o.call(Vector3(0.4, 0, -3.4)), o.call(Vector3(0, 1.0, -12.0))], "affe", true],
		["affe_b", 40.0, func(): return _pose_baum(1.6, 3.0), "affe", true],
		["affe_c", 50.0, func(): return _pose_baum(0.9, 3.5), "affe"],
		["winzig_a", 20.0, func(): return [o.call(Vector3(2.2, 0, -6.6)), o.call(Vector3(0, 0.6, 0))]],
		["winzig_b", 40.0, func(): return [o.call(Vector3(0.35, 0.02, 0.35)), o.call(Vector3(-1.4, 0.5, 2.0))], "winzig", true],
		["winzig_c", 45.0, func(): return [o.call(Vector3(0.55, 0.02, -0.75)), o.call(Vector3(1.5, 0.3, -2.3))], "winzig"],
		["winzig_d", 50.0, func(): return [o.call(Vector3(1.6, 0.02, 1.9)), o.call(Vector3(3.0, 0.45, 1.7))], "winzig", true],
		["holz_a", 40.0, func(): return [auf(8.0), auf(24.0) + Vector3(0, 2.0, 0)], "", true],
		["holz_b", 45.0, func(): return [ding._wo(2) + richtung(20.0) * -3.4, ding._wo(2) + Vector3(0, 1.1, 0)]],
		["holz_c", 60.0, func():
			akt.st = [0b11111, 5]
			ding.zeigen()
			return [auf(8.0), auf(24.0) + Vector3(0, 2.0, 0)]],
		["axt_a", 4.2, func():
			ding.gelandet = false
			ding.krater.visible = false
			ding.schatten.visible = true
			for s in ding.seile:
				s.visible = false
			t = 5.9
			ding.nah(0.0)
			ding.set_meta("still", true)
			return [o.call(Vector3(2.0, 0, -6.9)), o.call(Vector3(0, 21.0, 0))]],
		["axt_b", 20.0, func(): return [o.call(Vector3(5.6, 0, -6.6)), o.call(Vector3(0, 3.6, -1.5))]],
		["axt_c", 30.0, func(): return [o.call(Vector3(3.2, 0, -5.6)), o.call(Vector3(0, 1.6, -5.0))], "", true],
		["axt_d", 40.0, func():
			akt.st = [20, 1]
			ding._faellen(1)
			return [o.call(Vector3(3.0, 0, -11.5)), o.call(Vector3(0, 3.6, 0))]],
		["tausch_a", 20.0, func(): return [o.call(Vector3(0.6, 0, -7.4)), o.call(Vector3(0, 1.4, 0))]],
		["tausch_b", 40.0, func(): return [o.call(Vector3(-2.6, 0, -2.4)), o.call(Vector3(-3.3, 1.4, 1.6))]],
		["tausch_c", 60.0, func(): return [o.call(Vector3(2.0, 0, -2.4)), o.call(Vector3(3.3, 1.3, 1.6))]],
		["tausch_d", 80.0, func():
			for b2 in ding.baeume:
				b2.pause = 0.0
			return [o.call(Vector3(0, 0, -5.4)), o.call(Vector3(0, 1.2, -1.0))]],
		["stille_a", 34.0, func(): return [auf(6.0), auf(22.0) + Vector3(0, 2.6, 0)]],
		["stille_b", 60.0, func():
			akt.st = [(1 << 14) - 1, 14]
			return [o.call(Vector3(0, 0, 0)), o.call(Vector3(0, 44, -14))]]]
	for b in bilder:
		var k: String = b[0].get_slice("_", 0)
		if nur.is_empty() or k in nur or b[0] in nur:
			main.shot_posen.append(["gm_" + b[0], _bild.bind(k, b)])


func _pose_baum(ab: float, h: float) -> Array:
	var frei: Array = range(akt.st[0].size()).filter(func(j): return main.t_state[akt.st[0][j][0]] == 0 and not int(akt.st[1]) >> j & 1)
	frei.sort_custom(func(a, b): return main._trees_near(ding.bund_ort(a), 5.0).size() < main._trees_near(ding.bund_ort(b), 5.0).size())
	var i: int = frei[0]
	var bo: Vector3 = ding.bund_ort(i)
	var baum: Vector3 = main.tree_pos(akt.st[0][i][0])
	var weg: Vector3 = main._flat(bo - baum).normalized().rotated(Vector3.UP, 1.5)
	main.local_player.velocity = Vector3.ZERO
	klettert = true
	return [baum + weg * (main.tree_r(akt.st[0][i][0]) + 0.36) + Vector3(0, h, 0), akt.p if ab < 1.0 else baum + Vector3(0, h, 0)]


func _bild(k: String, b: Array) -> void:
	main.open_overlay("")
	main.world_event = ""
	main.cfg.filme = false  # sonst kommt der Kapitel-Film dazwischen
	main.unlocked_zone = 12
	main.day_time = 0.93 if k == "stille" else 0.45
	d.klima.force = "trocken"
	if akt.get("k", "") != k:
		if laeuft():
			beenden()
			_baeume_her()
		seed(165)
		test_ort = punkt(2, 170.0)
		main.local_player.global_position = test_ort + Vector3(0, 0.2, 0)
		starten(k)
		await get_tree().create_timer(9.0).timeout
		if not laeuft() or ding == null:
			print("MOMENT FEHLT ", k)
			return
	var f: String = b[3] if b.size() > 3 else ""
	if f == "":
		akt.wer.erase(main._my_id())
	else:
		akt.wer[main._my_id()] = f
	t = b[1]
	ding.remove_meta("still")
	_formen(0.0)
	await get_tree().process_frame
	var w: Array = b[2].call()
	t = b[1]
	var lp = main.local_player
	var auge: float = (w[0] as Vector3).y + 1.65 * lp.auge_k
	lp.velocity = Vector3.ZERO
	main._pose(w[0], w[1], atan2(w[1].y - auge, main._flat(w[0]).distance_to(main._flat(w[1]))))
	if f == "affe":
		for i in 4:  # erst wenn die Beine den Boden los sind, hält er sich fest
			await get_tree().physics_frame
			lp.global_position = w[0]
			lp.velocity = Vector3.ZERO
			klettert = true
	if b.size() > 4:
		lp.toggle_view()
		lp.pitch = -0.18


## Zweiter Rechner --grossgast: kommt mitten hinein, verwandelt sich, macht mit, geht weit weg und ist wieder normal
func _gast_test() -> void:
	print("GAST sieht ", akt.k, " bei ", snappedf(t, 0.1), " s, Wege ", bahn.size())
	await get_tree().create_timer(4.0).timeout
	var lp: Node3D = main.local_player
	lp.global_position = akt.p + Vector3(1.8, 0.1, 0)
	await get_tree().create_timer(1.5).timeout
	ding.will("form", 1)
	await get_tree().create_timer(1.5).timeout
	print("GAST Form ", form(main._my_id()), " Größe ", lp.gr, " Auge ", lp.auge_k, " Stand ", str(akt.st).left(120))
	if akt.k == "affe":
		var baum: Vector3 = main.tree_pos(akt.st[0][0][0])
		lp.global_position = baum + Vector3(main.tree_r(akt.st[0][0][0]) + 0.8, 0.1, 0)
		lp.yaw = PI / 2.0
		lp.set_meta("reel", true)  # gilt als am Steuer, auch ohne Fenster
		Input.action_press("move_forward")
		await get_tree().create_timer(1.2).timeout
		Input.action_release("move_forward")
		print("GAST klettert ", snappedf(lp.global_position.y, 0.1), " m hoch, ", klettert, " Abstand ", snappedf(main._flat(lp.global_position).distance_to(baum), 0.1))
		await get_tree().create_timer(0.8).timeout
		print("GAST hält sich ", snappedf(lp.global_position.y, 0.1), " m hoch, ", klettert)
		lp.global_position = ding.bund_ort(0) + Vector3(0.3, -0.6, 0)
	elif akt.k == "winzig":
		lp.global_position = ding.welt(ding.KRUEMEL[2])
	await get_tree().create_timer(2.0).timeout
	ding.will("banane", 0)
	ding.will("nimm", 2)
	await get_tree().create_timer(1.0).timeout
	print("GAST danach ", str(akt.st.slice(1)))
	lp.global_position = akt.p + Vector3(80, 0.2, 0)
	await get_tree().create_timer(3.0).timeout
	print("GAST weit weg: Form '", form(main._my_id()), "' Größe ", lp.gr, " Stand ", str(akt.st.slice(1)))
	get_tree().quit()
