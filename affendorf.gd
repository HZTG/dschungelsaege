extends Node
## Update 163 Das Affen-Dorf beim Affen-König (Zone 4): Affen mit Namen, denen man nacheinander hilft. Danach sind sie Freunde.
## - Balduins Baumhaus ist eingestürzt: Holz bringen, die Affen bauen es sichtbar (und schief) wieder auf.
## - Krümel, der Kleinste, hat sich verlaufen: den Bananenschalen nach, auf die Schultern nehmen, zu Mama Mimi bringen.
## - Hinz und Kunz zerren an einem Hut: im Versteck liegt ein zweiter.
## - Versteck: Trudi gräbt im Diebesgut und tauscht einen Quatsch-Hut gegen eine Banane. Acht Stück stehen im Regal.
## - Das schiefe Affen-Camp wächst mit eurem Camp (LAGER). Theater: affentheater.gd, Affen im Wald und Krümel: affenbande.gd.
## Host entscheidet (req_*). Daten: main.prog.affendorf {q: 0..3, holz, quatsch: [ids], hut: [stil, von, affe], baby, tat, gestern}

const Figuren := preload("res://figuren.gd")
const ORT := Vector3(157, 0, 371)
const RADIUS := 12.5
const DREH := 0.5                         # Vorderseite (-Z) zum Thron und zum Waldweg
const GLB := "res://models/affendorf.glb"
const AB_ZONE := 4
const HOLZ_N := 8
const PLATZ := AABB(Vector3(-11.5, 0.1, -11.0), Vector3(23.0, 5.5, 22.5))
const VERSTECK := Vector3(0, 0, 7.4)
const BAUM := Vector3(-7.6, 0, 1.4)
const BEUTE := Vector3(1.25, 0, 8.0)
const STREIT := Vector3(-2.7, 0, -3.0)
const REGAL := Vector3(6.4, 0, 6.7)
const MAMA := Vector3(-1.5, 0, 6.2)
const KRUEMEL := Vector3(-0.2, 0, 5.2)
const TAUSCH_TAG := 4                     # so oft tauscht Trudi am Tag mit einem Spieler
const HUT_ZEIT := 600.0
## [Modell, Ort, Drehung, ab Zone, was Balduin dazu sagt]
const LAGER := [["Lager0", Vector3(-0.2, 0, 0.6), 0.0, 4, ""], ["Lager1", Vector3(-5.6, 0, -6.6), 0.25, 6, "Ihr habt einen Laden? Wir auch! Es gibt Bananen."],
	["Lager2", Vector3(5.0, 0, -7.0), -0.3, 8, "Unsere Säge hat keine Zähne. Dafür ist sie sicher."], ["Lager3", Vector3(-9.4, 0, -3.6), -1.0, 11, "Von unserem Turm sieht man fast über den Zaun!"],
	["Lager4", Vector3(9.4, 0, -4.2), 0.9, 14, "Eine Mühle! Wir wissen nicht, wozu. Sie dreht sich."], ["Lager5", Vector3(0.2, 0, -8.6), 0.0, 18, "Das Denkmal seid ihr. Gut getroffen, oder?"]]
const QUATSCH := ["Nudelsieb", "Blumentopf", "Gummistiefel", "Eimer", "Lampenschirm", "Vogelhaus", "Pömpel", "Fisch"]
const WITZ := ["Hält dicht. Fast.", "Bitte einmal am Tag gießen.", "Der linke. Der rechte ist noch in Benutzung.", "Für schlechtes Wetter und gute Laune.",
	"Damit dir ein Licht aufgeht!", "Der Vogel wohnt noch drin. Sei nett.", "Frag nicht, wo der herkommt.", "Ganz frisch. Von letzter Woche."]
const TIPPS := [
	"Tipp: Gleich neben dem Affen-König liegt das Affen-Dorf. Dort ist ein Baumhaus eingestürzt. Bring Balduin Holz.",
	"Tipp: Hilfst du den Affen, werden viele von ihnen deine Freunde. Sie winken dir dann im Wald zu. Klauen tun sie trotzdem.",
	"Tipp: Trudi im Affen-Versteck tauscht eine Banane gegen etwas viel Lustigeres. Du trägst es dann auf dem Kopf.",
	"Tipp: Läute die Glocke am Affen-Theater. Die Affen spielen vor, was ihr gestern gemacht habt.",
]

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var node: Node3D
var figur := {}            # Name -> {f, home, ry, freude, sagt}
var teile: Array = []      # vier Bauteile vom Baumhaus
var truemmer: Node3D
var lager: Array = []
var beuten: Array = []
var regal: Array = []
var wiegen: Array = []
var rad: Node3D
var fluegel: Node3D
var streit_hut: Node3D
var zweiter_hut: Node3D
var spur: MultiMeshInstance3D
var versteckt: Node3D      # Hackklotz, auf dem Krümel sitzt
var stufe_da := -1
var q_da := -1
var holz_da := 0
var quatsch_da := -1
var traeger := 0           # Peer, der Krümel gerade auf den Schultern trägt (nur während der Suche)
var hut_traeger := 0       # Peer mit dem zweiten Hut in der Hand
var koepfe := {}           # Peer -> [Quatsch, bis (Host), Node3D]
var host_t := 0.0
var wein_t := 4.0
var grab_t := 0.0
var wach := false


func st() -> Dictionary:
	return main.prog.get("affendorf", {})


func daten() -> Dictionary:
	if typeof(main.prog.get("affendorf")) != TYPE_DICTIONARY:
		main.prog["affendorf"] = {}
	return main.prog.affendorf


## 0 Baumhaus kaputt, 1 Krümel fehlt, 2 Streit um den Hut, 3 alle sind Freunde
func q() -> int:
	return clampi(int(st().get("q", 0)), 0, 3)


func offen() -> bool:
	return int(main.unlocked_zone) >= AB_ZONE


func w(p: Vector3) -> Vector3:
	return ORT + Basis(Vector3.UP, DREH) * p


static func frei(p: Vector3, r := 0.0) -> bool:
	return Vector2(p.x - ORT.x, p.z - ORT.z).length() < RADIUS + 0.8 + r


## Hier sitzt der verlaufene Krümel: ein Stück weiter außen im Wald der Zone, abseits vom Weg
var _krumm := Vector3.INF
func verlaufen() -> Vector3:
	if _krumm == Vector3.INF:
		_krumm = w(Vector3(0, 0, 34))
		main._zm("vk0")
		var s = main.draussen.spaet
		for z in s.DINGE:
			s.ort(z)
			main._zm("vk ding %d" % z)
		main.draussen.wald.tor.kreise()
		main._zm("vk tor")
		main.draussen.wald.ausguck.kreise()
		main._zm("vk ausguck")
		s.opa.kreise()
		main._zm("vk opa")
		s.nest.kreise()
		main._zm("vk nest")
		s.dinge[6].ziel_orte()
		main._zm("vk ziel6")
		s.wald_orte()
		main._zm("vk waldorte")
		main.draussen.bahn.kreise()
		main._zm("vk bahn")
		main.draussen.ecken.plaetze()
		main._zm("vk ecken")
		main.draussen.verborgen.plaetze()
		main._zm("vk verborgen")
		for k in 40:
			var a := 0.55 + 0.045 * k
			var p: Vector3 = main._at_q(main.trail_angle(0, 170.0) + a, 181.0)
			p.y = 0.0
			if main._on_trail(p, 5.0) or main._near_lichtung(p, 9.0) or main.draussen.frei_halten(p) or not main.zonen.frei(p, 3.0, false, 4, Vector2i(999999, 0)):
				continue
			_krumm = p
			break
	return _krumm


# ---------------------------------------------------------------- Bauen

func teil(parent: Node3D, name: String, pos := Vector3.ZERO, ry := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, name)
	mi.position = pos + Basis(Vector3.UP, ry) * main.glb_pos(GLB, name)
	mi.rotation.y = ry
	mi.visibility_range_end = 120.0
	parent.add_child(mi)
	return mi


## Affe mit Namen: hut >= 0 aus look.glb, k = Größe
func affe(name: String, pos: Vector3, ry: float, hut := -1, k := 1.0, parent: Node3D = null) -> Dictionary:
	var f := Figuren.bauen(main, parent if parent else node, "affe", pos, ry)
	(f.n as Node3D).scale = Vector3.ONE * k
	if hut >= 0:
		f["hut"] = hut_auf(f.kopf, main.glb_mesh("res://models/look.glb", "Hut%d" % hut))
	f["sagt"] = fk.blase(f.n, 2.15)
	(f.sagt as Label3D).scale = Vector3.ONE / k
	main._label(name, Vector3(0, 2.0, 0), f.n, 30)
	var d := {"f": f, "home": pos, "ry": ry, "freude": 0.0, "name": name, "phase": randf() * TAU}
	return d


func hut_auf(kopf: Node3D, mesh: Mesh) -> MeshInstance3D:
	var h := MeshInstance3D.new()
	h.mesh = mesh
	h.position = Vector3(0, 0.45, 0)
	h.scale = Vector3.ONE * 1.35
	h.rotation.z = 0.12
	kopf.add_child(h)
	return h


func bauen() -> void:
	node = Node3D.new()
	main._zm("affendorf 149")
	node.name = "AffenDorf"
	main._zm("affendorf 150")
	node.set_meta("fest", true)  # bleibt immer stehen: netze.gd darf es auch außerhalb des Camps verschmelzen
	main._zm("affendorf 151")
	node.position = ORT
	main._zm("affendorf 152")
	node.rotation.y = DREH
	main._zm("affendorf 153")
	main.add_child(node)
	main._zm("affendorf 154")
	teil(node, "Versteck", VERSTECK)
	main._zm("affendorf 155")
	teil(node, "VersteckDach", VERSTECK)
	main._zm("affendorf 156")
	teil(node, "Unordnung", VERSTECK + Vector3(0, 0.07, -0.2))
	main._zm("affendorf 157")
	for i in 3:
		beuten.append(teil(node, "Beute%d" % i, BEUTE + Vector3(0, 0.06, 0.35 * i), -0.25))
	for i in 2:
		wiegen.append(teil(node, "Wiege", Vector3(-1.75 + 0.15 * i, 0.06, 7.5 + 0.95 * i), 0.25 - 0.5 * i))
		var bk := MeshInstance3D.new()  # ein Baby schläft: nur der Kopf mit Mütze schaut raus
		bk.mesh = main.glb_mesh(Figuren.AFFE, "AffeKopf")
		bk.scale = Vector3.ONE * 0.5
		bk.position = Vector3(0.24, 0.4, 0)
		bk.rotation = Vector3(PI / 2 - 0.35, PI / 2, 0)
		wiegen[i].add_child(bk)
		hut_auf(bk, main.glb_mesh(GLB, "BabyMuetze")).position.y = 0.4
	teil(node, "Leine", Vector3(-0.3, 0.05, 9.2))
	main._zm("affendorf 169")
	teil(node, "BaumhausBaum", BAUM, -PI / 2)
	main._zm("affendorf 170")
	truemmer = teil(node, "BaumhausKaputt", BAUM, -PI / 2)
	main._zm("affendorf 171")
	for i in 4:
		teile.append(teil(node, "BaumhausTeil%d" % i, BAUM, -PI / 2))
	for l in LAGER:
		lager.append(teil(node, l[0], l[1], l[2]))
	rad = teil(lager[2], "LagerRad", Vector3(-0.1, 0.95, 0))
	main._zm("affendorf 176")
	fluegel = teil(lager[4], "LagerFluegel", Vector3(0.1, 2.38, -0.78))
	main._zm("affendorf 177")
	teil(node, "QuatschRegal", REGAL, PI + 0.78)
	main._zm("affendorf 178")
	for i in 8:
		var b := Basis(Vector3.UP, 0.78)
		var qh := teil(node, "Quatsch%d" % i, REGAL + b * Vector3(1.05 - 0.7 * (i % 4), 0.7 if i > 3 else 1.48, 0), 0.78)
		qh.scale = Vector3.ONE * 0.9
		regal.append(qh)
	teil(node, "Hackklotz", Vector3(3.3, 0, -3.9))
	main._zm("affendorf 184")
	var sch := Node3D.new()  # krummes Schild am Eingang
	main._zm("affendorf 185")
	sch.position = Vector3(-2.6, 0, -11.0)
	main._zm("affendorf 186")
	sch.rotation.y = 0.35
	main._zm("affendorf 187")
	node.add_child(sch)
	main._zm("affendorf 188")
	fk.rolle(sch, 0.07, 1.7, Vector3(0, 0.85, 0), Color(0.42, 0.29, 0.19), 7, Vector3(0, 0, 0.09))
	main._zm("affendorf 189")
	fk.kiste(sch, Vector3(1.7, 0.5, 0.07), Vector3(-0.05, 1.6, -0.09), Color(0.74, 0.53, 0.32), Vector3(0, 0, -0.12))
	main._zm("affendorf 190")
	var s: Label3D = fk.schild(sch, "AFFENDROF", Vector3(-0.05, 1.6, -0.135), 62, Color(0.3, 0.16, 0.06))
	main._zm("affendorf 191")
	s.rotation.z = 0.12
	main._zm("affendorf 192")
	fk.kollision(node, [[Vector3(1.0, 5.0, 1.0), BAUM + Vector3(0, 2.5, 0)], [Vector3(3.0, 1.5, 0.4), REGAL + Vector3(0, 0.75, 0)], [Vector3(1.0, 3.4, 5.0), VERSTECK + Vector3(-3.4, 1.7, 0.4)],
		[Vector3(1.0, 3.4, 5.0), VERSTECK + Vector3(3.4, 1.7, 0.4)], [Vector3(6.0, 3.4, 1.0), VERSTECK + Vector3(0, 1.7, 2.9)]])
	figur["balduin"] = affe("Balduin (baut alles schief)", Vector3(-5.2, 0, 0.6), -PI / 2, 8)
	main._zm("affendorf 195")
	figur["mama"] = affe("Mama Mimi", MAMA, 0.0, 10)
	main._zm("affendorf 196")
	figur["hinz"] = affe("Hinz", STREIT + Vector3(-0.62, 0, 0), -PI / 2, -1)
	main._zm("affendorf 197")
	figur["kunz"] = affe("Kunz", STREIT + Vector3(0.62, 0, 0), PI / 2, -1)
	main._zm("affendorf 198")
	figur["trudi"] = affe("Trudi (tauscht alles)", BEUTE + Vector3(-0.1, 0, -1.15), 0.0, 7)
	main._zm("affendorf 199")
	figur["hacki"] = affe("Hacki (will Holzfäller werden)", Vector3(3.3, 0, -3.1), 0.0, -1)
	main._zm("affendorf 200")
	figur["kruemel"] = affe("Krümel", KRUEMEL, 0.0, -1, 0.55)
	main._zm("affendorf 201")
	hut_auf(figur.kruemel.f.kopf, main.glb_mesh(GLB, "BabyMuetze")).scale = Vector3.ONE * 1.12
	main._zm("affendorf 202")
	var stock := teil(figur.hacki.f.arm_r, "Stock")
	main._zm("affendorf 203")
	stock.position = figur.hacki.f.hand + Vector3(0, -0.05, -0.25)
	main._zm("affendorf 204")
	stock.rotation = Vector3(-1.2, 0, 0)
	main._zm("affendorf 205")
	var hm: Node3D = main._monkey_hat(figur.hacki.f.kopf)
	main._zm("affendorf 206")
	hm.visible = true
	main._zm("affendorf 207")
	for k in ["hinz", "kunz"]:
		figur[k].f["hut"] = hut_auf(figur[k].f.kopf, main.glb_mesh("res://models/look.glb", "Hut0" if k == "hinz" else "Hut1"))
	streit_hut = hut_auf(node, main.glb_mesh("res://models/look.glb", "Hut0"))
	main._zm("affendorf 210")
	zweiter_hut = hut_auf(node, main.glb_mesh("res://models/look.glb", "Hut1"))
	main._zm("affendorf 211")
	_spur_bauen()
	main._zm("affendorf 212")
	if not multiplayer.peer_connected.is_connected(neu_dabei):
		multiplayer.peer_connected.connect(neu_dabei)


## Bananenschalen vom Dorf bis zu dem Baumstumpf, auf dem Krümel sitzt
func _spur_bauen() -> void:
	versteckt = teil(main, "Hackklotz", verlaufen())
	versteckt.name = "KruemelStumpf"
	spur = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _schale()
	var a := w(Vector3(0, 0, 13))
	var b := verlaufen()
	var n := int(a.distance_to(b) / 3.2)
	mm.instance_count = n
	for i in n:
		var u := (i + 0.5) / n
		var p := a.lerp(b, u) + Vector3(sin(i * 2.1), 0, cos(i * 1.7)) * 0.9
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.9), p + Vector3(0, 0.05, 0)))
	spur.multimesh = mm
	spur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(spur)


func _schale() -> ArrayMesh:  # drei gelbe Zipfel
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var d := Vector3(cos(i * TAU / 4), 0, sin(i * TAU / 4))
		var e := Vector3(-d.z, 0, d.x) * 0.09
		for v in [Vector3(0, 0.16, 0), d * 0.2 + e + Vector3(0, 0.07, 0), d * 0.2 - e + Vector3(0, 0.07, 0), d * 0.2 + e + Vector3(0, 0.07, 0), d * 0.42, d * 0.2 - e + Vector3(0, 0.07, 0)]:
			s.add_vertex(v)
	s.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.98, 0.83, 0.25)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.set_material(m)
	return s.commit()


# ---------------------------------------------------------------- Stand zeigen

func lager_stufe() -> int:
	return LAGER.filter(func(l): return int(main.unlocked_zone) >= int(l[3])).size()


func _zeigen() -> void:
	var qq := q()
	var n := int(st().get("holz", 0))
	var auf := 4 if qq > 0 else n / 2
	for i in 4:
		var da: bool = i < auf
		if da and not teile[i].visible and q_da >= 0:
			_plopp(teile[i])
		teile[i].visible = da
	truemmer.visible = auf < 4
	truemmer.scale = Vector3.ONE * (1.0 - 0.17 * auf)
	holz_da = n
	streit_hut.visible = qq < 3
	zweiter_hut.visible = qq < 3 and hut_traeger == 0
	zweiter_hut.position = BEUTE + Vector3(0.05, 0.62, -0.15)
	for k in ["hinz", "kunz"]:
		(figur[k].f.hut as Node3D).visible = qq >= 3
	spur.visible = qq == 1 and traeger == 0 and offen()
	versteckt.visible = spur.visible
	q_da = qq
	var qu: Array = st().get("quatsch", [])
	for i in 8:
		regal[i].visible = i in qu.map(func(x): return int(x))
	quatsch_da = qu.size()
	var s := lager_stufe()
	for i in LAGER.size():
		lager[i].visible = i < s
	for i in 3:
		beuten[i].visible = i == 0 or s >= i * 2


func _plopp(n: Node3D, k := 1.0) -> void:
	if headless:
		return
	n.scale = Vector3.ONE * 0.05
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * k, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.chips(n.global_position + Vector3(0, 1.2, 0), Color(0.75, 0.55, 0.32), 16)
	main.play_sfx("klack", n.global_position, 0.0, 0.8)


func sagen(k: String, s: String, sek := 4.5) -> void:
	if headless or not figur.has(k):
		return
	var l: Label3D = figur[k].f.sagt
	l.text = tr(s)
	l.visible = true
	figur[k]["stumm"] = Time.get_ticks_msec() + int(sek * 1000.0)


func jubel(sek := 4.0) -> void:
	for k in figur:
		figur[k].freude = sek


# ---------------------------------------------------------------- Ablauf

func _process(delta: float) -> void:
	if node == null or not main.in_game or main.prog.is_empty():
		return
	if multiplayer.is_server():
		host_t += delta
		if host_t > 0.5:
			_host(host_t)
			host_t = 0.0
	if headless:
		return
	var lp = main.local_player
	if lp == null:
		return
	_koepfe(delta)
	var d: float = main._flat(lp.global_position).distance_to(ORT)
	var sicht := offen() and d < 130.0
	node.visible = sicht
	if q() == 1:
		_verlaufen_anim(delta, lp)
	if not sicht or d > 85.0:
		wach = false
		return
	var s := lager_stufe()
	if not wach or q_da != q() or holz_da != int(st().get("holz", 0)) or quatsch_da != st().get("quatsch", []).size() or stufe_da != s:
		var neu := stufe_da >= 0 and s > stufe_da
		_zeigen()
		if neu or (stufe_da < 0 and s > 1 and d < 40.0):
			sagen("balduin", LAGER[s - 1][4], 8.0)
			if neu:
				_plopp(lager[s - 1])
		stufe_da = s
		wach = true
	_anim(delta, d)


func _anim(delta: float, d: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var ms := Time.get_ticks_msec()
	rad.rotation.z = t * 1.5 + sin(t * 6.0) * 0.12  # eiert
	fluegel.rotation.z = t * 0.8 + sin(t * 2.0) * 0.25
	for i in 2:
		wiegen[i].rotation.z = sin(t * 1.6 + i) * 0.16
	if d > 55.0:
		return
	var lp = main.local_player
	for k in figur:
		var e: Dictionary = figur[k]
		var f: Dictionary = e.f
		var n: Node3D = f.n
		if (f.sagt as Label3D).visible and ms > int(e.get("stumm", 0)):
			f.sagt.visible = false
		if k == "kruemel":
			if q() == 1:  # sitzt im Wald oder auf Schultern: _verlaufen_anim
				continue
			n.visible = q() >= 2 and str(st().get("baby", "")) == ""
			if not n.visible:
				continue
		e.freude = maxf(0.0, float(e.freude) - delta)
		var ph: float = t + float(e.phase)
		f.k.position.y = absf(sin(ph * 7.0)) * 0.35 if e.freude > 0.0 else 0.0
		var arm := Vector3(0.12 * sin(ph * 1.3), 0, 0)
		if e.freude > 0.0:
			f.arm_l.rotation = Vector3(-2.8, 0, -0.35 + sin(ph * 14.0) * 0.25)
			f.arm_r.rotation = Vector3(-2.8, 0, 0.35 - sin(ph * 14.0) * 0.25)
		else:
			f.arm_l.rotation = f.arm_l.rotation.lerp(arm, 0.15)
			f.arm_r.rotation = f.arm_r.rotation.lerp(-arm, 0.15)
		f.kopf.rotation = Vector3(sin(ph * 0.9) * 0.07, sin(ph * 0.5) * 0.35, 0)
		match k:
			"hinz", "kunz":
				if q() < 3 and e.freude <= 0.0:  # Tauziehen am Hut
					var zug := sin(t * 2.6) * 0.32 + sin(t * 9.0) * 0.04
					var sx := -1.0 if k == "hinz" else 1.0
					n.position = STREIT + Vector3(sx * 0.62 + zug, 0, 0)
					f.k.rotation.x = 0.28 + sin(t * 2.6) * sx * 0.16
					f.arm_l.rotation = Vector3(1.45, 0, -0.1)
					f.arm_r.rotation = Vector3(1.45, 0, 0.1)
					streit_hut.position = STREIT + Vector3(zug, 0.95, 0)
					streit_hut.rotation.z = sin(t * 5.0) * 0.2
				else:
					f.k.rotation.x = 0.0
					n.position = STREIT + Vector3(-0.62 if k == "hinz" else 0.62, 0, 0)
					n.rotation.y = lerp_angle(n.rotation.y, 0.0, delta * 3.0)
			"hacki":  # hackt mit dem Stock, was das Zeug hält
				if e.freude <= 0.0:
					var h := fmod(ph, 1.1) / 1.1
					f.arm_r.rotation = Vector3(0.7 + 2.1 * smoothstep(0.0, 0.45, h) - 2.1 * smoothstep(0.55, 0.7, h), 0, 0)
					n.rotation.y = PI
					f.k.rotation.x = -0.25 * smoothstep(0.5, 0.75, h)
			"balduin":
				if q() == 0 and e.freude <= 0.0:  # ratlos: kratzt sich am Kopf
					f.arm_r.rotation = Vector3(2.75, 0, 0.45 + sin(ph * 9.0) * 0.12)
					f.kopf.rotation.z = 0.15 + sin(ph * 0.8) * 0.1
			"mama":
				if q() == 1 and e.freude <= 0.0:  # läuft auf und ab und ruft
					n.position = MAMA + Vector3(sin(t * 0.8) * 1.3, 0, -1.6)
					n.rotation.y = -PI / 2 * signf(cos(t * 0.8))
					f.arm_l.rotation = Vector3(2.4, 0, -0.35)
					f.arm_r.rotation = Vector3(2.4, 0, 0.35)
				else:  # schaukelt die Wiege
					n.position = MAMA
					n.rotation.y = lerp_angle(n.rotation.y, PI - 0.1, delta * 3.0)
					f.arm_r.rotation = Vector3(0.9 + sin(t * 1.6) * 0.25, 0, 0)
			"trudi":
				grab_t = maxf(0.0, grab_t - delta)
				if grab_t > 0.0:  # wühlt, der Kram fliegt nach hinten
					n.rotation.y = PI
					f.k.rotation.x = -0.75
					f.arm_l.rotation.x = 1.2 + sin(t * 26.0) * 0.9
					f.arm_r.rotation.x = 1.2 - sin(t * 26.0) * 0.9
				else:
					f.k.rotation.x = lerpf(f.k.rotation.x, 0.0, 0.2)
					n.rotation.y = lerp_angle(n.rotation.y, 0.0, delta * 4.0)
			"kruemel":
				f.k.position.y = absf(sin(ph * 6.0)) * 0.2
				n.rotation.y = sin(ph * 0.6) * 1.2
	if lp and main._flat(lp.global_position).distance_to(w(MAMA)) < 14.0 and q() == 1 and fmod(t, 9.0) < delta:
		sagen("mama", "Krümel! KRÜMEL! Er hat immer Bananenschalen fallen lassen ...", 6.0)


## Krümel sitzt weinend auf dem Stumpf, bis ihn jemand auf die Schultern nimmt
func _verlaufen_anim(delta: float, lp: Node3D) -> void:
	var f: Dictionary = figur.kruemel.f
	var n: Node3D = f.n
	var t := Time.get_ticks_msec() * 0.001
	var p = main._player(traeger) if traeger > 0 else null
	var an: Vector3 = p.global_position if p else verlaufen()
	if main._flat(lp.global_position).distance_to(main._flat(an)) > 70.0:
		n.visible = false
		return
	if n.get_parent() != main:
		n.reparent(main, false)
		spur.visible = traeger == 0 and offen()
		versteckt.visible = spur.visible
	n.visible = offen()
	n.scale = Vector3.ONE * 0.55
	if p:
		n.global_position = p.global_position + Vector3(0, 1.4 + absf(sin(t * 9.0)) * 0.04, 0) + Basis(Vector3.UP, p.yaw) * Vector3(0, 0, 0.42)
		n.rotation.y = p.yaw
		f.arm_l.rotation = Vector3(2.9, 0, sin(t * 6.0) * 0.3)
		f.arm_r.rotation = Vector3(2.9, 0, -sin(t * 6.0) * 0.3)
		if p == lp and p.first_person:  # man sieht nur, wie seine Hände ins Bild hängen
			n.global_position += Vector3(0, 0.25, 0)
		return
	n.global_position = verlaufen() + Vector3(0, 0.3, 0)
	n.rotation.y = lerp_angle(n.rotation.y, main._yaw_to(n.global_position, lp.global_position), delta * 2.0)
	f.arm_l.rotation = Vector3(2.35 + sin(t * 7.0) * 0.12, 0, -0.45)  # reibt sich die Augen
	f.arm_r.rotation = Vector3(2.35 - sin(t * 7.0) * 0.12, 0, 0.45)
	f.kopf.rotation = Vector3(-0.3, sin(t * 7.0) * 0.08, 0)
	f.k.position.y = absf(sin(t * 7.0)) * 0.03
	wein_t -= delta
	if wein_t <= 0.0 and main._flat(lp.global_position).distance_to(verlaufen()) < 50.0:
		wein_t = randf_range(2.6, 4.2)
		main.play_sfx("huhu", n.global_position + Vector3(0, 1, 0), 2.0, 1.9)
		main.chips(n.global_position + Vector3(0, 0.75, 0), Color(0.5, 0.75, 1.0), 5)
		sagen("kruemel", "Buhuuu! Mamaaa!", 2.0)


# ---------------------------------------------------------------- Quatsch-Hüte auf den Köpfen

func _koepfe(_delta: float) -> void:
	for peer in koepfe.keys():
		var e: Array = koepfe[peer]
		var p = main._player(peer)
		if p == null or p.head == null:
			continue
		if e[2] == null or not is_instance_valid(e[2]):
			var h := MeshInstance3D.new()
			h.mesh = main.glb_mesh(GLB, "Quatsch%d" % int(e[0])) if int(e[0]) < 8 else main.glb_mesh("res://models/look.glb", "Hut1")
			h.position = Vector3(0, 0.38, 0)
			h.scale = Vector3.ONE * 1.4
			p.head.add_child(h)
			e[2] = h


@rpc("authority", "call_local", "reliable")
func kopf_fx(peer: int, i: int) -> void:
	if koepfe.has(peer):
		if koepfe[peer][2] != null and is_instance_valid(koepfe[peer][2]):
			koepfe[peer][2].queue_free()
		koepfe.erase(peer)
	if i >= 0:
		koepfe[peer] = [i, Time.get_ticks_msec() / 1000.0 + HUT_ZEIT, null]


## Host: welchen Quatsch-Hut hat der Spieler auf? -1 = keinen
func kopf_von(peer: int) -> int:
	return int(koepfe[peer][0]) if koepfe.has(peer) and int(koepfe[peer][0]) < 8 else -1


# ---------------------------------------------------------------- Host

func _host(_dt: float) -> void:
	if not offen():
		return
	if not st().has("ruf"):
		daten()["ruf"] = true
		main.notify.rpc("Es kracht im Wald! Beim Affen-König ist ein Baumhaus eingestürzt.")
	var jetzt := Time.get_ticks_msec() / 1000.0
	for peer in koepfe.keys():
		if float(koepfe[peer][1]) < jetzt or main._player(peer) == null:
			kopf_fx.rpc(peer, -1)
	if traeger > 0:
		var p = main._player(traeger)
		if p == null:
			trag_sync.rpc(0, hut_traeger)
		elif main._flat(p.global_position).distance_to(w(MAMA)) < 7.5:
			trag_sync.rpc(0, hut_traeger)
			_geschafft(2, traeger if traeger > 0 else p.peer_id)
	if hut_traeger > 0 and main._player(hut_traeger) == null:
		trag_sync.rpc(traeger, 0)


@rpc("authority", "call_local", "reliable")
func trag_sync(kind: int, hut: int) -> void:
	if hut != hut_traeger and hut_traeger > 0:
		kopf_fx(hut_traeger, -1)
	traeger = kind
	hut_traeger = hut
	if hut > 0:
		kopf_fx(hut, 8)
	if node:
		_zeigen()


## Host: wer später dazukommt, sieht auch, wer Krümel, den Hut oder einen Quatsch-Hut trägt
func neu_dabei(peer: int) -> void:
	if not multiplayer.is_server():
		return
	await get_tree().create_timer(6.0).timeout
	if not peer in multiplayer.get_peers():
		return
	trag_sync.rpc_id(peer, traeger, hut_traeger)
	for k in koepfe:
		if int(koepfe[k][0]) < 8:
			kopf_fx.rpc_id(peer, k, int(koepfe[k][0]))


func _geschafft(neu: int, s: int) -> void:
	daten()["q"] = neu
	var m: float = fk.preis(10.0 * neu)
	main.money += m
	main.sync_prog.rpc(main.prog)
	var satz: String = ["", "Das Baumhaus steht! Ein bisschen schief, sagt Balduin, aber das muss so.", "Krümel ist wieder bei Mama Mimi! Er möchte jetzt immer mit dir mit.",
		"Zwei Hüte, zwei Affen, kein Streit. Die Affen sind jetzt eure Freunde! Geklaut wird trotzdem."][neu]
	main._send_team(0, satz + "  +%s" % main.fmt(m))
	fest_fx.rpc(neu, main._pname(s))


@rpc("authority", "call_local", "reliable")
func fest_fx(neu: int, _wer: String) -> void:
	if headless or node == null:
		return
	if neu == 2 and figur.kruemel.f.n.get_parent() != node:
		figur.kruemel.f.n.reparent(node, false)
		figur.kruemel.f.n.position = KRUEMEL
		figur.kruemel.f.arm_l.rotation = Vector3.ZERO
	_zeigen()
	jubel(6.0)
	main.confetti_at(w(Vector3(0, 3, 0)))
	main.play_sfx("fanfare", w(Vector3(0, 1, 0)), 0.0)
	main.play_sfx("kicher", w(Vector3(0, 1, 0)), 0.0, 1.1)
	match neu:
		1: sagen("balduin", "Fertig! Bitte nicht anlehnen.", 6.0)
		2: sagen("mama", "Mein kleiner Krümel! Danke, danke, danke!", 6.0)
		3: sagen("hinz", "Meiner ist aber schöner als deiner.", 7.0)


func _nah(s: int, p: Vector3, r: float) -> bool:
	var pl = main._player(s)
	return pl != null and main._flat(pl.global_position).distance_to(main._flat(p)) < r


@rpc("any_peer", "call_local", "reliable")
func req_holz() -> void:
	if not multiplayer.is_server() or q() != 0 or not offen():
		return
	var s: int = main._sender()
	if not _nah(s, w(BAUM), 8.0):
		return
	var l: Array = main.carry_list.get(s, []).duplicate()
	if l.is_empty():
		main._tell(s, "Du hast kein Holz dabei. Balduin schaut dich traurig an.")
		return
	l.pop_back()
	main._set_carry_list(s, l)
	var n := int(st().get("holz", 0)) + 1
	daten()["holz"] = n
	if n >= HOLZ_N:
		_geschafft(1, s)
		return
	main.sync_prog.rpc(main.prog)
	holz_fx.rpc(s, n)


@rpc("authority", "call_local", "reliable")
func holz_fx(peer: int, n: int) -> void:
	var p = main._player(peer)
	if headless or p == null:
		return
	var h := MeshInstance3D.new()  # der Stamm fliegt im Bogen zu Balduin
	h.mesh = main.log_mesh
	h.material_override = main.log_mat
	main.add_child(h)
	var von: Vector3 = p.global_position + Vector3(0, 1.3, 0)
	var zu := w(BAUM + Vector3(1.4, 0.4, 0))
	var tw := h.create_tween()
	tw.tween_method(func(u: float): h.global_position = von.lerp(zu, u) + Vector3(0, sin(u * PI) * 1.6, 0); h.rotation.x = u * 7.0, 0.0, 1.0, 0.6)
	tw.tween_callback(h.queue_free)
	figur.balduin.freude = 1.2
	sagen("balduin", ["Holz! Gutes Holz!", "Das kommt nach unten. Oder oben.", "Hält! Glaube ich.", "Noch ein bisschen schiefer ..."][n % 4], 3.0)
	main.play_sfx("holzblock", zu, 0.0, 0.9)


@rpc("any_peer", "call_local", "reliable")
func req_kruemel() -> void:
	if multiplayer.is_server() and q() == 1 and traeger == 0 and _nah(main._sender(), verlaufen(), 6.0):
		trag_sync.rpc(main._sender(), hut_traeger)
		main._tell(main._sender(), "Krümel hält sich an deinen Ohren fest. Bring ihn zurück zu Mama Mimi!")


@rpc("any_peer", "call_local", "reliable")
func req_hut() -> void:
	if not multiplayer.is_server() or q() != 2:
		return
	var s: int = main._sender()
	if hut_traeger == 0 and _nah(s, w(BEUTE), 6.0):
		trag_sync.rpc(traeger, s)
		main._tell(s, "Psst! Du hast den Hut. Setz ihn einem der beiden Streithähne auf.")
	elif hut_traeger == s and _nah(s, w(STREIT), 6.0):
		trag_sync.rpc(traeger, 0)
		_geschafft(3, s)


@rpc("any_peer", "call_local", "reliable")
func req_tausch() -> void:
	if not multiplayer.is_server() or not offen():
		return
	var s: int = main._sender()
	if not _nah(s, w(BEUTE), 6.0):
		return
	if not fk.heute_frei(s, "affentausch", TAUSCH_TAG):
		main._tell(s, "Trudi: \"Für heute ist der Haufen sortiert. Komm morgen früh im Camp wieder!\"")
		return
	if int(main.inv.get(s, {}).get("banane", 0)) < 1:
		main._tell(s, "Trudi tauscht nur gegen eine Banane.")
		return
	main._give(s, "banane", -1)
	fk.heute_plus(s, "affentausch")
	var hat: Array = st().get("quatsch", []).map(func(x): return int(x))
	var fehlt := range(8).filter(func(i): return not i in hat)
	var i: int = fehlt.pick_random() if not fehlt.is_empty() and randf() < 0.75 else randi() % 8
	if not i in hat:
		hat.append(i)
		daten()["quatsch"] = hat
		if hat.size() == 8:
			var m: float = fk.preis(40.0)
			main.money += m
			main._send_team(0, "Alle acht Quatsch-Hüte stehen im Regal der Affen! Trudi ist gerührt und schenkt euch ihr Taschengeld.  +%s" % main.fmt(m))
	main.sync_prog.rpc(main.prog)
	tausch_fx.rpc(s, i)
	await get_tree().create_timer(2.3).timeout
	if main._player(s):
		kopf_fx.rpc(s, i)


@rpc("authority", "call_local", "reliable")
func tausch_fx(peer: int, i: int) -> void:
	if headless or node == null:
		return
	grab_t = 1.7
	for k in 6:  # Löffel, Stiefel und Töpfe fliegen durch die Höhle
		var h := MeshInstance3D.new()
		h.mesh = main.glb_mesh(GLB, "Quatsch%d" % ((i + k + 1) % 8))
		h.scale = Vector3.ONE * 0.7
		main.add_child(h)
		var von := w(BEUTE + Vector3(0, 0.5, 0))
		h.global_position = von
		h.visible = false
		var zu := w(BEUTE + Vector3(randf_range(-2.4, 0.4), 0.05, randf_range(-3.2, -1.6)))
		var tw := h.create_tween()
		tw.tween_interval(0.25 * k)
		tw.tween_callback(func(): h.visible = true; main.play_sfx("klack", von, -4.0, randf_range(0.8, 1.6)))
		tw.tween_method(func(u: float): h.global_position = von.lerp(zu, u) + Vector3(0, sin(u * PI) * 1.7, 0); h.rotation = Vector3(u * 6.0, u * 4.0, 0), 0.0, 1.0, 0.7)
		tw.tween_interval(2.0)
		tw.tween_property(h, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(h.queue_free)
	await get_tree().create_timer(1.9).timeout
	sagen("trudi", "%s! %s" % [tr(QUATSCH[i]), tr(WITZ[i])], 6.0)
	var p = main._player(peer)
	if p == main.local_player:
		main.play_sfx("kicher", w(BEUTE), 0.0, 1.2)


# ---------------------------------------------------------------- [E]

func target(pos: Vector3) -> Array:
	if node == null or not offen():
		return []
	if q() == 1 and traeger == 0 and main._flat(pos).distance_to(verlaufen()) < 6.0 and fk.schaut(verlaufen() + Vector3(0, 0.9, 0), 4.0, 0.75):
		return ["kruemel"]
	if main._flat(pos).distance_to(ORT) > RADIUS + 5.0:
		return []
	if q() == 0 and fk.schaut(w(BAUM + Vector3(1.4, 0.7, 0)), 5.0, 0.72):
		return ["holz"]
	if q() == 2 and hut_traeger == main._my_id() and fk.schaut(w(STREIT + Vector3(0, 0.9, 0)), 4.5, 0.7):
		return ["hut_geben"]
	if q() == 2 and hut_traeger == 0 and fk.schaut(w(BEUTE + Vector3(0, 0.6, -0.1)), 4.0, 0.85):
		return ["hut"]
	if fk.schaut(w(BEUTE + Vector3(0, 0.7, -0.8)), 4.0, 0.72):
		return ["tausch"]
	for k in ["mama", "hacki", "balduin", "hinz", "kunz"]:
		if fk.schaut(figur[k].f.n.global_position + Vector3(0, 1.0, 0), 3.2, 0.85):
			return ["reden", k]
	return []


func prompt(t: Array) -> String:
	match str(t[0]):
		"holz":
			return "[E] Balduin ein Holz geben (%d von %d)" % [int(st().get("holz", 0)), HOLZ_N]
		"kruemel":
			return "[E] Krümel auf die Schultern nehmen"
		"hut":
			return "[E] Den zweiten Hut mopsen"
		"hut_geben":
			return "[E] Den zweiten Hut verschenken"
		"tausch":
			return "[E] Eine Banane gegen etwas Lustigeres tauschen"
		"reden":
			return "[E] Hallo sagen"
	return ""


const REDEN := {
	"mama": ["Pssst. Die Kleinen schlafen gerade.", "Krümel hat gestern einen Stiefel heimgebracht. Er meinte, das sei Holz."],
	"hacki": ["Schau! Genau wie du! Nur ohne Axt.", "Der Baum gibt bald auf. Seit drei Wochen."],
	"balduin": ["Schief ist das neue Gerade.", "Ich schaue mir bei euch alles ab. Ihr macht es aber falsch: zu gerade."],
	"hinz": ["Mein Hut! MEIN Hut!", "Ich hab ihn zuerst geklaut!"], "kunz": ["Nein, MEINER!", "Du hast ja nicht mal einen Hutkopf!"],
}


func use(t: Array) -> void:
	match str(t[0]):
		"holz":
			req_holz.rpc_id(1)
		"kruemel":
			req_kruemel.rpc_id(1)
		"hut", "hut_geben":
			req_hut.rpc_id(1)
		"tausch":
			req_tausch.rpc_id(1)
		"reden":
			var k := str(t[1])
			sagen(k, REDEN[k].pick_random() if q() < 3 or not k in ["hinz", "kunz"] else "Schöner Tag für einen Hut, oder?")
			figur[k].freude = 0.8
			main.play_sfx("kicher", figur[k].f.n.global_position, -3.0, 1.0)


# ---------------------------------------------------------------- Prüfen

func innen_check() -> Array:
	return []


func selbsttest() -> Array:
	var f := []
	var alt = main.prog.get("affendorf", null)
	var uz: int = main.unlocked_zone
	var geld: float = main.money
	var me = main._player(1)
	var pos: Vector3 = me.position
	var cl: Array = main.carry_list.get(1, []).duplicate()
	var iv: Dictionary = main.inv.get(1, {}).duplicate()
	var tl = main.prog.get("tag_limit", null)
	main.unlocked_zone = maxi(uz, AB_ZONE)
	main.prog["affendorf"] = {"ruf": true}
	me.position = w(BAUM + Vector3(3, 0.5, 0))
	main._set_carry_list(1, [])
	req_holz()
	if int(st().get("holz", 0)) != 0:
		f.append("affendorf ohne holz")
	for i in HOLZ_N:
		main._set_carry_list(1, [[1, 5.0]])
		req_holz()
	if q() != 1:
		f.append("affendorf baumhaus %d" % q())
	req_kruemel()  # zu weit weg
	if traeger != 0:
		f.append("affendorf kruemel abstand")
	me.position = verlaufen() + Vector3(1.5, 0.5, 0)
	req_kruemel()
	me.position = w(MAMA)
	_host(0.5)
	if q() != 2 or traeger != 0:
		f.append("affendorf kruemel %d" % q())
	me.position = w(BEUTE)
	req_hut()
	me.position = w(STREIT)
	req_hut()
	if q() != 3 or hut_traeger != 0:
		f.append("affendorf hut %d" % q())
	main.inv[1] = {"banane": 1}
	me.position = w(BEUTE)
	main.prog.erase("tag_limit")
	req_tausch()
	if int(main.inv[1].get("banane", 0)) != 0 or st().get("quatsch", []).size() != 1:
		f.append("affendorf tausch")
	req_tausch()  # keine Banane mehr
	if fk.heute_n(1, "affentausch") != 1:
		f.append("affendorf tausch ohne banane")
	if main.zone_at(ORT) != AB_ZONE or main._on_trail(ORT, RADIUS):
		f.append("affendorf platz")
	print("U163 KRUEMEL %s Abstand Dorf %.0f" % [str(verlaufen()), verlaufen().distance_to(ORT)])
	kopf_fx(1, -1)
	me.position = pos
	main._set_carry_list(1, cl)
	main.inv[1] = iv
	main.money = geld
	main.unlocked_zone = uz
	if tl == null:
		main.prog.erase("tag_limit")
	else:
		main.prog["tag_limit"] = tl
	if alt == null:
		main.prog.erase("affendorf")
	else:
		main.prog["affendorf"] = alt
	_zeigen()
	return f


func posen() -> void:
	var ma = main
	var sp: Array = ma.shot_posen
	var vor := func(von: Vector3, zu: Vector3, pitch := -0.08):
		ma._pose(w(von), w(zu), pitch)
	sp.append(["dorf_kaputt", func():
		ma.unlocked_zone = 5
		ma.day_time = 0.45
		ma.prog["affendorf"] = {"ruf": true}
		wach = false
		vor.call(Vector3(-1.5, 0.5, -1.0), BAUM)])
	sp.append(["dorf_streit", func(): vor.call(Vector3(-2.6, 0.5, -7.2), STREIT)])
	sp.append(["kruemel_weint", func():
		ma.prog.affendorf["q"] = 1
		var v := verlaufen()
		ma._pose(v + Vector3(2.6, 0.5, 2.6), v, -0.18)
		ma.build_all_near(v)
		await ma.get_tree().create_timer(2.0).timeout])
	sp.append(["kruemel_schulter", func():
		trag_sync(1, 0)
		vor.call(Vector3(0, 0.5, -10.0), Vector3(0, 0, 8))
		if ma.local_player.first_person:
			ma.local_player.toggle_view()])
	sp.append(["dorf_alles", func():
		trag_sync(0, 0)
		figur.kruemel.f.n.reparent(node, false)
		figur.kruemel.f.n.position = KRUEMEL
		ma.unlocked_zone = 20
		ma.prog["affendorf"] = {"ruf": true, "q": 3, "quatsch": [0, 1, 2, 3, 4, 5, 6, 7]}
		wach = false
		vor.call(Vector3(1.5, 6.5, -20.0), Vector3(0, 0, 0), -0.28)])
	sp.append(["dorf_vorn", func(): vor.call(Vector3(2.5, 0.5, -13.5), Vector3(-1, 0, 0), -0.05)])
	sp.append(["versteck", func(): vor.call(Vector3(-0.2, 0.5, 2.0), VERSTECK, -0.1)])
	sp.append(["beute", func(): vor.call(Vector3(-0.6, 0.5, 5.0), BEUTE, -0.25)])
	sp.append(["regal", func(): vor.call(REGAL + Vector3(-2.6, 0.5, -2.6), REGAL, -0.12)])
	sp.append(["baumhaus", func(): vor.call(Vector3(0.0, 0.5, 0.6), BAUM, 0.12)])
	sp.append(["hacki", func(): vor.call(Vector3(5.4, 0.5, -1.2), Vector3(3.3, 0, -3.6), -0.15)])
	sp.append(["lager_links", func(): vor.call(Vector3(-2.2, 0.5, -1.0), Vector3(-8.0, 0, -5.4), 0.0)])
	sp.append(["lager_rechts", func(): vor.call(Vector3(2.4, 0.5, -1.0), Vector3(8.0, 0, -5.8), 0.0)])
	sp.append(["quatschhut", func():
		kopf_fx(1, 1)
		vor.call(Vector3(0, 0.5, 0), Vector3(0, 0, -9), -0.1)
		if ma.local_player.first_person:
			ma.local_player.toggle_view()])
	sp.append(["koenig_krone", func():
		kopf_fx(1, -1)
		var kd: Vector3 = (ma._flat(ma.CENTER) - ma._flat(ma.KOENIG_POS)).normalized()
		ma._pose(ma.KOENIG_POS + kd.rotated(Vector3.UP, 0.3) * 6.5 + Vector3(0, 0.5, 0), ma.KOENIG_POS, 0.3)])
