extends Node
## Update 160 Eingänge: wo ein Waldweg in die nächste Zone führt, steht ein echter Eingang mitten in der Hecke:
## ein Tor aus dem Holz der Zone, eine Schlucht, eine Brücke, ein hohler Riesenstamm oder (Zone 21 bis 25) ein Wurzelbogen.
## Solange die Zone zu ist, sind die Flügel zu. Geht sie auf, zeigt ein kurzer Film das Tor und den Wald dahinter (wegdrückbar).
## Plätze hängen nur von der Karte ab. Gebaut wird nur in der Nähe. Modelle: art/waldzonen.py

const ART := {2: "TorHolz", 3: "TorBruecke", 4: "TorHolz", 5: "TorStamm", 6: "TorSchlucht", 7: "TorBruecke", 8: "TorHolz", 9: "TorSchlucht", 10: "TorBruecke", 11: "TorHolz",
	12: "TorStamm", 13: "TorSchlucht", 14: "TorHolz", 15: "TorBruecke", 16: "TorSchlucht", 17: "TorStamm", 18: "TorSchlucht", 19: "TorStamm", 20: "TorBruecke",
	21: "TorWurzel", 22: "TorWurzel", 23: "TorWurzel", 24: "TorWurzel", 25: "TorWurzel"}
## Die letzten zwei Plätze gehören der Tafel: für sie selbst und davor, damit kein Stamm in ihr oder vor der Schrift steht.
## Je Eingang: Flügel [x der Angel, z, Größe], Schild [y, z], h = z des Schilds hinten (sonst gespiegelt), Tafel [x, z], Platz [[x, z, Radius]...], fest: Kisten [Größe, Mitte, Neigung]
const BAU := {
	"TorHolz": {"f": [2.32, 0.0, Vector3(1, 1, 1)], "s": [5.62, -0.62], "t": [3.5, -3.0], "p": [[0, 0, 3.2], [4.7, 0, 3.0], [-4.7, 0, 3.0], [3.5, -3.0, 2.4], [3.0, -5.8, 1.6]],
		"k": [[Vector3(1.0, 6, 1.0), Vector3(-2.85, 3, 0), 0], [Vector3(1.0, 6, 1.0), Vector3(2.85, 3, 0), 0], [Vector3(1.7, 1.2, 1.9), Vector3(-4.4, 0.6, 0), 0], [Vector3(1.7, 1.2, 1.9), Vector3(4.4, 0.6, 0), 0]]},
	"TorSchlucht": {"f": [2.55, 0.0, Vector3(1.1, 1.05, 1)], "s": [6.7, -1.75], "h": 2.55, "t": [3.7, -5.4], "p": [[0, 0, 4.6], [4.4, 2, 3.2], [-4.4, 2, 3.2], [4.4, -2, 3.2], [-4.4, -2, 3.2], [3.7, -5.4, 2.4], [3.2, -8.2, 1.6]],
		"k": [[Vector3(3.2, 7.4, 8.2), Vector3(-4.3, 3.7, 0), 0], [Vector3(3.2, 7.4, 8.2), Vector3(4.3, 3.7, 0), 0]]},
	"TorBruecke": {"f": [2.35, 0.0, Vector3(1, 1, 1)], "s": [4.95, -0.6], "t": [3.4, -8.9], "p": [[0, 0, 3.2], [4.4, 0, 2.0], [-4.4, 0, 2.0], [0, -4.2, 4.2], [5.5, -4.2, 3.2], [-5.5, -4.2, 3.2], [9.5, -4.2, 2.9], [-9.5, -4.2, 2.9], [3.4, -8.9, 2.4], [2.9, -11.7, 1.6]],
		"k": [[Vector3(0.7, 5.4, 0.7), Vector3(-2.78, 2.7, 0), 0], [Vector3(0.7, 5.4, 0.7), Vector3(2.78, 2.7, 0), 0], [Vector3(0.24, 2.0, 6.8), Vector3(-2.02, 0.8, -4.2), 0], [Vector3(0.24, 2.0, 6.8), Vector3(2.02, 0.8, -4.2), 0],
			"deck"]},
	"TorStamm": {"f": [2.45, -3.7, Vector3(1.05, 0.8, 1)], "s": [6.1, -4.75], "t": [4.0, -7.0], "p": [[0, 0, 7.3], [4.0, -7.0, 2.4], [3.5, -9.8, 1.6]],
		"k": [[Vector3(2.0, 8, 7.4), Vector3(-3.75, 4, 0), 0], [Vector3(2.0, 8, 7.4), Vector3(3.75, 4, 0), 0]]},
	"TorWurzel": {"f": [2.3, 0.0, Vector3(0.97, 0.82, 1)], "s": [5.0, -1.15], "t": [4.3, -3.0], "p": [[0, 0, 3.4], [4.2, 0, 2.7], [-4.2, 0, 2.7], [4.3, -3.0, 2.4], [3.8, -5.8, 1.6]],
		"k": [[Vector3(1.6, 3.4, 1.5), Vector3(-3.5, 1.7, 0), 0], [Vector3(1.6, 3.4, 1.5), Vector3(3.5, 1.7, 0), 0]]},
}
const DECK := [[-0.5, -0.15], [-0.9, 0.12], [-2.4, 0.6], [-4.2, 0.92], [-6.0, 0.6], [-7.5, 0.12], [-7.9, -0.15]]  # Laufhöhe der Brücke [z, y]
const SICHT := 175.0
const OFFEN := 1.5           # Winkel der Flügel
const FILM_S := 11.0
const SCHNITT := 5.6         # ab hier über den Wipfeln

var main: Node
var w: Node                  # waldzonen.gd
var headless := DisplayServer.get_name() == "headless"
var _orte := {}
var tore := {}               # [z, k] -> {n, fluegel: [links, rechts], offen}
var takt := 0.0


# ---------------------------------------------------------------- Plätze

## Eingang in Zone z auf Waldweg k: genau auf der Zonengrenze, quer zum Weg. Vorne (-Z) schaut zum Camp.
func ort(z: int, k: int) -> Transform3D:
	var key := Vector2i(z, k)
	if not _orte.has(key):
		_orte[key] = _suche(z, k)
	return _orte[key]


func _suche(z: int, k: int) -> Transform3D:
	var a := 0.0
	var b := 0.0
	var r: float = main.ZR[z - 1] * 0.6
	var grenze: float = main.ZR[z - 1]
	var q: float = main._dist_c(main.zonen._weg_punkt(k, r))
	while q < grenze:  # weit davor in großen Schritten: der Zonen-Abstand wächst höchstens 8-mal so schnell wie der Weg
		r += 2.0 * maxf(1.0, floorf((grenze - q) / 16.0))
		q = main._dist_c(main.zonen._weg_punkt(k, r))
	a = r - 2.0
	b = r
	for i in 8:
		var m := (a + b) * 0.5
		if main._dist_c(main.zonen._weg_punkt(k, m)) < grenze:
			a = m
		else:
			b = m
	var p: Vector3 = main._flat(main.zonen._weg_punkt(k, b))
	var vor: Vector3 = main._flat(main.zonen._weg_punkt(k, b - 7.0) - main.zonen._weg_punkt(k, b + 4.0)).normalized()  # dem Weg nach, der führt mitten durch
	return Transform3D(Basis(Vector3.UP, atan2(-vor.x, -vor.z)), p)


## [Mitte, Radius]: hier wächst und steht nichts anderes (spaetzonen.frei_halten)
func kreise() -> Array:
	var a := []
	for z in ART:
		for k in main.TRAILS:
			var x := ort(z, k)
			for c in BAU[ART[z]].p:
				a.append([x * Vector3(c[0], 0, c[1]), float(c[2]) + main._base_r(z) * main.SIZE_R[2] - 0.4])  # auch die Dicke der Stämme
	return a


const HECKE_TOR := 4.6       # so weit links und rechts der Tormitte fängt die Hecke an
const HECKE_FREI := 6.5      # und so weit läuft sie erst gerade zur Seite: davor stehen Tafel, Steine und der Weg

## Runde 211: die Hecke am Zonen-Abstand r als Stücke [von, bis, im Tor?]. Sie folgt dem krummen Rand und biegt an jedem Tor so ab, dass sie
## an seinen Pfosten endet. Viele Wege gehen schräg über den Rand, dort lief sie sonst mitten durch das Tor und ließ daneben Löcher.
static func hecke(m: Node, r: float, tor: Node) -> Array:
	var n := int(TAU * r / 6.0)
	var pts := range(n).map(func(i): return m.grenze(TAU * i / n - 0.15, r))  # Anfang zwischen zwei Wegen
	var z: int = m.ZR.find(r) + 1
	var biegen := {}  # Nummer des letzten Punkts davor -> [Nummer des ersten danach, Stücke]
	for k in m.TRAILS if tor and ART.has(z) else 0:
		var x: Transform3D = tor.ort(z, k)
		var hin := x.affine_inverse()
		var frei := HECKE_FREI if ART[z] != "TorBruecke" else 11.0  # der Bach ist breiter
		var i0 := 0
		for i in n:
			if pts[i].distance_squared_to(x.origin) < pts[i0].distance_squared_to(x.origin):
				i0 = i
		var a := 1  # so viele Punkte zurück, bis die Hecke rechts neben dem Tor ist (x zeigt gegen den Lauf der Hecke), und vor bis links davon
		while a < 24 and (hin * pts[i0 - a]).x < frei:
			a += 1
		var b := 1
		while b < 24 and -(hin * pts[(i0 + b) % n]).x < frei:
			b += 1
		a = i0 - (a if a < 24 else 9)  # Weg 6 vor Zone 16 läuft 100 m fast auf der Grenze: dort kreuzt die Hecke ihn erst hinter dem Tor
		b = i0 + (b if b < 24 else 9)
		var tuer := float(BAU[ART[z]].f[1])
		var neu := _stuecke(pts[a], x * Vector3(frei, 0, 0)) + _stuecke(x * Vector3(frei, 0, 0), x * Vector3(HECKE_TOR, 0, 0))
		neu.append([x * Vector3(HECKE_TOR, 0, tuer), x * Vector3(-HECKE_TOR, 0, tuer), true])
		neu += _stuecke(x * Vector3(-HECKE_TOR, 0, 0), x * Vector3(-frei, 0, 0)) + _stuecke(x * Vector3(-frei, 0, 0), pts[b % n])
		biegen[posmod(a, n)] = [b, neu]
	var aus := []
	var i := 0
	while i < n:
		if biegen.has(i):
			aus += biegen[i][1]
			i = biegen[i][0]
		else:
			aus.append([pts[i], pts[(i + 1) % n], false])
			i += 1
	return aus


static func _stuecke(von: Vector3, bis: Vector3) -> Array:
	var n := maxi(1, roundi(von.distance_to(bis) / 6.0))
	return range(n).map(func(i): return [von.lerp(bis, float(i) / n), von.lerp(bis, float(i + 1) / n), false])


## Runde 211: die Hecke steht rundherum genau auf der Zonengrenze, hat keine Lücke und läuft durch kein Tor
func pruef_hecke() -> Array:
	var f := []
	for z in range(1, main.MAX_ZONE):
		var h := hecke(main, main.ZR[z], self)
		for i in h.size():
			var p: Vector3 = h[i][0]
			if p.distance_to(h[i - 1][1]) > (4.0 if h[i][2] or h[i - 1][2] else 0.01):
				f.append("hecke %d offen bei %s" % [z, p])
			var am_tor := false
			for k in main.TRAILS:
				var x := ort(z + 1, k)
				if x.origin.distance_to(p) > 160.0:
					continue
				am_tor = true
				for j in 5:
					var l: Vector3 = x.affine_inverse() * p.lerp(h[i][1], j / 4.0)
					if not h[i][2] and absf(l.x) < 4.0 and l.z > -14.0 and l.z < 8.0:
						f.append("hecke %d im tor %d bei %s" % [z, k, l])
			if not am_tor and absf(main._dist_c(p) - main.ZR[z]) > 0.1:
				f.append("hecke %d neben der grenze: %.1f" % [z, main._dist_c(p) - main.ZR[z]])
	return f


# ---------------------------------------------------------------- Bauen, nur in der Nähe

func _process(delta: float) -> void:
	if headless or not main.in_game or main.local_player == null or not is_instance_valid(main.local_player):
		return
	takt -= delta
	if takt > 0.0:
		return
	takt = 0.4
	var pp: Vector3 = main.local_player.global_position
	for key in tore.keys():
		if (tore[key].n as Node3D).global_position.distance_to(pp) > SICHT + 40.0 and not main.film.an:
			tore[key].n.queue_free()
			tore.erase(key)
		elif tore[key].offen != (key.x <= int(main.unlocked_zone)) and not main.film.an:
			oeffnen(key, key.x <= int(main.unlocked_zone))
		elif not tore[key].offen and tore[key].get("spalt", 0.0) != spalt(key.x) and not main.film.an:
			tore[key]["spalt"] = spalt(key.x)
			_stellen(tore[key], spalt(key.x))
			main.play_sfx("tuer", tore[key].n.global_position + Vector3(0, 2, 0), -6.0, 0.9)
	var zp: int = main.zone_at(pp)
	for z in range(maxi(2, zp - 1), mini(main.MAX_ZONE, zp + 2) + 1):
		for k in main.TRAILS:
			if not tore.has(Vector2i(z, k)) and ort(z, k).origin.distance_to(pp) < (125.0 if main.mobile else SICHT):
				bauen(z, k)
				return  # eins je Takt


func bauen(z: int, k: int) -> void:
	var b: Dictionary = BAU[ART[z]]
	var n := Node3D.new()
	n.name = "Tor%d_%d" % [z, k]
	n.set_meta("fest", true)  # netze.gd: ein Tor sind sonst 35 Zeichen-Aufrufe
	main.add_child(n)
	n.global_transform = ort(z, k)
	w.teil(ART[z], n, z)
	if z >= 21:
		w.teil("TorSchmuck%d" % z, n, z)
	var e := {"n": n, "fluegel": [], "offen": z <= int(main.unlocked_zone)}
	for s: float in [-1.0, 1.0]:
		var angel := Node3D.new()
		angel.position = Vector3(float(b.f[0]) * s, 0, float(b.f[1]))
		n.add_child(angel)
		var fl: MeshInstance3D = w.teil("TorFluegel", angel, z)
		fl.scale = Vector3(b.f[2].x * -s, b.f[2].y, 1)
		e.fluegel.append(angel)
	tore[Vector2i(z, k)] = e
	_stellen(e, 1.0 if e.offen else spalt(z))
	for hinten in [false, true]:  # auf dem Heimweg läge der Querbalken vor der Schrift: hinten hängt ein eigenes Schild davor und sagt, wohin es zurück geht
		var sch: MeshInstance3D = w.teil("TorSchild", n, z, Vector3(0, b.s[0], b.get("h", -b.s[1]) if hinten else b.s[1]), PI if hinten else 0.0)
		var zz := z - 1 if hinten else z
		w.schrift(sch, "ZONE %d" % zz, Vector3(0, 0.28, -0.13), 62)
		w.schrift(sch, tr(str(main.ZONES[zz].name)).to_upper(), Vector3(0, -0.24, -0.13), 62, false, 4.1)
	var ta: MeshInstance3D = w.teil("RegelTafel", n, z, Vector3(b.t[0], 0, b.t[1]), 0.25)
	ta.scale = Vector3.ONE * 1.3
	var probe: Array = main.probe.tafel(z)  # Update 167
	# Update 224: feine Buchstaben (vorher nur 17 Bildpunkte hoch, aus der Nähe waren sie krumm) und so groß, wie das Papier erlaubt
	var kopf: Label3D = w.schrift(ta, probe[0] if probe else "HIER GILT", Vector3(0, 1.81, -0.15), 72, false, 1.5)
	var rl: Label3D = w.schrift(ta, probe[1] if probe else w.regel_text(z), Vector3(0, 1.36, -0.15), 72, false)
	kopf.pixel_size = minf(kopf.pixel_size, 0.0021)
	for l in [kopf, rl]:  # Tinte auf Papier
		l.modulate = Color(0.62, 0.2, 0.1) if l == kopf else Color(0.2, 0.12, 0.06)
		l.outline_size = 0
	rl.line_spacing = -12.0
	rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for hoch in [0.0025, 0.0023, 0.0021, 0.0019, 0.0017]:
		rl.pixel_size = hoch
		rl.width = 1.62 / hoch
		if rl.font == null or rl.font.get_multiline_string_size(rl.text, HORIZONTAL_ALIGNMENT_CENTER, rl.width, 72).y * hoch < 0.7:
			break
	var kisten := []
	for ki in b.k:
		if ki is String:
			for i in DECK.size() - 1:
				var v := Vector3(0, DECK[i][1], DECK[i][0])
				var u := Vector3(0, DECK[i + 1][1], DECK[i + 1][0])
				kisten.append([Vector3(3.8, 0.2, v.distance_to(u) + 0.08), (u + v) * 0.5 - Vector3(0, 0.1, 0), atan2(u.y - v.y, v.z - u.z)])
		else:
			kisten.append(ki)
	kisten.append([Vector3(1.9, 2.2, 0.3), Vector3(b.t[0], 1.1, b.t[1]), 0])
	w.fest(n, kisten)


## Update 195: je Stück der ersten Hecke geht das Tor einen Spalt weiter auf
func spalt(z: int) -> float:
	return 0.13 * main.hecke_teil() if z == 2 else 0.0


## u 0 = zu, 1 = offen
func _stellen(e: Dictionary, u: float) -> void:
	e.fluegel[0].rotation.y = -OFFEN * u
	e.fluegel[1].rotation.y = OFFEN * u


func oeffnen(key: Vector2i, auf: bool) -> void:
	var e: Dictionary = tore[key]
	e.offen = auf
	var tw: Tween = e.n.create_tween()
	tw.tween_method(func(u): _stellen(e, u), 0.0 if auf else 1.0, 1.0 if auf else 0.0, 1.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.play_sfx("tuer", e.n.global_position + Vector3(0, 2, 0), -4.0, 0.7)


# ---------------------------------------------------------------- Der große Moment

func naechstes(z: int, p: Vector3) -> int:
	var best := 0
	for k in main.TRAILS:
		if ort(z, k).origin.distance_to(p) < ort(z, best).origin.distance_to(p):
			best = k
	return best


## Alle, aus gaensehaut.zone_moment: das Tor geht auf. false = kein Film, dann kommt das normale Banner.
func moment(z: int) -> bool:
	if headless or not ART.has(z) or not main.film.kann():
		return false
	var k := naechstes(z, main.local_player.global_position)
	var key := Vector2i(z, k)
	if tore.has(key):  # noch zu hinstellen, auch wenn der Takt schneller war
		tore[key].n.free()
		tore.erase(key)
	bauen(z, k)
	var e: Dictionary = tore[key]
	e.offen = true
	_stellen(e, 0.0)
	var x := ort(z, k)
	var heim: Vector3 = x.basis * Vector3(0, 0, -1)
	main.build_all_near(x.origin)
	var hoch: float = w.wipfel(z) + 5.0
	var rw: float = main._eucl_c(x.origin)
	var mega: Vector3 = main._flat(main.mega_pos())
	var dreh := (-heim).signed_angle_to((mega - x.origin).normalized(), Vector3.UP)  # Schwenk: erst der neue Wald, dann der Mega-Baum
	var nah := 13.0 if ART[z] != "TorHolz" else 11.0
	var weg := func(t: float) -> Array:
		if t < SCHNITT:
			var u := smoothstep(2.4, SCHNITT, t)
			var von: Vector3 = main.zonen._weg_punkt(k, rw - nah + 0.2 * t) + Vector3(0, 2.3, 0)
			var bis: Vector3 = x * Vector3(0, 2.7, 1.5 if ART[z] != "TorStamm" else -1.0)
			return [von.lerp(bis, u), x * Vector3(0, 3.5, 0) + (main.zonen._weg_punkt(k, rw + 16.0) - x.origin) * (0.1 + 0.9 * u) + Vector3(0, -0.6 * u, 0)]
		var f := smoothstep(0.0, 1.0, (t - SCHNITT) / (FILM_S - SCHNITT))
		var ab := (-heim).rotated(Vector3.UP, dreh * smoothstep(0.2, 0.75, f))
		var p: Vector3 = x.origin - heim * lerpf(-8.0, 6.0, f) + Vector3(0, hoch + 4.0 * f, 0)
		return [p, p + ab * 60.0 + Vector3(0, -11.0 + 13.0 * f, 0)]
	var gemacht := {}
	var einmal := func(was: String, t: float, ab_t: float) -> bool:
		if t < ab_t or gemacht.has(was):
			return false
		gemacht[was] = true
		return true
	var takt_ := func(t: float) -> void:
		if not is_instance_valid(e.n):
			return
		var u := clampf((t - 1.5) / 1.9, 0.0, 1.0)
		_stellen(e, 1.0 + 2.2 * pow(u - 1.0, 3.0) + 1.2 * pow(u - 1.0, 2.0))
		if einmal.call("knarz", t, 1.35):
			main.play_sfx("tuer", null, -4.0, 0.6)
			main.play_sfx("bumm", null, -15.0, 0.7)
			for s: float in [-1.0, 1.0]:
				main.hg.laub(x * Vector3(s * 2.0, 5.0, 0), main.ZONES[z].leaf, 1.6)
		if einmal.call("auf", t, 2.2):
			main.eigenklang.zone()
			w.funkeln(x * Vector3(0, 2.6, 0.5), main.ZONES[z].leaf.lightened(0.3))
		if einmal.call("lied", t, SCHNITT - 0.4):
			w.lied_spielen(z)
	main.film.szene(FILM_S, weg, "ZONE %d: %s" % [z, tr(str(main.ZONES[z].name)).to_upper()], w.regel_text(z), SCHNITT + 0.9, takt_, func():
		if is_instance_valid(e.n):
			_stellen(e, 1.0))
	return true
