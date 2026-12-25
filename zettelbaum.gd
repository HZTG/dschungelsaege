extends "res://waldding.gd"
## Update 168 "Der Baum mit tausend Zetteln": in Zone 3 steht ein breiter Baum, an dem 1000 bunte Zettel an Schnüren im Wind wehen.
## Vorne hängen drei große Wünsche, alle fünf Nächte im Camp kommen neue. Man bringt etwas hin oder tut es im Wald, dann wird der Zettel golden.
## Stand: prog.wn.zettel {"tag": Datum, "w": [[Nummer in WUNSCH, Stand, fertig 0/1]], "zahl": erfüllte Wünsche, "voll": Lohn dieser Wünsche, "dank": gefeierte Stufen aus DANK}

const FIG := preload("res://figuren.gd")
const ZONE := 3
const HOCH := 9.0             # so hoch ist die Krone
const R := 6.2
const LOHN := 9.0
## So viele erfüllte Wünsche, dann sagen die Leute Danke: [Wünsche, Lohn, was der Baum dafür bekommt, Meldung]
const DANK := [
	[5, 20.0, "Bunte Laternen", "Zum Dank hängen jetzt bunte Laternen im Zettelbaum. Abends leuchten sie."],
	[15, 30.0, "Viele Wimpel", "Zum Dank schmücken jetzt bunte Wimpel den Zettelbaum."],
	[30, 45.0, "Ein goldener Stern", "Zum Dank leuchtet jetzt ein goldener Stern über dem Zettelbaum."]]
const GAESTE := [["holz", 2, "Hut_saeger", "Danke, mein Boot schwimmt wieder!"], ["holz", 5, "Hut_pflanzer", "Danke, mein Ofen ist wieder warm!"], ["affe", 0, "", "Danke für die Bananen!"]]
const SCHNUERE := 125
const JE := 8
const GROSSE := [Vector3(-1.7, 1.75, -3.5), Vector3(0.0, 1.6, -3.8), Vector3(1.7, 1.75, -3.5)]
## [Art, Menge, Text, wer]
const WUNSCH := [
	["holz", 12, "Mein Boot hat ein Loch. Ich brauche %d Stämme.", "Käpten Knut"],
	["holz", 20, "Mein Ofen ist kalt. Bitte bringt mir %d Stämme.", "Oma Hilde"],
	["harz", 3, "Mein Schuh klappert. Mit %d Harz klebt er wieder.", "Wanderer Willi"],
	["banane", 2, "Ich habe einem Affen %d Bananen versprochen. Dann habe ich sie selbst gegessen.", "Bodo"],
	["baum", 25, "Ich höre so gern Bäume fallen. Fällt bitte %d Stück.", "Der alte Förster"],
	["nacht", 8, "Wenn es still ist, kann ich nicht schlafen. Fällt bitte nachts %d Bäume.", "Schlaflose Susi"],
	["dick", 5, "Ich wette, ihr schafft keine %d dicken Bäume.", "Angeber Arno"],
	["foto_affe", 1, "Meine Tochter glaubt mir nicht, dass es hier Affen gibt. Macht bitte %d Foto von einem Affen.", "Papa Paul"],
	["foto_kapi", 1, "Ich vermisse die Kapis so sehr. Macht bitte %d Foto von einem Kapi.", "Tante Trude"],
	["foto_baum", 1, "In der Stadt gibt es keine Bäume. Macht bitte %d Foto von einem Baum.", "Stadtkind Stella"]]
const SPASS := ["Ich wünsche mir, dass mein Bruder aufhört zu singen.", "Ich wünsche mir einen Zettel, der länger ist als di",
	"Bitte mach, dass Montag abgeschafft wird.", "Ich wünsche mir, dass die Suppe wieder schmeckt wie früher.", "Ich war hier. Mehr wollte ich gar nicht.",
	"Ich wünsche mir größere Taschen. Und kleinere Steine.", "Lieber Baum, dein linker Ast hängt. Wollte ich nur sagen.", "Ich wünsche mir, dass der Affe mir meinen Hut zurückgibt.",
	"Ich wünsche mir gar nichts. Mir geht es gut.", "Wer das liest, hat gute Augen.", "Ich suche meinen Esel. Er hört auf Heinz. Oder auch nicht.", "Ich wünsche allen, die hier vorbeikommen, trockene Socken."]
const PAPIER := "shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
varying vec4 farbe;
uniform float tag = 1.0;
void vertex() {
	farbe = INSTANCE_CUSTOM;
	vec3 o = MODEL_MATRIX[3].xyz;
	float w = TIME * (1.1 + farbe.a * 0.5) + o.x * 0.6 + o.z * 0.4;
	float tief = 5.6 - o.y;
	VERTEX.x += sin(w) * 0.05 * tief + sin(w * 3.1 + UV.y * 2.0) * 0.05 * UV.y;
	VERTEX.z += cos(w * 0.8) * 0.04 * tief + sin(w * 2.3) * 0.09 * UV.y;
}
void fragment() {
	float zeile = step(0.5, fract(UV.y * 5.0)) * step(0.14, UV.x) * step(UV.x, 0.6 + 0.3 * fract(floor(UV.y * 5.0) * 0.37 + farbe.a)) * step(0.16, UV.y) * step(UV.y, 0.88);
	ALBEDO = farbe.rgb * mix(1.0, 0.45, zeile);
	EMISSION = farbe.rgb * mix(0.10, 0.16, tag);
}"

var node: Node3D
var stoff: ShaderMaterial
var schilder: Array = []     # [Papier-Material, Label]
var spass := 0
var gemeldet := false
var papier: MultiMesh         # die kleinen Zettel, für jeden erfüllten Wunsch werden drei golden
var gaeste: Array = []       # sagen gerade Danke
var gast_t := 0.0


func xf() -> Transform3D:
	var o: Dictionary = n.platz(ZONE, R)
	return Transform3D(Basis(Vector3.UP, o.ry), o.p)


func wuensche() -> Array:
	return main.prog.get("wn", {}).get(id, {}).get("w", [])


func takt(an: bool) -> void:
	if an and multiplayer.is_server():
		if main.funktionen.naechte(str(fach().get("tag", ""))) == 0:
			_neuer_tag()
		_dank_pruefen()
	var vorher := node
	node = ort_knoten(node, xf(), an, _bauen)
	if node == null:
		return
	if node != vorher:
		_zeigen()
	stoff.set_shader_parameter("tag", 0.0 if main.is_night() else 1.0)
	if not gemeldet and not headless and main._flat(ich()).distance_to(xf().origin) < 22.0:
		gemeldet = true
		if int(main.prog.get("wn", {}).get(id, {}).get("zahl", 0)) == 0:
			main.notify_local("An diesem Baum hängen tausend Wünsche. Schau dir die drei großen Zettel an.")


## Host: genug Wünsche erfüllt? Gefeiert wird erst, wenn jemand am Baum steht und es sieht
func _dank_pruefen() -> void:
	var st := int(fach().get("dank", 0))
	if st >= DANK.size() or int(fach().get("zahl", 0)) < DANK[st][0] or not main.players_node.get_children().any(func(p): return main._flat(p.global_position).distance_to(xf().origin) < 16.0):
		return
	fach()["dank"] = st + 1
	main.notify.rpc("Ihr habt %d Wünsche erfüllt! +%s Geld" % [DANK[st][0], main.fmt(n.lohn(DANK[st][1]))])
	_melden()
	alle("fest", [st])


func _neuer_tag() -> void:
	var a := range(WUNSCH.size())
	a.shuffle()
	var w := wuensche().filter(func(e): return int(e[1]) > 0 and int(e[2]) == 0)  # Angefangenes bleibt hängen
	for i in a:
		if w.size() < 3 and not w.any(func(e): return str(WUNSCH[e[0]][0]).left(4) == str(WUNSCH[i][0]).left(4)):  # nie zweimal dieselbe Art
			w.append([i, 0, 0])
	fach()["w"] = w
	fach()["tag"] = main.funktionen.camp_tag()
	fach()["voll"] = main.funktionen.tageslohn("zettel")
	_melden()


func _melden() -> void:
	n.melden()
	alle("neu")


# ---------------------------------------------------------------- Bild

func _bauen(k: Node3D) -> void:
	teil("ZettelBaum", k)
	rohr(1.3, 5.4, k)
	teil("ZettelPult", k, Vector3(3.6, 0, -2.4), -0.6)
	var sh := Shader.new()
	sh.code = PAPIER
	stoff = ShaderMaterial.new()
	stoff.shader = sh
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(0.21, 0.27)
	mm.mesh = q
	mm.instance_count = SCHNUERE * JE
	papier = mm
	var faden := MultiMesh.new()
	faden.transform_format = MultiMesh.TRANSFORM_3D
	var fb := BoxMesh.new()
	fb.size = Vector3(0.018, 1.0, 0.018)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.72, 0.6, 0.4)
	fb.material = fm
	faden.mesh = fb
	faden.instance_count = SCHNUERE
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000
	var farben := [Color(0.98, 0.94, 0.82), Color(1.0, 0.86, 0.5), Color(0.98, 0.7, 0.62), Color(0.7, 0.88, 0.92), Color(0.78, 0.9, 0.62), Color(0.9, 0.78, 0.95)]
	for s in SCHNUERE:
		var a := s * 2.39996
		var r := lerpf(1.7, 5.7, sqrt((s + 0.5) / SCHNUERE))
		var oben := 5.75 - 0.05 * r
		var lang := rng.randf_range(1.6, 3.0)
		var o := Vector3(cos(a) * r, oben, sin(a) * r)
		faden.set_instance_transform(s, Transform3D(Basis.from_scale(Vector3(1, lang, 1)), o - Vector3(0, lang * 0.5, 0)))
		for i in JE:
			var c: Color = farben[rng.randi() % farben.size()]
			mm.set_instance_transform(s * JE + i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)), o - Vector3(0, lang * (i + 1.0) / JE, 0)))
			mm.set_instance_custom_data(s * JE + i, Color(c.r, c.g, c.b, rng.randf()))
	for e in [[mm, stoff], [faden, null]]:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = e[0]
		if e[1]:
			mi.material_override = e[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 110.0
		k.add_child(mi)
	_schmuck(k)
	schilder = []
	for i in 3:
		var p := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, 1.15, 0.03)
		p.mesh = bm
		var m := StandardMaterial3D.new()
		p.material_override = m
		p.position = GROSSE[i]
		p.rotation.y = -GROSSE[i].x * 0.12
		k.add_child(p)
		for sx in [-0.4, 0.4]:
			var f := MeshInstance3D.new()
			f.mesh = fb
			f.scale.y = 5.2 - GROSSE[i].y - 0.5
			f.position = Vector3(sx, 0.56 + f.scale.y * 0.5, 0)
			p.add_child(f)
		var l := Label3D.new()
		l.set_meta("schrift_frei", true)
		l.font = main.font_bold
		l.font_size = 40
		l.outline_size = 0
		l.pixel_size = 0.0021
		l.width = 430
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.modulate = Color(0.25, 0.14, 0.06)
		l.position = Vector3(0, 0, -0.02)
		l.rotation.y = PI
		l.visibility_range_end = 25.0
		p.add_child(l)
		schilder.append([m, l])


## Was die Leute zum Dank aufgehängt haben (DANK), jede Stufe ein eigener Knoten
func _schmuck(k: Node3D) -> void:
	var farben := [Color(1.0, 0.72, 0.25), Color(1.0, 0.45, 0.35), Color(0.45, 0.85, 1.0), Color(0.6, 0.95, 0.45)]
	var stoffe := []
	for c in farben:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.9
		stoffe.append(m)
	for s in DANK.size():
		var g := Node3D.new()
		g.name = "Dank%d" % s
		g.visible = false
		k.add_child(g)
	var kugel := SphereMesh.new()
	kugel.radius = 0.2
	kugel.height = 0.46
	kugel.radial_segments = 7
	kugel.rings = 3
	var wimpel := PrismMesh.new()
	wimpel.size = Vector3(0.36, 0.46, 0.03)
	for i in 14:  # Laternen im Kreis unter der Krone
		var w := i * TAU / 14.0
		_ding(k.get_node("Dank0"), kugel, stoffe[i % 4], Vector3(sin(w) * 4.9, 3.55 + 0.35 * sin(w * 3.0), cos(w) * 4.9), Vector3.ZERO)
	for i in 40:  # Wimpel weiter innen, in Bögen
		var w := i * TAU / 40.0
		_ding(k.get_node("Dank1"), wimpel, stoffe[i % 4], Vector3(sin(w) * 3.4, 4.35 - 0.3 * absf(sin(w * 4.0)), cos(w) * 3.4), Vector3(PI, w, 0))
	if not headless:
		for w in [0.6, 2.7, 4.8]:
			licht(k.get_node("Dank0"), Vector3(sin(w) * 4.4, 3.0, cos(w) * 4.4), Color(1.0, 0.75, 0.4), 6.0, 1.1)
	var stern := main.funktionen.teil(k.get_node("Dank2"), "band7", "SternAn", Vector3(0, HOCH + 1.1, 0), 0.0, 3.2) as MeshInstance3D
	stern.visibility_range_end = 400.0  # von weitem zu sehen
	licht(k.get_node("Dank2"), Vector3(0, HOCH + 1.1, 0), Color(1.0, 0.8, 0.35), 10.0, 1.6)


func _ding(eltern: Node3D, mesh: Mesh, stoff_: Material, p: Vector3, dreh: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = stoff_
	mi.position = p
	mi.rotation = dreh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 90.0
	eltern.add_child(mi)


## Drei Leute vom Baum kommen vorbei, klatschen und sagen Danke
func _gaeste_kommen(st: int) -> void:
	_gaeste_weg()
	gast_t = 14.0
	for i in GAESTE.size():
		var g: Array = GAESTE[i]
		var f := FIG.bauen(main, node, g[0], Vector3([-3.4, 3.2, 0.4][i], 0, [-4.6, -4.9, -6.2][i]), PI + [0.5, -0.5, 0.0][i], g[1], g[2])
		main.chips(f.n.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.9, 0.5), 12)
		gaeste.append(f)
		main.funktionen.karaoke.sagt(f, 2.4, g[3], 9.0)
	for i in 4:
		get_tree().create_timer(i * 1.4).timeout.connect(func():
			main._firework_launch(xf() * Vector3([-8.0, 8.0, -5.0, 6.0][i], 0.5, 6.0)))
	main.confetti_at(xf() * Vector3(0, 3.0, -5.0))
	main.play_fanfare()
	main.notify_local(DANK[st][3])


func _gaeste_weg() -> void:
	for f in gaeste:
		if is_instance_valid(f.n):
			main.chips(f.n.global_position + Vector3(0, 0.8, 0), Color(0.6, 0.45, 0.3), 8)
			f.n.queue_free()
	gaeste = []


func bild(delta: float) -> void:
	if gaeste.is_empty():
		return
	gast_t -= delta
	if gast_t <= 0.0 or node == null:
		_gaeste_weg()
		return
	for i in gaeste.size():
		var f: Dictionary = gaeste[i]
		var s := sin(gast_t * 9.0 + i)
		f.k.position.y = absf(s) * 0.18
		f.arm_l.rotation = Vector3(1.6, 0, 0.25 * s)
		f.arm_r.rotation = Vector3(1.6, 0, -0.25 * s)


func _zeigen() -> void:
	if node == null or headless:
		return
	var zahl := int(main.prog.get("wn", {}).get(id, {}).get("zahl", 0))
	for i in mini(zahl * 3, papier.instance_count):  # quer durch den Baum verteilt
		papier.set_instance_custom_data(i * 317 % papier.instance_count, Color(1.0, 0.78, 0.16, 0.5))
	for s in DANK.size():
		node.get_node("Dank%d" % s).visible = int(main.prog.get("wn", {}).get(id, {}).get("dank", 0)) > s
	var w := wuensche()
	for i in mini(3, w.size()):
		var e: Array = WUNSCH[int(w[i][0])]
		var fertig := int(w[i][2]) == 1
		schilder[i][0].albedo_color = Color(1.0, 0.8, 0.3) if fertig else Color(0.98, 0.93, 0.8)
		schilder[i][1].text = tr("Danke!") + "\n\n" + str(e[3]) if fertig else tr(e[2]) % e[1] + "\n\n" + str(e[3])


# ---------------------------------------------------------------- Zählen (Host)

func baum(_s: int, idx: int) -> void:
	_plus("baum", 1)
	if main.is_night():
		_plus("nacht", 1)
	if main.t_size[idx] == 2:
		_plus("dick", 1)


func ereignis(_s: int, art: String) -> void:
	if art.begins_with("foto_"):
		_plus(art, 1)


func _plus(art: String, m: int) -> void:
	for e in wuensche():
		var w: Array = WUNSCH[int(e[0])]
		if w[0] == art and int(e[1]) < int(w[1]) and int(e[2]) == 0:
			e[1] = int(e[1]) + m
			if int(e[1]) >= int(w[1]):
				main.notify.rpc("Ein Wunsch vom Zettelbaum ist erfüllt. Hol dir dort deinen Dank ab.")
				_melden()


func bitte(s: int, _was: String, i: int) -> void:
	var w := wuensche()
	if i < 0 or i >= w.size() or int(w[i][2]) == 1 or not bei(s, xf().origin, R + 4.0):
		return
	var e: Array = WUNSCH[int(w[i][0])]
	var fehlt: int = int(e[1]) - int(w[i][1])
	var geld := 0.0
	if e[0] == "holz":
		var l: Array = main.carry_list.get(s, []).duplicate()
		var nimm := mini(fehlt, l.size())
		for k in nimm:
			geld += float(l.pop_back()[1]) * main.mill_mult()  # das Holz selbst wird normal bezahlt
		if nimm > 0:
			main._set_carry_list(s, l)
		w[i][1] = int(w[i][1]) + nimm
	elif e[0] in ["harz", "banane"]:
		var hat: int = main.inv.get(s, {}).get(e[0], 0)
		var nimm := mini(fehlt, hat)
		if nimm > 0:
			main._give(s, e[0], -nimm)
		w[i][1] = int(w[i][1]) + nimm
	main.money += geld
	if int(w[i][1]) >= int(e[1]):
		w[i][2] = 1
		fach()["zahl"] = int(fach().get("zahl", 0)) + 1
		main.notify.rpc("%s hat einen Wunsch erfüllt! +%s Geld" % [main._pname(s), main.fmt(geld + n.lohn(LOHN * float(fach().get("voll", 1.0))))])
		alle("danke", [i])
	elif int(w[i][1]) == int(e[1]) - fehlt:
		main._tell(s, "Dafür hast du noch nicht das Richtige dabei.")
		return
	_melden()


func fx(was: String, dat: Array) -> void:
	if headless:
		return
	if was == "fest" and node:
		_gaeste_kommen(dat[0])
	if was == "danke" and node:
		ton("perfekt", xf().origin, 0.0, 1.1)
		main.chips(xf() * (GROSSE[dat[0]] + Vector3(0, 0.3, 0)), Color(1.0, 0.85, 0.35), 30)
	_zeigen()
	if main.overlay_kind == "wn_zettel":
		main._fill_overlay()


# ---------------------------------------------------------------- [E]

func target() -> Array:
	if node == null:
		return []
	for p in GROSSE + [Vector3(0, 1.4, -1.2), Vector3(3.6, 1.0, -2.4)]:
		if n.d.schaut(xf() * p, 5.0, 0.86):
			return [0]
	return []


func prompt(_t: Array) -> String:
	return "[E] Wünsche lesen"


func use(_t: Array) -> void:
	spass = randi() % SPASS.size()
	main.open_overlay("wn_zettel")


func fenster(ob: Node) -> void:
	main.overlay_title.text = "ZETTELBAUM"
	var gs: Node = main.guistil
	var w := wuensche()
	var st := int(main.prog.get("wn", {}).get(id, {}).get("dank", 0))
	var zahl := int(main.prog.get("wn", {}).get(id, {}).get("zahl", 0))
	var ka: PanelContainer = gs.kachel(ob, "f_pokal", gs.GOLD, "Ihr habt schon %d Wünsche erfüllt" % zahl if zahl != 1 else "Ihr habt schon einen Wunsch erfüllt", "Neue Wünsche kommen nach fünf Nächten im Camp.", [])
	if st < DANK.size():
		gs.balken(gs.spalte(ka), mini(zahl, DANK[st][0]), DANK[st][0], tr("Nächster Dank:") + " " + tr(DANK[st][2]) + "   %d / %d" % [mini(zahl, DANK[st][0]), DANK[st][0]])
	for i in w.size():
		var e: Array = WUNSCH[int(w[i][0])]
		var fertig := int(w[i][2]) == 1
		var voll := int(w[i][1]) >= int(e[1])
		var kn := []
		if not fertig and (voll or e[0] in ["holz", "harz", "banane"]):
			kn = [["Dank abholen" if voll else "Abgeben", true, func(): will("geben", i)]]
		gs.kachel(ob, "f_brief", gs.GOLD, str(e[3]), (tr("Danke! Der Wunsch ist erfüllt.") if fertig else tr(e[2]) % e[1] + "\n" + tr("Geschafft: %d von %d") % [mini(int(w[i][1]), int(e[1])), e[1]]), kn, "card_max" if fertig else "card")
	gs.kachel(ob, "", gs.GOLD, "Und noch ein kleiner Zettel", "\"%s\"" % tr(SPASS[spass]), [["Noch einen lesen", true, func():
		spass = (spass + 1) % SPASS.size()
		main._fill_overlay()]])


func spuerbar() -> Array:
	return [xf().origin] if da() and int(main.prog.get("wn", {}).get(id, {}).get("zahl", 0)) == 0 else []


func selbsttest() -> Array:
	var f := []
	var o: Dictionary = n.platz(ZONE, R)
	if n.enge(ZONE, R) < 0.0 or main.zone_at(o.p) != ZONE:
		f.append("zettel platz %.1f" % n.enge(ZONE, R))
	fach().erase("w")
	_neuer_tag()
	if wuensche().size() != 3:
		f.append("zettel drei Wünsche")
	fach()["w"] = [[4, 7, 0], [0, 12, 1], [2, 0, 0]]
	_neuer_tag()
	if wuensche().size() != 3 or wuensche()[0] != [4, 7, 0]:
		f.append("zettel Angefangenes bleibt %s" % str(wuensche()))
	fach()["zahl"] = 0
	fach()["dank"] = 0
	fach()["w"] = [[0, 0, 0], [4, 24, 0], [2, 0, 0]]
	var alt: Vector3 = ich()
	var trag: Array = main.carry_list.get(1, []).duplicate()
	main.local_player.global_position = xf() * Vector3(0, 0.5, -4.5)
	main._set_carry_list(1, [[3, 5.0], [3, 5.0]])
	bitte(1, "geben", 0)
	if int(wuensche()[0][1]) != 2 or not main.carry_list[1].is_empty():
		f.append("zettel holz")
	bitte(1, "geben", 1)
	if int(wuensche()[1][2]) != 0:
		f.append("zettel zu früh")
	ereignis(1, "foto_affe")
	_plus("baum", 1)
	var g0: float = main.money
	bitte(1, "geben", 1)
	bitte(1, "geben", 1)
	if int(wuensche()[1][2]) != 1 or main.money <= g0 or int(fach().zahl) != 1:
		f.append("zettel dank")
	main.inv[1] = {"harz": 5}
	bitte(1, "geben", 2)
	if int(main.inv[1].harz) != 2 or int(wuensche()[2][2]) != 1:
		f.append("zettel harz %s" % str(main.inv[1]))
	fach()["zahl"] = 5
	var g1: float = main.money
	_dank_pruefen()
	var g2: float = main.money
	_dank_pruefen()
	if int(fach().dank) != 1 or g2 <= g1 or main.money != g2:
		f.append("zettel Dank %s" % str(fach()))
	main._set_carry_list(1, trag)
	main.local_player.global_position = alt
	return f


func bilder() -> Array:
	var hin := func(von: Vector3, nach: Vector3, neig: float) -> void:
		main._pose(xf() * von, xf() * nach, neig)
		await get_tree().create_timer(3.0).timeout
		fach()["w"] = [[0, 4, 0], [7, 0, 0], [5, 8, 1]]
		_zeigen()
		main._pose(xf() * von, xf() * nach, neig)
	return [["baum", func(): await hin.call(Vector3(2.5, 0, -11.5), Vector3(0, 0, 0), 0.16)],
		["nah", func(): await hin.call(Vector3(0.6, 0, -6.6), Vector3(0, 0, 0), 0.05)],
		["fenster", func():
			await hin.call(Vector3(0.6, 0, -6.6), Vector3(0, 0, 0), 0.05)
			main.open_overlay("wn_zettel")],
		["dank", func():
			main.open_overlay("")
			main.day_time = 0.8
			fach()["zahl"] = 31
			fach()["dank"] = 3
			await hin.call(Vector3(3.5, 0, -14.0), Vector3(0, 0, 0), 0.24)
			_gaeste_kommen(2)
			await get_tree().create_timer(1.1).timeout]]
