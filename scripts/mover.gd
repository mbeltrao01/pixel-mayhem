class_name Mover
extends AnimatableBody2D
## Plataforma que sobe e desce sobre o buraco da cachoeira (só se pisa por cima).

var y_min := 322.0
var y_max := 438.0
var speed := 54.0
var w := 96.0
var tex: Texture2D
var dir := -1.0

func _ready() -> void:
	collision_layer = 0
	set_collision_layer_value(4, true)
	sync_to_physics = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(w, 10)
	cs.shape = r
	cs.one_way_collision = true
	cs.position = Vector2(w / 2.0, 5)
	add_child(cs)
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_rect = Rect2(0, 0, w, tex.get_height())
	s.position = Vector2(0, -3)
	add_child(s)
	# correntes até o alto da tela
	for cx in [8.0, w - 10.0]:
		var chain := Line2D.new()
		chain.points = PackedVector2Array([Vector2(cx, -2), Vector2(cx, -600)])
		chain.width = 2.0
		chain.default_color = Color(0.35, 0.33, 0.42)
		chain.z_index = -1
		add_child(chain)

func _physics_process(delta: float) -> void:
	position.y += dir * speed * delta
	if position.y <= y_min:
		position.y = y_min
		dir = 1.0
	elif position.y >= y_max:
		position.y = y_max
		dir = -1.0
