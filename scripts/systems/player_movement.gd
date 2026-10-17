## ============================================================================
## SISTEMA / ENTIDADE: PlayerMovement (Movimentação do CharacterBody2D)
## ============================================================================
## RESPONSABILIDADE:
## Controla a movimentação física do personagem principal (`CharacterBody2D`),
## incluindo deslocamento horizontal (Esquerda/Direita), aceleração, atrito,
## gravidade e pulo (ou movimentação livre 2D caso `use_gravity` seja desativado).
## Comunica seus eventos com os demais sistemas através do `EventBus`.
##
## CONTROLES SUPORTADOS AUTOMATICAMENTE:
## - Movimento Horizontal: Setas (← / →) ou Teclas (A / D)
## - Pulo (Modo Plataforma): Espaço, Seta para Cima (↑) ou Tecla (W)
## - Movimento Vertical (Modo Top-Down sem gravidade): Setas (↑ / ↓) ou (W / S)
##
## COMO USAR:
## - Anexe este script diretamente ao nó `CharacterBody2D` da cena.
## - Ajuste velocidade, força do pulo e gravidade diretamente no Inspector.
## ============================================================================
class_name PlayerMovement
extends CharacterBody2D


# =============================================================================
# PROPRIEDADES EXPORTADAS (Inspector da Godot)
# [ONDE MODIFICAR]: Ajuste aqui os valores de velocidade, pulo, aceleração e
# se o personagem usa gravidade (Plataforma 2D) ou movimento livre (Top-Down).
# =============================================================================

## Velocidade máxima de deslocamento do personagem (em pixels por segundo).
@export var speed: float = 300.0

## Velocidade vertical aplicada ao pular (valores negativos sobem no eixo Y da Godot).
@export var jump_velocity: float = -450.0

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


# =============================================================================
# CICLO DE VIDA E FÍSICA (Godot)
# [ONDE MODIFICAR]: Adicione novas mecânicas (como Dash, Pulo Duplo ou Wall Jump)
# dentro de `_physics_process()`.
# =============================================================================
func _ready() -> void:
	# Notifica o CameraSystem via EventBus para que a câmera siga este personagem
	EventBus.camera_target_changed.emit(self)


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
# LÓGICA DE MOVIMENTO: PLATAFORMA 2D (Com Gravidade e Pulo)
# [ONDE MODIFICAR]: Altere regras de gravidade, pulo e movimento lateral aqui.
# =============================================================================
func _process_platformer_movement(delta: float) -> void:
	# 1. Aplica gravidade quando o personagem não está tocando o chão
	if not is_on_floor():
		velocity.y += _default_gravity * gravity_scale * delta

	# 2. Verifica comando de pulo (apenas quando está no chão)
	if _wants_to_jump() and is_on_floor():
		velocity.y = jump_velocity
		EventBus.player_jumped.emit(self)

	# 3. Lê direção horizontal (-1.0 = esquerda, 1.0 = direita, 0.0 = parado)
	var direction_x: float = _get_horizontal_input()

	if direction_x != 0.0:
		velocity.x = move_toward(velocity.x, direction_x * speed, acceleration * delta)
		_update_sprite_direction(direction_x)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)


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


## Verifica se o botão de pulo foi pressionado (Espaço, Seta para Cima ou W).
func _wants_to_jump() -> bool:
	return (
		Input.is_action_just_pressed("ui_accept")
		or Input.is_action_just_pressed("ui_up")
		or Input.is_physical_key_pressed(KEY_W)
		or Input.is_physical_key_pressed(KEY_SPACE)
	)


## Espelha horizontalmente o Sprite2D conforme a direção do movimento.
func _update_sprite_direction(direction_x: float) -> void:
	if sprite != null and direction_x != 0.0:
		sprite.flip_h = direction_x < 0.0
