class_name ActorSprite
extends AnimatedSprite2D
## Sprite de personagem com âncora nos pés: a origem do nó fica no chão,
## embaixo da cabeça, em todas as animações.

var actor := ""
var current := ""
var center_v := false

func setup(actor_name: String) -> void:
	actor = actor_name
	sprite_frames = AnimLib.frames_for(actor)
	centered = true

func play_anim(anim: String, restart := false) -> void:
	if anim == current and not restart and is_playing():
		return
	if not sprite_frames.has_animation(anim):
		return
	current = anim
	var m := AnimLib.info(actor, anim)
	var w := float(m.get("frame_w", 32))
	var h := float(m.get("frame_h", 32))
	var ax := float(m.get("anchor_x", w / 2.0))
	offset = Vector2(w / 2.0 - ax, 0.0 if center_v else -h / 2.0 + 1.0)
	play(anim)
	if restart:
		frame = 0
		frame_progress = 0.0

func face(dir: int) -> void:
	scale.x = -1.0 if dir < 0 else 1.0

func flash_white(node: CanvasItem, t := 0.06) -> void:
	node.modulate = Color(3, 3, 3)
	var tw := node.create_tween()
	tw.tween_interval(t)
	tw.tween_property(node, "modulate", Color(1, 1, 1), 0.04)
