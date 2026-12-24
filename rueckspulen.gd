extends "res://zielmodul.gd"
## Update 168 Zurückspulen am Kapitel-Pfahl (kapitel.gd, Knopf im Fenster): die Kamera fliegt übers Camp, alle Gebäude verschwinden rückwärts,
## dann kommen sie eins nach dem anderen wieder, so wie ihr sie gebaut habt. Dabei wächst auch der Ableger in der Mitte mit.
## Nur ein Bild auf dem eigenen Rechner: Wände, Kreise und Helfer der anderen bleiben, wie sie sind (baustellen.gd versteckt, wir machen die Kollision gleich wieder an).
## Host merkt sich ab jetzt den Tag jedes Gebäudes: main.prog.campfilm {t: {Schlüssel: [Tag, Zone]}}, Tag 0 = war schon da, dann gilt die Zone.

const AB := 6                 # so viele Gebäude braucht der Film mindestens
const VOR := 1.0              # erst das Camp von heute
const WEG := 3.0              # so lange dauert das Zurückspulen
const LEER := 1.4             # leeres Camp
const JE_MAX := 1.15
const BAUZEIT := 24.0         # länger dauert das Aufbauen nie
const ENDE := 5.0

var acc := 0.0
var schwarm: Array = []       # [Knoten, Höhe], die gerade landen


func _process(delta: float) -> void:
	acc += delta
	if acc < 2.0 or main == null or not main.in_game or main.prog.is_empty():
		return
	acc = 0.0
	if host() and merken():
		main.sync_prog.rpc(main.prog)


## Host: neue Gebäude bekommen den Tag von heute. true = etwas Neues, das die Gäste wissen sollen
func merken() -> bool:
	var d := daten("campfilm")
	var erst: bool = not d.get("t") is Dictionary
	if erst:
		d["t"] = {}
	var neu := false
	for k in _steht():
		if not d.t.has(k):
			d.t[k] = [0 if erst else int(main.draussen.klima.tage()) + 1, int(main.baustellen.BAU[k][1]) if erst and main.baustellen.BAU.has(k) else int(main.unlocked_zone)]
			neu = true
	return neu


## Alles, was im Camp gebaut ist: Gebäude und die Häuser der Spieler
func _steht() -> Array:
	var b: Node = main.baustellen
	var out: Array = b.BAU.keys().filter(func(k): return b.steht(k))
	for i in main.haus.namen().size():
		if main.haus.stufe(main.haus.namen()[i]) > 0:
			out.append("haus_%d" % i)
	return out


## [[Schlüssel, Tag, Zone], ...] in der Reihenfolge, in der gebaut wurde
func reihe() -> Array:
	var t: Dictionary = main.prog.get("campfilm", {}).get("t", {})
	var out := []
	for k in _steht():
		var e = t.get(k, [])
		var bz: int = int(main.baustellen.BAU[k][1]) if main.baustellen.BAU.has(k) else int(main.unlocked_zone)
		var ok: bool = e is Array and e.size() == 2
		out.append([k, int(e[0]) if ok else 0, int(e[1]) if ok else bz, out.size()])
	out.sort_custom(func(a, b): return a[1] < b[1] if a[1] != b[1] else (a[2] < b[2] if a[2] != b[2] else a[3] < b[3]))
	return out


func name_von(k: String) -> String:
	return main.baustellen.titel(k) if main.baustellen.BAU.has(k) else "Haus von %s" % main.haus.namen()[int(k.trim_prefix("haus_"))]


func satz(e: Array) -> String:
	return ("Tag %d: %s" % [e[1], name_von(e[0])]) if int(e[1]) > 0 else ("Zone %d: %s" % [e[2], name_von(e[0])])


func _flaechen(k: String) -> Array:
	var b: Node = main.baustellen
	return b.BAU[k][3].map(func(nm): return b._flaeche(nm)) if b.BAU.has(k) else [main.LP.PLAN["Grundstueck%d" % int(k.trim_prefix("haus_"))]]


## kapitel.fill: der Knopf oben im Fenster
func knopf(ob: Control) -> void:
	var n := reihe().size()
	if n < AB:
		return
	main.guistil.kachel(ob, "f_buch", main.guistil.GOLD, "So ist euer Camp gewachsen", "Spult zurück bis zum leeren Platz und schaut zu, wie alles entsteht.", [["Zurückspulen", true, func():
		main.open_overlay("")
		los()]], "card", -1, true)


func los() -> void:
	var r := reihe()
	var filme: bool = main.cfg.get("filme", true)
	main.cfg["filme"] = true  # wer selbst auf den Knopf drückt, will den Film auch sehen
	var geht: bool = main.film.kann()
	main.cfg["filme"] = filme
	if not geht or r.size() < AB:
		return
	var b: Node = main.baustellen
	var alt: Array = b.zu_flaechen
	var fl := []
	for e in r:
		for a in _flaechen(e[0]):
			fl.append([a, e[0]])
	b.set_process(false)
	b.zu_flaechen = fl + alt
	b.flaechen_nr += 1
	b.orte = {}
	var nr: int = b.suche_nr
	b.suche_nr = 0  # in einem Rutsch, nicht über viele Bilder verteilt
	b._verstecken()
	b.suche_nr = nr
	for e in r:
		for c in b.kollision.get(e[0], {}):
			if is_instance_valid(c):
				c.collision_layer = b.kollision[e[0]][c]
		b.kollision[e[0]] = {}
		_zeigen(e[0], true)
	_film(r, alt)


func _zeigen(k: String, an: bool) -> void:
	for n in main.baustellen.versteckt.get(k, {}):
		if is_instance_valid(n):
			n.visible = an


func _ort(k: String) -> Vector3:
	var a: Array = _flaechen(k)[0]
	return Vector3(a[0], 0, a[1])


func _film(r: Array, alt: Array) -> void:
	var b: Node = main.baustellen
	var c: Vector3 = main.LP.MITTE
	var je := minf(JE_MAX, BAUZEIT / r.size())
	var ab := VOR + WEG + LEER
	var dauer := ab + je * r.size() + ENDE
	var m := {"weg": 0, "da": 0, "blick": c, "zu": 0.0}
	var tick := func(t: float) -> void:
		if multiplayer.is_server():
			b._host(maxf(0.0, t - float(m.zu)))  # die Baustellen der anderen laufen weiter
		var dt: float = t - float(m.zu)
		m.zu = t
		var weg := clampi(int((t - VOR) / WEG * r.size()), 0, r.size())
		while m.weg < weg:
			m.weg += 1
			var k: String = r[r.size() - m.weg][0]
			_zeigen(k, false)
			main.chips(_ort(k) + Vector3(0, 1.5, 0), Color(0.8, 0.7, 0.5), 8)
			main.play_sfx("schwung", null, -9.0, 1.7 - 0.9 * m.weg / r.size())
			main.film.sagen(satz(r[r.size() - m.weg]))
		if m.weg == r.size() and m.da == 0:
			main.film.sagen("So hat alles angefangen.")
			main.funktionen.campmitte.probe_zone = 1
		var soll := clampi(int((t - ab) / je) + 1, 0, r.size()) if t >= ab else 0
		while m.da < soll:
			var e: Array = r[m.da]
			m.da += 1
			_landen(e[0], minf(0.45, je * 0.7))
			main.film.sagen(satz(e))
			main.funktionen.campmitte.probe_zone = maxi(1, int(e[2]))
		var ziel: Vector3 = c if m.da == 0 or t > dauer - ENDE else c.lerp(_ort(r[m.da - 1][0]), 0.4)
		m.blick = (m.blick as Vector3).lerp(ziel, minf(1.0, dt * 1.6))
	var fahrt := func(t: float) -> Array:
		var w := 0.35 + t / dauer * 2.2
		var weit := lerpf(66.0, 58.0, smoothstep(ab, dauer, t))
		return [c + Vector3(sin(w) * weit, 40.0, cos(w) * weit), m.blick]
	var ende := func() -> void:
		for s in schwarm:
			if is_instance_valid(s[0]):
				(s[2] as Tween).kill()
				s[0].position.y = s[1]
		schwarm = []
		b.zu_flaechen = alt
		b.flaechen_nr += 1
		for e in r:
			_zeigen(e[0], true)
			for n in b.versteckt.get(e[0], {}):
				if is_instance_valid(n):
					for a in n.find_children("*", "AudioStreamPlayer3D", true, false):
						a.stream_paused = false
			b.versteckt.erase(e[0])
			b.kollision.erase(e[0])
		for mm in main.get_children():
			if mm is MultiMeshInstance3D and mm.has_meta("camp_mm") and mm.multimesh:
				b._deko_kuerzen(mm)
		b.set_process(true)
		main.funktionen.campmitte.probe_zone = 0
		main.film.kam.environment = null
	var tage := int(main.draussen.klima.tage()) + 1
	main.film.szene(dauer, fahrt, "SO IST EUER CAMP GEWACHSEN", "%d Gebäude an einem Tag" % r.size() if tage == 1 else "%d Gebäude in %d Tagen" % [r.size(), tage], dauer - ENDE + 0.8, tick, ende)
	var u: Environment = main.get_viewport().world_3d.environment
	if u:  # von so weit oben läge sonst alles im Dunst
		u = u.duplicate()
		u.fog_enabled = false
		u.volumetric_fog_enabled = false
		main.film.kam.environment = u
	main.play_sfx("ticktack", null, 4.0, 0.8)


## Ein Gebäude fällt an seinen Platz
func _landen(k: String, sek: float) -> void:
	_zeigen(k, true)
	for n in main.baustellen.versteckt.get(k, {}):
		if not is_instance_valid(n) or n is CollisionObject3D and n.get_child_count() == 0:
			continue
		var y: float = n.position.y
		var tw: Tween = n.create_tween()
		schwarm.append([n, y, tw])
		n.position.y = y + 5.0
		tw.tween_property(n, "position:y", y, sek).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	get_tree().create_timer(sek).timeout.connect(func():
		if main.film.an:
			main.ausbau._wumms(_ort(k) + Vector3(0, 0.1, 0), 5.0, true)
			main.play_sfx("klopf", _ort(k), 6.0, 0.8))


func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("campfilm")
	main.prog.erase("campfilm")
	merken()
	var t: Dictionary = main.prog.campfilm.t
	if t.size() < 20 or int(t.schmiede[0]) != 0 or merken():
		f.append("rückspulen merken %d" % t.size())
	t["schmiede"] = [7, 3]
	t["muehle"] = [2, 1]
	var r := reihe()
	if r[-1][0] != "schmiede" or r[-2][0] != "muehle" or satz(r[-1]) != "Tag 7: Schmiede" or int(r[0][2]) != 1:
		f.append("rückspulen reihe %s" % str(r.slice(-2)))
	if alt == null:
		main.prog.erase("campfilm")
	else:
		main.prog["campfilm"] = alt
	return f


func posen() -> void:
	for e in [["leer", VOR + WEG + 0.9], ["halb", VOR + WEG + LEER + 12.5], ["voll", VOR + WEG + LEER + BAUZEIT + 3.2]]:
		main.shot_posen.append(["rueckspulen_" + e[0], func():
			main.open_overlay("")
			main.day_time = 0.45
			if not main.film.an:
				main._pose(fk.kapitel.node.to_global(Vector3(0, 0.1, -6)), fk.kapitel.node.to_global(Vector3(0, 1.5, 0)), 0.0)
				los()
			while main.film.an and main.film.t < e[1]:
				await get_tree().process_frame])
	main.shot_posen.append(["haenger_liste", func():
		var h: Node = main.komfort.haenger
		var alt: Array = h.liste
		h.liste = [{"a": "taste", "o": "Camp, bei: Werkstatt", "w": "[E] Säge verbessern", "n": 6.0, "s": 20.0, "m": 14.0, "x": 0.0, "z": 0.0}, {"a": "ziel", "o": "Zone 1", "w": "Verkauf dein Holz", "n": 1.0, "s": 660.0, "m": 21.0, "x": 0.0, "z": 0.0}, {"a": "steht", "o": "Zone 2", "w": "", "n": 1.0, "s": 180.0, "m": 33.0, "x": 0.0, "z": 0.0}]
		main.einst_tab = 4
		main.open_overlay("einstellungen")
		main.overlay_layer.visible = true
		main.overlay.visible = true
		await get_tree().create_timer(0.9).timeout
		h.liste = alt
		main.einst_tab = 0])
