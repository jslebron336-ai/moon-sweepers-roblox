"""Exercise main's unchanged T(source, ...) API against the production modules."""

from pathlib import Path
import subprocess
import tempfile

repo = Path(__file__).resolve().parents[1]
harness = r'''
local function run(source, env)
    local fn = assert(loadstring(source))
    setfenv(fn, setmetatable(env, { __index = getfenv() }))
    return fn()
end
local checks = 0
local function equal(actual, expected)
    checks += 1
    assert(actual == expected, ('Expected %q, got %q'):format(tostring(expected), tostring(actual)))
end
local studio, client, override = false, true, nil
local locale = { RobloxLocaleId = 'zh-cn' }
local player = { LocaleId = 'en-us' }
local services = {
    RunService = { IsStudio = function() return studio end, IsClient = function() return client end },
    LocalizationService = locale,
}
local game = { GetService = function(_, key) return assert(services[key], key) end }
local workspace = { GetAttribute = function() return override end }
local catalog = run(CATALOG_SOURCE, {})
local L = run(LOCALIZATION_SOURCE, { script = { Parent = { LocalizationCatalog = catalog } },
    game = game, workspace = workspace, require = function(value) return value end })
local Strings = run(STRINGS_SOURCE, { script = { Parent = { Localization = L, LocalizationCatalog = catalog } },
    require = function(value) return value end })
local PlayerLocale = run(PLAYER_SOURCE, { script = { Parent = { Strings = Strings } },
    game = game, workspace = workspace, require = function(value) return value end })
local T = PlayerLocale(player)
equal(T('CREDITS'), '金币') -- App locale wins over Player.LocaleId on the client.
locale.RobloxLocaleId = 'zh-tw'
equal(T('CREDITS'), '金幣') -- The same callback must not cache an old locale.
equal(T('%s · %d m', T('Cargo full'), 22), '背包已滿 · 22 公尺')
equal(T('%.1f / %.1f KG', 2.2, 4), '2.2 / 4.0 公斤')
equal(T('Pilot %s', 'CREDITS'), '玩家 CREDITS')
equal(T('Party code: %s · Share it with friends', 'DISPATCH'), '組隊碼：DISPATCH · 分享給好友')
equal(T('Hold %s', 'E'), '長按 E')
equal(T('%s', 'CREDITS'), 'CREDITS') -- Do not translate arbitrary printf arguments.
equal(Strings.language(' \tZH_Hant_TW\t '), 'zh-tw')
equal(Strings.language('zh-invalid'), 'en')
equal(Strings.chinese.CREDITS, '金币')
equal(table.isfrozen(Strings.chinese), true)
equal(Strings.forLocale('en-us')('Cargo %d/%d', 2, 22), 'Cargo 2/22')
equal(Strings.forLocale('ja-jp')('CREDITS'), 'CREDITS')
studio, override = true, 'zh-cn\t\t'
equal(T('CREDITS'), '金币')
equal(L.source('CREDITS'), '金币') -- Adapter and direct UI share the override.
studio = false
equal(T('CREDITS'), '金幣') -- Ignore workspace overrides outside Studio.
client, player.LocaleId, locale.RobloxLocaleId = false, 'zh-cn', 'en-us'
equal(T('CREDITS'), '金币') -- Preserve server per-player language selection.
player.LocaleId = 'zh-hant'
equal(T('CREDITS'), '金幣')
studio, override = true, 'en-us'
equal(T('CREDITS'), 'CREDITS')
print(('PlayerLocale/Strings: %d compatibility checks passed'):format(checks))
'''
for marker, name in [
    ('CATALOG_SOURCE', 'LocalizationCatalog'),
    ('LOCALIZATION_SOURCE', 'Localization'),
    ('STRINGS_SOURCE', 'Strings'),
    ('PLAYER_SOURCE', 'PlayerLocale'),
]:
    source = (repo / 'src/shared' / (name + '.luau')).read_text()
    harness = harness.replace(marker, '[====[' + source + ']====]')
with tempfile.TemporaryDirectory(prefix='moon-player-locale-test-') as directory:
    generated = Path(directory) / 'PlayerLocale.test.luau'
    generated.write_text(harness)
    subprocess.run(['luau', str(generated)], check=True)
