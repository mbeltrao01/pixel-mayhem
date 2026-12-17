extends CanvasLayer
## Tela de vitória ou de derrota, com botões (mouse ou teclado).

var win := true
var title := ""
var message := ""

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.color = Color(0.03, 0.02, 0.07, 0.0)
	dim.size = Vector2(960, 540)
	add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.78, 0.5)
	var box := VBoxContainer.new()
	box.position = Vector2(80, 110)
	box.size = Vector2(800, 340)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	_label(box, title, 32, Color(1.0, 0.86, 0.3) if win else Color(1.0, 0.4, 0.35))
	_label(box, message, 12, Color(0.9, 0.92, 1.0))
	if win:
		var rank := "S" if Game.score >= 9500 else ("A" if Game.score >= 7500 else ("B" if Game.score >= 5500 else "C"))
		_label(box, "RANK %s" % rank, 24, Color(0.45, 1.0, 0.4))
	var secs := int(Game.play_time)
	_label(box, "PONTOS %d    TEMPO %d:%02d    MOEDAS %d    INIMIGOS %d" % [Game.score, secs / 60, secs % 60, Game.coins, Game.kills], 12, Color.WHITE)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var first: Button
	if win:
		var nxt := _button(row, "PRÓXIMO MUNDO", Callable())
		nxt.disabled = true
		nxt.tooltip_text = "Deserto Militar: próxima etapa"
		first = _button(row, "JOGAR DE NOVO", _retry)
	else:
		first = _button(row, "TENTAR DE NOVO", _retry)
	_button(row, "MENU INICIAL", _menu)
	first.grab_focus()

func _label(parent: Control, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(800, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.1))
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l

func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 14)
	b.custom_minimum_size = Vector2(230, 44)
	if cb.is_valid():
		b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _retry() -> void:
	get_tree().paused = false
	Game.new_run()
	get_tree().reload_current_scene()

func _menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/title.tscn")
