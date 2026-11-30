class_name ExpansionPacket
extends Area2D
## Paquete de expansión: hace crecer a Byte un tamaño (Byte → Kilobyte → Megabyte).
## En Megabyte recarga el firewall. Reaparece al recargar el nivel, como los enemigos.

signal collected

var age: float = 0.0
var _taken: bool = false
var _player: PacketPlayer

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	add_child(PQStyle.box_shape(Vector2(18, 18)))
	body_entered.connect(_collect)

func _process(delta: float) -> void:
	age += delta
	queue_redraw()

func _collect(body: Node2D) -> void:
	var byte: PacketPlayer = body as PacketPlayer
	if byte == null or _taken or byte.state == PacketPlayer.State.DEAD:
		return
	_taken = true
	byte.grow()
	collected.emit()
	queue_free()

## Lo que dará al recogerlo: +KB, +MB o FW (recarga del firewall).
func label() -> String:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as PacketPlayer if is_inside_tree() else null
	var level: int = _player.size_level if _player != null else 0
	return ["+KB", "+MB", "+FW"][clampi(level, 0, 2)]

func _draw() -> void:
	var bob: Vector2 = Vector2(0, roundf(sin(age * 3.0) * 2.0))
	var pulse: float = 0.5 + 0.5 * sin(age * 5.0)
	var pin: Color = PQStyle.AMBER.darkened(0.35)
	draw_circle(bob, 14.0, Color(PQStyle.AMBER, 0.08 + 0.08 * pulse))
	for index: int in range(3):
		draw_rect(Rect2(bob + Vector2(-6 + index * 5, -12), Vector2(2, 3)), pin)
		draw_rect(Rect2(bob + Vector2(-6 + index * 5, 9), Vector2(2, 3)), pin)
	draw_rect(Rect2(bob + Vector2(-9, -9), Vector2(18, 18)), PQStyle.NIGHT)
	draw_rect(Rect2(bob + Vector2(-9, -9), Vector2(18, 18)), PQStyle.AMBER, false, 2.0)
	var arrow: PackedVector2Array = [bob + Vector2(0, -6), bob + Vector2(5, -1), bob + Vector2(-5, -1)]
	draw_colored_polygon(arrow, PQStyle.AMBER)
	draw_rect(Rect2(bob + Vector2(-2, -1), Vector2(4, 6)), PQStyle.AMBER)
	draw_rect(Rect2(bob + Vector2(-1, -4), Vector2(2, 1)), Color.WHITE)
	draw_string(ThemeDB.fallback_font, bob + Vector2(-9, -15), label(), HORIZONTAL_ALIGNMENT_LEFT,
		-1, 8, Color(PQStyle.AMBER, 0.9))
