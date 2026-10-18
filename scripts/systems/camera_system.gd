## ============================================================================
## SISTEMA: CameraSystem (Sistema de Controle da Câmera Principal)
## ============================================================================
## RESPONSABILIDADE:
## Garante que a Camera2D vinculada seja definida como a Câmera Principal
## (ativa/current) da Viewport (1920x1080), além de gerenciar movimentação
## suave, zoom e acompanhamento contínuo de um alvo (como o Pierro / CharacterBody2D)
## comunicando-se via EventBus.
##
## COMO USAR:
## - Adicione este sistema na cena principal.
## - Vincule o nó `Camera2D` na propriedade `camera` e o `Pierro` na
##   propriedade `follow_target` pelo Inspector.
## - Para mudar o alvo da câmera em tempo de execução por qualquer sistema:
##     EventBus.camera_target_changed.emit(novo_alvo_node2d)
## ============================================================================
class_name CameraSystem
extends BaseSystem


# =============================================================================
# PROPRIEDADES EXPORTADAS (Inspector da Godot)
# [ONDE MODIFICAR]: Ajuste no Inspector da Godot a câmera, o alvo (Personagem),
# o deslocamento (offset), o zoom padrão e a velocidade de suavização.
# =============================================================================

## Referência para o nó Camera2D que será a câmera principal.
@export var camera: Camera2D = null

## Alvo 2D que a câmera deve seguir continuamente (ex: Pierro / Protagonista).
@export var follow_target: Node2D = null

## Deslocamento extra da câmera em relação ao alvo (ex: Vector2(0, -80) para olhar mais acima).
@export var target_offset: Vector2 = Vector2.ZERO

## Define se o movimento da câmera até o alvo deve ser suavizado.
@export var use_smoothing: bool = true

## Velocidade da suavização da câmera (valores maiores = câmera acompanha mais rápido).
@export var smoothing_speed: float = 5.0

## Zoom inicial da câmera principal (Vector2(1, 1) = resolução nativa 1920x1080).
@export var default_zoom: Vector2 = Vector2.ONE

@export_group("Limites da Câmera (Map Bounds)")
## Se verdadeiro, impede a câmera de ultrapassar as bordas do cenário (layout vermelho).
@export var use_limits: bool = true

## Detecta automaticamente os limites a partir do nó TileMap da cena.
@export var auto_detect_limits: bool = true

## Referência opcional para o TileMap. Se nulo e auto_detect_limits estiver ativo, busca na cena.
@export var tilemap: TileMap = null

## Limite esquerdo em pixels (borda esquerda do layout vermelho).
@export var limit_left: int = -1664

## Limite superior em pixels (teto do layout vermelho).
@export var limit_top: int = -768

## Limite direito em pixels (borda direita do layout vermelho).
@export var limit_right: int = 1920

## Limite inferior em pixels (chão do layout vermelho).
@export var limit_bottom: int = 1280

## Se verdadeiro, suaviza a parada da câmera nos limites.
@export var limit_smoothed: bool = true


# =============================================================================
# INICIALIZAÇÃO DO SISTEMA (Sobrescrito de BaseSystem)
# [ONDE MODIFICAR]: Adicione conexões extras do EventBus aqui se criar novos
# efeitos de câmera (como Screen Shake).
# =============================================================================
func _on_system_ready() -> void:
	# Se nenhuma Camera2D foi atribuída no Inspector, procura automaticamente
	if camera == null:
		camera = _find_camera_in_scene()

	# Configura e ativa a câmera como a PRINCIPAL da cena
	if camera != null:
		make_main_camera(camera)
		# Posiciona a câmera imediatamente sobre o alvo inicial ao carregar a cena
		if follow_target != null and is_instance_valid(follow_target):
			camera.global_position = _get_target_focus_position(follow_target)
			camera.reset_smoothing()
	else:
		push_warning("[CameraSystem] Nenhuma Camera2D encontrada na cena.")

	# Conecta aos sinais globais do EventBus para comunicação entre sistemas
	EventBus.camera_target_changed.connect(set_follow_target)
	EventBus.camera_zoom_changed.connect(set_camera_zoom)


# =============================================================================
# ATUALIZAÇÃO POR FRAME DE FÍSICA (Sobrescrito de BaseSystem)
# [ONDE MODIFICAR]: Altere a lógica de acompanhamento do alvo ou limites de
# tela (deadzones / limites do mapa) aqui.
# =============================================================================
func physics_process_system(_delta: float) -> void:
	if camera == null or follow_target == null:
		return

	if is_instance_valid(follow_target):
		camera.global_position = _get_target_focus_position(follow_target)


# =============================================================================
# MÉTODOS PÚBLICOS DO SISTEMA DE CÂMERA
# [ONDE MODIFICAR]: Personalize como a câmera se torna principal ou muda zoom.
# =============================================================================

## Define a Camera2D informada como a Câmera Principal (Current) do jogo.
func make_main_camera(target_camera: Camera2D) -> void:
	if target_camera == null:
		return

	camera = target_camera
	camera.enabled = true
	camera.zoom = default_zoom
	camera.position_smoothing_enabled = use_smoothing
	camera.position_smoothing_speed = smoothing_speed

	_apply_camera_limits()

	# Torna esta Camera2D a câmera ativa (principal) da Viewport na Godot 4
	camera.make_current()


## Ativa ou desativa os limites da câmera em tempo de execução.
func set_limits_enabled(enabled: bool) -> void:
	use_limits = enabled
	_apply_camera_limits()
	if camera != null:
		camera.reset_smoothing()


## Altera os limites manuais da câmera em tempo de execução.
func set_custom_limits(p_left: int, p_top: int, p_right: int, p_bottom: int) -> void:
	auto_detect_limits = false
	limit_left = p_left
	limit_top = p_top
	limit_right = p_right
	limit_bottom = p_bottom
	_apply_camera_limits()
	if camera != null:
		camera.reset_smoothing()


## Altera o alvo que a câmera principal deve seguir.
func set_follow_target(new_target: Node2D) -> void:
	follow_target = new_target
	if camera != null and follow_target != null and is_instance_valid(follow_target):
		camera.global_position = _get_target_focus_position(follow_target)


## Altera o zoom da câmera principal.
func set_camera_zoom(new_zoom: Vector2) -> void:
	default_zoom = new_zoom
	if camera != null:
		camera.zoom = new_zoom


# =============================================================================
# MÉTODOS AUXILIARES INTERNOS
# =============================================================================

## Aplica os limites calculados ou manuais no nó Camera2D.
func _apply_camera_limits() -> void:
	if camera == null:
		return

	if not use_limits:
		camera.limit_left = -10000000
		camera.limit_top = -10000000
		camera.limit_right = 10000000
		camera.limit_bottom = 10000000
		camera.limit_smoothed = false
		return

	var final_left: int = limit_left
	var final_top: int = limit_top
	var final_right: int = limit_right
	var final_bottom: int = limit_bottom

	if auto_detect_limits:
		var tm: TileMap = tilemap
		if tm == null and get_parent() != null:
			tm = get_parent().get_node_or_null("TileMap") as TileMap
		if tm == null:
			tm = get_tree().get_first_node_in_group("tilemap") as TileMap
		if tm != null and tm.tile_set != null:
			var used_rect: Rect2i = tm.get_used_rect()
			var tile_size: Vector2i = tm.tile_set.tile_size
			final_left = used_rect.position.x * tile_size.x
			final_top = used_rect.position.y * tile_size.y
			final_right = used_rect.end.x * tile_size.x
			final_bottom = used_rect.end.y * tile_size.y

	camera.limit_left = final_left
	camera.limit_top = final_top
	camera.limit_right = final_right
	camera.limit_bottom = final_bottom
	camera.limit_smoothed = limit_smoothed

## Calcula a posição visual exata do alvo (considerando Sprite2D filho se houver offset local).
func _get_target_focus_position(target_node: Node2D) -> Vector2:
	var sprite_child: Node2D = target_node.get_node_or_null("Sprite2D") as Node2D
	if sprite_child == null:
		sprite_child = target_node.get_node_or_null("AnimatedSprite2D") as Node2D
	if sprite_child != null:
		return sprite_child.global_position + target_offset
	return target_node.global_position + target_offset


## Procura automaticamente um nó Camera2D nos filhos do dono ou na cena atual.
func _find_camera_in_scene() -> Camera2D:
	if owner_entity is Camera2D:
		return owner_entity as Camera2D

	if owner_entity != null:
		for child in owner_entity.get_children():
			if child is Camera2D:
				return child as Camera2D

	for child in get_children():
		if child is Camera2D:
			return child as Camera2D

	return null
