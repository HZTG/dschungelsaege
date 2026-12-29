extends "res://spassort.gd"
## Runde 219: Haare schütteln. Ein eigener Knopf an der Notenbahn (G oder H, am Handy eine große Taste). Wer im Takt schüttelt, dem jubelt das Publikum zu,
## und im Hut landet mehr: bis zu 15 von 100 mehr Trinkgeld. Außerhalb vom Takt passiert nichts Schlimmes, es sieht nur albern aus.
## Alle anderen sehen die Köpfe mitfliegen, auch die Band schüttelt mit. Der Host merkt sich nur, wie oft man in diesem Lied im Takt war.

const BK := preload("res://baukasten.gd")
const TASTEN := [KEY_G, KEY_H]
const GENAU := 140.0            # so viele ms neben dem Schlag zählen noch
const ENG := 170                # schneller hintereinander zählt nicht
const VOLL := 24                # so oft im Takt gibt den ganzen Zuschlag
const MEHR := 0.15
const HOECHSTENS := 400         # mehr nimmt der Host für ein Lied nicht an
const RUFE := ["Im Takt!", "Schüttel sie!", "Wild!", "Wie ein nasser Hund!", "Haarig!"]

var key := -1                   # Lied, zu dem gut gehört
var gut := 0                    # so oft war ich im Takt
var reihe := 0
var letzt := 0
var schwung := 0.0              # meine Haare im Bild: 1 = ganz unten
var seite := 1.0
var straehnen: MeshInstance3D
var wer := {}                   # Spieler -> so stark nickt sein Kopf gerade
var zahl := {}                  # Host: Spieler -> [Lied, Anzahl]


# ---------------------------------------------------------------- Rechnen

## Wie viele ms neben dem nächsten Schlag? puls: Schläge seit Liedbeginn
static func daneben(puls: float, schlag_ms: float) -> float:
	return absf(fposmod(puls + 0.5, 1.0) - 0.5) * schlag_ms


## Zuschlag für das Trinkgeld (bandhut.gd), 0 bis MEHR
func mehr(s: int) -> float:
	var z: Array = zahl.get(s, [0, 0])
	return MEHR * minf(1.0, float(z[1]) / VOLL) if z[0] == fk.bandheld.lied_da[1] else 0.0


# ---------------------------------------------------------------- Netz

@rpc("any_peer", "call_local", "reliable")
func req_zahl(n: int) -> void:
	var s: int = main._sender()
	if multiplayer.is_server() and fk.bandheld.wer.has(s):
		zahl[s] = [fk.bandheld.lied_da[1], clampi(n, 0, HOECHSTENS)]


@rpc("any_peer", "call_remote", "unreliable")
func kopf(im_takt: bool) -> void:
	var s := multiplayer.get_remote_sender_id()
	if fk.bandheld.wer.has(s):
		_nicken(s, im_takt)


func _nicken(s: int, im_takt: bool) -> void:
	wer[s] = 1.0
	if im_takt:
		fk.bandpogo.schuettel = 1.0


# ---------------------------------------------------------------- Ich

## Steht der Knopf gerade da? (touch.gd)
func da() -> bool:
	return fk.bandheld.spiele and fk.bandheld.ueb == null and main.juke.playing and not main.juke.auto


## bandheld._input fragt hier zuerst
func eingabe(e: InputEvent) -> bool:
	if e is InputEventKey and (e.physical_keycode if e.physical_keycode != 0 else e.keycode) in TASTEN or e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK]:
		if e.is_pressed() and not e.is_echo():
			schuetteln()
		return true
	return false


func schuetteln() -> void:
	var jetzt := Time.get_ticks_msec()
	if not da() or jetzt - letzt < ENG:
		return
	letzt = jetzt
	var b: Node = fk.bandheld
	var juke = main.juke
	if key != juke.start_ms:
		key = juke.start_ms
		gut = 0
		reihe = 0
	fk.bandduell.weg_damit()
	schwung = 1.0
	seite = -seite
	var puls: float = juke.puls() - (juke.jetzt() - b.meine_zeit()) / maxf(1.0, juke.beat_ms)
	var im_takt: bool = juke.jetzt() >= 0 and daneben(puls, juke.beat_ms) <= GENAU
	kopf.rpc(im_takt)
	_nicken(main._my_id(), im_takt)
	main.play_sfx("wusch", null, -16.0, randf_range(0.8, 1.1))
	if not im_takt:
		reihe = 0
		b.anzeige.wort("Fast! Schüttel genau auf den Schlag.", 1)
		return
	gut += 1
	reihe += 1
	b.anzeige.wort(RUFE[gut % RUFE.size()], 0)
	if reihe % 8 == 0:
		fk.bandshow.sagen(tr("%d Mal im Takt geschüttelt! Das Publikum tobt.") % reihe)
		fk.bandpogo.toben(2.5)
		main.play_sfx("applaus", main.drum_p, -6.0, 1.15)
	else:
		main.play_sfx("klatsch", main.drum_p, -10.0, 1.1)


## Aus bandheld._abrechnen, bevor das Ergebnis zum Host geht
func melden() -> void:
	if key == fk.bandheld.lied_da[1] and gut > 0:
		req_zahl.rpc_id(1, gut)


# ---------------------------------------------------------------- Bild

func _process(delta: float) -> void:
	if main == null or headless or fk.bandheld == null or wer.is_empty() and schwung <= 0.0:
		return
	for s in wer.keys():
		var p = main._player(s)
		wer[s] = maxf(0.0, wer[s] - delta * 3.2)
		if p and p.head and p != main.local_player:
			p.head.rotation.x = -0.85 * sin(wer[s] * PI)
		if wer[s] <= 0.0:
			wer.erase(s)
	var stark := 0.0
	for s in wer:
		stark = maxf(stark, sin(wer[s] * PI))
	for k in fk.bandkleid.koepfe.values():   # die Band schüttelt mit
		if is_instance_valid(k):
			k.rotation.x = -0.3 * stark
	schwung = maxf(0.0, schwung - delta * 3.0)
	var b: Node = fk.bandheld
	if not b.spiele or b.cam == null:
		schwung = 0.0
	if straehnen == null and b.spiele and b.cam:
		_bauen()
	if straehnen == null:
		return
	straehnen.visible = schwung > 0.0
	var q := sin(schwung * PI)
	straehnen.rotation = Vector3(lerpf(1.5, -0.15, q), 0, seite * 0.35 * (1.0 - schwung))
	if not main.cfg.sanft and b.ruhe.an:
		b.cam.h_offset = 0.05 * q * seite
		b.cam.v_offset = -0.12 * q


## Lange Strähnen in meiner Haarfarbe, sie fallen von oben ins Bild. Die Knöpfe unten bleiben immer frei
func _bauen() -> void:
	var m := BK.new(4)
	var farbe := Color("8a4b22")
	var lp = main.local_player
	if lp and lp.model:
		for mi in lp.model.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count() if mi.mesh else 0:
				var st = mi.get_active_material(i)
				if st is BaseMaterial3D and st.resource_name == "Haar":
					farbe = st.albedo_color
	var c := farbe.srgb_to_linear()
	for i in 17:
		var x := (i - 8) * 0.075
		var lang := 0.2 + 0.09 * absf(sin(i * 2.4)) + 0.012 * absi(i - 8)
		m.rohr([Vector3(x, 0.0, 0), Vector3(x * 1.06, -lang * 0.6, 0.01 * sin(i)), Vector3(x * 1.12 + 0.02 * sin(i * 3.0), -lang, 0.03 * cos(i))], [0.034, 0.028, 0.003], 4, BK.hell(c, 0.8 + 0.25 * fmod(i * 0.618, 1.0)))
	straehnen = MeshInstance3D.new()
	straehnen.mesh = m.mesh("Straehnen", fk.bandshow.BUEHNE.stoff(0))
	straehnen.set_meta("im_saal", true)
	straehnen.layers = fk.bandheld.ruhe.saal.BIT
	straehnen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	straehnen.position = Vector3(0, 0.52, -0.82)
	fk.bandheld.cam.add_child(straehnen)


# ---------------------------------------------------------------- Prüfen

func selbsttest() -> Array:
	var f := []
	if daneben(3.0, 500.0) > 0.1 or absf(daneben(3.2, 500.0) - 100.0) > 0.1 or absf(daneben(3.9, 500.0) - 50.0) > 0.1:
		f.append("bandhaare: der Takt wird falsch gemessen")
	var b: Node = fk.bandheld
	var merk := [b.wer, b.lied_da, zahl]
	var ich: int = main._my_id()
	b.wer = {ich: [0, 0, 0, 0]}
	b.lied_da = ["Prüfung", 5]
	zahl = {}
	req_zahl(99999)
	if absf(mehr(ich) - MEHR) > 0.001 or zahl[ich][1] != HOECHSTENS:
		f.append("bandhaare: Zuschlag %s" % mehr(ich))
	b.lied_da = ["Prüfung", 6]
	if mehr(ich) != 0.0:
		f.append("bandhaare: der Zuschlag gilt auch für das nächste Lied")
	b.wer = merk[0]
	b.lied_da = merk[1]
	zahl = merk[2]
	return f


func posen() -> void:
	main.shot_posen.append(["bh_haare", func():
		await fk.bandheld._szene(3, 15200.0)
		await get_tree().create_timer(1.0).timeout
		key = main.juke.start_ms
		gut = 7
		reihe = 7
		fk.bandheld.anzeige.wort("Wie ein nasser Hund!", 0)
		schwung = 0.55
		set_process(false)
		_bauen()
		straehnen.rotation = Vector3(-0.1, 0, 0.12)])
