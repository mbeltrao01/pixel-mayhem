extends Node2D
## Tela inicial limpa (regra do projeto): título, uma historinha curta, o botão
## JOGAR (com Max ou com Val) e uma linha de controles. Nada de cards ou dicas.

const INK := Color(0.063, 0.039, 0.102)

var t := 0.0
var heroes: Array[ActorSprite] = []
var buttons: Array[Button] = []

func _ready() -> void:
	get_tree().paused = false
	var sky := ColorRect.new()
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.color = Color(0.05, 0.05, 0.11)
	sky.size = Vector2(960, 540)
	add_child(sky)
	var bg := Sprite2D.new()
	bg.texture = preload("res://assets/bg/bg_jungle_loop.png")
	bg.centered = false
	bg.scale = Vector2(2, 2)
	bg.position = Vector2(-240, 0)
	bg.modulate = Color(0.26, 0.28, 0.42)
	add_child(bg)
	var rain := CPUParticles2D.new()
	rain.amount = 200
	rain.lifetime = 0.8
	rain.preprocess = 1.0
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(620, 10)
	rain.position = Vector2(560, -20)
	rain.direction = Vector2(-0.25, 1)
	rain.spread = 3.0
	rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = 700.0
	rain.initial_velocity_max = 900.0
	rain.color = Color(0.6, 0.7, 0.95, 0.3)
	var rt := GradientTexture2D.new()
	rt.width = 1
	rt.height = 10
	rain.texture = rt
	add_child(rain)
	var ui := CanvasLayer.new()
	add_child(ui)
	_label(ui, "PIXEL MAYHEM", Vector2(0, 58), 56, Color(1.0, 0.36, 0.26))
	_label(ui, "A ÚLTIMA RESISTÊNCIA", Vector2(0, 130), 16, Color(1.0, 0.86, 0.3))
	_label(ui, "As máquinas e os mercenários tomaram o mundo. Max e Val são\no que sobrou da resistência. Atravesse a Floresta Perdida\ne derrube a Sentinela MK-I.", Vector2(0, 176), 12, Color(0.8, 0.84, 0.95))
	for i in 2:
		var s := ActorSprite.new()
		s.setup(["max", "val"][i])
		s.play_anim("idle")
		s.position = Vector2(370 + i * 220, 360)
		s.scale = Vector2(2, 2)
		if i == 1:
			s.face(-1)
			s.scale = Vector2(-2, 2)
		add_child(s)
		heroes.append(s)
		var b := Button.new()
		b.text = "JOGAR COM " + ["MAX", "VAL"][i]
		b.add_theme_font_size_override("font_size", 14)
		b.position = Vector2(270 + i * 220, 384)
		b.size = Vector2(200, 44)
		b.pressed.connect(_start.bind(["max", "val"][i]))
		ui.add_child(b)
		buttons.append(b)
	buttons[0].focus_neighbor_right = buttons[1].get_path()
	buttons[1].focus_neighbor_left = buttons[0].get_path()
	buttons[0].grab_focus()
	_label(ui, "A/D ou SETAS mover   ESPAÇO pular   W mirar p/ cima   S abaixar/deslizar\nJ ou CLIQUE atirar   Q trocar arma   ESC pausa   F tela cheia", Vector2(0, 474), 10, Color(0.65, 0.72, 0.9))

func _label(parent: Node, text: String, pos: Vector2, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(960, size + 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 6 if size < 24 else 14)
	l.add_theme_constant_override("line_spacing", 8)
	parent.add_child(l)
	return l

func _process(delta: float) -> void:
	t += delta
	for i in 2:
		var on := buttons[i].has_focus() or buttons[i].is_hovered()
		heroes[i].modulate = Color.WHITE if on else Color(0.5, 0.5, 0.62)
		heroes[i].play_anim("correr" if on else "idle")

func _start(hero: String) -> void:
	Game.hero = hero
	Game.new_run()
	Sfx.play("item", -4.0)
	get_tree().change_scene_to_file("res://scenes/level_1.tscn")
