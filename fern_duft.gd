extends "res://weg219.gd"
## Runde 219, Zone 8: Madame Pfui, ein Stinktier, verkauft Parfüm am Orchideen-Hang. Jeder [E] ist ein anderer Duft, und die Schlange am Stand reagiert jedes Mal anders:
## umfallen wie Dominosteine, sich schütteln, jubeln, einschlafen. Nur vor einem laufen alle weg: Rose. Alle fünf gerochen = Duftmeister.
## Der Host entscheidet, welcher Duft kommt. Stand: prog.fern.duft {n: Düfte bis jetzt, k: Mal alle fünf}

const PLATZ := AABB(Vector3(-3.2, 0, -2.6), Vector3(6.6, 2.9, 4.6))
const ANSTELL := Vector3(-1.0, 0, -2.3)
const KUNDEN := [["kapi", 0.7, "hut_dame"], ["strauss", 0.62, "hut_sonne"], ["schnabi", 1.15, ""], ["pingu", 1.1, "hut_kappe"]]
const DUFT := ["Alter Käsefuß", "Nasser Hund", "Socke, drei Jahre gereift", "Montagmorgen", "Rose"]
const FARBE := [Color(0.85, 0.85, 0.3), Color(0.55, 0.4, 0.28), Color(0.45, 0.85, 0.4), Color(0.55, 0.6, 0.75), Color(1.0, 0.45, 0.65)]
const SPRUCH := ["\"Alter Käsefuß\"! Riecht man bis Zone 3. Sehr elegant!", "\"Nasser Hund\"! Der Hund ist nicht mit drin. Glaube ich.", "\"Socke\"! Drei Jahre im Gummistiefel gereift. Mein Bestseller!", "\"Montagmorgen\"! Ein Sprüher, und keiner steht mehr auf.", "\"Rose\"! Ganz ... Moment. ROSE?!"]
const ANTWORT := ["Mir ... wird ... so ...", "Iiih! Ich brauche ein Handtuch!", "SOCKE! Ich nehme zehn Flaschen!", "Nur noch fünf Minuten ...", "HILFE! BLUMEN! RENNT!"]
const RUFE := ["Hier stinkt es noch richtig! Nur bei Madame Pfui!", "Probieren Sie! Waschen Sie sich danach nie wieder!", "Du riechst nach Seife, Schätzchen. Das kriegen wir weg!", "Meine Mutter war ein Käse. Mein Vater auch."]

var pfui := {}
var schwanz: Node3D
var kopf: Node3D
var leib: Node3D
var kunden: Array = []
var tafel: Label3D
var plauder := 3.0


func _init() -> void:
	_auftritt("duft", 8, 3.5, "Madame Pfui", "Lumi: Hier riecht es nach Orchideen. Und nach ... oh. OH. Da vorne verkauft jemand Parfüm!")


func stellen() -> void:
	mod("du_stand", Vector3(0.4, 0, 0))
	fk.kollision(drin, [[Vector3(2.5, 1.1, 0.9), Vector3(0.4, 0.55, 0)]])
	leib = gelenk(Vector3(0.4, 0.16, 0.95))
	mod("du_leib", Vector3.ZERO, leib, 1.25)
	kopf = gelenk(Vector3(0, 1.22, 0), leib)
	mod("du_kopf", Vector3.ZERO, kopf, 1.25)
	mod("hut_dame", Vector3(0, 0.55, 0), kopf, 1.25)
	schwanz = gelenk(Vector3(0, 0.45, 0.3), leib)
	mod("du_schwanz", Vector3.ZERO, schwanz, 1.2)
	mod("du_tafel", Vector3(-2.4, 0, 0.5), null, 1.0, 0.35)
	saeule(0.8, 1.9, Vector3(-2.4, 0, 0.5))
	tafel = fk.schild(drin, "", Vector3(-2.4, 1.4, 0.5) + Vector3(0, 0, -0.1).rotated(Vector3.UP, 0.35), 32, Color(0.36, 0.12, 0.42), PI + 0.35)
	_tafel()
	kunden = []
	for i in KUNDEN.size():
		var f := tier(KUNDEN[i][0], platz(i), 0.0, KUNDEN[i][1], KUNDEN[i][2])
		f["ruhig"] = platz(i)
		kunden.append(f)


func platz(i: int) -> Vector3:
	return ANSTELL + Vector3(1.25 * i, 0, -0.12 * i)


func _tafel() -> void:
	tafel.text = tr("MADAME PFUI\nDüfte aus aller Unterwäsche\nDuftmeister: %d-mal") % x("k")


func _reden(text: String, sek := 3.6) -> void:
	sagen(text, leib.position + Vector3(0, 2.7, 0), sek)
	ton("br_frau", leib.position, 0.0, 0.85)
	pop(kopf, 0.08, 0.4)


func lauf(delta: float) -> void:
	schwanz.rotation = Vector3(-0.15 + 0.08 * sin(uhr * 2.0), 0.35 * sin(uhr * 1.6), 0)
	kopf.rotation = Vector3(0.05 * sin(uhr * 2.4), 0.35 * sin(uhr * 0.7), 0.08 * sin(uhr * 1.1))
	if akt != "sprueh":
		for i in 4:
			kunden[i].n.rotation.x = lerpf(kunden[i].n.rotation.x, 0.0, minf(1.0, delta * 5.0))
			if geh(kunden[i], kunden[i].ruhig, 3.0, delta):
				kunden[i].zu = PI + 0.5 - 0.4 * i   # alle schauen zum Stand
				kunden[i].tun = kunden[i].tun if kunden[i].tun == "redet" else ""
		plauder -= delta
		if plauder < 0.0 and naechster(12.0) != Vector3.INF:
			plauder = randf_range(9.0, 14.0)
			_reden(RUFE[randi() % RUFE.size()])
		return
	var d := int(dat[1])
	for i in 4:
		var f: Dictionary = kunden[i]
		var t := at - 1.5 - 0.35 * i
		if t < 0.0 or at > 6.6:
			if at > 6.6:
				f.tun = ""
				f.n.rotation.x = lerpf(f.n.rotation.x, 0.0, minf(1.0, delta * 5.0))
				f.n.rotation.z = 0.0
			continue
		match d:
			0:   # einer nach dem anderen kippt um
				f.n.rotation.x = -1.45 * smoothstep(0.0, 0.45, t) + 0.12 * maxf(0.0, 1.0 - absf(t - 0.6) * 5.0)
				if beim(1.5 + 0.35 * i + 0.4):
					ton("plumps", f.n.position, 2.0, 1.0 + 0.1 * i)
			1:
				f.n.rotation.z = 0.16 * sin(at * 34.0) * (1.0 - smoothstep(2.6, 3.2, t))
				if beim(1.5 + 0.35 * i + 0.1):
					ton("raschel", f.n.position, 2.0, 1.2)
					spritz(f.n.position + Vector3(0, 1.0, 0), Color(0.6, 0.8, 0.95), 14)
			2:
				f.tun = "jubel"
			3:
				f.n.rotation.z = 1.4 * smoothstep(0.3, 1.4, t)
			4:
				f.tun = "jubel"
				geh(f, pfad(9.0 - 1.4 * i) + Vector3(0, 0, 0.7 if i % 2 else -0.7), 7.5, delta)
	if beim(2.6):
		sag(kunden[1 if d != 3 else 3], ANTWORT[d], 2.6, "br_kind")
	if beim(3.2):
		ton(["ei_wehwah", "ei_wehwah", "applaus", "husten", "kicher"][d], ANSTELL, -2.0)
	if d == 4 and beim(4.0):
		_reden("Wer hat ROSE reingetan?! Ich habe einen Ruf zu verlieren!")
		_tafel()
		if x("n") % DUFT.size() == 0:
			main.confetti_at(wo(Vector3(0.4, 3.2, 0)))
			ton("fanfare", Vector3.ZERO, -3.0)
	if at > 8.0:
		akt = ""


func beginn() -> void:
	if akt != "sprueh":
		return
	var d := int(dat[1])
	_reden(SPRUCH[d], 3.2)
	var p = main._player(int(dat[0]))
	for i in 3:
		spaeter(0.25 + 0.3 * i, func():
			ton("pusten", Vector3(0.4, 1.2, 0), 2.0, 1.7)
			if p and is_instance_valid(p):
				spritz(node.global_transform.affine_inverse() * p.global_position + Vector3(0, 1.4, 0), FARBE[d], 14))
	haltung(int(dat[0]), 3.4, func(q, t):   # Arme hoch und drehen wie im Parfüm-Regen
		q.arm_l.rotation = Vector3(0.2, 0, -1.6 + 0.3 * sin(t * 8.0))
		q.arm_r.rotation = Vector3(0.2, 0, 1.6 - 0.3 * sin(t * 8.0))
		q.head.rotation.x = 0.35)


func tat(s: int, _i: int) -> void:
	if ruhe > 0.0:
		return
	var d := x("n") % DUFT.size()
	merke("n", x("n") + 1)
	if d == DUFT.size() - 1:
		merke("k", x("k") + 1)
		lohn(leute(9.0), "banane", 4, "Du bist jetzt Duftmeister! Niemand steht mehr neben dir. Dafür 4 Bananen.")
	los("sprueh", [s, d], 8.5)


func target(p: Vector3) -> Array:
	if drin == null or akt == "sprueh" or main._flat(p).distance_to(node.position) > 7.0:
		return []
	return ["duft", 0] if fk.schaut(wo(Vector3(0.4, 1.3, 0.5)), 5.0, 0.72) else []


func prompt(_t: Array) -> String:
	return tr("[E] Duft probieren: %s") % tr(DUFT[x("n") % DUFT.size()])


func use(_t: Array) -> void:
	will(0)


func probe() -> Array:
	var f := []
	for i in DUFT.size():
		ruhe = 0.0
		tat(1, 0)
		tat(1, 0)
		durch("sprueh", [1, i], 9.0)
		if akt != "":
			f.append("duft: Duft %d hört nicht auf" % i)
	if x("n") != 5 or x("k") != 1:
		f.append("duft: %s" % [main.prog.fern.get("duft")])
	durch("nichts", [], 6.0)
	for k in kunden:
		if k.n.position.distance_to(k.ruhig) > 0.3:
			f.append("duft: %s kommt nicht zurück" % k.art)
	return f


func bilder() -> Array:
	return [["duft", Vector3(-0.6, 0, -7.2), Vector3(0.5, 0.7, -0.5), 0.45, foto("sprueh", [1, 0], 1.95), 0.0],
		["duft_stand", Vector3(0.4, 0, -4.6), Vector3(0.4, 1.0, 0), 0.45, Callable(), 0.0]]
