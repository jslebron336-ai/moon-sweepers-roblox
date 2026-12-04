-- Local-only presentation adapter: keeps shared HUD and server gameplay unchanged.
local Players = game:GetService("Players")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local L = require(ReplicatedStorage:WaitForChild("MoonSweepers"):WaitForChild("Localization"))
local player = Players.LocalPlayer
local screens = {
	["Lunar Mission HUD"] = true,
	["Lunar Drone Bay"] = true,
	["Lunar Outfitters"] = true,
	["Lunar Dispatch"] = true,
}
local bound = setmetatable({}, { __mode = "k" })

local function bind(object, property)
	bound[object] = bound[object] or {}
	if bound[object][property] then return end
	local source = object[property]
	local lastTranslation
	local connection
	local function refresh()
		if object:GetAttribute("Localized") or object:GetAttribute("LocalizationSkip") then
			return
		end
		local current = object[property]
		-- Keep the authored text: our own property-change callback must not replace
		-- it with Chinese, or a later locale change could not restore English.
		if current ~= lastTranslation then source = current end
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
LocalizationService:GetPropertyChangedSignal("RobloxLocaleId"):Connect(function()
	for _, properties in bound do
		for _, refresh in properties do refresh() end
	end
end)

local function text(object)
	if object:IsA("TextLabel") or object:IsA("TextButton") then
		bind(object, "Text")
	elseif object:IsA("ProximityPrompt") then
		bind(object, "ActionText")
		bind(object, "ObjectText")
	elseif object:IsA("Tool") and object:GetAttribute("MoonSweeper") then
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
watch(player:WaitForChild("Backpack"))
player.ChildAdded:Connect(function(object)
	if object:IsA("Backpack") then watch(object) end
end)
player.CharacterAdded:Connect(watch)
if player.Character then watch(player.Character) end
