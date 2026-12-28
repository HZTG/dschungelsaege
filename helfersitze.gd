extends Node
## Helfer-Plan "Holz-Shabtis" (wie die Shabtis in "How They Built the Pyramids"): jeder Arbeitsort hat sichtbare Sitze.
## Ein Sitz ist ein Holzpflock neben dem Arbeitsort: leer = nur Holz, belegt = Fähnchen in der Farbe des Helfers
## (Name am Fähnchen nur beim Hinschauen). Trägt man einen Helfer an einen Ort und setzt ihn ab, bekommt er den Beruf
## des Orts (helfermarkt._absetzen). Ist kein Sitz frei, geht es nicht. Fäller im Wald brauchen keinen Sitz (Fahne am Posten).
## Die Pflöcke suchen sich selbst einen freien Platz am Ort: nichts darf ineinander stecken (auch nicht im Ort selbst).

var main: Node
## Beruf -> [Sitze, Reichweite zum Absetzen (m)]
const ORTE := {"saeger": [2, 4.2], "pflanzer": [2, 4.0], "koehler": [1, 4.0], "spaeher": [1, 3.2], "traeger": [1, 3.6], "fahrer": [1, 6.0]}
const PFLOCK_BOX := AABB(Vector3(-0.4, 0.05, -0.4), Vector3(0.8, 1.35, 0.8))
const HOLZ := Color(0.5, 0.33, 0.18)

var pfloecke := {}  # Beruf -> [{node, fahne, tuch, lb}]
var lage := {}      # Beruf -> letzte Lage des Orts (neu suchen, wenn er umgezogen ist)
var acc := 0.0


## Knoten des Arbeitsorts (null = noch nicht gebaut)
func ort(b: String) -> Node3D:
	var bf = main.berufe
	match b:
		"saeger":
			return main.helfer2.node if main.helfer2 else null
		"pflanzer":
			return bf.bschule if bf else null
		"koehler":
			return bf.meiler if bf else null
		"spaeher":
			return bf.erk.ausguck if bf and bf.erk else null
		"traeger":
			return main.regal.node if main.regal else null
		"fahrer":  # der Parkplatz, nicht der Laster: der fährt weg
			return bf.fahrer.stand if bf and bf.fahrer and main.baustellen.steht("holzhof") else null
	return null


## Mitte des Orts (lokal)
func _mitte(b: String) -> Vector3:
	return Vector3(1.2, 0, 0) if b == "saeger" else Vector3.ZERO


func mitte(b: String) -> Vector3:
	var n := ort(b)
	return main._flat(n.global_transform * _mitte(b)) if n else Vector3.INF


## Hier arbeiten die Helfer selbst (Welt): da kommt kein Pflock hin
func _meiden(b: String) -> Array:
	var n := ort(b)
	var out := []
	match b:
		"saeger":
			for p in main.helfer2.SAEGE_SLOT + main.helfer2.STAPEL_SLOT:
				out.append(n.global_transform * p)
		"pflanzer":
			for s in main.berufe.SLOTS.size():
				out.append(main.berufe._slot_stand(s))
		"koehler":
			out.append(n.global_transform * (main.berufe.HOLZSTOSS + Vector3(-0.9, 0, 0)))
			out.append(n.global_transform * Vector3(0, 0, -1.9))
		"spaeher":
			out.append(n.global_transform * Vector3(0, 0, -1.9))
		"traeger":
			out.append(main.berufe._regal_vorn())
			out.append(main.berufe._regal_vorn() + Vector3(1.2, 0, 0))
		"fahrer":  # Türen, Heck und die Ausfahrt bleiben frei
			for p in main.laster.TUER + [main.laster.HINTEN, Vector3(0, 0, -5.0)]:
				out.append(n.global_transform * p)
	return out


## Welcher Arbeitsort ist bei pos? "" = keiner
func ort_bei(pos: Vector3) -> String:
	var best := ""
	var bd := INF
	for b in ORTE:
		var m := mitte(b)
		if m == Vector3.INF:
			continue
		var d: float = main._flat(pos).distance_to(m)
		if d < float(ORTE[b][1]) and d < bd:
			bd = d
			best = b
	return best


## Wer sitzt an diesem Ort? (Crew-Nummern)
func wer(b: String) -> Array:
	var out := []
	var hw: Array = main.prog.get("hw", [])
	for k in hw.size():
		if main.hw_job(hw[k]) == b:
			out.append(k)
	return out


## Ist ein Sitz frei für Helfer i? (sein eigener zählt nicht)
func frei(b: String, i: int) -> bool:
	var n := 0
	for k in wer(b):
		if k != i:
			n += 1
	return n < int(ORTE.get(b, [0])[0])


func sitze(b: String) -> int:
	return int(ORTE.get(b, [0])[0])


# ================================================================ Pflöcke (alle)

func _process(delta: float) -> void:
	if main == null or not main.in_game:
		return
	acc -= delta
	if acc > 0.0:
		return
	acc = 0.5
	for b in ORTE:
		var n := ort(b)
		if n == null or not n.is_inside_tree():
			continue
		var l: Transform3D = n.global_transform
		if not lage.has(b) or not (lage[b] as Transform3D).is_equal_approx(l):
			lage[b] = l
			_bauen(b, n)
		_zeigen(b)


func _bauen(b: String, n: Node3D) -> void:
	for p in pfloecke.get(b, []):
		(p.node as Node3D).free()  # sofort weg, sonst blockieren die alten Pflöcke die neue Suche
	var liste := []
	var stellen := _stellen(b, n)
	for lokal in stellen:
		var pn := Node3D.new()
		pn.name = "Arbeitssitz"
		n.add_child(pn)
		pn.position = lokal
		pn.global_rotation = Vector3.ZERO
		main._mesh(main._cyl(0.15, 0.18, 0.5, 10), Vector3(0, 0.25, 0), HOLZ, pn)
		main._mesh(main._cyl(0.16, 0.16, 0.04, 10), Vector3(0, 0.5, 0), Color(0.68, 0.5, 0.3), pn)  # helle Schnittfläche oben
		var fahne := Node3D.new()
		pn.add_child(fahne)
		main._mesh(main._cyl(0.022, 0.022, 0.8, 6), Vector3(0, 0.9, 0), Color(0.35, 0.22, 0.12), fahne)
		var bm := BoxMesh.new()
		bm.size = Vector3(0.34, 0.22, 0.02)
		var tuch: MeshInstance3D = main._mesh(bm, Vector3(0.19, 1.17, 0), Color.WHITE, fahne)
		var lb := Label3D.new()
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 26
		lb.outline_size = 8
		lb.position = Vector3(0, 1.55, 0)
		lb.visibility_range_end = 20.0
		lb.visible = false
		pn.add_child(lb)
		liste.append({"node": pn, "fahne": fahne, "tuch": tuch, "lb": lb})
	pfloecke[b] = liste


## Freie Stellen rund um die Mitte des Orts (lokal): kein Modell, kein Baum, nicht da, wo Helfer arbeiten
func _stellen(b: String, n: Node3D) -> Array:
	var alle: Array = _modelle()
	var meiden := _meiden(b)
	var probe := Node3D.new()
	main.add_child(probe)
	var out := []
	var gefunden := []
	var reich: float = float(ORTE[b][1]) - 0.4
	for r in [1.4, 1.8, 2.2, 2.6, 3.0, 3.4, 3.8]:
		if float(r) > reich or out.size() >= sitze(b):
			break
		for w in 20:
			if out.size() >= sitze(b):
				break
			var a := w * TAU / 20.0
			var lokal: Vector3 = _mitte(b) + Vector3(cos(a), 0, sin(a)) * float(r)
			var welt: Vector3 = main._flat(n.global_transform * lokal)
			if not _frei(welt, probe, alle, meiden, gefunden):
				continue
			gefunden.append(welt)
			out.append(lokal)
	probe.queue_free()
	return out


func _frei(welt: Vector3, probe: Node3D, alle: Array, meiden: Array, gefunden: Array) -> bool:
	for m in meiden:
		if main._flat(m).distance_to(welt) < 1.0:
			return false
	for g in gefunden:
		if (g as Vector3).distance_to(welt) < 0.9:
			return false
	if main._dist_c(welt) > main.ZR[0] - 1.0:
		return false
	for i in main._trees_near(welt, 4.0):
		if main.t_state[i] == 0 and main.tree_pos(i).distance_to(welt) < main.tree_r(i) + 0.5:
			return false
	probe.global_position = welt
	return main.stationen._treffer(probe, alle, PFLOCK_BOX).is_empty()


## Alle Modelle außer den Helfern selbst (die laufen herum)
func _modelle() -> Array:
	var helfer := []
	for v in main.worker_vis:
		helfer.append(v.node)
	return main.find_children("*", "MeshInstance3D", true, false).filter(func(mi):
		for h in helfer:
			if (h as Node).is_ancestor_of(mi):
				return false
		return true)


## Belegt = Fähnchen in der Farbe der Helfer-Art, Name nur beim Hinschauen
func _zeigen(b: String) -> void:
	var leute := wer(b)
	var hw: Array = main.prog.get("hw", [])
	var liste: Array = pfloecke.get(b, [])
	for j in liste.size():
		var p: Dictionary = liste[j]
		var da := j < leute.size()
		(p.fahne as Node3D).visible = da
		if not da:
			p.lb.visible = false
			continue
		var h: Dictionary = hw[int(leute[j])]
		var kind := clampi(int(h.get("k", 0)), 0, main.HELPERS.size() - 1)
		if int(p.get("kind", -1)) != kind:
			p.kind = kind
			(p.tuch as MeshInstance3D).material_override = main._mat(main.HELPERS[kind].color)
		p.lb.text = str(h.n)
		p.lb.visible = main.helfer2.zeig((p.node as Node3D).global_position + Vector3(0, 1.2, 0))


## Prüf-Hilfe: stecken Pflöcke in etwas? (für --u109check und den Selbsttest)
func pruef() -> Array:
	var out := []
	var alle: Array = _modelle()
	for b in pfloecke:
		if (pfloecke[b] as Array).size() < sitze(b):
			out.append("%s: nur %d von %d Sitzen" % [b, (pfloecke[b] as Array).size(), sitze(b)])
		for p in pfloecke[b]:
			for z in main.stationen._treffer(p.node, alle, PFLOCK_BOX):
				out.append("%s: Sitz steckt in %s" % [b, z.get_path()])
	return out
