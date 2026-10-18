## ============================================================================
## ENTIDADE / EQUIPAMENTO: Sword (Espada)
## ============================================================================
## RESPONSABILIDADE:
## - Executa ataques corpo a corpo com a espada.
## - Suporta Ataque Fraco [Botão Esquerdo do Mouse / J] (ataque rápido padrão).
## - Suporta Ataque Forte [Q / K] (ataque mais lento com dano expressivamente maior).
## ============================================================================
extends Node2D

@export var base_swing_time := 0.35
@export var start_angle := -50.0
@export var end_angle := 130.0
@export var damage := 10
@export var heavy_damage := 25

@onready var sprite: Sprite2D = $Sprite2D
@onready var hitbox: Area2D = $Sprite2D/Area2D

var attacking := false
var already_hit: Array = []
var damage_multiplier: float = 1.0
var _current_damage: int = 10
var _base_scale: Vector2 = Vector2.ONE


func _ready() -> void:
	visible = false
	if hitbox != null:
		hitbox.monitoring = false
		if not hitbox.body_entered.is_connected(_on_hit):
			hitbox.body_entered.connect(_on_hit)
	if sprite != null:
		_base_scale = sprite.scale


func _get_effective_multiplier() -> float:
	var p: Node = get_parent()
	if p != null and p.has_method("get_sword_damage_multiplier"):
		return float(p.get_sword_damage_multiplier())
	return damage_multiplier


## Ataque padrão (mantém compatibilidade)
func attack(facing: int, attack_speed := 1.0) -> void:
	attack_weak(facing, attack_speed)


## Ataque Fraco [LMB / J]: Rápido, dano padrão (10) escalado por dano físico e nº de espadas equipadas
func attack_weak(facing: int, attack_speed := 1.0) -> void:
	if attacking:
		return
	_current_damage = maxi(1, int(round(float(damage) * _get_effective_multiplier())))
	_perform_swing(facing, 0.30 / maxf(0.1, attack_speed), -50.0, 130.0, 1.0)


## Ataque Forte [Q / K]: Mais lento, dano aumentado (25) escalado por dano físico e nº de espadas equipadas
func attack_heavy(facing: int, attack_speed := 1.0) -> void:
	if attacking:
		return
	_current_damage = maxi(1, int(round(float(heavy_damage) * _get_effective_multiplier())))
	_perform_swing(facing, 0.60 / maxf(0.1, attack_speed), -75.0, 155.0, 1.25)


func _perform_swing(facing: int, duration: float, p_start: float, p_end: float, scale_mult: float) -> void:
	visible = true
	attacking = true
	already_hit.clear()

	if sprite != null:
		sprite.flip_h = facing < 0
		sprite.scale = _base_scale * scale_mult

	rotation_degrees = p_start * facing
	if hitbox != null:
		hitbox.set_deferred("monitoring", true)

	var t := create_tween()
	t.tween_property(self, "rotation_degrees", p_end * facing, duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(_end_attack)


func _end_attack() -> void:
	if hitbox != null:
		hitbox.set_deferred("monitoring", false)
	attacking = false
	visible = false
	rotation_degrees = 0.0
	if sprite != null:
		sprite.scale = _base_scale


func _on_hit(body: Node) -> void:
	if body == get_parent() or body in already_hit:
		return
	already_hit.append(body)
	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(_current_damage, global_position)
		else:
			body.take_damage(_current_damage)
