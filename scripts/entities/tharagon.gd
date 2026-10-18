## ============================================================================
## ENTIDADE / CHEFE: Tharagon (O Flagelo da Catedral)
## ============================================================================
## RESPONSABILIDADE:
## - Controla o chefe Tharagon (CharacterBody2D) na cena Main.
## - Possui vida máxima 10x maior que a do protagonista Pierro (1000 HP).
## - Movimentação com física, gravidade e IA de combate (perseguição e golpes).
## - Sistema de dano (take_damage), feedback de impacto (flash carmesim) e morte.
## - Integração ao EventBus e emissão de eventos para a barra de vida de boss.
## ============================================================================
class_name Tharagon
extends CharacterBody2D

signal health_changed(current: int, max_val: int)
signal died

# =============================================================================
# STATUS DO CHEFE
# =============================================================================
@export_group("Status do Chefe")
## Vida máxima de Tharagon (10x a vida padrão de Pierro).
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
			if current_health <= 0 and not is_dead:
				_die()

## Velocidade de caminhada do chefe em perseguição.
@export var move_speed: float = 120.0

## Dano causado pelo golpe de contato ou ataque da espada.
@export var attack_damage: int = 18

## Alcance máximo de detecção do jogador para iniciar perseguição.
@export var detection_range: float = 900.0

## Distância para desferir o ataque físico.
@export var attack_range: float = 85.0

## Tempo de recarga entre ataques do chefe (em segundos).
@export var attack_cooldown: float = 2.4


# =============================================================================
# REFERÊNCIAS INTERNAS
# =============================================================================
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = get_node_or_null("AttackArea")
@onready var attack_shape: CollisionShape2D = get_node_or_null("AttackArea/CollisionShape2D")

var is_dead: bool = false
var is_attacking: bool = false
var facing: int = -1

var _default_gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
var _player: Node2D = null
var _attack_timer: float = 0.0
var _hit_flash_tween: Tween = null
var _attack_tween: Tween = null


# =============================================================================
# CICLO DE VIDA
# =============================================================================
func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	current_health = max_health
	_find_player()

	if attack_area != null:
		attack_area.monitoring = false
		if not attack_area.body_entered.is_connected(_on_attack_area_body_entered):
			attack_area.body_entered.connect(_on_attack_area_body_entered)


func _physics_process(delta: float) -> void:
	if is_dead:
		if not is_on_floor():
			velocity.y += _default_gravity * delta
			move_and_slide()
		return

	# Gravidade contínua
	if not is_on_floor():
		velocity.y += _default_gravity * delta
	else:
		velocity.y = 0.0

	# Atualiza recarga de ataque
	if _attack_timer > 0.0:
		_attack_timer = maxf(0.0, _attack_timer - delta)

	if _player == null or not is_instance_valid(_player):
		_find_player()

	# Processa IA de combate caso o jogador esteja vivo e presente
	if _player != null and not is_attacking:
		_process_boss_ai(delta)
	elif not is_attacking:
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)

	move_and_slide()


# =============================================================================
# COMPORTAMENTO E IA DO CHEFE
# =============================================================================
func _process_boss_ai(delta: float) -> void:
	var dist_x: float = _player.global_position.x - global_position.x
	var abs_dist_x: float = absf(dist_x)
	var abs_dist_total: float = global_position.distance_to(_player.global_position)

	# Atualiza orientação do chefe para olhar para o jogador
	if abs_dist_x > 8.0:
		facing = 1 if dist_x > 0.0 else -1
		if sprite != null:
			sprite.flip_h = facing > 0 # Sprite original encara a esquerda por padrão
		if attack_area != null:
			attack_area.position.x = 45.0 * facing

	# Se dentro do alcance de detecção, age
	if abs_dist_total <= detection_range:
		# Se estiver próximo o suficiente e ataque estiver pronto, golpeia
		if abs_dist_x <= attack_range and _attack_timer <= 0.0:
			_perform_attack()
			velocity.x = 0.0
		# Se estiver um pouco longe, avança em direção ao jogador
		elif abs_dist_x > attack_range * 0.75:
			velocity.x = move_toward(velocity.x, float(facing) * move_speed, 400.0 * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 350.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)


func _perform_attack() -> void:
	is_attacking = true
	_attack_timer = attack_cooldown

	# Animação procedural de golpe pesado com a espada
	if _attack_tween != null and _attack_tween.is_valid():
		_attack_tween.kill()

	_attack_tween = create_tween()
	# 1. Preparação (recuo do torso)
	_attack_tween.tween_property(sprite, "position:x", -10.0 * facing, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# 2. Investida para frente e ativação de hitbox
	_attack_tween.tween_callback(func() -> void:
		if attack_area != null:
			attack_area.set_deferred("monitoring", true)
	)
	_attack_tween.tween_property(sprite, "position:x", 18.0 * facing, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	# 3. Retorno ao estado neutro
	_attack_tween.tween_interval(0.15)
	_attack_tween.tween_callback(func() -> void:
		if attack_area != null:
			attack_area.set_deferred("monitoring", false)
	)
	_attack_tween.tween_property(sprite, "position:x", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_attack_tween.tween_callback(func() -> void:
		is_attacking = false
	)


func _on_attack_area_body_entered(body: Node) -> void:
	if is_dead:
		return
	if body == self:
		return
	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(attack_damage, global_position)
		else:
			body.take_damage(attack_damage)


func _find_player() -> void:
	var found: Node = get_tree().get_first_node_in_group("player")
	if found != null and found is Node2D:
		_player = found as Node2D
		return

	# Fallback por busca de nós comuns caso o grupo ainda não tenha sido registrado
	if get_parent() != null:
		var candidate: Node = get_parent().find_child("Pierro", true, false)
		if candidate == null:
			candidate = get_parent().find_child("CharacterBody2D", true, false)
		if candidate != null and candidate is Node2D:
			_player = candidate as Node2D


# =============================================================================
# RECEBIMENTO DE DANO E MORTE
# =============================================================================
func take_damage(amount: int, hit_position: Vector2 = Vector2.ZERO) -> void:
	if is_dead or amount <= 0:
		return

	current_health -= amount
	_trigger_hit_flash()

	# Recuo físico do impacto (knockback)
	if hit_position != Vector2.ZERO:
		var knock_dir: float = signf(global_position.x - hit_position.x)
		if is_zero_approx(knock_dir):
			knock_dir = -float(facing)
		velocity.x += knock_dir * 60.0

	if current_health <= 0:
		_die()


func _trigger_hit_flash() -> void:
	if sprite == null:
		return

	if _hit_flash_tween != null and _hit_flash_tween.is_valid():
		_hit_flash_tween.kill()

	_hit_flash_tween = create_tween()
	# Flash branco/carmesim rápido
	sprite.modulate = Color(2.0, 0.4, 0.4, 1.0)
	_hit_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.16).set_trans(Tween.TRANS_SINE)


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector2.ZERO

	if attack_area != null:
		attack_area.set_deferred("monitoring", false)

	# Desativa colisão física para permitir passagem
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)

	died.emit()
	EventBus.entity_died.emit(self)

	# Animação de dissolução da presença sombria do chefe
	var death_tween := create_tween()
	death_tween.tween_property(sprite, "modulate", Color(0.2, 0.05, 0.05, 0.8), 0.5)
	death_tween.tween_property(sprite, "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	death_tween.tween_callback(queue_free)
