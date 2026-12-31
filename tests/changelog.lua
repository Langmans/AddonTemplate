-- What CHANGELOG.md says of a version, for its release on CurseForge and GitHub. Run from the repository root, with
-- any Lua and no rocks:
--
--   lua tests/changelog.lua release v1.0.0-beta.1    what is "Unreleased" becomes that version, of today
--   lua tests/changelog.lua notes v1.0.0-beta.1      prints its notes, with a link to the older versions
--   lua tests/changelog.lua folded v1.0.0-beta.1     the same with the older versions folded, as GitHub can show them
--
-- A full version's notes have those of its betas under them. A version without a word about it is an error, so that
-- .github/workflows/release.yml stops before anything goes out.

local M = {}

M.URL = "https://github.com/Langmans/AddonTemplate/blob/main/CHANGELOG.md"
local FILE = "CHANGELOG.md"
local UNRELEASED = "Unreleased"

---A tag without its v.
---@param tag string
---@return string
local function versionOf(tag)
    return (tag:gsub("^v(%d)", "%1"))
end

---@param version string
---@return boolean
local function isBeta(version)
    return version:find("%-") ~= nil
end

---The text with each paragraph and list item on one line: a release shows every line break.
---@param text string
---@return string
local function joined(text)
    local lines, open, code = {}, false, false
    for line in text:gmatch("([^\n]*)\n") do
        local fence = line:match("^%s*```") ~= nil
        if fence then code = not code end
        local alone = fence or code or line:match("^%s*$") or line:match("^%s*[#|<>]")
        local item = line:match("^%s*[-*] ") or line:match("^%s*%d+%. ")
        if open and not alone and not item then
            lines[#lines] = lines[#lines] .. " " .. line:match("^%s*(.-)%s*$")
        else
            lines[#lines + 1] = line
        end
        open = not alone
    end
    return table.concat(lines, "\n")
end

---The versions in the changelog, newest first.
---@param text string
---@return { version: string, heading: string, body: string }[]
local function sections(text)
    local list = {}
    local current
    for line in (text:gsub("\r\n", "\n") .. "\n"):gmatch("([^\n]*)\n") do
        local version = line:match("^## (%S+)")
        if version then
            current = { version = version, heading = line, lines = {} }
            list[#list + 1] = current
        elseif current then
            current.lines[#current.lines + 1] = line
        end
    end
    for _, section in ipairs(list) do
        section.body = joined(table.concat(section.lines, "\n") .. "\n"):match("^%s*(.-)%s*$")
    end
    return list
end

---What a release says of itself.
---@param text string of the changelog
---@param tag string the version, with or without a v
---@param folded boolean? the older versions folded, instead of a link to them
---@return string
function M.notes(text, tag, folded)
    local version = versionOf(tag)
    local parts, older, found, done = {}, {}, false, false
    for _, section in ipairs(sections(text)) do
        if section.version == version then
            found = true
            if section.body ~= "" then parts[1] = section.body end
        elseif found then
            local whole = section.heading .. (section.body ~= "" and "\n\n" .. section.body or "")
            done = done or isBeta(version) or version == UNRELEASED or not isBeta(section.version)
            local list = done and older or parts
            list[#list + 1] = whole
        end
    end
    if #parts == 0 then error("CHANGELOG.md says nothing about " .. version, 0) end
    if #older > 0 then
        parts[#parts + 1] = folded
                and "<details>\n<summary>Older versions</summary>\n\n" .. table.concat(older, "\n\n") .. "\n\n</details>"
            or "Older versions: [the changelog](" .. M.URL .. ")"
    end
    return table.concat(parts, "\n\n") .. "\n"
end

---The changelog with what is not out yet as a version.
---@param text string
---@param tag string
---@param date string
---@return string
function M.release(text, tag, date)
    local version = versionOf(tag)
    if not version:find("^%d+%.%d+%.%d+") then error("not a version: " .. tag, 0) end
    local waiting = false
    for _, section in ipairs(sections(text)) do
        if section.version == version then error("CHANGELOG.md has " .. version .. " already", 0) end
        waiting = waiting or section.version == UNRELEASED
    end
    if not waiting then error("CHANGELOG.md has no " .. UNRELEASED, 0) end
    local heading = "## " .. UNRELEASED
    local from, to = ("\n" .. text):find("\n" .. heading, 1, true)
    local done = text:sub(1, from - 1) .. heading .. ("\n\n## %s (%s)"):format(version, date) .. text:sub(to)
    M.notes(done, version)
    return done
end

if arg and arg[0] and arg[0]:find("changelog%.lua$") then
    local command, tag = arg[1], arg[2]
    local file = assert(io.open(FILE, "rb"))
    local text = file:read("*a")
    file:close()
    local ok, result
    if command == "release" and tag then
        ok, result = pcall(M.release, text, tag, os.date("%Y-%m-%d"))
    elseif (command == "notes" or command == "folded") and tag then
        ok, result = pcall(M.notes, text, tag, command == "folded")
    else
        ok, result = false, "usage: lua tests/changelog.lua release|notes|folded <version>"
    end
    if not ok then
        io.stderr:write(result, "\n")
        os.exit(1)
    end
    if command == "release" then
        file = assert(io.open(FILE, "wb"))
        file:write(result)
        file:close()
    else
        io.write(result)
    end
end

return M
