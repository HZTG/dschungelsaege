extends "res://weg219.gd"
## Runde 219, Zone 6: Stühle-Tanz im Teak-Tal. Vier Tiere und alle, die mitmachen, laufen zur Musik um die Stühle. Hört sie auf, muss man schnell sitzen ([E]).
## Ein Stuhl fehlt immer. Wer übrig bleibt, ist raus und meckert. Der Letzte bekommt die Krone. Die Tiere werden jede Runde flinker.
## Der Host lost und verteilt die Stühle. Stand: prog.fern.stuehle {n: gespielte Runden, k: Siege der Menschen}

const PLATZ := AABB(Vector3(-4.6, 0, -4.4), Vector3(9.2, 2.6, 8.8))
const RUND := 1.55
const KREIS := 3.0
const WER := ["kapi", "otter", "guertel", "pingu"]
const NAMEN := ["Kapi Karl", "Otter Ottilie", "Gürtel-Gerd", "Pingu Paula"]
const GROSS := [0.85, 1.4, 1.6, 1.2]
const MIT_S := 6.0
const LIED := [0, 4, 7, 12, 7, 4, 5, 9, 12, 9, 7, 4, 2, 5, 7, 11, 7, 5, 4, 0, 4, 7, 4, 0]
const RAUS := ["Das war MEIN Stuhl! Da steht mein Name! Den kann nur keiner lesen!", "Ich wollte sowieso stehen.", "Schiebung! Ich habe kurze Beine!", "Ich sitze innerlich."]
const MENSCH_RAUS := ["%s steht! Und steht! Und ist raus!", "%s war zu langsam. Gemein gelacht wird hinterher."]
const SIEG_TIER := ["ICH bin der König vom Sitzen! Das übe ich seit Jahren!", "Gewonnen! Mein Po ist Weltmeister!"]

var tisch: Array = []          # die Figuren
var stuehle: Array = []
var kurbel: Node3D
var tafel: Label3D
var krone: Node3D
# Host
var ph := ""                   # "", "sammeln", "musik", "stopp"
var ph_t := 0.0
var dabei: Array = []          # >= 0: Tier-Nummer, < 0: -Spieler
var frei: Array = []           # Stuhl-Nummern
var tier_t := {}               # wann sich welches Tier setzt
var runde := 0
# Bild
var im_spiel: Array = [0, 1, 2, 3]
var sitzt := {}                # wer -> Stuhl
var ich_sitz := -1
var note := 0
var winkel := 0.0


func _init() -> void:
	_auftritt("stuehle", 6, 5.0, "Stühle-Tanz", "Lumi: Musik! Und lauter Tiere, die um Stühle laufen. Irgendwie fehlt da einer.")


func stuhl_ort(i: int, alle_: int) -> Vector3:
	var w := TAU * i / maxf(1.0, alle_)
	return Vector3(cos(w), 0, sin(w)) * (RUND if alle_ > 1 else 0.0)


func stellen() -> void:
	tisch = []
	stuehle = []
	for i in WER.size():
		tisch.append(tier(WER[i], Vector3.ZERO, 0.0, GROSS[i]))
	for i in 8:
		var g := gelenk(Vector3.ZERO)
		mod("st_stuhl", Vector3.ZERO, g)
		stuehle.append(g)
	mod("st_kasten", Vector3(-3.5, 0, 2.4), null, 1.0, 0.7)
	saeule(0.7, 1.5, Vector3(-3.5, 0, 2.4))
	kurbel = mod("st_kurbel", Vector3(-3.5, 0.5, 2.4) + Vector3(0.45, 0, 0).rotated(Vector3.UP, 0.7), null, 1.0, 0.7)
	mod("st_tafel", Vector3(3.4, 0, 2.4), null, 1.0, -0.6)
	saeule(0.85, 1.9, Vector3(3.4, 0, 2.4))
	tafel = fk.schild(drin, "", Vector3(3.4, 1.4, 2.4) + Vector3(0, 0, -0.1).rotated(Vector3.UP, -0.6), 32, Color(0.35, 0.18, 0.06), PI - 0.6)
	krone = mod("hut_krone")
	krone.visible = false
	_tafel()
	_aufstellen(3)
	im_spiel = [0, 1, 2, 3]
	sitzt = {}


func _tafel() -> void:
	tafel.text = tr("STÜHLE-TANZ\nMenschen gewonnen: %d\nTiere: alle anderen %d") % [x("k"), x("n") - x("k")]


func _aufstellen(n: int) -> void:
	for i in stuehle.size():
		stuehle[i].visible = i < n
		stuehle[i].position = stuhl_ort(i, n)
		var p := stuhl_ort(i, n)
		stuehle[i].rotation.y = atan2(-p.x, -p.z) if n > 1 else 0.0   # Lehnen nach innen


# ---------------------------------------------------------------- Host

func host(delta: float) -> void:
	super(delta)
	if ph == "":
		return
	ph_t -= delta
	dabei = dabei.filter(func(w): return w >= 0 or main._player(-w) != null and spieler_nah(-w, radius + 7.0))
	match ph:
		"sammeln":
			if ph_t <= 0.0:
				_musik()
		"musik":
			if dabei.size() < 2:
				_ende()
			elif ph_t <= 0.0:
				ph = "stopp"
				ph_t = 7.0
				frei = range(dabei.size() - 1)
				tier_t = {}
				for w in dabei:
					if w >= 0:
						tier_t[w] = 7.0 - maxf(0.55, randf_range(1.2, 2.7) - 0.17 * runde)
				melde("stopp", [])
		"stopp":
			for w in tier_t.keys():
				if ph == "stopp" and ph_t <= float(tier_t[w]):
					tier_t.erase(w)
					_setzen(w)
			if ph == "stopp" and ph_t <= 0.0:
				_raus()


func _musik() -> void:
	ph = "musik"
	ph_t = randf_range(4.0, 8.5)
	melde("musik", [dabei.duplicate(), dabei.size() - 1])


func _setzen(w: int) -> void:
	if frei.is_empty():
		return
	var st: int = frei.pick_random()
	if w < 0 and main._player(-w):           # Menschen nehmen den nächsten freien
		var p: Vector3 = node.global_transform.affine_inverse() * main._player(-w).global_position
		frei.sort_custom(func(a, b): return stuhl_ort(a, dabei.size() - 1).distance_squared_to(p) < stuhl_ort(b, dabei.size() - 1).distance_squared_to(p))
		st = frei[0]
	frei.erase(st)
	tier_t.erase(w)
	set_meta("sass", get_meta("sass", []) + [w])
	melde("sitz", [w, st])
	if frei.is_empty():
		_raus()


func _raus() -> void:
	var sass: Array = get_meta("sass", [])
	set_meta("sass", [])
	var weg_: Array = dabei.filter(func(w): return not w in sass)
	dabei = dabei.filter(func(w): return w in sass)
	melde("raus", [weg_, randi() % 4])
	runde += 1
	if dabei.size() <= 1 or not dabei.any(func(w): return w < 0):
		_ende()
		return
	ph = "sammeln"
	ph_t = 3.6


func _ende() -> void:
	ph = ""
	ruhe = 9.0
	set_meta("sass", [])
	var wer: int = dabei.pick_random() if not dabei.is_empty() else 0
	merke("n", x("n") + 1)
	if wer < 0:
		merke("k", x("k") + 1)
		main._send_team(0, "%s gewinnt den Stühle-Tanz gegen vier Tiere und sitzt auf dem letzten Stuhl!" % main._pname(-wer))
	lohn(leute(radius + 5.0), "harz", 3, "Vom Stuhl klebt noch Harz an dir. Du darfst es behalten.")
	melde("sieger", [wer])


func tat(s: int, _i: int) -> void:
	if ph == "" and ruhe <= 0.0:
		ph = "sammeln"
		ph_t = MIT_S
		runde = 0
		dabei = [0, 1, 2, 3, -s]
		melde("sammeln", [dabei.duplicate()])
	elif ph == "sammeln" and runde == 0 and not -s in dabei and dabei.size() < 8:
		dabei.append(-s)
		melde("sammeln", [dabei.duplicate()])
	elif ph == "stopp" and -s in dabei and not -s in get_meta("sass", []):
		_setzen(-s)


# ---------------------------------------------------------------- Bild

func beginn() -> void:
	match akt:
		"sammeln":
			im_spiel = dat[0]
			sitzt = {}
			krone.visible = false
			_aufstellen(im_spiel.size() - 1)
			ton("holzblock", Vector3.ZERO, 0.0)
			sag(tisch[1], "Neue Runde! Wer mitmacht: Hört die Musik auf, dann SITZEN!", 4.5, "br_frau", 1.3)
		"musik":
			im_spiel = dat[0]
			sitzt = {}
			ich_sitz = -1
			note = 0
			_aufstellen(int(dat[1]))
		"stopp":
			ton("ritsch", Vector3(-3.5, 1, 2.4), 2.0, 0.8)
			sagen("SITZEN!", Vector3(0, 3.0, 0), 1.6)
		"sitz":
			var w := int(dat[0])
			sitzt[w] = int(dat[1])
			var o := stuhl_ort(int(dat[1]), im_spiel.size() - 1)
			ton("plumps", o, -2.0, 1.3)
			pop(stuehle[int(dat[1])], 0.15)
			if w < 0 and ich(-w):
				ich_sitz = int(dat[1])
			if w < 0:
				haltung(-w, 4.0, func(p, _t): fk.team.quatsch.sitzen(p, 0.1))
		"raus":
			im_spiel = im_spiel.filter(func(w): return not w in dat[0])
			for w in dat[0]:
				if w >= 0:
					sag(tisch[w], RAUS[int(dat[1])], 3.4, "br_tier", 0.8 + 0.15 * w)
				else:
					sagen(tr(MENSCH_RAUS[int(dat[1]) % 2]) % wie(-w), Vector3(0, 3.0, 0), 3.2)
			ton("kicher", Vector3.ZERO, 0.0)
		"sieger":
			ich_sitz = -1
			var w := int(dat[0])
			im_spiel = [w]
			_tafel()
			ton("fanfare", Vector3.ZERO, 0.0)
			main.confetti_at(wo(Vector3(0, 2.4, 0)))
			if w >= 0:
				sag(tisch[w], SIEG_TIER[w % 2], 4.0, "br_tier", 0.9)
				krone.reparent(tisch[w].kopf, false)
				krone.position = HUT[WER[w]]
				krone.visible = true
			else:
				sagen(tr("Der Stuhl gehört %s! Verbeugt euch! Aber im Sitzen!") % wie(-w), Vector3(0, 3.0, 0), 4.5)
				for t in tisch:
					t.tun = "jubel"


func lauf(delta: float) -> void:
	var musik := akt == "musik"
	if musik:
		winkel += delta * 0.75
		kurbel.rotation.x += delta * 6.0
		if at > note * 0.24:
			ton("spieluhr", Vector3(-3.5, 1.4, 2.4), -2.0, pow(2.0, LIED[note % LIED.size()] / 12.0))
			note += 1
	elif akt in ["", "sieger"] and at > 9.0:
		if akt == "sieger":
			im_spiel = [0, 1, 2, 3]
			sitzt = {}
			_aufstellen(3)
			for t in tisch:
				t.tun = ""
		akt = ""
		winkel += delta * 0.12     # üben schon mal
	for i in tisch.size():
		var t: Dictionary = tisch[i]
		if sitzt.has(i) and akt in ["sitz", "stopp", "raus"]:
			var o := stuhl_ort(sitzt[i], stuehle.filter(func(s): return s.visible).size())
			t.n.position = t.n.position.lerp(o + Vector3(0, 0.5, 0), minf(1.0, delta * 9.0))
			t.zu = atan2(-o.x, -o.z) if o.length() > 0.1 else 0.0
			t["quer"] = true
			continue
		t["quer"] = false
		t.n.position.y = move_toward(t.n.position.y, 0.0, delta * 4.0)
		if i in im_spiel:
			var platz_ := im_spiel.find(i)
			var w := winkel + TAU * platz_ / maxf(1.0, im_spiel.size())
			geh(t, Vector3(cos(w), 0, sin(w)) * KREIS, 3.4, delta)
			if not musik:
				guck(t, Vector3.ZERO)
		else:                      # raus: schmollt am Rand
			geh(t, Vector3(-1.5 + 1.1 * i, 0, 4.0), 2.0, delta)
			guck(t, Vector3.ZERO)
	if ich_sitz >= 0:
		if akt in ["sitz", "stopp"] or akt == "raus" and at < 1.6:
			var lp = main.local_player
			lp.velocity = Vector3.ZERO
			lp.global_position = wo(stuhl_ort(ich_sitz, im_spiel.size() - (1 if akt != "raus" else 0)) + Vector3(0, 0.55, 0))
		else:
			ich_sitz = -1


func _abbau() -> void:
	ich_sitz = -1
	super()


func target(p: Vector3) -> Array:
	if drin == null or main._flat(p).distance_to(node.position) > radius + 2.5:
		return []
	var i: int = -main._my_id()
	if akt == "" or akt == "sammeln" and not i in im_spiel:
		return ["stuehle", 0] if fk.schaut(wo(Vector3(0, 0.8, 0)), 7.5, 0.7) else []
	if i in im_spiel and ich_sitz < 0 and akt in ["stopp", "sitz"]:
		return ["stuehle", 1]
	return []


func prompt(t: Array) -> String:
	return "[E] HINSETZEN!" if t[1] == 1 else "[E] Beim Stühle-Tanz mitmachen"


func use(_t: Array) -> void:
	will(0)


func probe() -> Array:
	var f := []
	main.local_player.global_position = wo(Vector3(0, 0.2, 2.2))
	tat(1, 0)
	if dabei.size() != 5:
		f.append("stuehle: %s machen mit" % [dabei])
	for r in 40:             # der Mensch ist immer sofort da, also gewinnt er
		host(1.0)
		if ph == "musik":
			ph_t = 0.0
			host(0.01)
			tat(1, 0)
			host(8.0)
		if ph == "":
			break
	if x("n") != 1 or x("k") != 1:
		f.append("stuehle: am Ende %s, gespielt %d, gewonnen %d" % [ph, x("n"), x("k")])
	for e in [["sammeln", [[0, 1, 2, 3, -1]]], ["musik", [[0, 1, 2, 3, -1], 4]], ["stopp", []], ["sitz", [2, 1]], ["sitz", [-1, 0]], ["raus", [[0], 1]], ["sieger", [1]]]:
		durch(e[0], e[1], 1.5)
	return f


func bilder() -> Array:
	return [["stuehle", Vector3(0.5, 0, -8.8), Vector3(0, 0.4, 0), 0.45, func():
			fx("musik", [[0, 1, 2, 3], 3])
			await get_tree().create_timer(2.5).timeout, -0.12],
		["stuehle_sitz", Vector3(0.5, 0, -7.8), Vector3(0, 0.4, 0), 0.45, func():
			fx("musik", [[0, 1, 2, 3], 3])
			await get_tree().create_timer(1.0).timeout
			fx("stopp", [])
			for i in 3:
				fx("sitz", [i, i])
			await get_tree().create_timer(1.0).timeout
			fx("raus", [[3], 0])
			await get_tree().create_timer(0.6).timeout, -0.12]]
