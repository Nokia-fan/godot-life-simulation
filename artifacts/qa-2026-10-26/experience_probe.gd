extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var ui = load("res://scenes/main.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://artifacts/qa-2026-10-26/before.png")
	print("UI_VIEWPORT ", root.size)
	find_overflow(ui)
	ui.actor_selector.select(1)
	ui.actor_selector.item_selected.emit(1)
	ui._on_reset()
	print("RESET_SELECTOR ", ui.actor_selector.get_item_metadata(ui.actor_selector.selected), " actual=", ui.simulation.player_actor_id)
	ui.autonomy_toggle.button_pressed = true
	ui._on_sealed_room()
	print("SEALED_CONTROL id=", ui.simulation.player_actor_id, " toggle=", ui.autonomy_toggle.button_pressed)
	ui._on_building_demo()
	print("BUILDING_CONTROL id=", ui.simulation.player_actor_id)
	var sim = LifeSimulation.new()
	sim.set_player_control("bo", false)
	var t = sim.minute
	var loc = sim.actors["bo"]["location"]
	var result = sim.player_travel("厨房")
	print("SLEEP_TRAVEL accepted=",result," from=",loc," to=",sim.actors["bo"]["location"]," delta=",sim.minute-t)
	sim = LifeSimulation.new()
	sim.set_player_control("an", false)
	sim.actors["bo"]["sleeping"] = false
	sim.actors["bo"]["hunger"] = 95
	sim.actors["bo"]["location"] = "厨房"
	sim.player_rest("沙发",60)
	print("REST_CONCURRENCY NPC_hunger=",sim.actors["bo"]["hunger"]," bread=",sim.snapshot()["food_portions_by_room"]["厨房"])
	var a = sim.create_invitation("bo","an","dine","客厅",30)
	sim.save_game("res://saves/qa-probe.save")
	var restored = LifeSimulation.new()
	restored.load_game("res://saves/qa-probe.save")
	var b = restored.create_invitation("bo","an","dine","客厅",30)
	print("APPOINTMENT_IDS before=",a["id"]," after=",b["id"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://saves/qa-probe.save"))
	quit()

func find_overflow(node: Node) -> void:
	if node is Control and node.is_visible_in_tree():
		var rect = node.get_global_rect()
		if node is Button and (rect.end.x > root.size.x + 1 or rect.end.y > root.size.y + 1):
			print("OVERFLOW ",node.text," ",rect)
	for child in node.get_children():
		find_overflow(child)
