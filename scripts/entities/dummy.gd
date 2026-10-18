## ============================================================================
## ENTIDADE: Dummy (Boneco de Treino para Teste de Dano)
## ============================================================================
## RESPONSABILIDADE:
## - Serve como alvo de treino para testar ataques e magias do jogador.
## - Visual baseado no Caytil, porém com coloração distinta (modulate).
## - Ao ser atingido por qualquer ataque ou magia (`take_damage`):
##     1. Exibe o número de dano flutuante na tela (pop-up animado e colorido).
##     2. Reproduz feedback visual de impacto (flash branco e leve squash).
## ============================================================================
class_name Dummy
extends CharacterBody2D

@export_group("Visual e Estilo")
## Cor de tingimento do Dummy para diferenciá-lo do Caytil original
@export var dummy_color: Color = Color(0.2, 0.75, 1.0, 1.0):
	set(value):
		dummy_color = value
		if sprite != null:
			sprite.modulate = dummy_color

@export_group("Física")
## Se verdadeiro, o jogador pode atravessar o Dummy livremente (transponível).
@export var is_passable: bool = true
@export var use_gravity: bool = true

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
var _base_scale: Vector2 = Vector2.ONE
var _player_exceptions_applied: bool = false


func _ready() -> void:
	add_to_group("dummy")
	collision_layer = 1
	collision_mask = 3
	
	if sprite != null:
		_base_scale = sprite.scale
		sprite.modulate = dummy_color
	
	get_tree().node_added.connect(_on_node_added)
	_update_passable_exceptions()


func _physics_process(delta: float) -> void:
	if is_passable and not _player_exceptions_applied:
		_update_passable_exceptions()

	if use_gravity and not is_on_floor():
		velocity.y += _gravity * delta
		move_and_slide()
	else:
		velocity = Vector2.ZERO


func _on_node_added(node: Node) -> void:
	if is_passable and node.is_in_group("player") and node is PhysicsBody2D:
		node.add_collision_exception_with(self)
		add_collision_exception_with(node)
		_player_exceptions_applied = true


func _update_passable_exceptions() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	
	for p in players:
		if p is PhysicsBody2D:
			if is_passable:
				p.add_collision_exception_with(self)
				add_collision_exception_with(p)
			else:
				p.remove_collision_exception_with(self)
				remove_collision_exception_with(p)
	
	_player_exceptions_applied = true


## Chamado quando qualquer magia, flecha ou golpe de espada atinge o Dummy
func take_damage(amount: int, hit_position: Vector2 = Vector2.ZERO) -> bool:
	if amount <= 0:
		return false

	# 1. Spawna o número de dano flutuante na tela
	_spawn_floating_damage(amount, hit_position)

	# 2. Feedback visual no boneco (flash branco + squash)
	_play_hit_reaction()

	return true


func _spawn_floating_damage(amount: int, hit_pos: Vector2) -> void:
	var label := Label.new()
	label.text = "-%d" % amount
	label.z_index = 100
	
	# Fonte Pixelify Sans Bold
	var font = preload("res://assets/fonts/Pixelify_Sans/static/PixelifySans-Bold.ttf")
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 30)
	
	# Cores baseadas na intensidade do dano
	var font_color := Color(1.0, 0.95, 0.4) # Amarelo (ataques normais)
	if amount >= 35:
		font_color = Color(1.0, 0.25, 0.25) # Vermelho vibrante (magias pesadas)
	elif amount >= 20:
		font_color = Color(1.0, 0.65, 0.15) # Laranja (ataque forte / impacto)
	label.add_theme_color_override("font_color", font_color)
	
	# Contorno escuro para máxima legibilidade no cenário
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08, 1.0))
	label.add_theme_constant_override("outline_size", 6)
	
	# Ponto de origem do dano
	var spawn_pos: Vector2
	if hit_pos != Vector2.ZERO:
		spawn_pos = hit_pos + Vector2(randf_range(-14.0, 14.0), randf_range(-20.0, -10.0))
	else:
		spawn_pos = global_position + Vector2(randf_range(-14.0, 14.0), -65.0)
	
	var parent_node := get_parent()
	if parent_node != null:
		parent_node.add_child(label)
	else:
		add_child(label)
	
	label.global_position = spawn_pos
	label.pivot_offset = Vector2(25.0, 15.0)
	
	# Animação de pop-up, subida e fade-out
	label.scale = Vector2(1.35, 1.35)
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "global_position:y", spawn_pos.y - 60.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "global_position:x", spawn_pos.x + randf_range(-12.0, 12.0), 0.8)
	
	var fade_tween := label.create_tween()
	fade_tween.tween_interval(0.4)
	fade_tween.tween_property(label, "modulate:a", 0.0, 0.4)
	fade_tween.tween_callback(label.queue_free)


func _play_hit_reaction() -> void:
	if sprite == null:
		return
	
	# Flash branco
	var flash_tween := create_tween()
	sprite.modulate = Color(3.0, 3.0, 3.0, 1.0)
	flash_tween.tween_property(sprite, "modulate", dummy_color, 0.12)
	
	# Squash e retorno elástico
	var scale_tween := create_tween()
	sprite.scale = _base_scale * Vector2(1.18, 0.85)
	scale_tween.tween_property(sprite, "scale", _base_scale, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
