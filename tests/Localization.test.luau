local L = require("../src/shared/Localization")
local Catalog = require("../src/shared/LocalizationCatalog")
local checks = 0
local function equal(actual, expected)
	checks += 1
	assert(actual == expected, ("Expected %q, got %q"):format(tostring(expected), tostring(actual)))
end

for _, locale in { "zh", "zh-cn", "zh_CN", "zh-sg", "zh-hans", "zh-Hans-CN", "zh-cn\t\t\t", " \nZH_CN\t " } do
	equal(L.locale(locale), "zh-cn")
end
for _, locale in { "zh-tw", "zh_TW", "zh-hk", "zh-mo", "zh-Hant", "zh-Hant-TW", " \tzh-TW\r\n" } do
	equal(L.locale(locale), "zh-tw")
end
for _, locale in { "en-us", "es-es", "fr-fr", "ja-jp", "", "zh-invalid", " \t\n", " \tzh-invalid " } do
	equal(L.locale(locale), "en")
end
equal(L.locale(nil), "en")
equal(L.t("onboarding.title"), "FIRST MISSION") -- CLI fallback without Roblox services.
equal(L.t("onboarding.title", nil, "zh-cn"), "首次任务")
equal(L.t("onboarding.title", nil, "zh-tw"), "首次任務")
equal(L.t("onboarding.upgrade.hint", { amount = 40 }, "zh-cn"), "赚取 40 金币后，前往 02 工具站。")
equal(L.t("onboarding.robot.free", { level = 2, minutes = 5 }, "en"),
	"Keep sweeping. Free at tool Lv 2 after 5 min here.")
equal(L.t("onboarding.upgrade.hint", { amount = "100%" }, "en"), "Earn 100% CR, then visit 02 Tools.")
equal(L.t("onboarding.zone.hint", nil, "en"), "Upgrade to tool Lv {level} to open the next airlock.")
equal(L.t("hud.cargo.distance", { distance = 42 }, "en"), "CARGO FULL · 42 studs")
equal(L.t("hud.cargo.distance", { distance = 42 }, "zh-cn"), "背包已满 · 42 格")
equal(L.t("hud.cargo.distance", { distance = 42 }, "zh-tw"), "背包已滿 · 42 格")
equal(L.t("hud.station.tool_details", { name = L.t("Toothbrush", nil, "zh-cn"), tiles = 3 }, "zh-cn"), "牙刷 · 每次清扫 3 格")
equal(L.t("hud.station.tool_details", { name = L.t("Toothbrush", nil, "zh-tw"), tiles = 3 }, "zh-tw"), "牙刷 · 每次清掃 3 格")
equal(L.t("hud.station.capacity_details", { current = 22, next = 32 }, "en"), "Capacity: 22 → 32")
equal(L.t("hud.station.capacity_details", { current = 22, next = 32 }, "zh-cn"), "容量：22 → 32")
equal(L.t("hud.station.capacity_details", { current = 22, next = 32 }, "zh-tw"), "容量：22 → 32")
equal(L.t("onboarding.title", nil, "es"), "FIRST MISSION")
equal(L.t("not.a.key", nil, "zh-cn"), "not.a.key")
equal(L.source("Unknown server message", "zh-cn"), "Unknown server message")
equal(L.source("", "zh-tw"), "")
equal(L.source("HOLD TO SWEEP", "zh-cn"), "长按清扫")
equal(L.source("CREDITS", "zh-cn\t\t\t"), "金币")
equal(L.source("HOLD TO SWEEP", "zh-tw"), "長按清掃")
equal(L.source("AUTO SWEEP: ON", "zh-cn"), "移动清扫：开")
equal(L.source("AUTO SWEEP: OFF", "zh-tw"), "移動清掃：關")
equal(L.source("First drone free at tool Lv 2 after 3 min.", "zh-cn"), "工具 2 级且在本服满 3 分钟，首架免费。")
equal(L.source("BALANCE   123456 CR", "zh-cn"), "余额 123456 金币")
equal(L.source("0 CR MORE NEEDED", "zh-cn"), "还需 0 金币")
equal(L.source("0.8 s / SWEEP", "zh-tw"), "每 0.8 秒清掃一次")
equal(L.source("Toothbrush  ·  PACK 02", "zh-cn"), "牙刷  ·  背包 02 级")
equal(L.source("Hold E  ·  40 CR", "zh-cn"), "长按 E  ·  40 金币")
equal(L.source("Hold L1  ·  MAX LEVEL", "zh-tw"), "長按 L1  ·  已達滿級")
equal(L.source("Friend bonus   +20%  /  Daily bonus   +10%", "zh-cn"), "好友加成 +20%  /  每日加成 +10%")
equal(L.source("SWEEPER  /  NEED 40 MORE CR", "zh-cn"), "清扫工具  /  还需 40 金币")
equal(L.source("BACKPACK  /  LEVEL 2 INSTALLED", "zh-cn"), "背包 / 已升至 2 级")
equal(L.source("GLACIER RIFT LOCKED  /  TOOL LEVEL 3 REQUIRED", "zh-cn"), "冰川裂谷 未解锁 / 需要 3 级工具")
equal(L.source("EMBER BASIN CLEAN  /  NEW DUST IN 12 SECONDS", "zh-tw"), "餘燼盆地 已清空 / 12 秒後出現新月塵")
equal(L.source("REBIRTH 2 COMPLETE  /  +100% BASE SALES", "zh-cn"), "第 2 次重生完成 / 基础出售收益 +100%")
equal(L.source("Stardust active • 12:03 remaining", "zh-cn"), "星尘生效中 · 剩余 12:03")
equal(L.source("Permanent • R$ 99", "zh-tw"), "永久 • R$ 99")
equal(L.source("15 min • R$ 99", "zh-cn"), "15 分钟 • R$ 99")
equal(L.source("FROST DUST  /  3 CR PER UNIT", "zh-cn"), "冰霜月尘 / 每单位 3 金币")
equal(L.source("长按清扫", "zh-cn"), "长按清扫") -- Property-change callbacks are idempotent.
equal(L.source("Cargo full · 22 m", "zh-cn"), "背包已满 · 22 米")
equal(L.source("Cargo full · 22 m", "zh-tw"), "背包已滿 · 22 公尺")
equal(L.source("Cargo full · 22 m", "en-us"), "Cargo full · 22 m")
equal(L.source("2.2 / 4.0 KG", "zh-cn"), "2.2 / 4.0 千克")
equal(L.source("0.0 / 2.2 KG", "zh-tw"), "0.0 / 2.2 公斤")
equal(L.source("Third person [V]", "zh-tw"), "第三人稱 [V]")
equal(L.source("Party code: DISPATCH · Share it with friends", "zh-cn"), "组队码：DISPATCH · 分享给好友")
equal(L.source("Pilot Toothbrush", "zh-cn"), "玩家 Toothbrush")
equal(L.original("背包已滿 · 22 公尺"), "Cargo full · 22 m")
equal(L.original("2.2 / 4.0 千克"), "2.2 / 4.0 KG")
equal(L.original("第三人稱 [V]"), "Third person [V]")
equal(L.original("组队码：DISPATCH · 分享给好友"), "Party code: DISPATCH · Share it with friends")

-- HUD/server callers join separately translated fragments before the adapter
-- sees them. Recover the whole English source before another locale is selected.
for _, case in {
	{ "Hold T  ·  40 CR", "长按 T  ·  40 金币", "長按 T  ·  40 金幣" },
	{ "Hold E  ·  MAX LEVEL", "长按 E  ·  已达满级", "長按 E  ·  已達滿級" },
	{ "SWEEPER  /  40 CR MORE NEEDED", "清扫工具  /  还需 40 金币", "清掃工具  /  還需 40 金幣" },
	{ "Friend bonus   +20%  /  Daily bonus   +10%", "好友加成 +20%  /  每日加成 +10%", "好友加成 +20%  /  每日加成 +10%" },
} do
	equal(L.original(case[2]), case[1])
	equal(L.original(case[3]), case[1])
	equal(L.source(L.original(case[2]), "zh-tw"), case[3])
	equal(L.source(L.original(case[3]), "en-us"), case[1])
end
-- Whole templates take priority: literal names/codes may contain delimiters.
equal(L.original("玩家 金币  /  背包"), "Pilot 金币  /  背包")
equal(L.original("组队码：金币  ·  背包 · 分享给好友"), "Party code: 金币  ·  背包 · Share it with friends")

local function printfKinds(value)
	return value:gsub("%%%%", ""):gsub("[^%%]", "") -- Count unescaped format specifiers.
end
for _, row in Catalog do
	assert(type(row[2]) == "string" and row[2] ~= "", "Missing simplified Chinese: " .. row[1])
	assert(type(row[3]) == "string" and row[3] ~= "", "Missing traditional Chinese: " .. row[1])
	equal(printfKinds(row[2]), printfKinds(row[1]))
	equal(printfKinds(row[3]), printfKinds(row[1]))
	for placeholder in row[1]:gmatch("{[%w_]+}") do
		assert(row[2]:find(placeholder, 1, true) and row[3]:find(placeholder, 1, true), row[1])
	end
	equal(L.t(row.key or row[1], nil, "en"), row[1])
	equal(L.t(row.key or row[1], nil, "zh-cn"), row[2])
	equal(L.t(row.key or row[1], nil, "zh-tw"), row[3])
	if row[1]:find("%%") then
		local args = {}
		for kind in row[1]:gsub("%%%%", ""):gmatch("%%[0-9]*%.?[0-9]*([dsfg])") do
			table.insert(args, if kind == "s" then "Toothbrush" elseif kind == "g" or kind == "f" then 0.8 else 17)
		end
		local source = string.format(row[1], table.unpack(args))
		equal(L.source(source, "en-us"), source)
		args = table.clone(args)
		for i, value in args do
			if type(value) == "string" and not row.literalArguments then args[i] = L.source(value, "zh-cn") end
		end
		local simplified = string.format(row[2], table.unpack(args))
		equal(L.source(source, "zh-cn"), simplified)
		equal(L.source(L.original(simplified), "zh-cn"), simplified)
		for i, value in args do
			if type(value) == "string" and not row.literalArguments then
				args[i] = L.source(L.original(value), "zh-tw")
			end
		end
		local traditional = string.format(row[3], table.unpack(args))
		equal(L.source(source, "zh-tw"), traditional)
		equal(L.source(L.original(traditional), "zh-tw"), traditional)
	end
end
print(("Localization: %d checks passed (%d catalog entries)"):format(checks, #Catalog))
