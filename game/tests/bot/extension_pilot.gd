extends RefCounted

const MAX_ARENA_FRAMES: int = 2400
const FIRE_INPUTS: Array[StringName] = [&"move_right", &"move_left", &"aim_up", &"aim_down",
	&"lock_aim", &"shield", &"shoot"]

var pilot: BotPilot

func _init(bot: BotPilot) -> void:
	pilot = bot

func traverse(byte: PacketPlayer, route: LevelExtension, finish: float) -> String:
	pilot.release_all()
	if not await _quarantine(byte, route.arenas[0]):
		return "primera cuarentena"
	for index: int in range(route.sections.size()):
		if index == 2 and not await _quarantine(byte, route.arenas[1]):
			return "segunda cuarentena"
		if not await _section(byte, route.sections[index]):
			return "tramo obligatorio %d" % (index + 1)
	if not await _walk(byte, finish):
		return "entrada del puzle"
	pilot.release_all()
	return ""

func _quarantine(byte: PacketPlayer, arena: QuarantineArena) -> bool:
	if arena.cleared and not arena.has_node("RepairPacket"):
		return true
	if not await _walk(byte, arena.position.x + 47.0):
		return false
	for _frame: int in range(MAX_ARENA_FRAMES):
		if byte.state == PacketPlayer.State.DEAD:
			break
		if arena.cleared:
			var repair: RepairPacket = arena.get_node_or_null("RepairPacket") as RepairPacket
			if repair != null:
				await _walk(byte, repair.global_position.x)
			var acquired: bool = await pilot.wait_until(
				func() -> bool: return not arena.has_node("RepairPacket"), 90)
			if acquired:
				print("Cuarentena %s: 2 oleadas y reparación, PV %.0f" % [arena.arena_id, byte.health.current])
				return true
			break
		_fight_tick(byte, arena)
		await pilot.physics_frames(1)
	pilot.release_all()
	var survivors: PackedStringArray = []
	for enemy: EnemyBase in arena.active_enemies():
		survivors.append("%s %s PV %.0f" % [enemy.get_script().get_global_name(), enemy.global_position, enemy.health.current])
	print("Cuarentena %s: oleada %d, quedan %s" % [arena.arena_id, arena.wave_index + 1, ", ".join(survivors)])
	return false

func _fight_tick(byte: PacketPlayer, arena: QuarantineArena) -> void:
	for action: StringName in FIRE_INPUTS:
		Input.action_release(action)
	if _guard(byte):
		return
	var living: Array[EnemyBase] = arena.active_enemies()
	if living.is_empty():
		return
	var target: EnemyBase = living[0]
	var offset: Vector2 = target.global_position - byte.global_position
	if absf(offset.y) <= 8.0:
		var distance: float = absf(offset.x)
		_face(offset.x if distance > 50.0 else -offset.x if distance < 28.0 else offset.x)
		if distance >= 28.0:
			Input.action_press(&"shoot")
			if distance <= 50.0:
				Input.action_press(&"lock_aim")
		return
	var min_x: float = arena.position.x + 16.0
	var max_x: float = arena.position.x + arena.width - 16.0
	var left: float = target.global_position.x - absf(offset.y)
	var right: float = target.global_position.x + absf(offset.y)
	var fire_from: float = target.global_position.x
	var facing: float = 0.0
	if left >= min_x and (right > max_x or absf(left - byte.position.x) < absf(right - byte.position.x)):
		fire_from = left
		facing = 1.0
	elif right <= max_x:
		fire_from = right
		facing = -1.0
	var dx: float = clampf(fire_from, min_x, max_x) - byte.position.x
	if absf(dx) > 7.0:
		_face(dx)
	else:
		_face(facing)
		Input.action_press(&"lock_aim")
		Input.action_press(&"aim_up" if offset.y < 0.0 else &"aim_down")
		Input.action_press(&"shoot")

func _incoming(byte: PacketPlayer) -> Projectile:
	for bullet: Projectile in byte.pool.enemy_bullets:
		if not bullet.active or absf(bullet.velocity.x) < 16.0:
			continue
		var offset: Vector2 = byte.global_position - bullet.global_position
		var arrival: float = offset.dot(bullet.velocity) / bullet.velocity.length_squared()
		if arrival > 0.0 and arrival < 0.24 and (offset - bullet.velocity * arrival).length_squared() < 120.0:
			return bullet
	return null

func _guard(byte: PacketPlayer) -> bool:
	var threat: Projectile = _incoming(byte)
	if threat == null or byte.shield_meter <= byte.shield_block_cost or byte.shield_broken > 0.0:
		return false
	_face(threat.global_position.x - byte.global_position.x)
	Input.action_press(&"lock_aim")
	Input.action_press(&"shield")
	return true

func _face(direction: float) -> void:
	if not is_zero_approx(direction):
		Input.action_press(&"move_right" if direction > 0.0 else &"move_left")

func _walk(byte: PacketPlayer, x: float, defend: bool = false) -> bool:
	pilot.release_all()
	if byte.state == PacketPlayer.State.DEAD:
		return false
	var direction: float = signf(x - byte.position.x)
	if defend:
		for _frame: int in range(900):
			pilot.release_all()
			if byte.state == PacketPlayer.State.DEAD:
				return false
			if (x - byte.position.x) * direction <= 2.0:
				return true
			if not _guard(byte):
				_face(direction)
				Input.action_press(&"shoot")
			await pilot.physics_frames(1)
		return false
	_face(direction)
	Input.action_press(&"shoot")
	var reached: bool = await pilot.wait_until(
		func() -> bool: return (x - byte.position.x) * direction <= 2.0 or byte.state == PacketPlayer.State.DEAD, 900)
	pilot.release_all()
	return reached and byte.state != PacketPlayer.State.DEAD

func _section(byte: PacketPlayer, section: LevelExtension.Section) -> bool:
	if section.gap != Vector2.ZERO:
		if not await _gap(byte, section):
			return false
	elif section.ledge != null:
		var wall: float = section.ledge.position.x
		if not await _walk(byte, wall - 22.0) or not await _walk(byte, wall + 21.0):
			return false
		if byte.position.y + 7.0 > section.ledge.position.y + 1.0:
			return false
	if section.laser != null:
		if not await _laser(byte, section.laser):
			return false
	if section.rule != null:
		if not await cross_rule(byte, section.rule):
			return false
	return byte.state != PacketPlayer.State.DEAD

func _gap(byte: PacketPlayer, section: LevelExtension.Section) -> bool:
	var start: float = section.gap.x
	var finish: float = section.gap.y
	var boosted: bool = section.wave != null or section.vent != null
	if not await _walk(byte, start - (35.0 if boosted else 12.0)):
		return false
	if boosted:
		if not await _wait_for_launch(byte, section):
			return false
	Input.action_press(&"move_right")
	Input.action_press(&"shoot")
	if not await pilot.wait_until(func() -> bool: return (byte.position.x >= start - 10.0
		or byte.state == PacketPlayer.State.DEAD), 45):
		pilot.release_all()
		return false
	Input.action_press(&"jump")
	if boosted:
		Input.action_press(&"shield")
	var trace: PackedStringArray = []
	for _frame: int in range(18):
		await pilot.physics_frames(1)
		if _frame % 6 == 0:
			trace.append("%s v=%s PV=%.0f" % [byte.position, byte.velocity, byte.health.current])
	Input.action_release(&"shield")
	Input.action_press(&"dash")
	await pilot.physics_frames(2)
	Input.action_release(&"dash")
	var reached: bool = await pilot.wait_until(func() -> bool: return (byte.position.x >= finish + 8.0
		or byte.state == PacketPlayer.State.DEAD), 90)
	Input.action_release(&"move_right")
	var landed: bool = section.wave != null and section.vent != null
	if not landed:
		landed = await pilot.wait_until(
			func() -> bool: return byte.is_on_floor() or byte.state == PacketPlayer.State.DEAD, 90)
	pilot.release_all()
	if not reached or not landed or byte.state == PacketPlayer.State.DEAD or byte.position.x < finish:
		print("Foso %.0f–%.0f: Byte %s, PV %.0f" % [start, finish, byte.position, byte.health.current])
		print("Despegue: " + " | ".join(trace))
		return false
	return true

func _wait_for_launch(byte: PacketPlayer, section: LevelExtension.Section) -> bool:
	for _frame: int in range(240):
		pilot.release_all()
		if byte.state == PacketPlayer.State.DEAD:
			return false
		var age: float = section.wave._age if section.wave != null else section.vent._age
		if not _guard(byte) and byte.is_on_floor() and byte.hurt_left <= 0.0 and fposmod(age, 3.0) < 1.1:
			return true
		await pilot.physics_frames(1)
	return false

func _laser(byte: PacketPlayer, laser: PortLaser) -> bool:
	var x: float = laser.position.x
	if not await _walk(byte, x - 27.0):
		return false
	if not await pilot.wait_until(func() -> bool: return (fposmod(laser._age, 3.0) >= 1.6
		and fposmod(laser._age, 3.0) < 2.0 or byte.state == PacketPlayer.State.DEAD), 200):
		return false
	return await _walk(byte, x + 23.0)

func cross_rule(byte: PacketPlayer, rule: RuleBar) -> bool:
	var x: float = rule.position.x
	if not await _walk(byte, x - 27.0, true):
		return false
	for _frame: int in range(300):
		pilot.release_all()
		if byte.state == PacketPlayer.State.DEAD:
			return false
		if not _guard(byte):
			if fposmod(rule._age, RuleBar.LANE_TIME * 3.0) < 0.60:
				return await _walk(byte, x + 23.0)
			_face(1.0)
			Input.action_press(&"lock_aim")
			Input.action_press(&"shoot")
		await pilot.physics_frames(1)
	return false
