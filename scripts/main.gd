extends Control

const REVIEW_NEEDS := {"hunger": "饥饿", "fatigue": "疲劳", "bladder": "排泄", "hygiene_need": "卫生需求"}

var simulation: LifeSimulation = LifeSimulation.new()
var clock_label: Label
var world_label: RichTextLabel
var actors_label: RichTextLabel
var log_label: RichTextLabel
var review_button: Button
var review_slider: HSlider
var review_label: RichTextLabel
var review_heading: Label
var review_pages: Array[String] = []
var hand_toggle: CheckButton
var foot_toggle: CheckButton
var mouth_toggle: CheckButton
var voice_toggle: CheckButton
var awake_toggle: CheckButton
var autonomy_toggle: CheckButton
var goals_toggle: CheckButton
var actor_selector: OptionButton
var next_button: Button
var run_many_button: Button
var food_room_picker: OptionButton
var corpse_action_picker: OptionButton
var travel_picker: OptionButton
var boundary_picker: OptionButton
var observation_label: RichTextLabel
var action_tabs: TabContainer
var invitation_box: HBoxContainer
var invitation_label: Label
var accept_invite_button: Button
var reject_invite_button: Button
var player_travel_picker: OptionButton


func _ready() -> void:
	simulation.set_player_control("an", false)
	_build_interface()
	if OS.get_cmdline_user_args().has("--building-demo"):
		simulation.reset_building_demo()
		simulation.set_player_control("an", false)
		action_tabs.current_tab = 1
	_render()
	next_button.grab_focus()


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("111827")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 18)
	add_child(margin)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	margin.add_child(page)

	var header := HBoxContainer.new()
	page.add_child(header)
	var title := Label.new()
	title.text = "文字生活 · 扩展原型"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("f8fafc"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	clock_label = Label.new()
	clock_label.add_theme_font_size_override("font_size", 20)
	clock_label.add_theme_color_override("font_color", Color("7dd3fc"))
	header.add_child(clock_label)

	var control_bar := HBoxContainer.new()
	control_bar.add_theme_constant_override("separation", 12)
	page.add_child(control_bar)

	var actor_sel_label := Label.new()
	actor_sel_label.text = "操控角色（高级选项）："
	actor_sel_label.add_theme_color_override("font_color", Color("cbd5e1"))
	control_bar.add_child(actor_sel_label)

	actor_selector = OptionButton.new()
	actor_selector.add_item("阿禾 (an)")
	actor_selector.set_item_metadata(0, "an")
	actor_selector.add_item("柏 (bo)")
	actor_selector.set_item_metadata(1, "bo")
	actor_selector.select(0)
	actor_selector.item_selected.connect(_on_actor_selected)
	control_bar.add_child(actor_selector)

	autonomy_toggle = CheckButton.new()
	autonomy_toggle.text = "主动托管自主生活"
	autonomy_toggle.button_pressed = false
	autonomy_toggle.toggled.connect(_on_autonomy_toggled)
	control_bar.add_child(autonomy_toggle)

	goals_toggle = CheckButton.new()
	goals_toggle.text = "个人目标"
	goals_toggle.button_pressed = true
	goals_toggle.toggled.connect(_on_goals_toggled)
	control_bar.add_child(goals_toggle)

	# 邀请与约定待办栏（Q18）
	invitation_box = HBoxContainer.new()
	invitation_box.add_theme_constant_override("separation", 10)
	page.add_child(invitation_box)
	invitation_label = Label.new()
	invitation_label.text = "约定待办：暂无活动邀请。"
	invitation_label.add_theme_color_override("font_color", Color("fde047"))
	invitation_box.add_child(invitation_label)
	accept_invite_button = _make_button("答应赴约", _on_accept_invite)
	accept_invite_button.visible = false
	invitation_box.add_child(accept_invite_button)
	reject_invite_button = _make_button("谢绝邀请", _on_reject_invite)
	reject_invite_button.visible = false
	invitation_box.add_child(reject_invite_button)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(columns)

	var left_panel := _make_panel()
	left_panel.custom_minimum_size.x = 420
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left_panel)
	var left_content := VBoxContainer.new()
	left_content.add_theme_constant_override("separation", 9)
	left_panel.add_child(left_content)
	left_content.add_child(_make_section_label("全局地点 · 原型观察器"))
	world_label = _make_text_area(70)
	left_content.add_child(world_label)
	left_content.add_child(_make_section_label("角色状态 · 心理愿望与记忆"))
	actors_label = _make_text_area(110)
	actors_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_content.add_child(actors_label)

	var right_panel := _make_panel()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right_panel)
	var right_content := VBoxContainer.new()
	right_panel.add_child(right_content)
	var history_row := HBoxContainer.new()
	right_content.add_child(history_row)
	review_heading = _make_section_label("生活事件与关系剧情记录")
	review_heading.custom_minimum_size.x = 155
	review_heading.add_theme_color_override("font_color", Color("7dd3fc"))
	history_row.add_child(review_heading)
	review_slider = HSlider.new()
	review_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	review_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	review_slider.value_changed.connect(_show_review_page)
	review_slider.tooltip_text = "最左侧为总览，左右方向键逐步查看，Home 返回总览"
	history_row.add_child(review_slider)
	review_button = Button.new()
	review_button.toggle_mode = true
	review_button.toggled.connect(_toggle_review)
	history_row.add_child(review_button)
	review_label = _make_text_area(200)
	review_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_content.add_child(review_label)
	log_label = _make_text_area(200)
	log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_label.scroll_following = true
	right_content.add_child(log_label)
	_toggle_review(false)

	action_tabs = TabContainer.new()
	page.add_child(action_tabs)
	var life_controls := VBoxContainer.new()
	life_controls.name = "生活与角色"
	life_controls.add_theme_constant_override("separation", 9)
	action_tabs.add_child(life_controls)

	# 第一行：时钟与世界推进
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 9)
	life_controls.add_child(action_row)
	next_button = _make_button("推进时间 (1回合)", _on_step)
	action_row.add_child(next_button)
	run_many_button = _make_button("连续推进 10 次", _on_run_many)
	action_row.add_child(run_many_button)
	action_row.add_child(_make_button("重置场景", _on_reset))
	action_row.add_child(_make_button("封闭房间试验", _on_sealed_room))
	var food_room_label := Label.new()
	food_room_label.text = "食物放到："
	action_row.add_child(food_room_label)
	food_room_picker = OptionButton.new()
	for room in simulation.map_world.space_ids():
		food_room_picker.add_item(room)
	food_room_picker.select(0)
	action_row.add_child(food_room_picker)
	action_row.add_child(_make_button("放一份食物", _on_add_food))

	# 第二行：主角手动操作指令行（Q23）
	var player_cmd_row := HBoxContainer.new()
	player_cmd_row.add_theme_constant_override("separation", 8)
	life_controls.add_child(player_cmd_row)
	var cmd_label := Label.new()
	cmd_label.text = "主角指令："
	cmd_label.add_theme_color_override("font_color", Color("38bdf8"))
	player_cmd_row.add_child(cmd_label)
	player_travel_picker = OptionButton.new()
	for room in simulation.map_world.space_ids():
		player_travel_picker.add_item(room)
	player_cmd_row.add_child(player_travel_picker)
	player_cmd_row.add_child(_make_button("走去该处", _on_player_travel))
	player_cmd_row.add_child(_make_button("进食", _on_player_eat))
	player_cmd_row.add_child(_make_button("如厕", _on_player_toilet))
	player_cmd_row.add_child(_make_button("洗漱", _on_player_wash))
	player_cmd_row.add_child(_make_button("床休息", _on_player_rest_bed))
	player_cmd_row.add_child(_make_button("沙发休息", _on_player_rest_sofa))
	player_cmd_row.add_child(_make_button("地面休息", _on_player_rest_floor))

	# 第三行：身体特征演示
	var demo_row := HBoxContainer.new()
	demo_row.add_theme_constant_override("separation", 9)
	life_controls.add_child(demo_row)
	var demo_title := Label.new()
	demo_title.text = "身体特征开关："
	demo_title.add_theme_color_override("font_color", Color("cbd5e1"))
	demo_row.add_child(demo_title)
	hand_toggle = _make_toggle("手", "hands", demo_row)
	foot_toggle = _make_toggle("足", "feet", demo_row)
	mouth_toggle = _make_toggle("口", "mouth", demo_row)
	voice_toggle = _make_toggle("声", "voice", demo_row)
	awake_toggle = CheckButton.new()
	awake_toggle.text = "强撑不睡"
	awake_toggle.toggled.connect(_on_awake_toggle)
	demo_row.add_child(awake_toggle)
	demo_row.add_child(_make_button("试站立", _on_try_action.bind("stand")))
	demo_row.add_child(_make_button("试抓握", _on_try_action.bind("grasp")))
	demo_row.add_child(_make_button("试进食", _on_try_action.bind("oral_eat")))

	# 第四行：社交、遗体与环境操作
	var corpse_row := HBoxContainer.new()
	corpse_row.add_theme_constant_override("separation", 9)
	life_controls.add_child(corpse_row)
	corpse_row.add_child(_make_button("演示：柏死亡", _on_demo_death))
	corpse_row.add_child(_make_button("阿禾靠近柏", _on_approach_bo))
	corpse_action_picker = OptionButton.new()
	for action_name in ["对话", "拥抱", "亲吻", "卸下部位", "处理部位", "搬到客厅", "打招呼", "闲聊", "倾诉", "安慰", "争执", "欺凌", "攻击", "清理排泄物"]:
		corpse_action_picker.add_item(action_name)
	corpse_row.add_child(corpse_action_picker)
	corpse_row.add_child(_make_button("执行互动", _on_corpse_action))

	var item_row := HBoxContainer.new()
	item_row.add_theme_constant_override("separation", 9)
	life_controls.add_child(item_row)
	item_row.add_child(_make_button("拾取房间首件物品", _on_pick_up_item))
	item_row.add_child(_make_button("放下随身首件物品", _on_drop_item))
	item_row.add_child(_make_button("取走对方首件遗物", _on_take_corpse_item))
	item_row.add_child(_make_button("无行动快进 1 天", _on_pass_day))
	_build_building_controls()

	var hint := Label.new()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = "回合制生活模拟：日常操纵固定角色，默认手动等待；可开启托管自主决策，或通过高级选项切换操纵角色。"
	hint.add_theme_color_override("font_color", Color("94a3b8"))
	page.add_child(hint)


func _build_building_controls() -> void:
	var controls := VBoxContainer.new()
	controls.name = "建筑与观察"
	controls.add_theme_constant_override("separation", 9)
	action_tabs.add_child(controls)
	var travel_row := HBoxContainer.new()
	travel_row.add_theme_constant_override("separation", 9)
	controls.add_child(travel_row)
	travel_row.add_child(_make_button("建筑场景", _on_building_demo))
	travel_picker = OptionButton.new()
	for room in simulation.map_world.space_ids():
		travel_picker.add_item(room)
	travel_row.add_child(travel_picker)
	travel_row.add_child(_make_button("走向所选地点", _on_travel))
	travel_row.add_child(_make_button("观察周围", _on_observe))
	travel_row.add_child(_make_button("保存", _on_save))
	travel_row.add_child(_make_button("读档", _on_load))
	var boundary_row := HBoxContainer.new()
	boundary_row.add_theme_constant_override("separation", 9)
	controls.add_child(boundary_row)
	boundary_picker = OptionButton.new()
	for boundary_id in simulation.map_world.boundary_ids():
		var boundary: Dictionary = simulation.map_world.get_boundary(boundary_id)
		if str(boundary.get("facility_type", "")) not in ["door", "window", "wall"]:
			continue
		boundary_picker.add_item(str(boundary["name"]))
		boundary_picker.set_item_metadata(boundary_picker.item_count - 1, boundary_id)
	boundary_row.add_child(boundary_picker)
	boundary_row.add_child(_make_button("打开", _on_boundary.bind("open")))
	boundary_row.add_child(_make_button("关闭", _on_boundary.bind("close")))
	boundary_row.add_child(_make_button("演示破坏", _on_boundary.bind("break")))
	observation_label = _make_text_area(90)
	observation_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	controls.add_child(observation_label)


func _on_actor_selected(index: int) -> void:
	var target_actor_id: String = str(actor_selector.get_item_metadata(index))
	simulation.set_player_control(target_actor_id, autonomy_toggle.button_pressed)
	_sync_toggles()
	_render()


func _on_autonomy_toggled(enabled: bool) -> void:
	simulation.set_player_control(simulation.player_actor_id, enabled)
	_render()


func _on_goals_toggled(enabled: bool) -> void:
	simulation.set_goals_enabled(simulation.player_actor_id, enabled)
	_render()


func _on_accept_invite() -> void:
	for appt in simulation.appointments:
		if str(appt["status"]) == "pending" and str(appt["invitee"]) == simulation.player_actor_id:
			simulation.player_respond_invitation(int(appt["id"]), true)
			break
	_render()


func _on_reject_invite() -> void:
	for appt in simulation.appointments:
		if str(appt["status"]) == "pending" and str(appt["invitee"]) == simulation.player_actor_id:
			simulation.player_respond_invitation(int(appt["id"]), false)
			break
	_render()


func _on_player_travel() -> void:
	var dest: String = player_travel_picker.get_item_text(player_travel_picker.selected)
	simulation.player_travel(dest)
	_render()


func _on_player_eat() -> void:
	simulation.player_eat()
	_render()


func _on_player_toilet() -> void:
	simulation.player_toilet()
	_render()


func _on_player_wash() -> void:
	simulation.player_wash()
	_render()


func _on_player_rest_bed() -> void:
	simulation.player_rest("床", 60)
	_render()


func _on_player_rest_sofa() -> void:
	simulation.player_rest("沙发", 60)
	_render()


func _on_player_rest_floor() -> void:
	simulation.player_rest("地面", 45)
	_render()


func _on_building_demo() -> void:
	review_pages.clear()
	simulation.reset_building_demo()
	simulation.set_player_control("an", false)
	_sync_toggles()
	_render()


func _on_travel() -> void:
	simulation.travel_to(simulation.player_actor_id if not simulation.player_actor_id.is_empty() else "an", travel_picker.get_item_text(travel_picker.selected))
	_render()


func _on_observe() -> void:
	simulation.observe_place(simulation.player_actor_id if not simulation.player_actor_id.is_empty() else "an")
	_render()


func _on_boundary(action: String) -> void:
	simulation.operate_boundary(simulation.player_actor_id if not simulation.player_actor_id.is_empty() else "an", str(boundary_picker.get_item_metadata(boundary_picker.selected)), action)
	_render()


func _on_save() -> void:
	if not simulation.save_game():
		review_button.button_pressed = false
		log_label.text += "\n保存失败：共享盘存档未写入。"
		return
	_render()


func _on_load() -> void:
	if not simulation.load_game():
		review_button.button_pressed = false
		log_label.text += "\n读档失败：尚无有效存档，当前场景保留。"
		return
	review_pages.clear()
	_sync_toggles()
	_render()


func _sync_toggles() -> void:
	if simulation.player_actor_id.is_empty():
		simulation.set_player_control("an", false)
	var target_id: String = simulation.player_actor_id if not simulation.player_actor_id.is_empty() else "an"
	var actor: Dictionary = simulation.snapshot()["actors"][target_id]
	for index in actor_selector.item_count:
		if str(actor_selector.get_item_metadata(index)) == target_id:
			actor_selector.select(index)
			break
	hand_toggle.set_pressed_no_signal(TraitRules.effect(actor, "external", "hand_count") > 0)
	foot_toggle.set_pressed_no_signal(TraitRules.effect(actor, "external", "foot_count") > 0)
	mouth_toggle.set_pressed_no_signal(TraitRules.effect(actor, "external", "oral") > 0)
	voice_toggle.set_pressed_no_signal(TraitRules.effect(actor, "external", "voice") > 0)
	awake_toggle.set_pressed_no_signal(bool(actor["force_awake"]))
	autonomy_toggle.set_pressed_no_signal(simulation.player_autonomy)
	goals_toggle.set_pressed_no_signal(bool(actor.get("goals_enabled", true)))


func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1e293b")
	style.border_color = Color("334155")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_section_label(caption: String) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color("f8fafc"))
	return label


func _make_text_area(min_height: float) -> RichTextLabel:
	var area := RichTextLabel.new()
	area.custom_minimum_size.y = min_height
	area.scroll_active = true
	area.selection_enabled = true
	area.add_theme_color_override("default_color", Color("dbeafe"))
	return area


func _make_button(caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 38
	button.pressed.connect(callback)
	return button


func _make_toggle(caption: String, feature: String, row: HBoxContainer) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = caption
	toggle.button_pressed = true
	toggle.toggled.connect(_on_body_toggle.bind(feature))
	row.add_child(toggle)
	return toggle


func _on_step() -> void:
	simulation.step()
	_render()


func _on_run_many() -> void:
	var count := 100 if simulation.scenario == "封闭房间试验" else 10
	var start := _review_state()
	var before := start
	review_pages = [""]
	for index in count:
		var first_event := simulation.events.size()
		simulation.step()
		var after := _review_state()
		var events := simulation.events.slice(first_event)
		var detail := "本步没有新增事件。" if events.is_empty() else "\n".join(events)
		review_pages.append(_review_changes(before, after) + "\n\n" + detail)
		before = after
	review_pages[0] = _review_changes(start, before) + "\n\n拖动上方滑块或用方向键逐步查看事件，按 Home 返回总览。"
	_render()
	review_slider.max_value = count
	review_slider.set_value_no_signal(0)
	review_button.button_pressed = true


func _review_state() -> Dictionary:
	var state := {"minute": simulation.minute, "time": "第%d天 %s" % [
		int(simulation.minute / 1440) + 1, simulation.time_text()]}
	for id in ["an", "bo"]:
		var actor: Dictionary = simulation.actors[id]
		state[id] = {}
		for key in ["name", "location", "life_state", "mood"] + REVIEW_NEEDS.keys():
			state[id][key] = actor[key]
	return state


func _review_changes(before: Dictionary, after: Dictionary) -> String:
	var lines: Array[String] = ["%s → %s  ·  共 %d 分钟" % [
		before.time, after.time, after.minute - before.minute]]
	for id in ["an", "bo"]:
		var a: Dictionary = before[id]
		var b: Dictionary = after[id]
		var place: String = a.location if a.location == b.location else "%s → %s" % [a.location, b.location]
		var status := ""
		if b.life_state == "dead":
			status = " · 已故" if a.life_state == "dead" else " · 去世"
		if a.mood != b.mood:
			status += "  ·  心情 %d→%d" % [a.mood, b.mood]
		lines.append("\n%s  ·  %s%s" % [a.name, place, status])
		var changes: Array[String] = []
		for key in REVIEW_NEEDS:
			if a[key] != b[key]:
				changes.append("%s %d→%d" % [REVIEW_NEEDS[key], a[key], b[key]])
		lines.append("　".join(changes) if not changes.is_empty() else "四项需求未变")
	return "\n".join(lines)


func _toggle_review(active: bool) -> void:
	log_label.visible = not active
	review_label.visible = active
	review_button.text = "返回日志" if active else "行动回顾"
	review_slider.visible = active and not review_pages.is_empty()
	if not active:
		review_label.text = ""
		review_heading.text = "生活事件与关系剧情记录"
	elif review_pages.is_empty():
		review_heading.text = "行动回顾"
		review_label.text = "还没有连续推进记录。点击“连续推进”即可查看两人的变化。"
	else:
		_show_review_page(review_slider.value)
		review_slider.grab_focus()


func _show_review_page(value: float) -> void:
	var page := int(value)
	var count := review_pages.size() - 1
	review_heading.text = "连推 %d 步 · 总览" % count if page == 0 else "第 %d / %d 步" % [page, count]
	review_label.text = review_pages[page]
	review_label.scroll_to_line(0)


func _on_add_food() -> void:
	var room: String = food_room_picker.get_item_text(food_room_picker.selected)
	simulation.add_food(room)
	_render()


func _on_reset() -> void:
	review_pages.clear()
	simulation.reset()
	simulation.set_player_control("an", false)
	_sync_toggles()
	_render()


func _on_sealed_room() -> void:
	review_pages.clear()
	simulation.reset_sealed_room()
	simulation.set_player_control("an", false)
	_sync_toggles()
	_render()


func _on_body_toggle(enabled: bool, feature: String) -> void:
	var target_id: String = simulation.player_actor_id if not simulation.player_actor_id.is_empty() else "an"
	simulation.set_body_feature(target_id, feature, enabled)
	_render()


func _on_awake_toggle(enabled: bool) -> void:
	var target_id: String = simulation.player_actor_id if not simulation.player_actor_id.is_empty() else "an"
	simulation.set_force_awake(target_id, enabled)
	_render()


func _on_try_action(action_id: String) -> void:
	var target_id: String = simulation.player_actor_id if not simulation.player_actor_id.is_empty() else "an"
	simulation.try_body_action(target_id, action_id)
	_render()


func _on_demo_death() -> void:
	simulation.mark_dead("bo", "原型演示")
	_render()


func _on_approach_bo() -> void:
	var player_id: String = simulation.player_actor_id if not simulation.player_actor_id.is_empty() else "an"
	var target_id: String = "bo" if player_id == "an" else "an"
	simulation.go_to_character(player_id, target_id)
	_render()


func _on_corpse_action() -> void:
	var player_id: String = simulation.player_actor_id if not simulation.player_actor_id.is_empty() else "an"
	var target_id: String = "bo" if player_id == "an" else "an"
	match corpse_action_picker.get_item_text(corpse_action_picker.selected):
		"对话":
			simulation.interact_with_character(player_id, target_id, "speak")
		"拥抱":
			simulation.interact_with_character(player_id, target_id, "embrace")
		"亲吻":
			simulation.interact_with_character(player_id, target_id, "kiss")
		"卸下部位":
			simulation.butcher_corpse(player_id, target_id)
		"处理部位":
			var state: Dictionary = simulation.snapshot()
			var room: String = str(state["actors"][player_id]["location"])
			var part_id: int = _first_item_id(state["items"], "room", room, "body_part")
			if part_id == -1:
				part_id = _first_item_id(state["items"], "actor", player_id, "body_part")
			simulation.process_body_part(player_id, part_id)
		"搬到客厅":
			simulation.move_corpse(player_id, target_id, "客厅")
		"打招呼", "闲聊", "倾诉", "安慰", "争执", "欺凌":
			var action_map: Dictionary = {"打招呼": "greet", "闲聊": "chat", "倾诉": "confide", "安慰": "comfort", "争执": "argue", "欺凌": "bully"}
			simulation.interact_with_character(player_id, target_id, str(action_map[corpse_action_picker.get_item_text(corpse_action_picker.selected)]))
		"攻击":
			simulation.attack_character(player_id, target_id)
		"清理排泄物":
			simulation.clean_room(player_id)
	_render()


func _first_item_id(items: Array, holder_kind: String, holder_id: String, item_id: String = "") -> int:
	for item in items:
		if str(item["holder_kind"]) == holder_kind and str(item["holder_id"]) == holder_id and (item_id.is_empty() or str(item["item_id"]) == item_id):
			return int(item["instance_id"])
	return -1


func _on_pick_up_item() -> void:
	var state: Dictionary = simulation.snapshot()
	var player_id: String = simulation.player_actor_id if not simulation.player_actor_id.is_empty() else "an"
	var room: String = str(state["actors"][player_id]["location"])
	simulation.pick_up_item(player_id, _first_item_id(state["items"], "room", room))
	_render()


func _on_drop_item() -> void:
	var state: Dictionary = simulation.snapshot()
	var player_id: String = simulation.player_actor_id if not simulation.player_actor_id.is_empty() else "an"
	simulation.drop_item(player_id, _first_item_id(state["items"], "actor", player_id))
	_render()


func _on_take_corpse_item() -> void:
	var state: Dictionary = simulation.snapshot()
	var player_id: String = simulation.player_actor_id if not simulation.player_actor_id.is_empty() else "an"
	var other_id: String = "bo" if player_id == "an" else "an"
	simulation.take_item_from_corpse(player_id, other_id, _first_item_id(state["items"], "actor", other_id))
	_render()


func _on_pass_day() -> void:
	simulation.pass_time(1440)
	_render()


func _render() -> void:
	review_button.button_pressed = false
	var state: Dictionary = simulation.snapshot()
	run_many_button.text = "连续推进 100 次" if str(state["scenario"]) == "封闭房间试验" else "连续推进 10 次"
	var current_player_name: String = str(state["actors"][simulation.player_actor_id]["name"]) if not simulation.player_actor_id.is_empty() else "无"
	clock_label.text = "%s · 第 %d 天  %s · 操纵：%s（%s）" % [
		state["scenario"], int(simulation.minute / 1440) + 1, simulation.time_text(),
		current_player_name, "主动托管" if simulation.player_autonomy else "完全手动"
	]

	# 检查约定状态
	var pending_count: int = 0
	for appt in simulation.appointments:
		if str(appt["status"]) == "pending" and str(appt["invitee"]) == simulation.player_actor_id:
			pending_count += 1
			invitation_label.text = "收到约定邀请：%s邀请你在%s共同%s（时间 %s）。" % [
				state["actors"][appt["inviter"]]["name"], appt["location"],
				"就餐" if str(appt["activity"]) == "dine" else "交流",
				"%02d:%02d" % [int((int(appt["time"]) % 1440) / 60), int(appt["time"]) % 60]
			]
			accept_invite_button.visible = true
			reject_invite_button.visible = true
			break
	if pending_count == 0:
		var active_appts: Array = []
		for appt in simulation.appointments:
			if str(appt["status"]) == "accepted" and simulation.player_actor_id in [str(appt["inviter"]), str(appt["invitee"])]:
				active_appts.append("与%s约定%s在%s碰面" % [
					state["actors"][appt["inviter"] if str(appt["invitee"]) == simulation.player_actor_id else appt["invitee"]]["name"],
					"%02d:%02d" % [int((int(appt["time"]) % 1440) / 60), int(appt["time"]) % 60],
					appt["location"]
				])
		invitation_label.text = "约定状态：%s" % ("、".join(active_appts) if not active_appts.is_empty() else "暂无待履行的约定")
		accept_invite_button.visible = false
		reject_invite_button.visible = false

	var people: Dictionary = state["actors"]
	var an: Dictionary = people["an"]
	var bo: Dictionary = people["bo"]
	var room_people: Dictionary = {}
	for room in simulation.map_world.space_ids():
		room_people[room] = []
	for actor in [an, bo]:
		var place: String = str(actor["location"])
		(room_people[place] as Array).append(str(actor["name"]))
	var items: Array = state["items"]
	var room_lines: Array[String] = []
	for room in simulation.map_world.space_ids():
		var fixture_names: Array[String] = []
		for facility in simulation.map_world.facilities_in(room):
			var kind: String = str(facility.get("facility_kind", facility.get("facility_type", "")))
			var occ: String = str(simulation.facilities_occupancy.get(kind, ""))
			if not occ.is_empty() and people.has(occ):
				fixture_names.append("%s（由%s占用）" % [facility["name"], people[occ]["name"]])
			else:
				fixture_names.append(str(facility["name"]))
		var space: Dictionary = simulation.map_world.get_space(room)
		room_lines.append("%s〔%s〕· %s · %s · %s" % [room, space.get("parent_id", ""), "、".join(fixture_names) if not fixture_names.is_empty() else "无设施", _item_text(items, "room", room), _join_people(room_people[room])])
	world_label.text = "\n".join(room_lines)
	actors_label.text = _actor_text(an, items) + "\n\n" + _actor_text(bo, items)
	log_label.text = "\n".join(state["events"])
	var viewer_id: String = simulation.player_actor_id if not simulation.player_actor_id.is_empty() else "an"
	observation_label.text = "%s视角 · %s\n%s" % [people[viewer_id]["name"], people[viewer_id]["location"], simulation.scene_text(viewer_id)]


func _join_people(names: Array) -> String:
	return "无人" if names.is_empty() else "、".join(names)


func _item_text(items: Array, holder_kind: String, holder_id: String) -> String:
	var counts: Dictionary = {}
	for item in items:
		if str(item["holder_kind"]) == holder_kind and str(item["holder_id"]) == holder_id:
			var label: String = str(item["display_name"])
			counts[label] = int(counts.get(label, 0)) + int(item["quantity"])
	var labels: Array[String] = []
	for label in counts:
		labels.append("%s ×%d" % [label, counts[label]])
	return "无物品" if labels.is_empty() else "、".join(labels)


func _actor_text(actor: Dictionary, items: Array) -> String:
	var known_rooms: Array = actor["known_food_rooms"]
	var food_memory: String = "、".join(known_rooms) + "有食物" if not known_rooms.is_empty() else "暂无已知食物"
	var bed_memory: String = "卧室床已占用" if bool(actor["memory_bed_occupied"]) else "卧室有床，是否空着未知"
	var activity: String = ("遗体（%s，缺 %d 部位）" % [actor["body_condition"], CorpseRules.damage_level(actor)] if str(actor["life_state"]) == "dead" else ("休息中" if bool(actor["sleeping"]) else "清醒"))
	var mood_cues: Array[String] = []
	if int(actor["unentertained_minutes"]) > 45:
		mood_cues.append("久未娱乐")
	if int(actor["unspoken_minutes"]) > 45:
		mood_cues.append("久未交流")
	var mood_cue_text: String = "、".join(mood_cues) if not mood_cues.is_empty() else "暂时稳定"

	# 心理动力层展示（Q25, Q26）
	var psycho: Dictionary = actor.get("psychodynamics", {})
	var wish_text: String = str(psycho.get("wish", "平静"))
	var interp_text: String = str(psycho.get("current_interpretation", "平和"))

	# 关系防御循环
	var other_id: String = "bo" if str(actor["id"]) == "an" else "an"
	var relations: Dictionary = actor.get("relations", {})
	var rel: Dictionary = relations.get(other_id, {})
	var rel_stage: int = int(rel.get("cycle_stage", 0))
	var stage_name: String = ["基准相处", "戒备退缩", "固化冷淡"][mini(2, rel_stage)]
	var pos_ev: int = int(rel.get("positive_evidence", 0))
	var neg_ev: int = int(rel.get("negative_evidence", 0))

	# 个人目标（Q16）
	var goals: Array = actor.get("personal_goals", [])
	var goal_descs: Array[String] = []
	for g in goals:
		goal_descs.append("%s (%d/%d)" % [g["name"], int(g["progress"]), int(g["goal_value"])])
	var goal_summary: String = "、".join(goal_descs) if not goal_descs.is_empty() else "无明确目标"
	var goal_status: String = "（已开启）" if bool(actor.get("goals_enabled", true)) else "（已关闭）"

	# 习惯（Q17）
	var habits: Array = actor.get("habits", [])
	var habit_names: Array[String] = []
	for h in habits:
		habit_names.append(str(h["name"]))
	var habit_text: String = "、".join(habit_names) if not habit_names.is_empty() else "无特殊习惯"

	return "%s  ·  %s  ·  %s\nHP %d/%d · 储备 %d · 睡眠债 %d分\n饥饿 %d / 疲劳 %d / 排泄 %d / 卫生 %d\n痛苦 %d / 应激 %d · 心情 %d / 亲近 %d · 信任 %d\n心理愿望：%s\n当前理解：%s\n关系防御循环：%s（信任印证 +%d / -%d）\n个人目标%s：%s\n生活习惯：%s\n性别 %s · 吸引 %s · MBTI %s · 颜值 %d\n美学：%s · 性格：%s\n状态：%s · %s\n手 %d · 足 %d · 口 %s · 声 %s\n外在：%s\n内在：%s · 随身：%s\n记忆：%s；%s" % [
		actor["name"], actor["location"], activity,
		int(actor["hp"]), int(actor["max_hp"]), int(actor["energy_reserve"]), int(actor["sleep_debt_minutes"]),
		int(actor["hunger"]), int(actor["fatigue"]), int(actor["bladder"]),
		int(actor["hygiene_need"]),
		int(actor["pain"]), int(actor["stress"]), int(actor["mood"]), int(actor["affinity"]), int(rel.get("trust", 50)),
		wish_text, interp_text, stage_name, pos_ev, neg_ev,
		goal_status, goal_summary, habit_text,
		actor["gender"], "、".join(actor["attracted_to"]), actor["mbti"], int(actor["beauty"]),
		"、".join(actor["aesthetic_tags"]), "、".join(actor["personality_keywords"]),
		"、".join(actor["status_effects"].keys()) if not (actor["status_effects"] as Dictionary).is_empty() else "无",
		mood_cue_text,
		TraitRules.effect(actor, "external", "hand_count"), TraitRules.effect(actor, "external", "foot_count"),
		"可用" if TraitRules.effect(actor, "external", "oral") > 0 else "不可用",
		"可用" if TraitRules.effect(actor, "external", "voice") > 0 else "不可用",
		"、".join(actor["external_traits"]),
		"、".join(actor["internal_traits"]), _item_text(items, "actor", str(actor["id"])),
		food_memory, bed_memory,
	]
