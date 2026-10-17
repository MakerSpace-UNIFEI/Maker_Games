extends CharacterBody2D

const SPEED := 300.0
const ACCEL := 3000.0
const FRICTION := 1800.0
const JUMP_VELOCITY := -380.0
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.1

@export var attack_speed := 1.0   # 2.0 = o dobro da velocidade

var facing := 1
var coyote := 0.0
var jump_buffer := 0.0

@export var jump_height := 150.0        # pixels (uns 2,5 tiles de 32px)
@export var time_to_apex := 0.5      # segundos até o ponto mais alto
@export var fall_gravity_mult := 1.6   # cai mais rápido do que sobe
@export var max_fall_speed := 700.0

var jump_gravity: float
var jump_velocity: float

const ARROW_SCENE := preload("res://scenes/player/arrow.tscn")   # ajuste o caminho

@export var arrow_cooldown := 0.4
var arrow_timer := 0.0

func _ready() -> void:
	jump_gravity = (2.0 * jump_height) / pow(time_to_apex, 2)
	jump_velocity = -jump_gravity * time_to_apex

@onready var sprite: Sprite2D = $Sprite2D
@onready var sword: Node2D = $sword

func _physics_process(delta: float) -> void:
	# Gravidade: mais forte na descida (e se soltou o botão subindo)
	if not is_on_floor():
		var g := jump_gravity
		if velocity.y > 0.0:
			g *= fall_gravity_mult
		velocity.y = min(velocity.y + g * delta, max_fall_speed)

	coyote = COYOTE_TIME if is_on_floor() else coyote - delta
	jump_buffer = JUMP_BUFFER if Input.is_action_just_pressed("jump") else jump_buffer - delta

	if jump_buffer > 0.0 and coyote > 0.0:
		velocity.y = jump_velocity
		jump_buffer = 0.0
		coyote = 0.0

	# Pulo variável: soltar o botão corta o pulo
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= 0.4

	# Movimento horizontal com aceleração
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * SPEED, ACCEL * delta)
		# Trava a direção durante o swing, como no Terraria
		if not sword.attacking:
			facing = int(sign(dir))
			sprite.flip_h = facing < 0
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	# Ataque (segurar = auto-swing)
	if Input.is_action_pressed("attack"):
		sword.attack(facing, attack_speed)

	arrow_timer -= delta
	if Input.is_action_just_pressed("arrow") and arrow_timer <= 0.0:
		shoot_arrow()
		arrow_timer = arrow_cooldown

	move_and_slide()

func shoot_arrow() -> void:
	var arrow := ARROW_SCENE.instantiate()
	arrow.direction = Vector2(facing, 0)
	arrow.owner_body = self
	arrow.global_position = global_position + Vector2(20 * facing, 0)
	get_parent().add_child(arrow)   # na cena principal, não como filho do player
