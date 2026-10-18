## ============================================================================
## ENTIDADE / CHEFE: Tharagon (O Flagelo da Catedral - Boss Terraria-Style)
## ============================================================================
## RESPONSABILIDADE:
## - Controla o chefe colossal Tharagon na cena Main.
## - Batalha aérea no estilo de chefes icônicos de Terraria (Eye of Cthulhu / Skeletron):
##     * Voo e levitação livre no ar (sem gravidade no combate).
##     * Inclinação dinâmica do corpo na direção do voo (tilt).
##     * Fase 1: Voo orbital acima do jogador disparando rajadas de Orbes Amaldiçoadas.
##     * Fase 2: Telegrafia (aviso com rugido/tremor) + Investidas supersônicas rasantes (Charges).
##     * Fase 3 (Enfurecido < 50% HP): Velocidade extrema, rajadas em leque quíntuplo e investidas quádruplas.
## - Suporta dano de espada, flecha e magias de Pierro, com hit-flash e barra de chefe.
## ============================================================================
class_name Tharagon
extends CharacterBody2D

signal health_changed(current: int, max_val: int)
signal died

enum BossState {
	HOVER,          # Voando e orbitando acima do jogador, disparando projéteis
	PREPARE_CHARGE, # Pausa no ar, tremor/rugido telegrafando investida
	CHARGE,         # Investida em alta velocidade rasando o jogador
	RECOVER,        # Breve desaceleração após a investida
	DEAD            # Derrotado, dissolução etérea
}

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
			if current_health <= 0 and current_state != BossState.DEAD:
				_die()

## Dano de colisão direta com o corpo do chefe.
@export var contact_damage: int = 20

## Velocidade de voo e perseguição no estado de órbita (pixels/segundo).
@export var hover_speed: float = 240.0

## Velocidade da investida supersônica (estilo Terraria).
@export var charge_speed: float = 720.0

## Cena do projétil de magia amaldiçoada.
@export var projectile_scene: PackedScene = preload("res://scenes/entities/cursed_orb.tscn")


# =============================================================================
# REFERÊNCIAS INTERNAS
# =============================================================================
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var contact_area: Area2D = get_node_or_null("ContactArea")

var current_state: BossState = BossState.HOVER
var facing: int = -1

var _player: Node2D = null
var _state_timer: float = 0.0
var _shoot_timer: float = 0.0
var _shoot_cooldown: float = 1.6
var _charge_count: int = 0
var _max_charges_in_burst: int = 2
var _charge_direction: Vector2 = Vector2.ZERO
var _hover_side: float = 1.0
var _hover_time: float = 0.0
var _is_enraged: bool = false
var _hit_flash_tween: Tween = null
var _original_sprite_pos: Vector2 = Vector2.ZERO


# =============================================================================
# CICLO DE VIDA
# =============================================================================
func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	current_health = max_health
	if sprite != null:
		_original_sprite_pos = sprite.position

	_find_player()

	if contact_area != null:
		contact_area.body_entered.connect(_on_contact_area_body_entered)


func _physics_process(delta: float) -> void:
	if current_state == BossState.DEAD:
		rotation = lerp_angle(rotation, 0.0, delta * 3.0)
		move_and_slide()
		return

	if _player == null or not is_instance_valid(_player):
		_find_player()
		velocity = velocity.move_toward(Vector2.ZERO, 200.0 * delta)
		move_and_slide()
		return

	# Verifica se entrou no modo Enfurecido (< 50% HP)
	if not _is_enraged and float(current_health) <= float(max_health) * 0.5:
		_enter_enraged_mode()

	_hover_time += delta

	match current_state:
		BossState.HOVER:
			_process_hover_state(delta)
		BossState.PREPARE_CHARGE:
			_process_prepare_charge_state(delta)
		BossState.CHARGE:
			_process_charge_state(delta)
		BossState.RECOVER:
			_process_recover_state(delta)

	move_and_slide()


# =============================================================================
# MÁQUINA DE ESTADOS (ESTILO BOSS DE TERRARIA)
# =============================================================================

## ESTADO 1: Voo orbital acima do jogador disparando orbes mágicos
func _process_hover_state(delta: float) -> void:
	_state_timer += delta
	_shoot_timer += delta

	# Posição orbital alvo: flutua entre 220 e 320 px acima e levemente aos lados
	var orbit_y: float = _player.global_position.y - 250.0 + sin(_hover_time * 2.8) * 55.0
	var orbit_x: float = _player.global_position.x + (_hover_side * 280.0) + cos(_hover_time * 1.5) * 60.0
	var target_pos := Vector2(orbit_x, orbit_y)

	# Movimentação inercial suave para a posição alvo
	var dir_to_target: Vector2 = (target_pos - global_position).normalized()
	var dist: float = global_position.distance_to(target_pos)
	var speed_mult: float = 1.4 if _is_enraged else 1.0
	var current_hover_spd: float = hover_speed * speed_mult * clampf(dist / 100.0, 0.3, 2.0)

	velocity = velocity.move_toward(dir_to_target * current_hover_spd, 450.0 * delta)

	# Inclinação suave do corpo acompanhando o deslocamento (tilt)
	var target_tilt: float = clampf(velocity.x * 0.0012, -0.35, 0.35)
	rotation = lerp_angle(rotation, target_tilt, delta * 5.0)

	# Olha na direção do jogador
	facing = 1 if _player.global_position.x > global_position.x else -1
	if sprite != null:
		sprite.flip_h = facing > 0

	# Disparo de projéteis
	var cd_actual: float = _shoot_cooldown * (0.65 if _is_enraged else 1.0)
	if _shoot_timer >= cd_actual:
		_shoot_timer = 0.0
		_fire_cursed_projectiles()

	# Troca de lado orbital periodicamente
	if int(_state_timer) % 3 == 0 and randf() < 0.02:
		_hover_side *= -1.0

	# Transiciona para sequência de investidas (Charge) após 4.5s
	var hover_duration: float = 3.5 if _is_enraged else 5.0
	if _state_timer >= hover_duration:
		_start_prepare_charge()


func _fire_cursed_projectiles() -> void:
	if projectile_scene == null or _player == null:
		return

	var base_dir: Vector2 = (_player.global_position - global_position).normalized()

	if _is_enraged:
		# Modo Enfurecido: leque de 3 a 5 projéteis em arco
		var angles: Array[float] = [-0.35, -0.17, 0.0, 0.17, 0.35]
		for ang in angles:
			var orb := projectile_scene.instantiate() as CursedOrb
			if orb != null:
				orb.owner_boss = self
				orb.global_position = global_position + base_dir * 40.0
				orb.direction = base_dir.rotated(ang)
				get_parent().add_child(orb)
	else:
		# Modo Normal: disparo triplo em leque mais fechado
		var angles: Array[float] = [-0.22, 0.0, 0.22]
		for ang in angles:
			var orb := projectile_scene.instantiate() as CursedOrb
			if orb != null:
				orb.owner_boss = self
				orb.global_position = global_position + base_dir * 40.0
				orb.direction = base_dir.rotated(ang)
				get_parent().add_child(orb)


## ESTADO 2: Telegrafia da investida (Pausa no ar, tremor e brilho de fúria)
func _start_prepare_charge() -> void:
	current_state = BossState.PREPARE_CHARGE
	_state_timer = 0.0
	velocity = Vector2.ZERO
	_charge_count = 0
	_max_charges_in_burst = 3 if _is_enraged else 2

	# Efeito visual de rugido / preparação
	if sprite != null:
		var t := create_tween()
		t.tween_property(sprite, "modulate", Color(2.8, 0.5, 0.5, 1.0), 0.3)
		t.tween_property(sprite, "modulate", Color.WHITE if not _is_enraged else Color(1.3, 0.8, 0.8), 0.3)


func _process_prepare_charge_state(delta: float) -> void:
	_state_timer += delta
	velocity = velocity.move_toward(Vector2.ZERO, 800.0 * delta)

	# Tremor do sprite no ar durante o telegrafo
	if sprite != null:
		sprite.position = _original_sprite_pos + Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0))

	# Vira o corpo na direção em que vai dar o bote
	if _player != null:
		var dir := (_player.global_position - global_position).normalized()
		rotation = lerp_angle(rotation, dir.angle() + (PI if facing < 0 else 0.0), delta * 8.0)

	var telegraph_duration: float = 0.45 if _is_enraged else 0.65
	if _state_timer >= telegraph_duration:
		_execute_charge()


## ESTADO 3: Investida supersônica rasando o jogador
func _execute_charge() -> void:
	current_state = BossState.CHARGE
	_state_timer = 0.0
	_charge_count += 1

	if sprite != null:
		sprite.position = _original_sprite_pos

	var target_dest: Vector2 = _player.global_position if _player != null else global_position + Vector2(facing * 300, 0)
	_charge_direction = (target_dest - global_position).normalized()

	var actual_speed: float = charge_speed * (1.25 if _is_enraged else 1.0)
	velocity = _charge_direction * actual_speed

	# Alinha a rotação na direção exata do rasante
	rotation = _charge_direction.angle() + (PI if facing < 0 else 0.0)


func _process_charge_state(delta: float) -> void:
	_state_timer += delta

	# Mantém a investida constante por 0.7s
	var charge_duration: float = 0.55 if _is_enraged else 0.70
	if _state_timer >= charge_duration:
		_start_recover()


## ESTADO 4: Recuperação e preparação da próxima investida ou retorno ao Hover
func _start_recover() -> void:
	current_state = BossState.RECOVER
	_state_timer = 0.0


func _process_recover_state(delta: float) -> void:
	_state_timer += delta
	# Desacelera a investida
	velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)

	var recover_duration: float = 0.25 if _is_enraged else 0.4
	if _state_timer >= recover_duration:
		# Se ainda houver investidas na sequência do burst (ex: 2ª ou 3ª investida)
		if _charge_count < _max_charges_in_burst:
			_state_timer = 0.0
			current_state = BossState.PREPARE_CHARGE
		else:
			# Retorna ao modo orbital para novo ciclo
			current_state = BossState.HOVER
			_state_timer = 0.0
			_shoot_timer = 0.0


func _enter_enraged_mode() -> void:
	_is_enraged = true
	# Pulso de choque carmesim
	if sprite != null:
		var t := create_tween()
		t.tween_property(sprite, "scale", Vector2(1.15, 1.15), 0.2).set_trans(Tween.TRANS_BACK)
		t.tween_property(sprite, "scale", Vector2.ONE, 0.2)


# =============================================================================
# RECEBIMENTO DE DANO E DANO DE CONTATO
# =============================================================================
func take_damage(amount: int, hit_position: Vector2 = Vector2.ZERO) -> void:
	if current_state == BossState.DEAD or amount <= 0:
		return

	current_health -= amount
	_trigger_hit_flash()

	# Pequeno empurrão no chefe se golpeado durante Hover
	if current_state == BossState.HOVER and hit_position != Vector2.ZERO:
		var push_dir: Vector2 = (global_position - hit_position).normalized()
		velocity += push_dir * 50.0

	if current_health <= 0:
		_die()


func _trigger_hit_flash() -> void:
	if sprite == null:
		return

	if _hit_flash_tween != null and _hit_flash_tween.is_valid():
		_hit_flash_tween.kill()

	_hit_flash_tween = create_tween()
	sprite.modulate = Color(3.0, 0.4, 0.4, 1.0)
	var base_col: Color = Color(1.2, 0.85, 0.85) if _is_enraged else Color.WHITE
	_hit_flash_tween.tween_property(sprite, "modulate", base_col, 0.14)


func _on_contact_area_body_entered(body: Node) -> void:
	if current_state == BossState.DEAD or body == self or body.is_in_group("boss"):
		return

	if body.has_method("take_damage"):
		var dmg: int = int(float(contact_damage) * (1.35 if current_state == BossState.CHARGE else 1.0))
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(dmg, global_position)
		else:
			body.take_damage(dmg)


func _find_player() -> void:
	var found: Node = get_tree().get_first_node_in_group("player")
	if found != null and found is Node2D:
		_player = found as Node2D
		return
	if get_parent() != null:
		var cand: Node = get_parent().find_child("Pierro", true, false)
		if cand == null:
			cand = get_parent().find_child("CharacterBody2D", true, false)
		if cand != null and cand is Node2D:
			_player = cand as Node2D


func _die() -> void:
	if current_state == BossState.DEAD:
		return
	current_state = BossState.DEAD
	velocity = Vector2.ZERO

	if contact_area != null:
		contact_area.set_deferred("monitoring", false)

	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)

	died.emit()
	EventBus.entity_died.emit(self)

	# Efeito de dissolução etérea e desintegração
	var dt := create_tween()
	dt.tween_property(sprite, "modulate", Color(0.15, 0.02, 0.02, 0.8), 0.6)
	dt.tween_property(sprite, "scale", Vector2(1.3, 1.3), 0.4)
	dt.parallel().tween_property(sprite, "modulate:a", 0.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	dt.tween_callback(queue_free)
