extends SceneTree

var failures: int = 0


func _initialize() -> void:
	print("=== Running tests/life_expansion_smoke.gd ===")
	var sim := LifeSimulation.new()

	# 1. 验证控制层与托管（Q01, Q23）
	sim.set_player_control("an", false)
	_expect(sim.player_actor_id == "an", "设置阿禾为玩家控制角色")
	_expect(not sim.player_autonomy, "初始为完全手动状态")
	var initial_an_loc: String = str(sim.actors["an"]["location"])
	# 在手动状态推进，阿禾不应自选动作跑到厨房进食
	sim.step()
	_expect(str(sim.actors["an"]["location"]) == initial_an_loc, "手动模式下主角不自动移动或进食")

	# 开启托管后，主角开始自主生活
	sim.set_player_control("an", true)
	_expect(sim.player_autonomy, "开启托管自主决策")
	sim.step()
	sim.step()
	_expect(str(sim.actors["an"]["location"]) == "厨房" or int(sim.actors["an"]["hunger"]) < 80, "开启托管后阿禾自主前往厨房进食")

	# 高级切换角色（Q01）
	sim.set_player_control("bo", false)
	_expect(sim.player_actor_id == "bo", "高级选项成功切换操纵角色为柏")
	_expect(not sim.player_autonomy, "切换后柏为手动控制")

	# 2. 验证设施争用与等待（Q03, Q07）
	sim.reset()
	sim.facilities_occupancy["toilet"] = "bo"
	sim.actors["an"]["location"] = "卫生间"
	sim.actors["an"]["bladder"] = 60
	sim._seek_toilet(sim.actors["an"])
	_expect(_has_event(sim.events, "门外稍作等待"), "马桶被占用且需求不紧急时在门外等待")

	sim.actors["an"]["bladder"] = 90
	sim._seek_toilet(sim.actors["an"])
	_expect(_has_event(sim.events, "急迫地敲卫生间门催促"), "排泄急迫时敲门催促")

	# 3. 验证真实醒来机制（Q24）
	sim.reset()
	sim.actors["bo"]["sleeping"] = true
	sim.facilities_occupancy["bed"] = "bo"
	sim.bed_occupant = "bo"
	_expect(sim.wake_up("bo", "听到剧烈敲门声"), "外部刺激可以唤醒角色")
	_expect(not bool(sim.actors["bo"]["sleeping"]), "醒来后不再处于睡眠状态")
	_expect(sim.bed_occupant.is_empty(), "醒来后床位占用释放")

	# 4. 验证生活习惯（Q17）
	sim.reset()
	sim.actors["an"]["location"] = "客厅"
	var old_mood: int = int(sim.actors["an"]["mood"])
	var bread_id: int = sim.item_world.first("bread", "room", "厨房")
	sim.item_world.transfer_one(bread_id, "actor", "an")
	sim._eat_item(sim.actors["an"], bread_id)
	_expect(_has_event(sim.events, "顺应就餐习惯"), "顺应生活习惯获得额外心情加成")

	# 5. 验证个人目标开关（Q16）
	sim.reset()
	sim.set_goals_enabled("an", false)
	_expect(not bool(sim.actors["an"]["goals_enabled"]), "阿禾个人目标已关闭")
	sim.set_goals_enabled("an", true)
	_expect(bool(sim.actors["an"]["goals_enabled"]), "阿禾个人目标已开启")

	# 6. 验证NPC主动邀请、约定与履约/失约（Q18）
	sim.reset()
	var appt: Dictionary = sim.create_invitation("bo", "an", "dine", "客厅", 20)
	_expect(int(appt["id"]) == 1, "成功生成约定")
	_expect(str(appt["status"]) == "pending", "约定初始状态为待回应")
	_expect(sim.player_respond_invitation(1, true), "主角接受邀请")
	_expect(str(sim.appointments[0]["status"]) == "accepted", "约定状态变为已接受")

	# 推进时间至约定时刻，双方均在客厅
	sim.actors["an"]["location"] = "客厅"
	sim.wake_up("bo", "赴约准备")
	sim.actors["bo"]["location"] = "客厅"
	sim.minute = int(appt["time"])
	sim._check_appointments()
	_expect(str(sim.appointments[0]["status"]) == "completed", "双方到场，约定如期达成")
	_expect(_has_event(sim.events, "如期赴约"), "约定达成产生事件记录")

	# 验证无故失约降低信任
	var appt2: Dictionary = sim.create_invitation("bo", "an", "dine", "客厅", 30)
	sim.player_respond_invitation(int(appt2["id"]), true)
	sim.actors["an"]["location"] = "街道" # 阿禾不在场
	sim.actors["bo"]["location"] = "客厅"
	sim.minute = int(appt2["time"])
	sim._check_appointments()
	_expect(str(sim.appointments[1]["status"]) == "broken", "缺席导致约定破裂")
	_expect(_has_event(sim.events, "无故未能赴约"), "无故爽约记录失约责任")

	# 7. 验证心理动力三层分层与打破循环（Q25, Q26）
	var an: Dictionary = sim.actors["an"]
	var bo: Dictionary = sim.actors["bo"]
	# 请求被拒 -> 触发防备阶段上升
	var res1: Dictionary = PsychodynamicRules.process_social_event(an, bo, "request_rejected", {})
	_expect(res1["cycle_reinforced"], "被拒绝强化了防御循环")
	_expect(int(an["relations"]["bo"]["cycle_stage"]) >= 1, "防御阶段进入戒备退缩")

	# 持续良好相处/得到安慰 -> 积累正面证据，打破恶性循环
	PsychodynamicRules.process_social_event(an, bo, "comfort_received", {})
	var res2: Dictionary = PsychodynamicRules.process_social_event(an, bo, "comfort_received", {})
	_expect(int(an["relations"]["bo"]["cycle_stage"]) == 0, "正面关怀打破防御循环，回归基准相处")

	# 8. 验证存档与恢复（Version 2）
	const TEST_EXP_SAVE := "res://saves/life_expansion_test.save"
	_expect(sim.save_game(TEST_EXP_SAVE), "成功保存包含扩展数据的存档")
	var sim2 := LifeSimulation.new()
	_expect(sim2.load_game(TEST_EXP_SAVE), "成功加载恢复扩展存档")
	var snap: Dictionary = sim2.snapshot()
	_expect(int(snap["version"]) == 2, "存档版本为2")
	_expect(snap["actors"]["an"].has("psychodynamics"), "心理动力状态成功恢复")
	_expect(snap["actors"]["an"].has("relations"), "关系状态成功恢复")
	_expect(snap["actors"]["an"].has("personal_goals"), "个人目标成功恢复")

	if failures == 0:
		print("life_expansion_smoke: PASS")
	quit(0 if failures == 0 else 1)


func _has_event(events: Array, phrase: String) -> bool:
	for event in events:
		if str(event).contains(phrase):
			return true
	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("life_expansion_smoke failure: %s" % message)
	else:
		print("  PASS: %s" % message)
