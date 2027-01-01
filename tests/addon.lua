-- Makes a new addon from this template, and adds libraries to an addon. Run from the template's
-- folder with any Lua 5.1 that has LuaFileSystem (the .lua\bin\lua.exe of any addon here):
--
--   lua tests/addon.lua new <Name> [--clients forever,era] [--alias x] [--notes "..."]
--                       [--libs ldb,dbicon] [--deps ElvUI] [--optdeps AtlasLootClassic]
--                       [--into ..] [--github] [--no-git] [--no-fetch]
--   lua tests/addon.lua lib <addon folder> <library>...    adds libraries to an addon
--   lua tests/addon.lua libs                                the libraries it knows
--
-- Only the template has this file: a new addon gets everything else but it and its spec.

package.path = "./?.lua;" .. package.path
local lfs = require("lfs")
local sh = require("tests.sh")
local libs = require("tests.libs")
local licenses = require("tools.licenses.write")

local M = {}

local TEMPLATE = "AddonTemplate"

-- The clients: the .toc's name ending, its interface number, the README badge, the game folder,
-- WoW Lua LS's name for it, and its number among the in-game check files.
M.CLIENTS = {
    forever = {
        suffix = "_Camelot.toc",
        interface = "16001",
        label = "Forever",
        folder = "_forever_",
        flavor = "forever",
        n = 1,
    },
    era = {
        suffix = "_Vanilla.toc",
        interface = "11509",
        label = "Classic Era",
        folder = "_classic_era_",
        flavor = "classic_era",
        n = 2,
    },
}

-- The libraries the addons here use, pinned as they pin them. embed: the tag and the file inside
-- the library's folder that loads it; client: the one client it works on (it then loads from that
-- client's .toc instead of embeds.xml); slug: its project on CurseForge, for one from GitHub;
-- needs: libraries it needs loaded first; ace: a part of Ace3,
-- at the commit the rest of Ace3 is.
M.LIBS = {
    comm = {
        dir = "AceComm-3.0",
        note = "Messages to other players, and ChatThrottleLib to send them without being disconnected.",
        ace = true,
        path = "AceComm-3.0",
        embed = { "Include", "AceComm-3.0.xml" },
    },
    ldb = {
        dir = "LibDataBroker-1.1",
        note = "The data broker standard (Titan Panel, ChocolateBar, ElvUI datatexts read it); its last commit, it has no release tags.",
        url = "https://github.com/tekkub/libdatabroker-1-1.git",
        commit = "1a63ede0248c11aa1ee415187c1f9c9489ce3e02",
        slug = "libdatabroker-1-1",
        embed = { "Script", "LibDataBroker-1.1.lua" },
    },
    dbicon = {
        dir = "LibDBIcon-1.0",
        note = "The minimap button for a data broker object; only in CurseForge's svn, pinned to a tag.",
        url = "https://repos.curseforge.com/wow/libdbicon-1-0/trunk/LibDBIcon-1.0",
        tag = "v12.1.2",
        type = "svn",
        embed = { "Include", "lib.xml" },
        needs = { "ldb" },
    },
    sharedmedia = {
        dir = "LibSharedMedia-3.0",
        note = "The fonts, bars and sounds other addons share (ElvUI, SharedMedia); only in CurseForge's svn.",
        url = "https://repos.curseforge.com/wow/libsharedmedia-3-0/trunk/LibSharedMedia-3.0",
        tag = "v12.1.5",
        type = "svn",
        embed = { "Include", "lib.xml" },
    },
    pick = {
        dir = "LibTakeYourPick-1.0",
        note = "Dropdowns for its sounds, fonts and textures; our own library; the tag is its MINOR.",
        url = "https://github.com/Langmans/LibTakeYourPick-1.0.git",
        tag = "5",
        embed = { "Include", "lib.xml" },
        needs = { "sharedmedia" },
    },
    sink = {
        dir = "LibSink-2.0",
        note = "Where a message goes (chat, raid warning, scrolling combat text); only in CurseForge's svn.",
        url = "https://repos.curseforge.com/wow/libsink-2-0/trunk/LibSink-2.0",
        tag = "v12.1.2",
        type = "svn",
        embed = { "Include", "lib.xml" },
    },
    aboutpanel = {
        dir = "LibAboutPanel-2.0",
        note = "The About page, from the .toc's fields; the commit of its tag 1.0.93.",
        url = "https://github.com/Myrroddin/libaboutpanel-2.0.git",
        commit = "d5fcd19c99cb6c6bd1c68d0252014743be4f7861",
        path = "LibAboutPanel-2.0",
        slug = "libaboutpanel-2-0",
        embed = { "Include", "lib.xml" },
    },
    buttonglow = {
        dir = "LibButtonGlow-1.0",
        note = "The glow around an action button.",
        url = "https://repos.wowace.com/wow/libbuttonglow-1-0",
        commit = "59e89a8f7290091b1013c7c78121110b65d86865",
        embed = { "Script", "LibButtonGlow-1.0.lua" },
    },
    durability = {
        dir = "LibDurability",
        note = "How whole the group's gear is; only in CurseForge's svn, pinned to a tag.",
        url = "https://repos.wowace.com/wow/libdurability/trunk/LibDurability",
        tag = "v12.1.1",
        type = "svn",
        embed = { "Script", "LibDurability.lua" },
    },
    specialization = {
        dir = "LibSpecialization",
        note = "The group's specializations.",
        url = "https://github.com/BigWigsMods/LibSpecialization.git",
        commit = "cb0fbc331b2ad63bc117228ac522ec984f9db0e1",
        path = "LibSpecialization",
        slug = "libspecialization",
        embed = { "Script", "LibSpecialization.lua" },
        client = "forever",
    },
    editmode = {
        dir = "LibEditMode",
        note = "Frames placed, sized and faded in Blizzard's Edit Mode, per layout; the commit of its tag 20.",
        url = "https://github.com/p3lim-wow/LibEditMode.git",
        commit = "07a2532a1d1c861f6439a2df2847a642c78aaa53",
        slug = "libeditmode",
        embed = { "Include", "embed.xml" },
        client = "forever",
    },
    krowi = {
        dir = "Krowi_WorldMapButtons",
        note = "A button in the world map's row of buttons; BSD-3-Clause, the commit of its tag 1.4.12.",
        url = "https://github.com/TheKrowi/Krowi_WorldMapButtons.git",
        commit = "8c6eee65fecf8d3a70423993a16d538d0a3dcb0a",
        slug = "krowi-world-map-buttons",
        embed = { "Include", "Krowi_WorldMapButtons.xml" },
    },
    cheers = {
        dir = "LibCheers-1.0",
        note = "Toasts; our own library, the tag is its MINOR.",
        url = "https://github.com/Langmans/LibCheers-1.0.git",
        tag = "4",
        embed = { "Include", "lib.xml" },
    },
    gothere = {
        dir = "LibGoThere-1.0",
        note = "The way to an NPC through the player's route or waypoint addon; our own library, the tag is its MINOR.",
        url = "https://github.com/Langmans/LibGoThere-1.0.git",
        tag = "5",
        embed = { "Include", "lib.xml" },
    },
    showme = {
        dir = "LibShowMe-1.0",
        note = "Tours with an arrow, and guides to read; our own library, the tag is its MINOR.",
        url = "https://github.com/Langmans/LibShowMe-1.0.git",
        tag = "2",
        embed = { "Include", "lib.xml" },
    },
    putitthere = {
        dir = "LibPutItThere-1.0",
        note = "Frames moved with ElvUI, EllesmereUI, BlizzMove or Edit Mode; our own library, the tag is its MINOR.",
        url = "https://github.com/Langmans/LibPutItThere-1.0.git",
        tag = "3",
        embed = { "Include", "lib.xml" },
    },
    leaveitout = {
        dir = "LibLeaveItOut-1.0",
        note = "Buffs kept off ElvUI's aura bars; our own library, the tag is its MINOR.",
        url = "https://github.com/Langmans/LibLeaveItOut-1.0.git",
        tag = "1",
        client = "forever",
        embed = { "Include", "lib.xml" },
    },
    askaround = {
        dir = "LibAskAround-1.0",
        note = "Asks other addons a question, the first that knows counts, and the player can choose one; our own library, the tag is its MINOR.",
        url = "https://github.com/Langmans/LibAskAround-1.0.git",
        tag = "3",
        embed = { "Include", "lib.xml" },
    },
    macromanage = {
        dir = "LibMacroManage-1.0",
        note = "Macros for the action bar that stay up to date; its README has two things to mind (shared macros, disabled); our own library, the tag is its MINOR.",
        url = "https://github.com/Langmans/LibMacroManage-1.0.git",
        tag = "2",
        embed = { "Include", "lib.xml" },
    },
    oldschool = {
        dir = "LibOldSchool-1.0",
        note = "One set of colours for the spell schools; our own library, the tag is its MINOR.",
        url = "https://github.com/Langmans/LibOldSchool-1.0.git",
        tag = "1",
        embed = { "Include", "lib.xml" },
    },
    wasthatme = {
        dir = "LibWasThatMe-1.0",
        note = "Whether a hit was the player's own; our own library, the tag is its MINOR.",
        url = "https://github.com/Langmans/LibWasThatMe-1.0.git",
        tag = "3",
        client = "forever",
        embed = { "Include", "lib.xml" },
    },
    animate = {
        dir = "LibAnimate",
        note = "Keyframe animations, which LibComeAlive turns into the game's own; MIT.",
        url = "https://github.com/Xerrion/LibAnimate.git",
        tag = "3.6.2",
        slug = "libanimate",
        client = "forever",
        embed = { "Include", "lib.xml" },
    },
    comealive = {
        dir = "LibComeAlive-1.0",
        note = "Bars that live, and ways to come in; Slide needs two XML templates of the addon's own (its README, Embedding); our own library, the tag is its MINOR.",
        url = "https://github.com/Langmans/LibComeAlive-1.0.git",
        tag = "3",
        client = "forever",
        embed = { "Include", "lib.xml" },
        needs = { "animate" },
    },
    wellfed = {
        dir = "LibWellFed-1.0",
        note = "Flasks and food by buff; our own library, the tag is its MINOR.",
        url = "https://github.com/Langmans/LibWellFed-1.0.git",
        tag = "2",
        embed = { "Include", "lib.xml" },
    },
    pallypowersync = {
        dir = "LibPallyPowerSync-1.0",
        note = "PallyPower's messages, written, read and sent once; our own library, the tag is its MINOR.",
        url = "https://github.com/Langmans/LibPallyPowerSync-1.0.git",
        tag = "2",
        embed = { "Include", "lib.xml" },
    },
    datagrid = {
        dir = "LibDataGrid-1.0",
        note = "A filter box and a sortable grid; our own library, the tag is its MINOR.",
        url = "https://github.com/Langmans/LibDataGrid-1.0.git",
        tag = "3",
        embed = { "Include", "lib.xml" },
    },
}

-- What a new addon does not get: the template's own work and what tooling makes again.
local SKIP = {
    [".git"] = true,
    [".vscode"] = true,
    [".cache"] = true,
    [".lua"] = true,
    [".luarocks"] = true,
    [".release"] = true,
    ["Libs"] = true,
    ["coverage"] = true,
    ["tasks"] = true,
    ["README.md"] = true,
    ["CHANGELOG.md"] = true,
    ["tests/addon.lua"] = true,
    ["tests/addon_spec.lua"] = true,
    ["tests/outdated_spec.lua"] = true,
    [".github/workflows/libraries.yml"] = true,
    [".github/workflows/alpha-build.yml"] = true,
    ["tools"] = true,
}

---Replaces every plain `from` in text.
---@param text string
---@param from string
---@param to string
---@return string
local function replace(text, from, to)
    local start, stop = text:find(from, 1, true)
    if not start then return text end
    return text:sub(1, start - 1) .. to .. replace(text:sub(stop + 1), from, to)
end

---A comma-separated option as a list ("" or nil: none).
---@param value string|boolean|nil
---@return string[]
local function list(value)
    local items = {}
    if type(value) == "string" then
        for item in value:gmatch("[^,%s]+") do
            items[#items + 1] = item
        end
    end
    return items
end

---The command, the plain words and the --options of a command line. `--x value` is an option with a
---value, `--x` at the end or before another option is true, `--no-x` is false.
---@param argv string[]
---@return string? command
---@return string[] words
---@return table<string, string|boolean> opts
function M.parseArgs(argv)
    local words, opts, i = {}, {}, 2
    while argv[i] do
        local key = argv[i]:match("^%-%-(.+)$")
        if key and key:match("^no%-") then
            opts[key:sub(4)] = false
        elseif key then
            local value = argv[i + 1]
            if value and not value:match("^%-%-") then
                opts[key], i = value, i + 1
            else
                opts[key] = true
            end
        else
            words[#words + 1] = argv[i]
        end
        i = i + 1
    end
    return argv[1], words, opts
end

---A short slash command: the name's capitals when it has two or more, else its first three letters.
---@param name string
---@return string
function M.defaultAlias(name)
    local capitals = name:gsub("[^%u]", "")
    return (#capitals >= 2 and capitals or name:sub(1, 3)):lower()
end

---The libraries asked for with the ones they need, needed ones first, each once.
---@param keys string[]
---@return string[]
function M.resolveLibs(keys)
    local order, seen = {}, {}
    local function add(key)
        if seen[key] then return end
        local lib = M.LIBS[key]
        if not lib then error("unknown library: " .. key .. " (see `addon.lua libs`)", 0) end
        seen[key] = true
        for _, need in ipairs(lib.needs or {}) do
            add(need)
        end
        order[#order + 1] = key
    end
    for _, key in ipairs(keys) do
        add(key)
    end
    return order
end

---The .pkgmeta with a library added at the end of its externals.
---@param text string
---@param key string
---@return string
function M.addExternal(text, key)
    local lib = M.LIBS[key]
    local url, commit = lib.url, lib.commit
    if lib.ace then
        for _, ext in ipairs(libs.readExternals(text)) do
            if ext.dir == "Libs/AceAddon-3.0" then
                url, commit = ext.url, ext.commit
            end
        end
        if not url then error(key .. " comes with Ace3: .pkgmeta needs Libs/AceAddon-3.0 first", 0) end
    end
    local block = { "  # " .. lib.note, "  Libs/" .. lib.dir .. ":", "    url: " .. url }
    block[#block + 1] = commit and ("    commit: " .. commit) or ("    tag: " .. lib.tag)
    if lib.type then block[#block + 1] = "    type: " .. lib.type end
    if lib.path then block[#block + 1] = "    path: " .. lib.path end
    if lib.slug then block[#block + 1] = "    curse-slug: " .. lib.slug end

    local lines, inBlock, last = {}, false, nil
    for line in (text:gsub("\r\n", "\n") .. "\n"):gmatch("([^\n]*)\n") do
        lines[#lines + 1] = line
        if line:match("^%S") then
            inBlock = line:match("^externals:") ~= nil
            if inBlock then last = #lines end
        elseif inBlock and line:match("^%s+%S") then
            last = #lines
        end
    end
    assert(last, ".pkgmeta has no externals:")
    for i, line in ipairs(block) do
        table.insert(lines, last + i, line)
    end
    return table.concat(lines, "\n")
end

---The line that loads a library, as embeds.xml or a .toc writes it.
---@param key string
---@param xml boolean
---@return string
local function loadLine(key, xml)
    local lib = M.LIBS[key]
    local path = "Libs\\" .. lib.dir .. "\\" .. lib.embed[2]
    return xml and ("    <" .. lib.embed[1] .. ' file="' .. path .. '"/>') or path
end

---embeds.xml with a library loaded after the others.
---@param text string
---@param key string
---@return string
function M.addEmbed(text, key)
    return replace(text, "</Ui>", loadLine(key, true) .. "\n</Ui>")
end

---A .toc with a library loaded after embeds.xml (it needs LibStub) and the other libraries, just
---before the addon's own files.
---@param text string
---@param key string
---@return string
function M.addTocLib(text, key)
    return replace(text, "\nLocales\\enUS.lua\n", "\n" .. loadLine(key, false) .. "\nLocales\\enUS.lua\n")
end

---The addon's .toc files, client -> path.
---@param dir string
---@return table<string, string>
local function tocsOf(dir)
    local tocs = {}
    for _, file in ipairs(sh.list(dir)) do
        for client, info in pairs(M.CLIENTS) do
            if file:sub(-#info.suffix) == info.suffix then tocs[client] = dir .. "/" .. file end
        end
    end
    return tocs
end

---Fetches an addon's Libs\ from its .pkgmeta, in its own folder.
---@param dir string
local function fetchLibs(dir)
    local here = assert(lfs.currentdir())
    assert(lfs.chdir(dir))
    local ok, err = pcall(libs.fetch)
    lfs.chdir(here)
    assert(ok, err)
end

---Adds libraries, with the ones they need, to an addon: .pkgmeta, then embeds.xml or the .toc of
---the one client a library works on; Licenses/ names them. One already in .pkgmeta is left alone.
---@param dir string the addon's folder
---@param keys string[]
---@param opts table? fetch = false: do not fetch Libs\ afterwards
function M.addLibs(dir, keys, opts)
    local pkgmeta, embeds = sh.read(dir .. "/.pkgmeta"), sh.read(dir .. "/embeds.xml")
    local tocs = tocsOf(dir)
    local tocTexts = {}
    for client, path in pairs(tocs) do
        tocTexts[client] = sh.read(path)
    end
    local have = {}
    for _, ext in ipairs(libs.readExternals(pkgmeta)) do
        have[ext.dir] = true
    end
    for _, key in ipairs(M.resolveLibs(keys)) do
        local lib = M.LIBS[key]
        -- A library of a client the addon has no .toc for would be packaged and never loaded.
        local loads = not lib.client or tocTexts[lib.client] ~= nil
        if loads and not have["Libs/" .. lib.dir] then
            pkgmeta = M.addExternal(pkgmeta, key)
            if lib.client then
                tocTexts[lib.client] = M.addTocLib(tocTexts[lib.client], key)
            else
                embeds = M.addEmbed(embeds, key)
            end
        end
    end
    sh.write(dir .. "/.pkgmeta", pkgmeta)
    sh.write(dir .. "/embeds.xml", embeds)
    for client, path in pairs(tocs) do
        sh.write(path, tocTexts[client])
    end
    licenses.write(dir)
    if not opts or opts.fetch ~= false then fetchLibs(dir) end
end

---The README of a new addon.
---@param name string
---@param notes string
---@param clients string[]
---@return string
local function readme(name, notes, clients)
    local repo = "https://github.com/Langmans/" .. name
    local lines = {
        "# " .. name,
        "",
        ("[![CI](%s/actions/workflows/ci.yml/badge.svg)](%s/actions/workflows/ci.yml)"):format(repo, repo),
        "![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)",
    }
    for _, client in ipairs(clients) do
        local info = M.CLIENTS[client]
        lines[#lines + 1] = ("![WoW %s](https://img.shields.io/badge/WoW-%s%%20(%s)-c79c6e)"):format(
            info.label,
            info.label:gsub(" ", "%%20"),
            info.interface
        )
    end
    return table.concat(lines, "\n")
        .. "\n"
        .. table.concat({
            "[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)",
            "",
            notes,
            "",
            "## Development",
            "",
            "- `.lua\\bin\\lua.exe tests\\check.lua`: StyLua, WoW Lua LS (type coverage must be 100%), then the",
            "  specs with line coverage (must be 100%). `test --filter=x` for a partial run, `format` to",
            "  format, `libs` to fetch `Libs\\` from the `.pkgmeta` externals. Without `.lua\\` yet, run",
            "  `tests\\setup-lua.ps1`.",
            "- Every name the game sees is made from the folder name (`Addon.NAME`, `Addon.Global`);",
            '  `tests/names_spec.lua` loads the addon as "Tester" to prove it.',
            "- In a copy straight from the repository, General → Development switches on screenshots of",
            "  the moments the in-game checks look at (`Core/Dev.lua`).",
            "",
            "## License",
            "",
            ("MIT. The libraries it brings keep [their own](%s/blob/main/Licenses/README.md)."):format(repo),
            "",
        }, "\n")
end

---The in-game checks for one client, in Dutch as the task notes are.
---@param name string
---@param alias string
---@param client string
---@return string
local function ingameTodo(name, alias, client)
    local info = M.CLIENTS[client]
    return table.concat({
        "# In-game checks: " .. info.label,
        "",
        ("Worktree op branch `wow-%s` in `%s`. Opgezet op %s."):format(client, info.folder, os.date("%Y-%m-%d")),
        "",
        '- [ ] Opties → General → Development: "Dev screenshots" aan, vóór het spelen.',
        "- [ ] WoWUnit geïnstalleerd: bij inloggen zijn alle tests van " .. name .. " groen.",
        ("- [ ] `/%s options` opent het optievenster; nog eens sluit het; de hoek slepen maakt het groter en kleiner."):format(
            alias
        ),
        "- [ ] Settings → AddOns heeft een pagina " .. name .. " met daaronder Profiles.",
        "- [ ] Geen Lua-fouten in BugSack.",
        "",
    }, "\n")
end

---Writes the README, the changelog and the task notes of a new addon.
---@param dir string
---@param name string
---@param alias string
---@param notes string
---@param clients string[]
local function writeOwnFiles(dir, name, alias, notes, clients)
    sh.write(dir .. "/README.md", readme(name, notes, clients))
    sh.write(dir .. "/CHANGELOG.md", "# Changelog\n\n## Unreleased\n\n- First version.\n")
    sh.mkdir(dir .. "/tasks/01-todo")
    local index = { "# Todo", "" }
    for _, client in ipairs(clients) do
        local file = ("%02d-ingame-%s.md"):format(M.CLIENTS[client].n, client)
        sh.write(dir .. "/tasks/01-todo/" .. file, ingameTodo(name, alias, client))
        index[#index + 1] = "- `" .. file .. "`: in-game checks " .. M.CLIENTS[client].label
    end
    index[#index + 1] = ""
    sh.write(dir .. "/tasks/01-todo/README.md", table.concat(index, "\n"))
end

---A .toc of a new addon: the name, notes and the addons it needs.
---@param text string
---@param notes string
---@param deps string[]
---@param optdeps string[]
---@return string
local function editToc(text, notes, deps, optdeps)
    text = text:gsub("\n## Notes: [^\n]*", function()
        return "\n## Notes: " .. notes
    end)
    if #optdeps > 0 then
        text = text:gsub("\n## OptionalDeps: ([^\n]*)", function(have)
            return "\n## OptionalDeps: " .. have .. ", " .. table.concat(optdeps, ", ")
        end)
    end
    if #deps > 0 then
        text = text:gsub("\n## OptionalDeps:", function(line)
            return "\n## RequiredDeps: " .. table.concat(deps, ", ") .. line
        end)
    end
    return text
end

---Makes a new addon from the template (the current folder) in `<into>/<name>`.
---@param name string
---@param opts table clients, alias, notes, libs, deps, optdeps (comma-separated); into (default
---".."); git, fetch (default true); github
---@return string dir
function M.new(name, opts)
    -- The saved variables are NAME .. "DB", so the name must make a Lua identifier.
    if not name or not name:match("^%a[%w_]*$") then
        error("an addon name starts with a letter and has only letters, digits and _", 0)
    end
    if not sh.exists(TEMPLATE .. M.CLIENTS.forever.suffix) then error("run this from the template's folder", 0) end
    if opts.github and opts.git == false then error("--github needs git", 0) end
    local clients = list(opts.clients or "forever,era")
    for _, client in ipairs(clients) do
        if not M.CLIENTS[client] then error("unknown client: " .. client .. " (forever, era)", 0) end
    end
    local dir = (opts.into or "..") .. "/" .. name
    if sh.exists(dir) then error(dir .. " is already there", 0) end
    local alias = type(opts.alias) == "string" and opts.alias or M.defaultAlias(name)
    local notes = type(opts.notes) == "string" and opts.notes or "What this addon does, in one or two sentences."

    sh.copyTree(".", dir, function(path)
        return SKIP[path] == true
    end)
    for _, file in ipairs(sh.list(dir)) do
        if file:find(TEMPLATE, 1, true) == 1 then
            local client = file:sub(#TEMPLATE + 1) == M.CLIENTS.forever.suffix and "forever" or "era"
            local wanted = false
            for _, c in ipairs(clients) do
                if c == client then wanted = true end
            end
            if wanted then
                local text = editToc(sh.read(dir .. "/" .. file), notes, list(opts.deps), list(opts.optdeps))
                sh.write(dir .. "/" .. name .. file:sub(#TEMPLATE + 1), text)
            end
            os.remove(dir .. "/" .. file)
        end
    end

    ---Every text file under a folder gets the template's name replaced, but the workflow that calls one of the template.
    local function rename(path)
        for _, file in ipairs(sh.list(path)) do
            local full = path .. "/" .. file
            if lfs.attributes(full, "mode") == "directory" then
                rename(full)
            elseif file ~= "alpha.yml" then
                local text = sh.read(full)
                local renamed = replace(text, TEMPLATE, name)
                if renamed ~= text then sh.write(full, renamed) end
            end
        end
    end
    rename(dir)
    -- The language server checks the code against the game API of each client it has.
    local flavors = {}
    for _, client in ipairs(clients) do
        flavors[#flavors + 1] = '"' .. M.CLIENTS[client].flavor .. '"'
    end
    local luarc = dir .. "/.wowluarc.json"
    sh.write(
        luarc,
        replace(
            sh.read(luarc),
            '"flavors": ["forever", "classic_era"]',
            '"flavors": [' .. table.concat(flavors, ", ") .. "]"
        )
    )
    local addonLua = dir .. "/Core/Addon.lua"
    sh.write(
        addonLua,
        replace(sh.read(addonLua), 'Addon.SLASH_ALIAS = "tpl"', ('Addon.SLASH_ALIAS = "%s"'):format(alias))
    )
    writeOwnFiles(dir, name, alias, notes, clients)

    local keys = list(opts.libs)
    if #keys > 0 then M.addLibs(dir, keys, { fetch = false }) end
    if opts.fetch ~= false then fetchLibs(dir) end
    if opts.git ~= false then sh.run({ "git", "init", "-q", "-b", "main", dir }) end
    if opts.github then
        sh.run({
            "gh",
            "repo",
            "create",
            name,
            "--public",
            "--source",
            dir,
            "--remote",
            "origin",
            "--description",
            notes,
        })
    end
    return dir
end

---Prints the libraries the tool knows, and which of them an addon already has.
local function listLibs()
    local keys = {}
    for key in pairs(M.LIBS) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local lib = M.LIBS[key]
        local extra = lib.client and (" [" .. lib.client .. " only]") or ""
        print(("%-15s %-24s%s %s"):format(key, lib.dir, extra, lib.note))
    end
end

local USAGE = [[
lua tests/addon.lua new <Name> [--clients forever,era] [--alias x] [--notes "..."]
                    [--libs ldb,dbicon] [--deps ElvUI] [--optdeps AtlasLootClassic]
                    [--into ..] [--github] [--no-git] [--no-fetch]
lua tests/addon.lua lib <addon folder> <library>...
lua tests/addon.lua libs]]

-- The specs load every library on a client that simulates only what Ace3 calls.
local STAND_INS = "the specs load the libraries too: what they call while loading (Minimap, Edit Mode...) "
    .. "needs a stand-in in tests\\wow.lua; FishCatchVisualizer's and Lightwork's have examples"

---@param argv string[]
local function main(argv)
    local command, words, opts = M.parseArgs(argv)
    if command == "new" then
        local dir = M.new(words[1], opts)
        print("made " .. dir)
        if #list(opts.libs) > 0 then print(STAND_INS) end
        print("next: cd " .. dir .. " and run .lua\\bin\\lua.exe tests\\check.lua (tests\\setup-lua.ps1 first)")
        for _, client in ipairs(list(opts.clients or "forever,era")) do
            local info = M.CLIENTS[client]
            print(
                ('after the first commit: git worktree add "C:\\Games\\Blizzard\\World of Warcraft\\%s\\Interface\\AddOns\\%s" -b wow-%s'):format(
                    info.folder,
                    words[1],
                    client
                )
            )
        end
    elseif command == "lib" and words[2] then
        local dir = words[1]:find("[/\\]") and words[1] or ("../" .. words[1])
        M.addLibs(dir, { select(2, unpack(words)) })
        print("added to " .. dir)
        print(STAND_INS)
    elseif command == "libs" then
        listLibs()
    else
        print(USAGE)
        os.exit(command and 1 or 0)
    end
end

-- Run as a script: `...` is the first argument; required by the spec: it is the module's name.
if ... ~= "tests.addon" then
    local ok, err = pcall(main, arg)
    if not ok then
        print("error: " .. tostring(err))
        os.exit(1)
    end
else
    return M
end
