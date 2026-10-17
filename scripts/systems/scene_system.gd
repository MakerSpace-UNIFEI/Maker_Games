## ============================================================================
## SISTEMA: SceneSystem (Sistema de Gerenciamento de Cenas)
## ============================================================================
## RESPONSABILIDADE:
## Gerencia a troca de telas, fases e menus do jogo, garantindo que as
## transições ocorram de forma segura (usando call_deferred) e avisando os
## demais sistemas através do EventBus.
##
## COMO USAR:
## - Para trocar para outra cena usando o caminho:
##     SceneSystem.change_scene("res://scenes/levels/level_01.tscn")
## - Para recarregar a fase atual:
##     SceneSystem.reload_current_scene()
## ============================================================================
extends Node


# =============================================================================
# CAMINHOS DE CENAS REGISTRADAS
# [ONDE MODIFICAR]: Cadastre os caminhos das cenas principais e fases aqui para
# evitar digitar caminhos manualmente espalhados pelo código.
# =============================================================================
const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"


# =============================================================================
# ESTADO DO SISTEMA DE CENAS
# =============================================================================

## Armazena o caminho da cena atualmente ativa.
var current_scene_path: String = MAIN_SCENE_PATH


# =============================================================================
# MÉTODOS DE NAVEGAÇÃO E TRANSIÇÃO
# [ONDE MODIFICAR]: Caso queira adicionar efeito de Fade-In / Fade-Out ou tela
# de carregamento, modifique o método `_deferred_change_scene` abaixo.
# =============================================================================

## Solicita a troca segura para uma nova cena a partir do caminho (res://... ou uid://...).
func change_scene(target_path: String) -> void:
	var final_path: String = target_path
	if target_path.begins_with("uid://"):
		var uid_val: int = ResourceUID.text_to_id(target_path)
		if ResourceUID.has_id(uid_val):
			final_path = ResourceUID.get_id_path(uid_val)

	if not ResourceLoader.exists(final_path) and not ResourceLoader.exists(target_path):
		push_error("[SceneSystem] Cena não encontrada no caminho: " + target_path)
		return

	EventBus.scene_change_started.emit(final_path)
	call_deferred("_deferred_change_scene", final_path)



## Recarrega a cena atualmente ativa (útil ao reiniciar uma fase).
func reload_current_scene() -> void:
	EventBus.scene_change_started.emit(current_scene_path)
	get_tree().call_deferred("reload_current_scene")
	EventBus.scene_change_completed.emit(current_scene_path)


## Executa a troca efetiva da cena no final do frame atual para evitar erros de física.
func _deferred_change_scene(target_path: String) -> void:
	var error: Error = get_tree().change_scene_to_file(target_path)
	if error != OK:
		push_error("[SceneSystem] Erro ao carregar a cena: " + target_path)
		return

	current_scene_path = target_path
	EventBus.scene_change_completed.emit(current_scene_path)
