extends "res://campwesen.gd"
## Update 213: Nachtwächter Alwin. Abends kommt er mit der Laterne aus der Gäste-Hütte, dreht die ganze Nacht seine Runde über die Straßen,
## singt schief und ruft die Stunde aus. Er sieht alles: morgens steht er am Lagerfeuer und erzählt, was in der Nacht wirklich passiert ist
## (gefällte Bäume, geklaute Mützen, Bosse, Lieder). Auch nachts darf man ihn mit [E] fragen.
## Der Weg hängt an der Tageszeit, die Nacht-Notizen macht jeder Rechner selbst aus main.stats: nichts geht übers Netz.

const AB_TAG := 1
const AUF := 0.735              # geht zu Hause los
const ENDE := 0.235             # Runde vorbei, er steht am Feuer
const HEIM := 0.345             # geht schlafen
const TEMPO := 1.5
const SICHT := 60.0
const SING_S := 15.0            # so lang ist eine Strophe
const SING_TAKT := 34.0
const HAUS := Vector3(4.6, 0, 61.2)     # Tür der Gäste-Hütte, neben der Mitte
const FEUER := Vector3(-1.4, 0, 11.2)   # dort steht er morgens
const RUF := 5.0
const RUNDE := [
	[Vector3(-1.4, 0, 11.2), RUF], [Vector3(-3.4, 0, 8.8), 0.0], [Vector3(-7.4, 0, 5.6), 0.0], [Vector3(-13, 0, 1.4), 0.0], [Vector3(-36, 0, 1.4), RUF], [Vector3(-73, 0, 0), RUF],
	[Vector3(-72.4, 0, -15.4), 0.0], [Vector3(-67.6, 0, -30), 0.0], [Vector3(-28, 0, -30.8), RUF], [Vector3(0, 0, -29.5), RUF], [Vector3(30, 0, -30.8), RUF], [Vector3(67.6, 0, -30), 0.0],
	[Vector3(72.4, 0, -15.4), 0.0], [Vector3(73, 0, 1.2), RUF], [Vector3(36, 0, -1.2), RUF], [Vector3(13.4, 0, 1.5), 0.0], [Vector3(11.8, 0, 6.0), 0.0], [Vector3(7.7, 0, 6.7), 0.0], [Vector3(1.6, 0, 9.6), 0.0]]
const RUFE := ["Hört, ihr Leute, lasst euch sagen: Der Pilz da drüben hat Magen!", "Alles ruhig! Nur ich nicht!", "Die Uhr hat geschlagen! Ich habe nicht zurückgeschlagen!", "Alles schläft, einer wacht. Und der hat kalte Füße!",
	"Löscht das Licht! Meins nicht, ich fürchte mich sonst!", "Wer jetzt noch hackt, hackt im Dunkeln!"]
const STROPHE := ["La la laaa, der Mond ist auf-ge-wa-ha-hacht!", "Trallala, ich hab an dich ge-da-ha-hacht!", "Schlaf, Dschungel, schlahahaaf!", "Hmm hmmm, wie ging das wei-hei-ter?"]

var hin_weg: Array = []
var runde: Array = []
var tempo_r := 1.5
var licht: OmniLight3D
var war_halt := -1
var strophe := -1
var noten: Array = []
var note_i := -1
var stimme: AudioStreamPlayer3D
var vorher := {}                # main.stats beim Einbruch der Nacht
var bericht: Array = []         # was in der letzten Nacht war
var war_nacht := false
var gruss_tag := -1
var schau_t := 0.0


func bauen() -> void:
	for r in RUNDE:
		runde.append([LP.MITTE + r[0], r[1]])
	runde.append([runde[0][0], 0.0])
	hin_weg = [[LP.MITTE + HAUS, 1.0], [LP.MITTE + Vector3(1.6, 0, 59.5), 0.0], [LP.MITTE + Vector3(1.2, 0, 14.0), 0.0], [LP.MITTE + FEUER, 0.0]]
	# Die Runde füllt genau die Zeit zwischen Heimweg-Ende und Morgen
	var nacht := fposmod(ENDE - AUF, 1.0) * TAG_S - weg_lang(hin_weg) / TEMPO - 1.0
	tempo_r = weg_lang(runde) / (nacht - halte_s(runde))


func offen() -> bool:
	return tag() >= AB_TAG and int(main.unlocked_zone) >= 2


## {p, d, halt, u, art: hin/runde/feuer/heim} oder {} = er schläft
func lage(dz: float) -> Dictionary:
	var t := fposmod(dz - AUF, 1.0) * TAG_S
	var lang := weg_lang(hin_weg) / TEMPO + 1.0
	var l := {}
	if t < lang:
		l = auf_weg(hin_weg, TEMPO, t)
		l["art"] = "hin"
	elif t < fposmod(ENDE - AUF, 1.0) * TAG_S:
		l = auf_weg(runde, tempo_r, t - lang)
		l["art"] = "runde"
	elif t < fposmod(HEIM - AUF, 1.0) * TAG_S:
		l = {"p": LP.MITTE + FEUER, "d": Vector3(0.2, 0, 1), "halt": 0, "u": 0.0, "art": "feuer"}
	else:
		var r := lang - 1.0 - (t - fposmod(HEIM - AUF, 1.0) * TAG_S)
		if r > 0.0:
			l = auf_weg(hin_weg, TEMPO, r + 1.0)
			l["d"] = -l.d
			l["art"] = "heim"
	return l


func _bauen() -> void:
	mensch("Nachtwaechter", 2.95)
	main.laufregel.dazu(w.n, 1.4)
	w["laterne"] = fk.teil(w.arm_r, GLB, "NwLaterne", Vector3(0.01, -0.52, 0.0))
	licht = OmniLight3D.new()
	licht.light_color = Color(1.0, 0.76, 0.42)
	licht.light_energy = 1.7
	licht.omni_range = 7.5
	licht.distance_fade_enabled = true
	licht.distance_fade_begin = 30.0
	licht.distance_fade_length = 12.0
	w.laterne.add_child(licht)
	licht.position = Vector3(0, -0.08, -0.7)
	stimme = AudioStreamPlayer3D.new()
	stimme.unit_size = 4.0
	stimme.max_distance = 26.0
	stimme.bus = main.juke.band_bus()
	stimme.position.y = 1.5
	w.n.add_child(stimme)


func _process(delta: float) -> void:
	if not bereit():
		return
	_notizen()
	if headless or not offen():
		return
	var l := lage(main.day_time)
	if l.is_empty() or not in_sicht(l.p, SICHT):
		if not w.is_empty():
			w.n.visible = false
		return
	if w.is_empty():
		_bauen()
	var dir: Vector3 = l.d
	schau_t -= delta
	if schau_t > 0.0 or l.art == "feuer":
		var zu: Vector3 = main._flat(main.local_player.global_position - w.n.position)
		if zu.length() < 9.0 and zu.length() > 0.2:
			dir = zu
	stelle(l.p, dir, delta)
	var geht: bool = l.halt < 0
	beine(0.5 if geht else 0.0)
	var t := Time.get_ticks_msec() * 0.001
	var singt := _singen(l)
	w.arm_r.rotation = Vector3(0.95 + sin(schritt_t) * 0.05, 0, -0.12)
	w.laterne.rotation = Vector3(-0.95 + sin(t * 2.1) * 0.05, 0, sin(t * 1.7) * 0.1 + sin(schritt_t) * 0.08)
	w.arm_l.rotation = Vector3(2.5 + sin(t * 8.0) * 0.1, 0, 0.35) if redet() and not geht else Vector3(-sin(schritt_t) * 0.4 * float(geht), 0, 0.06)
	w.kopf.rotation = Vector3(0.28 + sin(t * 5.0) * 0.06, 0, sin(t * 2.5) * 0.14) if singt else Vector3(0, sin(t * 0.7) * 0.5 * float(not redet()), 0)
	w.k.rotation.z = sin(t * 2.5) * 0.05 * float(singt)
	licht.visible = main.is_night() or main.day_time > 0.72 or main.day_time < 0.28
	licht.light_energy = 1.7 + sin(t * 11.0) * 0.12
	_rufen(l)
	rede_tick(delta)


## An den Halten ruft er etwas aus, morgens grüßt er den ersten, der vorbeikommt
func _rufen(l: Dictionary) -> void:
	var lp := main._flat(main.local_player.global_position) as Vector3
	if l.art == "feuer":
		if gruss_tag != tag() and not redet() and lp.distance_to(w.n.position) < 6.0 and main.overlay_kind == "":
			gruss_tag = tag()
			sag(tr("Guten Morgen! Frag mich, was heute Nacht los war. Ich war dabei."))
		return
	if int(l.halt) == war_halt:
		return
	war_halt = int(l.halt)
	if war_halt >= 0 and l.art == "runde" and not redet() and float(runde[war_halt][1]) > 0.0:
		main.play_sfx("glocke", w.n.position, -8.0, 0.8)
		sag(tr(RUFE[(war_halt + tag()) % RUFE.size()]), RUF)


## Schief singen: eine echte Melodie, aber jeder Ton liegt ein bisschen daneben. Bei Musik vom Feuer hört er lieber zu
func _singen(l: Dictionary) -> bool:
	var u := fposmod(main.day_time * TAG_S, SING_TAKT)
	if l.art != "runde" or l.halt >= 0 or u > SING_S or (redet() and strophe < 0) or (main.juke.playing and (w.n.position as Vector3).distance_to(main.FIRE_POS) < 40.0):
		if strophe >= 0 and u > SING_S:
			strophe = -1
		return false
	var nr := int(main.day_time * TAG_S / SING_TAKT)
	if nr != strophe:
		strophe = nr
		note_i = -1
		var titel: Array = fk.bandheld.lieder()
		noten = fk.campleute.melodie(titel[(nr + tag()) % mini(titel.size(), 12)])
		sag(tr(STROPHE[(nr + tag()) % STROPHE.size()]), SING_S * 0.7)
	var j := -1
	while j + 1 < noten.size() and float(noten[j + 1][0]) * 1.15 <= u * 1000.0:
		j += 1
	if j != note_i and j >= 0:
		note_i = j
		var k: Array = main.juke.klang(main.juke.FLOETE + main.juke.SATZ.in_lage(int(noten[j][2]), 60, 82))
		main.juke.halte(stimme, k[0], k[1] * 0.5 * pow(2.0, daneben(j) / 12.0), -7.0, int(float(noten[j][1]) * 1.25))
	return true


## So viele Halbtöne liegt der j-te Ton daneben. Jeder fünfte kippt ganz weg
static func daneben(j: int) -> float:
	return sin(j * 2.7) * 0.75 + (2.4 if j % 5 == 4 else 0.0)


# ---------------------------------------------------------------- Was war heute Nacht?

func _zahlen() -> Dictionary:
	var z := {"_zone": int(main.unlocked_zone)}
	for nm in main.stats:
		if not str(nm).begins_with("_"):
			var s: Dictionary = main.stats[nm]
			z[nm] = {"baeume": int(s.get("baeume", 0)), "hutklau": int(s.get("hutklau", 0)), "boss": int(s.get("boss", 0)), "laufen": int(s.get("laufen", 0))}
	return z


func _notizen() -> void:
	var nacht: bool = main.day_time < 0.25 or main.day_time > 0.8
	if nacht and not war_nacht:
		vorher = _zahlen()
	elif war_nacht and not nacht and not vorher.is_empty():
		bericht = erzaehlen(vorher, _zahlen())
	war_nacht = nacht


## Zwei bis drei Sätze: erst was stimmt, zum Schluss etwas vom Huhn oder der Katze
func erzaehlen(a: Dictionary, b: Dictionary) -> Array:
	var wahr := []
	var alle := 0
	for nm in b:
		if str(nm).begins_with("_"):
			continue
		var vor: Dictionary = a.get(nm, b[nm])
		var n: int = b[nm].baeume - int(vor.baeume)
		alle += n
		if b[nm].boss > int(vor.boss):
			wahr.push_front(tr("%s hat im Dunkeln einen Boss-Baum umgelegt. Ich habe mir die Ohren zugehalten.") % nm)
		if b[nm].hutklau > int(vor.hutklau):
			wahr.append(tr("Ein Affe ist mit der Mütze von %s vorbeigerannt. Ich habe gewunken.") % nm)
		if n > 0:
			wahr.append(tr("%s hat heute Nacht %d Bäume gefällt. Ich habe mitgezählt.") % [nm, n])
	if int(b.get("_zone", 0)) > int(a.get("_zone", 0)):
		wahr.push_front(tr("Um Mitternacht ging Zone %d auf. Hat gequietscht!") % int(b._zone))
	if wahr.is_empty():
		wahr.append(tr("Heute Nacht ist kein einziger Baum gefallen. So still war es, dass ich mich selbst gehört habe."))
	var spass := ["Das Huhn hat im Schlaf Befehle gegeben. Niemand hat gehorcht.", "Fräulein Quer lag im Weg. In jedem.", "Um drei hat ein Pilz geniest. Gesundheit, habe ich gesagt.", "Der Mond hat mir zugezwinkert. Oder ich ihm."]
	return wahr.slice(0, 2) + [tr(spass[tag() % spass.size()])]


func target(_pos: Vector3) -> Array:
	if w.is_empty() or not w.n.visible or not fk.nah(w.n, 4.0) or rest_saetze.size() > 0:
		return []
	return ["alwin"] if fk.schaut(w.n.global_position + Vector3(0, 1.3, 0), 3.6, 0.88) else []


func prompt(_t: Array) -> String:
	return "[E] Den Nachtwächter fragen, was heute Nacht los war"


func use(_t: Array) -> void:
	schau_t = 9.0
	strophe = -1
	var l := bericht
	if war_nacht and not vorher.is_empty():
		l = erzaehlen(vorher, _zahlen())
	sag(l if not l.is_empty() else [tr("Heute Nacht? Da habe ich gerade erst angefangen. Frag mich morgen früh am Feuer.")])


func selbsttest() -> Array:
	var f := weg_pruefen(runde) + weg_pruefen(hin_weg.slice(1))
	var letzt := {}
	for i in 600:   # nirgends ein Sprung, von zu Hause bis wieder zu Hause
		var l := lage(fposmod(AUF + i / 600.0, 1.0))
		if not l.is_empty() and not letzt.is_empty() and (l.p as Vector3).distance_to(letzt.p) > 3.2:
			f.append("nachtwaechter springt bei %.3f: %s nach %s" % [fposmod(AUF + i / 600.0, 1.0), letzt.p, l.p])
		letzt = l
	if not lage(0.5).is_empty() or lage(0.9).is_empty() or lage(0.3).get("art", "") != "feuer" or tempo_r < 0.9 or tempo_r > 2.3:
		f.append("nachtwaechter zeiten, tempo %.2f" % tempo_r)
	var a := {"_zone": 3, "Tina": {"baeume": 10, "hutklau": 0, "boss": 0, "laufen": 0}}
	var b := {"_zone": 3, "Tina": {"baeume": 17, "hutklau": 1, "boss": 0, "laufen": 0}}
	var s := erzaehlen(a, b)
	if s.size() != 3 or not "Tina" in s[0] or "%" in "".join(s):
		f.append("nachtwaechter erzählt %s" % [s])
	if erzaehlen(a, a).size() != 2:
		f.append("nachtwaechter ruhige Nacht")
	return f


func posen() -> void:
	for i in [["nachtwaechter_runde", 0.86, Vector3(1.6, 0.1, 0)], ["nachtwaechter_morgen", 0.29, Vector3(0.9, 0.1, 2.8)]]:
		main.shot_posen.append([i[0], func():
			main.prog["klima"] = {"tage": 6}
			main.unlocked_zone = maxi(int(main.unlocked_zone), 2)
			main.day_time = i[1]
			var l := lage(main.day_time)
			gruss_tag = -1
			var d: Vector3 = l.d
			main._pose(l.p + (d * 6.5 + d.cross(Vector3.UP) * 1.8 if l.art == "runde" else i[2]), l.p + Vector3(0, 1.3, 0), 0.0)
			await get_tree().create_timer(1.3).timeout])
