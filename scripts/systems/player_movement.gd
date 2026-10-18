## ============================================================================
## ENTIDADE / SISTEMA: Pierro (Protagonista - Movimentação, Status e Combate)
## ============================================================================
## RESPONSABILIDADE:
## - Controla a movimentação física completa do protagonista Pierro (CharacterBody2D).
## - Gerencia Status (Vida, Velocidade, Altura do Pulo, Invulnerabilidade).
## - Movimentação e Física:
##     * Deslocamento horizontal, aceleração, atrito, gravidade.
##     * Pulo variável sustentado, Apex Smoothing, Coyote Time e Jump Buffer.
##     * Travessia e assistência de subida em plataformas One-Way.
##     * Dash veloz com Shift.
## - Sistema de Upgrades e Equipamentos:
##     * Maldições (`curses: int = 1`): Determina a quantidade de slots de Mente.
##     * Pontos de Melhorias (`upgrade_points: int = 0`): Consumidos para adquirir
##       melhorias passivas na barraca de equipamentos.
##     * Equipamentos dos Braços (Espada, Escudo, Arco, Catalisador).
##     * Magias de Mente (Magia de Voz e Magia de Conjuração).
## - Sistema de Movimentação e Físicas:
##     * WASD / Setas / Analógico: Movimentação horizontal e vertical.
##     * 'Espaço' (ou 'W' / 'Seta Cima'): Pulo com altura variável e coyote time.
##     * 'Shift': Dash veloz.
##     * 'S' (ou 'Seta Baixo'): Atravessar plataformas One-Way.
## - Sistema de Combate e Habilidades:
##     * Botão Esquerdo do Mouse (ou 'J'): Ataque fraco da espada.
##     * 'Q' (ou 'K'): Ataque forte da espada (dano aumentado, porém mais lento).
##     * 'E', 'F' (ou Botão do Meio do Mouse): Defesa com o Escudo Roxo (com janela de Parry que nega 100% de dano!).
##     * Botão Direito do Mouse: Disparo com Arco e Flecha puxando e atirando à distância.
##     * '1' (ou 'V'): Magia do tipo VOZ (conjuração imediata com Cooldown).
##     * 'R' (ou '2'): Magia de CONJURAÇÃO (câmera lenta + código ritual com as setas ou WASD).
## - Integração com Diálogos do Dialogic (congela física durante conversas).
## ============================================================================
class_name Pierro
extends CharacterBody2D


# =============================================================================
# AÇÕES DO INPUTMAP
# =============================================================================
const ACTION_LEFT: StringName = &"move_left"
const ACTION_RIGHT: StringName = &"move_right"
const ACTION_UP: StringName = &"move_up"
const ACTION_DOWN: StringName = &"move_down"
const ACTION_JUMP: StringName = &"jump"

# Ações de Combate e Habilidades
const ACTION_ATTACK_WEAK: StringName = &"attack_weak"
const ACTION_ATTACK_HEAVY: StringName = &"attack_heavy"
const ACTION_DEFENSE: StringName = &"defense"
const ACTION_ARROW: StringName = &"arrow"
const ACTION_SPELL_VOICE: StringName = &"spell_voice"
const ACTION_SPELL_VOICE_1: StringName = &"spell_voice_1"
const ACTION_SPELL_VOICE_2: StringName = &"spell_voice_2"
const ACTION_SPELL_VOICE_3: StringName = &"spell_voice_3"
const ACTION_SPELL_CONJURE: StringName = &"spell_conjure"
const ACTION_DASH: StringName = &"dash"

## Limite máximo de Magias de Voz equipadas simultaneamente (Botões 1, 2 e 3).
const MAX_VOICE_SPELLS: int = 3

# =============================================================================
# STATUS DO PROTAGONISTA
# =============================================================================
@export_group("Status do Protagonista")
## Vida máxima do protagonista.
@export var max_health: int = 100:
	set(value):
		var old_max: int = max_health
		max_health = maxi(1, value)
		if not is_inside_tree() or current_health == old_max or current_health > max_health:
			current_health = max_health
		if is_inside_tree():
			EventBus.entity_health_changed.emit(self, current_health, max_health)
			EventBus.player_stats_changed.emit(self)

## Vida atual do protagonista.
@export var current_health: int = 100:
	set(value):
		var previous_health: int = current_health
		current_health = clampi(value, 0, max_health)
		if is_inside_tree() and current_health != previous_health:
			EventBus.entity_health_changed.emit(self, current_health, max_health)
			if current_health <= 0 and not _is_dead:
				_die()
			elif current_health > 0:
				_is_dead = false

## Velocidade de movimento horizontal do protagonista (pixels por segundo).
@export var speed: float = 300.0:
	set(value):
		speed = maxf(0.0, value)
		if is_inside_tree():
			EventBus.player_stats_changed.emit(self)

## Altura / Força base do pulo (valor positivo).
@export var jump_height: float = 450.0:
	set(value):
		jump_height = absf(value)
		min_jump_velocity = -jump_height
		if is_inside_tree():
			EventBus.player_stats_changed.emit(self)

## Tempo de invencibilidade (em segundos) após receber dano.
@export var invulnerability_duration: float = 0.6


# =============================================================================
# SISTEMA DE UPGRADES
# =============================================================================
@export_group("Sistema de Upgrades")
## Status da Run: Quantas vezes o jogador já morreu para Tharagon.
@export var run: int = 0:
	set(value):
		run = maxi(0, value)
		if is_inside_tree():
			EventBus.player_stats_changed.emit(self)

## Limite máximo de Maldições, Melhorias e Braços Extras que o protagonista pode possuir.
const MAX_CURSES: int = 3
const MAX_IMPROVEMENTS: int = 3
const MAX_EXTRA_ARMS: int = 2

## Maldições adquiridas pelo protagonista durante o jogo (Limite: 3).
## DETERMINA A QUANTIDADE DE SLOTS DE MAGIAS NA MENTE (inicia em 2 slots, máximo 3).
## Conforme o jogador ganha novas maldições, slots adicionais são liberados na Mente.
@export var curses: int = 2:
	set(value):
		curses = clampi(value, 1, MAX_CURSES)
		while mind_spells.size() < curses:
			mind_spells.append(null)
		while mind_spells.size() > curses:
			mind_spells.pop_back()
		if is_inside_tree():
			EventBus.player_stats_changed.emit(self)

## Lista de dados/identificadores das maldições ativas do protagonista (máximo 3).
@export var acquired_curses: Array = []

## Lista de dados/identificadores das melhorias ativas do protagonista (máximo 3).
@export var acquired_improvements: Array = []

## Pontos de Melhorias.
## Recursos acumulados pelo protagonista para adquirir MELHORIAS PASSIVAS
## na barraca de equipamentos (ex: aumento permanente de Vida e Dano).
@export var upgrade_points: int = 0

## Equipamento no Braço 1 (Esquerdo)
@export var arm_left: Upgrade = null

## Equipamento no Braço 2 (Direito)
@export var arm_right: Upgrade = null

## Quantidade de espaços de braços extras desbloqueados (máx. 2 braços extras -> até 4 braços no total)
@export var extra_arm_slots: int = 0

## Equipamentos nos Braços Extras (Braço 3 e Braço 4)
@export var extra_arms: Array[Upgrade] = []

## Multiplicadores acumulativos de dano físico (Espada e Arco) e mágico (Voz e Símbolos)
@export var physical_damage_multiplier: float = 1.0
@export var magic_damage_multiplier: float = 1.0

var _base_max_health: int = 100
var _base_speed: float = 300.0

## Magias equipadas na Mente (capacidade máxima regida pela quantidade de Maldições)
@export var mind_spells: Array[Upgrade] = []

## Magias de Símbolos desbloqueadas pelo protagonista (exibidas no Glossário à esquerda)
@export var unlocked_symbol_spells: Array[Upgrade] = []

## Melhorias passivas ativas desbloqueadas
@export var active_perks: Array[Upgrade] = []


# =============================================================================
# DEFESA, PARRY E DASH
# =============================================================================
@export_group("Defesa e Parry")
## Janela inicial da defesa (em segundos) onde o bloqueio é considerado PARRY perfeito (0 dano).
@export var parry_window: float = 0.2
## Redução percentual de dano durante a defesa regular (0.6 = reduz 60% do dano).
@export var defense_damage_reduction: float = 0.6

@export_group("Dash")
## Velocidade de arrancada do Dash.
@export var dash_speed: float = 750.0
## Duração do Dash em segundos (deslocamento ~165px, superior à distância do pulo).
@export var dash_duration: float = 0.22
## Tempo de recarga entre dashes (em segundos).
@export var dash_cooldown: float = 0.45


# =============================================================================
# PROPRIEDADES AVANÇADAS DE FÍSICA
# =============================================================================
@export_group("Movimento Horizontal")
@export var acceleration: float = 1800.0
@export var friction: float = 2000.0

@export_group("Modo")
@export var use_gravity: bool = true
@export var gravity_scale: float = 1.0

@export_group("Pulo")
@export var jump_hold_gravity_scale: float = 0.5
@export var jump_release_gravity_scale: float = 1.0
@export var fall_gravity_scale: float = 1.0
@export var apex_velocity_threshold: float = 80.0
@export var apex_gravity_scale: float = 0.65
@export var max_fall_speed: float = 900.0

@export_group("Tolerância de Input")
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.1

@export_group("Plataformas One-Way")
@export var tilemap: TileMap = null
@export var drop_through_duration: float = 0.15
@export var drop_through_velocity: float = 120.0
@export var enable_platform_boost: bool = true
@export var one_way_source_id: int = 1
@export var one_way_tilemap_layer: int = 0
@export var platform_boost_threshold: float = 36.0
@export var platform_boost_impulse: float = -175.0
@export var platform_boost_max_fall_speed: float = 150.0
@export var platform_boost_cooldown: float = 0.3

@export_group("Combate e Cenas")
@export var attack_speed: float = 1.0
@export var arrow_cooldown: float = 0.4
@export var arrow_scene: PackedScene = preload("res://scenes/player/arrow.tscn")
@export var shield_scene: PackedScene = preload("res://scenes/player/shield.tscn")
@export var voice_blast_scene: PackedScene = preload("res://scenes/player/voice_blast.tscn")
@export var conjuration_projectile_scene: PackedScene = preload("res://scenes/player/conjuration_projectile.tscn")
@export var conjuration_overlay_scene: PackedScene = preload("res://scenes/ui/conjuration_overlay.tscn")
@export var spells_hud_scene: PackedScene = preload("res://scenes/ui/spells_hud.tscn")
@export_group("Animações do Pierro")
@export var pierro_frames: SpriteFrames = preload("res://resources/animations/pierro_frames.tres")
@export var bow_frames: SpriteFrames = preload("res://resources/animations/pierro_bow_frames.tres")
@export var bow_scale: Vector2 = Vector2(0.0354, 0.0354)
@export var bow_animation_speed: float = 12.0

## Escalas proporcionais calculadas para cada animação manter o Pierro em ~128px de altura (2 tiles de altura)
const ANIMATION_SCALES: Dictionary = {
	&"idle": Vector2(0.0934, 0.0934),
	&"run_walk": Vector2(0.094, 0.094),
	&"shield": Vector2(0.114, 0.114),
	&"spell": Vector2(0.0902, 0.0902),
	&"sword": Vector2(0.106, 0.106),
	&"arco": Vector2(0.0708, 0.0708),
}


# =============================================================================
# VARIÁVEIS INTERNAS
# =============================================================================
var min_jump_velocity: float = -450.0:
	set(value):
		min_jump_velocity = -absf(value)
		if not is_equal_approx(jump_height, absf(value)):
			jump_height = absf(value)

var _default_gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)

@onready var anim_sprite: AnimatedSprite2D = _setup_animated_sprite()
@onready var sprite: Node2D = get_node_or_null("Sprite2D") if get_node_or_null("Sprite2D") != null else anim_sprite
@onready var bow_anim: AnimatedSprite2D = anim_sprite
@onready var collision_shape: CollisionShape2D = _find_collision_shape()
@onready var sword: Node2D = get_node_or_null("sword")
var shield_node: PlayerShield = null
var conjuration_overlay: ConjurationOverlay = null
var _arrow_spawned_this_shot: bool = false
var _current_action_anim: StringName = &""

var _is_jumping: bool = false
var _is_dead: bool = false
var _invulnerability_timer: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _drop_through_timer: float = 0.0
var _platform_boost_timer: float = 0.0

var is_dialogue_active: bool = false
var facing: int = 1
var _arrow_timer: float = 0.0

# Estado de Dash
var is_dashing: bool = false
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_direction: float = 1.0

# Estado de Defesa e Parry
var is_defending: bool = false
var is_parrying: bool = false
var _parry_timer: float = 0.0
## Tempo de recarga do escudo (em segundos) após soltar a tecla de defesa.
@export var shield_cooldown: float = 2.0
var _shield_cooldown_timer: float = 0.0

# Recargas de Magias (por ID de magia e timers de compatibilidade)
var _spell_cooldowns: Dictionary = {}
var _spell_cooldown_max: Dictionary = {}
var _voice_cooldown_timer: float = 0.0
var _voice_cooldown_max: float = 4.0
var _conjuration_cooldown_timer: float = 0.0
var _conjuration_cooldown_max: float = 6.0


# =============================================================================
# CICLO DE VIDA
# =============================================================================
func _ready() -> void:
	add_to_group("player")
	_setup_input_actions()
	min_jump_velocity = -absf(jump_height)
	current_health = clampi(current_health, 0, max_health)
	set_collision_mask_value(1, true)
	set_collision_mask_value(2, true)
	z_index = 1

	_setup_shield_node()
	if anim_sprite == null:
		anim_sprite = _setup_animated_sprite()
	bow_anim = anim_sprite
	_play_animation(&"idle")
	_setup_default_upgrades()
	_setup_hud_and_overlays()

	EventBus.camera_target_changed.emit(self)
	EventBus.entity_health_changed.emit(self, current_health, max_health)
	EventBus.player_stats_changed.emit(self)

	if Dialogic != null:
		if not Dialogic.timeline_started.is_connected(_on_dialogue_started):
			Dialogic.timeline_started.connect(_on_dialogue_started)
		if not Dialogic.timeline_ended.is_connected(_on_dialogue_ended):
			Dialogic.timeline_ended.connect(_on_dialogue_ended)


func _setup_bow_animation() -> void:
	if anim_sprite == null:
		anim_sprite = _setup_animated_sprite()
	bow_anim = anim_sprite


func _setup_animated_sprite() -> AnimatedSprite2D:
	var node: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if node == null:
		node = get_node_or_null("BowAnimatedSprite") as AnimatedSprite2D
	if node == null and sprite is AnimatedSprite2D:
		node = sprite as AnimatedSprite2D
	if node == null:
		node = AnimatedSprite2D.new()
		node.name = "AnimatedSprite2D"
		node.z_index = 1
		add_child(node)
		var base_pos: Vector2 = Vector2.ZERO
		if sprite != null:
			base_pos = sprite.position
		elif collision_shape != null:
			base_pos = collision_shape.position
		node.position = base_pos

	if pierro_frames != null:
		node.sprite_frames = pierro_frames
	elif bow_frames != null and node.sprite_frames == null:
		node.sprite_frames = bow_frames

	node.centered = true
	node.visible = true
	var base_scale: Vector2 = ANIMATION_SCALES.get(&"idle", Vector2(0.0934, 0.0934))
	node.scale = base_scale

	if sprite != null and sprite != node:
		sprite.visible = false

	if not node.animation_finished.is_connected(_on_animation_finished):
		node.animation_finished.connect(_on_animation_finished)
	if not node.frame_changed.is_connected(_on_animation_frame_changed):
		node.frame_changed.connect(_on_animation_frame_changed)

	return node


func _setup_shield_node() -> void:
	shield_node = get_node_or_null("Shield") as PlayerShield
	if shield_node == null and shield_scene != null:
		shield_node = shield_scene.instantiate() as PlayerShield
		if shield_node != null:
			shield_node.name = "Shield"
			shield_node.z_index = 2
			add_child(shield_node)
			_update_shield_position()
			shield_node.deactivate()


## Mantém o escudo alinhado ao centro visual do Pierro na direção correta
func _update_shield_position() -> void:
	if shield_node == null:
		return
	var base_pos: Vector2 = Vector2.ZERO
	if anim_sprite != null:
		base_pos = anim_sprite.position
	elif sprite != null:
		base_pos = sprite.position
	elif collision_shape != null:
		base_pos = collision_shape.position
	shield_node.position = base_pos + Vector2(50.0 * facing, 0.0)
	shield_node.z_index = 2


## Retorna quantos braços possuem um determinado tipo de arma equipado
func count_equipped_arm(type: Upgrade.ArmType) -> int:
	if type == Upgrade.ArmType.SHIELD and is_shield_forbidden():
		return 0
	var count: int = 0
	if arm_left != null and arm_left.arm_type == type:
		count += 1
	if arm_right != null and arm_right.arm_type == type:
		count += 1
	var max_extra: int = mini(extra_arm_slots, extra_arms.size())
	for i in range(max_extra):
		var ex: Upgrade = extra_arms[i]
		if ex != null and ex.arm_type == type:
			count += 1
	return count


## Verifica se uma determinada categoria de arma está equipada em algum dos braços ativos
func has_equipped_arm(type: Upgrade.ArmType) -> bool:
	return count_equipped_arm(type) > 0


## Verifica se um ID específico de equipamento está equipado nos braços ativos
func has_equipped_arm_id(arm_id: String) -> bool:
	if arm_id == "shield" and is_shield_forbidden():
		return false
	if arm_left != null and arm_left.id == arm_id:
		return true
	if arm_right != null and arm_right.id == arm_id:
		return true
	var max_extra: int = mini(extra_arm_slots, extra_arms.size())
	for i in range(max_extra):
		var ex: Upgrade = extra_arms[i]
		if ex != null and ex.id == arm_id:
			return true
	return false


## Retorna o número total de espaços de braço disponíveis (2 base + até 2 extras)
func get_total_arm_slots() -> int:
	return 2 + clampi(extra_arm_slots, 0, MAX_EXTRA_ARMS)


## Verifica quantas instâncias de uma maldição específica estão ativas
func count_curse_id(c_id: String) -> int:
	var count: int = 0
	for item in acquired_curses:
		if item is Dictionary and item.get("id", "") == c_id:
			count += 1
		elif str(item) == c_id:
			count += 1
	return count


func has_curse_id(c_id: String) -> bool:
	return count_curse_id(c_id) > 0


## Verifica quantas instâncias de uma melhoria pós-morte específica estão ativas
func count_improvement_id(imp_id: String) -> int:
	var count: int = 0
	for item in acquired_improvements:
		if item is Dictionary and item.get("id", "") == imp_id:
			count += 1
		elif str(item) == imp_id:
			count += 1
	return count


func has_improvement_id(imp_id: String) -> bool:
	return count_improvement_id(imp_id) > 0


## Verifica quantas instâncias de uma melhoria da Cabana (Perk) específica foram adquiridas
func count_perk_id(perk_id: String) -> int:
	var count: int = 0
	for p in active_perks:
		if p != null and p.id == perk_id:
			count += 1
	return count


## Restrições definitivas de Maldições
func is_shield_forbidden() -> bool:
	return has_curse_id("curse_no_shield")


func is_voice_magic_forbidden() -> bool:
	return has_curse_id("curse_no_voice_magic")


func is_symbol_magic_forbidden() -> bool:
	return has_curse_id("curse_no_symbol_magic")


func get_physical_damage_multiplier() -> float:
	return physical_damage_multiplier


func get_magic_damage_multiplier() -> float:
	return magic_damage_multiplier


## Multiplicador final de dano da Espada: combina bônus de dano físico + quantidade de espadas equipadas
func get_sword_damage_multiplier() -> float:
	var sword_count: int = maxi(1, count_equipped_arm(Upgrade.ArmType.SWORD))
	return physical_damage_multiplier * float(sword_count)


## Recalcula todos os status, limites de braços, restrições e zoom da câmera a partir das Maldições, Melhorias e Perks
func recalculate_stats(heal_to_full: bool = false) -> void:
	var catalog: Dictionary = Upgrade.get_catalog()

	# 1. Espaços de braço extras (máx. 2 braços extras)
	extra_arm_slots = clampi(count_improvement_id("imp_extra_arm"), 0, MAX_EXTRA_ARMS)
	while extra_arms.size() < extra_arm_slots:
		extra_arms.append(catalog.get("sword", null))
	while extra_arms.size() > MAX_EXTRA_ARMS:
		extra_arms.pop_back()

	# 2. Multiplicadores acumulativos de dano físico e mágico
	physical_damage_multiplier = 1.0 + 0.50 * float(count_improvement_id("imp_phys_damage")) + 0.25 * float(count_perk_id("perk_phys_damage"))
	magic_damage_multiplier = 1.0 + 1.00 * float(count_improvement_id("imp_magic_damage")) + 0.25 * float(count_perk_id("perk_magic_damage"))

	# 3. Velocidade acumulativa da Cabana
	speed = _base_speed + 40.0 * float(count_perk_id("perk_swiftness"))

	# 4. Vida Máxima (base 100 + 25 por Vitalidade da Cabana - 20 por Maldição de Sangue Drenado, mínimo 20)
	var target_max_hp: int = maxi(20, _base_max_health + 25 * count_perk_id("perk_vitality") - 20 * count_curse_id("curse_less_health"))
	var prev_max_hp: int = max_health
	max_health = target_max_hp
	if heal_to_full:
		current_health = max_health
	elif target_max_hp > prev_max_hp:
		current_health = mini(max_health, current_health + (target_max_hp - prev_max_hp))
	else:
		current_health = mini(current_health, max_health)

	# 5. Aplica restrição da maldição de proibição de escudos
	if is_shield_forbidden():
		if arm_left != null and arm_left.arm_type == Upgrade.ArmType.SHIELD:
			arm_left = catalog.get("sword", null)
		if arm_right != null and arm_right.arm_type == Upgrade.ArmType.SHIELD:
			arm_right = catalog.get("bow", null)
		for i in range(extra_arms.size()):
			if extra_arms[i] != null and extra_arms[i].arm_type == Upgrade.ArmType.SHIELD:
				extra_arms[i] = catalog.get("sword", null)
		if is_defending or is_parrying:
			is_defending = false
			is_parrying = false
			if shield_node != null:
				shield_node.deactivate()

	# 6. Aplica restrições de magias de voz e de símbolos nos slots de Mente
	if is_voice_magic_forbidden():
		for i in range(mind_spells.size()):
			if mind_spells[i] != null and mind_spells[i].spell_type == Upgrade.SpellType.VOICE:
				mind_spells[i] = null
	if is_symbol_magic_forbidden():
		for i in range(mind_spells.size()):
			if mind_spells[i] != null and mind_spells[i].spell_type == Upgrade.SpellType.CONJURATION:
				mind_spells[i] = null
		if conjuration_overlay != null and conjuration_overlay.is_active:
			conjuration_overlay.cancel_conjuration()

	# 7. Aplica zoom na câmera caso possua a maldição que diminui a área de visão
	var vision_curse_stacks: int = count_curse_id("curse_less_vision")
	var zoom_factor: float = 1.0 + 0.35 * float(vision_curse_stacks)
	var zoom_vec := Vector2(zoom_factor, zoom_factor)
	if is_inside_tree():
		_apply_camera_zoom(zoom_vec)
		call_deferred(&"_apply_camera_zoom", zoom_vec)
		EventBus.player_stats_changed.emit(self)


func _apply_camera_zoom(zoom_vec: Vector2) -> void:
	if not is_inside_tree():
		return
	EventBus.camera_zoom_changed.emit(zoom_vec)
	var vp: Viewport = get_viewport()
	if vp != null:
		var cam: Camera2D = vp.get_camera_2d()
		if cam != null:
			cam.zoom = zoom_vec


## Verifica se uma magia do tipo especificado está equipada nos slots de mente
func has_equipped_mind_spell(spell_t: Upgrade.SpellType) -> bool:
	if spell_t == Upgrade.SpellType.VOICE and is_voice_magic_forbidden():
		return false
	if spell_t == Upgrade.SpellType.CONJURATION and is_symbol_magic_forbidden():
		return false
	for sp in mind_spells:
		if sp != null and sp.spell_type == spell_t:
			return true
	return false


func _setup_default_upgrades() -> void:
	_base_max_health = max_health
	_base_speed = speed

	if GameManager != null and GameManager.has_saved_data:
		GameManager.load_player_data(self)
		recalculate_stats(true)
		return

	var catalog: Dictionary = Upgrade.get_catalog()
	if arm_left == null and catalog.has("sword"):
		arm_left = catalog["sword"]
	if arm_right == null and catalog.has("shield"):
		arm_right = catalog["shield"]

	# Inicialmente temos 2 slots de Mente com 2 magias equipadas
	if mind_spells.is_empty():
		if catalog.has("spell_voice_wind"):
			mind_spells.append(catalog["spell_voice_wind"])
		if catalog.has("spell_conjure_fire"):
			mind_spells.append(catalog["spell_conjure_fire"])

	while mind_spells.size() < curses:
		mind_spells.append(null)

	# Todas as magias de símbolos desbloqueadas para o Glossário à esquerda
	if unlocked_symbol_spells.is_empty():
		unlocked_symbol_spells = Upgrade.get_symbol_spells()

	recalculate_stats(true)


func _setup_hud_and_overlays() -> void:
	call_deferred("_deferred_setup_hud")


func _deferred_setup_hud() -> void:
	# Spells HUD
	var current_hud: Node = null
	if get_tree() != null and get_tree().current_scene != null:
		current_hud = get_tree().current_scene.find_child("SpellsHUD", true, false)
	if current_hud == null and spells_hud_scene != null:
		var hud_inst := spells_hud_scene.instantiate() as SpellsHUD
		if hud_inst != null:
			hud_inst.player = self
			if get_tree().current_scene != null:
				get_tree().current_scene.add_child(hud_inst)
			else:
				get_parent().add_child(hud_inst)

	# Conjuration Overlay (Glossário de Magias de Símbolos à Esquerda)
	var current_overlay: Node = null
	if get_tree() != null and get_tree().current_scene != null:
		current_overlay = get_tree().current_scene.find_child("ConjurationOverlay", true, false)
	if current_overlay != null and current_overlay is ConjurationOverlay:
		conjuration_overlay = current_overlay as ConjurationOverlay
		conjuration_overlay.bind_player(self)
	elif conjuration_overlay_scene != null:
		conjuration_overlay = conjuration_overlay_scene.instantiate() as ConjurationOverlay
		if conjuration_overlay != null:
			conjuration_overlay.bind_player(self)
			if get_tree().current_scene != null:
				get_tree().current_scene.add_child(conjuration_overlay)
			else:
				get_parent().add_child(conjuration_overlay)


func _on_dialogue_started() -> void:
	is_dialogue_active = true
	velocity.x = 0.0
	_jump_buffer_timer = 0.0
	is_defending = false
	is_parrying = false
	if shield_node != null:
		shield_node.deactivate()
	_current_action_anim = &""
	_stop_bow_animation()
	_play_animation(&"idle")


func _on_dialogue_ended() -> void:
	is_dialogue_active = false
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner != null:
		focus_owner.release_focus()


# =============================================================================
# FÍSICA E MOVIMENTAÇÃO
# =============================================================================
func _physics_process(delta: float) -> void:
	if _invulnerability_timer > 0.0:
		_invulnerability_timer = maxf(0.0, _invulnerability_timer - delta)

	# Cooldowns individuais de Magias e Habilidades
	for s_id in _spell_cooldowns.keys():
		var rem: float = float(_spell_cooldowns[s_id])
		if rem > 0.0:
			_spell_cooldowns[s_id] = maxf(0.0, rem - delta)

	if _voice_cooldown_timer > 0.0:
		_voice_cooldown_timer = maxf(0.0, _voice_cooldown_timer - delta)
	if _conjuration_cooldown_timer > 0.0:
		_conjuration_cooldown_timer = maxf(0.0, _conjuration_cooldown_timer - delta)
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)

	# Durante diálogos, fim de jogo ou estado de morte, congela comandos
	if _is_dead or is_dialogue_active or (Dialogic != null and Dialogic.current_timeline != null) or (GameManager != null and GameManager.current_state == GameManager.GameState.GAME_OVER):
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		if use_gravity and not is_on_floor():
			velocity.y = minf(velocity.y + _default_gravity * gravity_scale * delta, max_fall_speed)
		move_and_slide()
		_update_animation(delta)
		return

	# Enquanto estiver digitando símbolos no ritual [R], desacelera movimento horizontal para que as setas digitem o ritual
	if conjuration_overlay != null and is_instance_valid(conjuration_overlay) and conjuration_overlay.is_active:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		if use_gravity and not is_on_floor():
			velocity.y = minf(velocity.y + _default_gravity * gravity_scale * delta, max_fall_speed)
		move_and_slide()
		_update_animation(delta)
		return

	# Execução ativa do DASH (avança rápido e desacelera instantaneamente)
	if is_dashing:
		_dash_timer -= delta
		velocity.x = _dash_direction * dash_speed
		velocity.y = 0.0
		if _dash_timer <= 0.0:
			is_dashing = false
			velocity.x = 0.0 # Desaceleração instantânea
		move_and_slide()
		_update_animation(delta)
		return

	if use_gravity:
		_process_platformer_movement(delta)
	else:
		_process_topdown_movement(delta)

	var previous_position: Vector2 = global_position
	move_and_slide()

	if global_position.distance_squared_to(previous_position) > 0.01:
		EventBus.player_moved.emit(self, velocity)

	_update_animation(delta)


# =============================================================================
# LÓGICA DE MOVIMENTO: PLATAFORMA 2D
# =============================================================================
func _process_platformer_movement(delta: float) -> void:
	var on_floor: bool = is_on_floor()

	_update_drop_through_timer(delta)

	if on_floor:
		_coyote_timer = coyote_time
		_is_jumping = false
		_platform_boost_timer = 0.0
	else:
		_coyote_timer -= delta
		if _platform_boost_timer > 0.0:
			_platform_boost_timer -= delta

	# Jump buffer
	if Input.is_action_just_pressed(ACTION_JUMP):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer -= delta

	# Atravessar plataforma one-way
	if on_floor and Input.is_action_just_pressed(ACTION_DOWN):
		_try_drop_through()

	# Gravidade
	if not on_floor:
		velocity.y = minf(velocity.y + _get_current_gravity() * delta, max_fall_speed)
		_check_platform_boost()

	# Pulo
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		_start_jump()

	# Horizontal (Setas, D-Pad, Analógico)
	var direction_x: float = Input.get_axis(ACTION_LEFT, ACTION_RIGHT)
	if direction_x != 0.0:
		velocity.x = move_toward(velocity.x, direction_x * speed, acceleration * delta)
		if sword == null or not ("attacking" in sword and sword.attacking):
			facing = -1 if direction_x < 0.0 else 1
			_update_sprite_direction(direction_x)
			if shield_node != null and shield_node.is_active:
				_update_shield_position()
				shield_node.activate(facing, is_parrying)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	# -------------------------------------------------------------------------
	# HABILIDADE: DASH [Shift]
	# -------------------------------------------------------------------------
	if Input.is_action_just_pressed(ACTION_DASH) and _dash_cooldown_timer <= 0.0 and not is_dashing:
		_stop_bow_animation()
		if is_defending:
			is_defending = false
			is_parrying = false
			_parry_timer = 0.0
			_shield_cooldown_timer = shield_cooldown
			if shield_node != null:
				shield_node.deactivate()
		is_dashing = true
		_dash_timer = dash_duration
		_dash_cooldown_timer = dash_cooldown
		var d_dir: float = direction_x if direction_x != 0.0 else float(facing)
		_dash_direction = d_dir
		facing = -1 if d_dir < 0.0 else 1
		_update_sprite_direction(d_dir)
		velocity.x = _dash_direction * dash_speed
		velocity.y = 0.0

	# -------------------------------------------------------------------------
	# COMBATE: ESPADA (Fraco [LMB / J], Forte [Q / K])
	# Só pode ser usada se a Espada estiver equipada em um dos braços!
	# -------------------------------------------------------------------------
	if has_equipped_arm(Upgrade.ArmType.SWORD):
		if Input.is_action_just_pressed(ACTION_ATTACK_WEAK):
			if sword != null and sword.has_method("attack_weak"):
				sword.attack_weak(facing, attack_speed)
			_play_action(&"sword", maxf(0.8, attack_speed))

		if Input.is_action_just_pressed(ACTION_ATTACK_HEAVY):
			if sword != null and sword.has_method("attack_heavy"):
				sword.attack_heavy(facing, attack_speed)
			_play_action(&"sword", maxf(0.5, attack_speed * 0.7))

	# -------------------------------------------------------------------------
	# COMBATE: DEFESA E PARRY [E / F / C / MMB]
	# Só pode ser usada se o Escudo estiver equipado em um dos braços!
	# Reutilização permitida apenas após 2 segundos do momento em que o jogador solta.
	# -------------------------------------------------------------------------
	if _shield_cooldown_timer > 0.0:
		_shield_cooldown_timer = maxf(0.0, _shield_cooldown_timer - delta)

	if has_equipped_arm(Upgrade.ArmType.SHIELD):
		if Input.is_action_just_pressed(ACTION_DEFENSE) and _shield_cooldown_timer <= 0.0:
			is_defending = true
			is_parrying = true
			_parry_timer = parry_window
			_update_shield_position()
			if shield_node != null:
				shield_node.activate(facing, true)
			_play_action(&"shield", 1.0)

		if is_defending:
			_update_shield_position()
			if is_parrying:
				_parry_timer -= delta
				if _parry_timer <= 0.0:
					is_parrying = false
					if shield_node != null:
						shield_node.set_parry_visual(false)

		if Input.is_action_just_released(ACTION_DEFENSE) and is_defending:
			is_defending = false
			is_parrying = false
			_parry_timer = 0.0
			_shield_cooldown_timer = shield_cooldown
			if shield_node != null:
				shield_node.deactivate()
			if _current_action_anim == &"shield":
				_current_action_anim = &""
			_update_animation()
	else:
		if is_defending or is_parrying:
			is_defending = false
			is_parrying = false
			_parry_timer = 0.0
			_shield_cooldown_timer = shield_cooldown
			if shield_node != null:
				shield_node.deactivate()
			if _current_action_anim == &"shield":
				_current_action_anim = &""
			_update_animation()

	# -------------------------------------------------------------------------
	# COMBATE: ARCO E FLECHA [RMB]
	# Só pode ser disparado se o Arco estiver equipado em um dos braços!
	# -------------------------------------------------------------------------
	if has_equipped_arm(Upgrade.ArmType.BOW):
		if _arrow_timer > 0.0:
			_arrow_timer -= delta
		if (Input.is_action_just_pressed(ACTION_ARROW) or Input.is_action_pressed(ACTION_ARROW)) and _arrow_timer <= 0.0:
			shoot_arrow()
			_arrow_timer = arrow_cooldown

	# -------------------------------------------------------------------------
	# COMBATE: MAGIAS DE VOZ [1], [2], [3] (Limite máximo: 3 magias de voz)
	# -------------------------------------------------------------------------
	if Input.is_action_just_pressed(ACTION_SPELL_VOICE_1) or Input.is_action_just_pressed(ACTION_SPELL_VOICE):
		cast_voice_spell(0)
	if Input.is_action_just_pressed(ACTION_SPELL_VOICE_2):
		cast_voice_spell(1)
	if Input.is_action_just_pressed(ACTION_SPELL_VOICE_3):
		cast_voice_spell(2)

	# -------------------------------------------------------------------------
	# COMBATE: MAGIA DE CONJURAÇÃO / SÍMBOLOS [R]
	# -------------------------------------------------------------------------
	if Input.is_action_just_pressed(ACTION_SPELL_CONJURE):
		open_conjuration_ritual()


func _get_current_gravity() -> float:
	var gravity_multiplier: float = 1.0
	if velocity.y < 0.0:
		if _is_jumping:
			if Input.is_action_pressed(ACTION_JUMP):
				gravity_multiplier = jump_hold_gravity_scale
			else:
				gravity_multiplier = jump_release_gravity_scale
	else:
		gravity_multiplier = fall_gravity_scale

	if _is_jumping and absf(velocity.y) < apex_velocity_threshold:
		gravity_multiplier *= apex_gravity_scale

	return _default_gravity * gravity_scale * gravity_multiplier


func _start_jump() -> void:
	velocity.y = min_jump_velocity
	_is_jumping = true
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	_platform_boost_timer = 0.0
	EventBus.player_jumped.emit(self)


func _update_drop_through_timer(delta: float) -> void:
	if _drop_through_timer <= 0.0:
		return
	_drop_through_timer -= delta
	if _drop_through_timer <= 0.0:
		set_collision_mask_value(2, true)


func _try_drop_through() -> void:
	set_collision_mask_value(2, false)
	if test_move(global_transform, Vector2(0.0, 2.0)):
		set_collision_mask_value(2, true)
		return

	_drop_through_timer = drop_through_duration
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	velocity.y = maxf(velocity.y, drop_through_velocity)


func _check_platform_boost() -> void:
	if not enable_platform_boost:
		return
	if is_on_floor() or _drop_through_timer > 0.0 or _platform_boost_timer > 0.0:
		return
	if velocity.y > platform_boost_max_fall_speed:
		return

	var tm: TileMap = _get_tilemap()
	if tm == null or tm.tile_set == null:
		return

	var feet_y: float = global_position.y
	var half_w: float = 24.0

	if collision_shape != null and collision_shape.shape is RectangleShape2D:
		var rect: RectangleShape2D = collision_shape.shape as RectangleShape2D
		feet_y = collision_shape.global_position.y + (rect.size.y * 0.5)
		half_w = rect.size.x * 0.4
	elif collision_shape != null:
		feet_y = collision_shape.global_position.y

	var center_x: float = collision_shape.global_position.x if collision_shape != null else global_position.x
	var probe_points: Array[Vector2] = [
		Vector2(center_x, feet_y),
		Vector2(center_x - half_w, feet_y),
		Vector2(center_x + half_w, feet_y)
	]

	var tile_size_y: float = float(tm.tile_set.tile_size.y)
	for pt in probe_points:
		var cell: Vector2i = tm.local_to_map(tm.to_local(pt))
		var source_id: int = tm.get_cell_source_id(one_way_tilemap_layer, cell)
		if source_id == one_way_source_id:
			var cell_center_local: Vector2 = tm.map_to_local(cell)
			var cell_center_world: Vector2 = tm.to_global(cell_center_local)
			var tile_top_y: float = cell_center_world.y - (tile_size_y * 0.5)
			var depth_below_top: float = pt.y - tile_top_y

			if depth_below_top > 0.0 and depth_below_top <= platform_boost_threshold:
				_apply_platform_boost()
				return


func _apply_platform_boost() -> void:
	velocity.y = minf(velocity.y, platform_boost_impulse)
	_is_jumping = true
	_platform_boost_timer = platform_boost_cooldown
	EventBus.player_platform_boosted.emit(self)


func _process_topdown_movement(delta: float) -> void:
	var input_vector: Vector2 = Input.get_vector(ACTION_LEFT, ACTION_RIGHT, ACTION_UP, ACTION_DOWN)
	if input_vector != Vector2.ZERO:
		velocity = velocity.move_toward(input_vector * speed, acceleration * delta)
		if input_vector.x != 0.0:
			_update_sprite_direction(input_vector.x)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)


# =============================================================================
# HABILIDADES E MAGIAS
# =============================================================================

## Disparo do Arco e Flecha [RMB] com reprodução da animação 'arco'
func shoot_arrow() -> void:
	if not has_equipped_arm(Upgrade.ArmType.BOW) or arrow_scene == null:
		return
	_play_bow_animation()


func _play_bow_animation() -> void:
	if anim_sprite != null and anim_sprite.sprite_frames != null and anim_sprite.sprite_frames.has_animation(&"arco"):
		_arrow_spawned_this_shot = false
		_play_action(&"arco", 1.0)
	else:
		_spawn_arrow_projectile()


func _play_animation(anim_name: StringName, restart_if_same: bool = false) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	if not anim_sprite.sprite_frames.has_animation(anim_name):
		return
	if not restart_if_same and anim_sprite.animation == anim_name and anim_sprite.is_playing():
		return

	anim_sprite.animation = anim_name
	var target_scale: Vector2 = ANIMATION_SCALES.get(anim_name, Vector2(0.048, 0.048))
	anim_sprite.scale = target_scale
	anim_sprite.flip_h = facing < 0
	if restart_if_same:
		anim_sprite.set_frame_and_progress(0, 0.0)
	anim_sprite.play(anim_name)


func _play_action(action_name: StringName, speed_scale: float = 1.0) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	if not anim_sprite.sprite_frames.has_animation(action_name):
		return
	_current_action_anim = action_name
	anim_sprite.speed_scale = speed_scale
	_play_animation(action_name, true)


func _on_animation_frame_changed() -> void:
	if anim_sprite == null:
		return
	if anim_sprite.animation == &"arco" and anim_sprite.frame == 3:
		if not _arrow_spawned_this_shot:
			_spawn_arrow_projectile()
			_arrow_spawned_this_shot = true


func _on_animation_finished() -> void:
	if anim_sprite == null:
		return
	var finished_anim: StringName = anim_sprite.animation
	if finished_anim == &"arco":
		if not _arrow_spawned_this_shot:
			_spawn_arrow_projectile()
			_arrow_spawned_this_shot = true

	if finished_anim == _current_action_anim:
		_current_action_anim = &""
		anim_sprite.speed_scale = 1.0

	_update_animation()


func _on_bow_frame_changed() -> void:
	_on_animation_frame_changed()


func _on_bow_animation_finished() -> void:
	_on_animation_finished()


func _stop_bow_animation() -> void:
	if _current_action_anim == &"arco":
		_current_action_anim = &""
	if anim_sprite != null and anim_sprite.animation == &"arco":
		anim_sprite.stop()
		anim_sprite.speed_scale = 1.0
	_update_animation()


func _update_animation(_delta: float = 0.0) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return

	if _is_dead:
		_play_animation(&"idle")
		return

	if is_defending:
		if anim_sprite.animation != &"shield":
			_play_animation(&"shield")
		return

	if _current_action_anim != &"":
		return

	if is_dashing:
		_play_animation(&"run_walk")
		return

	if is_on_floor():
		if absf(velocity.x) > 15.0:
			_play_animation(&"run_walk")
		else:
			_play_animation(&"idle")
	else:
		if absf(velocity.x) > 15.0:
			_play_animation(&"run_walk")
		else:
			_play_animation(&"idle")


func _spawn_arrow_projectile() -> void:
	if arrow_scene == null:
		return
	var arrow_inst := arrow_scene.instantiate() as Node2D
	if arrow_inst == null:
		return
	if "direction" in arrow_inst:
		arrow_inst.direction = Vector2(facing, 0)
	if "owner_body" in arrow_inst:
		arrow_inst.owner_body = self
	if "damage" in arrow_inst:
		var bow_count: int = maxi(1, count_equipped_arm(Upgrade.ArmType.BOW))
		arrow_inst.damage = maxi(1, int(round(float(arrow_inst.damage) * get_physical_damage_multiplier() * float(bow_count))))

	var origin_pos: Vector2 = global_position
	if anim_sprite != null:
		origin_pos = anim_sprite.global_position
	elif sprite != null:
		origin_pos = sprite.global_position
	elif collision_shape != null:
		origin_pos = collision_shape.global_position

	arrow_inst.global_position = origin_pos + Vector2(60 * facing, 0)
	arrow_inst.z_index = 2
	get_parent().add_child(arrow_inst)


## Retorna as Magias de Voz equipadas na Mente (respeitando o limite máximo de 3 e maldições)
func get_equipped_voice_spells() -> Array[Upgrade]:
	var result: Array[Upgrade] = []
	if is_voice_magic_forbidden():
		return result
	var max_slots: int = mini(curses, mind_spells.size())
	for i in range(max_slots):
		var sp: Upgrade = mind_spells[i]
		if sp != null and sp.spell_type == Upgrade.SpellType.VOICE:
			result.append(sp)
			if result.size() >= MAX_VOICE_SPELLS:
				break
	return result


## Retorna qual número de botão (1, 2 ou 3) corresponde à magia de voz no slot `slot_index` da Mente
func get_voice_button_for_slot(slot_index: int) -> int:
	var voice_count: int = 0
	var max_slots: int = mini(curses, mind_spells.size())
	for i in range(max_slots):
		var sp: Upgrade = mind_spells[i]
		if sp != null and sp.spell_type == Upgrade.SpellType.VOICE:
			voice_count += 1
			if i == slot_index:
				return mini(voice_count, MAX_VOICE_SPELLS)
	return 1


## Verifica se uma magia específica (por ID) está atualmente equipada em algum slot ativo da Mente
func is_spell_in_mind(spell_id: String) -> bool:
	var max_slots: int = mini(curses, mind_spells.size())
	for i in range(max_slots):
		var sp: Upgrade = mind_spells[i]
		if sp != null and sp.id == spell_id:
			if sp.spell_type == Upgrade.SpellType.VOICE and is_voice_magic_forbidden():
				return false
			if sp.spell_type == Upgrade.SpellType.CONJURATION and is_symbol_magic_forbidden():
				return false
			return true
	return false


## Retorna o tempo restante de recarga (cooldown) de uma magia específica
func get_spell_cooldown_remaining(spell_id: String) -> float:
	if _spell_cooldowns.has(spell_id):
		return float(_spell_cooldowns[spell_id])
	return 0.0


## Retorna o tempo máximo de recarga de uma magia específica
func get_spell_cooldown_max(spell_id: String, fallback: float = 4.0) -> float:
	if _spell_cooldown_max.has(spell_id):
		return float(_spell_cooldown_max[spell_id])
	return fallback


## Conjuração Imediata da Magia de VOZ pelos botões [1], [2] ou [3] (voice_index = 0, 1 ou 2)
func cast_voice_spell(voice_index: int = 0) -> void:
	if is_voice_magic_forbidden():
		return
	if voice_index < 0 or voice_index >= MAX_VOICE_SPELLS:
		return

	var voice_spells: Array[Upgrade] = get_equipped_voice_spells()
	if voice_index >= voice_spells.size():
		return

	var voice_spell: Upgrade = voice_spells[voice_index]
	if voice_spell == null:
		return

	if get_spell_cooldown_remaining(voice_spell.id) > 0.0:
		return

	var cd: float = voice_spell.cooldown if voice_spell.cooldown > 0.0 else 4.0
	_spell_cooldowns[voice_spell.id] = cd
	_spell_cooldown_max[voice_spell.id] = cd
	_voice_cooldown_timer = cd
	_voice_cooldown_max = cd

	if voice_blast_scene != null:
		var blast := voice_blast_scene.instantiate() as VoiceBlast
		if blast != null:
			blast.owner_body = self
			blast.spell_id = voice_spell.id
			blast.damage_multiplier = get_magic_damage_multiplier()
			var origin_pos: Vector2 = global_position
			if anim_sprite != null:
				origin_pos = anim_sprite.global_position
			elif sprite != null:
				origin_pos = sprite.global_position
			blast.global_position = origin_pos
			get_parent().add_child(blast)

	_play_action(&"spell", 1.2)


## Ritual de Magia de CONJURAÇÃO / SÍMBOLOS [R] (Câmera lenta + Glossário à esquerda)
func open_conjuration_ritual() -> void:
	if is_symbol_magic_forbidden():
		return
	if conjuration_overlay == null or not is_instance_valid(conjuration_overlay):
		_deferred_setup_hud()
		if conjuration_overlay == null:
			return

	if conjuration_overlay.is_active:
		conjuration_overlay.cancel_conjuration()
		return

	conjuration_overlay.start_conjuration(self)


## Executado pelo ConjurationOverlay após acerto completo da combinação de qualquer magia de símbolos desbloqueada
func cast_conjuration_spell(spell: Upgrade) -> void:
	if is_symbol_magic_forbidden():
		return
	var s_id: String = spell.id if spell != null else "spell_conjure_fire"
	var cd: float = spell.cooldown if spell != null and spell.cooldown > 0.0 else 6.0
	_spell_cooldowns[s_id] = cd
	_spell_cooldown_max[s_id] = cd
	_conjuration_cooldown_timer = cd
	_conjuration_cooldown_max = cd

	if conjuration_projectile_scene != null:
		var proj := conjuration_projectile_scene.instantiate() as ConjurationProjectile
		if proj != null:
			proj.owner_body = self
			proj.spell_id = s_id
			proj.damage_multiplier = get_magic_damage_multiplier()
			proj.direction = Vector2(facing, 0)
			var origin_pos: Vector2 = global_position
			if anim_sprite != null:
				origin_pos = anim_sprite.global_position
			elif sprite != null:
				origin_pos = sprite.global_position
			proj.global_position = origin_pos + Vector2(60 * facing, 0)
			get_parent().add_child(proj)

	_play_action(&"spell", 1.0)


# =============================================================================
# STATUS, DANO, PARRY E VIDA
# =============================================================================

## Aplica dano ao protagonista, com lógica de Parry perfeito e Bloqueio com o escudo.
func take_damage(amount: int, _hit_position: Vector2 = Vector2.ZERO) -> bool:
	if amount <= 0 or _is_dead or _invulnerability_timer > 0.0:
		return false

	# 1. PARRY PERFEITO: Nega 100% de dano caso esteja na janela inicial da defesa
	if is_defending and is_parrying:
		if shield_node != null and shield_node.has_method("trigger_parry_feedback"):
			shield_node.trigger_parry_feedback()
		# Inicia breve invulnerabilidade para recompensar o parry
		_invulnerability_timer = 0.3
		return false

	# 2. BLOQUEIO REGULAR: Reduz o dano sofrido conforme `defense_damage_reduction`
	if is_defending:
		var reduced: int = maxi(1, int(float(amount) * (1.0 - defense_damage_reduction)))
		amount = reduced

	_invulnerability_timer = invulnerability_duration
	current_health -= amount
	EventBus.player_damaged.emit(self, amount, current_health)
	return true


func heal(amount: int) -> void:
	if amount <= 0 or _is_dead:
		return
	var previous_health: int = current_health
	current_health += amount
	var healed_amount: int = current_health - previous_health
	if healed_amount > 0:
		EventBus.player_healed.emit(self, healed_amount, current_health)


func set_max_health(new_max_health: int, heal_to_full: bool = false) -> void:
	max_health = maxi(1, new_max_health)
	if heal_to_full:
		current_health = max_health


func set_move_speed(new_speed: float) -> void:
	speed = new_speed


func set_jump_height(new_jump_height: float) -> void:
	jump_height = new_jump_height


func reset_stats() -> void:
	_is_dead = false
	_invulnerability_timer = 0.0
	_shield_cooldown_timer = 0.0
	current_health = max_health


## Retorna o tempo restante de recarga do escudo (em segundos).
func get_shield_cooldown_remaining() -> float:
	return maxf(0.0, _shield_cooldown_timer)


## Retorna se o escudo está atualmente em tempo de recarga após ter sido solto.
func is_shield_on_cooldown() -> bool:
	return _shield_cooldown_timer > 0.0


func is_alive() -> bool:
	return current_health > 0 and not _is_dead


func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	EventBus.entity_died.emit(self)

	# Interrompe movimentação, combate e defesas ativas
	velocity = Vector2.ZERO
	is_dashing = false
	is_defending = false
	is_parrying = false
	if shield_node != null:
		shield_node.deactivate()
	_current_action_anim = &""
	_stop_bow_animation()
	_play_animation(&"idle")

	if OS.has_environment("TEST_HEALTH"):
		return

	_handle_death_sequence()


## Conduz o fluxo narrativo e mecânico de morte do protagonista:
## 1. Incrementa o status de run (mortes para Tharagon)
## 2. Se for a primeira morte e Dialogic estiver ativo, toca a timeline 'firstdeath'
## 3. Apresenta a tela de escolha pós-morte: 3 Maldições e depois 3 Melhorias
## 4. Prepara a timeline 'scndcaytil' para a Catedral e restaura a vida de Pierro
func _handle_death_sequence() -> void:
	# 1. Atualiza o status de run (mortes para Tharagon)
	run += 1
	if GameManager != null:
		GameManager.saved_run = run

	# 2. Se for a primeira morte com Tharagon, toca a introdução de diálogo
	if Dialogic != null and run == 1:
		await get_tree().create_timer(0.2).timeout
		var death_timeline := "tharagon/firstdeath"
		if not DialogicResourceUtil.timeline_resource_exists(death_timeline) and DialogicResourceUtil.timeline_resource_exists("firstdeath"):
			death_timeline = "firstdeath"
		if DialogicResourceUtil.timeline_resource_exists(death_timeline):
			Dialogic.start(death_timeline)
			await Dialogic.timeline_ended

	# 3. Exibe a tela de escolha pós-morte (3 Maldições e depois 3 Melhorias)
	var death_screen: CanvasLayer = null
	if get_tree() != null and get_tree().current_scene != null:
		death_screen = get_tree().current_scene.find_child("DeathSelectionScreen", true, false) as CanvasLayer
	if death_screen == null:
		var scn: PackedScene = load("res://scenes/ui/death_selection_screen.tscn")
		if scn != null:
			death_screen = scn.instantiate() as CanvasLayer
			if get_tree().current_scene != null:
				get_tree().current_scene.add_child(death_screen)
			else:
				add_child(death_screen)

	if death_screen != null and death_screen.has_method("show_screen"):
		death_screen.call("show_screen", self)
		if death_screen.has_signal("completed"):
			await death_screen.completed
	else:
		if SceneSystem != null:
			SceneSystem.change_scene("res://scenes/catedral.tscn", 0.5, 1.0)
		else:
			get_tree().change_scene_to_file("res://scenes/catedral.tscn")

	# 4. Configura a próxima timeline da Catedral para ser 'scndcaytil'
	if GameManager != null:
		GameManager.pending_intro_timeline = "scndcaytil"

	# 5. Restaura os status de Pierro para a nova vida na Catedral
	reset_stats()


# =============================================================================
# UTILIDADES
# =============================================================================
func _get_tilemap() -> TileMap:
	if tilemap != null and is_instance_valid(tilemap):
		return tilemap
	if get_parent() != null:
		var tm: TileMap = get_parent().get_node_or_null("TileMap") as TileMap
		if tm != null:
			tilemap = tm
			return tilemap
		for child in get_parent().get_children():
			if child is TileMap:
				tilemap = child
				return tilemap
	return null


func _find_collision_shape() -> CollisionShape2D:
	for child in get_children():
		if child is CollisionShape2D:
			return child
	return null


func _update_sprite_direction(direction_x: float) -> void:
	if direction_x != 0.0:
		if anim_sprite != null:
			anim_sprite.flip_h = direction_x < 0.0
		if sprite != null and "flip_h" in sprite:
			sprite.set("flip_h", direction_x < 0.0)
		if bow_anim != null and bow_anim != anim_sprite and "flip_h" in bow_anim:
			bow_anim.set("flip_h", direction_x < 0.0)


# =============================================================================
# CONFIGURAÇÃO DE ENTRADAS (INPUTMAP)
# =============================================================================
func _setup_input_actions() -> void:
	# Limpa teclas de combate das ações de movimentação para evitar conflitos
	var combat_keys: Array = [KEY_Q, KEY_E, KEY_R, KEY_J, KEY_K, KEY_V, KEY_1, KEY_2, KEY_C, KEY_B]
	_clean_keys_from_action(ACTION_LEFT, combat_keys)
	_clean_keys_from_action(ACTION_RIGHT, combat_keys)
	_clean_keys_from_action(ACTION_UP, combat_keys)
	_clean_keys_from_action(ACTION_DOWN, combat_keys)
	_clean_keys_from_action(ACTION_JUMP, combat_keys)

	# Movimento exclusivo por Setas, D-Pad e Analógico
	_register_action(ACTION_LEFT, [KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_register_action(ACTION_RIGHT, [KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_register_action(ACTION_UP, [KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_register_action(ACTION_DOWN, [KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_register_action(ACTION_JUMP, [KEY_SPACE, KEY_UP], [JOY_BUTTON_A])

	# Combate & Habilidades:
	# Q: Ataque Fraco
	_register_action(ACTION_ATTACK_WEAK, [KEY_Q], [JOY_BUTTON_X], -1, 0.0, [MOUSE_BUTTON_LEFT])
	# W: Ataque Forte
	_register_action(ACTION_ATTACK_HEAVY, [KEY_W], [JOY_BUTTON_Y])
	# E: Defesa / Parry
	_register_action(ACTION_DEFENSE, [KEY_E], [JOY_BUTTON_LEFT_SHOULDER])
	# A: Arco e Flecha (e Botão Direito do Mouse)
	_register_action(ACTION_ARROW, [KEY_A, KEY_C], [JOY_BUTTON_B], -1, 0.0, [MOUSE_BUTTON_RIGHT])
	# 1, 2 e 3: Magias de Voz (máximo 3 magias de voz)
	_register_action(ACTION_SPELL_VOICE, [KEY_1], [JOY_BUTTON_RIGHT_SHOULDER])
	_register_action(ACTION_SPELL_VOICE_1, [KEY_1], [JOY_BUTTON_RIGHT_SHOULDER])
	_register_action(ACTION_SPELL_VOICE_2, [KEY_2])
	_register_action(ACTION_SPELL_VOICE_3, [KEY_3])
	# R: Magia de Conjuração / Símbolos
	_register_action(ACTION_SPELL_CONJURE, [KEY_R], [JOY_BUTTON_RIGHT_STICK])
	# Shift: Dash
	_register_action(ACTION_DASH, [KEY_SHIFT], [JOY_BUTTON_LEFT_STICK])


func _clean_mouse_from_action(action: StringName, buttons_to_remove: Array) -> void:
	if not InputMap.has_action(action):
		return
	for event in InputMap.action_get_events(action):
		if event is InputEventMouseButton:
			if event.button_index in buttons_to_remove:
				InputMap.action_erase_event(action, event)


func _clean_keys_from_action(action: StringName, keys_to_remove: Array) -> void:
	if not InputMap.has_action(action):
		return
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			if event.physical_keycode in keys_to_remove or event.keycode in keys_to_remove:
				InputMap.action_erase_event(action, event)


func _register_action(
	action: StringName,
	keys: Array,
	buttons: Array = [],
	axis: int = -1,
	axis_sign: float = 0.0,
	mouse_buttons: Array = []
) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)

	# Adiciona os eventos caso ainda não estejam mapeados
	var existing_events: Array[InputEvent] = InputMap.action_get_events(action)

	for key in keys:
		var has_key: bool = false
		for ev in existing_events:
			if ev is InputEventKey and (ev.physical_keycode == key or ev.keycode == key):
				has_key = true
				break
		if not has_key:
			var key_event := InputEventKey.new()
			key_event.physical_keycode = key as Key
			key_event.keycode = key as Key
			InputMap.action_add_event(action, key_event)

	for button in buttons:
		var button_event := InputEventJoypadButton.new()
		button_event.button_index = button as JoyButton
		InputMap.action_add_event(action, button_event)

	for mb in mouse_buttons:
		var has_mb: bool = false
		for ev in existing_events:
			if ev is InputEventMouseButton and ev.button_index == mb:
				has_mb = true
				break
		if not has_mb:
			var mouse_event := InputEventMouseButton.new()
			mouse_event.button_index = mb as MouseButton
			InputMap.action_add_event(action, mouse_event)

	if axis >= 0:
		var motion_event := InputEventJoypadMotion.new()
		motion_event.axis = axis as JoyAxis
		motion_event.axis_value = axis_sign
		InputMap.action_add_event(action, motion_event)
