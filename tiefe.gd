extends Node
## Update 163 "Die Tiefe": unter der Mine geht es immer weiter nach unten. Jeden Tag warten fünf Kammern (Reihenfolge, Rätsel und
## Funde aus dem Datum), jede sieht ganz anders aus. In jeder steht ein Tor, das nur mit den vier Hebeln aufgeht:
## 0 Reihenfolge: über dem Tor hängen Bilder, die Hebel mit denselben Bildern in dieser Reihe ziehen
## 1 Weichen: Lore erst zu den Kristallen, dann beladen auf die goldene Platte schicken
## 2 Waage: Hebel legen verschieden schwere Steine auf, der Zeiger muss auf den grünen Pfeil
## Ist das Tor auf, rollt eine Lore heraus und bringt jeden tiefer. Nach der fünften fährt sie voller Schätze nach oben.
## In jeder Kammer liegt eine verlorene Zwergensache, alle zehn stehen im Regal bei Bruni (Etage 2).
## Der Host entscheidet alles (req_*), alle ziehen gemeinsam an denselben Hebeln. Nichts tut weh, Fehler kosten nur einen Versuch.
## Daten: prog.tiefe {tag, dran: heute gelöst 0..5, tief: jemals gelöst, fund: [ids], k: 5x {h: 4 Hebel, s: Schritt, l: Lore beladen, z: Fund oder ""}}

const AB := 7                  # ab dieser Zone fährt der Korb in die Tiefe
const N := 5
const GLB := "res://models/tiefe.glb"
const NAMEN := ["Pilzgarten", "Zahnrad-Halle", "Eiskammer", "Kristall-Dom", "Festsaal der Zwerge"]
const TIPP := ["Zieh die Hebel so, wie die Bilder über dem Tor hängen.", "Stell die Weichen: erst zu den Kristallen, dann auf die goldene Platte.", "Leg Steine auf die Waage, bis der Zeiger auf dem grünen Pfeil steht."]
const LICHT := [Color(0.86, 0.84, 0.95), Color(1.0, 0.88, 0.74), Color(0.9, 0.95, 1.0), Color(0.9, 0.84, 1.0), Color(1.0, 0.89, 0.72)]
const HELL := [1.5, 1.1, 0.95, 1.75, 1.15]
const FUNDE := {
	"loeffel": ["Brunis Grabe-Löffel", "Damit hat der Ur-Ur-Opa von Bruni die ganze Mine gegraben."], "helm": ["Kleiner Helm", "Innen steht: Bitte nicht als Suppenschüssel benutzen."],
	"kamm": ["Goldener Bartkamm", "Da hängt noch ein Knoten drin."], "krug": ["Bierkrug mit Schaum", "Der Schaum ist seit hundert Jahren frisch."],
	"stiefel": ["Linker Stiefel", "Der rechte läuft bestimmt noch irgendwo herum."], "wecker": ["Zwergen-Wecker", "Klingelt nur alle hundert Jahre."],
	"teddy": ["Kuschelbär Brummbart", "Auch harte Zwerge schlafen nicht gern allein."], "krone": ["Winzige Krone", "Der König hatte einen sehr kleinen Kopf."],
	"laterne": ["Ewige Laterne", "Keiner weiß, wo der Schalter ist."], "socke": ["Ringelsocke", "Riecht noch. Leider."]}
const MUSEUM := ["loeffel", "helm"]    # diese zwei hat auch das Museum (museum.gd, fund)
const GEWICHTE := [[1, 2, 4, 7], [1, 3, 5, 6], [2, 3, 4, 8], [1, 2, 5, 8]]
const HEBEL_X := [-6.2, -3.6, 3.6, 6.2]
const HEBEL_Z := 6.4
const TOR := Vector3(0, 0, -12.0)
const ENDEN := [Vector3(-6.4, 0, -4.6), Vector3(-2.2, 0, -4.6), Vector3(2.2, 0, -4.6), Vector3(6.4, 0, -4.6)]
const VERSTECK := [0.32, -0.42, 0.72, PI - 0.32, PI + 0.42, PI - 0.72]
const FAHRT := 2.4             # Sekunden, bis die Lore am Ziel ist

var main: Node
var fk: Node
var headless := DisplayServer.get_name() == "headless"
var node: Node3D = null        # kein Platz im Camp
const PLATZ := AABB()
var halle: Node3D              # die Kammer, in der man gerade ist (nur eine ist gebaut)
var hi := -1                   # welche
var teile := {}
var regal: Node3D
var regal_n := -1
var acc := 0.0
var faehrt := 0                # Host: bis dahin (ms) rollt die Lore, Hebel ruhen
var plan_tag := -1
var plan_x: Array = []
var auf := 0.0


# ---------------------------------------------------------------- Der Tag

func _tag() -> int:
	return main.minen2._day()


## Heute: je Kammer {b: Bild (Thema), r: Rätsel, folge / von, nach / g, ziel, ort: Versteck}
func plan(tag: int) -> Array:
	if tag == plan_tag:
		return plan_x
	var r := RandomNumberGenerator.new()
	r.seed = tag * 7919 + 163
	var themen := _mischen([0, 1, 2, 3, 4], r)
	var arten := _mischen([0, 1, 2, r.randi() % 3, r.randi() % 3], r)
	plan_x = []
	for i in N:
		var k := {"b": themen[i], "r": arten[i], "ort": r.randi() % VERSTECK.size()}
		match int(arten[i]):
			0:
				var f := []
				while f.size() < 4:
					var w := r.randi() % 4
					if f.is_empty() or f[-1] != w:
						f.append(w)
				k["folge"] = f
			1:
				var e := _mischen([0, 1, 2, 3], r)
				k["von"] = e[0]
				k["nach"] = e[1]
			2:
				var g := _mischen(GEWICHTE[r.randi() % GEWICHTE.size()].duplicate(), r)
				k["g"] = g
				k["ziel"] = int(g[0]) + int(g[1]) + (int(g[2]) if r.randf() < 0.5 else 0)
		plan_x.append(k)
	plan_tag = tag
	return plan_x


func _mischen(a: Array, r: RandomNumberGenerator) -> Array:
	for i in range(a.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
	return a


func st() -> Dictionary:
	return main.prog.get("tiefe", {})


func dran() -> int:
	return int(st().get("dran", 0))


func ort(i: int) -> Vector3:
	return Vector3(main.CAVE_X, 0, -500.0 - 200.0 * i)


## In welcher Kammer ist dieser Punkt? -1 = keine
func wo(p: Vector3) -> int:
	if p.x < main.CAVE_X - 40.0 or p.z > -400.0:
		return -1
	var i := roundi((-500.0 - p.z) / 200.0)
	return i if i >= 0 and i < N and main._flat(p).distance_to(ort(i)) < 30.0 else -1


## Host: neuer Tag, neue Kammern. Solange jemand unten ist, bleibt alles, wie es ist.
func _neuer_tag() -> void:
	var d := st()
	if int(d.get("tag", -1)) == _tag():
		return
	if d.has("k"):
		for p in main.players_node.get_children():
			if wo(p.global_position) >= 0:
				return
	var fund: Array = d.get("fund", [])
	var fehlt := FUNDE.keys().filter(func(x): return not x in fund)
	var r := RandomNumberGenerator.new()
	r.seed = _tag() * 31 + fund.size()
	_mischen(fehlt, r)
	var k := []
	for i in N:
		k.append({"h": [0, 0, 0, 0], "s": 0, "l": false, "z": fehlt[i] if i < fehlt.size() else ""})
	main.prog["tiefe"] = {"tag": _tag(), "dran": 0, "tief": int(d.get("tief", 0)), "fund": fund, "k": k}
	zust.rpc(main.prog["tiefe"])


@rpc("authority", "call_local", "reliable")
func zust(d: Dictionary) -> void:
	main.prog["tiefe"] = d
	_zeigen()


# ---------------------------------------------------------------- Host: Hebel, Lore, Waage

@rpc("any_peer", "call_local", "reliable")
func req_rein() -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var p: Node3D = main._player(s)
	if p == null or main.unlocked_zone < AB or (main.cave_of(p.global_position) < 0 and main._flat(p.global_position).distance_to(main._flat(main.mine_door())) > 16.0):
		return
	_neuer_tag()
	zust.rpc_id(s, st())
	rein.rpc_id(s, mini(dran(), N - 1))


@rpc("authority", "call_local", "reliable")
func rein(i: int) -> void:
	main.open_overlay("")
	main._fade(func(): _hin(i))


func _hin(i: int) -> void:
	_bauen(i)
	main.teleport_to(ort(i) + Vector3(0, 0, 9.6))
	main.local_player.yaw = 0.0
	var nr := _nummer(i)
	main.show_banner("KAMMER %d" % nr, NAMEN[int(plan(int(st().tag))[i].b)])
	if i >= dran():
		main.notify_local(TIPP[int(plan(int(st().tag))[i].r)])


## Die wievielte Kammer überhaupt: es geht jeden Tag tiefer
func _nummer(i: int) -> int:
	return int(st().get("tief", 0)) - dran() + i + 1


@rpc("any_peer", "call_local", "reliable")
func req_hebel(i: int, h: int) -> void:
	if not multiplayer.is_server() or h < 0 or h > 3 or i != dran() or i >= N or Time.get_ticks_msec() < faehrt:
		return
	var p: Node3D = main._player(main._sender())
	if p == null or wo(p.global_position) != i:
		return
	ziehen(i, h)


## Host: ein Hebel wurde gezogen. Gibt zurück, ob das Tor jetzt auf ist (bei der Lore erst nach der Fahrt).
func ziehen(i: int, h: int) -> bool:
	var pl: Dictionary = plan(int(st().tag))[i]
	var k: Dictionary = st().k[i]
	match int(pl.r):
		0:
			if h != int(pl.folge[int(k.s)]):
				k["s"] = 0
				k["h"] = [0, 0, 0, 0]
				klang.rpc(i, "falsch")
			else:
				k["s"] = int(k.s) + 1
				k.h[h] = 1 - int(k.h[h])
				klang.rpc(i, "gut")
				if int(k.s) >= pl.folge.size():
					return _offen(i)
		1:
			if h < 3:
				k.h[h] = 1 - int(k.h[h])
				klang.rpc(i, "hebel")
			else:
				var e := _ende(k.h)
				faehrt = Time.get_ticks_msec() + int((FAHRT * 2.0 + 0.8) * 1000.0)
				fahrt.rpc(i, k.h.duplicate(), bool(k.l), e == int(pl.von), e == int(pl.nach) and bool(k.l))
				get_tree().create_timer(FAHRT).timeout.connect(func(): _angekommen(i, e, int(st().tag)))
				return false
		2:
			k.h[h] = 1 - int(k.h[h])
			klang.rpc(i, "hebel")
			if _summe(pl, k) == int(pl.ziel):
				return _offen(i)
	zust.rpc(st())
	return false


func _ende(h: Array) -> int:
	return int(h[1]) if int(h[0]) == 0 else 2 + int(h[2])


func _summe(pl: Dictionary, k: Dictionary) -> int:
	var s := 0
	for j in 4:
		s += int(pl.g[j]) * int(k.h[j])
	return s


func _angekommen(i: int, e: int, tag: int) -> bool:
	if int(st().get("tag", -1)) != tag or i != dran():
		return false
	var pl: Dictionary = plan(tag)[i]
	var k: Dictionary = st().k[i]
	if e == int(pl.nach) and bool(k.l):
		return _offen(i)
	if e == int(pl.von):
		k["l"] = true
	zust.rpc(st())
	return false


## Host: Rätsel gelöst. Alle, die in der Kammer sind, bekommen etwas.
func _offen(i: int) -> bool:
	var d := st()
	d["dran"] = i + 1
	d["tief"] = int(d.tief) + 1
	klang.rpc(i, "offen")
	var geld: float = (40.0 if i == N - 1 else 12.0) * main.zone_value(main.unlocked_zone) * main.mill_mult()
	print("MP tiefe.gd:257 ", main.money)
	main.money += geld
	for p in main.players_node.get_children():
		if wo(p.global_position) == i:
			main._give(p.peer_id, "kristall" if i == N - 1 else ("eisen" if main.unlocked_zone >= 10 else "kupfer"), 2)
			fk.opaaxt.fort(p.peer_id, "kammer")
	main._send_team(0, "Kammer %d ist offen! Das Team bekommt %s Geld." % [int(d.tief), main.fmt(geld)])
	zust.rpc(d)
	return true


@rpc("any_peer", "call_local", "reliable")
func req_fund(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= N or not st().has("k"):
		return
	var s: int = main._sender()
	var p: Node3D = main._player(s)
	if p == null or wo(p.global_position) != i:
		return
	nehmen(s, i)


func nehmen(s: int, i: int) -> void:
	var d := st()
	var id := str(d.k[i].z)
	if id == "" or id in d.fund:
		return
	d.k[i]["z"] = ""
	d.fund.append(id)
	var mu: Node = fk.museum
	if id in MUSEUM and mu.has_method("fund"):
		mu.fund(id, s)
	if d.fund.size() == FUNDE.size():
		for p in main.players_node.get_children():
			main._give(p.peer_id, "juwel", 2)
	main._send_team(0, "%s hat eine Zwergensache gefunden: %s. Jetzt sind es %d von %d." % [main._pname(s), FUNDE[id][0], d.fund.size(), FUNDE.size()])
	main._tell(s, FUNDE[id][1])
	zust.rpc(d)


@rpc("authority", "call_local", "reliable")
func klang(i: int, was: String) -> void:
	if headless or hi != i or halle == null:
		return
	var p := halle.global_position
	match was:
		"falsch":
			main.play_sfx("kette", null, 2.0, 0.8)
			main.notify_local("Klonk. Alle Hebel springen zurück.")
		"gut":
			main.play_sfx("klingel", null, -6.0, 0.9 + 0.12 * int(st().k[i].s))
		"hebel":
			main.play_sfx("klack", null, -2.0, 0.8)
		"offen":
			main.play_sfx("fanfare", null, -4.0)
			main.play_sfx("bumm", null, -9.0, 0.8)
			main._shake_near(p + TOR, 0.5, 40.0)


# ---------------------------------------------------------------- Kammer bauen (nur die eine, in der man steht)

func _t(name: String, p: Vector3, ry := 0.0, glb := GLB) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(glb, name)
	mi.position = p
	mi.rotation.y = ry
	halle.add_child(mi)
	return mi


func _koerper(form: Shape3D, p: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = form
	b.position = p
	b.add_child(cs)
	halle.add_child(b)


func _kasten(gr: Vector3, p: Vector3) -> void:
	var bs := BoxShape3D.new()
	bs.size = gr
	_koerper(bs, p + Vector3(0, gr.y * 0.5, 0))


func _weg() -> void:
	if halle:
		halle.queue_free()
	halle = null
	hi = -1
	teile = {}


func _bauen(i: int) -> void:
	if hi == i or not st().has("k"):
		return
	_weg()
	hi = i
	var pl: Dictionary = plan(int(st().tag))[i]
	var b := int(pl.b)
	halle = Node3D.new()
	halle.name = "TiefeKammer"
	main.add_child(halle)
	halle.global_position = ort(i)
	for nm in ["Halle%d" % b, "Deko%d" % b, "TorRahmen"]:
		var m := _t(nm, TOR if nm == "TorRahmen" else Vector3.ZERO)
		_koerper(m.mesh.create_trimesh_shape(), m.position)
	for j in 5:  # ruhiges Licht rundum
		var l := OmniLight3D.new()
		l.light_color = LICHT[b]
		l.light_energy = 2.6 * HELL[b]
		l.omni_range = 15.0
		l.position = Vector3(cos(TAU * j / 5.0 + 0.3) * 7.5, 4.6, sin(TAU * j / 5.0 + 0.3) * 7.5)
		halle.add_child(l)
	teile["tor"] = _t("TorStein", TOR + Vector3(0, 0, -0.1))
	_kasten(Vector3(4.2, 5.0, 0.5), TOR)
	_t("TiefKorb", Vector3(0, 0, 12.2), PI)
	_kasten(Vector3(3.0, 3.4, 0.2), Vector3(0, 0, 13.3))
	teile["raeder"] = []
	if b == 1:
		for z in [[Vector3(-14.4, 3.4, -1.2), 2.3, 0.35, "Zahnrad"], [Vector3(-14.4, 3.9, 2.9), 1.75, -0.46, "ZahnradDunkel"], [Vector3(14.4, 3.5, 1.2), 2.6, 0.3, "ZahnradDunkel"], [Vector3(14.4, 4.0, -3.0), 1.6, -0.49, "Zahnrad"]]:
			var r := _t(z[3], z[0])
			r.basis = Basis(Vector3(0, 0, 1), PI / 2).scaled(Vector3.ONE * float(z[1]))
			teile.raeder.append([r, r.basis, z[2]])
	# Hebel mit Schild
	teile["hebel"] = []
	for h in 4:
		var p := Vector3(HEBEL_X[h], 0, HEBEL_Z)
		_t("HebelFuss", p)
		teile.hebel.append(_t("HebelStange", p + Vector3(0, 0.55, 0)))
		_kasten(Vector3(1.0, 1.2, 0.9), p)
		if int(pl.r) == 2:
			_gewicht(int(pl.g[h]), p + Vector3(0, 2.44, -0.4), 0.7)
		else:
			_t("ZeichenLos" if int(pl.r) == 1 and h == 3 else "Zeichen%d" % h, p + Vector3(0, 1.95, -0.28)).scale = Vector3.ONE * 0.92
	teile["lampen"] = []
	match int(pl.r):
		0:
			for j in pl.folge.size():
				var x: float = (j - (pl.folge.size() - 1) * 0.5) * 1.45
				var z := _t("Zeichen%d" % int(pl.folge[j]), TOR + Vector3(x, 6.02, 0.62))
				z.scale = Vector3.ONE * 1.35
				teile.lampen.append([_t("LampeAn", TOR + Vector3(x, 7.35, 0.75)), _t("LampeAus", TOR + Vector3(x, 7.35, 0.75))])
			_gleis([Vector3(0, 0, 3.0), Vector3(0, 0, -9.6)])
		1:
			_weichen_bauen(pl)
		2:
			_waage_bauen(pl)
	teile["lore"] = _t("Lore", Vector3(0, 0, -14.6), 0.0, "res://models/minen.glb")
	if i == N - 1:
		var hau := MeshInstance3D.new()
		hau.mesh = main.glb_mesh(GLB, "KristallHaufen")
		hau.scale = Vector3.ONE * 0.7
		hau.position.y = 0.75
		teile.lore.add_child(hau)
	var id := str(st().k[i].z)
	if id != "":
		var w: float = VERSTECK[int(pl.ort)]
		teile["fund"] = _t("Zfund_" + id, Vector3(cos(w) * 9.2, 0, sin(w) * 9.2), -w - PI / 2 + 0.3)
	if _nummer(i) > 0 and int(pl.r) != 0:
		var lbl: Label3D = main._label("KAMMER %d" % _nummer(i), TOR + Vector3(0, 6.0, 0.62), halle, 110)
		lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		lbl.pixel_size = 0.013  # _label deckelt die Schrift
	auf = 1.0 if i < dran() else 0.0
	_zeigen()


func _gewicht(g: int, p: Vector3, f := 1.0) -> MeshInstance3D:
	var m := _t("Gewicht", p)
	m.scale = Vector3.ONE * (0.55 + 0.11 * g) * f
	return m


func _gleis(punkte: Array) -> void:
	for j in punkte.size() - 1:
		var a: Vector3 = punkte[j]
		var b: Vector3 = punkte[j + 1]
		var n := maxi(1, roundi(a.distance_to(b) / 2.0))
		for q in n:
			var s := _t("Schiene", a.lerp(b, (q + 0.5) / n), atan2(b.x - a.x, b.z - a.z), "res://models/minen.glb")
			s.scale.z = a.distance_to(b) / n / 2.0


const W0 := Vector3(0, 0, 5.6)
const W1 := Vector3(0, 0, 2.2)
const W2 := [Vector3(-4.3, 0, -0.9), Vector3(4.3, 0, -0.9)]


func _pfad(h: Array) -> Array:
	return [W0, W1, W2[int(h[0])], ENDEN[_ende(h)]]


func _weichen_bauen(pl: Dictionary) -> void:
	_gleis([W0, W1])
	for s in 2:
		_gleis([W1, W2[s]])
		for e in 2:
			_gleis([W2[s], ENDEN[s * 2 + e]])
	teile["weichen"] = []
	for j in 3:
		var p: Vector3 = W1 if j == 0 else W2[j - 1]
		teile.weichen.append(_t("Weiche", p + Vector3(0, 0.25, 0)))
		var pf := p + Vector3(0.0 if j == 0 else (-1.5 if j == 1 else 1.5), 0, 0.9 if j else 0.0) + (Vector3(1.6, 0, 0.6) if j == 0 else Vector3.ZERO)
		var z := _t("Zeichen%d" % j, pf + Vector3(0, 1.1, 0))  # gleiches Bild wie am Hebel
		z.scale = Vector3.ONE * 0.9
		var stab := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.07
		cm.height = 1.1
		cm.radial_segments = 6
		stab.mesh = cm
		stab.material_override = fk.mat(Color(0.3, 0.2, 0.12))
		stab.position = pf + Vector3(0, 0.55, -0.06)
		halle.add_child(stab)
	for e in 4:
		if e == int(pl.von):
			_t("KristallHaufen", ENDEN[e] + Vector3(0, 0, -1.9)).scale = Vector3.ONE * 1.25
		elif e == int(pl.nach):
			teile["platte"] = _t("Druckplatte", ENDEN[e] + Vector3(0, 0, -0.4))
		else:
			_t("Prellbock", ENDEN[e] + Vector3(0, 0, -1.2))
	teile["wagen"] = _t("Lore", W0, 0.0, "res://models/minen.glb")
	var la := MeshInstance3D.new()
	la.mesh = main.glb_mesh(GLB, "KristallHaufen")
	la.scale = Vector3.ONE * 0.6
	la.position.y = 0.8
	teile.wagen.add_child(la)
	teile["ladung"] = la


func _waage_bauen(pl: Dictionary) -> void:
	var p := Vector3(0, 0, -3.4)
	_t("WaageUhr", p)
	_kasten(Vector3(1.8, 4.0, 0.8), p)
	var sum := 0
	for g in pl.g:
		sum += int(g)
	teile["zmax"] = float(sum)
	teile["zeiger"] = _t("WaageZeiger", p + Vector3(0, 4.4, 0.24))
	var ma := _t("WaageMarke", p + Vector3(0, 4.4, 0.16))
	ma.rotation.z = _winkel(int(pl.ziel), sum)
	teile["schalen"] = []
	teile["steine"] = []
	for s in [-1.0, 1.0]:
		teile.schalen.append(_t("WaageSchale", p + Vector3(s * 1.55, 1.8, 0.12)))
	for j in 4:
		var q := Vector3(-0.42 + 0.84 * (j % 2), 0.1, 0.3 - 0.6 * (j / 2))
		var g := _gewicht(int(pl.g[j]), Vector3.ZERO, 0.72)
		g.reparent(teile.schalen[1], false)
		g.position = q
		teile.steine.append(g)


func _winkel(s: int, mx: float) -> float:
	return deg_to_rad(80.0 - 160.0 * s / maxf(1.0, mx))


## Zustand auf die gebaute Kammer übertragen (Bewegung macht _process)
func _zeigen() -> void:
	regal_n = -1
	if halle == null or not st().has("k"):
		return
	var k: Dictionary = st().k[hi]
	for j in teile.lampen.size():
		var an: bool = hi < dran() or j < int(k.s)
		teile.lampen[j][0].visible = an
		teile.lampen[j][1].visible = not an
	if teile.has("steine"):
		for j in 4:
			teile.steine[j].visible = int(k.h[j]) == 1
	if teile.has("ladung") and not teile.has("fahrt"):
		teile.ladung.visible = bool(k.l)
	if teile.has("fund"):
		teile.fund.visible = str(k.z) != ""


@rpc("authority", "call_local", "reliable")
func fahrt(i: int, h: Array, voll: bool, laedt: bool, passt: bool) -> void:
	if headless or hi != i or not teile.has("wagen"):
		return
	teile["fahrt"] = {"t": 0.0, "p": _pfad(h), "voll": voll, "laedt": laedt, "passt": passt, "da": false}
	main.play_sfx("kette", null, 0.0, 0.8)


## Punkt und Richtung auf dem Gleis, f 0..1
func _auf_gleis(p: Array, f: float) -> Array:
	var lang := 0.0
	for j in p.size() - 1:
		lang += (p[j] as Vector3).distance_to(p[j + 1])
	var rest := f * lang
	for j in p.size() - 1:
		var d: float = (p[j] as Vector3).distance_to(p[j + 1])
		if rest <= d or j == p.size() - 2:
			return [(p[j] as Vector3).lerp(p[j + 1], minf(1.0, rest / d)), (p[j + 1] as Vector3) - p[j]]
		rest -= d
	return [p[0], Vector3.FORWARD]


func _process(delta: float) -> void:
	var lp = main.local_player
	if not main.in_game or lp == null or not is_instance_valid(lp):
		if halle:
			_weg()
		return
	acc += delta
	if acc > 0.25:
		acc = 0.0
		var w := wo(lp.global_position)
		if w >= 0 and w != hi:
			_bauen(w)
		elif w < 0 and halle:
			_weg()
		_regal_pruefen(lp.global_position)
	if halle == null or headless:
		return
	var b := int(plan(int(st().tag))[hi].b)
	main.env_res.ambient_light_color = LICHT[b]
	main.env_res.ambient_light_energy = 1.15 * HELL[b]
	var k: Dictionary = st().k[hi]
	var weich := minf(1.0, delta * 9.0)
	for h in 4:
		teile.hebel[h].rotation.x = lerpf(teile.hebel[h].rotation.x, 0.7 if int(k.h[h]) == 1 else -0.7, weich)
	for r in teile.raeder:
		r[0].basis = Basis(Vector3(1, 0, 0), Time.get_ticks_msec() * 0.001 * float(r[2])) * (r[1] as Basis)
	if teile.has("weichen"):
		var ri := [W2[int(k.h[0])] - W1, ENDEN[int(k.h[1])] - W2[0], ENDEN[2 + int(k.h[2])] - W2[1]]
		for j in 3:
			teile.weichen[j].rotation.y = lerp_angle(teile.weichen[j].rotation.y, atan2(-ri[j].x, -ri[j].z), weich)
	if teile.has("zeiger"):
		var su := _summe(plan(int(st().tag))[hi], k)
		var zi: float = teile.zeiger.rotation.z
		teile.zeiger.rotation.z = lerpf(zi, _winkel(su, teile.zmax), minf(1.0, delta * 4.0))
		var f: float = su / float(teile.zmax)
		teile.schalen[1].position.y = lerpf(teile.schalen[1].position.y, 1.8 - f * 1.1, minf(1.0, delta * 4.0))
		teile.schalen[0].position.y = 3.6 - teile.schalen[1].position.y
	if teile.has("fahrt"):
		_fahren(delta)
	auf = move_toward(auf, 1.0 if hi < dran() else 0.0, delta * 0.45)
	teile.tor.position.y = smoothstep(0.0, 0.7, auf) * -5.45  # versinkt im Boden
	teile.lore.visible = auf > 0.3
	teile.lore.position.z = lerpf(-14.6, -9.4, smoothstep(0.4, 1.0, auf))


func _fahren(delta: float) -> void:
	var f: Dictionary = teile.fahrt
	f.t += delta
	var t: float = f.t
	var hin := smoothstep(0.0, FAHRT, t)
	if t >= FAHRT and not f.da:
		f.da = true
		main.play_sfx("fall" if f.passt else "klack", null, -4.0, 1.4 if f.passt else 0.5)
		if f.laedt:
			teile.ladung.visible = true
			main.chips(teile.wagen.global_position + Vector3(0, 1, 0), Color(0.5, 0.85, 1.0), 24)
		elif not f.passt:
			main.chips(teile.wagen.global_position + Vector3(0, 0.6, 0), Color(0.6, 0.55, 0.5), 8)
	if f.passt and t >= FAHRT:
		teile.platte.position.y = move_toward(teile.platte.position.y, -0.14, delta * 0.4)
		if t > FAHRT + 1.0:
			teile.erase("fahrt")
		return
	if t > FAHRT + 0.6:
		hin = 1.0 - smoothstep(FAHRT + 0.6, FAHRT * 2.0 + 0.6, t)
	var g := _auf_gleis(f.p, hin)
	teile.wagen.position = g[0]
	teile.wagen.rotation.y = lerp_angle(teile.wagen.rotation.y, atan2(g[1].x, g[1].z) + PI, minf(1.0, delta * 8.0))
	if t > FAHRT * 2.0 + 0.6:
		teile.erase("fahrt")
		_zeigen()


# ---------------------------------------------------------------- Regal der Zwergensachen bei Bruni (Etage 2)

func regal_ort() -> Vector3:
	return main.amboss_pos() + Vector3(5.6, 0, 3.4)


func bauen() -> void:
	regal = Node3D.new()
	regal.name = "ZwergenRegal"
	main.add_child(regal)
	regal.global_position = regal_ort()
	regal.rotation.y = PI - 0.64  # Vorderseite (Blender -Y) zu Bruni
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh(GLB, "FundRegal")
	mi.rotation.y = PI
	regal.add_child(mi)
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(4.6, 3.2, 0.8)
	cs.shape = bs
	cs.position.y = 1.6
	b.add_child(cs)
	regal.add_child(b)
	var j := 0
	for id in FUNDE:
		var f := MeshInstance3D.new()
		f.mesh = main.glb_mesh(GLB, "Zfund_" + id)
		f.position = Vector3(-1.7 + (j % 4) * 1.13 + (0.57 if j / 4 == 2 else 0.0), [1.57, 0.57, 2.57][j / 4], -0.05)
		f.rotation.y = PI
		f.set_meta("id", id)
		regal.add_child(f)
		j += 1


func _regal_pruefen(p: Vector3) -> void:
	if headless or regal == null or p.distance_squared_to(regal.global_position) > 1600.0:
		return
	var fund: Array = st().get("fund", [])
	if fund.size() == regal_n:
		return
	regal_n = fund.size()
	for f in regal.get_children():
		if f.has_meta("id"):  # was fehlt, steht als dunkler Umriss da
			f.material_override = null if f.get_meta("id") in fund else fk.mat(Color(0.05, 0.04, 0.05))


# ---------------------------------------------------------------- Fenster im Förderkorb (main._fill_mine)

func kachel(body: Control) -> void:
	var g: Node = main.guistil
	if main.unlocked_zone < AB:
		g.kachel(body, "mine", g.GOLD, "Die Tiefe", "Ab Zone %d" % AB, [], "card_off")
		return
	var neu: bool = int(st().get("tag", -1)) != _tag()
	var d := 0 if neu else dran()
	var nr := int(st().get("tief", 0)) + (1 if d < N else 0)
	var txt := "Kammer %d wartet. Heute sind es noch %d." % [nr, N - d] if d < N else tr("Heute sind alle Kammern offen. Um Mitternacht (echte Uhr) graben die Zwerge tiefer.")
	txt += "\n" + "Zwergensachen gefunden: %d von %d" % [(st().get("fund", []) as Array).size(), FUNDE.size()]
	g.kachel(body, "zwerge", g.GOLD, "Die Tiefe", txt, [["Ganz nach unten", true, func(): req_rein.rpc_id(1)]], "card", -1, true)


# ---------------------------------------------------------------- [E]

func target(_pos: Vector3) -> Array:
	var lp = main.local_player
	if lp == null or lp.global_position.x < main.CAVE_X - 200.0:
		return []
	if halle == null:
		return ["regal"] if fk.schaut(regal_ort() + Vector3(0, 1.5, 0), 4.2, 0.8) else []
	var o := halle.global_position
	if fk.schaut(o + Vector3(0, 1.4, 12.2), 3.6, 0.8):
		return ["hoch"]
	if hi < dran():
		if auf >= 1.0 and fk.schaut(o + Vector3(0, 0.7, -9.4), 3.8, 0.75):
			return ["lore"]
	elif not teile.has("fahrt"):
		for h in 4:
			if fk.schaut(o + Vector3(HEBEL_X[h], 1.0, HEBEL_Z), 3.0, 0.78):
				return ["hebel", h]
	if teile.has("fund") and str(st().k[hi].z) != "" and fk.schaut(o + teile.fund.position + Vector3(0, 0.3, 0), 3.2, 0.75):
		return ["fund"]
	return []


func prompt(t: Array) -> String:
	match str(t[0]):
		"hoch":
			return "[E] Mit dem Korb nach oben"
		"lore":
			return "[E] Einsteigen: tiefer hinunter" if hi < N - 1 else "[E] Mit der Schatz-Lore nach oben"
		"hebel":
			return "[E] Lore losschicken" if int(plan(int(st().tag))[hi].r) == 1 and int(t[1]) == 3 else "[E] Hebel ziehen"
		"fund":
			return "[E] Aufheben"
		"regal":
			return "Zwergensachen: %d von %d. Die anderen liegen in der Tiefe." % [(st().get("fund", []) as Array).size(), FUNDE.size()]
	return ""


func use(t: Array) -> void:
	match str(t[0]):
		"hoch":
			main.mine_go(-1)
		"lore":
			var i := hi
			main.play_sfx("klack", null, 0.0, 0.7)
			if i >= N - 1:
				main.mine_go(-1)
			else:
				main._fade(func(): _hin(i + 1))
		"hebel":
			req_hebel.rpc_id(1, hi, int(t[1]))
		"fund":
			req_fund.rpc_id(1, hi)


# ---------------------------------------------------------------- Prüfen

func innen_check() -> Array:
	return []


## löst die Kammer, die gerade dran ist, mit echten Hebel-Zügen (Selbsttest, Kontrollbilder)
func _loesen() -> void:
	var i := dran()
	var pl: Dictionary = plan(int(st().tag))[i]
	st().k[i].merge({"h": [0, 0, 0, 0], "s": 0}, true)
	match int(pl.r):
		0:
			for h in pl.folge:
				ziehen(i, int(h))
		1:
			for z in [pl.von, pl.nach]:
				var k: Dictionary = st().k[i]
				k["h"] = [int(z) / 2, int(z) % 2, int(z) % 2, 0]
				_angekommen(i, _ende(k.h), int(st().tag))
		2:
			for m in range(1, 16):
				var s := 0
				for j in 4:
					s += int(pl.g[j]) if m & (1 << j) else 0
				if s == int(pl.ziel):
					for j in 4:
						if m & (1 << j) and i == dran():
							ziehen(i, j)
					break


func selbsttest() -> Array:
	var f := []
	var alt: Dictionary = st().duplicate(true)
	for tag in range(20000, 20040):  # jeder Tag muss lösbar sein, alle fünf Bilder, alle drei Rätsel
		main.prog["tiefe"] = {"tag": tag, "dran": 0, "tief": 0, "fund": [], "k": []}
		for i in N:
			st().k.append({"h": [0, 0, 0, 0], "s": 0, "l": false, "z": ""})
		var bilder := {}
		var arten := {}
		for p in plan(tag):
			bilder[p.b] = 1
			arten[p.r] = 1
		if bilder.size() != N or arten.size() != 3:
			f.append("tiefe: Tag %d eintönig" % tag)
		if tag < 20006:
			for i in N:
				_loesen()
			if dran() != N or int(st().tief) != N:
				f.append("tiefe: Tag %d nur %d gelöst" % [tag, dran()])
	main.prog["tiefe"] = {"tag": 0, "dran": 0, "tief": 0, "fund": []}
	_neuer_tag()
	if int(st().tag) != _tag() or str(st().k[0].z) == "":
		f.append("tiefe: neuer Tag")
	else:
		nehmen(1, 0)
		nehmen(1, 0)
		if st().fund.size() != 1:
			f.append("tiefe: Fund")
	for i in N:
		_bauen(i)
		if halle == null or wo(ort(i)) != i:
			f.append("tiefe: Kammer %d" % i)
	_weg()
	if alt.is_empty():
		main.prog.erase("tiefe")
	else:
		main.prog["tiefe"] = alt
	return f


func posen() -> void:
	var sp: Array = main.shot_posen
	var warte := func(t: float) -> void: await get_tree().create_timer(t).timeout
	var hin := func(i: int) -> void:
		main.unlocked_zone = 12
		_neuer_tag()
		_bauen(i)
		main._pose(ort(i) + Vector3(1.6, 0.2, 10.6), ort(i) + Vector3(0, 2.0, -6.0), 0.02)
		await warte.call(2.0)
	for i in N:
		sp.append(["tiefe_%d" % i, hin.bind(i)])
		sp.append(["tiefe_%d_hebel" % i, func():
			main._pose(ort(i) + Vector3(-3.6, 0.2, 9.2), ort(i) + Vector3(-3.0, 1.4, -4.0), -0.06)
			var pl: Dictionary = plan(int(st().tag))[i]
			if int(pl.r) == 1:
				st().k[i]["h"] = [int(pl.von) / 2, int(pl.von) % 2, int(pl.von) % 2, 0]
				ziehen(i, 3)
			elif int(pl.r) == 0:
				ziehen(i, int(pl.folge[0]))
			else:
				ziehen(i, 0)
			await warte.call(1.6)])
		sp.append(["tiefe_%d_offen" % i, func():
			await warte.call(6.0)
			while dran() == i:
				_loesen()
			await warte.call(4.0)
			main._pose(ort(i) + Vector3(2.6, 0.2, -5.2), ort(i) + Vector3(0, 1.4, -12.0), 0.0)
			await warte.call(1.0)])
		sp.append(["tiefe_%d_fund" % i, func():
			if teile.has("fund"):
				var q: Vector3 = ort(i) + teile.fund.position
				main._pose(q * 0.72 + ort(i) * 0.28 + Vector3(0, 0.2, 0), q, -0.2)
			await warte.call(1.0)])
	sp.append(["tiefe_fenster", func():
		main.teleport_to(main.korb_pos(1) + Vector3(0, 0, -2.5))
		main.open_overlay("mine")
		await warte.call(1.0)])
	sp.append(["tiefe_regal", func():
		main.open_overlay("")
		st().fund.append_array(["krone", "teddy", "krug", "stiefel"])
		_zeigen()
		main._pose(regal_ort() + Vector3(-2.3, 0.2, 3.1), regal_ort() + Vector3(0, 1.4, 0), 0.0)
		await warte.call(1.5)])
