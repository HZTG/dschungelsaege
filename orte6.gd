extends Node
## Update 115 Die letzten Fenster ohne Ort bekommen einen Platz in der Welt (Pyramiden-Prinzip: hinschauen -> Karte daneben,
## Fenster nur, wenn man wirklich blättern muss):
## - Lesepult mit dem offenen Tagebuch: Karte zeigt Seiten und Erfolge, [E] schlägt dein Tagebuch auf (tageblatt.gd), Legende und Erfolge sind ein Lesezeichen weiter.
## - Kartentisch mit dem Relief aller Zonen-Ringe (sonst Taste M): kleine Pins zeigen live, wo jeder gerade ist.
## - Team-Brett (sonst Taste T): auf jedem Zettel steht ein Mitspieler mit Ort und Rucksack, [E] für Emotes/Geschenke.

var main: Node
var w: Node
var headless := DisplayServer.get_name() == "headless"
const PLAETZE := {
	"pult": AABB(Vector3(-0.6, 0.1, -0.6), Vector3(1.2, 1.4, 1.2)),
	"karte": AABB(Vector3(-1.45, 0.1, -1.45), Vector3(2.9, 1.5, 2.9)),
	"brett": AABB(Vector3(-2.0, 0.1, -0.5), Vector3(4.0, 3.6, 1.0)),
}
const BRETT := 1.34        # so viel größer als das Modell steht das Team-Brett da
const FENSTER := {"pult": "tagebuch", "karte": "weltkarte", "brett": "team"}
const PIN_FARBEN := [Color(0.9, 0.2, 0.15), Color(0.2, 0.45, 0.9), Color(0.25, 0.75, 0.3), Color(1.0, 0.8, 0.15), Color(0.8, 0.35, 0.9), Color(1, 1, 1)]

var dinge := {}             # "pult"/"karte"/"brett" -> Node3D
var pult_lbl: Label3D
var zettel: Array = []      # Label3D je Feld
var zettel_name: Array = [] # der Name darüber
const ZETTEL_B := 145.0
var pins: Array = []        # MeshInstance3D
var acc := 0.0
var platz_t := 0.0
var platziert := 0


func bauen() -> void:
	for k in ["pult", "karte", "brett"]:
		var n := Node3D.new()
		n.name = {"pult": "Lesepult", "karte": "Kartentisch", "brett": "TeamBrett"}[k]
		main.add_child(n)
		dinge[k] = n
	w.modell("Lesepult", dinge.pult, Vector3.ZERO, AABB(Vector3(-0.35, 0, -0.3), Vector3(0.7, 1.2, 0.6)), w.PLATZ_GLB)
	var kipp := Node3D.new()  # Schrift liegt auf der aufgeschlagenen Seite
	kipp.position = Vector3(0, 1.24, 0)
	kipp.rotation.x = 1.2
	dinge.pult.add_child(kipp)
	pult_lbl = w.schild("", Vector3(0, 0, -0.06), kipp, 14)
	w.modell("Kartentisch", dinge.karte, Vector3.ZERO, AABB(Vector3(-1.35, 0, -1.35), Vector3(2.7, 1.05, 2.7)), w.PLATZ_GLB)
	w.schild("WELTKARTE", Vector3(0, 0.96, -1.37), dinge.karte, 22)
	for i in 6:
		var p = w.modell("KartenPin", dinge.karte)
		p.material_override = main._mat(PIN_FARBEN[i])
		p.visible = false
		pins.append(p)
	# Update 159 ("Unser Team", heute Team-Brett, war nicht lesbar): Brett ein Drittel größer, dunkle Schrift, die den ganzen Zettel füllt
	w.modell("TeamBrett", dinge.brett, Vector3.ZERO, AABB(Vector3(-1.4, 0, -0.2), Vector3(2.8, 2.5, 0.4)), w.PLATZ_GLB).scale = Vector3.ONE * BRETT
	w.schild("TEAMBRETT", Vector3(0, 2.27, -0.12) * BRETT, dinge.brett, 80, Color(0.16, 0.08, 0.02))
	for i in 4:
		var o := Vector3(0.93 - i * 0.62, 1.6, -0.1) * BRETT
		var nm = w.schild("", o + Vector3(0, 0.16, 0), dinge.brett, 38)  # Update 196: eigene Zeile, damit nur ein langer Name kleiner wird
		nm.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		zettel_name.append(nm)
		var l = w.schild("", o - Vector3(0, 0.08, 0), dinge.brett, 38)
		l.width = ZETTEL_B
		l.line_spacing = -6.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		zettel.append(l)
	_platz()


func _platz() -> void:
	if dinge.is_empty():
		return
	var f: Vector3 = main.FIRE_POS
	w.platz(dinge.karte, PLAETZE.karte, f, [7.0, 8.5, 10.0, 12.0], f)
	w.platz(dinge.pult, PLAETZE.pult, dinge.karte.position, [3.2, 4.0, 5.0], f)
	w.platz(dinge.brett, PLAETZE.brett, f, [8.0, 9.5, 11.0, 13.0, 15.0], f)


func plaetze() -> Array:
	var out := []
	for k in dinge:
		out.append([dinge[k], PLAETZE[k]])
	return out


func _process(delta: float) -> void:
	if dinge.is_empty() or not main.in_game:
		return
	platz_t += delta
	if (platziert == 0 and platz_t > 6.5) or (platziert == 1 and platz_t > 11.5):
		platziert += 1
		_platz()
	if headless:
		return
	acc += delta
	if acc < 0.3:
		return
	acc = 0.0
	var lp = main.local_player
	if lp == null or main._flat(lp.global_position).distance_to(main._flat(main.FIRE_POS)) > 60.0:
		return
	_pins()
	_zettel()
	pult_lbl.text = "Legende %d / %d\nErfolge %d / %d" % [main.prog.get("buch", []).size(), main.TAGEBUCH.size(), main.prog.get("erf", []).size(), main.ERFOLGE.size()]


## Pins auf dem Relief: wo ist wer (Camp in der Mitte, äußerster Ring = letzte Zone)
func _pins() -> void:
	var r_max: float = main.ZR[main.ZR.size() - 1]
	var i := 0
	for pl in main.players_node.get_children():
		if i >= pins.size():
			break
		var v: Vector3 = main._flat(pl.global_position) - main._flat(main.CENTER)
		var d := v.length()
		var t := sqrt(clampf(d / r_max, 0.0, 1.0))  # innen etwas größer, damit das Camp nicht klebt
		var p: Vector3 = (v.normalized() if d > 0.1 else Vector3.ZERO) * t * 1.12
		(pins[i] as Node3D).position = Vector3(p.x, 1.08 + 0.12 * (1.0 - t), p.z)
		(pins[i] as Node3D).visible = true
		i += 1
	for j in range(i, pins.size()):
		(pins[j] as Node3D).visible = false


func _zettel() -> void:
	var ps: Array = main.players_node.get_children()
	for i in zettel.size():
		var l: Label3D = zettel[i]
		if i >= ps.size():
			l.text = "Noch\nfrei"
			zettel_name[i].text = ""
			continue
		var pl = ps[i]
		var z: int = main.zone_at(pl.global_position)
		var wo := "im Camp" if main._flat(pl.global_position).distance_to(main._flat(main.CENTER)) < main.ZR[0] else (tr("Zone %d") % z)
		var nm: Label3D = zettel_name[i]
		if nm.text != str(pl.player_name) and main.font_bold:
			nm.text = str(pl.player_name)
			nm.font_size = mini(38, int(38.0 * ZETTEL_B / maxf(1.0, main.font_bold.get_string_size(nm.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x)))  # nie umbrechen
		l.text = "%s\n%d %s" % [tr(wo), int(main.carry.get(pl.peer_id, 0)), tr("Holz")]  # Größe und Farbe macht schrift.gd


func _naechstes(pos: Vector3) -> String:
	var ks := dinge.keys()
	var i: int = main.interact.bester(ks.map(func(k): return [dinge[k].global_position + Vector3(0, 1.0 if k != "brett" else 1.5, 0), 3.2 if k != "karte" else 3.6, 0.7]))
	return ks[i] if i >= 0 else ""


func target(pos: Vector3) -> Array:
	if dinge.is_empty():
		return []
	var k := _naechstes(pos)
	return [] if k == "" else ["w6", "orte", k]


func prompt(t: Array) -> String:
	return {"pult": "[E] Dein Tagebuch lesen", "karte": "[E] Weltkarte groß ansehen", "brett": "[E] Teambrett: winken, Geschenke"}.get(str(t[2]), "")


func use(t: Array) -> void:
	if str(t[2]) == "pult":  # Update 223: eine Seite je Tag, die Erfolge sind ein Lesezeichen weiter
		main.funktionen.stimmung.blatt.auf()
		return
	main.open_overlay(FENSTER.get(str(t[2]), ""))


func blick() -> Array:
	if dinge.is_empty():
		return []
	if w.schaut(dinge.pult.global_position + Vector3(0, 1.2, 0), 7.0, 0.9):
		var s := "[b]Tagebuch[/b]\nLegende: [b]%d[/b] von %d Seiten (jede +1 %% Geld für immer)\nErfolge: [b]%d[/b] von %d" % [
			main.prog.get("buch", []).size(), main.TAGEBUCH.size(), main.prog.get("erf", []).size(), main.ERFOLGE.size()]
		s += "\n[color=#6b4a1e]Seiten fallen selten aus Baumkronen.[/color]"
		return [dinge.pult.global_position + Vector3(0, 1.6, 0) + dinge.pult.global_transform.basis.x * 0.8, main.icon_tex("item_seite"), s]
	if w.schaut(dinge.karte.global_position + Vector3(0, 1.1, 0), 8.0, 0.88):
		var s2 := "[b]Kartentisch[/b]  ·  Zone %d von %d offen" % [main.unlocked_zone, main.MAX_ZONE]
		var namen := []
		var i := 0
		for pl in main.players_node.get_children():
			if i < PIN_FARBEN.size():
				namen.append("[color=#%s]%s[/color]" % [PIN_FARBEN[i].darkened(0.35).to_html(false), str(pl.player_name)])
			i += 1
		s2 += "\nPins: " + ", ".join(namen)
		return [dinge.karte.global_position + Vector3(0, 1.8, 0) + dinge.karte.global_transform.basis.x * 1.6, main.icon_tex("item_karte"), s2]
	if w.schaut(dinge.brett.global_position + Vector3(0, 1.6, 0), 8.0, 0.88):
		return [dinge.brett.global_position + Vector3(0, 2.0, 0) + dinge.brett.global_transform.basis.x * 1.8, main.icon_tex("helfer0"),
			"[b]Teambrett[/b]  ·  %d im Spiel\nAuf jedem Zettel: wo jemand ist und was er trägt.\n[E]: winken und Geschenke aus dem Rucksack." % main.players_node.get_child_count()]
	return []
