extends "res://fern216.gd"
## Update 216, Zone 1: die Maulwurf-Post. Am Kasten bestellt man ein Paket. Dann rumpelt es unter der Erde, und der Maulwurf kommt heraus: am falschen
## Hügel, mit dem falschen Paket. Man muss hinlaufen und winken, bevor er wieder verschwindet. Beim dritten Mal stimmt es. Fast.
## Stand: prog.fern.maulwurf {n: Pakete}

const PLATZ := AABB(Vector3(-4.6, 0, -3.6), Vector3(9.2, 1.6, 7.4))
const KASTEN := Vector3(0, 0, -2.6)
const LOECHER := [Vector3(-3.4, 0, -1.2), Vector3(3.4, 0, -1.4), Vector3(-2.6, 0, 2.3), Vector3(2.8, 0, 2.2), Vector3(0, 0, 0.6)]
const WARTET := 9.0
const FALSCH := ["Paket für Frau Fuchs! Nicht Fuchs? Na so was.", "Einmal Regenwürmer, extra lang! Ach, das ist mein Mittagessen.", "Bin ich hier am Nordpol? Nein? Dann links abbiegen.",
	"Einschreiben für den Mond! Zu hoch. Viel zu hoch.", "Ein Paket Dunkelheit für ... oh. Ist schon ausgelaufen.", "Achtung, zerbrechlich! War zerbrechlich. Jetzt ist es ein Puzzle."]
const RICHTIG := ["Paket für DICH! Ich habe nur drei Tage gebraucht. Also zwei Minuten.", "Hier bitte! Ich bin gar nicht falsch abgebogen. Nur sechsmal.", "Unterschreib mit der Nase. So mache ich das auch.", "Dein Paket! Ich habe nur ein bisschen hineingebissen."]
const SAUER := ["Niemand da? Dann eben nicht!", "Ich habe geklingelt! Unter der Erde!", "Kein Empfänger. Wieder drei Meter umsonst gegraben."]

var huegel: Array = []
var maus: Node3D
var paket: Node3D
var phase := 0                # Host und Bild: 0 Ruhe, 1 gräbt, 2 draußen
var loch := 4
var von := 4
var t := 0.0
var mal := 0
var hebt := 0.0


func _init() -> void:
	_neu("maulwurf", 1, 5.0, "Maulwurf-Post", "Lumi: Da vorne wackelt die Erde. Ein Postkasten steht daneben. Wer bringt denn hier Post?", "maul")


func aufbau() -> void:
	fern("Postkasten", KASTEN)
	saeule(0.45, 1.3, KASTEN)
	huegel = LOECHER.map(func(p): return fern("Huegel", p, null, 0.95))
	maus = gelenk(LOECHER[4] + Vector3(0, -1.3, 0))
	fern("Maulwurf", Vector3.ZERO, maus)
	fern("PostMuetze", Vector3(0, 0.93, -0.1), maus)
	paket = aus(GW, "Kiste", Vector3(0, 0.25, -0.75), maus, 0.5)
	phase = 0


func host(delta: float) -> void:
	if phase == 0:
		return
	t += delta
	if phase == 1 and t > 3.2:
		phase = 2
		t = 0.0
		melde("raus", [loch, mal, randi() % 6])
	elif phase == 2 and t > WARTET:
		phase = 0
		melde("weg", [randi() % SAUER.size()])


func _graben() -> void:
	von = loch
	while loch == von:
		loch = randi() % LOECHER.size()
	phase = 1
	t = 0.0
	melde("graben", [von, loch])


func tat(s: int, i: int) -> void:
	if i == 0 and phase == 0 and bei(s, KASTEN, 4.0):
		mal = 0
		_graben()
	elif i == 1 and phase == 2 and t > 0.6 and bei(s, LOECHER[loch], 3.6):
		if mal < 2:
			mal += 1
			melde("falsch", [randi() % FALSCH.size()])
			phase = 3
			t = -100.0
			get_tree().create_timer(2.6).timeout.connect(func():
				if phase == 3:
					_graben())
		else:
			phase = 0
			merke("n", x("n") + 1)
			melde("da", [randi() % RICHTIG.size(), x("n")])
			lohn(leute(9.0), ["melone", "kokos", "honig", "karte", "ente"][x("n") % 5], 1, "Im Paket war etwas für dich. Zum größten Teil heil.")


func bild(delta: float) -> void:
	hebt = move_toward(hebt, 1.0 if phase >= 2 else 0.0, delta * 3.5)
	maus.position.y = -1.3 + 1.42 * ease(hebt, 0.4)
	maus.rotation.y = lerp_angle(maus.rotation.y, _zu_mir(), minf(1.0, delta * 5.0))
	maus.rotation.z = 0.07 * sin(uhr * 7.0) * hebt
	paket.position.y = 0.3 + 0.12 * absf(sin(uhr * 6.0))
	maus.visible = hebt > 0.02
	if phase == 1:            # der Buckel läuft unter der Erde von Hügel zu Hügel
		if not multiplayer.is_server():
			t += delta
		for i in huegel.size():
			var nah_ := maxf(0.0, 1.0 - absf(fposmod(t * 2.2, 5.0) - i) * 1.2) if i != loch else clampf(t - 2.0, 0.0, 1.0)
			huegel[i].scale = Vector3.ONE * 0.95 * (1.0 + 0.22 * nah_ * absf(sin(uhr * 24.0)))
		if fposmod(uhr, 0.4) < delta:
			ton("erde", LOECHER[int(fposmod(t * 2.2, 5.0))], -5.0, 0.8)
			spritz(LOECHER[int(fposmod(t * 2.2, 5.0))] + Vector3(0, 0.4, 0), Color(0.36, 0.25, 0.16), 4)


func _zu_mir() -> float:
	var h := naechster(20.0)
	if h == Vector3.INF:
		return 0.0
	h -= maus.position
	return atan2(-h.x, -h.z)


func fx(was: String, d: Array) -> void:
	match was:
		"graben":
			loch = int(d[1])
			phase = 1
			if not multiplayer.is_server():
				t = 0.0
			ton("rumpel", Vector3.ZERO, -4.0, 1.3)
			ton("klingel", KASTEN, -6.0, 1.4)
		"raus":
			phase = 2
			loch = int(d[0])
			maus.position = LOECHER[loch] + Vector3(0, -1.3, 0)
			for h in huegel:
				h.scale = Vector3.ONE * 0.95
			pop(huegel[loch], 0.35)
			ton("plumps", LOECHER[loch], 2.0, 1.4)
			ton("quiek", LOECHER[loch], 0.0, 0.8)
			spritz(LOECHER[loch] + Vector3(0, 0.8, 0), Color(0.36, 0.25, 0.16), 22)
			sagen("POST! Hier! Schnell, ich sehe nichts!", LOECHER[loch] + Vector3(0, 2.0, 0), 4.0)
		"falsch":
			phase = 3
			sagen(FALSCH[int(d[0]) % FALSCH.size()], LOECHER[loch] + Vector3(0, 2.0, 0), 2.8)
			ton("kicher", LOECHER[loch], -2.0, 0.8)
			spaeter(2.4, func(): phase = 1)
		"da":
			sagen(RICHTIG[int(d[0]) % RICHTIG.size()], LOECHER[loch] + Vector3(0, 2.0, 0), 4.0)
			phase = 3
			ton("fanfare", LOECHER[loch], -4.0, 1.2)
			main.confetti_at(wo(LOECHER[loch] + Vector3(0, 1.6, 0)))
			spaeter(4.0, func():
				if phase == 3:
					phase = 0)
		"weg":
			phase = 0
			sagen(SAUER[int(d[0]) % SAUER.size()], LOECHER[loch] + Vector3(0, 1.8, 0), 2.6)
			ton("plumps", LOECHER[loch], -2.0, 0.9)


func target(p: Vector3) -> Array:
	if drin == null or main._flat(p).distance_to(node.position) > 8.0:
		return []
	if phase == 2 and fk.schaut(wo(LOECHER[loch] + Vector3(0, 0.7, 0)), 3.4, 0.7):
		return ["maul", 1]
	return ["maul", 0] if phase == 0 and fk.schaut(wo(KASTEN + Vector3(0, 1.0, 0)), 3.4, 0.78) else []


func prompt(t_: Array) -> String:
	return "[E] Ein Paket bestellen" if t_[1] == 0 else "[E] Hier bin ich!"


func use(t_: Array) -> void:
	will(int(t_[1]))


func probe() -> Array:
	var f := []
	main.local_player.global_position = wo(KASTEN + Vector3(0, 0.2, -1.0))
	tat(1, 0)
	for k in 3:
		host(3.3)
		if phase != 2:
			f.append("maulwurf: kommt nicht heraus (%d)" % k)
			return f
		main.local_player.global_position = wo(LOECHER[loch] + Vector3(0, 0.2, 1.0))
		host(0.7)
		tat(1, 1)
		bild(0.1)
		if k < 2:
			_graben()
	if x("n") != 1:
		f.append("maulwurf: das dritte Paket kommt nicht an")
	phase = 0
	return f


func bilder() -> Array:
	return [["maulwurf", Vector3(1.4, 0, -7.0), Vector3(0, 0, 0), 0.45, func():
		phase = 2
		t = 0.0
		loch = 4
		fx("raus", [4, 0, 0])
		await get_tree().create_timer(1.0).timeout, -0.05]]
