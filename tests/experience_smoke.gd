extends SceneTree

const SAVE_FIXTURE: String = "res://saves/experience-qa.save"
var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_actions()
	_check_saves()
	_check_social_evidence()
	await _check_ui()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_FIXTURE))
	print("experience_smoke: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)


func _check_actions() -> void:
	var sim := LifeSimulation.new()
	sim.set_player_control("bo", false)
	var before: Dictionary = sim.snapshot()
	_expect(not sim.player_toilet(), "sleeping player cannot use toilet")
	_expect(not sim.player_wash(), "sleeping player cannot wash")
	_expect(not sim.player_eat(), "sleeping player cannot eat")
	_expect(not sim.player_rest("地面"), "sleeping player cannot start a second rest")
	_expect(sim.snapshot() == before, "rejected sleeping commands preserve world and time")
	sim.wake_up("bo", "test stimulus")
	sim.actors["bo"]["fatigue"] = 60
	sim.actors["bo"]["bladder"] = 99
	sim.actors["bo"]["need_time_remainders"] = {"bladder": 11}
	var started: int = sim.minute
	_expect(sim.player_rest("床", 60), "awake player can rest in available bed")
	_expect(sim.minute == started + 1, "incontinence interrupts at first minute instead of consuming full hour")
	_expect(int(sim.actors["bo"]["fatigue"]) >= 59, "interrupted sleep grants only actual rest")
	_expect(not bool(sim.actors["bo"]["sleeping"]), "player remains awake after interruption")
	_expect(sim.bed_occupant.is_empty() and str(sim.facilities_occupancy["bed"]).is_empty(), "interrupted sleep releases bed")
	_expect(str(sim.actors["bo"]["current_action"]["type"]) == "idle", "sleep action clears after interruption")
	_expect(not sim.player_autonomy, "waking does not enable autonomy")

	sim = LifeSimulation.new()
	_expect(sim.damage_actor("bo", 1, "test contact"), "damage applied")
	_expect(not bool(sim.actors["bo"]["sleeping"]), "nonfatal damage actually wakes sleeper")
	sim.set_player_control("an", false)
	var food_id: int = sim.item_world.first("bread", "room", "厨房")
	before = sim.snapshot()
	_expect(not sim.player_eat(food_id), "cannot eat remote food by instance ID")
	_expect(sim.snapshot() == before or int(sim.minute) == int(before["minute"]), "rejected remote eating does not advance time")
	_expect(sim.item_world.get_instance(food_id)["quantity"] == 1, "remote eating does not consume food")
	sim.player_travel("厨房")
	sim.set_body_feature("an", "mouth", false)
	_expect(not sim.player_eat(food_id), "missing mouth produces failed result")
	sim.set_body_feature("an", "mouth", true)
	_expect(sim.player_eat(food_id), "accessible food can be eaten")
	_expect(sim.item_world.first("bread", "room", "厨房") == -1, "eating consumes actual food")
	_expect(not sim.player_rest("arbitrary", 60), "rest rejects unknown surface")
	_expect(not sim.player_rest("地面", -1), "rest rejects negative duration")


func _check_saves() -> void:
	var sim := LifeSimulation.new()
	sim.set_player_control("an", false)
	var appt: Dictionary = sim.create_invitation("bo", "an", "dine", "客厅", 30)
	sim.next_appointment_id = 50
	_expect(sim.save_game(SAVE_FIXTURE), "QA save writes isolated fixture")
	var restored := LifeSimulation.new()
	_expect(restored.load_game(SAVE_FIXTURE), "version 2 save loads")
	var next: Dictionary = restored.create_invitation("bo", "an", "chat", "客厅", 40)
	_expect(int(next["id"]) == 50, "loaded appointment ID preserves a saved counter above current maximum")
	var payload: Dictionary = sim.snapshot()
	payload.erase("next_appointment_id")
	_write_save(payload, 2)
	_expect(restored.load_game(SAVE_FIXTURE), "older v2 without counter still loads")
	next = restored.create_invitation("bo", "an", "chat", "客厅", 40)
	_expect(int(next["id"]) > int(appt["id"]), "older v2 counter derived from existing IDs")

	var bad_values: Array = [
		["player_actor_id", "missing"],
		["appointments", "not an array"],
		["appointments", [{"id": 1}]],
		["appointments", [payload["appointments"][0], payload["appointments"][0]]],
		["facilities_occupancy", {"bed": "missing"}],
	]
	for pair in bad_values:
		var corrupt: Dictionary = payload.duplicate(true)
		corrupt[pair[0]] = pair[1]
		_write_save(corrupt, 2)
		var before: Dictionary = restored.snapshot()
		_expect(not restored.load_game(SAVE_FIXTURE), "reject malformed expansion field: %s" % pair[0])
		_expect(restored.snapshot() == before, "failed load is atomic: %s" % pair[0])
	var missing_occupancy: Dictionary = payload.duplicate(true)
	missing_occupancy["bed_occupant"] = ""
	missing_occupancy["facilities_occupancy"] = {}
	_write_save(missing_occupancy, 2)
	var preserved: Dictionary = restored.snapshot()
	_expect(not restored.load_game(SAVE_FIXTURE), "reject incomplete occupancy table even when bed is empty")
	_expect(restored.snapshot() == preserved, "incomplete occupancy rejection preserves state")
	for field in ["relations", "personal_goals", "psychodynamics"]:
		var corrupt: Dictionary = payload.duplicate(true)
		if field == "relations":
			corrupt["actors"]["an"][field]["bo"].erase("trust")
		elif field == "personal_goals":
			corrupt["actors"]["an"][field] = ["invalid"]
		else:
			corrupt["actors"]["an"][field]["wish"] = 10
		_write_save(corrupt, 2)
		var before: Dictionary = restored.snapshot()
		_expect(not restored.load_game(SAVE_FIXTURE), "reject malformed nested data: %s" % field)
		_expect(restored.snapshot() == before, "nested load failure preserves current world")

	var legacy: Dictionary = payload.duplicate(true)
	for field in ["appointments", "next_appointment_id", "facilities_occupancy", "player_actor_id", "player_autonomy"]:
		legacy.erase(field)
	for actor in legacy["actors"].values():
		for field in ["current_action", "psychodynamics", "relations", "personal_goals", "goals_enabled", "habits", "memories"]:
			actor.erase(field)
	_write_save(legacy, 1)
	_expect(restored.load_game(SAVE_FIXTURE), "version 1 fixture migrates")
	_expect(restored.player_actor_id == "an" and not restored.player_autonomy, "legacy save defaults to fixed manual protagonist")


func _check_social_evidence() -> void:
	var sim := LifeSimulation.new()
	sim.wake_up("bo", "test")
	sim.actors["bo"]["location"] = "客厅"
	sim.actors["an"]["hygiene_need"] = 80
	sim.actors["bo"]["hygiene_need"] = 80
	sim.interact_with_character("an", "bo", "chat")
	_expect(int(sim.actors["an"]["relations"]["bo"]["positive_evidence"]) == 0, "uncomfortable chat gives no warm evidence to speaker")
	_expect(int(sim.actors["bo"]["relations"]["an"]["positive_evidence"]) == 0, "uncomfortable chat gives no warm evidence to listener")
	sim.interact_with_character("an", "bo", "comfort")
	_expect(int(sim.actors["bo"]["relations"]["an"]["positive_evidence"]) == 0, "uncomfortable comfort gives no warm evidence")
	sim.actors["an"]["hygiene_need"] = 0
	sim.actors["bo"]["hygiene_need"] = 0
	sim.actors["bo"]["relations"]["an"]["cycle_stage"] = 1
	sim.interact_with_character("an", "bo", "comfort")
	_expect(int(sim.actors["bo"]["relations"]["an"]["positive_evidence"]) == 1, "actual comfortable interaction updates listener evidence")
	_expect(int(sim.actors["an"]["relations"]["bo"]["positive_evidence"]) == 0, "comfort does not reward speaker as recipient")


func _check_ui() -> void:
	root.size = Vector2i(1180, 760)
	var ui = load("res://scenes/main.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	await process_frame
	ui.actor_selector.select(1)
	ui.actor_selector.item_selected.emit(1)
	await _click(ui, "重置场景")
	_expect(ui.simulation.player_actor_id == "an", "UI reset restores fixed protagonist")
	_expect(str(ui.actor_selector.get_item_metadata(ui.actor_selector.selected)) == "an", "UI selector agrees with model after reset")
	ui.autonomy_toggle.button_pressed = true
	await _click(ui, "封闭房间试验")
	_expect(ui.simulation.player_actor_id == "an" and not ui.simulation.player_autonomy, "sealed scenario preserves manual control")
	_expect(not ui.autonomy_toggle.button_pressed, "sealed scenario resets displayed autonomy")
	await _click(ui, "地面休息")
	_expect(ui.simulation.minute > 480, "manual floor rest is accessible in sealed room")
	ui.action_tabs.current_tab = 1
	await process_frame
	await _click(ui, "建筑场景")
	_expect(ui.simulation.player_actor_id == "an" and not ui.simulation.player_autonomy, "building scenario preserves manual control")
	_expect(str(ui.actor_selector.get_item_metadata(ui.actor_selector.selected)) == "an", "building selector agrees with control")
	ui.action_tabs.current_tab = 0
	ui._on_reset()
	ui.simulation.create_invitation("bo", "an", "chat", "客厅")
	ui._render()
	_expect(ui.accept_invite_button.visible, "invitee can answer invitation")
	ui.actor_selector.select(1)
	ui.actor_selector.item_selected.emit(1)
	_expect(not ui.accept_invite_button.visible, "inviter cannot accept their own invitation via advanced switch")
	_expect(not ui.simulation.player_respond_invitation(1, true), "model also rejects answering another actor's invitation")
	ui.simulation.reset()
	ui._sync_toggles()
	_expect(ui.simulation.player_actor_id == "an" and not ui.simulation.player_autonomy, "UI restores manual control for old saves with empty actor ID")
	ui._on_reset()
	await process_frame
	await process_frame
	var bottom: Control = ui.get_child(1).get_child(0).get_children().back()
	_expect(bottom.get_global_rect().end.y <= 760, "footer remains inside default viewport")
	if OS.get_cmdline_user_args().has("--qa-capture"):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/qa-2026-10-26/after.png")
	ui.queue_free()
	await process_frame


func _click(ui: Control, caption: String) -> void:
	var button: Button = _find_button(ui, caption)
	_expect(button != null, "button exists: %s" % caption)
	if button == null:
		return
	var point: Vector2 = button.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = point
		root.push_input(event, true)
		await process_frame


func _find_button(node: Node, caption: String) -> Button:
	if node is Button and node.text == caption:
		return node
	for child in node.get_children():
		var found: Button = _find_button(child, caption)
		if found != null:
			return found
	return null


func _write_save(state: Dictionary, version: int) -> void:
	var file := FileAccess.open(SAVE_FIXTURE, FileAccess.WRITE)
	file.store_var({"version": version, "simulation": state}, false)
	file.close()


func _expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("experience_smoke: %s" % message)
