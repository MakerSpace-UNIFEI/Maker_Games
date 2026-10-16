## ============================================================================
## CLASSE BASE: BaseSystem (Classe Base para Sistemas Modulares)
## ============================================================================
## RESPONSABILIDADE:
## Serve como contrato/molde para todos os Sistemas acoplados a entidades ou
## cenas (ex: HealthSystem, MovementSystem, CombatSystem, InventorySystem).
## Padroniza como um sistema é ativado, desativado e inicializado.
##
## COMO USAR:
## - Crie um novo script de sistema herdando de `BaseSystem`:
##     class_name HealthSystem
##     extends BaseSystem
## - Sobrescreva os métodos `_on_system_ready()` e `process_system(delta)`.
## ============================================================================
class_name BaseSystem
extends Node


# =============================================================================
# SINAIS DO SISTEMA BASE
# =============================================================================

## Emitido quando o sistema é ativado ou desativado.
signal system_active_changed(is_active: bool)


# =============================================================================
# PROPRIEDADES EXPORTADAS (Inspector da Godot)
# [ONDE MODIFICAR]: Ajuste no Inspector se o sistema começa ativo ou não.
# =============================================================================

## Define se este sistema está ativo e deve executar sua lógica.
@export var is_active: bool = true:
	set(value):
		is_active = value
		set_process(is_active)
		set_physics_process(is_active)
		system_active_changed.emit(is_active)


# =============================================================================
# REFERÊNCIAS COMUNS
# =============================================================================

## Referência para a entidade dona deste sistema (geralmente o nó pai).
var owner_entity: Node = null


# =============================================================================
# CICLO DE VIDA (Godot)
# =============================================================================
func _ready() -> void:
	owner_entity = get_parent()
	set_process(is_active)
	set_physics_process(is_active)
	_on_system_ready()


func _process(delta: float) -> void:
	if not is_active:
		return
	process_system(delta)


func _physics_process(delta: float) -> void:
	if not is_active:
		return
	physics_process_system(delta)


# =============================================================================
# MÉTODOS VIRTUAIS PARA CLASSES FILHAS SOBRESCREVEREM
# [ONDE MODIFICAR]: Ao criar um novo Sistema filho, implemente estas funções
# ao invés de sobrescrever `_ready()`, `_process()` ou `_physics_process()`.
# =============================================================================

## Chamado automaticamente quando o sistema está pronto na cena.
func _on_system_ready() -> void:
	pass


## Atualização por frame visual (sobrescrever nos sistemas filhos se necessário).
func process_system(_delta: float) -> void:
	pass


## Atualização por frame de física (sobrescrever nos sistemas filhos se necessário).
func physics_process_system(_delta: float) -> void:
	pass
