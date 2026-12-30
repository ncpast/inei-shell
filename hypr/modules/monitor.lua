-- Built-in display: off while the main external monitor is connected (modules/external.lua).
-- Otherwise at its normal refresh rate, or a lower one while the power profile is power-saver.
-- Its modes and scale go in modules/monitor-settings.lua.
--
-- Applied when the config loads (hyprland.lua), and again by quickshell (Utils/RefreshRate.qml) every
-- time the profile changes, through
--   hyprctl dispatch 'function() require("modules.monitor").apply() end'
local M = {}

local laptop = require("modules.monitor-settings").laptop

local function power_saver()
    -- timeout: this runs while the config loads, and power-profiles-daemon may not be up yet at login
    local p = io.popen("timeout 1 powerprofilesctl get 2>/dev/null")
    if not p then return false end
    local profile = p:read("*l")
    p:close()
    return profile == "power-saver"
end

function M.apply()
    hl.monitor({
        output   = laptop.output,
        mode     = power_saver() and laptop.mode_saver or laptop.mode,
        position = "0x0",
        scale    = laptop.scale,
        disabled = require("modules.external").name() ~= nil,
    })
end

return M
