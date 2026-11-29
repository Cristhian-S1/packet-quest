extends RefCounted

var finished: bool = false
var errors: PackedStringArray = []

func check(ok: bool, message: String) -> void:
	if not ok:
		errors.append(message)

func run(tree: SceneTree) -> PackedStringArray:
	var player: PacketPlayer = PacketPlayer.new()
	tree.root.add_child(player)
	player.set_physics_process(false)
	player.shield_active = true
	player._update_shield(0.5)
	check(is_equal_approx(player.shield_meter, 80.0), "escudo consume 40 por segundo")
	player.receive_projectile(1, Vector2(10, 0), Vector2.LEFT)
	check(is_equal_approx(player.shield_meter, 65.0), "bloqueo cuesta 15")
	check(player.health.current == 3, "bloqueo frontal evita daño")
	player.receive_projectile(1, Vector2(-10, 0), Vector2.RIGHT)
	check(player.health.current == 2, "proyectil posterior causa daño")
	check(player.shield_meter == 65, "impacto posterior no consume escudo")
	player.invulnerability = 0
	player.hurt_left = 0
	player.shield_active = true
	player.shield_meter = 15
	player.receive_projectile(1, Vector2(10, 0), Vector2.LEFT)
	check(player.shield_meter == 0 and not player.shield_active, "escudo se rompe al agotarse")
	check(is_equal_approx(player.shield_broken, 2.0), "rotura dura dos segundos")
	player._physics_process(1.0)
	check(is_equal_approx(player.shield_broken, 1.0), "rotura cuenta tiempo")
	player._physics_process(1.0)
	check(is_zero_approx(player.shield_broken), "rotura termina tras dos segundos")
	check(is_equal_approx(player.dash_distance, 72.0), "dash de 72 px")
	check(is_equal_approx(player.dash_iframes, 0.15), "invulnerabilidad de dash 0,15 s")
	check(is_equal_approx(player.dash_cooldown, 0.6), "enfriamiento de dash 0,6 s")
	check(is_equal_approx(player.coyote_time, 0.1), "coyote 0,10 s")
	check(is_equal_approx(player.jump_buffer, 0.1), "buffer 0,10 s")
	player.free()
	await _check_directional_dash(tree)
	finished = true
	return errors

func _check_directional_dash(tree: SceneTree) -> void:
	var stage: Node2D = Node2D.new()
	tree.root.add_child(stage)
	StageBuilder.platform(stage, Vector2(0, 304), Vector2(640, 56))
	var byte: PacketPlayer = StageBuilder.player(stage, Vector2(120, 296), 640)
	for _frame: int in range(8):
		await tree.physics_frame
	check(byte.is_on_floor(), "el dash ascendente debe comenzar en el suelo")
	Input.action_press(&"aim_up")
	Input.action_press(&"move_right")
	Input.action_press(&"dash")
	for _frame: int in range(2):
		await tree.physics_frame
	Input.action_release(&"dash")
	check(byte.air_dash_used, "el dash ascendente desde el suelo gasta el dash aéreo")
	while byte.dash_left > 0.0:
		await tree.physics_frame
	check(byte.velocity.y == 0.0 and absf(byte.velocity.x) <= byte.speed,
		"al acabar el dash ascendente no queda velocidad vertical y x se limita a la carrera")
	byte.cooldown = 0.0
	var airborne: bool = not byte.is_on_floor()
	Input.action_press(&"dash")
	for _frame: int in range(2):
		await tree.physics_frame
	check(airborne and byte.dash_left == 0.0, "el segundo dash se rechaza antes de aterrizar, incluso sin enfriamiento")
	Input.action_release(&"dash")
	Input.action_release(&"aim_up")
	Input.action_release(&"move_right")

	for _frame: int in range(60):
		await tree.physics_frame
	var floor_y: float = byte.position.y
	byte.dash_distance = PacketPlayer.LONG_DASH_DISTANCE
	Input.action_press(&"jump")
	for _frame: int in range(22):
		await tree.physics_frame
	Input.action_press(&"aim_up")
	Input.action_press(&"dash")
	var highest: float = byte.position.y
	for _frame: int in range(60):
		await tree.physics_frame
		highest = minf(highest, byte.position.y)
	check(floor_y - highest > 140.0 and floor_y - highest < 176.0,
		"el salto con dash largo alcanza %.2f px y debe quedar por debajo del rack de 176 px" % (floor_y - highest))
	Input.action_release(&"dash")
	Input.action_release(&"aim_up")
	Input.action_release(&"jump")

	byte.position.y = 80.0
	byte.velocity = Vector2.ZERO
	byte.cooldown = 0.0
	byte.air_dash_used = false
	await tree.physics_frame
	Input.action_press(&"aim_down")
	Input.action_press(&"dash")
	for _frame: int in range(2):
		await tree.physics_frame
	Input.action_release(&"dash")
	check(byte.dash_left > 0.0, "el ensayo debe iniciar el dash descendente en el aire")
	while byte.dash_left > 0.0:
		await tree.physics_frame
	check(byte.velocity.y > byte.gravity / 60.0, "el dash descendente conserva la velocidad de caída")
	Input.action_release(&"aim_down")
	stage.queue_free()
	await tree.process_frame
