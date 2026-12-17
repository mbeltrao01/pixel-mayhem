class_name Player
extends CharacterBody2D
## Herói (Max ou Val). Os números vêm do jogo original em HTML (960x540, mesma
## resolução daqui): velocidade, aceleração, pulo, deslizar e armas iguais.

signal hp_changed(hp: int)
signal weapon_changed(name: String, ammo: int)
signal died

const SPEED := 210.0        # mais lento que o original (265), a pedido do Mario
const ACCEL := 1500.0
const FRICTION := 2000.0
const SLIDE_FRICTION := 1100.0
const SLIDE_SPEED := 330.0
const SLIDE_TIME := 0.3
const SLIDE_COOLDOWN := 0.45
const JUMP_V := 565.0       # pulo de ~106 px com o botão segurado
const JUMP_CUT := 0.55      # soltar o pulo cedo corta a subida (pulo curto)
const GRAVITY := 1500.0
const MAX_FALL := 780.0
const COYOTE := 0.11
const JUMP_BUFFER := 0.12

const WEAPONS := {
	"fuzil": {"nome": "FUZIL", "cadencia": 0.135, "dano": 1, "vel": 760.0, "projeteis": 1, "abertura": 0.02, "coice": 0.0, "som": "tiro"},
	"escopeta": {"nome": "ESCOPETA", "cadencia": 0.43, "dano": 1, "vel": 640.0, "projeteis": 5, "abertura": 0.24, "coice": 36.0, "som": "escopeta"},
}

var facing := 1
var hp := Game.MAX_HP
var invuln := 0.0
var coyote := 0.0
var jump_buf := 0.0
var jump_held := false
var fire_t := 0.0
var shoot_pose_t := 0.0
var recoil := 0.0
var land_t := 0.0
var slide_t := 0.0
var crouching := false
var dead := false
var weapon := "fuzil"
var shells := 0
var has_shotgun := false
var drop_t := 0.0
var aim := Vector2.RIGHT
var was_on_floor := true
var mouse_fire := false
var slide_cd := 0.0
var down_held := false
var level_end_x := 99999.0
var left_wall_x := 0.0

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
	floor_snap_length = 3.0
	floor_max_angle = 0.9
	shape = CollisionShape2D.new()
	rect = RectangleShape2D.new()
	rect.size = Vector2(20, 42)
	shape.shape = rect
	shape.position = Vector2(2, -rect.size.y / 2.0)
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
	muzzle_fx.z_index = 2
	muzzle_fx.animation_finished.connect(func(): muzzle_fx.visible = false)
	add_child(muzzle_fx)

func _input(event: InputEvent) -> void:
	# _input (e não _unhandled_input): nenhum elemento de tela engole o clique
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		mouse_fire = event.pressed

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
	slide_t -= delta
	slide_cd -= delta
	recoil = move_toward(recoil, 0.0, 40.0 * delta)
	set_collision_mask_value(4, drop_t <= 0.0)

	var left := Input.is_action_pressed("esquerda")
	var right := Input.is_action_pressed("direita")
	var up := Input.is_action_pressed("cima")
	var down := Input.is_action_pressed("baixo")
	var on_floor := is_on_floor()

	coyote = COYOTE if on_floor else coyote - delta
	var jump := Input.is_action_pressed("pular")
	if jump and not jump_held:
		jump_buf = JUMP_BUFFER
	else:
		jump_buf -= delta
	jump_held = jump

	# baixo + pulo numa plataforma flutuante: desce através dela
	if down and jump_buf > 0.0 and on_floor and _on_platform():
		drop_t = 0.28
		jump_buf = 0.0
		coyote = 0.0
		position.y += 4
		velocity.y = 60.0
		set_collision_mask_value(4, false)

	var down_pressed := down and not down_held
	down_held = down
	crouching = down and on_floor and slide_t <= 0.0 and (absf(velocity.x) < 120.0 or not down_pressed)
	var max_spd := 0.0 if crouching else SPEED
	if left and not crouching and slide_t <= 0.0:
		velocity.x = max(velocity.x - ACCEL * delta, -max_spd)
		facing = -1
	elif right and not crouching and slide_t <= 0.0:
		velocity.x = min(velocity.x + ACCEL * delta, max_spd)
		facing = 1
	elif on_floor:
		var f := SLIDE_FRICTION if slide_t > 0.0 else FRICTION
		velocity.x = move_toward(velocity.x, 0.0, f * delta)
	# deslizar: apertar baixo enquanto corre. Uma vez por toque, com recarga,
	# e termina agachado se o botão continuar apertado (antes encadeava sem fim)
	if down_pressed and on_floor and absf(velocity.x) > 120.0 and slide_t <= 0.0 and slide_cd <= 0.0:
		slide_t = SLIDE_TIME
		slide_cd = SLIDE_TIME + SLIDE_COOLDOWN
		velocity.x = facing * SLIDE_SPEED
		Fx.spawn(get_parent(), "impacto", global_position + Vector2(-facing * 6, -2), 5, 7, 18.0).modulate = Color(1, 1, 0.9, 0.8)

	if jump_buf > 0.0 and coyote > 0.0:
		velocity.y = -JUMP_V
		jump_buf = 0.0
		coyote = 0.0
		slide_t = 0.0
		Sfx.play("pulo", -10.0)
	if not jump and velocity.y < -JUMP_V * JUMP_CUT:
		velocity.y = -JUMP_V * JUMP_CUT
	velocity.y = min(velocity.y + GRAVITY * delta, MAX_FALL)

	rect.size.y = 28.0 if (crouching or slide_t > 0.0) else 42.0
	shape.position.y = -rect.size.y / 2.0
	var vx_before := velocity.x
	move_and_slide()
	_push_crates(vx_before)
	global_position.x = clamp(global_position.x, left_wall_x + 8.0, level_end_x - 8.0)
	if is_on_floor() and not was_on_floor:
		land_t = 0.1
		Fx.spawn(get_parent(), "impacto", global_position + Vector2(0, -2), 5, 7, 20.0).modulate = Color(1, 0.95, 0.8, 0.8)
	was_on_floor = is_on_floor()

	# mira: cima (reto ou diagonal se andando), baixo só no ar
	var dx := float(facing)
	var dy := 0.0
	if up:
		dy = -1.0
		dx = float(facing) if (left or right) else 0.0
	elif down and not is_on_floor():
		dy = 1.0
		dx = float(facing) if (left or right) else 0.0
	aim = Vector2(dx, dy).normalized()

	if Input.is_action_just_pressed("trocar_arma"):
		swap_weapon()
	if (Input.is_action_pressed("atirar") or mouse_fire or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) and fire_t <= 0.0:
		_shoot()

	sprite.face(facing)
	sprite.position.x = -recoil * facing
	_animate()

	if global_position.y > 640.0:
		_fell_in_pit()

func _push_crates(vx: float) -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var col := c.get_collider()
		if col is Crate and absf(c.get_normal().x) > 0.5:
			var dir := -signf(c.get_normal().x)
			(col as Crate).push(dir, maxf(170.0, absf(vx) + 90.0))

func _on_platform() -> bool:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i).get_collider()
		if col is CollisionObject2D and (col as CollisionObject2D).get_collision_layer_value(4):
			return true
	return false

func _animate() -> void:
	sprite.speed_scale = 1.0
	if slide_t > 0.0:
		_crouch_frame()
		sprite.rotation = 0.12 * facing
		return
	sprite.rotation = 0.0
	# no ar: pose de passada com a arma apontada para frente (os quadros de pulo
	# das folhas soltam a arma, o que ficava estranho no meio do tiroteio)
	if not is_on_floor():
		var rise := 4 if Game.hero == "max" else 3
		var fall := 1 if Game.hero == "max" else 0
		_set_frame("correr", rise if velocity.y < 0.0 else fall)
		return
	if land_t > 0.0 and Game.hero == "max":
		_set_frame("pular", 3)
		return
	if crouching:
		_crouch_frame()
		return
	if absf(velocity.x) > 20.0:
		sprite.play_anim("correr")
		# ritmo da corrida acompanha a velocidade (como no original)
		sprite.speed_scale = clamp(absf(velocity.x) / SPEED, 0.45, 1.0)
		return
	if shoot_pose_t > 0.0:
		_set_frame("atirar", 0)
		return
	sprite.play_anim("idle")

func _crouch_frame() -> void:
	if Game.hero == "val":
		_set_frame("agachar", 0)
	else:
		_set_frame("atirar", 2)

func _set_frame(anim: String, f: int) -> void:
	sprite.play_anim(anim)
	sprite.pause()
	sprite.frame = min(f, sprite.sprite_frames.get_frame_count(anim) - 1)

func _muzzle_local() -> Vector2:
	if aim.y < -0.9:
		return Vector2(2, -46)
	if aim.y > 0.9:
		return Vector2(2, 0)
	var base := Vector2(24, -30)
	if crouching or slide_t > 0.0:
		base = Vector2(22, -21)
	elif not is_on_floor():
		base = Vector2(18, -30)
	elif absf(velocity.x) > 20.0:
		base = Vector2(22, -27)
	if aim.y != 0.0:
		base += Vector2(-6, aim.y * 12.0)
	return base

func _shoot() -> void:
	if weapon == "escopeta" and shells <= 0:
		weapon = "fuzil"
		weapon_changed.emit(WEAPONS[weapon]["nome"], shells)
	var w: Dictionary = WEAPONS[weapon]
	fire_t = w["cadencia"]
	shoot_pose_t = 0.3
	var m := _muzzle_local()
	var origin := global_position + Vector2(m.x * facing, m.y)
	var base_ang := aim.angle()
	for i in int(w["projeteis"]):
		var b := Bullet.new()
		var ang: float = base_ang + randf_range(-1.0, 1.0) * float(w["abertura"])
		b.velocity = Vector2.RIGHT.rotated(ang) * float(w["vel"])
		b.damage = w["dano"]
		b.life = 0.9
		b.position = origin
		get_parent().add_child(b)
	Sfx.play(w["som"], -8.0)
	recoil = 1.5
	# clarão na boca da arma, quando o quadro não traz o seu
	var drawn_flash := is_on_floor() and absf(velocity.x) <= 20.0 and not crouching and slide_t <= 0.0 and aim.y == 0.0
	if not drawn_flash:
		muzzle_fx.position = Vector2((m.x + 5) * facing, m.y)
		muzzle_fx.rotation = aim.angle() if facing > 0 or aim.x != 0.0 else aim.angle()
		muzzle_fx.flip_h = false
		muzzle_fx.visible = true
		muzzle_fx.play("default")
		muzzle_fx.frame = 0
	var casing := Fx.spawn(get_parent(), "fuzil", global_position + Vector2((m.x - 12) * facing, m.y - 2), 7, 7, 8.0)
	var tw := casing.create_tween()
	tw.tween_property(casing, "position", casing.position + Vector2(-10 * facing, -8), 0.12)
	tw.tween_property(casing, "position", casing.position + Vector2(-16 * facing, 14), 0.2)
	if weapon == "escopeta":
		shells -= 1
		velocity.x -= facing * float(w["coice"])
		get_tree().call_group("camera", "shake", 2.5)
		weapon_changed.emit(WEAPONS[weapon]["nome"], shells)

func swap_weapon() -> void:
	if weapon == "fuzil" and has_shotgun and shells > 0:
		weapon = "escopeta"
	else:
		weapon = "fuzil"
	weapon_changed.emit(WEAPONS[weapon]["nome"], shells)

func give_shotgun(n: int) -> void:
	has_shotgun = true
	shells += n
	weapon = "escopeta"
	weapon_changed.emit(WEAPONS[weapon]["nome"], shells)

func give_shells(n: int) -> void:
	shells += n
	has_shotgun = true
	weapon_changed.emit(WEAPONS[weapon]["nome"], shells)

func heal(n: int) -> void:
	hp = min(Game.MAX_HP, hp + n)
	hp_changed.emit(hp)

func take_damage(dmg: int, from_pos := Vector2.ZERO, _dir := Vector2.ZERO) -> void:
	if dead or invuln > 0.0:
		return
	hp -= dmg
	invuln = 0.9
	Sfx.play("dano", -6.0)
	get_tree().call_group("camera", "shake", 4.0)
	sprite.flash_white(sprite, 0.08)
	var away := 1.0 if global_position.x > from_pos.x else -1.0
	velocity = Vector2(away * 160.0, -220.0)
	hp_changed.emit(hp)
	if hp <= 0:
		_die()

func _fell_in_pit() -> void:
	if dead:
		return
	dead = true
	died.emit()

func _die() -> void:
	dead = true
	velocity = Vector2(-facing * 100.0, -360.0)
	sprite.play_anim("pular")
	sprite.pause()
	sprite.frame = 1
	sprite.rotation = -0.5 * facing
	set_collision_mask_value(1, false)
	set_collision_mask_value(4, false)
	set_collision_mask_value(5, false)
	Fx.spawn(get_parent(), "explosao", global_position + Vector2(0, -20), 0, 4, 20.0)
	await get_tree().create_timer(0.9).timeout
	died.emit()

func respawn(at: Vector2, min_hp := Game.MAX_HP) -> void:
	dead = false
	sprite.rotation = 0.0
	global_position = at
	velocity = Vector2.ZERO
	hp = max(hp, min_hp) if hp > 0 else Game.MAX_HP
	invuln = 1.5
	set_collision_mask_value(1, true)
	set_collision_mask_value(4, true)
	set_collision_mask_value(5, true)
	hp_changed.emit(hp)
