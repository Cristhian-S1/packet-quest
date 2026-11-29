extends RefCounted

func run(tree: SceneTree) -> PackedStringArray:
	var errors: PackedStringArray = []
	var stage: Node2D = _build_trial(tree)
	var byte: PacketPlayer = stage.get_node("Byte") as PacketPlayer
	var arena: QuarantineArena = stage.get_node("Quarantine") as QuarantineArena
	await _enter(tree, byte, arena)
	if not arena.barriers_closed():
		errors.append("La entrada de Byte debe cerrar ambas barreras.")
	for wave: int in range(2):
		var enemies: Array[EnemyBase] = arena.active_enemies()
		if enemies.size() != 1:
			errors.append("Debe aparecer un enemigo en la oleada %d." % (wave + 1))
		for enemy: EnemyBase in enemies:
			enemy.take_damage(enemy.health.max_health, Vector2.ZERO)
		for _frame: int in range(4):
			await tree.physics_frame
		if arena.barriers_closed() != (wave == 0):
			errors.append("Las barreras se abren solo al terminar la última oleada.")
	var repair: RepairPacket = arena.get_node_or_null("RepairPacket") as RepairPacket
	if repair == null:
		errors.append("Limpiar la arena deja un paquete de reparación.")
	else:
		byte.health.current = 1.0
		for _frame: int in range(3):
			await tree.physics_frame
		if byte.health.current != 1.0:
			errors.append("La reparación requiere recoger el paquete.")
		byte.global_position = repair.global_position
		for _frame: int in range(4):
			await tree.physics_frame
		if byte.health.current != 2.0 or is_instance_valid(repair):
			errors.append("Recoger el paquete da un PV y retira el paquete.")
	stage.queue_free()
	await tree.process_frame
	stage = _build_trial(tree)
	arena = stage.get_node("Quarantine") as QuarantineArena
	if not arena.cleared or arena.has_node("RepairPacket"):
		errors.append("Reaparecer no repone la reparación que ya se recogió.")
	stage.queue_free()
	await tree.process_frame
	await _retry_in_level(tree, errors)
	return errors

func _build_trial(tree: SceneTree) -> Node2D:
	var stage: Node2D = Node2D.new()
	tree.root.add_child(stage)
	stage.add_child(ProjectilePool.new())
	StageBuilder.platform(stage, Vector2(0, 304), Vector2(640, 56))
	var byte: PacketPlayer = StageBuilder.player(stage, Vector2(60, 296), 640)
	byte.name = &"Byte"
	var arena: QuarantineArena = QuarantineArena.new()
	arena.name = &"Quarantine"
	arena.position = Vector2(120, 304)
	arena.arena_id = &"test_quarantine"
	for x: float in [140.0, 172.0]:
		var enemy: EnemyBase = PopUp.new()
		enemy.position = Vector2(x, -8)
		var wave: Array[EnemyBase] = [enemy]
		arena.add_wave(wave)
	stage.add_child(arena)
	return stage

func _enter(tree: SceneTree, byte: PacketPlayer, arena: QuarantineArena) -> void:
	byte.position = arena.position + Vector2(55.0, -8.0)
	byte.camera.reset_smoothing()
	for _frame: int in range(5):
		await tree.physics_frame

func _retry_in_level(tree: SceneTree, errors: PackedStringArray) -> void:
	GameState.start_run(1)
	await tree.scene_changed
	var level: World1Level1 = tree.current_scene as World1Level1
	var byte: PacketPlayer = level.player
	var arena: QuarantineArena = level.extension.arenas[0]
	byte.position = Vector2(World1Level1.EXTENSION_START + 5.0, 296)
	for _frame: int in range(4):
		await tree.physics_frame
	var respawn: Vector2 = GameState.checkpoint
	if respawn.x != byte.position.x:
		errors.append("Byte activa el checkpoint anterior a la arena.")
	await _enter(tree, byte, arena)
	for enemy: EnemyBase in arena.active_enemies():
		enemy.take_damage(enemy.health.max_health, Vector2.ZERO)
	await tree.process_frame
	if arena.wave_index != 1:
		errors.append("El ensayo debe llegar a la segunda oleada antes de morir.")
	byte.health.damage(byte.health.max_health)
	GameState.retry()
	await tree.scene_changed
	level = tree.current_scene as World1Level1
	byte = level.player
	arena = level.extension.arenas[0]
	if byte.position != respawn or byte.health.current != byte.health.max_health or arena.barriers_closed():
		errors.append("Reintentar devuelve a Byte al checkpoint con las barreras abiertas.")
	await _enter(tree, byte, arena)
	if arena.wave_index != 0 or not arena.barriers_closed():
		errors.append("Volver a entrar tras morir reinicia la primera oleada.")
	for wave: int in range(2):
		if arena.wave_index != wave or arena.active_enemies().is_empty():
			errors.append("La cuarentena del nivel debe iniciar la oleada %d tras reintentar." % (wave + 1))
		for enemy: EnemyBase in arena.active_enemies():
			enemy.take_damage(enemy.health.max_health, Vector2.ZERO)
		await tree.process_frame
	var repair: RepairPacket = arena.get_node_or_null("RepairPacket") as RepairPacket
	if repair == null:
		errors.append("La cuarentena del nivel debe soltar la reparación al completar ambas oleadas.")
	else:
		byte.health.damage(byte.health.current)
		repair._collect(byte)
		if byte.health.current != 0.0 or repair.is_queued_for_deletion() or GameState.quarantine_rewards.get(arena.arena_id, true):
			errors.append("Byte muerto no recoge el paquete, no cura y deja pendiente la recompensa.")
		GameState.retry()
		await tree.scene_changed
		level = tree.current_scene as World1Level1
		byte = level.player
		arena = level.extension.arenas[0]
		repair = arena.get_node_or_null("RepairPacket") as RepairPacket
		if not arena.cleared or arena.barriers_closed() or repair == null:
			errors.append("Reintentar tras limpiar la arena repone el paquete pendiente con las barreras abiertas.")
		else:
			byte.health.current = 1.0
			repair._collect(byte)
			repair._collect(byte)
			if byte.health.current != 2.0 or not repair.is_queued_for_deletion():
				errors.append("Dos recogidas en el mismo fotograma curan exactamente un PV y retiran el paquete.")
	GameState.playing = false
	level.queue_free()
	await tree.process_frame
