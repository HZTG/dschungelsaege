extends Node
## Update 125 Funktions-Check: kleine Funktionen groß ausgebaut, jede als eigener Ort im Camp.
## - museum.gd    Museum: Vitrinen mit gespendeten Fundstücken, seltene Hölzer, Lücken, Besucher, Bonus je Sammlung
## - taverne.gd   Taverne & Dorf: Wirt, Getränke mit langen Boni, Gäste (abends voll), Musik, Dorf-Aufträge
## - garten.gd    Gärtnerei (Beete, Pflanzen wachsen sichtbar) und Baumhaus (Aussicht, Fernrohr, Hängematte)
## - kapistall.gd Kapi-Stall: Kapibara kaufen, füttern, Stall in 4 Stufen ausbauen
## - fotos.gd     Foto-Kamera [P] in Ich-Sicht, Motive, Foto-Wand mit echten Bildern
## - Neue Orte (ort7.gd): badehaus, wetterhaus, papier (Mühle + Kartograf), zeitung, harzkueche, leuchtturm, ruhm,
##   dazu polaroid.gd (Foto-Wand als Polaroid-Leine). Sie öffnen nach und nach mit den Zonen.
## Diese Datei verteilt nur: Ziel/Prompt/Benutzen, Boni, Selbsttest, Posen, Check. Gemeinsame Bau-Helfer stehen hier.

var main: Node
var headless := DisplayServer.get_name() == "headless"
var museum: Node
var taverne: Node
var garten: Node
var kapistall: Node
var fotos: Node
var badehaus: Node
var wetterhaus: Node
var papier: Node
var zeitung: Node
var harzkueche: Node
var leuchtturm: Node
var ruhm: Node
var polaroid: Node
var fenster: Node            # welcher neue Ort gerade sein Fenster zeigt (Overlay "ort7")
var orte_alle := "--orte7" in OS.get_cmdline_user_args()  # Prüfung: alle neuen Orte sofort da
var module: Array = []
var orte: Array = []         # Knoten der neuen Orte (main._blick_besitzer findet darüber: Fadenkreuz auf dem Ort)
var _mats := {}

const BUFF_NAME := {"punsch": "Kokos-Punsch", "limo": "Bananen-Limo", "spezial": "Wirts-Spezial", "baumhaus": "Ausgeschlafen im Baumhaus", "kapisatt": "Kapi ist satt",
	"sauber": "Blitzsauber", "zeitung": "Gut informiert", "griff": "Kleber-Griff", "bonbon": "Harz-Bonbon", "fackel": "Harz-Fackel", "ruhm": "Berühmt"}
const BUFF_ICON := {"punsch": "item_kokos", "limo": "item_banane", "spezial": "pc_taverne", "baumhaus": "wk_haengematte", "kapisatt": "st_kapi",
	"sauber": "st_teich", "zeitung": "item_seite", "griff": "t_krit", "bonbon": "item_banane", "fackel": "pc_laterne", "ruhm": "st_trophaeen"}
const BUFF_DMG := {"punsch": 1.12, "spezial": 1.1, "baumhaus": 1.1, "zeitung": 1.05, "griff": 1.08, "ruhm": 1.08}
const BUFF_TEMPO := {"limo": 1.12, "spezial": 1.1, "sauber": 1.1, "bonbon": 1.1}


func _ready() -> void:
	for d in [["museum", "res://museum.gd", "Museum"], ["taverne", "res://taverne.gd", "Taverne"], ["garten", "res://garten.gd", "Garten"],
			["kapistall", "res://kapistall.gd", "KapiStall"], ["fotos", "res://fotos.gd", "Fotos"],
			["badehaus", "res://badehaus.gd", "Badehaus"], ["wetterhaus", "res://wetterhaus.gd", "Wetterstation"], ["papier", "res://papier.gd", "Papiermuehle"], ["zeitung", "res://zeitung.gd", "Zeitung"],
			["harzkueche", "res://harzkueche.gd", "HarzKueche"], ["leuchtturm", "res://leuchtturm.gd", "Leuchtturm"], ["ruhm", "res://ruhm.gd", "Ruhmeshalle"], ["polaroid", "res://polaroid.gd", "Polaroid"]]:
		var n: Node = load(d[1]).new()
		n.name = d[2]
		n.set("main", main)
		n.set("fk", self)
		add_child(n)
		set(d[0], n)
		module.append(n)


func bauen() -> void:
	for m in module:
		m.bauen()


# ---------------------------------------------------------------- Boni

## Team-Bonus aufs Geld (in main.base_bonus): Museum je vollständige Sammlung
func bonus() -> float:
	return museum.bonus() if museum else 0.0


## Host: Schaden-Faktor aus Taverne und Baumhaus (in dorf.dmg_mult eingehängt)
func dmg_mult(peer: int) -> float:
	var m := 1.0
	for b in BUFF_DMG:
		if main._srv_buff(peer, b):
			m *= float(BUFF_DMG[b])
	return m


## Lokal: Lauf-Tempo (player.gd), Getränke und satter Kapi beim Reiten
func speed_mult(riding: bool) -> float:
	var m := 1.0
	for b in BUFF_TEMPO:
		if main.has_buff(b):
			m *= float(BUFF_TEMPO[b])
	if riding and main.has_buff("kapisatt"):
		m *= kapistall.satt_mult()
	return m * leuchtturm.heim_mult()


func buff_name(b: String) -> String:
	return str(BUFF_NAME.get(b, b))


func buff_icon(b: String) -> String:
	return str(BUFF_ICON.get(b, ""))


## Host: Buff setzen (verlängert nur, kürzt nie)
func buff(s: int, b: String, sek: float) -> void:
	main.buffs[s] = main.buffs.get(s, {})
	var jetzt := Time.get_ticks_msec() / 1000.0
	main.buffs[s][b] = maxf(float(main.buffs[s].get(b, 0.0)), jetzt + sek)
	main._send_inv(s)


## Host: etwas ist passiert (für Dorf-Aufträge): "foto_affe", "spende", "kapi_futter", ...
func ereignis(s: int, art: String) -> void:
	if taverne:
		taverne.ereignis(s, art)


# ---------------------------------------------------------------- Ziel, Prompt, Benutzen

func target(pos: Vector3) -> Array:
	if main.overlay_kind != "" or main.build_mode:
		return []
	for m in module:
		var t: Array = m.target(pos)
		if not t.is_empty():
			return ["fk", m.name] + t
	return []


func prompt(t: Array) -> String:
	var m := get_node_or_null(str(t[1]))
	return m.prompt(t.slice(2)) if m else ""


func use(t: Array) -> void:
	var m := get_node_or_null(str(t[1]))
	if m:
		m.use(t.slice(2))


# ---------------------------------------------------------------- Bau-Helfer

func mat(c: Color) -> Material:
	var key := c.to_html()
	if not _mats.has(key):
		_mats[key] = main._mat(c)
	return _mats[key]


func glas() -> Material:
	if not _mats.has("glas"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.75, 0.92, 1.0, 0.22)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.1
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats["glas"] = m
	return _mats["glas"]


## Kantige Kiste (kein eigener Körper: Kollision über kollision())
func kiste(parent: Node3D, size: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(c)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## Kantiger Zylinder (wenige Ecken = low-poly)
func rolle(parent: Node3D, r: float, h: float, pos: Vector3, c: Color, ecken := 7, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = ecken
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat(c)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func teil(parent: Node3D, glb: String, name: String, pos: Vector3, ry := 0.0, sk := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = main.glb_mesh("res://models/%s.glb" % glb, name)
	mi.position = pos
	mi.rotation.y = ry
	mi.scale = Vector3.ONE * sk
	parent.add_child(mi)
	return mi


## Kollisions-Kisten: [[size, pos], ...]
func kollision(parent: Node3D, boxen: Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	parent.add_child(body)
	for b in boxen:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = b[0]
		cs.shape = bx
		cs.position = b[1]
		body.add_child(cs)
	return body


func schild(parent: Node3D, text: String, pos: Vector3, size: int, col: Color, ry := PI) -> Label3D:
	var l := Label3D.new()
	l.font = main.font_bold
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0045
	l.modulate = col
	l.outline_size = 0
	l.position = pos
	l.rotation.y = ry
	parent.add_child(l)
	return l


## Sprechblase (nur kurz sichtbar, wenn jemand etwas sagt)
func blase(parent: Node3D, h: float) -> Label3D:
	var b := Label3D.new()
	b.font = main.font_bold
	b.font_size = 28
	b.pixel_size = 0.006
	b.outline_size = 16
	b.modulate = Color(0.25, 0.14, 0.05)
	b.outline_modulate = Color(1, 0.97, 0.88)
	b.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	b.width = 480
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.position = Vector3(0, h, 0)
	b.visible = false
	parent.add_child(b)
	return b


## Schaut der eigene Spieler auf diesen Weltpunkt (nah genug, Blick drauf)?
func schaut(ziel: Vector3, reich: float, genau := 0.82) -> bool:
	var lp = main.local_player
	if lp == null or lp.cam == null or main.overlay_kind != "" or main.build_mode:
		return false
	if main._flat(lp.global_position).distance_to(main._flat(ziel)) > reich or absf(lp.global_position.y - ziel.y) > 4.5:
		return false
	var co: Vector3 = lp.cam.global_position
	var fw: Vector3 = -lp.cam.global_transform.basis.z
	return fw.dot((ziel - co).normalized()) > genau


func karte(wp: Vector3, icon: String, text: String) -> void:
	if main.stationen:
		main.stationen.fremd = [wp, main.icon_tex(icon), text]


func nah(n: Node3D, r: float) -> bool:
	var lp = main.local_player
	return lp != null and n != null and main._flat(lp.global_position).distance_to(main._flat(n.global_position)) < r


## Freien Platz im Camp suchen: nichts darf ineinander stecken, auch nicht mit den anderen Orten von hier.
## Der Host sucht einmal (endgueltig) und merkt sich den Platz in prog.fk_platz: alle sehen dasselbe, auch nach dem Laden.
## Bäume auf dem Bauplatz werden gerodet (der Host), der Ewige Hain bleibt frei.
func platz(n: Node3D, p: AABB, ringe: Array, endgueltig := false, mitte := Vector3.INF) -> void:
	var fest: Array = main.prog.get("fk_platz", {}).get(n.name, [])
	if fest.size() == 4:  # Update 113: alte Plätze (3 Werte, vor der Lager-Ordnung) werden neu gesucht
		n.position = Vector3(float(fest[0]), 0, float(fest[1]))
		n.rotation.y = float(fest[2])
		if multiplayer.is_server():
			_roden(n, p)
		return
	var c: Vector3 = main.CENTER if mitte == Vector3.INF else mitte
	var meiden := [[main.HAIN_POS, main.HAIN_HALF * 1.45 + 7.0]]
	var andere := []  # Plätze der anderen Orte von hier (Welt-AABB)
	for m in module:
		var o: Node3D = m.get("node")
		if o and o != n and o.is_inside_tree():
			andere.append(o.global_transform * m.PLATZ)
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	var neu: bool = n in orte  # neue Camp-Orte (ort7) weichen auch Grossem aus, das _treffer überspringt (Steg, Waschbach), und dem Viertel
	if neu:
		for mi in alle:
			if mi.mesh and mi.is_visible_in_tree() and not n.is_ancestor_of(mi):
				var gb: AABB = mi.global_transform * mi.get_aabb()
				if gb.size.y >= 0.15 and gb.size.length() > 8.0 and gb.size.length() < 40.0:
					andere.append(gb)
	var hh: Node3D = main.holzhof.node if main.holzhof else null
	var best := 1e12
	var wahl := c
	var dw := 0.0
	for abst in ringe:
		for w in 24:
			var ang := w * TAU / 24.0
			var q: Vector3 = c + Vector3(cos(ang), 0, sin(ang)) * float(abst)
			q.y = 0
			n.position = q
			var zu: Vector3 = main._flat(main.CENTER) - q  # Vorderseite zur Camp-Mitte
			n.rotation.y = atan2(-zu.x, -zu.z)
			var sc: float = q.distance_to(c) + main.lager_strafe(n)
			for md in meiden:
				if main._flat(q).distance_to(main._flat(md[0])) < float(md[1]):
					sc += 5000.0
			if neu and main.viertel and main.viertel.drin(q, -5.0):
				sc += 5000.0  # dort will man Stationen hinstellen
			sc += baeume_auf(n, p).size() * 8.0  # roden geht, aber lieber wenig
			var wb: AABB = n.global_transform * p
			for ab in andere:
				if (ab as AABB).intersects(wb):
					sc += 3000.0
			if sc >= best:
				continue
			sc += main.stationen._treffer(n, alle, p).size() * 1000.0
			if hh and hh.is_inside_tree() and (hh.global_transform * main.holzhof.PLATZ).intersects(n.global_transform * p):
				sc += 1000.0
			if sc < best:
				best = sc
				wahl = q
				dw = n.rotation.y
	n.position = wahl
	n.rotation.y = dw
	if endgueltig and multiplayer.is_server():
		var fp: Dictionary = main.prog.get("fk_platz", {})
		fp[n.name] = [snappedf(wahl.x, 0.01), snappedf(wahl.z, 0.01), snappedf(dw, 0.0001), 113]
		main.prog["fk_platz"] = fp
		n.rotation.y = fp[n.name][2]
		n.position = Vector3(fp[n.name][0], 0, fp[n.name][1])
		_roden(n, p)
		main.sync_prog.rpc(main.prog)


## Stehende Bäume im Bauplatz (auch in noch gesperrten Zonen, die sieht man ja)
func baeume_auf(n: Node3D, p: AABB) -> PackedInt32Array:
	var out := PackedInt32Array()
	var inv: Transform3D = n.global_transform.affine_inverse()
	var wb: AABB = n.global_transform * p
	var ch: float = main.CHUNK
	for cx in range(floori((wb.position.x - 3.0) / ch), floori((wb.end.x + 3.0) / ch) + 1):
		for cz in range(floori((wb.position.z - 3.0) / ch), floori((wb.end.z + 3.0) / ch) + 1):
			for i in main.chunk_trees.get(Vector2i(cx, cz), PackedInt32Array()):
				if main.t_state[i] != 0 or main.t_zone[i] == 0:
					continue
				var lp: Vector3 = inv * main.tree_pos(i)
				var r: float = main.tree_r(i) + 0.5
				if lp.x > p.position.x - r and lp.x < p.end.x + r and lp.z > p.position.z - r and lp.z < p.end.z + r:
					out.append(i)
	return out


## Keine Büsche und kein Gras in den neuen Orten und direkt davor (main._plant_chunk fragt)
func frei_halten(pos: Vector3) -> bool:
	for o in orte:
		if pos.distance_squared_to(o.position) < 150.0:
			var b: AABB = o.get_meta("platz")
			var l: Vector3 = o.transform.affine_inverse() * pos
			if l.x > b.position.x - 1.2 and l.x < b.end.x + 1.2 and l.z > b.position.z - 3.0 and l.z < b.end.z + 1.2:
				return true
	return false


## Pflanzen um einen neuen Ort wegwerfen, main baut die Blöcke gleich neu (dann ohne den Ort)
func pflanzen_neu(n: Node3D) -> void:
	for x in [-10.0, 0.0, 10.0]:
		for z in [-10.0, 0.0, 10.0]:
			var k := Vector2i(floori((n.position.x + x) / main.CHUNK), floori((n.position.z + z) / main.CHUNK))
			for mmi in main.plant_vis.get(k, []):
				mmi.queue_free()
			main.plant_vis.erase(k)


## Host: Bäume auf dem Bauplatz weg (wie beim Ausbau der Basis)
func _roden(n: Node3D, p: AABB) -> void:
	var ids := baeume_auf(n, p)
	if ids.is_empty():
		return
	for i in ids:
		main.t_state[i] = 2
	main.set_tree_states.rpc(ids, 2)


## Clients: kommt der feste Platz vom Host, dorthin umziehen
func _process(_delta: float) -> void:
	if not main.in_game or multiplayer.is_server():
		return
	var fp: Dictionary = main.prog.get("fk_platz", {})
	for m in module:
		var n: Node3D = m.get("node")
		var f: Array = fp.get(str(m.name), [])
		if n and f.size() == 4 and (absf(n.position.x - float(f[0])) > 0.01 or absf(n.position.z - float(f[1])) > 0.01):
			n.position = Vector3(float(f[0]), 0, float(f[1]))
			n.rotation.y = float(f[2])


func preis(f: float) -> float:
	return f * main.zone_value(main.unlocked_zone) * main.mill_mult()


func heute() -> String:
	return Time.get_date_string_from_system()


func abend() -> bool:
	return main.day_time > 0.68 or main.day_time < 0.22


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var plaetze: Dictionary = main.prog.get("fk_platz", {}).duplicate(true)
	for m in [badehaus, wetterhaus, papier, zeitung, harzkueche, leuchtturm, ruhm]:
		if m.node == null:
			m.errichten(false)
			m.set_meta("probe", true)
	main.prog["fk_platz"] = plaetze
	for m in module:
		f.append_array(m.selbsttest())
	if not orte_alle:  # neue Orte nur für die Prüfung gebaut: wieder weg, sie kommen mit ihrer Zone
		for m in [badehaus, wetterhaus, papier, zeitung, harzkueche, leuchtturm, ruhm]:
			if m.uhr >= 0.0 and m.has_meta("probe"):
				orte.erase(m.node)
				m.node.free()
				m.node = null
				m.figur = {}
				m.remove_meta("probe")
	print("U125 SELBSTTEST %d Module, Fehler: %s" % [module.size(), str(f)])
	return f


## --u125: Kontrollbild-Posen, --orte7: nur die neuen Orte
func posen() -> void:
	for m in module:
		if not orte_alle or m.get("ab") != null or m == polaroid:
			m.posen()


## --u125check: steckt etwas ineinander?
func check() -> void:
	await get_tree().create_timer(18.0).timeout
	var alle: Array = main.find_children("*", "MeshInstance3D", true, false)
	for m in module:
		var n: Node3D = m.get("node")
		if n == null:
			continue
		for z in main.stationen._treffer(n, alle, m.PLATZ):
			print("U125CHECK ", m.name, " ", z.get_path(), " ", z.global_position)
		for m2 in module:
			var n2: Node3D = m2.get("node")
			if m2 != m and n2 and m2.get_index() > m.get_index() and (n.global_transform * m.PLATZ).intersects(n2.global_transform * m2.PLATZ):
				print("U125CHECK ", m.name, " überlappt ", m2.name)
		print("U125CHECK platz ", m.name, " ", n.global_position, " dreh ", snappedf(n.rotation.y, 0.01), " Bäume drin ", baeume_auf(n, m.PLATZ).size(), " Abstand Mitte ", snappedf(main._flat(n.global_position).distance_to(main._flat(main.CENTER)), 0.1))
		for z in m.innen_check():
			print("U125CHECK innen ", m.name, " ", z)
	print("U125CHECK fertig")


## Innen-Check: Teile eines Ortes mit gleicher Außenfläche (Z-Fighting), im Ort-Raum gerechnet.
## Böden am Boden (y = 0) zählen nicht, die sieht man nicht.
func innen(n: Node3D, ausnahmen := []) -> Array:
	var out := []
	var inv: Transform3D = n.global_transform.affine_inverse()
	var teile := []
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree() and mi.mesh is BoxMesh and not mi.name in ausnahmen:
			var t: Transform3D = inv * mi.global_transform
			if t.basis.get_euler().length() < 0.001:  # nur nicht gedrehte Kisten sind genau vergleichbar
				teile.append([mi, t * mi.get_aabb()])
	for i in teile.size():
		var ba: AABB = teile[i][1]
		for j in range(i + 1, teile.size()):
			var bb: AABB = teile[j][1]
			var x: AABB = ba.grow(0.001).intersection(bb.grow(0.001))
			if x.size.x <= 0.0 or x.size.y <= 0.0 or x.size.z <= 0.0:
				continue
			if x.size.x > 0.01 and x.size.y > 0.01 and x.size.z > 0.01:
				out.append("%s steckt in %s (%.3f m³) bei %s" % [teile[i][0].name, teile[j][0].name, x.get_volume(), str(x.get_center())])
				continue
			for ax in 3:
				for seite in [0, 1]:
					var fa: float = ba.position[ax] if seite == 0 else ba.end[ax]
					var fb: float = bb.position[ax] if seite == 0 else bb.end[ax]
					if absf(fa - fb) > 0.002 or (ax == 1 and seite == 0 and absf(fa) < 0.002):
						continue
					var fl: float = x.size[(ax + 1) % 3] * x.size[(ax + 2) % 3]
					if fl > 0.01:
						out.append("%s / %s Achse %d (%.2f m²) bei %s" % [teile[i][0].name, teile[j][0].name, ax, fl, str(x.get_center())])
	return out
