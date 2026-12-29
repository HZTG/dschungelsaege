extends "res://spaetort.gd"
## Runde 219, Zone 21: Karate bei Meister Maus. Er zählt, ruft HA!, und genau dann drückt man. Er ruft aber auch HALLO und HAFERBREI.
## Wer im richtigen Augenblick drückt, zerhaut den ganzen Stapel. Jeder Sieg legt ein Brett dazu und bringt den nächsten Gürtel.
## Danach will der Meister zeigen, wie es richtig geht. Das hätte er lieber gelassen. Zu mehreren reicht einer, der trifft.

const PLATZ := AABB(Vector3(-2.7, 0, -2.4), Vector3(5.6, 3.5, 4.8))
const ZEIT := 1.0             # so lange nach HA! zählt der Schlag noch (Netz eingerechnet)
const GUERTEL := ["Weiß", "Gelb", "Orange", "Grün", "Blau", "Braun", "Schwarz", "Regenbogen"]
const FARBE := ["f4f4f0", "f6d23a", "f2852a", "4faa44", "3f7fd6", "8a5630", "33313a", "e05ab0"]
const FINTE := ["HAAA … LLO!", "HAAA … FERBREI!", "HAAA … SENFUSS!", "HAAA … TSCHI!"]

var maus: Dictionary
var stapel: Array = []
var guertel: Label3D
var stamm: MeshInstance3D
var los := -1.0               # Host
var ha := 0.0                 # Host: wann er ruft
var finte := 0.0              # Host: wann er flunkert, 0 = gar nicht
var ha_da := -1.0             # alle: seit wann HA!
var laeuft := false           # alle


func _init() -> void:
	_spaet("karate", 21, 4.0, "Karate bei Meister Maus", "Lumi: HAAA! Hast du das gehört? Da vorne schreit eine Maus Bretter an.")
	bote_ = ["maus", "br_opa", 1.5, "HAAA! … Entschuldigung, ich dachte, du bist ein Brett. Komm mit, ich zeige dir ein echtes."]
	schritte = 1
	ende_s = 10.5
	reich = 3.6
	fokus = Vector3(0, 0.9, 0)
	danke = "Meister Maus verbeugt sich tief und schiebt dir mit der Pfote etwas zu."


func bretter() -> int:
	return 1 + mini(x("n"), 6)


func bauen_() -> void:
	laeuft = false
	ha_da = -1.0
	fest("d_tor", Vector3(0, 0, 1.75))
	fest("d_bock")
	stamm = teil("d_latte_1", Vector3(0, 0.95, 0))
	stamm.visible = false
	maus = tier("maus", Vector3(1.6, 0, 0.75), 0.45, 1.05, "br_opa", 1.5)
	maus.was = "stolz"
	fest("d_tafel_0", Vector3(-2.05, 0, 0.75), 1.0, 0.35)
	var t := gelenk(Vector3(-2.05, 0, 0.75))
	t.rotation.y = 0.35
	guertel = fk.schild(t, "", Vector3(0, 1.25, -0.1), 32, Color.BLACK, PI)
	guertel.visibility_range_end = DINGE_S
	fk.schild(drin, "HA!", Vector3(0, 2.64, 1.62), 70, Color(0.98, 0.85, 0.4), PI).visibility_range_end = DINGE_S
	saeule(0.5, 0.7)
	_stapeln()


func _stapeln() -> void:
	for m in stapel:
		if is_instance_valid(m):
			m.queue_free()
	stapel = []
	for i in bretter():
		stapel.append(teil("d_latte_0", Vector3(0, 0.52 + 0.085 * i, 0), null, 1.0, 0.03 * (i % 3 - 1)))
	var g := mini(x("n"), GUERTEL.size() - 1)
	guertel.text = tr("EUER GÜRTEL:\n%s\nBretter: %d") % [tr(GUERTEL[g]), bretter()]
	guertel.modulate = Color(FARBE[g]).darkened(0.25 if g != 0 else 0.55)


func target(p: Vector3) -> Array:
	if not laeuft:
		return super(p)
	return [art, 1] if drin and main._flat(p).distance_to(node.position) < 5.5 else []


func prompt(_t: Array) -> String:
	if not laeuft:
		return "[E] Das Brett zerhauen" if bretter() == 1 else "[E] " + tr("%d Bretter zerhauen") % bretter()
	return "[E] HA! JETZT!" if ha_da >= 0.0 else "[E] Zuschlagen, aber erst bei HA!"


func tat(s: int, _i: int) -> void:
	if los < 0.0:
		if uhr < frei_ab:
			return
		los = uhr
		ha = randf_range(2.6, 3.4)
		finte = 0.0
		if x("n") > 0 and randf() < 0.6:
			finte = ha
			ha += randf_range(1.9, 2.8)
		melde("los", [finte > 0.0])
		return
	var t := uhr - los
	if t < 0.6:   # derselbe Druck oder der Freund, der auch starten wollte
		return
	if t < ha:
		_aus("frueh", [s])
	else:
		los = -1.0
		frei_ab = uhr + ende_s
		fertig(s)


func _aus(was: String, d := []) -> void:
	los = -1.0
	frei_ab = uhr + 3.4
	melde(was, d)


func host(_delta: float) -> void:
	if los < 0.0:
		return
	var t := uhr - los
	if finte > 0.0 and t > finte:
		finte = 0.0
		melde("finte", [randi() % FINTE.size()])
	if t > ha and t - _delta <= ha:
		melde("ha")
	if t > ha + ZEIT:
		_aus("spaet")


func extra(was: String, d: Array) -> void:
	match was:
		"los":
			laeuft = true
			ha_da = -1.0
			plauder = 20.0
			maus.was = "zeigt"
			rede(maus, "Hand hoch! Tief atmen! Eins … zwei …", 2.4)
			ton("bongo", Vector3.ZERO, 0.0, 0.8)
		"finte":
			rede(maus, FINTE[int(d[0])], 1.3)
			ton("ausruf", maus.p, 0.0, 1.3)
		"ha":
			ha_da = uhr
			maus.was = "jubel"
			rede(maus, "HAAAAAA!", 1.0)
			ton("ausruf", maus.p, 5.0, 1.6)
			ton("becken", maus.p, -4.0, 1.3)
		"frueh", "spaet":
			laeuft = false
			sperre = 3.2
			maus.was = "lacht"
			ton("hupe" if was == "frueh" else "holzblock", Vector3.ZERO, -3.0, 1.2)
			for m in stapel:
				pop(m, 0.2)
			var satz := tr("%s! Zu früh! Das Brett hatte noch nicht mal Angst!") % main._pname(int(d[0])) if was == "frueh" else "Zu spät! Das Brett ist inzwischen eingeschlafen."
			rede(maus, satz, 3.0)
			spaeter(3.2, func(): maus.was = "stolz")


func ende(n: int, s: int, _i: int) -> void:
	laeuft = false
	ha_da = -1.0
	spieler_sagt(s, "HAAAA!", 0.9)
	ton("klatsch", Vector3.ZERO, 5.0, 0.8)
	for i in stapel.size():
		var b: MeshInstance3D = stapel[i]
		spaeter(0.05 * (stapel.size() - i), func():
			ton("knack", Vector3.ZERO, 4.0, 0.8 + 0.08 * i)
			b.visible = false
			main.chips(wo(Vector3(0, 0.6, 0)), Color(0.9, 0.7, 0.42), 14)
			for sd in [-1.0, 1.0]:
				var h := teil("d_halb", b.position, null, 1.0, 0.0 if sd > 0.0 else PI)
				h.create_tween().tween_property(h, "rotation:z", 2.2, 0.6)
				wurf(h, Vector3(sd * randf_range(1.0, 1.9), 0.06, randf_range(-1.0, 0.7)), randf_range(0.5, 1.3), 0.6)
				wegwerfen(h, 6.0))
	maus.was = "jubel"
	spaeter(1.1, func():
		rede(maus, tr("ZERHAUEN! Ab heute trägst du den Gürtel: %s!") % tr(GUERTEL[mini(n + 1, GUERTEL.size() - 1)]), 2.8)
		jubel_ende(Vector3(0, 2.2, 0)))
	spaeter(4.2, func():
		rede(maus, "Aber jetzt zeigt der MEISTER, wie es geht. Ohne Bretter. Mit BAUM!", 2.6)
		stamm.visible = true
		stamm.position = Vector3(0, 2.6, 0)
		stamm.create_tween().tween_property(stamm, "position:y", 0.92, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT))
	spaeter(7.0, func():
		maus.neig = Vector3(-0.3, 1.0, 0)
		rede(maus, "HAAA!", 0.8)
		ton("holzblock", Vector3.ZERO, 6.0, 0.5)
		pop(stamm, 0.1))
	spaeter(8.0, func():
		maus.neig = Vector3.ZERO
		maus.was = "schaemt"
		rede(maus, ["Das … war … Absicht. Aua. Aua. Aua.", "Der Baum … gibt … auf. Hat jemand Eis? Für … den Baum?", "Genau so … macht man es … NICHT."][n % 3], 2.6)
		ton("quiek", maus.p, 0.0, 1.3))
	spaeter(10.4, func():
		stamm.visible = false
		maus.was = "stolz"
		_stapeln())


func plaudern() -> void:
	rede(maus, ["Ein Brett schlägt nicht zurück. Darum mag ich Bretter.", "Der Weg ist das Ziel. Der Keks danach ist auch das Ziel.", "Ich habe schwarze Gürtel in Karate, Judo und Hose.", "Sei wie Wasser. Nur nicht so nass."][randi() % 4], 3.6)


func probe() -> Array:
	var f := []
	for wie in ["frueh", "spaet", "gut"]:
		frei_ab = 0.0
		tat(1, 0)
		if wie != "frueh":
			uhr += ha + 0.1 + (ZEIT if wie == "spaet" else 0.0)
			ha_da = uhr
			if wie == "spaet":
				host(0.1)
		else:
			uhr += 1.0
		if wie != "spaet":
			tat(1, 1)
		if los >= 0.0 or x("n") != (1 if wie == "gut" else 0):
			f.append("karate: %s falsch" % wie)
	return f


func bilder() -> Array:
	return [["karate", Vector3(-0.9, 0, -6.2), Vector3(0, 1.4, 0), 0.45, func():
		merke("n", 4)
		_stapeln()
		extra("ha", [])
		await get_tree().create_timer(0.3).timeout, 0.1],
		["karate_ende", Vector3(0.9, 0, -6.0), Vector3(0, 1.2, 0), 0.45, func():
		fertig(1)
		await get_tree().create_timer(0.45).timeout, 0.1]]
