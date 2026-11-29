class_name RepairPacket
extends Area2D

signal collected

const REPAIR_HEAL := 1.0
var _taken: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	add_child(PQStyle.box_shape(Vector2(18, 18)))
	body_entered.connect(_collect)

func _collect(body: Node2D) -> void:
	var byte: PacketPlayer = body as PacketPlayer
	if byte == null or _taken or byte.state == PacketPlayer.State.DEAD:
		return
	_taken = true
	byte.health.heal(REPAIR_HEAL)
	collected.emit()
	queue_free()

func _draw() -> void:
	draw_rect(Rect2(-9, -9, 18, 18), PQStyle.NIGHT)
	draw_rect(Rect2(-9, -9, 18, 18), PQStyle.GREEN, false, 2)
	draw_rect(Rect2(-5, -1, 10, 2), PQStyle.GREEN)
	draw_rect(Rect2(-1, -5, 2, 10), PQStyle.GREEN)
