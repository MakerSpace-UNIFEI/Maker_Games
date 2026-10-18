## ============================================================================
## ENTIDADE / CHEFE: Tharagon (O Flagelo da Catedral - Boss)
## ============================================================================
## RESPONSABILIDADE:
## - Controla a IA completa, física, movimentação e ataques do chefe Tharagon.
## - Suporta vida máxima de 1000 HP com hit-flash, barra de chefe monumental e vitória.
## - Dano ao encostar desativado: o jogador só toma dano quando atacado ativamente.
## - Modos de Comportamento:
##     * DORMANT: Aguarda a chegada de Pierro à arena da catedral.
##     * CHASE: Persegue Pierro pelo chão da arena com gravidade e orientação visual.
##     * ATTACK_SWORD: Surge uma espada espectral gigante que avança e executa um
##       golpe cortante em frente.
##     * ATTACK_TELEPORT_DASH: Teleporta para frente ou para trás do personagem principal
##       e desfere um dash longo e veloz atravessando o jogador.
##     * ATTACK_LIGHTNING: Magia que invoca um raio vertical de cima para baixo na
##       coordenada X de Pierro (com telégrafo e dano caso não desvie).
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
	ATTACK_SWORD,
	ATTACK_TELEPORT_DASH,
	ATTACK_LIGHTNING,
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

## Dano ao apenas encostar no cubo do chefe (removido a pedido do usuário).
@export var contact_damage: int = 0

# =============================================================================
# MOVIMENTAÇÃO E PARÂMETROS DE COMBATE
# =============================================================================
@export_group("Movimentação e Combate")
## Velocidade de caminhada horizontal durante perseguição.
@export var walk_speed: float = 140.0

## Dano do golpe cortante da espada espectral.
@export var sword_damage: int = 25

## Quantidade de telepartes e dashes longos no ataque de dash.
@export var teleport_dash_count: int = 3

## Velocidade do dash longo.
@export var dash_speed: float = 1100.0

## Dano do impacto do dash longo no jogador.
@export var dash_damage: int = 25

## Dano do impacto do raio mágico vertical.
@export var lightning_damage: int = 35

## Intervalo mínimo entre ataques (segundos).
@export var attack_interval_min: float = 2.0

## Intervalo máximo entre ataques (segundos).
@export var attack_interval_max: float = 3.2

## Posição X mínima na arena a partir da qual o chefe é ativado.
@export var arena_activation_x: float = -200.0

## Cena do ataque de raio vertical.
@export var lightning_scene: PackedScene = preload("res://scenes/entities/tharagon_lightning.tscn")

# =============================================================================
# REFERÊNCIAS INTERNAS
# =============================================================================
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var contact_area: Area2D = get_node_or_null("ContactArea")
@onready var sword_pivot: Node2D = get_node_or_null("SwordPivot")
@onready var boss_sword: Node2D = get_node_or_null("SwordPivot/BossSword")
@onready var sword_hitbox: Area2D = get_node_or_null("SwordPivot/BossSword/Sprite2D/SwordHitbox")

var current_state: State = State.DORMANT
var facing: int = 1
var player: CharacterBody2D = null

var _is_dead: bool = false
var _is_dashing: bool = false
var _hit_flash_tween: Tween = null
var _attack_timer: float = 2.5
var _walk_time: float = 0.0
var _last_attack: State = State.DORMANT
var _sword_hit_bodies: Array[Node] = []
var _dash_hit_bodies: Array[Node] = []


# =============================================================================
# CICLO DE VIDA
# =============================================================================
func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	current_health = max_health

	if contact_area != null:
		contact_area.body_entered.connect(_on_contact_area_body_entered)

	if sword_hitbox != null:
		sword_hitbox.monitoring = false
		sword_hitbox.monitorable = false
		sword_hitbox.body_entered.connect(_on_sword_hit_body)

	if boss_sword != null:
		boss_sword.visible = false

	# Sintoniza morte de entidades no EventBus para pausar caso Pierro morra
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
		State.ATTACK_SWORD, State.ATTACK_TELEPORT_DASH, State.ATTACK_LIGHTNING:
			# Movimentação e lógica de acerto gerenciadas pelas rotinas assíncronas de ataque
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
	# Aplica gravidade para firmar na posição inicial
	if not is_on_floor():
		velocity.y += ProjectSettings.get_setting("physics/2d/default_gravity", 980.0) * delta
	else:
		velocity.y = 0.0
	velocity.x = 0.0
	move_and_slide()

	# Ativa combate se Pierro entrar na arena e estiver vivo
	if player != null and is_instance_valid(player):
		var is_alive: bool = true
		if "is_alive" in player:
			is_alive = player.is_alive()
		if is_alive and player.global_position.x >= arena_activation_x:
			current_state = State.CHASE
			facing = 1 if player.global_position.x > global_position.x else -1
			if sprite != null:
				sprite.flip_h = (facing < 0)
			if sword_pivot != null:
				sword_pivot.scale.x = facing
				sword_pivot.position = Vector2(facing * 50.0, -10.0)
			_reset_attack_timer()


func _process_chase(delta: float) -> void:
	# Checa se o jogador ainda está vivo
	if player == null or not is_instance_valid(player):
		current_state = State.DORMANT
		return
	if "is_alive" in player and not player.is_alive():
		current_state = State.DORMANT
		velocity = Vector2.ZERO
		return

	# Atualiza orientação para encarar Pierro
	facing = 1 if player.global_position.x > global_position.x else -1
	if sprite != null:
		sprite.flip_h = (facing < 0)
	if sword_pivot != null:
		sword_pivot.scale.x = facing
		sword_pivot.position = Vector2(facing * 50.0, -10.0)

	# Movimento horizontal em direção ao jogador
	var target_vx: float = facing * walk_speed
	velocity.x = move_toward(velocity.x, target_vx, 600.0 * delta)

	# Gravidade
	if not is_on_floor():
		velocity.y += ProjectSettings.get_setting("physics/2d/default_gravity", 980.0) * delta
	else:
		velocity.y = 0.0

	# Leve oscilação visual durante a caminhada
	_walk_time += delta
	if sprite != null:
		sprite.rotation = sin(_walk_time * 7.0) * 0.035

	move_and_slide()

	# Ataque imediato caso esteja bem próximo em corpo a corpo
	var dist_x: float = absf(player.global_position.x - global_position.x)
	var dist_y: float = absf(player.global_position.y - global_position.y)
	if dist_x < 180.0 and dist_y < 130.0 and _attack_timer <= 0.8:
		_execute_sword_attack()
		return

	# Temporizador de seleção de ataques
	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_select_and_launch_attack()


func _reset_attack_timer() -> void:
	_attack_timer = randf_range(attack_interval_min, attack_interval_max)


# =============================================================================
# SELEÇÃO DE ATAQUES
# =============================================================================
func _select_and_launch_attack() -> void:
	if _is_dead or player == null or not is_instance_valid(player):
		return

	var dist_x: float = absf(player.global_position.x - global_position.x)

	# Pool com os 3 ataques requisitados
	var pool: Array[State] = [
		State.ATTACK_SWORD,
		State.ATTACK_TELEPORT_DASH,
		State.ATTACK_LIGHTNING
	]

	# Evita repetir o mesmo ataque imediatamente anterior para variedade máxima
	var filtered: Array[State] = pool.filter(func(a: State) -> bool: return a != _last_attack)
	if filtered.is_empty():
		filtered = pool

	var chosen: State = filtered.pick_random()

	# Prioriza a espada se estiver muito perto
	if dist_x < 190.0 and _last_attack != State.ATTACK_SWORD:
		chosen = State.ATTACK_SWORD

	_last_attack = chosen

	match chosen:
		State.ATTACK_SWORD:
			_execute_sword_attack()
		State.ATTACK_TELEPORT_DASH:
			_execute_teleport_dash_attack()
		State.ATTACK_LIGHTNING:
			_execute_lightning_attack()


# =============================================================================
# ATAQUE 1: ESPADA ESPECTRAL QUE SURGE E ATACA EM FRENTE
# =============================================================================
func _execute_sword_attack() -> void:
	current_state = State.ATTACK_SWORD
	velocity = Vector2.ZERO
	if sprite != null:
		sprite.rotation = 0.0

	# Atualiza mira e orientação
	if player != null and is_instance_valid(player):
		facing = 1 if player.global_position.x > global_position.x else -1
		if sprite != null:
			sprite.flip_h = (facing < 0)
		if sword_pivot != null:
			sword_pivot.scale.x = facing
			sword_pivot.position = Vector2(facing * 50.0, -10.0)

	if boss_sword == null:
		_end_attack()
		return

	# 1. Surgimento da espada espectral (materialização)
	boss_sword.visible = true
	boss_sword.modulate.a = 0.0
	boss_sword.scale = Vector2(0.2, 0.2)
	boss_sword.rotation_degrees = -70.0

	var tw_appear := create_tween()
	tw_appear.parallel().tween_property(boss_sword, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD)
	tw_appear.parallel().tween_property(boss_sword, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw_appear.finished
	if _is_dead:
		return

	# 2. Breve recuo / preparação da lâmina
	var tw_windup := create_tween()
	tw_windup.tween_property(boss_sword, "rotation_degrees", -90.0, 0.12)
	await tw_windup.finished
	if _is_dead:
		return

	# 3. Golpe cortante rápido em frente (Slash) com avanço frontal
	_sword_hit_bodies.clear()
	if sword_hitbox != null:
		sword_hitbox.monitoring = false

	var slash_time: float = 0.28
	var tw_slash := create_tween()
	tw_slash.tween_property(boss_sword, "rotation_degrees", 120.0, slash_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

	# A cada frame físico do corte, aplica velocidade e checa acerto APENAS quando a lâmina desce no arco frontal
	while slash_time > 0.0 and not _is_dead:
		var frame_dt: float = get_physics_process_delta_time()
		velocity.x = facing * 240.0
		move_and_slide()

		# O dano só é ativado quando a espada de fato desce na direção do jogador (rotation_degrees >= 35.0)
		if boss_sword != null and boss_sword.rotation_degrees >= 35.0:
			if sword_hitbox != null:
				sword_hitbox.monitoring = true
				for b in sword_hitbox.get_overlapping_bodies():
					_on_sword_hit_body(b)

			# Checagem direta de impacto quando a lâmina atinge o plano do jogador
			if player != null and is_instance_valid(player) and player not in _sword_hit_bodies:
				var dx: float = (player.global_position.x - global_position.x) * facing
				var dy: float = absf(player.global_position.y - global_position.y)
				if dx >= 20.0 and dx <= 280.0 and dy <= 130.0:
					_on_sword_hit_body(player)
		else:
			if sword_hitbox != null:
				sword_hitbox.monitoring = false

		slash_time -= frame_dt
		await get_tree().physics_frame

	velocity.x = 0.0
	if sword_hitbox != null:
		sword_hitbox.monitoring = false

	if _is_dead:
		return

	# 4. Desvanecimento e ocultação da espada
	var tw_fade := create_tween()
	tw_fade.parallel().tween_property(boss_sword, "modulate:a", 0.0, 0.15).set_trans(Tween.TRANS_QUAD)
	tw_fade.parallel().tween_property(boss_sword, "scale", Vector2(0.3, 0.3), 0.15)
	await tw_fade.finished

	boss_sword.visible = false
	boss_sword.scale = Vector2.ONE
	boss_sword.rotation_degrees = 0.0

	# Pausa de recuperação
	await get_tree().create_timer(0.25).timeout
	if not _is_dead:
		_end_attack()


func _on_sword_hit_body(body: Node) -> void:
	if current_state != State.ATTACK_SWORD or _is_dead or body == self or body.is_in_group("boss") or body in _sword_hit_bodies:
		return
	# Garante que o dano só saia quando a espada tiver descido no arco de corte (não instantâneo)
	if boss_sword == null or boss_sword.rotation_degrees < 35.0:
		return

	_sword_hit_bodies.append(body)

	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(sword_damage, global_position)
		else:
			body.take_damage(sword_damage)


# =============================================================================
# ATAQUE 2: TELEPORTE (FRENTE / ATRÁS DO JOGADOR) + DASH LONGO
# =============================================================================
func _execute_teleport_dash_attack() -> void:
	current_state = State.ATTACK_TELEPORT_DASH
	velocity = Vector2.ZERO
	if sprite != null:
		sprite.rotation = 0.0

	var last_side: float = -1.0

	for dash_i in range(teleport_dash_count):
		if _is_dead or player == null or not is_instance_valid(player):
			break

		# 1. Desaparecimento no ponto atual
		var tw_out := create_tween()
		if sprite != null:
			tw_out.tween_property(sprite, "modulate:a", 0.0, 0.10).set_trans(Tween.TRANS_QUAD)
		await tw_out.finished
		if _is_dead:
			break

		# 2. Escolha de posição: FRENTE ou ATRÁS do personagem principal
		# Alterna os lados ou define com base na orientação de Pierro
		var side: float = -last_side
		last_side = side

		# Distância para preparar o dash longo (~320 a 400 pixels)
		var dist: float = randf_range(320.0, 400.0)
		var target_x: float = player.global_position.x + (side * dist)

		# Se a posição calculada estiver fora dos limites da arena, inverte o lado
		if target_x < arena_activation_x + 80.0:
			target_x = player.global_position.x + dist
		elif target_x > 1720.0:
			target_x = player.global_position.x - dist

		target_x = clampf(target_x, arena_activation_x + 80.0, 1720.0)
		var target_y: float = player.global_position.y

		global_position = Vector2(target_x, target_y)
		velocity = Vector2.ZERO

		# 3. Reaparece na posição (em frente ou atrás de Pierro)
		var tw_in := create_tween()
		if sprite != null:
			tw_in.tween_property(sprite, "modulate:a", 1.0, 0.10).set_trans(Tween.TRANS_QUAD)
		await tw_in.finished
		if _is_dead:
			break

		# Mira imediatamente no jogador
		if is_instance_valid(player):
			facing = 1 if player.global_position.x > global_position.x else -1
			if sprite != null:
				sprite.flip_h = (facing < 0)
			if sword_pivot != null:
				sword_pivot.scale.x = facing
				sword_pivot.position = Vector2(facing * 50.0, -10.0)

		# 4. Telégrafo: brilho rubro intenso anunciando o bote longo iminente
		var tw_telegraph := create_tween()
		if sprite != null:
			sprite.modulate = Color(3.5, 0.25, 0.25, 1.0)
			tw_telegraph.tween_property(sprite, "modulate", Color.WHITE, 0.22)
		await tw_telegraph.finished
		if _is_dead or player == null or not is_instance_valid(player):
			break

		# 5. Executa o Dash Longo em alta velocidade na direção de Pierro
		var dash_dir: Vector2 = (player.global_position - global_position).normalized()
		if dash_dir.length_squared() < 0.01:
			dash_dir = Vector2(facing, 0.0)

		_dash_hit_bodies.clear()
		_is_dashing = true

		# Dash longo: velocidade 1100 px/s por 0.55s = ~600px de percurso, cruzando Pierro e indo além
		var dash_duration: float = 0.55
		var ghost_timer: float = 0.0

		while dash_duration > 0.0 and not _is_dead:
			var frame_delta: float = get_physics_process_delta_time()
			velocity = dash_dir * dash_speed
			move_and_slide()

			# Efeito de rastro fantasma carmesim
			ghost_timer += frame_delta
			if ghost_timer >= 0.035:
				ghost_timer = 0.0
				_spawn_ghost_afterimage()

			# 1. Checagem direta de contato/impacto com Pierro
			if player != null and is_instance_valid(player) and player not in _dash_hit_bodies:
				if global_position.distance_to(player.global_position) <= 150.0:
					_on_dash_hit_body(player)

			# 2. Checagem pela contact_area
			if contact_area != null:
				for b in contact_area.get_overlapping_bodies():
					_on_dash_hit_body(b)

			if is_on_wall():
				break

			dash_duration -= frame_delta
			await get_tree().physics_frame

		_is_dashing = false
		velocity = Vector2.ZERO

		# Pausa tática entre cada repetição
		await get_tree().create_timer(0.20).timeout

	# Recuperação pós-dash longo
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
	if sprite == null or get_parent() == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.global_position = sprite.global_position
	ghost.scale = sprite.scale
	ghost.flip_h = sprite.flip_h
	ghost.modulate = Color(1.8, 0.2, 0.35, 0.6)
	ghost.z_index = z_index - 1
	get_parent().add_child(ghost)

	var gtw := ghost.create_tween()
	gtw.tween_property(ghost, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_QUAD)
	gtw.tween_callback(ghost.queue_free)


# =============================================================================
# ATAQUE 3: MAGIA DE RAIO VERTICAL (DE CIMA PARA BAIXO ONDE O PLAYER ESTÁ)
# =============================================================================
func _execute_lightning_attack() -> void:
	current_state = State.ATTACK_LIGHTNING
	velocity = Vector2.ZERO
	if sprite != null:
		sprite.rotation = 0.0

	if player == null or not is_instance_valid(player):
		_end_attack()
		return

	# 1. Canalização mágica de Tharagon
	var tw_channel := create_tween()
	if sprite != null:
		sprite.modulate = Color(1.9, 0.4, 2.3, 1.0)
		tw_channel.tween_property(sprite, "scale", Vector2(1.15, 0.85), 0.14)
		tw_channel.tween_property(sprite, "scale", Vector2(0.88, 1.15), 0.14)
		tw_channel.tween_property(sprite, "scale", Vector2.ONE, 0.10)
		tw_channel.parallel().tween_property(sprite, "modulate", Color.WHITE, 0.38)

	# Registra a posição X atual onde Pierro está
	var strike_x: float = player.global_position.x

	# Invoca o raio vertical na cena
	if lightning_scene != null and get_parent() != null:
		var lightning_inst := lightning_scene.instantiate() as Node2D
		if lightning_inst != null:
			if "damage" in lightning_inst:
				lightning_inst.damage = lightning_damage
			lightning_inst.global_position = Vector2(strike_x, 0.0)
			get_parent().add_child(lightning_inst)

	await tw_channel.finished
	if _is_dead:
		return

	# Duração total do ataque mágico (antecipação + impacto do raio)
	await get_tree().create_timer(0.85).timeout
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


# =============================================================================
# RECEBIMENTO DE DANO E DANO DE CONTATO
# =============================================================================
func take_damage(amount: int, _hit_position: Vector2 = Vector2.ZERO) -> void:
	if _is_dead or amount <= 0:
		return

	current_health -= amount
	_trigger_hit_flash()

	# Se for atacado enquanto dorme, desperta imediatamente
	if current_state == State.DORMANT and not _is_dead:
		current_state = State.CHASE
		_reset_attack_timer()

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


## Chamado quando um corpo toca a contact_area.
## Sem dano passivo ao apenas encostar no cubo: dano somente durante o dash ativo!
func _on_contact_area_body_entered(body: Node) -> void:
	if not _is_dashing or _is_dead or body == self or body.is_in_group("boss"):
		return
	_on_dash_hit_body(body)


func _on_any_entity_died(entity: Node) -> void:
	if entity == player:
		# Se o jogador morreu, encerra o ataque e retorna para Dormant
		if boss_sword != null:
			boss_sword.visible = false
		_is_dashing = false
		velocity = Vector2.ZERO
		current_state = State.DORMANT


func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	current_state = State.DEAD
	velocity = Vector2.ZERO

	if contact_area != null:
		contact_area.set_deferred("monitoring", false)
	if sword_hitbox != null:
		sword_hitbox.set_deferred("monitoring", false)
	if boss_sword != null:
		boss_sword.visible = false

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
	if sprite != null:
		dt.tween_property(sprite, "modulate:a", 0.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	dt.tween_callback(queue_free)
