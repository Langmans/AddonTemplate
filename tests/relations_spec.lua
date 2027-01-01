-- CurseForge lists the libraries a file has in it. The packager knows the project of a library that comes from
-- CurseForge; one from GitHub needs its slug in .pkgmeta: a curse-slug of its own, or for Ace3, which is an external
-- per part, a line under embedded-libraries. Our own libraries are not on CurseForge.

local sh = require("tests.sh")

-- Not on CurseForge. Its libserialize is another library, by another maker.
local NOT_THERE = { ["https://github.com/rossnichols/LibSerialize.git"] = true }

describe("the libraries on CurseForge", function()
    local pkgmeta = sh.read(".pkgmeta")

    it("have their slug in .pkgmeta when they come from someone else's GitHub", function()
        for _, external in ipairs(require("tests.libs").readExternals(pkgmeta)) do
            local owner, repo = external.url:match("^https://github%.com/([^/]+)/(.-)%.git$")
            if repo == "Ace3" then
                assert.is_truthy(pkgmeta:find("\nembedded%-libraries:\r?\n  %- ace3\r?\n"), "ace3")
            elseif owner and owner ~= "Langmans" and not NOT_THERE[external.url] then
                assert.is_truthy(external["curse-slug"], external.dir .. " has no curse-slug")
            end
        end
    end)
end)
