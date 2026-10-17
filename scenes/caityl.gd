## ============================================================================
## ENTIDADE / NPC: Caityl (Personagem de Diálogo Interativo na Catedral)
## ============================================================================
## RESPONSABILIDADE:
## Controla a NPC Caityl na Catedral. Detecta a aproximação do protagonista
## (via Area2D) e inicia a timeline do Dialogic configurada ('intfirstrun')
## ao pressionar a tecla 'E' (ou 'interact').
## ============================================================================
class_name Caityl
extends CharacterBody2D


# =============================================================================
# PROPRIEDADES EXPORTADAS (Inspector da Godot)
# =============================================================================

## Nome exato da Timeline do Dialogic que a Caityl vai abrir.
@export var timeline_name: String = "intfirstrun"

## Se verdadeiro, o jogador pode atravessar o corpo da Caityl livremente.
@export var is_passable: bool = true

## Define se a Caityl deve sofrer ação da gravidade para assentar no chão.
@export var use_gravity: bool = true

## Se ativo, inicia a conversa automaticamente na primeira vez que o jogador se aproximar.
@export var auto_start_on_first_approach: bool = false

## Referência para o texto flutuante de dica visual ("[E] Conversar").
@onready var prompt_label: Label = get_node_or_null("Label_Dica")

## Referência para a área de interação.
@onready var interaction_area: Area2D = get_node_or_null("InteractionArea")


# =============================================================================
# CONSTANTES E ESTADO INTERNO
# =============================================================================
const INTERACT_ACTION: StringName = &"interact"

var _is_player_nearby: bool = false
var _has_auto_triggered: bool = false
var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)


# =============================================================================
# CICLO DE VIDA (Godot)
# =============================================================================
func _ready() -> void:
	if is_passable:
		collision_layer = 0
		collision_mask = 3
	else:
		collision_layer = 1
		collision_mask = 3

	if prompt_label != null:
		prompt_label.visible = false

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

		for body in interaction_area.get_overlapping_bodies():
			if _is_valid_player(body):
				_is_player_nearby = true
				if prompt_label != null:
					prompt_label.visible = true
				break

	if Dialogic != null:
		if not Dialogic.timeline_ended.is_connected(_on_dialogic_timeline_ended):
			Dialogic.timeline_ended.connect(_on_dialogic_timeline_ended)


func _physics_process(delta: float) -> void:
	if use_gravity and not is_on_floor():
		velocity.y += _gravity * delta
		move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_player_nearby:
		return

	if Dialogic != null and Dialogic.current_timeline != null:
		return

	if _is_interact_pressed(event):
		get_viewport().set_input_as_handled()
		_start_interaction()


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


func _start_interaction() -> void:
	if Dialogic == null or Dialogic.current_timeline != null:
		return

	if prompt_label != null:
		prompt_label.visible = false

	Dialogic.start(timeline_name)
	if Dialogic.Inputs != null:
		Dialogic.Inputs.block_input(0.2)


func _on_dialogic_timeline_ended() -> void:
	if _is_player_nearby and prompt_label != null:
		prompt_label.visible = true


func _on_interaction_area_body_entered(body: Node) -> void:
	if _is_valid_player(body):
		_is_player_nearby = true

		if auto_start_on_first_approach and not _has_auto_triggered:
			_has_auto_triggered = true
			_start_interaction()
			return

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
	if body is CharacterBody2D:
		return true
	return false
