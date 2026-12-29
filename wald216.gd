extends "res://einfallort.gd"
## Update 216 "Mehr zu entdecken": gemeinsame Helfer für glutaxt, stumpf, waldregie, tagesbaum, wanderer, schatzkarte, kleinhoehle, lichtung216.
## Bleibendes steht in prog.wald216 {Art: {Schlüssel: Zahl}}. Der Host schreibt, merke() schickt es allen. Modelle: art/wald216.py

const PLATZ := AABB()
const G16 := "res://models/wald216.glb"
const GO := "res://models/waldorte214.glb"
const GW := "res://models/wald214.glb"

var uhr := 0.0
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
	var c := Vector2i(floori(o.x / main.CHUNK), floori(o.z / main.CHUNK))
	var n := ceili(r / main.CHUNK)
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			for i in main.chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if main.t_state[i] == zustand and main._flat(o).distance_to(main.tree_pos(i)) < r:
					out.append(i)
	return out
