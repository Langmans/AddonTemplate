local addonName, ns = ...

-- The addon object and its saved data. The addon object is the namespace the client hands every
-- file (`Addon`), and other addons reach it through AceAddon. Every name the game and other addons
-- see is made from the folder's name, NAME (README > Renaming).

---@type Addon
local Addon = LibStub("AceAddon-3.0"):NewAddon(ns, addonName, "AceConsole-3.0", "AceEvent-3.0")
Addon.L = LibStub("AceLocale-3.0"):GetLocale(addonName)

-- The folder's name; the slash command is NAME in lower case, plus SLASH_ALIAS.
Addon.NAME = addonName
Addon.SLASH_ALIAS = "tpl"

-- Classic Era; else WoW: Forever.
Addon.isEra = WOW_PROJECT_ID == WOW_PROJECT_CLASSIC

---A global name of the addon's own (a frame's, the saved variables'), NAME first.
---@param suffix string
---@return string
function Addon.Global(suffix)
    return addonName .. suffix
end

-- The saved data: the settings per profile, what is the same for every character in global.
local DEFAULTS = {
    profile = {},
    global = {},
}

function Addon:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New(Addon.Global("DB"), DEFAULTS, true) --[[@as AddonDB]]
    self:SetupCommands()
    self:SetupOptions()
end
