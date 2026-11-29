class_name PhishingDrone
extends EnemyBase

const WORLD_TINTS: Array[Color] = [PQStyle.CYAN, PQStyle.BLUE, PQStyle.RED, PQStyle.GREEN, PQStyle.MAGENTA]
const PATROL: float = 24.0
const BOB: float = 11.0
var _origin: Vector2
var _ink: Color

func _init() -> void:
	max_health = 2.0
	telegraph_time = 0.55
	cycle_time = 2.9
	bullet_speed = 135.0

func _ready() -> void:
	super._ready()
	_origin = position
	_ink = WORLD_TINTS[clampi(GameState.current_world - 1, 0, WORLD_TINTS.size() - 1)]
	_warning_sfx = &"enemy_ddos"

func _physics_process(delta: float) -> void:
	if state != State.DEAD:
		var time: float = age + delta
		position = _origin + Vector2(sin(time * 1.4) * PATROL, sin(time * 3.2) * BOB)
	super._physics_process(delta)

func _draw() -> void:
	if state == State.DEAD:
		draw_bits()
		return
	var ink: Color = _ink.lerp(Color.WHITE, ArtMotion.hit_strength(flash, GameState.reduce_flashes))
	EnemyArt.phishing(self, visual_frame(), ink)
	if state == State.TELEGRAPH:
		draw_warning(14.0)
		if is_instance_valid(player):
			var ray: Vector2 = global_position.direction_to(player.global_position)
			draw_line((ray * 13).round(), (ray * 23).round(), PQStyle.AMBER, 2)
