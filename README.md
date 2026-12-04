# Moon Sweepers · 月面清扫队

A Roblox MVP inspired by the [Steam game Moon Sweepers](https://store.steampowered.com/app/5335510/Moon_Sweepers/), built with original, script-generated geometry. Progress is shared within a live server; credits and equipment are kept for that session only.

这是受 Steam《Moon Sweepers》启发的 Roblox 首个可玩版本，场景与道具均由脚本生成。同一服务器的玩家共享清扫进度；金币与装备只保留到本次会话结束。

## Play · 开始玩

1. Open `moon-sweepers.rbxl` in Roblox Studio and press **Play** (F5), not **Run**. Studio may ask you to sign in to Roblox.<br>
   在 Roblox Studio 打开 `moon-sweepers.rbxl` 并按 **Play（F5）**，不要选 Run。Studio 可能会要求登录 Roblox。
2. Walk past the teal line onto the dusty field. Select the **Toothbrush** in the hotbar and hold the tool action (left mouse on desktop); on touch, use **EQUIP SWEEPER**, then hold **SWEEP**. Clean tiles turn blue-gray.<br>
   穿过青色跑道线进入积尘区。在快捷栏装备牙刷，长按鼠标左键清扫；触屏可先点 **EQUIP SWEEPER**，再长按 **SWEEP**。清扫后的地块变成蓝灰色。
3. Return to the teal **01 DEPOT** and hold the interaction prompt to sell dust. Spend credits at **02 TOOLS** for a wider sweeper or **03 STORAGE** for more cargo. Costs and progress appear in the HUD. After a full clear, the field gets dusty again in 12 seconds.<br>
   回到青色 **01 DEPOT** 长按互动键出售月尘；到 **02 TOOLS** 升级清扫范围，或到 **03 STORAGE** 扩容。界面会显示下一档价格与全场清扫进度。清空场地后，月尘会在 12 秒后重新出现。

## Build · 构建

With [Rojo](https://rojo.space/) 7 installed, run:

```sh
rojo build --output moon-sweepers.rbxl
```

有 Rojo 7 时可用上述命令重新生成 Roblox Studio 文件。打开成品无需安装 Rojo 或加载外部素材。

Run the economy tests with the [Luau CLI](https://luau.org/): `luau tests/Rules.test.luau`. For a co-op smoke test, launch two players through Studio's **Server & Clients** test mode and check that field tiles and progress are shared while cargo and upgrades stay individual.

经济规则测试：`luau tests/Rules.test.luau`。多人冒烟测试：在 Studio 用 **Server & Clients** 启动两个玩家，确认清扫进度共享，背包和升级各自独立。
