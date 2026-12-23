extends RefCounted
## Update 171: Ein Grund, in alte Zonen zurückzugehen. In Zone 2, 4 und 6 steht eine runde Mauer mit einer zugewachsenen Tür.
## Ist das Camp ausgebaut (Festung, Baumhaus-Stadt, Dschungel-Dorf), hat man eine große Heckenschere und kommt hinein:
##   Garten     fünf Beete für die Blumen der Sonnenfinsternis, dazu eine Laterne für jeden Sternstein (himmel.gd)
##   Murmel     eine Murmelbahn einmal rundherum. Jeder bekommt einmal am Tag etwas aus dem Becher, in den die Murmel springt.
##   Karussell  mit Kurbel. Wer auf der Scheibe steht, fährt mit.
## x(): 0 zugewachsen, 1 offen, 2 Garten vollständig. Modelle: art/himmel.py (dort stehen dieselben Maße)

const HGLB := "res://models/himmel.glb"


class Hof extends "res://verb_ding.gd":
	const R := 5.9
	const TUER := Vector3(0, 1.3, -5.9)
	const NAME := ["Festung", "Baumhaus-Stadt", "Dschungel-Dorf"]
	var tuer: Node3D
	var ranken: Array = []
	var riegel: CollisionShape3D
	var auf := 0.0
	var n_ := 0
	var ruck := 0.0

	func tn() -> int:
		return z - sp.TUER

	## So weit muss das Camp ausgebaut sein (main.base_level)
	func bereit() -> bool:
		return int(main.base_level) >= 2 + tn()

	func teil(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
		var mi := modell(HGLB, mesh, pos, ry, eltern)
		mi.material_override = main.zonen.blick_stoff
		return mi

	func bauen() -> void:
		var hof: String = "Hof" + ["A", "B", "C"][tn()]
		koerper(teil(hof))
		teil(hof + "Efeu")
		tuer = gelenk(Vector3(-0.83, 0, -R))
		teil("HofTuer", Vector3.ZERO, 0.0, tuer)
		riegel = kiste(Vector3(1.8, 2.6, 0.3), TUER)
		ranken = []
		for i in 3:
			ranken.append(teil("HofRanke%d" % i, Vector3(0, 0, -R)))
		teil("HofSchild", Vector3(0, 3.22, -R - 0.05))
		var l: Label3D = sp.d.schild(_schild(), node, Vector3(0, 3.21, -R - 0.1), 38, Color(0.26, 0.14, 0.06), PI)
		l.line_spacing = -10.0
		l.double_sided = false
		licht(Vector3(0, 3.0, 0), Color(1.0, 0.82, 0.55), 9.0, 1.8)
		auf = 1.0 if x() > 0 else 0.0
		innen()
		zeigen()

	func _schild() -> String:
		return ""

	func innen() -> void:
		pass

	func drin(_delta: float) -> void:
		pass

	func zeigen() -> void:
		riegel.disabled = x() > 0

	func nah(delta: float) -> void:
		ruck = maxf(0.0, ruck - delta * 2.0)
		if x() > 0:
			auf = move_toward(auf, 1.0, delta * 0.7)
		tuer.rotation.y = -1.9 * smoothstep(0.0, 1.0, auf)
		for i in 3:
			ranken[i].visible = x() == 0 and i >= n_
			ranken[i].rotation.z = sin(uhr * 24.0) * 0.04 * ruck
		if x() > 0:
			drin(delta)

	func bitte(s: int, was: String, i: int) -> void:
		if was == "schnitt":
			if x() > 0 or not bereit() or not bei(s, welt(TUER), 5.5):
				return
			n_ += 1
			alle("schnitt", [n_])
			if n_ >= 3:
				merke(1)
				sp.fertig(z, s, 2.4)
				main.sync_prog.rpc(main.prog)
			return
		if x() > 0:
			wunsch(s, was, i)

	func wunsch(_s: int, _was: String, _i: int) -> void:
		pass

	func passiert(_was: String, _d: Array) -> void:
		pass

	func fx(was: String, d: Array) -> void:
		if was != "schnitt":
			passiert(was, d)
			return
		n_ = int(d[0])
		ruck = 1.0
		ton("ritsch", welt(TUER), 0.0, 0.9 + 0.1 * n_)
		ton("raschel", welt(TUER), 2.0)
		funken(TUER + Vector3(0, 0.4, -0.5), Color(0.35, 0.62, 0.25), 26)
		sagen(["Schnipp!", "Schnapp!", "Die Tür geht auf!"][clampi(n_ - 1, 0, 2)], TUER + Vector3(0, 0.9, -1.0), 2.5)
		if n_ == 3:
			ton("tuer", welt(TUER), -4.0, 0.6)

	func target() -> Array:
		if x() == 0:
			return ["tuer"] if schaut(welt(TUER), 3.8, 0.7) and ich().z < -R + 0.5 else []
		return ziel_innen() if ich().length() < R + 0.6 else []

	func ziel_innen() -> Array:
		return []

	func prompt(t: Array) -> String:
		if t[0] == "tuer":
			return "[E] Die Ranken wegschneiden" if bereit() else "[E] An den Ranken ziehen"
		return wort(t)

	func wort(_t: Array) -> String:
		return ""

	func use(t: Array) -> void:
		if t[0] != "tuer":
			tun(t)
		elif bereit():
			will("schnitt")
		else:
			ruck = 1.0
			ton("raschel", welt(TUER), 0.0, 0.8)
			sagen(tr("Diese Ranken sind dick wie Arme. Baut euer Camp aus. In der Stufe \"%s\" gibt es eine große Heckenschere.") % tr(NAME[tn()]), TUER + Vector3(0, 1.0, -1.0), 6.0)

	func tun(t: Array) -> void:
		will(t[0], int(t[1]) if t.size() > 1 else 0)

	func aufmachen() -> Array:
		var f := []
		if main.local_player == null:
			return f
		main.local_player.global_position = welt(Vector3(0, 0.2, -7.4))
		var alt: int = main.base_level
		n_ = 0
		main.base_level = 1 + tn()
		bitte(1, "schnitt", 0)
		if n_ != 0 or bereit():
			f.append("verb tuer %d zu früh" % tn())
		main.base_level = 2 + tn()
		for i in 3:
			bitte(1, "schnitt", 0)
		if x() != 1 or not gefunden():
			f.append("verb tuer %d bleibt zu" % tn())
		nah(0.1)
		zeigen()
		main.base_level = alt
		return f

	func bild_zu(n: String) -> Array:
		return [n + "_zu", 0.45, Vector3(1.8, 0, -11.2), Vector3(0, 1.7, -R), 0.02, func():
			n_ = 0
			auf = 0.0
			sp.daten().x.erase(str(z))]

	func bild_auf(n: String, von: Vector3, zu: Vector3, neig := -0.12, zeit := 0.45, vorher := Callable()) -> Array:
		return [n, zeit, von, zu, neig, func():
			sp.daten().x[str(z)] = 1
			main.draussen.himmel.daten().merge({"b": [0, 1, 2, 3, 4], "n": 3}, true)
			if vorher.is_valid():
				vorher.call()]


## Garten der Nacht: hier wachsen die Blumen weiter, die man während der Sonnenfinsternis gepflückt hat
class Garten extends Hof:
	const BEETE := [60.0, 120.0, 180.0, 240.0, 300.0]
	const LATERNEN := [28.0, 332.0, 148.0]
	var blumen: Array = []
	var zettel: Array = []
	var laternen: Array = []

	func _schild() -> String:
		return "GARTEN DER NACHT\nBitte leise blühen."

	func innen() -> void:
		koerper(teil("GartenKram"))
		teil("GartenTeich")
		blumen = []
		zettel = []
		laternen = []
		for k in 5:
			var p: Vector3 = P(BEETE[k], 4.0, 0.2)
			var ry: float = deg_to_rad(180.0 - BEETE[k])
			var g := gelenk(p)
			for j in 3:
				teil("FBlume%d" % k, P(j * 120.0 + 20.0, 0.3), j * 1.7, g).scale = Vector3.ONE * (1.15 - 0.15 * j)
			licht(Vector3(0, 1.0, 0), Color(0.75, 0.85, 1.0), 2.6, 1.2, false, g)
			blumen.append(g)
			zettel.append(teil("GartenZettel", p, ry))
		for w in LATERNEN:
			var la := teil("GartenLaterne", P(w, 4.75), deg_to_rad(180.0 - w))
			licht(P(w, 4.3, 1.7), Color(1.0, 0.85, 0.5), 4.5, 1.6)
			laternen.append(la)
		staub(Vector3(0, 1.0, 0), Color(0.75, 0.95, 1.0), 14, 5.0, Vector3(0, 0.2, 0), 4.0, 0.045)
		zeigen()

	func zeigen() -> void:
		super()
		var b: Array = main.draussen.himmel.liste()
		for k in blumen.size():
			var da: bool = b.any(func(v): return int(v) == k)
			blumen[k].visible = da
			zettel[k].visible = not da
		for i in laternen.size():
			laternen[i].visible = i < main.draussen.himmel.stufe()

	func drin(_delta: float) -> void:
		for k in blumen.size():
			blumen[k].rotation.z = 0.05 * sin(uhr * 0.9 + k * 1.3)

	func ziel_innen() -> Array:
		for k in 5:
			if schaut(welt(P(BEETE[k], 4.0, 0.7)), 3.0, 0.85):
				return ["beet", k]
		return ["teich"] if schaut(welt(Vector3(0, 0.25, 0)), 2.9, 0.86) else []

	func wort(t: Array) -> String:
		if t[0] == "teich":
			return "[E] Ins Wasser schauen"
		return "[E] An der Blume riechen" if blumen[int(t[1])].visible else "[E] Den Zettel lesen"

	func tun(t: Array) -> void:
		if t[0] == "teich":
			will("teich")
			return
		var k := int(t[1])
		var h: Node = main.draussen.himmel
		var oben := P(BEETE[k], 4.0, 1.9)
		if blumen[k].visible:
			sagen(tr(h.BLUMEN[k][0]) + ": " + tr(h.BLUMEN[k][1]), oben, 5.0)
			ton("spieluhr", welt(oben), -6.0, h.KLANG[k])
			funken(oben - Vector3(0, 0.8, 0), h.FARBE[k], 8)
		else:
			sagen("Hier fehlt eine Blume. Sie geht nur auf, wenn es mitten am Tag dunkel wird.", oben, 5.0)

	func wunsch(s: int, was: String, _i: int) -> void:
		if was != "teich" or not bei(s, mitte(), 7.0):
			return
		var voll: bool = main.draussen.himmel.liste().size() >= 5
		if voll and x() == 1:
			merke(2)
			var m: float = sp.geld(40.0)
			for p in dabei(12.0):
				main._give(p.peer_id, "juwel", 1)
			main._send_team(0, "Der Garten der Nacht blüht! +%s Geld für alle!" % main.fmt(m))
			alle("bluet")
		else:
			alle("teich", [1 if voll else 0])

	func passiert(was: String, d: Array) -> void:
		var o := Vector3(0, 1.9, 0)
		if was == "bluet":
			sagen("Alle fünf Blumen sind da. Das Wasser fängt an zu leuchten.", o, 5.0)
			for i in 10:
				spaeter(0.25 * i, func():
					ton("spieluhr", welt(o), -3.0, main.draussen.himmel.KLANG[i % 5] * (1.0 if i < 5 else 2.0))
					funken(P(i * 36.0, 1.0, 0.6), main.draussen.himmel.FARBE[i % 5], 14))
		else:
			ton("platsch", welt(Vector3(0, 0.3, 0)), -8.0, 1.4)
			sagen("Im Wasser siehst du Sterne. Dabei ist es Tag." if int(d[0]) == 1 else "Du siehst dich. Und einen Frosch. Der Frosch sieht besser aus.", o, 4.5)

	func selbsttest() -> Array:
		var f := aufmachen()
		if main.local_player:
			main.draussen.himmel.daten()["b"] = [0, 1, 2, 3, 4]
			main.local_player.global_position = mitte() + Vector3(1.8, 0.2, 0)
			var g: float = main.money
			bitte(1, "teich", 0)
			var h: float = main.money
			bitte(1, "teich", 0)
			zeigen()
			if h <= g or main.money != h or x() != 2 or zettel[0].visible:
				f.append("verb garten")
			main.prog.erase("him")
		return f

	func bilder() -> Array:
		return [bild_zu("garten"), bild_auf("garten", Vector3(0.4, 0, -5.0), Vector3(0, 0.7, 1.5)), bild_auf("garten_nacht", Vector3(-1.4, 0, -4.0), Vector3(0.8, 0.8, 2.5), -0.1, 0.95)]


## Murmelbahn: einwerfen, mitlaufen, hoffen
class Murmel extends Hof:
	const LIFT := 1.3
	const ROLLT := 10.0
	const TRICHTER := 3.2
	const SPRUNG := 0.7
	const DAUER := LIFT + ROLLT + TRICHTER + SPRUNG
	const LIFT_P := 17.5
	const TOENE := [0, 2, 4, 5, 7, 9, 11, 12]
	const RAEDER := [205.0, 265.0]
	const GEWINN := ["Gold! Der Becher war voll Geld.", "Zwei Pilze. Riechen gut, wackeln ein bisschen.", "Zwei Bananen! Die Affen wissen nichts davon.", "Ein bisschen Kleingeld und ein Knopf.", "Eine Kokosnuss! Wie kam die da rein?"]
	var kugel: Node3D
	var lift: Node3D
	var raeder: Array = []
	var dreh := [0.0, 0.0]
	var pk := PackedVector3Array()
	var meter := PackedFloat32Array()
	var lauf_t := -1.0
	var becher := 0
	var ton_i := 0
	var ms := 0                    # Host: bis dahin rollt eine

	func _schild() -> String:
		return "MURMELBAHN\nEine nach der anderen!"

	static func bahn() -> PackedVector3Array:
		var a := PackedVector3Array()
		for i in 32:
			a.append(P(25.0 + i * 10.0, 4.7, 2.5 - 1.6 * i / 31.0))
		for q in [[338.0, 4.15, 0.87], [334.0, 3.4, 0.84], [328.0, 2.4, 0.81], [318.0, 1.35, 0.78]]:
			a.append(P(q[0], q[1], q[2]))
		return a

	func innen() -> void:
		koerper(teil("MurmelBahn"))
		pk = bahn()
		meter = PackedFloat32Array([0.0])
		for i in pk.size() - 1:
			meter.append(meter[i] + pk[i].distance_to(pk[i + 1]))
		lift = gelenk(P(LIFT_P, 4.7, 0.75))
		teil("MurmelLift", Vector3.ZERO, 0.0, lift)
		kugel = gelenk(P(LIFT_P, 4.7, 0.9))
		teil("Murmel", Vector3.ZERO, 0.0, kugel)
		raeder = []
		for w in RAEDER:
			raeder.append(teil("MurmelRad", P(w, 4.25, 2.5 - 1.6 * (w - 25.0) / 310.0 + 0.24)))

	## Wo ist die Murmel t Sekunden nach dem Einwerfen?
	func ort_bei(t: float) -> Vector3:
		if t < LIFT:
			return P(LIFT_P, 4.7, 0.9 + 1.65 * smoothstep(0.0, 1.0, t / LIFT))
		t -= LIFT
		if t < ROLLT:
			var u := t / ROLLT
			var s: float = (meter[meter.size() - 1] + 0.62) * (0.55 * u + 0.45 * u * u)
			if s < 0.62:
				return P(LIFT_P, 4.7, 2.55).lerp(pk[0], s / 0.62)
			s -= 0.62
			var i := clampi(meter.bsearch(s) - 1, 0, pk.size() - 2)
			return pk[i].lerp(pk[i + 1], (s - meter[i]) / (meter[i + 1] - meter[i]))
		t -= ROLLT
		if t < TRICHTER:
			var u := t / TRICHTER
			return P(318.0 - 1500.0 * u * (0.6 + 0.4 * u), lerpf(1.2, 0.12, u), lerpf(0.95, 0.62, u))
		var u := minf(1.0, (t - TRICHTER) / SPRUNG)
		if u < 0.3:  # durch das Loch, dann unten über das Brett in den Becher
			return P(100.0 + becher * 40.0, 0.12, lerpf(0.62, 0.42, u / 0.3))
		u = (u - 0.3) / 0.7
		return P(100.0 + becher * 40.0, lerpf(0.12, 1.75, u), lerpf(0.42, 0.24, u) + 0.16 * sin(u * PI))

	func drin(delta: float) -> void:
		for i in 2:
			dreh[i] = maxf(0.0, dreh[i] - delta * 2.4)
			raeder[i].rotation.y -= dreh[i] * delta * 3.0
		if lauf_t < 0.0:
			lift.position.y = move_toward(lift.position.y, 0.75, delta)
			return
		var vor := kugel.position
		lauf_t += delta
		kugel.position = ort_bei(lauf_t)
		lift.position.y = minf(kugel.position.y - 0.15, 2.4) if lauf_t < LIFT else move_toward(lift.position.y, 0.75, delta * 0.8)
		var v := kugel.position - vor
		if v.length() > 0.001 and lauf_t > LIFT:
			kugel.rotate(v.cross(Vector3.DOWN).normalized() if absf(v.normalized().y) < 0.95 else Vector3.RIGHT, v.length() / 0.13)
		var w := fposmod(rad_to_deg(atan2(kugel.position.x, -kugel.position.z)), 360.0)
		if lauf_t > LIFT and lauf_t < LIFT + ROLLT:
			if ton_i < 8 and w > 105.0 + ton_i * 10.0 and w < 200.0:
				ton("marimba", welt(kugel.position), 2.0, pow(2.0, TOENE[ton_i] / 12.0))
				ton_i += 1
			for i in 2:
				if absf(w - RAEDER[i]) < 4.0 and dreh[i] < 3.0:
					dreh[i] = 7.0
					ton("ratter", welt(kugel.position), -6.0, 1.4)
		elif ton_i == 8 and lauf_t >= LIFT + ROLLT:
			ton_i = 9
			ton("schnurr", welt(Vector3(0, 0.8, 0)), -2.0, 1.3)
		if lauf_t >= DAUER:
			lauf_t = -1.0
			ton("pop", welt(kugel.position), 2.0)
			ton("z_kling", welt(kugel.position), 3.0, 1.2)
			funken(kugel.position + Vector3(0, 0.2, 0), Color(1.0, 0.85, 0.4), 18)

	func wunsch(s: int, was: String, _i: int) -> void:
		if was != "murmel" or Time.get_ticks_msec() < ms or not bei(s, mitte(), 8.0):
			return
		ms = Time.get_ticks_msec() + int(DAUER * 1000.0) + 600
		var b := randi() % 5
		alle("los", [b])
		await sp.get_tree().create_timer(DAUER + 0.2).timeout
		if main.in_game and main._player(s) != null:
			gewinn(s, b)

	## Host: einmal am Tag je Spieler
	func gewinn(s: int, b: int) -> void:
		var tag: int = int(main.draussen.klima.tage())
		var e: Dictionary = sp.daten()
		if typeof(e.get("m")) != TYPE_DICTIONARY:
			e["m"] = {}
		var nm: String = main._pname(s)
		if int(e.m.get(nm, -1)) == tag:
			main._tell(s, "Der Becher ist heute schon leer. Rollen darf sie trotzdem.")
			return
		e.m[nm] = tag
		match b:
			0:
				sp.geld(10.0)
			1:
				main._give(s, "pilz", 2)
			2:
				main._give(s, "banane", 2)
			3:
				sp.geld(4.0)
			4:
				main._give(s, "kokos", 1)
		main._send_team(0, "")
		main.sync_prog.rpc(main.prog)
		main._tell(s, GEWINN[b])

	func passiert(_was: String, d: Array) -> void:
		becher = clampi(int(d[0]), 0, 4)
		lauf_t = 0.0
		ton_i = 0
		ton("ratter", welt(P(LIFT_P, 4.7, 1.0)), -4.0)

	func ziel_innen() -> Array:
		return ["murmel"] if lauf_t < 0.0 and schaut(welt(P(LIFT_P, 4.7, 1.0)), 3.2, 0.8) else []

	func wort(_t: Array) -> String:
		return "[E] Murmel einwerfen"

	func selbsttest() -> Array:
		var f := aufmachen()
		for b in 5:
			becher = b
			var alt := ort_bei(0.0)
			for i in range(1, 501):
				var p := ort_bei(DAUER * i / 500.0)
				if p.distance_to(alt) > 0.36 or p.y < 0.1 or p.length() > R:
					f.append("verb murmel springt %d %.2f" % [i, p.distance_to(alt)])
					break
				alt = p
		if main.local_player:
			var g: float = main.money
			gewinn(1, 0)
			var h: float = main.money
			gewinn(1, 0)
			if h <= g or main.money != h:
				f.append("verb murmel lohn")
		return f

	func bilder() -> Array:
		return [bild_zu("murmel"), bild_auf("murmel", Vector3(-0.7, 0, -4.9), Vector3(0.4, 1.0, 1.0), -0.06, 0.45, func(): passiert("", [2])),
			bild_auf("murmel_b", Vector3(-2.6, 0, 2.4), Vector3(1.4, 1.2, -0.6), -0.12, 0.45, func():
				passiert("", [0])
				lauf_t = LIFT + ROLLT - 1.9)]


## Karussell: kurbeln und mitfahren
class Karussell extends Hof:
	const SCHEIBE_R := 3.4
	const KURBEL := 150.0
	const LIED := [0, 4, 7, 12, 7, 9, 7, 5, 4, 2, 5, 7, 11, 9, 7, 5, 2, 0, 4, 9, 7, 4, 5, 4, 2, 0]      # eigener Karussell-Walzer (Update 187)
	const DAUERN := [1, 1, 1, 2, 1, 1, 1, 1, 3, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 2, 1, 1, 1, 1, 3]
	var scheibe: Node3D
	var tiere: Array = []
	var affen: Array = []
	var kurbel: Node3D
	var v := 0.0
	var dreh := 0.0
	var ton_t := 0.0
	var ton_i := 0
	var ms := {}

	func _schild() -> String:
		return "KARUSSELL\nHälse festhalten!"

	func innen() -> void:
		koerper(teil("KaruKram"))
		scheibe = gelenk(Vector3.ZERO)
		teil("KaruScheibe", Vector3.ZERO, 0.0, scheibe)
		rohr(SCHEIBE_R, 0.34, Vector3.ZERO)
		rohr(0.5, 3.4, Vector3.ZERO)
		tiere = []
		for i in 6:
			var w := i * 60.0 + 30.0
			tiere.append(teil("KaruTier%d" % i, P(w, 2.4, 1.1), deg_to_rad(90.0 - w), scheibe))
		affen = []
		for i in 2:
			var w := i * 180.0 + 60.0
			var a: Dictionary = preload("res://figuren.gd").bauen(main, scheibe, "affe", P(w, 1.5, 0.34), deg_to_rad(90.0 - w))
			(a.n as Node3D).scale = Vector3.ONE * 0.85
			affen.append(a)
		kurbel = gelenk(P(KURBEL, 4.42, 1.1))
		kurbel.rotation.y = deg_to_rad(-(KURBEL + 180.0))
		teil("KaruKurbel", Vector3.ZERO, 0.0, kurbel)
		licht(Vector3(0, 2.6, 0), Color(1.0, 0.8, 0.5), 6.0, 2.2, false, scheibe)

	func physik(delta: float) -> void:
		if x() == 0 or v <= 0.0:
			return
		v = maxf(0.0, v - delta * 0.09)
		dreh = fposmod(dreh + v * delta, TAU)
		if node == null:  # der Host rechnet auch, wenn er weit weg ist
			return
		var alt := scheibe.global_transform
		scheibe.rotation.y = dreh
		mitnehmen(alt, scheibe.global_transform, AABB(Vector3(-SCHEIBE_R, 0.2, -SCHEIBE_R), Vector3(SCHEIBE_R * 2.0, 1.6, SCHEIBE_R * 2.0)))

	func drin(delta: float) -> void:
		kurbel.rotation.z += v * delta * 3.0
		var stark := clampf(v, 0.0, 1.0)
		for i in 6:
			tiere[i].position.y = 1.1 + 0.2 * stark * sin(uhr * 2.4 + i * 1.6)
		for i in affen.size():
			var a: Dictionary = affen[i]
			var hoch := 0.3 + 2.5 * stark
			a.arm_l.rotation = Vector3(hoch + 0.25 * sin(uhr * 7.0 + i), 0, -0.2)
			a.arm_r.rotation = Vector3(hoch + 0.25 * sin(uhr * 7.6 + i), 0, 0.2)
			a.kopf.rotation.y = 0.4 * sin(uhr * 0.8 + i * 2.0)
		if v < 0.12:
			return
		ton_t -= delta
		if ton_t <= 0.0:
			ton_i = (ton_i + 1) % LIED.size()
			ton_t = float(DAUERN[ton_i]) * 0.34 / clampf(0.55 + v * 0.45, 0.6, 1.3)
			ton("marimba", welt(Vector3(0, 2.6, 0)), -2.0, pow(2.0, LIED[ton_i] / 12.0) * 0.9)

	func wunsch(s: int, was: String, _i: int) -> void:
		if was != "kurbel" or not bei(s, mitte(), 8.0) or Time.get_ticks_msec() - int(ms.get(s, -9999)) < 250:
			return
		ms[s] = Time.get_ticks_msec()
		var neu := minf(1.7, v + 0.38)
		alle("kurbel", [neu, dreh])
		v = neu

	func passiert(_was: String, d: Array) -> void:
		if v < 0.05:
			sagen("Festhalten!", Vector3(0, 2.3, 0), 2.0)
			ton("quiek", welt(Vector3(0, 1.5, 0)), -4.0, 1.2)
		v = float(d[0])
		if absf(angle_difference(dreh, float(d[1]))) > 0.35:  # alle sehen dieselben Tiere an derselben Stelle
			dreh = float(d[1])
		ton("creak", welt(P(KURBEL, 4.5, 1.1)), -4.0, 1.1 + 0.2 * v)

	func ziel_innen() -> Array:
		return ["kurbel"] if schaut(welt(P(KURBEL, 4.5, 1.1)), 3.0, 0.8) else []

	func wort(_t: Array) -> String:
		return "[E] Kurbeln! Dann schnell aufspringen."

	func selbsttest() -> Array:
		var f := aufmachen()
		if main.local_player:
			main.local_player.global_position = welt(P(90.0, 2.6, 0.36))
			ms = {}
			bitte(1, "kurbel", 0)
			var war: Vector3 = main.local_player.global_position
			for i in 30:
				physik(0.05)
			if v <= 0.0 or main.local_player.global_position.distance_to(war) < 0.4:
				f.append("verb karussell nimmt keinen mit")
		return f

	func bilder() -> Array:
		return [bild_zu("karussell"), bild_auf("karussell", Vector3(1.3, 0, -5.1), Vector3(-0.4, 1.4, 0), 0.06, 0.45, func(): v = 0.9),
			bild_auf("karussell_nacht", Vector3(-0.5, 0, -10.0), Vector3(0, 2.2, 0), 0.05, 0.95, func(): v = 0.9)]
