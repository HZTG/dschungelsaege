extends RefCounted
## Runde 218: baut die eigene Figur aus Einzelteilen (models/figur218.glb, art/figur218.py) zu sechs Netzen mit je einer Fläche:
## Rumpf, Kopf, zwei Arme, zwei Beine. Egal wie viel man anhat, es bleiben sechs Zeichen-Aufrufe (früher über dreißig).
## Die eine Stelle für alle: Spieler, Vorschau im Fenster, Startmenü, Spiegelteich, Statue, Vogelscheuche ... Wer eine Figur
## mit dem Aussehen eines Spielers braucht, nimmt main.look.aussehen(name) und bauen() (oder figuren.bauen mit look = ...).
## Der Körperbau (Größe, Bauch, Schultern, Beine) verformt alle Schichten mit derselben Formel, darum sticht nichts durch.

const L := preload("res://lookliste.gd")
const GLB := "res://models/figur218.glb"
const GLB2 := "res://models/kleid215.glb"   # Runde 215: die lustigen Stücke
const GLB3 := "res://models/figur222.glb"   # Runde 222: nackter Oberkörper, gekrempelte Ärmel
const HUETE := "res://models/look.glb"
const TEILE := ["Torso", "Head", "ArmL", "ArmR", "LegL", "LegR"]
const HUEFTE := 0.55           # Höhe der Hüfte bei normalen Beinen
const KOPF := 1.28             # wie KOPF in art/figur_kit.py
const HUT_Y := 0.3148          # Kopf-Oberseite im Kopf-Raum: (0.2 + 0.21) * KOPF - 0.21
const KOERNUNG := {"Haut": 1, "Skin": 1, "Zunge": 1, "Haar": 2, "Beard": 2, "Stoff": 3, "Hut": 3, "Band": 3, "Fell": 4, "Wool": 4, "Strick": 4, "Leder": 5, "Leather": 5, "Boden": 5, "Sole": 5, "Glove": 5, "Gold": 6, "Eisen": 6, "Holz": 7, "Stiel": 7, "Rinde": 7}
## Rumpf ohne Kleidung (rumpf_ringe in art/figur_kit.py): Höhe, halbe Breite, Tiefe vorn, Tiefe hinten
const RINGE := [[0.46, 0.26, 0.19, 0.213], [0.62, 0.273, 0.218, 0.202], [0.78, 0.314, 0.235, 0.19], [0.93, 0.333, 0.244, 0.202], [1.06, 0.35, 0.252, 0.224], [1.17, 0.31, 0.213, 0.213], [1.25, 0.186, 0.157, 0.157]]
const TATTOOS := "res://textures/tattoos.png"
const HUT_RAND := -0.06        # Unterseite aller Hüte in look.glb (RAND in art/look.py)
const PONY := [0, 1, 1, 2, 2, 2, 2, 0, 3]   # Haare, die vorn unter dem Hut hervorschauen, je Frisur
const MERKEN := 90             # so viele fertige Netze bleiben im Speicher
const HOEHE := {"Torso": [0.45, 1.36], "Head": [-0.36, 0.62], "ArmL": [-0.62, 0.08], "ArmR": [-0.62, 0.08], "LegL": [-0.55, 0.08], "LegR": [-0.55, 0.08]}

## Update 214: was sich im Stoff selbst bewegt (shaders/figur.gdshader): 1 Glied (beugt sich), 2 Auge, 3 Mund, 4 Bart und Haare, 5 Braue
const ROLLE := {"Auge": 2, "Mund": 3, "Bart": 4, "Haar": 4, "Braue": 5}

static var _teile := {}        # Netz -> [[Ecken, Normalen, Reihenfolge, Stoff-Name, Farbe], ...]
static var _netze := {}        # Schlüssel -> ArrayMesh
static var _stoff: ShaderMaterial


# ================================================================ Körperbau

## Regler 0..100 -> {b, s: -1..1, l: Hüfte höher oder tiefer in Metern, g: Größe}
static func koerper(a: Dictionary) -> Dictionary:
	var r := func(k: String) -> float: return L.wert(a, k) / 50.0 - 1.0
	return {"b": r.call("kb"), "s": r.call("ks"), "l": r.call("kl") * 0.12, "g": 1.0 + r.call("kg") * 0.14}


## Punkt am Rumpf (Figur-Raum, Blick nach -Z, normaler Körper) -> derselbe Punkt an diesem Körper. Schichten bleiben Schichten
static func rumpf(p: Vector3, k: Dictionary) -> Vector3:
	var b: float = k.b
	var s: float = k.s
	var u := (p.y - 0.8) / (0.31 if p.y < 0.8 else 0.23)
	var um := b * exp(-u * u)
	var sch := s * smoothstep(0.84, 1.1, p.y) * (1.0 - smoothstep(1.2, 1.33, p.y))
	var fx := (0.36 if b > 0.0 else 0.17) * um + 0.2 * sch
	var fz := ((0.92 if b > 0.0 else 0.2) if p.z < 0.0 else 0.13) * um + 0.07 * sch
	return Vector3(p.x + clampf(p.x, -0.34, 0.34) * fx, p.y + float(k.l) * clampf((1.1 - p.y) / 0.55, 0.0, 1.0), p.z + clampf(p.z, -0.3, 0.3) * fz)


## So weit kommt der Bauch gegenüber dem normalen Körper nach vorn (Instrumente, Tragetuch): Versatz im Figur-Raum
static func vorn(k: Dictionary) -> Vector3:
	return Vector3(0, 0.1 * maxf(0.0, k.b), minf(0.0, rumpf(Vector3(0, 0.95, -0.27), k).z + 0.27))


## Was unter einer Jacke steckt (Taschen, Latz, Knöpfe), wird platt gedrückt; die Reihenfolge der Schichten bleibt. saum = Unterkante der Jacke
static func _platt(p: Vector3, saum: float) -> Vector3:
	if p.y < saum + 0.02 or p.y > 1.24:
		return p
	var i := 0
	while i < RINGE.size() - 2 and p.y > RINGE[i + 1][0]:
		i += 1
	var a: Array = RINGE[i]
	var b: Array = RINGE[i + 1]
	var t := (p.y - float(a[0])) / (float(b[0]) - float(a[0]))
	var v := 2 if p.z < 0.0 else 3
	var q := Vector2(p.x / lerpf(a[1], b[1], t), p.z / lerpf(a[v], b[v], t)).length()
	if q <= 1.0 or q > 1.4:   # weiter weg: die Kapuze
		return p
	var f := (1.0 + (q - 1.0) * 0.2) / q
	return Vector3(p.x * f, p.y, p.z * f)


## Gelenke im Figur-Raum
static func gelenke(k: Dictionary) -> Dictionary:
	var a := rumpf(Vector3(0.4, 1.12, 0), k)
	a.x += 0.06 * maxf(0.0, k.b)
	var h := rumpf(Vector3(0.17, HUEFTE, 0), k)
	return {"Torso": Vector3.ZERO, "Head": Vector3(0, 1.5, 0), "ArmL": Vector3(-a.x, a.y, a.z), "ArmR": a, "LegL": Vector3(-h.x, h.y, 0), "LegR": Vector3(h.x, h.y, 0)}


## Hand im Arm-Raum: neben dem dicken Bauch stehen die Arme etwas weiter ab
static func hand(k: Dictionary, seite: float) -> Vector3:
	return Vector3(seite * 0.07 * maxf(0.0, k.b), -0.45, 0)


## So viel tiefer muss die Figur beim Sitzen und Reiten, damit der Po auf dem Sitz bleibt (Welt-Meter)
static func sitz(k: Dictionary) -> float:
	return HUEFTE - (HUEFTE + float(k.l)) * float(k.g)


static func _formen(teil: String, ps: PackedVector3Array, k: Dictionary, dick: float) -> PackedVector3Array:
	var b: float = k.b
	var s: float = k.s
	var l: float = k.l
	match teil:
		"Torso":
			for i in ps.size():
				ps[i] = rumpf(ps[i], k)
		"Head":  # der Bart legt sich auf den Bauch, der Rest bleibt
			for i in ps.size():
				var p := ps[i]
				if p.y < -0.18 and p.z < 0.0:
					p.z += (rumpf(Vector3(0, p.y + 1.5, -0.27), k).z + 0.27 - dick) * smoothstep(0.18, 0.3, -p.y) * minf(1.0, -p.z / 0.15)
					ps[i] = p
		"ArmL", "ArmR":
			var se := -1.0 if teil == "ArmL" else 1.0
			var r := 1.0 + 0.15 * s + 0.09 * b
			var ab := se * 0.07 * maxf(0.0, b)
			for i in ps.size():
				var p := ps[i]
				var f := lerpf(1.0, r, clampf((p.y + 0.52) / 0.12, 0.0, 1.0))
				ps[i] = Vector3(se * 0.012 + (p.x - se * 0.012) * f + ab * clampf(-p.y / 0.45, 0.0, 1.0), p.y, p.z * f)
		_:
			var r := 1.0 + (0.17 if b > 0.0 else 0.13) * b
			for i in ps.size():
				var p := ps[i]
				var w := p.y + HUEFTE
				var f := lerpf(1.0, r, clampf((w - 0.12) / 0.12, 0.0, 1.0))
				ps[i] = Vector3(p.x * f, w + l * clampf((w - 0.2) / 0.35, 0.0, 1.0) - HUEFTE - l, p.z * f)
	return ps


# ================================================================ Welche Teile, welche Farben

static func _paar(a: Dictionary, k: String) -> Array:
	var st: Array = L.STUECKE[k][L.wert(a, k)]
	var fa: int = L.wert(a, k + "_a")
	var fb: int = L.wert(a, k + "_b")
	var c: Color = st[2]
	var d: Color = st[3]
	if k == "ob" and L.wert(a, "ob") == 0 and a.has("sk_a"):  # das Hemd vom Start (main.SKINS)
		c = a.sk_a
		d = a.sk_b
	var m: int = L.wert(a, k + "_m") if L.WERTE.has(k + "_m") else 0
	return [L.farbe(L.FARBEN, fa) if fa > 0 else c, L.farbe(L.FARBEN, fb) if fb > 0 else d, m - 1 if m > 0 else int(st[4])]


static func haarfarbe(a: Dictionary) -> Color:
	var i: int = L.wert(a, "bf")
	return a.get("sk_bart", L.HAARFARBE[0][1]) if i == 0 else L.farbe(L.HAARFARBE, i)


## Hemd-Farben und Bartfarbe vom Start-Aussehen dazu. d = prog.look eines Spielers
static func mit_skin(main: Node, d: Dictionary, skin: int) -> Dictionary:
	var sk: Dictionary = main.SKINS[clampi(skin, 0, main.SKINS.size() - 1)]
	var a := d.duplicate()
	a["sk_a"] = sk.a
	a["sk_b"] = sk.b
	a["sk_hut"] = sk.hat
	if sk.has("beard"):
		a["sk_bart"] = sk.beard
	return a


## Liste der Stücke für ein Gelenk: [Name in figur218.glb, Farbe 1, Farbe 2, Muster, wie (siehe unten)]
static func _liste(a: Dictionary, teil: String) -> Array:
	var ae: int = L.wert(a, "ae")
	var ob: int = L.wert(a, "ob") if ae < 3 else -1   # Runde 222: ohne Hemd
	var ho: int = L.wert(a, "ho")
	var sc: int = L.wert(a, "sc")
	var ja: int = L.wert(a, "ja")
	var um: int = L.wert(a, "um")
	var hl: int = L.wert(a, "hl")
	var hut: int = int(a.get("hut", -1))
	var l := []
	var dazu := func(name: String, f := [Color.WHITE, Color.WHITE, 0], wie := ""): l.append([name + "_" + teil, f[0], f[1], f[2], wie])
	match teil:
		"Torso":
			if ob in L.HAUTKRAGEN:
				dazu.call("Haut")
			var unter := "unter%d" % ja if ja > 0 else ""
			if ob < 0:
				dazu.call("Brust", [Color.WHITE, Color.WHITE, 0], unter)
			else:
				dazu.call("Ob%d" % ob, _paar(a, "ob"), unter)
			var dicht: bool = ob in L.DICK
			dazu.call("Ho%d" % ho, _paar(a, "ho"), unter if ja > 0 or not dicht or not ho in L.EIGEN_TRAEGER else "latz")
			if ho == 5 and ja != 2:
				dazu.call("Ho5t")
			var tr: int = L.wert(a, "tr")
			if tr < 2 and not ho in L.EIGEN_TRAEGER and not dicht:
				dazu.call("Gurt", [Color.WHITE, Color.WHITE, 0], unter)
			if tr == 0 and not ho in L.EIGEN_TRAEGER and ja in [0, 8] and not ob in [8, 11] and not dicht:
				dazu.call("Traeger")
			if ja > 0:
				dazu.call("Ja%d" % ja, _paar(a, "ja"))
			if um > 0:
				dazu.call("Um%d" % um, _paar(a, "um"), "umhang" if um < 6 else "")
			if hl > 0:
				dazu.call("Ha%d" % hl, _paar(a, "hl"), "weiter" if ja > 0 else ("kragen" if um > 0 else ""))
		"Head":
			var muetze := func():
				var mf: int = L.wert(a, "mf")
				dazu.call("Muetze", [L.farbe(L.FARBEN, mf) if mf > 0 else a.get("sk_hut", Color(0.25, 0.25, 0.3)), Color(0.95, 0.93, 0.88), 0], "aufhut")
			if a.has("nur_muetze"):
				muetze.call()
				return l
			if a.get("wb", false):   # Update 217: Waschbär (waschfigur.gd), sein Kopf kommt als extra
				if L.wert(a, "bl") > 0:
					dazu.call("Brille%d" % L.wert(a, "bl"))
				return l
			dazu.call("Haut")
			dazu.call("Wange0", [Color.WHITE, Color.WHITE, 0], "wange" if L.wert(a, "bs") in [0, 5] else "")
			dazu.call("Auge%d" % L.wert(a, "au"))
			if L.wert(a, "br") < 7:
				dazu.call("Braue%d" % L.wert(a, "br"))
			dazu.call("Nase%d" % L.wert(a, "na"))
			var bs: int = L.wert(a, "bs")
			dazu.call("Mund%d" % L.wert(a, "mu"), [Color.WHITE, Color.WHITE, 0], "imbart" if bs in [0, 5] else "")
			for e in [["so", "Spross"], ["nr", "Narbe"], ["bl", "Brille"]]:
				if L.wert(a, e[0]) > 0:
					dazu.call(e[1] + str(L.wert(a, e[0])))
			var ha: int = L.wert(a, "ha")
			var art := hut_art(a)
			var dutt: bool = ha == 4 and art in ["zu", "oben"]      # unter dem Hut sitzt er tief im Nacken
			if ha == 7 and art in ["zu", "oben"]:
				ha = 0      # der Irokese liegt platt, hinten schaut der Kranz heraus
			dazu.call("Haar%d" % (1 if dutt else ha), [Color.WHITE, Color.WHITE, 0], "haar")
			if dutt:
				dazu.call("DuttTief", [Color.WHITE, Color.WHITE, 0], "aufhut")
			if art == "zu" and PONY[ha] > 0:
				dazu.call("Pony%d" % PONY[ha], [Color.WHITE, Color.WHITE, 0], "aufhut")
			if bs < 6:
				dazu.call("Bart%d" % bs)
			if hut == -1 and not a.get("narr", false):
				muetze.call()
		"ArmL", "ArmR":
			var handschuh: int = int(a.get("hand", -1))
			var hf := [a.hand_f, a.hand_f, 0] if handschuh >= 0 and a.has("hand_f") else []
			var frei: int = L.arm_frei(a)
			var lang := frei == 0
			if not lang:
				dazu.call("Haut")
			dazu.call("Hand", hf if not hf.is_empty() else [Color.WHITE, Color.WHITE, 0], "handschuh" if not hf.is_empty() else "")
			if not hf.is_empty() and not lang:
				dazu.call("Stulpe", hf)
			if ae > 0:
				if frei == 1:
					dazu.call("Krempel", _paar(a, "ja" if L.AERMEL.ja[ja] == 0 else "ob"))
			elif L.AERMEL.ja[ja] == 0:
				dazu.call("Ja%d" % ja, _paar(a, "ja"))
			elif not ob in [5, 8]:
				dazu.call("Ob%d" % ob, _paar(a, "ob"))
		_:
			if ho in L.KURZ:
				dazu.call("Haut")
			dazu.call("Ho%d" % ho, _paar(a, "ho"))
			if ho in L.UMSCHLAG and not sc in L.HOCH:
				dazu.call("Ho%du" % ho, _paar(a, "ho"))
			dazu.call("Sc%d" % sc, _paar(a, "sc"))
	return l


# ================================================================ Runde 222: Hüte in Kopfform

## "" kein Hut, "zu" = bedeckt den Kopf, "oben" = sitzt auf den Haaren (Partyhut), "ring" = Blumenkranz
static func hut_art(a: Dictionary) -> String:
	if a.get("wb", false):
		return ""
	if a.get("narr", false):
		return "oben"
	return {-2: "", 9: "oben", 10: "ring"}.get(int(a.get("hut", -1)), "zu")


## Hut-Raum -> Kopf-Raum. Regler Sitz: 0 tief in der Stirn, 50 normal, 100 im Nacken. Gedreht wird um die Kopfmitte, darum passt er immer
static func hut_ort(a: Dictionary) -> Transform3D:
	if a.get("narr", false) or a.get("wb", false):
		return Transform3D(Basis.from_scale(Vector3.ONE * KOPF), Vector3(0, HUT_Y, 0))
	var s := L.wert(a, "hs") / 50.0 - 1.0
	var w := L.wert(a, "hw") / 50.0 - 1.0
	var gr := KOPF * (1.0 + (0.3 if w > 0.0 else 0.07) * w)
	var kipp := 0.1 + (0.4 if s > 0.0 else 0.07) * s
	var rand := Vector3(0, HUT_Y + HUT_RAND * KOPF + 0.018 * minf(0.0, s), 0)
	var mitte := Vector3(0, 0.1, 0)
	return Transform3D(Basis(Vector3.RIGHT, kipp), mitte) * Transform3D(Basis.from_scale(Vector3.ONE * gr), rand - mitte - Vector3(0, HUT_RAND * gr, 0))


static func hut_teil(a: Dictionary) -> Dictionary:
	return {"teil": "Head", "key": "hut%d" % int(a.hut), "datei": HUETE, "netz": "Hut%d" % int(a.hut), "ort": hut_ort(a)}


## Was über dem Hutrand läge, liegt flach darunter (die Hüte sind unten zu), Haare schmiegen sich zum Rand hin an
static func _unter_hut(p: Vector3, art: String, ort: Transform3D, zurueck: Transform3D, haar: bool) -> Vector3:
	var q := zurueck * p
	if art == "oben":
		if q.y > 0.0 and Vector2(q.x, q.z).length() < 0.28:
			q.y = 0.0
			return ort * q
		return p
	var h := q.y - (HUT_RAND if art == "zu" else -0.03)
	if haar or art == "zu":
		var weit := Vector2(q.x / 0.247, q.z / (0.23 if q.z < 0.0 else 0.247)).length()
		var darf := 1.0 + (maxf(0.0, -h - 0.015) if art == "zu" else absf(h)) * 5.0
		if weit > darf and (haar or h > 0.0):
			q.x *= darf / weit
			q.z *= darf / weit
	if art == "zu" and h > -0.003:
		q.y = HUT_RAND - 0.003
	return ort * q


## Regler Länge für Haare und Bart
static func _laenge(p: Vector3, haar: bool, t: float, hinten: float) -> Vector3:
	if haar:
		if p.y > 0.38:      # Irokese, Dutt, Locken
			p.y = 0.38 + (p.y - 0.38) * (1.0 + 0.7 * t)
		elif p.y < 0.0:
			p.y *= 1.0 + (0.9 if t > 0.0 else 0.55) * t
		var b := 1.0 + (0.09 if t > 0.0 else 0.04) * t
		p = Vector3(p.x * b, p.y, p.z * b)
		if p.y < -0.24:     # hinter die Schultern
			p.z = maxf(p.z, lerpf(p.z, hinten, smoothstep(-0.24, -0.36, p.y)))
		return p
	var ab := -0.2 if t > 0.0 else -0.27
	if p.y < ab:
		p.y = ab + (p.y - ab) * (1.0 + (0.9 if t > 0.0 else 0.6) * t)
	if p.y < -0.85:     # auch der längste Zopfbart bleibt über dem Knie
		p.y = -0.85 + (p.y + 0.85) * 0.2
	return Vector3(p.x * (1.0 + 0.1 * maxf(0.0, t)), p.y, p.z)


## Tattoo für den Stoff (shaders/figur.gdshader), 0 = keins: 100 + Motiv + 8 * Platz + 64 * Größe. Platz: 0/1 Unterarm R/L, 2/3 Oberarm, 4 Brust, 5 Rücken
static func tattoo(a: Dictionary, teil: String) -> float:
	var m: int = a.tat if a.get("tat") is int else -1
	var p: int = L.wert(a, "tp")
	if m < 0 or (teil == "Torso") != (p > 1) or not teil in ["Torso", "ArmL", "ArmR"]:
		return 0.0
	return 100.0 + m + 8 * (p + 2 if p > 1 else p * 2 + int(teil == "ArmL")) + 64 * L.wert(a, "tg")


## Ein Tattoo als fertiges Bild mit durchsichtigem Rand (haende.gd, Unterarm in der Ich-Sicht)
static func tattoo_bild(motiv: int, farbe: Color) -> ImageTexture:
	var im: Image = (load(TATTOOS) as Texture2D).get_image()
	if im.is_compressed():
		im.decompress()
	var s := im.get_height()
	var aus := Image.create(s, s, true, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var t := im.get_pixel(motiv * s + x, y)
			var c := Color(0.1, 0.09, 0.15).lerp(farbe, t.r / maxf(0.01, t.r + t.g + t.b)).lerp(Color(1.0, 0.95, 0.86), t.b / maxf(0.01, t.r + t.g + t.b))
			aus.set_pixel(x, y, Color(c.r, c.g, c.b, minf(1.0, t.r + t.g + t.b)))
	aus.generate_mipmaps()
	return ImageTexture.create_from_image(aus)


# ================================================================ Bauen

static func _lagen(datei: String) -> Texture2DArray:
	var im: Image = (load(datei) as Texture2D).get_image()
	if im == null:  # ohne Bildschirm gibt es keine Bilddaten
		return null
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	var s := im.get_height()
	var lagen: Array[Image] = []
	for i in im.get_width() / s:
		var t := im.get_region(Rect2i(i * s, 0, s, s))
		t.generate_mipmaps()
		lagen.append(t)
	var ta := Texture2DArray.new()
	ta.create_from_images(lagen)
	return ta


static func stoff() -> ShaderMaterial:
	if _stoff == null:
		_stoff = ShaderMaterial.new()
		_stoff.shader = preload("res://shaders/figur.gdshader")
		_stoff.set_shader_parameter("kacheln", _lagen("res://textures/figur_kacheln.png"))
		_stoff.set_shader_parameter("tattoos", _lagen(TATTOOS))
	return _stoff


## Ein Teil aus einer Modell-Datei, einmal ausgelesen
static func _lesen(me: Mesh) -> Array:
	if not _teile.has(me):
		var l := []
		for si in me.get_surface_count():
			var arr := preload("res://flaechen.gd").lies(me, si, true)
			var m := me.surface_get_material(si)
			var idx = arr[Mesh.ARRAY_INDEX]
			var c := Color.WHITE
			if m is BaseMaterial3D:
				c = m.albedo_color
			l.append([arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_NORMAL], idx if idx != null else PackedInt32Array(range(arr[Mesh.ARRAY_VERTEX].size())), m.resource_name if m else "", c])
		_teile[me] = l
	return _teile[me]


## "Ob9_Torso" -> in welcher Datei steckt das Stück?
static func _datei(name: String) -> String:
	if name.begins_with("Brust") or name.begins_with("Krempel"):
		return GLB3
	if name.get_slice("_", 0) in ["Muetze", "Pony1", "Pony2", "Pony3", "DuttTief"]:
		return HUETE
	var k: String = {"Ob": "ob", "Ho": "ho", "Sc": "sc", "Ja": "ja", "Um": "um", "Ha": "hl"}.get(name.left(2), "")
	return GLB2 if k != "" and name.substr(2, 1).is_valid_int() and int(name.substr(2).get_slice("_", 0)) >= int(L.NEU215[k]) else GLB


static func _koernung(name: String) -> int:
	for k in KOERNUNG:
		if name.contains(k):
			return KOERNUNG[k]
	return 0


static func _rolle(teil: String, netz: String) -> int:
	if teil != "Head":
		return 0 if teil == "Torso" else 1
	for k in ROLLE:
		if netz.begins_with(k):
			return ROLLE[k]
	return 0


## a: fertige Beschreibung (look.aussehen). Gibt Gelenk -> Netz zurück. Gleiches Aussehen = gleiches Netz
static func netze(main: Node, a: Dictionary) -> Dictionary:
	var k := koerper(a)
	var aus := {}
	for t in TEILE:
		aus[t] = _netz(main, a, t, k)
	return aus


static func _netz(main: Node, a: Dictionary, teil: String, k: Dictionary) -> ArrayMesh:
	var liste := _liste(a, teil)
	var haut: Color = a.get("haut_f", L.farbe(L.HAUT, L.wert(a, "hf")))
	var haar := haarfarbe(a)
	var iris: Color = L.farbe(L.IRIS, L.wert(a, "af"))
	var gurt: Color = a.get("gurt_f", Color(0.38, 0.2, 0.08))
	var extra: Array = a.get("extra", []).filter(func(e): return e.teil == teil)   # Hut, langer Bart, Kapitel-Stücke
	var tat := tattoo(a, teil)
	var kopf: bool = teil == "Head" and not a.get("wb", false)
	var hut := hut_art(a) if kopf else ""
	var ort := hut_ort(a)
	var hin := ort.affine_inverse()
	var hv: float = L.wert(a, "hv") / 50.0 - 1.0
	var bv: float = L.wert(a, "bv") / 50.0 - 1.0
	var hinten: float = 0.36 if L.wert(a, "um") > 0 or L.wert(a, "ja") > 0 or L.wert(a, "ob") == 4 else 0.29
	var key := "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [[L.wert(a, "hs"), L.wert(a, "hw"), hut, hv, bv, hinten] if kopf else "", teil, liste, haut, haar if teil == "Head" else "", iris if teil == "Head" else "", gurt if teil == "Torso" else "", [tat, a.tat_f] if tat > 0.0 else "", extra.map(func(e): return e.key), [k.b, k.s, k.l]]
	if _netze.has(key):
		var da: ArrayMesh = _netze[key]
		_netze.erase(key)
		_netze[key] = da  # zuletzt gebraucht steht hinten
		return da
	var ps := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var c2 := PackedFloat32Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var lo: float = HOEHE[teil][0]
	var hh: float = HOEHE[teil][1] - lo
	var stuecke := []   # [Flächen, Farbe 1, Farbe 2, Muster, wie, Transform]
	for e in liste:
		var datei := _datei(e[0])
		stuecke.append([_lesen(main.glb_mesh(datei, e[0] if datei != HUETE else e[0].get_slice("_", 0))), e[1], e[2], e[3], e[4], ort if e[4] == "aufhut" else Transform3D.IDENTITY, _rolle(teil, e[0]), e[0]])
	for e in extra:
		stuecke.append([_lesen(main.glb_mesh(e.datei, e.netz)), Color.WHITE, Color.WHITE, 0, e.get("wie", ""), e.get("ort", Transform3D.IDENTITY), _rolle(teil, e.netz), e.netz])
	for st in stuecke:
		var wie: String = st[4]
		var tr: Transform3D = st[5]
		var ohne := tr == Transform3D.IDENTITY
		var saum: float = L.SAUM[int(wie)] if wie.begins_with("unter") else -1.0
		var nb := tr.basis.inverse().transposed()
		var nm: String = st[7]
		var haarig: bool = kopf and (nm.begins_with("Haar") or nm.begins_with("Bart"))
		var drunter: bool = hut != "" and not (nm.begins_with("Hut") or nm in ["Muetze_Head", "NarrenHut", "DuttTief_Head"])
		var haut_da: bool = tat > 0.0 and (nm.begins_with("Haut") or nm.begins_with("Brust"))
		for fl in st[0]:
			var name: String = fl[3]
			var farbe: Color = fl[4]
			var zwei := Color.WHITE
			var mu := 0
			if name.begins_with("F1"):
				farbe = st[1]
				if not name.ends_with("Leder") and not name.ends_with("Fell") and int(st[3]) > 0:
					zwei = st[2]
					mu = 7 + int(st[3])
			elif name.begins_with("F2"):
				farbe = st[2]
			elif name == "Haut":
				farbe = st[1] if wie == "handschuh" else haut
			elif name in ["Haar", "Beard"]:
				farbe = haar
			elif name in ["Haar2", "BeardLight"]:
				farbe = haar.lightened(0.18)
			elif name == "Iris":
				farbe = iris
			elif name.begins_with("Gurt"):
				farbe = gurt
			elif name == "Mouth" and wie == "imbart":
				farbe = Color(0.72, 0.24, 0.2)  # sonst sieht man ihn im dunklen Bart nicht
			elif name == "LipsWange":
				farbe = haut.lerp(Color(0.97, 0.42, 0.42), 0.38)
			elif name == "Sommersprosse":
				farbe = Color(haut.r * 0.72, haut.g * 0.55, haut.b * 0.48)
			elif name == "Narbe":
				farbe = haut.lightened(0.35) if haut.get_luminance() > 0.4 else haut.lightened(0.25)
			var korn := float((5 if wie == "handschuh" else _koernung(name)) + 10 * int(st[6]))
			var ab := ps.size()
			var pv: PackedVector3Array = fl[0]
			var nv: PackedVector3Array = fl[1]
			var z8 := [zwei.r, zwei.g, zwei.b, float(mu)] if not haut_da or name != "Haut" else [a.tat_f.r, a.tat_f.g, a.tat_f.b, tat]
			for i in pv.size():
				var p := pv[i] if ohne else tr * pv[i]
				if saum > 0.0:
					p = _platt(p, saum)
				match wie:
					"wange":  # über dem Vollbart, sonst schauen nur zwei rote Ecken heraus
						p = Vector3(p.x * 0.93, p.y + 0.05, p.z - 0.004)
					"imbart":
						p.z -= 0.042
					"weiter":
						p = Vector3(p.x * 1.1, p.y + 0.012, p.z * 1.12)
					"kragen":
						p = Vector3(p.x * 1.04, p.y + 0.004, p.z * 1.05)
					"latz":  # Latz und Träger über einem dicken Pulli
						p.z += signf(p.z) * 0.024 * smoothstep(0.62, 0.7, p.y)
					"flach":  # Kapitel-Stücke über einer Jacke
						p = Vector3(p.x * 1.06, p.y, p.z * 1.2)
				if haarig:
					p = _laenge(p, wie == "haar", hv if wie == "haar" else bv, hinten)
				if drunter:
					p = _unter_hut(p, hut, ort, hin, wie == "haar")
				ps.append(p)
				ns.append(nv[i] if ohne else (nb * nv[i]).normalized())
				cs.append(Color(farbe.r, farbe.g, farbe.b, clampf((p.y - lo) / hh, 0.0, 1.0)))
				uv.append(Vector2(korn, clampf((1.12 - p.y) / 0.85, 0.0, 1.0) if wie == "umhang" and p.z > 0.05 else 0.0))
				c2.append_array(z8)
			for i in fl[2]:
				ix.append(ab + i)
	var jacke: bool = L.wert(a, "ja") > 0
	var verformt: bool = k.b != 0.0 or k.s != 0.0 or k.l != 0.0 or jacke and teil == "Head"
	if verformt:
		ps = _formen(teil, ps, k, 0.045 if jacke else 0.0)
	if verformt or hut != "" or kopf and (hv != 0.0 or bv != 0.0):
		for i in range(0, ix.size(), 3):  # Kanten bleiben Kanten: jede Fläche bekommt ihre neue Richtung
			var a0 := ps[ix[i]]
			var n := (ps[ix[i + 2]] - a0).cross(ps[ix[i + 1]] - a0)
			if n.length_squared() > 1e-14:
				n = n.normalized()
				ns[ix[i]] = n
				ns[ix[i + 1]] = n
				ns[ix[i + 2]] = n
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = ps
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_CUSTOM0] = c2
	arr[Mesh.ARRAY_INDEX] = ix
	var me := ArrayMesh.new()
	# Kommazahlen, nicht RGBA8: von dem liest der Compatibility-Renderer nur die erste Zahl
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	me.surface_set_material(0, stoff())
	me.set_meta("mix", true)  # main.mix_mesh lässt es in Ruhe
	if teil == "Torso" and L.wert(a, "um") > 0:
		me.custom_aabb = me.get_aabb().grow(0.6)  # der Umhang weht
	_netze[key] = me
	while _netze.size() > MERKEN:
		_netze.erase(_netze.keys()[0])
	return me


## Für die Hände in der Ich-Sicht: [Ärmel, Ärmel zweite Farbe, Hand, Härchen am Arm, Haut]
static func armfarben(a: Dictionary) -> Array:
	var haut: Color = L.farbe(L.HAUT, L.wert(a, "hf"))
	var hand: Color = a.hand_f if int(a.get("hand", -1)) >= 0 and a.has("hand_f") else haut
	var st: Array = _paar(a, "ja") if L.AERMEL.ja[L.wert(a, "ja")] == 0 else _paar(a, "ob")
	return [st[0], st[1] if int(st[2]) > 0 else (st[0] as Color).darkened(0.25), hand, hand if hand != haut else haarfarbe(a), haut]


## Die Wollmütze allein (quatsch.gd: geklauter Hut)
static func muetze(main: Node, a: Dictionary) -> ArrayMesh:
	var b := a.duplicate()
	b["nur_muetze"] = true
	b["hut"] = -1
	b.erase("extra")
	return _netz(main, b, "Head", {"b": 0.0, "s": 0.0, "l": 0.0})


# ================================================================ Eigene Figur irgendwo hinstellen

## Wie figuren.bauen: {art, n, k, kopf, arm_l, arm_r, bein_l, bein_r, hand}. Schaut nach -Z
static func bauen(main: Node, parent: Node3D, a: Dictionary, pos := Vector3.ZERO, ry := 0.0) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	parent.add_child(n)
	var kn := Node3D.new()
	var k := koerper(a)
	kn.scale = Vector3.ONE * float(k.g)
	n.add_child(kn)
	var f := {"art": "holz", "n": n, "k": kn, "hand": Vector3(0, -0.52, 0), "aussehen": a}
	var ge := gelenke(k)
	var me := netze(main, a)
	for t in TEILE:
		var mi := MeshInstance3D.new()
		mi.name = t
		mi.mesh = me[t]
		mi.position = ge[t]
		mi.visibility_range_end = 110.0
		kn.add_child(mi)
		if t == "Head":
			mi.set_instance_shader_parameter("haltung", Vector4(randf() * 40.0, 0, 0, 0))  # nicht alle blinzeln zugleich
		f[{"Torso": "rumpf", "Head": "kopf", "ArmL": "arm_l", "ArmR": "arm_r", "LegL": "bein_l", "LegR": "bein_r"}[t]] = mi
	return f
