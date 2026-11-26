extends SceneTree

var failures: int = 0


func _initialize() -> void:
	var simulation := LifeSimulation.new()
	var an: Dictionary = simulation.actors["an"]
	var bo: Dictionary = simulation.actors["bo"]
	_expect(TraitRules.effect(an, "external", "hand_count") == 2, "外在特质提供抓握能力")
	_expect(TraitRules.effect(an, "internal", "pickup_time_delta") == -2, "灵巧是内在行动特质")
	_expect(BodyRules.food_enjoyment(an, simulation.item_world.definition("bread")) > BodyRules.food_enjoyment(bo, simulation.item_world.definition("bread")), "喜甜特质影响食物享受")
	an["hygiene_need"] = 60
	bo["hygiene_need"] = 60
	_expect(NeedRules.priority(bo, "hygiene_need") > NeedRules.priority(an, "hygiene_need"), "洁癖影响卫生判断")
	var book_id: int = simulation.item_world.first("book", "room", "客厅")
	var minute_before: int = simulation.minute
	_expect(simulation.pick_up_item("an", book_id), "灵巧者能拾取物品")
	_expect(simulation.minute - minute_before == 3, "灵巧缩短拾取时间")
	simulation.set_body_feature("an", "voice", false)
	bo["location"] = "客厅"
	bo["sleeping"] = false
	_expect(not simulation.interact_with_character("an", "bo", "speak"), "无发声结构不能说话")
	_expect(not (an["external_traits"] as Array).has("自然嗓音"), "身体切换更新外在特质")
	simulation.set_body_feature("an", "voice", true)
	_expect(simulation.interact_with_character("an", "bo", "speak"), "恢复发声特质后可以交谈")

	simulation.reset_sealed_room()
	an = simulation.actors["an"]
	bo = simulation.actors["bo"]
	_expect(not CrisisRules.can_eat_raw_human(an), "普通人不会在一般饥饿时吃人肉")
	an["energy_reserve"] = 4
	an["hunger"] = 95
	an["stress"] = 90
	_expect(CrisisRules.considers_harming_other(an, bo), "极端困境可出现伤害念头")
	simulation.step()
	var state: Dictionary = simulation.snapshot()
	_expect(_has_event(state["events"], "伤害同伴以求生的念头"), "危机意图进入事件记录")
	_expect(str(state["actors"]["bo"]["life_state"]) == "alive", "危机意图不自动执行攻击")

	simulation.reset_sealed_room()
	an = simulation.actors["an"]
	bo = simulation.actors["bo"]
	an["energy_reserve"] = 10
	an["hunger"] = 95
	an["stress"] = 70
	var old_mood: int = int(an["mood"])
	_expect(CrisisRules.can_eat_raw_human(an), "濒临饿死时生存需求可压过人肉禁忌")
	_expect(simulation.mark_dead("bo", "测试"), "遗体可成为危机资源")
	for index in range(4):
		simulation.step()
	state = simulation.snapshot()
	_expect(_has_event(state["events"], "吃了生人肉"), "角色可屠宰并生食遗体产物")
	_expect(int(state["actors"]["an"]["energy_reserve"]) > 10, "生食提供能量")
	_expect(int(state["actors"]["an"]["mood"]) < old_mood, "普通人吃生人肉后心情受损")
	_expect(int(state["actors"]["an"]["stress"]) >= 70, "禁忌反应增加压力")
	_expect(CrisisRules.raw_human_mood(an) < 0, "人类默认排斥人肉")
	(an["internal_traits"] as Array).append("食人倾向")
	_expect(CrisisRules.raw_human_mood(an) > -25, "内在特质可改变人肉禁忌反应")
	_expect(TraitRules.definition("食人倾向").kind == "internal", "例外仍归内在特质")

	call_deferred("_verify_interface")


func _verify_interface() -> void:
	var main_scene: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main_scene)
	var sealed_button: Button = _find_button(main_scene, "封闭房间试验")
	_expect(sealed_button != null, "界面提供密室试验入口")
	if sealed_button != null:
		sealed_button.pressed.emit()
		var state: Dictionary = main_scene.simulation.snapshot()
		_expect(str(state["scenario"]) == "封闭房间试验", "密室按钮切换真实模拟场景")
		_expect(main_scene.run_many_button.text == "连续推进 100 次", "密室场景可批量推进行动")
	if failures == 0:
		print("traits_crisis_smoke: PASS")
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
		push_error("traits_crisis_smoke: %s" % message)
