## ============================================================================
## ENTIDADE / NPC: Sylvia (Personagem de Diálogo Interativo)
## ============================================================================
## RESPONSABILIDADE:
## Controla o NPC Sylvia. Detecta quando o jogador entra no seu raio de alcance
## (via Area2D) e inicia o diálogo correspondente do Dialogic ao pressionar a
## tecla 'E' (ou a ação 'interact'). Ao terminar a conversa, se o jogador ainda
## estiver próximo, reexibe a dica visual "[E] Conversar" de forma intuitiva.
##
## ESTRUTURA DE NÓS RECOMENDADA NA CENA:
## Sylvia (CharacterBody2D) [com este script]
## ├── Sprite2D (Textura Sylvia.png)
## ├── CollisionShape2D (Colisão física do corpo)
## ├── InteractionArea (Area2D)
## │   └── CollisionShape2D (Área circular de alcance)
## └── Label_Dica (Label) [Dica flutuante "[E] Conversar"]
## ============================================================================
class_name Sylvia
extends CharacterBody2D


# =============================================================================
# PROPRIEDADES EXPORTADAS (Inspector da Godot)
# =============================================================================

## [ONDE MODIFICAR]: Nome da Timeline do Dialogic que a Sylvia vai abrir.
## Aceita nome simples ("firstsylvia"), com subpasta ("sylvia/firstsylvia") ou caminho completo.
@export var timeline_name: String = "firstsylvia"

## [ONDE MODIFICAR]: Se verdadeiro, o jogador pode atravessar a Sylvia livremente.
## Se falso, o corpo da Sylvia é sólido e bloqueia a passagem do jogador.
@export var is_passable: bool = true

## Define se a Sylvia deve sofrer ação da gravidade para assentar no chão.
@export var use_gravity: bool = true

## Referência opcional para o texto flutuante de dica visual ("[E] Conversar").
@onready var prompt_label: Label = get_node_or_null("Label_Dica")

## Referência opcional para a área de interação.
@onready var interaction_area: Area2D = get_node_or_null("InteractionArea")


# =============================================================================
# CONSTANTES
# =============================================================================

## Nome da ação opcional do Mapa de Entrada (Projeto > Configurações do Projeto).
## Se ela não existir, o script usa fallback para a tecla física 'E'.
const INTERACT_ACTION: StringName = &"interact"


# =============================================================================
# VARIÁVEIS INTERNAS
# =============================================================================

## Armazena se o jogador está dentro do raio de interação da Sylvia.
var _is_player_nearby: bool = false

## Gravidade padrão do projeto.
var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)


# =============================================================================
# CICLO DE VIDA (Godot)
# =============================================================================
func _ready() -> void:
	# Configura a colisão física do corpo da Sylvia:
	# Se for transponível, zera a collision_layer para o jogador passar por dentro.
	# Mantém a collision_mask = 3 para ela continuar apoiada no chão sólido e plataformas.
	if is_passable:
		collision_layer = 0
		collision_mask = 3
	else:
		collision_layer = 1
		collision_mask = 3

	# Oculta a dica visual no início
	if prompt_label != null:
		prompt_label.visible = false

	# Procura uma Area2D nos filhos caso 'InteractionArea' não tenha sido encontrada
	if interaction_area == null:
		for child in get_children():
			if child is Area2D:
				interaction_area = child
				break

	# Configura a física da área para detectar corpos na Camada 1 (onde fica o protagonista)
	if interaction_area != null:
		interaction_area.collision_layer = 0
		interaction_area.collision_mask = 1

		if not interaction_area.body_entered.is_connected(_on_interaction_area_body_entered):
			interaction_area.body_entered.connect(_on_interaction_area_body_entered)
		if not interaction_area.body_exited.is_connected(_on_interaction_area_body_exited):
			interaction_area.body_exited.connect(_on_interaction_area_body_exited)

		# Checa se o jogador já começou dentro da área
		for body in interaction_area.get_overlapping_bodies():
			if _is_valid_player(body):
				_is_player_nearby = true
				if prompt_label != null:
					prompt_label.visible = true
				break

	# Conecta aos sinais do Dialogic para gerenciar o estado da dica visual
	if Dialogic != null:
		if not Dialogic.timeline_ended.is_connected(_on_dialogic_timeline_ended):
			Dialogic.timeline_ended.connect(_on_dialogic_timeline_ended)


func _physics_process(delta: float) -> void:
	# Aplica gravidade para manter a Sylvia apoiada no chão
	if use_gravity and not is_on_floor():
		velocity.y += _gravity * delta
		move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	# Ignora se o jogador estiver fora de alcance
	if not _is_player_nearby:
		return

	# Se já houver um diálogo aberto no Dialogic, não inicia outro e não consome o input
	if Dialogic != null and Dialogic.current_timeline != null:
		return

	if _is_interact_pressed(event):
		get_viewport().set_input_as_handled()
		_start_interaction()


# =============================================================================
# CONTROLE DE INTERAÇÃO E DIÁLOGO
# =============================================================================

## Verifica se o evento é a tecla 'E' ou a ação configurada 'interact'.
func _is_interact_pressed(event: InputEvent) -> bool:
	# Tecla física ou virtual E (ignora repetição automática ao segurar)
	if event is InputEventKey:
		if event.is_pressed() and not event.is_echo():
			if event.physical_keycode == KEY_E or event.keycode == KEY_E:
				return true

	# Ação 'interact' configurada no InputMap
	if InputMap.has_action(INTERACT_ACTION) and event.is_action_pressed(INTERACT_ACTION):
		if event is InputEventKey and event.is_echo():
			return false
		return true

	return false


## Inicia a conversa com a Sylvia via Dialogic.
func _start_interaction() -> void:
	# Evita abrir múltiplos diálogos se já houver um em execução
	if Dialogic == null or Dialogic.current_timeline != null:
		return

	# Oculta a dica "[E] Conversar" durante a conversa
	if prompt_label != null:
		prompt_label.visible = false

	# Inicia a timeline no Dialogic e bloqueia o input por 0.2s para o 'E' inicial não pular a 1ª fala
	var target_timeline := _resolve_timeline(timeline_name)
	Dialogic.start(target_timeline)
	if Dialogic.Inputs != null:
		Dialogic.Inputs.block_input(0.2)


## Resolve a timeline considerando nome simples, subpasta ("sylvia/...") ou caminho completo
func _resolve_timeline(t_name: String) -> String:
	if t_name.is_empty():
		return ""
	if "://" in t_name or DialogicResourceUtil.timeline_resource_exists(t_name):
		return t_name
	if DialogicResourceUtil.timeline_resource_exists("sylvia/" + t_name):
		return "sylvia/" + t_name
	if t_name.begins_with("sylvia/"):
		var pure_name := t_name.trim_prefix("sylvia/")
		if DialogicResourceUtil.timeline_resource_exists(pure_name):
			return pure_name
	var base_clean := t_name.get_file().trim_suffix(".dtl")
	var fallback_path := "res://resources/dialogues/timelines/sylvia/%s.dtl" % base_clean
	if ResourceLoader.exists(fallback_path):
		return fallback_path
	return t_name


## Notificação chamada quando uma timeline do Dialogic termina
func _on_dialogic_timeline_ended() -> void:
	# Se o jogador ainda estiver perto da Sylvia, reexibe a dica para poder conversar de novo
	if _is_player_nearby and prompt_label != null:
		prompt_label.visible = true


## Chamado quando um corpo entra no raio de alcance da Sylvia
func _on_interaction_area_body_entered(body: Node) -> void:
	if _is_valid_player(body):
		_is_player_nearby = true
		# Exibe a dica apenas se não houver diálogo ativo
		if Dialogic == null or Dialogic.current_timeline == null:
			if prompt_label != null:
				prompt_label.visible = true


## Chamado quando o jogador sai de perto da Sylvia
func _on_interaction_area_body_exited(body: Node) -> void:
	if _is_valid_player(body):
		_is_player_nearby = false
		if prompt_label != null:
			prompt_label.visible = false


## Identifica com segurança se o nó em contato é o protagonista
func _is_valid_player(body: Node) -> bool:
	if body == null or body == self:
		return false
	if body is Pierro or body.name == "Pierro":
		return true
	if body is CharacterBody2D and body.name != "Caytil":
		return true
	return false

