extends "res://einfallort.gd"
## Runde 196 Idee C "Radio Wald schickt euch zurück": alle paar Camp-Tage passiert an einem Ort, den ihr längst kennt, einmal etwas Neues.
## Kasimir gibt im Radio (waldradio.gd) erst ein Rätsel auf. Hört ihr noch einmal zu, sagt er mehr und der bunte Vogel fliegt vor.
## Wer hilft, bekommt einmal ein kleines Dankeschön, und an dem Ort bleibt für immer etwas stehen. Jede Geschichte gibt es nur einmal.
## Host entscheidet. main.prog.spur {t: Tag der letzten, a: {n, h: so oft gehört, o: [x, z, Drehung], q: [[x, z]], s: [je Teil]}, da: {Nummer: [x, z, Drehung]}}

const PLATZ := AABB()
const TAGE := 3                # frühestens nach so vielen Camp-Tagen kommt die nächste
const SPAETER := 2             # nur Orte, die mindestens so viele Zonen zurückliegen
const LOHN := 15.0
const SICHT := 110.0
const D := "dorf199"
const SP := "spaetzonen"
## [Zone, Art, Rätsel, klarer Satz, Aufforderung, was am Ende gesagt wird, [Sprüche danach], Anzahl]
const GESCHICHTEN := [
	[3, "tanz", "An einem Ort, an dem es klappert, übt jemand heimlich Tanzschritte.", "Die Affen-Tanzschule steht bei Klapper-Klaus in Zone 3. Ihnen fehlt noch jemand mit Rhythmus!",
		"[E] Jetzt mittanzen!", "Du hast es im Blut! Ab heute üben wir jeden Tag.", ["Eins, zwei, drei, Hüpfer!", "Klaus tanzt auch. Nur sehr, sehr langsam.", "Mein linker Fuß ist schneller als der rechte."], 4],
	[5, "folgen", "Drei Ferkel haben etwas Gelbes gerochen. Etwas sehr, sehr Großes und Gelbes.", "Die drei Ferkel wollen zum Bananenschiff in Zone 5. Allein finden sie nie hin.",
		"[E] Komm mit, kleines Ferkel", "Grunz! So eine große Banane! Wir ziehen hier ein.", ["Grunz! Morgen fangen wir an zu essen.", "Schmatz. Nur mal kosten.", "Wir passen auf die Banane auf. Ganz bestimmt."], 3],
	[6, "suchen", "Wo jemand sehr schlecht eingeparkt hat, schimpft heute ein Papagei.", "Der Papagei wartet beim Schiff im Baum in Zone 6. Ihm fehlen drei Flaschen mit Post.",
		"[E] Flasche aufheben", "Krah! Meine Post! Ab heute wohne ich hier und lese vor.", ["Krah! In dem Brief steht: Hier spricht der Kapitän, wo ist mein Schiff?", "Krah! Der hier ist nur eine Einkaufsliste.", "Krah! Liebe Oma, der Wald ist sehr groß."], 3],
	[8, "folgen", "Drei Enten wollen rutschen. Eine hat Angst. Es ist die dickste.", "Die drei Enten wollen zur Wilden Stammrutsche in Zone 8. Nehmt sie an die Hand. Also, an den Flügel.",
		"[E] Komm mit, kleine Ente", "Schnatter! Das war das Beste, was wir je gemacht haben. Nochmal!", ["Schnatter! Ich rutsche nur noch mit Schwimmring.", "Quak. Falscher Text. Schnatter!", "Wer zuletzt rutscht, ist eine lahme Ente."], 3],
	[11, "pflegen", "Neben einem Berg, der schnarcht, liegt etwas Rundes. Es ist warm, und es wackelt.", "Bei Schildkröte Trude in Zone 11 liegt ein Ei in einem Nest. Streichelt es, dann passiert etwas.",
		"[E] Das Ei streicheln", "Piep? Bist du mein Berg?", ["Piep! Ich bin schon so groß wie ein Pilz.", "Wenn ich groß bin, trage ich auch Leute.", "Ich übe schnarchen. Hör mal: Chrrr."], 4],
	[12, "suchen", "Ein großer Vogel im Wald hat ein kleines Geschwisterchen. Es liegt nur leider in Teilen herum.", "Bei der Großen Kuckucksuhr in Zone 12 steht eine kleine Uhr. Ihr fehlen drei Zahnräder.",
		"[E] Zahnrad aufheben", "Kuckuck! Hihi. Ich gehe drei Minuten vor!", ["Kuckuck! Es ist genau jetzt.", "Kuckuck! Mein großer Bruder schläft beim Ticken ein.", "Kuckuck! Tick kommt vor Tack. Das habe ich gelernt."], 3],
	[17, "pflegen", "Wo ein alter Baum flüstert, flüstert neuerdings noch jemand. Viel leiser.", "Beim Flüster-Baum in Zone 17 wächst ein ganz kleiner Baum. Er hat großen Durst.",
		"[E] Den kleinen Baum gießen", "Danke. Ich bin jetzt größer als ein Eichhörnchen.", ["Pssst. Ich lerne gerade flüstern.", "Der große Baum schnarcht nachts. Sag es keinem.", "Heute hat ein Käfer auf mir gesessen. Ein echter Käfer!"], 4]]
const TAKT := 2.2              # alle so viele Sekunden springen die Affen
const TREFFER := 0.45
const PFLEGE_S := 3.0
const KLANG := ["pop", "grunz", "bird", "schnatter", "kueken", "klingel", "raschel"]

var gebaut := {}               # Nummer -> {n, sig, f: {Teile}, fertig, spruch}
var tick := 0.0
var such_ms := 0               # Host: vorher sucht er keinen Platz
var pflege_t := -INF           # Host: wann zuletzt gestreichelt oder gegossen
var getanzt := 0               # in diesem Takt schon gedrückt
var lauf_p := {}               # Teil -> Vector3: wo Ferkel und Enten gerade gehen


func _init() -> void:
	pass


func st() -> Dictionary:
	return main.prog.get("spur", {})


func akt() -> Dictionary:
	return st().get("a", {})


func offen() -> bool:
	return not st().is_empty()


# ---------------------------------------------------------------- Für Radio Wald

## Was Kasimir heute darüber sagt ([] = gerade ist nichts los)
func radio() -> Array:
	if akt().is_empty():
		return []
	var g: Array = GESCHICHTEN[int(akt().n)]
	return ["Und jetzt ein Rätsel aus dem Wald!", g[2]] if int(akt().get("h", 0)) == 0 else ["Hat noch keiner das Rätsel gelöst? Dann sage ich etwas mehr.", g[3]]


## Host: die Sendung ist gelaufen. Ab jetzt ist an dem Ort etwas los
func gehoert() -> void:
	if akt().is_empty():
		return
	main.prog.spur.a["h"] = int(akt().get("h", 0)) + 1
	main.sync_prog.rpc(main.prog)
	if int(akt().h) > 1:
		vogel_fx.rpc()


@rpc("authority", "call_local", "reliable")
func vogel_fx() -> void:
	if headless or akt().is_empty() or not fk.nah(fk.waldradio.node, 45.0):
		return
	await get_tree().create_timer(14.0).timeout  # erst soll Kasimir ausreden
	if main.in_game and not akt().is_empty():
		fk.wegvogel.zeig(_p(akt().o))


# ---------------------------------------------------------------- Host

static func _p(a: Array) -> Vector3:
	return Vector3(float(a[0]), 0, float(a[1]))


func moeglich() -> Array:
	var da: Dictionary = st().get("da", {})
	return range(GESCHICHTEN.size()).filter(func(i):
		var z: int = GESCHICHTEN[i][0]
		return not da.has(str(i)) and int(main.unlocked_zone) >= z + SPAETER and main.draussen.spaet.entdeckt(z))


func _host() -> void:
	if not akt().is_empty():
		_folgen_pruefen()
		return
	var tag: int = main.draussen.klima.tage()
	if not fk.waldradio.node.visible or tag < int(st().get("t", -99)) + TAGE:
		return
	var l := moeglich()
	if not l.is_empty() and Time.get_ticks_msec() > such_ms:
		such_ms = Time.get_ticks_msec() + 15000  # gerade alles zugewachsen: nicht jede Sekunde neu suchen
		_neu(l.pick_random())


func _neu(i: int) -> void:
	var g: Array = GESCHICHTEN[i]
	var mitte: Vector3 = main.draussen.spaet.ort(g[0]).p
	var r: float = main.draussen.spaet.DINGE[g[0]][2]
	var o := stelle(mitte, r + 3.0, r + 16.0, 2.0)
	if o == Vector3.INF:  # dicht bewachsen: etwas weiter weg oder enger
		o = stelle(mitte, r + 3.0, r + 32.0, 1.5)
	if o == Vector3.INF:
		return
	var q := []
	if g[1] in ["suchen", "folgen"]:
		for v in 40:
			var p := stelle(o, 9.0, 20.0, 0.8)
			if p != Vector3.INF and q.all(func(x): return _p(x).distance_to(p) > 5.0):
				q.append([snappedf(p.x, 0.1), snappedf(p.z, 0.1)])
			if q.size() == g[7]:
				break
		if q.size() < g[7]:
			return
	var zu: Vector3 = main.draussen.spaet.ort(g[0]).weg - o
	var s := []
	s.resize(g[7])
	s.fill(0)
	var d: Dictionary = st().duplicate(true)
	d["a"] = {"n": i, "h": 0, "o": [snappedf(o.x, 0.1), snappedf(o.z, 0.1), snappedf(atan2(-zu.x, -zu.z), 0.01)], "q": q, "s": s}
	main.prog["spur"] = d
	main.sync_prog.rpc(main.prog)


## Wer ein Tier führt und am Ziel ist, bringt es hin. Ist er weg, setzt es sich wieder hin (-1 = angekommen)
func _folgen_pruefen() -> void:
	if GESCHICHTEN[int(akt().n)][1] != "folgen":
		return
	var neu := false
	for k in akt().s.size():
		var wer := int(akt().s[k])
		if wer <= 0:
			continue
		var p: Node3D = main._player(wer)
		if p == null or main._flat(p.global_position).distance_to(_p(akt().o)) > 60.0:
			akt().s[k] = 0
			neu = true
		elif main._flat(p.global_position).distance_to(_p(akt().o)) < 4.5:
			akt().s[k] = -1
			neu = true
	if neu:
		_weiter(1)


func _weiter(s: int) -> void:
	var a := akt()
	if not a.s.all(func(x): return int(x) == -1):
		main.sync_prog.rpc(main.prog)
		return
	var nr_ := int(a.n)
	var d: Dictionary = st().duplicate(true)
	d.erase("a")
	d["t"] = main.draussen.klima.tage()
	d["da"] = d.get("da", {})
	d.da[str(nr_)] = a.o
	main.prog["spur"] = d
	var geld: float = fk.preis(LOHN)
	main.money += geld
	main._send_team(0, "%s hat ein Rätsel von Radio Wald gelöst! +%s Geld" % [main._pname(s), main.fmt(geld)])
	main.sync_prog.rpc(main.prog)
	fertig_fx.rpc(nr_)


@rpc("any_peer", "call_local", "reliable")
func req(k: int) -> void:
	if not multiplayer.is_server() or akt().is_empty() or int(akt().get("h", 0)) < 1:
		return
	var s: int = main._sender()
	var a := akt()
	if k < 0 or k >= a.s.size() or main._player(s) == null:
		return
	var hin: Vector3 = _p(a.o)
	match GESCHICHTEN[int(a.n)][1]:
		"suchen", "folgen":
			hin = _p(a.q[k])
			if int(a.s[k]) != 0:
				return
		_:
			k = a.s.find_custom(func(x): return int(x) == 0)
			var jetzt := Time.get_ticks_msec() * 0.001
			if k < 0 or jetzt - pflege_t < 1.0:
				return
			pflege_t = jetzt
	if main._flat(main._player(s).global_position).distance_to(hin) > 6.5:
		return
	a.s[k] = s if GESCHICHTEN[int(a.n)][1] == "folgen" else -1
	tat_fx.rpc(int(a.n), k)
	_weiter(s)


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func tat_fx(i: int, k: int) -> void:
	if headless or akt().is_empty() or not gebaut.has(i):
		return
	var o: Vector3 = _p(akt().q[k]) if not akt().q.is_empty() else _p(akt().o)
	main.play_sfx(KLANG[i], o, 0.0, 1.0 + k * 0.1)
	main.chips(o + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.4), 12)
	gebaut[i]["hopp"] = 1.0


@rpc("authority", "call_local", "reliable")
func fertig_fx(i: int) -> void:
	if headless or not st().get("da", {}).has(str(i)):
		return
	var o: Vector3 = _p(st().da[str(i)])
	if main.local_player == null or main.local_player.global_position.distance_to(o) > 60.0:
		return
	main.confetti_at(o + Vector3(0, 2.0, 0))
	main.play_sfx("fanfare", o, -4.0)
	_stellen()
	if gebaut.has(i):
		sagt(gebaut[i], gebaut[i].hoch, GESCHICHTEN[i][5], 5.0)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.draussen == null:
		return
	tick -= delta
	if tick <= 0.0:
		tick = 1.0
		if multiplayer.is_server():
			_host()
		if not headless:
			_stellen()
	if headless:
		return
	for i in gebaut:
		if fk.nah(gebaut[i].n, 50.0):
			_bewegen(i, gebaut[i], delta)


## Steht hier etwas im Weg von Gras, Büschen und neuen Häusern? (funktionen.frei_halten, musikanten._frei)
func frei(p: Vector3, r := 1.6) -> bool:
	return (st().get("da", {}).values() + ([akt().o] if not akt().is_empty() else [])).any(func(e): return Vector2(p.x - float(e[0]), p.z - float(e[1])).length() < r)


## Was in der Nähe ist, wird gebaut, alles andere verschwindet
func _stellen() -> void:
	var soll := {}
	for k in st().get("da", {}):
		soll[int(k)] = st().da[k]
	if not akt().is_empty() and int(akt().get("h", 0)) > 0:
		soll[int(akt().n)] = akt().o
	for i in gebaut.keys():
		if not soll.has(i) or not fk.nah(gebaut[i].n, SICHT + 25.0):
			gebaut[i].n.queue_free()
			gebaut.erase(i)
	for i in soll:
		if main.local_player == null or main._flat(main.local_player.global_position).distance_to(_p(soll[i])) > SICHT:
			continue
		var fertig: bool = st().get("da", {}).has(str(i))
		var sig := "da" if fertig else str(akt().s)
		if gebaut.has(i) and gebaut[i].fertig != fertig:
			gebaut[i].n.queue_free()
			gebaut.erase(i)
		if not gebaut.has(i):
			gebaut[i] = _bauen_eins(i, soll[i], fertig)
		if gebaut[i].sig != sig:
			gebaut[i].sig = sig
			_zeigen(i, gebaut[i])


func _bauen_eins(i: int, o: Array, fertig: bool) -> Dictionary:
	var n := Node3D.new()
	main.add_child(n)
	n.position = _p(o)
	n.rotation.y = float(o[2])
	var g := {"n": n, "sig": "", "fertig": fertig, "f": {}, "hopp": 0.0, "hoch": 1.9, "teile": [], "wort": 0}
	fk.teil(n, D, "RadioFahne", Vector3(1.7, 0, 0.6))
	match i:
		0:
			fk.teil(n, D, "TanzBoden", Vector3(0, 0, 0.3), 0.0, 1.5)
			g.f.a = FIG.bauen(main, n, "affe", Vector3(-0.62, 0.55, 0.3), 0.0, 0, "")
			g.f.b = FIG.bauen(main, n, "affe", Vector3(0.62, 0.55, 0.3), 0.0, 0, "")
			g.hoch = 2.6
		1, 3:
			for k in 3:
				var p: Vector3 = n.global_position if fertig else _p(akt().q[k])
				g.teile.append(_tier(i, n, p + (n.basis * Vector3(k * 0.9 - 0.9, 0, 0.25 * (k % 2)) if fertig else Vector3.ZERO), k))
			if i == 3:
				fk.rolle(n, 1.5, 0.06, Vector3(0, 0.03, 0.1), Color(0.35, 0.65, 0.85), 14)
			g.hoch = 1.5
		2:
			fk.kiste(n, Vector3(1.0, 0.7, 0.6), Vector3(0, 0.35, 0), Color(0.55, 0.36, 0.2))
			g.f.vogel = Node3D.new()
			g.f.vogel.position = Vector3(0, 0.98, 0)
			g.f.vogel.scale = Vector3.ONE * 1.3
			n.add_child(g.f.vogel)
			for t in ["Papagei", "PWingL", "PWingR"]:
				fk.teil(g.f.vogel, "papagei", t, main.glb_pos("res://models/papagei.glb", t))
			for k in 3:
				g.teile.append(fk.teil(n, EG, "Flasche", Vector3(k * 0.28 - 0.3, 0.7, 0.18) if fertig else n.to_local(_p(akt().q[k])) + Vector3(0, 0.12, 0), 0.0, 1.0 if fertig else 1.7))
			g.hoch = 2.4
		4:
			fk.teil(n, D, "GrossNest", Vector3.ZERO, 0.0, 1.3)
			if fertig:
				var b := Node3D.new()
				b.position = Vector3(0, 0.22, 0)
				b.scale = Vector3.ONE * 0.17
				n.add_child(b)
				fk.teil(b, SP, "TrudePanzer", Vector3.ZERO)
				g.f.kopf = fk.teil(b, SP, "TrudeKopf", Vector3(0, 1.15, -2.2), 0.0, 1.35)
				fk.teil(b, SP, "TrudeSchwanz", Vector3(0, 1.0, 2.4))
				for x in [-1.25, 1.25]:
					for z in [-1.4, 1.4]:
						fk.teil(b, SP, "TrudeBein", Vector3(x, 0.95, z))
				g.f.baby = b
			else:
				g.f.ei = fk.teil(n, D, "TrudeEi", Vector3(0, 0.16, 0), 0.0, 1.6)
			g.hoch = 1.6
		5:
			fk.rolle(n, 0.34, 0.8, Vector3(0, 0.4, 0), Color(0.42, 0.27, 0.15), 9)
			g.f.uhr = fk.teil(n, D, "KleineUhr", Vector3(0, 0.88, 0), 0.0, 1.3)
			for k in 3:
				g.teile.append(fk.teil(n, D, "ZahnRad", Vector3(k * 0.5 - 0.5, 0.35, -0.42) if fertig else n.to_local(_p(akt().q[k])) + Vector3(0, 0.35, 0), 0.0, 0.5 if fertig else 1.0))
				g.teile[k].rotation.x = PI / 2 if fertig else 0.35
			g.hoch = 3.0
		6:
			fk.rolle(n, 0.8, 0.12, Vector3(0, 0.06, 0), Color(0.36, 0.23, 0.13), 10)
			g.f.baum = fk.teil(n, "berufe", "Setzling", Vector3(0, 0.1, 0), 0.0, 0.8)
			fk.teil(n, "camp2", "Kanne", Vector3(0.95, 0, -0.35), 0.6)
			g.hoch = 3.4
	return g


func _tier(i: int, n: Node3D, p: Vector3, k: int) -> Node3D:
	var t := Node3D.new()
	n.add_child(t)
	t.global_position = p
	if i == 1:
		fk.schwein.ferkel(t, Vector3.ZERO, 1.2 + 0.15 * k)
	else:
		fk.teil(t, "auftraege", "Ente", Vector3.ZERO, 0.0, 0.9 + 0.3 * k)
	lauf_p[k] = p
	return t


## Nach jedem Schritt: was ist schon geholt, wie groß ist der Baum?
func _zeigen(i: int, g: Dictionary) -> void:
	if g.fertig:
		return
	if GESCHICHTEN[i][1] == "suchen":
		for k in g.teile.size():
			g.teile[k].visible = int(akt().s[k]) == 0


func _schritte() -> int:
	return akt().s.filter(func(x): return int(x) != 0).size() if not akt().is_empty() else 0


func _bewegen(i: int, g: Dictionary, delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	g.hopp = maxf(0.0, g.hopp - delta * 1.5)
	var hopp: float = sin(g.hopp * PI) * 0.35
	match i:
		0:
			var u := fmod(t, TAKT) / TAKT
			for a in [g.f.a, g.f.b]:
				var s: float = 1.0 if a == g.f.a else -1.0
				a.k.position.y = maxf(0.0, sin((u - 0.82) / 0.36 * PI)) * 0.55 if u > 0.82 else maxf(0.0, sin((u + 0.18) / 0.36 * PI)) * 0.55 if u < 0.18 else 0.0
				a.k.rotation.y = sin(t * TAU / TAKT) * 0.5 * s
				a.k.rotation.z = sin(t * TAU / TAKT * 2.0) * 0.12 * s
				a.arm_l.rotation.x = 1.6 + sin(t * 5.7) * 1.2
				a.arm_r.rotation.x = 1.6 - sin(t * 5.7) * 1.2
				a.kopf.rotation.z = sin(t * TAU / TAKT) * 0.25
		1, 3:
			_tiere(i, g, t, delta)
		2:
			g.f.vogel.position.y = 0.98 + absf(sin(t * 4.0)) * 0.05 + hopp
			g.f.vogel.rotation.y = sin(t * 0.8) * 0.7
			if not g.fertig:
				for k in 3:
					g.teile[k].rotation.z = 0.5 + sin(t * 2.0 + k) * 0.15
		4:
			if g.fertig:
				g.f.baby.rotation.y = sin(t * 0.4) * 0.8
				g.f.baby.position.y = 0.22 + absf(sin(t * 2.2)) * 0.04 + hopp
				g.f.kopf.rotation.y = sin(t * 1.1) * 0.5
			else:
				var w: float = 0.04 + 0.05 * _schritte()
				g.f.ei.rotation = Vector3(sin(t * 5.0) * w, 0, sin(t * 7.0 + 1.0) * w) * (1.0 if fmod(t, 3.0) < 1.2 or g.hopp > 0.0 else 0.2)
				g.f.ei.position.y = 0.16 + hopp
		5:
			g.f.uhr.rotation.z = sin(t * (3.0 if g.fertig else 0.6)) * (0.09 if g.fertig else 0.02)
			g.f.uhr.position.y = 0.88 + hopp
			for k in 3:
				if g.fertig:
					g.teile[k].rotation.y = t * (1.4 if k % 2 == 0 else -1.4)
				else:
					g.teile[k].rotation.y = t * 0.8 + k
		6:
			var soll := 3.2 if g.fertig else 0.8 + 0.5 * _schritte()
			var s := lerpf(g.f.baum.scale.x, soll, minf(1.0, delta * 2.0))
			g.f.baum.scale = Vector3.ONE * s + Vector3(0, hopp, 0)
			g.f.baum.rotation.z = sin(t * 1.3) * 0.05


## Ferkel und Enten: sitzen, laufen dem Helfer nach oder toben am Ziel herum
func _tiere(i: int, g: Dictionary, t: float, delta: float) -> void:
	for k in g.teile.size():
		var n: Node3D = g.teile[k]
		var hin: Vector3 = lauf_p.get(k, n.global_position)
		var wer := -1 if g.fertig else int(akt().s[k]) if not akt().is_empty() else -1
		if g.fertig or wer == -1:
			var w: float = t * 0.5 + k * TAU / 3.0
			hin = g.n.global_position + Vector3(cos(w), 0, sin(w)) * 1.05
		elif wer > 0 and main._player(wer):
			var p: Node3D = main._player(wer)
			var ab_: Vector3 = main._flat(n.global_position - p.global_position)
			hin = main._flat(p.global_position) + ab_.normalized() * (1.5 + k * 0.6) if ab_.length() > 1.5 + k * 0.6 else n.global_position
			lauf_p[k] = n.global_position
		else:
			hin = _p(akt().q[k]) if not akt().is_empty() else hin
		var weg_: Vector3 = main._flat(hin - n.global_position)
		var weit := minf(weg_.length(), delta * (8.0 if wer > 0 else 2.0))
		if weg_.length() > 0.03:
			n.global_position += weg_.normalized() * weit
			n.global_rotation.y = lerp_angle(n.global_rotation.y, atan2(-weg_.x, -weg_.z), minf(1.0, delta * 8.0))
		var laeuft := weg_.length() > 0.1
		n.position.y = absf(sin(t * (11.0 if laeuft else 2.5) + k)) * (0.14 if laeuft else 0.04) + (0.06 if i == 3 and wer == -1 else 0.0)
		n.rotation.z = sin(t * 11.0 + k) * 0.1 if laeuft else 0.0


# ---------------------------------------------------------------- [E]

## Gerade jetzt springen die Affen
func im_takt() -> bool:
	var u := fmod(Time.get_ticks_msec() * 0.001, TAKT)
	return u < TREFFER * 0.6 or u > TAKT - TREFFER


func target(_p_: Vector3) -> Array:
	for i in gebaut:
		var g: Dictionary = gebaut[i]
		if not fk.nah(g.n, 26.0):
			continue
		if g.fertig:
			if fk.schaut(g.n.global_position + Vector3(0, 1.0, 0), 4.2, 0.82):
				return ["spruch", i]
		elif GESCHICHTEN[i][1] in ["suchen", "folgen"]:
			for k in g.teile.size():
				if not akt().is_empty() and int(akt().s[k]) == 0 and fk.schaut(g.teile[k].global_position + Vector3(0, 0.4, 0), 3.6, 0.78):
					return ["tun", i, k]
			if fk.schaut(g.n.global_position + Vector3(0, 1.0, 0), 4.0, 0.84):
				return ["wo", i]
		elif fk.schaut(g.n.global_position + Vector3(0, 0.9, 0), 4.6, 0.8):
			return ["tun", i, 0]
	return []


func prompt(t: Array) -> String:
	if t[0] == "spruch":
		return "[E] Hallo sagen"
	if t[0] == "wo":
		return "Es fehlen noch %d. Such in der Nähe!" % (GESCHICHTEN[t[1]][7] - _schritte())
	if t[1] == 0 and not im_takt():
		return "Warte, bis die Affen hüpfen ..."
	return GESCHICHTEN[t[1]][4]


func use(t: Array) -> void:
	if t[0] == "spruch":
		var g: Dictionary = gebaut[t[1]]
		g.hopp = 1.0
		sagt(g, g.hoch, GESCHICHTEN[t[1]][6][g.wort % 3], 4.0)
		g.wort += 1
		main.play_sfx(KLANG[t[1]], g.n.global_position, -2.0)
	elif t[0] == "tun":
		if t[1] == 0:
			var jetzt := int(Time.get_ticks_msec() * 0.001 / TAKT + 0.5)
			if not im_takt() or jetzt == getanzt:
				main.play_sfx("quiek", gebaut[0].n.global_position, -8.0)
				return
			getanzt = jetzt
		req.rpc_id(1, t[2])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := [main.prog.get("spur"), main.unlocked_zone, main.prog.get("spaet", {}).duplicate(true), main.money, main.local_player.global_position]
	main.prog["spur"] = {}
	main.unlocked_zone = 25
	main.prog["spaet"] = {"e": {}}
	if not moeglich().is_empty():
		f.append("radiospur: schickt an Orte, die keiner kennt")
	for g in GESCHICHTEN:
		main.prog.spaet.e[str(g[0])] = 1
		if g[6].size() != 3 or not main.draussen.spaet.DINGE.has(g[0]):
			f.append("radiospur Zeile %d" % g[0])
	main.unlocked_zone = 6
	if moeglich() != [0]:
		f.append("radiospur: Orte sind nicht alt genug %s" % str(moeglich()))
	main.unlocked_zone = 25
	for i in GESCHICHTEN.size():
		for v in 5:
			if akt().is_empty():
				_neu(i)
		if akt().is_empty():
			f.append("radiospur: kein Platz in Zone %d" % GESCHICHTEN[i][0])
			continue
		main.local_player.global_position = _p(akt().o)
		req(0)
		if _schritte() != 0:
			f.append("radiospur: geht schon vor dem Radio")
		if radio()[1] != GESCHICHTEN[i][2]:
			f.append("radiospur: Rätsel fehlt")
		gehoert()
		if radio()[1] != GESCHICHTEN[i][3]:
			f.append("radiospur: zweiter Hinweis fehlt")
		var geld: float = main.money
		for k in GESCHICHTEN[i][7]:
			if akt().is_empty():
				break
			main.local_player.global_position = _p(akt().q[k]) if not akt().q.is_empty() else _p(akt().o)
			pflege_t = -INF
			req(k)
			if not akt().is_empty() and GESCHICHTEN[i][1] == "folgen":
				main.local_player.global_position = _p(akt().o)
				_folgen_pruefen()
		if not akt().is_empty() or not st().get("da", {}).has(str(i)) or main.money <= geld:
			f.append("radiospur %d wird nicht fertig %s" % [i, str(st())])
			main.prog["spur"] = {"da": st().get("da", {})}
	if not moeglich().is_empty():
		f.append("radiospur: kommt zweimal")
	if alt[0] == null:
		main.prog.erase("spur")
	else:
		main.prog["spur"] = alt[0]
	main.unlocked_zone = alt[1]
	main.prog["spaet"] = alt[2]
	main.money = alt[3]
	main.local_player.global_position = alt[4]
	return f


func posen() -> void:
	var ma = main
	for i in GESCHICHTEN.size():
		for fertig in [false, true]:
			if fertig and not i in [0, 4, 6]:
				continue
			ma.shot_posen.append(["radiospur_%d%s" % [i, "_da" if fertig else ""], func():
				ma.day_time = 0.45
				ma.unlocked_zone = 20
				ma.prog["spur"] = {}
				for v in 5:
					if akt().is_empty():
						_neu(i)
				ma.prog.spur.a["h"] = 1
				if GESCHICHTEN[i][1] in ["suchen", "folgen"]:  # fürs Bild liegen alle Teile dicht beim Ort
					for k in 3:
						var p: Vector3 = _p(akt().o) + Basis(Vector3.UP, float(akt().o[2])) * Vector3(k * 1.3 - 1.9, 0, -1.6)
						akt().q[k] = [p.x, p.z]
				if fertig:
					ma.prog["spur"] = {"da": {str(i): akt().o}}
				var o: Array = ma.prog.spur.da[str(i)] if fertig else akt().o
				var xf := Transform3D(Basis(Vector3.UP, float(o[2])), _p(o))
				ma._pose(xf * Vector3(0.8, 0.2, -5.2), xf * Vector3(0, 0.9, 0), 0.0)
				await get_tree().create_timer(1.5).timeout
				_stellen()
				if fertig:
					use(["spruch", i])
				await get_tree().create_timer(1.6).timeout])
