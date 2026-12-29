extends "res://spassort.gd"
## Runde 215: Grundlage der Spiele im Kullertal (limbo, stillepost, saegemalen, kostuem, seifenkiste). Das Tal (kullertal.gd) baut sie auf und ab,
## der Host führt die Runden: "" -> "warte" -> eigene Phasen -> "ende" -> "". stand() bringt allen denselben Stand.

const GL := "res://models/kuller216.glb"
const WARTE_S := 12.0
const PLATZ := AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2))
const RINGE := [58.0]

var ort := Vector3.ZERO        # im Tal
var ort_ry := 0.0
var weit := 9.0                # so nah muss man zum Mitmachen sein
var schluessel := "kuller"  # hier steht im Spielstand, was bleibt
var platz := 4                 # so viele können mitspielen
var titel := ""
var phase := ""
var spieler: Array = []
var d: Array = []              # was zur Phase gehört
var uhr := 0.0
var warte := 0.0               # Host


## In welchem Tal steht das Spiel? (Runde 217: das Wintertal hat eigene, winterspiel.gd)
func talort() -> Node:
	return fk.kullertal


func offen() -> bool:
	return talort().offen()


func ort_da() -> bool:
	return node != null


# ---------------------------------------------------------------- Kinder füllen das aus

func aufbau() -> void:
	pass


## jedes Bild, nur wenn das Tal steht
func bild(_delta: float) -> void:
	pass


## Host, jedes Bild, solange eine Runde läuft
func host(_delta: float) -> void:
	pass


## Host: das Warten ist vorbei
func los() -> void:
	pass


## alle: neue Phase
func neu(_war: String) -> void:
	pass


# ---------------------------------------------------------------- Runde

## Spiele, in denen man selbst herumläuft: Esc oder "Aufhören" führt hinaus (feld.gd, touch.gd)
func frei() -> bool:
	return false


func bin_dabei() -> bool:
	return ich_id() in spieler


func welt(p := Vector3.ZERO) -> Vector3:
	return talort().mitte() + ort + Basis(Vector3.UP, ort_ry) * p


func leute_im_tal() -> Array:
	return main.players_node.get_children().filter(func(p): return talort().innen(p.global_position))


func da(s: int, r := 0.0) -> bool:
	var p = main._player(s)
	return p != null and p.global_position.distance_to(welt()) < (r if r > 0.0 else weit + 3.0)


@rpc("any_peer", "call_local", "reliable")
func req_dazu() -> void:
	var s: int = main._sender()
	if not multiplayer.is_server() or not offen() or not phase in ["", "warte"] or s in spieler or spieler.size() >= platz or not da(s) or talort().beschaeftigt(s, self):
		return
	if phase == "":
		warte = WARTE_S if leute_im_tal().size() > 1 else 1.5
		if leute_im_tal().size() > 1:
			main._send_team(0, ("%s wartet im Kullertal auf Mitspieler: %s!" if schluessel == "kuller" else "%s wartet im Wintertal auf Mitspieler: %s!") % [main._pname(s), titel])
	setze("warte", spieler + [s], [])


@rpc("any_peer", "call_local", "reliable")
func req_raus() -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and s in spieler:
		var rest := spieler.filter(func(p): return p != s)
		gegangen(s)
		if rest.is_empty():
			setze("", [], [])
		else:
			setze(phase, rest, d, uhr)


## Host: jemand hört mittendrin auf
func gegangen(_s: int) -> void:
	pass


## Host: neuer Stand für alle
func setze(ph: String, wer: Array, dd: Array, seit := 0.0) -> void:
	stand.rpc(ph, wer, dd, seit)


@rpc("authority", "call_local", "reliable")
func stand(ph: String, wer: Array, dd: Array, seit: float) -> void:
	var war := phase
	phase = ph
	spieler = wer
	d = dd
	uhr = seit
	neu(war)
	if not bin_dabei() or ph == "":
		fk.feld.lass(self)
	if frei() and bin_dabei() and ph != "":
		fk.feld.frei = self
	elif fk.feld.frei == self:
		fk.feld.frei = null


func fuer_neue(id: int) -> void:
	if phase != "":
		stand.rpc_id(id, phase, spieler, d, uhr)


func _process(delta: float) -> void:
	if main == null or not main.in_game or main.prog.is_empty():
		return
	uhr += delta
	if phase != "" and multiplayer.is_server():
		var bleibt := spieler.filter(func(p): return main._player(p) != null and talort().innen(main._player(p).global_position))
		if bleibt.is_empty():
			setze("", [], [])
		elif bleibt.size() < spieler.size():
			for p in spieler:
				if not p in bleibt:
					gegangen(p)
			setze(phase, bleibt, d, uhr)
		elif phase == "warte":
			if uhr > warte or spieler.size() >= platz:
				los()
		else:
			host(delta)
	if node and not headless and main.local_player:
		bild(delta)
	elif schau and schau.visible:   # mitten im Spiel aus dem Tal gegangen
		schau.visible = false


func finger(_t: Control) -> Array:
	return []


func knopf(_c: int, _an: bool) -> bool:
	return false


func raus() -> void:
	req_raus.rpc_id(1)


# ---------------------------------------------------------------- Helfer

func modell(name: String, pos := Vector3.ZERO, eltern: Node3D = null, gr := 1.0, ry := 0.0) -> MeshInstance3D:
	return talort().stueck(name, pos, eltern if eltern else node, gr, ry)


func gelenk(pos := Vector3.ZERO, eltern: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	(eltern if eltern else node).add_child(n)
	return n


func ton(nm: String, pos := Vector3.ZERO, laut := 0.0, hoch := 1.0) -> void:
	if not headless and node:
		main.play_sfx(nm, node.to_global(pos), laut, hoch)


## Host: ein kleines Dankeschön, je Spieler ein paar Mal am Camp-Tag
func lohn(s: int, was: String, wert: float, satz: String, mal := 3) -> void:
	if not fk.heute_frei(s, was, mal):
		main._tell(s, satz)
		return
	fk.heute_plus(s, was)
	var g: float = fk.preis(wert)
	main.money += g
	main._tell(s, tr(satz) + "  +%s" % main.fmt(g))


func merken(k: String, v: Variant) -> void:
	var a: Dictionary = main.prog.get(schluessel, {}).duplicate()
	a[k] = v
	main.prog[schluessel] = a
	main.sync_prog.rpc(main.prog)


func weiss(k: String, sonst: Variant) -> Variant:
	return main.prog.get(schluessel, {}).get(k, sonst)


## Anzeige: am PC unten, am Handy oben, dort liegen unten die Daumen
func tafel(an: bool, breit := 760.0, hoch := 120.0) -> void:
	schau_zeigen(an, breit, hoch)
	if an and schau and main.mobile and schau.visible:
		var w := minf(breit, main.ui_root.size.x - 240.0 if fk.feld.wer == self else main.ui_root.size.x * 0.44)
		schau.offset_left = -w * 0.5
		schau.offset_right = w * 0.5
		schau.offset_top = (12.0 if fk.feld.wer == self else 104.0) - main.ui_root.size.y   # sonst liegen oben rechts die Knöpfe
		schau.offset_bottom = schau.offset_top + hoch
	elif an and schau and schau.visible and fk.feld.wer == self:   # die Leiste unten ist weg, da ist Platz
		schau.offset_top += 104.0
		schau.offset_bottom += 104.0


func hinstellen(p: Vector3, schau_zu: Vector3) -> void:
	var lp = main.local_player
	lp.global_position = welt(p) + Vector3(0, 0.1, 0)
	lp.velocity = Vector3.ZERO
	lp.yaw = main._yaw_to(welt(p), welt(schau_zu))


func namen(l: Array) -> String:
	return ", ".join(l.map(func(s): return main._pname(s)))


## Kontrollbild im Tal
func bild_pose(nm: String, von: Vector3, auf_: Vector3, neig: float, tun := Callable(), nach := 1.2) -> void:
	main.shot_posen.append([nm, func():
		await talort().fuer_bild()
		for n in talort().spiele():
			fk.get(n).stand("", [], [], 0.0)
		main._pose(welt(von), welt(auf_), neig)
		if tun.is_valid():
			await tun.call()
		await get_tree().create_timer(nach).timeout])
