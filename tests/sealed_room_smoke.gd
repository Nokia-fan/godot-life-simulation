extends SceneTree

var failures: int = 0


func _initialize() -> void:
	var simulation := LifeSimulation.new()
	simulation.reset_sealed_room()
	var state: Dictionary = simulation.snapshot()
	_expect(simulation.map_world.exits("密室").is_empty(), "密室没有出口")
	_expect(str(state["actors"]["an"]["location"]) == "密室" and str(state["actors"]["bo"]["location"]) == "密室", "两人进入密室")
	_expect((state["items"] as Array).is_empty(), "密室试验没有初始物品")
	for index in range(1500):
		simulation.step()
		state = simulation.snapshot()
		if str(state["actors"]["an"]["life_state"]) == "dead" and str(state["actors"]["bo"]["life_state"]) == "dead":
			break
	_expect(str(state["actors"]["an"]["location"]) == "密室" and str(state["actors"]["bo"]["location"]) == "密室", "试验期间无人离开密室")
	_expect(_has_event(state["events"], "地面蜷缩休息"), "无床时尝试地面休息")
	_expect(_has_event(state["events"], "排泄失控"), "没有卫生间时排泄失控")
	_expect(_has_event(state["events"], "进入应激状态"), "困境触发应激")
	_expect(_has_event(state["events"], "地面蜷缩休息"), "平常情况下会在地面睡觉")
	_expect(_has_event(state["events"], "生人肉"), "极端饥饿时会尝试食用遗体产出的生肉")
	_expect(str(state["actors"]["an"]["life_state"]) == "dead" and str(state["actors"]["bo"]["life_state"]) == "dead", "无食物时两人最终饿死")
	var unreachable := LifeSimulation.new()
	unreachable.reset_sealed_room()
	_expect(unreachable.add_food("厨房"), "可在密室外放置对照食物")
	unreachable.step()
	var unreachable_state: Dictionary = unreachable.snapshot()
	_expect(str(unreachable_state["actors"]["an"]["location"]) == "密室", "外部食物不能让角色离开密室")
	_expect(_has_event(unreachable_state["events"], "找不到通往那里的路"), "不可达食物线索会被识别")
	_expect((unreachable_state["actors"]["an"]["known_food_rooms"] as Array).is_empty(), "不可达食物线索不再反复驱动行动")
	print("sealed_room_smoke: minute=", state["minute"], " events=", (state["events"] as Array).size())
	for event in state["events"]:
		if str(event).contains("死亡") or str(event).contains("吃了生人肉"):
			print(event)
	if failures == 0:
		print("sealed_room_smoke: PASS")
	quit(0 if failures == 0 else 1)


func _has_event(events: Array, phrase: String) -> bool:
	for event in events:
		if str(event).contains(phrase):
			return true
	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("sealed_room_smoke: %s" % message)
