extends Node
## Runde 216: zwölf verrückte Äxte. Sie sind nie stärker als die beste andere Axt, die man hat, und nie schwächer (Host, _tick): der Fortschritt bleibt, wie er ist.
## Jede sieht anders aus (gebaut in bild_von, ohne Datei), klingt bei jedem Schlag anders und macht etwas Lustiges, wenn ein Baum fällt.
## Man bekommt sie nirgends extra zu kaufen: sie hängen an Sachen, die es schon gibt (WEG). Wer etwas davon im Team geschafft hat, für den liegt sie bereit,
## auch für Freunde, die später dazukommen. Sie stehen als normale Beute-Äxte in prog.beute, Modell AB + Nummer.

const BK := preload("res://baukasten.gd")
const AB := 25                # Modell-Nummern, nach Opas fünf Stufen
const N := 15
## [Name, was sie macht, Klang beim Schlag, Tonhöhe, Klang wenn ein Baum fällt, wie man sie bekommt]
const LISTE := [
	["Gummi-Axt", "Wabbelt. Fällt ein Baum, hüpfen alle in der Nähe hoch.", "boing", 1.25, "boing", "Springt im Trampolin-Netz in Zone 5."],
	["Frischer Fisch", "Er zappelt noch. Aus jedem Baum springen kleine Fische.", "slap", 0.9, "platsch", "Bringt Tilda in Zone 1 drei Stiefel. In einem steckt ein Fisch."],
	["Tröten-Axt", "Trötet bei jedem Schlag eine Stufe höher. Am Ende kommt der Tusch.", "ei_trompete", 0.8, "fanfare", "Spielt ein Lied mit der Band."],
	["Käse-Beil", "Riecht streng. Fällt ein Baum, laufen die Mäuse herbei.", "plumps", 1.4, "quiek", "Backt drei Pizzen im Camp."],
	["Wölkchen", "Regnet ein bisschen. Danach steht ein Regenbogen über dem Stumpf.", "z_wind", 1.5, "z_tropf", "Treibt die Wolkenschafe in Zone 20 nach Hause."],
	["Disco-Axt", "Fällt ein Baum, wird der Stumpf zur Tanzfläche.", "schelle", 1.0, "klatsch", "Erlebt einen verrückten Tag."],
	["Kaktus-Axt", "Sagt bei jedem Schlag Aua. Danach blüht sie vor Freude.", "z_laub", 1.6, "funkeln", "Lernt Krokodil Knirsch in Zone 10 kennen."],
	["Ballon-Axt", "Quietscht. Jeder Baum lässt fünf Ballons steigen.", "ei_wehwah", 1.8, "pop", "Bekommt Besuch von Tante Emma und kauft etwas."],
	["Pömpel-Axt", "Plopp! Aus dem Stumpf schießt eine Fontäne.", "schluck", 0.8, "spritz", "Findet in der eigenen Hütte einen Gang."],
	["Kissen-Axt", "Federleicht. Nach jedem Baum hüpft ein Schaf über den Stumpf.", "stoff", 0.8, "ei_mond", "Findet einen Baum in eurem Bett."],
	["Geister-Axt", "Man sieht fast durch sie hindurch. Der Geist vom Baum sagt noch Tschüss.", "huhu", 1.5, "huhu", "Erlebt zehn Nächte im Dschungel."],
	["Kuckucks-Axt", "Tickt bei jedem Schlag. Fällt ein Baum, ruft der Kuckuck, wie spät es ist.", "ticktack", 1.0, "kuckuck", "Fällt zusammen 500 Bäume."],
	["Wunderkerze", "Sprüht immer Funken. Fällt ein Baum, malt sie ein Herz in die Luft.", "z_kling", 1.5, "funkeln", "Bringt zusammen einen Wander-Riesen zu Fall."],   # Runde 217, siehe aexte217.gd
	["Meckerliese", "Beschwert sich über alles. Auch über dich.", "slap", 1.5, "st_hmpf", "Fällt zusammen 100 Bäume."],
	["Deine bunte Axt", "Selbst angemalt. Am Axt-Malplatz im Camp malst du sie jederzeit um.", "holzblock", 1.3, "funkeln", "Mal sie dir selbst am Axt-Malplatz im Camp."],
]
const AUA := ["Aua!", "Autsch!", "Das piekst!", "Uff!", "Hihi, das kitzelt!", "Au! Au! Au!"]
const GEIST := ["Buuuh! Ich war ein guter Baum!", "Tschüss! Ich spuke jetzt im Schrank.", "Endlich fliegen!", "Sag dem Specht, er schuldet mir noch was."]
const TROET := [1.0, 1.122, 1.26, 1.335, 1.498, 1.682, 1.888, 2.0]

var main: Node
var acc := 0.0
var netze := {}
var troet := {}               # Spieler -> [Stufe, ms]
var x217 := preload("res://aexte217.gd").new()
var sprung := 0               # Aua nicht bei jedem Schlag


# ---------------------------------------------------------------- Host

## Was das Team schon erlebt hat. Alles aus dem Spielstand, darum gilt es auch für alte Welten
func geschafft(i: int, pn := "") -> bool:
	var p: Dictionary = main.prog
	var fern: Dictionary = p.get("fern", {})
	match i:
		0: return int(fern.get("netz", {}).get("k", 0)) > 0
		1: return p.get("stiefel214", []).size() >= 3
		2: return not p.get("bandheld", {}).is_empty()
		3: return int(p.get("pizza", {}).get("n", 0)) >= 3
		4: return int(fern.get("schafe", {}).get("t", 0)) > 0
		5: return int(p.get("sondertag", {}).get("vor", 0)) > 0
		6: return int(fern.get("kroko", {}).get("e", 0)) > 0
		7: return not p.get("emma", {}).is_empty()
		8: return p.get("stube", {}).values().any(func(d): return int(d.get("auf", 0)) > 0)
		9: return not p.get("bettbaum", {}).is_empty()
		10: return int(p.get("naechte", 0)) >= 10
		11: return _baeume() >= 500
		12: return int(p.get("riesen217", {}).get("n", 0)) > 0
		13: return _baeume() >= 100
		14: return p.get("malaxt", {}).has(pn)
	return false


func _baeume() -> int:
	var n := 0
	for k in main.stats:
		n += int(main.stats[k].get("baeume", 0))
	return n


## Host, alle 2 Sekunden je Spieler (beute.gd): was fehlt, kommt dazu, und alle sind so stark wie seine beste andere Axt. true = etwas ist neu
func tick(pn: String, peer: int) -> bool:
	var b: Node = main.beute
	var alle: Array = b.aexte_von(pn)
	if alle.is_empty() or main.unlocked_zone < 2:
		return false
	var stark := _stark(pn)
	var neu := false
	for a in alle:
		if int(a.m) >= AB and absf(float(a.get("k", 0.0)) - stark) > stark * 0.0001:
			a["k"] = stark
			neu = true
	for i in N:
		if geschafft(i, pn) and not alle.any(func(a): return int(a.m) == AB + i):
			gib(AB + i, pn, peer)
			return true   # eine nach der anderen
	return neu


## Host: die Axt mit Modell m gehört ihm, so stark wie seine beste andere
func gib(m: int, pn: String, peer: int) -> void:
	main.beute.geben(peer, {"id": 0, "m": m, "s": 2, "z": 1, "st": 0, "w": 1.0, "t": {}, "k": _stark(pn)}, main._player(peer).global_position if main._player(peer) else Vector3.ZERO, "verrueckt")


func _stark(pn: String) -> float:
	var stark := 0.0
	for a in main.beute.aexte_von(pn):
		if int(a.m) < AB:
			stark = maxf(stark, main.beute.tempo_dmg(a))
	return stark


# ---------------------------------------------------------------- Klang und Wirkung

## Jeder Schlag (hackton.hieb), auf allen Rechnern
func hieb(m: int, pos: Vector3, wer: Node) -> void:
	var i := m - AB
	if i < 0 or i >= N:
		return
	x217.hieb(m, pos, wer)
	var hoch: float = LISTE[i][3]
	if i == 2:
		var t: Array = troet.get(wer, [0, 0])
		t = [mini(t[0] + 1, TROET.size() - 1) if Time.get_ticks_msec() - int(t[1]) < 2500 else 0, Time.get_ticks_msec()]
		troet[wer] = t
		hoch *= TROET[t[0]]
	main.play_sfx(LISTE[i][2], pos, -6.0, hoch)
	match i:
		3:
			main.chips(pos, Color(1.0, 0.85, 0.3), 5)
		6:
			sprung += 1
			if sprung % 3 == 1:
				main.float_text(pos + Vector3(0, 0.9, 0), AUA.pick_random(), Color(0.6, 1.0, 0.5), 40)
		9:
			main.chips(pos, Color(1, 1, 1), 6)


## Ein Baum ist gefallen (beute.spass_fx), auf allen Rechnern in der Nähe
func gefallen(m: int, pos: Vector3) -> void:
	var i := m - AB
	main.play_sfx(LISTE[i][4], pos, -3.0, 1.0)
	var lp: Node = main.local_player
	x217.gefallen(m, pos)
	match i:
		0:
			if lp.global_position.distance_to(pos) < 12.0 and lp.ride_t < 0.0 and lp.is_on_floor():
				lp.velocity.y = 8.5
				main.play_sfx("huiii", pos, -4.0, 1.2)
		1:
			for k in 5:
				_wurf(_netz("fischlein"), pos, k, 5, 1.8, 1.5)
		2:
			main.confetti_at(pos + Vector3(0, 2.0, 0))
		3:
			_maeuse(pos)
		4:
			_regen(pos)
		5:
			_disco(pos)
		6:
			var b := _ding("bluete", pos + Vector3(0, 0.3, 0), 6.0)
			b.scale = Vector3.ONE * 0.05
			b.create_tween().tween_property(b, "scale", Vector3.ONE * 1.6, 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		7:
			for k in 5:
				var b := _ding("ballon%d" % (k % 3), pos + Vector3(cos(k * 1.3) * 0.7, 0.5, sin(k * 1.3) * 0.7), 6.5)
				var tw := b.create_tween().set_parallel(true)
				tw.tween_property(b, "position:y", b.position.y + 13.0 + k, 6.2 - k * 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				tw.tween_property(b, "position:x", b.position.x + sin(k * 2.0) * 2.5, 6.0)
		8:
			for k in 3:
				get_tree().create_timer(k * 0.35).timeout.connect(func():
					main.chips(pos + Vector3(0, 0.6 + k * 0.7, 0), Color(0.45, 0.75, 1.0), 16)
					main.play_sfx("spritz", pos, -6.0, 1.0 + k * 0.15))
		9:
			for k in 3:
				get_tree().create_timer(k * 1.5).timeout.connect(_schaf.bind(pos, k))
		10:
			var g := _ding("geist", pos + Vector3(0, 0.6, 0), 5.0)
			var bl: Label3D = main.funktionen.blase(g, 1.9)
			bl.text = GEIST.pick_random()
			bl.visible = true
			g.look_at(Vector3(lp.global_position.x, g.global_position.y, lp.global_position.z))
			var tw := g.create_tween().set_parallel(true)
			tw.tween_property(g, "position:y", pos.y + 4.5, 4.8)
			tw.tween_property(g, "rotation:z", 0.4, 1.2).set_trans(Tween.TRANS_SINE)
			tw.chain().tween_property(g, "rotation:z", -0.4, 1.2).set_trans(Tween.TRANS_SINE)
		11:
			var std := int(fposmod(float(main.day_time) * 24.0, 12.0))
			var n := clampi(std if std > 0 else 12, 1, 12)
			var v := _ding("kuckuck", pos + Vector3(0, 0.9, 0), minf(n, 5) * 0.75 + 0.8)
			v.look_at(Vector3(lp.global_position.x, v.global_position.y, lp.global_position.z))
			for k in mini(n, 5):   # nach dem fünften Ruf hat er keine Lust mehr
				get_tree().create_timer(0.75 * k).timeout.connect(func():
					if is_instance_valid(v):
						main.play_sfx("kuckuck", pos, -4.0)
						v.create_tween().tween_property(v, "scale", Vector3.ONE, 0.5).from(Vector3(1.3, 0.75, 1.5)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
			main.float_text(pos + Vector3(0, 2.6, 0), tr("%d Uhr!") % n if n <= 5 else tr("%d Uhr! Rest selber zählen.") % n, Color(1, 0.95, 0.8), 44)


func _ding(nm: String, pos: Vector3, sek: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _netz(nm) if nm is String else nm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("darf_rein", true)
	main.add_child(mi)
	mi.global_position = pos
	get_tree().create_timer(sek).timeout.connect(func():
		if is_instance_valid(mi):
			mi.queue_free())
	return mi


## Springt im Bogen heraus, k von n im Kreis
func _wurf(netz: Mesh, pos: Vector3, k: int, n: int, weit: float, sek: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = netz
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("darf_rein", true)
	main.add_child(mi)
	var w := TAU * k / n + randf()
	var tw := mi.create_tween()
	tw.tween_method(func(t: float):
		mi.global_position = pos + Vector3(cos(w), 0, sin(w)) * weit * t + Vector3(0, 0.4 + sin(t * PI) * 2.2, 0)
		mi.rotation = Vector3(t * 9.0, w, sin(t * 30.0) * 0.4), 0.0, 1.0, sek)
	for h in 3:   # am Boden zappelt er noch ein paar Sprünge weiter
		tw.tween_method(func(t: float):
			mi.global_position = pos + Vector3(cos(w), 0, sin(w)) * (weit + (h + t) * 0.5) + Vector3(0, 0.12 + sin(t * PI) * 0.4, 0)
			mi.rotation = Vector3(0, w + h, PI / 2 + sin(t * 25.0) * 0.5), 0.0, 1.0, 0.4)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(mi.queue_free)


func _maeuse(pos: Vector3) -> void:
	var w := randf() * TAU
	for k in 5:
		var m := _ding("maus", pos, 6.0)
		m.create_tween().tween_method(func(t: float):
			var s := t - k * 0.05
			m.visible = s > 0.0
			var a := w + s * 8.0
			var r := 6.0 - 4.6 * minf(1.0, s * 1.6) if s < 0.75 else 1.4 + (s - 0.75) * 22.0
			var vor := m.global_position
			m.global_position = pos + Vector3(cos(a) * r, absf(sin(t * 60.0 + k)) * 0.06, sin(a) * r)
			if m.global_position.distance_to(vor) > 0.001:
				m.rotation.y = atan2(vor.x - m.global_position.x, vor.z - m.global_position.z), 0.0, 1.0, 5.6)
		get_tree().create_timer(k * 0.5).timeout.connect(func(): main.play_sfx("quiek", pos, -12.0, 2.0 + k * 0.1))


func _regen(pos: Vector3) -> void:
	var w := _ding("wolke", pos + Vector3(0, 4.2, 0), 6.0)
	w.create_tween().tween_property(w, "scale", Vector3.ONE, 0.6).from(Vector3.ONE * 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in 6:
		get_tree().create_timer(0.4 + k * 0.4).timeout.connect(func():
			main.chips(pos + Vector3(randf_range(-0.6, 0.6), 3.7, randf_range(-0.6, 0.6)), Color(0.5, 0.75, 1.0), 6)
			main.play_sfx("z_tropf", pos, -8.0, 1.0 + 0.1 * k))
	get_tree().create_timer(2.8).timeout.connect(func():
		var r := _ding("regenbogen", pos, 6.0)
		r.look_at(Vector3(main.local_player.global_position.x, r.global_position.y, main.local_player.global_position.z) + Vector3(0.01, 0, 0))
		r.create_tween().tween_property(r, "scale", Vector3.ONE, 1.0).from(Vector3(1, 0.02, 1)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		main.play_sfx("funkeln", pos, -4.0))


func _disco(pos: Vector3) -> void:
	var k := _ding("discokugel", pos + Vector3(0, 3.0, 0), 7.0)
	k.create_tween().tween_property(k, "rotation:y", TAU * 2.0, 7.0)
	var b := _ding("discoboden", pos + Vector3(0, 0.05, 0), 7.0)
	var tw := b.create_tween()
	for i in 14:
		tw.tween_callback(func():
			b.rotation.y += PI / 3.0
			main.play_sfx(["conga", "klatsch", "conga", "schelle"][i % 4], pos, -7.0, 1.0))
		tw.tween_interval(0.5)


func _schaf(pos: Vector3, k: int) -> void:
	var s := _ding("schaf", pos, 1.7)
	s.rotation.y = -PI / 2
	s.create_tween().tween_method(func(t: float): s.global_position = pos + Vector3(lerpf(-3.2, 3.2, t), 0.35 + sin(clampf(t * 1.6 - 0.3, 0.0, 1.0) * PI) * 1.5, 0), 0.0, 1.0, 1.6)
	main.float_text(pos + Vector3(0, 2.6, 0), "%d ..." % (k + 1), Color(0.8, 0.85, 1.0), 44)
	main.play_sfx("stoff", pos, -4.0, 1.3)


# ---------------------------------------------------------------- Aussehen

func axt_netz(m: int, pn := "") -> Mesh:
	if m == x217.MAL and pn != "":
		return x217.netz(pn)
	return _netz("axt%d" % (m - AB))


func _netz(nm: String) -> Mesh:
	if not netze.has(nm):
		netze[nm] = bild_von(nm).mesh("vx_" + nm, main.zonen.blick_stoff if main and main.zonen else null)
	return netze[nm]


static func bild_von(nm: String) -> BK:
	var n := BK.new(hash(nm))
	var F := func(h: String) -> Color: return BK.f(h)
	var stiel := func(c: String, c2: String) -> void:   # Griff unten, Kopf bei 0.8
		n.rohr([Vector3(0, -0.14, 0), Vector3(0, 0.12, 0.012), Vector3(0, 0.45, -0.012), Vector3(0, 0.95, 0)], [0.042, 0.034, 0.034, 0.038], 7, [BK.f(c2), BK.f(c), BK.f(c)])
	match nm:
		"axt12", "axt13", "axt14":
			preload("res://aexte217.gd").bild(n, nm)
		"axt0":   # Gummi: krummer Stiel, dicker rosa Kopf, der wie Gelee aussieht
			n.rohr([Vector3(0, -0.14, 0), Vector3(0, 0.15, 0.05), Vector3(0, 0.45, -0.05), Vector3(0, 0.72, 0.05), Vector3(0, 0.95, 0)], [0.05, 0.045, 0.045, 0.045, 0.05], 8, [F.call("5ad0c0"), F.call("4fc0b4")])
			n.kugel(Vector3(0, 0.82, -0.2), 0.2, F.call("ff7ab8"), 9, 6, Vector3(0.55, 1.25, 1.0))
			n.kugel(Vector3(0, 0.82, 0.1), 0.13, F.call("ff5aa6"), 8, 5, Vector3(0.8, 0.9, 1.0))
			n.kugel(Vector3(0.09, 0.92, -0.2), 0.035, BK.f("ffe2f0", true), 6, 4)
		"axt1", "fischlein":
			var g := 1.0 if nm == "axt1" else 0.75
			var o := Vector3(0, 0.82, 0) if nm == "axt1" else Vector3.ZERO
			if nm == "axt1":
				stiel.call("8a5a38", "5f3c26")
				n.rohr([Vector3(0, 0.7, 0), Vector3(0, 0.78, 0)], [0.055, 0.055], 8, F.call("d9bf86"))
			n.kugel(o + Vector3(0, 0, -0.08 * g), 0.17 * g, [F.call("cfe6ee"), F.call("8fc7dc"), F.call("4a9cc4"), F.call("3a7fb0"), F.call("2f6a9a")], 9, 5, Vector3(0.55, 1.0, 2.1))
			n.scheibe([Vector2(-0.2, 0.0) * g + Vector2(0, o.y), Vector2(-0.44, 0.2) * g + Vector2(0, o.y), Vector2(-0.38, 0.0) * g + Vector2(0, o.y), Vector2(-0.44, -0.2) * g + Vector2(0, o.y)], 0.03 * g, F.call("f08a4a"))
			n.scheibe([Vector2(0.18, 0.14) * g + Vector2(0, o.y), Vector2(-0.02, 0.3) * g + Vector2(0, o.y), Vector2(-0.1, 0.13) * g + Vector2(0, o.y)], 0.03 * g, F.call("f08a4a"))
			for s in [-1.0, 1.0]:
				n.auge(o + Vector3(s * 0.075, 0.05, -0.3) * g, 0.045 * g, Vector3(s, 0, -0.3).normalized())
			n.kugel(o + Vector3(0, -0.03, -0.44) * g, 0.045 * g, F.call("e88a9a"), 7, 4, Vector3(1, 1.3, 0.7))
		"axt2":   # Trompete quer: Trichter vorne, Mundstück hinten
			stiel.call("b03a30", "7a2620")
			n.rohr([Vector3(0, 0.84, 0.3), Vector3(0, 0.84, 0.24), Vector3(0, 0.84, -0.1), Vector3(0, 0.84, -0.24), Vector3(0, 0.84, -0.36), Vector3(0, 0.84, -0.42)], [0.045, 0.026, 0.03, 0.055, 0.13, 0.21], 10, F.call("ffc93c"))
			n.kugel(Vector3(0, 0.84, -0.415), 0.17, F.call("6a3f10"), 10, 3, Vector3(1, 1, 0.12))
			for i in 3:
				n.rohr([Vector3(0, 0.86, 0.1 - i * 0.08), Vector3(0, 0.98, 0.1 - i * 0.08)], [0.022, 0.022], 6, F.call("e8a820"))
				n.kugel(Vector3(0, 0.99, 0.1 - i * 0.08), 0.03, F.call("fbfbf6"), 6, 4)
		"axt3":
			stiel.call("c99a62", "8a5a38")
			n.scheibe([Vector2(-0.12, 0.72), Vector2(0.42, 0.6), Vector2(0.42, 1.02), Vector2(-0.12, 0.92)], 0.17, F.call("ffd24a"))
			n.scheibe([Vector2(0.42, 0.59), Vector2(0.46, 0.59), Vector2(0.46, 1.03), Vector2(0.42, 1.03)], 0.18, F.call("e8902a"))
			for e in [[0.1, 0.84, 0.045], [0.24, 0.73, 0.055], [0.3, 0.9, 0.04], [0.0, 0.78, 0.03]]:
				for s in [-1.0, 1.0]:
					n.kugel(Vector3(s * 0.083, e[1], -e[0]), e[2], F.call("d9a020"), 8, 4, Vector3(0.18, 1, 1))
		"axt4", "wolke":
			var o := Vector3(0, 0.84, -0.06) if nm == "axt4" else Vector3.ZERO
			var g := 1.0 if nm == "axt4" else 5.0
			if nm == "axt4":
				stiel.call("7fb8e8", "4a86c0")
			for e in [[0.0, 0.03, 0.0, 0.16], [0.0, -0.02, -0.2, 0.13], [0.0, -0.02, 0.18, 0.12], [0.06, 0.09, -0.1, 0.11], [-0.06, 0.08, 0.09, 0.11], [0.0, -0.04, -0.31, 0.08]]:
				n.kugel(o + Vector3(e[0], e[1], e[2]) * g, e[3] * g, [F.call("c8d6e8"), F.call("e6eef6"), F.call("ffffff"), F.call("ffffff")], 8, 4, Vector3(0.9, 0.85, 1.0))
			for s in [-1.0, 1.0]:
				n.kugel(o + Vector3(s * 0.13, 0.03, -0.1) * g, 0.022 * g, F.call("1b1620"), 6, 4)
			if nm == "axt4":
				n.scheibe([Vector2(0.4, 0.86), Vector2(0.34, 0.72), Vector2(0.42, 0.73), Vector2(0.36, 0.56), Vector2(0.5, 0.78), Vector2(0.43, 0.78), Vector2(0.47, 0.88)], 0.03, BK.f("ffe14a", true))
		"axt5", "discokugel":
			var o := Vector3(0, 0.86, -0.06) if nm == "axt5" else Vector3.ZERO
			var r := 0.19 if nm == "axt5" else 0.55
			if nm == "axt5":
				stiel.call("3a2f5a", "1f1838")
				n.scheibe([Vector2(0.22, 1.02), Vector2(0.38, 1.08), Vector2(0.44, 0.86), Vector2(0.38, 0.64), Vector2(0.22, 0.7)], 0.03, F.call("b9c2c9"))
			else:
				n.rohr([Vector3(0, r, 0), Vector3(0, r + 0.5, 0)], [0.02, 0.02], 5, F.call("6f6e69"))
			var bunt := ["ff5ab0", "5ad0ff", "ffe14a", "9a6bff", "b9c2c9", "e8eef2", "b9c2c9"]
			for y in 7:   # jede Kachel ihre eigene Farbe, jede fünfte leuchtet
				var a0 := PI * y / 7.0 - PI / 2
				var a1 := PI * (y + 1) / 7.0 - PI / 2
				for x in 12:
					var w0 := TAU * x / 12.0
					var w1 := TAU * (x + 1) / 12.0
					var p := func(a: float, w: float) -> Vector3: return o + Vector3(cos(a) * cos(w), sin(a), cos(a) * sin(w)) * r
					n.viereck(p.call(a0, w0), p.call(a0, w1), p.call(a1, w1), p.call(a1, w0), BK.f(bunt[(x * 5 + y * 3) % 7], (x * 7 + y * 4) % 5 == 0), o)
		"axt6":
			stiel.call("6b4a2a", "4a3018")
			n.kugel(Vector3(0, 0.84, -0.12), 0.2, [F.call("3f8a3a"), F.call("55a84a"), F.call("4a9a42")], 8, 5, Vector3(0.7, 1.15, 1.1))
			for i in 26:
				var w := i * 2.39996
				var y := 1.0 - 2.0 * (i + 0.5) / 26.0
				var d := Vector3(sqrt(1 - y * y) * cos(w), y, sqrt(1 - y * y) * sin(w))
				var p := Vector3(0, 0.84, -0.12) + d * Vector3(0.7, 1.15, 1.1) * 0.19
				n.rohr([p, p + d * 0.07], [0.008, 0.001], 3, F.call("fff1d8"))
			for s in [-1.0, 1.0]:
				n.auge(Vector3(s * 0.13, 0.9, -0.2), 0.032, Vector3(s, 0, -0.4).normalized())
			for i in 5:
				n.kugel(Vector3(cos(i * TAU / 5) * 0.05, 1.09, -0.12 + sin(i * TAU / 5) * 0.05), 0.035, F.call("ff6aa0"), 6, 4)
			n.kugel(Vector3(0, 1.11, -0.12), 0.03, F.call("ffd24a"), 6, 4)
		"axt7":   # Luftballon-Dackel
			var c := "e84a5a"
			stiel.call("fff1d8", "d9bf86")
			n.rohr([Vector3(0, 0.76, 0.16), Vector3(0, 0.8, 0.12), Vector3(0, 0.84, -0.02), Vector3(0, 0.84, -0.16), Vector3(0, 0.8, -0.2)], [0.02, 0.08, 0.09, 0.08, 0.02], 8, F.call(c))
			for z in [0.12, -0.18]:
				for s in [-1.0, 1.0]:
					n.kugel(Vector3(s * 0.05, 0.68, z), 0.055, F.call(c), 7, 5, Vector3(0.8, 1.6, 0.8))
			n.kugel(Vector3(0, 0.98, -0.23), 0.065, F.call(c), 7, 5, Vector3(0.8, 1.6, 0.8))
			n.kugel(Vector3(0, 1.1, -0.34), 0.075, F.call("ff6a78"), 8, 5, Vector3(0.8, 0.8, 1.6))
			for s in [-1.0, 1.0]:
				n.kugel(Vector3(s * 0.07, 1.16, -0.25), 0.045, F.call(c), 6, 5, Vector3(0.7, 1.7, 0.7))
			n.kugel(Vector3(0, 1.1, -0.47), 0.025, F.call("8a2030"), 6, 4)
			n.kugel(Vector3(0, 0.97, 0.22), 0.045, F.call(c), 6, 5, Vector3(0.7, 2.0, 0.7))
		"axt8":   # Pömpel, quer nach vorn
			stiel.call("d9a860", "b08040")
			n.rohr([Vector3(0, 0.84, 0.06), Vector3(0, 0.84, -0.12), Vector3(0, 0.84, -0.18), Vector3(0, 0.84, -0.3), Vector3(0, 0.84, -0.4)], [0.035, 0.04, 0.12, 0.19, 0.22], 11, F.call("d8402e"))
			n.kugel(Vector3(0, 0.84, -0.4), 0.18, F.call("6a1a14"), 11, 3, Vector3(1, 1, 0.1))
			n.kugel(Vector3(0, 0.84, 0.08), 0.06, F.call("fff1d8"), 7, 4)
		"axt9":
			stiel.call("c9a8e8", "9a78c8")
			n.kugel(Vector3(0, 0.84, -0.14), 0.24, [F.call("e8e2f6"), F.call("fbfbf6"), F.call("fbfbf6")], 4, 4, Vector3(0.45, 1.05, 1.15))
			for y in [0.66, 1.02]:
				for z in [0.05, -0.33]:
					n.kugel(Vector3(0, y, z), 0.055, F.call("ffd2e6"), 6, 4)
			for i in 4:
				n.kiste(Vector3(0.085 * (1 if i % 2 else -1), 0.8 + 0.06 * i, -0.06 - 0.05 * i), Vector3(0.02, 0.05, 0.05), F.call("8ac0ff"), Vector3(0.6, 0, 0))
		"axt10", "geist":
			var g := 1.0 if nm == "axt10" else 4.0
			var o := Vector3(0, 0.84, -0.1) if nm == "axt10" else Vector3.ZERO
			if nm == "axt10":
				stiel.call("a8c8d8", "6a8a9a")
			var ringe := []
			for e in [[-0.26, 0.17], [-0.2, 0.15], [0.0, 0.15], [0.12, 0.13], [0.2, 0.08], [0.23, 0.02]]:
				var r: Array = BK.ring(o + Vector3(0, e[0], 0) * g, e[1] * g, 12)
				if e[0] < -0.25:
					for i in 12:
						r[i] += Vector3(0, 0.07 * g * (i % 2), 0)
				ringe.append(r)
			n.loft(ringe, BK.f("c8f4ff", nm == "geist"), true, false)
			for s in [-1.0, 1.0]:
				n.kugel(o + Vector3(s * 0.055, 0.08, -0.13) * g, 0.026 * g, F.call("1b1620"), 7, 4, Vector3(1, 1.5, 0.6))
				n.kugel(o + Vector3(s * 0.17, -0.02, -0.06) * g, 0.045 * g, BK.f("c8f4ff", nm == "geist"), 6, 4)
			n.kugel(o + Vector3(0, -0.01, -0.14) * g, 0.032 * g, F.call("1b1620"), 7, 4, Vector3(1, 1.3, 0.6))
		"axt11":
			stiel.call("8a5a38", "5f3c26")
			n.kiste(Vector3(0, 0.82, -0.04), Vector3(0.24, 0.3, 0.26), F.call("a8683a"))
			for s in [-1.0, 1.0]:   # Dach
				n.viereck(Vector3(0, 1.12, -0.22), Vector3(0, 1.12, 0.14), Vector3(s * 0.19, 0.94, 0.14), Vector3(s * 0.19, 0.94, -0.22), F.call("6fae3a"), Vector3(0, 0.8, 0))
				n.tri(Vector3(0, 1.1, -0.2), Vector3(0.17, 0.95, -0.2), Vector3(-0.17, 0.95, -0.2), F.call("8a5a38"), Vector3(0, 1, 0))
				n.rohr([Vector3(s * 0.05, 0.66, -0.04), Vector3(s * 0.05, 0.5 + s * 0.04, -0.04)], [0.006, 0.006], 4, F.call("c99a3a"))
				n.kugel(Vector3(s * 0.05, 0.48 + s * 0.04, -0.04), 0.03, F.call("6b4a2a"), 6, 5, Vector3(0.8, 1.8, 0.8))
			for s in [-1.0, 1.0]:
				n.kugel(Vector3(s * 0.122, 0.82, -0.04), 0.095, F.call("fff1d8"), 12, 4, Vector3(0.1, 1, 1))
				n.kiste(Vector3(s * 0.136, 0.85, -0.04), Vector3(0.01, 0.07, 0.014), F.call("1b1620"))
				n.kiste(Vector3(s * 0.136, 0.82, -0.065), Vector3(0.01, 0.014, 0.05), F.call("1b1620"))
			n.scheibe([Vector2(0.09, 1.0), Vector2(0.34, 1.04), Vector2(0.4, 0.82), Vector2(0.34, 0.6), Vector2(0.09, 0.68)], 0.035, F.call("b9c2c9"))
		"kuckuck":
			n.kugel(Vector3.ZERO, 0.28, [F.call("e8e2d6"), F.call("7a90b0"), F.call("5a7098")], 8, 5, Vector3(0.8, 0.8, 1.3))
			n.kugel(Vector3(0, 0.24, -0.26), 0.17, F.call("5a7098"), 8, 5)
			n.rohr([Vector3(0, 0.23, -0.4), Vector3(0, 0.21, -0.56)], [0.05, 0.005], 5, F.call("ffc93c"))
			for s in [-1.0, 1.0]:
				n.auge(Vector3(s * 0.11, 0.3, -0.34), 0.045, Vector3(s * 0.6, 0, -0.8).normalized())
				n.kugel(Vector3(s * 0.22, 0.04, 0.05), 0.16, F.call("4a5f84"), 6, 4, Vector3(0.3, 0.7, 1.3))
			n.scheibe([Vector2(-0.28, 0.06), Vector2(-0.62, 0.16), Vector2(-0.6, 0.0), Vector2(-0.28, -0.04)], 0.14, F.call("4a5f84"))
			n.rohr([Vector3(0, -0.2, 0), Vector3(0, -0.9, 0)], [0.03, 0.03], 5, F.call("b9c2c9"))
		"maus":
			n.kugel(Vector3(0, 0.13, 0), 0.13, F.call("a8a29a"), 8, 5, Vector3(0.8, 0.85, 1.35))
			n.rohr([Vector3(0, 0.13, -0.12), Vector3(0, 0.11, -0.27)], [0.09, 0.015], 7, F.call("b8b2aa"))
			n.kugel(Vector3(0, 0.11, -0.28), 0.022, F.call("ff8aa0"), 5, 4)
			for s in [-1.0, 1.0]:
				n.kugel(Vector3(s * 0.08, 0.24, -0.1), 0.06, F.call("e8a0ac"), 7, 4, Vector3(1, 1, 0.35))
				n.kugel(Vector3(s * 0.05, 0.16, -0.2), 0.016, F.call("1b1620"), 5, 4)
			n.rohr([Vector3(0, 0.1, 0.16), Vector3(0.04, 0.12, 0.3), Vector3(-0.03, 0.2, 0.42)], [0.014, 0.01, 0.005], 4, F.call("e8a0ac"))
		"bluete":
			n.rohr([Vector3(0, -0.3, 0), Vector3(0, 0.45, 0)], [0.04, 0.03], 5, F.call("4f8a2e"))
			for i in 8:
				var w := TAU * i / 8
				n.kugel(Vector3(cos(w) * 0.22, 0.5, sin(w) * 0.22), 0.14, F.call("ff6aa0" if i % 2 else "ff9ac4"), 6, 4, Vector3(1, 0.35, 1))
			n.kugel(Vector3(0, 0.54, 0), 0.13, BK.f("ffd24a", true), 8, 4)
		"ballon0", "ballon1", "ballon2":
			var c: String = ["e84a5a", "4a9ae8", "ffc93c"][int(nm[-1])]
			n.kugel(Vector3(0, 1.0, 0), 0.4, F.call(c), 9, 6, Vector3(0.85, 1.05, 0.85))
			n.kiste(Vector3(0, 0.56, 0), Vector3(0.08, 0.06, 0.08), F.call(c), Vector3.ZERO, 0.4)
			n.rohr([Vector3(0, 0.55, 0), Vector3(0.05, 0.2, 0), Vector3(-0.04, -0.2, 0)], [0.008, 0.008], 3, F.call("fbfbf6"))
		"regenbogen":
			for i in 6:
				var c := BK.f(["e84a5a", "ff9a3c", "ffe14a", "5ac85a", "4a9ae8", "9a6bff"][i], true)
				var r := 3.0 - i * 0.16
				for k in 16:
					var a := PI * k / 16.0
					var b := PI * (k + 1) / 16.0
					n.viereck(Vector3(cos(a) * r, sin(a) * r, 0), Vector3(cos(b) * r, sin(b) * r, 0), Vector3(cos(b) * (r - 0.16), sin(b) * (r - 0.16), 0), Vector3(cos(a) * (r - 0.16), sin(a) * (r - 0.16), 0), c)
		"discoboden":
			for x in range(-3, 4):
				for z in range(-3, 4):
					if x * x + z * z < 12:
						n.kiste(Vector3(x * 0.72, 0, z * 0.72), Vector3(0.68, 0.06, 0.68), BK.f(["ff5ab0", "5ad0ff", "ffe14a", "9a6bff", "6ae06a"][posmod(x * 2 + z * 3, 5)], posmod(x + z, 2) == 0))
		"schaf":
			for e in [[0, 0.5, 0.05, 0.32], [0, 0.55, -0.2, 0.25], [0, 0.55, 0.3, 0.25], [0.14, 0.62, 0.05, 0.22], [-0.14, 0.62, 0.05, 0.22]]:
				n.kugel(Vector3(e[0], e[1], e[2]), e[3], F.call("fbfbf6"), 7, 4)
			n.kugel(Vector3(0, 0.66, -0.5), 0.17, F.call("3a3238"), 7, 5, Vector3(0.8, 1.0, 1.2))
			for s in [-1.0, 1.0]:
				n.auge(Vector3(s * 0.1, 0.73, -0.62), 0.04)
				n.kugel(Vector3(s * 0.2, 0.7, -0.44), 0.08, F.call("3a3238"), 5, 3, Vector3(1.4, 0.4, 0.6))
				for z in [-0.18, 0.28]:
					n.rohr([Vector3(s * 0.15, 0.35, z), Vector3(s * 0.17, 0.0, z + 0.05)], [0.05, 0.04], 5, F.call("3a3238"))
	return n


func selbsttest() -> Array:
	var f := []
	for i in N:
		var m: Mesh = _netz("axt%d" % i)
		var b := m.get_aabb()
		if b.size.length() > 2.2 or b.end.y < 0.85 or b.position.y > 0.0:
			f.append("verrückte Axt %s: Maße %s" % [LISTE[i][0], b])
		for k in [2, 4]:
			if not preload("res://klangliste.gd").NAMEN.has(LISTE[i][k]):  # ohne Bild sind keine Klänge geladen
				f.append("verrückte Axt %s: Klang %s fehlt" % [LISTE[i][0], LISTE[i][k]])
		if not bild_da(i):
			f.append("verrückte Axt %s: Bild fehlt" % LISTE[i][0])
	for nm in ["fischlein", "wolke", "discokugel", "geist", "kuckuck", "maus", "bluete", "ballon0", "ballon1", "ballon2", "regenbogen", "discoboden", "schaf"]:
		if _netz(nm).get_faces().is_empty():
			f.append("verrückte Axt: %s leer" % nm)
	# Kraft: genau wie die beste andere, und das Gepäck wird nicht voller Splitter
	var b: Node = main.beute
	var pn: String = main._pname(1)
	var alt: Dictionary = b.daten(pn).duplicate(true)
	var zone: int = main.unlocked_zone
	var war: Dictionary = main.prog.get("sondertag", {})
	main.unlocked_zone = maxi(zone, 6)
	main.prog["sondertag"] = {"tag": 9, "art": "", "vor": 5}
	b.daten(pn)["a"] = [{"id": 1, "m": 14, "s": 3, "z": 6, "st": 2, "w": 1.0, "t": {"funken": 1.0}, "e": 1}]
	b.daten(pn)["eq"] = 1
	tick(pn, 1)
	while b.aexte_von(pn).size() < N + 1 and tick(pn, 1):
		pass
	var disco: Array = b.aexte_von(pn).filter(func(a): return int(a.m) == AB + 5)
	if disco.size() != 1:
		f.append("verrückte Axt: Disco-Axt kommt nicht")
	else:
		var gut: float = b.tempo_dmg(b.aexte_von(pn)[0])
		if absf(b.tempo_dmg(disco[0]) / gut - 1.0) > 0.001 or b.name_von(disco[0]) != "Disco-Axt" or not main.funktionen.opaaxt.axt(pn).is_empty():
			f.append("verrückte Axt: Kraft %f statt %f" % [b.tempo_dmg(disco[0]), gut])
		b.req_zerlegen(int(disco[0].id))
		b.req_verbessern(int(disco[0].id), 1.0)
		if b.finde(pn, int(disco[0].id)).is_empty() or int(disco[0].st) != 0:
			f.append("verrückte Axt: lässt sich zerlegen oder schmieden")
	main.prog.beute[pn] = alt
	main.prog["sondertag"] = war
	main.unlocked_zone = zone
	return f + x217.selbsttest()


func bild_da(i: int) -> bool:
	return ResourceLoader.exists("res://icons/sa_%d.png" % (AB + i))
