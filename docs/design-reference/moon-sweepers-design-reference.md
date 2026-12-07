<div class="cover">
  <div class="cover-kicker">INTERNAL GAME DESIGN REFERENCE · 内部工程参考资料</div>
  <h1>Moon Sweepers<br><span>月面清扫队</span></h1>
  <p class="cover-sub">玩法系统 · 设计思路 · 视觉元素参考</p>
  <img src="assets/game-icon.png" alt="Moon Sweepers icon" class="cover-icon">
  <div class="cover-meta">
    <b>版本</b> v1.0 · 2026-12-07<br>
    <b>对象</b> 游戏策划、客户端/服务端工程师、UI/美术、测试<br>
    <b>仓库</b> jslebron336-ai/moon-sweepers-roblox
  </div>
  <div class="cover-note">本文件用于内部设计与工程对齐。竞品/原作截图只作分析参考，不得直接作为正式资产使用。</div>
</div>

<div class="page-break"></div>

# 01 · 如何使用这份参考

这份 PDF 把现有 Roblox 版本、Steam 原版拆解、Rocs 改造方案、数值提案和 PR 46 的美术方向整合为一份工程可用参考。它不是单纯的“愿望清单”：每一节都尽量区分 **已实现事实** 与 **待验证设计**。

<div class="legend">
  <span><i class="dot implemented"></i>已实现：当前 main 分支可读到的系统或数值</span>
  <span><i class="dot partial"></i>部分实现：已有原型，但离设计目标仍有差距</span>
  <span><i class="dot proposal"></i>提案/目标：来自设计或数值文档，未经最终批准</span>
</div>

## 资料来源优先级

| 优先级 | 资料 | 用途 |
|---:|---|---|
| 1 | 当前仓库 `main`：`src/shared/Rules.luau`、服务端/客户端实现、README | 已上线/已实现的事实依据 |
| 2 | Issue #19《Roblox 改造方案（Rocs）》及 Carl 的视频对比报告 | 产品方向、Steam 原版差异、改造原则 |
| 3 | `moon_sweepers_roblox_redesign.md` / `moon_sweepers_roblox_research.md` | 市场、竞品、原版系统拆解与长期设计 |
| 4 | `docs/economy-design.md`（PR 33 提案） | 候选经济与长期进度模型；**数值未获最终批准** |
| 5 | PR #46：菜单美术、进度引导、一体化基地布局 | 当前 UI/美术语言和基地布局参考 |

## 关键术语

| 术语 | 含义 |
|---|---|
| CR / Credits | 游戏内信用点，不出售 Robux 直接兑换；由月尘出售和奖励获得 |
| 尘 / dust unit | 服务器结算的最小资源单位；当前显示换算为 `0.1 kg/unit` |
| Tile / 地块 | 可清扫格。当前格宽 8 studs，清扫状态共享给同服务器玩家 |
| Zone / 区域 | 一片有独立尘种、售价、准入门槛和清扫进度的地图 |
| Shard / 月晶碎片 | 完成地块后获得的长期 meta 货币，用于档案馆永久升级和职业 |
| Build socket / 建造位 | 预设机器放置格，不是自由建造；降低移动端操作成本 |

<div class="callout warning"><b>边界：</b>本文中的未来人数、留存、售价、时间和经济数值都是设计假设或候选模型，不是已批准上线指标。涉及正式经济、付费、存档迁移或概率奖励时，必须先由项目负责人确认。</div>

<div class="page-break"></div>

# 02 · 产品定位与设计支柱

## 一句话定位

**月球清洁模拟器 × 自动化经营 × 装备成长 × 多人合作。** 玩家从一把牙刷开始，把“脏月球”一点点扫成可见的干净世界，最终从手工清洁工成长为自动化月球基地负责人。

传播钩子：**From a Toothbrush to a Galactic Empire. / 从一把牙刷，到星际清洁帝国。**

## 三种核心快乐

| 快乐 | 玩家感受 | 工程表达 |
|---|---|---|
| 清洁解压 | “我亲手把脏的地方变干净了” | 每块地有清晰前后对比、连续扫痕、吸附/粒子/音效反馈 |
| 成长反差 | “刚才还在用牙刷，现在开着清扫车/指挥机器” | 工具不只加数值，还要改变清扫形状、移动方式和规模 |
| 自动化成就 | “系统在我规划下持续运转” | 机器人、载具、工厂和传送带真实产出，而非纯装饰宠物 |

## Steam 原版 → Roblox 改造方向

| 设计维度 | Steam 原版倾向 | Roblox 改造方向 |
|---|---|---|
| 进入方式 | 付费购买，玩家有耐心学习 | 免费进入，10 秒内展示核心快乐 |
| 操作 | 第一人称、键鼠/手柄 | 第三人称俯视为默认，移动端优先，单手核心操作 |
| 教学 | 可以渐进理解复杂系统 | 边玩边学；图标、光束、短句，少用弹窗 |
| 成长 | 慢速积累、长链路自动化 | 前期快速反馈，后期逐步加深自动化和基地规划 |
| 目标 | 清扫整个月球 | 区域目标 + 个人月面长期进度并存 |
| 社交 | 熟人合作 | 陌生人同服、好友加成、共享公共进度 |
| 生命周期 | 相对完整的一次性体验 | 持续更新、长期成长、活动与回访 |

## 竞品结论

Roblox 上已经出现同题材头部产品，说明题材被验证；但早期竞品的常见问题是只复制“牙刷扫地 + 数值升级”，缺少中后期的载具、自动化产线与长期目标。我们的差异化不是换一个月球皮肤，而是：

1. 手感更好的清洁反馈；
2. 更清楚的升级反差；
3. 早期可理解的自动化；
4. 可以持续扩展的基地、工厂、车队和月面图鉴。

<div class="callout"><b>设计原则：</b>复刻核心快乐，而不是复刻完整玩法。先打磨 Roblox 前 15 分钟，再扩充 Steam 原版的大工厂和复杂物流。</div>

<div class="page-break"></div>

# 03 · 核心玩法循环与玩家旅程

## 基础循环

<div class="loop">
  <div>清扫月尘<br><small>Sweep</small></div><b>→</b>
  <div>装满背包<br><small>Collect</small></div><b>→</b>
  <div>回站出售<br><small>Sell</small></div><b>→</b>
  <div>升级装备<br><small>Upgrade</small></div><b>→</b>
  <div>解锁区域/自动化<br><small>Expand</small></div>
</div>

| 循环层级 | 建议节奏 | 玩家目标 |
|---|---:|---|
| 核心循环 | 20–60 秒 | 清扫、收集、出售、看到金币和进度增长 |
| 阶段循环 | 3–5 分钟 | 完成小区域、升级装备、获得机器人或新能力 |
| 成长循环 | 15–30 分钟 | 解锁新区域、车队、工厂或 Archive 永久升级 |
| 长期循环 | 数天至数周 | 职业、图鉴、Rebirth/远征、多星球扩展 |

## 新手前 15 分钟（目标体验）

| 时间 | 玩家应该经历 | 验收重点 |
|---:|---|---|
| 0–10 秒 | 出生在月尘附近，装备牙刷并开始清扫 | 不需要阅读长教程；第一块尘立即变化 |
| 10–30 秒 | 背包接近装满，被引导到 01 Depot 出售 | 金币增加可见，下一次目标明确 |
| 30–60 秒 | 买到第一次工具升级 | 清扫范围/形状变化明显 |
| 1–3 分钟 | 完成第一块完整 tile 或小区域 | 获得 tile bounty 和 Shards，理解长期进度 |
| 3–5 分钟 | 建造/获得第一台自动化设备或无人机 | 自动化真实产出，玩家愿意继续投资 |
| 5–10 分钟 | 使用车辆或更高阶工具 | 从步行清洁转向更大规模清洁 |
| 10–15 分钟 | 解锁新区域或新系统 | 有新资源、新视觉和下一阶段目标 |

<div class="callout warning"><b>不要把“牙刷阶段”做成长时间低效刷地。</b>牙刷的意义是让后续升级产生反差；如果玩家在第一分钟就感到重复和疲劳，核心钩子反而失效。</div>

## 教学原则

- 教学在需要时出现：光束、地面箭头、短句、图标高亮。
- 不用强制弹窗阻挡移动；不要求玩家先读完说明再玩。
- 玩家失败时给出下一步，而不是只显示错误：满背包 → 指引回 Depot；工具不足 → 指引升级。
- 中英文双语必须同步设计；欧美玩家优先，中文不是事后补丁。

<div class="page-break"></div>

# 04 · 当前 Roblox 版本总览

以下以 `main` 分支（2026-12-07）为准。它已经不是最初的“手扫 + 卖尘”MVP，而是包含自动化、车队、工厂、meta 进度和双语引导的版本。

## 系统矩阵

| 系统 | 状态 | 当前实现要点 |
|---|---|---|
| 手动清扫 | <span class="tag implemented">已实现</span> | 7 档工具、不同 reach/tiles/pattern；服务端校验装备、范围、冷却和区域权限 |
| 背包/出售 | <span class="tag implemented">已实现</span> | 7 档背包；01 Depot 自动出售半径 8 studs；混装尘按来源价格结算 |
| 区域 | <span class="tag implemented">已实现</span> | Outpost Field、Glacier Rift、Ember Basin 三区，不同尘价和工具门槛 |
| 共享进度 | <span class="tag implemented">已实现</span> | 同服务器共享 tile 状态；整区清空后 12 秒重新积尘 |
| Rebirth | <span class="tag implemented">已实现</span> | 满级工具后重置 CR/装备/货物，每次 +50% 基础出售倍率 |
| Kestrel 无人机 | <span class="tag implemented">已实现</span> | 36 CR，一台跟随无人机；普通重生保留，主动 Rebirth/离开收回 |
| 固定建造 | <span class="tag implemented">已实现</span> | 预设 socket 放置 Auto-Sweeper 和 Capsule Catcher，最多 12 个传统机器 |
| Fleet 车队 | <span class="tag implemented">已实现</span> | 多人可共同出资；Pathfinder 与 Mare 两辆清扫车，Hopper 到 Depot 卸货 |
| Factory 工厂 | <span class="tag implemented">已实现</span> | 9×7 网格、传送带/分流/合流、破碎机、压机、太阳能供电 |
| Lunar Archive | <span class="tag implemented">已实现</span> | tile 完成产 Shards；永久升级和 10 个顺序解锁职业；Rebirth 后保留 |
| 任务/排行榜 | <span class="tag implemented">已实现</span> | 每日奖励、累计月尘 leaderboard、好友出售加成 |
| 外观商业化 | <span class="tag implemented">已实现</span> | Lunar Gold Trim game pass、Stardust Wake 15 分钟特效；视觉-only |
| 多语言/新手引导 | <span class="tag implemented">已实现</span> | 英文/中文自动切换；目标条、光束路线、Archive/Rebirth 首次插图引导 |
| 复杂自由工厂 | <span class="tag proposal">设计目标</span> | 当前是模块化网格与预设建造位，不是 Steam 原版自由铺设 |
| 5 区/10 档/机队槽位 | <span class="tag proposal">数值提案</span> | 来自经济提案，**未批准**，不能当作当前实现或确定排期 |

## 当前玩家主线

1. 出生在一体化前哨站入口附近，穿过青色线进入 Outpost Field。
2. 装备 Toothbrush，长按或移动端 SWEEP 开始清扫。
3. 背包有尘后回 01 Depot 自动出售；首包可负担第一次工具升级。
4. 02 Tools 升级工具，03 Backpack 升级容量；早期有免费背包升级引导。
5. 用 Build Hammer 在建造位放 Auto-Sweeper / Capsule Catcher，购买 Kestrel Mk I。
6. 工具 Lv3/Lv5 分别解锁 Glacier Rift / Ember Basin；返程气闸回基地出售。
7. 后期共同出资车辆、建设工厂、在 Archive 投入 Shards，最终选择 Rebirth。

<div class="page-break"></div>

# 05 · 世界结构、基地与区域

## 一体化前哨站（PR 46 后的布局）

当前基地是一个连通大厅：入口正对月尘场，01 Depot 在入口内侧最短路径上；各功能在独立翼间，Fleet 停车区和 Factory 网格在室外，Glacier 在西侧、Ember 在东侧。目标是让玩家少迷路、少折返，并让“回站出售”成为自然路线。

| 站点 | 功能 | 设计意图 |
|---|---|---|
| 01 DEPOT | 出售月尘 / Fleet 卸货 | 新手第一目标；放在入口最短动线 |
| 02 TOOLS | 工具升级 | 用明显对比展示 reach、tiles、宽度和速度变化 |
| 03 BACKPACK | 背包扩容 | 早期免费升级让玩家理解容量价值 |
| 04 REBIRTH | 重置并换取永久倍率 | 可选长期目标，不能强迫或误导玩家 |
| 05 DRONES | Kestrel 无人机 | 第一台自动化伙伴，降低重复劳动 |
| 06 OUTFITS | 外观商店 | 视觉-only，不影响核心公平 |
| 07 LUNAR ARCHIVE | Shards、永久升级、职业 | 长期 meta 目标；转生后保留 |
| Fleet / Factory | 车队与工厂 | 中后期规模和规划玩法 |

## 当前三区

| 区域 | 尘种 | 工具门槛 | 单价 | 地块数 | 视觉方向 |
|---|---|---:|---:|---:|---|
| Outpost Field | Lunar dust | Lv1 | 2 CR/unit | 19×12 = 228 | 沙色月尘、白橙基地、青色导航 |
| Glacier Rift | Frost dust | Lv3 | 3 CR/unit | 13×9 = 117 | 冰蓝、寒冷裂谷、更高价值 |
| Ember Basin | Ember dust | Lv5 | 5 CR/unit | 15×10 = 150 | 橙红、热区、高风险高回报 |

整区清空后当前会在 12 秒后重新积尘。这个机制保证同服务器新人仍有资源，但也意味着“共享地表视觉状态”不等于“个人长期完成度”。未来全月清洁度应当是**个人持久进度**，与公共区域刷新分开。

## 新区域设计规则

- 每个新区必须带来新的路线形态、资源价值或工具用途，不能只换颜色。
- 区域入口要有明确解锁条件、返程路径和可视目标；不要让玩家背着满包长距离迷路。
- 公共区域可重复清洁，个人任务进度独立保存；高等级玩家不能清光资源让新人无事可做。
- 提案中的 Terminator Ridge / Far-Side Vault 尚未实现，只是经济模型候选。

<div class="page-break"></div>

# 06 · 清扫手感与即时反馈

清洁本身必须好玩。即使玩家暂时不看金币数字，也应该愿意继续扫下一块地。

## 操作目标

- 移动端默认第三人称、略微俯视；左侧移动，右侧镜头，核心清扫尽量单手完成。
- 自动/移动清扫可以作为实验方向，但必须保留玩家对方向、路径和节奏的控制感。
- PC 保留键鼠/手柄操作，触屏 UI 不能只是 PC UI 的缩小版。
- 清扫有效范围要可读：扫痕、吸附路径、高亮边缘或工具范围指示。

## 反馈层级

| 层级 | 玩家看到/听到 | 工程注意事项 |
|---|---|---|
| 清扫前 | 深色/厚重尘覆盖，区域有“脏”的可读性 | 不要让整个地图只是一片灰色 |
| 清扫中 | 连续扫痕、尘被吸起/剥落、音效和轻微震动 | 客户端表现可用对象池；服务端决定真实扣除 |
| 清扫后 | 地块颜色/材质变化，tile 完成时给 bounty 与 Shard 反馈 | 完成反馈不能遮挡屏幕；奖励数字适度聚合 |
| 区域完成 | 区域进度、地图点亮、下一区域提示 | 区分共享临时地表与个人长期完成度 |

<div class="image-grid two">
  <figure><img src="assets/showcase-sweep-the-moon.jpg"><figcaption>当前游戏宣传图：手持工具、扫痕和“Sweep the Moon”核心承诺</figcaption></figure>
  <figure><img src="assets/original-dust-capsules.jpg"><figcaption>Steam 原版参考：月尘胶囊/颗粒堆积带来的物理感与收集欲</figcaption></figure>
</div>

## 当前实现要点

- tile 宽 8 studs；服务端清扫间隔 `SweepInterval = 0.3s`。
- tile 清到 95% 后会 snap 为完全清理，避免最后 1–2% 造成挫败。
- 完成 tile 有 `tileBonus = 4 CR`，并按 Lunar Archive 规则累计 Shards。
- 清扫权限、范围、容量、区域门槛和出售均由服务端校验；客户端只做输入与表现。

<div class="page-break"></div>

# 07 · 工具、背包与成长曲线

## 当前工具表

| Lv | 工具 | 价格 CR | tiles/sweep | reach | 玩法差异 |
|---:|---|---:|---:|---:|---|
| 1 | Toothbrush | 0 | 1 | 9 | 单点、小范围，建立反差 |
| 2 | Dust Broom | 40 | 3 | 13 | Fan 扇形清扫 |
| 3 | Lunar Vacuum | 180 | 7 | 19 | Pull 吸附/聚拢感 |
| 4 | Magnet Rake | 650 | 10 | 23 | 更大半径 |
| 5 | Plasma Broom | 1,250 | 13 | 27 | 高阶手持工具 |
| 6 | Sweeper Cart | 2,100 | 17 | 31 | Strip 宽条带 + 移动速度 +6 |
| 7 | Ion Sweeper | 3,200 | 22 | 36 | 当前最高档手持工具 |

## 当前背包表

| Lv | 容量 units | 折合 kg | 价格 CR |
|---:|---:|---:|---:|
| 1 | 22 | 2.2 | 0 |
| 2 | 40 | 4.0 | 60 |
| 3 | 90 | 9.0 | 180 |
| 4 | 145 | 14.5 | 520 |
| 5 | 220 | 22.0 | 980 |
| 6 | 310 | 31.0 | 1,650 |
| 7 | 420 | 42.0 | 2,650 |

## 设计规则：升级必须改变玩法

不要只做“每秒收益 10 → 20 → 40”。每次重要升级至少改变以下一项：

- 清扫形状：点、扇形、吸附、宽条带、直线、多线程；
- 移动方式：步行、加速、载具、自动驾驶；
- 玩家决策：手扫路线、机器摆放、车队协作、工厂物流；
- 可视规模：工具模型、扫痕宽度、粒子、声音和完成动画。

## 已识别的新手经济问题

经济提案指出：当前工具价格从 40 → 180 → 650 跳跃较大，而背包升级与工具升级竞争同一笔收入；Kestrel 36 CR 也会和首升抢钱。提案建议把工具与同档容量合并、扩到 10 档和 5 区，并用“本轮亲扫量”作为资格。这些是候选方向，**尚未获得最终数值批准**。

<div class="callout"><b>给工程师的落地要求：</b>新增升级时同步更新对比 UI（前后 reach/tiles/宽度/速度）、引导文案、存档兼容和经济测试；不要只改一个价格表。</div>

<div class="page-break"></div>

# 08 · 经济循环、奖励与 Rebirth

## 当前出售公式

玩家把尘带回 Depot 后按尘种分别计价。基础公式可概括为：

```text
base = floor(cargoValue × (1 + 0.5 × rebirths) × (1 + friendBonus))
payout = base + floor(base × dailyBonus%)；随后再应用 Archive 的 Shipment payout 加成
friendBonus = 同服 Roblox 好友数 × 10%，最多 30%
```

- Rebirth 倍率按加法，不是复利：1 次 1.5×、2 次 2.0×。
- 每日任务奖励会额外增加出售收益。
- 混装尘按来源区域各自价格结算，不能通过卸货地点套利。
- 未出售背包尘不保存；CR、装备、Rebirth、Archive 等长期进度保存。

## 奖励层次

| 奖励 | 当前实现 | 设计目的 |
|---|---|---|
| 尘出售 | 每次回 Depot 立即获得 CR | 核心短循环反馈 |
| Tile bounty | 完整 tile +4 CR | 鼓励“扫完这一块”的确定性目标 |
| Zone completion | `10 × zone.dustValue` CR | 区域阶段完成感 |
| Lunar Shards | 完成 tile 累计碎片 | 长期 meta 进度，不怕 Rebirth |
| 好友加成 | 每位同服好友 +10%，上限 +30% | 鼓励熟人同服，不是强制组队 |
| 每日奖励 | 10–25% 出售加成（由任务日历决定） | 自愿回访，不用惩罚性签到 |

## Rebirth 当前规则

满级工具（当前 Lv7）后，玩家可在 04 Rebirth 选择重置：

- 清空：CR、背包尘、货物价值、工具等级、背包等级；
- 增加：Rebirth 次数 +1，后续基础出售倍率 +50%；
- 保留：Archive 升级、职业、未花 Shards、外观与荣誉性进度。

UI 必须在确认前清楚说明“会失去什么、保留什么、得到什么”。Rebirth 是可选长期目标，不应通过突然弹窗诱导误点。

## 长期经济提案方向（未批准）

`docs/economy-design.md` 的目标是把首轮完整月面任务做成约 60 分钟、Rebirth 后约 48 分钟的模型，并引入 5 区、10 档工具、机队槽位、个人清洁配额和保底图鉴。它可以作为后续讨论基础，但任何数值落地前必须重新评审。

<div class="page-break"></div>

# 09 · 自动化阶梯：无人机、建造、车队、工厂

自动化是中长期差异化核心。设计目标是让玩家从“亲自扫”逐步过渡到“规划系统替自己扫”，但每一步都要可见、可理解、可回收。

## 当前自动化层级

| 层级 | 当前系统 | 关键数值/行为 | 设计价值 |
|---|---|---|---|
| 1 | Kestrel Mk I 跟随无人机 | 36 CR；1.4s sweep interval；只在工具已解锁区域工作 | 第一台自动化伙伴，教学成本低 |
| 2 | Auto-Sweeper | 24 CR；容量 8；reach 20；固定建造位 | 从跟随宠物转向空间规划 |
| 3 | Capsule Catcher | 14 CR；容量 32；接收 48 studs 内 Sweeper 胶囊 | 用可视化胶囊投射表达物流 |
| 4 | Fleet 车辆 | Pathfinder 400 CR / Mare 950 CR；多人共同出资 | 手动驾驶 + 大规模清扫 + 合作 |
| 5 | Lunar Factory | 9×7 网格；传送带、分流、合流、加工、太阳能；当前只接收 Outpost dust | 后期规划、优化和增值加工 |

## 自动化设计原则

1. **真实生产**：机器人不是只加收益的宠物，要有可见目标、动作、状态和产出。
2. **先模块化，后自由度**：移动端优先用预设 socket、网格吸附和一键旋转；自由传送带和复杂线路放到后期。
3. **可理解的状态**：CARGO FULL、NO POWER、BLOCKED、WAITING INPUT 等状态必须一眼可读。
4. **不替代玩家**：自动化应该让路线更顺、规模更大，而不是让主动操作完全无意义。
5. **性能预算**：机器人寻路、传送带 tick、粒子和实例数量都要有上限；不能每粒尘一个 RemoteEvent。

## Steam 原版可借鉴的自动化元素

- 胶囊收集器、机器人抛射胶囊、车库卸货罩、太阳能供电、传送带分流/合流。
- 拆除返还/材料保留能降低试错成本，鼓励玩家实验布局。
- 后期巨型机器人带来规模感，但必须先验证中端手机性能。

<div class="image-grid two">
  <figure><img src="assets/showcase-auto-sweep-drones.jpg"><figcaption>当前宣传图：Auto-Sweep Drones 是自动化承诺的核心视觉</figcaption></figure>
  <figure><img src="assets/original-conveyor-build.jpg"><figcaption>Steam 原版参考：传送带、建造预览与物流连接</figcaption></figure>
</div>

<div class="page-break"></div>

# 10 · Lunar Archive、职业与长期留存

## Lunar Archive 当前实现

玩家完成 tile 会累计 Lunar Shards。Archive 中的永久升级包括：

| 升级 | 每级效果 | 当前等级成本 |
|---|---|---|
| Shipment payout | 出售收入 +5% | 40 / 80 / 120 / 160 |
| Stride speed | 移速 +3% | 30 / 60 / 90 / 120 |
| Sweep reach | 清扫范围 +5% | 30 / 60 / 90 / 120 |
| Sweep power | 每次清扫 tile +1 | 50 / 100 / 150 / 200 |
| Backpack capacity | 背包容量 +10% | 30 / 60 / 90 / 120 |
| Tile bounty | tile 奖励 +1 CR | 60 / 120 / 180 / 240 |
| Drone reach | 无人机范围 +10% | 40 / 80 / 120 / 160 |
| Machine reach | Auto-Sweeper 范围 +10% | 40 / 80 / 120 / 160 |

职业按顺序解锁，装备一个被动加成；当前包括 Dust Cadet、Ridge Scout、Dune Cartographer、Cargo Pilot、Signal Wrangler、Habitat Engineer、Regolith Specialist、Crater Warden、Orbit Broker、Eclipse Commander。已有设计决策：**使用保证解锁路径，不做抽卡/gacha。**

## 长期留存设计

| 系统 | 目的 | 优先级 |
|---|---|---|
| 工具/背包升级 | 基础成长 | P0 |
| 机器人与自动化 | 中后期成就感 | P0 |
| 区域解锁 | 内容消耗与目标感 | P0 |
| Archive 永久升级 | 长线成长，跨 Rebirth 保留 | P0/已实现 |
| 图鉴/隐藏宝藏 | 探索与收藏 | P1 |
| 每日任务/有限离线收益 | 自愿回访 | P1 |
| 全服清洁事件 | 社交合作 | P1 |
| 新星球远征 | 替代简单重置的长期扩展 | P2 |

## 商业化边界

当前商业化是视觉-only：永久 Lunar Gold Trim 和 15 分钟 Stardust Wake。设计原则：

- 不卖基本操作便利（例如免费回基地）；
- 免费玩家能完整体验核心玩法与正常成长；
- 不在首轮新手体验频繁弹购买窗口；
- 不做付费随机抽奖；若未来出现随机付费物品，必须重新核查平台规则并明确概率；
- 所有交易服务端授予、幂等处理，不能信任客户端。

<div class="page-break"></div>

# 11 · UI/UX、移动端与本地化

## HUD 信息优先级

首屏只突出：金币、背包、当前区域/任务、主要操作。装备、商店、机器人、地图、设置进入二级界面。按钮不能遮挡清洁区域、系统安全区或 Roblox 默认移动/跳跃控件。

<div class="wireframe"><pre>┌─────────────────────────────────────────────────────┐
│ CR 1,250      Zone 65% [=======---]       PACK 65/100│
│ Objective: Clean a whole tile                        │
│                                                     │
│           dusty tiles / sweep trail / player / bots │
│                                                     │
│ (move stick)      EQUIP / SWEEP          [Depot]    │
└─────────────────────────────────────────────────────┘</pre></div>

## 当前 UI 方向

- 白 + 橙的太空站/工业风格，青色作为导航与可交互提示，深色背景提高对比。
- 站点编号 01–07 形成统一寻路语言；大字标题 + 色带 + 图标适合手机远距离识别。
- PR 46 引入 51 张原创 512×512 菜单美术，用于工具、背包、区域、职业、Archive、Rebirth、Fleet、Factory 等菜单。
- 引导线有 Auto / On / Off；默认在工具 Lv3 后自动隐藏，避免老玩家被过度教学。

<div class="image-grid two">
  <figure><img src="assets/showcase-lunar-stations.jpg"><figcaption>当前宣传图：七个站点的统一导航语言</figcaption></figure>
  <figure><img src="assets/competitor-hud.jpg"><figcaption>竞品 HUD 参考：左侧信息、底部操作和商店入口的布局研究；仅作内部分析</figcaption></figure>
</div>

## 本地化与可访问性

- 玩家面向文本必须 English + 中文；欧美玩家优先，英文是默认 UI/商店文案。
- 文案要短，按钮标签优先动词；中文不能溢出移动端按钮。
- 关键状态不能只靠颜色区分；同时用图标、文字或形状。
- 提供降低特效/震动的选项；避免密集闪烁和大面积遮挡。

<div class="page-break"></div>

# 12 · 多人、存档、安全与性能

## 多人规则

| 层次 | 当前/目标设计 |
|---|---|
| 共享地表 | 同服务器玩家看到同一批 tile 状态；整区清空后刷新，保证新人有资源 |
| 个人成长 | CR、装备、Archive、职业、Rebirth、外观和任务进度归个人保存 |
| 合作收益 | 好友同服出售加成；Fleet 可共同出资和使用 |
| 资源公平 | 同一 tile 不能重复结算；高等级玩家不能永久清光公共资源 |
| 沟通方式 | 不依赖聊天：地图标记、公共进度、光束、图标和快捷提示 |

## 服务端权威边界

```text
Client: input / camera / HUD / visuals / audio
  → sends constrained requests
Server: cleaning authority / economy / inventory / zone state
        robot & factory ticks / persistence / purchases / analytics
```

客户端不能决定金币、地块清除结果、机器产出或付费权益。多人同时清扫同一目标时必须由服务端原子化或等效防重复结算。

## 存档与迁移

- 当前保存：CR、工具/背包、Rebirth、建筑、Archive 等长期进度；未出售尘不保存。
- DataStore 写入要有版本、重试、退出/关服保存、会话冲突保护。
- 新字段必须考虑旧档迁移；不能用历史金币反推未记录的清洁量。
- Rebirth、免费机器人所有权、机队槽位、区域钥匙等未来字段要先定契约再实现。

## 性能验收建议

| 指标 | 初始目标 |
|---|---|
| 低端手机持续清扫 | 稳定 30 FPS 或以上 |
| 主流手机 | 接近 60 FPS（设备支持时） |
| 进入可玩状态 | 典型网络约 5 秒，记录真实分布 |
| 多人压力 | 6–8 人 + 机器人/工厂负载，无持续卡顿或重复收益 |
| 网络/实例 | 增量同步、批处理、对象池；不广播全地图、不为每粒尘发事件 |

埋点从第一版就要存在：`session_ready → first_clean → first_sell → first_upgrade → first_robot → zone_2_unlocked`。指标用于发现流失点，不应用来操纵玩家。

<div class="page-break"></div>

# 13 · 视觉方向与美术语言

## 总体方向

**卡通科幻 + 工业清洁设备 + 高对比月面。** 月球要保持辨识度，但不能是一片写实灰色。脏尘、干净地面、可交互物、危险区、机器状态必须有清晰色彩分工。

## 色彩语义

| 色彩 | 用法 |
|---|---|
| 白色 / 浅灰 | 基地、设备外壳、UI 卡片、干净材质 |
| 橙色 / 琥珀 | 工业警示、价格、工具、主要行动按钮 |
| 青色 / 冰蓝 | 导航线、可交互提示、Glacier、无人机/能量 |
| 深蓝 / 黑 | 太空背景、底盘、UI 深色对比层 |
| 绿色 / 黄绿 | 完成、正向奖励、Archive/Rebirth 长期成长 |
| 粉色 / 紫 | 外观、装饰、特殊活动，不承担核心状态 |

## 形状语言

- 工具：从生活化小物件到科幻设备，轮廓必须一眼区分。
- 机器人：可爱但功能明确，刷头、料仓、接收器、太阳能板等部件可读。
- 基地：白色模块化舱体 + 橙色工业边框 + 青色灯带。
- UI：大标题、大图标、大按钮，减少小字和密集面板；卡片边缘可用斜切/警示条纹。

<div class="image-grid three">
  <figure><img src="assets/showcase-upgrade-gear.jpg"><figcaption>升级装备</figcaption></figure>
  <figure><img src="assets/showcase-fill-sell.jpg"><figcaption>装满并出售</figcaption></figure>
  <figure><img src="assets/showcase-cargo-cash-in.jpg"><figcaption>满包提示</figcaption></figure>
</div>

<div class="callout"><b>授权边界：</b>正式资产必须原创或获得授权。可以研究 Steam 原版和竞品的构图、信息层级与反馈，但不能复制模型、截图、图标、商标或独有 UI 表达。</div>

<div class="page-break"></div>

# 14 · Steam 原版关键画面参考

这些关键帧来自原版实况对比报告。它们用于说明“为什么原版中后期好玩”，不是当前 Roblox 版本截图。

<div class="image-grid two tall">
  <figure><img src="assets/original-build-menu.jpg"><figcaption><b>建造菜单：</b>分类页签、价格、详情卡、占地/高度等工程信息清楚。</figcaption></figure>
  <figure><img src="assets/original-tool-shop.jpg"><figcaption><b>工具商店：</b>洞洞板挂工具、绿色价签、问号锁定下一档，强化收集欲。</figcaption></figure>
  <figure><img src="assets/original-conveyor-build.jpg"><figcaption><b>传送带建造：</b>网格吸附、蓝/红预览、路径反馈，让物流搭建可理解。</figcaption></figure>
  <figure><img src="assets/original-dust-capsules.jpg"><figcaption><b>月尘胶囊：</b>尘被打包成可见实体，收集和运输更有物理感。</figcaption></figure>
</div>

## 对 Roblox 版本的启示

1. 中后期不能只靠手扫；自动化工厂是原版深度来源。
2. 手机版不必复制自由拖拽，可用网格、预设节点和一键旋转降低操作成本。
3. 商店和建造菜单要把价格、占地、产能、电力、输入/输出写清楚。
4. 月尘/胶囊的实体化能显著提高收集欲，但要控制实例数量与网络同步成本。

<div class="page-break"></div>

# 15 · 当前菜单美术与宣传图参考

PR 46 引入了 51 张原创 512×512 菜单图标，当前通过 `src/shared/MenuArtIds.luau` 以 Roblox asset id 接入。下面展示已经成功取回的代表图；完整 ID 表以代码文件为准。

<div class="image-grid four icons">
  <figure><img src="assets/menu-tool-toothbrush.png"><figcaption>Toothbrush<br>119131851655752</figcaption></figure>
  <figure><img src="assets/menu-zone-outpost.png"><figcaption>Outpost zone<br>133665450767833</figcaption></figure>
  <figure><img src="assets/menu-archive-intro.png"><figcaption>Archive intro<br>127693918289492</figcaption></figure>
  <figure><img src="assets/menu-factory-belt.png"><figcaption>Conveyor Belt<br>98678767492752</figcaption></figure>
</div>

## 菜单美术使用规则

- 菜单图标应该表达“功能”而不是只画漂亮物体：工具看刷头，背包看容量，工厂看输入/输出，Archive 看长期知识/荣誉。
- 图标在深色和浅色背景上都要可读；保持外轮廓清晰，避免细节过小。
- 新增同类资产时沿用 PR 46 的白橙设备 + 青色能量 + 月面岩石语言。
- 商店宣传图强调一个动词：Sweep、Upgrade、Fill Up & Sell、Drones、Stations，不要一张图塞满所有系统。

<div class="image-grid two">
  <figure><img src="assets/showcase-sweep-the-moon.jpg"><figcaption>宣传图：核心动词 + 角色 + 环境</figcaption></figure>
  <figure><img src="assets/showcase-lunar-stations.jpg"><figcaption>宣传图：基地站点与导航规模</figcaption></figure>
</div>

<div class="page-break"></div>

# 16 · 菜单美术图集（1/2）

Tools、Storage、Zones、Classes 四组完整图标。图标下方数字为 Roblox asset id；代码中的权威分类表是 `src/shared/MenuArtIds.luau`。

<img class="atlas" src="assets/menu-art-atlas-1.jpg" alt="Moon Sweepers menu art atlas: tools, storage, zones and classes">

<div class="page-break"></div>

# 17 · 菜单美术图集（2/2）

Upgrades、Intros、Shop、Fleet、Factory 五组完整图标。工厂组同时是传送带、加工、电力和早期自动化的视觉语言参考。

<img class="atlas" src="assets/menu-art-atlas-2.jpg" alt="Moon Sweepers menu art atlas: upgrades, intros, shop, fleet and factory">

<div class="page-break"></div>

# 18 · 工程实现地图

## 关键代码入口

| 文件 | 责任 |
|---|---|
| `src/shared/Rules.luau` | 工具、背包、区域、出售、Rebirth、传统建造位和核心经济规则 |
| `src/shared/LunarMeta.luau` | Shards、Archive 永久升级、职业顺序解锁与效果计算 |
| `src/shared/Factory.luau` | 工厂网格、建筑、配方、电力、传送带步进逻辑 |
| `src/shared/Fleet.luau` | 车辆价格、Hopper、驾驶输入和贡献规则 |
| `src/shared/MenuArtIds.luau` | 51 张菜单美术 asset id 分类表 |
| `src/server/Game.server.luau` | 主服务端编排：清扫、出售、升级、引导、存档、系统接线 |
| `src/server/World.luau` | 三区、基地大厅、站点、气闸、视觉场景生成 |
| `src/server/BuildService.luau` | Build Hammer、Auto-Sweeper、Capsule Catcher、机器存取 |
| `src/server/FactoryService.luau` | 工厂网格交互、物料装载、tick、拆除/恢复 |
| `src/server/FleetService.luau` | 车辆出资、驾驶、清扫、卸货 |
| `src/server/ProgressStore.luau` / `SaveData.luau` | DataStore、版本、重试、退出保存 |
| `src/client/HUD.client.luau` | 主 HUD、目标、背包、移动/桌面状态 |
| `src/client/UpgradeShop.client.luau` | 工具/背包升级树与前后对比 |
| `src/client/MoonMap.luau` | 区域地图、清扫格、出入口和玩家位置 |
| `src/shared/MoonTranslations.csv` | 英文/中文文案表；新增玩家文本必须进表 |

## 构建与测试

```bash
rojo build --output moon-sweepers.rbxl
luau tests/Rules.test.luau
```

多人冒烟测试：Roblox Studio 的 Server & Clients 启动两个玩家，验证 tile/进度共享、背包和升级独立、同格不重复结算、重连后存档恢复。

## 常见工程陷阱

- 不要把设计提案当成已实现；先查 `Rules.luau` 和服务端接线。
- 不要绕过服务端经济校验；客户端 UI 只能发起请求和显示结果。
- 新增玩家文本必须中英文同时进翻译表，不能只改硬编码英文。
- 新增机器/机器人要算实例、tick、寻路和 RemoteEvent 预算。
- 新增存档字段要设计旧档默认值、版本迁移、失败重试和退出保存。
- 不要把竞品截图或未授权素材放进正式游戏。

<div class="page-break"></div>

# 19 · 路线图与未决问题

## 优先级框架

### P0 · 必须先验证的体验

- 移动端清洁手感、首 60 秒成长、清洁反馈和性能。
- 清扫 → 背包 → 出售 → 升级闭环。
- 早期自动化教学：第一台无人机/固定机器真实产出。
- 多人共享资源公平、个人存档、中英文 UI、核心漏斗埋点。

### P1 · 验证后重点迭代

- 个人基地、机器人编队、隐藏宝藏与图鉴。
- 全服陨石清洁事件、每日任务、有限离线收益。
- 车队和工厂的易用性、状态显示、收益平衡。
- 更明确的个人月面进度和区域目标。

### P2 · 数据支持后扩展

- 更自由的传送带/物流网络、大型工业基地。
- 新星球远征、赛季系统、长期科技树。
- 高级机器人编队、探索无人机、大型合作事件。

## 当前未决问题（不要擅自当已批准）

1. 经济提案中的 10 档工具、5 区、合并工具/背包、区域钥匙和机队槽位数值是否批准？
2. Kestrel 免费所有权契约、提前购买与 Rebirth 后部署规则如何最终定义？
3. 工厂加工收益与主动清扫收益如何平衡，是否作为独立实验？
4. 个人长期清洁度和公共刷新地表在 UI 上如何并排展示而不混淆？
5. 新区域/新工具的动线是否能做到 5–8 秒回站或卸货？
6. 低端 Android 的真实帧率、内存和网络预算是否满足？

## 工程验收清单

| 场景 | 必须验证 |
|---|---|
| 全新手机玩家 | 10 秒内开始清扫，60 秒内理解升级价值 |
| 背包/出售 | 满包提示清楚；出售无丢失、无重复结算 |
| 首次升级 | 前后范围/形状变化一眼可见 |
| 第一台自动化 | 产出可见，状态可读，不破坏新手经济 |
| 多人同扫 | 同格不重复收益，新人仍有资源 |
| 存档/断线 | CR、装备、Archive、建筑等恢复正确 |
| 移动端 UI | 不遮挡摇杆、跳跃、安全区和核心视野 |
| 本地化 | 英文/中文无缺失、无明显溢出 |
| 性能 | 多玩家 + 机器人 + 工厂负载下帧率稳定 |

<div class="callout final"><b>最终判断标准：</b>清洁本身必须好玩；机器人必须创造真正的成长体验；优先打磨 Roblox 的前 15 分钟，而不是追求 Steam 原版的完整度。</div>

<div class="page-break"></div>

# 20 · 参考资料索引

## 内部资料

- [GitHub Issue #19](https://github.com/jslebron336-ai/moon-sweepers-roblox/issues/19)：`Roblox 改造方案（Rocs）`，含 Roblox 产品改造方案、审计/计划、原版视频对比。
- [PR #46](https://github.com/jslebron336-ai/moon-sweepers-roblox/pull/46)：`进度引导 + 51 张菜单美术 + 一体化月球基地布局`。
- [PR #33](https://github.com/jslebron336-ai/moon-sweepers-roblox/pull/33) / `docs/economy-design.md`：经济与进度候选模型（未合入主线，数值未批准）。
- `issue-assets/handoff/docs/moon_sweepers_roblox_redesign.md`：完整改造方案。
- `issue-assets/handoff/docs/moon_sweepers_roblox_research.md`：Steam 原版与竞品调研。
- `issue-assets/handoff/docs/competitor-report-zh.md`：竞品观察摘要。

## 外部资料

- Steam 原版：[Moon Sweepers](https://store.steampowered.com/app/5335510/Moon_Sweepers/)
- Roblox 竞品参考：[Sweep The Moon](https://www.roblox.com/games/109576450376407/Sweep-The-Moon)、[Clean the Moon!](https://www.roblox.com/games/78086118798161/Clean-the-Moon)、[Moon Cleaners](https://www.roblox.com/games/96702555636724/Moon-Cleaners)
- Roblox 官方：[Creator Hub](https://create.roblox.com/docs)、[Creator Dashboard](https://create.roblox.com/dashboard/creations)、[Roblox 帮助中心](https://en.help.roblox.com/)

## 版本说明

本文档由 2026-12-07 的仓库、历史设计文档与 PR 46 美术整理而成。后续若经济数值、区域数量、机器人/车队/工厂规则发生变化，应同步更新本文件和 PDF。
