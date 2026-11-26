extends SceneTree

var failures: int = 0


func _initialize() -> void:
	var simulation := LifeSimulation.new()
	var an: Dictionary = simulation.actors["an"]
	an["bladder"] = 0
	for index in range(12):
		simulation.pass_time(1)
	_expect(int(simulation.snapshot()["actors"]["an"]["bladder"]) == 1, "短时行动的排泄压力不会因整数取整而丢失")
	var short_steps := LifeSimulation.new()
	var long_step := LifeSimulation.new()
	for sample in [short_steps, long_step]:
		var person: Dictionary = sample.actors["an"]
		person["hunger"] = 90
		person["fatigue"] = 95
		person["bladder"] = 0
		person["hygiene_need"] = 90
	for index in range(30):
		short_steps.pass_time(1)
	long_step.pass_time(30)
	var short_an: Dictionary = short_steps.snapshot()["actors"]["an"]
	var long_an: Dictionary = long_step.snapshot()["actors"]["an"]
	_expect(int(short_an["pain"]) == int(long_an["pain"]) and int(short_an["stress"]) == int(long_an["stress"]), "痛苦与应激不受时间切分方式影响")

	simulation.reset()
	an = simulation.actors["an"]
	an["bladder"] = 95
	an["hunger"] = 0
	an["fatigue"] = 0
	an["hygiene_need"] = 0
	_expect(simulation.pass_time(60), "可以无行动推进时间")
	var state: Dictionary = simulation.snapshot()
	_expect(int(state["actors"]["an"]["bladder"]) < 95, "憋不住后排泄压力下降")
	_expect(int(state["actors"]["an"]["hygiene_need"]) >= 35, "失控造成卫生后果")
	_expect(int(state["actors"]["an"]["stress"]) > 0, "失控增加应激")
	_expect(_has_event(state["events"], "排泄失控1次"), "失控有可见事件")

	simulation.reset()
	an = simulation.actors["an"]
	an["bladder"] = 90
	_expect(simulation.pass_time(1440), "可以快进一天")
	state = simulation.snapshot()
	_expect(_count_events(state["events"], "排泄失控") >= 2, "长时间快进保留多次失控")
	_expect(simulation.time_text() == "08:00", "跨日后时钟回到当天时间")

	simulation.reset()
	an = simulation.actors["an"]
	an["hunger"] = 90
	an["fatigue"] = 95
	an["bladder"] = 0
	an["hygiene_need"] = 90
	var mood_before: int = int(an["mood"])
	_expect(simulation.pass_time(180), "可以观察紧急需求")
	state = simulation.snapshot()
	_expect(int(state["actors"]["an"]["pain"]) > 0, "严重身体需求形成痛苦")
	_expect(int(state["actors"]["an"]["stress"]) >= 40, "多项刚需触发应激")
	_expect(int(state["actors"]["an"]["mood"]) < mood_before, "痛苦与应激影响心情")
	_expect(_has_event(state["events"], "进入应激状态"), "应激开始有可见事件")

	simulation.reset()
	an = simulation.actors["an"]
	an["hunger"] = 0
	an["fatigue"] = 0
	an["bladder"] = 0
	an["hygiene_need"] = 0
	an["mood"] = 40
	an["stress"] = 50
	an["unspoken_minutes"] = 90
	an["unentertained_minutes"] = 0
	simulation.actors["bo"]["sleeping"] = false
	simulation.step()
	state = simulation.snapshot()
	_expect(_has_event(state["events"], "拾起了故事书"), "应激状态下优先独自娱乐而非主动社交")

	simulation.reset()
	for index in range(3):
		simulation.step()
	state = simulation.snapshot()
	_expect(int(state["actors"]["an"]["energy_reserve"]) > 65, "进食补充长期能量储备")

	simulation.reset()
	an = simulation.actors["an"]
	an["hunger"] = 100
	an["energy_reserve"] = 2
	an["bladder"] = 0
	_expect(simulation.pass_time(120), "饥饿极高时仍可先存活")
	state = simulation.snapshot()
	_expect(str(state["actors"]["an"]["life_state"]) == "alive", "饥饿感到顶不立刻致死")
	_expect(int(state["actors"]["an"]["energy_reserve"]) == 1, "能量储备随时间下降")
	_expect(simulation.pass_time(120), "储备耗尽时继续推进")
	state = simulation.snapshot()
	_expect(int(state["actors"]["an"]["hp"]) < 100 and str(state["actors"]["an"]["life_state"]) == "alive", "能量储备耗尽先损伤 HP")
	_expect(simulation.pass_time(600), "持续营养不足进一步损伤 HP")
	state = simulation.snapshot()
	_expect(str(state["actors"]["an"]["life_state"]) == "dead", "长期能量耗尽最终使人饿死")
	_expect(str(state["actors"]["an"]["cause_of_death"]) == "营养耗尽", "死因得到记录")
	var frozen_pain: int = int(state["actors"]["an"]["pain"])
	var frozen_reserve: int = int(state["actors"]["an"]["energy_reserve"])
	_expect(simulation.pass_time(120), "死亡后世界仍可推进")
	state = simulation.snapshot()
	_expect(int(state["actors"]["an"]["pain"]) == frozen_pain and int(state["actors"]["an"]["energy_reserve"]) == frozen_reserve, "遗体的生理数值冻结")
	_expect(not simulation.pass_time(1441), "限制一次快进长度")

	call_deferred("_verify_interface")


func _verify_interface() -> void:
	var main_scene: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main_scene)
	var button: Button = _find_button(main_scene, "无行动快进 1 天")
	_expect(button != null, "界面提供无行动快进")
	if button != null:
		button.pressed.emit()
		_expect(int(main_scene.simulation.snapshot()["minute"]) == 1920, "快进按钮推进真实世界时间")
	if failures == 0:
		print("physiology_smoke: PASS")
	quit(0 if failures == 0 else 1)


func _has_event(events: Array, phrase: String) -> bool:
	for event in events:
		if str(event).contains(phrase):
			return true
	return false


func _count_events(events: Array, phrase: String) -> int:
	var count: int = 0
	for event in events:
		if str(event).contains(phrase):
			count += 1
	return count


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
		push_error("physiology_smoke: %s" % message)
