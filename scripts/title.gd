extends Node2D
## Tela de título: escolha entre Max e Val.

var choice := 0
var heroes := ["max", "val"]
var sprites: Array[ActorSprite] = []
var arrow: Label
var t := 0.0

func _ready() -> void:
	get_tree().paused = false
	var bg := Sprite2D.new()
	bg.texture = preload("res://assets/bg/bg_jungle.png")
	bg.centered = false
	bg.modulate = Color(0.42, 0.46, 0.6)
	add_child(bg)
	var ui := CanvasLayer.new()
	add_child(ui)
	_label(ui, "PIXEL MAYHEM", Vector2(0, 30), 24, Color(1.0, 0.35, 0.25))
	_label(ui, "A ÚLTIMA RESISTÊNCIA", Vector2(0, 62), 8, Color(1.0, 0.86, 0.3))
	_label(ui, "ESCOLHA SEU HERÓI", Vector2(0, 96), 8, Color.WHITE)
	for i in 2:
		var s := ActorSprite.new()
		s.setup(heroes[i])
		s.play_anim("idle")
		s.position = Vector2(200 + i * 80, 186)
		s.scale = Vector2(1, 1)
		add_child(s)
		sprites.append(s)
		_label(ui, ["MAX", "VAL"][i], Vector2(160 + i * 80, 194), 8, Color.WHITE, 80)
	arrow = _label(ui, "▼", Vector2(0, 116), 8, Color(1.0, 0.86, 0.3), 16)
	_label(ui, "< > ESCOLHER    ENTER COMEÇAR", Vector2(0, 220), 8, Color(0.85, 0.9, 1.0))
	_label(ui, "SETAS ANDAR   ESPAÇO PULAR   J ATIRAR", Vector2(0, 240), 8, Color(0.7, 0.8, 0.95))
	_label(ui, "Q TROCAR ARMA   ESC PAUSA", Vector2(0, 254), 8, Color(0.7, 0.8, 0.95))

func _label(parent: Node, text: String, pos: Vector2, size: int, color: Color, width := 480, fs := -1) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(width, size + 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size if fs < 0 else fs)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.1))
	l.add_theme_constant_override("outline_size", 4 if size < 16 else 6)
	parent.add_child(l)
	return l

func _process(delta: float) -> void:
	t += delta
	for i in 2:
		var on := i == choice
		sprites[i].modulate = Color.WHITE if on else Color(0.45, 0.45, 0.55)
		sprites[i].play_anim("correr" if on else "idle")
	arrow.position = Vector2(sprites[choice].position.x - 8, 128 + sin(t * 6.0) * 2.0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("esquerda") or event.is_action_pressed("direita"):
		choice = 1 - choice
		Sfx.play("moeda", -10.0)
	elif event.is_action_pressed("confirmar") or event.is_action_pressed("atirar"):
		Game.hero = heroes[choice]
		Game.new_run()
		Sfx.play("item", -4.0)
		get_tree().change_scene_to_file("res://scenes/level_1.tscn")
