local CollectionService = game:GetService("CollectionService")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("MoonSweepers")
local T = require(shared:WaitForChild("PlayerLocale"))(Players.LocalPlayer)
local chinese = T("CREDITS") ~= "CREDITS"
local nativeChinese = LocalizationService.RobloxLocaleId:lower() == "zh-cn"
local forceLocale = RunService:IsStudio() and type(workspace:GetAttribute("MoonStudioLocale")) == "string"

local function localize(instance)
	if not forceLocale and chinese == nativeChinese and not instance:GetAttribute("MoonFormattedText")
		and (chinese or not LocalizationService.RobloxLocaleId:lower():match("^zh")) then
		return
	end
	instance.AutoLocalize = false
	if chinese then
		if instance:IsA("ProximityPrompt") then
			instance.ActionText = instance:GetAttribute("MoonChineseAction")
			instance.ObjectText = instance:GetAttribute("MoonChineseText")
		else
			instance.Text = instance:GetAttribute("MoonChineseText")
		end
	end
end

CollectionService:GetInstanceAddedSignal("MoonLocalized"):Connect(localize)
for _, instance in CollectionService:GetTagged("MoonLocalized") do
	localize(instance)
end
