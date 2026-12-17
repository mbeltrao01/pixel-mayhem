extends Node2D
## Mundo 1: Floresta Perdida. Porte do gerador do jogo original em HTML (mesmas
## medidas, 960x540): a fase é montada por MÓDULOS sorteados a cada tentativa,
## com respiro entre eles. Regras que o sorteio nunca quebra:
##  - 4 buracos mudam de lugar e largura (118-150 px), sempre com ponte ou
##    plataforma móvel por cima;
##  - entre um módulo de plataformas e o próximo ficam 150 px+ de chão livre;
##  - dentro de um módulo, vão de 104-152 px e degrau de no máximo 82 px;
##  - checkpoints em chão firme, longe de buraco e espinho;
##  - arena do chefão plana e sem plataformas.

const GROUND_Y := 500.0
const WORLD_W := 5240.0
const ARENA_LOCK_X := 4360.0
const BOSS_TRIGGER_X := 4420.0
const MODULES := [
	[418, 338, 418],        # vale: baixo-alto-baixo
	[424, 344, 424],        # sobe e desce simétrico
	[418, 340, 264, 340],   # escada até o topo e volta
	[410, 332, 410],        # pico central
	[424, 348, 272, 352],   # zigue-zague com topo
	[420, 344],             # dupla espaçada
]

var pits: Array = []        # [{x, w}]
var grounds: Array = []     # [[x0, x1]]
var floats: Array = []      # [{x, y, w, kind}]
var flags: Array = []       # Hazards.Flag
var arena_start := 4280.0

var player: Player
var hud: Hud
var camera: GameCamera
var boss: Boss
var finished := false
var boss_started := false
var checkpoint := Vector2(60, GROUND_Y)
var end_screen: Node
var sky_flash: ColorRect
var bolt: Line2D
var storm_t := 3.0

func _ready() -> void:
	randomize()
	_make_layout()
	_build_background()
	_build_ground()
	_build_hazards()
	_build_items()
	_build_player()
	_build_enemies()
	_build_boss()
	_build_foreground()
	hud.show_message("MUNDO 1  -  FLORESTA PERDIDA", "Atravesse a floresta e derrube a Sentinela MK-I", 3.0)

# ---------------------------------------------------------------- layout

func _make_layout() -> void:
	pits = [
		{"x": randi_range(980, 1070), "w": randi_range(110, 130)},
		{"x": randi_range(2030, 2120), "w": randi_range(112, 132)},
		{"x": randi_range(3080, 3170), "w": randi_range(106, 126)},
		{"x": randi_range(4070, 4140), "w": randi_range(110, 126)},
	]
	var cursor := -40.0
	for p in pits:
		grounds.append([cursor, float(p["x"])])
		cursor = p["x"] + p["w"]
	grounds.append([cursor, WORLD_W + 40.0])
	arena_start = cursor
	var p0: Dictionary = pits[0]
	var p1: Dictionary = pits[1]
	var p2: Dictionary = pits[2]
	var p3: Dictionary = pits[3]
	_trecho(170, p0["x"] - 30, "grass")                          # entrada
	_trecho(p0["x"] + p0["w"] + 50, p1["x"] - 30, "grass")       # dossel
	_trecho(p1["x"] + p1["w"] + 50, p2["x"] - 40, "grass")       # pós-cachoeira
	_trecho(p2["x"] + p2["w"] + 50, p3["x"] - 540, "stone")      # ruínas
	# torre em zigue-zague antes do último buraco
	var tx: float = p3["x"] - randf_range(372, 396)
	var toff := randf_range(118, 140)
	_add_float(tx, randf_range(410, 420), randf_range(102, 114), "wood")
	_add_float(tx + toff, randf_range(330, 340), randf_range(102, 114), "wood")
	_add_float(tx, randf_range(252, 262), randf_range(114, 126), "wood")
	floats.sort_custom(func(a, b): return a["x"] < b["x"])

func _add_float(x: float, y: float, w: float, kind: String) -> void:
	floats.append({"x": roundf(x), "y": roundf(y), "w": roundf(w), "kind": kind})

func _place_module(x0: float, kind: String, x_limit: float) -> float:
	var seq: Array = MODULES.pick_random()
	var x := x0
	for y in seq:
		var w := randf_range(108, 132)
		if x + w > x_limit:
			break
		_add_float(x, y + randf_range(-6, 6), w, kind)
		x += w + randf_range(104, 152)
	return x

func _trecho(x0: float, x1: float, kind: String) -> void:
	var end := _place_module(x0 + randf_range(0, 36), kind, x1)
	if end + 150 + 430 < x1:
		_place_module(end + randf_range(150, 210), kind, x1)

func _near_flag(x: float) -> bool:
	for fx in [1580.0, 2880.0, minf(arena_start + 42.0, 4345.0)]:
		if absf(x - fx) < 95.0:
			return true
	return false

func _in_pit(x: float) -> bool:
	for p in pits:
		if x > p["x"] - 46 and x < p["x"] + p["w"] + 20:
			return true
	return false

func _safe_x(x0: float, x1: float) -> float:
	var x := randf_range(x0, x1)
	var tries := 0
	while (_near_flag(x) or _in_pit(x)) and tries < 8:
		x = randf_range(x0, x1)
		tries += 1
	return roundf(x)

# ---------------------------------------------------------------- cenário

func _build_background() -> void:
	# céu de tempestade: escuro, sempre mais apagado que o jogo
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -10
	add_child(sky_layer)
	var sky := TextureRect.new()
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.03, 0.09))
	g.set_color(1, Color(0.13, 0.1, 0.2))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 64
	sky.texture = gt
	sky.size = Vector2(960, 540)
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky_layer.add_child(sky)
	sky_flash = ColorRect.new()
	sky_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_flash.color = Color(0.75, 0.8, 1.0, 0.0)
	sky_flash.size = Vector2(960, 540)
	bolt = Line2D.new()
	bolt.width = 3.0
	bolt.default_color = Color(0.9, 0.95, 1.0)
	bolt.visible = false
	sky_layer.add_child(bolt)
	# nuvens pesadas que correm devagar
	var clouds := Parallax2D.new()
	clouds.scroll_scale = Vector2(0.08, 0.0)
	clouds.repeat_size = Vector2(1200, 0)
	clouds.repeat_times = 3
	clouds.autoscroll = Vector2(-14, 0)
	clouds.z_index = -30
	add_child(clouds)
	for i in 9:
		var c := Polygon2D.new()
		var cx := i * 140.0 + randf_range(-30, 30)
		var cy := randf_range(30, 150)
		var pts := PackedVector2Array()
		for k in 14:
			var a := TAU * k / 14.0
			pts.append(Vector2(cx + cos(a) * randf_range(70, 110), cy + sin(a) * randf_range(18, 34)))
		c.polygon = pts
		c.color = Color(0.1, 0.09, 0.17, 0.9) if i % 2 == 0 else Color(0.15, 0.12, 0.22, 0.85)
		clouds.add_child(c)
	# montanhas distantes
	var far := Parallax2D.new()
	far.scroll_scale = Vector2(0.15, 0.0)
	far.repeat_size = Vector2(1600, 0)
	far.repeat_times = 2
	far.z_index = -28
	add_child(far)
	var m := Polygon2D.new()
	m.polygon = PackedVector2Array([Vector2(0, 540), Vector2(0, 300), Vector2(160, 200), Vector2(330, 290), Vector2(520, 170),
		Vector2(700, 280), Vector2(900, 190), Vector2(1100, 300), Vector2(1300, 210), Vector2(1600, 300), Vector2(1600, 540)])
	m.color = Color(0.09, 0.1, 0.18)
	far.add_child(m)
	# a selva desenhada, bem escurecida pela tempestade
	var jungle := Parallax2D.new()
	jungle.scroll_scale = Vector2(0.35, 0.0)
	jungle.repeat_size = Vector2(1920, 0)
	jungle.repeat_times = 2
	jungle.z_index = -25
	add_child(jungle)
	var bg := Sprite2D.new()
	bg.texture = preload("res://assets/bg/bg_jungle_loop.png")
	bg.centered = false
	bg.scale = Vector2(2, 2)
	bg.position = Vector2(0, 40)
	bg.modulate = Color(0.19, 0.21, 0.34)
	jungle.add_child(bg)
	# chuva na tela inteira, atrás do jogo
	var rain_layer := CanvasLayer.new()
	rain_layer.layer = -5
	add_child(rain_layer)
	var rain := CPUParticles2D.new()
	rain.amount = 260
	rain.lifetime = 0.8
	rain.preprocess = 1.0
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(620, 10)
	rain.position = Vector2(560, -20)
	rain.direction = Vector2(-0.25, 1)
	rain.spread = 3.0
	rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = 700.0
	rain.initial_velocity_max = 900.0
	rain.scale_amount_min = 1.0
	rain.scale_amount_max = 2.0
	rain.color = Color(0.6, 0.7, 0.95, 0.35)
	var rain_tex := GradientTexture2D.new()
	rain_tex.width = 1
	rain_tex.height = 10
	rain.texture = rain_tex
	rain_layer.add_child(rain)
	rain_layer.add_child(sky_flash)
	# cachoeira atrás do 2º buraco
	var p1: Dictionary = pits[1]
	var wf := AnimatedSprite2D.new()
	wf.sprite_frames = AnimLib.frames_for("cenario")
	wf.play("cachoeira_fundo")
	wf.centered = false
	wf.scale = Vector2(2, 2)
	wf.position = Vector2(p1["x"] + p1["w"] / 2.0 - 77, GROUND_Y - 260)
	wf.z_index = -12
	wf.modulate = Color(0.55, 0.6, 0.78)
	add_child(wf)
	# esticada até o alto da tela: a água cai do penhasco, não do nada
	wf.scale = Vector2(2, 3.4)
	wf.position.y = GROUND_Y + 30 - 150 * 3.4
	# palmeiras balançando, em chão firme
	var x := 40.0
	while x < WORLD_W:
		if not _in_pit(x) and not _in_pit(x + 40):
			var p := AnimatedSprite2D.new()
			p.sprite_frames = AnimLib.frames_for("cenario")
			p.play("palmeira")
			p.frame = randi() % 16
			p.speed_scale = randf_range(0.8, 1.15)
			var mi := AnimLib.info("cenario", "palmeira")
			var s := randf_range(1.7, 2.1)
			p.scale = Vector2(s * (1 if randf() < 0.5 else -1), s)
			p.offset = Vector2(0, -float(mi["frame_h"]) / 2.0 + 3)
			p.position = Vector2(x, GROUND_Y + 4)
			p.z_index = -8
			p.modulate = Color(0.5, 0.54, 0.7)
			add_child(p)
		x += randf_range(220, 380)
	# arbustos e pedras no chão
	var deco := ["bush", "stone", "plant_rock", "bush"]
	x = 120.0
	while x < WORLD_W - 100:
		if not _in_pit(x):
			var s2 := Sprite2D.new()
			s2.texture = load("res://assets/tiles/%s.png" % deco.pick_random())
			s2.position = Vector2(x, GROUND_Y + 3 - s2.texture.get_height() / 2.0)
			s2.z_index = -4
			s2.flip_h = randf() < 0.5
			add_child(s2)
		x += randf_range(160, 300)

func _build_ground() -> void:
	var grass: Texture2D = preload("res://assets/tiles/grass_s.png")
	var dirt: Texture2D = preload("res://assets/tiles/dirt_big.png")
	var bridge: Texture2D = preload("res://assets/tiles/bridge.png")
	for seg in grounds:
		var x0: float = seg[0]
		var x1: float = seg[1]
		var body := StaticBody2D.new()
		body.collision_layer = 1
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(x1 - x0, 80)
		cs.shape = r
		cs.position = Vector2((x0 + x1) / 2.0, GROUND_Y + 40)
		body.add_child(cs)
		add_child(body)
		_tiled(dirt, Rect2(x0, GROUND_Y + 12, x1 - x0, 60), -2)
		_tiled(grass, Rect2(x0, GROUND_Y - 4, x1 - x0, grass.get_height()), -1)
		# borda escura nas laterais do buraco (lê como abismo, sem placa)
		for edge in [x0, x1]:
			var ink := ColorRect.new()
			ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ink.color = Hazards.INK
			ink.position = Vector2(edge - 2, GROUND_Y - 2)
			ink.size = Vector2(4, 60)
			ink.z_index = -1
			add_child(ink)
	# fundo dos buracos: escuridão com água lá embaixo
	for p in pits:
		var hole := ColorRect.new()
		hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hole.color = Color(0.02, 0.02, 0.06)
		hole.position = Vector2(p["x"], GROUND_Y + 8)
		hole.size = Vector2(p["w"], 40)
		hole.z_index = -3
		add_child(hole)
	# pontes sobre o 1º, 3º e 4º buracos (o 2º tem a plataforma móvel)
	for i in [0, 2, 3]:
		var p: Dictionary = pits[i]
		_one_way(p["x"] - 6, 466, p["w"] + 12, "wood")
	for f in floats:
		_one_way(f["x"], f["y"], f["w"], f["kind"])
	# plataforma móvel sobre a cachoeira
	var p1: Dictionary = pits[1]
	var mover := Mover.new()
	mover.position = Vector2(roundf(p1["x"] + (p1["w"] - 96) / 2.0), 430)
	mover.y_min = 322
	mover.y_max = 438
	mover.speed = randf_range(46, 62)
	mover.tex = bridge
	add_child(mover)

func _tiled(tex: Texture2D, rect: Rect2, z: int, tint := Color.WHITE) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_rect = Rect2(0, 0, rect.size.x, rect.size.y)
	s.position = rect.position
	s.z_index = z
	s.modulate = tint
	add_child(s)
	return s

func _one_way(x: float, y: float, w: float, kind: String) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 0
	body.set_collision_layer_value(4, true)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(w, 10)
	cs.shape = r
	cs.one_way_collision = true
	cs.position = Vector2(x + w / 2.0, y + 5)
	body.add_child(cs)
	add_child(body)
	match kind:
		"wood":
			var bridge: Texture2D = preload("res://assets/tiles/bridge.png")
			_tiled(bridge, Rect2(x, y - 3, w, bridge.get_height()), -1)
		_:
			var grass: Texture2D = preload("res://assets/tiles/grass_s.png")
			var tint := Color.WHITE if kind == "grass" else Color(0.72, 0.78, 0.95)
			var ink := ColorRect.new()
			ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ink.color = Hazards.INK
			ink.position = Vector2(x - 1, y - 4)
			ink.size = Vector2(w + 2, 21)
			ink.z_index = -2
			add_child(ink)
			var under: Texture2D = preload("res://assets/tiles/dirt_big.png") if kind == "grass" else preload("res://assets/tiles/stone.png")
			_tiled(under, Rect2(x, y + 6, w, 10), -1, Color(0.85, 0.8, 0.9) if kind == "grass" else Color(0.7, 0.72, 0.85))
			_tiled(grass, Rect2(x, y - 4, w, 12), -1, tint)

func _build_hazards() -> void:
	# espinhos embaixo de uma plataforma baixa: o caminho certo é por cima dela
	var spots := floats.filter(func(f): return f["kind"] != "wood" and f["y"] > 400 and not _near_flag(f["x"] + f["w"] / 2.0) and not _in_pit(f["x"] - 20) and not _in_pit(f["x"] + f["w"] + 20))
	spots.shuffle()
	for f in spots.slice(0, 2):
		Hazards.spikes(self, roundf(f["x"] + f["w"] / 2.0 - 28), GROUND_Y)
	for fx in [1580.0, 2880.0, minf(arena_start + 42.0, 4345.0)]:
		var fl := Hazards.Flag.new()
		fl.position = Vector2(fx, GROUND_Y)
		fl.z_index = -3
		add_child(fl)
		flags.append(fl)

# ---------------------------------------------------------------- itens

func _build_items() -> void:
	# moedas em fileira sobre as plataformas: mostram o caminho de cima
	for f in floats:
		if randf() < 0.82:
			_coin_row(f["x"] + f["w"] / 2.0 - 30, f["y"] - 24, 3)
	# arco de moedas sobre cada buraco, no desenho do pulo
	for p in pits:
		var x0: float = p["x"] - 30
		var x1: float = p["x"] + p["w"] + 30
		for i in 5:
			var u := i / 4.0
			add_child(Pickup.placed("moeda", Vector2(lerpf(x0, x1, u), GROUND_Y - 40 - 70.0 * 4.0 * u * (1.0 - u))))
	# escopeta numa plataforma alta do dossel, como prêmio de quem sobe
	var high := floats.filter(func(f): return f["x"] > 1200 and f["x"] < 2080 and f["y"] < 375)
	var sg: Dictionary = high.pick_random() if high.size() > 0 else floats[mini(4, floats.size() - 1)]
	_item("escopeta", sg["x"] + sg["w"] / 2.0, sg["y"] - 14)
	# um kit no alto de um módulo (recompensa) e outro antes da arena
	var hp_plats := floats.filter(func(f): return f["y"] < 300 and f["kind"] != "wood")
	if hp_plats.size() > 0:
		var h: Dictionary = hp_plats.pick_random()
		_item("kit", h["x"] + h["w"] / 2.0, h["y"] - 14)
	# vida extra no topo da torre
	var tower := floats.filter(func(f): return f["kind"] == "wood" and f["x"] > 3400)
	tower.sort_custom(func(a, b): return a["y"] < b["y"])
	if tower.size() > 0:
		_item("vida", tower[0]["x"] + tower[0]["w"] / 2.0, tower[0]["y"] - 14)

func _coin_row(x: float, y: float, n: int) -> void:
	for i in n:
		add_child(Pickup.placed("moeda", Vector2(x + i * 30, y)))

func _item(kind: String, x: float, y: float) -> void:
	add_child(Pickup.placed(kind, Vector2(x, y)))

# ---------------------------------------------------------------- jogador

func _build_player() -> void:
	player = Player.new()
	player.position = checkpoint
	player.level_end_x = WORLD_W
	add_child(player)
	camera = GameCamera.new()
	camera.target = player
	camera.limit_left = 0
	camera.limit_right = int(WORLD_W)
	add_child(camera)
	camera.global_position = Vector2(480, 270)
	camera.reset_smoothing()
	hud = Hud.new()
	add_child(hud)
	player.hp_changed.connect(hud.set_hp)
	player.weapon_changed.connect(hud.set_weapon)
	player.died.connect(_on_player_died)
	var pause := preload("res://scripts/pause.gd").new()
	pause.hud = hud
	add_child(pause)

# ---------------------------------------------------------------- inimigos

func _build_enemies() -> void:
	# postos inimigos: saco de areia na frente, soldado atrás, barril ao lado e
	# caixotes de suprimento (que guardam munição e kit). Atirar no barril
	# explode o posto inteiro.
	_outpost(_safe_span(620, 820, 200), "municao")
	_outpost(_safe_span(1640, 1820, 200), "kit")
	_outpost(_safe_span(2320, 2520, 200), "municao")
	_outpost(_safe_span(3420, 3600, 200), "kit")
	# patrulhas soltas em campo aberto
	_soldier(_safe_x(1240, 1420), randi_range(80, 110))
	_soldier(_safe_x(3000, 3160), randi_range(70, 100))
	_spawn("cachorro", Vector2(_safe_x(1300, 1500), GROUND_Y))
	_spawn("blindado", Vector2(_safe_x(3700, 3900), GROUND_Y))
	# drones pairando sobre os trechos abertos
	if randf() < 0.5:
		_drone(randf_range(780, 980), randf_range(345, 395))
	_drone(randf_range(1420, 1680), randf_range(335, 390))
	_drone(randf_range(2760, 2920), randf_range(340, 390))
	_drone(randf_range(3600, 3760), randf_range(345, 395))
	# torretas: no alto de uma plataforma (com base de metal) ou num bunker de sacos
	var plat_t := floats.filter(func(f): return f["x"] > 2300 and f["x"] < 3120 and f["y"] < 375)
	if plat_t.size() > 0:
		var pt: Dictionary = plat_t.pick_random()
		_plat_turret(pt)
	else:
		_bunker_turret(_safe_span(2560, 2700, 60))
	var tower := floats.filter(func(f): return f["kind"] == "wood" and f["x"] > 3400)
	tower.sort_custom(func(a, b): return a["y"] < b["y"])
	if tower.size() > 1:
		_plat_turret(tower[1])
	_bunker_turret(_safe_span(1920, 2010, 60))
	_bunker_turret(_safe_span(3720, 3840, 60))
	# caixote de suprimento antes da arena: último kit
	var last := _crate(Vector2(float(pits[3]["x"]) - 60.0, GROUND_Y))
	last.drop = "kit"

## Posto inimigo começando em x (voltado para quem chega pela esquerda).
func _outpost(x: float, supply: String) -> void:
	Hazards.sandbags(self, x, GROUND_Y, 3, 2)
	_soldier(x + 80, 30)
	var b := Prop.new()
	b.kind = "barril"
	b.position = Vector2(x + 120, GROUND_Y)
	add_child(b)
	var c1 := _crate(Vector2(x + 150, GROUND_Y))
	c1.drop = supply
	_crate(Vector2(x + 180, GROUND_Y))
	_crate(Vector2(x + 165, GROUND_Y - 29))

func _plat_turret(f: Dictionary) -> void:
	var x: float = f["x"] + f["w"] / 2.0
	Hazards.turret_base(self, x, f["y"])
	_spawn("torreta", Vector2(x, f["y"] - 6))

func _bunker_turret(x: float) -> void:
	Hazards.sandbags(self, x - 27, GROUND_Y, 3, 2)
	_spawn("torreta", Vector2(x, GROUND_Y - 19))

## Como _safe_x, mas garante que o trecho [x, x+span] inteiro fica em chão firme.
func _safe_span(x0: float, x1: float, span: float) -> float:
	for i in 12:
		var x := roundf(randf_range(x0, x1))
		var ok := true
		var k := 0.0
		while k <= span:
			if _in_pit(x + k) or _near_flag(x + k):
				ok = false
				break
			k += 20.0
		if ok:
			return x
	return _safe_x(x0, x1)

func _soldier(x: float, range_px: int) -> void:
	var e := _spawn("soldado", Vector2(x, GROUND_Y))
	e.patrol_range = range_px

func _drone(x: float, y: float) -> void:
	_spawn("drone", Vector2(x, y + 11))

func _spawn(kind: String, pos: Vector2) -> Enemy:
	var n := Enemy.new()
	n.kind = kind
	n.position = pos
	add_child(n)
	return n

func _crate(pos: Vector2) -> Crate:
	var c := Crate.new()
	c.position = pos
	add_child(c)
	return c

func _crate_cluster(cx: float) -> void:
	_crate(Vector2(cx, GROUND_Y))
	_crate(Vector2(cx + 30, GROUND_Y))
	_crate(Vector2(cx + 15, GROUND_Y - 29))

# ---------------------------------------------------------------- chefão

func _build_boss() -> void:
	boss = Boss.new()
	boss.position = Vector2(4898, GROUND_Y)
	add_child(boss)
	boss.hp_changed.connect(hud.set_boss_hp)
	boss.defeated.connect(_on_boss_defeated)
	# portão da arena (desce quando a luta começa)
	var gate := Node2D.new()
	gate.name = "Portao"
	gate.position = Vector2(ARENA_LOCK_X - 14, GROUND_Y - 400)
	gate.z_index = 2
	for i in 3:
		var bar := ColorRect.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.color = Hazards.INK
		bar.position = Vector2(i * 9 - 1, 0)
		bar.size = Vector2(7, 140)
		gate.add_child(bar)
		var steel := ColorRect.new()
		steel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		steel.color = Color(0.55, 0.6, 0.72)
		steel.position = Vector2(i * 9, 0)
		steel.size = Vector2(5, 138)
		gate.add_child(steel)
		var stripe := ColorRect.new()
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stripe.color = Color(1.0, 0.78, 0.2)
		stripe.position = Vector2(i * 9, 120)
		stripe.size = Vector2(5, 10)
		gate.add_child(stripe)
	add_child(gate)

func _start_boss() -> void:
	boss_started = true
	player.left_wall_x = ARENA_LOCK_X
	camera.limit_left = int(WORLD_W - 960)
	hud.show_boss(true)
	hud.show_message("! SENTINELA MK-I !", "", 2.0)
	Sfx.play("laser", 0.0, 0.0)
	var gate: Node2D = get_node("Portao")
	var tw := create_tween()
	tw.tween_property(gate, "position:y", GROUND_Y - 140, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): camera.shake(6.0))
	await get_tree().create_timer(0.8).timeout
	boss.activate()

func _on_boss_defeated() -> void:
	hud.show_boss(false)
	player.left_wall_x = 0.0
	await get_tree().create_timer(1.1).timeout
	_finish()

# ---------------------------------------------------------------- frente

func _build_foreground() -> void:
	var mist := Parallax2D.new()
	mist.scroll_scale = Vector2(1.25, 0.0)
	mist.repeat_size = Vector2(384, 0)
	mist.repeat_times = 5
	mist.autoscroll = Vector2(-16, 0)
	mist.z_index = 30
	var s := Sprite2D.new()
	s.texture = preload("res://assets/bg/nevoa.png")
	s.centered = false
	s.scale = Vector2(2, 1.2)
	s.position = Vector2(0, GROUND_Y - 90)
	s.modulate = Color(0.75, 0.8, 1.0, 0.35)
	mist.add_child(s)
	add_child(mist)

# ---------------------------------------------------------------- jogo

func _process(delta: float) -> void:
	if not finished:
		Game.play_time += delta
	_storm(delta)
	if player == null or player.dead:
		return
	var px := player.global_position.x
	for f in flags:
		if not f.on and absf(px - f.position.x) < 26.0:
			f.activate()
			checkpoint = Vector2(f.position.x - 14, GROUND_Y)
			Game.add_score(100)
			Sfx.play("item", -4.0)
			FloatText.spawn(self, "CHECKPOINT!", f.position + Vector2(0, -90), Color(0.4, 1.0, 0.35))
	if not boss_started and px > BOSS_TRIGGER_X:
		_start_boss()

func _storm(delta: float) -> void:
	storm_t -= delta
	if storm_t <= 0.0:
		storm_t = randf_range(4.0, 9.0)
		var pts := PackedVector2Array()
		var p := Vector2(randf_range(100, 860), 0)
		while p.y < 300:
			pts.append(p)
			p += Vector2(randf_range(-30, 30), randf_range(20, 45))
		bolt.points = pts
		bolt.visible = true
		var tw := create_tween()
		tw.tween_property(sky_flash, "color:a", 0.18, 0.05)
		tw.tween_property(sky_flash, "color:a", 0.0, 0.08)
		tw.tween_property(sky_flash, "color:a", 0.12, 0.05)
		tw.tween_callback(func(): bolt.visible = false)
		tw.tween_property(sky_flash, "color:a", 0.0, 0.4)

func _on_player_died() -> void:
	Game.lives -= 1
	if Game.lives < 0:
		_game_over()
		return
	var fell := player.hp > 0
	player.respawn(checkpoint + Vector2(0, -2), 60 if fell else Game.MAX_HP)
	if boss_started and checkpoint.x < ARENA_LOCK_X:
		player.global_position.x = ARENA_LOCK_X + 20

func _game_over() -> void:
	finished = true
	player.set_physics_process(false)
	var who := "Val" if Game.hero == "val" else "Max"
	_show_end(false, "FIM DE JOGO", "%s caiu em combate. A floresta ainda precisa de você." % who)

func _finish() -> void:
	if finished:
		return
	finished = true
	var bonus: int = max(0, 3000 - int(Game.play_time) * 10) + max(Game.lives, 0) * 500
	Game.add_score(bonus)
	Sfx.play("item", 0.0)
	player.set_physics_process(false)
	player.sprite.play_anim("idle")
	_show_end(true, "FLORESTA LIBERTADA!", "A Sentinela MK-I virou sucata (+%d de bônus). Próxima parada: Deserto Militar." % bonus)

func _show_end(win: bool, title: String, msg: String) -> void:
	end_screen = preload("res://scripts/end_screen.gd").new()
	end_screen.win = win
	end_screen.title = title
	end_screen.message = msg
	add_child(end_screen)
