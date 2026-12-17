class_name Enemy
extends CharacterBody2D
## Inimigos do Mundo 1: soldado, drone e torreta (os do jogo original, com os mesmos
## números), mais blindado e cachorro robô das folhas novas.

const STATS := {
	"soldado": {"hp": 3, "vel": 55.0, "alcance": 280.0, "recarga": 1.5, "bala": 300.0, "pontos": 100, "caixa": Vector2(22, 42)},
	"blindado": {"hp": 7, "vel": 40.0, "alcance": 300.0, "recarga": 2.2, "bala": 300.0, "pontos": 250, "caixa": Vector2(26, 42)},
	"drone": {"hp": 2, "vel": 160.0, "alcance": 340.0, "recarga": 2.1, "bala": 260.0, "pontos": 150, "caixa": Vector2(30, 22)},
	"cachorro": {"hp": 3, "vel": 230.0, "alcance": 300.0, "recarga": 0.9, "bala": 0.0, "pontos": 150, "caixa": Vector2(34, 22)},
	"torreta": {"hp": 5, "vel": 0.0, "alcance": 360.0, "recarga": 1.7, "bala": 320.0, "pontos": 200, "caixa": Vector2(30, 36)},
}
const BULLET_DMG := 10
const CONTACT_DMG := 10

var patrol_range := 90.0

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
	hurt.body_entered.connect(func(b): if b is Player and state != "morto": b.take_damage(CONTACT_DMG, global_position))
	add_child(hurt)

func _play_move() -> void:
	match kind:
		"drone": sprite.play_anim("voar")
		"torreta": sprite.play_anim("idle")
		"cachorro": sprite.play_anim("correr")
		_: sprite.play_anim("andar")
	sprite.speed_scale = 1.0

func _physics_process(delta: float) -> void:
	t += delta
	if state == "morto":
		if kind != "drone" or not is_on_floor():
			velocity.y = min(velocity.y + 1500.0 * delta, 780.0)
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		move_and_slide()
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("jogador")
	var to_p: Vector2 = player.global_position - global_position if player else Vector2(9999, 0)
	var dist: float = absf(to_p.x)
	var sees: bool = player != null and not player.dead and dist < st["alcance"] and absf(to_p.y) < 90.0
	cooldown -= delta
	match kind:
		"drone": _drone(delta, to_p, sees)
		"cachorro": _dog(delta, to_p, sees)
		"torreta": _turret(delta, to_p)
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
		if absf(global_position.x - home.x) > patrol_range or is_on_wall() or _edge_ahead():
			patrol_dir = -1 if global_position.x > home.x else 1
			if is_on_wall() or _edge_ahead():
				patrol_dir = -patrol_dir
				home.x = global_position.x + patrol_dir * patrol_range * 0.8
	velocity.y = min(velocity.y + 1500.0 * delta, 780.0)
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
		b.position = global_position + Vector2(facing * 22, -28)
		var aim_at := player.global_position + Vector2(0, -24) if player else b.position + Vector2(facing, 0)
		var d := (aim_at - b.position).normalized()
		if signf(d.x) != float(facing) or absf(d.y) > 0.5:
			d = Vector2(facing, 0)
		b.velocity = d * float(st["bala"])
		b.damage = BULLET_DMG
		b.life = 2.0
		get_parent().add_child(b)
		Fx.spawn(get_parent(), "fuzil", b.position + Vector2(facing * 4, 0), 0, 1, 30.0, facing < 0)
		Sfx.play("tiro", -14.0)

func _drone(delta: float, to_p: Vector2, sees: bool) -> void:
	var target_y := home.y + sin(t * 2.2) * 12.0
	if sees:
		facing = 1 if to_p.x > 0 else -1
		# persegue e paira quase na linha de tiro do jogador (18 px acima do centro)
		var want := player.global_position.x - facing * 150.0
		velocity.x = clamp((want - global_position.x) * 2.2, -st["vel"], st["vel"])
		target_y = clampf(player.global_position.y - 40.0, home.y - 60.0, home.y + 70.0) + sin(t * 2.2) * 6.0
		if cooldown <= 0.0 and absf(to_p.x) < 260.0:
			cooldown = st["recarga"]
			sprite.play_anim("atacar", true)
			var b := Bullet.new()
			b.from_player = false
			b.kind = "plasma"
			var dir := (player.global_position + Vector2(0, -18) - global_position).normalized()
			b.velocity = dir * float(st["bala"])
			b.damage = BULLET_DMG
			b.position = global_position + Vector2(facing * 14, 2)
			b.life = 3.0
			get_parent().add_child(b)
			Sfx.play("laser", -10.0)
			sprite.animation_finished.connect(_play_move, CONNECT_ONE_SHOT)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 60.0 * delta)
	velocity.y = (target_y - global_position.y) * 2.5
	move_and_slide()

func _dog(delta: float, to_p: Vector2, sees: bool) -> void:
	if sees and absf(to_p.x) > 8.0:
		facing = 1 if to_p.x > 0 else -1
		velocity.x = move_toward(velocity.x, facing * st["vel"], 500.0 * delta)
		if absf(to_p.x) < 80.0 and cooldown <= 0.0 and is_on_floor():
			cooldown = st["recarga"]
			velocity.y = -400.0
			velocity.x = facing * 300.0
			sprite.play_anim("atacar", true)
			sprite.animation_finished.connect(_play_move, CONNECT_ONE_SHOT)
		elif sprite.current != "atacar":
			sprite.play_anim("correr")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
		if sprite.current == "correr":
			sprite.play_anim("correr")
			sprite.speed_scale = 0.4
	velocity.y = min(velocity.y + 1500.0 * delta, 780.0)
	move_and_slide()

func _turret(_delta: float, to_p: Vector2) -> void:
	velocity = Vector2.ZERO
	if player == null:
		return
	facing = 1 if to_p.x > 0 else -1
	var d := to_p + Vector2(0, -6)
	if d.length() < st["alcance"] and not player.dead:
		if cooldown <= 0.0:
			cooldown = st["recarga"]
			sprite.play_anim("atirar", true)
			sprite.animation_finished.connect(_play_move, CONNECT_ONE_SHOT)
			var b := Bullet.new()
			b.from_player = false
			b.kind = "plasma"
			b.position = global_position + Vector2(facing * 18, -26)
			b.velocity = (player.global_position + Vector2(0, -24) - b.position).normalized() * float(st["bala"])
			b.damage = BULLET_DMG
			b.life = 2.0
			get_parent().add_child(b)
			Sfx.play("laser", -10.0)
	else:
		cooldown = maxf(cooldown, 0.8)

func _edge_ahead() -> bool:
	if not is_on_floor():
		return false
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(patrol_dir * 16.0, -4.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 20))
	q.collision_mask = 1 | 8
	return space.intersect_ray(q).is_empty()

func take_damage(dmg: int, from_pos := Vector2.ZERO, dir := Vector2.ZERO) -> void:
	if state == "morto":
		return
	hp -= dmg
	Sfx.play("acerto", -12.0)
	sprite.flash_white(sprite, 0.05)
	if kind != "blindado" and kind != "torreta":
		velocity.x += dir.x * 40.0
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
	velocity = Vector2(k * 120.0, -280.0) if kind != "torreta" else Vector2.ZERO
	sprite.play_anim("morrer", true)
	FloatText.spawn(get_parent(), "+%d" % st["pontos"], global_position + Vector2(0, -40), Color(1.0, 0.86, 0.3), 12)
	if kind == "drone" or kind == "torreta":
		Fx.spawn(get_parent(), "explosao", global_position, 0, 7, 20.0)
		Sfx.play("explosao", -6.0)
		get_tree().call_group("camera", "shake", 3.0)
	await get_tree().create_timer(2.5).timeout
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.6)
	tw.tween_callback(queue_free)
