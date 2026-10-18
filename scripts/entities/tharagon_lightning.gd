## ============================================================================
## ENTIDADE / MAGIA: TharagonLightning (Raio Vertical de Tharagon)
## ============================================================================
## RESPONSABILIDADE:
## - Ataque de magia que invoca um raio de cima para baixo onde o jogador está.
## - Fase 1: Telégrafo vertical translúcido (aviso visual por ~0.55s).
## - Fase 2: Raio elétrico vertical com Line2D procedural e clarão luminoso (~0.18s),
##   ativando a área de colisão para causar dano ao protagonista.
## - Fase 3: Dissipação e liberação de memória automática (queue_free).
## ============================================================================
class_name TharagonLightning
extends Node2D

@export_group("Configurações do Raio")
## Dano causado pelo impacto direto do raio.
@export var damage: int = 35

## Tempo de antecipação / telégrafo antes do impacto do raio (segundos).
@export var telegraph_duration: float = 0.55

## Duração em que o raio permanece ativo no chão causando dano (segundos).
@export var strike_duration: float = 0.18

## Largura da coluna de aviso e da hitbox do raio (pixels).
@export var column_width: float = 75.0

## Coordenada Y superior (céu) de onde o raio desce.
@export var sky_y: float = -600.0

## Coordenada Y inferior (chão) onde o raio atinge.
@export var ground_y: float = 1250.0

@onready var warning_rect: ColorRect = $WarningRect
@onready var damage_area: Area2D = $DamageArea
@onready var collision_shape: CollisionShape2D = $DamageArea/CollisionShape2D
@onready var bolt_container: Node2D = $BoltContainer
@onready var outer_line: Line2D = $BoltContainer/OuterLine
@onready var inner_line: Line2D = $BoltContainer/InnerLine
@onready var ground_marker: Node2D = $GroundMarker

var _hit_bodies: Array[Node] = []
var _is_striking: bool = false


func _ready() -> void:
	z_index = 3
	_setup_nodes()
	_start_telegraph()


func _setup_nodes() -> void:
	# Configura o retângulo de aviso vertical
	if warning_rect != null:
		warning_rect.size = Vector2(column_width, ground_y - sky_y)
		warning_rect.position = Vector2(-column_width * 0.5, sky_y)
		warning_rect.color = Color(0.85, 0.15, 0.95, 0.28)

	# Configura o marcador de chão
	if ground_marker != null:
		ground_marker.position = Vector2(0, ground_y)

	# Configura a colisão vertical do raio
	if damage_area != null:
		damage_area.monitoring = false
		damage_area.body_entered.connect(_on_body_entered)

	if collision_shape != null:
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = Vector2(column_width, ground_y - sky_y)
		collision_shape.shape = rect_shape
		collision_shape.position = Vector2(0, (sky_y + ground_y) * 0.5)

	# Linhas do raio iniciam ocultas
	if bolt_container != null:
		bolt_container.visible = false


func _start_telegraph() -> void:
	# Animação de pulso do aviso vertical
	var tw := create_tween()
	if warning_rect != null:
		tw.tween_property(warning_rect, "color:a", 0.55, telegraph_duration * 0.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(warning_rect, "color:a", 0.85, telegraph_duration * 0.5).set_trans(Tween.TRANS_SINE)
	else:
		tw.tween_interval(telegraph_duration)

	tw.tween_callback(_strike)


func _strike() -> void:
	_is_striking = true
	_hit_bodies.clear()

	# Esconde o telégrafo
	if warning_rect != null:
		warning_rect.visible = false

	# Gera a geometria elétrica procedural do raio vertical
	_generate_lightning_geometry()

	if bolt_container != null:
		bolt_container.visible = true

	# Ativa a área de dano
	if damage_area != null:
		damage_area.monitoring = true
		for body in damage_area.get_overlapping_bodies():
			_on_body_entered(body)

	# Duração do impacto e dissipação suave
	var strike_tw := create_tween()
	strike_tw.tween_interval(strike_duration)
	strike_tw.tween_callback(_dissipate)


func _generate_lightning_geometry() -> void:
	if outer_line == null or inner_line == null:
		return

	outer_line.clear_points()
	inner_line.clear_points()

	var total_height: float = ground_y - sky_y
	var steps: int = 24
	var step_h: float = total_height / float(steps)

	var points: PackedVector2Array = []
	points.append(Vector2(0, sky_y))

	for i in range(1, steps):
		var y: float = sky_y + (i * step_h)
		# Zigue-zague elétrico imprevisível
		var offset_x: float = randf_range(-22.0, 22.0)
		points.append(Vector2(offset_x, y))

	points.append(Vector2(0, ground_y))

	outer_line.points = points
	inner_line.points = points


func _on_body_entered(body: Node) -> void:
	if not _is_striking or body in _hit_bodies:
		return

	if body.is_in_group("boss") or body == self:
		return

	_hit_bodies.append(body)

	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(damage, global_position)
		else:
			body.take_damage(damage)


func _dissipate() -> void:
	if damage_area != null:
		damage_area.set_deferred("monitoring", false)

	var fade_tw := create_tween()
	if bolt_container != null:
		fade_tw.tween_property(bolt_container, "modulate:a", 0.0, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if ground_marker != null:
		fade_tw.parallel().tween_property(ground_marker, "modulate:a", 0.0, 0.15)

	fade_tw.tween_callback(queue_free)
