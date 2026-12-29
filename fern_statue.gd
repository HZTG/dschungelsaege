extends "res://spaetort.gd"
## Runde 219, Zone 22: eine goldene Statue auf einem Sockel. Schaut man weg, steht sie danach anders da. Es ist Ziegenbock Gisbert, golden
## angemalt, und er ist Straßenkünstler. Fünfmal kitzeln, dann platzt er vor Lachen und die Farbe fällt ab.
## Die Haltung wechselt auf jedem Rechner für sich: nur wenn man selbst gerade nicht hinsieht.

const PLATZ := AABB(Vector3(-2.6, 0, -2.4), Vector3(5.2, 4.2, 4.4))
## Kopf, Arm links, Arm rechts, Neigung
const POSEN := [[Vector3(0.25, 0, 0), Vector3(0.0, 0, -0.9), Vector3(2.9, 0, 0.2), Vector3.ZERO], [Vector3(-0.25, 0.5, 0.3), Vector3(2.3, 0, 0.9), Vector3(0.2, 0, 0.9), Vector3(0, 0, 0.12)], [Vector3(0.1, -0.7, 0), Vector3(1.6, 0, -0.5), Vector3(1.6, 0, -0.5), Vector3(-0.15, 0.5, 0)],
	[Vector3(0.5, 0, 0.2), Vector3(2.8, 0, -0.6), Vector3(2.8, 0, 0.6), Vector3(0.12, 0, 0)], [Vector3(0, 0, 0.45), Vector3(0.3, 0, 0.7), Vector3(2.5, 0, -0.7), Vector3(0, -0.6, -0.12)], [Vector3(-0.35, 0, 0), Vector3(1.4, 0, 0.75), Vector3(1.0, 0, -0.75), Vector3(-0.1, PI, 0)]]
const HALT := ["…", "Mmpf.", "Hihi… Ich meine: Ich bin eine Statue. Statuen reden nicht. Mist.", "Nicht da! Nicht unter dem Arm! Pfffhihi!"]
const AUS := ["HAHAHA! Aufhören! Ich kann nicht mehr! Vier Stunden stand ich da!", "HIHIHIHI! Na toll! Jetzt ist die ganze Farbe ab!", "BUAHAHA! Du hast kalte Finger, weißt du das?"]
const DANACH := ["Weißt du, wie lange das Anmalen dauert? Hinten komme ich gar nicht ran!", "Gestern hat eine Taube auf mir gebrütet. Ich bin jetzt Onkel.", "Kunst ist harte Arbeit. Vor allem das Nichtblinzeln."]

var bock: Dictionary
var pose := 0
var weg_t := 0.0              # so lange schaue ich schon weg
var wach := false
var schild_: Label3D


func _init() -> void:
	_spaet("statue", 22, 3.6, "Die Statue, die heimlich zappelt", "Lumi: Eine goldene Statue! Wie echt. Moment. Stand die eben nicht andersherum?")
	bote_ = ["ziege", "br_brummig", 1.1, "Du hast nichts gesehen! Statuen laufen nicht herum! Ich war … der Wind."]
	schritte = 5
	pause = 2.4
	ende_s = 14.0
	fokus = Vector3(0, 1.8, 0)
	danke = "Gisbert schüttelt seinen Hut aus. Die Hälfte ist für dich."


func bauen_() -> void:
	wach = false
	teil("d_sockel")
	bock = tier("ziege", Vector3(0, 0.92, 0), 0.0, 1.25, "br_brummig", 1.1)
	teil("d_huetchen", Vector3(1.15, 0, -1.0), null, 1.2)
	schild_ = fk.schild(drin, "DER DENKER\n(echt Gold)", Vector3(0, 0.48, -0.71), 24, Color(0.3, 0.16, 0.05), PI)
	schild_.visibility_range_end = DINGE_S
	saeule(0.95, 2.4)
	_stehen(0)


func _stehen(i: int) -> void:
	pose = i
	var p: Array = POSEN[i]
	bock.k.rotation = p[0]
	bock.al.rotation = p[1]
	bock.ar.rotation = p[2]
	bock.n.rotation = p[3]


## Solange er arbeitet, bewegt er sich nur, wenn keiner hinsieht
func leben(w: Dictionary, delta: float) -> void:
	if wach:
		super(w, delta)
		return
	var lp = main.local_player
	if headless or lp == null or lp.cam == null:
		return
	var v: Vector3 = (wo(Vector3(0, 1.8, 0)) - lp.cam.global_position).normalized()
	if v.dot(-lp.cam.global_basis.z) < 0.35 and naechster(24.0) != Vector3.INF:
		weg_t += delta
		if weg_t > 0.5:
			weg_t = -2.0
			_stehen((pose + 1 + randi() % (POSEN.size() - 1)) % POSEN.size())
			if randf() < 0.5:
				ton("kicher", bock.p, -8.0, 0.8)
	else:
		weg_t = minf(weg_t, 0.0)


func wort(st: int) -> String:
	return ["Die Statue anstupsen", "Am Bauch kitzeln", "Unter dem Arm kitzeln", "Am Bart kitzeln", "Überall kitzeln"][st]


func schritt(st: int, _n: int, _s: int, _i: int) -> void:
	ton("quiek", bock.p, -6.0 + 2.0 * st, 0.9)
	var m: Node3D = bock.n
	var tw := m.create_tween()
	for k in 3 + 2 * st:
		tw.tween_property(m, "rotation:z", POSEN[pose][3].z + 0.02 * st * (1 if k % 2 else -1), 0.06)
	main.chips(wo(Vector3(0, 1.8, -0.3)), Color(1.0, 0.8, 0.25), 5 * st)
	rede(bock, HALT[st - 1], 1.0 + 0.4 * st)


func _farbe(gold: bool) -> void:
	var a := "ziege" if gold else "ziegew"
	bock.rumpf.mesh = MODELL.netz("t_%s_rumpf" % a)
	bock.k.get_child(0).mesh = MODELL.netz("t_%s_kopf" % a)
	bock.al.get_child(0).mesh = MODELL.netz("t_%s_arm" % a)
	bock.ar.get_child(0).mesh = MODELL.netz("t_%s_arm" % a)


func ende(n: int, _s: int, _i: int) -> void:
	wach = true
	bock.was = "lacht"
	bock.neig = Vector3.ZERO
	rede(bock, AUS[n % AUS.size()], 3.6)
	ton("kicher", bock.p, 4.0, 0.7)
	for k in 5:
		spaeter(0.25 * k, func():
			main.chips(wo(Vector3(randf_range(-0.4, 0.4), 1.4 + 0.25 * k, -0.2)), Color(1.0, 0.78, 0.2), 26)
			ton("klack", bock.p, 0.0, 1.0 + 0.1 * k))
	spaeter(0.8, func():
		_farbe(false)
		jubel_ende(Vector3(0, 2.8, 0)))
	spaeter(4.2, func():
		bock.was = "wut"
		rede(bock, DANACH[n % DANACH.size()], 4.0))
	spaeter(8.8, func():
		bock.was = "schaemt"
		rede(bock, "So. Umdrehen! Ich male mich wieder an.", 2.6)
		for k in 5:
			spaeter(0.4 + 0.5 * k, func():
				ton("ritsch", bock.p, -2.0, 1.2)
				main.chips(wo(Vector3(0, 1.3 + 0.2 * k, -0.4)), Color(1.0, 0.8, 0.25), 10)))
	spaeter(11.6, func():
		_farbe(true)
		schild_.text = tr(["DER DENKER\n(echt Gold)", "MANN MIT SCHNUPFEN\n(fast echt)", "DER WARTENDE\n(auf Kundschaft)", "TANZENDE VENUS\n(mit Bart)"][(n + 1) % 4])
		wach = false
		_stehen((n + 1) % POSEN.size()))


func plaudern() -> void:
	if naechster(5.0) != Vector3.INF:
		rede(bock, ["Psst. Kleingeld in den Hut.", "Ich bin aus Gold. Weitergehen.", "Hat jemand geschaut? Nein? Meine Nase juckt."][randi() % 3], 2.4)


func bilder() -> Array:
	return [["statue", Vector3(1.4, 0, -6.4), Vector3(0, 1.6, 0), 0.45, func():
		_stehen(3)
		await get_tree().create_timer(0.3).timeout, 0.1], ["statue_ende", Vector3(-1.5, 0, -6.0), Vector3(0, 1.6, 0), 0.45, gestellt(4, 1.6), 0.1]]
