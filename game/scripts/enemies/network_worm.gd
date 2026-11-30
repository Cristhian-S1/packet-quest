class_name NetworkWorm
extends EnemyBase

@export var move_speed: float = 60.0
@export var path_width: float = 112.0
## Los gusanos vuelan: patrullan a esta altura sobre su punto de colocación con un vaivén.
@export var altitude: float = 80.0
@export var bob_height: float = 7.0
## Distancia a la que el gusano ve a Byte y le dispara aunque no haya recibido daño.
@export var sight_range: float = 200.0
## Pausa en reposo entre disparos dirigidos mientras Byte siga a la vista.
@export var sight_cooldown: float = 0.8
const BOB_SPEED: float = 3.2
const FLAP_SPEED: float = 22.0
## El terreno (capa 1) tapa la línea de visión; Byte y las balas no.
const SIGHT_MASK: int = 1
enum Attack { SPLIT, AIMED }
var cable: Path2D
var follower: PathFollow2D
var anchor: Vector2
var pending_attack: bool = false
var attack: Attack = Attack.SPLIT
var _sight_wait: float = 0.0

func _init() -> void:
	max_health = 5

func _ready() -> void:
	telegraph_time = 0.3
	super._ready()
	_warning_sfx = &"enemy_worm"
	anchor = position
	cable = Path2D.new()
	cable.curve = Curve2D.new()
	cable.curve.add_point(Vector2(-path_width / 2, 0))
	cable.curve.add_point(Vector2(0, -8))
	cable.curve.add_point(Vector2(path_width / 2, 0))
	follower = PathFollow2D.new()
	follower.rotates = false
	follower.loop = false
	cable.add_child(follower)
	add_child(cable)

func advance(delta: float) -> void:
	var length: float = cable.curve.get_baked_length()
	follower.progress = pingpong(age * move_speed, length)
	position = anchor + follower.position + Vector2(0, -altitude + sin(age * BOB_SPEED) * bob_height)
	cable.position = anchor - position
	if state == State.IDLE:
		_sight_wait = maxf(0.0, _sight_wait - delta)
		# El daño siempre provoca la división; si no, dispara a Byte en cuanto lo ve.
		if pending_attack:
			pending_attack = false
			_begin_attack(Attack.SPLIT)
		elif _sight_wait <= 0.0 and sees_player():
			_begin_attack(Attack.AIMED)
		return
	timer -= delta
	if timer > 0:
		return
	match state:
		State.TELEGRAPH:
			state = State.ACTIVE
			fire()
			timer = 0.12
		State.ACTIVE:
			state = State.RECOVERY
			timer = 0.65
		State.RECOVERY:
			state = State.IDLE
			_sight_wait = sight_cooldown

func _begin_attack(kind: Attack) -> void:
	attack = kind
	state = State.TELEGRAPH
	timer = telegraph_time
	_play_attack_warning()

## Byte está vivo, dentro de `sight_range` y sin terreno entre ambos.
func sees_player() -> bool:
	if not on_screen or not is_instance_valid(player) or player.state == PacketPlayer.State.DEAD:
		return false
	if global_position.distance_squared_to(player.global_position) > sight_range * sight_range:
		return false
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		global_position, player.global_position, SIGHT_MASK)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func take_damage(amount: float, origin: Vector2) -> void:
	super.take_damage(amount, origin)
	if state != State.DEAD:
		pending_attack = true

func fire() -> void:
	if attack == Attack.AIMED:
		# Un paquete dirigido a Byte, como el Pop-up.
		super.fire()
	elif pool != null and on_screen:
		pool.fire(true, global_position, Vector2(-85, -150), 1, Vector2(0, 300))
		pool.fire(true, global_position, Vector2(85, -150), 1, Vector2(0, 300))

func _draw() -> void:
	if state == State.DEAD:
		draw_bits()
		return
	var length: float = cable.curve.get_baked_length() if cable != null else 0.0
	var forward: bool = length <= 0.0 or fposmod(age * move_speed, length * 2.0) < length
	var direction: float = 1.0 if forward == (move_speed >= 0.0) else -1.0
	var ground: float = anchor.y + 8.0 - position.y if is_inside_tree() else 0.0
	EnemyArt.flight_shadow(self, ground, altitude)
	EnemyArt.wings(self, sin(age * FLAP_SPEED), art_tint(), direction, state == State.TELEGRAPH)
	EnemyArt.worm(self, visual_pose(), visual_frame(), art_tint(), direction)
	if state == State.TELEGRAPH:
		draw_warning(11.0)
