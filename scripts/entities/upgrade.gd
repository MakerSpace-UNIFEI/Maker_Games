## ============================================================================
## CLASSE / RECURSO: Upgrade
## ============================================================================
## RESPONSABILIDADE:
## Define a estrutura de dados e o catálogo para o Sistema de Upgrades do jogo:
## - MENTE: Magias de Voz (imediatas) e de Conjuração (rituais em câmera lenta).
##   Quantidade de slots equipáveis é baseada na variável `curses` (Maldições).
## - BRAÇOS: Equipamentos selecionáveis para cada braço (Espada, Escudo, Arco, Catalisador).
## - MELHORIAS: Alteram características do jogador sem ocupar slots de braço/mente,
##   consumindo `upgrade_points` (Pontos de Melhorias).
## ============================================================================
class_name Upgrade
extends Resource

enum Category {
	ARMS,    ## Equipamento para braços (Espada, Escudo, Arco, Catalisador)
	MIND,    ## Magias equipadas na Mente (Voz, Conjuração)
	PERK     ## Melhorias passivas que mudam status do jogador
}

enum ArmType {
	NONE,
	SWORD,          ## Espada (Ataque fraco Q, Ataque forte W)
	SHIELD,         ## Escudo (Cubo roxo, Defesa e Parry no E)
	BOW,            ## Arco (Ataque à distância no A)
	CONJURATION     ## Catalisador de magias de conjuração
}

enum SpellType {
	NONE,
	VOICE,          ## Magia de Voz (conjuração imediata no botão 1, com cooldown)
	CONJURATION     ## Magia de Conjuração (ativa com R, desacelera tempo e usa setas)
}

@export var id: String = ""
@export var name: String = ""
@export_multiline var description: String = ""
@export var category: Category = Category.ARMS

## Configuração específica para categoria ARMS
@export var arm_type: ArmType = ArmType.NONE

## Configuração específica para categoria MIND
@export var spell_type: SpellType = SpellType.NONE
@export var cooldown: float = 3.0
@export var arrow_sequence: Array[String] = []  ## Ex: ["UP", "DOWN", "UP", "DOWN"]

## Configuração específica para categoria PERK
@export var point_cost: int = 1
@export var stat_type: String = ""             ## Ex: "max_health", "speed"
@export var stat_value: float = 0.0


## Construtor utilitário
static func create(
	p_id: String,
	p_name: String,
	p_desc: String,
	p_cat: Category,
	p_arm: ArmType = ArmType.NONE,
	p_spell: SpellType = SpellType.NONE,
	p_cooldown: float = 0.0,
	p_seq: Array[String] = [],
	p_cost: int = 1,
	p_stat_type: String = "",
	p_stat_val: float = 0.0
) -> Upgrade:
	var up := Upgrade.new()
	up.id = p_id
	up.name = p_name
	up.description = p_desc
	up.category = p_cat
	up.arm_type = p_arm
	up.spell_type = p_spell
	up.cooldown = p_cooldown
	up.arrow_sequence = p_seq
	up.point_cost = p_cost
	up.stat_type = p_stat_type
	up.stat_value = p_stat_val
	return up


## Catálogo padrão com 1 exemplo de cada tipo pedido pelo usuário para testes
static func get_catalog() -> Dictionary:
	var catalog: Dictionary = {
		# BRAÇOS (Equipamentos)
		"sword": create(
			"sword",
			"Espada de Ferro",
			"Lâmina afiada para combate corpo a corpo. Ataque fraco [Q] e Ataque forte [W].",
			Category.ARMS,
			ArmType.SWORD
		),
		"shield": create(
			"shield",
			"Escudo Roxo",
			"Cubo de defesa mística. Segure [E] para bloquear dano ou solte no momento exato para dar Parry!",
			Category.ARMS,
			ArmType.SHIELD
		),
		"bow": create(
			"bow",
			"Arco de Caça",
			"Dispara flechas velozes à distância pressionando [A].",
			Category.ARMS,
			ArmType.BOW
		),
		"catalyst": create(
			"catalyst",
			"Catalisador Arcano",
			"Foco mágico para conjuração de magias complexas.",
			Category.ARMS,
			ArmType.CONJURATION
		),

		# MENTE (Magias baseadas em Maldições)
		"spell_voice_wind": create(
			"spell_voice_wind",
			"Voz do Vento",
			"Grito arcano imediato [1] que repele inimigos ao redor com onda de impacto.",
			Category.MIND,
			ArmType.NONE,
			SpellType.VOICE,
			4.0 # 4 segundos de recarga (Cowdown)
		),
		"spell_conjure_fire": create(
			"spell_conjure_fire",
			"Chama Ancestral",
			"Canalização rítmica [R]. Desacelera o tempo e requer a sequência: CIMA, BAIXO, CIMA, BAIXO.",
			Category.MIND,
			ArmType.NONE,
			SpellType.CONJURATION,
			6.0,
			["UP", "DOWN", "UP", "DOWN"]
		),

		# MELHORIAS (Passivas por Pontos de Melhoria)
		"perk_vitality": create(
			"perk_vitality",
			"Vitalidade Aumentada",
			"Aumenta a Vida Máxima do protagonista em +25 pontos.",
			Category.PERK,
			ArmType.NONE,
			SpellType.NONE,
			0.0,
			[],
			1,
			"max_health",
			25.0
		),
		"perk_swiftness": create(
			"perk_swiftness",
			"Passo Veloz",
			"Aumenta a Velocidade de corrida do protagonista em +60 px/s.",
			Category.PERK,
			ArmType.NONE,
			SpellType.NONE,
			0.0,
			[],
			1,
			"speed",
			60.0
		)
	}
	return catalog
