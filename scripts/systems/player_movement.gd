## ============================================================================
## SISTEMA / ENTIDADE: PlayerMovement (Movimentação do CharacterBody2D) - v2
## ============================================================================
## RESPONSABILIDADE:
## Controla a movimentação do personagem principal (`CharacterBody2D`):
## deslocamento horizontal, aceleração, atrito, gravidade, pulo variável com
## suavização no ápice e travessia de plataformas One-Way.
## Comunica seus eventos com os demais sistemas através do `EventBus`.
##
## MECÂNICA DO PULO:
## - Toque rápido: pulo base (`min_jump_velocity`).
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
## - move_left / move_right : A / D / Setas / D-Pad / Analógico
## - move_up / move_down    : W / S / Setas / D-Pad / Analógico
## - jump                   : Espaço / W / Seta Cima / Botão A
## - move_down (no chão)    : atravessa plataforma one-way
##
## COMO USAR:
## - Anexe este script ao nó `CharacterBody2D`.
## - Ajuste os valores no Inspector.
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


# =============================================================================
# PROPRIEDADES EXPORTADAS (Inspector da Godot)
# =============================================================================

@export_group("Movimento Horizontal")
## Velocidade máxima horizontal (pixels por segundo).
@export var speed: float = 300.0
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
## Velocidade vertical do pulo base (negativo = sobe).
@export var min_jump_velocity: float = -450.0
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
@export var platform_boost_impulse: float = -320.0
## Velocidade máxima de queda permitida para ativar o impulso (evita ativar em quedas de grande altitude).
@export var platform_boost_max_fall_speed: float = 150.0
## Tempo de recarga (s) para evitar disparos repetidos no mesmo salto.
@export var platform_boost_cooldown: float = 0.3


# =============================================================================
# VARIÁVEIS INTERNAS
# =============================================================================

## Gravidade base lida das configurações de física do projeto.
var _default_gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)

## Sprite2D filho opcional (espelhado conforme a direção).
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")

## CollisionShape2D filho opcional (usado para calcular a posição exata dos pés).
@onready var collision_shape: CollisionShape2D = _find_collision_shape()

## true entre o início do pulo e o pouso.
var _is_jumping: bool = false

## Tempo restante de coyote time.
var _coyote_timer: float = 0.0

## Tempo restante do jump buffer.
var _jump_buffer_timer: float = 0.0

## Tempo restante atravessando uma plataforma para baixo.
var _drop_through_timer: float = 0.0

## Tempo restante de recarga do impulso de plataforma.
var _platform_boost_timer: float = 0.0


# =============================================================================
# CICLO DE VIDA E FÍSICA
# [ONDE MODIFICAR]: Novas mecânicas (Dash, Pulo Duplo, Wall Jump) entram em
# `_process_platformer_movement()`.
# =============================================================================
func _ready() -> void:
	_setup_input_actions()
	# Colide com Camada 1 (sólido) e Camada 2 (one-way)
	set_collision_mask_value(1, true)
	set_collision_mask_value(2, true)
	# Avisa o CameraSystem para seguir este personagem
	EventBus.camera_target_changed.emit(self)


func _physics_process(delta: float) -> void:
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
		_update_sprite_direction(direction_x)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)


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
	_register_action(ACTION_LEFT, [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_register_action(ACTION_RIGHT, [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_register_action(ACTION_UP, [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_register_action(ACTION_DOWN, [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_register_action(ACTION_JUMP, [KEY_SPACE, KEY_W, KEY_UP], [JOY_BUTTON_A])


func _register_action(
	action: StringName,
	keys: Array,
	buttons: Array = [],
	axis: int = -1,
	axis_sign: float = 0.0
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

	if axis >= 0:
		var motion_event := InputEventJoypadMotion.new()
		motion_event.axis = axis as JoyAxis
		motion_event.axis_value = axis_sign
		InputMap.action_add_event(action, motion_event)
