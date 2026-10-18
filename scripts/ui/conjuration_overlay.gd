## ============================================================================
## INTERFACE: ConjurationOverlay (Menu Ritual em Câmera Lenta)
## ============================================================================
## RESPONSABILIDADE:
## - Ativado ao pressionar 'R' para conjurar magias rituais.
## - Desacelera a escala de tempo global (`Engine.time_scale = 0.2`).
## - Exibe a combinação de setas [CIMA, BAIXO, CIMA, BAIXO] caso a magia
##   esteja equipada no slot de Mente do jogador.
## - Caso não esteja na Mente, exibe que a combinação está oculta.
## - Captura as entradas das setas do teclado e executa o disparo ao acertar.
## - Pode ser cancelado a qualquer momento com [R] ou [ESC].
## ============================================================================
class_name ConjurationOverlay
extends CanvasLayer

signal conjuration_completed(spell: Upgrade)
signal conjuration_cancelled

@export var slow_time_scale: float = 0.2

var is_active: bool = false
var _player: Node = null
var _current_spell: Upgrade = null
var _is_in_mind: bool = false

var _target_sequence: Array[String] = ["UP", "DOWN", "UP", "DOWN"]
var _current_step: int = 0

@onready var backdrop: ColorRect = $Backdrop
@onready var container: PanelContainer = $Backdrop/PanelContainer
@onready var title_label: Label = $Backdrop/PanelContainer/VBox/TitleLabel
@onready var info_label: Label = $Backdrop/PanelContainer/VBox/InfoLabel
@onready var arrows_container: HBoxContainer = $Backdrop/PanelContainer/VBox/ArrowsContainer
@onready var feedback_label: Label = $Backdrop/PanelContainer/VBox/FeedbackLabel


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func start_conjuration(player: Node, spell: Upgrade, is_equipped_in_mind: bool) -> void:
	_player = player
	_current_spell = spell
	_is_in_mind = is_equipped_in_mind
	_current_step = 0

	if spell != null and spell.arrow_sequence.size() > 0:
		_target_sequence = spell.arrow_sequence
	else:
		_target_sequence = ["UP", "DOWN", "UP", "DOWN"]

	is_active = true
	visible = true
	Engine.time_scale = slow_time_scale

	_update_display()


func _update_display() -> void:
	if title_label != null:
		var s_name: String = _current_spell.name if _current_spell != null else "Chama Ancestral"
		title_label.text = "RITUAL DE CONJURAÇÃO: " + s_name.to_upper()

	if info_label != null:
		if _is_in_mind:
			info_label.text = "Magia Sintonizada na Mente. Execute a sequência com Setas ou WASD:"
			info_label.modulate = Color(0.4, 0.9, 1.0)
		else:
			info_label.text = "Aviso: Magia NÃO sintonizada na Mente. A combinação está oculta!"
			info_label.modulate = Color(1.0, 0.7, 0.3)

	# Atualiza botões visuais das setas
	for i in range(arrows_container.get_child_count()):
		var child: Node = arrows_container.get_child(i)
		if not (child is Label):
			continue
		var lbl: Label = child as Label

		if i < _target_sequence.size():
			lbl.visible = true
			var dir_name: String = _target_sequence[i]
			var arrow_symbol: String = _get_symbol_for_dir(dir_name)

			if _is_in_mind:
				lbl.text = "%s\n%s" % [arrow_symbol, dir_name]
			else:
				lbl.text = "???\n[Oculto]"

			if i < _current_step:
				# Passo já concluído com sucesso
				lbl.modulate = Color(0.2, 1.0, 0.4, 1.0)
			elif i == _current_step:
				# Passo atual aguardando input
				lbl.modulate = Color(1.0, 1.0, 0.3, 1.0)
			else:
				# Passos futuros
				lbl.modulate = Color(0.6, 0.6, 0.7, 0.7)
		else:
			lbl.visible = false

	if feedback_label != null:
		feedback_label.text = "Pressione [ESC] ou [R] para cancelar"
		feedback_label.modulate = Color(0.8, 0.8, 0.9, 0.8)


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

	# Cancelar conjuração
	var cancel_key: Key = key_event.keycode if key_event.keycode != KEY_NONE else key_event.physical_keycode
	if cancel_key == KEY_ESCAPE or cancel_key == KEY_R or cancel_key == KEY_2:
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

	# Compara com o passo esperado
	if _current_step < _target_sequence.size():
		var expected: String = _target_sequence[_current_step]
		if pressed_dir == expected:
			_current_step += 1
			_update_display()
			if _current_step >= _target_sequence.size():
				_complete_success()
		else:
			# Errou a sequência: reseta
			_current_step = 0
			_show_error_feedback()
			_update_display()


func _complete_success() -> void:
	is_active = false
	Engine.time_scale = 1.0
	visible = false

	if _player != null and _player.has_method("cast_conjuration_spell"):
		_player.cast_conjuration_spell(_current_spell)

	conjuration_completed.emit(_current_spell)


func _show_error_feedback() -> void:
	if feedback_label != null:
		feedback_label.text = "Sequência incorreta! Ritual reiniciado..."
		feedback_label.modulate = Color(1.0, 0.3, 0.3)


func cancel_conjuration() -> void:
	is_active = false
	Engine.time_scale = 1.0
	visible = false
	conjuration_cancelled.emit()
