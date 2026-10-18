## ============================================================================
## EFEITO VISUAL: ForestParallaxBG (Fundo com Parallax e Folhas Caindo)
## ============================================================================
## RESPONSABILIDADE:
## - Aplica efeito de Parallax suave no TextureRect de fundo da floresta
##   acompanhando o deslocamento da Camera2D ativa.
## - Anima a camada de folhas com fundo transparente caindo aos poucos
##   ("descendo um pouco, indo um pouco por vez") em passos discretos estilo
##   pixel art, com repetição contínua (loop infinito vertical e horizontal).
## ============================================================================
class_name ForestParallaxBG
extends TextureRect

const LEAVES_TEXTURE: Texture2D = preload("res://assets/sprites/Só_folhas_floresta_pixel_art-removebg-preview.png")
const TILE_WIDTH: float = 320.0
const TILE_HEIGHT: float = 180.0

@export_group("Parallax do Fundo")
## Intensidade do efeito parallax horizontal (0.0 = fixo no mapa, 1.0 = acompanha 100% a câmera).
@export_range(0.0, 1.0, 0.01) var parallax_factor_x: float = 0.45
## Intensidade do efeito parallax vertical.
@export_range(0.0, 1.0, 0.01) var parallax_factor_y: float = 0.05

@export_group("Animação das Folhas Caindo")
## Intervalo de tempo (em segundos) entre cada passo da queda das folhas ("indo um pouco por vez").
@export var leaf_step_interval: float = 0.18
## Quantidade de pixels locais (escala 1x da textura) que as folhas descem a cada passo ("descendo um pouco").
@export var leaf_step_down: float = 2.5
## Deslocamento lateral base (em pixels locais) a cada passo para simular o vento nas folhas.
@export var leaf_step_side: float = 1.2
## Diferença de parallax horizontal das folhas em relação ao fundo para dar sensação de profundidade.
@export var leaves_parallax_offset_x: float = -0.12

var _base_position: Vector2 = Vector2.ZERO
var _initial_cam_pos: Vector2 = Vector2.ZERO
var _has_initial_cam: bool = false

var _leaves_rect: TextureRect = null
var _step_timer: float = 0.0
var _step_index: int = 0
var _leaf_fall_offset: Vector2 = Vector2.ZERO

## Padrão de balanço lateral suave a cada passo da queda das folhas
const SWAY_PATTERN: Array[float] = [1.0, 0.6, 0.2, -0.3, -0.6, -0.2, 0.4, 0.8]


func _ready() -> void:
	# Garante filtro Nearest para preservar nitidez da pixel art e repetição contínua
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stretch_mode = TextureRect.STRETCH_TILE
	clip_contents = true

	# Garante largura suficiente para cobrir todo o cenário durante o efeito parallax
	if size.x < TILE_WIDTH * 4.0:
		size.x = TILE_WIDTH * 4.0
	if size.y < TILE_HEIGHT:
		size.y = TILE_HEIGHT

	_base_position = position
	_setup_leaves_layer()

	var cam: Camera2D = _get_active_camera()
	if cam != null:
		_initial_cam_pos = cam.global_position
		_has_initial_cam = true


func _setup_leaves_layer() -> void:
	_leaves_rect = get_node_or_null("FolhasTextureRect") as TextureRect
	if _leaves_rect == null:
		_leaves_rect = TextureRect.new()
		_leaves_rect.name = "FolhasTextureRect"
		add_child(_leaves_rect)

	_leaves_rect.texture = LEAVES_TEXTURE
	_leaves_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_leaves_rect.stretch_mode = TextureRect.STRETCH_TILE
	_leaves_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leaves_rect.size = Vector2(size.x + TILE_WIDTH * 2.0, TILE_HEIGHT * 2.0)
	_leaves_rect.position = Vector2(-TILE_WIDTH, -TILE_HEIGHT)


func _process(delta: float) -> void:
	var cam: Camera2D = _get_active_camera()
	var cam_delta: Vector2 = Vector2.ZERO

	if cam != null:
		if not _has_initial_cam:
			_initial_cam_pos = cam.global_position
			_has_initial_cam = true
		cam_delta = cam.global_position - _initial_cam_pos

	# 1. Aplica o efeito Parallax no fundo da floresta
	position.x = _base_position.x + cam_delta.x * parallax_factor_x
	position.y = _base_position.y + cam_delta.y * parallax_factor_y

	# 2. Atualiza a animação das folhas caindo aos poucos ("descendo um pouco, indo um pouco por vez")
	_step_timer += delta
	while _step_timer >= leaf_step_interval and leaf_step_interval > 0.0:
		_step_timer -= leaf_step_interval
		_advance_leaf_step()

	_update_leaves_visual_position(cam_delta)


func _advance_leaf_step() -> void:
	_leaf_fall_offset.y = fposmod(_leaf_fall_offset.y + leaf_step_down, TILE_HEIGHT)
	var sway: float = SWAY_PATTERN[_step_index % SWAY_PATTERN.size()]
	_step_index += 1
	_leaf_fall_offset.x = fposmod(_leaf_fall_offset.x + leaf_step_side * sway, TILE_WIDTH)


func _update_leaves_visual_position(cam_delta: Vector2) -> void:
	if _leaves_rect == null:
		return

	var extra_parallax_x: float = 0.0
	if scale.x != 0.0:
		extra_parallax_x = (cam_delta.x * leaves_parallax_offset_x) / scale.x

	var wrapped_x: float = fposmod(_leaf_fall_offset.x + extra_parallax_x, TILE_WIDTH) - TILE_WIDTH
	var wrapped_y: float = fposmod(_leaf_fall_offset.y, TILE_HEIGHT) - TILE_HEIGHT
	_leaves_rect.position = Vector2(wrapped_x, wrapped_y)


func _get_active_camera() -> Camera2D:
	var vp: Viewport = get_viewport()
	if vp != null:
		var cam: Camera2D = vp.get_camera_2d()
		if cam != null:
			return cam
	if get_parent() != null:
		return get_parent().get_node_or_null("Camera2D") as Camera2D
	return null
