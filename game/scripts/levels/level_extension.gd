class_name LevelExtension
extends Node2D

const FLOOR: float = 304.0
const ARENA_WIDTH: float = 224.0
const BOT: PackedScene = preload("res://scenes/enemies/BotDDoS.tscn")

class Section extends RefCounted:
	var start: float
	var finish: float
	var gap: Vector2
	var wave: WaveZone
	var vent: AirVent
	var ledge: ChipPlatform
	var laser: PortLaser
	var rule: RuleBar
	var cloud: CloudPlatform

var sections: Array[Section] = []
var arenas: Array[QuarantineArena] = []

static func append_to(level: Node2D, world: int, start: float, puzzle: float, end: float) -> LevelExtension:
	var extension: LevelExtension = LevelExtension.new()
	extension.name = &"LevelExtension"
	level.add_child(extension)
	extension._build(world, start, puzzle, end)
	return extension

func _build(world: int, start: float, puzzle: float, end: float) -> void:
	var span: float = floorf((puzzle - start - 540.0) / 3.0)
	var first: float = start + 260.0
	var second_gate: float = first + 2.0 * span + 8.0
	var last: float = second_gate + ARENA_WIDTH + 24.0
	_add_arena(world, 1, start + 24.0)
	_add_arena(world, 2, second_gate)
	_add_checkpoint(start + (28.0 if world == 2 else 5.0))
	_add_section(world, 0, first, first + span)
	_add_section(world, 1, first + span, first + 2.0 * span)
	_add_section(world, 2, last, puzzle - 24.0)
	if world == 5:
		_add_checkpoint(sections[1].gap.y + 15.0, FLOOR)
	else:
		_add_checkpoint(second_gate - 14.0)
	# Paquetes de expansión flotando a la altura de un salto: uno al empezar el nivel
	# y otro al salir de la segunda cuarentena. Hay que saltar a propósito para cogerlos.
	_add_expansion(1, Vector2(160.0, FLOOR - 58.0))
	_add_expansion(2, Vector2(second_gate + ARENA_WIDTH + 12.0, FLOOR - 58.0))
	var floor_start: float = start
	for section: Section in sections:
		if section.gap == Vector2.ZERO:
			continue
		_floor(floor_start, section.gap.x)
		floor_start = section.gap.y
	_floor(floor_start, end)
	queue_redraw()

func _floor(left: float, right: float) -> void:
	StageBuilder.platform(self, Vector2(left, FLOOR), Vector2(right - left, 56))

func _add_checkpoint(x: float, trigger_height: float = 40.0) -> void:
	var checkpoint: PacketCheckpoint = PacketCheckpoint.new()
	checkpoint.position = Vector2(x, 296)
	checkpoint.trigger_height = trigger_height
	add_child(checkpoint)

func _add_expansion(number: int, pos: Vector2) -> void:
	var packet: ExpansionPacket = ExpansionPacket.new()
	packet.name = "ExpansionPacket%d" % number
	packet.position = pos
	add_child(packet)

func _add_arena(world: int, number: int, x: float) -> void:
	var arena: QuarantineArena = QuarantineArena.new()
	arena.name = "Quarantine%d" % number
	arena.arena_id = StringName("w%d_quarantine_%d" % [world, number])
	arena.position = Vector2(x, FLOOR)
	arena.width = ARENA_WIDTH
	for wave: int in range(2):
		var enemies: Array[EnemyBase] = [
			_place(PopUp.new(), Vector2(118 + wave * 12, -8)),
			_place(PopUp.new(), Vector2(192 - wave * 6, -8)),
		]
		var flier: EnemyBase = BOT.instantiate() as EnemyBase if wave == 1 else PhishingDrone.new()
		enemies.append(_place(flier, Vector2(138, -61)))
		if world > 1:
			enemies.append(_place(PhishingDrone.new(), Vector2(183, -92)))
		arena.add_wave(enemies)
	add_child(arena)
	arenas.append(arena)

func _add_section(world: int, index: int, start: float, finish: float) -> void:
	var section: Section = Section.new()
	section.start = start
	section.finish = finish
	sections.append(section)
	match world:
		1:
			section.gap = Vector2(start + 38.0, start + 182.0)
			section.ledge = StageBuilder.platform(self, Vector2(section.gap.y, 288), Vector2(80, 16))
			_sign("Salto + dash", start, PQStyle.CYAN)
		2:
			section.gap = Vector2(start + 30.0, start + 278.0)
			section.wave = _wave(section.gap, 310.0, index * 0.8)
			_coverage(Vector2(section.gap.y + 20.0, 268), 40.0)
			_sign("Salta con la onda", start, PQStyle.CYAN)
		3:
			section.laser = _laser(start + 92.0, index * 0.7, true)
			section.rule = RuleBar.new()
			section.rule.position.x = start + 207.0
			section.rule.phase_offset = index * 0.9
			add_child(section.rule)
			StageBuilder.platform(self, Vector2(section.rule.position.x - 51.0, 256), Vector2(90, 10), 0, true)
			_sign("Puerto y barra de reglas", start, PQStyle.AMBER)
		4:
			if index == 1:
				section.gap = Vector2(start + 24.0, start + 288.0)
				section.vent = _crossflow(section.gap)
				_sign("Salta con la corriente", start, PQStyle.GREEN)
			else:
				var wall: float = start + 150.0
				section.vent = _lift(wall, 208.0, index * 0.7)
				section.ledge = StageBuilder.platform(self, Vector2(wall, 128), Vector2(80, FLOOR - 128))
				_sign("La corriente sube al rack", start, PQStyle.GREEN)
		5:
			section.gap = Vector2(start + 62.0, start + 326.0)
			section.wave = _wave(section.gap, 330.0, index * 0.8)
			_coverage(Vector2(section.gap.x - 50.0, 286))
			section.vent = _lift(section.gap.y + 107.0, 110.0, index * 0.7)
			section.cloud = CloudPlatform.new()
			section.cloud.position = Vector2(section.gap.y + 33.0, 270)
			section.cloud.phase_offset = index * 0.7
			add_child(section.cloud)
			section.laser = _laser(section.gap.y + 70.0, index * 0.7, false)
			_sign("Onda, nube y puerto", start, PQStyle.MAGENTA)
	_spawn_patrol(world, section)

func _spawn_patrol(world: int, section: Section) -> void:
	var end: float = section.finish - 10.0
	var lead: float = lerpf(section.start, end, 0.48)
	var ground: PopUp = PopUp.new()
	var ground_x: float = end if section.gap != Vector2.ZERO else lead
	var y: float = 296.0
	var rack: bool = world == 4 and section.ledge != null
	if rack:
		lead = section.ledge.position.x + 41.0
		ground_x = lead
		y = section.ledge.position.y - 8.0
	elif world == 1:
		ground_x = section.ledge.position.x + section.ledge.size.x - 12.0
		y = section.ledge.position.y - 8.0
	elif world == 2:
		ground_x = section.gap.y + 60.0
	var air_y: float = 186.0 if world in [2, 5] else (181.0 if rack else 207.0)
	var lead_y: float = section.ledge.position.y - 24.0 if rack else air_y
	add_child(_place(ground, Vector2(ground_x, y)))
	add_child(_place(PhishingDrone.new(), Vector2(lead, lead_y)))
	if world > 1:
		add_child(_place(PhishingDrone.new(), Vector2(end - 28.0, air_y - 12.0)))

func _wave(gap: Vector2, push: float, phase_offset: float) -> WaveZone:
	var wave: WaveZone = WaveZone.new()
	wave.position = Vector2((gap.x + gap.y) / 2.0 - 10.0, 214)
	wave.size = Vector2(gap.y - gap.x + 20.0, 180)
	wave.push = push
	wave.phase_offset = phase_offset
	add_child(wave)
	return wave

func _lift(wall: float, height: float, phase_offset: float) -> AirVent:
	var vent: AirVent = AirVent.new()
	vent.position = Vector2(wall - 40.0, FLOOR - height / 2.0)
	vent.size = Vector2(88, height)
	vent.push_up = 280.0
	vent.phase_offset = phase_offset
	add_child(vent)
	return vent

func _crossflow(gap: Vector2) -> AirVent:
	var vent: AirVent = AirVent.new()
	vent.position = Vector2((gap.x + gap.y) / 2.0, 214)
	vent.size = Vector2(gap.y - gap.x + 42.0, 180)
	vent.push_up = 0.0
	vent.push_right = 270.0
	add_child(vent)
	return vent

func _laser(x: float, phase_offset: float, gate: bool) -> PortLaser:
	var laser: PortLaser = PortLaser.new()
	laser.position = Vector2(x, FLOOR)
	laser.phase_offset = phase_offset
	laser.blocks_passage = gate
	if gate:
		laser.size.y = FLOOR
	add_child(laser)
	return laser

func _coverage(center: Vector2, platform_width: float = CoveragePlatform.SIZE.x) -> void:
	var router: Marker2D = Marker2D.new()
	router.position = center + Vector2(15, -38)
	add_child(router, true)
	var platform: CoveragePlatform = CoveragePlatform.new()
	platform.position = center
	platform.platform_size.x = platform_width
	platform.router = NodePath("../" + String(router.name))
	add_child(platform)
	var beacon: Label = PQStyle.label_at(self, "⌁", router.position - Vector2(4, 8), 15, PQStyle.CYAN)
	beacon.modulate.a = 0.8

func _sign(message: String, x: float, color: Color) -> void:
	var label: Label = PQStyle.label_at(self, message, Vector2(x, 91), 13, color)
	label.add_theme_color_override(&"font_outline_color", PQStyle.NIGHT)
	label.add_theme_constant_override(&"outline_size", 5)

func _draw() -> void:
	for section: Section in sections:
		var gap: Vector2 = section.gap
		if gap == Vector2.ZERO:
			continue
		draw_rect(Rect2(gap.x, FLOOR, gap.y - gap.x, 56), PQStyle.NIGHT)
		for x: int in range(int(gap.x) + 10, int(gap.y) - 4, 16):
			draw_line(Vector2(x - 5, 357), Vector2(x + 2, 349), Color(PQStyle.AMBER, 0.55), 2)
		for x: float in [gap.x - 10.0, gap.y + 10.0]:
			draw_line(Vector2(x - 6, 301), Vector2(x + 6, 301), PQStyle.AMBER, 2)

static func _place(enemy: EnemyBase, at: Vector2) -> EnemyBase:
	enemy.position = at
	return enemy
