class_name Hud
extends CanvasLayer
## HUD: retrato, barra de vida (100), vidas, arma e munição, pontos, moedas,
## barra do chefão e mensagens no centro da tela.

const INK := Color(0.063, 0.039, 0.102)

var hp_fill: ColorRect
var hp_back: ColorRect
var hp_lbl: Label
var lives_lbl: Label
var score_lbl: Label
var coins_lbl: Label
var weapon_lbl: Label
var weapon_icon: TextureRect
var center_lbl: Label
var sub_lbl: Label
var boss_box: Control
var boss_fill: ColorRect
var hp_shown := 100.0
var hp_target := 100.0
var msg_id := 0

func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# retrato do herói
	var frame := _box(root, Vector2(12, 10), Vector2(52, 40), Color(0.16, 0.13, 0.25))
	var portrait := TextureRect.new()
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := AtlasTexture.new()
	var idle: AtlasTexture = AnimLib.frames_for(Game.hero).get_frame_texture("idle", 0)
	head.atlas = idle.atlas
	head.region = Rect2(idle.region.position, Vector2(idle.region.size.x, 24))
	portrait.texture = head
	portrait.position = Vector2(8, 4)
	portrait.scale = Vector2(1.5, 1.5)
	portrait.size = Vector2(idle.region.size.x, 24)
	frame.add_child(portrait)
	frame.clip_contents = true
	# barra de vida
	hp_back = _box(root, Vector2(72, 14), Vector2(204, 18), Color(0.25, 0.08, 0.14))
	hp_fill = ColorRect.new()
	hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_fill.color = Color(0.35, 0.92, 0.3)
	hp_fill.position = Vector2(2, 2)
	hp_fill.size = Vector2(200, 14)
	hp_back.add_child(hp_fill)
	var shine := ColorRect.new()
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.color = Color(1, 1, 1, 0.28)
	shine.position = Vector2(2, 2)
	shine.size = Vector2(200, 4)
	hp_back.add_child(shine)
	hp_lbl = _label(root, Vector2(72, 15), 12)
	hp_lbl.size = Vector2(204, 16)
	hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lives_lbl = _label(root, Vector2(72, 38), 12)
	weapon_icon = TextureRect.new()
	weapon_icon.texture = preload("res://assets/hud/rifle_icon.png")
	weapon_icon.position = Vector2(12, 56)
	root.add_child(weapon_icon)
	weapon_lbl = _label(root, Vector2(56, 60), 12, Color(1.0, 0.85, 0.45))
	score_lbl = _label(root, Vector2(600, 14), 16)
	score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_lbl.size = Vector2(346, 20)
	coins_lbl = _label(root, Vector2(600, 38), 12, Color(1.0, 0.86, 0.3))
	coins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	coins_lbl.size = Vector2(346, 16)
	center_lbl = _label(root, Vector2(0, 200), 32, Color(1.0, 0.86, 0.3))
	center_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_lbl.size = Vector2(960, 40)
	sub_lbl = _label(root, Vector2(0, 252), 14)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.size = Vector2(960, 20)
	# barra do chefão (aparece na arena)
	boss_box = Control.new()
	boss_box.position = Vector2(240, 96)
	boss_box.visible = false
	root.add_child(boss_box)
	var bl := _label(boss_box, Vector2(0, -20), 12, Color(1.0, 0.45, 0.4))
	bl.text = "SENTINELA MK-I"
	bl.size = Vector2(480, 16)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bb := _box(boss_box, Vector2.ZERO, Vector2(480, 16), Color(0.2, 0.06, 0.1))
	boss_fill = ColorRect.new()
	boss_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_fill.color = Color(1.0, 0.35, 0.3)
	boss_fill.position = Vector2(2, 2)
	boss_fill.size = Vector2(476, 12)
	bb.add_child(boss_fill)
	set_hp(Game.MAX_HP)
	set_weapon("FUZIL", 0)

func _box(parent: Control, pos: Vector2, size: Vector2, fill: Color) -> ColorRect:
	var ink := ColorRect.new()
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink.color = INK
	ink.position = pos - Vector2(2, 2)
	ink.size = size + Vector2(4, 4)
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(ink)
	var b := ColorRect.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.color = fill
	b.position = Vector2(2, 2)
	b.size = size
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink.add_child(b)
	return b

func _label(parent: Control, pos: Vector2, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 6 if size < 24 else 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _process(delta: float) -> void:
	score_lbl.text = "PONTOS %06d" % Game.score
	coins_lbl.text = "MOEDAS %d" % Game.coins
	lives_lbl.text = "VIDAS x%d" % max(Game.lives, 0)
	hp_shown = move_toward(hp_shown, hp_target, 160.0 * delta)
	hp_fill.size.x = 200.0 * clampf(hp_shown / Game.MAX_HP, 0.0, 1.0)
	var f := hp_target / Game.MAX_HP
	hp_fill.color = Color(0.35, 0.92, 0.3) if f > 0.5 else (Color(1.0, 0.8, 0.25) if f > 0.25 else Color(1.0, 0.3, 0.3))

func set_hp(hp: int) -> void:
	hp_target = maxf(hp, 0)
	hp_lbl.text = "%d" % max(hp, 0)

func set_weapon(name: String, ammo: int) -> void:
	weapon_lbl.text = name + ("  ∞" if name == "FUZIL" else "  %d" % ammo)
	weapon_icon.modulate = Color.WHITE if name == "FUZIL" else Color(1.0, 0.75, 0.45)

func show_boss(on: bool) -> void:
	boss_box.visible = on

func set_boss_hp(hp: int, max_hp: int) -> void:
	boss_fill.size.x = 476.0 * clampf(float(hp) / max_hp, 0.0, 1.0)

func show_message(title: String, sub := "", time := 0.0) -> void:
	msg_id += 1
	var my := msg_id
	center_lbl.text = title
	sub_lbl.text = sub
	if time > 0.0:
		await get_tree().create_timer(time).timeout
		if my == msg_id:
			center_lbl.text = ""
			sub_lbl.text = ""
