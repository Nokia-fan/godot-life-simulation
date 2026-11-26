---
created: 2026-09-30
status: approved
size: M
---

# 建筑空间接入方案

## 方案与决策

`MapDefinition` Resource + `data/maps/home.tres` 保存层级、Space、Boundary、Connector、ExteriorView、Facility。`MapWorld` 保存边界、破坏产生的连接器、已见外景和结构事件，提供快照、通道计算、最短耗时路径与标签文本。定义只读。

`LifeSimulation` 继续持有角色位置与时间，作为地图放置适配器。用 MapWorld 替换硬编码 ROUTES；自动行动一次只走一段路或开门。角色无需复制到另一份地图状态。`ItemWorld` 仍唯一持有物品。静态描述、标签文字和动态观察分别读取，界面渲染不写状态。

现有四房间的六条连接保留以保护生活切片；新加街道、地下储藏室、前门、厨房玻璃窗与密室隔墙。设施作为可查询数据，生活行动按可达设施选择目标；床位占用暂保持单床规则。

存档使用版本 1 的本地 Variant 数据，不反序列化对象，文件位于 `res://saves/`。加载先在候选 MapWorld/ItemWorld 验证引用、格式和实例，再一次性提交；失败保留当前游戏。当前属于命令执行后记事件的原型，尚未实现从事件日志重建全部状态。

## 文件与接口

新增 `scripts/map_definition.gd`、`scripts/map_world.gd`、`data/maps/home.tres`；修改 `scripts/life_simulation.gd` 的移动、设施与观察公开入口，`scripts/item_world.gd` 的状态恢复；修改 `scripts/main.gd` 加地图操作行和观察区。新测试 `tests/map_world_smoke.gd`、`tests/building_smoke.gd`；同步三类文档及模块说明。

MapWorld 的 `exits(space, allow_closed_doors)`、`route`、`channels`、`change_boundary`、`discover_views`、`restore_state` 只处理地图。LifeSimulation 的 `travel_to`、`operate_boundary`、`observe_place`、`save_game`、`load_game` 验证角色能力/位置，推进时间或提交状态；`scene_text` 是纯读取入口。

## 风险与验证

关键风险是多跳移动影响原有生活行为、边界被当作父子关系、观察泄露封闭室内信息、无效存档破坏当前状态。分别用旧生活/密室测试与新的门窗墙、食品跨空间、纯渲染、物品遗体保存恢复测试验证。布局检查选择器与底部按钮是否可用。

## 实施次序

1. 独立地图模块与模块测试（Luna xhigh 委派）。
2. 主任务集成移动、设施、观察、存档与界面。
3. 针对接口风险运行测试，检查窗口，更新实施结果。

## 范围差异

参考文档第一阶段还包含完整上下半身姿势、表情、设施嵌套容器和事件回放。本轮先完成建筑/观察/边界/持久化切片；这些扩展在设计文档明确排期，不宣称已实现。
