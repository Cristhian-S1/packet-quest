extends RefCounted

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
	return errors
