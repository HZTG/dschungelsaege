extends "res://spassort.gd"
## Update 170 "Bandmitglieder suchen": Dachs Dudo (Pauke), Igel Ivo (Flöte) und Häsin Hanni (Gesang) wohnen neben den Wegen im Wald.
## Am Konzert-Bogen hängt ein Zettel mit Hinweisen, man hört sie schon von weitem üben. So kommen sie mit:
## - Dudo trommelt vor, man trommelt nach. Ivo ist schüchtern und läuft dreimal weg, man folgt seiner Flöte. Hanni prüft die Ohren.
## Update 198: Otter Olli (Banjo, Zone 13) rät Lieder aus dem Wald, Fledermaus Frieda (Glöckchen, Zone 16) kommt nur nachts und nur zu dem, der
## ganz still steht, Bär Basti (Tuba, Zone 20) möchte ein Glas Honig. Frieda hängt kopfüber am Bogen, sie braucht keinen Platz am Boden.
## Danach stehen sie in der zweiten Reihe auf der Bühne und spielen bei jedem Lied mit (Ivo über der Melodie, Hanni darunter, Dudo auf dem Schlag).
## Daten: main.prog.bandsuche {da: [Nummern], aus: [macht Pause], o: {Nummer: [x, z, dreh]}}

const PLATZ := AABB(Vector3(-0.5, -0.7, -0.2), Vector3(1.0, 1.4, 0.4))
const RINGE := [14.0]
const BRETT_ORT := Vector3(-3.7, 1.75, -0.5)      # am Bogen, an der anderen Säule als das Plakat
const LEUTE := [
	{"name": "Dudo", "wer": "Dachs Dudo", "was": "Pauke", "zone": 3, "art": "Dachs", "haus": "HausDudo", "bild": "mu_trommel", "stimme": 0.75,
		"hin": "In Zone %d trommelt nachts jemand auf einem hohlen Baumstumpf. Der Schornstein raucht.", "gruss": "Bum! Oh, Besuch. Wer mit mir spielen will, muss den Takt halten. Hör zu und trommel nach!",
		"ja": "Du hast den Takt im Bauch! Ich hole meine Pauke und komme mit."},
	{"name": "Ivo", "wer": "Igel Ivo", "was": "Flöte", "zone": 6, "art": "Igel", "haus": "HausIvo", "bild": "mu_floete", "stimme": 1.5,
		"hin": "In Zone %d hört man eine Flöte, aber nie sieht man jemanden. Vor dem Pilzhaus stehen sehr kleine Schuhe.", "gruss": "Huch! Vor vielen Leuten spielen? Lieber nicht!",
		"ja": "Du hast mich dreimal gefunden, nur um mich zu hören? Dann komme ich mit."},
	{"name": "Hanni", "wer": "Häsin Hanni", "was": "Gesang", "zone": 9, "art": "Has", "haus": "HausHanni", "bild": "mu_geige", "stimme": 1.3,
		"hin": "In Zone %d singt jemand hinter einem roten Vorhang. Wer zuhört, soll gute Ohren haben.", "gruss": "Meine Ohren sind lang, aber wie gut sind deine? Ich singe zwei Töne. War der zweite höher oder tiefer?",
		"ja": "Dreimal richtig! Mit so guten Ohren singe ich gern. Ich packe nur schnell mein Kleid ein."},
	{"name": "Olli", "wer": "Otter Olli", "was": "Banjo", "zone": 13, "art": "Otter", "haus": "HausOlli", "bild": "bm_olli", "stimme": 1.1, "glb": "band198",
		"hin": "In Zone %d hängt Wäsche vor einer Burg aus Treibholz. Drinnen zupft jemand Lieder aus dem ganzen Wald.", "gruss": "Ich spiele dir den Anfang von einem Lied aus dem Wald vor. Weißt du, welches es ist?",
		"ja": "Du kennst ja jedes Lied im Wald! Mit dir wird es nie langweilig. Ich komme mit!"},
	{"name": "Frieda", "wer": "Fledermaus Frieda", "was": "Glöckchen", "zone": 16, "art": "Fleder", "haus": "HausFrieda", "bild": "bm_frieda", "stimme": 1.7, "glb": "band198",
		"hin": "In Zone %d steht ein alter Glockenturm. Tagsüber schläft dort jemand mit dem Kopf nach unten. Nachts klingelt es leise.", "gruss": "Du kannst ja richtig still sein! Darf ich in eurer Band hängen? Stehen kann ich nicht so gut.",
		"ja": "Hurra! Ich fliege vor und suche mir einen schönen Balken aus."},
	{"name": "Basti", "wer": "Bär Basti", "was": "Tuba", "zone": 20, "art": "Baer", "haus": "HausBasti", "bild": "bm_basti", "stimme": 0.6, "glb": "band198",
		"hin": "In Zone %d brummt es aus einer Höhle. Es ist aber kein Schnarchen, es ist eine Tuba. Davor stehen Töpfe mit Honig.", "gruss": "Mit leerem Bauch bekomme ich keinen Ton heraus. Mein Honig ist alle. Hast du ein Glas für mich?",
		"ja": "Mmmh! Jetzt habe ich Luft für zehn Tubas. Zeig mir den Weg zur Bühne!"}]
const BUEHNE := [[-1.05, 7.7], [0.62, 7.9], [-0.62, 7.9], [-0.33, 7.4], [], [0.33, 7.4]]     # Winkel und Abstand vom Feuer, vom Anker der Bühne aus
const GESUCHT := ["Trommler\ngesucht", "Flöte\ngesucht", "Wer kann\nsingen?", "Banjo\ngesucht", "Glöckchen\ngesucht", "Tuba\ngesucht"]
const STUFE := [0.0, 0.5, 0.4, 0.45, 0.0, 0.2]
const BALKEN := Vector3(1.42, 2.98, -0.62)     # dort hängt Frieda am Bogen
const BLASE := [2.2, 1.75, 2.45, 1.95, 1.75, 2.45]
const STILL_S := 7.0              # so lange steht man für Frieda still
const PHRASE := {1: [79, 81, 84, 81, 79, 76, 79], 2: [67, 72, 71, 72, 74, 72], 3: [67, 71, 74, 71, 76, 74, 71, 67], 4: [84, 88, 91, 88, 86], 5: [48, 48, 55, 52, 48]}
const TAKTE := [[0, 2, 4], [0, 2, 3, 4], [0, 1, 2, 4, 6]]     # Achtel, die Dudo vorspielt
const ACHTEL_S := 0.28
const TREFF := 0.21
const SICHT := 80.0
const HOER := 62.0
const NAH := 4.6
const PREIS := 12.0

var da: Dictionary = {}       # Nummer -> {n, f, blase, haus} im Wald
var oben: Array = []          # je Nummer die Figur auf der Bühne oder {}
var brett_n: Node3D
var zettel: Array = []        # die drei Zettel am Brett
var zettel_t := 0.0
var acc := 0.0
var such_t := 0.0
var gesucht := []            # Host: kein Platz gefunden, erst beim nächsten Start wieder suchen
var meshes: Array = []
var toene: Array = []         # eigene Stimmen
var ton_i := 0
var ruf_t := [2.0, 1.0, 3.0, 1.5, 2.5, 2.0]
var plan: Array = []          # [Zeit, Nummer, Note, Dauer] noch zu spielende Töne im Wald
var uhr := 0.0
var schlag := -1
# Spiele
var spiel_k := -1             # Dudos Spiel läuft
var runde := 0
var phase := ""               # vor, nach, gut, nochmal
var pt := 0.0
var schlaege: Array = []
var vor_n := 0
var weg_n := 0                # Ivo ist so oft weggelaufen
var ivo_ziel := Vector3.INF
var paar := [0, 0]            # Hannis Töne
var richtig := 0
var satz := ""
var raten: Array = []         # Ollis Frage: [Zone vom Lied, [drei Zonen zur Wahl]]
var ruhe := 0.0               # wie zutraulich Frieda schon ist, 0 bis 1
var zahm := false
var stand_da := Vector3.INF   # hier stand der Spieler zuletzt


func offen() -> bool:
	return band_offen(1)


func daten() -> Dictionary:
	return main.prog.get("bandsuche", {})


func dabei(k: int) -> bool:
	return alle or daten().get("da", []).any(func(x): return int(x) == k)


func spielt(k: int) -> bool:
	return dabei(k) and not daten().get("aus", []).any(func(x): return int(x) == k)


func ort(k: int) -> Array:
	return daten().get("o", {}).get(str(k), [])


func haus_pos(k: int) -> Vector3:
	var o := ort(k)
	return Vector3(float(o[0]), 0, float(o[1])) if o.size() == 3 else Vector3.INF


func frei_halten(p: Vector3) -> bool:
	for k in LEUTE.size():
		if haus_pos(k).distance_squared_to(p) < 16.0:
			return true
	return false


# ---------------------------------------------------------------- Host

## Ein Haus je Runde, erst wenn die Zone offen ist
func _host(delta: float) -> void:
	such_t += delta
	if such_t < 14.0:
		return
	such_t = 13.0
	var d: Dictionary = main.prog.get_or_add("bandsuche", {})
	var o: Dictionary = d.get_or_add("o", {})
	for k in LEUTE.size():
		var z: int = LEUTE[k].zone
		if haus_pos(k) != Vector3.INF or k in gesucht or main.unlocked_zone < z:
			continue
		gesucht.append(k)
		if meshes.is_empty():
			meshes = main.find_children("*", "MeshInstance3D", true, false)
		var l := meshes
		meshes = []
		o[str(k)] = await fk.musikanten.suche_sanft(z, l, 2.7, AABB(Vector3(-2, 0, -3), Vector3(4, 3, 5)))
		if haus_pos(k) != Vector3.INF:
			fk.pflanzen_neu(haus_pos(k))
			if k > 2 and offen():
				main._send_team(0, "In Zone %d macht jemand Musik. Am Konzertbogen hängt ein neuer Zettel." % z)
		main.sync_prog.rpc(main.prog)
		return


@rpc("any_peer", "call_local", "reliable")
func req_dazu(k: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or k < 0 or k >= LEUTE.size() or not offen() or daten().get("da", []).any(func(x): return int(x) == k):
		return
	var p = main._player(s)
	if p == null or haus_pos(k) == Vector3.INF or main._flat(p.global_position).distance_to(haus_pos(k)) > 40.0:
		return
	var d: Dictionary = main.prog.get_or_add("bandsuche", {})
	if k == 5:
		if main.hat(s, "honig") < 1:
			main._tell(s, "Du hast kein Glas Honig dabei. Honig machen die Bienen auf der Bienenwiese im Camp.")
			return
		main.nimm(s, "honig", 1)
		main._send_inv(s)
	(d.get_or_add("da", []) as Array).append(k)
	var g: float = fk.preis(PREIS)
	main.money += g
	main._send_team(0, "%s spielt jetzt in eurer Band mit! Fritz gibt %s aus der Bandkasse." % [LEUTE[k].wer, main.fmt(g)])
	main.sync_prog.rpc(main.prog)
	kommt.rpc(k)


@rpc("any_peer", "call_local", "reliable")
func req_pause(k: int) -> void:
	if not multiplayer.is_server() or k < 0 or k >= LEUTE.size() or not dabei(k):
		return
	var d: Dictionary = main.prog.get_or_add("bandsuche", {})
	d["aus"] = daten().get("aus", []).filter(func(x): return int(x) != k) if not spielt(k) else daten().get("aus", []) + [k]
	main.sync_prog.rpc(main.prog)


@rpc("authority", "call_local", "reliable")
func kommt(k: int) -> void:
	if headless or not da.has(k):
		return
	var e: Dictionary = da[k]
	sagt(e, 0, LEUTE[k].ja, 5.0)
	main.play_sfx("fanfare", e.n.global_position, -4.0)
	var tw: Tween = e.f.n.create_tween()
	for i in 4:
		tw.tween_property(e.f.k, "position:y", 0.4, 0.18).set_ease(Tween.EASE_OUT)
		tw.tween_property(e.f.k, "position:y", 0.0, 0.18).set_ease(Tween.EASE_IN)
	tw.tween_interval(3.6)
	tw.tween_callback(func():
		main.chips(e.f.n.global_position + Vector3(0, 0.5, 0), Color(0.6, 0.45, 0.3), 12)
		e.f.n.visible = false)


# ---------------------------------------------------------------- Figuren

## Dachs, Igel, Häsin aus art/band7.py, gebaut wie figuren.gd
func figur(parent: Node3D, k: int) -> Dictionary:
	var a: String = LEUTE[k].art
	var n := Node3D.new()
	parent.add_child(n)
	var kk := Node3D.new()
	n.add_child(kk)
	var f := {"art": a, "n": n, "k": kk, "ton_t": -9.0}
	var glb: String = LEUTE[k].get("glb", "band7")
	var g := "res://models/%s.glb" % glb
	fk.teil(kk, glb, a + "Koerper", Vector3.ZERO)
	for t in [["kopf", "Kopf"], ["arm_l", "ArmL"], ["arm_r", "ArmR"]]:
		f[t[0]] = fk.teil(kk, glb, a + t[1], main.glb_pos(g, a + t[1]))
	if k == 0:
		f["ding"] = fk.teil(n, "band7", "Pauke", Vector3(0, 0, -0.72), 0.0, 0.9)
	elif k == 1:
		f["ding"] = fk.teil(kk, "band2", "Floete", Vector3(0.15, 0.82, -0.42), 0.0, 0.8)
	elif k == 3:
		f["ding"] = fk.teil(kk, "spass", "IBanjo", Vector3(0.14, 0.52, -0.38), 0.0, 0.8)
		f.ding.rotation.z = PI - 0.42
	elif k == 5:
		f["ding"] = fk.teil(kk, "band198", "Tuba", Vector3.ZERO)
	return f


## So bewegen sie sich: seit = Sekunden seit dem letzten Ton
func _spielt_bild(f: Dictionary, k: int, seit: float, puls: float, links: bool) -> void:
	var st := exp(-seit * 7.0)
	var an := seit < 1.2
	f.k.rotation.z = sin(puls * PI) * (0.06 if an else 0.02)
	match k:
		0:
			f.k.position.y = 0.06 * st
			f.arm_l.rotation.x = 0.9 + (0.9 * (1.0 - st) if links and an else 0.35)
			f.arm_r.rotation.x = 0.9 + (0.9 * (1.0 - st) if not links and an else 0.35)
			f.kopf.rotation.x = -0.2 * st
		1:
			f.k.position.y = 0.04 * st
			f.kopf.rotation.x = 0.12 * st
			f.kopf.rotation.z = 0.08 * sin(puls * PI)
		2:
			f.k.position.y = 0.05 * st
			f.arm_l.rotation.x = 0.4 + (0.9 if an else 0.0) + 0.2 * sin(puls * PI)
			f.arm_r.rotation.x = 0.4 + (0.9 if an else 0.0) - 0.2 * sin(puls * PI)
			f.kopf.rotation.x = 0.22 if an else 0.0
		3:
			f.k.position.y = 0.04 * st
			f.arm_r.rotation.x = 0.5 * st
			f.arm_l.rotation.z = 0.08 * sin(puls * PI)
			f.kopf.rotation.z = 0.12 * sin(puls * PI) if an else 0.0
		4:  # Glöckchen schütteln
			f.arm_l.rotation.z = -0.25 - 0.55 * st if links else -0.12
			f.arm_r.rotation.z = 0.12 if links else 0.25 + 0.55 * st
			f.kopf.rotation.z = 0.14 * sin(puls * PI)
		5:
			f.k.scale = Vector3(1.0 + 0.035 * st, 1.0 - 0.03 * st, 1.0 + 0.035 * st)
			f.kopf.rotation.x = -0.1 * st
			f.ding.rotation.x = 0.05 * st


func _ton(k: int, note: int, wo_: Vector3, db: float, dauer: int) -> void:
	if k == 0:
		main.play_sfx("conga", wo_, db, 0.55 if note == 0 else 0.8, true)
		return
	if k >= 3:  # Banjo, helle Klangstäbe, tiefes Horn
		fk.campmusik.klinge([0, fk.klangholz.AB + 18, fk.klangholz.AB + 16][k - 3], [note, clampi(note + 12, 76, 96), clampi(note, 34, 55)][k - 3], wo_, db + [0.0, 0.0, 5.0][k - 3], clampi(dauer, 150, 1500))
		return
	if toene.is_empty():
		for i in 6:
			var a := AudioStreamPlayer3D.new()
			a.unit_size = 9.0
			a.max_distance = HOER + 10.0
			a.max_db = 0.0
			a.bus = main.juke.band_bus()
			main.add_child(a)
			toene.append(a)
	var kl: Array = main.juke.klang((main.juke.FLOETE if k == 1 else main.juke.STIMME) + note)
	ton_i = (ton_i + 1) % toene.size()
	toene[ton_i].global_position = wo_
	main.juke.halte(toene[ton_i], kl[0], kl[1], db, clampi(dauer, 120, 2500), 90)


# ---------------------------------------------------------------- Im Wald

func _wald(delta: float, lp: Vector3) -> void:
	acc -= delta
	if acc <= 0.0:
		acc = 0.5
		for k in LEUTE.size():
			var p := haus_pos(k)
			var ab: float = lp.distance_to(p) if p != Vector3.INF else 1e9
			if ab < SICHT and not da.has(k):
				_haus_bauen(k)
			elif ab > SICHT + 15.0 and da.has(k):
				da[k].n.queue_free()
				da.erase(k)
	for i in range(plan.size() - 1, -1, -1):
		if uhr >= float(plan[i][0]):
			var e: Array = plan[i]
			plan.remove_at(i)
			if da.has(e[1]):
				_ton(e[1], e[2], da[e[1]].f.n.global_position + Vector3(0, 1, 0), -4.0, e[3])
				da[e[1]].f.ton_t = uhr
				da[e[1]].f["li"] = not da[e[1]].f.get("li", false)
	for k in da:
		if dabei(k) and not alle:
			continue
		var f: Dictionary = da[k].f
		var ab: float = lp.distance_to(f.n.global_position)
		if ab > HOER:
			continue
		ruf_t[k] -= delta
		if ruf_t[k] <= 0.0 and spiel_k != k and main.overlay_kind != "fk_" + str(name):
			ruf_t[k] = 7.0
			_ueben(k)
		_spielt_bild(f, k, uhr - float(f.ton_t), uhr * 2.0, f.get("li", false))
		if k == 1:
			_ivo(f, delta, lp)
		elif k == 4:
			_frieda(da[4], delta, lp)
		elif ab < 12.0 and spiel_k != k:
			var d: Vector3 = lp - f.n.global_position
			f.n.global_rotation.y = lerp_angle(f.n.global_rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 3.0))


func _ueben(k: int) -> void:
	if k == 4 and not main.is_night() or k == 3 and seite == 3 and main.overlay_kind != "":
		return
	if k == 0:
		for i in 9:
			plan.append([uhr + i * 0.3, 0, 0 if i % 4 == 0 else 1, 200])
		return
	var t := uhr
	for n in PHRASE[k]:
		plan.append([t, k, n, 420])
		t += 0.4 + 0.2 * float(int(n) % 2)


func _haus_bauen(k: int) -> void:
	var o := ort(k)
	var n := Node3D.new()
	n.name = "Haus" + LEUTE[k].name
	n.position = haus_pos(k)
	n.rotation.y = float(o[2])
	main.add_child(n)
	fk.teil(n, LEUTE[k].get("glb", "band7"), LEUTE[k].haus, Vector3.ZERO)
	fk.kollision(n, [[[Vector3(2.3, 2.2, 2.2), Vector3(0, 1.1, 0.1)], [Vector3(1.5, 2.2, 1.5), Vector3(0, 1.1, 0)], [Vector3(2.8, 1.8, 2.4), Vector3(0, 0.9, 0.3)], [Vector3(2.6, 1.7, 2.1), Vector3(0, 0.85, -0.05)], [Vector3(1.5, 3.0, 1.5), Vector3(0, 1.5, 0)], [Vector3(3.4, 1.9, 2.3), Vector3(0, 0.95, 0.35)]][k]])
	var f := figur(n, k)
	f.n.position = Vector3([1.75, 1.5, 0.0, 0.1, 1.5, -0.2][k], [0.0, 0.0, 0.2, 0.17, 0.0, 0.0][k], [-1.3, -1.2, -1.75, -1.6, -1.3, -1.7][k])
	var e := {"n": f.n, "f": f}
	e["haus"] = n
	da[k] = {"n": n, "f": f, "blase": fk.blase(f.n if k != 4 else n, BLASE[k])}
	f.n.visible = not dabei(k) or alle
	if k == 0:
		var r := CPUParticles3D.new()
		r.amount = 8
		r.lifetime = 4.0
		r.mesh = main._cyl(0.12, 0.05, 0.14, 5)
		r.mesh.surface_set_material(0, fk.mat(Color(0.82, 0.8, 0.78)))
		r.direction = Vector3.UP
		r.spread = 12.0
		r.gravity = Vector3(0.1, 0.25, 0)
		r.initial_velocity_min = 0.4
		r.initial_velocity_max = 0.7
		r.position = Vector3(0.45, 2.95, 0.35)
		r.visibility_range_end = 60.0
		n.add_child(r)
	fk.pflanzen_neu(n.position)


## Ivo läuft weg, wenn man ihm nahe kommt. Nach dem dritten Mal bleibt er stehen
func _ivo(f: Dictionary, delta: float, lp: Vector3) -> void:
	if ivo_ziel == Vector3.INF:
		if weg_n < 3 and lp.distance_to(main._flat(f.n.global_position)) < 3.4:
			weg_n += 1
			sagt(da[1], 0, [LEUTE[1].gruss, "Schon wieder du! Ich bin gar nicht da!", "Oh. Du hast mich ja wieder gehört."][weg_n - 1], 3.0)
			main.play_sfx("kicher", f.n.global_position, -8.0, 1.6)
			ivo_ziel = _versteck(weg_n, f.n.global_position, lp)
			ruf_t[1] = 3.0
			plan = plan.filter(func(e): return e[1] != 1)
		elif weg_n >= 3:
			var z: Vector3 = lp - f.n.global_position
			f.n.global_rotation.y = lerp_angle(f.n.global_rotation.y, atan2(-z.x, -z.z), minf(1.0, delta * 4.0))
		return
	var d: Vector3 = main._flat(ivo_ziel - f.n.global_position)
	if d.length() < 0.2:
		ivo_ziel = Vector3.INF
		return
	var u := d.normalized()
	f.n.global_position += u * minf(d.length(), delta * 6.0)
	f.n.global_position.y = 0.0
	f.n.global_rotation.y = lerp_angle(f.n.global_rotation.y, atan2(-u.x, -u.z), minf(1.0, delta * 12.0))
	f.k.position.y = absf(sin(uhr * 14.0)) * 0.16


## Tagsüber hängt Frieda unter dem Dach und schläft. Nachts kreist sie um den Turm. Steht man still, kommt sie jede Runde tiefer, wer läuft,
## verscheucht sie. Unten bleibt sie sitzen, dann kann man mit ihr reden
func _frieda(e: Dictionary, delta: float, lp: Vector3) -> void:
	var n: Node3D = e.f.n
	var nacht: bool = main.is_night()
	var ab: float = lp.distance_to(main._flat(e.n.global_position))
	if stand_da.distance_to(lp) > 0.05 * maxf(1.0, delta * 60.0):
		ruhe = maxf(0.0, ruhe - delta * 0.35)
	elif nacht and ab < 9.0 and not zahm:
		ruhe = minf(1.0, ruhe + delta / STILL_S)
	stand_da = lp
	if ruhe >= 1.0 and not zahm:
		zahm = true
		main.play_sfx("kicher", n.global_position, -8.0, 1.9)
	var b: Label3D = e.blase
	b.visible = ab < 11.0 and main.overlay_kind == ""
	b.position = Vector3(0.0, 3.95, 0.0)
	b.text = "Darf ich dich etwas fragen?" if zahm and nacht else (("Oh! Du bist ja ganz leise ..." if ruhe > 0.45 else "Huch! Steh bitte ganz still, dann traue ich mich herunter.") if nacht else "Zzz ... Komm wieder, wenn es dunkel ist.")
	var flug := 0.0
	if not nacht:
		n.position = n.position.lerp(Vector3(0, 2.62, -0.98), minf(1.0, delta * 2.0))
		n.rotation = Vector3(0, 0, lerp_angle(n.rotation.z, PI, minf(1.0, delta * 3.0)))
		e.f.arm_l.rotation.z = 1.2
		e.f.arm_r.rotation.z = -1.2
		return
	n.rotation.z = lerp_angle(n.rotation.z, 0.0, minf(1.0, delta * 4.0))
	if zahm:
		var hin := Vector3(1.5, 0.0, -1.3)
		flug = clampf(n.position.distance_to(hin), 0.0, 1.0)
		n.position = n.position.move_toward(hin, delta * 2.2)
		var d: Vector3 = lp - n.global_position
		n.global_rotation.y = lerp_angle(n.global_rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 3.0))
	else:
		flug = 1.0
		var a := uhr * 1.1
		var r := lerpf(2.6, 2.0, ruhe)
		n.position = n.position.lerp(Vector3(cos(a) * r, lerpf(3.1, 0.9, ruhe) + 0.25 * sin(uhr * 2.3), sin(a) * r), minf(1.0, delta * 3.0))
		n.rotation.y = -a + PI
	if flug > 0.05:
		var fl := sin(uhr * 17.0) * 0.75 * flug
		e.f.arm_l.rotation.z = -fl
		e.f.arm_r.rotation.z = fl


## Ein freier Fleck 9 bis 16 m vom Haus, nicht dort, wo der Spieler steht
func _versteck(i: int, von: Vector3, lp: Vector3) -> Vector3:
	var h := haus_pos(1)
	var best := h + Vector3(5, 0, 0)
	var bp := -1e9
	for k in 24:
		var a := k * TAU / 12.0 + i
		var p: Vector3 = h + Vector3(cos(a), 0, sin(a)) * (9.0 if k < 12 else 14.0)
		if not main.zonen.frei(p, 0.5, false, int(LEUTE[1].zone), Vector2i(999999, 0)):
			continue
		var pk := minf(p.distance_to(lp), 16.0) - 0.3 * p.distance_to(von)
		if pk > bp:
			bp = pk
			best = p
	return main._flat(best)


# ---------------------------------------------------------------- Dudo: nachtrommeln

func taste() -> String:
	return "Trommeln" if spiel_k == 0 and phase in ["vor", "nach"] else ""


func los() -> void:
	main.open_overlay("")
	spiel_k = 0
	runde = 0
	_vor()


func _vor() -> void:
	phase = "vor"
	pt = -0.7
	vor_n = 0
	schlaege = []


func druck(an: bool) -> void:
	if not an or phase != "nach":
		return
	_ton(0, 0 if schlaege.is_empty() else 1, main.local_player.global_position + Vector3(0, 1, 0), -3.0, 200)
	if schlaege.is_empty():
		pt = 0.0
	schlaege.append(pt)
	if schlaege.size() >= TAKTE[runde].size():
		_pruefen()


## Stimmt der Takt? Ein Schlag darf daneben gehen
static func stimmt(soll: Array, ist: Array) -> bool:
	if ist.size() < soll.size():
		return false
	var gut := 0
	for i in soll.size():
		gut += int(absf(float(ist[i]) - float(soll[i]) * ACHTEL_S) < TREFF)
	return gut >= soll.size() - 1


func _pruefen() -> void:
	var ok := stimmt(TAKTE[runde], schlaege)
	phase = "gut" if ok else "nochmal"
	pt = 0.0
	main.play_sfx("ping" if ok else "slap", null, -6.0, 1.2)


func _trommeln(delta: float) -> void:
	if not da.has(0) or main.local_player.global_position.distance_to(da[0].f.n.global_position) > 9.0:
		spiel_k = -1
		schau_zeigen(false)
		return
	pt += delta
	schau_zeigen(true, 620.0, 150.0)
	var soll: Array = TAKTE[runde]
	match phase:
		"vor":
			if vor_n < soll.size() and pt >= float(soll[vor_n]) * ACHTEL_S:
				_ton(0, 0 if vor_n == 0 else 1, da[0].f.n.global_position + Vector3(0, 0.7, 0), -1.0, 200)
				da[0].f.ton_t = uhr
				da[0].f["li"] = not da[0].f.get("li", false)
				vor_n += 1
			if vor_n >= soll.size() and pt > float(soll[-1]) * ACHTEL_S + 0.55:
				phase = "nach"
				pt = 0.0
		"nach":
			if not schlaege.is_empty() and pt > float(soll[-1]) * ACHTEL_S + 1.2:
				_pruefen()
		_:
			if pt > 1.2:
				if phase == "gut":
					runde += 1
				if runde >= TAKTE.size():
					spiel_k = -1
					phase = ""
					schau_zeigen(false)
					req_dazu.rpc_id(1, 0)
				else:
					_vor()


func malen(c: Control, g: Vector2) -> void:
	if runde >= TAKTE.size():
		return
	brett(c, Rect2(Vector2.ZERO, g))
	var t: String = {"vor": "Dudo trommelt. Hör gut zu!", "nach": "Jetzt du!", "gut": "Bumm! Genau so.", "nochmal": "Fast. Dudo zeigt es dir noch einmal."}.get(phase, "")
	schrift(c, tr(t), Vector2(18, 38), 26, Color(1.0, 0.95, 0.84), g.x - 36, HORIZONTAL_ALIGNMENT_CENTER)
	var soll: Array = TAKTE[runde]
	var x0 := 70.0
	var w := (g.x - 140.0) / 7.0
	c.draw_line(Vector2(x0 - 20, 92), Vector2(g.x - x0 + 20, 92), Color(0.75, 0.6, 0.4), 4.0)
	for i in soll.size():
		var an: bool = i < (vor_n if phase == "vor" else schlaege.size())
		c.draw_circle(Vector2(x0 + float(soll[i]) * w, 92), 20.0, Color(0.12, 0.07, 0.03))
		c.draw_circle(Vector2(x0 + float(soll[i]) * w, 92), 16.0, Color(1.0, 0.82, 0.3) if an else Color(0.55, 0.4, 0.25))
	if phase == "vor" and pt > 0.0 or phase == "nach" and not schlaege.is_empty():
		c.draw_circle(Vector2(minf(x0 + pt / ACHTEL_S * w, g.x - x0 + 16), 124), 7.0, Color(1.0, 0.95, 0.84))
	schrift(c, tr("Runde %d von %d" % [runde + 1, TAKTE.size()]), Vector2(18, 140), 17, Color(0.9, 0.8, 0.6), g.x - 36, HORIZONTAL_ALIGNMENT_RIGHT)


# ---------------------------------------------------------------- Hanni: höher oder tiefer

func _frage(neu: bool) -> void:
	if neu:
		var a := randi_range(64, 74)
		var ab: int = [7, 4, 2][mini(richtig, 2)]
		paar = [a, a + (ab if randf() < 0.5 else -ab)]
	plan = plan.filter(func(e): return e[1] != 2)
	plan.append([uhr + 0.3, 2, paar[0], 600])
	plan.append([uhr + 1.2, 2, paar[1], 700])


## Olli: der Anfang von einem Lied, das jemand im Team schon gelernt hat, dazu zwei andere zur Wahl
func _ratefrage(neu: bool) -> void:
	if neu:
		var kenne: Array = fk.musikanten.lieder().map(func(z): return int(z)).filter(func(z): return raten.is_empty() or z != raten[0])
		kenne.shuffle()
		var andere: Array = range(1, 26).filter(func(z): return z != kenne[0])
		andere.shuffle()
		var wahl := [kenne[0], andere[0], andere[1]]
		wahl.shuffle()
		raten = [kenne[0], wahl]
	plan = plan.filter(func(e): return e[1] != 3)
	var d: PackedInt32Array = fk.waldlieder.noten(raten[0])
	var n := 0
	for i in d.size() / 3:
		if d[i * 3] < 1000 and n < 9 and d[i * 3 + 1] < 6500:
			plan.append([uhr + 0.4 + d[i * 3 + 1] / 1000.0, 3, d[i * 3], d[i * 3 + 2]])
			n += 1


func rate(z: int) -> void:
	if z == int(raten[0]):
		richtig += 1
		main.play_sfx("ping", null, -6.0, 1.0 + 0.15 * richtig)
		satz = "Richtig! Das kennst du also."
	else:
		richtig = maxi(0, richtig - 1)
		main.play_sfx("slap", null, -8.0, 1.0)
		satz = "Nein, das war ein anderes. Hör noch einmal gut zu!"
	if richtig >= 3:
		main.open_overlay("")
		req_dazu.rpc_id(1, 3)
		return
	_ratefrage(true)
	main._fill_overlay()


func antwort(hoch: bool) -> void:
	if hoch == (int(paar[1]) > int(paar[0])):
		richtig += 1
		main.play_sfx("ping", null, -6.0, 1.0 + 0.15 * richtig)
		satz = "Richtig! Du hast gute Ohren."
	else:
		richtig = maxi(0, richtig - 1)
		main.play_sfx("slap", null, -8.0, 1.0)
		satz = "Knapp daneben. Hör noch einmal hin."
	if richtig >= 3:
		main.open_overlay("")
		req_dazu.rpc_id(1, 2)
		return
	_frage(true)
	main.overlay_auffrischen()


# ---------------------------------------------------------------- Auf der Bühne

func bauen() -> void:
	var b: Node3D = fk.konzert.bogen_knoten()
	node = Node3D.new()
	node.name = "SuchBrett"
	node.position = BRETT_ORT
	b.add_child(node)
	fk.teil(node, "band7", "SuchBrett", Vector3.ZERO)
	for p in [Vector3(0.22, 0.24, -0.05), Vector3(-0.22, 0.22, -0.05), Vector3(0, -0.28, -0.05)]:
		var l: Label3D = fk.schild(node, "", p, 13, Color(0.3, 0.17, 0.07))
		l.visibility_range_end = 14.0
		zettel.append(l)
	node.visible = false
	if headless or main.juke == null:
		return
	main.juke.ton_an.connect(_band_ton)


## Am Brett hängt nur, wer wirklich noch fehlt und wessen Zone offen ist
func _zettel() -> void:
	var frei := range(LEUTE.size()).filter(func(k): return not dabei(k) and (k < 3 or main.unlocked_zone >= int(LEUTE[k].zone)))
	for i in zettel.size():
		zettel[i].text = tr(GESUCHT[frei[i]]) if i < frei.size() else (tr("Alle\nda!") if frei.is_empty() and i == 2 else "")


func _oben() -> void:
	if oben.is_empty():
		oben = LEUTE.map(func(_l): return {})
	for k in LEUTE.size():
		if dabei(k) == oben[k].is_empty() and main.dorf.anker:
			if not dabei(k):
				oben[k].wurzel.queue_free()
				oben[k] = {}
				continue
			var w := Node3D.new()
			w.name = "Band" + LEUTE[k].name
			if k == 4:
				oben[k] = _frieda_oben(w)
				continue
			w.position = Vector3(cos(BUEHNE[k][0]), 0, sin(BUEHNE[k][0])) * float(BUEHNE[k][1])
			w.rotation.y = atan2(w.position.x, w.position.z)
			main.dorf.anker.add_child(w)
			var pd := MeshInstance3D.new()
			pd.mesh = main.glb_mesh(main.dorf.BUEHNE_GLB, "BandPodest")
			pd.scale = Vector3(1.1, 1.0, 1.1) if k == 0 else Vector3(0.75, 1.0, 0.75)
			pd.position.y = 0.09 + STUFE[k]
			if STUFE[k] > 0.0:  # die zweite Reihe steht auf dicken Baumscheiben, sonst sieht man sie nicht
				fk.rolle(w, 0.74, STUFE[k], Vector3(0, 0.07 + STUFE[k] * 0.5, 0), Color(0.5, 0.34, 0.2), 12)
			w.add_child(pd)
			var f := figur(w, k)
			f.n.position = Vector3(0, 0.12 + STUFE[k], 0.35 if k == 0 else 0.0)
			f["wurzel"] = w
			fk.schild(w, LEUTE[k].name, Vector3(0, BLASE[k] - 0.15 + STUFE[k], 0), 30, Color(1, 0.95, 0.84)).visibility_range_end = 22.0
			oben[k] = f


## Frieda hängt an einem kleinen Trapez vorn am Bogen, mit dem Kopf nach unten
func _frieda_oben(w: Node3D) -> Dictionary:
	w.position = BALKEN
	fk.konzert.bogen_knoten().add_child(w)
	var st: Node3D = fk.rolle(w, 0.04, 0.55, Vector3(0, 0.02, 0.26), Color(0.42, 0.27, 0.15), 7)
	if st:
		st.rotation.x = PI / 2.0
	fk.teil(w, "band198", "FlederTrapez", Vector3.ZERO)
	var f := figur(w, 4)
	f.n.position = Vector3(0, -0.29, 0)
	f.n.rotation.z = PI
	f.n.scale = Vector3.ONE * 0.78
	f["wurzel"] = w
	fk.schild(w, LEUTE[4].name, Vector3(0, -1.6, 0), 30, Color(1, 0.95, 0.84)).visibility_range_end = 22.0
	return f


## Ein Ton der Band: Ivo spielt über der Melodie, Hanni singt darunter, beides Töne aus dem Akkord. Acht Schläge er, acht sie
func _band_ton(_wer: int, n: int, dauer: int, m: int) -> void:
	if m & main.juke.SATZ.LEAD == 0 or oben.is_empty() or not _hoert() or fk.konzert.band_wartet():
		return
	var wer := [1, 2, 4].filter(func(x): return spielt(x) and not oben[x].is_empty())
	if wer.is_empty():
		return
	var k: int = wer[int(main.juke.puls() / 8.0) % wer.size()]
	if uhr - float(oben[k].ton_t) < 0.2 or fk.bandheld.stimme(10 + k) > 0:  # Update 198: ein Spieler hat sein Instrument
		return
	var note := begleitung(n, main.juke.akkord(main.juke.jetzt()), k != 2)
	_ton(k, note, oben[k].n.global_position + Vector3(0, 0.9, 0), -11.0, dauer)
	oben[k].ton_t = uhr
	oben[k]["li"] = not oben[k].get("li", false)


## Nächster Akkordton, mindestens drei Halbtöne über (Flöte) oder unter (Gesang) der Melodie, in der Lage des Instruments
static func begleitung(n: int, akk: Array, hoch: bool) -> int:
	var t := n
	var toene_ := [0, int(akk[1]), int(akk[2])]  # Terz und Quinte zählen vom Grundton aus
	for ab in range(3, 13):
		var x := n + ab if hoch else n - ab
		if posmod(x - int(akk[0]), 12) in toene_:
			t = x
			break
	while t < (72 if hoch else 57):
		t += 12
	while t > (91 if hoch else 76):
		t -= 12
	return t


func _hoert() -> bool:
	return main.local_player != null and main.local_player.global_position.distance_to(main.dorf.anker_xf().origin) < 60.0


func _buehne() -> void:
	_oben()
	if not _hoert():
		return
	var laeuft: bool = main.juke.playing and not main.band_pause() and not fk.konzert.band_wartet()
	var p: float = main.juke.puls()
	if laeuft and int(p) != schlag:
		schlag = int(p)
		if spielt(0) and not oben[0].is_empty() and schlag % 2 == 0 and fk.bandheld.stimme(10) == 0:
			_ton(0, 0 if schlag % 4 == 0 else 1, oben[0].n.global_position + Vector3(0, 0.6, 0), -13.0, 200)
			oben[0].ton_t = uhr
		var akk: Array = main.juke.akkord(main.juke.jetzt())
		if schlag % 2 == 1 and spielt(3) and not oben[3].is_empty() and fk.bandheld.stimme(13) == 0:  # Olli zupft auf zwei und vier
			for q in 3:
				_ton(3, 60 + posmod(int(akk[0]) + [0, int(akk[1]), int(akk[2])][q], 12), oben[3].n.global_position + Vector3(0, 0.6, 0), -15.0, 300)
			oben[3].ton_t = uhr
		if schlag % 2 == 0 and spielt(5) and not oben[5].is_empty() and fk.bandheld.stimme(15) == 0:  # Basti: Grundton, Quinte
			_ton(5, 36 + posmod(int(akk[0]) + (0 if schlag % 4 == 0 else int(akk[2])), 12), oben[5].n.global_position + Vector3(0, 1.2, 0), -13.0, 350)
			oben[5].ton_t = uhr
	for k in LEUTE.size():
		if oben[k].is_empty():
			continue
		oben[k].wurzel.visible = not fk.bandtour.faehrt()
		_spielt_bild(oben[k], k, uhr - float(oben[k].ton_t) if laeuft else 9.0, p, schlag % 4 == 0 if k == 0 else oben[k].get("li", false))
		oben[k].k.rotation.x = 0.0 if spielt(k) else 0.14


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if node == null or not main.in_game or main.prog.is_empty() or main.juke == null or not offen():
		return
	node.visible = true
	uhr += delta
	if multiplayer.is_server():
		_host(delta)
	if headless or main.local_player == null:
		return
	_wald(delta, main._flat(main.local_player.global_position))
	_buehne()
	zettel_t -= delta
	if zettel_t <= 0.0:
		zettel_t = 1.0
		_zettel()
	if spiel_k == 0:
		_trommeln(delta)


# ---------------------------------------------------------------- Was kommt als Nächstes?

## Update 200: genau ein nächstes Ziel für die Band, [Satz, Ort für den Wegweiser oder Vector3.INF]
func naechstes() -> Array:
	var z: int = main.unlocked_zone
	var kann: Array = fk.musikanten.lieder()
	var wl: Node = fk.waldlieder
	if wl.offen() and not wl.unterwegs().is_empty():
		return [tr("Ihr habt ein Lied aus dem Wald dabei: %s. Stellt euch vor die Bühne, dann lernt die Band es.") % tr(wl.titel(wl.unterwegs()[0])), Vector3.INF]
	if fk.konzert.offen() and not fk.konzert.schon(fk.kapitel.jetzt()):
		return [tr("Euer großes Konzert für dieses Kapitel fehlt noch. Drückt [E] am Plakat neben der Bühne und ladet alle ein."), Vector3.INF]
	for k in LEUTE.size():
		if offen() and not dabei(k) and z >= int(LEUTE[k].zone) and haus_pos(k) != Vector3.INF and (k != 3 or kann.size() >= 3):
			return [tr("In Zone %d wohnt jemand, der in eure Band passt. Besucht ihn und redet mit ihm.") % int(LEUTE[k].zone), haus_pos(k)]
	for q in range(z, 0, -1):
		if not kann.any(func(e): return int(e) == q) and fk.musikanten.pos(q) != Vector3.INF:
			return [tr("In Zone %d spielt jemand ein Lied, das ihr noch nicht kennt. Hört eine Weile zu, dann könnt ihr es.") % q, fk.musikanten.pos(q)]
	if fk.klangholz.offen() and fk.klangholz.habe().is_empty():
		return [tr("Baut in der Klangwerkstatt euer erstes eigenes Instrument aus Holz."), fk.klangholz.node.global_position]
	if fk.bandtour.offen() and main.draussen.wald.RAST.any(func(q): return fk.bandtour.hindernis(q) == ""):
		return [tr("Der Bandwagen ist bereit. Fahrt mit der Band zu einem Rastlager im Wald."), fk.bandtour.node.global_position]
	if fk.buehne.offen() and fk.buehne.stufe() < fk.buehne.TEILE.size():
		return [fk.buehne.satz(), Vector3.INF]
	if fk.buehne.stufe() >= fk.buehne.TEILE.size() and not fk.bandbuch.naechstes().is_empty():  # Runde 207: das Buch führt weiter
		return fk.bandbuch.naechstes()
	return [tr("Öffnet die nächste Zone. Dort spielt jemand ein neues Lied.") if z < main.MAX_ZONE else tr("Eure Band kann jetzt alles. Spielt einfach, worauf ihr Lust habt."), Vector3.INF]


## Steht oben in jedem Fenster der Band
func ziel_kachel(eltern: Control) -> void:
	var n := naechstes()
	main.guistil.kachel(eltern, "f_stern", main.guistil.GOLD, "Das Nächste für die Band", n[0], [] if n[1] == Vector3.INF else [["Vogel zeigt den Weg", true, func():
		main.open_overlay("")
		fk.wegvogel.zeig(n[1])]], "card_max", -1, true)


# ---------------------------------------------------------------- Ziel, Fenster

func target(_p: Vector3) -> Array:
	if node == null or not node.is_visible_in_tree() or spiel_k >= 0:
		return []
	for k in da:
		if not dabei(k) and da[k].f.n.visible and (k != 1 or weg_n >= 3 and ivo_ziel == Vector3.INF) and (k != 4 or zahm and main.is_night()) and fk.schaut(da[k].f.n.global_position + Vector3(0, 0.8, 0), NAH, 0.86):
			return ["figur", k]
	return ["brett"] if fk.schaut(node.global_position, 4.6, 0.9) else []


func prompt(t: Array) -> String:
	if t[0] == "takt":
		return ""
	return "[E] Mit %s reden" % LEUTE[t[1]].name if t[0] == "figur" else "[E] Fritz sucht Leute für die Band"


func use(t: Array) -> void:
	seite = -1 if t[0] == "brett" else int(t[1])
	if seite == 2:
		richtig = 0
		satz = ""
		_frage(true)
	if seite == 3:
		richtig = 0
		satz = ""
		if fk.musikanten.lieder().size() >= 3:
			_ratefrage(true)
	if seite == -1:
		fk.oeffnen(self)
	else:
		fk.zeig_fenster(self, da[seite].f.n.global_position)


var seite := -1


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	if seite >= 0:
		_fill_figur(g, body)
		return
	main.overlay_title.text = "FRITZ SUCHT LEUTE"
	ziel_kachel(body)
	g.hinweis(body, "Im Wald wohnen Musiker, jeder neben einem Weg. Man hört sie schon von weitem üben. Rede mit ihnen, dann spielen sie bei jedem Lied mit.")
	var ra: GridContainer = g.raster(body, 1)
	for k in LEUTE.size():
		if k > 2 and main.unlocked_zone < int(LEUTE[k].zone) and not dabei(k):  # die Späteren hängen erst am Zettel, wenn ihre Zone offen ist
			continue
		var nr_: int = k
		var L: Dictionary = LEUTE[k]
		var kn := []
		var txt := tr(L.hin % L.zone)
		var titel := "Noch unbekannt"
		if dabei(k):
			titel = L.wer
			txt = tr("Spielt bei jedem Lied mit: %s." % L.was) if spielt(k) else tr("Macht gerade Pause.")
			kn = [["Pause" if spielt(k) else "Mitspielen", true, func(): req_pause.rpc_id(1, nr_)]]
		elif main.unlocked_zone < int(L.zone):
			txt += "\n" + tr("Zone %d ist noch zu." % L.zone)
		elif haus_pos(k) != Vector3.INF:
			kn = [["Vogel zeigt den Weg", true, func():
				main.open_overlay("")
				fk.wegvogel.zeig(haus_pos(nr_))]]
		g.kachel(ra, L.bild, [Color(0.8, 0.45, 0.3), Color(0.55, 0.75, 0.45), Color(0.95, 0.75, 0.35), Color(0.35, 0.55, 0.85), Color(0.7, 0.5, 0.85), Color(0.5, 0.65, 0.4)][k], titel, txt, kn)


func _fill_figur(g: Node, body: VBoxContainer) -> void:
	var k := seite
	var L: Dictionary = LEUTE[k]
	main.overlay_title.text = tr(L.wer).to_upper()
	var ra: GridContainer = g.raster(body, 1)
	match k:
		0:
			g.kachel(ra, L.bild, Color(0.8, 0.45, 0.3), "Trommel nach", tr(L.gruss) + "\n" + tr("Drei Runden. Ein Schlag darf daneben gehen."), [["Los geht's", true, los]])
		1:
			g.kachel(ra, L.bild, Color(0.55, 0.75, 0.45), "Er traut sich fast", tr("Meinst du, die Leute mögen eine Flöte? Fritz lacht mich bestimmt aus."), [
				["Fritz freut sich auf dich", true, func():
					main.open_overlay("")
					req_dazu.rpc_id(1, 1)]])
		2:
			g.kachel(ra, L.bild, Color(0.95, 0.75, 0.35), tr("Richtig: %d von 3" % richtig), tr(satz if satz != "" else L.gruss), [["Höher", true, func(): antwort(true)], ["Tiefer", true, func(): antwort(false)], ["Noch einmal hören", true, func(): _frage(false)]])
		3:
			if fk.musikanten.lieder().size() < 3:
				g.kachel(ra, L.bild, Color(0.35, 0.55, 0.85), "Lern erst drei Lieder", "Mit Leuten, die keine Lieder kennen, spiele ich nicht. Lern im Wald drei Lieder und komm dann wieder.", [])
				return
			g.kachel(ra, L.bild, Color(0.35, 0.55, 0.85), tr("Richtig: %d von 3" % richtig), tr(satz if satz != "" else L.gruss), [["Noch einmal hören", true, func(): _ratefrage(false)]])
			var ra2: GridContainer = g.raster(body)
			for z in raten[1]:
				g.kachel(ra2, "lied_w%d" % z, g.GOLD, fk.waldlieder.titel(z), "", [["Das ist es!", true, rate.bind(z)]])
		4:
			g.kachel(ra, L.bild, Color(0.7, 0.5, 0.85), "Frieda ist gelandet", tr(L.gruss), [["Komm mit zur Bühne", true, func():
				main.open_overlay("")
				req_dazu.rpc_id(1, 4)]])
		5:
			var hat: bool = int(main.my_inv.get("honig", 0)) + int(main.prog.get("regal", {}).get("honig", 0)) > 0
			g.kachel(ra, "item_honig", Color(1.0, 0.72, 0.25), "Ein Glas Honig für Basti", tr(L.gruss) + ("" if hat else "\n" + tr("Honig machen die Bienen auf der Bienenwiese im Camp.")), [["Honig geben", hat, func():
				main.open_overlay("")
				req_dazu.rpc_id(1, 5)]])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if posmod(begleitung(71, [7, 4, 7], true), 12) not in [7, 11, 2]:
		f.append("bandsuche Begleitung in G")
	for z in [60, 67, 72, 76, 84]:
		var h := begleitung(z, [0, 4, 7], true)
		var u := begleitung(z, [0, 4, 7], false)
		if not posmod(h, 12) in [0, 4, 7] or not posmod(u, 12) in [0, 4, 7] or h < 72 or h > 91 or u < 57 or u > 76:
			f.append("bandsuche Begleitung %d: %d %d" % [z, h, u])
	for t in TAKTE:
		var gut := (t as Array).map(func(a): return float(a) * ACHTEL_S + 0.06)
		var schlecht := (t as Array).map(func(a): return float(a) * ACHTEL_S * 2.2)
		if not stimmt(t, gut) or stimmt(t, schlecht) or stimmt(t, []):
			f.append("bandsuche Takt " + str(t))
	for l in LEUTE:
		if fk.musikanten.suche(l.zone, [], 2.7, AABB()).is_empty():
			f.append("bandsuche kein Platz für %s, frei: %s" % [l.name, range(10, 26).filter(func(q): return not fk.musikanten.suche(q, [], 2.7, AABB()).is_empty())])
	for k in LEUTE.size():
		if not BUEHNE[k].is_empty():
			for j in k:
				if not BUEHNE[j].is_empty() and Vector2.from_angle(BUEHNE[k][0]).distance_to(Vector2.from_angle(BUEHNE[j][0]) * float(BUEHNE[j][1]) / float(BUEHNE[k][1])) * float(BUEHNE[k][1]) < 1.7:
					f.append("bandsuche %s steht auf %s" % [LEUTE[k].name, LEUTE[j].name])
		if not fk.bandheld.INSTR_DAZU.has(10 + k):
			f.append("bandsuche %s nicht in der Notenbahn" % LEUTE[k].name)
	var alt = main.prog.get("bandsuche")
	main.prog["bandsuche"] = {"da": [0.0, 2.0], "aus": [2.0], "o": {"1": [4.0, 5.0, 0.0]}}
	if not alle and (not dabei(0) or dabei(1) or spielt(2)) or haus_pos(1) != Vector3(4, 0, 5) or haus_pos(0) != Vector3.INF:
		f.append("bandsuche Daten")
	var lieder = main.prog.get("lieder")   # Update 200: immer genau ein nächstes Ziel, ein mitgebrachtes Lied zuerst
	var gebracht = main.prog.get("waldlied")
	var zone: int = main.unlocked_zone
	for z in [1, 6, 25]:
		main.unlocked_zone = z
		for l in [[], range(1, 26)]:
			main.prog["lieder"] = l
			main.prog["waldlied"] = {"g": l}
			if str(naechstes()[0]).length() < 20 or "%" in str(naechstes()[0]):
				f.append("bandsuche nächstes Ziel Zone %d: %s" % [z, naechstes()])
	main.prog["lieder"] = [3.0]
	main.prog["waldlied"] = {"g": []}
	if fk.waldlieder.offen() and not tr(fk.waldlieder.titel(3)) in str(naechstes()[0]):
		f.append("bandsuche nächstes Ziel ohne Lied: %s" % [naechstes()])
	main.unlocked_zone = zone
	for a in [["bandsuche", alt], ["lieder", lieder], ["waldlied", gebracht]]:
		if a[1] == null:
			main.prog.erase(a[0])
		else:
			main.prog[a[0]] = a[1]
	return f


func posen() -> void:
	var ma = main
	var kam := func(von: Vector3, nach: Vector3):
		var c: Camera3D = ma.get_node_or_null("BsKamera")
		if c == null:
			c = Camera3D.new()
			c.name = "BsKamera"
			ma.add_child(c)
		c.global_position = von
		c.look_at(nach)
		c.make_current()
	ma.shot_posen.append(["bs_brett", func():
		ma.day_time = 0.45
		ma.prog["bandsuche"] = {"da": [], "aus": [], "o": {}}
		seite = -1
		ma._pose(node.global_position + Vector3(-3.0, -1.75, 0), node.global_position, 0.0)
		fk.zeig_fenster(self, node.global_position)
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["bs_buehne", func():
		ma.open_overlay("")
		var l: Dictionary = ma.juke.SONGS[2]
		ma.play_song_z.rpc(l.t, ma.juke.SATZ.packen(ma.juke.text_notes(l.n, l.bpm)), "Adrian", 0)
		ma._pose(ma.FIRE_POS + Vector3(-2, 0.2, 2), ma.FIRE_POS + Vector3(8, 1, 0), 0.0)
		kam.call(ma._flat(ma.FIRE_POS) + Vector3(-1.0, 3.4, 0.6), ma._flat(ma.FIRE_POS) + Vector3(7.0, 0.8, -1.0))
		await get_tree().create_timer(4.0).timeout])
	for o in [["platz", Vector3(-0.9, 1.7, 0.0)], ["publikum", Vector3(-6.5, 1.7, 0.0)]]:   # Update 200: so sieht man die ganze Band
		ma.shot_posen.append(["bs_vorn_" + o[0], func():
			ma.prog["bandsuche"] = {"da": range(LEUTE.size()), "aus": [], "o": {}}
			ma.unlocked_zone = 25
			var fe: Vector3 = ma._flat(ma.FIRE_POS)
			ma._pose(fe + Vector3(-9.0, 0.2, 6.0), fe, 0.0)
			kam.call(fe + o[1], fe + Vector3(7.0, 1.3, 0.0))
			await get_tree().create_timer(3.0).timeout])
	for k in LEUTE.size():
		ma.shot_posen.append(["bs_haus%d" % k, func():
			var z: int = LEUTE[k].zone
			var o: Array = fk.musikanten.suche(z, [], 2.7)
			ma.prog["bandsuche"]["o"][str(k)] = o
			var p := haus_pos(k)
			var vorn := Vector3(0, 0, -1).rotated(Vector3.UP, float(o[2]))
			ma._pose(p + vorn * 6.5 + Vector3(0, 0.3, 0), p + Vector3(0, 1, 0), 0.0)
			await get_tree().create_timer(3.5).timeout
			kam.call(p + vorn * 5.6 + vorn.rotated(Vector3.UP, 0.9) * 1.6 + Vector3(0, 2.2, 0), p + Vector3(0, 0.95, 0))
			await get_tree().create_timer(0.4).timeout])
	ma.shot_posen.append(["bs_dudo", func():
		var h0 := haus_pos(0)
		ma._pose(h0 + Vector3(4.5, 0.2, 4.5), h0, 0.0)
		await get_tree().create_timer(2.5).timeout
		if da.has(0):
			var p: Vector3 = da[0].f.n.global_position
			ma._pose(p + (p - h0).normalized() * 3.2, p, 0.0)
			ma.local_player.cam.make_current()
			await get_tree().create_timer(1.0).timeout
			spiel_k = 0
			runde = 1
			_vor()
			ma.ui_root.visible = true
			await get_tree().create_timer(1.8).timeout])
	ma.shot_posen.append(["bs_hanni", func():
		spiel_k = -1
		schau_zeigen(false)
		ma._pose(haus_pos(2) + Vector3(0, 0.2, -5.0).rotated(Vector3.UP, float(ort(2)[2])), haus_pos(2) + Vector3(0, 0.8, 0), 0.0)
		await get_tree().create_timer(2.5).timeout
		if da.has(2):
			use(["figur", 2])
			await get_tree().create_timer(1.2).timeout])
