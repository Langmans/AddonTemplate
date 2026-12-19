-- Loaded once by busted before the spec files (see .busted). Reads the addon's .toc files the way the
-- client does, every .xml in them expanded to the Lua files it names, and defines NewClient
-- (tests/wow.lua). busted runs from the repository root, so paths are relative to it.

local sh = require("tests.sh")

---The Lua files an .xml loads, in order, following <Include>s. Comments are skipped.
---@param file string
---@return string[]
local function expandXml(file)
    local text = sh.read(file):gsub("<!%-%-.-%-%->", "")
    local dir = file:match("^(.*)/") or "."
    local files = {}
    for tag, path in text:gmatch("<(%a+)%s+file=[\"']([^\"']+)[\"']") do
        local target = dir .. "/" .. path:gsub("\\", "/")
        -- The game also runs a .lua named by <Include>.
        if tag == "Include" and not target:match("%.lua$") then
            for _, f in ipairs(expandXml(target)) do
                files[#files + 1] = f
            end
        elseif tag == "Script" or tag == "Include" then
            files[#files + 1] = target
        end
    end
    return files
end

---A .toc's load order (every file it names, .xml files expanded) and its "## Key: value" lines. The
---files between its debug markers are in the order too: each is one --@debug@ block, which only a
---`dev` client runs.
---@param name string
---@return string[] files
---@return table<string, string> metadata
local function readToc(name)
    local files, metadata = {}, {}
    for line in sh.read(name):gmatch("[^\r\n]+") do
        line = line:match("^%s*(.-)%s*$"):gsub("\\", "/")
        local key, value = line:match("^## ([^:]+):%s*(.*)$")
        if key then
            metadata[key] = value
        elseif line:match("%.xml$") then
            for _, file in ipairs(expandXml(line)) do
                files[#files + 1] = file
            end
        elseif line ~= "" and not line:match("^#") then
            files[#files + 1] = line
        end
    end
    return files, metadata
end

-- Per client, as it picks a .toc by its name's ending. The .toc files are found by that ending, so
-- this file needs no change when the addon is renamed. TOC_NAME: the folder name they start with.
-- CLIENTS: the clients the addon has a .toc for, label -> whether it is Classic Era, for the specs
-- that run on each.
TOCS, CLIENTS = {}, {}
for _, file in ipairs(sh.list(".")) do
    for client, suffix in pairs({ forever = "_Forever.toc", era = "_Vanilla.toc" }) do
        if file:sub(-#suffix) == suffix then
            local files, metadata = readToc(file)
            TOCS[client] = { files = files, metadata = metadata }
            CLIENTS[client == "era" and "Era" or "Forever"] = client == "era"
            TOC_NAME = file:sub(1, -#suffix - 1)
        end
    end
end
local anyToc = assert(TOCS.forever or TOCS.era, "a _Forever.toc or a _Vanilla.toc")
TOC_SAVED = anyToc.metadata.SavedVariables

dofile("tests/wow.lua")
