extends RefCounted
## Update 225: die Weltkarte zeichnet sich beim Öffnen selbst, vom Camp nach außen, mit einer Feder. Dazu Opas freche Notizen am Rand.
## Notizen stehen nur in Zonen, die schon offen sind, und verraten nie, wo etwas versteckt ist. Gerufen aus karte.gd.

const LANG_S := 2.4       # das erste Mal, und wenn eine Zone dazugekommen ist
const KURZ_S := 0.8
const MAX_NOTIZEN := 7
const AB_BREIT := 9.0      # schmalere Ringe (in Punkten) bekommen keine Notiz
const ROT := Color(0.62, 0.16, 0.08)
const NOTIZ := ["", "", "Vorsicht, Zapfen von oben!", "Farn. Farn. Noch mehr Farn.", "Hier hüpft sogar die Axt.", "Bananen nachzählen! Affen!", "Feines Holz. Nicht kleckern!", "Irgendwo hier. Glaub ich.",
	"Hatschi!", "Klingt gut, wenn es fällt.", "Stiefel weg. Beide.", "Hier hängt noch meine Mütze.", "Dunkel. Sehr dunkel. Aua!", "Pandas: null. Bambus: zu viel.", "Laub harken? Ohne mich.",
	"Nasse Socken, Teil zwei.", "Barfuß ist keine gute Idee.", "Frisch gefegt. War gelogen.", "Finger weg! Na gut, einen.", "Die Pilze leuchten. Ich nicht.", "Leiter mitnehmen. Eine lange!",
	"Pssst. Hier ist es schön.", "Alles meins! Na gut, unseres.", "Stern angefasst. Heiß!", "Sonnenbrille nicht vergessen!", "Uralt. Wie Opas Socken."]
const ZU := "Hier war noch keiner. Außer den Affen."
const CAMP := "Hier wohnst du. Räum mal auf!"
const MEGA := "Der ist auch noch dran!"

var k: Control             # karte.blatt
var karte: Node
var t := 99.0
var dauer := KURZ_S
var zone_war := 0
var notizen := []          # Prüfung: was gerade dasteht


func los(karte_: Node) -> void:
	karte = karte_
	dauer = LANG_S if int(karte.main.unlocked_zone) > zone_war else KURZ_S
	zone_war = karte.main.unlocked_zone
	t = 0.0
	karte.main.play_sfx("papier", null, -4.0, 1.0)


## true = es wird noch gezeichnet, die Karte muss jedes Bild neu malen
func tick(delta: float) -> bool:
	if t > dauer:
		return false
	t += delta
	return true


func text_fuer(z: int) -> String:
	var m: Node = karte.main
	if z == 1:
		var n := int(m.stats.get(m._pname(m._my_id()), {}).get("baeume", 0))
		return m.tr("%d Bäume umgehauen. Der Wald führt Liste.") % n if n > 0 else m.tr("Hier fängt alles an.")
	if z > int(m.unlocked_zone):
		return m.tr(ZU) if z == int(m.unlocked_zone) + 1 else ""
	return m.tr(NOTIZ[z]) if z < NOTIZ.size() else ""


func malen(karte_: Node) -> void:
	karte = karte_
	k = karte.blatt
	var m: Node = karte.main
	notizen = []
	var sc: float = karte._sc()
	for z in range(mini(m.MAX_ZONE, int(m.unlocked_zone) + 1), 0, -1):  # die neueste Zone zuerst
		if (float(m.ZR[z]) - float(m.ZR[z - 1])) * sc < AB_BREIT or notizen.size() >= 3 and sc < 1.0:
			continue
		for i in 5:  # wo schon ein Name steht, rutscht die Notiz im Ring weiter
			var da := notizen.size()
			_am_rand(text_fuer(z), karte._s(m._at_q(-PI / 2.0 + 0.55 + z * 2.1 + i * 1.3, lerpf(m.ZR[z - 1], m.ZR[z], 0.55))), z)
			if notizen.size() > da:
				break
	if karte.zoom >= 5.0:
		_notiz(m.tr(CAMP), karte._s(m.CENTER + Vector3(0, 0, 30)), -0.08)
	_notiz(m.tr(MEGA), karte._s(m.mega_pos()) + Vector2(0, 46), 0.06)
	if t < dauer:
		_zeichnen()


## Die Notiz steht links oder rechts neben der Mitte, damit sie keine Namen im Dorf verdeckt. Ein Strich zeigt auf die Zone
func _am_rand(s: String, q: Vector2, z: int) -> void:
	if s == "":
		return
	var c: Vector2 = karte._s(karte.main.CENTER)
	var b: float = karte.main.font_bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x * 0.5
	var seite := 1.0 if q.x > c.x else -1.0
	var p := Vector2(c.x + seite * maxf(absf(q.x - c.x) + b + 34.0, b + 130.0), q.y + (18.0 if z % 2 else -18.0))
	var da := notizen.size()
	_notiz(s, p, -0.07 if z % 2 else 0.06)
	if notizen.size() > da:
		var von := p - Vector2(seite * (b + 8.0), 0)
		k.draw_line(von, q, Color(ROT, 0.8), 2.0, true)
		k.draw_circle(q, 4.0, ROT)


func _notiz(s: String, p: Vector2, schief: float) -> void:
	if s == "" or notizen.size() >= MAX_NOTIZEN:
		return
	var f: Font = karte.main.font_bold
	var gr := 17
	var b: float = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	var r := Rect2(p - Vector2(b * 0.5 + 6, 16), Vector2(b + 12, 34))
	if r.position.x < 24 or r.end.x > k.size.x - 24 or r.position.y < 76 or r.end.y > k.size.y - 56 or karte.schilder.any(func(o): return o.intersects(r)):
		return
	karte.schilder.append(r)
	notizen.append(s)
	k.draw_set_transform(p, schief)
	k.draw_string_outline(f, Vector2(-b * 0.5, 5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 7, karte.PAPIER)
	k.draw_string(f, Vector2(-b * 0.5, 5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, ROT)
	var strich := PackedVector2Array()  # mit der Hand unterstrichen
	for i in 13:
		strich.append(Vector2(-b * 0.5 + b * i / 12.0, 11.0 + sin(i * 1.9) * 1.3))
	k.draw_polyline(strich, Color(ROT, 0.7), 2.0, true)
	k.draw_set_transform(Vector2.ZERO)


## Was noch nicht gezeichnet ist, liegt unter leerem Papier. Am Rand läuft die Feder herum
func _zeichnen() -> void:
	var c: Vector2 = karte._s(karte.main.CENTER)
	var fern := 0.0
	for e in [Vector2.ZERO, Vector2(k.size.x, 0), Vector2(0, k.size.y), k.size]:
		fern = maxf(fern, c.distance_to(e))
	var u := clampf(t / dauer, 0.0, 1.0)
	var r := fern * u * u * 1.05 + 6.0
	var w := fern + 60.0
	k.draw_arc(c, r + w * 0.5, 0.0, TAU, 96, karte.PAPIER, w)
	var rand := PackedVector2Array()
	for i in 121:
		var a := i * TAU / 120.0
		rand.append(c + Vector2(cos(a), sin(a)) * (r + sin(a * 23.0) * 2.5 + sin(a * 9.0 + 1.0) * 3.0))
	k.draw_polyline(rand, Color(karte.TINTE, 0.75), 3.0, true)
	k.draw_rect(Rect2(Vector2.ZERO, Vector2(k.size.x, 14)), Color(0.08, 0.06, 0.04))
	k.draw_rect(Rect2(0, k.size.y - 14, k.size.x, 14), Color(0.08, 0.06, 0.04))
	k.draw_rect(Rect2(0, 0, 14, k.size.y), Color(0.08, 0.06, 0.04))
	k.draw_rect(Rect2(k.size.x - 14, 0, 14, k.size.y), Color(0.08, 0.06, 0.04))
	var a := -1.2 + u * 9.0
	var p := (c + Vector2(cos(a), sin(a)) * r).clamp(Vector2(40, 90), k.size - Vector2(120, 60))
	p += Vector2(sin(t * 40.0), cos(t * 33.0)) * 2.0
	var feder := PackedVector2Array([p, p + Vector2(16, -30), p + Vector2(34, -74), p + Vector2(62, -108), p + Vector2(66, -72), p + Vector2(48, -42), p + Vector2(24, -18)])
	k.draw_colored_polygon(feder, Color(0.98, 0.96, 0.9))
	feder.append(p)
	k.draw_polyline(feder, karte.TINTE, 2.0, true)
	k.draw_line(p, p + Vector2(56, -96), karte.TINTE, 2.0, true)


func selbsttest(karte_: Node) -> Array:
	karte = karte_
	var f := []
	var m: Node = karte.main
	if NOTIZ.size() != m.MAX_ZONE + 1:
		f.append("karte: %d Notizen für %d Zonen" % [NOTIZ.size() - 1, m.MAX_ZONE])
	if int(m.unlocked_zone) + 2 <= m.MAX_ZONE and text_fuer(int(m.unlocked_zone) + 2) != "":
		f.append("karte: Notiz verrät eine Zone, die noch zu ist")
	return f
