class_name Scarabee
extends GenericCharacter
## Mini-boss des niveaux 1 et 2 : le scarabée blindé, un robot lourd.
## Machine à états : Sleep -> Advance <-> (Charge | Fire) -> Dead.
##   Advance : marche vers le joueur, puis choisit une attaque selon la distance ;
##   Charge  : s'arrête, ses réacteurs chauffent (on le voit venir), puis fonce ;
##   Fire    : crache une salve de boules de plasma en cloche.
## Sous la moitié de ses PV, il enrage : plus rapide, attaques plus fréquentes.

signal fight_started

@export var boss_name: String = "SCARABÉE BLINDÉ"
@export var plasma_scene: PackedScene
@export var arena: Rect2 = Rect2(0, 96, 544, 288)   # zone de combat (placée par le générateur de niveaux)

@export_group("Déplacement")
@export var walk_speed: float = 40.0
@export var charge_speed: float = 190.0

@export_group("Combat")
@export var contact_damage: int = 20
@export var attack_delay: float = 2.2          # temps de marche entre deux attaques
@export var plasma_count: int = 3
@export var plasma_speed: float = 150.0
@export var score_value: int = 2500

var time: float = 0.0
var _flash_timer: float = 0.0
var _arena_wall: StaticBody2D

@onready var state_machine: StateMachine = $StateMachine
@onready var mouth: Marker2D = $Mouth
@onready var hitbox: Area2D = $Hitbox


func _ready() -> void:
	super()
	add_to_group("Boss")
	set_facing(-1)
	play_animation("Idle")


func _physics_process(delta: float) -> void:
	time += delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			set_flash(false)
	if is_dead:
		return
	for body in hitbox.get_overlapping_bodies():
		if body is Player:
			var side := signf(body.global_position.x - global_position.x)
			body.take_damage(contact_damage, Vector2(160.0 * (side if side != 0.0 else facing), -140.0))


func get_player() -> Player:
	return get_tree().get_first_node_in_group("Player") as Player


## Enragé sous la moitié de ses PV.
func is_enraged() -> bool:
	return hp * 2 <= max_hp


func rage_factor() -> float:
	return 1.4 if is_enraged() else 1.0


func face_player() -> void:
	var player := get_player()
	if player:
		set_facing(signf(player.global_position.x - global_position.x))


func move(speed: float, delta: float) -> void:
	velocity.x = speed * facing
	apply_gravity(delta)
	move_and_slide()


func set_facing(direction: float) -> void:
	super(direction)
	mouth.position.x = absf(mouth.position.x) * facing


## Début du combat : caméra verrouillée sur l'arène, mur derrière le joueur.
func wake() -> void:
	var player := get_player()
	if player:
		player.set_camera_limits(Rect2i(arena))
	_arena_wall = StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(16, arena.size.y + 200)
	shape.shape = box
	_arena_wall.add_child(shape)
	_arena_wall.position = Vector2(arena.position.x - 8, arena.get_center().y)
	get_parent().add_child(_arena_wall)
	Audio.play_sfx("reine_cri", 0.0)
	fight_started.emit()


func remove_arena_wall() -> void:
	if is_instance_valid(_arena_wall):
		_arena_wall.queue_free()


## Salve de plasma en cloche vers le joueur.
func fire_volley() -> void:
	var player := get_player()
	if player == null or player.is_dead:
		return
	Audio.play_sfx("crachat", 0.0, 3.0)
	var count := plasma_count + (1 if is_enraged() else 0)
	for i in count:
		var plasma: Acide = plasma_scene.instantiate()
		get_tree().current_scene.add_child(plasma)
		var angle := deg_to_rad(-20.0 - i * 14.0)            # de plus en plus haut
		var dir := Vector2(cos(angle) * facing, sin(angle))
		plasma.gravity_force = 220.0
		plasma.launch(mouth.global_position, dir * plasma_speed * (0.8 + 0.25 * i))


func set_flash(on: bool) -> void:
	(sprite.material as ShaderMaterial).set_shader_parameter("flash_modifier", 0.8 if on else 0.0)


func take_damage(amount: int, _knockback: Vector2 = Vector2.ZERO) -> void:
	if is_dead or state_machine.get_current_state_name() == "Sleep":
		return                                    # invincible avant le combat
	super(amount, Vector2.ZERO)                   # trop lourd pour reculer
	set_flash(true)
	_flash_timer = 0.08
	if is_dead:
		Audio.play_sfx("explosion", 0.0)
		GameState.add_score(score_value)
		state_machine.transition_to("Dead")
