class_name PacketHUD
extends CanvasLayer

var player: PacketPlayer
var level_exit_x: float = 0.0
var canvas: Control
var info: Label
var notice: Label
var notice_time: float = 0.0
## Fotogramas de hit-stop restantes (no milisegundos: así es determinista con --fixed-fps).
var hit_stop_frames: int = 0
var death_shown: bool = false
var _stopping: bool = false
var _pause_key: String
var _swap_key: String
var _rush_clock: Label

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = get_tree().get_first_node_in_group("player") as PacketPlayer
	canvas = Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(_draw_hud)
	add_child(canvas)
	info = PQStyle.label_at(canvas, "", Vector2(384, 4), 11, PQStyle.EDGE)
	if GameState.boss_rush_active:
		_rush_clock = PQStyle.label_at(canvas, "", Vector2(263, 3), 15, PQStyle.AMBER)
		_rush_clock.name = "RushClock"
		PQStyle.label_at(canvas, "BOSS RUSH  %d/%d" % [GameState.current_world, GameState.WORLDS.size()],
			Vector2(263, 23), 9, PQStyle.BLUE.lightened(0.3))
	notice = PQStyle.label_at(canvas, "", Vector2(128, 328), 12, PQStyle.GREEN)
	Events.player_died.connect(_death)
	Events.checkpoint_reached.connect(_checkpoint)
	Events.core_collected.connect(_core)
	Events.impact.connect(_impact)
	if player != null:
		player.size_changed.connect(_size_changed)
	GameState.settings_changed.connect(_settings_changed)
	_settings_changed("")
	_update_level_progress()

func _physics_process(_delta: float) -> void:
	if not get_tree().paused:
		_update_level_progress()

func _update_level_progress() -> void:
	if level_exit_x > 0.0 and not GameState.in_boss and is_instance_valid(player):
		GameState.level_progress = clampf(player.position.x / level_exit_x, 0.0, 1.0)

func _process(delta: float) -> void:
	canvas.queue_redraw()
	var weapon_name: String = player.current_weapon().display_name.to_upper() if is_instance_valid(player) else "PAQUETE"
	if is_instance_valid(player) and player.weapon_slots.size() >= 2:
		weapon_name += "   ·   %s cambia" % _swap_key
	if _rush_clock != null:
		_rush_clock.text = StageStats.format_time(GameState.boss_rush_time)
		info.text = "%s\n%s pausa" % [weapon_name, _pause_key]
	else:
		info.text = "%s\nNÚCLEOS %02d   ·   %s pausa" % [
			weapon_name, int(GameState.data.get("data_cores", 0)), _pause_key]
	notice_time = maxf(0, notice_time - delta)
	notice.visible = notice_time > 0
	if hit_stop_frames > 0:
		hit_stop_frames -= 1
	if _stopping and hit_stop_frames == 0:
		_stopping = false
		GameState.restore_speed()

func _settings_changed(key: String) -> void:
	if key.is_empty() or key == "bindings":
		_pause_key = InputLabels.for_action(&"pause")
		_swap_key = InputLabels.for_action(&"swap_weapon")

func _draw_hud() -> void:
	canvas.draw_rect(Rect2(0, 0, 640, 42), Color(PQStyle.NIGHT, 0.96))
	canvas.draw_line(Vector2(16, 41), Vector2(624, 41), PQStyle.CHIP, 1)
	if not is_instance_valid(player):
		return
	canvas.draw_string(ThemeDB.fallback_font, Vector2(16, 14), player.size_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
		PQStyle.AMBER if player.size_level > 0 else PQStyle.CYAN)
	for index: int in range(int(player.health.max_health)):
		var height: float = 7 + index * 4
		canvas.draw_rect(Rect2(16 + index * 10, 34 - height, 7, height), PQStyle.CYAN if player.health.current > index else PQStyle.CHIP)
	canvas.draw_string(ThemeDB.fallback_font, Vector2(76, 14), "FIREWALL", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, PQStyle.GREEN)
	canvas.draw_rect(Rect2(76, 22, 88, 7), PQStyle.CHIP)
	canvas.draw_rect(Rect2(76, 22, 88 * player.shield_meter / player.shield_max, 7), PQStyle.RED if player.shield_broken > 0 else PQStyle.GREEN)
	canvas.draw_string(ThemeDB.fallback_font, Vector2(188, 14), "DASH", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, PQStyle.CYAN)
	canvas.draw_rect(Rect2(188, 22, 60, 7), PQStyle.CHIP)
	canvas.draw_rect(Rect2(188, 22, 60 * (1 - player.cooldown / player.dash_cooldown), 7), PQStyle.CYAN)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not get_tree().paused and not death_shown:
		get_viewport().set_input_as_handled()
		get_tree().paused = true
		add_child(preload("res://scenes/ui/PauseMenu.tscn").instantiate())

func _death() -> void:
	if death_shown or GameState.boss_rush_active:
		return
	death_shown = true
	_update_level_progress()
	get_tree().paused = true
	add_child(preload("res://scenes/ui/DeathScreen.tscn").instantiate())

func _checkpoint(_pos: Vector2) -> void:
	notice.add_theme_color_override("font_color", PQStyle.GREEN)
	notice.text = "Punto de restauración conectado"
	notice_time = 3

func _size_changed(level: int, grew: bool) -> void:
	var size_name: String = PacketPlayer.SIZE_NAMES[level]
	if grew:
		var damage: float = PacketPlayer.SIZE_DAMAGE[level]
		var factor: String = str(int(damage)) if is_equal_approx(damage, roundf(damage)) else str(damage).replace(".", ",")
		notice.text = "¡%s!  Daño ×%s  ·  aguanta un golpe" % [size_name, factor]
	else:
		notice.text = "Golpe absorbido  ·  vuelves a %s" % size_name
	notice.add_theme_color_override("font_color", PQStyle.AMBER if grew else PQStyle.RED)
	notice_time = 3

func _core(_id: StringName) -> void:
	notice.add_theme_color_override("font_color", PQStyle.GREEN)
	notice.text = "+1 núcleo de datos · Progreso guardado"
	notice_time = 3

func _impact(duration: float, _shake: float) -> void:
	if duration <= 0 or not is_inside_tree() or get_tree().paused:
		return
	hit_stop_frames = maxi(hit_stop_frames, ceili(duration * 60.0))
	_stopping = true
	Engine.time_scale = 0.05

func _exit_tree() -> void:
	GameState.restore_speed()
