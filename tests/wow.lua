-- A simulated WoW client, Forever or Classic Era: the API the addon and the Ace3 libraries touch, with
-- every value a test may want to vary exposed on the client object. NewClient() resets the globals
-- and loads the .toc's files (Ace3 included) into a fresh namespace, so tests never share state.
-- The load order and the .toc's metadata come from tests/helper.lua. Grow it with the addon: a new
-- call the addon makes gets its stand-in here, spec first.

-- What a hidden value looks like to the addon: only issecretvalue tells it apart.
SECRET = setmetatable({}, {
    __tostring = function()
        return "<secret>"
    end,
})

---A file's source as a release has it: the packager (BigWigsMods) comments out the lines
---between `--@debug@` and `--@end-debug@`, unless `dev` (a copy straight from the repository).
---The line count stays, so coverage still points at the right lines.
---@param file string
---@param dev boolean
---@return string
local function AsPackaged(file, dev)
    local handle = assert(io.open(file, "rb"))
    local source = handle:read("*a")
    handle:close()
    if dev or not source:find("--@debug@", 1, true) then return source end
    local lines, inDebug = {}, false
    for line in (source .. "\n"):gmatch("(.-)\r?\n") do
        if line:match("^%s*%-%-@end%-debug@") then
            inDebug = false
        elseif inDebug then
            line = "--" .. line
        elseif line:match("^%s*%-%-@debug@") then
            inDebug = true
        end
        lines[#lines + 1] = line
    end
    return table.concat(lines, "\n")
end

---Compiled once per run and kind of copy: a file's chunk runs again for every client, each time
---from the top.
---@type table<string, function>
local chunks = {}
---@param file string
---@param dev boolean
---@return function
local function Chunk(file, dev)
    local key = (dev and "dev:" or "release:") .. file
    chunks[key] = chunks[key] or assert(loadstring(AsPackaged(file, dev), "@" .. file))
    return chunks[key]
end

---Packs varargs with their count, nils included (Lua 5.1 has no table.pack).
local function pack(...)
    return { n = select("#", ...), ... }
end

-- WoW's Lua 5.1 passes xpcall's extra arguments on to the function, as Lua 5.2 does; plain 5.1
-- drops them. Ace3 relies on it (AceAddon calls OnInitialize as xpcall(func, handler, addon)).
local plainXpcall = xpcall
function xpcall(func, handler, ...)
    local args = pack(...)
    return plainXpcall(function()
        return func(unpack(args, 1, args.n))
    end, handler)
end

---@class TestClientOptions
---@field saved table? the saved variables as the saved file left them
---@field addonName string? the addon's folder name: every name it shows the game comes from it
---@field dev boolean? a copy straight from the repository: `--@debug@` blocks run
---@field era boolean? Classic Era instead of WoW: Forever; by default Forever when the addon has
---a Forever .toc
---@field locale string? the client's language, enUS by default
---@field addons table<string, string>? the other addons that are on, name -> title

---@param opts TestClientOptions?
function NewClient(opts)
    opts = opts or {}
    local addonName = opts.addonName or TOC_NAME
    local function noop() end
    local era = opts.era
    if era == nil then era = TOCS.forever == nil end
    local toc = era and TOCS.era or TOCS.forever
    local client = {
        time = 1000,
        frames = {},
        printed = {},
        errors = {},
        loggedIn = false,
        inCombat = false,
        screenshots = 0,
    }

    WOW_PROJECT_MAINLINE, WOW_PROJECT_CLASSIC, WOW_PROJECT_CAMELOT = 1, 2, 18
    WOW_PROJECT_ID = era and WOW_PROJECT_CLASSIC or WOW_PROJECT_CAMELOT
    function GetLocale()
        return opts.locale or "enUS"
    end
    function GetTime()
        return client.time
    end
    date = os.date
    function Screenshot()
        client.screenshots = client.screenshots + 1
    end
    function IsLoggedIn()
        return client.loggedIn
    end
    -- An error the addon or a library reports without raising is kept for the test to check.
    function geterrorhandler()
        return function(err)
            client.errors[#client.errors + 1] = tostring(err)
        end
    end
    function securecallfunction(func, ...)
        return func(...)
    end
    function hooksecurefunc(target, name, hook)
        if type(target) ~= "table" then
            target, name, hook = _G, target, name
        end
        local original = target[name]
        target[name] = function(...)
            local results = pack(original(...))
            hook(...)
            return unpack(results, 1, results.n)
        end
    end
    function InCombatLockdown()
        return client.inCombat
    end
    C_EventUtils = {
        IsEventValid = function()
            return true
        end,
    }
    issecretvalue = not era and function(value)
        return value == SECRET
    end or nil

    -- The player, as AceDB names its sections.
    function UnitName()
        return "Aldo"
    end
    UnitNameUnmodified = UnitName
    function UnitClass()
        return "Paladin", "PALADIN"
    end
    function UnitRace()
        return "Human", "Human", 1
    end
    function UnitFactionGroup()
        return "Alliance", "Alliance"
    end
    function GetRealmName()
        return "Doomhowl"
    end
    GetNormalizedRealmName = GetRealmName
    function GetCurrentRegion()
        return 3
    end
    function GetCurrentRegionName()
        return "EU"
    end

    -- The client's bit library; plain Lua 5.1 has none.
    bit = {
        band = function(a, b)
            local result, place = 0, 1
            while a > 0 and b > 0 do
                if a % 2 == 1 and b % 2 == 1 then result = result + place end
                a, b, place = math.floor(a / 2), math.floor(b / 2), place * 2
            end
            return result
        end,
    }

    -- WoW's string and table shorthands.
    strmatch, strfind, strsub, strlower, strupper, strlen, format, gsub =
        string.match, string.find, string.sub, string.lower, string.upper, string.len, string.format, string.gsub
    tinsert, tremove, tconcat = table.insert, table.remove, table.concat
    min, max, floor = math.min, math.max, math.floor
    -- Counts characters, not bytes; the names in the tests are ASCII, so bytes will do.
    strlenutf8 = string.len
    function strtrim(text, chars)
        chars = chars or " \t\r\n"
        local set = "[" .. chars:gsub("[%]%%%-%^]", "%%%0") .. "]"
        return (text:gsub("^" .. set .. "+", ""):gsub(set .. "+$", ""))
    end
    function strsplit(sep, text, limit)
        local parts, start = {}, 1
        while true do
            if limit and #parts == limit - 1 then break end
            local at = text:find(sep, start, true)
            if not at then break end
            parts[#parts + 1] = text:sub(start, at - 1)
            start = at + #sep
        end
        parts[#parts + 1] = text:sub(start)
        return unpack(parts)
    end
    string.split = strsplit
    function strjoin(sep, ...)
        return table.concat({ ... }, sep)
    end
    function wipe(tbl)
        for key in pairs(tbl) do
            tbl[key] = nil
        end
        return tbl
    end
    table.wipe = wipe
    function tostringall(...)
        local out = pack(...)
        for i = 1, out.n do
            out[i] = tostring(out[i])
        end
        return unpack(out, 1, out.n)
    end
    function CopyTable(source)
        local copy = {}
        for key, value in pairs(source) do
            copy[key] = type(value) == "table" and CopyTable(value) or value
        end
        return copy
    end

    -- Frames: a frame keeps its events, scripts, shown state, points, size, text and the like; any
    -- other capitalised method is a no-op.
    local Region = {}
    Region.__index = function(_, key)
        if Region[key] then return Region[key] end
        if type(key) == "string" and key:match("^%u") then return noop end
    end
    function Region:Show()
        if self.shown then return end
        self.shown = true
        if self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    -- Hiding a shown frame runs its OnHide script and hooks, as on the client.
    function Region:Hide()
        if not self.shown then return end
        self.shown = false
        if self.scripts.OnHide then self.scripts.OnHide(self) end
        for _, hook in ipairs(self.hooks.OnHide or {}) do
            hook(self)
        end
    end
    function Region:SetShown(shown)
        if shown then
            self:Show()
        else
            self:Hide()
        end
    end
    function Region:IsShown()
        return self.shown
    end
    function Region:IsVisible()
        return self.shown and (not self.parent or self.parent:IsVisible())
    end
    function Region:SetResizeBounds(minWidth, minHeight)
        self.resizeBounds = { minWidth, minHeight }
    end
    function Region:RegisterEvent(event)
        assert(C_EventUtils.IsEventValid(event), "unknown event " .. event)
        self.events[event] = true
    end
    function Region:UnregisterEvent(event)
        self.events[event] = nil
    end
    function Region:UnregisterAllEvents()
        self.events = {}
    end
    function Region:SetScript(script, handler)
        self.scripts[script] = handler
    end
    function Region:GetScript(script)
        return self.scripts[script]
    end
    function Region:HookScript(script, handler)
        self.hooks[script] = self.hooks[script] or {}
        table.insert(self.hooks[script], handler)
    end
    function Region:GetName()
        return self.name
    end
    function Region:GetParent()
        return self.parent
    end
    -- Sizes: what was set, else a plausible number, so layout code that does arithmetic on them
    -- (AceGUI's) runs.
    function Region:SetWidth(width)
        self.width = width
    end
    function Region:SetHeight(height)
        self.height = height
    end
    function Region:SetSize(width, height)
        self.width, self.height = width, height
    end
    function Region:GetWidth()
        return self.width or 100
    end
    function Region:GetHeight()
        return self.height or 20
    end
    function Region:GetSize()
        return self:GetWidth(), self:GetHeight()
    end
    function Region:GetStringWidth()
        return #(self.text or "") * 6
    end
    Region.GetTextWidth = Region.GetStringWidth
    for _, getter in ipairs({ "GetStringHeight", "GetFrameLevel", "GetLeft", "GetBottom", "GetRight", "GetTop" }) do
        Region[getter] = function()
            return 0
        end
    end
    function Region:GetEffectiveScale()
        return 1
    end
    function Region:GetScale()
        return 1
    end
    function Region:GetAlpha()
        return 1
    end
    function Region:SetPoint(point, relativeTo, relativePoint, x, y)
        self.points[#self.points + 1] = { point, relativeTo, relativePoint, x, y }
    end
    function Region:ClearAllPoints()
        self.points = {}
    end
    function Region:GetPoint(index)
        local p = self.points[index or 1]
        if p then return p[1], p[2], p[3], p[4], p[5] end
    end
    -- A file as its mask and a part of the picture do not go together; a mask of its own (AddMaskTexture) does.
    function Region:SetMask(file)
        self.mask = file ~= "" and file or nil
    end
    function Region:SetTexCoord(left, right, top, bottom)
        assert(not self.mask, "Texture:SetTexCoord(): Cannot set tex coords when texture has mask.")
        self.texCoord = { left, right, top, bottom }
    end
    function Region:GetText()
        return self.text
    end
    function Region:SetText(text)
        if self.kind == "FontString" and not self.font then error("FontString:SetText(): Font not set", 2) end
        self.text = text
    end
    function Region:SetFont(path, size, flags)
        self.font = { path, size, flags }
        return true
    end
    local function newRegion(fields)
        fields = fields or {}
        fields.shown = true
        fields.events, fields.scripts, fields.hooks, fields.points = {}, {}, {}, {}
        return setmetatable(fields, Region)
    end
    function Region:CreateMaskTexture()
        return newRegion({ parent = self, kind = "MaskTexture" })
    end
    function Region:CreateTexture()
        return newRegion({ parent = self, kind = "Texture" })
    end
    -- A template brings a font; without one the text needs SetFont before SetText.
    function Region:CreateFontString(_, _, template)
        return newRegion({ parent = self, kind = "FontString", font = template and { template } })
    end
    function Region:CreateAnimationGroup()
        return newRegion()
    end
    function Region:CreateAnimation()
        return newRegion()
    end
    -- A button's textures and label, made on first ask, as AceGUI's widgets style them.
    for _, getter in ipairs({
        "GetNormalTexture",
        "GetPushedTexture",
        "GetHighlightTexture",
        "GetDisabledTexture",
        "GetCheckedTexture",
        "GetFontString",
    }) do
        Region[getter] = function(self)
            local key = "_" .. getter
            if not rawget(self, key) then rawset(self, key, newRegion()) end
            return rawget(self, key)
        end
    end

    -- What a template makes beside the frame, as globals.
    local TEMPLATE_PARTS = {
        UIDropDownMenuTemplate = { "Left", "Middle", "Right", "Button", "Text" },
        UIPanelScrollFrameTemplate = { "ScrollBar" },
    }
    function CreateFrame(kind, name, parent, template)
        local frame = newRegion({ kind = kind, name = name, parent = parent, template = template })
        client.frames[#client.frames + 1] = frame
        if name then _G[name] = frame end
        for _, suffix in ipairs(name and TEMPLATE_PARTS[template] or {}) do
            _G[name .. suffix] = newRegion({ name = name .. suffix, parent = frame })
        end
        return frame
    end
    Minimap = newRegion({ name = "Minimap" })
    UIParent = newRegion({ name = "UIParent", width = 1920, height = 1080 })
    WorldFrame = newRegion()
    GameTooltip = newRegion({ name = "GameTooltip", shown = false })

    -- Global strings and constants the Ace3 GUI reads.
    FONT_COLOR_CODE_CLOSE, NORMAL_FONT_COLOR_CODE = "|r", "|cffffd200"
    NORMAL_FONT_COLOR = { r = 1, g = 0.82, b = 0 }
    STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
    ACCEPT, CANCEL, CLOSE, OKAY, NOT_BOUND, YES, NO = "Accept", "Cancel", "Close", "Okay", "Not Bound", "Yes", "No"

    -- The settings window: every page added, by ID; client.pageNames in the order they came.
    client.categories, client.pageNames = {}, {}
    local nextID = 1
    local function newCategory(frame, name, parent)
        local category = { frame = frame, name = name, parent = parent, ID = nextID }
        nextID = nextID + 1
        function category:GetID()
            return self.ID
        end
        return category
    end
    Settings = {
        RegisterCanvasLayoutCategory = newCategory,
        RegisterCanvasLayoutSubcategory = function(parent, frame, name)
            local category = newCategory(frame, name, parent)
            client.categories[category.ID] = category
            client.pageNames[#client.pageNames + 1] = name
            return category
        end,
        RegisterAddOnCategory = function(category)
            client.categories[category.ID] = category
            client.pageNames[#client.pageNames + 1] = category.name
        end,
        GetCategory = function(id)
            return client.categories[id]
        end,
        OpenToCategory = noop,
    }

    -- client.timers: pending C_Timer callbacks; client:advance runs the ones that come due.
    client.timers = {}
    C_Timer = {
        After = function(seconds, callback)
            client.timers[#client.timers + 1] = { at = client.time + seconds, callback = callback }
        end,
        NewTicker = function(seconds, callback)
            local timer = { at = client.time + seconds, callback = callback, every = seconds }
            client.timers[#client.timers + 1] = timer
            function timer:Cancel()
                self.cancelled = true
            end
            return timer
        end,
    }

    -- client.printed: every chat line, whether through print or the default chat frame.
    DEFAULT_CHAT_FRAME = newRegion()
    function DEFAULT_CHAT_FRAME:AddMessage(text)
        client.printed[#client.printed + 1] = text
    end
    function print(...)
        client.printed[#client.printed + 1] = table.concat({ tostringall(...) }, " ")
    end

    C_AddOns = {
        GetAddOnMetadata = function(name, key)
            if name == addonName then return toc.metadata[key] end
            return key == "Title" and opts.addons and opts.addons[name] or nil
        end,
        IsAddOnLoaded = function(name)
            local loaded = opts.addons ~= nil and opts.addons[name] ~= nil
            return loaded, loaded
        end,
    }

    SlashCmdList = {}
    hash_SlashCmdList = {}
    _G[addonName .. "DB"] = opts.saved
    UISpecialFrames = {}

    -- The libraries keep themselves in globals; a fresh client starts without any.
    LibStub = nil
    local ns = {}
    for _, file in ipairs(toc.files) do
        Chunk(file, opts.dev == true)(addonName, ns)
    end
    -- client.Addon: the addon object, which is also the namespace the client hands its files.
    client.Addon = ns

    ---Delivers an event to every frame registered for it.
    function client:fire(event, ...)
        for _, frame in ipairs(self.frames) do
            if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end
        end
        return self
    end

    ---Moves the clock on in steps of a tenth of a second: each step runs the timers that came due (a
    ---timer set by another one too) and draws a frame, so every shown frame's OnUpdate runs.
    function client:advance(seconds)
        local till = self.time + seconds
        while self.time < till - 0.001 do
            self.time = math.min(till, self.time + 0.1)
            local due = {}
            for i = #self.timers, 1, -1 do
                local timer = self.timers[i]
                if timer.cancelled then
                    table.remove(self.timers, i)
                elseif timer.at <= self.time + 0.001 then
                    table.insert(due, 1, timer)
                    if timer.every then
                        timer.at = timer.at + timer.every
                    else
                        table.remove(self.timers, i)
                    end
                end
            end
            for _, timer in ipairs(due) do
                timer.callback()
            end
            for _, frame in ipairs(self.frames) do
                local onUpdate = frame.scripts.OnUpdate
                if frame.shown and onUpdate then onUpdate(frame, 0.1) end
            end
        end
        return self
    end

    ---What the client does at login: ADDON_LOADED, PLAYER_LOGIN, then the loading screen ends.
    function client:login()
        self:fire("ADDON_LOADED", "SomeOtherAddon")
        self:fire("ADDON_LOADED", addonName)
        self.loggedIn = true
        self:fire("PLAYER_LOGIN")
        self:fire("PLAYER_ENTERING_WORLD", true, false)
        return self:advance(1)
    end

    function client:logout()
        return self:fire("PLAYER_LOGOUT")
    end

    ---Runs a line of the addon's slash command the way the chat box does; `command` picks another
    ---of its commands (the alias), the addon's own name by default.
    function client:slash(message, command)
        SlashCmdList["ACECONSOLE_" .. (command or addonName):upper()](message)
        return self:advance(0.5)
    end

    function client:printedContains(text)
        for _, line in ipairs(self.printed) do
            if line:find(text, 1, true) then return true end
        end
        return false
    end

    return client
end

function Saved()
    return _G[TOC_SAVED]
end
