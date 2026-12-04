-- Local-only presentation adapter: keeps shared HUD and server gameplay unchanged.
local Players = game:GetService("Players")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local L = require(ReplicatedStorage:WaitForChild("MoonSweepers"):WaitForChild("Localization"))
local player = Players.LocalPlayer
local screens = {
	["Lunar Mission HUD"] = true,
	["Lunar Drone Bay"] = true,
	["Lunar Outfitters"] = true,
	["Lunar Dispatch"] = true,
	["Lunar Action Dock"] = true,
	["Lunar Build Controls"] = true,
	["Upgrade Stations"] = true,
	["Moon Parties"] = true,
	["SweepCamera"] = true,
}
local bound = setmetatable({}, { __mode = "k" })

local function bind(object, property)
	bound[object] = bound[object] or {}
	if bound[object][property] then return end
	local source = L.original(object[property])
	local lastTranslation
	local connection
	local function refresh()
		if object:GetAttribute("Localized") or object:GetAttribute("LocalizationSkip") then
			return
		end
		local current = object[property]
		-- Keep the authored text: our own property-change callback must not replace
		-- it with Chinese, or a later locale change could not restore English.
		if current ~= lastTranslation then source = L.original(current) end
		local translated = L.source(source)
		lastTranslation = translated
		if current ~= translated then
			object[property] = translated
		end
	end
	bound[object][property] = refresh
	-- AutoLocalize would otherwise apply a second, platform-provided translation.
	if object:IsA("GuiObject") or object:IsA("ProximityPrompt") then
		object.AutoLocalize = false
	end
	connection = object:GetPropertyChangedSignal(property):Connect(refresh)
	object.Destroying:Once(function()
		connection:Disconnect()
		bound[object] = nil
	end)
	refresh()
end

-- Studio's language emulator (and app settings) can initialize after the GUI.
-- A locale change itself does not trigger any Text/ActionText property signal.
local function refreshAll()
	for _, properties in bound do
		for _, refresh in properties do refresh() end
	end
end
LocalizationService:GetPropertyChangedSignal("RobloxLocaleId"):Connect(refreshAll)
workspace:GetAttributeChangedSignal("MoonStudioLocale"):Connect(refreshAll)

local function text(object)
	if object:IsA("TextLabel") or object:IsA("TextButton") then
		bind(object, "Text")
	elseif object:IsA("TextBox") then
		-- Localize the hint, never the player's typed party code or other input.
		bind(object, "PlaceholderText")
	elseif object:IsA("ProximityPrompt") then
		bind(object, "ActionText")
		bind(object, "ObjectText")
	elseif object:IsA("Tool") and (object:GetAttribute("MoonSweeper") or object:GetAttribute("MoonBuildHammer")) then
		bind(object, "Name")
		bind(object, "ToolTip")
	end
end

local watched = setmetatable({}, { __mode = "k" })
local function watch(root)
	if watched[root] then return end
	watched[root] = true
	text(root)
	root.DescendantAdded:Connect(text)
	for _, object in root:GetDescendants() do
		text(object)
	end
end

local playerGui = player:WaitForChild("PlayerGui")
local function screen(object)
	if object:IsA("ScreenGui") and screens[object.Name] then
		watch(object)
	end
end
playerGui.ChildAdded:Connect(screen)
for _, object in playerGui:GetChildren() do screen(object) end

-- Scoping avoids CoreGui, other experiences' UI and unrelated world objects.
workspace.ChildAdded:Connect(function(object)
	if object.Name == "Lunar Outpost 07" then watch(object) end
end)
local outpost = workspace:FindFirstChild("Lunar Outpost 07")
if outpost then watch(outpost) end
-- Main tags world labels/prompts before parenting; also cover tagged build/airlock UI.
CollectionService:GetInstanceAddedSignal("MoonLocalized"):Connect(text)
for _, object in CollectionService:GetTagged("MoonLocalized") do text(object) end
-- BuildService tags the pad/catcher root, not the nested prompt. Watch both
-- existing descendants and later arrivals (including streamed-in prompts).
for _, tag in { "MoonBuildPad", "MoonBuildCatcher" } do
	CollectionService:GetInstanceAddedSignal(tag):Connect(watch)
	for _, object in CollectionService:GetTagged(tag) do watch(object) end
end
watch(player:WaitForChild("Backpack"))
player.ChildAdded:Connect(function(object)
	if object:IsA("Backpack") then watch(object) end
end)
player.CharacterAdded:Connect(watch)
if player.Character then watch(player.Character) end
