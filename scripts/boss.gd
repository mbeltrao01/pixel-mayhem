class_name Boss
extends CharacterBody2D
## Sentinela MK-I, chefão da Floresta Perdida. Mesmo conjunto de ataques do jogo
## original: rajada de tiros, investida, salto esmagador (com ondas no pouso) e,
## abaixo de 45% de vida, chama 2 drones. Cada ataque tem aviso (brilho âmbar +
## alarme) e depois uma pausa para o jogador revidar. Só machuca atacando.

signal hp_changed(hp: int, max_hp: int)
signal defeated

const MAX_HP := 80
const GRAVITY := 1500.0
const MIN_X := 4418.0
const MAX_X := 5158.0

var hp := MAX_HP
var mode := "espera"   # espera | idle | burst | chargeTele | charge | summon | jumpTele | jump | dying
var t := 1.2
var shoot_t := 0.0
var dir := -1
var active := false
var was_air := false
var fall_vy := 0.0
var smoke_t := 0.0
var death_t := 0.0
var exploded := false
var player: Player
var sprite: ActorSprite
var body_shape: CollisionShape2D

func _ready() -> void:
	add_to_group("boss")
	collision_layer = 0
	set_collision_layer_value(3, true)
	set_collision_mask_value(1, true)
	var r := RectangleShape2D.new()
	r.size = Vector2(72, 92)
	body_shape = CollisionShape2D.new()
	body_shape.shape = r
	body_shape.position = Vector2(0, -46)
	add_child(body_shape)
	sprite = ActorSprite.new()
	sprite.setup("sentinela")
	add_child(sprite)
	sprite.play_anim("idle")
	sprite.face(dir)
	# dano de contato só na investida
	var hurt := Area2D.new()
	hurt.collision_layer = 0
	hurt.set_collision_mask_value(2, true)
	var hs := CollisionShape2D.new()
	hs.shape = r
	hs.position = body_shape.position
	hurt.add_child(hs)
	add_child(hurt)
	hurt.set_meta("boss", true)
	set_meta("hurtbox", hurt)

func activate() -> void:
	active = true
	mode = "idle"
	t = 1.2
	hp_changed.emit(hp, MAX_HP)

func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("jogador")
	velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)
	if mode == "dying":
		_dying(delta)
		return
	if not active:
		velocity.x = 0.0
		move_and_slide()
		return
	t -= delta
	_damage_smoke(delta)
	var pcx := player.global_position.x if player else global_position.x - 100.0
	if mode != "charge" and mode != "jump":
		dir = -1 if pcx < global_position.x else 1
	match mode:
		"idle":
			velocity.x = 0.0
			_anim("idle")
			if t <= 0.0:
				var r := randf()
				if hp < MAX_HP * 0.45 and r < 0.3:
					_tele("summon", 0.7)
				elif r < 0.45:
					_tele("chargeTele", 0.55)
				elif r < 0.75:
					mode = "burst"
					t = 0.9
					shoot_t = 0.0
					_anim("shoot")
				else:
					_tele("jumpTele", 0.38)
		"burst":
			velocity.x = 0.0
			shoot_t -= delta
			if shoot_t <= 0.0 and player:
				shoot_t = 0.16
				_shoot_at(player.global_position + Vector2(0, -22), 340.0)
			if t <= 0.0:
				_rest(0.8 + randf() * 0.5)
		"chargeTele":
			velocity.x = 0.0
			sprite.position.x = randf_range(-1.5, 1.5)
			if t <= 0.0:
				mode = "charge"
				t = 0.75
				sprite.position.x = 0.0
				Sfx.play("explosao", -10.0)
				_anim("charge")
		"charge":
			velocity.x = dir * 430.0
			if randf() < 0.5:
				Fx.spawn(get_parent(), "impacto", global_position + Vector2(-dir * 30, -4), 5, 7, 20.0).modulate = Color(0.9, 0.95, 0.85, 0.8)
			if player and _touching_player():
				player.take_damage(16, global_position)
			if t <= 0.0:
				_rest(0.9)
		"summon":
			velocity.x = 0.0
			if t <= 0.0:
				for i in 2:
					var d := Enemy.new()
					d.kind = "drone"
					d.position = global_position + Vector2(-20 + i * 40, -130)
					get_parent().add_child(d)
					Fx.spawn(get_parent(), "impacto", d.position, 0, 7, 20.0)
				_rest(1.1)
		"jumpTele":
			velocity.x = 0.0
			_anim("stomp", 0)
			if t <= 0.0:
				mode = "jump"
				velocity = Vector2(dir * 150.0, -700.0)
				get_tree().call_group("camera", "shake", 3.5)
				Sfx.play("pulo", -2.0, 0.0)
				_anim("stomp", 2)
		"jump":
			if velocity.y > 0.0:
				fall_vy = velocity.y
				_anim("stomp", 3)
	move_and_slide()
	global_position.x = clampf(global_position.x, MIN_X, MAX_X)
	var on_floor := is_on_floor()
	if was_air and on_floor:
		_land()
	was_air = not on_floor
	if mode != "charge":
		sprite.face(dir)

func _anim(a: String, hold_frame := -1) -> void:
	sprite.play_anim(a)
	if hold_frame >= 0:
		sprite.pause()
		sprite.frame = mini(hold_frame, sprite.sprite_frames.get_frame_count(a) - 1)

## Aviso antes do ataque: alarme, "!" e brilho âmbar piscando.
func _tele(next: String, time: float) -> void:
	mode = next
	t = time
	Sfx.play("laser", -4.0, 0.0)
	FloatText.spawn(get_parent(), "!", global_position + Vector2(0, -100), Color(1.0, 0.7, 0.2), 24)
	var tw := create_tween()
	for i in 3:
		tw.tween_property(sprite, "modulate", Color(1.8, 1.3, 0.5), time / 6.0)
		tw.tween_property(sprite, "modulate", Color.WHITE, time / 6.0)

## Depois de cada ataque, uma pausa parada: a janela para revidar.
func _rest(time: float) -> void:
	mode = "idle"
	t = time
	_anim("idle")

func _land() -> void:
	var impact := minf(1.0, (fall_vy if fall_vy > 0.0 else 500.0) / 760.0)
	get_tree().call_group("camera", "shake", 10.0 + impact * 9.0)
	Sfx.play("explosao", 0.0, 0.0)
	fall_vy = 0.0
	sprite.play_anim("stomp", true)
	sprite.frame = 4
	var foot := global_position
	for i in 5:
		Fx.spawn(get_parent(), "impacto", foot + Vector2(randf_range(-50, 50), -4), 0, 7, 20.0).modulate = Color(0.9, 0.78, 0.55)
	_shockwave(foot)
	FloatText.spawn(get_parent(), "BUM!", foot + Vector2(0, -110), Color(1.0, 0.55, 0.25), 20)
	if player and player.is_on_floor() and absf(player.global_position.x - foot.x) < 300.0:
		player.velocity.y = -150.0
	for s in [-1, 1]:
		var b := Bullet.new()
		b.from_player = false
		b.kind = "plasma"
		b.position = foot + Vector2(s * 20, -10)
		b.velocity = Vector2(s * 210.0, 0)
		b.damage = 10
		b.life = 1.4
		get_parent().add_child(b)
	if mode == "jump":
		_rest(0.9)

func _shockwave(at: Vector2) -> void:
	for k in 2:
		var ring := Line2D.new()
		ring.width = 4.0 - k * 1.5
		ring.default_color = Color(1.0, 0.85, 0.55, 0.9)
		ring.position = at
		ring.z_index = 15
		get_parent().add_child(ring)
		var max_r := 160.0 - k * 80.0
		var life := 0.5 - k * 0.15
		var set_r := func(r: float) -> void:
			var pts := PackedVector2Array()
			for i in 25:
				var a := PI + PI * i / 24.0
				pts.append(Vector2(cos(a) * r, sin(a) * r * 0.25))
			ring.points = pts
		var tw := ring.create_tween()
		tw.set_parallel(true)
		tw.tween_method(set_r, 12.0, max_r, life)
		tw.tween_property(ring, "modulate:a", 0.0, life)
		tw.chain().tween_callback(ring.queue_free)

func _shoot_at(target: Vector2, speed: float) -> void:
	var b := Bullet.new()
	b.from_player = false
	b.kind = "plasma"
	b.position = global_position + Vector2(dir * 44, -58)
	b.velocity = (target - b.position).normalized() * speed
	b.damage = 10
	b.life = 2.4
	get_parent().add_child(b)
	Fx.spawn(get_parent(), "fuzil", b.position, 0, 2, 30.0, dir < 0)
	Sfx.play("tiro", -10.0)

func _touching_player() -> bool:
	var hb: Area2D = get_meta("hurtbox")
	for b in hb.get_overlapping_bodies():
		if b is Player:
			return true
	return false

## Fumaça e faíscas que aumentam conforme a vida cai (dano progressivo).
func _damage_smoke(delta: float) -> void:
	var frac := 1.0 - float(hp) / MAX_HP
	if frac <= 0.25:
		return
	smoke_t -= delta
	if smoke_t <= 0.0:
		smoke_t = 0.14 if frac > 0.72 else 0.34
		_puff(global_position + Vector2(randf_range(-20, 20), -90))
	if frac > 0.5 and randf() < delta * 1.6:
		Fx.spawn(get_parent(), "impacto", global_position + Vector2(randf_range(-26, 26), randf_range(-80, -40)), 0, 5, 24.0).modulate = Color(0.5, 1.0, 1.0)

func _puff(at: Vector2) -> void:
	var p := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0
		pts.append(Vector2(cos(a), sin(a)) * randf_range(4.0, 6.0))
	p.polygon = pts
	p.color = Color(0.2, 0.2, 0.28, 0.85)
	p.position = at
	p.z_index = 12
	get_parent().add_child(p)
	var tw := p.create_tween()
	tw.set_parallel(true)
	tw.tween_property(p, "position", at + Vector2(randf_range(-12, 12), -50), 0.8)
	tw.tween_property(p, "scale", Vector2(2.2, 2.2), 0.8)
	tw.tween_property(p, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(p.queue_free)

func take_damage(dmg: int, from_pos := Vector2.ZERO, _dir := Vector2.ZERO) -> void:
	if not active or mode == "dying":
		return
	hp -= dmg
	Sfx.play("acerto", -10.0)
	sprite.flash_white(sprite, 0.05)
	if hp < MAX_HP * 0.5 and randf() < 0.5:
		Fx.spawn(get_parent(), "impacto", from_pos, 0, 5, 24.0).modulate = Color(0.5, 1.0, 1.0)
	hp_changed.emit(maxi(hp, 0), MAX_HP)
	if hp <= 0:
		hp = 0
		mode = "dying"
		death_t = 0.0
		velocity.x = 0.0
		Game.kills += 1
		Game.add_score(2000)
		FloatText.spawn(get_parent(), "+2000", global_position + Vector2(0, -120), Color(1.0, 0.86, 0.3), 20)
		FloatText.spawn(get_parent(), "PANE!", global_position + Vector2(0, -90), Color(1.0, 0.35, 0.3), 16)
		sprite.play_anim("hurt", true)

func _dying(delta: float) -> void:
	death_t += delta
	velocity.x = 0.0
	move_and_slide()
	sprite.position.x = randf_range(-1.5, 1.5)
	if randf() < delta * 6.0:
		Fx.spawn(get_parent(), "impacto", global_position + Vector2(randf_range(-30, 30), randf_range(-90, -10)), 0, 5, 24.0).modulate = Color(0.5, 1.0, 1.0) if randf() < 0.5 else Color(1, 0.9, 0.4)
	if randf() < delta * 2.2:
		Fx.spawn(get_parent(), "explosao", global_position + Vector2(randf_range(-30, 30), randf_range(-80, -20)), 0, 7, 20.0)
		Sfx.play("explosao", -6.0)
		get_tree().call_group("camera", "shake", 5.0)
	if death_t > 0.4 and sprite.current != "destroy":
		sprite.play_anim("destroy", true)
	if death_t >= 2.35 and not exploded:
		exploded = true
		for i in 6:
			var e := Fx.spawn(get_parent(), "explosao", global_position + Vector2(randf_range(-50, 50), randf_range(-100, -10)), 0, 7, 16.0)
			e.scale = Vector2(1.8, 1.8)
		_shockwave(global_position)
		Sfx.play("explosao", 2.0, 0.0)
		get_tree().call_group("camera", "shake", 18.0)
	if death_t >= 2.55 and is_physics_processing():
		set_physics_process(false)
		collision_layer = 0
		defeated.emit()
