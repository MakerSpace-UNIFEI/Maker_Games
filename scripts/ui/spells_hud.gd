## ============================================================================
## INTERFACE: SpellsHUD (HUD de Magias Equipadas)
## ============================================================================
## RESPONSABILIDADE:
## - Exibe no canto inferior da tela os slots de magias de Mente equipadas.
## - A quantidade de slots exibidos é baseada dinamicamente na variável
##   `curses` (Maldições) do protagonista (inicialmente 1 slot).
## - Exibe o atalho da magia ([1] para Voz, [R] para Conjuração).
## - Exibe o tempo de recarga (Cooldown) das magias com barra e texto numérico.
## ============================================================================
class_name SpellsHUD
extends CanvasLayer

@export var player: Node2D = null

@onready var slots_container: HBoxContainer = $MarginContainer/SlotsContainer

# Slot UI template criado programaticamente para cada maldição/slot
var _slot_nodes: Array[Control] = []


func _ready() -> void:
	layer = 10
	if player == null:
		_find_player()
	rebuild_slots()


func _find_player() -> void:
	if get_tree() != null and get_tree().current_scene != null:
		var found: Node = get_tree().current_scene.find_child("CharacterBody2D", true, false)
		if found != null and found is Node2D:
			player = found as Node2D


func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		_find_player()
		return

	# Verifica se a quantidade de maldições mudou para redimensionar slots
	var expected_slots: int = 1
	if "curses" in player:
		expected_slots = player.curses

	if _slot_nodes.size() != expected_slots:
		rebuild_slots()

	_update_slot_status()


func rebuild_slots() -> void:
	if slots_container == null:
		return

	# Limpa nós existentes
	for child in slots_container.get_children():
		child.queue_free()
	_slot_nodes.clear()

	var num_slots: int = 1
	if player != null and is_instance_valid(player) and "curses" in player:
		num_slots = player.curses

	for i in range(num_slots):
		var slot_panel := _create_slot_panel(i)
		slots_container.add_child(slot_panel)
		_slot_nodes.append(slot_panel)

	_update_slot_status()


func _create_slot_panel(index: int) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(110, 85)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.14, 0.9)
	style.border_color = Color(0.4, 0.6, 0.9, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 8
	style.content_margin_top = 6
	style.content_margin_right = 8
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	var header_box := HBoxContainer.new()
	vbox.add_child(header_box)

	var key_label := Label.new()
	key_label.name = "KeyLabel"
	key_label.text = "[1]" if index == 0 else "[M%d]" % (index + 1)
	key_label.add_theme_font_size_override("font_size", 14)
	key_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	header_box.add_child(key_label)

	var type_label := Label.new()
	type_label.name = "TypeLabel"
	type_label.text = "VOZ"
	type_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	type_label.add_theme_font_size_override("font_size", 11)
	type_label.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
	header_box.add_child(type_label)

	var spell_name := Label.new()
	spell_name.name = "NameLabel"
	spell_name.text = "Vazio"
	spell_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spell_name.add_theme_font_size_override("font_size", 13)
	vbox.add_child(spell_name)

	var pbar := ProgressBar.new()
	pbar.name = "CooldownBar"
	pbar.custom_minimum_size = Vector2(0, 10)
	pbar.max_value = 1.0
	pbar.value = 1.0
	pbar.show_percentage = false
	var pb_style := StyleBoxFlat.new()
	pb_style.bg_color = Color(0.2, 0.7, 1.0, 0.9)
	pb_style.set_corner_radius_all(3)
	pbar.add_theme_stylebox_override("fill", pb_style)
	vbox.add_child(pbar)

	var cd_label := Label.new()
	cd_label.name = "CooldownLabel"
	cd_label.text = "PRONTO"
	cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd_label.add_theme_font_size_override("font_size", 11)
	cd_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5))
	vbox.add_child(cd_label)

	return panel


func _update_slot_status() -> void:
	if player == null or not is_instance_valid(player):
		return

	var spells: Array = []
	if "mind_spells" in player:
		spells = player.mind_spells

	for i in range(_slot_nodes.size()):
		var slot: Control = _slot_nodes[i]
		var key_label: Label = slot.find_child("KeyLabel", true, false) as Label
		var type_label: Label = slot.find_child("TypeLabel", true, false) as Label
		var name_label: Label = slot.find_child("NameLabel", true, false) as Label
		var pbar: ProgressBar = slot.find_child("CooldownBar", true, false) as ProgressBar
		var cd_label: Label = slot.find_child("CooldownLabel", true, false) as Label

		if i < spells.size() and spells[i] != null:
			var sp: Upgrade = spells[i] as Upgrade
			if sp != null:
				name_label.text = sp.name
				if sp.spell_type == Upgrade.SpellType.VOICE:
					type_label.text = "VOZ"
					key_label.text = "[1]"
					_handle_voice_cooldown(pbar, cd_label)
				elif sp.spell_type == Upgrade.SpellType.CONJURATION:
					type_label.text = "RITUAL"
					key_label.text = "[R]"
					_handle_conjuration_cooldown(pbar, cd_label)
				else:
					type_label.text = "MAGIA"
					key_label.text = "[1]"
					pbar.value = 1.0
					cd_label.text = "PRONTO"
					cd_label.modulate = Color(0.4, 1.0, 0.5)
			else:
				_set_empty_slot(name_label, type_label, pbar, cd_label)
		else:
			_set_empty_slot(name_label, type_label, pbar, cd_label)


func _handle_voice_cooldown(pbar: ProgressBar, cd_label: Label) -> void:
	var cd_remaining: float = 0.0
	var max_cd: float = 4.0
	if "_voice_cooldown_timer" in player:
		cd_remaining = player._voice_cooldown_timer
	if "_voice_cooldown_max" in player:
		max_cd = player._voice_cooldown_max

	if cd_remaining > 0.0:
		pbar.value = 1.0 - (cd_remaining / maxf(0.1, max_cd))
		cd_label.text = "%.1fs" % cd_remaining
		cd_label.modulate = Color(1.0, 0.4, 0.4)
	else:
		pbar.value = 1.0
		cd_label.text = "PRONTO"
		cd_label.modulate = Color(0.4, 1.0, 0.5)


func _handle_conjuration_cooldown(pbar: ProgressBar, cd_label: Label) -> void:
	var cd_remaining: float = 0.0
	var max_cd: float = 6.0
	if "_conjuration_cooldown_timer" in player:
		cd_remaining = player._conjuration_cooldown_timer
	if "_conjuration_cooldown_max" in player:
		max_cd = player._conjuration_cooldown_max

	if cd_remaining > 0.0:
		pbar.value = 1.0 - (cd_remaining / maxf(0.1, max_cd))
		cd_label.text = "%.1fs" % cd_remaining
		cd_label.modulate = Color(1.0, 0.4, 0.4)
	else:
		pbar.value = 1.0
		cd_label.text = "PRONTO"
		cd_label.modulate = Color(0.4, 1.0, 0.5)


func _set_empty_slot(n_lbl: Label, t_lbl: Label, pbar: ProgressBar, cd_lbl: Label) -> void:
	n_lbl.text = "[Slot Vazio]"
	n_lbl.modulate = Color(0.6, 0.6, 0.7)
	t_lbl.text = "MENTE"
	pbar.value = 0.0
	cd_lbl.text = "--"
	cd_lbl.modulate = Color(0.6, 0.6, 0.6)
