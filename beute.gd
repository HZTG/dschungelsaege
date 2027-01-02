extends Node
## Update 115 "Äxte als Beute" (Adrian 2026-12-21: Fortschritt mehr wie ein Roguelike-MMO, Äxte als Beute statt Stufe 37).
## Jeder Spieler hat eigene Äxte: prog.beute {Name: {a: [Axt], eq: id, n: nächste id}}.
## Eine Axt: id, m Modell (SAxt0..19 aus aexte.glb), s Seltenheit 0..4, z Zone (Stärke), st Schmiede-Stufe 0..MAX_ST,
## w Wurf 0.92..1.08, t {Eigenschaft: Wert}.
## Schaden = Baum-HP der Zone / ZIEL x Seltenheit x Wurf x Art x Stufe: eine Axt der eigenen Zone braucht etwa 8 bis 12 Schläge.
## Beute: 1,2 % je gefälltem Baum, sicher von Boss, Wächter, Ent und Mega, aus der Nebel-Truhe, den Puzzle-Truhen und alle 5 Level.
## Schmiede: verbessern (Takt), umschmieden (Eigenschaften neu würfeln), zerlegen (Axt-Splitter).
## Sichtbar: der Axt-Ständer neben der Schmiede trägt deine Äxte, [E] dort öffnet "Meine Äxte".

var main: Node
var headless := DisplayServer.get_name() == "headless"
const MAX_AEXTE := 16          # die verrückten Äxte zählen nicht mit
const MAX_ST := 5
const ZIEL := 24.0             # Schläge einer gewöhnlichen Axt der eigenen Zone ohne Boni, Krit und Combo (mit denen ~8-12)
const CHANCE := 0.012          # je gefälltem Baum
const SELTEN := [
	{"n": "Gewöhnlich", "c": Color(0.82, 0.8, 0.74), "m": 1.0, "w": 60.0, "t": 1, "spl": 1},
	{"n": "Gut", "c": Color(0.45, 0.9, 0.35), "m": 1.08, "w": 26.0, "t": 2, "spl": 2},
	{"n": "Selten", "c": Color(0.35, 0.65, 1.0), "m": 1.16, "w": 10.0, "t": 2, "spl": 4},
	{"n": "Episch", "c": Color(0.78, 0.42, 1.0), "m": 1.25, "w": 3.4, "t": 3, "spl": 8},
	{"n": "Legendär", "c": Color(1.0, 0.72, 0.18), "m": 1.35, "w": 0.6, "t": 3, "spl": 15},
]
const ART := {
	"beil": {"n": "Beil", "cd": 0.85, "dmg": 0.82, "info": "schnell, leichte Schläge"},
	"axt": {"n": "Axt", "cd": 1.0, "dmg": 1.0, "info": "ausgewogen"},
	"spalter": {"n": "Spalter", "cd": 1.25, "dmg": 1.38, "info": "langsam, wuchtige Schläge"},
}
# Modell-Index (aexte.SAMMEL) -> Art. 12..16 erst ab Episch, 17..19 nur Legendär
const M_ART := ["beil", "beil", "axt", "axt", "spalter", "spalter", "axt", "beil", "beil", "axt", "axt", "beil",
	"spalter", "axt", "spalter", "axt", "beil", "spalter", "axt", "spalter", "axt", "axt", "spalter", "axt", "axt",
	"axt", "axt", "axt", "axt", "axt", "axt", "axt", "axt", "axt", "axt", "axt", "axt", "axt", "axt", "axt"]  # Runde 216: die verrückten Äxte (verrueckt.gd)
const OPA_M := 20              # Update 158/163: Opas Axt, Stufe 1 bis 5 = Modell 20 bis 24, kommt nur von Opa selbst, nie aus der Beute. Ab 25 = verrückte Äxte (verrueckt.gd)
var verrueckt := preload("res://verrueckt.gd").new()
## Update 163: nur noch acht andere Äxte, jede gibt es einmal und jede kann etwas Eigenes (Modell -> Eigenschaft).
## Findet man eine noch einmal, wird die eigene besser, oder es gibt Splitter. Äxte aus alten Welten bleiben, wie sie sind.
const SONDER := {0: "flink", 4: "riese", 7: "harz", 8: "wucht", 10: "haendler", 13: "glueck", 14: "funken", 15: "domino"}
## w_13: dafür kann jede gefundene Axt etwas Lustiges, wenn ein Baum fällt: [Satz, Klang, Tonhöhe, Modell aus koennen.glb, Farbe]
const SPASS := {
	0: ["Quakt, wenn ein Baum fällt.", "quak", 1.0, "", Color(0.45, 0.85, 0.3)],
	4: ["Lässt den Boden rumpeln.", "rumpel", 1.0, "SchollePur", Color.WHITE],
	7: ["Spritzt Honig, wenn ein Baum fällt.", "platsch", 1.3, "", Color(1.0, 0.7, 0.1)],
	8: ["Klingelt wie ein Glas.", "z_kling", 1.0, "", Color(0.55, 0.9, 1.0)],
	10: ["Wirft Taler aus Schokolade in die Luft.", "coin", 0.8, "Taler", Color.WHITE],
	13: ["Kichert sich in den Bart.", "kicher", 0.7, "", Color(1.0, 0.8, 0.25)],
	14: ["Niest eine Rauchwolke.", "husten", 1.2, "DampfWolke", Color(0.45, 0.4, 0.4)],
	15: ["Quiekt wie ein Ferkel.", "quiek", 1.0, "", Color(1.0, 0.55, 0.65)],
}
const OPA_CD := 0.3            # Opas Axt hält man auch noch, wenn es Sägen gibt: seltener, dafür wuchtige Schläge
var opa_kraft := 0.63          # Stellschraube fürs Tempo (--opakraft= im Prüf-Spieler): so stark ist Opas Axt neben den anderen ab Zone 11, in Zone 1 noch voll.
                               # Sie wächst immer mit und ist deshalb sonst viel zu stark: mit 1.0 war Zone 25 nach 14 statt 23 Stunden offen.
const STUFE := 0.06           # so viel stärker je Schmiede-Stufe
const TRAITS := {
	"scharf": {"n": "Scharf", "a": "der Schärfe", "lo": 0.08, "hi": 0.2, "f": "+%d %% Schaden"},
	"wucht": {"n": "Wucht", "a": "der Wucht", "lo": 0.2, "hi": 0.6, "f": "Kritische Treffer +%.1fx"},
	"funken": {"n": "Funken", "a": "der Funken", "lo": 1.0, "hi": 1.0, "f": "Jeder 5. Schlag doppelt"},
	"flink": {"n": "Flink", "a": "des Windes", "lo": 0.04, "hi": 0.1, "f": "%d %% schneller hacken"},
	"riese": {"n": "Riesenspalter", "a": "der Riesen", "lo": 0.2, "hi": 0.5, "f": "+%d %% an dicken Bäumen"},
	"haendler": {"n": "Händler", "a": "des Händlers", "lo": 0.04, "hi": 0.12, "f": "+%d %% Geld beim Verkaufen"},
	"harz": {"n": "Harztropfer", "a": "des Harzes", "lo": 0.5, "hi": 1.5, "f": "+%d %% Harz"},
	"glueck": {"n": "Glück", "a": "des Glücks", "lo": 0.2, "hi": 0.6, "f": "+%d %% Chance auf neue Äxte"},
	"domino": {"n": "Domino", "a": "des Dominos", "lo": 1.0, "hi": 1.0, "f": "Fallende Bäume reißen einen mehr mit"},
	"erz": {"n": "Felsbrecher", "a": "", "lo": 1.0, "hi": 1.0, "f": "Erz in der Mine bricht doppelt so schnell"},  # ab hier nur Opas Axt (opaaxt.gd)
	"blitz": {"n": "Donner", "a": "", "lo": 1.0, "hi": 1.0, "f": "Jeder 8. Schlag schickt einen Blitz in den nächsten Baum"},
	"weich": {"n": "Spürnase", "a": "", "lo": 1.0, "hi": 1.0, "f": "Findet die weiche Stelle von selbst"},
}
const WUERFEL := ["scharf", "wucht", "funken", "flink", "riese", "haendler", "harz", "glueck", "domino"]  # alte Äxte beim Neu-Auswürfeln

var schlaege := {}             # Host: peer -> Schlagzähler (Funken)
var tab_wahl := -1             # Fenster: ausgewählte Axt-id
var takt_id := -1              # Fenster: Verbessern im Takt läuft für diese Axt
var takt_t := 0.0
var takt_hits: Array = []
var takt_nadel: ColorRect
var takt_feld: ColorRect
var takt_bar: Control
var staender: Node3D
var staender_sig := ""
var starter_t := 0.0
var geprueft := {}             # Host: Gast -> schon nachgesehen, ob seine Axt mithalten kann
const PLATZ := AABB(Vector3(-1.3, 0, -0.6), Vector3(2.6, 2.2, 1.2))


# ---------------------------------------------------------------- Daten

func daten(pname: String) -> Dictionary:
	var b: Dictionary = main.prog.get("beute", {})
	if not b.has(pname):
		b[pname] = {"a": [], "eq": -1, "n": 1}
		main.prog["beute"] = b
	return b[pname]


func aexte_von(pname: String) -> Array:
	return main.prog.get("beute", {}).get(pname, {}).get("a", [])


func finde(pname: String, id: int) -> Dictionary:
	for a in aexte_von(pname):
		if int(a.id) == id:
			return a
	return {}


func axt(pname: String) -> Dictionary:
	var d: Dictionary = main.prog.get("beute", {}).get(pname, {})
	return finde(pname, int(d.get("eq", -1))) if not d.is_empty() else {}


func modell(pname: String) -> int:
	var a := axt(pname)
	return int(a.m) if not a.is_empty() else -1


## Hält der Spieler Opas Axt? Dann schwingt er sie auch dann noch, wenn das Team schon Sägen hat.
func opa_hand(pname: String) -> bool:
	return modell(pname) >= OPA_M


## So viel seltener und dafür stärker schlägt Opas Axt als die Säge (Schaden je Sekunde bleibt gleich)
func langsam(peer: int) -> float:
	return maxf(1.0, OPA_CD / float(main.TOOL_TIERS[main.tool_tier()].cd)) if opa_hand(main._pname(peer)) else 1.0


func trait_von(pname: String, k: String) -> float:
	var a := axt(pname)
	return float(a.get("t", {}).get(k, 0.0)) if not a.is_empty() else 0.0


func art(a: Dictionary) -> Dictionary:
	return ART[M_ART[clampi(int(a.get("m", 2)), 0, M_ART.size() - 1)]]


## Update 200: ab Runde 2 fängt auch die mitgebrachte Axt klein an und wächst mit den Zonen wieder mit. Sonst fiel mit der Axt aus Zone 25 jeder Baum beim ersten Schlag
func zone_jetzt(a: Dictionary) -> int:
	return int(a.z) if main.season < 2 else mini(int(a.z), main.unlocked_zone)


## Host, neue Runde: was Opas Axt sich gemerkt hat, war die Kraft aus Zone 25
func neue_runde() -> void:
	for pn in main.prog.get("beute", {}):
		for a in aexte_von(pn):
			a.erase("k")


## Grundschaden einer Axt: Baum-HP ihrer Zone / ZIEL, mal Seltenheit, Wurf, Art, Schmiede-Stufe und "Scharf"
func axt_dmg(a: Dictionary) -> float:
	if a.is_empty():
		return main.zone_hp_roh(1) / ZIEL * 0.8
	if int(a.m) >= verrueckt.AB:   # Runde 216: genau so stark wie die beste andere
		return float(a.get("k", 0.0)) if a.has("k") else axt_dmg({})
	var z := zone_jetzt(a)
	var roh: float = main.zone_hp_roh(z) / ZIEL * (maxf(opa_kraft, 1.0 - 0.037 * (z - 1)) if int(a.m) >= OPA_M else 1.0) * float(SELTEN[int(a.s)].m) * float(a.w) * float(art(a).dmg) \
		* (1.0 + STUFE * int(a.st)) * (1.0 + float(a.get("t", {}).get("scharf", 0.0)))
	return maxf(roh, float(a.get("k", 0.0)) * float(art(a).cd) * (1.0 + STUFE * int(a.st))) if int(a.m) >= OPA_M else roh


## Host, alle 2 Sekunden: Opas Axt ist immer mindestens so stark wie jede andere, die man hat oder hatte (Adrians Wunsch).
## Sie merkt sich die beste davon in k (tempo_dmg ohne Schmiede-Stufen) und behält ihre eigenen Stufen. Damit das Spiel
## trotzdem etwa 25 Stunden dauert, reißt ihre Wucht nicht mehr so viele Bäume mit um (main.opa_domino).
func opa_lernt(pn: String) -> bool:
	var opa: Dictionary = main.funktionen.opaaxt.axt(pn)
	var neu := false
	for x in aexte_von(pn):
		if opa.is_empty() or int(x.m) >= OPA_M:
			continue
		var stark := tempo_dmg(x)
		var ohne := stark / (1.0 + STUFE * int(x.st))
		if ohne > float(opa.get("k", 0.0)):
			opa["k"] = ohne
			neu = true
		if stark > tempo_dmg(opa) * 1.0001:
			opa["st"] = int(x.st)
			neu = true
	return neu


## Schaden je Zeit einer Axt, mit allem, was sie beim Hacken schneller oder härter macht
func tempo_dmg(a: Dictionary) -> float:
	var t: Dictionary = a.get("t", {})
	return axt_dmg(a) / float(art(a).cd) / (1.0 - float(t.get("flink", 0.0))) * (1.2 if t.has("funken") else 1.0)


func dmg(peer: int) -> float:
	return axt_dmg(axt(main._pname(peer))) * langsam(peer)


func cd_mult(peer: int) -> float:
	var a := axt(main._pname(peer))
	return (float(art(a).cd) if not a.is_empty() else 1.0) * (1.0 - float(a.get("t", {}).get("flink", 0.0))) * langsam(peer)


func krit_add(peer: int) -> float:
	return trait_von(main._pname(peer), "wucht")


func geld_mult(peer: int) -> float:
	return 1.0 + trait_von(main._pname(peer), "haendler")


## Host, pro Schlag: Funken (jeder 5. Schlag doppelt) und Riesen-Bonus an dicken Bäumen
func schlag_mult(peer: int, dick: bool) -> float:
	var pn: String = main._pname(peer)
	var f := 1.0 + (trait_von(pn, "riese") if dick else 0.0)
	if main.wunder_wach(23) and main.is_night():
		f *= 1.1
	if trait_von(pn, "funken") > 0.0:
		schlaege[peer] = int(schlaege.get(peer, 0)) + 1
		if int(schlaege[peer]) % 5 == 0:
			f *= 2.0
	return f


func name_von(a: Dictionary) -> String:
	if int(a.m) >= verrueckt.AB:
		return str(verrueckt.LISTE[int(a.m) - verrueckt.AB][0])
	if int(a.m) >= OPA_M:
		return str(main.funktionen.opaaxt.ST[int(a.m) - OPA_M].n) + ("  +%d" % int(a.st) if int(a.st) > 0 else "")
	if a.has("e"):  # Update 163: besondere Axt, der Name sagt schon alles
		return str(main.aexte.SAMMEL[int(a.m)].n) + ("  +%d" % int(a.st) if int(a.st) > 0 else "")
	var bester := ""
	var bw := -1.0
	for k in a.get("t", {}):
		var rel: float = (float(a.t[k]) - TRAITS[k].lo) / maxf(0.001, TRAITS[k].hi - TRAITS[k].lo) + (1.0 if TRAITS[k].lo == TRAITS[k].hi else 0.0)
		if rel > bw:
			bw = rel
			bester = k
	var basis: String = main.aexte.SAMMEL[int(a.m)].n
	return basis + ((" " + TRAITS[bester].a) if bester != "" else "") + ("  +%d" % int(a.st) if int(a.st) > 0 else "")


func trait_text(k: String, v: float) -> String:
	var f: String = TRAITS[k].f
	if not f.contains("%"):
		return f
	if f.contains("%.1f"):
		return f % v
	return f % int(round(v * 100.0))


## Wertung zum Vergleichen (Schaden je Sekunde plus etwas für Eigenschaften)
func wert(a: Dictionary) -> float:
	return axt_dmg(a) / float(art(a).cd) * (1.0 + 0.04 * a.get("t", {}).size())


# ---------------------------------------------------------------- Host: würfeln und geben

func wurf(z: int, s_min := 0, glueck := 0.0) -> Dictionary:
	var sum := 0.0
	for i in range(s_min, SELTEN.size()):
		sum += float(SELTEN[i].w) * (1.0 + glueck * i * 0.5)
	var r := randf() * sum
	var s := s_min
	for i in range(s_min, SELTEN.size()):
		r -= float(SELTEN[i].w) * (1.0 + glueck * i * 0.5)
		if r <= 0.0:
			s = i
			break
	return _sonder({"id": 0, "m": SONDER.keys()[randi() % SONDER.size()], "s": s, "z": clampi(z, 1, main.MAX_ZONE), "st": 0,
		"w": snappedf(randf_range(0.92, 1.08), 0.01), "t": {}, "e": 1})


## Update 163: die eine Sache, die diese Axt kann, je seltener der Fund, desto stärker
func _sonder(a: Dictionary) -> Dictionary:
	var k: String = SONDER[int(a.m)]
	a["t"] = {k: snappedf(lerpf(TRAITS[k].lo, TRAITS[k].hi, 0.5 + 0.125 * int(a.s)), 0.01)}
	return a


func _eigenschaften(a: Dictionary) -> void:
	var keys := WUERFEL.duplicate()
	keys.shuffle()
	var t := {}
	for i in int(SELTEN[int(a.s)].t):
		var k: String = keys[i]
		var lo: float = TRAITS[k].lo
		var hi: float = TRAITS[k].hi
		var v := lerpf(lo, hi, clampf(randf() * 0.75 + int(a.s) * 0.07, 0.0, 1.0))
		t[k] = snappedf(v, 0.01)
	a["t"] = t


## Host: Axt ins Gepäck. Volles Gepäck -> die schwächste nicht ausgerüstete Axt wird zu Splittern.
func geben(peer: int, a: Dictionary, pos: Vector3, quelle: String, still := false) -> void:
	if not multiplayer.is_server():
		return
	var pn: String = main._pname(peer)
	var d := daten(pn)
	if not still and main.bauwerk and main.bauwerk.wett:
		main.bauwerk.wett.team_add("axt", 1.0)  # Update 117: Wochen-Ziel "Äxte finden"
	a["id"] = int(d.n)
	d["n"] = int(d.n) + 1
	if a.has("e"):  # Update 163: jede besondere Axt gibt es einmal, ein zweiter Fund macht sie besser
		for alt in d.a:
			if alt.has("e") and int(alt.m) == int(a.m):
				_nochmal(peer, d, alt, a, pos, quelle, still)
				return
	var liste: Array = d.a
	liste.append(a)
	if liste.filter(func(x): return int(x.m) < OPA_M).size() > MAX_AEXTE - 1:
		var schwach := -1
		for i in liste.size():
			if int(liste[i].id) != int(d.eq) and int(liste[i].m) < OPA_M and (schwach < 0 or wert(liste[i]) < wert(liste[schwach])):
				schwach = i
		var weg: Dictionary = liste[schwach]
		liste.remove_at(schwach)
		main._give(peer, "splitter", int(SELTEN[int(weg.s)].spl))
	if int(d.eq) < 0 or finde(pn, int(d.eq)).is_empty() or (quelle == "start"):
		d["eq"] = int(a.id)
	main._send_team(0, "")
	if not still:
		beute_fx.rpc(pn, a, pos, quelle)
	if quelle == "verrueckt":
		main._tell(peer, "Deine neue Axt: %s. %s" % [name_von(a), verrueckt.LISTE[int(a.m) - verrueckt.AB][1]])


## Host: diese Axt hat man schon. Die bessere bleibt (am selben Platz, also auch in der Hand), die andere wird zu Splittern.
func _nochmal(peer: int, d: Dictionary, alt: Dictionary, a: Dictionary, pos: Vector3, quelle: String, still: bool) -> void:
	var besser := wert(a) > wert(alt)
	main._give(peer, "splitter", int(SELTEN[int((alt if besser else a).s)].spl))
	if besser:
		a["id"] = int(alt.id)
		(d.a as Array)[(d.a as Array).find(alt)] = a
	elif not still:
		main._tell(peer, "Deine Axt %s ist schon stärker. Aus dem Fund werden Axtsplitter." % name_von(alt))
	main._send_team(0, "")
	if besser and not still:
		beute_fx.rpc(main._pname(peer), a, pos, quelle)


@rpc("authority", "call_local", "reliable")
func beute_fx(pn: String, a: Dictionary, pos: Vector3, quelle: String) -> void:
	_staender_auffrischen()
	if headless:
		return
	var s := int(a.s)
	var c: Color = SELTEN[s].c
	main.float_text(pos + Vector3(0, 3.2, 0), "%s: %s" % [SELTEN[s].n, name_von(a)], c, 54 + s * 8)
	main.play_sfx("klingel" if s >= 2 else "buy", pos, -4.0 + s, 0.9 + s * 0.06)
	_axt_aufsteigen(pos, a, c, pn)
	if main.local_player and main.local_player.player_name == pn:
		main.show_banner(("NEUE AXT!" if s < 3 else ("EPISCHE AXT!" if s == 3 else "LEGENDÄRE AXT!")),
			"%s  (%s, %s)  ·  Deine Beuteäxte hängen am Axtständer" % [name_von(a), SELTEN[s].n, ART[M_ART[int(a.m)]].n])


## Die Axt steigt drehend aus dem Baum auf, mit Lichtsäule in Seltenheitsfarbe
func _axt_aufsteigen(pos: Vector3, a: Dictionary, c: Color, pn := "") -> void:
	var n := Node3D.new()
	main.add_child(n)
	n.global_position = pos + Vector3(0, 1.0, 0)
	var mi := MeshInstance3D.new()
	mi.mesh = main.aexte.mesh(int(a.m), pn)
	mi.scale = Vector3.ONE * 1.6
	n.add_child(mi)
	var saeule := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.25
	cm.bottom_radius = 0.5
	cm.height = 8.0
	saeule.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(c.r, c.g, c.b, 0.35)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	saeule.material_override = mat
	saeule.position.y = 3.0
	n.add_child(saeule)
	var tw := n.create_tween().set_parallel(true)
	tw.tween_property(n, "position:y", n.position.y + 2.2, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "rotation:y", TAU * 3.0, 2.4)
	tw.tween_property(mat, "albedo_color:a", 0.0, 2.6).set_delay(0.6)
	tw.chain().tween_callback(n.queue_free)


func on_fell(sender: int, idx: int) -> void:
	if not multiplayer.is_server() or main.t_zone[idx] <= 0:
		return
	var pn: String = main._pname(sender)
	if main.anfang:
		main.anfang.dick(sender, idx)  # Update 158: nach dem ersten dicken Baum kommt Opa
		main.funktionen.opaaxt.gefaellt(sender, idx)
	var axt_da := axt(pn)
	if axt_da.has("e") and SPASS.has(int(axt_da.m)) or int(axt_da.get("m", 0)) >= verrueckt.AB:
		spass_fx.rpc(int(axt_da.m), main.tree_pos(idx))
	if randf() < CHANCE * (1.0 + trait_von(pn, "glueck")) * (1.5 if main.wunder_wach(25) else 1.0):
		geben(sender, wurf(main.tree_zone(idx), 0, trait_von(pn, "glueck")), main.tree_pos(idx), "baum")


@rpc("authority", "call_local", "unreliable")
func spass_fx(m: int, pos: Vector3) -> void:
	if headless or main.local_player == null or main.local_player.global_position.distance_to(pos) > 40.0:
		return
	if m >= verrueckt.AB:
		verrueckt.gefallen(m, pos)
		return
	var sp: Array = SPASS[m]
	main.play_sfx(sp[1], pos, -5.0, sp[2] * randf_range(0.92, 1.08))
	if sp[3] == "":
		main.chips(pos + Vector3(0, 1.6, 0), sp[4], 16)
	else:
		main.faehig.wolke(sp[3], pos + Vector3(0, 1.2, 0), 8, 0.6, 5.0, sp[4], 1.0 if sp[3] == "DampfWolke" else -11.0)


## Besondere Bäume: Boss ab Gut, Wächter und Ent ab Selten, Mega ab Episch (Wächter-Zone = die Zone dahinter)
func on_special(kind: String, sender: int, pos: Vector3) -> void:
	var s_min: int = {"boss": 1, "waechter": 2, "ent": 2, "mega": 3}.get(kind, -1)
	if s_min < 0:
		return
	var z: int = main.unlocked_zone  # Update 115: Wächter-Axt aus der eigenen Zone, sonst fallen die alten Bäume gleich mit 3 Schlägen
	main.funktionen.opaaxt.riese(sender, kind)
	geben(sender, wurf(z, s_min, trait_von(main._pname(sender), "glueck")), pos, kind)


## Update 158: Opa verschenkt seine Axt, Stufe 1 (Stufe 2 bis 5: opaaxt.gd). Sie kommt nur gleich in die Hand, wenn sie nicht schwächer ist.
func opas_axt(peer: int) -> void:
	var pn: String = main._pname(peer)
	var vorher := axt(pn)
	geben(peer, {"id": 0, "m": OPA_M, "s": 2, "z": main.unlocked_zone, "st": 0, "w": 1.08, "t": {"riese": 0.4, "wucht": 0.4}}, Vector3.ZERO, "opa", true)
	var neu: Dictionary = aexte_von(pn)[-1]
	if vorher.is_empty() or wert(neu) >= wert(vorher):
		daten(pn)["eq"] = int(neu.id)
		main._send_team(0, "")


## Update 214: die beste Axt, die ein Gast geschenkt bekommt. Sie hängt nur am Stand der Welt: höchstens aus der offenen Zone, höchstens "Selten"
## mit drei Schmiede-Stufen, und nie stärker als die Axt, die der Gastgeber gerade in der Hand hat. {} = selbst die einfachste wäre zu stark
func gast_axt() -> Dictionary:
	var grenze := tempo_dmg(axt(main._pname(1)))
	var beste := {}
	for z in range(main.unlocked_zone, 0, -1):
		for s in 3:
			for st in 4:
				var a := {"id": 0, "m": 2, "s": s, "z": z, "st": st, "w": 1.0, "t": {"harz": 1.0}, "gast": 1}
				if tempo_dmg(a) <= grenze and (beste.is_empty() or tempo_dmg(a) > tempo_dmg(beste)):
					beste = a
		if not beste.is_empty():
			return beste
	return beste


## Host: ein Gast ist da. Reicht keine seiner Äxte, bekommt er die Gast-Axt. Es gibt sie je Spieler genau einmal: wer später wiederkommt und
## wieder zurückliegt, dessen Gast-Axt wird besser. Zweimal beitreten bringt also nichts, und zerlegen kann man sie nicht.
func mithalten(peer: int) -> void:
	var a := gast_axt()
	var pn: String = main._pname(peer)
	if a.is_empty() or main.unlocked_zone < 2 or aexte_von(pn).any(func(x): return tempo_dmg(x) >= tempo_dmg(a) * 0.98):
		return
	var alt: Array = aexte_von(pn).filter(func(x): return x.has("gast"))
	if alt.is_empty():
		geben(peer, a, Vector3.ZERO, "gast", true)
	else:
		a["id"] = int(alt[0].id)
		var l: Array = daten(pn).a
		l[l.find(alt[0])] = a
	daten(pn)["eq"] = int(a.id)
	main._send_team(0, "")
	var satz: String = "Von %s für dich: eine gute Axt für Zone %d!" % [main._pname(1), int(a.z)] if alt.is_empty() else "Deine Leihaxt wurde frisch geschliffen. Sie passt jetzt zu Zone %d." % int(a.z)
	await get_tree().create_timer(8.0).timeout   # erst ist das Ladebild weg
	if main.in_game and main._player(peer):
		main._tell(peer, satz)


## Alle 5 Level: jeder Spieler bekommt eine Axt (ab Gut)
func level_kiste(lv: int) -> void:
	for pl in main.players_node.get_children():
		geben(pl.peer_id, wurf(main.unlocked_zone, 1), pl.global_position, "level %d" % lv)


func truhe(sender: int, pos: Vector3, s_min := 1) -> void:
	geben(sender, wurf(main.unlocked_zone, s_min), pos, "truhe")


## Host: wer noch keine Axt hat, bekommt eine gewöhnliche Start-Axt seiner Zone (alte Spielstände ebenso)
func _process(delta: float) -> void:
	if takt_id >= 0 and main.overlay_kind == "beute":
		takt_t += delta
		_takt_layout()
	if not main.in_game or not main.players_node:
		return
	if multiplayer.multiplayer_peer and multiplayer.is_server():
		starter_t -= delta
		if starter_t <= 0.0:
			starter_t = 2.0
			for pl in main.players_node.get_children():
				if pl.peer_id != 1 and pl.bekannt() and pl.player_name != "" and not geprueft.has(pl.peer_id):
					geprueft[pl.peer_id] = true
					mithalten(pl.peer_id)
				if pl.bekannt() and aexte_von(pl.player_name).is_empty() and pl.player_name != "":
					var a := wurf(main.unlocked_zone, 0)
					a.erase("e")
					a["m"] = 2  # Bart-Berta: ausgewogene Axt
					a["s"] = 0
					a["w"] = 1.0
					_eigenschaften(a)
					geben(pl.peer_id, a, pl.global_position, "start", true)
				if pl.bekannt() and pl.player_name != "" and verrueckt.tick(pl.player_name, pl.peer_id):
					main._send_team(0, "")
				if opa_lernt(pl.player_name):
					main._send_team(0, "")
	_staender_pruefen()


# ---------------------------------------------------------------- Host: Schmiede

## Holzwert der Axt-Zone. In einer neuen Runde liegt sie weit vor der offenen Zone, mit dem Geld von heute wären das Milliarden
func _axt_geld(z: int) -> float:
	return main.zone_value(z) / main.geld_s() * main.geld_s(maxi(z, main.unlocked_zone))


func verbessern_preis(a: Dictionary) -> Array:
	var st := int(a.st)
	return [_axt_geld(int(a.z)) * 40.0 * (st + 1) * (1.0 + 0.25 * int(a.s)), st * 2]


func umschmieden_preis(a: Dictionary) -> Array:
	return [_axt_geld(int(a.z)) * 25.0, 3 + int(a.s) * 2]


func _bezahlen(peer: int, p: Array) -> bool:
	var inv: Dictionary = main.inv.get(peer, {})
	if main.money < float(p[0]) or int(inv.get("splitter", 0)) < int(p[1]):
		main._tell(peer, "Dafür fehlt noch etwas: %s Geld und %d Axtsplitter" % [main.fmt(float(p[0])), int(p[1])])
		return false
	main.money -= float(p[0])
	if int(p[1]) > 0:
		inv["splitter"] = int(inv.get("splitter", 0)) - int(p[1])
		main._send_inv(peer)
	return true


@rpc("any_peer", "call_local", "reliable")
func req_ausruesten(id: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var pn: String = main._pname(s)
	if finde(pn, id).is_empty():
		return
	daten(pn)["eq"] = id
	main._send_team(0, "")


@rpc("any_peer", "call_local", "reliable")
func req_zerlegen(id: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var pn: String = main._pname(s)
	var d := daten(pn)
	var a := finde(pn, id)
	if a.is_empty() or int(d.eq) == id:
		return
	if a.has("gast"):
		main._tell(s, "Diese Axt war ein Geschenk. Die zerlegt man nicht.")
		return
	if int(a.m) >= verrueckt.AB:
		main._tell(s, "Diese Axt zerlegt man nicht. Sie ist viel zu lustig.")
		return
	if int(a.m) >= OPA_M:
		main._tell(s, "Opas Axt zerlegt man nicht. Er würde weinen.")
		return
	(d.a as Array).erase(a)
	var n: int = int(SELTEN[int(a.s)].spl) + int(a.st)
	main._give(s, "splitter", n)
	main._send_team(0, "")
	main._tell(s, "%s zerlegt: +%d Axtsplitter" % [name_von(a), n])


@rpc("any_peer", "call_local", "reliable")
func req_umschmieden(id: int) -> void:
	if not multiplayer.is_server():
		return
	var s: int = main._sender()
	var a := finde(main._pname(s), id)
	if a.is_empty() or a.has("e") or int(a.m) >= OPA_M or not _bezahlen(s, umschmieden_preis(a)):
		return
	_eigenschaften(a)
	main._send_team(0, "")
	main.craft_anim.rpc_id(s, "Tool%d" % main.tool_m(main.tool_tier()), "Umgeschmiedet: " + name_von(a), "schmieden")


## score 0..1 aus dem Takt: ab 0.85 kostet es nur die Hälfte Splitter, unter 0.4 gibt es nur +0 (Geld weg)
@rpc("any_peer", "call_local", "reliable")
func req_verbessern(id: int, score: float) -> void:
	if not multiplayer.is_server() or not is_finite(score):
		return
	var s: int = main._sender()
	var a := finde(main._pname(s), id)
	if a.is_empty() or int(a.st) >= MAX_ST or int(a.m) >= verrueckt.AB:
		return
	var p := verbessern_preis(a)
	if clampf(score, 0.0, 1.0) >= 0.85:
		p[1] = int(p[1]) / 2
	if not _bezahlen(s, p):
		return
	if score < 0.4:
		main._tell(s, "Der Takt war daneben: die Axt ist gleich geblieben. Nochmal!")
		main._send_team(0, "")
		return
	a["st"] = int(a.st) + 1
	main._send_team(0, "")
	main.craft_anim.rpc_id(s, "Tool%d" % main.tool_m(main.tool_tier()), "%s  (+%d)" % [name_von(a), int(a.st)], "schmieden")


# ---------------------------------------------------------------- Fenster "beute" (Meine Äxte)

func fill() -> void:
	var body: VBoxContainer = main.overlay_body
	var me: String = main.local_player.player_name if main.local_player else ""
	var liste: Array = aexte_von(me)
	main.overlay_title.text = "BEUTEÄXTE  %d / %d" % [liste.filter(func(x): return x.has("e") or int(x.m) >= verrueckt.AB).size(), SONDER.size() + verrueckt.N]
	if takt_id >= 0 and not finde(me, takt_id).is_empty():
		_fill_takt(body, finde(me, takt_id))
		return
	takt_id = -1
	var eq := axt(me)
	var sortiert := liste.duplicate()
	sortiert.sort_custom(func(x, y): return wert(x) > wert(y))
	if tab_wahl < 0 or finde(me, tab_wahl).is_empty():
		tab_wahl = int(eq.get("id", -1))
	if liste.is_empty():
		main.guistil.kachel(body, "tool0", main.guistil.GOLD, "Noch keine Axt gefunden", "Beim Bäumefällen fällt manchmal eine heraus.", [], "card_off")
		return
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	body.add_child(hb)
	var grid: GridContainer = main.guistil.raster(hb, 3)
	for a in sortiert:
		var an := int(a.id) == tab_wahl
		var inhand := int(a.id) == int(eq.get("id", -1))
		var b := Button.new()
		b.custom_minimum_size = Vector2(124, 112)
		b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		b.icon = main.icon_tex("sa_%d" % int(a.m))
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.text = "In der Hand" if inhand else SELTEN[int(a.s)].n
		b.add_theme_font_size_override("font_size", 16)
		main.guistil.papier_knopf(b, "card_max" if an else "card", SELTEN[int(a.s)].c.darkened(0.25), 6.0 if an else 4.0)
		var aid := int(a.id)
		b.pressed.connect(func():
			tab_wahl = aid
			main._fill_overlay())
		grid.add_child(b)
	for m in SONDER:  # Update 163: was es noch zu finden gibt, nur als dunkler Umriss
		if not liste.any(func(x): return x.has("e") and int(x.m) == m):
			var u := Button.new()
			u.custom_minimum_size = Vector2(124, 112)
			u.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			u.icon = main.icon_tex("sa_%d" % m)
			u.expand_icon = true
			u.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			u.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			u.text = "Fehlt noch"
			u.disabled = true
			u.add_theme_color_override("icon_disabled_color", Color(0.12, 0.08, 0.05, 0.8))
			u.add_theme_font_size_override("font_size", 16)
			main.guistil.papier_knopf(u, "card_off")
			grid.add_child(u)
	for i in verrueckt.N:  # Runde 216: die verrückten, mit einem Tipp, woher man sie bekommt
		if not liste.any(func(x): return int(x.m) == verrueckt.AB + i):
			var u := Button.new()
			u.custom_minimum_size = Vector2(124, 112)
			u.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			u.icon = main.icon_tex("sa_%d" % (verrueckt.AB + i))
			u.expand_icon = true
			u.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			u.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			u.text = "Verrückt"
			u.add_theme_color_override("icon_normal_color", Color(0.12, 0.08, 0.05, 0.8))
			u.add_theme_color_override("icon_hover_color", Color(0.3, 0.2, 0.1, 0.9))
			u.add_theme_font_size_override("font_size", 16)
			u.tooltip_text = verrueckt.LISTE[i][5]
			u.pressed.connect(func(): main.notify_local(tr("So bekommst du diese Axt:") + " " + tr(verrueckt.LISTE[i][5])))
			main.guistil.papier_knopf(u, "card_off")
			grid.add_child(u)
	var w := finde(me, tab_wahl)
	if not w.is_empty():
		_karte(hb, w, eq)


func _karte(parent: Node, a: Dictionary, eq: Dictionary) -> void:
	var g: Node = main.guistil
	var v: VBoxContainer = g.blatt(parent)
	v.custom_minimum_size.x = 400
	g._label(v, name_von(a), 23, SELTEN[int(a.s)].c.darkened(0.45), true)
	var ar := art(a)
	var aid := int(a.id)
	var ist_eq := not eq.is_empty() and int(eq.id) == aid
	var z := "%s aus Zone %d, Stufe %d / %d\nKraft: [b]%s[/b]" % [ar.n, int(a.z), int(a.st), MAX_ST, main.fmt(tempo_dmg(a))]
	if not eq.is_empty() and not ist_eq:
		var dif := int(round((tempo_dmg(a) / maxf(1.0, tempo_dmg(eq)) - 1.0) * 100.0))
		z += "  [color=%s][b](%+d %%)[/b][/color]" % ["#2f7a1f" if dif >= 0 else "#9a3b1e", dif]
	if zone_jetzt(a) < int(a.z):
		z += "\n• " + tr("In dieser Runde wächst sie mit euren Zonen wieder mit. Gerade wirkt sie wie aus Zone %d.") % zone_jetzt(a)
	for k in a.get("t", {}):
		z += "\n• " + trait_text(k, float(a.t[k]))
	if a.has("e") and SPASS.has(int(a.m)):
		z += "\n• " + tr(SPASS[int(a.m)][0])
	elif int(a.m) >= verrueckt.AB:
		z = tr("Verrückte Axt") + "\n" + tr("Kraft:") + " [b]%s[/b]\n• " % main.fmt(tempo_dmg(a)) + tr(verrueckt.LISTE[int(a.m) - verrueckt.AB][1]) + "\n• " + tr("Sie ist immer genau so stark wie deine beste andere Axt.")
	elif int(a.m) >= OPA_M:
		z += "\n• " + tr("Sie ist immer mindestens so stark wie deine beste gefundene Axt.")
		if main.funktionen.opaaxt.hilft(main._pname(main._my_id()), "erz"):
			z += "\n• " + tr("Erz bricht doppelt so schnell, auch wenn sie im Rucksack bleibt.")
	var bz := int(main.unlocked_zone)
	z += "\nBaum in Zone %d: etwa %d Schläge" % [bz, int(ceil(main.baum_hp(bz) / maxf(1.0, axt_dmg(a) * main.tool_faktor(main.tool_level) * main.perm_dmg_mult())))]
	g.absatz(v, z)
	g.knopf(v, "In der Hand" if ist_eq else "In die Hand", not ist_eq, func(): req_ausruesten.rpc_id(1, aid))
	var da := int(main.my_inv.get("splitter", 0))
	g.absatz(v, "Du hast [b]%d Axtsplitter[/b]." % da)
	if int(a.st) < MAX_ST and int(a.m) < verrueckt.AB:
		var vp := verbessern_preis(a)
		g.knopf(v, "Stärker machen: %d Splitter" % int(vp[1]) if int(vp[1]) > 0 else "Stärker machen", da >= int(vp[1]), func():
			takt_id = aid
			takt_hits = []
			takt_t = 0.0
			main._fill_overlay(), float(vp[0]))
	if a.has("e"):
		g.absatz(v, "Findest du sie noch einmal, wird sie besser.")
	var up := umschmieden_preis(a)
	if not a.has("e") and int(a.m) < OPA_M and not main.PLATTFORM.harmlos():   # Bezahlen für ein zufälliges Ergebnis gibt es auf Steam nicht (betrifft nur alte Äxte)
		g.knopf(v, "Neu auswürfeln: %d Splitter" % int(up[1]), da >= int(up[1]), func(): req_umschmieden.rpc_id(1, aid), float(up[0]))
	if int(a.m) < OPA_M:
		g.knopf(v, "Zerlegen: +%d Splitter" % (int(SELTEN[int(a.s)].spl) + int(a.st)), not ist_eq, func(): req_zerlegen.rpc_id(1, aid)).theme_type_variation = "GhostButton"
	for b in v.get_children():
		if b is Button:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


const TAKT_HITS := 5


func _fill_takt(body: VBoxContainer, a: Dictionary) -> void:
	main.guistil.kachel(body, "sa_%d" % int(a.m), main.guistil.GOLD, "Schlag %d von %d" % [takt_hits.size() + 1, TAKT_HITS], "Klick auf SCHLAG (oder Leertaste), wenn der Strich im [color=#2f7a1f][b]grünen Feld[/b][/color] ist.\nSehr gut im Takt: nur halb so viele Splitter.", [])
	var v: VBoxContainer = main.guistil.blatt(body)
	takt_bar = Control.new()
	takt_bar.custom_minimum_size = Vector2(620, 46)
	takt_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var bg := ColorRect.new()
	bg.color = Color(0.2, 0.12, 0.06)
	bg.size = Vector2(620, 46)
	takt_bar.add_child(bg)
	takt_feld = ColorRect.new()
	takt_feld.color = Color(0.3, 0.8, 0.3, 0.85)
	takt_bar.add_child(takt_feld)
	takt_nadel = ColorRect.new()
	takt_nadel.color = Color(1, 0.85, 0.3)
	takt_nadel.size = Vector2(10, 46)
	takt_bar.add_child(takt_nadel)
	v.add_child(takt_bar)
	main.guistil.treffer(v, takt_hits, TAKT_HITS)
	main.guistil.knopf(v, "SCHLAG!", true, takt_schlag).custom_minimum_size = Vector2(300, 60)
	main.guistil.knopf(v, "Abbrechen", true, func():
		takt_id = -1
		main._fill_overlay()).theme_type_variation = "GhostButton"
	_takt_layout()


func _takt_layout() -> void:
	if not is_instance_valid(takt_bar):
		return
	var w := 150.0 - takt_hits.size() * 18.0
	takt_feld.position = Vector2(310.0 - w / 2.0, 0)
	takt_feld.size = Vector2(w, 46)
	takt_nadel.position = Vector2(310.0 + sin(takt_t * (2.4 + takt_hits.size() * 0.35)) * 300.0 - 5.0, 0)


func takt_schlag() -> void:
	if takt_id < 0 or not is_instance_valid(takt_nadel):
		return
	var w := 150.0 - takt_hits.size() * 18.0
	var x := takt_nadel.position.x + 5.0
	var score := clampf(1.0 - absf(x - 310.0) / (w / 2.0 + 60.0), 0.0, 1.0)
	takt_hits.append(score)
	main.play_sfx("holzblock", null, 2.0, 0.6 + score * 0.5)
	if takt_hits.size() >= TAKT_HITS:
		var avg := 0.0
		for h in takt_hits:
			avg += h
		req_verbessern.rpc_id(1, takt_id, avg / TAKT_HITS)
		takt_id = -1
	main._fill_overlay()


func _unhandled_key_input(event: InputEvent) -> void:
	if takt_id >= 0 and main.overlay_kind == "beute" and event.pressed and not event.echo and event.physical_keycode == KEY_SPACE:
		takt_schlag()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- Axt-Ständer an der Schmiede

func bauen() -> void:
	verrueckt.main = main
	verrueckt.name = "VerrueckteAexte"
	add_child(verrueckt)
	verrueckt.x217.main = main
	verrueckt.x217.name = "Aexte217"
	verrueckt.add_child(verrueckt.x217)
	staender = Node3D.new()
	staender.name = "AxtStaender"
	main.add_child(staender)
	var holz := MeshInstance3D.new()  # art/werkviertel.py
	holz.mesh = main.glb_mesh("res://models/werkviertel.glb", "AxtStaenderHolz")
	staender.add_child(holz)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.5, 2.0, 0.5)
	cs.shape = bs
	cs.position.y = 1.0
	body.add_child(cs)
	staender.add_child(body)
	var lbl: Label3D = main._label("Axtständer", Vector3(0, 2.35, 0), staender, 30)
	lbl.add_to_group("wname")
	main.lager_platz.call_deferred(staender, PLATZ, true)  # sofort an seinen Platz in der Halle, nicht erst nach 15 s
	get_tree().create_timer(15.0).timeout.connect(_platz)


func _platz() -> void:
	if not is_instance_valid(staender) or not main.station_pos.has("schmiede"):
		return
	main.lager_suche(staender, PLATZ, main.station_pos["schmiede"], [7.0, 8.5, 10.0, 12.0])
	staender_sig = ""


func _staender_pruefen() -> void:
	if headless or not is_instance_valid(staender) or not main.local_player:
		return
	var me: String = main.local_player.player_name
	var sig := str(aexte_von(me).size()) + "/" + str(int(main.prog.get("beute", {}).get(me, {}).get("eq", -1)))
	for a in aexte_von(me):
		sig += ",%d.%d" % [int(a.m), int(a.s)]
	if sig != staender_sig:
		staender_sig = sig
		_staender_auffrischen()


## Hängt die (bis zu 8 besten) Äxte des eigenen Spielers an den Ständer, in Reihen, mit kleinem Farb-Licht der Seltenheit
func _staender_auffrischen() -> void:
	if headless or not is_instance_valid(staender) or not main.local_player:
		return
	for c in staender.get_children():
		if c.has_meta("axt"):
			c.queue_free()
	var liste := aexte_von(main.local_player.player_name).duplicate()
	liste.sort_custom(func(x, y): return wert(x) > wert(y))
	for i in mini(liste.size(), 8):
		var a: Dictionary = liste[i]
		var mi := MeshInstance3D.new()
		mi.mesh = main.aexte.mesh(int(a.m), main.local_player.player_name if main.local_player else "")
		mi.set_meta("axt", true)
		mi.position = Vector3(-0.9 + (i % 4) * 0.6, 1.78 - (i / 4) * 0.9 - 0.45, 0.1)
		mi.rotation = Vector3(0, -PI / 2.0, 0)
		staender.add_child(mi)
		if int(a.s) >= 2:
			var gl := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.4, 0.06)
			gl.mesh = q
			var gm := StandardMaterial3D.new()
			gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			gm.albedo_color = SELTEN[int(a.s)].c
			gl.material_override = gm
			gl.set_meta("axt", true)
			gl.position = mi.position + Vector3(0, -0.4, 0.09)
			staender.add_child(gl)


func target(pos: Vector3) -> Array:
	if is_instance_valid(staender) and main._flat(pos).distance_to(main._flat(staender.global_position)) < 3.0:
		return ["beute"]
	return []


func prompt(_t: Array) -> String:
	return "[E] Beuteäxte ansehen"


func use(_t: Array) -> void:
	main.open_overlay("beute")


# ---------------------------------------------------------------- Selbsttest

func selbsttest(peer: int) -> String:
	var pn: String = main._pname(peer)
	var a := wurf(3, 0)
	a["s"] = 0
	a["w"] = 1.0
	a["m"] = 2
	a["st"] = 0
	a["t"] = {}
	var hits: float = main.zone_hp_roh(3) / axt_dmg(a)
	if absf(hits - ZIEL) > 0.01:
		return "ziel %.2f" % hits
	var opa := {"id": 0, "m": OPA_M, "s": 0, "z": 1, "st": 0, "w": 1.0, "t": {}}
	var gut := {"id": 0, "m": 14, "s": 4, "z": 9, "st": MAX_ST, "w": 1.08, "t": {"funken": 1.0, "flink": 0.1}, "e": 1}
	var gepaeck: Array = daten(pn).a
	daten(pn)["a"] = [gut, opa]
	var schwach := ""  # nie schwächer als irgendeine Axt, die man finden oder schmieden kann, auch wenn man die danach zerlegt
	for z in range(1, main.MAX_ZONE + 1):
		for m in OPA_M:
			for t in [{}, {"flink": 0.1, "funken": 1.0, "scharf": 0.2}]:
				gut = {"id": 0, "m": m, "s": 4, "z": z, "st": MAX_ST, "w": 1.08, "t": t}
				opa = {"id": 1, "m": OPA_M, "s": 2, "z": 1, "st": 0, "w": 1.0, "t": {}}
				daten(pn)["a"] = [gut, opa]
				opa_lernt(pn)
				daten(pn)["a"] = [opa]
				if tempo_dmg(opa) < tempo_dmg(gut) * 0.999:
					schwach += " %d/%d" % [z, m]
	var hilft0: bool = main.funktionen.opaaxt.hilft(pn, "erz")
	opa.m = OPA_M + 2
	var hilft2: bool = main.funktionen.opaaxt.hilft(pn, "erz")
	daten(pn)["a"] = gepaeck
	var irre: Array = verrueckt.selbsttest()
	if not irre.is_empty():
		return str(irre)
	if schwach != "" or hilft0 or not hilft2 or SPASS.keys() != SONDER.keys():
		return "Opas Axt: schwächer%s, hilft %s %s" % [schwach, hilft0, hilft2]
	var n0 := aexte_von(pn).size()
	geben(peer, a, Vector3.ZERO, "test", true)
	if aexte_von(pn).size() != n0 + 1:
		return "geben"
	var id := int(aexte_von(pn)[-1].id)
	req_ausruesten(id)
	if int(axt(pn).get("id", -2)) != id:
		return "ausruesten"
	for i in 50:
		var r := wurf(5, 2)
		if int(r.s) < 2 or (r.t as Dictionary).keys() != [SONDER[int(r.m)]]:
			return "wurf"
	var e1 := _sonder({"id": 0, "m": 4, "s": 1, "z": 2, "st": 0, "w": 1.0, "t": {}, "e": 1})
	var e2 := _sonder({"id": 0, "m": 4, "s": 2, "z": 9, "st": 0, "w": 1.0, "t": {}, "e": 1})
	geben(peer, e1, Vector3.ZERO, "test", true)
	var viele := aexte_von(pn).size()
	geben(peer, e2, Vector3.ZERO, "test", true)  # noch einmal gefunden: dieselbe Axt, jetzt besser
	geben(peer, e1.duplicate(true), Vector3.ZERO, "test", true)
	var riesen := aexte_von(pn).filter(func(x): return x.has("e") and int(x.m) == 4)
	if aexte_von(pn).size() != viele or riesen.size() != 1 or int(riesen[0].z) < 9:
		return "nochmal gefunden"
	var m0: float = main.money
	main.money = 1.0e12
	main._give(peer, "splitter", 50)
	req_verbessern(id, 0.9)
	if int(finde(pn, id).st) != 1:
		return "verbessern"
	req_umschmieden(id)
	var b := {"id": 0, "m": 3, "s": 0, "z": 3, "st": 0, "w": 1.0, "t": {}}
	geben(peer, b, Vector3.ZERO, "test", true)
	var bid := int(aexte_von(pn)[-1].id)
	req_zerlegen(bid)
	if not finde(pn, bid).is_empty():
		return "zerlegen"
	main.money = m0
	return ""
