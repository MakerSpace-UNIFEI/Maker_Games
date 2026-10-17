## ============================================================================
## SISTEMA: EventBus (Barramento de Eventos Global)
## ============================================================================
## RESPONSABILIDADE:
## Centraliza todos os sinais (signals) globais do jogo para permitir que
## diferentes Sistemas (UI, Áudio, Gameplay, Cenas) se comuniquem livremente
## sem dependerem diretamente uns dos outros (baixo acoplamento).
##
## COMO USAR:
## - Para emitir um evento de qualquer sistema:
##     EventBus.game_state_changed.emit( novo_estado )
## - Para escutar um evento em qualquer sistema (no _ready):
##     EventBus.game_state_changed.connect(_on_game_state_changed)
## ============================================================================
extends Node


# =============================================================================
# SINAIS DO FLUXO DE JOGO (GameManager)
# [ONDE MODIFICAR]: Adicione novos sinais de ciclo de vida da partida aqui.
# =============================================================================

## Emitido quando o jogo inicia uma nova partida.
signal game_started

## Emitido quando o estado de pausa muda (true = pausado, false = rodando).
signal game_paused(is_paused: bool)

## Emitido quando o jogo termina (vitória ou derrota).
signal game_over(is_victory: bool)

## Emitido sempre que a pontuação global do jogador é alterada.
signal score_changed(new_score: int)


# =============================================================================
# SINAIS DO SISTEMA DE CENAS (SceneSystem)
# [ONDE MODIFICAR]: Adicione sinais de transição, loading ou troca de fases aqui.
# =============================================================================

## Emitido antes de iniciar a troca para uma nova cena.
signal scene_change_started(target_scene_path: String)

## Emitido após a nova cena ter sido carregada com sucesso.
signal scene_change_completed(current_scene_path: String)


# =============================================================================
# SINAIS DE ENTIDADES E COMBATE
# [ONDE MODIFICAR]: Adicione sinais de jogador, inimigos, itens e câmera aqui.
# =============================================================================

## Emitido quando a vida de uma entidade muda (ex: atualizar barra de vida na UI).
signal entity_health_changed(entity: Node, current_health: int, max_health: int)

## Emitido quando uma entidade morre.
signal entity_died(entity: Node)


# =============================================================================
# SINAIS DO SISTEMA DE CÂMERA (CameraSystem)
# [ONDE MODIFICAR]: Adicione sinais de efeitos de câmera (shake, zoom, alvo) aqui.
# =============================================================================

## Emitido para solicitar que a câmera principal passe a seguir um novo alvo 2D.
signal camera_target_changed(new_target: Node2D)

## Emitido para alterar o nível de zoom da câmera principal.
signal camera_zoom_changed(new_zoom: Vector2)


# =============================================================================
# SINAIS DO SISTEMA DE MOVIMENTO DO JOGADOR (PlayerMovement)
# [ONDE MODIFICAR]: Adicione sinais de movimento (dash, pulo duplo, pouso) aqui.
# =============================================================================

## Emitido quando o jogador se move (útil para UI, câmera ou efeitos de passos).
signal player_moved(player: CharacterBody2D, velocity: Vector2)

## Emitido no instante em que o jogador realiza um pulo (útil para SFX no AudioSystem).
signal player_jumped(player: CharacterBody2D)

## Emitido quando o jogador recebe o impulso de assistência ao subir no bloco cubo (one-way).
signal player_platform_boosted(player: CharacterBody2D)

## Emitido quando o protagonista recebe dano.
signal player_damaged(player: CharacterBody2D, amount: int, current_health: int)

## Emitido quando o protagonista recupera vida.
signal player_healed(player: CharacterBody2D, amount: int, current_health: int)

## Emitido quando os status do protagonista (vida máxima, velocidade ou altura do pulo) mudam.
signal player_stats_changed(player: CharacterBody2D)


