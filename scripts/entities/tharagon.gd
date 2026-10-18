## ============================================================================
## ENTIDADE / CHEFE: Tharagon (O Flagelo da Catedral - Boss)
## ============================================================================
## RESPONSABILIDADE:
## - Controla a IA completa, física, movimentação e ataques do chefe colossal Tharagon.
## - Suporta vida máxima de 1000 HP com hit-flash, barra de chefe monumental e vitória.
## - Dano ao encostar desativado: o jogador só toma dano quando atacado ativamente.
## - Modos de Comportamento e Ataques:
##     * DORMANT: Aguarda a chegada de Pierro à arena da catedral.
##     * CHASE: Persegue Pierro pelo chão da arena com gravidade e orientação visual.
##     * ATTACK_AXE: Desfere um golpe colossal com seu machado de duas mãos em arco frontal.
##     * ATTACK_TELEPORT_DASH: Teleporta para frente ou para trás de Pierro e desfere
##       um dash longo e veloz com rastro fantasma carmesim.
##     * ATTACK_LIGHTNING_VERTICAL: Invoca uma coluna de raio vertical dos céus
##       na coordenada de Pierro (usando a animação raio_vertical).
##     * ATTACK_LIGHTNING_WAVE: Dispara uma onda horizontal cortante de relâmpagos (raio 1)
##       rente ao chão em direção ao jogador.
##     * ATTACK_LIGHTNING_BURST: Invoca uma detonação elétrica em área (raio 2) sob
##       os pés do protagonista com aviso de solo e explosão violenta.
## ============================================================================
class_name Tharagon
extends CharacterBody2D

signal health_changed(current: int, max_val: int)
signal died

# =============================================================================
# ENUM DE ESTADOS DA IA
# =============================================================================
enum State {
	DORMANT,
	CHASE,
	ATTACK_AXE,
	ATTACK_TELEPORT_DASH,
	ATTACK_LIGHTNING_VERTICAL,
	ATTACK_LIGHTNING_WAVE,
	ATTACK_LIGHTNING_BURST,
	DEAD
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
			if current_health <= 0 and not _is_dead:
				_die()

## Dano ao apenas encostar no cubo do chefe (desativado: dano somente em ataques ativos).
@export var contact_damage: int = 0

# =============================================================================
# MOVIMENTAÇÃO E PARÂMETROS DE COMBATE
# =============================================================================
@export_group("Movimentação e Combate")
## Velocidade de caminhada horizontal durante perseguição.
@export var walk_speed: float = 140.0

## Dano do golpe do machado colossal.
@export var axe_damage: int = 30

## Quantidade de teletransportes e dashes longos no ataque de investida.
@export var teleport_dash_count: int = 3

## Velocidade do dash longo.
@export var dash_speed: float = 1100.0

## Dano do impacto do dash longo no jogador.
@export var dash_damage: int = 25

## Dano do raio mágico vertical (raio_vertical).
@export var lightning_vertical_damage: int = 35

## Dano da onda horizontal de relâmpagos (raio 1).
@export var lightning_wave_damage: int = 28

## Dano da detonação elétrica em área (raio 2).
@export var lightning_burst_damage: int = 30

## Intervalo mínimo entre ataques (segundos).
@export var attack_interval_min: float = 1.8

## Intervalo máximo entre ataques (segundos).
@export var attack_interval_max: float = 2.8

## Posição X mínima na arena a partir da qual o chefe é ativado.
@export var arena_activation_x: float = -200.0

## Cenas dos 3 ataques de raios
@export var lightning_vertical_scene: PackedScene = preload("res://scenes/entities/tharagon_lightning.tscn")
@export var lightning_wave_scene: PackedScene = preload("res://scenes/entities/tharagon_lightning_wave.tscn")
@export var lightning_burst_scene: PackedScene = preload("res://scenes/entities/tharagon_lightning_burst.tscn")

# =============================================================================
# REFERÊNCIAS INTERNAS
# =============================================================================
@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var contact_area: Area2D = get_node_or_null("ContactArea")
@onready var axe_hitbox: Area2D = get_node_or_null("AxeHitbox")

var current_state: State = State.DORMANT
var facing: int = 1
var player: CharacterBody2D = null

var _is_dead: bool = false
var _is_dashing: bool = false
var _hit_flash_tween: Tween = null
var _attack_timer: float = 2.5
var _walk_time: float = 0.0
var _last_attack: State = State.DORMANT
var _axe_hit_bodies: Array[Node] = []
var _dash_hit_bodies: Array[Node] = []


# =============================================================================
# CICLO DE VIDA
# =============================================================================
func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	current_health = max_health

	if anim_sprite != null:
		anim_sprite.play(&"idle")

	if contact_area != null:
		contact_area.body_entered.connect(_on_contact_area_body_entered)

	if axe_hitbox != null:
		axe_hitbox.monitoring = false
		axe_hitbox.monitorable = false
		axe_hitbox.body_entered.connect(_on_axe_hit_body)

	EventBus.entity_died.connect(_on_any_entity_died)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	_ensure_player_reference()

	match current_state:
		State.DORMANT:
			_process_dormant(delta)
		State.CHASE:
			_process_chase(delta)
		State.ATTACK_AXE, State.ATTACK_TELEPORT_DASH, State.ATTACK_LIGHTNING_VERTICAL, State.ATTACK_LIGHTNING_WAVE, State.ATTACK_LIGHTNING_BURST:
			# Movimentação e lógica de impacto gerenciadas pelas rotinas assíncronas dedicadas
			pass


func _ensure_player_reference() -> void:
	if player != null and is_instance_valid(player):
		return
	var found := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if found != null:
		player = found
	elif get_parent() != null:
		player = get_parent().get_node_or_null("Pierro") as CharacterBody2D


# =============================================================================
# PROCESSAMENTO DE ESTADOS: DORMANT E CHASE
# =============================================================================
func _process_dormant(delta: float) -> void:
	if not is_on_floor():
		velocity.y += ProjectSettings.get_setting("physics/2d/default_gravity", 980.0) * delta
	else:
		velocity.y = 0.0
	velocity.x = 0.0
	move_and_slide()

	if player != null and is_instance_valid(player):
		var is_alive: bool = true
		if "is_alive" in player:
			is_alive = player.is_alive()
		if is_alive and player.global_position.x >= arena_activation_x:
			current_state = State.CHASE
			_update_facing()
			_reset_attack_timer()


func _process_chase(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		current_state = State.DORMANT
		return
	if "is_alive" in player and not player.is_alive():
		current_state = State.DORMANT
		velocity = Vector2.ZERO
		return

	_update_facing()

	# Caminhada horizontal
	var target_vx: float = facing * walk_speed
	velocity.x = move_toward(velocity.x, target_vx, 600.0 * delta)

	# Gravidade
	if not is_on_floor():
		velocity.y += ProjectSettings.get_setting("physics/2d/default_gravity", 980.0) * delta
	else:
		velocity.y = 0.0

	_walk_time += delta
	if anim_sprite != null and anim_sprite.animation != &"idle":
		anim_sprite.play(&"idle")

	move_and_slide()

	# Ataque imediato de machado se estiver bem próximo
	var dist_x: float = absf(player.global_position.x - global_position.x)
	var dist_y: float = absf(player.global_position.y - global_position.y)
	if dist_x < 220.0 and dist_y < 160.0 and _attack_timer <= 0.8:
		_execute_axe_attack()
		return

	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_select_and_launch_attack()


func _update_facing() -> void:
	if player == null or not is_instance_valid(player):
		return
	facing = 1 if player.global_position.x > global_position.x else -1
	if anim_sprite != null:
		anim_sprite.flip_h = (facing < 0)
	if axe_hitbox != null:
		axe_hitbox.position.x = facing * 140.0


func _reset_attack_timer() -> void:
	_attack_timer = randf_range(attack_interval_min, attack_interval_max)


# =============================================================================
# SELEÇÃO DE ATAQUES (5 ATAQUES TÁTICOS)
# =============================================================================
func _select_and_launch_attack() -> void:
	if _is_dead or player == null or not is_instance_valid(player):
		return

	var dist_x: float = absf(player.global_position.x - global_position.x)

	# Pool com os 5 ataques
	var pool: Array[State] = [
		State.ATTACK_AXE,
		State.ATTACK_TELEPORT_DASH,
		State.ATTACK_LIGHTNING_VERTICAL,
		State.ATTACK_LIGHTNING_WAVE,
		State.ATTACK_LIGHTNING_BURST
	]

	# Evita repetir o mesmo ataque anterior
	var filtered: Array[State] = pool.filter(func(a: State) -> bool: return a != _last_attack)
	if filtered.is_empty():
		filtered = pool

	var chosen: State = filtered.pick_random()

	# Prioriza machado em corpo a corpo
	if dist_x < 220.0 and _last_attack != State.ATTACK_AXE:
		chosen = State.ATTACK_AXE

	_last_attack = chosen

	match chosen:
		State.ATTACK_AXE:
			_execute_axe_attack()
		State.ATTACK_TELEPORT_DASH:
			_execute_teleport_dash_attack()
		State.ATTACK_LIGHTNING_VERTICAL:
			_execute_lightning_vertical_attack()
		State.ATTACK_LIGHTNING_WAVE:
			_execute_lightning_wave_attack()
		State.ATTACK_LIGHTNING_BURST:
			_execute_lightning_burst_attack()


# =============================================================================
# ATAQUE 1: GOLPE DO MACHADO COLOSSAL (ANIMAÇÃO AXE)
# =============================================================================
func _execute_axe_attack() -> void:
	current_state = State.ATTACK_AXE
	velocity = Vector2.ZERO
	_update_facing()

	if anim_sprite == null:
		_end_attack()
		return

	_axe_hit_bodies.clear()

	# 1. Preparação (windup) - ergue o machado (axe frame 0)
	anim_sprite.play(&"axe")
	anim_sprite.frame = 0
	anim_sprite.pause()

	var tw_windup := create_tween()
	tw_windup.tween_property(anim_sprite, "modulate", Color(2.5, 0.4, 0.4, 1.0), 0.35)
	tw_windup.parallel().tween_property(anim_sprite, "position:y", -14.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw_windup.finished
	if _is_dead:
		return

	anim_sprite.modulate = Color.WHITE

	# 2. Golpe descendente violento (axe frame 1) com avanço frontal
	anim_sprite.frame = 1
	var tw_strike := create_tween()
	tw_strike.tween_property(anim_sprite, "position:y", 0.0, 0.12).set_trans(Tween.TRANS_QUAD)

	if axe_hitbox != null:
		axe_hitbox.monitoring = true

	var slash_time: float = 0.30
	while slash_time > 0.0 and not _is_dead:
		var frame_dt: float = get_physics_process_delta_time()
		velocity.x = facing * 320.0
		move_and_slide()

		if axe_hitbox != null:
			for b in axe_hitbox.get_overlapping_bodies():
				_on_axe_hit_body(b)

		if player != null and is_instance_valid(player) and player not in _axe_hit_bodies:
			var dx: float = (player.global_position.x - global_position.x) * facing
			var dy: float = absf(player.global_position.y - global_position.y)
			if dx >= 20.0 and dx <= 320.0 and dy <= 160.0:
				_on_axe_hit_body(player)

		slash_time -= frame_dt
		await get_tree().physics_frame

	velocity.x = 0.0
	if axe_hitbox != null:
		axe_hitbox.monitoring = false

	if _is_dead:
		return

	# Pausa de recuperação
	await get_tree().create_timer(0.35).timeout
	if not _is_dead:
		anim_sprite.play(&"idle")
		_end_attack()


func _on_axe_hit_body(body: Node) -> void:
	if current_state != State.ATTACK_AXE or _is_dead or body == self or body.is_in_group("boss") or body in _axe_hit_bodies:
		return

	_axe_hit_bodies.append(body)

	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(axe_damage, global_position)
		else:
			body.take_damage(axe_damage)


# =============================================================================
# ATAQUE 2: TELEPORTE + DASH LONGO
# =============================================================================
func _execute_teleport_dash_attack() -> void:
	current_state = State.ATTACK_TELEPORT_DASH
	velocity = Vector2.ZERO

	var last_side: float = -1.0

	for _dash_i in range(teleport_dash_count):
		if _is_dead or player == null or not is_instance_valid(player):
			break

		# 1. Desaparece com fade
		var tw_out := create_tween()
		if anim_sprite != null:
			tw_out.tween_property(anim_sprite, "modulate:a", 0.0, 0.10).set_trans(Tween.TRANS_QUAD)
		await tw_out.finished
		if _is_dead:
			break

		# 2. Alterna entre frente e trás
		var side: float = -last_side
		last_side = side

		var dist: float = randf_range(340.0, 420.0)
		var target_x: float = player.global_position.x + (side * dist)
		target_x = clampf(target_x, arena_activation_x + 80.0, 1720.0)
		var target_y: float = player.global_position.y

		global_position = Vector2(target_x, target_y)
		velocity = Vector2.ZERO

		# 3. Reaparece
		var tw_in := create_tween()
		if anim_sprite != null:
			anim_sprite.play(&"idle")
			tw_in.tween_property(anim_sprite, "modulate:a", 1.0, 0.10).set_trans(Tween.TRANS_QUAD)
		await tw_in.finished
		if _is_dead:
			break

		_update_facing()

		# 4. Telégrafo de brilho rubro
		var tw_telegraph := create_tween()
		if anim_sprite != null:
			anim_sprite.modulate = Color(3.5, 0.25, 0.25, 1.0)
			tw_telegraph.tween_property(anim_sprite, "modulate", Color.WHITE, 0.22)
		await tw_telegraph.finished
		if _is_dead or player == null or not is_instance_valid(player):
			break

		# 5. Executa Dash Longo
		var dash_dir: Vector2 = (player.global_position - global_position).normalized()
		if dash_dir.length_squared() < 0.01:
			dash_dir = Vector2(facing, 0.0)

		_dash_hit_bodies.clear()
		_is_dashing = true

		var dash_duration: float = 0.55
		var ghost_timer: float = 0.0

		while dash_duration > 0.0 and not _is_dead:
			var frame_delta: float = get_physics_process_delta_time()
			velocity = dash_dir * dash_speed
			move_and_slide()

			ghost_timer += frame_delta
			if ghost_timer >= 0.035:
				ghost_timer = 0.0
				_spawn_ghost_afterimage()

			if player != null and is_instance_valid(player) and player not in _dash_hit_bodies:
				if global_position.distance_to(player.global_position) <= 170.0:
					_on_dash_hit_body(player)

			if contact_area != null:
				for b in contact_area.get_overlapping_bodies():
					_on_dash_hit_body(b)

			if is_on_wall():
				break

			dash_duration -= frame_delta
			await get_tree().physics_frame

		_is_dashing = false
		velocity = Vector2.ZERO

		await get_tree().create_timer(0.20).timeout

	velocity = Vector2.ZERO
	await get_tree().create_timer(0.35).timeout
	if not _is_dead:
		_end_attack()


func _on_dash_hit_body(body: Node) -> void:
	if not _is_dashing or _is_dead or body == self or body.is_in_group("boss") or body in _dash_hit_bodies:
		return

	_dash_hit_bodies.append(body)

	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(dash_damage, global_position)
		else:
			body.take_damage(dash_damage)


func _spawn_ghost_afterimage() -> void:
	if anim_sprite == null or get_parent() == null or anim_sprite.sprite_frames == null:
		return
	var tex := anim_sprite.sprite_frames.get_frame_texture(anim_sprite.animation, anim_sprite.frame)
	if tex == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = tex
	ghost.global_position = anim_sprite.global_position
	ghost.scale = anim_sprite.scale
	ghost.flip_h = anim_sprite.flip_h
	ghost.modulate = Color(1.8, 0.2, 0.35, 0.6)
	ghost.z_index = z_index - 1
	get_parent().add_child(ghost)

	var gtw := ghost.create_tween()
	gtw.tween_property(ghost, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_QUAD)
	gtw.tween_callback(ghost.queue_free)


# =============================================================================
# ATAQUE 3: MAGIA DE RAIO VERTICAL (RAIO_VERTICAL)
# =============================================================================
func _execute_lightning_vertical_attack() -> void:
	current_state = State.ATTACK_LIGHTNING_VERTICAL
	velocity = Vector2.ZERO
	_update_facing()

	if player == null or not is_instance_valid(player):
		_end_attack()
		return

	if anim_sprite != null:
		anim_sprite.play(&"spells")
		anim_sprite.modulate = Color(1.9, 0.4, 2.3, 1.0)

	var strike_x: float = player.global_position.x

	if lightning_vertical_scene != null and get_parent() != null:
		var lightning_inst := lightning_vertical_scene.instantiate() as Node2D
		if lightning_inst != null:
			if "damage" in lightning_inst:
				lightning_inst.damage = lightning_vertical_damage
			lightning_inst.global_position = Vector2(strike_x, 0.0)
			get_parent().add_child(lightning_inst)

	await get_tree().create_timer(0.95).timeout

	if anim_sprite != null:
		anim_sprite.modulate = Color.WHITE
		anim_sprite.play(&"idle")

	if not _is_dead:
		_end_attack()


# =============================================================================
# ATAQUE 4: ONDA HORIZONTAL DE RELÂMPAGO (RAIO 1)
# =============================================================================
func _execute_lightning_wave_attack() -> void:
	current_state = State.ATTACK_LIGHTNING_WAVE
	velocity = Vector2.ZERO
	_update_facing()

	if anim_sprite != null:
		anim_sprite.play(&"spells")
		anim_sprite.modulate = Color(0.5, 1.8, 2.5, 1.0)

	# Breve canalização anunciando o disparo frontal
	await get_tree().create_timer(0.35).timeout
	if _is_dead:
		return

	# Invoca a onda horizontal de raio 1
	if lightning_wave_scene != null and get_parent() != null:
		var wave_inst := lightning_wave_scene.instantiate() as Node2D
		if wave_inst != null:
			if "facing" in wave_inst:
				wave_inst.facing = facing
			if "damage" in wave_inst:
				wave_inst.damage = lightning_wave_damage
			# Posição frontal rente ao solo
			wave_inst.global_position = global_position + Vector2(facing * 90.0, 50.0)
			get_parent().add_child(wave_inst)

	await get_tree().create_timer(0.65).timeout

	if anim_sprite != null:
		anim_sprite.modulate = Color.WHITE
		anim_sprite.play(&"idle")

	if not _is_dead:
		_end_attack()


# =============================================================================
# ATAQUE 5: DETONAÇÃO ELÉTRICA EM ÁREA (RAIO 2)
# =============================================================================
func _execute_lightning_burst_attack() -> void:
	current_state = State.ATTACK_LIGHTNING_BURST
	velocity = Vector2.ZERO
	_update_facing()

	if player == null or not is_instance_valid(player):
		_end_attack()
		return

	if anim_sprite != null:
		anim_sprite.play(&"spells")
		anim_sprite.modulate = Color(2.4, 1.9, 0.4, 1.0)

	# Canalização
	await get_tree().create_timer(0.30).timeout
	if _is_dead or player == null or not is_instance_valid(player):
		return

	# Invoca a erupção do raio 2 diretamente na coordenada do jogador
	var target_pos: Vector2 = player.global_position + Vector2(0.0, 20.0)

	if lightning_burst_scene != null and get_parent() != null:
		var burst_inst := lightning_burst_scene.instantiate() as Node2D
		if burst_inst != null:
			if "damage" in burst_inst:
				burst_inst.damage = lightning_burst_damage
			burst_inst.global_position = target_pos
			get_parent().add_child(burst_inst)

	await get_tree().create_timer(0.75).timeout

	if anim_sprite != null:
		anim_sprite.modulate = Color.WHITE
		anim_sprite.play(&"idle")

	if not _is_dead:
		_end_attack()


# =============================================================================
# CONCLUSÃO DE ATAQUES E RETORNO AO ESTADO CHASE
# =============================================================================
func _end_attack() -> void:
	if _is_dead:
		return
	_reset_attack_timer()
	current_state = State.CHASE
	if anim_sprite != null:
		anim_sprite.play(&"idle")


# =============================================================================
# RECEBIMENTO DE DANO E DANO DE CONTATO
# =============================================================================
func take_damage(amount: int, _hit_position: Vector2 = Vector2.ZERO) -> void:
	if _is_dead or amount <= 0:
		return

	current_health -= amount
	_trigger_hit_flash()

	if current_state == State.DORMANT and not _is_dead:
		current_state = State.CHASE
		_reset_attack_timer()

	if current_health <= 0:
		_die()


func _trigger_hit_flash() -> void:
	if anim_sprite == null:
		return

	if _hit_flash_tween != null and _hit_flash_tween.is_valid():
		_hit_flash_tween.kill()

	_hit_flash_tween = create_tween()
	anim_sprite.modulate = Color(3.0, 0.4, 0.4, 1.0)
	_hit_flash_tween.tween_property(anim_sprite, "modulate", Color.WHITE, 0.15)


func _on_contact_area_body_entered(body: Node) -> void:
	if not _is_dashing or _is_dead or body == self or body.is_in_group("boss"):
		return
	_on_dash_hit_body(body)


func _on_any_entity_died(entity: Node) -> void:
	if entity == player:
		_is_dashing = false
		velocity = Vector2.ZERO
		current_state = State.DORMANT
		if anim_sprite != null:
			anim_sprite.play(&"idle")


func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	current_state = State.DEAD
	velocity = Vector2.ZERO

	if contact_area != null:
		contact_area.set_deferred("monitoring", false)
	if axe_hitbox != null:
		axe_hitbox.set_deferred("monitoring", false)

	set_collision_layer_value(1, false)
	set_collision_layer_value(3, false)
	set_collision_mask_value(1, false)
	set_collision_mask_value(2, false)

	died.emit()
	EventBus.entity_died.emit(self)
	if GameManager != null:
		GameManager.end_game(true)

	var dt := create_tween()
	if anim_sprite != null:
		dt.tween_property(anim_sprite, "modulate:a", 0.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	dt.tween_callback(queue_free)
