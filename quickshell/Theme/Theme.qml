pragma Singleton
import QtQuick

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
    property bool coloredIcons:     true       // dark tile (white if darkModeIcons is off), logo in the accent colour
    property bool darkModeIcons:    true        // white parts (logos, tiles) turn desktop_icon_dark_color

    // Per app. Key: any name resolving to the app's icon (icon name, desktop entry id, window class).
    //   darkMode: false    dark mode leaves this app as it is
    //   keepWhite: true    keep white enclosed by the logo (Brave's face) when darkening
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
        "calc":             { darkMode: false, detail: true },
        "counter-strike-2": { glyphScale: 0.9 }
    })

    // Icon color saturation
    readonly property real icon_saturation: 1.5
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
    readonly property real  dock_opacity:         0.5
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
        { name: "Files",        icon: "files",    command: ["nautilus"],  match: ["nautilus"] },
        { name: "Calculator",   icon: "calc",     command: ["qs", "ipc", "call", "calculator", "open"], match: [] },
        { name: "Brave",        icon: "brave",    command: ["brave"],     match: ["brave-browser"] },
        { name: "Terminal",     icon: "terminal", command: ["kitty"],     match: ["kitty"] },
        { name: "Code",         icon: "codium",   command: ["codium"],    match: [] },
        { name: "GIMP",         icon: "gimp",     command: ["gimp"],    match: [] },
        { name: "Discord",      icon: "discord",  command: ["discord"],   match: [] },
        { name: "Telegram",     icon: "telegram", command: ["flatpak", "run", "org.telegram.desktop"], match: [] },
        { name: "Steam",        icon: "steam",    command: ["steam"],     match: [] },
        { name: "Spotify",      icon: "spotify",  command: ["flatpak", "run", "com.spotify.Client"], match: [] }
    ]

    readonly property int   animation_speed_desktops: 1000
}
