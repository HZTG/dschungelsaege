extends RefCounted
## Update 214: Plätze für die kleinen Sachen im Wald (wegdinge.gd, zerhau.gd, verstecke.gd, stiefel.gd). Einmal je Zone gesucht, zwischen den
## fertigen Bäumen, frei von Wegen, Orten und Schienen, bei jedem gleich. Schlüssel ist der Ort selbst (Meter), nicht eine laufende Nummer:
## fehlt ein Platz auf einem Rechner, verschiebt das die anderen nicht.

const WF := preload("res://wegfrei.gd")
const ABSTAND := 7.0
const FELD := 4.0
const SCHRITT_US := 2500      # Update 224: ein Platz brauchte bis 30 ms, beim Betreten jeder neuen Zone ruckelte es eine Sekunde lang
const KNOCHEN := [3, 5, 6, 8, 9, 10, 12, 13, 14, 16, 17, 18]   # wie fern_skelett.gd ZONEN

var main: Node
var fk: Node
var _z := {}                  # Zone -> {was: {Vector2i: [Ort, Drehung, Radius]}}
var _arbeit := {}             # Zone -> [[was, wie viele, Radius, von, bis, Nummer]], leer = fertig
var _meiden := {}
var _nah := {}                # Zone -> [[Ort, Radius]], schon vergeben
var _wilde: Array = []        # Orte, die in einer Zone stehen
var _felder := {}             # Vector2i -> [[Ort, Radius]] für Gras und Büsche


func liste(z: int, was: String) -> Dictionary:
	if z < 1 or z > int(main.MAX_ZONE):
		return {}
	while not fertig(z):
		_schritt(z)
	return _z[z][was]


func fertig(z: int) -> bool:
	return z < 1 or z > int(main.MAX_ZONE) or _z.has(z) and _arbeit.has(z) and _arbeit[z].is_empty()


## Jedes Bild ein Platz, bis die Zone fertig ist: alles auf einmal hielte das Bild an
func weiter(z: int) -> void:
	var __a := Time.get_ticks_usec()
	_x_weiter(z)
	var __k := Time.get_ticks_usec() - __a
	if __k > 800 and "mt_log" in main: main.mt_log["  waldplatz.weiter"] = int(main.mt_log.get("  waldplatz.weiter", 0)) + __k


func _x_weiter(z: int) -> void:
	if not fertig(z):
		_schritt(z, Time.get_ticks_usec() + SCHRITT_US)


func platz(k: Vector2i, was: String) -> Array:
	return liste(main.zone_at(Vector3(k.x, 0, k.y)), was).get(k, [])


## Steht dort inzwischen etwas Größeres (Orte aus fk_platz, Schienen)? Dann bleibt der Platz leer
func belegt(p: Vector3, r: float) -> bool:
	if main.draussen.bahn.frei_halten(p, r):
		return true
	if _wilde.is_empty():
		_wilde = fk.module.filter(func(m): return m.get("wild") and "node" in m and "radius" in m)
	for m in _wilde:
		var n = m.node
		if n and n.visible and n.position.distance_to(p) < float(m.radius) + r + 1.5:
			return true
	return false


## Kein Gras und kein Busch durch die Sachen (funktionen.frei_halten). Fragt nur schon gesuchte Zonen, damit das Pflanzen nicht wartet
func frei(p: Vector3) -> bool:
	for f in _felder.get(Vector2i(floori(p.x / FELD), floori(p.z / FELD)), []):
		if Vector2(p.x - f[0].x, p.z - f[0].z).length() < float(f[1]) + 0.35:
			return true
	return false


## ende: bis zu dieser Uhrzeit (Mikrosekunden) suchen und im nächsten Bild weitermachen, 0 = am Stück
func _schritt(z: int, ende := 0) -> void:
	if not _z.has(z):
		_z[z] = {"stiefel": {}, "versteck": {}, "schwer": {}, "ding": {}, "zerhau": {}, "knochen": {}}
		_meiden[z] = _meiden_in(z)
		var a := []
		# [was, wie viele, Radius, wie weit neben dem Weg von, bis]
		for w in [["stiefel", 1, 0.6, 2.8, 9.0], ["zerhau", main.TRAILS, 1.2, 3.0, 5.0], ["versteck", 3, 0.9, 3.4, 7.0], ["schwer", 2, 0.9, 13.0, 24.0], ["ding", main.TRAILS * (2 if z > 6 else 1), 0.8, 2.6, 3.8],
				["knochen", 1 if z in KNOCHEN else 0, 0.9, 3.0, 9.0]]:  # Runde 216, zuletzt: die alten Plätze bleiben
			for n in int(w[1]):
				a.append(w + [n])
		_arbeit[z] = a
		return
	var w: Array = _arbeit[z].pop_front()
	var n := int(w[5])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s%d" % [w[0], z])
	var start := rng.randi() % int(main.TRAILS)
	rng.seed = hash("%s%d,%d" % [w[0], z, n])
	if w.size() > 6:  # angefangen: gleicher Zufall, also auch derselbe Platz
		rng.state = w[7]
	for v in range(int(w[6]) if w.size() > 6 else 0, 220):
		if ende > 0 and Time.get_ticks_usec() > ende:
			_arbeit[z].push_front(w.slice(0, 6) + [v, rng.state])
			return
		if v == 150:  # eng: lieber etwas Kleines als nichts
			w[2] = 0.65
		var k: int = (start + n + (v / 30)) % int(main.TRAILS)
		var u: float = rng.randf_range(0.1, 0.9) if int(w[1]) <= main.TRAILS or v > 60 else rng.randf_range(0.1, 0.48) + 0.42 * float(n / int(main.TRAILS))
		var p := WF.auf_pfad(main, k, lerpf(main.ZR[z - 1], main.ZR[z], u))
		if main._dist_c(p) < main.ZR[0] + 14.0:
			continue
		var quer: Vector3 = WF.quer(main, p)[1] * (1.0 if rng.randf() < 0.5 else -1.0)
		p += quer * (rng.randf_range(w[3], w[4]) + (1.5 if v > 90 else 0.0))
		p = Vector3(snappedf(p.x, 0.01), 0, snappedf(p.z, 0.01))
		if not _frei(p, w[2], z) or w[0] == "schwer" and main._on_trail(p, 9.0):
			continue
		_nah.get_or_add(z, []).append([p, w[2]])
		_z[z][w[0]][Vector2i(roundi(p.x), roundi(p.z))] = [p, atan2(quer.x, quer.z), w[2]]
		for x in range(floori((p.x - w[2] - 0.4) / FELD), floori((p.x + w[2] + 0.4) / FELD) + 1):
			for y in range(floori((p.z - w[2] - 0.4) / FELD), floori((p.z + w[2] + 0.4) / FELD) + 1):
				_felder.get_or_add(Vector2i(x, y), []).append([p, w[2]])
		return


func _meiden_in(z: int) -> Array:
	var meiden: Array = main.draussen.spaet._meiden(z)
	var o: Dictionary = fk.zonenleute.ort(z)
	for q in [o.p, o.z, fk.musikanten.pos(z)] + o.d:
		if q != Vector3.INF:
			meiden.append([main._flat(q), 3.0])
	for y in [z, z + 1]:
		if main.draussen.wald.tor.ART.has(y):
			for t in main.TRAILS:
				meiden.append([main.draussen.wald.tor.ort(y, t).origin, 11.0])
	return meiden


func _frei(p: Vector3, r: float, z: int) -> bool:
	for m in _nah.get(z, []):
		if p.distance_to(m[0]) < ABSTAND + r:
			return false
	for m in _meiden[z]:
		if m[0] != Vector3.INF and p.distance_to(main._flat(m[0])) < float(m[1]) + r + 0.5:
			return false
	if main._blocked(p, z) or main._dist_c(p) < main.ZR[0] + 16.0 or main._on_trail(p, r + 1.5):
		return false
	# zone_at an den Rändern: der Schlüssel (gerundet) muss in derselben Zone liegen
	if main.zone_at(Vector3(roundi(p.x), 0, roundi(p.z))) != z or main.zone_at(p) != z or not _baum_frei(p, r):
		return false
	for b in fk.zonenleute._bauten:
		if p.distance_to(main._flat(b[0])) < float(b[1]) + r + 1.0:
			return false
	return not main.draussen.spaet.frei_halten(p, r) and not main.draussen.frei_halten(p) and main.zonen._frei_hash(p, r) \
		and preload("res://mega_masse.gd").streifen_ab(p, main.mega_pos()) > r + 15.0 and p.distance_to(main._flat(main.finale.lantern_pos(z))) > r + 2.5


## Kein Stamm und kein Stumpf im Platz, samt Wurzeln. Gefällte zählen mit, sie wachsen nach
func _baum_frei(p: Vector3, r: float) -> bool:
	var q := Vector2(p.x, p.z)
	var weit: float = r + 0.3 + main.BAUM_R_MAX * 1.25
	for x in range(floori((p.x - weit) / main.CHUNK), floori((p.x + weit) / main.CHUNK) + 1):
		for y in range(floori((p.z - weit) / main.CHUNK), floori((p.z + weit) / main.CHUNK) + 1):
			for i in main.chunk_trees.get(Vector2i(x, y), PackedInt32Array()):
				var ab: float = main.t_pos[i].distance_to(q)
				if ab < weit and ab < r + 0.3 + main._base_r(main.t_zone[i]) * main.SIZE_R[main.t_size[i]] * 1.25:
					return false
	return true


func selbsttest() -> Array:
	var f := []
	var ms := 0
	var lang := 0
	var zahl := {}
	for z in range(1, int(main.MAX_ZONE) + 1):
		var t := Time.get_ticks_msec()
		weiter(z)
		ms = maxi(ms, Time.get_ticks_msec() - t)
		while not fertig(z):
			t = Time.get_ticks_msec()
			weiter(z)
			lang = maxi(lang, Time.get_ticks_msec() - t)
		var alle := []
		for was in _z[z]:
			zahl[was] = int(zahl.get(was, 0)) + _z[z][was].size()
			for k in _z[z][was]:
				var o: Array = _z[z][was][k]
				if platz(k, was) != o:
					f.append("waldplatz %s %s in Zone %d nicht über den Schlüssel zu finden" % [was, k, z])
				if main._on_trail(o[0], o[2] + 1.0):
					f.append("waldplatz %s auf dem Weg %s" % [was, o[0]])
				alle.append(o)
		if _z[z].stiefel.size() != 1 or _z[z].versteck.size() < (2 if z > 2 else 1) or _z[z].schwer.size() < 1 or _z[z].ding.size() < 2 or _z[z].zerhau.size() < 1:
			f.append("waldplatz Zone %d zu wenig: %s" % [z, _z[z].keys().map(func(w): return "%s %d" % [w, _z[z][w].size()])])
	print("WALDPLATZ %s, Anfang %d ms, längster Schritt %d ms, Fehler: %s" % [zahl, ms, lang, f])
	return f
