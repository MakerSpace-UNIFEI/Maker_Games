## ============================================================================
## SISTEMA: SceneSystem (Sistema de Gerenciamento de Cenas com Transição Suave)
## ============================================================================
## RESPONSABILIDADE:
## Gerencia a troca de telas, fases e menus do jogo, garantindo transições
## suaves com efeito de Fade-Out (escurecer) e Fade-In (revelar) entre qualquer
## cena, além de notificar os demais sistemas via EventBus.
##
## COMO USAR:
## - Para trocar para outra cena com o fade padrão:
##     SceneSystem.change_scene("res://scenes/catedral.tscn")
## - Para personalizar as durações do fade (em segundos):
##     SceneSystem.change_scene("res://scenes/catedral.tscn", 0.4, 1.2)
## - Para recarregar a fase atual:
##     SceneSystem.reload_current_scene()
## ============================================================================
extends Node


# =============================================================================
# CAMINHOS DE CENAS REGISTRADAS
# =============================================================================
const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"


# =============================================================================
# ESTADO DO SISTEMA DE CENAS
# =============================================================================

## Armazena o caminho da cena atualmente ativa.
var current_scene_path: String = MAIN_SCENE_PATH

## Indica se uma transição de cena com fade está em andamento.
var is_transitioning: bool = false

## Nós visuais para o efeito de fade (persistem entre cenas via Autoload)
var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null


# =============================================================================
# CICLO DE VIDA (Godot)
# =============================================================================
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_fade_overlay()


func _setup_fade_overlay() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "SceneTransitionOverlay"
	_fade_layer.layer = 128
	_fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_fade_layer.add_child(_fade_rect)
	add_child(_fade_layer)


# =============================================================================
# MÉTODOS DE NAVEGAÇÃO E TRANSIÇÃO COM FADE
# =============================================================================

## Solicita a troca segura para uma nova cena com efeito de Fade-Out e Fade-In.
## fade_out_duration: tempo em segundos para escurecer a tela (0 para imediato).
## fade_in_duration: tempo em segundos para revelar a nova cena a partir do preto.
func change_scene(target_path: String, fade_out_duration: float = 0.5, fade_in_duration: float = 0.8) -> void:
	if is_transitioning:
		return

	var final_path: String = target_path
	if target_path.begins_with("uid://"):
		var uid_val: int = ResourceUID.text_to_id(target_path)
		if ResourceUID.has_id(uid_val):
			final_path = ResourceUID.get_id_path(uid_val)

	if not ResourceLoader.exists(final_path) and not ResourceLoader.exists(target_path):
		push_error("[SceneSystem] Cena não encontrada no caminho: " + target_path)
		return

	is_transitioning = true
	EventBus.scene_change_started.emit(final_path)

	# 1. Fade-Out: escurece a tela para preto
	if fade_out_duration > 0.0 and _fade_rect != null:
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
		var tween_out := create_tween()
		tween_out.tween_property(_fade_rect, "color:a", 1.0, fade_out_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await tween_out.finished
	elif _fade_rect != null:
		_fade_rect.color.a = 1.0
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	# 2. Troca efetiva da cena na árvore da Godot
	var error: Error = get_tree().change_scene_to_file(final_path)
	if error != OK:
		push_error("[SceneSystem] Erro ao carregar a cena: " + final_path)
		if _fade_rect != null:
			_fade_rect.color.a = 0.0
			_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		is_transitioning = false
		return

	current_scene_path = final_path

	# Aguarda 1 frame para a nova cena rodar _ready() antes de começar o fade-in
	await get_tree().process_frame

	# 3. Fade-In: revela suavemente a nova cena do preto para o transparente
	if fade_in_duration > 0.0 and _fade_rect != null:
		var tween_in := create_tween()
		tween_in.tween_property(_fade_rect, "color:a", 0.0, fade_in_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tween_in.finished

	if _fade_rect != null:
		_fade_rect.color.a = 0.0
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	is_transitioning = false
	EventBus.scene_change_completed.emit(current_scene_path)


## Recarrega a cena atualmente ativa com transição suave.
func reload_current_scene(fade_out_duration: float = 0.4, fade_in_duration: float = 0.6) -> void:
	if is_transitioning:
		return

	is_transitioning = true
	EventBus.scene_change_started.emit(current_scene_path)

	if fade_out_duration > 0.0 and _fade_rect != null:
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
		var tween_out := create_tween()
		tween_out.tween_property(_fade_rect, "color:a", 1.0, fade_out_duration)
		await tween_out.finished
	elif _fade_rect != null:
		_fade_rect.color.a = 1.0

	get_tree().reload_current_scene()
	await get_tree().process_frame

	if fade_in_duration > 0.0 and _fade_rect != null:
		var tween_in := create_tween()
		tween_in.tween_property(_fade_rect, "color:a", 0.0, fade_in_duration)
		await tween_in.finished

	if _fade_rect != null:
		_fade_rect.color.a = 0.0
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	is_transitioning = false
	EventBus.scene_change_completed.emit(current_scene_path)
