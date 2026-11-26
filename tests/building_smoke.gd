extends SceneTree

const TEST_SAVE: String = "res://saves/building-test.save"
var failures: int = 0


func _initialize() -> void:
	var sim := LifeSimulation.new()
	sim.reset_building_demo()
	var before: Dictionary = sim.snapshot()
	var text: String = sim.scene_text("an")
	_expect(text.contains("外景："), "街道可观察建筑立面")
	_expect(text.contains("透过") and text.contains("甜奶面包"), "完好玻璃提供动态观察")
	_expect(before == sim.snapshot(), "场景渲染不改位置、知识或事件")
	_expect(not sim.operate_boundary("an", "sealed_wall", "break"), "不能破坏远处的墙")
	sim.set_body_feature("an", "hands", false)
	_expect(not sim.operate_boundary("an", "front_door", "open"), "开门要求抓握能力")
	sim.set_body_feature("an", "hands", true)
	_expect(sim.observe_place("an"), "观察命令登记外景知识")
	_expect(str(sim.actors["an"]["location"]) == "街道", "观察不会进入建筑")
	_expect(not (sim.snapshot()["map"]["known_views"] as Dictionary).is_empty(), "知识与真实位置分开保存")
	_expect(sim.travel_to("an", "厨房"), "多跳路径可以先开门")
	_expect(str(sim.actors["an"]["location"]) == "街道", "打开门是独立行动")
	_expect(sim.travel_to("an", "厨房"), "下一行动进入客厅")
	_expect(str(sim.actors["an"]["location"]) == "客厅", "一次只走一个连接器")
	sim.travel_to("an", "厨房")
	_expect(str(sim.actors["an"]["location"]) == "厨房", "多跳移动最终到达目的地")
	_expect(sim.operate_boundary("an", "kitchen_window", "break"), "厨房可破坏相邻玻璃窗")
	_expect(sim.map_world.exits("厨房").has("街道"), "破窗新增通路")
	_expect(sim.travel_to("an", "街道"), "角色能穿过破窗")
	_expect(sim.operate_boundary("an", "front_door", "close"), "可从街道关闭前门")
	_expect(not sim.map_world.exits("街道").has("客厅"), "关门撤回前门通行")
	_expect(sim.map_world.exits("街道").has("厨房"), "独立窗洞不受前门关闭影响")

	sim.reset_building_demo()
	sim.pass_time(60)
	sim.travel_to("bo", "厨房")
	sim.mark_dead("bo", "观察测试")
	sim.observe_place("an")
	_expect(StatusRules.has(sim.actors["an"], "恐惧"), "透窗看见遗体也会产生目击恐惧")
	sim.reset_building_demo()
	sim.pass_time(60)
	sim.travel_to("bo", "客厅")
	sim.mark_dead("bo", "观察测试")
	sim.observe_place("an")
	_expect(not StatusRules.has(sim.actors["an"], "恐惧"), "关闭的不透明前门阻挡遗体目击")
	sim.operate_boundary("an", "front_door", "open")
	_expect(StatusRules.has(sim.actors["an"], "恐惧"), "开门后视觉通道引发真实目击效果")

	sim.reset_building_demo()
	sim.add_food("地下储藏室")
	for index in range(8):
		sim.step()
	_expect(int(sim.snapshot()["food_portions_by_room"]["地下储藏室"]) == 0, "NPC沿多跳路线到地下觅食")
	_expect(int(sim.snapshot()["food_portions_by_room"]["厨房"]) == 1, "地下进食不消耗厨房库存")

	sim.reset_sealed_room()
	_expect(not sim.travel_to("an", "客厅"), "密室初始无法离开")
	_expect(sim.operate_boundary("an", "sealed_wall", "break"), "相邻隔墙可以演示破坏")
	_expect(sim.map_world.get_space("密室").size() > 0 and sim.map_world.get_space("客厅").size() > 0, "破洞不合并两个空间")
	_expect(sim.travel_to("an", "客厅"), "破洞后能离开密室")
	_expect(str(sim.actors["an"]["location"]) == "客厅", "出口实际改变角色位置")

	sim.reset()
	sim.mark_dead("bo", "测试")
	_expect(sim.go_to_character("an", "bo"), "可接近遗体")
	sim.remove_corpse_part("an", "bo", "左臂")
	_expect(sim.move_corpse("an", "bo", "客厅"), "旧遗体搬动也使用新通行图")
	sim.operate_boundary("an", "front_door", "open")
	sim.travel_to("an", "街道")
	sim.observe_place("an")
	sim.operate_boundary("an", "kitchen_window", "break")
	before = sim.snapshot()
	_expect(sim.save_game(TEST_SAVE), "存档写入共享盘")
	sim.reset()
	_expect(sim.load_game(TEST_SAVE), "有效存档可以恢复")
	var restored: Dictionary = sim.snapshot()
	_expect(restored["actors"] == before["actors"] and restored["items"] == before["items"], "遗体、残缺、需求和物品归属完整恢复")
	_expect(restored["map"] == before["map"] and restored["spatial_events"] == before["spatial_events"], "边界、洞口、知识和移动事件恢复")
	_expect(int(restored["minute"]) == int(before["minute"]), "读档不推进时间")
	_expect(restored["combat_seed"] == before["combat_seed"] and restored["combat_state"] == before["combat_state"], "骰子随机序列状态保留")
	var corrupt: Dictionary = {"version": 1, "simulation": before.duplicate(true)}
	corrupt["simulation"]["actors"]["an"].erase("hunger")
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_var(corrupt, false)
	file.close()
	before = sim.snapshot()
	_expect(not sim.load_game(TEST_SAVE), "拒绝缺字段存档")
	_expect(sim.snapshot() == before, "失败读档保留当前游戏")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	call_deferred("_verify_ui")


func _verify_ui() -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var button: Button = _find_button(main, "建筑场景")
	_expect(button != null, "建筑场景有界面入口")
	if button != null:
		button.pressed.emit()
		_expect(str(main.simulation.snapshot()["actors"]["an"]["location"]) == "街道", "建筑按钮连接真实模拟")
		_expect(main.observation_label.text.contains("外景："), "建筑页显示角色观察")
	var observe: Button = _find_button(main, "观察周围")
	_expect(observe != null, "观察按钮存在")
	if observe != null:
		observe.pressed.emit()
		_expect(not (main.simulation.snapshot()["map"]["known_views"] as Dictionary).is_empty(), "观察按钮登记知识")
	if failures == 0:
		print("building_smoke: PASS")
	quit(0 if failures == 0 else 1)


func _find_button(node: Node, caption: String) -> Button:
	if node is Button and (node as Button).text == caption:
		return node as Button
	for child in node.get_children():
		var result: Button = _find_button(child, caption)
		if result != null:
			return result
	return null


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("building_smoke: %s" % message)
