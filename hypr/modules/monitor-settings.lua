-- ============================================================================
-- YOUR MONITORS: this is the only file to edit for your own screens
-- ============================================================================
-- List your screens, with their names, descriptions and supported modes:
--     hyprctl monitors all
-- Changes apply as soon as you save. If something looks wrong: hyprctl configerrors
--
-- How they're used: modules/monitor.lua (laptop screen), modules/external.lua (everything else)

return {
    -- THE LAPTOP'S OWN SCREEN
    laptop = {
        output     = "eDP-1",           -- "Monitor <name>" in the list; nearly always eDP-1
        mode       = "2880x1620@120",   -- one of its availableModes
        mode_saver = "2880x1620@60",    -- used on the power-saver profile (same as mode: no change)
        scale      = 1.5,               -- 1 = no scaling; larger = everything bigger
    },

    -- YOUR MAIN EXTERNAL MONITOR
    -- While it's connected it is the only screen: the laptop's is off, and comes back on unplugging.
    -- No such monitor? Set  main = nil
    main = {
        -- its "description" in the list, without the serial number at the end
        description = "ASUSTek COMPUTER INC XG27AQDMGR",
        mode        = "2560x1440@144",  -- the most this one offers over HDMI at 1440p
        scale       = 1,
    },

    -- ANY OTHER DISPLAY (projector, TV, ...): shows a copy of the laptop's screen
    -- To extend the desktop onto it instead, set  mirror_laptop = false
    others = {
        mode          = "preferred",
        scale         = 1,
        mirror_laptop = true,
    },
}
