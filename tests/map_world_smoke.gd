extends SceneTree

var failures: int = 0


func _initialize() -> void:
	var world := MapWorld.new()
	var old_rooms: Array[String] = ["客厅", "厨房", "卧室", "卫生间"]
	_expect(world.space_ids().has("密室") and world.space_ids().has("街道") and world.space_ids().has("地下储藏室"), "保留旧空间并加入街道与地下储藏室")
	_expect(world.space_ids().size() == 7, "层级节点没有被误当成可通行空间")
	var legacy_edges: Array[Array] = [
		["客厅", "厨房"], ["客厅", "卧室"], ["客厅", "卫生间"],
		["厨房", "卧室"], ["厨房", "卫生间"], ["卧室", "卫生间"]
	]
	for edge in legacy_edges:
		var origin: String = str(edge[0])
		var destination: String = str(edge[1])
		_expect(int(world.exits(origin)[destination]) == 10 and int(world.exits(destination)[origin]) == 10, "%s与%s保留双向十分钟直通" % [origin, destination])
	_expect(world.get_space("客厅").has_all(["name", "description", "tags", "parent_id"]), "空间记录包含集成所需字段")
	_expect(world.has_facility("客厅", "sofa") and world.has_facility("客厅", "radio"), "客厅包含沙发和收音机")
	_expect(world.has_facility("卧室", "bed") and world.has_facility("卫生间", "toilet") and world.has_facility("卫生间", "wash") and world.has_facility("厨房", "stove"), "其余房间设施与类型匹配")
	_expect(world.facilities_in("密室").is_empty() and world.facilities_in("地下储藏室").is_empty(), "密室与地下储藏室没有设施")

	var door_id: String = world.boundary_between("客厅", "街道")
	_expect(door_id == "front_door" and world.boundary_phase(door_id) == "closed", "前门初始关闭且边界查询可用")
	_expect(not bool(world.channels(door_id)["passage"]), "关闭前门初始不通行")
	_expect(world.exits("客厅", false).get("街道", -1) == -1 and int(world.exits("客厅", true).get("街道", -1)) == 2, "关闭但未上锁的门只对计划出口开放")
	_expect(world.route("客厅", "街道", true) == ["客厅", "街道"] and world.route("客厅", "街道", false).is_empty(), "路线规划可利用关闭门，实际出口仍关闭")
	_expect(world.route("厨房", "街道", true) == ["厨房", "客厅", "街道"], "多跳路线会继续搜索到可达目标")
	_expect(world.route("厨房", "地下储藏室", false) == ["厨房", "地下储藏室"], "楼梯明确连接厨房与储藏室")
	var initial_connectors: Dictionary = world.snapshot()["connectors"]
	_expect(initial_connectors.has("living_kitchen") and initial_connectors.has("basement_stairs") and not initial_connectors.has("front_door"), "快照连接器包含基础可通边界")
	_expect(world.change_boundary(door_id, "open"), "可以打开关闭的前门")
	_expect(bool(world.channels(door_id)["visual"]), "打开的前门允许视觉观察")
	_expect(int(world.exits("客厅", false).get("街道", -1)) == 2, "打开前门后可实际通行")
	_expect(world.change_boundary(door_id, "close") and not world.change_boundary(door_id, "close"), "仅实际状态变化会成功")
	_expect(not bool(world.channels(door_id)["visual"]), "关闭前门阻挡视觉观察")
	_expect(world.change_boundary(door_id, "break") and not world.change_boundary(door_id, "close"), "破门后可通且不能关闭")
	_expect(bool(world.channels(door_id)["visual"]), "破门后恢复视觉通道")
	_expect((world.snapshot()["connectors"] as Dictionary).has(door_id), "破门会派生通道连接器")

	var window_id: String = world.boundary_between("厨房", "街道")
	var window_channels: Dictionary = world.channels(window_id)
	_expect(bool(window_channels["visual"]) and not bool(window_channels["passage"]), "完整玻璃窗可见但不可通行")
	_expect(not world.exits("厨房", false).has("街道"), "完整玻璃窗不出现在实际出口")
	_expect(world.change_boundary(window_id, "break"), "可以打破厨房玻璃窗")
	_expect(bool(world.channels(window_id)["passage"]) and int(world.exits("厨房", false)["街道"]) == 2, "破窗后新增通行")
	_expect(world.route("厨房", "街道", false) == ["厨房", "街道"], "寻路优先使用耗时最低的破窗通道")
	_expect(world.space_ids().has("密室") and world.space_ids().has("客厅"), "边界变化没有合并空间")

	_expect(world.boundary_between("密室", "客厅") == "sealed_wall", "密室与客厅之间保留隔墙边界")
	_expect(world.route("密室", "客厅", false).is_empty(), "完整隔墙阻止密室通行")
	_expect(not world.exits("密室", false).has("客厅"), "层级相邻关系不会自动生成通路")
	_expect(world.change_boundary("sealed_wall", "break"), "可以破坏石质隔墙")
	_expect(world.route("密室", "客厅", false) == ["密室", "客厅"], "墙洞新增通行且房间仍独立")
	_expect((world.snapshot()["spaces"] as Dictionary).has_all(["密室", "客厅"]), "破墙后快照仍保留两个空间")

	_expect(world.observable_views("街道").size() == 1 and world.observable_views("客厅").is_empty(), "住宅立面仅能从街道观察")
	var old_event_count: int = world.event_log.size()
	_expect(world.discover_views("viewer", "客厅").is_empty(), "室内不能发现外景")
	_expect(world.discover_views("viewer", "街道").size() == 1, "街道观察会登记立面知识")
	_expect(world.discover_views("viewer", "街道").is_empty() and world.event_log.size() == old_event_count + 1, "重复观察不会重复写发现事件")
	_expect(world.event_log.back().get("type", "") == "view_discovered", "观察只写角色知识事件")

	var phrase_a: String = world.render_environment(["env:quiet", "space:living_room", "env:custom"])
	var phrase_b: String = world.render_environment(["env:custom", "space:living_room", "env:quiet"])
	_expect(phrase_a == phrase_b and phrase_a.contains("起居空间") and not phrase_a.contains("env:custom"), "环境描述按命名空间模板稳定渲染并忽略未知标签")

	var state: Dictionary = world.snapshot()
	var snapshot_states: Dictionary = state["boundary_states"]
	var known: Dictionary = state["known_views"]
	_expect(known.get("viewer", []).has("residence_front"), "观察知识出现在快照")
	var facility_copy: Array[Dictionary] = world.facilities_in("客厅")
	facility_copy[0]["name"] = "被改写的沙发"
	_expect(world.facilities_in("客厅")[0]["name"] == "沙发", "设施查询返回深拷贝")
	state["spaces"]["客厅"]["tags"].append("mutated")
	state["boundaries"]["front_door"]["name"] = "改写边界"
	snapshot_states["front_door"] = "closed"
	known["viewer"].clear()
	(state["event_log"] as Array).clear()
	(state["connectors"] as Dictionary).clear()
	_expect(not world.get_space("客厅")["tags"].has("mutated"), "空间定义的嵌套数组是深拷贝")
	_expect(world.get_boundary("front_door")["name"] == "前门", "边界定义是深拷贝")
	_expect(world.boundary_phase("front_door") == "broken" and world.known_views["viewer"].has("residence_front"), "快照修改不能改变运行时状态")
	_expect(not world.event_log.is_empty() and (world.snapshot()["connectors"] as Dictionary).has("front_door"), "事件与派生连接器不会被快照修改")

	var restored := MapWorld.new()
	var saved_state: Dictionary = world.snapshot()
	(saved_state["connectors"] as Dictionary).clear()
	_expect(restored.restore_state(saved_state), "动态边界和观察知识可恢复")
	_expect(restored.boundary_phase("kitchen_window") == "broken" and (restored.snapshot()["connectors"] as Dictionary).has("kitchen_window"), "恢复会从破损边界重建连接器")
	_expect(restored.known_views["viewer"].has("residence_front") and restored.event_log.size() == world.event_log.size(), "动态知识和事件日志可恢复")
	var invalid_state: Dictionary = restored.snapshot()
	invalid_state["boundary_states"]["unknown_boundary"] = "broken"
	_expect(not restored.restore_state(invalid_state), "拒绝未知边界ID")
	invalid_state = restored.snapshot()
	invalid_state["boundary_states"]["front_door"] = "locked"
	_expect(not restored.restore_state(invalid_state), "拒绝非法边界阶段")
	invalid_state = restored.snapshot()
	invalid_state["known_views"]["viewer"].append("missing_view")
	_expect(not restored.restore_state(invalid_state), "拒绝无效外景引用")
	_expect(restored.boundary_phase("front_door") == "broken" and restored.known_views["viewer"].has("residence_front"), "无效快照不会覆盖现有状态")

	world.reset()
	_expect(world.known_views.is_empty() and world.event_log.is_empty(), "reset清空观察知识与事件")
	_expect(world.boundary_phase("front_door") == "closed" and world.boundary_phase("kitchen_window") == "intact" and world.boundary_phase("sealed_wall") == "intact", "reset恢复边界初始状态")
	var reset_connectors: Dictionary = world.snapshot()["connectors"]
	_expect(reset_connectors.size() == 7 and not reset_connectors.has("front_door") and not reset_connectors.has("kitchen_window") and not reset_connectors.has("sealed_wall"), "reset清除破损连接并保留基础可通连接")
	if failures == 0:
		print("map_world_smoke: PASS")
	quit(0 if failures == 0 else 1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("map_world_smoke: %s" % message)
