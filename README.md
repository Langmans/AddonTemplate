# AddonTemplate

[![CI](https://github.com/Langmans/AddonTemplate/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/AddonTemplate/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW Forever](https://img.shields.io/badge/WoW-Forever%20(16001)-c79c6e)
![WoW Classic Era](https://img.shields.io/badge/WoW-Classic%20Era%20(11509)-c79c6e)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

The starting point of a new World of Warcraft addon for WoW: Forever and Classic Era: an Ace3 addon
that loads, saves its settings, has an options window and a slash command, and the tooling around
it (tests with 100% coverage, lint, CI, release to CurseForge). It does nothing else; every
feature of a real addon is added to it spec first.

## A new addon from this template

From this folder, with the Lua the addons here share (`tests\setup-lua.ps1 -Path ..\.lua` makes it):

```
..\.lua\bin\lua.exe tests\addon.lua new MyAddon --clients forever,era --alias ma ^
    --notes "What it does." --libs ldb,dbicon --deps ElvUI --optdeps AtlasLootClassic --github
```

It makes `..\MyAddon`: the template under the new name, a .toc per client asked for, the libraries
in `.pkgmeta` and `embeds.xml` (or in the one client's .toc for a library only that client has),
`Libs\` fetched, its own README, CHANGELOG and in-game checks in `tasks\`, `git init`, and with
`--github` an empty public GitHub repo as `origin`. `--no-git` and `--no-fetch` skip those steps.
It prints the worktree commands for after the first commit.

- `tests\addon.lua libs` lists the libraries it knows, pinned as the addons here pin them.
- `tests\addon.lua lib MyAddon sharedmedia comm` adds libraries to an addon that exists.
- Both write the addon's `Licenses\`: `README.md` with each library, its maker and its license, and
  the texts the libraries do not bring themselves. By hand: `lua tools\licenses\write.lua ..\MyAddon`.
  `tools\licenses\catalog.lua` holds what is known of each library; one that is not in it is an
  error, so look its license up and add it. `tests\licenses_spec.lua`, which every addon has, fails
  on a library without a license.
- A library from GitHub that is on CurseForge too gets its slug there as `curse-slug` in `.pkgmeta` (`slug` in the
  list), so that CurseForge names it under Relations. Look the slug up on the project's page, and the maker with it:
  `libserialize` there is another library than the one on GitHub. CurseForge refuses an upload with an unknown slug.
  `tests\relations_spec.lua`, which every new addon gets, fails on one without.

The specs load the libraries as the game does, on a client that only simulates what Ace3 calls:
a library that touches the game while loading (LibDBIcon wants `Minimap`, LibEditMode Edit Mode)
turns the new addon's specs red until `tests\wow.lua` has a stand-in for it.

The tool and its spec stay here; a new addon gets neither. By hand, the steps are:

1. Copy the folder without `.git`, `Libs`, `.cache`, `coverage`, `.lua` and `tasks`, and name the
   copy after the addon (`MyAddon`).
2. Replace the name where it is spelled out. Everything else, code and specs, takes it from the
   folder name (see Renaming):
   - `AddonTemplate_Camelot.toc`, `AddonTemplate_Vanilla.toc`: the file names, `Title`, `Notes`,
     `SavedVariables` (`MyAddonDB`), `IconTexture`, `Category` (the group in the game's AddOns list), `X-Website`;
   - `.pkgmeta`: `package-as`;
   - `.wowluarc.json`: the saved variables under `globals.write`;
   - `addon-dev-1.rockspec`: the `source` url (the file name and package stay `addon`);
   - `Core/Addon.lua`: `SLASH_ALIAS`;
   - this README and `CHANGELOG.md`.
3. `git init -b main`, then `.lua\bin\lua.exe tests\check.lua`: lint and tests green, coverage 100%.
   Without `.lua\` yet, use the shared `..\.lua\bin\lua.exe`, or run `tests\setup-lua.ps1` (needs
   Visual Studio's C++ build tools).
4. The game folders as git worktrees, one local branch per client:
   `git worktree add "C:\Games\Blizzard\World of Warcraft\_forever_\Interface\AddOns\MyAddon" -b wow-forever`,
   the same for `_classic_era_` with `-b wow-era`. Copy `Libs\` into each.

Grep for `AddonTemplate` afterwards: only `README.md` may still mention it, where it says where the
addon came from.

## The alpha

- After each push to `main` whose checks passed, every public addon gets a zip with its libraries, in the pre-release
  `alpha` on GitHub, in place of the one before. Its address stays the same, and the site links to it. Nothing goes to
  CurseForge.
- An addon only has `.github/workflows/alpha.yml`. What it calls is here, `alpha-build.yml`, so a change there counts for
  all of them.
- The version counts the commits since the last release: `v1.0.0-beta.1-alpha.46`, or `v0.0.0-alpha.12` without one.

## Newer versions of the libraries

- Every Monday `.github/workflows/libraries.yml` looks at every public addon of ours, and keeps one
  issue here with the libraries that have a newer version. It changes nothing.
- A version is newer when a MINOR in the library's code went up, as LibStub goes by that. A new
  commit or tag with the same code does not count.
- `lua tools\libraries\outdated.lua` shows the same for the addons next to this folder.
- `bash tools/libraries/update.sh` writes the new versions into every `.pkgmeta`, fetches them and
  runs all checks of the changed addons; `update.sh game <Addon>...` then copies their `Libs\` into
  the game folders. The checks run on a simulated client, so read what changed in a library, and
  look in the game before a release.
- Ace3's parts move together, to one commit. LibForeverProfessions and LibForeverLoot are data and
  move by themselves, by a workflow in the addon.

## What is in it

| Part | Where |
|---|---|
| The addon object, its names and saved data | `Core/Addon.lua` |
| The slash command (`/<name>` and the alias) | `Core/Commands.lua` |
| The options: own resizable window and Settings → AddOns, plus Profiles | `Core/Options.lua` |
| A log for _DebugLog | `Core/Debug.lua` |
| Dev screenshots, repository copies only | `Core/Dev.lua` |
| Tests that run in the game through WoWUnit, repository copies only | `InGame/Tests.lua` |
| Types for the language server | `annotations/` |
| The simulated client the specs run on | `tests/wow.lua`, `tests/helper.lua` |
| Lint, tests and coverage in one run | `tests/check.lua` |
| A new addon, libraries added | `tests/addon.lua` (template only) |
| Newer versions of the libraries, in all our addons | `tools/libraries/` (template only) |
| Who made the libraries, and their licenses | `Licenses/`, written by `tools/licenses/` (template only) |
| Pictures of any addon's options, for its pages | `tools/options-drawings/` (template only); its `tools/options-drawings.json` says what to draw; `OPTIONS_SPELLS` (the game's SpellName.csv) gives real names, `OPTIONS_ICONS` (a folder of .tga) real icons |

## Development

- `.lua\bin\lua.exe tests\check.lua`: StyLua, WoW Lua LS (type coverage must be 100%), then the
  specs with line coverage (must be 100%). `test --filter=x` for a partial run, `format` to format,
  `libs` to fetch `Libs\` from the `.pkgmeta` externals.
- `tests/wow.lua` simulates only what the addon and Ace3 call. A new call gets its stand-in there,
  spec first; what the stand-in assumes about the real client gets a WoWUnit test in
  `InGame/Tests.lua`.
- Releases: `lua tests/changelog.lua release v1.0.0-beta.1` makes *Unreleased* in `CHANGELOG.md` that
  version; commit, tag and push the tag. `.github/workflows/release.yml` runs the checks, then the
  BigWigsMods packager uploads to CurseForge (once `X-Curse-Project-ID` is in the .toc files and the
  `CF_API_KEY` secret is set) and to a GitHub release, with that version's part of the changelog.
  `gh workflow run release.yml` is a rehearsal: the zip as an artifact, nothing goes out.
- Forever's .toc ends in `_Camelot.toc`: the packager takes no notice of `_Forever.toc`, which the
  game reads too, and would release for Classic Era only.

### Screenshots while testing in game

In a copy straight from the repository, General → Development has a switch "Dev screenshots": the
first time each kind of moment from the in-game checks happens, a grey chat line names it and the
game takes a screenshot. The whole of `Core/Dev.lua` is a `--@debug@` block, so a release has none
of it.

### Options and macros

- **An option's own `disabled` replaces that of its page** in AceConfig; the two do not add up. When a page is off as a
  whole, such as for a module that is switched off, give an option with a `disabled` of its own both conditions, or put
  the options in a group that is `hidden`: that is not drawn at all, whatever is in it. Buttons that a library makes can bring their own `disabled`, as
  LibMacroManage's does for a fight.
- **A general macro is shared by all characters.** One without the spell updates it too, so leave it alone there: with
  [LibMacroManage](https://github.com/Langmans/LibMacroManage-1.0) `Text` gives `false`.
- Spec both: the option with its module off, the macro on a character without the spell.

### Renaming

Every name the game and other addons see (saved variables, frames, slash command, messages, the
options page) is made from the folder name: `Addon.NAME`, `Addon.Global(suffix)`. `tests/names_spec.lua`
loads the addon as "Tester" to prove it, and the specs read the name from the .toc files, so a
rename is the folder, the places listed under step 2 above, and one `feat!:` commit.

## License

MIT. The libraries it brings keep [their own](Licenses/README.md).
