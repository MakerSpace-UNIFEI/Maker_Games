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
# Todas são acumulativas, exceto as definitivas (cumulative: false).
# =============================================================================
var curse_options: Array[Dictionary] = [
	{
		"id": "curse_less_vision",
		"name": "Névoa da Cegueira",
		"tag": "Acumulativa | +1 Ponto Cabana",
		"description": "Diminui a área que você vê dando zoom na câmera (+35% zoom por acúmulo).",
		"icon": "👁️",
		"cumulative": true
	},
	{
		"id": "curse_no_shield",
		"name": "Voto Sem Escudo",
		"tag": "Definitiva | +1 Ponto Cabana",
		"description": "Impede permanentemente você de usar ou equipar Escudos.",
		"icon": "🛡️",
		"cumulative": false
	},
	{
		"id": "curse_no_voice_magic",
		"name": "Silêncio Profano",
		"tag": "Definitiva | +1 Ponto Cabana",
		"description": "Impede permanentemente você de usar Magias de Voz [1, 2, 3].",
		"icon": "🔇",
		"cumulative": false
	},
	{
		"id": "curse_no_symbol_magic",
		"name": "Mente Selada",
		"tag": "Definitiva | +1 Ponto Cabana",
		"description": "Impede permanentemente você de usar Magias de Símbolos [R].",
		"icon": "🚫",
		"cumulative": false
	},
	{
		"id": "curse_less_health",
		"name": "Sangue Drenado",
		"tag": "Acumulativa | +1 Ponto Cabana",
		"description": "Diminui sua Vida Máxima em 20 pontos por acúmulo.",
		"icon": "🩸",
		"cumulative": true
	}
]

# =============================================================================
# [CUSTOMIZÁVEL PELO USUÁRIO] - OPÇÕES DE MELHORIAS
# Acumulativas, sendo o Braço Extra limitado a no máximo 2 braços extras.
# =============================================================================
var improvement_options: Array[Dictionary] = [
	{
		"id": "imp_phys_damage",
		"name": "Força Brutal",
		"tag": "Acumulativa (+50% Dano Físico)",
		"description": "Causa +50% mais dano físico (Arco e Espada) por acúmulo.",
		"icon": "⚔️",
		"cumulative": true
	},
	{
		"id": "imp_magic_damage",
		"name": "Poder Arcano",
		"tag": "Acumulativa (+100% Dano Mágico)",
		"description": "Aumenta em +100% o dano mágico (Voz e Símbolos) por acúmulo.",
		"icon": "✨",
		"cumulative": true
	},
	{
		"id": "imp_extra_arm",
		"name": "Braço Extra",
		"tag": "Máx. 2 Braços Extras",
		"description": "Aumenta +1 espaço de braço (máx. 2 extras). Usar mais espadas aumenta o dano e permite equipar mais itens de uma vez.",
		"icon": "🦾",
		"cumulative": true,
		"max_stacks": 2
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
	var total_acquired_curses: int = player.acquired_curses.size() if player != null and "acquired_curses" in player else 0

	if badge_label != null:
		badge_label.text = "✦ SACRIFÍCIO PROFANO — MORTE #%d PARA THARAGON ✦" % run_count
		badge_label.modulate = Color(1.0, 0.45, 0.45)

	if title_label != null:
		title_label.text = "ESCOLHA SUA MALDIÇÃO"
		title_label.modulate = Color(1.0, 0.85, 0.85)

	if step_label != null:
		step_label.text = "Etapa 1 de 2: Maldições (Maldições acumuladas: %d)" % total_acquired_curses
		step_label.modulate = Color(0.9, 0.5, 0.6)

	if btn_cancel_swap != null:
		btn_cancel_swap.visible = false

	if btn_skip_or_keep != null:
		btn_skip_or_keep.visible = true
		btn_skip_or_keep.text = "⏭️ Pular Escolha de Maldição"

	if subtitle_label != null:
		subtitle_label.text = "Toda maldição concede +1 Ponto de Melhoria da Cabana (e +1 Slot de Mente até 3). Maldições acumulativas somam seus efeitos; definitivas só podem ser escolhidas 1 vez."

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
		step_label.text = "Etapa 2 de 2: Melhorias (Melhorias acumuladas: %d)" % current_improvements_count
		step_label.modulate = Color(0.4, 0.85, 1.0)

	if btn_cancel_swap != null:
		btn_cancel_swap.visible = false

	if btn_skip_or_keep != null:
		btn_skip_or_keep.visible = true
		btn_skip_or_keep.text = "⏭️ Pular Escolha de Melhoria"

	if subtitle_label != null:
		subtitle_label.text = "A perseverança diante de Tharagon revela novos dons. Melhorias de dano são acumulativas; Braço Extra acumula até 2 braços extras."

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


func _ensure_card_buttons(count: int) -> void:
	if cards_container == null or btn_card_0 == null:
		return
	while _buttons.size() < count:
		var new_idx: int = _buttons.size()
		var clone: Button = btn_card_0.duplicate(0) as Button
		clone.name = "Card%d" % new_idx
		for conn in clone.pressed.get_connections():
			clone.pressed.disconnect(conn["callable"])
		cards_container.add_child(clone)
		clone.pressed.connect(_on_card_pressed.bind(new_idx))
		_buttons.append(clone)


func _is_item_locked(item: Dictionary) -> bool:
	if player == null:
		return false
	var item_id: String = str(item.get("id", ""))
	if current_step == Step.CURSES:
		var is_cumulative: bool = item.get("cumulative", true)
		var stacks: int = player.count_curse_id(item_id) if player.has_method("count_curse_id") else 0
		if not is_cumulative and stacks > 0:
			return true
	elif current_step == Step.IMPROVEMENTS:
		var max_stacks: int = int(item.get("max_stacks", 0))
		var stacks: int = player.count_improvement_id(item_id) if player.has_method("count_improvement_id") else 0
		if max_stacks > 0 and stacks >= max_stacks:
			return true
	return false


## Preenche o conteúdo dos cards com a lista de dados passada
func _populate_cards(items: Array[Dictionary], is_swap_mode: bool = false) -> void:
	_ensure_card_buttons(items.size())
	var card_min_width: float = 175.0 if items.size() > 3 else 250.0

	for i in range(_buttons.size()):
		var btn: Button = _buttons[i]
		if btn == null:
			continue

		if i < items.size():
			btn.visible = true
			btn.custom_minimum_size = Vector2(card_min_width, 220.0)
			var item: Dictionary = items[i]
			var item_id: String = str(item.get("id", ""))
			var locked: bool = (not is_swap_mode) and _is_item_locked(item)
			btn.disabled = locked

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
				elif locked:
					if current_step == Step.CURSES:
						tag_lbl.text = "✓ Definitiva (Já Ativa)"
					else:
						var max_s: int = int(item.get("max_stacks", 2))
						tag_lbl.text = "✓ Máximo Atingido (%d/%d)" % [max_s, max_s]
					tag_lbl.modulate = Color(0.55, 0.9, 0.55)
				else:
					var base_tag: String = item.get("tag", "")
					var stacks: int = 0
					if player != null:
						if current_step == Step.CURSES and player.has_method("count_curse_id"):
							stacks = player.count_curse_id(item_id)
						elif current_step == Step.IMPROVEMENTS and player.has_method("count_improvement_id"):
							stacks = player.count_improvement_id(item_id)
					if stacks > 0:
						tag_lbl.text = "%s [x%d]" % [base_tag, stacks]
					else:
						tag_lbl.text = base_tag
					tag_lbl.modulate = Color(1.0, 1.0, 1.0)
			if desc_lbl != null:
				desc_lbl.text = item.get("description", "")
		else:
			btn.visible = false


## Manipula o clique em um dos cards de acordo com o passo atual
func _on_card_pressed(idx: int) -> void:
	if _is_animating:
		return

	match current_step:
		Step.CURSES:
			if idx >= 0 and idx < curse_options.size():
				var selected: Dictionary = curse_options[idx]
				if _is_item_locked(selected):
					return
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
				if _is_item_locked(selected):
					return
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
	for btn in _buttons:
		if btn != null and btn.is_inside_tree() and btn.visible and not btn.disabled:
			btn.grab_focus()
			return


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
# MÉTODOS DE APLICAÇÃO DE MALDIÇÕES E MELHORIAS
# =============================================================================

## Aplica ou substitui a maldição no jogador.
## Maldições definitivas (cumulative == false) não se acumulam se já estiverem ativas.
func _apply_curse(curse: Dictionary, replaced_index: int = -1) -> void:
	if player == null:
		_find_player()
	if player == null or not ("acquired_curses" in player):
		return

	var c_id: String = str(curse.get("id", ""))
	var is_cumulative: bool = curse.get("cumulative", true)
	if not is_cumulative and player.has_method("has_curse_id") and player.has_curse_id(c_id):
		return

	if replaced_index >= 0 and replaced_index < player.acquired_curses.size():
		player.acquired_curses[replaced_index] = curse.duplicate()
	else:
		player.acquired_curses.append(curse.duplicate())
		player.curses = mini(MAX_CURSES, player.curses + 1)

	# Ao escolher uma maldição, o jogador também ganha +1 Ponto de Melhoria da Cabana/Barraca
	if "upgrade_points" in player:
		player.upgrade_points += 1

	if player.has_method("recalculate_stats"):
		player.recalculate_stats(true)
	else:
		EventBus.player_stats_changed.emit(player)


## Aplica ou substitui a melhoria no jogador.
## Respeita limite de acúmulos quando definido (ex: imp_extra_arm = máx. 2 braços extras).
func _apply_improvement(imp: Dictionary, replaced_index: int = -1) -> void:
	if player == null:
		_find_player()
	if player == null or not ("acquired_improvements" in player):
		return

	var imp_id: String = str(imp.get("id", ""))
	var max_stacks: int = int(imp.get("max_stacks", 0))
	if max_stacks > 0 and player.has_method("count_improvement_id") and player.count_improvement_id(imp_id) >= max_stacks:
		return

	if replaced_index >= 0 and replaced_index < player.acquired_improvements.size():
		player.acquired_improvements[replaced_index] = imp.duplicate()
	else:
		player.acquired_improvements.append(imp.duplicate())

	if player.has_method("recalculate_stats"):
		player.recalculate_stats(true)
	else:
		EventBus.player_stats_changed.emit(player)

