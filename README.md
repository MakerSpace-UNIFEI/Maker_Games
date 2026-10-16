# Maker Games 🎮

Projeto base de desenvolvimento de jogos em **Godot Engine 4 (C# / .NET)**, desenvolvido e mantido pelo **MakerSpace UNIFEI**.

---

## 📌 Visão Geral

- **Engine:** [Godot Engine 4.7+ (Versão .NET / Mono)](https://godotengine.org/download/)
- **Linguagem Principal:** C# (`.NET 8.0` / C# 12)
- **Renderizador:** GL Compatibility (leve, alta compatibilidade, ideal para 2D e Pixel Art)
- **Resolução Base:** 1152 x 648 (Stretch mode: `canvas_items`)
- **Repositório:** [MakerSpace-UNIFEI/Maker_Games](https://github.com/MakerSpace-UNIFEI/Maker_Games.git)

---

## 🚀 Pré-requisitos & Instalação

Para abrir e compilar o projeto em C#, você precisará de:

1. **Godot Engine .NET / Mono Edition (4.7+)**
   - Baixe a versão com suporte a C# (rotulada como `.NET` ou `mono`).
2. **.NET SDK (.NET 8.0 ou superior)**
   - O Godot Mono requer o SDK do .NET instalado no sistema para compilar os scripts C#.
   - Se ainda não tiver o SDK instalado, faça o download em [dotnet.microsoft.com/download](https://dotnet.microsoft.com/download/dotnet/8.0).
3. **Editor de Código / IDE Recomendado**
   - **VS Code** com as extensões:
     - *C# Dev Kit* (Microsoft)
     - *C# Tools for Godot* (ignas-s)
     - *Godot Tools* (geequlim)
   - Ou **JetBrains Rider** / **Visual Studio 2022**.

---

## 📂 Estrutura de Pastas

```text
Maker_Games/
├── .gitattributes          # Normalização de finais de linha e binários Git
├── .gitignore              # Ignora .godot/, builds, bin/ e obj/ do .NET
├── GameJam.csproj          # Projeto C# (.NET 8.0 com Godot.NET.Sdk)
├── GameJam.sln             # Solução do Visual Studio / IDE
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
├── scripts/                # Código-fonte C# (.cs)
│   ├── autoload/           # Singletons e gerenciadores globais
│   │   └── GameManager.cs  # Gerenciador global de estado e pausas
│   ├── components/         # Componentes reutilizáveis (Hitbox, Movement, etc.)
│   └── Main.cs             # Script da cena principal
│
└── resources/              # Recursos customizados (.tres)
```

---

## 🛠️ Padrões e Convenções em C#

1. **Classes Parciais (`partial`):**
   - No Godot 4 com C#, classes que herdam de nós Godot **devem** ser declaradas como `partial` para que os *Source Generators* do Godot funcionem:
     ```csharp
     using Godot;

     namespace GameJam;

     public partial class Player : CharacterBody2D
     {
         [Export] public float Speed { get; set; } = 200.0f;
     }
     ```

2. **Signals (Sinais):**
   - Declare usando o atributo `[Signal]` e convenção de sufixo `EventHandler`:
     ```csharp
     [Signal]
     public delegate void PlayerDiedEventHandler(int remainingLives);

     // Emitindo:
     EmitSignal(SignalName.PlayerDied, 0);
     ```

3. **Singletons (Autoload):**
   - O [GameManager.cs](scripts/autoload/GameManager.cs) está configurado no `project.godot` como Autoload global `GameManager`.
   - Pode ser acessado tipado via `GameManager.Instance`.

4. **Nomenclatura:**
   - **Arquivos e Classes:** `PascalCase` (`PlayerController.cs`).
   - **Métodos e Propriedades:** `PascalCase` (`TakeDamage()`, `Health`).
   - **Campos privados:** `_camelCase` (`_currentSpeed`).

---

## 👥 Fluxo de Trabalho (Git)

1. Mantenha a branch `main` sempre estável.
2. Crie branches para novas funcionalidades ou mecânicas:
   ```bash
   git checkout -b feature/nome-da-feature
   ```
3. Realize commits descritivos:
   ```bash
   git commit -m "feat: adiciona movimentacao do jogador em C#"
   ```
