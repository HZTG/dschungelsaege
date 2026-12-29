extends "res://weg219.gd"
## Runde 219, Zone 10: das Sumpf-Freibad. Vom Brett macht man Arschbomben, alle dürfen gleichzeitig springen: je mehr, desto höher die Welle und desto höher fliegt Kapi
## in seinem Schwimmring. Bademeister Pingu verbietet alles. Nach der dritten Welle rutscht er selbst hinein und will nicht mehr heraus.
## Der Host sammelt alle Sprünge einer Sekunde zu einer Welle. Stand: prog.fern.freibad {n: Wellen, k: höchste Welle in cm}

const PLATZ := AABB(Vector3(-4.0, 0, -2.8), Vector3(8.0, 3.2, 5.6))
const TURM := Vector3(-3.3, 0, 0.3)
const BRETT := Vector3(-1.75, 1.95, 0.3)
const MITTE := Vector3(0.3, 0.2, 0.3)
const STUHL := Vector3(3.55, 0, 0.9)
const SOFORT := 1.0            # so lange sammelt der Host
const VERBOT := ["Kein Rennen! Kein Springen! Kein Nasswerden!", "Baden verboten! Das hier ist ein Freibad!", "Wer pfeift, bin ICH! Tüüüt!", "Nach dem Essen vier Jahre warten!", "Seepferdchen dabei? Nein? Frösche zählen nicht!"]
const NACH := ["SO NICHT! %d Zentimeter! Das ist zu nass!", "%d Zentimeter! Ich habe alles aufgeschrieben! Der Zettel ist jetzt weg!", "Wer war das?! %d Zentimeter Welle, und meine Füße sind sauber!"]

var pingu: Dictionary
var kapi: Dictionary
var ring: Node3D
var wasser: Node3D
var tafel: Label3D
var h_wer := {}
var h_t := 0.0
var spring := -1.0             # der eigene Sprung
var plauder := 3.0


func _init() -> void:
	_auftritt("freibad", 10, 4.1, "Sumpf-Freibad", "Lumi: Hörst du die Trillerpfeife? Ein Freibad im Sumpf! Und ein Bademeister, der alles verbietet.")


func stellen() -> void:
	var m := Vector3(0.3, 0, 0.3)
	mod("fr_becken", m)
	wasser = mod("fr_wasser", m + Vector3(0, 0.2, 0))
	mod("fr_turm", TURM)
	saeule(0.55, 1.6, TURM)
	mod("fr_stuhl", STUHL, null, 0.9, 0.9)
	saeule(0.6, 1.8, STUHL)
	mod("fr_tafel", Vector3(-1.6, 0, 3.4))
	saeule(0.9, 2.0, Vector3(-1.6, 0, 3.4))
	tafel = fk.schild(drin, "", Vector3(-1.6, 1.5, 3.3), 32, Color(0.1, 0.25, 0.45))
	_tafel()
	pingu = tier("pingu", STUHL + Vector3(0, 1.6, 0), 0.9, 1.15, "hut_kappe")
	kapi = tier("kapi", MITTE, 0.6, 0.75, "hut_sonne")
	kapi["starr"] = true
	ring = mod("fr_ring", MITTE, null, 1.9)


func _tafel() -> void:
	tafel.text = tr("SUMPF-FREIBAD\nHöchste Welle: %d cm\nVerboten: alles") % x("k")


func lauf(delta: float) -> void:
	var u := at - 0.1
	var hoch := 0.0
	if akt == "welle":
		hoch = float(dat[0]) / 100.0
		_welle(u, hoch, delta)
	wasser.position.y = 0.2 + 0.02 * sin(uhr * 2.0) + (0.12 * sin(u * 14.0) * maxf(0.0, 1.0 - u * 0.5) if akt == "welle" else 0.0)
	var flug := maxf(0.0, sin(clampf(u / 1.5, 0.0, 1.0) * PI)) * minf(hoch, 3.4) if akt == "welle" else 0.0
	kapi.n.position = Vector3(0.7, wasser.position.y - 0.12 + flug, 0.75) + Vector3(0.12 * sin(uhr * 0.7), 0, 0.1 * cos(uhr * 0.9))
	kapi.n.rotation = Vector3(0.05 * sin(uhr * 1.9), uhr * 0.15 + (u * 6.0 if flug > 0.0 else 0.0), 0.06 * sin(uhr * 1.5))
	ring.position = kapi.n.position + Vector3(0, 0.42, 0)
	ring.rotation = kapi.n.rotation
	if akt != "welle":
		pingu.n.position = pingu.n.position.lerp(STUHL + Vector3(0, 1.6, 0), minf(1.0, delta * 6.0))
		pingu.n.rotation.x = 0.0
		var nah := naechster(14.0)
		if nah != Vector3.INF:
			guck(pingu, nah)
		plauder -= delta
		if plauder < 0.0 and nah != Vector3.INF:
			plauder = randf_range(8.0, 13.0)
			ton("trillerpfeife", STUHL + Vector3(0, 2.5, 0), -4.0)
			sag(pingu, VERBOT[randi() % VERBOT.size()], 3.2, "br_hektisch", 1.2)
	if spring >= 0.0:
		_sprung(delta)


func _sprung(delta: float) -> void:
	var vor := spring
	spring += delta
	var lp = main.local_player
	if vor < 0.25 and spring >= 0.25:
		lp.velocity.y = 6.5
		main.play_sfx("boing", null, -3.0, 1.2)
	if spring > 0.25:
		var hin: Vector3 = node.global_transform * MITTE - lp.global_position
		hin.y = 0.0
		lp.push = hin * 2.4
	if spring > 0.7 and lp.is_on_floor() or spring > 1.9:
		spring = -1.0
		lp.push = Vector3.ZERO
		will(1)


func _welle(u: float, hoch: float, delta: float) -> void:
	var n := int(dat[1])
	if beim(0.0):
		ton("platsch", MITTE, 4.0, 1.1 - 0.12 * n)
		ton("spritz", MITTE, 4.0)
		for i in 3 + n:
			spritz(MITTE + Vector3(cos(i * 2.2), 0.3 + 0.3 * i, sin(i * 2.2)), Color(0.55, 0.85, 0.9), 26)
		if main._flat(main.local_player.global_position).distance_to(node.position) < 9.0:
			main.local_player.shake(0.15 + 0.1 * n)
	if beim(1.6):
		ton("plumps", MITTE, 2.0)
		spritz(MITTE + Vector3(0.4, 0.4, 0.4), Color(0.55, 0.85, 0.9), 18)
		sag(kapi, ["Noch mal.", "Höher.", "Ich war gerade am Einschlafen. Noch mal."][int(dat[0]) % 3], 2.2, "br_verschlafen")
		_tafel()
	if not dat[2]:
		if beim(2.6):
			ton("trillerpfeife", STUHL + Vector3(0, 2.5, 0), -2.0)
			sag(pingu, tr(NACH[int(dat[0]) % NACH.size()]) % int(dat[0]), 3.2, "br_hektisch", 1.2)
			pop(pingu.n, 0.2, 0.4)
		if u > 5.0:
			akt = ""
		return
	# jede dritte Welle: er steht auf, rutscht aus und liegt drin
	var oben := STUHL + Vector3(0, 1.6, 0)
	if beim(2.6):
		sag(pingu, "JETZT REICHT ES! ALLE RAUS! ICH KOMME JETZT RUNT...", 1.5, "br_hektisch", 1.25)
	if u > 2.6 and u < 4.0:
		pingu.n.position = oben + Vector3(0, 0.1 * absf(sin(u * 16.0)), 0)
		guck(pingu, MITTE)
	elif u >= 4.0 and u < 5.0:
		var w := u - 4.0
		pingu.n.position = oben.lerp(Vector3(1.5, 0.1, -0.6), w) + Vector3(0, 1.6 * sin(w * PI), 0)
		pingu.n.rotation.x = -TAU * w
	elif u >= 5.0:
		pingu.n.rotation.x = 0.0
		pingu.n.position = Vector3(1.5 + 0.1 * sin(uhr), wasser.position.y - 0.2, -0.6)
	if beim(4.1):
		ton("huiii", oben, 0.0, 1.4)
	if beim(5.1):
		ton("platsch", MITTE, 4.0, 1.3)
		spritz(Vector3(1.5, 0.5, -0.6), Color(0.55, 0.85, 0.9), 30)
	if beim(6.4):
		sag(pingu, "Oh. Das ist ja herrlich. Baden ist ab sofort Pflicht!", 3.6, "br_mann", 1.3)
		ton("applaus", MITTE, -4.0)
	if beim(10.2):
		sag(pingu, "Das bleibt unter uns! VERBOTEN!", 2.2, "br_hektisch", 1.2)
	if u > 11.6:
		akt = ""


func host(delta: float) -> void:
	super(delta)
	if h_wer.is_empty():
		return
	h_t -= delta
	if h_t <= 0.0:
		var n := h_wer.size()
		var cm := 90 * n + randi_range(10, 80)
		var wer: Array = h_wer.keys().map(func(p): return main._player(p)).filter(func(p): return p != null)
		h_wer = {}
		merke("n", x("n") + 1)
		merke("k", maxi(x("k"), cm))
		var dritte: bool = x("n") % 3 == 0
		los("welle", [cm, n, dritte], 12.5 if dritte else 3.0)
		lohn(wer if not dritte else leute(12.0), "banane", 5 if dritte else 1, "Der Bademeister schwimmt! Die Leute werfen 5 Bananen vor Freude." if dritte else "Eine Banane trieb im Becken. Jetzt nicht mehr.")


func tat(s: int, i: int) -> void:
	if i != 1 or ruhe > 0.0:
		return
	if h_wer.is_empty():
		h_t = SOFORT
	h_wer[s] = true


func target(p: Vector3) -> Array:
	if drin == null or spring >= 0.0 or akt == "welle" and at < 2.5 or main._flat(p).distance_to(node.position) > 8.0:
		return []
	return ["freibad", 0] if fk.schaut(wo(TURM + Vector3(0.4, 1.4, 0)), 6.0, 0.72) or fk.schaut(wo(MITTE), 6.5, 0.72) else []


func prompt(_t: Array) -> String:
	return "[E] Arschbombe!"


func use(_t: Array) -> void:
	main.local_player.global_position = wo(BRETT)
	main.local_player.velocity = Vector3.ZERO
	spring = 0.0
	haltung(main._my_id(), 1.5, func(p, t):   # Knie ran, Arme drum
		if t > 0.3:
			p.arm_l.rotation = Vector3(1.4, 0, 0.3)
			p.arm_r.rotation = Vector3(1.4, 0, -0.3)
			p.model.rotation.x = -0.35)


func _abbau() -> void:
	spring = -1.0
	super()


func probe() -> Array:
	var f := []
	for i in 3:
		ruhe = 0.0
		tat(1, 1)
		if i == 1:
			tat(2, 1)
		host(SOFORT + 0.1)
	if x("n") != 3 or x("k") < 190:
		f.append("freibad: %s" % [main.prog.fern.get("freibad")])
	durch("welle", [120, 1, false], 6.0)
	durch("welle", [300, 3, true], 12.5)
	if akt != "":
		f.append("freibad: der Bademeister bleibt drin")
	return f


func bilder() -> Array:
	return [["freibad", Vector3(-0.8, 0, -8.6), Vector3(0.3, 0.7, 0.3), 0.45, Callable(), 0.0],
		["freibad_welle", Vector3(0.6, 0, -7.2), Vector3(0.6, 1.2, 0.3), 0.45, foto("welle", [260, 3, false], 0.55), 0.05]]
