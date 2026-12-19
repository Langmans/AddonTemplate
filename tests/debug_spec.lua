-- The log for _DebugLog (Core\Debug.lua).

describe("the debug log", function()
    after_each(function()
        _G.DLAPI = nil
    end)

    it("writes nothing without _DebugLog", function()
        _G.DLAPI = nil
        local client = NewClient():login()
        client.Addon.Log("test", "nobody reads this")
        assert.are.same({}, client.errors)
    end)

    it("writes a line in a tab named after the addon, its category first and a | doubled", function()
        local lines = {}
        _G.DLAPI = {
            DebugLog = function(tab, pattern, text)
                lines[#lines + 1] = { tab, pattern:format(text) }
            end,
        }
        local client = NewClient():login()
        client.Addon.Log("test", "a|b")
        client.Addon.Log("test", "tried", "no target")
        assert.are.same({
            { TOC_NAME, "test~a||b" },
            { TOC_NAME, "WARN~test~no target: tried" },
        }, lines)
    end)
end)
