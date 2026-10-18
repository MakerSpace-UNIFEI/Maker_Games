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

var spell_id: String = "spell_conjure_fire"
var damage_multiplier: float = 1.0
var direction: Vector2 = Vector2.RIGHT
var owner_body: Node = null
var _time_alive: float = 0.0
var _anim_phase: float = 0.0


func _ready() -> void:
	if spell_id == "spell_conjure_sword":
		speed = 900.0
		damage = 50
	elif spell_id == "spell_conjure_gravity":
		speed = 550.0
		damage = 35

	damage = maxi(1, int(round(float(damage) * damage_multiplier)))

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
	if spell_id == "spell_conjure_sword":
		# Lâmina mágica ciano/azul brilhante
		draw_circle(Vector2(-14, 0), 9.0 + pulse * 0.4, Color(0.2, 0.7, 1.0, 0.4))
		draw_rect(Rect2(Vector2(-18, -5), Vector2(38, 10)), Color(0.3, 0.85, 1.0, 0.9))
		draw_rect(Rect2(Vector2(-10, -2.5), Vector2(28, 5)), Color(0.85, 1.0, 1.0, 0.98))
	elif spell_id == "spell_conjure_gravity":
		# Anomalia de levitação roxa/índigo
		draw_circle(Vector2.ZERO, 22.0 + pulse, Color(0.45, 0.15, 0.85, 0.45))
		draw_arc(Vector2.ZERO, 18.0 - pulse * 0.5, 0.0, TAU, 24, Color(0.75, 0.4, 1.0, 0.9), 2.5)
		draw_circle(Vector2.ZERO, 9.0, Color(0.9, 0.75, 1.0, 0.95))
	else:
		# Esfera mágica violeta e dourada com cauda flamejante (Chama Ancestral)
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
