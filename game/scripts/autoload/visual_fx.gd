extends Node
## Capa visual "realista": iluminación del mundo, bloom de neón, grano y partículas
## (chispas, explosiones, polvo y motas ambientales). Solo decora: no cambia la lógica,
## y en modo headless no crea nada para que las pruebas sigan siendo deterministas.

const WORLD_LIGHT: String = "res://shaders/world_light.gdshader"
const FINAL_BLOOM: String = "res://shaders/final_bloom.gdshader"
const LIGHT_LAYER: int = 5
const FINAL_LAYER: int = 128
const AMBIENT_LEVEL: float = 0.66
const PLAYER_LIGHT: float = 0.95
const MOTE_GROUP: StringName = &"fx_motes"

var enabled: bool = false
var _light_material: ShaderMaterial
var _final_material: ShaderMaterial
var _light_strength: float = 0.0
var _additive: CanvasItemMaterial
var _streak: Texture2D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = DisplayServer.get_name() != "headless"
	if not enabled:
		return
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	# Chispa alargada de 2 × 5 px que se orienta según su velocidad.
	var streak: Image = Image.create(2, 5, false, Image.FORMAT_RGBA8)
	streak.fill(Color.WHITE)
	_streak = ImageTexture.create_from_image(streak)
	_light_material = _screen_pass("WorldLight", LIGHT_LAYER, WORLD_LIGHT)
	_final_material = _screen_pass("FinalBloom", FINAL_LAYER, FINAL_BLOOM)
	GameState.settings_changed.connect(func(_key: String) -> void: _apply_settings())
	_apply_settings()
	GameState.settings_changed.connect(_apply_window_mode)
	_apply_window_mode("")

## Pantalla completa sin bordes según el ajuste guardado. Con escala entera, en una pantalla
## de 2560×1600 el juego se dibuja a ×4 (2560×1440) en lugar de ×2.
func _apply_window_mode(key: String) -> void:
	if not (key.is_empty() or key == "fullscreen"):
		return
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN \
		if bool(GameState.settings.get("fullscreen", false)) else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)

## F11 o Alt+Intro alternan la pantalla completa en cualquier momento, también en pausa.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
		get_viewport().set_input_as_handled()
		GameState.update_setting("fullscreen", not bool(GameState.settings.get("fullscreen", false)))

func _screen_pass(pass_name: String, index: int, shader_path: String) -> ShaderMaterial:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = pass_name
	layer.layer = index
	add_child(layer)
	# Copia la pantalla justo antes de esta pasada para leer lo ya dibujado.
	var copy: BackBufferCopy = BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	layer.add_child(copy)
	var rect: ColorRect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load(shader_path) as Shader
	rect.material = material
	layer.add_child(rect)
	return material

func _apply_settings() -> void:
	var calm: bool = GameState.reduce_flashes
	_final_material.set_shader_parameter(&"bloom", 0.5 if calm else 0.85)
	_final_material.set_shader_parameter(&"grain_speed", 0.0 if calm else 1.0)
	_light_material.set_shader_parameter(&"aberration", 0.0 if calm else 0.55)

func _process(delta: float) -> void:
	if not enabled:
		return
	var view: Rect2 = get_viewport().get_visible_rect()
	var player: PacketPlayer = get_tree().get_first_node_in_group(&"player") as PacketPlayer
	var target: float = 0.0
	if player != null and player.is_visible_in_tree():
		var canvas_pos: Vector2 = player.get_global_transform_with_canvas().origin + Vector2(0, -4)
		_light_material.set_shader_parameter(&"light_pos", canvas_pos / view.size)
		if player.state != PacketPlayer.State.DEAD:
			target = PLAYER_LIGHT + (0.18 if player.art_shot_left > 0.0 else 0.0)
		_ensure_motes(player)
	_light_strength = move_toward(_light_strength, target, delta * 3.0)
	_light_material.set_shader_parameter(&"light_strength", _light_strength)
	# Sin jugador (menús y mapa) no se oscurece la escena.
	_light_material.set_shader_parameter(&"ambient", AMBIENT_LEVEL if player != null else 1.0)
	_light_material.set_shader_parameter(&"aspect", view.size.x / maxf(view.size.y, 1.0))

## Chispas de impacto en la dirección `normal` (rebote).
func sparks(at: Vector2, normal: Vector2, color: Color, amount: int = 7) -> void:
	if not enabled:
		return
	var direction: Vector2 = normal if normal != Vector2.ZERO else Vector2.UP
	var burst: CPUParticles2D = _burst(at, amount, 0.26, 6)
	_as_streaks(burst)
	burst.direction = direction
	burst.spread = 50.0
	burst.initial_velocity_min = 60.0
	burst.initial_velocity_max = 135.0
	burst.gravity = Vector2(0, 340)
	burst.damping_min = 260.0
	burst.damping_max = 380.0
	burst.scale_amount_min = 0.8
	burst.scale_amount_max = 1.2
	burst.scale_amount_curve = _fade_curve()
	burst.color_ramp = _ramp(Color.WHITE, color)
	_launch(burst)

## Explosión con destello, chispas y humo. `size` escala la cantidad y el alcance.
func explosion(at: Vector2, color: Color, size: float = 1.0) -> void:
	if not enabled:
		return
	var calm: bool = GameState.reduce_flashes
	var flash: FlashRing = FlashRing.new()
	flash.position = at
	flash.color = color
	flash.radius = 18.0 * size
	flash.strength = 0.35 if calm else 0.8
	flash.z_index = 6
	if not _spawn(flash):
		return
	var sparks_burst: CPUParticles2D = _burst(at, int(16 * size), 0.5, 6)
	_as_streaks(sparks_burst)
	sparks_burst.spread = 180.0
	sparks_burst.initial_velocity_min = 70.0 * sqrt(size)
	sparks_burst.initial_velocity_max = 160.0 * sqrt(size)
	sparks_burst.gravity = Vector2(0, 240)
	sparks_burst.damping_min = 240.0 / sqrt(size)
	sparks_burst.damping_max = 320.0 / sqrt(size)
	sparks_burst.scale_amount_min = 0.9
	sparks_burst.scale_amount_max = 1.5
	sparks_burst.scale_amount_curve = _fade_curve()
	sparks_burst.color_ramp = _ramp(Color.WHITE, color)
	_launch(sparks_burst)
	var smoke: CPUParticles2D = _burst(at, int(8 * size), 0.95, 4)
	smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 4.0 * size
	smoke.spread = 180.0
	smoke.initial_velocity_min = 10.0
	smoke.initial_velocity_max = 30.0 * sqrt(size)
	smoke.gravity = Vector2(0, -30)
	smoke.damping_min = 25.0
	smoke.damping_max = 40.0
	smoke.scale_amount_min = 5.0 * sqrt(size)
	smoke.scale_amount_max = 9.0 * sqrt(size)
	smoke.scale_amount_curve = _grow_curve()
	smoke.color_ramp = _ramp(Color(color.lerp(Color.WHITE, 0.25), 0.5), Color(0.42, 0.46, 0.6, 0.32))
	_launch(smoke)

## Destello y chispas ascendentes al recoger una mejora (crecer a Kilobyte/Megabyte).
func power_up(at: Vector2, color: Color) -> void:
	if not enabled:
		return
	var flash: FlashRing = FlashRing.new()
	flash.position = at
	flash.color = color
	flash.radius = 26.0
	flash.strength = 0.35 if GameState.reduce_flashes else 0.75
	flash.z_index = 6
	if not _spawn(flash):
		return
	var rise: CPUParticles2D = _burst(at + Vector2(0, 6), 18, 0.6, 6)
	_as_streaks(rise)
	rise.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rise.emission_rect_extents = Vector2(9, 2)
	rise.direction = Vector2.UP
	rise.spread = 25.0
	rise.initial_velocity_min = 60.0
	rise.initial_velocity_max = 130.0
	rise.gravity = Vector2(0, 40)
	rise.damping_min = 90.0
	rise.damping_max = 150.0
	rise.scale_amount_min = 0.9
	rise.scale_amount_max = 1.4
	rise.scale_amount_curve = _fade_curve()
	rise.color_ramp = _ramp(Color.WHITE, color)
	_launch(rise)

## Polvo al aterrizar, saltar o iniciar un dash. `push` sesga la dirección.
func dust(at: Vector2, amount: int = 6, push: Vector2 = Vector2.ZERO) -> void:
	if not enabled:
		return
	var puff: CPUParticles2D = _burst(at, amount, 0.45, 2)
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	puff.emission_rect_extents = Vector2(5, 1)
	puff.direction = (Vector2.UP + push).normalized()
	puff.spread = 80.0 if push == Vector2.ZERO else 35.0
	puff.initial_velocity_min = 18.0
	puff.initial_velocity_max = 55.0 + push.length() * 40.0
	puff.gravity = Vector2(0, -12)
	puff.damping_min = 70.0
	puff.damping_max = 110.0
	puff.scale_amount_min = 2.0
	puff.scale_amount_max = 3.5
	puff.scale_amount_curve = _fade_curve()
	puff.color_ramp = _ramp(Color(0.72, 0.8, 0.92, 0.6), Color(0.45, 0.52, 0.66, 0.35))
	_launch(puff)

func _burst(at: Vector2, amount: int, lifetime: float, depth: int) -> CPUParticles2D:
	var burst: CPUParticles2D = CPUParticles2D.new()
	burst.position = at
	burst.z_index = depth
	burst.amount = maxi(1, int(amount * (0.6 if GameState.reduce_flashes else 1.0)))
	burst.lifetime = lifetime
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.randomness = 0.4
	burst.lifetime_randomness = 0.35
	burst.local_coords = false
	burst.finished.connect(burst.queue_free)
	return burst

func _as_streaks(burst: CPUParticles2D) -> void:
	burst.material = _additive
	burst.texture = _streak
	burst.particle_flag_align_y = true

func _launch(burst: CPUParticles2D) -> void:
	if _spawn(burst):
		burst.emitting = true

func _spawn(node: Node2D) -> bool:
	var scene: Node = get_tree().current_scene
	if scene == null or not scene is CanvasItem:
		node.free()
		return false
	scene.add_child(node)
	return true

## Motas de polvo flotando en la luz: una sola fuente por escena que sigue a la cámara.
func _ensure_motes(player: PacketPlayer) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or not player.is_inside_tree() or not scene.is_ancestor_of(player):
		return
	var motes: CPUParticles2D = scene.get_node_or_null(^"FxMotes") as CPUParticles2D
	if motes == null:
		motes = CPUParticles2D.new()
		motes.name = "FxMotes"
		motes.add_to_group(MOTE_GROUP)
		motes.z_index = 3
		motes.amount = 42
		motes.lifetime = 7.0
		motes.preprocess = 7.0
		motes.local_coords = false
		motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		motes.emission_rect_extents = Vector2(340, 190)
		motes.direction = Vector2.UP
		motes.spread = 180.0
		motes.initial_velocity_min = 2.0
		motes.initial_velocity_max = 9.0
		motes.gravity = Vector2(0, -2.5)
		motes.scale_amount_min = 1.0
		motes.scale_amount_max = 1.6
		var ramp: Gradient = Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
		ramp.colors = PackedColorArray([Color(0.7, 0.95, 1.0, 0.0), Color(0.7, 0.95, 1.0, 0.32),
			Color(0.7, 0.95, 1.0, 0.22), Color(0.7, 0.95, 1.0, 0.0)])
		motes.color_ramp = ramp
		motes.material = _additive
		scene.add_child(motes)
	motes.global_position = player.camera.get_screen_center_position()

static func _ramp(start: Color, end: Color) -> Gradient:
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	ramp.colors = PackedColorArray([start, end, Color(end, 0.0)])
	return ramp

static func _fade_curve() -> Curve:
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.2))
	return curve

static func _grow_curve() -> Curve:
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.4))
	curve.add_point(Vector2(1.0, 1.0))
	return curve

## Destello circular que se expande y se apaga en 0,22 s.
class FlashRing extends Node2D:
	const LIFETIME: float = 0.22
	var color: Color = Color.WHITE
	var radius: float = 18.0
	var strength: float = 0.8
	var _age: float = 0.0

	func _ready() -> void:
		var additive: CanvasItemMaterial = CanvasItemMaterial.new()
		additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = additive

	func _process(delta: float) -> void:
		_age += delta
		if _age >= LIFETIME:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t: float = _age / LIFETIME
		var fade: float = (1.0 - t) * strength
		draw_circle(Vector2.ZERO, radius * (0.35 + t * 0.4), Color(Color.WHITE, fade * 0.7))
		draw_circle(Vector2.ZERO, radius * (0.6 + t * 0.6), Color(color, fade * 0.35))
		draw_arc(Vector2.ZERO, radius * (0.5 + t * 1.3), 0.0, TAU, 32, Color(color, fade), 2.0)
