extends Node
## Update 168 "Neues im Wald": verteilt sechs kleine Entdeckungen, damit draussen.gd nur einen Haken braucht.
## jahresringe.gd, gluehfreund.gd, trampolin.gd, leuchtspur.gd, zettelbaum.gd, opafotos.gd, zwischen.gd (Grundklasse waldding.gd)
## Damit niemand überrollt wird, zählt der Host die Spielzeit nach der Einführung (prog.wn.t) und gibt eins nach dem anderen frei (AB).
## Stand: prog.wn {"t": Sekunden, je Teil ein eigener Schlüssel}

const AB := {"ringe": [22, 2], "freund": [36, 2], "pilze": [50, 4], "spur": [64, 2], "zettel": [80, 3], "fotos": [96, 2], "zwischen": [0, 13], "bad": [0, 15]}  # [Minuten Spielzeit, freie Zone]
## Einmal gesucht (platz), dann festgeschrieben: sonst stünde alles woanders, sobald ein anderes Update Bäume wegnimmt, und Opas Fotos passten nicht mehr.
const FEST := {4: Vector3(-179.36, 0, 312.22), 9: Vector3(-65.89, 0, -116.31), 15: Vector3(657.92, 0, -139.25), 3: Vector3(-70.78, 0, 164.74)}
const ALT_ZONE := 4                 # wer schon so weit ist, hat die ersten Minuten längst hinter sich
const TIPPS := [
	"Tipp: Manche Stümpfe erzählen eine Geschichte. Schau auf die Jahresringe und drück [E].",
	"Tipp: In manchen Nächten leuchtet eine Spur im Wald. Folge ihr, bevor der Morgen kommt.",
	"Tipp: Leuchtet dein Glühwürmchen heller, dann ist etwas in der Nähe. Es zeigt dir auch die Richtung.",
	"Tipp: In den Zonen 4, 9 und 15 stehen Riesenbäume mit roten Pilzen. Spring auf einen Pilz, er wirft dich auf den nächsten Ast.",
	"Tipp: Am Zettelbaum in Zone 3 hängen Wünsche von Reisenden. Manche kannst du erfüllen.",
	"Tipp: Hast du ein altes Foto von Opa gefunden? Nimm mit [P] die Kamera hoch, dann siehst du es in der Ecke.",
]

var main: Node
var d: Node                         # draussen.gd
var headless := DisplayServer.get_name() == "headless"
var teile := {}
var takt := 0.0
var _plaetze := {}


func _ready() -> void:
	for e in [["ringe", "res://jahresringe.gd"], ["freund", "res://gluehfreund.gd"], ["pilze", "res://trampolin.gd"], ["spur", "res://leuchtspur.gd"], ["zettel", "res://zettelbaum.gd"], ["fotos", "res://opafotos.gd"], ["zwischen", "res://zwischen2.gd"], ["bad", "res://froschbad.gd"]]:
		if not ResourceLoader.exists(e[1]):
			continue
		var t: Node = load(e[1]).new()
		t.name = str(e[0]).capitalize()
		t.main = main
		t.n = self
		t.id = e[0]
		teile[e[0]] = t
		add_child(t)
	(func():  # auch die Fernrohre auf den Ausgucken zeigen sie
		var rohr: Node = d.wald.ausguck
		rohr.ziel("wn_zettel", "Da hinten weht ein Baum voller Zettel!", func(): return teile.zettel.xf().origin if frei("zettel") else Vector3.INF)
		for z in teile.pilze.ZONEN:
			rohr.ziel("wn_pilz%d" % z, "Da steht ein Riesenbaum mit roten Pilzen!", func(): return teile.pilze.xf(z).origin if frei("pilze") and z <= int(main.unlocked_zone) else Vector3.INF)).call_deferred()


func daten() -> Dictionary:
	if typeof(main.prog.get("wn")) != TYPE_DICTIONARY:
		main.prog["wn"] = {}
	return main.prog.wn


func frei(id: String) -> bool:
	return float(main.prog.get("wn", {}).get("t", 0.0)) >= float(AB[id][0]) * 60.0 and int(main.unlocked_zone) >= int(AB[id][1]) \
		and (id != "pilze" or main.baustellen.zonen_teil(4) >= 0.4)  # Update 197: nicht gleich beim Öffnen von Zone 4


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	takt -= delta
	if takt <= 0.0:
		takt = 0.5
		if multiplayer.is_server() and (main.tutor == null or main.tutor.fertig()):
			_zeit()
		for id in teile:
			teile[id].takt(teile[id].da())
	for id in teile:
		teile[id].bild(delta)


func _zeit() -> void:
	var w := daten()
	var vorher := AB.keys().filter(frei)
	w["t"] = float(w.get("t", 20.0 * 60.0 if int(main.unlocked_zone) >= ALT_ZONE else 0.0)) + 0.5
	if AB.keys().filter(frei) != vorher:
		main.sync_prog.rpc(main.prog)


## Freie Lücke im Wald neben einem Weg: kein Baum, kein Ort eines anderen Moduls. Hängt nur von Zone und Nummer ab, alle rechnen dasselbe aus.
## Rückgabe {p, ry (Vorderseite zum Weg)}. Es gibt immer einen Platz. Ob er noch frei ist, fragt der Selbsttest mit enge().
func platz(z: int, r: float, nr := 0) -> Dictionary:
	var key := Vector3i(z, int(r * 10.0), nr)
	if _plaetze.has(key):
		return _plaetze[key]
	var meiden := [] if FEST.has(z) else _meiden(z)
	var rng := RandomNumberGenerator.new()
	rng.seed = z * 1000 + nr * 77 + 168
	var best := {"frei": -99.0}
	if FEST.has(z):
		best = {"p": FEST[z]}
	for i in 0 if FEST.has(z) else 4000:
		var p: Vector3 = main._at_q(rng.randf() * TAU, lerpf(main.ZR[z - 1] + r + 4.0, main.ZR[z] - r - 4.0, rng.randf()))
		if main._on_trail(p, r + 2.6) or not main._on_trail(p, r + 22.0) or d.frei_halten(p) or d.bahn.frei_halten(p, r):
			continue
		var luft := INF
		for m in meiden:
			luft = minf(luft, main._flat(p).distance_to(main._flat(m[0])) - float(m[1]) - r)
		if luft > float(best.frei):
			luft = minf(luft, _luft(p, r))
		if luft > float(best.frei):
			best = {"p": p, "frei": luft}
			if luft > 1.0:
				break
	var a := 0.0
	for k in 24 * 6:  # Vorderseite zum nächsten Weg
		var w := (k % 24) * TAU / 24.0
		if main._on_trail(best.p + Vector3(-sin(w), 0, -cos(w)) * (r + 2.0 + (k / 24) * 4.0), 2.0):
			a = w
			break
	best["ry"] = a
	_plaetze[key] = best
	return best


func _meiden(z: int) -> Array:
	var meiden: Array = d.spaet._meiden(z) + d.ecken.kreise() + d.wald.kreise()
	meiden.append([main.funktionen.zonenleute.ort(z).p, 5.0])
	for k in _plaetze:
		if k.x != z:
			meiden.append([_plaetze[k].p, k.y / 10.0 + 14.0])
	return meiden


## Wie viel Luft hat der festgeschriebene Platz noch (< 0 = zu eng)? Nur für den Selbsttest: die Orte ringsum auszurechnen hielt sonst
## beim Laden einer großen Welt das Bild mehrere Sekunden an (Update 196)
func enge(z: int, r: float) -> float:
	var luft := _luft(FEST[z], r)
	for m in _meiden(z):
		luft = minf(luft, main._flat(FEST[z]).distance_to(main._flat(m[0])) - float(m[1]) - r)
	return luft


## Luft bis zum nächsten Baum und zur nächsten Landmarke
func _luft(p: Vector3, r: float) -> float:
	var luft := INF
	var k0 := Vector2i(floori(p.x / main.CHUNK), floori(p.z / main.CHUNK))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for i in main.chunk_trees.get(k0 + Vector2i(dx, dz), []):
				luft = minf(luft, main.t_pos[i].distance_to(Vector2(p.x, p.z)) - main._base_r(main.t_zone[i]) * main.SIZE_R[main.t_size[i]] - r)
	var k1 := Vector2i(floori(p.x / 40.0), floori(p.z / 40.0))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var s: Array = main.zonen.site(k1 + Vector2i(dx, dz))
			for c in (s[3] if not s.is_empty() else []):
				luft = minf(luft, p.distance_to(c[0]) - float(c[1]) - r)
	return luft


## Host: kleine Belohnung in Stämmen der höchsten freien Zone
func lohn(staemme: float) -> float:
	var m: float = staemme * main.zone_value(int(main.unlocked_zone)) * main.mill_mult()
	main.money += m
	return m


func melden() -> void:
	main.sync_prog.rpc(main.prog)


## Was das Glühwürmchen spürt: Weltpunkte in der Nähe, die noch keiner gefunden hat
func geheimnisse() -> Array:
	var a := []
	for i in d.ecken.dinge.size():
		if d.ecken.stand_von(i) < 2 and int(d.ecken.ort(i).z) <= int(main.unlocked_zone):
			a.append(d.ecken.ort(i).p)
	for z in range(2, int(main.unlocked_zone) + 1):
		if not main.lichtung_found(z):
			a.append(main.lichtung_pos(z))
	for id in teile:
		a.append_array(teile[id].spuerbar())
	a.append_array(d.verborgen.geheimnisse())
	return a


# ---------------------------------------------------------------- Netz, [E], Fenster

@rpc("any_peer", "call_local", "reliable")
func req(id: String, was: String, i: int) -> void:
	if multiplayer.is_server() and teile.has(id) and main._player(main._sender()) != null and teile[id].da():
		teile[id].bitte(main._sender(), was, i)


@rpc("authority", "call_local", "reliable")
func fx(id: String, was: String, dat: Array) -> void:
	if teile.has(id):
		teile[id].fx(was, dat)


func target(_pos: Vector3) -> Array:
	for id in teile:
		if teile[id].da():
			var t: Array = teile[id].target()
			if not t.is_empty():
				return ["c3", self, id] + t
	return []


func prompt(t: Array) -> String:
	return teile[t[2]].prompt(t.slice(3))


func use(t: Array) -> void:
	teile[t[2]].use(t.slice(3))


## main._fill_overlay: Fenster heißen "wn_<Teil>"
func fenster(ob: Node) -> void:
	teile[str(main.overlay_kind).trim_prefix("wn_")].fenster(ob)


func on_fell(s: int, idx: int) -> void:
	if teile.has("zettel"):
		teile.zettel.baum(s, idx)


func ereignis(s: int, art: String) -> void:
	if teile.has("zettel"):
		teile.zettel.ereignis(s, art)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var zone: int = main.unlocked_zone
	var geld: float = main.money
	var inv: Dictionary = main.inv.duplicate(true)
	main.prog["wn"] = {"t": 0.0}
	for id in AB:
		if frei(id):
			f.append("waldneu %s zu früh" % id)
	main.unlocked_zone = main.MAX_ZONE
	main.prog.wn = {"t": 99999.0}
	for id in teile:
		if not teile[id].da():
			f.append("waldneu %s fehlt" % id)
		f.append_array(teile[id].selbsttest())
	main.unlocked_zone = zone
	main.money = geld
	main.inv = inv
	print("WALDNEU %s Fehler: %s" % [_plaetze.keys().map(func(k): return "z%d frei %.1f %s %.3f" % [k.x, enge(k.x, k.y / 10.0), _plaetze[k].p, _plaetze[k].ry]), f])
	return f


## --waldneu oder --waldneu=ringe,spur: Kontrollbilder
func posen(nur: PackedStringArray) -> void:
	main.unlocked_zone = 25
	daten()["t"] = 99999.0
	for id in teile:
		if nur.is_empty() or id in nur:
			for b in teile[id].bilder():
				main.shot_posen.append(["wn_%s_%s" % [id, b[0]], func():
					main.open_overlay("")
					main.world_event = ""
					d.klima.force = "trocken"
					main.day_time = 0.45
					await b[1].call()])
