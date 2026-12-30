extends Node
## Update 100 "Talent-Baum" (Adrian 20:38: "der upgrade baum hat priorität", Frage 20 A: echter Baum im Camp,
## an seinen Ästen wachsen die Fähigkeiten, der Baum wird mit jeder größer). Steht neben dem Ur-Altar.
## Jedes Talent ist eine Knospe an einem Ast. Gelernt wird sie zur goldenen Frucht, die mit jeder Stufe wächst,
## und um sie herum treibt Laub aus. Der ganze Baum wird mit jedem gelernten Punkt größer.
## Hinschauen zeigt die Holzkarte (wie in der Baumeister-Hütte), [E] lernt. Ersetzt das Talentbaum-Fenster am Altar.
## Daten: main.talents (wie bisher). Modelle: art/talentbaum.py -> models/talentbaum.glb.
## Update 132: derselbe Zauberbaum wie die Upgrade-Bäume (art/upgbaum.py), drei geschwungene Äste mit je drei
## Talenten: gelernt = goldene Leuchtfrucht, lernbar = Blüte, gesperrt = Knospe.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/talentbaum.glb"  # Schild
const UGLB := "res://models/upgbaum.glb"
const PLATZ := AABB(Vector3(-3.6, 0.1, -3.6), Vector3(7.2, 9.9, 6.6))  # Update 132: Zauberbaum bei voller Größe (x1.2) + Schild
const BLICK := 0.975
const REICH := 6.5
## Knoten im Baum (lokal, Schild und Betrachter bei -Z): Aufhänge-Punkte aus art/upgbaum.py (TbAst0..2, vom Stamm zur Spitze).
## Äste wie im alten Fenster: links Axt, Mitte Geld, rechts Rucksack.
const KNOTEN := {
	"axt": Vector3(-0.677, 2.243, -0.212), "krit": Vector3(-1.401, 2.49, -0.137), "gold": Vector3(-1.932, 2.816, -0.548),
	"start": Vector3(0.187, 4.027, -0.331), "helfer": Vector3(-0.353, 4.395, -0.811), "offline": Vector3(0.187, 4.812, -1.243),
	"rucksack": Vector3(0.866, 2.243, 0.039), "magnet": Vector3(1.455, 2.49, -0.388), "zone": Vector3(2.121, 2.816, -0.297),
}
const STIEL := {"axt": 0.12, "krit": 0.26, "gold": 0.12, "start": 0.12, "helfer": 0.26, "offline": 0.12, "rucksack": 0.12, "magnet": 0.26, "zone": 0.12}

var node: Node3D
var baum: Node3D         # alles, was mitwächst
var knoten := {}         # talent -> {anker: Node3D (pendelt), frucht: Node3D (Frucht / Blüte / Knospe)}
var gold: StandardMaterial3D
var schild: Label3D
var sig := ""
var acc := 0.0
var ziel: Array = []
var platz_t := 0.0
var platziert := 0


func punkte_gesamt() -> int:
	var n := 0
	for k in main.talents:
		n += int(main.talents[k])
	return n


func bauen() -> void:
	node = Node3D.new()
	node.name = "TalentBaum"
	node.visible = false  # Update 105 (Adrian: "kann wieder in den Ur Altar"): Talente im Altar-Fenster, der Platz bleibt Mitte des Baum-Hains
	main.add_child(node)
	baum = Node3D.new()
	node.add_child(baum)
	for teil in ["UpgStamm", "UpgKrone", "TbAst0", "TbAst1", "TbAst2"]:
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh(UGLB, teil)
		baum.add_child(mi)
	gold = StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.8, 0.3)
	gold.metallic = 0.3
	gold.roughness = 0.2
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.65, 0.15)
	gold.emission_energy_multiplier = 0.6
	for k in KNOTEN:
		var a := Node3D.new()
		a.position = KNOTEN[k]
		baum.add_child(a)
		var st := MeshInstance3D.new()
		st.mesh = main.glb_mesh(UGLB, "UpgStiel")
		st.scale = Vector3(1, STIEL[k], 1)
		a.add_child(st)
		knoten[k] = {"anker": a, "frucht": null}
	var body := StaticBody3D.new()  # nur der Stamm ist fest
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.45
	cyl.height = 3.2
	cs.shape = cyl
	cs.position = Vector3(0, 1.6, 0)
	body.add_child(cs)
	baum.add_child(body)
	var sm := MeshInstance3D.new()
	sm.mesh = main.glb_mesh(GLB, "TalentSchild")
	sm.position = Vector3(0, 0, -3.2)
	node.add_child(sm)
	schild = Label3D.new()
	schild.font = main.font_bold
	schild.font_size = 34
	schild.pixel_size = 0.0045
	schild.modulate = Color(0.3, 0.16, 0.06)
	schild.outline_size = 0
	schild.position = Vector3(0, 1.05, -3.33)
	schild.rotation.y = PI
	node.add_child(schild)
	_platz()
	auffrischen()


## Adrian: nichts soll ineinander buggen. Freien Platz neben dem Ur-Altar suchen.
func _platz() -> void:
	if not main.station_nodes.has("altar"):
		node.position = Vector3(-10, 0, 247)
		return
	var alt: Node3D = main.station_nodes.altar
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var box: AABB = main.stationen._aabb(alt)
	var c: Vector3 = alt.global_transform * box.get_center()
	var r := maxf(box.size.x, box.size.z) * 0.5
	var best := 1e9
	var wahl := Vector3.ZERO
	var dreh := 0.0
	for abst in [4.0, 5.5, 7.5, 9.5]:
		for w in 12:
			var ang := w * TAU / 12.0
			var p: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * (r + float(abst))
			p.y = 0
			node.position = p
			var zu: Vector3 = Vector3(main.CENTER.x, 0, main.CENTER.z) - p  # Schild zeigt zum Camp
			node.rotation.y = atan2(-zu.x, -zu.z) if zu.length() > 1.0 else 0.0
			# Wertung: erst nichts im Weg, dann möglichst nah am Camp (damit man ihn sieht und nicht hinter dem Altar sucht)
			var n: float = main.stationen._treffer(node, alle, PLATZ).size() * 1000.0 + zu.length()
			if n < best:
				best = n
				wahl = p
				dreh = node.rotation.y
	node.position = wahl
	node.rotation.y = dreh


func auffrischen() -> void:
	var ges := punkte_gesamt()
	baum.scale = Vector3.ONE * (1.0 + 0.2 * minf(1.0, float(ges) / 30.0))
	schild.text = "TALENTBAUM\n%d Punkte frei" % maxi(0, main.talent_points())
	for k in knoten:
		var kn: Dictionary = knoten[k]
		var lv: int = main.tal(k)
		var mx: int = int(main.TALENTS[k].max)
		var offen: bool = main.talent_open(k)
		var art := "frucht" if lv > 0 else "knospe"
		var form := art if lv > 0 or not offen else "bluete"
		var f = kn.frucht
		if f == null or str(f.get_meta("form", "")) != form:
			if f:
				f.queue_free()
			f = Node3D.new()
			f.position = Vector3(0, -float(STIEL[k]), 0)
			f.rotation.y = float(f.get_instance_id() % 7)
			f.set_meta("art", art)
			f.set_meta("form", form)
			var teile: Array = {"frucht": ["UpgKappe", "UpgFrucht"], "bluete": ["UpgBluete", "UpgKern"], "knospe": ["UpgKnospe", "UpgKnospeKern"]}[form]
			for i in 2:
				var mi := MeshInstance3D.new()
				mi.mesh = main.glb_mesh(UGLB, teile[i])
				if i == 1:
					mi.material_override = gold
				f.add_child(mi)
			kn.anker.add_child(f)
			kn.frucht = f
		var frac := float(lv) / float(mx)
		var ziel_s := (0.85 + 0.45 * frac) if lv > 0 else (1.0 if offen else 0.85)
		f.set_meta("s", ziel_s)
		f.scale = Vector3.ONE * ziel_s


func _process(delta: float) -> void:
	if main == null or not main.in_game or node == null:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 0.3) or (platziert == 1 and platz_t > 3.4):
		platziert += 1
		_platz()
	acc -= delta
	if acc <= 0.0:
		acc = 0.4
		var s := str(main.talents) + str(main.blades)
		if s != sig:
			sig = s
			auffrischen()
	if headless:
		return
	var t := Time.get_ticks_msec() / 1000.0
	gold.emission_energy_multiplier = 0.5 + 0.3 * (0.5 + 0.5 * sin(t * 1.8))
	var i := 0
	for k in knoten:  # was man sich leisten kann, pulsiert sanft, alles pendelt am Stiel
		i += 1
		var f = knoten[k].frucht
		if f == null:
			continue
		var s0: float = f.get_meta("s", 1.0)
		var kann: bool = main.tal(k) < int(main.TALENTS[k].max) and main.talent_open(k) and main.talent_points() >= main.talent_cost(k)
		if f.scale.x < s0 * 1.2:  # nicht in die Kauf-Animation pfuschen
			f.scale = Vector3.ONE * s0 * (1.0 + (0.08 * sin(t * 4.0) if kann else 0.0))
		(knoten[k].anker as Node3D).rotation = Vector3(sin(t * 1.1 + i * 1.3) * 0.07, 0, sin(t * 1.4 + i * 0.9) * 0.09)
	_karte()


# ================================================================ Hinschauen

func target(pos: Vector3) -> Array:
	var lp = main.local_player
	if node == null or not node.visible or lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		ziel = []
		return []
	if main._flat(pos).distance_to(main._flat(node.global_position)) > REICH + 2.0:
		ziel = []
		return []
	var best := BLICK
	var t: Array = []
	for k in knoten:
		var p: Vector3 = (knoten[k].anker as Node3D).global_transform * Vector3(0, -0.3, 0)
		var d: float = main.interact.blick(p, self)
		if d > best:
			best = d
			t = ["tb", k]
	ziel = t
	return t


func grund(t: Array) -> String:
	var k: String = t[1]
	var nm: String = main.TALENTS[k].name
	if main.tal(k) >= int(main.TALENTS[k].max):
		return "%s: schon ganz gelernt" % nm
	if not main.talent_open(k):
		return "%s: erst %s lernen" % [nm, main.TALENTS[main.TALENT_REQ[k]].name]
	return "%s: zu wenig goldene Sägeblätter (%d/%d)" % [nm, main.talent_points(), main.talent_cost(k)]


func prompt(t: Array) -> String:
	var k: String = t[1]
	if main.tal(k) >= int(main.TALENTS[k].max) or not main.talent_open(k) or main.talent_points() < main.talent_cost(k):
		return ""  # die Karte sagt, warum
	return "[E] Lernen"


func use(t: Array) -> void:
	var k: String = t[1]
	if main.tal(k) >= int(main.TALENTS[k].max) or not main.talent_open(k) or main.talent_points() < main.talent_cost(k):
		main.play_sfx("klack", null, -10.0, 0.7)
		return
	main.req_talent.rpc_id(1, k)


## Host meldet: gelernt. Alle sehen die Frucht aufplatzen und das Laub austreiben.
@rpc("authority", "call_local", "reliable")
func gelernt_fx(k: String, lv: int) -> void:
	main.talents[k] = lv
	sig = ""
	if headless or not knoten.has(k):
		return
	auffrischen()
	var a: Node3D = knoten[k].anker
	var pos: Vector3 = a.global_position
	main.play_sfx("pop", pos, -2.0, 0.9)
	pos += Vector3(0, -0.4, 0)  # die Frucht hängt unter dem Aufhänge-Punkt
	main.chips(pos + Vector3(0, 0.3, 0), Color(0.4, 0.75, 0.3), 14)  # Blätter
	main.chips(pos, Color(1, 0.8, 0.3), 8)
	main.confetti_at(pos + Vector3(0, 0.6, 0))
	main.float_text(pos + Vector3(0, 0.9, 0), "%s  %d" % [main.TALENTS[k].name, lv], Color(1, 0.85, 0.3), 60)
	var f = knoten[k].frucht
	if f:
		var s0: float = f.get_meta("s", 1.0)
		f.scale = Vector3.ONE * s0 * 0.3
		f.create_tween().tween_property(f, "scale", Vector3.ONE * s0, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var tw := baum.create_tween()  # der ganze Baum schüttelt sich
	tw.tween_property(baum, "rotation:z", 0.03, 0.1)
	tw.tween_property(baum, "rotation:z", -0.02, 0.15)
	tw.tween_property(baum, "rotation:z", 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC)


func _karte() -> void:
	var st = main.stationen
	if st == null:
		return
	if ziel.is_empty() or main.overlay_kind != "":
		st.fremd = []
		return
	var k: String = ziel[1]
	var d: Dictionary = main.TALENTS[k]
	var lv: int = main.tal(k)
	var s := "[b]%s[/b]\n%s\nStufe [b]%d[/b] von %d" % [d.name, d.desc, lv, int(d.max)]
	if lv >= int(d.max):
		s += "\n[color=#2f7a1f][b]Fertig gewachsen![/b][/color]"
	elif not main.talent_open(k):
		s += "\n[color=#9a3b1e]Erst %s lernen (der Ast darunter).[/color]" % main.TALENTS[main.TALENT_REQ[k]].name
	else:
		var c: int = main.talent_cost(k)
		var frei: int = maxi(0, main.talent_points())
		s += "\n[b][color=%s]%d goldene Punkte[/color][/b]  (%d frei)" % ["#2f7a1f" if frei >= c else "#9a3b1e", c, frei]
		if main.blades == 0:
			s += "\n[color=#6b4a1e]Goldene Punkte gibt es am Steinaltar mit einer neuen Runde.[/color]"
	var wp: Vector3 = (knoten[k].anker as Node3D).global_transform * Vector3(0.6, 0, 0)
	st.fremd = [wp, main.icon_tex(main.TALENT_ICON[k]), s]


## Prüf-Hilfe (--u100check): steckt der Baum in etwas?
func pruef() -> Array:
	return main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)
