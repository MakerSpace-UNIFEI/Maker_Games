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
| **Espaço** / Botão A | Pular | Pulo variável (segure para pular mais alto) |
| **Seta `↓`** (no chão) | Descer plataforma | Atravessa plataformas *One-Way* (Camada 2) |
| **`Shift`** | Dash | Impulso rápido na direção do movimento com parada instantânea |
| **`Q`** / Mouse Esquerdo | Ataque Fraco | Golpe rápido com a espada (10 de dano) |
| **`W`** | Ataque Forte | Golpe pesado com a espada (25 de dano, mais lento) |
| **`E`** | Defesa / Parry / Interagir | Levanta o Escudo Roxo (60% menos dano; **Parry** nos primeiros `0.2s` nega 100% do dano). Perto de NPCs/Barraca, interage |
| **`A`** / Mouse Direito | Arco e Flecha | Dispara flecha à distância |
| **`1`** | Magia de Voz | Conjuração imediata em área (`VoiceBlast`) com recarga (*Cooldown*) |
| **`R`** | Magia de Conjuração | Ativa câmera lenta (`ConjurationOverlay`). Se equipada na Mente, exibe a sequência (`↑` `↓` `↑` `↓`) para disparar `ConjurationProjectile` |
| **`ESC`** | Fechar / Cancelar | Fecha o menu de equipamentos ou cancela o ritual de conjuração |

---

## ⚔️ Sistema de Upgrades (`scripts/entities/upgrade.gd`)

Os upgrades podem ser configurados interagindo com a **Barraca** (`[E]`) na Catedral, que abre o **Menu de Equipamentos** (`EquipmentMenu`):

1. **Braços (Equipamentos):** 2 slots (Braço Esquerdo e Braço Direito). Opções: *Espada de Ferro*, *Escudo Roxo*, *Arco de Caça* e *Catalisador Arcano*.
2. **Mente (Magias):** Quantidade de slots definida pela variável **`curses`** (Maldições, inicia em `1`).
   - *Voz do Vento* (`[1]`): Magia de voz imediata com cooldown exibido na `SpellsHUD` (canto inferior da tela).
   - *Chama Ancestral* (`[R]`): Magia de conjuração em câmera lenta com código de setas (`Cima, Baixo, Cima, Baixo`).
3. **Melhorias (Passivas):** Compradas com **`upgrade_points`** (Pontos de Melhorias, inicia em `0`) sem ocupar slots, aumentando atributos como Vida Máxima (*Vitalidade Aumentada*) e Velocidade (*Passo Veloz*).

---

## 🗺️ Fluxo de Cenas

1. **Menu Principal (`scenes/mainmenu.tscn`):** Tela inicial com controle de volume e reprodução da cutscene (`assets/cutscene.ogv`) antes de iniciar o jogo.
2. **Catedral (`scenes/catedral.tscn`):**
   - **Caytil (`scenes/caytil.gd`):** Inicia o diálogo `startrun` automaticamente após o Fade-In e permite interação posterior (`firstcaytil`) com `E`.
   - **Sylvia (`scenes/sylvia.gd`):** NPC interativa com diálogo `firstsylvia` ao apertar `E`.
   - **Barraca (`scenes/barraca.gd`):** Abre o menu de equipamentos e upgrades (`scenes/ui/equipment_menu.tscn`).
   - **Portal (`scenes/objects/teleport_block.tscn`):** Teleporta o jogador para a cena principal (`main.tscn`).
3. **Cena Principal / Floresta (`scenes/main.tscn`):** Fase de plataforma e combate com `CharacterBody2D` (`PlayerMovement`), `TileMap` (blocos sólidos na Camada 1 e plataformas *One-Way* na Camada 2), `CameraSystem` e `HealthBarUI` (sem a NPC Sylvia).

---

## 🏗️ Arquitetura de Sistemas

### Autoloads (Singletons Globais)
- **`Dialogic`**: Gerencia timelines e caixas de diálogo.
- **`EventBus` (`scripts/systems/event_bus.gd`)**: Barramento de sinais globais (vida, combate, câmera, cenas).
- **`GameManager` (`scripts/systems/game_manager.gd`)**: Estado global da partida (`MENU`, `PLAYING`, `PAUSED`, `GAME_OVER`).
- **`SceneSystem` (`scripts/systems/scene_system.gd`)**: Transição entre cenas com efeito de Fade-In / Fade-Out.
- **`AudioSystem` (`scripts/systems/audio_system.gd`)**: Reprodução de música (BGM) e efeitos sonoros (SFX).

### Diagrama Simplificado

```mermaid
flowchart TD
	MM["MainMenu (mainmenu.tscn)"] -->|"Cutscene + Fade"| CAT["Catedral (catedral.tscn)"]
	CAT -->|"TeleportBlock"| MAIN["Fase Principal (main.tscn)"]
	
	subgraph Catedral
		CAT --> CAY["Caytil (NPC)"]
		CAT --> SYL["Sylvia (NPC)"]
		CAT --> BAR["Barraca -> EquipmentMenu"]
	end

	subgraph Protagonista ["PlayerMovement (CharacterBody2D)"]
		PM["Status, Física, Dash e Upgrades"]
		PM --> SW["Sword (Q: Fraco / W: Forte)"]
		PM --> SH["PlayerShield (E: Defesa / Parry)"]
		PM --> AR["Arrow (A: Arco)"]
		PM --> SP["Magias (1: Voz / R: Conjuração)"]
	end

	PM <-->|"Sinais"| EB["EventBus"]
	EB --> HUD["HealthBarUI & SpellsHUD"]
	EB --> CAM["CameraSystem"]
```

---

## 🔍 Onde Modificar Cada Coisa

| O que modificar | Arquivo | Localização |
| :--- | :--- | :--- |
| **Vida, Velocidade e Pulo do Player** | [`scripts/systems/player_movement.gd`](scripts/systems/player_movement.gd) | `@export_group("Status do Protagonista")` |
| **Maldições (`curses`) e Pontos (`upgrade_points`)** | [`scripts/systems/player_movement.gd`](scripts/systems/player_movement.gd) | `@export_group("Sistema de Upgrades")` |
| **Parry, Defesa e Dash** | [`scripts/systems/player_movement.gd`](scripts/systems/player_movement.gd) | `@export_group("Defesa e Parry")` e `@export_group("Dash")` |
| **Catálogo de Armas, Magias e Melhorias** | [`scripts/entities/upgrade.gd`](scripts/entities/upgrade.gd) | Função `Upgrade.get_catalog()` |
| **Dano e Velocidade da Espada / Flecha** | [`scripts/player/sword.gd`](scripts/player/sword.gd) / [`scripts/player/arrow.gd`](scripts/player/arrow.gd) | Variáveis `@export` no topo dos scripts |
| **Menu de Equipamentos (Barraca)** | [`scenes/ui/equipment_menu.gd`](scenes/ui/equipment_menu.gd) | Lógica de seleção de Braços, Mente e Melhorias |
| **Diálogos de Caytil e Sylvia** | [`resources/dialogues/timelines/`](resources/dialogues/timelines/) | Arquivos `startrun.dtl`, `firstcaytil.dtl` e `firstsylvia.dtl` |
| **Barra de Vida e HUD de Magias** | [`scripts/systems/health_bar_ui.gd`](scripts/systems/health_bar_ui.gd) / [`scripts/ui/spells_hud.gd`](scripts/ui/spells_hud.gd) | Atualização visual de HP e slots de magia |

---

## 📂 Estrutura de Pastas

```text
Maker_Games/
├── project.godot                        # Configuração principal, Autoloads e InputMap
├── addons/                              # Plugins (dialogic, pixel_pen, pixelmaker)
├── assets/                              # Sprites, áudio, fontes e cutscene.ogv
├── resources/dialogues/                 # Personagens (.dch) e timelines (.dtl) do Dialogic
├── scenes/
│   ├── mainmenu.tscn / mainmenu.gd      # Menu inicial e cutscene
│   ├── catedral.tscn                    # Hub da Catedral (Caytil, Sylvia, Barraca, Portal)
│   ├── main.tscn                        # Cenário principal de jogo (Player, TileMap, HUD)
│   ├── barraca.gd                       # Interação com a barraca de equipamentos
│   ├── caytil.gd / sylvia.gd            # Scripts dos NPCs da Catedral
│   ├── entities/sylvia.tscn             # Cena base de NPC
│   ├── objects/teleport_block.tscn      # Portal de transição entre fases
│   ├── player/                          # Cenas de combate (sword, shield, arrow, magias)
│   └── ui/                              # Interfaces (equipment_menu, spells_hud, conjuration_overlay)
└── scripts/
    ├── main.gd                          # Controlador da cena main.tscn
    ├── teleport_block.gd                # Lógica do portal de teletransporte
    ├── entities/upgrade.gd              # Classe e catálogo de Upgrades
    ├── player/                          # Lógica de espada, escudo, flecha e magias
    ├── systems/                         # Sistemas principais (player_movement, camera, health_bar, autoloads)
    └── ui/                              # Scripts de HUD de magias e ritual de conjuração
```
