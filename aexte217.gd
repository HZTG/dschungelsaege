extends Node
## Runde 217: drei Äxte mehr für verrueckt.gd. Wunderkerze (sprüht immer Funken), Meckerliese (beschwert sich) und die selbst bemalte Axt.
## Farben der bemalten: prog.malaxt {Name: [Klinge, Stiel, Griff, Muster, Musterfarbe]}, Farben als Zahl 0xRRGGBB. Gemalt wird am Axt-Malplatz (axtmalplatz.gd).

const BK := preload("res://baukasten.gd")
const FUNKEN := 37             # Modell-Nummern (verrueckt.AB + Platz in der Liste)
const MECKER := 38
const MAL := 39
const MUSTER := ["Ohne", "Streifen", "Punkte", "Herzen", "Sterne", "Blitz", "Blumen", "Gesicht", "Regenbogen"]
const VORGABE := [0x4ea8e8, 0xffd24a, 0xe84a5a, 3, 0xffffff]
const PAUSE := [38.0, 70.0]    # Sekunden zwischen zwei Beschwerden
const STUMM_NACH := 6.0        # so lange nimmt man sie, bevor sie zum ersten Mal meckert
## Anlass -> Sprüche. Der Spieler, der sie hält, sucht aus, alle anderen sehen dasselbe
const SAGT := {
	"hieb": ["Aua! Das war meine Nase!", "Vorsicht, meine Frisur!", "Der Baum hat mir nichts getan!", "Ich habe Rücken. Und du hast Schuld.", "Fester? Nein danke.", "Nimm doch mal deinen Kopf!", "Ich wollte Buttermesser werden.",
		"Schon wieder Holz. Nie gibt es Torte.", "Weißt du überhaupt, wo vorne ist?", "Das kitzelt. Und es nervt."],
	"fall": ["Na endlich. Mein Onkel ist schneller. Der ist ein Löffel.", "Und wer räumt das weg? Ich nicht.", "Applaus für mich, bitte.", "Der ist doch von allein umgefallen!", "Noch einer? Ich kündige.", "Das war Teamarbeit. Ich habe alles gemacht."],
	"steht": ["Stehen wir jetzt hier, oder was?", "Mir ist langweilig. Erzähl was. Nein, doch nicht.", "Kannst du bitte woanders hinatmen?", "Ich zähle bis drei. Eins. Ach, egal.", "Deine Hände sind klebrig. Was war das?"],
	"renn": ["Nicht so wackeln! Mir ist schlecht!", "Haben wir es eilig? Ich nicht.", "Halt! Ich habe meinen Griff vergessen! Ach nein."],
	"regen": ["Ich roste! Merkt das hier keiner?", "Toll. Regen. Und ich ohne Mütze."],
	"nacht": ["Ich habe seit sechs Uhr Feierabend.", "Es ist dunkel. Ich sehe nichts. Du siehst auch schlimm aus."],
}

var main: Node
var stoff: StandardMaterial3D
var netze := {}                # Farben -> Netz
var takt := 0.0
var naechst := STUMM_NACH      # nur für die eigene Meckerliese
var hielt := false
var steht := 0.0
var letzter := ""


# ---------------------------------------------------------------- Farben

func farben(pn: String) -> Array:
	var f = main.prog.get("malaxt", {}).get(pn, [])
	return f if gueltig(f) else VORGABE


static func gueltig(f) -> bool:
	if not f is Array or f.size() != 5:
		return false
	for i in 5:
		if not (f[i] is int or f[i] is float and is_finite(f[i])) or int(f[i]) < 0 or int(f[i]) > (MUSTER.size() - 1 if i == 3 else 0xffffff):
			return false
	return true


func netz(pn: String) -> Mesh:
	return netz_aus(farben(pn))


func netz_aus(f: Array) -> Mesh:
	var k := ",".join(f.map(func(x): return str(int(x))))
	if not netze.has(k):
		if netze.size() > 40:   # beim Ausprobieren kommen viele zusammen
			netze.clear()
		var n := BK.new(7)
		_mal(n, f)
		netze[k] = n.mesh("vx_mal", main.zonen.blick_stoff if main.zonen else null)
	return netze[k]


## Alle Rechner: jemand hat umgemalt, seine Axt sieht sofort neu aus
func neu_bemalt(pn: String) -> void:
	for p in main.players_node.get_children():
		if p.player_name == pn and p.shown_sammel == MAL:
			p.shown_sammel = -99


# ---------------------------------------------------------------- In der Hand

## player.gd: das Werkzeug in der Hand hat gewechselt
func halten(p: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var alt: Array = p.get_meta("w217", [])
	for x in alt:
		if is_instance_valid(x):
			x.queue_free()
	var neu := []
	if p.shown_sammel == FUNKEN:
		for a in [p.sammel, p.vsammel]:
			if a:
				neu.append(_spritzer(a))
	p.set_meta("w217", neu)


func _spritzer(an: Node3D) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.amount = 7 if main.mobile else 18
	f.lifetime = 0.45
	var m := BoxMesh.new()
	m.size = Vector3(0.012, 0.075, 0.012)
	f.mesh = m
	if stoff == null:
		stoff = StandardMaterial3D.new()
		stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stoff.vertex_color_use_as_albedo = true
	f.material_override = stoff
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 0.85), Color(1, 0.8, 0.25), Color(1, 0.35, 0.1)])
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	f.color_ramp = g
	f.particle_flag_align_y = true
	f.direction = Vector3.UP
	f.spread = 180.0
	f.gravity = Vector3(0, -2.5, 0)
	f.initial_velocity_min = 0.7
	f.initial_velocity_max = 1.5
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.05
	f.position = Vector3(0, 0.98, -0.3)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.visibility_range_end = 28.0
	an.add_child(f)
	return f


func hieb(m: int, pos: Vector3, wer: Node) -> void:
	match m:
		FUNKEN:
			main.chips(pos, Color(1.0, 0.85, 0.3), 9)
			main.chips(pos, Color(1.0, 0.5, 0.15), 5)
		MECKER:
			if wer == main.local_player:
				_vielleicht("hieb", 1.0)
		MAL:
			main.chips(pos, Color.hex((int(farben(wer.player_name)[randi() % 3]) << 8) | 255) if wer else Color.WHITE, 7)


func gefallen(m: int, pos: Vector3) -> void:
	match m:
		FUNKEN:   # ein Herz aus Funken über dem Stumpf
			for k in 14:
				var t := TAU * k / 14.0
				get_tree().create_timer(0.03 * k).timeout.connect(func():
					main.chips(pos + Vector3(0.13 * 16.0 * pow(sin(t), 3), 3.4 + 0.13 * (13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)), 0) * Vector3(0.75, 1, 1), Color(1.0, 0.75, 0.25), 5))
			get_tree().create_timer(0.5).timeout.connect(func(): main.play_sfx("feuerwerk", pos, -8.0, 1.5))
		MECKER:
			var lp: Node = main.local_player
			if lp.shown_sammel == MECKER and lp.global_position.distance_to(pos) < 14.0:
				_vielleicht("fall", 1.6)
		MAL:
			for k in 6:
				main.chips(pos + Vector3(0, 0.6 + 0.4 * k, 0), Color.from_hsv(k / 6.0, 0.75, 1.0), 6)


## eilig > 1: dieser Anlass zählt mehr, dann darf sie etwas früher
func _vielleicht(anlass: String, eilig := 1.0) -> void:
	if naechst > 12.0 * (eilig - 1.0) or not main.tutor.fertig() or main.overlay_kind != "":
		return
	naechst = randf_range(PAUSE[0], PAUSE[1])
	var l: Array = SAGT[anlass].filter(func(s): return s != letzter)
	letzter = l.pick_random()
	req_mecker.rpc(anlass, SAGT[anlass].find(letzter))


@rpc("any_peer", "call_local", "unreliable")
func req_mecker(anlass: String, i: int) -> void:
	var p: Node = main._player(main._sender())
	if DisplayServer.get_name() == "headless" or p == null or not SAGT.has(anlass) or i < 0 or i >= SAGT[anlass].size() or p.shown_sammel != MECKER:
		return
	if p != main.local_player and p.global_position.distance_to(main.local_player.global_position) > 22.0:
		return
	var an: Node3D = p.vsammel if p == main.local_player and p.first_person and p.vsammel else p.sammel
	var b: Label3D = an.get_node_or_null("Mecker")
	if b == null:
		b = main.funktionen.blase(an, 1.15)
		b.name = "Mecker"
		b.no_depth_test = true
		an.set_meta("stimme", ["oma", 1.35])
	b.position = Vector3(0, 1.1, -1.05) if an == p.vsammel else Vector3(0, 0.9, -0.7)   # an der Klinge, nicht über dem Kopf und nicht unter der kleinen Karte
	b.text = SAGT[anlass][i]
	b.visible = true
	main.play_sfx("st_hmpf", an.global_position, -9.0, 1.7)
	get_tree().create_timer(3.4).timeout.connect(func():
		if is_instance_valid(b):
			b.visible = false)


func _process(delta: float) -> void:
	takt -= delta
	if takt > 0.0 or main == null or not main.in_game or main.local_player == null:
		return
	takt = 1.0
	var lp: Node = main.local_player
	var da: bool = lp.shown_sammel == MECKER
	if da and not hielt:
		naechst = STUMM_NACH
	hielt = da
	if not da:
		return
	naechst -= 1.0
	var v: float = Vector2(lp.velocity.x, lp.velocity.z).length()
	steht = steht + 1.0 if v < 0.3 and not lp.chopping else 0.0
	if naechst > 0.0:
		return
	var draussen_: bool = main.zone_at(lp.global_position) >= 1
	if main.is_night() and randf() < 0.05:
		_vielleicht("nacht")
	elif draussen_ and main.draussen.klima.zeit() == "regen" and randf() < 0.05:
		_vielleicht("regen")
	elif steht > 25.0:
		steht = 0.0
		_vielleicht("steht")
	elif v > 7.0 and randf() < 0.04:
		_vielleicht("renn")


# ---------------------------------------------------------------- Aussehen

static func c(zahl: int) -> Color:
	return BK.f("%06x" % zahl)


static func bild(n: BK, nm: String) -> void:
	match nm:
		"axt12":   # Wunderkerze: Stiel wie ein Draht, Kopf wie ein Komet
			n.rohr([Vector3(0, -0.14, 0), Vector3(0, 0.3, 0.01), Vector3(0, 0.95, 0)], [0.044, 0.034, 0.036], 7, [BK.f("2b2f6b"), BK.f("3c42a0")])
			for y in [-0.06, 0.04, 0.14]:
				n.rohr([Vector3(0, y, 0), Vector3(0, y + 0.03, 0)], [0.05, 0.05], 7, BK.f("ffc93c"))
			n.scheibe([Vector2(-0.12, 0.76), Vector2(0.18, 0.72), Vector2(0.36, 0.56), Vector2(0.43, 0.8), Vector2(0.36, 1.06), Vector2(0.18, 0.94), Vector2(-0.12, 0.9)], 0.07, BK.f("4a5068"))
			n.scheibe([Vector2(0.35, 0.56), Vector2(0.4, 0.55), Vector2(0.48, 0.8), Vector2(0.4, 1.07), Vector2(0.35, 1.06), Vector2(0.42, 0.8)], 0.05, BK.f("ffe14a", true))
			for i in 9:   # Funkenstern vorn auf dem Kopf, der ist immer hell
				var w := TAU * i / 9.0
				n.rohr([Vector3(0, 0.98, -0.3), Vector3(cos(w) * 0.05, 0.98 + sin(w) * 0.13, -0.3 + cos(w) * 0.13)], [0.016, 0.002], 4, BK.f("fff3b0", true))
			n.kugel(Vector3(0, 0.98, -0.3), 0.045, BK.f("ffffff", true), 7, 4)
			for s in [-1.0, 1.0]:   # ein gemalter Stern auf jeder Seite
				for i in 8:
					var w := TAU * i / 8.0
					var l := 0.15 if i % 2 == 0 else 0.09
					n.tri(Vector3(s * 0.055, 0.82, -0.2) + Vector3(0, sin(w), cos(w)) * l, Vector3(s * 0.055, 0.82, -0.2) + Vector3(0, sin(w + 0.7), cos(w + 0.7)) * 0.03, Vector3(s * 0.055, 0.82, -0.2) + Vector3(0, sin(w - 0.7), cos(w - 0.7)) * 0.03, BK.f("ffc93c", true))
		"axt13":   # Meckerliese: Lockenwickler, Brille, Schmollmund
			n.rohr([Vector3(0, -0.14, 0), Vector3(0, 0.12, 0.012), Vector3(0, 0.5, -0.012), Vector3(0, 0.95, 0)], [0.044, 0.036, 0.036, 0.04], 7, [BK.f("8a4a5a"), BK.f("a85a6c"), BK.f("a85a6c")])
			n.scheibe([Vector2(-0.14, 0.7), Vector2(0.22, 0.64), Vector2(0.38, 0.54), Vector2(0.46, 0.82), Vector2(0.38, 1.1), Vector2(0.22, 1.0), Vector2(-0.14, 0.94)], 0.13, BK.f("b8c4cc"))
			n.scheibe([Vector2(0.37, 0.54), Vector2(0.42, 0.53), Vector2(0.51, 0.82), Vector2(0.42, 1.11), Vector2(0.37, 1.1), Vector2(0.44, 0.82)], 0.09, BK.f("eef4f6"))
			for s in [-1.0, 1.0]:   # auf beiden Seiten ein Gesicht, das genervt schaut
				for z in [-0.08, -0.27]:
					n.kugel(Vector3(s * 0.07, 0.86, z), 0.058, BK.f("fbfbf6"), 8, 4, Vector3(0.35, 1, 1))
					n.kugel(Vector3(s * 0.09, 0.85, z - 0.012), 0.024, BK.f("1b1620"), 6, 4, Vector3(0.4, 1, 1))
					n.kiste(Vector3(s * 0.088, 0.9, z), Vector3(0.02, 0.045, 0.13), BK.f("8a9aa6"), Vector3(0.2 if z > -0.2 else -0.2, 0, 0))   # müde Lider
					n.kiste(Vector3(s * 0.085, 0.965, z), Vector3(0.03, 0.022, 0.12), BK.f("4a2f3a"), Vector3(-0.45 if z > -0.2 else 0.45, 0, 0))
				n.kugel(Vector3(s * 0.085, 0.79, -0.175), 0.032, BK.f("e8909a"), 6, 4, Vector3(0.7, 1.2, 0.9))
				for k in 4:   # Mund nach unten
					var a := PI * (k + 0.5) / 4.0
					n.kiste(Vector3(s * 0.075, 0.685 + sin(a) * 0.035, -0.175 + cos(a) * 0.07), Vector3(0.025, 0.02, 0.045), BK.f("a02838"), Vector3(cos(a) * 0.8, 0, 0))
			for k in 4:   # Lockenwickler
				n.rohr([Vector3(-0.09, 1.0 + 0.012 * k, 0.08 - k * 0.095), Vector3(0.09, 1.0 + 0.012 * k, 0.08 - k * 0.095)], [0.048, 0.048], 8, BK.f(["ff8ac0", "7ad0e8"][k % 2]))
		"axt14":
			_mal(n, VORGABE)


static func _mal(n: BK, f: Array) -> void:
	var kl := c(int(f[0]))
	var mu := c(int(f[4]))
	n.rohr([Vector3(0, 0.1, 0.01), Vector3(0, 0.45, -0.012), Vector3(0, 0.96, 0)], [0.037, 0.036, 0.04], 8, c(int(f[1])))
	n.rohr([Vector3(0, -0.16, 0), Vector3(0, -0.12, 0), Vector3(0, 0.12, 0.01)], [0.05, 0.046, 0.042], 8, c(int(f[2])))
	for y in [-0.08, 0.0, 0.08]:
		n.rohr([Vector3(0, y, 0.004), Vector3(0, y + 0.022, 0.004)], [0.051, 0.051], 8, BK.hell(c(int(f[2])), 0.72))
	n.scheibe([Vector2(-0.13, 0.73), Vector2(0.14, 0.71), Vector2(0.36, 0.53), Vector2(0.45, 0.82), Vector2(0.36, 1.11), Vector2(0.14, 0.95), Vector2(-0.13, 0.93)], 0.09, kl)
	n.scheibe([Vector2(0.35, 0.53), Vector2(0.4, 0.51), Vector2(0.5, 0.82), Vector2(0.4, 1.13), Vector2(0.35, 1.11), Vector2(0.43, 0.82)], 0.06, BK.f("f2f6f8"))
	var m := int(f[3])
	var orte := [Vector2(0.07, 0.83), Vector2(0.2, 0.92), Vector2(0.21, 0.74), Vector2(0.33, 0.83), Vector2(0.33, 1.0), Vector2(0.33, 0.66)]
	for s in [-1.0, 1.0]:
		var x: float = s * 0.049
		match m:
			1:
				for i in 4:
					n.kiste(Vector3(x, 0.82, 0.06 - i * 0.12), Vector3(0.012, 0.2 + 0.09 * i, 0.045), mu)
			2:
				for o in orte:
					n.kugel(Vector3(x, o.y, -o.x), 0.042, mu, 8, 4, Vector3(0.25, 1, 1))
			3:
				for o in orte.slice(0, 4):
					n.scheibe([Vector2(0, -0.055), Vector2(0.055, 0.015), Vector2(0.03, 0.05), Vector2(0, 0.022), Vector2(-0.03, 0.05), Vector2(-0.055, 0.015)].map(func(p): return p + o), 0.012, mu, x)
			4:
				for o in orte.slice(0, 4):
					var p := []
					for k in 10:
						p.append(o + Vector2.UP.rotated(TAU * k / 10.0) * (0.024 if k % 2 else 0.06))
					n.scheibe(p, 0.012, mu, x)
			5:
				n.scheibe([Vector2(0.02, 0.9), Vector2(0.18, 0.92), Vector2(0.17, 0.85)], 0.014, mu, x)
				n.scheibe([Vector2(0.1, 0.84), Vector2(0.19, 0.89), Vector2(0.4, 0.68), Vector2(0.24, 0.79)], 0.014, mu, x)
			6:
				for o in orte.slice(1, 4):
					for k in 5:
						var w := TAU * k / 5.0
						n.kugel(Vector3(x, o.y + sin(w) * 0.035, -o.x + cos(w) * 0.035), 0.026, mu, 6, 3, Vector3(0.3, 1, 1))
					n.kugel(Vector3(x * 1.1, o.y, -o.x), 0.02, BK.f("ffc93c"), 6, 3, Vector3(0.4, 1, 1))
			7:
				for z in [-0.12, -0.27]:
					n.kugel(Vector3(x, 0.88, z), 0.05, BK.f("fbfbf6"), 8, 4, Vector3(0.3, 1, 1))
					n.kugel(Vector3(x * 1.25, 0.875, z - 0.01), 0.022, BK.f("1b1620"), 6, 4, Vector3(0.4, 1, 1))
				for k in 5:
					var a := PI * (k + 0.5) / 5.0
					n.kiste(Vector3(x, 0.78 - sin(a) * 0.05, -0.195 + cos(a) * 0.1), Vector3(0.016, 0.024, 0.05), mu, Vector3(-cos(a) * 0.9, 0, 0))
			8:
				for i in 6:
					n.kiste(Vector3(x, 0.82, 0.09 - i * 0.075), Vector3(0.012, [0.17, 0.18, 0.2, 0.28, 0.38, 0.46][i], 0.072), BK.f(["e84a5a", "ff9a3c", "ffe14a", "5ac85a", "4a9ae8", "9a6bff"][i]))
	if m > 0:   # ein paar Ringe am Stiel dazu
		for i in 3:
			var y := 0.24 + i * 0.14
			n.rohr([Vector3(0, y, 0), Vector3(0, y + 0.035, -0.002)], [0.041, 0.041], 8, mu if m != 8 else BK.f(["e84a5a", "5ac85a", "4a9ae8"][i]))


func selbsttest() -> Array:
	var f := []
	for v in [[], [1, 2, 3], [1, 2, 3, 99, 4], [-1, 2, 3, 1, 4], [1, 2, "a", 1, 4], [1, 2, NAN, 1, 4]]:
		if gueltig(v):
			f.append("malaxt nimmt %s" % [v])
	for m in MUSTER.size():
		var b := netz_aus([0xff0000, 0x00ff00, 0x0000ff, m, 0x123456]).get_aabb()
		if b.size.length() > 2.2 or b.end.y < 0.85:
			f.append("malaxt Muster %d: %s" % [m, b])
	if netz_aus(VORGABE) != netz_aus(VORGABE.duplicate()):
		f.append("malaxt baut zweimal")
	return f
