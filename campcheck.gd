extends RefCounted
## Update 109 Camp-Prüfung (--u109check, Adrian: "nichts darf ineinander stecken").
## Prüft ALLE sichtbaren Modelle im Camp paarweise: Modelle in Modellen, Wege durch Häuser, Z-Fighting flacher Platten.
## Ein "Ding" ist eine Station (station_*) oder sonst der höchste Knoten unter main, dessen Modelle zusammen höchstens
## GRUPPE_MAX breit sind (Holzhof, Laterne, Zaunstück ...). Teile eines Dings dürfen sich berühren, verschiedene nicht.
## Stufe 1: gedrehte Boxen (im Raum beider Meshes). Stufe 2 für die Kandidaten: echte konvexe Hüllen über die Physik
## (runder Teich, schräge Dächer), Eindringtiefe aus den Kontaktpunkten.

const R := 104.0            # Camp-Radius für die Prüfung (Basis-Stufe 2 + neues Viertel)
const GRUPPE_MAX := 16.0   # breiter = Sammel-Knoten, dann zählen seine Kinder einzeln
const BERUEHR := 0.06      # weniger Eindringtiefe = nur berühren (steht auf / lehnt an)
const ZFIGHT := 0.012      # flache Platten mit weniger Höhenunterschied flimmern
const ZELLE := 6.0
const PRUEF_LAYER := 1 << 19
## Bewegliche Figuren und absichtlich Verschachteltes (Teil von Pfad oder Mesh-Name)
const ERLAUBT := ["Hallenbau", "Laub", "Eichhoernchen", "QuadMesh", "kunden:", "helfer:", "Players", "Frosch", "Pfau", "Worker", "Helfer", "Kunde", "affe:", "Affe", "Monkey", "Tier", "Papagei", "Huhn", "Ente", "Schubkarre",
	"Arbeiter", "KranArm", "KranLast", "halle:Hebel", "halle:TischTafel", "SternAn", "SternAus"]  # Gelenke und angeschraubte Teile


static func pruef(main: Node, um = null, weite := R) -> Array:
	await main.get_tree().process_frame  # erst abräumen lassen, was gerade neu gebaut wurde (alte Wege)
	var mitte: Vector3 = main.CENTER if um == null else um
	if main.fab_root:
		main.fab_root.set_meta("camp_ding", true)  # Fabrik-Halle ist offen und als Ganzes gebaut: Maschinen stehen drin
	var teile := []  # {mi, g (Ding-Knoten), xf, box (lokal), welt, gw (Welt-Box des Dings), flach}
	var spann := {}
	var namen := {}  # Mesh -> "datei:Objekt"
	for datei in main._glb_cache:
		for k in main._glb_cache[datei]:
			if main._glb_cache[datei][k] is Mesh:
				namen[main._glb_cache[datei][k]] = "%s:%s" % [str(datei).get_file().get_basename(), k]
	var lose := {}  # liegende Drops (Holz, Items) sind keine Camp-Objekte
	for d in main.drops.values():
		lose[d["node"]] = true
	for mi in main.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null or lose.has(mi):
			continue
		var w: AABB = mi.global_transform * mi.get_aabb()
		if w.size.length() > 40.0 or Vector2(w.get_center().x - mitte.x, w.get_center().z - mitte.z).length() > weite:
			continue
		if (main.players_node and main.players_node.is_ancestor_of(mi)) or (main.piece_root and main.piece_root.is_ancestor_of(mi)):
			continue  # Spieler und selbst Gebautes
		var p: Node = mi
		while p != null and p != main:
			spann[p] = w if not spann.has(p) else (spann[p] as AABB).merge(w)
			p = p.get_parent()
		if p == null:
			continue
		var mn: String = namen.get(mi.mesh, mi.mesh.resource_name if mi.mesh.resource_name != "" else mi.mesh.get_class())
		teile.append({"mi": mi, "mesh": mi.mesh, "xf": mi.global_transform, "box": mi.get_aabb(), "welt": w, "flach": w.size.y < 0.15, "name": mn, "frei": _erlaubt(mi, mn)})
	var mm_teile := []  # Update 109: MultiMesh-Instanzen (Zaun, Holzstapel, Laternen) zählen einzeln, jede ist ein eigenes Ding
	for mmi in main.get_children():
		if not (mmi is MultiMeshInstance3D) or not (mmi.has_meta("camp_mm") or mmi.has_meta("camp_mm_licht")) or mmi.multimesh == null or not mmi.visible:
			continue
		var mm: MultiMesh = mmi.multimesh
		var xfs: Array = mmi.get_meta("xfs", [])
		for i in xfs.size():
			var xf: Transform3D = mmi.global_transform * (xfs[i] as Transform3D)
			var w: AABB = xf * mm.mesh.get_aabb()
			mm_teile.append({"mi": mmi, "mesh": mm.mesh, "xf": xf, "box": mm.mesh.get_aabb(), "welt": w, "flach": false, "name": str(mmi.name), "frei": false, "g": mmi, "gw": w, "inst": i})
	for t in teile:
		var kette := []
		var p: Node = t.mi
		while p != main:
			kette.push_front(p)
			p = p.get_parent()
		t.g = t.mi
		for k in kette:
			var s: AABB = spann[k]
			if str(k.name).begins_with("station_") or k.has_meta("camp_ding") or maxf(s.size.x, s.size.z) <= GRUPPE_MAX:
				t.g = k
				break
		t.gw = spann[t.g]
	teile.append_array(mm_teile)
	var gitter := {}
	for i in teile.size():
		var w: AABB = teile[i].welt
		for gx in range(floori(w.position.x / ZELLE), floori(w.end.x / ZELLE) + 1):
			for gz in range(floori(w.position.z / ZELLE), floori(w.end.z / ZELLE) + 1):
				var key := Vector2i(gx, gz)
				if not gitter.has(key):
					gitter[key] = []
				gitter[key].append(i)
	var kand := []
	var gesehen := {}
	for key in gitter:
		var l: Array = gitter[key]
		for ai in l.size():
			for bi in range(ai + 1, l.size()):
				var paar := Vector2i(mini(l[ai], l[bi]), maxi(l[ai], l[bi]))
				if gesehen.has(paar):
					continue
				gesehen[paar] = true
				var z: Dictionary = _paar(main, teile[l[ai]], teile[l[bi]])
				if not z.is_empty():
					kand.append(z)
	await _verfeinern(main, kand)
	var treffer := {}  # je Ding-Paar und Art nur der tiefste Treffer
	for z in kand:
		if z.tiefe <= BERUEHR and z.art != "ZFIGHT":
			continue
		if (_name(main, z.a) + _name(main, z.b)).contains("Waescheleine") and [String(z.a.g.name), String(z.b.g.name)].any(func(n): return n.begins_with("Waesche") and not n.begins_with("Waescheleine")):
			continue   # Update 224: die Wäsche hängt auf ihrer Leine (regenleute.gd)
		var k := "%s|%s|%s" % [z.art, z.a.g.get_instance_id(), z.b.g.get_instance_id()]
		if not treffer.has(k) or float(treffer[k].tiefe) < float(z.tiefe):
			treffer[k] = z
	var out := []
	var baum_dinge := {}
	for t in teile:  # Bäume (MultiMesh, nicht in den Meshes): steht ein Ding oder Weg auf einem Baum?
		if t.mi.has_meta("weg_ziel") or not t.flach:
			var w: AABB = t.welt
			if w.position.y > 1.5 or baum_dinge.has(t.g) or t.frei:
				continue
			var bx: AABB = t.box
			var xf: Transform3D = t.xf
			var pts := [xf * bx.get_center()]  # gedrehte Box: ihre echten Ecken, nicht die der Welt-AABB
			for i in [0, 1, 4, 5]:  # die vier unteren Ecken
				pts.append(xf * bx.get_endpoint(i))
			if t.mi.has_meta("weg_ziel"):  # Weg: auch entlang der Mitte
				for f in range(1, 8):
					pts.append(xf * Vector3(bx.get_center().x, 0, lerpf(bx.position.z, bx.end.z, f / 8.0)))
			if pts.any(func(q): return main._tree_near(Vector3(q.x, 0, q.z), 0.3)) and not t.mi.has_meta("weg_ziel"):
				pts = [xf * bx.get_center()]  # an der leeren Ecke der Box steht vielleicht gar nichts: die Punkte des Modells zählen
				for v in (t.mesh as Mesh).get_faces():
					var q: Vector3 = xf * v
					if q.y < 2.0:
						pts.append(q)
			for q in pts:
				if main._tree_near(Vector3(q.x, 0, q.z), 0.3):
					baum_dinge[t.g] = true
					out.append("BAUM %s bei %s" % [_name(main, t), _p(q)])
					break
	for k in treffer:
		var z: Dictionary = treffer[k]
		var wo: Vector3 = (z.a.welt as AABB).intersection(z.b.welt).get_center()
		match z.art:
			"ZFIGHT":
				out.append("ZFIGHT %s <-> %s y=%.3f bei %s" % [_name(main, z.a), _name(main, z.b), (z.a.welt as AABB).end.y, _p(wo)])
			"WEG":
				out.append("WEG %s durch %s tiefe %.2f bei %s" % [_name(main, z.a), _name(main, z.b), z.tiefe, _p(wo)])
			_:
				out.append("IN %s <-> %s tiefe %.2f bei %s" % [_name(main, z.a), _name(main, z.b), z.tiefe, _p(wo)])
	out.sort()
	if "--u109karte" in OS.get_cmdline_user_args():
		var gs := {}
		for t in teile:
			gs[t.g] = t
		for g in gs:
			var w: AABB = gs[g].gw
			var c := w.get_center()
			var r := Vector2(c.x - mitte.x, c.z - mitte.z)
			if r.length() > 22.0:
				out.append("KARTE r=%.0f a=%.0f %s" % [r.length(), rad_to_deg(r.angle()), _name(main, gs[g])])
	var wege := 0
	for t in teile:
		wege += 1 if t.mi.has_meta("weg_ziel") else 0
	out.append("STAT %d Teile, %d Wegstücke, %d Kandidaten" % [teile.size(), wege, kand.size()])
	return out


## Stufe 1: {art, a, b, tiefe} oder {}
static func _paar(main: Node, a: Dictionary, b: Dictionary) -> Dictionary:
	var wa: AABB = a.welt
	var wb: AABB = b.welt
	if a.flach and b.flach:  # Z-Fighting: gleiche Höhe, Grundflächen überlappen
		if absf(wa.end.y - wb.end.y) >= ZFIGHT or not _xz(wa, wb, 0.05):
			return {}
		var ov := Vector2(minf(wa.end.x, wb.end.x) - maxf(wa.position.x, wb.position.x), minf(wa.end.z, wb.end.z) - maxf(wa.position.z, wb.position.z))
		if ov.x * ov.y < 0.01 or minf(ov.x, ov.y) < 0.05:
			return {}  # winzig (Mini-Modelle auf den Tischen), sieht keiner
		var ma: Material = a.mi.material_override
		if ma and ma == b.mi.material_override and ma is BaseMaterial3D and (ma as BaseMaterial3D).uv1_world_triplanar:
			return {}  # gleiches Welt-Material: deckungsgleiche Pixel, flimmert nicht
		if _tiefe(a.xf, a.box.grow(0.001), b.xf, b.box.grow(0.001)) <= 0.0:
			return {}
		if _schraeg(a) or _schraeg(b):
			return {}  # schräge Tafeln haben nur zufällig dieselbe Oberkante
		if Geometry2D.intersect_polygons(_grundriss(a), _grundriss(b)).is_empty():
			return {}  # runde Podeste: nur ihre Boxen berühren sich
		return {"art": "ZFIGHT", "a": a, "b": b, "tiefe": 1.0}
	if a.flach or b.flach:  # Weg gegen Ding: nur Wege (meta weg_ziel) zählen, auf anderen Böden steht man ja
		var weg: Dictionary = a if a.flach else b
		var ding: Dictionary = b if a.flach else a
		if not weg.mi.has_meta("weg_ziel") or (ding.welt as AABB).position.y > 1.2 or ding.frei:
			return {}
		var ziel: Vector3 = weg.mi.get_meta("weg_ziel")
		var gw: AABB = ding.gw
		if Vector2(ziel.x, ziel.z).distance_to(Vector2(gw.get_center().x, gw.get_center().z)) < maxf(gw.size.x, gw.size.z) * 0.5 + 0.5:
			return {}  # das Ziel des Wegs selbst (Weg endet an seiner Tür)
		var hoch: AABB = weg.box
		hoch.position.y = 0.0
		hoch.size.y = 1.5
		var t := _tiefe(weg.xf, hoch, ding.xf, ding.box)
		if t <= BERUEHR:
			return {}
		return {"art": "WEG", "a": weg, "b": ding, "tiefe": t, "hoch": hoch}
	if (a.g == b.g and not a.has("inst")) or not wa.intersects(wb):
		return {}
	if a.frei or b.frei:
		return {}
	if _oben(main, a.mi) == _oben(main, b.mi) and (wa.grow(0.02).encloses(wb) or wb.grow(0.02).encloses(wa)):
		return {}  # Innenausstattung einer Halle (gleiches Gebäude, ganz drin)
	var t := _tiefe(a.xf, a.box, b.xf, b.box)
	if t <= BERUEHR:
		return {}
	return {"art": "IN", "a": a, "b": b, "tiefe": t}


static func _schraeg(t: Dictionary) -> bool:
	var s: Vector3 = (t.box as AABB).size * (t.xf as Transform3D).basis.get_scale()
	return (t.welt as AABB).size.y > minf(s.x, minf(s.y, s.z)) + 0.02


## Umriss von oben
static func _grundriss(t: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for v in (t.mesh as Mesh).get_faces():
		var q: Vector3 = t.xf * v
		pts.append(Vector2(q.x, q.z))
	return Geometry2D.convex_hull(pts)


## Eindringtiefe zweier gedrehter Boxen: im Raum von A und im Raum von B schneiden, die kleinere Kante zählt
static func _tiefe(xa: Transform3D, ba: AABB, xb: Transform3D, bb: AABB) -> float:
	var b_in_a: AABB = (xa.affine_inverse() * xb) * bb
	var a_in_b: AABB = (xb.affine_inverse() * xa) * ba
	if not ba.intersects(b_in_a) or not bb.intersects(a_in_b):
		return 0.0
	var s1: Vector3 = ba.intersection(b_in_a).size * xa.basis.get_scale()
	var s2: Vector3 = bb.intersection(a_in_b).size * xb.basis.get_scale()
	return minf(minf(minf(s1.x, s1.y), s1.z), minf(minf(s2.x, s2.y), s2.z))


## Stufe 2: konvexe Hüllen beider Teile in die Physik, Eindringtiefe = größter Abstand der Kontaktpunkt-Paare
static func _verfeinern(main: Node, kand: Array) -> void:
	var koerper := []
	for z in kand:
		if z.art == "ZFIGHT":
			continue
		var sb := StaticBody3D.new()
		sb.collision_layer = PRUEF_LAYER
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = _huelle(z.b, null, z.a.welt)
		sb.add_child(cs)
		main.add_child(sb)
		sb.global_position = (z.b.xf as Transform3D).origin
		z.koerper = sb
		koerper.append(sb.get_rid())
	if koerper.is_empty():
		return
	await main.get_tree().physics_frame
	await main.get_tree().physics_frame
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for z in kand:
		if not z.has("koerper"):
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = _huelle(z.a, z.get("hoch", null), z.b.welt)
		q.transform = Transform3D(Basis(), (z.a.xf as Transform3D).origin)
		q.collision_mask = PRUEF_LAYER
		q.margin = 0.0
		var rid: RID = z.koerper.get_rid()
		var ex := []
		for r in koerper:
			if r != rid:
				ex.append(r)
		q.exclude = ex
		var pts: Array = space.collide_shape(q, 32)
		var tief := 0.0
		for i in range(0, pts.size() - 1, 2):
			tief = maxf(tief, (pts[i] as Vector3).distance_to(pts[i + 1]))
		z.tiefe = tief if not pts.is_empty() else 0.0
	for z in kand:
		if z.has("koerper"):
			z.koerper.queue_free()


## Konvexe Hülle in Welt-Ausrichtung (Drehung + Skalierung eingebacken, Ursprung = Mesh-Ursprung).
## Nur Flächen auf der Höhe des anderen Dings zählen, sonst reicht die Hülle einer Baumkrone schräg bis zum Boden.
static func _huelle(t: Dictionary, box, andere: AABB) -> ConvexPolygonShape3D:
	var b: Basis = (t.xf as Transform3D).basis
	var pts := PackedVector3Array()
	if box != null:
		for i in 8:
			pts.append(b * (box as AABB).get_endpoint(i))
	else:
		var alle: PackedVector3Array = t.mesh.get_faces()
		var y0: float = t.xf.origin.y
		for i in range(0, alle.size(), 3):
			var d := [b * alle[i], b * alle[i + 1], b * alle[i + 2]]
			var ys := d.map(func(v): return v.y + y0)
			if ys.max() >= andere.position.y and ys.min() <= andere.end.y:
				pts.append_array(PackedVector3Array(d))
		if pts.is_empty():
			for v in alle:
				pts.append(b * v)
	var s := ConvexPolygonShape3D.new()
	s.points = pts
	return s


static func _oben(main: Node, n: Node) -> Node:
	while n.get_parent() != main and n.get_parent() != null:
		n = n.get_parent()
	return n


static func _xz(a: AABB, b: AABB, rand: float) -> bool:
	return a.position.x + rand < b.end.x and b.position.x + rand < a.end.x and a.position.z + rand < b.end.z and b.position.z + rand < a.end.z


static func _erlaubt(mi: Node, mn: String) -> bool:
	var n: Node = mi
	while n != null:  # die Meta sitzt oft an der ganzen Figur, zum Beispiel an Gans Gerda
		if n.has_meta("darf_rein"):
			return true
		n = n.get_parent()
	var pfad := (str(mi.get_path()) + " " + mn).replace("Laube", "")  # die Blatt-Laube ist kein Laub
	for e in ERLAUBT:
		if pfad.contains(e):
			return true
	return false


## Ding (Gruppe) + Teil: Knoten, Mesh-Name aus der GLB, Größe, Mitte des Dings
static func _name(main: Node, t: Dictionary) -> String:
	var sz: Vector3 = (t.welt as AABB).size
	return "[%s|%s %.1fx%.1fx%.1f @%s]" % [str(main.get_path_to(t.g)).right(40), t.name, sz.x, sz.y, sz.z, _p((t.gw as AABB).get_center())]


static func _p(v: Vector3) -> String:
	return "(%.1f, %.1f, %.1f)" % [v.x, v.y, v.z]


## Ziel-Sonde (--zielsonde): stellt den Spieler an viele Punkte im Camp, dreht ihn und fragt, was [E] nehmen würde.
## Zählt, wie oft das Ding im Fadenkreuz gewinnt und ob Ziele unabhängig von der Blickrichtung gewinnen.
static func ziele(main: Node) -> Dictionary:
	var lp = main.local_player
	var mitte := Vector3.ZERO
	for k in main.station_pos:
		mitte += main._flat(main.station_pos[k])
	mitte /= maxf(main.station_pos.size(), 1)
	var r := 0.0
	for k in main.station_pos:
		r = maxf(r, main._flat(main.station_pos[k]).distance_to(mitte))
	r = minf(r + 6.0, 50.0)
	var s := {"posen": 0, "strahl_trifft": 0, "davon_baum": 0, "mit_ziel": 0, "im_fadenkreuz": 0, "fadenkreuz_gewinnt": 0, "ohne_text": 0, "orte": 0, "blind": 0}
	var gewinner := {}
	var blinde := {}
	var stumm := {}
	var kosten := 0
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			var hier := {}
			s.orte += 1
			for a in 6:
				lp.global_position = mitte + Vector3(x, 1.0, z)
				lp.velocity = Vector3.ZERO
				lp.yaw = a * TAU / 6.0
				lp.pitch = -0.25
				for i in 3:
					await main.get_tree().process_frame
				s.posen += 1
				var hit: Dictionary = lp._aim(5.0)
				if not hit.is_empty():
					s.strahl_trifft += 1
					if is_instance_valid(hit.collider) and hit.collider.has_meta("tree_index"):
						s.davon_baum += 1
				var t0 := Time.get_ticks_usec()
				var t: Array = main._interact_target()
				kosten += Time.get_ticks_usec() - t0
				main.interact.zaehlen = true
				main.interact.suche()
				main.interact.zaehlen = false
				if main.interact.kreuz_da:
					s.im_fadenkreuz += 1
				if t.is_empty():
					continue
				s.mit_ziel += 1
				if main.interact.im_kreuz:
					s.fadenkreuz_gewinnt += 1
				var key := str(t.filter(func(v): return not v is Object))
				gewinner[str(t[0])] = int(gewinner.get(str(t[0]), 0)) + 1
				hier[key] = int(hier.get(key, 0)) + 1
				if main.interact.hinweis() == "":
					s.ohne_text += 1
					stumm[key] = int(stumm.get(key, 0)) + 1
			for k in hier:
				if hier[k] >= 5:  # in (fast) jeder Richtung dasselbe Ziel = Blickrichtung egal
					s.blind += 1
					blinde[k] = int(blinde.get(k, 0)) + 1
			z += 4.0
		x += 4.0
	s["us_je_suche"] = kosten / maxi(s.posen, 1)
	print("ZIELSONDE ", s)
	print("ZIELSONDE gewinner ", gewinner)
	print("ZIELSONDE blind ", blinde)
	print("ZIELSONDE ohne Text ", stumm)
	return s
