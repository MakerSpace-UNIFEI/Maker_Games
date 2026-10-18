## ============================================================================
## ENTIDADE / NPC: Caytil (Personagem de Diálogo na Catedral)
## ============================================================================
## RESPONSABILIDADE:
## Controla o NPC Caytil na Catedral.
## 1. Dispara o diálogo de introdução ('startrun') AUTOMATICAMENTE assim que
##    o Fade-In da cena terminar, sem que o jogador precise apertar nenhuma tecla.
## 2. Após o término dessa primeira conversa, Caytil passa a permitir interação
##    manual com a tecla 'E' (ou 'interact'), abrindo a timeline 'firstcaytil'.
## ============================================================================
class_name Caytil
extends CharacterBody2D


# =============================================================================
# PROPRIEDADES EXPORTADAS (Inspector da Godot)
# =============================================================================

@export_group("Timelines do Dialogic")
## Timeline que toca automaticamente ao entrar na Catedral (após o Fade-In).
## Aceita o nome simples ("startrun"), com subpasta ("caytil/startrun") ou caminho completo.
@export var auto_intro_timeline: String = "startrun"

## Timeline que toca quando o jogador interage com a tecla 'E' após a introdução.
## Aceita o nome simples ("firstcaytil"), com subpasta ("caytil/firstcaytil") ou caminho completo.
@export var interactive_timeline: String = "firstcaytil"

@export_group("Física e Colisão")
## Se verdadeiro, o jogador pode atravessar o corpo de Caytil livremente.
@export var is_passable: bool = true

## Define se Caytil deve sofrer ação da gravidade para assentar no chão.
@export var use_gravity: bool = true

## Referência para o texto flutuante de dica visual ("[E] Conversar").
@onready var prompt_label: Label = get_node_or_null("Label_Dica")

## Referência para a área de interação.
@onready var interaction_area: Area2D = get_node_or_null("InteractionArea")


# =============================================================================
# CONSTANTES E ESTADO INTERNO
# =============================================================================
const INTERACT_ACTION: StringName = &"interact"

var _is_player_nearby: bool = false
var _intro_completed: bool = false
var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)


# =============================================================================
# CICLO DE VIDA (Godot)
# =============================================================================
func _ready() -> void:
	# Configuração de colisão do corpo físico
	if is_passable:
		collision_layer = 0
		collision_mask = 3
	else:
		collision_layer = 1
		collision_mask = 3

	if prompt_label != null:
		prompt_label.visible = false

	# Localiza a InteractionArea caso não esteja mapeada
	if interaction_area == null:
		for child in get_children():
			if child is Area2D:
				interaction_area = child
				break

	if interaction_area != null:
		interaction_area.collision_layer = 0
		interaction_area.collision_mask = 1

		if not interaction_area.body_entered.is_connected(_on_interaction_area_body_entered):
			interaction_area.body_entered.connect(_on_interaction_area_body_entered)
		if not interaction_area.body_exited.is_connected(_on_interaction_area_body_exited):
			interaction_area.body_exited.connect(_on_interaction_area_body_exited)

	# Monitora o encerramento das timelines do Dialogic
	if Dialogic != null:
		if not Dialogic.timeline_ended.is_connected(_on_dialogic_timeline_ended):
			Dialogic.timeline_ended.connect(_on_dialogic_timeline_ended)

	# Inicia o diálogo automático de introdução assim que o Fade-In terminar
	_wait_fade_and_start_intro()


func _physics_process(delta: float) -> void:
	if use_gravity and not is_on_floor():
		velocity.y += _gravity * delta
		move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	# Só permite interação manual com 'E' se a introdução inicial já tiver terminado
	if not _intro_completed or not _is_player_nearby:
		return

	if Dialogic != null and Dialogic.current_timeline != null:
		return

	if _is_interact_pressed(event):
		get_viewport().set_input_as_handled()
		_start_interactive_dialogue()


# =============================================================================
# FLUXO DO DIÁLOGO AUTOMÁTICO (FADE-IN -> STARTRUN)
# =============================================================================

func _wait_fade_and_start_intro() -> void:
	# Se a cena veio de uma transição do SceneSystem, aguarda o Fade-In terminar
	if SceneSystem != null and SceneSystem.is_transitioning:
		await EventBus.scene_change_completed
	else:
		# Se a cena foi iniciada diretamente pelo editor (F6), aguarda 0.3s
		await get_tree().create_timer(0.3).timeout

	# Verifica se há uma timeline prioritária pendente no GameManager (ex: 'scndcaytil' após a morte)
	var intro_to_play: String = auto_intro_timeline
	if GameManager != null and not GameManager.pending_intro_timeline.is_empty():
		intro_to_play = GameManager.pending_intro_timeline
		GameManager.pending_intro_timeline = ""

	if intro_to_play.is_empty() or Dialogic == null:
		_intro_completed = true
		return

	# Inicia o diálogo automaticamente sem intervenção do jogador
	var target_intro := _resolve_timeline(intro_to_play)
	Dialogic.start(target_intro)
	if Dialogic.Inputs != null:
		Dialogic.Inputs.block_input(0.2)


# =============================================================================
# FLUXO DA INTERAÇÃO POSTERIOR (TECLA E -> FIRSTCAYTIL)
# =============================================================================

func _start_interactive_dialogue() -> void:
	if interactive_timeline.is_empty() or Dialogic == null or Dialogic.current_timeline != null:
		return

	if prompt_label != null:
		prompt_label.visible = false

	var target_interactive := _resolve_timeline(interactive_timeline)
	Dialogic.start(target_interactive)
	if Dialogic.Inputs != null:
		Dialogic.Inputs.block_input(0.2)


## Resolve a timeline considerando nome simples, subpasta ("caytil/...") ou caminho completo
func _resolve_timeline(t_name: String) -> String:
	if t_name.is_empty():
		return ""
	if "://" in t_name or DialogicResourceUtil.timeline_resource_exists(t_name):
		return t_name
	if DialogicResourceUtil.timeline_resource_exists("caytil/" + t_name):
		return "caytil/" + t_name
	if t_name.begins_with("caytil/"):
		var pure_name := t_name.trim_prefix("caytil/")
		if DialogicResourceUtil.timeline_resource_exists(pure_name):
			return pure_name
	var base_clean := t_name.get_file().trim_suffix(".dtl")
	var fallback_path := "res://resources/dialogues/timelines/caytil/%s.dtl" % base_clean
	if ResourceLoader.exists(fallback_path):
		return fallback_path
	return t_name


func _on_dialogic_timeline_ended() -> void:
	# Se acabou de concluir a introdução automática, libera o modo interativo
	if not _intro_completed:
		_intro_completed = true

	# Se o jogador estiver perto de Caytil, reexibe a dica de interação para a timeline firstcaytil
	if _is_player_nearby and prompt_label != null:
		prompt_label.visible = true


func _is_interact_pressed(event: InputEvent) -> bool:
	if event is InputEventKey:
		if event.is_pressed() and not event.is_echo():
			if event.physical_keycode == KEY_E or event.keycode == KEY_E:
				return true

	if InputMap.has_action(INTERACT_ACTION) and event.is_action_pressed(INTERACT_ACTION):
		if event is InputEventKey and event.is_echo():
			return false
		return true

	return false


func _on_interaction_area_body_entered(body: Node) -> void:
	if _is_valid_player(body):
		_is_player_nearby = true
		# Exibe a dica apenas se a introdução já tiver terminado e não houver diálogo ativo
		if _intro_completed:
			if Dialogic == null or Dialogic.current_timeline == null:
				if prompt_label != null:
					prompt_label.visible = true


func _on_interaction_area_body_exited(body: Node) -> void:
	if _is_valid_player(body):
		_is_player_nearby = false
		if prompt_label != null:
			prompt_label.visible = false


func _is_valid_player(body: Node) -> bool:
	if body == null or body == self:
		return false
	if body is Pierro or body.name == "Pierro":
		return true
	if body is CharacterBody2D and body.name != "Sylvia":
		return true
	return false
