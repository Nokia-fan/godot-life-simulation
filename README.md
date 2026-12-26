# 文字生活原型

使用 Godot 4.7 打开本目录的 `project.godot` 并运行，或在本目录执行：

```bash
godot --path .
```

默认手动操纵阿禾；点击“推进时间 (1回合)”让世界时间与 NPC 行动推进。需要观察阿禾自主生活时，主动开启托管；“连续推进 10 次”可快速看到整段场景。下方可开关阿禾的手、足、口、声音，再试站立、抓握和经口进食的动作门槛；“重置场景”恢复初始状态。角色卡分别显示外在身体特质和内在习惯特质。

连续推进结束后，右侧的“行动回顾”会对比两人的地点、心情和四项需求。拖动滑块或按左右方向键查看每一步发生的事，按 Home 回到总览，点“返回日志”看完整记录。回顾只保留最近一次连续推进。单步行动后可重新打开，重置、换场景或成功读档后清空。

在“食物放到”中选择客厅、厨房、卧室、卫生间或密室，再点“放一份食物”，即可给该房间增加一份甜奶面包。此场景操作会让两名角色得知新食物的位置，不推进世界时间；随后推进行动可观察角色前往该房间进食。连续推进行动还可观察如厕、清洁、听收音机与交流；娱乐和交流通过心情体现。

底部“建筑与观察”页可点击“建筑场景”，让阿禾从住宅外街道开始。选择客厅后点“走向所选地点”：第一次开门，下一次进屋；到更远目标需逐段移动。观察周围会登记外景知识，但不会进入建筑。选择前门可开关；相邻厨房玻璃窗可透视，演示破坏后可通过；密室隔墙破坏后也会新增出口，两个房间保持独立。新增街道与地下储藏室同样可放食物，NPC 会沿可达路线寻找。

直接打开建筑演示：`godot --path . -- --building-demo`。

“保存”和“读档”使用共享盘本项目 `saves/prototype.save` 的单个存档，保留时钟、角色与遗体、物品、边界和外景知识。没有有效存档时读档失败并保留当前游戏。破坏目前是无工具要求的原型演示；建房材料、承重、设施摆放尚未实现。

物品会显示在地点或角色的随身栏。可用“拾取房间首件物品”和“放下随身首件物品”演示转移；面包消耗后消失，故事书可以反复阅读。点“演示：柏死亡”，再点“阿禾靠近柏”，可以对遗体说话、拥抱、亲吻、搬动，或从“执行互动”菜单逐次卸下部位。卸下的部位先是可携带物品，再选择“处理部位”得到生肉；遗体本身不能直接吃。每次拆解会加重目击者的恐惧。若柏有随身物品，可用“取走对方首件遗物”。

角色有 HP、能量储备、痛苦、应激和短期状态。没有食物时，储备随时间下降；储备耗尽后 HP 持续受损，降到 0 才死亡。排泄过满会自动失控，在房间留下排泄物，并影响清醒的目击者；脏乱房间会持续降低卫生和心情，可在互动菜单选择清理。点“无行动快进 1 天”可观察长期后果。

点击“封闭房间试验”，两人会进入没有出口、设施和初始食物的密室；此时“连续推进”一次执行 100 个行动。通常会在地面睡觉；勾选“强撑不睡”可观察睡眠债、恍惚、感知失真和短暂失去清醒。极端饥饿时，普通人可能逐部位处理已死同伴并生食，虽然能短暂补充能量，却会因禁忌和生肉损失心情。绝境中的伤害念头会记入事件；特定的偏见、厌恶及低关系叠加时才可能主动攻击。可用“放一份食物”给密室增加食物，比较结局。

角色卡显示性别、吸引倾向、颜值、美学标签、MBTI、性格关键词和内外在特质；当前两人均为成人，不设置年龄。互动菜单提供打招呼、闲聊、倾诉、安慰、争执、欺凌和攻击。战斗命中掷 d20，伤害以 `xDy` 骰式（如 `1d6`）计算。这里的行动与生存规则都由本地模拟器执行。

## 当前验收状态

本项目包含生活模拟扩展实现及体验验收资料。2026-10-26 的记录包含 12/12 套测试、68 项体验回归及后续修复说明；历史文档中部分状态描述尚未统一。2026-12-26 新增行动回顾测试，Godot 4.7 下 13 套测试通过。

详见 [体验验收记录](work/life-expansion/qa-2026-10-26.md)。

[查看运行画面](artifacts/qa-2026-10-26/after.png)

自动验证：

```bash
godot --headless --path . --script res://tests/prototype_smoke.gd
godot --headless --path . --script res://tests/needs_smoke.gd
godot --headless --path . --script res://tests/items_corpse_smoke.gd
godot --headless --path . --script res://tests/physiology_smoke.gd
godot --headless --path . --script res://tests/sealed_room_smoke.gd
godot --headless --path . --script res://tests/traits_crisis_smoke.gd
godot --headless --path . --script res://tests/social_rules_smoke.gd
godot --headless --path . --script res://tests/expanded_systems_smoke.gd
godot --headless --path . --script res://tests/map_world_smoke.gd
godot --headless --path . --script res://tests/building_smoke.gd
godot --headless --path . --script res://tests/life_expansion_smoke.gd
godot --headless --path . --script res://tests/experience_smoke.gd
godot --headless --path . --script res://tests/action_review_smoke.gd
```

原型规则和模块边界见 [快速原型模块](docs/modules/quick-prototype.md)，下一轮设计见 [设计文档](docs/design.md)。


## 仓库与本地文件

源码、内容数据、设计/实施文档和验收摘要纳入 Git。Godot 缓存、本地存档、运行日志、调试原文件备份及本机技能链接不上传。所需 Godot 技能不属于游戏运行依赖；克隆后用 Godot 直接打开即可。
