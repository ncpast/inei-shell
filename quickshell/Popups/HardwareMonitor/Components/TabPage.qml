import QtQuick
import QtQuick.Effects
import "../../../Theme"

// One page of the hardware monitor: all of them sit on top of each other and only the one shown is
// opaque. A page has no animation of its own: the monitor runs one switch animation
// (HardwareMonitor.qml, switchProgress 0..1) and every page derives its fade from it. When a switch
// starts, the monitor tells each page whether it is the one arriving and what opacity it had then
// (`from`). The page leaving fades out over the switch's first part and the page arriving fades in
// over its last part. One arriving that's already partly there (picked again before it had gone) comes
// straight back from where it was. Its frost blur runs ahead of the fade: a page leaving is fully
// frosted while still partly there, and one arriving stays frosted as it appears, clearing toward the
// end. It is off (no layer, no cost) whenever the page is fully shown or hidden. No drift or
// scaling: only opacity and blur move.
Column {
    id: page

    property bool arriving: false   // the page being switched to (or shown)
    property real from: 0           // its opacity when the switch started
    property real progress: 1       // the monitor's switchProgress

    // Its height changing by itself (a row coming or going): `resized` passes the height before, so
    // the monitor can ease the window from there (HardwareMonitor.qml, pageResized()).
    property real settledHeight: 0
    signal resized(real before)
    onImplicitHeightChanged: {
        const before = settledHeight
        settledHeight = implicitHeight
        resized(before)
    }
    Component.onCompleted: settledHeight = implicitHeight

    // 0..1 across [a, b] of the switch
    function phase(a, b) { return Math.max(0, Math.min(1, (progress - a) / Math.max(0.001, b - a))) }

    readonly property real fade: arriving
        ? from + (1 - from) * phase(from > 0 ? 0 : Theme.monitor_switch_in_start, 1)
        : from * (1 - phase(0, Theme.monitor_switch_out_end))
    // 0..1 of monitor_switch_blur: full once the page has faded monitor_switch_blur_lead of the way,
    // easing out into it (quick at first, no kink where it tops out)
    readonly property real frostIn: Math.min(1, (1 - fade) / Math.max(0.01, Theme.monitor_switch_blur_lead))
    readonly property real frost: 1 - (1 - frostIn) * (1 - frostIn)

    // Hidden by opacity alone, never by `visible`: a page turning visible again re-creates its
    // charts' canvases, which took 20-30 ms (several dropped frames) right as it started fading in.
    // Opacity 0 isn't drawn either.
    opacity: fade
    z: arriving ? 1 : 0             // on top: a hidden page above still blocks hover, even disabled
    enabled: arriving && fade > 0   // no clicks on a page that isn't showing yet (its rows' kill buttons)

    layer.enabled: fade > 0 && fade < 1 && Theme.monitor_switch_blur > 0
    layer.effect: MultiEffect {
        blurEnabled: true
        blurMax: Math.max(1, Theme.monitor_switch_blur)
        blur: page.frost
    }
}
