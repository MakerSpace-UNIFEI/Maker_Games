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

var spell_id: String = "spell_voice_wind"
var _radius: float = 10.0
var _already_hit: Array = []
var owner_body: Node = null


func _ready() -> void:
	if spell_id == "spell_voice_thunder":
		damage = 18
		max_radius = 115.0
	elif spell_id == "spell_voice_fury":
		damage = 24
		max_radius = 100.0

	monitoring = true
	body_entered.connect(_on_body_entered)
	var t := create_tween()
	t.tween_property(self, "_radius", max_radius, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "modulate:a", 0.0, duration)
	t.tween_callback(queue_free)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var fill_col := Color(0.3, 0.8, 1.0, 0.15)
	var outer_col := Color(0.5, 0.9, 1.0, 0.9)
	var inner_col := Color(0.8, 1.0, 1.0, 0.6)

	if spell_id == "spell_voice_thunder":
		fill_col = Color(1.0, 0.9, 0.2, 0.18)
		outer_col = Color(1.0, 0.95, 0.3, 0.95)
		inner_col = Color(1.0, 1.0, 0.7, 0.7)
	elif spell_id == "spell_voice_fury":
		fill_col = Color(1.0, 0.25, 0.3, 0.18)
		outer_col = Color(1.0, 0.35, 0.4, 0.95)
		inner_col = Color(1.0, 0.7, 0.6, 0.7)

	draw_circle(Vector2.ZERO, _radius, fill_col)
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 32, outer_col, 3.0)
	draw_arc(Vector2.ZERO, _radius * 0.6, 0.0, TAU, 24, inner_col, 2.0)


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
		queue_free()


