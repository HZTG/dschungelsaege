extends "res://waldklein.gd"
## Update 214 "Mehr zum Anfassen": an jedem Waldweg stehen kleine Sachen, zwölf verschiedene. Mit [E] reagiert jede anders, mit Klang und
## Bewegung, und manche beim dritten Mal noch einmal anders. Ab und zu steckt ein kleiner Fund darin (je Spieler höchstens FUNDE am Camp-Tag,
## jede Sache nur einmal). Der Host zählt mit, alle sehen dasselbe. Modelle: art/wald214.py

const FUNDE := 4
const PAUSE := 0.45
## [Name fürs [E], Augenhöhe, Hindernis-Radius, Fund, Zahl, Satz zum Fund]
const ARTEN := [
	["Die Pusteblume anpusten", 1.2, 0.0, "glueck", 1, "Zwischen den Schirmchen hing eine Glückskarte."],
	["Die Glockenblume anstupsen", 1.5, 0.0, "honig", 1, "In der Blüte hat eine Biene ein Glas Honig vergessen."],
	["Das Steinmännchen antippen", 0.9, 0.5, "splitter", 2, "Unter dem Steinmännchen lagen 2 Axtsplitter."],
	["Auf den Stamm trommeln", 0.8, 0.0, "kokos", 1, "Vom Trommeln ist eine Kokosnuss heruntergefallen."],
	["Die Schnecke streicheln", 0.7, 0.0, "harz", 2, "Die Schnecke hatte 2 Harz am Haus kleben. Die schenkt sie dir."],
	["Das Windrad anstoßen", 1.8, 0.2, "banane", 2, "Das Windrad hat 2 Bananen angeweht."],
	["Am Vogelhaus klopfen", 1.6, 0.2, "kokos", 1, "Das Vögelchen rückt eine Kokosnuss heraus. Es war satt."],
	["Pumpen", 1.0, 0.45, "fisch", 1, "Aus der Pumpe kommt Wasser. Und ein Fisch. Der wundert sich selbst."],
	["Den Pilz kitzeln", 0.7, 0.0, "honig", 1, "Vor lauter Lachen lässt der Pilz ein Glas Honig fallen."],
	["Die Spieldose aufziehen", 0.7, 0.55, "splitter", 3, "Unter dem Tänzer klemmten 3 Axtsplitter."],
	["Den Wegweiser drehen", 1.8, 0.35, "glueck", 1, "Hinter einem Schild steckte eine Glückskarte."],
	["An der Schnur ziehen", 1.3, 0.25, "melone", 1, "Der Hampelmann hat dir eine Melone zugeworfen."],
]
const FARBE := [Color(1, 1, 1), Color(0.6, 0.5, 1.0), Color(0.6, 0.6, 0.58), Color(0.6, 0.42, 0.26), Color(0.95, 0.65, 0.35), Color(1, 0.8, 0.3), Color(1, 0.82, 0.25), Color(0.5, 0.85, 1.0), Color(0.95, 0.4, 0.6), Color(0.7, 0.4, 0.8), Color(0.75, 0.6, 0.4), Color(0.85, 0.3, 0.25)]
const JAKOB := [0, 2, 4, 0, 0, 2, 4, 0, 4, 5, 7, 4, 5, 7]  # die Glockenblume läutet Bruder Jakob, bei jedem Stups den nächsten Ton
const DOSE := [0, 4, 7, 12, 11, 7, 9, 5, 7, 4, 2, 7, 0]
const STEIN_SAGT := ["He! Ich habe den ganzen Sommer stillgestanden!", "Mein Rücken! Ach nein, das bin ja unten ich.", "Nicht pusten. Bitte nicht pusten."]
const VOGEL_SAGT := ["Besetzt!", "Kommt später wieder, ich brüte über einer Frage.", "Wir kaufen nichts!", "Sag mal, ist es schon Frühling?", "Pssst! Die Kinder schlafen. Ich habe keine, aber trotzdem."]
const SCHNECKE_SAGT := ["Huch! Nicht so schnell!", "Ist er weg?", "Ich bin gar nicht da. Ich bin nur ein Haus.", "Ich habe es eilig. Ich muss bis Dienstag über den Weg."]
const PILZ_SAGT := ["Hihihi! Nicht da!", "Hahaha! Aufhören! Weitermachen!", "Hihi! Ich verliere noch meinen Hut!"]
const WEG_SAGT := ["Zum Mond: geradeaus und dann hoch", "Nach Hause: andere Richtung", "Hier lang. Oder da lang.", "Zum Onkel vom Affen: 3 Bananen weit", "Nach gestern: rückwärts laufen", "Achtung, frisch gestrichen. Vor 80 Jahren."]
const HAMPEL_SAGT := ["Und hopp!", "Noch mal! Noch mal!", "Ich mache Sport. Und du?"]

const LANG := {1: [0.72], 3: [-1.2, 1.2]}  # Glockenblume und Trommelstamm ragen zur Seite

var anfass := {}              # Host: Vector2i -> wie oft (diese Sitzung)
var zuletzt := {}             # Host: Vector2i -> ms, für den Auftrag


func _init() -> void:
	arten = ["ding"]


## Welche der zwölf Sachen steht hier? Nur aus dem Ort gerechnet, bei jedem gleich
static func art_von(k: Vector2i) -> int:
	return posmod(k.x * 5 + k.y * 7 + floori(k.x / 9.0) * 3, ARTEN.size())


func aufbau(k: Vector2i, d: Dictionary) -> void:
	var a := art_von(k)
	d.art = a
	d.t = randf() * 9.0
	var n: Node3D = d.n
	for dreh in 8 if LANG.has(a) else 0:  # Update 224: so drehen, dass die Enden in keinem Stamm stecken
		n.rotation.y = float(d.o[1]) + dreh * PI / 4.0
		if not LANG[a].any(func(x): return main.draussen.spaet.stamm_da(n.to_global(Vector3(x, 0, 0)), 0.4)):
			break
	if ARTEN[a][2] > 0.0:
		saeule(n, ARTEN[a][2], ARTEN[a][1])
	match a:
		0:
			teil("PusteStiel", n)
			d.k = teil("PusteKopf", n, Vector3(0, 1.25, 0))
		1:
			teil("GlockeStiel", n)
			d.k = teil("GlockeBluete", n, Vector3(0.72, 1.86, -0.05))
		2:
			d.st = []
			var y := 0.0
			for i in 5:
				d.st.append(teil("Stein%d" % i, n, Vector3(0, y, 0)))
				y += [0.34, 0.3, 0.27, 0.22, 0.18][i] - 0.02
		3:
			teil("Trommelstamm", n)
			d.st = []
			for i in 3:
				d.st.append(teil("TrommelFell", n, Vector3(-0.85 + 0.85 * i, 0.98, 0), [0.4, 0.34, 0.27][i]))
			var sb := saeule(n, 0.5, 2.6)
			sb.position = Vector3(0, 0.5, 0)
			sb.rotation.z = PI / 2
		4:
			d.l = teil("SchneckeLeib", n)
			d.k = teil("SchneckeHaus", n, Vector3(0, 0, 0.1))
			saeule(n, 0.45, 0.8, Vector3(0, 0, 0.1))
		5:
			teil("WindradStab", n)
			d.k = teil("WindradRad", n, Vector3(0, 1.86, -0.14))
			d.v = 0.6
		6:
			teil("Vogelhaus", n)
			d.k = teil("Hausvogel", n, Vector3(0, 1.72, -0.12), 0.95)
		7:
			teil("Pumpe", n)
			d.k = teil("PumpeHebel", n, Vector3(0, 1.22, 0.12))
		8:
			teil("KicherStiel", n)
			d.k = teil("KicherHut", n, Vector3(0, 0.68, 0))
			for x in [[Vector3(0.62, 0, 0.12), 0.55], [Vector3(-0.5, 0, 0.3), 0.42]]:
				teil("KicherStiel", n, x[0], x[1])
				teil("KicherHut", n, x[0] + Vector3(0, 0.68 * x[1], 0), x[1])
		9:
			teil("SpieldoseKasten", n)
			d.k = teil("SpieldoseDeckel", n, Vector3(0, 0.62, 0.4))
			d.l = teil("SpieldoseKurbel", n, Vector3(0.38, 0.3, 0))
			d.tz = teil("SpieldoseTanz", n, Vector3(0, 0.05, 0), 1.35)
			d.tz.visible = false
		10:
			teil("WirrPfosten", n)
			d.st = []
			for i in 3:
				var g := gelenk(Vector3(0, 2.2 - 0.42 * i, 0), n)
				g.rotation.y = i * 2.1 + d.t
				teil("WirrSchild%d" % i, g)
				d.st.append(g)
		11:
			teil("HampelLeib", n)
			d.st = []
			for x in [["HampelArm", 0.3, 1.52], ["HampelArm", -0.3, 1.52], ["HampelBein", 0.14, 0.9], ["HampelBein", -0.14, 0.9]]:
				d.st.append(teil(x[0], n, Vector3(x[1], x[2], -0.05)))
			d.l = teil("HampelSchnur", n, Vector3(0, 0.9, -0.12))
			d.v = 0.0


func bewegen(_k: Vector2i, d: Dictionary, delta: float) -> void:
	d.t += delta
	var t: float = d.t
	match int(d.art):
		0, 1:
			d.k.rotation.z = sin(t * 1.3) * 0.05 + float(d.get("wackel", 0.0)) * sin(t * 13.0)
			d["wackel"] = move_toward(float(d.get("wackel", 0.0)), 0.0, delta * 0.35)
		4:
			if not d.get("zu", false):
				d.l.scale = Vector3(1, 1, 1.0 + 0.05 * sin(t * 1.6))
		5:
			d.v = lerpf(d.v, 0.6 + 0.4 * sin(t * 0.7), minf(1.0, delta * 0.35))
			d.k.rotation.z += d.v * delta
		8:
			d.k.rotation.z = sin(t * 1.1) * 0.04
		11:
			d.v = move_toward(d.v, 0.0, delta * 0.8)
			var h: float = absf(sin(t * 9.0)) * d.v
			for i in 4:
				var s := 1.0 if i % 2 == 0 else -1.0
				d.st[i].rotation.z = s * (0.12 + (2.3 if i < 2 else 1.2) * h)


# ---------------------------------------------------------------- Benutzen

func target(p: Vector3) -> Array:
	for k in da:
		var d: Dictionary = da[k]
		if main._flat(p).distance_squared_to(d.o[0]) < 16.0 and fk.schaut(d.o[0] + Vector3(0, ARTEN[d.art][1], 0), 3.6, 0.8):
			return ["ding", k]
	return []


func prompt(t: Array) -> String:
	return "[E] " + tr(ARTEN[da[t[1]].art][0]) if da.has(t[1]) else ""


func use(t: Array) -> void:
	will(t[1])


func tat(s: int, k: Vector2i, _i: int) -> void:
	anfass[k] = int(anfass.get(k, 0)) + 1
	var a := art_von(k)
	melde(k, "an", [int(anfass[k]), randi() % 60])
	if Time.get_ticks_msec() - int(zuletzt.get(k, -99999)) > 90000:  # dieselbe Sache zählt nicht dauernd
		zuletzt[k] = Time.get_ticks_msec()
		main.geschichten.auftrag("wegding", 1)
	var schon := "wd%d_%d" % [k.x, k.y]
	if int(anfass[k]) % 3 == 0 and fk.heute_frei(s, "wegding", FUNDE) and fk.heute_frei(s, schon, 1):
		fk.heute_plus(s, "wegding")
		fk.heute_plus(s, schon)
		main._give(s, ARTEN[a][3], int(ARTEN[a][4]))
		main._tell(s, ARTEN[a][5])


static func halb(n: int) -> float:
	return pow(2.0, n / 12.0)


## Alle: zum n-ten Mal angefasst, z = Zufallszahl vom Host
func fx(_k: Vector2i, d: Dictionary, _was: String, a: Array) -> void:
	var n := int(a[0])
	var z := int(a[1])
	var dritte := n % 3 == 0
	match int(d.art):
		0:
			if d.get("kahl", false):
				d["wackel"] = 0.3
				ton("raschel", d, -4.0, 1.4)
				return
			d["kahl"] = true
			ton("pusten", d, 2.0)
			d.k.visible = false
			for i in 7 if main.mobile else 13:
				var w := i * 2.4
				var m := teil("PusteSamen", d.n, Vector3(cos(w) * 0.3, 1.3 + 0.1 * (i % 4), sin(w) * 0.3), 1.4)
				var tw := m.create_tween().set_parallel()
				var ziel := Vector3(cos(w) * 1.6 + 2.5, randf_range(2.6, 5.0), sin(w) * 1.6 + 2.2)
				tw.tween_property(m, "position", ziel, randf_range(3.0, 5.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw.tween_property(m, "rotation", Vector3(randf_range(-1, 1), randf_range(2, 6), randf_range(-1, 1)), 5.0)
				tw.chain().tween_property(m, "scale", Vector3.ONE * 0.01, 0.6)
				tw.chain().tween_callback(m.queue_free)
			nach(d, 14.0, func():
				d["kahl"] = false
				d.k.visible = true
				d.k.scale = Vector3.ONE * 0.05
				d.k.create_tween().tween_property(d.k, "scale", Vector3.ONE, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				ton("pling", d, -6.0, 1.5))
		1:
			d["wackel"] = 0.5
			ton("glocke", d, 0.0, halb(JAKOB[(n - 1) % JAKOB.size()]))
			main.chips(d.n.to_global(Vector3(0.72, 1.2, -0.05)), Color(1, 0.85, 0.4), 6)
			if n % JAKOB.size() == 0:
				sagen(d, 2.4, "Bruder Jakob ist wach!", 3.0)
				ton("applaus", d, -6.0)
		2:
			if dritte:  # er fällt um und klettert wieder aufeinander
				ton("klack", d, 3.0, 0.7)
				for i in range(1, 5):
					var s: Node3D = d.st[i]
					var h: float = s.position.y
					var w := i * 1.7
					var tw := s.create_tween()
					tw.tween_property(s, "position", Vector3(cos(w) * 0.75, 0.0, sin(w) * 0.75), 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
					tw.tween_interval(2.2 + 0.45 * i)
					tw.tween_callback(func(): ton("klack", d, 0.0, 0.9 + 0.12 * i))
					tw.tween_property(s, "position", Vector3(0, h + 0.5, 0), 0.22)
					tw.tween_property(s, "position", Vector3(0, h, 0), 0.12)
				sagen(d, 1.7, STEIN_SAGT[z % STEIN_SAGT.size()], 3.2)
			else:
				ton("klack", d, 0.0, 1.0 + 0.1 * n)
				for i in range(1, 5):
					var tw := (d.st[i] as Node3D).create_tween()
					tw.tween_property(d.st[i], "rotation:z", 0.12 * i, 0.1)
					tw.tween_property(d.st[i], "rotation:z", -0.09 * i, 0.16)
					tw.tween_property(d.st[i], "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		3:
			var i := [0, 2, 1, 2, 0, 0, 1, 2][(n - 1) % 8] as int
			ton("bongo", d, 2.0, [0.75, 1.0, 1.3][i])
			pop(d.st[i], 0.3, 0.4)
			main.chips(d.n.to_global(Vector3(-0.85 + 0.85 * i, 1.1, 0)), FARBE[3], 4)
			if n % 8 == 0:  # die Frösche trommeln zurück
				for q in 5:
					nach(d, 0.5 + 0.22 * q, func(): ton("quak", d, 0.0, [1.0, 1.0, 1.3, 1.0, 1.5][q]))
		4:
			if d.get("zu", false):
				ton("klopf", d, -2.0, 1.4)
				pop(d.k, 0.12)
				return
			d["zu"] = true
			ton("plumps", d, -6.0, 1.7)
			var tw := (d.l as Node3D).create_tween()
			tw.tween_property(d.l, "scale", Vector3(0.4, 0.4, 0.15), 0.12)
			tw.tween_interval(2.4)
			tw.tween_property(d.l, "scale", Vector3(0.9, 0.9, 0.7), 1.3)
			tw.tween_property(d.l, "scale", Vector3.ONE, 0.6)
			tw.tween_callback(func(): d["zu"] = false)
			pop(d.k, 0.15)
			nach(d, 2.8, func(): sagen(d, 1.6, SCHNECKE_SAGT[z % SCHNECKE_SAGT.size()], 3.4))
		5:
			d.v = 26.0
			ton("wusch", d, -2.0, 0.9 + 0.15 * (n % 3))
			if dritte and not d.get("fliegt", false):  # zu viel Schwung: das Rad hebt ab und kommt wieder
				d["fliegt"] = true
				ton("huiii", d, 0.0, 1.3)
				var h: Vector3 = d.k.position
				var tw := (d.k as Node3D).create_tween()
				tw.tween_property(d.k, "position", h + Vector3(0.6, 4.2, 0.5), 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw.tween_property(d.k, "position", h + Vector3(-0.5, 2.4, -0.3), 1.1).set_trans(Tween.TRANS_SINE)
				tw.tween_property(d.k, "position", h, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
				tw.tween_callback(func():
					ton("klack", d, 0.0, 1.3)
					d["fliegt"] = false)
		6:
			ton("klopf", d, 0.0, 1.2)
			if d.get("raus", false):
				return
			d["raus"] = true
			var tw := (d.k as Node3D).create_tween()
			tw.tween_interval(0.35)
			tw.tween_property(d.k, "position:z", -0.52, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func():
				ton("kuckuck" if dritte else "kueken", d, 0.0, 1.2)
				sagen(d, 2.7, VOGEL_SAGT[z % VOGEL_SAGT.size()], 2.8))
			tw.tween_property(d.k, "rotation:y", 0.7, 0.4).set_delay(0.6)
			tw.tween_property(d.k, "rotation:y", -0.7, 0.5).set_delay(0.5)
			tw.tween_property(d.k, "rotation:y", 0.0, 0.2)
			tw.tween_property(d.k, "position:z", -0.12, 0.15).set_delay(0.5)
			tw.tween_callback(func():
				ton("klack", d, -4.0, 1.5)
				d["raus"] = false)
		7:
			var tw := (d.k as Node3D).create_tween()
			tw.tween_property(d.k, "rotation:x", -0.7, 0.16)
			tw.tween_property(d.k, "rotation:x", 0.0, 0.25)
			ton("creak", d, -4.0, 1.5)
			var viel := 10 if dritte else 2
			for i in viel:
				nach(d, 0.2 + 0.05 * i, func():
					var m := teil("Tropfen", d.n, Vector3(0, 0.75, -0.5), 1.3)
					var tw2 := m.create_tween()
					tw2.tween_property(m, "position", Vector3(randf_range(-0.12, 0.12), 0.42, -0.8 - randf() * 0.15), 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
					tw2.tween_callback(m.queue_free))
			nach(d, 0.45, func():
				ton("platsch" if dritte else "blubber", d, -3.0, 1.3)
				main.chips(d.n.to_global(Vector3(0, 0.6, -0.85)), FARBE[7], 14 if dritte else 5))
			if dritte:
				nach(d, 0.8, func(): ton("ente", d, 0.0, 1.2))
		8:
			ton("kicher", d, 1.0, 1.25 + 0.08 * (n % 3))
			pop(d.k, 0.35, 0.8)
			if dritte:
				sagen(d, 1.5, "Ha ... ha ... hatschi!", 2.4)
				nach(d, 0.9, func():
					ton("boing", d, 2.0, 0.8)
					main.chips(d.o[0] + Vector3(0, 0.9, 0), FARBE[8], 30)
					var h: Vector3 = d.k.position
					var tw := (d.k as Node3D).create_tween()
					tw.tween_property(d.k, "position:y", h.y + 1.5, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
					tw.tween_property(d.k, "position:y", h.y, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
					var lp = main.local_player  # wer daneben steht, hüpft mit
					if lp.ride_t < 0.0 and lp.is_on_floor() and main._flat(lp.global_position).distance_to(d.o[0]) < 4.5:
						lp.velocity.y = 7.5)
			else:
				sagen(d, 1.5, PILZ_SAGT[z % PILZ_SAGT.size()], 2.2)
		9:
			if d.get("spielt", false):
				ton("klack", d, -6.0, 1.6)
				return
			d["spielt"] = true
			d.tz.visible = true
			var tw := (d.k as Node3D).create_tween()
			tw.tween_property(d.k, "rotation:x", 1.9, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var lang := DOSE.size() * 0.34 + 0.8
			(d.l as Node3D).create_tween().tween_property(d.l, "rotation:x", TAU * 4.0, lang).from(0.0)
			var t2 := (d.tz as Node3D).create_tween()
			t2.tween_property(d.tz, "position:y", 0.62, 0.45).from(0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t2.tween_property(d.tz, "rotation:y", TAU * 3.0, lang - 0.9).from(0.0)
			t2.tween_property(d.tz, "position:y", 0.05, 0.3)
			t2.tween_callback(func():
				d.tz.visible = false
				d.k.rotation.x = 0.0
				ton("klack", d, -2.0, 1.1)
				d["spielt"] = false)
			for i in DOSE.size():
				nach(d, 0.4 + 0.34 * i, func(): ton("z_kling", d, -4.0, halb(DOSE[i]) * (1.0 if not dritte else 1.33)))
		10:
			ton("creak", d, 0.0, 1.2)
			for i in 3:
				var tw := (d.st[i] as Node3D).create_tween()
				tw.tween_property(d.st[i], "rotation:y", d.st[i].rotation.y + (TAU * (2 + i) + float((z * (i + 3)) % 60) / 10.0) * (1.0 if i % 2 == 0 else -1.0), 1.6 + 0.3 * i).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			nach(d, 1.7, func():
				ton("klack", d, -2.0, 0.9)
				sagen(d, 3.0, WEG_SAGT[z % WEG_SAGT.size()], 3.6))
		11:
			d.v = 1.0
			d.t = 0.0
			ton("klack", d, 0.0, 1.2)
			var tw := (d.l as Node3D).create_tween()
			tw.tween_property(d.l, "position:y", 0.7, 0.1)
			tw.tween_property(d.l, "position:y", 0.9, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			for i in 3:
				nach(d, 0.12 + 0.35 * i, func(): ton("holzblock", d, -4.0, 1.0 + 0.2 * i))
			if dritte or n == 1:
				sagen(d, 2.9, HAMPEL_SAGT[z % HAMPEL_SAGT.size()], 2.0)
	if dritte:
		main.chips(d.o[0] + Vector3(0, ARTEN[d.art][1], 0), FARBE[d.art], 10)


func selbsttest() -> Array:
	var f := []
	var gibt := {}
	var probiert := {}
	for z in range(1, int(main.MAX_ZONE) + 1):
		for k in fk.waldplatz.liste(z, "ding"):
			var a := art_von(k)
			gibt[a] = int(gibt.get(a, 0)) + 1
			if probiert.has(a):
				continue
			probiert[a] = true
			var d := probe_an(k, z, "ding")
			for i in 3:
				ms.clear()
				req_tat(k, 0)
				fx(k, d, "an", [i + 1, i])
				bewegen(k, d, 0.1)
			if not d.n.get_child_count() >= 2 or not main.ITEMS.has(ARTEN[a][3]):
				f.append("wegding %d leer" % a)
	if gibt.size() < ARTEN.size() or gibt.values().min() < 5:
		f.append("wegdinge ungleich verteilt %s" % gibt)
	if fk.heute_n(1, "wegding") != FUNDE:
		f.append("wegdinge: %d Funde am Tag statt %d" % [fk.heute_n(1, "wegding"), FUNDE])
	var k0: Vector2i = da.keys()[0]
	main.local_player.global_position = da[k0].o[0] + Vector3(30, 0, 0)
	ms.clear()
	var vorher := int(anfass.get(k0, 0))
	req_tat(k0, 0)
	if int(anfass.get(k0, 0)) != vorher:
		f.append("wegding aus 30 m benutzt")
	aufraeumen()
	anfass.clear()
	zuletzt.clear()
	return f


## --spass=wegdinge: jede Art einmal, mitten in der Bewegung
func posen() -> void:
	var gemacht := {}
	for z in range(2, int(main.MAX_ZONE) + 1):
		for k in fk.waldplatz.liste(z, "ding"):
			var a := art_von(k)
			if gemacht.has(a):
				continue
			gemacht[a] = true
			pose("ding%02d" % a, k, z, "ding", 0.45, func(kk, d): fx(kk, d, "an", [3, z]), [0.9, 0.3, 0.3, 0.1, 0.6, 1.2, 1.0, 0.45, 1.2, 1.6, 0.8, 0.15][a])
