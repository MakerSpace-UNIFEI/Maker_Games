## ============================================================================
## SISTEMA: AudioSystem (Sistema de Gerenciamento de Áudio)
## ============================================================================
## RESPONSABILIDADE:
## Centraliza a reprodução de músicas de fundo (BGM) e efeitos sonoros (SFX).
## Cria dinamicamente os tocadores de áudio para que qualquer sistema possa
## tocar sons sem precisar configurar nós AudioStreamPlayer manualmente.
##
## COMO USAR:
## - Para tocar uma música de fundo:
##     AudioSystem.play_music(preload("res://assets/audio/music/tema.ogg"))
## - Para tocar um efeito sonoro:
##     AudioSystem.play_sfx(preload("res://assets/audio/sfx/pulo.wav"))
## ============================================================================
extends Node


# =============================================================================
# CONFIGURAÇÕES DO SISTEMA DE ÁUDIO
# [ONDE MODIFICAR]: Altere a quantidade máxima de efeitos sonoros simultâneos
# ou os nomes dos Buses de áudio caso crie mixagens customizadas na Godot.
# =============================================================================
const MAX_SFX_PLAYERS: int = 8
const MUSIC_BUS: StringName = &"Master"
const SFX_BUS: StringName = &"Master"


# =============================================================================
# ESTADO E NÓS INTERNOS
# =============================================================================

## Tocador dedicado à música de fundo atual.
var _music_player: AudioStreamPlayer

## Lista (Pool) de tocadores de efeitos sonoros para evitar cortes de som.
var _sfx_players: Array[AudioStreamPlayer] = []

## Volume atual da música em escala linear (0.0 a 1.0).
var music_volume: float = 1.0

## Volume atual dos efeitos sonoros em escala linear (0.0 a 1.0).
var sfx_volume: float = 1.0


# =============================================================================
# CICLO DE VIDA (Godot)
# =============================================================================
func _ready() -> void:
	# Permite que a música continue tocando mesmo durante o menu de pausa.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_audio_players()


## Cria os nós AudioStreamPlayer internos para música e pool de efeitos sonoros.
func _setup_audio_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = MUSIC_BUS
	add_child(_music_player)

	for i in range(MAX_SFX_PLAYERS):
		var sfx_player := AudioStreamPlayer.new()
		sfx_player.name = "SFXPlayer_%d" % i
		sfx_player.bus = SFX_BUS
		add_child(sfx_player)
		_sfx_players.append(sfx_player)


# =============================================================================
# MÉTODOS DE REPRODUÇÃO DE MÚSICA (BGM)
# [ONDE MODIFICAR]: Adicione efeitos de crossfade de música aqui se desejar.
# =============================================================================

## Toca uma música de fundo. Se já estiver tocando a mesma música, nada faz.
func play_music(stream: AudioStream, volume_db: float = 0.0) -> void:
	if stream == null:
		return
	if _music_player.stream == stream and _music_player.playing:
		return

	_music_player.stream = stream
	_music_player.volume_db = volume_db
	_music_player.play()


## Para a reprodução da música de fundo atual.
func stop_music() -> void:
	_music_player.stop()


# =============================================================================
# MÉTODOS DE REPRODUÇÃO DE EFEITOS SONOROS (SFX)
# [ONDE MODIFICAR]: Ajuste variação de pitch (tom) ou som posicional 2D aqui.
# =============================================================================

## Reproduz um efeito sonoro usando o primeiro canal livre do pool.
func play_sfx(stream: AudioStream, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void:
	if stream == null:
		return

	for player in _sfx_players:
		if not player.playing:
			player.stream = stream
			player.pitch_scale = pitch_scale
			player.volume_db = volume_db
			player.play()
			return

	# Se todos estiverem ocupados, reutiliza o primeiro da fila
	var fallback_player: AudioStreamPlayer = _sfx_players[0]
	fallback_player.stream = stream
	fallback_player.pitch_scale = pitch_scale
	fallback_player.volume_db = volume_db
	fallback_player.play()
