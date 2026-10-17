class_name DialogicNode_Input
extends Control

## Control node responsável por capturar cliques de mouse/toque nas camadas de diálogo do Dialogic.
## Limita e direciona cliques para avançar o diálogo sem interferir indevidamente na GUI do jogo.

const _SETTING_INPUT_ACTION := "dialogic/text/input_action"
const _SETTING_INPUT_ACTION_DEFAULT := "dialogic_default_action"


func _ready() -> void:
	add_to_group(&"dialogic_input")
	if not gui_input.is_connected(_on_gui_input):
		gui_input.connect(_on_gui_input)


func _input(event: InputEvent) -> void:
	# Se nenhum diálogo estiver em execução, ignora o mouse para não bloquear o jogo
	var dialogic := DialogicUtil.autoload()
	if dialogic == null or dialogic.current_timeline == null:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return

	# Se estiver aguardando escolha de opções (botões de escolha), deixa os botões receberem os cliques diretamente
	if dialogic.current_state == dialogic.States.AWAITING_CHOICE:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return

	# Verifica se a ação configurada do Dialogic está definida no InputMap e pressionada
	var action: String = ProjectSettings.get_setting(_SETTING_INPUT_ACTION, _SETTING_INPUT_ACTION_DEFAULT)
	var is_action_pressed: bool = false
	if InputMap.has_action(action):
		is_action_pressed = Input.is_action_pressed(action)

	# Verifica clique esquerdo do mouse ou toque na tela
	var is_mouse_or_touch_click: bool = false
	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_LEFT:
			is_mouse_or_touch_click = true
	elif event is InputEventScreenTouch and event.is_pressed():
		is_mouse_or_touch_click = true

	# Quando houver clique ou ação ativa para avançar diálogo, ativa STOP para capturar o gui_input
	if is_action_pressed or is_mouse_or_touch_click:
		mouse_filter = Control.MOUSE_FILTER_STOP
	else:
		mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_gui_input(event: InputEvent) -> void:
	var dialogic := DialogicUtil.autoload()
	if dialogic != null and dialogic.Inputs != null:
		dialogic.Inputs.handle_node_gui_input(event)
