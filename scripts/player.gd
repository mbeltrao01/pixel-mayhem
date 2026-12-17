class_name Player
extends CharacterBody2D
## Herói (Max ou Val). Corrida com aceleração, pulo com coyote time e buffer,
## pulo de altura variável, agachar, atirar parado/correndo/agachado, troca de arma.

signal hp_changed(hp: int)
signal weapon_changed(name: String, ammo: int)
signal died

const SPEED := 132.0
const ACCEL := 1100.0
const FRICTION := 1400.0
const AIR_ACCEL := 800.0
const JUMP_V := 335.0
const GRAVITY := 900.0
const FALL_GRAVITY := 1250.0
const MAX_FALL := 420.0
const COYOTE := 0.1
const JUMP_BUFFER := 0.12

const WEAPONS := {
	"fuzil": {"nome": "FUZIL", "cadencia": 0.13, "dano": 1, "vel": 380.0, "projeteis": 1, "abertura": 0.03, "som": "tiro"},
	"escopeta": {"nome": "ESCOPETA", "cadencia": 0.45, "dano": 1, "vel": 330.0, "projeteis": 5, "abertura": 0.22, "som": "escopeta"},
}

var facing := 1
var hp := Game.MAX_HP
var invuln := 0.0
var coyote := 0.0
var jump_buf := 0.0
var fire_t := 0.0
var shoot_pose_t := 0.0
var land_t := 0.0
var crouching := false
var dead := false
var weapon := "fuzil"
var shells := 0
var drop_t := 0.0
var spawn_point := Vector2.ZERO
var was_on_floor := true

var sprite: ActorSprite
var muzzle_fx: AnimatedSprite2D
var shape: CollisionShape2D
var rect: RectangleShape2D

func _ready() -> void:
	add_to_group("jogador")
	collision_layer = 0
	set_collision_layer_value(2, true)
	set_collision_mask_value(1, true)
	set_collision_mask_value(4, true)
	set_collision_mask_value(5, true)
	floor_snap_length = 4.0
	shape = CollisionShape2D.new()
	rect = RectangleShape2D.new()
	rect.size = Vector2(14, 38)
	shape.shape = rect
	shape.position = Vector2(2, -19)
	add_child(shape)
	sprite = ActorSprite.new()
	sprite.setup(Game.hero)
	add_child(sprite)
	sprite.play_anim("idle")
	muzzle_fx = AnimatedSprite2D.new()
	var src := AnimLib.frames_for("efeitos")
	var sf := SpriteFrames.new()
	sf.set_animation_loop("default", false)
	sf.set_animation_speed("default", 30)
	for i in 3:
		sf.add_frame("default", src.get_frame_texture("fuzil", i))
	muzzle_fx.sprite_frames = sf
	muzzle_fx.visible = false
	muzzle_fx.animation_finished.connect(func(): muzzle_fx.visible = false)
	sprite.add_child(muzzle_fx)
	spawn_point = global_position

func _physics_process(delta: float) -> void:
	if dead:
		velocity.y = min(velocity.y + GRAVITY * delta, MAX_FALL)
		move_and_slide()
		return
	invuln = max(0.0, invuln - delta)
	sprite.visible = invuln <= 0.0 or int(invuln * 20.0) % 2 == 0
	fire_t -= delta
	shoot_pose_t -= delta
	land_t -= delta
	drop_t -= delta
	set_collision_mask_value(4, drop_t <= 0.0)

	var dir := Input.get_axis("esquerda", "direita")
	var on_floor := is_on_floor()
	crouching = on_floor and Input.is_action_pressed("baixo")
	if crouching:
		dir = 0.0
	rect.size.y = 26.0 if crouching else 38.0
	shape.position.y = -rect.size.y / 2.0

	# movimento horizontal
	if dir != 0.0:
		facing = 1 if dir > 0 else -1
		velocity.x = move_toward(velocity.x, dir * SPEED, (ACCEL if on_floor else AIR_ACCEL) * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, (FRICTION if on_floor else AIR_ACCEL * 0.5) * delta)

	# pulo
	coyote = COYOTE if on_floor else coyote - delta
	if Input.is_action_just_pressed("pular"):
		jump_buf = JUMP_BUFFER
	else:
		jump_buf -= delta
	if jump_buf > 0.0 and Input.is_action_pressed("baixo") and on_floor and _on_platform():
		drop_t = 0.25
		jump_buf = 0.0
		position.y += 2
	elif jump_buf > 0.0 and coyote > 0.0:
		velocity.y = -JUMP_V
		jump_buf = 0.0
		coyote = 0.0
		Sfx.play("pulo", -10.0)
		sprite.play_anim("pular", true)
	if not Input.is_action_pressed("pular") and velocity.y < -120.0:
		velocity.y = -120.0  # pulo variável: soltar o botão corta a subida
	var g := FALL_GRAVITY if velocity.y > 0.0 else GRAVITY
	velocity.y = min(velocity.y + g * delta, MAX_FALL)

	move_and_slide()
	if is_on_floor() and not was_on_floor:
		land_t = 0.12
		var dust := Fx.spawn(get_parent(), "impacto", global_position + Vector2(0, -2), 5, 7, 20.0)
		dust.modulate = Color(1, 0.95, 0.8, 0.8)
	was_on_floor = is_on_floor()
	if is_on_floor():
		spawn_point = global_position

	# tiro
	if Input.is_action_just_pressed("trocar_arma"):
		swap_weapon()
	if Input.is_action_pressed("atirar") and fire_t <= 0.0:
		_shoot()

	sprite.face(facing)
	_animate()

	if global_position.y > 330.0:
		_fell_in_pit()

func _on_platform() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var col := c.get_collider()
		if col is CollisionObject2D and (col as CollisionObject2D).get_collision_layer_value(4):
			return true
	return false

func _animate() -> void:
	if not is_on_floor():
		if velocity.y < -120.0:
			_set_frame("pular", 0)
		elif velocity.y < 80.0:
			_set_frame("pular", 1)
		else:
			_set_frame("pular", 2)
		return
	if land_t > 0.0:
		_set_frame("pular", 3)
		return
	if crouching:
		_set_frame("atirar", 2)
		return
	if abs(velocity.x) > 10.0:
		sprite.play_anim("correr")
		sprite.speed_scale = clamp(abs(velocity.x) / SPEED, 0.5, 1.0)
		return
	sprite.speed_scale = 1.0
	if shoot_pose_t > 0.0:
		# alterna os dois quadros de tiro em pé (com clarão do próprio desenho)
		_set_frame("atirar", 0 if int(shoot_pose_t * 30.0) % 2 == 0 else 3)
		return
	sprite.play_anim("idle")

func _set_frame(anim: String, f: int) -> void:
	sprite.play_anim(anim)
	sprite.pause()
	sprite.frame = min(f, sprite.sprite_frames.get_frame_count(anim) - 1)

func _muzzle_local() -> Vector2:
	if crouching:
		return Vector2(22, -21)
	if not is_on_floor():
		return Vector2(18, -30)
	if abs(velocity.x) > 10.0:
		return Vector2(22, -27)
	return Vector2(24, -30)

func _shoot() -> void:
	var w: Dictionary = WEAPONS[weapon]
	fire_t = w["cadencia"]
	shoot_pose_t = 0.25
	var m := _muzzle_local()
	var origin := global_position + Vector2(m.x * facing, m.y)
	for i in int(w["projeteis"]):
		var b := Bullet.new()
		var ang := randf_range(-w["abertura"], w["abertura"])
		if int(w["projeteis"]) > 1:
			ang = lerp(-w["abertura"], w["abertura"], float(i) / float(int(w["projeteis"]) - 1))
		b.velocity = Vector2(facing, 0).rotated(ang * facing) * w["vel"]
		b.damage = w["dano"]
		b.life = 1.1 if weapon == "fuzil" else 0.45
		b.position = origin
		get_parent().add_child(b)
	Sfx.play(w["som"], -8.0)
	# clarão desenhado quando o quadro não tem o seu próprio
	if abs(velocity.x) > 10.0 or not is_on_floor() or crouching:
		muzzle_fx.position = Vector2(m.x + 6, m.y)
		muzzle_fx.visible = true
		muzzle_fx.play("default")
		muzzle_fx.frame = 0
	# cápsula ejetada
	var casing := Fx.spawn(get_parent(), "fuzil", global_position + Vector2((m.x - 12) * facing, m.y - 2), 7, 7, 8.0)
	var tw := casing.create_tween()
	tw.tween_property(casing, "position", casing.position + Vector2(-10 * facing, -8), 0.12)
	tw.tween_property(casing, "position", casing.position + Vector2(-16 * facing, 14), 0.2)
	if weapon == "escopeta":
		shells -= 1
		get_tree().call_group("camera", "shake", 2.5)
		if shells <= 0:
			weapon = "fuzil"
		weapon_changed.emit(WEAPONS[weapon]["nome"], shells)

func swap_weapon() -> void:
	if weapon == "fuzil" and shells > 0:
		weapon = "escopeta"
	else:
		weapon = "fuzil"
	weapon_changed.emit(WEAPONS[weapon]["nome"], shells)

func give_shells(n: int) -> void:
	shells += n
	weapon = "escopeta"
	weapon_changed.emit(WEAPONS[weapon]["nome"], shells)

func heal(n: int) -> void:
	hp = min(Game.MAX_HP, hp + n)
	hp_changed.emit(hp)

func take_damage(dmg: int, from_pos := Vector2.ZERO, _dir := Vector2.ZERO) -> void:
	if dead or invuln > 0.0:
		return
	hp -= dmg
	invuln = 1.0
	Sfx.play("dano", -6.0)
	get_tree().call_group("camera", "shake", 4.0)
	sprite.flash_white(sprite, 0.08)
	var k := -1.0 if from_pos.x > global_position.x else 1.0
	velocity = Vector2(k * 140.0, -180.0)
	hp_changed.emit(hp)
	if hp <= 0:
		_die()

func _fell_in_pit() -> void:
	if dead:
		return
	hp = 0
	hp_changed.emit(hp)
	_die()

func _die() -> void:
	dead = true
	velocity = Vector2(-facing * 60.0, -220.0)
	sprite.play_anim("pular")
	sprite.pause()
	sprite.frame = 1
	sprite.rotation = -0.4 * facing
	set_collision_mask_value(1, false)
	set_collision_mask_value(4, false)
	set_collision_mask_value(5, false)
	await get_tree().create_timer(1.2).timeout
	died.emit()

func respawn(at: Vector2) -> void:
	dead = false
	sprite.rotation = 0.0
	global_position = at
	velocity = Vector2.ZERO
	hp = Game.MAX_HP
	invuln = 2.0
	set_collision_mask_value(1, true)
	set_collision_mask_value(4, true)
	set_collision_mask_value(5, true)
	hp_changed.emit(hp)
