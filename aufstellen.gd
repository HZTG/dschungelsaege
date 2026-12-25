extends Node
## Update 194: Möbel aus dem Rucksack im Camp aufstellen (Leiter, Fass, Hängematte, Stuhl, Tisch).
## Benutzt den Bau-Modus: gleiche Vorschau, gleiche Knöpfe, gleiche Bauteile. Statt Holz kostet es das Möbelstück selbst,
## beim Einpacken kommt es zurück. Nur Bauteile aus main.pieces lassen sich einpacken, feste Gebäude also nie.

## Sache -> [Name in main.PIECES, Größe für die Platzprüfung]
const MOEBEL := {
	"stuhl": ["Stuhl", Vector3(0.7, 1.0, 0.7)], "tisch": ["Tisch", Vector3(1.8, 1.0, 1.2)], "leiter": ["Leiter", Vector3(0.7, 2.6, 0.2)],
	"fass": ["Fass", Vector3(0.8, 0.9, 0.8)], "haengematte": ["Hängematte", Vector3(3.7, 1.8, 1.0)],
}
const LP := preload("res://lagerplan.gd")

var main: Node


func typ(ding: String) -> int:
	if not MOEBEL.has(ding):
		return -1
	for i in main.PIECES.size():
		if main.PIECES[i].name == MOEBEL[ding][0]:
			return i
	return -1


func ding_von(t: int) -> String:
	for k in MOEBEL:
		if main.PIECES[t].name == MOEBEL[k][0]:
			return k
	return ""


## Aus dem Rucksack-Fenster: Bau-Modus nur mit diesem Möbelstück
func los(ding: String) -> void:
	main.open_overlay("")
	if main.build_mode:
		main.toggle_build()
	main.toggle_build(ding)


## Zusätzlich zu main.can_place: Möbel stecken nie in etwas drin und verstellen keinen Weg ("" = Platz ist frei)
func frei(t: int, p: Vector3, rot: float) -> String:
	var k := ding_von(t)
	if k == "":
		return ""
	var r: float = float(main.PIECES[t].r) * 0.5
	if p.y < 2.5:
		if main.lplan.flaeche(p, "", r) != "" or LP.davor(p):
			return "Das ist zu nah an einem Gebäude"
		if LP.auf_strasse(p, r):
			return "Da ist die Straße"
		if LP.flaeche_frei(p) >= 0:
			return "Hier kommt noch ein Haus hin"
		if main.lplan.deko_nah(p, r) or LP.schild_nah(p, r + 0.8):
			return "Da steht schon etwas"
	for e in main.welt6.d().get("bau", {}).values() if main.welt6 else []:
		if p.distance_to(Vector3(float(e[1]), float(e[2]), float(e[3]))) < r + float(main.PIECES[int(e[0])].r):
			return "Da ist eine Baustelle"
	var g: Vector3 = MOEBEL[k][1]
	for pc in main.pieces.values():  # eben erst aufgestellt: die Physik kennt es noch nicht
		var a := ding_von(pc.type)
		if a != "" and absf(pc.pos.y - p.y) < 1.0 and main._flat(pc.pos).distance_to(main._flat(p)) < 0.5 * (minf(g.x, g.z) + minf(MOEBEL[a][1].x, MOEBEL[a][1].z)):
			return "Da steht schon etwas"
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = g
	q.shape = bs
	q.transform = Transform3D(Basis(Vector3.UP, rot), Vector3(p.x, maxf(p.y, 0.0) + 0.2 + g.y * 0.5, p.z))
	for h in main.get_world_3d().direct_space_state.intersect_shape(q, 16):
		if k == "leiter" and h.collider.has_meta("piece_id"):  # eine Leiter lehnt an eurer Wand oder Plattform
			continue
		return "Da steht jemand" if h.collider is CharacterBody3D else "Da steht schon etwas"
	return ""


@rpc("any_peer", "call_local", "reliable")
func req_aufstellen(ding: String, pos: Vector3, rot: float) -> void:
	if not multiplayer.is_server() or not MOEBEL.has(ding) or not pos.is_finite() or not is_finite(rot):
		return
	var s: int = main._sender()
	var pl = main._player(s)
	if pl == null or main._flat(pl.global_position).distance_to(main._flat(pos)) > 20.0:
		return
	if int(main.inv.get(s, {}).get(ding, 0)) < 1:
		return
	pos = Vector3(roundf(pos.x * 2.0) / 2.0, clampf(snappedf(pos.y, 0.05), 0.0, 40.0), roundf(pos.z * 2.0) / 2.0)
	rot = snappedf(rot, PI / 4.0)
	var why: String = main.can_place(typ(ding), pos, rot)
	if why != "":
		main._tell(s, why)
		return
	main.nimm(s, ding, 1)
	main._send_inv(s)
	main.add_piece.rpc(main.next_piece, typ(ding), pos, rot, ding, main._pname(s))
	main.next_piece += 1


func selbsttest() -> Array:
	var f := []
	for k in MOEBEL:
		if typ(k) < 0 or not main.ITEMS.has(k):
			f.append("aufstellen: %s fehlt" % k)
	var me = main._player(1)
	var alt := [main.inv.get(1, {}).duplicate(), main.wood_store, me.global_position, main.pieces.size()]
	# feste Plätze: alle Häuser, Tafeln und die Straße lehnen ab
	for n in LP.PLAN:
		if frei(typ("stuhl"), LP.ort(n), 0.0) == "":
			f.append("aufstellen: Stuhl steckt in %s" % n)
	if frei(typ("fass"), main.FIRE_POS, 0.0) == "":
		f.append("aufstellen: Fass im Feuer")
	var platz := Vector3.INF
	for i in 4000:
		var p := LP.MITTE + Vector3(roundf(randf_range(-60, 60)), 0, roundf(randf_range(-60, 60)))
		if main.can_place(typ("haengematte"), p, 0.0) == "":
			platz = p
			break
	if not platz.is_finite():
		return f + ["aufstellen: kein freier Platz im Camp"]
	me.global_position = platz + Vector3(0, 0.5, 6)
	main.inv[1] = {"stuhl": 1, "fass": 1}
	var id: int = main.next_piece
	req_aufstellen("stuhl", platz, 0.0)
	if not main.pieces.has(id) or int(main.inv[1].stuhl) != 0 or main.wood_store != alt[1]:
		f.append("aufstellen: Stuhl steht nicht %s" % main.can_place(typ("stuhl"), platz, 0.0))
	req_aufstellen("stuhl", platz + Vector3(1, 0, 0), 0.0)  # keiner mehr im Rucksack
	req_aufstellen("fass", platz, 0.0)  # Platz besetzt
	if main.pieces.size() != alt[3] + 1 or int(main.inv[1].fass) != 1:
		f.append("aufstellen: Fass steckt im Stuhl")
	main.sync_pieces(main._pieces_data())  # Speichern und Laden behält, dass es aus dem Rucksack kam
	main.req_remove_piece(id)
	if main.pieces.size() != alt[3] or int(main.inv[1].stuhl) != 1 or main.wood_store != alt[1]:
		f.append("aufstellen: Einpacken %s Holz %d" % [main.inv[1], main.wood_store])
	main.inv[1] = alt[0]
	main._send_inv(1)
	main.wood_store = alt[1]
	me.global_position = alt[2]
	return f


## Kontrollbilder: --spass=aufstellen
func posen() -> void:
	main.my_inv = {"stuhl": 4, "tisch": 1, "fass": 2, "leiter": 1, "haengematte": 1}
	main.inv[1] = main.my_inv.duplicate()
	var ecke := Vector3(-43, 0, 314)
	var lp = main.local_player
	main.shot_posen.append(["aufstellen_rucksack", func():
		main.funktionen.gepaeck.gewaehlt = "haengematte"
		main.funktionen.gepaeck.tab = 0
		main.inv_tab = 0
		main.open_overlay("inventar")])
	main.shot_posen.append(["aufstellen_vorschau", func():
		lp.global_position = ecke + Vector3(0, 0.5, 6)
		lp.yaw = 0.0
		lp.pitch = -0.35
		los("haengematte")])
	main.shot_posen.append(["aufstellen_fertig", func():
		main.toggle_build()
		for e in [["haengematte", 0, 0, 0], ["tisch", 4, 1, 0], ["stuhl", 4, 2.5, 0], ["stuhl", 4, -0.5, PI], ["fass", -3, 1, 0], ["leiter", -4.5, 0, 0]]:
			req_aufstellen(e[0], ecke + Vector3(e[1], 0, e[2]), e[3])])
