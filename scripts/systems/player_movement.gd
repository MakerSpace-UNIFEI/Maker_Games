## ============================================================================
## SISTEMA / ENTIDADE: PlayerMovement (Movimentação do CharacterBody2D)
## ============================================================================
## RESPONSABILIDADE:
## Controla a movimentação física do personagem principal (`CharacterBody2D`),
## incluindo deslocamento horizontal (Esquerda/Direita), aceleração, atrito,
## gravidade, pulo variável com transição suave para a queda e travessia de
## plataformas One-Way (de baixo para cima pulando, e de cima para baixo ao
## pressionar S / Seta para Baixo).
## Comunica seus eventos com os demais sistemas através do `EventBus`.
##
## MECÂNICA DO PULO E PLATAFORMAS TRANSPONÍVEIS (ONE-WAY):
## - Clique simples (toque rápido): executa a parábola natural do pulo base (-450.0).
## - Pulo segurado (manter o botão): gravidade reduzida pela metade (`0.5`), permitindo
##   alcançar suavemente até o dobro da altura sem travas bruscas.
## - Suavização no ápice (Apex Smoothing): ao aproximar-se do ponto mais alto da curva,
##   a gravidade é amortecida para criar uma transição fluida entre subida e descida.
## - Subir através do bloco: como o TileMap usa `one_way = true`, pular de baixo para
##   cima atravessa o bloco automaticamente e pousa em cima dele.
## - Descer através do bloco (Drop-Through): ao clicar para baixo (`S` ou `↓`) estando
##   sobre um bloco, a colisão é desativada brevemente (`drop_through_duration`) para
##   ultrapassá-lo para baixo.
##
## CONTROLES SUPORTADOS AUTOMATICAMENTE:
## - Movimento Horizontal: Setas (← / →) ou Teclas (A / D)
## - Pulo (Modo Plataforma): Espaço, Seta para Cima (↑) ou Tecla (W)
## - Descer da Plataforma (Drop-Through): Seta para Baixo (↓) ou Tecla (S)
##
## COMO USAR:
## - Anexe este script diretamente ao nó `CharacterBody2D` da cena.
## - Ajuste velocidade, força do pulo e gravidade diretamente no Inspector.
## ============================================================================
class_name PlayerMovement
extends CharacterBody2D


# =============================================================================
# PROPRIEDADES EXPORTADAS (Inspector da Godot)
# [ONDE MODIFICAR]: Ajuste aqui os valores de velocidade, pulo, amortecimento,
# suavização da transição e tempo para atravessar plataformas para baixo.
# =============================================================================

## Velocidade máxima de deslocamento horizontal do personagem (em pixels por segundo).
@export var speed: float = 300.0

## Velocidade vertical do pulo base ao dar um clique simples (valores negativos sobem na Godot).
@export var min_jump_velocity: float = -450.0

## Multiplicador de gravidade enquanto o botão de pulo estiver sendo segurado (0.5 = metade da gravidade, atingindo o dobro da altura suavemente).
@export var jump_hold_gravity_scale: float = 0.5

## Limite de velocidade vertical em torno de zero para aplicar a suavização do ápice do pulo.
@export var apex_velocity_threshold: float = 80.0

## Multiplicador de gravidade aplicado no ápice do pulo para garantir transição suave entre subida e descida.
@export var apex_gravity_scale: float = 0.65

## Fator de amortecimento da velocidade vertical ao soltar o botão durante o pulo segurado (0.3 = corta o pulo de forma suave e responsiva).
@export var jump_cut_multiplier: float = 0.3

## Tempo (em segundos) que a colisão com o piso fica desativada ao clicar para baixo para atravessar a plataforma.
@export var drop_through_duration: float = 0.15

## Velocidade vertical inicial aplicada ao atravessar uma plataforma para baixo.
@export var drop_through_velocity: float = 120.0

## Taxa de aceleração ao pressionar uma tecla de direção.
@export var acceleration: float = 1800.0

## Taxa de desaceleração (atrito) ao soltar as teclas de direção.
@export var friction: float = 2000.0

## Define se o personagem sofre ação da gravidade (true = Plataforma, false = Top-Down 8 direções).
@export var use_gravity: bool = true

## Multiplicador da gravidade padrão do projeto.
@export var gravity_scale: float = 1.0


# =============================================================================
# VARIÁVEIS INTERNAS DO SISTEMA
# =============================================================================

## Gravidade base lida diretamente das configurações de física do projeto Godot.
var _default_gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)

## Referência opcional para o Sprite2D filho (usada para espelhar o personagem ao virar).
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")

## Indica se o personagem está atualmente na fase ascendente de um pulo.
var _is_jumping: bool = false

## Tempo em segundos que o botão de pulo permaneceu segurado durante o salto.
var _jump_hold_time: float = 0.0

## Tempo mínimo de retenção para considerar que o jogador está em modo 'segurado' (vs clique simples).
var _min_hold_threshold: float = 0.12

## Indica se o pulo já realizou o corte suave ao soltar a tecla.
var _has_cut_jump: bool = false

## Armazena se a tecla de pulo foi pressionada no frame atual.
var _jump_just_pressed: bool = false

## Armazena se a tecla para baixo (descer da plataforma) foi pressionada no frame atual.
var _down_just_pressed: bool = false

## Cronômetro interno que controla o tempo restante atravessando uma plataforma para baixo.
var _drop_through_timer: float = 0.0


# =============================================================================
# CICLO DE VIDA E FÍSICA (Godot)
# [ONDE MODIFICAR]: Adicione novas mecânicas (como Dash, Pulo Duplo ou Wall Jump)
# dentro de `_physics_process()`.
# =============================================================================
func _ready() -> void:
	# Garante que o personagem colida com Camada 1 (cuboSolido) e Camada 2 (cubo One-Way)
	set_collision_mask_value(1, true)
	set_collision_mask_value(2, true)
	# Notifica o CameraSystem via EventBus para que a câmera siga este personagem
	EventBus.camera_target_changed.emit(self)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.is_pressed() and not key_event.is_echo():
			if key_event.physical_keycode in [KEY_W, KEY_SPACE, KEY_UP]:
				_jump_just_pressed = true
			elif key_event.physical_keycode in [KEY_S, KEY_DOWN]:
				_down_just_pressed = true


func _physics_process(delta: float) -> void:
	if use_gravity:
		_process_platformer_movement(delta)
	else:
		_process_topdown_movement(delta)

	# Executa o movimento respeitando colisões com o TileMap e outros corpos
	move_and_slide()

	# Notifica outros sistemas via EventBus caso o personagem esteja se movendo
	if velocity.length_squared() > 0.1:
		EventBus.player_moved.emit(self, velocity)


# =============================================================================
# LÓGICA DE MOVIMENTO: PLATAFORMA 2D (Gravidade, Pulo Suave e Drop-Through)
# [ONDE MODIFICAR]: Altere regras de gravidade, pulo, descida de plataforma e
# movimento lateral aqui.
# =============================================================================
func _process_platformer_movement(delta: float) -> void:
	var base_gravity: float = _default_gravity * gravity_scale
	var current_gravity: float = base_gravity

	# 0. Atualiza o temporizador de travessia de plataforma para baixo (Drop-Through)
	if _drop_through_timer > 0.0:
		_drop_through_timer -= delta
		if _drop_through_timer <= 0.0:
			# Reativa a colisão com a Camada 2 (Plataformas One-Way) após atravessar a borda
			set_collision_mask_value(2, true)

	# 1. Verifica comando de atravessar plataforma para baixo (clicar S ou Seta Baixo no chão)
	if _wants_to_drop_through() and is_on_floor():
		_start_drop_through()

	# 2. Aplica gravidade e gerencia dinâmica do pulo
	if not is_on_floor():
		if _is_jumping and velocity.y < 0.0:
			if _is_jump_held():
				_jump_hold_time += delta
				# Pulo segurado: reduz a gravidade para subir até o dobro da altura de forma natural
				if _jump_hold_time >= _min_hold_threshold:
					current_gravity = base_gravity * jump_hold_gravity_scale
			else:
				# Botão foi solto durante a subida: realiza corte suave sem travar bruscamente
				if _jump_hold_time >= _min_hold_threshold and not _has_cut_jump:
					velocity.y *= jump_cut_multiplier
					_has_cut_jump = true

			# Suavização no ápice do pulo (Apex Smoothing): desacelera suavemente no ponto mais alto
			if abs(velocity.y) < apex_velocity_threshold:
				current_gravity *= apex_gravity_scale
		else:
			_is_jumping = false

		# Aplica a gravidade calculada com transição contínua
		velocity.y += current_gravity * delta
	else:
		# Personagem no chão: reinicia os estados de pulo
		_is_jumping = false
		_jump_hold_time = 0.0
		_has_cut_jump = false

	# 3. Início do Pulo (apenas no chão)
	if _wants_to_jump() and is_on_floor():
		velocity.y = min_jump_velocity
		_is_jumping = true
		_jump_hold_time = 0.0
		_has_cut_jump = false
		EventBus.player_jumped.emit(self)

	# 4. Lê direção horizontal (-1.0 = esquerda, 1.0 = direita, 0.0 = parado)
	var direction_x: float = _get_horizontal_input()

	if direction_x != 0.0:
		velocity.x = move_toward(velocity.x, direction_x * speed, acceleration * delta)
		_update_sprite_direction(direction_x)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)


## Inicia a travessia da plataforma One-Way (Camada 2) de cima para baixo, mantendo blocos sólidos (Camada 1) ativos.
func _start_drop_through() -> void:
	_drop_through_timer = drop_through_duration
	set_collision_mask_value(2, false)
	position.y += 2.0
	velocity.y = max(velocity.y, drop_through_velocity)


# =============================================================================
# LÓGICA DE MOVIMENTO: LIVRE / TOP-DOWN 2D (Sem Gravidade - 8 Direções)
# [ONDE MODIFICAR]: Usado caso `use_gravity` seja marcado como `false` no Inspector.
# =============================================================================
func _process_topdown_movement(delta: float) -> void:
	var input_vector := Vector2(_get_horizontal_input(), _get_vertical_input()).normalized()

	if input_vector != Vector2.ZERO:
		velocity = velocity.move_toward(input_vector * speed, acceleration * delta)
		if input_vector.x != 0.0:
			_update_sprite_direction(input_vector.x)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)


# =============================================================================
# LEITURA DE ENTRADAS (Inputs do Teclado / Controle)
# [ONDE MODIFICAR]: Caso crie ações customizadas no InputMap do projeto,
# altere os nomes das ações abaixo.
# =============================================================================

## Retorna a direção horizontal combinando Setas (`ui_left`/`ui_right`) e teclas `A`/`D`.
func _get_horizontal_input() -> float:
	var axis: float = Input.get_axis("ui_left", "ui_right")
	if axis != 0.0:
		return axis

	var left: float = 1.0 if Input.is_physical_key_pressed(KEY_A) else 0.0
	var right: float = 1.0 if Input.is_physical_key_pressed(KEY_D) else 0.0
	return right - left


## Retorna a direção vertical combinando Setas (`ui_up`/`ui_down`) e teclas `W`/`S`.
func _get_vertical_input() -> float:
	var axis: float = Input.get_axis("ui_up", "ui_down")
	if axis != 0.0:
		return axis

	var up: float = 1.0 if Input.is_physical_key_pressed(KEY_W) else 0.0
	var down: float = 1.0 if Input.is_physical_key_pressed(KEY_S) else 0.0
	return down - up


## Verifica se o botão de pulo foi pressionado no frame atual.
func _wants_to_jump() -> bool:
	var wants: bool = (
		Input.is_action_just_pressed("ui_accept")
		or Input.is_action_just_pressed("ui_up")
		or _jump_just_pressed
	)
	_jump_just_pressed = false
	return wants


## Verifica se o botão para baixo (atravessar plataforma) foi pressionado no frame atual.
func _wants_to_drop_through() -> bool:
	var wants: bool = (
		Input.is_action_just_pressed("ui_down")
		or _down_just_pressed
	)
	_down_just_pressed = false
	return wants


## Verifica se o botão de pulo continua sendo segurado pelo jogador.
func _is_jump_held() -> bool:
	return (
		Input.is_action_pressed("ui_accept")
		or Input.is_action_pressed("ui_up")
		or Input.is_physical_key_pressed(KEY_W)
		or Input.is_physical_key_pressed(KEY_SPACE)
		or Input.is_physical_key_pressed(KEY_UP)
	)


## Espelha horizontalmente o Sprite2D conforme a direção do movimento.
func _update_sprite_direction(direction_x: float) -> void:
	if sprite != null and direction_x != 0.0:
		sprite.flip_h = direction_x < 0.0
