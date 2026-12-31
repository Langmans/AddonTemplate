-- Which embedded libraries have a newer release (tools/libraries/outdated.lua). It stays in the
-- template, as the tool does.

local outdated = require("tools.libraries.outdated")

local URL = "https://github.com/p3lim-wow/LibEditMode.git"
local PKGMETA = [[
externals:
  # The queue; the tag is its MINOR.
  Libs/LibCheers-1.0:
    url: https://github.com/Langmans/LibCheers-1.0.git
    tag: 3
  # Blizzard's Edit Mode, the commit of its tag 9.
  Libs/LibEditMode:
    url: https://github.com/p3lim-wow/LibEditMode.git
    commit: aaa
  # Ace3, 3 parts.
  Libs/AceAddon-3.0:
    url: https://github.com/WoWUIDev/Ace3.git
    commit: aaa
    path: AceAddon-3.0
  Libs/AceDB-3.0:
    url: https://github.com/WoWUIDev/Ace3.git
    commit: aaa
    path: AceDB-3.0
]]

describe("the newest version of a library", function()
    ---@param pin table
    ---@param tags table<string, string>
    ---@return string? pin
    ---@return string? name
    local function newest(pin, tags)
        pin.url = pin.url or URL
        return outdated.newest(pin, { tags = tags, head = "head1234567" })
    end

    it("is the highest number, not the last in the alphabet", function()
        assert.are.equal(
            "v12.1.10",
            (newest({ tag = "v12.1.2" }, { ["v12.1.2"] = "a", ["v12.1.10"] = "b", ["v12.1.9"] = "c" }))
        )
        assert.are.equal(
            "v2026.12.31.2",
            (newest({ tag = "v2026.12.31" }, { ["v2026.12.31"] = "a", ["v2026.12.31.2"] = "b" }))
        )
    end)

    it("is one written as the one in use, so no beta or another way of numbering", function()
        assert.are.equal(
            "v12.1.2",
            (newest({ tag = "v12.1.1" }, { ["v12.1.2"] = "a", ["r123-release"] = "b", ["v13.0.0-beta"] = "c" }))
        )
    end)

    it("is a commit for a library pinned to one, with its tag as the name", function()
        local pin, name = newest({ commit = "aaa" }, { ["19"] = "aaa", ["20"] = "bbb" })
        assert.are.equal("bbb", pin)
        assert.are.equal("20", name)
    end)

    it("is the last commit for one that has no useful tags", function()
        local pin, name = newest({ url = "https://github.com/WoWUIDev/Ace3.git", commit = "aaa" }, { r1403 = "aaa" })
        assert.are.equal("head1234567", pin)
        assert.are.equal("head123", name)
    end)

    it("is never older than the one in use", function()
        assert.are.equal("3", (newest({ tag = "3" }, { ["1"] = "a", ["2"] = "b" })))
        assert.are.equal("zzz", (newest({ commit = "zzz" }, {})))
    end)
end)

describe("a commit", function()
    local OLD = {
        ["AceDB-3.0.lua"] = 'local ACEDB_MAJOR, ACEDB_MINOR = "AceDB-3.0", 39',
        ["widgets/CheckBox.lua"] = 'local Type, Version = "CheckBox", 26',
        ["LibEditMode.lua"] = "local MINOR = 19\nlib = LibStub:NewLibrary('LibEditMode', MINOR)",
        ["LibDataBroker.lua"] = 'local lib, oldminor = LibStub:NewLibrary("LibDataBroker-1.1", 4)',
        ["ChatThrottleLib.lua"] = "local CTL_VERSION = 32",
        -- A file of LibEditMode that only checks it belongs to the copy that was loaded.
        ["widgets/button.lua"] = "local MINOR = 19",
        ["LibDBIcon-1.0.lua"] = 'local DBICON10 = "LibDBIcon-1.0"\nlocal DBICON10_MINOR = 56\nLibStub:NewLibrary(DBICON10, DBICON10_MINOR)',
        ["LibStub.lua"] = 'local LIBSTUB_MAJOR, LIBSTUB_MINOR = "LibStub", 2  -- never an SVN revision',
    }

    ---The versions that went up, with some files another text.
    ---@param changes table<string, string>
    ---@return string[]?
    local function raised(changes)
        local new = setmetatable(changes, { __index = OLD })
        local files = {}
        for file in pairs(OLD) do
            files[file] = new[file]
        end
        return outdated.raised(outdated.minors(OLD), outdated.minors(files))
    end

    it("is only newer when a MINOR in its code went up, as LibStub goes by that", function()
        assert.are.same({}, raised({ ["AceDB-3.0.lua"] = OLD["AceDB-3.0.lua"] .. "\n-- a comment, 40" }))
        assert.are.same(
            { "AceDB-3.0 39 → 40" },
            raised({ ["AceDB-3.0.lua"] = 'local A_MAJOR, A_MINOR = "AceDB-3.0", 40' })
        )
    end)

    it("has MINORs written in every way our libraries do", function()
        assert.are.same(
            {
                "ChatThrottleLib 32 → 33",
                "CheckBox 26 → 27",
                "LibDBIcon-1.0 56 → 57",
                "LibDataBroker-1.1 4 → 5",
                "LibEditMode 19 → 20",
            },
            raised({
                ["widgets/CheckBox.lua"] = 'local Type, Version = "CheckBox", 27',
                ["LibEditMode.lua"] = "local MINOR = 20\nlib = LibStub:NewLibrary('LibEditMode', MINOR)",
                ["widgets/button.lua"] = "local MINOR = 20",
                ["LibDBIcon-1.0.lua"] = "local DBICON10_MINOR = 57\nLibStub:NewLibrary(DBICON10, DBICON10_MINOR)",
                ["LibDataBroker.lua"] = 'local lib, oldminor = LibStub:NewLibrary("LibDataBroker-1.1", 5)',
                ["ChatThrottleLib.lua"] = "local CTL_VERSION = 33",
            })
        )
    end)

    it("is newer with a part that was not there, and unknown without any MINOR", function()
        assert.are.same(
            { "AceNew-3.0 1" },
            outdated.raised({ ["AceDB-3.0"] = 39 }, { ["AceDB-3.0"] = 39, ["AceNew-3.0"] = 1 })
        )
        assert.is_nil(outdated.raised({}, {}))
    end)
end)

describe("a library's new version", function()
    it("goes in the entry of that library alone, and in what is said above it", function()
        local text, count = outdated.replace(PKGMETA, URL, "aaa", "bbb", "9", "20")
        assert.are.equal(1, count)
        assert.truthy(text:find("commit of its tag 20.\n", 1, true))
        assert.truthy(text:find("LibEditMode.git\n    commit: bbb\n", 1, true))
        assert.truthy(text:find("Ace3.git\n    commit: aaa\n", 1, true))
    end)

    it("goes in every part of Ace3", function()
        local text, count = outdated.replace(PKGMETA, "https://github.com/WoWUIDev/Ace3.git", "aaa", "ccc")
        assert.are.equal(2, count)
        assert.is_nil(text:find("Ace3.git\n    commit: aaa", 1, true))
        assert.truthy(text:find("# Ace3, 3 parts.", 1, true))
    end)

    it("goes in the template's own list as well", function()
        local lua = '    note = "Edit Mode; tag 9.",\n    url = "' .. URL .. '",\n    commit = "aaa",\n'
        assert.are.equal(
            '    note = "Edit Mode; tag 20.",\n    url = "' .. URL .. '",\n    commit = "bbb",\n',
            (outdated.replace(lua, URL, "aaa", "bbb", "9", "20"))
        )
    end)

    it("keeps the way lines end", function()
        local text = outdated.replace((PKGMETA:gsub("\n", "\r\n")), URL, "aaa", "bbb", "9", "20")
        assert.are.equal(select(2, text:gsub("\n", "")), select(2, text:gsub("\r\n", "")))
    end)
end)

describe("the report", function()
    it("has a row per library with the addons behind, and nothing when all are up to date", function()
        assert.are.equal("", outdated.report({}))
        local text = outdated.report({
            { addon = "Wallop", url = URL, old = "aaa", new = "bbb", oldName = "19", newName = "20" },
            { addon = "Soakbar", url = URL, old = "aaa", new = "bbb", oldName = "19", newName = "20" },
        })
        assert.truthy(
            text:find(
                "| LibEditMode | 19 → [20](https://github.com/p3lim-wow/LibEditMode/compare/aaa...bbb) | Soakbar, Wallop |",
                1,
                true
            )
        )
    end)

    it("leaves out a version whose name could be more than a version", function()
        assert.is_true(outdated
            .report({
                {
                    addon = "Wallop",
                    url = URL,
                    old = "aaa",
                    new = "bbb",
                    oldName = "19",
                    newName = "20",
                    minors = { "LibEditMode 19 → 20" },
                },
            })
            :find("compare/aaa...bbb): LibEditMode 19 → 20 | Wallop |", 1, true) ~= nil)
        assert.is_false(outdated.isVersion("1.0|<b>"))
        assert.is_true(outdated.isVersion("v2026.12.31.2"))
    end)
end)
