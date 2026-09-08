-- rules.lua
-- Правила окон

-- Глобальные
hl.window_rule({ name = "suppress-maximize-events", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({ name = "fix-xwayland-drags", match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false }, no_focus = true })
hl.window_rule({ name = "move-hyprland-run", match = { class = "hyprland-run" }, move = "20 monitor_h-120", float = true })

-- Мониторы
hl.window_rule({ name = "opaque-on-lg", match = { workspace = "11" }, opaque = true })
hl.window_rule({ name = "opaque-on-samsung", match = { workspace = "1" }, opaque = true })

-- Path of Exile
hl.window_rule({ name = "poe", match = { class = "steam_app.*" }, float = true, fullscreen = true, border_size = 0 })

-- Awakened PoE Trade
hl.window_rule({ name = "apt", match = { class = "awakened-poe-trade" }, float = true, no_blur = true, no_shadow = true, border_size = 0, rounding = 0, move = "0 0" })

-- Telegram
hl.window_rule({ name = "telegram", match = { class = "org.telegram.desktop" }, float = true })
