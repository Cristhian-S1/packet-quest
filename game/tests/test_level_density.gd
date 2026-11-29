extends RefCounted

const BEFORE: Array[int] = [2720, 2880, 3040, 3200, 3600]
const CORE_TOTAL: Array[int] = [1, 2, 2, 2, 2]

func run(tree: SceneTree) -> PackedStringArray:
	var errors: PackedStringArray = []
	for world: int in range(1, 6):
		GameState.checkpoint = Vector2(48, 296)
		var scene: PackedScene = load("res://scenes/levels/World%dLevel1.tscn" % world)
		var level: Node2D = scene.instantiate() as Node2D
		tree.root.add_child(level)
		var byte: PacketPlayer = level.get("player") as PacketPlayer
		var puzzle: Node2D = level.get("puzzle") as Node2D
		var width: int = byte.camera_width
		var growth: float = float(width) / BEFORE[world - 1] - 1.0
		if growth < 0.4 or growth > 0.6:
			errors.append("W%d: el ancho debe crecer entre 40 %% y 60 %%." % world)
		var nodes: Array[Node] = level.find_children("*", "", true, false)
		var ground: int = 0
		var air: int = 0
		var arenas: int = 0
		var cores: int = 0
		for node: Node in nodes:
			if node is DataCore and not node.cache_fragment:
				cores += 1
			if not node is Node2D or node.global_position.x >= puzzle.global_position.x:
				continue
			if node is QuarantineArena:
				arenas += 1
			if node is EnemyBase:
				if node is BotDDoS or node is PhishingDrone:
					air += 1
				else:
					ground += 1
		if ground + air < ceili(puzzle.global_position.x / 160.0):
			errors.append("W%d: faltan enemigos hasta el puzle (%d terrestres, %d aéreos)." % [world, ground, air])
		if world >= 2 and air * 10 < (air + ground) * 3:
			errors.append("W%d: menos de 30 %% de aéreos." % world)
		if arenas < 2 or cores != CORE_TOTAL[world - 1]:
			errors.append("W%d: se requieren dos arenas y los mismos núcleos." % world)
		var required: int = _mandatory_sections(level, byte, world)
		if required < 3:
			errors.append("W%d: faltan pasos obligatorios que superen el salto." % world)
		print("M16 W%d: %d→%d px, %d terrestres, %d aéreos, %d arenas, %d pasos"
			% [world, BEFORE[world - 1], width, ground, air, arenas, required])
		level.queue_free()
		await tree.process_frame
	return errors

func _mandatory_sections(level: Node2D, byte: PacketPlayer, world: int) -> int:
	var extension: LevelExtension = level.get_node_or_null("LevelExtension") as LevelExtension
	if extension == null:
		return 0
	var peak: float = pow(byte.jump_speed, 2.0) / (2.0 * byte.gravity)
	var horizontal: float = (2.0 * absf(byte.jump_speed) / byte.gravity + byte.coyote_time) * byte.speed + 10.0
	var max_dash: float = maxf(byte.dash_distance, PacketPlayer.LONG_DASH_DISTANCE)
	var required: int = 0
	for section: LevelExtension.Section in extension.sections:
		var gap: Vector2 = section.gap
		var vent: AirVent = section.vent
		var ledge: ChipPlatform = section.ledge
		var laser: PortLaser = section.laser
		if gap.y > gap.x:
			var limit: float = horizontal + (0.0 if world == 1 else max_dash)
			var push: bool = (section.wave != null and section.wave.push > 0.0) or (vent != null and vent.push_right > 0.0)
			if gap.y - gap.x > limit and _has_gap(extension, gap) and (world == 1 or push):
				required += 1
		elif ledge != null and not ledge.one_way and 304.0 - ledge.position.y > peak + max_dash and vent != null:
			required += 1
		elif laser != null and laser.size.y > peak + max_dash and laser.blocks_passage and section.rule != null:
			required += 1
	return required

func _has_gap(extension: LevelExtension, gap: Vector2) -> bool:
	var left: bool = false
	var right: bool = false
	for child: Node in extension.get_children():
		var chip: ChipPlatform = child as ChipPlatform
		if chip == null:
			continue
		var end: float = chip.position.x + chip.size.x
		if chip.position.x < gap.y and end > gap.x:
			return false
		if chip.position.y == LevelExtension.FLOOR:
			left = left or is_equal_approx(end, gap.x)
			right = right or is_equal_approx(chip.position.x, gap.y)
	return left and right
