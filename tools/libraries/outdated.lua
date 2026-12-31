-- Which embedded libraries have a newer version than our addons use. From the template's folder:
--
--   lua tools/libraries/outdated.lua            the addons next to this folder
--   lua tools/libraries/outdated.lua --github   the public repositories on GitHub, which is what
--                                               .github/workflows/libraries.yml does every week
--   lua tools/libraries/outdated.lua --update   writes the newest versions into the addons next to
--                                               this folder, and prints which addons changed
--
-- A library is only behind when a MINOR in its code went up, because LibStub goes by that; a commit
-- or tag that changes a .toc or the documentation is not a new version.
--
-- It prints a Markdown table, or nothing. Tests and commits are not its work: update.sh next to
-- this file runs all checks after an update.

package.path = "./?.lua;" .. package.path
local sh = require("tests.sh")
local libs = require("tests.libs")

local M = {}

local OWNER = "Langmans"

-- Libraries without tags, or with ones that say nothing of their latest changes: their last commit.
local BY_COMMIT = {
    ["https://github.com/WoWUIDev/Ace3.git"] = true,
    ["https://github.com/tekkub/libdatabroker-1-1.git"] = true,
    ["https://repos.wowace.com/wow/libbuttonglow-1-0"] = true,
}

-- A workflow in the addon itself moves these, every day.
local BY_THEMSELVES = {
    ["https://github.com/Danpiel/LibForeverLoot.git"] = true,
    ["https://github.com/Danpiel/LibForeverProfessions.git"] = true,
}

---Whether a tag is a plain version, safe to write into a file, a command or a page.
---@param tag string
---@return boolean
function M.isVersion(tag)
    return tag:match("^%w[%w%.%-_]*$") ~= nil
end

---How a tag is written, without its numbers: "v#" for v12.1.3.
---@param tag string
---@return string
local function shape(tag)
    return (tag:gsub("%d[%d%.]*", "#"))
end

---@param a string
---@param b string
---@return boolean whether version a is higher than b
local function higher(a, b)
    local left, right = a:gmatch("%d+"), b:gmatch("%d+")
    while true do
        local x, y = tonumber(left() or ""), tonumber(right() or "")
        if x ~= y then return (x or -1) > (y or -1) end
        if not x then return false end
    end
end

---The newest version for a pin, as the pin itself is written (a tag or a commit), and its name.
---@param ext table an entry of .pkgmeta: url, and tag or commit
---@param known { tags: table<string, string>, head: string? } tag -> commit, and the last commit
---@return string pin
---@return string name
---@return string oldName
function M.newest(ext, known)
    local current = ext.tag
    if BY_COMMIT[ext.url] and ext.commit then return known.head, known.head:sub(1, 7), ext.commit:sub(1, 7) end
    for tag, commit in pairs(known.tags) do
        if commit == ext.commit and M.isVersion(tag) and (not current or higher(tag, current)) then current = tag end
    end
    local best = current
    for tag in pairs(known.tags) do
        local same = M.isVersion(tag) and shape(tag) == (current and shape(current) or shape(tag):match("^v?#$"))
        if same and (not best or higher(tag, best)) then best = tag end
    end
    local oldName = current or ext.commit:sub(1, 7)
    if ext.tag then return best, best, oldName end
    return best and known.tags[best] or ext.commit, best or oldName, oldName
end

---The MINORs in a library's code, by the name of the part that has it.
---@param files table<string, string> path -> Lua
---@return table<string, integer>
function M.minors(files)
    local found = {}
    for path, text in pairs(files) do
        local file = path:match("([^/]+)%.lua$")
        for line in text:gmatch("[^\r\n]+") do
            -- local MAJOR, MINOR = "AceDB-3.0", 39; Type, Version = "CheckBox", 26; NewLibrary("X", 4)
            local name, minor = line:match("[%a_]+[ (=]+[\"']([%w%._%-]+)[\"'], *(%d+)")
            local named = line:match("MAJOR") or line:match("Type, *Version") or line:match("NewLibrary")
            if not (name and named) then
                -- MINOR = 19, in the file that registers the library; CTL_VERSION = 32
                local own = text:find("NewLibrary", 1, true) and line:match("^%s*local [%u%d_]*MINOR[%u%d_]* *= *(%d+)")
                name, minor = file, own or line:match("^local [%u_]*VERSION *= *(%d+)")
            end
            if minor then found[name] = math.max(found[name] or 0, tonumber(minor)) end
        end
    end
    return found
end

---What went up between two versions of a library, to read; nil when its code has no MINOR.
---@param old table<string, integer>
---@param new table<string, integer>
---@return string[]?
function M.raised(old, new)
    if not next(new) then return nil end
    local list = {}
    for name, minor in pairs(new) do
        if not old[name] then
            list[#list + 1] = name .. " " .. minor
        elseif minor > old[name] then
            list[#list + 1] = ("%s %d → %d"):format(name, old[name], minor)
        end
    end
    table.sort(list)
    return list
end

---Text with a library's pin replaced wherever its url stands, and its tag in the comment or note
---above it.
---@param text string a .pkgmeta, or the template's tests/addon.lua
---@param url string
---@param old string
---@param new string
---@param oldName string? the old tag of a library pinned to a commit
---@param newName string?
---@return string text
---@return integer count
function M.replace(text, url, old, new, oldName, newName)
    local lines, count = {}, 0
    for line in (text:gsub("\n$", "") .. "\n"):gmatch("([^\n]*)\n") do
        lines[#lines + 1] = line
    end
    for i, line in ipairs(lines) do
        if line:match('url:? =? ?"?([^%s"]+)') == url then
            for j = i + 1, math.min(i + 3, #lines) do
                local before, pin, after = lines[j]:match('^(%s+%l+:? =? ?"?)([%w%.%-_]+)(.*)$')
                local key = before and before:match("%l+")
                if (key == "tag" or key == "commit") and pin == old then
                    lines[j], count = before .. new .. after, count + 1
                    break
                end
            end
            local j = i - 1
            while
                oldName
                and lines[j]
                and (lines[j]:match("^%s*#") or lines[j]:match("^  %S") or lines[j]:match("note ="))
            do
                lines[j] = (lines[j] .. "\n")
                    :gsub("([Tt]ag )([%w%.%-_]*[%w])", function(word, tag)
                        return tag == oldName and word .. newName or nil
                    end)
                    :gsub("\n$", "")
                if lines[j]:match("note =") or not lines[j]:match("^%s*#") and j < i - 1 then break end
                j = j - 1
            end
        end
    end
    return table.concat(lines, "\n") .. (text:sub(-1) == "\n" and "\n" or ""), count
end

---The report's table: a row per library and version in use, with the addons on it.
---@param rows table[] addon, url, old, new, oldName, newName
---@return string
function M.report(rows)
    local groups, order = {}, {}
    for _, row in ipairs(rows) do
        local key = row.url .. " " .. row.old
        if not groups[key] then
            groups[key] = { row = row, addons = {} }
            order[#order + 1] = groups[key]
        end
        local addons = groups[key].addons
        if addons[#addons] ~= row.addon then addons[#addons + 1] = row.addon end
    end
    if #order == 0 then return "" end
    local lines = { "| Library | Version | Addons |", "|---|---|---|" }
    for _, group in ipairs(order) do
        local row = group.row
        local repo = row.url:match("^(https://github%.com/.+)%.git$")
        local new = repo and ("[%s](%s/compare/%s...%s)"):format(row.newName, repo, row.old, row.new) or row.newName
        group.name = (row.url:gsub("/trunk.*$", ""):gsub("%.git$", ""):match("([^/]+)$"))
        table.sort(group.addons)
        if row.minors and #row.minors > 0 then new = new .. ": " .. table.concat(row.minors, ", ") end
        group.text = ("| %s | %s → %s | %s |"):format(group.name, row.oldName, new, table.concat(group.addons, ", "))
    end
    table.sort(order, function(a, b)
        return a.text:lower() < b.text:lower()
    end)
    for _, group in ipairs(order) do
        lines[#lines + 1] = group.text
    end
    return table.concat(lines, "\n") .. "\n"
end

---The Lua files of a library at a version, without its tests.
---@param ext table
---@param version string a commit or a tag
---@param files table<string, string> gets them
local function read(ext, version, files)
    local root = libs.source(ext, version)
    local function walk(dir)
        for _, name in ipairs(sh.list(dir)) do
            local path = dir .. "/" .. name
            if name:match("%.lua$") then
                files[(ext.path or "") .. path:sub(#root + 1)] = sh.read(path)
            elseif name ~= ".git" and name ~= "tests" then
                walk(path)
            end
        end
    end
    walk(root)
end

---What a library's repository has: its tags with their commits, and its last commit.
---@param url string
---@return { tags: table<string, string>, head: string? }
local function ask(url)
    local known = { tags = {} }
    local root = url:match("^(.-)/trunk")
    if root then
        local listing, ok = sh.capture({ "curl", "-sSfL", "--retry", "2", root .. "/tags/" })
        assert(ok, "could not list the tags of " .. url)
        for tag in listing:gmatch('<li><a href="([^"/]+)/">') do
            known.tags[tag] = tag
        end
        return known
    end
    local refs, ok = sh.capture({ "git", "ls-remote", url })
    assert(ok, "could not read " .. url)
    for commit, ref in refs:gmatch("(%x+)\t(%S+)") do
        if ref == "HEAD" then known.head = commit end
        -- An annotated tag comes twice; the line with ^{}, the second one, has its commit.
        local tag = ref:match("^refs/tags/([^%^]+)")
        if tag then known.tags[tag] = commit end
    end
    return known
end

---The addons next to this folder: ours, and not a checkout that is behind its repository.
---@return table<string, string> addon -> .pkgmeta
local function localAddons()
    local found = {}
    for _, name in ipairs(sh.list("..")) do
        local dir = "../" .. name
        if sh.exists(dir .. "/.pkgmeta") and sh.exists(dir .. "/.git") then
            local remote, hasRemote = sh.capture({ "git", "-C", dir, "remote", "get-url", "origin" })
            local behind = sh.capture({ "git", "-C", dir, "rev-list", "--count", "HEAD..origin/main" })
            local ours = not hasRemote or remote:find("[:/]" .. OWNER .. "/")
            if ours and (tonumber(behind) or 0) == 0 then found[name] = sh.read(dir .. "/.pkgmeta") end
        end
    end
    return found
end

---@return table<string, string> addon -> .pkgmeta
local function githubAddons()
    local found = {}
    local names, ok = sh.capture({
        "gh",
        "repo",
        "list",
        OWNER,
        "--source",
        "--no-archived",
        "--visibility",
        "public",
        "--limit",
        "500",
        "--json",
        "name",
        "--jq",
        ".[].name",
    }) -- stylua: ignore
    assert(ok, "could not list the repositories: " .. names)
    for name in names:gmatch("[^\r\n]+") do
        local url = ("https://raw.githubusercontent.com/%s/%s/HEAD/.pkgmeta"):format(OWNER, name)
        local text, has = sh.capture({ "curl", "-sSfL", "--retry", "2", url })
        -- Most repositories here are not addons; any other failure must not look like "up to date".
        if has then
            found[name] = text
        elseif not text:find("404", 1, true) then
            error("could not read " .. url .. ": " .. text)
        end
    end
    return found
end

---The entries of the template's own list, which new addons get, in the shape of .pkgmeta's.
---@return table[]
local function templateLibs()
    local list = {}
    for _, lib in pairs(require("tests.addon").LIBS) do
        if lib.url then list[#list + 1] = lib end
    end
    return list
end

---@param addons table<string, string>
---@return table[] rows
local function behind(addons)
    local rows, asked = {}, {}
    local function look(addon, externals, file)
        local first = #rows + 1
        for _, ext in ipairs(externals) do
            if not BY_THEMSELVES[ext.url] then
                asked[ext.url] = asked[ext.url] or ask(ext.url)
                local old = ext.commit or ext.tag
                local new, newName, oldName = M.newest(ext, asked[ext.url])
                if new ~= old then
                    rows[#rows + 1] = {
                        addon = addon,
                        file = file,
                        ext = ext,
                        url = ext.url,
                        old = old,
                        new = new,
                        oldName = oldName,
                        newName = newName,
                    }
                end
            end
        end
        -- Ace3 is one repository with a pin per part, so its parts are judged, and move, together.
        local before, after = {}, {}
        for i = first, #rows do
            local row, key = rows[i], rows[i].url .. rows[i].old
            before[key], after[key] = before[key] or {}, after[key] or {}
            read(row.ext, row.old, before[key])
            read(row.ext, row.new, after[key])
        end
        for i = #rows, first, -1 do
            local row, key = rows[i], rows[i].url .. rows[i].old
            row.minors = M.raised(M.minors(before[key]), M.minors(after[key]))
            if row.minors and #row.minors == 0 then table.remove(rows, i) end
        end
    end
    local names = {}
    for name in pairs(addons) do
        names[#names + 1] = name
    end
    table.sort(names)
    for _, name in ipairs(names) do
        look(name, libs.readExternals(addons[name]), "../" .. name .. "/.pkgmeta")
    end
    look("the list for new addons", templateLibs(), "tests/addon.lua")
    return rows
end

---Writes the new pins, and prints each changed addon once.
---@param rows table[]
local function update(rows)
    local done, changed = {}, {}
    for _, row in ipairs(rows) do
        local key = row.file .. row.url .. row.old
        if not done[key] then
            done[key] = true
            local text, count = M.replace(sh.read(row.file), row.url, row.old, row.new, row.oldName, row.newName)
            assert(count > 0, "nothing to replace in " .. row.file .. " for " .. row.url)
            sh.write(row.file, text)
            local folder = row.file:match("^%.%./(.-)/")
            if folder and not changed[folder] then
                changed[folder] = true
                print(folder)
            end
        end
    end
end

-- Run as a script: `...` is the first argument; required: it is the module's name.
if ... ~= "tools.libraries.outdated" then
    local rows = behind(arg[1] == "--github" and githubAddons() or localAddons())
    if arg[1] == "--update" then
        update(rows)
    else
        io.write(M.report(rows))
    end
end

return M
