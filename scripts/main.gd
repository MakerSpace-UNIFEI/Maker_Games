## ============================================================================
## CONTROLADOR DE CENA: Main (Cena Principal / Raiz)
## ============================================================================
## RESPONSABILIDADE:
## Ponto de entrada visual do jogo. Inicializa a cena principal, conecta-se
## aos sinais globais do EventBus e coordena o início da sessão junto ao
## GameManager.
##
## [ONDE MODIFICAR]:
## - No método `_ready()`: adicione a inicialização de menus ou da primeira fase.
## - No método `_unhandled_input()`: ajuste atalhos globais como o botão de Pause.
## ============================================================================
class_name Main
extends Node2D


# =============================================================================
# CICLO DE VIDA (Godot)
# =============================================================================
func _ready() -> void:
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
