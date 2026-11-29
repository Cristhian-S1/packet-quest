class_name QuarantineArena
extends Node2D

## El origen es el borde izquierdo sobre el suelo. Las oleadas usan
## posiciones locales y se configuran antes de añadir la arena al nivel.
@export var arena_id: StringName
@export var width: float = 224.0

const BARRIER_HEIGHT: float = 400.0
const BARRIER_WIDTH: float = 10.0
const ENTRY_DEPTH: float = 32.0

class Wave extends Node2D:
	var enemies: Array[EnemyBase]

var wave_index: int = -1
var cleared: bool = false
var _remaining: int = 0
var _waves: Array[Wave] = []
var _barriers: Array[CollisionShape2D] = []
var _player: PacketPlayer

func add_wave(enemies: Array[EnemyBase]) -> void:
	var wave: Wave = Wave.new()
	wave.enemies = enemies
	wave.process_mode = Node.PROCESS_MODE_DISABLED
	wave.hide()
	for enemy: EnemyBase in enemies:
		wave.add_child(enemy)
		enemy.died.connect(_enemy_died)
	_waves.append(wave)
	add_child(wave)

func _ready() -> void:
	add_to_group(&"quarantine_arenas")
	for x: float in [0.0, width]:
		var barrier: StaticBody2D = StaticBody2D.new()
		barrier.position = Vector2(x, -BARRIER_HEIGHT * 0.5)
		var shape: CollisionShape2D = PQStyle.box_shape(Vector2(BARRIER_WIDTH, BARRIER_HEIGHT))
		shape.disabled = true
		barrier.add_child(shape)
		add_child(barrier)
		_barriers.append(shape)
	for wave: Wave in _waves:
		for enemy: EnemyBase in wave.enemies:
			enemy.collision_layer = 0
	cleared = GameState.quarantine_rewards.has(arena_id)
	if cleared:
		if not GameState.quarantine_rewards[arena_id]:
			_drop_repair()
		return
	var entry: Area2D = Area2D.new()
	entry.position = Vector2(width / 2.0, -BARRIER_HEIGHT / 2.0)
	entry.collision_layer = 0
	entry.collision_mask = 2
	entry.monitorable = false
	entry.add_child(PQStyle.box_shape(Vector2(width - 2.0 * ENTRY_DEPTH, BARRIER_HEIGHT)))
	entry.body_entered.connect(_entered, CONNECT_DEFERRED)
	add_child(entry)

func barriers_closed() -> bool:
	return not _barriers[0].disabled and not _barriers[1].disabled

func active_enemies() -> Array[EnemyBase]:
	var living: Array[EnemyBase] = []
	if wave_index < 0 or cleared:
		return living
	var enemies: Array[EnemyBase] = _waves[wave_index].enemies
	for index: int in range(enemies.size()):
		if not is_instance_valid(enemies[index]):
			continue
		var enemy: EnemyBase = enemies[index]
		if enemy.state != EnemyBase.State.DEAD:
			living.append(enemy)
	return living

func _entered(body: Node2D) -> void:
	var byte: PacketPlayer = body as PacketPlayer
	if byte == null or byte.state == PacketPlayer.State.DEAD or cleared or wave_index >= 0 or _waves.is_empty():
		return
	_player = byte
	for barrier: CollisionShape2D in _barriers:
		barrier.disabled = false
	_next_wave()

func _enemy_died() -> void:
	_remaining -= 1
	if _remaining == 0:
		_next_wave.call_deferred()

func _next_wave() -> void:
	if not is_instance_valid(_player) or _player.state == PacketPlayer.State.DEAD:
		return
	if _player.pool != null:
		_player.pool.clear_enemy()
	if wave_index + 1 >= _waves.size():
		cleared = true
		GameState.quarantine_rewards[arena_id] = false
		for barrier: CollisionShape2D in _barriers:
			barrier.disabled = true
		_drop_repair()
	else:
		wave_index += 1
		var wave: Wave = _waves[wave_index]
		_remaining = wave.enemies.size()
		wave.show()
		wave.process_mode = Node.PROCESS_MODE_INHERIT
		for enemy: EnemyBase in wave.enemies:
			enemy.collision_layer = 4
	queue_redraw()

func _drop_repair() -> void:
	var repair: RepairPacket = RepairPacket.new()
	repair.name = &"RepairPacket"
	repair.position = Vector2(width - ENTRY_DEPTH - 6.0, -9.0)
	repair.collected.connect(func() -> void: GameState.quarantine_rewards[arena_id] = true)
	add_child(repair)

func _draw() -> void:
	var locked: bool = barriers_closed()
	var ink: Color = PQStyle.RED if locked else (PQStyle.GREEN if cleared else PQStyle.AMBER)
	var message: String = "CUARENTENA RESTAURADA" if cleared else "CUARENTENA"
	if locked:
		message = "CUARENTENA  ·  OLEADA %d/%d" % [wave_index + 1, _waves.size()]
	var plate: Rect2 = Rect2(20, -208, width - 40, 23)
	draw_rect(plate, PQStyle.NIGHT)
	draw_rect(plate, ink, false)
	draw_string(ThemeDB.fallback_font, plate.position + Vector2(7, 15), message,
		HORIZONTAL_ALIGNMENT_CENTER, plate.size.x - 14.0, 10, ink)
	for x: float in [0.0, width]:
		draw_rect(Rect2(x - 8, -7, 16, 7), PQStyle.CHIP)
		draw_line(Vector2(x - 8, -7), Vector2(x + 8, -7), ink, 2.0)
		if locked:
			draw_rect(Rect2(x - 5, -BARRIER_HEIGHT, 10, BARRIER_HEIGHT), Color(ink, 0.28))
			draw_line(Vector2(x, -BARRIER_HEIGHT), Vector2(x, 0), ink, 2.0)
			for y: int in range(-288, -8, 16):
				draw_line(Vector2(x - 5, y + 5), Vector2(x + 5, y - 5), ink, 1.0)
