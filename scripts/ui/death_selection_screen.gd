## ============================================================================
## INTERFACE: DeathSelectionScreen (Tela de Maldições e Melhorias Pós-Morte)
## ============================================================================
## RESPONSABILIDADE:
## - Exibida quando o protagonista morre em batalha para o Tharagon.
## - Exibe a contagem atual de runs (quantas vezes morreu para Tharagon).
## - Fluxo em 2 etapas sequenciais:
##     Etapa 1: Apresenta 3 opções de MALDIÇÕES para o jogador escolher uma.
##              - Limite máximo: 3 Maldições (rege os 3 slots de Mente).
##              - Se o jogador já possuir 3 maldições, ele pode escolher uma
##                nova maldição e selecionar qual das 3 atuais deseja SUBSTITUIR,
##                ou optar por manter as maldições atuais.
##     Etapa 2: Apresenta 3 opções de MELHORIAS para o jogador escolher uma.
##              - Limite máximo: 3 Melhorias.
##              - Se o jogador já possuir 3 melhorias, ele pode escolher uma
##                nova melhoria e selecionar qual das atuais deseja SUBSTITUIR,
##                ou optar por manter as melhorias atuais.
## - Permite ao desenvolvedor complementar facilmente novas maldições e melhorias.
## - Ao final, salva os status no GameManager e transiciona para a Catedral.
## ============================================================================
class_name DeathSelectionScreen
extends CanvasLayer

signal curse_selected(curse_data: Dictionary)
signal improvement_selected(improvement_data: Dictionary)
signal completed(curse_data: Dictionary, improvement_data: Dictionary)

const MAX_CURSES: int = 3
const MAX_IMPROVEMENTS: int = 3

enum Step {
	CURSES,
	SWAP_CURSE,
	IMPROVEMENTS,
	SWAP_IMPROVEMENT,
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
		"tag": "+1 Slot Mente & +1 Ponto Cabana",
		"description": "Espaço reservado para a primeira Maldição.\nAmplia a Mente e concede +1 Ponto para a Cabana.",
		"icon": "🔮"
	},
	{
		"id": "curse_2",
		"name": "Maldição II",
		"tag": "+1 Slot Mente & +1 Ponto Cabana",
		"description": "Espaço reservado para a segunda Maldição.\nAmplia a Mente e concede +1 Ponto para a Cabana.",
		"icon": "🩸"
	},
	{
		"id": "curse_3",
		"name": "Maldição III",
		"tag": "+1 Slot Mente & +1 Ponto Cabana",
		"description": "Espaço reservado para a terceira Maldição.\nAmplia a Mente e concede +1 Ponto para a Cabana.",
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

@onready var btn_skip_or_keep: Button = $CenterContainer/PanelContainer/VBox/ActionsContainer/BtnSkipOrKeep
@onready var btn_cancel_swap: Button = $CenterContainer/PanelContainer/VBox/ActionsContainer/BtnCancelSwap

var current_step: Step = Step.CURSES
var player: CharacterBody2D = null
var chosen_curse: Dictionary = {}
var chosen_improvement: Dictionary = {}
var pending_new_curse: Dictionary = {}
var pending_new_improvement: Dictionary = {}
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

	if btn_skip_or_keep != null:
		btn_skip_or_keep.pressed.connect(_on_skip_or_keep_pressed)

	if btn_cancel_swap != null:
		btn_cancel_swap.pressed.connect(_on_cancel_swap_pressed)


## Inicia a exibição da tela de seleção após a morte
func show_screen(target_player: CharacterBody2D = null) -> void:
	if target_player != null:
		player = target_player
	elif player == null:
		_find_player()

	current_step = Step.CURSES
	chosen_curse = {}
	chosen_improvement = {}
	pending_new_curse = {}
	pending_new_improvement = {}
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
	var run_count: int = player.get("run") if player != null and "run" in player else 1
	var current_curses_count: int = player.get("curses") if player != null and "curses" in player else 2

	if badge_label != null:
		badge_label.text = "✦ SACRIFÍCIO PROFANO — MORTE #%d PARA THARAGON ✦" % run_count
		badge_label.modulate = Color(1.0, 0.45, 0.45)

	if title_label != null:
		title_label.text = "ESCOLHA SUA MALDIÇÃO"
		title_label.modulate = Color(1.0, 0.85, 0.85)

	if step_label != null:
		step_label.text = "Etapa 1 de 2: Maldições (Possui %d de %d)" % [current_curses_count, MAX_CURSES]
		step_label.modulate = Color(0.9, 0.5, 0.6)

	if btn_cancel_swap != null:
		btn_cancel_swap.visible = false

	if btn_skip_or_keep != null:
		btn_skip_or_keep.visible = true
		if current_curses_count >= MAX_CURSES:
			btn_skip_or_keep.text = "⏭️ Manter Maldições Atuais (Pular Troca)"
		else:
			btn_skip_or_keep.text = "⏭️ Pular Escolha de Maldição"

	if subtitle_label != null:
		if current_curses_count >= MAX_CURSES:
			subtitle_label.text = "Limite de %d Maldições atingido! Substitua uma das suas atuais por uma nova e ganhe +1 Ponto de Melhoria da Cabana." % MAX_CURSES
		else:
			subtitle_label.text = "Toda maldição concede +1 Slot de Mente e +1 Ponto de Melhoria da Cabana (Limite: %d maldições)." % MAX_CURSES

	_populate_cards(curse_options)


## Configura a tela para escolher qual maldição atual será substituída
func _setup_swap_curse_step() -> void:
	current_step = Step.SWAP_CURSE

	if title_label != null:
		title_label.text = "SUBSTITUIR MALDIÇÃO ATIVA"
		title_label.modulate = Color(1.0, 0.65, 0.45)

	if step_label != null:
		step_label.text = "Substituindo por: %s" % pending_new_curse.get("name", "Nova Maldição")
		step_label.modulate = Color(1.0, 0.75, 0.3)

	if subtitle_label != null:
		subtitle_label.text = "Selecione qual das suas maldições ativas abaixo você deseja REMOVER para dar lugar a '%s' (ganha +1 Ponto da Cabana):" % pending_new_curse.get("name", "")

	if btn_cancel_swap != null:
		btn_cancel_swap.visible = true
		btn_cancel_swap.text = "↩️ Voltar / Escolher Outra Maldição"

	if btn_skip_or_keep != null:
		btn_skip_or_keep.visible = false

	var current_cards: Array[Dictionary] = _get_player_curses_as_dictionaries()
	_populate_cards(current_cards, true)


## Configura os dados visuais da Etapa 2: Melhorias
func _setup_improvements_step() -> void:
	current_step = Step.IMPROVEMENTS
	var current_improvements_count: int = _get_player_improvements_count()
	var pts: int = player.get("upgrade_points") if player != null and "upgrade_points" in player else 0

	if badge_label != null:
		badge_label.text = "✦ DÁDIVA DA DETERMINAÇÃO (+1 PONTO DA CABANA OBTIDO | TOTAL: %d) ✦" % pts
		badge_label.modulate = Color(1.0, 0.85, 0.3)

	if title_label != null:
		title_label.text = "ESCOLHA SUA MELHORIA"
		title_label.modulate = Color(1.0, 0.95, 0.8)

	if step_label != null:
		step_label.text = "Etapa 2 de 2: Melhorias (Possui %d de %d)" % [current_improvements_count, MAX_IMPROVEMENTS]
		step_label.modulate = Color(0.4, 0.85, 1.0)

	if btn_cancel_swap != null:
		btn_cancel_swap.visible = false

	if btn_skip_or_keep != null:
		btn_skip_or_keep.visible = true
		if current_improvements_count >= MAX_IMPROVEMENTS:
			btn_skip_or_keep.text = "⏭️ Manter Melhorias Atuais (Pular Troca)"
		else:
			btn_skip_or_keep.text = "⏭️ Pular Escolha de Melhoria"

	if subtitle_label != null:
		if current_improvements_count >= MAX_IMPROVEMENTS:
			subtitle_label.text = "Limite de %d Melhorias atingido! Escolha uma nova melhoria abaixo para SUBSTITUIR uma das suas atuais, ou mantenha as atuais." % MAX_IMPROVEMENTS
		else:
			subtitle_label.text = "A perseverança diante de Tharagon revela novos dons. Selecione uma melhoria para fortalecer Pierro (Limite: %d)." % MAX_IMPROVEMENTS

	_populate_cards(improvement_options)


## Configura a tela para escolher qual melhoria atual será substituída
func _setup_swap_improvement_step() -> void:
	current_step = Step.SWAP_IMPROVEMENT

	if title_label != null:
		title_label.text = "SUBSTITUIR MELHORIA ATIVA"
		title_label.modulate = Color(0.6, 0.9, 1.0)

	if step_label != null:
		step_label.text = "Substituindo por: %s" % pending_new_improvement.get("name", "Nova Melhoria")
		step_label.modulate = Color(0.4, 0.95, 0.8)

	if subtitle_label != null:
		subtitle_label.text = "Selecione qual das suas melhorias ativas abaixo você deseja REMOVER para dar lugar a '%s':" % pending_new_improvement.get("name", "")

	if btn_cancel_swap != null:
		btn_cancel_swap.visible = true
		btn_cancel_swap.text = "↩️ Voltar / Escolher Outra Melhoria"

	if btn_skip_or_keep != null:
		btn_skip_or_keep.visible = false

	var current_cards: Array[Dictionary] = _get_player_improvements_as_dictionaries()
	_populate_cards(current_cards, true)


## Preenche o conteúdo dos 3 cards com a lista de dados passada
func _populate_cards(items: Array[Dictionary], is_swap_mode: bool = false) -> void:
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
				if is_swap_mode:
					tag_lbl.text = "⚠️ Clique para Substituir"
					tag_lbl.modulate = Color(1.0, 0.6, 0.4)
				else:
					tag_lbl.text = item.get("tag", "")
					tag_lbl.modulate = Color(1.0, 1.0, 1.0)
			if desc_lbl != null:
				desc_lbl.text = item.get("description", "")
		else:
			btn.visible = false


## Manipula o clique em um dos 3 cards de acordo com o passo atual
func _on_card_pressed(idx: int) -> void:
	if _is_animating:
		return

	match current_step:
		Step.CURSES:
			if idx >= 0 and idx < curse_options.size():
				var selected: Dictionary = curse_options[idx]
				var current_curses_count: int = player.get("curses") if player != null and "curses" in player else 2

				if current_curses_count >= MAX_CURSES:
					# Limite atingido: entra na etapa de escolha de qual maldição atual substituir
					pending_new_curse = selected
					_animate_transition(Callable(self, "_setup_swap_curse_step"))
				else:
					# Adiciona a maldição diretamente
					_is_animating = true
					chosen_curse = selected
					_apply_curse(chosen_curse, -1)
					curse_selected.emit(chosen_curse)
					_animate_transition(Callable(self, "_setup_improvements_step"))

		Step.SWAP_CURSE:
			var active_curses: Array = player.get("acquired_curses") if player != null and "acquired_curses" in player else []
			if idx >= 0 and idx < active_curses.size():
				_is_animating = true
				chosen_curse = pending_new_curse
				_apply_curse(chosen_curse, idx)
				curse_selected.emit(chosen_curse)
				_animate_transition(Callable(self, "_setup_improvements_step"))

		Step.IMPROVEMENTS:
			if idx >= 0 and idx < improvement_options.size():
				var selected: Dictionary = improvement_options[idx]
				var current_improvements_count: int = _get_player_improvements_count()

				if current_improvements_count >= MAX_IMPROVEMENTS:
					# Limite atingido: entra na etapa de escolha de qual melhoria atual substituir
					pending_new_improvement = selected
					_animate_transition(Callable(self, "_setup_swap_improvement_step"))
				else:
					# Adiciona a melhoria diretamente
					_is_animating = true
					chosen_improvement = selected
					_apply_improvement(chosen_improvement, -1)
					improvement_selected.emit(chosen_improvement)
					_animate_finish_selection(idx)

		Step.SWAP_IMPROVEMENT:
			var active_imps: Array = player.get("acquired_improvements") if player != null and "acquired_improvements" in player else []
			if idx >= 0 and idx < active_imps.size():
				_is_animating = true
				chosen_improvement = pending_new_improvement
				_apply_improvement(chosen_improvement, idx)
				improvement_selected.emit(chosen_improvement)
				_animate_finish_selection(idx)


## Ação do botão Pular / Manter Atuais
func _on_skip_or_keep_pressed() -> void:
	if _is_animating:
		return

	if current_step == Step.CURSES or current_step == Step.SWAP_CURSE:
		_animate_transition(Callable(self, "_setup_improvements_step"))
	elif current_step == Step.IMPROVEMENTS or current_step == Step.SWAP_IMPROVEMENT:
		_animate_finish_selection(-1)


## Ação do botão Cancelar Troca / Voltar
func _on_cancel_swap_pressed() -> void:
	if _is_animating:
		return

	if current_step == Step.SWAP_CURSE:
		_animate_transition(Callable(self, "_setup_curses_step"))
	elif current_step == Step.SWAP_IMPROVEMENT:
		_animate_transition(Callable(self, "_setup_improvements_step"))


## Transição suave com fade entre telas
func _animate_transition(next_step_callable: Callable) -> void:
	_is_animating = true
	var tween := create_tween()
	if cards_container != null:
		tween.tween_property(cards_container, "modulate:a", 0.0, 0.2)

	await tween.finished
	next_step_callable.call()

	var tween_in := create_tween()
	if cards_container != null:
		cards_container.modulate.a = 0.0
		tween_in.tween_property(cards_container, "modulate:a", 1.0, 0.25)

	await tween_in.finished
	_is_animating = false
	_focus_first_button()


## Finalização animada da seleção e retorno à Catedral
func _animate_finish_selection(selected_idx: int) -> void:
	var selected_btn: Button = _buttons[selected_idx] if selected_idx >= 0 and selected_idx < _buttons.size() else null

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
		fade_out.tween_property(background_rect, "modulate:a", 0.0, 0.45)
	if center_container != null:
		fade_out.tween_property(center_container, "modulate:a", 0.0, 0.45)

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
# MÉTODOS DE SUPORTE A DADOS E SUBSTITUIÇÃO
# =============================================================================

func _get_player_curses_as_dictionaries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if player == null or not ("acquired_curses" in player):
		return result

	var active_curses: Array = player.acquired_curses
	for i in range(active_curses.size()):
		var item: Variant = active_curses[i]
		if item is Dictionary:
			result.append(item)
		else:
			var curse_id: String = str(item)
			var found_dict: Dictionary = _find_curse_dict_by_id(curse_id)
			if found_dict.is_empty():
				result.append({
					"id": curse_id,
					"name": "Maldição Ativa %d" % (i + 1),
					"tag": "Slot de Mente %d" % (i + 1),
					"description": "Maldição atualmente ativa em Pierro.",
					"icon": "🔮"
				})
			else:
				result.append(found_dict)
	return result


func _find_curse_dict_by_id(c_id: String) -> Dictionary:
	for c in curse_options:
		if c.get("id", "") == c_id:
			return c
	return {}


func _get_player_improvements_as_dictionaries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if player == null or not ("acquired_improvements" in player):
		return result

	var active_imps: Array = player.acquired_improvements
	for i in range(active_imps.size()):
		var item: Variant = active_imps[i]
		if item is Dictionary:
			result.append(item)
		else:
			var imp_id: String = str(item)
			var found_dict: Dictionary = _find_improvement_dict_by_id(imp_id)
			if found_dict.is_empty():
				result.append({
					"id": imp_id,
					"name": "Melhoria Ativa %d" % (i + 1),
					"tag": "Dádiva Ativa",
					"description": "Melhoria atualmente ativa em Pierro.",
					"icon": "✨"
				})
			else:
				result.append(found_dict)
	return result


func _find_improvement_dict_by_id(imp_id: String) -> Dictionary:
	for imp in improvement_options:
		if imp.get("id", "") == imp_id:
			return imp
	return {}


func _get_player_improvements_count() -> int:
	if player != null and "acquired_improvements" in player:
		return player.acquired_improvements.size()
	return 0


# =============================================================================
# MÉTODOS DE APLICAÇÃO (ONDE O USUÁRIO PODE COMPLEMENTAR)
# =============================================================================

## Aplica ou substitui a maldição no jogador.
## Se replaced_index >= 0, substitui a maldição na posição especificada.
func _apply_curse(curse: Dictionary, replaced_index: int = -1) -> void:
	if player == null:
		_find_player()
	if player == null:
		return

	if not ("acquired_curses" in player):
		return

	if replaced_index >= 0 and replaced_index < player.acquired_curses.size():
		# Substitui uma maldição ativa existente
		player.acquired_curses[replaced_index] = curse
	else:
		# Adiciona uma nova maldição respeitando o limite de 3
		player.acquired_curses.append(curse)
		player.curses = mini(MAX_CURSES, player.curses + 1)

	# Ao escolher uma maldição, o jogador também ganha +1 Ponto de Melhoria da Cabana/Barraca
	if "upgrade_points" in player:
		player.upgrade_points += 1
		EventBus.player_stats_changed.emit(player)

	# [ONDE O USUÁRIO PODE COMPLEMENTAR A LÓGICA DE CADA MALDIÇÃO]:
	match curse.get("id", ""):
		"curse_1":
			pass
		"curse_2":
			pass
		"curse_3":
			pass


## Aplica ou substitui a melhoria no jogador.
## Se replaced_index >= 0, substitui a melhoria na posição especificada.
func _apply_improvement(imp: Dictionary, replaced_index: int = -1) -> void:
	if player == null:
		_find_player()
	if player == null:
		return

	if not ("acquired_improvements" in player):
		return

	if replaced_index >= 0 and replaced_index < player.acquired_improvements.size():
		# Substitui uma melhoria ativa existente
		player.acquired_improvements[replaced_index] = imp
	else:
		# Adiciona uma nova melhoria respeitando o limite de 3
		if player.acquired_improvements.size() < MAX_IMPROVEMENTS:
			player.acquired_improvements.append(imp)
		else:
			player.acquired_improvements[0] = imp

	# [ONDE O USUÁRIO PODE COMPLEMENTAR A LÓGICA DE CADA MELHORIA]:
	match imp.get("id", ""):
		"improvement_1":
			pass
		"improvement_2":
			pass
		"improvement_3":
			pass
