extends Node
## w_11: Gucklöcher. Ab und zu öffnet sich an einem Weg das Blätterdach, genau in Richtung Mega-Baum.
## Der Host nimmt dafür nach dem Start ein paar Bäume weg. Gespeichert wird nichts,
## die Stellen sind in jeder Welt dieselben.

const HALB := 4.0          # so breit ist die Gasse zu jeder Seite vorn, hinten wird sie weiter
const VOR := 5.0           # auch ein Stück hinter dem Weg ist frei

const WEIT := 130.0        # weiter hinten sind die Bäume im Bild klein genug
const KRONE := 0.55        # so viel von seiner Höhe darf der Wald verdecken: Gesicht und Krone bleiben frei

var main: Node
var w: Node            # waldzonen.gd
var offen: Array = []      # [Zone, Weg], was noch zu tun ist
var geplant := false
var ids: Array = []        # Bäume, die weg sollen


## Alle Stellen als [Zone, Weg]: jede Zone bekommt zwei bis drei, die erste keine (dort ist noch alles neu)
func stellen() -> Array:
	var l := []
	for z in range(2, main.MAX_ZONE):
		for k in main.TRAILS:
			if (k + z) % 3 == 0:
				l.append([z, k])
	return l


func ort(z: int, k: int) -> Vector3:
	var soll: float = lerpf(main.ZR[z - 1], main.ZR[z], 0.35 + 0.1 * (k % 4))
	var r := soll * 0.6
	var p := Vector3.ZERO
	while r < soll * 1.5:
		var a: float = main.trail_angle(k, r)
		p = main.CENTER + Vector3(cos(a), 0, sin(a)) * r
		if main._dist_c(p) >= soll:
			break
		r += 2.0
	return p


## Wie main._trees_near, aber auch in Zonen, die noch zu sind: die Gucklöcher sollen da sein, wenn ihr hinkommt
func _baeume(p: Vector3, r: float) -> Array:
	var l := []
	for x in range(floori((p.x - r) / main.CHUNK), floori((p.x + r) / main.CHUNK) + 1):
		for z in range(floori((p.z - r) / main.CHUNK), floori((p.z + r) / main.CHUNK) + 1):
			l.append_array(main.chunk_trees.get(Vector2i(x, z), PackedInt32Array()))
	return l


## Die Bäume, die hier den Blick verstellen
func im_weg(p: Vector3) -> PackedInt32Array:
	var zu: Vector3 = main._flat(main.mega_pos() - p).normalized()
	var hoch: float = w.fern_hoehe(main._flat(main.mega_pos() - p).length()) * KRONE
	var im := PackedInt32Array()
	for j in _baeume(p + zu * WEIT * 0.5, WEIT * 0.5 + VOR):
		if main.t_state[j] != 0 or j in w.riesen.baum.values():
			continue
		var ab: Vector3 = main._flat(main.tree_pos(j) - p)
		var vorn := ab.dot(zu)
		if vorn > -VOR and vorn < WEIT and main.tree_h(j) > maxf(vorn, 1.0) * hoch and absf(ab.cross(zu).y) < HALB + vorn * 0.09 + main.tree_r(j):
			im.append(j)
	return im


func _process(_delta: float) -> void:
	if not main.in_game:
		geplant = false
		return
	if not multiplayer.is_server() or not w.riesen.gesucht:  # erst wenn die Riesen stehen
		return
	if not geplant:
		geplant = true
		offen = stellen()
		ids = []
	if offen.is_empty():
		return
	var s: Array = offen.pop_back()  # eine Stelle je Bild suchen, dann alle Bäume auf einmal wegnehmen
	ids.append_array(im_weg(ort(s[0], s[1])))
	if offen.is_empty() and not ids.is_empty():
		main.set_tree_states.rpc(PackedInt32Array(ids), 2)


func selbsttest() -> Array:
	var f := []
	var s := stellen()
	var weg := 0
	for e in s:
		var p := ort(e[0], e[1])
		if main.zone_at(p) != e[0]:
			f.append("luecken: Stelle %s liegt in Zone %d" % [e, main.zone_at(p)])
		weg += im_weg(p).size()
	if geplant and offen.is_empty() and weg > 30:  # ein paar dürfen durch andere Prüfungen nachgewachsen sein
		f.append("luecken: noch %d Bäume vor dem Mega-Baum" % weg)
	print("LUECKEN %d Stellen, noch %d Bäume im Weg, %d Bäume insgesamt" % [s.size(), weg, main.t_pos.size()])
	return f
