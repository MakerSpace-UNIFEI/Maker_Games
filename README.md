# Maker Games 🎮

Projeto 2D em **Godot Engine 4.x (GDScript 2.0)** com arquitetura orientada a sistemas, desenvolvido pelo **MakerSpace UNIFEI**.

---

## 📌 Visão Geral

- **Engine:** Godot 4.x (`GL Compatibility`)
- **Resolução:** `1920 x 1080` (Full HD)
- **Cena Inicial:** `res://scenes/mainmenu.tscn`
- **Plugins Ativos:** Dialogic 2 (diálogos), PixelPen e PixelMaker (pixel art)
- **Repositório:** [MakerSpace-UNIFEI/Maker_Games](https://github.com/MakerSpace-UNIFEI/Maker_Games.git)

---

## 🎮 Controles do Jogo

| Tecla / Botão | Ação | Descrição |
| :--- | :--- | :--- |
| **Setas (`←` `→`)** / Analógico | Mover | Deslocamento horizontal |
| **Espaço** / **Seta `↑`** / Botão A | Pular | Pulo variável suave (segure para pular mais alto, solte para cortar) |
| **Seta `↓`** (no chão) | Descer plataforma | Atravessa plataformas *One-Way* (Camada 2) |
| **`Shift`** / L3 | Dash | Impulso rápido na direção do movimento com desaceleração instantânea |
| **`Q`** / Mouse Esquerdo / Botão X | Ataque Fraco | Golpe rápido com a espada (10 de dano) |
| **`W`** / Botão Y | Ataque Forte | Golpe pesado com a espada (25 de dano, mais lento) |
| **`E`** / Botão LB | Defesa / Parry / Interagir | Levanta o Escudo Roxo (60% menos dano; **Parry** nos primeiros `0.2s` nega 100% do dano). Perto de NPCs/Barraca, interage |
| **`A`** / **`C`** / Mouse Direito / Botão B | Arco e Flecha | Dispara flecha à distância com animação de puxada |
| **`1`**, **`2`**, **`3`** / Botão RB | Magias de Voz | Conjuração imediata em área (`VoiceBlast`) com recarga (*Cooldown* individual, até 3 magias de voz equipadas) |
| **`R`** / Botão R3 | Magia de Conjuração / Símbolos | Ativa câmera lenta com **Glossário de Símbolos** à esquerda. Magias na Mente mostram a sequência ritual de setas |
| **`B`** / **`Tab`** | Menu de Equipamentos | Abre o menu de equipamentos em tempo real na arena ou barraca |
| **`ESC`** | Fechar / Cancelar | Fecha menus sobrepostos ou cancela o ritual de conjuração ativo |

---

## ⚔️ Sistema de Upgrades e Equipamentos (`scripts/entities/upgrade.gd`)

Os equipamentos e magias podem ser configurados interagindo com a **Barraca** (`[E]`) na Catedral ou abrindo o **Menu de Equipamentos** (`[B]` / `[Tab]`):

1. **Braços (Equipamentos):** 2 slots (Braço Esquerdo e Braço Direito). Opções:
   - *Espada de Ferro* (`sword`): Ataque leve (`Q`) e pesado (`W`).
   - *Escudo Roxo* (`shield`): Bloqueio com absorção e mecânica de Parry (`E`).
   - *Arco de Caça* (`bow`): Disparo à distância (`A` / RMB) com animação fluida de 4 quadros.
   - *Catalisador Arcano* (`catalyst`): Foco mágico para amplificação de poder.
2. **Mente (Magias):** Inicialmente 2 slots equipados, expansíveis através de **`curses`** (Maldições):
   - **Magias de Voz (`VOICE`):** Disparadas pelos botões `1`, `2` e `3`. Limite máximo de até 3 magias de voz simultâneas (ex: *Voz do Vento*, *Voz do Trovão*, *Fúria Ancestral*).
   - **Magias de Conjuração / Símbolos (`CONJURATION`):** Ativadas com `[R]` em câmera lenta. Apresenta o **Glossário de Símbolos à esquerda** listando todas as magias desbloqueadas. Os comandos são visíveis apenas se a magia estiver equipada na Mente (ex: *Chama Ancestral*, *Espada Sagrada*, *Anomalia Gravitacional*).
3. **Melhorias (Passivas):** Adquiridas sem ocupar slots, aumentando atributos permanentes como Vida Máxima (*Vitalidade Aumentada*) e Velocidade (*Passo Veloz*).

---

## 🗺️ Fluxo de Cenas e Entidades

1. **Menu Principal (`scenes/mainmenu.tscn`):**
   - Opções: Jogar (com cutscene inicial `assets/cutscene.ogv`), Controles (modal dedicado com guia visual de teclas) e Configurações (volume).
2. **Catedral (`scenes/catedral.tscn`):**
   - **Caytil (`scenes/caytil.gd`):** NPC com diálogo inicial `startrun` e diálogo posterior `firstcaytil` / `scndcaytil` via Dialogic 2.
   - **Sylvia (`scenes/sylvia.gd`):** NPC interativa transponível com diálogo `firstsylvia`.
   - **Barraca (`scenes/barraca.gd`):** Acesso ao menu de equipamentos.
   - **Dummy (`scenes/entities/dummy.tscn`):** Boneco de treino transponível ao lado da barraca. Recebe dano de espadas, flechas e magias, exibe números flutuantes animados e faz projéteis desaparecerem no impacto.
   - **Portal (`scenes/objects/teleport_block.tscn`):** Teleporte com transição Fade para a arena principal.
3. **Arena / Fase Principal (`scenes/main.tscn`):**
   - **Pierro (`scripts/systems/player_movement.gd`):** Protagonista com suporte a espada, arco animado, escudo, magias, dash e persistência via `GameManager`.
   - **Tharagon (`scenes/entities/tharagon.tscn`):** Chefe imponente (1000 HP) com hit-flash, suporte a gravidade e diálogo especial de morte (`firstdeath`) ao derrotar Pierro.
   - **Barra de Vida do Chefe (`scenes/ui/boss_health_bar.tscn`):** Barra monumental estilo Souls na base da tela com contagem e efeito de dano retardado.

---

## 🏗️ Arquitetura de Sistemas

### Autoloads (Singletons Globais)
- **`Dialogic`**: Gerencia timelines e caixas de diálogo.
- **`EventBus` (`scripts/systems/event_bus.gd`)**: Barramento de sinais globais (vida, combate, câmera, cenas).
- **`GameManager` (`scripts/systems/game_manager.gd`)**: Estado global da partida e persistência de loadout entre cenas.
- **`SceneSystem` (`scripts/systems/scene_system.gd`)**: Transição entre cenas com efeito de Fade-In / Fade-Out.
- **`AudioSystem` (`scripts/systems/audio_system.gd`)**: Reprodução de música (BGM) e efeitos sonoros (SFX).

### Diagrama Simplificado

```mermaid
flowchart TD
	MM["MainMenu (mainmenu.tscn)"] -->|"Cutscene + Fade"| CAT["Catedral (catedral.tscn)"]
	CAT -->|"TeleportBlock"| MAIN["Arena do Chefe (main.tscn)"]
	
	subgraph Catedral
		CAT --> CAY["Caytil (NPC)"]
		CAT --> SYL["Sylvia (NPC)"]
		CAT --> BAR["Barraca -> EquipmentMenu"]
		CAT --> DUM["Dummy (Treino de Dano)"]
	end

	subgraph Protagonista ["Pierro (CharacterBody2D)"]
		PM["Status, Física, Dash e Upgrades"]
		PM --> SW["Sword (Q: Fraco / W: Forte)"]
		PM --> SH["PlayerShield (E: Defesa / Parry)"]
		PM --> AR["Bow & Arrow (A: Arco Animado)"]
		PM --> SP["Magias (1,2,3: Voz / R: Símbolos)"]
	end

	subgraph Arena ["Arena / Main"]
		MAIN --> TH["Tharagon (Chefe 1000 HP)"]
		MAIN --> BH["BossHealthBarUI"]
		MAIN --> EQ["EquipmentMenu (B / Tab)"]
	end

	PM <-->|"Sinais"| EB["EventBus"]
	EB --> HUD["HealthBarUI & SpellsHUD"]
	EB --> CAM["CameraSystem"]
	TH --> EB
```

---

## 📊 Diagrama de Classes UML

```mermaid
classDiagram
	direction TB

	class Node {
		<<Godot>>
	}
	class Node2D {
		<<Godot>>
	}
	class CharacterBody2D {
		<<Godot>>
	}
	class Area2D {
		<<Godot>>
	}

	class EventBus {
		<<Autoload Singleton>>
		+Signal game_started
		+Signal entity_health_changed(entity, current, max)
		+Signal player_damaged(player, amount, current)
		+Signal camera_target_changed(target)
	}

	class GameManager {
		<<Autoload Singleton>>
		+GameState current_state
		+save_player_data(player) void
		+load_player_data(player) void
	}

	class Pierro {
		<<Protagonist CharacterBody2D>>
		+int max_health
		+int current_health
		+take_damage(amount, hit_pos) bool
		+shoot_arrow() void
		+cast_voice_spell(voice_index) void
		+open_conjuration_ritual() void
	}

	class Dummy {
		<<Training Target CharacterBody2D>>
		+bool is_passable
		+take_damage(amount, hit_pos) bool
		-_spawn_floating_damage(amount, hit_pos) void
	}

	class Tharagon {
		<<Boss CharacterBody2D>>
		+int max_health
		+int current_health
		+take_damage(amount, hit_pos) bool
	}

	CharacterBody2D <|-- Pierro
	CharacterBody2D <|-- Dummy
	CharacterBody2D <|-- Tharagon
	Node <|-- EventBus
	Node <|-- GameManager
```

---

## 🔍 Onde Modificar Cada Coisa

| O que modificar | Arquivo | Localização |
| :--- | :--- | :--- |
| **Vida, Velocidade e Pulo do Player** | [`scripts/systems/player_movement.gd`](scripts/systems/player_movement.gd) | `@export_group("Status do Protagonista")` |
| **Maldições (`curses`) e Slots de Mente** | [`scripts/systems/player_movement.gd`](scripts/systems/player_movement.gd) | `@export_group("Sistema de Upgrades")` |
| **Parry, Defesa e Dash** | [`scripts/systems/player_movement.gd`](scripts/systems/player_movement.gd) | `@export_group("Defesa e Parry")` e `@export_group("Dash")` |
| **Catálogo de Armas, Magias e Melhorias** | [`scripts/entities/upgrade.gd`](scripts/entities/upgrade.gd) | Função `Upgrade.get_catalog()` |
| **Comportamento e Feedback do Dummy** | [`scripts/entities/dummy.gd`](scripts/entities/dummy.gd) | Função `take_damage()` e `_spawn_floating_damage()` |
| **Atributos e Comportamento do Chefe Tharagon** | [`scripts/entities/tharagon.gd`](scripts/entities/tharagon.gd) | Variáveis exportadas no topo do script |
| **Menu de Equipamentos** | [`scenes/ui/equipment_menu.gd`](scenes/ui/equipment_menu.gd) | Lógica de seleção de Braços, Mente e Melhorias |
| **Glossário e Ritual de Símbolos** | [`scripts/ui/conjuration_overlay.gd`](scripts/ui/conjuration_overlay.gd) | Funções `_build_glossary_panel()` e `_check_buffer_against_spells()` |
| **Diálogos de Caytil, Sylvia e Tharagon** | [`resources/dialogues/timelines/`](resources/dialogues/timelines/) | Pastas `caytil/`, `sylvia/` e `tharagon/` |

---

## 📂 Estrutura de Pastas

```text
Maker_Games/
├── project.godot                        # Configuração principal, Autoloads e InputMap
├── addons/                              # Plugins (dialogic, pixel_pen, pixelmaker)
├── assets/                              # Sprites, áudio, fontes e cutscene.ogv
│   ├── sprites/
│   │   ├── Pierro/                      # Personagem.png, arco/ e texturas de vida
│   │   ├── Tharagon.png                 # Sprite do Chefe Tharagon
│   │   ├── Caytil.png / Sylvia.png      # NPCs da Catedral
│   │   └── Floresta/                    # Blocos de terreno (cubo, cuboSolido) e barraca
├── resources/
│   ├── animations/                      # pierro_bow_frames.tres
│   └── dialogues/                       # Personagens (.dch), estilos (.tres) e timelines/
├── scenes/
│   ├── mainmenu.tscn / mainmenu.gd      # Menu inicial, cutscene e modal de controles
│   ├── catedral.tscn                    # Hub da Catedral (Caytil, Sylvia, Barraca, Dummy, Portal)
│   ├── main.tscn                        # Arena de Batalha (Pierro, Tharagon, BossHealthBar)
│   ├── entities/                        # Cenas de entidades (sylvia, dummy, tharagon, pierro)
│   ├── objects/                         # teleport_block.tscn
│   ├── player/                          # sword, shield, arrow, magias
│   └── ui/                              # equipment_menu, spells_hud, conjuration_overlay, boss_health_bar
└── scripts/
	├── systems/                         # player_movement, camera_system, health_bar_ui, autoloads
	├── entities/                        # dummy.gd, tharagon.gd, upgrade.gd
	├── player/                          # sword.gd, arrow.gd, shield.gd, magias
	└── ui/                              # conjuration_overlay.gd, spells_hud.gd, boss_health_bar.gd
```
