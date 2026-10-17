## ============================================================================
## INTERFACE DE USUÁRIO: EquipmentMenu
## ============================================================================
## RESPONSABILIDADE:
## - Exibe a janela retangular de equipamentos sobreposta à tela do jogo.
## - Mantém as bordas transparentes para permitir visualização do fundo.
## - Permite fechar a qualquer momento pressionando ESC ou clicando no botão 'X'.
## - Pausa o jogo em segundo plano enquanto estiver aberto.
## ============================================================================
class_name EquipmentMenu
extends CanvasLayer

signal menu_opened
signal menu_closed

## Referência ao botão de fechar ('X')
@onready var btn_close: Button = $Backdrop/WindowPanel/VBoxContainer/Header/BtnClose

## Referência ao painel da janela
@onready var window_panel: PanelContainer = $Backdrop/WindowPanel

## Indica se o menu está atualmente aberto
var is_open: bool = false


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	if btn_close != null:
		btn_close.pressed.connect(close)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return

	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.is_echo() and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		close()


## Abre o menu de equipamentos sobrepondo a tela atual
func open() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	get_tree().paused = true
	menu_opened.emit()


## Fecha o menu de equipamentos e retoma o jogo
func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	get_tree().paused = false
	menu_closed.emit()


## Alterna entre aberto e fechado
func toggle() -> void:
	if is_open:
		close()
	else:
		open()
