## ============================================================================
## PROJÉTIL DE CHEFE: CursedOrb (Orbe Amaldiçoada de Tharagon)
## ============================================================================
## RESPONSABILIDADE:
## - Projétil disparado pelo chefe Tharagon no estilo dos chefes de Terraria.
## - Viaja em linha reta na direção do jogador com trilha brilhante.
## - Causa dano a Pierro ao atingi-lo.
## - Pode ser destruído pelo golpe de espada ou negado por parry com escudo.
## ============================================================================
class_name CursedOrb
extends Area2D

@export var speed: float = 340.0
@export var damage: int = 12
@export var lifetime: float = 4.5

var direction: Vector2 = Vector2.RIGHT
var owner_boss: Node = null
var _time_alive: float = 0.0
var _pulse_time: float = 0.0


func _ready() -> void:
	monitoring = true
	collision_layer = 0
	collision_mask = 1 # Detecta Pierro e paredes
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	_time_alive += delta
	_pulse_time += delta * 10.0
	global_position += direction * speed * delta
	queue_redraw()

	if _time_alive >= lifetime:
		_destroy()


func _draw() -> void:
	var pulse: float = sin(_pulse_time) * 2.0
	# Brilho externo carmesim
	draw_circle(Vector2.ZERO, 16.0 + pulse, Color(0.9, 0.15, 0.25, 0.25))
	# Corpo do orbe escuro com borda dourada
	draw_circle(Vector2.ZERO, 10.0, Color(0.35, 0.05, 0.1, 0.95))
	draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 16, Color(1.0, 0.8, 0.2, 0.9), 2.0)
	# Núcleo incandescente
	draw_circle(Vector2.ZERO, 5.0, Color(1.0, 0.95, 0.6, 1.0))


func _on_body_entered(body: Node) -> void:
	if body == owner_boss or body.is_in_group("boss"):
		return

	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(damage, global_position)
		else:
			body.take_damage(damage)

	_destroy()


func _on_area_entered(area: Area2D) -> void:
	# Se atingido pela hitbox da espada de Pierro, destrói o projétil
	if area.name == "Area2D" or area.get_parent().name == "sword":
		_destroy()


func take_damage(_amount: int, _hit_pos: Vector2 = Vector2.ZERO) -> void:
	_destroy()


func _destroy() -> void:
	set_deferred("monitoring", false)
	# Efeito rápido de dispersão
	var t := create_tween()
	t.tween_property(self, "scale", Vector2(1.8, 1.8), 0.1)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.1)
	t.tween_callback(queue_free)
