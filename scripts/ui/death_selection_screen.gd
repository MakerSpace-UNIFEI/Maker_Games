## ============================================================================
## INTERFACE: DeathSelectionScreen (Tela de Maldições e Melhorias Pós-Morte)
## ============================================================================
## RESPONSABILIDADE:
## - Exibida quando o protagonista morre em batalha para o Tharagon.
## - Exibe a contagem atual de runs (quantas vezes morreu para Tharagon).
## - Fluxo em 2 etapas sequenciais:
##     Etapa 1: Apresenta 3 opções de MALDIÇÕES para o jogador escolher uma.
##              A maldição escolhida aumenta o status de Maldições (`curses`)
##              do protagonista, expandindo os slots de Mente para magias.
##     Etapa 2: Apresenta 3 opções de MELHORIAS para o jogador escolher uma.
##              A melhoria é registrada para fortalecer o protagonista.
## - Permite ao desenvolvedor complementar facilmente novas maldições e melhorias.
## - Ao final, salva os status no GameManager e transiciona para a Catedral.
## ============================================================================
class_name DeathSelectionScreen
extends CanvasLayer

signal curse_selected(curse_data: Dictionary)
signal improvement_selected(improvement_data: Dictionary)
signal completed(curse_data: Dictionary, improvement_data: Dictionary)

enum Step {
	CURSES,
	IMPROVEMENTS,
	FINISHED
}

@export_file("*.tscn") var cathedral_scene: String = "res://scenes/catedral.tscn"

# =============================================================================
# [CUSTOMIZÁVEL PELO USUÁRIO] - OPÇÕES DE MALDIÇÕES
# O usuário pode alterar livremente nomes, descrições, ícones e IDs abaixo.
# =============================================================================
var curse_options: Array[Dictionary] = [
	{
		"id": "curse_1",
		"name": "Maldição I",
		"tag": "+1 Slot de Mente",
		"description": "Espaço reservado para a primeira Maldição.\nAmplia a capacidade mental de Pierro.",
		"icon": "🔮"
	},
	{
		"id": "curse_2",
		"name": "Maldição II",
		"tag": "+1 Slot de Mente",
		"description": "Espaço reservado para a segunda Maldição.\nAmplia a capacidade mental de Pierro.",
		"icon": "🩸"
	},
	{
		"id": "curse_3",
		"name": "Maldição III",
		"tag": "+1 Slot de Mente",
		"description": "Espaço reservado para a terceira Maldição.\nAmplia a capacidade mental de Pierro.",
		"icon": "👁️"
	}
]

# =============================================================================
# [CUSTOMIZÁVEL PELO USUÁRIO] - OPÇÕES DE MELHORIAS
# O usuário pode alterar livremente nomes, descrições, ícones e IDs abaixo.
# =============================================================================
var improvement_options: Array[Dictionary] = [
	{
		"id": "improvement_1",
		"name": "Melhoria I",
		"tag": "Dádiva Passiva",
		"description": "Espaço reservado para a primeira Melhoria.\nFortalece o protagonista para a próxima run.",
		"icon": "⚔️"
	},
	{
		"id": "improvement_2",
		"name": "Melhoria II",
		"tag": "Dádiva Passiva",
		"description": "Espaço reservado para a segunda Melhoria.\nFortalece o protagonista para a próxima run.",
		"icon": "🛡️"
	},
	{
		"id": "improvement_3",
		"name": "Melhoria III",
		"tag": "Dádiva Passiva",
		"description": "Espaço reservado para a terceira Melhoria.\nFortalece o protagonista para a próxima run.",
		"icon": "✨"
	}
]

# Referências de nós
@onready var background_rect: ColorRect = $BackgroundRect
@onready var center_container: CenterContainer = $CenterContainer
@onready var panel_container: PanelContainer = $CenterContainer/PanelContainer
@onready var badge_label: Label = $CenterContainer/PanelContainer/VBox/BadgeLabel
@onready var title_label: Label = $CenterContainer/PanelContainer/VBox/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/PanelContainer/VBox/SubtitleLabel
@onready var step_label: Label = $CenterContainer/PanelContainer/VBox/StepLabel
@onready var cards_container: HBoxContainer = $CenterContainer/PanelContainer/VBox/CardsContainer

@onready var btn_card_0: Button = $CenterContainer/PanelContainer/VBox/CardsContainer/Card0
@onready var btn_card_1: Button = $CenterContainer/PanelContainer/VBox/CardsContainer/Card1
@onready var btn_card_2: Button = $CenterContainer/PanelContainer/VBox/CardsContainer/Card2

var current_step: Step = Step.CURSES
var player: CharacterBody2D = null
var chosen_curse: Dictionary = {}
var chosen_improvement: Dictionary = {}
var _is_animating: bool = false
var _buttons: Array[Button] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 95
	visible = false

	if background_rect != null:
		background_rect.modulate.a = 0.0
	if center_container != null:
		center_container.modulate.a = 0.0

	_buttons = [btn_card_0, btn_card_1, btn_card_2]
	for i in range(_buttons.size()):
		var btn: Button = _buttons[i]
		if btn != null:
			btn.pressed.connect(_on_card_pressed.bind(i))


## Inicia a exibição da tela de seleção após a morte
func show_screen(target_player: CharacterBody2D = null) -> void:
	if target_player != null:
		player = target_player
	elif player == null:
		_find_player()

	current_step = Step.CURSES
	chosen_curse = {}
	chosen_improvement = {}
	_is_animating = false

	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	if background_rect != null:
		background_rect.modulate.a = 0.0
	if center_container != null:
		center_container.modulate.a = 0.0
	if panel_container != null:
		panel_container.scale = Vector2(0.9, 0.9)
		panel_container.pivot_offset = panel_container.size * 0.5

	_setup_curses_step()

	var tween := create_tween()
	tween.set_parallel(true)
	if background_rect != null:
		tween.tween_property(background_rect, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if center_container != null:
		tween.tween_property(center_container, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if panel_container != null:
		tween.tween_property(panel_container, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await tween.finished
	_focus_first_button()


func _find_player() -> void:
	if get_tree() != null and get_tree().current_scene != null:
		var found: Node = get_tree().current_scene.find_child("Pierro", true, false)
		if found != null and found is CharacterBody2D:
			player = found as CharacterBody2D


## Configura os dados visuais da Etapa 1: Maldições
func _setup_curses_step() -> void:
	current_step = Step.CURSES
	var run_count: int = player.run if player != null else 1

	if badge_label != null:
		badge_label.text = "✦ SACRIFÍCIO PROFANO — MORTE #%d PARA THARAGON ✦" % run_count
		badge_label.modulate = Color(1.0, 0.45, 0.45)

	if title_label != null:
		title_label.text = "ESCOLHA SUA MALDIÇÃO"
		title_label.modulate = Color(1.0, 0.85, 0.85)

	if subtitle_label != null:
		subtitle_label.text = "Toda maldição concede +1 Slot de Mente para equipar magias, alterando sua jornada."

	if step_label != null:
		step_label.text = "Etapa 1 de 2: Selecione 1 Maldição"
		step_label.modulate = Color(0.9, 0.5, 0.6)

	_populate_cards(curse_options)


## Configura os dados visuais da Etapa 2: Melhorias
func _setup_improvements_step() -> void:
	current_step = Step.IMPROVEMENTS

	if badge_label != null:
		badge_label.text = "✦ DÁDIVA DA DETERMINAÇÃO ✦"
		badge_label.modulate = Color(1.0, 0.85, 0.3)

	if title_label != null:
		title_label.text = "ESCOLHA SUA MELHORIA"
		title_label.modulate = Color(1.0, 0.95, 0.8)

	if subtitle_label != null:
		subtitle_label.text = "A perseverança diante de Tharagon revela novos dons. Selecione uma melhoria."

	if step_label != null:
		step_label.text = "Etapa 2 de 2: Selecione 1 Melhoria"
		step_label.modulate = Color(0.4, 0.85, 1.0)

	_populate_cards(improvement_options)


## Preenche o conteúdo dos 3 cards com a lista de dados passada
func _populate_cards(items: Array[Dictionary]) -> void:
	for i in range(_buttons.size()):
		var btn: Button = _buttons[i]
		if btn == null:
			continue

		if i < items.size():
			btn.visible = true
			btn.disabled = false
			var item: Dictionary = items[i]

			var icon_lbl: Label = btn.find_child("IconLabel", true, false) as Label
			var title_lbl: Label = btn.find_child("TitleLabel", true, false) as Label
			var tag_lbl: Label = btn.find_child("TagLabel", true, false) as Label
			var desc_lbl: Label = btn.find_child("DescLabel", true, false) as Label

			if icon_lbl != null:
				icon_lbl.text = item.get("icon", "✦")
			if title_lbl != null:
				title_lbl.text = item.get("name", "Opção %d" % (i + 1))
			if tag_lbl != null:
				tag_lbl.text = item.get("tag", "")
			if desc_lbl != null:
				desc_lbl.text = item.get("description", "")
		else:
			btn.visible = false


## Manipula o clique em um dos 3 cards
func _on_card_pressed(idx: int) -> void:
	if _is_animating:
		return

	if current_step == Step.CURSES:
		if idx >= 0 and idx < curse_options.size():
			_is_animating = true
			chosen_curse = curse_options[idx]
			_apply_curse(chosen_curse)
			curse_selected.emit(chosen_curse)
			_animate_transition_to_improvements(idx)

	elif current_step == Step.IMPROVEMENTS:
		if idx >= 0 and idx < improvement_options.size():
			_is_animating = true
			chosen_improvement = improvement_options[idx]
			_apply_improvement(chosen_improvement)
			improvement_selected.emit(chosen_improvement)
			_animate_finish_selection(idx)


## Transição animada entre a seleção de maldições e melhorias
func _animate_transition_to_improvements(selected_idx: int) -> void:
	var selected_btn: Button = _buttons[selected_idx] if selected_idx < _buttons.size() else null

	var tween := create_tween()
	if selected_btn != null:
		tween.tween_property(selected_btn, "scale", Vector2(1.08, 1.08), 0.15)
		tween.tween_property(selected_btn, "scale", Vector2.ONE, 0.15)

	if cards_container != null:
		tween.tween_property(cards_container, "modulate:a", 0.0, 0.25)

	await tween.finished

	_setup_improvements_step()

	var tween_in := create_tween()
	if cards_container != null:
		cards_container.modulate.a = 0.0
		tween_in.tween_property(cards_container, "modulate:a", 1.0, 0.35)

	await tween_in.finished
	_is_animating = false
	_focus_first_button()


## Finalização animada da seleção e retorno à Catedral
func _animate_finish_selection(selected_idx: int) -> void:
	var selected_btn: Button = _buttons[selected_idx] if selected_idx < _buttons.size() else null

	var tween := create_tween()
	if selected_btn != null:
		tween.tween_property(selected_btn, "scale", Vector2(1.08, 1.08), 0.15)
		tween.tween_property(selected_btn, "scale", Vector2.ONE, 0.15)

	await tween.finished

	# Salva todos os dados no GameManager para persistir na Catedral
	if player != null and GameManager != null:
		GameManager.save_player_data(player)

	completed.emit(chosen_curse, chosen_improvement)

	var fade_out := create_tween()
	fade_out.set_parallel(true)
	if background_rect != null:
		fade_out.tween_property(background_rect, "modulate:a", 0.0, 0.5)
	if center_container != null:
		fade_out.tween_property(center_container, "modulate:a", 0.0, 0.5)

	await fade_out.finished
	visible = false

	if SceneSystem != null:
		SceneSystem.change_scene(cathedral_scene, 0.5, 0.9)
	else:
		get_tree().change_scene_to_file(cathedral_scene)


func _focus_first_button() -> void:
	if btn_card_0 != null and btn_card_0.is_inside_tree() and btn_card_0.visible:
		btn_card_0.grab_focus()


# =============================================================================
# MÉTODOS DE APLICAÇÃO (ONDE O USUÁRIO PODE COMPLEMENTAR)
# =============================================================================

## Aplica a maldição escolhida ao jogador.
## O desenvolvedor pode complementar com novos efeitos no match abaixo.
func _apply_curse(curse: Dictionary) -> void:
	if player == null:
		_find_player()
	if player == null:
		return

	# Incrementa o status de Maldições do protagonista (+1 slot de Mente)
	player.curses += 1
	player.acquired_curses.append(curse.get("id", ""))

	# [ONDE O USUÁRIO PODE COMPLEMENTAR A LÓGICA DE CADA MALDIÇÃO]:
	match curse.get("id", ""):
		"curse_1":
			pass
		"curse_2":
			pass
		"curse_3":
			pass


## Aplica a melhoria escolhida ao jogador.
## O desenvolvedor pode complementar com novos efeitos no match abaixo.
func _apply_improvement(imp: Dictionary) -> void:
	if player == null:
		_find_player()
	if player == null:
		return

	player.acquired_improvements.append(imp.get("id", ""))

	# [ONDE O USUÁRIO PODE COMPLEMENTAR A LÓGICA DE CADA MELHORIA]:
	match imp.get("id", ""):
		"improvement_1":
			pass
		"improvement_2":
			pass
		"improvement_3":
			pass
