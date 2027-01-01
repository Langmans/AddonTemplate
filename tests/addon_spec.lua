-- The command-line tool that makes a new addon from this template and adds libraries to an addon
-- (tests/addon.lua). It stays in the template: a new addon gets neither it nor this spec.

local tool = require("tests.addon")
local libs = require("tests.libs")
local licenses = require("tools.licenses.write")
local sh = require("tests.sh")
local lfs = require("lfs")

local OUT = "coverage/addon-tool"

---Every file under dir, relative to it.
---@param dir string
---@param prefix string?
---@param found string[]?
---@return string[]
local function walk(dir, prefix, found)
    found = found or {}
    for _, name in ipairs(sh.list(dir)) do
        local path = (prefix and prefix .. "/" or "") .. name
        if lfs.attributes(dir .. "/" .. name, "mode") == "directory" then
            walk(dir .. "/" .. name, path, found)
        else
            found[#found + 1] = path
        end
    end
    return found
end

---Makes an addon into OUT without git, GitHub or fetching libraries.
---@param name string
---@param opts table?
---@return string dir
local function make(name, opts)
    sh.rmtree(OUT)
    opts = opts or {}
    opts.into, opts.git, opts.fetch = OUT, false, false
    tool.new(name, opts)
    return OUT .. "/" .. name
end

describe("the addon tool's arguments", function()
    it("split into the command, the words and the --options", function()
        local command, words, opts =
            tool.parseArgs({ "new", "Spoilsight", "--clients", "forever", "--libs", "ldb,dbicon", "--github" })
        assert.are.equal("new", command)
        assert.are.same({ "Spoilsight" }, words)
        assert.are.same({ clients = "forever", libs = "ldb,dbicon", github = true }, opts)
    end)

    it("give a short alias from the name: its capitals, else its first three letters", function()
        assert.are.equal("fcv", tool.defaultAlias("FishCatchVisualizer"))
        assert.are.equal("spo", tool.defaultAlias("Spoilsight"))
    end)
end)

describe("the libraries", function()
    it("come with the ones they need first, each once", function()
        assert.are.same({ "ldb", "dbicon" }, tool.resolveLibs({ "dbicon", "ldb" }))
    end)

    it("all have a known license", function()
        local have = {}
        for _, lib in pairs(tool.LIBS) do
            have[lib.dir] = true
        end
        local _, texts = licenses.rows(have, function()
            return ""
        end)
        for _, file in ipairs(texts) do
            assert.is_true(sh.exists("tools/licenses/" .. file), file)
        end
        assert.has_error(function()
            licenses.rows({ LibNope = true }, tostring)
        end, "LibNope is not in tools/licenses/catalog.lua")
    end)

    it("refuse a name the list does not have", function()
        assert.has_error(function()
            tool.resolveLibs({ "nope" })
        end, "unknown library: nope (see `addon.lua libs`)")
    end)

    it("go at the end of the .pkgmeta externals, where the packager and tests/libs.lua find them", function()
        local before = sh.read(".pkgmeta")
        local after = tool.addExternal(before, "dbicon")
        local externals = libs.readExternals(after)
        local last = externals[#externals]
        assert.are.equal("Libs/LibDBIcon-1.0", last.dir)
        assert.are.equal(tool.LIBS.dbicon.tag, last.tag)
        assert.are.equal("svn", last.type)
        assert.are.equal(#libs.readExternals(before) + 1, #externals)
        -- What follows the externals stays where it was.
        assert.are.equal(before:match("\nmanual%-changelog:.*$"), after:match("\nmanual%-changelog:.*$"))
    end)

    it("from someone else's GitHub have their CurseForge slug, which .pkgmeta gets", function()
        for key, lib in pairs(tool.LIBS) do
            local owner = lib.url and lib.url:match("^https://github%.com/([^/]+)")
            if owner and owner ~= "Langmans" then assert.is_truthy(lib.slug, key) end
        end
        local externals = libs.readExternals(tool.addExternal(sh.read(".pkgmeta"), "krowi"))
        assert.are.equal("krowi-world-map-buttons", externals[#externals]["curse-slug"])
    end)

    it("load from embeds.xml, after the others", function()
        local xml = tool.addEmbed(sh.read("embeds.xml"), "ldb")
        assert.truthy(xml:find('    <Script file="Libs\\LibDataBroker-1.1\\LibDataBroker-1.1.lua"/>\n</Ui>', 1, true))
    end)

    it("that only one client has load from that client's .toc, after embeds.xml and LibStub", function()
        local toc = tool.addTocLib(sh.read("AddonTemplate_Camelot.toc"), "editmode")
        assert.truthy(toc:find("\nembeds.xml\nLibs\\LibEditMode\\embed.xml\n", 1, true))
    end)
end)

describe("a new addon", function()
    after_each(function()
        sh.rmtree(OUT)
    end)

    it("is the template under its own name, without the template's own tool and work", function()
        local dir = make("Spoil", { alias = "sp", notes = "Shows a boss's loot." })
        local files = walk(dir)
        assert.truthy(sh.exists(dir .. "/Spoil_Camelot.toc"))
        assert.truthy(sh.exists(dir .. "/Spoil_Vanilla.toc"))
        for _, file in ipairs(files) do
            assert.is_nil(file:match("^Libs/") or file:match("^%.git/") or file:match("^coverage/"), file)
            if file ~= ".github/workflows/alpha.yml" then
                assert.is_nil(sh.read(dir .. "/" .. file):find("AddonTemplate", 1, true), file)
            end
        end
        local alpha = sh.read(dir .. "/.github/workflows/alpha.yml")
        assert.truthy(alpha:find("uses: Langmans/AddonTemplate/.github/workflows/alpha-build.yml@main", 1, true))
        assert.is_false(sh.exists(dir .. "/.github/workflows/alpha-build.yml"))
        assert.is_false(sh.exists(dir .. "/tests/addon.lua"))
        assert.is_false(sh.exists(dir .. "/tests/addon_spec.lua"))
        assert.is_false(sh.exists(dir .. "/AddonTemplate_Camelot.toc"))
    end)

    it("has its name, alias and description where the template has its own", function()
        local dir = make("Spoil", { alias = "sp", notes = "Shows a boss's loot." })
        local toc = sh.read(dir .. "/Spoil_Camelot.toc")
        assert.truthy(toc:find("## Title: Spoil\n", 1, true))
        assert.truthy(toc:find("## Notes: Shows a boss's loot.\n", 1, true))
        assert.truthy(toc:find("## SavedVariables: SpoilDB\n", 1, true))
        assert.truthy(sh.read(dir .. "/Core/Addon.lua"):find('Addon.SLASH_ALIAS = "sp"', 1, true))
        assert.truthy(sh.read(dir .. "/.wowluarc.json"):find('"SpoilDB"', 1, true))
        assert.truthy(sh.read(dir .. "/README.md"):find("^# Spoil\n"))
    end)

    it("has a .toc only for the clients asked for, and the in-game checks for each", function()
        local dir = make("Spoil", { clients = "forever" })
        assert.truthy(sh.exists(dir .. "/Spoil_Camelot.toc"))
        assert.is_false(sh.exists(dir .. "/Spoil_Vanilla.toc"))
        assert.truthy(sh.exists(dir .. "/tasks/01-todo/01-ingame-forever.md"))
        assert.is_false(sh.exists(dir .. "/tasks/01-todo/02-ingame-era.md"))
        assert.is_nil(sh.read(dir .. "/README.md"):find("Classic Era", 1, true))
    end)

    it("refuses a client it does not know, and a name the game cannot load", function()
        assert.has_error(function()
            make("Spoil", { clients = "retail" })
        end, "unknown client: retail (forever, era)")
        for _, bad in ipairs({ "1 Spoil", "Spoil-Sight" }) do
            assert.has_error(function()
                make(bad)
            end, "an addon name starts with a letter and has only letters, digits and _")
        end
    end)

    it("refuses to start anywhere but the template's folder, and GitHub without git", function()
        local lfs = require("lfs")
        local here = lfs.currentdir()
        lfs.chdir("tests")
        local ok, err = pcall(tool.new, "Spoil", { into = "../" .. OUT, git = false, fetch = false })
        lfs.chdir(here)
        assert.is_false(ok)
        assert.are.equal("run this from the template's folder", err)
        assert.has_error(function()
            tool.new("Spoil", { into = OUT, git = false, github = true, fetch = false })
        end, "--github needs git")
        assert.is_false(sh.exists(OUT .. "/Spoil"))
    end)

    it("is linted only for the clients it has", function()
        local dir = make("Spoil", { clients = "forever" })
        assert.truthy(sh.read(dir .. "/.wowluarc.json"):find('"flavors": ["forever"]', 1, true))
    end)

    it("has the libraries asked for, and the addons it needs in its .toc files", function()
        local dir = make("Spoil", { libs = "dbicon,editmode", deps = "ElvUI", optdeps = "AtlasLootClassic" })
        local names = {}
        for _, ext in ipairs(libs.readExternals(sh.read(dir .. "/.pkgmeta"))) do
            names[#names + 1] = ext.dir
        end
        assert.are.same(
            { "Libs/LibDataBroker-1.1", "Libs/LibDBIcon-1.0", "Libs/LibEditMode" },
            { names[#names - 2], names[#names - 1], names[#names] }
        )
        local embeds = sh.read(dir .. "/embeds.xml")
        assert.truthy(embeds:find("LibDBIcon-1.0", 1, true))
        assert.is_nil(embeds:find("LibEditMode", 1, true))
        local forever, era = sh.read(dir .. "/Spoil_Camelot.toc"), sh.read(dir .. "/Spoil_Vanilla.toc")
        assert.truthy(forever:find("Libs\\LibEditMode\\embed.xml", 1, true))
        assert.is_nil(era:find("LibEditMode", 1, true))
        assert.truthy(forever:find("## RequiredDeps: ElvUI\n", 1, true))
        assert.truthy(era:find("## OptionalDeps: Ace3, LibStub, WoWUnit, _DebugLog, AtlasLootClassic\n", 1, true))
    end)

    it("refuses a folder that is already there", function()
        make("Spoil")
        assert.has_error(function()
            tool.new("Spoil", { into = OUT, git = false, fetch = false })
        end, OUT .. "/Spoil is already there")
    end)
end)

describe("a library added to an addon", function()
    after_each(function()
        sh.rmtree(OUT)
    end)

    it("goes in once, with the ones it needs", function()
        local dir = make("Spoil", { libs = "ldb" })
        tool.addLibs(dir, { "dbicon", "ldb" }, { fetch = false })
        local count = 0
        for _, ext in ipairs(libs.readExternals(sh.read(dir .. "/.pkgmeta"))) do
            if ext.dir == "Libs/LibDataBroker-1.1" then count = count + 1 end
        end
        assert.are.equal(1, count)
        assert.truthy(sh.read(dir .. "/embeds.xml"):find("LibDBIcon-1.0", 1, true))
    end)

    it("is named in Licenses/README.md with its license, and its text goes along", function()
        local dir = make("Spoil", { libs = "ldb" })
        sh.write(dir .. "/Licenses/README.md", sh.read(dir .. "/Licenses/README.md") .. "\nThe sounds are ours.\n")
        tool.addLibs(dir, { "sharedmedia", "editmode" }, { fetch = false })
        local text = sh.read(dir .. "/Licenses/README.md")
        assert.truthy(text:find("[LibSharedMedia-3.0](", 1, true))
        assert.truthy(text:find("LibEditMode) (Forever only) |", 1, true))
        assert.truthy(text:find("|\n\nThe sounds are ours.\n$"))
        assert.truthy(sh.exists(dir .. "/Licenses/LGPL-2.1.txt"))
        assert.truthy(sh.exists(dir .. "/Licenses/Ace3.txt"))
        assert.is_false(sh.exists(dir .. "/Licenses/LibAboutPanel-2.0.txt"))
    end)

    it("stands under the license the addon itself has", function()
        local dir = make("Spoil", { libs = "ldb" })
        assert.truthy(sh.read(dir .. "/Licenses/README.md"):find("the [MIT license](../LICENSE)", 1, true))
        sh.write(dir .. "/LICENSE", "    GNU GENERAL PUBLIC LICENSE\n    Version 3, 29 June 2007\n")
        licenses.write(dir)
        assert.truthy(sh.read(dir .. "/Licenses/README.md"):find("the [GPL 3.0 or later](../LICENSE)", 1, true))
        sh.write(dir .. "/LICENSE", "Something else\n")
        assert.has_error(function()
            licenses.write(dir)
        end, dir .. "/LICENSE is neither MIT nor GPL 3.0")
    end)

    it("is left out when it works only on a client the addon has no .toc for", function()
        local dir = make("Spoil", { clients = "era", libs = "specialization" })
        assert.is_nil(sh.read(dir .. "/.pkgmeta"):find("LibSpecialization", 1, true))
    end)

    it("of Ace3 needs Ace3 in the .pkgmeta", function()
        assert.has_error(function()
            tool.addExternal("externals:\n", "comm")
        end, "comm comes with Ace3: .pkgmeta needs Libs/AceAddon-3.0 first")
    end)
end)
