## ============================================================================
## MAGIA DE VOZ: VoiceBlast (Onda Sonora / Voz Arcana)
## ============================================================================
## Conjuração imediata [1] com recarga (Cooldown).
## Expande um anel de choque ao redor do protagonista atingindo alvos próximos.
## ============================================================================
class_name VoiceBlast
extends Area2D

@export var damage: int = 15
@export var max_radius: float = 90.0
@export var duration: float = 0.35

var _radius: float = 10.0
var _already_hit: Array = []
var owner_body: Node = null


func _ready() -> void:
	monitoring = true
	body_entered.connect(_on_body_entered)
	var t := create_tween()
	t.tween_property(self, "_radius", max_radius, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "modulate:a", 0.0, duration)
	t.tween_callback(queue_free)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	# Desenha ondas místicas azuis/turquesa se expandindo
	draw_circle(Vector2.ZERO, _radius, Color(0.3, 0.8, 1.0, 0.15))
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 32, Color(0.5, 0.9, 1.0, 0.9), 3.0)
	draw_arc(Vector2.ZERO, _radius * 0.6, 0.0, TAU, 24, Color(0.8, 1.0, 1.0, 0.6), 2.0)


func _on_body_entered(body: Node) -> void:
	if body == owner_body or body in _already_hit:
		return
	_already_hit.append(body)
	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(damage, global_position)
		else:
			body.take_damage(damage)
