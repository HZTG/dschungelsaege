extends "res://zielmodul.gd"
## Update 224: Laternen gehen einzeln an. Wird es dunkel, rennen vier Kinder (Mia, Tom und zwei Freunde) mit Zündstäben durchs Dorf, von Laterne zu Laterne.
## Jede brennt erst, wenn einer da war, danach wird es auch in den Fenstern warm. Die Lampen am Platz macht weiter der Laternen-Opa (dorf.gd).
## Alles hängt an der Tageszeit: jeder Rechner und jeder Nachzügler sieht dasselbe. viertel.gd fragt ordnen(), brennt() und glut().

const LP := preload("res://lagerplan.gd")
const PERSON := preload("res://person224.gd")
const VON := 0.69            # Tageszeit: sie laufen los
const BIS := 0.865           # die letzte brennt
const AUS := 0.25            # morgens gehen alle aus
const HALT_S := 0.55         # so lange steht einer an der Laterne
const LAENGE_MAX := 9.0      # so viele Meter Umweg probiert er um ein Haus herum
const KINDER := ["Mia", "Tom", "Mia", "Tom"]   # je eins für ein Viertel vom Dorf
const BUNT := [{}, {}, {"StoffRot": Color(0.25, 0.5, 0.75), "StoffGelb": Color(0.9, 0.5, 0.2)}, {"StoffGruen": Color(0.8, 0.55, 0.15), "StoffBlau": Color(0.5, 0.25, 0.4)}]   # die anderen zwei tragen andere Sachen
const SAGT := [["Die nächste!", "Ich bin schneller als Tom!", "Brennst du? Ja, du brennst!", "Keine Angst, gleich ist es hell!", "Puh. So viele Laternen!"],
	["Warte, ich komme!", "Mia schummelt!", "Zisch! Und an.", "Opa sagt, rennen verboten. Ups.", "Noch eine. Und noch eine!"]]
const FERTIG := ["Fertig! Und wer macht sie morgen aus?", "Alle an! Ich hab gewonnen!"]

var strecken := [[], [], [], []]     # je Kind: [Start, [[Punkt, Laterne oder INF]]]
var fragen := []                     # Stücke, für die wegnetz.gd noch einen Weg sucht
var wege := [[], [], [], []]         # je Kind: [Punkt, Sekunde an, Sekunde ab, Laterne?]
var leute: Array = []
var sek_an := {}             # Laternen-Ort (Vector2i in dm) -> Sekunde, in der sie angeht
var letzte := [-1, -1, -1, -1]
var gefragt := false
var rede_s := [3.0, 7.0, 5.0, 4.0]
var stand := [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]


func offen() -> bool:
	return true


func dauer() -> float:
	return (BIS - VON) * main.DAY_SECONDS


## Sekunden seit dem Loslaufen. Nachts riesig (alle an), am Tag unter 0 (alle aus)
func jetzt() -> float:
	var d: float = main.day_time
	if d >= BIS or d < AUS:
		return 1e6
	return (d - VON) * main.DAY_SECONDS


static func _k(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x * 10.0), roundi(p.z * 10.0))


func brennt(p: Vector3) -> bool:
	return float(sek_an.get(_k(p), dauer() * 0.5)) <= jetzt()


func sekunde(p: Vector3) -> float:
	return sek_an.get(_k(p), dauer() * 0.5)


## 0..1: so viel vom Dorf ist schon hell
func glut() -> float:
	return clampf(jetzt() / dauer(), 0.0, 1.0)


func _frei(a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b) / 1.2) + 1
	for i in range(1, n):
		if main.lplan.flaeche(a.lerp(b, float(i) / n), "", 0.35) != "":
			return false
	return true


## Von a nach b, mit einem Bogen um das, was dazwischen steht
func _strecke(a: Vector3, b: Vector3, tiefe := 0) -> Array:
	if _frei(a, b):
		return [b]
	var d := (b - a).normalized()
	var q := Vector3(-d.z, 0, d.x)
	var m := (a + b) * 0.5
	var r := 2.0
	while r <= LAENGE_MAX:
		for s in [1.0, -1.0]:
			var c: Vector3 = m + q * r * s
			if _frei(a, c) and _frei(c, b):
				return [c, b]
		r += 1.75
	if tiefe == 0:   # Runde 225: zwei Ecken statt durchs Haus
		for s in [1.0, -1.0]:
			for w in [3.0, 5.0, 8.0]:
				var c: Vector3 = a + q * w * s
				if _frei(a, c):
					var rest := _strecke(c, b, 1)
					if not rest.is_empty():
						return [c] + rest
	return [] if tiefe > 0 else Array(LP.weg(a, b)) + [b]   # sonst über die Straßen


## Alle Laternen auf die vier Kinder verteilen, jedes nimmt ein Viertel vom Dorf, immer die nächste zuerst
func ordnen(xfs: Array) -> void:
	sek_an = {}
	wege = [[], [], [], []]
	for kind in 4:
		var start := LP.MITTE + Vector3([-1.0, 1.0][kind % 2] * LP.PLATZ_R * 0.75, 0, -1.6 if kind < 2 else 1.6)
		var offen := []
		for x in xfs:
			var o: Vector3 = main._flat(x.origin)
			if o.distance_to(LP.MITTE) < LP.AUSSEN_R + 6.0 and (o.x < LP.MITTE.x) == (kind % 2 == 0) and (o.z < LP.MITTE.z) == (kind < 2):
				offen.append(o)
		var p := start
		var roh := []
		while not offen.is_empty():
			var best := 0
			for i in offen.size():
				if p.distance_squared_to(offen[i]) < p.distance_squared_to(offen[best]):
					best = i
			var l: Vector3 = offen.pop_at(best)
			var halt: Vector3 = l + (p - l).normalized() * 0.75
			var teil := _strecke(p, halt)
			for i in teil.size():
				roh.append([teil[i], l if i == teil.size() - 1 else Vector3.INF])
			p = halt
		for q in _strecke(p, start):
			roh.append([q, Vector3.INF])
		strecken[kind] = [start, roh]
		_takten(kind)
	_wege_fragen()


## Zeiten für ein Kind: gleichmäßig schnell, an jeder Laterne kurz stehen
func _takten(kind: int) -> void:
	var start: Vector3 = strecken[kind][0]
	var roh: Array = strecken[kind][1]
	var laternen := roh.filter(func(e): return e[1] != Vector3.INF).size()
	var lang := 0.0
	var p := start
	for e in roh:
		lang += p.distance_to(e[0])
		p = e[0]
	var tempo := lang / maxf(10.0, dauer() * 1.06 - laternen * HALT_S)
	var t := 0.0
	p = start
	var w := [[start, 0.0, 0.0, Vector3.INF]]
	for e in roh:
		t += p.distance_to(e[0]) / maxf(tempo, 0.1)
		var ab := t + (HALT_S if e[1] != Vector3.INF else 0.0)
		w.append([e[0], t, ab, e[1]])
		if e[1] != Vector3.INF:
			sek_an[_k(e[1])] = minf(t + HALT_S * 0.5, dauer())
		t = ab
		p = e[0]
	wege[kind] = w


## Wo der grobe Weg durch ein Haus ginge, sucht wegnetz.gd den Weg außen herum. Bis die Antwort da ist, gilt der grobe
func _wege_fragen() -> void:
	fragen = []
	for kind in 4:
		var p: Vector3 = strecken[kind][0]
		for e in strecken[kind][1]:
			if not main.lplan.frei_bis(p, e[0]):
				fragen.append({"kind": kind, "e": e, "von": p})
			p = e[0]


func _antworten() -> void:
	if fragen.is_empty() or not main.wegnetz.gilt(LP.MITTE, LP.MITTE):
		return
	if not fragen[0].has("auf"):
		for f in fragen:
			f["auf"] = main.wegnetz.bestelle(f.von, f.e[0])
	if not fragen.all(func(f): return f.auf.fertig):
		return
	for f in fragen:
		var roh: Array = strecken[f.kind][1]
		var k := roh.find(f.e)
		for q in f.auf.weg.slice(1, -1):   # der letzte Punkt ist die Laterne selbst
			roh.insert(k, [q, Vector3.INF])
			k += 1
	fragen = []
	sek_an = {}
	for kind in 4:
		_takten(kind)


## Wo ist das Kind zur Sekunde s? [Punkt, Richtung, läuft, Laterne, an der es gerade steht]
func ort(kind: int, s: float) -> Array:
	var w: Array = wege[kind]
	for i in range(1, w.size()):
		if s < w[i][1]:
			var a: Vector3 = w[i - 1][0]
			var b: Vector3 = w[i][0]
			return [a.lerp(b, clampf((s - w[i - 1][2]) / maxf(0.01, w[i][1] - w[i - 1][2]), 0.0, 1.0)), (b - a).normalized(), true, i]
		if s < w[i][2]:
			return [w[i][0], (w[i][3] - w[i][0]).normalized(), false, i]
	return [w[-1][0], Vector3.ZERO, false, w.size()]


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game or main.local_player == null or main.prog.is_empty():
		return
	if wege[0].size() < 2:
		if not gefragt and main.viertel and main.viertel.lat_dunkel and not main.viertel.laternen_weg.is_empty():
			gefragt = true
			main.viertel._laternen_setzen()
		return
	_antworten()
	var s := jetzt()
	var da: bool = s > -4.0 and s < dauer() * 1.06 + 5.0 and main.day_time > AUS
	if leute.is_empty():
		if not da:
			return
		for k in KINDER.size():
			var p: Node = PERSON.new()
			p.aufstellen(self, KINDER[k], null, Vector3(0, -50, 0), 0.0, 2.1)
			p.w["stab"] = p.stueck("Zuendstab", p.w.arm_r)
			p.w.stab.position = Vector3(0, -0.42, 0)
			_umziehen(p.w.n, BUNT[k])
			main.laufregel.dazu(p.w.n, 1.1, {"fest": true})
			leute.append(p)
	for k in leute.size():
		_kind(k, s, da, delta)


func _umziehen(n: Node, farben: Dictionary) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count() if not farben.is_empty() else 0:
			var m: Material = mi.mesh.surface_get_material(i)
			if m and farben.has(m.resource_name):
				mi.set_surface_override_material(i, fk.mat(farben[m.resource_name]))


func _kind(k: int, s: float, da: bool, delta: float) -> void:
	var p: Node = leute[k]
	var n: Node3D = p.w.n
	var o := ort(k, maxf(s, 0.0))
	n.visible = da and o[0].distance_to(main._flat(main.local_player.global_position)) < 95.0
	if not n.visible:
		stand[k] = Vector3.INF
		return
	var ende: float = dauer() * 1.06
	var gr := clampf((s + 4.0) * 2.0, 0.01, 1.0) * clampf((ende + 5.0 - s) * 2.0, 0.01, 1.0)
	p.stelle(o[0], o[1], delta)
	if stand[k] == Vector3.INF:
		n.position = o[0]
	stand[k] = o[0]
	n.scale = Vector3.ONE * gr
	p.takt(delta)
	var lauft: bool = o[2] and s > 0.0
	p.beine(0.75 if lauft else 0.0)
	var t := Time.get_ticks_msec() * 0.001
	if lauft:
		p.w.k.rotation.x = -0.12
		p.w.arm_l.rotation.x = sin(p.schritt_t) * 0.8
		p.w.arm_r.rotation = Vector3(0.75 + sin(p.schritt_t) * 0.15, 0, 0.1)
	else:
		p.w.k.rotation.x = 0.0
		if s > 0.0 and s < ende:  # der Stab geht hoch ins Glas
			p.w.arm_r.rotation = Vector3(1.9, 0, 0.0)
			p.w.k.position.y = 0.06
	var i: int = o[3]
	if not o[2] and i != letzte[k] and s > 0.0 and i < wege[k].size():
		letzte[k] = i
		if wege[k][i][3] != Vector3.INF and fk.nah(n, 32.0):
			main.play_sfx("feuerzeug", n.global_position, -4.0, randf_range(0.95, 1.2))
			main.chips(wege[k][i][3] + Vector3(0, 2.15, 0), Color(1.0, 0.75, 0.3), 8)
	rede_s[k] -= delta
	if rede_s[k] < 0.0 and fk.nah(n, 14.0):
		rede_s[k] = randf_range(7.0, 13.0)
		if s > ende:
			p.macht("freut", 3.0)
		p.sag(tr(FERTIG[k % 2] if s > ende else SAGT[k % 2].pick_random()), 2.4)
	if s > ende and rede_s[k] > 4.0 and p.geste_t <= 0.0:
		p.macht("freut", 3.0)
	n.rotation.z = sin(t * 9.0) * 0.03 if lauft else 0.0


func selbsttest() -> Array:
	var f := []
	if wege.any(func(w): return w.size() < 5):
		return ["laternenlauf ohne Wege %s" % [wege.map(func(w): return w.size())]]
	var alt: float = main.day_time
	var alle: Array = main.viertel.laternen_fest + main.viertel.laternen_weg
	var n := func(d: float) -> int:
		main.day_time = d
		return alle.filter(func(x): return brennt(x.origin)).size()
	var z: Array = [0.5, 0.74, 0.8, 0.87, 0.1, 0.3].map(n)
	if z[0] != 0 or z[1] <= 0 or z[2] <= z[1] or z[3] != alle.size() or z[4] != alle.size() or z[5] != 0:
		f.append("laternenlauf Folge %s von %d" % [z, alle.size()])
	main.day_time = alt
	var schnell := 0.0
	for k in wege.size():
		for i in range(1, wege[k].size()):
			var ds: float = wege[k][i][1] - wege[k][i - 1][2]
			if ds > 0.05:
				schnell = maxf(schnell, wege[k][i][0].distance_to(wege[k][i - 1][0]) / ds)
	var durch := []   # Runde 225: kein Kind läuft durch ein Haus
	for w in wege:
		for i in range(1, w.size()):
			if not _frei(w[i - 1][0], w[i][0]):
				durch.append([w[i - 1][0], w[i][0]])
	print("LATERNENLAUF Laternen %d, Tempo %.1f m/s, durch Häuser %s" % [alle.size(), schnell, durch])
	if durch.size() > 2:
		f.append("laternenlauf durch Häuser %d: %s" % [durch.size(), durch.slice(0, 4)])
	if schnell > 7.5:
		f.append("laternenlauf zu schnell %.1f" % schnell)
	return f


func posen() -> void:
	for e in [["a", 0, 0.3], ["b", 1, 0.55], ["c", 2, 0.5], ["d", 3, 0.7]]:
		main.shot_posen.append(["laternen_" + e[0], func():
			main.meld.set_process(false)
			var w: Array = wege[e[1]].filter(func(x): return x[3] != Vector3.INF)
			var q: Array = w[int(w.size() * e[2])]
			main.day_time = VON + (q[1] - 2.6) / main.DAY_SECONDS
			main._pose(q[0] + (LP.MITTE - q[0]).normalized() * 5.5 + Vector3(0, 0.1, 0), q[0] + Vector3(0, 1.2, 0), 0.0)
			await get_tree().create_timer(2.0).timeout
			main.day_time = VON + (q[1] + 0.1) / main.DAY_SECONDS])
	main.shot_posen.append(["laternen_strasse", func():
		main.day_time = 0.79
		main._pose(LP.MITTE + Vector3(2.0, 0.1, LP.PLATZ_R + 2.0), LP.MITTE + Vector3(0, 1.5, LP.PLATZ_R + 30.0), 0.0)
		await get_tree().create_timer(1.5).timeout])
	main.shot_posen.append(["laternen_nacht", func():
		main.day_time = 0.9
		await get_tree().create_timer(1.5).timeout])
