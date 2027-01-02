extends "res://ort7.gd"
## Wetterstation (ab Zone 3): ein Wetterhäuschen wie bei Oma. Der Mann mit dem Schirm kommt raus, wenn Regen kommt,
## die Frau mit dem Hut, wenn es trocken bleibt. Windbecher und Fahne drehen mit den echten Böen (welt3), der Regenmesser füllt sich.
## Die Tafel zeigt das ECHTE kommende Wetter: Regen aus klima.regen_bei, dazu das nächste Ereignis (Gewitter, Goldregen ...).
## Dafür zieht der Host das nächste Ereignis schon vorher (ziehen, aus main._event_tick). Kurz vorher läutet die Glocke.
## Daten: main.prog.wetterstation {k: Ereignis, um: Unixzeit}

const TAGE_MAX := 6.0
const SCHRITT := 0.01
const GLOCKE := 45.0
const GROSS := ["finsternis", "ausbruch"]
var fest := false             # Host: die Ereignis-Uhr hat ja gesagt
const TIPP := {"rausch": "Vorher Holz sammeln, dann alles auf einmal verkaufen!", "goldregen": "Rucksack leeren, damit das Goldholz reinpasst.", "gewitter": "Blitze fällen Bäume. Stell dich an dichten Wald.",
	"meteor": "Danach wächst am Einschlag ein Goldbaum.", "erdbeben": "Danach fallen Bäume mit halb so vielen Schlägen.", "ausbruch": "Lauf zum Vulkan und sammle Obsidian.",
	"nebel": "Heb dein Holz auf: der Händler zahlt 30 % mehr.", "finsternis": "Im Wald gehen seltene Blumen auf. Pflück sie, solange es dunkel ist.", "affenparty": "Alle verdienen 20 % mehr.", "regen": "Überall wachsen Pilze zum Sammeln."}
const FELDER := ["JETZT", "BALD", "MORGEN", "EREIGNIS"]

var dreh: Node3D
var becher: Node3D
var fahne: Node3D
var zeiger: Node3D
var stand_r: Node3D
var tafeln: Array = []       # je Feld das MeshInstance3D
var texte: Array = []
var wind := 0.0
var regenmesser := 0.05
var tick := 0.0
var gelaeutet := ""


func _init() -> void:
	ab = 3
	titel = "Wetterstation"
	neu_text = "Die Tafel zeigt das echte Wetter und das nächste Ereignis."
	icon = "t_offline"
	PLATZ = AABB(Vector3(-2.2, 0.1, -1.9), Vector3(6.9, 4.9, 3.0))


func _ort() -> void:
	var haus := teil("WindFahne")
	haus.mesh = main.glb_mesh("res://models/abenteuer.glb", "Wetterstation")  # Update 149: art/abenteuer.py
	haus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	haus.visibility_range_end = 0.0
	dreh = teil("WetterDreh", Vector3(0, 0.56, -0.42))
	dreh.scale = Vector3.ONE * 0.92
	becher = teil("WindBecher", Vector3(-2.15, 4.02, 0.4))
	fahne = teil("WindFahne", Vector3(-1.75, 4.62, 0.4))
	zeiger = teil("WetterZeiger", Vector3(0, 1.98, -0.72))
	stand_r = teil("RegenStand", Vector3(-1.75, 0.86, -0.6))
	schild("WETTERSTATION", Vector3(2.9, 2.56, -0.415), 34, Color(1, 0.93, 0.78))
	for i in 4:
		var x := 1.9 + (3 - i) * 0.667  # von vorn gesehen links = +x
		tafeln.append(teil("TafelSonne", Vector3(x, 1.62, -0.2)))
		schild(FELDER[i], Vector3(x, 2.08, -0.16), 25)
		var l := schild("", Vector3(x, 1.06, -0.16), 21)
		l.width = 145
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texte.append(l)
	fk.kollision(node, [[Vector3(1.9, 2.4, 1.5), Vector3(0, 1.2, 0)], [Vector3(0.3, 4.6, 0.3), Vector3(-1.75, 2.3, 0.4)], [Vector3(0.3, 1.5, 0.3), Vector3(-1.75, 0.75, -0.6)], [Vector3(3.1, 2.5, 0.3), Vector3(2.9, 1.25, -0.05)]])


# ---------------------------------------------------------------- Vorhersage

func _klima() -> Node:
	return main.draussen.klima


## Regen in "tage_weiter" Spieltagen (0 = jetzt)
func regen_in(tage_weiter: float) -> bool:
	var a: float = float(main.day_time) + tage_weiter
	return _klima().regen_bei(_klima().tage() + int(floor(a)), fposmod(a, 1.0))


## Spieltage, bis sich das Wetter ändert (Regen fängt an oder hört auf), -1 = lange nicht
func wechsel_in() -> float:
	var j := regen_in(0.0)
	var x := SCHRITT
	var ende: float = 1.0 - float(main.day_time) if wette() else TAGE_MAX
	while x < ende:
		if regen_in(x) != j:
			return x
		x += SCHRITT
	return -1.0


## Läuft die Wetter-Wette, steht nur das Wetter von heute fest. Für morgen gibt es hier die Regen-Chance, tippen darf jeder selbst.
func wette() -> bool:
	return fk.wetterwette.heute() != ""


func minuten(tage_: float) -> int:
	return maxi(1, int(round(tage_ * main.DAY_SECONDS / 60.0)))


## Anteil Regen am nächsten Spieltag (0..1)
func morgen_regen() -> float:
	if wette():
		return fk.wetterwette.gewichte(_klima().tage() + 1)[1] / 100.0
	var n := 0
	for i in 20:
		if _klima().regen_bei(_klima().tage() + 1, i / 20.0):
			n += 1
	return n / 20.0


## Host, aus main._event_tick: das vorhergesagte Ereignis kommt dran, das nächste wird gezogen. "" = noch nicht (event_acc sagt, wann wieder).
## Erst wenn die Ereignis-Uhr ja sagt, steht der Termin fest, und die Glocke läutet
func ziehen() -> String:
	var k: String = str(main.prog.get("wetterstation", {}).get("k", ""))
	if not main.EVENTS.has(k):
		k = _los()
		daten("wetterstation")["k"] = k   # was die Uhr erlaubt, kommt auch
	if not fest and not main.ereignisse.frei:
		main.event_acc = 10.0
		if k != "" and not (k == "finsternis" and (main.day_time < 0.27 or main.day_time > 0.72)) and main.ereignisse.darf("welt:" + k, k in GROSS):
			fest = true
			main.event_acc = GLOCKE + 5.0
			tick = 0.0
		elif k != "" and not main.ereignisse.reif("welt:" + k):
			main.prog.wetterstation.k = ""
		return ""
	fest = false
	main.prog["wetterstation"] = {"k": _los(), "um": 0.0}
	return k


func _los() -> String:
	var alle: Array = main.EVENTS.keys().filter(func(a): return a != "ausbruch" or main.unlocked_zone >= main.VULKAN_ZONE)
	var l := alle
	if not main.ereignisse.frei:   # kurz vor ihrer Zeit gehen die großen vor, sonst ziehen nur die kleinen
		l = main.ereignisse.waehle("welt", GROSS.filter(func(a): return a in alle)) if main.ereignisse.rest(true) < 600.0 else []
		if l.is_empty():
			l = main.ereignisse.waehle("welt", alle.filter(func(a): return not a in GROSS))
	if l.is_empty():
		return ""
	return l.pick_random()


func ereignis_in() -> float:
	return float(main.prog.get("wetterstation", {}).get("um", 0.0)) - jetzt()


func _host(delta: float) -> void:
	tick -= delta
	if tick > 0.0:
		return
	tick = 5.0
	var w := daten("wetterstation")
	if not main.EVENTS.has(str(w.get("k", ""))):
		w["k"] = _los()
	var bald: bool = main.ereignisse.rest(true) < 600.0
	if not fest and not main.ereignisse.frei and (str(w.k) in GROSS) != bald:   # die großen kamen sonst fast nie dran: in den zehn Minuten vor ihrer Zeit gehen sie vor
		var g := _los()
		if (g in GROSS) == bald:
			w["k"] = g
			w["um"] = 0.0
	var um: float = jetzt() + float(main.event_acc) + (float(main.event_left) if main.world_event != "" else 0.0)
	if not fest and not main.ereignisse.frei:
		um = maxf(um, jetzt() + main.ereignisse.rest(str(w.k) in GROSS) + 60.0)
	var dz := fposmod(float(main.day_time) + (um - jetzt()) / main.DAY_SECONDS, 1.0)
	if str(w.k) == "finsternis" and (dz < 0.27 or dz > 0.72) and not fest and not main.ereignisse.frei:   # sie wartet auf den Morgen
		um += fposmod(0.28 - dz, 1.0) * main.DAY_SECONDS
	elif str(w.k) == "finsternis" and (dz < 0.27 or dz > 0.78):  # nachts gibt es keine Sonnenfinsternis (main macht Nebel daraus)
		w["k"] = "nebel"
		w["um"] = 0.0
	if absf(um - float(w.get("um", 0.0))) > (8.0 if fest or main.ereignisse.frei else 50.0):
		w["um"] = um
		main.sync_prog.rpc(main.prog)


func min_text(n: int) -> String:
	return "1 Minute" if n == 1 else "%d Minuten" % n


func _morgen_text() -> String:
	return " Morgen: Regenchance %d %%." % roundi(morgen_regen() * 100.0) if wette() else ""


func kurz() -> String:  # für die Zeitung
	var w := wechsel_in()
	if regen_in(0.0):
		return "Es regnet. In etwa %s wird es trocken." % min_text(minuten(w)) if w > 0.0 else "Heute regnet es bis zum Morgen." + _morgen_text()
	return "Trocken. Der nächste Regen kommt in etwa %s." % min_text(minuten(w)) if w > 0.0 else "Heute bleibt es trocken." + _morgen_text()


func ereignis_name() -> String:
	var s := str(main.EVENTS.get(str(main.prog.get("wetterstation", {}).get("k", "")), {}).get("name", ""))
	return "-".join(Array(s.split("-")).map(func(x: String) -> String: return x.capitalize()))  # AFFEN-PARTY -> Affen-Party


# ---------------------------------------------------------------- Bewegung

var acc := 0.0

func _takt(delta: float) -> void:
	if headless:
		return
	acc -= delta
	if acc > 0.0:
		return
	acc = 1.0
	regenmesser = clampf(regenmesser + (0.012 if regen_in(0.0) else -0.006), 0.04, 1.0)
	var k := ereignis_name()
	var bis := ereignis_in()
	if k != "" and main.world_event == "" and bis > 0.0 and bis < GLOCKE and gelaeutet != k + str(int(main.prog.wetterstation.um / 60.0)):
		gelaeutet = k + str(int(main.prog.wetterstation.um / 60.0))
		main.play_sfx("glocke", null, -8.0, 1.2)
		main.notify_local("Die Wetterglocke läutet: gleich kommt %s! %s" % [k, TIPP.get(str(main.prog.wetterstation.k), "")])
	if fk.nah(node, NAH):
		_tafel()


func _tafel() -> void:
	var r := regen_in(0.0)
	var w := wechsel_in()
	var mr := morgen_regen()
	_feld(0, "TafelRegen" if r else "TafelSonne", ("Regen" if r else "Trocken") + ("\nnoch %d Min" % minuten(w) if w > 0.0 else ""))
	_feld(1, "TafelSonne" if r else "TafelRegen", ("Trocken" if r else "Regen") + ("\nin %d Min" % minuten(w) if w > 0.0 else "\nheute nicht"))
	if wette():
		_feld(2, "TafelWolke" if mr > 0.3 else "TafelSonne", "Regen\n%d %%" % roundi(mr * 100.0))
	else:
		_feld(2, "TafelRegen" if mr > 0.5 else ("TafelWolke" if mr > 0.0 else "TafelSonne"), "Schauer" if mr > 0.0 else "Trocken")
	var bis := ereignis_in()
	_feld(3, "TafelEreignis", "läuft gerade!" if main.world_event != "" else ereignis_name() + ("\nin %d Min" % maxi(1, int(ceil(bis / 60.0))) if bis > 0.0 else "\ngleich!"))


func _feld(i: int, mesh: String, text: String) -> void:
	var m: Mesh = main.glb_mesh(GLB, mesh)
	var mi: MeshInstance3D = tafeln[i]
	if mi.mesh != m:
		mi.mesh = m
		var tw := create_tween()  # Täfelchen klappt um
		mi.scale = Vector3(1, 0.1, 1)
		tw.tween_property(mi, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	texte[i].text = text


func _nah(delta: float) -> void:
	var boe: float = main.welt3.boe if main.welt3 else 0.0
	wind = lerpf(wind, 1.2 + boe * 9.0 + (1.5 if regen_in(0.0) else 0.0), minf(1.0, delta))
	becher.rotation.y += wind * delta
	fahne.rotation.y = 0.6 + sin(t() * 0.21) * 0.5 + sin(t() * 2.3) * 0.08 * wind * 0.3
	stand_r.scale.y = lerpf(stand_r.scale.y, 0.6 * regenmesser, minf(1.0, delta * 2.0))
	# Häuschen: der Schirm-Mann kommt, sobald es regnet oder in den nächsten 2 Minuten regnen wird
	var nass := regen_in(0.0) or regen_in(120.0 / main.DAY_SECONDS)
	dreh.rotation.y = lerp_angle(dreh.rotation.y, 0.42 if nass else -0.42, minf(1.0, delta * 1.5)) + sin(t() * 1.4) * 0.0008
	zeiger.rotation.z = lerp_angle(zeiger.rotation.z, 1.5 if nass else (0.1 if morgen_regen() > 0.0 else -1.5), minf(1.0, delta)) + sin(t() * 7.0) * 0.0006 * wind
	if _ziel():
		fk.karte(welt(Vector3(1.2, 2.9, -0.5)), icon, "[b]Wetterstation[/b]\n%s\nNächstes Ereignis: [b]%s[/b]" % [kurz(), ereignis_name()])


func _ziel() -> bool:
	return fk.schaut(welt(Vector3(2.9, 1.5, -0.2)), 5.5, 0.82) or fk.schaut(welt(Vector3(0, 1.3, -0.6)), 4.5, 0.85)


func target(_pos: Vector3) -> Array:
	return ["wetter"] if node and _ziel() else []


func prompt(_t: Array) -> String:
	return "[E] Vorhersage lesen"


func use(_t: Array) -> void:
	auf()


func fuellen() -> void:
	kopf("WETTERSTATION", "wetter_sonne", "So wird das Wetter, und das bringt es dir.")
	var g: Node = main.guistil
	var kl := _klima()
	var ra: GridContainer = g.raster(main.overlay_body)
	var r := regen_in(0.0)
	g.kachel(ra, "wetter_regen" if r else "wetter_sonne", Color(0.5, 0.75, 1.0) if r else Color(1.0, 0.8, 0.35), "Jetzt: %s" % ("Regen" if r else "trocken"), kurz(), [], "card_max")
	var rest := "Noch 1 Spieltag." if int(kl.rest_tage()) == 1 else "Noch %d Spieltage." % kl.rest_tage()
	g.kachel(ra, "pc_beet", Color(0.6, 0.85, 0.5), "Regenzeit" if kl.regenzeit() else "Trockenzeit", ("Bäume wachsen schneller nach.\nNasses Holz bringt 15 % weniger: ab in den Holzhof!" if kl.regenzeit() else "2 Stämme mehr im Rucksack.\n10 % mehr Geld für Holz.") + "\n" + rest, [])
	var bis := ereignis_in()
	var k := str(main.prog.get("wetterstation", {}).get("k", ""))
	g.kachel(ra, "rune_blitz", Color(1.0, 0.6, 0.4), "Nächstes: %s" % ereignis_name(), ("In etwa %s.\n" % min_text(maxi(1, int(ceil(bis / 60.0)))) if bis > 0.0 else "Gleich!\n") + str(TIPP.get(k, "")), [])
	g.kachel(ra, "wetter_wind", Color(0.8, 0.8, 0.9), "Windböen", "Bäume fallen schneller.\nDas Windrad gibt +25 %.", [])
	g.hinweis(main.overlay_body, "Die Glocke läutet, kurz bevor etwas passiert.")


func selbsttest() -> Array:
	var f := []
	var kl := _klima()
	var alt = main.prog.get("klima")
	var alt_w = main.prog.get("wetter")
	main.prog["wetter"] = {"heute": "regen"}  # Tages-Wetter der Wetter-Wette: Vorhersage und Wirklichkeit gleich?
	var dz0: float = main.day_time
	main.day_time = 0.02
	for i in 40:
		var spaeter := i * 0.024
		var sagt := regen_in(spaeter)
		main.day_time = 0.02 + spaeter
		if kl.regnet() != sagt:
			f.append("wetter wette %.2f" % spaeter)
		main.day_time = 0.02
	main.day_time = dz0
	main.prog.erase("wetter")
	var dz: float = main.day_time
	main.prog["klima"] = {"tage": 1}  # letzter trockener Tag: morgen beginnt die Regenzeit
	main.day_time = 0.5
	var w := wechsel_in()
	if regen_in(0.0) or w < 0.0 or not regen_in(w) or regen_in(w - SCHRITT * 1.5):
		f.append("wetter wechsel %.2f" % w)
	# Vorhersage muss mit dem echten Wetter dann übereinstimmen
	var ziel: float = 0.5 + w + 0.001
	main.prog["klima"] = {"tage": 1 + int(ziel)}
	main.day_time = fmod(ziel, 1.0)
	if not kl.regnet():
		f.append("wetter echt")
	main.day_time = dz
	if alt == null:
		main.prog.erase("klima")
	else:
		main.prog["klima"] = alt
	if alt_w != null:
		main.prog["wetter"] = alt_w
	main.prog["wetterstation"] = {"k": "nebel", "um": 0.0}
	if ziehen() != "nebel" or not main.EVENTS.has(str(main.prog.wetterstation.k)):
		f.append("wetter ziehen")
	return f


func posen() -> void:
	pose("wetterstation", Vector3(1.0, 0.5, -6.8), Vector3(1.0, 1.7, 0), 0.03)
	main.shot_posen.append(["wetter_fenster", func(): auf()])
