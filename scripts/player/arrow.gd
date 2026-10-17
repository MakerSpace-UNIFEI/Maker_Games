extends Area2D

@export var speed := 600.0
@export var damage := 8
@export var lifetime := 2.0

var direction := Vector2.RIGHT
var owner_body: Node = null   # quem atirou, pra não se acertar

func _ready() -> void:
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)
	$VisibleOnScreenNotifier2D.screen_exited.connect(queue_free)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta

func _on_body_entered(body: Node) -> void:
	if body == owner_body:
		return
	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(damage, global_position)
		else:
			body.take_damage(damage)
	queue_free()   # some ao bater em qualquer coisa (inimigo ou parede)
