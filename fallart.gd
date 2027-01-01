extends RefCounted
## Update 223: jede Baumsorte fällt auf ihre Art. ART sagt je Zone: [Weise, Klang beim Brechen, Klang beim Aufschlag, Tonhöhe, wie laut ist der normale Rumms].
## Eine WEISE = Kurve [[Zeit 0..1, Anteil vom ganzen Fallwinkel, Schwung (1 gleichmäßig, groß = erst langsam)], ..] und was danach kommt.
## Nur Bild und Ton (hackgefuehl.gd fragt an), die Fallzeit bleibt, wie sie ist. Klänge fa_*: hackklang.fallen()

const WEISE := {
	"gerade": {"k": [[0.25, 0.07, 1.6], [1.0, 1.0, 2.6]], "feder": [0.07, 9.0, 17.0]},
	"peitsche": {"k": [[0.2, 0.16, 0.7], [0.42, -0.07, 1.0], [1.0, 1.0, 2.9]], "feder": [0.24, 5.0, 26.0], "liegt": 0.55},          # Bambus biegt sich, schnellt zurück, federt
	"schlaff": {"k": [[0.45, 0.5, 1.3], [0.62, 0.58, 1.0], [1.0, 1.0, 1.1]], "feder": [0.02, 9.0, 8.0], "roll": [0.16, 3.0, 9.0], "liegt": 0.4},   # Farn und Banane knicken müde um
	"gummi": {"k": [[0.18, 0.06, 1.5], [1.0, 1.0, 2.3]], "feder": [0.62, 2.7, 7.5], "liegt": 1.15},                                  # springt wieder hoch
	"dreher": {"k": [[0.5, 0.14, 1.4], [1.0, 1.0, 2.4]], "dreh": 1.0, "feder": [0.06, 9.0, 15.0]},                                   # eine ganze Pirouette
	"geist": {"k": [[1.0, 1.0, 1.15]], "feder": [0.0, 1.0, 1.0], "schwank": [0.05, 1.0], "liegt": 0.45},                              # schwebt hinunter
	"knicks": {"k": [[0.3, 0.42, 0.8], [0.55, 0.36, 1.0], [1.0, 1.0, 2.0]], "feder": [0.05, 8.0, 13.0]},                            # verbeugt sich erst
	"wuchtig": {"k": [[0.5, 0.045, 1.0], [1.0, 1.0, 3.4]], "feder": [0.17, 6.5, 11.0], "liegt": 0.45},                               # wehrt sich lange, dann mit aller Wucht
	"sumpf": {"k": [[0.5, 0.2, 1.2], [1.0, 1.0, 2.2]], "schwank": [0.13, 2.0], "feder": [0.0, 1.0, 1.0], "liegt": 0.5},               # schwankt, bleibt im Matsch stecken
	"ruckweise": {"k": [[0.1, 0.13, 0.4], [0.32, 0.14, 1.0], [0.4, 0.33, 0.4], [0.6, 0.34, 1.0], [1.0, 1.0, 2.0]], "feder": [0.05, 10.0, 21.0]},  # knack, knack, knack
	"glas": {"k": [[0.35, 0.02, 1.0], [1.0, 1.0, 2.0]], "feder": [0.035, 7.0, 46.0], "liegt": 0.4},                                  # steif, dann klirrt er
	"blech": {"k": [[0.2, 0.05, 1.0], [1.0, 1.0, 2.2]], "feder": [0.1, 6.0, 30.0], "roll": [0.3, 3.2, 13.0], "liegt": 0.7},           # scheppert und kullert
	"hopser": {"k": [[0.15, 0.12, 0.6], [0.35, 0.03, 1.0], [1.0, 1.0, 1.9]], "feder": [0.34, 3.4, 9.5], "liegt": 0.95},             # Pilze hopsen nach
	"schweben": {"k": [[0.6, 0.72, 1.5], [1.0, 1.0, 0.7]], "feder": [0.0, 1.0, 1.0], "schwank": [0.04, 1.5], "liegt": 0.5},           # bremst kurz vor dem Boden
	"kreisel": {"k": [[0.55, 0.12, 1.0], [1.0, 1.0, 2.5]], "schwank": [0.16, 3.0], "dreh": 0.5, "feder": [0.06, 9.0, 16.0]},        # eiert wie ein Kreisel
	"schuettler": {"k": [[0.4, 0.05, 1.0], [1.0, 1.0, 2.6]], "schwank": [0.05, 9.0], "feder": [0.05, 9.0, 15.0], "liegt": 0.35},    # schüttelt erst den Schnee ab
}
## Zone 0 (Hain) bis 28 (Schneeberg). "" = nur der normale Klang
const ART := [
	["peitsche", "", "fa_bambus", 1.15, -3.0], ["peitsche", "", "fa_bambus", 1.0, -3.0], ["gerade", "", "raschel", 0.8, 0.0], ["schlaff", "z_laub", "plumps", 0.9, -9.0], ["gummi", "", "boing", 0.7, -5.0],
	["schlaff", "stoff", "fa_matsch", 1.2, -9.0], ["dreher", "wusch", "pf_9", 0.8, -1.0], ["geist", "z_wind", "pusten", 0.8, -14.0], ["knicks", "creak", "z_laub", 1.3, -4.0], ["wuchtig", "creak", "bumm", 0.8, 1.0],
	["sumpf", "blubber", "fa_matsch", 0.85, -5.0], ["dreher", "ratter", "raschel", 0.7, -3.0], ["wuchtig", "creak", "kontrabass", 0.6, 2.0], ["peitsche", "", "fa_bambus", 0.72, -1.0], ["kreisel", "wusch", "pf_9", 1.1, -3.0],
	["sumpf", "blubber", "platsch", 0.9, -5.0], ["ruckweise", "zisch", "fa_bruch", 0.85, 0.0], ["ruckweise", "", "fa_bruch", 1.15, -3.0], ["glas", "z_kling", "fa_glas", 1.0, -5.0], ["hopser", "", "boing", 0.95, -9.0],
	["geist", "z_wind", "raschel", 1.2, -12.0], ["knicks", "creak", "pf_9", 1.3, -5.0], ["blech", "", "fa_blech", 1.0, -3.0], ["schweben", "sz_stern", "funkeln", 1.0, -12.0], ["glas", "z_kling", "fa_glas", 1.3, -6.0],
	["wuchtig", "creak", "donner", 1.2, 3.0], ["hopser", "", "boing", 0.6, -6.0], ["blech", "stein", "stein", 0.6, 1.0], ["schuettler", "schnee", "schnee", 0.8, -4.0],
]


static func art(zone: int) -> Array:
	return ART[clampi(zone, 0, ART.size() - 1)]


## Winkel zur Zeit u (0..1), von a0 (so schief stand er) bis a1 (liegt)
static func winkel(weise: String, u: float, a0: float, a1: float) -> float:
	var t0 := 0.0
	var w0 := 0.0
	for p in WEISE[weise].k:
		if u < float(p[0]) or p[0] == 1.0:
			var v := clampf((u - t0) / (float(p[0]) - t0), 0.0, 1.0)
			return lerpf(w0, p[1], pow(v, p[2])) * a1 + a0 * (1.0 - smoothstep(0.0, 0.3, u))
		t0 = p[0]
		w0 = p[1]
	return a1


## Nach dem Aufschlag, k Sekunden später: so weit hebt er sich wieder (rad)
static func feder(weise: String, k: float, dick: int) -> float:
	var f: Array = WEISE[weise].feder
	return float(f[0]) * (0.7 + 0.25 * dick) * exp(-k * float(f[1])) * absf(sin(k * float(f[2])))


static func liegt(weise: String) -> float:
	return WEISE[weise].get("liegt", 0.24)


## Dazu: [Drehung um den eigenen Stamm, Schwanken zur Seite]. u über 1 = Sekunden nach dem Aufschlag + 1
static func drall(weise: String, u: float) -> Vector2:
	var d: Dictionary = WEISE[weise]
	var s: Array = d.get("schwank", [0.0, 0.0])
	var r: Array = d.get("roll", [0.0, 0.0, 0.0])
	if u >= 1.0:
		return Vector2(float(d.get("dreh", 0.0)) * TAU + float(r[0]) * exp(-(u - 1.0) * float(r[1])) * sin((u - 1.0) * float(r[2])), 0.0)
	return Vector2(float(d.get("dreh", 0.0)) * TAU * smoothstep(0.0, 0.92, u), float(s[0]) * sin(u * TAU * float(s[1])) * smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.6, 1.0, u)))


static func selbsttest(main: Node) -> Array:
	var f := []
	if ART.size() != main.ZONES.size():
		f.append("fallart: %d Zonen statt %d" % [ART.size(), main.ZONES.size()])
	var da := {}
	for z in range(1, ART.size()):
		var a: Array = ART[z]
		if not WEISE.has(a[0]):
			f.append("fallart: Zone %d ohne Weise" % z)
			continue
		var k := "%s %s %s" % [a[0], a[2], a[3]]
		if da.has(k):
			f.append("fallart: Zone %d fällt wie %d" % [z, da[k]])
		da[k] = z
	for n in WEISE:
		if absf(winkel(n, 1.0, 0.02, 1.4) - 1.4) > 0.001 or winkel(n, 0.0, 0.02, 1.4) > 0.03:
			f.append("fallart: %s kommt nicht an" % n)
		for i in 41:  # nie durch den Boden, nie weit nach hinten
			var w := winkel(n, i / 40.0, 0.0, 1.4)
			if w > 1.41 or w < -0.15:
				f.append("fallart: %s schwingt zu weit (%.2f)" % [n, w])
				break
		if feder(n, liegt(n), 2) > 0.09 or absf(drall(n, 0.9999).y) > 0.01:
			f.append("fallart: %s kommt nicht zur Ruhe" % n)
	return f
