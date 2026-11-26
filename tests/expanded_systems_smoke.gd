extends SceneTree

var failures: int = 0


func _initialize() -> void:
	var simulation := LifeSimulation.new()
	var an: Dictionary = simulation.actors["an"]
	var bo: Dictionary = simulation.actors["bo"]
	_expect(bool(an["adult"]) and bool(bo["adult"]) and not an.has("age"), "当前角色只标记成人，不模拟年龄")
	_expect(str(an["gender"]) != str(bo["gender"]), "角色带有性别设定")
	_expect((an["aesthetic_tags"] as Array).size() > 1, "美学标签可以叠加")
	var preferred: Dictionary = bo.duplicate(true)
	preferred["beauty"] = 80
	preferred["aesthetic_tags"] = ["冷艳", "高冷"]
	var disliked: Dictionary = bo.duplicate(true)
	disliked["beauty"] = 20
	disliked["aesthetic_tags"] = ["邋遢"]
	_expect(SocialRules.first_impression(an, preferred) > SocialRules.first_impression(an, disliked), "审美、颜值和性别倾向共同影响初印象")
	an["location"] = "卧室"
	bo["sleeping"] = false
	var impression: int = simulation.assess_first_impression("an", "bo")
	_expect(impression == int(an["first_impressions"]["bo"]), "初印象写入个人记忆")
	_expect(simulation.assess_first_impression("an", "bo") == impression, "不会重复叠加初印象")
	var mood_before: int = int(an["mood"])
	_expect(simulation.interact_with_character("an", "bo", "chat"), "可执行闲聊意图")
	_expect(int(an["mood"]) != mood_before, "社交意图改变心情")

	simulation.reset()
	an = simulation.actors["an"]
	bo = simulation.actors["bo"]
	an["location"] = "卧室"
	bo["sleeping"] = false
	an["bladder"] = 99
	bo["bladder"] = 0
	var observer_mood: int = int(bo["mood"])
	_expect(simulation.pass_time(12), "推进到排泄失控")
	var state: Dictionary = simulation.snapshot()
	_expect(simulation.item_world.count("waste", "room", "卧室") >= 1, "失控留下房间排泄物")
	_expect(_has_event(state["events"], "目睹了"), "同室清醒角色能目击失控")
	_expect(int(bo["mood"]) < observer_mood, "旁观者心情受损")
	var shame_control := LifeSimulation.new()
	var lone: Dictionary = shame_control.actors["an"]
	lone["location"] = "卧室"
	shame_control.actors["bo"]["location"] = "厨房"
	lone["bladder"] = 99
	shame_control.pass_time(12)
	_expect(int(an["mood"]) < int(lone["mood"]), "被看到时当事人额外难堪")
	_expect(simulation.clean_room("an"), "可清理房间排泄物")
	_expect(simulation.item_world.count("waste", "room", "卧室") == 0, "清洁减少环境污染")
	var unashamed := LifeSimulation.new()
	var unashamed_actor: Dictionary = unashamed.actors["an"]
	unashamed_actor["location"] = "卧室"
	unashamed_actor["bladder"] = 99
	(unashamed_actor["internal_traits"] as Array).append("不在乎目光")
	unashamed.actors["bo"]["sleeping"] = false
	unashamed.pass_time(12)
	_expect(int(unashamed_actor["mood"]) > int(an["mood"]) - 2, "不在乎目光特质减轻目击羞耻")
	var dirty := LifeSimulation.new()
	dirty.item_world.spawn("waste", 1, "room", "卧室")
	dirty.actors["an"]["location"] = "卧室"
	dirty.actors["bo"]["sleeping"] = false
	var clean_mood_an: int = int(dirty.actors["an"]["mood"])
	var clean_mood_bo: int = int(dirty.actors["bo"]["mood"])
	dirty.pass_time(20)
	_expect(clean_mood_bo - int(dirty.actors["bo"]["mood"]) > clean_mood_an - int(dirty.actors["an"]["mood"]), "洁癖者更受脏乱环境影响")

	simulation.reset()
	an = simulation.actors["an"]
	bo = simulation.actors["bo"]
	an["location"] = "卧室"
	bo["sleeping"] = false
	_expect(simulation.mark_dead("bo", "测试"), "可生成遗体")
	var fear_before: int = int(an["stress"])
	_expect(simulation.remove_corpse_part("an", "bo", "左臂"), "遗体可逐部位拆解")
	_expect(int(an["stress"]) > fear_before, "残缺遗体加重恐惧")
	var fear_after_one_part: int = int(an["stress"])
	_expect(simulation.remove_corpse_part("an", "bo", "右臂"), "可继续拆解遗体")
	_expect(int(an["stress"]) > fear_after_one_part, "遗体越残缺，新增恐惧越强")
	_expect(StatusRules.has(an, "恐惧"), "恐惧是带持续时间的短期状态")
	_expect(not simulation.attack_character("an", "bo"), "不能攻击已死角色")

	simulation.reset()
	an = simulation.actors["an"]
	bo = simulation.actors["bo"]
	bo["sleeping"] = false
	an["location"] = "卧室"
	an["damage_dice"] = "2d6"
	bo["defense"] = 0
	simulation.combat_rng.seed = 9
	var hp_before: int = int(bo["hp"])
	_expect(simulation.attack_character("an", "bo"), "同室角色可执行掷骰攻击")
	_expect(int(bo["hp"]) < hp_before, "xDy 伤害扣减 HP")
	_expect(CombatRules.roll_dice("2d6", simulation.combat_rng) in range(2, 13), "2d6 结果在 2 到 12 之间")
	_expect(CombatRules.roll_dice("21d6", simulation.combat_rng) == 0, "无效骰式被拒绝")
	var biased := LifeSimulation.new()
	biased.reset_sealed_room()
	var biased_actor: Dictionary = biased.actors["an"]
	var victim: Dictionary = biased.actors["bo"]
	(biased_actor["internal_traits"] as Array).append("外貌至上")
	biased_actor["aesthetic_dislikes"] = {"高冷": -5}
	biased_actor["affinity"] = 20
	biased_actor["mood"] = 20
	biased_actor["energy_reserve"] = 4
	biased_actor["hunger"] = 95
	biased_actor["stress"] = 90
	_expect(SocialRules.bullying_tendency(biased_actor, victim), "外貌偏见与具体厌恶可形成欺凌倾向")
	biased.step()
	_expect(_has_event(biased.snapshot()["events"], "攻击"), "外貌偏见叠加极端求生压力时可能实际动手")
	_expect(str(victim["life_state"]) == "alive", "一次攻击不直接判定死亡")

	simulation.reset_sealed_room()
	an = simulation.actors["an"]
	_expect(simulation.set_force_awake("an", true), "可主动强撑不睡")
	an["fatigue"] = 95
	_expect(simulation.pass_time(960), "持续清醒积累睡眠债")
	_expect(int(an["sleep_debt_minutes"]) >= 800, "睡眠债与当前疲劳分开")
	_expect(StatusRules.has(an, "恍惚"), "严重睡眠债形成短期状态")
	_expect(_has_event(simulation.snapshot()["events"], "极度困倦"), "强撑过久出现失去清醒的后果")
	_expect(simulation.pass_time(480), "继续强撑使睡眠债长期积累")
	_expect(int(an["sleep_debt_minutes"]) >= 1200 and StatusRules.has(an, "感知失真"), "短暂打盹不能清除长期睡眠债")
	var low_mood := LifeSimulation.new()
	low_mood.actors["an"]["mood"] = 16
	low_mood.actors["an"]["hygiene_need"] = 90
	low_mood.pass_time(20)
	_expect(StatusRules.has(low_mood.actors["an"], "情绪低落"), "心情跌入极低区间形成短期状态")

	if failures == 0:
		print("expanded_systems_smoke: PASS")
	quit(0 if failures == 0 else 1)


func _has_event(events: Array, phrase: String) -> bool:
	for event in events:
		if str(event).contains(phrase):
			return true
	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("expanded_systems_smoke: %s" % message)
