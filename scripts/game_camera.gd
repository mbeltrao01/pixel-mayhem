class_name GameCamera
extends Camera2D
## Câmera que segue o jogador com antecipação na direção em que ele olha, e treme.

var target: Node2D
var trauma := 0.0
var look := 0.0

func _ready() -> void:
	add_to_group("camera")
	position_smoothing_enabled = true
	position_smoothing_speed = 7.0
	limit_top = 0
	limit_bottom = 270

func shake(amount: float) -> void:
	trauma = max(trauma, amount)

func _process(delta: float) -> void:
	if target and is_instance_valid(target):
		var f := 1.0
		if target is Player:
			f = float((target as Player).facing)
		look = lerp(look, f * 48.0, 2.5 * delta)
		global_position = Vector2(target.global_position.x + look, 135.0)
	if trauma > 0.0:
		offset = Vector2(randf_range(-trauma, trauma), randf_range(-trauma, trauma)).round()
		trauma = max(0.0, trauma - 18.0 * delta)
	else:
		offset = Vector2.ZERO
