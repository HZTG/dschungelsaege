extends "res://spaet_ereignis.gd"
## Update 165, Zone 24: die Kristall-Orgel. Immer das leuchtende Rohr anschlagen, dann wachsen neue Rohre nach. Am Ende spielt sie
## selbst, Lichtstrahlen gehen hoch und überall schießen Kristalle aus dem Boden (Werkzeug: Echo-Axt).

const HOEHEN := [3.2, 4.4, 5.6, 6.8, 5.9, 4.7, 3.5]
const FOLGE := [[2, 3, 4, 3, 2], [1, 3, 5, 4, 2, 3], [0, 6, 1, 5, 2, 4, 3, 3]]
const TOENE := [1.0, 1.125, 1.25, 1.5, 1.667, 1.875, 2.0]
const LIED := [0, 2, 4, 6, 4, 5, 3, 1, 2, 4, 6, 3]
var rohre: Array = []
var waechst: Array = []
var strahlen: Array = []
var buesche: Array = []
var schein: OmniLight3D


func kapitel() -> Array:
	return [[5, "Das leuchtende Rohr anschlagen", "Im Kristall-Hain summt etwas. Schlagt das leuchtende Rohr an!", "Die Orgel erinnert sich. Zwei neue Rohre wachsen!"],
		[6, "Das leuchtende Rohr anschlagen", "Die Orgel summt lauter. Spielt ihr die nächsten Töne vor!", "Alle sieben Rohre stehen wieder!"],
		[8, "Das leuchtende Rohr anschlagen", "Die Orgel wartet auf ihr großes Lied. Spielt es zusammen!", "Die Kristall-Orgel singt im ganzen Wald!"]]


func werkzeug() -> Array:
	return ["Echo-Axt", "Triffst du genau im Takt, schlägt eine gläserne Axt gleich noch einmal zu."]


func warten() -> String:
	return "Die Orgel lauscht. Fällt noch %d Bäume in dieser Zone, sie mag den Klang."


func _dran() -> int:
	return FOLGE[mini(kap(), 2)][mini(n_tun, FOLGE[mini(kap(), 2)].size() - 1)]


func punkt() -> Vector3:
	return Vector3(-2.7 + _dran() * 0.9, 2.2, 1.6)


func _da(i: int) -> bool:
	return absi(i - 3) <= kap() + 1


func bauen() -> void:
	rohre = []
	waechst = []
	strahlen = []
	buesche = []
	lteil("OrgelFuss")
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.8, 0.95, 1.0, 0.28)
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 0.3
	cm.height = 60.0
	cm.radial_segments = 8
	cm.material = gm
	for i in 7:
		var r := gelenk("OrgelRohr", Vector3(-2.7 + i * 0.9, 1.5, 1.6))
		rohre.append(r)
		waechst.append(1.0 if _da(i) else 0.0)
		var s := MeshInstance3D.new()
		s.mesh = cm
		s.position = Vector3(-2.7 + i * 0.9, 30.0 + HOEHEN[i], 1.6)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(s)
		strahlen.append(s)
	for i in 10:
		var b := gelenk("KristallBusch", P(i * 36.0 + 12.0, 6.9 if i % 2 else 7.7), i * 1.3)
		b.set_meta("i", i)
		buesche.append(b)
	schein = licht(Vector3(0, 3, 0), Color(0.75, 0.95, 1.0), 8.0, 1.5, true)
	for i in 3:
		rohr(6.3 - 1.2 * i, 0.22, Vector3(0, 0.22 * i, 0))
	kiste(Vector3(7.6, 5.0, 1.4), Vector3(0, 2.5, 1.5))


func zeigen() -> void:
	pass


func nah(delta: float) -> void:
	tut_t = maxf(0.0, tut_t - delta)
	gross = maxf(0.0, gross - delta)
	var spielt := gross > 0.0
	var ton_i: int = LIED[int(gross * 2.0) % LIED.size()] if spielt else (_dran() if bereit() else -1)
	for i in 7:
		waechst[i] = move_toward(waechst[i], 1.0 if _da(i) else 0.0, delta * 0.5)
		var h: float = HOEHEN[i] * maxf(0.02, smoothstep(0.0, 1.0, waechst[i]))
		var puls := (0.1 * absf(sin(uhr * 5.0)) if i == ton_i else 0.0)
		rohre[i].scale = Vector3(1.0 + puls, h * (1.0 + puls * 0.3), 1.0 + puls)
		rohre[i].visible = waechst[i] > 0.02
		strahlen[i].visible = (spielt and i == ton_i) or (not spielt and i == ton_i)
		strahlen[i].scale = Vector3.ONE * (0.8 if not spielt else 1.6)
	schein.position = rohre[maxi(ton_i, 0)].position + Vector3(0, 2.0, -0.8) if ton_i >= 0 else Vector3(0, 3, 0)
	schein.light_energy = 2.6 if ton_i >= 0 else 1.0
	if spielt and fmod(gross, 0.5) < delta:
		ton("z_kling", rohre[ton_i].global_position, 6.0, TOENE[ton_i])
		main.chips(rohre[ton_i].global_position + Vector3(0, HOEHEN[ton_i], 0), Color(0.75, 0.95, 1.0), 10)
	for b in buesche:
		b.scale = Vector3.ONE * move_toward(b.scale.x, 1.0 if kap() >= 3 else 0.01, delta * (0.5 + 0.12 * int(b.get_meta("i"))))
		b.visible = b.scale.x > 0.02


func griff_fx(n: int, k: int) -> void:
	var i: int = FOLGE[k][clampi(n - 1, 0, FOLGE[k].size() - 1)]
	ton("z_kling", rohre[i].global_position + Vector3(0, 2, 0), 6.0, TOENE[i])
	main.chips(rohre[i].global_position + Vector3(0, 2.0, -0.6), Color(0.75, 0.95, 1.0), 22)


func kapitel_fx(k: int) -> void:
	ton("sz_stern", mitte(), 4.0, 0.9)
	main._shake_near(mitte(), 0.4, 30.0)
	if k == 3:
		gross = 14.0


func bilder() -> Array:
	return [["", 0.45, P(14, 11.5, 0.3), Vector3(0, 3.0, 0), 0.08, _stell.bind(0)], ["_spielt", 0.0, P(-14, 13.5, 0.3), Vector3(0, 3.6, 0), 0.12, _stell.bind(3)]]


func _stell(k: int) -> void:
	setze_er(k, 0)
	gross = 14.0 if k == 3 else 0.0
	for i in 7:
		waechst[i] = 1.0 if _da(i) else 0.0
	for b in buesche:
		b.scale = Vector3.ONE if k == 3 else Vector3.ONE * 0.01
