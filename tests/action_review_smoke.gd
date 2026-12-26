extends SceneTree

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ui = load("res://scenes/main.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	await process_frame
	await _click(ui.review_button)
	_expect(ui.review_label.visible and not ui.review_slider.visible, "首次打开显示空状态")
	var expected := LifeSimulation.new()
	expected.set_player_control("an", false)
	var details: Array[String] = []
	for index in 10:
		var first := expected.events.size()
		expected.step()
		details.append("\n".join(expected.events.slice(first)))
	await _click(ui.run_many_button)
	var result: Dictionary = ui.simulation.snapshot()
	_expect(result.minute == expected.minute and result.events == expected.events, "连续推进保留原有时钟与事件")
	_expect(ui.review_slider.visible and ui.review_slider.max_value == 10, "日常推进后显示十步总览")
	var overview: String = ui.review_label.text
	_expect(overview.contains("阿禾") and overview.contains("柏") and overview.contains("饥饿 80→"), "总览对比两人需求")
	_expect(overview.contains("共 %d 分钟" % [expected.minute - 480]), "时长来自世界时钟")
	for index in 10:
		await _key(KEY_RIGHT)
		var detail := details[index] if not details[index].is_empty() else "本步没有新增事件。"
		_expect(ui.review_slider.value == index + 1 and ui.review_label.text.ends_with(detail), "第%d步事件" % [index + 1])
	await _key(KEY_HOME)
	_expect(ui.review_label.text == overview, "Home 返回总览")
	await _click(ui.review_button)
	_expect(ui.log_label.visible and ui.log_label.text == "\n".join(result.events), "返回完整日志")
	_expect(ui.simulation.snapshot() == result, "浏览不改变世界")
	await _click(ui.next_button)
	await _click(ui.review_button)
	_expect(ui.review_label.text == overview, "单步行动保留上一批回顾")
	ui._on_sealed_room()
	_expect(ui.review_pages.is_empty() and ui.log_label.visible, "切换密室清空回顾")
	await _click(ui.run_many_button)
	_expect(ui.review_slider.max_value == 100 and ui.review_pages.size() == 101, "密室保留一百步")
	await _key(KEY_END)
	_expect(ui.review_slider.value == 100, "End 查看最后一步")
	ui._on_building_demo()
	_expect(ui.review_pages.is_empty(), "建筑场景清空回顾")
	ui._on_run_many()
	_expect(ui.review_slider.max_value == 10 and ui.review_slider.value == 0, "新批次重新显示总览")
	ui._on_reset()
	_expect(ui.review_pages.is_empty(), "重置清空回顾")
	ui.queue_free()
	await process_frame
	print("action_review_smoke: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame


func _click(button: Button) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_rect().get_center()
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
