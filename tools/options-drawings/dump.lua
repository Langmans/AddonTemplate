-- Writes an addon's options as JSON for draw.mjs, which runs this with busted in the addon's folder: the addon's own
-- test client (tests/helper.lua) loads it, and every option is asked what it shows with the settings of a new player.
-- tools/options-drawings.lua in the addon, when there is one, sets the client up first; it gets the client.

local NAME = os.getenv("OPTIONS_ADDON")
local INHERITED = { get = true, set = true, disabled = true, hidden = true, handler = true }

---@param value any
---@return string
local function json(value)
    local kind = type(value)
    if kind == "number" or kind == "boolean" then return tostring(value) end
    if kind ~= "table" then
        return '"'
            .. tostring(value):gsub('[%c"\\]', function(c)
                return ("\\u%04x"):format(c:byte())
            end)
            .. '"'
    end
    local parts = {}
    if value[1] ~= nil or next(value) == nil then
        for _, item in ipairs(value) do
            parts[#parts + 1] = json(item)
        end
        return "[" .. table.concat(parts, ",") .. "]"
    end
    for key, item in pairs(value) do
        parts[#parts + 1] = json(tostring(key)) .. ":" .. json(item)
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

---What a member of an option comes to: itself, or what its function or its handler's method returns.
---@param node table
---@param member string
---@param info table
---@param inherited table<string, any> what the groups around it set
---@return any ...
local function ask(node, member, info, inherited, ...)
    local value = node[member]
    if value == nil and INHERITED[member] then value = inherited[member] end
    local handler = node.handler or inherited.handler
    if type(value) == "string" and handler and handler[value] then return handler[value](handler, info, ...) end
    if type(value) == "function" then return value(info, ...) end
    return value
end

---The keys of a list of values, in the order AceConfigDialog shows them.
---@param values table
---@param sorting table?
---@return any[]
local function sorted(values, sorting)
    if sorting then return sorting end
    local keys = {}
    for key in pairs(values) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)
    return keys
end

local describeNode

---@param node table
---@param root table
---@param path string[]
---@param inherited table<string, any>
---@return table[]
local function children(node, root, path, inherited)
    local handed = setmetatable({}, { __index = inherited })
    for member in pairs(INHERITED) do
        if node[member] ~= nil then handed[member] = node[member] end
    end
    local list = {}
    for _, args in ipairs({ node.args or {}, unpack(node.plugins and { select(2, next(node.plugins)) } or {}) }) do
        for key, child in pairs(args) do
            path[#path + 1] = key
            local item = describeNode(child, root, path, handed)
            path[#path] = nil
            if item then list[#list + 1] = item end
        end
    end
    -- As AceConfigDialog: a negative order comes last.
    table.sort(list, function(a, b)
        if a.order == b.order then return a.name:upper() < b.name:upper() end
        if a.order < 0 and b.order >= 0 then return false end
        if b.order < 0 and a.order >= 0 then return true end
        return a.order < b.order
    end)
    return list
end

---@param node table
---@param root table
---@param path string[]
---@param inherited table<string, any>
---@return table? none for one that is hidden
function describeNode(node, root, path, inherited)
    local info = { options = root, option = node, type = node.type, arg = node.arg, appName = NAME }
    info.handler = node.handler or inherited.handler
    info.uiType, info.uiName = "dialog", "drawings"
    for i, key in ipairs(path) do
        info[i] = key
    end
    if ask(node, "hidden", info, inherited) or node.dialogHidden == true or node.guiHidden == true then return end
    local item = {
        key = path[#path] or "",
        type = node.type,
        name = tostring(ask(node, "name", info, inherited) or ""),
        order = tonumber(ask(node, "order", info, inherited)) or 100,
        width = node.width,
        inline = node.inline or node.guiInline or node.dialogInline,
        childGroups = node.childGroups,
        style = node.style,
        disabled = ask(node, "disabled", info, inherited) and true or nil,
        fontSize = type(node.fontSize) == "string" and node.fontSize or nil,
        multiline = node.multiline and true or nil,
    }
    if node.type == "group" then
        item.args = children(node, root, path, inherited)
    elseif node.type == "toggle" then
        item.value = ask(node, "get", info, inherited) and true or false
    elseif node.type == "range" then
        item.value = ask(node, "get", info, inherited)
        item.min = node.min or node.softMin
        item.max = node.max or node.softMax
        item.isPercent = node.isPercent
    elseif node.type == "input" then
        item.value = tostring(ask(node, "get", info, inherited) or "")
    elseif node.type == "color" then
        item.value = { ask(node, "get", info, inherited) }
    elseif node.type == "select" or node.type == "multiselect" then
        local values = ask(node, "values", info, inherited) or {}
        local order = ask(node, "sorting", info, inherited)
        item.choices = {}
        local chosen = node.type == "select" and ask(node, "get", info, inherited)
        for _, key in ipairs(sorted(values, order)) do
            local on = key == chosen
            if node.type == "multiselect" then on = ask(node, "get", info, inherited, key) and true or false end
            item.choices[#item.choices + 1] = { name = tostring(values[key]), on = on }
        end
    end
    return item
end

---The names of the game's spells and classes, where the test client makes them up: from the newest SpellName.csv in
---OPTIONS_SPELLS, when that is given.
local function realNames()
    local file = io.open(os.getenv("OPTIONS_SPELLS") or "", "r")
    if not file or not C_Spell then return end
    local names, icons = {}, {}
    for line in file:lines() do
        local id, name = line:match('^(%d+),"?(.-)"?%s*$')
        if id then names[tonumber(id)] = name end
    end
    file:close()
    local misc = io.open((os.getenv("OPTIONS_SPELLS"):gsub("SpellName", "SpellMisc")), "r")
    local iconAt, spellAt
    for line in misc and misc:lines() or function() end do
        local values = {}
        for value in (line .. ","):gmatch("([^,]*),") do
            values[#values + 1] = value
            if value == "SpellIconFileDataID" then iconAt = #values end
            if value:match("^SpellID%s*$") then spellAt = #values end
        end
        local spell = tonumber(values[spellAt])
        if spell then icons[spell] = tonumber(values[iconAt]) end
    end
    if misc then misc:close() end
    local texture = C_Spell.GetSpellTexture
    C_Spell.GetSpellTexture = function(spell)
        return icons[spell] or texture and texture(spell)
    end
    local made = C_Spell.GetSpellName
    C_Spell.GetSpellName = function(id)
        return names[id] or made(id)
    end
    for token, name in pairs(LOCALIZED_CLASS_NAMES_MALE or {}) do
        if name == token then LOCALIZED_CLASS_NAMES_MALE[token] = token:sub(1, 1) .. token:sub(2):lower() end
    end
end

---The root table: the addon's own from AceConfig, or a plugin's page in ElvUI's options.
---@param client table
---@return table
local function rootTable(client)
    if client.LoadOptions then
        client:LoadOptions()
        return assert((client.E or ElvUI[1]).Options.args[NAME], "no page in ElvUI's options")
    end
    return assert(LibStub("AceConfigRegistry-3.0"):GetOptionsTable(NAME, "dialog", "drawings-1"), "no options table")
end

describe("the options", function()
    it("are written down", function()
        local client = NewClient()
        if client.login then client = client:login() or client end
        realNames()
        local setup = loadfile("tools/options-drawings.lua")
        if setup then setup(client) end
        local root = rootTable(client)
        local file = assert(io.open(os.getenv("OPTIONS_JSON"), "w"))
        file:write(json(describeNode(root, root, {}, {})))
        file:close()
    end)
end)
