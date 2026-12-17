class_name Prop
extends StaticBody2D
## Barril explosivo: um tiro e ele explode, ferindo quem estiver perto
## (raio 80 px, 15 de dano no jogador, como no jogo original).

@export var kind := "barril"
var broken := false
var sprite: AnimatedSprite2D
var t := 0.0

func _ready() -> void:
	add_to_group("objetos")
	collision_layer = 0
	set_collision_layer_value(5, true)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(22, 34)
	cs.shape = r
	cs.position = Vector2(0, -r.size.y / 2.0)
	add_child(cs)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = AnimLib.frames_for("cenario")
	sprite.animation = kind
	sprite.frame = 0
	var m := AnimLib.info("cenario", kind)
	sprite.offset = Vector2(0, -float(m["frame_h"]) / 2.0 + 3.0)
	sprite.scale = Vector2(0.85, 0.85)
	add_child(sprite)
	t = randf() * 6.0

func _process(delta: float) -> void:
	if broken:
		return
	# brilho fraco pulsando: avisa que explode, sem placa
	t += delta
	sprite.modulate = Color(1.0, 1.0 - 0.08 * (0.5 + 0.5 * sin(t * 4.0)), 1.0 - 0.12 * (0.5 + 0.5 * sin(t * 4.0)))

func take_damage(_dmg: int, _from := Vector2.ZERO, _dir := Vector2.ZERO) -> void:
	if broken:
		return
	broken = true
	collision_layer = 0
	_explode()

func _explode() -> void:
	Game.add_score(50)
	Sfx.play("explosao", -2.0)
	get_tree().call_group("camera", "shake", 9.0)
	sprite.modulate = Color.WHITE
	sprite.frame = 3
	Fx.spawn(get_parent(), "explosao", global_position + Vector2(0, -26), 0, 7, 18.0).scale = Vector2(1.6, 1.6)
	FloatText.spawn(get_parent(), "BUM!", global_position + Vector2(0, -30), Color(1.0, 0.55, 0.25))
	var c := global_position + Vector2(0, -17)
	for n in get_tree().get_nodes_in_group("inimigos"):
		if n.global_position.distance_to(c) < 90.0:
			n.take_damage(5, c, (n.global_position - c).normalized())
	for n in get_tree().get_nodes_in_group("jogador"):
		if (n.global_position + Vector2(0, -21)).distance_to(c) < 80.0:
			n.take_damage(15, c)
	for n in get_tree().get_nodes_in_group("objetos"):
		if n != self and n.global_position.distance_to(c) < 90.0:
			n.call_deferred("take_damage", 5)
	await get_tree().create_timer(0.25).timeout
	sprite.frame = 4
