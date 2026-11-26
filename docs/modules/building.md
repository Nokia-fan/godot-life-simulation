# 建筑与空间模块

来源：`/home/lu/设计文档/地图场景模块/地图场景模块设计.md`。本切片将其建筑、边界、观察规则接入既有非格子生活模拟。

| 文件 | 职责与接口 | 状态所有权 |
| --- | --- | --- |
| `scripts/map_definition.gd` + `data/maps/home.tres` | 定义 hierarchy、spaces、boundaries、connectors、exterior_views、facilities | 只读 Resource；基本描述不含会变化的门墙状态 |
| `scripts/map_world.gd` | `get_space`、`facilities_in`、`has_facility` 查询定义；`channels`、`exits`、`route` 查询观察/通行；`change_boundary` 执行边界命令；`discover_views` 登记知识；`render_environment` 只渲染标签；`snapshot`/`restore_state` | boundary_states、known_views、event_log；破坏后的连接器由状态派生 |
| `scripts/life_simulation.gd` | `reset_building_demo`、`travel_to`、`operate_boundary`、`observe_place`、`scene_text`、`save_game`、`load_game`，整合需求、能力、时间、事件与地图 | 角色位置仍由模拟器持有；每次移动写 ActorMoved；不复制 Actor 到 MapWorld |
| `scripts/item_world.gd` | `restore_state` 验证物品编号、定义、数量、元数据与持有者类型，提交实例；引用存在性由 LifeSimulation 验证 | 物品唯一归属；恢复后 next_instance_id 高于现有最大编号 |
| `scripts/main.gd` | “生活与角色”与“建筑与观察”页；建筑场景、目标移动、观察、边界操作、保存/读档 | 只调用命令/读取快照；全局地点列表标明是原型观察器 |

## 契约

- `route` 返回包含起点和目标的空间 ID 列表；不可达为空。规划可包含未锁闭门，实际 `exits` 默认不包含闭门。
- `travel_to` 的 true 表示这一步成功开门或移动，不表示已到最终地点；重复操作可沿多段路线前进。
- `observe_place` 耗时 1 分钟并登记知识；`scene_text` 纯读取，反复渲染不会消耗时间或登记知识。
- 角色移动、边界命令经各自入口更新并记事件。完整事件回放暂未提供。空间基本描述、环境标签文本不扫描物品与角色；动态观察只读同室及一段视觉通道的事实。
- `save_game` 默认写 `res://saves/prototype.save`，只允许本项目 saves 下的路径；用临时文件后替换。`load_game` 禁止反序列化对象，在候选地图、物品与角色字段/引用验证成功前不改当前状态。
- 战斗随机种子和当前序列状态也随存档恢复；后续骰子延续保存时的序列。
- 普通设施需求按可达查询。当前只有一张床、一个厕所，尚无多人排队/占用推广。NPC 未实现自动破坏、钥匙与权限；地图暂固定，不提供拖拽造房。

## 验证入口

`tests/map_world_smoke.gd` 覆盖静态层级、门窗墙通道、路径、连接器、知识、纯标签文字和动态恢复；`tests/building_smoke.gd` 覆盖真实移动/食物、观察、能力和邻接门槛、密室破洞、遗体搬运、存档及按钮集成。既有生活与密室测试作为回归。
