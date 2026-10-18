## ============================================================================
## SISTEMA DE UI: HealthBarUI (HUD de Barra de Vida do Protagonista)
## ============================================================================
## RESPONSABILIDADE:
## Controla a barra de vida (`TextureProgressBar` ou `ProgressBar`) no `CanvasLayer`.
## Como o `CanvasLayer` opera no espaço de tela (HUD), ele acompanha a câmera
## automaticamente por todo o cenário.
## Associa a barra à vida atual e máxima do protagonista, diminuindo o preenchimento
## conforme perde vida, exibindo texturas pixel art e o número centralizado
## no formato `Atual/Máxima` (ex: 100/100).
## ============================================================================
class_name HealthBarUI
extends CanvasLayer


# =============================================================================
# PROPRIEDADES EXPORTADAS (Inspector da Godot)
# =============================================================================

@export_group("Referências da HUD")
## Referência para a barra de vida (TextureProgressBar ou ProgressBar).
@export var health_bar: Range = null

## Referência para o Label que exibe "100/100" centralizado.
@export var health_label: Label = null

## Referência opcional para o ícone do coração pixel art (caso use TextureRect separado).
@export var heart_icon: TextureRect = null

## Referência opcional ao protagonista Pierro. Se vazio, localiza automaticamente na cena.
@export var player: Pierro = null

@export_group("Texturas da Barra de Vida (TextureProgressBar)")
## Textura de fundo da barra quando o protagonista possui vida (coração vermelho + fundo da barra).
@export var bar_texture_alive: Texture2D = preload("res://assets/sprites/Pierro/barra de vida_under.png")

## Textura de fundo da barra quando o protagonista está sem vida / zerado (coração cinza + fundo da barra).
@export var bar_texture_dead: Texture2D = preload("res://assets/sprites/Pierro/health_bar_under.png")

## Textura de preenchimento da barra (vermelho pixel art).
@export var bar_texture_progress: Texture2D = preload("res://assets/sprites/Pierro/barra de vida_fill.png")

## Posição do início da área de preenchimento dentro da moldura (padrão x=12, y=4).
@export var bar_progress_offset: Vector2 = Vector2(12, 4)

@export_group("Texturas de Coração (Separado)")
## Textura do coração quando o protagonista possui vida (caso utilize TextureRect separado).
@export var heart_texture_alive: Texture2D = preload("res://assets/sprites/Pierro/heart_red.png")

## Textura do coração quando o protagonista está sem vida (caso utilize TextureRect separado).
@export var heart_texture_dead: Texture2D = preload("res://assets/sprites/Pierro/heart_gray.png")

@export_group("Estilo Visual da Barra (ProgressBar plana alternativa)")
## Cor de preenchimento caso utilize ProgressBar plana (padrão: Vermelho).
@export var fill_color: Color = Color(0.85, 0.14, 0.14, 1.0):
	set(value):
		fill_color = value
		if is_inside_tree():
			_apply_bar_styles()

## Cor de fundo caso utilize ProgressBar plana.
@export var background_color: Color = Color(0.18, 0.06, 0.06, 0.9):
	set(value):
		background_color = value
		if is_inside_tree():
			_apply_bar_styles()


# =============================================================================
# CICLO DE VIDA (Godot)
# =============================================================================
func _ready() -> void:
	# Garante que o CanvasLayer funcione como HUD fixa na tela e esteja sempre visível
	visible = true
	follow_viewport_enabled = false

	_resolve_nodes()
	_setup_texture_progress_bar()
	_apply_bar_styles()

	# Escuta mudanças de vida e status pelo barramento de eventos global
	EventBus.entity_health_changed.connect(_on_entity_health_changed)
	EventBus.player_stats_changed.connect(_on_player_stats_changed)

	# Sincroniza o estado inicial com o protagonista
	_sync_initial_player_health()


# =============================================================================
# ATUALIZAÇÃO DA BARRA DE VIDA
# =============================================================================

## Atualiza os valores da barra de vida, estado das texturas e o texto centralizado "Atual/Máxima".
func update_health_bar(current_hp: int, max_hp: int) -> void:
	var safe_max: int = maxi(1, max_hp)
	var safe_current: int = clampi(current_hp, 0, safe_max)

	if health_bar != null:
		health_bar.min_value = 0.0
		health_bar.max_value = float(safe_max)
		health_bar.value = float(safe_current)

		if health_bar is ProgressBar:
			(health_bar as ProgressBar).show_percentage = false
		elif health_bar is TextureProgressBar:
			var tp: TextureProgressBar = health_bar as TextureProgressBar
			# Atualiza a textura da barra (coração vermelho quando vivo, cinza quando zerado)
			if safe_current <= 0 and bar_texture_dead != null:
				tp.texture_under = bar_texture_dead
			elif bar_texture_alive != null:
				tp.texture_under = bar_texture_alive

	# Atualiza o estado do ícone de coração avulso (se houver)
	if heart_icon != null:
		if safe_current <= 0 and heart_texture_dead != null:
			heart_icon.texture = heart_texture_dead
		elif heart_texture_alive != null:
			heart_icon.texture = heart_texture_alive

	# Atualiza o texto centralizado com a vida no formato Atual/Máxima (ex: 100/100)
	if health_label != null:
		health_label.text = "%d/%d" % [safe_current, safe_max]


# =============================================================================
# CALLBACKS DE EVENTOS (EventBus)
# =============================================================================
func _on_entity_health_changed(entity: Node, current_hp: int, max_hp: int) -> void:
	if player != null and entity != player:
		return
	if entity is Pierro:
		player = entity as Pierro
		update_health_bar(current_hp, max_hp)


func _on_player_stats_changed(target_player: CharacterBody2D) -> void:
	if target_player is Pierro:
		var pm: Pierro = target_player as Pierro
		player = pm
		update_health_bar(pm.current_health, pm.max_health)


# =============================================================================
# CONFIGURAÇÃO INTERNA E ESTILOS
# =============================================================================
func _resolve_nodes() -> void:
	# Localiza a barra (TextureProgressBar ou ProgressBar)
	if health_bar == null:
		health_bar = get_node_or_null("HealthContainer/TextureProgressBar") as Range
		if health_bar == null:
			health_bar = get_node_or_null("TextureProgressBar") as Range
		if health_bar == null:
			health_bar = get_node_or_null("ProgressBar") as Range
		if health_bar == null:
			health_bar = get_node_or_null("HealthContainer/BarProgress") as Range
		if health_bar == null:
			for child in find_children("*", "Range", true, false):
				health_bar = child as Range
				break

	# Localiza o ícone de coração (se houver)
	if heart_icon == null:
		heart_icon = get_node_or_null("HeartIcon") as TextureRect
		if heart_icon == null:
			heart_icon = get_node_or_null("HealthContainer/HeartIcon") as TextureRect
		if heart_icon == null:
			for child in find_children("*", "TextureRect", true, false):
				heart_icon = child as TextureRect
				break

	# Localiza o rótulo de texto da vida
	if health_label == null:
		health_label = get_node_or_null("HealthContainer/HealthLabel") as Label
		if health_label == null and health_bar != null:
			health_label = health_bar.get_node_or_null("HealthLabel") as Label
		if health_label == null:
			for child in find_children("*", "Label", true, false):
				health_label = child as Label
				break


func _setup_texture_progress_bar() -> void:
	if health_bar is TextureProgressBar:
		var tp: TextureProgressBar = health_bar as TextureProgressBar
		if tp.texture_under == null and bar_texture_alive != null:
			tp.texture_under = bar_texture_alive
		if tp.texture_progress == null and bar_texture_progress != null:
			tp.texture_progress = bar_texture_progress
		if tp.texture_progress_offset == Vector2.ZERO:
			tp.texture_progress_offset = bar_progress_offset


func _apply_bar_styles() -> void:
	# Aplica StyleBox apenas se estiver usando ProgressBar plana padrão
	if health_bar == null or not (health_bar is ProgressBar):
		return

	var pb: ProgressBar = health_bar as ProgressBar

	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = background_color
	bg_style.border_width_left = 2
	bg_style.border_width_top = 2
	bg_style.border_width_right = 2
	bg_style.border_width_bottom = 2
	bg_style.border_color = Color(0.08, 0.02, 0.02, 1.0)
	bg_style.corner_radius_top_left = 6
	bg_style.corner_radius_top_right = 6
	bg_style.corner_radius_bottom_right = 6
	bg_style.corner_radius_bottom_left = 6

	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = fill_color
	fill_style.border_width_left = 2
	fill_style.border_width_top = 2
	fill_style.border_width_right = 2
	fill_style.border_width_bottom = 2
	fill_style.border_color = Color(0.08, 0.02, 0.02, 0.0)
	fill_style.corner_radius_top_left = 6
	fill_style.corner_radius_top_right = 6
	fill_style.corner_radius_bottom_right = 6
	fill_style.corner_radius_bottom_left = 6

	pb.add_theme_stylebox_override(&"background", bg_style)
	pb.add_theme_stylebox_override(&"fill", fill_style)


func _sync_initial_player_health() -> void:
	if player == null and get_parent() != null:
		player = get_parent().get_node_or_null("Pierro") as Pierro
		if player == null:
			player = get_parent().get_node_or_null("CharacterBody2D") as Pierro
		if player == null:
			for child in get_parent().get_children():
				if child is Pierro:
					player = child
					break

	if player != null:
		update_health_bar(player.current_health, player.max_health)
