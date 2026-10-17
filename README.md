# Maker Games 🎮

Projeto de desenvolvimento de jogos em **Godot Engine 4 (GDScript)** utilizando **Arquitetura Orientada a Sistemas**, desenvolvido e mantido pelo **MakerSpace UNIFEI**.

---

## 📌 Visão Geral

- **Engine:** [Godot Engine 4.x](https://godotengine.org/download/)
- **Linguagem Principal:** GDScript 2.0 (com tipagem estática e código 100% documentado)
- **Arquitetura:** Orientada a Sistemas (Sistemas Globais em Autoload + Sistemas Modulares via `BaseSystem` + Comunicação via `EventBus`)
- **Renderizador:** GL Compatibility (2D / Pixel Art)
- **Resolução Base:** 1152 x 648 (`canvas_items`)
- **Repositório:** [MakerSpace-UNIFEI/Maker_Games](https://github.com/MakerSpace-UNIFEI/Maker_Games.git)

---

## 🏗️ Arquitetura de Software (Sistemas)

Todo o código do projeto é separado em **Sistemas** independentes que se comunicam de forma limpa e previsível:

1. **Sistemas Globais (Singletons / Autoload):**
   - **`EventBus`** (`scripts/systems/event_bus.gd`): Barramento central de sinais (*Signals*). Permite que qualquer sistema avise os demais sobre eventos do jogo sem acoplamento direto.
   - **`GameManager`** (`scripts/systems/game_manager.gd`): Controla o estado macro do jogo (`MENU`, `PLAYING`, `PAUSED`, `GAME_OVER`) e os dados globais da sessão (como pontuação).
   - **`SceneSystem`** (`scripts/systems/scene_system.gd`): Gerencia a transição e recarregamento seguro de cenas e fases.
   - **`AudioSystem`** (`scripts/systems/audio_system.gd`): Gerencia a reprodução de música de fundo (BGM) e pool de efeitos sonoros (SFX).

2. **Sistemas Modulares de Cena / Entidade (`BaseSystem`):**
   - **`BaseSystem`** (`scripts/systems/base_system.gd`): Classe base para todos os sistemas anexados a cenas ou entidades. Fornece controle padronizado de ativação (`is_active`), referência à entidade dona (`owner_entity`) e ciclo de vida.
   - **`CameraSystem`** (`scripts/systems/camera_system.gd`): Sistema que define e controla a **Câmera Principal (`Camera2D`)** da Viewport (`enabled = true` e `make_current()`), gerenciando acompanhamento suave de alvo (`follow_target`) e zoom via `EventBus`.

### Fluxo de Comunicação entre Sistemas

```mermaid
flowchart LR
    Main["Main / Entidades"] -->|"Chama métodos"| GM["GameManager"]
    Main -->|"Ativa câmera"| CS["CameraSystem"]
    Main -->|"Troca fase"| SS["SceneSystem"]
    Main -->|"Toca som"| AS["AudioSystem"]
    GM -->|"Emite sinais"| EB["EventBus"]
    SS -->|"Emite sinais"| EB
    Base["Sistemas Modulares (BaseSystem)"] -->|"Emite / Escuta"| EB
    EB -->|"Notifica alvo/zoom"| CS
    EB -->|"Notifica eventos"| Main
    EB -->|"Notifica eventos"| Base
```

---

## 📊 Diagrama de Classes UML

> [!IMPORTANT]
> Este diagrama UML documenta todas as classes e sistemas do projeto. Sempre que um novo sistema ou classe for criado, atualize esta seção para manter a referência da equipe sincronizada.

```mermaid
classDiagram
    direction TB

    class Node {
        <<Godot>>
    }

    class Node2D {
        <<Godot>>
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
        +bool use_smoothing
        +float smoothing_speed
        +Vector2 default_zoom
        #_on_system_ready() void
        +physics_process_system(delta: float) void
        +make_main_camera(target_camera: Camera2D) void
        +set_follow_target(new_target: Node2D) void
        +set_camera_zoom(new_zoom: Vector2) void
        -_find_camera_in_scene() Camera2D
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

    GameManager ..> EventBus : emite sinais
    SceneSystem ..> EventBus : emite sinais
    CameraSystem ..> EventBus : escuta alvo/zoom
    Main --> CameraSystem : inicializa câmera principal
    Main ..> EventBus : escuta sinais
    Main ..> GameManager : controla fluxo
    BaseSystem ..> EventBus : comunica eventos
```

---

## 🔍 Guia Rápido: Onde Modificar Cada Coisa

Todos os scripts do projeto possuem marcações `# [ONDE MODIFICAR]` nos pontos exatos preparados para expansão:

| O que você precisa fazer? | Arquivo | Onde modificar no código |
| :--- | :--- | :--- |
| **Configurar a Câmera Principal** (alvo, zoom, suavização) | [`scripts/systems/camera_system.gd`](scripts/systems/camera_system.gd) | Ajuste `@export` no Inspector ou edite `make_main_camera()` / `physics_process_system()`. |
| **Criar um novo sinal global** (ex: item coletado, boss derrotado) | [`scripts/systems/event_bus.gd`](scripts/systems/event_bus.gd) | Adicione `signal nome_do_sinal` na seção correspondente ao sistema. |
| **Adicionar estados do jogo** (ex: `SHOP`, `CUTSCENE`) ou dados globais | [`scripts/systems/game_manager.gd`](scripts/systems/game_manager.gd) | Edite o `enum GameState` ou a seção `VARIÁVEIS DE ESTADO E DADOS GLOBAIS`. |
| **Cadastrar uma nova fase/cena** ou colocar efeito de transição (Fade) | [`scripts/systems/scene_system.gd`](scripts/systems/scene_system.gd) | Adicione a constante em `CAMINHOS DE CENAS REGISTRADAS` ou edite `_deferred_change_scene()`. |
| **Tocar músicas/SFX ou alterar canais de áudio** | [`scripts/systems/audio_system.gd`](scripts/systems/audio_system.gd) | Ajuste `MAX_SFX_PLAYERS`, `MUSIC_BUS`/`SFX_BUS` ou chame `play_music()` / `play_sfx()`. |
| **Criar um novo Sistema para Jogador/Inimigo** (ex: Vida, Movimento, Ataque) | [`scripts/systems/base_system.gd`](scripts/systems/base_system.gd) | Crie um novo script em `scripts/systems/` com `extends BaseSystem` e sobrescreva `_on_system_ready()` e `physics_process_system(delta)`. |
| **Alterar o comportamento inicial ou tecla de Pause** | [`scripts/main.gd`](scripts/main.gd) | Edite `_ready()` ou `_unhandled_input()` na cena principal. |

---

## 📂 Estrutura de Pastas

```text
Maker_Games/
├── .gitattributes              # Normalização de finais de linha e binários Git
├── .gitignore                  # Ignora .godot/, builds e arquivos temporários
├── project.godot               # Configuração principal da Godot e Autoloads
├── icon.svg                    # Ícone padrão do projeto
├── README.md                   # Documentação de arquitetura e UML
│
├── assets/                     # Recursos brutos de mídia
│   ├── audio/
│   │   ├── music/              # Trilhas sonoras (.ogg / .wav)
│   │   └── sfx/                # Efeitos sonoros
│   ├── fonts/                  # Tipografias (.ttf / .otf)
│   └── sprites/                # Texturas, atlas e sprites 2D
│
├── scenes/                     # Cenas do jogo (.tscn)
│   ├── entities/               # Personagens, inimigos, objetos interativos
│   ├── levels/                 # Fases e mapas
│   ├── ui/                     # Telas, menus e HUD
│   └── main.tscn               # Cena raiz do jogo (com Camera2D e CameraSystem)
│
├── scripts/                    # Código-fonte GDScript (.gd)
│   ├── systems/                # Todos os Sistemas do jogo (Globais e Modulares)
│   │   ├── event_bus.gd        # Sistema de comunicação por sinais (Autoload)
│   │   ├── game_manager.gd     # Sistema de estado da partida (Autoload)
│   │   ├── scene_system.gd     # Sistema de troca de cenas (Autoload)
│   │   ├── audio_system.gd     # Sistema de música e SFX (Autoload)
│   │   ├── base_system.gd      # Classe base para sistemas de entidades
│   │   └── camera_system.gd    # Sistema controlador da Câmera Principal 2D
│   └── main.gd                 # Controlador da cena raiz
│
└── resources/                  # Recursos customizados (.tres)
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
   - Todas as variáveis, parâmetros e retornos de função devem declarar seus tipos (`var speed: float = 200.0`, `func take_damage(amount: int) -> void:`).
