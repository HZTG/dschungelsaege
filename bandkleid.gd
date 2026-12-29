extends "res://spassort.gd"
## Runde 216 Bühnenkleidung: Wer mit der Band spielt, zieht sich um. Vier Sätze im Rock-Stil, dazu die Goldenen Nieten als Belohnung für alle fünf harten
## Lieder. Spieler bekommen Haare, Brille, Jacke und Hose aus dem Kleiderkasten (figurbau.gd, kein Teil mehr zu zeichnen), die Band trägt Kopfschmuck
## (art/bandshow216.py). Ohne eigene Wahl passt der Satz zum Lied. Nach dem Lied hat jeder wieder an, was er vorher anhatte.
## Gemerkt: main.prog.bandkleid {Name: Wahl}, 0 = passend zum Lied, 1 bis 5 = Satz, 6 = ich bleibe, wie ich bin, 7 = Ketten und Nieten, 8 = Lange Mähne.
## Der Host prüft. Was dazukommt (Ketten, Mähne), baut bandnieten.gd.

const BUEHNE := preload("res://bandbuehne.gd")
const SATZ := preload("res://bandsatz.gd")
const NAMEN := ["Rock", "Metal", "Grunge", "Nu Metal", "Goldene Nieten", "Ketten und Nieten", "Lange Mähne"]
const GOLD_W := 5
const FOLGE := [0, 1, 2, 3, 4, 7, 8, 5, 6]   # so blättert man durch. Runde 219: 7 und 8 kamen dazu, 5 und 6 stehen schon in alten Spielständen
const GOLD_AB := 3              # so viele Sterne auf jedem harten Lied
const EIGEN := 6
## Stil vom Lied (bandlieder.gd "stil") -> Satz
const STILE := {"Rock": 0, "Metal": 1, "Alternative Metal": 1, "Grunge": 2, "Nu Metal": 3}
## Was ein Spieler trägt (Schlüssel wie in lookliste.gd). Gesicht, Haut, Körper und Bart bleiben
static var SAETZE := [
	{"hut": -2, "ha": 6, "bl": 3, "br": 0, "ob": 1, "ob_a": 15, "ob_b": 1, "ob_m": 0, "ja": 1, "ja_a": 18, "ja_b": 16, "ho": 0, "ho_a": 9, "ho_b": 9, "ho_m": 0, "hl": 3, "hl_a": 1, "hl_b": 15, "um": 0, "sc": 0, "sc_a": 18, "sc_b": 17, "tr": 1},
	{"hut": -2, "ha": 7, "bf": 3, "bl": 0, "br": 4, "ob": 5, "ob_a": 18, "ob_b": 17, "ob_m": 0, "ja": 1, "ja_a": 17, "ja_b": 1, "ho": 0, "ho_a": 18, "ho_b": 17, "ho_m": 0, "hl": 0, "um": 0, "sc": 0, "sc_a": 18, "sc_b": 1, "tr": 1},
	{"hut": -2, "ha": 2, "bf": 4, "bl": 0, "ob": 0, "ob_a": 5, "ob_b": 13, "ob_m": 2, "ja": 0, "ho": 0, "ho_a": 7, "ho_b": 9, "ho_m": 0, "hl": 0, "um": 0, "sc": 1, "sc_a": 18, "sc_b": 15, "tr": 2},
	{"hut": -1, "mf": 1, "ha": 1, "bl": 2, "ob": 4, "ob_a": 18, "ob_b": 1, "ob_m": 0, "ja": 0, "ho": 3, "ho_a": 17, "ho_b": 18, "ho_m": 0, "hl": 5, "hl_a": 18, "um": 0, "sc": 1, "sc_a": 15, "sc_b": 1, "tr": 2},
	{"hut": -2, "ha": 6, "bf": 2, "bl": 6, "ob": 5, "ob_a": 18, "ob_b": 3, "ob_m": 0, "ja": 4, "ja_a": 3, "ja_b": 18, "ho": 0, "ho_a": 18, "ho_b": 3, "ho_m": 0, "hl": 3, "hl_a": 18, "hl_b": 3, "um": 5, "um_a": 18, "um_b": 3, "sc": 0, "sc_a": 3, "sc_b": 18, "tr": 1},
	{"hut": -2, "ha": 6, "bl": 0, "br": 4, "ob": 5, "ob_a": 18, "ob_b": 17, "ob_m": 0, "ja": 4, "ja_a": 18, "ja_b": 17, "ho": 0, "ho_a": 18, "ho_b": 17, "ho_m": 0, "hl": 0, "um": 0, "sc": 0, "sc_a": 18, "sc_b": 17, "tr": 1, "dazu": ["Ketten"]},
	{"hut": -2, "ha": 6, "bl": 0, "ob": 1, "ob_a": 1, "ob_b": 18, "ob_m": 0, "ja": 1, "ja_a": 9, "ja_b": 18, "ho": 0, "ho_a": 9, "ho_b": 9, "ho_m": 0, "hl": 0, "um": 0, "sc": 0, "sc_a": 18, "sc_b": 17, "tr": 1, "dazu": ["Maehne"]}]
## Wo der Kopfschmuck sitzt: [Mitte, Größe] vom Kopf-Knoten aus, Reihenfolge wie bandsatz.WER
const KOPF := {SATZ.FRITZ: [Vector3(0, 0.25, -0.05), Vector3(0.31, 0.31, 0.31)], SATZ.BONGO: [Vector3(0, 0.23, -0.05), Vector3(0.33, 0.32, 0.33)], SATZ.RONNY: [Vector3(0, 1.655, 0), Vector3(0.36, 0.36, 0.36)],
	SATZ.TIKI: [Vector3(0, 0.88, 0), Vector3(0.21, 0.21, 0.21)], SATZ.QUAKI: [Vector3(0, 1.06, 0), Vector3(0.5, 0.42, 0.29)], SATZ.ROSI: [Vector3(0, 0.4, 0), Vector3(0.12, 0.13, 0.13)],
	SATZ.FINE: [Vector3(0, 0.25, -0.05), Vector3(0.31, 0.31, 0.31)]}

var koepfe := {}                # Musiker -> MeshInstance3D
var stoff: ShaderMaterial
var acc := 0.0
var satz_da := -1


func _wahl(nm: String) -> int:
	return clampi(int(main.prog.get("bandkleid", {}).get(nm, 0)), 0, FOLGE.size() - 1)


## Wahl -> Nummer in SAETZE
static func satz_nr(w: int) -> int:
	return w - 1 if w < EIGEN else w - 2


## Die Goldenen Nieten gibt es, wenn jemand auf allen harten Liedern genug Sterne hat
func hat_gold(nm: String) -> bool:
	return main.juke.SONGS.filter(func(s): return s.get("hart", false)).all(func(s): return fk.bandbuch.sterne(nm, str(s.t)) >= GOLD_AB)


## Satz, der zum laufenden Lied passt. Zu den alten Liedern trägt die Band Rock
func lied_satz() -> int:
	for s in main.juke.SONGS:
		if s.t == main.juke.title:
			return STILE.get(str(s.get("stil", "Rock")), 0)
	return 0


## Aus look.aussehen: was dieser Spieler auf der Bühne trägt. Leer = seine eigenen Sachen
func fuer(p: Node) -> Dictionary:
	if main.juke == null or fk.bandheld == null or not fk.bandheld.wer.has(p.peer_id):
		return {}
	var w := _wahl(p.player_name)
	if w == EIGEN:
		return {}
	return SAETZE[satz_nr(w) if w > 0 else maxi(0, satz_da)]


@rpc("any_peer", "call_local", "reliable")
func req_wahl(i: int) -> void:
	if multiplayer.is_server():
		_waehlen(main._sender(), i)


func _waehlen(s: int, i: int) -> bool:
	var nm: String = main._pname(s)
	if main._player(s) == null or i < 0 or i >= FOLGE.size() or i == GOLD_W and not hat_gold(nm):
		return false
	var d: Dictionary = main.prog.get("bandkleid", {}).duplicate(true)
	d[nm] = i
	if i == 0:
		d.erase(nm)
	main.prog["bandkleid"] = d
	main.sync_prog.rpc(main.prog)
	return true


func _process(delta: float) -> void:
	if headless or main == null or not main.in_game or main.prog.is_empty() or main.dorf == null or fk.bandheld == null or main.juke == null:
		return
	acc -= delta
	if acc > 0.0:
		return
	acc = 0.4
	var an: bool = not fk.bandheld.wer.is_empty() and (fk.bandheld.spiele or main.bandspiel.nah(40.0))
	if an and main.juke.playing and not main.juke.auto:
		satz_da = lied_satz()   # umgezogen wird nur, wenn ein neues Lied kommt
	elif an and satz_da < 0:
		satz_da = 0
	if koepfe.is_empty():
		if not an:
			return
		_bauen()
	for w in koepfe:
		var k: MeshInstance3D = koepfe[w]
		if not is_instance_valid(k):
			continue
		k.visible = an and not (w == SATZ.RONNY and int(main.dorf.ronny_fig.look.get("hut", -1)) >= 0)   # Update 217: er trägt schon einen Hut
		if an and int(k.get_meta("satz", -1)) != satz_da:
			k.set_meta("satz", satz_da)
			k.mesh = main.glb_mesh(BUEHNE.GLB, "Kopf%d" % satz_da)


func _bauen() -> void:
	stoff = BUEHNE.stoff(0)
	var bd: Dictionary = main.band
	var knoten := {SATZ.FRITZ: main.sloth.get_node_or_null("Fz/head"), SATZ.BONGO: bd.get("AffeKopf"), SATZ.RONNY: main.dorf.ronny.get_child(0), SATZ.TIKI: bd.get("tk"), SATZ.QUAKI: bd.get("fr"),
		SATZ.ROSI: bd.get("ro"), SATZ.FINE: main.dorf.fine_fz.get_node_or_null("FineKopf")}
	for w in knoten:
		if knoten[w] == null:
			continue
		var k := MeshInstance3D.new()
		k.name = "Buehnenkopf"
		k.material_override = stoff
		k.position = KOPF[w][0]
		k.scale = KOPF[w][1]
		k.visibility_range_end = 45.0
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		knoten[w].add_child(k)
		koepfe[w] = k


# ---------------------------------------------------------------- Kachel im Fenster der Band (bandheld._fill_platz)

func kachel(o: Control) -> void:
	var g: Node = main.guistil
	var w := _wahl(fk.ich())
	var gold := hat_gold(fk.ich())
	var name_: String = "Passend zum Lied" if w == 0 else ("Meine eigenen Sachen" if w == EIGEN else NAMEN[satz_nr(w)])
	var hin: String = tr("Auf der Bühne trägst du: %s.") % tr(name_)
	if not gold:
		hin += " " + tr("Für die Goldenen Nieten brauchst du auf jedem Lied der Seite „Hart und dröhnend“ drei Sterne.")
	g.kachel(o, "bk_%d" % (w - 1 if w > 0 and w < EIGEN else {7: 1}.get(w, 0)), g.GOLD, "Bühnenkleidung", hin, [["Etwas anderes anziehen", true, func():
		var n: int = FOLGE[(FOLGE.find(w) + 1) % FOLGE.size()]
		if n == GOLD_W and not gold:
			n = EIGEN
		req_wahl.rpc_id(1, n)
		get_tree().create_timer(0.25).timeout.connect(func():
			if main.overlay_kind == "fk_" + str(fk.bandheld.name):
				main._fill_overlay())]], "card_max" if gold else "card")


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var L := preload("res://lookliste.gd")
	for i in SAETZE.size():
		if i < GOLD_W and (main.icon_tex("bk_%d" % i) == null or main.glb_mesh(BUEHNE.GLB, "Kopf%d" % i) == null):
			f.append("bandkleid: Bild oder Kopf %d fehlt" % i)
		for k in SAETZE[i]:
			if not k in ["hut", "dazu"] and (not L.WERTE.has(k) or SAETZE[i][k] < 0 or SAETZE[i][k] > L.WERTE[k][0]):
				f.append("bandkleid: Satz %d, %s passt nicht" % [i, k])
	for s in main.juke.SONGS:
		if s.get("hart", false) and not STILE.has(str(s.get("stil", ""))):
			f.append("bandkleid: %s hat keinen Stil" % s.t)
	var ich: int = main._my_id()
	var merk := [main.prog.get("bandkleid"), fk.bandheld.wer, main.prog.get("bandheld")]
	main.prog.erase("bandkleid")
	main.prog["bandheld"] = {}
	fk.bandheld.wer = {}
	var lp = main.local_player
	if lp and not fuer(lp).is_empty():
		f.append("bandkleid: Bühnenkleidung ohne Bühne")
	if _waehlen(ich, 5) or _waehlen(ich, 9) or not _waehlen(ich, 7) or not _waehlen(ich, 2):
		f.append("bandkleid: Wahl falsch geprüft")
	fk.bandheld.wer = {ich: [0, 0, 0, 0]}
	if lp and fuer(lp) != SAETZE[1]:
		f.append("bandkleid: Metal kommt nicht an")
	for s in main.juke.SONGS:
		if s.get("hart", false):
			main.prog.bandheld[s.t] = [[main._pname(ich), 3, 100, 0]]
	if not _waehlen(ich, 5):
		f.append("bandkleid: Goldene Nieten bleiben zu")
	fk.bandheld.wer = merk[1]
	for e in [["bandkleid", merk[0]], ["bandheld", merk[2]]]:
		if e[1] == null:
			main.prog.erase(e[0])
		else:
			main.prog[e[0]] = e[1]
	return f


func posen() -> void:
	var c := Camera3D.new()
	c.fov = 40.0
	for i in [0, 1, 2, 3, 4, 7, 8]:
		main.shot_posen.append(["bk_satz%d" % i, func():
			var b: Node = fk.bandheld
			if i == 0:
				await b._szene(0, 15200.0)
				for k in 3:
					var p: Node3D = main._spawn_player(220 + k)
					p.player_name = ["Mia", "Ben", "Lena"][k]
					b.wer[220 + k] = [[2, 1, 6][k], k + 1, 1, 0]
				if c.get_parent() == null:
					main.add_child(c)
			main.juke.title = main.juke.SONGS[20].t
			set_process(false)
			satz_da = i if i < 5 else 1
			var wahl_: int = i + 1 if i < 5 else i
			main.prog["bandkleid"] = {"Mia": wahl_, "Ben": wahl_, "Lena": wahl_}
			main.prog["bandkleid"][fk.ich()] = wahl_
			main.prog["bandgesicht"] = {"Mia": [2, 3, 1], "Ben": [7, 0, 1], "Lena": [3, 7, 4]} if i > 5 else {}
			if koepfe.is_empty():
				_bauen()
			for w in koepfe:
				koepfe[w].visible = true
				koepfe[w].mesh = main.glb_mesh(BUEHNE.GLB, "Kopf%d" % satz_da)
			b.ebene.visible = false
			var a: Transform3D = main.dorf.anker_xf()
			for n in 60:
				for k in 3:
					var p: Node3D = main._player(220 + k)
					p.global_position = a * Vector3(1.2, 0.05, (k - 1) * 1.5)
					p.target_pos = p.global_position
					p.model.global_rotation.y = PI / 2.0 + a.basis.get_euler().y
				c.global_position = a * Vector3(-5.2, 1.9, 0.0)
				c.look_at(a * Vector3(3.0, 1.25, 0))
				c.cull_mask = b.cam.cull_mask
				c.environment = b.cam.environment
				c.make_current()
				await get_tree().process_frame])
