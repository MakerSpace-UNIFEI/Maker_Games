# Maker Games 🎮

Projeto de desenvolvimento de jogos em **Godot Engine 4 (GDScript)** utilizando **Arquitetura Orientada a Sistemas**, desenvolvido e mantido pelo **MakerSpace UNIFEI**.

---

## 📌 Visão Geral

- **Engine:** [Godot Engine 4.x](https://godotengine.org/download/)
- **Linguagem Principal:** GDScript 2.0 (com tipagem estática e código 100% documentado)
- **Arquitetura:** Orientada a Sistemas (Sistemas Globais em Autoload + Sistemas Modulares via `BaseSystem` + Entidades Físicas + Comunicação via `EventBus`)
- **Renderizador:** GL Compatibility (2D / Pixel Art)
- **Resolução Base:** **1920 x 1080 (Full HD)** (`window/stretch/mode="canvas_items"`)
- **Plugins Ativos no Editor:**
  - **Dialogic 2** (`res://addons/dialogic/plugin.cfg`) — Sistema de caixas de diálogo, personagens, timelines e escolhas
  - **PixelPen** (`res://addons/net.yarvis.pixel_pen/plugin.cfg`) — Editor de Pixel Art integrado à Godot
  - **PixelMaker** (`res://addons/pixelmaker/plugin.cfg`) — Ferramenta de geração e animação de Pixel Art
- **Repositório:** [MakerSpace-UNIFEI/Maker_Games](https://github.com/MakerSpace-UNIFEI/Maker_Games.git)

---

## 📝 Histórico de Modificações Recentes no Projeto

1. **Configurações e Plugins (`project.godot` e `addons/`):**
   - Resolução da janela/viewport configurada em **1920 x 1080 (Full HD)**.
   - Adicionados e habilitados os plugins de criação de arte **PixelPen** e **PixelMaker** na pasta `addons/`.
2. **Organização de Sprites (`assets/sprites/`):**
   - `Floresta/cubo.png` (Tile 64x64 de plataforma transponível *One-Way* — Camada de Colisão 2).
   - `Floresta/cuboSolido.png` (Tile 64x64 de bloco sólido normal intransponível — Camada de Colisão 1).
   - `Pierro/Personagem.png` (Sprite 64x64 utilizado para representar o personagem jogável).
   - Estrutura de diretórios de cenários preparada em `Catedral/Corredor/` e `Catedral/SalaoP/`.
3. **Cenário, Personagem e Câmera Seguidora (`scenes/main.tscn`):**
   - Adicionado nó **`TileMap`** configurado com `TileSet` de `64x64` pixels contendo dois blocos: `cuboSolido.png` (`physics_layer_0` / Camada 1 = Sólido Normal) e `cubo.png` (`physics_layer_1` / Camada 2 = Plataforma Transponível *One-Way*).
   - Adicionado nó **`CharacterBody2D`** (`collision_mask = 3`) contendo o `Sprite2D` (`Pierro/Personagem.png`), `CollisionShape2D` (`64x64`) e o script **`PlayerMovement`** (`scripts/systems/player_movement.gd`) com **pulo variável suave** e travessia de plataformas *One-Way* (ao pressionar `S` ou `↓`, desativa temporariamente apenas a Camada 2, sem atravessar blocos sólidos da Camada 1).
   - Configurado o **`CameraSystem`** para seguir continuamente o **`CharacterBody2D`** (`follow_target`) com suavização (`position_smoothing_enabled = true`) na resolução **1920x1080**.
4. **Assistência de Subida em Plataformas One-Way (`cubo.png`):**
   - Implementado o sistema de assistência de subida (*Platform Boost*) no script **`PlayerMovement`**: caso os pés do personagem entrem no bloco `cubo` por baixo e atinjam uma altura configurável dentro dele (`platform_boost_threshold`, padrão 36px abaixo do topo), o personagem recebe um impulso vertical ascendente (`platform_boost_impulse`, -175.0 px/s) para alcançar e pousar com segurança sobre o topo sólido da plataforma, mesmo que o pulo original não tivesse altura suficiente para chegar lá por si só.
   - Adicionada detecção multi-ponto nos pés (centro, esquerda e direita) garantindo a ativação inclusive nas bordas do bloco, proteção contra disparos repetidos (`platform_boost_cooldown`) e emissão de sinal global `EventBus.player_platform_boosted`.
5. **Status do Protagonista e HUD de Barra de Vida (`PlayerMovement`, `HealthBarUI` e `EventBus`):**
   - Criado o grupo prioritário **`Status do Protagonista`** no topo do script **`PlayerMovement`** (`scripts/systems/player_movement.gd`) e do Inspector para fácil modificação de **Vida** (`max_health`, `current_health`), **Velocidade de Movimento** (`speed`) e **Altura do Pulo** (`jump_height`, valor positivo sincronizado automaticamente com `min_jump_velocity`), além de tempo de invencibilidade (`invulnerability_duration`).
   - Adicionados métodos públicos de manipulação de status em tempo de execução: `take_damage()`, `heal()`, `set_max_health()`, `set_move_speed()`, `set_jump_height()`, `reset_stats()` e `is_alive()`, integrados aos sinais globais `entity_health_changed`, `entity_died`, `player_damaged`, `player_healed` e `player_stats_changed` no **`EventBus`**.
   - Configurados o **`CanvasLayer`** e o **`TextureProgressBar`** em `scenes/main.tscn` com o sistema **`HealthBarUI`** (`scripts/systems/health_bar_ui.gd`), utilizando sprites de pixel art (`barra de vida_under.png` como fundo com coração vermelho vivo, `barra de vida_fill.png` com preenchimento diminuindo dinamicamente da direita para a esquerda e transição para `health_bar_under.png` com coração cinza zerado ao morrer). O número de vida é exibido centralizado sobre a barra no formato `Atual/Máxima` (ex: `100/100`) via `HealthLabel`. Teclas de teste adicionadas em `main.gd` (`K` para causar 10 de dano e `L` para curar/reviver).
6. **Sistema de Diálogos Dialogic 2 e NPC Interativa Sylvia (`scenes/sylvia.gd` e `resources/dialogues/`):**
   - Integrado o plugin **Dialogic 2** (`addons/dialogic/`) com personagens (`pierro.dch`, `sylvia.dch`, `caytil.dch`), timelines organizadas por personagem (`timelines/caytil/`, `timelines/sylvia/`, `timelines/tharagon/`) e estilo `style_default.tres`.
   - Adicionada a NPC **`Sylvia`** (`scenes/entities/sylvia.tscn` e `scenes/sylvia.gd`) na cena principal, com detecção de proximidade via `Area2D`, dica visual flutuante `"[E] Conversar"`, início de diálogo pela tecla **`E`** e bloqueio/desbloqueio automático da movimentação do jogador durante as falas.
7. **Unificação dos Branches Danilo e Guilherme na `main` (Menu, Cutscene, Catedral e Combate):**
   - **Menu Principal e Cutscene (`scenes/mainmenu.tscn`, `scenes/mainmenu.gd` e `assets/cutscene.ogv`):**
	 - Criado menu inicial com opções de iniciar jogo e configurações, além de reprodução da cutscene inicial via `VideoStreamPlayer` antes da transição de fase.
	 - Definido como ponto de partida oficial do jogo (`run/main_scene="res://scenes/mainmenu.tscn"`).
   - **Cenário da Catedral e Progressão de Fases (`scenes/catedral.tscn`, `scenes/caytil.gd`, `scenes/objects/teleport_block.tscn`):**
	 - Integrada a fase da Catedral (`catedral.tscn`) com blocos de colisão, iluminação e o NPC **`Caytil`** (`scenes/caytil.gd`) com detecção de proximidade e timelines `firstcaytil.dtl` e `startrun.dtl` via Dialogic 2.
	 - Implementado o **`TeleportBlock`** (`scripts/teleport_block.gd`), permitindo transições suaves entre fases (Catedral ↔ Floresta/Main) com efeito fade-in / fade-out automático no **`SceneSystem`** (`scripts/systems/scene_system.gd`).
   - **Barraca Interativa e Menu de Equipamentos (`scenes/barraca.gd`, `scenes/ui/equipment_menu.tscn`):**
	 - Adicionada a **Barraca** na Catedral com detecção de proximidade e dica `[E] Equipamentos`.
	 - Criado o **Menu de Equipamentos** sobrepondo a tela (`CanvasLayer`), com painel retangular centralizado, bordas transparentes com visualização do fundo, pausa durante a abertura e fechamento via botão **X** ou tecla **ESC**.
   - **Sistema de Combate Integrado ao Protagonista (`PlayerMovement`, `Sword` e `Arrow`):**
	 - **Espada Corpo a Corpo:** Nó filho `sword` (`scenes/player/sword.tscn`, `scripts/player/sword.gd`) com hitbox dinâmica e ataque disparado pelo Botão Esquerdo do Mouse (LMB) ou Botão X do controle.
	 - **Arco e Flecha à Distância:** Disparo de projéteis (`scenes/player/arrow.tscn`, `scripts/player/arrow.gd`) com cooldown configurável (`arrow_cooldown`), detecção de colisão e disparo no Botão Direito do Mouse (RMB) ou Botão B do controle.
8. **Mapeamento de Controles Ergonômicos (WASD + Mouse):**
   - **Movimentação:** `A` / `D` para andar (ou Setas / Analógico), `W` / `Espaço` / `Seta Cima` para pular, `S` / `Seta Baixo` para agachar e descer plataformas One-Way, e `Shift` para Dash veloz.
   - **Combate com Braços:**
     - **Espada (Ataque Fraco):** Botão Esquerdo do Mouse (`LMB`) ou tecla `J` (Botão X no gamepad).
     - **Espada (Ataque Forte):** Tecla `Q` ou `K` (Botão Y no gamepad).
     - **Arco e Flecha:** Botão Direito do Mouse (`RMB`) (Botão B no gamepad).
     - **Escudo / Parry:** Tecla `E`, `F` ou Botão do Meio do Mouse (`MMB`) (Botão LB no gamepad).
   - **Magias de Mente:**
     - **Magia de Voz:** Tecla `1` ou `V` (Botão RB no gamepad).
     - **Magia de Conjuração / Ritual:** Tecla `R` ou `2` (Botão R3 no gamepad) com sequência ritual executável tanto pelas Setas quanto pelas teclas `WASD`.

---

## 🏗️ Arquitetura de Software (Sistemas)

Todo o código do projeto é separado em **Sistemas** independentes que se comunicam de forma limpa e previsível:

1. **Sistemas Globais (Singletons / Autoload):**
   - **`Dialogic`** (`addons/dialogic/Core/DialogicGameHandler.gd`): Gerenciador do sistema de diálogos, timelines, variáveis narrativas e caixas de texto.
   - **`EventBus`** (`scripts/systems/event_bus.gd`): Barramento central de sinais (*Signals*). Permite que qualquer sistema avise os demais sobre eventos do jogo sem acoplamento direto.
   - **`GameManager`** (`scripts/systems/game_manager.gd`): Controla o estado macro do jogo (`MENU`, `PLAYING`, `PAUSED`, `GAME_OVER`) e os dados globais da sessão (como pontuação).
   - **`SceneSystem`** (`scripts/systems/scene_system.gd`): Gerencia a transição e recarregamento seguro de cenas e fases, com animação suave de transição (Fade In / Fade Out).
   - **`AudioSystem`** (`scripts/systems/audio_system.gd`): Gerencia a reprodução de música de fundo (BGM) e pool de efeitos sonoros (SFX).

2. **Sistemas de Cena e Entidades (`scripts/systems/`, `scenes/` e `scenes/player/`):**
   - **`BaseSystem`** (`scripts/systems/base_system.gd`): Classe base para sistemas anexados a cenas ou entidades. Fornece controle padronizado de ativação (`is_active`), referência à entidade dona (`owner_entity`) e ciclo de vida.
   - **`CameraSystem`** (`scripts/systems/camera_system.gd`): Sistema que define e controla a **Câmera Principal (`Camera2D`)** da Viewport **1920x1080** (`enabled = true` e `make_current()`), seguindo automaticamente o personagem (`follow_target`) a cada frame de física com suporte a `target_offset` e suavização.
   - **`Pierro`** (`scripts/systems/player_movement.gd`): Entidade e sistema (`class_name Pierro extends CharacterBody2D`) do protagonista. Centraliza os **Status do Protagonista** (`max_health`, `current_health`, `speed`, `jump_height`), **Combate** (ataques com espada, defesa/parry com escudo, arco e flechas, magias), e controla a movimentação física (plataforma com pulo variável, Apex Smoothing, Coyote Time, assistência One-Way e dash), travando o movimento durante diálogos e registrando-se como alvo da câmera via `EventBus.camera_target_changed`.
   - **`Sword`** (`scripts/player/sword.gd`): Sistema de espada filho do Pierro que gerencia hitbox, estado de ataque (`attacking`) e animação de golpe sincronizada com a direção (`facing`).
   - **`Arrow`** (`scripts/player/arrow.gd`): Entidade projétil disparada pelo arco do Pierro (`shoot_arrow()`) que viaja em linha reta e causa dano via `take_damage()` ao atingir alvos.
   - **`HealthBarUI`** (`scripts/systems/health_bar_ui.gd`): Sistema anexado ao `CanvasLayer` que mantém a HUD acompanhando a câmera e sincroniza a `ProgressBar` vermelha e o `HealthLabel` (`100/100`) com a vida atual e máxima do protagonista via `EventBus.entity_health_changed`.
   - **`TeleportBlock`** (`scripts/teleport_block.gd`): Objeto de gatilho (`Area2D`) que detecta o jogador e aciona a troca de cena suave via `SceneSystem.change_scene()`.
   - **`Barraca`** (`scenes/barraca.gd`): Ponto de interação na Catedral que detecta o jogador e permite abrir o menu de equipamentos pressionando a tecla `E`.
   - **`EquipmentMenu`** (`scenes/ui/equipment_menu.gd`): Janela de interface sobreposta para equipamentos, com fundo translúcido e fechamento por tecla ESC ou botão X.
   - **`Sylvia`** (`scenes/sylvia.gd`) / **`Caytil`** (`scenes/caytil.gd`): Entidades NPC interativas (`CharacterBody2D`) que detectam a aproximação do jogador (`Area2D`), exibem dica `[E]` e disparam suas respectivas timelines do `Dialogic`.
   - **`MainMenu`** (`scenes/mainmenu.gd`): Interface inicial com botões Jogar (cutscene + transição), Controles (painel modal dedicado para consulta dos controles do jogo), Configurações (volume) e Sair.
   - **`Tharagon`** (`scripts/entities/tharagon.gd`, `scenes/entities/tharagon.tscn`): Chefe colossal da Catedral (`class_name Tharagon extends CharacterBody2D`) presente na cena `Main` com boss fight estilo Terraria (Eye of Cthulhu / Skeletron). Possui 10x a vida máxima de Pierro (1000 HP), porte monumental de 192x192 pixels (3x maior que Pierro), voo livre no ar com inclinação dinâmica (tilt), fase orbital disparando orbes amaldiçoadas (`CursedOrb`), telegrafia com tremor e investidas supersônicas rasantes (charges), além de modo enfurecido (< 50% HP) e dissolução etérea ao morrer.
   - **`CursedOrb`** (`scripts/entities/cursed_orb.gd`, `scenes/entities/cursed_orb.tscn`): Projétil amaldiçoado disparado em leques por Tharagon, causando dano a Pierro e suscetível a destruição por golpe de espada ou anulação com escudo/parry.
   - **`BossHealthBarUI`** (`scripts/ui/boss_health_bar.gd`, `scenes/ui/boss_health_bar.tscn`): Interface monumental de chefe exibida no centro inferior da tela, com nome "THARAGON", subtítulo, contagem numérica de HP (1000/1000) e sistema Souls de barra dupla (barra principal carmesim com barra fantasma de dano retardada via Tween).

### Fluxo de Comunicação entre Sistemas

```mermaid
flowchart LR
	Main["Main (Cena Principal 1920x1080)"] -->|"Chama métodos"| GM["GameManager"]
	Main -->|"Ativa câmera"| CS["CameraSystem"]
	Main -->|"Contém"| TM["TileMap (Cenário 64x64)"]
	Main -->|"Contém"| PI["Pierro (Protagonista)"]
	Main -->|"Contém"| HB["HealthBarUI (CanvasLayer + ProgressBar)"]
	Main -->|"Contém"| SY["Sylvia (NPC Interativa)"]
	Main -->|"Contém"| TH["Tharagon (Chefe 1000 HP)"]
	Main -->|"Contém"| BH["BossHealthBarUI (Barra de Vida do Chefe)"]
	CS -->|"Segue posição (follow_target)"| PI
	PI -->|"Colide com"| TM
	TH -->|"Colide com"| TM
	PI -->|"Ataca com espada/arco/magias"| TH
	SY -->|"Inicia timeline [E]"| DG["Dialogic"]
	DG -->|"Pausa/Retoma controle"| PI
	PI -->|"Emite vida/alvo/movimento/pulo"| EB["EventBus"]
	TH -->|"Emite vida/morte"| EB
	EB -->|"Atualiza barra do chefe"| BH
	GM -->|"Emite sinais"| EB
	SS["SceneSystem"] -->|"Emite sinais"| EB
	Base["Sistemas Modulares (BaseSystem)"] -->|"Emite / Escuta"| EB
	EB -->|"Notifica alvo/zoom"| CS
	EB -->|"Atualiza vida 100/100"| HB
	EB -->|"Notifica SFX"| AS["AudioSystem"]
	EB -->|"Notifica eventos"| Main
```

---

## 📊 Diagrama de Classes UML

> [!IMPORTANT]
> Este diagrama UML documenta todas as classes, nós de cena e sistemas do projeto. Sempre que um novo sistema ou classe for criado, atualize esta seção para manter a referência da equipe sincronizada.

```mermaid
classDiagram
	direction TB

	class Node {
		<<Godot>>
	}

	class Node2D {
		<<Godot>>
	}

	class Control {
		<<Godot>>
	}

	class Area2D {
		<<Godot>>
	}

	class CharacterBody2D {
		<<Godot>>
	}

	class CanvasLayer {
		<<Godot>>
	}

	class TileMap {
		<<Godot Scene Node>>
		+TileSet tile_set
		+bool collision_animatable
	}

	class EventBus {
		<<Autoload Singleton>>
		+Signal game_started
		+Signal game_paused(is_paused: bool)
		+Signal game_over(is_victory: bool)
		+Signal score_changed(new_score: int)
		+Signal scene_change_started(target_scene_path: String)
		+Signal scene_change_completed(current_scene_path: String)
		+Signal entity_health_changed(entity: Node, current_health: int, max_health: int)
		+Signal entity_died(entity: Node)
		+Signal camera_target_changed(new_target: Node2D)
		+Signal camera_zoom_changed(new_zoom: Vector2)
		+Signal player_moved(player: CharacterBody2D, velocity: Vector2)
		+Signal player_jumped(player: CharacterBody2D)
		+Signal player_platform_boosted(player: CharacterBody2D)
		+Signal player_damaged(player: CharacterBody2D, amount: int, current_health: int)
		+Signal player_healed(player: CharacterBody2D, amount: int, current_health: int)
		+Signal player_stats_changed(player: CharacterBody2D)
	}

	class GameManager {
		<<Autoload Singleton>>
		+GameState current_state
		+bool is_paused
		+int current_score
		+start_game() void
		+set_paused(value: bool) void
		+end_game(is_victory: bool) void
		+add_score(points: int) void
	}

	class SceneSystem {
		<<Autoload Singleton>>
		+String MAIN_SCENE_PATH
		+String current_scene_path
		+change_scene(target_path: String) void
		+reload_current_scene() void
		-_deferred_change_scene(target_path: String) void
	}

	class AudioSystem {
		<<Autoload Singleton>>
		+int MAX_SFX_PLAYERS
		+StringName MUSIC_BUS
		+StringName SFX_BUS
		+float music_volume
		+float sfx_volume
		-AudioStreamPlayer _music_player
		-Array~AudioStreamPlayer~ _sfx_players
		+play_music(stream: AudioStream, volume_db: float) void
		+stop_music() void
		+play_sfx(stream: AudioStream, pitch_scale: float, volume_db: float) void
		-_setup_audio_players() void
	}

	class BaseSystem {
		<<Abstract System>>
		+Signal system_active_changed(is_active: bool)
		+bool is_active
		+Node owner_entity
		#_on_system_ready() void
		+process_system(delta: float) void
		+physics_process_system(delta: float) void
	}

	class CameraSystem {
		<<Scene System>>
		+Camera2D camera
		+Node2D follow_target
		+Vector2 target_offset
		+bool use_smoothing
		+float smoothing_speed
		+Vector2 default_zoom
		#_on_system_ready() void
		+physics_process_system(delta: float) void
		+make_main_camera(target_camera: Camera2D) void
		+set_follow_target(new_target: Node2D) void
		+set_camera_zoom(new_zoom: Vector2) void
		-_get_target_focus_position(target_node: Node2D) Vector2
		-_find_camera_in_scene() Camera2D
	}

	class HealthBarUI {
		<<HUD CanvasLayer System>>
		+Range health_bar
		+Label health_label
		+TextureRect heart_icon
		+Pierro player
		+Texture2D bar_texture_alive
		+Texture2D bar_texture_dead
		+Texture2D bar_texture_progress
		+Vector2 bar_progress_offset
		+Color fill_color
		+Color background_color
		+_ready() void
		+update_health_bar(current_hp: int, max_hp: int) void
		-_on_entity_health_changed(entity: Node, current_hp: int, max_hp: int) void
		-_on_player_stats_changed(target_player: CharacterBody2D) void
		-_resolve_nodes() void
		-_setup_texture_progress_bar() void
		-_apply_bar_styles() void
		-_sync_initial_player_health() void
	}

	class Sylvia {
		<<NPC CharacterBody2D>>
		+String timeline_name
		+bool use_gravity
		+Label prompt_label
		+Area2D interaction_area
		-bool _is_player_nearby
		-float _gravity
		+_ready() void
		+_physics_process(delta: float) void
		+_unhandled_input(event: InputEvent) void
		-_start_interaction() void
		-_on_interaction_area_body_entered(body: Node) void
		-_on_interaction_area_body_exited(body: Node) void
	}

	class Pierro {
		<<Protagonist CharacterBody2D>>
		+int max_health
		+int current_health
		+float speed
		+float jump_height
		+float invulnerability_duration
		+float attack_speed
		+float arrow_cooldown
		+PackedScene arrow_scene
		+int facing
		+Node2D sword
		+TileMap tilemap
		+float acceleration
		+float friction
		+bool use_gravity
		+float gravity_scale
		+float min_jump_velocity
		+float jump_hold_gravity_scale
		+float jump_release_gravity_scale
		+float fall_gravity_scale
		+float apex_velocity_threshold
		+float apex_gravity_scale
		+float max_fall_speed
		+float coyote_time
		+float jump_buffer_time
		+float drop_through_duration
		+float drop_through_velocity
		+bool enable_platform_boost
		+int one_way_source_id
		+int one_way_tilemap_layer
		+float platform_boost_threshold
		+float platform_boost_impulse
		+float platform_boost_max_fall_speed
		+float platform_boost_cooldown
		+Sprite2D sprite
		+CollisionShape2D collision_shape
		+bool is_dialogue_active
		-bool _is_jumping
		-bool _is_dead
		-float _invulnerability_timer
		-float _arrow_timer
		-float _coyote_timer
		-float _jump_buffer_timer
		-float _drop_through_timer
		-float _platform_boost_timer
		-float _default_gravity
		+_ready() void
		+_physics_process(delta: float) void
		+take_damage(amount: int, hit_position: Vector2) bool
		+heal(amount: int) void
		+set_max_health(new_max_health: int, heal_to_full: bool) void
		+set_move_speed(new_speed: float) void
		+set_jump_height(new_jump_height: float) void
		+reset_stats() void
		+is_alive() bool
		+shoot_arrow() void
		-_die() void
		-_on_dialogue_started() void
		-_on_dialogue_ended() void
		-_process_platformer_movement(delta: float) void
		-_get_current_gravity() float
		-_start_jump() void
		-_update_drop_through_timer(delta: float) void
		-_try_drop_through() void
		-_check_platform_boost() void
		-_apply_platform_boost() void
		-_get_tilemap() TileMap
		-_find_collision_shape() CollisionShape2D
		-_process_topdown_movement(delta: float) void
		-_update_sprite_direction(direction_x: float) void
		-_setup_input_actions() void
	}

	class MainMenu {
		<<Control Scene Root>>
		+String cathedral_scene
		+_ready() void
		-_on_btn_start_pressed() void
		-_start_cathedral_gameplay() void
		-_on_volume_changed(value: float) void
	}

	class TeleportBlock {
		<<Area2D Interactive>>
		+String target_scene
		+Vector2 target_position
		+_ready() void
		-_on_body_entered(body: Node2D) void
	}

	class Caytil {
		<<NPC CharacterBody2D>>
		+bool active
		+bool is_dialogue_active
		+_ready() void
		+_process(delta: float) void
		-_on_area_2d_body_entered(body: Node2D) void
		-_on_area_2d_body_exited(body: Node2D) void
	}

	class Sword {
		<<Node2D Combat System>>
		+int damage
		+bool attacking
		+_ready() void
		+attack(facing: int, attack_speed: float) void
		-_on_hit(body: Node) void
	}

	class Arrow {
		<<Area2D Projectile>>
		+float speed
		+int damage
		+Vector2 direction
		+Node owner_body
		+_ready() void
		+_physics_process(delta: float) void
		-_on_body_entered(body: Node) void
	}

	class Main {
		<<Scene Root>>
		+Camera2D main_camera
		+CameraSystem camera_system
		+_ready() void
		+_unhandled_input(event: InputEvent) void
		-_on_game_started() void
		-_on_game_paused(is_paused: bool) void
		-_on_game_over(is_victory: bool) void
	}

	Node <|-- EventBus
	Node <|-- GameManager
	Node <|-- SceneSystem
	Node <|-- AudioSystem
	Node <|-- BaseSystem
	BaseSystem <|-- CameraSystem
	Node2D <|-- Main
	Control <|-- MainMenu
	CharacterBody2D <|-- Pierro
	CharacterBody2D <|-- Sylvia
	CharacterBody2D <|-- Caytil
	Area2D <|-- TeleportBlock
	Node2D <|-- Sword
	Area2D <|-- Arrow
	CanvasLayer <|-- HealthBarUI

	Main *-- CameraSystem : contém
	Main *-- TileMap : contém
	Main *-- Pierro : contém
	Main *-- HealthBarUI : contém
	Main *-- Sylvia : contém
	Pierro *-- Sword : contém
	Pierro ..> Arrow : dispara
	CameraSystem --> Pierro : segue (follow_target)
	HealthBarUI --> Pierro : monitora vida
	Sylvia ..> Pierro : detecta proximidade
	Caytil ..> Pierro : detecta proximidade
	TeleportBlock ..> Pierro : detecta passagem
	TeleportBlock ..> SceneSystem : requisita troca de cena
	Pierro ..> TileMap : colide com
	Pierro ..> EventBus : emite sinais de vida/movimento
	HealthBarUI ..> EventBus : escuta entity_health_changed
	GameManager ..> EventBus : emite sinais
	SceneSystem ..> EventBus : emite sinais
	CameraSystem ..> EventBus : escuta alvo/zoom
	Main ..> EventBus : escuta sinais
	Main ..> GameManager : controla fluxo
	BaseSystem ..> EventBus : comunica eventos
```

---

## 🔍 Guia Rápido: Onde Modificar Cada Coisa

Todos os scripts do projeto possuem marcações `# [ONDE MODIFICAR]` nos pontos exatos preparados para expansão:

| O que você precisa fazer? | Arquivo | Onde modificar no código |
| :--- | :--- | :--- |
| **Modificar os Status do Protagonista (Vida, Velocidade, Altura do Pulo)** | [`scripts/systems/player_movement.gd`](scripts/systems/player_movement.gd) | No grupo `@export_group("Status do Protagonista")` logo no topo do arquivo (`max_health`, `current_health`, `speed`, `jump_height`) ou no Inspector do nó `Pierro`. |
| **Configurar o Combate (Velocidade do Golpe de Espada, Recarga e Dano de Flecha)** | [`scripts/systems/player_movement.gd`](scripts/systems/player_movement.gd) / [`scripts/player/sword.gd`](scripts/player/sword.gd) / [`scripts/player/arrow.gd`](scripts/player/arrow.gd) | No grupo `@export_group("Combate")` em `player_movement.gd` (`attack_speed`, `arrow_cooldown`) e nas variáveis `@export var damage` em `sword.gd` e `arrow.gd`. |
| **Customizar a Barra de Vida (Cor, Formato do Texto `100/100`, Posição)** | [`scripts/systems/health_bar_ui.gd`](scripts/systems/health_bar_ui.gd) | Ajuste `@export` (`fill_color`, `background_color`) no Inspector do `CanvasLayer` ou edite `update_health_bar()`. |
| **Alterar diálogos de NPCs (Sylvia ou Caytil) e timelines do Dialogic** | [`scenes/sylvia.gd`](scenes/sylvia.gd) / [`scenes/caytil.gd`](scenes/caytil.gd) / [`resources/dialogues/timelines/`](resources/dialogues/timelines/) | Edite `timeline_name` nas NPCs ou modifique os diálogos em `timelines/sylvia/firstsylvia.dtl`, `timelines/caytil/firstcaytil.dtl` e `timelines/caytil/startrun.dtl`. |
| **Configurar a Barraca e o Menu de Equipamentos** | [`scenes/barraca.gd`](scenes/barraca.gd) / [`scenes/ui/equipment_menu.gd`](scenes/ui/equipment_menu.gd) | Ajuste `@export var greeting_text` ou `prompt_hint` na Barraca ou customize o layout de slots em `equipment_menu.tscn`. |
| **Configurar Portais de Teletransporte entre Fases** | [`scripts/teleport_block.gd`](scripts/teleport_block.gd) / [`scenes/objects/teleport_block.tscn`](scenes/objects/teleport_block.tscn) | Altere `@export var target_scene` e `target_position` no Inspector da instância do bloco de teletransporte. |
| **Ajustar física de movimento, coyote time ou gravidade do Pierro** | [`scripts/systems/player_movement.gd`](scripts/systems/player_movement.gd) | Ajuste `@export` (`acceleration`, `friction`, `jump_hold_gravity_scale`, `coyote_time`, `jump_buffer_time`, `fall_gravity_scale`, `max_fall_speed`) no Inspector do `Pierro`. |
| **Ajustar assistência/impulso ao subir na plataforma cubo (One-Way)** | [`scripts/systems/player_movement.gd`](scripts/systems/player_movement.gd) | Ajuste `@export` (`platform_boost_threshold`, `platform_boost_impulse`, `enable_platform_boost`, `one_way_source_id`) no Inspector do `Pierro`. |
| **Configurar a Câmera Seguidora** (alvo, offset, zoom, suavização) | [`scripts/systems/camera_system.gd`](scripts/systems/camera_system.gd) | Ajuste `@export` (`follow_target`, `target_offset`, `smoothing_speed`) no Inspector ou edite `physics_process_system()`. |
| **Criar um novo sinal global** (ex: item coletado, boss derrotado) | [`scripts/systems/event_bus.gd`](scripts/systems/event_bus.gd) | Adicione `signal nome_do_sinal` na seção correspondente ao sistema. |
| **Adicionar estados do jogo** (ex: `SHOP`, `CUTSCENE`) ou dados globais | [`scripts/systems/game_manager.gd`](scripts/systems/game_manager.gd) | Edite o `enum GameState` ou a seção `VARIÁVEIS DE ESTADO E DADOS GLOBAIS`. |
| **Cadastrar uma nova fase/cena** ou customizar efeito de transição (Fade) | [`scripts/systems/scene_system.gd`](scripts/systems/scene_system.gd) | Adicione a constante em `CAMINHOS DE CENAS REGISTRADAS` ou customize `change_scene()`. |
| **Ajustar Menu Principal, Cutscene ou volume Master** | [`scenes/mainmenu.gd`](scenes/mainmenu.gd) / [`scenes/mainmenu.tscn`](scenes/mainmenu.tscn) | Edite `cathedral_scene`, conectores de botões ou a rota do vídeo `assets/cutscene.ogv`. |
| **Tocar músicas/SFX ou alterar canais de áudio** | [`scripts/systems/audio_system.gd`](scripts/systems/audio_system.gd) | Ajuste `MAX_SFX_PLAYERS`, `MUSIC_BUS`/`SFX_BUS` ou chame `play_music()` / `play_sfx()`. |
| **Criar um novo Sistema Modular** (ex: Vida, Ataque, Inventário) | [`scripts/systems/base_system.gd`](scripts/systems/base_system.gd) | Crie um novo script em `scripts/systems/` com `extends BaseSystem` e sobrescreva `_on_system_ready()` e `physics_process_system(delta)`. |
| **Alterar o comportamento inicial ou tecla de Pause** | [`scripts/main.gd`](scripts/main.gd) | Edite `_ready()` ou `_unhandled_input()` na cena principal. |

---

## 📂 Estrutura de Pastas

```text
Maker_Games/
├── .gitattributes              # Normalização de finais de linha e binários Git
├── .gitignore                  # Ignora .godot/, builds e arquivos temporários
├── project.godot               # Configuração principal (1920x1080, Plugins, Autoloads e Main Scene)
├── icon.svg                    # Ícone padrão do projeto
├── README.md                   # Documentação de arquitetura e UML
├── TUTORIAL_DIALOGIC_NPC.txt   # Guia passo a passo do Dialogic 2 e NPC interativa
│
├── addons/                     # Plugins do Editor Godot
│   ├── dialogic/               # Plugin Dialogic 2 (Sistema de Diálogos e Timelines)
│   ├── net.yarvis.pixel_pen/   # Plugin PixelPen (Editor de Pixel Art)
│   └── pixelmaker/             # Plugin PixelMaker (Gerador/Animador de Sprites)
│
├── assets/                     # Recursos brutos de mídia
│   ├── audio/
│   │   ├── music/              # Trilhas sonoras (.ogg / .wav)
│   │   └── sfx/                # Efeitos sonoros
│   ├── cutscene.ogv            # Vídeo da cutscene de introdução do jogo
│   ├── fonts/                  # Tipografias (.ttf / .otf)
│   └── sprites/                # Texturas, atlas e sprites 2D organizados por tema
│       ├── arrow.png           # Projétil de flecha do arco
│       ├── Caytil.png          # Sprite do NPC Caytil
│       ├── Sprite-0001.png     # Sprite de animação do ataque da espada
│       ├── Catedral/           # Sprites do cenário da Catedral (Corredor/, SalaoP/)
│       ├── Floresta/
│       │   ├── barracaT.png    # Sprite da barraca de equipamentos
│       │   ├── cubo.png        # Tile 64x64 (Plataforma One-Way - Camada 2)
│       │   └── cuboSolido.png  # Tile 64x64 (Bloco Sólido Normal - Camada 1)
│       ├── Pierro/
│       │   ├── Personagem.png  # Sprite 64x64 do Pierro
│       │   ├── barra de vida_under.png
│       │   ├── barra de vida_fill.png
│       │   └── health_bar_under.png
│       └── Sylvia.png          # Sprite da NPC interativa Sylvia
│
├── scenes/                     # Cenas do jogo (.tscn)
│   ├── entities/               # Personagens, inimigos, objetos interativos
│   │   ├── pierro.tscn         # Cena do protagonista Pierro
│   │   └── sylvia.tscn         # Cena da NPC interativa Sylvia
│   ├── levels/                 # Fases e mapas
│   ├── objects/
│   │   └── teleport_block.tscn # Bloco interativo de transição de fase
│   ├── player/
│   │   ├── arrow.tscn          # Cena da flecha (projétil)
│   │   └── sword.tscn          # Cena da espada do protagonista
│   ├── ui/                     # Telas, menus e HUD
│   │   ├── equipment_menu.gd   # Controlador da janela sobreposta de equipamentos
│   │   └── equipment_menu.tscn # Interface do menu de equipamentos
│   ├── barraca.gd              # Script de interação e abertura da barraca
│   ├── catedral.tscn           # Fase da Catedral (com Caytil, Barraca e portais)
│   ├── caytil.gd               # Script de diálogo do NPC Caytil
│   ├── mainmenu.gd             # Script controlador do Menu Principal e Cutscene
│   ├── mainmenu.tscn           # Cena do Menu Principal (ponto de partida do jogo)
│   ├── sylvia.gd               # Script de interação e diálogo da NPC Sylvia
│   └── main.tscn               # Cena principal / Floresta (Pierro, Sylvia, HUD, TileMap)
│
├── scripts/                    # Código-fonte GDScript (.gd)
│   ├── player/                 # Scripts específicos de mecânicas do protagonista
│   │   ├── arrow.gd            # Comportamento do projétil da flecha
│   │   └── sword.gd            # Animação e hitbox do ataque de espada
│   ├── systems/                # Todos os Sistemas do jogo (Globais, Cenas e Entidades)
│   │   ├── event_bus.gd        # Sistema de comunicação por sinais (Autoload)
│   │   ├── game_manager.gd     # Sistema de estado da partida (Autoload)
│   │   ├── scene_system.gd     # Sistema de troca suave de cenas com Fade (Autoload)
│   │   ├── audio_system.gd     # Sistema de música e SFX (Autoload)
│   │   ├── base_system.gd      # Classe base para sistemas modulares
│   │   ├── camera_system.gd    # Sistema controlador da Câmera Principal 2D
│   │   ├── health_bar_ui.gd    # Sistema de HUD da barra de vida (CanvasLayer + ProgressBar)
│   │   └── player_movement.gd  # Entidade e movimentação do protagonista (class_name Pierro)
│   ├── teleport_block.gd       # Script do portal de troca de fases
│   └── main.gd                 # Controlador da cena raiz
│
└── resources/                  # Recursos customizados (.tres / .dch / .dtl)
	└── dialogues/              # Personagens (.dch), estilos (.tres) e timelines organizadas por personagem
		├── caytil/             # Timelines do Caytil (firstcaytil.dtl, startrun.dtl)
		├── sylvia/             # Timelines da Sylvia (firstsylvia.dtl)
		└── tharagon/           # Timelines reservadas para Tharagon
```


---

## 🛠️ Padrões de Código e Comentários

1. **Cabeçalho Obrigatório em Todo Script:**
   - Todo script deve iniciar explicando a qual **Sistema** pertence, qual é sua **Responsabilidade** e **Como Usar**.
2. **Marcadores `# [ONDE MODIFICAR]`:**
   - Sempre destaque com `# [ONDE MODIFICAR]:` os blocos onde parâmetros, estados, sinais ou regras de negócio devem ser alterados pela equipe.
3. **Atualização do UML:**
   - Ao criar uma nova classe ou sistema em `scripts/systems/`, adicione-a ao diagrama UML neste `README.md`.
4. **Tipagem Estática em GDScript:**
   - Todas as variáveis, parâmetros e retornos de função devem declarar seus tipos (`var speed: float = 300.0`, `func take_damage(amount: int) -> void:`).
