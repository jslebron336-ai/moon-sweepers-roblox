"""Run the production localization adapter with deterministic Roblox signals.

Luau CLI cannot require a LocalScript, so compile its unmodified source with
mock Instances/services. This covers startup/locale event ordering, not fonts
or rendering; Studio device validation is still required.
"""

from pathlib import Path
import re
import subprocess
import tempfile

repo = Path(__file__).resolve().parents[1]
catalog = (repo / 'src/shared/LocalizationCatalog.luau').read_text()
module = (repo / 'src/shared/Localization.luau').read_text()
adapter = (repo / 'src/client/Localize.client.luau').read_text()
cosmetics = (repo / 'src/client/CosmeticsShop.client.luau').read_text()
cosmetics_gui = re.search(r'local screen = make\("ScreenGui", playerGui, \{.*?\n\}\)', cosmetics, re.S).group()
harness = r'''
local function signal()
    local handlers = {}
    local event = {}
    function event:Connect(fn)
        local connection = { Connected = true }
        function connection:Disconnect() self.Connected = false end
        table.insert(handlers, { fn, connection })
        return connection
    end
    function event:Once(fn)
        local connection
        connection = self:Connect(function(...)
            connection:Disconnect()
            fn(...)
        end)
        return connection
    end
    function event:Fire(...)
        for _, handler in table.clone(handlers) do
            if handler[2].Connected then handler[1](...) end
        end
    end
    return event
end
local function object(class, name)
    local props = { Name = name, Text = '', AutoLocalize = true }
    local children, attributes, signals = {}, {}, {}
    local methods = { ChildAdded = signal(), DescendantAdded = signal(), Destroying = signal(), CharacterAdded = signal() }
    function methods:IsA(kind)
        return class == kind or kind == 'GuiObject' and (class == 'TextLabel' or class == 'TextButton' or class == 'TextBox')
    end
    function methods:GetAttribute(key) return attributes[key] end
    function methods:SetAttribute(key, value)
        attributes[key] = value
        if signals['Attribute:' .. key] then signals['Attribute:' .. key]:Fire() end
    end
    function methods:GetAttributeChangedSignal(key)
        return self:GetPropertyChangedSignal('Attribute:' .. key)
    end
    function methods:GetPropertyChangedSignal(key)
        signals[key] = signals[key] or signal()
        return signals[key]
    end
    function methods:GetChildren() return table.clone(children) end
    function methods:GetDescendants()
        local result = {}
        for _, child in children do
            table.insert(result, child)
            for _, descendant in child:GetDescendants() do table.insert(result, descendant) end
        end
        return result
    end
    function methods:FindFirstChild(key)
        for _, child in children do if child.Name == key then return child end end
    end
    function methods:WaitForChild(key) return assert(self:FindFirstChild(key), key) end
    function methods:Add(child)
        table.insert(children, child)
        child.Parent = self
        self.ChildAdded:Fire(child)
        local ancestor = self
        while ancestor do
            ancestor.DescendantAdded:Fire(child)
            for _, descendant in child:GetDescendants() do ancestor.DescendantAdded:Fire(descendant) end
            ancestor = ancestor.Parent
        end
    end
    return setmetatable({}, {
        __index = function(_, key) return methods[key] or props[key] end,
        __newindex = function(_, key, value)
            local old = props[key]
            props[key] = value
            if old ~= value and signals[key] then signals[key]:Fire() end
        end,
    })
end
local player = object('Player', 'Player')
local gui = object('PlayerGui', 'PlayerGui')
local backpack = object('Backpack', 'Backpack')
player:Add(gui)
player:Add(backpack)
local replicated = object('ReplicatedStorage', 'ReplicatedStorage')
local shared = object('Folder', 'MoonSweepers')
local localizationScript = object('ModuleScript', 'Localization')
shared:Add(localizationScript)
replicated:Add(shared)
local locale = object('LocalizationService', 'LocalizationService')
locale.RobloxLocaleId = 'zh-cn\t\t\t'
local tagged = {}
local tagAdded = {}
local collection = {
    GetTagged = function(_, tag) return tagged[tag] or {} end,
    GetInstanceAddedSignal = function(_, tag)
        tagAdded[tag] = tagAdded[tag] or signal()
        return tagAdded[tag]
    end,
}
local function addTag(item, tag)
    tagged[tag] = tagged[tag] or {}
    table.insert(tagged[tag], item)
    collection:GetInstanceAddedSignal(tag):Fire(item)
end
local services = { Players = { LocalPlayer = player }, ReplicatedStorage = replicated, LocalizationService = locale, CollectionService = collection, RunService = { IsStudio = function() return true end } }
local game = { GetService = function(_, name) return assert(services[name], name) end }
local world = object('Workspace', 'Workspace')
local function run(source, env)
    local fn = assert(loadstring(source))
    setfenv(fn, setmetatable(env, { __index = getfenv() }))
    return fn()
end
local catalog = run(CATALOG_SOURCE, {})
local L = run(MODULE_SOURCE, { script = { Parent = { LocalizationCatalog = catalog } }, game = game, workspace = world, require = function(value) return value end })
assert(L.source('CREDITS') == '金币', 'Default locale lookup failed')
local screen = object('ScreenGui', 'Lunar Mission HUD')
local label = object('TextLabel', 'Credits')
label.Text = 'CREDITS'
screen:Add(label)
gui:Add(screen)
local stationHint = object('TextLabel', 'Station hint')
stationHint.Text = L.source('Hold T') .. '  ·  ' .. L.source('40 CR')
screen:Add(stationHint)
local upgradeFailure = object('TextLabel', 'Upgrade failure')
upgradeFailure.Text = L.source('SWEEPER') .. '  /  ' .. L.source('NEED 40 MORE CR')
screen:Add(upgradeFailure)
-- Execute the production constructor: a translated Name silently evades scope.
local outfits = run(COSMETICS_GUI_SOURCE .. '\nreturn screen', {
    playerGui = gui, T = L.source,
    Enum = { ScreenInsets = { CoreUISafeInsets = 1 } },
    make = function(class, parent, properties)
        local item = object(class, properties.Name)
        for key, value in properties do item[key] = value end
        parent:Add(item)
        return item
    end,
})
local outfitTitle = object('TextLabel', 'Heading')
outfitTitle.Text = L.source('Lunar Outfitters')
outfits:Add(outfitTitle)
-- The server tags build roots (not prompts), outside Lunar Outpost 07.
local sockets = object('Folder', 'Build Sockets')
local pad = object('Part', 'Build socket')
local padPrompt = object('ProximityPrompt', 'BuildPrompt')
padPrompt.ActionText, padPrompt.ObjectText = 'Place Auto-Sweeper · 40 CR', L.source('Build socket')
padPrompt.Enabled = false
pad:Add(padPrompt)
sockets:Add(pad)
world:Add(sockets)
addTag(pad, 'MoonBuildPad')
run(ADAPTER_SOURCE, { game = game, workspace = world, require = function() return L end })
assert(padPrompt.ActionText == '建造自动清扫机 · 40 金币', 'Existing tagged build root did not bind its prompt')
-- New tagged model and streamed-in descendants must be observed too.
local catcher = object('Model', 'Capsule Catcher')
sockets:Add(catcher)
addTag(catcher, 'MoonBuildCatcher')
local housing = object('Part', 'Housing')
catcher:Add(housing)
local catcherPrompt = object('ProximityPrompt', 'CatcherPrompt')
catcherPrompt.ActionText, catcherPrompt.ObjectText = L.source('Collect dust'), 'Capsule Catcher'
catcherPrompt.Enabled = true
housing:Add(catcherPrompt)
assert(catcherPrompt.ObjectText == '月尘接收器', 'Late catcher descendants were not bound')
local buildControls = object('ScreenGui', 'Lunar Build Controls')
buildControls.Enabled = false
local buildCaptions = {}
for _, title in { 'Switch', 'Rotate', 'Remove' } do
    local caption = object('TextLabel', title)
    caption.Text = L.source(title)
    buildControls:Add(caption)
    buildCaptions[title] = caption
end
gui:Add(buildControls)
assert(label.Text == '金币', 'Existing HUD did not translate')
label.Text = 'DUST CARGO'
assert(label.Text == '月尘背包', 'Dynamic HUD update did not translate')
local fresh = object('TextLabel', 'New credits')
fresh.Text = 'CREDITS'
screen:Add(fresh)
assert(fresh.Text == '金币', 'New descendant did not translate')
local newScreen = object('ScreenGui', 'Lunar Dispatch')
local dispatch = object('TextButton', 'Dispatch')
dispatch.Text = 'DISPATCH'
newScreen:Add(dispatch)
gui:Add(newScreen)
assert(dispatch.Text ~= 'DISPATCH', 'New ScreenGui did not translate')
local dock = object('ScreenGui', 'Lunar Action Dock')
local shop = object('TextButton', 'Shop')
shop.Text = '商店' -- Main's PlayerLocale may translate before the GUI is bound.
dock:Add(shop)
gui:Add(dock)
local full = object('TextLabel', 'Full cargo')
full.Text = 'Cargo full · 22 m'
screen:Add(full)
assert(full.Text == '背包已满 · 22 米', 'New main cargo distance did not translate')
local weight = object('TextLabel', 'Weight')
weight.Text = '2.2 / 2.2 KG'
screen:Add(weight)
assert(weight.Text == '2.2 / 2.2 千克', 'Decimal cargo weight did not translate')
local parties = object('ScreenGui', 'Moon Parties')
local input = object('TextBox', 'Party code')
input.Text, input.PlaceholderText = 'DISPATCH', 'Party code'
parties:Add(input)
gui:Add(parties)
assert(input.Text == 'DISPATCH' and input.PlaceholderText == '组队码', 'Party input was changed or its hint was not translated')
local taggedPrompt = object('ProximityPrompt', 'Tagged build socket')
taggedPrompt.ActionText, taggedPrompt.ObjectText = 'Place Auto-Sweeper · 40 CR', 'Build socket'
addTag(taggedPrompt, 'MoonLocalized')
assert(taggedPrompt.ActionText == '建造自动清扫机 · 40 金币', 'Tagged world UI outside outpost was not translated')
locale.RobloxLocaleId = 'en-us'
assert(stationHint.Text == 'Hold T  ·  40 CR', 'Combined pretranslated station hint retained Chinese')
-- Both English price phrasings share one Chinese translation; recovery uses
-- the existing canonical template, not necessarily the original synonym.
assert(upgradeFailure.Text == 'SWEEPER  /  40 CR MORE NEEDED', 'Combined upgrade failure retained Chinese')
assert(buildCaptions.Switch.Text == 'Switch' and buildCaptions.Rotate.Text == 'Rotate'
    and buildCaptions.Remove.Text == 'Remove', 'Build control captions retained startup Chinese')
assert(padPrompt.ObjectText == 'Build socket' and catcherPrompt.ActionText == 'Collect dust', 'Build/catcher prompts retained startup Chinese')
local late = object('TextLabel', 'Late locale')
late.Text = 'CREDITS'
screen:Add(late)
assert(late.Text == 'CREDITS', 'English startup should remain English')
locale.RobloxLocaleId = 'zh-cn'
assert(late.Text == '金币', 'Late RobloxLocaleId initialization left HUD in English')
assert(label.Text == '月尘背包', 'Locale change lost authored dynamic text')
locale.RobloxLocaleId = 'zh-tw'
assert(stationHint.Text == '長按 T  ·  40 金幣', 'Combined hint did not switch Chinese variants')
assert(upgradeFailure.Text == '清掃工具  /  還需 40 金幣', 'Combined failure did not switch Chinese variants')
assert(buildCaptions.Switch.Text == '切換' and buildCaptions.Rotate.Text == '旋轉'
    and buildCaptions.Remove.Text == '拆除', 'Build controls did not switch to traditional Chinese')
assert(padPrompt.ObjectText == '建造位' and catcherPrompt.ActionText == '收集月塵', 'Build/catcher prompts did not switch variants')
padPrompt.ActionText = 'Place Capsule Catcher · 90 CR'
assert(padPrompt.ActionText == '建造月塵接收器 · 90 金幣', 'Dynamic build price did not translate')
assert(outfitTitle.Text == '月面外觀商店', 'Chinese-started cosmetics heading did not switch variants')
assert(late.Text == '金幣', 'Traditional Chinese switch failed')
assert(label.Text == '月塵背包', 'Dynamic text failed to switch Chinese variants')
assert(full.Text == '背包已滿 · 22 公尺', 'New full cargo distance did not switch to traditional')
locale.RobloxLocaleId = 'en-us'
assert(late.Text == 'CREDITS', 'English source was not restored')
assert(padPrompt.ActionText == 'Place Capsule Catcher · 90 CR' and catcherPrompt.ObjectText == 'Capsule Catcher', 'Build/catcher English text was lost')
assert(not padPrompt.Enabled and catcherPrompt.Enabled and not buildControls.Enabled, 'Localization changed build interaction state')
assert(pad.Name == 'Build socket' and catcher.Name == 'Capsule Catcher', 'Localization changed build identifiers')
assert(outfitTitle.Text == 'Lunar Outfitters', 'Chinese-started cosmetics heading did not restore English')
assert(outfits.Name == 'Lunar Outfitters', 'Cosmetics GUI identifier must remain stable')
assert(label.Text == 'DUST CARGO', 'Dynamic English source was not restored')
assert(shop.Text == 'SHOP', 'Pretranslated main action dock did not restore English')
assert(full.Text == 'Cargo full · 22 m' and weight.Text == '2.2 / 2.2 KG', 'New main HUD lost English formats')
assert(input.Text == 'DISPATCH' and input.PlaceholderText == 'Party code', 'Party code input changed on locale switch')
world:SetAttribute('MoonStudioLocale', 'zh-tw\t')
assert(full.Text == '背包已滿 · 22 公尺', 'Studio override was not used by adapter')
world:SetAttribute('MoonStudioLocale', nil)
assert(full.Text == 'Cargo full · 22 m', 'Clearing Studio override did not restore app locale')
locale.RobloxLocaleId = 'zh-cn'
local name = object('TextLabel', 'Player name')
name.Text = 'CREDITS'
name:SetAttribute('LocalizationSkip', true)
screen:Add(name)
assert(name.Text == 'CREDITS', 'Player name was translated')
local onboarding = object('TextLabel', 'Onboarding')
onboarding.Text = 'FIRST MISSION'
onboarding:SetAttribute('Localized', true)
screen:Add(onboarding)
assert(onboarding.Text == 'FIRST MISSION', 'Already-localized text was changed')
local unrelated = object('ScreenGui', 'Other UI')
local untouched = object('TextLabel', 'Other credits')
untouched.Text = 'CREDITS'
unrelated:Add(untouched)
gui:Add(unrelated)
assert(untouched.Text == 'CREDITS', 'Unrelated UI was translated')
local outpost = object('Model', 'Lunar Outpost 07')
local prompt = object('ProximityPrompt', 'Station')
prompt.ActionText, prompt.ObjectText = 'SELL DUST', 'CREDITS'
outpost:Add(prompt)
world:Add(outpost)
assert(prompt.ActionText == '出售月尘' and prompt.ObjectText == '金币', 'World prompt was not translated')
local tool = object('Tool', 'Toothbrush')
tool.ToolTip = 'CREDITS'
tool:SetAttribute('MoonSweeper', true)
backpack:Add(tool)
assert(tool.Name == '牙刷' and tool.ToolTip == '金币', 'New backpack tool was not translated')
local hammer = object('Tool', 'Build Hammer')
hammer.ToolTip = 'Approach a socket to place a machine'
hammer:SetAttribute('MoonBuildHammer', true)
backpack:Add(hammer)
assert(hammer.Name == '建造锤', 'Build Hammer was not translated')
fresh.Destroying:Fire()
locale.RobloxLocaleId = 'en-us'
assert(fresh.Text == '金币', 'Destroyed binding was not cleaned up')
assert(prompt.ActionText == 'SELL DUST' and tool.Name == 'Toothbrush', 'Prompt/tool English source was lost')
assert(name.Text == 'CREDITS' and onboarding.Text == 'FIRST MISSION', 'Skip flags lost on locale change')
print('Localize runtime adapter checks passed (startup, dynamic/new UI, late locale, Chinese variants, English restoration, skip flags, scope and cleanup)')
'''
for name, source in [('CATALOG_SOURCE', catalog), ('MODULE_SOURCE', module), ('ADAPTER_SOURCE', adapter), ('COSMETICS_GUI_SOURCE', cosmetics_gui)]:
    harness = harness.replace(name, '[====[' + source + ']====]')
with tempfile.TemporaryDirectory(prefix='moon-localize-test-') as directory:
    generated = Path(directory) / 'Localize.test.luau'
    generated.write_text(harness)
    subprocess.run(['luau', str(generated)], check=True)
