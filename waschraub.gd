extends Node
## Update 217: Der große Keks-Raub. Ronny und seine drei Cousins planen an der Tafel neben seiner Bude den Raub des Jahrhunderts: Bertas Meisterkeks.
## Einmal am Camp-Tag, jeder kann mitmachen, jedes Mal ist ein anderer Plan dran:
## 1 = sammeln: [E] an der Tafel, jeder bekommt eine Verkleidung (Busch, Fass, Keks, Mantel), alle sehen sie
## 2 = der Plan:  "Der Busch" (nur gehen, wenn Berta nicht schaut), "Der Lärm" (drei Deckel scheppern, Berta läuft hin), "Die Angel" (im richtigen Moment ziehen)
## 3 = heimtragen: der Keks ist riesig, Berta kommt mit dem Nudelholz, und es geht über zwei Umwege, damit sie nicht merkt, wo Ronny wohnt
## 4 = Feier: Berta steht schon da. Sie hatte den Keks für die Bande gebacken.
## Der Host rechnet (r und Berta), stand_fx schickt jeden Schritt an alle. Die Cousins laufen auf jedem Rechner selbst.

const FIGUR := preload("res://waschfigur.gd")
const LP := preload("res://lagerplan.gd")
const PLAENE := [["Der Busch", "Plan 1: Wir sind Büsche. Geht nur, wenn Berta NICHT schaut!"], ["Der Lärm", "Plan 2: Haut auf die drei Deckel! Berta schaut nach, wir greifen zu!"], ["Die Angel", "Plan 3: Klau angelt den Keks vom Dach. Zieht, wenn der Haken drüber ist!"]]
const KOSTUEM := ["WbKoBusch", "WbKoFass", "WbKoKeks", "WbMantel"]
static var DOSE := vor_brot(1.7, -3.3)
static var WACHE := vor_brot(0.1, -2.9)
static var DECKEL: Array = [vor_brot(-5.2, -5.2), vor_brot(5.2, -5.2), vor_brot(8.6, -4.2)]
## Zwei Umwege je Plan, quer durchs Dorf: über den Ringweg oder außen herum, am Ende bei Ronnys Bude im Norden
static var UMWEGE: Array = [[LP.bei(135.0, LP.RING_R), LP.bei(180.0, 36.0)], [LP.bei(90.0, 34.0), LP.bei(180.0, 40.0)], [LP.bei(125.0, LP.RUND_R), LP.bei(180.0, LP.RING_R)]]
const SAMMELN_S := 25.0
const RUNDE := 6.0            # Berta: 3.6 s summt sie, dann dreht sie sich um und schaut
const SCHAUT := 4.2
const BERTA_V := 4.7
const LAERM_S := 18.0         # so lange ist Berta weg
const ENDE_S := 14.0
const GEIZ := 0.08            # so viel kleiner macht jeder Fehler den Keks

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
## st, plan, wer, n (Fortschritt), f (Fehler), keks (Ort), tr (Träger, 0 = liegt)
var r := {"st": 0, "plan": 0, "wer": [], "n": 0, "f": 0, "keks": DOSE, "tr": 0}
var t := 0.0                  # Sekunden in diesem Schritt
var weg_t := 0.0              # Host: Berta ist abgelenkt
var bueckt := 0.0             # Host: Berta sammelt Krümel auf
var merk := {}                # Host: wo einer stand, als sie sich umdrehte
var b_pos := WACHE            # Berta
var b_ry := 0.0
var b_art := 0                # 0 summt, 1 dreht sich, 2 schaut, 3 rennt, 4 bückt sich
var send_t := 0.0
var berta: Node3D
var berta_blase: Label3D
var blase_t := 0.0
var keks_n: Node3D
var dose_n: Node3D
var deckel_n: Array = []
var angel: Node3D
var cousins := {}             # klemm, klau, dieter (Ronny ist waschhaus.er)
var kleider := {}             # Spieler -> Verkleidung
var ring: MeshInstance3D       # goldener Ring am Boden, da geht es hin (nichts schwebt)


func haus() -> Node:
	return fk.waschhaus


## Stelle vor Bertas Stand, in seinem Raum (er steht schräg am Ringweg)
static func vor_brot(x: float, z: float) -> Vector3:
	return LP.ort("Brot") + Basis(Vector3.UP, LP.dreh("Brot")) * Vector3(x, 0, z)


func bauen() -> void:
	pass


func laeuft() -> bool:
	return int(r.st) > 0


func plan_heute() -> int:
	return int(haus().daten_().get("raube", 0)) % PLAENE.size()


func erledigt() -> bool:
	return int(haus().daten_().get("raub", -1)) == haus().tag()


func tafel_ort() -> Vector3:
	return haus().welt(haus().TAFEL)


# ---------------------------------------------------------------- Host

func _host(delta: float) -> void:
	var l: Array = r.wer.filter(func(i): return main._player(i) != null)
	if l.size() != r.wer.size():
		r.wer = l
		if int(r.tr) != 0 and not r.tr in l:
			r.tr = 0
		_senden()
	if l.is_empty():
		_schritt(0)
		return
	match int(r.st):
		1:
			if t > SAMMELN_S:
				_schritt(2)
		2:
			_plan_host(delta)
			if t > 200.0:
				main._send_team(0, "Klemms Schild: \"Plan vertagt. Grund: Mittagessen.\"")
				_schritt(0)
		3:
			_jagd(delta)
		4:
			if t > ENDE_S:
				_schritt(0)
	send_t -= delta
	if int(r.st) in [2, 3, 4] and send_t <= 0.0:
		send_t = 0.1
		berta_fx.rpc(b_pos, b_ry, b_art)


func _schritt(st: int) -> void:
	r.st = st
	r.n = 0
	t = 0.0
	merk = {}
	match st:
		2:
			b_pos = WACHE
			b_art = 0
			weg_t = 0.0
			r.keks = DOSE
			r.tr = 0
			r.f = 0
		3:
			bueckt = 2.5
			b_art = 4
		4:
			var d: Dictionary = haus().daten("wasch")
			d["raub"] = haus().tag()
			d["raube"] = int(d.get("raube", 0)) + 1
			var gr := groesse()
			main.money += fk.preis(16.0 * gr)
			for id in r.wer:
				fk.buff(id, "power", 180.0)
				main._give(id, "honig", 2)
			haus().fund(2)
			b_pos = haus().welt(Vector3(1.0, 0, -4.4))
			b_art = 0
			main._send_team(0, tr("Der Keksraub ist geglückt! Es sind noch %d von 100 Teilen Keks übrig, der Rest ist in Dieter.") % int(gr * 100.0))
	_senden()


func groesse() -> float:
	return clampf(1.0 - GEIZ * int(r.f), 0.4, 1.0)


func _senden() -> void:
	stand_fx.rpc(r.st, r.plan, r.wer, r.n, r.f, r.keks, r.tr)


func _plan_host(delta: float) -> void:
	weg_t = maxf(0.0, weg_t - delta)
	match int(r.plan):
		0:
			var c := fmod(t, RUNDE)
			b_art = 0 if c < 3.6 else 1 if c < SCHAUT else 2
			b_ry = lerp_angle(b_ry, LP.dreh("Brot") + (PI if b_art == 0 else 0.0), minf(1.0, delta * 9.0))
			if b_art != 2:
				merk = {}
				return
			for id in r.wer:
				var p: Node3D = main._player(id)
				var o: Vector3 = main._flat(p.global_position)
				if o.distance_to(b_pos) > 14.0 or c < SCHAUT + 0.3:
					continue
				if not merk.has(id):
					merk[id] = o
				elif merk[id] != Vector3.INF and o.distance_to(merk[id]) > 0.45:
					merk[id] = Vector3.INF
					_erwischt(id)
		1:
			var ziel: Vector3 = DECKEL[2] if weg_t > 3.5 else WACHE
			b_art = 3 if b_pos.distance_to(ziel) > 0.3 else 0
			_berta_geht(ziel, 5.0, delta)
			if b_art == 0:
				b_ry = LP.dreh("Brot")
			if weg_t <= 0.0 and int(r.n) == 7:   # zu langsam: alles noch mal
				r.n = 0
				_senden()
		2:
			b_art = 0
			b_ry = LP.dreh("Brot") + PI + 0.5 * sin(t * 0.8)


func _erwischt(id: int) -> void:
	r.f = int(r.f) + 1
	_senden()
	erwischt_fx.rpc(id, randi())


func _berta_geht(ziel: Vector3, v: float, delta: float) -> void:
	var zu := ziel - b_pos
	if zu.length() > 0.05:
		b_ry = lerp_angle(b_ry, atan2(-zu.x, -zu.z), minf(1.0, delta * 10.0))
		b_pos += zu.limit_length(v * delta)


## Wege für den Heimweg: zwei Umwege, dann Ronnys Bude
func ziel_punkt(n: int) -> Vector3:
	return haus().welt(Vector3(0.6, 0, -2.4)) if n >= 2 else UMWEGE[int(r.plan)][n]


func _jagd(delta: float) -> void:
	var p: Node3D = main._player(int(r.tr)) if int(r.tr) != 0 else null
	bueckt = maxf(0.0, bueckt - delta)
	if bueckt > 0.0:
		b_art = 4
	else:
		b_art = 3
		var o: Vector3 = main._flat(p.global_position) if p else r.keks + Vector3(1.6, 0, 0)
		_berta_geht(o, BERTA_V + minf(1.2, t * 0.01), delta)
		if p and b_pos.distance_to(o) < 1.35:
			r.tr = 0
			r.keks = o
			bueckt = 4.5
			_erwischt(p.peer_id)
			return
	if p:
		r.keks = main._flat(p.global_position)
		if r.keks.distance_to(ziel_punkt(r.n)) < 3.4:
			r.n = int(r.n) + 1
			if int(r.n) > 2:
				_schritt(4)
			else:
				_senden()
	if t > 260.0:
		_schritt(4)


@rpc("any_peer", "call_local", "reliable")
func req_raub(was: String, i := 0) -> void:
	var id: int = main._sender()
	var p: Node3D = main._player(id)
	if not multiplayer.is_server() or p == null or haus().node == null:
		return
	var o: Vector3 = main._flat(p.global_position)
	match was:
		"tafel":
			if o.distance_to(tafel_ort()) > 7.0:
				return
			if int(r.st) == 0:
				if erledigt():
					main._tell(id, "Klemms Zettel an der Tafel: \"Heute wird verdaut. Morgen neuer Plan.\"")
					return
				if fk.waschtour.ev.get("art", "laster") != "laster":
					fk.waschtour.aus_fx.rpc()   # für einen Raub lässt er alles stehen, nur nicht den Laster
				if haus().wer_hat != "" or not fk.waschtour.ev.is_empty():
					main._tell(id, "Ronny ist gerade unterwegs. Ohne ihn kein Raub.")
					return
				r = {"st": 1, "plan": plan_heute(), "wer": [id], "n": 0, "f": 0, "keks": DOSE, "tr": 0}
				t = 0.0
				_senden()
				main._send_team(0, tr("%s plant mit Ronny den großen Keksraub! An der Tafel neben seiner Bude könnt ihr mitmachen.") % main._pname(id))
			elif int(r.st) == 1:
				if id in r.wer:
					_schritt(2)
				else:
					r.wer = r.wer + [id]
					_senden()
		"keks":
			if int(r.st) != 2 or not id in r.wer or o.distance_to(DOSE) > 4.0:
				return
			match int(r.plan):
				0:
					if b_art == 2:
						_erwischt(id)
						return
					r.n = int(r.n) + 1
					if int(r.n) >= 3:
						_nehmen(id)
					else:
						_senden()
				1:
					if weg_t > 0.0:
						_nehmen(id)
				2:
					if absf(haken(t)) < 0.34:
						r.n = int(r.n) + 1
						if int(r.n) >= 3:
							_nehmen(id)
						else:
							_senden()
					else:
						_erwischt(id)
		"deckel":
			if int(r.st) != 2 or int(r.plan) != 1 or i < 0 or i > 2 or not id in r.wer or o.distance_to(DECKEL[i]) > 4.5 or int(r.n) & (1 << i):
				return
			r.n = int(r.n) | (1 << i)
			if int(r.n) == 7:
				weg_t = LAERM_S
			_senden()
		"heben":
			if int(r.st) == 3 and int(r.tr) == 0 and id in r.wer and o.distance_to(r.keks) < 4.0:
				r.tr = id
				_senden()


func _nehmen(id: int) -> void:
	_schritt(3)
	r.tr = id
	_senden()


func haken(zeit: float) -> float:
	return sin(zeit * 2.2)


# ---------------------------------------------------------------- Alle: Stand übernehmen

@rpc("authority", "call_local", "reliable")
func stand_fx(st: int, plan: int, wer: Array, n: int, f: int, keks: Vector3, tr_: int) -> void:
	var vor: Dictionary = r.duplicate() if not multiplayer.is_server() else get_meta("zuletzt", {"st": 0, "n": 0, "tr": 0, "wer": []})
	r = {"st": st, "plan": plan, "wer": wer, "n": n, "f": f, "keks": keks, "tr": tr_}
	set_meta("zuletzt", r.duplicate())
	if int(vor.st) != st:
		if not multiplayer.is_server():
			t = 0.0
		_neuer_schritt(int(vor.st))
	elif n != int(vor.n) or tr_ != int(vor.tr):
		_fortschritt(int(vor.n), int(vor.tr))
	_verkleiden()


@rpc("authority", "call_remote", "unreliable_ordered")
func berta_fx(pos: Vector3, ry: float, art: int) -> void:
	b_pos = pos
	b_ry = ry
	b_art = art


func an_neuen(id: int) -> void:
	if laeuft():
		stand_fx.rpc_id(id, r.st, r.plan, r.wer, r.n, r.f, r.keks, r.tr)


func dabei() -> bool:
	return main._my_id() in r.wer


func _neuer_schritt(von: int) -> void:
	if headless or haus().er == null:
		return
	if von == 0 and int(r.st) > 0:
		haus().nimm("raub")
		_aufbauen()
	var ro: Node3D = haus().er
	match int(r.st):
		0:
			_abbauen()
		1:
			cousins.klemm.sagen(tr(PLAENE[r.plan][1]), SAMMELN_S)
			ro.sagen(tr("Der große Keksraub! Wer ist dabei?"), 8.0)
			main.play_sfx("papier", tafel_ort(), -3.0)
		2:
			main.play_sfx("trillerpfeife", tafel_ort(), -8.0)
			if dabei():
				main.show_banner(tr("DER GROSSE KEKSRAUB"), tr(["Schleich zu Bertas Riesenkeks. Bleib stehen, wenn sie schaut!", "Schlag auf die drei Topfdeckel, dann schnapp dir den Keks!", "Geh zu Bertas Keks und zieh, wenn der Haken genau darüber ist!"][r.plan]))
			berta_sagt(tr("Mein Meisterkeks! 40 Kilo! Den fasst keiner an!"), 5.0)
		3:
			main.play_sfx("fanfare", r.keks, -8.0)
			berta_sagt(tr("HALT! MEIN KEKS HAT BEINE!"), 4.0)
			if dabei():
				main.show_banner(tr("LAUF!"), tr("Erst die Umwege, dann zu Ronnys Bude. Sonst merkt Berta, wo er wohnt."))
		4:
			main.play_sfx("fanfare", haus().node.global_position, -3.0)
			main.play_sfx("applaus", haus().node.global_position, -5.0)
			main.confetti_at(haus().welt(Vector3(0.6, 2.5, -2.4)))
			berta_sagt(tr("Ihr Dummköpfe. Den hatte ich doch FÜR EUCH gebacken!"), 9.0)
			ro.sagen(tr("Dann war es kein Raub? Wie peinlich."), 9.0)


func _fortschritt(n0: int, tr0: int) -> void:
	if headless or haus().er == null:
		return
	if int(r.st) == 2:
		match int(r.plan):
			0:
				if int(r.n) > 0:
					main.play_sfx("pop", DOSE, -2.0, 0.8 + 0.15 * int(r.n))
					main.float_text(DOSE + Vector3(0, 2.2, 0), tr("Hau ruck! %d von 3") % int(r.n), Color(1, 0.9, 0.5), 54)
			1:
				for i in 3:
					if (int(r.n) & (1 << i)) and not (n0 & (1 << i)):
						main.play_sfx("scheppern", DECKEL[i], 2.0)
						main.chips(DECKEL[i] + Vector3(0, 0.8, 0), Color(0.8, 0.85, 0.9), 12)
				if int(r.n) == 7:
					berta_sagt(tr("Wer klappert da? Das ist MEIN Topf!"), 4.0)
					if dabei():
						main.notify_local("Berta schaut nach dem Lärm. Schnell, der Keks!")
			2:
				main.play_sfx("huiii", DOSE, -6.0, 1.3)
	elif int(r.st) == 3:
		if tr0 == 0 and int(r.tr) != 0:
			main.play_sfx("pop", r.keks, -3.0)
		if int(r.n) != n0:
			main.play_sfx("klingel", r.keks, -4.0)
			if dabei():
				main.notify_local("Umweg geschafft! Jetzt heim zu Ronnys Bude!" if int(r.n) == 2 else "Der erste Umweg ist geschafft. Weiter zum nächsten Schild!")


@rpc("authority", "call_local", "reliable")
func erwischt_fx(id: int, nr: int) -> void:
	if headless:
		return
	var p: Node3D = main._player(id)
	if p == null:
		return
	berta_sagt(tr(["Seit wann hat ein Busch FÜSSE?", "Dieses Fass hat gerade geniest!", "Ich sehe dich. Und deinen Bart.", "Finger weg! Der Keks beißt zurück!"][posmod(nr, 4)] if int(r.st) == 2 else ["HAB DICH! Hände waschen!", "Nudelholz trifft Holzfäller!", "Das gibt Krümel!"][posmod(nr, 3)]), 3.0)
	main.play_sfx("quiek", p.global_position, -3.0)
	main.chips(p.global_position + Vector3(0, 1.3, 0), Color(1, 1, 0.95), 18)   # Mehl
	if p == main.local_player:
		var ab: Vector3 = main._flat(p.global_position) - b_pos
		p.velocity = ab.normalized() * 9.0 + Vector3(0, 5.0, 0)


func berta_sagt(text: String, sek: float) -> void:
	if berta_blase:
		berta_blase.text = text
		berta_blase.visible = true
		blase_t = sek


# ---------------------------------------------------------------- Auf- und abbauen

func _aufbauen() -> void:
	var n := Node3D.new()
	n.name = "KeksRaub"
	main.add_child(n)
	set_meta("n", n)
	berta = Node3D.new()
	n.add_child(berta)
	fk.teil(berta, "dorf", "Baeckerin", Vector3.ZERO)
	berta_blase = fk.blase(berta, 2.4)
	dose_n = Node3D.new()
	dose_n.position = DOSE
	n.add_child(dose_n)
	fk.teil(dose_n, "wasch217", "WbDose", Vector3.ZERO, 0.0, 1.5)
	keks_n = Node3D.new()
	n.add_child(keks_n)
	fk.teil(keks_n, "wasch217", "WbRiesenkeks", Vector3.ZERO)
	deckel_n = []
	if int(r.plan) == 1:
		for d in DECKEL:
			fk.teil(n, "affendorf", "Tonne", d, 0.0, 0.8)
			deckel_n.append(fk.teil(n, "wasch217", "WbDeckel", d + Vector3(0, 0.76, 0), 0.0, 1.5))
	angel = null
	if int(r.plan) == 2:
		angel = Node3D.new()
		angel.position = DOSE + Vector3(0, 4.4, 0)
		n.add_child(angel)
		var schnur: MeshInstance3D = fk.rolle(angel, 0.025, 2.2, Vector3(0, -1.1, 0), Color(0.95, 0.95, 0.9), 5)
		schnur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fk.teil(angel, "wasch217", "WbKeks", Vector3(0, -2.3, 0), 0.0, 1.0)
	ring = MeshInstance3D.new()
	var to := TorusMesh.new()
	to.inner_radius = 1.25
	to.outer_radius = 1.5
	to.rings = 24
	to.ring_segments = 4
	ring.mesh = to
	ring.scale.y = 0.3
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.8, 0.2)
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(ring)
	var leute: Dictionary = fk.waschbande.LEUTE
	var platz := {"klemm": Vector3(1.3, 0, -2.6), "klau": Vector3(-0.6, 0, -2.5), "dieter": Vector3(0.2, 0, -3.0)}
	for k in platz:
		cousins[k] = FIGUR.neu(main, n, FIGUR.RONNY.merged({"sc_a": 0, "ja_a": 0}, true).merged(leute[k][1], true), haus().welt(platz[k]), PI, leute[k][4])
		cousins[k].schild.kopfueber = k == "dieter"
	fk.teil(cousins.klau, "wasch217", "WbKoFass", Vector3.ZERO, 0.0, 0.72)
	fk.teil(cousins.dieter, "wasch217", "WbKoKeks", Vector3.ZERO, 0.0, 0.72)
	main.dorf.berta.visible = false


func _abbauen() -> void:
	if has_meta("n"):
		get_meta("n").queue_free()
		remove_meta("n")
	cousins = {}
	berta = null
	berta_blase = null
	ring = null
	keks_n = null
	for id in kleider:
		if is_instance_valid(kleider[id]):
			kleider[id].queue_free()
	kleider = {}
	main.dorf.berta.visible = true
	if haus().wer_hat == "raub":
		haus().nimm("")


func _verkleiden() -> void:
	if headless:
		return
	for i in r.wer.size():
		var id: int = r.wer[i]
		var p: Node3D = main._player(id)
		if p and int(r.st) in [1, 2, 3] and not (kleider.has(id) and is_instance_valid(kleider[id])):
			kleider[id] = fk.teil(p, "wasch217", KOSTUEM[i % KOSTUEM.size()], Vector3.ZERO)
			main.play_sfx("stoff", p.global_position, -4.0)
			main.chips(p.global_position + Vector3(0, 1.2, 0), Color(0.5, 0.8, 0.4), 12)
	for id in kleider.keys():
		if not id in r.wer or int(r.st) in [0, 4]:
			if is_instance_valid(kleider[id]):
				kleider[id].queue_free()
			kleider.erase(id)


# ---------------------------------------------------------------- Jedes Bild, nur während des Raubs

func _process(delta: float) -> void:
	if not main.in_game or not laeuft():
		return
	t += delta
	if multiplayer.is_server():
		_host(delta)
	if headless or not laeuft() or berta == null or haus().er == null:
		return
	var zeit := Time.get_ticks_msec() * 0.001
	for id in kleider:
		var p: Node3D = main._player(id)
		if p and is_instance_valid(kleider[id]):
			kleider[id].rotation.y = p.yaw
			kleider[id].visible = not (p == main.local_player and p.first_person)
	berta.position = berta.position.lerp(b_pos, minf(1.0, delta * 12.0)) if berta.position.distance_to(b_pos) < 6.0 else b_pos
	berta.rotation.y = lerp_angle(berta.rotation.y, b_ry, minf(1.0, delta * 12.0))
	berta.position.y = absf(sin(zeit * 11.0)) * 0.12 if b_art == 3 else 0.0
	berta.rotation.x = -0.6 if b_art == 4 else 0.0
	blase_t -= delta
	if blase_t <= 0.0:
		var ruf := int(r.st) == 2 and int(r.plan) == 0
		berta_blase.visible = ruf
		if ruf:
			berta_blase.text = tr(["La la la ...", "Hm?", "Wer da?!"][mini(b_art, 2)])
	_keks(zeit)
	_bande(delta)
	ring.visible = dabei() and int(r.st) in [2, 3]
	if ring.visible:
		var ziel: Vector3 = DOSE
		if int(r.st) == 3:
			ziel = r.keks if int(r.tr) == 0 else ziel_punkt(int(r.n))
		elif int(r.plan) == 1 and int(r.n) != 7:
			for i in 3:
				if not int(r.n) & (1 << i):
					ziel = DECKEL[i]
					break
		var gr := 1.0 + 0.08 * sin(zeit * 5.0)
		ring.position = ziel + Vector3(0, 0.07, 0)
		ring.scale = Vector3(gr, 0.3, gr)


func _keks(zeit: float) -> void:
	var gr := groesse()
	keks_n.scale = Vector3.ONE * gr
	match int(r.st):
		1:
			keks_n.position = DOSE + Vector3(0, 0.75, 0)
		2:
			keks_n.position = DOSE + Vector3(0, 0.75 + 0.22 * (int(r.n) if int(r.plan) != 1 else 0), 0)
			if angel:
				angel.rotation.z = haken(t) * 0.55
			for i in deckel_n.size():
				var an: bool = int(r.n) & (1 << i)
				deckel_n[i].rotation.z = 0.35 * sin(zeit * 30.0) if an else 0.0
		3:
			var p: Node3D = main._player(int(r.tr)) if int(r.tr) != 0 else null
			if p:   # auf dem Rücken wie ein Schneckenhaus, nichts über dem Kopf
				keks_n.position = p.global_position + Basis(Vector3.UP, p.yaw) * Vector3(0, 0.35, 0.72)
				keks_n.rotation = Vector3(0.12, p.yaw, 0.08 * sin(zeit * 9.0))
			else:
				keks_n.position = r.keks + Vector3(0, 0.2, 0)
				keks_n.rotation = Vector3(-PI / 2 + 0.1, 0, 0)
		4:
			keks_n.position = haus().welt(Vector3(0.6, 0, -2.6))
			keks_n.rotation = Vector3(0, haus().node.rotation.y, 0)
			keks_n.scale = Vector3.ONE * gr * clampf(1.15 - t / ENDE_S, 0.25, 1.0)


## Ronny und die Cousins: planen, hinter dem ersten Spieler herschleichen, Umwege zeigen, feiern
func _bande(delta: float) -> void:
	var ro: Node3D = haus().er
	var alle := [ro, cousins.klau, cousins.dieter, cousins.klemm]
	var p: Node3D = main._player(int(r.wer[0])) if not r.wer.is_empty() else null
	if p == null:
		return
	var pp: Vector3 = main._flat(p.global_position)
	for i in alle.size():
		var f: Node3D = alle[i]
		var was := ""
		match int(r.st):
			1:
				f.schau(pp, delta)
				was = "malt" if f == cousins.klemm and f.rede <= 0.0 else ""
			2:
				was = "schleicht"
				var starr: bool = int(r.plan) == 0 and b_art == 2
				if f == cousins.klau and int(r.plan) == 2:
					f.global_position = DOSE + Vector3(0.9, 0, 0.9)
					was = "traegt"
				elif not starr or i == 2 and fmod(t, 12.0) > 6.0:
					var hinten: Vector3 = pp - (WACHE - pp).normalized() * (1.6 + 1.2 * i)
					if hinten.distance_to(f.global_position) > 16.0:
						f.global_position = hinten
					f.geh(hinten, 4.5, delta)
				if f.rede <= 0.0 and fmod(t + i * 5.0, 15.0) < delta:
					f.sagen(tr([["Pssst! Ich schreie schon leise.", "Ich bin ein Busch. Büsche haben Hunger."], ["Ich bin ein Fass. Fässer klauen nicht.", "Berta hat schöne Knöpfe."], ["KEKS", "Bin ich schon gestohlen?"], ["Schritt 4 von 71!", "Haltet euch an den Plan! Wo ist der Plan?"]][i].pick_random()), 4.0)
			3:
				if i == 1 or i == 3:   # zwei stehen an den Umwegen und winken
					var u: Vector3 = ziel_punkt(0 if i == 1 else 1)
					f.global_position = u + Vector3(0, 0, -1.6)
					f.schau(pp, delta)
					was = "winkt"
					if f.rede <= 0.0:
						f.sagen(tr("HIER LANG! Unauffällig!"), 6.0)
				else:
					f.geh(pp + Vector3(1.2 - i * 1.3, 0, 1.0), 7.5 if f.global_position.distance_to(pp) > 3.0 else 4.0, delta)
					was = "isst" if i == 2 else ""
					if i == 2 and f.rede <= 0.0 and fmod(t, 9.0) < delta:
						f.sagen(tr("Ich trage ihn. Innen."), 4.0)
			4:
				var platz: Vector3 = haus().welt([Vector3(-0.6, 0, -2.4), Vector3(1.9, 0, -3.0), Vector3(0.6, 0, -3.7), Vector3(-0.9, 0, -3.6)][i])
				if t < delta * 2.0:
					f.global_position = platz
				f.geh(platz, 5.0, delta)
				was = "isst" if i == 2 else "tanzt"
		f.bewegen(delta, was)


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	if haus().node == null or headless:
		return []
	var ich := dabei()
	match int(r.st):
		0, 1:
			if fk.schaut(haus().welt(haus().TAFEL + Vector3(0, 1.2, 0)), 4.0, 0.85):
				return ["wr_tafel"]
		2:
			if not ich:
				return []
			if fk.schaut(DOSE + Vector3(0, 1.2, 0), 3.4, 0.6) and (int(r.plan) != 1 or int(r.n) == 7):
				return ["wr_keks"]
			if int(r.plan) == 1:
				for i in 3:
					if not int(r.n) & (1 << i) and fk.schaut(DECKEL[i] + Vector3(0, 0.8, 0), 3.0, 0.5):
						return ["wr_deckel", i]
		3:
			if ich and int(r.tr) == 0 and main._flat(main.local_player.global_position).distance_to(r.keks) < 3.0 and main.overlay_kind == "":
				return ["wr_heben"]
	return []


func prompt(z: Array) -> String:
	match z[0]:
		"wr_tafel":
			if int(r.st) == 1:
				return "[E] Los geht's!" if dabei() else "[E] Beim Keksraub mitmachen"
			return "Klemms Zettel: Heute wird verdaut. Morgen neuer Plan" if erledigt() else tr("[E] Den großen Keksraub planen: %s") % tr(PLAENE[plan_heute()][0])
		"wr_deckel":
			return "[E] Auf den Topfdeckel hauen"
		"wr_heben":
			return "[E] Den Riesenkeks aufheben"
	return ["[E] Hau ruck!", "[E] Keks schnappen!", "[E] Jetzt ziehen!"][int(r.plan)]


func use(z: Array) -> void:
	req_raub.rpc_id(1, str(z[0]).trim_prefix("wr_"), int(z[1]) if z.size() > 1 else 0)


# ---------------------------------------------------------------- Prüfen

func innen_check() -> Array:
	return []


func selbsttest() -> Array:
	var f := []
	var p: Node3D = main.local_player
	var wo: Vector3 = p.global_position
	var alt: Dictionary = main.prog.get("wasch", {}).duplicate(true)
	var iv: Dictionary = main.inv.get(1, {}).duplicate()
	var bu: Dictionary = main.buffs.get(1, {}).duplicate()
	var geld: float = main.money
	for u in UMWEGE:   # niemand läuft gegen eine Wand
		for q in u + DECKEL + [DOSE]:
			if main.lplan.flaeche(q) != "":
				f.append("waschraub %s steht in %s" % [q, main.lplan.flaeche(q)])
	main.prog["wasch"] = {"raub": -1}
	var hin := func(q: Vector3): p.global_position = q + Vector3(0, 0.3, 0)
	for plan in 3:
		main.prog.wasch["raub"] = -1
		geld = main.money
		fk.waschtour.ev = {}
		hin.call(tafel_ort() + Vector3(0, 0, 3.0))
		req_raub("tafel")
		if int(r.st) != 1 or int(r.plan) != plan:
			f.append("waschraub start %d %s" % [plan, r])
			break
		req_raub("tafel")
		req_raub("heben")
		hin.call(DOSE + Vector3(1.5, 0, 0))
		match plan:
			0:
				t = 5.0
				_plan_host(0.1)
				req_raub("keks")
				if int(r.f) != 1:
					f.append("waschraub Berta schaut nicht")
				t = 1.0
				_plan_host(0.1)
				for i in 3:
					req_raub("keks")
			1:
				req_raub("keks")
				if int(r.st) != 2:
					f.append("waschraub ohne Lärm")
				for i in 3:
					hin.call(DECKEL[i])
					req_raub("deckel", i)
				hin.call(DOSE)
				req_raub("keks")
			2:
				for i in 3:
					t = PI / 2.2
					req_raub("keks")
		if int(r.st) != 3 or int(r.tr) != 1:
			f.append("waschraub plan %d %s" % [plan, r])
			break
		b_pos = main._flat(p.global_position)
		bueckt = 0.0
		_jagd(0.01)
		if int(r.tr) != 0:
			f.append("waschraub Berta fängt nicht")
		req_raub("heben")
		for i in 3:
			bueckt = 5.0
			hin.call(ziel_punkt(i))
			_jagd(0.01)
		if int(r.st) != 4 or main.money <= geld or not erledigt():
			f.append("waschraub ende %d %s" % [plan, r])
			break
		_schritt(0)
	if int(r.st) != 0:
		_schritt(0)
	if haus().funde() != 6:
		f.append("waschraub funde %d" % haus().funde())
	p.global_position = wo
	p.velocity = Vector3.ZERO
	main.prog["wasch"] = alt
	main.inv[1] = iv
	main.buffs[1] = bu
	main.money = geld
	return f


func posen() -> void:
	var ma: Node = main
	ma.shot_posen.append(["waschraub_tafel", func():
		ma.day_time = 0.45
		haus().daten("wasch")["raub"] = -1
		ma._pose(haus().welt(Vector3(-0.6, 0.2, -6.6)), haus().welt(Vector3(0.9, 1.4, -1.5)), 0.0)
		await ma.get_tree().create_timer(0.3).timeout
		req_raub("tafel")
		await ma.get_tree().create_timer(1.8).timeout])
	ma.shot_posen.append(["waschraub_busch", func():
		if ma.local_player.first_person:
			ma.local_player.toggle_view()
		req_raub("tafel")
		ma._pose(vor_brot(1.2, -8.3) + Vector3(0, 0.2, 0), vor_brot(1.2, -3.3) + Vector3(0, 1.2, 0), 0.0)
		await ma.get_tree().create_timer(4.8).timeout])
	for pl in [1, 2]:
		ma.shot_posen.append(["waschraub_plan%d" % pl, func():
			_schritt(0)
			haus().daten("wasch")["raube"] = pl
			haus().daten("wasch")["raub"] = -1
			ma.local_player.global_position = tafel_ort() + Vector3(0, 0.3, 3.0)
			req_raub("tafel")
			req_raub("tafel")
			ma._pose(vor_brot(1.2, -8.8) + Vector3(0, 0.2, 0), vor_brot(1.2, -3.3) + Vector3(0, 1.2, 0), 0.0)
			await ma.get_tree().create_timer(4.0).timeout])
	ma.shot_posen.append(["waschraub_flucht", func():
		_nehmen(1)
		bueckt = 0.0
		ma._pose(Vector3(-30, 0.2, 270), Vector3(-40, 1.2, 270), 0.0)
		b_pos = Vector3(-26.5, 0, 270.5)
		await ma.get_tree().create_timer(0.8).timeout])
	ma.shot_posen.append(["waschraub_feier", func():
		if ma.local_player and not ma.local_player.first_person:
			ma.local_player.toggle_view()
		ma._pose(haus().welt(Vector3(0.2, 0.2, -8.4)), haus().welt(Vector3(0.4, 1.4, -2.0)), 0.0)
		_schritt(4)
		await ma.get_tree().create_timer(1.6).timeout
		haus().daten("wasch").erase("raub")])
