extends Control

## ============================================================================
## MENU PRINCIPAL: MainMenu
## ============================================================================
## RESPONSABILIDADE:
## - Iniciar o jogo (reproduzindo a cutscene em vídeo em tela cheia).
## - Ajustar o volume global do jogo com slider interativo em tempo real.
## - Encerrar a aplicação.
## ============================================================================

# Referência da cena da Catedral
@export_file("*.tscn") var cathedral_scene: String = "res://scenes/catedral.tscn"

# Referências dos nós visuais
@onready var menu_container: VBoxContainer = $MenuContainer
@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var controls_panel: PanelContainer = $ControlsPanel
@onready var cutscene_container: Control = $CutsceneContainer
@onready var cutscene_player: VideoStreamPlayer = $CutsceneContainer/CutscenePlayer
@onready var volume_slider: HSlider = $SettingsPanel/VBoxContainer/MasterVolumeSlider
@onready var volume_label: Label = $SettingsPanel/VBoxContainer/VolumeLabel

# Botões
@onready var btn_start: Button = $MenuContainer/BtnStart
@onready var btn_controls: Button = $MenuContainer/BtnControls
@onready var btn_settings: Button = $MenuContainer/BtnSettings
@onready var btn_quit: Button = $MenuContainer/BtnQuit
@onready var btn_back_settings: Button = $SettingsPanel/VBoxContainer/BtnBackSettings
@onready var btn_back_controls: Button = $ControlsPanel/VBoxContainer/BtnBackControls

var _master_bus_idx: int = -1
var _is_transitioning: bool = false


func _ready() -> void:
	# Garante o estado inicial correto das telas
	menu_container.visible = true
	settings_panel.visible = false
	if controls_panel != null:
		controls_panel.visible = false
	if cutscene_container != null:
		cutscene_container.visible = false
	cutscene_player.visible = false

	# Conecta os sinais dos botões
	btn_start.pressed.connect(_on_btn_start_pressed)
	if btn_controls != null:
		btn_controls.pressed.connect(_on_btn_controls_pressed)
	btn_settings.pressed.connect(_on_btn_settings_pressed)
	btn_quit.pressed.connect(_on_btn_quit_pressed)
	btn_back_settings.pressed.connect(_on_btn_back_settings_pressed)
	if btn_back_controls != null:
		btn_back_controls.pressed.connect(_on_btn_back_controls_pressed)

	# Conecta o término do vídeo da cutscene
	cutscene_player.finished.connect(_start_cathedral_gameplay)

	# Configura o slider com o volume atual do Master Bus
	_master_bus_idx = AudioServer.get_bus_index("Master")
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.01
	
	

	if AudioServer.is_bus_mute(_master_bus_idx):
		volume_slider.value = 0.0
	else:
		volume_slider.value = db_to_linear(AudioServer.get_bus_volume_db(_master_bus_idx))

	_update_volume_label(volume_slider.value)
	volume_slider.value_changed.connect(_on_volume_slider_changed)


func _unhandled_input(event: InputEvent) -> void:
	if _is_transitioning:
		return

	# Permite pular a cutscene pressionando Espaço, Enter ou ESC se o vídeo estiver tocando
	if cutscene_player.is_playing() and cutscene_player.visible:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_start_cathedral_gameplay()
			return

	# Permite fechar os painéis de configurações e controles pressionando ESC
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		if controls_panel != null and controls_panel.visible:
			get_viewport().set_input_as_handled()
			_on_btn_back_controls_pressed()
		elif settings_panel != null and settings_panel.visible:
			get_viewport().set_input_as_handled()
			_on_btn_back_settings_pressed()


# =============================================================================
# START E CUTSCENE EM TELA CHEIA
# =============================================================================
func _on_btn_start_pressed() -> void:
	menu_container.visible = false
	settings_panel.visible = false
	if controls_panel != null:
		controls_panel.visible = false

	# Se houver um vídeo configurado no CutscenePlayer
	if cutscene_player.stream != null:
		if cutscene_container != null:
			cutscene_container.visible = true
		cutscene_player.visible = true
		cutscene_player.play()
	else:
		# Fallback direto caso o arquivo de vídeo não esteja presente
		_start_cathedral_gameplay()


func _start_cathedral_gameplay() -> void:
	if _is_transitioning:
		return

	if not ResourceLoader.exists(cathedral_scene):
		push_error("[MainMenu] Cena da Catedral não encontrada: '%s'" % cathedral_scene)
		cutscene_player.stop()
		cutscene_player.visible = false
		if cutscene_container != null:
			cutscene_container.visible = false
		menu_container.visible = true
		return

	_is_transitioning = true
	cutscene_player.stop()

	# Transiciona para a Catedral com fade suave: escurece em 0.4s e revela em 1.2s
	if SceneSystem != null:
		SceneSystem.change_scene(cathedral_scene, 0.4, 1.2)
	else:
		get_tree().change_scene_to_file(cathedral_scene)


# =============================================================================
# CONTROLES DO JOGO
# =============================================================================
func _on_btn_controls_pressed() -> void:
	if controls_panel != null:
		controls_panel.visible = true
	if settings_panel != null:
		settings_panel.visible = false
	menu_container.visible = false


func _on_btn_back_controls_pressed() -> void:
	if controls_panel != null:
		controls_panel.visible = false
	menu_container.visible = true


# =============================================================================
# CONFIGURAÇÕES DE ÁUDIO
# =============================================================================
func _on_btn_settings_pressed() -> void:
	if controls_panel != null:
		controls_panel.visible = false
	settings_panel.visible = true
	menu_container.visible = false


func _on_btn_back_settings_pressed() -> void:
	settings_panel.visible = false
	menu_container.visible = true


func _on_volume_slider_changed(value: float) -> void:
	if _master_bus_idx < 0:
		return

	var muted: bool = value <= 0.001
	AudioServer.set_bus_mute(_master_bus_idx, muted)
	if not muted:
		AudioServer.set_bus_volume_db(_master_bus_idx, linear_to_db(value))

	_update_volume_label(value)


func _update_volume_label(value: float) -> void:
	if volume_label == null:
		return
	if value <= 0.001:
		volume_label.text = "Volume Geral: Mudo (0%)"
	else:
		volume_label.text = "Volume Geral: %d%%" % int(round(value * 100.0))


# =============================================================================
# SAIR DO JOGO
# =============================================================================
func _on_btn_quit_pressed() -> void:
	get_tree().quit()
