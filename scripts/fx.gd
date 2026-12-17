class_name Fx
extends AnimatedSprite2D
## Efeito de uma vez só (explosão, impacto, clarão). Some quando termina.

static func spawn(parent: Node, anim: String, pos: Vector2, from_frame := 0, to_frame := -1, fps := 18.0, flip := false, z := 20) -> Fx:
	var fx := Fx.new()
	var src := AnimLib.frames_for("efeitos")
	var sf := SpriteFrames.new()
	sf.set_animation_loop("default", false)
	sf.set_animation_speed("default", fps)
	var n := src.get_frame_count(anim)
	var last: int = n - 1 if to_frame < 0 else mini(to_frame, n - 1)
	for i in range(from_frame, last + 1):
		sf.add_frame("default", src.get_frame_texture(anim, i))
	fx.sprite_frames = sf
	fx.position = pos
	fx.flip_h = flip
	fx.z_index = z
	parent.add_child(fx)
	fx.play("default")
	fx.animation_finished.connect(fx.queue_free)
	return fx
