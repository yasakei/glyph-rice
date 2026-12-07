pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.settings

// glyph: black, white dots, one red. Palette, fonts, motion, state (theme, do-not-disturb) and the look of hypr/kitty -- all here
Singleton {
    id: root

    // state survives a restart, and the lock reads it too (separate process)
    readonly property alias state: st
    readonly property bool light: st.light

    // Palette order: background, panel, tile, line, muted, secondary, foreground, ink.
    readonly property var palettes: [
        { id: "mono", name: "Mono", dark: ["#000000", "#0E0E0E", "#1A1A1A", "#2A2A2A", "#4A4A4A", "#8C8C8C", "#F2F2F2", "#000000"],
          light: ["#E9E9E9", "#FFFFFF", "#F1F1F1", "#D9D9D9", "#B8B8B8", "#6E6E6E", "#0B0B0B", "#FFFFFF"] },
        { id: "ocean", name: "Ocean", dark: ["#101923", "#162230", "#203142", "#32485D", "#637D94", "#A2B9CE", "#C3E2FF", "#101923"],
          light: ["#E4EEF7", "#F5FAFF", "#DAE7F3", "#B7CDDF", "#7B96AD", "#4C657B", "#183D60", "#F5FAFF"] },
        { id: "forest", name: "Forest", dark: ["#131C18", "#1B2821", "#26382D", "#3B5042", "#688472", "#A5BCAE", "#D2E9C5", "#131C18"],
          light: ["#E8EFE3", "#F6FAF2", "#DFE8D8", "#BFCEB5", "#829778", "#52694A", "#29452C", "#F6FAF2"] },
        { id: "plum", name: "Plum", dark: ["#211724", "#2C2030", "#3D2D42", "#55405C", "#8B6F94", "#BDA4C5", "#EBD1F2", "#211724"],
          light: ["#F0E7F1", "#FFF7FF", "#EADDED", "#D1B9D7", "#A084A7", "#795C82", "#51335C", "#FFF7FF"] },
        { id: "sand", name: "Sand", dark: ["#211C15", "#2D261C", "#3D3325", "#554735", "#8C795C", "#C0AD8D", "#F3DFB7", "#211C15"],
          light: ["#F0E7D5", "#FFF9EC", "#E9DDC5", "#CFBC98", "#9D8763", "#77613F", "#503B1E", "#FFF9EC"] },
        { id: "lavender", name: "Lavender", dark: ["#15101B", "#1D1726", "#2C2239", "#403253", "#6C548C", "#AD9CC4", "#DCD2EA", "#15101B"],
          light: ["#EAE6F0", "#F8F7FA", "#DFD9E8", "#C5B9D5", "#8A73AB", "#584573", "#372550", "#F8F7FA"] },
        { id: "rose", name: "Rose", dark: ["#1B1014", "#26171C", "#39222A", "#53323D", "#8C5467", "#C49CA9", "#EAD2DA", "#1B1014"],
          light: ["#F0E6E9", "#FAF7F8", "#E8D9DE", "#D5B9C2", "#AB7385", "#734554", "#502533", "#FAF7F8"] },
        { id: "copper", name: "Copper", dark: ["#1B1410", "#261C17", "#392A22", "#533D32", "#8C6754", "#C4A99C", "#EADAD2", "#1B1410"],
          light: ["#F0E9E6", "#FAF8F7", "#E8DED9", "#D5C2B9", "#AB8573", "#735445", "#503325", "#FAF8F7"] },
        { id: "amber", name: "Amber", dark: ["#1B1810", "#262217", "#393222", "#534932", "#8C7B54", "#C4B89C", "#EAE3D2", "#1B1810"],
          light: ["#F0EDE6", "#FAF9F7", "#E8E3D9", "#D5CDB9", "#AB9A73", "#736545", "#504325", "#FAF9F7"] },
        { id: "moss", name: "Moss", dark: ["#171B10", "#212617", "#313922", "#475332", "#788C54", "#B5C49C", "#E1EAD2", "#171B10"],
          light: ["#ECF0E6", "#F9FAF7", "#E2E8D9", "#CBD5B9", "#96AB73", "#627345", "#405025", "#F9FAF7"] },
        { id: "mint", name: "Mint", dark: ["#101B16", "#17261F", "#22392E", "#325342", "#548C70", "#9CC4B0", "#D2EADE", "#101B16"],
          light: ["#E6F0EB", "#F7FAF9", "#D9E8E0", "#B9D5C7", "#73AB8F", "#45735C", "#25503B", "#F7FAF9"] },
        { id: "teal", name: "Teal", dark: ["#101B1B", "#172626", "#223939", "#325353", "#548C8C", "#9CC4C4", "#D2EAEA", "#101B1B"],
          light: ["#E6F0F0", "#F7FAFA", "#D9E8E8", "#B9D5D5", "#73ABAB", "#457373", "#255050", "#F7FAFA"] },
        { id: "glacier", name: "Glacier", dark: ["#10181B", "#172226", "#223439", "#324B53", "#547E8C", "#9CBAC4", "#D2E4EA", "#10181B"],
          light: ["#E6EDF0", "#F7F9FA", "#D9E4E8", "#B9CED5", "#739DAB", "#456773", "#254650", "#F7F9FA"] },
        { id: "cobalt", name: "Cobalt", dark: ["#10141B", "#171C26", "#222A39", "#323D53", "#54678C", "#9CA9C4", "#D2DAEA", "#10141B"],
          light: ["#E6E9F0", "#F7F8FA", "#D9DEE8", "#B9C2D5", "#7385AB", "#455473", "#253350", "#F7F8FA"] },
        { id: "indigo", name: "Indigo", dark: ["#11101B", "#181726", "#242239", "#343253", "#59548C", "#9F9CC4", "#D4D2EA", "#11101B"],
          light: ["#E6E6F0", "#F7F7FA", "#DAD9E8", "#BBB9D5", "#7773AB", "#494573", "#292550", "#F7F7FA"] },
        { id: "graphite", name: "Graphite", dark: ["#141617", "#1C1F21", "#2B2E31", "#3E4247", "#687078", "#AAB0B5", "#D8DEE4", "#141617"],
          light: ["#E9EBEC", "#F8F9F9", "#DEE0E3", "#C3C7CB", "#878F97", "#555C62", "#303B46", "#F8F9F9"] },
        { id: "vapor", name: "Vapourglass", dark: ["#101D36", "#182B49", "#314966", "#6B95BE", "#91ACCA", "#BDD2EC", "#F5FAFF", "#14233A"],
          light: ["#DCEBFA", "#F3F9FF", "#D4E6F5", "#9DBEDC", "#6F8BA8", "#3F5F7D", "#102F51", "#F5FAFF"] }
    ]
    readonly property bool glass: st.palette === "vapor" || st.palette === "glass"
    property real vaporPhase: 0
    Timer {
        interval: 66
        repeat: true
        running: root.glass && !Rules.store.ultra && !Rules.store.game
        onTriggered: root.vaporPhase = (root.vaporPhase + 0.00415) % (2 * Math.PI)
    }
    readonly property var accents: glass ? ["#64D8FF", "#A99BFF", "#FFB572", "#78E4B8", "#FF8FAB"] : [fg, fg, fg, fg, fg]
    readonly property int paletteIndex: Math.max(0, palettes.findIndex(p => p.id === (st.palette === "glass" ? "vapor" : st.palette)))
    readonly property var colors: light ? palettes[paletteIndex].light : palettes[paletteIndex].dark
    // Keep small menu labels legible even over white or black application content.
    readonly property color menuSurface: glass ? fade(light ? "#F4F7FB" : "#11151D", light ? 0.42 : 0.42) : s1
    readonly property color bg: colors[0]
    readonly property color s1: glass ? fade(colors[1], light ? 0.62 : 0.52) : colors[1]
    readonly property color s2: glass ? fade(light ? "#407DA8" : "#D8EDFF", light ? 0.16 : 0.18) : colors[2]
    readonly property color s3: glass ? fade(light ? "#407DA8" : "#D8EDFF", 0.30) : colors[3]
    readonly property color mute: colors[4]
    readonly property color grey: colors[5]
    readonly property color fg: colors[6]
    readonly property color ink: colors[7]
    readonly property color red: "#D71921"
    readonly property color glow: fade(fg, light ? 0.3 : 0.6)
    readonly property color scrim: fade(bg, glass ? 0 : light ? 0.8 : 0.74)

    readonly property string dot: "Doto"                   // digits and short words, not smaller than 26px
    readonly property string ui: "Space Grotesk"
    readonly property string mono: "Space Mono"            // labels in caps
    readonly property string nf: "JetBrainsMono Nerd Font" // icons

    // 1920x1080 layout canvas -> screen. ponytail: based on the first screen; monitors of different sizes -- compute from the window's screen
    readonly property real s: {
        const sc = Quickshell.screens[0];
        return sc ? Math.min(sc.width / 1920, sc.height / 1080) : 1;
    }

    // glide: ease-out-quart, no overshoot -- like the bezier glide in hypr
    readonly property var glide: [0.25, 1, 0.5, 1, 1, 1]
    readonly property int t: 350
    readonly property int menuDuration: 300
    readonly property var menuCurve: [0.2, 0, 0, 1, 1, 1]

    // wallpapers are drawn from a copy sized for the screen (the picker makes it, magick): the original can be a 40 MB png and would take seconds to load.
    // ponytail: no copy (cache wiped, path typed by hand) -- empty, grid and orb, until the picker is opened
    readonly property string wallCache: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/glyph/walls"
    function wallSrc(p) { return p ? `${wallCache}/${p.slice(p.lastIndexOf("/") + 1)}.jpg` : ""; }

    // A menu's foreground follows its own sampled backdrop, independently of dark mode.
    property double hoverBlockedUntil: 0
    function menuClosed() { hoverBlockedUntil = Date.now() + 500; }
    function canHover() { return Date.now() >= hoverBlockedUntil; }
    function materialMode(item) {
        for (let p = item; p; p = p.parent) {
            if (p.materialLight !== undefined) return p.materialLight;
        }
        return light;
    }
    function materialStrength(item) {
        for (let p = item; p; p = p.parent) {
            if (p.materialOpacity !== undefined) return p.materialOpacity;
        }
        return 0.42;
    }
    function materialColor(item, role) {
        if (!glass) return root[role];
        const bright = materialMode(item);
        if (role === "menuSurface") return fade(bright ? "#F7F9FC" : "#10151E", materialStrength(item));
        if (role === "fg") return bright ? "#172333" : "#F4F8FC";
        if (role === "grey") return bright ? "#283B52" : "#D0DAE6";
        if (role === "ink") return bright ? "#F4F8FC" : "#172333";
        if (role === "s2") return fade(bright ? "#172333" : "#F4F8FC", bright ? 0.07 : 0.12);
        if (role === "s3") return fade(bright ? "#172333" : "#F4F8FC", bright ? 0.20 : 0.27);
        if (role === "mute") return bright ? "#54647A" : "#A2B0C2";
        if (role === "accent") return bright ? "#0077B6" : "#64D8FF";
        return root[role];
    }

    function fade(c, a) { const v = Qt.color(c); return Qt.rgba(v.r, v.g, v.b, a); }
    // clock per 12/24 setting: "09" or "9"
    function hh(d) { const h = d.getHours(); return st.clock24 ? String(h).padStart(2, "0") : String(h % 12 || 12); }
    function hex(c) { const v = Qt.color(c); return [v.r, v.g, v.b].map(x => Math.round(x * 255).toString(16).padStart(2, "0")).join("").toUpperCase(); }

    // as in Rules: apply() at startup must see glyph.json, not the defaults
    Component.onCompleted: stateFile.waitForJob()

    FileView {
        id: stateFile
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/rice/glyph.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        // write -- once at the end of the turn: writeAdapter() on every field in a row mixes up neighbors
        onAdapterUpdated: Qt.callLater(stateFile.writeAdapter)
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter(); }

        JsonAdapter {
            id: st
            property bool light: false
            property string palette: "mono"
            property bool dnd: false  // new ones are not shown, critical ones always
            property int unread: 0    // for the lock
            // ---- what the settings (prefs) change ----
            property var widgets: ["weather", "calendar", "cpu", "player", "buds", "system"] // home bento in order, see kinds
            property var hiddenHomeItems: []
            property var homePositions: ({})
            property bool homeLayoutLocked: false
            property bool clock24: true
            property bool blink: true      // clock colon blinks
            property string name: ""       // in the greeting; empty -- $USER
            property bool grid: true       // dot grid on the wallpaper
            property bool orb: true        // halftone orb
            // wallpaper (picker wall/Walls, drawn by components/Wall): path to the image; empty -- grid and orb. The picker folder can be changed here
            property string wall: ""
            property string wallDir: ""    // empty -- ~/Pictures/Wallpapers
            property int wallLook: 0       // 0 dots, 1 grey photo, 2 color
            property int wallPitch: 10     // dot pitch, px
            property int wallBright: 85    // %, from background to image
            property int rounding: 20      // hypr windows
            property bool edges: true      // Glyph strips at the edges (volume/brightness, flashes, progress)
            property int briSteps: 20      // brightness from the keys: divisions per scale, 40/20/10 -- step 2.5/5/10 %
            property bool quickCorner: false
            property bool quickHover: true // quick settings on hover at the right edge
            property bool deckHover: true  // deck -- top-center panel, slides out on hovering the edge
            property var deck: ["clock", "weather", "perf", "net", "media"] // its sections in order, see decks
            property var bar: ["layout", "wifi", "bluetooth", "sound", "notes", "battery", "mode", "power"] // bar tray from top to bottom, see bars
            property bool barTitle: true   // window title stacked in the bar
            // recording (quick/Rec, Sys.recArgs)
            property int recArea: 0        // 0 whole monitor, 1 region (slurp)
            property int recAudio: 0       // 0 no sound, 1 system, 2 microphone, 3 both on one track
            property int recFps: 60
            property int recQuality: 2     // medium, high, very_high, ultra
            property bool recCursor: true
        }
    }

    // Home tile widths in 220-unit cells.
    readonly property var kinds: ({ weather: 1, calendar: 1, cpu: 1, ram: 1, gpu: 1, disk: 1, battery: 1, buds: 1, player: 2, system: 3, cat: 1, cava: 1 })

    readonly property var homeCells: {
        const cells = [];
        let row = 0, col = 0;
        for (const [i, id] of (st.widgets ?? []).entries()) {
            const span = kinds[id];
            if (!span) continue;
            if (col + span > (row < 3 ? 3 : 4)) {
                row++;
                col = 0;
            }
            cells.push({ id, i, row, col, span, fits: row < 3 });
            col += span;
        }
        return cells;
    }

    readonly property int quickHotWidth: st.quickCorner ? 12 : 2
    function quickHotHeight(screenHeight) { return st.quickCorner ? 12 : Math.round(screenHeight * 0.8); }
    // deck sections
    readonly property var decks: ["clock", "weather", "perf", "net", "media"]
    // bar tray
    readonly property var bars: ["layout", "wifi", "bluetooth", "sound", "notes", "battery", "mode", "power"]

    // ---- the look of everything outside the shell. Called only by shell.qml: at startup and on theme change ----
    // hypr inherits from demonshot: monitor, input, idle, night light and motion are set by its Rules (shell.qml), animations -- from the
    // hypr config. From here -- gaps/border/blur/shadows from its rules.json, while glyph's own -- border colors, shadows, groups, background and
    // rounding 20 (without them the red glow and demonshot groups from hypr/variables.lua would remain).
    // Back to demonshot: `rice switch` runs hyprctl reload, its applyAll repaints
    function hypr(lua) { Quickshell.execDetached(["hyprctl", "eval", lua]); }

    // blur is one global option, but hypr only re-blurs regions it considers damaged: toggling it (ultra/game, a reload)
    // leaves the windows already on screen flat until they are moved. A renderer reload re-attaches it everywhere.
    property bool _blurApplied: true // what the last apply() left in hypr -- a flip needs that reload

    // kitty includes this file after its own colors (include in kitty.conf); demonshot writes its palette there too
    FileView { id: kitty; path: Quickshell.env("HOME") + "/.config/demonshot/kitty.conf"; printErrors: false }
    // 16 ANSI from the concept: pastel only for the terminal. In the light theme 0<->15 and 7<->8, so white is not lost on white
    readonly property var ansi: ["#0E0E0E", "#D71921", "#9BB59A", "#D9C38A", "#8EA3C2", "#B79BC2", "#8FB8B8", "#C9C9C9",
                                 "#4A4A4A", "#F0434B", "#B5CCB4", "#E8D6A8", "#AABBD4", "#CDB6D6", "#ABCDCD", "#F2F2F2"]

    // repaintAll -- shell.qml after a config reload: hypr re-creates the decorations and the windows on screen lose blur
    function apply(repaintAll) {
        AppTheme.apply({ id: palettes[paletteIndex].id, light: light, glass: glass, colors: colors, accent: glass ? (light ? "#0077B6" : "#64D8FF") : "#" + hex(fg) });
        hypr(`for _, key in ipairs({"glyphGlassRule", "glyphGlassRuleV2", "glyphGlassRuleV3"}) do if _G[key] then _G[key]:set_enabled(false) end end; if not _G.glyphGlassRuleV4 then _G.glyphGlassRuleV4 = hl.layer_rule({ name = "glyph-live-backdrop-v4", match = { namespace = "glyph-(home|bar|deck|quick|launcher|prefs|clip|charms|cal|vpn|buds|power|island|edge).*" }, blur = true, blur_popups = true, xray = false, ignore_alpha = 0.001 }) end; _G.glyphGlassRuleV4:set_enabled(${glass}); if not _G.glyphMenuMotionV2 then _G.glyphMenuMotionV2 = hl.layer_rule({ name = "glyph-menu-motion-v2", match = { namespace = "glyph-(deck|quick|launcher|prefs|clip|charms|cal|vpn|power|bar).*" }, no_anim = true }) end`);

        // game mode (Rules.store.game) -- on top of the settings, like ultra: border 1, no gaps or rounding, tearing for
        // windows with immediate (games, hyprland/rules.lua). Exit -- your values return, allow_tearing -- false, as in general.lua
        const r = Rules.store, g = r.game;
        const c = x => `"rgb(${hex(x)})"`;
        const activeFrame = glass ? `"rgba(${hex(fg)}55)"` : c(fg);
        const inactiveFrame = glass ? `"rgba(${hex(fg)}22)"` : c(s3);
        // shadow: in dark -- a barely visible white glow, in light -- a soft black
        const shadow = glass ? "rgba(00000038)" : light ? "rgba(0000002E)" : `rgba(${hex(fg)}1A)`;
        const blur = Rules.blurOn;
        // same eval chunk, so the reload cannot land before the option it repairs
        const repair = (repaintAll || blur !== _blurApplied) ? " hl.dispatch(hl.dsp.force_renderer_reload())" : "";
        hypr(`hl.config({ general = { gaps_in = ${g ? 0 : r.gapsIn}, gaps_out = ${g ? 0 : r.gapsOut}, border_size = ${g ? 1 : r.border}, allow_tearing = ${g}, `
           + `col = { active_border = ${activeFrame}, inactive_border = ${inactiveFrame} } }, `
           + `decoration = { rounding = ${g ? 0 : st.rounding}, blur = { enabled = ${blur} }, shadow = { enabled = ${Rules.shadowOn}, color = "${shadow}" } }, `
           + `group = { col = { border_active = ${c(fg)}, border_inactive = ${c(s3)}, border_locked_active = ${c(fg)}, border_locked_inactive = ${c(mute)} }, `
           + `groupbar = { font_family = "${mono}", text_color = ${c(fg)}, col = { active = ${c(s3)}, inactive = ${c(s1)}, locked_active = ${c(s3)}, locked_inactive = ${c(s1)} } } }, `
           + `misc = { background_color = ${c(bg)} } })` + repair);
        _blurApplied = blur;

        const terminalTexture = glass ? Quickshell.shellPath("term/kitty/" + (light ? "glass-light.png" : "glass-dark.png")) : "none";
        const terminalBg = glass ? (light ? "#F4F7FB" : "#17191F") : "#" + hex(s1);
        const a = light ? [15, 1, 2, 3, 4, 5, 6, 8, 7, 9, 10, 11, 12, 13, 14, 0].map(i => ansi[i]) : ansi;
        kitty.setText("# glyph: written by Theme.apply(), do not edit by hand\n" + [
            ["font_family", "Space Mono"], ["window_padding_width", "26 30"], ["cursor_trail", "0"],
            ["background_opacity", glass ? (light ? "0.76" : "0.72") : "1"],
            ["background_image", terminalTexture], ["background_image_layout", "scaled"],
            ["background_image_linear", "no"], ["background_tint", glass ? "0.08" : "0"],
            ["background_blur", glass ? "16" : "0"],
            ["foreground", fg], ["background", terminalBg], ["cursor", fg], ["cursor_text_color", terminalBg],
            ["selection_foreground", fg], ["selection_background", s3], ["url_color", grey],
            ["active_border_color", fg], ["inactive_border_color", s3],
            ["active_tab_foreground", ink], ["active_tab_background", fg],
            ["inactive_tab_foreground", grey], ["inactive_tab_background", terminalBg], ["tab_bar_background", terminalBg]
        ].concat(a.map((c, i) => ["color" + i, c])).map(([k, v]) => `${k} ${typeof v === "string" ? v : "#" + hex(v)}`).join("\n") + "\n");
        Quickshell.execDetached(["pkill", "-USR1", "-x", "kitty"]);
    }
}
