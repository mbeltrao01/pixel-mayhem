class_name Bullet
extends Area2D
## Projétil. Do jogador acerta inimigos e objetos; do inimigo acerta o jogador.

var velocity := Vector2.ZERO
var damage := 1
var from_player := true
var life := 1.2
var kind := "fuzil"   # fuzil | escopeta | plasma | inimigo
var sprite: AnimatedSprite2D

func _ready() -> void:
	collision_layer = 0
	monitoring = true
	# camadas: 1 mundo, 2 jogador, 3 inimigos, 4 plataformas, 5 objetos
	if from_player:
		set_collision_mask_value(1, true)
		set_collision_mask_value(3, true)
		set_collision_mask_value(5, true)
	else:
		set_collision_mask_value(1, true)
		set_collision_mask_value(2, true)
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(8, 4) if kind != "plasma" else Vector2(8, 8)
	shape.shape = r
	add_child(shape)
	sprite = AnimatedSprite2D.new()
	var src := AnimLib.frames_for("efeitos")
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", 16)
	match kind:
		"plasma":
			sf.add_frame("default", src.get_frame_texture("laser", 3))
			sprite.offset = Vector2(-6, 0)
		_:
			sf.add_frame("default", src.get_frame_texture("fuzil", 5))
	sprite.sprite_frames = sf
	sprite.play("default")
	if velocity.x < 0:
		sprite.flip_h = true
		sprite.offset.x = -sprite.offset.x
	sprite.rotation = velocity.angle() if velocity.x >= 0 else velocity.angle() - PI
	if not from_player:
		sprite.modulate = Color(1.0, 0.55, 0.45) if kind != "plasma" else Color(1, 1, 1)
	add_child(sprite)
	body_entered.connect(_on_hit)
	area_entered.connect(_on_hit)

func _physics_process(delta: float) -> void:
	position += velocity * delta
	life -= delta
	if life <= 0.0:
		queue_free()

func _on_hit(other: Node) -> void:
	if is_queued_for_deletion():
		return
	var target := other
	if not target.has_method("take_damage") and target.get_parent() and target.get_parent().has_method("take_damage"):
		target = target.get_parent()
	if target.has_method("take_damage"):
		if from_player and target.is_in_group("jogador"):
			return
		if not from_player and not target.is_in_group("jogador"):
			return
		target.take_damage(damage, global_position, velocity.normalized())
	Fx.spawn(get_parent(), "impacto", global_position, 0, 4, 24.0, velocity.x < 0)
	queue_free()
