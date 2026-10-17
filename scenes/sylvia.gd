## ============================================================================
## ENTIDADE / NPC: Sylvia (Personagem de Diálogo Interativo)
## ============================================================================
## RESPONSABILIDADE:
## Controla o NPC Sylvia. Detecta quando o jogador entra no seu raio de alcance
## (via Area2D) e inicia o diálogo correspondente do Dialogic ao pressionar a
## tecla 'E'.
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

## [ONDE MODIFICAR]: Nome exato da Timeline do Dialogic que a Sylvia vai abrir.
@export var timeline_name: String = "intro"

## Define se a Sylvia deve sofrer ação da gravidade para assentar no chão.
@export var use_gravity: bool = true

## Referência opcional para o texto flutuante de dica visual ("[E] Conversar").
@onready var prompt_label: Label = get_node_or_null("Label_Dica")

## Referência opcional para a área de interação.
@onready var interaction_area: Area2D = get_node_or_null("InteractionArea")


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
	# Oculta a dica visual no início
	if prompt_label != null:
		prompt_label.visible = false

	# Procura uma Area2D nos filhos caso 'InteractionArea' não tenha sido nomeada assim
	if interaction_area == null:
		for child in get_children():
			if child is Area2D:
				interaction_area = child
				break

	# Conecta automaticamente os sinais da Area2D se ainda não estiverem conectados
	if interaction_area != null:
		if not interaction_area.body_entered.is_connected(_on_interaction_area_body_entered):
			interaction_area.body_entered.connect(_on_interaction_area_body_entered)
		if not interaction_area.body_exited.is_connected(_on_interaction_area_body_exited):
			interaction_area.body_exited.connect(_on_interaction_area_body_exited)


func _physics_process(delta: float) -> void:
	# Aplica gravidade para manter a Sylvia apoiada no chão
	if use_gravity and not is_on_floor():
		velocity.y += _gravity * delta
		move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	# Ignora inputs se o jogador estiver fora de alcance
	if not _is_player_nearby:
		return

	# Verifica se pressionou a tecla física E ou a ação 'interact'
	var pressed_e: bool = false
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		if event.physical_keycode == KEY_E:
			pressed_e = true
	elif event.is_action_pressed("interact"):
		pressed_e = true

	if pressed_e:
		get_viewport().set_input_as_handled()
		_start_interaction()


# =============================================================================
# CONTROLE DE INTERAÇÃO E DIÁLOGO
# =============================================================================

## Inicia a conversa com a Sylvia via Dialogic.
func _start_interaction() -> void:
	# Evita abrir múltiplos diálogos se já houver um em execução
	if Dialogic.current_timeline != null:
		return

	# Oculta a dica "[E] Conversar" enquanto a conversa estiver aberta
	if prompt_label != null:
		prompt_label.visible = false

	# Inicia a timeline no Dialogic e bloqueia o input por 0.2s para o 'E' inicial não pular a 1ª fala
	Dialogic.start(timeline_name)
	Dialogic.Inputs.block_input(0.2)


## Chamado quando o jogador entra no raio da Sylvia
func _on_interaction_area_body_entered(body: Node) -> void:
	if body is CharacterBody2D and body != self:
		_is_player_nearby = true
		if prompt_label != null:
			prompt_label.visible = true


## Chamado quando o jogador sai de perto da Sylvia
func _on_interaction_area_body_exited(body: Node) -> void:
	if body is CharacterBody2D and body != self:
		_is_player_nearby = false
		if prompt_label != null:
			prompt_label.visible = false
