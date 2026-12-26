extends SceneTree

var failures: int = 0


func _initialize() -> void:
	var simulation := LifeSimulation.new()
	simulation.actors["an"]["location"] = "卧室"
	simulation.mark_dead("an", "测试")
	var nearby := simulation.item_world.spawn("book", 1, "room", "卧室")
	var carried := simulation.item_world.spawn("book", 1, "actor", "bo")
	var relic := simulation.item_world.spawn("book", 1, "actor", "an")
	var before := simulation.snapshot()
	_expect(not simulation.pick_up_item("bo", nearby), "睡眠中不能拾取房间物品")
	_expect(not simulation.drop_item("bo", carried), "睡眠中不能放下随身物品")
	_expect(not simulation.take_item_from_corpse("bo", "an", relic), "睡眠中不能取走遗物")
	_expect(simulation.snapshot() == before, "拒绝睡眠中的物品转移不改变世界状态和时间")

	simulation.reset()
	var state: Dictionary = simulation.snapshot()
	_expect(_count(state, "book", "room", "客厅") == 1, "故事书位于客厅")
	var book_id: int = _first_id(state, "book", "room", "客厅")
	_expect(simulation.pick_up_item("an", book_id), "角色能拾取故事书")
	state = simulation.snapshot()
	_expect(_count(state, "book", "actor", "an") == 1, "故事书进入随身物品")
	_expect(simulation.drop_item("an", book_id), "角色能放下故事书")
	state = simulation.snapshot()
	_expect(_count(state, "book", "room", "客厅") == 1, "放下后故事书留在房间")

	simulation.reset()
	var bread_id: int = _first_id(simulation.snapshot(), "bread", "room", "厨房")
	_expect(not simulation.pick_up_item("an", bread_id), "不能隔着房间拾取食物")
	_expect(simulation.go_to_character("an", "bo"), "阿禾能靠近柏")
	_expect(simulation.mark_dead("bo", "测试"), "柏可以进入死亡状态")
	_expect(not simulation.mark_dead("bo"), "重复死亡不改变状态")
	state = simulation.snapshot()
	var corpse: Dictionary = state["actors"]["bo"]
	var corpse_mood: int = int(corpse["mood"])
	var corpse_affinity: int = int(corpse["affinity"])
	_expect(str(corpse["location"]) == "卧室" and str(corpse["species"]) == "人类", "遗体保留位置和物种")
	_expect((corpse["internal_traits"] as Array).has("安抚气质") and (corpse["external_traits"] as Array).has("健壮体格"), "遗体保留两类特质")
	_expect(simulation.interact_with_character("an", "bo", "speak"), "可以对遗体说话")
	_expect(simulation.interact_with_character("an", "bo", "embrace"), "可以拥抱遗体")
	_expect(simulation.interact_with_character("an", "bo", "kiss"), "可以亲吻遗体")
	state = simulation.snapshot()
	corpse = state["actors"]["bo"]
	_expect(int(corpse["mood"]) == corpse_mood and int(corpse["affinity"]) == corpse_affinity, "遗体不回应且属性不再变化")
	_expect(int(state["actors"]["an"]["mood"]) > 50, "遗体特质影响生者互动结果")
	_expect(simulation.item_world.spawn("book", 1, "actor", "bo") != -1, "遗体可保留随身物品")
	var relic_id: int = _first_id(simulation.snapshot(), "book", "actor", "bo")
	_expect(simulation.take_item_from_corpse("an", "bo", relic_id), "生者可以取走遗物")
	state = simulation.snapshot()
	_expect(_count(state, "book", "actor", "an") == 1, "遗物转入生者随身物品")
	_expect(simulation.butcher_corpse("an", "bo"), "遗体可以卸下第一个部位")
	state = simulation.snapshot()
	_expect(_count(state, "body_part", "room", "卧室") == 1 and _count(state, "raw_meat", "room", "卧室") == 0, "卸下的部位先作为独立物品存在，不能直接吃")
	_expect(str(state["actors"]["bo"]["body_condition"]) == "partial", "遗体开始残缺")
	_expect(CorpseRules.fear_score(state["actors"]["an"], state["actors"]["bo"]) > 4, "残缺加重目击恐惧")
	for index in range(4):
		_expect(simulation.butcher_corpse("an", "bo"), "可以继续卸下其他部位")
	_expect(not simulation.butcher_corpse("an", "bo"), "所有部位取下后不能重复屠宰")
	state = simulation.snapshot()
	_expect(str(state["actors"]["bo"]["body_condition"]) == "butchered", "遗体身份在屠宰后保留")
	var carried_part_id: int = _first_id(state, "body_part", "room", "卧室")
	_expect(simulation.pick_up_item("an", carried_part_id), "身体部位可以作为物品携带")
	for index in range(4):
		var part_id: int = _first_id(simulation.snapshot(), "body_part", "room", "卧室")
		_expect(simulation.process_body_part("an", part_id), "卸下的部位可以处理成生肉")
	_expect(simulation.process_body_part("an", carried_part_id), "随身携带的部位也可以处理")
	state = simulation.snapshot()
	_expect(_count(state, "raw_meat", "room", "卧室") == 9, "健壮体格影响躯干部位的肉产量")
	_expect(_count(state, "bone", "room", "卧室") == 1, "处理躯干部位产生骨材")
	_expect(simulation.move_corpse("an", "bo", "客厅"), "遗体可以搬动")
	state = simulation.snapshot()
	_expect(str(state["actors"]["bo"]["location"]) == "客厅", "搬动更改遗体位置")
	_expect(str(state["bed_occupant"]).is_empty(), "搬动遗体释放床位")
	_expect(simulation.interact_with_character("an", "bo", "speak"), "处理后的遗体仍可被指向")
	var death_minute: int = int(state["actors"]["bo"]["death_minute"])
	simulation.step()
	state = simulation.snapshot()
	_expect(int(state["actors"]["bo"]["death_minute"]) == death_minute, "推进时遗体不自主行动")

	call_deferred("_verify_interface")


func _verify_interface() -> void:
	var main_scene: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main_scene)
	var pick_button: Button = _find_button(main_scene, "拾取房间首件物品")
	var drop_button: Button = _find_button(main_scene, "放下随身首件物品")
	_expect(pick_button != null and drop_button != null, "界面有物品转移按钮")
	if pick_button != null and drop_button != null:
		pick_button.pressed.emit()
		_expect(_count(main_scene.simulation.snapshot(), "book", "actor", "an") == 1, "拾取按钮改变真实物品归属")
		drop_button.pressed.emit()
		_expect(_count(main_scene.simulation.snapshot(), "book", "room", "客厅") == 1, "放下按钮改变真实物品归属")
	var death_button: Button = _find_button(main_scene, "演示：柏死亡")
	_expect(death_button != null, "界面有死亡演示入口")
	if death_button != null:
		death_button.pressed.emit()
		_expect(str(main_scene.simulation.snapshot()["actors"]["bo"]["life_state"]) == "dead", "死亡按钮改变真实模拟状态")
	var approach_button: Button = _find_button(main_scene, "阿禾靠近柏")
	var interact_button: Button = _find_button(main_scene, "执行互动")
	_expect(approach_button != null and interact_button != null, "界面有遗体互动按钮")
	if approach_button != null and interact_button != null:
		approach_button.pressed.emit()
		var old_event_count: int = (main_scene.simulation.snapshot()["events"] as Array).size()
		main_scene.corpse_action_picker.select(0)
		interact_button.pressed.emit()
		_expect((main_scene.simulation.snapshot()["events"] as Array).size() > old_event_count, "对话按钮执行遗体互动")
	if failures == 0:
		print("items_corpse_smoke: PASS")
	quit(0 if failures == 0 else 1)


func _first_id(state: Dictionary, item_id: String, holder_kind: String, holder_id: String) -> int:
	for item in state["items"]:
		if str(item["item_id"]) == item_id and str(item["holder_kind"]) == holder_kind and str(item["holder_id"]) == holder_id:
			return int(item["instance_id"])
	return -1


func _count(state: Dictionary, item_id: String, holder_kind: String, holder_id: String) -> int:
	var total: int = 0
	for item in state["items"]:
		if str(item["item_id"]) == item_id and str(item["holder_kind"]) == holder_kind and str(item["holder_id"]) == holder_id:
			total += int(item["quantity"])
	return total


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
		push_error("items_corpse_smoke: %s" % message)
