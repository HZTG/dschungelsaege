extends "res://einfallort.gd"
## Update 216 "Mehr zu entdecken": gemeinsame Helfer für glutaxt, stumpf, waldregie, tagesbaum, wanderer, schatzkarte, kleinhoehle, lichtung216.
## Bleibendes steht in prog.wald216 {Art: {Schlüssel: Zahl}}. Der Host schreibt, merke() schickt es allen. Modelle: art/wald216.py

const PLATZ := AABB()
const G16 := "res://models/wald216.glb"
const GO := "res://models/waldorte214.glb"
const GW := "res://models/wald214.glb"

var uhr := 0.0
var genau := false            # buehne: auch festen Orten ausweichen, die noch nicht gebaut sind (große Sachen, Runde 217)
var ms := {}                  # Host: Spieler -> letzter Griff


func offen() -> bool:
	return true


func bauen() -> void:
	pass


func stand(art: String) -> Dictionary:
	var d = main.prog.get("wald216", {}).get(art, {})
	return d if d is Dictionary else {}


## Host
func merke(art: String, k: String, v: int) -> void:
	main.prog.get_or_add("wald216", {}).get_or_add(art, {})[k] = v
	gemerkt.rpc(art, stand(art))


@rpc("authority", "call_remote", "reliable")
func gemerkt(art: String, d: Dictionary) -> void:
	main.prog.get_or_add("wald216", {})[art] = d


## Host: darf Spieler s gerade zugreifen? (Ort in der Nähe, nicht zu schnell)
func darf(s: int, o: Vector3, weit: float, pause := 250) -> bool:
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or main._flat(p.global_position).distance_to(main._flat(o)) > weit or Time.get_ticks_msec() - int(ms.get(s, -9999)) < pause:
		return false
	ms[s] = Time.get_ticks_msec()
	return true


func tag() -> int:
	return int(main.draussen.klima.tage())


func ding(mesh: String, eltern: Node3D, pos := Vector3.ZERO, gr := 1.0, glb := G16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(glb, mesh)
	mi.material_override = main.zonen.blick_stoff
	mi.position = pos
	mi.scale = Vector3.ONE * gr
	mi.visibility_range_end = 150.0
	if mi.mesh.get_aabb().size.length() * gr < 1.6:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 70.0
	eltern.add_child(mi)
	return mi


func ich_ab(o: Vector3) -> float:
	return main._flat(main.local_player.global_position).distance_to(main._flat(o)) if main.local_player else INF


## Aus dem Boden wachsen, mit einem kleinen Hüpfer
func plopp(n: Node3D, gr := 1.0, sek := 0.5) -> void:
	n.scale = Vector3.ONE * 0.01
	n.create_tween().tween_property(n, "scale", Vector3.ONE * gr, sek).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func fort(n: Node3D, nach := 0.0) -> void:
	if n == null:
		return
	var tw := n.create_tween()
	tw.tween_interval(maxf(nach, 0.01))
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)


func in_sek(sek: float, f: Callable) -> void:
	get_tree().create_timer(sek).timeout.connect(func():
		if is_instance_valid(self) and main.in_game:
			f.call())


## Host: Geld fürs Team und eine Sache für einen, höchstens hoechstens mal am Camp-Tag
func lohn(s: int, was: String, hoechstens: int, geld: float, item: String, n: int, satz: String) -> void:
	if not fk.heute_frei(s, was, hoechstens):
		return
	fk.heute_plus(s, was)
	var g: float = fk.preis(geld)
	main.money += g
	main._give(s, item, n)
	main._tell(s, "%s  +%s Geld, %d %s" % [main.tr(satz), main.fmt(g), n, main.sache(item, n)])


## Der Wald-Grund an dieser Stelle frei? Stümpfe und Bäume im Umkreis
func baeume_um(o: Vector3, r: float, zustand: int) -> Array:
	var out := []
	for cx in range(floori((o.x - r) / main.CHUNK), floori((o.x + r) / main.CHUNK) + 1):  # nur die Blöcke in Reichweite
		for cz in range(floori((o.z - r) / main.CHUNK), floori((o.z + r) / main.CHUNK) + 1):
			for i in main.chunk_trees.get(Vector2i(cx, cz), PackedInt32Array()):
				if main.t_state[i] == zustand and main._flat(o).distance_to(main.tree_pos(i)) < r:
					out.append(i)
	return out


## Freie Stelle für etwas, das nur kurz da ist (Auftritte, Wanderer, Hüte). stelle() sucht einen Platz für immer und findet in den ersten Zonen fast
## keinen (von 300 Punkten neben dem Weg nur 2). Hier zählt nur, was wirklich im Weg steht: Körper, Stämme, hohe Stümpfe, Wasser, Schienen, Orte
func buehne(p: Vector3, von: float, bis: float, r: float, ri := Vector3.ZERO) -> Vector3:
	for v in 90:
		var w := randf() * TAU
		if ri != Vector3.ZERO:
			w = atan2(ri.z, ri.x) + randf_range(-1.0, 1.0) * (1.0 if v < 60 else 3.0)
		var q: Vector3 = main._flat(p) + Vector3(cos(w), 0, sin(w)) * randf_range(von, bis)
		if passt(q, r):
			return q
	return Vector3.INF


## Ein Punkt: ist hier Platz? Bäume zuerst, daran scheitern die meisten
func passt(q: Vector3, r: float) -> bool:
	var z: int = main.zone_at(q)
	if z < 1 or z > int(main.unlocked_zone) or main._dist_c(q) < main.ZR[0] + 8.0 or not main._trees_near(q, r).is_empty():
		return false
	if main._blocked(q, z) or _am_tor(q) or main.draussen.bahn.frei_halten(q, r) or fk.frei_halten(q) or genau and _belegt(q, r, z):
		return false
	if baeume_um(q, r + 0.4, 1).any(func(i): return main.tree_h(i) * 0.12 > 0.35 or r < 1.0):
		return false
	var form := SphereShape3D.new()
	form.radius = r
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = form
	frage.transform = Transform3D(Basis(), q + Vector3(0, r + 0.25, 0))
	return main.get_world_3d().direct_space_state.intersect_shape(frage, 1).is_empty()


## Runde 217: feste Orte, die von hier aus noch gar nicht gebaut sind (Ecken, Entdeckungen, Posten, Leute, Pilzringe), und was heute Nacht dort steht
func _belegt(q: Vector3, r: float, z: int) -> bool:
	return main.draussen.spaet.frei_halten(q, r) or main.draussen.posten.frei_halten(q) or not main.zonen._frei_hash(q, r) or fk.waldplatz.belegt(q, r) or z < fk.zonenleute.LEUTE.size() and main._flat(fk.zonenleute.ort(z).p).distance_to(q) < r + 1.6 or fk.nachtregie.hier(q, r)


## Für Bilder: von außen auf den Spieler schauen
func aussen(von: Vector3, auf: Vector3) -> void:
	var lp = main.local_player
	if lp.first_person:
		lp.toggle_view()
	var k: Camera3D = main.get_node_or_null("AussenKamera")
	if k == null:
		k = Camera3D.new()
		k.name = "AussenKamera"
		main.add_child(k)
	k.fov = 60.0
	for v in 8:  # Büsche und Häuser im Weg: einmal ringsum probieren
		var q := auf + (von - auf).rotated(Vector3.UP, TAU * v / 8.0)
		if main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(auf + Vector3(0, 1.0, 0), q)).is_empty():
			von = q
			break
	k.look_at_from_position(von, auf)
	k.current = true


## Für Prüfung und Bilder: ein Stück Waldweg in Zone z, neben dem Platz ist
func wegstelle(z := 2, platz := 2.0) -> Vector3:
	for f in [0.5, 0.35, 0.65, 0.8, 0.25]:
		for k in main.TRAILS:
			var q: float = lerpf(main.ZR[z - 1], main.ZR[z], f)
			var o: Vector3 = main._at_q(main.trail_angle(k, main._eucl_c(main._at_q(main.trail_angle(k, q), q))), q)
			if buehne(o, 5.0, 9.0, platz) != Vector3.INF and buehne(o, 10.0, 17.0, platz) != Vector3.INF:
				return o
	return main._at_q(main.trail_angle(1, lerpf(main.ZR[z - 1], main.ZR[z], 0.5)), lerpf(main.ZR[z - 1], main.ZR[z], 0.5))
