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
	assert(player.bow_anim.visible, "BowAnimatedSprite deveria estar visível ao atirar!")
	assert(not player.sprite.visible, "Sprite2D base deveria estar invisível durante a animação do arco!")
	assert(player.bow_anim.animation == "arco", "Animação ativa deveria ser 'arco'!")
	assert(player.bow_anim.is_playing(), "BowAnimatedSprite deveria estar em reprodução!")
	print("    -> Animação 'arco' iniciada e alternância visual OK")

	print("[4] Testando interrupção / reset da animação (_stop_bow_animation):")
	player._stop_bow_animation()
	assert(not player.bow_anim.visible, "BowAnimatedSprite deveria estar oculto após stop!")
	assert(player.sprite.visible, "Sprite2D base deveria estar visível após stop!")
	print("    -> Reset da animação OK")

	print("=== TODOS OS TESTES DA ANIMAÇÃO DO ARCO PASSARAM COM SUCESSO! ===")
	get_tree().quit()


