## ============================================================================
## SISTEMA DE UI: HealthBarUI (HUD de Barra de Vida do Protagonista)
## ============================================================================
## RESPONSABILIDADE:
## Controla a barra de vida (`ProgressBar`) dentro do `CanvasLayer`.
## Como o `CanvasLayer` opera na camada de tela (HUD), ele acompanha a câmera
## automaticamente por todo o cenário.
## Associa a `ProgressBar` à vida atual e máxima do protagonista, exibindo o
## preenchimento na cor vermelha e o texto no formato `Atual/Máxima` (ex: 100/100)
## sem o símbolo de porcentagem (%).
##
## COMO USAR:
## - Anexe este script ao `CanvasLayer` que contém a `ProgressBar`.
## - Ajuste as cores ou referências no Inspector se desejar customizar o visual.
## ============================================================================
class_name HealthBarUI
extends CanvasLayer


# =============================================================================
# PROPRIEDADES EXPORTADAS (Inspector da Godot)
# [ONDE MODIFICAR]: Altere as cores da barra ou as referências de nós aqui.
# =============================================================================

@export_group("Referências da HUD")
## Referência para a ProgressBar de vida. Se vazio, busca automaticamente o filho ProgressBar.
@export var health_bar: ProgressBar = null

## Referência para o Label que exibe "100/100". Se vazio, cria/busca automaticamente dentro da ProgressBar.
@export var health_label: Label = null

## Referência opcional ao protagonista Pierro. Se vazio, localiza automaticamente na cena.
@export var player: Pierro = null

@export_group("Estilo Visual da Barra")
## Cor de preenchimento da vida (padrão: Vermelho).
@export var fill_color: Color = Color(0.85, 0.14, 0.14, 1.0):
	set(value):
		fill_color = value
		if is_inside_tree():
			_apply_bar_styles()

## Cor de fundo da barra quando a vida diminui.
@export var background_color: Color = Color(0.18, 0.06, 0.06, 0.9):
	set(value):
		background_color = value
		if is_inside_tree():
			_apply_bar_styles()


# =============================================================================
# CICLO DE VIDA (Godot)
# =============================================================================
func _ready() -> void:
	# Garante que o CanvasLayer funcione como HUD fixa na tela (acompanha a câmera sempre)
	follow_viewport_enabled = false

	_resolve_nodes()
	_apply_bar_styles()

	# Escuta mudanças de vida e status pelo barramento de eventos global
	EventBus.entity_health_changed.connect(_on_entity_health_changed)
	EventBus.player_stats_changed.connect(_on_player_stats_changed)

	# Sincroniza o estado inicial com o protagonista
	_sync_initial_player_health()


# =============================================================================
# ATUALIZAÇÃO DA BARRA DE VIDA
# [ONDE MODIFICAR]: Altere o formato do texto ou adicione animações na barra aqui.
# =============================================================================

## Atualiza os valores da ProgressBar e o texto "Atual/Máxima" (ex: 100/100).
func update_health_bar(current_hp: int, max_hp: int) -> void:
	var safe_max: int = maxi(1, max_hp)
	var safe_current: int = clampi(current_hp, 0, safe_max)

	if health_bar != null:
		health_bar.min_value = 0.0
		health_bar.max_value = float(safe_max)
		health_bar.value = float(safe_current)
		health_bar.show_percentage = false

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
	if health_bar == null:
		health_bar = get_node_or_null("ProgressBar") as ProgressBar
		if health_bar == null:
			for child in get_children():
				if child is ProgressBar:
					health_bar = child
					break

	if health_bar != null:
		health_bar.show_percentage = false
		if health_label == null:
			health_label = health_bar.get_node_or_null("HealthLabel") as Label
			if health_label == null:
				for child in health_bar.get_children():
					if child is Label:
						health_label = child
						break
			if health_label == null:
				health_label = Label.new()
				health_label.name = "HealthLabel"
				health_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				health_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				health_bar.add_child(health_label)


func _apply_bar_styles() -> void:
	if health_bar == null:
		return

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

	health_bar.add_theme_stylebox_override(&"background", bg_style)
	health_bar.add_theme_stylebox_override(&"fill", fill_style)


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
