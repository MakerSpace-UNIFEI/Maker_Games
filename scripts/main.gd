## ============================================================================
## CONTROLADOR DE CENA: Main (Cena Principal / Raiz)
## ============================================================================
## RESPONSABILIDADE:
## Ponto de entrada visual do jogo. Inicializa a cena principal, conecta-se
## aos sinais globais do EventBus e coordena o início da sessão junto ao
## GameManager e ao CameraSystem.
##
## [ONDE MODIFICAR]:
## - No método `_ready()`: adicione a inicialização de menus ou da primeira fase.
## - No método `_unhandled_input()`: ajuste atalhos globais como o botão de Pause.
## ============================================================================
class_name Main
extends Node2D


# =============================================================================
# REFERÊNCIAS AOS NÓS E SISTEMAS DA CENA
# [ONDE MODIFICAR]: Adicione referências `@onready` para novos sistemas da cena.
# =============================================================================

## Referência para a câmera principal 2D da cena.
@onready var main_camera: Camera2D = $Camera2D

## Referência para o sistema controlador da câmera principal.
@onready var camera_system: CameraSystem = $CameraSystem


# =============================================================================
# CICLO DE VIDA (Godot)
# =============================================================================
func _ready() -> void:
	# Garante que a Camera2D da cena principal seja definida como a ativa (Current)
	if main_camera != null:
		camera_system.make_main_camera(main_camera)

	# Conecta aos sinais do EventBus para reagir a mudanças de estado do jogo
	EventBus.game_started.connect(_on_game_started)
	EventBus.game_paused.connect(_on_game_paused)
	EventBus.game_over.connect(_on_game_over)

	# [ONDE MODIFICAR]: Caso queira iniciar direto no jogo em vez do menu,
	# descomente a linha abaixo:
	# GameManager.start_game()


func _unhandled_input(event: InputEvent) -> void:
	# [ONDE MODIFICAR]: Atalho padrão (ESC / Cancel) para pausar ou despausar o jogo
	if event.is_action_pressed("ui_cancel"):
		if GameManager.current_state == GameManager.GameState.PLAYING:
			GameManager.set_paused(true)
		elif GameManager.current_state == GameManager.GameState.PAUSED:
			GameManager.set_paused(false)


# =============================================================================
# RESPOSTAS AOS EVENTOS DO SISTEMA (EventBus Callbacks)
# [ONDE MODIFICAR]: Adicione comportamentos visuais ou de cena quando o jogo
# iniciar, pausar ou terminar.
# =============================================================================

func _on_game_started() -> void:
	pass


func _on_game_paused(_is_paused: bool) -> void:
	pass


func _on_game_over(_is_victory: bool) -> void:
	pass
