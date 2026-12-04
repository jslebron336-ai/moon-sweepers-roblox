# Moon Sweepers Roblox 改造审计

对照 [Rocs 的改造文档](https://app.devin.ai/attachments/adaa9591-9f1f-4379-b046-938b1c1953bb/moon_sweepers_roblox_redesign.md) 00–17 节；以下是改动前的 `origin/main`（`c669b73`）基线，未合并 PR 不计入。按 [Issue #2](https://github.com/jslebron336-ai/moon-sweepers-roblox/issues/2) 分工：Ada 负责服务端清洁权威、经济、工具、地图与进度存档；Carl 负责机器人、手机操作/HUD、音效与特效、付费外观、全服榜/每日奖励；共同项在各自代码内交付，服务端接口由 Ada 审核。

## P0：首版

| 对照项 | 状态 | 代码证据与差距 | 归属 |
|---|---|---|---|
| 手机第三人称、移动清洁开关、保留 PC | 部分已有 | `src/client/HUD.client.luau` 已有 Tool 键鼠/手柄操作及触屏长按；`src/client/MissionView.luau` 有安全区与尺寸缩放。Rojo 未覆盖 Roblox 默认镜头/移动；没有随移动清扫、自动装备、有效范围或横屏实测。 | Carl |
| 清洁视听反馈、性能 | 部分已有 / 风险 | `src/server/World.luau` 的 dust Part 透明度随余量变化；`src/server/Game.server.luau` 仅在有效手扫时确认位置；`src/client/MissionFeedback.luau` 逐次创建粒子实例并复用音源，`src/client/LunarDust.client.luau` 又根据背包变化发射粒子，可能把机器人产量当成手扫。没有统一质量预算、真机帧时数据。 | Carl（表现）；Ada（世界状态） |
| 10 秒首扫、60 秒首升 | 部分已有 / 待测 | `src/server/World.luau` 出生点 Z=-9，第一排月尘 Z=6；`src/shared/Rules.luau` 首包 22×2 CR ≥ 首升 40 CR；`src/client/HUD.client.luau` 有文字引导，但需先装备、扫、到站确认并升级；没有耗时数据。 | 共同：Ada 节奏、Carl 输入和提示 |
| 清扫→背包→出售→升级、前期自动出售 | 闭环已有 / 自动出售冲突 | `src/server/Game.server.luau` 按尘种累计价值，回站持按结算并验证距离，另有扩容站和好友加成；没有走入即售或一键回站。`tests/Rules.test.luau` 测经济、混装、首包和好友系数，不测交互耗时。 | Ada；Carl 配合 HUD |
| 6–8 成长节点，先验证 2–3 种玩法 | 部分已有 | `src/shared/Rules.luau` 已有七档、不同半径与扫格数；`src/server/Game.server.luau` 有独立工具模型但共用同一按半径选格排序逻辑，没有独立扇形、自动吸附、载具等。 | Ada |
| 首台免费机器人、运输/探索原型 | 部分已有 / 冲突 | `src/server/DroneService.luau`、`src/client/DroneHUD.client.luau` 有限一台 Kestrel 跟随、工作和满载状态；`src/shared/DroneConfig.luau` 需 36 CR。死亡保留部署，重生/退出收回，没有永久所有权、运输、探索、养成或编队。 | Carl（机器人）；Ada（如需持久层或新资源） |
| 三个可探索区域 | 数量已有 / 内容部分已有 | `src/shared/Rules.luau`、`src/server/World.luau` 有着陆区、Glacier Rift（Lv3）、Ember Basin（Lv5），不同资源售价、布景和往返气闸；不等同于文档的陨石矿藏、基地维修和自动产出。清扫 HUD 汇总三区，不是每区目标界面。 | Ada；Carl 负责目标展示 |
| 多人同步、公平、反作弊、重连 | 部分已有 / 风险 | `src/server/Game.server.luau` 校验装备、冷却、范围/区门与背包；`collectNearby` 不让出执行权，先扣格再给背包，首到者共享资源；仅整区清空后 12 秒刷新，局部耗尽和高等级玩家竞争仍需测。以服务端观察的角色位置判断，不等同于完整反传送检测。 | Ada |
| 个人存档与旧档 | 部分已有 | `src/server/ProgressStore.luau`、`src/server/SaveData.luau` 有 60 秒周期保存、退出/关闭保存、重试、版本 1 读取、修订冲突保护；只存金币/装备/重生。区权限由工具等级重算；月尘、地块、机器人部署不保存。已测纯数据逻辑，真实 DataStore/并行会话和断线待核验。 | Ada；Carl 提供机器人需求 |
| 手机性能、漏斗与实验参数 | 部分已有 / 埋点缺失 | Rojo `default.project.json` 未声明 Streaming；三区合计 495 个可清扫 Part，`collectNearby` 每次扫描本区全部格后局部排序，世界状态属性直接复制。机器人约 20 Hz 跟随、1.4 秒清扫，无全图寻路。基线没有 AnalyticsService、版本/试验分组、设备或加载漏斗。 | 共同：Carl 负责输入/FX/机器人预算和分析模块；Ada 负责世界性能和权威采集点 |

## P1：验证通过后

| 对照项 | 状态 | 代码证据与差距 | 归属 |
|---|---|---|---|
| 个人基地、机器人编队 | 缺失 | `src/server/World.luau` 的 Outpost 是公共枢纽；`src/server/DroneService.luau` 每人单台、无基地/队伍数据。 | 共同：Ada 基地和权限，Carl 编队 |
| 隐藏宝藏、图鉴、探索 | 缺失 | `src/server/Game.server.luau` 清扫仅产尘和区进度；`src/shared/Rules.luau` 仅尘种/售价/等级门槛。 | Ada；Carl 负责探索机器人与界面 |
| 陨石清洁、协作任务 | 部分已有 | `src/server/Game.server.luau` 有共享清扫/刷新；`src/server/FriendBonus.luau`、`FriendCache.luau` 有同服好友奖励，没有陨石事件、贡献积分或贡献奖励。 | 共同：Ada 事件/结算，Carl 公共展示 |
| 每日任务、有限离线收益 | 缺失（主线） | 主线没有每日/离线结算。PR #17 的 `src/server/MissionCalendar.luau`、`MissionLedger*.luau`、`src/client/MissionCalendar.client.luau` 是独立在审每日奖励和全服榜，不等于清洁任务或离线机器人收益。 | Carl；Ada 审奖励与未来离线持久化 |
| 可选商业化、机器人外观、便利 | 部分已有 | `src/shared/CosmeticsConfig.luau` 的 Pass/Product ID 均为 0；`src/client/CosmeticsShop.client.luau` 与 `src/server/Cosmetics.server.luau` 支持金饰与计时星尘、Studio 预览；`CosmeticsReceipts.luau`、`CosmeticsStore.luau` 有幂等收据/存储。不是机器人外观或便利权益；生产商品与收据流程待核验，不改正式商品。 | Carl |

## P2：数据支持后

| 对照项 | 状态 | 代码证据与差距 | 归属 |
|---|---|---|---|
| 自由建设、流水线、物流网络 | 缺失 | `src/server/Landscape.luau` 和 `World.luau` 生成固定场景；只有手动运尘和跟随清扫。 | 共同：Ada 建造/生产，Carl 物流机器人/交互 |
| 新星球/远征、赛季 | 部分已有 / 冲突 | `src/shared/Rules.luau` 和 `src/server/Game.server.luau` 的 Rebirth 重置金币/背包/装备并加出售倍率；不是保留收藏的远征，无第二星球或赛季。 | Ada（进度和世界）；Carl（展示/活动） |
| 高级编队、工业基地、长期科技 | 缺失 | `src/server/DroneService.luau`、`src/shared/DroneConfig.luau` 仅单机，`src/server/SaveData.luau` 无科技或工业状态。 | 共同：Ada 科技和基地，Carl 编队 |

## 外部依赖与核验边界

- `README.md` 指定 Luau CLI 和 Rojo 7；`tests/Rules.test.luau` 覆盖纯经济、等级/区域、版本/重生、外观收据和好友缓存，基线组均通过。Rojo 将 `src/shared`、`src/server`、`src/client` 分别映射到 ReplicatedStorage、ServerScriptService、StarterPlayerScripts；无仓库内 Studio 场景二进制或有效 pre-commit 钩子。
- [PR #16](https://github.com/jslebron336-ai/moon-sweepers-roblox/pull/16) 检视时为 `81e95b5`：`World.luau` 与 `RegolithTrail.luau` 调整月面轨迹，另改 `Game.server.luau`、删客户端月球氛围脚本并扩测试。由另一会话处理 rebase 和私测，不合并、发布或复用其未合并成果。[PR #17](https://github.com/jslebron336-ai/moon-sweepers-roblox/pull/17) 为 `5c234a8`；接入后关注双方 HUD、Game、测试文件的并行变更。
- **待核验**：实际发布 place 的场景/资产与授权、镜头/方向/Streaming 属性、Creator Dashboard/私测配置、商品归属与 ID、Studio API 权限及数据隔离、音频解码与播放；仓库无法证明发布内容与 Rojo 一致。竞品、商业化和保留率历史数值不是验收事实。
