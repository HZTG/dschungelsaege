extends "res://spassort.gd"
## Update 198: Schildkröte Trude (spaet_trude.gd, Zone 11) trägt der Band auf Tour die schweren Sachen. Ist sie wach und die Band schon auf Tour
## gewesen, stapft sie hinter dem Bandwagen her (bandtour.gd): Trommeln, Kisten und der Vorhang stecken auf ihrem Panzer. Zwei Leute mehr
## können oben mitreiten. Am Rastlager wird abgeladen und sie nickt im Takt. So lange ist ihr Platz in Zone 11 leer.
## Keine eigenen Daten: alles folgt aus bandtour (Phase, Sekunde, Strecke), auf jedem Rechner gleich.

const GLBT := "spaetzonen"
const GR := 0.85
const HINTER := 8.5              # Meter hinter dem Wagen
const SITZE := [Vector3(-0.55, 2.8, 1.1), Vector3(0.55, 2.8, 1.1)]
const GEPAECK := [["GepaeckBox", Vector3(-0.5, 2.75, -0.9), 0.2], ["GepaeckTrommeln", Vector3(0.62, 2.75, -0.85), 0.0], ["GepaeckKoffer", Vector3(-0.75, 2.75, -0.1), 1.3], ["GepaeckVorhang", Vector3(0.0, 3.4, -0.9), 0.15]]

var k: Node3D
var kopf: Node3D
var lider: Node3D
var schwanz: Node3D
var beine: Array = []
var sachen: Array = []
var schritt := 0.0
var alt := Vector3.INF


func offen() -> bool:
	return alle or "trudeband" in main.prog.get("spass169", {}).get("da", [])


func wach() -> bool:
	return int(main.prog.get("spaet", {}).get("trude", 0)) > 0


func bereit() -> bool:
	return wach() and fk.bandtour.offen() and not fk.bandtour.daten().n.is_empty()


## Ist sie gerade mit der Band unterwegs?
func dabei() -> bool:
	return main != null and fk.bandtour != null and fk.bandtour.phase != "" and offen() and wach()


## So viele Meter auf der Strecke, daheim steht sie hinter dem Wagen auf der Südstraße
func meter() -> float:
	var t: Node = fk.bandtour
	match t.phase:
		"laden":
			return lerpf(-24.0, -HINTER, smoothstep(0.0, 0.7, t.seit / t.LADEN_S))
		"hin":
			return t.meter(t.seit / t.dauer) - HINTER
		"zurueck":
			return t.meter(1.0 - t.seit / t.dauer) - HINTER
	return t.lang[-1] - HINTER


func punkt(m: float) -> Vector3:
	var t: Node = fk.bandtour
	if m >= 0.0:
		return t.bei_m(m)
	var h: Vector3 = t.strecke[0]
	var zur: float = signf(main.CENTER.x - h.x)
	if m >= -HINTER:
		return h + Vector3(zur * -m, 0, 0)   # wartet neben dem Wagen
	var k_ := -m - HINTER                  # vorher kommt sie die Straße vom Lagerfeuer her
	return h + Vector3(zur * lerpf(HINTER, 5.0, minf(1.0, k_ / 6.0)), 0, -k_)


func _bauen() -> void:
	k = Node3D.new()
	k.name = "TrudeTour"
	k.scale = Vector3.ONE * GR
	main.add_child(k)
	fk.teil(k, GLBT, "TrudePanzer", Vector3.ZERO)
	kopf = fk.teil(k, GLBT, "TrudeKopf", Vector3(0, 1.15, -2.2))
	lider = fk.teil(kopf, GLBT, "TrudeLider", Vector3.ZERO)
	schwanz = fk.teil(k, GLBT, "TrudeSchwanz", Vector3(0, 1.0, 2.4))
	for x in [-1.15, 1.15]:
		for z in [-1.45, 1.45]:
			beine.append(fk.teil(k, GLBT, "TrudeBein", Vector3(x, 0.95, z)))
	for g in GEPAECK:
		sachen.append(fk.teil(k, "band198", g[0], g[1], g[2]))
	fk.kollision(k, [[Vector3(3.2, 1.7, 4.6), Vector3(0, 0.95, 0)]])


func _process(delta: float) -> void:
	if headless or main == null or fk.bandtour == null:
		return
	if not dabei() or fk.bandtour.strecke.is_empty():
		if k != null:
			main.chips(k.global_position + Vector3(0, 1, 0), Color(0.6, 0.5, 0.35), 24)
			k.queue_free()
			k = null
			beine = []
			sachen = []
			alt = Vector3.INF
		return
	if k == null:
		_bauen()
		main.chips(punkt(meter()) + Vector3(0, 1, 0), Color(0.6, 0.5, 0.35), 24)
	var m := meter()
	var p := punkt(m)
	var v := punkt(m + 1.6) - punkt(m - 1.6)
	if fk.bandtour.phase == "zurueck":
		v = -v
	var ging := 0.0 if alt == Vector3.INF else p.distance_to(alt)
	schritt += ging * 1.7
	alt = p
	var geht := ging > 0.2 * delta
	k.global_position = p + Vector3(0, absf(sin(schritt)) * 0.05 if geht else 0.0, 0)
	if v.length() > 0.1:
		k.rotation.y = lerp_angle(k.rotation.y, atan2(-v.x, -v.z), 1.0 if ging == 0.0 and not geht and schritt == 0.0 else minf(1.0, delta * 3.0))
	if main.local_player == null or main.local_player.global_position.distance_to(p) > 110.0:
		return
	var uhr := Time.get_ticks_msec() / 1000.0
	for i in 4:
		var ph := schritt + (PI if i in [1, 2] else 0.0)
		beine[i].rotation.x = sin(ph) * 0.42 if geht else 0.0
		beine[i].position.y = 0.95 + (maxf(0.0, cos(ph)) * 0.14 if geht else 0.0)
	var puls: float = main.juke.puls()
	var hoert: bool = fk.bandtour.phase == "spielt" and main.juke.playing
	kopf.rotation.x = 0.16 * sin(puls * PI) if hoert else 0.06 * sin(schritt)
	kopf.rotation.y = 0.2 * sin(puls * PI * 0.5) if hoert else 0.12 * sin(schritt * 0.5)
	schwanz.rotation.y = 0.5 * sin(puls * PI if hoert else uhr * 3.0)
	lider.visible = fmod(uhr, 4.3) < 0.16
	for i in sachen.size():
		sachen[i].visible = fk.bandtour.phase != "spielt"
		sachen[i].rotation.z = 0.05 * sin(schritt + i) if geht else 0.0


## Platz oben hinter dem Gepäck (bandtour.faehrt_mich)
func sitz(i: int) -> Vector3:
	return k.global_transform * SITZE[clampi(i, 0, 1)] if k != null else Vector3.INF


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	var t: Node = fk.bandtour
	var war = main.prog.get("spaet")
	var da: Dictionary = main.prog.get("spass169", {}).duplicate(true)
	main.prog["spaet"] = {}
	if dabei() or wach():
		f.append("trudeband schläft nicht")
	main.prog["spaet"] = {"trude": 1.0}
	main.prog["spass169"] = {"da": ["trudeband"], "t": 0.0}
	t.zone = 10
	t.strecke = t.weg_punkte(10)
	t._messen()
	if dabei():
		f.append("trudeband ohne Tour unterwegs")
	var letzter := Vector3.INF
	for ph in ["laden", "hin", "spielt", "packen", "zurueck"]:
		t.phase = ph
		var ende: float = {"laden": t.LADEN_S, "hin": t.dauer, "zurueck": t.dauer}.get(ph, 5.0)
		if not dabei() or t.plaetze_n() != 4:
			f.append("trudeband fehlt bei " + ph)
		for i in 101:
			t.seit = ende * i / 100.0
			var p := punkt(meter())
			if letzter != Vector3.INF and p.distance_to(letzter) > t.lang[-1] / 100.0 * 1.6 + 1.0:
				f.append("trudeband springt bei %s %d: %.1f m" % [ph, i, p.distance_to(letzter)])
				break
			if ph != "laden" and p.distance_to(t.wagen_ort()) < 5.0:
				f.append("trudeband läuft in den Wagen bei %s %d" % [ph, i])
				break
			letzter = p
	t.phase = ""
	t.seit = 0.0
	t.strecke = PackedVector3Array()
	main.prog["spass169"] = da
	if war == null:
		main.prog.erase("spaet")
	else:
		main.prog["spaet"] = war
	return f


func posen() -> void:
	main.shot_posen.append(["trudewartet", func():
		main.day_time = 0.45
		main.unlocked_zone = maxi(main.unlocked_zone, 12)
		main.prog["spaet"] = {"trude": 1}
		fk.bandtour.stand("laden", 5, 0.0, [])
		fk.bandtour.seit = fk.bandtour.LADEN_S * 0.25
		var p := punkt(meter())
		main._pose(p + Vector3(0, 0.3, 11.0), p + Vector3(0, 1.0, 0), -0.1)
		await get_tree().create_timer(3.0).timeout])
	main.shot_posen.append(["trudetor", func():   # sie kommt gerade vom Lagerfeuer her
		main.day_time = 0.45
		main.unlocked_zone = maxi(main.unlocked_zone, 12)
		main.prog["spaet"] = {"trude": 1}
		await get_tree().create_timer(20.0).timeout   # bis der Kapitel-Film vorbei ist
		fk.bandtour.stand("laden", 5, 0.0, [])
		var p := punkt(meter())
		main._pose(p + Vector3(2.5, 0.3, 13.0), p + Vector3(0, 1.0, 0), -0.1)
		await get_tree().create_timer(3.0).timeout
		fk.bandtour.seit = 0.0
		alt = Vector3.INF])
	main.shot_posen.append(["trudetour", func():
		var t: Node = fk.bandtour
		main.day_time = 0.45
		main.unlocked_zone = maxi(main.unlocked_zone, 12)
		main.prog["spaet"] = {"trude": 1}
		t.stand("laden", 5, 0.0, [])
		t.stand("hin", 5, 0.0, [])
		t.seit = t.dauer * 0.5
		main._pose(punkt(meter()), punkt(meter() + 3.0), 0.0)
		await get_tree().create_timer(3.0).timeout
		t.seit = t.dauer * 0.5
		await get_tree().create_timer(0.6).timeout
		var c := Camera3D.new()
		k.add_child(c)
		c.position = Vector3(5.6, 3.4, -7.5)
		c.look_at(k.global_transform * Vector3(0, 1.8, -1.0))
		c.make_current()
		await get_tree().create_timer(0.3).timeout])
