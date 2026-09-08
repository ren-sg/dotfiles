-- settings.lua
-- Внешний вид, мышь и клавиатура

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 5,
        border_size = 4,
        col = {
            active_border = { colors = {"rgba(33ccffee)", "rgba(00ff99ee)"}, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },
        resize_on_border = false,
        -- разрыв кадров
        allow_tearing = true,
        layout = "dwindle",
    },
    decoration = {
        rounding = 5,
        rounding_power = 2,
        active_opacity = 1.0,
        inactive_opacity = 0.70,
        shadow = {
            enabled = true,
            range = 4,
            render_power = 3,
            color = 0xee1a1a1a,
        },
        blur = {
            enabled = true,
            size = 3,
            passes = 1,
            vibrancy = 0.1696,
        },
    },
    dwindle = { preserve_split = true },
    master = { new_status = "master" },
    misc = {
        force_default_wallpaper = -1,
        disable_hyprland_logo = false,
        on_focus_under_fullscreen = 1,
        --add
        mouse_move_focuses_monitor = true,
        vrr = 0,
    },
    input = {
        kb_layout = "us, ru",
        kb_variant = "",
        kb_model = "",
        kb_options = "grp:alt_shift_toggle",
        kb_rules = "",
        accel_profile = "flat",
        force_no_accel = true,
        -- follow_mouse = 2,
        follow_mouse = 1,
        -- mouse_refocus = false,
        mouse_refocus = true,
        sensitivity = -0.2,
        touchpad = { natural_scroll = true },
    },
    cursor = {
        no_warps = false,
        warp_on_change_workspace = 0,
    },
    gestures = {
        workspace_swipe_distance = 300,
        workspace_swipe_invert = true,
        workspace_swipe_min_speed_to_force = 15,
        workspace_swipe_cancel_ratio = 0.2,
        workspace_swipe_create_new = false,
        workspace_swipe_direction_lock = true,
        workspace_swipe_direction_lock_threshold = 12,
    },
    xwayland = { force_zero_scaling = true },
})

hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })
hl.device({ name = "epic-mouse-v1", sensitivity = -0.5 })
