extends Node
## Update 199: zehn Wächter-Arten statt immer desselben Kampfs. Jede hat ihren Körper (art/waechterarten.py), ihren Trick und eine Lösung,
## die man sieht. Während des Tricks trifft der Stamm nur zu 15 % (waechter.SCHILD_MULT). Ist er gelöst, schaut der Wächter kurz verdutzt
## und die Hiebe zählen mehr, damit der Kampf so lange dauert wie früher. Nach 25 s hat er von allein keine Lust mehr.
## Der Host rechnet, alle zeigen dasselbe, wer dazukommt, bekommt den Stand. Der Wurzelkönig bleibt bei waechter.gd (Knoten).

const GLB := "res://models/waechterarten.glb"
## Zone, in der er steht -> Arten. Nie zweimal hintereinander dieselbe, ab Zone 20 mischt jeder zwei Tricks (Körper von der ersten)
const PLAN := {2: ["wurzel"], 3: ["panzer"], 4: ["trommel"], 5: ["eicheln"], 6: ["starr"], 7: ["wolke"], 8: ["versteck"], 9: ["panzer"], 10: ["wurzel"],
	11: ["starr"], 12: ["sterne"], 13: ["versteck"], 14: ["eicheln"], 15: ["panzer"], 16: ["hitzkopf"], 17: ["trommel"], 18: ["lichter"], 19: ["versteck"],
	20: ["wolke", "trommel"], 21: ["versteck", "starr"], 22: ["eicheln", "panzer"], 23: ["sterne", "wolke"], 24: ["lichter", "hitzkopf"]}
const ARTEN := {  # Name, wie er zwischendurch neckt, Meldung am Anfang, deutlicher Tipp, falls es hakt
	"wurzel": {"name": "WURZELKÖNIG", "neck": ["welle", "nuss"], "an": "", "tipp": "Schlag zuerst die leuchtenden Wurzelknoten kaputt, dann den Stamm."},
	"panzer": {"name": "PANZERTRÄGER", "neck": ["welle"], "an": "Der PANZERTRÄGER hält seinen Schild vor sich und dreht sich langsam mit!", "tipp": "Lauf hinter den Panzerträger. Von hinten trifft jeder Hieb."},
	"trommel": {"name": "SCHNARCHER", "neck": ["nuss"], "an": "Der SCHNARCHER ist eingeschlafen! Um ihn herum wackeln Trommeln.", "tipp": "Spring auf jede Trommel, dann wacht der Schnarcher auf."},
	"eicheln": {"name": "HAMSTERBACKE", "neck": ["eichel"], "an": "HAMSTERBACKE lässt seine Eicheln laufen und hält den Stamm zu!", "tipp": "Fang die laufenden Eicheln. Renn einfach in sie hinein."},
	"starr": {"name": "EULENBAUM", "neck": ["puste"], "an": "Der EULENBAUM starrt euch an! Wer sich bewegt, wird weggepustet.", "tipp": "Bleibt alle kurz ganz still stehen, dann fallen dem Eulenbaum die Augen zu."},
	"wolke": {"name": "WATTEBART", "neck": ["puste"], "an": "WATTEBART hüllt sich in eine dicke Wolke! Sie dreht sich im Kreis.", "tipp": "Lauf im Kreis um Wattebart herum, dann wirbelst du die Wolke weg."},
	"versteck": {"name": "BLÜTENSCHELM", "neck": ["puste"], "an": "Der BLÜTENSCHELM hält sich die Augen zu! In einer der Knospen kichert es.", "tipp": "Schlag die Knospe auf, die wackelt und kichert."},
	"hitzkopf": {"name": "HITZKOPF", "neck": ["kohle"], "an": "Der HITZKOPF glüht vor Wut! Zum Glück stehen Wasserschalen herum.", "tipp": "Lauf durch eine Wasserschale und dann pitschnass zum Hitzkopf."},
	"lichter": {"name": "LAMPENKÖNIG", "neck": ["welle"], "an": "Der LAMPENKÖNIG knipst sein Licht aus! Nur eine Platte leuchtet noch.", "tipp": "Stell dich auf die leuchtende Platte. Dann leuchtet die nächste."},
	"sterne": {"name": "STERNENGUCKER", "neck": ["welle"], "an": "Der STERNENGUCKER lässt Sterne fallen! Goldene Kreise zeigen, wo sie landen.", "tipp": "Stell dich in einen goldenen Kreis und fang den Stern."},
}
const DAUER := 25.0
const TIPP_NACH := 9.0
const VERDUTZT_S := 6.0
const VERDUTZT_MULT := 1.6
const STILL_S := 2.5
const FALL_S := 3.2
const TROMMEL_H := 0.56
const UNEBEN := 0.6               # höher steht da ein Laster, ein Fels oder jemand

var main: Node
var w: Node                       # waechter.gd
var erzwungen: Array = []         # nur für Bilder und Prüfung
var n_trick := 0
# Stand, überall gleich (stand.rpc)
var art := ""
var id := -1
var t := 0.0
var orte: Array = []
var n := 0                        # so viel fehlt noch
var x: Array = []                 # je Art: erledigte, Winkel, nasse Spieler, Landezeiten ...
var verdutzt := 0.0
# nur Host
var tipp_da := false
var wink := {}
var still := 0.0
var ruhe := {}
var mess := 0.0
var zuletzt := {}
var weg := 0.0
var schritte := 10
var fell: Array = []             # Höhe der Trommeln, gemessen bevor jemand darauf steht
# nur Bild
var teile: Array = []
var schild_w := 0.0
var ring: Array = []


## Welche Arten stehen in dieser Zone?
func arten(z: int) -> Array:
	return erzwungen if not erzwungen.is_empty() else PLAN.get(clampi(z, 2, 24), ["wurzel"])


func titel(z: int) -> String:
	return "%s  (Wächter der Zone %d)" % [ARTEN[arten(z)[0]].name, z + 1]


func tipp(z: int) -> String:
	return ARTEN[arten(z)[0]].tipp


func laeuft() -> bool:
	return art != ""


## So dick ist der Stamm in Augenhöhe (gemessen an waechterarten.glb), bis dahin kommt man heran
func dick(z: int) -> float:
	return {"wurzel": 5.7, "panzer": 5.4, "trommel": 5.4}.get(arten(z)[0], 5.0)


## main._make_special: der ganze Körper dieser Art
func kleid(pivot: Node3D, z: int) -> void:
	var k: MeshInstance3D = main._part(pivot, main.glb_mesh(GLB, "W_" + str(arten(z)[0])), main.zonen.blick_stoff, Vector3.ZERO)
	k.name = "Koerper"


# ---------------------------------------------------------------- Host

## Statt des Wurzel-Schilds: der nächste Trick dieser Art. false = der Wurzelkönig macht es mit seinen Knoten
func start(sid: int) -> bool:
	var s: Dictionary = main.specials[sid]
	var liste := arten(int(s.zone))
	var a: String = liste[n_trick % liste.size()]
	n_trick += 1
	if a == "wurzel":
		return false
	var anz: int = clampi(main.funktionen.team.quatsch.hier(s.pos) - 1, 1, 3)  # zu zweit so viel wie allein
	var r: float = s.r
	var o := []
	var fehlt := 1 + anz
	var y := []
	match a:
		"trommel":
			o = _plaetze(s, fehlt, r + 5.0)
			fehlt = o.size()
			fell = o.map(func(p): return _boden(p, s.pos.y).y + TROMMEL_H)
		"eicheln":
			o = range(fehlt).map(func(i): return Vector3(TAU * i / fehlt + randf(), 1 if i % 2 else -1, 0))
		"panzer":
			fehlt = 2 + anz
			y = [_winkel(s, _naechster(s))]
		"wolke":
			fehlt = schritte
		"versteck":
			o = _plaetze(s, fehlt, r + 6.0)
			fehlt = 1
		"hitzkopf":
			o = _plaetze(s, 3, r + 7.0)
		"lichter":
			o = _plaetze(s, 5, r + 5.5)
			fehlt = 2 + anz
			y = [randi() % maxi(1, o.size())]
		"starr":
			fehlt = 5
	if a in ["trommel", "versteck", "hitzkopf", "lichter"] and o.size() < 2:  # so eng ist es nur mitten im Dickicht
		return false
	tipp_da = false
	wink = {}
	still = -1.6
	ruhe = {}
	mess = 0.0
	weg = 0.0
	if a == "versteck":
		var recht := randi() % o.size()
		for i in o.size():
			var kid: int = main.next_special
			main.next_special += 1
			var mx: float = main.zone_hp(maxi(1, int(s.zone))) * 0.6
			main.spawn_special.rpc(kid, "knoten", 1, o[i], mx, mx)
			if i == recht:
				y = [kid]
	stand.rpc(sid, a, 0.0, o, fehlt, y)
	sag.rpc(ARTEN[a].an)
	return true


## Freie Stellen rund um den Wächter, zuerst auf der Seite, wo jemand steht: hinter dem Stamm sucht sie keiner
func _plaetze(s: Dictionary, wie_viele: int, r: float) -> Array:
	var out := []
	var a0 := _winkel(s, _naechster(s))
	for k in wie_viele + 40:
		if out.size() >= wie_viele:
			break
		var j := k - wie_viele
		var a: float = a0 + (deg_to_rad(95.0) * (2.0 * k / (wie_viele - 1) - 1.0) if j < 0 else TAU * (j % 10) / 10.0 + (j / 10) * 0.3)
		var p: Vector3 = main._flat(s.pos) + Vector3(sin(a), 0, cos(a)) * (r + maxi(0, j / 10) * 1.5)
		if w._knoten_frei(p) and absf(main._ground_y(p, s.pos.y) - s.pos.y) < UNEBEN and not out.any(func(q): return q.distance_to(p) < 4.0):
			out.append(p)
	return out


func _leute(s: Dictionary, weit: float) -> Array:
	return main.players_node.get_children().filter(func(p): return main._flat(p.global_position).distance_to(main._flat(s.pos)) < weit)


func _naechster(s: Dictionary) -> Node3D:
	var best: Node3D = null
	for p in _leute(s, 30.0):
		if best == null or p.global_position.distance_to(s.pos) < best.global_position.distance_to(s.pos):
			best = p
	return best


func _winkel(s: Dictionary, p: Node3D) -> float:
	if p == null:
		return 0.0
	var v: Vector3 = main._flat(p.global_position) - main._flat(s.pos)
	return atan2(v.x, v.z)


func hinten(s: Dictionary, p: Node3D) -> bool:
	return absf(angle_difference(float(x[0]), _winkel(s, p))) > deg_to_rad(95.0)


## waechter.schild_mult: wie viel trifft der Stamm gerade?
func mult(wer: int) -> float:
	if art == "panzer" and wer > 0 and main.specials.has(id) and main._player(wer) and hinten(main.specials[id], main._player(wer)):
		return 1.0
	if art != "":
		return w.SCHILD_MULT
	return VERDUTZT_MULT if verdutzt > 0.0 else 1.0


## main.req_chop_special: jemand hat den Stamm getroffen
func hieb(wer: int) -> void:
	zuletzt[wer] = Time.get_ticks_msec()
	if art != "panzer" or not main.specials.has(id):
		return
	var p: Node3D = main._player(wer)
	if hinten(main.specials[id], p):
		n -= 1
		_weiter(p.global_position, "Treffer von hinten!", "bumm")
	elif randf() < 0.5:
		blitz.rpc(p.global_position, "KLONG!", "hammer")


## Ein Stück geschafft: alle sehen es, beim letzten ist der Trick vorbei
func _weiter(wo: Vector3, text: String, ton: String) -> void:
	blitz.rpc(wo, text, ton)
	if n <= 0:
		schluss(true)
	else:
		stand.rpc(id, art, t, orte, n, x)


func schluss(geschafft: bool) -> void:
	for kid in w.knoten_ids():
		main.fell_special.rpc(kid, Vector3.FORWARD)
	aus.rpc(geschafft)
	w.schild_acc = 0.0
	if geschafft:
		sag.rpc("Der Wächter schaut ganz verdutzt! Jetzt trifft jeder Hieb besonders gut.")


## Der Wächter fällt oder ist weg
func ende() -> void:
	if art != "":
		aus.rpc(false)


func host_tick(delta: float) -> void:
	if art == "":
		return
	if not main.specials.has(id) or float(main.specials[id].hp) <= 0.0:
		ende()
		return
	var s: Dictionary = main.specials[id]
	if s.has("wartet"):
		return
	var da := _leute(s, 40.0)
	if t > DAUER:
		schluss(false)
		return
	if t > TIPP_NACH and not tipp_da:
		tipp_da = true
		for p in da:
			sag.rpc_id(p.peer_id, ARTEN[art].tipp)
	match art:
		"trommel":
			for i in orte.size():
				if i in x:
					continue
				for p in da:
					if main._flat(p.global_position).distance_to(orte[i]) < 1.9 and p.global_position.y > fell[i] - 0.16:
						x.append(i)
						n -= 1
						_weiter(orte[i], "BUMM!", "conga")
						return
		"eicheln":
			for i in orte.size():
				if i in x:
					continue
				var o := eichel(s, i)
				for p in da:
					if main._flat(p.global_position).distance_to(o) < 1.7:
						x.append(i)
						n -= 1
						_weiter(o, "Gefangen!", "quiek")
						return
		"panzer":
			var ziel: Node3D = null
			for p in da:
				if ziel == null or int(zuletzt.get(p.peer_id, 0)) > int(zuletzt.get(ziel.peer_id, 0)):
					ziel = p
			if ziel:
				x[0] = rotate_toward(float(x[0]), _winkel(s, ziel), 0.45 * delta)  # so kommt man auch ohne Rennen herum
			mess -= delta
			if mess <= 0.0:
				mess = 0.2
				dreh.rpc(x[0])
		"starr":
			_starr(s, delta)
		"wolke":
			for p in _leute(s, float(s.r) + 11.0):
				var a := _winkel(s, p)
				if wink.has(p.peer_id):
					weg += minf(absf(angle_difference(wink[p.peer_id], a)), 0.3)
				wink[p.peer_id] = a
			var soll := TAU * (0.85 + 0.35 * (maxi(da.size(), 1) - 1))
			var rest := ceili(schritte * (1.0 - weg / soll))
			if rest < n:
				n = rest
				_weiter(s.pos + Vector3(0, 3, 0), "", "wusch")
		"hitzkopf":
			for p in da:
				var ort: Vector3 = main._flat(p.global_position)
				if p.peer_id in x:
					if ort.distance_to(main._flat(s.pos)) < float(s.r) + 3.8:
						x.erase(p.peer_id)
						n -= 1
						_weiter(p.global_position, "ZISCHHH!", "zisch")
						return
				elif orte.any(func(o): return o.distance_to(ort) < 1.8):
					x.append(p.peer_id)
					_weiter(p.global_position, "Pitschnass!", "platsch")
					return
		"lichter":
			for p in da:
				if main._flat(p.global_position).distance_to(orte[x[0]]) < 1.8:
					var wo: Vector3 = orte[x[0]]
					n -= 1
					x[0] = (int(x[0]) + randi_range(1, orte.size() - 1)) % orte.size()
					_weiter(wo, "PLING!", "pling")
					return
		"sterne":
			_sterne(s, da)


func _starr(s: Dictionary, delta: float) -> void:
	still += delta
	mess -= delta
	if mess > 0.0:
		return
	mess = 0.25
	var jetzt := Time.get_ticks_msec()
	var nah := _leute(s, 16.0)
	if nah.is_empty():  # Runde 210: weglaufen zählt nicht als Stillstehen
		still = minf(still, -1.2)
	for p in nah:
		var alt: Vector3 = ruhe.get(p.peer_id, p.global_position)
		ruhe[p.peer_id] = p.global_position
		if t > 1.8 and (alt.distance_to(p.global_position) > 0.35 or jetzt - int(zuletzt.get(p.peer_id, 0)) < 300):
			if still > 0.0:
				blitz.rpc(p.global_position, "Erwischt!", "pusten")
				schubs.rpc_id(p.peer_id, (main._flat(p.global_position) - main._flat(s.pos)).normalized() * 9.0)
			still = -1.2
	var rest := clampi(ceili(5.0 * (1.0 - still / STILL_S)), 0, 5)
	if rest != n:
		n = rest
		_weiter(s.pos, "", "")


func _sterne(s: Dictionary, da: Array) -> void:
	for i in orte.size():
		if t < float(x[i]):
			continue
		var o: Vector3 = orte[i]
		orte.remove_at(i)
		x.remove_at(i)
		if da.any(func(p): return main._flat(p.global_position).distance_to(o) < 2.4):
			n -= 1
			_weiter(o, "Stern gefangen!", "sz_stern")
		else:
			_weiter(o, "Plumps!", "plumps")
		return
	if orte.size() < mini(n, maxi(1, da.size())) and t > 0.6:
		for versuch in 12:
			var p: Vector3 = main._flat(da.pick_random().global_position if not da.is_empty() else s.pos) + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(4.0, 8.0)
			var d := p.distance_to(main._flat(s.pos))
			if d > float(s.r) + 3.0 and d < float(s.r) + 13.0 and w._knoten_frei(p) or versuch == 11:
				orte.append(p)
				x.append(t + FALL_S)
				stand.rpc(id, art, t, orte, n, x)
				return


## Aus waechter.on_knoten: eine Knospe ist auf. true = das war hier und nicht der Wurzelkönig
func knospe(kid: int, wo: Vector3) -> bool:
	if art != "versteck":
		return false
	if kid == int(x[0]):
		n = 0
		_weiter(wo, "Hihi, gefunden!", "kicher")
	else:
		blitz.rpc(wo, "Leer! Hier kichert niemand.", "ente")
	return true


## Für waechter.sichern(). ids = seine Knoten und Knospen in der Reihe, wie sie gespeichert werden
func sichern(ids: Array) -> Dictionary:
	var d := {"n": n_trick}
	if art != "" and main.specials.has(id):
		d.merge({"art": art, "t": t, "fehlt": n, "weg": weg, "orte": orte.map(func(o): return [o.x, o.y, o.z]),
			"x": [ids.find(int(x[0]))] if art == "versteck" else [] if art == "hitzkopf" else x})   # nass ist nach dem Laden keiner mehr
	return d


## Nach dem Laden: ids = die neuen Nummern der Knoten
func laden(sid: int, k: Dictionary, ids: Array) -> void:
	n_trick = int(k.get("n", 0))
	var a := str(k.get("art", ""))
	if a == "wurzel" or not ARTEN.has(a):
		return
	var o: Array = k.orte.map(func(p): return Vector3(p[0], p[1], p[2]))
	var y: Array = k.x if a in ["panzer", "sterne"] else k.x.map(func(i): return int(i))   # aus der Datei kommen Kommazahlen
	if a == "versteck":
		if y[0] < 0 or y[0] >= ids.size():
			return
		y = [ids[y[0]]]
	tipp_da = false
	wink = {}
	still = -1.6
	ruhe = {}
	mess = 0.0
	weg = float(k.weg)
	fell = o.map(func(p): return _boden(p, main.specials[sid].pos.y).y + TROMMEL_H)
	stand.rpc(sid, a, float(k.t), o, int(k.fehlt), y)


func fuer_neue(peer: int) -> void:
	if art != "":
		stand.rpc_id(peer, id, art, t, orte, n, x)


## Der Test-Spieler (simbot.gd) löst den Trick so schnell wie ein Mensch: Sekunden, dann fertig
func bot_sekunden() -> float:
	return 7.0


# ---------------------------------------------------------------- alle

## Eine laufende Eichel, überall gleich gerechnet: im Bogen um ihn herum, ab und zu bleibt sie stehen und dreht um
func eichel(s: Dictionary, i: int) -> Vector3:
	var o: Vector3 = orte[i]
	var a := o.x + o.y * (0.3 * t + 0.35 * sin(0.8 * t + i * 2.0))
	return main._flat(s.pos) + Vector3(cos(a), 0, sin(a)) * (float(s.r) + 5.0 + 1.4 * sin(0.7 * t + i * 2.3))


@rpc("authority", "call_local", "reliable")
func stand(sid: int, a: String, sek: float, o: Array, fehlt: int, y: Array) -> void:
	var neu: bool = a != art or sid != id or o.size() != teile.size() or a == "sterne"
	if a != art and a == "panzer" and not y.is_empty():
		schild_w = y[0]
	id = sid
	art = a
	t = sek
	orte = o.duplicate()
	n = fehlt
	x = y.duplicate()
	verdutzt = 0.0
	w.schild_an = true
	if not neu:
		return
	_abbauen()
	_aufbauen()


@rpc("authority", "call_local", "unreliable")
func dreh(a: float) -> void:
	if art == "panzer" and not multiplayer.is_server():
		x = [a]


@rpc("authority", "call_local", "reliable")
func aus(geschafft: bool) -> void:
	art = ""
	orte = []
	x = []
	w.schild_an = false
	verdutzt = VERDUTZT_S if geschafft else 0.0
	_abbauen()
	if not w.headless:
		main.play_sfx("perfekt" if geschafft else "st_gaehn")


@rpc("authority", "call_local", "reliable")
func blitz(wo: Vector3, text: String, ton: String) -> void:
	if w.headless:
		return
	if ton != "":
		main.play_sfx(ton, wo + Vector3(0, 1.5, 0), 0.0, randf_range(0.92, 1.1))
	if text != "":
		main.float_text(wo + Vector3(0, 2.6, 0), text, Color(1.0, 0.92, 0.5), 52)
		main.chips(wo + Vector3(0, 1.0, 0), FARBE.get(art, Color.WHITE), 12)


const FARBE := {"trommel": Color(0.95, 0.88, 0.7), "eicheln": Color(0.7, 0.45, 0.2), "panzer": Color(0.6, 0.6, 0.55), "starr": Color(0.9, 0.85, 0.7), "wolke": Color(0.95, 0.97, 1.0),
	"versteck": Color(0.95, 0.5, 0.75), "hitzkopf": Color(0.4, 0.75, 1.0), "lichter": Color(0.6, 0.95, 1.0), "sterne": Color(1.0, 0.85, 0.3)}


## Update 224: was er gerade tut und was hilft, kommt vor allen anderen Meldungen. Früher kam es oft erst, wenn es schon vorbei war
@rpc("authority", "call_local", "reliable")
func sag(text: String) -> void:
	if main.specials.has(id) and main.local_player and main.local_player.global_position.distance_to(main.specials[id].pos) < 60.0:
		main.meld.warnung(text)
	else:
		main.notify_local(text)


@rpc("authority", "call_local", "reliable")
func schubs(v: Vector3) -> void:
	if main.local_player:
		main.local_player.push = v
		main.local_player.velocity.y = 4.0


# ---------------------------------------------------------------- Necken zwischendurch: Pusten (Welle und Nüsse macht finale.gd)

## Aus waechter.angriff: er holt tief Luft, dann pustet er alle weg, die vor ihm stehen
func puste(s: Dictionary) -> void:
	var lp: Node3D = main.local_player
	var f: Node3D = s.face
	if lp and main._flat(lp.global_position).distance_to(main._flat(s.pos)) < 40.0:
		main.meld.warnung("Geh zur Seite! Der Wächter holt tief Luft.")
	main.play_sfx("z_wind", s.pos + Vector3(0, 6, 0), 2.0, 0.8)
	var mund: Node3D = f.get_node_or_null("mouth")
	if mund:
		var tw := create_tween()
		tw.tween_property(mund, "scale", Vector3(2.0, 2.4, 1.4), 1.5)
		tw.tween_property(mund, "scale", Vector3(1.4, 0.6, 1.0), 0.5)
	await get_tree().create_timer(1.6).timeout
	if not is_instance_valid(f) or not is_instance_valid(lp):
		return
	var vorn: Vector3 = main._flat(-s.node.global_basis.z).normalized()
	main.play_sfx("pusten", f.global_position, 4.0, 0.7)
	for k in 5:
		main.chips(main._flat(s.pos) + vorn.rotated(Vector3.UP, (k - 2) * 0.35) * (float(s.r) + 2.5 + k) + Vector3(0, s.pos.y + 1.5, 0), Color(0.95, 0.97, 1.0), 6)
	var hin: Vector3 = main._flat(lp.global_position) - main._flat(s.pos)
	if hin.length() < float(s.r) + 12.0 and vorn.angle_to(hin.normalized()) < deg_to_rad(65.0):
		schubs(hin.normalized() * 15.0)
		lp.shake(0.3)
		main.float_text(lp.global_position + Vector3(0, 2.5, 0), "PUUUST!", Color(0.85, 0.95, 1.0), 120)  # groß: man fliegt davon weg


# ---------------------------------------------------------------- Bild

func _ding(mesh: String, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, mesh)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	main.add_child(mi)
	teile.append(mi)
	return mi


func _boden(p: Vector3, unten: float) -> Vector3:
	var y: float = main._ground_y(p, unten)
	return Vector3(p.x, y if absf(y - unten) < UNEBEN else unten, p.z)


func _aufbauen() -> void:
	if not main.specials.has(id):
		return
	var s: Dictionary = main.specials[id]
	match art:
		"trommel":
			for o in orte:
				var tr_ := _ding("T_Trommel", _boden(o, s.pos.y))
				var k := StaticBody3D.new()
				var cs := CollisionShape3D.new()
				var sh := CylinderShape3D.new()
				sh.radius = 1.7
				sh.height = TROMMEL_H
				cs.shape = sh
				cs.position.y = TROMMEL_H / 2.0
				k.add_child(cs)
				tr_.add_child(k)
				tr_.rotation.y = atan2(o.x - s.pos.x, o.z - s.pos.z) + PI  # der Mast mit dem Wimpel steht außen, sonst verschwindet er vor dem Stamm
				var wi := _ding("T_Wimpel")   # Runde 201: von weitem zu sehen, auch hinter Büschen
				teile.pop_back()
				wi.reparent(tr_, false)
		"eicheln":
			for o in orte:
				_ding("T_Eichel", s.pos)
		"lichter":
			for o in orte:
				_ding("T_Platte", _boden(o, s.pos.y) + Vector3(0, 0.03, 0))
		"hitzkopf":
			for o in orte:
				_ding("T_Pfuetze", _boden(o, s.pos.y))
		"sterne":
			for o in orte:
				_ding("T_Kreis", _boden(o, s.pos.y))
	# ab hier nur Schmuck, der nicht zu einem Ort gehört (darf teile.size() nicht ändern: eigene Liste)
	for a in {"panzer": ["T_Schild"], "wolke": ["T_Wolkenring"], "versteck": ["T_Haende"], "hitzkopf": ["T_Glut"], "trommel": ["T_Blase"], "sterne": ["T_Stern", "T_Stern", "T_Stern", "T_Stern"]}.get(art, []):
		ring.append(_ding(a, s.pos))
		teile.pop_back()


func _abbauen() -> void:
	for k in teile + ring:
		if is_instance_valid(k):
			k.queue_free()
	teile = []
	ring = []


func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	if art != "" and not main.specials.get(id, {}).has("wartet"):
		t += delta
	verdutzt = maxf(0.0, verdutzt - delta)
	if w.headless:
		return
	var wid: int = id if art != "" else w._waechter_id()
	if not main.specials.has(wid):
		_abbauen()
		return
	var s: Dictionary = main.specials[wid]
	if main.local_player == null or not is_instance_valid(s.node) or main.local_player.global_position.distance_to(s.pos) > 90.0:
		return
	_gesicht(s, delta)
	_bild(s, delta)


func _gesicht(s: Dictionary, delta: float) -> void:
	var f: Node3D = s.face
	var k := f.get_children()
	if k.size() < 7:
		return
	var zeit := Time.get_ticks_msec() / 1000.0
	var auf := [1.0, 1.0]
	var r: float = float(s.r)
	if fmod(zeit, 3.7) < 0.13:
		auf = [0.1, 0.1]
	if art == "trommel":
		var teil := 1.0 - float(n) / maxf(1.0, orte.size())
		auf = [clampf(teil * 2.0, 0.08, 1.0), clampf(teil * 2.0 - 1.0, 0.08, 1.0)]
	elif art == "starr":
		auf = [0.25 + n * 0.23, 0.25 + n * 0.23]
	var hin: Vector3 = (f.global_transform.affine_inverse() * (main.local_player.global_position + Vector3(0, 1.6, 0))).normalized()
	hin = Vector3(clampf(hin.x, -0.7, 0.7), clampf(hin.y, -0.6, 0.5), -0.8).normalized()
	for i in 2:
		var sd := i * 2 - 1
		k[i * 3].scale.y = lerpf(k[i * 3].scale.y, auf[i], minf(1.0, delta * 18.0))
		var pu: Node3D = k[i * 3 + 1]
		pu.visible = k[i * 3].scale.y > 0.3
		var dreh_: Vector3 = hin
		if verdutzt > 0.0:
			dreh_ = Vector3(cos(zeit * 9.0 * sd) * 0.5, sin(zeit * 9.0 * sd) * 0.5, -0.75).normalized()
		pu.position = pu.position.lerp(Vector3(r * 0.32 * sd, 0, 0) + dreh_ * r * 0.24, minf(1.0, delta * 9.0))


func _bild(s: Dictionary, delta: float) -> void:
	var zeit := Time.get_ticks_msec() / 1000.0
	var fuss: Vector3 = s.pos
	var kw: Node3D = s.pivot.get_node_or_null("Koerper")
	if kw:  # er atmet, beim Schlafen tief
		var tief := 0.03 if art == "trommel" else 0.008
		kw.scale = Vector3(1.0 - tief * 0.5 * sin(zeit * 1.6), 1.0 + tief * sin(zeit * 1.6), 1.0 - tief * 0.5 * sin(zeit * 1.6))
	if verdutzt > 0.0 and art == "":
		if ring.is_empty():
			for i in 4:
				ring.append(_ding("T_Stern"))
				teile.pop_back()
		for i in ring.size():
			var a := zeit * 2.5 + TAU * i / ring.size()
			ring[i].position = fuss + Vector3(cos(a) * 6.0, 13.0 + sin(zeit * 5.0 + i) * 0.4, sin(a) * 6.0)
			ring[i].rotation.y = zeit * 3.0
		return
	if art == "":
		if not ring.is_empty():
			_abbauen()
		return
	match art:
		"trommel":
			for i in teile.size():
				teile[i].rotation.z = 0.0 if i in x else 0.05 * sin(zeit * 11.0 + i)
				teile[i].scale = Vector3.ONE * (0.8 if i in x else 1.0)
				teile[i].get_child(1).visible = not i in x
			var g := 0.5 + 0.5 * sin(zeit * 1.6)
			ring[0].position = s.face.global_position + s.node.global_basis * Vector3(0.6, -1.4, -1.0 - g)
			ring[0].scale = Vector3.ONE * (0.3 + 1.1 * g)
			if fmod(zeit, 3.9) < delta:
				main.play_sfx("sz_schnarch", s.face.global_position, 0.0, 0.7)
		"eicheln":
			for i in teile.size():
				var o := eichel(s, i)
				var v: Vector3 = o - main._flat(teile[i].position)
				teile[i].visible = not i in x
				teile[i].position = Vector3(o.x, fuss.y + 0.15 + absf(sin(zeit * 9.0 + i)) * 0.7, o.z)
				if v.length() > 0.01:
					teile[i].rotation.y = lerp_angle(teile[i].rotation.y, atan2(-v.x, -v.z), 0.2)
				teile[i].scale = Vector3.ONE * 1.5
		"panzer":
			schild_w = lerp_angle(schild_w, float(x[0]), minf(1.0, delta * 6.0))
			ring[0].position = fuss + Vector3(sin(schild_w), 0, cos(schild_w)) * (float(s.r) + 1.6)
			ring[0].rotation.y = schild_w + PI
		"wolke":
			ring[0].position = fuss
			ring[0].rotation.y += delta * 0.9
			var dick := 0.72 + 0.28 * n / float(schritte)
			ring[0].scale = ring[0].scale.lerp(Vector3(dick, 0.25 + 0.75 * n / float(schritte), dick), minf(1.0, delta * 5.0))
		"versteck":
			ring[0].global_transform = Transform3D(s.node.global_basis, s.face.global_position + s.node.global_basis * Vector3(0, 0, -1.3))
			ring[0].rotation.z += 0.04 * sin(zeit * 3.0)
			if not x.is_empty() and main.specials.has(int(x[0])):
				var kn: Dictionary = main.specials[int(x[0])]
				kn.pivot.rotation.z = 0.16 * sin(zeit * 14.0) * maxf(0.0, sin(zeit * 2.2))
				if fmod(zeit, 2.8) < delta:
					main.play_sfx("st_kicher", kn.pos + Vector3(0, 2, 0), 4.0, 1.4)
					main.float_text(kn.pos + Vector3(0, 3.6, 0), "Hihi!", Color(1.0, 0.8, 0.92), 44)
		"hitzkopf":
			ring[0].position = fuss
			ring[0].rotation.y = zeit * 0.5
			ring[0].scale = Vector3(1, (0.5 + 0.2 * n) * (1.0 + 0.2 * sin(zeit * 13.0)), 1)
			if fmod(zeit, 0.25) < delta:
				for p in main.players_node.get_children():
					if p.peer_id in x:
						main.chips(p.global_position + Vector3(0, 1.7, 0), Color(0.4, 0.75, 1.0), 3)
				if not orte.is_empty():
					main.chips(teile[randi() % teile.size()].position + Vector3(0, 0.4, 0), Color(0.55, 0.85, 1.0), 3)
		"lichter":
			for i in teile.size():
				var an: bool = i == int(x[0])
				if teile[i].material_override == main.zonen.blick_stoff:
					var m := StandardMaterial3D.new()
					m.vertex_color_use_as_albedo = true
					m.emission_enabled = true
					m.emission = Color(1.0, 0.9, 0.35)
					teile[i].material_override = m
				teile[i].material_override.emission_energy_multiplier = 1.5 + sin(zeit * 6.0) if an else 0.0
				teile[i].material_override.albedo_color = Color.WHITE if an else Color(0.45, 0.5, 0.6)
				teile[i].scale = Vector3.ONE * (1.0 + (0.08 * sin(zeit * 6.0) if an else 0.0))
		"sterne":
			for i in ring.size():
				ring[i].visible = i < teile.size() and i < x.size()
				if not ring[i].visible:
					continue
				var u := clampf((float(x[i]) - t) / FALL_S, 0.0, 1.0)
				ring[i].position = teile[i].position + Vector3(u * 6.0, 1.2 + 24.0 * u, u * 3.0)
				ring[i].rotation = Vector3(0, zeit * 4.0, zeit * 2.0)
				teile[i].scale = Vector3.ONE * (1.0 + 0.5 * u)
				teile[i].rotation.y = zeit


# ---------------------------------------------------------------- Prüfung und Bilder

## Selbsttest (Host), "" = gut: jede Art geht an, der Stamm ist zu, die Lösung geht durch Hingehen, Springen, Stillstehen ... auf
func selbsttest(sid: int) -> String:
	var letzte: Array = []
	for z in range(2, 25):
		var a: Array = PLAN[z]
		if a.any(func(b): return b in letzte) or a.size() != (2 if z >= 20 else 1):
			return "plan %d" % z
		letzte = a
	if w._knoten_frei(main._truck_spots(4)[0] + Vector3(5.0, 0, 0)):
		return "Trommel hinter dem Holzlaster"
	var lp: Node3D = main.local_player
	var her: Vector3 = lp.global_position
	var s: Dictionary = main.specials[sid]
	var fehler := ""
	for viele in [false, true]:  # allein, dann zu viert
		var da: Array = [71, 72, 73].map(func(i): return main._spawn_player(i)) if viele else []
		for i in da.size():
			da[i].set_meta("drin", true)
			da[i].global_position = s.pos + Vector3(4.0 * i - 4.0, 1, 10)
		for a in ARTEN:
			if a == "wurzel" or fehler != "":
				continue
			erzwungen = [a]
			verdutzt = 0.0
			lp.global_position = s.pos + Vector3(0, 1, 7)
			zuletzt = {}
			if not start(sid):
				continue  # zu eng, dann kommen Wurzel-Knoten
			var kopf := "%s mit %d" % [a, 1 + da.size()]
			if art != a or w.schild_mult("waechter") != w.SCHILD_MULT or not w.schild_an:
				fehler = "%s geht nicht an" % kopf
			elif viele and a in ["trommel", "eicheln", "sterne", "lichter", "panzer"] and n < 5:
				fehler = "%s ist nicht mehr als allein (%d)" % [kopf, n]
			for schritt in 80:
				if art == "":
					break
				for i in da.size():
					if art == "sterne" and i + 1 < orte.size():
						da[i].global_position = orte[i + 1] + Vector3(0, s.pos.y, 0)
				_vormachen(s, lp)
				t += 0.3
				host_tick(0.3)
			if fehler == "" and (art != "" or w.schild_mult("waechter") != VERDUTZT_MULT):
				fehler = "%s geht nicht auf (noch %d)" % [kopf, n]
		for p in da:
			p.free()
	erzwungen = []
	n_trick = 0
	if art != "":
		ende()
	verdutzt = 0.0
	lp.global_position = her
	return fehler


func _vormachen(s: Dictionary, lp: Node3D) -> void:
	match art:
		"trommel":
			for i in orte.size():
				if not i in x:
					lp.global_position = orte[i] + Vector3(0, 1.6 + maxf(s.pos.y, 0.0), 0)
					return
		"eicheln":
			for i in orte.size():
				if not i in x:
					lp.global_position = eichel(s, i) + Vector3(0, s.pos.y, 0)
					return
		"panzer":
			lp.global_position = s.pos - Vector3(sin(x[0]), 0, cos(x[0])) * 6.3
			hieb(1)
		"wolke":
			var a := t * 0.9
			lp.global_position = s.pos + Vector3(cos(a), 0, sin(a)) * 7.0
		"versteck":
			var kid := int(x[0])
			var wo: Vector3 = main.specials[kid].pos
			main.fell_special.rpc(kid, Vector3.FORWARD)
			knospe(kid, wo)
		"hitzkopf":
			lp.global_position = s.pos + Vector3(0, 0, 6.3) if 1 in x else orte[0] + Vector3(0, s.pos.y, 0)
		"lichter":
			lp.global_position = orte[int(x[0])] + Vector3(0, s.pos.y, 0)
		"sterne":
			if not orte.is_empty():
				lp.global_position = orte[0] + Vector3(0, s.pos.y, 0)


## --waechterarten: jede Art mitten im Trick, danach einmal verdutzt
func posen() -> void:
	for a in ARTEN:
		main.shot_posen.append(["wa_" + a, func():
			_pose_art(a, 16.0)
			await get_tree().create_timer(5.0).timeout])  # erst wenn der Name der Zone weg ist
	main.shot_posen.append(["wa_verdutzt", func():
		_pose_art("trommel", 16.0)
		aus(true)
		verdutzt = 60.0])


func _pose_art(a: String, weit: float) -> void:
	for sid in main.specials.keys():
		if main.specials[sid].type in ["waechter", "knoten"]:
			main.specials[sid].node.queue_free()
			main.specials.erase(sid)
	art = ""
	_abbauen()
	erzwungen = [a]
	n_trick = 0
	var z := 2
	while z < 24 and not a in PLAN[z]:
		z += 1
	main.funktionen.kapitel.set_process(false)  # sonst läuft der Film vom Ende eines Kapitels
	main.unlocked_zone = z
	var sid: int = main._spawn_random_special("waechter", w.waechter_pos(z + 1))  # da, wo er wirklich steht
	var s: Dictionary = main.specials[sid]
	var innen: Vector3 = (main._flat(main.CENTER) - main._flat(s.pos)).normalized()
	main._pose(main._flat(s.pos) + innen.rotated(Vector3.UP, 0.35) * weit + Vector3(0, 1, 0), main._flat(s.pos), 0.3)
	if not start(sid):
		w.schild_hoch(sid)
	still = -60.0  # fürs Bild steht hier jeder still
