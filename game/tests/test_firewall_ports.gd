extends RefCounted

const SCENE: PackedScene = preload("res://scenes/bosses/FirewallBoss.tscn")
const LANES: Array[float] = [288.0, 240.0, 184.0]

func run(tree: SceneTree) -> PackedStringArray:
	var errors: PackedStringArray = []
	var boss: FirewallBoss = SCENE.instantiate() as FirewallBoss
	tree.root.add_child(boss)
	boss.set_physics_process(false)
	var byte: PacketPlayer = boss.player
	byte.set_physics_process(false)
	var height: float = ((boss.core.get_child(0) as CollisionShape2D).shape as RectangleShape2D).size.y
	if height != FirewallBoss.PORT_SIZE + 16.0:
		errors.append("El núcleo necesita 16 px adicionales de alto.")
	boss._physics_process(1.2)
	for step: int in range(3):
		boss._phase_age = step * 2.8 + 0.95
		boss._update_ports()
		if not boss.core.invulnerable or not boss._port_warning:
			errors.append("F1: el aviso de 0,4 s debe preceder a la apertura.")
		boss._phase_age = step * 2.8 + 1.21
		boss._update_ports()
		if boss.core.invulnerable or boss.core.position.y != LANES[step]:
			errors.append("F1: el ciclo %d debe abrir en y=%.0f." % [step, LANES[step]])
		byte.position = Vector2(324, 249.0 if step > 0 else 297.0)
		if step == 2:
			byte.set_physics_process(true)
			for _frame: int in range(3):
				await tree.physics_frame
			Input.action_press(&"jump")
			for _frame: int in range(24):
				await tree.physics_frame
				if byte.position.y <= 194.0:
					break
			Input.action_release(&"jump")
			byte.set_physics_process(false)
		var y: float = byte.position.y
		var before: float = boss.health.current
		byte.aim = Vector2.RIGHT
		byte.muzzle.position = byte.aim * 13.0
		byte.shoot()
		for _frame: int in range(30):
			await tree.physics_frame
		if boss.health.current != before - 1.0:
			errors.append("El disparo horizontal desde y=%.0f debe llegar al núcleo." % y)
		boss._phase_age = step * 2.8 + 2.79
		boss._update_ports()
		if boss.core.invulnerable:
			errors.append("F1: la apertura debe durar 1,6 s.")
	boss.phase = 3
	for step: int in range(3):
		if step > 0:
			var switch_at: float = step * FirewallBoss.PORT_TIME
			boss._phase_age = switch_at - 0.41
			boss._update_ports()
			if boss._port_warning:
				errors.append("F3: el aviso no debe comenzar antes de los últimos 0,4 s.")
			boss._phase_age = switch_at - 0.39
			boss._update_ports()
			if not boss._port_warning or boss._warning_y != LANES[step % 2] or boss._port_y != LANES[(step - 1) % 2]:
				errors.append("F3: el aviso anuncia el siguiente carril con el hueco actual aún abierto.")
			byte.position = Vector2(490, 296 if step == 1 else LANES[1])
			byte.invulnerability = 0.0
			var hp: float = byte.health.current
			boss._wall_contact()
			if byte.health.current != hp or byte.position.x != 490.0:
				errors.append("F3: durante el aviso Byte puede seguir en el puerto que va a cerrar.")
			boss._phase_age = switch_at + 0.01
			boss._update_ports()
			boss._wall_contact()
			if byte.health.current != hp or byte.position.x + 5.0 >= boss._wall.position.x:
				errors.append("F3: el cambio debe sacar a Byte del ladrillo sin quitarle PV.")
			byte.position.x = 490.0
			boss._phase_age = switch_at + 0.24
			boss._update_ports()
			boss._wall_contact()
			if byte.health.current != hp or byte.position.x + 5.0 >= boss._wall.position.x:
				errors.append("F3: el empuje sin daño debe seguir activo a los 0,24 s.")
			byte.health.reset()
		boss._phase_age = step * FirewallBoss.PORT_TIME + 0.26
		boss._update_ports()
		var lane: float = LANES[step % 2]
		if boss.core.position.y != lane or boss.core.invulnerable:
			errors.append("F3: el puerto debe alternar bajo/medio.")
		byte.position = Vector2(476, lane)
		byte.invulnerability = 0.0
		var before: float = byte.health.current
		boss._wall_contact()
		if byte.health.current != before:
			errors.append("F3: el hueco abierto debe proteger del contacto.")
		byte.position.y = LANES[1 - step % 2]
		boss._wall_contact()
		if byte.health.current != before - 1.0:
			errors.append("F3: el carril cerrado debe dañar al contacto.")
		byte.health.reset()
	boss.queue_free()
	await tree.process_frame
	await _measure_packet(tree, errors)
	return errors

func _measure_packet(tree: SceneTree, errors: PackedStringArray) -> void:
	const DT: float = 1.0 / 60.0
	var boss: FirewallBoss = SCENE.instantiate() as FirewallBoss
	tree.root.add_child(boss)
	boss.set_physics_process(false)
	var byte: PacketPlayer = boss.player
	byte.set_physics_process(false)
	byte.invulnerability = INF
	byte.aim = Vector2.RIGHT
	byte.muzzle.position = byte.aim * 13.0
	var shots: int = 0
	for frame: int in range(1, 90 * 60 + 1):
		await tree.physics_frame
		if boss._state == FirewallBoss.State.DEFEATED:
			print("Firewall (Paquete, puntería ideal): %.2f s, %d disparos" % [(frame - 1) * DT, shots])
			if shots != int(FirewallBoss.MAX_HEALTH):
				errors.append("La medición requiere un impacto por disparo.")
			break
		boss._physics_process(DT)
		byte.shoot_wait = maxf(0.0, byte.shoot_wait - DT)
		if boss.core.invulnerable or byte.shoot_wait > 0.0001:
			continue
		var cycle: float = fposmod(boss._phase_age,
			FirewallBoss.PORT_CYCLE if boss.phase == 1 else FirewallBoss.PORT_TIME)
		var end: float = FirewallBoss.PORT_CYCLE if boss.phase == 1 else FirewallBoss.PORT_TIME
		var start: float = FirewallBoss.PORT_CYCLE - FirewallBoss.INTRO_PORT_TIME if boss.phase == 1 else 0.0
		if cycle - start <= 2.0 * DT or end - cycle <= 7.0 * DT:
			continue
		# Posición ideal de tiro para aislar la ventana de daño y la cadencia.
		byte.position = Vector2(boss._wall.position.x - 20.0, boss._port_y)
		byte.shoot()
		shots += 1
	if boss._state != FirewallBoss.State.DEFEATED:
		errors.append("El Paquete debe vencer al Firewall en menos de 90 s.")
	boss.queue_free()
	await tree.process_frame
