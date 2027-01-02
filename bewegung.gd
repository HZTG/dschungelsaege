extends RefCounted
## Update 214: wie sich die Spieler-Figur bewegt (player.gd ruft an): Laufen in alle Richtungen, Stehen, Springen, Landen, Hacken und die
## kleinen Eigenheiten in den Pausen. Knie, Ellbogen, Augen, Mund und Bart bewegt der Stoff (shaders/figur.gdshader), hier stehen nur die Zahlen.
## Reihenfolge in player._update_visuals: vor() -> laufen() -> alles, was der Figur eine Haltung gibt (auch andere Module) -> nach().
## Gibt ein Modul den Armen selbst eine Haltung (Gitarre, Team, Statue ...), bleiben die Ellbogen gerade: seine Haltung passt für gerade Arme.

const HUEFTE := 0.55
const KNIE := 0.4              # so weit unten am Bein sitzt das Knie
const ELLE := -0.27            # Ellbogen im Arm-Raum
const WERKZEUG := -0.45        # Hand im Arm-Raum (figurbau.hand)
const WECHSEL := 0.16          # so lange blendet eine neue Haltung über
## Pausen: jeder macht alles, aber zwei Sachen besonders gern (nach seinem Namen)
const PAUSEN := ["schulter", "gaehnen", "pfeifen", "strecken", "kratzen", "bart", "wippen", "fliege", "schauen"]

var p: Node3D                  # der Spieler
var phase := randf() * 40.0    # jeder blinzelt und atmet für sich
var t := 0.0
var ort := Vector3.INF
var yaw_alt := 0.0
const FEDER := 0.05            # bei langen Bildern schaukeln sich die Federn sonst bis unendlich auf, und die Figur ist weg
var dreht := 0.0
var g := 0.0                   # 0 steht, 1 läuft
var tempo := 0.0
var vy := 0.0
var richt := Vector2(0, 1)     # Laufrichtung aus Sicht der Figur: x rechts, y vorn
var luft := 0.0                # 0 am Boden, 1 in der Luft
var luft_t := 0.0
var oben := false
var ruhig := 0.0
var fall := 0.0
var duck := 0.0                # federt nach der Landung in die Knie
var duck_v := 0.0
var neig := 0.0                # Oberkörper nach vorn, schwingt beim Anhalten nach
var neig_v := 0.0
var bart := Vector2.ZERO       # vor, seitlich
var bart_v := Vector2.ZERO
var knie := Vector2.ZERO       # Beugung links, rechts: Ziel
var elle := Vector2.ZERO
var arm_r_ziel := 0.0
var mund := 0.0
var redet := 0.0               # > 0: Sekunden, die der Mund noch auf und zu geht
var _bein := Vector2.ZERO      # gezeigte Beugung
var _arm := Vector2.ZERO
var _zu := Vector3.ZERO        # was nach() auf den Körper legt und vor() wieder wegnimmt
var _zu_kopf := Vector2.ZERO
var _arme := []                # Arme vor den Modulen
var _gesetzt := {}
var _haltung := ""
var _lage := 0
var _takt := 0
var extra := Vector3.ZERO       # Update 223: was Module in diesem Bild dazutun (stimmung.gd): Körper neigen x und z, Kopf x und y
var extra_kopf := Vector2.ZERO
var augen_zu := false
var _dabei := {}               # Seite -> Sachen, die außer dem Werkzeug am Arm hängen
var _hielt := Vector2.INF
var _alt := []
var _fade := 1.0


func _init(spieler: Node3D) -> void:
	p = spieler


## Vor allem anderen: Schwung vom letzten Bild wieder abziehen, messen, wie schnell es wohin geht
func vor(delta: float, faehrt: bool) -> void:
	t += delta
	if _zu != Vector3.ZERO:
		p.model.rotation -= _zu
	if _zu_kopf != Vector2.ZERO:
		p.head.rotation -= Vector3(_zu_kopf.x, _zu_kopf.y, 0)
	_zu = Vector3.ZERO
	_zu_kopf = Vector2.ZERO
	extra = Vector3.ZERO
	extra_kopf = Vector2.ZERO
	augen_zu = false
	elle = Vector2.ZERO
	knie = Vector2.ZERO
	var v: Vector3 = (p.position - ort) / maxf(delta, 0.0001)
	ort = p.position
	if faehrt or v.length_squared() > 1600.0:
		v = Vector3.ZERO
	v = p.basis.inverse() * v
	vy = lerpf(vy, v.y, minf(1.0, delta * 20.0))
	var flach := Vector2(v.x, v.z)
	tempo = lerpf(tempo, flach.length(), minf(1.0, delta * 14.0))
	if flach.length() > 0.5:
		var r := flach.rotated(p.yaw).normalized()
		richt = richt.lerp(Vector2(r.x, -r.y), minf(1.0, delta * 10.0))
	dreht = lerpf(dreht, clampf(wrapf(p.yaw - yaw_alt, -PI, PI) / maxf(delta, 0.0001), -6.0, 6.0), minf(1.0, delta * 8.0))
	yaw_alt = p.yaw
	g = move_toward(g, 1.0 if flach.length() > 0.5 else 0.0, delta * 6.0)
	_springen(delta, faehrt)


func _springen(delta: float, faehrt: bool) -> void:
	if faehrt or p.riding or p.gliding or p.idle_kind == "sitzen":
		oben = false
		luft_t = 0.0
		fall = 0.0
	elif p.is_local():
		oben = not p.is_on_floor()
	elif not oben:
		oben = absf(vy) > 2.6
		ruhig = 0.0
	else:  # von Mitspielern kommt nur der Ort: gelandet ist, wer fiel und plötzlich nicht mehr sinkt
		ruhig = ruhig + delta if absf(vy) < 0.6 else 0.0
		oben = not (fall > 2.0 and vy > -0.8 or ruhig > 0.2)
	if oben:
		luft_t += delta
		fall = maxf(fall, -vy)
	elif luft_t > 0.0:
		if luft_t > 0.12:  # je tiefer der Fall, desto weiter in die Knie
			duck_v += clampf(fall * 1.9, 4.0, 17.0)
		luft_t = 0.0
		fall = 0.0
	luft = move_toward(luft, 1.0 if luft_t > 0.06 else 0.0, delta * 9.0)
	delta = minf(delta, FEDER)
	duck_v += (-duck * 230.0 - duck_v * 17.0) * delta
	duck = clampf(duck + duck_v * delta, -0.12, 0.85)


## Wie weit reicht ein Bein nach unten (Hüfte 0)? Die Sohle bleibt am Boden, egal wie gebeugt
func _reicht(h: float, x: float, k: float) -> float:
	var f := x - k
	return h * KNIE * cos(x) + h * (1.0 - KNIE) * cos(f) - minf(0.2 * sin(f), -0.12 * sin(f))


## Beine, Arme und Höhe beim Gehen und Rennen. schwer: trägt Holz
func laufen(delta: float, moved: float, ride_y: float, schwer: bool) -> void:
	var v := maxf(tempo, 0.6)
	var schritt := 0.5 + 0.16 * v + 0.05 * v * smoothstep(2.5, 7.0, v)   # Meter je Schritt. Rennen: weniger, dafür längere Schritte, kein Trippeln
	if moved > 0.5 or g > 0.05:
		p.walk_t += delta * v * PI / schritt * (-1.0 if richt.y < -0.35 else 1.0)
	var w: float = p.walk_t
	var s := sin(w)
	var r := smoothstep(2.5, 7.0, v)       # 0 geht, 1 rennt
	var a := asin(clampf(schritt * 0.83, 0.2, 0.64)) * (0.8 if schwer else 1.0)
	var vorn := absf(richt.y) * 0.85 + 0.15
	var hebt := (0.6 + 0.5 * r) * (0.8 if schwer else 1.0)
	var bl := a * s * vorn + 0.12 * r
	var br := -a * s * vorn + 0.12 * r
	var kl := 0.1 + hebt * maxf(0.0, cos(w + 0.45))
	var kr := 0.1 + hebt * maxf(0.0, -cos(w + 0.45))
	var h: float = HUEFTE + float(p.bau.l)
	# stehen: ein Bein trägt, das andere ist locker
	var ruhe := sin(t * 0.45 + phase)
	bl = lerpf(0.05 * maxf(0.0, ruhe), bl, g)
	br = lerpf(0.05 * maxf(0.0, -ruhe), br, g)
	kl = lerpf(0.12 * maxf(0.0, ruhe), kl, g)
	kr = lerpf(0.12 * maxf(0.0, -ruhe), kr, g)
	if duck > 0.0:
		bl += duck * 0.95
		br += duck * 0.8
		kl += duck * 1.75
		kr += duck * 1.6
	var boden := maxf(_reicht(h, bl, kl), _reicht(h, br, kr)) - h
	var hoch := boden
	if g > 0.0:
		hoch = lerpf(boden, maxf(boden, 0.055 * absf(s) - 0.02), r * g)
	if luft > 0.0:  # hoch: ein Knie voran, runter: Beine suchen den Boden
		var auf := clampf(vy / 4.0, -1.0, 1.0) * 0.5 + 0.5
		bl = lerpf(bl, lerpf(0.5, 1.1, auf), luft)
		br = lerpf(br, lerpf(-0.15, -0.35, auf), luft)
		kl = lerpf(kl, lerpf(0.75, 1.35, auf), luft)
		kr = lerpf(kr, lerpf(0.35, 0.8, auf), luft)
		hoch = lerpf(hoch, 0.0, luft)
	var quer := clampf(a * 0.5 * s * richt.x, -0.28, 0.28) * g
	p.leg_l.rotation = Vector3(bl, 0, quer - 0.03)
	p.leg_r.rotation = Vector3(br, 0, 0.03 - quer)
	knie = Vector2(-kl, -kr)
	p.model.position.y = ride_y + p.stufe_y + hoch * float(p.bau.g)
	# Arme gegengleich, beim Rennen angewinkelt. Rechts liegt die Axt, der Arm schwingt weniger
	var atmet := sin(t * 1.9 + phase)
	p.arm_l.rotation.x = lerpf(0.05 + 0.03 * atmet, -s * (0.38 + 0.12 * r) + 0.1 * r, g)
	arm_r_ziel = lerpf(0.08 - 0.03 * atmet, s * (0.22 + 0.1 * r) + 0.1 * r, g)
	elle = Vector2(lerpf(0.22, 0.3 + 0.75 * r - 0.1 * s, g), lerpf(0.3, 0.4 + 0.5 * r + 0.08 * s, g))


## Nach look.gang, das die Arme zur Seite stellt: atmen, in der Luft balancieren
func arme_seite() -> void:
	var weg := 0.025 * sin(t * 1.9 + phase) + 0.35 * maxf(duck, 0.0)
	if luft > 0.0:
		var auf := clampf(vy / 4.0, -1.0, 1.0) * 0.5 + 0.5
		weg += luft * (lerpf(1.0, 0.45, auf) + (1.0 - auf) * 0.16 * sin(t * 17.0))  # runter rudern sie
		p.arm_l.rotation.x = lerpf(p.arm_l.rotation.x, lerpf(0.5, 1.0, auf), luft)
		arm_r_ziel = lerpf(arm_r_ziel, lerpf(0.4, 0.7, auf), luft)
		elle = elle.lerp(Vector2(0.5, 0.6), luft)
	p.arm_l.rotation.z -= weg
	p.arm_r.rotation.z += weg


## Beidhändig hacken: aus = ausgeholt (0..1), rein = im Holz (0..1). Die Kraft kommt aus den Beinen
func hacken(aus: float, rein: float, steht: bool, ride_y: float) -> void:
	p.arm_r.rotation.x = 0.7 + aus * 1.75 + rein * 0.45
	p.arm_l.rotation.x = 0.75 + aus * 1.6 + rein * 0.42
	p.arm_l.rotation.z = 0.42 - aus * 0.15   # die linke Hand kommt zum Stiel
	p.arm_r.rotation.z = -0.12 + aus * 0.2
	elle = Vector2(0.55 + aus * 0.75 - rein * 0.4, 0.45 + aus * 0.95 - rein * 0.35)
	p.model.rotation.y += aus * 0.36 - rein * 0.3
	p.model.rotation.x = aus * 0.13 - rein * 0.2
	if steht:
		var bl := 0.3 + rein * 0.32 - aus * 0.08
		var br := -0.3 - aus * 0.06
		knie = Vector2(-(0.2 + rein * 0.65), -(0.12 + aus * 0.35 + rein * 0.2))
		p.leg_l.rotation.x = bl
		p.leg_r.rotation.x = br
		var h: float = HUEFTE + float(p.bau.l)
		p.model.position.y = ride_y + (maxf(_reicht(h, bl, -knie.x), _reicht(h, br, -knie.y)) - h) * float(p.bau.g)


func jubeln(ride_y: float) -> void:
	var u: float = p.cheer_t
	var auf := absf(sin(u * 8.0))
	p.arm_l.rotation.x = 2.75 + sin(u * 16.0) * 0.25
	p.arm_r.rotation.x = 2.75 - sin(u * 16.0) * 0.25
	elle = Vector2(0.35 + 0.5 * maxf(0.0, sin(u * 16.0)), 0.35 + 0.5 * maxf(0.0, -sin(u * 16.0)))
	p.leg_l.rotation.x = 0.35 * auf
	p.leg_r.rotation.x = -0.2 * auf
	knie = Vector2(-0.9, -0.7) * auf
	p.model.position.y = ride_y + auf * 0.32
	mund = 1.0


# ---------------------------------------------------------------- Pausen

## Die nächste Pause: meistens etwas, das genau dieser Holzfäller gern macht
func pause_neu(sitzt: bool) -> String:
	if sitzt:
		return "sitzen"
	var hang: int = absi(hash(p.player_name))
	var was: String = PAUSEN[hang % PAUSEN.size()] if randf() < 0.3 else (PAUSEN[(hang / 9) % PAUSEN.size()] if randf() < 0.3 else PAUSEN[randi() % PAUSEN.size()])
	return "kratzen" if was == "bart" and p.BAU.L.wert(p.aussehen, "bs") == 6 else was


## w = wie weit die Haltung schon eingenommen ist. Gibt zurück, wohin der Kopf nickt
func pause(was: String, w: float) -> float:
	var u: float = p.idle_t
	match was:
		"schulter":  # die Axt ruht auf der Schulter, er wippt dazu
			_arm_r(1.35, 0.12, 1.75, w)
			return sin(u * 1.3) * 0.05
		"gaehnen":
			_arm_l(1.75 + sin(u * 2.0) * 0.05, 0.35, 1.85, w)
			mund = maxf(mund, w * clampf(sin(u * 1.1) * 1.6, 0.0, 1.0))
			return 0.22 * w
		"pfeifen":
			p.model.rotation.z = sin(u * 3.0) * 0.045 * w
			knie = knie.lerp(Vector2(-0.3 * maxf(0.0, sin(u * 6.0)), 0.0), w)   # tippt mit dem Fuß
			mund = maxf(mund, 0.35 * w)
			return sin(u * 6.0) * 0.07
		"strecken":
			var zieht := 0.5 + 0.5 * sin(u * 1.7)
			_arm_l(2.95, -0.25, 0.5 * (1.0 - zieht), w)
			_arm_r(2.95, 0.25, 0.5 * (1.0 - zieht), w)
			p.model.rotation.z = sin(u * 0.9) * 0.05 * w
			return 0.25 * zieht
		"kratzen":  # am Hinterkopf
			_arm_l(2.25, -0.2, 2.05 + sin(u * 19.0) * 0.14, w)
			p.head.rotation.z = lerpf(p.head.rotation.z, 0.14, 0.1 * w)
			return -0.1
		"bart":  # streicht sich den Bart
			_arm_l(1.0 + sin(u * 2.6) * 0.1, 0.42, 1.75 - sin(u * 2.6) * 0.22, w)
			return -0.08 + sin(u * 2.6) * 0.04
		"wippen":  # auf den Fußballen, die Daumen im Gürtel
			_arm_l(-0.25, -0.45, 1.25, w)
			p.model.position.y += 0.035 * w * maxf(0.0, sin(u * 3.2))
			p.model.rotation.x = -0.05 * sin(u * 3.2) * w
			return 0.05 * sin(u * 3.2)
		"fliege":  # schaut ihr nach und wedelt
			var weg := maxf(0.0, sin(u * 1.4))
			_arm_l(1.9 + sin(u * 15.0) * 0.3 * weg, 0.1 + sin(u * 11.0) * 0.4 * weg, 1.0, w * minf(1.0, weg * 3.0))
			p.head.rotation.y = lerpf(p.head.rotation.y, sin(u * 2.3) * 0.7, 0.2 * w)
			return sin(u * 3.7) * 0.22
		"schauen":  # Hand über den Augen, sucht den Wald ab
			_arm_l(1.95, 0.45, 1.75, w)
			p.head.rotation.y = lerpf(p.head.rotation.y, sin(u * 0.8) * 0.8, 0.12 * w)
			p.model.rotation.x = -0.05 * w
			return 0.05
	return 0.0


func _arm_l(x: float, z: float, e: float, w: float) -> void:
	p.arm_l.rotation.x = lerpf(p.arm_l.rotation.x, x, w)
	p.arm_l.rotation.z = lerpf(p.arm_l.rotation.z, z, w)
	elle.x = lerpf(elle.x, e, w)


func _arm_r(x: float, z: float, e: float, w: float) -> void:
	p.arm_r.rotation.x = lerpf(p.arm_r.rotation.x, x, w)
	p.arm_r.rotation.z = lerpf(p.arm_r.rotation.z, z, w)
	elle.y = lerpf(elle.y, e, w)


# ---------------------------------------------------------------- Zum Schluss

## Bevor andere Module dran sind: was sie danach verändert haben, gehört ihnen
func merken() -> void:
	_arme = [p.arm_l.rotation, p.arm_r.rotation, p.leg_l.rotation, p.leg_r.rotation]


## Weich überblenden, nachschwingen lassen und die Zahlen an den Stoff geben
func nach(delta: float, haltung: String, lage: int, fremd: bool) -> void:
	var jetzt := [p.arm_l.rotation, p.arm_r.rotation, p.leg_l.rotation, p.leg_r.rotation, p.model.position.y]
	if jetzt[0] != _arme[0] or fremd:
		elle.x = 0.0
	if jetzt[1] != _arme[1] or fremd:
		elle.y = 0.0
	if jetzt[2] != _arme[2] or fremd:
		knie.x = 0.0
	if jetzt[3] != _arme[3] or fremd:
		knie.y = 0.0
	if haltung != _haltung or lage != _lage:
		_haltung = haltung
		_lage = lage
		if not _alt.is_empty():
			_fade = 0.0
	if _fade < 1.0:
		_fade = minf(1.0, _fade + delta / WECHSEL)
		var f := smoothstep(0.0, 1.0, _fade)
		var teile := [p.arm_l, p.arm_r, p.leg_l, p.leg_r]
		for i in 4:
			teile[i].rotation = (_alt[i] as Vector3).lerp(jetzt[i], f)
		if absf(_alt[4] - jetzt[4]) < 0.6:
			p.model.position.y = lerpf(_alt[4], jetzt[4], f)
	if _fade >= 1.0 or _alt.is_empty():
		_alt = jetzt
	var k := minf(1.0, delta * 22.0)
	_bein = _bein.lerp(knie, k)
	_arm = _arm.lerp(elle, k)
	_nachschwingen(delta, fremd)
	var kniehoch: float = -KNIE * (HUEFTE + float(p.bau.l))
	_setzen("LegL", Vector4(_bein.x, kniehoch, 0, 0))
	_setzen("LegR", Vector4(_bein.y, kniehoch, 0, 0))
	_setzen("ArmL", Vector4(_arm.x, ELLE, 0, 0))
	_setzen("ArmR", Vector4(_arm.y, ELLE, 0, 0))
	# steht der Ellbogen still, reicht jedes achte Bild (für Sachen, die ein Modul gerade in die Hand gelegt hat)
	_takt = (_takt + 1) % 8
	if _takt == 0 or absf(_arm.x - _hielt.x) > 0.004:
		_hielt.x = _arm.x
		_hand(p.weapon_pivot, p.arm_l, _arm.x, -1.0)
	if _takt == 0 or absf(_arm.y - _hielt.y) > 0.004:
		_hielt.y = _arm.y
		_hand(p.tool_pivot, p.arm_r, _arm.y, 1.0)
	redet = maxf(0.0, redet - delta)
	if redet > 0.0:
		mund = maxf(mund, absf(sin(t * 13.0)) * (0.55 + 0.45 * sin(t * 5.3)))
	_setzen("Head", Vector4(-1.0 if augen_zu or p.schlaeft() or p.idle_kind == "gaehnen" and mund > 0.6 else phase, snappedf(mund, 0.05), bart.x, bart.y))
	mund = move_toward(mund, 0.0, delta * 6.0)


func _nachschwingen(delta: float, fremd: bool) -> void:
	var frei := 0.0 if fremd else 1.0
	delta = minf(delta, FEDER)
	neig_v += ((0.02 + 0.013 * tempo) * g * clampf(richt.y * 1.5, -0.7, 1.0) - neig) * 95.0 * delta - neig_v * 18.0 * delta
	neig += neig_v * delta
	var s := sin(p.walk_t) * g
	var r := smoothstep(2.5, 7.0, tempo)
	_zu.x = -clampf(neig + 0.28 * maxf(duck, 0.0), -0.12, 0.34) * frei
	_zu.z = (clampf(dreht * 0.018 * tempo * 0.15, -0.1, 0.1) + s * 0.012 - richt.x * 0.05 * g + 0.018 * sin(t * 0.45 + phase) * (1.0 - g)) * frei
	_zu += extra * frei
	p.model.rotation += Vector3(_zu.x, s * (0.045 + 0.015 * r) * frei, _zu.z)
	# der Kopf bleibt ruhig und kommt etwas später
	_zu_kopf = Vector2(-clampf(p.model.rotation.x, -0.35, 0.35) * 0.7 - 0.015 * cos(2.0 * p.walk_t) * g * r + 0.015 * sin(t * 1.9 + phase - 0.6), -s * 0.05 + clampf(dreht * 0.04, -0.2, 0.2)) * frei + extra_kopf * frei
	var kopf: Vector3 = p.head.rotation
	p.head.rotation = Vector3(kopf.x + _zu_kopf.x, kopf.y + _zu_kopf.y, lerpf(kopf.z, 0.0, minf(1.0, delta * 5.0)))
	if _takt % 4 == 0:
		var atmet := sin(t * 1.9 + phase)
		p.netz_mi.Torso.scale = Vector3(1.0 + 0.008 * atmet, 1.0, 1.0 + 0.018 * atmet)
	# Bart und lange Haare hängen am Schwung
	var ziel := Vector2(0.01 + (0.03 + 0.05 * absf(cos(p.walk_t))) * r * g + 0.12 * maxf(duck, 0.0) + clampf(-vy * 0.012, 0.0, 0.09) * luft, 0.045 * sin(p.walk_t - 0.7) * g - clampf(dreht * 0.012, -0.05, 0.05))
	bart_v += ((ziel - bart) * 140.0 - bart_v * 9.0) * delta
	bart += bart_v * delta
	bart = Vector2(clampf(bart.x, 0.0, 0.16), clampf(bart.y, -0.09, 0.09))


## Nur, was sich sichtbar geändert hat
func _setzen(teil: String, wert: Vector4) -> void:
	var alt: Vector4 = _gesetzt.get(teil, Vector4.INF)
	if alt.is_finite() and (alt - wert).length_squared() < 0.00002:
		return
	_gesetzt[teil] = wert
	p.netz_mi[teil].set_instance_shader_parameter("haltung", wert)


## Alles, was in der Hand liegt, wandert mit dem Unterarm
func _hand(griff: Node3D, arm: Node3D, beugt: float, seite: float) -> void:
	var u := Transform3D(Basis(Vector3.RIGHT, beugt), Vector3(0, ELLE, 0))
	var o: Vector3 = p.BAU.hand(p.bau, seite)
	griff.position = u * (o - Vector3(0, ELLE, 0))
	griff.rotation.x = -PI / 2 + beugt + (0.85 * p.pose_w if p.idle_kind == "sitzen" else 0.0)   # Update 224: beim Sitzen steckte der Axtkopf im Boden
	if _takt == 0 or not _dabei.has(seite):   # was hängt sonst noch am Arm? Nur ab und zu nachsehen
		_dabei[seite] = arm.get_children().filter(func(n): return n != griff and n is Node3D and n.name != &"ArmL" and n.name != &"ArmR")
	for n in _dabei[seite]:
		if not is_instance_valid(n):
			continue
		var m: Array = n.get_meta("in_hand", [])
		if m.is_empty() or n.transform != m[1]:  # neu, oder sein Modul hat es selbst anders hingelegt
			m = [n.transform, n.transform]
		n.transform = Transform3D(u.basis, u * Vector3(0, -ELLE, 0)) * (m[0] as Transform3D)
		m[1] = n.transform
		n.set_meta("in_hand", m)


## Auch bei sehr langen Bildern (Ruckeln) muss die Figur ganz bleiben
static func selbsttest(spieler: Node3D) -> Array:
	var b = load("res://bewegung.gd").new(spieler)
	b.duck_v = 17.0
	for i in 200:
		b._springen(0.25, false)
	return [] if absf(b.duck_v) < 1.0 else ["bewegung: die Feder schaukelt sich auf (%s)" % b.duck_v]
