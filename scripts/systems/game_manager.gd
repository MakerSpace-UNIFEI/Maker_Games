## ============================================================================
## SISTEMA: GameManager (Sistema Gerenciador de Estado do Jogo)
## ============================================================================
## RESPONSABILIDADE:
## Controla o estado macro do jogo (Menu, Jogando, Pausado, Fim de Jogo),
## gerencia dados globais da sessão (como pontuação) e coordena o fluxo
## geral comunicando-se através do EventBus e demais Sistemas.
##
## COMO USAR:
## - Acessível globalmente via Autoload `GameManager`:
##     GameManager.start_game()
##     GameManager.set_paused(true)
##     GameManager.add_score(10)
## ============================================================================
extends Node


# =============================================================================
# DEFINIÇÃO DE ESTADOS DO JOGO
# [ONDE MODIFICAR]: Adicione novos estados globais do jogo neste enum
# (ex: CUTSCENE, DIALOGUE, SHOP) caso o jogo precise.
# =============================================================================
enum GameState {
	MENU,       ## Jogador está no menu principal
	PLAYING,    ## Partida em andamento
	PAUSED,     ## Partida pausada
	GAME_OVER   ## Fim de partida (vitória ou derrota)
}


# =============================================================================
# VARIÁVEIS DE ESTADO E DADOS GLOBAIS
# [ONDE MODIFICAR]: Adicione variáveis globais da partida (vidas, moedas, nível)
# aqui e crie métodos abaixo para modificá-las com segurança.
# =============================================================================

## Estado atual em que o jogo se encontra.
var current_state: GameState = GameState.MENU

## Indica se a árvore de cenas está pausada.
var is_paused: bool = false

## Pontuação atual da sessão de jogo.
var current_score: int = 0

## Timeline de diálogo de introdução pendente para a Catedral (ex: 'scndcaytil' após a morte).
var pending_intro_timeline: String = ""

# Dados persistentes do Jogador entre transições de cenas
## Quantas vezes o jogador já morreu para o Tharagon.
var saved_run: int = 0
var saved_arm_left: Upgrade = null
var saved_arm_right: Upgrade = null
var saved_extra_arm_slots: int = 0
var saved_extra_arms: Array[Upgrade] = []
var saved_mind_spells: Array[Upgrade] = []
var saved_active_perks: Array[Upgrade] = []
## Maldições ativas (determina slots de Mente; padrão 2).
var saved_curses: int = 2
var saved_acquired_curses: Array = []
var saved_acquired_improvements: Array = []
var saved_upgrade_points: int = 0
var has_saved_data: bool = false


func save_player_data(player: Node) -> void:
	if player == null:
		return
	if "run" in player:
		saved_run = player.run
	if "arm_left" in player:
		saved_arm_left = player.arm_left
	if "arm_right" in player:
		saved_arm_right = player.arm_right
	if "extra_arm_slots" in player:
		saved_extra_arm_slots = player.extra_arm_slots
	if "extra_arms" in player:
		saved_extra_arms = player.extra_arms.duplicate()
	if "mind_spells" in player:
		saved_mind_spells = player.mind_spells.duplicate()
	if "active_perks" in player:
		saved_active_perks = player.active_perks.duplicate()
	if "curses" in player:
		saved_curses = player.curses
	if "acquired_curses" in player:
		saved_acquired_curses = player.acquired_curses.duplicate()
	if "acquired_improvements" in player:
		saved_acquired_improvements = player.acquired_improvements.duplicate()
	if "upgrade_points" in player:
		saved_upgrade_points = player.upgrade_points
	has_saved_data = true


func load_player_data(player: Node) -> void:
	if player == null or not has_saved_data:
		return
	if "run" in player:
		player.run = saved_run
	if "arm_left" in player:
		player.arm_left = saved_arm_left
	if "arm_right" in player:
		player.arm_right = saved_arm_right
	if "extra_arm_slots" in player:
		player.extra_arm_slots = saved_extra_arm_slots
	if "extra_arms" in player:
		player.extra_arms = saved_extra_arms.duplicate()
	if "mind_spells" in player:
		player.mind_spells = saved_mind_spells.duplicate()
	if "active_perks" in player:
		player.active_perks = saved_active_perks.duplicate()
	if "curses" in player:
		player.curses = saved_curses
	if "acquired_curses" in player:
		player.acquired_curses = saved_acquired_curses.duplicate()
	if "acquired_improvements" in player:
		player.acquired_improvements = saved_acquired_improvements.duplicate()
	if "upgrade_points" in player:
		player.upgrade_points = saved_upgrade_points
	if player.has_method("recalculate_stats"):
		player.recalculate_stats(true)


## Reseta completamente todos os dados salvos da run para começar do zero
func reset_run_data() -> void:
	saved_run = 0
	saved_arm_left = null
	saved_arm_right = null
	saved_extra_arm_slots = 0
	saved_extra_arms.clear()
	saved_mind_spells.clear()
	saved_active_perks.clear()
	saved_curses = 2
	saved_acquired_curses.clear()
	saved_acquired_improvements.clear()
	saved_upgrade_points = 0
	has_saved_data = false
	pending_intro_timeline = ""
	current_score = 0
	current_state = GameState.PLAYING
	is_paused = false
	if get_tree() != null:
		get_tree().paused = false


# =============================================================================
# CICLO DE VIDA (Godot)
# =============================================================================
func _ready() -> void:
	# Garante que o GameManager continue processando mesmo quando o jogo pausar.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if get_tree() != null:
		get_tree().node_added.connect(_on_node_added)
		call_deferred(&"make_cubo_solido_invisible")


func _on_node_added(node: Node) -> void:
	if node is TileMap:
		make_cubo_solido_invisible.call_deferred(node)
	elif node is CanvasItem and _is_cubo_solido_name(node.name):
		node.visible = false


## Torna o cuboSolido invisível ao iniciar o jogo, preservando todas as colisões físicas.
func make_cubo_solido_invisible(target_node: Node = null) -> void:
	var tree: SceneTree = get_tree()
	if target_node == null:
		if tree != null and tree.current_scene != null:
			target_node = tree.current_scene
		else:
			return

	# 1. Qualquer nó CanvasItem cujo nome contenha 'cubosolido' ou 'cubo_solido'
	if target_node is CanvasItem and _is_cubo_solido_name(target_node.name):
		target_node.visible = false
	for node in target_node.find_children("*", "CanvasItem", true, false):
		if _is_cubo_solido_name(node.name):
			node.visible = false

	# 2. TileMaps que utilizem a textura cuboSolido
	var tilemaps: Array[Node] = []
	if target_node is TileMap:
		tilemaps.append(target_node)
	tilemaps.append_array(target_node.find_children("*", "TileMap", true, false))

	for tm_node in tilemaps:
		var tm: TileMap = tm_node as TileMap
		if tm == null or tm.tile_set == null:
			continue

		# Oculta layers nomeadas como cuboSolido, se houver
		for layer_idx in range(tm.get_layers_count()):
			var layer_name: String = tm.get_layer_name(layer_idx)
			if _is_cubo_solido_name(layer_name):
				tm.set_layer_modulate(layer_idx, Color(1, 1, 1, 0))

		# Oculta fontes de atlas do TileSet vinculadas a cuboSolido
		for i in range(tm.tile_set.get_source_count()):
			var source_id: int = tm.tile_set.get_source_id(i)
			var source: TileSetSource = tm.tile_set.get_source(source_id)
			if source is TileSetAtlasSource:
				var atlas: TileSetAtlasSource = source as TileSetAtlasSource
				if atlas.texture != null and _is_cubo_solido_path(atlas.texture.resource_path):
					var size: Vector2i = atlas.texture_region_size
					if size.x <= 0 or size.y <= 0:
						size = Vector2i(64, 64)
					var img: Image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
					img.fill(Color(0, 0, 0, 0))
					atlas.texture = ImageTexture.create_from_image(img)


func _is_cubo_solido_name(p_name: String) -> bool:
	var lower: String = p_name.to_lower()
	return lower.contains("cubosolido") or lower.contains("cubo_solido") or lower.contains("cubo solido")


func _is_cubo_solido_path(p_path: String) -> bool:
	var lower: String = p_path.to_lower()
	return lower.contains("cubosolido") or lower.contains("cubo_solido")



# =============================================================================
# MÉTODOS DE CONTROLE DE FLUXO DO JOGO
# [ONDE MODIFICAR]: Altere a lógica de início, pausa e fim de jogo aqui.
# =============================================================================

## Inicia uma nova partida, zerando os dados da sessão e notificando os sistemas.
func start_game() -> void:
	current_score = 0
	is_paused = false
	get_tree().paused = false
	current_state = GameState.PLAYING

	# Notifica outros sistemas (UI, Áudio, etc.) via EventBus
	EventBus.score_changed.emit(current_score)
	EventBus.game_started.emit()


## Alterna ou define o estado de pausa do jogo.
func set_paused(value: bool) -> void:
	# Só permite pausar se estiver jogando ou já pausado
	if current_state != GameState.PLAYING and current_state != GameState.PAUSED:
		return

	is_paused = value
	get_tree().paused = is_paused
	current_state = GameState.PAUSED if is_paused else GameState.PLAYING

	# Notifica outros sistemas (ex: abrir/fechar Menu de Pause na UI)
	EventBus.game_paused.emit(is_paused)


## Finaliza a partida atual, informando se houve vitória ou derrota.
func end_game(is_victory: bool = false) -> void:
	current_state = GameState.GAME_OVER
	is_paused = false
	get_tree().paused = false

	# Notifica todos os sistemas sobre o fim de jogo
	EventBus.game_over.emit(is_victory)


# =============================================================================
# MÉTODOS DE MANIPULAÇÃO DE DADOS
# [ONDE MODIFICAR]: Adicione regras de bônus, multiplicadores ou recordes aqui.
# =============================================================================

## Adiciona (ou subtrai) pontos da pontuação atual e avisa a UI via EventBus.
func add_score(points: int) -> void:
	current_score = max(0, current_score + points)
	EventBus.score_changed.emit(current_score)
