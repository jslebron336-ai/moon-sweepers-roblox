-- Client-side language selection. No HTTP, translation service, or saved-data changes.
local Catalog = if script then require(script.Parent.LocalizationCatalog) else require("./LocalizationCatalog")
local Localization = {}

function Localization.locale(localeId)
	local id = string.lower(localeId or "en-us"):match("^%s*(.-)%s*$"):gsub("_", "-")
	if id == "zh" or id == "zh-cn" or id == "zh-sg" or id:match("^zh%-hans") then
		return "zh-cn"
	elseif id == "zh-tw" or id == "zh-hk" or id == "zh-mo" or id:match("^zh%-hant") then
		return "zh-tw"
	end
	return "en"
end

local function currentLocale()
	return if game then game:GetService("LocalizationService").RobloxLocaleId else "en"
end

local entries = {}
local templates = {}
local function escape(text)
	return (text:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"))
end

-- Only the checked-in catalog's printf templates are patterns, never arbitrary text.
local function compile(source)
	local parts, kinds = {}, {}
	local index = 1
	while index <= #source do
		local char = source:sub(index, index)
		if source:sub(index, index + 1) == "%%" then
			table.insert(parts, "%%")
			index += 2
		elseif char == "%" then
			local token = source:sub(index):match("^%%[0-9]*[dsg]")
			assert(token, "Unsupported localization format: " .. source)
			local kind = token:sub(-1)
			table.insert(kinds, kind)
			table.insert(parts, if kind == "s" then "(.-)" elseif kind == "g" then "(%d+%.?%d*)" else "(%d+)")
			index += #token
		else
			table.insert(parts, escape(char))
			index += 1
		end
	end
	return "^" .. table.concat(parts) .. "$", kinds
end

for _, row in Catalog do
	assert(not entries[row[1]], "Duplicate localization source: " .. row[1])
	entries[row[1]] = row
	if row.key then
		assert(not entries[row.key], "Duplicate localization key: " .. row.key)
		entries[row.key] = row
	end
	if row[1]:find("%%") then
		local pattern, kinds = compile(row[1])
		table.insert(templates, { row = row, pattern = pattern, kinds = kinds })
	end
end
-- Specific templates take priority over general number/name templates.
table.sort(templates, function(a, b)
	return #a.row[1] > #b.row[1]
end)

local function column(localeId)
	local locale = Localization.locale(localeId or currentLocale())
	return if locale == "zh-cn" then 2 elseif locale == "zh-tw" then 3 else 1
end

-- Semantic keys for new UI; English source strings also work for existing UI.
-- Unknown keys/languages safely fall back to English (or the key itself).
function Localization.t(key, params, localeId)
	local row = entries[key]
	local result = if row then row[column(localeId)] or row[1] else key
	if params then
		result = result:gsub("{([%w_]+)}", function(name)
			return if params[name] ~= nil then tostring(params[name]) else "{" .. name .. "}"
		end)
	end
	return result
end

local function translate(source, index, depth)
	local row = entries[source]
	if row then
		return row[index] or row[1]
	end
	if depth > 5 then
		return source
	end
	for _, template in templates do
		local values = { source:match(template.pattern) }
		if #values == #template.kinds and #values > 0 then
			for i, kind in template.kinds do
				values[i] = if kind == "s" then translate(values[i], index, depth + 1) else tonumber(values[i])
			end
			return string.format(template.row[index] or template.row[1], table.unpack(values))
		end
	end
	-- Existing HUD combines independently-authored action/price and bonus segments.
	for _, separator in { "  /  ", "  ·  " } do
		if source:find(separator, 1, true) then
			local segments = string.split(source, separator)
			for i, segment in segments do
				segments[i] = translate(segment, index, depth + 1)
			end
			return table.concat(segments, separator)
		end
	end
	return source
end

-- Compatibility boundary for server-authored messages and the existing HUD.
-- Never use this on player names, user chat, or persisted identifiers.
function Localization.source(source, localeId)
	local index = column(localeId)
	return if index == 1 then source else translate(source, index, 0)
end

return Localization
