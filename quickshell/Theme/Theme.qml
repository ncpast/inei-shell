pragma Singleton
import QtQuick
import Quickshell

QtObject {
    readonly property string sound_theme: "ocean" // change this to whatever sound theme you have installed 
    readonly property string lock_screen_font: "MatrixType"

    readonly property int   top_panel_height: 33
    readonly property int   left_panel_width: 0 + 54
    readonly property int   spacer_panel_size: 0 + 8
    property bool leftBarHidden: true

    // App Icon Styles //
    // If several are on: tinted > coloured > dark mode.
    property bool tintDesktopIcons: true       // iOS "liquid glass": accent tile + glyph, frosted wallpaper behind
    property bool coloredIcons:     false       // dark tile (white if darkModeIcons is off), logo in the accent colour
    property bool darkModeIcons:    false        // white parts (logos, tiles) turn desktop_icon_dark_color
    property bool darkIconsOwnColor: darkModeIcons        // darkModeIcons: dark tile + the symbol in the icon's own main colour (Steam blue, Brave orange) instead

    // Per app. Key: any name resolving to the app's icon (icon name, desktop entry id, window class).
    //   darkMode: false    dark mode leaves this app as it is
    //   keepWhite: true    keep white enclosed by the logo (Brave's face) when darkening
    //   ownColor: false    dark mode: no own-colour symbol for this app, just the white parts darkened (darkIconsOwnColor)
    //   coloredIcon: bool  coloured mode for this app or not, overriding coloredIcons
    //   glyphScale: < 1    tinted / coloured mode: shrink a symbol that runs off its tile
    //   detail: true       tinted / coloured mode: keep the symbol's parts distinguishable (a calculator's screen and
    //                      keys) instead of one flat colour
    //   detailRef: 0..1    with detail: x position where the symbol's main body is plain (default 0.3), the
    //                      brightness there is what lighter parts (a screen) are compared against
    
    readonly property var iconOptions: ({
        "brave":            { keepWhite: true },
        "codium":           { darkMode: false },
        "nautilus":         { keepWhite: true },
        "calc":             { detail: true },
        "counter-strike-2": { glyphScale: 0.9 }
    })

    // Icon color saturation
    readonly property real icon_saturation: 1
    readonly property color icon_color: Qt.hsva(Math.max(0, accent.hsvHue),
        Math.min(1, accent.hsvSaturation * icon_saturation),
        accent.hsvValue, accent.a)
        
    // dark mode + coloured
    readonly property color desktop_icon_dark_color:  Qt.rgba(34 / 255, 34 / 255, 34 / 255, 1)
    readonly property color desktop_icon_light_color: Qt.rgba(1, 1, 1, 1)       // coloured, with darkModeIcons off
    readonly property real  dark_icon_gradient: 0.13             // tile lighter at the top than the bottom, 0 = flat
    readonly property real  dark_icon_rim:      0.3              // light bevel along the edge (top left + bottom right), 0 = none
    // tinted
    readonly property real  desktop_icon_tint_opacity:  0.9        // how visible the tinted icon is
    readonly property real  desktop_icon_tile_opacity:  0.5      // dark tile behind the glyph (glass shows through the rest)
    readonly property real  desktop_icon_gloss:         0.12     // sheen across the top, 0..~0.3
    readonly property real  desktop_icon_glass_opacity: 0.3      // frosting over the blurred glass: 0 = clear, 1 = solid
    readonly property real  desktop_icon_glass_blur:    1        // 0..1 (1 = blur radius of 64 px)

    // Focus mode (Theme/FocusMode.qml): while the focused workspace is in focus mode,
    // everything goes monotone black & white; otherwise the matugen colours (Colors.qml).
    readonly property bool monotone: FocusMode.active

    readonly property color background:   monotone ? "#000000" : Colors.background
    readonly property color background1:  monotone ? "#111111" : Colors.background1
    readonly property color background2:  monotone ? "#222222" : Colors.background2

    readonly property color border_light: monotone ? "#333333" : Colors.border_light
    readonly property color border:       monotone ? "#8a8a8a" : Colors.border

    readonly property color surface:      monotone ? "#000000" : Colors.surface
    readonly property color text:         monotone ? "#ffffff" : Colors.text
    readonly property color accent:       monotone ? "#ffffff" : Colors.accent

    readonly property color okay:         Qt.color("#51b34a")
    readonly property color warning:      Qt.color("#f5c542")
    readonly property color critical:     Qt.color("#ff0000")

    // System readings (Utils/Monitors.qml) //
    readonly property int    monitor_poll_interval: 1000   // ms between temperature / load readings
    readonly property int    cpu_history_seconds: 60       // how far back the CPU temperature chart reaches
    readonly property int    cpu_history_samples: Math.max(1, Math.round(cpu_history_seconds * 1000 / monitor_poll_interval))
    // written by the battery daemon (daemons/battery.cpp), which has the same path as its default
    readonly property string battery_log_path: Quickshell.env("HOME") + "/.config/inei/shared/battery_log.jsonl"
    readonly property int    battery_history_hours: 12     // how far back the battery chart reaches
    readonly property int    battery_log_minutes: 5        // the daemon's interval (its default slot, 300 s)
    readonly property int    battery_bar_minutes: 15       // each chart bar: the last of its readings (3 at 5 min)

    // Temperatures //
    readonly property int   cpu_temp_min: 30 // °C
    readonly property int   cpu_temp_max: 95
    readonly property int   gpu_temp_min: 30
    readonly property int   gpu_temp_max: 90
    // colour: text up to temp_alert_from, then blends into the mid colour, then into critical
    readonly property int   temp_alert_from: 70            // °C
    readonly property int   temp_alert_full: 95            // °C, fully critical
    readonly property color temp_alert_mid_color: "#ff9f0a"

    // Hardware monitor (Popups/HardwareMonitor/HardwareMonitor.qml), opened by clicking the battery / CPU / GPU rings //
    // Size of the monitor: each step makes every font exactly 1 px bigger (smaller below 0), with
    // boxes and spacing in proportion. At 0 the headings are 13 px, like the system buttons.
    readonly property int   monitor_scale_step: 1
    readonly property real  monitor_scale: (13 + monitor_scale_step) / 12   // for everything but fonts
    function monitorPx(n) { return Math.round(n * monitor_scale) }
    function monitorFont(size) { return size + monitor_scale_step }          // size: px at step 0

    readonly property int   monitor_pane_padding: monitorPx(8)   // pane card edge to its content
    readonly property int   monitor_gap: 4                // to the top bar and to the left edge
    readonly property int   monitor_slide_in_duration: 200  // ms, sliding down from under the top bar
    readonly property int   monitor_slide_out_duration: 300 // ms, sliding back up
    readonly property int   monitor_page_duration: 300     // ms, the tab bar's selection sliding to the tab picked
    readonly property int   monitor_switch_duration: 330   // ms, a whole switch (also the height following a row that comes or goes)
    readonly property int   monitor_switch_easing: Easing.OutQuart // its pace; the fades and the height all follow it. An Out curve starts at speed, so a switch interrupting another doesn't stall (no Back / Elastic / Bounce: they overshoot)
    readonly property real  monitor_switch_out_end: 0.85   // 0..1 of the switch's progress: the page left is gone by here
    readonly property real  monitor_switch_in_start: 0.92  // 0..1 of the switch's progress: the page picked starts to appear here
    readonly property int   monitor_switch_blur: 12         // px, frost blur of a page while it fades (0 = none)
    readonly property real  monitor_switch_blur_lead: 0.6  // 0..1: a page is fully frosted once it has faded this far, so the blur runs ahead of the fade (1 = builds over the whole fade)
    readonly property color charging_color: "#ff9f0a"      // battery chart: time spent plugged in
    readonly property real  core_dot_floor: 0.18           // brightness of a thread's square at 0% load (1 = 100% load)
    readonly property int   thread_dot_size: monitorPx(14) // a thread's square
    readonly property int   thread_dots_per_row: 12        // at most; rows are filled evenly
    readonly property int   meter_segments: 24             // segments in the load bars
    readonly property int   meter_dark_segments: 6         // the first few of them are darker, ramping up to full
    readonly property real  meter_dark_floor: 0.4          // brightness of the very first segment
    readonly property real  alert_from: 0.6                // loads stay plain text-coloured below this share
    readonly property real  monitor_opacity: 0.8           // background, same as the top bar's dropdowns
    readonly property real  monitor_rim_opacity: 0.1       // glass rim around the pane cards and tab switcher, 0..1
    readonly property int   monitor_radius: 15  // same as the top bar's dropdowns
    readonly property int   monitor_margin: 4              // window edge to its pane cards (and between them); their radius = monitor_radius - this
    readonly property int   monitor_screen_inset: 2        // readout screens to their pane card's edge; their radius = card radius - this

    function mixColor(a, b, k) {
        return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1)
    }

    // a temperature in °C: text -> temp_alert_mid_color -> critical across the alert range
    function tempColor(temp) {
        const t = Math.max(0, Math.min(1, (temp - temp_alert_from) / Math.max(1, temp_alert_full - temp_alert_from)))
        return t < 0.5 ? mixColor(text, temp_alert_mid_color, t / 0.5)
                       : mixColor(temp_alert_mid_color, critical, (t - 0.5) / 0.5)
    }

    // a load, 0..1: text colour below alert_from, then -> warning -> critical at 1
    function alertColor(t) {
        t = Math.max(0, Math.min(1, t))
        if (t < alert_from) return text
        const mid = alert_from + (1 - alert_from) / 2
        return t < mid ? mixColor(text, warning, (t - alert_from) / (mid - alert_from))
                       : mixColor(warning, critical, (t - mid) / (1 - mid))
    }

    // okay -> warning -> critical as t goes 0 -> 1
    function levelColor(t) {
        t = Math.max(0, Math.min(1, t))
        return t < 0.5 ? mixColor(okay, warning, t / 0.5) : mixColor(warning, critical, (t - 0.5) / 0.5)
    }

    property real springStiffness: 6
    property real springDamping: 0.6
    property real springMass: 1
    property real springEpsilon: 0.25

    readonly property int   button_radius: 10
    readonly property int   concave_radius: 20
    readonly property real  button_border_width: 0
    readonly property int   widget_spacing: 10
    readonly property int   animDuration: 200
    readonly property int   colorChangeAnimDuration: 100

    readonly property real  bg_lighter: 1.5

    readonly property int   button_shadow_radius: 8
    readonly property color button_shadow_color: Qt.rgba(0, 0, 0, 0.15)

    // Liquid glass rim (Widgets/shaders/glass_rim.frag), lit from the top: desktop icons,
    // lock screen power buttons.
    readonly property real  rim_width: 1        // px
    readonly property real  rim_opacity: 0.2    // its brightest (top) part, 0..1

    // Wide liquid glass rim (Widgets/shaders/wide_glass_rim.frag), lit diagonally from the top-left
    // and bottom-right corners like the coloured icons' bevel: lock screen password field,
    // notification cards + button row.
    readonly property real  wide_rim_width: 1               // px
    readonly property real  wide_rim_opacity: rim_opacity   // its brightest (corner) parts, 0..1
    readonly property real  wide_rim_reach: 3               // how far the corner highlights extend, in heights

    // Glass text rim (Widgets/shaders/glass_text_rim.frag): the soft bevelled edge of the lock
    // screen clock's digits (and date), lit from the top-left and bottom-right.
    readonly property real  text_rim_width: 3.5      // px, band width on the digits
    readonly property real  text_rim_width_thin: 1.4  // px, on the date (its strokes are only ~3 px thick)
    readonly property real  text_rim_opacity: 0.9    // its brightest part, 0..1
    readonly property real  text_rim_floor: 0.45     // how much of that the unlit edges keep, 0..1

    // Drop shadows (lock screen, desktop icons, notification cards).
    // blur is a fraction (0..1) of blur_max (px).
    readonly property color shadow_color: Qt.rgba(0, 0, 0, 0.35)
    readonly property real  shadow_blur: 0.6
    readonly property int   shadow_blur_max: 24
    readonly property real  shadow_offset: 2            // px, downwards
    // tighter + darker variant for small text, so captions stay legible
    readonly property color text_shadow_color: Qt.rgba(0, 0, 0, 0.9)
    readonly property real  text_shadow_blur: 0.3
    readonly property int   text_shadow_blur_max: 8
    readonly property real  text_shadow_offset: 1

    // Dock //
    // The dock sizes itself to its icons: dock width = icons + spacing + padding.
    property bool           dock_enabled:         true
    readonly property bool  dock_autohide:        true
    readonly property int   dock_icon_size:       52    // at rest
    readonly property real  dock_magnification:   1.4   // size multiplier of the icon under the cursor
    readonly property real  dock_magnify_range:   150   // how far the magnification reaches along the dock
    readonly property int   dock_spacing:         8
    readonly property int   dock_padding:         10
    readonly property int   dock_margin_bottom:   8
    readonly property int   dock_radius:          22
    readonly property real  dock_opacity:         0.4
    readonly property int   dock_trigger_height:  2     // bottom screen mouse trigger height
    readonly property int   dock_hide_delay:      700   // time until the dock hides itself
    readonly property int   dock_magnify_duration: 150  // how long the magnification takes to grow / shrink
    readonly property int   dock_resize_duration: 250   // how long an icon takes to grow in / shrink out when it's added or removed (a window minimized / restored)
    // running apps: glowing border in the accent colour
    readonly property real  dock_icon_corner:     0.225 // corner radius of an icon's border / glow, as a fraction of its size
    readonly property real  dock_glow_width:      1
    readonly property real  dock_glow_blur:       0 // 9 
    readonly property real  dock_glow_opacity:    0.5
    readonly property bool  dock_minimized_preview: true

    readonly property var dock_pinned: [
        { name: "Code",         icon: "codium",   command: ["codium"],    match: [] },
        { name: "Files",        icon: "files",    command: ["nautilus"],  match: ["nautilus"] },
        { name: "Calculator",   icon: "calc",     command: ["qs", "ipc", "call", "calculator", "open"], match: [] },
        { name: "Zen",          icon: "zen",      command: ["zen-browser"],     match: ["zen-browser"] },
        { name: "Brave",        icon: "brave",    command: ["brave"],     match: ["brave-browser"] },
        { name: "Terminal",     icon: "terminal", command: ["kitty"],     match: ["kitty"] },
        { name: "GIMP",         icon: "gimp",     command: ["gimp"],    match: [] },
        { name: "Discord",      icon: "discord",  command: ["discord"],   match: [] },
        { name: "Telegram",     icon: "telegram", command: ["flatpak", "run", "org.telegram.desktop"], match: [] },
        { name: "Steam",        icon: "steam",    command: ["steam"],     match: [] },
        { name: "Spotify",      icon: "spotify",  command: ["flatpak", "run", "com.spotify.Client"], match: [] }
    ]

    readonly property int   animation_speed_desktops: 1000
}
