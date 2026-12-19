-- The development screenshots (Core\Dev.lua), only in a copy straight from the repository.

---The development box of the options, as AceConfig gets it.
---@return table
local function devOptions()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.general.args.dev
end

---A logged-in repository copy with the dev screenshots switched on.
---@return table
local function devClient()
    local client = NewClient({ dev = true }):login()
    devOptions().args.on.set({}, true)
    return client
end

---Opens the options window, or closes it, through the slash command.
---@param client table
local function toggle(client)
    client:slash("options")
end

describe("the dev screenshots", function()
    it("are switched off at first", function()
        local client = NewClient({ dev = true }):login()
        assert.is_false(devOptions().args.on.get())
        toggle(client)
        client:advance(1)
        assert.are.equal(0, client.screenshots)
    end)

    it("say the kind in grey, then take one screenshot a moment later", function()
        local client = devClient()
        client.Addon:OpenOptions()
        assert.is_true(client:printedContains("|cff888888[" .. TOC_NAME .. " dev] options window|r"))
        assert.are.equal(0, client.screenshots)
        client:advance(0.5)
        assert.are.equal(1, client.screenshots)
    end)

    it("take each kind once, until forgotten", function()
        local client = devClient()
        toggle(client)
        toggle(client)
        client:advance(3)
        toggle(client)
        toggle(client)
        assert.are.equal(1, client.screenshots)
        devOptions().args.forget.func()
        toggle(client)
        client:advance(1)
        assert.are.equal(2, client.screenshots)
    end)

    it("wait two seconds between screenshots: a kind too soon is taken the next time", function()
        local client = devClient()
        toggle(client)
        toggle(client)
        devOptions().args.forget.func()
        toggle(client)
        toggle(client)
        assert.are.equal(1, client.screenshots)
        client:advance(2)
        toggle(client)
        client:advance(0.5)
        assert.are.equal(2, client.screenshots)
    end)

    it("are not in a release", function()
        local client = NewClient():login()
        assert.is_nil(client.Addon.DevOptions)
    end)
end)
