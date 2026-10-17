## ============================================================================
## SISTEMA / ENTIDADE: PlayerMovement (Movimentação e Status do Protagonista) - v3
## ============================================================================
## RESPONSABILIDADE:
## Controla os status principais (Vida, Velocidade de Movimento e Altura do Pulo)
## e toda a movimentação física do protagonista (`CharacterBody2D`):
## deslocamento horizontal, aceleração, atrito, gravidade, pulo variável com
## suavização no ápice e travessia/assistência em plataformas One-Way.
## Comunica seus eventos com os demais sistemas através do `EventBus`.
##
## STATUS DO PROTAGONISTA (FÁCIL MODIFICAÇÃO):
## - `max_health` / `current_health` : Vida máxima e atual do protagonista.
## - `speed`                         : Velocidade máxima de movimento horizontal.
## - `jump_height`                   : Altura / força base do pulo (valor positivo).
##
## MECÂNICA DO PULO:
## - Toque rápido: pulo base (`jump_height` -> `min_jump_velocity`).
## - Segurando o botão: gravidade reduzida (`jump_hold_gravity_scale`), chegando
##   a ~2x a altura. Soltar o botão volta a gravidade ao normal na hora, então
##   quanto mais tempo segurado, mais alto o pulo (sem "cortes" bruscos).
## - Apex Smoothing: gravidade amortecida perto do ponto mais alto, nos DOIS
##   lados (subida e descida).
## - Coyote Time: ainda dá para pular por um instante depois de sair da borda.
## - Jump Buffer: um pulo apertado um pouco antes de pousar é executado ao pousar.
##
## PLATAFORMAS ONE-WAY (Camada 2):
## - Subir por baixo: automático (TileMap com `one_way = true`).
## - Assistência de subida (Platform Boost): se o jogador atingir uma certa altura
##   dentro do bloco cubo (one-way), ele recebe um impulso vertical para alcançar
##   seu topo sólido, mesmo que o pulo não fosse chegar lá por si só.
## - Descer: apertar para baixo sobre uma plataforma one-way desativa a colisão
##   com a Camada 2 por `drop_through_duration`. Sobre chão sólido (Camada 1)
##   não faz nada.
##
## CONTROLES:
## As ações abaixo são criadas automaticamente em `_ready()` caso ainda não
## existam no InputMap (teclado + controle). Se você já criou ações com esses
## nomes no projeto, as suas são respeitadas.
## - move_left / move_right : Setas / D-Pad / Analógico (WASD liberado para outras ações)
## - move_up / move_down    : Setas / D-Pad / Analógico (WASD liberado para outras ações)
## - jump                   : Espaço / Seta Cima / Botão A
## - move_down (no chão)    : atravessa plataforma one-way
##
## COMO USAR:
## - Anexe este script ao nó `CharacterBody2D`.
## - Ajuste a Vida, Velocidade de Movimento e Altura do Pulo na seção
##   "Status do Protagonista" logo no topo do Inspector (ou abaixo no código).
## ============================================================================
class_name PlayerMovement
extends CharacterBody2D


# =============================================================================
# AÇÕES DO INPUTMAP
# [ONDE MODIFICAR]: Troque os nomes se o seu projeto já usa outros.
# =============================================================================
const ACTION_LEFT: StringName = &"move_left"
const ACTION_RIGHT: StringName = &"move_right"
const ACTION_UP: StringName = &"move_up"
const ACTION_DOWN: StringName = &"move_down"
const ACTION_JUMP: StringName = &"jump"
const ACTION_ATTACK: StringName = &"attack"
const ACTION_ARROW: StringName = &"arrow"


# =============================================================================
# STATUS DO PROTAGONISTA (FÁCIL MODIFICAÇÃO)
# [ONDE MODIFICAR]: Altere aqui (ou no Inspector) a Vida, Velocidade de
# movimento e Altura do pulo do protagonista!
# =============================================================================

@export_group("Status do Protagonista")
## Vida máxima do protagonista.
@export var max_health: int = 100:
	set(value):
		var old_max: int = max_health
		max_health = maxi(1, value)
		if not is_inside_tree() or current_health == old_max or current_health > max_health:
			current_health = max_health
		if is_inside_tree():
			EventBus.entity_health_changed.emit(self, current_health, max_health)
			EventBus.player_stats_changed.emit(self)

## Vida atual do protagonista (inicia igual à vida máxima por padrão).
@export var current_health: int = 100:
	set(value):
		var previous_health: int = current_health
		current_health = clampi(value, 0, max_health)
		if is_inside_tree() and current_health != previous_health:
			EventBus.entity_health_changed.emit(self, current_health, max_health)
			if current_health <= 0 and not _is_dead:
				_die()
			elif current_health > 0:
				_is_dead = false

## Velocidade de movimento horizontal do protagonista (pixels por segundo).
@export var speed: float = 300.0:
	set(value):
		speed = maxf(0.0, value)
		if is_inside_tree():
			EventBus.player_stats_changed.emit(self)

## Altura / Força base do pulo (valor positivo; quanto maior, mais alto o personagem pula).
## Dica: Um clique simples usa este valor (450.0); segurando o botão alcança até o dobro da altura (~2x).
@export var jump_height: float = 450.0:
	set(value):
		jump_height = absf(value)
		min_jump_velocity = -jump_height
		if is_inside_tree():
			EventBus.player_stats_changed.emit(self)

## Tempo de invencibilidade (em segundos) após receber dano (0 = sem invencibilidade).
@export var invulnerability_duration: float = 0.6


# =============================================================================
# PROPRIEDADES AVANÇADAS DE FÍSICA (Inspector da Godot)
# =============================================================================

@export_group("Movimento Horizontal")
## Taxa de aceleração ao pressionar uma direção.
@export var acceleration: float = 1800.0
## Taxa de desaceleração (atrito) ao soltar as direções.
@export var friction: float = 2000.0

@export_group("Modo")
## true = Plataforma (com gravidade), false = Top-Down 8 direções.
@export var use_gravity: bool = true
## Multiplicador da gravidade padrão do projeto.
@export var gravity_scale: float = 1.0

@export_group("Pulo")
## Multiplicador de gravidade na subida com o botão SEGURADO (0.5 = ~2x a altura).
@export var jump_hold_gravity_scale: float = 0.5
## Multiplicador de gravidade na subida com o botão SOLTO (1.0 = pulo base; valores maiores = pulo curto).
@export var jump_release_gravity_scale: float = 1.0
## Multiplicador de gravidade durante a queda (1.0 = igual; ~1.3 deixa a queda mais pesada).
@export var fall_gravity_scale: float = 1.0
## Limite de velocidade vertical em torno de zero para aplicar a suavização do ápice.
@export var apex_velocity_threshold: float = 80.0
## Multiplicador de gravidade no ápice do pulo.
@export var apex_gravity_scale: float = 0.65
## Velocidade máxima de queda (evita atravessar colisões em quedas longas).
@export var max_fall_speed: float = 900.0

@export_group("Tolerância de Input")
## Tempo (s) após sair de uma borda em que ainda é possível pular.
@export var coyote_time: float = 0.1
## Tempo (s) que um pulo apertado antes de pousar fica "guardado".
@export var jump_buffer_time: float = 0.1

@export_group("Plataformas One-Way")
## Referência opcional ao TileMap do cenário. Se nulo, busca automaticamente o nó TileMap na cena.
@export var tilemap: TileMap = null
## Tempo (s) com a colisão da Camada 2 desativada ao descer da plataforma.
@export var drop_through_duration: float = 0.15
## Velocidade vertical inicial ao atravessar a plataforma para baixo.
@export var drop_through_velocity: float = 120.0
## Habilita o impulso de assistência para subir no topo do bloco cubo (one-way).
@export var enable_platform_boost: bool = true
## ID da fonte no TileSet correspondente ao bloco cubo one-way (padrão: 1).
@export var one_way_source_id: int = 1
## Camada do TileMap onde as plataformas one-way estão desenhadas (padrão: 0).
@export var one_way_tilemap_layer: int = 0
## Distância máxima (em pixels) abaixo do topo da plataforma onde o impulso é ativado.
## Se o pé do jogador entrar no bloco e atingir esta altura dentro dele, recebe o impulso.
@export var platform_boost_threshold: float = 36.0
## Velocidade vertical de impulso para impulsionar o jogador para cima da plataforma (valor negativo).
@export var platform_boost_impulse: float = -175.0
## Velocidade máxima de queda permitida para ativar o impulso (evita ativar em quedas de grande altitude).
@export var platform_boost_max_fall_speed: float = 150.0
## Tempo de recarga (s) para evitar disparos repetidos no mesmo salto.
@export var platform_boost_cooldown: float = 0.3

@export_group("Combate")
## Velocidade de animação do ataque com a espada (1.0 = padrão, 2.0 = dobro).
@export var attack_speed: float = 1.0

## Tempo de recarga entre disparos de flecha (em segundos).
@export var arrow_cooldown: float = 0.4

## Cena da flecha disparada pelo arco.
@export var arrow_scene: PackedScene = preload("res://scenes/player/arrow.tscn")


# =============================================================================
# VARIÁVEIS INTERNAS
# =============================================================================

## Velocidade vertical do pulo base (negativo = sobe), sincronizada automaticamente com `jump_height`.
var min_jump_velocity: float = -450.0:
	set(value):
		min_jump_velocity = -absf(value)
		if not is_equal_approx(jump_height, absf(value)):
			jump_height = absf(value)

## Gravidade base lida das configurações de física do projeto.
var _default_gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)

## Sprite2D filho opcional (espelhado conforme a direção).
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")

## CollisionShape2D filho opcional (usado para calcular a posição exata dos pés).
@onready var collision_shape: CollisionShape2D = _find_collision_shape()

## true entre o início do pulo e o pouso.
var _is_jumping: bool = false

## true quando a vida do protagonista chegou a zero.
var _is_dead: bool = false

## Tempo restante de invencibilidade após receber dano.
var _invulnerability_timer: float = 0.0

## Tempo restante de coyote time.
var _coyote_timer: float = 0.0

## Tempo restante do jump buffer.
var _jump_buffer_timer: float = 0.0

## Tempo restante atravessando uma plataforma para baixo.
var _drop_through_timer: float = 0.0

## Tempo restante de recarga do impulso de plataforma.
var _platform_boost_timer: float = 0.0


## Indica se o jogador está com movimentação travada por diálogo.
var is_dialogue_active: bool = false

## Direção horizontal em que o personagem está olhando (-1 = esquerda, 1 = direita).
var facing: int = 1

## Tempo restante de recarga entre disparos de flecha.
var _arrow_timer: float = 0.0

## Referência opcional à espada filha do CharacterBody2D.
@onready var sword: Node2D = get_node_or_null("sword")


# =============================================================================
# CICLO DE VIDA E FÍSICA
# [ONDE MODIFICAR]: Novas mecânicas (Dash, Pulo Duplo, Wall Jump) entram em
# `_process_platformer_movement()`.
# =============================================================================
func _ready() -> void:
	add_to_group("player")
	_setup_input_actions()
	min_jump_velocity = -absf(jump_height)
	current_health = clampi(current_health, 0, max_health)
	# Colide com Camada 1 (sólido) e Camada 2 (one-way)
	set_collision_mask_value(1, true)
	set_collision_mask_value(2, true)
	# Garante que o protagonista seja desenhado à frente dos NPCs (z=0) e do cenário
	z_index = 1
	# Avisa o CameraSystem e sincroniza status iniciais no EventBus
	EventBus.camera_target_changed.emit(self)
	EventBus.entity_health_changed.emit(self, current_health, max_health)
	EventBus.player_stats_changed.emit(self)

	# Congela a movimentação do jogador durante diálogos e restaura ao finalizar
	if Dialogic != null:
		if not Dialogic.timeline_started.is_connected(_on_dialogue_started):
			Dialogic.timeline_started.connect(_on_dialogue_started)
		if not Dialogic.timeline_ended.is_connected(_on_dialogue_ended):
			Dialogic.timeline_ended.connect(_on_dialogue_ended)


func _on_dialogue_started() -> void:
	is_dialogue_active = true
	velocity.x = 0.0
	_jump_buffer_timer = 0.0


func _on_dialogue_ended() -> void:
	is_dialogue_active = false
	# Libera o foco de qualquer botão de escolha da UI para o teclado voltar ao jogo
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner != null:
		focus_owner.release_focus()


func _physics_process(delta: float) -> void:
	if _invulnerability_timer > 0.0:
		_invulnerability_timer = maxf(0.0, _invulnerability_timer - delta)

	# Durante diálogos, mantém a gravidade e o atrito ativos, mas ignora controles de movimento
	if is_dialogue_active or (Dialogic != null and Dialogic.current_timeline != null):
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		if use_gravity and not is_on_floor():
			velocity.y = minf(velocity.y + _default_gravity * gravity_scale * delta, max_fall_speed)
		move_and_slide()
		return

	if use_gravity:
		_process_platformer_movement(delta)
	else:
		_process_topdown_movement(delta)


	var previous_position: Vector2 = global_position
	move_and_slide()

	# Só notifica quando o personagem realmente se deslocou (não quando está
	# empurrando uma parede ou parado).
	if global_position.distance_squared_to(previous_position) > 0.01:
		EventBus.player_moved.emit(self, velocity)


# =============================================================================
# LÓGICA DE MOVIMENTO: PLATAFORMA 2D
# =============================================================================
func _process_platformer_movement(delta: float) -> void:
	var on_floor: bool = is_on_floor()

	_update_drop_through_timer(delta)

	# Coyote time: renovado no chão, consumido no ar
	if on_floor:
		_coyote_timer = coyote_time
		_is_jumping = false
		_platform_boost_timer = 0.0
	else:
		_coyote_timer -= delta
		if _platform_boost_timer > 0.0:
			_platform_boost_timer -= delta

	# Jump buffer: guarda o pulo apertado
	if Input.is_action_just_pressed(ACTION_JUMP):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer -= delta

	# Atravessar plataforma para baixo
	if on_floor and Input.is_action_just_pressed(ACTION_DOWN):
		_try_drop_through()

	# Gravidade e impulso de assistência para plataformas one-way (só no ar)
	if not on_floor:
		velocity.y = minf(velocity.y + _get_current_gravity() * delta, max_fall_speed)
		_check_platform_boost()

	# Pulo: precisa de pulo guardado E (chão OU coyote time)
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		_start_jump()

	# Horizontal
	var direction_x: float = Input.get_axis(ACTION_LEFT, ACTION_RIGHT)
	if direction_x != 0.0:
		velocity.x = move_toward(velocity.x, direction_x * speed, acceleration * delta)
		if sword == null or not ("attacking" in sword and sword.attacking):
			facing = -1 if direction_x < 0.0 else 1
			_update_sprite_direction(direction_x)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	# Combate: Espada
	if Input.is_action_pressed(ACTION_ATTACK):
		if sword != null and sword.has_method("attack"):
			sword.attack(facing, attack_speed)

	# Combate: Disparo de Arco e Flecha
	if _arrow_timer > 0.0:
		_arrow_timer -= delta
	if (Input.is_action_just_pressed(ACTION_ARROW) or Input.is_action_pressed(ACTION_ARROW)) and _arrow_timer <= 0.0:
		shoot_arrow()
		_arrow_timer = arrow_cooldown


## Gravidade do frame atual, considerando pulo segurado/solto, queda e ápice.
func _get_current_gravity() -> float:
	var gravity_multiplier: float = 1.0

	if velocity.y < 0.0:
		# Subindo
		if _is_jumping:
			if Input.is_action_pressed(ACTION_JUMP):
				gravity_multiplier = jump_hold_gravity_scale
			else:
				gravity_multiplier = jump_release_gravity_scale
	else:
		# Caindo
		gravity_multiplier = fall_gravity_scale

	# Apex Smoothing: vale na subida e na descida do pulo
	if _is_jumping and absf(velocity.y) < apex_velocity_threshold:
		gravity_multiplier *= apex_gravity_scale

	return _default_gravity * gravity_scale * gravity_multiplier


func _start_jump() -> void:
	velocity.y = min_jump_velocity
	_is_jumping = true
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	_platform_boost_timer = 0.0
	EventBus.player_jumped.emit(self)


func _update_drop_through_timer(delta: float) -> void:
	if _drop_through_timer <= 0.0:
		return
	_drop_through_timer -= delta
	if _drop_through_timer <= 0.0:
		set_collision_mask_value(2, true)


## Atravessa a plataforma One-Way (Camada 2) se for ela que está sob os pés.
## Se o chão for sólido (Camada 1), não faz nada.
func _try_drop_through() -> void:
	set_collision_mask_value(2, false)
	# Com a Camada 2 desligada, ainda há chão logo abaixo? Então é bloco sólido.
	if test_move(global_transform, Vector2(0.0, 2.0)):
		set_collision_mask_value(2, true)
		return

	_drop_through_timer = drop_through_duration
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	velocity.y = maxf(velocity.y, drop_through_velocity)


## Verifica se os pés do jogador estão dentro de um bloco cubo (one-way) e atingiram
## a altura mínima necessária para serem impulsionados para cima do topo sólido.
func _check_platform_boost() -> void:
	if not enable_platform_boost:
		return
	if is_on_floor():
		return
	# Não impulsiona se o jogador estiver deliberadamente descendo pela plataforma
	if _drop_through_timer > 0.0:
		return
	# Cooldown para evitar múltiplos impulsos no mesmo salto
	if _platform_boost_timer > 0.0:
		return
	# Não ativa se estiver em queda livre em alta velocidade
	if velocity.y > platform_boost_max_fall_speed:
		return

	var tm: TileMap = _get_tilemap()
	if tm == null or tm.tile_set == null:
		return

	var feet_y: float = global_position.y
	var half_w: float = 24.0

	if collision_shape != null and collision_shape.shape is RectangleShape2D:
		var rect: RectangleShape2D = collision_shape.shape as RectangleShape2D
		feet_y = collision_shape.global_position.y + (rect.size.y * 0.5)
		half_w = rect.size.x * 0.4
	elif collision_shape != null:
		feet_y = collision_shape.global_position.y

	var center_x: float = collision_shape.global_position.x if collision_shape != null else global_position.x
	var probe_points: Array[Vector2] = [
		Vector2(center_x, feet_y),
		Vector2(center_x - half_w, feet_y),
		Vector2(center_x + half_w, feet_y)
	]

	var tile_size_y: float = float(tm.tile_set.tile_size.y)

	for pt in probe_points:
		var cell: Vector2i = tm.local_to_map(tm.to_local(pt))
		var source_id: int = tm.get_cell_source_id(one_way_tilemap_layer, cell)
		if source_id == one_way_source_id:
			var cell_center_local: Vector2 = tm.map_to_local(cell)
			var cell_center_world: Vector2 = tm.to_global(cell_center_local)
			var tile_top_y: float = cell_center_world.y - (tile_size_y * 0.5)
			var depth_below_top: float = pt.y - tile_top_y

			# Se o pé está dentro da espessura do bloco e alcançou o limiar de assistência
			if depth_below_top > 0.0 and depth_below_top <= platform_boost_threshold:
				_apply_platform_boost()
				return


## Aplica o impulso vertical que garante que o jogador alcance o topo sólido do bloco cubo.
func _apply_platform_boost() -> void:
	velocity.y = minf(velocity.y, platform_boost_impulse)
	_is_jumping = true
	_platform_boost_timer = platform_boost_cooldown
	EventBus.player_platform_boosted.emit(self)


# =============================================================================
# LÓGICA DE MOVIMENTO: TOP-DOWN 2D (8 direções)
# =============================================================================
func _process_topdown_movement(delta: float) -> void:
	# get_vector já normaliza e aplica deadzone
	var input_vector: Vector2 = Input.get_vector(ACTION_LEFT, ACTION_RIGHT, ACTION_UP, ACTION_DOWN)

	if input_vector != Vector2.ZERO:
		velocity = velocity.move_toward(input_vector * speed, acceleration * delta)
		if input_vector.x != 0.0:
			_update_sprite_direction(input_vector.x)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)


## Dispara uma flecha na direção em que o protagonista está olhando.
func shoot_arrow() -> void:
	if arrow_scene == null:
		return
	var arrow_inst := arrow_scene.instantiate() as Node2D
	if arrow_inst == null:
		return
	if "direction" in arrow_inst:
		arrow_inst.direction = Vector2(facing, 0)
	if "owner_body" in arrow_inst:
		arrow_inst.owner_body = self

	# Determina a posição visual real do personagem (considerando se os nós filhos têm offset relativo à raiz)
	var origin_pos: Vector2 = global_position
	if sprite != null:
		origin_pos = sprite.global_position
	elif collision_shape != null:
		origin_pos = collision_shape.global_position

	arrow_inst.global_position = origin_pos + Vector2(40 * facing, 0)
	arrow_inst.z_index = 2
	get_parent().add_child(arrow_inst)


# =============================================================================
# GERENCIAMENTO DE STATUS DO PROTAGONISTA (VIDA, VELOCIDADE E PULO)
# [ONDE MODIFICAR]: Adicione efeitos de dano, cura, buffs ou morte aqui.
# =============================================================================

## Aplica dano ao protagonista, respeitando o tempo de invencibilidade (`invulnerability_duration`).
## Retorna `true` se o dano foi efetivamente aplicado.
func take_damage(amount: int, _hit_position: Vector2 = Vector2.ZERO) -> bool:
	if amount <= 0 or _is_dead or _invulnerability_timer > 0.0:
		return false

	_invulnerability_timer = invulnerability_duration
	current_health -= amount
	EventBus.player_damaged.emit(self, amount, current_health)
	return true


## Cura a vida do protagonista até o limite de `max_health`.
func heal(amount: int) -> void:
	if amount <= 0 or _is_dead:
		return

	var previous_health: int = current_health
	current_health += amount
	var healed_amount: int = current_health - previous_health
	if healed_amount > 0:
		EventBus.player_healed.emit(self, healed_amount, current_health)


## Altera a vida máxima do protagonista (opcionalmente curando a vida atual para o novo máximo).
func set_max_health(new_max_health: int, heal_to_full: bool = false) -> void:
	max_health = maxi(1, new_max_health)
	if heal_to_full:
		current_health = max_health


## Altera a velocidade de movimento horizontal do protagonista.
func set_move_speed(new_speed: float) -> void:
	speed = new_speed


## Altera a altura/força base do pulo do protagonista.
func set_jump_height(new_jump_height: float) -> void:
	jump_height = new_jump_height


## Restaura a vida do protagonista para o valor máximo e limpa o estado de morte.
func reset_stats() -> void:
	_is_dead = false
	_invulnerability_timer = 0.0
	current_health = max_health


## Retorna `true` se o protagonista estiver vivo (`current_health > 0`).
func is_alive() -> bool:
	return current_health > 0 and not _is_dead


## Executado automaticamente quando `current_health` chega a 0.
func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	EventBus.entity_died.emit(self)


# =============================================================================
# UTILIDADES
# =============================================================================

## Obtém a referência ao TileMap do cenário, com busca automática de fallback.
func _get_tilemap() -> TileMap:
	if tilemap != null and is_instance_valid(tilemap):
		return tilemap
	if get_parent() != null:
		var tm: TileMap = get_parent().get_node_or_null("TileMap") as TileMap
		if tm != null:
			tilemap = tm
			return tilemap
		for child in get_parent().get_children():
			if child is TileMap:
				tilemap = child
				return tilemap
	return null


## Encontra automaticamente o CollisionShape2D filho do personagem.
func _find_collision_shape() -> CollisionShape2D:
	for child in get_children():
		if child is CollisionShape2D:
			return child
	return null


## Espelha horizontalmente o Sprite2D conforme a direção do movimento.
func _update_sprite_direction(direction_x: float) -> void:
	if sprite != null and direction_x != 0.0:
		sprite.flip_h = direction_x < 0.0


# =============================================================================
# CONFIGURAÇÃO AUTOMÁTICA DO INPUTMAP
# [ONDE MODIFICAR]: Altere as teclas/botões padrão aqui. Se preferir configurar
# pelo Project Settings > Input Map, basta criar ações com os nomes das
# constantes acima e este bloco será ignorado para elas.
# =============================================================================
func _setup_input_actions() -> void:
	# Remove teclas W, A, S, D de ações de movimento caso já tenham sido registradas antes
	_clean_keys_from_action(ACTION_LEFT, [KEY_A])
	_clean_keys_from_action(ACTION_RIGHT, [KEY_D])
	_clean_keys_from_action(ACTION_UP, [KEY_W])
	_clean_keys_from_action(ACTION_DOWN, [KEY_S])
	_clean_keys_from_action(ACTION_JUMP, [KEY_W])

	# Movimento exclusivo por Setas do teclado, D-Pad e Analógico do controle
	_register_action(ACTION_LEFT, [KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_register_action(ACTION_RIGHT, [KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_register_action(ACTION_UP, [KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_register_action(ACTION_DOWN, [KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_register_action(ACTION_JUMP, [KEY_SPACE, KEY_UP], [JOY_BUTTON_A])

	# Ações de Combate (Espada: Botão Esquerdo do Mouse ou Botão X / Arco: Botão Direito ou Botão B)
	_register_action(ACTION_ATTACK, [], [JOY_BUTTON_X], -1, 0.0, [MOUSE_BUTTON_LEFT])
	_register_action(ACTION_ARROW, [], [JOY_BUTTON_B], -1, 0.0, [MOUSE_BUTTON_RIGHT])


## Remove teclas específicas de uma ação no InputMap para mantê-las livres para outras mecânicas.
func _clean_keys_from_action(action: StringName, keys_to_remove: Array) -> void:
	if not InputMap.has_action(action):
		return
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			if event.physical_keycode in keys_to_remove or event.keycode in keys_to_remove:
				InputMap.action_erase_event(action, event)


func _register_action(
	action: StringName,
	keys: Array,
	buttons: Array = [],
	axis: int = -1,
	axis_sign: float = 0.0,
	mouse_buttons: Array = []
) -> void:
	if InputMap.has_action(action):
		return

	InputMap.add_action(action, 0.3)

	for key in keys:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = key as Key
		InputMap.action_add_event(action, key_event)

	for button in buttons:
		var button_event := InputEventJoypadButton.new()
		button_event.button_index = button as JoyButton
		InputMap.action_add_event(action, button_event)

	for mb in mouse_buttons:
		var mouse_event := InputEventMouseButton.new()
		mouse_event.button_index = mb as MouseButton
		InputMap.action_add_event(action, mouse_event)

	if axis >= 0:
		var motion_event := InputEventJoypadMotion.new()
		motion_event.axis = axis as JoyAxis
		motion_event.axis_value = axis_sign
		InputMap.action_add_event(action, motion_event)
