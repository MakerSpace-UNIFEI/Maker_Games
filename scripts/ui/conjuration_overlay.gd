## ============================================================================
## INTERFACE: ConjurationOverlay (Glossário de Símbolos à Esquerda & Ritual [R])
## ============================================================================
## RESPONSABILIDADE:
## - Exibe um Glossário à esquerda da tela com TODAS as magias de símbolos
##   desbloqueadas, empilhadas verticalmente sem sobreposição.
## - Ao lado do nome de cada magia no glossário, exibe os botões/setas a apertar
##   APENAS se aquela magia estiver equipada em um slot de Mente do jogador.
## - Caso a magia de símbolos não esteja equipada na Mente, ela aparece no
##   glossário à esquerda, porém sem os comandos ([ ? ] [ ? ] [ ? ] [ ? ]).
## - Ao pressionar 'R', desacelera o tempo (`Engine.time_scale = 0.2`) e permite
##   digitar a sequência de setas para conjurar qualquer magia de símbolos
##   desbloqueada (que não esteja em recarga).
## ============================================================================
class_name ConjurationOverlay
extends CanvasLayer

signal conjuration_completed(spell: Upgrade)
signal conjuration_cancelled

@export var slow_time_scale: float = 0.2

var is_active: bool = false
var _player: Node = null
var _input_buffer: Array[String] = []
var _error_flash_timer: float = 0.0

@onready var backdrop: ColorRect = $Backdrop
@onready var glossary_panel: PanelContainer = $GlossaryPanel
@onready var title_label: Label = $GlossaryPanel/VBox/HeaderBox/TitleLabel
@onready var state_badge: Label = $GlossaryPanel/VBox/HeaderBox/StateBadge
@onready var info_label: Label = $GlossaryPanel/VBox/InfoLabel
@onready var spells_list: VBoxContainer = $GlossaryPanel/VBox/SpellsList
@onready var feedback_label: Label = $GlossaryPanel/VBox/FeedbackLabel

# Cache de linhas da UI por ID da magia
var _row_nodes: Dictionary = {}


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if backdrop != null:
		backdrop.visible = false
	_find_player_if_needed()
	_rebuild_glossary_rows()


func bind_player(p_player: Node) -> void:
	_player = p_player
	if is_inside_tree():
		_rebuild_glossary_rows()
		if is_active:
			_update_glossary_visuals()


func _find_player_if_needed() -> void:
	if _player != null and is_instance_valid(_player):
		return
	if get_tree() != null and get_tree().current_scene != null:
		var found: Node = get_tree().current_scene.find_child("CharacterBody2D", true, false)
		if found != null:
			_player = found


func _process(delta: float) -> void:
	if not is_active:
		if visible:
			visible = false
		return

	_find_player_if_needed()

	# Cancela e oculta caso um diálogo inicie
	var in_dialogue: bool = (Dialogic != null and Dialogic.current_timeline != null)
	if in_dialogue:
		cancel_conjuration()
		return

	if _error_flash_timer > 0.0:
		_error_flash_timer = maxf(0.0, _error_flash_timer - (delta / maxf(0.05, Engine.time_scale)))
		if _error_flash_timer <= 0.0 and feedback_label != null and is_active:
			feedback_label.text = "Use as Setas [▲ ▼ ◀ ▶] | [R] ou [ESC] para cancelar"
			feedback_label.modulate = Color(0.85, 0.85, 0.95, 0.9)

	_update_glossary_visuals()


## Inicia o modo ritual em câmera lenta e exibe o Glossário à esquerda ao pressionar [R]
func start_conjuration(player: Node, _legacy_spell: Upgrade = null, _legacy_in_mind: bool = false) -> void:
	if player != null:
		_player = player

	_input_buffer.clear()
	_error_flash_timer = 0.0
	is_active = true
	visible = true
	if glossary_panel != null:
		glossary_panel.visible = true
	Engine.time_scale = slow_time_scale

	if backdrop != null:
		backdrop.visible = true
	if feedback_label != null:
		feedback_label.visible = true
		feedback_label.text = "Use as Setas [▲ ▼ ◀ ▶] | [R] ou [ESC] para cancelar"
		feedback_label.modulate = Color(0.85, 0.85, 0.95, 0.9)

	_rebuild_glossary_rows()
	_update_glossary_visuals()


func _get_unlocked_symbol_spells() -> Array[Upgrade]:
	if _player != null and is_instance_valid(_player) and "unlocked_symbol_spells" in _player:
		var list: Array = _player.unlocked_symbol_spells
		if not list.is_empty():
			var typed: Array[Upgrade] = []
			for item in list:
				if item is Upgrade:
					typed.append(item)
			return typed
	return Upgrade.get_symbol_spells()


func _is_spell_equipped_in_mind(spell: Upgrade) -> bool:
	if spell == null or _player == null or not is_instance_valid(_player):
		return false
	if _player.has_method("is_spell_in_mind"):
		return _player.is_spell_in_mind(spell.id)
	if "mind_spells" in _player:
		var max_slots: int = _player.curses if "curses" in _player else _player.mind_spells.size()
		for i in range(mini(max_slots, _player.mind_spells.size())):
			var sp: Upgrade = _player.mind_spells[i]
			if sp != null and sp.id == spell.id:
				return true
	return false


func _get_spell_cooldown(spell: Upgrade) -> float:
	if spell == null or _player == null or not is_instance_valid(_player):
		return 0.0
	if _player.has_method("get_spell_cooldown_remaining"):
		return _player.get_spell_cooldown_remaining(spell.id)
	return 0.0


## Constrói as linhas do Glossário à esquerda (1 linha por magia de símbolos desbloqueada)
func _rebuild_glossary_rows() -> void:
	if spells_list == null:
		return

	var spells: Array[Upgrade] = _get_unlocked_symbol_spells()
	if _row_nodes.size() == spells.size():
		var all_match: bool = true
		for sp in spells:
			if not _row_nodes.has(sp.id):
				all_match = false
				break
		if all_match:
			return

	for child in spells_list.get_children():
		child.queue_free()
	_row_nodes.clear()

	for sp in spells:
		if sp == null:
			continue
		var row_panel := _create_spell_row(sp)
		spells_list.add_child(row_panel)
		_row_nodes[sp.id] = row_panel


## Cria uma linha horizontal no Glossário: Nome da Magia à esquerda e Comandos AO LADO (à direita)
func _create_spell_row(spell: Upgrade) -> PanelContainer:
	var row_panel := PanelContainer.new()
	row_panel.name = "Row_" + spell.id

	var row_style := StyleBoxFlat.new()
	row_style.bg_color = Color(0.11, 0.08, 0.2, 0.85)
	row_style.border_color = Color(0.4, 0.28, 0.65, 0.7)
	row_style.set_border_width_all(1)
	row_style.set_corner_radius_all(6)
	row_style.content_margin_left = 10
	row_style.content_margin_top = 6
	row_style.content_margin_right = 10
	row_style.content_margin_bottom = 6
	row_panel.add_theme_stylebox_override("panel", row_style)

	var hbox := HBoxContainer.new()
	hbox.name = "HBox"
	hbox.add_theme_constant_override("separation", 12)
	row_panel.add_child(hbox)

	# Coluna esquerda da linha: Nome da magia + status (Equipada / Cooldown)
	var left_vbox := VBoxContainer.new()
	left_vbox.name = "LeftInfo"
	left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vbox.add_theme_constant_override("separation", 2)
	hbox.add_child(left_vbox)

	var name_lbl := Label.new()
	name_lbl.name = "NameLabel"
	name_lbl.text = spell.name
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 1.0))
	left_vbox.add_child(name_lbl)

	var status_lbl := Label.new()
	status_lbl.name = "StatusLabel"
	status_lbl.text = "Equipada na Mente"
	status_lbl.add_theme_font_size_override("font_size", 11)
	status_lbl.add_theme_color_override("font_color", Color(0.5, 0.85, 1.0))
	left_vbox.add_child(status_lbl)

	# Coluna direita da linha (AO LADO do nome): Sequência de botões/setas horizontal
	var arrows_hbox := HBoxContainer.new()
	arrows_hbox.name = "ArrowsHBox"
	arrows_hbox.alignment = BoxContainer.ALIGNMENT_END
	arrows_hbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrows_hbox.add_theme_constant_override("separation", 6)
	hbox.add_child(arrows_hbox)

	var seq_size: int = maxi(4, spell.arrow_sequence.size())
	for i in range(seq_size):
		var key_badge := Label.new()
		key_badge.name = "Arrow_%d" % i
		key_badge.custom_minimum_size = Vector2(36, 32)
		key_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key_badge.add_theme_font_size_override("font_size", 16)

		var badge_style := StyleBoxFlat.new()
		badge_style.bg_color = Color(0.18, 0.12, 0.3, 0.9)
		badge_style.border_color = Color(0.55, 0.38, 0.85, 0.85)
		badge_style.set_border_width_all(1)
		badge_style.set_corner_radius_all(5)
		key_badge.add_theme_stylebox_override("normal", badge_style)

		arrows_hbox.add_child(key_badge)

	return row_panel


## Atualiza os textos, ícones de comando ao lado e destaque de digitação no Glossário
func _update_glossary_visuals() -> void:
	if glossary_panel == null or spells_list == null:
		return

	var spells: Array[Upgrade] = _get_unlocked_symbol_spells()
	if _row_nodes.size() != spells.size():
		_rebuild_glossary_rows()

	# Estilo do cabeçalho conforme modo ativo ([R] pressionado) ou modo HUD passivo
	if title_label != null:
		if is_active:
			title_label.text = "⚡ CONJURAÇÃO DE SÍMBOLOS [R]"
			title_label.modulate = Color(1.0, 0.9, 0.4)
		else:
			title_label.text = "📖 GLOSSÁRIO DE SÍMBOLOS"
			title_label.modulate = Color(0.92, 0.78, 1.0)

	if state_badge != null:
		if is_active:
			state_badge.text = "TEMPO LENTO"
			state_badge.modulate = Color(0.3, 1.0, 0.6)
		else:
			state_badge.text = "[R] Ativar"
			state_badge.modulate = Color(0.7, 0.8, 0.95)

	if info_label != null:
		if is_active:
			info_label.text = "Digite os símbolos ao lado da magia desejada:"
			info_label.modulate = Color(0.4, 0.95, 1.0)
		else:
			info_label.text = "Magias desbloqueadas (comandos visíveis se na Mente):"
			info_label.modulate = Color(0.65, 0.8, 0.95, 0.85)

	for sp in spells:
		if sp == null or not _row_nodes.has(sp.id):
			continue
		var row_panel: PanelContainer = _row_nodes[sp.id]
		var name_lbl: Label = row_panel.find_child("NameLabel", true, false) as Label
		var status_lbl: Label = row_panel.find_child("StatusLabel", true, false) as Label
		var arrows_hbox: HBoxContainer = row_panel.find_child("ArrowsHBox", true, false) as HBoxContainer

		var in_mind: bool = _is_spell_equipped_in_mind(sp)
		var cd_rem: float = _get_spell_cooldown(sp)
		var matches_prefix: bool = _does_spell_match_buffer(sp)

		if name_lbl != null:
			name_lbl.text = sp.name
			if cd_rem > 0.0:
				name_lbl.modulate = Color(0.6, 0.6, 0.65)
			elif is_active and matches_prefix and _input_buffer.size() > 0:
				name_lbl.modulate = Color(0.4, 1.0, 0.6)
			else:
				name_lbl.modulate = Color(0.96, 0.93, 1.0)

		if status_lbl != null:
			if cd_rem > 0.0:
				status_lbl.text = "Recarga: %.1fs" % cd_rem
				status_lbl.modulate = Color(1.0, 0.45, 0.45)
			elif in_mind:
				status_lbl.text = "Na Mente (Comandos visíveis)"
				status_lbl.modulate = Color(0.45, 0.9, 1.0)
			else:
				status_lbl.text = "Fora da Mente (Sem comando)"
				status_lbl.modulate = Color(0.65, 0.62, 0.72)

		if arrows_hbox != null:
			var seq: Array[String] = sp.arrow_sequence
			for i in range(arrows_hbox.get_child_count()):
				var badge: Label = arrows_hbox.get_child(i) as Label
				if badge == null:
					continue
				if i < seq.size():
					badge.visible = true
					# Exibe os botões ao lado APENAS se a magia estiver equipada na Mente!
					if in_mind:
						badge.text = _get_symbol_for_dir(seq[i])
					else:
						badge.text = "?"

					# Cores de progresso durante a conjuração [R]
					if cd_rem > 0.0:
						badge.modulate = Color(0.45, 0.45, 0.5, 0.6)
					elif is_active:
						if not matches_prefix:
							badge.modulate = Color(0.45, 0.4, 0.55, 0.5)
						elif i < _input_buffer.size():
							# Passo já digitado corretamente
							badge.modulate = Color(0.2, 1.0, 0.45, 1.0)
						elif i == _input_buffer.size():
							# Próximo botão a pressionar
							badge.modulate = Color(1.0, 0.92, 0.3, 1.0)
						else:
							badge.modulate = Color(0.8, 0.78, 0.9, 0.85)
					else:
						if in_mind:
							badge.modulate = Color(0.9, 0.85, 1.0, 0.95)
						else:
							badge.modulate = Color(0.55, 0.5, 0.65, 0.75)
				else:
					badge.visible = false


func _does_spell_match_buffer(spell: Upgrade) -> bool:
	if spell == null:
		return false
	if _input_buffer.size() > spell.arrow_sequence.size():
		return false
	for i in range(_input_buffer.size()):
		if spell.arrow_sequence[i] != _input_buffer[i]:
			return false
	return true


func _get_symbol_for_dir(dir: String) -> String:
	match dir:
		"UP": return "▲"
		"DOWN": return "▼"
		"LEFT": return "◀"
		"RIGHT": return "▶"
		_: return "?"


func _unhandled_input(event: InputEvent) -> void:
	if not is_active:
		return

	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	# Cancelar conjuração com [ESC] ou [R]
	var cancel_key: Key = key_event.keycode if key_event.keycode != KEY_NONE else key_event.physical_keycode
	if cancel_key == KEY_ESCAPE or cancel_key == KEY_R:
		get_viewport().set_input_as_handled()
		cancel_conjuration()
		return

	var pressed_dir: String = ""
	var dir_key: Key = key_event.keycode if key_event.keycode != KEY_NONE else key_event.physical_keycode
	match dir_key:
		KEY_UP, KEY_W: pressed_dir = "UP"
		KEY_DOWN, KEY_S: pressed_dir = "DOWN"
		KEY_LEFT, KEY_A: pressed_dir = "LEFT"
		KEY_RIGHT, KEY_D: pressed_dir = "RIGHT"

	if pressed_dir.is_empty():
		return

	get_viewport().set_input_as_handled()
	_input_buffer.append(pressed_dir)

	# Verifica quais magias desbloqueadas (e fora de recarga) casam com a sequência digitada
	var spells: Array[Upgrade] = _get_unlocked_symbol_spells()
	var any_prefix_match: bool = false
	var completed_spell: Upgrade = null

	for sp in spells:
		if sp == null:
			continue
		if _get_spell_cooldown(sp) > 0.0:
			continue
		if _does_spell_match_buffer(sp):
			any_prefix_match = true
			if _input_buffer.size() == sp.arrow_sequence.size():
				completed_spell = sp
				break

	if completed_spell != null:
		_complete_success(completed_spell)
	elif not any_prefix_match:
		_input_buffer.clear()
		_show_error_feedback()
		_update_glossary_visuals()
	else:
		_update_glossary_visuals()


func _complete_success(spell: Upgrade) -> void:
	is_active = false
	_input_buffer.clear()
	Engine.time_scale = 1.0
	visible = false
	if glossary_panel != null:
		glossary_panel.visible = false
	if backdrop != null:
		backdrop.visible = false
	if feedback_label != null:
		feedback_label.visible = false

	if _player != null and _player.has_method("cast_conjuration_spell"):
		_player.cast_conjuration_spell(spell)

	conjuration_completed.emit(spell)


func _show_error_feedback() -> void:
	_error_flash_timer = 1.2
	if feedback_label != null:
		feedback_label.visible = true
		feedback_label.text = "Sequência incorreta ou em recarga! Reiniciado..."
		feedback_label.modulate = Color(1.0, 0.35, 0.35)


func cancel_conjuration() -> void:
	is_active = false
	_input_buffer.clear()
	Engine.time_scale = 1.0
	visible = false
	if glossary_panel != null:
		glossary_panel.visible = false
	if backdrop != null:
		backdrop.visible = false
	if feedback_label != null:
		feedback_label.visible = false
	conjuration_cancelled.emit()
