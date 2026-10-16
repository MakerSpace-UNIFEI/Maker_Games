# Maker Games 🎮

Projeto base de desenvolvimento de jogos em **Godot Engine 4 (GDScript)**, desenvolvido e mantido pelo **MakerSpace UNIFEI**.

---

## 📌 Visão Geral

- **Engine:** [Godot Engine 4.x](https://godotengine.org/download/) (versão padrão ou .NET)
- **Linguagem Principal:** GDScript (Godot 4 com tipagem estática)
- **Renderizador:** GL Compatibility (leve, alta compatibilidade, ideal para 2D e Pixel Art)
- **Resolução Base:** 1152 x 648 (Stretch mode: `canvas_items`)
- **Repositório:** [MakerSpace-UNIFEI/Maker_Games](https://github.com/MakerSpace-UNIFEI/Maker_Games.git)

---

## 🚀 Como Executar o Projeto

1. Baixe e instale o [Godot Engine 4](https://godotengine.org/download/).
2. Abra a Godot e clique no botão **Importar** (ou **Import**).
3. Selecione o arquivo `project.godot` deste repositório e confirme.
4. Pressione **F5** (ou o botão de Play no canto superior direito) para rodar o projeto.

Não é necessária nenhuma instalação adicional de compiladores ou SDKs externos.

---

## 📂 Estrutura de Pastas

```text
Maker_Games/
├── .gitattributes          # Normalização de finais de linha e binários Git
├── .gitignore              # Ignora .godot/, builds e arquivos temporários
├── project.godot           # Configuração principal da Godot
├── icon.svg                # Ícone padrão do projeto
├── README.md               # Documentação principal
│
├── assets/                 # Recursos brutos de mídia
│   ├── audio/
│   │   ├── music/          # Trilhas sonoras (.ogg / .wav)
│   │   └── sfx/            # Efeitos sonoros
│   ├── fonts/              # Tipografias (.ttf / .otf)
│   └── sprites/            # Texturas, atlas e sprites 2D
│
├── scenes/                 # Cenas do jogo (.tscn)
│   ├── entities/           # Personagens, inimigos, projéteis
│   ├── levels/             # Fases e mapas
│   ├── ui/                 # Telas, menus e interfaces
│   └── main.tscn           # Cena inicial do jogo
│
├── scripts/                # Código-fonte GDScript (.gd)
│   ├── autoload/           # Singletons e gerenciadores globais
│   │   └── game_manager.gd # Gerenciador global de estado e pausas
│   ├── components/         # Componentes reutilizáveis (Hitbox, Movimento, etc.)
│   └── main.gd             # Script da cena principal
│
└── resources/              # Recursos customizados (.tres)
```

---

## 🛠️ Padrões e Convenções em GDScript

Adotamos o [Guia de Estilo Oficial da Godot](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html):

1. **Tipagem Estática:**
   - Sempre que possível, utilize tipagem estática para melhor performance e autocompletion:
     ```gdscript
     @export var speed: float = 200.0
     var current_health: int = 100

     func take_damage(amount: int) -> void:
         current_health -= amount
     ```

2. **Sinais (Signals):**
   - Nomeie sinais no passado ou como eventos (`snake_case`):
     ```gdscript
     signal player_died(remaining_lives: int)
     signal score_updated(new_score: int)

     # Emitindo o sinal:
     player_died.emit(0)
     ```

3. **Singletons (Autoload):**
   - O script [game_manager.gd](scripts/autoload/game_manager.gd) está registrado no `project.godot` como Autoload global `GameManager`.
   - Pode ser chamado de qualquer lugar do código diretamente:
     ```gdscript
     GameManager.set_paused(true)
     ```

4. **Nomenclatura:**
   - **Arquivos e pastas:** `snake_case` (`player_controller.gd`, `main_menu.tscn`).
   - **Classes e Nós:** `PascalCase` (`class_name Player`).
   - **Variáveis e Funções:** `snake_case` (`move_speed`, `get_health()`).
   - **Constantes:** `CONSTANT_CASE` (`MAX_SPEED`).

---

## 👥 Fluxo de Trabalho (Git)

1. Mantenha a branch `main` sempre estável.
2. Crie branches para novas funcionalidades ou mecânicas:
   ```bash
   git checkout -b feature/nome-da-feature
   ```
3. Realize commits descritivos:
   ```bash
   git commit -m "feat: adiciona movimentacao do jogador"
   ```
