extends "res://tier216.gd"
## Runde 217 "Mit Freunden": gemeinsame Helfer für tagwahl, macher, zumfreund, schlafplatz, faulpelz und wochenende. Modelle: art/freunde217.py

const GLB217 := "freunde217"

var uhr := 0.0
var ms := {}                  # Host: Spieler -> letzter Griff


func offen() -> bool:
	return true


## Das Spiel läuft, und die ersten Schritte sind vorbei
func laeuft() -> bool:
	return main != null and main.in_game and not main.prog.is_empty() and main.local_player != null and main.draussen != null and (alle or main.tutor.fertig())


func tag() -> int:
	return int(main.draussen.klima.tage())


func ding(mesh: String, eltern: Node3D, pos := Vector3.ZERO, gr := 1.0, glb := GLB217) -> MeshInstance3D:
	var mi: MeshInstance3D = fk.teil(eltern, glb, mesh, pos, 0.0, gr)
	mi.visibility_range_end = 120.0
	if mi.mesh and mi.mesh.get_aabb().size.length() * gr < 1.6:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 60.0
	return mi


func ich_ab(o: Vector3) -> float:
	return main._flat(main.local_player.global_position).distance_to(main._flat(o)) if main.local_player else INF


## Host: darf Spieler s gerade zugreifen? (nah genug, nicht zu schnell)
func darf(s: int, o: Vector3, weit: float, pause := 250) -> bool:
	var p = main._player(s)
	if not multiplayer.is_server() or p == null or main._flat(p.global_position).distance_to(main._flat(o)) > weit or Time.get_ticks_msec() - int(ms.get(s, -99999)) < pause:
		return false
	ms[s] = Time.get_ticks_msec()
	return true


func plopp(n: Node3D, gr := 1.0, sek := 0.5) -> void:
	n.scale = Vector3.ONE * 0.01
	n.create_tween().tween_property(n, "scale", Vector3.ONE * gr, sek).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func fort(n: Node3D, nach := 0.0) -> void:
	var tw := n.create_tween()
	tw.tween_interval(maxf(nach, 0.01))
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)


func in_sek(sek: float, f: Callable) -> void:
	get_tree().create_timer(sek).timeout.connect(func():
		if is_instance_valid(self) and main.in_game:
			f.call())


## Alle Spieler als {Nummer: Figur}
func alle_spieler() -> Dictionary:
	var d := {}
	for p in main.players_node.get_children():
		d[p.peer_id] = p
	return d
