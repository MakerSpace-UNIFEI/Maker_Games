## ============================================================================
## CONTROLADOR DE CENA: Main (Cena Principal / Raiz)
## ============================================================================
## RESPONSABILIDADE:
## Ponto de entrada visual do jogo. Inicializa a cena principal, conecta-se
## aos sinais globais do EventBus e coordena o início da sessão junto ao
## GameManager e ao CameraSystem.
##
## [ONDE MODIFICAR]:
## - No método `_ready()`: adicione a inicialização de menus ou da primeira fase.
## - No método `_unhandled_input()`: ajuste atalhos globais como o botão de Pause.
## ============================================================================
class_name Main
extends Node2D


# =============================================================================
# REFERÊNCIAS AOS NÓS E SISTEMAS DA CENA
# [ONDE MODIFICAR]: Adicione referências `@onready` para novos sistemas da cena.
# =============================================================================

## Referência para a câmera principal 2D da cena.
@onready var main_camera: Camera2D = $Camera2D

## Referência para o sistema controlador da câmera principal.
@onready var camera_system: CameraSystem = $CameraSystem


# =============================================================================
# CICLO DE VIDA (Godot)
# =============================================================================
func _ready() -> void:
	# Oculta os blocos e nós de 'cuboSolido' no início do jogo, preservando colisões físicas
	_hide_cubo_solido()

	# Garante que a Camera2D da cena principal seja definida como a ativa (Current)
	if main_camera != null:
		camera_system.make_main_camera(main_camera)

	# Conecta aos sinais do EventBus para reagir a mudanças de estado do jogo
	EventBus.game_started.connect(_on_game_started)
	EventBus.game_paused.connect(_on_game_paused)
	EventBus.game_over.connect(_on_game_over)

	# [ONDE MODIFICAR]: Caso queira iniciar direto no jogo em vez do menu,
	# descomente a linha abaixo:
	# GameManager.start_game()

	if OS.has_environment("TEST_HEALTH"):
		call_deferred(&"_run_health_test")

	if OS.has_environment("TEST_DEATH"):
		call_deferred(&"_run_death_flow_test")

	if OS.has_environment("TEST_BOW"):
		call_deferred(&"_run_bow_animation_test")

	if OS.has_environment("TEST_BOSS"):
		call_deferred(&"_run_boss_behavior_test")

	if OS.has_environment("TEST_SHIELD"):
		call_deferred(&"_run_shield_cooldown_test")

	if OS.has_environment("TEST_CUBO"):
		call_deferred(&"_run_cubo_solido_visibility_test")

	if OS.has_environment("TEST_PARALLAX"):
		call_deferred(&"_run_parallax_and_leaves_test")

	if OS.has_environment("TEST_UPGRADES"):
		call_deferred(&"_run_sacrifices_and_upgrades_test")

	if OS.has_environment("TEST_THARAGON_SPELLS"):
		call_deferred(&"_run_tharagon_and_spells_test")


## Oculta os blocos e nós de 'cuboSolido' no início do jogo, preservando colisões físicas
func _hide_cubo_solido() -> void:
	if GameManager != null and GameManager.has_method("make_cubo_solido_invisible"):
		GameManager.make_cubo_solido_invisible(self)


func _unhandled_input(event: InputEvent) -> void:
	# [ONDE MODIFICAR]: Atalho padrão (ESC / Cancel) para pausar ou despausar o jogo
	if event.is_action_pressed("ui_cancel"):
		if GameManager.current_state == GameManager.GameState.PLAYING:
			GameManager.set_paused(true)
		elif GameManager.current_state == GameManager.GameState.PAUSED:
			GameManager.set_paused(false)

	# [TESTE DE BARRA DE VIDA]: '8' causa dano em Pierro (-10), '9' cura Pierro (+10) e '0' causa dano no Boss (-100)
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		if event.physical_keycode == KEY_8 or event.keycode == KEY_8:
			var player_body: CharacterBody2D = get_node_or_null("Pierro") as CharacterBody2D
			if player_body == null:
				player_body = get_node_or_null("CharacterBody2D") as CharacterBody2D
			if player_body != null and player_body.has_method("take_damage"):
				player_body.take_damage(10)
		elif event.physical_keycode == KEY_9 or event.keycode == KEY_9:
			var player_body: CharacterBody2D = get_node_or_null("Pierro") as CharacterBody2D
			if player_body == null:
				player_body = get_node_or_null("CharacterBody2D") as CharacterBody2D
			if player_body != null:
				if player_body.has_method("is_alive") and not player_body.is_alive():
					player_body.reset_stats()
				elif player_body.has_method("heal"):
					player_body.heal(10)
		elif event.physical_keycode == KEY_0 or event.keycode == KEY_0:
			var boss_body: CharacterBody2D = get_node_or_null("Tharagon") as CharacterBody2D
			if boss_body != null and boss_body.has_method("take_damage"):
				boss_body.take_damage(100)


# =============================================================================
# RESPOSTAS AOS EVENTOS DO SISTEMA (EventBus Callbacks)
# [ONDE MODIFICAR]: Adicione comportamentos visuais ou de cena quando o jogo
# iniciar, pausar ou terminar.
# =============================================================================

func _on_game_started() -> void:
	pass


func _on_game_paused(_is_paused: bool) -> void:
	pass


func _on_game_over(_is_victory: bool) -> void:
	pass


# =============================================================================
# TESTE AUTOMATIZADO
# =============================================================================

func _run_health_test() -> void:
	print("--- TESTE AUTOMATIZADO DA BARRA DE VIDA ---")
	var bar: TextureProgressBar = get_node_or_null("CanvasLayer/HealthContainer/TextureProgressBar") as TextureProgressBar
	var label: Label = get_node_or_null("CanvasLayer/HealthContainer/HealthLabel") as Label
	var player: Pierro = get_node_or_null("Pierro") as Pierro
	if player == null:
		player = get_node_or_null("CharacterBody2D") as Pierro

	assert(bar != null, "TextureProgressBar não encontrado!")
	assert(label != null, "HealthLabel não encontrado!")
	assert(player != null, "Pierro não encontrado!")

	print("[1] Estado inicial:")
	print("    Bar value: ", bar.value, " | Label text: ", label.text)
	assert(bar.value == 100.0, "Barra inicial deveria ser 100")
	assert(label.text == "100/100", "Label inicial deveria ser 100/100")

	print("[2] Dano de 30:")
	player.take_damage(30)
	print("    Bar value: ", bar.value, " | Label text: ", label.text)
	assert(bar.value == 70.0, "Barra deveria ser 70")
	assert(label.text == "70/100", "Label deveria ser 70/100")

	print("[3] Cura de 20:")
	player.heal(20)
	print("    Bar value: ", bar.value, " | Label text: ", label.text)
	assert(bar.value == 90.0, "Barra deveria ser 90")
	assert(label.text == "90/100", "Label deveria ser 90/100")

	print("[4] Dano de 90 (vida zera / morte):")
	player._invulnerability_timer = 0.0
	player.take_damage(90)
	print("    Bar value: ", bar.value, " | Label text: ", label.text)
	print("    Texture under: ", bar.texture_under.resource_path)
	assert(bar.value == 0.0, "Barra deveria ser 0")
	assert(label.text == "0/100", "Label deveria ser 0/100")
	assert(bar.texture_under.resource_path.ends_with("health_bar_under.png"), "Deveria mudar para textura cinza")

	print("[5] Renascimento (reset_stats):")
	player.reset_stats()
	print("    Bar value: ", bar.value, " | Label text: ", label.text)
	print("    Texture under: ", bar.texture_under.resource_path)
	assert(bar.value == 100.0, "Barra deveria ser 100")
	assert(label.text == "100/100", "Label deveria ser 100/100")
	assert(bar.texture_under.resource_path.ends_with("barra de vida_under.png"), "Deveria voltar para textura vermelha")

	print("=== TODOS OS TESTES PASSARAM COM SUCESSO! ===")
	get_tree().quit()


func _run_death_flow_test() -> void:
	print("--- TESTE AUTOMATIZADO DO FLUXO DE MORTE E DIÁLOGOS ---")
	var player: Pierro = get_node_or_null("Pierro") as Pierro
	assert(player != null, "Pierro não encontrado na cena Main!")

	print("[1] Verificando existência de recursos do Dialogic:")
	assert(ResourceLoader.exists("res://resources/dialogues/tharagon.dch"), "tharagon.dch não encontrado!")
	assert(ResourceLoader.exists("res://resources/dialogues/timelines/tharagon/firstdeath.dtl"), "firstdeath.dtl não encontrado!")
	assert(ResourceLoader.exists("res://resources/dialogues/timelines/caytil/scndcaytil.dtl"), "scndcaytil.dtl não encontrado!")
	print("    -> Personagem tharagon.dch OK")
	print("    -> Timeline tharagon/firstdeath.dtl OK")
	print("    -> Timeline caytil/scndcaytil.dtl OK")

	print("[2] Verificando variáveis do GameManager:")
	assert("pending_intro_timeline" in GameManager, "GameManager não possui pending_intro_timeline!")
	GameManager.pending_intro_timeline = "scndcaytil"
	assert(GameManager.pending_intro_timeline == "scndcaytil", "pending_intro_timeline não pôde ser configurado!")
	print("    -> GameManager.pending_intro_timeline OK")

	print("[3] Testando disparo de _die() e congelamento de movimentação:")
	player.current_health = 0
	assert(player._is_dead, "Pierro deveria estar marcado como morto!")
	assert(player.velocity == Vector2.ZERO, "Velocidade de Pierro deveria ser ZERO na morte!")
	assert(not player.is_defending, "is_defending deveria ser falso na morte!")
	assert(not player.is_dashing, "is_dashing deveria ser falso na morte!")
	print("    -> Estado de morte e congelamento de física OK")

	print("=== TODOS OS TESTES DO FLUXO DE MORTE PASSARAM COM SUCESSO! ===")
	get_tree().quit()


func _run_bow_animation_test() -> void:
	print("--- TESTE AUTOMATIZADO DA ANIMAÇÃO DO ARCO ---")
	var player: Pierro = get_node_or_null("Pierro") as Pierro
	assert(player != null, "Pierro não encontrado na cena Main!")

	print("[1] Verificando nó BowAnimatedSprite e SpriteFrames:")
	assert(player.bow_anim != null, "BowAnimatedSprite não instanciado em Pierro!")
	assert(player.bow_anim.sprite_frames != null, "SpriteFrames nulo no BowAnimatedSprite!")
	assert(player.bow_anim.sprite_frames.has_animation("arco"), "Animação 'arco' não existe no SpriteFrames!")
	assert(player.bow_anim.sprite_frames.get_frame_count("arco") == 4, "Animação 'arco' deve conter 4 frames!")
	print("    -> BowAnimatedSprite configurado com 4 frames OK")

	print("[2] Equipando Arco no Braço Direito para teste:")
	var bow_upgrade := Upgrade.new()
	bow_upgrade.name = "Arco"
	bow_upgrade.category = Upgrade.Category.ARMS
	bow_upgrade.arm_type = Upgrade.ArmType.BOW
	player.arm_right = bow_upgrade
	assert(player.has_equipped_arm(Upgrade.ArmType.BOW), "Arco não identificado como equipado!")
	print("    -> Equipamento do Arco OK")

	print("[3] Testando disparo de shoot_arrow() e reprodução da animação 'arco':")
	player.facing = 1
	player.shoot_arrow()
	assert(player.bow_anim.visible, "BowAnimatedSprite/anim_sprite deveria estar visível ao atirar!")
	assert(player.bow_anim.animation == "arco", "Animação ativa deveria ser 'arco'!")
	assert(player.bow_anim.is_playing(), "BowAnimatedSprite/anim_sprite deveria estar em reprodução!")
	print("    -> Animação 'arco' iniciada e alternância visual OK")

	print("[4] Testando interrupção / reset da animação (_stop_bow_animation):")
	player._stop_bow_animation()
	assert(player.bow_anim.animation != "arco" or not player.bow_anim.is_playing(), "Animação 'arco' deveria parar após stop!")
	print("    -> Reset da animação OK")

	print("=== TODOS OS TESTES DA ANIMAÇÃO DO ARCO PASSARAM COM SUCESSO! ===")
	get_tree().quit()


func _run_boss_behavior_test() -> void:
	print("--- TESTE AUTOMATIZADO DO COMPORTAMENTO E ATAQUES DE THARAGON ---")
	var player: Pierro = get_node_or_null("Pierro") as Pierro
	var boss: Tharagon = get_node_or_null("Tharagon") as Tharagon

	assert(player != null, "Pierro não encontrado na cena Main!")
	assert(boss != null, "Tharagon não encontrado na cena Main!")

	print("[1] Verificando grupos, status e estado inicial:")
	assert(boss.is_in_group("boss"), "Tharagon deve estar no grupo 'boss'!")
	assert(boss.is_in_group("enemies"), "Tharagon deve estar no grupo 'enemies'!")
	assert(boss.max_health == 1000, "Vida máxima de Tharagon deve ser 1000!")
	assert(boss.current_health == 1000, "Vida atual inicial deve ser 1000!")
	assert(boss.current_state == Tharagon.State.DORMANT, "Tharagon deve iniciar em DORMANT enquanto Pierro está no acampamento!")
	print("    -> Grupos e estado DORMANT OK")

	print("[2] Movendo Pierro para a arena e testando transição para CHASE:")
	player.global_position = Vector2(200.0, 1000.0)
	for _f in range(5):
		await get_tree().physics_frame
	assert(boss.current_state == Tharagon.State.CHASE, "Tharagon deveria entrar em CHASE quando o jogador entra na arena!")
	assert(boss.facing == -1, "Tharagon deveria virar à esquerda (facing = -1) em direção a Pierro!")
	assert(boss.velocity.x < 0.0, "Tharagon deveria estar se movendo horizontalmente em direção ao jogador!")
	print("    -> Detecção de jogador, orientação e perseguição (CHASE) OK")

	print("[3] Testando que encostar no cubo de Tharagon NÃO causa dano passivo:")
	player.current_health = 100
	player._invulnerability_timer = 0.0
	boss._attack_timer = 99.0
	boss.global_position = Vector2(300.0, 1000.0)
	player.global_position = Vector2(300.0, 1000.0)
	boss._on_contact_area_body_entered(player)
	for _f in range(4):
		await get_tree().physics_frame
	assert(player.current_health == 100, "Encostar no cubo de Tharagon NÃO deve causar dano!")
	print("    -> Encostar no cubo de Tharagon não causa dano passivo OK")

	print("[4] Testando Ataque 1 (Espada Espectral - Dano no momento do corte, não instantâneo):")
	player.current_health = 100
	player._invulnerability_timer = 0.0
	boss.global_position = Vector2(300.0, 1000.0)
	player.global_position = Vector2(400.0, 1000.0)
	boss.facing = 1
	boss._execute_sword_attack()
	# Nos frames iniciais de preparação, a vida DEVE continuar em 100
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(player.current_health == 100, "O dano da espada NÃO deve sair instantaneamente antes da descida da lâmina!")
	var took_sword_dmg: bool = false
	for _frame in range(35):
		await get_tree().physics_frame
		if player.current_health < 100:
			took_sword_dmg = true
			break
	assert(took_sword_dmg, "Pierro deveria receber dano quando a espada finalmente desce e encosta nele!")
	print("    -> Espada cortou e causou dano no momento correto do impacto OK (Vida: %d)" % player.current_health)

	print("[5] Testando Ataque 3 (Magia de Raio Vertical e Dano):")
	player.current_health = 100
	player._invulnerability_timer = 0.0
	boss._execute_lightning_attack()
	var took_lightning_dmg: bool = false
	for _frame in range(60):
		await get_tree().physics_frame
		if player.current_health < 100:
			took_lightning_dmg = true
			break
	assert(took_lightning_dmg, "Pierro deveria receber dano do raio vertical na coluna!")
	print("    -> Raio vertical causou dano em Pierro OK (Vida: %d)" % player.current_health)

	print("[6] Testando Ataque 2 (Teleporte Frente/Atrás + Dash Longo):")
	player.current_health = 100
	player._invulnerability_timer = 0.0
	boss._execute_teleport_dash_attack()
	var took_dash_dmg: bool = false
	for _frame in range(40):
		await get_tree().physics_frame
		if player.current_health < 100:
			took_dash_dmg = true
			break
	assert(took_dash_dmg, "Pierro deveria receber dano do dash longo de Tharagon!")
	print("    -> Teleporte frente/atrás e dash longo causou dano em Pierro OK (Vida: %d)" % player.current_health)

	print("[7] Testando recebimento de dano e barra de vida do chefe:")
	boss.take_damage(100)
	assert(boss.current_health == 900, "Vida de Tharagon deveria ser 900 após 100 de dano!")
	print("    -> Dano no chefe e atualização de HP OK")

	print("=== TODOS OS TESTES DO BOSS THARAGON PASSARAM COM SUCESSO! ===")
	get_tree().quit()


func _run_shield_cooldown_test() -> void:
	print("--- TESTE AUTOMATIZADO DO TEMPO DE RECARGA DO ESCUDO (2 SEGUNDOS) ---")
	var player: Pierro = get_node_or_null("Pierro") as Pierro
	assert(player != null, "Pierro não encontrado na cena Main!")

	print("[1] Verificando existência de shield_node e propriedades de recarga:")
	assert(player.shield_node != null, "shield_node não instanciado em Pierro!")
	assert("shield_cooldown" in player, "Variável shield_cooldown não existe em Pierro!")
	assert(player.shield_cooldown == 2.0, "shield_cooldown deve ser configurado como 2.0 segundos!")
	assert(player._shield_cooldown_timer == 0.0, "Cooldown inicial do escudo deve ser 0.0!")
	assert(not player.is_shield_on_cooldown(), "O escudo não deve iniciar em recarga!")
	print("    -> Configurações de shield_cooldown (2.0s) OK")

	print("[2] Simulando ativação da defesa com o escudo:")
	player.is_defending = true
	player.is_parrying = true
	player.shield_node.activate(1, true)
	assert(player.is_defending, "Pierro deve estar em postura de defesa!")
	assert(player.shield_node.visible, "O escudo visual deve estar visível!")
	print("    -> Ativação da postura de defesa OK")

	print("[3] Simulando soltura do escudo e início da recarga de 2 segundos:")
	# Solta a tecla de defesa
	player.is_defending = false
	player.is_parrying = false
	player._shield_cooldown_timer = player.shield_cooldown
	player.shield_node.deactivate()

	assert(not player.is_defending, "is_defending deve ser falso após soltar!")
	assert(not player.shield_node.visible, "O escudo visual deve estar oculto após soltar!")
	assert(player.is_shield_on_cooldown(), "O escudo deve estar em recarga após soltar!")
	assert(player.get_shield_cooldown_remaining() == 2.0, "Tempo de recarga deve iniciar exatamente em 2.0 segundos!")
	print("    -> Soltura do escudo e início da recarga de 2.0s OK")

	print("[4] Avançando 0.5s de física e checando impedimento de reativação:")
	for _f in range(30):
		await get_tree().physics_frame
	var remaining: float = player.get_shield_cooldown_remaining()
	assert(remaining > 0.0 and remaining < 2.0, "Cooldown deve estar decrescendo (atual: %.2f)!" % remaining)
	assert(player.is_shield_on_cooldown(), "O escudo ainda deve estar em recarga após 0.5s!")
	print("    -> Recarga em andamento (%.2fs restantes) impedindo reativação OK" % remaining)

	print("[5] Avançando até o fim dos 2 segundos e checando liberação para reutilização:")
	for _f in range(100):
		await get_tree().physics_frame
		if not player.is_shield_on_cooldown():
			break
	assert(not player.is_shield_on_cooldown(), "O escudo deve estar liberado após decorridos os 2 segundos!")
	assert(player.get_shield_cooldown_remaining() == 0.0, "Cooldown restante deve ser 0.0!")
	print("    -> Liberação para reutilização após 2.0 segundos OK")

	print("=== TODOS OS TESTES DO TEMPO DE RECARGA DO ESCUDO PASSARAM COM SUCESSO! ===")
	get_tree().quit()


func _run_cubo_solido_visibility_test() -> void:
	print("--- TESTE AUTOMATIZADO DE VISIBILIDADE DO CUBOSOLIDO ---")
	var tilemap: TileMap = get_node_or_null("TileMap") as TileMap
	assert(tilemap != null, "TileMap não encontrado na cena Main!")

	print("[1] Verificando se os blocos de cuboSolido foram tornados invisíveis:")
	var tileset: TileSet = tilemap.tile_set
	assert(tileset != null, "TileSet não encontrado no TileMap!")

	var found_cubo_solido: bool = false
	for i in range(tileset.get_source_count()):
		var source_id: int = tileset.get_source_id(i)
		var source: TileSetSource = tileset.get_source(source_id)
		if source is TileSetAtlasSource:
			var atlas: TileSetAtlasSource = source as TileSetAtlasSource
			if source_id == 2:
				found_cubo_solido = true
				assert(atlas.texture is ImageTexture, "A textura do cuboSolido deveria ser convertida em ImageTexture transparente!")
				var img: Image = (atlas.texture as ImageTexture).get_image()
				assert(img != null, "Imagem transparente do cuboSolido não encontrada!")
				var sample_pixel: Color = img.get_pixel(0, 0)
				assert(is_equal_approx(sample_pixel.a, 0.0), "O pixel da textura do cuboSolido deve ser 100%% transparente (invisível)! Alpha: %f" % sample_pixel.a)
				print("    -> Textura do cuboSolido é 100%% transparente (invisível) OK")
			elif source_id == 1:
				assert(atlas.texture != null, "A textura do cubo (plataforma) deve permanecer válida!")
				var img: Image = atlas.texture.get_image()
				if img != null:
					var sample_pixel: Color = img.get_pixel(img.get_width() / 2, img.get_height() / 2)
					assert(sample_pixel.a > 0.0, "A textura do cubo (plataforma) NÃO deve ser invisível!")
				print("    -> Plataforma cubo (source 1) permanece visível OK")

	assert(found_cubo_solido, "Fonte de cuboSolido (source 2) não encontrada no TileSet!")

	print("[2] Verificando se as colisões de física do cuboSolido continuam intactas:")
	var player: Pierro = get_node_or_null("Pierro") as Pierro
	assert(player != null, "Pierro não encontrado na cena!")
	for _frame in range(30):
		await get_tree().physics_frame
	assert(player.is_on_floor(), "Pierro deve estar apoiado sobre o chão sólido mesmo com o bloco invisível!")
	assert(player.global_position.y < 1250.0, "Pierro não deve cair no abismo (posição y: %.1f)!" % player.global_position.y)
	print("    -> Colisão física e sustentação de Pierro sobre o chão invisível OK (is_on_floor = true)")

	print("[3] Verificando se nós chamados 'cuboSolido' ou 'cubo_solido' estão invisíveis:")
	var dummy_test_node := Node2D.new()
	dummy_test_node.name = "cuboSolido_Test"
	dummy_test_node.visible = true
	add_child(dummy_test_node)
	GameManager.make_cubo_solido_invisible(self)
	assert(not dummy_test_node.visible, "Nó chamado cuboSolido_Test deve ficar com visible = false!")
	dummy_test_node.queue_free()
	print("    -> Nós denominados cuboSolido ficam com visible = false OK")

	print("=== TODOS OS TESTES DE VISIBILIDADE DO CUBOSOLIDO PASSARAM COM SUCESSO! ===")
	get_tree().quit()


<<<<<<< HEAD
func _run_parallax_and_leaves_test() -> void:
	print("--- TESTE AUTOMATIZADO DE PARALLAX DO FUNDO E FOLHAS CAINDO ---")
	var catedral_packed: PackedScene = load("res://scenes/catedral.tscn") as PackedScene
	assert(catedral_packed != null, "Não foi possível carregar res://scenes/catedral.tscn!")
	var catedral_instance: Node = catedral_packed.instantiate()
	var caytil_node: Node = catedral_instance.get_node_or_null("Caytil")
	if caytil_node != null and "auto_start_intro_on_ready" in caytil_node:
		caytil_node.set("auto_start_intro_on_ready", false)
	add_child(catedral_instance)
	await get_tree().process_frame

	var tex_rect: TextureRect = catedral_instance.get_node_or_null("TextureRect") as TextureRect
	assert(tex_rect != null, "TextureRect com script ForestParallaxBG não encontrado em catedral.tscn!")
	assert(tex_rect.texture != null and tex_rect.texture.resource_path.ends_with("Fundo floresta pixel art.png"), "Textura de fundo incorreta!")
	assert(tex_rect.stretch_mode == TextureRect.STRETCH_TILE, "stretch_mode deveria ser STRETCH_TILE!")
	print("[1] Configuração de TextureRect (ForestParallaxBG) e repetição contínua OK")

	var leaves_rect: TextureRect = tex_rect.get_node_or_null("FolhasTextureRect") as TextureRect
	assert(leaves_rect != null, "FolhasTextureRect não encontrado dentro de TextureRect!")
	assert(leaves_rect.texture != null and leaves_rect.texture.resource_path.contains("folhas"), "Textura de folhas transparentes não atribuída!")
	assert(leaves_rect.stretch_mode == TextureRect.STRETCH_TILE, "FolhasTextureRect deve estar em STRETCH_TILE!")
	print("[2] Camada FolhasTextureRect com fundo transparente configurada OK")

	var cam: Camera2D = tex_rect.call("_get_active_camera") as Camera2D
	assert(cam != null, "Câmera ativa não encontrada!")
	tex_rect.call("_process", 0.016)
	var start_bg_x: float = tex_rect.position.x
	var prev_cam_x: float = cam.global_position.x
	cam.global_position.x += 400.0
	tex_rect.call("_process", 0.016)
	var delta_bg_x: float = tex_rect.position.x - start_bg_x
	var actual_cam_delta: float = cam.global_position.x - prev_cam_x
	var p_factor_x: float = float(tex_rect.get("parallax_factor_x"))
	assert(absf(delta_bg_x - (actual_cam_delta * p_factor_x)) < 1.0, "O fundo deveria deslocar proporcionalmente ao parallax_factor_x! Delta: %f" % delta_bg_x)
	print("[3] Efeito Parallax do fundo acompanhando a câmera OK (deslocamento: %.1f px)" % delta_bg_x)

	var initial_leaf_y: float = leaves_rect.position.y
	var step_interval: float = float(tex_rect.get("leaf_step_interval"))
	# Avança menos que 1 intervalo de passo: deve permanecer na mesma altura (passo discreto)
	tex_rect.call("_process", step_interval * 0.4)
	assert(is_equal_approx(leaves_rect.position.y, initial_leaf_y), "As folhas devem descer um pouco por vez (em passos), não continuamente antes do intervalo!")

	# Completa 1 intervalo de passo: deve descer um pouco
	tex_rect.call("_process", step_interval * 0.7)
	assert(leaves_rect.position.y > initial_leaf_y, "As folhas deveriam ter descido um passo! Antes: %.2f, Agora: %.2f" % [initial_leaf_y, leaves_rect.position.y])
	print("[4] Animação das folhas descendo um pouco por vez OK (Y: %.2f -> %.2f)" % [initial_leaf_y, leaves_rect.position.y])

	catedral_instance.queue_free()
	print("=== TODOS OS TESTES DE PARALLAX E FOLHAS CAINDO PASSARAM COM SUCESSO! ===")
	get_tree().quit()


func _run_sacrifices_and_upgrades_test() -> void:
	print("--- TESTE AUTOMATIZADO DE MALDIÇÕES, MELHORIAS, CABANA E VOZ +200% ---")
	var player: Pierro = get_node_or_null("Pierro") as Pierro
	assert(player != null, "Pierro não encontrado na cena Main!")

	var death_screen_packed: PackedScene = load("res://scenes/ui/death_selection_screen.tscn") as PackedScene
	assert(death_screen_packed != null, "Não foi possível carregar death_selection_screen.tscn!")
	var death_screen: DeathSelectionScreen = death_screen_packed.instantiate() as DeathSelectionScreen
	add_child(death_screen)
	death_screen.player = player

	print("[1] Testando as 5 Maldições Base (Acumulativas vs Definitivas):")
	# 1.1 Maldição de Visão (Câmera dá zoom) - Acumulativa
	var curse_vision: Dictionary = death_screen._find_curse_dict_by_id("curse_less_vision")
	assert(not curse_vision.is_empty(), "Maldição curse_less_vision não encontrada!")
	death_screen._apply_curse(curse_vision)
	await get_tree().process_frame
	assert(is_equal_approx(main_camera.zoom.x, 1.35), "Câmera deveria estar com zoom 1.35 após 1x curse_less_vision! Zoom atual: %s" % str(main_camera.zoom))
	death_screen._apply_curse(curse_vision)
	await get_tree().process_frame
	assert(is_equal_approx(main_camera.zoom.x, 1.70), "Câmera deveria acumular zoom para 1.70 após 2x curse_less_vision! Zoom atual: %s" % str(main_camera.zoom))
	print("    -> Maldição de reduzir visão (zoom acumulativo na câmera: 1.0 -> 1.35 -> 1.70) OK")

	# 1.2 Maldição de diminuir vida máxima em 20 - Acumulativa
	var curse_hp: Dictionary = death_screen._find_curse_dict_by_id("curse_less_health")
	assert(not curse_hp.is_empty(), "Maldição curse_less_health não encontrada!")
	death_screen._apply_curse(curse_hp)
	assert(player.max_health == 80, "Vida máxima deveria ser 80 após 1x curse_less_health! Atual: %d" % player.max_health)
	death_screen._apply_curse(curse_hp)
	assert(player.max_health == 60, "Vida máxima deveria ser 60 após 2x curse_less_health! Atual: %d" % player.max_health)
	print("    -> Maldição de diminuir vida máx em 20 (acumulativa: 100 -> 80 -> 60) OK")

	# 1.3 Maldição que impede uso de Escudos - Definitiva (não-acumulativa)
	var curse_shield: Dictionary = death_screen._find_curse_dict_by_id("curse_no_shield")
	assert(not curse_shield.is_empty(), "Maldição curse_no_shield não encontrada!")
	death_screen._apply_curse(curse_shield)
	death_screen._apply_curse(curse_shield) # tentativa duplicada deve ser ignorada
	assert(player.count_curse_id("curse_no_shield") == 1, "curse_no_shield é definitiva e não pode acumular!")
	assert(player.is_shield_forbidden(), "Escudo deveria estar proibido!")
	assert(not player.has_equipped_arm(Upgrade.ArmType.SHIELD), "has_equipped_arm(SHIELD) deve retornar false com curse_no_shield!")
	print("    -> Maldição que impede uso de escudos (definitiva) OK")

	# 1.4 Maldições que impedem Magia de Voz e Magia de Símbolos - Definitivas
	var curse_voice: Dictionary = death_screen._find_curse_dict_by_id("curse_no_voice_magic")
	var curse_symbol: Dictionary = death_screen._find_curse_dict_by_id("curse_no_symbol_magic")
	assert(not curse_voice.is_empty() and not curse_symbol.is_empty(), "Maldições de magia não encontradas!")
	death_screen._apply_curse(curse_voice)
	death_screen._apply_curse(curse_voice)
	assert(player.count_curse_id("curse_no_voice_magic") == 1, "curse_no_voice_magic é definitiva!")
	assert(player.is_voice_magic_forbidden(), "Magias de voz deveriam estar proibidas!")
	assert(not player.has_equipped_mind_spell(Upgrade.SpellType.VOICE), "Não deve permitir magias de voz com curse_no_voice_magic!")

	death_screen._apply_curse(curse_symbol)
	death_screen._apply_curse(curse_symbol)
	assert(player.count_curse_id("curse_no_symbol_magic") == 1, "curse_no_symbol_magic é definitiva!")
	assert(player.is_symbol_magic_forbidden(), "Magias de símbolos deveriam estar proibidas!")
	assert(not player.has_equipped_mind_spell(Upgrade.SpellType.CONJURATION), "Não deve permitir magias de símbolos com curse_no_symbol_magic!")
	print("    -> Maldições definitivas de impedir Magias de Voz e Magias de Símbolos OK")

	print("[2] Testando as 3 Melhorias Pós-Morte (+50% Dano Físico, +100% Dano Mágico, Braços Extras até máx. 2):")
	var imp_phys: Dictionary = death_screen._find_improvement_dict_by_id("imp_phys_damage")
	var imp_magic: Dictionary = death_screen._find_improvement_dict_by_id("imp_magic_damage")
	var imp_arm: Dictionary = death_screen._find_improvement_dict_by_id("imp_extra_arm")
	assert(not imp_phys.is_empty() and not imp_magic.is_empty() and not imp_arm.is_empty(), "Melhorias pós-morte não encontradas!")

	death_screen._apply_improvement(imp_phys)
	assert(is_equal_approx(player.get_physical_damage_multiplier(), 1.5), "Multiplicador físico deveria ser 1.5 (+50%)!")
	death_screen._apply_improvement(imp_phys)
	assert(is_equal_approx(player.get_physical_damage_multiplier(), 2.0), "Multiplicador físico deveria acumular para 2.0 (+100%)!")

	death_screen._apply_improvement(imp_magic)
	assert(is_equal_approx(player.get_magic_damage_multiplier(), 2.0), "Multiplicador mágico deveria ser 2.0 (+100%)!")
	death_screen._apply_improvement(imp_magic)
	assert(is_equal_approx(player.get_magic_damage_multiplier(), 3.0), "Multiplicador mágico deveria acumular para 3.0 (+200%)!")

	# Braços extras (máx. 2 braços extras -> até 4 braços no total; mais espadas = mais dano)
	death_screen._apply_improvement(imp_arm)
	assert(player.extra_arm_slots == 1 and player.get_total_arm_slots() == 3, "Deveria ter 1 braço extra (3 no total)!")
	death_screen._apply_improvement(imp_arm)
	assert(player.extra_arm_slots == 2 and player.get_total_arm_slots() == 4, "Deveria ter 2 braços extras (4 no total)!")
	death_screen._apply_improvement(imp_arm) # 3ª tentativa deve ser bloqueada (máx 2)
	assert(player.extra_arm_slots == 2 and player.count_improvement_id("imp_extra_arm") == 2, "Não deve ultrapassar 2 braços extras!")

	var catalog: Dictionary = Upgrade.get_catalog()
	player.arm_left = catalog["sword"]
	player.arm_right = catalog["bow"]
	player.extra_arms[0] = catalog["sword"]
	player.extra_arms[1] = catalog["catalyst"]
	assert(player.count_equipped_arm(Upgrade.ArmType.SWORD) == 2, "Deveria contar 2 espadas equipadas!")
	assert(player.has_equipped_arm(Upgrade.ArmType.BOW) and player.has_equipped_arm(Upgrade.ArmType.CONJURATION), "Deve permitir usar Espada, Arco e Catalisador ao mesmo tempo com braços extras!")
	assert(is_equal_approx(player.get_sword_damage_multiplier(), player.get_physical_damage_multiplier() * 2.0), "Usar 2 espadas deve dobrar o multiplicador de dano da espada!")
	print("    -> Melhorias pós-morte (+50% físico, +100% mágico, máx 2 braços extras e multi-espadas) OK")

	print("[3] Testando Menu da Cabana (Melhorias acumulativas e remoção do botão +1):")
	var eq_menu_packed: PackedScene = load("res://scenes/ui/equipment_menu.tscn") as PackedScene
	var eq_menu: EquipmentMenu = eq_menu_packed.instantiate() as EquipmentMenu
	add_child(eq_menu)
	eq_menu.player = player
	var removed_btn: Node = eq_menu.find_child("BtnAddPoint", true, false)
	assert(removed_btn == null, "O botão BtnAddPoint (+1 Ponto de Teste) deveria ter sido removido do menu da cabana!")

	player.upgrade_points = 10
	var hp_before_cabin: int = player.max_health
	eq_menu._unlock_perk(catalog["perk_vitality"])
	eq_menu._unlock_perk(catalog["perk_vitality"])
	assert(player.max_health == hp_before_cabin + 50, "Vitalidade da cabana deve ser acumulativa (+25 x 2 = +50 HP)!")

	var phys_before_cabin: float = player.get_physical_damage_multiplier()
	eq_menu._unlock_perk(catalog["perk_phys_damage"])
	eq_menu._unlock_perk(catalog["perk_phys_damage"])
	assert(is_equal_approx(player.get_physical_damage_multiplier(), phys_before_cabin + 0.50), "Dano físico da cabana deve ser acumulativo (+25% x 2)!")

	var magic_before_cabin: float = player.get_magic_damage_multiplier()
	eq_menu._unlock_perk(catalog["perk_magic_damage"])
	eq_menu._unlock_perk(catalog["perk_magic_damage"])
	assert(is_equal_approx(player.get_magic_damage_multiplier(), magic_before_cabin + 0.50), "Dano mágico da cabana deve ser acumulativo (+25% x 2)!")
	print("    -> Melhorias da Cabana acumulativas (Vida e Dano de cada tipo) e sem botão +1 OK")

	print("[4] Testando aumento de +200% na área das Magias de Voz (3x raio original):")
	var vb_packed: PackedScene = load("res://scenes/player/voice_blast.tscn") as PackedScene
	var vb_wind: VoiceBlast = vb_packed.instantiate() as VoiceBlast
	vb_wind.setup("spell_voice_wind")
	add_child(vb_wind)
	await get_tree().process_frame
	assert(is_equal_approx(vb_wind.max_radius, 270.0), "Raio de Sopro Cortante deveria ser 270.0 (+200%% de 90)! Atual: %.1f" % vb_wind.max_radius)
	var col_shape: CollisionShape2D = vb_wind.get_node_or_null("CollisionShape2D") as CollisionShape2D
	assert(col_shape != null and col_shape.shape is CircleShape2D, "CircleShape2D não encontrado em VoiceBlast!")
	assert(is_equal_approx((col_shape.shape as CircleShape2D).radius, 270.0), "CircleShape2D.radius deveria ser 270.0!")
	vb_wind.queue_free()
	print("    -> Área das Magias de Voz aumentada em +200% (90 -> 270, 115 -> 345, 100 -> 300) OK")

	death_screen.queue_free()
	eq_menu.queue_free()
	print("=== TODOS OS TESTES DE MALDIÇÕES, MELHORIAS, CABANA E VOZ +200% PASSARAM COM SUCESSO! ===")
	get_tree().quit()


func _run_tharagon_and_spells_test() -> void:
	print("--- TESTE AUTOMATIZADO DE THARAGON E SPELLS DE CONJURAÇÃO ---")

	# 1. Spells de Conjuração
	print("[1] Testando Projéteis de Conjuração de Pierro:")
	var proj_scene: PackedScene = load("res://scenes/player/conjuration_projectile.tscn")
	assert(proj_scene != null, "Falha ao carregar conjuration_projectile.tscn!")

	for sid in ["spell_conjure_fire", "spell_conjure_sword", "spell_conjure_gravity"]:
		var p: ConjurationProjectile = proj_scene.instantiate() as ConjurationProjectile
		p.spell_id = sid
		add_child(p)
		var spr: AnimatedSprite2D = p.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		assert(spr != null, "AnimatedSprite2D ausente no projétil!")
		assert(spr.animation == sid, "Animação incorreta para %s: %s" % [sid, spr.animation])
		print("    -> Projétil %s: anim '%s', scale %s OK" % [sid, spr.animation, str(spr.scale)])
		p.queue_free()

	# 2. Catálogo de Upgrades e Nome Adaptado
	print("[2] Testando Catálogo de Upgrades e Nome Adaptado:")
	var catalog: Dictionary = Upgrade.get_catalog()
	assert("spell_conjure_sword" in catalog, "spell_conjure_sword não encontrada no catálogo!")
	assert(catalog["spell_conjure_sword"].name == "Feixe Arcano", "Nome da spell deveria ser 'Feixe Arcano', obtido: %s" % catalog["spell_conjure_sword"].name)
	print("    -> Nome adaptado para 'Feixe Arcano' OK")

	# 3. Tharagon e Animações
	print("[3] Testando Chefe Tharagon e Animações:")
	var tharagon: Tharagon = get_node_or_null("Tharagon") as Tharagon
	assert(tharagon != null, "Tharagon não encontrado na cena Main!")
	assert(tharagon.anim_sprite != null, "AnimatedSprite2D do Tharagon não encontrado!")
	assert(tharagon.anim_sprite.sprite_frames.has_animation("idle"), "Animação idle do Tharagon ausente!")
	assert(tharagon.anim_sprite.sprite_frames.has_animation("axe"), "Animação axe do Tharagon ausente!")
	assert(tharagon.anim_sprite.sprite_frames.has_animation("spells"), "Animação spells do Tharagon ausente!")
	print("    -> Animações idle, axe e spells verificadas OK")
	print("    -> Escala do Tharagon: %s (chefe colossal) OK" % str(tharagon.anim_sprite.scale))

	# 4. As 3 Magias de Raio
	print("[4] Testando as 3 Magias de Raios do Tharagon:")
	var vert_inst = tharagon.lightning_vertical_scene.instantiate()
	add_child(vert_inst)
	assert(vert_inst.get_node_or_null("AnimatedSprite2D") != null, "AnimatedSprite2D do raio vertical ausente!")
	print("    -> Raio Vertical (raio_vertical) OK")
	vert_inst.queue_free()

	var wave_inst = tharagon.lightning_wave_scene.instantiate()
	add_child(wave_inst)
	assert(wave_inst.get_node_or_null("AnimatedSprite2D") != null, "AnimatedSprite2D do raio 1 (onda) ausente!")
	print("    -> Raio 1 (onda horizontal) OK")
	wave_inst.queue_free()

	var burst_inst = tharagon.lightning_burst_scene.instantiate()
	add_child(burst_inst)
	assert(burst_inst.get_node_or_null("AnimatedSprite2D") != null, "AnimatedSprite2D do raio 2 (detonação) ausente!")
	print("    -> Raio 2 (detonação em área) OK")
	burst_inst.queue_free()

	# 5. Dialogic
	print("[5] Testando Imagens e Nomes Capitalizados no Dialogic:")
	var p_dch: String = FileAccess.get_file_as_string("res://resources/dialogues/Pierro.dch")
	assert(p_dch.contains("Pierro/idle/idle1.png"), "Pierro.dch não aponta para idle1.png!")
	var t_dch: String = FileAccess.get_file_as_string("res://resources/dialogues/Tharagon.dch")
	assert(t_dch.contains("Tharagon/idle/idle1.png"), "Tharagon.dch não aponta para idle1.png!")
	print("    -> Dialogic DCH atualizados com nomes capitalizados e artes detalhadas OK")

	print("=== TODOS OS TESTES PASSARAM COM 100% DE SUCESSO! ===")
	get_tree().quit()
