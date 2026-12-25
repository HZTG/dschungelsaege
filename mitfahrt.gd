extends "res://ort7.gd"
## vv-mitte: Grundgerüst für die großen Spaß-Wünsche im Camp, auf denen man zusammen sitzt (wippe.gd, karussell.gd, elefant.gd).
## Gebaut wird über baustellen.gd (BAU und SPASS), gefahren über spaetzonen.gd (gaeste_dinge, Nummern ab -10 abwärts).
## Der Host vergibt die Plätze, wo jemand sitzt, rechnet jeder Rechner selbst aus sitz(). Springen steigt ab, auch am Handy.

const WGLB := "res://models/wunschdinge.glb"
const LANGE := 1800.0

var z := -10                 # Nummer für spaetzonen.gd
var plaetze := 1
var gaeste := {}             # Spieler -> Platz
var mein := -1               # mein letzter Platz, für den Ausstieg
var weich := {}              # Spieler, die gerade noch als Sitzende gestellt sind
var melde_t := 0.0
var weg_t := 0.0


## Füße des Gastes auf Platz i (lokal)
func sitz(_i: int) -> Vector3:
	return Vector3.ZERO


## Drehung des Gastes auf Platz i (lokal, vorne -Z)
func sitz_dreh(_i: int) -> Basis:
	return Basis()


## Dorthin steigt man von Platz i ab (lokal)
func ausstieg(_i: int) -> Vector3:
	return Vector3(0, 0.3, -3)


func platz_da(_i: int) -> bool:
	return true


func wunsch(_s: int, _was: String, _i: int) -> void:
	pass


func passiert(_was: String, _d: Array) -> void:
	pass


## jedes Bild auf allen Rechnern: weiterrechnen
func lauf(_delta: float) -> void:
	pass


## Zustand neben den Plätzen, für Gäste, die später kommen, und alle zwei Sekunden
func stand() -> Array:
	return []


func setze(_d: Array) -> void:
	pass


# ---------------------------------------------------------------- Gemeinsames

func sp() -> Node:
	return main.draussen.spaet


func steht() -> bool:
	return node != null and not main.baustellen.zu(str(name))


func ding(mesh: String, pos := Vector3.ZERO, ry := 0.0, eltern: Node3D = null) -> MeshInstance3D:
	var mi := teil(mesh, pos, ry, eltern, WGLB)
	mi.material_override = main.zonen.blick_stoff
	return mi


func kiste(groesse: Vector3, pos: Vector3, eltern: Node3D = null) -> CollisionShape3D:
	return fk.kollision(eltern if eltern else node, [[groesse, pos]]).get_child(0)


func ton(nm: String, lokal: Vector3, laut := 0.0, hoch := 1.0, musik := false) -> void:
	if not headless and node:
		main.play_sfx(nm, welt(lokal), laut, hoch, musik)


@rpc("any_peer", "call_local", "reliable")
func req(was: String, i: int) -> void:
	if not multiplayer.is_server() or not steht():
		return
	var s: int = main._sender()
	if main._player(s) == null or not gaeste.has(s) and not da(s, 13.0):
		return
	if was == "rein":
		if not gaeste.has(s) and i >= 0 and i < plaetze and not i in gaeste.values() and platz_da(i):
			fx.rpc("rein", [s, i])
	elif was == "raus":
		if gaeste.has(s):
			fx.rpc("raus", [s])
	else:
		wunsch(s, was, i)


@rpc("authority", "call_local", "reliable")
func fx(was: String, d: Array) -> void:
	if was == "rein":
		gaeste[int(d[0])] = int(d[1])
		if d[0] == main._my_id() and node:
			mein = int(d[1])
			main.local_player.yaw = (node.global_basis * sitz_dreh(mein)).get_euler().y
			sp().gaeste_dinge[z] = self
			sp().losfahren(z, LANGE)
	elif was == "raus":
		_ab(int(d[0]))
	else:
		passiert(was, d)
		if multiplayer.is_server():
			fk.spassrekorde.ereignis(str(get_meta("wo", "")), was, d)  # Update 198


@rpc("authority", "call_remote", "reliable")
func voll(g: Dictionary, d: Array) -> void:
	gaeste = g
	setze(d)


@rpc("authority", "call_remote", "unreliable_ordered")
func melden(d: Array) -> void:
	setze(d)


func fuer_neue(id: int) -> void:
	voll.rpc_id(id, gaeste, stand())


func _ab(s: int) -> void:
	gaeste.erase(s)
	if s == main._my_id() and sp().fahrt_z == z:
		main.local_player.ride_t = 1.0


func _aufstehen(p: Node3D) -> void:
	(p.model as Node3D).rotation = Vector3(0, p.yaw, 0)


func _host(delta: float) -> void:
	for s in gaeste.keys():
		if main._player(s) == null:
			fx.rpc("raus", [s])
	melde_t -= delta
	if melde_t <= 0.0:
		melde_t = 2.0
		if multiplayer.get_peers().size() > 0 and steht():
			melden.rpc(stand())


func _takt(delta: float) -> void:
	lauf(delta)
	if headless or main.local_player == null:
		return
	if sp().fahrt_z == z and main.overlay_kind == "" and Input.is_action_just_pressed("jump"):
		req.rpc_id(1, "raus", 0)
	if gaeste.has(main._my_id()) and sp().fahrt_z != z and uhr > weg_t:  # weg gebeamt oder neue Saison: der Platz wird wieder frei
		weg_t = uhr + 1.0
		req.rpc_id(1, "raus", 0)
	for s in weich.keys():
		if not gaeste.has(s):
			weich.erase(s)
			if main._player(s):
				_aufstehen(main._player(s))
	for s in gaeste:
		var p: Node3D = main._player(s)
		if p == null or main._flat(p.global_position).distance_to(main._flat(main.local_player.global_position)) > 90.0:
			continue
		weich[s] = true
		sp().sitzen(p)
		if s != main._my_id():
			p.global_position = welt(sitz(gaeste[s]))
		(p.model as Node3D).global_basis = node.global_basis.orthonormalized() * sitz_dreh(gaeste[s])


# ---------------------------------------------------------------- spaetzonen.gd

func fahrt(_t: float) -> Vector3:
	return welt(sitz(gaeste.get(main._my_id(), maxi(0, mein))))


func fahrt_ende() -> void:
	var lp = main.local_player
	_aufstehen(lp)
	lp.global_position = welt(ausstieg(maxi(0, mein)))
	if gaeste.has(main._my_id()):
		req.rpc_id(1, "raus", 0)


func fahrt_target() -> Array:
	return ["raus"]


## Nächster freier Platz, auf den man schaut, sonst -1
func _platz_im_blick(reich: float, genau := 0.7) -> int:
	if gaeste.has(main._my_id()):
		return -1
	var frei := range(plaetze).filter(func(i): return platz_da(i) and not i in gaeste.values())
	var i: int = main.interact.bester(frei.map(func(j): return [welt(sitz(j) + Vector3(0, 0.6, 0)), reich, genau]), self)
	return -1 if i < 0 else frei[i]


func use(t: Array) -> void:
	req.rpc_id(1, t[0], int(t[1]) if t.size() > 1 else 0)


# ---------------------------------------------------------------- Prüfen

## Für die Kinder: Host steigt auf Platz i und wieder ab
func _sitz_test(nm: String) -> Array:
	var f := []
	var lp = main.local_player
	var o: Vector3 = lp.global_position
	lp.global_position = welt(Vector3(0, 0, 40))
	req("rein", 0)
	if not gaeste.is_empty():
		f.append(nm + " von weitem")
	lp.global_position = welt(ausstieg(0))
	req("rein", plaetze)
	if not gaeste.is_empty():
		f.append(nm + " falscher Platz")
	req("rein", 0)
	req("rein", 1)
	if gaeste.get(1, -1) != 0 or sp().fahrt_z != z:
		f.append("%s sitzt nicht %s" % [nm, gaeste])
	if not sp().fahrt_pos(0.5).is_equal_approx(welt(sitz(0))):
		f.append(nm + " fährt nicht mit")
	req("raus", 0)
	if not gaeste.is_empty() or lp.ride_t < 1.0:
		f.append(nm + " steigt nicht ab")
	lp.ride_t = -1.0
	main.ride_done()
	if sp().fahrt_z != 0:
		f.append(nm + " Fahrt hängt")
	for i in plaetze:
		if sitz(i).y < 0.1 or main._flat(ausstieg(i)).length() > 12.0:
			f.append("%s Platz %d schief" % [nm, i])
	lp.global_position = o
	return f


## Kontrollbilder: Mitspieler auf diese Plätze setzen (Platz -1 = steht nur da, wo man ihn hinstellt)
func freunde(auf_: Array) -> Array:
	var a := []
	for m in fk.module:  # auf dem Ding vom letzten Bild sitzt niemand mehr
		if m.get("weich") != null:
			m.gaeste = {}
	for i in auf_.size():
		var p: Node3D = main._spawn_player(2 + i)
		p.player_name = ["Mia", "Ben", "Lena", "Tom"][i % 4]
		p.global_position = welt(sitz(maxi(0, auf_[i])))
		p.target_pos = p.global_position
		if auf_[i] >= 0:
			gaeste[2 + i] = auf_[i]
		a.append(p)
	return a


## Kontrollbilder: vorher überall absteigen
func pose(nm: String, von: Vector3, auf_: Vector3, neig := 0.0, tun := Callable()) -> void:
	super(nm, von, auf_, neig, func():
		if sp().fahrt_z != 0:
			sp()._wer(sp().fahrt_z).gaeste = {}
			sp().fahrt_z = 0
			main.local_player.ride_t = -1.0
		if tun.is_valid():
			tun.call())
