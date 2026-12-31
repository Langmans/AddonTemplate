-- Who made each library, and under which license. One row of Licenses/README.md per entry, in this
-- order, with those of its `libs` an addon has. Read by tools/licenses/write.lua.
--
-- `license` is Markdown; a file it links to is a text next to this file, which goes along. A library
-- with its license in its own folder needs no text here.

return {
    {
        libs = {
            "AceAddon-3.0",
            "AceComm-3.0",
            "AceConfig-3.0",
            "AceConsole-3.0",
            "AceDB-3.0",
            "AceDBOptions-3.0",
            "AceEvent-3.0",
            "AceGUI-3.0",
            "AceLocale-3.0",
            "CallbackHandler-1.0",
        },
        by = "the Ace3 Development Team",
        license = "[Ace3's own, a BSD license](Ace3.txt)",
        -- Added when the addon has that library.
        extra = { ["AceComm-3.0"] = "; ChatThrottleLib in AceComm-3.0, by Mikk, is in the public domain" },
    },
    {
        libs = { "LibDBIcon-1.0", "LibDurability", "LibSink-2.0" },
        urls = {
            ["LibDBIcon-1.0"] = "https://www.curseforge.com/wow/addons/libdbicon-1-0",
            ["LibDurability"] = "https://www.curseforge.com/wow/addons/libdurability",
            ["LibSink-2.0"] = "https://www.curseforge.com/wow/addons/libsink-2-0",
        },
        by = "Funkeh",
        license = "[the same as Ace3](Ace3.txt)",
    },
    {
        libs = { "LibSpecialization" },
        urls = { ["LibSpecialization"] = "https://www.curseforge.com/wow/addons/libspecialization" },
        by = "Funkeh",
        license = "[BSD](LibSpecialization.txt)",
    },
    {
        libs = { "LibStub" },
        urls = { ["LibStub"] = "https://www.curseforge.com/wow/addons/libstub" },
        by = "Kaelten, Cladhaire, ckknight, Mikk, Ammo, Nevcairiel, joshborke",
        license = "public domain",
    },
    {
        libs = { "LibButtonGlow-1.0" },
        urls = { ["LibButtonGlow-1.0"] = "https://www.curseforge.com/wow/addons/libbuttonglow-1-0" },
        by = 'Hendrik "nevcairiel" Leppkes',
        license = "BSD, at the top of its file",
    },
    {
        libs = { "LibAboutPanel-2.0" },
        urls = { ["LibAboutPanel-2.0"] = "https://www.curseforge.com/wow/addons/libaboutpanel-2-0" },
        by = "Paul Vandersypen",
        license = "[MIT](LibAboutPanel-2.0.txt)",
    },
    {
        libs = { "LibResInfo-2.0" },
        urls = { ["LibResInfo-2.0"] = "https://www.curseforge.com/wow/addons/libresinfo-2-0" },
        by = "Paul Vandersypen",
        license = "[MIT](LibResInfo-2.0.txt)",
    },
    {
        libs = { "LibDeflate" },
        urls = { ["LibDeflate"] = "https://github.com/SafeteeWoW/LibDeflate" },
        by = "Haoqian He",
        license = "zlib, in its folder",
    },
    {
        libs = { "LibSerialize" },
        urls = { ["LibSerialize"] = "https://github.com/rossnichols/LibSerialize" },
        by = "Ross Nichols",
        license = "MIT, in its folder",
    },
    {
        libs = { "LibAnimate" },
        urls = { ["LibAnimate"] = "https://github.com/Xerrion/LibAnimate" },
        by = "Xerrion",
        license = "MIT, in its folder",
    },
    {
        libs = { "LibEditMode" },
        urls = { ["LibEditMode"] = "https://github.com/p3lim-wow/LibEditMode" },
        by = "Adrian L Lange (p3lim)",
        license = "its own, in its folder: an addon may bring it along unchanged, with that license",
    },
    {
        libs = { "Krowi_WorldMapButtons" },
        urls = { ["Krowi_WorldMapButtons"] = "https://github.com/TheKrowi/Krowi_WorldMapButtons" },
        by = "Krowi",
        license = "BSD, in its folder",
    },
    {
        libs = { "LibForeverLoot", "LibForeverProfessions" },
        urls = {
            ["LibForeverLoot"] = "https://github.com/Danpiel/LibForeverLoot",
            ["LibForeverProfessions"] = "https://github.com/Danpiel/LibForeverProfessions",
        },
        by = "Danpiel",
        license = "MIT, in its folder; `NOTICE.md` there names the sources of its data, part of it under "
            .. "[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)",
    },
    {
        libs = { "LibSharedMedia-3.0" },
        urls = { ["LibSharedMedia-3.0"] = "https://www.curseforge.com/wow/addons/libsharedmedia-3-0" },
        by = "Elkano",
        license = "its file says [LGPL 2.1](LGPL-2.1.txt), its page on CurseForge All Rights Reserved",
    },
    {
        libs = { "LibDataBroker-1.1" },
        urls = { ["LibDataBroker-1.1"] = "https://github.com/tekkub/libdatabroker-1-1" },
        by = "Tekkub",
        license = "names none; its page on CurseForge says All Rights Reserved. Many addons bring it along",
    },
    {
        libs = { "LibTameable-1.0" },
        urls = { ["LibTameable-1.0"] = "https://github.com/Langmans/LibTameable-1.0" },
        by = "Langmans",
        license = "GPL 3.0 or later, in its folder",
    },
    {
        libs = {
            "LibAskAround-1.0",
            "LibCheers-1.0",
            "LibComeAlive-1.0",
            "LibDataGrid-1.0",
            "LibElvLook-1.0",
            "LibGoThere-1.0",
            "LibLeaveItOut-1.0",
            "LibMacroManage-1.0",
            "LibOldSchool-1.0",
            "LibPallyPowerSync-1.0",
            "LibPutItThere-1.0",
            "LibShowMe-1.0",
            "LibTakeYourPick-1.0",
            "LibWasThatMe-1.0",
            "LibWellFed-1.0",
        },
        by = "[Langmans](https://github.com/Langmans), as this addon",
        license = "MIT, in its folder",
    },
}
