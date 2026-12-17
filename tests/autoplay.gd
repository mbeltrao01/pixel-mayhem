extends Node
## Teste automático: carrega a fase, segura "direita" e "atirar", pula de vez em quando
## e salva capturas de tela. Uso: godot res://tests/autoplay.tscn -- --shots=/tmp/shots

var frame := 0
var out_dir := "user://shots"
var level: Node

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out_dir = a.get_slice("=", 1)
		if a == "--val":
			Game.hero = "val"
	DirAccess.make_dir_recursive_absolute(out_dir)
	if "--title" in OS.get_cmdline_user_args():
		add_child(load("res://scenes/title.tscn").instantiate())
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png(out_dir + "/titulo.png")
		get_tree().quit()
		return
	Game.new_run()
	Game.lives = 9
	level = load("res://scenes/level_1.tscn").instantiate()
	add_child(level)

func _physics_process(_d: float) -> void:
	if level == null:
		return
	frame += 1
	var p: Player = level.player
	Input.action_press("direita")
	if frame % 3 != 0:
		Input.action_press("atirar")
	else:
		Input.action_release("atirar")
	# pula buracos e de vez em quando
	var x := p.global_position.x
	var near_pit := false
	for pit in level.pits:
		if x > pit["x"] - 14 and x < pit["x"] - 2:
			near_pit = true
	# na arena: anda para a esquerda e direita e pula os ataques
	if level.boss_started:
		Input.action_release("direita")
		if (frame / 120) % 2 == 0:
			Input.action_press("esquerda")
		else:
			Input.action_release("esquerda")
			Input.action_press("direita")
	if (near_pit or frame % 70 == 0) and not Input.is_action_pressed("pular") and p.is_on_floor():
		Input.action_press("pular")
	elif Input.is_action_pressed("pular") and p.velocity.y > 0.0:
		Input.action_release("pular")
	if frame % 90 == 0:
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/f%05d.png" % [out_dir, frame])
		print("frame ", frame, " x=", int(x), " hp=", p.hp, " vidas=", Game.lives, " pontos=", Game.score)
	if frame > 6000 or level.finished and frame % 90 == 45:
		if level.finished:
			print("FASE CONCLUIDA em ", frame)
		get_tree().quit()
