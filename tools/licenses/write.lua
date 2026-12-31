-- Writes an addon's Licenses/: README.md with every library of its .pkgmeta, its maker and its
-- license, and the license texts that the libraries do not bring in their own folder. From the
-- template's folder:
--
--   lua tools/licenses/write.lua <addon folder>...
--
-- What a README.md there says after its table stays. `tests/addon.lua` calls it for a new addon and
-- when it adds a library. A library it does not know is an error: look its license up, on its own
-- page and in its files, and add it to catalog.lua.

package.path = "./?.lua;" .. package.path
local sh = require("tests.sh")
local libs = require("tests.libs")
local catalog = require("tools.licenses.catalog")

local M = {}

local TEXTS = "tools/licenses/"
local HEAD = [[
# Libraries and their licenses

This addon is under the [%s](../LICENSE). It brings these libraries, unchanged, each under its own.

| Library | By | License |
|---|---|---|
]]

---What an addon's own LICENSE says it is under.
---@param dir string
---@return string
local function ownLicense(dir)
    local text = sh.read(dir .. "/LICENSE")
    if text:find("MIT License", 1, true) then return "MIT license" end
    if text:find("GNU GENERAL PUBLIC LICENSE%s+Version 3") then return "GPL 3.0 or later" end
    error(dir .. "/LICENSE is neither MIT nor GPL 3.0", 0)
end

---The names of the libraries in an addon's .pkgmeta, as a set.
---@param dir string
---@return table<string, boolean>
local function librariesOf(dir)
    local have = {}
    for _, ext in ipairs(libs.readExternals(sh.read(dir .. "/.pkgmeta"))) do
        have[ext.dir:match("([^/]+)$")] = true
    end
    return have
end

---The one client that loads each library, for an addon with a .toc per client: a library in
---embeds.xml or in more than one .toc is for all of them.
---@param dir string
---@return fun(name: string): string note " (Forever only)" or ""
local function clientNotes(dir)
    local forever, others = nil, sh.exists(dir .. "/embeds.xml") and sh.read(dir .. "/embeds.xml") or ""
    local count = 0
    for _, file in ipairs(sh.list(dir)) do
        if file:match("_Camelot%.toc$") or file:match("_Forever%.toc$") then
            forever = sh.read(dir .. "/" .. file)
        elseif file:match("%.toc$") then
            count, others = count + 1, others .. sh.read(dir .. "/" .. file)
        end
    end
    return function(name)
        local path = "Libs\\" .. name .. "\\"
        local only = forever and count > 0 and forever:find(path, 1, true) and not others:find(path, 1, true)
        return only and " (Forever only)" or ""
    end
end

---The table's rows for these libraries, and the license texts they link to.
---@param have table<string, boolean>
---@param noteOf fun(name: string): string
---@return string[] rows
---@return string[] texts
function M.rows(have, noteOf)
    local rows, texts, seen, known = {}, {}, {}, {}
    for _, entry in ipairs(catalog) do
        local names, license = {}, entry.license
        for _, name in ipairs(entry.libs) do
            if have[name] then
                known[name] = true
                local url = entry.urls and entry.urls[name]
                names[#names + 1] = (url and ("[" .. name .. "](" .. url .. ")") or name) .. noteOf(name)
                license = license .. (entry.extra and entry.extra[name] or "")
            end
        end
        if #names > 0 then
            rows[#rows + 1] = ("| %s | %s | %s |"):format(table.concat(names, ", "), entry.by, license)
            for file in license:gmatch("%]%(([^:)]+)%)") do
                if not seen[file] then
                    seen[file], texts[#texts + 1] = true, file
                end
            end
        end
    end
    for name in pairs(have) do
        if not known[name] then error(name .. " is not in tools/licenses/catalog.lua", 0) end
    end
    return rows, texts
end

---Writes Licenses/ of an addon.
---@param dir string the addon's folder
function M.write(dir)
    local rows, texts = M.rows(librariesOf(dir), clientNotes(dir))
    local out = dir .. "/Licenses/"
    local after = "\n"
    if sh.exists(out .. "README.md") then
        after = sh.read(out .. "README.md"):gsub("\r\n", "\n"):match("\n|[^\n]*(\n\n.*)$") or after
    end
    sh.mkdir(dir .. "/Licenses")
    sh.write(out .. "README.md", HEAD:format(ownLicense(dir)) .. table.concat(rows, "\n") .. after)
    for _, file in ipairs(texts) do
        sh.write(out .. file, sh.read(TEXTS .. file))
    end
end

-- Run as a script: `...` is the first argument; required: it is the module's name.
if ... ~= "tools.licenses.write" then
    for _, dir in ipairs(arg) do
        M.write(dir)
        print("wrote " .. dir .. "/Licenses")
    end
end

return M
