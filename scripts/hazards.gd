class_name Hazards
## Peças da fase desenhadas por código: espinhos, bandeira de checkpoint,
## plataforma móvel. Contorno escuro e cores vivas como o resto da arte.

const INK := Color(0.063, 0.039, 0.102)

## Espinhos de metal (56x14). Machucam 15 ao encostar.
static func spikes(parent: Node, x: float, ground_y: float, w := 56.0) -> Area2D:
	var a := Area2D.new()
	a.collision_layer = 0
	a.set_collision_mask_value(2, true)
	a.position = Vector2(x, ground_y)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(w - 8, 10)
	cs.shape = r
	cs.position = Vector2(w / 2.0, -5)
	a.add_child(cs)
	var n := int(w / 8.0)
	var base := Polygon2D.new()
	base.color = INK
	base.polygon = PackedVector2Array([Vector2(-1, 1), Vector2(w + 1, 1), Vector2(w + 1, -4), Vector2(-1, -4)])
	a.add_child(base)
	for i in n:
		var x0 := i * 8.0
		var out := Polygon2D.new()
		out.color = INK
		out.polygon = PackedVector2Array([Vector2(x0 - 1, -2), Vector2(x0 + 4, -16), Vector2(x0 + 9, -2)])
		a.add_child(out)
		var fill := Polygon2D.new()
		fill.color = Color(0.72, 0.76, 0.86)
		fill.polygon = PackedVector2Array([Vector2(x0 + 1, -3), Vector2(x0 + 4, -13), Vector2(x0 + 7, -3)])
		a.add_child(fill)
		var hi := Polygon2D.new()
		hi.color = Color(1.0, 0.97, 0.8)
		hi.polygon = PackedVector2Array([Vector2(x0 + 3, -5), Vector2(x0 + 4, -12), Vector2(x0 + 4.5, -5)])
		a.add_child(hi)
		var tip := Polygon2D.new()
		tip.color = Color(0.85, 0.2, 0.25)
		tip.polygon = PackedVector2Array([Vector2(x0 + 3, -11), Vector2(x0 + 4, -13), Vector2(x0 + 5, -11)])
		a.add_child(tip)
	var rust := Polygon2D.new()
	rust.color = Color(0.45, 0.3, 0.45)
	rust.polygon = PackedVector2Array([Vector2(0, -1), Vector2(w, -1), Vector2(w, -3), Vector2(0, -3)])
	a.add_child(rust)
	a.set_meta("t", 0.0)
	a.body_entered.connect(func(b): if b is Player: (b as Player).take_damage(15, Vector2(x + w / 2.0, ground_y)))
	parent.add_child(a)
	return a

## Bandeira de checkpoint: cinza até o jogador passar, depois verde e tremulando.
class Flag extends Node2D:
	var on := false
	var t := 0.0
	var cloth: Polygon2D
	var cloth_ink: Polygon2D

	func _ready() -> void:
		var pole_ink := Polygon2D.new()
		pole_ink.color = INK
		pole_ink.polygon = PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(3, -78), Vector2(-3, -78)])
		add_child(pole_ink)
		var pole := Polygon2D.new()
		pole.color = Color(0.85, 0.82, 0.75)
		pole.polygon = PackedVector2Array([Vector2(-1, 0), Vector2(1, 0), Vector2(1, -76), Vector2(-1, -76)])
		add_child(pole)
		var knob := Polygon2D.new()
		knob.color = Color(1.0, 0.82, 0.3)
		knob.polygon = PackedVector2Array([Vector2(-3, -76), Vector2(3, -76), Vector2(3, -82), Vector2(-3, -82)])
		add_child(knob)
		var stone := Polygon2D.new()
		stone.color = INK
		stone.polygon = PackedVector2Array([Vector2(-10, 1), Vector2(10, 1), Vector2(7, -6), Vector2(-7, -6)])
		add_child(stone)
		cloth_ink = Polygon2D.new()
		cloth_ink.color = INK
		add_child(cloth_ink)
		cloth = Polygon2D.new()
		add_child(cloth)
		_update_cloth()

	func activate() -> void:
		on = true

	func _process(delta: float) -> void:
		t += delta
		_update_cloth()

	func _update_cloth() -> void:
		var pts := PackedVector2Array()
		var ink := PackedVector2Array()
		var amp := 3.0 if on else 0.8
		var w := 30.0
		for i in 7:
			var u := i / 6.0
			pts.append(Vector2(2 + u * w, -74 + sin(t * 7.0 - u * 4.0) * amp * u))
		for i in range(6, -1, -1):
			var u := i / 6.0
			pts.append(Vector2(2 + u * w, -56 + sin(t * 7.0 - u * 4.0) * amp * u - u * 3.0))
		for p in pts:
			ink.append(p)
		cloth_ink.polygon = ink
		cloth_ink.scale = Vector2(1.08, 1.0)
		cloth_ink.position = Vector2(-0.5, -1.0)
		cloth.polygon = pts
		cloth.color = Color(0.3, 0.9, 0.35) if on else Color(0.55, 0.55, 0.65)
