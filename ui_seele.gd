extends Node
## Update 56 Fenster mit Seele (Adrian: "die ganzen guis richtig schoen ueberarbeiten auch schoen seele geben"):
## Ranken haengen an den Fensterecken und schaukeln, Gluehwuermchen und Blaetter treiben hinter dem Fenster,
## der Inhalt ploppt Stueck fuer Stueck herein, Knoepfe wackeln beim Drueberfahren und federn beim Klicken,
## Titel-Banner schwingt leicht, jedes Fenster hat seine Banner-Farbe.
## main.gd ruft setup() nach _build_ui, appear(kind) beim Oeffnen eines neuen Fensters und juice(button) fuer jeden Knopf.

var main: Node
var vines: Array = []
var flies: CPUParticles2D
var leaves: CPUParticles2D
var banner: Control
var t := 0.0

const GOLD := ["altar", "trophaeen", "tempel", "koenig", "auktion", "rad", "ende"]
const GREEN := ["huette", "hain", "teich", "geheim", "helfer", "team", "auftraege", "fritz", "werkbank", "schreinerei"]
const VINE_SCALE := 0.7


func setup() -> void:
	var layer: Control = main.overlay_layer
	banner = main.overlay_title.get_parent()
	flies = _particles("res://ui/gluehwurm.png", 22, 7.0, Vector2(0, -6), Vector2(8, 22))
	layer.add_child(flies)
	layer.move_child(flies, 1)  # hinter dem Fenster, vor der Abdunklung
	leaves = _particles("res://ui/blatt.png", 7, 10.0, Vector2(4, 14), Vector2(10, 30))
	leaves.angular_velocity_min = -90.0
	leaves.angular_velocity_max = 90.0
	leaves.angle_max = 360.0
	layer.add_child(leaves)
	layer.move_child(leaves, 2)
	for side in 2:
		var v := TextureRect.new()
		v.texture = load("res://ui/ranke.png")
		v.visible = false  # Update 86: das neue Fenster-Blatt ist schlicht, keine Ranken mehr
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.flip_h = side == 1
		v.scale = Vector2.ONE * VINE_SCALE
		v.pivot_offset = Vector2(v.texture.get_width() * (0.15 if side == 0 else 0.85), 0)
		layer.add_child(v)
		vines.append(v)


func _particles(tex: String, n: int, life: float, grav: Vector2, vel: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = load(tex)
	p.amount = n
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = grav.normalized() if grav != Vector2.ZERO else Vector2.UP
	p.spread = 60.0
	p.gravity = grav
	p.initial_velocity_min = vel.x
	p.initial_velocity_max = vel.y
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.2, Color(1, 1, 1, 0.9))
	g.add_point(0.8, Color(1, 1, 1, 0.7))
	p.color_ramp = g
	return p


func _process(delta: float) -> void:
	t += delta
	var pl: Control = main.prompt_label
	if pl and pl.visible:  # "[E] ..." im Spiel atmet leicht, damit man es sieht
		pl.pivot_offset = pl.size * 0.5
		pl.scale = Vector2.ONE * (1.0 + sin(t * 5.0) * 0.03)
	if vines.is_empty() or not main.overlay_layer.visible:
		return
	var vs: Vector2 = main.get_viewport().get_visible_rect().size
	for p in [flies, leaves]:
		p.position = vs * 0.5
		p.emission_rect_extents = vs * 0.5
	var r: Rect2 = main.overlay.get_global_rect()
	var w: float = vines[1].texture.get_width() * VINE_SCALE
	vines[0].position = r.position + Vector2(-34, 4)
	vines[1].position = Vector2(r.end.x + 34 - w, r.position.y + 4)
	vines[0].rotation = sin(t * 1.1) * 0.035
	vines[1].rotation = sin(t * 1.1 + 1.3) * 0.035
	if banner:
		banner.pivot_offset = banner.size * 0.5
		banner.rotation = 0.0
	var ic: Control = main.overlay_icon
	ic.pivot_offset = ic.size * 0.5
	ic.scale = Vector2.ONE * (1.0 + sin(t * 2.2) * 0.04)


## Neues Fenster: Banner-Farbe waehlen, Inhalt nacheinander hereinploppen lassen
func appear(kind: String) -> void:
	if banner and not main.guistil:  # im Holz-Stil bleibt die Plakette
		var bn := "banner_gold" if kind in GOLD else ("banner_green" if kind in GREEN else "banner")
		banner.add_theme_stylebox_override("panel", main.ui_sb(bn, Vector4(36, 6, 36, 12), Vector4(44, 4, 44, 14)))
	var i := 0
	for c in main.overlay_body.get_children():
		if not c is Control:
			continue
		var ctl: Control = c
		ctl.modulate.a = 0.0
		var tw := ctl.create_tween().set_ignore_time_scale()
		tw.tween_interval(0.05 + i * 0.035)
		tw.tween_property(ctl, "modulate:a", 1.0, 0.18)
		i += 1


## Knopf bekommt Leben: wackelt beim Drueberfahren, federt beim Klicken
func juice(b: Button) -> void:
	if b.has_meta("juice"):
		return
	b.set_meta("juice", true)
	b.mouse_entered.connect(func():
		if b.disabled:
			return
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween().set_ignore_time_scale().set_parallel()
		tw.tween_property(b, "scale", Vector2.ONE * 1.05, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "rotation", randf_range(-0.025, 0.025), 0.12)
		main.play_sfx("pop", null, -24.0, 2.2))
	b.mouse_exited.connect(func():
		var tw := b.create_tween().set_ignore_time_scale().set_parallel()
		tw.tween_property(b, "scale", Vector2.ONE, 0.15)
		tw.tween_property(b, "rotation", 0.0, 0.15))
	b.button_down.connect(func():
		b.pivot_offset = b.size * 0.5
		b.scale = Vector2.ONE * 0.93
		if main.menues and not b.disabled:
			main.menues.klack())  # Update 65: Knoepfe klacken
	b.button_up.connect(func():
		b.create_tween().set_ignore_time_scale().tween_property(b, "scale", Vector2.ONE * 1.05, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
