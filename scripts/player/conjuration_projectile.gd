## ============================================================================
## MAGIA DE CONJURAÇÃO: ConjurationProjectile (Projéteis Arcanos de Pierro)
## ============================================================================
## Disparado após completar com sucesso o código ritual em câmera lenta.
## Suporta animações dedicadas para:
##   * Chama Ancestral (spell_conjure_fire - spell1)
##   * Feixe Arcano (spell_conjure_sword - spell2)
##   * Levitação Arcana / Vórtice (spell_conjure_gravity - spell3)
## ============================================================================
class_name ConjurationProjectile
extends Area2D

@export var speed: float = 750.0
@export var damage: int = 40
@export var lifetime: float = 3.0

var spell_id: String = "spell_conjure_fire"
var damage_multiplier: float = 1.0
var direction: Vector2 = Vector2.RIGHT
var owner_body: Node = null

@onready var anim_sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")
@onready var col_shape: CollisionShape2D = get_node_or_null("CollisionShape2D")


func _ready() -> void:
	monitoring = true
	body_entered.connect(_on_body_entered)
	rotation = direction.angle()
	get_tree().create_timer(lifetime).timeout.connect(queue_free)

	_setup_spell_appearance()


func _setup_spell_appearance() -> void:
	if anim_sprite == null:
		return

	if spell_id == "spell_conjure_sword":
		# Feixe Arcano (antiga espada / spell2)
		speed = 900.0
		damage = 50
		anim_sprite.play(&"spell_conjure_sword")
		anim_sprite.scale = Vector2(0.35, 0.35)
		if col_shape != null:
			var rect := RectangleShape2D.new()
			rect.size = Vector2(140.0, 24.0)
			col_shape.shape = rect
	elif spell_id == "spell_conjure_gravity":
		# Levitação Arcana (vórtice gravitacional / spell3)
		speed = 550.0
		damage = 35
		anim_sprite.play(&"spell_conjure_gravity")
		anim_sprite.scale = Vector2(0.24, 0.24)
		if col_shape != null:
			var circle := CircleShape2D.new()
			circle.radius = 36.0
			col_shape.shape = circle
	else:
		# Chama Ancestral (onda de fogo ancestral / spell1)
		speed = 750.0
		damage = 40
		anim_sprite.play(&"spell_conjure_fire")
		anim_sprite.scale = Vector2(0.20, 0.20)
		if col_shape != null:
			var rect := RectangleShape2D.new()
			rect.size = Vector2(120.0, 60.0)
			col_shape.shape = rect

	damage = maxi(1, int(round(float(damage) * damage_multiplier)))


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta


func _on_body_entered(body: Node) -> void:
	if body == owner_body or body.is_in_group("player"):
		return
	if body.has_method("take_damage"):
		var callable: Callable = body.take_damage
		if callable.get_argument_count() >= 2:
			body.take_damage(damage, global_position)
		else:
			body.take_damage(damage)
	queue_free()
