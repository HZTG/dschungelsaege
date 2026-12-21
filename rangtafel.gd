extends Node
## Update 106 Rangliste als Holztafel im Camp + Pokal-Regal (ersetzt den Ranglisten-Reiter im Inventar).
## Tafel: eingeschnitzte Namen, Spalten Gefälltes Holz / Geld / Größter Baum, Platz 1-3 mit Medaillen-Nägeln,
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
const SPALTEN := [2.05, -0.45, -1.5, -2.3]  # x (Tafel, von vorne gesehen links = +x): Name, Holz, Geld, Baum
## Erfolg -> [Pokal-Art, Metall]
const POKAL := {
	"baum1": ["Cup", "Bronze"], "baum100": ["Baum", "Bronze"], "baum1k": ["Baum", "Silber"], "baum10k": ["Baum", "Gold"],
	"boss1": ["Axt", "Silber"], "zone3": ["Stern", "Bronze"], "zone6": ["Stern", "Silber"], "zone10": ["Stern", "Gold"],
	"mio": ["Cup", "Silber"], "mrd": ["Cup", "Gold"], "blatt": ["Blatt", "Gold"], "buch10": ["Krone", "Bronze"],
	"licht5": ["Krone", "Silber"], "seiten": ["Krone", "Gold"], "helfer20": ["Axt", "Bronze"], "basis3": ["Blatt", "Silber"],
	"team": ["Cup", "Gold"], "kapi": ["Axt", "Gold"],
}
const SCHNITZ := Color(0.27, 0.15, 0.06)

var node: Node3D
var zeilen: Array = []   # je Zeile [Name, Holz, Geld, Baum] als Label3D
var rekorde: Label3D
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


func bauen() -> void:
	node = Node3D.new()
	node.name = "Rangtafel"
	main.add_child(node)
	var t := _teil("Tafel", TAFEL)
	var r := _teil("Regal", REGAL)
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
	_schild("RANGLISTE", t, Vector3(0, 3.06, -0.1), 34)
	var kopf := ["Holzfäller", "Gefälltes Holz", "Geld", "Größter Baum"]
	for k in 4:
		var l := _schild(kopf[k], t, Vector3(SPALTEN[k], 2.83, -0.1), 15)
		if k == 0:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for i in ZEILEN:
		var z := []
		for k in 4:
			var l := _schild("", t, Vector3(SPALTEN[k], 2.5 - i * 0.32, -0.1), 22 if i < 3 else 19)
			if k == 0:
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			z.append(l)
		zeilen.append(z)
	rekorde = _schild("", t, Vector3(0, 0.82, -0.1), 13)
	_schild("POKALE", r, Vector3(0, 2.34, -0.37), 22)
	var i := 0
	for e in main.ERFOLGE:
		var x := 1.15 - (i % 6) * 0.46  # von vorne gesehen von links nach rechts, oberstes Fach zuerst
		var y := 1.53 - (i / 6) * 0.7
		var pz := []
		pz = POKAL.get(e[0], ["Cup", "Bronze"])
		var p := MeshInstance3D.new()
		p.mesh = main.glb_mesh(GLB, "Pokal%s_%s" % pz)
		p.position = Vector3(x, y, -0.02)
		p.visible = false
		r.add_child(p)
		pokale[e[0]] = p
		var s := _schild(str(e[1]), r, Vector3(x, y - 0.05, -0.275), 8)  # Schild vorne an der Brett-Kante
		s.pixel_size = 0.003
		i += 1
	_platz()
	auffrischen()


func _teil(teil: String, pos: Vector3) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, teil)
	mi.position = pos
	node.add_child(mi)
	return mi


## Eingeschnitzte Schrift: dunkles Holz, kein Rand, dicht vor dem Brett
func _schild(text: String, parent: Node3D, pos: Vector3, size: int) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0055
	l.modulate = SCHNITZ
	l.outline_size = 0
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
		if i >= names.size():
			for l in z:
				l.text = ""
			if i == 0:
				z[0].text = "Noch niemand - fällt Bäume!"
			continue
		var st: Dictionary = main.stats[names[i]]
		z[0].text = "%d. %s" % [i + 1, str(names[i]).left(14)]
		z[1].text = main.fmt(float(st.get("holz", 0)))
		z[2].text = main.fmt(float(st.get("geld", 0.0)))
		z[3].text = ("%d m" % roundi(float(st.get("gross", 0.0)))) if float(st.get("gross", 0.0)) > 0.0 else "-"
	var rk: Dictionary = main.prog.get("rek", {})
	var rt := ""
	for k in main.RECORDS:
		if rk.has(k):
			var v: Array = rk[k]
			rt += "%s: %s (%s)     " % [main.RECORDS[k], main.fmt(float(v[0])) if k == "verkauf" else str(int(v[0])), v[1]]
	rekorde.text = ("Rekorde:  " + rt.strip_edges()) if rt != "" else ""
	var done: Array = main.prog.get("erf", [])
	for e in pokale:
		(pokale[e] as Node3D).visible = e in done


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
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	if main._flat(lp.global_position).distance_to(main._flat(node.global_transform * REGAL)) > 5.0:
		return false
	var fw: Vector3 = -lp.cam.global_transform.basis.z
	return fw.dot((node.global_transform * (REGAL + Vector3(0, 1.2, 0)) - lp.cam.global_position).normalized()) > 0.8


func _karte() -> void:
	var st = main.stationen
	if st == null:
		return
	var done: Array = main.prog.get("erf", [])
	var s := "[b]Pokal-Regal[/b]  %d von %d Pokalen\nJeder Erfolg stellt einen Pokal hierher." % [done.size(), main.ERFOLGE.size()]
	var n := 0
	for e in main.ERFOLGE:
		if not e[0] in done and n < 3:
			s += "\n[color=#6b4a1e]Fehlt: [b]%s[/b] - %s[/color]" % [e[1], e[2]]
			n += 1
	st.fremd = [node.global_transform * (REGAL + Vector3(1.8, 1.4, 0)), main.icon_tex("st_truhe"), s]


## Prüf-Hilfe (--u112check)
func pruef() -> Array:
	return main.stationen._treffer(node, main.find_children("*", "MeshInstance3D", true, false), PLATZ)
