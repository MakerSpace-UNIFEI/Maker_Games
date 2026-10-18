## ============================================================================
## INTERFACE: BossHealthBarUI (Barra de Vida do Chefe Tharagon)
## ============================================================================
## RESPONSABILIDADE:
## - Exibe a barra de vida monumental do chefe no centro inferior da tela.
## - Exibe o nome imponente "THARAGON", subtítulo e vida numérica (1000/1000).
## - Sistema de barra dupla estilo Souls: barra principal carmesim com
##   barra fantasma (ghost bar) de dano recente que desce suavemente via Tween.
## - Reage a sinais diretos do chefe ou do EventBus (entity_health_changed).
## - Efeito visual de vitória ao zerar os pontos de vida ("THARAGON DERROTADO").
## ============================================================================
class_name BossHealthBarUI
extends CanvasLayer

@export var boss: Node = null
@export var boss_name: String = "THARAGON"
@export var boss_title: String = "— O Flagelo da Catedral —"

@onready var container: Control = $BarContainer
@onready var name_label: Label = $BarContainer/VBoxContainer/HeaderBox/NameLabel
@onready var title_label: Label = $BarContainer/VBoxContainer/HeaderBox/TitleLabel
@onready var hp_label: Label = $BarContainer/VBoxContainer/HeaderBox/HpLabel
@onready var damage_bar: ProgressBar = $BarContainer/VBoxContainer/BarsOverlay/DamageBar
@onready var health_bar: ProgressBar = $BarContainer/VBoxContainer/BarsOverlay/HealthBar

var _max_hp: int = 1000
var _current_hp: int = 1000
var _damage_tween: Tween = null


func _ready() -> void:
	layer = 10
	if name_label != null:
		name_label.text = boss_name
	if title_label != null:
		title_label.text = boss_title

	# Conecta com EventBus para sincronização universal
	EventBus.entity_health_changed.connect(_on_entity_health_changed)
	EventBus.entity_died.connect(_on_entity_died)

	if boss == null:
		_find_boss()
	else:
		_bind_boss(boss)

	# Se nenhum boss for encontrado no início, esconde a barra até ele aparecer
	if boss == null:
		visible = false
	else:
		_update_display(_current_hp, _max_hp, false)


func _find_boss() -> void:
	var found: Node = get_tree().get_first_node_in_group("boss")
	if found != null:
		_bind_boss(found)


func _bind_boss(target: Node) -> void:
	boss = target
	visible = true

	if "max_health" in boss:
		_max_hp = boss.max_health
	if "current_health" in boss:
		_current_hp = boss.current_health

	if boss.has_signal("health_changed") and not boss.is_connected("health_changed", _on_boss_health_changed):
		boss.connect("health_changed", _on_boss_health_changed)
	if boss.has_signal("died") and not boss.is_connected("died", _on_boss_died):
		boss.connect("died", _on_boss_died)

	_update_display(_current_hp, _max_hp, false)


func _on_boss_health_changed(current: int, max_val: int) -> void:
	_update_display(current, max_val, true)


func _on_entity_health_changed(entity: Node, current: int, max_val: int) -> void:
	if entity == boss or (boss == null and entity.is_in_group("boss")):
		if boss == null:
			_bind_boss(entity)
		_update_display(current, max_val, true)


func _on_entity_died(entity: Node) -> void:
	if entity == boss or (boss != null and entity == boss):
		_on_boss_died()


func _on_boss_died() -> void:
	if hp_label != null:
		hp_label.text = "0 / %d" % _max_hp
	if name_label != null:
		name_label.text = "THARAGON DERROTADO"
		name_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.3))

	# Animação suave de desaparecimento após a vitória
	var t := create_tween()
	t.tween_interval(2.5)
	t.tween_property(container, "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: visible = false)


func _update_display(current: int, max_val: int, animate_damage: bool) -> void:
	_max_hp = maxi(1, max_val)
	_current_hp = clampi(current, 0, _max_hp)

	var ratio: float = float(_current_hp) / float(_max_hp)

	if hp_label != null:
		hp_label.text = "%d / %d" % [_current_hp, _max_hp]

	if health_bar != null:
		health_bar.value = ratio

	if damage_bar != null:
		if not animate_damage:
			damage_bar.value = ratio
		else:
			# Barra fantasma de dano desce suavemente com atraso
			if _damage_tween != null and _damage_tween.is_valid():
				_damage_tween.kill()
			_damage_tween = create_tween()
			_damage_tween.tween_interval(0.25)
			_damage_tween.tween_property(damage_bar, "value", ratio, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
