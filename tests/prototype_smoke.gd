extends SceneTree

var failures: int = 0


func _initialize() -> void:
	var simulation := LifeSimulation.new()
	var state: Dictionary = simulation.snapshot()
	_expect(int(state["minute"]) == 480, "场景从 08:00 开始")
	_expect(int(state["food_portions_by_room"]["厨房"]) == 1, "厨房起初有一份食物")
	_expect(str(state["bed_occupant"]) == "bo", "床起初由柏占用")

	simulation.set_body_feature("an", "hands", false)
	_expect(not simulation.try_body_action("an", "grasp"), "没有可用手不能抓握")
	_expect(simulation.try_body_action("an", "oral_eat"), "没有手但口可用时仍能经口进食")
	simulation.set_body_feature("an", "feet", false)
	_expect(not simulation.try_body_action("an", "stand"), "没有可用足不能自主站立")
	simulation.set_body_feature("an", "mouth", false)
	_expect(not simulation.try_body_action("an", "oral_eat"), "口不可用时不能经口进食")

	simulation.reset()
	simulation.set_body_feature("an", "hands", false)
	simulation.step()
	simulation.step()
	state = simulation.snapshot()
	_expect(int(state["food_portions_by_room"]["厨房"]) == 1, "没有抓握能力不能从厨房拿起面包")
	simulation.reset()
	simulation.set_body_feature("an", "feet", false)
	simulation.step()
	state = simulation.snapshot()
	_expect(str(state["actors"]["an"]["location"]) == "客厅", "没有站立支撑不能走到厨房")

	simulation.reset()
	_expect(simulation.add_food("卧室"), "可以在卧室放食物")
	simulation.step()
	simulation.step()
	state = simulation.snapshot()
	_expect(str(state["actors"]["an"]["location"]) == "卧室", "阿禾按新记忆去卧室")
	_expect(int(state["food_portions_by_room"]["卧室"]) == 0, "阿禾吃掉卧室的食物")
	_expect(int(state["food_portions_by_room"]["厨房"]) == 1, "卧室进食不消耗厨房食物")
	simulation.reset()
	_expect(simulation.add_food("客厅"), "可以在客厅放食物")
	simulation.step()
	state = simulation.snapshot()
	_expect(int(state["food_portions_by_room"]["客厅"]) == 0, "阿禾在当前房间吃掉新放的食物")
	_expect(int(state["food_portions_by_room"]["厨房"]) == 1, "客厅进食不消耗厨房食物")
	simulation.reset()
	_expect(simulation.add_food("厨房"), "可以在厨房放食物")
	state = simulation.snapshot()
	_expect(int(state["food_portions_by_room"]["厨房"]) == 2, "同一房间的食物可以累加")
	simulation.reset()
	_expect(simulation.add_food("卫生间"), "新增的卫生间也能放食物")
	simulation.step()
	simulation.step()
	state = simulation.snapshot()
	_expect(int(state["food_portions_by_room"]["卫生间"]) == 0, "阿禾能到卫生间吃到新放的食物")

	simulation.reset()
	for index in range(14):
		simulation.step()
	state = simulation.snapshot()
	var people: Dictionary = state["actors"]
	var an: Dictionary = people["an"]
	var bo: Dictionary = people["bo"]
	_expect(int(state["minute"]) > 480, "行动推进了世界时钟")
	_expect(int(state["food_portions_by_room"]["厨房"]) == 0, "阿禾吃掉了厨房最后一份食物")
	_expect(int(an["mood"]) > 50, "喜爱的口味提升了阿禾的心情")
	_expect(int(an["fatigue"]) < 72, "找不到床后在沙发休息缓解疲劳")
	_expect(bool(an["memory_bed_occupied"]), "阿禾记住床被占用")
	_expect(not (bo["known_food_rooms"] as Array).has("厨房"), "柏发现食物已空后修正记忆")
	_expect(_has_event(state["events"], "请求"), "床位请求以社交意图记入事件")
	_expect(_has_event(state["events"], "修正了自己的记忆"), "失效的食物记忆有可见记录")
	_expect(_has_event(state["events"], "打听别的食物来源"), "食物记忆失效后仍会继续寻找线索")
	call_deferred("_verify_food_button")


func _verify_food_button() -> void:
	var main_scene: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main_scene)
	main_scene.food_room_picker.select(3)
	var food_button: Button = _find_button(main_scene, "放一份食物")
	_expect(food_button != null, "界面提供放食物按钮")
	if food_button != null:
		food_button.pressed.emit()
		var state: Dictionary = main_scene.simulation.snapshot()
		_expect(int(state["food_portions_by_room"]["卫生间"]) == 1, "按钮把食物放进所选房间")

	if failures == 0:
		print("prototype_smoke: PASS")
	quit(0 if failures == 0 else 1)


func _has_event(events: Array, phrase: String) -> bool:
	for event in events:
		if str(event).contains(phrase):
			return true
	return false


func _find_button(node: Node, label: String) -> Button:
	if node is Button and (node as Button).text == label:
		return node as Button
	for child in node.get_children():
		var result: Button = _find_button(child, label)
		if result != null:
			return result
	return null


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("prototype_smoke: %s" % message)
