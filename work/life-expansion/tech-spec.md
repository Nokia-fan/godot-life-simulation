---
created: 2026-10-26
status: approved
size: L
---

# 生活模拟扩展系统架构设计（Tech Spec）

实施状态（2026-10-26 复核）：**部分实现**。下列为目标架构；真实并发调度、目标推进、完整约定活动和心理反馈行为链尚未完成。当前实现与复现见 [体验验收记录](qa-2026-10-26.md)。

## 架构与核心设计

本切片在保护既有代码与数据格式的前提下，对 `LifeSimulation` 进行扩展升级，并新增 `PsychodynamicRules` 规则类，协同 `NeedRules`、`SocialRules`、`StatusRules`、`MapWorld`、`ItemWorld`。

### 1. 控制层（Control Layer）
- `player_actor_id: String`: 默认 `"an"`。
- `player_autonomy: bool`: 默认 `false`（完全手动）。若 `player_actor_id` 为空（如旧单例测试环境），所有在世角色均为自主 NPC，确保旧测试零破坏兼容。
- `goals_enabled: bool`: 角色目标开关（主角可由玩家切换，NPC 默认开启）。
- `set_player_control(actor_id: String, autonomy: bool)`: 切换操控角色或托管状态，不耗费游戏时间。

### 2. 行动调度与多角色并发推进（Action Scheduler & Concurrent Simulation）
- 每个角色维护 `current_action: Dictionary`：
  - `type`: `"idle"`, `"travel"`, `"eat"`, `"sleep"`, `"toilet"`, `"wash"`, `"entertainment"`, `"interact"`, `"wait"`, `"operate_boundary"`
  - `start_minute: int`, `duration: int`, `remaining_minutes: int`
  - `facility_type: String`（如 `"bed"`, `"toilet"`, `"wash"`, `"sofa"`）
  - `target: String`, `data: Dictionary`
- 推进逻辑：
  - 空闲角色（`remaining_minutes <= 0`）：
    - 若为自主角色（NPC 或开启托管的主角）：调用决策逻辑确定下一项行动；
    - 若为手动主角：若无玩家指令则保持 `"idle"`，不擅自进行日常行为。
  - 调度推进步长 `dt`：
    - 在回合制下，支持指定推进 `dt` 分钟（例如单步 10 分钟，或按最近一个动作剩余时长推进）；
    - 所有进行中行动同时扣减 `remaining_minutes -= dt`；
    - 所有在世角色同步推进生理代谢（`NeedRules.advance`）；
    - 检查醒来与打断条件；
    - 行动完成（`remaining_minutes <= 0`）时，提交行动产物与需求结果，并释放设施占用。

### 3. 设施占用（Facilities Occupancy）
- `facilities_occupant: Dictionary`:
  - 统一管理设施当前使用者：`bed`, `toilet`, `wash`, `sofa`。
  - `claim_facility(facility_type, actor_id)`: 占用设施。
  - `release_facility(facility_type, actor_id)`: 释放设施。
  - 角色尝试使用设施时，若已被占：
    - 生理紧迫度低：在外等待（推迟尝试）或寻找替代地点（沙发/地面）；
    - 生理紧迫度高（如 `bladder >= 85`）：敲门催促，记录事件。

### 4. 真实醒来与环境打断（Q24）
- 自然醒来：睡眠时长达到计划时间或疲劳降低到 0。
- 外部与生理打断：
  - 严重生理不适（饥饿储备耗尽受创、排泄失控）；
  - 外部刺激（敲门催促、受到攻击、邻近破坏声响）；
- 打断处理：
  - 立即终止睡眠并释放床位；
  - 依据已睡眠的真实时长（`actual_slept_minutes`）结算疲劳与睡眠债恢复，绝不提前或重复结算未发生的睡眠时长。

### 5. 个人目标与生活习惯（Q16, Q17）
- `personal_goals`: 角色目标列表（如交好、储备食物、整理住处）。
- `habits`: 习惯偏好（睡前洗浴、客厅就餐等）。
- `PsychodynamicRules` 负责计算习惯匹配加成与目标推进，在紧急需求（>85）出现时自动降级避让。

### 6. NPC 主动邀请与约定（Q18）
- `appointments`: 约定状态列表（`id`, `inviter`, `invitee`, `activity`, `location`, `time`, `status`, `reason`）。
- 履约检查：到达预定时间窗口，双方均在预定地点则履约成功，增进关系与信任；
- 失约检查：一方未到场，根据其生理紧急状态判断是“突发危机”还是“无故爽约”，分别结算。

### 7. 心理动力机制分层与关系循环（Q25, Q26）
- `relations[target_id]`:
  - `affinity: int`（亲近度，-100~100）
  - `trust: int`（信任度，0~100）
  - `resentment: int`（芥蒂，0~100）
  - `cycle_stage: int`（防御循环阶段）
  - `positive_evidence: int`, `negative_evidence: int`
- 心理动力三层：
  - `wish`: 当前深层愿望（渴望温暖、保护边界、寻求自主等）；
  - `interpretation`: 主观解读（基于信任度与历史防御评估对方行为）；
  - `expression`: 外在表达（防御冷淡、坦诚相待、回避客套）。
- 循环反馈与打破机制：
  - 负向循环：遭遇冷淡或拒绝 -> 解释为“被排斥” -> 强化防御 -> 外在更加冷淡；
  - 正向打破：对方真诚解释、履约、安慰 -> 获得正面证据 -> 降低防御壁垒 -> 恢复信任。
- 重要经历记忆（`memories`）：记录经历的重大事件，作为剧情呈现与后续判断依据。

### 8. 存档持久化
- 存档版本升至 2（向前兼容解析版本 1 存档）。
- 序列化 `player_control`、`current_actions`、`facilities_occupant`、`relations`、`goals`、`habits`、`appointments`、`memories`。
