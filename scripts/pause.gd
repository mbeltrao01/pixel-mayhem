extends Node
## Pausa com Esc/P.

var hud: Hud

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausar"):
		var tree := get_tree()
		tree.paused = not tree.paused
		if tree.paused:
			hud.center_lbl.text = "PAUSA"
			hud.sub_lbl.text = "Esc para voltar"
		else:
			hud.center_lbl.text = ""
			hud.sub_lbl.text = ""
