# Moon Sweepers · 月面清扫队

A Roblox MVP inspired by the [Steam game Moon Sweepers](https://store.steampowered.com/app/5335510/Moon_Sweepers/), built with original, script-generated geometry. Field progress is shared within a live server. Credits, sweeper upgrades, and backpack upgrades persist between sessions when Roblox DataStores are available; unsold dust does not.

这是受 Steam《Moon Sweepers》启发的 Roblox 首个可玩版本，场景与道具均由脚本生成。同一服务器的玩家共享清扫进度；Roblox DataStore 可用时，金币、清扫工具和背包升级会跨会话保存，未出售的月尘不会保存。

## Play · 开始玩

1. Open `moon-sweepers.rbxl` in Roblox Studio and press **Play** (F5), not **Run**. Studio may ask you to sign in to Roblox.<br>
   在 Roblox Studio 打开 `moon-sweepers.rbxl` 并按 **Play（F5）**，不要选 Run。Studio 可能会要求登录 Roblox。
2. Walk past the teal line onto the dusty field. Select the **Toothbrush** in the hotbar and hold the tool action (left mouse on desktop); on touch, use **EQUIP SWEEPER**, then hold **SWEEP**. Clean tiles turn blue-gray.<br>
   穿过青色跑道线进入积尘区。在快捷栏装备牙刷，长按鼠标左键清扫；触屏可先点 **EQUIP SWEEPER**，再长按 **SWEEP**。清扫后的地块变成蓝灰色。
3. Return to the teal **01 DEPOT** and hold the interaction prompt to sell dust. Spend credits at **02 TOOLS** for a wider sweeper or **03 STORAGE** for more cargo. Costs and progress appear in the HUD. After a full clear, the field gets dusty again in 12 seconds.<br>
   回到青色 **01 DEPOT** 长按互动键出售月尘；到 **02 TOOLS** 升级清扫范围，或到 **03 STORAGE** 扩容。界面会显示下一档价格与全场清扫进度。清空场地后，月尘会在 12 秒后重新出现。
4. One full starter cargo earns **36 CR**, enough to deploy a **Kestrel Mk I** at **04 DRONES** (hold **R**, **LB**, or the touch prompt). It follows you and automatically sweeps into your normal cargo. When the drone status reads **CARGO FULL**, sell at the depot to resume. Your drone stays with you through respawns until you leave the server; it is not a permanent upgrade.<br>
   出售一整包初始月尘可获得 **36 CR**，到 **04 DRONES** 即可部署 **Kestrel Mk I**（长按 **R**、手柄 **LB** 或触屏提示）。无人机会跟随你并自动把月尘装入现有背包；装满后去仓库出售即可继续。本次部署在同一服务器内重生后仍有效，离开服务器后结束。

## Build · 构建

With [Rojo](https://rojo.space/) 7 installed, run:

```sh
rojo build --output moon-sweepers.rbxl
```

有 Rojo 7 时可用上述命令重新生成 Roblox Studio 文件。打开成品无需安装 Rojo 或加载外部素材。

Run the economy and save-format tests with the [Luau CLI](https://luau.org/): `luau tests/Rules.test.luau`. For a co-op smoke test, launch two players through Studio's **Server & Clients** test mode and check that field tiles and progress are shared while cargo and upgrades stay individual.

经济与存档格式测试：`luau tests/Rules.test.luau`。多人冒烟测试：在 Studio 用 **Server & Clients** 启动两个玩家，确认清扫进度共享，背包和升级各自独立。

### Persistence smoke test · 存档验证

Publish a separate test experience, then enable **Game Settings → Security → Enable Studio Access to API Services** there. Earn credits and buy a sweeper and a backpack upgrade, stop the playtest, then rejoin as the same player. Confirm that the credit balance and both upgrades are restored and dust starts at zero. With API access disabled, the game remains playable but progress lasts only for that session. Avoid enabling Studio API access on the live experience: Studio can write to the same DataStores as live players.

请发布一个独立的测试体验，在 **Game Settings → Security** 中开启 **Enable Studio Access to API Services**。出售月尘赚取金币并升级清扫工具和背包，然后结束试玩，用同一玩家重新加入。确认金币和两项升级已恢复、月尘归零。关闭 API 访问后仍可试玩，但不会保存进度。不要在正式体验中开启该设置，否则 Studio 可能会写入正式玩家的存档。
