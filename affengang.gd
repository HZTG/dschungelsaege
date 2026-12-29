extends RefCounted
## Update 214: wie der Banditen-Affe läuft (main._animate_monkey ruft an). Schleichen aufrecht, Rennen weit nach vorn gebeugt, der Schwanz schwingt nach.

const SCHWUNG := preload("res://schwung.gd")
const BEIN := 0.36           # von der Hüfte bis zur Sohle
const BODEN := -0.19         # im Modell enden die Füße 19 cm über null: so stehen sie auf dem Boden statt zu schweben


static func affe(m: Dictionary, delta: float, eilig: bool) -> void:
	var pa: Dictionary = m.parts
	var vis: Node3D = m.vis
	if not m.has("schwung"):
		m["schwung"] = SCHWUNG.new()
	var s: SCHWUNG = m.schwung
	var tempo: float = m.tempo
	s.tick(delta, tempo, m.node.rotation.y)
	var weit := clampf(0.45 + tempo * 0.09, 0.0, 1.0) * minf(tempo, 1.0)
	m.hop += delta * maxf(SCHWUNG.takt(tempo, BEIN, maxf(weit, 0.3), 1.6), 3.0)  # Beine so schnell wie der Weg, sonst rutschen die Füße
	var t: float = m.hop
	var geht := minf(tempo, 1.0)
	var sw := sin(t) * weit
	var k := minf(1.0, delta * 12.0)
	vis.rotation.z = lerpf(vis.rotation.z, sin(t) * (0.05 if eilig else 0.11) * geht + s.gier * 0.3, k)
	# rennt in Sprüngen von Fuß zu Fuß; beim Bummeln rollt er über das gerade Bein
	var hoch := BODEN + (absf(sin(t)) * 0.16 * geht if eilig else -0.6 * BEIN * (1.0 - cos(sw)))
	vis.position.y = lerpf(vis.position.y, hoch, minf(1.0, delta * 20.0))
	vis.rotation.x = lerpf(vis.rotation.x, -0.12 * geht - (0.022 * tempo if eilig and not m.hold else 0.0) + s.nick * 0.7, k)
	pa.AffeBeinL.rotation.x = sw
	pa.AffeBeinR.rotation.x = -sw
	if m.hold:  # Beute mit beiden Armen über dem Kopf, sie wackelt bei jedem Schritt
		var w := sin(2.0 * t - 0.6) * 0.09 * geht
		pa.AffeArmL.rotation = Vector3(-2.9 + w, 0, -0.25)
		pa.AffeArmR.rotation = Vector3(-2.9 + w, 0, 0.25)
	else:
		var aw := sin(t - 0.35) * weit * 1.1   # die langen Arme schlenkern etwas später
		var ab := 0.15 + 0.3 * absf(s.nick) + (0.12 if eilig else 0.0)
		pa.AffeArmL.rotation = pa.AffeArmL.rotation.lerp(Vector3(-aw, 0, -ab), minf(1.0, delta * 18.0))
		pa.AffeArmR.rotation = pa.AffeArmR.rotation.lerp(Vector3(aw, 0, ab), minf(1.0, delta * 18.0))
	pa.AffeSchwanz.rotation = pa.AffeSchwanz.rotation.lerp(Vector3(-s.nick * 1.4 + sin(2.0 * t - 1.2) * 0.1, sin(t - 1.0) * 0.45 - s.gier * 1.2, 0), minf(1.0, delta * 9.0))
	# der Kopf hält den Blick ruhig; beim Bummeln schaut er herum
	pa.AffeKopf.rotation = pa.AffeKopf.rotation.lerp(Vector3(sin(t * 2.0 - 0.7) * 0.08 - vis.rotation.x * 0.7, (0.0 if eilig else sin(t * 0.17) * 0.5) + s.gier * 0.7, -vis.rotation.z * 0.8), k)
