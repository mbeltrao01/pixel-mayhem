class_name Crate
extends CharacterBody2D
## Caixote de madeira: dá para subir em cima, empurrar andando contra ele
## e quebrar com tiros (pode soltar item). Igual ao jogo original.

const GRAVITY := 1500.0
const GROUND_FRICTION := 2200.0
const SIZE := Vector2(28, 28)

var hp := 2
var broken := false
var sprite: AnimatedSprite2D
var drop := ""            # item garantido ao quebrar ("" = sorteio)

func _ready() -> void:
	add_to_group("objetos")
	collision_layer = 0
	set_collision_layer_value(5, true)
	set_collision_mask_value(1, true)
	set_collision_mask_value(4, true)
	set_collision_mask_value(5, true)
	floor_snap_length = 2.0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = SIZE
	cs.shape = r
	cs.position = Vector2(0, -SIZE.y / 2.0)
	add_child(cs)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = AnimLib.frames_for("cenario")
	sprite.animation = "caixote"
	sprite.frame = 0
	var m := AnimLib.info("cenario", "caixote")
	sprite.offset = Vector2(0, -float(m["frame_h"]) / 2.0 + 4.0)
	sprite.scale = Vector2(0.86, 0.86)
	add_child(sprite)

## Chamado pelo jogador quando encosta de lado.
func push(dir: float, speed: float) -> void:
	if broken:
		return
	velocity.x = dir * maxf(absf(velocity.x), speed)
	if is_on_floor() and randf() < 0.35:
		Fx.spawn(get_parent(), "impacto", global_position + Vector2(-dir * 12, -2), 5, 7, 20.0).modulate = Color(1, 0.95, 0.8, 0.7)

func _physics_process(delta: float) -> void:
	if broken:
		return
	var was_falling := velocity.y > 240.0
	velocity.y = minf(velocity.y + GRAVITY * delta, 760.0)
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, GROUND_FRICTION * delta)
	sprite.rotation = clampf(velocity.x * 0.0006, -0.12, 0.12)
	move_and_slide()
	if is_on_floor() and was_falling:
		Fx.spawn(get_parent(), "impacto", global_position + Vector2(0, -2), 5, 7, 20.0)
	if global_position.y > 700.0:
		queue_free()

func take_damage(dmg: int, _from := Vector2.ZERO, _dir := Vector2.ZERO) -> void:
	if broken:
		return
	hp -= dmg
	Sfx.play("acerto", -14.0)
	if hp > 0:
		sprite.frame = 2
		var tw := create_tween()
		tw.tween_property(sprite, "position:x", 2.0, 0.03)
		tw.tween_property(sprite, "position:x", -2.0, 0.03)
		tw.tween_property(sprite, "position:x", 0.0, 0.03)
		return
	broken = true
	collision_layer = 0
	collision_mask = 0
	Game.add_score(20)
	sprite.frame = 3
	_drop_item()
	await get_tree().create_timer(0.12).timeout
	sprite.frame = 4
	var tw2 := create_tween()
	tw2.tween_interval(0.5)
	tw2.tween_property(self, "modulate:a", 0.0, 0.3)
	tw2.tween_callback(queue_free)

func _drop_item() -> void:
	var item := drop
	if item == "":
		var roll := randf()
		item = "moeda"
		if roll < 0.2:
			item = "municao"
		elif roll < 0.3:
			item = "kit"
	var p := Pickup.new()
	p.kind = item
	p.position = position + Vector2(0, -18)
	get_parent().call_deferred("add_child", p)
