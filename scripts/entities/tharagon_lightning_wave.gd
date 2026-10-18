## ============================================================================
## MAGIA DE RAIO 1: TharagonLightningWave (Onda de Relâmpago Frontal)
## ============================================================================
## Ataque mágico onde Tharagon dispara uma onda horizontal de relâmpagos (raio1)
## que avança rente ao chão na direção do jogador.
## ============================================================================
class_name TharagonLightningWave
extends Area2D

@export var damage: int = 28
@export var speed: float = 650.0
@export var lifetime: float = 0.9

var facing: int = 1
var _hit_bodies: Array[Node] = []

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var col_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	z_index = 3
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)

	if anim_sprite != null:
		anim_sprite.flip_h = (facing < 0)
		anim_sprite.play(&"wave")

	# Destrói automaticamente após o tempo de vida
	get_tree().create_timer(lifetime).timeout.connect(_on_lifetime_end)


func _physics_process(delta: float) -> void:
	global_position.x += facing * speed * delta

	# Checa corpos sobrepostos
	for b in get_overlapping_bodies():
		_on_body_entered(b)


func _on_body_entered(body: Node) -> void:
	if body in _hit_bodies or body == self or body.is_in_group("boss"):
		return

	_hit_bodies.append(body)

	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(damage, global_position)
		else:
			body.take_damage(damage)


func _on_lifetime_end() -> void:
	monitoring = false
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(queue_free)
