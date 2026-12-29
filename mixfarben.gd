extends RefCounted
## "Gemalt" (Update 130): jedes Modell oben hell und warm, unten dunkler, als Farbe je Ecke.
## Genutzt von modell_import.gd (beim Importieren) und main.mix_mesh (Modelle ohne diesen Import).
## Eigene Datei, weil modell_import.gd im fertigen Spiel nicht geladen werden kann.

const OBEN := Color(1.0, 0.97, 0.9)
const UNTEN := Color(0.58, 0.58, 0.64)


static func farben(arr: Array, ab: AABB) -> PackedColorArray:
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var alt = arr[Mesh.ARRAY_COLOR]
	var lo: float = ab.position.y
	var h: float = maxf(ab.size.y, 0.05)
	var cs := PackedColorArray()
	cs.resize(vs.size())
	for i in vs.size():
		var c := UNTEN.lerp(OBEN, smoothstep(0.0, 1.0, (vs[i].y - lo) / h))
		cs[i] = c * alt[i] if alt != null and alt.size() == vs.size() else c
	return cs


## Update 217: Augen und Mund für gesicht.gd. Steht hier, weil modell_import.gd beim allerersten Import nichts laden darf, was selbst Modelle braucht
const AUGEN := ["EyeWhite", "Pupil"]
const MUND := ["Mouth", "Lips"]
static func kasten_um(ps: PackedVector3Array) -> AABB:
	var b := AABB(ps[0], Vector3.ZERO)
	for p in ps:
		b = b.expand(p)
	return b
