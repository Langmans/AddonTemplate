---@meta
-- WoWUnit (github.com/Jaliborc/WoWUnit), the addon the in-game tests run in: only what
-- InGame/Tests.lua uses.

---A group of tests: each function set on it is a test.
---@class WoWUnitGroup: { [string]: fun(self: WoWUnitGroup) }

---@alias WoWUnitValue string|number|boolean|table|function|nil

---@class WoWUnitLibrary
---@overload fun(name: string, ...: string): WoWUnitGroup
---@field AreEqual fun(expected: WoWUnitValue, actual: WoWUnitValue)
---@field IsTrue fun(value: WoWUnitValue)
---@field IsFalse fun(value: WoWUnitValue)
---@field Exists fun(value: WoWUnitValue)

---@type WoWUnitLibrary?
WoWUnit = nil
