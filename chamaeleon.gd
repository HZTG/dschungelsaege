extends "res://leute215.gd"
## Such das Chamäleon: Karl steht jeden Camp-Tag woanders, mitten im Camp, und tut so, als wäre er ein Fass, ein Busch oder ein Stein.
## Verraten tun ihn nur seine Augen (sie gehen ab und zu auf und schauen dir nach) und ein Ringelschwanz. [E] = Erwischt!
## Dann wird er bunt, freut sich, sagt etwas Beleidigtes und stellt sich wieder hin. Jeder darf ihn einmal am Tag finden.
## Host: prog.chamaeleon = {tag, x, z, r, art, wer: [heute gefunden von], n: {Name: wie oft insgesamt}}

const AB_ZONE := 1
const AB_TAG := 1
const K := "res://models/spaet204.glb"
const GR := 0.17
const SHOW := 8.0
## Verkleidung: [Datei, Netz, Größe, Augen (Höhe, wie weit vorne, Abstand), was er sagt]
const ARTEN := {
	"fass": ["campdeko", "Faesser", 1.0, Vector3(0.62, 0.98, 0.2), "Ich bin ein Fass! Fässer kann man nicht finden, die stehen einfach da!"],
	"kuebel": ["campdeko", "Kuebel", 1.1, Vector3(0.34, 0.47, 0.17), "Ein Blumentopf mit Augen, ja und? Hast du keine Hobbys?"],
	"heu": ["campdeko", "Heu", 1.0, Vector3(0.5, 0.9, 0.22), "Ich war Heu! Ich habe sogar nach Heu gerochen. Das hat Tage gedauert!"],
	"kisten": ["campdeko", "Kisten", 1.1, Vector3(0.42, 0.42, 0.2), "Auf der Kiste steht doch: Nicht schütteln. Und nicht finden!"],
	"stein": ["campdeko", "SteinA", 2.6, Vector3(0.42, 0.66, 0.2), "Drei Stunden habe ich an nichts gedacht. Wie ein echter Stein!"],
	"busch": ["leute215", "RuBusch", 1.15, Vector3(0.62, 0.5, 0.18), "Raschel. Raschel. Ach, was soll's."],
	"schild": ["natur", "Hinweisschild", 1.2, Vector3(1.12, 0.09, 0.15), "Auf mir stand: Hier ist kein Chamäleon. Deutlicher geht es nicht!"],
	"stapel": ["campdeko", "Brennholz", 0.75, Vector3(0.75, 0.52, 0.22), "Einen Holzstapel neben Holzfäller stellen. Karl, das war mutig von dir."],
}
const WIEDER := ["Dreh dich um! Ich bin schon fast wieder unsichtbar.", "Du hast mich heute schon gefunden. Gib doch mal den anderen eine Chance.", "Hier ist niemand. Nur ein sprechendes Ding.", "Pssst! Ich arbeite."]
const PREIS := ["banane", "kokos", "melone", "pilz"]

var dn: Node3D
var huelle: MeshInstance3D
var augen: Array = []
var karl: Node3D
var stoffe: Array = []
var zeigt := ""
var acc := 0.0
var zeit := -1.0
var auf_t := 2.0             # Sekunden bis die Augen auf- oder zugehen
var auf := false
var anfass_ms := {}


func st() -> Dictionary:
	var d = main.prog.get("chamaeleon", {})
	return d if d is Dictionary else {}


func offen() -> bool:
	return int(main.unlocked_zone) >= AB_ZONE and tag() >= AB_TAG


func _da() -> bool:
	return ARTEN.has(str(st().get("art", ""))) and int(st().get("tag", -1)) == tag()


func ort() -> Vector3:
	return Vector3(float(st().get("x", 0.0)), 0, float(st().get("z", 0.0)))


## Für den Tratsch der Fledermäuse: neben welchem Schild? Nichts mehr, sobald ich ihn gefunden habe
func wo() -> String:
	return "" if not _da() or fk.ich() in st().get("wer", []) else fk.tagesding.naechster(ort())


## Kein Gras durch ihn (funktionen.frei_halten)
func frei(p: Vector3) -> bool:
	return dn != null and Vector2(p.x - dn.position.x, p.z - dn.position.z).length() < 1.4


func _process(delta: float) -> void:
	if not bereit():
		return
	acc += delta
	if acc > 1.0:
		acc = 0.0
		if host() and offen() and int(st().get("tag", -1)) != tag():
			_neuer_tag()
		if not headless:
			_abgleich()
	if headless or dn == null or not dn.visible:
		return
	_leben(delta)
	rede_tick(delta)


func _neuer_tag() -> void:
	var p := Vector3.INF
	for i in 4:
		p = fk.tagesding.platz_suchen()
		if p != Vector3.INF and p.distance_to(fk.tagesding.ort()) > 9.0 and p.distance_to(ort()) > 20.0:
			break
	if p == Vector3.INF:
		acc = -20.0
		return
	var andere: Array = ARTEN.keys().filter(func(a): return a != str(st().get("art", "")))
	main.prog["chamaeleon"] = {"tag": tag(), "x": snappedf(p.x, 0.01), "z": snappedf(p.z, 0.01), "r": snappedf(fk.tagesding._zur_strasse(p), 0.01), "art": andere.pick_random(), "wer": [], "n": st().get("n", {})}
	main.sync_prog.rpc(main.prog)


func _abgleich() -> void:
	var soll := "%s %s %s" % [st().get("tag"), st().get("art"), st().get("x")] if _da() else ""
	if soll != zeigt:
		zeigt = soll
		if dn:
			dn.queue_free()
			dn = null
			w = {}
		if soll != "":
			_bauen()
	if dn:
		dn.visible = fk.nah(dn, 60.0)


func _bauen() -> void:
	var a: Array = ARTEN[st().art]
	zeit = -1.0
	wesen("Chamaeleon", 2.3)
	dn = w.n
	dn.position = ort()
	dn.rotation.y = float(st().get("r", 0.0))
	huelle = fk.teil(w.k, a[0], a[1], Vector3.ZERO, 0.0, a[2])
	var mitte := huelle.mesh.get_aabb().get_center() * float(a[2])
	huelle.position = Vector3(-mitte.x, 0, -mitte.z)
	var au: Vector3 = a[3]
	augen = []
	for s in [-1.0, 1.0]:
		var e: MeshInstance3D = fk.teil(w.k, "spaet204", "KalleAuge", Vector3(au.z * s, au.x, -au.y), 0.0, 0.17)
		leiser(e)
		augen.append(e)
	var sw: MeshInstance3D = fk.teil(w.k, "spaet204", "KalleSchwanz", Vector3.ZERO, -PI / 2.0, 0.1)
	sw.position = Vector3(0.1, -0.24, (huelle.mesh.get_aabb().size.z * float(a[2])) * 0.5 - 0.42)
	leiser(sw)
	karl = Node3D.new()
	karl.rotation.y = PI / 2.0
	karl.scale = Vector3.ONE * GR
	karl.position = Vector3(0, -1.5 * GR, 0)
	karl.visible = false
	w.k.add_child(karl)
	var hals := Node3D.new()
	hals.name = "Hals"
	hals.position = Vector3(2.75, 4.55, 0)
	karl.add_child(hals)
	stoffe = []
	for n in ["KalleKopf", "KalleVorn", "KalleHinten", "KalleSchwanz"]:
		var mi: MeshInstance3D = fk.teil(hals if n == "KalleKopf" else karl, "spaet204", n, Vector3.ZERO)
		var s: ShaderMaterial = main.zonen.blick_stoff.duplicate()
		mi.material_override = s
		stoffe.append(s)
	fk.teil(hals, "spaet204", "KalleAuge", Vector3(1.25, 0.45, -0.85))
	fk.teil(hals, "spaet204", "KalleAuge", Vector3(1.25, 0.45, 0.85), PI)
	fk.pflanzen_neu(dn.position)


func _leben(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var nah: bool = fk.nah(dn, 13.0)
	if zeit >= 0.0:
		zeit += delta
		_zeigen(t)
		return
	auf_t -= delta
	if auf_t <= 0.0:
		auf = not auf and nah
		auf_t = randf_range(0.8, 1.6) if auf else randf_range(3.0, 6.5)
		if auf and fk.nah(dn, 7.0) and randf() < 0.4:
			main.play_sfx("kicher", dn.position, -20.0, 1.9)
	var zu: Vector3 = w.k.to_local(main.local_player.global_position + Vector3(0, 1.4, 0))
	for i in 2:
		var e: MeshInstance3D = augen[i]
		e.visible = auf
		var d := zu - e.position
		e.rotation = Vector3(clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.6), clampf(atan2(-d.x, -d.z), -1.1, 1.1), 0.0)
	# er kann nicht ganz stillhalten
	w.k.scale = Vector3.ONE * (1.0 + (sin(t * 2.0) * 0.012 if nah else 0.0))


func _zeigen(t: float) -> void:
	var weg := zeit > SHOW - 1.2
	huelle.visible = zeit < 0.25 or zeit > SHOW - 0.3
	for e in augen:
		e.visible = false
	karl.visible = not huelle.visible
	karl.position.y = -1.5 * GR + absf(sin(zeit * 6.0)) * 0.28 * (1.0 - smoothstep(2.0, 3.0, zeit))
	karl.get_node("Hals").rotation = Vector3(0, sin(t * 2.0) * 0.35, sin(t * 3.1) * 0.12)
	w.k.scale = Vector3.ONE * (1.0 if not weg else 1.0 - 0.25 * sin((zeit - SHOW + 1.2) / 1.2 * PI))
	for i in stoffe.size():
		var c := Color.from_hsv(fposmod(t * 0.5 - i * 0.16, 1.0), 0.75, 1.0) if not weg else Color(0.3, 0.5, 0.2)
		stoffe[i].set_shader_parameter("ton", Vector4(c.r, c.g, c.b, 0.9))
		stoffe[i].set_shader_parameter("tag", main.zonen.blick_stoff.get_shader_parameter("tag"))
	if zeit > SHOW:
		zeit = -1.0
		karl.visible = false
		huelle.visible = true
		main.chips(dn.position + Vector3(0, 0.8, 0), Color(0.45, 0.7, 0.3), 12)
		main.play_sfx("pop", dn.position, -8.0, 0.8)


# ---------------------------------------------------------------- Finden

func target(_pos: Vector3) -> Array:
	if dn == null or not dn.visible or zeit >= 0.0 or not fk.nah(dn, 3.6):
		return []
	return ["karl"] if fk.schaut(dn.position + Vector3(0, 0.6, 0), 3.4, 0.86) else []


func prompt(_t: Array) -> String:
	return "[E] Mit dem Ding reden" if fk.ich() in st().get("wer", []) else "[E] Das hier genauer ansehen"


func use(_t: Array) -> void:
	if fk.ich() in st().get("wer", []):
		sag(tr(WIEDER.pick_random()))
		main.play_sfx("kicher", dn.position, -12.0, 1.7)
	else:
		req_finden.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func req_finden() -> void:
	var id: int = main._sender()
	var p: Node3D = main._player(id)
	if not host() or not _da() or p == null or main._flat(p.global_position).distance_to(ort()) > 5.0:
		return
	var wer: String = main._pname(id)
	var d: Dictionary = main.prog.chamaeleon
	if wer in d.wer or Time.get_ticks_msec() - int(anfass_ms.get(0, -99999)) < int(SHOW * 1000.0):
		return
	anfass_ms[0] = Time.get_ticks_msec()
	d.wer.append(wer)
	var n := int((d.n as Dictionary).get(wer, 0)) + 1
	d.n[wer] = n
	main._give(id, PREIS[n % PREIS.size()], 2)
	if n % 5 == 0:
		main._give(id, "feuerwerk", 1)
	main.sync_prog.rpc(main.prog)
	finden_fx.rpc(wer, n)
	if d.wer.size() == 1:
		main._send_team(0, tr("%s hat Karl, das Chamäleon, gefunden! Wo, wird nicht verraten.") % wer)


@rpc("authority", "call_local", "reliable")
func finden_fx(wer: String, n: int) -> void:
	if headless or dn == null:
		return
	zeit = 0.0
	main.play_sfx("boing", dn.position, -4.0, 1.2)
	main.play_sfx("funkeln", dn.position, -8.0)
	main.confetti_at(dn.position + Vector3(0, 1.6, 0))
	var zweiter: String = tr("Das war das %d. Mal, %s! Nimmst du Unterricht?") % [n, wer] if n > 1 else tr("Gut geschaut, %s. Morgen stehe ich ganz woanders!") % wer
	if n % 5 == 0:
		zweiter = tr("Schon %d Mal gefunden! Hier, eine Rakete. Bitte schieß mich nicht aus Versehen mit hoch, %s.") % [n, wer]
	sag([tr(ARTEN[str(st().art)][4]), zweiter])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var vor = main.prog.get("chamaeleon", {}).duplicate(true)
	var p: Vector3 = main._flat(main.local_player.global_position)
	for a in ARTEN:
		main.glb_mesh("res://models/%s.glb" % ARTEN[a][0], ARTEN[a][1])
	main.prog["chamaeleon"] = {"tag": tag(), "x": p.x, "z": p.z, "r": 0.0, "art": "stein", "wer": [], "n": {}}
	anfass_ms = {}
	req_finden()
	anfass_ms = {}
	req_finden()
	if int(st().n.get(main._pname(1), 0)) != 1 or wo() != "":
		f.append("chamaeleon finden %s" % [st()])
	main.prog["chamaeleon"] = vor
	anfass_ms = {}
	return f


func posen() -> void:
	for i in ARTEN.size():
		main.shot_posen.append(["chamaeleon_%s" % ARTEN.keys()[i], func():
			main.day_time = 0.45
			var p: Vector3 = fk.tagesding.platz_suchen()
			var zur: Vector3 = (main._flat(LP.MITTE) - p).normalized()
			main.prog["chamaeleon"] = {"tag": tag(), "x": p.x, "z": p.z, "r": atan2(-zur.x, -zur.z), "art": ARTEN.keys()[i], "wer": [], "n": {}}
			main._pose(p + zur * 3.0 + Vector3(0, 0.1, 0), p + Vector3(0, 0.5, 0), -0.12)
			await get_tree().create_timer(1.6).timeout
			auf = true
			auf_t = 3.0
			if i % 4 == 3:
				finden_fx("Adrian", 1)
				await get_tree().create_timer(1.4).timeout
			else:
				await get_tree().create_timer(0.4).timeout])
