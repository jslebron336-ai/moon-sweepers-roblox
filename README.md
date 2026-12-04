# Moon Sweepers · 月面清扫队

A Roblox MVP inspired by the [Steam game Moon Sweepers](https://store.steampowered.com/app/5335510/Moon_Sweepers/), built with original, script-generated geometry. Field progress is shared within a live server. Credits, equipment upgrades, and rebirths persist between sessions when Roblox DataStores are available; unsold dust does not.

这是受 Steam《Moon Sweepers》启发的 Roblox 首个可玩版本，场景与道具均由脚本生成。同一服务器的玩家共享清扫进度；Roblox DataStore 可用时，金币、装备升级和重生次数会跨会话保存，未出售的月尘不会保存。

## Play · 开始玩

1. Open `moon-sweepers.rbxl` in Roblox Studio and press **Play** (F5), not **Run**. Studio may ask you to sign in to Roblox.<br>
   在 Roblox Studio 打开 `moon-sweepers.rbxl` 并按 **Play（F5）**，不要选 Run。Studio 可能会要求登录 Roblox。
2. Walk past the teal line onto the dusty field. Touch players equip the sweeper on their first move and sweep as they walk. Tap **AUTO SWEEP** to switch to **HOLD TO SWEEP**. On desktop, select the **Toothbrush** and hold the tool action (left mouse on desktop). Clean tiles turn blue-gray.<br>
   穿过青色跑道线进入积尘区。触屏玩家首次移动时自动装备清扫工具，边走边扫；点击 **AUTO SWEEP** 可以切换为长按清扫。电脑玩家可在快捷栏装备牙刷，长按鼠标左键清扫。清扫后的地块变成蓝灰色。
3. Return to the teal **01 DEPOT** and hold the interaction prompt to sell dust. One full starter backpack pays for your first upgrade at **02 TOOLS**. Visit **03 STORAGE** for more cargo capacity. Every Roblox friend in the same server adds 10% to your sale payout, up to 30%. After a full clear, that field gets dusty again in 12 seconds.<br>
   回到青色 **01 DEPOT** 长按互动键出售月尘。第一趟装满初始背包后，即可在 **02 TOOLS** 升级清扫工具；到 **03 STORAGE** 可以扩容。同一服务器中每有一位 Roblox 好友，出售收益增加 10%，最高增加 30%。清空一个区域后，月尘会在 12 秒后重新出现。
4. Use the airlocks at either end of the outpost runway to reach **Glacier Rift** (tool level 3, 3 CR per unit) or **Ember Basin** (tool level 5, 5 CR per unit). Bring cargo back through the return airlock to sell it; each dust type pays its own rate, even in a mixed load.<br>
   使用基地跑道两端的气闸进入**冰川裂谷**（工具 3 级，每单位 3 金币）或**余烬盆地**（工具 5 级，每单位 5 金币）。通过返程气闸回到基地出售，混装月尘也会按各自的价格结算。
5. With the highest-tier tool, hold the prompt at **04 REBIRTH** to return to starter gear and clear credits and cargo. Each rebirth adds 50% of the base payout to future sales. Your rebirth count appears on the leaderboard.<br>
   清扫工具升到满级后，在 **04 REBIRTH** 长按互动键即可重生：装备回到初始等级，金币和背包中的月尘清零。每次重生都会让后续出售收入增加基础售价的 50%；排行榜会显示重生次数。
6. Get your first **Kestrel Mk I** free once you have played for 3 minutes in the current server and upgraded the sweeper to level 2, or deploy early for **36 CR** at **05 DRONES** (hold **R**, **LB**, or the touch prompt). It sweeps only in unlocked zones and stops when cargo is full. The drone survives ordinary respawns but is recalled on Rebirth or when you leave the server.<br>
   在当前服务器游玩 3 分钟并将清扫工具升到 2 级，即可免费部署首台 **Kestrel Mk I**；也可在 **05 DRONES** 花费 **36 金币**提前部署（长按 **R**、手柄 **LB** 或触屏提示）。无人机只在已解锁区域清扫，背包满后暂停。普通复活不影响部署，但主动重生或退出服务器时会收回无人机。

## Build · 构建

### Languages · 多语言

The client follows the Roblox app language (`LocalizationService.RobloxLocaleId`):
English, Simplified Chinese (`zh-cn`, `zh-hans`, `zh-sg`) and Traditional Chinese
(`zh-tw`, `zh-hant`, `zh-hk`, `zh-mo`). Other languages fall back to English.
HUD, shops, daily rewards, world signs, tool names and interaction/transaction
messages are translated locally; server state, prices and saved data are unchanged.
Player names and Roblox's built-in UI are not translated by this code.

客户端自动跟随 Roblox 应用语言显示英文、简体中文或繁体中文，其他语言回退到英文。
覆盖 HUD、商店、每日奖励、场景路牌、工具名与互动/交易提示；不改变经济、存档或用户名。

New UI should call `Localization.t("onboarding.upgrade.hint", { amount = 40 })`
from `ReplicatedStorage.MoonSweepers.Localization`. Add translations to
`src/shared/LocalizationCatalog.luau`; keep named/printf placeholders identical.
The existing HUD and server-authored text use a scoped local adapter so they do
not need structural edits. Mark already-translated GUI objects `Localized=true`
and user-authored content `LocalizationSkip=true`; register new ScreenGui names
in `src/client/Localize.client.luau`. Do not translate internal instance identifiers.

Main's `Strings.forLocale(locale)` / `PlayerLocale(player)` API still returns a
`T(source, ...)` formatter, now backed by the same three-language catalog rather
than a second Simplified-Chinese-only dictionary. The client uses the Roblox app
locale, the server retains each player's locale, and Studio's `MoonStudioLocale`
override is preserved. Printf arguments (including player names and party codes)
are never translated by this formatter; translate controlled tool names explicitly
before inserting them. Catalog templates with literal names/codes use
`literalArguments=true` so the source adapter also leaves them untouched.
`WorldLocale.client.luau` is a compatibility entry point only: the scoped adapter
owns `MoonLocalized` world labels/prompts, avoiding competing native or
Simplified-Chinese writers. New main UI includes the action dock, upgrade picker,
mobile hammer hotbar, moon parties, decimal cargo weight and metre distances.

Run `luau tests/Localization.test.luau` for language aliases, fallback, interpolation,
and dynamic notification coverage. Run `python3 tests/Localize.test.py` for the
runtime adapter's late locale initialization, language switching, and UI lifecycle
regressions (requires the Luau CLI).
Run `python3 tests/PlayerLocale.test.py` for the legacy formatter API, app/player
locale precedence, Studio override, Traditional Chinese and literal arguments.
In Studio, select Chinese in the localization
emulator, restart Play, and confirm the client's `RobloxLocaleId` is `zh-cn`;
check labels, sales/upgrades, both shops, daily rewards,
respawned tools and world signs on desktop and phone viewports. Switch to English
and an unsupported language to confirm fallback. Test onboarding with its feature
branch too; the catalog includes the shared `onboarding.*` keys.

With [Rojo](https://rojo.space/) 7 installed, run:

```sh
rojo build --output moon-sweepers.rbxl
```

有 Rojo 7 时可用上述命令重新生成 Roblox Studio 文件。打开成品无需安装 Rojo 或加载外部素材。

Run the economy and save-format tests with the [Luau CLI](https://luau.org/): `luau tests/Rules.test.luau`. For a co-op smoke test, launch two players through Studio's **Server & Clients** test mode and check that field tiles and progress are shared while cargo and upgrades stay individual.

经济与存档格式测试：`luau tests/Rules.test.luau`。多人冒烟测试：在 Studio 用 **Server & Clients** 启动两个玩家，确认清扫进度共享，背包和升级各自独立。

### Cosmetics shop · 外观商店

**Outfits** offers a permanent Lunar Gold Trim game pass and a repeatable Stardust Wake developer product. Both are visual-only; Stardust runs for 15 real-time minutes per purchase, including time offline, and stacks with remaining time.

The IDs in `src/shared/CosmeticsConfig.luau` are disabled placeholders. For a separate published test experience, create the pass and product there, set their IDs, and rebuild before testing Roblox purchase prompts, ownership after rejoining, and receipt persistence. In an unpublished Studio place, **Preview** applies the cosmetics only for that play session and never spends Robux.

**Outfits** 提供永久金色装饰通行证和可重复购买的星尘特效，不影响清扫、载货或金币。每次购买星尘增加 15 分钟（离线也计时）。未发布的 Studio 场景只提供本局预览，不扣 Robux。请在独立发布的测试体验中创建商品并配置 ID，再验证 Roblox 购买弹窗和重进后的权益。

### Persistence smoke test · 存档验证

Publish a separate test experience, then enable **Game Settings → Security → Enable Studio Access to API Services** there. Earn credits and buy a sweeper and a backpack upgrade, stop the playtest, then rejoin as the same player. Confirm that the credit balance and both upgrades are restored and dust starts at zero. With API access disabled, the game remains playable but progress lasts only for that session. Avoid enabling Studio API access on the live experience: Studio can write to the same DataStores as live players.

请发布一个独立的测试体验，在 **Game Settings → Security** 中开启 **Enable Studio Access to API Services**。出售月尘赚取金币并升级清扫工具和背包，然后结束试玩，用同一玩家重新加入。确认金币和两项升级已恢复、月尘归零。关闭 API 访问后仍可试玩，但不会保存进度。不要在正式体验中开启该设置，否则 Studio 可能会写入正式玩家的存档。
