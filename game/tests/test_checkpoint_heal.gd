extends RefCounted

const LEVEL: PackedScene = preload("res://scenes/levels/World1Level1.tscn")

func run(tree: SceneTree) -> PackedStringArray:
	var errors: PackedStringArray = []
	var stage: Node2D = Node2D.new()
	tree.root.add_child(stage)
	var byte: PacketPlayer = StageBuilder.player(stage, Vector2(32, 296))
	var checkpoint: PacketCheckpoint = PacketCheckpoint.new()
	checkpoint.position = Vector2(128, 296)
	stage.add_child(checkpoint)
	byte.health.current = 1.0
	checkpoint._entered(byte)
	if byte.health.current != 2.0 or GameState.checkpoint != checkpoint.position:
		errors.append("El primer toque restaura un PV y fija la reaparición.")
	byte.health.current = 1.0
	checkpoint._entered(byte)
	if byte.health.current != 1.0:
		errors.append("El segundo toque no restaura vida.")
	var next: PacketCheckpoint = PacketCheckpoint.new()
	next.position = Vector2(256, 296)
	stage.add_child(next)
	byte.health.current = byte.health.max_health - 0.5
	next._entered(byte)
	if byte.health.current != byte.health.max_health:
		errors.append("La curación se limita a los PV máximos.")
	stage.queue_free()
	await tree.process_frame
	await _check_rebuilt_level(tree, errors)
	return errors

func _check_rebuilt_level(tree: SceneTree, errors: PackedStringArray) -> void:
	GameState.checkpoint = Vector2(48, 296)
	var level: World1Level1 = LEVEL.instantiate() as World1Level1
	tree.root.add_child(level)
	var checkpoints: Array[Vector2] = []
	for node: Node in level.find_children("*", "", true, false):
		if node is PacketCheckpoint:
			checkpoints.append(node.global_position)
	checkpoints.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var respawn: Vector2 = checkpoints[-2]
	level.queue_free()
	await level.tree_exited

	GameState.checkpoint = respawn
	level = LEVEL.instantiate() as World1Level1
	tree.root.add_child(level)
	var byte: PacketPlayer = level.player
	if byte.global_position != respawn:
		errors.append("Al reconstruir el nivel Byte debe salir en el checkpoint guardado.")
	byte.invulnerability = INF
	byte.health.current = 1.0
	await _touch(tree, byte, respawn)
	if byte.health.current != 1.0:
		errors.append("El checkpoint de reaparición no cura al reconstruir el nivel.")
	for index: int in range(checkpoints.size() - 2):
		await _touch(tree, byte, checkpoints[index])
		if byte.health.current != 1.0 or GameState.checkpoint != respawn:
			errors.append("Al reintentar, el checkpoint anterior %s no cura ni cambia la reaparición." % checkpoints[index])
	await _touch(tree, byte, checkpoints[-1])
	if byte.health.current != 2.0 or GameState.checkpoint != checkpoints[-1]:
		errors.append("Un checkpoint posterior cura un PV y fija la nueva reaparición.")
	byte.health.current = 1.0
	await _touch(tree, byte, checkpoints[-1] + Vector2(40, 0))
	await _touch(tree, byte, checkpoints[-1])
	if byte.health.current != 1.0:
		errors.append("Volver a tocar el checkpoint posterior no vuelve a curar.")
	level.queue_free()
	await level.tree_exited

func _touch(tree: SceneTree, byte: PacketPlayer, at: Vector2) -> void:
	byte.global_position = at
	byte.velocity = Vector2.ZERO
	for _frame: int in range(5):
		await tree.physics_frame
