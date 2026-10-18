## ============================================================================
## ENTIDADE / EQUIPAMENTO: Shield (Escudo Roxo)
## ============================================================================
## RESPONSABILIDADE:
## - Representa o equipamento de defesa (cubo roxo).
## - Exibe a postura de guarda quando o jogador segura a tecla 'E'.
## - Sinaliza visualmente a janela de Parry (com brilho místico intenso) e
##   o bloqueio regular.
## ============================================================================
class_name PlayerShield
extends Node2D

@onready var sprite: Sprite2D = $Sprite2D

var is_active: bool = false
var _base_scale: Vector2 = Vector2.ONE
var _tween: Tween = null


func _ready() -> void:
	visible = false
	if sprite != null:
		sprite.visible = false
		_base_scale = sprite.scale


## Ativa o escudo na direção em que o jogador está olhando
func activate(facing: int, is_parry: bool = false) -> void:
	visible = true
	is_active = true
	if sprite != null:
		sprite.visible = false
		sprite.flip_h = facing < 0

	if is_parry:
		# Brilho místico brilhante no parry
		modulate = Color(1.8, 1.4, 2.5, 1.0)
	else:
		# Cor padrão do cubo roxo
		modulate = Color(1.0, 1.0, 1.0, 0.95)


## Atualiza o estado visual conforme o parry expira para defesa normal
func set_parry_visual(is_parry: bool) -> void:
	if not is_active:
		return
	if is_parry:
		modulate = Color(1.6, 1.3, 2.2, 1.0)
	else:
		modulate = Color(1.0, 1.0, 1.0, 0.88)


## Desativa e oculta o escudo
func deactivate() -> void:
	is_active = false
	visible = false
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if sprite != null:
		sprite.scale = _base_scale


## Feedback visual imediato quando um golpe inimigo é aparado com sucesso (Parry)
func trigger_parry_feedback() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

	_tween = create_tween()
	modulate = Color(2.5, 2.5, 3.0, 1.0)
	if sprite != null:
		sprite.scale = _base_scale * 1.35
		_tween.tween_property(sprite, "scale", _base_scale, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 0.9), 0.25)
