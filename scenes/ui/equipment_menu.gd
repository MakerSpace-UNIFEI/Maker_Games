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

@onready var col_arms: VBoxContainer = $Backdrop/WindowPanel/VBoxContainer/ContentArea/Columns/ColArms
@onready var arm_right_box: VBoxContainer = $Backdrop/WindowPanel/VBoxContainer/ContentArea/Columns/ColArms/ArmRightBox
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

var is_open: bool = false
var player: Pierro = null

var _catalog: Dictionary = {}
var _arm_keys: Array[String] = ["sword", "shield", "bow", "catalyst"]
var _extra_arm_boxes: Array[VBoxContainer] = []
var _extra_arm_opts: Array[OptionButton] = []
var _spell_keys: Array[String] = [
	"spell_voice_wind",
	"spell_voice_thunder",
	"spell_voice_fury",
	"spell_conjure_fire",
	"spell_conjure_sword",
	"spell_conjure_gravity"
]
var _perk_keys: Array[String] = [
	"perk_vitality",
	"perk_phys_damage",
	"perk_magic_damage",
	"perk_swiftness"
]


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_catalog = Upgrade.get_catalog()

	if btn_close != null:
		btn_close.pressed.connect(close)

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
func _populate_arm_option_button(opt: OptionButton) -> void:
	if opt == null:
		return
	opt.clear()
	var shield_forbidden: bool = player != null and player.has_method("is_shield_forbidden") and player.is_shield_forbidden()
	var idx: int = 0
	for key in _arm_keys:
		if _catalog.has(key):
			var up: Upgrade = _catalog[key]
			var item_text: String = up.name
			if key == "shield" and shield_forbidden:
				item_text += " (Proibido - Maldição)"
			opt.add_item(item_text)
			if key == "shield" and shield_forbidden:
				opt.set_item_disabled(idx, true)
			idx += 1


func _setup_arms_options() -> void:
	if opt_arm_left == null or opt_arm_right == null:
		return

	_populate_arm_option_button(opt_arm_left)
	_populate_arm_option_button(opt_arm_right)

	if not opt_arm_left.item_selected.is_connected(_on_arm_left_selected):
		opt_arm_left.item_selected.connect(_on_arm_left_selected)
	if not opt_arm_right.item_selected.is_connected(_on_arm_right_selected):
		opt_arm_right.item_selected.connect(_on_arm_right_selected)


func _ensure_extra_arm_ui() -> void:
	if col_arms == null or player == null:
		return

	var extra_count: int = clampi(player.extra_arm_slots, 0, Pierro.MAX_EXTRA_ARMS)
	while _extra_arm_boxes.size() < Pierro.MAX_EXTRA_ARMS:
		var slot_idx: int = _extra_arm_boxes.size()
		var box := VBoxContainer.new()
		box.name = "ExtraArmBox%d" % slot_idx

		var lbl := Label.new()
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.text = "Braço %d (Extra %d):" % [slot_idx + 3, slot_idx + 1]
		box.add_child(lbl)

		var opt := OptionButton.new()
		opt.name = "OptExtraArm%d" % slot_idx
		var bound_idx: int = slot_idx
		opt.item_selected.connect(func(sel: int): _on_extra_arm_selected(bound_idx, sel))
		box.add_child(opt)

		col_arms.add_child(box)
		if arm_right_box != null:
			col_arms.move_child(box, arm_right_box.get_index() + 1 + slot_idx)

		_extra_arm_boxes.append(box)
		_extra_arm_opts.append(opt)

	for i in range(_extra_arm_boxes.size()):
		var is_unlocked: bool = i < extra_count
		_extra_arm_boxes[i].visible = is_unlocked
		if is_unlocked:
			_populate_arm_option_button(_extra_arm_opts[i])


func _refresh_ui() -> void:
	if player == null:
		return

	if player.has_method("recalculate_stats"):
		player.recalculate_stats(false)

	# 1. Braços
	_sync_arms_selection()

	# 2. Mente (baseado em Maldições e limite de 3 Magias de Voz)
	_sync_mind_slots()

	# 3. Melhorias (baseado em Pontos de Melhoria)
	_sync_perks()


func _sync_arms_selection() -> void:
	if opt_arm_left == null or opt_arm_right == null or player == null:
		return

	_populate_arm_option_button(opt_arm_left)
	_populate_arm_option_button(opt_arm_right)
	_ensure_extra_arm_ui()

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

	# Braços Extras (até 2 extras)
	for i in range(mini(player.extra_arm_slots, _extra_arm_opts.size())):
		var extra_up: Upgrade = player.extra_arms[i] if i < player.extra_arms.size() else null
		var extra_id: String = extra_up.id if extra_up != null else "sword"
		var extra_idx: int = _arm_keys.find(extra_id)
		if extra_idx >= 0:
			_extra_arm_opts[i].select(extra_idx)

	_update_arms_description()


func _update_arms_description() -> void:
	if lbl_arms_desc == null or player == null:
		return

	var left_text: String = player.arm_left.name if player.arm_left != null else "Vazio"
	var right_text: String = player.arm_right.name if player.arm_right != null else "Vazio"
	var lines: Array[String] = [
		"Equipado (%d braços):" % player.get_total_arm_slots(),
		"• Braço 1: %s" % left_text,
		"• Braço 2: %s" % right_text
	]
	for i in range(player.extra_arm_slots):
		var ex_up: Upgrade = player.extra_arms[i] if i < player.extra_arms.size() else null
		var ex_name: String = ex_up.name if ex_up != null else "Vazio"
		lines.append("• Braço %d (Extra): %s" % [i + 3, ex_name])

	var sword_count: int = player.count_equipped_arm(Upgrade.ArmType.SWORD)
	if sword_count > 1:
		lines.append("⚔ Espadas Equipadas: %dx (Dano Espada x%.2f)" % [sword_count, player.get_sword_damage_multiplier()])

	lines.append("\nControles:")
	lines.append("• Espada: [Botão Esquerdo] / [J] | [Q] / [K]")
	lines.append("• Escudo: Segurar [E] / [F] / [C] / [Botão Meio]")
	lines.append("• Arco: [Botão Direito]")
	lines.append("• Catalisador: [R] (Conjuração)")
	lbl_arms_desc.text = "\n".join(lines)


func _on_arm_left_selected(idx: int) -> void:
	if player == null or idx < 0 or idx >= _arm_keys.size():
		return
	var id: String = _arm_keys[idx]
	if id == "shield" and player.is_shield_forbidden():
		_sync_arms_selection()
		return
	player.arm_left = _catalog.get(id, null)
	_update_arms_description()
	if GameManager != null:
		GameManager.save_player_data(player)


func _on_arm_right_selected(idx: int) -> void:
	if player == null or idx < 0 or idx >= _arm_keys.size():
		return
	var id: String = _arm_keys[idx]
	if id == "shield" and player.is_shield_forbidden():
		_sync_arms_selection()
		return
	player.arm_right = _catalog.get(id, null)
	_update_arms_description()
	if GameManager != null:
		GameManager.save_player_data(player)


func _on_extra_arm_selected(extra_slot_idx: int, item_idx: int) -> void:
	if player == null or extra_slot_idx < 0 or extra_slot_idx >= player.extra_arm_slots:
		return
	if item_idx < 0 or item_idx >= _arm_keys.size():
		return
	var id: String = _arm_keys[item_idx]
	if id == "shield" and player.is_shield_forbidden():
		_sync_arms_selection()
		return
	while player.extra_arms.size() <= extra_slot_idx:
		player.extra_arms.append(_catalog.get("sword", null))
	player.extra_arms[extra_slot_idx] = _catalog.get(id, null)
	_update_arms_description()
	if GameManager != null:
		GameManager.save_player_data(player)


# =============================================================================
# SEÇÃO MENTE (MAGIAS, MALDIÇÕES E GLOSSÁRIO DE SÍMBOLOS)
# =============================================================================
func _count_equipped_voice_spells() -> int:
	if player == null:
		return 0
	var count: int = 0
	var max_slots: int = mini(player.curses, player.mind_spells.size())
	for i in range(max_slots):
		var sp: Upgrade = player.mind_spells[i]
		if sp != null and sp.spell_type == Upgrade.SpellType.VOICE:
			count += 1
	return count


func _sync_mind_slots() -> void:
	if player == null:
		return

	var voice_count: int = _count_equipped_voice_spells()
	var run_count: int = player.run if "run" in player else 0
	if lbl_curses_info != null:
		lbl_curses_info.text = "Run (Mortes Tharagon): %d | Slots Mente: %d | Voz: %d/%d" % [
			run_count,
			player.curses,
			voice_count,
			Pierro.MAX_VOICE_SPELLS
		]

	if mind_slots_container == null:
		return

	for child in mind_slots_container.get_children():
		child.queue_free()

	# Garante que o array de magias tenha tamanho compatível com `curses`
	while player.mind_spells.size() < player.curses:
		player.mind_spells.append(null)

	var voice_forbidden: bool = player.is_voice_magic_forbidden()
	var symbol_forbidden: bool = player.is_symbol_magic_forbidden()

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
		var current_is_voice: bool = (current_spell != null and current_spell.spell_type == Upgrade.SpellType.VOICE)
		var selected_idx: int = 0

		var item_idx: int = 1
		for s_key in _spell_keys:
			var sp: Upgrade = _catalog.get(s_key, null)
			if sp != null:
				var type_tag: String = "VOZ" if sp.spell_type == Upgrade.SpellType.VOICE else "SÍMBOLO [R]"
				var is_blocked_by_curse: bool = (sp.spell_type == Upgrade.SpellType.VOICE and voice_forbidden) or (sp.spell_type == Upgrade.SpellType.CONJURATION and symbol_forbidden)
				var label_txt: String = "%s (%s)" % [sp.name, type_tag]
				if is_blocked_by_curse:
					label_txt += " [Proibido]"
				opt.add_item(label_txt)

				# Desabilita se bloqueada por maldição ou se exceder limite de 3 magias de voz
				if is_blocked_by_curse:
					opt.set_item_disabled(item_idx, true)
				elif sp.spell_type == Upgrade.SpellType.VOICE and not current_is_voice and voice_count >= Pierro.MAX_VOICE_SPELLS:
					opt.set_item_disabled(item_idx, true)

				if current_spell != null and current_spell.id == sp.id and not is_blocked_by_curse:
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
			var chosen: Upgrade = _catalog.get(_spell_keys[key_idx], null)
			if chosen != null:
				if chosen.spell_type == Upgrade.SpellType.VOICE and player.is_voice_magic_forbidden():
					_sync_mind_slots()
					return
				if chosen.spell_type == Upgrade.SpellType.CONJURATION and player.is_symbol_magic_forbidden():
					_sync_mind_slots()
					return
				if chosen.spell_type == Upgrade.SpellType.VOICE:
					# Verifica limite de 3 Magias de Voz
					var current_in_slot: Upgrade = player.mind_spells[slot_index]
					var already_voice: bool = (current_in_slot != null and current_in_slot.spell_type == Upgrade.SpellType.VOICE)
					if not already_voice and _count_equipped_voice_spells() >= Pierro.MAX_VOICE_SPELLS:
						_sync_mind_slots()
						return
			player.mind_spells[slot_index] = chosen

	_sync_mind_slots()
	_update_mind_description()
	if GameManager != null:
		GameManager.save_player_data(player)


func _format_arrow_symbols(seq: Array[String]) -> String:
	var parts: Array[String] = []
	for dir in seq:
		match dir:
			"UP": parts.append("▲")
			"DOWN": parts.append("▼")
			"LEFT": parts.append("◀")
			"RIGHT": parts.append("▶")
			_: parts.append("?")
	return " ".join(parts)


func _update_mind_description() -> void:
	if lbl_mind_desc == null or player == null:
		return

	var text: String = "Magias Equipadas na Mente:\n"
	var voice_btn: int = 0
	for i in range(player.curses):
		if i < player.mind_spells.size() and player.mind_spells[i] != null:
			var sp: Upgrade = player.mind_spells[i]
			if sp.spell_type == Upgrade.SpellType.VOICE:
				voice_btn += 1
				text += "• Slot %d: %s — Botão [%d] (Recarga %.1fs)\n" % [i + 1, sp.name, mini(voice_btn, 3), sp.cooldown]
			elif sp.spell_type == Upgrade.SpellType.CONJURATION:
				text += "• Slot %d: %s — Símbolo [R]  [ %s ]\n" % [i + 1, sp.name, _format_arrow_symbols(sp.arrow_sequence)]
		else:
			text += "• Slot %d: [Vazio]\n" % (i + 1)

	text += "\nGlossário de Símbolos Desbloqueados:\n"
	for sym_sp in Upgrade.get_symbol_spells():
		var in_mind: bool = player.is_spell_in_mind(sym_sp.id)
		if in_mind:
			text += "• %s:   [ %s ]\n" % [sym_sp.name, _format_arrow_symbols(sym_sp.arrow_sequence)]
		else:
			text += "• %s:   [ ?  ?  ?  ? ] (Equipe na Mente)\n" % sym_sp.name

	lbl_mind_desc.text = text


# =============================================================================
# SEÇÃO MELHORIAS DA CABANA (ACUMULATIVAS)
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

		var stack_count: int = player.count_perk_id(perk.id)

		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 8)

		var lbl := Label.new()
		var stack_suffix: String = " [x%d]" % stack_count if stack_count > 0 else ""
		lbl.text = "%s%s\n%s (Custo: %d pt)" % [perk.name, stack_suffix, perk.description, perk.point_cost]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 12)
		box.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(95, 34)
		btn.text = "Adquirir (+1)" if stack_count > 0 else "Adquirir"
		btn.disabled = (player.upgrade_points < perk.point_cost)
		if stack_count > 0 and not btn.disabled:
			btn.modulate = Color(0.65, 1.0, 0.7)
		var cur_perk: Upgrade = perk
		btn.pressed.connect(func(): _unlock_perk(cur_perk))

		box.add_child(btn)
		perks_container.add_child(box)


func _unlock_perk(perk: Upgrade) -> void:
	if player == null or player.upgrade_points < perk.point_cost:
		return

	player.upgrade_points -= perk.point_cost
	player.active_perks.append(perk)

	if player.has_method("recalculate_stats"):
		player.recalculate_stats(false)

	_refresh_ui()
	if GameManager != null:
		GameManager.save_player_data(player)

