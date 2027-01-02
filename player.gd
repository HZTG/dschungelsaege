extends CharacterBody3D
## Ein Holzfaeller (niedliche Chibi-Figur). Jeder steuert nur seine eigene Figur
## und schickt Position und Hacken an die anderen.

const WALK := 6.5
const SPRINT := 10.5
const JUMP := 5.5
const GRAVITY := 16.0
const HUB_S := 0.15          # so lange hebt einen etwas schneller hoch, als ein Freund springen kann
var hub_t := 0.0
const ANLAUF := 0.05         # so lange bis zum vollen Tempo und wieder zum Stehen (nur am PC, der Finger am Handy ist schon träge genug)
const ANLAUF_LUFT := 0.12    # in der Luft lenkt man etwas weicher
const SPRUNG_S := 0.12       # Leertaste kurz vor der Landung zählt noch
const KANTE_S := 0.1         # und auch kurz nach dem Schritt über eine Kante
const STUFE := 0.4           # so hohe Stufen geht man einfach hoch
var lauf := Vector2.ZERO     # eigenes Tempo am Boden, ohne Schubser
var sprung_t := 0.0
var boden_t := 0.0
var stufe_y := 0.0           # die Kamera steigt eine Stufe weich mit
var sink := 0.0              # Update 216: so tief steckt die Figur im Kitzelsand (fern_treibsand.gd)
const SCHLEUDER := 40.0      # schneller trägt nichts im Spiel einen Spieler (m/s)
const TIERFIGUR := preload("res://tierfigur.gd")
const FERN := [12.0, 40.0]      # Meter: ab hier rechnen Mitspieler ihre Haltung jedes zweite, dann jedes vierte Mal (Update 214)
const REITTIERE := ["kapi", "strauss", "troedel"]   # Update 170: Reihenfolge = Nummer im Netz
const RITT_Y := {"kapi": 0.72, "strauss": 1.0, "troedel": 0.5}   # so viel höher sitzt man
const RUTSCH_SEK := 1.5      # Schildkröte: so lange rutscht sie im Panzer
const RUTSCH_PAUSE := 3.0
const GLIDE_FALL := 2.2      # m/s Sinken mit Gleiter
const GLIDE_SPEED := 14.0
const HOOK_RANGE := 40.0
const HOOK_SPEED := 26.0
const REACH := 4.5

var peer_id := 1
var main: Node
var player_name := "Holzfaeller"
var roh_name := ""         # wie er übers Netz kam

var yaw := 0.0
var pitch := -0.3
var chopping := false
var target_pos := Vector3.ZERO
var target_yaw := 0.0

var model: Node3D            # ganze Figur (dreht sich, wird plattgedrueckt)
var name_label: Label3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var tool_pivot: Node3D
var vtool: Node3D            # Werkzeug in der Ich-Sicht (hotbar.gd blendet es aus)
var tools: Array = []       # ein Modell pro Werkzeug-Stufe (art/werkzeuge.py)
var weapon_pivot: Node3D
var weapons: Array = []
var shown_tier := -1
var shown_weapon := -2
var back_logs: Array = []
var pivot: Node3D
var spring: SpringArm3D
var cam: Camera3D
## Update 224: alles in der Hand ist winzig und dafür ganz nah vor der Kamera. Im Bild ist das genau gleich groß, aber es steckt in keiner Wand mehr
const NAH := 0.3
var nah: Node3D
var view_pivot: Node3D       # Werkzeug vor der Kamera in der Ego-Ansicht
var _vm_yaw := 0.0           # Update 89: letzte Blickrichtung fuer das Nachschwingen der Hand
var _vm_pitch := 0.0
var _vm_sway := Vector2.ZERO
var _vm_schwung := Vector2.ZERO
var _vm_t := 0.0
var _vm_ruhe := 0.0          # w_3: so lange gibt es schon nichts zu hacken (Sekunden)
var _vm_tief := 0.0          # 0 = Werkzeug oben, 1 = unten aus dem Bild gesunken
const VM_WARTEN := 2.0
var hand: MeshInstance3D
var vm_dreh := Vector3(0.15, 0.35, 0.0)     # Grundhaltung beim Hacken
var vm_ruhe := [Vector3(0.52, -0.6, -0.7), Vector3(-0.3, 0.65, 0.25)]   # Runde 218: am PC sonst unten rechts in der Ecke, Stiel schräg, Klinge nach vorn: der Blick zur Mitte bleibt frei
var _vm_halt := 1.0          # 1 = Ruhe, 0 = Hacken
var vm_ort := Vector3(0.38, -0.42, -0.65)   # Hand mit Werkzeug vor der Kamera. Handy: kleiner und weiter innen, neben den Knöpfen
const VM_DING := Vector3(0.36, -0.36, -0.68)   # Gegenstand aus der Leiste in der Hand
var view_tools: Array = []
var chop_timer := 0.0
var ready_at := 0           # v33: wann die Axt wieder bereit war (Takt fuer den perfekten Schlag)
var perfect_n := 0          # v33: perfekte Schlaege in Folge
var stuck := false          # v33: Axt steckt im Stamm, Klick reisst sie raus
var step_s := 0.0           # v33: Vorzeichen der Laufwelle, Wechsel = Schritt
var shoot_timer := 0.0
var send_timer := 0.0
var swing := 0.0
var hammer: MeshInstance3D    # Update 59: Bau-Hammer in der Hand, solange gebaut wird
var vhammer: MeshInstance3D
var hammer_t := 0.0           # > 0: Hammerschlag laeuft
var sammel: MeshInstance3D    # Update 60: Sammler-Axt in der Hand (Axt-Sammlung)
var vsammel: MeshInstance3D
var shown_sammel := -2
var schwert_t := 0.0  # Update 85: solange > 0 haelt man das Schwert aus dem Stein (Affe im Visier)
const SCHWERT_ID := 9999
const SPITZ_ID := 9998
var walk_t := 0.0
var squash_t := 0.0
var push := Vector3.ZERO  # Update 61: Wurzelwelle vom Mega-Baum schubst weg
const MOB_PITCH := -1.1   # Handy: Kamera schraeg von oben
const MOB_DIST := 15.0   # auch in laub.gdshader und rinde.gdshader (MOB_WEIT)
const MOB_FOV := 46.0
const MOB_REACH := 2.6
var mob := false
var emote_t := 0.0      # v27: Emote-Animation laeuft noch
var emote_kind := ""
var skin := -1
var mondflug := false      # Update 213: im Mondsprung (sondertag.gd)
var wende_k := 0.0         # Rückwärtstag: wie weit umgedreht
var first_person := false
var lamp: OmniLight3D
var crown: Node3D
var bew: RefCounted = preload("res://bewegung.gd").new(self)   # Update 214: Knie, Ellbogen, Schwung, Gesicht
const BAU := preload("res://figurbau.gd")   # Runde 218: Gesicht, Körper, Kleidung
var aussehen := {}            # look.aussehen: was diese Figur gerade anhat
var bau := {"b": 0.0, "s": 0.0, "l": 0.0, "g": 1.0}   # Körperbau (figurbau.koerper). Nur fürs Bild, Trefferbox und Tempo sind für alle gleich
var bau_key := ""
var netz_mi := {}             # Gelenk -> MeshInstance3D
var sitz_y := 0.0             # so viel tiefer oder höher sitzt dieser Körper
var vorn := Vector3.ZERO      # so weit schiebt der Bauch ein Instrument nach vorn
var umhang: ShaderMaterial    # nur mit Umhang: eigener Stoff, der weht
var weht := 0.0
var head: Node3D
var idle_t := 0.0             # v31: so lange steht die Figur schon still
var idle_kind := ""
var idle_next := 6.0
const NICKT := 4.0             # so lange kommt nichts von einem Mitspieler, dann nickt seine Figur ein
var stille := -1.0             # Mitspieler: Sekunden seit seiner letzten Nachricht, -1 = es kam noch keine
var handy_weg := false        # sein Handy hält das Spiel gerade an (netzwelt.ich_lade)
var laedt := true              # Mitspieler: lädt noch oder liegt am Handy im Hintergrund, dann darf er lange still sein (netzwelt.ich_lade)
var geduld := 45.0             # und zwar so viele Sekunden, das sagt sein Rechner selbst (netzwelt.lade_geduld)
var gesagt = null              # Mitspieler: das weiß er zuletzt von mir (lade ich?), null = noch nichts
var air_t := 0.0
var air_jump := true          # Update 51: Doppelsprung
var cheer_t := 0.0
var pose_w := 0.0
var last_pos := Vector3.ZERO
var shake_amt := 0.0
var ratter := 0.0           # Runde 214: so stark rüttelt der Motor der Kettensäge (hackton.gd): 0.16 Leerlauf, 0.45 Vollgas, 1 im Holz
var weak: Node3D             # leuchtender Schwachpunkt am Stamm (nur lokal)
var weak_key := ""
var weak_pos := Vector3.ZERO
var weak_nrm := Vector3.BACK  # dahin zeigt der Punkt
var schlag_u := 1.0          # Überarbeitung C: 0 = gerade getroffen, 1 = Axt wieder bereit
var schlag_cd := 0.45
var halt := 0.055          # Update 158: so lange bleibt die Axt nach dem Treffer im Holz (hackgefuehl.treffer)
var weich_n := 0            # Treffer auf die weiche Stelle dieses dicken Baums
var hub := 0.0               # Axt-Haltung: -1 im Holz, 0 Ruhe, 1 ausgeholt
var luft_t := 0.0            # hackt ins Leere / Mitspieler: eigener Takt nur fürs Bild
var cd_t := 0.0
var cd_bild := 0.45
var holz_ms := -9999         # zuletzt echtes Holz getroffen (Sägen-Klang)
var ruck_t := 0.0            # > 0: Rucksack federt, gerade kam ein Stamm an
var kick := Vector3.ZERO     # Kamerastoß: seitlich, hoch, Rollen
var kick_v := Vector3.ZERO
var wackel_t := 0.0
var klick := {}               # Aktion -> ms des letzten Drückens, bis der Schlag/Schuss dazu raus ist
var klick_neu := false
var riding := false          # v23: auf Kapi
var ride_t := -1.0            # Update 43: >= 0 = Floss/Seilbahn faehrt
var ride_a := Vector3.ZERO
var ride_b := Vector3.ZERO
var ride_dur := 1.0
var ride_sag := 0.0
var gliding := false
var fern_t := 0.0
var schild_n := 0
var kapi: Node3D              # das Tier, auf dem man sitzt (tierfigur.gd)
var reittier := "kapi"        # Update 170: zuletzt gewähltes Tier
var rutsch_t := 0.0
var rutsch_cd := 0.0
var glider: Node3D
var form := Vector3.ONE       # Update 199: lang, dick oder platt aus dem Spiegel-Haus
var gr := 1.0                # Update 165: 0.2 = winzig (grossmomente.gd)
var auge_k := 1.0            # Augenhöhe dazu
var hook_pos := Vector3.ZERO
var hook_t := 0.0            # > 0: Enterhaken zieht
var hook_cd := 0.0
var rope: MeshInstance3D


func is_local() -> bool:
	var mp := multiplayer.multiplayer_peer
	if mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return false
	return peer_id == multiplayer.get_unique_id()


func _ready() -> void:
	target_pos = position
	last_pos = position
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)

	model = Node3D.new()
	add_child(model)
	# Gelenke. Die sechs Netze kommen aus figurbau.gd (kleiden), jedes hat seinen Ursprung am Gelenk
	leg_l = _limb(Vector3(-0.17, 0.55, 0))
	leg_r = _limb(Vector3(0.17, 0.55, 0))
	arm_l = _limb(Vector3(-0.4, 1.12, 0))
	arm_r = _limb(Vector3(0.4, 1.12, 0))
	head = _limb(Vector3(0, 1.5, 0))
	for t in [["Torso", model], ["LegL", leg_l], ["LegR", leg_r], ["ArmL", arm_l], ["ArmR", arm_r], ["Head", head]]:
		var mi := MeshInstance3D.new()
		mi.name = t[0]
		t[1].add_child(mi)
		netz_mi[t[0]] = mi
	arm_l.rotation.z = -0.15
	arm_r.rotation.z = 0.15

	lamp = OmniLight3D.new()  # Stirnlampe fuer die Nacht
	lamp.light_color = Color(1, 0.85, 0.6)
	lamp.light_energy = 0.7
	lamp.omni_range = 9.0
	lamp.position = Vector3(0, 1.0, -0.6)
	add_child(lamp)

	# Werkzeug in der rechten Hand
	tool_pivot = Node3D.new()
	tool_pivot.position = Vector3(0, -0.45, 0)
	tool_pivot.rotation.x = -PI / 2
	arm_r.add_child(tool_pivot)
	tools = _make_tools(tool_pivot)
	hammer = MeshInstance3D.new()
	hammer.mesh = main.glb_mesh("res://models/werkstatt.glb", "Hammer")
	hammer.visible = false
	tool_pivot.add_child(hammer)
	sammel = MeshInstance3D.new()
	sammel.visible = false
	tool_pivot.add_child(sammel)
	weapon_pivot = Node3D.new()  # beste Waffe in der linken Hand
	weapon_pivot.position = Vector3(0, -0.45, 0)
	weapon_pivot.rotation.x = -PI / 2
	arm_l.add_child(weapon_pivot)
	for w in main.WEAPONS:
		var wm := MeshInstance3D.new()
		wm.mesh = main.glb_mesh("res://models/werkzeug.glb", w.model)
		wm.visible = false
		weapon_pivot.add_child(wm)
		weapons.append(wm)

	for i in 5:  # Holz auf dem Ruecken
		var l := MeshInstance3D.new()
		l.mesh = main.log_mesh
		l.material_override = main.log_mat
		l.rotation.z = PI / 2
		l.position = Vector3(0, 0.75 + (i - 1) * 0.28, 0.5)
		if i == 0:  # v33: der erste Stamm liegt auf der rechten Schulter
			l.rotation = Vector3(PI / 2 - 0.35, 0, 0)
			l.position = Vector3(0.3, 1.5, 0.12)
			l.scale = Vector3(0.85, 1.0, 0.85)
		l.visible = false
		model.add_child(l)
		back_logs.append(l)

	_build_transport()
	crown = Node3D.new()  # Krone fuer Platz 1 der Rangliste
	crown.position.y = 2.3
	crown.visible = false
	add_child(crown)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1, 0.8, 0.15)
	gold.emission_enabled = true
	gold.emission = Color(1, 0.7, 0.1)
	gold.emission_energy_multiplier = 0.6
	var ring := MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 0.24
	rc.bottom_radius = 0.24
	rc.height = 0.14
	ring.mesh = rc
	ring.material_override = gold
	crown.add_child(ring)
	for i in 5:
		var spike := MeshInstance3D.new()
		var sc := CylinderMesh.new()
		sc.top_radius = 0.0
		sc.bottom_radius = 0.07
		sc.height = 0.2
		spike.mesh = sc
		spike.material_override = gold
		spike.position = Vector3(cos(TAU * i / 5.0) * 0.2, 0.15, sin(TAU * i / 5.0) * 0.2)
		crown.add_child(spike)
	var schild: Node3D = preload("res://namensschild.gd").new()  # w_8: Holzschild in der Farbe des Spielers
	schild.main = main
	schild.peer_id = peer_id
	schild.position.y = 2.85
	add_child(schild)
	name_label = schild.text

	if is_local():
		player_name = main.SPRACHE.person(main.my_name)
		_apply_skin(main.my_skin)
		pivot = Node3D.new()
		pivot.position.y = 2.0
		add_child(pivot)
		spring = SpringArm3D.new()
		spring.position.x = 0.9  # Kamera leicht ueber die Schulter
		spring.spring_length = 5.0
		spring.collision_mask = 0   # die Wände prüft arm_laenge
		var luft := SphereShape3D.new()   # eine Kugel statt des Bildrands: so bleibt ringsum Abstand
		luft.radius = KAM_LUFT
		spring.shape = luft
		arm_ausser(get_rid(), true)
		pivot.add_child(spring)
		cam = Camera3D.new()
		cam.current = true
		cam.far = 400.0
		cam.fov = sichtfeld()
		spring.add_child(cam)
		if main.mobile:
			main.sicht_oben.call_deferred(main.von_oben())  # auch Bäume und Fabrikdach durchsichtig
		schild.visible = false
		# Ego-Werkzeug: haengt an der Kamera, unten rechts im Bild
		view_pivot = Node3D.new()
		if main.mobile:
			vm_ort = Vector3(0.31, -0.42, -0.85)
			vm_ruhe = [vm_ort, vm_dreh]
		view_pivot.position = vm_ort
		view_pivot.rotation = vm_dreh
		nah = Node3D.new()
		nah.scale = Vector3.ONE * NAH
		cam.add_child(nah)
		nah.add_child(view_pivot)
		hand = main.haende.neue_hand(true, view_pivot)  # gleiche Hand wie links, umfasst den Stiel
		hand.basis = main.haende.hand_basis(Basis.from_euler(Vector3(0.12, 0.0, -PI / 2.0)), false)
		hand.scale *= 1.3  # der Griff mit Wicklung ist dick, die Finger sollen herumreichen
		hand.position = Vector3(0.035, -0.02, 0.085)
		hand.visible = true
		vtool = Node3D.new()
		vtool.position = Vector3(0, 0, 0)
		vtool.scale = Vector3.ONE * 0.6
		view_pivot.add_child(vtool)
		view_tools = _make_tools(vtool)
		vhammer = MeshInstance3D.new()
		vhammer.mesh = main.glb_mesh("res://models/werkstatt.glb", "Hammer")
		vhammer.visible = false
		vtool.add_child(vhammer)
		vsammel = MeshInstance3D.new()
		vsammel.visible = false
		vtool.add_child(vsammel)
		view_pivot.visible = false


# ---------------------------------------------------------------- Bauteile

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	return m


func _box(size: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm


func _sphere(r: float) -> SphereMesh:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	return sm


func _shape(parent: Node3D, mesh: Mesh, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = m
	parent.add_child(mi)
	return mi


func _limb(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	model.add_child(n)
	return n


var shown_rune := ""
var rune_mats := {}  # Update 98: Runen-Steine dieses Spielers (Material je Rune)
var rune_lad := 0.0


func _make_tools(parent: Node3D) -> Array:
	var arr := []
	for i in main.TOOL_TIERS.size():
		var mi := MeshInstance3D.new()
		mi.mesh = main.glb_mesh("res://models/werkzeug.glb", "Tool%d" % main.tool_m(i))
		mi.visible = false
		parent.add_child(mi)
		arr.append(mi)
	return arr


## Adrian 29.12.: "Die Schadenszahl verändert sich nicht wirklich, wenn ich Kombos mache." Der Host rechnet Kombo und Schlaf-Bonus mit,
## die Zahl zeigte sie nicht. Nicht dabei, weil nur der Host sie kennt: Team-Kombo, Funken und die weiche Stelle.
func zahl_mult(key: String) -> float:
	if not key.left(1) in ["t", "s"]:  # Forst, Erz und Steine kennen keine Kombo
		return 1.0
	var m: float = main.combo_mult(main.my_combo + 1 if main.my_combo_t > 0.0 else 1)
	return m * (1.15 if main.has_buff("nickerchen") else 1.1 if main.has_buff("ausgeruht") else 1.0)


## Das Netz der Axt, die man gerade wirklich in der Hand hat
func axt_netz() -> Mesh:
	return sammel.mesh if shown_sammel >= 0 and sammel.mesh else main.glb_mesh("res://models/werkzeug.glb", "Tool%d" % main.tool_m(main.tool_tier()))


const OPA_OBEN := [0.95, 0.95, 1.0, 1.0, 0.86]  # Stielende von Opas Axt 1..5, die gefundenen enden bei 0.76 (ab 17 mit Dorn 0.9)
## Runde 210: Opas Axt oder eine gefundene bleibt in der Hand, auch wenn das Team ein besseres Werkzeug schmiedet.
## Damit man die neue Stufe sieht, sitzt oben auf dem Stiel eine eigene Zier (Stufe1..14, art/werkzeuge.py).
func stufen_zier(tier: int) -> void:
	for a in [sammel, vsammel]:
		if a == null:
			continue
		var z: MeshInstance3D = a.get_node_or_null("Zier")
		if z == null:
			z = MeshInstance3D.new()
			z.name = "Zier"
			a.add_child(z)
		z.visible = tier > 0 and shown_sammel >= 0 and shown_sammel < 20 + OPA_OBEN.size()  # verrückte Äxte (ab 25) sind schon fertig verziert
		if z.visible:
			z.mesh = main.glb_mesh("res://models/werkzeug.glb", "Stufe%d" % tier)
			var opa := shown_sammel - 20
			z.position.y = OPA_OBEN[opa] if opa >= 0 else (0.9 if shown_sammel >= 17 else 0.76)


func _apply_skin(i: int) -> void:
	i = clampi(i, 0, main.SKINS.size() - 1)
	if i == skin:
		return
	skin = i
	kleiden(main.look.aussehen(player_name, i, self) if main.look else BAU.mit_skin(main, {}, i))


## Aussehen anziehen (look.gd): neue Netze, Gelenke und alles, was am Körper hängt, an die richtige Stelle
func kleiden(a: Dictionary) -> void:
	aussehen = a
	var me := BAU.netze(main, a)
	for t in netz_mi:
		netz_mi[t].mesh = me[t]
	if BAU.L.wert(a, "um") > 0:
		if umhang == null:
			umhang = BAU.stoff().duplicate()
		netz_mi.Torso.material_override = umhang
	elif umhang:
		umhang = null
		netz_mi.Torso.material_override = null
	var k := BAU.koerper(a)
	var schluessel := "%s%s%s" % [k, BAU.L.wert(a, "um") > 0, BAU.L.wert(a, "ja") == 6]
	if schluessel == bau_key:
		return
	bau_key = schluessel
	bau = k
	var ge := BAU.gelenke(k)
	leg_l.position = ge.LegL
	leg_r.position = ge.LegR
	arm_l.position = ge.ArmL
	arm_r.position = ge.ArmR
	tool_pivot.position = BAU.hand(k, 1.0)
	weapon_pivot.position = BAU.hand(k, -1.0)
	sitz_y = BAU.sitz(k)
	vorn = BAU.vorn(k)
	crown.position.y = 2.3 * float(k.g)
	name_label.get_parent().position.y = maxf(2.85, 2.85 * float(k.g))
	for n in model.find_children("*", "Node3D", true, false):
		if n.has_meta("rumpf_ort"):
			n.position = _rumpf_ort(n.get_meta("rumpf_ort"))
	if pivot and is_local():
		pivot.position.y = auge_y() + ritt_y()


## Etwas an den Rumpf hängen (Abzeichen, Tragetuch, Beutel): ort = Platz am normalen Körper, bei jedem Körperbau sitzt es richtig
func am_rumpf(n: Node3D, ort: Vector3) -> void:
	n.set_meta("rumpf_ort", ort)
	n.position = _rumpf_ort(ort)


## Unter dem Umhang schaut nichts heraus: was am Rücken hängt, hängt dann obendrauf, beim Poncho rundherum
func _rumpf_ort(ort: Vector3) -> Vector3:
	var o := BAU.rumpf(ort, bau)
	if BAU.L.wert(aussehen, "ja") == 6:
		o += Vector3(ort.x, 0, ort.z).normalized() * 0.13
	if BAU.L.wert(aussehen, "um") > 0 and ort.z > 0.1:
		o.z += 0.15
	return o


## Arm auf einen Punkt vor dem normalen Bauch richten. Bei dickem Bauch rückt der Punkt mit nach vorn, der Arm wird etwas länger
func arm_zu(arm: Node3D, ziel: Vector3) -> void:
	var w := ziel + vorn - arm.position
	arm.quaternion = Quaternion(Vector3.DOWN, w.normalized())
	arm.scale.y = clampf(w.length() / maxf(0.2, (ziel - Vector3(signf(arm.position.x) * 0.4, 1.12, 0)).length()), 1.0, 1.4)


## Augenhöhe ohne Reittier: große Leute schauen in der Ich-Sicht nur ein paar Zentimeter höher
func auge_y() -> float:
	return 1.65 + (float(bau.g) - 1.0) * 0.45 if first_person else 2.0


## Handy: Kamera schräg von oben (an) oder ganz normal wie am PC
func sicht_oben(an: bool) -> void:
	mob = false
	if first_person:
		toggle_view()
	mob = an
	if main.touch:
		main.touch.halle_ich = false  # in der Glücks-Halle gleich neu entscheiden
	spring.position.x = 0.0 if an else 0.9 * zoom_k()
	spring.spring_length = (MOB_DIST if an else 5.0) * zoom_k()
	spring.collision_mask = 0   # Bäume sollen die Kamera von oben nicht wegdrücken
	cam.fov = sichtfeld()
	for m in [main.leaf_shader, main.bark_shader]:  # von oben ist der Wald über der Figur offen
		m.set_shader_parameter("mob_fade", 2 if an else laub_fade())
	main.env_res.fog_light_energy = 0.4 if an else 1.0  # von oben läge der Dunst wie Milch über allem
	pivot.rotation = Vector3(MOB_PITCH, 0, 0) if an else Vector3(pitch, yaw, 0)


## Sichtfeld der Kamera. Lange Handys: in der Ich-Sicht so breit wie auf einem 16-zu-9-Bild, sonst zieht es die Ränder in die Länge
func sichtfeld() -> float:
	if mob:
		return MOB_FOV
	var g: Vector2 = main.get_window().size
	if not main.mobile:
		return breit(float(main.cfg.fov), g.x / maxf(1.0, g.y))
	if not first_person or g.x * 9.0 <= g.y * 16.0:
		return float(main.cfg.fov)
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(float(main.cfg.fov)) * 0.5) * g.y * 16.0 / (g.x * 9.0)))


## Doppelt breite Bildschirme (32 zu 9): seitlich höchstens SEITE Grad, sonst zieht es alles am Rand in die Länge
const SEITE := 126.0
static func breit(fov: float, form: float) -> float:
	return minf(fov, rad_to_deg(2.0 * atan(tan(deg_to_rad(SEITE * 0.5)) / form))) if form > 2.4 else fov


## Auge und Blick der Figur
func blick() -> Transform3D:
	return cam.global_transform


## Taste [V]: Ich-Sicht oder von hinten
func toggle_view() -> void:
	if mob:
		return
	first_person = not first_person
	pitch = _neigung(pitch)
	spring.spring_length = 0.0 if first_person else 5.0 * zoom_k()
	spring.position.x = 0.0 if first_person else 0.9 * zoom_k()
	pivot.position.y = auge_y() + ritt_y()
	model.visible = not first_person
	zu_nah = false
	view_pivot.visible = first_person
	cam.fov = sichtfeld()
	main.leaf_shader.set_shader_parameter("mob_fade", laub_fade())


## Wie weit das Laub vor der Kamera durchsichtig ist (laub.gdshader)
func laub_fade() -> int:
	return 1 if first_person else 3


## Beim Hochschauen schwenkt der Arm nach unten: so weit kürzen, dass die Kamera KAM_BODEN über den Füßen bleibt
## (sonst liegt sie im Boden oder mitten im Gras und zeigt abgeschnittene Dinge)
const KAM_BODEN := 0.55
## In Laster, Waldbahn und Bandwagen steht die Kamera weiter weg, sonst sieht man nur Blech
func _fahrt_weit() -> float:
	if main.laster and main.laster.platz_von(peer_id) >= 0:
		return 2.2
	if main.draussen and main.draussen.bahn.platz_von(peer_id) >= 0:
		return 1.5
	if main.funktionen and main.funktionen.bandtour.cam_alt > 0.0:
		return 1.4
	return 1.0


## Nach einer Fahrt: Kamera dahin, wo sie bei dieser Ansicht hingehört. Man kann unterwegs auf die Ich-Sicht gewechselt haben
func kamera_normal() -> void:
	spring.spring_length = 0.0 if first_person else (MOB_DIST if mob else 5.0) * zoom_k()
	spring.position.x = 0.0 if first_person or mob else 0.9 * zoom_k()


## Kamera von hinten für dieses Bild: Länge des Arms, dazu setzt es den Versatz zur Schulter. Eine Kugel fliegt vom Kopf schräg zum Platz der Kamera,
## so beginnt der Weg nie schon in einer Wand (Update 224: vorher sprang das Bild dann bis zu fünf Meter vor und zurück).
## Läuft nur kurz ein Pfosten durchs Bild, bleibt sie stehen. Steht wirklich etwas dazwischen, fährt sie heran, und ruhig wieder zurück.
const KAM_LUFT := 0.25       # so weit bleibt die Kamera von allem Festen weg, Balken und Simse stehen oft etwas über
const KAM_WARTE := 0.2       # so lange darf etwas dazwischen sein
const KAM_RUHE := 0.25       # so lange muss der Weg frei sein, bevor sie zurückfährt
const KAM_MIT := 0.6         # so kleine Stücke (Meter) geht sie sofort mit
const NAH_PAUSE := 0.5
var arm_ohne: Array[RID] = []   # Laster, Waldbahn und so weiter, worin man gerade sitzt
var arm_w := 5.0             # gewünschte Länge, folgt dem Zoom
var arm_k := 1.0             # so viel davon ist gerade ausgefahren
var arm_aus := -1.0          # Länge vom letzten Bild. Stimmt sie nicht mehr, hat ein anderes Modul die Kamera gestellt
var arm_t := 0.0             # so lange ist schon etwas dazwischen
var arm_ruhe := 0.0
var nah_t := 0.0
var zu_nah := false          # mit dem Rücken zur Wand ist der eigene Kopf direkt vor der Kamera und verdeckt das halbe Bild, dann ist er weg
func arm_laenge(ziel: float, delta: float) -> float:
	ziel *= _fahrt_weit()
	if absf(spring.spring_length - arm_aus) > 0.01:
		arm_w = spring.spring_length
		arm_k = 1.0
	arm_w = lerpf(arm_w, ziel, minf(1.0, delta * 10.0))
	var lang := minf(arm_w, arm_max())
	var seite := 0.9 * zoom_k() if spring.position.x > 0.0 else 0.0   # im Laster und in der Bahn sitzt sie in der Mitte
	var hin := pivot.global_basis.orthonormalized() * Vector3(seite, 0, lang)
	_arm_schritt(_arm_frei(hin), hin, delta)
	if seite > 0.0:
		spring.position.x = maxf(0.01, seite * arm_k)
	arm_aus = lang * arm_k
	_zu_nah(arm_aus, delta)
	return arm_aus


func _arm_schritt(frei: float, hin: Vector3, delta: float) -> void:
	if frei > arm_k - 0.001:
		arm_t = 0.0
		arm_ruhe += delta
		if arm_ruhe > KAM_RUHE:
			arm_k = lerpf(arm_k, frei, minf(1.0, delta * 3.0))
		return
	arm_t += delta
	arm_ruhe = 0.0
	if (arm_k - frei) * hin.length() < KAM_MIT:
		arm_k = frei
	elif _arm_steckt(pivot.global_position + hin * arm_k):   # in der Wand sieht man nichts: in drei, vier Bildern heraus
		arm_k = lerpf(arm_k, frei, minf(1.0, delta * 30.0))
	elif arm_t > KAM_WARTE:
		arm_k = lerpf(arm_k, frei, minf(1.0, delta * 14.0))


## Wie weit (0 bis 1) kommt die Kamera vom Kopf aus?
func _arm_frei(hin: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = spring.shape
	q.collision_mask = 1
	q.exclude = arm_ohne
	q.transform.origin = pivot.global_position
	q.motion = hin
	var raum := get_world_3d().direct_space_state
	var frei: float = raum.cast_motion(q)[0]
	if frei > 0.0:
		return frei
	var h := raum.intersect_ray(PhysicsRayQueryParameters3D.create(q.transform.origin, q.transform.origin + hin, 1, arm_ohne))   # der Kopf streift schon etwas
	return 1.0 if h.is_empty() else maxf(0.02, (q.transform.origin.distance_to(h.position) - KAM_LUFT) / hin.length())


func _arm_steckt(ort: Vector3) -> bool:
	var k := SphereShape3D.new()
	k.radius = 0.12
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = k
	q.collision_mask = 1
	q.exclude = arm_ohne
	q.transform.origin = ort
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Der eigene Kopf ist erst nach kurzer Ruhe wieder da, sonst blinkt er an jeder Ecke
func _zu_nah(weit: float, delta: float) -> void:
	var eng := weit < (1.35 if zu_nah else 1.1) * zoom_k()
	nah_t = NAH_PAUSE if eng else nah_t - delta
	eng = eng or zu_nah and nah_t > 0.0
	if eng != zu_nah:
		zu_nah = eng
		model.visible = not eng


func arm_ausser(k: RID, an: bool) -> void:
	arm_ohne.erase(k)
	if an:
		arm_ohne.append(k)
		spring.add_excluded_object(k)
	else:
		spring.remove_excluded_object(k)


func arm_max() -> float:
	return (pivot.position.y - KAM_BODEN * gr) / sin(pitch) if pitch > 0.05 else 99.0


## Kamera-Abstand: winzig ganz nah dran
func zoom_k() -> float:
	return lerpf(0.24, 1.0, inverse_lerp(0.2, 1.0, gr)) * (0.85 if auge_k < 1.0 and gr >= 1.0 else 1.0)


func squash() -> void:
	if main.hs.ms.laeufe.has(peer_id):
		return  # mitten im Meisterschlag trifft ihn nichts
	squash_t = 0.6 if main.zw_lvl("ruestung") > 0 else 2.5  # Update 44: Zwergen-Ruestung


func shake(amount: float) -> void:
	if not main.cfg.shake:
		return
	shake_amt = maxf(shake_amt, amount)
	if is_local() and main.komfort:
		main.komfort.rumble(amount)  # Update 70: Controller vibriert


## Kurzer Stoß beim Treffer. Verschiebt und rollt nur das Bild: wohin man zielt, ändert sich dadurch nicht.
func stoss(kraft: float) -> void:
	if main.cfg.shake:
		kick_v += Vector3(-0.35, -1.0, 0.30) * kraft


func _kamera_stoss(delta: float) -> void:
	delta = minf(delta, 0.05)   # unter 17 Bildern je Sekunde würde die Feder sonst immer weiter ausschlagen
	kick_v += (-kick * 420.0 - kick_v * 26.0) * delta
	kick += kick_v * delta
	shake_amt = maxf(0.0, shake_amt - delta * (1.1 + shake_amt * 2.0))
	wackel_t += delta
	var a := shake_amt * 0.26  # weiche Schwingung statt Rauschen je Bild
	cam.h_offset = kick.x + (sin(wackel_t * 47.0) + 0.6 * sin(wackel_t * 71.0 + 1.3)) * a * 0.6
	cam.v_offset = kick.y + (sin(wackel_t * 53.0 + 0.7) + 0.6 * sin(wackel_t * 83.0)) * a * 0.6
	cam.rotation.z = kick.z + sin(wackel_t * 41.0) * a * 0.06
	if ratter > 0.3 and main.cfg.shake and not main.cfg.sanft:  # die Säge zieht am Bild, klein genug, dass man noch gut zielt
		var r := (ratter - 0.3) * 0.012
		cam.h_offset += sin(wackel_t * 97.0) * r
		cam.v_offset += (sin(wackel_t * 113.0 + 1.0) + 0.7 * sin(wackel_t * 23.0)) * r


## Neuer Schlag hat getroffen (Mitspieler: sein Treffer kam gerade an). cd 0 = Takt des Werkzeugs.
func schlag_neu(cd: float) -> void:
	schlag_u = 0.0
	luft_t = 0.0
	holz_ms = Time.get_ticks_msec()
	if cd > 0.0:
		schlag_cd = cd


func im_holz() -> bool:
	return Time.get_ticks_msec() - holz_ms < 350


## Haltung der Axt im Lauf eines Schlags (u 0..1): sitzt kurz im Holz (stopp), wird rausgezogen, holt aus, wartet, schlägt zu.
static func pose(u: float, gehalten: bool, stopp: float) -> float:
	if u < stopp:
		return -1.0
	if not gehalten:
		return lerpf(-1.0, 0.0, smoothstep(stopp, stopp + 0.45, u))
	if u < 0.68:
		return lerpf(-1.0, 1.0, smoothstep(stopp, 0.68, u))
	if u < 0.86:
		return 1.0 + 0.1 * smoothstep(0.68, 0.86, u)
	var v := (u - 0.86) / 0.14
	return lerpf(1.1, -0.75, v * v)


## Läuft jedes Bild: schlag_u und hub nachführen. Der Schaden hängt allein an chop_timer, das hier ist nur die Bewegung.
func _schlag_bild(delta: float, saege: bool) -> void:
	cd_t -= delta
	if cd_t <= 0.0:
		cd_t = 0.5
		cd_bild = maxf(0.02, main.tool_cd_fuer(peer_id))
	if cam:  # eigene Figur: aus dem echten Takt
		if chop_timer > schlag_rest + 0.001:
			schlag_neu(chop_timer)
		schlag_rest = chop_timer
	if saege:
		return
	var sicht := maxf(schlag_cd if cam else cd_bild, 0.17)  # schneller als 6 Hiebe pro Sekunde sieht nur noch nach Flimmern aus
	schlag_u += delta / sicht
	if chopping and schlag_u >= 1.0:
		if not cam or chop_timer < -0.05 or sicht > schlag_cd + 0.001:
			schlag_u = fmod(schlag_u, 1.0)  # ins Leere, Mitspieler oder sehr schnelle Klinge
		else:
			schlag_u = 0.999
	schlag_u = minf(schlag_u, 1.0)
	var ziel := pose(schlag_u, chopping, clampf(halt / sicht, 0.08, 0.34))
	if stuck:
		ziel = -1.0 + absf(sin(Time.get_ticks_msec() * 0.021)) * 0.07
	elif not chopping and schlag_u >= 1.0:
		ziel = 0.0
	hub = move_toward(hub, ziel, delta * 42.0)  # aus der Ruhe in 1-2 Bildern im Holz


var schlag_rest := 0.0
var hackte := false
var schleicht := false       # [Strg]: geduckt und leise (schleichen.gd)
var hock := 0.0              # 0 steht, 1 geduckt


## Mausrad-Klick: markiert, wo man hinzielt, fuer alle
func _ping() -> void:
	var from := blick().origin
	var q := PhysicsRayQueryParameters3D.create(from, from - blick().basis.z * 400.0)
	q.exclude = [get_rid()]
	q.collision_mask = 1 | 2
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var text := "Schau mal da!"
	var c: Object = hit.collider
	if is_instance_valid(c):
		if c.has_meta("special_id"):
			text = main.special_info(c.get_meta("special_id")).get("name", "Hier!")
		elif c.has_meta("tree_index"):
			text = main.tree_info(c.get_meta("tree_index")).get("name", "Baum")
		elif c.has_meta("monkey_index"):
			text = "Affe!"
	main.req_ping.rpc_id(1, hit.position, text)
	if is_instance_valid(c) and c.has_meta("special_id"):
		main.trupp.req_markieren.rpc_id(1, true, int(c.get_meta("special_id")))
	elif is_instance_valid(c) and c.has_meta("tree_index"):
		main.trupp.req_markieren.rpc_id(1, false, int(c.get_meta("tree_index")))


## Aus den eigenen Augen fast senkrecht hoch und runter wie in jedem Shooter. Von hinten nur so weit, wie die Kamera Platz hat
func _neigung(p: float) -> float:
	return clampf(p, -1.52, 1.52) if first_person and not main.mobile else clampf(p, -1.3, 0.9)


func _unhandled_input(event: InputEvent) -> void:
	if not is_local():
		return
	for a in ["chop", "shoot"]:  # jeder Klick zählt beim Drücken, auch kurz angetippt oder während die Axt noch zurückschwingt
		if main.steuert() and event.is_action_pressed(a):
			klick[a] = Time.get_ticks_msec()
			klick_neu = klick_neu or a == "chop"
	if event is InputEventMouseMotion and main.steuert() and not mob:
		var sens: float = 0.003 * float(main.cfg.sens) * (cam.fov / maxf(1.0, sichtfeld()) if cam else 1.0)  # Update 88: beim Zoomen ruhiger
		var weg: Vector2 = main.maus_weg(event)
		yaw -= weg.x * sens
		pitch = _neigung(pitch - weg.y * sens)
		pivot.rotation = Vector3(pitch, yaw, 0)  # sofort zeigen, nicht erst beim nächsten Rechen-Takt
	elif not main.mobile and (event is InputEventMouseButton or event is InputEventJoypadButton) and event.pressed and not main.steuert() and main.overlay_kind == "":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("view") and _playing():
		if main.touch:
			main.touch.ansicht_weiter()
		else:
			toggle_view()
	elif event.is_action_pressed("mount") and _playing():
		toggle_ride()
	elif event.is_action_pressed("haken") and _playing():
		fire_hook()
	elif event.is_action_pressed("ping") and _playing():
		if mob:
			_ping()
		else:
			main.funktionen.zeigen.an("ping")  # Update 216: tippen = zeigen, halten = Sprüche


var gesendet := []
var steht := 0


func _physics_process(delta: float) -> void:
	var mp := multiplayer.multiplayer_peer
	if mp == null or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	squash_t = max(0.0, squash_t - delta)
	if is_local():
		schleicht = main.schleichen.will(self)
		tick_vor = global_position
		if weich_an:
			pivot.position = pivot_fest
		_local_move(delta)
		pivot_fest = pivot.position
		_local_chop(delta)
		_weiter_pruefen(delta)
		if weak and main.film and main.film.an:
			weak.visible = false  # keine Zeichen am Baum, solange eine Szene läuft
		_local_shoot(delta)
		send_timer -= delta
		if send_timer <= 0.0:
			send_timer = 0.05
			var st := [position, yaw + koerper_ab, chopping, player_name, skin, int(riding) + 2 * int(gliding) + 4 * int(schleicht) + 8 * REITTIERE.find(reittier) + 32 * int(rutsch_t > 0.0) + 64 * int(kopf)]
			steht += 1
			if st != gesendet or steht >= 5:   # wer still steht, meldet sich nur viermal pro Sekunde
				steht = 0
				gesendet = st
				callv("rpc", ["sync_state"] + st)
	else:
		if kipp_t < 1.0:
			_kipp_schritt(delta)
		if stille >= 0.0:
			stille += minf(delta, 0.1)  # steht nur das eigene Spiel kurz, schläft keiner ein
			if schlaeft():
				chopping = false
		if position.distance_to(target_pos) > 15.0:
			position = target_pos  # nach Lag nicht ewig hinterherrutschen
		position = position.lerp(target_pos, min(1.0, delta * 12.0))
		yaw = lerp_angle(yaw, target_yaw, min(1.0, delta * 12.0))
		fern_t += delta
		var weg: float = position.distance_squared_to(main.local_player.position) if main.local_player else 0.0
		if (Engine.get_physics_frames() + peer_id) % (4 if weg > FERN[1] * FERN[1] else 2 if weg > FERN[0] * FERN[0] else 1) != 0:
			return  # nur die Haltung, der Ort läuft jedes Mal weiter
		delta = fern_t
	fern_t = 0.0
	_update_visuals(delta)
	if cam:
		_kamera_stoss(delta)  # Hackgeräusch der anderen kommt mit ihrem Treffer (hackgefuehl.baum_treffer)


## Das Bild kommt nicht im gleichen Takt wie das Rechnen (Handy 60, PC 120 mal pro Sekunde). Ohne das hier ruckt die Welt beim Laufen,
## am Handy bei 25 bis 50 Bildern, am PC bei 75, 144 oder 165. Verschiebt nur das Bild, läuft kurz vor dem Zeichnen (touch.gd, komfort.gd).
var tick_vor := Vector3.ZERO     # Ort und Kamera beim letzten Rechen-Takt
var pivot_fest := Vector3.ZERO
var weich_an := false
func weich() -> void:
	var weg := basis.inverse() * (tick_vor - global_position)  # kopfüber zeigt der eigene Körper andersherum
	weich_an = weg.length_squared() < 1.0 and is_physics_processing()  # weiter = versetzt worden
	var o := weg * (1.0 - Engine.get_physics_interpolation_fraction()) if weich_an else Vector3.ZERO
	if weich_an:
		pivot.position = pivot_fest + (o if first_person else Vector3(o.x, 0, o.z))
	model.position.x = o.x
	model.position.z = o.z


## Update 218: In der Kopfüber-Höhle (kopfhoehle.gd) läuft man auch an der Decke. Dafür dreht sich die ganze Figur mit Kamera um ihre
## Blickachse, der Schwung rechnet immer im eigenen Oben und Unten. Alle anderen Orte kennen nur Basis.IDENTITY.
const KOPF := Basis(Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1))
const KIPP_S := 1.9
const KIPP_MITTE := 1.1          # um diesen Punkt über den Füßen dreht sich die Figur
var kopf := false
var kipp_t := 1.0                # 0 bis 1, solange sie sich dreht
var kipp_alt := Basis()          # Lage vorher, schon mit dem neuen Blickwinkel
var kipp_achse := Vector3.FORWARD
var kipp_von := Vector3.ZERO
var kipp_ziel := Vector3.INF     # hier landen die Füße, INF = nur drehen (Figuren der anderen)


func kippen(an: bool, ziel := Vector3.INF, sofort := false) -> void:
	if kopf == an:
		return
	kopf = an
	kipp_achse = basis * Basis(Vector3.UP, yaw) * Vector3.FORWARD
	kipp_alt = basis * Basis(Vector3.UP, 2.0 * yaw)
	kipp_von = global_position + basis.y * KIPP_MITTE
	kipp_ziel = ziel
	yaw = -yaw  # so schaut man nach dem Umdrehen in dieselbe Richtung wie vorher
	target_yaw = yaw
	velocity = Vector3.ZERO
	lauf = Vector2.ZERO
	push = Vector3.ZERO
	hook_t = 0.0
	kipp_t = 0.0
	_kipp_schritt(KIPP_S if sofort else 0.0)


func _kipp_schritt(delta: float) -> void:
	kipp_t = minf(1.0, kipp_t + delta / KIPP_S)
	var ende := KOPF if kopf else Basis.IDENTITY
	var weg := smoothstep(0.0, 1.0, kipp_t)
	basis = ende if kipp_t >= 1.0 else (Basis(kipp_achse, PI * weg) * kipp_alt).orthonormalized()
	up_direction = ende.y
	if kipp_ziel.is_finite():
		global_position = kipp_von.lerp(kipp_ziel + ende.y * KIPP_MITTE, weg) - basis.y * KIPP_MITTE
		pitch = lerpf(pitch, 0.0, minf(1.0, delta * 3.0))
		pivot.rotation = Vector3(pitch, yaw, 0)


## Handy: Einmal auf die Axt getippt, dann hackt sie von allein weiter, bis man weggeht oder den Knopf lange hält.
## Runde 214 (Adrian: der Hacken-Knopf nervt am meisten): Sie bleibt an ihrem Baum, auch wenn man sich umschaut oder ein anderer davor rutscht.
## Man darf schon beim Hinlaufen tippen, und nach dem Fallen geht es am nächsten Baum gleich weiter.
const WEITER_SEK := 0.8        # so lange darf das Ziel kurz weg sein
const WEITER_SUCHT := 4.0      # so lange wartet sie auf den nächsten Baum
const FEST_VORN := 1.0         # aus den eigenen Augen (Bogenmaß): schaut man weiter weg, macht sie nur Pause
var weiter := false
var weiter_t := 0.0
var weiter_sucht := true       # noch kein Ziel, oder es ist gerade gefallen
var fest: Object               # das Ding, an dem gerade gehackt wird
var fest_key := ""
var fest_ort := Vector3.INF    # dort drin steckt die Axt
var koerper_ab := 0.0          # so weit dreht sich die Figur vom Blick weg zu ihrem Baum
func weiter_hacken() -> void:
	weiter = _axt_frei()
	weiter_t = 0.0
	weiter_sucht = not is_instance_valid(fest)


func _weiter_pruefen(delta: float) -> void:
	if not weiter:
		return
	if not _playing() or not _axt_frei():
		weiter = false
		return
	if _in_reichweite(_fest_treffer()):
		weiter_t = 0.0
		weiter_sucht = false
		return
	if not weiter_sucht and _fest_gefallen():
		weiter_sucht = true
		weiter_t = 0.0
	weiter_t += delta
	weiter = weiter_t < (WEITER_SUCHT if weiter_sucht else WEITER_SEK)


func _fest_gefallen() -> bool:
	return not main.tree_info(int(fest_key.substr(1))).get("alive", false) if key_is_tree(fest_key) else not is_instance_valid(fest)


## Strahl aus der Brust zu dem Ding, an dem man gerade hackt. Leer, wenn es weg, gefallen oder verdeckt ist
func _fest_treffer() -> Dictionary:
	if not is_instance_valid(fest) or _fest_gefallen():
		return {}
	var von := global_position + basis.y
	var hin := fest_ort + (fest_ort - von).normalized() * 0.5
	var q := PhysicsRayQueryParameters3D.create(von, hin, 1 | 2, [get_rid()])
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h if h.get("collider") == fest else {}


func _fest_halten(hit: Dictionary) -> void:
	fest = hit.collider
	fest_key = "t%d" % fest.get_meta("tree_index") if fest.has_meta("tree_index") else ""
	fest_ort = hit.position + (hit.position - global_position - basis.y).normalized() * 0.3


## Am Handy bleibt die Axt an ihrem Baum, bis er fällt, man weggeht oder neu tippt
func _fest_oder(hit: Dictionary) -> Dictionary:
	if not main.mobile or mob:
		return hit
	if not chopping:
		if not weiter:
			fest = null
		return hit
	if (klick_neu or Input.is_action_just_pressed("chop")) and _in_reichweite(hit):  # frisch getippt: das, worauf man schaut
		fest = null
	var alt := _fest_treffer()
	if _in_reichweite(alt):
		if first_person and absf(angle_difference(yaw, _yaw_nach(alt.position))) > FEST_VORN:
			chopping = false
			return hit
		return hit if hit.get("collider") == fest and _in_reichweite(hit) else alt
	if _in_reichweite(hit):
		_fest_halten(hit)
	elif weiter and not _gedrueckt("chop"):  # noch nicht da: nicht in die Luft hauen
		chopping = false
	return hit


func _yaw_nach(ort: Vector3) -> float:
	return atan2(global_position.x - ort.x, global_position.z - ort.z)


## Seine Verbindung ist weg oder sein Spiel steht: netzwelt.gd räumt die Figur nach kurzer Zeit weg
func schlaeft() -> bool:
	return stille > NICKT


## Im Zug, im Laster, auf Floß und Lore: da bewegt sich das Ding, nicht die Figur
func _faehrt_mit() -> bool:
	return ride_t >= 0.0 or main.laster and main.laster.platz_von(peer_id) >= 0 or main.draussen and main.draussen.bahn.platz_von(peer_id) >= 0


## Auf Floß, Lore, Laster und unter Wasser steckt die Axt weg
func haende_voll() -> bool:
	var wrack = main.draussen.insel.wrack if main.draussen and main.draussen.insel else null
	return _faehrt_mit() or is_local() and wrack != null and wrack.taucht


## Lampe, Name und Krone: reicht jedes achte Mal (Update 214, zahlt die neuen Bewegungen)
func _schild() -> void:
	lamp.visible = main.is_night() or (main.cave_of(global_position) >= 0 and main.zw_lvl("helm") > 0)
	if skin < 0:
		_apply_skin(0)
	var eng := false  # stehen zwei nebeneinander, liefen die Titel ineinander: dann nur die Namen
	for p in get_parent().get_children():
		if p != self and p is Node3D and p.position.distance_squared_to(position) < 12.0:
			eng = true
			break
	var ttl: String = "" if eng else main.title_of(player_name)
	name_label.text = "Level %d  %s" % [int(main.prog.get("lvl", 0)) + 1, player_name] + ("\n« %s »" % ttl if ttl != "" else "")  # Update 115: Holzfäller-Level am Namen
	crown.visible = main.stats.size() > 1 and main.top_name() == player_name and not (is_local() and first_person)


func _update_visuals(delta: float) -> void:
	var zum_baum: bool = is_local() and chopping and is_instance_valid(fest) and not first_person and not kopf
	koerper_ab = lerp_angle(koerper_ab, angle_difference(yaw, _yaw_nach(fest_ort)) if zum_baum else 0.0, minf(1.0, delta * 14.0))
	model.rotation.y = yaw + koerper_ab + (PI if has_meta("front") else 0.0)  # front: nur fuer Bilder, Figur schaut in die Kamera
	schild_n = (schild_n + 1) % 8
	if schild_n == 1:
		_schild()
	crown.rotation.y += delta
	var tier: int = main.tool_tier()
	var has_saw: bool = main.saege_hand(player_name)
	if tier != shown_tier:
		shown_tier = tier
		stufen_zier(tier)
		for i in tools.size():
			tools[i].visible = i == tier and not hammer.visible and shown_sammel < 0
			if view_tools.size() > i:
				view_tools[i].visible = tools[i].visible
	var bm: bool = is_local() and main.build_mode
	var sid: int = main.aexte.hand_modell(player_name) if main.aexte else -1
	schwert_t = maxf(0.0, schwert_t - delta)
	if schwert_t > 0.0:
		sid = SCHWERT_ID
	elif main.wz2 and main.wz2.modus(self) == "spitz":  # Update 86: Spitzhacke am Steinbaum / an der Erzader
		sid = SPITZ_ID
	var fort: bool = main.handwerk != null and main.handwerk.axt_weg(peer_id) or main.funktionen != null and main.funktionen.stumpfsitz.axt_weg(peer_id)  # geworfen oder vom sturen Baum gefangen
	if sid != shown_sammel or (sid >= 0 and sammel.visible == bm and not fort):
		shown_sammel = sid
		if sid >= 0:
			sammel.mesh = main.schwert_mesh() if sid == SCHWERT_ID else (main.wz2.hand_mesh("spitz") if sid == SPITZ_ID else main.aexte.mesh(sid, player_name))
			if vsammel:
				vsammel.mesh = sammel.mesh
			stufen_zier(tier)
		main.beute.verrueckt.x217.halten(self)  # Runde 217: Funken an der Wunderkerze
		sammel.visible = sid >= 0 and not bm
		if vsammel:
			vsammel.visible = sammel.visible
		for i in tools.size():
			tools[i].visible = i == tier and not bm and sid < 0
			if view_tools.size() > i:
				view_tools[i].visible = tools[i].visible
	if hammer.visible != bm:
		hammer.visible = bm
		if vhammer:
			vhammer.visible = bm
		for i in tools.size():
			tools[i].visible = not bm and i == tier and shown_sammel < 0
			if view_tools.size() > i:
				view_tools[i].visible = tools[i].visible
	if fort:  # auch Opas und gefundene Äxte sind dann nicht mehr in der Hand
		for a in [sammel, vsammel] + tools + view_tools:
			if a:
				a.visible = false
	hammer_t = maxf(0.0, hammer_t - delta)
	var rk: String = main.rune_glow()  # Update 36: verzaubertes Werkzeug leuchtet
	if rk != shown_rune:
		shown_rune = rk
		for t in tools + view_tools:
			main.rune_sockel(t, rk, rune_mats, peer_id)  # Update 98: Runen als Steine in Fassungen am Axtkopf
	if not rune_mats.is_empty():  # Update 91: Runen laden sich beim Hacken auf und klingen langsam ab
		rune_lad = move_toward(rune_lad, 1.0 if chopping else 0.0, delta * (2.5 if chopping else 0.6))
		main.rune_leuchten(rune_mats, rune_lad)
	var wl: int = main.weapon_level - 1
	if wl != shown_weapon:
		shown_weapon = wl
		for i in weapons.size():
			weapons[i].visible = i == wl
	_transport_visuals()
	# Laufanimation aus der echten Bewegung (klappt auch fuer fremde Figuren)
	var moved := Vector2(position.x - last_pos.x, position.z - last_pos.z).length() / maxf(delta, 0.0001)
	last_pos = position
	var im_laster: int = main.laster.platz_von(peer_id) if main.laster else -1
	var faehrt := _faehrt_mit()
	if faehrt:
		moved = 0.0  # im Zug, im Laster und auf dem Floß steht und sitzt man still, sonst rennt und hüpft die Figur auf der Stelle
	var bank: bool = main.draussen and main.draussen.bahn.auf_bank(peer_id) or main.funktionen and (main.funktionen.hausbesuch.sitzt.has(peer_id) or main.funktionen.stumpfsitz.sitzt.has(peer_id)) or im_laster >= 0  # Update 172: Bank in der Waldbahn, Update 182: Stuhl im Haus
	bew.vor(delta, faehrt or bank)
	var ride_y := grund_y() + (sitz_y if bank else 0.0) - sink
	arm_l.scale = Vector3.ONE  # arm_zu macht sie an einem dicken Bauch länger
	arm_r.scale = Vector3.ONE
	var k := minf(1.0, delta * 12.0)
	bew.laufen(delta, moved, ride_y, int(main.carry.get(peer_id, 0)) > 0)
	if riding and moved > 0.5:
		model.position.y = ride_y + stufe_y + absf(sin(walk_t)) * 0.16  # auf Kapi: galoppieren
	if moved > 0.5 and is_local() and not riding and not gliding and is_on_floor() and signf(sin(walk_t)) != step_s:
		step_s = signf(sin(walk_t))
		main.footstep(global_position, moved if not schleicht else -24.0)  # Tempo macht die Lautstärke: auf Zehenspitzen fast nichts
	if emote_t > 0.0:
		emote_t -= delta
		match emote_kind:
			"jump":
				model.position.y = ride_y + absf(sin(emote_t * 8.0)) * 0.45
				bew.knie = Vector2(-0.9, -1.1) * absf(sin(emote_t * 8.0))
			"lach":
				model.position.y = ride_y + absf(sin(emote_t * 22.0)) * 0.1
				bew.redet = maxf(bew.redet, 0.1)
				bew.elle.x = 1.5  # hält sich den Bauch
				arm_l.rotation.x = 0.55
			"wink":
				arm_l.rotation.x = 2.55
				arm_l.rotation.z = -0.3
				bew.elle.x = 0.45 + sin(emote_t * 14.0) * 0.4
			"zeig":
				arm_l.rotation.x = 1.6
			"nein":
				head.rotation.y = sin(emote_t * 11.0) * 0.55
			"tanz":  # Update 41: Disco-Huefte, Arme abwechselnd hoch
				var b := sin(emote_t * 9.0)
				model.position.y = ride_y + absf(b) * 0.18
				arm_l.rotation.x = lerpf(0.4, 2.6, smoothstep(-0.35, 0.35, b))
				leg_l.rotation.x = maxf(0.0, b) * 0.6
				leg_r.rotation.x = maxf(0.0, -b) * 0.6
				bew.knie = Vector2(-1.0 * maxf(0.0, b), -1.0 * maxf(0.0, -b))
				bew.elle = Vector2(0.7 - 0.3 * b, 0.7 + 0.3 * b)
			"gitarre":
				model.position.y = ride_y + absf(sin(emote_t * 12.0)) * 0.08
				arm_l.rotation.x = 1.3 + sin(emote_t * 3.0) * 0.15
				leg_l.rotation.x = 0.35
				leg_r.rotation.x = -0.35
			"polka":  # Holzfaeller-Polka: huepfen, Knie hoch
				var q := sin(emote_t * 7.0)
				model.position.y = ride_y + absf(q) * 0.3
				leg_l.rotation.x = maxf(0.0, q) * 1.2
				leg_r.rotation.x = maxf(0.0, -q) * 1.2
				bew.knie = Vector2(-1.6 * maxf(0.0, q), -1.6 * maxf(0.0, -q))
				arm_l.rotation.x = 0.8 + q * 0.5
	_schlag_bild(delta, has_saw)
	var carrying: bool = int(main.carry.get(peer_id, 0)) > 0
	if main.look:
		main.look.gang(self, moved, delta)  # Update 69: Gangart, Jubel-Pose, Essen, Karte
	bew.arme_seite()
	if chopping != hackte:  # beide Hände an der Axt, die Waffe wandert so lange auf den Rücken
		hackte = chopping
		weapon_pivot.visible = not chopping
	if chopping and has_saw:
		swing += delta * 25.0
		arm_r.rotation.x = 1.2 + sin(swing * 2.0) * (0.10 if im_holz() else 0.03)
		arm_l.rotation.x = 1.05 + sin(swing * 2.0 + 0.6) * (0.08 if im_holz() else 0.02)
		bew.elle = Vector2(0.5, 0.3)
	elif chopping or stuck or absf(hub) > 0.03:  # beidhändig, der ganze Körper geht mit
		bew.hacken(maxf(hub, 0.0), maxf(-hub, 0.0), moved < 0.5 and not riding, ride_y)
	else:
		var rest: float = 0.9 if has_saw else bew.arm_r_ziel
		if carrying and not has_saw:
			rest = 1.95  # v33: haelt den Stamm auf der Schulter fest
			bew.elle.y = 1.3
		arm_r.rotation.x = lerpf(arm_r.rotation.x, rest, k)
	if hammer_t > 0.0:  # Update 59: Hammerschlag beim Bauen
		arm_r.rotation.x = 0.4 + sin(hammer_t / 0.35 * PI) * 1.9
	if emote_t > 0.0 and not chopping:  # Update 41: rechte Hand beim Tanzen
		match emote_kind:
			"tanz":
				arm_r.rotation.x = 0.4 if sin(emote_t * 9.0) > 0.0 else 2.6
			"gitarre":
				arm_r.rotation.x = 0.9 + sin(emote_t * 26.0) * 0.35  # schrammeln
			"polka":
				arm_r.rotation.x = 0.8 - sin(emote_t * 7.0) * 0.5
	if view_pivot:
		_viewmodel(delta, moved, chopping, has_saw)
	_idle_anim(delta, moved)
	if riding:  # sitzen: Beine nach vorn
		leg_l.rotation = Vector3(1.25, 0, 0)
		leg_r.rotation = Vector3(1.25, 0, 0)
		bew.knie = Vector2(-0.3, -0.3)
		if kapi:
			kapi.position.y = (model.position.y - ride_y) * 0.4 - main.funktionen.kapimehr.tief(self)
			kapi.bewegen(delta, moved, "panzer" if rutsch_t > 0.0 and reittier == "troedel" else "")
			if reittier == "strauss" and first_person and is_local():  # sonst steht der lange Hals mitten im Bild
				kapi.kopf.rotation.x = -0.95
	if bank:
		leg_l.rotation = Vector3(1.35, 0, 0)
		leg_r.rotation = Vector3(1.35, 0, 0)
		bew.knie = Vector2(-0.45 - 0.12 * sin(walk_t + idle_t), -0.45)
	if im_laster == 0:  # linke Hand ans Lenkrad, in der rechten liegt die Axt
		arm_l.rotation.x = 1.2
	elif im_laster >= 2:  # auf der Ladefläche ist kein Sitz: auf den Brettern
		model.position.y = -0.42 + sitz_y
	if gliding:  # Arme hoch an den Gleiter
		arm_l.rotation.x = PI
		arm_r.rotation.x = PI
		bew.elle = Vector2.ZERO
	var n: int = main.carry.get(peer_id, 0)
	var zs: PackedByteArray = main.carry_z.get(peer_id, PackedByteArray())
	for i in back_logs.size():
		if i < n:  # Update 85: jeder Stamm in der Farbe seines Baums. Update 225: auf dem Rücken sieht man nur den Sack (vollsack.gd), die Stämme liegen nur beim Sitzen daneben
			var mat: Material = main.guete.mat(zs[i] if i < zs.size() and zs[i] > 0 else main.unlocked_zone, main.guete.q_von(peer_id, i))  # Update 121: Güte
			if back_logs[i].material_override != mat:
				back_logs[i].material_override = mat
	hock = move_toward(hock, 1.0 if schleicht else 0.0, delta * 5.5)
	if hock > 0.0:
		main.schleichen.hocke(self, moved)
	if ruck_t > 0.0:  # Update C: der neue Stamm drückt den Stapel kurz zusammen
		ruck_t = maxf(0.0, ruck_t - delta * 5.0)
	main.hs.ms.haltung(self)  # Update 222: Meisterschlag
	if main.funktionen:
		main.funktionen.stimmung.haltung(self, moved, delta)  # Update 223: Späne im Bart, voller Rucksack
	bew.merken()
	var nick := model.rotation
	if has_meta("foto_pose") and main.funktionen:
		main.funktionen.fotos.pose_anwenden(self)  # Update 132
	if has_meta("holztafel"):
		main.holztafel.arm(self)
	if main.funktionen:
		main.funktionen.gitarre.arme(self)  # Update 149: eigene Gitarre in der Hand oder auf dem Rücken
		main.funktionen.team.pose(self)  # Update 161: Handschlag, Tanz, Huckepack, Wippe
		main.funktionen.festwiese.haltung(self)  # Update 170: Zirkus und Wettkampf
		main.funktionen.sondertag.haltung(self, moved, delta)  # Update 213
		main.funktionen.schattentheater.arme(self)
		main.funktionen.stumpf.haltung(self)  # Update 223: der Wurzelhaken
		main.funktionen.stumpfsitz.haltung(self)
	var sy := 0.3 if squash_t > 0.0 else 1.0 - 0.16 * hock
	model.scale = model.scale.lerp(Vector3(1.0 / sqrt(sy), sy, 1.0 / sqrt(sy)) * gr * float(bau.g) * form, min(1.0, delta * 15.0))
	if gr < 1.0:
		model.position.y *= gr
	if main.funktionen:
		main.funktionen.statue.haltung(self)  # Update 213
	if model.visible:
		bew.nach(delta, emote_kind if emote_t > 0.0 else idle_kind, int(chopping) + 2 * int(riding) + 4 * int(cheer_t > 0.0) + 8 * int(bank or gliding), model.rotation != nick)
	if umhang:  # weht beim Rennen, liegt beim Sitzen auf. Mit Holz oder Gitarre auf dem Rücken bleibt er dicht am Körper
		var frei: bool = n == 0 and not model.has_node("EigeneGitarre")
		weht = lerpf(weht, clampf(moved / 9.0, 0.0, 1.0) if frei else 0.0, minf(1.0, delta * 5.0))
		umhang.set_shader_parameter("wehen", weht)
		umhang.set_shader_parameter("lupf", smoothstep(0.5, 1.2, minf(leg_l.rotation.x, leg_r.rotation.x)))


## v31: Pausen-Animationen, Kopf schaut zu Mitspielern, Jubel, Landestaub
# Update 89: Ego-Hand weich animieren (Ausholen, Schlag, Zurueckfedern, Nachschwingen beim Umschauen)
## w_3: Wer nur läuft oder schaut, soll den Wald sehen. Beim Hacken oder vor einem Baum ist das Werkzeug sofort oben.
## Rein fürs Auge, der Schlag selbst rechnet woanders
func _werkzeug_tief(delta: float, tut_was: bool) -> float:
	var vor_was: bool = bool(main.aim_info.get("near", false)) or (main.aim_info.is_empty() and main.aim_text != "")
	_vm_ruhe = 0.0 if tut_was or vor_was or main.build_mode else _vm_ruhe + delta
	_vm_tief = move_toward(_vm_tief, 1.0 if _vm_ruhe > VM_WARTEN else 0.0, delta * (1.4 if _vm_ruhe > VM_WARTEN else 12.0))
	return smoothstep(0.0, 1.0, _vm_tief) if main.mobile else 0.0   # am PC bleibt sie, wo sie ist


func _viewmodel(delta: float, moved: float, chopping: bool, has_saw: bool) -> void:
	var tief_alt := smoothstep(0.0, 1.0, _vm_tief) if main.mobile else 0.0
	var tief := _werkzeug_tief(delta, chopping or stuck or hammer_t > 0.0 or absf(hub) > 0.03)
	_vm_t += delta
	var yaw: float = cam.global_rotation.y
	var pitch: float = cam.global_rotation.x
	var d := Vector2(wrapf(yaw - _vm_yaw, -PI, PI), pitch - _vm_pitch)
	_vm_yaw = yaw
	_vm_pitch = pitch
	if main.mobile:
		_vm_schwung += (((d * 2.5).limit_length(0.12) - _vm_sway) * 120.0 - _vm_schwung * 12.0) * minf(delta, 0.04)   # Update 214: schwingt kurz über und kommt zurück
		_vm_sway += _vm_schwung * minf(delta, 0.04)
	else:   # Update 218 (Adrian: "schwammig"): mit der Maus sitzt die Axt fest im Bild, nur ein Hauch zieht nach und nichts schwingt über
		_vm_sway = _vm_sway.lerp((d / maxf(delta, 0.001) * 0.004).limit_length(0.03), 1.0 - exp(-delta * 25.0))
	_vm_halt = move_toward(_vm_halt, 0.0 if has_saw or chopping or stuck or hammer_t > 0.0 or absf(hub) > 0.03 else 1.0, delta * 7.0)
	var ruht := smoothstep(0.0, 1.0, _vm_halt)
	var ort: Vector3 = vm_ort.lerp(vm_ruhe[0], ruht)
	var dreh: Vector3 = vm_dreh.lerp(vm_ruhe[1], ruht)
	var ding := view_pivot.get_node_or_null("LeisteHand") as Node3D
	if ding and ding.visible and not main.mobile:   # Update 224: Banane, Trank und Kleinkram lagen wie die ruhende Axt fast ganz unter dem Bildrand
		ort = VM_DING
		dreh = Vector3(0.1, 0.3, 0.0)
	var f: float = minf(1.0, delta * 9.0)
	var rx: float = dreh.x + sin(_vm_t * 1.6) * 0.012  # ruhiges Atmen
	var aus := 0.0   # ausgeholt
	var rein := 0.0  # im Holz
	if not has_saw and (chopping or stuck or absf(hub) > 0.03):
		var weit := clampf(schlag_cd / 0.36, 0.55, 1.0)  # flinke Äxte schlagen kürzer
		aus = maxf(hub, 0.0) * weit
		rein = maxf(-hub, 0.0) * weit
		view_pivot.rotation.x = rx + aus * 0.55 - rein * (0.62 if main.mobile else 0.95)  # Handy: sonst liegt der Arm quer im Bild
		view_pivot.rotation.z = dreh.z - aus * 0.3 + rein * 0.42
	elif chopping:
		view_pivot.rotation.x = lerpf(view_pivot.rotation.x, rx + sin(swing * 2.0) * 0.04, minf(1.0, delta * 14.0))
		view_pivot.rotation.z = lerpf(view_pivot.rotation.z, dreh.z, f)
	elif hammer_t > 0.0:
		var h: float = sin(hammer_t / 0.35 * PI)
		view_pivot.rotation.x = rx - h * h * 0.8
		view_pivot.rotation.z = lerpf(view_pivot.rotation.z, dreh.z, f)
	else:
		view_pivot.rotation.x = lerpf(view_pivot.rotation.x, rx, f)
		view_pivot.rotation.z = lerpf(view_pivot.rotation.z, dreh.z, f)
	view_pivot.rotation.y = dreh.y - _vm_sway.x * 0.5 + rein * 0.35
	var bob := 0.0
	var side := 0.0
	if moved > 0.5:  # weiche Acht beim Gehen statt Zittern
		bob = -absf(sin(walk_t)) * 0.022
		side = sin(walk_t) * 0.012
	bob -= maxf(bew.duck, 0.0) * 0.07 + clampf(bew.vy * 0.006, -0.03, 0.03) * bew.luft   # die Hand hängt beim Abheben nach und federt bei der Landung
	var jit: float = randf_range(-0.03, 0.03) * ratter if has_saw else 0.0  # Kettensäge rüttelt, im Holz am stärksten
	view_pivot.rotation.z += randf_range(-0.02, 0.02) * ratter if has_saw else 0.0
	var g: float = minf(1.0, delta * 12.0)
	view_pivot.position.x = lerpf(view_pivot.position.x, ort.x + side - _vm_sway.x * 0.15 + jit + aus * 0.05 - rein * 0.16, g)
	view_pivot.position.y = -0.36 * tief + lerpf(view_pivot.position.y + 0.36 * tief_alt, ort.y + bob + _vm_sway.y * 0.12 + aus * 0.07 + rein * 0.05, g)
	view_pivot.position.z = ort.z + aus * 0.06 - rein * 0.1
	main.haende.ellbogen(hand, Vector3(0.4, -1.1, -0.7) if main.mobile else Vector3(1.3, -0.95, -0.45))  # am PC ist rechts Platz: der Arm knickt kaum

func _idle_anim(delta: float, moved: float) -> void:
	var k := minf(1.0, delta * 6.0)
	var busy: bool = moved > 0.5 or _faehrt_mit() or main.funktionen and (main.funktionen.hausbesuch.sitzt.has(peer_id) or main.funktionen.stumpfsitz.sitzt.has(peer_id)) or chopping or riding or gliding or emote_t > 0.0 or schleicht or main.schleichen.haelt(peer_id) or (is_local() and main.schrank and main.schrank.aktiv)  # Update 88: im Kleiderschrank nicht hinsetzen
	if cheer_t > 0.0:
		cheer_t -= delta
		bew.jubeln(grund_y())
		return
	if schlaeft():
		busy = false
		idle_kind = "sitzen"
	elif busy:
		idle_t = 0.0
		idle_kind = ""
		idle_next = randf_range(5.0, 8.0)
	else:
		idle_t += delta
		idle_next -= delta
		if idle_next <= 0.0:
			idle_next = randf_range(3.0, 5.0)
			idle_kind = bew.pause_neu(idle_t > 18.0) if idle_kind == "" or idle_t > 18.0 else ""  # dazwischen steht er einfach da
			if self == main.local_player:
				pass  # Update 224: über dem eigenen Kopf schwebt nichts, das Gähnen und Pfeifen sehen nur die anderen
			elif idle_kind == "pfeifen" and main.has_method("float_text"):
				main.float_text(global_position + Vector3(0.3, 2.8, 0), "♪ ♫", Color(1, 1, 0.7), 60)
			elif idle_kind == "gaehnen":
				main.float_text(global_position + Vector3(0.3, 2.8, 0), "*gähn*", Color(0.9, 0.9, 1.0), 48)
	var look := 0.0  # Kopf dreht sich zum naechsten Mitspieler
	var best := 9.0
	for o in get_parent().get_children():
		if o != self and o is Node3D:
			var d: float = o.global_position.distance_to(global_position)
			if d < best:
				best = d
				var to: Vector3 = o.global_position - global_position
				look = wrapf(atan2(-to.x, -to.z) - yaw, -PI, PI)
	head.rotation.y = lerpf(head.rotation.y, clampf(look, -0.9, 0.9) if not busy else 0.0, k)
	var hx := 0.0
	pose_w = lerpf(pose_w, 1.0 if idle_kind != "" else 0.0, k)
	var w := pose_w
	match idle_kind:
		"sitzen":  # Update 88 (Adrian: "Hinsetzen schöner"): locker auf den Boden, Beine leicht auseinander, auf die Hände gestuetzt
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 1.45, w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 1.95, w)  # ein Knie ist hochgestellt
			bew.knie = Vector2(-0.12, -0.85) * w
			bew.elle = bew.elle.lerp(Vector2.ZERO, w)
			leg_l.rotation.z = lerpf(leg_l.rotation.z, -0.22, w)
			leg_r.rotation.z = lerpf(leg_r.rotation.z, 0.22, w)
			model.position.y = lerpf(model.position.y, -0.46 + sitz_y, w)
			arm_l.rotation.x = lerpf(arm_l.rotation.x, -0.55, w)
			arm_r.rotation.x = lerpf(arm_r.rotation.x, -0.55, w)
			arm_l.rotation.z = lerpf(arm_l.rotation.z, -0.4, w)
			arm_r.rotation.z = lerpf(arm_r.rotation.z, 0.4, w)
			hx = 0.1 + sin(idle_t * 0.7) * 0.06  # schaut entspannt nach oben, atmet
			model.scale.y = lerpf(model.scale.y, float(bau.g) * (1.0 + sin(idle_t * 1.8) * 0.012), w)
			if schlaeft():  # der Kopf sinkt auf die Brust
				hx = -0.6
		"":
			pass
		_:
			hx = bew.pause(idle_kind, w)
	head.rotation.x = lerpf(head.rotation.x, hx, k)
	if is_local():
		if not is_on_floor():
			air_t += delta
		else:
			if air_t > 0.4:  # Landestaub
				main.chips(global_position + Vector3(0, 0.1, 0), Color(0.62, 0.5, 0.36), 14)
				squash_t = maxf(squash_t, 0.0)
				model.scale = Vector3(1.08, 0.9, 1.08) * gr * float(bau.g) * form  # den Rest machen die Knie (bewegung.gd)
			air_t = 0.0


func cheer() -> void:
	cheer_t = 1.1


func _local_move(delta: float) -> void:
	if kipp_t < 1.0:  # Update 218: dreht sich gerade um
		_kipp_schritt(delta)
		return
	var look := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if look.length() > 0.18 and not mob and main.steuert():  # Controller: rechter Stick schaut
		var ps: float = 2.6 * float(main.cfg.sens_pad) * delta
		yaw -= look.x * ps
		pitch = _neigung(pitch - look.y * ps * 0.7)
	if main.laster and main.laster.faehrt_mich(self, delta):  # Update 106: sitzt im Holzlaster
		return
	if main.draussen and main.draussen.bahn.faehrt_mich(self):  # Update 172: sitzt in der Waldbahn
		return
	if main.funktionen and main.funktionen.bandtour.faehrt_mich(self, delta):  # Update 172: hinten auf dem Bandwagen
		return
	if main.funktionen and (main.funktionen.team.haelt(self, delta) or main.funktionen.festwiese.haelt(self) or main.funktionen.hausbesuch.haelt(self) or main.funktionen.stumpfsitz.haelt(self) or main.funktionen.schlafplatz.haelt(self)) \
			or main.draussen and main.draussen.insel.wrack.schwimmt(self, delta):  # Update 161: Huckepack, Wippe, Flug in den Teich; Update 166: tauchen
		return
	if main.kreativ.flug and ride_t < 0.0:
		main.kreativ.fliege(self, delta)
		return
	if ride_t >= 0.0:  # Update 43: Floss / Seilbahn faehrt dich
		main.funktionen.team.paddeln()  # Update 161
		ride_t = minf(1.0, ride_t + delta / ride_dur)
		var rk := ride_t * ride_t * (3.0 - 2.0 * ride_t)
		global_position = main.minen2.lore_pos(rk) + Vector3(0, 0.7, 0) if main.ride_kind == "lore" else main.draussen.spaet.fahrt_pos(ride_t) if main.ride_kind == "spaet" else main.draussen.neu.teile.pilze.fahrt_pos(ride_t) if main.ride_kind == "pilz" else main.funktionen.otterbach.fahrt_pos(ride_t) if main.ride_kind == "otter" else ride_a.lerp(ride_b, rk) - Vector3(0, ride_sag * sin(PI * rk), 0)  # Update 67: Lore-Achterbahn
		velocity = Vector3.ZERO
		pivot.rotation = Vector3(MOB_PITCH, 0, 0) if mob else Vector3(pitch, yaw, 0)
		if ride_t >= 1.0:
			ride_t = -1.0
			main.ride_done()
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if squash_t > 0.0 or not _playing():
		input = Vector2.ZERO  # plattgemacht oder im Menue: nicht bewegen
	var dir := (Basis(Vector3.UP, 0.0 if mob else yaw) * Vector3(input.x, 0, input.y))
	if mob:
		dir = dir.limit_length(1.0)  # Joystick: halb gedrueckt = langsamer laufen
		if dir.length() > 0.1:
			yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), minf(1.0, delta * 12.0))
	else:
		dir = dir.limit_length(1.0) if main.mobile else dir.normalized()
	var speed := SPRINT if Input.is_action_pressed("sprint") and not schleicht else WALK
	if main.has_buff("speed"):
		speed *= 1.6  # Kokosnuss
	if riding:
		speed *= reit_tempo()
		if rutsch_t > 0.0 and dir.length() < 0.2:
			dir = Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
	rutsch_t = maxf(0.0, rutsch_t - delta) if riding else 0.0
	rutsch_cd -= delta
	speed *= 1.0 + 0.04 * main.u("laufen") + 0.03 * main.ps(peer_id, "tempo") + 0.01 * main.role_lvl(peer_id, "traeger")
	if main.tiere:
		speed *= main.tiere.speed_mult(player_name)  # Update 62: Kapi-Begleiter
	if main.funktionen and is_local():
		speed *= main.funktionen.speed_mult(riding)  # Update 125: Bananen-Limo, Wirts-Spezial, satter Kapi
	if is_local():
		speed *= main.faehig.tempo(self)  # Update 149: Rückenwind
	if main.welt3 and is_local():
		speed *= main.welt3.speed_mult()  # Update 91: Schlamm bremst
	if main.holz2 and is_local():
		speed *= main.holz2.speed_mult()  # Update 92: Schubkarre / Riesenstamm
	speed *= main.schleichen.speed_mult(self) * main.grossmomente.tempo(self)
	if main.draussen and is_local():
		speed *= main.draussen.spaet.dinge[25].wehr.tempo()  # Update 185: Harz klebt, Steigeisen am Mega-Baum
	var boden := is_on_floor()
	var soll := Vector2(dir.x, dir.z) * speed
	if main.funktionen and main.funktionen.eis and not riding and main.funktionen.eis.auf_eis(global_position):   # Runde 217: glatt
		lauf = main.funktionen.eis.gleiten(lauf, soll, delta)
	else:
		lauf = soll if main.mobile else lauf.move_toward(soll, maxf(speed, WALK) * delta / (ANLAUF if boden else ANLAUF_LUFT))
	velocity.x = lauf.x + push.x
	velocity.z = lauf.y + push.z
	boden_t = KANTE_S if boden else boden_t - delta
	sprung_t = SPRUNG_S if Input.is_action_just_pressed("jump") and _playing() else sprung_t - delta
	push = push.move_toward(Vector3.ZERO, delta * 22.0)
	gliding = false
	if hook_t > 0.0:  # Enterhaken zieht dich hin
		hook_t -= delta
		var to := hook_pos - global_position
		velocity = to.normalized() * HOOK_SPEED
		if to.length() < 1.6 or hook_t <= 0.0:
			hook_t = 0.0
			velocity = Vector3(velocity.x * 0.3, 3.0, velocity.z * 0.3)
	elif boden or boden_t > 0.0 and sprung_t > 0.0 and velocity.y <= 0.0:
		air_jump = true
		mondflug = false
		if sprung_t > 0.0 and squash_t <= 0.0 and _playing():
			sprung_t = 0.0
			boden_t = 0.0
			if riding and reittier == "troedel":
				_rutschen()
			else:
				velocity.y = main.funktionen.sondertag.sprung(self, JUMP * (1.0 + 0.06 * main.u("sprung")) * main.sprung_wunder() * (1.0 if not riding else (1.5 if reittier == "strauss" else 1.25)))
	else:
		velocity.y -= GRAVITY * delta * (0.5 if mondflug else 1.0)  # Update 213: Mondsprung
		if air_jump and not riding and (main.u("doppelsprung") > 0 or main.draussen.spaet.fund.luftsprung()) and Input.is_action_just_pressed("jump") and _playing():  # Update 51
			air_jump = false
			sprung_t = 0.0
			velocity.y = main.funktionen.sondertag.sprung(self, JUMP * (1.0 + 0.06 * main.u("sprung")) * main.sprung_wunder())
			main.play_sfx("pop", null, -6.0, 1.4)
			main.chips(global_position, Color(0.95, 0.95, 0.9), 8)
		if (main.has_gear("gleiter") or has_meta("blatt216")) and not riding and velocity.y < 0.0 and ((Input.is_action_pressed("jump") and _playing()) or has_meta("shot_glide") or has_meta("blatt216")):  # Update 216: das Blatt vom Kletterbaum (fern216.gd)
			gliding = true
			velocity.y = maxf(velocity.y, -GLIDE_FALL)
			var fwd := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
			velocity.x = velocity.x * 0.5 + fwd.x * GLIDE_SPEED * 0.5
			velocity.z = velocity.z * 0.5 + fwd.z * GLIDE_SPEED * 0.5
	if is_local() and Input.is_action_pressed("jump") and _playing() and main.werkstatt and main.werkstatt.at_ladder(global_position):
		velocity.y = 3.2  # Update 59: Leiter hochklettern
		air_jump = false
	hook_cd = maxf(0.0, hook_cd - delta)
	pivot.position.y = (auge_y() + ritt_y() - 0.55 * smoothstep(0.0, 1.0, hock)) * auge_k
	if auge_k < 1.0:
		main.grossmomente.bewegen(self, dir)
	stufe_y = lerpf(stufe_y, 0.0, minf(1.0, delta * 14.0))
	pivot.position.y += stufe_y - sink * 0.8
	if riding and main.funktionen.kapimehr.im_meer(self):  # Update 216: das Kapi schwimmt
		main.funktionen.kapimehr.schwimm(self, delta)
	var vorher := global_position
	velocity = basis * velocity
	move_and_slide()
	velocity = basis.inverse() * velocity
	if get_platform_velocity().length() > SCHLEUDER:  # stand auf dem Kopf eines Freundes, der gerade weit weg gesprungen ist
		global_position = vorher
		velocity = Vector3.ZERO
	if boden and hook_t <= 0.0 and not kopf:
		_stufe_hoch(dir)
	_nicht_hochheben(delta)
	_freikommen(delta, soll)
	_rope_tick()
	pivot.rotation = Vector3(MOB_PITCH, 0, 0) if mob else Vector3(pitch, yaw, 0)
	if position.y < -20.0:
		position = main.SPAWN
		velocity = Vector3.ZERO


## Bordstein, Podest, Türschwelle: über alles, was niedriger als das Knie ist, geht man einfach drüber, statt davor stehen zu bleiben.
func _stufe_hoch(dir: Vector3) -> void:
	if auge_k < 1.0 or velocity.y > 0.1 or dir.length_squared() < 0.04 or not is_on_wall() or get_wall_normal().dot(dir) > -0.3 * dir.length():
		return
	var hoch := Vector3(0, STUFE, 0)
	var vor := dir.normalized() * 0.18  # so weit, dass die runde Kapsel oben wirklich steht und nicht zurückrutscht
	var k := KinematicCollision3D.new()
	if test_move(global_transform, hoch) or test_move(global_transform.translated(hoch), vor) or not test_move(global_transform.translated(hoch + vor), -hoch, k):
		return
	var h := STUFE + k.get_travel().y
	if h < 0.03 or k.get_normal().y < 0.7 or k.get_collider() is CharacterBody3D:
		return
	global_position += vor + Vector3(0, h, 0)
	stufe_y -= h
	tick_vor.y += h  # sonst nickt das Bild in der Ich-Sicht (weich)


const KLEMM_S := 3.0            # so lange will einer laufen und kommt keinen Schritt voran
var klemm_t := 0.0
var klemm_ort := Vector3.INF


## Update 224: Wer läuft und trotzdem nicht wegkommt, wird von selbst frei. An einer Wand lehnen zählt nicht, da geht es ja in eine andere Richtung weiter.
func _freikommen(delta: float, soll: Vector2) -> void:
	if soll.length() < 0.5 or not global_position.distance_to(klemm_ort) < 0.3:
		klemm_t = 0.0
		klemm_ort = global_position
		return
	klemm_t += delta
	if klemm_t < KLEMM_S:
		return
	klemm_t = 0.0
	var hier := global_transform.translated(Vector3(0, 0.05, 0))
	var haengt := not is_on_floor() and velocity.y < -20.0   # fällt seit Sekunden und kommt nicht vom Fleck: hängt zwischen zwei Kanten
	if not haengt and range(8).any(func(w): return not test_move(hier, Vector3(0, 0, 0.3).rotated(Vector3.UP, w * PI / 4.0))):
		if not is_on_wall():   # nichts im Weg und doch kein Schritt: alter Schwung, der nicht mehr stimmt
			lauf = Vector2.ZERO
			push = Vector3.ZERO
			velocity = Vector3.ZERO
			global_position = hier.origin
		return
	global_position = freier_platz()
	velocity = Vector3.ZERO
	main.play_sfx("pop", null, -6.0, 0.8)


## Der nächste Fleck daneben, auf dem man stehen kann, sonst der nächste Weg
func freier_platz() -> Vector3:
	for r in [0.6, 1.0, 1.5, 2.2, 3.0]:
		for w in 12:
			var t := global_transform.translated(Vector3(0, 0.1, r).rotated(Vector3.UP, w * PI / 6.0))
			if main.zone_at(t.origin) <= main.unlocked_zone and not test_move(t, Vector3(0, 0.01, 0), null, 0.001, true) and test_move(t, Vector3(0, -1.0, 0)) \
					and range(8).any(func(k): return not test_move(t, Vector3(0, 0, 0.8).rotated(Vector3.UP, k * PI / 4.0))):
				return t.origin
	return main.pause.weg_bei(global_position)


## Zwei Spieler an derselben Stelle: jeder steht auf dem Kopf des anderen (Verzögerung im Netz), beide steigen endlos.
## Wer so gehoben wird, schneller als jeder Sprung, fällt kurz durch den Freund hindurch.
func _nicht_hochheben(delta: float) -> void:
	hub_t = hub_t + delta if get_platform_velocity().y > JUMP + 1.5 else maxf(0.0, hub_t - delta)
	if hub_t < HUB_S:
		return
	hub_t = 0.0
	platform_on_leave = PLATFORM_ON_LEAVE_DO_NOTHING  # der Schwung vom Freund soll nicht mitgehen
	get_tree().create_timer(0.5).timeout.connect(func():
		if is_instance_valid(self):
			platform_on_leave = PLATFORM_ON_LEAVE_ADD_VELOCITY)
	for p in main.players_node.get_children():
		if p != self and p.global_position.distance_to(global_position) < 6.0:
			velocity.y = minf(velocity.y, 0.0)
			add_collision_exception_with(p)
			get_tree().create_timer(4.0).timeout.connect(func():
				if is_instance_valid(p) and is_instance_valid(self):
					remove_collision_exception_with(p))


func _playing() -> bool:
	if main.freunde and main.freunde.spec_pid != 0:
		return false  # Update 63: schaut gerade einem Freund zu
	if main.schmiede2 and main.schmiede2.aktiv():
		return false  # Update 106: steht am Amboss
	if main.funktionen and main.funktionen.fotos.frei():
		return false  # Update 132: freie Foto-Kamera
	if main.film and main.film.an:
		return false  # Update 149: Filmszene
	if main.funktionen and (main.funktionen.bandheld.spiele or main.funktionen.schattentheater.spiele or main.funktionen.viersaiten.wer or main.funktionen.feld.wer):
		return false  # Runde 211: [D], [F] und Leertaste sind hier Noten, sonst läuft und hüpft die Figur nebenbei weg
	if main.anfang and main.anfang.aktiv():
		return false  # Update 158: der Holzfäller wird gerade gestaltet
	return main.steuert() or has_meta("reel")


func _aim(length: float, neben := Vector2.ZERO) -> Dictionary:
	var auge := blick()
	var from := auge.origin
	var to := from + auge.basis * Vector3(neben.x, neben.y, -1.0).normalized() * (spring.spring_length + length)
	if mob:  # Handy: Strahl aus der Brust nach vorne statt aus der Kamera
		from = global_position + Vector3(0, 1.0, 0)
		to = from + Basis(Vector3.UP, yaw) * Vector3(0, 0, -length)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collision_mask = 1 | 2
	return get_world_3d().direct_space_state.intersect_ray(query)


func _saw() -> bool:
	return main.saege_hand(player_name)


const PERFECT_MS := 170      # so lange nach "Axt bereit" zaehlt ein Klick als perfekt
const STUCK_CHANCE := 0.035


const KLICK_MS := 300


## Taste gehalten oder vor Kurzem angetippt (und noch nicht verbraucht)
func _gedrueckt(a: String) -> bool:
	if main.schleichen.haelt(peer_id):  # Linksklick schleudert gerade einen Affen
		return false
	return Input.is_action_pressed(a) or Time.get_ticks_msec() - int(klick.get(a, -9999)) < KLICK_MS


## Ist die Axt gerade zum Hacken da? Sonst gehört Linksklick einem Spiel oder einer Sache in der Hand
func _axt_frei() -> bool:
	if main.draussen and main.draussen.bahn.platz_von(peer_id) >= 0:
		return false
	if auge_k < 1.0:  # Update 165: Affenpfoten und Winzlinge halten keine Axt
		return false
	if main.funktionen and (main.funktionen.einrichten.hand != "" or not main.funktionen.hausbesuch.mein.is_empty() or main.funktionen.stumpfsitz.ich_sitze()):  # Update 182: Möbel in der Hand oder auf dem Sofa
		return false
	if main.build_mode or (main.dorf and main.dorf.modus != ""):  # Update 78: beim Mitspielen ist Linksklick fuer die Noten
		return false
	if main.funktionen and main.funktionen.spiel():  # Update 169: Linksklick gehört dem Karaoke, dem Bowling oder dem Tau
		return false
	if main.wz2 and main.wz2.saegt >= 0:  # Update 86: beim Zwei-Mann-Saegen zaehlt Linksklick fuer den Takt
		return false
	if main.handwerk and main.handwerk.axt_weg(peer_id):  # Update 113: Axt steckt im Baum oder fliegt
		return false
	if main.schmiede2 and main.schmiede2.aktiv():  # Update 106: Linksklick ist der Hammer
		return false
	if main.bauwerk and main.bauwerk.park.schnitzt:  # C-Liste: beim Schnitzen ist Linksklick die Kettensäge
		return false
	return main.hotbar.wahl == 0  # Waffe oder Sache in der Hand: Linksklick benutzt sie


const HACKBAR := ["hoehle_id", "tree_index", "special_id", "monkey_index", "forst_id", "insel_id", "herz_id", "ore_id", "stein_id", "erz6_id", "skel_id", "zerhau_id", "riese_id"]
const MAGNET := [Vector2(0, -0.1), Vector2(-0.06, 0), Vector2(0.06, 0), Vector2(0, 0.1), Vector2(-0.12, 0), Vector2(0.12, 0)]  # Bogenmaß


func _in_reichweite(hit: Dictionary) -> bool:
	var c: Object = hit.get("collider")
	return c != null and is_instance_valid(c) and main._flat(hit.position).distance_to(main._flat(global_position)) < REACH and HACKBAR.any(func(m): return c.has_meta(m))


## Mit dem Finger zielt man ungenau, am PC in der Ich-Sicht geht der Hieb an dünnen Stämmen vorbei. Liegt knapp neben dem Fadenkreuz etwas zum Hacken in Reichweite, zählt das.
func _magnet(hit: Dictionary) -> Dictionary:
	if mob or not main.mobile and not first_person or _in_reichweite(hit):
		return hit
	for m: Vector2 in MAGNET:
		var h := _aim(8.0, m * (0.6 if not main.mobile else 1.6 if first_person else 1.0))  # aus den eigenen Augen ist man näher dran
		if _in_reichweite(h):
			return h
	return hit


## Von oben kann man nicht genau zielen: der nächste Affe vor der Figur, -1 = keiner
func affe_vorn(weit: float) -> int:
	var wahl := -1
	var vorn := Vector3(-sin(yaw), 0, -cos(yaw))
	for i in main.monkeys.size():
		var ab: Vector3 = main._flat(main.monkeys[i].pos) - main._flat(global_position)
		if main.monkeys[i].state == "ko" or ab.length() > weit or vorn.angle_to(ab) > 0.45:
			continue
		weit = ab.length()
		wahl = i
	return wahl


func _local_chop(delta: float) -> void:
	var was := chop_timer
	chop_timer -= delta
	if was > 0.0 and chop_timer <= 0.0:
		ready_at = Time.get_ticks_msec()
	if main.anfang and main.anfang.saegt:  # Update 158: Szene der ersten Kettensäge
		chopping = true
		return
	chopping = (weiter or _gedrueckt("chop")) and main.steuert() and squash_t <= 0.0 and _axt_frei()
	var clicked := (klick_neu or Input.is_action_just_pressed("chop")) and chopping
	var hit := _fest_oder(_magnet(_aim(MOB_REACH if mob else 8.0)))
	klick_neu = false
	if chopping and chop_timer <= 0.0:
		klick.erase("chop")
	if stuck and (hit.is_empty() or not is_instance_valid(hit.collider) or not hit.collider.has_meta("tree_index")):
		stuck = false  # weggegangen: die Axt kommt von allein mit
	if mob or has_meta("autochop"):  # Handy: steht man vor einem Baum oder Affen, wird automatisch gehackt
		var c0: Object = hit.get("collider")
		chopping = _playing() and squash_t <= 0.0 and _axt_frei() and not main.schleichen.haelt(peer_id) and c0 != null and is_instance_valid(c0) and (c0.has_meta("hoehle_id") or c0.has_meta("riese_id") or c0.has_meta("tree_index") or c0.has_meta("special_id") or c0.has_meta("monkey_index") or c0.has_meta("forst_id") or c0.has_meta("insel_id") or c0.has_meta("herz_id") or c0.has_meta("zerhau_id") and _in_reichweite(hit))
	main.aim_text = ""
	main.aim_info = {}
	if hit.is_empty() or not is_instance_valid(hit.collider):
		_hide_weak()
		return
	var c: Object = hit.collider
	var my_flat := Vector3(global_position.x, 0, global_position.z)
	var info := {}
	var key := ""
	if c.has_meta("tree_index"):
		key = "t%d" % c.get_meta("tree_index")
		info = main.tree_info(c.get_meta("tree_index"))
	elif c.has_meta("special_id"):
		key = "s%d" % c.get_meta("special_id")
		info = main.special_info(c.get_meta("special_id"))
	elif c.has_meta("ore_id"):  # Update 44: Erzader
		key = "o%d" % c.get_meta("ore_id")
		info = main.ore_info(c.get_meta("ore_id"))
	elif c.has_meta("stein_id") and main.wz2:  # Update 86: Steinbaum (nur mit Spitzhacke)
		key = "z%d" % c.get_meta("stein_id")
		info = main.wz2.info(c.get_meta("stein_id"))
	elif c.has_meta("erz6_id") and main.welt6:  # Update 115: Erzfels im Wald (Spitzhacke)
		key = "e%d" % c.get_meta("erz6_id")
		info = main.welt6.hacke.info(c.get_meta("erz6_id"))
	elif c.has_meta("forst_id") and main.forst:  # Update 121: Baum im eigenen Forst
		key = "f%d" % c.get_meta("forst_id")
		info = main.forst.info(c.get_meta("forst_id"))
	elif c.has_meta("insel_id"):  # Update 166: Baum auf der Winterinsel
		key = "i%d" % c.get_meta("insel_id")
		info = main.draussen.insel.ort.info(c.get_meta("insel_id"))
	elif c.has_meta("hoehle_id"):  # Update 218: Bäume an der Decke der Kopfüber-Höhle
		key = "k%d" % c.get_meta("hoehle_id")
		info = main.funktionen.kopfhoehle.info(c.get_meta("hoehle_id"))
	elif c.has_meta("riese_id"):  # Runde 217: Wander-Riese
		key = "w0"
		info = main.funktionen.riesen217.info(0)
	elif c.has_meta("herz_id"):  # megawelt186: Wurzeln vom Mega-Baum
		key = "h%d" % c.get_meta("herz_id")
		info = main.draussen.megawelt.info(c.get_meta("herz_id"))
	elif c.has_meta("zerhau_id"):  # Update 214: Kisten, Fässer, Kürbisse
		_hide_weak()
		if _in_reichweite(hit):
			var zh: Node = main.funktionen.aufhieb if c.get_meta("zerhau_id") is String else main.funktionen.zerhau  # Update 222: Truhen und Geschenke
			main.aim_text = zh.schild(c.get_meta("zerhau_id"))
			if chopping and chop_timer <= 0.0:
				chop_timer = main.tool_cd()
				zh.hau(c.get_meta("zerhau_id"), hit.position)
		return
	elif c.has_meta("skel_id"):
		_hide_weak()
		main.aim_text = "Untoter Zwerg! Draufhauen!"
		if chopping and chop_timer <= 0.0 and hit.position.distance_to(global_position) < 6.0:
			chop_timer = main.tool_cd()
			main.hit_fx(hit.position, false, 1.0, Color(0.9, 0.86, 0.72))
			main.req_hit_skel.rpc_id(1, c.get_meta("skel_id"))
		return
	elif c.has_meta("monkey_index"):
		_hide_weak()
		main.aim_text = "" if schleicht else ("Affe! Mit dem Schwert draufhauen!" if main.prog.get("excal", false) else "Affe! Draufhauen!") + ("  (oder Rechtsklick: schießen)" if main.weapon_level > 0 else "")
		if chopping and chop_timer <= 0.0 and hit.position.distance_to(global_position) < 6.0:
			chop_timer = main.tool_cd()
			var excal: bool = main.prog.get("excal", false)
			main.req_hit_monkey.rpc_id(1, c.get_meta("monkey_index"), -2 if excal else -1)
			if excal:  # Update 85: das Schwert aus dem Stein haut Affen dreifach
				main.hit_fx(hit.position, true, 1.2, Color(1, 0.85, 0.35))
		if main.prog.get("excal", false):
			schwert_t = 1.5
		return
	if info.is_empty() or not info.alive:
		_hide_weak()
		return
	var near: bool = my_flat.distance_to(Vector3(info.pos.x, 0, info.pos.z)) <= info.r + REACH
	if not info.locked:
		main.aim_info = {"hp": info.hp, "max": info.max, "key": key, "near": near, "name": info.name}  # Update 84: Lebensring ums Fadenkreuz
	main.aim_text = str(info.name) if info.locked else ("" if near else "Näher ran!")  # Name und Leben zeigt die Leiste oben (hud2._ring_draw)
	if main.funktionen and main.funktionen.fotos.oben:
		main.aim_text = ""  # Update 132: freie Sicht im Sucher
	if info.get("hard", "") != "":
		main.aim_text += "\n" + info.hard
	if info.locked:
		weiter = false
		main.aim_text = info.msg
		_hide_weak()
		return
	if not near:
		_hide_weak()
		return
	if key != weak_key or weak_nrm.angle_to(my_flat - Vector3(info.pos.x, 0, info.pos.z)) > _weak_rand(info) * 0.6:
		if key != weak_key:
			weich_n = 0
		weak_key = key  # neuer Baum, oder man ist herumgelaufen und der Punkt säße hinten
		_place_weak(info)
	_scale_weak()
	weak.visible = not (key_is_tree(key) and int(key.substr(1)) == main.stur.baum)  # der sture Baum hat keine weiche Stelle, nur ein Gesicht
	if stuck:  # v33: Axt steckt fest, nur ein frischer Klick reisst sie raus (zaehlt als kritischer Treffer)
		chopping = false
		main.aim_text = "Die Axt steckt fest!  Klick, um sie rauszureißen"
		if not clicked and not (weiter and chop_timer <= 0.0):  # am Handy zieht sie sich beim Weiterhacken von allein heraus
			return
		stuck = false
		chop_timer = main.tool_cd()
		var d2: float = main.tool_dmg() * 3.0
		main.hit_fx(hit.position, true, d2, info.color)
		main.float_text(hit.position + Vector3(0, 0.9, 0), "*RATSCH!*", Color(1, 0.6, 0.2), 70)
		main.req_chop.rpc_id(1, int(key.substr(1)), true, false)
		return
	if chopping and chop_timer <= 0.0:
		chop_timer = main.tool_cd()
		if main.saw_hot_hit():
			return
		if key.begins_with("e") and (not main.wz2.hat("spitz") or info.get("hard", "") != ""):  # Update 115: Erzfels
			weiter = false
			main.wz2.klonk(hit.position)
			return
		if key.begins_with("z") and not main.wz2.hat("spitz"):  # Update 86: die Axt prallt am Steinbaum ab
			weiter = false
			main.wz2.klonk(hit.position)
			return
		var crit: bool = _weak_ab(hit.position) < (0.45 if key.begins_with("t") else 0.8) * (1.4 if main.mobile and not mob else 1.0) * (2.2 if main.has_buff("joint") else 1.0)
		if not crit and key_is_tree(key) and main.funktionen.opaaxt.spuert(player_name):  # Update 163: Opas Axt Stufe 5 findet sie von selbst
			crit = true
			hit.position = weak_pos
		# v33: Klick genau im Takt (kurz nachdem die Axt wieder bereit ist) = perfekter Schlag
		var perfect: bool = clicked and not mob and Time.get_ticks_msec() - ready_at < PERFECT_MS and (key.begins_with("t") or key.begins_with("f"))
		perfect_n = perfect_n + 1 if perfect else 0
		var dmg: float = main.tool_dmg_fuer(peer_id) * main.hard_mult(main.tree_zone(int(key.substr(1))) if key.begins_with("t") else 1) * (1.25 if main.has_buff("scharf") else 1.0) * (2.0 if main.has_buff("power") else 1.0) * (1.3 if main.has_buff("zig") else 1.0) * ((main.crit_mult() + (main.aexte.krit_add(peer_id) + main.beute.krit_add(peer_id) if key.left(1) in ["t", "s"] else 0.0)) if crit else 1.0) * (main.PERFECT_MULT if perfect else 1.0) * zahl_mult(key)
		if key_is_tree(key) and main.stur.daneben(int(key.substr(1))):  # Update 158: er ist ausgewichen oder hält die Axt fest
			main.req_chop.rpc_id(1, int(key.substr(1)), crit, perfect)
			return
		main.hit_fx(hit.position, crit, dmg, info.color, perfect_n if perfect else 0)
		if key.begins_with("t") and not crit and not perfect and not mob and not weiter and not _saw() and info.r >= 0.9 and randf() < STUCK_CHANCE:
			stuck = true
			main.axe_stuck_fx(hit.position)
		if key.begins_with("t"):
			main.funktionen.sondertag.kerb_hieb(int(key.substr(1)), crit, hit.position)  # Update 216: Kerbentag
			main.req_chop.rpc_id(1, int(key.substr(1)), crit, perfect)
		elif key.begins_with("o"):
			main.req_mine.rpc_id(1, int(key.substr(1)), crit)
		elif key.begins_with("z"):
			main.wz2.req_hack.rpc_id(1, int(key.substr(1)), crit)
		elif key.begins_with("e"):
			main.welt6.hacke.req_hack.rpc_id(1, int(key.substr(1)), crit)
		elif key.begins_with("f"):  # Update 121
			main.forst.req_hack.rpc_id(1, int(key.substr(1)), crit, perfect)
		elif key.begins_with("i"):
			main.draussen.insel.ort.req_hack.rpc_id(1, int(key.substr(1)), crit)
		elif key.begins_with("k"):
			main.funktionen.kopfhoehle.req_hack.rpc_id(1, int(key.substr(1)))
		elif key.begins_with("w"):
			main.funktionen.riesen217.req_hack.rpc_id(1, crit)
		elif key.begins_with("h"):
			main.draussen.megawelt.req_hack.rpc_id(1, int(key.substr(1)), crit)
		else:
			main.req_chop_special.rpc_id(1, int(key.substr(1)), crit)
		if key_is_tree(key) and main.t_size[int(key.substr(1))] == 2 and main.funktionen.sondertag.an != "kerbe":  # Update 158: dicke Bäume behalten die weiche Stelle, bis die Rinde platzt
			weich_n += 1 if crit else 0
			if weich_n < main.hs.WEICH_N:
				weak_base = 1.6 + 0.3 * weich_n
				return
			weich_n = 0
		_place_weak(info)


## So weit herum (Winkel von "genau vor dir" aus) sieht man den Stamm vom Spieler aus, dahinter ist seine Rückseite
func _weak_rand(info: Dictionary) -> float:
	var d := Vector2(global_position.x - info.pos.x, global_position.z - info.pos.z).length()
	return acos(clampf(info.r / maxf(d, 0.1), 0.0, 0.95))


## Abstand zum Kombo-Punkt: vom Treffer oder vom Blickstrahl (der Stamm ist oben dünner und hat Wurzeln, der Körper nicht)
func _weak_ab(treffer: Vector3) -> float:
	var von := blick().origin
	return minf(treffer.distance_to(weak_pos), Geometry3D.get_closest_point_to_segment(weak_pos, von, von + (treffer - von) * 1.5).distance_to(weak_pos)) if not mob else treffer.distance_to(weak_pos)


func _place_weak(info: Dictionary) -> void:
	if weak == null:
		weak = Node3D.new()
		main.add_child(weak)
		# Update 158: keine Leucht-Zeichen mehr, sondern eine aufgeplatzte Stelle in der Rinde mit Harzrand.
		# Der Rand glüht auf, wenn die Axt wieder bereit ist: genau dann klicken = im Takt.
		weak_rand = MeshInstance3D.new()
		weak_rand.mesh = main.glb_mesh("res://models/sturbaum.glb", "WeichRand")
		weak_mat = StandardMaterial3D.new()
		weak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		weak_mat.no_depth_test = true  # Update 88 (Adrian: Kombo-Punkt hinter grossen Wurzeln): immer sichtbar, er sitzt ja auf deiner Seite
		weak_mat.render_priority = 9
		weak_rand.material_override = weak_mat
		weak.add_child(weak_rand)
		var holz := MeshInstance3D.new()
		holz.mesh = main.glb_mesh("res://models/sturbaum.glb", "Weich")
		for i in holz.mesh.get_surface_count():
			var m: StandardMaterial3D = holz.mesh.surface_get_material(i).duplicate()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.no_depth_test = true
			m.render_priority = 10 + i
			holz.set_surface_override_material(i, m)
		weak.add_child(holz)
		weak_rand.set_meta("umriss", true)  # interact.gd: kein goldener Umriss darum, der gehört zu Dingen mit [E]
		holz.set_meta("umriss", true)
	var center: Vector3 = info.pos
	var out := global_position - center
	out.y = 0
	out = out.normalized() if out.length() > 0.01 else Vector3.BACK
	var vorn := out
	var rand := _weak_rand(info) * 0.4  # nah an einem dicken Stamm sieht man nur ein schmales Stück: der Punkt bleibt darin
	out = out.rotated(Vector3.UP, clampf(randf_range(-0.6, 0.6), -rand, rand))
	var big: bool = info.r > 2.0
	weak_pos = center + out * (info.r * 0.95 + 0.06) + Vector3(0, (randf_range(2.6, 3.8) if big and not key_is_tree(weak_key) else randf_range(0.8, 2.4 if big else minf(1.9, info.h * 0.5))), 0)
	var nrm := out
	if key_is_tree(weak_key):  # Update 52 (Adrian: Ring verschwindet in den Wurzeln grosser Baeume): in die Luecke zwischen zwei Wurzeln
		var rot: float = main.t_rot[int(weak_key.substr(1))]
		var best := out
		var bd := -2.0
		for k in 5:  # Wurzeln sitzen in art/baeume.py bei k*TAU/5+0.3, Luecken genau dazwischen
			var a := k * TAU / 5.0 + 0.3 + TAU / 10.0
			var d := Vector3(cos(a), 0, -sin(a)).rotated(Vector3.UP, rot)
			if d.dot(out) > bd:
				bd = d.dot(out)
				best = d
		nrm = vorn.rotated(Vector3.UP, clampf(vorn.signed_angle_to(best, Vector3.UP) + randf_range(-0.2, 0.2), -rand, rand))
		var y: float = main.funktionen.sondertag.kerb_hoehe(weak_pos.y - center.y, info.h)
		weak_pos = center + nrm * (info.r * (1.0 - 0.22 * clampf(y / maxf(info.h, 1.0), 0.0, 1.0)) + 0.08) + Vector3(0, y, 0)
	weak_nrm = nrm
	weak.global_position = weak_pos
	weak.look_at(weak_pos + nrm, Vector3.UP)
	weak_base = 2.0 if big else (1.6 if key_is_tree(weak_key) and main.t_size[int(weak_key.substr(1))] == 2 else 1.25)
	weak_ms = Time.get_ticks_msec()
	_scale_weak()
	main.faehig.zielauge(weak)
	weak.visible = true


## Ring bleibt von weitem gut lesbar, wird aber nah nicht riesig: unter WEAK_NAH m schrumpft er mit dem Abstand
const WEAK_NAH := 4.0
const WEAK_RUHE := Color(0.2, 0.1, 0.05)  # aufgerissene Rinde
const WEAK_JETZT := Color(1.0, 0.86, 0.15)  # Harz glüht: jetzt zuschlagen
var weak_rand: MeshInstance3D
var weak_mat: StandardMaterial3D
var weak_base := 1.0
var weak_ms := 0
func _scale_weak() -> void:
	var cam := get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(weak_pos) if cam else WEAK_NAH
	var neu := minf(1.0, (Time.get_ticks_msec() - weak_ms) / 130.0)  # springt am neuen Platz kurz auf
	weak.scale = Vector3.ONE * weak_base * clampf(d / WEAK_NAH, 0.3, 1.0) * (0.35 + 0.65 * neu + 0.3 * sin(neu * PI))
	if schlag_cd < 0.2:  # Kettensäge: kein Takt, sonst flackert es nur
		weak_mat.albedo_color = WEAK_RUHE
		weak_rand.scale = Vector3.ONE
		return
	var takt := clampf(1.0 - chop_timer / maxf(0.05, schlag_cd), 0.0, 1.0)  # 0 gerade geschlagen, 1 Axt bereit
	var jetzt := chop_timer <= 0.0 and Time.get_ticks_msec() - ready_at < PERFECT_MS
	# der Rand wächst bis zum Takt an (so kommt "jetzt" nicht überraschend), dann blitzt er hell auf
	weak_mat.albedo_color = WEAK_JETZT if jetzt else WEAK_RUHE
	weak_rand.scale = Vector3.ONE * (1.5 if jetzt else (1.0 + 0.22 * takt * takt))


func key_is_tree(k: String) -> bool:
	return k.begins_with("t")


func _hide_weak() -> void:
	weak_key = ""
	if weak:
		weak.visible = false


## Rechtsklick: Holzfaeller-Waffe (Wurfbeil, Floesserhaken ...) auf Affen
func _local_shoot(delta: float) -> void:
	shoot_timer -= delta
	if main.affen and main.affen.hand != "":
		return  # Update 110: Affen-Sache in der Hand, Rechtsklick macht affen.gd
	if main.bauwerk and main.bauwerk.park.schnitzt:
		return  # C-Liste: beim Schnitzen ist Rechtsklick das Messer
	var w: int = main.weapon_level - 1  # beste gekaufte Waffe
	if w < 0 or auge_k < 1.0 or shoot_timer > 0.0 or squash_t > 0.0 or not _playing() or main.build_mode:
		return
	if not _gedrueckt("shoot") and not (main.hotbar.waffe_dran() and _gedrueckt("chop")):
		return
	klick.erase("shoot")
	klick.erase("chop")
	shoot_timer = float(main.WEAPONS[w].cd)
	var rng: float = main.WEAPONS[w].range
	var hit := _aim(rng)
	var from := global_position + Vector3(0, 1.3, 0)
	var to := blick().origin - blick().basis.z * (spring.spring_length + rng)
	if not hit.is_empty():
		to = hit.position
		if is_instance_valid(hit.collider) and hit.collider.has_meta("monkey_index"):
			main.req_hit_monkey.rpc_id(1, hit.collider.get_meta("monkey_index"), w)
	if mob:
		to = from + Vector3(-sin(yaw), 0, -cos(yaw)) * rng if hit.is_empty() else hit.position
		var a := affe_vorn(rng)
		if a >= 0:
			to = main.monkeys[a].node.global_position + Vector3(0, 0.8, 0)
			if hit.is_empty() or not is_instance_valid(hit.collider) or not hit.collider.has_meta("monkey_index"):
				main.req_hit_monkey.rpc_id(1, a, w)
	main.show_shot.rpc(from, to, w)


## Host: Ein neuer Gast heißt noch einen Moment "Holzfaeller". Erst wenn sein echter Name da ist, darf er irgendwo eingetragen werden.
func bekannt() -> bool:
	return is_local() or (has_meta("drin") and roh_name != "")


@rpc("any_peer", "unreliable_ordered")
func sync_state(p: Vector3, y: float, chop: bool, pname: String, sk: int, fx: int) -> void:
	if multiplayer.get_remote_sender_id() != peer_id:
		return  # niemand darf fremde Figuren bewegen
	if not p.is_finite() or not is_finite(y):
		return
	if schlaeft():
		idle_kind = ""
	stille = 0.0
	riding = fx & 1 != 0
	gliding = fx & 2 != 0
	schleicht = fx & 4 != 0
	reittier = REITTIERE[mini(fx >> 3 & 3, REITTIERE.size() - 1)]
	rutsch_t = 1.0 if fx & 32 != 0 else 0.0
	kippen(fx & 64 != 0)
	target_pos = p
	target_yaw = y
	chopping = chop
	if pname != roh_name and not has_meta("getauft"):  # nur bei Änderung ordnen, das hier kommt viele Male pro Sekunde
		roh_name = pname
		player_name = main.SPRACHE.person(main.SPEICHER.spieler_name(pname))
	if peer_id == 1 and main.einladen.ziel != "":  # der Host: kommt in die Freundesliste
		main.einladen.merken(player_name, main.einladen.ziel)
		main.einladen.ziel = ""
	_apply_skin(sk)


# ---------------------------------------------------------------- v23: Reittier, Gleiter, Enterhaken

func _build_transport() -> void:
	glider = MeshInstance3D.new()
	glider.mesh = main.glb_mesh("res://models/transport.glb", "Gleiter")
	glider.position = Vector3(0, 2.55, 0)
	glider.visible = false
	model.add_child(glider)


func _transport_visuals() -> void:
	if riding and (kapi == null or kapi.art != reittier):  # erst beim Aufsteigen bauen
		if kapi:
			kapi.queue_free()
		kapi = TIERFIGUR.neu(main, reittier, self)
	if kapi:
		kapi.visible = riding
		kapi.rotation.y = yaw
	glider.visible = gliding


func ritt_y() -> float:
	return RITT_Y[reittier] - main.funktionen.kapimehr.tief(self) if riding else 0.0  # Update 216: im Teich taucht es ein


## Höhe der Figur: auf dem Reittier sitzt der Po bei jedem Körperbau auf dem Sattel
func grund_y() -> float:
	return ritt_y() + sitz_y if riding else 0.0


## Kapi je Stufe, der Strauß etwas flotter, die Schildkröte sehr, sehr langsam (außer sie rutscht im Panzer)
func reit_tempo() -> float:
	match reittier:
		"strauss":
			return maxf(1.75, main.KAPI_SPEED[main.kapi_lvl()] * 1.05)
		"troedel":
			return 0.45 + 2.6 * minf(1.0, rutsch_t / RUTSCH_SEK * 1.6)
	return main.KAPI_SPEED[main.kapi_lvl()]


## Welche Reittiere man gerade nehmen darf
func meine_reittiere() -> Array:
	return REITTIERE.filter(func(a): return main.kapi_lvl() > 0 if a == "kapi" else main.funktionen.tierhof.gross(a))


func toggle_ride() -> void:
	if auge_k < 1.0:
		return  # Update 165: als Affe oder winzig reitet man nicht
	if riding:
		riding = false
		pivot.position.y = auge_y()
		main.play_sfx("pop", null, -4.0, 0.9)
		return
	var da := meine_reittiere()
	if da.is_empty():
		main.notify_local("Noch kein Reittier. Kapi gibt es im Kapistall im Camp (ab Zone 2).")
		return
	aufsitzen(reittier if reittier in da else da[0])


func aufsitzen(was: String) -> void:
	if auge_k < 1.0 or not was in meine_reittiere():
		return
	reittier = was
	riding = true
	pivot.position.y = auge_y() + ritt_y()
	main.play_sfx("pop", null, -4.0, 0.6)
	main.float_text(global_position + Vector3(0, 2.8, 0), {"kapi": "Hue, Kapi!", "strauss": "Festhalten!", "troedel": "Nur keine Eile."}[was], Color(1, 0.85, 0.4), 70)


## Leertaste auf der Schildkröte: Kopf einziehen und im Panzer losrutschen
func _rutschen() -> void:
	if rutsch_cd > 0.0:
		return
	rutsch_t = RUTSCH_SEK
	rutsch_cd = RUTSCH_SEK + RUTSCH_PAUSE
	main.play_sfx("huiii", null, -6.0, 1.1)
	main.chips(global_position, Color(0.7, 0.55, 0.35), 14)


func fire_hook() -> void:
	if auge_k < 1.0 or kopf:
		return
	if not main.has_gear("haken"):
		main.notify_local("Den Enterhaken gibt es in der Garage (ab Zone 4).")
		return
	if hook_cd > 0.0 or hook_t > 0.0:
		return
	var hit := _aim(HOOK_RANGE)
	if hit.is_empty():
		main.notify_local("Zu weit weg für den Haken.")
		return
	riding = false
	pivot.position.y = auge_y()
	hook_pos = hit.position
	hook_t = HOOK_RANGE / HOOK_SPEED + 0.4
	hook_cd = 1.2
	main.play_sfx("pop", null, -2.0, 1.6)


func _rope_tick() -> void:
	if hook_t <= 0.0:
		if rope:
			rope.visible = false
			rope.get_meta("hk").visible = false
		return
	if rope == null:
		rope = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = 0.03
		cm.height = 1.0
		cm.radial_segments = 5
		rope.mesh = cm
		rope.material_override = main._mat(Color(0.78, 0.66, 0.42))
		rope.top_level = true
		add_child(rope)
		var hk := MeshInstance3D.new()
		hk.mesh = main.glb_mesh("res://models/transport.glb", "Haken")
		hk.top_level = true
		add_child(hk)
		rope.set_meta("hk", hk)
	rope.visible = true
	var a := global_position + Vector3(0, 1.3, 0)
	var d := hook_pos - a
	if d.length() < 0.1:
		return
	var dir := d.normalized()
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT
	rope.global_transform = Transform3D(Basis.looking_at(dir, up) * Basis(Vector3.RIGHT, PI / 2), a + d * 0.5)
	rope.scale = Vector3(1, d.length(), 1)
	var hk: MeshInstance3D = rope.get_meta("hk")
	hk.global_position = hook_pos
	hk.visible = true
