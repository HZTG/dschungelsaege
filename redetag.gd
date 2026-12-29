extends "res://verr219.gd"
## Runde 219 (Idee i42): am Alles-redet-Tag (sondertag "redet") bekommen Kisten, Türen, Häuser und Bäume ein Gesicht und reden drauflos.
## Auch die Axt in der Hand redet, und sie ist nicht zufrieden: Sie wünscht sich nacheinander drei Sachen. Sind alle erfüllt, singt sie (einmal am Tag Lohn).
## Was ein Ding sagt, sucht der Spieler aus, der davorsteht, alle in der Nähe sehen dasselbe. prog.verr219.axt {Name: zufriedene Äxte}

const NAH := 8.0
const PAUSE := [4.5, 8.0]
## Name im Lagerplan -> Sätze
const DINGE := {
	"truhe": ["Ich bin voll. Nein, wirklich. Bis zum Deckel.", "Noch ein Stamm? Willst du mich umbringen? Gib her.", "Unten links liegt seit Mai ein Käsebrot."],
	"muehle": ["Immer nur sägen, sägen, sägen. Frag doch mal, was ICH will.", "Ich habe heute schon elf Bretter gespuckt."],
	"schmiede": ["Mir ist heiß. Dir nicht?", "Wer klopft? Ach, das bin ich selbst."],
	"werkbank": ["Vorsicht, ich habe einen Splitter. Hundert, um genau zu sein.", "Bitte nicht auf mir schnitzen. Ich bin auch aus Holz!"],
	"rucksack": ["Du kaufst Rucksäcke, und wer trägt mich?"],
	"Taverne": ["Ich bin eine Tür. Mein Hobby ist Quietschen.", "Drück mich. Nein, zieh. Ach, geh doch durchs Fenster.", "Zu! Offen! Zu! Offen! Jeden Tag dasselbe Theater."],
	"Museum": ["Eintritt nur mit sauberen Füßen. Deine sehe ich von hier.", "Pssst! Die Knochen schlafen."],
	"Halle": ["Ich bin die größte Tür im Camp. Verbeug dich.", "Nicht schubsen! Ich gehe von allein auf."],
	"huette": ["Fuß abputzen. Beide.", "Ich habe geträumt, ich wäre ein Schloss."],
	"Kleiderschrank": ["DAS ziehst du an? Mutig.", "In mir hängen drei Jacken und ein Geheimnis.", "Mach die Tür zu! Ich bin nackt!"],
	"Badehaus": ["Bitte anklopfen. Der Schaum schämt sich.", "Es riecht nach dir. Komm rein."],
	"Zeitung": ["Neuigkeiten! Eine Tür redet! Ach, das bin ich."],
	"KleinerLaden": ["Nur gucken? Dann guck ich zurück."],
	"RathausBaum": ["Nummer ziehen. Du bist die 4812.", "Heute geschlossen. Morgen auch. Komm rein."],
	"GeschenkeBaum": ["Für dich ist heute nichts dabei. Doch. Nein. Doch."],
	"Wunschbrunnen": ["Wirf Geld rein! Äh, ich meine: Wünsch dir was.", "Hallo-allo-allo. Ja, ich mache das selbst."],
	"SchlafBaum": ["Leise. Hier arbeitet jemand am Schlafen."],
	"AbreissKalender": ["Reiß mir noch EIN Blatt ab, und ich schreie."],
	"schreinerei": ["Tisch, Stuhl, Schrank. Und wer baut mir ein Sofa?"],
	"GastHuette": ["Besuch! Endlich! Bleib, bis ich dich satt habe. So, reicht."],
	"Tierhaus": ["Die Tiere haben mich angeknabbert. Ich schmecke nach Kiefer."],
	"portal": ["Einsteigen, Beine einziehen, nicht spucken."],
	"trophaeen": ["Ich halte hier die Pokale. Und wer hält mich?"],
}
const BAUM := ["Bitte nicht. Nimm den da drüben, der ist gemein.", "Ich bin gar kein Baum. Ich bin ein dicker Zweig.", "Das kitzelt! Hihi! AUA!", "Ich habe Familie! Drei Eicheln!", "Du hast da was im Gesicht. Eine Nase.",
	"Ich stehe hier seit achtzig Jahren. Mir tun die Füße weh.", "Weg da, du stehst in meiner Sonne.", "Pst. Der Baum hinter dir macht Grimassen."]
## Wünsche der Axt: [Schlüssel, Satz, wie oft oder wie lange, was sie danach sagt]
const WUNSCH := [
	["sprung", "Spring mal! Dreimal! Ich war noch nie oben.", 3, "Hui! Oben ist es wie unten, nur höher."],
	["pause", "Ich will Pause. Zwölf Sekunden nicht hacken. Ich zähle mit.", 12, "Das war die schönste Pause meines Lebens."],
	["renn", "Renn mit mir! Ich will Wind um die Klinge. Fünf Sekunden!", 5, "Meine Frisur! Egal. Noch mal irgendwann."],
	["freund", "Stell mich jemandem vor. Einer Tür, einer Kiste oder einem Baum, der redet.", 1, "Nett. Aber etwas hölzern."],
	["weich", "Triff dreimal die weiche Stelle. Die harte tut mir weh.", 3, "Endlich mal ein Baum wie ein Kissen."],
]
const MECKER := ["Ich bin nicht zufrieden. Mit nichts.", "Das ist kein Griff, das ist ein Klammergriff.", "Meine Tante hängt an der Wand. Die hat es gut.", "Wasch dir mal die Hände.", "Noch hast du mich nicht glücklich gemacht."]
const FROH := "Na gut. Du bist in Ordnung. Sag es keinem. LA LA LAAA!"
const STIMMEN := ["oma", "opa", "tief", "brummig", "hell", "hektisch", "verschlafen", "kind"]

var gesichter := {}            # Schlüssel -> {n, augen, mund, bis, phase}
var fronten := {}              # Name -> [Ort, Richtung] oder []
var an_ := false
var still := 3.0
var zuletzt := ["", ""]
var such := 0.0
var leer_t := 0.0
var axt_tag := -1              # für diesen Tag sind die Wünsche gezogen
var liste: Array = []          # drei Nummern aus WUNSCH
var stufe := 0
var zaehler := 0.0
var sag_t := 6.0
var in_luft := false


func bauen() -> void:
	pass


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.local_player == null:
		return
	if not heute("redet"):
		if an_:
			an_ = false
			for k in gesichter.keys():
				_ab(k)
			fronten.clear()
			_augen_weg()
		return
	an_ = true
	if not laeuft():
		return
	uhr += delta
	_wuensche(delta)
	_gesichter()
	leer_t -= delta
	if leer_t < 0.0:
		leer_t = 20.0
		for n in fronten.keys():
			if fronten[n].is_empty():
				fronten.erase(n)
	still -= delta
	such -= delta
	if still > 0.0 or such > 0.0 or main.overlay_kind != "":
		return
	such = 0.4
	var k := _naechster()
	if k != "":
		still = randf_range(PAUSE[0], PAUSE[1])
		zuletzt = [zuletzt[1], k]
		sagt_fx.rpc(k, randi() % 100)


## Was steht hier, das reden kann? "" = nichts
func _naechster() -> String:
	var p: Vector3 = main._flat(main.local_player.global_position)
	var best := ""
	var bd := NAH
	for k in DINGE:
		if k in zuletzt or p.distance_to(LP.ort(k)) > 22.0:
			continue
		var f := front(k)
		if not f.is_empty() and p.distance_to(main._flat(f[0])) < bd:
			bd = p.distance_to(main._flat(f[0]))
			best = k
	if best == "" and main.zone_at(p) >= 1:
		for i in main._trees_near(p, 5.0):
			var k := "b%d" % i
			if main.t_state[i] == 0 and not k in zuletzt and i != main.stur.baum and p.distance_to(main.tree_pos(i)) < bd:
				bd = p.distance_to(main.tree_pos(i))
				best = k
	return best


## Vorderseite einer Station: dort, wo ein Strahl von vorn auf sie trifft. Leer = steht noch nicht
func front(k: String) -> Array:
	if fronten.has(k):
		return fronten[k]
	var o: Vector3 = LP.ort(k)
	var v := Basis(Vector3.UP, LP.dreh(k)) * Vector3(0, 0, -1)
	var raum: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var wir: Array[RID] = []
	for p in main.players_node.get_children():
		wir.append(p.get_rid())
	var tief := float(LP.PLAN[k][4]) * 0.5
	var best := -tief * 0.35       # weiter hinten wäre es die Rückwand einer offenen Halle
	for x in [0.0, 1.3, -1.3, 2.6, -2.6]:   # in der Mitte ist oft eine offene Tür
		for y in [1.5, 1.0, 0.7]:
			var h: Vector3 = o + Vector3(0, y, 0) + v.rotated(Vector3.UP, PI / 2) * x
			var t := raum.intersect_ray(PhysicsRayQueryParameters3D.create(h + v * (tief + 2.5), h - v * tief * 0.4, 1, wir))
			if t.is_empty() or absf(t.normal.y) > 0.5:
				continue
			var gut: float = v.dot(t.position - o) - absf(x) * 0.15 + (0.1 if y > 0.8 else 0.0)
			if k in str(t.collider.get_path()):   # nicht das Schild davor, sondern das Ding selbst
				gut += 4.0
			if gut > best:
				best = gut
				fronten[k] = [t.position, main._flat(t.normal).normalized()]
	if fronten.has(k):
		return fronten[k]
	fronten[k] = []                # steht noch nicht: in 20 Sekunden wieder nachsehen
	return []


@rpc("any_peer", "call_local", "unreliable_ordered")
func sagt_fx(k: String, z: int) -> void:
	if headless or not heute("redet") or z < 0:
		return
	if k == "axt" or k.begins_with("w") or k == "froh":
		_axt_sagt(main._player(main._sender()), k, z)
		return
	var o := Vector3.ZERO
	var n := Vector3.ZERO
	var text := ""
	var gr := 1.0
	if k.begins_with("b") and k.substr(1).is_valid_int():
		var i := k.substr(1).to_int()
		var wer = main._player(main._sender())
		if i < 0 or i >= main.t_state.size() or main.t_state[i] != 0 or wer == null or ich_ab(main.tree_pos(i)) > 25.0:
			return
		n = (main._flat(wer.global_position) - main.tree_pos(i)).normalized()
		o = main.tree_pos(i) + n * main.tree_r(i) * 0.98 + Vector3(0, minf(1.55, main.tree_h(i) * 0.6), 0)
		gr = clampf(main.tree_r(i) * 1.6, 0.45, 1.2)
		text = BAUM[z % BAUM.size()]
	elif DINGE.has(k):
		var f := front(k)
		if f.is_empty() or ich_ab(f[0]) > 30.0:
			return
		o = f[0]
		n = f[1]
		text = DINGE[k][z % DINGE[k].size()]
	else:
		return
	var g := _gesicht(k, o, n, gr)
	g.bis = uhr + 2.2 + text.length() * 0.055
	rede(g.n, 0.55, text, 2.0 + text.length() * 0.055)
	ton(["st_ohh", "st_hmpf", "st_kicher", "creak"][z % 4], o, -8.0, 0.8 + 0.1 * (z % 5))


func _gesicht(k: String, o: Vector3, n: Vector3, gr: float) -> Dictionary:
	if gesichter.has(k):
		return gesichter[k]
	if gesichter.size() >= 4:
		_ab(gesichter.keys()[0])
	var g := Node3D.new()
	g.set_meta("darf_rein", true)
	g.set_meta("stimme", [STIMMEN[absi(hash(k)) % STIMMEN.size()], 0.85 + 0.05 * (absi(hash(k)) % 7)])
	main.add_child(g)
	g.global_position = o
	g.global_basis = Basis.looking_at(n, Vector3.UP)
	var d := {"n": g, "augen": [], "brauen": [], "mund": null, "bis": 0.0, "phase": randf() * 5.0}
	for q in [-0.24, 0.24]:
		d.augen.append(neu219("RdAuge", g, Vector3(q, 0.16, 0)))
		d.brauen.append(neu219("RdBraue", g, Vector3(q, 0.42, 0)))
	d.mund = neu219("RdMund", g, Vector3(0, -0.24, 0))
	plopp(g, gr, 0.35)
	main.play_sfx("pop", o, -6.0, 1.2)
	gesichter[k] = d
	return d


func _ab(k: String) -> void:
	var d: Dictionary = gesichter[k]
	gesichter.erase(k)
	if is_instance_valid(d.n):
		fort(d.n)


func _gesichter() -> void:
	for k in gesichter.keys():
		var d: Dictionary = gesichter[k]
		if not is_instance_valid(d.n) or uhr > d.bis + 2.5 or k.begins_with("b") and main.t_state[k.substr(1).to_int()] != 0:
			_ab(k)
			continue
		var redet: bool = uhr < d.bis
		d.mund.scale.y = 0.35 + 0.75 * absf(sin(uhr * 11.0 + d.phase)) if redet else 0.25
		var zu := fmod(uhr + d.phase, 3.1) < 0.12
		for i in 2:
			d.augen[i].scale.y = 0.12 if zu else 1.0
			d.augen[i].rotation.y = 0.3 * sin(uhr * 1.3 + d.phase)
			d.brauen[i].position.y = 0.42 + (0.07 * absf(sin(uhr * 5.0 + i)) if redet else 0.0)
			d.brauen[i].rotation.z = (0.25 if i == 0 else -0.25) * sin(uhr * 0.9 + d.phase)


# ---------------------------------------------------------------- Die Axt

## Die Axt in der Hand, so wie man sie gerade sieht
func _axt(p: Node3D) -> Node3D:
	return p.vtool if p == main.local_player and p.first_person and p.vtool else p.tool_pivot


func _axt_sagt(p: Node3D, k: String, z: int) -> void:
	if p == null or p != main.local_player and p.global_position.distance_to(main.local_player.global_position) > 22.0:
		return
	var text := FROH
	if k == "axt":
		text = MECKER[z % MECKER.size()]
	elif k != "froh":
		var i := clampi(k.substr(1).to_int(), 0, WUNSCH.size() - 1)
		text = WUNSCH[i][1 if z == 0 else 3]
	var an := _axt(p)
	var g: Node3D = an.get_node_or_null("AxtGesicht")
	if g == null:
		g = Node3D.new()
		g.name = "AxtGesicht"
		g.set_meta("stimme", ["oma", 1.4])
		an.add_child(g)
		for s in [-1.0, 1.0]:
			for q in [-0.05, -0.17]:
				var a := neu219("RdAuge", g, Vector3(s * 0.055, 0.72, q), 0.3)
				a.rotation.y = -s * PI / 2
	g.visible = true
	rede(g, 1.1, text, 2.4 + text.length() * 0.05)
	g.get_meta("fig").blase.position = Vector3(0, 1.1, -1.05) if an == p.vtool else Vector3(0, 0.9, -0.7)
	g.get_meta("fig").blase.no_depth_test = true
	ton("st_hmpf", an.global_position, -9.0, 1.7)
	if k == "froh":
		for i in 9:
			in_sek(i * 0.2, func(): ton("marimba", an.global_position, -4.0, pow(2.0, [0, 4, 7, 12, 7, 4, 7, 12, 16][i] / 12.0)))
		main.confetti_at(p.global_position + p.global_basis.x * 0.8 + Vector3(0, 1.0, 0))


## Sind die Augen auf der Axt noch von gestern?
func _augen_weg() -> void:
	for p in main.players_node.get_children():
		for a in [p.tool_pivot, p.vtool]:
			if a and a.has_node("AxtGesicht"):
				a.get_node("AxtGesicht").visible = false


func _wuensche(delta: float) -> void:
	if axt_tag != tag():
		axt_tag = tag()
		liste = range(WUNSCH.size())
		liste.shuffle()
		liste.resize(3)
		stufe = 0
		zaehler = 0.0
		sag_t = 7.0
	if stufe >= 3:
		return
	var lp = main.local_player
	var w: Array = WUNSCH[liste[stufe]]
	var steigt: bool = lp.velocity.y > 2.0
	match w[0]:
		"sprung":
			if steigt and not in_luft:
				zaehler += 1.0
		"pause":
			zaehler = 0.0 if lp.chopping else zaehler + (delta if sag_t < 26.0 else 0.0)   # erst, wenn sie es gesagt hat
		"renn":
			if Vector2(lp.velocity.x, lp.velocity.z).length() > lp.WALK + 0.6 and lp.ride_t < 0.0:
				zaehler += delta
		"freund":
			if sag_t < 26.0 and gesichter.values().any(func(d): return is_instance_valid(d.n) and lp.global_position.distance_to(d.n.global_position) < 5.0):
				zaehler = 1.0
	in_luft = steigt
	sag_t -= delta
	if zaehler >= float(w[2]) and sag_t < 26.0:
		sagt_fx.rpc("w%d" % liste[stufe], 1)
		stufe += 1
		zaehler = 0.0
		sag_t = 5.5
		if stufe >= 3:
			in_sek(4.5, func(): req_froh.rpc_id(1))
	elif sag_t < 0.0 and main.overlay_kind == "":
		sag_t = 30.0
		if randf() < 0.3 and zaehler > 0.0:
			sagt_fx.rpc("axt", randi() % 50)
		else:
			sagt_fx.rpc("w%d" % liste[stufe], 0)
			main.notify_local(tr("Deine Axt sagt (%d von 3): %s") % [stufe + 1, tr(w[1])])


## sondertag.kerb_hieb: jeder eigene Hieb an einem Baum
func hieb(crit: bool) -> void:
	if stufe < 3 and not liste.is_empty() and WUNSCH[liste[stufe]][0] == "weich" and crit:
		zaehler += 1.0


## Host: alle drei Wünsche erfüllt
@rpc("any_peer", "call_local", "reliable")
func req_froh() -> void:
	var s: int = main._sender()
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or str(fk.sondertag.st().get("art", "")) != "redet" or not fk.heute_frei(s, "axt219", 1):
		return
	merke("axt", main._pname(s), int(stand("axt").get(main._pname(s), 0)) + 1)
	lohn(s, "axt219", 5.0, "Deine Axt ist zufrieden. Das gab es noch nie!")
	main._send_team(0, "Die Axt von %s singt! Sie ist zum ersten Mal zufrieden." % main._pname(s))
	froh_fx.rpc(s)


@rpc("authority", "call_local", "reliable")
func froh_fx(s: int) -> void:
	if not headless and main._player(s):
		_axt_sagt(main._player(s), "froh", 0)


func selbsttest() -> Array:
	var f := []
	for k in DINGE:
		if not LP.PLAN.has(k):
			f.append("redetag: %s steht nicht im Lagerplan" % k)
	var da := DINGE.keys().filter(func(k): return LP.PLAN.has(k) and not front(k).is_empty())
	print("REDETAG %d von %d Dingen haben eine Vorderseite: %s" % [da.size(), DINGE.size(), da])
	if da.is_empty():
		f.append("redetag: nichts im Camp kann reden")
	fronten.clear()
	var merk := [main.prog.get("verr219"), main.prog.get("sondertag"), main.prog.get("tag_limit"), main.money, liste, stufe, axt_tag, zaehler, sag_t, main.local_player.velocity]
	main.prog["sondertag"] = {"tag": tag(), "art": "redet", "vor": 0}
	axt_tag = tag()
	liste = [0, 4, 2]
	stufe = 0
	zaehler = 0.0
	sag_t = 20.0
	for i in 3:
		main.local_player.velocity = Vector3(0, 5, 0)
		_wuensche(0.1)
		main.local_player.velocity = Vector3.ZERO
		_wuensche(0.1)
	if stufe != 1:
		f.append("redetag: Springen zählt nicht (%d, %f)" % [stufe, zaehler])
	for i in 3:
		hieb(false)
		hieb(true)
	_wuensche(0.1)
	if stufe != 2:
		f.append("redetag: weiche Stelle zählt nicht")
	var g: float = main.money
	req_froh()
	req_froh()
	if int(stand("axt").get(main._pname(1), 0)) != 1 or main.money <= g:
		f.append("redetag: Lohn %s" % [stand("axt")])
	for i in 3:
		var k: String = ["verr219", "sondertag", "tag_limit"][i]
		if merk[i] == null:
			main.prog.erase(k)
		else:
			main.prog[k] = merk[i]
	main.money = merk[3]
	liste = merk[4]
	stufe = merk[5]
	axt_tag = merk[6]
	zaehler = merk[7]
	sag_t = merk[8]
	main.local_player.velocity = merk[9]
	return f


func posen() -> void:
	for k in ["truhe", "Kleiderschrank", "baum"]:
		main.shot_posen.append(["redetag_" + k, func():
			main.prog["sondertag"] = {"tag": tag(), "art": "redet", "vor": 0}
			fk.sondertag.acc = 0.0
			main.day_time = 0.45
			var o := Vector3.ZERO
			var n := Vector3.ZERO
			var s: String = k
			if k == "baum":
				o = fk.stumpf.wegstelle(1)
				var nahe: Array = main._trees_near(o, 16.0)
				nahe.sort_custom(func(a, b): return main.tree_pos(a).distance_to(o) < main.tree_pos(b).distance_to(o))
				var i: int = nahe[0]
				s = "b%d" % i
				n = (o - main.tree_pos(i)).normalized()
				o = main.tree_pos(i) + n * main.tree_r(i)
			else:
				o = main._flat(front(k)[0])
				n = front(k)[1]
			main._pose(o + n * 3.6 + Vector3(0, 0.1, 0) + n.rotated(Vector3.UP, PI / 2) * 0.8, o, 0.0)
			await get_tree().create_timer(2.2).timeout
			still = 99.0
			sagt_fx(s, 1)
			sagt_fx("w0", 0)
			await get_tree().create_timer(1.4).timeout])
