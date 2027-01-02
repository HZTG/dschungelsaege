extends "res://fernort.gd"
## Update 214, Zone 1: Tilda Tausendfuß. Sie hat 26 Füße und sucht ihre Stiefel (stiefel.gd). Jeder gefundene sitzt sofort an seinem Fuß, das
## sieht jeder im Vorbeigehen. Sind alle 25 da, kommt der letzte angehüpft, und Egon schaut heraus. Danach tanzen die beiden hier.
## Stand: main.prog.stiefel214 (stiefel.gd)

const PLATZ := AABB(Vector3(-3.4, 0, -3.4), Vector3(6.8, 3.0, 6.8))
const GLIEDER := 13
const KREIS := 2.25
const ABST := 0.56
const KOPF_W := -1.75         # Winkel, bei dem der Kopf liegt: vorn, zum Weg
const EGON := Vector3(0, 0, -0.2)
const LIED := [0, 4, 7, 0, 4, 7, -1, 5, 9, -1, 5, 9, 0, 4, 7, 0, 4, 7, 2, 5, 7, 2, 5, 11, 12, 7, 4, 0]
const LANG := 9.0
const LEER_SAGT := ["Hallo! Ich bin Tilda. Ich habe 26 Füße und heute keinen einzigen Stiefel. Frag nicht. Doch, frag!", "Barfuß kitzelt das Gras. 26-mal!", "In jeder Zone muss einer meiner Stiefel liegen. Sie hüpfen gern."]
const WARTE_SAGT := ["Meine Zehen sagen danke. Einzeln.", "Rechts, links, rechts, links, rechts ... Moment, da fehlt noch einer.", "Hat einer der Stiefel etwas von einem Fremden mit Hut erzählt?", "Er hat so schön getanzt. Und ist mir nie auf die Füße getreten. Komisch, oder?"]
const PAAR_SAGT := ["Darf ich bitten?", "Egon führt, ich habe die Füße dafür.", "Wir üben schon für den nächsten Ball!"]

var glied: Array = []         # {n, l: [Stiefel links, rechts]}
var kopf: Node3D
var kopf_g: Node3D
var egon: Node3D
var egon_k: Node3D
var phase := 0.0
var tanz := 0.0
var ende_t := -1.0
var an_fuss := -1
var nr_satz := 0
var gruss := false


func _init() -> void:
	glb = "res://models/waldorte214.glb"
	_fern("tilda", 1, 3.6, "Tilda Tausendfuß", "Lumi: Da vorne schaut jemand ganz traurig auf seine Füße. Auf alle 26.")


func fertig() -> bool:
	return fk.stiefel.ENDE in fk.stiefel.da_zonen()


func wartet() -> bool:
	return fk.stiefel.zahl() > 0 and not fk.stiefel.ENDE in fk.stiefel.da_zonen()


func aufbau() -> void:
	glied = []
	an_fuss = -1
	for i in GLIEDER:
		var n := gelenk(Vector3.ZERO)
		fern("TildaGlied", Vector3.ZERO, n)
		var l := []
		for s in 2:
			var z := i * 2 + s + 1
			var m: MeshInstance3D = fk.stiefel.stiefel(z, n, Vector3(-0.38 if s == 0 else 0.38, 0, 0))
			m.visible = false
			l.append(m)
		var sb := saeule(0.36, 0.95)
		sb.reparent(n, false)
		glied.append({"n": n, "l": l})
	kopf_g = gelenk(Vector3.ZERO)
	kopf = gelenk(Vector3(0, 0.72, 0), kopf_g)
	fern("TildaKopf", Vector3.ZERO, kopf)
	egon = gelenk(EGON)
	fk.stiefel.stiefel(26, egon, Vector3.ZERO, 1.7)
	egon_k = gelenk(Vector3(0, 0.5, 0.03), egon)
	fern("EgonKopf", Vector3.ZERO, egon_k, 1.5)
	var sb := saeule(0.3, 0.8)
	sb.reparent(egon, false)
	egon.visible = false
	_stelle(0.0)


## Alle Glieder auf den Kreis. welle = wie hoch sie hüpfen
func _stelle(welle: float) -> void:
	var w := KOPF_W + phase
	kopf_g.position = Vector3(cos(w), 0, sin(w)) * KREIS
	kopf_g.rotation.y = -w
	for i in GLIEDER:
		w = KOPF_W + phase - (0.5 + i) * ABST / KREIS
		var g: Node3D = glied[i].n
		var o: Vector3 = Vector3(cos(w), 0, sin(w)) * KREIS
		g.position = o + Vector3(0, welle * absf(sin(uhr * 6.0 - i * 0.8)) * 0.28 + 0.015 * sin(uhr * 2.0 - i * 0.7), 0)
		g.rotation.y = -w
		g.rotation.z = welle * 0.16 * sin(uhr * 6.0 - i * 0.8)
		g.visible = true


func bild(delta: float) -> void:
	var hat: Array = fk.stiefel.da_zonen()
	if hat.size() != an_fuss:
		for i in GLIEDER:
			for s in 2:
				var neu: bool = i * 2 + s + 1 in hat
				var m: MeshInstance3D = glied[i].l[s]
				if neu and not m.visible and an_fuss >= 0:
					pop(m, 0.4)
				m.visible = neu
		an_fuss = hat.size()
	var paar := fertig() and ende_t < 0.0
	tanz = maxf(0.0, tanz - delta)
	var stark := 1.0 if tanz > 0.0 else 0.35 if paar else 0.0
	phase = wrapf(phase + delta * 0.55 * stark, -PI, PI) if stark > 0.0 else lerp_angle(phase, 0.0, minf(1.0, delta * 1.5))
	_stelle(stark)
	kopf.position.y = 0.72 + stark * 0.16 * absf(sin(uhr * 6.0 + 0.8))
	# Kopf schaut zum nächsten Spieler, beim Tanzen zu Egon
	var ziel: Vector3 = EGON + Vector3(0, 0.8, 0) if stark > 0.0 or ende_t >= 0.0 else naechster(9.0)
	var dreh := Vector2.ZERO
	if ziel != Vector3.INF:
		var zu: Vector3 = kopf_g.transform.affine_inverse() * ziel
		dreh = Vector2(clampf(atan2(-zu.x, -zu.z), -1.25, 1.25), clampf(atan2(zu.y - 0.3, 2.5), -0.4, 0.4))
	kopf.rotation.y = lerp_angle(kopf.rotation.y, dreh.x, minf(1.0, delta * 4.0))
	kopf.rotation.x = lerpf(kopf.rotation.x, dreh.y, minf(1.0, delta * 4.0))
	kopf.rotation.z = 0.05 * sin(uhr * 1.4) + stark * 0.18 * sin(uhr * 6.0)
	if ziel != Vector3.INF and stark == 0.0 and not gruss and ende_t < 0.0:
		gruss = true
		_satz(0)
	elif ziel == Vector3.INF:
		gruss = false
	_egon(delta, paar, stark)


func _egon(delta: float, paar: bool, stark: float) -> void:
	if ende_t < 0.0:
		egon.visible = paar
		if not paar:
			return
		egon.position = EGON + Vector3(0, stark * 0.45 * absf(sin(uhr * 6.0)), 0)
		var zu := kopf_g.position - EGON
		egon.rotation.y = lerp_angle(egon.rotation.y, atan2(-zu.x, -zu.z), minf(1.0, delta * 5.0))
		egon_k.position.y = 0.5
		egon_k.rotation.z = 0.25 * sin(uhr * 3.0) * (0.4 + stark)
		return
	ende_t += delta
	# der letzte Stiefel kommt von hinten durch die Lücke angehüpft, erst dann schaut jemand heraus
	var t := clampf((ende_t - 3.4) / 3.2, 0.0, 1.0)
	egon.visible = ende_t > 3.4
	egon.position = Vector3(3.6, 0, 1.9).lerp(EGON, t) + Vector3(0, 0.6 * absf(sin(t * PI * 5.0)), 0)
	var blick := kopf_g.position - egon.position
	egon.rotation.y = atan2(-blick.x, -blick.z)
	egon_k.position.y = lerpf(-0.4, 0.5, smoothstep(7.4, 7.9, ende_t))
	egon_k.visible = ende_t > 7.3
	egon_k.rotation.z = 0.12 * sin(uhr * 3.0)
	if ende_t > 22.0:
		ende_t = -1.0
		_lied()


func _ueber() -> Vector3:
	return kopf_g.position + Vector3(0, 2.5, 0)


func _satz(n: int) -> void:
	var z: int = fk.stiefel.zahl()
	ton("quiek", kopf_g.position, -8.0, 1.5)
	if fertig():
		sagen(PAAR_SAGT[n % PAAR_SAGT.size()], _ueber(), 3.5)
	elif z == 0:
		sagen(LEER_SAGT[n % LEER_SAGT.size()], _ueber(), 5.0)
	elif z >= 25:
		sagen("Alle 25! Komm näher, ich bin so aufgeregt!", _ueber(), 4.0)
	else:
		sagen((tr("%d Stiefel sind wieder da!") % z if z > 1 else tr("Der erste Stiefel ist wieder da!")) + " " + tr(WARTE_SAGT[n % WARTE_SAGT.size()]), _ueber(), 5.0)


func _lied() -> void:
	tanz = LANG
	for i in LIED.size():
		spaeter(0.32 * i, func(): ton("marimba", EGON, -3.0 if i % 3 == 0 else -7.0, pow(2.0, LIED[i] / 12.0)))


# ---------------------------------------------------------------- Host

## 0 = sprechen und Buch zeigen (das Fenster öffnet jeder selbst), 1 = tanzen oder das Ende spielen
func tat(_s: int, i: int) -> void:
	if i == 0:
		nr_satz += 1
		melde("satz", [nr_satz])
	elif fertig():
		if tanz <= 0.0:
			tanz = 1.0
			melde("tanz", [])
	elif fk.stiefel.zahl() >= 25:
		var l: Array = fk.stiefel.da_zonen() + [fk.stiefel.ENDE]
		main.prog["stiefel214"] = l
		ende_rpc.rpc(l)
		main._give_alle({"bernstein": 3, "glueck": 3})
		main._send_team(0, "Tildas Geschichte ist zu Ende erzählt. Jeder bekommt 3 Bernstein und 3 Glückskarten!")


@rpc("authority", "call_local", "reliable")
func ende_rpc(l: Array) -> void:
	main.prog["stiefel214"] = l
	if drin and not headless:
		_ende()


func _ende() -> void:
	ende_t = 0.0
	sagen("25 Stiefel! Aber ich habe doch 26 Füße. Wo ist denn der letzte?", _ueber(), 3.4)
	ton("ausruf", kopf_g.position)
	for i in 5:
		spaeter(3.5 + 0.62 * i, func(): ton("klopf", egon.position, 2.0, 0.9 + 0.05 * i))
	spaeter(4.0, func(): sagen("Da kommt er ja! Ganz allein?", _ueber(), 2.8))
	spaeter(7.5, func():
		ton("boing", EGON, 0.0, 1.5)
		main.chips(wo(EGON + Vector3(0, 1.0, 0)), Color(1, 0.8, 0.25), 16)
		sagen("Ähm. Hallo, Tilda. Ich wohne jetzt hier drin.", EGON + Vector3(0, 2.4, 0), 3.2))
	spaeter(11.0, func(): sagen("Du bist der Fremde vom Ball? Aber du bist ja ein Regenwurm!", _ueber(), 3.2))
	spaeter(14.5, func(): sagen("Ja. Ich heiße Egon. Ich dachte, ohne Füße darf man nicht zum Ball.", EGON + Vector3(0, 2.4, 0), 3.4))
	spaeter(18.2, func():
		sagen("Ich habe 26. Das reicht locker für uns beide!", _ueber(), 3.6)
		ton("fanfare", EGON, -2.0)
		ton("applaus", EGON, -2.0)
		for k in 3:
			main.confetti_at(wo(Vector3(cos(k * 2.1) * 2.0, 3.0, sin(k * 2.1) * 2.0))))


func fx(was: String, d: Array) -> void:
	match was:
		"satz":
			_satz(int(d[0]))
		"tanz":
			_lied()
			sagen(PAAR_SAGT[randi() % PAAR_SAGT.size()], _ueber(), 3.0)


# ---------------------------------------------------------------- Benutzen

func target(p: Vector3) -> Array:
	if drin == null or ende_t >= 0.0 or main._flat(p).distance_to(node.position) > 6.5:
		return []
	if fk.schaut(wo(kopf_g.position + Vector3(0, 1.0, 0)), 4.6, 0.86):
		return ["tilda", 1 if fk.stiefel.zahl() >= 25 and not fertig() else 0]
	if fertig() and tanz <= 0.0 and fk.schaut(wo(EGON + Vector3(0, 0.8, 0)), 5.5, 0.9):
		return ["tilda", 1]
	return []


func prompt(t: Array) -> String:
	return "[E] Tildas Geschichte lesen" if t[1] == 0 else "[E] Zum Tanz aufspielen" if fertig() else "[E] Tilda alle Stiefel zeigen"


func use(t: Array) -> void:
	will(int(t[1]))
	if t[1] == 0:
		var hat: Array = fk.stiefel.da_zonen()
		var i := 0
		while i < 24 and i + 1 in hat:  # beim ersten Loch in der Geschichte aufschlagen
			i += 1
		fk.stiefel.lesen(25 if fertig() else i)


func probe() -> Array:
	var f := []
	var hatte = main.prog.get("stiefel214")
	var tasche: Dictionary = main.inv.duplicate(true)
	main.prog["stiefel214"] = [1, 3]
	bild(0.1)
	if not glied[0].l[0].visible or glied[0].l[1].visible or not glied[1].l[0].visible:
		f.append("tilda trägt die falschen Stiefel")
	tat(1, 1)
	if fertig():
		f.append("tilda ist mit zwei Stiefeln fertig")
	main.prog["stiefel214"] = range(1, 26)
	tat(1, 1)
	if not fertig():
		f.append("tilda: das Ende kommt nicht")
	_ende()
	var wege := 0
	for i in 230:
		uhr += 0.1
		bild(0.1)
		wege += 1 if egon.visible else 0
	if ende_t >= 0.0 or tanz <= 0.0 or wege < 100 or egon.position.distance_to(EGON) > 0.6:
		f.append("tilda: Egon kommt nicht an")
	for i in 5:
		_satz(i)
	main.inv = tasche
	main.prog.erase("stiefel214")
	if hatte != null:
		main.prog["stiefel214"] = hatte
	return f


func bilder() -> Array:
	return [["tilda", Vector3(0.6, 0.0, -6.0), Vector3(0, 0, 0), 0.45, func():
			main.prog["stiefel214"] = []
			await get_tree().create_timer(0.8).timeout, -0.1],
		["tilda_halb", Vector3(-2.6, 0.0, -5.6), Vector3(0, 0, 0), 0.45, func():
			main.prog["stiefel214"] = range(1, 15)
			melde("satz", [2])
			await get_tree().create_timer(0.8).timeout, -0.12],
		["tilda_egon", Vector3(0.4, 0.0, -5.4), Vector3(0, 0, 0), 0.45, func():
			main.prog["stiefel214"] = range(1, 26)
			await get_tree().create_timer(0.6).timeout
			_ende()
			await get_tree().create_timer(9.0).timeout, -0.12],
		["tilda_tanz", Vector3(2.2, 0.0, -5.2), Vector3(0, 0, 0), 0.45, func():
			main.prog["stiefel214"] = range(1, 26) + [99]
			ende_t = -1.0
			melde("tanz", [])
			await get_tree().create_timer(2.0).timeout, -0.12]]
