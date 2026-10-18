## ============================================================================
## MAGIA DE RAIO 2: TharagonLightningBurst (Detonação Elétrica em Área)
## ============================================================================
## Ataque mágico onde Tharagon invoca uma erupção de relâmpagos (raio2) no chão
## na coordenada do jogador, com telégrafo de solo e dano explosivo em área.
## ============================================================================
class_name TharagonLightningBurst
extends Area2D

@export var damage: int = 30
@export var telegraph_duration: float = 0.42
@export var burst_duration: float = 0.45

var _hit_bodies: Array[Node] = []
var _is_exploding: bool = false

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var col_shape: CollisionShape2D = $CollisionShape2D
@onready var warning_marker: ColorRect = $WarningMarker


func _ready() -> void:
	z_index = 3
	monitoring = false
	monitorable = false
	body_entered.connect(_on_body_entered)

	if anim_sprite != null:
		anim_sprite.visible = false

	# Telégrafo de solo
	if warning_marker != null:
		warning_marker.visible = true
		var tw := create_tween()
		tw.tween_property(warning_marker, "color:a", 0.7, telegraph_duration * 0.5)
		tw.tween_property(warning_marker, "color:a", 0.95, telegraph_duration * 0.5)
		tw.tween_callback(_explode)
	else:
		get_tree().create_timer(telegraph_duration).timeout.connect(_explode)


func _explode() -> void:
	_is_exploding = true
	monitoring = true
	monitorable = true
	_hit_bodies.clear()

	if warning_marker != null:
		warning_marker.visible = false

	if anim_sprite != null:
		anim_sprite.visible = true
		anim_sprite.play(&"burst")

	# Checa corpos sobrepostos
	for b in get_overlapping_bodies():
		_on_body_entered(b)

	# Finaliza após a explosão
	var tw := create_tween()
	tw.tween_interval(burst_duration)
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	tw.tween_callback(queue_free)


func _physics_process(_delta: float) -> void:
	if not _is_exploding:
		return
	for b in get_overlapping_bodies():
		_on_body_entered(b)


func _on_body_entered(body: Node) -> void:
	if not _is_exploding or body in _hit_bodies or body == self or body.is_in_group("boss"):
		return

	_hit_bodies.append(body)

	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(damage, global_position)
		else:
			body.take_damage(damage)
