class_name Prop
extends StaticBody2D
## Caixote (quebra e pode soltar item) e barril (explode e machuca quem estiver perto).

@export var kind := "caixote"
var hp := 3
var broken := false
var sprite: AnimatedSprite2D

func _ready() -> void:
	add_to_group("objetos")
	collision_layer = 0
	set_collision_layer_value(5, true)
	hp = 3 if kind == "caixote" else 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(28, 28) if kind == "caixote" else Vector2(22, 32)
	cs.shape = r
	cs.position = Vector2(0, -r.size.y / 2.0)
	add_child(cs)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = AnimLib.frames_for("cenario")
	sprite.animation = kind
	sprite.frame = 0
	var m := AnimLib.info("cenario", kind)
	sprite.offset = Vector2(0, -float(m["frame_h"]) / 2.0 + 1.0)
	add_child(sprite)

func take_damage(dmg: int, _from := Vector2.ZERO, _dir := Vector2.ZERO) -> void:
	if broken:
		return
	hp -= dmg
	Sfx.play("acerto", -14.0)
	if hp > 0:
		sprite.frame = 1 if hp >= 2 else 2
		var tw := create_tween()
		tw.tween_property(sprite, "position:x", 1.5, 0.03)
		tw.tween_property(sprite, "position:x", -1.5, 0.03)
		tw.tween_property(sprite, "position:x", 0.0, 0.03)
		return
	broken = true
	collision_layer = 0
	if kind == "caixote":
		Game.add_score(20)
		sprite.frame = 3
		await get_tree().create_timer(0.12).timeout
		sprite.frame = 4
		_drop_item()
	else:
		_explode()

func _drop_item() -> void:
	var roll := randf()
	var item := "moeda"
	if roll < 0.25:
		item = "municao"
	elif roll < 0.4:
		item = "kit"
	var p := Pickup.new()
	p.kind = item
	p.position = position + Vector2(0, -14)
	get_parent().call_deferred("add_child", p)

func _explode() -> void:
	Game.add_score(50)
	Sfx.play("explosao", -3.0)
	get_tree().call_group("camera", "shake", 6.0)
	sprite.frame = 3
	Fx.spawn(get_parent(), "explosao", global_position + Vector2(0, -22), 0, 7, 18.0)
	var c := global_position + Vector2(0, -16)
	for n in get_tree().get_nodes_in_group("inimigos"):
		if n.global_position.distance_to(c) < 56.0:
			n.take_damage(5, c, (n.global_position - c).normalized())
	for n in get_tree().get_nodes_in_group("jogador"):
		if n.global_position.distance_to(c) < 44.0:
			n.take_damage(1, c)
	for n in get_tree().get_nodes_in_group("objetos"):
		if n != self and n.global_position.distance_to(c) < 56.0:
			n.call_deferred("take_damage", 5)
	await get_tree().create_timer(0.25).timeout
	sprite.frame = 4
