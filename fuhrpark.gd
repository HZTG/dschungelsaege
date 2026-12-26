extends Node
## Update 203: Schubkarre und Holzlaster wachsen in Stufen. Die Stufe gehört dem Team (main.prog.fuhrpark, der Host rechnet) und bleibt in jeder Runde.
## Jede Stufe sieht man am Fahrzeug selbst: Karre = eigenes Modell, Laster = Teile, die dazukommen (art/fuhrpark.py).
## Hier stehen Plätze, Preise, Modelle und wo die Stämme liegen. Fahren, laden und auskippen machen holz2.gd und laster.gd.
## Kaufen: Karre im Fenster vom Holzlager, Laster hinten an der Ladefläche (ohne Holz auf dem Rücken).

const D := {
	"karre": {"name": "Schubkarre", "bau": "lager", "icon": "st_karre", "platz": [12, 16, 22, 30, 40], "holz": [0, 25, 80, 200, 500], "zone": [0, 2, 4, 7, 11], "teil": 0.1,
		"neu": ["", "Höhere Bretter", "Breite Wanne und zwei Räder", "Lange Wanne, vier Räder und Laterne", "Hohe Wände mit Gold und Sägeblatt"]},
	"laster": {"name": "Holzlaster", "bau": "holzhof", "icon": "st_laster", "platz": [40, 55, 75, 100, 130], "holz": [0, 50, 150, 400, 900], "zone": [0, 3, 6, 10, 16], "teil": 0.12,
		"neu": ["", "Hohe Rungen", "Bordwände und Werkzeugkästen", "Bügel mit Lampen", "Gold und Sägeblätter"]},
}
const GLB := "res://models/fuhrpark.glb"
const KARRE_R := 0.53          # Dicke der Stämme in der Karre (Stamm-Modell: 0.25 m Radius, 1.6 m lang)
## Karre je Stufe: Stämme je Lage, Mitten der Stapel (z), Länge der Stämme, Höhe der Wände
const KARRE_LAGE := [[[3, 2, 1], [-0.1], 0.6, 0.92], [[3, 2, 3], [-0.1], 0.6, 1.16], [[4, 3, 4], [-0.1], 0.6, 1.16], [[4, 3, 4], [-0.03, -0.93], 0.53, 1.16], [[4, 3, 4, 3], [-0.03, -0.93], 0.53, 1.34]]
## Laster je Stufe: Stämme je Lage, Dicke, Abstand nebeneinander, Abstand der Lagen
const LASTER_LAGE := [[[4, 3, 4, 3], 1.0, 0.54, 0.43], [[4, 3, 4, 3, 4], 1.0, 0.54, 0.43], [[5, 4, 5, 4, 5], 0.88, 0.47, 0.375], [[5, 4, 5, 4, 5, 4], 0.88, 0.47, 0.375], [[5, 4, 5, 4, 5, 4, 5], 0.88, 0.47, 0.375]]

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var gezeigt := {"karre": 0, "laster": 0, "lager": 0}
var teile: Array = []          # Laster: je Stufe das Teil, das dazukommt


func stand() -> Dictionary:
	return main.prog.get("fuhrpark", {})


func stufe(k: String) -> int:
	return clampi(int(stand().get(k, 0)), 0, D[k].platz.size() - 1)


func platz(k: String) -> int:
	return D[k].platz[stufe(k)]


func holz(k: String) -> int:
	return D[k].holz[mini(stufe(k) + 1, D[k].holz.size() - 1)]


func preis(k: String) -> float:
	return main.zone_preis_fest(int(D[k].zone[mini(stufe(k) + 1, D[k].zone.size() - 1)]) + 1) * float(D[k].teil) * main.helfer2.rabatt()


## "" = kann ausgebaut werden, sonst der Grund
func sperre(k: String) -> String:
	var n := stufe(k) + 1
	if n >= D[k].platz.size():
		return "Höchste Stufe erreicht"
	if not main.baustellen.steht(D[k].bau):
		return "Steht noch nicht, erst bauen lassen"
	if main.unlocked_zone < int(D[k].zone[n]):
		return "Ab Zone %d" % D[k].zone[n]
	return ""


# ---------------------------------------------------------------- Host

func _setze(k: String, v: int) -> void:
	var s := stand().duplicate()
	s[k] = v
	main.prog["fuhrpark"] = s
	main.sync_prog.rpc(main.prog)


## Host: war schon einmal randvoll. Erst dann empfiehlt raten.gd den Ausbau
func war_voll(k: String) -> void:
	if int(stand().get("voll_" + k, -1)) != stufe(k):
		_setze("voll_" + k, stufe(k))


func empfehlen(k: String) -> bool:
	return sperre(k) == "" and int(stand().get("voll_" + k, -1)) == stufe(k) and main.wood_store >= holz(k)


@rpc("any_peer", "call_local", "reliable")
func req_ausbau(k: String) -> void:
	if not multiplayer.is_server() or not D.has(k):
		return
	var s: int = main._sender()
	var warum := sperre(k)
	if warum != "":
		main._tell(s, warum)
		return
	var h := holz(k)
	var p := preis(k)
	if main.wood_store < h:
		main._tell(s, "Zu wenig Holz im Lager: %d gebraucht, %d da." % [h, main.wood_store])
		return
	if main.money < p:
		main._tell(s, main.geld_fehlt(p))
		return
	main.wood_store -= h
	main.money -= p
	_setze(k, stufe(k) + 1)
	main._fill_racks()
	main._send_team(0, ("%s hat die Schubkarren ausgebaut: Platz für %d Stämme!" if k == "karre" else "%s hat den Holzlaster ausgebaut: Platz für %d Stämme!") % [main._pname(s), platz(k)])
	ausbau_fx.rpc(k, stufe(k))


@rpc("authority", "call_local", "reliable")
func ausbau_fx(k: String, n: int) -> void:
	if headless:
		return
	zeigen()
	var text := "%s Stufe %d" % [tr(D[k].name), n]
	if k == "laster":
		main.ausbau.herein([teile[n]], k, text, main.laster.node.global_basis.x - main.laster.node.global_basis.z * 0.4)
	else:
		var meine: Dictionary = main.holz2.karren.get(main._my_id(), {})
		if meine.get("node") and not meine.push:
			main.ausbau.herein([meine.node.get_node("Karre")], k, text, meine.node.global_basis.x - meine.node.global_basis.z)


# ---------------------------------------------------------------- Welt

func bauen() -> void:
	for i in D.laster.platz.size():
		teile.append(null)
		if i > 0 and not headless:
			teile[i] = fk.teil(main.laster.node, "fuhrpark", "LasterStufe%d" % i, Vector3.ZERO)
	zeigen()


## Stufen an den Fahrzeugen zeigen (nach Kauf, Laden und Beitritt)
func zeigen() -> void:
	gezeigt = {"karre": stufe("karre"), "laster": stufe("laster"), "lager": main.funktionen.lagerhaus.stufe()}
	if headless:
		return
	main.funktionen.lagerhaus.auffrischen()
	main._fill_racks()
	for i in range(1, teile.size()):
		teile[i].visible = i <= gezeigt.laster
	main.laster._stapel()
	for k in main.holz2.karren.values():
		if k.node:
			k.node.get_node("Karre").mesh = karre_mesh()
			main.holz2._karre_ladung(k, false)


func _process(_delta: float) -> void:
	if main.in_game and (gezeigt.karre != stufe("karre") or gezeigt.laster != stufe("laster") or gezeigt.lager != main.funktionen.lagerhaus.stufe()):  # der Stand kam erst nach dem Aufbauen (geladen oder beigetreten)
		zeigen()


func karre_mesh() -> Mesh:
	return main.glb_mesh(GLB, "Karre%d" % stufe("karre")) if stufe("karre") > 0 else main.glb_mesh(main.holz2.GLB, "Schubkarre")


## Plätze der Stämme in der Karre (lokal), von unten nach oben
func karre_stapel() -> Array[Transform3D]:
	var e: Array = KARRE_LAGE[stufe("karre")]
	var out: Array[Transform3D] = []
	var lage := Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(KARRE_R, e[2], KARRE_R))
	for i in e[0].size():
		for z in e[1]:
			for j in e[0][i]:
				out.append(Transform3D(lage, Vector3((j - (e[0][i] - 1) * 0.5) * 0.27, 0.675 + i * 0.236, z)))
	return out


## So hoch liegt ein Riesenstamm (Mitte) auf den Wänden der Karre
func riese_hoch() -> float:
	return float(KARRE_LAGE[stufe("karre")][3]) + 0.6


## Plätze der Stämme auf dem Laster (lokal)
func laster_stapel() -> Array[Transform3D]:
	var e: Array = LASTER_LAGE[stufe("laster")]
	var out: Array[Transform3D] = []
	var lage := Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(e[1], 2.6, e[1]))
	for i in e[0].size():
		for j in e[0][i]:
			out.append(Transform3D(lage, Vector3((j - (e[0][i] - 1) * 0.5) * float(e[2]), 1.08 + 0.25 * float(e[1]) + i * float(e[3]), 1.55)))
	return out


# ---------------------------------------------------------------- Fenster

func kachel(body: Node, k: String) -> void:
	var g = main.guistil
	var i := stufe(k) + 1
	if i >= D[k].platz.size():
		g.kachel(body, D[k].icon, g.GOLD, "%s Stufe %d" % [tr(D[k].name), stufe(k)], main.tr("Fertig ausgebaut! Platz für %d Stämme.") % platz(k), [], "card_max", stufe(k))
		return
	var warum := sperre(k)
	var da: bool = main.wood_store >= holz(k)
	g.kachel(body, D[k].icon, g.GOLD, main.tr("%s ausbauen auf Stufe %d") % [tr(D[k].name), i],
		main.tr("%s\nPlatz %d → [color=#2f7a1f][b]%d[/b][/color]\nDazu [color=%s][b]%d Holz[/b][/color] aus dem Holzlager") % [tr(D[k].neu[i]), platz(k), D[k].platz[i], "#2f7a1f" if da else "#9a3b1e", holz(k)],
		[["Ausbauen" if warum == "" else warum, warum == "" and da, func():
			main.ausbau.bestellen(k)
			req_ausbau.rpc_id(1, k), preis(k)]], "card" if warum == "" else "card_off", stufe(k), true)


## main.open_overlay("fk_Fuhrpark"), aus laster.gd
func fill() -> void:
	main.overlay_title.text = "HOLZLASTER"
	main.guistil.absatz(main.guistil.blatt(main.overlay_body), main.tr("Jetzt auf der Ladefläche: %d von %d Stämmen.") % [main.laster.menge, platz("laster")])
	kachel(main.overlay_body, "laster")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var war := [main.prog.get("fuhrpark"), main.money, main.wood_store, main.unlocked_zone, main.prog.get("laster"), main.carry_list.get(1, []), main.holz2.karre_liste.get(1, [])]
	main.prog.erase("fuhrpark")
	for k in D:
		var e: Dictionary = D[k]
		main.unlocked_zone = main.MAX_ZONE
		main.wood_store = holz(k)
		main.money = 0.0
		req_ausbau(k)
		if stufe(k) != 0:
			f.append("fuhrpark %s ausbau ohne Geld" % k)
		main.unlocked_zone = int(e.zone[1]) - 1
		main.money = 1e12
		req_ausbau(k)
		if stufe(k) != 0:
			f.append("fuhrpark %s ausbau vor der Zone" % k)
		main.unlocked_zone = main.MAX_ZONE
		for i in range(1, e.platz.size()):
			main.wood_store = holz(k) + 1
			main.money = preis(k) + 1.0
			req_ausbau(k)
			if stufe(k) != i or platz(k) != e.platz[i] or main.wood_store != 1 or main.money > 1.1:
				f.append("fuhrpark %s stufe %d: %d, %d Holz" % [k, i, stufe(k), main.wood_store])
			f.append_array(_liegt(k))
			if k == "karre" and karre_mesh().get_aabb().size.x > main.holz2.park_pos(0).distance_to(main.holz2.park_pos(1)):
				f.append("fuhrpark karre stufe %d: am Unterstand stecken die Karren ineinander" % i)
		req_ausbau(k)
		if stufe(k) != e.platz.size() - 1:
			f.append("fuhrpark %s über die letzte Stufe" % k)
	for i in D.laster.platz.size():  # der Laster nimmt genau so viel, wie die Stufe sagt, der Rest bleibt im Rucksack
		main.prog["fuhrpark"] = {"laster": i}
		main.prog["laster"] = []
		main.carry_list[1] = range(200).map(func(_x): return [1, 1.0, 1])
		main.laster._aufladen(1)
		if main.laster.ladung().size() != D.laster.platz[i] or main.carry_list[1].size() != 200 - D.laster.platz[i] or int(stand().get("voll_laster", -1)) != i:
			f.append("fuhrpark laster stufe %d nimmt %d" % [i, main.laster.ladung().size()])
	for e in [["fuhrpark", war[0]], ["laster", war[4]]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	main.laster.ladung_fx(main.laster.ladung().size(), 0)
	main._set_carry_list(1, war[5])
	main.money = war[1]
	main.wood_store = war[2]
	main.unlocked_zone = war[3]
	main.sync_prog.rpc(main.prog)
	return f


## Kein Stamm steckt im anderen, im Boden oder in der Wand
func _liegt(k: String) -> Array:
	var f := []
	var l := karre_stapel() if k == "karre" else laster_stapel()
	var dick := 2.0 * 0.25 * l[0].basis.x.length()
	var boden := 0.54 if k == "karre" else 1.08
	var breit := (0.43 if stufe("karre") < 2 else 0.56) if k == "karre" else 1.19
	for i in l.size():
		if l[i].origin.y - dick * 0.5 < boden - 0.01 or absf(l[i].origin.x) + dick * 0.5 > breit:
			f.append("fuhrpark %s Stufe %d: Stamm %d steckt in Boden oder Wand" % [k, stufe(k), i])
		for j in i:
			var ab := l[i].origin - l[j].origin
			if Vector2(ab.x, ab.y).length() < dick - 0.02 and absf(ab.z) < 1.6 * l[i].basis.y.length() - 0.001:
				f.append("fuhrpark %s Stufe %d: Stamm %d in %d" % [k, stufe(k), i, j])
	return f


func posen() -> void:
	var h: Node = main.holz2
	var ln: Node3D = main.laster.node
	for i in D.karre.platz.size():
		for voll in [false, true]:
			main.shot_posen.append(["karre_%d_%s" % [i, "voll" if voll else "leer"], func():
				main.open_overlay("")
				main.prog["fuhrpark"] = {"karre": i, "laster": i}
				zeigen()
				h.karre_liste[1] = range(platz("karre") if voll else 0).map(func(x): return [1 + x % 4, 10.0])
				h._karre_senden(1)
				var ort: Vector3 = h.stand_pos() + Vector3(0, 0, -7.0)
				h.karren[1].pos = ort
				h.karren[1].yaw = 0.0
				main._pose(ort + Vector3(-2.0, 0.6, -2.6), ort + Vector3(0, 0.75, -0.2), -0.25)
				await main.get_tree().create_timer(0.8).timeout])
			main.shot_posen.append(["laster_%d_%s" % [i, "voll" if voll else "leer"], func():
				main.prog["fuhrpark"] = {"karre": i, "laster": i}
				zeigen()
				main.laster.ladung_fx(platz("laster") if voll else 0, 0)
				main._pose(ln.global_transform * Vector3(-5.6, 1.6, 7.6), ln.global_transform * Vector3(0, 1.9, 0.6), -0.12)])
	main.shot_posen.append(["karren_stand", func():
		main.prog["fuhrpark"] = {"karre": 4, "laster": 4}
		h.karre_liste[1] = []
		h._karre_senden(1)
		h.karren[1].pos = h.park_pos(0)
		h.karren[1].yaw = h.stand_ry() + PI
		for i in 3:  # die Karren von drei Mitspielern
			var mi := MeshInstance3D.new()
			mi.mesh = karre_mesh()
			main.add_child(mi)
			mi.position = h.park_pos(i + 1)
			mi.rotation.y = h.stand_ry() + PI
		zeigen()
		main._pose(h.stand_pos() + Vector3(1.0, 0.8, -6.0), h.stand_pos() + Vector3(0, 0.8, 0), -0.1)
		await main.get_tree().create_timer(0.8).timeout])
	main.shot_posen.append(["karre_schieben", func():
		h.karre_liste[1] = range(40).map(func(x): return [1 + x % 4, 10.0])
		main._pose(h.stand_pos() + Vector3(3.0, 0.3, -7.0), h.stand_pos() + Vector3(-20, 0, -7.0), -0.1)
		h.karren[1].push = true
		h._karre_senden(1)
		if main.local_player.first_person:
			main.local_player.toggle_view()
		await main.get_tree().create_timer(1.0).timeout])
	main.shot_posen.append(["karre_ich", func():
		main.local_player.toggle_view()
		await main.get_tree().create_timer(0.8).timeout])
	main.shot_posen.append(["helfer_kiste", func():
		h.karren[1].push = false
		main.prog.hw = [{"n": "Kurt", "k": 0, "xp": 0.0, "mood": 100.0, "task": "", "tr": "flink"}]
		var ort: Vector3 = h.stand_pos() + Vector3(4.0, 0, -7.0)
		var vor := Vector3.LEFT
		main.workers = [{"kind": 0, "pos": ort, "yaw": 0.0, "state": 6, "tree": -1, "t": 0.0, "sector": 0.0, "drop": -1, "samm": {"ziel": -2, "holz": ["harz", "juwel", "eisen", "kristall"], "t": 0.0, "roh": true, "hin": ort + vor * 40.0}}]
		main._pose(ort + vor * 8.0 + Vector3(1.5, 0.3, 0), ort + vor * 5.0 + Vector3(0, 1.0, 0), -0.1)
		await main.get_tree().create_timer(1.0).timeout
		for i in 4:
			var id: int = main.next_drop_id
			main._server_spawn_drop(ort, ["harz", "juwel", "eisen", "kristall"][i], 0)
			main.sammler.nehmen_fx(id, 0, i)
		await main.get_tree().create_timer(0.5).timeout
		var hn: Node3D = main.worker_vis[0].node.duplicate()  # steht still, der echte läuft weiter
		main.add_child(hn)
		hn.global_position = ort
		hn.rotation.y = 0.0
		main._pose(ort + Vector3(1.6, 0.4, -2.6), ort + Vector3(0, 1.0, 0), -0.1)])
	main.shot_posen.append(["fuhrpark_laster", func():
		h.karre_liste[1] = []
		h.karren[1].push = false
		h._karre_senden(1)
		main.prog["fuhrpark"] = {"karre": 1, "laster": 1}
		main.laster.ladung_fx(platz("laster"), 0)
		main.wood_store = 270
		main.money = 1e9
		main.unlocked_zone = 6
		main._pose(ln.global_transform * Vector3(0, 0.3, 7.5), ln.global_transform * Vector3(0, 1.4, 0), 0.0)
		await fk.zeig_fenster(self, ln.global_position)])
	main.shot_posen.append(["fuhrpark_karre", func():
		main.prog["lager"] = {"st": 3}
		main.open_overlay("truhe")
		main.overlay_layer.visible = true
		main.overlay.visible = true
		await main.get_tree().create_timer(0.9).timeout])


# ---------------------------------------------------------------- Pflicht für Module in funktionen.gd: [E] läuft über holz2.gd, laster.gd und das Holzlager

func target(_pos: Vector3) -> Array:
	return []


func prompt(_t: Array) -> String:
	return ""


func use(_t: Array) -> void:
	pass


func innen_check() -> Array:
	return []
