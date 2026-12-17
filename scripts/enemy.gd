class_name Enemy
extends CharacterBody2D
## Inimigos do Mundo 1: soldado, blindado, drone e cachorro robô.
## Cada tipo tem vida, velocidade, alcance e um ataque próprio.

const STATS := {
	"soldado": {"hp": 3, "vel": 34.0, "alcance": 210.0, "recarga": 1.5, "pontos": 100, "caixa": Vector2(14, 36)},
	"blindado": {"hp": 7, "vel": 22.0, "alcance": 230.0, "recarga": 2.2, "pontos": 250, "caixa": Vector2(18, 38)},
	"drone": {"hp": 2, "vel": 55.0, "alcance": 240.0, "recarga": 2.4, "pontos": 150, "caixa": Vector2(22, 20)},
	"cachorro": {"hp": 3, "vel": 150.0, "alcance": 230.0, "recarga": 0.9, "pontos": 150, "caixa": Vector2(30, 20)},
}

@export var kind := "soldado"
var hp := 3
var facing := -1
var home := Vector2.ZERO
var patrol_dir := -1
var cooldown := 1.0
var state := "patrulha"   # patrulha | ataque | morto
var attack_t := 0.0
var burst := 0
var t := 0.0
var player: Player
var sprite: ActorSprite
var st: Dictionary

func _ready() -> void:
	add_to_group("inimigos")
	st = STATS[kind]
	hp = st["hp"]
	collision_layer = 0
	set_collision_layer_value(3, true)
	set_collision_mask_value(1, true)
	set_collision_mask_value(4, true)
	set_collision_mask_value(5, true)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = st["caixa"]
	cs.shape = r
	cs.position = Vector2(0, -r.size.y / 2.0) if kind != "drone" else Vector2.ZERO
	add_child(cs)
	sprite = ActorSprite.new()
	sprite.center_v = kind == "drone"
	sprite.setup(kind)
	add_child(sprite)
	home = global_position
	cooldown = randf_range(0.6, 1.6)
	t = randf() * 10.0
	_play_move()
	# contato com o jogador causa dano
	var hurt := Area2D.new()
	hurt.collision_layer = 0
	hurt.set_collision_mask_value(2, true)
	var hs := CollisionShape2D.new()
	hs.shape = r
	hs.position = cs.position
	hurt.add_child(hs)
	hurt.body_entered.connect(func(b): if b is Player and state != "morto": b.take_damage(1, global_position))
	add_child(hurt)

func _play_move() -> void:
	match kind:
		"drone": sprite.play_anim("voar")
		"cachorro": sprite.play_anim("correr")
		_: sprite.play_anim("andar")
	sprite.speed_scale = 1.0

func _physics_process(delta: float) -> void:
	t += delta
	if state == "morto":
		if kind != "drone" or not is_on_floor():
			velocity.y = min(velocity.y + 900.0 * delta, 400.0)
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
		move_and_slide()
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("jogador")
	var to_p: Vector2 = player.global_position - global_position if player else Vector2(9999, 0)
	var dist: float = absf(to_p.x)
	var sees: bool = player != null and not player.dead and dist < st["alcance"] and absf(to_p.y) < 80.0
	cooldown -= delta
	match kind:
		"drone": _drone(delta, to_p, sees)
		"cachorro": _dog(delta, to_p, sees)
		_: _soldier(delta, to_p, sees)
	sprite.face(facing)

func _soldier(delta: float, to_p: Vector2, sees: bool) -> void:
	if state == "ataque":
		velocity.x = 0.0
		attack_t -= delta
		if attack_t <= 0.0:
			state = "patrulha"
			_play_move()
	elif sees:
		facing = 1 if to_p.x > 0 else -1
		if cooldown <= 0.0:
			state = "ataque"
			burst = 3 if kind == "blindado" else 1
			attack_t = 0.5 + 0.18 * burst
			sprite.play_anim("atirar", true)
			_fire_burst()
		else:
			velocity.x = 0.0
			sprite.play_anim("andar")
			sprite.pause()
	else:
		velocity.x = patrol_dir * st["vel"]
		facing = patrol_dir
		sprite.play_anim("andar")
		if not sprite.is_playing():
			sprite.play()
		if absf(global_position.x - home.x) > 60.0 or is_on_wall() or _edge_ahead():
			patrol_dir = -1 if global_position.x > home.x else 1
			if is_on_wall() or _edge_ahead():
				patrol_dir = -patrol_dir
				home.x = global_position.x + patrol_dir * 55.0
	velocity.y = min(velocity.y + 900.0 * delta, 400.0)
	move_and_slide()

func _fire_burst() -> void:
	cooldown = st["recarga"] + randf_range(0.0, 0.6)
	for i in burst:
		await get_tree().create_timer(0.12 + i * 0.16).timeout
		if state == "morto" or not is_inside_tree():
			return
		var b := Bullet.new()
		b.from_player = false
		b.kind = "inimigo"
		b.velocity = Vector2(facing * 170.0, 0)
		b.position = global_position + Vector2(facing * 22, -26)
		b.life = 2.0
		get_parent().add_child(b)
		Fx.spawn(get_parent(), "fuzil", b.position + Vector2(facing * 4, 0), 0, 1, 30.0, facing < 0)
		Sfx.play("tiro", -14.0)

func _drone(delta: float, to_p: Vector2, sees: bool) -> void:
	var target_y := home.y + sin(t * 2.2) * 8.0
	if sees:
		facing = 1 if to_p.x > 0 else -1
		var want := player.global_position.x - facing * 110.0
		velocity.x = clamp((want - global_position.x) * 1.5, -st["vel"], st["vel"])
		if cooldown <= 0.0:
			cooldown = st["recarga"]
			sprite.play_anim("atacar", true)
			var b := Bullet.new()
			b.from_player = false
			b.kind = "plasma"
			var dir := (player.global_position + Vector2(0, -18) - global_position).normalized()
			b.velocity = dir * 150.0
			b.position = global_position + Vector2(facing * 14, 2)
			b.life = 3.0
			get_parent().add_child(b)
			Sfx.play("laser", -10.0)
			sprite.animation_finished.connect(_play_move, CONNECT_ONE_SHOT)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 60.0 * delta)
	velocity.y = (target_y - global_position.y) * 4.0
	move_and_slide()

func _dog(delta: float, to_p: Vector2, sees: bool) -> void:
	if sees and absf(to_p.x) > 8.0:
		facing = 1 if to_p.x > 0 else -1
		velocity.x = move_toward(velocity.x, facing * st["vel"], 500.0 * delta)
		if absf(to_p.x) < 40.0 and cooldown <= 0.0 and is_on_floor():
			cooldown = st["recarga"]
			velocity.y = -200.0
			velocity.x = facing * 190.0
			sprite.play_anim("atacar", true)
			sprite.animation_finished.connect(_play_move, CONNECT_ONE_SHOT)
		elif sprite.current != "atacar":
			sprite.play_anim("correr")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		if sprite.current == "correr":
			sprite.play_anim("correr")
			sprite.speed_scale = 0.4
	velocity.y = min(velocity.y + 900.0 * delta, 400.0)
	move_and_slide()

func _edge_ahead() -> bool:
	if not is_on_floor():
		return false
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(patrol_dir * 12.0, -4.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 16))
	q.collision_mask = 1 | 8
	return space.intersect_ray(q).is_empty()

func take_damage(dmg: int, from_pos := Vector2.ZERO, dir := Vector2.ZERO) -> void:
	if state == "morto":
		return
	hp -= dmg
	Sfx.play("acerto", -12.0)
	sprite.flash_white(sprite, 0.05)
	if kind != "blindado":
		velocity.x += dir.x * 30.0
	if hp <= 0:
		_die(dir)

func _die(dir: Vector2) -> void:
	state = "morto"
	Game.add_score(st["pontos"])
	Game.kills += 1
	collision_layer = 0
	for c in get_children():
		if c is Area2D:
			c.queue_free()
	set_collision_mask_value(5, false)
	var k := 1.0 if dir.x >= 0 else -1.0
	velocity = Vector2(k * 60.0, -140.0)
	sprite.play_anim("morrer", true)
	if kind == "drone":
		Fx.spawn(get_parent(), "explosao", global_position, 0, 7, 20.0)
		Sfx.play("explosao", -6.0)
		get_tree().call_group("camera", "shake", 3.0)
	await get_tree().create_timer(2.5).timeout
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.6)
	tw.tween_callback(queue_free)
