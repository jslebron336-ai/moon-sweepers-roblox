-- Compatibility for main's T(source, ...) callers. One catalog owns all languages.
local L = if script then require(script.Parent.Localization) else require("./Localization")
local Catalog = if script then require(script.Parent.LocalizationCatalog) else require("./LocalizationCatalog")
local chinese = {}
for _, row in Catalog do chinese[row[1]] = row[2] end

local Strings = { chinese = table.freeze(chinese) }
Strings.language = L.locale

function Strings.forLocale(locale)
	return function(source, ...)
		-- Translate the format, never printf arguments (names, codes or user input).
		local template = L.t(source, nil, locale)
		return if select("#", ...) == 0 then template else string.format(template, ...)
	end
end

return Strings
