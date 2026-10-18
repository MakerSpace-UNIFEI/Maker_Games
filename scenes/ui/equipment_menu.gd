## ============================================================================
## INTERFACE DE USUÁRIO: EquipmentMenu (Menu da Barraca)
## ============================================================================
## RESPONSABILIDADE:
## - Exibe a janela retangular de equipamentos sobreposta à tela do jogo.
## - Mantém as bordas transparentes para permitir visualização do fundo.
## - Permite fechar a qualquer momento pressionando ESC ou clicando no botão 'X'.
## - Pausa o jogo em segundo plano enquanto estiver aberto.
## - Permite ao jogador:
##     1. Escolher equipamentos para cada braço (Espada, Escudo, Arco, Catalisador).
##     2. Escolher magias de Mente para os slots liberados por Maldições (`curses`).
##     3. Adquirir e ativar Melhorias passivas usando Pontos de Melhoria (`upgrade_points`).
## ============================================================================
class_name EquipmentMenu
extends CanvasLayer

signal menu_opened
signal menu_closed

@onready var btn_close: Button = $Backdrop/WindowPanel/VBoxContainer/Header/BtnClose
@onready var window_panel: PanelContainer = $Backdrop/WindowPanel

# Nós da Coluna Braços
@onready var opt_arm_left: OptionButton = $Backdrop/WindowPanel/VBoxContainer/ContentArea/Columns/ColArms/ArmLeftBox/OptArmLeft
@onready var opt_arm_right: OptionButton = $Backdrop/WindowPanel/VBoxContainer/ContentArea/Columns/ColArms/ArmRightBox/OptArmRight
@onready var lbl_arms_desc: Label = $Backdrop/WindowPanel/VBoxContainer/ContentArea/Columns/ColArms/ArmsDescLabel

# Nós da Coluna Mente
@onready var lbl_curses_info: Label = $Backdrop/WindowPanel/VBoxContainer/ContentArea/Columns/ColMind/CursesInfoLabel
@onready var mind_slots_container: VBoxContainer = $Backdrop/WindowPanel/VBoxContainer/ContentArea/Columns/ColMind/MindSlotsContainer
@onready var lbl_mind_desc: Label = $Backdrop/WindowPanel/VBoxContainer/ContentArea/Columns/ColMind/MindDescLabel

# Nós da Coluna Melhorias
@onready var lbl_points_info: Label = $Backdrop/WindowPanel/VBoxContainer/ContentArea/Columns/ColPerks/PointsInfoLabel
@onready var perks_container: VBoxContainer = $Backdrop/WindowPanel/VBoxContainer/ContentArea/Columns/ColPerks/PerksListContainer
@onready var btn_add_test_point: Button = $Backdrop/WindowPanel/VBoxContainer/ContentArea/Columns/ColPerks/BtnAddPoint

var is_open: bool = false
var player: Pierro = null

var _catalog: Dictionary = {}
var _arm_keys: Array[String] = ["sword", "shield", "bow", "catalyst"]
var _spell_keys: Array[String] = ["spell_voice_wind", "spell_conjure_fire"]
var _perk_keys: Array[String] = ["perk_vitality", "perk_swiftness"]


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_catalog = Upgrade.get_catalog()

	if btn_close != null:
		btn_close.pressed.connect(close)

	if btn_add_test_point != null:
		btn_add_test_point.pressed.connect(_on_add_test_point_pressed)

	_setup_arms_options()


func _find_player() -> void:
	if player != null and is_instance_valid(player):
		return

	if get_tree() != null and get_tree().current_scene != null:
		var found: Node = get_tree().current_scene.find_child("Pierro", true, false)
		if found == null:
			found = get_tree().current_scene.find_child("CharacterBody2D", true, false)
		if found != null and found is Pierro:
			player = found as Pierro


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.is_echo() and event.keycode == KEY_ESCAPE):
		if is_open:
			get_viewport().set_input_as_handled()
			close()
	elif event is InputEventKey and event.pressed and not event.is_echo() and (event.keycode == KEY_B or event.keycode == KEY_TAB):
		get_viewport().set_input_as_handled()
		toggle()


func open() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	get_tree().paused = true

	_find_player()
	_refresh_ui()

	menu_opened.emit()


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	get_tree().paused = false
	menu_closed.emit()


func toggle() -> void:
	if is_open:
		close()
	else:
		open()


# =============================================================================
# CONFIGURAÇÃO E ATUALIZAÇÃO DA UI
# =============================================================================
func _setup_arms_options() -> void:
	if opt_arm_left == null or opt_arm_right == null:
		return

	opt_arm_left.clear()
	opt_arm_right.clear()

	for key in _arm_keys:
		if _catalog.has(key):
			var up: Upgrade = _catalog[key]
			opt_arm_left.add_item(up.name)
			opt_arm_right.add_item(up.name)

	if not opt_arm_left.item_selected.is_connected(_on_arm_left_selected):
		opt_arm_left.item_selected.connect(_on_arm_left_selected)
	if not opt_arm_right.item_selected.is_connected(_on_arm_right_selected):
		opt_arm_right.item_selected.connect(_on_arm_right_selected)


func _refresh_ui() -> void:
	if player == null:
		return

	# 1. Braços
	_sync_arms_selection()

	# 2. Mente (baseado em Maldições)
	_sync_mind_slots()

	# 3. Melhorias (baseado em Pontos de Melhoria)
	_sync_perks()


func _sync_arms_selection() -> void:
	if opt_arm_left == null or opt_arm_right == null:
		return

	# Braço Esquerdo
	var left_id: String = player.arm_left.id if player.arm_left != null else "sword"
	var left_idx: int = _arm_keys.find(left_id)
	if left_idx >= 0:
		opt_arm_left.select(left_idx)

	# Braço Direito
	var right_id: String = player.arm_right.id if player.arm_right != null else "shield"
	var right_idx: int = _arm_keys.find(right_id)
	if right_idx >= 0:
		opt_arm_right.select(right_idx)

	_update_arms_description()


func _update_arms_description() -> void:
	if lbl_arms_desc == null or player == null:
		return

	var left_text: String = player.arm_left.name if player.arm_left != null else "Vazio"
	var right_text: String = player.arm_right.name if player.arm_right != null else "Vazio"
	lbl_arms_desc.text = "Equipado:\n• Braço 1: %s\n• Braço 2: %s\n\nControles:\n• Espada: [Botão Esquerdo] / [J] | [Q] / [K]\n• Escudo: Segurar [E] / [F] / [C] / [Botão Meio]\n• Arco: [Botão Direito]\n• Catalisador: [R] (Conjuração)" % [left_text, right_text]


func _on_arm_left_selected(idx: int) -> void:
	if player == null or idx < 0 or idx >= _arm_keys.size():
		return
	var id: String = _arm_keys[idx]
	player.arm_left = _catalog.get(id, null)
	_update_arms_description()
	if GameManager != null:
		GameManager.save_player_data(player)


func _on_arm_right_selected(idx: int) -> void:
	if player == null or idx < 0 or idx >= _arm_keys.size():
		return
	var id: String = _arm_keys[idx]
	player.arm_right = _catalog.get(id, null)
	_update_arms_description()
	if GameManager != null:
		GameManager.save_player_data(player)


# =============================================================================
# SEÇÃO MENTE (MAGIAS E MALDIÇÕES)
# =============================================================================
func _sync_mind_slots() -> void:
	if lbl_curses_info != null and player != null:
		lbl_curses_info.text = "Maldições Atuais: %d (1 slot por maldição)" % player.curses

	if mind_slots_container == null or player == null:
		return

	for child in mind_slots_container.get_children():
		child.queue_free()

	# Garante que o array de magias tenha tamanho compatível com `curses`
	while player.mind_spells.size() < player.curses:
		player.mind_spells.append(null)

	for i in range(player.curses):
		var slot_box := HBoxContainer.new()
		slot_box.add_theme_constant_override("separation", 8)

		var lbl := Label.new()
		lbl.text = "Slot %d:" % (i + 1)
		lbl.custom_minimum_size = Vector2(55, 0)
		slot_box.add_child(lbl)

		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt.add_item("[Vazio]")

		var current_spell: Upgrade = player.mind_spells[i] if i < player.mind_spells.size() else null
		var selected_idx: int = 0

		var item_idx: int = 1
		for s_key in _spell_keys:
			var sp: Upgrade = _catalog.get(s_key, null)
			if sp != null:
				var label_txt: String = "%s (%s)" % [sp.name, "VOZ [1]" if sp.spell_type == Upgrade.SpellType.VOICE else "RITUAL [R]"]
				opt.add_item(label_txt)
				if current_spell != null and current_spell.id == sp.id:
					selected_idx = item_idx
				item_idx += 1

		opt.select(selected_idx)
		var slot_index: int = i
		opt.item_selected.connect(func(sel: int): _on_mind_spell_selected(slot_index, sel))
		slot_box.add_child(opt)

		mind_slots_container.add_child(slot_box)

	_update_mind_description()


func _on_mind_spell_selected(slot_index: int, selected_index: int) -> void:
	if player == null or slot_index >= player.mind_spells.size():
		return

	if selected_index == 0:
		player.mind_spells[slot_index] = null
	else:
		var key_idx: int = selected_index - 1
		if key_idx >= 0 and key_idx < _spell_keys.size():
			player.mind_spells[slot_index] = _catalog.get(_spell_keys[key_idx], null)

	_update_mind_description()
	if GameManager != null:
		GameManager.save_player_data(player)


func _update_mind_description() -> void:
	if lbl_mind_desc == null or player == null:
		return

	var text: String = "Magias Sintonizadas:\n"
	for i in range(player.curses):
		if i < player.mind_spells.size() and player.mind_spells[i] != null:
			var sp: Upgrade = player.mind_spells[i]
			text += "• Slot %d: %s\n" % [i + 1, sp.name]
			if sp.spell_type == Upgrade.SpellType.VOICE:
				text += "  (Voz [1]: Conjuração imediata, recarga %.1fs)\n" % sp.cooldown
			elif sp.spell_type == Upgrade.SpellType.CONJURATION:
				text += "  (Ritual [R]: Desacelera tempo. Código: %s)\n" % " -> ".join(sp.arrow_sequence)
		else:
			text += "• Slot %d: [Vazio]\n" % (i + 1)

	lbl_mind_desc.text = text


# =============================================================================
# SEÇÃO MELHORIAS (PASSIVAS E PONTOS)
# =============================================================================
func _sync_perks() -> void:
	if lbl_points_info != null and player != null:
		lbl_points_info.text = "Pontos de Melhorias: %d" % player.upgrade_points

	if perks_container == null or player == null:
		return

	for child in perks_container.get_children():
		child.queue_free()

	for p_key in _perk_keys:
		var perk: Upgrade = _catalog.get(p_key, null)
		if perk == null:
			continue

		var is_active: bool = false
		for act in player.active_perks:
			if act != null and act.id == perk.id:
				is_active = true
				break

		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 8)

		var lbl := Label.new()
		lbl.text = "%s\n(Custo: %d ponto)" % [perk.name, perk.point_cost]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13)
		box.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(95, 34)

		if is_active:
			btn.text = "Ativo ✓"
			btn.disabled = true
			btn.modulate = Color(0.4, 1.0, 0.5)
		else:
			btn.text = "Adquirir"
			btn.disabled = (player.upgrade_points < perk.point_cost)
			var cur_perk: Upgrade = perk
			btn.pressed.connect(func(): _unlock_perk(cur_perk))

		box.add_child(btn)
		perks_container.add_child(box)


func _unlock_perk(perk: Upgrade) -> void:
	if player == null or player.upgrade_points < perk.point_cost:
		return

	player.upgrade_points -= perk.point_cost
	player.active_perks.append(perk)

	# Aplica o bônus permanente de status no protagonista
	if perk.stat_type == "max_health":
		player.set_max_health(player.max_health + int(perk.stat_value), true)
	elif perk.stat_type == "speed":
		player.set_move_speed(player.speed + perk.stat_value)

	_refresh_ui()
	if GameManager != null:
		GameManager.save_player_data(player)


func _on_add_test_point_pressed() -> void:
	if player != null:
		player.upgrade_points += 1
		_refresh_ui()
