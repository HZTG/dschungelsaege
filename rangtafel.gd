extends Node
## Update 106 Rangliste als Holztafel im Camp + Pokal-Regal (ersetzt den Ranglisten-Reiter im Inventar).
## Tafel (Update 147: Papier-Zeilen statt Schnitzschrift, eigene Zeile gold): Spalten Gefälltes Holz / Geld / Größter Baum, Platz 1-3 mit Medaillen-Nägeln,
## unten die Team-Rekorde. Regal: ein Pokal je geschafftem Erfolg (main.ERFOLGE, main.prog.erf), leere Plätze haben nur das Schild.
## Daten: main.stats (Name -> {holz, geld, baeume, gross ...}), alle 3 s vom Host verteilt. "gross" = Höhe des größten
## gefällten Baums in Metern (baum() aus main._damage_tree). Modell: art/rangtafel.py.

var main: Node
var headless := DisplayServer.get_name() == "headless"
const GLB := "res://models/rangtafel.glb"
const PLATZ := AABB(Vector3(-5.4, 0.1, -1.8), Vector3(9.9, 4.2, 2.3))  # Tafel + Regal + freier Platz davor
const TAFEL := Vector3(-2.1, 0, 0)
const REGAL := Vector3(2.75, 0, -0.1)
const ZEILEN := 6
const SPALTEN := [2.03, 0.02, -0.97, -1.92]  # x (Tafel, von vorne gesehen links = +x): Name, Holz, Geld, Baum
## Erfolg -> [Pokal-Art, Metall]
const POKAL := {
	"baum1": ["Cup", "Bronze"], "baum100": ["Baum", "Bronze"], "baum1k": ["Baum", "Silber"], "baum10k": ["Baum", "Gold"],
	"boss1": ["Axt", "Silber"], "zone3": ["Stern", "Bronze"], "zone6": ["Stern", "Silber"], "zone10": ["Stern", "Gold"],
	"mio": ["Cup", "Silber"], "mrd": ["Cup", "Gold"], "blatt": ["Blatt", "Gold"], "buch10": ["Krone", "Bronze"],
	"licht5": ["Krone", "Silber"], "seiten": ["Krone", "Gold"], "helfer20": ["Axt", "Bronze"], "basis3": ["Blatt", "Silber"],
	"team": ["Cup", "Gold"], "kapi": ["Axt", "Gold"], "mega": ["Baum", "Gold"],
}
const TINTE := Color(0.17, 0.08, 0.02)
const ZEILE := 0.28        # Höhe einer Zeile in m
const OBEN := 2.43         # Mitte der ersten Zeile

var node: Node3D
var zeilen: Array = []   # je Zeile [Name, Holz, Geld, Baum] als Label3D
var streifen: Array = []   # je Zeile das Papier dahinter
var rekorde: Label3D
var rek_texte: Array = []
var rek_i := 0
var rek_t := 0.0
var pokale := {}         # Erfolg -> Node3D (Pokal)
var sig := ""
var acc := 0.0
var platz_t := 0.0
var platziert := 0


## Host: größten gefällten Baum merken (Höhe in m)
func baum(sender: int, h: float) -> void:
	var n: String = main._pname(sender)
	if not main.stats.has(n):
		main.stats[n] = {"holz": 0, "baeume": 0, "boss": 0}
	if h > float(main.stats[n].get("gross", 0.0)):
		main.stats[n]["gross"] = snappedf(h, 0.1)


## Rangfolge: nach gefälltem Holz (wie bisher)
func reihe() -> Array:
	var names: Array = []
	for n in main.stats:
		if not str(n).begins_with("_"):
			names.append(n)
	names.sort_custom(func(a, b): return float(main.stats[a].get("holz", 0)) > float(main.stats[b].get("holz", 0)))
	return names


var pokal_schilder: Array = []   # [Label3D, deutscher Text, Platz in der Höhe]


func bauen() -> void:
	node = Node3D.new()
	node.name = "Rangtafel"
	main.add_child(node)
	var t := _teil("RangTafel", TAFEL)
	var r := _teil("RangRegal", REGAL)
	var body := StaticBody3D.new()
	node.add_child(body)
	for b in [[Vector3(0.3, 3.9, 0.3), TAFEL + Vector3(-2.68, 1.95, 0)], [Vector3(0.3, 3.9, 0.3), TAFEL + Vector3(2.68, 1.95, 0)],
			[Vector3(5.0, 2.6, 0.16), TAFEL + Vector3(0, 2.0, 0)], [Vector3(3.2, 2.5, 0.55), REGAL + Vector3(0, 1.25, 0)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = b[0]
		cs.shape = bx
		cs.position = b[1]
		body.add_child(cs)
	bauen_schrift(t, r)
	_platz()
	auffrischen()


func bauen_schrift(t: Node3D, r: Node3D) -> void:
	_schild("RANGLISTE", t, Vector3(0, 3.06, -0.125), 0.33, true)
	var kopf := ["Holzfäller", "Holz", "Geld", "Größter Baum"]
	_papier(t, Vector3(4.8, 0.22, 0.02), Vector3(0, 2.7, -0.075), _farbe(Color(0.45, 0.27, 0.12)))
	for k in 4:
		var l := _schild(kopf[k], t, Vector3(SPALTEN[k], 2.7, -0.095), 0.15, true)
		if k == 0:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for i in ZEILEN:
		streifen.append(_papier(t, Vector3(4.8, ZEILE, 0.02), Vector3(0, OBEN - i * ZEILE, -0.075), _hell(i)))
		var z := []
		for k in 4:
			var l := _schild("", t, Vector3(SPALTEN[k], OBEN - i * ZEILE, -0.095), 0.2)
			if k == 0:
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			z.append(l)
		zeilen.append(z)
	rekorde = _schild("", t, Vector3(0, 0.8, -0.095), 0.15, true)
	_schild("POKALE", r, Vector3(0, 2.34, -0.37), 0.24, true)
	var i := 0
	for e in main.ERFOLGE:
		var x := 1.15 - (i % 6) * 0.46  # von vorne gesehen von links nach rechts, oberstes Fach zuerst
		var y := 1.53 - (i / 6) * 0.7
		var vorn := -0.263
		if e[0] == "mega":  # Schild oben am Giebel, der goldene Baum wächst aus dem großen Kelch auf dem Regal
			x = 0.0
			y = 2.57
			vorn = -0.37
		var pz := []
		pz = POKAL.get(e[0], ["Cup", "Bronze"])
		var p := MeshInstance3D.new()
		p.mesh = main.glb_mesh(GLB, "Pokal%s_%s" % pz)
		p.position = Vector3(x, y, -0.02)
		if e[0] == "mega":
			p.position = Vector3(0, 3.38, 0.1)
			p.scale = Vector3.ONE * 1.4
		p.material_override = _umriss()  # noch nicht geschafft: man sieht schon, was hierher kommt
		r.add_child(p)
		pokale[e[0]] = p
		var hoch := 0.17 if e[0] == "mega" else minf(0.24, y + 0.055)  # oben ist "POKALE" im Weg, unten der Boden
		_papier(r, Vector3(0.45, hoch, 0.012), Vector3(x, y + 0.055 - hoch * 0.5, vorn), main.schrift.papier())
		var s := _schild("", r, Vector3(x, y + 0.055 - hoch * 0.5, vorn - 0.011), 0.1)  # Schild vorne an der Brett-Kante
		s.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # _pokal_schrift übersetzt vor dem Umbrechen
		pokal_schilder.append([s, str(e[1]), hoch - 0.02])
		i += 1
	_pokal_schrift()


func _notification(was: int) -> void:
	if was == NOTIFICATION_TRANSLATION_CHANGED:
		_pokal_schrift()


## So groß, wie es auf das Papier passt: eine Zeile oder an einem Leerzeichen geteilt zwei
func _pokal_schrift() -> void:
	for p in pokal_schilder:
		var s: Label3D = p[0]
		var f: Font = s.font if s.font else ThemeDB.fallback_font  # main.font_bold gibt es beim Bauen noch nicht
		var t := tr(p[1])
		s.line_spacing = -s.font_size * 0.2
		s.pixel_size = 0.0
		for k in range(-1, t.length()):
			if k >= 0 and t[k] != " ":
				continue
			var z := t if k < 0 else t.left(k) + "\n" + t.substr(k + 1)
			var gr := f.get_multiline_string_size(z, HORIZONTAL_ALIGNMENT_CENTER, -1, s.font_size)
			var px := minf(0.43 / maxf(1.0, gr.x), p[2] / maxf(1.0, gr.y - (0.0 if k < 0 else s.font_size * 0.2)))
			if px > s.pixel_size:
				s.pixel_size = px
				s.text = z


func _teil(teil: String, pos: Vector3) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh("res://models/spassviertel.glb", teil)
	mi.position = pos
	node.add_child(mi)
	return mi


func _papier(parent: Node3D, gr: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = gr
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Papier in einer anderen Farbe
func _farbe(c: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = main.schrift.papier().duplicate()
	m.albedo_color = c
	m.emission = c
	return m


static var _schatten: StandardMaterial3D

func _umriss() -> StandardMaterial3D:
	if _schatten == null:
		_schatten = StandardMaterial3D.new()
		_schatten.albedo_color = Color(0.24, 0.32, 0.46)
		_schatten.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _schatten


var _hell_mat := {}

## Zeilen abwechselnd hell und etwas dunkler, die eigene Zeile gold
func _hell(i: int, ich := false) -> Material:
	var k := 2 if ich else i % 2
	if not _hell_mat.has(k):
		_hell_mat[k] = [main.schrift.papier(), _farbe(Color(0.8, 0.66, 0.44)), _farbe(Color(1.0, 0.76, 0.25))][k]
	return _hell_mat[k]


## Schrift mit h Metern Zeilenhöhe: dunkel auf Papier oder hell mit dunklem Rand auf Holz
func _schild(text: String, parent: Node3D, pos: Vector3, h: float, hell := false) -> Label3D:
	var l := Label3D.new()
	l.set_meta("schrift_frei", true)
	l.font = main.font_bold
	l.text = text
	l.font_size = 96
	l.pixel_size = h / 96.0
	l.modulate = Color(1.0, 0.95, 0.8) if hell else TINTE
	l.outline_size = 20 if hell else 0
	l.outline_modulate = Color(0.13, 0.07, 0.03)
	l.position = pos
	l.rotation.y = PI
	l.double_sided = false
	parent.add_child(l)
	return l


func auffrischen() -> void:
	if node == null:
		return
	var names := reihe()
	for i in ZEILEN:
		var z: Array = zeilen[i]
		(streifen[i] as MeshInstance3D).material_override = _hell(i, i < names.size() and str(names[i]) == main._pname(main._my_id()))
		if i >= names.size():
			for l in z:
				l.text = ""
			if i == 0:
				z[0].text = "Noch niemand. Fällt Bäume!"
			continue
		var st: Dictionary = main.stats[names[i]]
		z[0].text = "%d. %s" % [i + 1, str(names[i]).left(14)]
		z[1].text = main.fmt(float(st.get("holz", 0)))
		z[2].text = main.fmt(float(st.get("geld", 0.0)))
		z[3].text = ("%d m" % roundi(float(st.get("gross", 0.0)))) if float(st.get("gross", 0.0)) > 0.0 else "-"
	var rk: Dictionary = main.prog.get("rek", {})
	rek_texte = []
	for k in main.RECORDS:
		if rk.has(k):
			var v: Array = rk[k]
			rek_texte.append("%s: %s (%s)" % [tr(main.RECORDS[k]), main.fmt(float(v[0])) if k == "verkauf" else str(int(v[0])), v[1]])
	_rekord_zeigen()
	var done: Array = main.prog.get("erf", [])
	for e in pokale:
		(pokale[e] as MeshInstance3D).material_override = null if e in done else _umriss()


## Unten steht immer ein Rekord, groß genug zum Lesen, alle paar Sekunden der nächste
func _rekord_zeigen() -> void:
	rekorde.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # ist schon übersetzt, dahinter stehen Namen
	rekorde.text = "" if rek_texte.is_empty() else tr("Rekord:  ") + main.SPRACHE.komma(main.SPRACHE.verdecken(rek_texte[rek_i % rek_texte.size()]))


## Freier Platz am Camp-Rand, Vorderseite zur Camp-Mitte (nichts darf ineinander stecken)
func _platz() -> void:
	if main.lager_platz(node, PLATZ):  # Update 132: fester Platz im Lagerplan
		return
	var c: Vector3 = main.CENTER
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var best := 1e9
	var wahl := node.position
	var dw := 0.0
	for abst in [15.0, 17.0, 19.0, 21.0, 24.0, 27.0, 30.0]:
		for w in 24:
			var ang := w * TAU / 24.0
			var p: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
			p.y = 0
			node.position = p
			var zu: Vector3 = Vector3(c.x, 0, c.z) - p
			node.rotation.y = atan2(-zu.x, -zu.z)
			var s: float = main.stationen._treffer(node, alle, PLATZ).size() * 1000.0 + p.distance_to(main.RADIO_POS)  # gern nah am Radio
			if s < best:
				best = s
				wahl = p
				dw = node.rotation.y
	node.position = wahl
	node.rotation.y = dw


func _process(delta: float) -> void:
	if node == null or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 5.5) or (platziert == 1 and platz_t > 9.0):  # nach Bäumen, Holzhof und Deko
		platziert += 1
		_platz()
	rek_t += delta
	if rek_t > 5.0 and rekorde:
		rek_t = 0.0
		rek_i += 1
		_rekord_zeigen()
	acc -= delta
	if acc <= 0.0:
		acc = 1.0
		var s := str(main.stats) + str(main.prog.get("erf", [])) + str(main.prog.get("rek", {}))
		if s != sig:
			sig = s
			auffrischen()
	if not headless and _schaut():
		_karte()


func _schaut() -> bool:
	return _blick(REGAL, 5.0)


## Steht jemand davor und liest die Rangliste? Am Handy geht dann die Aufgaben-Anzeige weg, sie läge auf dem Rand der Tafel (touch.gd)
func liest() -> bool:
	return node != null and (_blick(TAFEL, 8.0) or _blick(REGAL, 8.0))


func _blick(wohin: Vector3, weit: float) -> bool:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	if main._flat(lp.global_position).distance_to(main._flat(node.global_transform * wohin)) > weit:
		return false
	var fw: Vector3 = -lp.cam.global_transform.basis.z
	return fw.dot((node.global_transform * (wohin + Vector3(0, 1.2, 0)) - lp.cam.global_position).normalized()) > 0.8


func _karte() -> void:
	var st = main.stationen
	if st == null:
		return
	var done: Array = main.prog.get("erf", [])
	var s := "[b]Pokalregal[/b]  %d von %d Pokalen\nJeder Erfolg stellt einen Pokal hierher." % [done.size(), main.ERFOLGE.size()]
	var n := 0
	for e in main.ERFOLGE:
		if not e[0] in done and n < 2:
			s += "\n[color=#6b4a1e]Fehlt: [b]%s[/b]: %s[/color]" % [e[1], e[2]]
			n += 1
	st.fremd = [node.global_transform * (REGAL + Vector3(1.8, 1.4, 0)), main.icon_tex("st_truhe"), s, true]  # rechts hängt die Rangliste


## Prüf-Hilfe (--u112check)
func pruef() -> Array:
	return main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)
