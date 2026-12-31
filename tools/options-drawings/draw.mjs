// Draws an addon's options as pictures for its pages, from the options themselves: dump.lua writes them down as a new
// player sees them, and this lays them out as AceConfigDialog does. In the addon's folder, with busted on the PATH or
// its path in BUSTED, and in OPTIONS_ADDON the name of the addon if its folder has another:
//
//   node ../AddonTemplate/tools/options-drawings/draw.mjs
//
// tools/options-drawings.json there says what to draw: a list of { "out": file, "path": [keys of the groups to open],
// "title": what the picture is of, "each": true to draw every tab under the first (of the tabs in a tab only the first), "leave": [keys to leave out] }.
import { execFileSync, execSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const UNIT = 170; // AceConfigDialog's width of an option
const INNER = 3 * UNIT + 24; // the inside of a page: three options in a row, and the frame of a group
const PAD = 14, MARGIN = 20;
const LINE = 14;
const NOT_DRAWN = ["profiles", "about"]; // tabs every addon has

const escape = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
/** Without the game's codes for colours, textures and links. */
const plain = (s) => String(s).replace(/\|c[0-9a-fA-F]{8}|\|cn[A-Z_]+:|\|r|\|T.*?\|t|\|A.*?\|a|\|H.*?\|h|\|h/g, "").replace(/\|n/g, "\n").replace(/\|\|/g, "|").trim();
/** About how wide a text is in Verdana. */
const NARROW = /[iljtfrI.,:;'|!()[\] ]/, WIDE = /[mwMW@%]/;
const widthOf = (text, size = 11) => [...text].reduce((sum, c) => sum + (NARROW.test(c) ? 0.38 : WIDE.test(c) ? 0.95 : /[A-Z]/.test(c) ? 0.72 : 0.62), 0) * size;
const cut = (text, room, size) => {
    if (widthOf(text, size) <= room) return text;
    while (text && widthOf(text + "…", size) > room) text = text.slice(0, -1);
    return text.trimEnd() + "…";
};
function wrap(text, room, size) {
    return plain(text).split("\n").flatMap((paragraph) => {
        const lines = [""];
        for (const word of paragraph.split(" ")) {
            const longer = lines.at(-1) ? `${lines.at(-1)} ${word}` : word;
            if (widthOf(longer, size) > room && lines.at(-1)) lines.push(word);
            else lines[lines.length - 1] = longer;
        }
        return lines;
    });
}

// The icons in the names, when OPTIONS_ICONS is a folder with the game's icons as .tga (and ImageMagick is there). The
// game knows an icon by number: icons.json has the names of those that are used.
const ICONS = process.env.OPTIONS_ICONS;
const iconNames = JSON.parse(readFileSync(new URL("icons.json", import.meta.url), "utf8"));
const ICON = 14;
let icons = new Map(); // name -> data URI, of this picture
function iconOf(texture) {
    const name = /^\d+$/.test(texture) ? iconNames[texture] : texture.match(/^Interface[\\/]+Icons[\\/]+(\w+)/i)?.[1];
    const file = `${ICONS}/${name}.tga`;
    if (!ICONS || !name || !existsSync(file)) return;
    if (!icons.has(name)) {
        const args = [file, "-gravity", "center", "-crop", "86%x86%+0+0", "+repage", "-resize", "28x28", "-quality", "85", "webp:-"];
        icons.set(name, `data:image/webp;base64,${execFileSync("magick", args, { maxBuffer: 1e8 }).toString("base64")}`);
    }
    return name;
}
/** A text of one line with its icons, cut to the room it has. */
function label(x, y, raw, room, kind = "white") {
    let svg = "", left = 0;
    for (const [, texture, words] of String(raw).matchAll(/(?:\|T([^:|]*)[^|]*\|t)?((?:(?!\|T).)*)/gs)) {
        const icon = texture && iconOf(texture);
        if (icon && left + ICON <= room) {
            svg += `<use href="#${icon}" x="${n(x + left)}" y="${n(y - 11)}"/>`;
            left += ICON + 4;
        }
        const content = plain(words);
        if (!content || left >= room) continue;
        svg += text(x + left, y, cut(content, room - left, 11), kind);
        left += widthOf(content) + 5;
    }
    return svg;
}

const n = (value) => +value.toFixed(1);
const box = (x, y, w, h, kind, more = "") => `<rect class="${kind}" x="${n(x)}" y="${n(y)}" width="${n(w)}" height="${n(h)}"${more}/>`;
const text = (x, y, content, kind = "white", more = "") => `<text class="${kind}" x="${n(x)}" y="${n(y)}"${more}>${escape(content)}</text>`;
const arrow = (x, y) => `<path class="arrow" d="M${n(x)} ${n(y)}l5 5 5-5"/>`;
const tick = (x, y, on) => box(x, y, 13, 13, "field") + (on ? `<path class="tick" d="M${n(x + 3)} ${n(y + 6.5)}l3 3.500 5-7.500"/>` : "");

function optionWidth(option, room) {
    const { width, type } = option;
    if (width === "full" || type === "description" || type === "header" || type === "group" || (type === "multiselect" && !width)) return room;
    const units = width === "double" ? 2 : width === "half" ? 0.5 : typeof width === "number" ? width : 1;
    return Math.min(room, units * UNIT);
}

// By type: draws an option at x, y in the width it has and says how high it is.
const DRAW = {
    toggle(o, x, y, w) {
        const lines = wrap(o.name, w - 26, 11).slice(0, 2);
        return { h: 24, svg: tick(x + 4, y + 5, o.value) + (lines.length > 1 ? cut(plain(o.name), w - 28, 11) : lines[0]).replace(/^.*$/s, (t) => text(x + 23, y + 16, t)) };
    },
    execute(o, x, y, w) {
        return { h: 28, svg: box(x + 3, y + 3, w - 6, 22, "button", ' rx="3"') + text(x + w / 2, y + 18, cut(plain(o.name), w - 14, 11), "gold mid") + speaker(o, x, y, w) };
    },
    range(o, x, y, w) {
        const from = Number(o.min ?? 0), to = Number(o.max ?? 100), value = Number(o.value ?? from);
        const show = (v) => (o.isPercent ? `${Math.round(v * 100)}%` : String(+Number(v).toFixed(2)));
        const at = to > from ? (value - from) / (to - from) : 0;
        return {
            h: 52,
            svg: text(x + w / 2, y + 12, cut(plain(o.name), w - 6, 11), "gold mid") + box(x + 5, y + 18, w - 10, 9, "field") +
                `<rect x="${n(x + 5 + at * (w - 19))}" y="${n(y + 15.5)}" width="9" height="14" rx="1" fill="#ffd100"/>` +
                text(x + 6, y + 42, show(from), "small") + text(x + w - 6, y + 42, show(to), "small right") +
                box(x + w / 2 - 30, y + 31, 60, 15, "field") + text(x + w / 2, y + 42.500, show(value), "white mid"),
        };
    },
    select(o, x, y, w) {
        const chosen = o.choices.find((c) => c.on);
        if (o.style === "radio") {
            const rows = o.choices.map((c, i) => `<circle class="field" cx="${n(x + 12)}" cy="${n(y + 27 + i * 20)}" r="6"/>${c.on ? `<circle cx="${n(x + 12)}" cy="${n(y + 27 + i * 20)}" r="3" fill="#ffd100"/>` : ""}${text(x + 24, y + 31 + i * 20, cut(plain(c.name), w - 28, 11))}`);
            return { h: 22 + 20 * rows.length, svg: text(x + 5, y + 12, plain(o.name), "gold") + rows.join("") };
        }
        return { h: 46, svg: label(x + 5, y + 12, o.name, w - 8, "gold") + box(x + 4, y + 18, w - 8, 22, "field") + label(x + 11, y + 33, chosen?.name ?? "", w - 40) + arrow(x + w - 20, y + 27) };
    },
    multiselect(o, x, y, w) {
        const across = Math.max(1, Math.floor(w / UNIT)), step = w / across;
        const rows = o.choices.map((c, i) => {
            const cx = x + (i % across) * step, cy = y + 18 + Math.floor(i / across) * 24;
            return tick(cx + 4, cy + 5, c.on) + label(cx + 23, cy + 16, c.name, step - 28);
        });
        return { h: 22 + 24 * Math.ceil(o.choices.length / across), svg: text(x + 5, y + 12, plain(o.name), "gold") + rows.join("") };
    },
    input(o, x, y, w) {
        const lines = plain(o.value).split("\n").slice(0, o.multiline ? 5 : 1), h = o.multiline ? 5 * LINE + 10 : 22;
        return { h: h + 24, svg: text(x + 5, y + 12, cut(plain(o.name), w - 8, 11), "gold") + box(x + 4, y + 18, w - 8, h, "field") + lines.map((l, i) => text(x + 11, y + 33 + i * LINE, cut(l, w - 24, 11))).join("") };
    },
    color(o, x, y, w) {
        const [r = 1, g = 1, b = 1] = o.value ?? [];
        return { h: 24, svg: `<rect x="${n(x + 4)}" y="${n(y + 4)}" width="16" height="16" fill="rgb(${[r, g, b].map((c) => Math.round(c * 255)).join()})" stroke="#000"/>` + label(x + 26, y + 16, o.name, w - 30) };
    },
    keybinding(o, x, y, w) {
        return { h: 46, svg: text(x + w / 2, y + 12, plain(o.name), "gold mid") + box(x + 4, y + 18, w - 8, 22, "button", ' rx="3"') + text(x + w / 2, y + 33, "Not Bound", "white mid") };
    },
    description(o, x, y, w) {
        const size = o.fontSize === "large" ? 14 : o.fontSize === "medium" ? 12 : 11;
        const lines = wrap(o.name, w - 10, size);
        if (!lines.some(Boolean)) return { h: 8, svg: "" };
        return { h: lines.length * (size + 3) + 8, svg: lines.map((l, i) => text(x + 5, y + size + 2 + i * (size + 3), l, "white", ` font-size="${size}"`)).join("") };
    },
    header(o, x, y, w) {
        const name = plain(o.name), half = widthOf(name) / 2 + 10;
        return { h: 26, svg: `<path class="rule" d="M${n(x + 5)} ${n(y + 13)}H${n(x + w / 2 - half)}M${n(x + w / 2 + half)} ${n(y + 13)}H${n(x + w - 5)}"/>` + text(x + w / 2, y + 17, name, "gold mid") };
    },
    group(o, x, y, w, leave) {
        const inside = flow(o.args, x + 8, y + 26, w - 16, leave);
        if (!inside.svg) return { h: 0, svg: "" };
        return { h: inside.h + 40, svg: label(x + 10, y + 14, o.name, w - 20, "gold") + box(x + 2, y + 20, w - 4, inside.h + 14, "group") + inside.svg };
    },
};

/** The options that are no page of their own, in rows as AceGUI's Flow puts them. */
function flow(args, x, y, room, leave) {
    let left = 0, top = 0, high = 0, svg = "";
    for (const option of args) {
        if (leave.includes(option.key) || (option.type === "group" && !option.inline)) continue;
        const w = optionWidth(option, room);
        if (left && left + w > room + 1) (top += high), (left = 0), (high = 0);
        const drawn = (DRAW[option.type] ?? DRAW.description)(option, x + left, y + top, w, leave);
        svg += option.disabled ? `<g opacity=".45">${drawn.svg}</g>` : drawn.svg;
        left += w;
        high = Math.max(high, drawn.h);
    }
    return { h: top + high, svg };
}

/** The game's speaker, on a button that has only that. */
function speaker(o, x, y, w) {
    if (!/VoiceChat-Speaker/i.test(o.name)) return "";
    const left = n(x + w / 2 - 9), top = y + 13;
    return `<path d="M${left} ${top - 3}h4l5 -4v14l-5 -4h-4zM${n(+left + 12)} ${top - 3}q3 3 0 6M${n(+left + 15)} ${top - 5}q5 5 0 10" fill="#ffd100" stroke="#ffd100" stroke-width="1"/>`;
}

/** A row of tabs, the chosen one lit. */
function tabs(groups, chosen, x, y, room) {
    let left = 0, top = 0, svg = "";
    for (const group of groups) {
        const name = plain(group.name), w = widthOf(name) + 26;
        if (left && left + w > room) (left = 0), (top += 28);
        svg += box(x + left, y + top, w, 24, group === chosen ? "tabOn" : "tab") + text(x + left + w / 2, y + top + 16, name, "gold mid");
        left += w + 6;
    }
    return { h: top + 24, svg };
}

const pagesOf = (group, leave = []) => group.args.filter((o) => o.type === "group" && !o.inline && !leave.includes(o.key));

/** A page: its own options, then its tabs with the first one open, or each tab in turn. */
function page(group, x, y, room, each, leave) {
    const own = flow(group.args, x, y, room, leave);
    let h = own.h, svg = own.svg;
    const pages = pagesOf(group, leave), drawn = pages.filter((p) => !NOT_DRAWN.includes(p.key));
    for (const open of each ? drawn : drawn.slice(0, 1)) {
        const row = pages.length > 1 ? tabs(pages, open, x, y + h + 6, room) : { h: 0, svg: "" };
        const top = y + h + 6 + row.h;
        const inside = page(open, x + PAD - 6, top + 10, room - 2 * (PAD - 6), false, leave);
        svg += row.svg + box(x, top, room, inside.h + 20, "page") + inside.svg;
        h = top - y + inside.h + 24;
    }
    return { h, svg };
}

/** What the picture shows, in words: the names of the options. */
function inWords(group, each, leave) {
    const names = [];
    const visit = (o, deep) => {
        for (const option of o.args) {
            if (leave.includes(option.key)) continue;
            if (option.type === "group") {
                if (option.inline || deep || each) if (!NOT_DRAWN.includes(option.key)) visit(option, false);
            } else if (option.type !== "description" && option.type !== "header") names.push(plain(option.name).replace(/[.:]$/, ""));
        }
    };
    visit(group, true);
    return names.join("; ");
}

function picture(addon, root, { path = [], title, each = false, leave = [] }) {
    let group = root;
    for (const key of path) group = group.args.find((o) => o.key === key) ?? fail(`${addon}: no group ${key}`);
    const name = title ?? (path.length ? `${plain(root.name)}: ${plain(group.name)}` : plain(root.name));
    icons = new Map();
    const inside = page(group, MARGIN + 12, MARGIN + 34, INNER, each, leave);
    const width = INNER + 2 * (MARGIN + 12), height = Math.ceil(inside.h + 2 * MARGIN + 46);
    const alt = `The options of ${name}: ${inWords(group, each, leave)}`;
    return {
        alt,
        svg: `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${width} ${height}" width="${width}" height="${height}" font-family="Verdana, Segoe UI, Arial, sans-serif" font-size="11">
<title>${escape(alt)}</title>
<style>.panel{fill:#0d0d0d;stroke:#000}.page{fill:#161616;stroke:#3a3a3a}.group{fill:#1b1b1b;stroke:#3a3a3a}.field{fill:#0d0d0d;stroke:#4a4a4a}.tab{fill:#1b1b1b;stroke:#3a3a3a}.tabOn,.button{fill:#5a1410;stroke:#8c6a2a}.white{fill:#fff}.gold{fill:#ffd100}.small{fill:#b0b0b8;font-size:10px}.mid{text-anchor:middle}.right{text-anchor:end}.tick{fill:none;stroke:#ffd100;stroke-width:2.2}.arrow{fill:none;stroke:#ffd100;stroke-width:2}.rule{stroke:#4a4a4a}</style>
${icons.size ? `<defs>${[...icons].map(([id, href]) => `<image id="${id}" width="${ICON}" height="${ICON}" href="${href}"/>`).join("")}</defs>\n` : ""}<rect width="${width}" height="${height}" rx="10" fill="#1b1d26"/>
${box(MARGIN, MARGIN, width - 2 * MARGIN, height - 2 * MARGIN, "panel")}
${text(width / 2, MARGIN + 19, name, "gold mid", ' font-size="12"')}
${inside.svg}
</svg>
`,
    };
}

function fail(message) {
    throw new Error(message);
}

// A worktree can have another name than its addon.
const addon = process.env.OPTIONS_ADDON ?? basename(process.cwd());
const json = join(tmpdir(), `options-${addon}.json`);
const dump = join(dirname(fileURLToPath(import.meta.url)), "dump.lua").replaceAll("\\", "/");
// One line for the shell, since busted is a .bat on Windows.
execSync(`"${process.env.BUSTED ?? "busted"}" --output=plainTerminal "${dump}"`, {
    env: { ...process.env, OPTIONS_ADDON: addon, OPTIONS_JSON: json },
    stdio: ["ignore", "ignore", "inherit"],
});
const root = JSON.parse(readFileSync(json, "utf8"));
for (const drawing of JSON.parse(readFileSync("tools/options-drawings.json", "utf8"))) {
    const { svg, alt } = picture(addon, root, drawing);
    mkdirSync(dirname(drawing.out), { recursive: true });
    writeFileSync(drawing.out, svg);
    console.log(`${drawing.out}\t${alt}`);
}
