extends Node
## Lê assets/sprites/animacoes.json e monta SpriteFrames por personagem.
## Cada animação guarda frame_w, frame_h, fps, loop e anchor_x (pixel da cabeça/centro),
## usado para manter o corpo parado no mesmo lugar ao trocar de animação.

const SPRITES := "res://assets/sprites/"
var meta: Dictionary = {}
var _cache: Dictionary = {}

func _ready() -> void:
	var f := FileAccess.open(SPRITES + "animacoes.json", FileAccess.READ)
	meta = JSON.parse_string(f.get_as_text())

func frames_for(actor: String) -> SpriteFrames:
	if _cache.has(actor):
		return _cache[actor]
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	for key in meta.keys():
		if not String(key).begins_with(actor + "/"):
			continue
		var m: Dictionary = meta[key]
		var anim: String = String(key).get_slice("/", 1)
		var tex: Texture2D = load(SPRITES + String(m["arquivo"]).get_file())
		sf.add_animation(anim)
		sf.set_animation_speed(anim, float(m["fps"]))
		sf.set_animation_loop(anim, bool(m["loop"]))
		for i in int(m["frames"]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * int(m["frame_w"]), 0, int(m["frame_w"]), int(m["frame_h"]))
			sf.add_frame(anim, at)
	_cache[actor] = sf
	return sf

func info(actor: String, anim: String) -> Dictionary:
	return meta.get(actor + "/" + anim, {})

## Tira de quadros simples (itens), com quadros de largura fixa.
func strip_frames(path: String, frame_w: int, fps: float, loop := true) -> SpriteFrames:
	var key := path + str(frame_w)
	if _cache.has(key):
		return _cache[key]
	var tex: Texture2D = load(path)
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", fps)
	sf.set_animation_loop("default", loop)
	for i in int(tex.get_width() / frame_w):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * frame_w, 0, frame_w, tex.get_height())
		sf.add_frame("default", at)
	_cache[key] = sf
	return sf
