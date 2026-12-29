extends "res://spassort.gd"
## Update 170 "Auf Tour": An der Südstraße steht der bunte Bandwagen. Alle fünf Nächte im Camp fährt die Band zu jedem Rastlager (waldzonen.RAST) und spielt dort.
## Ablauf (der Host zählt, alle rechnen den Weg selbst): laden (10 s, hinten aufsteigen) -> hin -> spielt (zwei eigene Lieder) -> packen -> zurueck.
## Unterwegs schauen Bongo, Tiki und wer sonst dabei ist aus den Fenstern. Die Bühne hängt an dorf.anker, sie zieht mit um:
## Mitspiel-Platz, Podeste und Bandmitglieder (bandsuche.gd) sind also auch am Rastlager da. Der Konzert-Bogen bleibt im Camp.
## Daten: main.prog.bandtour {l: {Zone: Camp-Tag vom letzten Mal}, n: {Zone: wie oft}}

const PLATZ := AABB(Vector3(-3.3, 0, -1.1), Vector3(6.6, 3.2, 2.2))
const RINGE := [30.0]
const LADEN_S := 12.0
const PACKEN_S := 12.0
const V_MIN := 6.0
const FAHRT_MAX := 90.0
const SITZ := [Vector3(-0.4, 1.03, 1.55), Vector3(0.4, 1.03, 1.55)]
const FENSTER_ := [Vector3(0.95, 1.36, 0.55), Vector3(-0.95, 1.36, -0.65), Vector3(-0.95, 1.36, 0.55), Vector3(0.95, 1.36, -0.65)]  # Hals
const RAEDER := [Vector3(-0.95, 0.5, -1.25), Vector3(0.95, 0.5, -1.25), Vector3(-0.95, 0.5, 1.15), Vector3(0.95, 0.5, 1.15)]
const FELD := AABB(Vector3(-4.6, 0, -8.0), Vector3(13.4, 3, 16.0))     # so viel Platz braucht die Bühne, vom Anker aus
const LEUTE := [Vector3(-2.4, 0, -2.6), Vector3(-2.7, 0, -0.9), Vector3(-2.6, 0, 0.9), Vector3(-2.3, 0, 2.6), Vector3(-3.9, 0, -3.4), Vector3(-4.1, 0, -1.8), Vector3(-4.2, 0, 0.0), Vector3(-4.1, 0, 1.8), Vector3(-3.8, 0, 3.4)]
const LIEDER := {5: [0, 1], 10: [1, 3], 15: [2, 0], 20: [3, 1]}         # aus karaoke.gd
const LOHN := 9.0

var phase := ""
var zone := 5
var seit := 0.0
var mit: Array = []            # wer hinten mitfährt
var wagen: Node3D
var raeder: Array = []
var koepfe: Array = []
var esel: Node3D
var strecke := PackedVector3Array()
var lang := PackedFloat32Array()
var dauer := 60.0
var titel_soll := ""
var lied_n := 0
var pause := 0.0
var acc := 0.0
var baeume := PackedInt32Array()
var bogen_xf := Transform3D()
var bogen: Node3D
var huf := 0.0
var cam_alt := -1.0
var guete := 0.0


func offen() -> bool:
	return band_offen(3)


func unterwegs() -> bool:
	return phase != ""


## Die Band sitzt im Wagen
func faehrt() -> bool:
	return phase in ["laden", "hin", "packen", "zurueck"]


func daten() -> Dictionary:
	var d: Dictionary = main.prog.get("bandtour", {})
	return {"l": d.get("l", {}), "n": d.get("n", {})}


func war_erst(z: int) -> bool:
	return fk.naechte(str(daten().l.get(str(z), ""))) > 0


# ---------------------------------------------------------------- Weg und Bühne im Wald

## Der Trampelpfad, der am nächsten am Rastlager vorbeiführt: [Pfad, Abstand vom Camp, Entfernung zum Lager]
var _pfade := {}

func pfad(z: int) -> Array:
	if _pfade.has(z):
		return _pfade[z]
	var ziel: Vector3 = main._flat(main.draussen.posten.spot(z).pos)
	var r0: float = main._eucl_c(ziel)
	var best := [0, r0, 1e9]
	for k in main.TRAILS:
		for i in range(-40, 41):
			var d := pfad_punkt(k, r0 + i * 2.0).distance_to(ziel)
			if d < best[2]:
				best = [k, r0 + i * 2.0, d]
	_pfade[z] = best
	return best


func pfad_punkt(k: int, r: float) -> Vector3:
	var a: float = main.trail_angle(k, r)
	return main._flat(main.CENTER) + Vector3(cos(a), 0, sin(a)) * r


## Wo die Bühne am Rastlager steht: gegenüber auf der anderen Seite vom Pfad, möglichst genau davor (Bäume machen Platz). +X zeigt zur Band
var _orte := {}

func buehnen_ort(z: int) -> Transform3D:
	if _orte.has(z):
		return _orte[z]
	var rast: Vector3 = main._flat(main.draussen.posten.spot(z).pos)
	var pf := pfad(z)
	if pf[2] > ABSEITS:  # das Lager liegt nicht am Pfad: die Bühne steht zwischen Pfad und Lager, der Wagen biegt ab
		var hin: Vector3 = (pfad_punkt(pf[0], pf[1]) - rast).normalized()
		_ende[z] = pf[1]
		_orte[z] = Transform3D(Basis(Vector3.UP, atan2(-hin.z, hin.x)), rast + hin * 11.8)
		return _orte[z]
	var best := Transform3D()
	var bs := 1e9
	var best_r := 0.0
	for ab in [0.0, 4.0, -4.0, 8.0, -8.0, 12.0, -12.0, 16.0, -16.0]:
		var p := pfad_punkt(pf[0], pf[1] + ab)
		var t := (pfad_punkt(pf[0], pf[1] + ab + 1.0) - pfad_punkt(pf[0], pf[1] + ab - 1.0)).normalized()
		var quer := Vector3(-t.z, 0, t.x)
		if quer.dot(rast - p) > 0.0:
			quer = -quer
		var xf := Transform3D(Basis(Vector3.UP, atan2(-quer.z, quer.x)), p + quer * 0.8)
		var s := absf(ab)
		var mp: Vector3 = fk.musikanten.pos(z)
		var mitte: Vector3 = xf * Vector3(3.0, 0, 0)
		if mp != Vector3.INF and mp.distance_to(mitte) < 12.0 or mitte.distance_to(main._flat(fk.zonenleute.ort(z).p)) < 12.0:
			s += 50.0
		if (xf.affine_inverse() * rast).x > -7.0:
			s += 100.0
		if s < bs:
			bs = s
			best = xf
			best_r = pf[1] + ab
	_orte[z] = best
	_ende[z] = best_r
	return best


const ABSEITS := 14.0
var _ende := {}               # Zone -> Abstand vom Camp, auf dem die Bühne am Pfad steht


## Südstraße, Südtor, Rundweg, Trampelpfad bis zur Bühne
func weg_punkte(z: int) -> PackedVector3Array:
	var c: Vector3 = main._flat(main.CENTER)
	var h := heim().origin
	var out := PackedVector3Array([h, h + Vector3(-signf(h.x), 0, 5.0), Vector3(c.x, 0, h.z + 11.0), c + Vector3(0, 0, LP.RUND_R - 4.0)])
	var bo := buehnen_ort(z)
	var k: int = pfad(z)[0]
	var ziel_a: float = main.trail_angle(k, LP.RUND_R + 4.0)
	var d := wrapf(ziel_a - PI / 2.0, -PI, PI)
	var n := maxi(2, ceili(absf(d) * LP.RUND_R / 6.0))
	for i in range(1, n):
		var a := PI / 2.0 + d * i / n
		out.append(c + Vector3(cos(a), 0, sin(a)) * LP.RUND_R)
	var ende: float = _ende[z]      # der Wagen hält kurz vor der Bühne am Wegrand
	while pfad_punkt(k, ende).distance_to(bo.origin) < 10.5:
		ende -= 0.5
	var r := LP.RUND_R + 4.0
	while r < ende:
		out.append(pfad_punkt(k, r))
		r += 6.0
	if pfad(z)[2] > ABSEITS:
		var p := pfad_punkt(k, ende)
		out.append(p)
		var q := 1.0 if (bo * Vector3(9, 0, 11)).distance_to(p) < (bo * Vector3(9, 0, -11)).distance_to(p) else -1.0
		out.append_array([bo * Vector3(9, 0, 11 * q), bo * Vector3(2.0, 0, 11.5 * q)])
	else:
		out.append(pfad_punkt(k, ende) + bo.basis.x * 1.7)
	return out


## So steht der Wagen daheim: längs zur Südstraße, der Esel schaut zum Südtor
func heim() -> Transform3D:
	var b := Basis(Vector3.UP, node.rotation.y - PI / 2.0)
	if b.z.z > 0.0:
		b = b.rotated(Vector3.UP, PI)
	return Transform3D(b, node.position + b.z)


func _messen() -> void:
	lang = PackedFloat32Array([0.0])
	for i in range(1, strecke.size()):
		lang.append(lang[-1] + strecke[i].distance_to(strecke[i - 1]))
	dauer = clampf(lang[-1] / V_MIN, 20.0, FAHRT_MAX)


## Punkt nach u (0 bis 1) der Strecke, sanft anfahren und bremsen
func punkt(u: float) -> Vector3:
	return bei_m(meter(u))


func meter(u: float) -> float:
	var s := clampf(u, 0.0, 1.0)
	var q := 0.04
	s = (s * s / (2.0 * q) if s < q else (s - q / 2.0 if s < 1.0 - q else 1.0 - q - (1.0 - s) * (1.0 - s) / (2.0 * q))) / (1.0 - q)
	return s * lang[-1]


func bei_m(m: float) -> Vector3:
	var i := clampi(lang.bsearch(m), 1, strecke.size() - 1)
	return strecke[i - 1].lerp(strecke[i], clampf((m - lang[i - 1]) / maxf(0.01, lang[i] - lang[i - 1]), 0.0, 1.0))


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_los(z: int) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or phase != "" or not offen() or not z in main.draussen.wald.RAST or not spieler_nah(s, 10.0):
		return
	var nein := hindernis(z)
	if nein != "":
		main._tell(s, nein)
		return
	main.stop_song.rpc()
	stand.rpc("laden", z, 0.0, [])
	main._send_team(0, "Die Band fährt zum Rastlager in Zone %d. Steigt hinten auf, gleich geht es los!" % z)


func hindernis(z: int) -> String:
	if z > int(main.unlocked_zone):
		return "Zone %d ist noch zu." % z
	if war_erst(z):
		return "Dort hat die Band gerade erst gespielt. " + fk.naechte_text(str(daten().l[str(z)]))
	if main.prog.get("bandpause", false):
		return "Die Band macht gerade Pause. Schlag auf Bongos Trommel, dann spielt sie wieder."
	if fk.konzert.phase != "" or fk.karaoke.phase != "" or fk.campfest.laeuft():
		return "Im Camp wird gerade gefeiert. Danach kann der Wagen losfahren."
	return fk.bandheld.mitten_drin()


@rpc("any_peer", "call_local", "reliable")
func req_mit(an: bool) -> void:
	var s: int = main._sender()
	if not multiplayer.is_server():
		return
	var neu: Array = mit.filter(func(p): return p != s)
	if an:
		if not faehrt() or mit.size() >= plaetze_n() or s in mit or main._player(s) == null or main._player(s).global_position.distance_to(wagen_ort()) > (9.0 if not fk.trudeband.dabei() else 18.0):
			return
		neu.append(s)
	sitze.rpc(neu)


## Zwei Plätze hinten am Wagen, zwei auf Trude, wenn sie mitkommt (trudeband.gd)
func plaetze_n() -> int:
	return SITZ.size() + (2 if fk.trudeband.dabei() else 0)


func wagen_ort() -> Vector3:
	if phase in ["laden", "zurueck"] and (phase == "laden" or seit >= dauer):
		return heim().origin
	if phase == "hin":
		return punkt(seit / dauer)
	if phase == "zurueck":
		return punkt(1.0 - seit / dauer)
	return strecke[-1] if phase != "" and not strecke.is_empty() else heim().origin


func _spiele(i: int) -> void:
	titel_soll = str(fk.karaoke.LIEDER[i].t)
	acc = -2.0
	main.play_song_z.rpc(titel_soll, main.juke.SATZ.packen(fk.karaoke.als_lied(i)), "Fritz", 0)


func _host(delta: float) -> void:
	var da: Array = mit.filter(func(p): return main._player(p) != null)
	if da.size() != mit.size():
		sitze.rpc(da)
	match phase:
		"laden":
			if seit > LADEN_S:
				_platz_machen()
				stand.rpc("hin", zone, 0.0, mit)
		"hin":
			if seit > dauer:
				_ankommen()
		"spielt":
			_auftritt(delta)
		"packen":
			if seit > PACKEN_S:
				stand.rpc("zurueck", zone, 0.0, mit)
		"zurueck":
			if seit > dauer:
				if not baeume.is_empty():  # alle Bäume stehen wieder da
					main.set_tree_states.rpc(baeume, 0)
					baeume = PackedInt32Array()
				stand.rpc("", zone, 0.0, [])
				main._send_team(0, "Der Bandwagen ist wieder da. Die Band packt am Lagerfeuer aus.")
				main._start_next_song()


func baeume_in(xf: Transform3D, box: AABB) -> PackedInt32Array:
	var probe := Node3D.new()
	main.add_child(probe)
	probe.global_transform = xf
	var out: PackedInt32Array = fk.baeume_auf(probe, box)
	main.remove_child(probe)
	probe.free()
	return out


## Bäume auf der Bühne und auf dem Stück abseits vom Pfad machen Platz, bis der Wagen wieder daheim ist
func _platz_machen() -> void:
	baeume = baeume_in(buehnen_ort(zone), FELD)
	for i in (range(strecke.size() - 2, strecke.size()) if pfad(zone)[2] > ABSEITS else []):
		var d := strecke[i] - strecke[i - 1]
		for b in baeume_in(Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), strecke[i - 1]), AABB(Vector3(-1.8, 0, -d.length() - 2.5), Vector3(3.6, 3, d.length() + 2.5))):
			if not b in baeume:
				baeume.append(b)
	if not baeume.is_empty():
		main.set_tree_states.rpc(baeume, 2)


func _ankommen() -> void:
	if baeume.is_empty():
		_platz_machen()
	lied_n = 0
	pause = 4.0
	guete = 0.0
	stand.rpc("spielt", zone, 0.0, [])


func _auftritt(delta: float) -> void:
	if main.prog.get("bandpause", false):
		_einpacken(false)
		return
	if pause > 0.0:
		pause -= delta
		if pause <= 0.0:
			if lied_n < 2:
				_spiele(LIEDER.get(zone, [0, 1])[lied_n])
			else:
				_einpacken(true)
		return
	acc += delta
	if acc < 1.0:
		return
	acc = 0.0
	guete = maxf(guete, fk.konzert._mitspiel())
	if not main.juke.playing or main.juke.title != titel_soll:
		lied_n += 1
		pause = 4.0
		fk.konzert.klatschen.rpc()


func _einpacken(fertig: bool) -> void:
	main.stop_song.rpc()
	if fertig:
		var d := daten().duplicate(true)
		d.l[str(zone)] = fk.camp_tag()
		d.n[str(zone)] = int(d.n.get(str(zone), 0)) + 1
		main.prog["bandtour"] = d
		var o := buehnen_ort(zone).origin
		var voll: float = fk.tageslohn("tour%d" % zone)
		for p in main.players_node.get_children():
			if main._flat(p.global_position).distance_to(o) < 40.0:
				var g: float = fk.preis(LOHN + 6.0 * guete) * voll
				main.money += g
				fk.buff(p.peer_id, "ohrwurm", 600.0)
				fk.erfahrung.geben(p.peer_id, "lied")
				main._tell(p.peer_id, "Die Leute vom Rastlager legen zusammen: %s für die Bandkasse." % main.fmt(g))
		main._send_team(0, "Die Band hat am Rastlager in Zone %d gespielt. Die Leute winken noch lange." % zone)
		main.sync_prog.rpc(main.prog)
	stand.rpc("packen", zone, 0.0, [])


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func sitze(wer: Array) -> void:
	var war: bool = ich_id() in mit
	mit = wer
	if war and not ich_id() in mit:
		_absteigen()


func _absteigen() -> void:
	var lp = main.local_player
	if lp == null:
		return
	lp.global_position = wagen.global_transform * Vector3(0, 0.3, 3.2)
	if cam_alt > 0.0 and lp.spring:
		lp.kamera_normal()
	cam_alt = -1.0


@rpc("authority", "call_local", "reliable")
func stand(ph: String, z: int, s: float, wer: Array) -> void:
	var war := phase
	phase = ph
	zone = z
	seit = s
	if ph != "" and strecke.is_empty() or ph == "laden":
		strecke = weg_punkte(z)
		_messen()
	sitze(wer)
	if ph == "":
		strecke = PackedVector3Array()
	_buehne_setzen(ph in ["hin", "spielt", "packen"] and ph != "")
	if ph == "spielt" or war == "spielt":
		for x in [0.0, 7.0]:
			fk.pflanzen_neu(buehnen_ort(z) * Vector3(x, 0, 0))
	if headless:
		return
	main.overlay_auffrischen()
	if main.overlay_kind == "fk_" + str(name) and ph == "laden":
		main.open_overlay("")
	var bo := buehnen_ort(z)
	if ph == "spielt":
		var orte := []
		for o in LEUTE:
			orte.append(bo * o)
		fk.konzert.leute_kommen(orte, main._flat(bo * Vector3(5.7, 0, 0)), main._flat(main.draussen.posten.spot(z).pos))
		main.chips(bo * Vector3(4, 0.6, 0), Color(0.9, 0.75, 0.4), 20)
	elif war == "spielt":
		fk.konzert.klatschen()
		fk.konzert.leute_gehen()


## Die Bühne samt Band umziehen. Der Bogen gehört ins Camp und bleibt stehen
func _buehne_setzen(fort: bool) -> void:
	var an: Node3D = main.dorf.anker
	if an == null:
		return
	if bogen == null:
		bogen = fk.konzert.bogen_knoten()
		bogen_xf = bogen.global_transform
	bogen.top_level = true
	an.global_transform = buehnen_ort(zone) if fort else Transform3D(Basis(), main.FIRE_POS)
	bogen.global_transform = bogen_xf
	main.dorf.b_key = ""      # neue Plätze, und wer sichtbar ist
	if faehrt():
		main.drum_p = Vector3(an.position.x, main.drum_p.y, an.position.z)


func an_neuen(id: int) -> void:
	if phase != "":
		stand.rpc_id(id, phase, zone, seit, mit)


func frei_halten(p: Vector3) -> bool:
	return phase == "spielt" and (buehnen_ort(zone).affine_inverse() * p).length() < 11.0


# ---------------------------------------------------------------- Bauen und Bild

func bauen() -> void:
	node = Node3D.new()
	node.name = "Bandwagen"
	main.add_child(node)
	wagen = Node3D.new()
	wagen.name = "BandwagenFahrt"
	main.add_child(wagen)
	fk.teil(wagen, "band7", "BandWagen", Vector3.ZERO)
	for r in RAEDER:
		raeder.append(fk.teil(wagen, "band7", "BandRad", r))
	for q in [-1.0, 1.0]:
		var schrift: Label3D = fk.schild(wagen, "Dschungel-Band", Vector3(q * 1.0, 2.16, -0.2), 30, Color(1, 0.93, 0.75), q * PI / 2.0)
		schrift.visibility_range_end = 35.0
		fk.bandname.schild(schrift, 2.4)
	esel = main.draussen.karawane.tier("Esel", false) if main.draussen and main.draussen.karawane else Node3D.new()
	esel.position = Vector3(0, 0, -3.05)
	wagen.add_child(esel)
	fk.verstecken(self)
	wagen.visible = false


## Köpfe in den Fenstern, kleine Figuren stehen dafür im Wagen
func _koepfe() -> void:
	if not faehrt():
		for f in koepfe:
			f.n.queue_free()
		koepfe.clear()
		return
	if not koepfe.is_empty():
		return
	for i in 4:
		var f: Dictionary
		if i >= 2 and fk.bandsuche.dabei(i - 2 if i == 2 else 2):
			f = fk.bandsuche.figur(wagen, 0 if i == 2 else 2)
			if f.has("ding"):
				f.ding.visible = false
		else:
			f = FIG.bauen(main, wagen, ["affe", "tukan", "holz", "affe"][i], Vector3.ZERO, 0.0, 4)
		f.n.rotation.y = -PI / 2.0 if FENSTER_[i].x > 0.0 else PI / 2.0
		f.n.scale = Vector3.ONE * 0.62
		f.n.position = FENSTER_[i] - Vector3(0, f.kopf.position.y * 0.62, 0)
		for t in f.k.get_children():  # nur der Kopf schaut heraus
			t.visible = t == f.kopf
		koepfe.append(f)


func _process(delta: float) -> void:
	if node == null or not main.in_game or main.prog.is_empty() or main.juke == null or not ort_da():
		return
	if phase != "":
		if strecke[0].distance_to(heim().origin) > 0.5:   # wer mitten in der Fahrt dazukommt: sein Bandwagen-Platz stand noch nicht, als der Stand ankam
			strecke = weg_punkte(zone)
			_messen()
		seit += delta
		if multiplayer.is_server():
			_host(delta)
	if headless or main.local_player == null:
		return
	wagen.visible = true
	_koepfe()
	var faehrt_: bool = phase in ["hin", "zurueck"] and seit < dauer
	if phase == "" or phase == "laden":
		wagen.global_transform = heim()
	else:
		var u := clampf(seit / dauer, 0.0, 1.0) if phase == "hin" else (1.0 - clampf(seit / dauer, 0.0, 1.0) if phase == "zurueck" else 1.0)
		var p := punkt(u)
		var schritt := 1.4 / lang[-1]
		var v: Vector3 = punkt(minf(u + schritt, 1.0)) - punkt(maxf(u - schritt, 0.0))
		if phase == "zurueck":
			v = -v
		wagen.global_position = p
		if v.length() > 0.1:
			var ry := atan2(-v.x, -v.z)
			wagen.rotation = Vector3(0, lerp_angle(wagen.rotation.y, ry, minf(1.0, delta * 4.0)) if seit > 0.3 else ry, 0)
	var ab: float = main.local_player.global_position.distance_to(wagen.global_position)
	if ab < 120.0:
		var v_: float = lang[-1] / dauer if faehrt_ else 0.0
		main.draussen.karawane.tier_anim(esel, 1.0 if faehrt_ else 0.0, uhr_() * (6.0 + v_ * 0.5))
		if faehrt_:
			for r in raeder:
				r.rotation.x -= v_ / 0.5 * delta
			wagen.get_child(0).rotation.z = 0.012 * sin(uhr_() * 5.0)
			huf -= delta
			if huf <= 0.0 and ab < 50.0:
				huf = 0.5
				main.play_sfx("schelle", wagen.global_position + Vector3(0, 1, 0), -16.0, 1.3, true)
				main.play_sfx("holzblock", wagen.global_position, -18.0, 0.7, true)
		for i in koepfe.size():  # sie wippen und winken
			koepfe[i].k.position.y = 0.03 * absf(sin(uhr_() * 3.0 + i))
			if koepfe[i].kopf:
				koepfe[i].kopf.rotation.z = 0.12 * sin(uhr_() * 2.0 + i * 1.7)
	if not fk.konzert.leute.is_empty() and phase != "":
		fk.konzert.seit += delta
		fk.konzert.leute_tick(delta, 0.55 + 0.4 * guete if main.juke.playing else 0.0, not main.juke.playing)


func uhr_() -> float:
	return Time.get_ticks_msec() / 1000.0


func faehrt_mit() -> bool:
	return phase != "" and ich_id() in mit and wagen != null


## Aus player.gd: wer hinten sitzt, den bewegt der Wagen. Die Kamera bleibt frei
func faehrt_mich(p, _delta: float) -> bool:
	if not faehrt_mit():
		return false
	if cam_alt < 0.0 and p.spring:
		cam_alt = p.spring.spring_length
		if not p.first_person:
			p.spring.spring_length = maxf(cam_alt, 7.0)
	p.velocity = Vector3.ZERO
	p.riding = false
	var i := mit.find(ich_id())
	var oben: Vector3 = fk.trudeband.sitz(i - 2) if i > 1 else Vector3.INF
	p.global_position = oben if oben != Vector3.INF else wagen.global_transform * SITZ[mini(i, 1)]
	p.pivot.rotation = Vector3(p.pitch, p.yaw, 0)
	return true


# ---------------------------------------------------------------- Ziel, Fenster

func target(_p: Vector3) -> Array:
	if node == null or not node.visible:
		return []
	if ich_id() in mit:
		return ["ab"]
	if phase == "spielt" or not fk.schaut(wagen.global_position + Vector3(0, 1.2, 0), 5.2, 0.8) and not (fk.trudeband.k != null and fk.schaut(fk.trudeband.k.global_position + Vector3(0, 1.4, 0), 5.2, 0.8)):
		return []
	if phase == "":
		return ["wagen"]
	return ["auf"] if mit.size() < plaetze_n() else []


func prompt(t: Array) -> String:
	return {"wagen": "[E] Wohin fährt die Band?", "auf": "[E] Hinten mitfahren", "ab": "[E] Absteigen"}[t[0]]


func use(t: Array) -> void:
	match t[0]:
		"wagen":
			fk.oeffnen(self, node.global_position)
		"auf":
			req_mit.rpc_id(1, true)
		"ab":
			req_mit.rpc_id(1, false)


func fill() -> void:
	var g: Node = main.guistil
	var body: VBoxContainer = main.overlay_body
	main.overlay_title.text = "DIE BAND GEHT AUF TOUR"
	g.hinweis(body, "Wohin soll es gehen? Zwei Leute dürfen hinten mitfahren. Bis die Band zurück ist, ist es am Lagerfeuer still.")
	if fk.trudeband.offen() and fk.trudeband.wach():
		g.hinweis(body, "Trude trägt die schweren Sachen. Auf ihrem Rücken ist noch Platz für zwei.")
	var ra: GridContainer = g.raster(body)
	var d := daten()
	for z in main.draussen.wald.RAST:
		var nr_: int = z
		var nein := hindernis(z)
		var n := int(d.n.get(str(z), 0))
		var txt := tr("Rastlager in Zone %d" % z)
		if nein != "":
			txt += "\n" + tr(nein)
		elif n > 0:
			txt += "\n" + tr("Schon %d Mal gespielt. Sie kennen eure Lieder." % n)
		else:
			txt += "\n" + tr("Dort hat noch nie eine Band gespielt.")
		g.kachel(ra, "mu_banjo", main.ZONES[z].leaf, main.ZONES[z].name, txt, [["Losfahren", nein == "" and phase == "", func(): req_los.rpc_id(1, nr_)]])


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	for z in main.draussen.wald.RAST:
		strecke = weg_punkte(z)
		_messen()
		var bo := buehnen_ort(z)
		if strecke.size() < 10 or dauer > FAHRT_MAX or strecke[-1].distance_to(bo.origin) > 22.0 or main.zone_at(bo.origin) != z:
			f.append("bandtour Weg %d: %d Punkte, %.0f s, Ende %.0f m vor der Bühne in Zone %d" % [z, strecke.size(), dauer, strecke[-1].distance_to(bo.origin), main.zone_at(bo.origin)] )
		var alt := punkt(0.0)
		for i in range(1, 101):
			var p := punkt(i / 100.0)
			if p.distance_to(alt) > lang[-1] / 100.0 * 1.3:
				f.append("bandtour springt in Zone %d bei %d" % [z, i])
				break
			alt = p
		var rast: Vector3 = bo.affine_inverse() * main._flat(main.draussen.posten.spot(z).pos)
		print("BANDTOUR Zone %d: Pfad %s, Lager von der Bühne aus %s, %.0f s" % [z, str(pfad(z)), str(rast), dauer])
		if rast.x > -6.0 or rast.length() > 34.0:
			f.append("bandtour Bühne steht im Rastlager %d: %s" % [z, str(rast)])
	strecke = PackedVector3Array()
	var sicher = main.prog.get("bandtour")
	var kl = main.prog.get("klima", {}).duplicate()
	main.prog["klima"] = {"tage": 40}
	main.prog["bandtour"] = {"l": {"5": "c36"}, "n": {"5": 1.0}}
	if not war_erst(5) or war_erst(10) or fk.naechte("c40") != 5 or fk.naechte("c41") != 0 or fk.naechte("2026-12-25") != 0:
		f.append("bandtour gerade erst")
	main.prog["klima"] = {"tage": 41}
	var tl = main.prog.get("tageslohn")
	main.prog.erase("tageslohn")
	if fk.tageslohn("probe") != 1.0 or fk.tageslohn("probe") != 0.25:
		f.append("tageslohn")
	main.prog["tageslohn"] = tl if tl else {}
	if war_erst(5) or int(daten().n["5"]) != 1:
		f.append("bandtour gestern")
	main.prog["klima"] = kl
	f.append_array(_ablauf())
	if sicher == null:
		main.prog.erase("bandtour")
	else:
		main.prog["bandtour"] = sicher
	return f


## Eine ganze Tour im Schnelldurchlauf. Danach stehen alle Bäume wieder
func _ablauf() -> Array:
	var f := []
	for z in [5, 20]:
		var war := []
		var frei := 0
		stand.rpc("laden", z, 0.0, [])
		for i in 14:
			if war.is_empty() or war[-1] != phase:
				war.append(phase)
			if phase == "":
				break
			frei = maxi(frei, baeume.size())
			seit = 999.0
			pause = 0.01 if pause > 0.0 else 0.0
			if phase == "spielt" and pause <= 0.0:
				main.juke.title = "x"
				acc = 2.0
			_host(0.1)
		if war != ["laden", "hin", "spielt", "packen", "zurueck", ""] or not war_erst(z) or not baeume.is_empty() or frei < baeume_in(buehnen_ort(z), FELD).size() or frei == 0:
			f.append("bandtour Ablauf %d: %s, Bäume %d" % [z, str(war), frei])
		print("BANDTOUR Zone %d: %d Bäume machen Platz" % [z, frei])
	main.stop_song.rpc()
	return f


func posen() -> void:
	var ma = main
	var kam := func(von: Vector3, nach: Vector3):
		var c: Camera3D = ma.get_node_or_null("BtKamera")
		if c == null:
			c = Camera3D.new()
			c.name = "BtKamera"
			ma.add_child(c)
		c.global_position = von
		c.look_at(nach)
		c.make_current()
	ma.shot_posen.append(["bt_heim", func():
		ma.day_time = 0.45
		ma.open_overlay("")
		var p: Vector3 = wagen.global_position
		ma._pose(p + Vector3(-5.5, 0.2, 1), p, 0.0)
		kam.call(p + Vector3(-6.2, 2.4, 3.4), p + Vector3(0, 1.1, 0.8))
		await get_tree().create_timer(1.0).timeout])
	ma.shot_posen.append(["bt_fenster", func():
		ma.unlocked_zone = maxi(ma.unlocked_zone, 12)
		fk.zeig_fenster(self, node.global_position)
		await get_tree().create_timer(1.2).timeout])
	ma.shot_posen.append(["bt_fahrt", func():
		ma.open_overlay("")
		stand("laden", 5, 0.0, [])
		stand("hin", 5, 0.0, [ich_id()])
		seit = dauer * 0.45
		if ma.local_player.first_person:
			ma.local_player.toggle_view()
		var c := Camera3D.new()
		c.name = "BtMit"
		wagen.add_child(c)
		c.position = Vector3(4.4, 2.5, -5.0)
		c.look_at(wagen.global_transform * Vector3(0, 1.1, -0.6))
		c.make_current()
		await get_tree().create_timer(2.0).timeout])
	ma.shot_posen.append(["bt_mitfahrer", func():
		var c: Camera3D = wagen.get_node("BtMit")
		c.position = Vector3(2.6, 2.3, 6.0)
		c.look_at(wagen.global_transform * Vector3(0, 1.2, 0.8))
		await get_tree().create_timer(0.5).timeout])
	ma.shot_posen.append(["bt_auftritt", func():
		sitze([])
		seit = dauer - 0.3
		await get_tree().create_timer(1.5).timeout
		var bo := buehnen_ort(5)
		ma._pose(bo * Vector3(-5.5, 0.3, 1.0), bo * Vector3(5, 1, 0), 0.0)
		kam.call(bo * Vector3(-8.0, 4.2, 5.5), bo * Vector3(2.5, 0.8, -0.6))
		await get_tree().create_timer(12.0).timeout])
	ma.shot_posen.append(["bt_band", func():
		var bo := buehnen_ort(5)
		kam.call(bo * Vector3(-0.5, 2.6, 0.5), bo * Vector3(6, 0.9, -0.5))
		await get_tree().create_timer(1.0).timeout])
