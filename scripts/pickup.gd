class_name Pickup
extends Area2D
## Itens: moeda, kit médico e munição de escopeta. Flutuam e brilham.

@export var kind := "moeda"
var t := 0.0
var base_y := 0.0
var sprite: AnimatedSprite2D
var vy := -120.0
var settled := false

const DATA := {
	"moeda": {"arquivo": "res://assets/items/coin.png", "w": 17},
	"kit": {"arquivo": "res://assets/items/medkit.png", "w": 20},
	"municao": {"arquivo": "res://assets/items/ammo.png", "w": 23},
}

func _ready() -> void:
	collision_layer = 0
	set_collision_mask_value(2, true)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 16)
	cs.shape = r
	add_child(cs)
	sprite = AnimatedSprite2D.new()
	var d: Dictionary = DATA[kind]
	sprite.sprite_frames = AnimLib.strip_frames(d["arquivo"], d["w"], 10.0)
	sprite.play("default")
	add_child(sprite)
	body_entered.connect(_on_body)
	base_y = position.y
	t = randf() * 6.0

func _physics_process(delta: float) -> void:
	t += delta
	if not settled:
		vy += 600.0 * delta
		position.y += vy * delta
		var space := get_world_2d().direct_space_state
		var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 10))
		q.collision_mask = 1 | 8 | 16
		var hit := space.intersect_ray(q)
		if vy > 0.0 and not hit.is_empty():
			position.y = hit["position"].y - 10.0
			base_y = position.y
			settled = true
		return
	sprite.position.y = sin(t * 3.0) * 1.5

func _on_body(b: Node) -> void:
	if not b is Player:
		return
	var p := b as Player
	match kind:
		"moeda":
			Game.coins += 1
			Game.add_score(50)
			Sfx.play("moeda", -8.0)
		"kit":
			p.heal(2)
			Sfx.play("item", -6.0)
		"municao":
			p.give_shells(20)
			Sfx.play("item", -6.0)
	queue_free()

static func placed(kind_name: String, pos: Vector2) -> Pickup:
	var p := Pickup.new()
	p.kind = kind_name
	p.position = pos
	p.settled = true
	return p
