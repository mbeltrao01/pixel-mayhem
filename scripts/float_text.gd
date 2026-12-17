class_name FloatText
extends Label
## Texto que sobe e some (CHECKPOINT!, +40 HP, BUM!...), como no jogo original.

static func spawn(parent: Node, text_value: String, pos: Vector2, color := Color(1, 0.86, 0.3), size := 16) -> FloatText:
	var l := FloatText.new()
	l.text = text_value
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.1))
	l.add_theme_constant_override("outline_size", 6)
	l.z_index = 40
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(240, 20)
	l.position = pos - Vector2(120, 34)
	parent.add_child(l)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 36.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.6)
	tw.chain().tween_callback(l.queue_free)
	return l
