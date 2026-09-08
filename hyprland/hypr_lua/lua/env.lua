-- env.lua
-- Переменные окружения

hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Форсируем Wayland для Electron (VS Code) и Chromium-приложений
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")
hl.env("OZONE_PLATFORM", "wayland")

-- Улучшаем поведение Java/IntelliJ (PhpStorm) на Wayland
hl.env("_JAVA_AWT_WM_NONREPARENTING", "1")
