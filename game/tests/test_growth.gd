extends RefCounted
## Crecimiento de Byte (Byte → Kilobyte → Megabyte) y gusanos voladores.

const LEVEL: PackedScene = preload("res://scenes/levels/World1Level1.tscn")

func run(tree: SceneTree) -> PackedStringArray:
	var errors: PackedStringArray = []
	var was_playing: bool = GameState.playing
	GameState.playing = false
	GameState.byte_size = 0
	await _check_growth(tree, errors)
	await _check_carry_over(tree, errors)
	await _check_worm_flight(tree, errors)
	await _check_level_packets(tree, errors)
	GameState.byte_size = 0
	GameState.playing = was_playing
	return errors

func _check_growth(tree: SceneTree, errors: PackedStringArray) -> void:
	var stage: Node2D = Node2D.new()
	tree.root.add_child(stage)
	var pool: ProjectilePool = ProjectilePool.new()
	stage.add_child(pool)
	var byte: PacketPlayer = StageBuilder.player(stage, Vector2(64, 296), 640)
	byte.set_physics_process(false)
	if byte.size_level != 0 or byte.size_name() != "BYTE":
		errors.append("Byte debe empezar como BYTE fuera de una partida.")
	var packet: ExpansionPacket = ExpansionPacket.new()
	stage.add_child(packet)
	packet._collect(byte)
	if byte.size_level != 1 or byte.size_name() != "KILOBYTE" or GameState.byte_size != 1:
		errors.append("El paquete de expansión no convierte a Byte en KILOBYTE.")
	packet._collect(byte)
	if byte.size_level != 1:
		errors.append("Un paquete ya recogido no debe volver a hacer crecer a Byte.")
	if not byte.grow() or byte.size_level != 2 or byte.size_name() != "MEGABYTE":
		errors.append("El segundo crecimiento debe llegar a MEGABYTE.")
	byte.shield_meter = 10.0
	if byte.grow() or byte.size_level != 2 or byte.shield_meter != byte.shield_max:
		errors.append("En MEGABYTE un paquete recarga el firewall sin crecer más.")
	# Daño ×2 y balas más grandes en Megabyte.
	byte.shoot()
	var shot: Projectile = null
	for bullet: Projectile in pool.player_bullets:
		if bullet.active:
			shot = bullet
	var weapon_damage: float = byte.current_weapon().damage
	if shot == null or not is_equal_approx(shot.damage, weapon_damage * 2.0) or not is_equal_approx(shot.power, 1.6):
		errors.append("Las balas de MEGABYTE deben hacer daño ×2 y ser más grandes.")
	# Cada golpe encoge un tamaño en vez de quitar vida.
	var hp: float = byte.health.current
	byte.invulnerability = 0.0
	byte.take_damage(1.0, byte.global_position + Vector2(10, 0))
	if byte.health.current != hp or byte.size_level != 1:
		errors.append("Un golpe en MEGABYTE debe encoger a KILOBYTE sin perder vida.")
	byte.invulnerability = 0.0
	byte.take_damage(1.0, byte.global_position + Vector2(10, 0))
	if byte.health.current != hp or byte.size_level != 0:
		errors.append("Un golpe en KILOBYTE debe encoger a BYTE sin perder vida.")
	byte.invulnerability = 0.0
	byte.take_damage(1.0, byte.global_position + Vector2(10, 0))
	if byte.health.current != hp - 1.0:
		errors.append("En tamaño BYTE los golpes vuelven a quitar vida.")
	if GameState.byte_size != 0:
		errors.append("El tamaño de la partida debe seguir al de Byte al encogerse.")
	stage.queue_free()
	await tree.process_frame

func _check_carry_over(tree: SceneTree, errors: PackedStringArray) -> void:
	GameState.playing = true
	GameState.byte_size = 2
	var stage: Node2D = Node2D.new()
	tree.root.add_child(stage)
	var byte: PacketPlayer = StageBuilder.player(stage, Vector2(64, 296), 640)
	byte.set_physics_process(false)
	if byte.size_level != 2:
		errors.append("El tamaño debe conservarse al cambiar de escena durante la partida (nivel → jefe).")
	stage.queue_free()
	await tree.process_frame
	GameState.playing = false
	GameState.byte_size = 0

func _check_worm_flight(tree: SceneTree, errors: PackedStringArray) -> void:
	var stage: Node2D = Node2D.new()
	tree.root.add_child(stage)
	var worm: NetworkWorm = NetworkWorm.new()
	worm.position = Vector2(200, 289)
	stage.add_child(worm)
	var lowest: float = -INF
	var highest: float = INF
	for frame: int in range(90):
		await tree.physics_frame
		if frame < 2:
			continue  # Aún en el punto de colocación (invisible) antes de su primer avance.
		lowest = maxf(lowest, worm.global_position.y)
		highest = minf(highest, worm.global_position.y)
	# Byte salta 60 px (centro en y≈236) y el contacto es a <17 px: un salto normal pasa por debajo.
	if lowest >= 236.0 - 17.0:
		errors.append("El gusano debe volar por encima del alcance de un salto (y máx %.1f)." % lowest)
	# El cable del gusano tiene un arco de 8 px en el centro.
	if highest < 289.0 - worm.altitude - worm.bob_height - 9.0 or lowest - highest < 4.0:
		errors.append("El gusano debe flotar con un vaivén alrededor de su altura de vuelo.")
	stage.queue_free()
	await tree.process_frame

func _check_level_packets(tree: SceneTree, errors: PackedStringArray) -> void:
	GameState.checkpoint = Vector2(48, 296)
	var level: World1Level1 = LEVEL.instantiate() as World1Level1
	tree.root.add_child(level)
	var packets: Array[Node] = level.find_children("*", "", true, false).filter(
		func(node: Node) -> bool: return node is ExpansionPacket)
	if packets.size() != 2:
		errors.append("Cada nivel debe tener 2 paquetes de expansión (hay %d)." % packets.size())
	for packet: Node in packets:
		var y: float = (packet as Node2D).global_position.y
		# Flotan a la altura de un salto: fuera del paso a ras de suelo, dentro del alcance del salto.
		if y > 296.0 - 16.0 or y < 236.0 - 8.0:
			errors.append("Paquete de expansión en y=%.0f fuera del alcance de un salto." % y)
	level.queue_free()
	await tree.process_frame
