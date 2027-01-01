-- EXTERNAL MONITORS
-- Your own monitors go in modules/monitor-settings.lua; this file only holds the logic.
--
-- While the main external monitor is plugged in it's the only screen, and the laptop's is off.
-- Unplugged, the laptop's screen comes back.
--
-- The laptop's screen is set in modules/monitor.lua, which asks M.name() whether to turn it off. So
-- re-applying that (e.g. when the power profile changes) doesn't turn it on by accident.
local M = {}

local settings = require("modules.monitor-settings")
local main = settings.main

-- Output name (e.g. "HDMI-A-1") while the main monitor is plugged in and on, otherwise nil
function M.name()
    if not main then return nil end
    for _, m in ipairs(hl.get_monitors() or {}) do
        if m.enabled ~= false and (m.description or ""):find(main.description, 1, true) then
            return m.name
        end
    end
    return nil
end

-- Turn its picture "off" or "on" (it stays connected, windows don't move). Used around a sleep by quickshell (Lock/Sleep.qml).
function M.power(action)
    local name = M.name()
    if name then hl.dispatch(hl.dsp.dpms({ action = action, monitor = name })) end
end

local function sync_wallpaper()
    hl.exec_cmd("$HOME/.config/hypr/scripts/sync-wallpaper.sh")
end

local function set_enabled(on)
    hl.monitor({
        output   = "desc:" .. main.description,
        mode     = main.mode,
        position = "auto",
        scale    = main.scale,
        disabled = not on,
    })
end

-- At login the monitor stays off until the night light (hyprsunset) runs, then it's turned on as if
-- it had just been plugged in. When it was on from the start, Hyprland left it at 60 Hz.
-- The marker keeps later config reloads from turning it off again (one per Hyprland session).
local marker = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hypr-external-ready-"
    .. (os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "")

local function session_ready()
    local f = io.open(marker, "r")
    if f then f:close() end
    return f ~= nil
end

local function night_light_running()
    -- (os.execute can't tell: exit codes don't get through inside Hyprland)
    local p = io.popen("pgrep -x hyprsunset")
    if not p then return false end
    local pid = p:read("*l")
    p:close()
    return pid ~= nil
end

local function enable_when_ready()
    local tries = 0
    local function check()
        tries = tries + 1
        if tries < 20 and not night_light_running() then
            hl.timer(check, { timeout = 500, type = "oneshot" })
            return
        end
        -- a moment for it to apply its colours
        hl.timer(function()
            local f = io.open(marker, "w")
            if f then f:close() end
            set_enabled(true)
        end, { timeout = 1500, type = "oneshot" })
    end
    check()
end

function M.setup()
    -- Any other external display
    hl.monitor({
        output   = "",
        mode     = settings.others.mode,
        position = "auto",
        scale    = settings.others.scale,
        mirror   = settings.others.mirror_laptop and settings.laptop.output or "",
    })

    hl.on("hyprland.start", sync_wallpaper)
    if not main then return end

    -- Plugged in at login: see session_ready below
    if session_ready() then
        set_enabled(true)
    else
        set_enabled(false)
        if #(hl.get_monitors() or {}) > 0 then enable_when_ready() end  -- reloaded while starting up
        hl.on("hyprland.start", enable_when_ready)
    end

    -- Turn the laptop's screen off / on when the monitor comes or goes. Slightly delayed: Hyprland is
    -- still adding / removing the monitor while the event runs.
    local current = M.name()
    local function update()
        hl.timer(function()
            local now = M.name()
            if now == current then return end
            current = now
            require("modules.monitor").apply()
            sync_wallpaper()
        end, { timeout = 300, type = "oneshot" })
    end
    hl.on("monitor.added", update)
    hl.on("monitor.removed", update)
end

return M
