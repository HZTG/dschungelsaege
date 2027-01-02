extends "res://neuort.gd"
## Update 181 Tierweide: Füttern, Hilfe und Babys (tierhof.gd baut die Weide und lässt die Tiere laufen, tierfigur.gd bewegt sie).
## - Jedes Tier hat einen Napf und ein Lieblingsessen aus dem Wald. [E] am Napf legt zwei Stück hinein, das Tier kommt und frisst.
## - Ob es satt ist, sieht man am Tier: runder Bauch, rote Backen, Krümel. Hungrige faulenzen nur, jedes auf seine Art. Mehr passiert nie.
## - Satt helfen sie einen Camp-Tag lang: Struppi holt mit der Karre Holz (Stämme ins Holzlager), Krümeline buddelt Samen aus,
##   Trödel, Frostel und Knut laufen abends ans Feuer und zeigen Kunststücke.
## - Sind morgens zwei große Tiere satt, kommt ein Baby: Körper vom einen, Farbe vom anderen. Höchstens KIND_MAX, das schont die Bildrate.
## Alles hängt an der Camp-Uhr (Tag + Tageszeit). Darum sehen alle dasselbe, auch wer später dazukommt, und nichts muss laufend gesendet werden.
## Daten in main.prog.eier: satt {Art: [von, bis, erledigte Hilfen]}, hilfe {tag, n: {Art: Zahl}}, kind [[Art, Farbe von, seit]], ktag

const TFU := preload("res://tierfigur.gd")
const FGLB := "tierfutter"
## Kurzer Name, Futter, wo es das gibt, Satz mit Hunger
const FUTTER := {
	"strauss": ["Struppi", "melone", "Melonen fallen manchmal aus gefällten Bäumen.", "Zu müde zum Rennen. Eine Melone, bitte!"],
	"troedel": ["Trödel", "pilz", "Pilze wachsen überall im Wald.", "Ich stehe auf ... sobald es ... Pilze gibt."],
	"pingu": ["Frostel", "kokos", "Kokosnüsse fallen manchmal aus gefällten Bäumen.", "Ich liege hier sehr elegant. Hat jemand eine Kokosnuss?"],
	"schnabi": ["Knut", "harz", "Harz tropft beim Hacken aus den Bäumen.", "Ohne Harz zum Kauen läuft hier gar nichts."],
	"kueken": ["Krümeline", "banane", "Bananen gibt es bei den Affen und an Stauden im Wald.", "PIEP! Mein Bauch ist ein Loch. Banane rein!"],
}
const LP := preload("res://lagerplan.gd")
const SATT_SPRUCH := {"strauss": "Mjam! Jetzt hole ich Holz. Aus dem Weg!", "troedel": "Das war ... lecker. Heute Abend ... tanze ich.", "pingu": "Vorzüglich! Heute Abend am Feuer gebe ich eine Vorstellung.",
	"schnabi": "Kau, kau. Heute Abend mache ich einen Salto!", "kueken": "Rülps! Und jetzt wird gebuddelt!"}
const KIND_SPRUCH := ["Piep! Ich bin neu hier.", "Guck mal, so eine Farbe hat sonst keiner!", "Bin ich schon groß? Und jetzt?"]
const STUECK := 2
const SATT_TAGE := 1.0
const FRISST := 10.0            # Sekunden am Napf
const HILFE_AB := [0.025, 0.47]  # Camp-Tage nach dem Füttern: zwei Mal Hilfe je Napf
const HILFE_TAG := 2            # und nie mehr als so oft an einem Camp-Tag
const HOLZ := 4
const BUDDEL_S := 14.0
const KUNST := ["troedel", "pingu", "schnabi"]
const KUNST_AB := 0.685         # Tageszeit: vor der Nacht
const KUNST_S := 38.0
const KIND_MAX := 3
const KIND_PAUSE := 2           # so viele Camp-Tage zwischen zwei Babys
const KIND_GR := 0.38
const FARBE := {"strauss": Color(0.95, 0.5, 0.68), "troedel": Color(0.45, 0.78, 0.35), "pingu": Color(0.32, 0.52, 0.95), "schnabi": Color(0.62, 0.38, 0.22), "kueken": Color(1.0, 0.82, 0.25)}
const NAPF_X := {"strauss": -4.15, "pingu": -2.8, "schnabi": -1.95, "kueken": 2.05, "troedel": 3.7}
const NAPF_Z := -3.75
const VOR_NAPF := {"strauss": 1.55, "troedel": 1.45, "pingu": 0.75, "schnabi": 1.0, "kueken": 0.95}
const HAENGT := 1.7             # Struppi läuft so weit vor den Rädern
const RAD := Vector3(0, 0, 1.1)
## Runde 224: alle Wege hängen am Lagerplan. Winkel in Grad ums Lagerfeuer: 180 = Westen, 270 = Norden
const LADEN := Vector3(0.0, 0, 180.6)    # vor dem Nordtor am Waldrand lädt er auf
static var HALT := LP.bei(80.0, LP.PLATZ_LAUF)   # am Platz vor dem Holzhof lädt er ab
static var WEG_KARRE := [_vor_weide(-2.6), _vor_weide(-5.4), LP.bei(243.0, 55.6), LP.bei(247.0, 55.5), _an_karre(0.6)]
static var WEG_HOLZ := _weg_holz()
static var WEG_FEUER := [_vor_weide(-2.6), _vor_weide(-5.4)] + Array(LP.weg(LP.ort("Tierweide"), Vector3(-30, 0, 270))).slice(1) + [Vector3(-16, 0, 270.2), Vector3(-11.5, 0, 271.0), Vector3(-8.0, 0, 272.2), Vector3(-5.6, 0, 273.8)]
const BUEHNE := {"pingu": Vector3(-2.3, 0, 275.2), "troedel": Vector3(0.2, 0, 277.2), "schnabi": Vector3(2.4, 0, 274.9)}

static var kurven := {}
var reisen := {}               # Art -> was sie gerade außerhalb der Weide tut (reise())
var unterwegs := {}            # Art -> {n, extra: [Knoten]}
var napf := {}                 # Art -> {n, essen: [Netze]}
var karre: Node3D
var raeder: Array = []
var staemme: Array = []
var haufen: Node3D
var gemalt := {}               # "Material|Farbe" -> Material
var letzt_d := -1.0
var tag_plus := 0
var tag_war := -1
var takt_s := 0.0
var hunger_t := 12.0
var staub_t := 0.0
var karre_war := Vector3.ZERO


func _init() -> void:
	ab = 4
	titel = "Struppis Karre"
	neu_text = "Ist der Strauß satt, holt er damit Holz aus dem Wald."
	icon = "st_kapi"
	PLATZ = AABB(Vector3(-0.7, 0.1, -1.8), Vector3(1.4, 1.2, 3.6))


func eier() -> Dictionary:
	return main.prog.get("eier", {})


func offen() -> bool:
	return alle or fk.orte_alle or eier().get("da", {}).has("strauss")


# ---------------------------------------------------------------- Uhr und Zustand

## Camp-Tage als Kommazahl. Um Mitternacht springt die Tageszeit einen Moment vor dem Tag, das gleicht tag_plus aus
func uhr_c() -> float:
	return float(main.draussen.klima.tage() + tag_plus) + float(main.day_time)


func _uhr_takt() -> void:
	var tg: int = main.draussen.klima.tage()
	if tg != tag_war:
		tag_plus = 0
	elif main.day_time < letzt_d - 0.5:
		tag_plus = 1
	tag_war = tg
	letzt_d = main.day_time


func satt(art: String, u := uhr_c()) -> bool:
	var s: Array = eier().get("satt", {}).get(art, [])
	return s.size() == 3 and u >= float(s[0]) and u < float(s[1])


func alle_tiere() -> Array:
	var a: Array = eier().get("da", {}).keys()
	for i in mini(KIND_MAX, eier().get("kind", []).size()):
		a.append("kind%d" % i)
	return a


func spruch(art: String, i: int) -> String:
	if not FUTTER.has(art):
		return KIND_SPRUCH[i]
	return FUTTER[art][3] if not satt(art) else fk.tierhof.TIER[art][3][i]


func vorrat(art: String) -> int:
	var it: String = FUTTER[art][1]
	return int(main.my_inv.get(it, 0)) + int(main.prog.get("regal", {}).get(it, 0))


## Seit wie vielen Sekunden frisst es? -1 = gar nicht
func frisst(art: String) -> float:
	var s: Array = eier().get("satt", {}).get(art, [])
	if s.size() != 3:
		return -1.0
	var d: float = (uhr_c() - float(s[0])) * main.DAY_SECONDS
	return d if d >= 0.0 and d < FRISST else -1.0


# ---------------------------------------------------------------- Wege: Ort zu jeder Sekunde, auf jedem Rechner gleich

static func _vor_weide(z: float) -> Vector3:
	return LP.ort("Tierweide") + Basis(Vector3.UP, LP.dreh("Tierweide")) * Vector3(0, 0, z)


static func _an_karre(vor: float) -> Vector3:
	return LP.ort("TierKarre") + Basis(Vector3.UP, LP.dreh("TierKarre")) * Vector3(0, 0, -vor)


## Ringweg, Nordstraße hinaus zum Waldrand, einmal um den Platz am Holzhof vorbei und wieder heim. Kurz vor der Karre dreht er um
static func _weg_holz() -> Array:
	var w := [_an_karre(-1.1), _an_karre(2.0)]
	for g in [252.0, 257.0, 262.0]:
		w.append(LP.bei(g, 55.0))
	w += [Vector3(-2.6, 0, 214.6), Vector3(0.6, 0, 211.5), Vector3(1.4, 0, 206), Vector3(1.4, 0, 196), Vector3(1.5, 0, 186), Vector3(1.5, 0, 182.4), LADEN, Vector3(-1.5, 0, 182.4),
		Vector3(-1.4, 0, 186), Vector3(-1.4, 0, 196), Vector3(-1.4, 0, 216), Vector3(-1.6, 0, 236), Vector3(-2.6, 0, 245.5)]
	for g in range(250, 79, -10):
		w.append(HALT if g == 80 else LP.bei(float(g), LP.PLATZ_LAUF))
	for g in range(70, -71, -10):
		w.append(LP.bei(float(g), LP.PLATZ_LAUF))
	w += [Vector3(2.6, 0, 245.5), Vector3(1.4, 0, 236), Vector3(1.0, 0, 224), Vector3(-1.4, 0, 219.4)]
	for g in [264.0, 259.0, 254.0, 249.0, 245.0]:
		w.append(LP.bei(g, 52.9))
	return w + [LP.bei(242.2, 53.6), LP.bei(241.2, 55.2), LP.bei(242.3, 56.8), _an_karre(-1.1), _an_karre(0.6)]


static func kurve(nm: String, pts: Array) -> Curve3D:
	if not kurven.has(nm):
		var c := Curve3D.new()
		c.bake_interval = 0.15
		for i in pts.size():
			var t := Vector3.ZERO
			if i > 0 and i < pts.size() - 1:
				t = (pts[i + 1] - pts[i - 1]).normalized() * minf(pts[i].distance_to(pts[i - 1]), pts[i].distance_to(pts[i + 1])) * 0.36
			c.add_point(pts[i], -t, t)
		kurven[nm] = c
	return kurven[nm]


static func _auf(c: Curve3D, s: float) -> Array:
	var l := c.get_baked_length()
	var p := c.sample_baked(clampf(s, 0.0, l), true)
	var v := c.sample_baked(clampf(s + 0.2, 0.0, l), true) - c.sample_baked(clampf(s - 0.2, 0.0, l), true)
	return [p, atan2(-v.x, -v.z)]


## Struppis Runde nach s Sekunden: {} = nicht unterwegs. holz = Stämme auf der Karre
static func holzrunde(s: float) -> Dictionary:
	if s < 0.0:
		return {}
	var a := kurve("karre", WEG_KARRE)
	var b := kurve("holz", WEG_HOLZ)
	var la := a.get_baked_length()
	var hin := la / 2.2
	if s < hin:
		return _zur_karre(a, s * 2.2, 1.0)
	s -= hin
	var laden: float = b.get_closest_offset(LADEN) - HAENGT
	var halt: float = b.get_closest_offset(HALT) - HAENGT
	var ende := b.get_baked_length() - HAENGT
	# [bis zu diesem Punkt der Räder, m/s, danach Pause, Stämme danach]
	var r := 0.0
	var holz := 0
	for ab_ in [[0.0, 1.0, 1.0, 0], [laden, 4.4, 5.0, HOLZ], [halt, 3.8, 4.0, 0], [ende, 4.8, 1.2, 0]]:
		var d: float = (float(ab_[0]) - r) / float(ab_[1])
		if s < d:
			return _gespann(b, r + s * float(ab_[1]), float(ab_[1]), holz)
		s -= d
		r = float(ab_[0])
		if s < float(ab_[2]):
			var g := _gespann(b, r, 0.0, holz)
			if int(ab_[3]) > 0:
				g.holz = mini(HOLZ, int(s / 1.1))   # Stamm für Stamm
			elif holz > 0:
				g.holz = 0 if s > 0.6 else holz
			return g
		s -= float(ab_[2])
		holz = int(ab_[3])
	return _zur_karre(a, la - s * 2.2, -1.0) if s < hin else {}


## Bis die Stämme abgeladen sind
static func holz_dauer() -> float:
	if not kurven.has("dauer"):
		var s := 5.0
		var voll := false
		while not (voll and int(holzrunde(s).get("holz", 0)) == 0):
			voll = voll or int(holzrunde(s).get("holz", 0)) == HOLZ
			s += 0.25
		kurven["dauer"] = s
	return kurven.dauer


static func _zur_karre(c: Curve3D, s: float, ri: float) -> Dictionary:
	var o := _auf(c, s)
	var rest := c.get_baked_length() - s
	if rest < 1.4:   # der letzte Meter ist ein Hüpfer über die Zugstange
		o[0].y = sin(rest / 1.4 * PI) * 0.75
	if rest < 0.7:
		o[1] = lerp_angle(LP.dreh("TierKarre"), float(o[1]), rest / 0.7)
	return {"p": o[0], "ry": float(o[1]) + (PI if ri < 0.0 and rest >= 0.7 else 0.0), "was": "", "tempo": 2.2}


static func _gespann(c: Curve3D, r: float, tempo: float, holz: int) -> Dictionary:
	var hinten := c.sample_baked(r, true)
	var vorn := c.sample_baked(r + HAENGT, true)
	var v := vorn - hinten
	var ry := atan2(-v.x, -v.z)
	return {"p": hinten + v.normalized() * HAENGT, "ry": ry, "was": "", "tempo": tempo, "karre": [hinten, ry], "holz": holz}


## Hin ans Feuer, vorführen, wieder heim
static func kunstrunde(art: String, s: float) -> Dictionary:
	if s < 0.0:
		return {}
	var w := WEG_FEUER.duplicate()
	w.append(BUEHNE[art])
	var c := kurve(art, w)
	var tempo := 3.4
	var weit := c.get_baked_length() / tempo
	s -= KUNST.find(art) * 1.6   # nacheinander los, nicht alle in einem Haufen
	if s < 0.0:
		return {}
	var lauf: String = {"troedel": "panzer", "pingu": "rutsch"}.get(art, "")
	if s < weit:
		var o := _auf(c, s * tempo)
		return {"p": o[0], "ry": o[1], "was": lauf, "tempo": tempo}
	s -= weit
	if s < KUNST_S:
		return {"p": BUEHNE[art], "ry": 0.0, "was": "kunst" if s > 1.0 and s < KUNST_S - 3.0 else "freude", "tempo": 0.0, "kunst": s}
	s -= KUNST_S
	if s < weit:
		var o := _auf(c, (weit - s) * tempo)
		return {"p": o[0], "ry": float(o[1]) + PI, "was": lauf, "tempo": tempo}
	return {}


## Ist es gerade außerhalb der Weide unterwegs?
func reise(art: String, u: float) -> Dictionary:
	var s: Array = eier().get("satt", {}).get(art, [])
	if s.size() != 3 or u < float(s[0]) or u > float(s[1]) + 0.2:
		return {}
	if art == "strauss" and fk.tierhof.gross(art):
		for h in HILFE_AB:
			var r := holzrunde((u - float(s[0]) - float(h)) * main.DAY_SECONDS)
			if not r.is_empty():
				return r
	elif art in KUNST:
		var start := floorf(u) + KUNST_AB
		if start >= float(s[0]) + 0.02 and start < float(s[1]):
			return kunstrunde(art, (u - start) * main.DAY_SECONDS)
	return {}


func weg(art: String) -> bool:
	return reisen.has(art)


## Was soll es auf der Weide tun? [Ort oder INF = bleib, Haltung, Blick] oder leer = herumlaufen wie immer
func auftrag(art: String) -> Array:
	if not FUTTER.has(art):
		return []
	if frisst(art) >= 0.0:
		return [Vector3(NAPF_X[art], 0, NAPF_Z + float(VOR_NAPF[art])), "fressen", 0.0]
	if buddelt(art):
		return [Vector3(0, 0, -3.1), "buddel", 0.0]
	return [] if satt(art) else [Vector3.INF, "faul", 0.0]


func buddelt(art: String) -> bool:
	if art != "kueken" or not satt(art):
		return false
	var d := uhr_c() - float(eier().satt[art][0])
	return HILFE_AB.any(func(h): return d >= h and d < h + BUDDEL_S / main.DAY_SECONDS)


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_futter(art: String) -> void:
	if multiplayer.is_server() and FUTTER.has(art) and fk.tierhof.da(main._sender(), 12.0):
		fuettern(main._sender(), art)


func fuettern(s: int, art: String) -> bool:
	if not eier().get("da", {}).has(art) or satt(art) or weg(art):
		return false
	var it: String = FUTTER[art][1]
	if main.hat(s, it) < STUECK:
		main._tell(s, FUTTER[art][2])
		return false
	main.nimm(s, it, STUECK)
	main._send_inv(s)
	var u := uhr_c()
	var d := eier().duplicate(true)
	d.get_or_add("satt", {})[art] = [u, u + SATT_TAGE, 0]
	main.prog["eier"] = d
	main.sync_prog.rpc(main.prog)
	futter_fx.rpc(s, art)
	return true


## Wie oft durfte die Art heute schon helfen?
func _hilfe_frei(d: Dictionary, art: String) -> bool:
	var tg := floori(uhr_c())
	var h: Dictionary = d.get("hilfe", {})
	if int(h.get("tag", -1)) != tg:
		h = {"tag": tg, "n": {}}
		d["hilfe"] = h
	if int(h.n.get(art, 0)) >= HILFE_TAG:
		return false
	h.n[art] = int(h.n.get(art, 0)) + 1
	return true


## Jede Sekunde: fertige Hilfen gutschreiben, morgens nach Babys schauen
func host_takt() -> void:
	var u := uhr_c()
	for art in ["strauss", "kueken"]:
		var s: Array = eier().get("satt", {}).get(art, [])
		if s.size() != 3 or int(s[2]) >= HILFE_AB.size():
			continue
		var dauer := holz_dauer() if art == "strauss" else BUDDEL_S
		if u < float(s[0]) + float(HILFE_AB[int(s[2])]) + dauer / main.DAY_SECONDS:
			continue
		var d := eier().duplicate(true)
		d.satt[art][2] = int(s[2]) + 1
		var geritten: bool = main.players_node.get_children().any(func(p): return p.riding and p.reittier == art)
		var klein: bool = art == "strauss" and not fk.tierhof.gross(art)
		var darf: bool = not geritten and not klein and _hilfe_frei(d, art)
		main.prog["eier"] = d
		if darf and art == "strauss":
			_holz_bringen()
		elif darf:
			var r: Dictionary = main.prog.get_or_add("regal", {})
			r["samen"] = int(r.get("samen", 0)) + 1
			main._send_team(0, "Krümeline hat einen Samen ausgebuddelt. Er liegt jetzt im Regal Rohstoffe.")
			samen_fx.rpc()
		main.sync_prog.rpc(main.prog)
	_kind_schauen(u)


func _holz_bringen() -> void:
	var n := mini(HOLZ, int(main.wood_cap()) - int(main.wood_store))
	if n <= 0:
		main._send_team(0, "Struppi hat Holz geholt, aber euer Holzlager ist voll. Er stapelt es wieder in den Wald.")
		return
	main.wood_store += n
	main._fill_racks()
	main._send_team(0, "Struppi hat %d Stämme aus dem Wald geholt. Sie liegen jetzt im Holzlager." % n)
	if main.holzhof and main.holzhof.node:
		main.holzhof.ankunft_fx.rpc(HALT, n, 0.0, n)


func _kind_schauen(u: float) -> void:
	var tg := floori(u)
	var d := eier()
	if main.day_time < 0.27 or main.day_time > 0.6 or tg - int(d.get("ktag", -99)) < KIND_PAUSE or d.get("kind", []).size() >= KIND_MAX:
		return
	var paar := kind_paar()
	if paar.is_empty():
		return
	d = d.duplicate(true)
	d.get_or_add("kind", []).append([paar[0], paar[1], u])
	d["ktag"] = tg
	main.prog["eier"] = d
	main.sync_prog.rpc(main.prog)
	main._send_team(0, "Auf der Tierweide ist ein Baby! Es sieht aus wie %s, hat aber die Farbe von %s." % [FUTTER[paar[0]][0], FUTTER[paar[1]][0]])
	kind_fx.rpc()


## Zwei große, satte Tiere, deren Mischung es noch nicht gibt
func kind_paar() -> Array:
	var g: Array = FUTTER.keys().filter(func(a): return satt(a) and fk.tierhof.gross(a))
	var da_: Array = eier().get("kind", []).map(func(k): return k[0])
	g.shuffle()
	for a in g:
		for b in g:
			if a != b and not a in da_:   # jede Art nur einmal als Baby, dann sehen alle verschieden aus
				return [a, b]
	return []


# ---------------------------------------------------------------- Was man sieht

@rpc("authority", "call_local", "reliable")
func futter_fx(peer: int, art: String) -> void:
	if headless or fk.tierhof.node == null or not FUTTER.has(art):
		return
	var z: Vector3 = fk.tierhof.welt(Vector3(NAPF_X[art], 0.2, NAPF_Z))
	var p = main._player(peer)
	var von: Vector3 = (p.global_position if p else z) + Vector3(0, 1.1, 0)
	for i in STUECK:
		var m := MeshInstance3D.new()
		main.item_modell(m, FUTTER[art][1], 0.55)
		main.add_child(m)
		m.global_position = von
		var tw := m.create_tween()
		tw.tween_interval(i * 0.18)
		tw.tween_method(func(t: float): m.global_position = von.lerp(z, t) + Vector3(0, sin(t * PI) * 0.8, 0), 0.0, 1.0, 0.45)
		tw.tween_callback(m.queue_free)
	main.play_sfx("biss", von, 2.0, 0.9)
	get_tree().create_timer(FRISST - 1.0).timeout.connect(func():
		var f: Dictionary = fk.tierhof.figuren.get(art, {})
		if f.is_empty() or not is_instance_valid(f.n):
			return
		f.blase.text = SATT_SPRUCH[art]
		f.ruf = 4.5
		f.freude = 1.4
		main.play_sfx("plumps", f.n.global_position, -4.0, 1.5))


@rpc("authority", "call_local", "reliable")
func samen_fx() -> void:
	if headless or fk.tierhof.node == null:
		return
	var o: Vector3 = fk.tierhof.welt(Vector3(0, 0.2, -3.9))
	if main.local_player.global_position.distance_to(o) > 60.0:
		return
	melde(o, Color(0.45, 0.3, 0.17), "pluck", 1.2)
	var m := MeshInstance3D.new()
	main.item_modell(m, "samen", 0.9)
	main.add_child(m)
	m.global_position = o
	var tw := m.create_tween()
	tw.tween_property(m, "position:y", 1.6, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(m, "rotation:y", 9.0, 2.2)
	tw.tween_interval(0.6)
	tw.tween_property(m, "scale", Vector3.ONE * 0.05, 0.3)
	tw.tween_callback(m.queue_free)


@rpc("authority", "call_local", "reliable")
func kind_fx() -> void:
	if headless or fk.tierhof.node == null:
		return
	main.confetti_at(fk.tierhof.welt(Vector3(0, 1.0, -1.0)))
	main.play_sfx("fanfare", fk.tierhof.welt(Vector3.ZERO), -2.0)


## Ein Tier samt Gesichtern (müde, satt, froh). Babys bekommen die Farbe vom anderen Tier
func tier_neu(art: String, eltern: Node3D) -> Node3D:
	var wer := art
	var farbe := ""
	if not FUTTER.has(art):
		var k: Array = eier().kind[int(art.trim_prefix("kind"))]
		wer = k[0]
		farbe = k[1]
	var n: Node3D = TFU.neu(main, wer, eltern)
	var gross_ := wer.capitalize()
	for g in ["Muede", "Satt", "Froh"]:
		var mi: MeshInstance3D = fk.teil(n.kopf, FGLB, g + gross_, Vector3.ZERO)
		mi.visible = false
		n.set_meta(g, mi)
	if farbe != "":
		n.scale = Vector3.ONE * KIND_GR
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 40.0
			for i in mi.mesh.get_surface_count():
				var m := _malen(mi.mesh.surface_get_material(i), farbe)
				if m:
					mi.set_surface_override_material(i, m)
	return n


## Fell, Federn, Haut und Panzer in der neuen Farbe, hell bleibt hell. Jede Farbe gibt es nur einmal als Material
func _malen(m: Material, farbe: String) -> Material:
	var sm := m as StandardMaterial3D
	if sm == null or not ["Fell", "Feder", "Haut", "Panzer"].any(func(w): return sm.resource_name.begins_with(w)):
		return null
	var k := sm.resource_name + "|" + farbe
	if not gemalt.has(k):
		var neu: StandardMaterial3D = sm.duplicate()
		var hell := sm.albedo_color.get_luminance()
		var c: Color = FARBE[farbe]
		neu.albedo_color = c.lerp(Color.WHITE, 0.55) if hell > 0.6 else (c if hell > 0.2 else c.darkened(0.28))
		gemalt[k] = neu
	return gemalt[k]


func _gesicht(n: Node3D, laune: int, froh: bool) -> void:
	n.laune = laune
	(n.get_meta("Muede") as Node3D).visible = laune < 0 and not froh
	(n.get_meta("Satt") as Node3D).visible = laune > 0
	(n.get_meta("Froh") as Node3D).visible = froh


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		return
	super(delta)
	_uhr_takt()
	takt_s += delta
	if takt_s >= 1.0:
		takt_s = 0.0
		if multiplayer.is_server() and not eier().get("satt", {}).is_empty():
			host_takt()
	if headless or main.local_player == null:
		return
	var u := uhr_c()
	reisen.clear()
	if not eier().get("satt", {}).is_empty():
		for art in FUTTER:
			var r := reise(art, u)
			if not r.is_empty():
				reisen[art] = r
	var lp: Vector3 = main.local_player.global_position
	_unterwegs(delta, lp)
	_karre(delta, lp)
	if fk.tierhof.node and lp.distance_to(fk.tierhof.node.global_position) < NAH:
		_weide(delta)


## Figuren außerhalb der Weide, nur wenn jemand in der Nähe ist
func _unterwegs(delta: float, lp: Vector3) -> void:
	var geritten := []
	for p in main.players_node.get_children():
		if p.riding:
			geritten.append(p.reittier)
	for art in FUTTER:
		var r: Dictionary = reisen.get(art, {})
		if r.is_empty() or art in geritten or lp.distance_to(r.p) > 85.0:
			if unterwegs.has(art):
				unterwegs[art].n.queue_free()
				for x in unterwegs[art].extra:
					x.queue_free()
				unterwegs.erase(art)
			continue
		if not unterwegs.has(art):
			var f := {"n": tier_neu(art, main), "extra": []}
			f.n.set_meta("darf_rein", true)
			unterwegs[art] = f
		var n: Node3D = unterwegs[art].n
		var gr: float = fk.tierhof.groesse(art)
		n.scale = Vector3.ONE * gr
		n.position = r.p
		n.rotation.y = r.ry
		_gesicht(n, 1, r.was in ["kunst", "freude"])
		n.bewegen(delta, r.tempo, r.was)
		if r.has("kunst"):
			_kunst(art, unterwegs[art], r, gr)
		elif not unterwegs[art].extra.is_empty():
			for x in unterwegs[art].extra:
				x.queue_free()
			unterwegs[art].extra = []


## Ball auf Frostels Kopf und auf Trödels Bauch, Reifen für Knut
func _kunst(art: String, f: Dictionary, r: Dictionary, gr: float) -> void:
	if f.extra.is_empty():
		f.extra = [fk.teil(main, FGLB, "KunstReif" if art == "schnabi" else "KunstBall", r.p)]
		f.extra[0].set_meta("darf_rein", true)
		main.chips(r.p + Vector3(0, 0.6, 0), Color(1, 0.85, 0.35), 12)
		f["jubel"] = false
	var x: Node3D = f.extra[0]
	if art == "schnabi":
		x.scale = Vector3.ONE * gr
	else:
		var hoch: float = (1.18 if art == "pingu" else 1.35) * gr
		x.scale = Vector3.ONE * gr * (0.75 if art == "pingu" else 1.2)
		x.position = r.p + Vector3(0, hoch + absf(sin(float(r.kunst) * 4.0)) * (0.12 if art == "pingu" else 0.55) * gr, 0)
		x.rotation = Vector3(float(r.kunst) * 5.0, 0, 0)
	if float(r.kunst) > KUNST_S - 3.0 and not f.jubel:
		f.jubel = true
		main.play_sfx("applaus", r.p, -4.0, 1.0)
		main.confetti_at(r.p + Vector3(0, 1.4, 0))


func _karre(delta: float, lp: Vector3) -> void:
	if karre == null:
		return
	var da_: bool = eier().get("da", {}).has("strauss") or alle
	karre.visible = da_ and lp.distance_to(karre.global_position) < 90.0
	if not da_:
		return
	var r: Dictionary = reisen.get("strauss", {})
	var faehrt: bool = r.has("karre") and unterwegs.has("strauss")
	var p: Vector3 = r.karre[0] if faehrt else node.global_transform * RAD
	var weit := p.distance_to(karre_war)
	karre_war = p
	karre.global_position = p
	karre.global_rotation = Vector3(0, r.karre[1] if faehrt else node.global_rotation.y, 0)
	var holz := int(r.holz) if faehrt else 0
	for i in staemme.size():
		if staemme[i].visible != (i < holz):
			staemme[i].visible = i < holz
			if karre.visible:
				melde(p + Vector3(0, 0.9, 0), Color(0.7, 0.5, 0.3), "holzblock", 0.9 + i * 0.05)
	if faehrt and r.tempo > 0.0 and weit < 2.0:
		karre.position.y = absf(sin(uhr * 11.0)) * 0.025   # es holpert
		for rad in raeder:
			rad.rotation.x -= weit / 0.355
		staub_t -= delta
		if staub_t <= 0.0:
			staub_t = 0.35
			main.chips(p + Vector3(0, 0.1, 0), Color(0.72, 0.6, 0.42), 2)


## Näpfe, Gesichter und das Buddeln
func _weide(delta: float) -> void:
	var th: Node = fk.tierhof
	for art in eier().get("da", {}):
		if not napf.has(art) or not is_instance_valid(napf[art].n):
			_napf_bauen(art)
		var s := frisst(art)
		for i in STUECK:
			var e: Node3D = napf[art].essen[i]
			e.visible = s > 0.6
			if e.visible:
				e.scale = Vector3.ONE * 0.55 * clampf((FRISST - 1.5 - s) / 5.0 + (0.4 if i == 0 else 0.0), 0.05, 1.0)
	for art in th.figuren:
		var f: Dictionary = th.figuren[art]
		if not is_instance_valid(f.n) or not f.n.visible:
			continue
		if FUTTER.has(art):
			var ist_satt := satt(art) and frisst(art) < 0.0
			var ruhig: bool = ist_satt and fmod(th.t() + art.length() * 1.7, 5.0) < 1.6   # satte Tiere genießen still
			_gesicht(f.n, 1 if ist_satt else (-1 if not satt(art) else 0), f.freude > 0.0 or ruhig or frisst(art) >= 0.0)
		else:
			_gesicht(f.n, 0, f.freude > 0.0)
	_hunger_ruf(delta)
	var b := buddelt("kueken")
	if b and haufen == null:
		haufen = fk.teil(th.node, FGLB, "Buddelhaufen", Vector3(0.55, 0, -4.1))
	if haufen:
		haufen.visible = b
	if b:
		staub_t -= delta
		if staub_t <= 0.0:
			staub_t = 0.25
			main.chips(th.welt(Vector3(0, 0.15, -3.5)), Color(0.45, 0.3, 0.17), 3)


## Ab und zu sagt eines der hungrigen Tiere, was es mag. Nie alle auf einmal
func _hunger_ruf(delta: float) -> void:
	hunger_t -= delta
	if hunger_t > 0.0 or main.is_night():
		return
	hunger_t = 28.0
	if not fk.nah(fk.tierhof.node, 14.0):
		return
	var h: Array = FUTTER.keys().filter(func(a): return fk.tierhof.figuren.has(a) and fk.tierhof.figuren[a].n.visible and not satt(a))
	if not h.is_empty():
		var f: Dictionary = fk.tierhof.figuren[h.pick_random()]
		f.blase.text = FUTTER[f.n.art][3]
		f.ruf = 5.0


func _napf_bauen(art: String) -> void:
	var o := Vector3(NAPF_X[art], 0, NAPF_Z)
	var n: Node3D = fk.teil(fk.tierhof.node, FGLB, "Napf%d" % FUTTER.keys().find(art), o)
	var l: Label3D = fk.schild(n, FUTTER[art][0], Vector3(0, 0.6, -0.478), 34, Color(0.28, 0.16, 0.07))
	l.visibility_range_end = 25.0
	l.double_sided = false
	var essen := []
	for i in STUECK:
		var m := MeshInstance3D.new()
		main.item_modell(m, FUTTER[art][1], 0.55)
		m.position = Vector3(-0.09 + i * 0.18, 0.11, 0.03 * i)
		m.rotation.y = i * 1.3
		m.visible = false
		n.add_child(m)
		essen.append(m)
	napf[art] = {"n": n, "essen": essen}


func _ort() -> void:
	karre = Node3D.new()
	karre.set_meta("darf_rein", true)
	node.add_child(karre)
	karre.position = RAD
	fk.teil(karre, FGLB, "TierKarre", Vector3.ZERO)
	raeder = [fk.teil(karre, FGLB, "KarrenRad", Vector3(-0.54, 0.355, 0)), fk.teil(karre, FGLB, "KarrenRad", Vector3(0.54, 0.355, 0))]
	staemme = []
	for p in [Vector3(-0.2, 0.68, 0), Vector3(0.17, 0.68, 0.02), Vector3(-0.02, 0.93, -0.02), Vector3(-0.02, 1.2, 0.03)]:
		var m: MeshInstance3D = fk.teil(karre, FGLB, "KarrenStamm", p)
		m.visible = false
		staemme.append(m)


# ---------------------------------------------------------------- Ziel

func target(_p: Vector3) -> Array:
	if headless or fk.tierhof.node == null or not fk.nah(fk.tierhof.node, 12.0):
		return []
	var da: Array = napf.keys().filter(func(a): return is_instance_valid(napf[a].n))
	var i: int = main.interact.bester(da.map(func(a): return [napf[a].n.global_position + Vector3(0, 0.25, 0), 4.2, 0.93]), self)   # stehen zwei hintereinander, gilt der angesehene
	return ["napf", da[i]] if i >= 0 else []


func prompt(z: Array) -> String:
	var art := str(z[1])
	var it: String = FUTTER[art][1]
	var nm := str(FUTTER[art][0])
	if weg(art):
		return "%s ist gerade unterwegs" % nm
	if satt(art):
		return "%s ist satt und zufrieden" % nm
	if vorrat(art) < STUECK:
		return "%s mag %s. Du hast %d von %d" % [nm, tr(main.sache(it, 2)), vorrat(art), STUECK]
	return "[E] %d %s für %s hinlegen" % [STUECK, tr(main.sache(it, STUECK)), nm]


func use(z: Array) -> void:
	req_futter.rpc_id(1, str(z[1]))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var th: Node = fk.tierhof
	var alt := [main.prog.get("eier"), main.prog.get("klima"), main.day_time, main.inv.get(1, {}).duplicate(), main.wood_store, main.prog.get("regal"), reisen.duplicate()]
	var tag := func(t: int, dz: float):
		main.prog["klima"] = {"tage": t}
		main.day_time = dz
		_uhr_takt()
	reisen.clear()
	var da_ := {}
	for a in FUTTER:
		if not main.ITEMS.has(FUTTER[a][1]) or not th.TIER.has(a):
			f.append("tierfutter Tabelle %s" % a)
		da_[a] = jetzt() - th.GROSS_S - 5.0
	if FUTTER.values().map(func(x): return x[1]).any(func(x): return FUTTER.values().filter(func(y): return y[1] == x).size() > 1):
		f.append("tierfutter zwei Tiere mögen dasselbe")
	main.prog["eier"] = {"da": da_}
	main.prog["regal"] = {}
	main.inv[1] = {"melone": 3, "banane": 2, "pilz": 1}
	tag.call(50, 0.3)
	if auftrag("pingu") != [Vector3.INF, "faul", 0.0] or satt("strauss"):
		f.append("tierfutter hungrig")
	if fuettern(1, "troedel") or not fuettern(1, "strauss") or fuettern(1, "strauss") or int(main.inv[1].melone) != 1 or not satt("strauss") or auftrag("strauss")[1] != "fressen":
		f.append("tierfutter füttern %s" % str(eier().get("satt")))
	fuettern(1, "kueken")
	# Hilfe: genau zwei Mal je Napf, egal wie oft der Host zählt
	main.wood_store = 0
	for i in 60:
		tag.call(50 + int(0.3 + i * 0.025), fmod(0.3 + i * 0.025, 1.0))
		host_takt()
	if int(main.wood_store) != mini(HOLZ * 2, main.wood_cap()) or int(main.prog.regal.get("samen", 0)) != 2:
		f.append("tierfutter Hilfe Holz %d Samen %d" % [main.wood_store, int(main.prog.regal.get("samen", 0))])
	if satt("strauss"):
		f.append("tierfutter bleibt ewig satt")
	var hd := eier().duplicate(true)
	if not (_hilfe_frei(hd, "x") and _hilfe_frei(hd, "x")) or _hilfe_frei(hd, "x"):
		f.append("tierfutter Tagesgrenze")
	# Babys: zwei Satte, eine Pause, eine Obergrenze
	main.prog.eier.erase("kind")
	main.prog.eier.erase("ktag")
	for i in 12:
		tag.call(60 + i, 0.4)
		if i > 0:
			for a in FUTTER:
				main.prog.eier.get_or_add("satt", {})[a] = [uhr_c() - 0.1, uhr_c() + 0.5, 2]
		_kind_schauen(uhr_c())
		if i == 0 and not eier().get("kind", []).is_empty() or i == 2 and eier().kind.size() != 1:
			f.append("tierfutter Baby zur falschen Zeit")
	var kd: Array = eier().get("kind", [])
	if kd.size() != KIND_MAX or kd.any(func(k): return k[0] == k[1]) or alle_tiere().size() != FUTTER.size() + KIND_MAX:
		f.append("tierfutter Babys %s" % str(kd))
	# Wege: ohne Sprung, frei von Bäumen, am Ende wieder daheim
	var dauer := holz_dauer()
	if dauer > 0.4 * main.DAY_SECONDS or dauer < 15.0:
		f.append("tierfutter Runde dauert %.0f s" % dauer)
	for w in [["strauss", 0.0], ["troedel", 5.0], ["pingu", 5.0], ["schnabi", 5.0]]:
		var war := Vector3.INF
		for i in 1600:
			var r: Dictionary = holzrunde(w[1] + i * 0.1) if w[0] == "strauss" else kunstrunde(w[0], w[1] + i * 0.1)
			if r.is_empty():
				if war == Vector3.INF or war.distance_to(WEG_KARRE[0]) > 0.6:
					f.append("tierfutter %s kommt nicht heim %s" % [w[0], str(war)])
				break
			if war != Vector3.INF and war.distance_to(r.p) > 0.8:
				f.append("tierfutter %s springt bei %.1f s: %s zu %s" % [w[0], i * 0.1, str(war), str(r.p)])
				break
			war = r.p
			if main._tree_near(r.p, 0.6):
				f.append("tierfutter %s läuft in einen Baum %s" % [w[0], str(r.p)])
				break
	# Mitternacht: die Uhr läuft auch weiter, wenn der neue Tag erst später ankommt
	tag.call(70, 0.99)
	var u0 := uhr_c()
	main.day_time = 0.01
	_uhr_takt()
	if absf(uhr_c() - u0 - 0.02) > 0.001:
		f.append("tierfutter Mitternacht %.3f" % (uhr_c() - u0))
	for i in 3:
		var k: String = ["eier", "klima", "regal"][i]
		var v = alt[[0, 1, 5][i]]
		if v == null:
			main.prog.erase(k)
		else:
			main.prog[k] = v
	main.day_time = alt[2]
	main.inv[1] = alt[3]
	main.wood_store = alt[4]
	reisen = alt[6]
	tag_plus = 0
	return f


func posen() -> void:
	var ma = main
	var los := func(dz: float, satt_: Array, seit: float):
		var th: Node = fk.tierhof
		if th.node == null:
			th.errichten(false)
		ma.day_time = dz
		letzt_d = dz
		var d := {}
		for a in FUTTER:
			d[a] = jetzt() - 9999.0
		var s := {}
		for a in satt_:
			s[a] = [uhr_c() - seit / ma.DAY_SECONDS, uhr_c() + 0.6, 2]
		ma.prog["eier"] = {"da": d, "satt": s, "kind": [["strauss", "troedel", 0.0], ["kueken", "pingu", 0.0], ["troedel", "strauss", 0.0]], "ktag": 9999}
		var lp = ma.local_player
		if not lp.first_person:
			lp.toggle_view()
	var weide := func(nm: String, von: Vector3, nach: Vector3, pitch: float, dz: float, s: Array, seit: float, warte: float):
		ma.shot_posen.append([nm, func():
			los.call(dz, s, seit)
			ma._pose(fk.tierhof.welt(von), fk.tierhof.welt(nach), pitch)
			await get_tree().create_timer(warte).timeout])
	weide.call("t181_hungrig", Vector3(0.6, 1.2, -4.6), Vector3(0, 0.3, 0), -0.35, 0.4, [], 0.0, 4.0)
	weide.call("t181_satt", Vector3(0.6, 1.2, -4.6), Vector3(0, 0.3, 0), -0.35, 0.4, FUTTER.keys(), 300.0, 5.0)
	weide.call("t181_napf", Vector3(-2.9, 0.5, -6.6), Vector3(-2.9, 0.4, -3.0), -0.2, 0.4, FUTTER.keys(), -0.2, 5.5)
	weide.call("t181_buddeln", Vector3(1.6, 0.3, -7.2), Vector3(0, 0.4, -3.5), -0.18, 0.4, ["kueken"], 20.0, 3.0)
	weide.call("t181_baby", Vector3(0.4, 0.5, -3.7), Vector3(0.9, 0.2, 0), -0.3, 0.4, FUTTER.keys(), 300.0, 3.0)
	for w in [["t181_karre_wald", 24.5, Vector3(5.0, 0.3, 186.5), Vector3(0.5, 0.7, 181.5)], ["t181_karre_voll", 33.0, Vector3(4.5, 0.3, 219.0), Vector3(-1.4, 0.7, 210.0)], ["t181_karre_parkt", 400.0, LP.bei(247.0, 51.5) + Vector3(0, 0.4, 0), LP.ort("TierKarre") + Vector3(0, 0.5, 0)]]:
		ma.shot_posen.append([w[0], func():
			los.call(0.45, ["strauss"], w[1])
			ma._pose(w[2], w[3], -0.12)
			await get_tree().create_timer(2.5).timeout])
	ma.shot_posen.append(["t181_feuer", func():
		los.call(KUNST_AB + 52.0 / ma.DAY_SECONDS, KUNST, 200.0)
		ma._pose(Vector3(0.2, 0.3, 280.8), Vector3(0.2, 0.7, 275.5), -0.1)
		await get_tree().create_timer(3.0).timeout])
