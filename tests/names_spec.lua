-- Every name the game and other addons see is made from the addon's folder name, so a rename is the
-- folder and the .toc files (README > Renaming). Loaded here as "Tester" to prove it.

---A logged-in client whose folder is called Tester.
---@return table
local function tester()
    return NewClient({ addonName = "Tester" }):login()
end

describe("the addon's names", function()
    it("start from the folder's name", function()
        local client = tester()
        assert.are.same({}, client.errors)
        local addon = client.Addon
        assert.are.equal("Tester", addon.NAME)
        assert.are.equal(addon, LibStub("AceAddon-3.0"):GetAddon("Tester"))
        assert.are.equal("TesterSomething", addon.Global("Something"))
    end)

    it("name the saved data and the options page", function()
        local client = tester()
        assert.is_table(_G.TesterDB)
        assert.are.equal("Tester", client.pageNames[1])
    end)

    it("answer to the slash command by the folder's name and to its short alias", function()
        local client = tester()
        local dialog = LibStub("AceConfigDialog-3.0")
        client:slash("options")
        assert.is_table(dialog.OpenFrames.Tester)
        client:slash("options", client.Addon.SLASH_ALIAS)
        assert.is_nil(dialog.OpenFrames.Tester)
    end)
end)

describe("the names that cannot be made from the folder", function()
    it("match it in the .toc files: the saved data", function()
        local name = NewClient():login().Addon.NAME
        assert.are.equal(TOC_NAME, name)
        for _, toc in pairs(TOCS) do
            assert.are.equal(name .. "DB", toc.metadata.SavedVariables)
        end
    end)
end)

describe("the .toc files", function()
    it("say in which group of the game's AddOns list the addon goes", function()
        for client, toc in pairs(TOCS) do
            assert.is_truthy(toc.metadata.Category or toc.metadata["Category-enUS"], client)
        end
    end)
end)
