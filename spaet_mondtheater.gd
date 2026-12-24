extends "res://spaet_ding.gd"
## zonen183, Zone 19: das Mondtheater. Unter einem Riesenpilz steht eine Bühne mit leuchtender Leinwand. Wer auf der Bühne steht, wirft einen
## großen Schatten darauf (Holzfäller, Bär, Affe oder Eule, aus der Kiste). Der Gong startet reihum eines von drei Stücken, die man mit dem
## eigenen Schatten spielt: den dicken Baum fällen, Sterne pflücken, den müden Mond ins Wolkenbett schieben.
## Die Schatten rechnet jeder Rechner selbst aus den Spieler-Orten. Der Host zählt den Fortschritt (wert), alle zeigen ihn.

const MGLB := "res://models/mondtheater.glb"
const BODEN := 0.89
const LW := 6.5                # Leinwand wie in art/mondtheater.py: halbe Breite, unten, oben, Tiefe
const LU := 1.6
const LO := 9.3
const LZ := 2.6
const GONG := Vector3(-6.3, 2.2, -1.4)
const KISTE := Vector3(6.3, 1.6, -1.3)
const FIGUREN := [["Mann", 1.3, "Holzfäller"], ["Baer", 1.35, "Bär"], ["Affe", 1.15, "Affe"], ["Eule", 1.2, "Eule"]]
const BAUM := 0
const STERNE := 1
const MOND := 2
const TITEL := ["Der dicke Baum", "Die Sternenernte", "Der müde Mond"]
const HILFE := ["Der dicke Baum: Stellt euch davor und schwingt eure Axt!", "Die Sternenernte: Springt hoch und pflückt alle Sterne!", "Der müde Mond: Stellt euch neben ihn und schiebt ihn bis ins Wolkenbett!"]
const HIEBE := 14
const BAUM_X := 3.0
const STERN_X := [-5.0, -3.0, -1.0, 1.0, 3.0, 5.0]
const ALLE_STERNE := 63
const MOND_X := [-3.9, 2.9]
const AUF := 1.2               # so lange ist der Vorhang vor dem Umbau zu
const ENDE := 7.0
const LEER := 25.0             # ohne Spieler auf der Bühne ist nach dieser Zeit Schluss

var stueck := 0
var t := -1.0                  # Sekunden seit dem Gong, -1 = kein Stück
var wert := 0.0                # Hiebe, Sterne (Bits) oder Weg des Mondes 0..1
var ende := -1.0               # Sekunden seit dem Schluss
var masken := {}               # peer -> Figur
var letzter := {}
var leer := 0.0
var tempo := {}                # Host: peer -> letztes x auf der Bühne
var belohnt := false
var halt := false
var zeigt := 0.0               # wert, weich nachgeführt
var wackel := 0.0
var schwung := 0.0             # Gong
var klatsch := 0.0
var zu := 0.0                  # Vorhang 0 offen, 1 zu
var ruhe := 1.0
var schatten := {}             # peer -> {n, arm, maske, x, w, seite}
var vorhang: Array = []
var kulisse: Array = []        # je Stück ein Knoten
var baum: Node3D
var sterne: Array = []
var mond: Node3D
var gong: Node3D
var publikum: Array = []
var sichel: Node3D
var hut: Node3D
var pausen: Array = []
var tinte: StandardMaterial3D


func _ding(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	return teil_aus(MGLB, mesh, pos, ry, eltern)


func _flach(mesh: String, pos: Vector3, eltern: Node3D = null) -> MeshInstance3D:
	var m := _ding(mesh, pos, 0.0, eltern)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 110.0
	m.material_override = tinte
	return m


func _figur(art: int) -> Dictionary:
	var n := Node3D.new()
	node.add_child(n)
	_flach(FIGUREN[art][0], Vector3.ZERO, n)
	return {"n": n, "arm": _flach("Arm", Vector3(0.12, FIGUREN[art][1], 0), n), "maske": art, "x": 0.0, "w": 0.0, "seite": 1.0}


func bauen() -> void:
	tinte = StandardMaterial3D.new()  # Schatten kennen kein Licht, sonst wird die gespiegelte Figur grau
	tinte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tinte.vertex_color_use_as_albedo = true
	tinte.cull_mode = BaseMaterial3D.CULL_DISABLED
	schatten.clear()
	hut = _ding("Hut", Vector3(0, 29, 6))
	sichel = _ding("Sichel", Vector3(0, 36, 6))
	for m in [_ding("Stiel"), hut, sichel]:
		m.visibility_range_end = 420.0
	_ding("Buehne")
	_ding("Baenke")
	publikum = [_ding("PublikumA"), _ding("PublikumB")]
	vorhang = [_ding("Vorhang", Vector3(-LW - 0.08, 1.5, LZ - 0.3)), _ding("Vorhang", Vector3(LW + 0.08, 1.5, LZ - 0.3), PI)]
	_ding("Gestell", Vector3(GONG.x, BODEN, GONG.z))
	gong = _ding("Gong", Vector3(GONG.x, BODEN + 2.3, GONG.z))
	_ding("Kiste", Vector3(KISTE.x, BODEN, KISTE.z))
	kulisse = []
	for i in 3:
		var k := Node3D.new()
		node.add_child(k)
		kulisse.append(k)
	baum = _flach("Baum", Vector3(BAUM_X, LU, LZ - 0.06), kulisse[BAUM])
	sterne = []
	for x in STERN_X:
		sterne.append(_flach("Stern", Vector3(x, LU + 4.7, LZ - 0.06), kulisse[STERNE]))
	mond = _flach("Mond", Vector3(MOND_X[0], LU, LZ - 0.07), kulisse[MOND])
	_flach("Wolke", Vector3(4.6, LU, LZ - 0.1), kulisse[MOND])
	pausen = [_figur(1), _figur(3)]
	# Festes
	kiste(Vector3(15.2, BODEN, 5.4), Vector3(0, BODEN * 0.5, 0))
	kiste(Vector3(14.4, 9.0, 0.3), Vector3(0, 4.9, LZ + 0.1))
	rohr(2.4, 12.0, Vector3(0, 0, 7.1))
	for s in [-1.0, 1.0]:
		rohr(0.6, 10.0, Vector3(s * (LW + 0.55), 0, LZ + 0.1))
		kiste(Vector3(2.2, 0.16, 2.1), Vector3(s * 5.4, 0.42, -3.4), null, Vector3(0.46, 0, 0))
		kiste(Vector3(3.6, 0.66, 0.65), Vector3(s * 3.6, 0.33, -6.2))
		kiste(Vector3(4.2, 0.66, 0.65), Vector3(s * 4.3, 0.33, -8.6))
		rohr(0.18, 1.6, Vector3(s * 1.5, 0, -9.9))
	for p in [[-4.4, 6.2], [3.1, 6.2], [5.6, 8.6], [-3.0, 8.6], [-2.8, 6.2], [4.7, 6.2], [3.2, 8.6], [-5.4, 8.6]]:
		rohr(0.42, 2.0, Vector3(p[0], 0, -p[1]))
	kiste(Vector3(1.6, 1.0, 0.95), Vector3(KISTE.x, BODEN + 0.5, KISTE.z))
	kiste(Vector3(2.0, 2.4, 0.25), Vector3(GONG.x, BODEN + 1.2, GONG.z))
	licht(Vector3(0, 4.5, -1.6), Color(1.0, 0.9, 0.65), 13.0, 1.8)
	licht(Vector3(0, 20.0, -1.0), Color(0.45, 0.95, 0.9), 22.0, 1.6)
	var sporen := staub(Vector3(0, 27.0, 5.0), Color(0.6, 1.0, 0.92), 36, 9.0, Vector3(0, -1.6, 0), 8.0, 0.14, 0.12)
	sporen.visibility_range_end = 260.0
	zeigt = wert
	zu = 1.0 if t >= 0.0 and t < AUF else 0.0


# ---------------------------------------------------------------- Spiel

func auf_buehne(l: Vector3) -> bool:
	return absf(l.x) < 7.4 and l.z > -2.8 and l.z < LZ and l.y > 0.5 and l.y < 5.0


## Schatten-Ort auf der Leinwand
static func bild_x(l: Vector3) -> float:
	return clampf(l.x * 0.92, -LW + 0.7, LW - 0.7)


func laeuft() -> bool:
	return t > AUF + 1.0 and ende < 0.0


func fertig() -> bool:
	return wert >= HIEBE if stueck == BAUM else int(wert) == ALLE_STERNE if stueck == STERNE else wert >= 1.0


## Host: was ein Spieler auf der Bühne gerade tut. sprung = Meter über dem Boden, vx = Tempo zur Seite. Ergebnis ist der neue wert.
func spielt(p: int, x: float, sprung: float, hackt: bool, vx: float, delta: float) -> float:
	match stueck:
		BAUM:
			if hackt and absf(x - BAUM_X) < 2.7 and uhr >= float(letzter.get(p, 0.0)):
				letzter[p] = uhr + 0.5
				return minf(HIEBE, wert + 1.0)
		STERNE:
			if sprung > 0.35:
				for i in STERN_X.size():
					if absf(x - STERN_X[i]) < 0.85:
						return float(int(wert) | (1 << i))
		MOND:
			var weg := mond_x(wert) - x
			if vx > 0.6 and weg > -0.3 and weg < 3.0:
				return minf(1.0, wert + 0.17 * delta)
	return wert


static func mond_x(w: float) -> float:
	return lerpf(MOND_X[0], MOND_X[1], w)


func lauf(delta: float) -> void:
	if halt or t < 0.0:
		return
	t += delta
	if ende >= 0.0:
		ende += delta
		if ende > ENDE:
			_aus()
		return
	if not multiplayer.is_server() or t < AUF + 1.0:
		return
	var neu := wert
	leer += delta
	for p in main.players_node.get_children():
		var l := hier(p.global_position)
		if not auf_buehne(l):
			tempo.erase(p.peer_id)
			continue
		leer = 0.0
		var x := bild_x(l)
		var vx: float = lerpf(tempo[p.peer_id][1], (x - tempo[p.peer_id][0]) / maxf(delta, 0.001), 0.15) if tempo.has(p.peer_id) else 0.0
		tempo[p.peer_id] = [x, vx]
		wert = spielt(p.peer_id, x, l.y - BODEN, p.chopping, vx, delta)
	var jetzt := wert
	wert = neu
	if jetzt > neu and (stueck != MOND or int(jetzt * 40.0) > int(neu * 40.0) or jetzt >= 1.0):
		sp.fx.rpc(z, "wert", [jetzt])
	wert = jetzt
	if fertig():
		_schluss()
	elif leer > LEER:
		sp.fx.rpc(z, "aus", [])


func _schluss() -> void:
	sp.fx.rpc(z, "schluss", [])
	for p in main.players_node.get_children():
		if p.global_position.distance_to(mitte()) < 13.0 and not sp.lohn(p.peer_id, z, 8.0, "harz", 1, 1, "Applaus! Das Publikum klopft auf die Bänke."):
			main._tell(p.peer_id, "Applaus! Eine Belohnung gibt es nach der Nacht im Camp wieder.")


## nach dem Stück oder wenn alle gegangen sind: das nächste ist dran
func _aus() -> void:
	if t >= 0.0:
		stueck = (stueck + 1) % TITEL.size()
	t = -1.0
	ende = -1.0
	wert = 0.0
	zeigt = 0.0


# ---------------------------------------------------------------- Bild

## Figur auf die Leinwand stellen. x, Höhe, Größe, läuft sie, schwingt sie die Axt
func _stelle(f: Dictionary, x: float, y: float, g: float, geht: bool, hackt: bool, tiefe: float) -> void:
	f.w = move_toward(f.w, 1.0 if geht else 0.0, 0.1)
	var takt := uhr * 9.0 + tiefe * 50.0
	f.n.position = Vector3(x, LU + y + absf(sin(takt)) * 0.18 * f.w, LZ - 0.12 - tiefe)
	f.n.rotation.z = sin(takt) * 0.09 * f.w
	f.n.scale = Vector3(g * f.seite, g, 1.0)
	f.arm.rotation.z = lerpf(1.1, -0.7, pow(absf(sin(uhr * 6.3)), 0.6)) if hackt else -0.25 + 0.15 * sin(uhr * 2.0)


func _spieler() -> int:
	var da := 0
	for p in main.players_node.get_children():
		var l := hier(p.global_position)
		var id: int = p.peer_id
		if not auf_buehne(l) or da >= 8:
			continue
		var art: int = int(masken.get(id, absi(id) % FIGUREN.size()))
		if not schatten.has(id) or schatten[id].maske != art:
			if schatten.has(id):
				schatten[id].n.queue_free()
			schatten[id] = _figur(art)
			schatten[id].x = bild_x(l)
		var f: Dictionary = schatten[id]
		var x := bild_x(l)
		var geht: bool = absf(x - f.x) > 0.01
		if geht:
			f.seite = signf(x - f.x)
		elif p.chopping and t >= 0.0 and stueck == BAUM:
			f.seite = 1.0 if x < BAUM_X else -1.0
		f.x = x
		f.da = uhr
		_stelle(f, x, maxf(0.0, l.y - BODEN) * 1.7, remap(clampf(l.z, -2.6, 2.4), 2.4, -2.6, 1.35, 1.95), geht, p.chopping, da * 0.018)
		da += 1
	for id in schatten:
		schatten[id].n.visible = schatten[id].get("da", -1.0) == uhr
	return da


func nah(delta: float) -> void:
	var umbau := t >= 0.0 and t < AUF or ende > ENDE - 1.4
	zu = move_toward(zu, 1.0 if umbau else 0.0, delta * 1.4)
	var breit := lerpf(1.2, LW + 0.08, smoothstep(0.0, 1.0, zu))
	for i in 2:
		vorhang[i].scale = Vector3(breit, LO - 1.5, 1.0)
	var szene := stueck if t >= AUF else -1
	for i in 3:
		kulisse[i].visible = i == szene or (i == BAUM and szene < 0)
	wackel = move_toward(wackel, 0.0, delta * 2.5)
	var ziel := wert if szene != MOND or ende < 0.0 else 1.0
	zeigt = lerpf(zeigt, ziel, minf(1.0, delta * 5.0))
	var faellt := pow(clampf(ende / 1.6, 0.0, 1.0), 2.0) if ende >= 0.0 else 0.0
	if szene == BAUM or szene < 0:
		baum.scale = Vector3.ONE * (1.12 if szene == BAUM else 0.8)
		baum.position.x = BAUM_X if szene == BAUM else 4.0
		baum.rotation.z = (faellt * PI * 0.47 if szene == BAUM else 0.0) + sin(uhr * 38.0) * 0.05 * wackel + 0.012 * sin(uhr * 1.3)
	elif szene == STERNE:
		for i in 6:
			var weg: bool = int(wert) & (1 << i) != 0
			var platz := Vector3(cos(PI * (5.5 - i) / 5.5) * 3.6, 5.6 + sin(PI * (i + 0.25) / 5.5) * 0.9, 0) if weg else Vector3(STERN_X[i], 4.7 + 0.12 * sin(uhr * 1.8 + i), 0)
			sterne[i].position = sterne[i].position.lerp(Vector3(platz.x, LU + platz.y, LZ - 0.06), minf(1.0, delta * 4.0))
			sterne[i].scale = Vector3.ONE * (0.85 if weg else 1.15)
			sterne[i].rotation.z = sin(uhr * (6.0 if ende >= 0.0 else 1.5) + i) * 0.25
	elif szene == MOND:
		var steigt := smoothstep(0.0, 1.0, ende / 4.0) if ende >= 0.0 else 0.0
		mond.position = Vector3(lerpf(mond_x(zeigt), 4.3, minf(1.0, steigt * 3.0)), LU + 0.35 * minf(1.0, steigt * 4.0) + 0.05 * sin(uhr * 2.0), LZ - 0.07)
		mond.rotation.z = 0.06 * sin(uhr * 1.6) - 0.5 * wackel * sin(uhr * 9.0) * 0.12
		mond.scale = Vector3.ONE * 1.25
	var da := _spieler()
	ruhe = move_toward(ruhe, 1.0 if da == 0 and szene < 0 else 0.0, delta * 1.5)
	var u := fposmod(uhr * 0.055, 2.0)
	for i in 2:  # ohne Spieler läuft ein kleines Schattenspiel von selbst: der Bär sucht, die Eule fliegt hinterher
		var f: Dictionary = pausen[i]
		f.n.visible = ruhe > 0.02
		if f.n.visible:
			f.seite = 1.0 if u < 1.0 else -1.0
			var x := (smoothstep(0.0, 1.0, u) if u < 1.0 else 1.0 - smoothstep(1.0, 2.0, u)) * 7.6 - 4.8
			_stelle(f, x - f.seite * 1.6 * i, 3.0 * i + i * sin(uhr * 1.4) * 0.6, (1.7 if i == 0 else 0.95) * ruhe + 0.001, true, i == 0 and fmod(uhr, 9.0) > 6.0, 0.018 * i)
	schwung = move_toward(schwung, 0.0, delta * 0.4)
	gong.rotation.x = 0.4 * schwung * sin(uhr * 7.0)
	sichel.rotation.y = uhr * 0.35
	hut.scale = Vector3(1.0 + 0.012 * sin(uhr * 0.9), 1.0 - 0.02 * sin(uhr * 0.9), 1.0 + 0.012 * sin(uhr * 0.9))
	for i in 2:
		publikum[i].position.y = absf(sin(uhr * 8.0 + i * 1.6)) * 0.22 if ende >= 0.0 and ende < 5.0 else 0.0
	if ende >= 0.0 and ende < 5.0:
		klatsch -= delta
		if klatsch < 0.0:
			klatsch = randf_range(0.05, 0.13)
			ton("slap", welt(Vector3(randf_range(-5, 5), 1, -7)), -7.0, randf_range(0.9, 1.5))


# ---------------------------------------------------------------- Netz

func bitte(p: int, was: String, _i: int) -> void:
	if was == "gong" and t < 0.0 and bei(p, welt(GONG), 5.0):
		leer = 0.0
		letzter.clear()
		tempo.clear()
		sp.fx.rpc(z, "los", [stueck])
	elif was == "kiste" and bei(p, welt(KISTE), 5.0):
		sp.fx.rpc(z, "maske", [p, (int(masken.get(p, absi(p) % FIGUREN.size())) + 1) % FIGUREN.size()])


func fx(was: String, d: Array) -> void:
	match was:
		"los":
			stueck = int(d[0])
			t = 0.0
			wert = 0.0
			zeigt = 0.0
			ende = -1.0
			schwung = 1.0
			ton("glocke", welt(GONG), 4.0, 0.55)
			if not headless and main.local_player and main.local_player.global_position.distance_to(mitte()) < 25.0:
				main.notify_local(HILFE[stueck])
		"wert":
			wert = float(d[0])
			wackel = 1.0
			if node:
				match stueck:
					BAUM: ton("chop", welt(Vector3(BAUM_X, 3, LZ)), 0.0, 0.8)
					STERNE: ton("sz_stern", welt(Vector3(0, 6, LZ)), 2.0, 0.9 + 0.05 * wert / 8.0)
					_: ton("creak", welt(Vector3(mond_x(wert), 3, LZ)), -8.0, 1.3)
		"schluss":
			ende = 0.0
			ton("fall" if stueck == BAUM else "sz_stern", welt(Vector3(0, 4, LZ)), 3.0, 0.9)
			if not headless and node:
				main.confetti_at(welt(Vector3(-4, 5, 0)))
				main.confetti_at(welt(Vector3(4, 5, 0)))
		"maske":
			masken[int(d[0])] = int(d[1])
			ton("kiste", welt(KISTE), 2.0, 1.0)
		"aus":
			_aus()


func stand() -> Array:
	return [stueck, t, wert, ende, masken] if t >= 0.0 or stueck > 0 or not masken.is_empty() else []


func setze(d: Array) -> void:
	stueck = int(d[0])
	if absf(t - float(d[1])) > 0.6:
		t = float(d[1])
	wert = float(d[2])
	if absf(ende - float(d[3])) > 0.6:
		ende = float(d[3])
	masken = d[4]


func target() -> Array:
	if t < 0.0 and schaut(welt(GONG), 3.2, 0.7):
		return ["gong"]
	if schaut(welt(KISTE), 3.0, 0.7):
		return ["kiste"]
	return []


func prompt(p: Array) -> String:
	if p[0] == "gong":
		return tr("[E] Gong schlagen: %s") % tr(TITEL[stueck])
	var id := multiplayer.get_unique_id()
	return tr("[E] Schatten wechseln (%s)") % tr(FIGUREN[int(masken.get(id, absi(id) % FIGUREN.size()))][2])


func use(p: Array) -> void:
	sp.req.rpc_id(1, z, p[0], 0)


func selbsttest() -> Array:
	var f := []
	bitte(1, "gong", 0)  # zu weit weg
	bitte(1, "kiste", 0)
	if t >= 0.0 or not masken.is_empty():
		f.append("mondtheater von selbst")
	halt = true
	for s in 3:  # jedes Stück geht auf, und falsches Spiel zählt nicht
		fx("los", [s])
		t = AUF + 2.0
		if spielt(1, -5.0 if s == BAUM else 0.0, 0.0, s == BAUM, -1.0, 0.1) != 0.0:
			f.append("mondtheater %d zählt falsch" % s)
		letzter.clear()
		for i in 120:
			uhr += 0.1
			if not fertig():
				wert = spielt(1, BAUM_X if s == BAUM else STERN_X[i % 6] if s == STERNE else mond_x(wert) - 1.5, 1.0, true, 2.0, 0.1)
			if node:
				nah(0.1)
		if not fertig():
			f.append("mondtheater %d wird nicht fertig" % s)
		fx("schluss", [])
		halt = false
		for i in int(ENDE * 10.0) + 5:
			lauf(0.1)
			if node:
				nah(0.1)
		halt = true
		if t >= 0.0 or wert != 0.0 or stueck != (s + 1) % 3:
			f.append("mondtheater %d endet nicht" % s)
	halt = false
	return f


func bilder() -> Array:
	var gast: Array = []
	var bei_t := func(s: int, w: float, e: float):
		halt = true
		stueck = maxi(0, s)
		t = -1.0 if s < 0 else 5.0
		wert = w
		zeigt = w
		ende = e
		for n in gast:
			n.queue_free()
		gast.clear()
		ruhe = 1.0
		for i in ([] if s < 0 else [[0, 0.7, 0.0, 1.8, 1.0], [2, -1.6, 0.0, 1.6, 1.0]] if s == BAUM else [[1, 0.0, 1.4, 1.7, 1.0], [3, -4.4, 0.0, 1.6, 1.0]] if s == STERNE else [[1, -4.6, 0.0, 1.7, 1.0], [2, 3.4, 0.0, 1.5, -1.0]]):
			var f := _figur(i[0])
			f.seite = i[4]
			gast.append(f.n)
			_stelle(f, i[1], i[2], i[3], true, s == BAUM, 0.02 * i[0])
			ruhe = 0.0
	return [
		["", 0.42, P(3, 12.2, 1.0), Vector3(0, 5.0, 0), 0.12, bei_t.bind(BAUM, 6.0, -1.0)],
		["_pilz", 0.42, P(20, 16.0, 0.4), Vector3(0, 20.0, 0), 0.75, bei_t.bind(-1, 0.0, -1.0)],
		["_mond", 0.42, P(14, 9.0, 1.4), Vector3(0, 4.6, 2.0), 0.16, bei_t.bind(MOND, 0.35, -1.0)],
		["_buehne", 0.42, Vector3(3.4, 1.3, -5.2), Vector3(-0.6, 5.0, 2.4), 0.3, bei_t.bind(STERNE, 11.0, -1.0)],
		["_n", 0.0, P(-5, 13.0, 0.6), Vector3(0, 5.2, 0), 0.16, bei_t.bind(-1, 0.0, -1.0)],
	]
