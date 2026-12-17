class_name Hud
extends CanvasLayer
## HUD: retrato, corações, vidas, arma, munição, pontos e mensagens no centro da tela.

var hearts: Array[TextureRect] = []
var lives_lbl: Label
var score_lbl: Label
var weapon_lbl: Label
var center_lbl: Label
var sub_lbl: Label
var full_tex: Texture2D = preload("res://assets/hud/heart_full.png")
var empty_tex: Texture2D = preload("res://assets/hud/heart_empty.png")

func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var portrait := TextureRect.new()
	var head := AtlasTexture.new()
	var idle: AtlasTexture = AnimLib.frames_for(Game.hero).get_frame_texture("idle", 0)
	head.atlas = idle.atlas
	head.region = Rect2(idle.region.position, Vector2(idle.region.size.x, 22))
	portrait.texture = head
	portrait.position = Vector2(2, 2)
	root.add_child(portrait)
	for i in Game.MAX_HP:
		var h := TextureRect.new()
		h.texture = full_tex
		h.position = Vector2(36 + i * 13, 7)
		root.add_child(h)
		hearts.append(h)
	lives_lbl = _label(root, Vector2(36, 20), 8)
	weapon_lbl = _label(root, Vector2(6, 32), 8, Color(1.0, 0.85, 0.45))
	score_lbl = _label(root, Vector2(300, 7), 8)
	score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_lbl.size = Vector2(174, 10)
	center_lbl = _label(root, Vector2(0, 104), 16, Color(1.0, 0.86, 0.3))
	center_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_lbl.size = Vector2(480, 20)
	sub_lbl = _label(root, Vector2(0, 132), 8)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.size = Vector2(480, 12)
	set_hp(Game.MAX_HP)
	set_weapon("FUZIL", 0)

func _label(parent: Control, pos: Vector2, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.1))
	l.add_theme_constant_override("outline_size", 4)
	parent.add_child(l)
	return l

func _process(_delta: float) -> void:
	score_lbl.text = "PONTOS %06d" % Game.score
	lives_lbl.text = "x%d" % max(Game.lives, 0)

func set_hp(hp: int) -> void:
	for i in hearts.size():
		hearts[i].texture = full_tex if i < hp else empty_tex

func set_weapon(name: String, ammo: int) -> void:
	weapon_lbl.text = name + ("  ∞" if name == "FUZIL" else "  %d" % ammo)

func show_message(title: String, sub := "", time := 0.0) -> void:
	center_lbl.text = title
	sub_lbl.text = sub
	if time > 0.0:
		await get_tree().create_timer(time).timeout
		if center_lbl.text == title:
			center_lbl.text = ""
			sub_lbl.text = ""
