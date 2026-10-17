extends Node2D

@export var base_swing_time := 0.35
@export var start_angle := -50.0
@export var end_angle := 130.0
@export var damage := 10

@onready var sprite: Sprite2D = $Sprite2D
@onready var hitbox: Area2D = $Sprite2D/Area2D

var attacking := false
var already_hit: Array = []

func _ready() -> void:
	visible = false
	hitbox.monitoring = false
	hitbox.body_entered.connect(_on_hit)
	print("a")

func attack(facing: int, attack_speed := 1.0) -> void:
	visible = true
	if attacking:
		return
	attacking = true
	already_hit.clear()
	sprite.flip_h = facing < 0

	rotation_degrees = start_angle * facing
	hitbox.set_deferred("monitoring", true)

	var t := create_tween()
	t.tween_property(self, "rotation_degrees", end_angle * facing,
			base_swing_time / attack_speed) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(_end_attack)

func _end_attack() -> void:
	hitbox.set_deferred("monitoring", false)
	attacking = false
	visible = false
	rotation_degrees = 0.0   # opcional: use visible = false se quiser esconder fora do swing

func _on_hit(body: Node) -> void:
	if body == get_parent() or body in already_hit:
		return
	already_hit.append(body)
	if body.has_method("take_damage"):
		body.take_damage(damage)
