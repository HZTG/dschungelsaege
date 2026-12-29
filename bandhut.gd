extends "res://spassort.gd"
## Runde 204: Trinkgeld fürs Mitspielen. Vor der Bühne steht ein umgedrehter Hut auf einer Kiste. Spielt jemand an der Notenbahn, stellen sich
## ein paar Zuhörer dazu, und am Ende vom Lied werfen sie Münzen hinein: mehr, wenn man gut getroffen hat. Der Hut füllt sich über den Tag.
## Der Host rechnet (trinkgeld, aus bandheld.ergebnis), jeder Spieler sieht auf seiner Ergebnis-Tafel, was er bekommen hat.
## Es bleibt immer deutlich weniger als Holzfällen: wert() zählt in Stämmen der Zone, dasselbe Lied und viele Lieder am Tag bringen weniger.
## Daten: main.prog.bandhut [Camp-Tag, Lieder heute]

const G204 := "res://models/wunsch204.glb"
const ORT := Vector3(4.5, 0, 0.1)          # vom Anker der Bühne aus, +X zeigt zur Band
## [Zone, Stämme für ein fehlerfreies Lied], dazwischen gerade Linie. Ein Lied dauert mit Pause gut 69 Sekunden
const LOHN := [[1, 3.0], [2, 5.0], [3, 12.0], [5, 33.0], [8, 50.0], [18, 50.0], [20, 65.0], [25, 120.0]]
## Gemessen mit --simbot (Runde 204): so viele Stämme je Minute bringt Holzfällen in der besten Zone. Ein Lied soll höchstens ein Drittel davon bringen
const HOLZ := {2: 14.2, 3: 45.4, 5: 113.8, 7: 153.2, 9: 219.0, 11: 243.1, 13: 135.4, 15: 255.0, 17: 161.2, 18: 165.6, 19: 170.2, 20: 291.0, 22: 319.4, 24: 425.1, 25: 831.0}
const LIED_MIN := 69.0 / 60.0
const STERN := [0.1, 0.3, 0.55, 0.8, 1.0]  # Anteil bei 1 bis 5 Sternen
const STUFE := [1.0, 1.25, 1.35, 1.45]     # vollere Bahn: vier Sterne dort bringen so viel wie fünf auf der leichten
const GLEICH := [1.0, 0.6, 0.3, 0.1]       # dasselbe Lied am selben Camp-Tag noch einmal
const VOLL_BIS := 5                        # so viele Lieder am Camp-Tag zählen ganz, danach wird es weniger
const MUEDE := 0.8
const TEAM := 0.6                          # jeder weitere Mitspieler bringt der Kasse nur noch so viel dazu
const ZUSAMMEN := 1.05                     # mit dem ganzen Band-Zauber, gemessen an einem allein
const HAUFEN := [1, 5, 12]                 # Lieder am Tag, ab denen der Haufen wächst
const GABE_JEDE := 4                       # jedes vierte gute Lied am Tag wirft jemand eine Kleinigkeit
const GABEN := ["banane", "kokos", "melone", "honig"]
const HOERER := 4

var hut: Node3D
var haufen: Array = []
var da := false                 # meine Zuhörer sind da
var leer_t := 0.0
var takt := 0.0


func _tag() -> int:
	return fk.campleute.tag()


# ---------------------------------------------------------------- Host

static func lohn(zone: int) -> float:
	for i in range(1, LOHN.size()):
		if zone <= LOHN[i][0]:
			return remap(zone, LOHN[i - 1][0], LOHN[i][0], LOHN[i - 1][1], LOHN[i][1])
	return LOHN[-1][1]


## In Stämmen der besten Zone: q = getroffen 0..1, gleich = so oft gab es das Lied heute schon, heute = Lieder heute, mit = Leute an den Bahnen, stufe = wie voll die Bahn war
static func wert(q: float, zone: int, gleich: int, heute: int, mit: int, ganz := true, stufe := 0) -> float:
	var w: float = lohn(zone) * STERN[preload("res://bandnoten.gd").Lauf.sterne_fuer(q) - 1] * STUFE[clampi(stufe, 0, STUFE.size() - 1)]
	w *= GLEICH[mini(gleich, GLEICH.size() - 1)] * pow(MUEDE, maxi(0, heute - VOLL_BIS + 1))
	w *= (1.0 + TEAM * (maxi(1, mit) - 1)) / maxi(1, mit)
	return w * (1.0 if ganz else 0.5)


## Runde 207: Mit dem Band-Zauber (bandzauber.gd, anteil 0..1) bekommt jeder zusammen ein klein wenig mehr als allein, ohne ihn bleibt es bei TEAM
static func zauber_mal(mit: int, anteil: float) -> float:
	return lerpf(1.0, ZUSAMMEN * mit / (1.0 + TEAM * (mit - 1)), anteil) if mit > 1 else 1.0


## Aus bandheld.ergebnis: ein Lied ist gespielt
func trinkgeld(s: int, titel: String, treffer: int, n: int, ganz: bool, mit: int, stufe := 0) -> void:
	if not multiplayer.is_server() or n < 8 or treffer < 0 or treffer > n:
		return
	var q := float(treffer) / n
	var gleich: int = fk.heute_n(s, "hut" + titel)
	var geld: float = fk.preis(wert(q, int(main.unlocked_zone), gleich, fk.heute_n(s, "bandhut"), mit, ganz, stufe)) * main.draussen.insel.runde.tempo()  # ab Runde 2 bringt auch jeder Stamm mehr
	geld *= zauber_mal(mit, fk.bandheld.zauber.anteil()) * (1.0 + fk.bandhaare.mehr(s)) * fk.bandzugabe.mal() * fk.bandgross.mal() * fk.bandzettel.mal(titel, q)
	main.money += geld
	fk.heute_plus(s, "hut" + titel)
	fk.heute_plus(s, "bandhut")
	var st: int = preload("res://bandnoten.gd").Lauf.sterne_fuer(q)
	var gabe := ""
	if st >= 3:
		fk.heute_plus(s, "hutgut")
		if fk.heute_n(s, "hutgut") % GABE_JEDE == 0:
			gabe = GABEN[(fk.heute_n(s, "hutgut") / GABE_JEDE - 1) % GABEN.size()]
			main._give(s, gabe, 1)
	var d: Array = main.prog.get("bandhut", [0, 0])
	main.prog["bandhut"] = [_tag(), (int(d[1]) if int(d[0]) == _tag() else 0) + 1]
	main._send_team(0, "")
	wurf.rpc(st, gabe != "")
	bekommen.rpc_id(s, geld, gabe, gleich)


# ---------------------------------------------------------------- Alle Rechner

@rpc("authority", "call_local", "reliable")
func bekommen(geld: float, gabe: String, gleich: int) -> void:
	if headless:
		return
	var t := tr("Trinkgeld: +%s Geld") % main.fmt(geld)
	if gabe != "":
		t += tr(" und %s") % tr(main.ITEMS[gabe].name)
	if fk.bandheld.anzeige and fk.bandheld.spiele:
		fk.bandheld.anzeige.trinkgeld(t, tr("Dieses Lied kennen sie heute schon. Ein anderes bringt mehr.") if gleich > 0 else (tr("Euer Band-Zauber hat mehr Trinkgeld gebracht.") if fk.bandheld.wer.size() > 1 and fk.bandheld.zauber.n >= fk.bandheld.zauber.VOLL else ""))
	else:
		main.notify_local(t)


## Münzen fliegen von den Zuhörern in den Hut
@rpc("authority", "call_local", "reliable")
func wurf(st: int, extra: bool) -> void:
	if headless or hut == null or main.local_player == null or main.local_player.global_position.distance_to(hut.global_position) > 60.0:
		return
	var von: Array = werfer()
	for k in 2 + st * 2 + (3 if extra else 0):
		var m: MeshInstance3D = _teil("Muenze", self)
		m.visible = false
		var a: Vector3 = von[k % von.size()] + Vector3(0, 1.3, 0)
		var b: Vector3 = hut.global_position + Vector3(randf_range(-0.12, 0.12), 0.75, randf_range(-0.12, 0.12))
		var tw := create_tween()
		tw.tween_interval(0.13 * k)
		tw.tween_callback(func(): m.visible = true)
		tw.tween_method(func(t: float):
			m.global_position = a.lerp(b, t) + Vector3(0, sin(t * PI) * 1.6, 0)
			m.rotation = Vector3(t * 17.0 + k, k, 0), 0.0, 1.0, 0.7)
		tw.tween_callback(func():
			main.play_sfx("coin", b, -8.0, randf_range(0.95, 1.25))
			m.queue_free())
	for f in fk.konzert.leute:
		f.klatsch = 3.0


## Köpfe, von denen die Münzen kommen
func werfer() -> Array:
	var l: Array = fk.wunschabend.koepfe()
	for f in fk.konzert.leute:
		if f.da and l.size() < 6:
			l.append(f.n.global_position)
	return l if not l.is_empty() else [hut.global_position + Vector3(-3, 0, 2), hut.global_position + Vector3(-3, 0, -2)]


func _teil(nm: String, eltern: Node, pos := Vector3.ZERO, ry := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(G204, nm)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.rotation.y = ry
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 70.0
	eltern.add_child(mi)
	return mi


func offen() -> bool:
	return fk.bandheld.offen()


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty() or main.juke == null or main.dorf == null or main.dorf.anker == null:
		return
	if headless and not "--u109check" in OS.get_cmdline_user_args():
		return
	takt -= delta
	if takt > 0.0:
		return
	takt = 0.5
	if hut == null:
		if not offen():
			return
		_bauen()
	var d: Array = main.prog.get("bandhut", [0, 0])
	var n := int(d[1]) if int(d[0]) == _tag() else 0
	for i in haufen.size():
		haufen[i].visible = n >= HAUFEN[i] and (i + 1 == haufen.size() or n < HAUFEN[i + 1])
	_zuhoerer()


func _bauen() -> void:
	hut = _teil("Trinkhut", main.dorf.anker, ORT, PI / 2)
	haufen = [_teil("Haufen1", hut), _teil("Haufen2", hut), _teil("Haufen3", hut)]
	fk.kollision(hut, [[Vector3(0.8, 0.75, 0.62), Vector3(0, 0.37, 0)]])


## Solange jemand mitspielt, stehen ein paar Leute da und wippen mit. Beim Konzert, auf Tour und am Wunsch-Abend sind schon welche da
func _zuhoerer() -> void:
	if headless:
		return
	var ko: Node = fk.konzert
	var soll: bool = not fk.bandheld.wer.is_empty() and ko.phase == "" and fk.karaoke.phase == "" and not fk.bandtour.unterwegs() and not fk.wunschabend.aktiv()
	leer_t = 0.0 if soll else leer_t + 0.5
	if soll and not da and ko.leute.is_empty():
		da = true
		ko.leute_kommen(plaetze().slice(0, HOERER), ko.bogen_xf(), ko.feuer() + Vector3(-30, 0, 0))
	elif da and (leer_t > 5.0 or ko.phase != "" or fk.bandtour.unterwegs()):
		da = false
		if ko.phase == "" and not fk.bandtour.unterwegs():
			ko.leute_gehen()


## Plätze vor der Bühne, auf denen auch dann keiner im Weg steht, wenn alle fünf Bahnen besetzt sind
func plaetze() -> Array:
	var bahn := range(fk.bandheld.SPUR.size()).map(func(k): return fk.bandheld.ort(k).affine_inverse())
	return fk.konzert.plaetze(90).filter(func(p):
		return bahn.all(func(x):
			var o: Vector3 = x * p
			return absf(o.x) > 1.5 or o.z < -6.0 or o.z > 1.6))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := [main.money, main.prog.get("tag_limit"), main.prog.get("bandhut"), main.inv.duplicate(true)]
	main.prog.erase("tag_limit")
	main.prog.erase("bandhut")
	var s: int = main._my_id()
	var preis1: float = fk.preis(1.0) * main.draussen.insel.runde.tempo()
	var spiele := func(titel: String, tr_: int, mit := 1) -> float:
		var vor: float = main.money
		trinkgeld(s, titel, tr_, 100, true, mit)
		return (main.money - vor) / preis1
	var gut: float = spiele.call("A", 100)
	var nochmal: float = spiele.call("A", 100)
	var anderes: float = spiele.call("B", 100)
	var schlecht: float = spiele.call("C", 20)
	if absf(gut - lohn(int(main.unlocked_zone))) > 0.01 or nochmal > gut * 0.65 or absf(anderes - gut) > 0.01 or schlecht > gut * 0.2 or schlecht <= 0.0:
		f.append("bandhut Geld %.2f, noch einmal %.2f, anderes %.2f, schlecht %.2f" % [gut, nochmal, anderes, schlecht])
	var viel := gut + nochmal + anderes + schlecht
	for i in 20:   # ein ganzer Camp-Tag nur Musik, lauter verschiedene Lieder
		viel += spiele.call("L%d" % i, 100)
	if viel > gut * 10.5:
		f.append("bandhut Camp-Tag ohne Deckel: %.1f Stämme" % viel)
	if fk.heute_n(s, "hutgut") != 23 or int(main.prog.bandhut[1]) != 24:
		f.append("bandhut zählt falsch %d %s" % [fk.heute_n(s, "hutgut"), main.prog.bandhut])
	var gaben := 0
	for g in GABEN:
		gaben += int(main.inv.get(s, {}).get(g, 0)) - int(alt[3].get(s, {}).get(g, 0))
	if gaben != 23 / GABE_JEDE:
		f.append("bandhut %d Kleinigkeiten" % gaben)
	if wert(1.0, 9, 0, 0, 5) * 5.0 > wert(1.0, 9, 0, 0, 1) * 3.5 or wert(1.0, 9, 0, 0, 5) >= wert(1.0, 9, 0, 0, 1):
		f.append("bandhut zu fünft zu viel")
	if wert(0.85, 9, 0, 0, 1, true, 1) < wert(1.0, 9, 0, 0, 1) * 0.99 or STUFE.size() != preload("res://bandnoten.gd").STUFEN:
		f.append("bandhut schwerer bringt weniger")
	for z in HOLZ:
		var teil: float = wert(1.0, z, 0, 0, 1) / LIED_MIN / HOLZ[z]
		if teil > 0.34 or teil < 0.08:
			f.append("bandhut Zone %d bringt %.2f vom Holzfällen" % [z, teil])
	main.money = alt[0]
	main.inv = alt[3]
	for a in [["tag_limit", alt[1]], ["bandhut", alt[2]]]:
		if a[1] == null:
			main.prog.erase(a[0])
		else:
			main.prog[a[0]] = a[1]
	if fk.bandheld and plaetze().size() < 6:
		f.append("bandhut nur %d Plätze für Zuhörer" % plaetze().size())
	return f


func posen() -> void:
	main.shot_posen.append(["bandhut", func():
		main.day_time = 0.45
		main.prog["bandhut"] = [_tag(), 6]
		var ko: Node = fk.konzert
		fk.bandheld._spiel_lied(2)
		ko.leute_kommen(plaetze().slice(0, HOERER), ko.bogen_xf(), ko.feuer() + Vector3(-30, 0, 0))
		for l in ko.leute:
			l.n.position = l.ziel
			l.warte = 0.0
		ko._kamera(ko.feuer() + Vector3(-0.6, 2.3, -3.4), hut.global_position + Vector3(0, 0.7, 0))
		await get_tree().create_timer(2.0).timeout
		wurf(5, true)
		await get_tree().create_timer(0.9).timeout])
	main.shot_posen.append(["bandhut_nah", func():
		fk.konzert._kamera(hut.global_position + Vector3(-1.9, 1.7, 1.5), hut.global_position + Vector3(0, 0.8, 0))
		wurf(5, true)
		await get_tree().create_timer(0.9).timeout])
