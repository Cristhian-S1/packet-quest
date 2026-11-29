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
		var extension: LevelExtension = level.get_node("LevelExtension") as LevelExtension
		_check_safe_positions(nodes, world, errors)
		if world >= 2:
			_check_section_patrols(extension, nodes, world, errors)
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
				if _is_airborne(node):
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
	await _check_gap_physics(tree, errors)
	return errors

func _check_safe_positions(nodes: Array[Node], world: int, errors: PackedStringArray) -> void:
	var solids: Array[Rect2] = []
	var banks: Array[Vector2] = []
	var currents: Array[Rect2] = []
	var hazards: Array[Rect2] = []
	for node: Node in nodes:
		if node is CollisionShape2D and node.get_parent() is PhysicsBody2D and not node.disabled:
			var body: PhysicsBody2D = node.get_parent() as PhysicsBody2D
			if (body.collision_layer & 1) == 0 or not node.shape is RectangleShape2D:
				continue
			var rect: Rect2 = _shape_rect(node)
			solids.append(rect)
			if body is ChipPlatform and not body.one_way and rect.end.y >= 360.0 and rect.position.y <= 304.0:
				banks.append(Vector2(rect.position.x, rect.end.x))
		elif node is AirVent or node is WaveZone:
			currents.append(Rect2(node.global_position - node.size / 2.0, node.size))
		elif node is PortLaser:
			hazards.append(Rect2(node.global_position - Vector2(node.size.x / 2.0, node.size.y), node.size))
		elif node is RuleBar:
			hazards.append(Rect2(node.global_position - Vector2(RuleBar.SIZE.x / 2.0, 0), RuleBar.SIZE))
	banks.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var pit_edges: Array[float] = []
	var right: float = banks[0].y
	for bank: Vector2 in banks:
		if bank.x > right:
			pit_edges.append_array([right, bank.x])
		right = maxf(right, bank.y)
	for node: Node in nodes:
		if node is EnemyBase:
			var spawn_solids: Array[Rect2] = solids
			if node.get_parent() is QuarantineArena.Wave:
				var arena: QuarantineArena = node.get_parent().get_parent() as QuarantineArena
				spawn_solids = solids.duplicate()
				for barrier: CollisionShape2D in arena._barriers:
					if barrier.disabled:
						spawn_solids.append(_shape_rect(barrier))
			# Incluye las formas de las oleadas aún desactivadas. Los bordes en contacto con el piso son válidos.
			for child: Node in node.get_children():
				if child is CollisionShape2D and child.shape is RectangleShape2D:
					var hitbox: Rect2 = _shape_rect(child)
					for solid: Rect2 in spawn_solids:
						if hitbox.intersects(solid):
							errors.append("W%d: enemigo en %s solapa sólido %s." % [world, node.global_position, solid])
			if not _is_airborne(node):
				for edge: float in pit_edges:
					if absf(node.global_position.x - edge) < 48.0:
						errors.append("W%d: terrestre en %s a menos de 48 px del borde x=%.0f." % [world, node.global_position, edge])
		elif node is PacketCheckpoint:
			var respawn: Rect2 = Rect2(node.global_position - Vector2(5, 7), Vector2(10, 14))
			for current: Rect2 in currents:
				if current.intersects(respawn):
					errors.append("W%d: checkpoint en %s dentro de una corriente." % [world, node.global_position])
			for hazard: Rect2 in hazards:
				var separation: Vector2 = (hazard.position - respawn.end).max(respawn.position - hazard.end)
				if separation.max(Vector2.ZERO).length() < 32.0:
					errors.append("W%d: checkpoint en %s a menos de 32 px del peligro %s." % [world, node.global_position, hazard])

func _shape_rect(collision: CollisionShape2D) -> Rect2:
	var size: Vector2 = (collision.shape as RectangleShape2D).size
	return collision.global_transform * Rect2(-size / 2.0, size)

func _is_airborne(enemy: EnemyBase) -> bool:
	return enemy is BotDDoS or enemy is PhishingDrone

func _check_section_patrols(extension: LevelExtension, nodes: Array[Node], world: int, errors: PackedStringArray) -> void:
	for section: LevelExtension.Section in extension.sections:
		var patrol: bool = false
		for node: Node in nodes:
			if node is EnemyBase and _is_airborne(node) and node.get_parent() == extension:
				var x: float = node.global_position.x
				if x >= section.start and x < section.finish:
					patrol = true
					break
		if not patrol:
			errors.append("W%d: tramo en x=%.0f sin patrulla aérea fuera de las arenas." % [world, section.start])

func _check_gap_physics(tree: SceneTree, errors: PackedStringArray) -> void:
	for world: int in [2, 4, 5]:
		var scene: PackedScene = load("res://scenes/levels/World%dLevel1.tscn" % world)
		for dash_frame: int in [5, 18, 34]:
			GameState.checkpoint = Vector2(48, 296)
			var level: Node2D = scene.instantiate() as Node2D
			tree.root.add_child(level)
			var extension: LevelExtension = level.get_node("LevelExtension") as LevelExtension
			var section: LevelExtension.Section = extension.sections[1]
			var byte: PacketPlayer = level.get("player") as PacketPlayer
			for node: Node in level.find_children("*", "", true, false):
				if node is WaveZone:
					node.push = 0.0
				elif node is AirVent:
					node.push_up = 0.0
					node.push_right = 0.0
			byte.position = Vector2(section.gap.x - 1.0, 296)
			byte.dash_distance = PacketPlayer.LONG_DASH_DISTANCE
			byte.invulnerability = INF
			for _frame: int in range(8):
				await tree.physics_frame
			if not byte.is_on_floor():
				errors.append("W%d: el ensayo debe despegar del borde del foso." % world)
			byte.velocity.x = byte.speed
			Input.action_press(&"move_right")
			Input.action_press(&"jump")
			var dashed: bool = false
			var farthest: float = byte.position.x
			var highest: float = byte.position.y
			for frame: int in range(90):
				if frame == dash_frame:
					Input.action_press(&"dash")
				await tree.physics_frame
				if frame == dash_frame + 1:
					Input.action_release(&"dash")
				dashed = dashed or byte.state == PacketPlayer.State.DASH
				farthest = maxf(farthest, byte.position.x)
				highest = minf(highest, byte.position.y)
				if byte.position.y >= 350.0 or farthest >= section.gap.y:
					break
			Input.action_release(&"move_right")
			Input.action_release(&"jump")
			Input.action_release(&"dash")
			if not dashed or highest > 280.0 or farthest >= section.gap.y:
				errors.append("W%d: el salto con dash (fotograma %d) debe quedarse antes de x=%.0f sin empuje, llegó a x=%.1f."
					% [world, dash_frame, section.gap.y, farthest])
			byte.set_physics_process(false)
			level.queue_free()
			await level.tree_exited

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
