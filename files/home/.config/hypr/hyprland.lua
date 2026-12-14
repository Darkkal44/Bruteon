-- Colors
local ok, colors = pcall(dofile, os.getenv("HOME") .. "/.cache/matugen/colors.lua")
if not ok then
    colors = {}
end

-- General
hl.config({
    general = {
        gaps_in = 6,
        gaps_out = 12,
        border_size = 2,
        col = {
            active_border = colors.border or "rgb(161110)",
            inactive_border = "rgba(00000000)",
        },
        layout = "dwindle",
    },

    -- Decoration
    decoration = {
        rounding = 12,
        shadow = {
            enabled = true,
            range = 0,
            render_power = 1,
            offset = "5 5",
            color = colors.shadow or "rgb(161110)",
        },
        blur = {
            enabled = true,
            size = 6,
            passes = 3,
        },
    },

    -- Animations
    animations = {
        enabled = true,
    },
})

-- Layer rules
hl.layer_rule({
    match = { namespace = "session-lock" },
    blur = true,
})

-- Curves
hl.curve("md3_standard", { type = "bezier", points = { { 0.2, 0 }, { 0, 1 } } })
hl.curve("md3_decel", { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })
hl.curve("md3_accel", { type = "bezier", points = { { 0.3, 0 }, { 0.8, 0.15 } } })
hl.curve("brutal_bounce", { type = "bezier", points = { { 0.175, 0.885 }, { 0.32, 1.275 } } })

-- Animations
hl.animation({ leaf = "windows", enabled = true, speed = 3, bezier = "brutal_bounce", style = "popin 80%" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3, bezier = "brutal_bounce", style = "popin 80%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "md3_accel", style = "popin 80%" })
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "md3_standard" })
hl.animation({ leaf = "layers", enabled = false })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "md3_decel", style = "slide" })

-- VM marker
local vm = io.open((os.getenv("HOME") or "") .. "/.local/share/bruteon/vm", "r")
local in_vm = vm ~= nil
if vm then vm:close() end

-- Screens, one "<output> <mode> <scale>" line each
local monitors = io.open((os.getenv("HOME") or "") .. "/.local/share/bruteon/monitor", "r")
if monitors then
    for line in monitors:lines() do
        local output, mode, scale = line:match("^(%S+)%s+(%S+)%s+(%S+)")
        if output then
            hl.monitor({ output = output, mode = mode, position = "auto", scale = tonumber(scale) or 1 })
        end
    end
    monitors:close()
end

-- Autostart
hl.on("hyprland.start", function()
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd("hyprpm reload")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    -- Software rendering in a VM
    hl.exec_cmd("~/.config/quickshell/scripts/start_shell.sh")
    hl.exec_cmd("hypridle")

    -- Portal
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("sleep 1 && systemctl --user restart xdg-desktop-portal-hyprland xdg-desktop-portal")
end)

-- Apps
hl.bind("SUPER + Return", hl.dsp.exec_cmd((in_vm and "env LIBGL_ALWAYS_SOFTWARE=1 " or "") .. "alacritty -e fish"))
hl.bind("SUPER + E", hl.dsp.exec_cmd("Thunar"))
hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd("firefox"))

-- Quickshell
hl.bind("SUPER + W", hl.dsp.global("quickshell:wifi"))
hl.bind("SUPER + B", hl.dsp.global("quickshell:bluetooth"))
hl.bind("SUPER + R", hl.dsp.global("quickshell:search"))
hl.bind("SUPER + X", hl.dsp.global("quickshell:wallpaper"))
hl.bind("SUPER + P", hl.dsp.global("quickshell:power"))
hl.bind("SUPER + V", hl.dsp.global("quickshell:clipboard"))
hl.bind("ALT + Tab", hl.dsp.global("quickshell:switcher"))
hl.bind("SUPER + Tab", hl.dsp.global("quickshell:switcher"))

-- Windows
hl.bind("SUPER + C", hl.dsp.window.close())
hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind("SUPER + G", function()
    hl.dispatch(hl.dsp.window.float())
    hl.dispatch(hl.dsp.window.resize({ x = 800, y = 500 }))
    hl.dispatch(hl.dsp.window.center())
end)

-- Navigation
hl.bind("SUPER + left", hl.dsp.focus({ direction = "l" }))
hl.bind("SUPER + right", hl.dsp.focus({ direction = "r" }))
hl.bind("SUPER + up", hl.dsp.focus({ direction = "u" }))
hl.bind("SUPER + down", hl.dsp.focus({ direction = "d" }))

-- Utilities
hl.bind("SUPER + S", hl.dsp.exec_cmd("~/.local/bin/screenshot.sh region"))
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("~/.local/bin/screenshot.sh"))
hl.bind("SUPER + Z", hl.dsp.exec_cmd("~/.local/bin/hypr-record.sh"))
hl.bind("SUPER + SHIFT + Z", hl.dsp.exec_cmd("~/.local/bin/hypr-record-region.sh"))

-- Lock
hl.bind("SUPER + SHIFT + L", hl.dsp.global("quickshell:lock"))
hl.bind("Caps_Lock", hl.dsp.global("quickshell:capslock"), { non_consuming = true, ignore_mods = true, locked = true })
hl.bind("Num_Lock", hl.dsp.global("quickshell:numlock"), { non_consuming = true, ignore_mods = true, locked = true })

-- Workspaces
for i = 1, 6 do
    hl.bind("SUPER + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

-- Media keys
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"), { repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -q set 5%+; qs ipc -n call osd brightness"), { repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -q set 5%-; qs ipc -n call osd brightness"), { repeating = true })

-- Mouse
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Plugins
if hl.plugin and hl.plugin.hyprbars then
    hl.config({
        plugin = {
            hyprbars = {
                bar_height = 38,
                bar_color = colors.bar_color or "rgb(161110)",
                bar_text_align = "center",
                bar_padding = 15,
                col = {
                    text = colors.bar_text or "rgb(efdfd6)",
                },
                bar_text_font = "JetBrainsMono Nerd Font Bold",
                bar_text_size = 12,
                bar_part_of_window = true,
                bar_precedence_over_border = true,
            },
        },
    })

    hl.plugin.hyprbars.add_button({
        bg_color = colors.button or "rgb(85736b)",
        size = 16,
        icon = "󰅖",
        action = "hyprctl dispatch 'hl.dsp.window.close()'",
        fg_color = "rgb(efdfd6)",
    })
end

-- First run
hl.on("hyprland.start", function()
    hl.exec_cmd("test -e ~/.local/share/bruteon/pending && " .. (in_vm and "env LIBGL_ALWAYS_SOFTWARE=1 " or "") .. "alacritty -e bash ~/.local/share/bruteon/first_run.sh")
end)

-- Personal overrides. This file is not replaced by install.sh, so binds,
-- autostarts and decoration changes survive updates.
local custom = io.open((os.getenv("HOME") or "") .. "/.config/hypr/custom.lua", "r")
if custom then
    custom:close()
    local ok, err = pcall(dofile, (os.getenv("HOME") or "") .. "/.config/hypr/custom.lua")
    if not ok then
        print("Bruteon: custom.lua failed: " .. tostring(err))
    end
end
