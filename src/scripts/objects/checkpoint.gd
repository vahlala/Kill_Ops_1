class_name Checkpoint
extends Area2D
## Balise de point de contrôle : en la touchant, le joueur enregistre sa position.
## S'il meurt ensuite, le niveau recommence ici au lieu du tout début
## (indispensable avec des niveaux de 5 minutes).

var _active: bool = false

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# Déjà validée avant une mort ? Elle reste verte au rechargement du niveau.
	_active = GameState.has_checkpoint() and GameState.checkpoint.distance_to(global_position) < 1.0
	sprite.frame = 1 if _active else 0


func _on_body_entered(body: Node2D) -> void:
	if _active or not body is Player:
		return
	_active = true
	sprite.frame = 1
	Audio.play_sfx("ramassage", 0.0)
	GameState.set_checkpoint(global_position)
