extends Node
## Estado global: personagem escolhido, pontuação, vidas e mapa de controles.

const MAX_LIVES := 3
const MAX_HP := 100

var hero := "max"          # "max" ou "val"
var score := 0
var coins := 0
var kills := 0
var lives := MAX_LIVES
var play_time := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_inputs()

func _unhandled_input(event: InputEvent) -> void:
	# F11 ou F: tela cheia
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_F11 or event.physical_keycode == KEY_F):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func new_run() -> void:
	score = 0
	coins = 0
	kills = 0
	lives = MAX_LIVES
	play_time = 0.0

func add_score(v: int) -> void:
	score += v

func _setup_inputs() -> void:
	var map := {
		"esquerda": [KEY_LEFT, KEY_A],
		"direita": [KEY_RIGHT, KEY_D],
		"cima": [KEY_UP, KEY_W],
		"baixo": [KEY_DOWN, KEY_S],
		"pular": [KEY_SPACE, KEY_K, KEY_Z],
		"atirar": [KEY_J, KEY_X, KEY_CTRL],
		"trocar_arma": [KEY_Q, KEY_E],
		"pausar": [KEY_ESCAPE, KEY_P],
		"confirmar": [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE],
	}
	var pad := {
		"esquerda": [JOY_BUTTON_DPAD_LEFT], "direita": [JOY_BUTTON_DPAD_RIGHT],
		"cima": [JOY_BUTTON_DPAD_UP], "baixo": [JOY_BUTTON_DPAD_DOWN],
		"pular": [JOY_BUTTON_A], "atirar": [JOY_BUTTON_X], "trocar_arma": [JOY_BUTTON_Y],
		"pausar": [JOY_BUTTON_START], "confirmar": [JOY_BUTTON_A, JOY_BUTTON_START],
	}
	for action in map.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.3)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
		for b in pad.get(action, []):
			var jb := InputEventJoypadButton.new()
			jb.button_index = b
			InputMap.action_add_event(action, jb)
	# analógico esquerdo
	for pair in [["esquerda", JOY_AXIS_LEFT_X, -1.0], ["direita", JOY_AXIS_LEFT_X, 1.0], ["cima", JOY_AXIS_LEFT_Y, -1.0], ["baixo", JOY_AXIS_LEFT_Y, 1.0]]:
		var jm := InputEventJoypadMotion.new()
		jm.axis = pair[1]
		jm.axis_value = pair[2]
		InputMap.action_add_event(pair[0], jm)
