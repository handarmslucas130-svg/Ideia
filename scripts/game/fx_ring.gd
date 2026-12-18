class_name FxRing
extends Node2D
## Efeito visual de anel de magia/habilidade.

var radius := 100.0
var color := Color(1.0, 0.9, 0.5, 0.85)


func _draw() -> void:
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, color, 4.0, true)
	draw_arc(Vector2.ZERO, radius * 0.6, 0.0, TAU, 48, Color(color.r, color.g, color.b, color.a * 0.5), 2.0, true)
