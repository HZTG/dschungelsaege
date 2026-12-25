extends RefCounted
## Update 172 Werkzeug (--bahnsuche): sucht die Trasse der Waldbahn und schreibt sie als Schritte für bahn_trasse.gd.
## Nur nötig, wenn neue feste Orte auf der Strecke stehen (der Selbsttest meldet das). Im Spiel läuft hier nichts.

const T := preload("res://bahn_trasse.gd")
const PLATZ := 2.2          # so viel Luft links und rechts der Schienenmitte

var main: Node
var d: Node
var huegel := FastNoiseLite.new()
var hart := {}              # Feld 8 m -> [[Mitte, Radius]]


func _kreis(p: Vector3, r: float) -> void:
	var n := ceili((r + PLATZ) / 8.0)
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			var k := Vector2i(floori(p.x / 8.0) + x, floori(p.z / 8.0) + z)
			if not hart.has(k):
				hart[k] = []
			hart[k].append([Vector2(p.x, p.z), r + PLATZ])


func sammeln() -> void:
	for z in range(1, main.MAX_ZONE + 1):
		for m in d.spaet._meiden(z) if z >= 3 else []:
			_kreis(m[0], m[1])
		if z == 2:
			for p in main._truck_spots(z):
				_kreis(p, 9.0)
			_kreis(main.lichtung_pos(z), 11.0)
	for k in main.TRAILS:
		_kreis(d.ww._camp_post(k), 3.0)
	_kreis(d.karawane.platz().pos, 14.0)
	d.spaet.eigen_frei_halten(Vector3.ZERO)
	for f in d.spaet._felder.values() + [d.ecken.kreise()]:
		for c in f:
			_kreis(c[0], float(c[1]))


func besetzt(p: Vector3) -> bool:
	if main._eucl_c(p) < 80.0 or p.z < -140.0 or main.im_meer(p):
		return true
	for c in hart.get(Vector2i(floori(p.x / 8.0), floori(p.z / 8.0)), []):
		if Vector2(p.x, p.z).distance_squared_to(c[0]) < c[1] * c[1]:
			return true
	return main.funktionen.frei_halten(p) or main.funktionen.zonenleute.frei_halten(p)


func frei(punkte: Array, grenze: float) -> bool:
	for p in punkte:
		if besetzt(p) or main._dist_c(p) > grenze:
			return false
	return true


## Bahnhof (6 gerade Schritte ab Lage x), dahinter die Kehrschleife. zurueck: Schleife hinter dem Anfang (Camp)
func bahnhof_ok(x: Transform3D, grenze: float, zurueck: bool) -> bool:
	var pk := []
	for i in 9:
		for q in [-3.4, 0.0, 3.4]:  # Platz für den Bahnsteig
			pk.append(x * Vector3(q, 0, -3.0 * i))
	if pk.any(func(p): return main._on_trail(p, 2.6)):
		return false
	var ende := x * Transform3D(Basis(), Vector3(0, 0, -T.HALT)) if not zurueck else x * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	for i in 30:
		pk.append((ende * T.schleife(i / 29.0 * T.SCHLEIFE)).origin)
	return frei(pk, grenze)


func suche() -> void:
	huegel.seed = 172
	huegel.frequency = 0.012
	sammeln()
	var start := []
	var ziel5: Vector3 = d.posten.spot(5).pos
	for w in 120:
		for r in [84.0, 90.0, 96.0, 104.0, 112.0]:
			var p: Vector3 = main.CENTER + Vector3(cos(w * TAU / 120.0), 0, sin(w * TAU / 120.0)) * r
			if besetzt(p) or absf(wrapf(w * TAU / 120.0 - atan2(ziel5.z - main.CENTER.z, ziel5.x - main.CENTER.x), -PI, PI)) > 1.3:
				continue
			for h in 16:
				var x := Transform3D(Basis(Vector3.UP, h * TAU / 16.0), main._flat(p))
				if bahnhof_ok(x, main.ZR[4], true):
					start.append([x * Transform3D(Basis(), Vector3(0, 0, -T.HALT)), h, (r - 84.0) * 1.0, x])
	print("BAHN Anfänge ", start.size())
	for i in T.LAGER.size():
		var e := _weg(start, d.posten.spot(T.LAGER[i]).pos, main.ZR[T.LAGER[i]] - 5.0)
		if e.is_empty():
			print("BAHN kein Weg nach ", T.LAGER[i])
			return
		if i == 0:
			var o: Vector3 = e.start.origin
			print("BAHN START := [%.2f, %.2f, %d]" % [o.x, o.z, e.h])
		print("BAHN \"%s\",  # Zone %d, %d m, %d m vom Lager" % [e.s, T.LAGER[i], e.s.length() * T.SCHRITT, e.fern])
		var x: Transform3D = e.x * Transform3D(Basis(), Vector3(0, 0, -T.HALT))
		start = [[x, e.hh, 0.0, x]]
	print("BAHN fertig")


## Suche über Lage und Richtung (16): Schritte geradeaus, links, rechts
func _weg(start: Array, ziel: Vector3, grenze: float) -> Dictionary:
	var besuch := {}
	var kn := []        # [Lage, Richtung, Kosten, Eltern, Schritt, Anfang]
	var eimer := {}     # Kosten in m -> [Knoten]
	var schluessel := func(x: Transform3D, h: int): return Vector3i(roundi(x.origin.x / 2.0), roundi(x.origin.z / 2.0), h)
	var dazu := func(k: Array):
		var f := int(k[2] + main._flat(k[0].origin).distance_to(ziel) * 1.25)
		kn.append(k)
		if not eimer.has(f):
			eimer[f] = []
		eimer[f].append(kn.size() - 1)
	for s in start:
		dazu.call([s[0], s[1], s[2], -1, "", s])
	var f := 0
	while f < 6000:
		if not eimer.has(f) or eimer[f].is_empty():
			f += 1
			continue
		var i: int = eimer[f].pop_back()
		var k: Array = kn[i]
		var key: Vector3i = schluessel.call(k[0], k[1])
		if besuch.has(key):
			continue
		besuch[key] = true
		if besuch.size() % 100000 == 0:
			print("BAHN ... ", besuch.size(), " ", f)
		if main._flat(k[0] * Vector3(0, 0, -12)).distance_to(ziel) < 34.0 and bahnhof_ok(k[0], grenze, false):
			var s := ""
			var j := i
			while j >= 0:
				s = str(kn[j][4]) + s
				j = kn[j][3]
			return {"s": s, "x": k[0], "hh": k[1], "h": k[5][1], "start": k[5][3], "fern": int(main._flat(k[0] * Vector3(0, 0, -12)).distance_to(ziel))}
		for t in ["G", "L", "R"]:
			var x: Transform3D = k[0] * T.schritt(t, 1.0)
			var h: int = posmod(k[1] + (1 if t == "L" else (-1 if t == "R" else 0)), 16)
			if besuch.has(schluessel.call(x, h)) or not frei([k[0] * T.schritt(t, 0.5).origin, x.origin], grenze):
				continue
			var ko: float = k[2] + T.SCHRITT
			if t != "G":
				ko += 0.8
			if k[4] != "" and k[4] != t:
				ko += 1.0 + (3.0 if t != "G" and k[4] != "G" else 0.0)
			if main._on_trail(x.origin, 3.5):
				ko += 9.0
			ko += 7.0 * maxf(0.0, huegel.get_noise_2d(x.origin.x, x.origin.z))  # leichte Bögen statt ewig geradeaus
			if main._meadow(x.origin):
				ko -= 0.6
			dazu.call([x, h, ko, i, t, k[5]])
	return {}
