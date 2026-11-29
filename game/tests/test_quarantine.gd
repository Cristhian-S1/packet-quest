extends RefCounted

const ARENA_PATH: String = "res://scripts/objects/quarantine_arena.gd"

func run(tree: SceneTree) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not ResourceLoader.exists(ARENA_PATH):
		return ["Falta el componente de cuarentena."]
	var arena_script: Script = load(ARENA_PATH) as Script
	var stage: Node2D = _build_trial(tree, arena_script)
	var byte: PacketPlayer = stage.get_node("Byte") as PacketPlayer
	var arena: Node2D = stage.get_node("Quarantine") as Node2D
	await _enter(tree, byte)
	if not bool(arena.call("barriers_closed")):
		errors.append("La entrada de Byte debe cerrar ambas barreras.")
	# Morir y reconstruir la escena es el mismo ciclo que usa GameState.retry.
	byte.health.damage(byte.health.max_health)
	stage.queue_free()
	await tree.process_frame
	stage = _build_trial(tree, arena_script)
	byte = stage.get_node("Byte") as PacketPlayer
	arena = stage.get_node("Quarantine") as Node2D
	if bool(arena.call("barriers_closed")):
		errors.append("Las barreras deben volver a abrir al reaparecer.")
	await _enter(tree, byte)
	if int(arena.get("wave_index")) != 0 or not bool(arena.call("barriers_closed")):
		errors.append("La arena debe volver a la primera oleada al entrar tras morir.")
	for wave: int in range(2):
		var enemies: Array = arena.call("active_enemies")
		if enemies.size() != 1:
			errors.append("Debe aparecer un enemigo en la oleada %d." % (wave + 1))
		for enemy: EnemyBase in enemies:
			enemy.take_damage(enemy.health.max_health, Vector2.ZERO)
		for _frame: int in range(4):
			await tree.physics_frame
		if bool(arena.call("barriers_closed")) != (wave == 0):
			errors.append("Las barreras se abren solo al terminar la última oleada.")
	var repair: Area2D = arena.get_node_or_null("RepairPacket") as Area2D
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
	stage = _build_trial(tree, arena_script)
	arena = stage.get_node("Quarantine") as Node2D
	if not bool(arena.get("cleared")) or arena.has_node("RepairPacket"):
		errors.append("Reaparecer no repone la reparación que ya se recogió.")
	stage.queue_free()
	await tree.process_frame
	return errors

func _build_trial(tree: SceneTree, arena_script: Script) -> Node2D:
	var stage: Node2D = Node2D.new()
	tree.root.add_child(stage)
	stage.add_child(ProjectilePool.new())
	StageBuilder.platform(stage, Vector2(0, 304), Vector2(640, 56))
	var byte: PacketPlayer = StageBuilder.player(stage, Vector2(60, 296), 640)
	byte.name = &"Byte"
	var arena: Node2D = arena_script.new() as Node2D
	arena.name = &"Quarantine"
	arena.position = Vector2(120, 304)
	arena.set("arena_id", &"test_quarantine")
	for x: float in [140.0, 172.0]:
		var enemy: EnemyBase = PopUp.new()
		enemy.position = Vector2(x, -8)
		var wave: Array[EnemyBase] = [enemy]
		arena.call("add_wave", wave)
	stage.add_child(arena)
	return stage

func _enter(tree: SceneTree, byte: PacketPlayer) -> void:
	byte.position.x = 175.0
	for _frame: int in range(5):
		await tree.physics_frame
