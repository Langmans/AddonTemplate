-- The text that goes with a release comes out of CHANGELOG.md: only what is new in that version, older ones folded.

local changelog = require("tests.changelog")

local TEXT = [[
# Changelog

## Unreleased

- Not out yet.

## 1.1.0-beta.1 (2027-02-01)

- A beta.

## 1.0.0 (2027-01-20)

## 1.0.0-beta.2 (2027-01-10)

### Blessings

- A line that goes
  on here.
  - Below it, that
    goes on too.
- Another.

A paragraph
in two lines.

| a | b |
|---|---|
| 1 | 2 |

```
kept
  as it is
```

## 1.0.0-beta.1 (2026-12-31)

- The first.
]]

local BETA_TWO = [[
### Blessings

- A line that goes on here.
  - Below it, that goes on too.
- Another.

A paragraph in two lines.

| a | b |
|---|---|
| 1 | 2 |

```
kept
  as it is
```
]]

describe("the notes of a release", function()
    it("are that version's part, a line for each of its lines", function()
        assert.are.equal("- The first.\n", changelog.notes(TEXT, "1.0.0-beta.1"))
        assert.are.equal("- The first.\n", changelog.notes(TEXT, "v1.0.0-beta.1"), "by its tag")
        assert.are.equal("- The first.\n", changelog.notes(TEXT, "v1.0.0-beta.1", true), "nothing older to fold")
    end)

    it("link to the older versions, or fold them", function()
        local link = "\nOlder versions: [the changelog](" .. changelog.URL .. ")\n"
        assert.are.equal(BETA_TWO .. link, changelog.notes(TEXT, "v1.0.0-beta.2"))
        assert.are.equal(
            BETA_TWO
                .. "\n<details>\n<summary>Older versions</summary>\n\n## 1.0.0-beta.1 (2026-12-31)\n\n- The first.\n\n</details>\n",
            changelog.notes(TEXT, "v1.0.0-beta.2", true)
        )
    end)

    it("of a full version have what its betas brought", function()
        assert.are.equal(
            "## 1.0.0-beta.2 (2027-01-10)\n\n" .. BETA_TWO .. "\n## 1.0.0-beta.1 (2026-12-31)\n\n- The first.\n",
            changelog.notes(TEXT, "v1.0.0")
        )
    end)

    it("of a beta after a full version stop at that version", function()
        local notes = changelog.notes(TEXT, "1.1.0-beta.1", true)
        assert.are.equal(1, (notes:find("- A beta.\n\n<details>", 1, true)))
        assert.is_truthy(notes:find("## 1.0.0 (2027-01-20)", 1, true))
        assert.is_nil(notes:find("Not out yet", 1, true))
    end)

    it("can be of what is not out yet", function()
        assert.are.equal(1, (changelog.notes(TEXT, "Unreleased"):find("- Not out yet.\n", 1, true)))
    end)

    it("fail for a version without a part, or an empty one", function()
        assert.has_error(function()
            changelog.notes(TEXT, "v2.0.0")
        end, "CHANGELOG.md says nothing about 2.0.0")
        assert.has_error(function()
            changelog.notes("## 1.0.0-beta.1\n\n## 0.9.0\n\n- Old.\n", "1.0.0-beta.1")
        end, "CHANGELOG.md says nothing about 1.0.0-beta.1")
    end)

    it("read a file with Windows' line ends too", function()
        assert.are.equal("- The first.\n", changelog.notes(TEXT:gsub("\n", "\r\n"), "1.0.0-beta.1"))
    end)
end)

describe("a version in the changelog", function()
    it("takes what was not out yet, and leaves room for more", function()
        local text = changelog.release(TEXT, "v1.1.0-beta.2", "2027-03-01")
        assert.is_truthy(text:find("## Unreleased\n\n## 1.1.0-beta.2 (2027-03-01)\n\n- Not out yet.\n", 1, true))
        assert.are.equal(1, (changelog.notes(text, "1.1.0-beta.2"):find("- Not out yet.\n", 1, true)))
    end)

    it("may be empty for a full version after its betas, and only then", function()
        local text = "## Unreleased\n\n## 1.0.0-beta.1 (2026-12-31)\n\n- The first.\n"
        local full = changelog.release(text, "1.0.0", "2027-01-01")
        assert.is_truthy(changelog.notes(full, "1.0.0"):find("- The first.", 1, true))
        assert.has_error(function()
            changelog.release(text, "1.0.0-beta.2", "2027-01-01")
        end, "CHANGELOG.md says nothing about 1.0.0-beta.2")
    end)

    it("is a version, and a new one", function()
        assert.has_error(function()
            changelog.release(TEXT, "beta", "2027-01-01")
        end, "not a version: beta")
        assert.has_error(function()
            changelog.release(TEXT, "1.0.0", "2027-01-01")
        end, "CHANGELOG.md has 1.0.0 already")
        assert.has_error(function()
            changelog.release("## 1.0.0\n\n- x\n", "1.1.0", "2027-01-01")
        end, "CHANGELOG.md has no Unreleased")
    end)
end)

describe("the changelog of the addon", function()
    it("can go out as it is", function()
        local file = assert(io.open("CHANGELOG.md", "rb"))
        local text = file:read("*a")
        file:close()
        local newest = text:match("\n## ([^%s]+)")
        assert.are.equal("Unreleased", newest)
    end)
end)
