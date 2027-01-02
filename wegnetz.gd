extends Node
## Update 222: Wegenetz übers Lager. Wer an einem Haus nicht geradeaus weiterkommt, fragt hier einmal nach dem Weg außen herum (lagerplan.geh).
## Gefüllt wird es erst beim ersten Fragen, je Bild ein Stück. Danach läuft es langsam immer wieder durch: was gebaut oder abgerissen wurde, stimmt nach
## gut zwei Minuten überall. Steht jemand vor etwas Neuem, wird die Stelle sofort nachgesehen (neu_bei).
## shortcut: eine Höhe (Knie) für das ganze Lager, bei mehreren Stockwerken ein Netz je Stockwerk.

const LP := preload("res://lagerplan.gd")
const ZELLE := 0.5
const HALB := LP.AUSSEN_R - 2.0   # halbe Seite des Netzes, Mitte = Lagerfeuer. Außerhalb dieses Kreises ist Wald: Bäume sind nur in Spielernähe fest
const DICK := 0.31           # halbe Breite eines Läufers, etwas mehr als die Fühler in lagerplan._wand
const FUELL_US := 1000       # so lange (Mikrosekunden) je Bild beim ersten Füllen
const PFLEGE := 10           # Zellen je Bild danach
const WEG_US := 900          # so lange je Bild für alle bestellten Wege zusammen. Die Suche selbst läuft nebenher (Update 224)

var main: Node
var netz := AStarGrid2D.new()
var seite := int(HALB * 2.0 / ZELLE)
var stelle := 0
var raum := PackedInt32Array()       # Zelle -> Nummer ihres Raums (0 = fest). Verschiedene Räume haben keinen Weg zueinander, das erspart lange Suchen
var neu := PackedInt32Array()        # wird gerade neu gefärbt
var offen := PackedInt32Array()
var nummer := 0
var farbe := false                   # gerade beim Färben
var laeuft := false
var fertig := false
var frage := PhysicsShapeQueryParameters3D.new()
var suchnetz := AStarGrid2D.new()    # dasselbe noch einmal: darin sucht der Nebenfaden, während netz weiter gepflegt wird
var nachtrag := []                   # Zellen, die sich während der Suche geändert haben
var nachsehen := []                  # Zellen, die gleich neu geprüft werden
var schlange := []                   # bestellte Wege, die noch hier dran sind: {a, b, stufe, weg, fertig ...}
var sucht := []                      # bestellte Wege im Nebenfaden
var faden := -1
var weg_us := 0              # längstes Bild für Wege, für laufregel_pruef.gd
var maximal_us := 0          # längstes Bild beim Füllen, für laufregel_pruef.gd


func _init() -> void:
	for g in [netz, suchnetz]:
		g.region = Rect2i(0, 0, seite, seite)
		g.cell_size = Vector2(ZELLE, ZELLE)
		g.offset = Vector2(LP.MITTE.x - HALB, LP.MITTE.z - HALB) + g.cell_size * 0.5
		g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		g.update()
	var f := BoxShape3D.new()
	f.size = Vector3(DICK * 2.0, 0.1, DICK * 2.0)
	frage.shape = f
	frage.collision_mask = 1
	set_process(false)


func _process(_delta: float) -> void:
	if main == null or not main.in_game:
		return
	var t0 := Time.get_ticks_usec()
	var n := 0
	var war := fertig
	while n < PFLEGE if fertig else Time.get_ticks_usec() - t0 < FUELL_US:
		n += 1
		if farbe:
			_faerben(4 if fertig else 20)
			continue
		_zelle(Vector2i(stelle % seite, stelle / seite))
		stelle += 1
		if stelle >= seite * seite:
			stelle = 0
			neu.clear()
			neu.resize(seite * seite)
			offen.clear()
			nummer = 0
			farbe = true
	if not war:
		maximal_us = maxi(maximal_us, Time.get_ticks_usec() - t0)
		return
	t0 = Time.get_ticks_usec()
	_wege(t0 + WEG_US)
	weg_us = maxi(weg_us, Time.get_ticks_usec() - t0)


func _zelle(z: Vector2i) -> void:
	var o := netz.get_point_position(z)
	var zu := o.distance_squared_to(Vector2(LP.MITTE.x, LP.MITTE.z)) > HALB * HALB
	if zu:
		_fest(z, true)
		return
	frage.transform.origin = Vector3(o.x, 0.6, o.y)
	for h in main.get_world_3d().direct_space_state.intersect_shape(frage, 6):
		if h.collider is StaticBody3D:
			zu = true
			break
	_fest(z, zu)


func _fest(z: Vector2i, zu: bool) -> void:
	netz.set_point_solid(z, zu)
	if faden >= 0:
		nachtrag.append([z, zu])
	else:
		suchnetz.set_point_solid(z, zu)


func _exit_tree() -> void:
	_faden_holen()


## So viele Zellen weiter ausbreiten, wie auf einmal gehen. Ist alles gefärbt, gilt die neue Einteilung
func _faerben(menge: int) -> void:
	for i in menge:
		if offen.is_empty():
			while stelle < neu.size() and (neu[stelle] != 0 or netz.is_point_solid(Vector2i(stelle % seite, stelle / seite))):
				stelle += 1
				if stelle % 200 == 0:
					return
			if stelle >= neu.size():
				raum = neu.duplicate()
				stelle = 0
				farbe = false
				fertig = true
				return
			nummer += 1
			neu[stelle] = nummer
			offen.append(stelle)
		var k := offen[-1]
		offen.resize(offen.size() - 1)
		var x := k % seite
		for m in [k - 1 if x > 0 else -1, k + 1 if x < seite - 1 else -1, k - seite, k + seite]:
			if m >= 0 and m < neu.size() and neu[m] == 0 and not netz.is_point_solid(Vector2i(m % seite, m / seite)):
				neu[m] = nummer
				offen.append(m)


func _raum(z: Vector2i) -> int:
	return raum[z.x + z.y * seite]


func zelle(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - LP.MITTE.x + HALB) / ZELLE), floori((p.z - LP.MITTE.z + HALB) / ZELLE))


## Gilt das Netz für beide Orte? Beim ersten Mal wird es bestellt
func gilt(a: Vector3, b: Vector3) -> bool:
	if maxf(a.distance_squared_to(LP.MITTE), b.distance_squared_to(LP.MITTE)) > (HALB - 2.0) * (HALB - 2.0):
		return false
	if not laeuft:
		laeuft = true
		set_process(true)
	return fertig


## Hier stimmt etwas nicht mehr: gleich neu nachsehen
func neu_bei(p: Vector3) -> void:
	var m := zelle(p)
	for x in range(-4, 5):
		for y in range(-4, 5):
			if netz.is_in_boundsv(m + Vector2i(x, y)):
				nachsehen.append(m + Vector2i(x, y))


## Einen Weg bestellen. Fertig ist er, wenn auftrag.fertig stimmt (ein paar Bilder später), dann steht er in auftrag.weg
func bestelle(a: Vector3, b: Vector3) -> Dictionary:
	var auftrag := {"a": a, "b": b, "stufe": 0, "nochmal": true, "warte": 0.0, "fertig": false, "weg": []}
	schlange.append(auftrag)
	return auftrag


## Alles Bestellte sofort fertig rechnen, nur für Prüfungen
func sofort() -> void:
	while not schlange.is_empty() or not sucht.is_empty():
		_wege(Time.get_ticks_usec() + 1000000)
		if faden >= 0:
			_faden_holen()


## Die Suche nebenher abholen
func _faden_holen() -> void:
	if faden < 0:
		return
	WorkerThreadPool.wait_for_task_completion(faden)
	faden = -1
	for n in nachtrag:
		suchnetz.set_point_solid(n[0], n[1])
	nachtrag.clear()
	schlange = sucht + schlange
	sucht = []


func _suchen() -> void:
	for w in sucht:
		w.roh = suchnetz.get_point_path(w.von, w.nach)


## Bis zur Uhrzeit bis (Mikrosekunden) an den bestellten Wegen arbeiten
func _wege(bis: int) -> void:
	if faden >= 0 and WorkerThreadPool.is_task_completed(faden):
		_faden_holen()
	while not nachsehen.is_empty():
		_zelle(nachsehen.pop_back())
		if Time.get_ticks_usec() > bis:
			return
	var bereit := []                   # warten auf die Suche
	while not schlange.is_empty() and nachsehen.is_empty() and Time.get_ticks_usec() < bis:
		var w: Dictionary = schlange[0]
		_weiter(w)
		if w.fertig:
			schlange.pop_front()
		elif w.stufe == 3:
			bereit.append(schlange.pop_front())
	if faden < 0 and not bereit.is_empty():
		for w in bereit:
			w.stufe = 4
		sucht = bereit
		faden = WorkerThreadPool.add_task(_suchen, true, "Wegesuche")
	else:
		schlange = bereit + schlange


## Nächste freie Zelle bei p, am liebsten eine, zu der von p aus nichts im Weg steht. in_raum: nur in diesem Raum. (-1, -1) = keine
func _frei_bei(p: Vector3, in_raum := 0) -> Vector2i:
	var m := zelle(p)
	if not netz.is_point_solid(m) and (in_raum == 0 or _raum(m) == in_raum):
		return m
	var notfalls := Vector2i(-1, -1)
	for r in range(1, 13):
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var z := m + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != r or not netz.is_in_boundsv(z) or netz.is_point_solid(z) or in_raum != 0 and _raum(z) != in_raum:
					continue
				if notfalls.x < 0:
					notfalls = z
				var o := netz.get_point_position(z)
				if r <= 3 and main.lplan.frei_bis(p, Vector3(o.x, 0, o.y)):
					return z
		if notfalls.x >= 0 and r >= 3:
			return notfalls
	return notfalls


## Ein Stück an einem bestellten Weg. Der letzte Punkt ist b, wenn man dort hinkommt, sonst der nächste erreichbare Ort. Leer: es gibt keinen Weg
func _weiter(w: Dictionary) -> void:
	match w.stufe:
		0:
			w.von = _frei_bei(w.a)
			w.fertig = w.von.x < 0
			w.stufe = 1
		1:
			w.nach = _frei_bei(w.b)
			w.fertig = w.nach.x < 0
			w.stufe = 2
		2:
			if _raum(w.von) != _raum(w.nach):    # das Ziel liegt in einem Haus oder hinter einem geschlossenen Zaun: bis davor
				var davor := _frei_bei(w.b, _raum(w.von))
				if davor.x >= 0:
					w.nach = davor
				else:                        # er selbst steht drinnen: der nächste Ort draußen
					w.von = _frei_bei(w.a, _raum(w.nach))
					w.fertig = w.von.x < 0
			w.stufe = 3
		4:
			var p := []
			for q in w.roh:
				p.append(Vector3(q.x, 0, q.y))
			if p.is_empty():
				w.fertig = true
				return
			if main.lplan.frei_bis(p[-1], w.b):
				p.append(main._flat(w.b))
			w.p = p
			w.gut = [p[0]]
			w.i = 0
			w.j = 1
			w.weit = 32           # erst weit, dann immer halb so weit voraus: wenige Strahlen
			w.stufe = 5
		5:
			_straff(w)


## Schnur straff ziehen: immer so weit voraus, wie man sieht. Ein Blick je Aufruf
func _straff(w: Dictionary) -> void:
	var p: Array = w.p
	if w.i >= p.size() - 1:
		w.weg = w.gut
		w.fertig = true
		return
	if w.weit > 0:
		if w.j + w.weit < p.size() and main.lplan.frei_bis(p[w.i], p[w.j + w.weit]):
			w.j += w.weit
		else:
			w.weit /= 2
		return
	if w.j == w.i + 1 and w.nochmal and not main.lplan.frei_bis(p[w.i], p[w.j]):   # Netz veraltet: hier nachsehen und einmal neu fragen
		neu_bei(p[w.i])
		neu_bei(p[w.j])
		w.nochmal = false
		w.stufe = 0
		return
	w.gut.append(p[w.j])
	w.i = w.j
	w.j = w.i + 1
	w.weit = 32
