@tool
## ============================================================================
## COMPONENTE: TeleportBlock (Bloco / Portal de Teletransporte de Cena)
## ============================================================================
## RESPONSABILIDADE:
## Detecta quando o jogador encosta ou passa por esta área (Area2D) e faz
## a transição segura para outra cena usando o SceneSystem do projeto.
##
## COMO AJUSTAR O TAMANHO COM O MOUSE (IGUAL A UM COLLISION):
## 1. No painel de Cena (Scene), clique no nó filho 'CollisionShape2D'.
##    (Se for a cena instanciada, clique nela com o botão direito e marque
##     "Filhos Editáveis" / "Editable Children").
## 2. Na tela 2D, arraste as alças vermelhas do retângulo com o mouse.
## 3. O visual (ColorRect ou Sprite2D) acompanha o tamanho automaticamente!
## ============================================================================
class_name TeleportBlock
extends Area2D


# =============================================================================
# PROPRIEDADES EXPORTADAS (Inspector da Godot)
# =============================================================================

@export_group("Configurações do Teletransporte")
## Cena de destino para onde o jogador será levado ao tocar no bloco.
@export_file("*.tscn") var target_scene: String = "res://scenes/catedral.tscn"

## Se ativo, desativa a colisão após o primeiro contato para evitar múltiplos disparos.
@export var trigger_once: bool = true

## Delay opcional em segundos antes de mudar de cena (ex: 0.0 para imediato).
@export_range(0.0, 5.0, 0.1) var transition_delay: float = 0.0


# =============================================================================
# ESTADO INTERNO
# =============================================================================
var _has_triggered: bool = false
var _connected_shape: Shape2D = null


# =============================================================================
# CICLO DE VIDA (Godot)
# =============================================================================
func _ready() -> void:
	_setup_shape_listener()
	_sync_visual_with_shape()

	# No editor, apenas monitora o ajuste visual da colisão
	if Engine.is_editor_hint():
		return

	# Conecta automaticamente o sinal de detecção de colisão durante o jogo
	body_entered.connect(_on_body_entered)


func _process(_delta: float) -> void:
	# No editor, garante que o listener da forma permaneça conectado mesmo se a forma for recriada
	if Engine.is_editor_hint():
		_setup_shape_listener()


# =============================================================================
# SINCRONIZAÇÃO AUTOMÁTICA COM AS ALÇAS DO COLLISIONSHAPE2D
# =============================================================================
func _setup_shape_listener() -> void:
	var col := _get_collision_shape()
	if col != null and col.shape != null:
		if _connected_shape != col.shape:
			if _connected_shape != null and _connected_shape.changed.is_connected(_on_shape_changed):
				_connected_shape.changed.disconnect(_on_shape_changed)
			_connected_shape = col.shape
			if not _connected_shape.changed.is_connected(_on_shape_changed):
				_connected_shape.changed.connect(_on_shape_changed)
			_sync_visual_with_shape()


func _on_shape_changed() -> void:
	_sync_visual_with_shape()


func _sync_visual_with_shape() -> void:
	var col := _get_collision_shape()
	if col == null or col.shape == null:
		return

	var shape_size := Vector2.ZERO
	if col.shape is RectangleShape2D:
		shape_size = (col.shape as RectangleShape2D).size
	else:
		return

	# Sincroniza automaticamente o ColorRect se existir
	var color_rect: ColorRect = get_node_or_null("ColorRect") as ColorRect
	if color_rect != null:
		color_rect.size = shape_size
		color_rect.position = col.position - (shape_size / 2.0)

	# Sincroniza automaticamente o Sprite2D se existir
	var spr: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
	if spr != null and spr.texture != null:
		var tex_size := spr.texture.get_size()
		if tex_size.x > 0.0 and tex_size.y > 0.0:
			spr.scale = shape_size / tex_size
			spr.position = col.position


func _get_collision_shape() -> CollisionShape2D:
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null:
		return col
	for child in get_children():
		if child is CollisionShape2D:
			return child
	return null


# =============================================================================
# DETECÇÃO DO JOGADOR
# =============================================================================
func _on_body_entered(body: Node2D) -> void:
	if _has_triggered:
		return

	# Verifica se quem entrou na área é o protagonista (Pierro ou CharacterBody2D)
	if body is Pierro or body.name == "Pierro" or body.name == "CharacterBody2D":
		if GameManager != null:
			GameManager.save_player_data(body)

		if trigger_once:
			_has_triggered = true

		if transition_delay > 0.0:
			await get_tree().create_timer(transition_delay).timeout

		_teleport()


func _teleport() -> void:
	if target_scene.is_empty():
		push_warning("[TeleportBlock] Nenhuma cena de destino configurada em %s" % name)
		return

	# Utiliza o SceneSystem global do projeto ou faz fallback nativo da engine
	if SceneSystem != null:
		SceneSystem.change_scene(target_scene)
	else:
		get_tree().change_scene_to_file(target_scene)
