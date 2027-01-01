extends RefCounted
## Runde 215: ein ruhiger Weg für sehr große Tiere (grosstier.gd). Folgt einem Waldweg und weicht seitlich aus, wo Bäume oder Gebautes eng stehen.
## Der Host sucht (über viele Bilder verteilt, damit nichts ruckelt) und schickt die Punkte an alle.

const SCHRITT := 2.5
const QUER := 1.5
const BILD_US := 2000

var main: Node
var fk: Node
var sofort := false


## Kleinster Abstand zu allem, was dort steht (auch gefällte Bäume, sie wachsen nach), höchstens weit
func luft(p: Vector3, weit: float) -> float:
	var ab := weit
	var c := Vector2i(floori(p.x / main.CHUNK), floori(p.z / main.CHUNK))
	var n := ceili((weit + 1.0) / main.CHUNK)
	var q := Vector2(p.x, p.z)
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			for i in main.chunk_trees.get(c + Vector2i(dx, dz), PackedInt32Array()):
				ab = minf(ab, main.t_pos[i].distance_to(q) - main.tree_r(i))
	return ab


## Längste Strecke entlang Weg k zwischen den Radien r0 und r1, auf der überall mindestens frei Meter Platz sind
func strecke(k: int, r0: float, r1: float, frei: float, quer: int, meiden_: Array) -> PackedVector3Array:
	var orte := []
	var von := []
	var alt := []
	var ziel := Vector2i(-1, 0)
	var best := 0
	var t0 := Time.get_ticks_usec()
	var n := int((r1 - r0) / SCHRITT) + 1
	for i in n:
		var r := r0 + i * SCHRITT
		var a: float = main.trail_angle(k, r)
		var m: Vector3 = main.CENTER + Vector3(cos(a), 0, sin(a)) * r
		var s := Vector3(-sin(a), 0, cos(a))
		var nah: Array = meiden_.filter(func(b): return Vector2(m.x - b[0].x, m.z - b[0].z).length() < float(b[1]) + frei + quer * QUER)
		var w := []
		var v := []
		var o := []
		for j in range(-quer, quer + 1):
			if not sofort and Time.get_ticks_usec() - t0 > BILD_US:  # der Host rechnet das nebenbei, nie viel in einem Bild
				await main.get_tree().process_frame
				t0 = Time.get_ticks_usec()
			var p := m + s * j * QUER
			var lang := 1
			var her := j
			for d in [0, -1, 1]:
				if i > 0 and absi(j + d) <= quer and alt[j + d + quer] + 1 > lang:
					lang = alt[j + d + quer] + 1
					her = j + d
			if nah.any(func(b): return Vector2(p.x - b[0].x, p.z - b[0].z).length() < float(b[1]) + frei) or luft(p, frei) < frei or main._dist_c(p) < r0 or main._dist_c(p) > r1 - frei:   # nie durch die Hecke am Rand
				lang = 0
			if lang > best:
				best = lang
				ziel = Vector2i(i, j)
			w.append(lang)
			v.append(her)
			o.append(p)
		alt = w
		von.append(v)
		orte.append(o)
	var pts := PackedVector3Array()
	for b in best:
		pts.append(orte[ziel.x - b][ziel.y + quer])
		ziel.y = von[ziel.x - b][ziel.y + quer]
	pts.reverse()
	return glatt(pts)


func glatt(p: PackedVector3Array) -> PackedVector3Array:
	for mal in 2:
		var q := p.duplicate()
		for i in range(1, p.size() - 1):
			q[i] = (p[i - 1] + p[i] * 2.0 + p[i + 1]) / 4.0
		p = q
	return p


## Alles Gebaute und Entdeckte, das diese Zone kennt
func meiden(z: int) -> Array:
	var out := []
	for b in main.draussen.spaet._meiden(z):
		if b[0] != Vector3.INF:
			out.append([b[0], minf(float(b[1]), 9.0)])
	for w in main.draussen.ww.posts:
		out.append([w.pos, 0.8])
	var tb: Array = main.draussen.wald.tor.kreise() + main.draussen.bahn.kreise()
	var ist_tor := {}   # Nachschlagen statt jeden mit jedem vergleichen
	for k in tb:
		ist_tor[k] = true
	for k in main.draussen.spaet.kreise().filter(func(k): return not ist_tor.has(k)) + tb.map(func(k): return [k[0], k[1] - main._base_r(z) * main.SIZE_R[2]]):   # Tore, Riesen, Bäche, Hütten, Gleise: dort wächst auch kein Baum
		var q: float = main._dist_c(k[0])
		if q > main.ZR[z - 1] - 25.0 and q < main.ZR[z] + 25.0:
			out.append(k)
	for m in fk.module:
		if m.get("wild") and m.node and main.prog.get("fk_platz", {}).has(str(m.node.name)):
			var f: Array = main.prog.fk_platz[str(m.node.name)]
			out.append([Vector3(f[0], 0, f[1]), float(m.get("radius"))])
	return out
