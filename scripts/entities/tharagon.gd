## ============================================================================
## ENTIDADE / CHEFE: Tharagon (O Flagelo da Catedral - Boss)
## ============================================================================
## RESPONSABILIDADE:
## - Controla o chefe Tharagon na cena Main.
## - Versão atual com sprite em formato de quadrado e movimentação desativada.
## - Suporta vida máxima de 1000 HP (10x a vida padrão de Pierro).
## - Suporta dano de espada, flecha e magias de Pierro, com hit-flash e barra de chefe.
## - Aplica gravidade ao chão para posicionamento firme na arena.
## ============================================================================
class_name Tharagon
extends CharacterBody2D

signal health_changed(current: int, max_val: int)
signal died

# =============================================================================
# STATUS DO CHEFE
# =============================================================================
@export_group("Status do Chefe")
## Vida máxima de Tharagon (1000 HP = 10x a vida padrão de Pierro).
@export var max_health: int = 1000:
	set(value):
		max_health = maxi(1, value)
		if current_health > max_health:
			current_health = max_health

## Vida atual do chefe.
@export var current_health: int = 1000:
	set(value):
		current_health = clampi(value, 0, max_health)
		if is_inside_tree():
			health_changed.emit(current_health, max_health)
			EventBus.entity_health_changed.emit(self, current_health, max_health)
			if current_health <= 0 and not _is_dead:
				_die()

## Dano de colisão direta com o corpo do chefe.
@export var contact_damage: int = 20


# =============================================================================
# REFERÊNCIAS INTERNAS
# =============================================================================
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var contact_area: Area2D = get_node_or_null("ContactArea")

var _is_dead: bool = false
var _hit_flash_tween: Tween = null


# =============================================================================
# CICLO DE VIDA
# =============================================================================
func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	current_health = max_health

	if contact_area != null:
		contact_area.body_entered.connect(_on_contact_area_body_entered)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	# Sem movimentação ativa horizontal. Mantém apenas suporte de gravidade
	# para assentar e permanecer firmemente sobre o chão/plataformas.
	if not is_on_floor():
		velocity.y += ProjectSettings.get_setting("physics/2d/default_gravity", 980.0) * delta
	else:
		velocity.y = 0.0

	velocity.x = 0.0
	move_and_slide()


# =============================================================================
# RECEBIMENTO DE DANO E DANO DE CONTATO
# =============================================================================
func take_damage(amount: int, _hit_position: Vector2 = Vector2.ZERO) -> void:
	if _is_dead or amount <= 0:
		return

	current_health -= amount
	_trigger_hit_flash()

	if current_health <= 0:
		_die()


func _trigger_hit_flash() -> void:
	if sprite == null:
		return

	if _hit_flash_tween != null and _hit_flash_tween.is_valid():
		_hit_flash_tween.kill()

	_hit_flash_tween = create_tween()
	sprite.modulate = Color(3.0, 0.4, 0.4, 1.0)
	_hit_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)


func _on_contact_area_body_entered(body: Node) -> void:
	if _is_dead or body == self or body.is_in_group("boss"):
		return

	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(contact_damage, global_position)
		else:
			body.take_damage(contact_damage)


func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	velocity = Vector2.ZERO

	if contact_area != null:
		contact_area.set_deferred("monitoring", false)

	set_collision_layer_value(1, false)
	set_collision_layer_value(3, false)
	set_collision_mask_value(1, false)
	set_collision_mask_value(2, false)

	died.emit()
	EventBus.entity_died.emit(self)
	if GameManager != null:
		GameManager.end_game(true)

	# Efeito de desvanecimento gradual ao morrer
	var dt := create_tween()
	dt.tween_property(sprite, "modulate:a", 0.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	dt.tween_callback(queue_free)
