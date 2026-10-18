## ============================================================================
## INTERFACE: VictoryScreen (Tela de Vitória e Fim de Jogo)
## ============================================================================
## RESPONSABILIDADE:
## - Exibida quando o chefe Tharagon é derrotado na arena.
## - Apresenta mensagem triunfal de Vitória e Fim de Jogo.
## - Oferece opções para o jogador:
##     1. "Começar Nova Run (Do Zero)": Reseta todos os dados e retorna à Catedral.
##     2. "Menu Principal": Retorna ao menu inicial com cutscene e configurações.
##     3. "Sair do Jogo": Fecha a aplicação.
## ============================================================================
class_name VictoryScreen
extends CanvasLayer

@export_file("*.tscn") var cathedral_scene: String = "res://scenes/catedral.tscn"
@export_file("*.tscn") var main_menu_scene: String = "res://scenes/mainmenu.tscn"

@onready var background_rect: ColorRect = $BackgroundRect
@onready var center_container: CenterContainer = $CenterContainer
@onready var panel_container: PanelContainer = $CenterContainer/PanelContainer
@onready var title_label: Label = $CenterContainer/PanelContainer/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/PanelContainer/VBoxContainer/SubtitleLabel
@onready var btn_new_run: Button = $CenterContainer/PanelContainer/VBoxContainer/ButtonsVBox/BtnNewRun
@onready var btn_menu: Button = $CenterContainer/PanelContainer/VBoxContainer/ButtonsVBox/BtnMainMenu
@onready var btn_quit: Button = $CenterContainer/PanelContainer/VBoxContainer/ButtonsVBox/BtnQuit

var _is_showing: bool = false
var _is_transitioning: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	visible = false
	if background_rect != null:
		background_rect.modulate.a = 0.0
	if center_container != null:
		center_container.modulate.a = 0.0

	# Conecta com sinais globais
	EventBus.game_over.connect(_on_game_over)
	EventBus.entity_died.connect(_on_entity_died)

	# Conecta botões
	if btn_new_run != null:
		btn_new_run.pressed.connect(_on_btn_new_run_pressed)
	if btn_menu != null:
		btn_menu.pressed.connect(_on_btn_menu_pressed)
	if btn_quit != null:
		btn_quit.pressed.connect(_on_btn_quit_pressed)


func _on_game_over(is_victory: bool) -> void:
	if is_victory and not _is_showing:
		show_victory()


func _on_entity_died(entity: Node) -> void:
	if not _is_showing and entity != null and entity.is_in_group("boss"):
		show_victory()


## Exibe a tela de vitória com animação suave e pausa segura
func show_victory() -> void:
	if _is_showing:
		return
	_is_showing = true

	# Aguarda brevemente o efeito de derrota do chefe
	await get_tree().create_timer(1.6).timeout

	visible = true
	if background_rect != null:
		background_rect.modulate.a = 0.0
	if center_container != null:
		center_container.modulate.a = 0.0

	if panel_container != null:
		panel_container.scale = Vector2(0.85, 0.85)
		panel_container.pivot_offset = panel_container.size * 0.5

	var tween := create_tween()
	tween.set_parallel(true)
	if background_rect != null:
		tween.tween_property(background_rect, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if center_container != null:
		tween.tween_property(center_container, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if panel_container != null:
		tween.tween_property(panel_container, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await tween.finished

	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if btn_new_run != null and btn_new_run.is_inside_tree():
		btn_new_run.grab_focus()


# =============================================================================
# AÇÕES DOS BOTÕES
# =============================================================================

## Inicia uma nova run completamente do zero na Catedral
func _on_btn_new_run_pressed() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true

	# Reseta todo o estado de equipamentos, magias e maldições no GameManager
	if GameManager != null:
		GameManager.reset_run_data()

	if SceneSystem != null:
		SceneSystem.change_scene(cathedral_scene, 0.5, 0.9)
	else:
		get_tree().change_scene_to_file(cathedral_scene)


## Retorna ao Menu Principal do jogo
func _on_btn_menu_pressed() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true

	if GameManager != null:
		GameManager.reset_run_data()

	if SceneSystem != null:
		SceneSystem.change_scene(main_menu_scene, 0.5, 0.8)
	else:
		get_tree().change_scene_to_file(main_menu_scene)


## Fecha o jogo
func _on_btn_quit_pressed() -> void:
	get_tree().quit()
