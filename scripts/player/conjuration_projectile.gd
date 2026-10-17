## ============================================================================
## MAGIA DE CONJURAÇÃO: ConjurationProjectile (Chama Ancestral)
## ============================================================================
## Disparado após completar com sucesso o código ritual [CIMA, BAIXO, CIMA, BAIXO]
## em câmera lenta. Causa dano massivo de impacto místico.
## ============================================================================
class_name ConjurationProjectile
extends Area2D

@export var speed: float = 750.0
@export var damage: int = 40
@export var lifetime: float = 3.0

var direction: Vector2 = Vector2.RIGHT
var owner_body: Node = null
var _time_alive: float = 0.0
var _anim_phase: float = 0.0


func _ready() -> void:
	monitoring = true
	body_entered.connect(_on_body_entered)
	rotation = direction.angle()
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	_time_alive += delta
	_anim_phase += delta * 12.0
	global_position += direction * speed * delta
	queue_redraw()


func _draw() -> void:
	var pulse: float = sin(_anim_phase) * 3.0
	# Esfera mágica violeta e dourada com cauda flamejante
	draw_circle(Vector2(-12, 0), 10.0 + pulse * 0.5, Color(1.0, 0.4, 0.1, 0.4))
	draw_circle(Vector2(-6, 0), 14.0 + pulse * 0.7, Color(0.9, 0.3, 0.8, 0.6))
	draw_circle(Vector2.ZERO, 18.0 + pulse, Color(0.8, 0.2, 1.0, 0.9))
	draw_circle(Vector2(4, 0), 10.0, Color(1.0, 0.9, 0.5, 0.95))


func _on_body_entered(body: Node) -> void:
	if body == owner_body:
		return
	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(damage, global_position)
		else:
			body.take_damage(damage)
	queue_free()
