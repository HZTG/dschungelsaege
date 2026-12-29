extends "res://spassort.gd"
## Runde 219: das Axt-Solo. In der freien Stelle (bandfrei.gd) wächst bei jedem zweiten Lied ein Baum aus dem Bühnenboden. Jeder Druck genau auf den Schlag
## ist ein Axthieb, alle Mitspieler hacken zusammen. Fällt er rechtzeitig, trägt ihn das Publikum davon. Sonst schleicht er sich auf Zehenspitzen weg.
## Jeder misst seinen eigenen Takt und sagt den Hieb allen. Gemerkt: main.prog.bandaxt {Name: gefällte Bäume}, ab FEST ist die Axt aus Gold.

const BK := preload("res://baukasten.gd")
const SATZ := preload("res://bandsatz.gd")
const GENAU := 150.0            # so viele ms neben dem Schlag zählen noch
const ALLEIN := 7               # so viele Hiebe braucht einer allein
const JE := 4                   # und je weiterem Mitspieler so viele mehr
const GOLD_AB := 5
const PUNKTE := 600
const ORT := Vector3(3.9, 0, 0)  # im Saal, zwischen Feuer und Band
const FAELLT_S := 1.1

var key := -1
var stelle := -1
var hiebe := {}                 # Spieler -> Anzahl
var letzt := -1                 # Schlag, der schon gezählt hat
var gefaellt := false
var fall_t := 0.0
var hoch := 0.0                 # 0 im Boden, 1 ganz da
var ruck := 0.0
var baum: Node3D
var stamm: MeshInstance3D
var beine: MeshInstance3D
var axt: MeshInstance3D
var kerbe: MeshInstance3D
var schwung := 0.0
var wander := 0.0


# ---------------------------------------------------------------- Wann

## Dieses Lied hat einen Baum. Auf allen Rechnern gleich. Hat jemand den Bass, bleibt es beim Bass-Solo
static func hat_baum(titel: String, wer: Dictionary) -> bool:
	return posmod(titel.hash(), 2) == 0 and not wer.values().any(func(w): return w[0] == SATZ.RONNY)


## Die freie Stelle mit dem Baum: die letzte im Lied, -1 = keine
func dran(davor := 0.0) -> bool:
	var fr: Node = fk.bandheld.frei
	var i: int = fr.welche(fk.bandheld.zeit(), davor)
	return i >= 0 and i == fr.orte.size() - 1 and hat_baum(str(main.juke.title), fk.bandheld.wer)


func braucht() -> int:
	return ALLEIN + JE * maxi(0, fk.bandheld.wer.size() - 1)


func summe() -> int:
	return hiebe.values().reduce(func(a, x): return a + x, 0)


func _neu() -> void:
	if key == main.juke.start_ms:
		return
	key = main.juke.start_ms
	hiebe = {}
	letzt = -1
	gefaellt = false
	fall_t = 0.0
	wander = 0.0


# ---------------------------------------------------------------- Hacken

## Aus bandfrei.druck: der eigene Druck in der freien Stelle
func hacken() -> void:
	if not dran() or gefaellt:
		return
	_neu()
	var juke = main.juke
	var puls: float = juke.puls() - (juke.jetzt() - fk.bandheld.meine_zeit()) / maxf(1.0, juke.beat_ms)
	var schlag := roundi(puls)
	if fk.bandhaare.daneben(puls, juke.beat_ms) > GENAU or schlag == letzt:
		fk.bandheld.anzeige.wort("Genau auf den Schlag!", 1)
		return
	letzt = schlag
	hieb.rpc()


@rpc("any_peer", "call_local", "reliable")
func hieb() -> void:
	var s: int = main._sender()
	if not fk.bandheld.wer.has(s) or not dran(400.0) and not _gerade_eben():
		return
	_neu()
	if gefaellt:
		return
	hiebe[s] = int(hiebe.get(s, 0)) + 1
	schwung = 1.0
	ruck = 1.0
	if not headless and fk.bandheld.spiele:
		main.play_sfx("chop", main.drum_p, 0.0, 0.9 + 0.04 * summe())
		if baum:
			main.chips(baum.global_position + baum.global_basis * Vector3(-0.4, 0.9, 0), Color(0.8, 0.58, 0.32), 14)
	if summe() >= braucht():
		_faellt()


## Ein Hieb vom Freund ist kurz nach dem Ende der Stelle angekommen
func _gerade_eben() -> bool:
	return key == main.juke.start_ms and fk.bandheld.frei.orte.size() > 0 and fk.bandheld.zeit() < fk.bandheld.frei.orte[-1][1] + 400.0


func _faellt() -> void:
	gefaellt = true
	if multiplayer.is_server():
		var d: Dictionary = main.prog.get("bandaxt", {}).duplicate()
		for s in hiebe:
			var nm: String = main._pname(s)
			d[nm] = int(d.get(nm, 0)) + 1
		main.prog["bandaxt"] = d
		main.sync_prog.rpc(main.prog)
	var b = fk.bandheld.bahnen.get(main._my_id())
	if hiebe.has(main._my_id()) and b and b.l:
		b.l.punkte += PUNKTE
	if headless or not fk.bandheld.spiele:
		return
	fk.bandshow.sagen(tr("Baum fällt! Das Publikum fängt ihn auf."))
	main.play_sfx("knack", main.drum_p, 0.0)
	get_tree().create_timer(FAELLT_S).timeout.connect(func():
		main.play_sfx("bumm", main.drum_p, -3.0)
		main.play_sfx("applaus", main.drum_p, -1.0)
		fk.bandshow.beben(1.0)
		fk.bandpogo.toben(6.0))


# ---------------------------------------------------------------- Bild

func _process(delta: float) -> void:
	if main == null or headless or not main.in_game or fk.bandheld == null or not fk.bandheld.spiele or not main.juke.playing:
		if baum:
			baum.visible = false
			hoch = 0.0
		return
	var an := dran(900.0)
	if an:
		_neu()
	if not an and hoch <= 0.0 and not (gefaellt and fall_t < 5.0 and key == main.juke.start_ms):
		if baum:
			baum.visible = false
		return
	if baum == null:
		_bauen()
	bewegen(delta, an)


func bewegen(delta: float, an: bool) -> void:
	schwung = maxf(0.0, schwung - delta * 3.5)
	ruck = maxf(0.0, ruck - delta * 3.0)
	baum.visible = true
	axt.visible = an or gefaellt and fall_t < 0.5
	axt.rotation = Vector3(0, 0, lerpf(-1.0, 0.25, sin(minf(1.0, schwung) * PI)))
	var n := summe()
	kerbe.scale = Vector3.ONE * clampf(float(n) / braucht(), 0.02, 1.0)
	kerbe.visible = n > 0 and not gefaellt
	if gefaellt:
		fall_t += delta
		hoch = 0.0
		var q := minf(1.0, fall_t / FAELLT_S)
		var trag := smoothstep(FAELLT_S, FAELLT_S + 3.4, fall_t)
		stamm.rotation = Vector3(q * q * PI * 0.5, 0, 0)   # zur rechten Seite, ins Publikum
		stamm.position = Vector3(-trag * 3.0, 0.5 + q * 1.25 + 0.12 * absf(sin(fall_t * 7.0)) * trag, 1.2 * q + trag * 2.2)
		stamm.scale = Vector3.ONE * (1.0 - smoothstep(4.2, 4.9, fall_t))
		beine.visible = false
		return
	stamm.scale = Vector3.ONE
	stamm.rotation = Vector3(ruck * 0.07 * sin(ruck * 30.0), 0, 0)
	if an:
		if hoch <= 0.0:
			main.play_sfx("rumpel", main.drum_p, -5.0, 0.8)
			wander = 0.0
		hoch = minf(1.0, hoch + delta * 1.6)
		beine.visible = false
		baum.position = ORT + Vector3(0, -4.2 * (1.0 - hoch) * (1.0 - hoch), 0)
		stamm.position = Vector3(0, 0.0, 0)
	else:   # nicht geschafft: er schleicht sich auf Zehenspitzen davon
		if wander == 0.0:
			fk.bandshow.sagen(tr("Puh! Der Baum schleicht sich davon."))
			main.play_sfx("kicher", main.drum_p, -5.0, 0.6)
		wander += delta
		beine.visible = true
		var schritt := absf(sin(wander * 9.0))
		baum.position = ORT + Vector3(wander * 0.6, 0, -wander * 2.2)
		stamm.position = Vector3(0, 0.42 + 0.1 * schritt, 0)
		stamm.rotation.x = 0.12 * sin(wander * 9.0)
		beine.position = Vector3(0, 0.1 * schritt, 0)
		beine.rotation.x = 0.3 * sin(wander * 9.0)
		hoch = maxf(0.0, 1.0 - wander / 2.4)
		baum.scale = Vector3.ONE * minf(1.0, hoch * 4.0)
	if an:
		baum.scale = Vector3.ONE


func _bauen() -> void:
	baum = Node3D.new()
	baum.name = "SoloBaum"
	fk.bandheld.ruhe.saal.saal.add_child(baum)
	var s := BK.new(12)
	var rinde := BK.f("7a4a28")
	s.loft([BK.ring(Vector3(0, 0, 0), 0.42, 8), BK.ring(Vector3(0, 0.35, 0), 0.3, 8), BK.ring(Vector3(0.03, 1.5, 0), 0.26, 8), BK.ring(Vector3(-0.02, 2.5, 0), 0.2, 8)], rinde)
	for k in [[Vector3(0, 2.7, 0), 0.95, "4f9a3a"], [Vector3(0.4, 3.2, 0.35), 0.7, "63b348"], [Vector3(-0.35, 3.25, -0.35), 0.72, "458a34"], [Vector3(0, 3.7, 0), 0.62, "78c454"]]:
		s.kugel(k[0], k[1], BK.f(k[2]), 7, 4)
	for z in [-0.11, 0.11]:   # ein Gesicht hat er auch
		s.kugel(Vector3(-0.27, 1.62, z), 0.075, BK.f("fbfbf6"), 7, 4)
		s.kugel(Vector3(-0.335, 1.62, z), 0.035, BK.f("1b1620"), 6, 3)
	s.kiste(Vector3(-0.27, 1.36, 0), Vector3(0.05, 0.04, 0.2), BK.f("3a2114"))
	stamm = _teil_(s, "SoloStamm", baum)
	var k2 := BK.new(2)
	k2.kugel(Vector3(-0.3, 0.9, 0), 0.2, BK.f("f0cf94"), 6, 4, Vector3(0.7, 0.8, 1.5))
	kerbe = _teil_(k2, "SoloKerbe", stamm)
	var be := BK.new(3)
	for z in [-0.16, 0.16]:
		be.rohr([Vector3(0, 0.6, z), Vector3(0, 0.12, z)], [0.09, 0.07], 6, rinde)
		be.kiste(Vector3(-0.1, 0.06, z), Vector3(0.34, 0.12, 0.16), BK.f("e0473c"))
	beine = _teil_(be, "SoloBeine", baum)
	var ax := BK.new(4)
	ax.rohr([Vector3(-1.5, 0, 0), Vector3(0, 0, 0)], [0.045, 0.05], 6, BK.f("c79a58"))
	var gold: bool = int(main.prog.get("bandaxt", {}).get(fk.ich(), 0)) >= GOLD_AB
	ax.kiste(Vector3(-0.1, -0.12, 0), Vector3(0.3, 0.5, 0.09), BK.f("ffce3a" if gold else "c4ccd4", gold), Vector3.ZERO, 0.55)
	axt = _teil_(ax, "SoloAxt", baum)
	axt.position = Vector3(-0.45, 1.05, 0)


func _teil_(b: RefCounted, nm: String, an: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh(nm, fk.bandshow.BUEHNE.stoff(0))
	mi.layers = fk.bandheld.ruhe.saal.BIT
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	an.add_child(mi)
	return mi


## Aus bandfrei.malen: statt "Jetzt du!"
func rufen(a: Control, g: Vector2) -> bool:
	if not dran(1500.0):
		return false
	var m := Vector2(g.x * 0.5, g.y * 0.17)
	if not dran():
		a._text(tr("Nanu, da wächst ein Baum aus der Bühne!"), m, 30, a.CREME, true)
		return true
	var n := summe() if key == main.juke.start_ms else 0
	a._text(tr("Axt-Solo! Hack ihn im Takt um!") if not gefaellt else tr("Baum fällt!"), m, 30 if main.mobile else 38, a.GOLD, true)
	var r := Rect2(m.x - 150, m.y + 20, 300, 16)
	a.draw_rect(r.grow(3), Color(0.2, 0.1, 0.04))
	a.draw_rect(r, Color(0.42, 0.27, 0.15))
	a.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(float(n) / braucht(), 0.0, 1.0), r.size.y)), a.GOLD)
	a._text(tr("%d von %d Hieben") % [mini(n, braucht()), braucht()], m + Vector2(0, 62), 18, a.CREME, true)
	return true


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var b: Node = fk.bandheld
	var mit := 0
	for t in b.lieder():
		mit += int(hat_baum(t, {}))
	if mit < 5 or mit > b.lieder().size() - 5:
		f.append("bandaxt: %d von %d Liedern haben einen Baum" % [mit, b.lieder().size()])
	if hat_baum("a", {1: [SATZ.RONNY, 0, 0, 0]}) or hat_baum("b", {1: [SATZ.RONNY, 0, 0, 0]}):
		f.append("bandaxt: Baum mitten im Bass-Solo")
	var merk := [main.prog.get("bandaxt"), b.wer]
	var ich: int = main._my_id()
	main.prog.erase("bandaxt")
	b.wer = {ich: [0, 0, 0, 0], 78: [3, 1, 0, 0]}
	key = -5
	hiebe = {ich: 6, 78: 5}
	if summe() < braucht():
		f.append("bandaxt: zu zweit braucht es %d Hiebe" % braucht())
	_faellt()
	if int(main.prog.get("bandaxt", {}).get(main._pname(ich), 0)) != 1:
		f.append("bandaxt: der Baum zählt nicht")
	key = -1
	gefaellt = false
	hiebe = {}
	b.wer = merk[1]
	if merk[0] == null:
		main.prog.erase("bandaxt")
	else:
		main.prog["bandaxt"] = merk[0]
	return f


func posen() -> void:
	main.shot_posen.append(["ba_axt", func():
		var b: Node = fk.bandheld
		await b._szene(3, 15200.0)
		await get_tree().create_timer(0.6).timeout
		set_process(false)
		_bauen()
		hiebe = {main._my_id(): 5}
		schwung = 0.5
		b.anzeige.karte_t = 0.0
		for i in 30:
			schwung = 0.5
			bewegen(0.05, true)
			await get_tree().process_frame])
	main.shot_posen.append(["ba_faellt", func():
		_faellt()
		for i in 40:
			bewegen(0.045, false)
			await get_tree().process_frame])
	main.shot_posen.append(["ba_schleicht", func():
		gefaellt = false
		hoch = 1.0
		for i in 14:
			bewegen(0.05, false)
			await get_tree().process_frame])
