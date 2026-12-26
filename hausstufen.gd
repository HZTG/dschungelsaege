extends Node
## Update 204: Taverne und Badehaus wachsen in Stufen (Adrian). Gebaut wie das Holzlager (lagerhaus.gd): Holz + Geld, der Host rechnet,
## die Stufe gehört dem Team (prog.hausst {Haus: Stufe}). Hier steht nur Preis, Sperre, Kauf und Fenster. Was eine Stufe kann, steht im Haus selbst.
## Teile: art/hausstufen.py -> models/hausstufen.glb

const GLB := "hausstufen"
const TEIL := 0.08   # Preis: so viel von dem, was die nächste Zone kostet

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var ort: Node                # taverne.gd oder badehaus.gd
var key := ""                # Schlüssel in baustellen.BAU und prog.hausst
var titel := ""
var icon := ""
var HOLZ: Array = []         # Holz für Stufe i (Stufe 0 steht mit dem Haus)
var ZONE: Array = []         # Zone, ab der Stufe i gebaut werden kann
var NEU: Array = []          # was Stufe i bringt
var teile: Array = []        # je Stufe die Teile im Camp
var formen: Array = []       # je Stufe die Kollisions-Formen
var gezeigt := -1


func _init(haus: Node, k: String, name_: String, bild: String, holz: Array, zone: Array, neu: Array) -> void:
	name = "Stufen"
	ort = haus
	key = k
	titel = name_
	icon = bild
	HOLZ = holz
	ZONE = zone
	NEU = neu
	main = haus.main
	fk = haus.fk
	leeren()


## Vor dem (neuen) Bauen: noch keine Teile
func leeren() -> void:
	teile = HOLZ.map(func(_x): return [])
	formen = HOLZ.map(func(_x): return [])


func stufe() -> int:
	return clampi(int(main.prog.get("hausst", {}).get(key, 0)), 0, HOLZ.size() - 1)


func hoechste() -> bool:
	return stufe() >= HOLZ.size() - 1


func preis() -> float:
	return main.zone_preis_fest(ZONE[mini(stufe() + 1, HOLZ.size() - 1)] + 1) * TEIL * main.helfer2.rabatt()


## "" = kann ausgebaut werden, sonst der Grund
func sperre() -> String:
	var n := stufe() + 1
	if n >= HOLZ.size():
		return "Höchste Stufe erreicht"
	if not main.baustellen.steht(key):
		return "Steht noch nicht, erst bauen lassen"
	if main.unlocked_zone < ZONE[n]:
		return "Ab Zone %d" % ZONE[n]
	return "Erst das Holzlager ausbauen" if main.wood_cap() < HOLZ[n] else ""


# ---------------------------------------------------------------- Host

@rpc("any_peer", "call_local", "reliable")
func req_ausbau() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var warum := sperre()
	if warum != "":
		main._tell(s, warum)
		return
	var n := stufe() + 1
	var p := preis()
	if main.wood_store < HOLZ[n]:
		main._tell(s, "Zu wenig Holz im Lager: %d gebraucht, %d da." % [HOLZ[n], main.wood_store])
		return
	if main.money < p:
		main._tell(s, main.geld_fehlt(p))
		return
	main.wood_store -= HOLZ[n]
	main.money -= p
	var alle: Dictionary = main.prog.get("hausst", {}).duplicate()
	alle[key] = n
	main.prog["hausst"] = alle
	main.sync_prog.rpc(main.prog)
	main._fill_racks()
	main._send_team(0, "%s hat ausgebaut: %s, Stufe %d!" % [main._pname(s), titel, n])
	ausbau_fx.rpc(n)


@rpc("authority", "call_local", "reliable")
func ausbau_fx(n: int) -> void:
	auffrischen()
	if not headless and not teile[n].is_empty():
		main.ausbau.herein(teile[n], "haus_" + key, "%s Stufe %d" % [tr(titel), n], -ort.node.global_basis.z)


# ---------------------------------------------------------------- Camp

## Ein Teil, das mit Stufe i dazukommt (bis: ab dieser Stufe ist es wieder weg)
func teil(i: int, mesh: String, pos := Vector3.ZERO, eltern: Node3D = null, bis := 99) -> Node3D:
	var n: Node3D = fk.teil(eltern if eltern else ort.node, GLB, mesh, pos)
	n.set_meta("bis", bis)
	teile[i].append(n)
	return n


## Kollision, die erst mit Stufe i gilt: [[Größe, Ort], ...]
func kollision(i: int, boxen: Array) -> void:
	formen[i].append_array(fk.kollision(ort.node, boxen).get_children())


func auffrischen() -> void:
	gezeigt = stufe()
	for i in teile.size():
		for t in teile[i]:
			if is_instance_valid(t):
				t.visible = i <= gezeigt and gezeigt < int(t.get_meta("bis", 99))
		for c in formen[i]:
			if is_instance_valid(c):
				(c as CollisionShape3D).set_deferred("disabled", i > gezeigt)


## Nach dem Laden und bei Gästen kommt der Stand erst nach dem Bauen an
func _process(_delta: float) -> void:
	if ort.node and gezeigt != stufe():
		auffrischen()


# ---------------------------------------------------------------- Fenster (über ort7: fk.ort_auf, fuellen)

func fenster(satz: String) -> void:
	var g = main.guistil
	var body: Node = main.overlay_body
	main.overlay_title.text = titel.to_upper()
	main.overlay_icon.texture = main.icon_tex(icon)
	main.overlay_icon.visible = true
	main.overlay_help.text = satz
	var i := stufe() + 1
	if i >= HOLZ.size():
		g.kachel(body, icon, g.GOLD, "%s Stufe %d" % [tr(titel), stufe()], "Fertig ausgebaut!", [], "card_max", stufe(), true)
	else:
		var warum := sperre()
		var holz: bool = main.wood_store >= HOLZ[i]
		g.kachel(body, icon, g.GOLD, "Ausbauen auf Stufe %d" % i,
			"%s\nDazu [color=%s][b]%d Holz[/b][/color] aus dem Holzlager" % [tr(NEU[i]), "#2f7a1f" if holz else "#9a3b1e", HOLZ[i]],
			[["Ausbauen" if warum == "" else warum, warum == "" and holz, _ausbauen, preis()]], "card" if warum == "" else "card_off", stufe(), true)
	if stufe() > 0:
		g.leiste(body, "Das steht schon")
		var v = g.blatt(body)
		for k in range(1, stufe() + 1):
			g.absatz(v, "[b]%d[/b]  %s" % [k, tr(NEU[k])])


func _ausbauen() -> void:
	main.ausbau.bestellen("haus_" + key)
	req_ausbau.rpc_id(1)


# ---------------------------------------------------------------- Prüfen

## Kauft alle Stufen durch. tun(i) prüft nach jeder Stufe, was sie im Haus bringt, und gibt Fehler zurück
func selbsttest(tun: Callable) -> Array:
	var f := []
	var war := [main.prog.get("hausst"), main.money, main.wood_store, main.unlocked_zone, main.prog.get("lager")]
	main.prog.erase("hausst")
	main.prog["lager"] = {"st": 5}
	main.unlocked_zone = main.MAX_ZONE
	main.wood_store = HOLZ[1]
	main.money = 0.0
	req_ausbau()
	main.money = 1e30
	main.wood_store = HOLZ[1] - 1
	req_ausbau()
	main.wood_store = HOLZ[1]
	main.unlocked_zone = ZONE[1] - 1
	req_ausbau()
	if stufe() != 0:
		f.append("%s ausbau ohne geld, holz oder zone" % key)
	main.unlocked_zone = main.MAX_ZONE
	main.prog.erase("lager")
	if (sperre() == "") != (main.wood_cap() >= HOLZ[1]):
		f.append("%s sperre holzlager" % key)
	main.prog["lager"] = {"st": 5}
	var alt := 0.0
	for i in range(1, HOLZ.size()):
		var p := preis()
		if p <= alt or ZONE[i] <= ZONE[i - 1] or HOLZ[i] <= HOLZ[i - 1] or NEU[i] == "":
			f.append("%s stufe %d: preis %.0f nach %.0f" % [key, i, p, alt])
		alt = p
		main.wood_store = HOLZ[i] + 1
		main.money = p + 1.0
		req_ausbau()
		if stufe() != i or main.wood_store != 1 or main.money > 1.1:
			f.append("%s ausbau %d: %d %d" % [key, i, stufe(), main.wood_store])
		if teile[i].is_empty() or teile[i].any(func(t): return not t.visible) or i + 1 < HOLZ.size() and teile[i + 1].any(func(t): return t.visible):
			f.append("%s stufe %d nicht zu sehen" % [key, i])
		f.append_array(tun.call(i))
	req_ausbau()
	if stufe() != HOLZ.size() - 1:
		f.append("%s über die letzte stufe" % key)
	main.prog["hausst"] = {key: 1}  # wie nach dem Laden oder beim Gast: nur der Stand ändert sich
	_process(0.0)
	if not teile[1][0].visible or teile[2][0].visible:
		f.append("%s zeigt nach dem laden die falsche stufe" % key)
	for k in [["hausst", war[0]], ["lager", war[4]]]:
		if k[1] == null:
			main.prog.erase(k[0])
		else:
			main.prog[k[0]] = k[1]
	main.money = war[1]
	main.wood_store = war[2]
	main.unlocked_zone = war[3]
	auffrischen()
	return f
