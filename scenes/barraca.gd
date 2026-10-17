## ============================================================================
## OBJETO DE CENÁRIO: Barraca
## ============================================================================
## RESPONSABILIDADE:
## - Detecta a aproximação do protagonista através de uma Area2D.
## - Exibe uma dica de interação flutuante acima da barraca.
## - Ao pressionar 'E' (interact), abre o menu de equipamentos sobrepondo a tela.
## - Oculta a mensagem quando o protagonista se afasta.
## ============================================================================
extends Area2D

@export_group("Mensagem")
## Texto principal exibido quando o jogador se aproxima da barraca.
@export var greeting_text: String = "Troca de Equipamentos"

## Texto de dica de interação exibido abaixo da mensagem principal.
@export var prompt_hint: String = "[E] Equipamentos"

const EquipmentMenuScript = preload("res://scenes/ui/equipment_menu.gd")

@export_group("Menu de Equipamentos")
## Referência opcional ao menu de equipamentos. Se não configurado, busca ou instancia automaticamente.
@export var equipment_menu: CanvasLayer

## Referência opcional ao nó Label filho.
@onready var label: Label = get_node_or_null("Label")

var _is_player_nearby: bool = false


func _ready() -> void:
	_setup_label()
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

	_resolve_equipment_menu()


func _resolve_equipment_menu() -> void:
	if equipment_menu != null and is_instance_valid(equipment_menu):
		_connect_menu_signals()
		return

	var parent_node := get_parent()
	if parent_node != null:
		var found: Node = parent_node.get_node_or_null("EquipmentMenu")
		if found != null and found is CanvasLayer:
			equipment_menu = found as CanvasLayer
			_connect_menu_signals()
			return

	if get_tree() != null and get_tree().current_scene != null:
		var found: Node = get_tree().current_scene.find_child("EquipmentMenu", true, false)
		if found != null and found is CanvasLayer:
			equipment_menu = found as CanvasLayer
			_connect_menu_signals()


func _connect_menu_signals() -> void:
	if equipment_menu == null:
		return
	if not equipment_menu.menu_closed.is_connected(_on_menu_closed):
		equipment_menu.menu_closed.connect(_on_menu_closed)


func _setup_label() -> void:
	if label == null:
		label = Label.new()
		label.name = "Label"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.position = Vector2(-150, -120)
		label.size = Vector2(300, 50)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 4)
		label.add_theme_font_size_override("font_size", 18)
		add_child(label)

	label.text = _get_display_text()
	label.visible = false


func _get_display_text() -> String:
	if prompt_hint.is_empty():
		return greeting_text
	return "%s\n%s" % [greeting_text, prompt_hint]


func _is_player(body: Node) -> bool:
	return body.is_in_group("player") or body.name == "CharacterBody2D"


func _on_body_entered(body: Node2D) -> void:
	if _is_player(body):
		_is_player_nearby = true
		if label != null:
			label.text = _get_display_text()
			label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if _is_player(body):
		_is_player_nearby = false
		if label != null:
			label.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not _is_player_nearby:
		return

	if Dialogic != null and Dialogic.current_timeline != null:
		return

	if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.is_echo() and event.keycode == KEY_E):
		get_viewport().set_input_as_handled()
		_open_menu()


func _open_menu() -> void:
	_resolve_equipment_menu()
	if equipment_menu == null:
		var scene: PackedScene = preload("res://scenes/ui/equipment_menu.tscn")
		equipment_menu = scene.instantiate() as CanvasLayer
		if get_tree().current_scene != null:
			get_tree().current_scene.add_child(equipment_menu)
		else:
			get_parent().add_child(equipment_menu)
		_connect_menu_signals()

	if label != null:
		label.visible = false

	equipment_menu.open()


func _on_menu_closed() -> void:
	if _is_player_nearby and label != null:
		label.text = _get_display_text()
		label.visible = true
