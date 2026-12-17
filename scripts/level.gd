extends Node2D
## Mundo 1, Fase 1: Floresta Perdida. A fase é montada por código a partir dos dados abaixo,
## o que facilita ajustar posições sem abrir o editor.

const GROUND_Y := 238.0
const LEVEL_END := 3400.0

const GROUND := [[0, 620], [680, 1300], [1364, 2100], [2160, 2900], [2956, 3420]]
const PLATFORMS := [[420, 192, 96], [900, 182, 96], [1150, 150, 96], [1560, 186, 120], [1800, 160, 96],
	[2350, 180, 96], [2600, 150, 120], [3100, 186, 96]]
const CRATES := [[520, 0], [1000, 0], [1029, 0], [1014, 1], [1700, 0], [2450, 0], [2479, 0], [3200, 0]]
const BARRELS := [780, 1460, 2250, 3040]
const ENEMIES := [["soldado", 450], ["soldado", 840], ["soldado", 1240], ["cachorro", 1520], ["blindado", 1660],
	["soldado", 1900], ["cachorro", 2320], ["soldado", 2520], ["soldado", 2640], ["blindado", 2780],
	["soldado", 3010], ["cachorro", 3150], ["blindado", 3260]]
const DRONES := [[1100, 150], [2060, 140], [2860, 150]]
const COINS := [[440, 175], [468, 175], [920, 165], [948, 165], [1170, 133], [1198, 133], [1580, 169], [1620, 169],
	[1820, 143], [2370, 163], [2620, 133], [2660, 133], [3120, 169]]
const PICKUPS := [["municao", 1188, 133], ["kit", 2640, 133]]
const PALMS := [80, 330, 760, 1080, 1420, 1760, 2050, 2400, 2700, 3080, 3330]

var player: Player
var hud: Hud
var camera: GameCamera
var finished := false
var checkpoint := Vector2(60, GROUND_Y)

func _ready() -> void:
	_build_background()
	_build_ground()
	_build_props()
	_build_player()
	_build_enemies()
	_build_foreground()
	hud.show_message("MUNDO 1  -  FLORESTA PERDIDA", "Chegue à bandeira!", 3.0)

func _process(delta: float) -> void:
	if not finished:
		Game.play_time += delta
	if not finished and player and player.global_position.x > LEVEL_END - 60.0 and player.is_on_floor():
		_finish()

func _build_background() -> void:
	var far := Parallax2D.new()
	far.scroll_scale = Vector2(0.3, 0.0)
	far.repeat_size = Vector2(960, 0)
	far.repeat_times = 2
	far.z_index = -20
	var bg := Sprite2D.new()
	bg.texture = preload("res://assets/bg/bg_jungle_loop.png")
	bg.centered = false
	bg.modulate = Color(0.78, 0.84, 0.95)
	far.add_child(bg)
	add_child(far)
	var mid := Parallax2D.new()
	mid.scroll_scale = Vector2(0.65, 0.0)
	mid.z_index = -15
	add_child(mid)
	var wf := AnimatedSprite2D.new()
	wf.sprite_frames = AnimLib.frames_for("cenario")
	wf.play("cachoeira_fundo")
	wf.centered = false
	wf.position = Vector2(1360, GROUND_Y - 150 + 8)
	mid.add_child(wf)
	for x in PALMS:
		var p := AnimatedSprite2D.new()
		p.sprite_frames = AnimLib.frames_for("cenario")
		p.play("palmeira")
		p.frame = randi() % 16
		p.speed_scale = randf_range(0.8, 1.1)
		var m := AnimLib.info("cenario", "palmeira")
		p.offset = Vector2(0, -float(m["frame_h"]) / 2.0 + 3)
		p.position = Vector2(x, GROUND_Y)
		p.z_index = -5
		add_child(p)
	var deco := [["bush", 200], ["stone", 600], ["plant_rock", 1290], ["bush", 1880], ["stone", 2220], ["bush", 2550], ["plant_rock", 2930], ["bush", 3280]]
	for d in deco:
		var s := Sprite2D.new()
		s.texture = load("res://assets/tiles/%s.png" % d[0])
		s.position = Vector2(d[1], GROUND_Y + 2 - s.texture.get_height() / 2.0)
		s.z_index = -4
		add_child(s)

func _build_ground() -> void:
	var grass: Texture2D = preload("res://assets/tiles/grass_s.png")
	var dirt: Texture2D = preload("res://assets/tiles/dirt_big.png")
	for seg in GROUND:
		var x0 := float(seg[0])
		var x1 := float(seg[1])
		var body := StaticBody2D.new()
		body.collision_layer = 1
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(x1 - x0, 60)
		cs.shape = r
		cs.position = Vector2((x0 + x1) / 2.0, GROUND_Y + 30)
		body.add_child(cs)
		add_child(body)
		var d := Sprite2D.new()
		d.texture = dirt
		d.centered = false
		d.region_enabled = true
		d.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		d.region_rect = Rect2(0, 0, x1 - x0, 60)
		d.position = Vector2(x0, GROUND_Y + 12)
		d.z_index = -2
		add_child(d)
		var g := Sprite2D.new()
		g.texture = grass
		g.centered = false
		g.region_enabled = true
		g.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		g.region_rect = Rect2(0, 0, x1 - x0, grass.get_height())
		g.position = Vector2(x0, GROUND_Y - 3)
		g.z_index = -1
		add_child(g)
	var bridge: Texture2D = preload("res://assets/tiles/bridge.png")
	for p in PLATFORMS:
		var body := StaticBody2D.new()
		body.collision_layer = 0
		body.set_collision_layer_value(4, true)
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(p[2], 8)
		cs.shape = r
		cs.one_way_collision = true
		cs.position = Vector2(p[0] + p[2] / 2.0, p[1] + 4)
		body.add_child(cs)
		add_child(body)
		var s := Sprite2D.new()
		s.texture = bridge
		s.centered = false
		s.region_enabled = true
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.region_rect = Rect2(0, 0, p[2], bridge.get_height())
		s.position = Vector2(p[0], p[1] - 3)
		s.z_index = -1
		add_child(s)
	# bandeira de chegada
	var flag := Sprite2D.new()
	flag.texture = preload("res://assets/tiles/sign.png")
	flag.position = Vector2(LEVEL_END - 40, GROUND_Y - 15)
	add_child(flag)

func _build_props() -> void:
	for c in CRATES:
		var p := Prop.new()
		p.kind = "caixote"
		p.position = Vector2(c[0], GROUND_Y - c[1] * 28)
		add_child(p)
	for x in BARRELS:
		var b := Prop.new()
		b.kind = "barril"
		b.position = Vector2(x, GROUND_Y)
		add_child(b)
	for c in COINS:
		add_child(Pickup.placed("moeda", Vector2(c[0], c[1])))
	for it in PICKUPS:
		add_child(Pickup.placed(it[0], Vector2(it[1], it[2])))

func _build_player() -> void:
	player = Player.new()
	player.position = checkpoint
	add_child(player)
	camera = GameCamera.new()
	camera.target = player
	camera.limit_left = 0
	camera.limit_right = int(LEVEL_END)
	add_child(camera)
	camera.global_position = Vector2(240, 135)
	camera.reset_smoothing()
	hud = Hud.new()
	add_child(hud)
	player.hp_changed.connect(hud.set_hp)
	player.weapon_changed.connect(hud.set_weapon)
	player.died.connect(_on_player_died)
	var pause := preload("res://scripts/pause.gd").new()
	pause.hud = hud
	add_child(pause)

func _build_enemies() -> void:
	for e in ENEMIES:
		var n := Enemy.new()
		n.kind = e[0]
		n.position = Vector2(e[1], GROUND_Y)
		add_child(n)
	for d in DRONES:
		var n := Enemy.new()
		n.kind = "drone"
		n.position = Vector2(d[0], d[1])
		add_child(n)

func _build_foreground() -> void:
	var mist := Parallax2D.new()
	mist.scroll_scale = Vector2(1.2, 0.0)
	mist.repeat_size = Vector2(192, 0)
	mist.repeat_times = 5
	mist.autoscroll = Vector2(-10, 0)
	mist.z_index = 5
	var s := Sprite2D.new()
	s.texture = preload("res://assets/bg/nevoa.png")
	s.centered = false
	s.position = Vector2(0, GROUND_Y - 70)
	s.modulate = Color(1, 1, 1, 0.6)
	mist.add_child(s)
	add_child(mist)

func _on_player_died() -> void:
	Game.lives -= 1
	if Game.lives < 0:
		hud.show_message("FIM DE JOGO", "Max caiu em combate. A floresta ainda precisa de você.")
		if Game.hero == "val":
			hud.show_message("FIM DE JOGO", "Val caiu em combate. A floresta ainda precisa de você.")
		await get_tree().create_timer(3.5).timeout
		get_tree().change_scene_to_file("res://scenes/title.tscn")
		return
	var at := _safe_respawn_point(player.spawn_point)
	player.respawn(at)

func _safe_respawn_point(p: Vector2) -> Vector2:
	var x := p.x - 30.0
	for seg in GROUND:
		if x >= seg[0] and x <= seg[1]:
			return Vector2(clamp(x, seg[0] + 20, seg[1] - 20), GROUND_Y - 1)
	# caiu entre segmentos: volta para o começo do segmento anterior
	var best := Vector2(60, GROUND_Y - 1)
	for seg in GROUND:
		if seg[1] < p.x:
			best = Vector2(seg[1] - 40, GROUND_Y - 1)
	return best

func _finish() -> void:
	finished = true
	var bonus: int = max(0, 3000 - int(Game.play_time) * 10) + max(Game.lives, 0) * 500
	Game.add_score(bonus)
	Sfx.play("item", 0.0)
	hud.show_message("FLORESTA LIBERTADA!", "Bônus %d  -  Pontos %d  -  Inimigos %d" % [bonus, Game.score, Game.kills])
	player.set_physics_process(false)
	player.sprite.play_anim("idle")
	await get_tree().create_timer(5.0).timeout
	get_tree().change_scene_to_file("res://scenes/title.tscn")
