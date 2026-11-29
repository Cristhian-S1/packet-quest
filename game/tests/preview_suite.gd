extends RefCounted

var tree: SceneTree

func snap(file: String, directory: String = "res://validation") -> Error:
	await tree.process_frame
	await RenderingServer.frame_post_draw
	return tree.root.get_texture().get_image().save_png(directory.path_join(file + ".png"))

func capture_m13(scene_tree: SceneTree, before: bool) -> void:
	tree = scene_tree
	var gallery: RefCounted = load("res://tests/preview_m13.gd").new()
	await gallery.call("capture", self, tree, before)

func capture_m15(scene_tree: SceneTree) -> void:
	tree = scene_tree
	GameState.data = SaveManager.defaults()
	GameState.data["unlocked_boss_rush"] = true
	GameState.boss_rush_defeated = GameState.WORLDS.size()
	GameState.boss_rush_time = 173.82
	GameState.boss_rush_record = true
	GameState.data["stats"]["boss_rush"] = {"best_bosses": GameState.boss_rush_defeated,
		"best_time_s": GameState.boss_rush_time}
	GameState.change_scene(GameState.BOSS_RUSH_RESULTS)
	await tree.scene_changed
	var result: Error = await snap("bossrush", "res://../docs/capturas")
	if result != OK:
		push_error("No se pudo guardar bossrush.png (%d)" % result)
	tree.quit(0 if result == OK else 1)

func capture_m16(scene_tree: SceneTree) -> void:
	tree = scene_tree
	GameState.playing = false
	GameState.data = SaveManager.defaults()
	GameState.checkpoint = Vector2(48, 296)
	GameState.quarantine_rewards.clear()
	var directory: String = ProjectSettings.globalize_path("res://../docs/capturas/m16").simplify_path()
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		tree.quit(1)
		return
	var failures: int = 0
	for index: int in range(GameState.WORLDS.size()):
		var packed: PackedScene = load(GameState.WORLDS[index]["level"]) as PackedScene
		var level: Node2D = packed.instantiate() as Node2D
		tree.root.add_child(level)
		var byte: PacketPlayer = level.get("player") as PacketPlayer
		var route: LevelExtension = level.get("extension") as LevelExtension
		var section: LevelExtension.Section = route.sections[0]
		byte.invulnerability = 10.0
		match index:
			0:
				byte.position = route.arenas[0].position + Vector2(50, -8)
			1:
				byte.position = Vector2(section.gap.x - 37.0, 296)
			2:
				byte.position = Vector2(section.rule.position.x - 39.0, 296)
				section.rule._age = 1.7
			3:
				byte.position = Vector2(section.vent.position.x, 292)
			4:
				byte.position = Vector2(section.gap.y + 21.0, 239)
		byte.camera.reset_smoothing()
		byte.camera.force_update_scroll()
		var frames: int = 25 if index == 3 else 10
		for _frame: int in range(frames):
			await tree.physics_frame
		if await snap("nivel-%d" % (index + 1), directory) != OK:
			failures += 1
		level.queue_free()
		await tree.process_frame
	var boss: FirewallBoss = preload("res://scenes/bosses/FirewallBoss.tscn").instantiate() as FirewallBoss
	tree.root.add_child(boss)
	boss.set_physics_process(false)
	boss._physics_process(1.2)
	boss._phase_age = 1.55
	boss._update_ports()
	boss.player.position.x = 368.0
	boss.queue_redraw()
	if await snap("firewall-puerto-bajo", directory) != OK:
		failures += 1
	tree.quit(0 if failures == 0 else 1)

func capture_options(scene_tree: SceneTree) -> void:
	tree = scene_tree
	GameState.data = SaveManager.defaults()
	var main: Node = preload("res://scenes/main/Main.tscn").instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	var pilot: BotPilot = BotPilot.new(tree)
	await pilot.key_tap(KEY_RIGHT)
	await pilot.confirm()
	if main.get_node_or_null("OptionsMenu") == null:
		push_error("No se pudo abrir la pantalla de opciones para la captura")
		tree.quit(1)
		return
	var directory: String = ProjectSettings.globalize_path("res://../docs/capturas").simplify_path()
	var result: Error = await snap("options", directory)
	if result != OK:
		push_error("Error al guardar options.png (%d)" % result)
	tree.quit(0 if result == OK else 1)

func capture(scene_tree: SceneTree) -> void:
	tree = scene_tree
	var state: Node = tree.root.get_node("GameState")
	var manager: Node = tree.root.get_node("SaveManager")
	manager.set("save_path", "user://preview_session.json")
	state.set("data", manager.call("defaults"))
	var menu: Node = load("res://scenes/main/Main.tscn").instantiate()
	tree.root.add_child(menu)
	await snap("01-menu")
	menu.queue_free()
	await tree.process_frame
	state.set("checkpoint", Vector2(48, 296))
	var world: World1Level1 = load("res://scenes/levels/World1Level1.tscn").instantiate() as World1Level1
	tree.root.add_child(world)
	await snap("02-level")
	world.player.global_position = Vector2(2430, 296)
	await snap("03-puzzle")
	world.queue_free()
	await tree.process_frame
	var boss: RouterBoss = load("res://scenes/bosses/RouterBoss.tscn").instantiate() as RouterBoss
	tree.root.add_child(boss)
	boss.state = RouterBoss.State.TELEGRAPH
	boss.attack = &"B"
	boss.card.visible = false
	boss.timer = 0.8
	await snap("04-boss")
	boss.queue_free()
	await tree.process_frame
	tree.quit()

func capture_m8(scene_tree: SceneTree) -> void:
	tree = scene_tree
	var state: Node = tree.root.get_node("GameState")
	var manager: Node = tree.root.get_node("SaveManager")
	manager.set("save_path", "res://validation/preview_m8_session.json")
	state.set("data", manager.call("defaults"))
	state.set("checkpoint", Vector2(899, 241))
	var directory: String = ProjectSettings.globalize_path("res://../docs/capturas").simplify_path()
	var world: World2Level1 = preload("res://scenes/levels/World2Level1.tscn").instantiate() as World2Level1
	tree.root.add_child(world)
	var level_result: Error = await snap("level2", directory)
	world.queue_free()
	await tree.process_frame

	var queen: WifiQueenBoss = preload("res://scenes/bosses/WifiQueenBoss.tscn").instantiate() as WifiQueenBoss
	tree.root.add_child(queen)
	queen.set_physics_process(false)
	queen.player.set_physics_process(false)
	queen._physics_process(1.2)
	queen.take_damage(27.0, Vector2.ZERO)
	queen._physics_process(2.4)
	queen.take_damage(27.0, Vector2.ZERO)
	queen._physics_process(2.4)
	queen.player.position = Vector2(96, 296)
	queen.player.interact()
	queen._physics_process(0.55)
	var boss_result: Error = await snap("boss2", directory)
	if level_result != OK or boss_result != OK:
		push_error("Error al guardar las capturas M8 (%d, %d)" % [level_result, boss_result])
		tree.quit(1)
	else:
		print("CAPTURAS M8: level2.png y boss2.png")
		tree.quit()

func capture_m9(scene_tree: SceneTree) -> void:
	tree = scene_tree
	var state: Node = tree.root.get_node("GameState")
	var manager: Node = tree.root.get_node("SaveManager")
	manager.set("save_path", "res://validation/preview_m9_session.json")
	state.set("data", manager.call("defaults"))
	state.set("checkpoint", Vector2(819, 296))
	var directory: String = ProjectSettings.globalize_path("res://../docs/capturas").simplify_path()
	var stage: World3Level1 = preload("res://scenes/levels/World3Level1.tscn").instantiate() as World3Level1
	tree.root.add_child(stage)
	await tree.create_timer(1.72).timeout
	var level_result: Error = await snap("level3", directory)
	stage.queue_free()
	await tree.process_frame

	var boss: FirewallBoss = preload("res://scenes/bosses/FirewallBoss.tscn").instantiate() as FirewallBoss
	tree.root.add_child(boss)
	boss.set_physics_process(false)
	boss.player.set_physics_process(false)
	boss._physics_process(1.2)
	boss._physics_process(1.61)
	boss.core.take_damage(36.0, Vector2.ZERO)
	boss._physics_process(2.4)
	boss.player.position = Vector2(132, 249)
	boss._physics_process(0.1)
	boss._physics_process(0.8)
	boss.player.position = Vector2(167, 296)
	boss._physics_process(0.32)
	var boss_result: Error = await snap("boss3", directory)
	if level_result != OK or boss_result != OK:
		push_error("Error al guardar las capturas M9 (%d, %d)" % [level_result, boss_result])
		tree.quit(1)
	else:
		print("CAPTURAS M9: level3.png y boss3.png")
		tree.quit()

func capture_m10(scene_tree: SceneTree) -> void:
	tree = scene_tree
	SaveManager.save_path = "res://.godot/preview_m10_session.json"
	GameState.data = SaveManager.defaults()
	GameState.checkpoint = Vector2(170, 296)
	var directory: String = ProjectSettings.globalize_path("res://../docs/capturas").simplify_path()
	var stage: World4Level1 = preload("res://scenes/levels/World4Level1.tscn").instantiate() as World4Level1
	tree.root.add_child(stage)
	await tree.create_timer(0.2).timeout
	var level_result: Error = await snap("level4", directory)
	stage.queue_free()
	await tree.process_frame

	var boss: TrojanBoss = preload("res://scenes/bosses/TrojanBoss.tscn").instantiate() as TrojanBoss
	tree.root.add_child(boss)
	boss.set_physics_process(false)
	boss.player.set_physics_process(false)
	boss.player.position = Vector2(364, 296)
	boss._physics_process(1.2)
	for damage: float in [45.0, 45.0]:
		boss._physics_process(0.6)
		boss._physics_process(0.6)
		boss.body.take_damage(damage, Vector2.ZERO)
		boss._physics_process(2.4)
	boss._physics_process(0.6)
	boss._physics_process(0.6)
	var boss_result: Error = await snap("boss4", directory)
	if level_result != OK or boss_result != OK:
		push_error("Error al guardar las capturas M10 (%d, %d)" % [level_result, boss_result])
		tree.quit(1)
	else:
		print("CAPTURAS M10: level4.png y boss4.png")
		tree.quit()

func capture_m11(scene_tree: SceneTree) -> void:
	tree = scene_tree
	SaveManager.save_path = "res://.godot/preview_m11_session.json"
	GameState.data = SaveManager.defaults()
	GameState.checkpoint = Vector2(168, 296)
	var directory: String = ProjectSettings.globalize_path("res://../docs/capturas").simplify_path()
	var stage: World5Level1 = preload("res://scenes/levels/World5Level1.tscn").instantiate() as World5Level1
	tree.root.add_child(stage)
	await tree.create_timer(0.65).timeout
	var level_result: Error = await snap("level5", directory)
	stage.queue_free()
	await tree.process_frame

	var boss: MalwarexBoss = preload("res://scenes/bosses/MalwarexBoss.tscn").instantiate() as MalwarexBoss
	tree.root.add_child(boss)
	boss.set_physics_process(false)
	boss.player.set_physics_process(false)
	boss.player.position = Vector2(285, 249)
	boss.player.reset_physics_interpolation()
	boss._physics_process(1.2)
	for _phase: int in range(2):
		boss.body.take_damage(50.0, Vector2.ZERO)
		boss._physics_process(StageBuilder.BOSS_TRANSITION_TIME)
	boss.network_nodes[0].interact()
	boss._physics_process(0.7)
	await tree.create_timer(1.15).timeout
	var boss_result: Error = await snap("boss5", directory)
	boss.queue_free()
	await tree.process_frame

	GameState.data["data_cores"] = 8
	GameState.data["stats"] = {"deaths": {"nivel_5_1": 2, "malwarex": 3}, "play_time_s": 1273.0}
	var credits: CreditsScreen = preload("res://scenes/ui/CreditsScreen.tscn").instantiate() as CreditsScreen
	tree.root.add_child(credits)
	var credits_result: Error = await snap("credits", directory)
	if level_result != OK or boss_result != OK or credits_result != OK:
		push_error("Error al guardar las capturas M11 (%d, %d, %d)" % [level_result, boss_result, credits_result])
		tree.quit(1)
	else:
		print("CAPTURAS M11: level5.png, boss5.png y credits.png")
		tree.quit()
