extends "res://spaet_ding.gd"
## Runde 196 Punkt 176, Zone 11: Kullers Turm. Um einen zwölf Meter hohen Baumstumpf winden sich Rinnen. Oben wohnt der Spaß, unten Gürteltier Kuller.
## [E] bei Kuller: er steigt in den Korb, fährt hoch, ruft "Achtung, ich komme!" und rollt als Kugel hinunter.
## Am Pult stellt man zwei Weichen, auch noch während er rollt: außen herum oder über die Klangstufen, zur Glocke oder in die Blüte.
## Vier Wege, vier Überraschungen. Die Tafel merkt sich, was ihr schon gesehen habt. Bei allen vieren gibt es einmal eine Belohnung, Kuller
## bekommt seinen goldenen Helm, und jeder darf selbst hinunterrutschen.
## Der Host rechnet immer mit (lauf), Modelle und Bewegung gibt es nur in der Nähe. prog.spaet.kuller = [gesehene Wege 0..3]
## (Die kleine Murmelbahn in Zone 4 ist etwas anderes, dort wirft man eine Murmel ein.) Modelle: art/dorf199.py

const WEG := preload("res://kugelweg.gd")
const D199 := "res://models/dorf199.glb"
const KORB_R := 5.15
const OBEN := 12.0
const HAUS_W := 15.0           # hier steht Kuller, wenn er wartet
const PULT := [-16.0, 7.7]
const GLOCKE := Vector3(-4.0, 2.95, -2.65)
const KELCH := [36.0, 4.25]
const ZU_KORB := 2.4           # Sekunden: laufen, einsteigen, hochfahren, springen
const HOCH_AB := 3.0
const HOCH_S := 7.0
const SPRUNG_S := 0.9
const LOS := HOCH_AB + HOCH_S + SPRUNG_S
const TEMPO := {"S": 5.2, "A0": 3.6, "A1": 9.0, "B": 5.6}
const ENDE_S := 7.0
const HEIM_S := 3.0
const LOHN := 25.0
const NAMEN := ["Klangstufen und Glocke", "Klangstufen und Blüte", "Außen herum und Glocke", "Außen herum und Blüte"]
const RUFE := ["Ding! Dong! Alle Vögel sind jetzt wach!", "Hui! Ich habe eine Blume auf dem Kopf!", "Karussell! Mir ist ganz schwindelig!", "Ich war im Himmel! Dann war ich im Baum!"]
const WARTEN := ["Hallo! Ich bin Kuller. Ich rolle für mein Leben gern.", "Stell die Hebel anders, dann passiert unten etwas anderes!", "Man darf die Weichen auch stellen, wenn ich schon rolle.", "Mama sagt, ich soll lieber laufen. Laufen ist langweilig."]
const TOENE := [0.75, 0.84, 0.94, 1.0, 1.12]

var t := -1.0                  # -1 = er wartet
var hebel := [0, 0]
var wahl := [-1, -1]           # welchen Weg er wirklich nahm
var laeng := {}                # Teilstück -> [Summen der Längen]
var teile := {}
var gemerkt := -1              # letzte Klangstufe, die geklungen hat
var ende_da := false
var wort := 0
var plaudert := 6.0   # Sekunden bis zum nächsten Satz
var besetzt := 0.0             # Sekunden, bis die Bahn frei ist, weil ein Spieler selbst rutscht
var probe := false             # Kontrollbild: Zeit steht


func gesehen() -> Array:
	return main.prog.get("spaet", {}).get("kuller", [])


func alles() -> bool:
	return gesehen().size() >= 4


# ---------------------------------------------------------------- Weg und Zeit

func _bahn(k: String) -> Array:
	return {"S": WEG.S0, "A0": WEG.A0, "A1": WEG.A1, "B0": WEG.B0, "B1": WEG.B1}[k]


func _summen(k: String) -> PackedFloat32Array:
	if not laeng.has(k):
		var l := PackedFloat32Array([0.0])
		var b := _bahn(k)
		for i in range(1, b.size()):
			l.append(l[i - 1] + (b[i] as Vector3).distance_to(b[i - 1]))
		laeng[k] = l
	return laeng[k]


func dauer(k: String) -> float:
	return _summen(k)[-1] / float(TEMPO["B" if k[0] == "B" else k])


## Punkt bei u 0..1 auf einem Teilstück
func _auf(k: String, u: float) -> Vector3:
	var l := _summen(k)
	var b := _bahn(k)
	var m := clampf(u, 0.0, 1.0) * l[-1]
	var i := clampi(l.bsearch(m), 1, l.size() - 1)
	return (b[i - 1] as Vector3).lerp(b[i], inverse_lerp(l[i - 1], l[i], m))


func ende_ab(a: int, b: int) -> float:
	return LOS + dauer("S") + dauer("A%d" % a) + dauer("B%d" % b)


## Wo rollt er zur Sekunde s nach dem Start oben? [Punkt, Teilstück, 0..1]
func rollt(s: float, a: int, b: int) -> Array:
	for k in ["S", "A%d" % a, "B%d" % b]:
		var d := dauer(k)
		if s < d:
			return [_auf(k, s / d), k, s / d]
		s -= d
	return [_auf("B%d" % b, 1.0), "B%d" % b, 1.0]


# ---------------------------------------------------------------- Ablauf auf allen Rechnern

func lauf(delta: float) -> void:
	besetzt = maxf(0.0, besetzt - delta)
	if t < 0.0 or probe:
		return
	t += delta
	var s := t - LOS
	if s >= dauer("S") and wahl[0] < 0:
		wahl[0] = hebel[0]
	if wahl[0] >= 0 and s >= dauer("S") + dauer("A%d" % wahl[0]) and wahl[1] < 0:
		wahl[1] = hebel[1]
	if wahl[1] < 0:
		return
	var ab := ende_ab(wahl[0], wahl[1])
	if t >= ab and not ende_da:
		ende_da = true
		if multiplayer.is_server():
			_geschafft(wahl[0] * 2 + wahl[1])
		_ende_los()
	if t >= ab + ENDE_S + HEIM_S:
		t = -1.0
		wahl = [-1, -1]
		ende_da = false


func _geschafft(nr: int) -> void:
	var l: Array = gesehen().map(func(x): return int(x))
	if nr in l:
		return
	l.append(nr)
	daten()["kuller"] = l
	if l.size() == 4:
		var m: float = main.funktionen.preis(LOHN)
		main.money += m
		main._send_team(0, "Ihr kennt alle vier Wege von Kullers Turm! +%s Geld. Jetzt dürft ihr selbst hinunterrutschen." % main.fmt(m))
	else:
		main._send_team(0, "Kullers Turm, Weg %d von 4: %s" % [l.size(), NAMEN[nr]])
	main.sync_prog.rpc(main.prog)
	sp.fx.rpc(z, "tafel", [])


func bitte(s: int, was: String, i: int) -> void:
	match was:
		"hebel":
			if i in [0, 1] and wahl[i] < 0 and bei(s, welt(P(PULT[0], PULT[1], 0.5)), 5.0):
				sp.fx.rpc(z, "hebel", [i, 1 - int(hebel[i])])
		"los":
			if t < 0.0 and besetzt <= 0.0 and bei(s, welt(P(HAUS_W, PULT[1])), 5.5):
				sp.fx.rpc(z, "los", [])
		"selbst":  # immer nur einer auf der Bahn, sonst fahren sie ineinander
			if t < 0.0 and besetzt <= 0.0 and alles() and bei(s, welt(P(0, KORB_R)), 5.0):
				sp.fx.rpc(z, "selbst", [s, hebel[0], hebel[1]])


func fx(was: String, d: Array) -> void:
	match was:
		"hebel":
			hebel[int(d[0])] = int(d[1])
			ton("klack", welt(P(PULT[0], PULT[1], 1.0)), 0.0, 1.0 + 0.2 * int(d[1]))
		"los":
			t = 0.0
			wahl = [-1, -1]
			gemerkt = -1
			ende_da = false
			_sagt("Achtung! Ich komme! Gleich!", 3.0)
			ton("quiek", welt(P(HAUS_W, PULT[1])), -4.0, 1.3)
		"selbst":
			selbst_weg = [int(d[1]), int(d[2])]
			besetzt = _selbst_zeit() + 0.5
			if int(d[0]) == main._my_id():
				sp.losfahren(z, _selbst_zeit())
		"tafel":
			_tafel()
			if alles() and node and not headless:
				main.confetti_at(welt(P(PULT[0], PULT[1], 2.5)))
				ton("fanfare", mitte())


func stand() -> Array:
	return [t, hebel[0], hebel[1], wahl[0], wahl[1], besetzt]


func setze(d: Array) -> void:
	hebel = [int(d[1]), int(d[2])]
	besetzt = float(d[5])
	if absf(t - float(d[0])) > 0.6:
		t = float(d[0])
		wahl = [int(d[3]), int(d[4])]
		ende_da = wahl[1] >= 0 and t >= ende_ab(wahl[0], wahl[1])


# ---------------------------------------------------------------- Bauen

func _t(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	var mi := teil_aus(D199, mesh, pos, ry, eltern)
	mi.material_override = null  # dieses Modell hat eigene Farben, keine an den Ecken
	return mi


func bauen() -> void:
	teile = {"platten": [], "hebel": [], "felder": [], "blatt": [], "voegel": []}
	for n in ["KbStamm", "KbBahnOben", "KbBahnAussen", "KbStufen", "KbBahnGlocke", "KbBahnKelch", "KbAusleger", "KbKrone"]:
		_t(n).visibility_range_end = 400.0
	for k in 5:
		teile.platten.append(_t("KbPlatte%d" % k, P(644 + k * 48, 3.35, 7.25 - 0.7 * k), -deg_to_rad(644 + k * 48 + 90)))
	_t("KbGlockenBock", Vector3(GLOCKE.x, 0, GLOCKE.z))
	teile["glocke"] = _t("KbGlocke", GLOCKE)
	_t("KbKelchStiel", P(KELCH[0], KELCH[1]))
	teile["kelch"] = _t("KbKelch", P(KELCH[0], KELCH[1], 1.0))
	for k in 6:
		var h := Node3D.new()
		h.rotation.y = k * TAU / 6.0
		teile.kelch.add_child(h)
		teile.blatt.append(_t("KbBluetenblatt", Vector3(0, 0.16, 0), 0.0, h))
	teile["klappe"] = _t("KbKlappe", P(HAUS_W, 2.42, 1.0), -deg_to_rad(HAUS_W))
	teile["fahne"] = _t("KbFahne", P(HAUS_W + 8.0, 6.6, -3.4))
	teile["korb"] = _t("KbKorb", P(0, KORB_R, 0.02))
	teile["seil"] = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.025
	c.bottom_radius = 0.025
	c.height = 1.0
	c.radial_segments = 5
	c.rings = 1
	teile.seil.mesh = c
	teile.seil.material_override = main.funktionen.mat(Color(0.78, 0.66, 0.42))
	node.add_child(teile.seil)
	# Pult mit Hebeln und Tafel, die Vorderseite schaut vom Turm weg
	var p := Node3D.new()
	p.position = P(PULT[0], PULT[1])
	p.rotation.y = -deg_to_rad(PULT[0])
	node.add_child(p)
	_t("KbPult", Vector3.ZERO, 0.0, p)
	_t("KbTafel", Vector3(0, 0, 0.12), 0.0, p)
	for x in [0.85, -0.85]:
		teile.hebel.append(_t("KbHebel", Vector3(x, 1.07, 0), 0.0, p))
	teile["pult"] = p
	if not headless:
		for i in 2:
			var l: Label3D = main.funktionen.schild(p, ["OBEN", "UNTEN"][i], Vector3([0.85, -0.85][i], 0.72, -0.1), 34, Color(0.98, 0.9, 0.65))
			l.visibility_range_end = 30.0
	# Kuller selbst: aufrecht und als Kugel
	var k := Node3D.new()
	node.add_child(k)
	teile["kuller"] = k
	teile["rumpf"] = _t("KullerRumpf", Vector3.ZERO, 0.0, k)
	teile["kopf"] = _t("KullerKopf", Vector3(0, 0.72, 0), 0.0, k)
	teile["arme"] = [_t("KullerArmL", Vector3(0.3, 0.62, 0), 0.0, k), _t("KullerArmR", Vector3(-0.3, 0.62, 0), 0.0, k)]
	teile["helm"] = _t("KullerHelm", Vector3.ZERO, 0.0, teile.kopf)
	teile["kugel"] = _t("KullerBall")
	for i in 3:
		var v := Node3D.new()
		node.add_child(v)
		for n in ["Papagei", "PWingL", "PWingR"]:
			teil_aus("res://models/papagei.glb", n, main.glb_pos("res://models/papagei.glb", n), 0.0, v)
		v.visible = false
		teile.voegel.append(v)
	for e in [teile.kuller, teile.kugel]:
		(e as Node3D).scale = Vector3.ONE * 1.12
	teile["staub"] = staub(Vector3.ZERO, Color(0.95, 0.75, 0.95), 22, 1.6, Vector3(0, 3.0, 0), 0.4, 0.11, 2.5)
	teile.staub.emitting = false
	rohr(2.7, 1.2, Vector3.ZERO)
	rohr(2.15, 11.8, Vector3.ZERO)
	for e in [[650, 5.4], [686, 6.4], [722, 6.5], [755, 6.1], [785, 4.9]]:
		rohr(0.18, 4.5, P(e[0], e[1]))
	for x in [-0.95, 0.95]:
		rohr(0.16, 2.8, Vector3(GLOCKE.x + x, 0, GLOCKE.z))
	rohr(0.45, 1.3, P(KELCH[0], KELCH[1]))
	kiste(Vector3(2.7, 2.6, 0.5), Vector3(0, 1.3, 0.05), p)
	licht(P(0, 5.0, 8.0), Color(1.0, 0.82, 0.5), 12.0, 1.8)
	licht(P(PULT[0], PULT[1] + 1.2, 2.8), Color(1.0, 0.8, 0.5), 7.0, 1.4)


func zeigen() -> void:
	_tafel()
	nah(0.0)


func _tafel() -> void:
	if node == null:
		return
	for f in teile.felder:
		f.queue_free()
	teile.felder = []
	for i in 4:
		teile.felder.append(_t("KbFeldGold" if gesehen().any(func(x): return int(x) == i) else "KbFeld", Vector3(0.84 - 0.56 * i, 2.15, 0.03), 0.0, teile.pult))
	teile.helm.visible = alles()


# ---------------------------------------------------------------- Bewegung in der Nähe

func nah(delta: float) -> void:
	var k: Node3D = teile.kuller
	var b: Node3D = teile.kugel
	for i in 2:
		var h: Node3D = teile.hebel[i]
		h.rotation.z = lerpf(h.rotation.z, 0.5 if hebel[i] == 1 else -0.5, minf(1.0, delta * 9.0) if delta > 0.0 else 1.0)
	var zeit := uhr
	var korb := 0.02
	var blueten := 0.55 + 0.05 * sin(zeit * 1.6)   # 0 zu, 1 ganz offen
	var schwung := sin(zeit * 1.1) * 0.03
	var klappe := 0.0
	var fahne := -3.4
	k.visible = true
	b.visible = false
	k.rotation = Vector3(0, -deg_to_rad(HAUS_W), 0)
	teile.kopf.rotation = Vector3(0, sin(zeit * 0.9) * 0.4, 0)
	var arm := 0.2 + 0.15 * sin(zeit * 2.0)
	var heim := P(HAUS_W, PULT[1])
	if t < 0.0:
		for p in main.players_node.get_children():  # wer selbst hochfährt, steht bei allen im Korb
			var o: Vector3 = node.to_local(p.global_position)
			if o.y > 0.3 and o.y < OBEN and Vector2(o.x, o.z).distance_to(Vector2(P(0, KORB_R).x, P(0, KORB_R).z)) < 0.7:
				korb = maxf(0.02, o.y - 0.13)
		k.position = heim + Vector3(0, absf(sin(zeit * 2.6)) * 0.05, 0)
		if main.local_player and main.local_player.global_position.distance_to(welt(heim)) < 9.0:
			arm = 2.4 + 0.4 * sin(zeit * 9.0)   # er winkt mit beiden Armen
			plaudert -= delta
			if plaudert <= 0.0:
				plaudert = 14.0
				_sagt(WARTEN[wort % WARTEN.size()], 4.5)
				wort += 1
	elif t < ZU_KORB:
		_geht(k, heim, P(3.0, KORB_R + 0.75), t / ZU_KORB)
	elif t < HOCH_AB:
		var u := (t - ZU_KORB) / (HOCH_AB - ZU_KORB)
		k.position = P(3.0, KORB_R + 0.75).lerp(P(0, KORB_R, 0.15), u) + Vector3(0, sin(u * PI) * 0.8, 0)
	elif t < HOCH_AB + HOCH_S:
		korb = lerpf(0.02, OBEN, smoothstep(0.0, 1.0, (t - HOCH_AB) / HOCH_S))
		k.position = P(0, KORB_R, korb + 0.13)
		arm = 2.2 + 0.5 * sin(zeit * 6.0)
	elif t < LOS:
		var u := (t - HOCH_AB - HOCH_S) / SPRUNG_S
		korb = OBEN
		b.position = P(0, KORB_R, OBEN + 0.5).lerp(WEG.S0[0], u) + Vector3(0, sin(u * PI) * 1.1, 0)
		b.rotation = Vector3(-u * TAU, 0, 0)
		_kugel(true)
	elif not ende_da:
		var a: int = wahl[0] if wahl[0] >= 0 else hebel[0]
		var c: int = wahl[1] if wahl[1] >= 0 else hebel[1]
		korb = OBEN * (1.0 - clampf((t - LOS) / 5.0, 0.0, 1.0))
		var r := rollt(t - LOS, a, c)
		var vor: Vector3 = rollt(t - LOS + 0.06, a, c)[0] - r[0]
		var wackel := absf(sin(t * 23.0)) * 0.03
		b.position = r[0] + Vector3(0, wackel, 0)
		if vor.length() > 0.001:
			b.basis = Basis.looking_at(Vector3(vor.x, 0.0001, vor.z)) * Basis(Vector3.RIGHT, -(t - LOS) * 15.0)
			b.scale = Vector3.ONE * 1.12
		_kugel(true)
		if r[1] == "A0":
			var stufe := int(r[2] * 5.0 - 0.75)
			if stufe > gemerkt and stufe < 5 and r[2] * 5.0 > 0.75:
				gemerkt = stufe
				ton("marimba", welt(r[0]), 6.0, TOENE[stufe])
		for i in 5:
			var pl: Node3D = teile.platten[i]
			var y := 7.25 - 0.7 * i
			pl.position.y = y - 0.12 if r[1] == "A0" and i == gemerkt and fmod(r[2] * 5.0 + 0.25, 1.0) < 0.35 else lerpf(pl.position.y, y, 0.2)
	else:
		var s := t - ende_ab(wahl[0], wahl[1])
		var e := _ende(s, wahl[0] * 2 + wahl[1], k, b)
		blueten = e.get("blueten", blueten)
		schwung = e.get("schwung", schwung)
		klappe = e.get("klappe", 0.0)
		fahne = e.get("fahne", fahne)
	teile.korb.position.y = korb
	teile.korb.rotation.y = sin(zeit * 0.7) * 0.2 if korb > 0.3 else 0.0
	var oben_ := 14.35
	teile.seil.position = P(0, KORB_R, (oben_ + korb + 1.7) * 0.5)
	teile.seil.scale.y = maxf(0.05, oben_ - korb - 1.7)
	teile.glocke.rotation.x = schwung
	teile.klappe.rotation.y = -deg_to_rad(HAUS_W) + klappe * 1.9
	teile.fahne.position.y = lerpf(teile.fahne.position.y, fahne, minf(1.0, delta * 5.0))
	for h in teile.blatt:
		h.rotation.x = lerpf(1.25, -0.35, blueten)
	for i in 2:
		teile.arme[i].rotation = Vector3(arm, 0, 0.25 if i == 0 else -0.25)


func _kugel(ja: bool) -> void:
	teile.kuller.visible = not ja
	teile.kugel.visible = ja


func _geht(k: Node3D, von: Vector3, nach: Vector3, u: float) -> void:
	k.position = von.lerp(nach, clampf(u, 0.0, 1.0)) + Vector3(0, absf(sin(t * 10.0)) * 0.09, 0)
	var r := nach - von
	k.rotation = Vector3(0, atan2(-r.x, -r.z), sin(t * 10.0) * 0.1)


## Die vier Überraschungen. s Sekunden nach der Ankunft unten
func _ende(s: float, nr: int, k: Node3D, b: Node3D) -> Dictionary:
	var aus := {}
	var heim := P(HAUS_W, PULT[1])
	var glocke_unten := Vector3(GLOCKE.x, 0, GLOCKE.z)
	var bluete := P(KELCH[0], KELCH[1], 1.15)
	var boden := P(24.0, 7.2)
	match nr:
		0:  # Glocke schlägt, er plumpst herunter, Vögel kreisen um die Krone
			aus["schwung"] = sin(s * 6.0) * 0.55 * exp(-s * 0.35)
			var u := clampf(s / 0.7, 0.0, 1.0)
			b.position = (WEG.B0[-1] as Vector3).lerp(glocke_unten + Vector3(0.1, 0.35, -1.6), u) + Vector3(0, sin(u * PI) * 0.7, 0)
			b.rotation = Vector3(-s * 5.0 * (1.0 - u), 0, 0)
			_kugel(s < 1.4)
			k.position = glocke_unten + Vector3(0.1, 0, -1.6)
			teile.kopf.rotation.z = sin(s * 9.0) * 0.25
			for i in 3:
				var v: Node3D = teile.voegel[i]
				var w := s * 1.5 + i * TAU / 3.0
				v.visible = s < ENDE_S - 0.3
				v.position = Vector3(cos(w) * (4.5 + i * 0.7), 11.0 + i * 0.8 + sin(s * 3.0 + i) * 0.4 + s * 0.35, sin(w) * (4.5 + i * 0.7))
				v.rotation.y = -w + PI
				v.scale = Vector3.ONE * 2.2
				v.get_child(1).rotation.z = sin(s * 16.0 + i) * 0.9
				v.get_child(2).rotation.z = -sin(s * 16.0 + i) * 0.9
		1:  # die Blüte klappt zu, wackelt und spuckt ihn mit Blume auf dem Kopf aus
			aus["blueten"] = 0.0 if s > 0.3 and s < 2.4 else 1.0
			teile.kelch.rotation.z = sin(s * 18.0) * 0.12 if s > 0.5 and s < 2.4 else 0.0
			b.position = bluete
			var u := clampf((s - 2.4) / 2.2, 0.0, 1.0)
			_kugel(s < 2.4)
			k.position = bluete.lerp(boden, u) + Vector3(0, sin(u * PI) * 3.4, 0)
			k.rotation.y += u * TAU * 2.0
		2:  # er hält sich an der Glocke fest, sie schlägt über und über
			var dreh := s * 5.5 if s < 3.4 else 0.0
			aus["schwung"] = dreh if s < 3.4 else sin(s * 6.0) * 0.4 * exp(-(s - 3.4))
			b.position = GLOCKE + Vector3(0, -cos(dreh), -sin(dreh)) * 1.35
			b.rotation.x = -s * 9.0
			_kugel(s < 3.4)
			var w := (s - 3.4) * 3.2
			k.position = glocke_unten + Vector3(cos(w) * 0.5, 0, -2.0 + sin(w) * 0.5)
			k.rotation = Vector3(0, -w * 1.6, sin(s * 7.0) * 0.2)
		3:  # hoch in die Luft, oben in den Baum hinein und unten durch die Klappe wieder heraus
			var u := clampf((s - 0.5) / 2.6, 0.0, 1.0)
			aus["blueten"] = 0.1 if s < 0.5 else 1.0
			b.position = bluete.lerp(Vector3(0, 11.9, 0), smoothstep(0.0, 1.0, u)) + Vector3(0, sin(u * PI) * 6.5, 0)
			b.rotation.x = -s * 8.0
			_kugel(true)
			var raus := clampf((s - 4.0) / 0.7, 0.0, 1.0)
			b.visible = s < 3.1
			k.visible = raus > 0.0
			aus["klappe"] = smoothstep(3.7, 4.1, s) * (1.0 - smoothstep(5.8, 6.4, s))
			aus["fahne"] = 0.0 if s > 4.0 and s < 6.6 else -3.4
			k.position = P(HAUS_W, 2.3, 0.9).lerp(P(HAUS_W, 5.6), raus) + Vector3(0, sin(raus * PI) * 0.8, 0)
	if s > ENDE_S:
		_kugel(false)
		_geht(k, [glocke_unten + Vector3(0.1, 0, -1.6), boden, glocke_unten + Vector3(0, 0, -2.0), P(HAUS_W, 5.6)][nr], heim, (s - ENDE_S) / HEIM_S)
	return aus


func _ende_los() -> void:
	if headless or node == null:
		return
	var nr: int = wahl[0] * 2 + wahl[1]
	if wahl[1] == 0:
		for i in (1 if nr == 0 else 4):
			get_tree().create_timer(0.05 + i * 0.85).timeout.connect(func(): ton("glocke", welt(GLOCKE), 5.0, 1.15))
	else:
		ton("plumps", welt(P(KELCH[0], KELCH[1], 1.0)), 2.0, 1.3)
		get_tree().create_timer(0.5 if nr == 3 else 2.4).timeout.connect(func():
			ton("boing", welt(P(KELCH[0], KELCH[1], 1.0)), 3.0, 0.8)
			if node:
				teile.staub.position = P(KELCH[0], KELCH[1], 1.4)
				teile.staub.one_shot = true
				teile.staub.restart())
	get_tree().create_timer(5.0).timeout.connect(func(): _sagt(RUFE[nr], 4.0))


func _sagt(text: String, s: float) -> void:
	if headless or node == null or main.local_player == null or main.local_player.global_position.distance_to(mitte()) > 30.0:
		return
	main.funktionen.gerede.sagt(teile.kuller, text, s, 1.75)


# ---------------------------------------------------------------- [E]

func target() -> Array:
	for i in 2:
		if node and schaut((teile.hebel[i] as Node3D).global_position + Vector3(0, 0.3, 0), 3.2, 0.9):
			return ["hebel", i]
	if t < 0.0 and schaut(welt(P(HAUS_W, PULT[1], 0.6)), 3.8, 0.8):
		return ["los", 0]
	if alles() and schaut(welt(P(0, KORB_R, 0.5)), 3.4, 0.8):
		return ["selbst", 0]
	return []


func prompt(k: Array) -> String:
	match k[0]:
		"hebel":
			if wahl[k[1]] >= 0:
				return "Zu spät, er ist schon vorbei!"
			return ["[E] Oben: jetzt über die Klangstufen", "[E] Oben: jetzt außen herum"][hebel[0]] if k[1] == 0 else ["[E] Unten: jetzt zur Glocke", "[E] Unten: jetzt in die Blüte"][hebel[1]]
		"los":
			return "[E] Kuller hochschicken" if besetzt <= 0.0 else "Gerade rutscht jemand. Kuller wartet, bis die Bahn frei ist."
	if t >= 0.0:
		return "Kuller rollt gerade. Gleich bist du dran!"
	if besetzt > 0.0:
		return "Gerade rutscht jemand. Gleich bist du dran!"
	return "[E] Selbst hinunterrutschen"


func use(k: Array) -> void:
	if k[0] in ["selbst", "los"] and (besetzt > 0.0 or t >= 0.0):
		return
	if k[0] == "los":
		wort += 1
	sp.req.rpc_id(1, z, k[0], k[1])


## Selbst rutschen: im Korb hoch, denselben Weg hinunter, wie die Hebel beim Einsteigen stehen
var selbst_weg := [0, 0]
const SELBST_HOCH := 5.0


func fahrt(u: float) -> Vector3:
	var s := u * _selbst_zeit()
	var hoch := P(0, KORB_R, OBEN - 0.2)
	if s < SELBST_HOCH:
		return welt(P(0, KORB_R, 0.1).lerp(hoch, smoothstep(0.0, 1.0, s / SELBST_HOCH)))
	s -= SELBST_HOCH
	if s < 0.8:
		return welt(hoch.lerp(WEG.S0[0], s / 0.8) + Vector3(0, sin(s / 0.8 * PI) * 0.9, 0))
	s -= 0.8
	var ges := _selbst_zeit() - SELBST_HOCH - 1.7
	if s < ges:
		return welt(rollt(s, selbst_weg[0], selbst_weg[1])[0] + Vector3(0, -0.25, 0))
	var raus := P(292.0, 7.4) if selbst_weg[1] == 0 else P(30.0, 7.6)
	var v := clampf((s - ges) / 0.9, 0.0, 1.0)
	return welt((_auf("B%d" % selbst_weg[1], 1.0)).lerp(raus, v) + Vector3(0, sin(v * PI) * 1.2, 0))


func _selbst_zeit() -> float:
	return SELBST_HOCH + 0.8 + dauer("S") + dauer("A%d" % selbst_weg[0]) + dauer("B%d" % selbst_weg[1]) + 0.9


func fahrt_ende() -> void:
	ton("glocke" if selbst_weg[1] == 0 else "boing", main.local_player.global_position, 2.0)
	main.confetti_at(main.local_player.global_position + Vector3(0, 1.5, 0))


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var alt := [gesehen().duplicate(), main.money]
	daten()["kuller"] = []
	for nr in 4:
		hebel = [nr / 2, 0]
		fx("los", [])
		var geld: float = main.money
		for i in 900:
			lauf(0.1)
			if node:
				nah(0.1)
			if wahl[0] >= 0 and wahl[1] < 0:
				hebel[1] = nr % 2   # unten erst umgestellt, als er schon rollte
			if t < 0.0:
				break
		if t >= 0.0 or not nr in gesehen():
			f.append("kuller Weg %d endet nicht %s" % [nr, str(gesehen())])
		if (main.money > geld) != (nr == 3):
			f.append("kuller Lohn bei Weg %d" % nr)
	fx("los", [])
	var g2: float = main.money
	for i in 900:
		lauf(0.1)
	if main.money != g2:
		f.append("kuller zahlt zweimal")
	bitte(1, "los", 0)
	if t >= 0.0 and not bei(1, welt(P(HAUS_W, PULT[1])), 5.5):
		f.append("kuller rollt von selbst")
	t = -1.0
	besetzt = 0.0
	fx("selbst", [-1, 1, 0])   # ein Gast rutscht: Kuller wartet, bis die Bahn frei ist
	if prompt(["los", 0]).begins_with("[E]") or prompt(["selbst", 0]).begins_with("[E]") or absf(besetzt - _selbst_zeit()) > 1.0:
		f.append("kuller Bahn gilt als frei")
	for i in 900:
		lauf(0.1)
	if besetzt > 0.0 or not prompt(["los", 0]).begins_with("[E]"):
		f.append("kuller Bahn bleibt besetzt")
	for a in 2:
		selbst_weg = [a, a]
		var vor := fahrt(0.0)
		for i in range(1, 201):
			var p := fahrt(i / 200.0)
			if p.distance_to(vor) > 3.0:
				f.append("kuller Rutsche springt bei %d" % i)
				break
			vor = p
		if absf(vor.y - mitte().y) > 0.1:
			f.append("kuller Rutsche endet in der Luft")
	daten()["kuller"] = alt[0]
	main.money = alt[1]
	hebel = [0, 0]
	wahl = [-1, -1]
	return f


func bilder() -> Array:
	var bei_t := func(s: float, a: int, c: int, voll: Array):
		probe = true
		daten()["kuller"] = voll
		hebel = [a, c]
		wahl = [a, c]
		ende_da = s > 100.0
		t = ende_ab(a, c) + s - 100.0 if ende_da else s
		_tafel()
		if ende_da and a == 1 and c == 1:
			teile.fahne.position.y = 0.0
	return [
		["", 0.42, P(-24, 17.0, 0.6), Vector3(0, 6.5, 0), 0.25, bei_t.bind(LOS + 4.0, 0, 0, [0])],
		["_pult", 0.42, P(-6, 12.4, 0.4), P(-2, 6.0, 1.6), 0.0, bei_t.bind(-1.0, 0, 1, [0, 2])],
		["_stufen", 0.42, P(-60, 11.0, 3.0), Vector3(0, 6.0, 0), 0.05, bei_t.bind(LOS + 9.3, 0, 0, [0])],
		["_bluete", 0.42, P(40, 11.5, 1.4), P(30, 3.0, 2.0), 0.0, bei_t.bind(103.4, 0, 1, [0, 1])],
		["_fahne", 0.42, P(12, 13.0, 0.5), P(14, 2.0, 3.0), 0.1, bei_t.bind(105.2, 1, 1, [0, 1, 2, 3])],
		["_n", 0.0, P(-20, 16.0, 0.6), Vector3(0, 6.0, 0), 0.2, bei_t.bind(LOS + 2.5, 1, 0, [0])],
	]
